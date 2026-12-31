// Крупный план на самого себя: шинель, нож, руки (art/kill.js). Та же «тональная» запись, что у мира. В альфе слоя с кровью — когда до точки дойдёт кровь
shader_type canvas_item;
uniform sampler2D wet : filter_linear_mipmap; uniform float blood = 0.0; uniform float lit = 1.0;
uniform vec4 cut = vec4(0.0); // xy — где рана в точках листа, zw — куда идёт клинок: дальше раны он внутри, его не видно
float enc(float c) { return c <= 0.0031308 ? c * 12.92 : 1.055 * pow(c, 1.0 / 2.4) - 0.055; }
void fragment() {
	vec4 s = texture(TEXTURE, UV); if (s.a < 0.5) discard; if (cut.z != 0.0 || cut.w != 0.0) { if (dot(UV / TEXTURE_PIXEL_SIZE - cut.xy, cut.zw) > 0.0) discard; }
	if (blood > 0.0) { vec4 b = texture(wet, UV); if ((1.0 - b.a) / 0.4314 < blood) s = b; }
	COLOR = vec4(enc(s.r * 1.275 * lit * 0.5), enc(s.g), enc(s.b), 1.0);
}
