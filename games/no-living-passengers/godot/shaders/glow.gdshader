// Снег, пар изо рта, метки: тон без света
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;
uniform float tone = 0.9;
uniform float red = 0.0;
void fragment() { if (length(UV - 0.5) > 0.5) discard; ALBEDO = vec3(tone * 0.5, 0.0, red); }
