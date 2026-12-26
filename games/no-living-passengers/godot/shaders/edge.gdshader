// Контур тушью: та же сетка, чуть раздутая, видна только изнанкой — чёрная линия по силуэту. Толщина почти одинаковая на экране
shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled, ambient_light_disabled;
uniform float w = 0.0052;
void vertex() { float d = length((MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz); VERTEX += NORMAL * clamp(d, 0.45, 3.2) * w * UV.x; }
void fragment() { ALBEDO = vec3(0.0); }
