'use strict';
/* 16 дек: «Эхо» — анонимный голосовой чат со случайным собеседником (тест). Работает в том же WebSocket, что и звонки (server/call.js).
   Безопасность — главное, потому что это разговор с незнакомцами:
   - Только 18+: на сайте экран с правилами и галочкой «мне есть 18», сервер без неё не ставит в очередь.
   - Только голос и короткий текст. Никаких фото, видео, файлов.
   - Собеседник не видит ни ник, ни профиль, ни IP: звук идёт через наш сервер, на каждый разговор — новые одноразовые ключи
     (ECDH P-256 на устройстве), звук шифруется на устройстве, сервер его не слушает и не пишет. Записи нет.
   - Текст рядом идёт через сервер: ссылки, телефоны, почта и @ники не доходят (так не выманить контакты и не спамить).
     Последние строки текста держим только в памяти, пока идёт разговор; уходят администратору, только если на них пожаловались.
   - «Дальше» и «Жалоба» — одно нажатие. Жалоба сразу обрывает разговор, эти двое больше не встретятся.
   - Автоматика: 3 жалобы от разных людей за сутки — без «Эха» на сутки, повтор за месяц — на неделю, третий раз — навсегда
     (снимает администратор). 2 жалобы «похоже младше 18» — без «Эха» до проверки администратором.
     Вместе с аккаунтом на сутки закрываем и сеть (IP), с которой он заходил: IP храним только как отпечаток и только в памяти.
   - Против ботов: вход только с аккаунтом с ключом и ником (как писать в сети), лимиты на «Дальше» и на поиск по аккаунту и по сети.
   - Ник и профиль открываются, только если ОБА нажали «Добавить в друзья» — тогда сразу друзья.
   - Расходы: те же ~16 кбит/с, что у звонков; разговор до 20 минут, минуты за сутки общие со звонками (2 ч), не больше ECHO_MAX пар сразу. */
const crypto = require('crypto');

const CFG = {
  maxPairs: () => Math.max(1, +process.env.ECHO_MAX || 15), pairMs: 20 * 60e3, waitMs: 3 * 60e3, anyTopicMs: 8e3,
  recentMs: 30 * 60e3, gapMs: 1500, joins10m: 40, ipJoins10m: 150, txtMax: 300, txtPerMin: 30, keepLines: 12, repAfterMs: 2 * 60e3,
  repPerDay: 10, minTalkMs: 3e3, autoN: 3, minorN: 2, friendMs: 15e3,
};
const LANGS = ['ru', 'uk', 'en', 'es', 'pt', 'de', 'fr', 'pl', 'tr', 'it', 'any'];
const TOPICS = ['', 'talk', 'games', 'music', 'study', 'night'];
const PK_RE = /^[A-Za-z0-9_-]{87}$/;   // открытый ключ P-256 (65 байт) в base64url
const DAY = 24 * 3600e3;
const X = () => require('./social.js')._x;

function ensure(ctx) {
  if (ctx.echoReady) return;
  ctx.db.raw.exec(`CREATE TABLE IF NOT EXISTS site_eban (acc TEXT PRIMARY KEY, until INTEGER, level INTEGER DEFAULT 0, why TEXT, ts INTEGER);
    CREATE TABLE IF NOT EXISTS site_ereports (fr TEXT NOT NULL, who TEXT NOT NULL, why TEXT, ts INTEGER, PRIMARY KEY(fr, who));
    CREATE INDEX IF NOT EXISTS site_ereports_who ON site_ereports(who, ts);`);
  ctx.echoReady = true;
}
function st(ctx) {
  if (!ctx.echo) ctx.echo = { q: [], pairs: new Map(), recent: new Map(), ipBan: new Map(), last: new Map(), stats: { pairs: 0, sec: 0, bytes: 0 } };
  return ctx.echo;
}
const sendJ = (ws, o) => { try { if (ws && ws.readyState === 1) ws.send(JSON.stringify(o)); } catch (e) {} };
function hit(ctx, key, max, win) {   // свой маленький счётчик (тот же ctx.rate, что и у сайта)
  const now = Date.now(), r = ctx.rate || (ctx.rate = new Map());
  let e = r.get(key); if (!e || now - e.t > win) { e = { t: now, n: 0 }; r.set(key, e); }
  return ++e.n <= max;
}
const ipKey = (ip) => crypto.createHmac('sha256', String(process.env.ECHO_SALT || process.env.ADMIN_KEY || 'echo') + ':' + new Date().toISOString().slice(0, 10)).update(String(ip || '')).digest('base64url').slice(0, 22);

function banOf(ctx, acc) {
  ensure(ctx);
  const b = ctx.db.get('SELECT * FROM site_eban WHERE acc=?', acc);
  return b && (b.until == null || b.until > Date.now()) ? b : null;
}
const inPair = (ctx, acc) => { for (const p of st(ctx).pairs.values()) if (p.a.acc === acc || p.b.acc === acc) return p; return null; };
const reportedPair = (ctx, x, y) => !!ctx.db.get('SELECT 1 AS x FROM site_ereports WHERE (fr=? AND who=?) OR (fr=? AND who=?)', x, y, y, x);
function recent(ctx, x, y) {
  const r = st(ctx).recent, k = x < y ? x + '|' + y : y + '|' + x, t = r.get(k);
  return t && Date.now() - t < CFG.recentMs;
}
function markRecent(ctx, x, y) {
  const r = st(ctx).recent, now = Date.now();
  r.set(x < y ? x + '|' + y : y + '|' + x, now);
  if (r.size > 20000) for (const [k, t] of r) if (now - t > CFG.recentMs) r.delete(k);
}

// почему этому аккаунту нельзя в «Эхо» прямо сейчас (null — можно)
function why(ctx, ws) {
  const x = X(), acc = ws._acc, a = x.acct(ctx, acc);
  if (!a) return 'none';
  if (x.banOf(ctx, acc)) return 'banned';
  if (!a.nick || !x.keyOf(ctx, acc)) return 'key';
  const b = banOf(ctx, acc);
  if (b) return b.until == null ? (b.why === 'minor' ? 'minor' : 'banned_f') : 'banned_e';
  const ib = st(ctx).ipBan.get(ws._ipk);
  if (ib && ib > Date.now()) return 'banned_e';
  return null;
}

function leaveQueue(ctx, ws) { const s = st(ctx); const i = s.q.indexOf(ws); if (i >= 0) s.q.splice(i, 1); }
function end(ctx, p, why, by) {
  const s = st(ctx);
  if (!s.pairs.has(p.id)) return;
  s.pairs.delete(p.id); clearTimeout(p.timer);
  const sec = Math.round((Date.now() - p.t0) / 1000);
  s.stats.pairs++; s.stats.sec += sec; s.stats.bytes += p.bytes;
  // минуты за сутки — общие со звонками (server/call.js)
  const cs = require('./call.js').state(ctx);
  for (const side of [p.a, p.b]) { const h = cs.hist.get(side.acc) || []; h.push({ t: Date.now(), sec }); cs.hist.set(side.acc, h); }
  if (sec >= 30) ctx.log('[echo] ' + sec + ' s, ' + (p.bytes / 1048576).toFixed(2) + ' MB через сервер · всего ' + s.stats.pairs + ' разг., ' + Math.round(s.stats.sec / 60) + ' мин, ' + (s.stats.bytes / 1048576).toFixed(1) + ' MB');
  // кто с кем говорил последним — чтобы после «Дальше» ещё 2 минуты можно было пожаловаться
  for (const [me, other] of [[p.a, p.b], [p.b, p.a]]) {
    s.last.set(me.acc, { who: other.acc, t: Date.now(), t0: p.t0, lines: other.lines.slice(), ipk: other.ws._ipk, pid: p.id });
    if (me.ws._e) me.ws._e.pair = null;
    if (me.ws !== by) sendJ(me.ws, { t: 'e_end', id: p.id, why: me.ws === by ? 'me' : why });
  }
  if (s.last.size > 5000) { const now = Date.now(); for (const [k, v] of s.last) if (now - v.t > CFG.repAfterMs) s.last.delete(k); }
}

function canMeet(ctx, w1, w2) {
  if (w1._acc === w2._acc) return false;
  const e1 = w1._e, e2 = w2._e;
  if (e1.lang !== 'any' && e2.lang !== 'any' && e1.lang !== e2.lang) return false;
  if (X().blocked(ctx, w1._acc, w2._acc) || recent(ctx, w1._acc, w2._acc) || reportedPair(ctx, w1._acc, w2._acc)) return false;
  return true;
}
function match(ctx) {
  const s = st(ctx), now = Date.now();
  for (const ws of [...s.q]) {
    if (ws.readyState !== 1) { leaveQueue(ctx, ws); continue; }
    if (now - ws._e.since > CFG.waitMs) { leaveQueue(ctx, ws); sendJ(ws, { t: 'e_none' }); continue; }
  }
  for (let i = 0; i < s.q.length; i++) {
    if (s.pairs.size >= CFG.maxPairs()) break;
    const w1 = s.q[i];
    let best = -1;
    for (let j = i + 1; j < s.q.length; j++) {
      const w2 = s.q[j]; if (!canMeet(ctx, w1, w2)) continue;
      const sameTopic = (w1._e.topic || '') === (w2._e.topic || '');
      const patient = now - w1._e.since > CFG.anyTopicMs && now - w2._e.since > CFG.anyTopicMs;
      if (sameTopic) { best = j; break; }
      // у кого тема «любая» — подходит сразу; разные темы — когда оба ждут дольше 8 с
      if (best < 0 && (!w1._e.topic || !w2._e.topic || patient)) best = j;
    }
    if (best < 0) continue;
    const w2 = s.q[best];
    s.q.splice(best, 1); s.q.splice(i, 1); i--;
    pair(ctx, w1, w2);
  }
}
function pair(ctx, w1, w2) {
  const s = st(ctx), id = crypto.randomBytes(9).toString('base64url');
  const p = { id, t0: Date.now(), bytes: 0, a: { ws: w1, acc: w1._acc, lines: [], fr: false }, b: { ws: w2, acc: w2._acc, lines: [], fr: false } };
  p.timer = setTimeout(() => end(ctx, p, 'limit'), CFG.pairMs);
  s.pairs.set(id, p); w1._e.pair = id; w2._e.pair = id;
  markRecent(ctx, w1._acc, w2._acc);
  const topic = w1._e.topic === w2._e.topic ? w1._e.topic : '';
  const lang = w1._e.lang !== 'any' ? w1._e.lang : w2._e.lang;
  // никакой информации об аккаунте собеседника: только его одноразовый ключ, общий язык и тему
  sendJ(w1, { t: 'e_match', id, role: 1, pk: w2._e.pk, lang, topic, max: CFG.pairMs });
  sendJ(w2, { t: 'e_match', id, role: 2, pk: w1._e.pk, lang, topic, max: CFG.pairMs });
}
const sideOf = (p, ws) => (p.a.ws === ws ? [p.a, p.b] : p.b.ws === ws ? [p.b, p.a] : [null, null]);

// фильтр текста: ссылки, телефоны, почта, @ники и «пиши в тг/инсту» не пропускаем
const PHONE_RE = /(?:\+?\d[\s().\-_/]{0,3}){7,}/;
const MAIL_RE = /[\w.+-]+\s*(@|\(at\)|\[at\]|собака)\s*[\w-]+\s*(\.|точка|dot)\s*[a-z]{2,}/i;
const HANDLE_RE = /(^|[\s(])@[A-Za-z0-9_]{3,}/;
const CONTACT_RE = /(telegram|телеграм|телега|тг\s*[:@]|tg\s*[:@]|inst(a|agram)?\s*[:@]|инст[аграм]*\s*[:@]|discord|дискорд|whats\s*app|вотсап|ватсап|viber|вайбер|snap(chat)?\s*[:@]|onlyfans|онлифанс)/i;
function txtBad(s) {
  const x = X();
  const t = String(s).normalize('NFKC');
  if (MAIL_RE.test(t)) return 'mail';
  if ((t.match(x.LINK_RE) || []).length) return 'link';
  if (PHONE_RE.test(t)) return 'phone';
  if (HANDLE_RE.test(t) || CONTACT_RE.test(t)) return 'contact';
  if (x.badWords(t, ['18+', 'казино/ставки', 'реклама/деньги']).length) return 'bad';
  return null;
}

function report(ctx, ws, whyR) {
  ensure(ctx);
  const s = st(ctx), acc = ws._acc, now = Date.now(), x = X();
  const reason = ['rude', 'sex', 'spam', 'minor', 'other'].includes(whyR) ? whyR : 'other';
  let target = null;
  const p = ws._e && ws._e.pair && s.pairs.get(ws._e.pair);
  if (p) { const other = sideOf(p, ws)[1]; if (other) target = { who: other.acc, t0: p.t0, lines: other.lines.slice(), ipk: other.ws._ipk, p }; }
  else { const l = s.last.get(acc); if (l && now - l.t < CFG.repAfterMs) target = l; }
  if (!target) return 'none';
  if (target.p) end(ctx, target.p, 'skip', ws);   // жалоба сразу обрывает разговор
  if (!hit(ctx, 'erep:' + acc, CFG.repPerDay, DAY)) return 'slow';
  const inserted = ctx.db.run('INSERT OR IGNORE INTO site_ereports(fr,who,why,ts) VALUES(?,?,?,?)', acc, target.who, reason, now).changes > 0;
  markRecent(ctx, acc, target.who);
  if (!inserted) return null;
  // и в общий список жалоб администратора (там видно, кто это, и можно заблокировать)
  const text = target.lines.map((l) => '— ' + l).join('\n').slice(0, 500);
  try { ctx.db.run('INSERT OR IGNORE INTO site_sreports(fr,kind,ref,who,why,ts,text) VALUES(?,?,?,?,?,?,?)', acc, 'echo', target.who, target.who, 'Strayvo: ' + reason, now, text); } catch (e) {}
  if (now - target.t0 < CFG.minTalkMs && reason !== 'minor') return null;   // «жалоба» через секунду после встречи — в автоматику не идёт
  const rows = ctx.db.all('SELECT fr, why FROM site_ereports WHERE who=? AND ts>?', target.who, now - DAY);
  const n = new Set(rows.map((r) => r.fr)).size, minor = new Set(rows.filter((r) => r.why === 'minor').map((r) => r.fr)).size;
  const cur = ctx.db.get('SELECT * FROM site_eban WHERE acc=?', target.who);
  let note = '';
  if (minor >= CFG.minorN && !(cur && cur.until == null)) {
    ctx.db.run('INSERT INTO site_eban(acc,until,level,why,ts) VALUES(?,NULL,?,?,?) ON CONFLICT(acc) DO UPDATE SET until=NULL, why=excluded.why, ts=excluded.ts', target.who, cur ? cur.level : 0, 'minor', now);
    note = 'без «Эха» до проверки: ' + minor + ' жалобы «похоже младше 18»';
  } else if (n >= CFG.autoN && !banOf(ctx, target.who)) {
    const lvl = cur && cur.ts && now - cur.ts < 30 * DAY ? Math.min(3, (cur.level || 0) + 1) : 1;
    const until = lvl === 1 ? now + DAY : lvl === 2 ? now + 7 * DAY : null;
    ctx.db.run('INSERT INTO site_eban(acc,until,level,why,ts) VALUES(?,?,?,?,?) ON CONFLICT(acc) DO UPDATE SET until=excluded.until, level=excluded.level, why=excluded.why, ts=excluded.ts', target.who, until, lvl, 'auto', now);
    note = 'без «Эха» ' + (lvl === 1 ? 'на сутки' : lvl === 2 ? 'на неделю' : 'навсегда') + ' (' + n + ' жалоб за сутки)';
  }
  if (note) {
    if (target.ipk) s.ipBan.set(target.ipk, now + DAY);   // и с этой сети — сутки (только отпечаток, только в памяти)
    const q = inPair(ctx, target.who); if (q) end(ctx, q, 'skip');
    for (const w of [...s.q]) if (w._acc === target.who || (target.ipk && w._ipk === target.ipk)) { leaveQueue(ctx, w); sendJ(w, { t: 'e_fail', why: 'banned_e' }); }
    const w = x.acct(ctx, target.who) || {};
    x.toOwner(ctx, '🎧 <b>Strayvo: автоматика</b>\n' + note + '\nКто: <b>' + x.esc(w.nick || 'без ника') + '</b> (<code>' + x.esc(target.who) + '</code>)' + (text ? '\n' + x.esc(text.slice(0, 300)) : '') + '\n\nВернуть: <code>/seunban ' + x.esc(target.who) + '</code> · заблокировать везде: <code>/sban ' + x.esc(target.who) + ' 7</code>');
  }
  return null;
}

function befriend(ctx, p) {
  const x = X(), A = p.a.acc, B = p.b.acc, now = Date.now();
  if (x.blocked(ctx, A, B) || x.banOf(ctx, A) || x.banOf(ctx, B)) return false;
  ctx.db.tx(() => {
    ctx.db.run("INSERT INTO site_friends(a,b,state,ts) VALUES(?,?,'ok',?) ON CONFLICT(a,b) DO UPDATE SET state='ok', ts=excluded.ts", A, B, now);
    ctx.db.run("INSERT INTO site_friends(a,b,state,ts) VALUES(?,?,'ok',?) ON CONFLICT(a,b) DO UPDATE SET state='ok', ts=excluded.ts", B, A, now);
  });
  sendJ(p.a.ws, { t: 'e_friends', id: p.id, user: x.pubBy(ctx, B, A) });
  sendJ(p.b.ws, { t: 'e_friends', id: p.id, user: x.pubBy(ctx, A, B) });
  return true;
}

function join(ctx, ws, m) {
  const s = st(ctx), now = Date.now(), acc = ws._acc;
  if (m.adult !== true) return sendJ(ws, { t: 'e_fail', why: 'adult' });
  const lang = LANGS.includes(m.lang) ? m.lang : 'any', topic = TOPICS.includes(m.topic) ? m.topic : '';
  if (!PK_RE.test(String(m.pk || ''))) return sendJ(ws, { t: 'e_fail', why: 'bad' });
  const w = why(ctx, ws); if (w) return sendJ(ws, { t: 'e_fail', why: w, until: w === 'banned_e' ? (banOf(ctx, acc) || {}).until || 0 : 0 });
  if (ws._e && now - (ws._e.at || 0) < CFG.gapMs) return sendJ(ws, { t: 'e_fail', why: 'fast' });
  if (!hit(ctx, 'ejoin:' + acc, CFG.joins10m, 10 * 60e3) || !hit(ctx, 'ejoini:' + ws._ipk, CFG.ipJoins10m, 10 * 60e3)) return sendJ(ws, { t: 'e_fail', why: 'slow' });
  const cs = require('./call.js');
  if (cs.inCall(ctx, acc)) return sendJ(ws, { t: 'e_fail', why: 'call' });
  const u = cs.usage(cs.state(ctx), acc, now);
  if (u.min >= cs.CFG.minutesDay) return sendJ(ws, { t: 'e_fail', why: 'day' });
  // одно «Эхо» на аккаунт: другая вкладка или устройство выходят
  for (const o of [...s.q]) if (o._acc === acc && o !== ws) { leaveQueue(ctx, o); sendJ(o, { t: 'e_end', why: 'elsewhere' }); o._e = null; }
  const op = inPair(ctx, acc); if (op && op.a.ws !== ws && op.b.ws !== ws) end(ctx, op, 'skip');
  ws._e = { lang, topic, pk: m.pk, since: now, at: now, pair: null };
  leaveQueue(ctx, ws); s.q.push(ws);
  sendJ(ws, { t: 'e_wait', n: s.q.length });
  match(ctx);
}

function onMsg(ctx, ws, m) {
  ensure(ctx);
  const s = st(ctx);
  if (m.t === 'e_join') return join(ctx, ws, m);
  if (m.t === 'e_leave') { leaveQueue(ctx, ws); const p = ws._e && ws._e.pair && s.pairs.get(ws._e.pair); if (p) end(ctx, p, 'skip', ws); ws._e = null; return sendJ(ws, { t: 'e_left' }); }
  if (m.t === 'e_next') {   // «Дальше»: закончить и сразу искать следующего с теми же настройками и НОВЫМ ключом
    const p = ws._e && ws._e.pair && s.pairs.get(ws._e.pair); if (p) end(ctx, p, 'skip', ws);
    if (!ws._e) return sendJ(ws, { t: 'e_fail', why: 'bad' });
    return join(ctx, ws, { adult: true, lang: ws._e.lang, topic: ws._e.topic, pk: m.pk });
  }
  if (m.t === 'e_rep') { const r = report(ctx, ws, String(m.why || '')); return sendJ(ws, { t: 'e_repd', err: r || '' }); }
  const p = ws._e && ws._e.pair && s.pairs.get(ws._e.pair);
  if (!p) return;
  const [me, other] = sideOf(p, ws); if (!me) return;
  if (m.t === 'e_txt') {
    const txt = X().clean(m.s, CFG.txtMax).replace(/\n+/g, ' ');
    if (!txt) return;
    if (!hit(ctx, 'etxt:' + ws._acc, CFG.txtPerMin, 60e3)) return sendJ(ws, { t: 'e_txtno', why: 'slow' });
    const bad = txtBad(txt);
    if (bad) return sendJ(ws, { t: 'e_txtno', why: bad });
    me.lines.push(txt); if (me.lines.length > CFG.keepLines) me.lines.shift();
    sendJ(other.ws, { t: 'e_txt', id: p.id, s: txt });
    return sendJ(ws, { t: 'e_txtok', id: p.id, s: txt });
  }
  if (m.t === 'e_friend') {
    if (Date.now() - p.t0 < CFG.friendMs) return sendJ(ws, { t: 'e_txtno', why: 'early' });   // сначала поговорите хоть немного
    me.fr = true;
    if (other.fr) { if (!befriend(ctx, p)) sendJ(ws, { t: 'e_txtno', why: 'nofriend' }); return; }
    return sendJ(other.ws, { t: 'e_fwant', id: p.id });
  }
}

// звук: только внутри пары, с теми же лимитами размера и частоты, что у звонков
function frame(ctx, ws, raw) {
  const p = ws._e && ws._e.pair && st(ctx).pairs.get(ws._e.pair); if (!p) return false;
  const cs = require('./call.js').CFG, now = Date.now();
  if (raw.length > cs.frameMax || raw.length < 13) return true;
  if (now - ws._fsec > 1000) { ws._fsec = now; ws._fn = 0; }
  if (++ws._fn > cs.fps) return true;
  const [, other] = sideOf(p, ws); const peer = other && other.ws;
  if (peer && peer.readyState === 1 && peer.bufferedAmount < 64 * 1024) { p.bytes += raw.length; peer.send(raw, { binary: true }); }
  return true;
}
function onClose(ctx, ws) {
  const s = st(ctx); leaveQueue(ctx, ws);
  const p = ws._e && ws._e.pair && s.pairs.get(ws._e.pair); if (p) end(ctx, p, 'lost', ws);
}
function tick(ctx) {
  const s = st(ctx), x = X(), now = Date.now();
  for (const p of [...s.pairs.values()]) {
    if (x.blocked(ctx, p.a.acc, p.b.acc) || x.banOf(ctx, p.a.acc) || x.banOf(ctx, p.b.acc) || banOf(ctx, p.a.acc) || banOf(ctx, p.b.acc)) end(ctx, p, 'skip');
  }
  for (const [k, t] of s.ipBan) if (t < now) s.ipBan.delete(k);
  for (const [k, v] of s.last) if (now - v.t > CFG.repAfterMs) s.last.delete(k);
  match(ctx);
}

// команды владельца: /seunban id — вернуть в «Эхо»
function moderate(ctx, name, arg) {
  ensure(ctx);
  const id = String(arg || '').trim().split(/\s+/)[0];
  if (name === 'seunban') return ctx.db.run('DELETE FROM site_eban WHERE acc=?', id).changes ? 'Снова может в Strayvo.' : 'Его и не убирали из Strayvo.';
  return null;
}

module.exports = { CFG, onMsg, frame, onClose, tick, match, inPair, banOf, ensure, moderate, txtBad, st, ipKey };
