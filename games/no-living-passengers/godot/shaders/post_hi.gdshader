// Высокая графика: та же гравюра, но линия сглажена, под штрихом живой тон, лампы и окна светятся, в углах гуще темнота
shader_type canvas_item;
uniform vec3 p0 : source_color; uniform vec3 p1 : source_color; uniform vec3 p2 : source_color; uniform vec3 p3 : source_color; uniform vec3 p4 : source_color;
uniform float gain = 1.0; uniform float glitch = 0.0;
uniform float swim = 0.0; uniform float tun = 0.0; uniform float lid = 0.0; // как в post.gdshader
uniform sampler2D glow : filter_linear, repeat_disable; // g — свет, r — красный свет (glow_*.gdshader)
float lin(float c) { return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4); }
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float cov(float f, float a) { float d = f - a; float w = max(fwidth(d), 0.012) * 0.75; return smoothstep(-w, w, d); } // сглаженная линия штриха
vec3 ramp(float t) { return t < 0.2 ? mix(p0, p1, min(1.0, sqrt(max(t - 0.012, 0.0) / 0.2)) * 0.85) : t < 0.42 ? mix(p1, p2, (t - 0.2) / 0.22 * 0.9 - 0.0) : t < 0.8 ? mix(p2, p3, smoothstep(0.42, 0.8, t)) : p3; }
void fragment() {
	vec2 uv = UV; if (glitch > 0.0) { float b = floor(uv.y * 40.0); uv.x += (h(vec2(b, floor(TIME * 14.0))) - 0.5) * glitch * step(0.7, h(vec2(b, floor(TIME * 9.0) + 3.0))); }
	vec2 v = UV - 0.5; if (swim > 0.0) uv += swim * vec2(sin(uv.y * 5.0 + TIME * 1.7) + 0.5 * sin(uv.y * 11.0 - TIME * 1.1), 0.8 * sin(uv.x * 4.0 + TIME * 1.3)) * 0.013;
	vec3 c = texture(TEXTURE, uv).rgb; if (swim > 0.0) { vec2 o = swim * 0.034 * vec2(sin(TIME * 0.9), 0.35 * cos(TIME * 0.7)); vec3 e = texture(TEXTURE, uv + o).rgb; c = vec3(mix(c.r, e.r, 0.42), c.g, max(c.b, e.b * step(0.5, c.g))); }
	float t = lin(c.r) * 2.0 * gain * (1.0 - dot(v, v) * 0.95), f = lin(c.g), dim = 1.0;
	if (tun > 0.0) { float R = mix(1.05, -0.12, tun); dim *= 1.0 - smoothstep(R - 0.34, R, length(v * vec2(1.0, 0.94)) * 1.25); }
	if (lid > 0.0) dim *= 1.0 - smoothstep(-0.012, 0.0, abs(v.y) - (1.0 - lid) * (0.62 - v.x * v.x * 0.9) + 0.004);
	t *= dim;
	float k3 = cov(f, (0.72 - t) * 2.5 + (t > 0.72 ? -1.0 : 0.0)), k2 = cov(f, (0.5 - t) * 3.0 + (t > 0.5 ? -1.0 : 0.0)), k1 = cov(f, (0.3 - t) * 4.0 + (t > 0.3 ? -1.0 : 0.0));
	float red = smoothstep(0.3, 0.7, lin(c.b)); vec3 o = p0; o = mix(o, p1, max(k1 * smoothstep(0.07, 0.12, t), cov(0.3, f) * smoothstep(0.03, 0.06, t) * (1.0 - smoothstep(0.09, 0.13, t)) * 0.8)); o = mix(o, p2, k2 * smoothstep(0.28, 0.32, t)); o = mix(o, p3, k3 * smoothstep(0.48, 0.52, t));
	vec3 r = mix(p0, p4, mix(cov(0.55, f), 1.0, smoothstep(0.26, 0.34, t)) * smoothstep(0.03, 0.09, t)); r *= 0.62 + 0.5 * smoothstep(0.1, 0.8, t);
	vec3 base = ramp(t); o = mix(o, base, 0.34); o *= 0.9 + 0.13 * smoothstep(0.1, 1.0, t); o = mix(o, r, red);
	vec4 g = texture(glow, uv); vec3 w = mix(p3, vec3(1.0, 0.86, 0.6), 0.35); o += (w * g.g * 0.55 + p4 * g.r * 0.5) * dim * (1.0 - 0.6 * smoothstep(0.7, 1.2, t)); // свет ложится дымкой и поднимает темноту рядом
	o += (h(floor(FRAGCOORD.xy) + fract(TIME) * 61.0) - 0.5) * 0.022 * dim; // зерно бумаги, заодно прячет ступеньки градиента
	COLOR = vec4(clamp(o, 0.0, 1.0), 1.0);
}
