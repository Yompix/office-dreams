// Гравюра: тон → четыре краски, на переходах штрих; пятая краска — красная
shader_type canvas_item;
uniform vec3 p0 : source_color; uniform vec3 p1 : source_color; uniform vec3 p2 : source_color; uniform vec3 p3 : source_color; uniform vec3 p4 : source_color;
uniform float gain = 1.0; uniform float glitch = 0.0; uniform vec2 px = vec2(300.0, 600.0);
uniform float swim = 0.0; // плывёт в глазах: картинка качается и двоится
uniform float tun = 0.0; // темнеет по краям, 1 — темно всё
uniform float lid = 0.0; // веки, 1 — закрыты
float lin(float c) { return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4); }
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = UV; if (glitch > 0.0) { float b = floor(uv.y * 40.0); uv.x += (h(vec2(b, floor(TIME * 14.0))) - 0.5) * glitch * step(0.7, h(vec2(b, floor(TIME * 9.0) + 3.0))); }
	vec2 v = UV - 0.5; if (swim > 0.0) uv += swim * vec2(sin(uv.y * 5.0 + TIME * 1.7) + 0.5 * sin(uv.y * 11.0 - TIME * 1.1), 0.8 * sin(uv.x * 4.0 + TIME * 1.3)) * 0.013;
	vec3 c = texture(TEXTURE, uv).rgb; if (swim > 0.0) { vec2 o = swim * 0.034 * vec2(sin(TIME * 0.9), 0.35 * cos(TIME * 0.7)); vec3 e = texture(TEXTURE, uv + o).rgb; c = vec3(mix(c.r, e.r, 0.42), c.g, max(c.b, e.b * step(0.5, c.g))); }
	float t = lin(c.r) * 2.0 * gain * (1.0 - dot(v, v) * 0.85), f = lin(c.g);
	if (tun > 0.0) { float R = mix(1.05, -0.12, tun); t *= 1.0 - smoothstep(R - 0.34, R, length(v * vec2(1.0, 0.94)) * 1.25); }
	if (lid > 0.0) t *= step(abs(v.y), (1.0 - lid) * (0.62 - v.x * v.x * 0.9) - 0.004);
	int i = t > 0.72 ? 3 : t > 0.5 ? (f < (0.72 - t) * 2.5 ? 2 : 3) : t > 0.3 ? (f < (0.5 - t) * 3.0 ? 1 : 2) : t > 0.1 ? (f < (0.3 - t) * 4.0 ? 0 : 1) : (t > 0.05 && f < 0.2 ? 1 : 0);
	vec3 o; if (lin(c.b) > 0.5) o = i > 1 ? p4 : i > 0 && t > 0.1 ? (f < 0.55 ? p4 : p0) : p0; else o = i == 3 ? p3 : i == 2 ? p2 : i == 1 ? p1 : p0;
	COLOR = vec4(o, 1.0);
}
