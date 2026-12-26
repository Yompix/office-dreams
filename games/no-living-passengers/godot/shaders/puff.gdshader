// Пар изо рта: семь клубков, выдох раз в 2,9 с
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, skip_vertex_transform;
uniform float ph = 0.0;
varying float keep;
void vertex() {
	float i = float(INSTANCE_ID), p = mod(TIME + ph, 2.9) / 1.3; keep = p < 1.0 && fract(i * 0.29) > p - 0.25 ? 1.0 : 0.0;
	float s = (2.5 + p * 9.0 * (0.5 + fract(i * 0.37) * 0.7)) * 0.00187 * keep;
	// летит изо рта вперёд, куда смотрит лицо, а клубок всегда повёрнут к камере
	vec3 c = vec3((4.0 + p * (18.0 + i * 4.0)) * 0.00187, (p * 26.0 - fract(i * 0.31) * 17.0 + 8.0) * 0.00187, 0.11 + p * 0.2);
	VERTEX = (MODELVIEW_MATRIX * vec4(c, 1.0)).xyz + vec3(VERTEX.xy * s * 2.0, 0.0); NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() { if (length(UV - 0.5) > 0.5 || keep < 0.5) discard; vec2 q = floor(FRAGCOORD.xy); if (mod(q.x + q.y, 2.0) < 1.0) discard; ALBEDO = vec3(0.45, 0.4, 0.0); }
