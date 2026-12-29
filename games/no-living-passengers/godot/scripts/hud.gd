class_name Hud extends Control
## Вещи проводника вместо строк: карманные часы, эмалевая табличка станции, поручение на бумажке, ремень с запасами, талон с выговорами.
var ui: UI; var st := ""; var ck := ""; var count := false; var sec := 0.0; var tot := 1.0; var strikes := 0; var money := 0; var night := ""
var task := ""; var old := ""; var task_t := 9.0   # новое поручение: старое зачёркивается, уезжает, приезжает новое
var kit := {}; var was := {}; var pop := {}; var time := 0.0; var h := 58.0; var tk := 0.0; var task_r := Rect2(); var belt_r := Rect2(); var belt_x := 0.0; var belt_c := 78.0; var watch_r := Rect2(); var loss := 0; var loss_t := 9.0
## проверка съела время: красное «–10 с» падает от часов
func lose(n: int) -> void: loss = n; loss_t = 0.0
func info_live() -> bool: return ui.info.visible and task_t < 1.4 or was_info != ui.info.visible
var was_info := false
func _process(dt: float) -> void:
	time += dt; loss_t += dt; var live := pop.size() > 0 or info_live() or loss_t < 1.7; if ui.info.visible and task_t < 9: task_t += dt
	tk -= dt; for k in pop.keys(): pop[k] -= dt; if pop[k] <= 0: pop.erase(k)
	if live or tk <= 0: tk = 0.2; queue_redraw()
func set_task(t: String) -> void:
	if t == task: return
	if ": " in t and t.get_slice(": ", 0) == task.get_slice(": ", 0) and t.get_slice(": ", 1).is_valid_int(): task = t; return # идёт отсчёт: меняется только число
	old = task; task = t; task_t = 0.0 if old != "" else 0.9
func set_kit(d: Dictionary) -> void:
	for k in d: if was.has(k) and k != "fire" and was[k] != d[k]: pop[k] = 0.7
	kit = d; was = d.duplicate()
func set_money(n: int) -> void:
	if n != money: pop.money = 0.7
	money = n
func ff() -> float: return ui.big
func fit(t: String, f: Font, fs: int, w: float, lo := 11) -> int:
	while fs > lo and f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w: fs -= 1
	return fs
func ic(n: String, p: Vector2, s: float, c: Color) -> void: var x := Icon.t(n); if x: draw_texture_rect(x, Rect2(p, Vector2(s, s)), false, c)
static func cham(r: Rect2, k: float) -> PackedVector2Array:
	var a := r.position; var b := r.end; return PackedVector2Array([Vector2(a.x + k, a.y), Vector2(b.x - k, a.y), Vector2(b.x, a.y + k), Vector2(b.x, b.y - k), Vector2(b.x - k, b.y), Vector2(a.x + k, b.y), Vector2(a.x, b.y - k), Vector2(a.x, a.y + k)])
func plate(r: Rect2, bg: Color, ln: Color, k := 6.0, w := 2.0, sh := true) -> void:
	if sh: draw_colored_polygon(cham(Rect2(r.position + Vector2(3, 4), r.size), k), Color(0, 0, 0, 0.55))
	var P := cham(r, k); draw_colored_polygon(P, bg); P.append(P[0]); draw_polyline(P, ln, w)
func _draw() -> void:
	if not ui.bar.visible: return
	var s := ui.safe; var o := s.position; var W := s.size.x - (ui.dw() if ui.land and ui.desk_p.visible else 0.0); var z := ff()
	_watch(o + Vector2(38, 40), 27.0)
	# табличка: название и время — одна вещь
	var x := o.x + 74; var y := o.y + 16; var right := 70.0 + 78.0 + (74.0 if strikes else 0.0); var fs := int(23 * z); var cw := 0.0 if ck == "" else ui.head.get_string_size(ck, HORIZONTAL_ALIGNMENT_LEFT, -1, int(25 * z)).x + 18.0
	var mx := W - 74 - right - cw - 34; fs = fit(st, ui.head, fs, mx); var nw := ui.head.get_string_size(st, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 26; var r := Rect2(x, y, nw + cw, 38); var hot := count and sec < 30
	plate(r, UI.CREAM, UI.INK, 5.0, 2.0); draw_rect(Rect2(r.position + Vector2(4, 4), Vector2(nw - 6, 30)), UI.RED, false, 1.5); draw_string(ui.head, Vector2(x + 13, y + 19 + fs * 0.34), st, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UI.INK)
	if cw > 0: var b := Rect2(x + nw, y + 1, cw - 1, 36); draw_rect(b, UI.RED if hot and int(time * 2) % 2 == 0 else UI.INK); draw_string(ui.head, Vector2(b.position.x, y + 19 + 25 * z * 0.34), ck, HORIZONTAL_ALIGNMENT_CENTER, b.size.x, int(25 * z), UI.CREAM)
	# кошелёк
	var ex := o.x + W - 70; var mp: float = pop.get("money", 0.0); var mt := str(money); var mw := ui.head.get_string_size(mt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(23 * z)).x + 42; var m := Rect2(ex - mw - 4, y + 2, mw, 34)
	plate(m, UI.CREAM if mp > 0 and int(mp * 10) % 2 == 0 else UI.BROWN, UI.AMBER, 8.0); ic("coin", m.position + Vector2(6, 5), 24, UI.AMBER); draw_string(ui.head, m.position + Vector2(33, 17 + 23 * z * 0.34), mt, HORIZONTAL_ALIGNMENT_LEFT, -1, int(23 * z), UI.INK if mp > 0 and int(mp * 10) % 2 == 0 else UI.CREAM)
	# талон с выговорами: три кружка, пробитые — чёрные
	if strikes:
		var q := Rect2(m.position.x - 74, y + 2, 68, 34); plate(q, UI.RED, UI.INK, 4.0)
		for i in 3: var c := q.position + Vector2(14 + i * 20, 17); draw_circle(c, 7.0, UI.INK if i < strikes else Color(UI.CREAM, 0.25)); draw_arc(c, 7.5, 0, TAU, 20, UI.CREAM, 1.5)
	watch_r = Rect2(o.x + 6, o.y + 2, maxf(74.0, r.end.x - o.x), 70)
	if loss_t < 1.6: var q := Rect2(r.end.x + 8, o.y + 18 + loss_t * 14, 84, 32); UI.hud_plate(self, q, Color(UI.RED, minf(1.0, 3.2 - loss_t * 2)), UI.INK, 5.0, 2.0, false); draw_string(ui.head, Vector2(q.position.x, q.position.y + 24), D.t("–%d с") % loss, HORIZONTAL_ALIGNMENT_CENTER, 84, 23, Color(UI.CREAM, minf(1.0, 3.2 - loss_t * 2)))
	h = 66.0; was_info = ui.info.visible
	if ui.info.visible and task != "": _task(o, W)
	if ui.info.visible and kit.size(): _belt(s, W)
func _watch(c: Vector2, r: float) -> void:
	draw_circle(c + Vector2(3, 4), r + 2, Color(0, 0, 0, 0.5)); draw_rect(Rect2(c.x - 5, c.y - r - 9, 10, 9), UI.AMBER); draw_circle(c, r + 2, UI.INK); draw_circle(c, r, UI.AMBER); draw_circle(c, r - 4, UI.CREAM); var R := r - 5; var a := 0.0; var b := 0.0
	if count: # сколько осталось стоять
		var k := clampf(sec / maxf(1.0, tot), 0.0, 1.0); var P := PackedVector2Array([c]); var n := maxi(2, int(k * 40)); for i in n + 1: P.append(c + Vector2.from_angle(-PI / 2 + k * TAU * i / n) * R)
		if k > 0.01: draw_colored_polygon(P, UI.RED if sec < 30 else Color("#c98a7a"))
		a = -PI / 2 + k * TAU
	elif ":" in ck: var q := ck.split(":"); var mi := float(q[1]); a = -PI / 2 + mi / 60.0 * TAU; b = -PI / 2 + (float(q[0]) + mi / 60.0) / 12.0 * TAU
	for i in 12: var v := Vector2.from_angle(i * TAU / 12); draw_line(c + v * (R - (5 if i % 3 == 0 else 3)), c + v * R, UI.INK, 2.0 if i % 3 == 0 else 1.0)
	draw_line(c, c + Vector2.from_angle(a) * (R - 3), UI.INK, 2.5); if not count and ck != "": draw_line(c, c + Vector2.from_angle(b) * (R * 0.58), UI.INK, 3.5)
	draw_circle(c, 2.5, UI.RED)
func _lines(t: String, w: float, fs: int) -> PackedStringArray:
	var o := PackedStringArray(); var cur := ""
	for q in t.split(" "):
		var n := q if cur == "" else cur + " " + q
		if ui.F2.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w and cur != "": o.append(cur); cur = q
		else: cur = n
	if cur != "": o.append(cur)
	return o
func _task(o: Vector2, W: float) -> void:
	var done := task_t < 0.9 and old != ""; var t := old if done else task; var fs := int(16 * ff()); var w := minf(W - 40, 400.0); var L := _lines(t, w - 64, fs); var lh := fs + 5; var tw := 0.0; for q in L: tw = maxf(tw, ui.F2.get_string_size(q, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	w = tw + 54; var H := L.size() * lh + 18.0; var x := 0.0
	if done: x = -(w + 30) * pow(clampf((task_t - 0.6) / 0.3, 0, 1), 2)
	else: x = -(w + 30) * pow(1.0 - clampf((task_t - 0.9) / 0.35, 0, 1), 3)
	var y := o.y + 76; h = 76 + H + 8; task_r = Rect2(o.x + 12, y - 2, w, H + 4); draw_set_transform(Vector2(o.x + 12 + x, y), -0.008); var P := PackedVector2Array([Vector2(0, 2), Vector2(w * 0.4, 0), Vector2(w, 3), Vector2(w - 2, H - 9), Vector2(w - 13, H), Vector2(w * 0.5, H - 1), Vector2(2, H)]); var sh := PackedVector2Array(); for q in P: sh.append(q + Vector2(4, 5))
	draw_colored_polygon(sh, Color(0, 0, 0, 0.55)); draw_colored_polygon(P, UI.CREAM); P.append(P[0]); draw_polyline(P, UI.INK, 2.0); draw_colored_polygon(PackedVector2Array([Vector2(w - 2, H - 9), Vector2(w - 13, H), Vector2(w - 13, H - 10)]), UI.CREAM.darkened(0.25))
	draw_line(Vector2(34, 4), Vector2(34, H - 3), Color(UI.RED, 0.55), 1.5); draw_circle(Vector2(w - 12, 8), 4, UI.RED); draw_circle(Vector2(w - 13, 7), 1.5, UI.CREAM); draw_rect(Rect2(10, 11, 15, 15), UI.INK, false, 2.0)
	for i in L.size(): draw_string(ui.F2, Vector2(42, 9 + lh * i + fs * 0.9), L[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UI.INK)
	if done: # красный карандаш: галочка и черта
		var k := clampf(task_t / 0.18, 0, 1); draw_line(Vector2(11, 17), Vector2(11, 17) + Vector2(6, 7) * k, UI.RED, 3.5); if k >= 1: draw_line(Vector2(17, 24), Vector2(28, 7), UI.RED, 3.5)
		for i in L.size(): var e := ui.F2.get_string_size(L[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x * clampf((task_t - 0.15) / 0.25, 0, 1); draw_line(Vector2(42, 9 + lh * i + fs * 0.6), Vector2(42 + e, 7 + lh * i + fs * 0.6), UI.RED, 2.5)
	draw_set_transform(Vector2.ZERO)
## ремень: печка, уголь, чай, батарейки, замки
func _belt(s: Rect2, W: float) -> void:
	var K := ["fire", "coal", "tea", "batt", "locks"].filter(func(k): return kit.has(k)); var full := ui.pad_h > 0; var cell := minf(78.0, (W - 16) / K.size()); var w := W if full else cell * K.size() + 24; var r := Rect2(s.position.x + (0.0 if full else (W - w) / 2), s.end.y - ui.pad_h + 3 if full else s.end.y - 54, w, 48 if full else 46)
	belt_r = r
	if full: draw_rect(Rect2(0, r.position.y, size.x, r.size.y), UI.BROWN)
	else: plate(r, UI.BROWN, UI.INK, 10.0)
	for yy in [r.position.y + 5, r.end.y - 6]: # строчка по краям кожи
		var q := r.position.x + 12; while q < r.end.x - 14: draw_line(Vector2(q, yy), Vector2(q + 7, yy), Color(UI.AMBER, 0.75), 1.5); q += 12
	var x0 := r.position.x + (w - cell * K.size()) / 2; belt_x = x0; belt_c = cell; var cy := r.get_center().y; var fs := int(24 * ff())
	for i in K.size():
		var k: String = K[i]; var v: float = kit[k]; var x := x0 + i * cell; var p: float = pop.get(k, 0.0); var low := k == "fire" and v < 0.7 or k == "batt" and v < 2; var c := UI.CREAM if v > 0 or k == "fire" else Color(UI.CREAM, 0.35); if low and int(time * 2.5) % 2 == 0: c = Color("#ff5128")
		var sz := 30.0 + 10.0 * sin(minf(p, 0.5) / 0.5 * PI) if p > 0 else 30.0
		if i: draw_line(Vector2(x, cy - 12), Vector2(x, cy + 12), Color(UI.INK, 0.5), 2.0)
		ic(k, Vector2(x + cell * 0.32, cy) - Vector2(sz, sz) / 2, sz, UI.AMBER if p > 0 else c)
		if k == "fire": var g := Rect2(x + cell * 0.66, cy - 15, 10, 30); draw_rect(g, UI.INK); var f := clampf(v / 2.5, 0.0, 1.0); draw_rect(Rect2(g.position.x + 2, g.end.y - 2 - 26 * f, 6, 26 * f), Color("#ff5128") if v < 0.7 else UI.AMBER); draw_rect(g, UI.CREAM, false, 1.5)
		else: draw_string(ui.head, Vector2(x + cell * 0.58, cy + fs * 0.34), str(int(v)), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, c)
