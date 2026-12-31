class_name Route extends Control
## Карта Эйсмара: где идёт поезд. Рисуется тушью сама; паровозик едет от прошлой станции к нынешней. Стилле на карте нет, пока поезд там не встанет.
const K := Color("#171310"); const R := Color("#b3271a"); const PAPER := Color("#e3d7b4"); const W := 520.0; const H := 236.0
const P := [Vector2(48, 96), Vector2(142, 62), Vector2(226, 118), Vector2(318, 82), Vector2(392, 138), Vector2(427, 190)] # Винтерхольм, Гельт, Тальвальд, Переезд, Зюдпорт, Море
const ST := Vector2(322, 184) # Стилле: в стороне от линии
var n := 0; var k := 0.0; var names := []; var font: Font; var big := 1.0
func _init(night: int, stations: Array, route: Array, f: Font, b := 1.0) -> void:
	n = clampi(night, 0, 6); font = f; big = b; names = [stations[0]] + route.slice(0, 5) + [stations[4]]; mouse_filter = MOUSE_FILTER_IGNORE; custom_minimum_size = Vector2(300, 300 * H / W); size_flags_horizontal = SIZE_EXPAND_FILL
	resized.connect(func() -> void: custom_minimum_size.y = size.x * H / W)
func _ready() -> void:
	if n == 0: k = 1.0; return
	var tw := create_tween(); tw.tween_interval(0.45); tw.tween_method(func(x: float) -> void: k = x; queue_redraw(), 0.0, 1.0, 1.7).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
static func leg(a: Vector2, b: Vector2) -> PackedVector2Array: # перегон: плавная дуга
	var o := PackedVector2Array(); var d := b - a; var c := Vector2(d.x * 0.45, 0)
	for i in 17: o.append(a.bezier_interpolate(a + c, b - c, b, i / 16.0))
	return o
func _word(t: String, at: Vector2, sz: int, c: Color, al := 0) -> void: # al: 0 по центру, 1 вправо от точки, -1 влево
	var w := font.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz).x; var x := at.x - (w / 2 if al == 0 else (w if al < 0 else 0.0)); x = clampf(x, 9, W - w - 9)
	draw_string_outline(font, Vector2(x, at.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, 6, PAPER); draw_string(font, Vector2(x, at.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, sz, c)
func _rail(L: PackedVector2Array, c: Color, w: float) -> void:
	draw_polyline(L, c, w, true)
	for i in range(1, L.size() - 1): var d := (L[i + 1] - L[i - 1]).normalized().orthogonal() * 4.0; draw_line(L[i] - d, L[i] + d, c, 1.4, true)
func _hill(p: Vector2, s: float) -> void: # гора со штриховкой в тени
	draw_polyline(PackedVector2Array([p + Vector2(-s, s * 0.8), p + Vector2(-s * 0.35, -s * 0.2), p + Vector2(0, -s), p + Vector2(s * 0.5, -s * 0.1), p + Vector2(s, s * 0.8)]), K, 1.8, true)
	for i in 5: var q := i / 5.0; var a := p + Vector2(s * q * 0.95, -s + s * 1.75 * q); draw_line(a, a + Vector2(-s * 0.12, s * (0.75 - q * 0.45)), K, 1.2, true)
func _fir(p: Vector2, s: float) -> void:
	draw_line(p, p + Vector2(0, -s * 2.2), K, 1.4, true)
	for i in 4: var y := -s * 0.4 - i * s * 0.5; var w := s * (0.8 - i * 0.18); draw_line(p + Vector2(0, y - s * 0.25), p + Vector2(-w, y + s * 0.15), K, 1.5, true); draw_line(p + Vector2(0, y - s * 0.25), p + Vector2(w, y + s * 0.15), K, 1.5, true)
func _home(p: Vector2, s: float) -> void:
	draw_rect(Rect2(p.x - s, p.y - s, s * 2, s), K, false, 1.6); draw_colored_polygon(PackedVector2Array([p + Vector2(-s * 1.25, -s), p + Vector2(0, -s * 1.9), p + Vector2(s * 1.25, -s)]), K); draw_rect(Rect2(p.x - 1.5, p.y - s * 0.65, 3, 3), R)
func _draw() -> void:
	var s := size.x / W; draw_set_transform(Vector2.ZERO, 0, Vector2(s, s)); var rn := RandomNumberGenerator.new(); rn.seed = 613
	draw_rect(Rect2(1, 1, W - 2, H - 2), K, false, 2.0); draw_rect(Rect2(5, 5, W - 10, H - 10), K, false, 1.0)
	var C := PackedVector2Array(); for i in 13: C.append(Vector2(505 - i * 7.5 - sin(i * 1.7) * 7, 6 + i * 18.6)) # берег
	draw_polyline(C, K, 2.2, true)
	for i in 34: # волны
		var y := 14.0 + i * 6.4; var sx := 505 - (y - 6) / 18.6 * 7.5 + 13 + rn.randf() * 12
		while sx < W - 14: var l := minf(rn.randf_range(6, 26), W - 8 - sx); draw_line(Vector2(sx, y), Vector2(sx + l, y), K, 1.0, true); sx += l + rn.randf_range(5, 16)
	for i in 70: var q := Vector2(rn.randf_range(12, 400), rn.randf_range(12, H - 12)); draw_line(q, q + Vector2(rn.randf_range(3, 9), 0), Color(K, 0.28), 1.0) # снег лежит
	for v: Vector3 in [Vector3(186, 42, 15), Vector3(210, 34, 20), Vector3(240, 40, 16), Vector3(262, 44, 11)]: _hill(Vector2(v.x, v.y), v.z)
	for v: Vector2 in [Vector2(168, 178), Vector2(184, 188), Vector2(203, 180), Vector2(221, 190), Vector2(240, 180), Vector2(256, 190), Vector2(196, 204), Vector2(236, 206)]: _fir(v, 8)
	for v: Vector2 in [Vector2(28, 82), Vector2(46, 80), Vector2(66, 84)]: _home(v, 7)
	for v: Vector2 in [Vector2(382, 164), Vector2(400, 168)]: _home(v, 6)
	_word({"ru": "ЭЙСМАР", "uk": "ЕЙСМАР"}.get(D.lang, "EISMAR"), Vector2(74, 214), 24, K); draw_line(Vector2(24, 219), Vector2(124, 219), R, 2.0)
	var on := n if n < 4 else 3 if n == 4 else 4; var L := []; for i in 5: L.append(leg(P[i], P[i + 1]))
	for i in 5: _rail(L[i], K if i < on or i == on and n < 4 else Color(K, 0.55), 2.0)
	var way: PackedVector2Array = leg(P[3], ST) if n == 4 else leg(ST, P[4]) if n == 5 else L[4].slice(0, 6) if n == 6 else (L[n - 1] if n else PackedVector2Array([P[0], P[0]])); var m := way.size() - 1; var f := k * m; var j := mini(int(f), m - 1); var at := way[j].lerp(way[j + 1], f - j)
	for i in (3 if n >= 4 else n - 1): draw_polyline(L[i], R, 3.4, true)
	if n > 4: draw_polyline(leg(P[3], ST), R, 3.0, true)
	if n == 6: draw_polyline(leg(ST, P[4]), R, 3.4, true)
	var done := way.slice(0, j + 1); done.append(at)
	if n == 4: # этой ветки на карте не было: её процарапали
		for i in done.size() - 1: draw_line(done[i] + Vector2(rn.randf_range(-2, 2), rn.randf_range(-2, 2)), done[i + 1] + Vector2(rn.randf_range(-2, 2), rn.randf_range(-2, 2)), R, 3.0, true)
	elif done[0] != at: draw_polyline(done, R, 3.4, true)
	var sz := int(20 * minf(big, 1.15)); var off := [Vector2(8, 27), Vector2(-22, -28), Vector2(0, 28), Vector2(16, -28), Vector2(14, -14), Vector2(40, 6)]
	for i in 6:
		var here := i == n and n < 4 or i == 4 and n > 4; draw_circle(P[i], 7.0 if here else 5.0, K); draw_circle(P[i], 4.4 if here else 2.8, R if i <= on else PAPER)
		_word(names[i], P[i] + (off[i] if i != 4 or n < 5 else Vector2(-6, 40)), sz, R if here else K)
	if n > 4: draw_circle(ST, 4.0, R); _word(names[6], ST + Vector2(0, 26), sz - 3, Color(K, 0.7))
	if n == 4 and k > 0.97:
		for i in 5: var a := i * 1.3; draw_line(ST + Vector2.from_angle(a) * 9, ST - Vector2.from_angle(a + 0.4) * 9, R, 2.2, true)
		_word(names[6], ST + Vector2(0, 32), sz + 5, R)
	if n: # паровозик
		var dv := way[j + 1] - way[j]; var an: float = dv.angle() if dv.length() > 0.1 else 0.0; draw_set_transform(at * s, an, Vector2(s, s) * 1.15); draw_rect(Rect2(-12, -17, 9, 11), K); draw_rect(Rect2(-4, -13, 14, 7), K); draw_rect(Rect2(5, -19, 4, 7), K); draw_rect(Rect2(-10, -15, 4, 4), PAPER)
		for x: float in [-8.0, 0.0, 7.0]: draw_circle(Vector2(x, -4.5), 3.2, K)
		draw_set_transform(Vector2.ZERO)
