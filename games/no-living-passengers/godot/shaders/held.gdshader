// Рука с фонарём или стаканом: та же «тональная» запись, что и у мира
shader_type canvas_item;
uniform float lit = 1.0; uniform bool fine = false;
float enc(float c) { return c <= 0.0031308 ? c * 12.92 : 1.055 * pow(c, 1.0 / 2.4) - 0.055; }
void fragment() { vec4 s = texture(TEXTURE, UV); if (s.a < (fine ? 0.02 : 0.5)) discard; if (fine) s.rgb /= s.a; COLOR = vec4(enc(s.r * 1.275 * lit * 0.5), enc(s.g), enc(s.b), fine ? smoothstep(0.35, 0.65, s.a) : 1.0); }
