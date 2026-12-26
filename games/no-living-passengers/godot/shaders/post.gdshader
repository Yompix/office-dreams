// Гравюра: тон → четыре краски, на переходах штрих; пятая краска — красная
shader_type canvas_item;
uniform vec3 p0 : source_color; uniform vec3 p1 : source_color; uniform vec3 p2 : source_color; uniform vec3 p3 : source_color; uniform vec3 p4 : source_color;
uniform float gain = 1.0; uniform float glitch = 0.0; uniform vec2 px = vec2(300.0, 600.0);
float lin(float c) { return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4); }
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 uv = UV; if (glitch > 0.0) { float b = floor(uv.y * 40.0); uv.x += (h(vec2(b, floor(TIME * 14.0))) - 0.5) * glitch * step(0.7, h(vec2(b, floor(TIME * 9.0) + 3.0))); }
	vec3 c = texture(TEXTURE, uv).rgb; vec2 v = UV - 0.5; float t = lin(c.r) * 2.0 * gain * (1.0 - dot(v, v) * 0.85), f = lin(c.g);
	int i = t > 0.72 ? 3 : t > 0.5 ? (f < (0.72 - t) * 2.5 ? 2 : 3) : t > 0.3 ? (f < (0.5 - t) * 3.0 ? 1 : 2) : t > 0.1 ? (f < (0.3 - t) * 4.0 ? 0 : 1) : (t > 0.05 && f < 0.2 ? 1 : 0);
	vec3 o; if (lin(c.b) > 0.5) o = i > 1 ? p4 : i > 0 ? (f < 0.55 ? p4 : p0) : p0; else o = i == 3 ? p3 : i == 2 ? p2 : i == 1 ? p1 : p0;
	COLOR = vec4(o, 1.0);
}
