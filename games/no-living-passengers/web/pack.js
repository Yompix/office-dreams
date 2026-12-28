// node web/pack.js: берёт сборку Godot из godot/build/web и делает из неё страницу в godot/build/site.
// Движок и данные режутся на куски по 3 МБ (докачка при обрыве), имя файлов содержит хеш — старый кэш не мешает.
const fs = require('fs'), path = require('path'), zlib = require('zlib'), crypto = require('crypto');
const SRC = path.resolve(__dirname, '../godot/build/web'), OUT = path.resolve(__dirname, '../godot/build/site'), rd = f => fs.readFileSync(path.join(SRC, f));
// движок каждый кадр спрашивает видеокарту, включена ли обрезка, и ждёт ответа весь её хвост: запоминаем сами
function fast(t) { for (const [a, b] of [['_emscripten_glEnable=x0=>GLctx.enable(x0)', '_emscripten_glEnable=x0=>{if(x0===3089)GLctx.nlpSc=true;GLctx.enable(x0)}'], ['_emscripten_glDisable=x0=>GLctx.disable(x0)', '_emscripten_glDisable=x0=>{if(x0===3089)GLctx.nlpSc=false;GLctx.disable(x0)}'], ['var prevScissorTest=gl.getParameter(3089)', 'var prevScissorTest=gl.nlpSc']]) { if (t.split(a).length !== 2) throw new Error('движок изменился, правка не легла: ' + a); t = t.replace(a, () => b); } return Buffer.from(t); }
fs.rmSync(OUT, { recursive: true, force: true }); fs.mkdirSync(OUT, { recursive: true });
const pck = rd('nlp.pck'), wasm = rd('nlp.wasm'), js = fast(rd('nlp.js').toString()), gz = zlib.gzipSync(wasm, { level: 9 }), shell = fs.readFileSync(path.join(__dirname, 'shell.html'), 'utf8');
const id = 'g' + crypto.createHash('sha1').update(pck).update(wasm).update(js).digest('hex').slice(0, 8), put = (f, b) => fs.writeFileSync(path.join(OUT, f), b);
const cut = (b, k) => { const L = [], n = 3 << 20; for (let i = 0; i * n < b.length; i++) { const q = b.subarray(i * n, i * n + n), f = `${id}.${k}${String(i).padStart(2, '0')}.bin`; put(f, q); L.push([f, q.length]); } return L; };
const cfg = JSON.parse(rd('nlp.html').toString().match(/const GODOT_CONFIG = (\{.*?\});\n/)[1]); cfg.executable = id; cfg.fileSizes = { [id + '.pck']: pck.length, [id + '.wasm']: wasm.length };
const pack = { gz: 1, pck: cut(pck, 'p'), wasm: cut(gz, 'w') };
put(id + '.js', js); for (const f of ['audio.worklet.js', 'audio.position.worklet.js']) put(`${id}.${f}`, rd('nlp.' + f)); put('icon.png', rd('nlp.icon.png')); for (const f of ['cover.jpg', 'bg.jpg', 'logo.webp']) fs.copyFileSync(path.join(__dirname, f), path.join(OUT, f));
const VC = path.resolve(__dirname, '../godot/voices'), cr = path.join(VC, 'ru_crowd.json'); if (fs.existsSync(cr)) for (const [v, [f]] of Object.entries(JSON.parse(fs.readFileSync(cr)).v)) fs.copyFileSync(path.join(VC, 'crowd', v + '.bin'), path.join(OUT, f)); // голоса случайных пассажиров догружает сама игра (snd.gd fetch)
put('index.html', shell.replace('$GODOT_URL', id + '.js').replace('$GODOT_CONFIG', () => JSON.stringify(cfg)).replace('/*PACK*/null', () => JSON.stringify(pack)));
console.log(id, 'скачивать', ((pck.length + gz.length) / 1048576).toFixed(1), 'МБ,', pack.pck.length + pack.wasm.length, 'кусков');
