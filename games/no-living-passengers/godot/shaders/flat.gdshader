// То же для плоских картинок в интерфейсе. mode 0 — тон/штрих (рука, голова), mode 1 — готовые номера красок (крупный план)
shader_type canvas_item;
uniform vec3 p0 : source_color; uniform vec3 p1 : source_color; uniform vec3 p2 : source_color; uniform vec3 p3 : source_color; uniform vec3 p4 : source_color;
uniform vec3 q0 : source_color; uniform vec3 q1 : source_color; uniform vec3 q2 : source_color; uniform vec3 q3 : source_color;
uniform float lit = 1.0; uniform int mode = 0;
void fragment() {
	vec4 s = texture(TEXTURE, UV); if (s.a < 0.5) discard; vec3 o;
	if (mode == 1) { int i = int(s.r * 255.0 / 50.0 + 0.5); bool w = s.g > 0.5; o = i == 4 ? p4 : i == 3 ? (w ? q3 : p3) : i == 2 ? (w ? q2 : p2) : i == 1 ? (w ? q1 : p1) : (w ? q0 : p0); }
	else { float t = s.r * 1.275 * lit, f = s.g; int i = t > 0.72 ? 3 : t > 0.5 ? (f < (0.72 - t) * 2.5 ? 2 : 3) : t > 0.3 ? (f < (0.5 - t) * 3.0 ? 1 : 2) : t > 0.1 ? (f < (0.3 - t) * 4.0 ? 0 : 1) : (t > 0.05 && f < 0.2 ? 1 : 0);
		if (s.b > 0.5) o = i > 1 ? p4 : i > 0 ? (f < 0.55 ? p4 : p0) : p0; else o = i == 3 ? p3 : i == 2 ? p2 : i == 1 ? p1 : p0; }
	COLOR = vec4(o, 1.0);
}
