'use strict';
/* 6 дек (владелец: «чтоб всё хранилось, а не только у меня запоминалось»): аккаунты сайта студии yompix.github.io/studio.
   Без регистрации: при первом действии сайт получает id + секретный ключ (в базе — только хэш ключа).
   Профиль (библиотека, желаемое, опыт, значки, ник) хранится здесь и переносится на другое устройство кодом «id.ключ».
   Отзывы к проектам: один на аккаунт и проект, владельцу — в бота, скрыть: /revhide <id> <проект>.
   Спонсорство: ссылка t.me/<бот>?start=games_<id> привязывает Telegram к аккаунту; звёзды из game_sponsors этого
   Telegram дают аккаунту золотую рамку и значок «Спонсор». Чужой id в ссылке лишь «дарит» статус — ничего не открывает. */
const crypto = require('crypto');

const CORS = { 'access-control-allow-origin': '*', 'access-control-allow-methods': 'GET, POST, PUT, OPTIONS', 'access-control-allow-headers': 'content-type, authorization', 'access-control-max-age': '600' };
const ID_RE = /^[A-Za-z0-9_-]{12}$/;
const PID_RE = /^[a-z0-9_-]{1,32}$/;

function ensure(ctx) {
  if (ctx.siteReady) return;
  const db = ctx.db.raw;
  db.exec(`CREATE TABLE IF NOT EXISTS site_accounts (id TEXT PRIMARY KEY, key_hash TEXT NOT NULL, data TEXT, nick TEXT, xp INTEGER DEFAULT 0, tg INTEGER, created INTEGER, updated INTEGER, ip TEXT);
    CREATE INDEX IF NOT EXISTS site_accounts_tg ON site_accounts(tg);
    CREATE TABLE IF NOT EXISTS site_reviews (acc TEXT, pid TEXT, up INTEGER, text TEXT, lang TEXT, ts INTEGER, hidden INTEGER DEFAULT 0, PRIMARY KEY(acc, pid));
    CREATE INDEX IF NOT EXISTS site_reviews_p ON site_reviews(pid, ts DESC);
    CREATE TABLE IF NOT EXISTS site_items (tg INTEGER, item TEXT, price INTEGER, acc TEXT, ts INTEGER, PRIMARY KEY(tg, item));`);
  if (!db.prepare('PRAGMA table_info(site_accounts)').all().some((c) => c.name === 'equip')) db.exec('ALTER TABLE site_accounts ADD COLUMN equip TEXT');
  ctx.siteReady = true;
}

const hash = (k) => crypto.createHash('sha256').update(String(k)).digest('hex');
const cleanNick = (s) => String(s || '').replace(/[^\p{L}\p{N} ._\-]/gu, '').replace(/\s+/g, ' ').trim().slice(0, 20);
const cleanText = (s, n) => String(s || '').replace(/[\u0000-\u0008\u000b-\u001f\u007f]/g, '').replace(/\n{3,}/g, '\n\n').trim().slice(0, n);
const ids = (a, n) => (Array.isArray(a) ? [...new Set(a.filter((x) => typeof x === 'string' && PID_RE.test(x)))].slice(0, n) : []);

// профиль от сайта — только известные поля и разумные размеры (сервер не верит клиенту)
function cleanData(d) {
  d = d && typeof d === 'object' ? d : {};
  const f = {};
  if (d.f && typeof d.f === 'object') for (const k of Object.keys(d.f).slice(0, 60)) if (/^[a-z0-9_]{1,40}$/i.test(k) && d.f[k]) f[k] = 1;
  return {
    xp: Math.max(0, Math.min(1e6, Math.floor(+d.xp || 0))),
    seen: ids(d.seen, 60), own: ids(d.own, 60), wish: ids(d.wish, 60), recent: ids(d.recent, 8),
    days: (Array.isArray(d.days) ? d.days.filter((x) => /^\d{4}-\d\d-\d\d$/.test(x)) : []).slice(-30),
    badges: (Array.isArray(d.badges) ? d.badges.filter((x) => /^[a-z]{2,16}$/.test(x)) : []).slice(0, 30),
    nick: cleanNick(d.nick), f,
  };
}

function rl(ctx, key, max, ms) {
  const now = Date.now(), m = (ctx.siteRL = ctx.siteRL || new Map()), h = (m.get(key) || []).filter((t) => now - t < ms);
  if (h.length >= max) return false;
  h.push(now); m.set(key, h);
  if (m.size > 50000) m.clear();
  return true;
}

function auth(ctx, req) {
  const m = /^Bearer ([A-Za-z0-9_-]{12})\.([A-Za-z0-9_-]{20,64})$/.exec(req.headers.authorization || '');
  if (!m) return null;
  const r = ctx.db.get('SELECT * FROM site_accounts WHERE id=?', m[1]);
  if (!r) return null;
  const a = Buffer.from(r.key_hash), b = Buffer.from(hash(m[2]));
  return a.length === b.length && crypto.timingSafeEqual(a, b) ? r : null;
}

const supStars = (ctx, tg) => (tg ? (ctx.db.get('SELECT COALESCE(SUM(stars),0) AS s FROM game_sponsors WHERE uid=?', tg) || { s: 0 }).s : 0);

/* 6 дек (владелец: «раз это Steam — надо пополнять»): кошелёк. Баланс = звёзды, оплаченные этим Telegram (game_sponsors),
   минус потраченное на предметы профиля (site_items). Предметы — за Telegram, поэтому видны на всех его аккаунтах сайта.
   Цены и список — только здесь (клиенту не верим). Деньгами не возвращаются (так и написано на сайте). */
const SHOP = {
  f_neon: { slot: 'frame', price: 50 }, f_fire: { slot: 'frame', price: 100 }, f_ice: { slot: 'frame', price: 100 }, f_rainbow: { slot: 'frame', price: 150 },
  b_city: { slot: 'bg', price: 75 }, b_stars: { slot: 'bg', price: 75 }, b_matrix: { slot: 'bg', price: 75 },
  c_pink: { slot: 'color', price: 30 }, c_cyan: { slot: 'color', price: 30 }, c_lime: { slot: 'color', price: 30 },
};
const spent = (ctx, tg) => (tg ? ctx.db.get('SELECT COALESCE(SUM(price),0) AS s FROM site_items WHERE tg=?', tg).s : 0);
const owned = (ctx, tg) => (tg ? ctx.db.all('SELECT item FROM site_items WHERE tg=? ORDER BY ts', tg).map((r) => r.item) : []);
function equipOf(ctx, r) {   // надето — только то, чем Telegram аккаунта действительно владеет
  let e = {}; try { e = JSON.parse(r.equip || '{}') || {}; } catch {}
  const own = new Set(owned(ctx, r.tg)), out = {};
  for (const k of ['frame', 'bg', 'color']) if (typeof e[k] === 'string' && SHOP[e[k]] && SHOP[e[k]].slot === k && own.has(e[k])) out[k] = e[k];
  return out;
}
function wallet(ctx, r) {
  const sup = supStars(ctx, r.tg);
  return { sup, tg: !!r.tg, bal: Math.max(0, sup - spent(ctx, r.tg)), items: owned(ctx, r.tg), equip: equipOf(ctx, r) };
}
const view = (ctx, r) => ({ ok: true, id: r.id, data: r.data ? JSON.parse(r.data) : null, ...wallet(ctx, r) });

function reviews(ctx, pid, acc) {
  const rows = ctx.db.all('SELECT r.acc, r.up, r.text, r.ts, r.lang, a.nick, a.tg, a.equip FROM site_reviews r JOIN site_accounts a ON a.id=r.acc WHERE r.pid=? AND r.hidden=0 ORDER BY r.ts DESC LIMIT 200', pid);
  const up = rows.filter((r) => r.up).length;
  const mine = acc ? ctx.db.get('SELECT up, text, ts FROM site_reviews WHERE acc=? AND pid=?', acc, pid) : null;
  return { ok: true, up, down: rows.length - up,
    list: rows.slice(0, 40).map((r) => ({ nick: r.nick || '', seed: r.acc.slice(0, 6), up: !!r.up, text: r.text || '', ts: r.ts, lang: r.lang || '', sup: supStars(ctx, r.tg) > 0, eq: equipOf(ctx, r), me: r.acc === acc })),
    mine: mine ? { up: !!mine.up, text: mine.text || '' } : null };
}

// Telegram, пришедший по ссылке t.me/<бот>?start=games_<id>, — к аккаунту сайта (для звания спонсора)
function linkTg(ctx, accId, tg) {
  ensure(ctx);
  if (!ID_RE.test(accId) || !Number.isInteger(tg) || tg <= 0) return false;
  return ctx.db.run('UPDATE site_accounts SET tg=? WHERE id=?', tg, accId).changes > 0;
}

function hideReview(ctx, acc, pid, hidden) {
  ensure(ctx);
  ctx.cache.siteScores = null;
  return ctx.db.run('UPDATE site_reviews SET hidden=? WHERE acc=? AND pid=?', hidden ? 1 : 0, acc, pid).changes > 0;
}

async function handle(ctx, req, res, p, url, ip, readBody) {
  if (!p.startsWith('/api/site/')) return false;
  ensure(ctx);
  const send = (st, o) => { res.writeHead(st, { 'content-type': 'application/json', 'cache-control': 'no-store', ...CORS }); res.end(JSON.stringify(o)); return true; };
  if (req.method === 'OPTIONS') { res.writeHead(204, CORS); res.end(); return true; }
  const body = async (n) => { try { return JSON.parse(await readBody(req, n)); } catch { return null; } };
  const now = Date.now();

  if (p === '/api/site/acc' && req.method === 'POST') {
    if (!rl(ctx, 'acc:' + ip, 8, 3600e3)) return send(429, { ok: false, err: 'slow' });
    const j = await body(32768);
    const id = crypto.randomBytes(9).toString('base64url'), key = crypto.randomBytes(24).toString('base64url');
    const d = cleanData(j && j.data);
    ctx.db.run('INSERT INTO site_accounts(id,key_hash,data,nick,xp,created,updated,ip) VALUES(?,?,?,?,?,?,?,?)', id, hash(key), JSON.stringify(d), d.nick, d.xp, now, now, String(ip || '').slice(0, 64));
    return send(200, { ok: true, id, key, data: d, sup: 0 });
  }
  if (p === '/api/site/me') {
    const a = auth(ctx, req);
    if (!a) return send(401, { ok: false, err: 'auth' });
    if (req.method === 'GET') return send(200, view(ctx, a));
    if (req.method === 'PUT') {
      if (!rl(ctx, 'put:' + a.id, 120, 3600e3)) return send(429, { ok: false, err: 'slow' });
      const j = await body(32768);
      if (!j) return send(400, { ok: false, err: 'bad' });
      const d = cleanData(j.data);
      ctx.db.run('UPDATE site_accounts SET data=?, nick=?, xp=?, updated=? WHERE id=?', JSON.stringify(d), d.nick, d.xp, now, a.id);
      return send(200, { ok: true, ...wallet(ctx, a) });
    }
    return send(405, { ok: false });
  }
  if (p === '/api/site/shop' && req.method === 'GET') return send(200, { ok: true, shop: SHOP });
  if ((p === '/api/site/buy' || p === '/api/site/equip') && req.method === 'POST') {
    const a = auth(ctx, req);
    if (!a) return send(401, { ok: false, err: 'auth' });
    if (!rl(ctx, 'shop:' + a.id, 60, 3600e3)) return send(429, { ok: false, err: 'slow' });
    const j = await body(1024);
    const item = j && j.item;
    if (p === '/api/site/buy') {
      const it = typeof item === 'string' && Object.prototype.hasOwnProperty.call(SHOP, item) ? SHOP[item] : null;
      if (!it) return send(400, { ok: false, err: 'bad' });
      if (!a.tg) return send(200, { ok: false, err: 'link' });
      let err = null;
      ctx.db.tx(() => {   // проверка баланса и покупка — одним шагом (две вкладки не потратят дважды)
        if (ctx.db.get('SELECT 1 AS x FROM site_items WHERE tg=? AND item=?', a.tg, item)) { err = 'have'; return; }
        if (supStars(ctx, a.tg) - spent(ctx, a.tg) < it.price) { err = 'money'; return; }
        ctx.db.run('INSERT INTO site_items(tg,item,price,acc,ts) VALUES(?,?,?,?,?)', a.tg, item, it.price, a.id, now);
        let e = {}; try { e = JSON.parse(a.equip || '{}') || {}; } catch {}
        e[it.slot] = item;   // купил — сразу надето
        ctx.db.run('UPDATE site_accounts SET equip=? WHERE id=?', JSON.stringify(e), a.id);
      });
      const r = ctx.db.get('SELECT * FROM site_accounts WHERE id=?', a.id);
      return send(200, { ok: !err || err === 'have', err, ...wallet(ctx, r) });   // «нет денег» — обычный ответ, не ошибка
    }
    const slot = j && j.slot;
    if (!['frame', 'bg', 'color'].includes(slot)) return send(400, { ok: false, err: 'bad' });
    if (item != null && !(typeof item === 'string' && SHOP[item] && SHOP[item].slot === slot && owned(ctx, a.tg).includes(item))) return send(400, { ok: false, err: 'own' });
    let e = {}; try { e = JSON.parse(a.equip || '{}') || {}; } catch {}
    if (item == null) delete e[slot]; else e[slot] = item;
    ctx.db.run('UPDATE site_accounts SET equip=? WHERE id=?', JSON.stringify(e), a.id);
    return send(200, { ok: true, ...wallet(ctx, { ...a, equip: JSON.stringify(e) }) });
  }
  if (p === '/api/site/reviews' && req.method === 'GET') {
    const pid = String(url.searchParams.get('pid') || '');
    if (!PID_RE.test(pid)) return send(400, { ok: false });
    const a = req.headers.authorization ? auth(ctx, req) : null;
    return send(200, reviews(ctx, pid, a && a.id));
  }
  if (p === '/api/site/reviews' && req.method === 'POST') {
    const a = auth(ctx, req);
    if (!a) return send(401, { ok: false, err: 'auth' });
    if (!rl(ctx, 'rev:' + a.id, 10, 3600e3) || !rl(ctx, 'revip:' + ip, 20, 3600e3)) return send(429, { ok: false, err: 'slow' });
    const j = await body(8192);
    const pid = String((j && j.pid) || '');
    if (!PID_RE.test(pid) || typeof j.up !== 'boolean') return send(400, { ok: false, err: 'bad' });
    const text = cleanText(j.text, 800), lang = /^[a-z]{2}$/.test(j.lang || '') ? j.lang : '';
    const old = ctx.db.get('SELECT hidden FROM site_reviews WHERE acc=? AND pid=?', a.id, pid);
    ctx.db.run('INSERT INTO site_reviews(acc,pid,up,text,lang,ts,hidden) VALUES(?,?,?,?,?,?,?) ON CONFLICT(acc,pid) DO UPDATE SET up=excluded.up, text=excluded.text, lang=excluded.lang, ts=excluded.ts',
      a.id, pid, j.up ? 1 : 0, text, lang, now, old ? old.hidden : 0);
    ctx.cache.siteScores = null;
    if (text) {   // владельцу — чтобы видеть, что пишут, и скрыть плохое
      const e = (x) => String(x).replace(/[&<>]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;' }[c]));
      const msg = `💬 <b>Отзыв на сайте</b> · ${e(pid)} · ${j.up ? '👍' : '👎'}\n<b>${e(a.nick || 'Игрок')}</b>: ${e(text)}\n\nСкрыть: <code>/revhide ${a.id} ${pid}</code>`;
      const to = [...new Set([...(ctx.cfg.adminTgIds || []), ...(ctx.cfg.devIds || [])])];
      Promise.all(to.map((id) => ctx.tg.call('sendMessage', { chat_id: id, text: msg, parse_mode: 'HTML' }).catch(() => null))).catch(() => null);
    }
    return send(200, reviews(ctx, pid, a.id));
  }
  // сводка оценок всех проектов — для карточек магазина
  if (p === '/api/site/scores' && req.method === 'GET') {
    const c = ctx.cache.siteScores;
    if (!c || now - c.at > 60e3) {
      const v = {};
      for (const r of ctx.db.all('SELECT pid, SUM(up) AS up, COUNT(*) AS n FROM site_reviews WHERE hidden=0 GROUP BY pid')) v[r.pid] = { up: r.up, down: r.n - r.up };
      ctx.cache.siteScores = { at: now, v };
    }
    return send(200, { ok: true, scores: ctx.cache.siteScores.v });
  }
  // 6 дек: игры авторов (server/sitegames.js)
  const G = await require('./sitegames.js').handle(ctx, req, res, p, url, ip, send, body, auth, rl);
  if (G) return true;
  return send(404, { ok: false });
}

module.exports = { handle, linkTg, hideReview, cleanData, ensure, SHOP, balance: (ctx, tg) => { ensure(ctx); return Math.max(0, supStars(ctx, tg) - spent(ctx, tg)); } };
