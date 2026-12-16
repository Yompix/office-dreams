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
// 5 дек: языки игры (магазин не показывает игру тем, чей язык она не поддерживает; none — игра без текста)
const LANGS = ['ru', 'uk', 'en', 'kk', 'be', 'ky', 'uz', 'tg', 'tk', 'hy', 'az', 'ro', 'de', 'es', 'fr', 'it', 'pt', 'pl', 'tr', 'zh', 'ja', 'ko', 'none'];
/* 5 дек (владелец: «чтоб и могли заработать люди, ну и наш сайт тоже»): платные игры и чаевые — звёздами с кошелька сайта.
   Автору 80 %, сайту 20 %. Продвижение — 300 ⭐ за 7 дней на полке «Рекомендуем» (с пометкой «Реклама»), все звёзды — сайту.
   Вывод заработка — заявкой владельцу в бота (/payouts, /payok, /payno): переводит он сам, бот звёзды людям слать не умеет. */
const CUT = 0.8, PRICE_MIN = 10, PRICE_MAX = 5000, TIPS = [10, 25, 50, 100, 250], PROMO = { price: 300, days: 7, slots: 6 }, PAYOUT_MIN = 500;
const REPORTS_HIDE = 3;

function ensure(ctx) {
  if (ctx.siteGamesReady) return;
  ctx.db.raw.exec(`CREATE TABLE IF NOT EXISTS site_games (id TEXT PRIMARY KEY, acc TEXT NOT NULL, draft TEXT, pub TEXT, state TEXT DEFAULT 'draft', note TEXT, hidden INTEGER DEFAULT 0, pv TEXT, created INTEGER, updated INTEGER, pub_ts INTEGER, sent_ts INTEGER, sent TEXT);
    CREATE INDEX IF NOT EXISTS site_games_acc ON site_games(acc);
    CREATE TABLE IF NOT EXISTS site_imgs (id TEXT PRIMARY KEY, acc TEXT, mime TEXT, data BLOB, ts INTEGER);
    CREATE INDEX IF NOT EXISTS site_imgs_acc ON site_imgs(acc);
    CREATE TABLE IF NOT EXISTS site_gviews (id TEXT, day TEXT, n INTEGER DEFAULT 0, PRIMARY KEY(id, day));
    CREATE TABLE IF NOT EXISTS site_owns (tg INTEGER, gid TEXT, price INTEGER, acc TEXT, ts INTEGER, PRIMARY KEY(tg, gid));
    CREATE TABLE IF NOT EXISTS site_reports (gid TEXT, acc TEXT, ip TEXT, why TEXT, ts INTEGER, PRIMARY KEY(gid, acc));
    CREATE TABLE IF NOT EXISTS site_devs (acc TEXT PRIMARY KEY, name TEXT, about TEXT, site TEXT, ts INTEGER);`);
  const cols = ctx.db.raw.prepare('PRAGMA table_info(site_games)').all().map((c) => c.name);
  if (!cols.includes('promo_until')) ctx.db.raw.exec('ALTER TABLE site_games ADD COLUMN promo_until INTEGER DEFAULT 0');
  if (!cols.includes('auto')) ctx.db.raw.exec('ALTER TABLE site_games ADD COLUMN auto TEXT');
  require('./site.js').ensure(ctx);
  ctx.siteGamesReady = true;
}

const str = (s, n) => String(s == null ? '' : s).replace(/[\u0000-\u0008\u000b-\u001f\u007f‪-‮⁦-⁩]/g, '').replace(/\n{3,}/g, '\n\n').trim().slice(0, n);
const line = (s, n) => str(s, n * 2).replace(/\s+/g, ' ').slice(0, n);
function httpsUrl(u) {
return url(u); }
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
    langs: sub(Array.isArray(d.langs) ? (d.langs.includes('none') ? ['none'] : d.langs) : [], LANGS, 23),
    price: Math.round(+d.price) >= PRICE_MIN ? Math.min(PRICE_MAX, Math.round(+d.price)) : 0, version: line(d.version, 20), cover: img(d.cover),
    shots: (Array.isArray(d.shots) ? d.shots.map(img).filter(Boolean) : []).slice(0, 6),
    video: /^https:\/\/(www\.|m\.)?(youtube\.com|youtu\.be)\//.test(yt) ? yt : '',
    age16: !!d.age16 || !!d.age18, age18: !!d.age18, dev: line(d.dev, 40), contact: line(d.contact, 120), agree: !!d.agree,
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
  if (!g.langs.length) m.push('langs');
  if (g.kind === 'mods' && !g.forGame) m.push('forGame');
  if (!g.agree) m.push('agree');
  return m;
}
// публичная часть (контакт видит только модератор)
const pubOf = (g) => { const o = { ...g }; delete o.contact; delete o.agree; return o; };
// платная игра: ссылки на файлы видят только купившие и автор (kind ссылки остаётся — магазин рисует кнопки «Купить»)
const shopOf = (g) => (g.price ? { ...g, play: '', links: (g.links || []).map((l) => ({ k: l.k, url: '' })), locked: true, hasPlay: !!g.play } : g);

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
  const sales = { n: ctx.db.get('SELECT COUNT(*) AS n FROM site_owns WHERE gid=?', row.id).n, s: ctx.db.get("SELECT COALESCE(SUM(delta),0) AS s FROM site_ledger WHERE kind='earn' AND ref=?", row.id).s };
  return { id: row.id, state: row.state, note: row.note || '', hidden: !!row.hidden, live: !!row.pub && !row.hidden, draft: row.draft ? JSON.parse(row.draft) : null, pv: row.pv, updated: row.updated,
    stats: row.pub ? { ...stats(ctx, row.id), sales: sales.n, earned: sales.s } : null, promo: row.promo_until > Date.now() ? row.promo_until : 0, auto: row.auto || '' };
}
/* 5 дек (владелец: «есть просто человек, а есть разработчик… свои инструменты»): профиль разработчика.
   Стать разработчиком можно только с входом (Telegram, почта или Google) — иначе аккаунт живёт в одном браузере
   и автор потеряет игры и заработок. Без профиля отправить игру на проверку нельзя (err 'dev'). */
const devOf = (ctx, acc) => ctx.db.get('SELECT name, about, site, ts FROM site_devs WHERE acc=?', acc) || null;
const canDev = (ctx, a) => !!(a.tg || ctx.db.get('SELECT 1 AS x FROM site_mail WHERE acc=?', a.id) || ctx.db.get('SELECT 1 AS x FROM site_google WHERE acc=?', a.id));
function devName(ctx, acc, g) {
  const d = devOf(ctx, acc);
  if (d && d.name) return d.name;
  if (g.dev) return g.dev;
  const a = ctx.db.get('SELECT nick FROM site_accounts WHERE id=?', acc);
  return (a && a.nick) || 'Indie';
}
function list(ctx) {
  const c = ctx.cache.siteGames;
  if (c && Date.now() - c.at < 60e3) return c.v;
  const now = Date.now();
  const v = ctx.db.all('SELECT id, acc, pub, pub_ts, promo_until FROM site_games WHERE pub IS NOT NULL AND hidden=0 ORDER BY pub_ts DESC LIMIT 300')
    .map((r) => ({ id: r.id, ...shopOf(JSON.parse(r.pub)), devSeed: r.acc.slice(0, 6), ts: r.pub_ts, promo: r.promo_until > now ? 1 : 0 }));
  ctx.cache.siteGames = { at: now, v };
  return v;
}

const owners = (ctx) => [...new Set([...(ctx.cfg.adminTgIds || []), ...(ctx.cfg.devIds || [])])];
const e = (x) => String(x).replace(/[&<>]/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;' }[c]));
const SITE = 'https://yompix.github.io/studio/';
async function notifyAuthor(ctx, acc, text) {
  const a = ctx.db.get('SELECT tg FROM site_accounts WHERE id=?', acc);
  if (a && a.tg) await ctx.tg.call('sendMessage', { chat_id: a.tg, text, parse_mode: 'HTML', link_preview_options: { is_disabled: true } }).catch(() => null);
}

/* 5 дек (владелец: «ты как-то сам автоматически должен проверять игру, у меня не будет времени всех проверить»):
   автопроверка без человека. Всё чисто — игра сразу в магазине, владельцу короткая заметка с /gamehide.
   Что-то не так — игра ждёт владельца (как раньше), в сообщении — что именно смутило.
   Проверяем: ссылки ведут на известные площадки и открываются; в тексте нет мата, 18+, казино (у игры с меткой 18+ — можно), читов и рекламы;
   название не выдаёт себя за игры студии; у автора не скрывали игры по жалобам. Картинки без нейросети не проверить —
   их закрывают жалобы игроков (3 разных человека — игра скрыта до решения владельца). */
const TRUST = ['itch.io', 'play.google.com', 'apps.apple.com', 'store.steampowered.com', 'steamcommunity.com', 'github.com', 'github.io', 'gamejolt.com',
  'modrinth.com', 'curseforge.com', 'planetminecraft.com', 'gamebanana.com', 'newgrounds.com', 'crazygames.com', 'poki.com', 'yompix.github.io',
  'pages.dev', 'netlify.app', 'vercel.app', 'youtube.com', 'youtu.be', 'galaxy.store', 'appgallery.huawei.com', 'microsoft.com', 'epicgames.com', 'gog.com'];
const trusted = (u) => { try { const h = new URL(u).hostname.toLowerCase(); return TRUST.some((t) => h === t || h.endsWith('.' + t)); } catch { return false; } };
const W = '(?<![\\p{L}\\p{N}])';
const BAD = [
  ['мат', new RegExp(W + '(ху[йеёия]|пизд|п[иі]зд|еба[нлт]|ёба|въеб|заеб|уеб|бля[дт]|блять|бля(?!\\p{L})|сука|суки|мудак|мудил|залуп|пидор|пидар|гандон|шлюх|fuck|shit|cunt|bitch|nigg|fag)', 'iu')],
  ['18+', new RegExp(W + '(порн|porn|хентай|hentai|nsfw|xxx|секс|sex\\b|nude|голы[йе]|голая|эрот|erotic|onlyfans|18\\+)', 'iu')],
  ['казино/ставки', new RegExp(W + '(казино|casino|ставк[аи]|букмекер|1xbet|слот[ыа]|slots?\\b|рулетк|roulette|jackpot)', 'iu')],
  ['читы/взлом', new RegExp(W + '(чит[ыа]?\\b|cheats?\\b|взлом|hack|crack|кряк|keygen|кейген|free robux|робукс|aimbot|аимбот|wallhack|вх\\b)', 'iu')],
  ['реклама/деньги', new RegExp('(t\\.me/|telegram\\.me/|discord\\.gg/|wa\\.me/|' + W + 'заработ|' + W + 'earn money|' + W + 'airdrop|' + W + 'крипт|' + W + 'crypto|' + W + 'usdt|' + W + 'промокод|' + W + 'promo code|https?://)', 'iu')],
];
const OURS = /hush\s*till\s*six|lantern|novograd|новоград|babelframe|what\s+the\s+lake\s+keeps|office\s*dreams|yompix/i;
async function reachable(ctx, u) {
  if (ctx.siteLinkCheck) return ctx.siteLinkCheck(u);
  const ctl = new AbortController(), tm = setTimeout(() => ctl.abort(), 7000);
  try {
    const r = await fetch(u, { method: 'GET', redirect: 'follow', signal: ctl.signal, headers: { 'user-agent': 'Mozilla/5.0 (compatible; YompixLinkCheck/1.0)', accept: 'text/html,*/*' } });
    try { await r.body?.cancel(); } catch {}
    return r.status < 400 || r.status === 403 || r.status === 429;   // 403/429 — площадка не пускает роботов, но страница есть
  } catch { return false; } finally { clearTimeout(tm); }
}
async function autoCheck(ctx, g, acc, id) {
  const why = [];
  const text = [g.title, g.short, g.about, g.how, g.forGame, g.dev, ...(g.feats || [])].join('\n');
  // 7 дек (владелец: «всё можно, если 18+… вдруг ГТА какая-то, в Стиме есть и у нас можно»): у игры с меткой 18+
  // мат, взрослое и казино внутри игры не останавливают автопроверку; без метки — ждёт владельца с подсказкой автору.
  const ADULT = ['мат', '18+', 'казино/ставки'];
  for (const [name, re] of BAD) if (!(g.age18 && ADULT.includes(name)) && re.test(text)) why.push(ADULT.includes(name) ? name + ' (если игра для взрослых — поставь метку 18+)' : name);
  if (/(.)\1{7,}/u.test(text)) why.push('спам-символы');
  if (OURS.test(g.title + ' ' + g.dev)) why.push('название как у игр студии');
  const urls = [g.play, ...g.links.map((l) => l.url)].filter(Boolean);
  const bad = urls.filter((u) => !trusted(u));
  if (bad.length) why.push('незнакомые сайты: ' + bad.map((u) => { try { return new URL(u).hostname; } catch { return u; } }).join(', '));
  const dead = [];
  await Promise.all(urls.filter(trusted).map(async (u) => { if (!(await reachable(ctx, u))) dead.push(u); }));
  if (dead.length) why.push('не открываются: ' + dead.join(', '));
  if (ctx.db.get("SELECT 1 AS x FROM site_games WHERE acc=? AND id<>? AND hidden=1 AND (note='reports' OR state='hidden')", acc, id || '')) why.push('у автора уже скрывали игру');
  const other = ctx.db.all('SELECT id, pub FROM site_games WHERE pub IS NOT NULL AND acc<>?', acc).find((r) => { try { return JSON.parse(r.pub).title.toLowerCase() === g.title.toLowerCase(); } catch { return false; } });
  if (other) why.push('такое же название у другой игры (' + other.id + ')');
  return why;
}
function publish(ctx, row, d, now) {
  ctx.db.run("UPDATE site_games SET pub=?, state='live', note='', hidden=0, pub_ts=COALESCE(pub_ts, ?), updated=? WHERE id=?", JSON.stringify({ ...pubOf(d), dev: devName(ctx, row.acc, d) }), now, now, row.id);
  ctx.db.run('DELETE FROM site_reports WHERE gid=?', row.id);
  ctx.cache.siteGames = null;
}
const toOwners = (ctx, text) => Promise.all(owners(ctx).map((to) => ctx.tg.call('sendMessage', { chat_id: to, text, parse_mode: 'HTML', link_preview_options: { is_disabled: true } }).catch(() => null)));

// команды владельца в боте
async function moderate(ctx, cmd, arg) {
  ensure(ctx);
  if (cmd === 'payouts') {
    const rows = ctx.db.all("SELECT * FROM site_ledger WHERE kind='payout' AND state='wait' ORDER BY id");
    if (!rows.length) return 'Заявок на вывод нет.';
    return '💸 <b>Заявки на вывод</b>\n\n' + rows.map((r) => `№${r.id} · ⭐ ${-r.delta} · tg ${r.tg} · ${e(r.ref || '')}`).join('\n') + '\n\nВыплатил сам — <code>/payok №</code>; отказать (звёзды вернутся на баланс автора) — <code>/payno № причина</code>';
  }
  if (cmd === 'payok' || cmd === 'payno') {
    const [n, ...rest] = String(arg || '').trim().split(/\s+/);
    const r = /^\d+$/.test(n || '') && ctx.db.get("SELECT * FROM site_ledger WHERE id=? AND kind='payout' AND state='wait'", +n);
    if (!r) return 'Нет такой заявки. Список: /payouts';
    if (cmd === 'payok') {
      ctx.db.run("UPDATE site_ledger SET state='paid' WHERE id=?", r.id);
      if (r.tg) await ctx.tg.call('sendMessage', { chat_id: r.tg, text: `💸 Выплата ⭐ ${-r.delta} по заявке №${r.id} отправлена. Спасибо, что делаешь игры!` }).catch(() => null);
      return `✅ Заявка №${r.id} отмечена выплаченной.`;
    }
    const why = str(rest.join(' '), 300) || '—';
    ctx.db.tx(() => { ctx.db.run("UPDATE site_ledger SET state='no' WHERE id=?", r.id); require('./site.js').addLedger(ctx, r.tg, -r.delta, 'payback', String(r.id), r.acc); });
    if (r.tg) await ctx.tg.call('sendMessage', { chat_id: r.tg, text: `↩️ Заявка на вывод №${r.id} отклонена, ⭐ ${-r.delta} вернулись на баланс.\nПричина: ${why}` }).catch(() => null);
    return `↩️ Заявка №${r.id} отклонена, звёзды вернулись автору.`;
  }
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
    if (missing(d).filter((k) => k !== 'langs').length) return 'Не хватает: ' + missing(d).join(', ');
    publish(ctx, row, d, now);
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

// заработок автора: всего, выведено/в заявках, можно вывести
const withdrawable = (ctx, tg) => {
  const g = ctx.db.get("SELECT COALESCE(SUM(CASE WHEN kind='earn' THEN delta END),0) AS earn, COALESCE(SUM(CASE WHEN kind IN ('payout','payback') THEN delta END),0) AS out FROM site_ledger WHERE tg=?", tg);
  return Math.max(0, g.earn + g.out);
};
function money(ctx, a) {
  if (!a.tg) return { tg: false, earned: 0, can: 0, wait: 0, min: PAYOUT_MIN, cut: CUT, promo: PROMO };
  const earned = ctx.db.get("SELECT COALESCE(SUM(delta),0) AS s FROM site_ledger WHERE tg=? AND kind='earn'", a.tg).s;
  const wait = ctx.db.get("SELECT COALESCE(SUM(-delta),0) AS s FROM site_ledger WHERE tg=? AND kind='payout' AND state='wait'", a.tg).s;
  return { tg: true, earned, can: Math.min(withdrawable(ctx, a.tg), require('./site.js').balanceOf(ctx, a.tg)), wait, min: PAYOUT_MIN, cut: CUT, promo: PROMO };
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

  const authed = ['/api/site/img', '/api/site/mygames', '/api/site/mygame', '/api/site/dev', '/api/site/gamelinks', '/api/site/pay', '/api/site/promo', '/api/site/payout', '/api/site/report'].some((x) => p === x || p.startsWith(x + '/'));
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
  if (p === '/api/site/dev' && req.method === 'GET') return send(200, { ok: true, dev: devOf(ctx, a.id), can: canDev(ctx, a) });
  if (p === '/api/site/dev' && req.method === 'POST') {
    if (!rl(ctx, 'dev:' + a.id, 20, 3600e3)) return send(429, { ok: false, err: 'slow' });
    const j = await body(4096);
    if (!j) return send(400, { ok: false, err: 'bad' });
    if (!canDev(ctx, a)) return send(200, { ok: false, err: 'login' });
    const name = line(j.name, 40), about = str(j.about, 400), site = httpsUrl(j.site);
    if (name.length < 2) return send(200, { ok: false, err: 'name' });
    if (OURS.test(name)) return send(200, { ok: false, err: 'ours' });
    const was = devOf(ctx, a.id);
    ctx.db.run('INSERT INTO site_devs(acc,name,about,site,ts) VALUES(?,?,?,?,?) ON CONFLICT(acc) DO UPDATE SET name=excluded.name, about=excluded.about, site=excluded.site', a.id, name, about, site, now);
    if (!was) await toOwners(ctx, `🧑‍💻 <b>Новый разработчик</b>: ${e(name)}${site ? '\n' + e(site) : ''}${a.tg ? ' · tg ' + a.tg : ''}`);
    return send(200, { ok: true, dev: devOf(ctx, a.id), can: true });
  }
  if (p === '/api/site/mygames' && req.method === 'GET') {
    return send(200, { ok: true, dev: devOf(ctx, a.id), can: canDev(ctx, a), games: ctx.db.all('SELECT * FROM site_games WHERE acc=? ORDER BY created', a.id).map((r) => devView(ctx, r)), money: money(ctx, a) });
  }
  const S = require('./site.js');
  const liveGame = (gid) => GID_RE.test(gid || '') && ctx.db.get('SELECT * FROM site_games WHERE id=? AND pub IS NOT NULL AND hidden=0', gid);
  // ссылки платной игры — купившему (по Telegram) и автору
  m = /^\/api\/site\/gamelinks\/(u-[a-z0-9]{8})$/.exec(p);
  if (m && req.method === 'GET') {
    const r = ctx.db.get('SELECT * FROM site_games WHERE id=? AND pub IS NOT NULL', m[1]);
    if (!r) return send(404, { ok: false });
    const g = JSON.parse(r.pub);
    const mine = r.acc === a.id || (a.tg && ctx.db.get('SELECT 1 AS x FROM site_owns WHERE tg=? AND gid=?', a.tg, r.id));
    if (g.price && !mine) return send(200, { ok: false, err: 'buy', price: g.price });
    return send(200, { ok: true, play: g.play || '', links: g.links || [] });
  }
  // покупка игры или чаевые автору — со звёзд кошелька сайта; автору 80 %
  if (p === '/api/site/pay' && req.method === 'POST') {
    if (!rl(ctx, 'pay:' + a.id, 30, 3600e3)) return send(429, { ok: false, err: 'slow' });
    const j = await body(512) || {}, r = liveGame(j.id);
    if (!r) return send(404, { ok: false, err: 'none' });
    if (!a.tg) return send(200, { ok: false, err: 'link' });
    const g = JSON.parse(r.pub), kind = j.kind === 'tip' ? 'tip' : 'buy';
    const sum = kind === 'tip' ? (TIPS.includes(+j.amount) ? +j.amount : 0) : g.price;
    if (!sum) return send(400, { ok: false, err: 'bad' });
    const au = ctx.db.get('SELECT tg FROM site_accounts WHERE id=?', r.acc) || {};
    if (r.acc === a.id || (au.tg && au.tg === a.tg)) return send(200, { ok: false, err: 'own' });
    if (!au.tg) return send(200, { ok: false, err: 'notip' });   // автор не привязал Telegram — его доле некуда прийти
    let err = null;
    ctx.db.tx(() => {
      if (kind === 'buy' && ctx.db.get('SELECT 1 AS x FROM site_owns WHERE tg=? AND gid=?', a.tg, r.id)) { err = 'have'; return; }
      if (S.balanceOf(ctx, a.tg) < sum) { err = 'money'; return; }
      S.addLedger(ctx, a.tg, -sum, kind, r.id, a.id);
      S.addLedger(ctx, au.tg || null, Math.floor(sum * CUT), 'earn', r.id, r.acc);
      if (kind === 'buy') ctx.db.run('INSERT INTO site_owns(tg,gid,price,acc,ts) VALUES(?,?,?,?,?)', a.tg, r.id, sum, a.id, now);
    });
    const me = ctx.db.get('SELECT * FROM site_accounts WHERE id=?', a.id);
    const w = { bal: S.balanceOf(ctx, a.tg) };
    if (err === 'have') return send(200, { ok: true, have: true, ...w, play: g.play || '', links: g.links || [] });
    if (err) return send(200, { ok: false, err, ...w });
    if (au.tg) ctx.tg.call('sendMessage', { chat_id: au.tg, text: (kind === 'buy' ? '🛒 Купили «' : '💛 Чаевые за «') + g.title + '»: +⭐ ' + Math.floor(sum * CUT) + ' на твой баланс на сайте Yompix.\n' + SITE + '#publish' }).catch(() => null);
    return send(200, { ok: true, ...w, play: kind === 'buy' ? g.play || '' : undefined, links: kind === 'buy' ? g.links || [] : undefined, nick: me && me.nick });
  }
  // продвижение: полка «Рекомендуем» на 7 дней
  if (p === '/api/site/promo' && req.method === 'POST') {
    const j = await body(256) || {}, r = liveGame(j.id);
    if (!r || r.acc !== a.id) return send(404, { ok: false, err: 'none' });
    if (!a.tg) return send(200, { ok: false, err: 'link' });
    let err = null, until = 0;
    ctx.db.tx(() => {
      const busy = ctx.db.get('SELECT COUNT(*) AS n FROM site_games WHERE promo_until>? AND id<>?', now, r.id).n;
      if (busy >= PROMO.slots) { err = 'full'; return; }
      if (S.balanceOf(ctx, a.tg) < PROMO.price) { err = 'money'; return; }
      S.addLedger(ctx, a.tg, -PROMO.price, 'promo', r.id, a.id);
      until = Math.max(now, r.promo_until || 0) + PROMO.days * 864e5;
      ctx.db.run('UPDATE site_games SET promo_until=? WHERE id=?', until, r.id);
    });
    ctx.cache.siteGames = null;
    if (!err) toOwners(ctx, `📣 Продвижение: «${e(JSON.parse(r.pub).title)}» на полке «Рекомендуем» до ${new Date(until).toISOString().slice(0, 10)} (+⭐ ${PROMO.price}). Снять: <code>/gamehide ${r.id}</code>`).catch(() => null);
    return send(200, { ok: !err, err, until, bal: S.balanceOf(ctx, a.tg) });
  }
  // заявка на вывод заработка (только заработанное на играх, не пополненное)
  if (p === '/api/site/payout' && req.method === 'POST') {
    if (!rl(ctx, 'payout:' + a.id, 5, 864e5)) return send(429, { ok: false, err: 'slow' });
    const j = await body(512) || {};
    if (!a.tg) return send(200, { ok: false, err: 'link' });
    const how = str(j.how, 200);
    if (how.length < 4) return send(200, { ok: false, err: 'how' });
    let err = null, id = 0, sum = 0;
    ctx.db.tx(() => {
      sum = Math.min(withdrawable(ctx, a.tg), S.balanceOf(ctx, a.tg));
      if (sum < PAYOUT_MIN) { err = 'min'; return; }
      id = S.addLedger(ctx, a.tg, -sum, 'payout', how, a.id, 'wait');
    });
    if (err) return send(200, { ok: false, err, min: PAYOUT_MIN, money: money(ctx, a) });
    await toOwners(ctx, `💸 <b>Заявка на вывод №${id}</b>\n⭐ ${sum} · tg ${a.tg} · ${e(a.nick || '')}\nКуда: ${e(how)}\n\nВыплатил — <code>/payok ${id}</code>\nОтказать — <code>/payno ${id} причина</code>`);
    return send(200, { ok: true, id, sum, money: money(ctx, a) });
  }
  // жалоба: 3 разных человека (разные аккаунты и адреса) — игра скрыта до решения владельца
  if (p === '/api/site/report' && req.method === 'POST') {
    if (!rl(ctx, 'rep:' + a.id, 10, 864e5)) return send(429, { ok: false, err: 'slow' });
    const j = await body(1024) || {}, r = liveGame(j.id);
    if (!r) return send(404, { ok: false, err: 'none' });
    if (r.acc === a.id) return send(200, { ok: false, err: 'own' });
    const why = ['virus', 'adult', 'steal', 'broken', 'scam', 'other'].includes(j.why) ? j.why : 'other';
    if (why === 'adult' && JSON.parse(r.pub).age18) return send(200, { ok: true });   // у игры метка 18+ — «взрослое» не нарушение
    ctx.db.run('INSERT OR IGNORE INTO site_reports(gid,acc,ip,why,ts) VALUES(?,?,?,?,?)', r.id, a.id, require('crypto').createHmac('sha256', String(ctx.cfg.sessionSecret || ctx.cfg.webhookSecret || 'yomp')).update(String(ip || '')).digest('base64url').slice(0, 16), why, now);   // 16 дек: не сам IP, а его отпечаток — только чтобы один человек не жаловался за многих
    const n = ctx.db.get('SELECT COUNT(DISTINCT ip) AS n FROM site_reports WHERE gid=?', r.id).n;
    const t = JSON.parse(r.pub).title;
    if (n >= REPORTS_HIDE) {
      ctx.db.run("UPDATE site_games SET hidden=1, state='hidden', note='reports', updated=? WHERE id=?", now, r.id);
      ctx.cache.siteGames = null;
      const all = ctx.db.all('SELECT why, COUNT(*) AS n FROM site_reports WHERE gid=? GROUP BY why', r.id).map((x) => x.why + ' ×' + x.n).join(', ');
      await toOwners(ctx, `🚩 <b>«${e(t)}» скрыта по жалобам</b> (${n}): ${e(all)}\n👀 ${SITE}?pv=${r.pv}#${r.id}\n\nВернуть: <code>/gameok ${r.id}</code>`);
      await notifyAuthor(ctx, r.acc, `🚩 «${e(t)}» временно скрыта: на неё пожаловались игроки. Владелец студии посмотрит и ответит.`);
    } else await toOwners(ctx, `🚩 Жалоба на «${e(t)}» (${why}), всего ${n} из ${REPORTS_HIDE}. Скрыть сразу: <code>/gamehide ${r.id}</code>`);
    return send(200, { ok: true });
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
      if (!devOf(ctx, a.id)) return send(200, { ok: false, err: canDev(ctx, a) ? 'dev' : 'login', game: devView(ctx, row) });
      if (row.state !== 'pending') {   // повторное нажатие без правок не засыпает владельца сообщениями
        if (!rl(ctx, 'gsend:' + a.id, 6, 3600e3)) return send(429, { ok: false, err: 'slow' });
        if (g.price && !a.tg) return send(200, { ok: false, err: 'link', game: devView(ctx, row) });   // платная — только с Telegram (туда приходит заработок)
        ctx.db.run("UPDATE site_games SET state='pending', note='', sent_ts=?, sent=draft WHERE id=?", now, id);
        const why = await autoCheck(ctx, g, a.id, id);
        const links = [g.play && '▶️ ' + g.play, ...g.links.map((l) => '⬇️ ' + l.url), g.video && '🎬 ' + g.video].filter(Boolean).map(e).join('\n');
        const head = `<b>${e(g.title)}</b> · ${e(g.kind)}${g.forGame ? ' · ' + e(g.forGame) : ''}${g.age18 ? ' · 18+' : g.age16 ? ' · 16+' : ''}${g.price ? ' · ⭐ ' + g.price : ''}\n${e(g.short)}`;
        const who = `👤 ${e(devName(ctx, a.id, g))} · связь: ${e(g.contact || '—')}${a.tg ? ' · tg ' + a.tg : ''}`;
        if (!why.length) {
          ctx.db.run("UPDATE site_games SET auto='ok' WHERE id=?", id);
          publish(ctx, ctx.db.get('SELECT * FROM site_games WHERE id=?', id), g, now);
          await toOwners(ctx, `🤖 <b>Автопроверка опубликовала</b>${row.pub ? ' (правка)' : ''}\n${head}\n\n${links}\n${who}\n👀 ${SITE}#${id}\n\nЕсли что-то не так: <code>/gamehide ${id}</code>`);
        } else {
          ctx.db.run('UPDATE site_games SET auto=? WHERE id=?', why.join('; ').slice(0, 500), id);
          await toOwners(ctx, `🎮 <b>Игра ждёт тебя</b>${row.pub ? ' (правка)' : ''}\n🤖 Автопроверка не пропустила: ${e(why.join('; '))}\n\n${head}\n\n${e(g.about.slice(0, 900))}\n\n${links}\n\n${who}\n👀 Как выглядит: ${SITE}?pv=${row.pv}#${id}\n\n✅ <code>/gameok ${id}</code>\n❌ <code>/gameno ${id} причина</code>`);
        }
      }
    }
    return send(200, { ok: true, game: devView(ctx, ctx.db.get('SELECT * FROM site_games WHERE id=?', id)) });
  }
  return send(404, { ok: false });
}

module.exports = { handle, moderate, ensure, clean, missing, autoCheck, BAD, GENRES, PLATS, LINKS, LANGS, TIPS, PROMO };
