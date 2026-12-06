const { chromium } = require('playwright');
(async () => {
  const b = await chromium.launch();
  const c = await b.newContext({ viewport: { width: 390, height: 844 }, locale: 'ru-RU', timezoneId: 'Europe/Moscow', isMobile: true, hasTouch: true, deviceScaleFactor: 3 });
  await c.addInitScript(() => { try { localStorage.setItem('yg_lang', 'ru'); } catch (e) {} });
  const p = await c.newPage(); await p.goto('https://yompix.github.io/studio/?noloader'); await p.waitForTimeout(5000);
  await p.screenshot({ path: 'site/home.jpg', type: 'jpeg', quality: 90 });
  await p.goto('https://yompix.github.io/studio/?noloader#lantern'); await p.waitForTimeout(4500);
  // прокручиваемый элемент листа
  const info = await p.evaluate(() => { const s = document.querySelector('#sheet'); const els=[...s.querySelectorAll('*')].filter(e=>e.scrollHeight>e.clientHeight+50 && getComputedStyle(e).overflowY!=='visible'); const e=els[0]||s; e.id=e.id||'scr'; return {id:e.id, sh:e.scrollHeight, ch:e.clientHeight, links:[...s.querySelectorAll('a')].filter(a=>/dl\//.test(a.href)).map(a=>{const r=a.getBoundingClientRect();return [a.textContent.trim().slice(0,30), r.top+e.scrollTop, r.left, r.width, r.height]})}; });
  console.log(JSON.stringify(info));
  for (let i = 0; i <= 16; i++) { await p.evaluate(([id,y]) => { document.getElementById(id).scrollTop = y }, [info.id, i * 120]); await p.waitForTimeout(300); await p.screenshot({ path: `site/s${String(i).padStart(2,'0')}.jpg`, type: 'jpeg', quality: 90 }); }
  await b.close();
})();
