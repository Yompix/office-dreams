// Море в концовке: набегает на песок, тянет за собой пену, вдали блестит под солнцем. Тон — красный канал, узор штриха — зелёный, красная краска — синий
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
varying vec3 w;
float h1(float x) { return fract(sin(x * 127.1) * 43758.5); }
float n1(float x) { float i = floor(x), f = fract(x); return mix(h1(i), h1(i + 1.0), f * f * (3.0 - 2.0 * f)); }
void vertex() { w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float t = mod(TIME, 1200.0), d = w.z;
	float edge = 8.9 + sin(t * 0.62) * 0.75 + n1(w.x * 0.55 + 3.0) * 0.8 + n1(w.x * 1.9 + t * 0.12) * 0.28; // кромка дышит
	if (d < edge) discard;
	float far = clamp((d - 9.0) / 50.0, 0.0, 1.0), tone = mix(0.5, 0.66, far);
	float roll = fract((d - n1(w.x * 0.22) * 2.6 + t * 0.55) / 4.2), k = 1.0 - smoothstep(12.0, 34.0, d); // валы идут к берегу
	tone = mix(tone, roll < 0.16 ? 0.95 : roll < 0.36 ? 0.24 : tone, k * step(0.32, n1(w.x * 0.33 + floor((d + t * 0.55) / 4.2) * 7.0)));
	float dash = step(0.62, n1(w.x * mix(1.7, 0.35, far) + floor(d / mix(0.35, 1.6, far)) * 13.7 + t * 0.35)); tone = mix(tone, 0.92, dash * mix(0.35, 0.8, far));
	float foam = d - edge; if (foam < 0.13 + n1(w.x * 3.0 + t * 0.4) * 0.12) tone = 1.05; else if (foam < 0.7 && n1(w.x * 4.0 - t * 0.2) + n1(d * 6.0 + t * 0.5) > 1.15) tone = 0.95;
	float path = abs(w.x - 6.0) - (1.0 + d * 0.055); float red = d > 15.0 && path < 0.0 && dash > 0.5 ? 1.0 : 0.0; // дорожка от солнца
	ALBEDO = vec3(tone * 0.5, fract(w.x * 0.9 + d * 3.1), red);
}
