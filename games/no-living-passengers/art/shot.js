// Общий запуск: страница tools/<html> в headless Chromium; файлы отдаются с диска, без сервера.
const { chromium } = require('/opt/node-tools/node_modules/playwright'), fs = require('fs'), path = require('path');
const G = __dirname;
const MIME = { '.html': 'text/html', '.js': 'text/javascript', '.css': 'text/css', '.json': 'application/json', '.webp': 'image/webp', '.png': 'image/png', '.mp3': 'audio/mpeg', '.woff2': 'font/woff2' };
exports.open = async (url, o = {}) => {
  const br = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist', '--autoplay-policy=no-user-gesture-required'] });
  const ctx = await br.newContext({ viewport: { width: o.w || 800, height: o.h || 800 }, deviceScaleFactor: o.dpr || 1, isMobile: !!o.mobile, hasTouch: !!o.mobile });
  const p = await ctx.newPage(); p.errs = []; p.on('pageerror', e => { p.errs.push(String(e)); console.log('ОШИБКА', String(e).slice(0, 400)); }); p.on('console', m => m.type() === 'error' && console.log('console', m.text().slice(0, 300)));
  await p.route('http://game.local/**', r => { const u = decodeURIComponent(new URL(r.request().url()).pathname); const f = path.join(G, u);
    if (!fs.existsSync(f) || fs.statSync(f).isDirectory()) return r.fulfill({ status: 404, body: '' }); r.fulfill({ body: fs.readFileSync(f), contentType: MIME[path.extname(f)] || 'application/octet-stream' }); });
  await p.goto('http://game.local/' + url); return { br, p };
};
