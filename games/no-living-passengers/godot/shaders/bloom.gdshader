// Свечение: step 0 — вырезать яркое (лампы, окна, огонь), 1 и 2 — размыть вдоль и поперёк
shader_type canvas_item;
uniform int part = 0; uniform vec2 px = vec2(0.01);
float lin(float c) { return c <= 0.04045 ? c / 12.92 : pow((c + 0.055) / 1.055, 2.4); }
void fragment() {
	if (part == 0) { vec2 s = vec2(0.0); for (int i = 0; i < 4; i++) for (int j = 0; j < 4; j++) { vec3 c = texture(TEXTURE, UV + (vec2(float(i), float(j)) - 1.5) * px).rgb; float b = smoothstep(0.98, 1.7, lin(c.r) * 2.0); s += c.b > 0.7 ? vec2(b, 0.0) : vec2(0.0, b); } COLOR = vec4(s / 16.0, 0.0, 1.0); }
	else { vec4 s = vec4(0.0); float n = 0.0; for (int i = -8; i <= 8; i++) { float x = float(i), w = exp(-x * x / 22.0) + 0.16 * exp(-abs(x) / 5.0); s += texture(TEXTURE, UV + px * x) * w; n += w; } COLOR = vec4((s / n).rgb, 1.0); }
}
