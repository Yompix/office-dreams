// Снег вокруг камеры: вся работа в вершинах, поэтому дёшево
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, skip_vertex_transform;
uniform float speed = 1.0; // погода станции: скорость, ветер вдоль поезда и крыша, под которой снега нет (z от…до)
uniform float wind = 0.5;
uniform vec2 dry = vec2(-9.0);
uniform bool fine = false; // высокая графика: хлопья круглые
void vertex() {
	float i = float(INSTANCE_ID) + 1.0, t = mod(TIME, 900.0); vec3 h = fract(sin(vec3(12.9, 78.2, 37.7) * i) * 43758.5); vec3 c = CAMERA_POSITION_WORLD;
	vec3 p = vec3(c.x - 7.0 + mod(h.x * 14.0 - t * wind * (0.7 + h.y * 0.6) - c.x, 14.0), 4.6 - mod(h.z * 4.6 + t * speed * (0.55 + h.x * 0.6), 4.6), c.z - 7.0 + mod(h.y * 14.0 + sin(t + i) * 0.15 - c.z, 14.0));
	float s = p.z < 0.12 || p.z > dry.x && p.z < dry.y ? 0.0 : (0.012 + h.y * 0.015) * smoothstep(0.7, 1.7, length(p - c)); // хлопья у самого глаза не лезут квадратами в кадр
	VERTEX = (VIEW_MATRIX * vec4(p, 1.0)).xyz + vec3(VERTEX.xy * s, 0.0); NORMAL = vec3(0.0, 0.0, 1.0);
}
void fragment() { if (fine && length(UV - 0.5) > 0.42) discard; ALBEDO = vec3(0.5, 0.0, 0.0); }
