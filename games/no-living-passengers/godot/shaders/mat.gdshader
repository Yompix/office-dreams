// Мир и люди: красный канал — тон со светом (настоящие лампы и фонарь с тенью), зелёный — узор штриха, синий — «красная краска». 4 краски раскладывает post.gdshader
shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
uniform sampler2D tex : filter_nearest_mipmap, repeat_enable;
uniform vec4 rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform float amb = 0.1;
uniform float fog = 0.04;
uniform float gain = 1.0;
uniform float jit = 0.0;
varying float fl;
void vertex() { fl = COLOR.r; }
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 uv = UV;
	if (jit > 0.0) { float q = floor(TIME * 4.0); vec2 c = floor(uv * 14.0) + q * 7.0; uv += (vec2(h2(c), h2(c + 9.0)) - 0.5) * jit; uv = clamp(uv, vec2(0.002), vec2(0.998)); }
	vec4 s = texture(tex, rect.xy + uv * rect.zw);
	if (s.a < 0.5) discard;
	float t = s.r * 1.275 * gain * exp(-max(0.0, length(VERTEX) - 2.0) * fog) * 0.5;
	ALBEDO = vec3(t, 0.0, 0.0);
	EMISSION = vec3(t * amb, s.g, s.b);
	ROUGHNESS = 1.0;
}
void light() {
	float nd = fl > 0.5 ? 0.85 : 0.3 + 0.7 * max(0.0, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += vec3(ATTENUATION * LIGHT_COLOR.r * nd * 0.75, 0.0, 0.0);
}
