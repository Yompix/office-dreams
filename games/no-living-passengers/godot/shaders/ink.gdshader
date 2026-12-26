// Переход: рисунок зарастает штрихом от краёв к середине, как гравюра. k: 0 — чисто, 1 — всё в туши
shader_type canvas_item;
uniform float k = 0.0; uniform vec2 px = vec2(1120.0, 630.0); uniform vec4 ink : source_color = vec4(0.043, 0.055, 0.071, 1.0);
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
float band(vec2 p, float a, float gap, float w) { // один слой штрихов: w — толщина 0…1, концы рваные
	vec2 d = vec2(cos(a), sin(a)); float u = dot(p, vec2(-d.y, d.x)) / gap, v = dot(p, d); float n = floor(u);
	float j = h(vec2(n, floor(v / 46.0 + h(vec2(n, 3.0)) * 9.0))); return step(abs(fract(u) - 0.5) * 2.0, w * 1.45 - j * 0.42 * (1.0 - w));
}
void fragment() {
	vec2 p = floor(UV * px / 2.0) * 2.0; vec2 c = (p - px * 0.5) / px; float d = 1.0 - clamp(length(c) * 1.35, 0.0, 1.0);
	float q = clamp(k * 1.75 - d * 0.75, 0.0, 1.0); float a = band(p, -0.62, 15.0, smoothstep(0.0, 0.75, q)); a = max(a, band(p, 0.5, 19.0, smoothstep(0.35, 0.95, q)));
	COLOR = vec4(ink.rgb, max(a, step(0.995, q)) * step(0.001, k));
}
