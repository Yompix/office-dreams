// Человек: рисунок натянут на объёмную форму (высота и нормали из art/draw.js puff/relief). Две половины — перед и спина, поэтому сбоку видна толщина, а лампы лепят складки, щёки и нос
shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
uniform sampler2D tex : filter_nearest_mipmap, repeat_disable;
uniform sampler2D rel : filter_linear, repeat_disable;
uniform vec4 rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform bool rig = false; // тело: у каждой части своя кость (3 строки: оси + сдвиг); голова — без костей
uniform vec4 bones[63];
uniform float amb = 0.1;
uniform float fog = 0.04;
uniform float gain = 1.0;
uniform float jit = 0.0;
uniform float kilt = 0.0; // насколько колено вышло вперёд: полы пальто не протыкаются
varying flat float back;
varying vec3 ax; varying vec3 ay; varying vec3 az;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
// UV2.x — номер кости (+100 у задней половины), UV2.y — высота «255» в метрах
void vertex() {
	back = UV2.x > 99.0 ? 1.0 : 0.0; int b = int(UV2.x + 0.5 - back * 100.0) * 3;
	float h = textureLod(rel, rect.xy + UV * rect.zw, 0.0).b * UV2.y; vec3 v = VERTEX; v.z += back > 0.5 ? -min(h * 0.8, 0.13) : h;
	if (rig && b == 0) v.z += kilt * (back > 0.5 ? -0.5 : 0.85) * smoothstep(-0.72, -1.12, VERTEX.y);
	ax = vec3(1.0, 0.0, 0.0); ay = vec3(0.0, 1.0, 0.0); az = vec3(0.0, 0.0, 1.0);
	if (rig) { vec4 x = bones[b], y = bones[b + 1], z = bones[b + 2]; ax = x.xyz; ay = y.xyz; az = z.xyz; v = ax * v.x + ay * v.y + az * v.z + vec3(x.w, y.w, z.w); }
	VERTEX = v; mat3 mv = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX); ax = mv * ax; ay = mv * ay; az = mv * az;
}
void fragment() {
	vec2 uv = UV;
	if (jit > 0.0) { float q = floor(TIME * 4.0); vec2 c = floor(uv * (rig ? 40.0 : 14.0)) + q * 7.0; uv += (vec2(h2(c), h2(c + 9.0)) - 0.5) * jit; }
	if (!rig) uv = clamp(uv, vec2(0.002), vec2(0.998));
	vec4 s = texture(tex, rect.xy + uv * rect.zw);
	if (s.a < 0.5) discard;
	vec2 n = texture(rel, rect.xy + uv * rect.zw).rg * 2.0 - 1.004; float nz = sqrt(max(0.02, 1.0 - dot(n, n)));
	vec3 N = normalize(ax * n.x - ay * n.y + az * (back > 0.5 ? -nz : nz));
	float face = max(0.0, dot(N, normalize(-VERTEX)));
	float t = s.r * 1.275 * gain * exp(-max(0.0, length(VERTEX) - 2.0) * fog) * 0.5;
	if (back > 0.5) t *= 0.62;
	t *= 0.25 + 0.75 * smoothstep(0.02, 0.3, face); // край, уходящий от глаз, темнеет — форма круглая
	NORMAL = N; ALBEDO = vec3(t, 0.0, 0.0);
	EMISSION = vec3(t * amb * (0.62 + 0.38 * face), s.g, s.b);
	ROUGHNESS = 1.0;
}
void light() {
	float d = dot(NORMAL, LIGHT), nd = 0.34 + 0.95 * smoothstep(-0.45, 0.85, d);
	DIFFUSE_LIGHT += vec3(ATTENUATION * LIGHT_COLOR.r * nd * 0.75, 0.0, 0.0);
}
