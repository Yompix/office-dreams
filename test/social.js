'use strict';
/* 16 дек: анонимная сеть на сайте студии — друзья, зашифрованные сообщения, лента, подарки, жалобы (server/social.js). */
const assert = require('assert');
const { makeEnv, httpJson, test, summary } = require('./lib.js');
process.env.SOCIAL_POW_BITS = '8';   // в проде 20 (~1–2 с в браузере)
const YC = require('./social-crypto.js');

(async () => {
  const env = await makeEnv();
  const { base, ctx } = env;
  const site = require('../server/site.js');
  const wh = (u) => httpJson(base, 'POST', '/tg/' + ctx.cfg.webhookSecret, u, { 'x-telegram-bot-api-secret-token': ctx.cfg.webhookSecret });
  const H = (x) => ({ authorization: 'Bearer ' + x.id + '.' + x.key });
  const S = (x, path, body) => httpJson(base, body === undefined ? 'GET' : 'POST', '/api/site/s/' + path, body, x ? H(x) : {});
  const sleep = (ms) => new Promise((r) => setTimeout(r, ms));
  const mk = async (nick, tg, noKey) => {
    const r = (await httpJson(base, 'POST', '/api/site/acc', { data: { nick } })).json; if (tg) site.linkTg(ctx, r.id, tg);
    ctx.db.run('UPDATE site_accounts SET created=? WHERE id=?', Date.now() - 3 * 86400e3, r.id);   // «старый» аккаунт
    if (noKey) return r;
    const k = await YC.newKey(); r.jwk = k.jwk; r.pk = k.pk;
    const j = (await S(r, 'key', { pk: k.pk, pow: await YC.pow(r.id, k.pk, 8) })).json; assert.ok(j.ok, JSON.stringify(j));
    return r;
  };
  const say = async (from, to, text) => (await S(from, 'msgs', { to: to.id, rpk: to.pk, box: await YC.seal(from.jwk, to.pk, text) })).json;
  const read = (me, box) => YC.open(me.jwk, box.spk === me.pk ? box.rpk : box.spk, box);
  const sent7001 = (from) => env.mock.calls.slice(from).some((c) => c.method === 'sendMessage' && String(c.body.chat_id) === '7001');
  let A, B, C, G;
  console.log('Social');
  await test('anonymous: no Telegram or mail needed, only a device key that passed the browser work', async () => {
    A = await mk('Аня', 7001); B = await mk('Боря', 7002); C = await mk('Вика'); G = await mk('Гость', 0, true);
    assert.equal((await S(null, 'feed')).status, 200);
    assert.equal((await S(null, 'me')).status, 401);
    assert.equal((await S(G, 'me')).json.can, 'key');
    assert.equal((await S(C, 'me')).json.can, null, 'no Telegram, still can write');
    const k = await YC.newKey();
    assert.equal((await S(G, 'key', { pk: k.pk, pow: 'zz' })).json.err, 'pow', 'no work, no key');
    assert.equal((await S(G, 'key', { pk: 'abc', pow: '1' })).status, 400);
    assert.equal(ctx.db.get('SELECT ip FROM site_accounts WHERE id=?', C.id).ip, '', 'IP not kept');
  });
  await test('friends: a request, then accept; both see each other', async () => {
    assert.equal((await S(A, 'friend', { id: B.id, act: 'add' })).json.fr, 'out');
    assert.equal((await S(B, 'me')).json.inReq[0].id, A.id);
    assert.equal((await S(B, 'friend', { id: A.id, act: 'accept' })).json.fr, 'ok');
    assert.equal((await S(A, 'me')).json.friends[0].id, B.id);
    assert.equal((await S(B, 'me')).json.friends[0].id, A.id);
    assert.equal((await S(C, 'friend', { id: A.id, act: 'accept' })).json.err, 'none', 'accept without a request does nothing');
  });
  await test('messages: encrypted in the browser, the server keeps only the cipher', async () => {
    const r = await say(A, B, 'Привет, Боря');
    assert.ok(r.ok, JSON.stringify(r));
    assert.equal(await read(A, r.msg.box), 'Привет, Боря', 'sender reads own message');
    assert.ok(!JSON.stringify(ctx.db.get('SELECT * FROM site_msgs WHERE id=?', r.msg.id)).includes('Боря'), 'no plain text on the server');
    assert.equal((await S(A, 'msgs', { to: B.id, text: 'открытым текстом' })).status, 400, 'plain text is refused');
    let chats = (await S(B, 'chats')).json.list;
    assert.equal(chats[0].user.id, A.id); assert.equal(chats[0].unread, 1);
    const poll = (await S(B, 'poll?after=0')).json; assert.equal(poll.unread, 1); assert.equal(poll.msgs.length, 1);
    const hist = (await S(B, 'msgs?with=' + A.id)).json; assert.equal(hist.list.length, 1);
    assert.equal(await read(B, hist.list[0].box), 'Привет, Боря', 'receiver decrypts');
    const evil = await YC.newKey();
    assert.equal(await YC.open(evil.jwk, A.pk, hist.list[0].box), null, 'another key cannot read it');
    chats = (await S(B, 'chats')).json.list; assert.equal(chats[0].unread, 0);
  });
  await test('strangers: «only friends» closes the chat; a stale key makes the browser re-encrypt', async () => {
    await S(B, 'set', { friendsOnly: true });
    assert.equal((await say(C, B, 'привет')).err, 'closed');
    await S(B, 'set', { friendsOnly: false });
    assert.equal((await S(C, 'msgs', { to: A.id, rpk: C.pk, box: await YC.seal(C.jwk, A.pk, 'x') })).json.err, 'newkey');
    assert.ok((await say(C, A, 'Привет, играла в Hush Till Six?')).ok);
    assert.equal((await S(A, 'chats')).json.list.find((c) => c.user.id === C.id).req, true, 'shown as a request');
    assert.equal((await S(C, 'msgs', { to: G.id, rpk: '', box: await YC.seal(C.jwk, A.pk, 'x') })).json.err, 'nokey');
  });
  await test('block: the blocked one cannot write, the friend link is gone', async () => {
    await S(A, 'friend', { id: C.id, act: 'add' }); await S(C, 'friend', { id: A.id, act: 'accept' });
    assert.ok((await S(A, 'block', { id: C.id, on: true })).json.ok);
    assert.equal((await say(C, A, 'ау')).err, 'blocked');
    assert.ok(!(await S(A, 'me')).json.friends.some((f) => f.id === C.id));
    assert.ok(!(await S(A, 'chats')).json.list.some((c) => c.user.id === C.id));
    await S(A, 'block', { id: C.id, on: false });
    assert.ok((await say(C, A, 'снова привет')).ok);
  });
  await test('gift: pays from the sender balance once, item goes to the friend, no double gift', async () => {
    site.addLedger(ctx, 7001, 100, 'test', 't', A.id);
    assert.equal(site.balance(ctx, 7001), 100);
    assert.equal((await S(A, 'gift', { to: B.id, item: 'f_void' })).json.err, 'money');
    assert.equal(site.balance(ctx, 7001), 100, 'nothing charged on refusal');
    const r = (await S(A, 'gift', { to: B.id, item: 'f_neon', rpk: B.pk, box: await YC.seal(A.jwk, B.pk, 'С наступающим!') })).json;
    assert.ok(r.ok, JSON.stringify(r)); assert.equal(r.bal, 50); assert.equal(r.msg.gift, 'f_neon');
    assert.equal(await read(B, r.msg.box), 'С наступающим!');
    assert.ok(ctx.db.get("SELECT 1 AS x FROM site_items WHERE tg=7002 AND item='f_neon' AND price=0"));
    assert.equal((await S(A, 'gift', { to: B.id, item: 'f_neon' })).json.err, 'has');
    assert.equal(site.balance(ctx, 7001), 50);
    assert.equal(site.balance(ctx, 7002), 0, 'a gift is not money for the receiver');
    assert.equal((await S(A, 'gift', { to: C.id, item: 'c_pink' })).json.err, 'notg', 'gifts need a linked Telegram');
    assert.equal((await S(A, 'gift', { to: B.id, item: 'nope' })).status, 400);
  });
  let post;
  await test('feed: post, like, comment; friends tab shows friends only; search by nick', async () => {
    post = (await S(B, 'post', { text: 'Прошёл первую ночь!' })).json.post;
    assert.ok(post.id);
    assert.equal((await S(A, 'like', { post: post.id, on: true })).json.likes, 1);
    assert.ok((await S(A, 'comment', { post: post.id, text: 'Круто!' })).json.ok);
    assert.equal((await S(null, 'comments?post=' + post.id)).json.list.length, 1);
    assert.ok((await S(A, 'feed?tab=friends')).json.posts.some((p) => p.id === post.id));
    assert.ok(!(await S(C, 'feed?tab=friends')).json.posts.some((p) => p.id === post.id));
    assert.equal((await S(B, 'post', { text: 'казино ставки бонус' })).json.err, 'words');
    assert.equal((await S(null, 'u/' + B.id)).json.posts.length, 1);
    assert.ok((await S(A, 'find?q=бор')).json.list.some((u) => u.id === B.id));
  });
  await test('reports: three old accounts hide a post; five in a week mute; new accounts do not count', async () => {
    ctx.cfg.adminTgIds = [5550];
    const D = await mk('Дима'), E = await mk('Ева');
    for (const x of [A, C, D]) assert.ok((await S(x, 'report', { kind: 'post', ref: String(post.id), why: 'спам' })).json.ok);
    assert.equal(ctx.db.get('SELECT hidden FROM site_posts WHERE id=?', post.id).hidden, 2);
    assert.ok(!(await S(null, 'feed')).json.posts.some((p) => p.id === post.id));
    await sleep(50);
    assert.ok(env.mock.calls.some((c) => c.method === 'sendMessage' && String(c.body.chat_id) === '5550' && /Жалоба/.test(c.body.text)));
    assert.equal((await S(B, 'report', { kind: 'post', ref: String(post.id) })).json.err, 'self');
    const N = await mk('Новичок'); ctx.db.run('UPDATE site_accounts SET created=? WHERE id=?', Date.now(), N.id);
    for (const x of [E, N, G]) await S(x, 'report', { kind: 'user', ref: B.id });
    assert.equal((await S(B, 'me')).json.can, null, 'only 4 old accounts with a key so far');
    const F = await mk('Фёдор');
    await S(F, 'report', { kind: 'user', ref: B.id });
    assert.equal((await S(B, 'me')).json.can, 'banned', '5 people in a week -> 24 h mute');
    assert.equal((await say(B, A, 'эй')).err, 'banned');
  });
  await test('report a message: the receiver opens the key of that one message only', async () => {
    const m = await say(C, A, 'реклама казино 777');
    assert.equal((await S(A, 'report', { kind: 'msg', ref: String(m.msg.id), k: 'A'.repeat(43) })).json.err, 'key', 'a fake key is refused');
    const before = env.mock.calls.length;
    const k = await YC.msgKey(A.jwk, C.pk, m.msg.box);
    assert.ok((await S(A, 'report', { kind: 'msg', ref: String(m.msg.id), k })).json.ok);
    await sleep(50);
    assert.ok(env.mock.calls.slice(before).some((c) => c.method === 'sendMessage' && /реклама казино 777/.test(c.body.text)), 'owner sees the reported text');
    assert.ok(!JSON.stringify(ctx.db.all('SELECT * FROM site_sreports')).includes(k), 'the key is not stored');
    assert.equal((await S(C, 'report', { kind: 'msg', ref: String(m.msg.id), k })).json.err, 'bad', 'only the receiver can report');
  });
  await test('backup code brings the account and its chats to a new device', async () => {
    const r = YC.restore(YC.backup(A.id, A.key, A.jwk));
    assert.equal(r.id, A.id); assert.equal(await YC.pkOf(r.jwk), A.pk);
    const h = (await S({ id: r.id, key: r.key }, 'msgs?with=' + B.id)).json;
    assert.equal(await YC.open(r.jwk, B.pk, h.list[0].box), 'Привет, Боря');
    assert.equal(YC.restore('YOMP1-xyz'), null);
  });
  await test('owner commands in the bot: /sunban, /sban, /shide', async () => {
    const owner = 5550;
    await wh({ update_id: 9801, message: { message_id: 1, from: { id: owner }, chat: { id: owner, type: 'private' }, text: '/sunban ' + B.id } });
    await sleep(60);
    assert.equal((await S(B, 'me')).json.can, null);
    await wh({ update_id: 9802, message: { message_id: 2, from: { id: owner }, chat: { id: owner, type: 'private' }, text: '/sban ' + C.id + ' 7' } });
    await sleep(60);
    assert.equal((await S(C, 'me')).json.can, 'banned');
    const m = ctx.db.get('SELECT id FROM site_msgs WHERE fr=? ORDER BY id LIMIT 1', A.id).id;   // скрыть можно, прочитать нельзя
    await wh({ update_id: 9803, message: { message_id: 3, from: { id: owner }, chat: { id: owner, type: 'private' }, text: '/shide msg ' + m } });
    await sleep(60);
    assert.equal(ctx.db.get('SELECT hidden FROM site_msgs WHERE id=?', m).hidden, 1);
    await wh({ update_id: 9804, message: { message_id: 4, from: { id: 7002 }, chat: { id: 7002, type: 'private' }, text: '/sban ' + A.id } });
    await sleep(60);
    assert.equal((await S(A, 'me')).json.can, null, 'only the owner can ban');
  });
  await test('admin: only the owner names one; badge from the server, not the nickname; anyone can write to the admin; reports and bans', async () => {
    if (ctx.siteRL) ctx.siteRL.clear();   // лимит новых аккаунтов с одного адреса
    const owner = 5550, D = await mk('Дмитро'), F = await mk('Фейк');
    assert.equal((await mk('Админ')).data.nick, '', 'a nick that looks like staff is refused');
    const E = await mk('Ёж'); await S(E, 'set', { friendsOnly: true });
    await S(F, 'post', { text: 'пост' });
    assert.equal((await S(null, 'u/' + D.id)).json.user.admin, false);
    await wh({ update_id: 9811, message: { message_id: 11, from: { id: 7002 }, chat: { id: 7002, type: 'private' }, text: '/sadmin ' + F.id } }); await sleep(60);
    assert.equal((await S(null, 'u/' + F.id)).json.user.admin, false, 'not the owner — nothing');
    await wh({ update_id: 9812, message: { message_id: 12, from: { id: owner }, chat: { id: owner, type: 'private' }, text: '/sadmin ' + D.id } }); await sleep(60);
    assert.equal((await S(null, 'u/' + D.id)).json.user.admin, true, 'badge set by the server');
    assert.equal((await S(D, 'me')).json.admin, true);
    const adm = (await S(F, 'admin')).json.list; assert.equal(adm.length, 1); assert.equal(adm[0].id, D.id);
    assert.equal((await S(D, 'reports')).status, 200); assert.equal((await S(F, 'reports')).status, 403, 'others cannot see reports');
    assert.equal((await S(F, 'mod', { act: 'ban', id: E.id })).status, 403, 'others cannot ban');
    // friends-only people still get admin replies; anyone can write to the admin
    assert.ok((await say(F, D, 'Помогите')).ok, 'write to the admin');
    const r = await say(D, E, 'Здравствуйте, это администрация'); assert.ok(r.ok, JSON.stringify(r));
    assert.equal((await say(F, E, 'привет')).err, 'closed', 'ordinary people still cannot');
    // a message report reaches the admin with the text the reporter opened
    const fm = (await S(D, 'msgs?with=' + F.id)).json.list.find((x) => x.fr === F.id);
    const k = await YC.msgKey(D.jwk, F.pk, fm.box);
    assert.ok((await S(D, 'report', { kind: 'msg', ref: String(fm.id), why: 'тест', k })).json.ok);
    const fp = ctx.db.get('SELECT id FROM site_posts WHERE acc=?', F.id).id;
    assert.ok((await S(E, 'report', { kind: 'post', ref: String(fp), why: 'спам' })).json.ok);
    const mine = (l) => l.filter((x) => (x.kind === 'msg' && x.ref === String(fm.id)) || (x.kind === 'post' && x.ref === String(fp)));
    let rep = mine((await S(D, 'reports')).json.list);
    assert.equal(rep.length, 2);
    assert.equal(rep.find((x) => x.kind === 'msg').text, 'Помогите', 'admin sees what the reporter opened');
    assert.equal(rep.find((x) => x.kind === 'post').text, 'пост');
    assert.ok((await S(D, 'mod', { act: 'hide', kind: 'post', ref: String(fp) })).json.ok);
    assert.equal(ctx.db.get('SELECT hidden FROM site_posts WHERE id=?', fp).hidden, 1);
    assert.ok((await S(D, 'mod', { act: 'ban', id: F.id, days: 1 })).json.ban);
    assert.equal((await S(F, 'me')).json.can, 'banned');
    assert.equal((await S(D, 'mod', { act: 'ban', id: D.id })).status, 400, 'cannot ban yourself');
    assert.ok((await S(D, 'mod', { act: 'done', kind: 'post', ref: String(fp) })).json.ok);
    assert.equal(mine((await S(D, 'reports')).json.list).length, 1, 'done goes away');
    assert.ok((await S(D, 'mod', { act: 'unban', id: F.id })).json.ok);
    assert.equal((await S(F, 'me')).json.can, null);
    // the admin cannot read other people's chats: no endpoint gives other pairs
    const other = (await S(D, 'msgs?with=' + A.id)).json.list; assert.equal(other.length, 0);
    await wh({ update_id: 9813, message: { message_id: 13, from: { id: owner }, chat: { id: owner, type: 'private' }, text: '/sunadmin ' + D.id } }); await sleep(60);
    assert.equal((await S(null, 'u/' + D.id)).json.user.admin, false);
  });
  await test('notify: only people who linked Telegram; no message text in the bot; not twice in 10 min; off means off', async () => {
    assert.ok((await S(A, 'set', { notify: true })).json.set.notify);
    ctx.db.run('UPDATE site_social SET pinged=0, seen=0 WHERE acc=?', A.id);
    let from = env.mock.calls.length;
    assert.ok((await say(B, A, 'Ты тут?')).ok); await sleep(50);
    assert.ok(sent7001(from));
    assert.ok(!env.mock.calls.slice(from).some((c) => /Ты тут/.test(c.body.text || '')), 'the bot never gets the text');
    from = env.mock.calls.length;
    await say(B, A, 'Ау?'); await sleep(50);
    assert.ok(!sent7001(from), 'no second ping within 10 min');
    await S(A, 'set', { notify: false }); ctx.db.run('UPDATE site_social SET pinged=0 WHERE acc=?', A.id);
    from = env.mock.calls.length;
    await say(B, A, 'Спишь?'); await sleep(50);
    assert.ok(!sent7001(from), 'off means off');
  });
  await test('safety: staff-like nicks refused, 3 messages to a stranger until they answer, disappearing messages', async () => {
    if (ctx.siteRL) ctx.siteRL.clear();
    const P = await mk('Петро'), Q = await mk('Кира');
    const H = { authorization: 'Bearer ' + P.id + '.' + P.key };
    for (const bad of ['Администратор', 'аdmin', 'yоmpix', 'Telegram Support', 'Мод']) {
      const r = (await httpJson(base, 'PUT', '/api/site/me', { data: { nick: bad } }, H)).json;
      assert.equal(r.nickBad, true, bad);
      assert.equal((await httpJson(base, 'GET', '/api/site/me', undefined, H)).json.data.nick, 'Петро', 'old nick kept: ' + bad);
    }
    for (const fine of ['Badminton', 'Kiрилл', 'Supporter', 'Robot Вася']) assert.equal((await httpJson(base, 'PUT', '/api/site/me', { data: { nick: fine } }, H)).json.nickBad, false, 'ordinary nick allowed: ' + fine);
    // a stranger: 3 messages, then wait for an answer
    for (let i = 0; i < 3; i++) assert.ok((await say(P, Q, 'привет ' + i)).ok);
    assert.equal((await say(P, Q, 'ну ответь')).err, 'wait');
    assert.ok((await say(Q, P, 'привет')).ok);
    assert.ok((await say(P, Q, 'ура')).ok, 'after an answer the limit is gone');
    // disappearing messages: either side sets it, both see it, old messages stay, new ones get an end time
    assert.equal((await S(P, 'ttl', { with: Q.id, ttl: 5 })).status, 400, 'only the offered times');
    assert.equal((await S(P, 'ttl', { with: Q.id, ttl: 3600 })).json.ttl, 3600);
    const v = (await S(Q, 'msgs?with=' + P.id)).json; assert.equal(v.ttl, 3600); assert.equal(v.ttlBy, P.id);
    const m = (await say(Q, P, 'исчезну')).msg; assert.ok(m.exp > Date.now() + 3500e3 && m.exp < Date.now() + 3700e3);
    ctx.db.run('UPDATE site_msgs SET exp=? WHERE id=?', Date.now() - 1, m.id); ctx.socialSwept = 0;
    const after = (await S(P, 'msgs?with=' + Q.id)).json.list;
    assert.ok(!after.some((x) => x.id === m.id), 'gone from the server'); assert.equal(after.length, 5, 'older ones stay');
    assert.ok(!ctx.db.get('SELECT 1 AS x FROM site_msgs WHERE id=?', m.id), 'deleted, not hidden');
    assert.equal((await S(Q, 'ttl', { with: P.id, ttl: 0 })).json.ttl, 0);
    assert.equal((await say(Q, P, 'навсегда')).msg.exp, 0);
  });
  await test('spam: same text twice, one text from many accounts, links from new accounts; search finds look-alike nicks; rename reason shown', async () => {
    ctx.siteRL = null;
    const X = await mk('Спамер Икс'), Y = await mk('Игрек'), Z = await mk('Зет');
    const post = async (u, text) => (await S(u, 'post', { text })).json;
    assert.equal((await post(X, 'Всем привет, я тут новенький')).ok, true);
    assert.equal((await post(X, 'всем ПРИВЕТ!!! я тут новенький')).err, 'dup', 'the same text again');
    const ring = 'Заходите в мой канал лучшие скины бесплатно';
    assert.equal((await post(Y, ring)).ok, true); assert.equal((await post(Z, ring)).ok, true);
    assert.equal((await post(X, ring)).err, 'dup', 'the third account with the same text');
    assert.equal((await post(X, 'смотри a.com b.com c.com')).err, 'links', 'at most 2 links in a post');
    assert.equal((await post(X, 'мой сайт example.com')).ok, true, 'one link from an old account');
    ctx.db.run('UPDATE site_accounts SET created=? WHERE id=?', Date.now(), Z.id);
    { const r = await post(Z, 'мой блог example.org'); assert.equal(r.err, 'links', 'a new account posts no links ' + JSON.stringify(r)); }
    const pid = (await post(Y, 'Обычный пост')).post.id;
    assert.equal((await S(X, 'comment', { post: pid, text: 'a.com и b.com' })).json.err, 'links', '1 link in a comment');
    const f = (await S(X, 'find?q=' + encodeURIComponent('Иrpeк'))).json.list;   // латинские r, p, e
    assert.ok(f.some((u) => u.id === Y.id), 'search by look-alike letters');
    ctx.db.run('UPDATE site_accounts SET nick_need=? WHERE id=?', JSON.stringify({ why: 'taken', old: 'Зет' }), Z.id);
    assert.equal((await S(Z, 'me')).json.nickNeed.why, 'taken');
  });
  await test('reports: the owner gets the first report on a thing, not a flood', async () => {
    ctx.siteRL = null;
    const W = await mk('Жалобщик'), V = await mk('Втор'), U = await mk('Автор');
    const pid = (await S(U, 'post', { text: 'Пост для жалоб' })).json.post.id;
    const n0 = env.mock.calls.length;
    await S(W, 'report', { kind: 'post', ref: String(pid), why: 'спам' }); await sleep(50);
    const n1 = env.mock.calls.filter((c, i) => i >= n0 && c.method === 'sendMessage').length;
    await S(V, 'report', { kind: 'post', ref: String(pid), why: 'спам' }); await sleep(50);
    const n2 = env.mock.calls.filter((c, i) => i >= n0 && c.method === 'sendMessage').length;
    assert.ok(n1 >= 1, 'first report reaches the owner'); assert.equal(n2, n1, 'the second report on the same post does not');
  });
  await test('voice calls (test): friends only, through the server, scrambled frames pass, limits hold', async () => {
    ctx.siteRL = null;
    const call = require('../server/call.js'), WS = require('../apps/lantern/relay/node_modules/ws');
    ctx.db.run('DELETE FROM site_sban'); ctx.db.run('DELETE FROM site_blocks');
    const h = call.attach(env.server, ctx, { origins: ['https://yompix.github.io'] });
    const wsUrl = base.replace('http', 'ws') + call.CFG.path;
    const open = async (x, origin) => {
      const t = (await httpJson(base, 'POST', '/api/site/s/call/ticket', {}, H(x))).json; assert.ok(t.ok, JSON.stringify(t));
      const ws = new WS(wsUrl + '?t=' + t.t, { origin: origin || 'https://yompix.github.io' }); ws.got = [];
      ws.on('message', (d, bin) => ws.got.push(bin ? Buffer.from(d) : JSON.parse(String(d))));
      await new Promise((r, j) => { ws.on('open', r); ws.on('error', j); ws.on('unexpected-response', (q, res) => j(new Error('http ' + res.statusCode))); });
      ws.wait = async (f, ms = 3000) => { const t0 = Date.now(); while (Date.now() - t0 < ms) { const m = ws.got.find(f); if (m) return m; await sleep(10); } throw new Error('no msg; got ' + JSON.stringify(ws.got.filter((m) => !Buffer.isBuffer(m)))); };
      return ws;
    };
    const n = () => require('crypto').randomBytes(16).toString('base64url');
    // чужой сайт и повторный билет не пускают
    const t1 = (await httpJson(base, 'POST', '/api/site/s/call/ticket', {}, H(A))).json;
    await assert.rejects(new Promise((r, j) => { const w = new WS(wsUrl + '?t=' + t1.t, { origin: 'https://evil.example' }); w.on('open', r); w.on('error', j); w.on('unexpected-response', (q, res) => j(new Error(String(res.statusCode)))); }), /403/);
    await assert.rejects(new Promise((r, j) => { const w = new WS(wsUrl + '?t=' + t1.t, { origin: 'https://yompix.github.io' }); w.on('open', r); w.on('error', j); w.on('unexpected-response', (q, res) => j(new Error(String(res.statusCode)))); }), /401/, 'a ticket works once');
    assert.equal((await httpJson(base, 'POST', '/api/site/s/call/ticket', {}, H(G))).json.err, 'key', 'no key — no calls');
    const wa = await open(A), wb = await open(B), wc = await open(C);
    // не друзья — нельзя
    wc.send(JSON.stringify({ t: 'call', to: A.id, n: n() })); assert.equal((await wc.wait((m) => m.t === 'fail')).why, 'friends');
    // Аня звонит Боре, Боря отвечает
    wa.send(JSON.stringify({ t: 'call', to: B.id, n: n() }));
    const ring = await wb.wait((m) => m.t === 'ring'); assert.equal(ring.from.id, A.id);
    await wa.wait((m) => m.t === 'ringing');
    wc.got.length = 0; wc.send(JSON.stringify({ t: 'call', to: B.id, n: n() })); assert.equal((await wc.wait((m) => m.t === 'fail')).why, 'friends');
    wb.send(JSON.stringify({ t: 'accept', id: ring.id, n: n() }));
    await wa.wait((m) => m.t === 'live'); await wb.wait((m) => m.t === 'live');
    const fr = Buffer.alloc(120, 7); fr[0] = 1; wa.send(fr);
    const got = await wb.wait((m) => Buffer.isBuffer(m)); assert.ok(got.equals(fr), 'frame passes unchanged (server cannot read it)');
    wa.send(Buffer.alloc(2000)); await sleep(100); assert.equal(wb.got.filter((m) => Buffer.isBuffer(m)).length, 1, 'huge frame dropped');
    // Вика не может влезть в чужой звонок
    wc.send(JSON.stringify({ t: 'end', id: ring.id })); await sleep(50); assert.ok(ctx.calls.calls.has(ring.id), 'stranger cannot end the call');
    wb.send(JSON.stringify({ t: 'end', id: ring.id })); assert.equal((await wa.wait((m) => m.t === 'end')).why, 'hangup');
    assert.ok(!ctx.calls.calls.has(ring.id));
    // отклонить
    wa.got.length = 0; wb.got.length = 0;
    wa.send(JSON.stringify({ t: 'call', to: B.id, n: n() })); const r2 = await wb.wait((m) => m.t === 'ring');
    wb.send(JSON.stringify({ t: 'end', id: r2.id })); assert.equal((await wa.wait((m) => m.t === 'end')).why, 'declined');
    // лимит звонков в час
    for (let i = 0; i < 12; i++) { wa.got.length = 0; wa.send(JSON.stringify({ t: 'call', to: B.id, n: n() })); const m = await wa.wait((x) => x.t === 'ringing' || x.t === 'fail'); if (m.t === 'fail') { assert.equal(m.why, 'hour'); break; } wa.send(JSON.stringify({ t: 'end', id: m.id })); await wa.wait((x) => x.t === 'end' || x.t === 'fail').catch(() => {}); if (i === 11) assert.fail('no hourly limit'); }
    // блок рвёт возможность звонить
    ctx.calls.hist.clear(); ctx.db.run('INSERT INTO site_blocks(acc,other,ts) VALUES(?,?,?)', B.id, A.id, Date.now());
    wa.got.length = 0; wa.send(JSON.stringify({ t: 'call', to: B.id, n: n() })); assert.equal((await wa.wait((m) => m.t === 'fail')).why, 'blocked');
    ctx.db.run('DELETE FROM site_blocks WHERE acc=? AND other=?', B.id, A.id);
    // разрыв связи у одного — звонок заканчивается у другого
    wa.got.length = 0; wb.got.length = 0; wa.send(JSON.stringify({ t: 'call', to: B.id, n: n() })); const r3 = await wb.wait((m) => m.t === 'ring');
    wb.send(JSON.stringify({ t: 'accept', id: r3.id, n: n() })); await wa.wait((m) => m.t === 'live');
    wb.close(); assert.equal((await wa.wait((m) => m.t === 'end')).why, 'lost');
    wa.close(); wc.close(); h.close();
    // ключ звонка: у обоих один и тот же, у чужого — другой; новые случайные числа — новый ключ
    const kA = await YC.callKey(A.jwk, B.pk, 'aaaaaaaaaaaaaaaa', 'bbbbbbbbbbbbbbbb'), kB = await YC.callKey(B.jwk, A.pk, 'aaaaaaaaaaaaaaaa', 'bbbbbbbbbbbbbbbb');
    const iv = new Uint8Array(12); iv[0] = 1; iv[11] = 1;
    const ct = await crypto.subtle.encrypt({ name: 'AES-GCM', iv }, kA, new Uint8Array([1, 2, 3]));
    assert.deepEqual([...new Uint8Array(await crypto.subtle.decrypt({ name: 'AES-GCM', iv }, kB, ct))], [1, 2, 3]);
    const kC = await YC.callKey(C.jwk, A.pk, 'aaaaaaaaaaaaaaaa', 'bbbbbbbbbbbbbbbb'), kA2 = await YC.callKey(A.jwk, B.pk, 'aaaaaaaaaaaaaaaa', 'cccccccccccccccc');
    await assert.rejects(crypto.subtle.decrypt({ name: 'AES-GCM', iv }, kC, ct)); await assert.rejects(crypto.subtle.decrypt({ name: 'AES-GCM', iv }, kA2, ct));
  });
  await test('echo (random voice chat, test): anonymous pairs, filtered text, both must add, reports and auto-ban', async () => {
    ctx.siteRL = null; ctx.rate && ctx.rate.clear && ctx.rate.clear();
    const call = require('../server/call.js'), echo = require('../server/echo.js'), WS = require('../apps/lantern/relay/node_modules/ws');
    ctx.db.run('DELETE FROM site_sban'); ctx.db.run('DELETE FROM site_blocks'); if (ctx.calls) ctx.calls.hist.clear();
    const D = await mk('Тимур'), E = await mk('Женя');
    const h = call.attach(env.server, ctx, { origins: ['https://yompix.github.io'] });
    const wsUrl = base.replace('http', 'ws') + call.CFG.path;
    const open = async (x) => {
      const t = (await httpJson(base, 'POST', '/api/site/s/call/ticket', {}, H(x))).json; assert.ok(t.ok, JSON.stringify(t));
      const ws = new WS(wsUrl + '?t=' + t.t, { origin: 'https://yompix.github.io' }); ws.got = [];
      ws.on('message', (d, bin) => ws.got.push(bin ? Buffer.from(d) : JSON.parse(String(d))));
      await new Promise((r, j) => { ws.on('open', r); ws.on('error', j); });
      ws.wait = async (f, ms = 3000) => { const t0 = Date.now(); while (Date.now() - t0 < ms) { const i = ws.got.findIndex(f); if (i >= 0) return ws.got.splice(i, 1)[0]; await sleep(10); } throw new Error('no msg; got ' + JSON.stringify(ws.got.filter((m) => !Buffer.isBuffer(m)))); };
      ws.j = (o) => ws.send(JSON.stringify(o));
      return ws;
    };
    const pk = () => require('crypto').randomBytes(65).toString('base64url');
    const wa = await open(A), wb = await open(B), wc = await open(C), wd = await open(D), we = await open(E);
    const pairOf = (id) => ctx.echo.pairs.get(id);
    // без «мне 18» и без ключа — не пускает
    wa.j({ t: 'e_join', lang: 'ru', pk: pk() }); assert.equal((await wa.wait((m) => m.t === 'e_fail')).why, 'adult');
    wa.j({ t: 'e_join', adult: true, lang: 'ru', pk: 'x' }); assert.equal((await wa.wait((m) => m.t === 'e_fail')).why, 'bad');
    await sleep(1600);
    // Аня и Тимур: оба «ru» — встретились; друг про друга знают только одноразовый ключ
    const pa = pk(), pd = pk();
    wa.j({ t: 'e_join', adult: true, lang: 'ru', topic: 'games', pk: pa }); await wa.wait((m) => m.t === 'e_wait');
    wd.j({ t: 'e_join', adult: true, lang: 'ru', topic: 'games', pk: pd });
    const ma = await wa.wait((m) => m.t === 'e_match'), md = await wd.wait((m) => m.t === 'e_match');
    assert.equal(ma.pk, pd); assert.equal(md.pk, pa); assert.equal(ma.id, md.id); assert.equal(ma.topic, 'games');
    const raw = JSON.stringify(ma) + JSON.stringify(md);
    for (const s of [A.id, D.id, 'Аня', 'Тимур']) assert.ok(!raw.includes(s), 'no account info leaks: ' + s);
    // звук идёт только внутри пары
    const fr = Buffer.alloc(100, 5); fr[0] = 1; wa.send(fr);
    assert.ok((await wd.wait((m) => Buffer.isBuffer(m))).equals(fr));
    wb.send(fr); await sleep(80); assert.equal(wa.got.filter((m) => Buffer.isBuffer(m)).length, 0, 'outsider frames go nowhere');
    // текст: обычный проходит, ссылки / телефоны / почта / @ники / «пиши в тг» — нет
    wa.j({ t: 'e_txt', s: 'привет, во что играешь?' }); assert.equal((await wd.wait((m) => m.t === 'e_txt')).s, 'привет, во что играешь?');
    for (const [s, w] of [['заходи t.me/xyz', 'link'], ['мой номер +380 97 123 45 67', 'phone'], ['пиши a.b@mail.ru', 'mail'], ['я @durov там', 'contact'], ['мой тг: kot', 'contact'], ['го в дискорд', 'contact']]) {
      wa.j({ t: 'e_txt', s }); assert.equal((await wa.wait((m) => m.t === 'e_txtno')).why, w, s);
    }
    await sleep(60); assert.ok(!wd.got.some((m) => m.t === 'e_txt'), 'blocked text never reaches the other side');
    // «добавить в друзья»: сначала поговорить, потом — только если нажали оба
    wa.j({ t: 'e_friend' }); assert.equal((await wa.wait((m) => m.t === 'e_txtno')).why, 'early');
    pairOf(ma.id).t0 -= 20e3;
    wa.j({ t: 'e_friend' }); await wd.wait((m) => m.t === 'e_fwant');
    assert.ok(!wa.got.some((m) => m.t === 'e_friends'), 'one side alone reveals nothing');
    wd.j({ t: 'e_friend' });
    const fa = await wa.wait((m) => m.t === 'e_friends'), fd = await wd.wait((m) => m.t === 'e_friends');
    assert.equal(fa.user.nick, 'Тимур'); assert.equal(fd.user.nick, 'Аня');
    assert.equal((await S(A, 'u/' + D.id)).json.user.fr, 'ok');
    // пока Аня в «Эхе», звонок ей — «занято»
    wb.j({ t: 'call', to: A.id, n: 'aaaaaaaaaaaaaaaa' }); assert.equal((await wb.wait((m) => m.t === 'fail')).why, 'busy');
    // «Дальше»: Дима узнаёт только, что разговор закончился; эти двое полчаса не встретятся снова
    await sleep(1600);
    wa.j({ t: 'e_next', pk: pk() }); assert.equal((await wd.wait((m) => m.t === 'e_end')).why, 'skip'); await wa.wait((m) => m.t === 'e_wait');
    await sleep(1600); wd.j({ t: 'e_join', adult: true, lang: 'ru', pk: pk() }); await wd.wait((m) => m.t === 'e_wait');
    await sleep(300); assert.ok(!wa.got.some((m) => m.t === 'e_match'), 'recent pair does not meet again');
    wd.j({ t: 'e_leave' }); await wd.wait((m) => m.t === 'e_left');
    // язык: «en» и «ru» не встречаются, «any» — да
    wb.j({ t: 'e_join', adult: true, lang: 'en', pk: pk() }); await wb.wait((m) => m.t === 'e_wait'); await sleep(200);
    assert.ok(!wa.got.some((m) => m.t === 'e_match'));
    await sleep(1600); wb.j({ t: 'e_join', adult: true, lang: 'any', pk: pk() });
    const mb = await wb.wait((m) => m.t === 'e_match'); await wa.wait((m) => m.t === 'e_match');
    // жалоба: сразу обрывает разговор, другой узнаёт только «закончил»; больше не встретятся никогда
    pairOf(mb.id).t0 -= 10e3;
    wa.j({ t: 'e_txt', s: 'ты дурак' }); await wb.wait((m) => m.t === 'e_txt');
    wb.j({ t: 'e_rep', why: 'rude' }); assert.equal((await wb.wait((m) => m.t === 'e_repd')).err, '');
    assert.equal((await wa.wait((m) => m.t === 'e_end')).why, 'skip');
    assert.ok(ctx.db.get('SELECT 1 AS x FROM site_ereports WHERE fr=? AND who=?', B.id, A.id));
    const sr = ctx.db.get("SELECT * FROM site_sreports WHERE kind='echo' AND fr=? AND ref=?", B.id, A.id); assert.ok(sr && sr.text.includes('ты дурак'), 'admin sees the reported lines');
    ctx.echo.recent.clear();
    await sleep(1600); wa.j({ t: 'e_join', adult: true, lang: 'any', pk: pk() }); await wa.wait((m) => m.t === 'e_wait');
    await sleep(1600); wb.j({ t: 'e_join', adult: true, lang: 'any', pk: pk() }); await wb.wait((m) => m.t === 'e_wait'); await sleep(300);
    assert.ok(!wa.got.some((m) => m.t === 'e_match'), 'reported pair never meets again');
    wa.j({ t: 'e_leave' }); wb.j({ t: 'e_leave' }); await wa.wait((m) => m.t === 'e_left'); await wb.wait((m) => m.t === 'e_left');
    // разрыв связи у одного — второй узнаёт сразу
    wd.j({ t: 'e_join', adult: true, lang: 'any', pk: pk() }); we.j({ t: 'e_join', adult: true, lang: 'any', pk: pk() });
    await wd.wait((m) => m.t === 'e_match'); await we.wait((m) => m.t === 'e_match');
    we.close(); assert.equal((await wd.wait((m) => m.t === 'e_end')).why, 'lost');
    await sleep(100); assert.equal(ctx.echo.pairs.size, 0);
    // автоматика: Женя получает 3 жалобы от разных людей — без «Эха» на сутки, и с его сети тоже
    const we2 = await open(E), reporters = [wa, wc, wd];
    for (const w of reporters) {
      ctx.echo.recent.clear(); ctx.rate.clear();
      w.got.length = 0; we2.got.length = 0;
      w.j({ t: 'e_join', adult: true, lang: 'any', pk: pk() }); we2.j({ t: 'e_join', adult: true, lang: 'any', pk: pk() });
      const m = await w.wait((x) => x.t === 'e_match' || x.t === 'e_fail'); assert.equal(m.t, 'e_match', JSON.stringify(m));
      pairOf(m.id).t0 -= 10e3;
      w.j({ t: 'e_rep', why: 'sex' }); await w.wait((x) => x.t === 'e_repd');
      await sleep(1600);
    }
    const eb = echo.banOf(ctx, E.id); assert.ok(eb && eb.until > Date.now() && eb.until < Date.now() + 2 * 86400e3, 'one day off echo');
    we2.j({ t: 'e_join', adult: true, lang: 'any', pk: pk() }); assert.equal((await we2.wait((m) => m.t === 'e_fail')).why, 'banned_e');
    ctx.rate.clear(); wb.j({ t: 'e_join', adult: true, lang: 'any', pk: pk() }); assert.equal((await wb.wait((m) => m.t === 'e_fail')).why, 'banned_e', 'same network is closed for a day too');
    assert.ok(env.mock.calls.some((c) => c.method === 'sendMessage' && /Strayvo: автоматика/.test(c.body.text || '')), 'owner told');
    ctx.echo.ipBan.clear();
    assert.match(echo.moderate(ctx, 'seunban', E.id), /Снова/); assert.ok(!echo.banOf(ctx, E.id));
    // «похоже младше 18» — 2 жалобы, и без «Эха» до проверки
    ctx.db.run('DELETE FROM site_ereports');
    for (const w of [wa, wc]) {
      ctx.echo.recent.clear(); ctx.rate.clear(); w.got.length = 0; we2.got.length = 0;
      w.j({ t: 'e_join', adult: true, lang: 'any', pk: pk() }); we2.j({ t: 'e_join', adult: true, lang: 'any', pk: pk() });
      await w.wait((x) => x.t === 'e_match'); w.j({ t: 'e_rep', why: 'minor' }); await w.wait((x) => x.t === 'e_repd'); await sleep(1600);
    }
    const mb2 = echo.banOf(ctx, E.id); assert.ok(mb2 && mb2.until == null && mb2.why === 'minor');
    ctx.echo.ipBan.clear(); ctx.rate.clear(); we2.got.length = 0;
    we2.j({ t: 'e_join', adult: true, lang: 'any', pk: pk() }); assert.equal((await we2.wait((m) => m.t === 'e_fail')).why, 'minor');
    // фильтр текста не ловит обычные числа
    assert.equal(echo.txtBad('мне 25, живу в 2026 году'), null);
    for (const w of [wa, wb, wc, wd, we2]) w.close(); h.close();
  });
  await env.close();
  summary();
})();
