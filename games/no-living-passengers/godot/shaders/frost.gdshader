// Иней на стекле: перья растут от рамы к середине; rubs — где провели ладонью (x, y, z, когда)
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D tex : filter_linear_mipmap, repeat_disable; uniform vec4 rubs[32]; uniform float now = 0.0; uniform float pw = 1.0; uniform int view = 0; uniform vec4 hands[4]; uniform int hn = 0;
varying vec3 w; varying vec2 q; varying flat vec2 k;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ns(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
float seg(vec2 p, vec2 a, vec2 b) { vec2 d = b - a; return length(p - a - d * clamp(dot(p - a, d) / dot(d, d), 0.0, 1.0)); }
// след ладони: меньше нуля внутри. fg — пальцев, знак — левая или правая
float palm(vec2 p, float fg) { p.x *= sign(fg); int n = int(abs(fg)) - 1; float d = min(length((p + vec2(0.0, 0.008)) * vec2(1.0 + 0.25 * smoothstep(0.0, -0.05, p.y), 0.78)) - 0.032, seg(p, vec2(-0.026, -0.012), vec2(-0.078, 0.034)) - 0.0075);
	for (int i = 0; i < n; i++) { float e = (float(i) - float(n - 1) * 0.5) / float(n - 1); vec2 o = vec2(sin(e * 0.95), cos(e * 0.95)); d = min(d, seg(p, o * 0.046, o * (0.142 - 0.07 * e * e - 0.012 * step(0.4, e))) - 0.0062 - 0.0016 * step(0.0, sin(dot(p, o) * 150.0))); } return d; }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; q = UV; k = COLOR.rg; }
void fragment() {
	float e = k.y > 0.5 ? length(q) : max(abs(q.x), abs(q.y)); if (k.y > 0.5 && e > 1.0) discard;
	float n = ns(w.xy * 9.0) * 0.6 + ns(w.xy * 23.0) * 0.4, lim = e * 1.1 + n * 0.9 - 1.3 + k.x * 0.95;
	for (int i = 0; i < 32; i++) { float t = now - rubs[i].w; if (abs(rubs[i].z - w.z) < 0.2 && t < 34.0) lim -= 3.0 * (1.0 - smoothstep(20.0, 34.0, t)) * (1.0 - smoothstep(0.06, 0.085, length(w.xy - rubs[i].xy) + (n - 0.5) * 0.02)); }
	float fog_ = 0.0; for (int i = 0; i < hn; i++) { float t = now - hands[i].z; vec2 p = w.xy - hands[i].xy; if (w.z > 0.0 || t > 45.0 || dot(p, p) > 0.09) continue; float a = smoothstep(0.0, 0.5, t) * (1.0 - smoothstep(30.0, 45.0, t));
		float f = (0.9 - length(p) * 6.0 + (n - 0.5) * 0.5) * a; if (f > lim) { lim = f; fog_ = 1.0; } float d = palm(p, hands[i].w); if (d < 0.0 || abs(p.x + 0.022 * sign(p.y + 0.05)) < 0.0028 && p.y < -0.03 && p.y > -0.03 - 0.012 * t) lim = mix(lim, -1.0, step(0.25, a)); }
	vec2 u = q * 0.5 + 0.5; if (mod(floor(w.x / 2.2), 2.0) > 0.5) u.x = 1.0 - u.x; vec4 s = texture(tex, vec2(u.x, 1.0 - u.y)); if (fog_ > 0.0) s = vec4(0.24 + 0.36 * n + 0.2 * smoothstep(0.0, 0.7, lim), abs(fract((w.x * 0.8 + w.y) * 46.0 + n) * 2.0 - 1.0), 0.0, 1.0); // дыхание полупрозрачное, штрихом, а не белая клякса
 if (lim < 0.0 || s.a < 0.5) discard; // соседние окна — зеркально, чтобы узор не повторялся
	ALBEDO = vec3(s.r * 0.72 * (0.45 + 0.55 * pw) * (0.72 + 0.28 * clamp(lim, 0.0, 1.0)) + (view > 0 ? 0.12 : 0.0), s.g, 0.0); // post.gdshader ждёт тон в sRGB
}
