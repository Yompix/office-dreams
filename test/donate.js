'use strict';
/* 31 дек: донаты (server/donate.js, страницы — apps/donate): счёт, оплата один раз, фильтр, окно OBS, панель. */
const assert = require('assert');
const { makeEnv, httpJson, test, summary } = require('./lib.js');
(async () => {
  const env = await makeEnv({ ADMIN_TG_IDS: '777' }), { ctx, base, cfg } = env;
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
    for (const stars of [0, 49, 10001, 50.5, '1e9', -5, null, 'abc']) assert.equal((await post('new', { stars })).json.err, 'amount', String(stars));
    assert.equal((await post('new', { stars: 100, hp: 'bot' })).status, 400);
  });
  await test('checkout: exact amount, own invoice, not paid twice; the alert comes once', async () => {
    const r = (await post('new', { stars: 100, name: '  Лена\u202e ', msg: 'Удачи с   игрой!\n' })).json, inv = calls('createInvoiceLink').pop();
    assert.match(inv.title, /Yompix Games/); assert.equal(inv.currency, 'XTR'); assert.equal((await get('st?id=' + r.id)).json.paid, false);
    const q = async (o) => { await wh({ pre_checkout_query: Object.assign({ id: 'q' + up, from: { id: 501 }, currency: 'XTR', total_amount: 100, invoice_payload: inv.payload }, o) }); return calls('answerPreCheckoutQuery').pop().ok; };
    assert.equal(await q({}), true); assert.equal(await q({ total_amount: 1 }), false); assert.equal(await q({ invoice_payload: 'don:AAAAAAAAAAAA' }), false); assert.equal(await q({ currency: 'USD' }), false);
    const from = { id: 501, first_name: 'Иван Петров', language_code: 'ru' };
    await pay(from, inv.payload, 100, 'c1'); await pay(from, inv.payload, 100, 'c1');
    assert.equal(await q({}), false, 'already paid');
    assert.equal((await get('st?id=' + r.id)).json.paid, true);
    const f = (await get('feed?after=0', obs)).json; assert.deepEqual(f.items.map((i) => [i.name, i.msg, i.stars]), [['Лена', 'Удачи с игрой!', 100]]);
    assert.equal((await get('feed?after=' + f.max, obs)).json.items.length, 0);
    const sp = (await httpJson(base, 'GET', '/api/games/sponsors')).json; assert.deepEqual(sp.list, [{ name: 'Лена', stars: 100 }], 'counts for the site wall, under the typed name');
    assert.ok(calls('sendMessage').some((c) => c.chat_id === 777 && /Донат 100/.test(c.text))); assert.equal(ctx.db.get('SELECT 1 AS x FROM purchases WHERE uid=501'), undefined);
  });
  await test('no name: the Telegram name is not made public', async () => {
    await donate({ stars: 50, msg: 'тихо' }, 'c2', { id: 502, first_name: 'Секретное Имя' });
    const s = JSON.stringify([(await get('page')).json, (await get('feed?after=0', obs)).json, (await httpJson(base, 'GET', '/api/games/sponsors')).json]); assert.ok(!s.includes('Секретное'));
  });
  await test('filter: bad text is kept off the stream and the page, the owner can release it', async () => {
    const seq = (await get('feed?after=0', obs)).json.max;
    await donate({ stars: 60, name: 'Гость', msg: 'иди на хуй' }, 'c3'); await donate({ stars: 60, name: 'сука', msg: 'привет' }, 'c4', { id: 504, first_name: 'Б' }); await donate({ stars: 60, name: 'Реклама', msg: 'заходи на site.ru' }, 'c5');
    const f = (await get('feed?after=' + seq, obs)).json.items; assert.deepEqual(f.map((i) => [i.name, i.msg]), [['Гость', ''], ['', ''], ['Реклама', '']]);
    ctx._donPub = null; assert.ok(!/хуй|сука|site\.ru/.test(JSON.stringify((await get('page')).json)));
    const p = (await get('panel', panel)).json, d = p.list.find((x) => x.msg === 'заходи на site.ru'); assert.equal(d.held, 'ссылка');
    await post('panel', { act: 'show', id: d.id }, panel); const g = (await get('feed?after=' + (seq + 3), obs)).json.items; assert.equal(g[0].msg, 'заходи на site.ru');
  });
  await test('html in text stays text for the owner message', async () => {
    await donate({ stars: 70, name: '<b>x', msg: '<img src=x onerror=1>' }, 'c6'); const t = calls('sendMessage').filter((c) => c.chat_id === 777).pop().text; assert.ok(t.includes('&lt;img') && !t.includes('<img'));
  });
  await test('goal, pause, skip, hide, by hand, limits of settings', async () => {
    env.advance(1000); let j = (await post('panel', { act: 'goal', v: { on: true, title: 'Микрофон', need: 500 } }, panel)).json; assert.deepEqual(j.goal, { title: 'Микрофон', need: 500, have: 0 });
    env.advance(1000); await donate({ stars: 200, name: 'А' }, 'c7'); assert.equal((await get('feed', obs)).json.goal.have, 200);
    j = (await post('panel', { act: 'add', name: 'Б', label: '200 ₴', msg: 'с карты', stars: 30 }, panel)).json; assert.equal(j.goal.have, 230); assert.equal(j.list[0].hand, true); assert.equal(j.sum.all.s, 50 + 100 + 180 + 70 + 200, 'manual ones are not Stars income');
    assert.equal((await post('panel', { act: 'del', id: j.list[1].id }, panel)).json.err, 'gone', 'a paid donation cannot be deleted'); assert.equal((await post('panel', { act: 'del', id: j.list[0].id }, panel)).json.goal.have, 200);
    j = (await post('panel', { act: 'cfg', v: { paused: true, min: 1, dur: 999, vol: 'x' } }, panel)).json; assert.deepEqual([j.cfg.min, j.cfg.dur, j.cfg.vol], [10, 30, 70]);
    await post('panel', { act: 'test', stars: 250 }, panel); assert.equal((await get('feed?after=0', obs)).json.items.length, 0);
    await post('panel', { act: 'cfg', v: { paused: false } }, panel); assert.ok((await get('feed?after=0', obs)).json.items.length > 0);
    await post('panel', { act: 'skip' }, panel); assert.equal((await get('feed?after=0', obs)).json.items.length, 0);
    const id = j.list.find((x) => x.name === 'А').id; await post('panel', { act: 'hide', id }, panel); assert.ok(!(await get('feed', obs)).json.last.some((x) => x.name === 'А'));
  });
  await test('an invoice paid twice or a lost row: the money is still recorded', async () => {
    const n0 = (await get('panel', panel)).json.sum.all.n; await post('new', { stars: 80, name: 'В' }); const inv = calls('createInvoiceLink').pop();
    await pay({ id: 9, first_name: 'a' }, inv.payload, 80, 'd1'); await pay({ id: 10, first_name: 'b' }, inv.payload, 80, 'd2'); await pay({ id: 11, first_name: 'c' }, 'don:ZZZZZZZZZZZZ', 80, 'd3');
    assert.equal((await get('panel', panel)).json.sum.all.n, n0 + 3);
  });
  await test('/donatreset: old links stop working', async () => {
    await wh({ message: { message_id: 3, from: { id: 777, first_name: 'O' }, chat: { id: 777, type: 'private' }, text: '/donatreset' } });
    assert.equal((await get('feed', obs)).status, 403); assert.equal((await get('panel', panel)).status, 403);
  });
  await test('rate limit on new invoices', async () => { let last; for (let i = 0; i < 14; i++) last = await post('new', { stars: 100 }); assert.equal(last.status, 429); });
  await env.close(); summary();
})();
