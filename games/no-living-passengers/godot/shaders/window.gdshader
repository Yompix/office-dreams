// За окном: лес и столбы бегут мимо, снег наискось
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float speed = 1.0;
varying vec3 w;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ns(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float tm = mod(TIME, 600.0) * speed; vec2 q = floor(vec2(w.x * 42.0 + tm * 95.0, w.y * 90.0));
	float hl = 118.0 + ns(vec2(q.x * 0.035, 1.0)) * 22.0, tr = ns(vec2(q.x * 0.12, 7.0)) * 26.0;
	float c = q.y < hl ? 0.42 + 0.2 * step(0.5, fract(q.y * 0.21 + ns(q * 0.08) * 2.0)) : 0.02;
	if (q.y > hl && q.y < hl + tr && fract(q.x * 0.09) < 0.8) c = 0.2;
	if (mod(q.x, 190.0) < 3.0 && q.y < 165.0) c = 0.0;
	vec2 sn = floor(vec2(w.x * 42.0 + tm * 150.0, w.y * 90.0 + tm * 26.0)); if (h(sn) > 0.988) c = 0.9;
	ALBEDO = vec3(c * 0.5, 0.5, 0.0);
}
