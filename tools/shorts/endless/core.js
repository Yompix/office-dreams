// Ядро «бесконечного полёта»: миры вложены друг в друга через порталы (экран, дверь, окно). Камера летит, последний мир ведёт в первый.
/* global THREE */
THREE.ColorManagement && (THREE.ColorManagement.enabled = false);
const V3 = THREE.Vector3, PI = Math.PI, TAU = PI * 2, D0 = 8 / Math.tan(PI / 6), BEATS = 62, SPB = .48, BEAT0 = .1, LEN = BEATS * SPB;
const clamp = (x, a = 0, b = 1) => x < a ? a : x > b ? b : x, mix = (a, b, k) => a + (b - a) * k, ss = (a, b, x) => { x = clamp((x - a) / (b - a)); return x * x * (3 - 2 * x); };
const fr = x => x - Math.floor(x), hit = f => Math.max(Math.exp(-4.2 * f), ss(.74, 1, f)); // удар: вниз на долю, плавный возврат
const RND = s => () => { s |= 0; s = s + 0x6D2B79F5 | 0; let t = Math.imul(s ^ s >>> 15, 1 | s); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296; };
const col = c => { const k = new THREE.Color(c); return new V3(Math.pow(k.r, 2.2), Math.pow(k.g, 2.2), Math.pow(k.b, 2.2)); };
// сила музыки по долям: тихо → разгон → дроп → обрыв
const power = b => b < 0 ? .22 : b < 14 ? mix(.22, .42, ss(0, 14, b)) : b < 29 ? mix(.5, .85, ss(14, 29, b)) : b < 57.7 ? 1 : mix(1, .22, ss(57.7, 58.4, b));
const kick = b => { const n = Math.floor(b); return n < 0 ? .12 : n === 0 ? .5 : n < 14 ? .16 : n < 30 ? .34 + .02 * (n - 14) : n < 58 ? (n === 30 ? 1.5 : 1) : .12; };

const VS = `varying vec3 vP,vN;varying vec2 vUv;varying vec4 vS;uniform mat4 uSM;void main(){vec4 w=modelMatrix*vec4(position,1.);vP=w.xyz;vN=mat3(modelMatrix)*normal;vUv=uv;vS=uSM*w;gl_Position=projectionMatrix*viewMatrix*w;}`;
const FS = `varying vec3 vP,vN;varying vec2 vUv;varying vec4 vS;
uniform vec3 uBase,uEm,uSky,uGnd,uFog,uKeyC,uKeyD,uRim,uCam,uLP[5],uLC[5];uniform float uLR[5],uGl,uFogA,uFogB,uT,uScan,uMix,uFloor,uUn,uZ;uniform sampler2D uMap,uShad;uniform vec2 uOff,uRep;
float h(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233)))*43758.5453);}
float sh(){vec3 c=vS.xyz/vS.w*.5+.5;if(c.x<0.||c.y<0.||c.x>1.||c.y>1.||c.z>1.)return 1.;float s=0.;for(int i=0;i<4;i++){vec2 o=vec2(float(i&1)-.5,float(i>>1)-.5)*.0016;s+=step(c.z-.003,texture2D(uShad,c.xy+o).r);}return s*.25;}
void main(){if(vP.z<uZ)discard;vec3 B=uBase,E=uEm;vec4 m=vec4(1.);if(uMix>0.){m=texture2D(uMap,vUv*uRep+uOff);m.rgb=pow(m.rgb,vec3(2.2));if(m.a<.02)discard;
 if(uScan>0.){float n=h(floor(vUv*vec2(90.,70.))+floor(uT*30.));m.rgb=m.rgb*(.75+.35*sin(vUv.y*260.))+uScan*n*.16;}
 B*=m.rgb;E*=m.rgb;}
 vec3 N=normalize(vN);if(!gl_FrontFacing)N=-N;vec3 V=normalize(uCam-vP);float d=length(uCam-vP);
 vec3 c=mix(uGnd,uSky,N.y*.5+.5);c*=mix(.5,1.,smoothstep(uFloor-.1,uFloor+1.6,vP.y));
 float k=max(dot(N,uKeyD),0.);float s=k>0.?sh():0.;c+=uKeyC*k*s;vec3 sp=uKeyC*s*pow(max(dot(N,normalize(uKeyD+V)),0.),48.)*uGl;
 for(int i=0;i<5;i++){vec3 L=uLP[i]-vP;float q=length(L);L/=q;float a=1./(1.+q*q/(uLR[i]*uLR[i]));a*=a*1.6;c+=uLC[i]*a*max(dot(N,L)*.8+.2,0.);sp+=uLC[i]*a*pow(max(dot(N,normalize(L+V)),0.),40.)*uGl;}
 float f=pow(1.-max(dot(N,V),0.),3.);vec3 o=uUn>.5?E:B*c+sp+uRim*f*(.35+.65*max(N.y,0.))*B+E;
 float dd=uCam.z>0.?d*clamp(-vP.z/max(uCam.z-vP.z,.01),0.,1.)+4.:d;o=mix(o,uFog,smoothstep(uFogA,uFogB,dd)*(uUn>1.5?0.:1.));gl_FragColor=vec4(o,m.a);}`;
const white = new THREE.DataTexture(new Uint8Array([255, 255, 255, 255]), 1, 1); white.needsUpdate = true;
const DEPTH = new THREE.MeshBasicMaterial({ color: 0, colorWrite: false, side: THREE.DoubleSide });

// геометрии общие
const roundBox = (w, h, d, r) => { const g = new THREE.BoxGeometry(w, h, d, 5, 5, 5), p = g.attributes.position, n = g.attributes.normal, v = new V3(), q = new V3(); r = Math.min(r, w / 2, h / 2, d / 2) * .999;
  for (let i = 0; i < p.count; i++) { v.fromBufferAttribute(p, i); const S = (x, a) => { const t = Math.abs(x) / a, e = (a - r) / a; const u = t > .999 ? a : t > .5 ? a - r * .3 : t > .1 ? (a - r) * .999 : 0; return Math.sign(x) * u; };
    v.set(S(v.x, w / 2), S(v.y, h / 2), S(v.z, d / 2)); q.set(clamp(v.x, -w / 2 + r, w / 2 - r), clamp(v.y, -h / 2 + r, h / 2 - r), clamp(v.z, -d / 2 + r, d / 2 - r)); const o = v.clone().sub(q);
    if (o.lengthSq() < 1e-9) o.fromBufferAttribute(n, i); o.normalize(); p.setXYZ(i, q.x + o.x * r, q.y + o.y * r, q.z + o.z * r); n.setXYZ(i, o.x, o.y, o.z); } return g; };
const GC = {}, geo = (k, f) => GC[k] || (GC[k] = f());

class World {
  constructor(o) { // {D,k,px,py,floor,sky,gnd,fog,fa,fb,key,keyD,rim}
    Object.assign(this, { D: 20, k: .36, px: 0, py: 0, floor: -6 }, o); this.s = new THREE.Scene(); this.a = []; this.hw = 4.5 * this.k; this.hh = 8 * this.k;
    const v = n => Array.from({ length: 5 }, () => new V3()); this.n = 0; this.sm = new THREE.Matrix4();
    this.u = { uSky: { value: col(o.sky) }, uGnd: { value: col(o.gnd) }, uFog: { value: col(o.fog) }, uFogA: { value: o.fa || 25 }, uFogB: { value: o.fb || 80 }, uKeyC: { value: col(o.key).multiplyScalar(o.keyI || 1) }, uKeyD: { value: new V3(...(o.keyD || [.4, 1, .6])).normalize() },
      uRim: { value: col(o.rim || '#88aaff').multiplyScalar(o.rimI || 3) }, uCam: { value: new V3() }, uLP: { value: v() }, uLC: { value: v() }, uLR: { value: [1, 1, 1, 1, 1] }, uT: { value: 0 }, uShad: { value: null }, uSM: { value: this.sm }, uFloor: { value: this.floor }, uZ: { value: -this.D - (o.back ?? .36) - .02 } };
    const t = this.sh = new THREE.WebGLRenderTarget(1536, 1536, { depthTexture: new THREE.DepthTexture(1536, 1536, THREE.UnsignedIntType), minFilter: THREE.NearestFilter, magFilter: THREE.NearestFilter }); this.u.uShad.value = t.depthTexture;
    const c = this.sc = new THREE.OrthographicCamera(-26, 26, 26, -26, 1, 140); c.position.copy(this.u.uKeyD.value).multiplyScalar(60).add(new V3(0, 0, -this.D / 2)); c.lookAt(0, 0, -this.D / 2); c.layers.set(1); c.updateMatrixWorld();
  }
  mat(c, o = {}) { const m = new THREE.ShaderMaterial({ vertexShader: VS, fragmentShader: FS, side: o.two ? THREE.DoubleSide : THREE.FrontSide, transparent: !!o.tr, depthWrite: !o.tr, uniforms: { ...this.u, uBase: { value: col(c) }, uEm: { value: o.em ? col(o.em === 1 ? c : o.em).multiplyScalar(o.ei ?? 1) : new V3() }, uGl: { value: o.gl ?? .35 }, uMap: { value: o.map || white }, uMix: { value: o.map ? 1 : 0 }, uOff: { value: new THREE.Vector2(...(o.off || [0, 0])) }, uRep: { value: new THREE.Vector2(...(o.rep || [1, 1])) }, uScan: { value: o.scan || 0 }, uUn: { value: o.un || 0 } } });
    m.em0 = m.uniforms.uEm.value.clone(); m.glow = k => m.uniforms.uEm.value.copy(m.em0).multiplyScalar(k); return m; }
  add(g, c, x, y, z, o = {}) { const m = new THREE.Mesh(g, c instanceof THREE.Material ? c : this.mat(c, o)); m.position.set(x, y, z); if (o.r) m.rotation.set(...o.r); (o.p || this.s).add(m); if (!o.nc && !o.un) m.layers.enable(1); m.g = m.material.glow; return m; }
  box(w, h, d, c, x, y, z, o = {}) { const r = o.round ?? .12; return this.add(geo(`b${w},${h},${d},${r}`, () => r ? roundBox(w, h, d, r) : new THREE.BoxGeometry(w, h, d)), c, x, y, z, o); }
  cyl(r, r2, h, c, x, y, z, o = {}) { return this.add(geo(`c${r},${r2},${h},${o.seg || 20}`, () => new THREE.CylinderGeometry(r, r2, h, o.seg || 20)), c, x, y, z, o); }
  sph(r, c, x, y, z, o = {}) { return this.add(geo(`s${r}`, () => new THREE.SphereGeometry(r, 20, 14)), c, x, y, z, o); }
  tor(r, t, c, x, y, z, o = {}) { return this.add(geo(`t${r},${t},${o.arc || 0}`, () => new THREE.TorusGeometry(r, t, 10, 36, o.arc || TAU)), c, x, y, z, o); }
  pl(w, h, c, x, y, z, o = {}) { return this.add(geo(`p${w},${h}`, () => new THREE.PlaneGeometry(w, h)), c, x, y, z, { nc: 1, two: 1, ...o }); }
  grp(x, y, z, p) { const g = new THREE.Group(); g.position.set(x, y, z); (p || this.s).add(g); return g; }
  light(i, c, k, r, x, y, z) { this.u.uLP.value[i].set(x, y, z); this.u.uLR.value[i] = r; const b = col(c).multiplyScalar(k); this.u.uLC.value[i].copy(b); return { set: q => this.u.uLC.value[i].copy(b).multiplyScalar(q), pos: this.u.uLP.value[i] }; }
  on(f) { this.a.push(f); }
  // стена/небо с дырой под портал: закрывает всё, кроме окна в следующий мир
  hole(c, o = {}) { const S = o.size || 75, z = -this.D - (this.back ?? .36), m = o.m ?? .22, s = new THREE.Shape([[-S, -S], [S, -S], [S, S], [-S, S]].map(p => new THREE.Vector2(...p))); const a = this.hw + m, b = this.hh + m, X = this.px, Y = this.py;
    s.holes.push(new THREE.Path([[X - a, Y - b], [X - a, Y + b], [X + a, Y + b], [X + a, Y - b]].map(p => new THREE.Vector2(...p)))); const g = new THREE.ShapeGeometry(s); const uv = g.attributes.uv, q = g.attributes.position, sw = o.sw || 2 * S, sh = o.sh || 2 * S, sy = o.sy || 0;
    for (let i = 0; i < uv.count; i++) uv.setXY(i, q.getX(i) / sw + .5, (q.getY(i) - sy) / sh + .5); return this.add(g, c, 0, 0, z, { nc: 1, two: 1, ...o }); }
  frame(t, d, c, o = {}) { const { hw: w, hh: h, px: x, py: y } = this, z = -this.D + d / 2 - .3, b = o.b ?? t, T = o.t ?? t; return [this.box(t, 2 * h + b + T, d, c, x - w - t / 2, y + (T - b) / 2, z, o), this.box(t, 2 * h + b + T, d, c, x + w + t / 2, y + (T - b) / 2, z, o), this.box(2 * w + .1, T, d, c, x, y + h + T / 2, z, o), this.box(2 * w + .1, b, d, c, x, y - h - b / 2, z, o)]; }
  upd(t, b) { const P = power(b), f = fr(b), K = kick(b) * Math.exp(-5 * f); this.u.uT.value = t; for (const g of this.a) g({ t, b, P, f, K, h: hit(f) * P, ph: t / LEN * TAU }); }
}
const tex = (w, h, f, o = {}) => { const c = document.createElement('canvas'); c.width = w; c.height = h; const g = c.getContext('2d'); g.textAlign = 'center'; g.textBaseline = 'middle'; f(g, w, h); const t = new THREE.CanvasTexture(c); t.anisotropy = 8; t.generateMipmaps = true; t.minFilter = THREE.LinearMipmapLinearFilter; if (o.rep) t.wrapS = t.wrapT = THREE.RepeatWrapping; return t; };
// неоновая надпись: строки по ширине
const neon = (lines, c, o = {}) => tex(o.w || 1024, o.h || 512, (g, w, h) => { const n = lines.length, F = o.font || 'YD'; let s = o.s || 400; for (const l of lines) { g.font = `${s}px ${F}`; s = Math.min(s, s * (w * .9) / g.measureText(l).width); } s = Math.min(s, h * .84 / n); g.font = `${s}px ${F}`;
  lines.forEach((l, i) => { const y = h / 2 + (i - (n - 1) / 2) * s * 1.06; g.shadowColor = c; g.shadowBlur = s * .2; g.fillStyle = c; g.fillText(l, w / 2, y); g.shadowBlur = s * .06; g.fillText(l, w / 2, y); g.shadowBlur = 0; g.fillStyle = o.core || '#fff'; g.globalAlpha = .8; g.fillText(l, w / 2, y); g.globalAlpha = 1; }); });

// игрушечный человечек: голова, тело, руки, ноги на шарнирах
const person = (W, o) => { const S = o.s || 1, g = W.grp(o.x, o.y, o.z); g.scale.setScalar(S); g.rotation.y = o.ry || 0; const sk = o.skin || '#e8b48c', top = o.top || '#553', leg = o.leg || '#223', P = { p: g };
  const hip = W.grp(0, 0, 0, g), tor = W.grp(0, .2, 0, hip); W.box(1.7, 1, 1.15, leg, 0, .15, 0, { p: hip, round: .3 }); W.box(2, 2.3, 1.25, top, 0, 1.25, 0, { p: tor, round: .42 }); const neck = W.grp(0, 2.35, 0, tor), head = W.grp(0, 0, 0, neck);
  const hm = W.box(1.95, 1.85, 1.8, sk, 0, 1, 0, { p: head, round: .5, map: o.skinMap });
  if (o.hair) { W.box(2.1, .8, 2, o.hair, 0, 1.72, -.08, { p: head, round: .36 }); W.box(2.08, 1.5, .7, o.hair, 0, 1.15, -.72, { p: head, round: .3 }); if (o.long) W.box(2.08, 2.2, .6, o.hair, 0, .4, -.8, { p: head, round: .3 }); }
  if (o.cap) { W.box(2.15, .62, 2.05, o.cap, 0, 1.86, 0, { p: head, round: .28 }); W.box(1.7, .16, .9, o.cap, 0, 1.62, 1.25, { p: head, round: .08 }); }
  if (o.beanie) { W.box(2.12, .95, 2.02, o.beanie, 0, 1.75, 0, { p: head, round: .44 }); W.sph(.34, '#fff', 0, 2.4, 0, { p: head }); }
  const eyes = []; for (const s of [-1, 1]) { const e = W.box(.24, o.eye ? .26 : .36, .08, o.eye || '#141218', s * .42, 1.02, .9, { p: head, round: .03, em: o.eye, ei: 5 }); eyes.push(e); } if (!o.eye && !o.nomouth) W.box(.5, .1, .06, '#6b3030', 0, .5, .9, { p: head, round: .02 });
  let phones = []; if (o.phones) { W.tor(1.12, .13, o.phones, 0, 1.15, 0, { p: head, arc: PI }); for (const s of [-1, 1]) { W.cyl(.5, .5, .34, '#16161c', s * 1.1, 1.05, 0, { p: head, r: [0, 0, PI / 2] }); phones.push(W.tor(.34, .07, o.phones, s * 1.3, 1.05, 0, { p: head, r: [0, PI / 2, 0], em: o.phones, ei: 4 })); } }
  const arms = [-1, 1].map(s => { const sh = W.grp(s * 1.16, 2, 0, tor); W.box(.62, 1.35, .66, top, 0, -.5, 0, { p: sh, round: .28 }); const el = W.grp(0, -1.05, 0, sh); W.box(.56, 1.15, .6, o.sleeve || top, 0, -.42, 0, { p: el, round: .26 }); W.box(.54, .5, .56, sk, 0, -1.12, 0, { p: el, round: .24 }); return { sh, el, s }; });
  const legs = [-1, 1].map(s => { const L = W.grp(s * .48, 0, .1, hip); W.box(.76, 1.5, .8, leg, 0, -.68, 0, { p: L, round: .3 }); const kn = W.grp(0, -1.3, 0, L); W.box(.7, 1.45, .74, leg, 0, -.62, 0, { p: kn, round: .28 }); W.box(.8, .45, 1.15, o.shoe || '#ddd', 0, -1.4, .2, { p: kn, round: .18 }); return { L, kn, s }; });
  Object.assign(P, { hip, tor, head, neck, arms, legs, phones, eyes, top: 5.3 * S }); const d = o.phase || 0, y0 = o.y, amp = o.amp ?? 1;
  if (o.sit) for (const l of legs) { l.L.rotation.x = -PI / 2 * .95; l.kn.rotation.x = PI / 2 * .95; }
  W.on(e => { const f = fr(e.b + d), h = hit(f) * e.P * amp, sw = Math.sin((e.b + d) * PI), q = e.P * amp; // sw — качание через долю
    if (!o.stat) { head.rotation.x = .06 + .42 * h - .1 * q; head.rotation.z = .1 * sw * q; tor.rotation.x = (o.lean || 0) + .12 * h; tor.rotation.z = .05 * sw * q; tor.scale.y = 1 - .05 * h; }
    if (o.look) { head.rotation.y = o.look(e); }
    if (o.type) arms.forEach((a, i) => { const z = Math.abs(Math.sin(e.ph * 46 + i * 1.7)); a.sh.rotation.x = -.95 - .1 * h; a.sh.rotation.z = -a.s * .16; a.el.rotation.x = -.62 + .12 * z * (1 - .5 * h); });
    else if (o.knees) arms.forEach(a => { a.sh.rotation.x = -.62; a.el.rotation.x = -.55 + .2 * h; a.sh.rotation.z = a.s * .05; });
    else if (o.dance) { g.position.y = y0 + Math.sin(clamp(f * 1.25) * PI) * .9 * q * S; arms.forEach(a => { a.sh.rotation.z = a.s * (2.35 + .4 * sw * a.s); a.sh.rotation.x = -.25; a.el.rotation.x = -.5 - .75 * h; }); legs.forEach(l => { const k = .5 * Math.max(0, sw * l.s) * q; l.L.rotation.x = -k; l.kn.rotation.x = k * 1.7; }); g.rotation.y = (o.ry || 0) + .28 * sw * q; }
    else if (o.tpose) arms.forEach(a => { a.sh.rotation.z = a.s * PI / 2; });
    phones.forEach(p => p.g(.5 + 1.6 * h)); if (o.fn) o.fn(e, P); }); return P; };
const cat = (W, o) => { const g = W.grp(o.x, o.y, o.z), c = o.c || '#e58a35'; g.scale.setScalar(o.s || 1); g.rotation.y = o.ry || 0; W.box(1.25, 1.5, 1.2, c, 0, .75, 0, { p: g, round: .5 }); const n = W.grp(0, 1.45, .15, g); W.box(1.35, 1.1, 1.15, c, 0, .4, 0, { p: n, round: .42 }); W.box(.6, .4, .3, '#f6e4cc', 0, .2, .52, { p: n, round: .15 });
  for (const s of [-1, 1]) { W.add(geo('ear', () => new THREE.ConeGeometry(.3, .5, 4)), c, s * .42, 1.06, 0, { p: n }); W.box(.16, .24, .06, '#9fe870', s * .3, .52, .58, { p: n, round: .03, em: '#9fe870', ei: 1.4 }); W.box(.34, .36, .5, '#f6e4cc', s * .34, .18, .6, { p: g, round: .16 }); if (o.phones) W.cyl(.34, .34, .24, '#18181e', s * .74, .5, 0, { p: n, r: [0, 0, PI / 2] }), W.tor(.24, .05, o.phones, s * .88, .5, 0, { p: n, r: [0, PI / 2, 0], em: o.phones, ei: 4 }); } if (o.phones) W.tor(.78, .09, o.phones, 0, .55, 0, { p: n, arc: PI });
  const tl = []; let q = W.grp(.3, .2, -.55, g); for (let i = 0; i < 6; i++) { W.box(.26, .5, .26, c, 0, .2, 0, { p: q, round: .12 }); tl.push(q); q = W.grp(0, .38, 0, q); } W.on(e => { n.rotation.x = .38 * e.h; n.rotation.z = .12 * Math.sin(e.b * PI) * e.P; tl.forEach((a, i) => { a.rotation.z = -.35 + .32 * Math.sin(e.b * PI / 2 - i * .7); a.rotation.x = -.1; }); }); return { g, n }; };

// ---------- рендер
const WD = +(new URLSearchParams(location.search).get('w') || 1080), HT = Math.round(WD * 16 / 9); const R = new THREE.WebGLRenderer({ antialias: false, preserveDrawingBuffer: true }); R.setPixelRatio(1); R.setSize(WD, HT, false); R.autoClear = false; R.outputEncoding = THREE.LinearEncoding; if ('outputColorSpace' in R) R.outputColorSpace = THREE.LinearSRGBColorSpace || 'srgb-linear'; R.toneMapping = THREE.NoToneMapping;
const HF = { type: THREE.HalfFloatType, minFilter: THREE.LinearFilter, magFilter: THREE.LinearFilter }; const MAIN = new THREE.WebGLRenderTarget(WD, HT, { ...HF, samples: 4, depthBuffer: true }); const BL = [4, 8, 16, 32].map(q => [0, 1].map(() => new THREE.WebGLRenderTarget(WD / q | 0, HT / q | 0, { ...HF, depthBuffer: false })));
const QS = new THREE.Scene(), QC = new THREE.OrthographicCamera(-1, 1, 1, -1, 0, 1), QM = new THREE.Mesh(new THREE.PlaneGeometry(2, 2)); QM.frustumCulled = false; QS.add(QM);
const pass = (fs, u) => new THREE.ShaderMaterial({ depthTest: false, depthWrite: false, uniforms: u, vertexShader: 'varying vec2 v;void main(){v=uv;gl_Position=vec4(position.xy,0.,1.);}', fragmentShader: 'varying vec2 v;' + fs });
const pD = pass(`uniform sampler2D t;uniform vec2 p;uniform float b;void main(){vec3 c=vec3(0.);for(int i=0;i<4;i++){vec2 o=vec2(float(i&1)-.5,float(i>>1)-.5)*p;vec3 q=min(texture2D(t,v+o).rgb,vec3(7.));float l=max(q.r,max(q.g,q.b));c+=b>0.?q*smoothstep(b,b+.7,l):q;}gl_FragColor=vec4(c*.25,1.);}`, { t: { value: null }, p: { value: new THREE.Vector2() }, b: { value: 0 } });
const pB = pass(`uniform sampler2D t;uniform vec2 d;void main(){vec3 c=texture2D(t,v).rgb*.227;c+=(texture2D(t,v+d*1.385).rgb+texture2D(t,v-d*1.385).rgb)*.316;c+=(texture2D(t,v+d*3.231).rgb+texture2D(t,v-d*3.231).rgb)*.0703;gl_FragColor=vec4(c,1.);}`, { t: { value: null }, d: { value: new THREE.Vector2() } });
const pC = pass(`uniform sampler2D t,b0,b1,b2,b3;uniform float rb,ca,fl,gr,sd,bl,asp;uniform vec2 ce;
float h(vec2 p){return fract(sin(dot(p,vec2(12.9898,78.233))+sd)*43758.5453);}
void main(){vec2 q=v-ce;float r=length(q*vec2(asp,1.));vec3 c=vec3(0.);float j=h(v*917.);for(int i=0;i<9;i++){float s=(float(i)+j-.5)/9.;vec2 w=ce+q*(1.-rb*s*smoothstep(.02,.5,r));float a=ca*r;c+=vec3(texture2D(t,w+q*a).r,texture2D(t,w).g,texture2D(t,w-q*a).b);}c/=9.;
c+=(texture2D(b0,v).rgb*.5+texture2D(b1,v).rgb*.6+texture2D(b2,v).rgb*.6+texture2D(b3,v).rgb*.7)*bl;c*=1.+fl;
c=(c*(2.51*c+.03))/(c*(2.43*c+.59)+.14);c=pow(clamp(c,0.,1.),vec3(1./2.2));vec2 e=v-.5;c*=1.-.55*pow(dot(e,e)*1.6,1.3);float L=dot(c,vec3(.3,.6,.1));c=mix(vec3(L),c,1.14);c+=(h(v+.37)-.5)*gr;gl_FragColor=vec4(c,1.);}`, { t: { value: MAIN.texture }, b0: { value: BL[0][0].texture }, b1: { value: BL[1][0].texture }, b2: { value: BL[2][0].texture }, b3: { value: BL[3][0].texture }, rb: { value: 0 }, ca: { value: 0 }, fl: { value: 0 }, gr: { value: .035 }, sd: { value: 0 }, bl: { value: .5 }, asp: { value: 9 / 16 }, ce: { value: new THREE.Vector2(.5, .5) } });
const quad = (m, t) => { QM.material = m; R.setRenderTarget(t); R.setScissorTest(false); R.render(QS, QC); };

let WORLDS = [], CUT = []; const cam = new THREE.PerspectiveCamera(60, 9 / 16, .03, 400);
// где камера внутри уровня: u 0..1 → путь с плавными стыками скоростей на порталах
const place = (w, u) => { const L = w.D + D0 - w.k * D0, a = 1.05 * L, c = a * w.k, u2 = u * u, u3 = u2 * u, x = (u3 - 2 * u2 + u) * a + (-2 * u3 + 3 * u2) * L + (u3 - u2) * c, s = ss(.05, .86, x / L); return new V3(w.px * s, w.py * s, D0 - x); };
const locate = b => { let bb = b; if (bb >= CUT[CUT.length - 1]) bb -= BEATS; let n = 0; while (n < WORLDS.length - 1 && bb >= CUT[n + 1]) n++; const N = CUT[n + 1] - CUT[n], q = bb - CUT[n], i = Math.floor(q), f = q - i, c = .62 * ss(.35, 1, power(b)); let u = clamp((i + mix(f, 1 - Math.pow(1 - f, 2.6), c)) / N); if (n === 0) u = .72 * u + .28 * u ** 5; return { n, u }; };
window.draw = t => { const b = (t - BEAT0) / SPB, bm = ((b % BEATS) + BEATS) % BEATS, be = bm >= 58 ? bm - BEATS : bm, { n, u } = locate(bm); const M = WORLDS.length, P = power(be), f = fr(be), K = kick(be) * Math.exp(-5 * f), I = Math.floor(be);
  const p = place(WORLDS[n], u), roll = (ss(0, .25, f) * 2 - 1) * (I % 2 ? 1 : -1) * .05 * ss(.4, 1, P) + TAU * ss(42, 46, be) + .012 * Math.sin(t / LEN * TAU * 3), ys = .02 * Math.sin(t / LEN * TAU * 4), xs = .016 * Math.sin(t / LEN * TAU * 5 + 1);
  cam.fov = 60 - 5 * K; cam.updateProjectionMatrix();
  const list = []; { const q = (n - 1 + M) % M, w = WORLDS[q]; if (p.z > 0) list.push([w, new V3(w.px, w.py, -w.D).add(p.clone().multiplyScalar(w.k))]); } let q = p.clone(); for (let i = 0; i < 4; i++) { const w = WORLDS[(n + i) % M]; list.push([w, q]); q = new V3((q.x - w.px) / w.k, (q.y - w.py) / w.k, (q.z + w.D) / w.k); }
  cam.rotation.set(ys, xs, roll, 'ZYX'); // ограничение рисования: следующий мир виден только внутри портала предыдущего
  let sc = [0, 0, WD, HT]; const scs = list.map(([w, c], i) => { const r = sc; cam.position.copy(c); cam.updateMatrixWorld(); let x0 = 1e9, y0 = 1e9, x1 = -1e9, y1 = -1e9, bad = 0; for (const [a, d] of [[-1, -1], [1, -1], [1, 1], [-1, 1]]) { const v = new V3(w.px + a * (w.hw + .3), w.py + d * (w.hh + .3), -w.D), z = v.clone().applyMatrix4(cam.matrixWorldInverse).z; if (z > -.05) bad = 1; v.project(cam); x0 = Math.min(x0, v.x); x1 = Math.max(x1, v.x); y0 = Math.min(y0, v.y); y1 = Math.max(y1, v.y); }
    if (!bad) { const X0 = Math.max(r[0], Math.floor((x0 * .5 + .5) * WD) - 2), Y0 = Math.max(r[1], Math.floor((y0 * .5 + .5) * HT) - 2), X1 = Math.min(r[0] + r[2], Math.ceil((x1 * .5 + .5) * WD) + 2), Y1 = Math.min(r[1] + r[3], Math.ceil((y1 * .5 + .5) * HT) + 2); sc = [X0, Y0, Math.max(0, X1 - X0), Math.max(0, Y1 - Y0)]; } return r; });
  R.setRenderTarget(MAIN); R.setScissorTest(false); MAIN.scissorTest = false; R.setClearColor(0x05060a, 1); R.clear();
  for (let i = list.length - 1; i >= 0; i--) { const [w, c] = list[i], s = scs[i]; if (s[2] < 1 || s[3] < 1) continue; w.upd(t, be); if (i < 3) { w.s.overrideMaterial = DEPTH; R.setRenderTarget(w.sh); R.clear(); R.render(w.s, w.sc); w.s.overrideMaterial = null; w.sm.multiplyMatrices(w.sc.projectionMatrix, w.sc.matrixWorldInverse); }
    w.u.uCam.value.copy(c); cam.position.copy(c); cam.updateMatrixWorld(); MAIN.scissorTest = true; MAIN.scissor.set(...s); R.setRenderTarget(MAIN); R.clearDepth(); R.render(w.s, cam); MAIN.scissorTest = false; }
  let src = MAIN.texture, sw = WD, sh = HT; BL.forEach(([A, B], i) => { pD.uniforms.t.value = src; pD.uniforms.p.value.set(2 / sw, 2 / sh); pD.uniforms.b.value = i ? 0 : .85; quad(pD, A); for (let k = 0; k < (i ? 1 : 1); k++) { pB.uniforms.t.value = A.texture; pB.uniforms.d.value.set(1.3 / A.width, 0); quad(pB, B); pB.uniforms.t.value = B.texture; pB.uniforms.d.value.set(0, 1.3 / A.height); quad(pB, A); } src = A.texture; sw = A.width; sh = A.height; });
  const c0 = pC.uniforms; c0.rb.value = .006 + .026 * P * P + .1 * K * P; c0.ca.value = .0025 + .014 * K * P; c0.fl.value = .28 * K * P; c0.sd.value = (Math.round(t * 60) % 97) * .137; c0.bl.value = .27 + .16 * K; quad(pC, null); return { n, u, be }; };
