'use strict';
/* 6 дек: аккаунты, отзывы и спонсорство сайта студии (server/site.js). */
const assert = require('assert');
const { makeEnv, httpJson, test, summary } = require('./lib.js');

(async () => {
  const env = await makeEnv();
  const { base, ctx } = env;
  ctx.siteMxCheck = async (d) => !/nomx/.test(d);   // без сети: почта есть у всех доменов, кроме «nomx»
  const wh = (u) => httpJson(base, 'POST', '/tg/' + ctx.cfg.webhookSecret, u, { 'x-telegram-bot-api-secret-token': ctx.cfg.webhookSecret });
  let A, B;
  console.log('Studio site');
  await test('account: create, read, save; the server keeps only known fields', async () => {
    const r = await httpJson(base, 'POST', '/api/site/acc', { data: { xp: 40, wish: ['hts', 'x<y', 'dub'], nick: 'Tim<script>', evil: 1, f: { patron: 1, 'a b': 1 } } });
    assert.equal(r.status, 200);
    A = r.json; assert.match(A.id, /^[A-Za-z0-9_-]{12}$/); assert.ok(A.key.length >= 20);
    assert.deepEqual(A.data.wish, ['hts', 'dub']); assert.equal(A.data.nick, 'Timscript'); assert.equal(A.data.evil, undefined); assert.deepEqual(A.data.f, { patron: 1 });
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
  await test('author games: draft, images, send for review, owner approves, store shows the approved version only', async () => {
    const HB = { authorization: 'Bearer ' + B.id + '.' + B.key }, HA = { authorization: 'Bearer ' + A.id + '.' + A.key };
    const PNG = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';
    assert.equal((await httpJson(base, 'POST', '/api/site/img', { data: PNG })).status, 401);
    assert.equal((await httpJson(base, 'POST', '/api/site/img', { data: Buffer.from('<svg onload=alert(1)>').toString('base64') }, HB)).json.err, 'img', 'only real images');
    const img = (await httpJson(base, 'POST', '/api/site/img', { data: PNG }, HB)).json.id;
    assert.match(img, /^[a-z0-9]{16}$/);
    const raw = await fetch(base + '/api/site/img/' + img);
    assert.equal(raw.headers.get('content-type'), 'image/png'); assert.equal(raw.headers.get('access-control-allow-origin'), '*');
    const foreign = (await httpJson(base, 'POST', '/api/site/img', { data: PNG }, HA)).json.id;
    // 5 дек: разработчик — только с входом; без профиля разработчика на проверку не отправить
    let d = (await httpJson(base, 'POST', '/api/site/dev', { name: 'Лесник' }, HB)).json;
    assert.equal(d.err, 'login', 'no login — cannot become a developer');
    ctx.db.run("INSERT INTO site_mail(email,acc,ph,ts) VALUES('b@x.io',?,'x',0)", B.id);
    assert.equal((await httpJson(base, 'GET', '/api/site/dev', undefined, HB)).json.can, true);
    assert.equal((await httpJson(base, 'POST', '/api/site/dev', { name: 'Yompix Games' }, HB)).json.err, 'ours', 'cannot pose as the studio');
    let r0 = (await httpJson(base, 'POST', '/api/site/mygame', { game: { title: 'Проба', short: 'Проба проба проба', about: 'Проба. '.repeat(20), cover: img, links: [{ k: 'itch', url: 'https://a.itch.io/b' }], langs: ['ru'], agree: true }, send: true }, HB)).json;
    assert.equal(r0.err, 'dev', 'no developer profile — no sending');
    ctx.db.run('DELETE FROM site_games WHERE id=?', r0.game.id);
    d = (await httpJson(base, 'POST', '/api/site/dev', { name: 'Лесник', about: 'Делаю хорроры', site: 'javascript:x' }, HB)).json;
    assert.equal(d.ok, true); assert.equal(d.dev.name, 'Лесник'); assert.equal(d.dev.site, '', 'only https links');
    assert.equal((await httpJson(base, 'GET', '/api/site/mygames', undefined, HB)).json.dev.name, 'Лесник');
    let r = (await httpJson(base, 'POST', '/api/site/mygame', { game: { title: 'Тёмный лес', short: 'Коротко', about: 'мало', cover: foreign, links: [{ k: 'itch', url: 'javascript:alert(1)' }, { k: 'evil', url: 'http://x.com' }] }, send: true }, HB)).json;
    assert.equal(r.err, 'missing'); assert.deepEqual(r.missing, ['short', 'about', 'cover', 'links', 'langs', 'agree'], 'someone else’s picture and bad links are dropped');
    const id = r.game.id; assert.match(id, /^u-[a-z0-9]{8}$/);
    ctx.siteLinkCheck = async () => false;   // ссылки «не открываются» — автопроверка не пропускает, решает владелец
    const full = { langs: ['ru', 'en', 'xx'], title: 'Тёмный лес', kind: 'games', genres: ['horror', 'nope'], short: 'Страшная прогулка по лесу ночью', about: 'Ты идёшь по лесу. '.repeat(5), cover: img, shots: [img], play: 'https://example.itch.io/forest', links: [{ k: 'gp', url: 'https://play.google.com/store/apps/details?id=x' }], contact: '@me', agree: true, feats: 'Темно\nСтрашно' };
    const calls0 = env.mock.calls.length;
    r = (await httpJson(base, 'POST', '/api/site/mygame/' + id, { game: full, send: true }, HB)).json;
    assert.equal(r.ok, true); assert.equal(r.game.state, 'pending'); assert.deepEqual(r.game.draft.genres, ['horror']); assert.deepEqual(r.game.draft.langs, ['ru', 'en']); assert.deepEqual(r.game.draft.feats, ['Темно', 'Страшно']);
    const note = env.mock.calls.slice(calls0).find((c) => c.method === 'sendMessage' && /Игра ждёт тебя/.test(c.body.text));
    assert.ok(note && note.body.text.includes('/gameok ' + id), 'the owner gets it in the bot');
    assert.match(note.body.text, /не открываются/, 'with the reason the auto-check stopped it');
    await httpJson(base, 'POST', '/api/site/mygame/' + id, { game: full, send: true }, HB);
    assert.equal(env.mock.calls.slice(calls0).filter((c) => c.method === 'sendMessage' && /Игра ждёт тебя/.test(c.body.text)).length, 1, 'pressing again does not spam the owner');
    assert.equal((await httpJson(base, 'POST', '/api/site/mygame/' + id, { game: full }, HA)).status, 404, 'cannot edit someone else’s game');
    assert.equal((await httpJson(base, 'GET', '/api/site/games')).json.games.length, 0, 'nothing in the store before approval');
    const pv = r.game.pv;
    assert.equal((await httpJson(base, 'GET', '/api/site/game/' + id + '?pv=' + pv)).json.game.title, 'Тёмный лес');
    assert.equal((await httpJson(base, 'GET', '/api/site/game/' + id + '?pv=wrong')).status, 404);
    // автор поменял после отправки — проверка снята, одобрить можно только отправленное
    await httpJson(base, 'POST', '/api/site/mygame/' + id, { game: { ...full, title: 'Подмена' } }, HB);
    const own = (t) => wh({ update_id: 9950 + Math.floor(Math.random() * 1e4), message: { message_id: 9, from: { id: 5550 }, chat: { id: 5550, type: 'private' }, text: t } });
    await own('/gameok ' + id); await new Promise((res) => setTimeout(res, 80));
    ctx.cache.siteGames = null;
    let g = (await httpJson(base, 'GET', '/api/site/games')).json.games;
    assert.equal(g.length, 1); assert.equal(g[0].title, 'Тёмный лес', 'the approved version is what was sent'); assert.equal(g[0].contact, undefined, 'contact is private'); assert.equal(g[0].dev, 'Лесник', 'the developer profile name');
    // правка живой игры: в магазине остаётся прежняя
    await httpJson(base, 'POST', '/api/site/mygame/' + id, { game: { ...full, title: 'Тёмный лес 2' }, send: true }, HB);
    ctx.cache.siteGames = null;
    assert.equal((await httpJson(base, 'GET', '/api/site/games')).json.games[0].title, 'Тёмный лес');
    await own('/gameno ' + id + ' Нет скриншотов игры'); await new Promise((res) => setTimeout(res, 80));
    const mine = (await httpJson(base, 'GET', '/api/site/mygames', undefined, HB)).json.games[0];
    assert.equal(mine.state, 'rejected'); assert.equal(mine.note, 'Нет скриншотов игры'); assert.equal(mine.live, true);
    await httpJson(base, 'POST', '/api/site/gview', { id }); await httpJson(base, 'POST', '/api/site/gview', { id });
    assert.equal((await httpJson(base, 'GET', '/api/site/mygames', undefined, HB)).json.games[0].stats.views, 1, 'one view per address per day');
    await own('/gamehide ' + id); await new Promise((res) => setTimeout(res, 80));
    ctx.cache.siteGames = null;
    assert.equal((await httpJson(base, 'GET', '/api/site/games')).json.games.length, 0);
  });
  const own = (t) => wh({ update_id: 20000 + Math.floor(Math.random() * 1e6), message: { message_id: 9, from: { id: 5550 }, chat: { id: 5550, type: 'private' }, text: t } });
  const sleep = (ms) => new Promise((res) => setTimeout(res, ms));
  const PNG = 'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==';
  const good = (img, o) => Object.assign({ langs: ['en'], title: 'Pixel Run', kind: 'games', genres: ['arcade'], short: 'Run, jump, collect coins', about: 'A small arcade game about running. '.repeat(3), cover: img, play: 'https://someone.itch.io/pixel-run', links: [], agree: true }, o || {});
  let G;   // игра Б, опубликованная автопроверкой
  await test('auto-check: clean game goes live at once; swearing, 18+, unknown hosts or dead links wait for the owner', async () => {
    const HB = { authorization: 'Bearer ' + B.id + '.' + B.key };
    const img = (await httpJson(base, 'POST', '/api/site/img', { data: PNG }, HB)).json.id;
    const checked = [];
    ctx.siteLinkCheck = async (u) => { checked.push(u); return true; };
    const c0 = env.mock.calls.length;
    const r = (await httpJson(base, 'POST', '/api/site/mygame', { game: good(img), send: true }, HB)).json;
    assert.equal(r.game.state, 'live'); assert.equal(r.game.auto, 'ok'); assert.deepEqual(checked, ['https://someone.itch.io/pixel-run']);
    G = r.game.id; ctx.cache.siteGames = null;
    assert.ok((await httpJson(base, 'GET', '/api/site/games')).json.games.some((g) => g.id === G), 'in the store without the owner');
    assert.ok(env.mock.calls.slice(c0).some((c) => c.method === 'sendMessage' && /Автопроверка опубликовала/.test(c.body.text) && c.body.text.includes('/gamehide ' + G)), 'the owner is told and can hide it');
    ctx.siteRL = null;   // в жизни — не больше 6 отправок в час; здесь отправок больше
    const wait = async (o, re) => { const x = (await httpJson(base, 'POST', '/api/site/mygame', { game: good(img, o), send: true }, HB)).json; assert.equal(x.game.state, 'pending', JSON.stringify(o)); assert.match(x.game.auto, re); return x.game.id; };
    await wait({ title: 'Бля игра', short: 'Короче, бегай быстро' }, /мат/);
    await wait({ about: 'Run in the forest at night. Hentai mode inside! '.repeat(2) }, /18\+/);
    // с меткой 18+ мат, взрослое и казино в игре не останавливают автопроверку (владелец, 7 дек: «как в Стиме»)
    const adult = (await httpJson(base, 'POST', '/api/site/mygame', { game: good(img, { title: 'Ночной город 18', age18: true, about: 'Бандиты, казино и погони по ночному городу. Мат, кровь, эротика — игра только для взрослых.' }), send: true }, HB)).json;
    assert.equal(adult.game.state, 'live', JSON.stringify(adult.game.auto)); assert.equal(adult.game.draft.age18, true); assert.equal(adult.game.draft.age16, true);
    ctx.db.run('DELETE FROM site_games WHERE id=?', adult.game.id); ctx.cache.siteGames = null; ctx.siteRL = null;
    await wait({ play: 'https://free-games.example.ru/run' }, /незнакомые сайты: free-games\.example\.ru/);
    ctx.siteLinkCheck = async () => false;
    await wait({ title: 'Run 2' }, /не открываются/);
    ctx.siteLinkCheck = async () => true;
    const hts = await wait({ title: 'Hush Till Six 2' }, /название как у игр студии/);
    // чистить, чтобы не упереться в 10 игр на автора
    ctx.db.run("DELETE FROM site_games WHERE acc=? AND state='pending' AND id<>?", B.id, hts);
    const sky = (await httpJson(base, 'POST', '/api/site/mygame', { game: good(img, { title: 'Небо', about: 'Бег по небу и по крышам. Собирай звёзды, не падай. Небо ждёт тебя.' }), send: true }, HB)).json;
    assert.ok(sky.game, JSON.stringify(sky)); assert.equal(sky.game.state, 'live', '«небо» — не мат: проверка по началу слова, а не по куску внутри');
    ctx.db.run('DELETE FROM site_games WHERE id IN (?, ?)', hts, sky.game.id);
  });
  await test('languages: the author picks language codes; «no text» stands alone', async () => {
    const HB = { authorization: 'Bearer ' + B.id + '.' + B.key };
    const one = (await httpJson(base, 'GET', '/api/site/mygames', undefined, HB)).json.games.find((g) => g.id === G);
    const r = (await httpJson(base, 'POST', '/api/site/mygame/' + G, { game: { ...one.draft, langs: ['de', 'none', 'ja'] } }, HB)).json;
    assert.deepEqual(r.game.draft.langs, ['none']);
    const r2 = (await httpJson(base, 'POST', '/api/site/mygame/' + G, { game: { ...one.draft, langs: 'English' } }, HB)).json;
    assert.deepEqual(r2.game.draft.langs, []);
    await httpJson(base, 'POST', '/api/site/mygame/' + G, { game: one.draft }, HB);
  });
  let PG;
  await test('paid games: links only for buyers, author gets 80%, tips, own game, promo shelf, payout request', async () => {
    const HA = { authorization: 'Bearer ' + A.id + '.' + A.key }, HB = { authorization: 'Bearer ' + B.id + '.' + B.key };
    ctx.siteLinkCheck = async () => true;
    const img = (await httpJson(base, 'POST', '/api/site/img', { data: PNG }, HB)).json.id;
    ctx.siteRL = null;
    const paid = good(img, { title: 'Paid Quest', price: 100, links: [{ k: 'itch', url: 'https://someone.itch.io/paid-quest/secret' }] });
    let r = (await httpJson(base, 'POST', '/api/site/mygame', { game: paid, send: true }, HB)).json;
    assert.equal(r.err, 'link', 'a paid game needs the author’s Telegram (earnings go there)');
    await wh({ update_id: 9960, message: { message_id: 2, from: { id: 8802, first_name: 'Оля' }, chat: { id: 8802, type: 'private' }, text: '/start games_' + B.id } });
    await sleep(60);
    r = (await httpJson(base, 'POST', '/api/site/mygame/' + r.game.id, { game: paid, send: true }, HB)).json;
    assert.equal(r.game.state, 'live'); PG = r.game.id; ctx.cache.siteGames = null;
    const shop = (await httpJson(base, 'GET', '/api/site/games')).json.games.find((g) => g.id === PG);
    assert.equal(shop.price, 100); assert.equal(shop.locked, true); assert.equal(shop.play, ''); assert.equal(shop.links[0].url, '', 'the store never shows paid links');
    assert.equal((await httpJson(base, 'GET', '/api/site/gamelinks/' + PG, undefined, HA)).json.err, 'buy');
    assert.equal((await httpJson(base, 'GET', '/api/site/gamelinks/' + PG, undefined, HB)).json.links[0].url, 'https://someone.itch.io/paid-quest/secret', 'the author sees own links');
    assert.equal((await httpJson(base, 'POST', '/api/site/pay', { id: PG, kind: 'buy' }, HB)).json.err, 'own');
    assert.equal((await httpJson(base, 'GET', '/api/site/me', undefined, HA)).json.bal, 125);
    const two = await Promise.all([httpJson(base, 'POST', '/api/site/pay', { id: PG, kind: 'buy' }, HA), httpJson(base, 'POST', '/api/site/pay', { id: PG, kind: 'buy' }, HA)]);
    assert.equal(two.filter((x) => x.json.ok && !x.json.have).length, 1, 'bought once');
    r = (await httpJson(base, 'GET', '/api/site/gamelinks/' + PG, undefined, HA)).json;
    assert.equal(r.links[0].url, 'https://someone.itch.io/paid-quest/secret');
    assert.equal((await httpJson(base, 'GET', '/api/site/me', undefined, HA)).json.bal, 25);
    assert.equal((await httpJson(base, 'POST', '/api/site/pay', { id: PG, kind: 'tip', amount: 30 }, HA)).status, 400, 'only listed tip amounts');
    assert.equal((await httpJson(base, 'POST', '/api/site/pay', { id: PG, kind: 'tip', amount: 50 }, HA)).json.err, 'money');
    assert.equal((await httpJson(base, 'POST', '/api/site/pay', { id: PG, kind: 'tip', amount: 25 }, HA)).json.bal, 0);
    const mg = (await httpJson(base, 'GET', '/api/site/mygames', undefined, HB)).json;
    assert.equal(mg.money.earned, 100, '80% of 100 + 80% of 25'); assert.equal(mg.games.find((g) => g.id === PG).stats.sales, 1, 'a tip is not a sale');
    assert.ok(env.mock.calls.some((c) => c.method === 'sendMessage' && c.body.chat_id === 8802 && /Купили/.test(c.body.text)), 'the author hears about a sale');
    assert.equal((await httpJson(base, 'GET', '/api/site/me', undefined, HB)).json.bal, 100, 'earnings are on the author’s wallet');
    assert.equal((await httpJson(base, 'POST', '/api/site/payout', { how: 'карта 4444' }, HB)).json.err, 'min');
    ctx.db.run("INSERT INTO site_ledger(tg,delta,kind,ref,ts) VALUES(8802,500,'earn',?,?)", PG, Date.now());
    r = (await httpJson(base, 'POST', '/api/site/payout', { how: 'карта 4444' }, HB)).json;
    assert.equal(r.ok, true); assert.equal(r.sum, 600); assert.equal(r.money.wait, 600);
    assert.equal((await httpJson(base, 'GET', '/api/site/me', undefined, HB)).json.bal, 0, 'requested stars are reserved');
    const pn = env.mock.calls.filter((c) => c.method === 'sendMessage' && /Заявка на вывод №/.test(c.body.text)).pop();
    assert.ok(pn && pn.body.text.includes('/payok ' + r.id));
    await own('/payno ' + r.id + ' нет реквизитов'); await sleep(80);
    assert.equal((await httpJson(base, 'GET', '/api/site/me', undefined, HB)).json.bal, 600, 'a refused payout comes back');
    r = (await httpJson(base, 'POST', '/api/site/promo', { id: PG }, HA)).json;
    assert.equal(r.ok, false, 'only the author promotes');
    r = (await httpJson(base, 'POST', '/api/site/promo', { id: PG }, HB)).json;
    assert.equal(r.ok, true); assert.equal(r.bal, 300); ctx.cache.siteGames = null;
    assert.equal((await httpJson(base, 'GET', '/api/site/games')).json.games.find((g) => g.id === PG).promo, 1);
    r = (await httpJson(base, 'POST', '/api/site/payout', { how: 'USDT TRC20 Txxxx' }, HB)).json;
    assert.equal(r.err, 'min', 'only 300 left — below the minimum');
    ctx.db.run("INSERT INTO site_ledger(tg,delta,kind,ref,ts) VALUES(8802,300,'earn',?,?)", PG, Date.now());
    r = (await httpJson(base, 'POST', '/api/site/payout', { how: 'USDT TRC20 Txxxx' }, HB)).json;
    assert.equal(r.sum, 600);
    await own('/payok ' + r.id); await sleep(80);
    assert.ok(env.mock.calls.some((c) => c.method === 'sendMessage' && c.body.chat_id === 8802 && /Выплата/.test(c.body.text)));
    assert.equal((await httpJson(base, 'GET', '/api/site/mygames', undefined, HB)).json.money.wait, 0);
  });
  await test('reports: three different people hide a game until the owner decides', async () => {
    ctx.cfg.trustProxy = true;
    const accs = [];
    for (let i = 0; i < 3; i++) accs.push((await httpJson(base, 'POST', '/api/site/acc', {}, { 'x-forwarded-for': '10.0.0.' + (i + 1) })).json);
    const H = (k, i) => ({ authorization: 'Bearer ' + k.id + '.' + k.key, 'x-forwarded-for': '10.0.0.' + (i + 1) });
    assert.equal((await httpJson(base, 'POST', '/api/site/report', { id: G, why: 'virus' }, H(accs[0], 0))).json.ok, true);
    await httpJson(base, 'POST', '/api/site/report', { id: G, why: 'virus' }, H(accs[0], 0));
    await httpJson(base, 'POST', '/api/site/report', { id: G, why: 'scam' }, H(accs[1], 1));
    ctx.cache.siteGames = null;
    assert.ok((await httpJson(base, 'GET', '/api/site/games')).json.games.some((g) => g.id === G), 'two reports — still visible');
    await httpJson(base, 'POST', '/api/site/report', { id: G, why: 'adult' }, H(accs[2], 2));
    ctx.cache.siteGames = null;
    assert.ok(!(await httpJson(base, 'GET', '/api/site/games')).json.games.some((g) => g.id === G), 'hidden after the third');
    assert.ok(env.mock.calls.some((c) => c.method === 'sendMessage' && /скрыта по жалобам/.test(c.body.text) && c.body.text.includes('/gameok ' + G)));
    await own('/gameok ' + G); await sleep(80); ctx.cache.siteGames = null;
    assert.ok((await httpJson(base, 'GET', '/api/site/games')).json.games.some((g) => g.id === G), 'the owner brings it back');
    ctx.cfg.trustProxy = false;
  });
  await test('login: Telegram button in the bot and QR from a signed-in phone give this device its own key', async () => {
    const t = (await httpJson(base, 'POST', '/api/site/login', {})).json.token;
    assert.match(t, /^[A-Za-z0-9_-]{22}$/);
    assert.equal((await httpJson(base, 'GET', '/api/site/login/' + t)).json.state, 'wait');
    await wh({ update_id: 9970, message: { message_id: 5, from: { id: 8801, first_name: 'Тимур', language_code: 'ru' }, chat: { id: 8801, type: 'private' }, text: '/start login_' + t } });
    await sleep(60);
    const ask = env.mock.calls.filter((c) => c.method === 'sendMessage' && c.body.chat_id === 8801).pop();
    assert.match(ask.body.text, /Вход на сайт/); assert.equal(ask.body.reply_markup.inline_keyboard[0][0].callback_data, 'login:' + t, 'nothing happens without pressing the button');
    assert.equal((await httpJson(base, 'GET', '/api/site/login/' + t)).json.state, 'wait');
    await wh({ update_id: 9971, callback_query: { id: 'cq1', data: 'login:' + t, from: { id: 8801, language_code: 'ru' }, message: { message_id: 6, chat: { id: 8801 } } } });
    await sleep(60);
    assert.ok(env.mock.calls.some((c) => c.method === 'answerCallbackQuery' && c.body.callback_query_id === 'cq1'));
    let r = (await httpJson(base, 'GET', '/api/site/login/' + t)).json;
    assert.equal(r.state, 'done'); assert.equal(r.id, A.id, 'the site account of this Telegram'); assert.notEqual(r.key, A.key);
    assert.equal((await httpJson(base, 'GET', '/api/site/me', undefined, { authorization: 'Bearer ' + r.id + '.' + r.key })).json.id, A.id, 'the new key works');
    assert.equal((await httpJson(base, 'GET', '/api/site/me', undefined, { authorization: 'Bearer ' + A.id + '.' + A.key })).json.id, A.id, 'the old device keeps working');
    assert.equal((await httpJson(base, 'GET', '/api/site/login/' + t)).json.err, 'gone', 'the key is handed out once');
    const q = (await httpJson(base, 'POST', '/api/site/login', {})).json.token;
    assert.equal((await httpJson(base, 'POST', '/api/site/login/' + q + '/ok', {})).status, 401);
    assert.equal((await httpJson(base, 'POST', '/api/site/login/' + q + '/ok', {}, { authorization: 'Bearer ' + B.id + '.' + B.key })).json.ok, true);
    r = (await httpJson(base, 'GET', '/api/site/login/' + q)).json;
    assert.equal(r.id, B.id); assert.equal(r.how, 'qr');
    const n = (await httpJson(base, 'POST', '/api/site/login', {})).json.token;
    await wh({ update_id: 9972, callback_query: { id: 'cq2', data: 'login:' + n, from: { id: 8899 }, message: { message_id: 7, chat: { id: 8899 } } } });
    await sleep(60);
    r = (await httpJson(base, 'GET', '/api/site/login/' + n)).json;
    const me = (await httpJson(base, 'GET', '/api/site/me', undefined, { authorization: 'Bearer ' + r.id + '.' + r.key })).json;
    assert.equal(me.tg, true); assert.notEqual(r.id, A.id);
    assert.equal((await httpJson(base, 'GET', '/api/site/login/AAAAAAAAAAAAAAAAAAAAAA')).json.err, 'gone');
  });
  await test('profile items: new slots, rarity, winter items sell only until 15 Jan', async () => {
    const HA = { authorization: 'Bearer ' + A.id + '.' + A.key };
    ctx.db.run("INSERT INTO site_ledger(tg,delta,kind,ts) VALUES(8801,1000,'test',?)", Date.now());
    let r = (await httpJson(base, 'POST', '/api/site/buy', { item: 'x_rainbow' }, HA)).json;
    assert.equal(r.ok, true); assert.equal(r.equip.fx, 'x_rainbow');
    r = (await httpJson(base, 'POST', '/api/site/buy', { item: 'p_dragon' }, HA)).json;
    assert.equal(r.equip.pet, 'p_dragon');
    r = (await httpJson(base, 'POST', '/api/site/buy', { item: 't_night' }, HA)).json;
    assert.equal(r.equip.title, 't_night'); assert.equal(r.bal, 240);
    assert.equal((await httpJson(base, 'POST', '/api/site/equip', { slot: 'pet', item: 'x_rainbow' }, HA)).status, 400);
    const real = Date.now;
    Date.now = () => Date.parse('2027-02-01T00:00:00Z');
    try { assert.equal((await httpJson(base, 'POST', '/api/site/buy', { item: 'f_snow' }, HA)).json.err, 'gone'); } finally { Date.now = real; }
    r = (await httpJson(base, 'POST', '/api/site/buy', { item: 'f_snow' }, HA)).json;
    assert.equal(r.ok, true, 'in season it sells');
    const rv = (await httpJson(base, 'GET', '/api/site/reviews?pid=hts')).json;
    assert.equal(rv.list.find((x) => x.eq.pet).eq.pet, 'p_dragon', 'others see the pet next to the review');
  });
  await test('e-mail sign-in: code in the letter, password, the same profile on another device, reset, no guessing', async () => {
    const HA = { authorization: 'Bearer ' + A.id + '.' + A.key };
    ctx.siteRL = null;
    // 5 дек: без ключа почты — вход по почте и паролю всё равно есть (регистрация сразу, без письма); сброс пароля — нет
    const m0 = (await httpJson(base, 'GET', '/api/site/mail')).json; assert.equal(m0.on, true); assert.equal(m0.code, false);
    const f0 = (await httpJson(base, 'POST', '/api/site/mail/reg', { email: 'free@b.co', pass: '12345678', data: { nick: 'Фри' } })).json;
    assert.equal(f0.ok, true, 'registered at once'); assert.ok(f0.id && f0.key);
    assert.equal((await httpJson(base, 'POST', '/api/site/mail/reg', { email: 'free@b.co', pass: '87654321' })).json.err, 'taken');
    assert.equal((await httpJson(base, 'POST', '/api/site/mail/login', { email: 'free@b.co', pass: 'wrongpass' })).json.err, 'wrong');
    const f1 = (await httpJson(base, 'POST', '/api/site/mail/login', { email: 'FREE@b.co', pass: '12345678' })).json;
    assert.equal(f1.ok, true); assert.equal(f1.data.nick, 'Фри', 'the same profile on another device');
    assert.equal((await httpJson(base, 'POST', '/api/site/mail/reset', { email: 'free@b.co', pass: '11112222' })).json.err, 'nosend');
    ctx.siteRL = null;
    const box = []; ctx.siteMailSend = async (m) => { box.push(m); return true; };
    assert.equal((await httpJson(base, 'GET', '/api/site/mail')).json.code, true);
    assert.equal((await httpJson(base, 'POST', '/api/site/mail/reg', { email: 'not-mail', pass: '12345678' })).json.err, 'email');
    assert.equal((await httpJson(base, 'POST', '/api/site/mail/reg', { email: 'tim@mail.ru', pass: '123' })).json.err, 'pass');
    let r = (await httpJson(base, 'POST', '/api/site/mail/reg', { email: ' Tim@Mail.ru ', pass: 'секретик1', lang: 'ru' }, HA)).json;
    assert.equal(r.ok, true); assert.equal(box.length, 1); assert.equal(box[0].to, 'tim@mail.ru'); assert.match(box[0].subject, /Код для Yompix: \d{6}/);
    assert.equal((await httpJson(base, 'POST', '/api/site/mail/login', { email: 'tim@mail.ru', pass: 'секретик1' })).json.err, 'wrong', 'no sign-in before the code');
    r = (await httpJson(base, 'POST', '/api/site/mail/code', { email: 'tim@mail.ru', code: '000000' === box[0].code ? '111111' : '000000' })).json;
    assert.equal(r.err, 'code'); assert.equal(r.left, 4);
    r = (await httpJson(base, 'POST', '/api/site/mail/code', { email: 'tim@mail.ru', code: box[0].code })).json;
    assert.equal(r.ok, true); assert.equal(r.id, A.id, 'the e-mail is added to the profile of this device');
    assert.equal((await httpJson(base, 'GET', '/api/site/me', undefined, HA)).json.mail, 't***@mail.ru');
    assert.equal((await httpJson(base, 'POST', '/api/site/mail/code', { email: 'tim@mail.ru', code: box[0].code })).json.err, 'gone', 'a code works once');
    assert.equal((await httpJson(base, 'POST', '/api/site/mail/reg', { email: 'tim@mail.ru', pass: 'другой123' })).json.err, 'taken');
    r = (await httpJson(base, 'POST', '/api/site/mail/login', { email: 'TIM@mail.ru', pass: 'секретик1' })).json;
    assert.equal(r.ok, true); assert.equal(r.id, A.id); assert.equal(r.how, 'mail');
    const me = (await httpJson(base, 'GET', '/api/site/me', undefined, { authorization: 'Bearer ' + r.id + '.' + r.key })).json;
    assert.equal(me.tg, true, 'the Telegram wallet of this profile comes along');
    assert.equal((await httpJson(base, 'POST', '/api/site/mail/login', { email: 'tim@mail.ru', pass: 'неверный1' })).json.err, 'wrong');
    // новый человек только с почтой — новый профиль
    r = (await httpJson(base, 'POST', '/api/site/mail/reg', { email: 'new@gmail.com', pass: 'password9', data: { nick: 'Neo', xp: 40 } })).json;
    r = (await httpJson(base, 'POST', '/api/site/mail/code', { email: 'new@gmail.com', code: box[box.length - 1].code, data: { nick: 'Neo', xp: 40 } })).json;
    assert.equal(r.ok, true); assert.notEqual(r.id, A.id); assert.equal(r.data.nick, 'Neo');
    // пять неверных кодов — код сгорает
    await httpJson(base, 'POST', '/api/site/mail/reg', { email: 'brute@gmail.com', pass: 'password9' });
    const good = box[box.length - 1].code;
    for (let i = 0; i < 5; i++) await httpJson(base, 'POST', '/api/site/mail/code', { email: 'brute@gmail.com', code: String((+good + 1 + i) % 1e6).padStart(6, '0') });
    assert.equal((await httpJson(base, 'POST', '/api/site/mail/code', { email: 'brute@gmail.com', code: good })).json.err, 'gone');
    // забыл пароль
    const n = box.length;
    assert.equal((await httpJson(base, 'POST', '/api/site/mail/reset', { email: 'nobody@x.com', pass: 'whatever12' })).json.ok, true); assert.equal(box.length, n, 'no letter, no hint');
    await httpJson(base, 'POST', '/api/site/mail/reset', { email: 'tim@mail.ru', pass: 'новый-пароль', lang: 'uk' });
    assert.match(box[box.length - 1].subject, /Код для Yompix/);
    r = (await httpJson(base, 'POST', '/api/site/mail/code', { email: 'tim@mail.ru', code: box[box.length - 1].code })).json;
    assert.equal(r.id, A.id);
    assert.equal((await httpJson(base, 'POST', '/api/site/mail/login', { email: 'tim@mail.ru', pass: 'секретик1' })).json.err, 'wrong');
    assert.equal((await httpJson(base, 'POST', '/api/site/mail/login', { email: 'tim@mail.ru', pass: 'новый-пароль' })).json.ok, true);
    // подбор пароля упирается в лимит
    let slow = false; for (let i = 0; i < 12; i++) if ((await httpJson(base, 'POST', '/api/site/mail/login', { email: 'tim@mail.ru', pass: 'x' + i + 'xxxxxxx' })).status === 429) slow = true;
    assert.ok(slow, 'password guessing hits the limit');
    ctx.siteMailSend = async () => { throw new Error('down'); }; ctx.siteRL = null;
    assert.equal((await httpJson(base, 'POST', '/api/site/mail/reg', { email: 'z@z.com', pass: 'password9' })).json.err, 'send', 'mail service down — clear error');
    ctx.siteMailSend = null; ctx.siteRL = null;
  });
  await test('Google sign-in: checked token, same Google → same profile, joins the e-mail account, device profile keeps progress', async () => {
    ctx.siteRL = null;
    assert.equal((await httpJson(base, 'GET', '/api/site/mail')).json.google, '', 'no client id — no button');
    assert.equal((await httpJson(base, 'POST', '/api/site/google', { credential: 'x.y.z' })).json.err, 'off');
    ctx.cfg.googleClientId = '123-abc.apps.googleusercontent.com';
    const tok = { 'tok.good.1': { aud: ctx.cfg.googleClientId, iss: 'https://accounts.google.com', exp: String(Math.floor(Date.now() / 1000) + 600), sub: '1000001', email: 'tim@mail.ru', email_verified: 'true' },
      'tok.other.aud': { aud: 'evil.apps.googleusercontent.com', iss: 'accounts.google.com', exp: String(Math.floor(Date.now() / 1000) + 600), sub: '1000002', email: 'x@gmail.com', email_verified: true },
      'tok.old.1': { aud: ctx.cfg.googleClientId, iss: 'accounts.google.com', exp: '1000', sub: '1000003' },
      'tok.new.1': { aud: ctx.cfg.googleClientId, iss: 'accounts.google.com', exp: String(Math.floor(Date.now() / 1000) + 600), sub: '1000004', email: 'fresh@gmail.com', email_verified: true },
      'tok.dev.1': { aud: ctx.cfg.googleClientId, iss: 'accounts.google.com', exp: String(Math.floor(Date.now() / 1000) + 600), sub: '1000005', email: 'dev@gmail.com', email_verified: true } };
    ctx.siteGoogleCheck = async (c) => tok[c] || null;
    assert.equal((await httpJson(base, 'GET', '/api/site/mail')).json.google, ctx.cfg.googleClientId);
    assert.equal((await httpJson(base, 'POST', '/api/site/google', { credential: 'tok.other.aud' })).json.err, 'google', 'a token for another site is refused');
    assert.equal((await httpJson(base, 'POST', '/api/site/google', { credential: 'tok.old.1' })).json.err, 'google', 'an expired token is refused');
    assert.equal((await httpJson(base, 'POST', '/api/site/google', { credential: 'fake.fake.fake' })).json.err, 'google');
    let r = (await httpJson(base, 'POST', '/api/site/google', { credential: 'tok.good.1' })).json;
    assert.equal(r.ok, true); assert.equal(r.id, A.id, 'Google with the same verified e-mail opens the e-mail account');
    assert.equal((await httpJson(base, 'POST', '/api/site/google', { credential: 'tok.good.1' })).json.id, A.id, 'again — the same profile');
    assert.match((await httpJson(base, 'GET', '/api/site/me', undefined, { authorization: 'Bearer ' + r.id + '.' + r.key })).json.google, /^t\*\*\*@mail\.ru$/);
    r = (await httpJson(base, 'POST', '/api/site/google', { credential: 'tok.new.1', data: { nick: 'Fresh', xp: 5 } })).json;
    assert.notEqual(r.id, A.id); assert.equal(r.data.nick, 'Fresh', 'a new person gets a new profile');
    const dev = (await httpJson(base, 'POST', '/api/site/acc', { data: { nick: 'Девайс', xp: 70 } })).json;
    r = (await httpJson(base, 'POST', '/api/site/google', { credential: 'tok.dev.1' }, { authorization: 'Bearer ' + dev.id + '.' + dev.key })).json;
    assert.equal(r.id, dev.id, 'progress on this device stays: Google is added to it');
    ctx.siteGoogleCheck = async () => { throw new Error('down'); };
    assert.equal((await httpJson(base, 'POST', '/api/site/google', { credential: 'tok.good.1' })).json.err, 'send');
    ctx.siteGoogleCheck = null; ctx.cfg.googleClientId = ''; ctx.siteRL = null;
  });
  await test('nicks: one per person (case, look-alike letters), junk and swearing refused, old nick kept, rename frees it', async () => {
    ctx.siteRL = null;
    const acc = async (nick) => (await httpJson(base, 'POST', '/api/site/acc', { data: { nick } })).json;
    const H = (x) => ({ authorization: 'Bearer ' + x.id + '.' + x.key });
    const put = async (x, nick) => (await httpJson(base, 'PUT', '/api/site/me', { data: { nick } }, H(x))).json;
    const P1 = await acc('Мираж');
    assert.equal(P1.data.nick, 'Мираж'); assert.equal(P1.nickErr, '');
    for (const twin of ['мираж', 'МИРАЖ', 'Mиpaж', 'M и р а ж', 'Мираж.']) {   // латинские M, p, a; пробелы; точка
      const r = await acc(twin);
      assert.equal(r.nickErr, 'taken', twin); assert.equal(r.data.nick, '', 'a new account without the taken nick');
    }
    const P2 = await acc('Буря');
    let r = await put(P2, 'мИраЖ'); assert.equal(r.nickErr, 'taken'); assert.equal(r.nick, 'Буря', 'the old nick stays');
    assert.equal((await httpJson(base, 'GET', '/api/site/me', undefined, H(P2))).json.nick, 'Буря');
    for (const [n, e] of [['asdfgh', 'junk'], ['йцукен', 'junk'], ['ааааа', 'junk'], ['hjkdfsl', 'junk'], ['Сука', 'rude'], ['xyйлo', 'rude'], ['Admin', 'bad'], ['7', 'short']]) assert.equal((await put(P2, n)).nickErr, e, n);
    r = await put(P1, 'мираж'); assert.equal(r.nickErr, ''); assert.equal(r.nick, 'мираж', 'own nick, other case — fine');
    r = await put(P1, 'Мираж Второй'); assert.equal(r.nickErr, '');
    r = await put(P2, 'Мираж'); assert.equal(r.nickErr, '', 'the old nick is free after a rename'); assert.equal(r.nick, 'Мираж');
    ctx.siteRL = null;
    for (const ok of ['Badminton', 'Kiрилл', 'Robot Вася', 'Strength', 'Ян']) { const x = await acc(ok); assert.equal(x.nickErr, '', ok); }
  });
  await test('nicks that already exist: the earliest account keeps the name, later ones are asked once (data kept)', async () => {
    const db = ctx.db, mk = (id, nick, created) => db.run('INSERT INTO site_accounts(id,key_hash,data,nick,xp,created,updated,ip) VALUES(?,?,?,?,?,?,?,?)', id, 'x'.repeat(64), JSON.stringify({ nick, xp: 9, own: ['p1'] }), nick, 9, created, created, '');
    db.run('DELETE FROM site_nicks');
    mk('mig_aaaaaaaa', 'Тень', 1000); mk('mig_bbbbbbbb', 'тень', 2000); mk('mig_cccccccc', 'Teнь', 3000); mk('mig_dddddddd', 'Хуйло', 1500);
    ctx.siteReady = false;
    require('../server/site.js').ensure(ctx);
    const row = (id) => db.get('SELECT nick, nick_need, data, xp FROM site_accounts WHERE id=?', id);
    assert.equal(row('mig_aaaaaaaa').nick, 'Тень', 'the earliest keeps it');
    for (const id of ['mig_bbbbbbbb', 'mig_cccccccc']) {
      const x = row(id); assert.equal(x.nick, ''); assert.deepEqual(JSON.parse(x.nick_need), { why: 'taken', old: id === 'mig_bbbbbbbb' ? 'тень' : 'Teнь' });
      assert.equal(x.xp, 9); assert.deepEqual(JSON.parse(x.data).own, ['p1'], 'the rest of the profile stays');
    }
    assert.equal(JSON.parse(row('mig_dddddddd').nick_need).why, 'rude');
    // человек с ником «тень» заходит: сайт видит причину, ставит новый ник — просьба уходит
    const key = 'k'.repeat(32); db.run('UPDATE site_accounts SET key_hash=? WHERE id=?', require('crypto').createHash('sha256').update(key).digest('hex'), 'mig_bbbbbbbb');
    const H = { authorization: 'Bearer mig_bbbbbbbb.' + key };
    assert.equal((await httpJson(base, 'GET', '/api/site/me', undefined, H)).json.nickNeed.why, 'taken');
    let r = (await httpJson(base, 'PUT', '/api/site/me', { data: { nick: 'тень' } }, H)).json;
    assert.equal(r.nickErr, 'taken'); assert.equal(r.nickNeed.old, 'тень');
    r = (await httpJson(base, 'PUT', '/api/site/me', { data: { nick: 'Тень Ночи' } }, H)).json;
    assert.equal(r.nickErr, ''); assert.equal(r.nickNeed, null);
    ctx.siteReady = false; require('../server/site.js').ensure(ctx);   // повторный запуск ничего не трогает
    assert.equal(row('mig_aaaaaaaa').nick, 'Тень'); assert.equal(row('mig_bbbbbbbb').nick, 'Тень Ночи');
  });
  await test('e-mail without a letter: no throwaway mail, no keyboard-mash, the domain must take mail', async () => {
    ctx.siteRL = null;
    const reg = async (email) => (await httpJson(base, 'POST', '/api/site/mail/reg', { email, pass: '12345678' })).json;
    assert.equal((await reg('kto@mailinator.com')).why, 'temp');
    assert.equal((await reg('kto@sub.yopmail.com')).why, 'temp');
    assert.equal((await reg('asdfgh@gmail.com')).why, 'junk');
    assert.equal((await reg('zzzzzz@gmail.com')).why, 'junk');
    assert.equal((await reg('ivan@nomx-site.com')).why, 'nomx');
    assert.equal((await reg('ivan.petrenko@gmail.com')).ok, true);
  });
  await test('nicks: a taken nick gets one free suggestion, an old nick is held for its owner, renames are limited', async () => {
    const S = require('../server/site.js'), db = ctx.db, mk = (id) => { db.run('INSERT INTO site_accounts(id,key_hash,data,nick,xp,created,updated,ip) VALUES(?,?,?,?,?,?,?,?)', id, 'x'.repeat(64), '{}', '', 0, Date.now(), Date.now(), ''); return { id, nick: '' }; };
    const a = mk('nkh_aaaaaaa1'), b = mk('nkh_bbbbbbb1');
    let r = S.setNick(ctx, a, 'Сокол'); assert.equal(r.err, ''); a.nick = 'Сокол';
    r = S.setNick(ctx, b, 'сокол'); assert.equal(r.err, 'taken'); assert.match(r.sug, /^сокол\d{2,3}$/i, JSON.stringify(r));
    assert.equal(S.setNick(ctx, b, r.sug).err, '', 'the suggestion is really free'); b.nick = r.sug;
    db.run('UPDATE site_nicks SET ts=? WHERE acc=?', Date.now() - 3600e3, a.id);   // носил ник час
    assert.equal(S.setNick(ctx, a, 'Ястреб').err, ''); a.nick = 'Ястреб';
    assert.equal(S.setNick(ctx, b, 'Сокол').err, 'taken', 'someone else cannot grab a just-released nick');
    assert.equal(S.setNick(ctx, a, 'Сокол').err, '', 'the owner can take it back'); a.nick = 'Сокол';
    for (const n of ['Ворон', 'Филин', 'Чайка']) { assert.equal(S.setNick(ctx, a, n).err, '', n); a.nick = n; }
    assert.equal(S.setNick(ctx, a, 'Орлан').err, 'often', 'no more than 5 renames a day');
    assert.equal(S.setNick(ctx, a, 'чайка').err, '', 'changing only letter case is always fine');
  });
  await test('cleanup: only fully empty accounts untouched for 90 days are removed', async () => {
    const db = ctx.db, old = Date.now() - 100 * 864e5, mk = (id, data, extra) => db.run('INSERT INTO site_accounts(id,key_hash,data,nick,xp,created,updated,ip,tg) VALUES(?,?,?,?,?,?,?,?,?)', id, 'x'.repeat(64), JSON.stringify(data), '', 0, old, old, '', extra || null);
    mk('jnk_empty001', {}); mk('jnk_libr0001', { own: ['p1'] }); mk('jnk_tg000001', {}, 777); mk('jnk_mail0001', {}); mk('jnk_fresh001', {});
    db.run('INSERT INTO site_mail(email,acc,ph,ts) VALUES(?,?,?,?)', 'jnk@x.co', 'jnk_mail0001', 'h', old);
    db.run('UPDATE site_accounts SET updated=? WHERE id=?', Date.now(), 'jnk_fresh001');
    const n = require('../server/site.js').sweepJunk(ctx);
    const left = (id) => !!db.get('SELECT 1 AS x FROM site_accounts WHERE id=?', id);
    assert.ok(n >= 1); assert.equal(left('jnk_empty001'), false);
    for (const id of ['jnk_libr0001', 'jnk_tg000001', 'jnk_mail0001', 'jnk_fresh001']) assert.equal(left(id), true, id);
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
