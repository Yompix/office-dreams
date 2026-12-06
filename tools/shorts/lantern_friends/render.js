const { chromium } = require('playwright');
const fs = require('fs');
(async () => {
  const [,, mode, outDir, from, to] = process.argv;
  const b = await chromium.launch(); const p = await b.newPage({ viewport: { width: 1080, height: 1920 } });
  p.on('pageerror', e => console.log('ERR', e.message)); p.on('console', m => { if (m.type()==='error') console.log('CON', m.text()); });
  await p.addInitScript(d => { window.__D = d; }, JSON.parse(fs.readFileSync(__dirname + '/data.json', 'utf8')));
  await p.goto('file://' + __dirname + '/comp.html'); await p.evaluate(() => window.ready);
  fs.mkdirSync(outDir, { recursive: true });
  const times = mode === 'keys' ? from.split(',').map(Number) : null;
  const list = times || Array.from({ length: (+to) - (+from) }, (_, i) => (+from + i) / 30);
  for (let i = 0; i < list.length; i++) {
    const t = list[i]; await p.evaluate(t => window.render(t), t);
    const n = times ? 'k' + t.toFixed(2) : String(Math.round(t * 30)).padStart(4, '0');
    await p.screenshot({ path: `${outDir}/${n}.jpg`, type: 'jpeg', quality: 92 });
  }
  await b.close();
})();
