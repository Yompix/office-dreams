class_name Punch extends Control
## Настройки в виде бланка: щёлкни по кружку, компостер пробьёт дырку.
signal done
signal changed(k: String)
static var ROWS := [["lang", "ЯЗЫК", ["Українська", "English", "Русский"]], ["snd", "ЗВУКИ", 5], ["mus", "МУЗЫКА", 5], ["voi", "ГОЛОСА", 5], ["look", "СКОРОСТЬ ОБЗОРА", 5], ["ori", "ЭКРАН", ["авто", "верт.", "гориз."]] if OS.has_feature("mobile") or not OS.has_feature("web") and OS.get_cmdline_user_args().has("--joy=1") else ["win", "ЭКРАН", ["окно", "полный"]], ["gfx", "ГРАФИКА", ["авто", "быстрая", "полная", "высокая"]], ["slow", "ХОД ВРЕМЕНИ", ["обычный", "медленный"]], ["scare", "СКРИМЕРЫ", ["тише", "обычные"]], ["jit", "ДРОЖЬ ЛИНИЙ", ["выкл.", "вкл."]], ["vib", "ВИБРАЦИЯ", ["выкл.", "вкл."]], ["big", "ТЕКСТ", ["обычный", "крупный"]], ["learn", "ОБУЧЕНИЕ", ["выкл.", "вкл."]]]
const INK := Color("#0b0e12"); const CREAM := Color("#e3d7b4"); const RED := Color("#8c2415")
var hf := 5; var fnt: Font; var mono: Font; var spots := []; var bits := []; var tool_p := Vector2.ZERO; var tool_k := 0.0; var tool_on := 0.0; var stub := 0.0; var W := 500.0; var H := 800.0; var two := false; var stub_r := Rect2(); var num := randi_range(100000, 999999)
func fit(area: Rect2) -> void:
	two = area.size.x > area.size.y; W = minf(area.size.x - 28, 900.0 if two else 520.0); hf = ceili(ROWS.size() / 2.0); var rh := (area.size.y - 150) / float(hf if two else ROWS.size()); rh = clampf(rh, 44, 74); H = 78 + rh * (hf if two else ROWS.size()) + 66; size = Vector2(W, H); position = area.position + (area.size - size) / 2; pivot_offset = Vector2(W / 2, 0); spots.clear()
	for i in ROWS.size():
		var c := i / hf if two else 0; var r := i % hf if two else i; var cw := W / (2 if two else 1); var x0 := c * cw + 18; var y := 78 + r * rh; var q: Array = ROWS[i]; var lw := 178.0 if cw > 430 else 150.0
		if q[2] is int: var st := minf(46, (cw - lw - 40) / 5.0); for n in 5: spots.append([Vector2(x0 + lw + st * (n + 0.5), y + rh / 2), q[0], n + 1, str(n + 1), rh, y, x0])
		else: var n: int = q[2].size(); if n > 2: lw -= 42.0
		if not q[2] is int:
			var n: int = q[2].size(); var st := (cw - lw - 30) / n
			if n > 2 and cw < 460: st += 7.0; lw -= 16.0
			if (n > 3 or q[0] == "lang") and mono: # четыре слова: место каждому по длине, буквы мельче ровно настолько, чтобы влезло
				lw = fnt.get_string_size(D.t(q[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 25).x + 14.0; var fs := 19; var ws := func(z: int) -> Array: return range(n).map(func(j): return 30.0 + mono.get_string_size(D.t(q[2][j]), HORIZONTAL_ALIGNMENT_LEFT, -1, z).x)
				var sum := func(z: int) -> float: return ws.call(z).reduce(func(a, b): return a + b, 0.0)
				var room := cw - lw - 44.0; while fs > 14 and sum.call(fs) + 4.0 * (n - 1) > room: fs -= 1
				var gap := minf(24.0, (room - sum.call(fs)) / (n - 1)); var xx := x0 + lw + 15
				for j in n: spots.append([Vector2(xx, y + rh / 2), q[0], j, D.t(q[2][j]), rh, y, x0, fs]); xx += ws.call(fs)[j] + gap
				continue
			for j in n: spots.append([Vector2(x0 + lw + 15 + st * j, y + rh / 2), q[0], j, D.t(q[2][j]), rh, y, x0])
	stub_r = Rect2(14, H - 60, W - 28, 50); tool_p = Vector2(W + 60, H * 0.5); queue_redraw()
func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	var ac := tool_on > 0 or bits.size() > 0; tool_on = maxf(0, tool_on - dt); for b in bits: b[1] += Vector2(0, 900) * dt; b[0] += b[1] * dt; b[2] += dt
	bits = bits.filter(func(b): return b[2] < 1.2); if ac: queue_redraw()
func _hole(p: Vector2, r: float) -> void:
	draw_circle(p + Vector2(1.5, 2), r, Color(CREAM.darkened(0.3))); var P := PackedVector2Array(); for i in 14: P.append(p + Vector2.from_angle(i * TAU / 14) * (r - (1.4 if i % 3 == 0 else 0.0)))
	draw_colored_polygon(P, INK)
func _draw() -> void:
	var P := PackedVector2Array(); var n := int(W / 18); var st := W / n; for i in n: P.append_array([Vector2(i * st + 3, 0), Vector2(i * st + st / 2, 6), Vector2((i + 1) * st - 3, 0)])
	for i in range(n, 0, -1): P.append_array([Vector2(i * st - 3, H), Vector2(i * st - st / 2, H - 6), Vector2((i - 1) * st + 3, H)])
	var sh := PackedVector2Array(); for p in P: sh.append(p + Vector2(7, 9))
	draw_colored_polygon(sh, Color(0, 0, 0, 0.55)); draw_colored_polygon(P, CREAM); P.append(P[0]); draw_polyline(P, INK, 2.0)
	for i in int(H / 7): var x := fmod(i * 97.3, W - 80); draw_line(Vector2(x + 10, i * 7 + 8), Vector2(x + 10 + fmod(i * 41.7, 60), i * 7 + 8), CREAM.darkened(0.08), 1.0)
	draw_string(fnt, Vector2(18, 46), D.t("НАСТРОЙКИ"), HORIZONTAL_ALIGNMENT_LEFT, W - 150, 36, RED); draw_string(mono, Vector2(W - 138, 40), "№%d" % num, HORIZONTAL_ALIGNMENT_RIGHT, 120, 18, INK); draw_dashed_line(Vector2(12, 66), Vector2(W - 12, 66), INK, 2.0, 8.0)
	var last := ""
	for s in spots:
		if s[1] != last: last = s[1]; for q in ROWS: if q[0] == last: draw_string(fnt, Vector2(s[6], s[5] + s[4] / 2 + 9), D.t(q[1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 25, INK); draw_line(Vector2(s[6], s[5] + s[4]), Vector2(s[6] + (W / (2 if two else 1)) - 36, s[5] + s[4]), Color(INK, 0.25), 1.0)
		var cur := val(s[1]); var p: Vector2 = s[0]; var lev: bool = (s[1] in ["snd", "mus", "voi", "look"]); var hit: bool = cur >= s[2] if lev and s[1] != "look" else cur == s[2]
		draw_arc(p, 13, 0, TAU, 20, INK, 2.0)
		if hit: _hole(p, 13)
		if lev: if not hit: draw_string(fnt, p + Vector2(-13, 8), s[3], HORIZONTAL_ALIGNMENT_CENTER, 26, 21, Color(INK, 0.7))
		if not lev: draw_string(mono, p + Vector2(19, 6), s[3], HORIZONTAL_ALIGNMENT_LEFT, -1, s[7] if s.size() > 7 else 19, INK if hit else Color(INK, 0.65))
	draw_dashed_line(Vector2(6, H - 66), Vector2(W - 6, H - 66), RED, 3.0, 9.0); draw_string(fnt, Vector2(0, H - 24), D.t("НАЗАД"), HORIZONTAL_ALIGNMENT_CENTER, W, 26, RED)
	for b in bits: draw_circle(b[0], 6, CREAM.lightened(0.2)); draw_arc(b[0], 6, 0, TAU, 10, INK, 1.0)
	if tool_on > 0: _tool(tool_p, 1.0 if tool_on > 0.16 and tool_on < 0.3 else 0.0)
func _tool(p: Vector2, k: float) -> void:  # компостер: две ручки и клюв
	var a := 0.16 * (1 - k); for s in [-1, 1]:
		var P := PackedVector2Array(); for v in [Vector2(-16, 6), Vector2(18, 4), Vector2(44, 16), Vector2(150, 34), Vector2(156, 46), Vector2(146, 52), Vector2(40, 32), Vector2(16, 20), Vector2(-16, 16)]: P.append(p + Vector2(v.x, v.y * s).rotated(a * s) * 1.1)
		draw_colored_polygon(P, Color("#71897a") if s < 0 else Color("#4f6257")); P.append(P[0]); draw_polyline(P, INK, 3.0)
	draw_circle(p + Vector2(34, 0), 8, Color("#b27b3b")); draw_arc(p + Vector2(34, 0), 8, 0, TAU, 16, INK, 3.0)
func _gui_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT): return
	if e.position.y > H - 66: Snd.fx("paper"); var t := create_tween().set_parallel(); t.tween_property(self, "position:y", position.y + 900, 0.34).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); t.tween_property(self, "rotation", 0.12, 0.34); t.chain().tween_callback(func(): rotation = 0; done.emit()); return
	var b: Array = []; var bd := 40.0
	for s in spots: var d: float = minf((s[0] as Vector2).distance_to(e.position), (s[0] as Vector2 + Vector2(40, 0)).distance_to(e.position) + 4 if not (s[1] in ["snd", "mus", "voi", "look"]) else 99.0); if d < bd: bd = d; b = s
	if b.is_empty(): return
	var v: int = b[2]; if b[1] in ["snd", "mus", "voi"] and int(D.cfg[b[1]]) == v: v -= 1
	set_v(b[1], v)
## язык хранится словом (uk, en, ru), остальное — числом; порядок языков тот же, что в D.LANGS
static func val(k: String) -> int: return maxi(0, D.LANGS.find(D.want_lang())) if k == "lang" else int(D.cfg[k])
func set_v(k: String, v: int) -> void:
	var b := []; for s in spots: if s[1] == k and s[2] == maxi(v, 0 if not k in ["snd", "mus", "voi", "look"] else 1): b = s
	if b.is_empty(): return
	tool_p = b[0]; tool_on = 0.42; await get_tree().create_timer(0.12).timeout; D.cfg[k] = D.LANGS[v] if k == "lang" else v; D.save_cfg(); Snd.apply(); Snd.fx("punch"); if D.cfg.vib and D.mob: Input.vibrate_handheld(35)
	for i in 3: bits.append([b[0], Vector2(randf_range(-90, 90), randf_range(-160, -40)), 0.0])
	if b[1] == "voi": Snd.speak(D.t("Билет?"), {"g": "f", "probe": true})
	changed.emit(b[1]); queue_redraw()
