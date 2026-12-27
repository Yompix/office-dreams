// Иней на стекле: перья растут от рамы к середине; rubs — где провели ладонью (x, y, z, когда)
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform sampler2D tex : filter_nearest_mipmap, repeat_disable; uniform vec4 rubs[32]; uniform float now = 0.0; uniform float pw = 1.0; uniform int view = 0;
varying vec3 w; varying vec2 q; varying flat vec2 k;
float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float ns(vec2 p) { vec2 i = floor(p), f = fract(p); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; q = UV; k = COLOR.rg; }
void fragment() {
	float e = k.y > 0.5 ? length(q) : max(abs(q.x), abs(q.y)); if (k.y > 0.5 && e > 1.0) discard;
	float n = ns(w.xy * 9.0) * 0.6 + ns(w.xy * 23.0) * 0.4, lim = e * 1.1 + n * 0.9 - 1.3 + k.x * 0.95;
	for (int i = 0; i < 32; i++) { float t = now - rubs[i].w; if (abs(rubs[i].z - w.z) < 0.2 && t < 34.0) lim -= 3.0 * (1.0 - smoothstep(20.0, 34.0, t)) * (1.0 - smoothstep(0.06, 0.085, length(w.xy - rubs[i].xy) + (n - 0.5) * 0.02)); }
	vec2 u = q * 0.5 + 0.5; if (mod(floor(w.x / 2.2), 2.0) > 0.5) u.x = 1.0 - u.x; vec4 s = texture(tex, vec2(u.x, 1.0 - u.y)); if (lim < 0.0 || s.a < 0.5) discard; // соседние окна — зеркально, чтобы узор не повторялся
	ALBEDO = vec3(s.r * 0.72 * (0.45 + 0.55 * pw) * (0.72 + 0.28 * clamp(lim, 0.0, 1.0)) + (view > 0 ? 0.12 : 0.0), s.g, 0.0); // post.gdshader ждёт тон в sRGB
}
