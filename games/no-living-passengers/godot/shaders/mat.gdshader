// Мир и люди: красный канал — тон со светом (настоящие лампы и фонарь с тенью), зелёный — узор штриха, синий — «красная краска». 4 краски раскладывает post.gdshader
shader_type spatial;
render_mode cull_disabled, specular_disabled, ambient_light_disabled;
uniform sampler2D tex : filter_linear_mipmap_anisotropic, repeat_enable; // штрих — треугольная волна (art/draw.js pack): сглаживается, и на ходу стены не рябят
uniform vec4 rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform float amb = 0.1;
uniform float fog = 0.04;
uniform float gain = 1.0;
uniform float jit = 0.0;
varying float fl; // 1 — ровный свет (плоские листы)
varying float gl; // 1 — светится сама: окна, плафоны, огонь
void vertex() { fl = COLOR.r; gl = COLOR.r > 0.5 && COLOR.b < 0.5 ? 1.0 : 0.0; }
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
void fragment() {
	vec2 uv = UV;
	if (jit > 0.0) { float q = floor(TIME * 4.0); vec2 c = floor(uv * 14.0) + q * 7.0; uv += (vec2(h2(c), h2(c + 9.0)) - 0.5) * jit; uv = clamp(uv, vec2(0.002), vec2(0.998)); }
	vec4 s = texture(tex, rect.xy + uv * rect.zw);
	if (s.a < 0.5) discard;
	vec2 z = uv * rect.zw * vec2(textureSize(tex, 0)); float fw = max(length(dFdx(z)), length(dFdy(z))); s.g = mix(s.g, 0.5, smoothstep(1.0, 2.2, fw)); // штрих мельче точки экрана: вместо ряби — ровная краска
	float t = s.r * 1.275 * gain * exp(-max(0.0, length(VERTEX) - 2.0) * fog) * 0.5;
	ALBEDO = vec3(t, 0.0, 0.0);
	EMISSION = vec3(t * max(amb, gl * 1.7), s.g, s.b);
	ROUGHNESS = 1.0;
}
void light() {
	float nd = fl > 0.5 ? 0.85 : 0.3 + 0.7 * max(0.0, dot(NORMAL, LIGHT));
	DIFFUSE_LIGHT += vec3(ATTENUATION * LIGHT_COLOR.r * nd * 0.75 * (1.0 - gl), 0.0, 0.0);
}
