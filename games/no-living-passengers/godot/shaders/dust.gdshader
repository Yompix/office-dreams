// Пылинки в вагоне: видны только там, где на них падает свет
shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled, shadows_disabled, skip_vertex_transform;
uniform float hall = 16.0; // длина комнаты
varying float a;
void vertex() {
	float i = float(INSTANCE_ID); vec3 r = fract(vec3(i * 0.7548, i * 0.5698, i * 0.4142)), c = CAMERA_POSITION_WORLD;
	vec3 p = vec3(r.x * 7.0 + TIME * (0.012 + 0.03 * r.y), r.y * 2.3 + sin(TIME * 0.21 + i) * 0.1 - TIME * 0.012 * r.z, r.z * 3.4 + sin(TIME * 0.17 + i * 1.7) * 0.12);
	p.x = c.x - 3.5 + mod(p.x - c.x, 7.0); p.y = 0.05 + mod(p.y, 2.3); p.z = mod(p.z, 3.4); // облако ходит вместе с нами
	vec4 q = VIEW_MATRIX * vec4(p, 1.0); float s = 0.0010 + 0.0014 * r.y; a = smoothstep(0.35, 0.8, -q.z) * (1.0 - smoothstep(2.4, 3.5, -q.z)); VERTEX = q.xyz + vec3(VERTEX.xy * s * step(0.01, a), 0.0); NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() { if (length(UV - 0.5) > 0.5 || a < 0.05) discard; ALBEDO = vec3(0.34 * a, 0.0, 0.0); EMISSION = vec3(0.02, 1.0, 0.0); ROUGHNESS = 1.0; }
void light() { DIFFUSE_LIGHT += vec3(ATTENUATION * LIGHT_COLOR.r * 0.8, 0.0, 0.0); }
