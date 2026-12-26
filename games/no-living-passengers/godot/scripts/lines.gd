class_name Lines extends Control
## Строки меню прямо поверх сцены: выбранная выезжает, под ней проводится красный мазок.
signal picked(i: int)
var rows: Array = []; var fnt: Font; var fs := 40; var rh := 54.0; var hot := -1; var k := 0.0; var age := 0.0; var go := -1; var H := []; var head := ""
func setup(r: Array, w: float, f: int, h: float, hd := "") -> void:
	var same: bool = r.size() == rows.size() and head == hd and (r.is_empty() or r[0].t == rows[0].t); rows = r; fs = f; rh = h; head = hd; size = Vector2(w, top() + rh * r.size()); custom_minimum_size = size
	if not same: age = 0.0; go = -1; H = []; hot = -1
	while H.size() < r.size(): H.append(0.0)
	queue_redraw()
func top() -> float: return fs * 2.5 if head != "" else 0.0
func line(i: int) -> Rect2: return Rect2(0, top() + rh * i, size.x, rh)
func at(p: Vector2) -> int:
	for i in rows.size(): if line(i).has_point(p): return i
	return -1
func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	age += dt; for i in H.size(): H[i] += ((1.0 if i == hot or i == go else 0.0) - H[i]) * (1 - exp(-dt * 13))
	queue_redraw()
func _draw() -> void:
	var asc := fnt.get_ascent(fs); var th := fnt.get_height(fs); var ease_ := func(d: float) -> float: var q := clampf((age - d) / 0.42, 0, 1); return 1 - pow(1 - q, 4)
	if head != "":
		var q: float = ease_.call(0.0) * k; var hs := int(fs * 1.75); draw_string_outline(fnt, Vector2(-30 * (1 - q), fnt.get_ascent(hs)), head, HORIZONTAL_ALIGNMENT_LEFT, -1, hs, 12, Color(UI.INK, q)); draw_string(fnt, Vector2(-30 * (1 - q), fnt.get_ascent(hs)), head, HORIZONTAL_ALIGNMENT_LEFT, -1, hs, Color("#d23a22", q))
	for i in rows.size():
		var q: float = ease_.call(0.06 + 0.055 * i) * k; var h: float = H[i]; var s: String = rows[i].t; var w := fnt.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		if go >= 0 and i != go: q *= 1 - h; q *= clampf(1 - (age - 100) * 4, 0, 1) if age > 100 else 1.0
		var x := 6 - 34 * (1 - q) + 18 * h; var y := top() + rh * i + (rh - th) / 2 + asc
		if h > 0.02: # мазок кистью: рваный край, сужается к концу
			var P := PackedVector2Array(); var Q := PackedVector2Array(); var L := (w + 34) * h; var n := 14; var by := y + 1; for j in n + 1: var u := float(j) / n; var jt := sin(j * 12.9 + i * 7.1) * 1.6; var ht := fs * 0.17 * (0.5 + 0.5 * sin(minf(1, u * 3) * PI / 2)) * (1 - 0.6 * u * u); P.append(Vector2(x - 14 + L * u, by - ht + jt)); Q.append(Vector2(x - 14 + L * u - minf(5, L / n * 0.7) * (j % 2), by + ht * 0.9 + sin(j * 5.3 + i) * 1.4))
			Q.reverse(); P.append_array(Q); draw_colored_polygon(P, Color("#a92a1a", q))
		draw_string_outline(fnt, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 9, Color(UI.INK, q * 0.9)); draw_string(fnt, Vector2(x, y), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(UI.CREAM.lerp(Color.WHITE, h) if hot < 0 or h > 0.3 else UI.CREAM.darkened(0.28), q))
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion: var h := at(e.position); if h != hot: hot = h; if h >= 0: Snd.fx("tick", 0, -9)
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: hot = at(e.position)
		else: var h := at(e.position); if h >= 0 and h == hot: picked.emit(h)
