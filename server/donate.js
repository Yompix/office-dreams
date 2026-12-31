'use strict';
/* 31 дек (владелец: «свой донатный сервис, как DonationAlerts»): страница доната, оповещения на стрим, цель, панель. Проект — apps/donate.
   Деньги идут прямо владельцу: звёзды — на баланс бота, остальное (PayPal, банка, крипта) — server/donpay.js. Чужие деньги не принимаем и не храним.
   Путь: страница → POST /api/don/new (имя, сообщение, сумма) → счёт Telegram с payload «don:<id>» → successful_payment →
   строка «paid», событие в don_ev → окно OBS (GET /api/don/feed) показывает оповещение. Тот же платёж пишется в game_sponsors:
   кошелёк, стена спонсоров и «цель месяца» сайта считаются как раньше.
   Ключи: окно OBS (k=…) умеет только читать оповещения; панель — всё остальное. Выдаёт бот владельцу по /donat, новые — /donatreset. */
const crypto = require('crypto');
const Sp = require('./sponsors.js');
const Pay = require('./donpay.js');

const SITE = 'https://yompix.github.io/studio/donate/';
const MIN = 10, MAX = 10000, WINDOW = 30 * 60e3, KEEP_NEW = 7 * 86400e3;
const DEF = { min: 50, dur: 9, vol: 70, showMsg: true, filter: true, paused: false, card: '', paypal: false, skip: 0, goal: { on: false, title: '', need: 1000, cur: 'XTR', from: 0 } };
const GOAL_CUR = ['XTR', 'USD', 'EUR', 'UAH', 'PLN'];

const kvGet = (ctx, k) => { const r = ctx.db.get('SELECT v FROM kv WHERE k=?', k); return r ? r.v : null; };
const kvSet = (ctx, k, v) => ctx.db.run('INSERT INTO kv(k,v) VALUES(?,?) ON CONFLICT(k) DO UPDATE SET v=excluded.v', k, String(v));
const rid = (n) => crypto.randomBytes(n).toString('base64url');

function ensure(ctx) {
  if (ctx._donOk) return;
  for (const q of `CREATE TABLE IF NOT EXISTS don (id TEXT PRIMARY KEY, ts INTEGER, paid INTEGER, st TEXT, m TEXT, cur TEXT, amt REAL, usd REAL DEFAULT 0, want TEXT, ref TEXT, name TEXT, msg TEXT, lang TEXT, held TEXT, uid INTEGER, charge TEXT UNIQUE, hidden INTEGER DEFAULT 0);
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
  // «донат криптой», «Крипто Кот» — здесь не реклама: страница сама принимает крипту
  text = text.replace(/(?<![\p{L}\p{N}])(крипт\p{L}*|crypto\p{L}*|usdt)/giu, '…');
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
// ступень анимации: 50, 250 и 1000 звёзд или столько же в деньгах
const tier = (usd) => (usd >= 12 ? 3 : usd >= 3 ? 2 : usd >= 0.6 ? 1 : 0);
const shown = (r) => ({ name: r.held && r.held.startsWith('имя') ? '' : r.name, msg: r.held ? '' : r.msg, amt: r.amt, cur: r.cur, t: tier(r.usd) });
function goalView(ctx, c) {
  if (!c.goal.on) return null;
  const all = ctx.db.all("SELECT cur, SUM(amt) AS a, SUM(usd) AS u FROM don WHERE st='paid' AND paid>=? GROUP BY cur", c.goal.from), R = Pay.rates(ctx)[c.goal.cur] || 1;
  // своя валюта цели — как есть, без пересчёта туда и обратно; остальное — по курсу
  const have = all.reduce((s, r) => s + (r.cur === c.goal.cur ? r.a : r.u / R), 0);
  return { title: c.goal.title, need: c.goal.need, cur: c.goal.cur, have: c.goal.cur === 'XTR' ? Math.floor(have + 1e-6) : Math.round(have * 100) / 100 };
}
function lists(ctx) {
  const m0 = ctx.now() - 30 * 86400e3;
  const last = ctx.db.all("SELECT * FROM don WHERE st='paid' AND hidden=0 ORDER BY paid DESC, rowid DESC LIMIT 8").map((r) => Object.assign(shown(r), { ts: r.paid }));
  const sum = new Map();
  for (const r of ctx.db.all("SELECT * FROM don WHERE st='paid' AND hidden=0 AND paid>=?", m0)) {
    const n = shown(r).name; if (!n) continue;   // безымянных в топе не складываем в одного «анонима»
    const k = n.toLowerCase(), o = sum.get(k) || { name: n, usd: 0, amt: 0, cur: r.cur };
    o.usd += r.usd; if (o.cur === r.cur) o.amt += r.amt; else o.cur = 'mix'; sum.set(k, o);
  }
  const top = [...sum.values()].sort((a, b) => b.usd - a.usd).slice(0, 5).map((o) => (o.cur === 'mix' ? { name: o.name, amt: Math.round(o.usd * 100) / 100, cur: 'USD' } : { name: o.name, amt: Math.round(o.amt * 1e6) / 1e6, cur: o.cur }));
  return { last, top };
}
const insert = (ctx, o) => { const k = Object.keys(o); ctx.db.run(`INSERT INTO don(${k.join(',')}) VALUES(${k.map(() => '?').join(',')})`, ...k.map((x) => o[x])); };
async function create(ctx, b, now) {
  const c = cfgOf(ctx), id = rid(9), m = String(b.m || 'stars'), base = { id, ts: now, st: 'new', name: tidy(b.name, 24), msg: tidy(b.msg, 200), lang: String(b.lang || '').slice(0, 5) };
  ctx.db.run("DELETE FROM don WHERE st='new' AND ts<?", now - KEEP_NEW);
  if (m !== 'stars') {
    const s = Pay.start(ctx, m, b, id, now, SITE, c); if (s.err) return { ok: false, err: s.err };
    insert(ctx, Object.assign(base, s.row));
    return Object.assign({ ok: true, id, m, amt: s.row.amt, cur: s.row.cur }, s.out);
  }
  const amt = Number(b.amt); if (!Number.isInteger(amt) || amt < c.min || amt > MAX) return { ok: false, err: 'amount' };
  const T = Sp.invoiceText(b.lang);
  const r = await ctx.tg.call('createInvoiceLink', { title: T.title, description: T.description, payload: 'don:' + id, provider_token: '', currency: 'XTR', prices: [{ label: T.label, amount: amt }] });
  if (!r || !r.ok) return { ok: false, err: 'telegram' };
  insert(ctx, Object.assign(base, { m, cur: 'XTR', amt, usd: amt * Pay.rates(ctx).XTR }));
  return { ok: true, id, m, amt, cur: 'XTR', url: r.result };
}
const byPayload = (ctx, p) => { ensure(ctx); const m = /^don:([\w-]{12})$/.exec(String(p || '')); return m ? ctx.db.get('SELECT * FROM don WHERE id=?', m[1]) : null; };
const e = (s) => String(s).replace(/[&<>]/g, (x) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;' }[x]));
const money = (amt, cur) => (cur === 'XTR' ? amt + ' ⭐' : amt + ' ' + cur);
const owners = (ctx) => [...new Set([...(ctx.cfg.adminTgIds || []), ...(ctx.cfg.devIds || [])])];
const tell = async (ctx, t) => { for (const o of owners(ctx)) await ctx.tg.call('sendMessage', { chat_id: o, text: t, parse_mode: 'HTML', link_preview_options: { is_disabled: true } }).catch(() => null); };

/* Деньги пришли (любым способом): p = { charge, m, cur, amt, usd, uid }. Один charge — один донат. */
async function settle(ctx, id, p) {
  ensure(ctx); const now = ctx.now(), c = cfgOf(ctx);
  if (ctx.db.get('SELECT 1 AS x FROM don WHERE charge=?', p.charge)) return null;
  let r = id && ctx.db.get('SELECT * FROM don WHERE id=?', id);
  // даже если строка потерялась или счёт оплатили дважды, донат записываем
  if (!r || r.st !== 'new') { id = rid(9); insert(ctx, { id, ts: now, st: 'new', name: r ? r.name : '', msg: r ? r.msg : '', lang: r ? r.lang : '' }); r = ctx.db.get('SELECT * FROM don WHERE id=?', id); }
  let held = null;
  if (c.filter) { const a = r.name && reason(r.name), b = r.msg && reason(r.msg); if (a) held = 'имя: ' + a; else if (b) held = b; }
  ctx.db.run("UPDATE don SET st='paid', paid=?, m=?, cur=?, amt=?, usd=?, uid=?, charge=?, held=? WHERE id=?", now, p.m, p.cur, p.amt, p.usd || 0, p.uid || null, p.charge, held, id);
  event(ctx, id, now); ctx._donPub = null;
  return { r, held, name: r.name && !(held && held.startsWith('имя')) ? r.name : '' };
}
const announce = (ctx, s, p) => tell(ctx, `💛 <b>Донат ${money(p.amt, p.cur)}</b> — ${e(s.r.name || 'без имени')}${s.r.msg ? '\n«' + e(s.r.msg) + '»' : ''}${s.held ? '\n\n🙈 Текст на стрим не пошёл (' + e(s.held) + '). Показать можно в панели.' : ''}`);
// уведомления от способов оплаты (donpay.js)
const hooks = (ctx) => ({
  paid: async (id, p) => { const s = await settle(ctx, id, p); if (s) await announce(ctx, s, p); },
  refund: async (charge) => { const r = ctx.db.get("SELECT * FROM don WHERE charge=? AND st='paid'", charge); if (!r) return; ctx.db.run("UPDATE don SET st='refund' WHERE id=?", r.id); ctx._donPub = null; await tell(ctx, `↩️ PayPal вернул донат ${money(r.amt, r.cur)} (${e(r.name || 'без имени')}). Из списка и цели он убран.`); },
  pending: async (id, amt, cur, why) => { const k = 'pend:' + id; if (ctx._donSeenP && ctx._donSeenP.has(k)) return; (ctx._donSeenP = ctx._donSeenP || new Set()).add(k); await tell(ctx, `⏳ Донат ${money(amt, cur)} ждёт в PayPal${why ? ' (' + e(why) + ')' : ''}. Зайди в PayPal и прими платёж, тогда он выйдет на стриме.`); },
});
/* Перевод по ссылке банка (ПУМБ и другие): банк нам о нём не сообщает. Человек нажал «Я перевёл» → владельцу приходит вопрос с кнопками. */
async function sent(ctx, id) {
  const r = ctx.db.get("SELECT * FROM don WHERE id=? AND m='card' AND st='new'", id); if (!r) return false;
  if (r.want) return true;   // уже спросили
  ctx.db.run("UPDATE don SET want='asked' WHERE id=?", id);
  for (const o of owners(ctx)) await ctx.tg.call('sendMessage', { chat_id: o, parse_mode: 'HTML', text: `🏦 <b>${e(r.name || 'Без имени')}</b> пишет, что перевёл <b>${money(r.amt, r.cur)}</b> по ссылке банка.\nКод в комментарии: <code>${r.ref}</code>${r.msg ? '\n«' + e(r.msg) + '»' : ''}\n\nПроверь приложение банка: деньги пришли?`, reply_markup: { inline_keyboard: [[{ text: '✅ Пришли', callback_data: 'don:ok:' + id }, { text: '❌ Нет', callback_data: 'don:no:' + id }]] } }).catch(() => null);
  return true;
}
async function onButton(ctx, q) {
  ensure(ctx); const ans = (t) => ctx.tg.call('answerCallbackQuery', { callback_query_id: q.id, text: t }).catch(() => null), m = /^don:(ok|no):([\w-]{12})$/.exec(String(q.data || ''));
  if (!m || !owners(ctx).map(String).includes(String(q.from.id))) return ans('');
  const r = ctx.db.get("SELECT * FROM don WHERE id=? AND m='card'", m[2]); if (!r) return ans('Этой заявки уже нет');
  if (r.st === 'paid') return ans('Уже засчитан');
  if (m[1] === 'ok') { ctx.db.run("UPDATE don SET st='new' WHERE id=?", r.id); await settle(ctx, r.id, { charge: 'card:' + r.id, m: 'card', cur: r.cur, amt: r.amt, usd: r.amt * (Pay.rates(ctx)[r.cur] || 0) }); } else ctx.db.run("UPDATE don SET st='no' WHERE id=?", r.id);
  await ans(m[1] === 'ok' ? 'Засчитал, выходит на стрим' : 'Не засчитываю');
  if (q.message) await ctx.tg.call('editMessageText', { chat_id: q.message.chat.id, message_id: q.message.message_id, parse_mode: 'HTML', text: `${m[1] === 'ok' ? '💛 Засчитан' : '❌ Не засчитан'}: ${money(r.amt, r.cur)}, ${e(r.name || 'без имени')} (${r.ref})` + (m[1] === 'ok' ? '' : '\nЕсли деньги придут позже, нажми кнопку ещё раз.'), ...(m[1] === 'ok' ? {} : { reply_markup: { inline_keyboard: [[{ text: '✅ Всё-таки пришли', callback_data: 'don:ok:' + r.id }]] } }) }).catch(() => null);
}
const tick = (ctx, now) => { ensure(ctx); return Pay.tick(ctx, hooks(ctx), now); };
// можно ли принять платёж: счёт наш, ещё не оплачен, сумма та же
function validCheckout(ctx, q) {
  const r = byPayload(ctx, q.invoice_payload);
  return !!r && r.st === 'new' && r.m === 'stars' && q.currency === 'XTR' && q.total_amount === r.amt;
}
// true — платёж наш (даже если это повтор уведомления)
async function onPayment(ctx, m, send) {
  const sp = m.successful_payment, r = byPayload(ctx, sp.invoice_payload);
  if (!/^don:/.test(String(sp.invoice_payload || ''))) return false;
  if (sp.currency !== 'XTR') return true;
  const n = sp.total_amount, p = { charge: String(sp.telegram_payment_charge_id), m: 'stars', cur: 'XTR', amt: n, usd: n * Pay.rates(ctx).XTR, uid: m.from.id };
  const s = await settle(ctx, r && r.id, p); if (!s) return true;
  // звёзды, кроме того, идут в кошелёк и на стену спонсоров сайта (game_sponsors), под именем со страницы доната
  const rec = Sp.record(ctx, m.from, p.charge, n, ctx.now(), s.name || 'Аноним');
  await send(ctx, m.chat.id, Sp.thanks(m.from.language_code, n, e(rec.name))).catch(() => null);
  await announce(ctx, s, p);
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
const byHand = (r) => !r.charge || r.charge.startsWith('card:');   // подтвердил сам владелец, не платёжная система
function panelView(ctx) {
  const c = cfgOf(ctx), S = (from) => ctx.db.get("SELECT COALESCE(SUM(usd),0) AS usd, COALESCE(SUM(CASE WHEN cur='XTR' THEN amt END),0) AS stars, COUNT(*) AS n FROM don WHERE st='paid' AND paid>=?", from);
  const now = ctx.now(), t = (ctx.db.get('SELECT MAX(ts) AS t FROM don_ev') || {}).t;
  return { ok: true, cfg: c, goal: goalView(ctx, c), curs: Pay.HAND.filter((k) => Pay.rates(ctx)[k]), ways: Pay.methods(ctx, c).map((x) => x.id), obs: keys(ctx).obs, sum: { day: S(now - 86400e3), month: S(now - 30 * 86400e3), all: S(0) }, seen: ctx._donSeen && now - ctx._donSeen < 15e3, lastEv: t || 0,
    list: ctx.db.all("SELECT id, paid, amt, cur, name, msg, held, hidden, charge FROM don WHERE st='paid' ORDER BY paid DESC, rowid DESC LIMIT 60").map((r) => ({ id: r.id, ts: r.paid, amt: r.amt, cur: r.cur, name: r.name, msg: r.msg, held: r.held || '', hidden: !!r.hidden, hand: byHand(r) })) };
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
      for (const k of ['showMsg', 'filter', 'paused', 'paypal']) if (k in v) c[k] = !!v[k];
      if ('card' in v) { const u = String(v.card || '').trim(); if (u && !/^https:\/\/[^\s"'<>\\]{5,400}$/.test(u)) return { ok: false, err: 'link' }; c.card = u; }
      saveCfg(ctx, c); break;
    }
    case 'goal': {
      const v = b.v || {};
      c.goal = { on: !!v.on, title: tidy(v.title, 60), need: int(v.need, 1, 10000000, c.goal.need), cur: GOAL_CUR.includes(v.cur) ? v.cur : c.goal.cur, from: v.reset || !c.goal.from ? now : c.goal.from };
      saveCfg(ctx, c); break;
    }
    case 'test': event(ctx, null, now, { name: 'Yompix', msg: 'Проверка оповещения. Всё работает!', cur: 'XTR', amt: [50, 250, 1000][int(b.t, 1, 3, 1) - 1], t: int(b.t, 1, 3, 1) }); break;
    case 'skip': c.skip = maxSeq(); saveCfg(ctx, c); break;
    case 'again': if (!row) return { ok: false, err: 'gone' }; event(ctx, row.id, now); break;
    case 'show': if (!row) return { ok: false, err: 'gone' }; ctx.db.run('UPDATE don SET held=NULL, hidden=0 WHERE id=?', row.id); if (row.held) event(ctx, row.id, now); break;
    case 'hide': if (!row) return { ok: false, err: 'gone' }; ctx.db.run('UPDATE don SET hidden=1 WHERE id=?', row.id); break;
    // донат, пришедший мимо страницы (перевод на карту, наличные): владелец вписывает сам, на стриме выходит такое же оповещение
    case 'add': {
      const amt = Math.round(Number(b.amt) * 1e6) / 1e6, cur = String(b.cur), R = Pay.rates(ctx)[cur]; if (!(amt > 0) || amt > 1e7 || !Pay.HAND.includes(cur) || !R) return { ok: false, err: 'amount' };
      const id = rid(9);
      insert(ctx, { id, ts: now, paid: now, st: 'paid', m: 'hand', cur, amt, usd: amt * R, name: tidy(b.name, 24), msg: tidy(b.msg, 200) });
      event(ctx, id, now); break;
    }
    case 'del': if (!row || !byHand(row)) return { ok: false, err: 'gone' }; ctx.db.run('DELETE FROM don WHERE id=?', row.id); break;   // удалить можно только вписанное или подтверждённое вручную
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
    const c = cfgOf(ctx); Pay.refreshRates(ctx).catch(() => null);
    if (!ctx._donPub || Date.now() - ctx._donPub.at > 5000) ctx._donPub = { at: Date.now(), v: { ok: true, methods: Pay.methods(ctx, c), goal: goalView(ctx, c), ...lists(ctx) } };
    return out(ctx._donPub.v);
  }
  if (req.method === 'POST' && what === 'new') {
    if (slow(ctx, 'n:' + ip, 12, 60e3) || slow(ctx, 'n*', 300, 60e3)) return out({ ok: false, err: 'slow' }, 429);
    const b = await body(); if (!b || b.hp) return out({ ok: false, err: 'bad' }, 400);
    const r = await create(ctx, b, now);
    return out(r, r.ok ? 200 : r.err === 'telegram' ? 502 : 400);
  }
  if (req.method === 'POST' && what === 'sent') {
    if (slow(ctx, 't:' + ip, 6, 60e3)) return out({ ok: false, err: 'slow' }, 429);
    const b = await body(); return out(b && await sent(ctx, String(b.id)) ? { ok: true } : { ok: false, err: 'gone' });
  }
  // PayPal сообщает о платеже; подпись проверяем обратным запросом к PayPal
  if (req.method === 'POST' && what === 'ipn') {
    let raw = ''; try { raw = String(await readBody(req, 32768)); } catch { return out({ ok: false }, 400); }
    const code = slow(ctx, 'ipn', 300, 60e3) ? 500 : await Pay.ipn(ctx, raw, hooks(ctx)); res.writeHead(code, { 'content-type': 'text/plain' }); res.end(); return true;
  }
  if (req.method === 'GET' && what === 'st') {
    if (slow(ctx, 's:' + ip, 120, 60e3)) return out({ ok: false, err: 'slow' }, 429);
    const r = ctx.db.get('SELECT st, amt, cur FROM don WHERE id=?', String(url.searchParams.get('id') || ''));
    return r ? out({ ok: true, paid: r.st === 'paid', amt: r.amt, cur: r.cur }) : out({ ok: false, err: 'gone' }, 404);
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

module.exports = { handle, tick, onButton, validCheckout, onPayment, ownerLinks, ensure, reason, tidy, DEF, MIN, MAX };
