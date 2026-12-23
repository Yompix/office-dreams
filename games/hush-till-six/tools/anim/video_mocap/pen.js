// прогон всех кадров: сколько кадров рука в теле до/после исправления
const { chromium } = require('playwright');
(async () => { const b = await chromium.launch({ args: ['--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader'] });
  const p = await b.newPage({ viewport: { width: 200, height: 356 } });
  await p.goto('http://127.0.0.1:8790/index.html?mode=body&w=200&h=356'); await p.waitForFunction(() => window.ready || window.err, null, { timeout: 120000 });
  const e = await p.evaluate(() => window.err); if (e) { console.log(e); process.exit(1); }
  const r = await p.evaluate(() => { for (let i = 0; i < 1253; i++) window.render(i); const d = window.__d || null; return null; });
  const st = await p.evaluate(() => { const d = window.__getd(); const c = a => a.filter(x => x > 0).length; return { before: c(d.pen0), after: c(d.pen1), vol: VOL.map(s => s.map(e => [e.x, e.f, e.b].map(v => +v.toFixed(3)))) }; });
  console.log(JSON.stringify(st)); await b.close(); })();
