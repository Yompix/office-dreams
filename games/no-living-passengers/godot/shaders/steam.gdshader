// Пар над стаканом у самых глаз: две-три струйки, поднимаются, вьются и редеют штрихом
shader_type canvas_item;
uniform float k = 0.0; uniform float blow = 0.0; // сколько пара; дуют — струйки сносит от нас
float n1(float x) { float i = floor(x), f = fract(x); f = f * f * (3.0 - 2.0 * f); return mix(fract(sin(i * 127.1) * 43758.5), fract(sin((i + 1.0) * 127.1) * 43758.5), f); }
void fragment() {
	float h = 1.0 - UV.y, a = 0.0; vec2 q = floor(FRAGCOORD.xy);
	for (int i = 0; i < 3; i++) { float f = float(i); float c = 0.5 + (f - 1.0) * 0.16 + (n1(h * 2.6 - TIME * 0.75 + f * 9.0) - 0.5) * (0.12 + h * 0.7) + blow * h * (0.35 + 0.2 * f); float w = 0.018 + h * 0.075 * (0.6 + n1(f * 5.0 + TIME * 0.4)); a = max(a, (1.0 - smoothstep(w * 0.3, w, abs(UV.x - c))) * (0.35 + 0.75 * n1(h * 5.0 - TIME * 1.6 + f * 4.0))); }
	a *= min(1.0, k * 2.5) * smoothstep(0.0, 0.06, h) * (1.0 - smoothstep(0.3 * k, max(k, 0.02), h)); float d = fract(q.x * 0.5 + q.y * 0.25) + fract(q.y * 0.5) * 0.5;
	if (a < 0.12 + d * 0.62) discard; COLOR = vec4(0.72, 0.35, 0.0, 1.0);
}
