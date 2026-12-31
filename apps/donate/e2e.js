'use strict';
/* Весь путь в браузере: страница → счёт → оплата → «спасибо» → оповещение в окне OBS → панель. Telegram поддельный, денег нет.
   node apps/donate/e2e.js <клон yompix.github.io> <папка для снимков> */
const http = require('http'), fs = require('fs'), path = require('path'), assert = require('assert');
const { makeEnv, httpJson } = require('../../test/lib.js');
const { chromium } = require('playwright');
const [SITE, OUT] = process.argv.slice(2); fs.mkdirSync(OUT, { recursive: true });
const MIME = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.woff2': 'font/woff2', '.png': 'image/png' };
(async () => {
  const env = await makeEnv({ ADMIN_TG_IDS: '777' }), { ctx, base, cfg } = env, w = (ms) => new Promise((r) => setTimeout(r, ms));
  env.clock.t = Date.now(); const clk = setInterval(() => { env.clock.t = Date.now(); if (ctx._donRL) ctx._donRL.clear(); }, 200);
  const st = http.createServer((q, s) => { let p = decodeURIComponent(q.url.split('?')[0]); if (p.endsWith('/')) p += 'index.html'; const f = p.startsWith('/studio/donate/') ? path.join(__dirname, 'web', p.slice(15)) : path.join(SITE, p); fs.readFile(f, (e, b) => { s.writeHead(e ? 404 : 200, { 'content-type': MIME[path.extname(f)] || 'application/octet-stream' }); s.end(b); }); });
  await new Promise((r) => st.listen(0, '127.0.0.1', r)); const U = 'http://127.0.0.1:' + st.address().port + '/studio/donate/', Q = 'api=' + encodeURIComponent(base);
  let up = 1; const wh = (u) => httpJson(base, 'POST', '/tg/' + cfg.webhookSecret, { update_id: up++, ...u }, { 'x-telegram-bot-api-secret-token': cfg.webhookSecret });
  const pay = async () => { const i = env.mock.calls.filter((c) => c.method === 'createInvoiceLink').pop().body; await wh({ message: { message_id: up, from: { id: 42, first_name: 'Скрытое', language_code: 'ru' }, chat: { id: 42, type: 'private' }, successful_payment: { currency: 'XTR', total_amount: i.prices[0].amount, invoice_payload: i.payload, telegram_payment_charge_id: 'c' + up } } }); };
  require('../../server/donate.js').ensure(ctx); const L = require('../../server/donate.js').ownerLinks(ctx), P = /panel\.html#k=([\w-]+)/.exec(L)[1], O = /overlay\.html#k=([\w-]+)/.exec(L)[1];
  const br = await chromium.launch({ args: ['--autoplay-policy=no-user-gesture-required'] }), errs = []; const mk = async (o) => { const c = await br.newContext(o), p = await c.newPage(); p.on('pageerror', (e) => errs.push(e.message)); p.on('console', (m) => { if (m.type() === 'error' && !/ERR_|Failed to load|scheme/.test(m.text())) errs.push(m.text()); }); return p; };
  const wide = async (p, n) => { const d = await p.evaluate(() => { const W = document.documentElement.clientWidth; return [...document.querySelectorAll('body *')].filter((e) => e.offsetParent && !e.closest('.hp') && e.className !== 'hp' && e.getBoundingClientRect().right > W + 1).map((e) => e.tagName + '.' + e.className + e.id).slice(0, 4).concat([...document.querySelectorAll('button,.btn,h1,h2,select')].filter((e) => e.offsetParent && e.scrollWidth > e.clientWidth + 2).map((e) => 'text: ' + e.textContent.slice(0, 30))); }); assert.deepEqual(d, [], n); };

  // окно OBS открыто на стриме
  const ov = await mk({ viewport: { width: 1920, height: 1080 } }); await ov.goto(U + 'overlay.html?' + Q + '#k=' + O); await w(1500);
  // телефон: полный путь
  const ph = await mk({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, isMobile: true, hasTouch: true, locale: 'ru-RU', userAgent: 'Mozilla/5.0 (Linux; Android 14) Mobile' });
  await ph.goto(U + '?' + Q); await w(900); await ph.screenshot({ path: OUT + '/p1.png', fullPage: true }); await wide(ph, 'phone form');
  await ph.click('[data-a="250"]'); await ph.fill('#name', 'Мирослава'); await ph.fill('#msg', 'Спасибо за No Living Passengers! Доехала до моря с третьего раза.');
  // обрыв связи при отправке
  await ph.context().setOffline(true); await ph.click('#go'); await ph.waitForSelector('#err:not([hidden])'); assert.match(await ph.textContent('#err'), /Нет связи/); await ph.context().setOffline(false);
  await ph.click('#go'); await ph.waitForSelector('#pay:not([hidden])'); await w(1900); await ph.screenshot({ path: OUT + '/p2.png' }); await wide(ph, 'phone pay'); assert.equal(await ph.isVisible('#alt'), true);
  // во время оплаты страницу перезагрузили — ждёт тот же счёт
  await ph.reload(); await ph.waitForSelector('#pay:not([hidden])'); await pay(); await ph.waitForFunction(() => /Спасибо/.test(document.getElementById('pt').textContent), null, { timeout: 9000 }); await w(1200); await ph.screenshot({ path: OUT + '/p3.png' });
  console.log('✓ телефон: обрыв, перезагрузка, оплата, «спасибо»');
  for (const [i, ms] of [[1, 300], [2, 900], [3, 2600]]) { if (i === 1) await ov.waitForSelector('#alert.on', { timeout: 6000 }); await w(ms); await ov.evaluate(() => { document.body.style.background = '#3b5566'; }); await ov.screenshot({ path: OUT + `/o${i}.png` }); }
  assert.match(await ov.textContent('#txt'), /Мирослава.*250.*Доехала/s);
  await ov.waitForSelector('#alert:not(.on)', { state: 'attached', timeout: 20000 }); await w(3000); assert.ok(!(await ov.evaluate(() => document.getElementById('alert').classList.contains('on'))), 'не повторяется');
  // OBS перезапустили: старое не повторяется, а донат во время обрыва связи — показывается
  await ov.reload(); await w(3000); assert.ok(!(await ov.evaluate(() => document.getElementById('alert').classList.contains('on')))); await ov.context().setOffline(true);
  const pa = await mk({ viewport: { width: 1280, height: 900 }, locale: 'ru-RU' }); await pa.goto(U + 'panel.html?' + Q + '#k=' + P); await pa.waitForSelector('#all:not([hidden])');
  await pa.click('[data-test="1000"]'); await w(2500); await ov.context().setOffline(false); await ov.waitForSelector('#alert.on', { timeout: 15000 }); await w(2500); await ov.evaluate(() => { document.body.style.background = '#3b5566'; }); await ov.screenshot({ path: OUT + '/o4.png' });
  await pa.click('#skip'); await ov.waitForFunction(() => !document.getElementById('alert').classList.contains('on'), null, { timeout: 5000 }); console.log('✓ окно OBS: показ, без повторов, после обрыва, «убрать с экрана»');
  await pa.check('#g_on'); await pa.fill('#g_t', 'Новый микрофон для озвучки'); await pa.fill('#g_n', '1500'); await pa.click('#fg [type=submit]'); await w(700);
  await pa.fill('#a_n', 'Олег'); await pa.fill('#a_l', '200 ₴'); await pa.fill('#a_m', 'С карты, удачи!'); await pa.fill('#a_s', '100'); await pa.click('#fa [type=submit]'); await w(1200); await pa.screenshot({ path: OUT + '/a1.png', fullPage: true }); await wide(pa, 'panel'); assert.match(await pa.textContent('#g_h'), /100 из/);
  const pm = await mk({ viewport: { width: 390, height: 844 }, isMobile: true }); await pm.goto(U + 'panel.html?' + Q + '#k=' + P); await pm.waitForSelector('#all:not([hidden])'); await pm.screenshot({ path: OUT + '/a2.png', fullPage: true }); await wide(pm, 'panel phone');
  const bad = await mk({}); await bad.goto(U + 'panel.html?' + Q + '#k=nope'); await bad.waitForFunction(() => /устарела/.test(document.getElementById('stop').textContent));
  for (const k of ['goal', 'last', 'top']) { const g = await mk({ viewport: { width: 700, height: 420 } }); await g.goto(U + 'overlay.html?' + Q + '#k=' + O + '&w=' + k); await w(900); await g.evaluate(() => { document.body.style.background = '#3b5566'; }); await g.screenshot({ path: OUT + `/w_${k}.png` }); }
  console.log('✓ панель, цель, списки, чужой ключ');
  // компьютер: QR
  const pc = await mk({ viewport: { width: 1280, height: 860 }, locale: 'ru-RU' }); await pc.goto(U + '?a=500&' + Q); await w(700); await pc.screenshot({ path: OUT + '/d1.png' }); await pc.click('#go'); await pc.waitForSelector('#qr svg'); await w(300); await pc.screenshot({ path: OUT + '/d2.png' });
  // внутри Telegram: окно оплаты поверх страницы, tg:// не нужен
  const tgp = await mk({ viewport: { width: 390, height: 844 }, isMobile: true, locale: 'ru-RU', userAgent: 'Mozilla/5.0 (Linux; Android 14) Mobile' });
  await tgp.route('https://telegram.org/**', (r) => r.fulfill({ contentType: 'text/javascript', body: "window.Telegram={WebApp:{isVersionAtLeast:()=>true,ready(){},expand(){},openInvoice(u,cb){window.__inv=u;window.__cb=cb;}}};" }));
  await tgp.goto(U + '?' + Q + '#tgWebAppData=x&tgWebAppVersion=8.0'); await w(500); await tgp.click('#go'); await tgp.waitForFunction(() => window.__inv); assert.match(await tgp.evaluate(() => window.__inv), /^https:\/\/t\.me\//); await pay(); await tgp.evaluate(() => window.__cb('paid')); await tgp.waitForFunction(() => /Спасибо/.test(document.getElementById('pt').textContent), null, { timeout: 4000 });
  console.log('✓ внутри Telegram: openInvoice и «спасибо»');
  // все языки на узком экране
  for (const l of ['ru', 'uk', 'en', 'es', 'pt', 'de', 'fr', 'pl', 'tr', 'it', 'zh', 'ja', 'ko']) { const x = await mk({ viewport: { width: 360, height: 740 }, isMobile: true }); await x.goto(U + '?lang=' + l + '&' + Q); await w(350); await wide(x, l); if (['de', 'ja'].includes(l)) await x.screenshot({ path: OUT + `/l_${l}.png`, fullPage: true }); await x.click('#go'); await x.waitForSelector('#pay:not([hidden])'); await w(150); await wide(x, l + ' pay'); await x.context().close(); }
  console.log('✓ 13 языков, 360 px'); assert.deepEqual(errs, []);
  await br.close(); clearInterval(clk); st.close(); await env.close(); console.log('всё прошло');
})().catch((e) => { console.error('✗', e); process.exit(1); });
