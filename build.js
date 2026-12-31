/* Build: concatenates src/* into
 *   dist/index.html     — the game page served by the server (Telegram Mini App; auto online/demo)
 *   dist/debug.html     — same page with a test hook (window.__ev) for browser tests
 *   dist/artifact.html  — demo-only fragment for the Artifact preview (no <html>/<head>)
 */
const fs = require('fs');
const path = require('path');
const read = (f) => fs.readFileSync(path.join(__dirname, f), 'utf8');
const pkg = JSON.parse(read('package.json'));

// art2.css: the Art 2 skin (every rule under body.art2, so the classic look is untouched)
const css = (read('src/style.css').trim() + '\n' + read('src/art2.css').trim()).trim();
const FILES = [
  'src/icons.js', 'src/i18n.js', 'src/lang_en.js', 'src/lang_ru.js', 'src/lang_uk.js',
  'src/engine.js', 'src/sync_client.js', 'src/render.js',
  'src/net.js', 'src/ui_core.js', 'src/music.js', 'src/ui_tabs.js', 'src/ui_fx.js', 'src/ui_tutorial.js', 'src/ui_pvp.js', 'src/city.js', 'src/art.js', 'src/ui_main.js',
];
// node-only export blocks are harmless in the browser (module is undefined) but we strip them to keep the bundle lean
const strip = (src) => src.replace(/\nif \(typeof module !== 'undefined'\)[\s\S]*$/, '\n');
const js = FILES.map((f) => '/* ---- ' + f + ' ---- */\n' + strip(read(f))).join('\n');

if (/<\/script/i.test(js) || /<!--/.test(js)) throw new Error('JS contains a sequence that breaks inline <script>');

const FONT_HREF = 'https://fonts.googleapis.com/css2?family=Exo+2:wght@400;600;700;800&family=Press+Start+2P&display=swap';
const SHELL = `<div id="app">
  <header id="hud"></header>
  <main id="main"></main>
  <nav id="tabs" role="tablist"></nav>
</div>
<div id="toasts" aria-live="polite"></div>
<div id="fxl" aria-hidden="true"></div>
<div id="ovl" class="ovl" hidden></div>
<canvas id="confetti" hidden aria-hidden="true"></canvas>
<div id="splash"><div class="sp-logo">OFFICE<span>DREAMS</span></div><div class="sp-bar"><i></i></div><div class="sp-status"></div><div class="sp-actions"></div></div>`;

// runs before the first paint: the Art 2 skin and its main pictures are on from the start (no flash of the old look)
const EARLY = `<script>try{var q=new URLSearchParams(location.search).get('art'),w=window.Telegram&&Telegram.WebApp&&Telegram.WebApp.initDataUnsafe,sp=w&&w.start_param;if(q==='2'||sp==='art2')localStorage.setItem('od2_art2','1');if(q==='1'||sp==='art1')localStorage.setItem('od2_art2','');if(localStorage.getItem('od2_art2')==='1'){document.body.classList.add('art2');window.__artPre={};['office_empty','street_empty','stand_you'].forEach(function(n){var i=new Image();i.src='art/'+n+'.webp';window.__artPre[n]=i;});}}catch(e){}</script>`;

// 31 дек: t.me/<бот>/play?startapp=donat открывает внутри Telegram страницу доната (apps/donate), игра при этом не запускается
const DONATE = `<script>try{if(((window.Telegram&&Telegram.WebApp&&Telegram.WebApp.initDataUnsafe)||{}).start_param==='donat'){window.__don=1;location.replace('https://yompix.github.io/studio/donate/'+location.hash);}}catch(e){}</script>`;

const script = (debug, mode) =>
  `(function () {\n'use strict';\n${js}\nBUILD.mode = ${JSON.stringify(mode)}; BUILD.version = ${JSON.stringify(pkg.version)};\n${debug ? 'window.__ev = function (c) { return eval(c); };\n' : ''}if (!window.__don) boot();\n})();`;

// favicon: pixel crown on a dark tile
const { icoSVG } = require('./src/icons.js');
const crown = icoSVG('crown', 32).replace(/currentColor/g, '#ffd23f').replace(/ class="[^"]*"/, '').replace(' aria-hidden="true"', '');
const favSvg = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 16 16"><rect width="16" height="16" rx="3" fill="#0b1250"/><g transform="translate(2.5 2.5)">${crown.replace(/^<svg[^>]*>/, '').replace(/<\/svg>$/, '')}</g></svg>`;
const favicon = 'data:image/svg+xml,' + encodeURIComponent(favSvg);

const standalone = (debug) => `<!doctype html>
<html lang="en">
<head>
<meta charset="utf-8">
<meta name="viewport" content="width=device-width, initial-scale=1, maximum-scale=1, user-scalable=no, viewport-fit=cover">
<meta name="theme-color" content="#060a26">
<meta name="color-scheme" content="dark">
<meta name="description" content="Office Dreams — build a neon game studio in Telegram.">
<title>Office Dreams</title>
<link rel="icon" href="${favicon}">
<script src="https://telegram.org/js/telegram-web-app.js"></script>
${DONATE}
<link rel="preconnect" href="https://fonts.googleapis.com">
<link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link rel="stylesheet" href="${FONT_HREF}">
<style>
${css}
</style>
</head>
<body>
${EARLY}
${SHELL}
<script>
${script(debug, 'auto')}
</script>
</body>
</html>
`;

const artifact = `<title>Office Dreams</title>
<link rel="stylesheet" href="${FONT_HREF}">
<style>
${css}
</style>
${EARLY}
${SHELL}
<script>
${script(false, 'demo')}
</script>
`;

fs.mkdirSync(path.join(__dirname, 'dist'), { recursive: true });
fs.writeFileSync(path.join(__dirname, 'dist/index.html'), standalone(false));
fs.writeFileSync(path.join(__dirname, 'dist/debug.html'), standalone(true));
fs.writeFileSync(path.join(__dirname, 'dist/artifact.html'), artifact);

// syntax check of the final bundle
const vm = require('vm');
try {
  new vm.Script(script(true, 'auto'), { filename: 'bundle.js' });
} catch (e) {
  console.error('SYNTAX ERROR in bundle:', e.message);
  console.error(e.stack.split('\n').slice(0, 6).join('\n'));
  process.exit(1);
}
const kb = (f) => (fs.statSync(path.join(__dirname, f)).size / 1024).toFixed(1) + ' KB';
console.log('built v' + pkg.version + ': index.html', kb('dist/index.html'), '| artifact.html', kb('dist/artifact.html'), '| debug.html', kb('dist/debug.html'));
