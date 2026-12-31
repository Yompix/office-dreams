// За окном: лес и столбы бегут мимо, снег наискось
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float speed = 1.0;
uniform int view = 0; // 0 — ночь, 1 — рассвет над лесом, 2 — море
uniform float halt = 0.0; uniform float hx = 0.0; uniform float he = 0.0; uniform float ht = 0.0; // полустанок, где все смотрят: he — глаза отсвечивают, ht — головы склонились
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
	if (halt > 0.0 && view == 0) { // туман, одна лампа над перроном, и плечом к плечу чёрные фигуры: лиц нет, только глаза
		float x = w.x + hx, y = w.y; if (!fine) { x = floor(x * 220.0) / 220.0; y = floor(y * 220.0) / 220.0; }
		float lx = mod(x + 1.1, 3.4) - 1.7, s = 0.27 + 0.75 * exp(-length(vec2(lx * 0.8, y - 1.86)) * 1.9) + 0.07 * ns(vec2(x * 2.0 - TIME * 0.2, y * 5.0)); // фонари с дымкой
		if (length(vec2(lx, (y - 1.9) * 1.4)) < 0.045) s = 0.98; if (y > 1.93) s = 0.03;
		for (int r = 0; r < 3; r++) { float R = float(r), cw = 0.46 - 0.05 * (2.0 - R), xx = x * (0.72 + 0.14 * R) + R * 0.21, id = floor(xx / cw); vec2 rn = vec2(h(vec2(id, 3.0 + R)), h(vec2(id, 9.0 + R)));
			vec2 p = vec2(xx - (id + 0.5) * cw - (rn.x - 0.5) * 0.09, y - 1.56 - (rn.y - 0.45) * 0.22 + R * 0.05); float z = 0.8 + 0.12 * R; p /= z; // задние мельче и бледнее, кто-то выше всех на голову
			float an = ht * (0.45 + 0.15 * rn.x); vec2 b = p + vec2(0.0, 0.1); vec2 f = vec2(b.x * cos(an) - b.y * sin(an), b.x * sin(an) + b.y * cos(an)) - vec2(0.0, 0.1); // голова клонится от шеи
			float hd = length(f * vec2(1.5 + 0.5 * smoothstep(0.02, -0.09, f.y), 1.0)) - 0.095; if (rn.x > 0.62) hd = min(hd, length(f * vec2(1.22, 0.95) + vec2(0.0, 0.004)) - 0.108); // платок, капюшон
			if (rn.x < 0.36) hd = min(hd, min(max(abs(f.x) - 0.108, abs(f.y - 0.046 - 0.9 * f.x * f.x) - 0.009), max(abs(f.x) - 0.066 + 0.2 * max(0.0, f.y - 0.05), max(0.04 - f.y, f.y - 0.125)))); // шляпа
			float bd = max(abs(p.x) - 0.17 - 0.05 * smoothstep(-0.1, -0.6, p.y), p.y + 0.098 + 1.9 * p.x * p.x + 12.0 * p.x * p.x * p.x * p.x); bd = min(bd, max(abs(p.x) - 0.052 - 0.35 * max(0.0, -0.07 - p.y), max(p.y + 0.05, -p.y - 0.2)));
			float a = min(hd, bd); if (a < 0.0) { s = 0.075 - 0.034 * R; if (a > -0.007 && p.y > -0.19 && (f.y > 0.082 || hd > 0.012 && abs(p.x) > 0.06) && ns(vec2(p.x * 40.0, id * 7.0)) > 0.34) s = 0.5 + 0.12 * R; // снег по краю
				float lk = clamp((CAMERA_POSITION_WORLD.x - w.x) * 0.02, -0.018, 0.018); vec2 e = vec2(abs(f.x - lk) - 0.024, f.y - 0.008); float on = he * step(rn.y * 0.6 + 0.1, he) * step(0.03, fract(TIME * 0.21 + rn.x * 7.0)); s = max(s, on * (1.0 - smoothstep(0.0034, 0.0068, length(e))) * (0.65 + 0.17 * R)); } }
		c = mix(c, s * 1.9, fine ? smoothstep(0.0, 1.0, halt * 1.4 - 0.4 * ns(w.xy * 5.0)) : step(h(floor(w.xy * 60.0)), halt)); }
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
