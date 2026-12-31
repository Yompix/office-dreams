// За окном: лес и столбы бегут мимо, снег наискось
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float speed = 1.0;
uniform int view = 0; // 0 — ночь, 1 — рассвет над лесом, 2 — море
uniform float halt = 0.0; uniform float hx = 0.0; // полустанок, где все смотрят
uniform bool fine = false; // высокая графика: лес и огни без крупных квадратов
varying vec3 w;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ns(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float tm = mod(TIME, 600.0) * speed; vec2 q = vec2(w.x * 42.0 + tm * 95.0, w.y * 90.0); if (!fine) q = floor(q); float gr = fine ? 700.0 : 150.0;
	float hl = 118.0 + ns(vec2(q.x * 0.035, 1.0)) * 22.0, tr = ns(vec2(q.x * 0.12, 7.0)) * 26.0;
	float c = q.y < hl ? 0.42 + 0.2 * step(0.5, fract(q.y * 0.21 + ns(q * 0.08) * 2.0)) : 0.02;
	if (q.y > hl && q.y < hl + tr && fract(q.x * 0.09) < 0.8) c = 0.2;
	if (mod(q.x, 190.0) < 3.0 && q.y < 165.0) c = 0.0;
	vec2 s0 = vec2(w.x * 42.0 + tm * 150.0, w.y * 90.0 + tm * 26.0), sn = floor(s0); if (h(sn) > 0.988 && (!fine || length(fract(s0) - 0.5) < 0.2 + 0.26 * h(sn + 5.0))) c = 0.9;
	float red = 0.0;
	if (halt > 0.0 && view == 0) { // стена станции, навес, и плечом к плечу люди в снегу; лица поворачиваются за вагоном
		float x = floor((w.x + hx) * gr) / gr, y = floor(w.y * gr) / gr, s = 0.34 - 0.05 * step(0.5, fract(y * 7.0 + ns(vec2(x * 3.0, y * 20.0)))); if (y > 1.86) s = 0.05; if (y > 1.83 && y < 1.86) s = 0.85;
		for (int r = 0; r < 2; r++) { float cw = 0.4, xx = x + float(r) * 0.2, id = floor(xx / cw); vec2 rn = vec2(h(vec2(id, 3.0 + float(r))), h(vec2(id, 9.0 + float(r)))); vec2 p = vec2(xx - (id + 0.5) * cw - (rn.x - 0.5) * 0.05, y - 1.5 - rn.y * 0.08 + float(r) * 0.07);
			float tn = r == 0 ? 0.13 : 0.06, sh = 0.175 + rn.x * 0.025; if (p.y < -0.095 - 1.3 * p.x * p.x && abs(p.x) < sh) s = p.y > -0.115 - 1.3 * p.x * p.x ? 0.9 : tn;
			if (length(p * vec2(1.25, 1.0)) < 0.088) { float lk = clamp((CAMERA_POSITION_WORLD.x - w.x) * 0.02, -0.03, 0.03); s = r == 0 ? 0.62 : 0.85; vec2 e = vec2(abs(p.x - lk) - 0.027, p.y - 0.008); if (length(e) < 0.0135) s = 0.0; if (abs(p.x - lk) < 0.018 && abs(p.y + 0.046) < 0.005) s = 0.0; }
			if (p.y > 0.042 && p.y < 0.105 + 0.03 * rn.y && abs(p.x) < 0.086) s = p.y > 0.09 + 0.03 * rn.y ? 0.95 : 0.04; }
		if (h(vec2(floor(x * 60.0), floor(w.y * 70.0 + TIME * 14.0))) > 0.985) s = 0.95;
		c = mix(c, s * 1.9, step(h(floor(w.xy * 60.0)), halt)); }
	if (view > 0) { // светило и горизонт далеко: считаем от глаз, а не от стекла
		vec3 g = (fine ? w : vec3(floor(w.x * 90.0) / 90.0, floor(w.y * 90.0) / 90.0, w.z)) - CAMERA_POSITION_WORLD; float el = g.y / length(g.xz), az = atan(g.x, abs(g.z)); float at = view == 2 ? 0.07 : 0.12; vec2 sun = vec2(az + at, el - (view == 2 ? 0.035 : 0.1));
		float band = step(0.45, fract(el * 34.0 + ns(vec2(az * 9.0 + tm * 0.02, el * 26.0)) * 2.2)); c = mix(0.8, 0.42, smoothstep(0.0, 0.3, el)) - band * 0.16 * smoothstep(0.03, 0.2, el);
		if (length(sun) < 0.06) { red = 1.0; c = 0.9; }
		if (view == 1) {
			if (q.y < hl + tr * 0.9 && !(q.y > hl && fract(q.x * 0.09) >= 0.8)) { c = q.y < hl - 6.0 ? 0.85 - 0.3 * step(0.6, ns(q * 0.06)) : 0.12; red = 0.0; }
			if (mod(q.x, 190.0) < 3.0 && q.y < 165.0) { c = 0.0; red = 0.0; }
		} else {
			if (el < 0.0) { red = 0.0; float d = 0.12 / (0.02 - el); float wv = ns(vec2(az * d * 16.0 + TIME * 0.5, d * 9.0 - TIME * 0.35)); c = 0.2 + 0.24 * step(0.6, wv); float gl = abs(az + at); if (gl < 0.05 - el * 0.25 && wv > 0.45) { c = 0.9; red = step(0.72, wv); } }
			if (el < -0.42 + ns(vec2(az * 5.0, 3.0)) * 0.12) c = 0.92; // снежный берег
			vec2 b = vec2(mod(az + TIME * 0.02, 0.9) - 0.45, el - 0.2 - sin(TIME * 0.6) * 0.012); if (abs(b.x) < 0.035 && abs(b.y - abs(sin(b.x * 60.0 + 1.57 * step(0.0, b.x))) * 0.008) < 0.0035) { c = 0.0; red = 0.0; }
		}
	}
	ALBEDO = view > 0 ? vec3(c * 1.25, clamp(ns(vec2(q.x * 0.11, q.y * 0.9 + ns(q * 0.07) * 5.0)) * 1.3 - 0.15, 0.0, 1.0), red) : vec3(c * 0.5, 0.5, 0.0);
}
