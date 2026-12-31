'use strict';
/* 31 дек: способы оплаты донатов (server/donate.js): PayPal (карты и валюты), банка Monobank, криптовалюта. Звёзды — в donate.js.
   Деньги идут прямо владельцу: в его PayPal, банку, кошельки. Сервер ничего не хранит и не переводит, только узнаёт о приходе:
   - PayPal сам присылает уведомление (IPN) на /api/don/ipn, мы переспрашиваем у PayPal, правда ли это;
   - крипта: читаем открытый блокчейн, перевод узнаём по точной сумме (у каждого доната свой «хвостик»), метке Solana Pay или комментарию TON;
   - Monobank: выписка банки по личному токену (только чтение), раз в минуту; без MONO_TOKEN и MONO_JAR способ не показывается.
   Адреса публичные, те же, что в studio/data.js. */
const crypto = require('crypto');
const Sol = require('./sol.js');

const E = (k, d = '') => String(process.env[k] || d).trim();
const PP = () => { const v = E('DON_PAYPAL', 'yompixgames01@gmail.com').toLowerCase(); return v === 'off' ? '' : v; };
const monoJar = () => (E('MONO_TOKEN') ? E('MONO_JAR').replace(/^.*\/jar\//, '').replace(/[/?#].*$/, '') : '');
const FIAT = ['USD', 'EUR', 'GBP', 'PLN', 'CZK', 'CHF', 'CAD', 'AUD', 'SEK', 'NOK', 'DKK', 'HUF', 'ILS', 'JPY', 'MXN', 'NZD', 'SGD', 'HKD'];   // что принимает PayPal
const WHOLE = ['HUF', 'JPY'];
const HAND = ['UAH', 'USD', 'EUR', 'PLN', 'KZT', 'RUB', 'GBP', 'CZK', 'SOL', 'TON', 'USDT'];
const USDT_TRC = 'TR7NHqjeKQxGTCi8q8ZY4pL8otSzgjLj6t', USDT_TON = 'EQCxE6mUtQJKFnGfaROTKOt1lZbDiiX1kCixRv7Nw2Id_sDs';
// step — до чего округляем сумму, tail — цена одного «хвостика», n — сколько их
const COINS = {
  usdt_trc20: { sym: 'USDT', net: 'TRON (TRC20)', dec: 6, step: 1e4, tail: 100, n: 99, env: 'DON_USDT_TRC20', to: 'TL3n9GXYecjaM92ywPDkUiagv6CBMfGvuH' },
  usdt_ton: { sym: 'USDT', net: 'TON', dec: 6, step: 1e4, tail: 100, n: 99, env: 'DON_TON', to: 'UQA4LBt3vfMHr4biOI0sB1umdf2T6o2KKss2HI2yyiSeEA9x' },
  ton: { sym: 'TON', net: 'TON', dec: 9, step: 1e7, tail: 1e5, n: 99, env: 'DON_TON', to: 'UQA4LBt3vfMHr4biOI0sB1umdf2T6o2KKss2HI2yyiSeEA9x' },
  sol: { sym: 'SOL', net: 'Solana', dec: 9, step: 1e6, tail: 1e3, n: 999, env: 'DON_SOL', to: '8oqrJrimPonh7F83C6pU3gxQjhV9qo5sVScbrLsWZVw1' },
};
const addr = (k) => E(COINS[k].env, COINS[k].to);
const HOUR = 3600e3, TTL = 48 * HOUR;

const net = async (ctx, url, o) => { const r = await (ctx.donFetch || fetch)(url, Object.assign({ signal: AbortSignal.timeout(20000) }, o)); if (!r.ok) throw new Error('HTTP ' + r.status); return r; };
const J = async (ctx, url, o) => (await net(ctx, url, o)).json();

/* ---------- курсы: сколько долларов в одной единице ---------- */
const kvGet = (ctx, k) => { const r = ctx.db.get('SELECT v FROM kv WHERE k=?', k); return r ? r.v : null; };
function rates(ctx) {
  if (!ctx._donRates) { let r = {}; try { r = JSON.parse(kvGet(ctx, 'don_rates') || '{}'); } catch { /* пусто */ } ctx._donRates = { at: 0, r }; }
  return Object.assign({ XTR: ctx.cfg.starUsd || 0.013, USD: 1, USDT: 1 }, ctx._donRates.r);
}
async function refreshRates(ctx, now = Date.now()) {
  rates(ctx); const S = ctx._donRates; if (now - S.at < 15 * 60e3 || S.busy) return; S.busy = true;
  const r = {};
  try {
    const a = await J(ctx, 'https://bank.gov.ua/NBUStatService/v1/statdirectory/exchange?json'), by = Object.fromEntries(a.map((x) => [x.cc, Number(x.rate)]));
    if (by.USD > 0) { r.UAH = 1 / by.USD; for (const c of new Set([...FIAT, ...HAND])) if (by[c] > 0 && c !== 'USD') r[c] = by[c] / by.USD; }
  } catch { /* остаются прежние */ }
  try { const p = await J(ctx, 'https://api.coingecko.com/api/v3/simple/price?ids=solana,the-open-network&vs_currencies=usd'); if (p.solana && p.solana.usd > 0) r.SOL = p.solana.usd; if (p['the-open-network'] && p['the-open-network'].usd > 0) r.TON = p['the-open-network'].usd; } catch { /* прежние */ }
  S.at = Object.keys(r).length ? now : now - 13 * 60e3; S.busy = false;   // не вышло — ещё раз через 2 минуты
  if (Object.keys(r).length) { S.r = Object.assign({}, S.r, r); ctx.db.run('INSERT INTO kv(k,v) VALUES(?,?) ON CONFLICT(k) DO UPDATE SET v=excluded.v', 'don_rates', JSON.stringify(S.r)); }
}

/* ---------- что показать на странице ---------- */
function methods(ctx, c) {
  const R = rates(ctx), out = [{ id: 'stars', min: c.min, max: 10000 }];
  if (c.card) out.push({ id: 'card', curs: [{ c: 'UAH', r: R.UAH || 0.023 }], minUsd: 0.2, maxUsd: 600 });   // ссылка на сбор в любом банке; приход подтверждает владелец
  if (monoJar()) out.push({ id: 'mono', curs: [{ c: 'UAH', r: R.UAH || 0.023 }], minUsd: 0.2, maxUsd: 600 });
  if (c.paypal && PP() && ctx.cfg.publicUrl) out.push({ id: 'paypal', curs: FIAT.filter((k) => R[k]).map((k) => ({ c: k, r: R[k], whole: WHOLE.includes(k) })), minUsd: 1, maxUsd: 2000 });
  const coins = Object.entries(COINS).filter(([, v]) => R[v.sym]).map(([id, v]) => ({ id, sym: v.sym, net: v.net, r: R[v.sym] }));
  if (coins.length) out.push({ id: 'crypto', coins, minUsd: 1, maxUsd: 10000 });
  return out;
}
const units = (u, dec) => { const s = String(u).padStart(dec + 1, '0'); return (s.slice(0, -dec) + '.' + s.slice(-dec)).replace(/\.?0+$/, ''); };

/* счёт: { url } или { coin, … } плюс что записать в строку доната */
function start(ctx, m, b, id, now, page, c) {
  const R = rates(ctx), amt = Number(b.amt), M = methods(ctx, c).find((x) => x.id === m);
  if (!M || m === 'stars') return { err: 'method' };
  if (!Number.isFinite(amt) || amt <= 0) return { err: 'amount' };
  if (m === 'crypto') {
    const k = String(b.coin), C = Object.prototype.hasOwnProperty.call(COINS, k) && COINS[k]; if (!C || !R[C.sym]) return { err: 'method' };
    if (amt < M.minUsd || amt > M.maxUsd) return { err: 'amount' };
    const base = Math.max(1, Math.round(amt / R[C.sym] * 10 ** C.dec / C.step)) * C.step;
    const taken = new Set(ctx.db.all("SELECT want FROM don WHERE st='new' AND m=? AND ts>?", k, now - TTL).map((r) => r.want));
    if (k === 'sol') for (const r of ctx.db.all("SELECT lamports FROM sol_orders WHERE status='pending'")) taken.add(String(r.lamports));
    // «хвостики» этой суммы заняты — берём следующую сумму
    let want = null; for (let i = 0; i < 400 && !want; i++) { const w = String(base + Math.floor(i / 40) * C.step + crypto.randomInt(1, C.n + 1) * C.tail); if (!taken.has(w)) want = w; }
    if (!want) return { err: 'slow' };
    const to = addr(k), show = units(want, C.dec), ref = k === 'sol' ? Sol.randomKey() : 'YD' + crypto.randomBytes(4).toString('hex').toUpperCase();
    const link = k === 'sol' ? `solana:${to}?amount=${show}&reference=${ref}&label=${encodeURIComponent('Yompix Games')}` : k === 'ton' ? `ton://transfer/${to}?amount=${want}&text=${ref}` : k === 'usdt_ton' ? `ton://transfer/${to}?jetton=${USDT_TON}&amount=${want}&text=${ref}` : '';
    return { row: { m: k, cur: C.sym, amt: Number(show), usd: Number(show) * R[C.sym], want, ref }, out: { coin: k, sym: C.sym, net: C.net, to, amount: show, link } };
  }
  const cur = String(b.cur), Q = M.curs.find((x) => x.c === cur); if (!Q) return { err: 'method' };
  const v = Q.whole ? Math.round(amt) : Math.round(amt * 100) / 100; if (v * Q.r < M.minUsd * 0.98 || v * Q.r > M.maxUsd) return { err: 'amount' };
  const row = { m, cur, amt: v, usd: v * Q.r, want: null, ref: 'YD' + crypto.randomBytes(4).toString('hex').toUpperCase() };
  if (m === 'card') return { row, out: { url: c.card, code: row.ref } };
  if (m === 'mono') return { row, out: { url: `https://send.monobank.ua/jar/${encodeURIComponent(monoJar())}?a=${v}&t=${encodeURIComponent('Yompix ' + row.ref)}` } };
  const q = new URLSearchParams({ cmd: '_xclick', business: PP(), item_name: 'Yompix Games — support', amount: v.toFixed(Q.whole ? 0 : 2), currency_code: cur, custom: 'don:' + id, no_shipping: '1', no_note: '1', charset: 'utf-8', notify_url: ctx.cfg.publicUrl.replace(/\/$/, '') + '/api/don/ipn', return: page + '?back=1', cancel_return: page + '?back=0' });
  return { row, out: { url: 'https://www.paypal.com/cgi-bin/webscr?' + q } };
}

/* ---------- PayPal IPN. Возвращает: 200 — разобрались, 500 — пусть PayPal пришлёт ещё раз ---------- */
async function ipn(ctx, raw, on) {
  const p = new URLSearchParams(raw), id = (/^don:([\w-]{12})$/.exec(p.get('custom') || '') || [])[1];
  if (!id) return 200;   // платёж на тот же PayPal, но не со страницы доната
  let ans; try { ans = (await (await net(ctx, 'https://ipnpb.paypal.com/cgi-bin/webscr', { method: 'POST', headers: { 'content-type': 'application/x-www-form-urlencoded', 'user-agent': 'Donate-IPN-Verification' }, body: 'cmd=_notify-validate&' + raw })).text()).trim(); } catch { return 500; }
  if (ans !== 'VERIFIED') return 200;
  const mail = PP(); if (![p.get('receiver_email'), p.get('business')].some((x) => String(x || '').toLowerCase() === mail)) return 200;
  const st = p.get('payment_status'), cur = p.get('mc_currency'), gross = Number(p.get('mc_gross')), txn = p.get('txn_id');
  if (st === 'Refunded' || st === 'Reversed') { await on.refund('pp:' + p.get('parent_txn_id')); return 200; }
  if (!txn || !(gross > 0)) return 200;
  if (st === 'Pending') { await on.pending(id, gross, cur, p.get('pending_reason') || ''); return 200; }
  if (st === 'Completed') await on.paid(id, { charge: 'pp:' + txn, m: 'paypal', cur, amt: gross, usd: gross * (rates(ctx)[cur] || 0) });
  return 200;
}

/* ---------- приход в блокчейнах и в банке: [{ tx, units, at, ref }] ---------- */
const READ = {
  async usdt_trc20(ctx, since) {
    const j = await J(ctx, `https://api.trongrid.io/v1/accounts/${addr('usdt_trc20')}/transactions/trc20?limit=50&only_to=true&only_confirmed=true&contract_address=${USDT_TRC}&min_timestamp=${since}`);
    return (j.data || []).filter((t) => t.type === 'Transfer' && t.to === addr('usdt_trc20') && t.token_info && t.token_info.address === USDT_TRC).map((t) => ({ tx: t.transaction_id, units: t.value, at: t.block_timestamp }));
  },
  async ton(ctx, since) {
    const j = await J(ctx, `https://toncenter.com/api/v3/transactions?account=${addr('ton')}&limit=50&sort=desc&start_utime=${Math.floor(since / 1000)}`);
    return (j.transactions || []).filter((t) => t.in_msg && t.in_msg.source && !t.in_msg.bounced && !(t.in_msg.bounce && t.description && t.description.aborted)).map((t) => ({ tx: t.hash, units: String(t.in_msg.value || '0'), at: t.now * 1000, ref: String((((t.in_msg.message_content || {}).decoded || {}).comment) || '') }));
  },
  async usdt_ton(ctx, since) {
    const j = await J(ctx, `https://toncenter.com/api/v3/jetton/transfers?owner_address=${addr('usdt_ton')}&direction=in&jetton_master=${USDT_TON}&limit=50&sort=desc&start_utime=${Math.floor(since / 1000)}`);
    return (j.jetton_transfers || []).filter((t) => !t.transaction_aborted).map((t) => ({ tx: t.transaction_hash, units: String(t.amount), at: t.transaction_now * 1000, ref: String((t.decoded_forward_payload || {}).comment || '') }));
  },
  async sol(ctx, since) {
    const me = addr('sol'), C = ctx._donSol || (ctx._donSol = new Map());
    for (const s of await Sol.rpc(ctx, 'getSignaturesForAddress', [me, { limit: 40, commitment: 'confirmed' }]) || []) {
      if (s.err || C.has(s.signature) || (s.blockTime && s.blockTime * 1000 < since)) continue;
      const t = await Sol.rpc(ctx, 'getTransaction', [s.signature, { encoding: 'json', commitment: 'confirmed', maxSupportedTransactionVersion: 0 }]); if (!t || !t.meta) continue;
      const keys = t.transaction.message.accountKeys.map((k) => (typeof k === 'string' ? k : k.pubkey)).concat((t.meta.loadedAddresses || {}).writable || [], (t.meta.loadedAddresses || {}).readonly || []), i = keys.indexOf(me);
      C.set(s.signature, { tx: s.signature, units: String(i >= 0 && !t.meta.err ? Math.max(0, t.meta.postBalances[i] - t.meta.preBalances[i]) : 0), at: (t.blockTime || 0) * 1000, ref: keys.join(' ') });
    }
    if (C.size > 500) for (const k of [...C.keys()].slice(0, 250)) C.delete(k);
    return [...C.values()].filter((x) => x.at >= since && !ctx.db.get('SELECT 1 AS y FROM sol_orders WHERE tx=?', x.tx));
  },
  async mono(ctx, since) {
    const h = { headers: { 'x-token': E('MONO_TOKEN') } };
    if (!ctx._donJar) { const c = await J(ctx, 'https://api.monobank.ua/personal/client-info', h), j = (c.jars || []).find((x) => String(x.sendId || '').replace(/^jar\//, '') === monoJar()); if (!j) throw new Error('mono: банка не найдена'); ctx._donJar = j.id; }
    const a = await J(ctx, `https://api.monobank.ua/personal/statement/${encodeURIComponent(ctx._donJar)}/${Math.floor(since / 1000)}`, h);
    return a.filter((t) => t.amount > 0 && t.currencyCode === 980).map((t) => ({ tx: t.id, units: String(t.amount), at: t.time * 1000, ref: String(t.comment || '') + ' ' + String(t.description || '') }));
  },
};
/* кому из ждущих принадлежит перевод: метка → точная сумма → единственный похожий (биржа могла удержать копейки) */
function whose(x, wait) {
  const by = wait.find((r) => x.ref && r.ref && x.ref.includes(r.ref)); if (by) return by;
  const n = Number(x.units), w = (r) => (r.want ? Number(r.want) : Math.round(r.amt * 100)), ok = wait.filter((r) => x.at >= r.ts - 120e3);
  const same = ok.filter((r) => w(r) === n); if (same.length) return r0(same);
  const near = ok.filter((r) => x.at - r.ts < 3 * HOUR && Math.abs(w(r) - n) <= w(r) * 0.03); return near.length === 1 ? near[0] : null;
}
const r0 = (a) => (a.length === 1 ? a[0] : a.sort((p, q) => p.ts - q.ts)[0]);

/* раз в 15 с: читаем только те сети, где кого-то ждём; старые ожидания — реже */
async function tick(ctx, on, now = ctx.now()) {
  if (ctx._donTick) return 0; ctx._donTick = true; let n = 0;
  try {
    refreshRates(ctx).catch(() => null);
    const P = ctx._donPoll || (ctx._donPoll = {});
    for (const m of Object.keys(READ)) {
      if (m === 'mono' && !monoJar()) continue;
      const wait = ctx.db.all("SELECT * FROM don WHERE st='new' AND m=? AND ts>?", m, now - TTL); if (!wait.length) continue;
      const age = now - Math.max(...wait.map((r) => r.ts)), every = Math.max(m === 'mono' ? 65e3 : 14e3, age < HOUR ? 0 : age < 6 * HOUR ? 60e3 : 600e3);
      if (P[m] && now - P[m] < every) continue; P[m] = now;
      let list; try { list = await READ[m](ctx, Math.min(...wait.map((r) => r.ts)) - 120e3); } catch (e) { if (ctx.log) ctx.log('donate', m, e.message); continue; }
      for (const x of list.sort((a, b) => a.at - b.at)) {
        const charge = m + ':' + x.tx; if (!(Number(x.units) > 0) || ctx.db.get('SELECT 1 AS y FROM don WHERE charge=?', charge)) continue;
        const r = whose(x, wait.filter((q) => !q.done)); if (!r) continue; r.done = true;
        const C = COINS[m], cur = C ? C.sym : 'UAH', amt = C ? Number(units(x.units, C.dec)) : Number(x.units) / 100;
        await on.paid(r.id, { charge, m, cur, amt, usd: amt * (rates(ctx)[cur] || 0) }); n++;
      }
    }
  } finally { ctx._donTick = false; }
  return n;
}

module.exports = { methods, start, ipn, tick, rates, refreshRates, whose, units, COINS, FIAT, HAND, PP };
