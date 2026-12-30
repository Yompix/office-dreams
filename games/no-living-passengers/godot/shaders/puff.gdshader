// Пар изо рта: десять клубков, выдох раз в 2,9 с. Светлый, чтобы читался на тёмном пальто и ночном небе: по нему отличают живых
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, skip_vertex_transform;
uniform float ph = 0.0;
varying float keep;
void vertex() {
	float i = float(INSTANCE_ID), a = fract(i * 0.618), b = fract(i * 0.381 + 0.2), p = (mod(TIME + ph, 2.9) - a * 0.45) / 1.5; keep = p > 0.0 && p < 1.0 ? 1.0 - p : 0.0;
	float s = (2.6 + p * 19.0 * (0.55 + b * 0.6)) * 0.00187 * step(0.001, keep), o = sqrt(max(p, 0.0));
	// летит изо рта вперёд, вбок и вверх, а клубок всегда повёрнут к камере
	vec3 c = vec3((1.0 + o * (24.0 + a * 74.0)) * 0.00187, (o * (b * 30.0 - 12.0) + p * 14.0 - 6.0) * 0.00187, 0.115 + o * 0.16);
	VERTEX = (MODELVIEW_MATRIX * vec4(c, 1.0)).xyz + vec3(VERTEX.xy * s * 2.0, 0.0); NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() {
	float r = length(UV - 0.5) * 2.0; if (keep <= 0.0 || r > 1.0) discard;
	vec2 q = floor(FRAGCOORD.xy); float d = fract(q.x * 0.5 + q.y * 0.25) + fract(q.y * 0.5) * 0.5; // редеет точками, как штрих
	if (d > (1.25 - r * 0.75) * min(1.0, keep * 2.2)) discard; ALBEDO = vec3(0.68, 0.3, 0.0);
}
