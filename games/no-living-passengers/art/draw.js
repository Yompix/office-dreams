/* Рисованный движок: всё в игре рисуется кодом — многоугольники, тушь, штрих, 4 краски и один красный.
   Ни 3D, ни картинок. Линии каждый «кадр дыхания» чуть дрожат, как в рисованном мультфильме. */
(() => {
'use strict';
// краски: [тушь, тень, середина, свет, красный]
const PAL = {
  night: ['#0b0e12', '#25383a', '#71897a', '#e3d7b4', '#c5331f'],
  lamp:  ['#0f0b0a', '#4b2f21', '#b27b3b', '#f0dba9', '#c5331f'],
  cold:  ['#080b13', '#1e3147', '#6689a5', '#dde5dc', '#c5331f'],
  blood: ['#0c0506', '#4a0f10', '#a3241a', '#f0c69a', '#ff5128'],
  coal:  ['#0c0b0b', '#3a2c24', '#94836a', '#ebdfc2', '#c5331f'],
  pine:  ['#070d0c', '#16372f', '#4f8a74', '#e2e7cd', '#c5331f'],
  storm: ['#090b14', '#2b2f52', '#7e89b4', '#e8e9f0', '#c5331f'],
  port:  ['#0a1013', '#1f3c44', '#6f9690', '#efe0b2', '#d23a22'],
  quay:  ['#070a12', '#1a2740', '#53749a', '#dfe6e6', '#c5331f'],
  dawn:  ['#12151f', '#42506a', '#a3aaa4', '#f7e6c4', '#e0482c'],
  moss:  ['#0a0d09', '#2c3820', '#808748', '#e6dcab', '#c5331f'],
};
const hex = c => { const n = parseInt(c.slice(1), 16); return (255 << 24 | (n & 255) << 16 | (n >> 8 & 255) << 8 | n >> 16) >>> 0; };
const P32 = {}; for (const k in PAL) P32[k] = PAL[k].map(hex);
const NS = 128, NM = NS - 1, noise = new Float32Array(NS * NS), smooth = new Float32Array(NS * NS);
{ let s = 7; for (let i = 0; i < noise.length; i++) { s = s * 16807 % 2147483647; noise[i] = s / 2147483647; }
  const g = (a, b) => noise[(b & 15) * 131 + (a & 15) * 7]; for (let y = 0; y < NS; y++) for (let x = 0; x < NS; x++) { const gx = x / 8, gy = y / 8, a = gx | 0, b = gy | 0, u = gx - a, v = gy - b; smooth[y * NS + x] = (g(a, b) * (1 - u) + g(a + 1, b) * u) * (1 - v) + (g(a, b + 1) * (1 - u) + g(a + 1, b + 1) * u) * v; } }
const COS = new Float32Array(256), SIN = new Float32Array(256); for (let i = 0; i < 256; i++) { COS[i] = Math.cos(i / 256 * Math.PI); SIN[i] = Math.sin(i / 256 * Math.PI); }
// материалы: 1 кожа, 2 волосы, 3 ткань, 4 красное, 5 белое, 6 мех, 7 фон; 0 — пусто
class Pad {
  constructor(w, h) { this.w = w; this.h = h; const n = w * h; this.tone = new Float32Array(n); this.ink = new Uint8Array(n); this.reg = new Uint8Array(n); this.dir = new Uint8Array(n); this.px = new Uint32Array(n); this.m = [1, 0, 0, 1, 0, 0]; this.seed = 1; this.wob = .7; this.xs = new Float32Array(256); }
  clear() { if (this.H) this.H.fill(0); this.tone.fill(0); this.ink.fill(0); this.reg.fill(0); this.dir.fill(0); this.m = [1, 0, 0, 1, 0, 0]; }
  view(s, x, y, sx = s) { this.m = [sx, 0, 0, s, x, y]; }
  rot(a, cx, cy) { const [A, B, C, D, E, F] = this.m, c = Math.cos(a), s = Math.sin(a), e = cx - cx * c + cy * s, f = cy - cx * s - cy * c; this.m = [A * c + C * s, B * c + D * s, C * c - A * s, D * c - B * s, A * e + C * f + E, B * e + D * f + F]; }
  move(x, y) { const m = this.m; m[4] += m[0] * x + m[2] * y; m[5] += m[1] * x + m[3] * y; }
  // точки: сглаживание Катмулла–Рома; точка с третьим числом 1 — острый угол
  path(pts, closed) { const n = pts.length, o = [], m = this.m, sd = this.seed, wob = this.wob, q = [];
    for (let i = 0; i < n; i++) { const p = pts[i], h = Math.sin(p[0] * 12.9 + p[1] * 78.2 + sd * 37.7) * 43758.5, a = (h - Math.floor(h)) * 6.283; q.push([m[0] * p[0] + m[2] * p[1] + m[4] + Math.cos(a) * wob * .5, m[1] * p[0] + m[3] * p[1] + m[5] + Math.sin(a) * wob * .5, p[2]]); }
    const last = closed ? n : n - 1; for (let i = 0; i < last; i++) { const p1 = q[i], p2 = q[(i + 1) % n], p0 = p1[2] || (!closed && !i) ? p1 : q[(i - 1 + n) % n], p3 = p2[2] || (!closed && i === n - 2) ? p2 : q[(i + 2) % n];
      const L = Math.abs(p2[0] - p1[0]) + Math.abs(p2[1] - p1[1]), st = p1[2] && p2[2] ? 1 : Math.max(1, Math.min(10, L / 3 | 0)); for (let k = 0; k < st; k++) { const t = k / st, t2 = t * t, t3 = t2 * t; o.push(.5 * (2 * p1[0] + (p2[0] - p0[0]) * t + (2 * p0[0] - 5 * p1[0] + 4 * p2[0] - p3[0]) * t2 + (3 * p1[0] - p0[0] - 3 * p2[0] + p3[0]) * t3), .5 * (2 * p1[1] + (p2[1] - p0[1]) * t + (2 * p0[1] - 5 * p1[1] + 4 * p2[1] - p3[1]) * t2 + (3 * p1[1] - p0[1] - 3 * p2[1] + p3[1]) * t3)); } }
    if (!closed) o.push(q[n - 1][0], q[n - 1][1]); return o; }
  scan(f, cb) { let y0 = 1e9, y1 = -1e9; const n = f.length, w = this.w, h = this.h, xs = this.xs; for (let i = 1; i < n; i += 2) { const y = f[i]; if (y < y0) y0 = y; if (y > y1) y1 = y; } y0 = Math.max(0, Math.ceil(y0 - .5)); y1 = Math.min(h - 1, Math.floor(y1 - .5));
    for (let y = y0; y <= y1; y++) { const c = y + .5; let k = 0; for (let i = 0; i < n; i += 2) { const j = i + 2 >= n ? 0 : i + 2, a = f[i + 1], b = f[j + 1]; if (a <= c && b > c || b <= c && a > c) if (k < 256) xs[k++] = f[i] + (c - a) / (b - a) * (f[j] - f[i]); }
      for (let i = 1; i < k; i++) { const v = xs[i]; let j = i - 1; while (j >= 0 && xs[j] > v) { xs[j + 1] = xs[j]; j--; } xs[j + 1] = v; }
      for (let i = 0; i + 1 < k; i += 2) { const a = Math.max(0, Math.ceil(xs[i] - .5)), b = Math.min(w - 1, Math.floor(xs[i + 1] - .5)); for (let x = a, q = y * w + a; x <= b; x++, q++) cb(q, x, y); } } }
  /* залить: r — материал, t — тон 0..1 или [тон слева-сверху, тон справа-снизу, угол], d — направление штриха 0..1 (доля π), on — только поверх этих материалов, line — толщина контура */
  fill(pts, o = {}) { const f = this.path(pts, true), { tone, reg, dir, ink } = this, r = o.r || 3, d = ((o.d ?? .25) * 256) & 255, on = o.on; let fn, t = o.t ?? .5;
    if (Array.isArray(t)) { let x0 = 1e9, x1 = -1e9, y0 = 1e9, y1 = -1e9; for (let i = 0; i < f.length; i += 2) { x0 = Math.min(x0, f[i]); x1 = Math.max(x1, f[i]); y0 = Math.min(y0, f[i + 1]); y1 = Math.max(y1, f[i + 1]); } const a = (t[2] ?? .2) * Math.PI, c = Math.cos(a), s = Math.sin(a), W = (x1 - x0) || 1, H = (y1 - y0) || 1, k = Math.abs(c) + Math.abs(s); fn = (x, y) => { let u = ((x - x0) / W * c + (y - y0) / H * s) / k; u = u < 0 ? 0 : u > 1 ? 1 : u; return t[0] + (t[1] - t[0]) * u; }; }
    this.scan(f, (q, x, y) => { if (on && !on.includes(reg[q])) return; tone[q] = fn ? fn(x, y) : t; reg[q] = r; dir[q] = d; ink[q] = 0; }); if (this.H) this.puff(f, on, o.up, o.open); if (o.line) this.line(f, o.line, true); return f; }
  /* объём: каждая залитая деталь — «подушка» (высота в пикселях над серединой фигуры). Деталь целиком поверх другой ложится на неё, торчащая вбок — труба сама по себе */
  puff(f, on, up = 1, open = 0) { const { w, h, H, reg } = this; let x0 = w, x1 = -1, y0 = h, y1 = -1; const I = []; this.scan(f, (q, x, y) => { I.push(q); if (x < x0) x0 = x; if (x > x1) x1 = x; if (y < y0) y0 = y; if (y > y1) y1 = y; }); if (!I.length) return;
    const W = x1 - x0 + 3, G = y1 - y0 + 3, D = new Float32Array(W * G), at = q => ((q / w | 0) - y0 + 1) * W + q % w - x0 + 1; let sum = 0, n = 0; for (const q of I) { D[at(q)] = 1e4; if (H[q] > .5) { sum += H[q]; n++; } }
    if (open) for (let x = 1; x < W - 1; x++) for (let y = G - 1, k; y > G * .6; y--) { k = y * W + x; if (D[k]) break; D[k] = 1e4; }   // низ открыт (подол, рукав, голенище): края там нет
    for (let y = 1; y < G - 1; y++) for (let x = 1, k = y * W + 1; x < W - 1; x++, k++) if (D[k]) D[k] = Math.min(D[k], D[k - 1] + 1, D[k - W] + 1, D[k - W - 1] + 1.41, D[k - W + 1] + 1.41);
    let R = 0; for (let y = G - 2; y > 0; y--) for (let x = W - 2, k = y * W + x; x > 0; x--, k--) if (D[k]) { D[k] = Math.min(D[k], D[k + 1] + 1, D[k + W] + 1, D[k + W + 1] + 1.41, D[k + W - 1] + 1.41); if (D[k] > R) R = D[k]; }
    const inside = n / I.length > .93, base = n ? sum / I.length : 0, top = Math.min(R, this.thick || 60) * (inside && R < 14 ? .5 : .95) * up; for (const q of I) { const u = Math.min(1, D[at(q)] / R), d = Math.pow(1 - (1 - u) * (1 - u), .68) * top; H[q] = (inside ? H[q] : base * .8) + d; } }
  // лепка: мягкий бугор (h > 0) или ямка (h < 0) в единицах рисунка, только там, где фигура есть
  bump(x, y, rx, ry, hh, on) { if (!this.H) return; const m = this.m, s = Math.hypot(m[0], m[1]), cx = m[0] * x + m[2] * y + m[4], cy = m[1] * x + m[3] * y + m[5], RX = rx * s * 2, RY = ry * s * 2, { w, h, H, reg } = this; for (let b = Math.max(0, cy - RY | 0); b < Math.min(h, cy + RY); b++) for (let a = Math.max(0, cx - RX | 0); a < Math.min(w, cx + RX); a++) { const q = b * w + a; if (!reg[q] || on && !on.includes(reg[q])) continue; const u = (a - cx) / (rx * s), v = (b - cy) / (ry * s); H[q] += hh * s * Math.exp(-(u * u + v * v)); } }
  // рельеф в картинку: RG — нормаль, B — высота (px / amp), A — есть/нет; сгладить, чтобы не было ступенек
  relief(out, amp, r = 2) { const { w, h, H, reg } = this; let A = Float32Array.from(H), B = new Float32Array(A.length); for (let p = 0; p < 3; p++) { for (const st of [1, w]) { for (let y = 0; y < h; y++) for (let x = 0; x < w; x++) { const k = y * w + x; if (!reg[k]) { B[k] = 0; continue; } let s = 0, n = 0; for (let j = -r; j <= r; j++) { const X = st === 1 ? x + j : x, Y = st === 1 ? y : y + j; if (X < 0 || Y < 0 || X >= w || Y >= h) continue; const q = Y * w + X; if (reg[q]) { s += A[q]; n++; } } B[k] = s / n; } [A, B] = [B, A]; } }
    for (let y = 0, k = 0; y < h; y++) for (let x = 0; x < w; x++, k++) { const g = (q, ok) => ok && reg[q] ? A[q] : A[k] * .55, dx = (g(k + 1, x < w - 1) - g(k - 1, x > 0)) / 2, dy = (g(k + w, y < h - 1) - g(k - w, y > 0)) / 2, l = Math.hypot(dx, dy, 1); out[k] = reg[k] ? (255 << 24 | Math.max(0, Math.min(255, A[k] / amp * 255)) << 16 | (dy / l * 127 + 128 | 0) << 8 | (-dx / l * 127 + 128 | 0)) >>> 0 : 0xff000000 | 128 << 8 | 128; } return out; }
  // тень/свет поверх: умножить тон, не меняя материал
  shade(pts, k, o = {}) { const { tone, reg, dir } = this, on = o.on, d = o.d == null ? -1 : (o.d * 256) & 255, add = o.add || 0; this.scan(this.path(pts, true), q => { if (!reg[q] || on && !on.includes(reg[q])) return; tone[q] = tone[q] * k + add; if (d >= 0) dir[q] = d; }); }
  black(pts, on) { const { ink, reg } = this; this.scan(this.path(pts, true), q => { if (on && !on.includes(reg[q])) return; if (!reg[q]) reg[q] = 7; ink[q] = 1; }); }
  carve(pts, on) { const { ink, reg, tone } = this; this.scan(this.path(pts, true), q => { if (on && !on.includes(reg[q])) return; ink[q] = 0; tone[q] = 1; }); }   // «вырезать» светлый штрих
  line(f, w, closed) { const n = f.length, e = closed ? n : n - 2; for (let i = 0; i < e; i += 2) { const j = (i + 2) % n; this.seg(f[i], f[i + 1], f[j], f[j + 1], w, w); } }
  seg(x0, y0, x1, y1, w0, w1) { const { w, h, ink, reg } = this, L = Math.max(Math.abs(x1 - x0), Math.abs(y1 - y0)), st = Math.max(1, Math.ceil(L)); for (let i = 0; i <= st; i++) { const t = i / st, x = x0 + (x1 - x0) * t, y = y0 + (y1 - y0) * t, r = (w0 + (w1 - w0) * t) / 2; if (r < .75) { const a = x | 0, b = y | 0; if (a >= 0 && b >= 0 && a < w && b < h) { ink[b * w + a] = 1; if (!reg[b * w + a]) reg[b * w + a] = 7; } } else for (let b = Math.max(0, Math.ceil(y - r - .5)); b <= Math.min(h - 1, y + r - .5); b++) for (let a = Math.max(0, Math.ceil(x - r - .5)); a <= Math.min(w - 1, x + r - .5); a++) { const u = a + .5 - x, v = b + .5 - y; if (u * u + v * v <= r * r) { ink[b * w + a] = 1; if (!reg[b * w + a]) reg[b * w + a] = 7; } } } }
  // мазок пером: толщина в начале, середине и конце (в единицах рисунка)
  pen(pts, a = 0, b = 2, c = 0) { const f = this.path(pts, false), n = f.length / 2, s = Math.abs(this.m[3]); for (let i = 0; i < n - 1; i++) { const u = i / (n - 1 || 1), v = (i + 1) / (n - 1 || 1), W = t => Math.max(1, (t < .5 ? a + (b - a) * t * 2 : b + (c - b) * (t - .5) * 2) * s); this.seg(f[i * 2], f[i * 2 + 1], f[i * 2 + 2], f[i * 2 + 3], W(u), W(v)); } }
  oval(x, y, rx, ry = rx, n = 10, a0 = 0) { const o = []; for (let i = 0; i < n; i++) { const a = a0 + i / n * 6.2832; o.push([x + Math.cos(a) * rx, y + Math.sin(a) * ry]); } return o; }
  rect(x, y, w, h) { return [[x, y, 1], [x + w, y, 1], [x + w, y + h, 1], [x, y + h, 1]]; }
  // проявить слои в краски; o: pal, light(x,y), gain, out, solid
  print(o = {}) { const { w, h, tone, ink, reg, dir } = this, P = P32[o.pal || 'night'], out = o.out || this.px, sd = this.seed, jx = sd * 37 & NM, jy = sd * 71 & NM, lf = o.light, g = o.gain ?? 1, per = o.per || 4;
    for (let y = 0, k = 0; y < h; y++) for (let x = 0; x < w; x++, k++) { const r = reg[k]; if (!r) { if (o.solid) out[k] = P[0]; else if (!o.over) out[k] = 0; continue; } if (ink[k]) { out[k] = P[0]; continue; }
      const q = (y + jy & NM) * NS + (x + jx & NM), n = smooth[q]; let t = tone[k] * g; if (lf) t *= lf(x, y); t += (n - .5) * .1; const c = COS[dir[k]], s = SIN[dir[k]], u = (x * c + y * s) / per + n * .8, f = u - Math.floor(u); let i;
      if (t > .72) i = 3; else if (t > .5) i = f < (.72 - t) * 2.5 ? 2 : 3; else if (t > .3) i = f < (.5 - t) * 3 ? 1 : 2; else if (t > .1) i = f < (.3 - t) * 4 ? 0 : 1; else i = t > .05 && f < .2 ? 1 : 0;
      out[k] = r === 4 ? (i > 1 ? P[4] : i ? (f < .55 ? P[4] : P[0]) : P[0]) : P[i]; } return out; }
  // для 3D: R — тон, G — узор штриха, B — красное, A — есть/нет. Свет и 4 краски считает шейдер
  pack(out) { const { w, h, tone, ink, reg, dir } = this, sd = this.seed, jx = sd * 37 & NM, jy = sd * 71 & NM; for (let y = 0, k = 0; y < h; y++) for (let x = 0; x < w; x++, k++) { const r = reg[k]; if (!r) { out[k] = 0; continue; } const n = smooth[(y + jy & NM) * NS + (x + jx & NM)], u = (x * COS[dir[k]] + y * SIN[dir[k]]) / (this.hs || 4) + n * .8, f = Math.abs((u - Math.floor(u)) * 2 - 1) * 255 & (this.hs ? 240 : 255) /* штрих — треугольная волна: её можно сглаживать вдали, и стены на ходу не рябят */, t = ink[k] ? 0 : (Math.max(8, Math.min(255, (tone[k] + (n - .5) * (this.hs ? 0 : .1)) * 200)) | 0) & (this.hs ? 248 : 255); out[k] = (255 << 24 | (r === 4 && !ink[k] ? 255 : 0) << 16 | f << 8 | t) >>> 0; } return out; }
}
window.Draw = { Pad, PAL, P32, noise, smooth };
})();
