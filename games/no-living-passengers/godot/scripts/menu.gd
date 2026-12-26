class_name Menu extends Control
## Меню — вокзальное табло поверх живого перрона; настройки — билет под компостер; концовки — стопка билетов.
const BRD := ["main", "pause", "sure"]  # экраны-табло
const ENDS := ["sea", "keeper", "fake", "loop", "fired", "knock", "empty"]
var game: Node
var mode := ""
var title_f: Flap; var list_f: Flap; var punch: Punch; var shelf: ScrollContainer; var dim: ColorRect; var foot: Label; var fnt: Font; var mono: Font; var glt := 9.0; var ids := []; var lock := false; var from := "main"
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; fnt = game.ui.head; mono = game.ui.F2; dim = ColorRect.new(); dim.color = Color(0.03, 0.03, 0.04, 0.5); dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT); add_child(dim)
	title_f = Flap.new(); list_f = Flap.new(); for f: Flap in [title_f, list_f]: f.fnt = fnt; add_child(f)
	list_f.picked.connect(_pick); foot = Label.new(); foot.add_theme_font_override("font", mono); foot.add_theme_font_size_override("font_size", 15); foot.add_theme_color_override("font_color", UI.CREAM); foot.add_theme_constant_override("outline_size", 7); foot.add_theme_color_override("font_outline_color", UI.INK); foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; foot.mouse_filter = MOUSE_FILTER_IGNORE; add_child(foot)
	punch = Punch.new(); punch.fnt = fnt; punch.mono = mono; add_child(punch); punch.done.connect(func(): open(from)); punch.changed.connect(_changed); shelf = ScrollContainer.new(); shelf.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; shelf.theme = game.ui.theme; add_child(shelf); visible = false
func _changed(k: String) -> void:
	if k == "win": Pc.window()
	if k == "ori": game.apply_ori(); game.fit()
	if k == "big": game.ui.rescale(1.18 if D.cfg.big else 1.0)
func open(m: String) -> void:
	mode = m; lock = false; visible = true; var brd := m in BRD; if m in ["main", "pause"]: from = m
	if m == "pause": get_tree().paused = true
	elif m == "main": get_tree().paused = false
	list_f.visible = brd; title_f.visible = brd; foot.visible = brd; punch.visible = m == "set"; shelf.visible = m in ["ends", "about"]; dim.color.a = 0.72 if m in ["pause", "ends", "set", "about"] else 0.12; if m == "ends": _ends()
	if m == "about": _about()
	fit()
func close() -> void: visible = false; mode = ""; get_tree().paused = false
func back() -> void:
	if mode in ["set", "ends", "about"]: open(from)
	elif mode == "pause": close()
	elif mode == "sure": open("main")
	elif mode == "main" and not D.web: get_tree().quit()
func rows() -> Array:
	var R := []; var sv: Variant = D.load_k("save"); var e: Variant = D.load_k("ends"); var n: int = e.size() if e is Dictionary else 0
	if mode == "pause": return [{"t": "Продолжить", "id": "resume"}, {"t": "Журнал", "id": "book"}, {"t": "Настройки", "id": "set"}, {"t": "Выйти в меню", "id": "quit"}]
	if mode == "sure": return [{"t": "Да, начать", "id": "wipe"}, {"t": "Нет, назад", "id": "back"}]
	var ck: Variant = D.load_k("chk")
	if sv is Dictionary and int(sv.get("night", 9)) < 5: R.append({"t": "Продолжить", "id": "cont"})
	elif ck is Dictionary and int(ck.get("night", 9)) < 5: R.append({"t": "Повторить ночь %d" % (int(ck.night) + 1), "id": "retry"})
	R.append({"t": "Новая игра", "id": "new"}); R.append({"t": "Настройки", "id": "set"}); R.append({"t": "Концовки %d из 7" % n, "id": "ends"}); R.append({"t": "Об игре", "id": "about"}); if not D.mob and not D.web: R.append({"t": "Выход", "id": "exit"})
	return R
func fit() -> void:
	if list_f == null or not visible: return
	var s: Rect2 = game.ui.safe; var land: bool = s.size.x > s.size.y; var R := rows()
	if mode in BRD:
		var tt := [{"t": "No"}, {"t": "Living", "red": true}, {"t": "Passengers"}] if mode == "main" else [{"t": "Начать"}, {"t": "новую", "red": true}, {"t": "игру?"}] if mode == "sure" else [{"t": "Пауза", "red": true}]
		if land:
			var z := clampf(s.size.x / 960.0, 1.0, 1.3); title_f.setup(tt, 10, 40 * z, 66 * z); title_f.position = s.position + Vector2(34, (s.size.y - title_f.size.y) / 2 - 14); var cw := minf(29 * z, (s.size.x - title_f.size.x - 110) / 16.0); list_f.setup(R, 16, cw, 48 * z); list_f.position = Vector2(s.end.x - list_f.size.x - 34, s.position.y + (s.size.y - list_f.size.y) / 2 - 14)
		else:
			title_f.setup(tt, 10, minf(50, (s.size.x - 46) / 10), 84); title_f.position = s.position + Vector2((s.size.x - title_f.size.x) / 2, s.size.y * 0.07); list_f.setup(R, 16, minf(30, (s.size.x - 50) / 16), 54); list_f.position = Vector2(s.position.x + (s.size.x - list_f.size.x) / 2, s.end.y - list_f.size.y - 70)
		foot.text = "Лучше играть в наушниках. В игре есть скримеры." if mode == "main" else "Старое сохранение сотрётся. Открытые концовки останутся." if mode == "sure" else "Игра сохраняется в начале каждой ночи."; foot.size = Vector2(s.size.x - 30, 30); foot.position = Vector2(s.position.x + 15, s.end.y - 44)
		if not foot.has_meta("bg"): var fb := StyleBoxFlat.new(); fb.bg_color = Color(0.03, 0.04, 0.05, 0.72); fb.set_content_margin_all(4); foot.add_theme_stylebox_override("normal", fb); foot.set_meta("bg", 1)
	elif mode == "set": punch.fit(s)
	elif mode in ["ends", "about"]: shelf.position = s.position; shelf.size = s.size
func _process(dt: float) -> void:
	if not visible or mode != "main" or lock: return
	glt -= dt
	if glt < 0 and title_f.still(): glt = randf_range(14, 26); title_f.swap(0, "One"); title_f.swap(2, "Passenger"); await get_tree().create_timer(1.5).timeout; if mode == "main": title_f.swap(0, "No"); title_f.swap(2, "Passengers")
func _pick(i: int) -> void:
	if lock: return
	var id: String = list_f.rows[i].id; Snd.fx("click"); lock = true; for y in list_f.rows.size(): if y != i: list_f.swap(y, "")
	await get_tree().create_timer(0.42).timeout
	if id in ["set", "ends", "about"]: open(id)
	elif id == "resume": close()
	elif id == "exit": get_tree().quit()
	elif id == "quit": close(); game.title()
	elif id == "book":
		close(); await game.book(); if not game.G.is_empty() and game.ui.bar.visible: open("pause")
	elif id == "new":
		if list_f.rows[0].id in ["cont", "retry"]: open("sure")
		else: game.play_new()
	elif id == "wipe": game.play_new()
	elif id == "back": open("main")
	elif id == "cont": game.play_cont()
	elif id == "retry": game.play_cont("chk")
func _about() -> void:
	for c in shelf.get_children(): c.queue_free()
	shelf.scroll_vertical = 0; var ui: UI = game.ui; var m := MarginContainer.new(); m.size_flags_horizontal = SIZE_EXPAND_FILL; for q in ["left", "right", "top", "bottom"]: m.add_theme_constant_override("margin_" + q, 18)
	shelf.add_child(m); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12); m.add_child(v)
	var big := func(t: String, c: Color, sz: int) -> void: var l := ui._lab(sz, c, true); l.text = t; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(l)
	var txt := func(t: String, sz: int) -> void: var l := ui._lab(sz, UI.CREAM); l.text = t; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(l)
	big.call("NO LIVING PASSENGERS", UI.RED, 36); txt.call("Версия %s. Yompix Games, 2026." % ProjectSettings.get_setting("application/config/version"), 17)
	txt.call("История, рисунки, музыка и звуки сделаны для этой игры. Страна, люди и события выдуманы.", 17); big.call("ДВИЖОК И ШРИФТЫ", UI.AMBER, 24)
	txt.call("Godot Engine: лицензия MIT, текст ниже. Шрифты Handjet (в нём изменён ноль) и PT Mono: лицензия SIL Open Font License 1.1.", 16)
	v.add_child(ui.btn("Назад", "go", func(): open(from)))
	big.call("GODOT ENGINE", UI.AMBER, 20); txt.call(Engine.get_license_text(), 12); big.call("FONTS", UI.AMBER, 20); txt.call(FileAccess.get_file_as_string("res://data/OFL.txt"), 12)
func _ends() -> void:
	for c in shelf.get_children(): c.queue_free()
	var m := MarginContainer.new(); m.size_flags_horizontal = SIZE_EXPAND_FILL; for q in ["left", "right", "top", "bottom"]: m.add_theme_constant_override("margin_" + q, 18)
	shelf.add_child(m); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 14); m.add_child(v); var e: Variant = D.load_k("ends"); var seen: Dictionary = e if e is Dictionary else {}; var ui: UI = game.ui; var h := ui._lab(36, UI.CREAM, true); h.text = "КОНЦОВКИ"; v.add_child(h); var g := GridContainer.new(); g.columns = 2 if ui.land else 1; g.add_theme_constant_override("h_separation", 16); g.add_theme_constant_override("v_separation", 14); v.add_child(g)
	for i in ENDS.size():
		var k: String = ENDS[i]; var ok := seen.has(k); var t: Array = D.S.ends[k]; var p := Paper.new("tk", 12); p.size_flags_horizontal = SIZE_EXPAND_FILL; p.custom_minimum_size.y = 96; if not ok: p.base = Color("#6689a5")
		var b := VBoxContainer.new(); p.add_child(b); var a := ui._lab(28, Color("#8c2415") if ok else UI.INK, true); a.text = "%d. %s" % [i + 1, t[0] if ok else "НЕ ОТКРЫТА"]; b.add_child(a); var c := ui._lab(16, UI.INK); c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; c.text = t[2] if ok else "Сыграй иначе, чтобы её открыть."; b.add_child(c); g.add_child(p)
		if ok: p.resized.connect(func(): p.punched = [Vector2(p.size.x - 26, 30)]; p.queue_redraw())
	v.add_child(ui.btn("Назад", "go", func(): open(from)))
