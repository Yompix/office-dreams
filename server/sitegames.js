'use strict';
/* 6 дек (владелец: «как люди будут выкладывать свои игры… посмотри в Стиме, только у нас по-своему»): публикация игр авторами
   на сайте студии yompix.github.io/studio. Как Steam Direct, но бесплатно и с живой проверкой:
   автор (аккаунт сайта) заполняет страницу и грузит картинки → «Отправить на проверку» → владельцу в бота
   (/gameok <id>, /gameno <id> причина, /gamehide <id>, /games) → игра в магазине.
   Магазин показывает только одобренную версию (pub); правки идут в черновик (draft) и снова на проверку.
   Файлы игр — только ссылками (https) на страницы автора; картинки — у нас (site_imgs, до 500 КБ каждая). */
const crypto = require('crypto');

const KINDS = ['games', 'mods', 'tools'];
const GENRES = ['horror', 'action', 'adventure', 'puzzle', 'rpg', 'strategy', 'sim', 'casual', 'arcade', 'story', 'multi', 'other'];
const PLATS = ['web', 'android', 'ios', 'windows', 'mac', 'linux', 'minecraft'];
const LINKS = ['dl', 'itch', 'gp', 'appstore', 'steam', 'github', 'site'];
const GID_RE = /^u-[a-z0-9]{8}$/;
const IMG_RE = /^[a-z0-9]{16}$/;
const MAX_GAMES = 10, MAX_IMGS = 80, IMG_MAX = 500 * 1024, IMG_TOTAL = 400 * 1024 * 1024;

function ensure(ctx) {
  if (ctx.siteGamesReady) return;
  ctx.db.raw.exec(`CREATE TABLE IF NOT EXISTS site_games (id TEXT PRIMARY KEY, acc TEXT NOT NULL, draft TEXT, pub TEXT, state TEXT DEFAULT 'draft', note TEXT, hidden INTEGER DEFAULT 0, pv TEXT, created INTEGER, updated INTEGER, pub_ts INTEGER, sent_ts INTEGER, sent TEXT);
    CREATE INDEX IF NOT EXISTS site_games_acc ON site_games(acc);
    CREATE TABLE IF NOT EXISTS site_imgs (id TEXT PRIMARY KEY, acc TEXT, mime TEXT, data BLOB, ts INTEGER);
    CREATE INDEX IF NOT EXISTS site_imgs_acc ON site_imgs(acc);
    CREATE TABLE IF NOT EXISTS site_gviews (id TEXT, day TEXT, n INTEGER DEFAULT 0, PRIMARY KEY(id, day));`);
  ctx.siteGamesReady = true;
}

const str = (s, n) => String(s == null ? '' : s).replace(/[\u0000-\u0008\u000b-\u001f\u007f‪-‮⁦-⁩]/g, '').replace(/\n{3,}/g, '\n\n').trim().slice(0, n);
const line = (s, n) => str(s, n * 2).replace(/\s+/g, ' ').slice(0, n);
function url(u) {
  u = String(u || '').trim();
  if (!u || u.length > 400) return '';
  try { const x = new URL(u); return x.protocol === 'https:' && x.hostname.includes('.') && !x.username && !x.password ? x.href : ''; } catch { return ''; }
}
const sub = (a, list, n) => (Array.isArray(a) ? [...new Set(a.filter((x) => list.includes(x)))].slice(0, n) : []);

// черновик от автора — только известные поля и разумные размеры
function clean(d, acc, ctx) {
  d = d && typeof d === 'object' ? d : {};
  const mine = new Set(ctx.db.all('SELECT id FROM site_imgs WHERE acc=?', acc).map((r) => r.id));
  const img = (x) => (typeof x === 'string' && IMG_RE.test(x) && mine.has(x) ? x : '');
  const yt = url(d.video);
  return {
    title: line(d.title, 60), kind: KINDS.includes(d.kind) ? d.kind : 'games', forGame: line(d.forGame, 40),
    genres: sub(d.genres, GENRES, 3), short: line(d.short, 140), about: str(d.about, 3000),
    feats: (Array.isArray(d.feats) ? d.feats : String(d.feats || '').split('\n')).map((x) => line(x, 100)).filter(Boolean).slice(0, 6),
    how: str(d.how, 600), plat: sub(d.plat, PLATS, 7), play: url(d.play),
    links: (Array.isArray(d.links) ? d.links : []).map((l) => ({ k: l && LINKS.includes(l.k) ? l.k : 'dl', url: url(l && l.url) })).filter((l) => l.url).slice(0, 4),
    langs: line(d.langs, 80), version: line(d.version, 20), cover: img(d.cover),
    shots: (Array.isArray(d.shots) ? d.shots.map(img).filter(Boolean) : []).slice(0, 6),
    video: /^https:\/\/(www\.|m\.)?(youtube\.com|youtu\.be)\//.test(yt) ? yt : '',
    age16: !!d.age16, dev: line(d.dev, 40), contact: line(d.contact, 120), agree: !!d.agree,
  };
}
// чего не хватает для отправки на проверку
function missing(g) {
  const m = [];
  if (!g.title) m.push('title');
  if (g.short.length < 10) m.push('short');
  if (g.about.length < 40) m.push('about');
  if (!g.cover) m.push('cover');
  if (!g.play && !g.links.length) m.push('links');
  if (g.kind === 'mods' && !g.forGame) m.push('forGame');
  if (!g.agree) m.push('agree');
  return m;
}
// публичная часть (контакт видит только модератор)
const pubOf = (g) => { const o = { ...g }; delete o.contact; delete o.agree; return o; };

function wishCount(ctx, id) {
  let n = 0;
  for (const r of ctx.db.all('SELECT data FROM site_accounts WHERE data LIKE ?', '%"' + id + '"%')) { try { if ((JSON.parse(r.data).wish || []).includes(id)) n++; } catch {} }
  return n;
}
function stats(ctx, id) {
  const v = ctx.db.get('SELECT COALESCE(SUM(n),0) AS n FROM site_gviews WHERE id=?', id).n;
  const r = ctx.db.get('SELECT COALESCE(SUM(up),0) AS up, COUNT(*) AS n FROM site_reviews WHERE pid=? AND hidden=0', id);
  return { views: v, wish: wishCount(ctx, id), up: r.up, down: r.n - r.up };
}
function devView(ctx, row) {
  return { id: row.id, state: row.state, note: row.note || '', hidden: !!row.hidden, live: !!row.pub && !row.hidden, draft: row.draft ? JSON.parse(row.draft) : null, pv: row.pv, updated: row.updated, stats: row.pub ? stats(ctx, row.id) : null };
}
function devName(ctx, acc, g) {
  if (g.dev) return g.dev;
  const a = ctx.db.get('SELECT nick FROM site_accounts WHERE id=?', acc);
  return (a && a.nick) || 'Indie';
}
function list(ctx) {
  const c = ctx.cache.siteGames;
  if (c && Date.now() - c.at < 60e3) return c.v;
  const v = ctx.db.all('SELECT id, acc, pub, pub_ts FROM site_games WHERE pub IS NOT NULL AND hidden=0 ORDER BY pub_ts DESC LIMIT 300')
    .map((r) => ({ id: r.id, ...JSON.parse(r.pub), devSeed: r.acc.slice(0, 6), ts: r.pub_ts }));
  ctx.cache.siteGames = { at: Date.now(), v };
  return v;
}

const owners = (ctx) => [...new Set([...(ctx.cfg.adminTgIds || []), ...(ctx.cfg.devIds || [])])];
const e = (x) => String(x).replace(/[&<>]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;' }[c]));
const SITE = 'https://yompix.github.io/studio/';
async function notifyAuthor(ctx, acc, text) {
  const a = ctx.db.get('SELECT tg FROM site_accounts WHERE id=?', acc);
  if (a && a.tg) await ctx.tg.call('sendMessage', { chat_id: a.tg, text, parse_mode: 'HTML', link_preview_options: { is_disabled: true } }).catch(() => null);
}

// команды владельца в боте
async function moderate(ctx, cmd, arg) {
  ensure(ctx);
  if (cmd === 'games') {
    const rows = ctx.db.all("SELECT id, draft, state, hidden, pub FROM site_games WHERE state='pending' OR (pub IS NOT NULL) ORDER BY updated DESC LIMIT 40");
    if (!rows.length) return 'Игр от авторов пока нет.';
    return '🎮 <b>Игры авторов</b>\n\n' + rows.map((r) => { const d = JSON.parse(r.draft || r.pub || '{}');
      return `${r.state === 'pending' ? '⏳' : r.hidden ? '🙈' : '✅'} <b>${e(d.title || '—')}</b> <code>${r.id}</code>`; }).join('\n') + '\n\n/gameok id · /gameno id причина · /gamehide id';
  }
  const [id, ...rest] = String(arg || '').trim().split(/\s+/);
  const row = GID_RE.test(id || '') && ctx.db.get('SELECT * FROM site_games WHERE id=?', id);
  if (!row) return 'Не нашёл игру. Формат: /' + cmd + ' u-xxxxxxxx';
  // одобряется ровно то, что отправили на проверку (sent), а не черновик, который автор мог поменять потом
  const d = JSON.parse((cmd === 'gameok' ? row.sent : row.draft) || row.draft || '{}'), now = Date.now();
  ctx.cache.siteGames = null;
  if (cmd === 'gameok') {
    if (!row.sent && !row.pub) return 'Эту игру ещё не отправляли на проверку.';
    if (missing(d).length) return 'Не хватает: ' + missing(d).join(', ');
    ctx.db.run("UPDATE site_games SET pub=?, state='live', note='', hidden=0, pub_ts=COALESCE(pub_ts, ?), updated=? WHERE id=?", JSON.stringify({ ...pubOf(d), dev: devName(ctx, row.acc, d) }), now, now, id);
    await notifyAuthor(ctx, row.acc, `✅ <b>${e(d.title)}</b> — в магазине Yompix!\n${SITE}#${id}`);
    return `✅ «${e(d.title)}» в магазине: ${SITE}#${id}`;
  }
  if (cmd === 'gameno') {
    const why = str(rest.join(' '), 400) || '—';
    ctx.db.run("UPDATE site_games SET state='rejected', note=?, updated=? WHERE id=?", why, now, id);
    await notifyAuthor(ctx, row.acc, `❌ <b>${e(d.title)}</b> — не прошла проверку.\nПричина: ${e(why)}\n\nИсправь и отправь ещё раз: ${SITE}#publish`);
    return `❌ Отказано: «${e(d.title)}». Автор увидит причину на сайте${''}.`;
  }
  if (cmd === 'gamehide') {
    ctx.db.run("UPDATE site_games SET hidden=1, state=CASE WHEN state='live' THEN 'hidden' ELSE state END, updated=? WHERE id=?", now, id);
    return `🙈 «${e(d.title)}» скрыта из магазина. Вернуть: /gameok ${id}`;
  }
  return null;
}

async function handle(ctx, req, res, p, url, ip, send, body, auth, rl) {
  ensure(ctx);
  const now = Date.now();
  // картинка (публично, навсегда в кэше)
  let m = /^\/api\/site\/img\/([a-z0-9]{16})$/.exec(p);
  if (m && req.method === 'GET') {
    const r = ctx.db.get('SELECT mime, data FROM site_imgs WHERE id=?', m[1]);
    if (!r) return send(404, { ok: false });
    res.writeHead(200, { 'content-type': r.mime, 'cache-control': 'public, max-age=31536000, immutable', 'access-control-allow-origin': '*', 'x-content-type-options': 'nosniff', 'cross-origin-resource-policy': 'cross-origin' });
    res.end(Buffer.from(r.data)); return true;
  }
  if (p === '/api/site/games' && req.method === 'GET') return send(200, { ok: true, games: list(ctx) });
  // предпросмотр черновика по секретной ссылке (для модератора и автора)
  m = /^\/api\/site\/game\/(u-[a-z0-9]{8})$/.exec(p);
  if (m && req.method === 'GET') {
    const r = ctx.db.get('SELECT * FROM site_games WHERE id=?', m[1]);
    const pv = String(url.searchParams.get('pv') || '');
    if (!r || !pv || !r.pv || pv.length !== r.pv.length || !crypto.timingSafeEqual(Buffer.from(pv), Buffer.from(r.pv))) return send(404, { ok: false });
    const d = JSON.parse(r.sent || r.draft || '{}');
    return send(200, { ok: true, game: { id: r.id, ...pubOf(d), dev: devName(ctx, r.acc, d), devSeed: r.acc.slice(0, 6), ts: r.pub_ts || now, preview: true } });
  }
  if (p === '/api/site/gview' && req.method === 'POST') {
    const j = await body(256), id = j && j.id;
    if (!GID_RE.test(id || '')) return send(400, { ok: false });
    const day = new Date(now).toISOString().slice(0, 10), k = 'gv:' + id + ':' + ip + ':' + day;
    const seen = (ctx.siteGV = ctx.siteGV || new Set());
    if (seen.size > 100000) seen.clear();
    if (!seen.has(k) && ctx.db.get('SELECT 1 AS x FROM site_games WHERE id=? AND pub IS NOT NULL', id)) {
      seen.add(k);
      ctx.db.run('INSERT INTO site_gviews(id,day,n) VALUES(?,?,1) ON CONFLICT(id,day) DO UPDATE SET n=n+1', id, day);
    }
    return send(200, { ok: true });
  }

  const authed = ['/api/site/img', '/api/site/mygames', '/api/site/mygame'].some((x) => p === x || p.startsWith(x + '/'));
  if (!authed) return false;
  const a = auth(ctx, req);
  if (!a) return send(401, { ok: false, err: 'auth' });

  if (p === '/api/site/img' && req.method === 'POST') {
    if (!rl(ctx, 'img:' + a.id, 40, 3600e3) || !rl(ctx, 'imgip:' + ip, 80, 3600e3)) return send(429, { ok: false, err: 'slow' });
    const j = await body(Math.ceil(IMG_MAX * 1.4) + 200);
    if (!j || typeof j.data !== 'string') return send(400, { ok: false, err: 'big' });
    const buf = Buffer.from(j.data, 'base64');
    const mime = buf.length > 12 && buf[0] === 0xff && buf[1] === 0xd8 ? 'image/jpeg' : buf.slice(0, 8).equals(Buffer.from([137, 80, 78, 71, 13, 10, 26, 10])) ? 'image/png'
      : buf.slice(0, 4).toString('latin1') === 'RIFF' && buf.slice(8, 12).toString('latin1') === 'WEBP' ? 'image/webp' : '';
    if (!mime || buf.length > IMG_MAX) return send(400, { ok: false, err: 'img' });
    // картинки, которые за сутки ни к одной игре не прикрепили, удаляем (чтобы нас не использовали как хостинг)
    const used = new Set();
    for (const r of ctx.db.all('SELECT draft, pub FROM site_games WHERE acc=?', a.id)) for (const s of [r.draft, r.pub]) if (s) { const g = JSON.parse(s); [g.cover, ...(g.shots || [])].forEach((x) => used.add(x)); }
    for (const r of ctx.db.all('SELECT id, ts FROM site_imgs WHERE acc=?', a.id)) if (!used.has(r.id) && now - r.ts > 864e5) ctx.db.run('DELETE FROM site_imgs WHERE id=?', r.id);
    if (ctx.db.get('SELECT COUNT(*) AS n FROM site_imgs WHERE acc=?', a.id).n >= MAX_IMGS) return send(400, { ok: false, err: 'many' });
    if (ctx.db.get('SELECT COALESCE(SUM(length(data)),0) AS s FROM site_imgs').s > IMG_TOTAL) return send(503, { ok: false, err: 'full' });
    const id = crypto.randomBytes(12).toString('base64').replace(/[^a-z0-9]/gi, '').toLowerCase().padEnd(16, '0').slice(0, 16);
    ctx.db.run('INSERT INTO site_imgs(id,acc,mime,data,ts) VALUES(?,?,?,?,?)', id, a.id, mime, buf, now);
    return send(200, { ok: true, id });
  }
  if (p === '/api/site/mygames' && req.method === 'GET') {
    return send(200, { ok: true, games: ctx.db.all('SELECT * FROM site_games WHERE acc=? ORDER BY created', a.id).map((r) => devView(ctx, r)) });
  }
  // сохранить черновик (новый — без id) и, если send: true, отправить на проверку
  if ((p === '/api/site/mygame' || /^\/api\/site\/mygame\/u-[a-z0-9]{8}$/.test(p)) && req.method === 'POST') {
    if (!rl(ctx, 'game:' + a.id, 60, 3600e3)) return send(429, { ok: false, err: 'slow' });
    const j = await body(32768);
    if (!j) return send(400, { ok: false, err: 'bad' });
    let id = p.split('/')[4], row = id && ctx.db.get('SELECT * FROM site_games WHERE id=? AND acc=?', id, a.id);
    if (id && !row) return send(404, { ok: false, err: 'none' });
    const g = clean(j.game, a.id, ctx);
    if (!row) {
      if (ctx.db.get('SELECT COUNT(*) AS n FROM site_games WHERE acc=?', a.id).n >= MAX_GAMES) return send(400, { ok: false, err: 'many' });
      id = 'u-' + crypto.randomBytes(8).toString('hex').replace(/[^a-z0-9]/g, '').slice(0, 8);
      ctx.db.run("INSERT INTO site_games(id,acc,draft,state,pv,created,updated) VALUES(?,?,?,'draft',?,?,?)", id, a.id, JSON.stringify(g), crypto.randomBytes(12).toString('base64url'), now, now);
    } else {
      // правка уже одобренной игры — магазин показывает прежнюю версию, пока не проверят новую;
      // правка во время проверки снимает с проверки (нужно отправить снова)
      const gj = JSON.stringify(g), st = row.state === 'hidden' ? 'hidden' : row.state === 'pending' && row.draft === gj ? 'pending' : row.pub ? 'live' : row.state === 'rejected' && row.draft === gj ? 'rejected' : 'draft';
      ctx.db.run('UPDATE site_games SET draft=?, state=?, updated=? WHERE id=?', gj, st, now, id);
    }
    if (j.send) {
      const miss = missing(g);
      row = ctx.db.get('SELECT * FROM site_games WHERE id=?', id);
      if (miss.length) return send(200, { ok: false, err: 'missing', missing: miss, game: devView(ctx, row) });
      if (row.state === 'hidden') return send(200, { ok: false, err: 'hidden', game: devView(ctx, row) });
      if (row.state !== 'pending') {   // повторное нажатие без правок не засыпает владельца сообщениями
        if (!rl(ctx, 'gsend:' + a.id, 6, 3600e3)) return send(429, { ok: false, err: 'slow' });
        ctx.db.run("UPDATE site_games SET state='pending', note='', sent_ts=?, sent=draft WHERE id=?", now, id);
        const links = [g.play && '▶️ ' + g.play, ...g.links.map((l) => '⬇️ ' + l.url), g.video && '🎬 ' + g.video].filter(Boolean).map(e).join('\n');
        const msg = `🎮 <b>Игра на проверку</b>${row.pub ? ' (правка)' : ''}\n<b>${e(g.title)}</b> · ${e(g.kind)}${g.forGame ? ' · ' + e(g.forGame) : ''}${g.age16 ? ' · 16+' : ''}\n${e(g.short)}\n\n${e(g.about.slice(0, 900))}\n\n${links}\n\n👤 ${e(devName(ctx, a.id, g))} · связь: ${e(g.contact || '—')}${a.tg ? ' · tg ' + a.tg : ''}\n👀 Как выглядит: ${SITE}?pv=${row.pv}#${id}\n\n✅ <code>/gameok ${id}</code>\n❌ <code>/gameno ${id} причина</code>`;
        await Promise.all(owners(ctx).map((to) => ctx.tg.call('sendMessage', { chat_id: to, text: msg, parse_mode: 'HTML', link_preview_options: { is_disabled: true } }).catch(() => null)));
      }
    }
    return send(200, { ok: true, game: devView(ctx, ctx.db.get('SELECT * FROM site_games WHERE id=?', id)) });
  }
  return send(404, { ok: false });
}

module.exports = { handle, moderate, ensure, clean, missing, GENRES, PLATS, LINKS };
