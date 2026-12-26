// Логотип: резные буквы, свои контуры. Вторая «I» в LIVING — человек. node art/logo.js → godot/ui/logo_{a,b,m}.png
const { open } = require('./shot'), fs = require('fs'), path = require('path');
const DRAW = () => {
  const L = { // [ширина, контур, дыра]
    N: [62, [[0,0],[20,0],[42,52],[42,0],[62,0],[62,100],[43,100],[20,46],[20,100],[0,100]]],
    O: [62, [[11,0],[51,0],[62,12],[62,88],[51,100],[11,100],[0,88],[0,12]], [[20,17],[42,17],[42,83],[20,83]]],
    L: [51, [[0,0],[20,0],[20,83],[51,81],[51,100],[0,100]]],
    I: [20, [[0,0],[20,0],[20,100],[0,100]]],
    V: [64, [[0,0],[21,0],[32,64],[43,0],[64,0],[43,100],[21,100]]],
    G: [62, [[11,0],[51,0],[62,12],[62,34],[42,34],[42,17],[20,17],[20,83],[42,83],[42,62],[31,62],[31,46],[62,46],[62,88],[51,100],[11,100],[0,88],[0,12]]],
    P: [60, [[0,0],[49,0],[60,12],[60,50],[49,62],[20,62],[20,100],[0,100]], [[20,16],[40,16],[40,46],[20,46]]],
    A: [64, [[20,0],[44,0],[64,100],[44,100],[41,79],[23,79],[20,100],[0,100]], [[32,22],[38,62],[26,62]]],
    S: [60, [[11,0],[49,0],[60,12],[60,33],[41,33],[41,17],[19,17],[19,39],[50,43],[60,54],[60,88],[49,100],[11,100],[0,88],[0,66],[19,66],[19,83],[41,83],[41,60],[10,56],[0,46],[0,12]]],
    E: [53, [[0,0],[53,0],[53,17],[20,17],[20,41],[45,41],[45,57],[20,57],[20,83],[53,83],[53,100],[0,100]]],
    R: [62, [[0,0],[49,0],[60,12],[60,48],[52,59],[62,100],[42,100],[34,62],[20,62],[20,100],[0,100]], [[20,16],[40,16],[40,46],[20,46]]],
  };
  const W = 1240, H = 482, SC = 2.02, GAP = 9; let sd = 5; const rnd = () => (sd = sd * 16807 % 2147483647) / 2147483647;
  const cv = () => { const c = document.createElement('canvas'); c.width = W; c.height = H; return c; };
  // край режется ножом: мелкие сколы вдоль линии
  const cut = (P, rough) => { const o = []; for (let i = 0; i < P.length; i++) { const a = P[i], b = P[(i + 1) % P.length], d = Math.hypot(b[0] - a[0], b[1] - a[1]), n = Math.max(1, d / 7 | 0); for (let k = 0; k < n; k++) { const t = k / n, j = k ? rough : rough * .5; o.push([a[0] + (b[0] - a[0]) * t + (rnd() - .5) * j, a[1] + (b[1] - a[1]) * t + (rnd() - .5) * j]); } } return o; };
  const trace = (g, P) => { P.forEach((p, i) => i ? g.lineTo(p[0], p[1]) : g.moveTo(p[0], p[1])); g.closePath(); };
  const glyph = (g, ch, x, y, s, col, dark) => { const [w, out, hole] = L[ch]; const T = P => cut(P.map(p => [x + p[0] * s, y + p[1] * s]), 2.6), A = T(out), B = hole && T(hole.slice().reverse());
    g.save(); g.fillStyle = '#07090c'; for (const [dx, dy] of [[5, 6], [3, 3], [-3, -2], [3, -2], [-3, 3]]) { g.save(); g.translate(dx, dy); g.beginPath(); trace(g, A); g.fill(); g.restore(); } g.restore();
    g.save(); g.beginPath(); trace(g, A); if (B) trace(g, B); g.fillStyle = col; g.fill('evenodd'); g.clip('evenodd'); g.fillStyle = dark;
    const h = 100 * s; for (let q = h * .3; q < h; q += 7.2) { const k = (q / h - .3) / .7, th = .6 + 4.9 * k * k; // тень: клинья справа, к низу гуще
      const x0 = x + w * s * (1 - (.25 + .85 * k) * (.75 + rnd() * .35)); g.beginPath(); g.moveTo(x0, y + q + 1); g.lineTo(x + w * s + 6, y + q - th / 2); g.lineTo(x + w * s + 6, y + q + th / 2 + 1); g.fill(); }
    for (let i = 0; i < 5; i++) { const q = rnd() * h, X = x + rnd() * w * s * .6; g.beginPath(); g.moveTo(X, y + q); g.lineTo(X + 16 + rnd() * 26, y + q + .8); g.lineTo(X + 8, y + q + 2); g.fill(); }
    g.restore(); return x + (w + GAP) * s; };
  const width = t => [...t].reduce((a, c) => a + (c === ' ' ? 30 : L[c][0] + GAP), -GAP);
  const a = cv(), b = cv(), m = cv(), A = a.getContext('2d'), B = b.getContext('2d'), M = m.getContext('2d'); const X0 = 14, s2 = (W - 34) / width('PASSENGERS'), s1 = (W - 34) / width('NO LIVING');
  const y1 = 22, y2 = y1 + 100 * s1 + 24; let x = X0; for (const c of 'PASSENGERS') x = glyph(A, c, x, y2, s2, '#e3d7b4', '#0b0e12');
  x = X0; for (const c of 'NO') x = glyph(A, c, x, y1, s1, '#e3d7b4', '#0b0e12'); x += (30) * s1; let n = 0;
  for (const c of 'LIVING') { if (c === 'I' && n++) { const cx = x + 10 * s1, U = 100 * s1, y = y1, p = (X, Y) => [cx + X * s1, y + Y * s1]; // человек вместо буквы: шляпа, плечи, пальто
      const body = [[-9,-3],[9,-3],[10,5],[15,7],[15,10],[8,11],[7.5,19],[5,23],[13,27],[15.5,36],[15,66],[12.5,68],[13,84],[9,85],[8.5,98],[13,100],[1.2,100],[.6,86],[-.6,86],[-1.2,100],[-13,100],[-8.5,98],[-9,85],[-13,84],[-12.5,68],[-15,66],[-15.5,36],[-13,27],[-5,23],[-7.5,19],[-8,11],[-15,10],[-15,7],[-10,5]].map(q => p(...q));
      M.fillStyle = '#07090c'; for (const [dx, dy] of [[5, 6], [-3, -2], [3, -2], [-3, 3]]) { M.save(); M.translate(dx, dy); M.beginPath(); trace(M, body); M.fill(); M.restore(); }
      M.fillStyle = '#d23a22'; M.beginPath(); trace(M, cut(body, 1.6)); M.fill(); M.save(); M.beginPath(); trace(M, body); M.clip(); M.fillStyle = '#0c0506';
      for (let q = U * .3; q < U; q += 7.2) { const k = q / U, th = 1 + 4 * k * k; M.beginPath(); M.moveTo(cx + 2 + rnd() * 6, y + q); M.lineTo(cx + 44, y + q - th / 2); M.lineTo(cx + 44, y + q + th / 2); M.fill(); }
      M.fillRect(cx - 8 * s1, y + 11 * s1, 16 * s1, 2.2 * s1); M.restore(); M.fillStyle = '#f4e8c4'; for (const e of [-3.4, 3.4]) { M.beginPath(); M.arc(cx + e * s1, y + 15.4 * s1, 1.15 * s1, 0, 7); M.fill(); }
      x += (20 + GAP) * s1; } else x = glyph(B, c, x, y1, s1, '#d23a22', '#0c0506'); }
  return { a: a.toDataURL().slice(22), b: b.toDataURL().slice(22), m: m.toDataURL().slice(22), h: y2 + 100 * s2 };
};
(async () => { const { br, p } = await open('blank.html', { w: 300, h: 300 }); const o = await p.evaluate(DRAW); await br.close(); const D = path.resolve(__dirname, '../godot/ui'); fs.mkdirSync(D, { recursive: true }); for (const k of 'abm') fs.writeFileSync(`${D}/logo_${k}.png`, Buffer.from(o[k], 'base64')); console.log('низ', o.h); })();
