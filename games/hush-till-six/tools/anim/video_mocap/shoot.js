const { chromium } = require('playwright'); const fs = require('fs');
(async () => {
  const [mode, frames, out, W, H, step] = [process.argv[2], process.argv[3], process.argv[4], +process.argv[5] || 624, +process.argv[6] || 1112, +process.argv[7] || 1];
  const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  const p = await b.newPage({ viewport: { width: W, height: H } });
  p.on('console', m => { if (m.type() === 'error') console.log('console', m.text()); });
  await p.goto(`http://127.0.0.1:8790/index.html?mode=${mode}&w=${W}&h=${H}`);
  await p.waitForFunction(() => window.ready || window.err, null, { timeout: 120000 });
  const err = await p.evaluate(() => window.err); if (err) { console.log(err); process.exit(1); }
  fs.mkdirSync(out, { recursive: true });
  const list = frames.includes(',') ? frames.split(',').map(Number) : [...Array(+frames).keys()].filter(i => i % step === 0);
  for (const i of list) { await p.evaluate(i => window.render(i), i); await p.locator('canvas').screenshot({ path: `${out}/${String(i).padStart(5, '0')}.png` }); }
  await b.close();
})();
