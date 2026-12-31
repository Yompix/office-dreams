// Человек: рисунок натянут на объёмную форму (высота и нормали из art/draw.js puff/relief). Две половины — перед и спина, поэтому сбоку видна толщина, а лампы лепят складки, щёки и нос
shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
uniform sampler2D tex : filter_linear_mipmap, repeat_disable;
uniform sampler2D rel : filter_linear, repeat_disable;
uniform vec4 rect = vec4(0.0, 0.0, 1.0, 1.0);
// спина: затылок и пальто сзади (people/*_k.png), контур тот же. kr: сдвиг и масштаб UV; kr0 — голова или пальто стоя, kr1 — пальто сидя
uniform sampler2D ktex : filter_linear_mipmap, repeat_disable;
uniform sampler2D krel : filter_linear, repeat_disable;
uniform vec4 kr0 = vec4(0.0);
uniform vec4 kr1 = vec4(0.0);
uniform bool rig = false; // тело: у каждой части своя кость (3 строки: оси + сдвиг); голова — без костей
uniform vec4 bones[84];
uniform float amb = 0.1;
uniform float fog = 0.04;
uniform float gain = 1.0;
uniform float jit = 0.0;
uniform float gloom = 0.0; uniform float rev = 0.0; uniform vec3 eyes = vec3(18.0, -6.0, 0.0); // стоит в темноте: чёрный силуэт, край в снегу, глаза отсвечивают (x — полуширина, y — высота, z — яркость; больше 1 — отсвет крупнее, чтобы его было видно издалека); rev — насколько лицо вышло на свет
uniform float kilt = 0.0; // насколько колено вышло вперёд: полы пальто не протыкаются
varying float lz; varying flat float back; varying flat vec4 kr; varying float ins;
varying vec3 ax; varying vec3 ay; varying vec3 az;
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
// UV2.x — номер кости (+100 у задней половины), UV2.y — высота «255» в метрах
void vertex() {
	back = UV2.x > 99.0 ? 1.0 : 0.0; int b = int(UV2.x + 0.5 - back * 100.0) * 3;
	kr = back < 0.5 || b > 3 ? vec4(0.0) : b == 0 ? kr0 : kr1;
	float h = (kr.z > 0.0 ? textureLod(krel, kr.xy + UV * kr.zw, 0.0).b : textureLod(rel, rect.xy + UV * rect.zw, 0.0).b) * UV2.y * step(0.01, CUSTOM0.g); ins = CUSTOM0.r; vec3 v = VERTEX;
	// в профиль человек не тоньше живого: грудь и затылок глубже, пятка короче носка
	if (rig && b >= 36 && b != 51) v.z += back > 0.5 ? h - 0.017 * smoothstep(0.0, 0.4, CUSTOM0.g) : h; // кисть: у рельефа настоящая глубина, тыл идёт следом за лицом
	else v.z += back > 0.5 ? -h * (!rig ? 1.12 : b < 4 ? 1.25 : (b == 21 || b == 27) ? mix(0.95, 0.5, smoothstep(-0.29, -0.37, VERTEX.y)) : 0.95) : rig && b < 4 ? h * 1.1 : h;
	if (rig && b == 0) v.z += kilt * mix(0.25, back > 0.5 ? -0.15 : 0.8, smoothstep(0.0, 0.75, CUSTOM0.g)) * smoothstep(-0.72, -1.12, VERTEX.y);
	lz = v.z; ax = vec3(1.0, 0.0, 0.0); ay = vec3(0.0, 1.0, 0.0); az = vec3(0.0, 0.0, 1.0);
	if (rig) { vec4 x = bones[b], y = bones[b + 1], z = bones[b + 2]; ax = x.xyz; ay = y.xyz; az = z.xyz; v = ax * v.x + ay * v.y + az * v.z + vec3(x.w, y.w, z.w); }
	VERTEX = v; mat3 mv = mat3(VIEW_MATRIX) * mat3(MODEL_MATRIX); ax = mv * ax; ay = mv * ay; az = mv * az;
}
void fragment() {
	vec2 uv = UV;
	if (jit > 0.0) { float q = floor(TIME * 4.0); vec2 c = floor(uv * (rig ? 40.0 : 14.0)) + q * 7.0; uv += (vec2(h2(c), h2(c + 9.0)) - 0.5) * jit; }
	float edge = 1.0 - smoothstep(0.3, 0.8, abs(dot(normalize(az), normalize(VERTEX)))); uv.x += ins * edge; // сбоку цвет берём чуть внутри контура: ни щели, ни чёрной полосы
	if (!rig) uv = clamp(uv, vec2(0.002), vec2(0.998));
	vec4 s = texture(tex, rect.xy + uv * rect.zw);
	if (s.a < 0.5) discard;
	vec2 n = texture(rel, rect.xy + uv * rect.zw).rg * 2.0 - 1.004;
	if (kr.z > 0.0) { vec4 k = texture(ktex, kr.xy + uv * kr.zw); if (k.a > 0.5) { s = k; n = texture(krel, kr.xy + uv * kr.zw).rg * 2.0 - 1.004; } else s.r *= 0.6; } float nz = sqrt(max(0.02, 1.0 - dot(n, n)));
	vec3 N = normalize(ax * n.x - ay * n.y + az * (back > 0.5 ? -nz : nz));
	// нормаль рисунка смотрит только вперёд или назад; там, где видна крутая грань (верх плеча, висок), берём нормаль самой сетки — иначе чёрное пятно
	vec3 V = normalize(-VERTEX), G = normalize(cross(dFdx(VERTEX), dFdy(VERTEX))); G *= sign(dot(G, V) + 1e-5); N = normalize(mix(N, G, 0.85 * (1.0 - smoothstep(0.05, 0.4, dot(N, V)))));
	float face = max(0.0, dot(N, V));
	float t = s.r * 1.275 * gain * exp(-max(0.0, length(VERTEX) - 2.0) * fog) * 0.5;
	if (back > 0.5) t *= 0.86;
	s.g = 1.0 - abs(fract(s.g * 0.5 + lz * (rig ? 80.0 : 134.0) * edge) * 2.0 - 1.0); // в профиль рисунок растянут вглубь: штрих идёт дальше по глубине, а не полосами поперёк
	t *= 0.25 + 0.75 * smoothstep(0.02, 0.3, face); // край, уходящий от глаз, темнеет — форма круглая
	float gl = 0.0, rim = 0.0;
	if (gloom > 0.0) {
		vec2 px = UV * vec2(240.0, 290.0) - vec2(120.0, 118.0); float sh = 0.03; bool fr = !rig && back < 0.5;
		if (fr) { float cut = N.x * 0.9 + N.y * 0.35 + (s.g - 0.5) * 0.25; sh += rev * smoothstep(-0.3, 0.12, cut) * (1.0 - smoothstep(38.0, 74.0, length(px - vec2(0.0, 8.0)))); // свет из вагона ложится сбоку, половина лица остаётся в черноте
			vec2 e = vec2(abs(px.x) - eyes.x, px.y - eyes.y); sh *= mix(0.1, 1.0, smoothstep(5.0, 11.0, length(e * vec2(0.8, 1.15)))); gl = (1.0 - smoothstep(1.7, 3.3, length(e) / max(eyes.z, 0.5))) * min(eyes.z, 1.0); }
		t *= mix(1.0, sh, gloom); rim = gloom * 0.3 * smoothstep(0.5, 0.15, face) * step(0.35, s.g); }
	NORMAL = N; ALBEDO = vec3(t, 0.0, 0.0);
	EMISSION = vec3(t * amb * (0.62 + 0.38 * face), s.g, gloom > 0.0 ? 0.0 : s.b); EMISSION.r = max(max(EMISSION.r, rim), gl * 0.62); if (gl > 0.3) EMISSION.g = 1.0;
	ROUGHNESS = 1.0;
}
void light() {
	float d = dot(NORMAL, LIGHT), nd = 0.34 + 0.95 * smoothstep(-0.45, 0.85, d);
	DIFFUSE_LIGHT += vec3(ATTENUATION * LIGHT_COLOR.r * nd * 0.75, 0.0, 0.0);
}
