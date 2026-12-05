'use strict';
/* 6 дек: аккаунты, отзывы и спонсорство сайта студии (server/site.js). */
const assert = require('assert');
const { makeEnv, httpJson, test, summary } = require('./lib.js');

(async () => {
  const env = await makeEnv();
  const { base, ctx } = env;
  const wh = (u) => httpJson(base, 'POST', '/tg/' + ctx.cfg.webhookSecret, u, { 'x-telegram-bot-api-secret-token': ctx.cfg.webhookSecret });
  let A, B;
  console.log('Studio site');
  await test('account: create, read, save; the server keeps only known fields', async () => {
    const r = await httpJson(base, 'POST', '/api/site/acc', { data: { xp: 40, wish: ['hts', 'x<y', 'dub'], nick: 'Тимур<script>', evil: 1, f: { patron: 1, 'a b': 1 } } });
    assert.equal(r.status, 200);
    A = r.json; assert.match(A.id, /^[A-Za-z0-9_-]{12}$/); assert.ok(A.key.length >= 20);
    assert.deepEqual(A.data.wish, ['hts', 'dub']); assert.equal(A.data.nick, 'Тимурscript'); assert.equal(A.data.evil, undefined); assert.deepEqual(A.data.f, { patron: 1 });
    const H = { authorization: 'Bearer ' + A.id + '.' + A.key };
    assert.equal((await httpJson(base, 'PUT', '/api/site/me', { data: { xp: 99, own: ['minus'], nick: 'Тим' } }, H)).status, 200);
    const me = (await httpJson(base, 'GET', '/api/site/me', undefined, H)).json;
    assert.equal(me.data.xp, 99); assert.deepEqual(me.data.own, ['minus']); assert.equal(me.sup, 0);
    assert.equal(ctx.db.get('SELECT key_hash FROM site_accounts WHERE id=?', A.id).key_hash.length, 64, 'only a hash of the key is stored');
  });
  await test('account: a wrong key or a missing key is refused', async () => {
    assert.equal((await httpJson(base, 'GET', '/api/site/me', undefined, { authorization: 'Bearer ' + A.id + '.' + 'x'.repeat(32) })).status, 401);
    assert.equal((await httpJson(base, 'GET', '/api/site/me')).status, 401);
    assert.equal((await httpJson(base, 'PUT', '/api/site/me', { data: {} })).status, 401);
  });
  await test('reviews: one per account and project, editable; scores count it once', async () => {
    B = (await httpJson(base, 'POST', '/api/site/acc', { data: { nick: 'Оля' } })).json;
    const HA = { authorization: 'Bearer ' + A.id + '.' + A.key }, HB = { authorization: 'Bearer ' + B.id + '.' + B.key };
    assert.equal((await httpJson(base, 'POST', '/api/site/reviews', { pid: 'hts', up: true, text: 'Страшно!' })).status, 401);
    await httpJson(base, 'POST', '/api/site/reviews', { pid: 'hts', up: false, text: 'Сложно', lang: 'ru' }, HA);
    let r = (await httpJson(base, 'POST', '/api/site/reviews', { pid: 'hts', up: true, text: 'Передумал — супер' }, HA)).json;
    assert.equal(r.up, 1); assert.equal(r.down, 0); assert.equal(r.mine.text, 'Передумал — супер');
    r = (await httpJson(base, 'POST', '/api/site/reviews', { pid: 'hts', up: false }, HB)).json;
    assert.equal(r.up, 1); assert.equal(r.down, 1); assert.equal(r.list.length, 2);
    assert.equal(r.list.find((x) => x.me).nick, 'Оля');
    assert.equal((await httpJson(base, 'POST', '/api/site/reviews', { pid: '../x', up: true }, HB)).status, 400);
    const sc = (await httpJson(base, 'GET', '/api/site/scores')).json;
    assert.deepEqual(sc.scores.hts, { up: 1, down: 1 });
  });
  await test('reviews: the owner hides one with /revhide', async () => {
    ctx.cfg.adminTgIds = [5550]; const owner = 5550;
    assert.ok(owner, 'test config has an owner');
    await wh({ update_id: 9901, message: { message_id: 1, from: { id: owner }, chat: { id: owner, type: 'private' }, text: '/revhide ' + B.id + ' hts' } });
    await new Promise((r) => setTimeout(r, 60));
    const r = (await httpJson(base, 'GET', '/api/site/reviews?pid=hts')).json;
    assert.equal(r.list.length, 1); assert.equal(r.down, 0);
  });
  await test('sponsor: /start games_<id> links Telegram, paid stars make the site account a sponsor', async () => {
    await wh({ update_id: 9902, message: { message_id: 2, from: { id: 8801, first_name: 'Тимур' }, chat: { id: 8801, type: 'private' }, text: '/start games_' + A.id } });
    await new Promise((r) => setTimeout(r, 80));
    const inv = env.mock.calls.filter((c) => c.method === 'createInvoiceLink' && c.body.payload.startsWith('8801:gdonate:')).map((c) => c.body);
    assert.equal(inv.length, 5);
    const pay = { update_id: 9903, message: { message_id: 3, from: { id: 8801, first_name: 'Тимур' }, chat: { id: 8801, type: 'private' }, successful_payment: { currency: 'XTR', total_amount: 250, invoice_payload: inv[2].payload, telegram_payment_charge_id: 'site-ch1' } } };
    await wh(pay);
    await new Promise((r) => setTimeout(r, 80));
    const me = (await httpJson(base, 'GET', '/api/site/me', undefined, { authorization: 'Bearer ' + A.id + '.' + A.key })).json;
    assert.equal(me.sup, 250); assert.equal(me.tg, true);
    const rv = (await httpJson(base, 'GET', '/api/site/reviews?pid=hts')).json;
    assert.equal(rv.list[0].sup, true, 'the sponsor mark shows on reviews');
    ctx.cache.gsponsors = null;
    assert.ok((await httpJson(base, 'GET', '/api/games/sponsors')).json.month >= 250, 'monthly total for the site goal');
  });
  await test('wallet: top-up = paid stars, buying spends them once, equip only owned, others see it on reviews', async () => {
    const HA = { authorization: 'Bearer ' + A.id + '.' + A.key }, HB = { authorization: 'Bearer ' + B.id + '.' + B.key };
    let r = (await httpJson(base, 'GET', '/api/site/me', undefined, HA)).json;
    assert.equal(r.bal, 250); assert.deepEqual(r.items, []);
    assert.equal((await httpJson(base, 'POST', '/api/site/buy', { item: 'f_fire' }, HB)).json.err, 'link', 'no Telegram — no wallet');
    assert.equal((await httpJson(base, 'POST', '/api/site/buy', { item: 'f_gold_free' }, HA)).status, 400);
    assert.equal((await httpJson(base, 'POST', '/api/site/buy', { item: '__proto__' }, HA)).status, 400);
    r = (await httpJson(base, 'POST', '/api/site/buy', { item: 'f_rainbow' }, HA)).json;
    assert.equal(r.ok, true); assert.equal(r.bal, 100); assert.deepEqual(r.equip, { frame: 'f_rainbow' });
    r = (await httpJson(base, 'POST', '/api/site/buy', { item: 'f_rainbow' }, HA)).json;
    assert.equal(r.bal, 100, 'buying again costs nothing');
    const two = await Promise.all([httpJson(base, 'POST', '/api/site/buy', { item: 'b_city' }, HA), httpJson(base, 'POST', '/api/site/buy', { item: 'b_stars' }, HA)]);
    assert.equal(two.filter((x) => x.json.ok).length, 1, 'two tabs cannot spend the same stars');
    r = (await httpJson(base, 'POST', '/api/site/buy', { item: 'f_fire' }, HA)).json;
    assert.equal(r.err, 'money'); assert.equal(r.bal, 25);
    assert.equal((await httpJson(base, 'POST', '/api/site/equip', { slot: 'frame', item: 'f_fire' }, HA)).status, 400, 'cannot wear what you do not own');
    assert.equal((await httpJson(base, 'POST', '/api/site/equip', { slot: 'bg', item: 'f_rainbow' }, HA)).status, 400, 'wrong slot');
    r = (await httpJson(base, 'POST', '/api/site/equip', { slot: 'frame', item: null }, HA)).json;
    assert.equal(r.equip.frame, undefined);
    await httpJson(base, 'POST', '/api/site/equip', { slot: 'frame', item: 'f_rainbow' }, HA);
    const rv = (await httpJson(base, 'GET', '/api/site/reviews?pid=hts')).json;
    assert.equal(rv.list[0].eq.frame, 'f_rainbow');
    // ещё оплата — баланс растёт
    const inv = env.mock.calls.filter((c) => c.method === 'createInvoiceLink' && c.body.payload.startsWith('8801:gdonate:')).map((c) => c.body);
    await wh({ update_id: 9904, message: { message_id: 4, from: { id: 8801, first_name: 'Тимур' }, chat: { id: 8801, type: 'private' }, successful_payment: { currency: 'XTR', total_amount: 100, invoice_payload: inv[1].payload, telegram_payment_charge_id: 'site-ch2' } } });
    await new Promise((res) => setTimeout(res, 80));
    r = (await httpJson(base, 'GET', '/api/site/me', undefined, HA)).json;
    assert.equal(r.bal, 125); assert.equal(r.sup, 350);
    const thanks = env.mock.calls.filter((c) => c.method === 'sendMessage' && c.body.chat_id === 8801).pop();
    assert.match(thanks.body.text, /125/, 'the bot tells the new site balance');
  });
  await test('account creation is rate-limited per address', async () => {
    let st = 200;
    for (let i = 0; i < 10 && st === 200; i++) st = (await httpJson(base, 'POST', '/api/site/acc', {})).status;
    assert.equal(st, 429);
  });
  await env.close();
  summary();
  process.exit(0);
})();
