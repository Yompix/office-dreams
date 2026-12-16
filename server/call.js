'use strict';
/* 16 дек: «Друзья» — голосовые звонки 1 на 1 (тест).
   Как устроено:
   - Только между друзьями (дружба с обеих сторон), без блока и бана, второй человек должен нажать «Ответить».
   - Звук идёт через наш сервер по WebSocket (/api/site/call/ws), а не напрямую: так собеседник не видит IP другого
     (прямой WebRTC раскрывает IP — это ломает анонимность). Отдельный TURN-сервер не нужен: ни нового сервиса, ни новых денег.
   - Звук шифруется на устройстве (AES-GCM, ключ из тех же ключей, что и в переписке + случайные числа обеих сторон),
     сервер пересылает непрочитанные кусочки и ничего не пишет на диск. Записи нет.
   - Трафик: голос Opus ~16 кбит/с, кадры по 60 мс, тишина почти не передаётся. Час разговора ≈ 15–20 МБ исходящего трафика
     сервера (≈ $0.001 по цене Railway $0.05/ГБ). Защита от расходов: до 30 мин за звонок, 10 звонков в час, 120 мин в сутки
     на человека, не больше CALL_MAX одновременных звонков (по умолчанию 20), лимит размера и частоты кадров.
   - Вход в WebSocket — по одноразовому билету (POST /api/site/s/call/ticket), живёт 60 с: в адрес не попадает ключ входа. */
const crypto = require('crypto');
let WS;
try { WS = require('ws'); } catch (e) { WS = require('../apps/lantern/relay/node_modules/ws'); }

const CFG = {
  path: '/api/site/call/ws',
  ticketMs: 60e3, ringMs: 35e3, maxCallMs: 30 * 60e3, perHour: 10, minutesDay: 120,
  maxLive: () => Math.max(1, +process.env.CALL_MAX || 20), maxSockets: 500, perAcc: 3,
  frameMax: 600, fps: 60, idleMs: 70e3,
};
const ORIGINS = ['https://yompix.github.io'];

function state(ctx) {
  if (!ctx.calls) ctx.calls = { tickets: new Map(), socks: new Map(), calls: new Map(), hist: new Map(), stats: { calls: 0, sec: 0, bytes: 0 } };
  return ctx.calls;
}
const S = () => require('./social.js');

// билет: выдаёт обычный API (там проверены вход, ключ, ник, бан)
function ticket(ctx, acc) {
  const st = state(ctx), now = Date.now();
  for (const [k, v] of st.tickets) if (v.exp < now) st.tickets.delete(k);
  if (st.tickets.size > 5000) return null;
  const t = crypto.randomBytes(24).toString('base64url');
  st.tickets.set(t, { acc, exp: now + CFG.ticketMs });
  return t;
}

const sendJ = (ws, o) => { try { if (ws.readyState === 1) ws.send(JSON.stringify(o)); } catch (e) {} };
const nickOf = (ctx, acc) => { const r = ctx.db.get('SELECT nick FROM site_accounts WHERE id=?', acc); return r ? r.nick : ''; };

function canCall(ctx, from, to) {
  const X = S()._x;
  if (!X.acct(ctx, to)) return 'none';
  if (X.banOf(ctx, from) || X.banOf(ctx, to)) return 'banned';
  if (X.blocked(ctx, from, to)) return 'blocked';
  if (X.friendState(ctx, from, to) !== 'ok' || X.friendState(ctx, to, from) !== 'ok') return 'friends';
  if (!X.keyOf(ctx, from) || !X.keyOf(ctx, to)) return 'key';
  return null;
}
function usage(st, acc, now) {   // звонки за час и минуты за сутки (в памяти: после перезапуска счёт с нуля — это не страшно)
  const h = (st.hist.get(acc) || []).filter((x) => now - x.t < 24 * 3600e3);
  st.hist.set(acc, h);
  return { hour: h.filter((x) => x.call && now - x.t < 3600e3).length, min: h.reduce((s, x) => s + x.sec, 0) / 60 };
}
const inCall = (st, acc) => { for (const c of st.calls.values()) if (c.a === acc || c.b === acc) return c; return null; };
const E = () => require('./echo.js');

function end(ctx, c, why, by) {
  const st = state(ctx);
  if (!st.calls.has(c.id)) return;
  st.calls.delete(c.id); clearTimeout(c.timer);
  const sec = c.live ? Math.round((Date.now() - c.live) / 1000) : 0;
  if (sec) {
    st.stats.calls++; st.stats.sec += sec; st.stats.bytes += c.bytes;
    const ha = st.hist.get(c.a) || [], x = ha.find((y) => y.call === c.id);
    if (x) x.sec = sec; else ha.push({ t: Date.now(), sec });
    st.hist.set(c.a, ha);
    const hb = st.hist.get(c.b) || []; hb.push({ t: Date.now(), sec }); st.hist.set(c.b, hb);
    ctx.log('[call] ' + sec + ' s, ' + (c.bytes / 1048576).toFixed(2) + ' MB через сервер · всего ' + st.stats.calls + ' зв., ' + Math.round(st.stats.sec / 60) + ' мин, ' + (st.stats.bytes / 1048576).toFixed(1) + ' MB');
  }
  const targets = [c.wa].concat(c.live ? [c.wb] : [...(st.socks.get(c.b) || [])]);
  for (const ws of targets) if (ws) { if (ws._call === c.id) ws._call = null; if (ws !== by) sendJ(ws, { t: 'end', id: c.id, why }); }
}

function onMsg(ctx, ws, raw, isBin) {
  const st = state(ctx), acc = ws._acc, now = Date.now();
  ws._seen = now;
  if (isBin) {
    if (ws._e && ws._e.pair && E().frame(ctx, ws, raw)) return;   // «Эхо» (server/echo.js)
    const c = ws._call && st.calls.get(ws._call);
    if (!c || !c.live || raw.length > CFG.frameMax || raw.length < 13) return;
    // частота кадров: не больше CFG.fps в секунду (кадры 20–60 мс), лишнее отбрасываем
    if (now - ws._fsec > 1000) { ws._fsec = now; ws._fn = 0; }
    if (++ws._fn > CFG.fps) return;
    const peer = ws === c.wa ? c.wb : c.wa;
    if (peer && peer.readyState === 1 && peer.bufferedAmount < 64 * 1024) { c.bytes += raw.length; peer.send(raw, { binary: true }); }
    return;
  }
  let m; try { m = JSON.parse(String(raw)); } catch (e) { return; }
  if (!m || typeof m !== 'object') return;
  if (m.t === 'ping') return sendJ(ws, { t: 'pong' });
  if (typeof m.t === 'string' && m.t.startsWith('e_')) return E().onMsg(ctx, ws, m);   // «Эхо» — случайный собеседник
  if (m.t === 'call') {
    const to = String(m.to || ''), na = String(m.n || '');
    if (!/^[A-Za-z0-9_-]{12}$/.test(to) || !/^[A-Za-z0-9_-]{16,44}$/.test(na) || to === acc) return sendJ(ws, { t: 'fail', why: 'bad' });
    const why = canCall(ctx, acc, to);
    if (why) return sendJ(ws, { t: 'fail', why });
    if (inCall(st, acc) || E().inPair(ctx, acc)) return sendJ(ws, { t: 'fail', why: 'busy_me' });
    if (inCall(st, to) || E().inPair(ctx, to)) return sendJ(ws, { t: 'fail', why: 'busy' });
    const u = usage(st, acc, now);
    if (u.hour >= CFG.perHour) return sendJ(ws, { t: 'fail', why: 'hour' });
    if (u.min >= CFG.minutesDay || usage(st, to, now).min >= CFG.minutesDay) return sendJ(ws, { t: 'fail', why: 'day' });
    if (st.calls.size >= CFG.maxLive()) return sendJ(ws, { t: 'fail', why: 'full' });
    const peers = [...(st.socks.get(to) || [])];
    if (!peers.length) return sendJ(ws, { t: 'fail', why: 'offline' });
    const id = crypto.randomBytes(9).toString('base64url');
    const c = { id, a: acc, b: to, wa: ws, wb: null, na, live: 0, bytes: 0, t0: now };
    // попытка звонка тоже считается в лимит «в час» (иначе можно названивать без ответа)
    const h = st.hist.get(acc) || []; h.push({ t: now, sec: 0, call: id }); st.hist.set(acc, h);
    c.timer = setTimeout(() => end(ctx, c, 'noanswer'), CFG.ringMs);
    st.calls.set(id, c); ws._call = id;
    for (const p of peers) sendJ(p, { t: 'ring', id, from: { id: acc, nick: nickOf(ctx, acc) }, n: na });
    return sendJ(ws, { t: 'ringing', id });
  }
  const c = m.id && st.calls.get(String(m.id));
  if (!c) return m.t === 'end' ? null : sendJ(ws, { t: 'end', id: m.id, why: 'gone' });
  if (m.t === 'accept') {
    if (acc !== c.b || c.live) return;
    const nb = String(m.n || ''); if (!/^[A-Za-z0-9_-]{16,44}$/.test(nb)) return;
    clearTimeout(c.timer);
    c.wb = ws; ws._call = c.id; c.live = Date.now();
    c.timer = setTimeout(() => end(ctx, c, 'limit'), CFG.maxCallMs);
    for (const p of st.socks.get(c.b) || []) if (p !== ws) sendJ(p, { t: 'end', id: c.id, why: 'elsewhere' });   // ответили на другом устройстве
    sendJ(c.wa, { t: 'live', id: c.id, n: nb, max: CFG.maxCallMs });
    return sendJ(ws, { t: 'live', id: c.id, n: nb, max: CFG.maxCallMs });
  }
  if (m.t === 'end') {
    if (acc !== c.a && acc !== c.b) return;
    if (acc === c.b && !c.live) return end(ctx, c, 'declined');
    return end(ctx, c, acc === c.a && !c.live ? 'cancel' : 'hangup');
  }
}

function onClose(ctx, ws) {
  const st = state(ctx), set = st.socks.get(ws._acc);
  if (set) { set.delete(ws); if (!set.size) st.socks.delete(ws._acc); }
  for (const c of [...st.calls.values()]) if (c.wa === ws || c.wb === ws) end(ctx, c, 'lost', ws);
  E().onClose(ctx, ws);
}
// IP только чтобы считать лимиты и закрыть сеть нарушителя на сутки — дальше живёт лишь его отпечаток (HMAC с солью дня)
function ipOf(ctx, req) {
  if (ctx.cfg && ctx.cfg.trustProxy) {
    const cf = ctx.cfg.trustCf && req.headers['cf-connecting-ip']; if (cf) return String(cf);
    const xff = req.headers['x-forwarded-for'];
    if (xff) { const parts = String(xff).split(',').map((x) => x.trim()).filter(Boolean); if (parts.length) return parts[parts.length - 1]; }
  }
  return (req.socket && req.socket.remoteAddress) || '';
}

let total = 0;
function attach(server, ctx, opts = {}) {
  const st = state(ctx);
  const origins = opts.origins || ORIGINS;
  const wss = new WS.WebSocketServer({ noServer: true, maxPayload: 4096, perMessageDeflate: false });
  const onUp = (req, socket, head) => {
    const u = new URL(req.url || '/', 'http://x');
    if (u.pathname !== CFG.path) return;
    const deny = (code) => { try { socket.end('HTTP/1.1 ' + code + ' No\r\nConnection: close\r\n\r\n'); } catch (e) {} };
    const tk = u.searchParams.get('t') || '', tr = st.tickets.get(tk);
    st.tickets.delete(tk);   // билет одноразовый (сгорает при любой попытке)
    if (origins.indexOf(String(req.headers.origin || '')) < 0) return deny(403);
    if (!tr || tr.exp < Date.now()) return deny(401);
    const set = st.socks.get(tr.acc) || new Set();
    if (total >= CFG.maxSockets || set.size >= CFG.perAcc) return deny(429);
    wss.handleUpgrade(req, socket, head, (ws) => {
      ws._acc = tr.acc; ws._seen = Date.now(); ws._fsec = 0; ws._fn = 0; ws._ipk = E().ipKey(ipOf(ctx, req)); total++;
      set.add(ws); st.socks.set(tr.acc, set);
      ws.on('message', (d, bin) => { try { onMsg(ctx, ws, d, bin); } catch (e) { ctx.log('call msg', e.message); } });
      ws.on('close', () => { total--; onClose(ctx, ws); });
      ws.on('error', () => {});
      sendJ(ws, { t: 'hi' });
    });
  };
  server.on('upgrade', onUp);
  const tick = setInterval(() => {
    const now = Date.now();
    for (const ws of wss.clients) if (now - ws._seen > CFG.idleMs) ws.terminate();
    for (const c of [...st.calls.values()]) { const X = S()._x; if (X.blocked(ctx, c.a, c.b) || X.banOf(ctx, c.a) || X.banOf(ctx, c.b)) end(ctx, c, 'blocked'); }
    try { E().tick(ctx); } catch (e) { ctx.log('echo tick', e.message); }
  }, 15e3);
  tick.unref();
  const mt = setInterval(() => { try { E().match(ctx); } catch (e) {} }, 2000);   // подбор пар в «Эхо»
  mt.unref();
  return { close() { server.removeListener('upgrade', onUp); clearInterval(tick); clearInterval(mt); for (const ws of wss.clients) try { ws.terminate(); } catch (e) {} wss.close(); } };
}

module.exports = { attach, ticket, CFG, state, usage, inCall: (ctx, acc) => inCall(state(ctx), acc) };
