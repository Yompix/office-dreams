'use strict';
/* 31 дек (владелец: «свой донатный сервис, как DonationAlerts»): страница доната, оповещения на стрим, цель, панель. Проект — apps/donate.
   Деньги: только звёзды Telegram, счёт выставляет наш бот, звёзды приходят на баланс бота. Чужие деньги не принимаем и не храним.
   Путь: страница → POST /api/don/new (имя, сообщение, сумма) → счёт Telegram с payload «don:<id>» → successful_payment →
   строка «paid», событие в don_ev → окно OBS (GET /api/don/feed) показывает оповещение. Тот же платёж пишется в game_sponsors:
   кошелёк, стена спонсоров и «цель месяца» сайта считаются как раньше.
   Ключи: окно OBS (k=…) умеет только читать оповещения; панель — всё остальное. Выдаёт бот владельцу по /donat, новые — /donatreset. */
const crypto = require('crypto');
const Sp = require('./sponsors.js');

const SITE = 'https://yompix.github.io/studio/donate/';
const MIN = 10, MAX = 10000, WINDOW = 30 * 60e3, KEEP_NEW = 7 * 86400e3;
const DEF = { min: 50, dur: 9, vol: 70, showMsg: true, filter: true, paused: false, skip: 0, goal: { on: false, title: '', need: 1000, from: 0 } };
const TIERS = [50, 250, 1000];

const kvGet = (ctx, k) => { const r = ctx.db.get('SELECT v FROM kv WHERE k=?', k); return r ? r.v : null; };
const kvSet = (ctx, k, v) => ctx.db.run('INSERT INTO kv(k,v) VALUES(?,?) ON CONFLICT(k) DO UPDATE SET v=excluded.v', k, String(v));
const rid = (n) => crypto.randomBytes(n).toString('base64url');

function ensure(ctx) {
  if (ctx._donOk) return;
  for (const q of `CREATE TABLE IF NOT EXISTS don (id TEXT PRIMARY KEY, ts INTEGER, paid INTEGER, st TEXT, stars INTEGER, label TEXT, name TEXT, msg TEXT, lang TEXT, held TEXT, uid INTEGER, charge TEXT UNIQUE, hidden INTEGER DEFAULT 0);
CREATE INDEX IF NOT EXISTS don_paid ON don(st, paid);
CREATE TABLE IF NOT EXISTS don_ev (seq INTEGER PRIMARY KEY AUTOINCREMENT, ts INTEGER, don TEXT, demo TEXT);`.split(';\n')) ctx.db.run(q.replace(/;$/, ''));
  ctx._donOk = true;
}

/* ---------- тексты ---------- */
const clip = (s, n) => Array.from(s).slice(0, n).join('');
// без управляющих, невидимых и «переворачивающих» знаков; не больше двух «наворотов» над буквой (зальго)
const tidy = (s, n) => clip(String(s == null ? '' : s).normalize('NFC').replace(/[\u00ad\u200b-\u200f\u202a-\u202e\u2060-\u206f\ufeff]/g, '').replace(/[\p{Cc}\p{Cs}\p{Co}\u2028\u2029]/gu, ' ').replace(/(\p{M}{2})\p{M}+/gu, '$1').replace(/\s+/g, ' ').trim(), n);
const HATE = /(?<![\p{L}\p{N}])(хохол|хохл[ыау]|кацап|москал|чурк[аи]|жид[ыа]?(?![\p{L}])|ниг+ер|негр(ы|ов|а)?(?![\p{L}])|ch[i1]nk|k[i1]ke|tr[a4]nn|heil|hitler|гитлер|зиг\s*хайль)/iu;
const LINK = /https?:|www\.|(?<![\p{L}\p{N}])[\p{L}\p{N}-]{2,}\.(ru|com|net|org|me|gg|ua|io|xyz|top|site|online|link|shop|by|kz)(?![\p{L}\p{N}])/iu;
// почему текст не показываем на стриме сразу: null — можно
function reason(text) {
  const BAD = require('./sitegames.js').BAD || [];
  // «х у й», «f.u.c.k», «blуаt» латиницей вперемешку: проверяем и как есть, и без разделителей между одиночными буквами
  const joined = text.replace(/(?<![\p{L}\p{N}])((?:[\p{L}\p{N}][\s.\-_*]+){2,}[\p{L}\p{N}])(?![\p{L}\p{N}])/gu, (m) => m.replace(/[\s.\-_*]+/g, ''));
  for (const t of [text, joined]) {
    for (const [n, re] of BAD) if (['мат', '18+', 'казино/ставки', 'реклама/деньги'].includes(n) && re.test(t)) return n;
    if (HATE.test(t)) return 'оскорбление';
    if (LINK.test(t)) return 'ссылка';
  }
  return null;
}

/* ---------- настройки и ключи ---------- */
function cfgOf(ctx) {
  let c = {}; try { c = JSON.parse(kvGet(ctx, 'don_cfg') || '{}'); } catch { /* испорчено — настройки по умолчанию */ }
  return Object.assign({}, DEF, c, { goal: Object.assign({}, DEF.goal, c.goal) });
}
const saveCfg = (ctx, c) => kvSet(ctx, 'don_cfg', JSON.stringify(c));
function keys(ctx, fresh) {
  if (fresh || !kvGet(ctx, 'don_k_obs')) kvSet(ctx, 'don_k_obs', rid(18));
  if (fresh || !kvGet(ctx, 'don_k_panel')) kvSet(ctx, 'don_k_panel', rid(24));
  return { obs: kvGet(ctx, 'don_k_obs'), panel: kvGet(ctx, 'don_k_panel') };
}
function keyOk(ctx, which, got) {
  const want = kvGet(ctx, which); if (!want || !got) return false;
  const a = Buffer.from(String(got)), b = Buffer.from(want);
  return a.length === b.length && crypto.timingSafeEqual(a, b);
}

/* ---------- донаты ---------- */
const event = (ctx, don, now, demo) => ctx.db.run('INSERT INTO don_ev(ts,don,demo) VALUES(?,?,?)', now, don, demo ? JSON.stringify(demo) : null);
const shown = (r) => ({ name: r.held && r.held.startsWith('имя') ? '' : r.name, msg: r.held ? '' : r.msg, stars: r.stars, label: r.label || '' });
const goalView = (ctx, c) => !c.goal.on ? null : {
  title: c.goal.title, need: c.goal.need,
  have: (ctx.db.get("SELECT COALESCE(SUM(stars),0) AS s FROM don WHERE st='paid' AND paid>=?", c.goal.from) || { s: 0 }).s,
};
function lists(ctx) {
  const m0 = ctx.now() - 30 * 86400e3;
  const last = ctx.db.all("SELECT * FROM don WHERE st='paid' AND hidden=0 ORDER BY paid DESC, rowid DESC LIMIT 8").map((r) => Object.assign(shown(r), { ts: r.paid }));
  const sum = new Map();
  for (const r of ctx.db.all("SELECT * FROM don WHERE st='paid' AND hidden=0 AND stars>0 AND paid>=?", m0)) {
    const n = shown(r).name; if (!n) continue;   // безымянных в топе не складываем в одного «анонима»
    const k = n.toLowerCase(), o = sum.get(k) || { name: n, stars: 0 }; o.stars += r.stars; sum.set(k, o);
  }
  return { last, top: [...sum.values()].sort((a, b) => b.stars - a.stars).slice(0, 5) };
}
async function create(ctx, b, now) {
  const c = cfgOf(ctx), stars = Number(b.stars);
  if (!Number.isInteger(stars) || stars < c.min || stars > MAX) return { ok: false, err: 'amount', min: c.min, max: MAX };
  const name = tidy(b.name, 24), msg = tidy(b.msg, 200), id = rid(9);
  const { title, label } = Sp.invoiceText(b.lang);
  const r = await ctx.tg.call('createInvoiceLink', { title, description: Sp.invoiceText(b.lang).description, payload: 'don:' + id, provider_token: '', currency: 'XTR', prices: [{ label, amount: stars }] });
  if (!r || !r.ok) return { ok: false, err: 'telegram' };
  ctx.db.run("DELETE FROM don WHERE st='new' AND ts<?", now - KEEP_NEW);
  ctx.db.run("INSERT INTO don(id,ts,st,stars,name,msg,lang) VALUES(?,?,'new',?,?,?,?)", id, now, stars, name, msg, String(b.lang || '').slice(0, 5));
  return { ok: true, id, url: r.result };
}
const byPayload = (ctx, p) => { ensure(ctx); const m = /^don:([\w-]{12})$/.exec(String(p || '')); return m ? ctx.db.get('SELECT * FROM don WHERE id=?', m[1]) : null; };
// можно ли принять платёж: счёт наш, ещё не оплачен, сумма та же
function validCheckout(ctx, q) {
  const r = byPayload(ctx, q.invoice_payload);
  return !!r && r.st === 'new' && q.currency === 'XTR' && q.total_amount === r.stars;
}
// true — платёж наш (даже если это повтор уведомления)
async function onPayment(ctx, m, send) {
  const sp = m.successful_payment, now = ctx.now();
  if (!/^don:/.test(String(sp.invoice_payload || ''))) return false;
  ensure(ctx);
  const charge = String(sp.telegram_payment_charge_id), n = sp.total_amount;
  if (sp.currency !== 'XTR' || ctx.db.get('SELECT 1 AS x FROM don WHERE charge=?', charge)) return true;
  let r = byPayload(ctx, sp.invoice_payload), id = r && r.id;
  const c = cfgOf(ctx);
  // деньги уже пришли: даже если строка потерялась или счёт оплатили дважды, донат записываем
  if (!r || r.st !== 'new') { id = rid(9); ctx.db.run("INSERT INTO don(id,ts,st,stars,name,msg,lang) VALUES(?,?,'new',?,?,?,?)", id, now, n, r ? r.name : '', r ? r.msg : '', r ? r.lang : ''); r = ctx.db.get('SELECT * FROM don WHERE id=?', id); }
  let held = null;
  if (c.filter) { const a = r.name && reason(r.name), b = r.msg && reason(r.msg); if (a) held = 'имя: ' + a; else if (b) held = b; }
  ctx.db.run("UPDATE don SET st='paid', paid=?, stars=?, uid=?, charge=?, held=? WHERE id=?", now, n, m.from.id, charge, held, id);
  event(ctx, id, now);
  const rec = Sp.record(ctx, m.from, charge, n, now, r.name && !(held && held.startsWith('имя')) ? r.name : 'Аноним');
  const e = (s) => String(s).replace(/[&<>]/g, (x) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;' }[x]));
  await send(ctx, m.chat.id, Sp.thanks(m.from.language_code, n, e(rec.name))).catch(() => null);
  const ids = [...new Set([...(ctx.cfg.adminTgIds || []), ...(ctx.cfg.devIds || [])])];
  for (const o of ids) await send(ctx, o, `⭐ <b>Донат ${n} ⭐</b> — ${e(r.name || 'без имени')}${r.msg ? '\n«' + e(r.msg) + '»' : ''}${held ? '\n\n🙈 Текст на стрим не пошёл (' + e(held) + '). Показать можно в панели.' : ''}`).catch(() => null);
  return true;
}

/* ---------- бот: ссылки владельцу ---------- */
function ownerLinks(ctx, fresh) {
  ensure(ctx); const k = keys(ctx, fresh);
  return (fresh ? '🔑 Ключи новые, старые ссылки больше не работают. Замени их в OBS.\n\n' : '') +
    `⭐ <b>Донаты Yompix</b>\n\n<b>Для зрителей</b> (в описание стрима, канала, поста):\n${SITE}\n\n<b>Твоя панель</b> (никому не показывай):\n${SITE}panel.html#k=${k.panel}\n\n<b>Оповещения для OBS</b> (источник «Браузер», 1920×1080):\n<code>${SITE}overlay.html#k=${k.obs}</code>\n\nЦель и список донатов для OBS — ссылки в панели.\nЕсли ссылка попала в кадр: /donatreset`;
}

/* ---------- панель ---------- */
const int = (v, a, b, d) => { const n = Math.round(Number(v)); return Number.isFinite(n) ? Math.min(b, Math.max(a, n)) : d; };
function panelView(ctx) {
  const c = cfgOf(ctx), S = (from) => ctx.db.get("SELECT COALESCE(SUM(stars),0) AS s, COUNT(*) AS n FROM don WHERE st='paid' AND charge IS NOT NULL AND paid>=?", from);
  const now = ctx.now(), t = (ctx.db.get('SELECT MAX(ts) AS t FROM don_ev') || {}).t;
  return { ok: true, cfg: c, goal: goalView(ctx, c), obs: keys(ctx).obs, sum: { day: S(now - 86400e3), month: S(now - 30 * 86400e3), all: S(0) }, seen: ctx._donSeen && now - ctx._donSeen < 15e3, lastEv: t || 0,
    list: ctx.db.all("SELECT id, paid, stars, label, name, msg, held, hidden, charge FROM don WHERE st='paid' ORDER BY paid DESC, rowid DESC LIMIT 60").map((r) => ({ id: r.id, ts: r.paid, stars: r.stars, label: r.label || '', name: r.name, msg: r.msg, held: r.held || '', hidden: !!r.hidden, hand: !r.charge })) };
}
function panelAct(ctx, b, now) {
  const c = cfgOf(ctx), row = b.id && ctx.db.get("SELECT * FROM don WHERE id=? AND st='paid'", String(b.id));
  const maxSeq = () => (ctx.db.get('SELECT COALESCE(MAX(seq),0) AS s FROM don_ev') || { s: 0 }).s;
  switch (b.act) {
    case 'cfg': {
      const v = b.v || {};
      if ('min' in v) c.min = int(v.min, MIN, 5000, c.min);
      if ('dur' in v) c.dur = int(v.dur, 5, 30, c.dur);
      if ('vol' in v) c.vol = int(v.vol, 0, 100, c.vol);
      for (const k of ['showMsg', 'filter', 'paused']) if (k in v) c[k] = !!v[k];
      saveCfg(ctx, c); break;
    }
    case 'goal': {
      const v = b.v || {};
      c.goal = { on: !!v.on, title: tidy(v.title, 60), need: int(v.need, 10, 10000000, c.goal.need), from: v.reset || !c.goal.from ? now : c.goal.from };
      saveCfg(ctx, c); break;
    }
    case 'test': event(ctx, null, now, { name: 'Yompix', msg: 'Проверка оповещения. Всё работает!', stars: TIERS.includes(Number(b.stars)) ? Number(b.stars) : 50, label: '' }); break;
    case 'skip': c.skip = maxSeq(); saveCfg(ctx, c); break;
    case 'again': if (!row) return { ok: false, err: 'gone' }; event(ctx, row.id, now); break;
    case 'show': if (!row) return { ok: false, err: 'gone' }; ctx.db.run('UPDATE don SET held=NULL, hidden=0 WHERE id=?', row.id); if (row.held) event(ctx, row.id, now); break;
    case 'hide': if (!row) return { ok: false, err: 'gone' }; ctx.db.run('UPDATE don SET hidden=1 WHERE id=?', row.id); break;
    // донат, пришедший мимо звёзд (карта, крипта): владелец вписывает сам, на стриме выходит такое же оповещение
    case 'add': {
      const label = tidy(b.label, 20); if (!label) return { ok: false, err: 'amount' };
      const id = rid(9);
      ctx.db.run("INSERT INTO don(id,ts,paid,st,stars,label,name,msg) VALUES(?,?,?,'paid',?,?,?,?)", id, now, now, int(b.stars, 0, 1000000, 0), label, tidy(b.name, 24), tidy(b.msg, 200));
      event(ctx, id, now); break;
    }
    case 'del': if (!row || row.charge) return { ok: false, err: 'gone' }; ctx.db.run('DELETE FROM don WHERE id=?', row.id); break;   // удалить можно только вписанное вручную
    default: return { ok: false, err: 'act' };
  }
  ctx._donPub = null;
  return panelView(ctx);
}

/* ---------- окно OBS ---------- */
function feed(ctx, after, now) {
  const c = cfgOf(ctx), g = goalView(ctx, c), max = (ctx.db.get('SELECT COALESCE(MAX(seq),0) AS s FROM don_ev') || { s: 0 }).s;
  const items = c.paused ? [] : ctx.db.all('SELECT * FROM don_ev WHERE seq>? AND seq>? AND ts>? ORDER BY seq LIMIT 20', after, c.skip, now - WINDOW).map((e) => {
    if (e.demo) return Object.assign({ seq: e.seq, demo: true }, JSON.parse(e.demo));
    const r = ctx.db.get('SELECT * FROM don WHERE id=?', e.don); if (!r || r.hidden) return null;
    return Object.assign({ seq: e.seq }, shown(r));
  }).filter(Boolean).map((i) => (c.showMsg ? i : Object.assign(i, { msg: '' })));
  return { ok: true, max, skip: c.skip, paused: c.paused, dur: c.dur, vol: c.vol, items, goal: g, ...lists(ctx) };
}

/* ---------- HTTP: /api/don/* ---------- */
const H = { 'access-control-allow-origin': '*', 'access-control-allow-methods': 'GET, POST, OPTIONS', 'access-control-allow-headers': 'content-type, authorization', 'access-control-max-age': '86400', 'cache-control': 'no-store', 'x-content-type-options': 'nosniff' };
function slow(ctx, key, max, win) {
  const M = (ctx._donRL = ctx._donRL || new Map()), now = Date.now();
  if (M.size > 5000) for (const [k, v] of M) if (v.end < now) M.delete(k);
  let r = M.get(key); if (!r || r.end < now) M.set(key, r = { n: 0, end: now + win });
  return ++r.n > max;
}
async function handle(ctx, req, res, p, url, ip, readBody) {
  const out = (o, s = 200) => { res.writeHead(s, { 'content-type': 'application/json; charset=utf-8', ...H }); res.end(JSON.stringify(o)); return true; };
  if (req.method === 'OPTIONS') { res.writeHead(204, H); res.end(); return true; }
  ensure(ctx);
  const now = ctx.now(), what = p.slice('/api/don/'.length), key = String(req.headers.authorization || '').replace(/^Bearer /, '');
  const body = async () => { try { const j = JSON.parse(await readBody(req, 8192)); return j && typeof j === 'object' ? j : null; } catch { return null; } };
  if (req.method === 'GET' && what === 'page') {
    if (slow(ctx, 'p:' + ip, 120, 60e3)) return out({ ok: false, err: 'slow' }, 429);
    const c = cfgOf(ctx);
    if (!ctx._donPub || Date.now() - ctx._donPub.at > 5000) ctx._donPub = { at: Date.now(), v: { ok: true, min: c.min, max: MAX, goal: goalView(ctx, c), ...lists(ctx) } };
    return out(ctx._donPub.v);
  }
  if (req.method === 'POST' && what === 'new') {
    if (slow(ctx, 'n:' + ip, 12, 60e3) || slow(ctx, 'n*', 300, 60e3)) return out({ ok: false, err: 'slow' }, 429);
    const b = await body(); if (!b || b.hp) return out({ ok: false, err: 'bad' }, 400);
    const r = await create(ctx, b, now);
    return out(r, r.ok ? 200 : r.err === 'telegram' ? 502 : 400);
  }
  if (req.method === 'GET' && what === 'st') {
    if (slow(ctx, 's:' + ip, 120, 60e3)) return out({ ok: false, err: 'slow' }, 429);
    const r = ctx.db.get('SELECT st, held FROM don WHERE id=?', String(url.searchParams.get('id') || ''));
    return r ? out({ ok: true, paid: r.st === 'paid' }) : out({ ok: false, err: 'gone' }, 404);
  }
  if (req.method === 'GET' && what === 'feed') {
    if (!keyOk(ctx, 'don_k_obs', key)) return slow(ctx, 'k:' + ip, 30, 60e3) ? out({ ok: false, err: 'slow' }, 429) : out({ ok: false, err: 'key' }, 403);
    if (!url.searchParams.has('view')) ctx._donSeen = now;   // открыто именно окно оповещений — панель показывает «OBS на связи»
    return out(feed(ctx, int(url.searchParams.get('after'), 0, Number.MAX_SAFE_INTEGER, 0), now));
  }
  if (what === 'panel') {
    if (!keyOk(ctx, 'don_k_panel', key)) return slow(ctx, 'k:' + ip, 30, 60e3) ? out({ ok: false, err: 'slow' }, 429) : out({ ok: false, err: 'key' }, 403);
    if (req.method === 'GET') return out(panelView(ctx));
    const b = await body(); if (!b) return out({ ok: false, err: 'bad' }, 400);
    return out(panelAct(ctx, b, now));
  }
  return out({ ok: false, err: 'route' }, 404);
}

module.exports = { handle, validCheckout, onPayment, ownerLinks, ensure, reason, tidy, DEF, MIN, MAX };
