'use strict';
/* node test_pause.js — пауза VPN: бот объясняет, «хочу обратно», возврат звёзд, продажи и напоминания выключены, рассылка один раз. */
const assert = require('assert');
const Config = require('./lib/config.js');
const Store = require('./lib/store.js');
const Bot = require('./lib/bot.js');
const calls = [];
const tg = { call: async (m, p) => { calls.push({ m, p }); if (m === 'refundStarPayment' && p.telegram_payment_charge_id === 'bad') throw new Error('CHARGE_NOT_FOUND'); return { ok: true }; } };
const cfg = Config.load({ BOT_TOKEN: '1:x', BOT_USERNAME: 'T', PUBLIC_URL: 'https://vpn.example.com', ADMIN_IDS: '1', ADMIN_KEY: 'k', VPN_PAUSED: '1', PAUSE_NEED: '2' });
const store = Store.open(':memory:');
const bot = Bot.create({ cfg, store, tg, log: { log() {}, error() {} } });
const DAY = Store.DAY, now = Date.now();
const msg = (from, text) => ({ update_id: 1, message: { message_id: 1, from, chat: { id: from.id }, text } });
const cb = (from, data) => ({ update_id: 1, callback_query: { id: 'q', from, data, message: { message_id: 5, chat: { id: from.id } } } });
const sent = (id) => calls.filter((c) => (c.m === 'sendMessage' || c.m === 'editMessageText') && c.p.chat_id === id);
const alice = { id: 100, first_name: 'Alice', language_code: 'ru' }, bob = { id: 200, first_name: 'Bob', language_code: 'en' }, carl = { id: 300, first_name: 'C', language_code: 'de' };
(async () => {
  await bot.handle(msg(alice, '/start'));
  let m = sent(100).pop(); assert(/на паузе/.test(m.p.text) && /2 человек по 99 ⭐/.test(m.p.text), m.p.text);
  assert(JSON.stringify(m.p.reply_markup).includes('p:want'));
  await bot.handle(msg(alice, '/buy')); assert(/на паузе/.test(sent(100).pop().p.text), 'buy is paused');
  // хочу обратно — один голос на человека
  await bot.handle(cb(alice, 'p:want')); await bot.handle(cb(alice, 'p:want'));
  assert.strictEqual(bot.pause.wantCount(), 1); assert(/Уже 1 из 2/.test(sent(100).pop().p.text));
  // оплата звёздами с остатком дней → возврат; старая (кончилась до паузы) — нет
  await bot.handle(msg(bob, '/start'));
  store.kvSet('pause:since', now);
  store.recordPayment('ch1', 200, 'm1', 199, 30, now - 5 * DAY, 'stars', 0);
  store.recordPayment('old', 200, 'm1', 199, 30, now - 90 * DAY, 'stars', 0);
  assert.deepStrictEqual(bot.pause.refundable(200).map((p) => p.charge), ['ch1']);
  await bot.handle(cb(bob, 'p:refund'));
  const r = calls.filter((c) => c.m === 'refundStarPayment'); assert.strictEqual(r.length, 1); assert.strictEqual(r[0].p.telegram_payment_charge_id, 'ch1');
  assert(/199 ⭐ refunded/.test(sent(200).pop().p.text)); assert.strictEqual(bot.pause.refundable(200).length, 0);
  await bot.handle(cb(bob, 'p:want')); assert(calls.some((c) => c.m === 'sendMessage' && c.p.chat_id === 1 && /набралось 2/.test(c.p.text)), 'owner told when goal reached');
  // крипта — владельцу вручную
  await bot.handle(msg(carl, '/start')); store.recordPayment('cr1', 300, 'm1', 0, 30, now - DAY, 'crypto', 2.99);
  await bot.handle(cb(carl, 'p:refund')); assert(/crypto or card/.test(sent(300).pop().p.text)); assert(calls.some((c) => c.p.chat_id === 1 && /вручную/.test(c.p.text)));
  // продажа не проходит
  await bot.handle({ update_id: 2, pre_checkout_query: { id: 'pc', from: alice, currency: 'XTR', total_amount: 199, invoice_payload: 'm1:100:mid' } });
  const pc = calls.filter((c) => c.m === 'answerPreCheckoutQuery').pop(); assert.strictEqual(pc.p.ok, false);
  // напоминания молчат
  const before = calls.length; store.startTrial(100, 1, now - DAY / 2); await bot.remind(now); await bot.quotaWarn(now); assert.strictEqual(calls.length, before);
  // рассылка — всем и только один раз
  const sleep = async () => {};
  calls.length = 0; assert.strictEqual(await bot.pause.broadcast(sleep), 3); assert.strictEqual(await bot.pause.broadcast(sleep), 0);
  // админ видит счётчик
  await bot.handle(msg({ id: 1, first_name: 'O', language_code: 'ru' }, '/stats')); assert(/Хотят вернуть: 2 из 2/.test(sent(1).pop().p.text));
  console.log('pause: 9 checks passed');
})().catch((e) => { console.error(e); process.exit(1); });
