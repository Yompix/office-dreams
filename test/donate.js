'use strict';
/* 31 дек: донаты (server/donate.js, страницы — apps/donate): счёт, оплата один раз, фильтр, окно OBS, панель. */
const assert = require('assert');
const { makeEnv, httpJson, test, summary } = require('./lib.js');
(async () => {
  Object.assign(process.env, { MONO_TOKEN: 'test-token', MONO_JAR: 'https://send.monobank.ua/jar/TESTJAR', DON_PAYPAL: 'pay@example.com' });
  const env = await makeEnv({ ADMIN_TG_IDS: '777', PUBLIC_URL: 'https://srv.example' }), { ctx, base, cfg } = env;
  // вместо банков, блокчейнов и PayPal — заготовленные ответы; настоящая сеть не трогается
  const net = { pp: 'VERIFIED', trc: [], ton: [], jet: [], mono: [], sol: [], down: false, log: [] };
  ctx.donFetch = async (u, o) => {
    net.log.push([u, o]); if (net.down) throw new Error('offline');
    const J = (x) => ({ ok: true, json: async () => x, text: async () => String(x) });
    if (/bank\.gov\.ua/.test(u)) return J([{ cc: 'USD', rate: 40 }, { cc: 'EUR', rate: 48 }, { cc: 'PLN', rate: 10 }, { cc: 'JPY', rate: 0.25 }]);
    if (/coingecko/.test(u)) return J({ solana: { usd: 200 }, 'the-open-network': { usd: 5 } });
    if (/ipnpb\.paypal\.com/.test(u)) return J(net.pp);
    if (/trongrid/.test(u)) return J({ data: net.trc }); if (/jetton\/transfers/.test(u)) return J({ jetton_transfers: net.jet }); if (/toncenter/.test(u)) return J({ transactions: net.ton });
    if (/client-info/.test(u)) return J({ jars: [{ id: 'inner', sendId: 'jar/TESTJAR' }] }); if (/monobank/.test(u)) return J(net.mono);
    throw new Error('лишний запрос: ' + u);
  };
  ctx.solRpc = async (m, a) => (m === 'getSignaturesForAddress' ? net.sol.map((x) => ({ signature: x.sig, blockTime: x.at })) : net.sol.filter((x) => x.sig === a[0]).map((x) => ({ blockTime: x.at, transaction: { message: { accountKeys: ['payer', a.me || SOL, ...(x.ref ? [x.ref] : [])] } }, meta: { err: null, preBalances: [9e9, 1000, 0], postBalances: [1, 1000 + x.n, 0] } }))[0]);
  const Don = require('../server/donate.js'), Pay = require('../server/donpay.js'), SOL = Pay.COINS.sol.to;
  await Pay.refreshRates(ctx);
  let up = 100; const wait = (ms) => new Promise((r) => setTimeout(r, ms));
  const wh = async (u) => { await httpJson(base, 'POST', '/tg/' + cfg.webhookSecret, { update_id: up++, ...u }, { 'x-telegram-bot-api-secret-token': cfg.webhookSecret }); await wait(60); };
  const calls = (m) => env.mock.calls.filter((c) => c.method === m).map((c) => c.body);
  const post = (p, b, k) => httpJson(base, 'POST', '/api/don/' + p, b, k ? { authorization: 'Bearer ' + k } : {});
  const get = (p, k) => httpJson(base, 'GET', '/api/don/' + p, undefined, k ? { authorization: 'Bearer ' + k } : {});
  const pay = (from, payload, n, ch) => wh({ message: { message_id: up, from, chat: { id: from.id, type: 'private' }, successful_payment: { currency: 'XTR', total_amount: n, invoice_payload: payload, telegram_payment_charge_id: ch } } });
  const donate = async (b, ch, from = { id: 501, first_name: 'Иван Петров', language_code: 'ru' }) => { ctx._donRL.clear(); const r = (await post('new', b)).json; assert.ok(r.ok, JSON.stringify(r)); const inv = calls('createInvoiceLink').pop(); await pay(from, inv.payload, inv.prices[0].amount, ch); return r; };
  let obs, panel;
  console.log('Donate');
  await test('/donat: links only for the owner', async () => {
    await wh({ message: { message_id: 1, from: { id: 5, first_name: 'X' }, chat: { id: 5, type: 'private' }, text: '/donat' } });
    assert.ok(!calls('sendMessage').some((c) => /panel\.html/.test(c.text)));
    await wh({ message: { message_id: 2, from: { id: 777, first_name: 'O' }, chat: { id: 777, type: 'private' }, text: '/donat' } });
    const t = calls('sendMessage').pop().text; panel = /panel\.html#k=([\w-]+)/.exec(t)[1]; obs = /overlay\.html#k=([\w-]+)/.exec(t)[1]; assert.notEqual(panel, obs);
  });
  await test('keys: no key, wrong key, the OBS key does not open the panel', async () => {
    assert.equal((await get('feed')).status, 403); assert.equal((await get('feed', 'x'.repeat(obs.length))).status, 403);
    assert.equal((await get('panel', obs)).status, 403); assert.equal((await post('panel', { act: 'test' }, obs)).status, 403);
    assert.equal((await get('feed', obs)).status, 200); assert.equal((await get('panel', panel)).status, 200);
  });
  await test('amounts: only whole numbers within limits', async () => {
    for (const stars of [0, 49, 10001, 50.5, '1e9', -5, null, 'abc']) assert.equal((await post('new', { amt: stars })).json.err, 'amount', String(stars));
    assert.equal((await post('new', { amt: 100, hp: 'bot' })).status, 400);
  });
  await test('checkout: exact amount, own invoice, not paid twice; the alert comes once', async () => {
    const r = (await post('new', { amt: 100, name: '  Лена\u202e ', msg: 'Удачи с   игрой!\n' })).json, inv = calls('createInvoiceLink').pop();
    assert.match(inv.title, /Yompix Games/); assert.equal(inv.currency, 'XTR'); assert.equal((await get('st?id=' + r.id)).json.paid, false);
    const q = async (o) => { await wh({ pre_checkout_query: Object.assign({ id: 'q' + up, from: { id: 501 }, currency: 'XTR', total_amount: 100, invoice_payload: inv.payload }, o) }); return calls('answerPreCheckoutQuery').pop().ok; };
    assert.equal(await q({}), true); assert.equal(await q({ total_amount: 1 }), false); assert.equal(await q({ invoice_payload: 'don:AAAAAAAAAAAA' }), false); assert.equal(await q({ currency: 'USD' }), false);
    const from = { id: 501, first_name: 'Иван Петров', language_code: 'ru' };
    await pay(from, inv.payload, 100, 'c1'); await pay(from, inv.payload, 100, 'c1');
    assert.equal(await q({}), false, 'already paid');
    assert.equal((await get('st?id=' + r.id)).json.paid, true);
    const f = (await get('feed?after=0', obs)).json; assert.deepEqual(f.items.map((i) => [i.name, i.msg, i.amt]), [['Лена', 'Удачи с игрой!', 100]]);
    assert.equal((await get('feed?after=' + f.max, obs)).json.items.length, 0);
    const sp = (await httpJson(base, 'GET', '/api/games/sponsors')).json; assert.deepEqual(sp.list, [{ name: 'Лена', stars: 100 }], 'counts for the site wall, under the typed name');
    assert.ok(calls('sendMessage').some((c) => c.chat_id === 777 && /Донат 100/.test(c.text))); assert.equal(ctx.db.get('SELECT 1 AS x FROM purchases WHERE uid=501'), undefined);
  });
  await test('no name: the Telegram name is not made public', async () => {
    await donate({ amt: 50, msg: 'тихо' }, 'c2', { id: 502, first_name: 'Секретное Имя' });
    const s = JSON.stringify([(await get('page')).json, (await get('feed?after=0', obs)).json, (await httpJson(base, 'GET', '/api/games/sponsors')).json]); assert.ok(!s.includes('Секретное'));
  });
  await test('filter: bad text is kept off the stream and the page, the owner can release it', async () => {
    const seq = (await get('feed?after=0', obs)).json.max;
    await donate({ amt: 60, name: 'Гость', msg: 'иди на хуй' }, 'c3'); await donate({ amt: 60, name: 'сука', msg: 'привет' }, 'c4', { id: 504, first_name: 'Б' }); await donate({ amt: 60, name: 'Реклама', msg: 'заходи на site.ru' }, 'c5');
    const f = (await get('feed?after=' + seq, obs)).json.items; assert.deepEqual(f.map((i) => [i.name, i.msg]), [['Гость', ''], ['', ''], ['Реклама', '']]);
    ctx._donPub = null; assert.ok(!/хуй|сука|site\.ru/.test(JSON.stringify((await get('page')).json)));
    const p = (await get('panel', panel)).json, d = p.list.find((x) => x.msg === 'заходи на site.ru'); assert.equal(d.held, 'ссылка');
    await post('panel', { act: 'show', id: d.id }, panel); const g = (await get('feed?after=' + (seq + 3), obs)).json.items; assert.equal(g[0].msg, 'заходи на site.ru');
  });
  await test('filter: words about crypto are fine here, adverts are not', async () => {
    for (const x of ['Крипто Кот', 'задонатил криптой, удачи', 'sent USDT, good luck']) assert.equal(Don.reason(x), null, x); for (const x of ['крипта и заработок тут', 'crypto airdrop', 'сука']) assert.ok(Don.reason(x), x);
  });
  await test('html in text stays text for the owner message', async () => {
    await donate({ amt: 70, name: '<b>x', msg: '<img src=x onerror=1>' }, 'c6'); const t = calls('sendMessage').filter((c) => c.chat_id === 777).pop().text; assert.ok(t.includes('&lt;img') && !t.includes('<img'));
  });
  await test('goal, pause, skip, hide, by hand, limits of settings', async () => {
    env.advance(1000); let j = (await post('panel', { act: 'goal', v: { on: true, title: 'Микрофон', need: 500 } }, panel)).json; assert.deepEqual(j.goal, { title: 'Микрофон', need: 500, cur: 'XTR', have: 0 });
    env.advance(1000); await donate({ amt: 200, name: 'А' }, 'c7'); assert.equal((await get('feed', obs)).json.goal.have, 200);
    j = (await post('panel', { act: 'add', name: 'Б', amt: 200, cur: 'UAH', msg: 'с карты' }, panel)).json; assert.equal(j.goal.have, 200 + Math.floor(5 / 0.013), '200 ₴ = 5 $'); assert.deepEqual([j.list[0].amt, j.list[0].cur], [200, 'UAH']); assert.equal(j.list[0].hand, true); assert.equal(j.sum.all.stars, 50 + 100 + 180 + 70 + 200); assert.ok(Math.abs(j.sum.all.usd - 600 * 0.013 - 5) < 1e-6);
    assert.equal((await post('panel', { act: 'del', id: j.list[1].id }, panel)).json.err, 'gone', 'a paid donation cannot be deleted'); assert.equal((await post('panel', { act: 'del', id: j.list[0].id }, panel)).json.goal.have, 200);
    j = (await post('panel', { act: 'cfg', v: { paused: true, min: 1, dur: 999, vol: 'x' } }, panel)).json; assert.deepEqual([j.cfg.min, j.cfg.dur, j.cfg.vol], [10, 30, 70]);
    await post('panel', { act: 'test', t: 2 }, panel); assert.equal((await get('feed?after=0', obs)).json.items.length, 0);
    await post('panel', { act: 'cfg', v: { paused: false } }, panel); assert.ok((await get('feed?after=0', obs)).json.items.length > 0);
    await post('panel', { act: 'skip' }, panel); assert.equal((await get('feed?after=0', obs)).json.items.length, 0);
    const id = j.list.find((x) => x.name === 'А').id; await post('panel', { act: 'hide', id }, panel); assert.ok(!(await get('feed', obs)).json.last.some((x) => x.name === 'А'));
  });
  await test('an invoice paid twice or a lost row: the money is still recorded', async () => {
    const n0 = (await get('panel', panel)).json.sum.all.n; await post('new', { amt: 80, name: 'В' }); const inv = calls('createInvoiceLink').pop();
    await pay({ id: 9, first_name: 'a' }, inv.payload, 80, 'd1'); await pay({ id: 10, first_name: 'b' }, inv.payload, 80, 'd2'); await pay({ id: 11, first_name: 'c' }, 'don:ZZZZZZZZZZZZ', 80, 'd3');
    assert.equal((await get('panel', panel)).json.sum.all.n, n0 + 3);
  });
  const nw = async (b) => { ctx._donRL.clear(); const j = (await post('new', b)).json; assert.ok(j.ok, JSON.stringify(j)); return j; };
  const row = (id) => ctx.db.get('SELECT * FROM don WHERE id=?', id), paid = async (id) => (await get('st?id=' + id)).json;
  const sweep = async () => { env.advance(70e3); return Don.tick(ctx, ctx.now()); };
  await test('PayPal is off until the owner turns it on', async () => {
    ctx._donPub = null; assert.ok(!(await get('page')).json.methods.some((m) => m.id === 'paypal')); ctx._donRL.clear(); assert.equal((await post('new', { m: 'paypal', cur: 'EUR', amt: 10 })).json.err, 'method'); assert.ok((await post('panel', { act: 'cfg', v: { paypal: true } }, panel)).json.cfg.paypal);
  });
  await test('page: every method with its currencies; nothing secret goes out', async () => {
    ctx._donPub = null; const j = (await get('page')).json; assert.deepEqual(j.methods.map((m) => m.id), ['stars', 'mono', 'paypal', 'crypto']);
    assert.ok(j.methods[2].curs.some((c) => c.c === 'EUR' && Math.abs(c.r - 1.2) < 1e-9)); assert.equal(j.methods[3].coins.length, 4); assert.ok(!JSON.stringify(j).includes('test-token'));
  });
  await test('crypto: exact unique amounts, limits, unknown coins', async () => {
    const a = await nw({ m: 'crypto', coin: 'usdt_trc20', amt: 5, name: 'Крипто' }), b = await nw({ m: 'crypto', coin: 'usdt_trc20', amt: 5 }); assert.notEqual(a.amount, b.amount);
    for (const x of [a, b]) assert.ok(Number(x.amount) > 5 && Number(x.amount) < 5.01, x.amount); assert.equal(a.to, Pay.COINS.usdt_trc20.to);
    const s = await nw({ m: 'crypto', coin: 'sol', amt: 10 }); assert.ok(Math.abs(Number(s.amount) - 0.05) < 0.0011); assert.match(s.link, /^solana:.*amount=0\.05\d*&reference=/);
    const t = await nw({ m: 'crypto', coin: 'ton', amt: 10 }); assert.match(t.link, /^ton:\/\/transfer\/.*amount=2\d{9}&text=YD/);
    for (const o of [{ coin: 'btc', amt: 5 }, { coin: 'constructor', amt: 5 }, { coin: '__proto__', amt: 5 }]) { ctx._donRL.clear(); assert.equal((await post('new', { m: 'crypto', ...o })).json.err, 'method'); }
    for (const amt of [0.5, 10001, -1, NaN, 'x']) { ctx._donRL.clear(); assert.equal((await post('new', { m: 'crypto', coin: 'ton', amt })).json.err, 'amount'); }
    const many = new Set(); for (let i = 0; i < 150; i++) many.add((await nw({ m: 'crypto', coin: 'usdt_ton', amt: 7 })).amount); assert.equal(many.size, 150, 'more buyers than tails: still no repeats');
    ctx.db.run("DELETE FROM don WHERE st='new'");
  });
  await test('USDT TRC20: found by the exact amount, once; other senders and fake tokens ignored', async () => {
    const a = await nw({ m: 'crypto', coin: 'usdt_trc20', amt: 5, name: 'Крипто', msg: 'на игры' }), b = await nw({ m: 'crypto', coin: 'usdt_trc20', amt: 5 }), U = (id, v, o) => ({ transaction_id: id, type: 'Transfer', to: Pay.COINS.usdt_trc20.to, value: v, block_timestamp: ctx.now(), token_info: { address: 'TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t' }, ...o });
    net.trc = [U('t0', row(a.id).want, { token_info: { address: 'TFake' } }), U('t1', row(a.id).want, { to: 'TOther' }), U('t2', '900000000')]; assert.equal(await sweep(), 0); assert.equal((await paid(a.id)).paid, false);
    net.down = true; assert.equal(await sweep(), 0); net.down = false;
    net.trc.push(U('t3', row(a.id).want)); assert.equal(await sweep(), 1); assert.equal((await paid(a.id)).paid, true); assert.equal((await paid(b.id)).paid, false); assert.equal(await sweep(), 0, 'the same transfer is not counted twice');
    assert.equal((await get('feed?after=0', obs)).json.items.pop().cur, 'USDT'); assert.ok(calls('sendMessage').some((c) => c.chat_id === 777 && /USDT/.test(c.text) && /на игры/.test(c.text)));
    // биржа удержала пару центов: ждущий один и сумма близкая
    net.trc.push(U('t4', String(Number(row(b.id).want) - 100000))); assert.equal(await sweep(), 1); assert.ok(Math.abs(row(b.id).amt - 4.9) < 0.02, 'what really came');
    net.trc = [];
  });
  await test('TON, USDT on TON, SOL: by comment, by amount, by reference; bounced ones ignored', async () => {
    const a = await nw({ m: 'crypto', coin: 'ton', amt: 10 }), b = await nw({ m: 'crypto', coin: 'usdt_ton', amt: 3 }), c = await nw({ m: 'crypto', coin: 'sol', amt: 10 }), T = () => Math.floor(ctx.now() / 1000);
    net.ton = [{ hash: 'x0', now: T(), in_msg: { source: '0:a', value: row(a.id).want, bounced: true } }, { hash: 'x1', now: T(), in_msg: { source: '0:b', value: '1', message_content: { decoded: { comment: 'реклама' } } } }]; assert.equal(await sweep(), 0);
    net.ton.push({ hash: 'x2', now: T(), in_msg: { source: '0:c', value: '1500000000', message_content: { decoded: { comment: row(a.id).ref } } } });
    net.jet = [{ transaction_hash: 'j1', transaction_now: T(), amount: row(b.id).want, transaction_aborted: false }]; net.sol = [{ sig: 's1', at: T(), n: 60000000, ref: row(c.id).ref }];
    assert.equal(await sweep(), 3); assert.equal(row(a.id).amt, 1.5); assert.equal(row(b.id).st, 'paid'); assert.equal(row(c.id).amt, 0.06); assert.ok(Math.abs(row(c.id).usd - 12) < 1e-6);
    Object.assign(net, { ton: [], jet: [], sol: [] }); const n = net.log.length; await sweep(); assert.equal(net.log.filter((x, i) => i >= n && /toncenter|trongrid/.test(x[0])).length, 0, 'nobody is waiting: no requests');
  });
  await test('Monobank jar: by the code in the comment or by the amount; the token stays on the server', async () => {
    const a = await nw({ m: 'mono', cur: 'UAH', amt: 200, name: 'Олег' }); assert.match(a.url, /^https:\/\/send\.monobank\.ua\/jar\/TESTJAR\?a=200&t=/); assert.ok(!JSON.stringify(a).includes('test-token'));
    net.mono = [{ id: 'm0', time: Math.floor(ctx.now() / 1000), amount: -5000, currencyCode: 980 }, { id: 'm1', time: Math.floor(ctx.now() / 1000), amount: 25000, currencyCode: 980, comment: 'Yompix ' + row(a.id).ref }];
    assert.equal(await sweep(), 1); assert.deepEqual([row(a.id).amt, row(a.id).cur, row(a.id).usd], [250, 'UAH', 6.25]); net.mono = [];
  });
  await test('PayPal: only a verified, completed payment to our account counts, once; refund removes it', async () => {
    const a = await nw({ m: 'paypal', cur: 'EUR', amt: 10, name: 'Anna', msg: 'love the games' }), q = new URL(a.url).searchParams; assert.equal(q.get('business'), 'pay@example.com'); assert.equal(q.get('amount'), '10.00'); assert.equal(q.get('notify_url'), 'https://srv.example/api/don/ipn');
    const ipn = async (o) => { ctx._donRL.clear(); return (await fetch(base + '/api/don/ipn', { method: 'POST', headers: { 'content-type': 'application/x-www-form-urlencoded' }, body: new URLSearchParams({ custom: q.get('custom'), receiver_email: 'pay@example.com', payment_status: 'Completed', mc_currency: 'EUR', mc_gross: '10.00', txn_id: 'P1', ...o }).toString() })).status; };
    net.pp = 'INVALID'; assert.equal(await ipn(), 200); net.pp = 'VERIFIED'; await ipn({ receiver_email: 'thief@example.com' }); await ipn({ payment_status: 'Pending', pending_reason: 'unilateral' }); await ipn({ mc_gross: '-5' }); await ipn({ custom: 'other' }); assert.equal(row(a.id).st, 'new');
    net.down = true; assert.equal(await ipn(), 500, 'PayPal will send it again'); net.down = false;
    await ipn(); await ipn(); assert.equal(row(a.id).st, 'paid'); assert.equal(ctx.db.get("SELECT COUNT(*) AS n FROM don WHERE charge='pp:P1'").n, 1); assert.ok(net.log.some(([u, o]) => /ipnpb/.test(u) && o.body.startsWith('cmd=_notify-validate&custom=')));
    await ipn({ payment_status: 'Refunded', parent_txn_id: 'P1', txn_id: 'P2', mc_gross: '-10.00' }); assert.equal(row(a.id).st, 'refund'); ctx._donPub = null; assert.ok(!JSON.stringify((await get('page')).json).includes('Anna'));
    const y = await nw({ m: 'paypal', cur: 'JPY', amt: 1000 }); assert.equal(new URL(y.url).searchParams.get('amount'), '1000'); ctx._donRL.clear(); assert.equal((await post('new', { m: 'paypal', cur: 'RUB', amt: 1000 })).json.err, 'method');
  });
  await test('bank link (PUMB): shown only when set; the owner confirms with one button; strangers cannot', async () => {
    assert.equal((await post('panel', { act: 'cfg', v: { card: 'javascript:alert(1)' } }, panel)).json.err, 'link'); ctx._donRL.clear(); assert.equal((await post('new', { m: 'card', cur: 'UAH', amt: 100 })).json.err, 'method');
    await post('panel', { act: 'cfg', v: { card: 'https://bank.example/zbir/abc' } }, panel); ctx._donPub = null; assert.ok((await get('page')).json.methods.some((m) => m.id === 'card'));
    const a = await nw({ m: 'card', cur: 'UAH', amt: 200, name: 'Олег', msg: 'с ПУМБ' }); assert.equal(a.url, 'https://bank.example/zbir/abc'); assert.match(a.code, /^YD/);
    const n0 = calls('sendMessage').length; assert.ok((await post('sent', { id: a.id })).json.ok); assert.ok((await post('sent', { id: a.id })).json.ok); assert.equal((await post('sent', { id: 'nope' })).json.ok, false);
    const ms = calls('sendMessage').slice(n0); assert.equal(ms.length, 1, 'asked once'); assert.ok(ms[0].chat_id === 777 && ms[0].text.includes(a.code));
    const press = (from, d) => wh({ callback_query: { id: 'c' + up, from: { id: from }, data: d, message: { message_id: 5, chat: { id: 777 } } } });
    await press(5, 'don:ok:' + a.id); assert.equal((await paid(a.id)).paid, false); await press(777, 'don:no:' + a.id); assert.equal((await paid(a.id)).paid, false);
    await press(777, 'don:ok:' + a.id); await press(777, 'don:ok:' + a.id); await press(777, 'don:no:' + a.id); assert.equal((await paid(a.id)).paid, true); assert.equal(ctx.db.get("SELECT COUNT(*) AS n FROM don WHERE charge=?", 'card:' + a.id).n, 1);
    const x = await nw({ m: 'crypto', coin: 'ton', amt: 5 }); await press(777, 'don:ok:' + x.id); assert.equal((await paid(x.id)).paid, false, 'only bank transfers are confirmed by hand');
  });
  await test('a goal in hryvnias counts everything at the current rate', async () => {
    env.advance(1000); await post('panel', { act: 'goal', v: { on: true, title: 'Сервер', need: 5000, cur: 'UAH', reset: true } }, panel); env.advance(1000);
    await post('panel', { act: 'add', name: 'И', amt: 300, cur: 'UAH' }, panel); const j = (await post('panel', { act: 'add', name: 'И', amt: 10, cur: 'USD' }, panel)).json; assert.deepEqual([j.goal.have, j.goal.cur], [700, 'UAH']);
    assert.equal((await post('panel', { act: 'add', amt: 5, cur: 'XXX' }, panel)).json.err, 'amount');
  });
  await test('/donatreset: old links stop working', async () => {
    await wh({ message: { message_id: 3, from: { id: 777, first_name: 'O' }, chat: { id: 777, type: 'private' }, text: '/donatreset' } });
    assert.equal((await get('feed', obs)).status, 403); assert.equal((await get('panel', panel)).status, 403);
  });
  await test('rate limit on new invoices', async () => { let last; for (let i = 0; i < 14; i++) last = await post('new', { amt: 100 }); assert.equal(last.status, 429); });
  await env.close(); summary();
})();
