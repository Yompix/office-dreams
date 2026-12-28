const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const c = await b.newContext({ viewport: { width: 900, height: 506 }, locale: 'ru-RU' }), p = await c.newPage(), t0 = Date.now(), L = [], R = [], w = ms => p.waitForTimeout(ms), sec = () => ((Date.now() - t0) / 1000).toFixed(0);
  if (process.argv[2] === 'save') await p.addInitScript(() => Object.defineProperty(navigator, 'connection', { value: { saveData: true } }));
  p.on('console', m => /ReadPixels/.test(m.text()) || m.type() === 'error' && L.push(sec() + ' ' + m.text().slice(0, 160))); p.on('pageerror', e => L.push('PAGEERR ' + e.message.slice(0, 300)));
  p.on('request', q => /\/v-/.test(q.url()) && R.push(sec() + ' ' + q.url().split('/').pop().slice(0, 4)));
  await p.goto('http://localhost:8793/index.html'); await p.waitForSelector('#go:not([hidden])', { timeout: 60000 }); console.log('скачано', sec(), await p.textContent('#go'));
  await p.click('#go'); await p.waitForSelector('#ld', { state: 'detached', timeout: 60000 }); await w(2500); await p.keyboard.press('Enter'); await w(2500); await p.keyboard.press('ArrowDown'); await p.keyboard.press('Enter'); await w(1500);
  for (let i = 0; i < 80 && !(await p.evaluate(() => !!document.pointerLockElement)); i++) { await p.keyboard.press('Space'); await w(250); if (i % 6 === 5) await p.keyboard.press('Digit1'); }
  console.log('перрон', sec()); await p.screenshot({ path: 'v1.png' });
  for (let i = 0; i < 40; i++) { const n = await p.evaluate(() => window.NLPV || 0); if (n >= (+process.argv[3] || 7) || process.argv[2] === 'save' && i > 5) break; await w(3000); }
  console.log('голосов загружено', await p.evaluate(() => window.NLPV || 0), sec(), 'запросы', R.join(', '));
  const K = async (k, ms) => { await p.keyboard.down(k); await w(ms); await p.keyboard.up(k); await w(300); };
  await K('KeyW', 700); for (let i = 0; i < 24; i++) { await p.mouse.move(450 + (i % 2 ? 40 : -40), 250 + (i % 2 ? 12 : -12)); await w(120); } await w(800); let q = 0;
  for (let i = 0; i < 26 && sec() < 170; i++) { await p.keyboard.press('KeyE'); await w(700); await p.keyboard.press('Digit' + (1 + i % 3)); await w(900); await p.keyboard.press('Space'); await w(400); if (i % 6 === 5) await K('KeyW', 250); if (i % 4 === 3) await p.screenshot({ path: `v${2 + q++}.png` }); }
  console.log('сказано голосом', await p.evaluate(() => window.NLPS || 0)); console.log(L.slice(0, 12).join('\n')); await b.close();
})().catch(e => { console.log('УПАЛО', e.message.slice(0, 400)); process.exit(1); });
