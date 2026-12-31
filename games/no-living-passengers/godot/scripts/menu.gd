class_name Menu extends Control
## Меню поверх живого перрона: логотип и строки слева, камера едет между разделами, бумаги въезжают снизу. Сам узел — логика, всё видимое лежит в skin.
const BRD := ["main", "pause", "sure"]  # экраны со строками
const ENDS := ["sea", "keeper", "fake", "loop", "fired", "knock", "empty"]
var game: Node
var mode := ""
var skin := Control.new(); var logo := Logo.new(); var list_f := Lines.new(); var A := {"logo": 0.0, "list": 0.0, "set": 0.0, "shelf": 0.0, "dim": 0.0}; var base := {}; var cam := {"yaw": 0.0, "x": 0.0, "pitch": 0.0, "fov": 0.0}; var punch: Punch; var shelf: ScrollContainer; var dim: ColorRect; var foot: Label; var fnt: Font; var mono: Font; var ids := []; var lock := false; var from := "main"
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE; fnt = game.ui.head; mono = game.ui.F2; skin.set_anchors_and_offsets_preset(PRESET_FULL_RECT); skin.mouse_filter = MOUSE_FILTER_IGNORE; skin.process_mode = PROCESS_MODE_ALWAYS; game.ui.add_child(skin); game.ui.move_child(skin, game.ui.ink.get_index()); dim = ColorRect.new(); dim.set_anchors_and_offsets_preset(PRESET_FULL_RECT); dim.mouse_filter = MOUSE_FILTER_IGNORE; dim.draw.connect(_shade); dim.color = Color(0, 0, 0, 0); skin.add_child(dim)
	list_f.fnt = fnt; skin.add_child(logo); skin.add_child(list_f)
	list_f.picked.connect(_pick); foot = Label.new(); foot.add_theme_font_override("font", mono); foot.add_theme_font_size_override("font_size", 18); foot.add_theme_color_override("font_color", UI.CREAM); foot.add_theme_constant_override("outline_size", 7); foot.add_theme_color_override("font_outline_color", UI.INK); foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; foot.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; foot.mouse_filter = MOUSE_FILTER_IGNORE; skin.add_child(foot)
	punch = Punch.new(); punch.fnt = fnt; punch.mono = mono; skin.add_child(punch); punch.done.connect(func(): open(from)); punch.changed.connect(_changed); shelf = ScrollContainer.new(); shelf.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; shelf.theme = game.ui.theme; skin.add_child(shelf); visible = false
func _changed(k: String) -> void:
	if k == "lang": # из главного меню — сразу; посреди ночи — со следующей, чтобы не потерять ход
		if from != "main" or not D.due(): return
		lock = true; await get_tree().create_timer(0.35).timeout; game.relang("set"); return
	if k == "win": Pc.window()
	if k == "ori": game.apply_ori(); game.fit()
	if k == "gfx": D.cfg.hino = 0; D.save_cfg(); game.gfx_cfg()
	if k == "big": game.ui.rescale(1.18 if D.cfg.big else 1.0)
func open(m: String) -> void:
	mode = m; lock = false; visible = true; var brd := m in BRD; if m in ["main", "pause"]: from = m
	if m == "pause": get_tree().paused = true
	elif m == "main": get_tree().paused = false
	list_f.go = -1; if brd: list_f.age = 0.0
	if m == "sure": A.list = 0.0 # вопрос появляется, когда логотип уже ушёл
	if m == "ends": _ends()
	if m == "about": _about()
	fit()
func close() -> void: visible = false; mode = ""; get_tree().paused = false; Snd.fetch()
func back() -> void:
	if mode in ["set", "ends", "about"]: open(from)
	elif mode == "pause": close()
	elif mode == "sure": open("main")
	elif mode == "main" and not D.web: get_tree().quit()
func rows() -> Array:
	var R := []; var sv: Variant = D.load_k("save"); var e: Variant = D.load_k("ends"); var n: int = e.size() if e is Dictionary else 0
	if mode == "pause": return [{"t": D.t("Продолжить"), "id": "resume"}, {"t": D.t("Журнал"), "id": "book"}, {"t": D.t("Настройки"), "id": "set"}] + ([{"t": D.t("Сменить язык сейчас"), "id": "relang"}] if D.due() else []) + [{"t": D.t("Выйти в меню"), "id": "quit"}]
	if mode == "sure": return [{"t": D.t("Да, начать"), "id": "wipe"}, {"t": D.t("Нет, назад"), "id": "back"}]
	var ck: Variant = D.load_k("chk")
	if sv is Dictionary and int(sv.get("night", 9)) < 7: R.append({"t": D.t("Продолжить"), "id": "cont"})
	elif ck is Dictionary and int(ck.get("night", 9)) < 7: R.append({"t": D.t("Повторить ночь %d") % (int(ck.night) + 1), "id": "retry"})
	R.append({"t": D.t("Новая игра"), "id": "new"}); R.append({"t": D.t("Настройки"), "id": "set"}); R.append({"t": D.t("Концовки %d из 7") % n, "id": "ends"}); R.append({"t": D.t("Об игре"), "id": "about"}); R.append({"t": D.t("Язык: Русский"), "id": "lang"}); if not D.mob and not D.web: R.append({"t": D.t("Выход"), "id": "exit"})
	return R
func fit() -> void:
	if list_f == null or not visible: return
	var s: Rect2 = game.ui.safe; var land: bool = s.size.x > s.size.y; var R := rows()
	base = {}
	if mode in BRD:
		var hd: String = "" if mode == "main" else D.t("НОВАЯ ИГРА?") if mode == "sure" else D.t("ПАУЗА"); var x0 := s.position.x + (s.size.x * 0.055 if land else 26.0)
		if land:
			var lw := minf(s.size.x * 0.5, s.size.y * 0.29 * Logo.W / Logo.H); logo.put(lw, Vector2(x0, s.position.y + s.size.y * 0.07)); var y0 := logo.position.y + logo.size.y + 16 if mode == "main" else s.position.y + s.size.y * 0.2; var rh := minf(58, (s.end.y - 62 - y0) / maxi(1, R.size())) if mode == "main" else 58.0; list_f.setup(R, s.size.x * 0.46, int(rh * 0.72), rh, hd); list_f.position = Vector2(x0, y0)
		else:
			logo.put(s.size.x - 40, Vector2(s.position.x + 20, s.position.y + s.size.y * 0.075)); var rh := 66.0; list_f.setup(R, s.size.x - 60, 44, rh, hd); list_f.position = Vector2(x0, s.end.y - list_f.size.y - 76)
		foot.text = D.t("Лучше играть в наушниках. В игре есть скримеры.") if mode == "main" else D.t("Старое сохранение сотрётся. Открытые концовки останутся.") if mode == "sure" else D.t("Язык сменится со следующей ночи. Если сменить сейчас, ночь начнётся заново.") if D.due() else D.t("Игра сохраняется в начале каждой ночи."); foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; foot.size = Vector2(s.size.x - x0 - 20, 30); foot.position = Vector2(x0 + 6, s.end.y - (46 if land or not D.due() else 62))
	elif mode == "set": punch.fit(s); base.set = punch.position.y
	elif mode in ["ends", "about"]: shelf.position = s.position; shelf.size = s.size; base.shelf = s.position.y
## каждая часть экрана сама едет к своей цели: разделы сменяются без рывка, и переход можно перебить на ходу
func _process(dt: float) -> void:
	var m := mode if visible else ""; var brd := m in BRD; var T := {"logo": m == "main", "list": brd, "set": m == "set", "shelf": m in ["ends", "about"], "dim": m != ""}
	var old := 0.0; for q in ["logo", "list", "set", "shelf"]: if not T[q]: old = maxf(old, A[q])
	for q in A:
		if not T[q]: A[q] = move_toward(A[q], 0.0, dt * 6.0)
		elif old < 0.25 or q == "dim": A[q] = move_toward(A[q], 1.0, dt * 3.0) # новое входит, когда старое почти ушло
	var e := func(v: float) -> float: return 1 - pow(1 - v, 3)
	logo.k = A.logo * 1.15 if T.logo else logo.k; logo.visible = A.logo > 0.01; logo.modulate.a = 1.0 if T.logo else A.logo; list_f.k = e.call(A.list); list_f.visible = A.list > 0.01; list_f.mouse_filter = MOUSE_FILTER_STOP if brd else MOUSE_FILTER_IGNORE; foot.modulate.a = A.list * 0.85; foot.visible = A.list > 0.01
	for q in [["set", punch], ["shelf", shelf]]:
		var c: Control = q[1]; var v: float = e.call(A[q[0]]); c.visible = v > 0.01; c.mouse_filter = MOUSE_FILTER_STOP if T[q[0]] else MOUSE_FILTER_IGNORE; c.modulate.a = minf(1, v * (4.0 if q[0] == "set" else 1.6))
		if base.has(q[0]): c.position.y = base[q[0]] + (1 - v) * (size.y * 0.5 if q[0] == "set" else 90.0); c.rotation = (1 - v) * 0.05 if q[0] == "set" else 0.0
	dim.visible = A.dim > 0.01; dim.queue_redraw(); var g := 1 - exp(-dt * 3.0); var C: Dictionary = {"set": {"yaw": 0.34, "x": 0.5, "pitch": 0.02, "fov": -0.12}, "ends": {"yaw": -0.3, "x": 0.9, "pitch": -0.02, "fov": -0.16}, "about": {"yaw": -0.12, "x": 0.0, "pitch": 0.28, "fov": 0.0}, "sure": {"yaw": 0.02, "x": 1.3, "pitch": 0.0, "fov": -0.2}}.get(m, {"yaw": 0.0, "x": 0.0, "pitch": 0.0, "fov": 0.0}); for q in cam: cam[q] += (C[q] - cam[q]) * g
var heavy := 0.0
func _shade() -> void: # тень слева под строками; на бумагах и паузе темнеет всё
	heavy += ((0.88 if mode == "about" else (0.72 if dim.size.x > dim.size.y else 0.86) if mode == "pause" else 0.72 if mode == "ends" else 0.45 if mode in ["set", "sure"] else 0.0) - heavy) * 0.12; var s := dim.size; dim.draw_rect(Rect2(Vector2.ZERO, s), Color(UI.INK, heavy * A.dim)); var a := Color(UI.INK, 0.9 * A.dim); var b := Color(UI.INK, 0)
	if s.x > s.y: dim.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x * 0.66, 0), Vector2(s.x * 0.5, s.y), Vector2(0, s.y)]), PackedColorArray([a, b, b, a])); dim.draw_polygon(PackedVector2Array([Vector2(0, s.y - 120), Vector2(s.x, s.y - 120), s, Vector2(0, s.y)]), PackedColorArray([b, b, a, a]))
	else: dim.draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(s.x, 0), Vector2(s.x, s.y * 0.42), Vector2(0, s.y * 0.42)]), PackedColorArray([a, a, b, b])); dim.draw_polygon(PackedVector2Array([Vector2(0, s.y * 0.45), Vector2(s.x, s.y * 0.45), s, Vector2(0, s.y)]), PackedColorArray([b, b, a, a]))
func _pick(i: int) -> void:
	if lock: return
	var id: String = list_f.rows[i].id; Snd.fx("click"); lock = true; list_f.hot = i; list_f.go = i
	await get_tree().create_timer(0.16).timeout
	if id in ["set", "ends", "about"]: open(id)
	elif id == "resume": close()
	elif id == "lang":
		open("set"); if game.pc: game.pc.row = 0
	elif id == "relang": close(); game.relang("cont")
	elif id == "exit": get_tree().quit()
	elif id == "quit": close(); game.title()
	elif id == "book":
		close(); await game.book(); if not game.G.is_empty() and game.ui.bar.visible: open("pause")
	elif id == "new":
		if list_f.rows[0].id in ["cont", "retry"]: open("sure")
		else: game.play_new()
	elif id == "wipe": game.play_new()
	elif id == "back": open("main")
	elif id in ["cont", "retry"]:
		var from: String = "save" if id == "cont" else "chk"
		if D.load_k(from) is Dictionary: game.play_cont(from)
		else: open("main") # сохранения уже нет: меню не должно застыть
func _about() -> void:
	for c in shelf.get_children(): c.queue_free()
	shelf.scroll_vertical = 0; var ui: UI = game.ui; var m := MarginContainer.new(); m.size_flags_horizontal = SIZE_EXPAND_FILL; for q in ["left", "right", "top", "bottom"]: m.add_theme_constant_override("margin_" + q, 18)
	shelf.add_child(m); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 12); m.add_child(v)
	var big := func(t: String, c: Color, sz: int) -> void: var l := ui._lab(sz, c, true); l.text = t; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(l)
	var txt := func(t: String, sz: int) -> void: var l := ui._lab(sz, UI.CREAM); l.text = t; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(l)
	var para := func(t: String) -> String: return "\n\n".join(Array(t.replace("\r", "").split("\n\n")).map(func(x: String) -> String: return x.strip_edges().replace("\n", " "))) # жёсткие переносы на узком экране рвут строки
	big.call("NO LIVING PASSENGERS", UI.RED, 36); txt.call(D.t("Версия %s. Yompix Games, 2026.") % ProjectSettings.get_setting("application/config/version"), 17)
	txt.call(D.t("История, рисунки и музыка сделаны для этой игры, звуки — живые записи (CC0). Страна, люди и события выдуманы."), 17); big.call(D.t("ДВИЖОК И ШРИФТЫ"), UI.AMBER, 24)
	txt.call(D.t("Godot Engine: лицензия MIT, текст ниже. Шрифты Handjet (в нём изменён ноль) и PT Mono: лицензия SIL Open Font License 1.1."), 16)
	txt.call(D.t("Музыка написана для этой игры. В ней звучат записи настоящих инструментов из библиотеки VSCO 2 Community Edition (Versilian Studios, CC0 1.0)."), 16)
	v.add_child(ui.btn(D.t("Назад"), "go", func(): open(from)))
	big.call("GODOT ENGINE", UI.AMBER, 20); txt.call(para.call(Engine.get_license_text()), 13); big.call("FONTS", UI.AMBER, 20); txt.call(para.call(FileAccess.get_file_as_string("res://data/OFL.txt")), 13)
func _ends() -> void:
	for c in shelf.get_children(): c.queue_free()
	var m := MarginContainer.new(); m.size_flags_horizontal = SIZE_EXPAND_FILL; for q in ["left", "right", "top", "bottom"]: m.add_theme_constant_override("margin_" + q, 18)
	shelf.add_child(m); var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 14); m.add_child(v); var e: Variant = D.load_k("ends"); var seen: Dictionary = e if e is Dictionary else {}; var ui: UI = game.ui; var h := ui._lab(36, UI.CREAM, true); h.text = D.t("КОНЦОВКИ"); v.add_child(h)
	if seen.has("sea"): # награда за «Море»: снимок бригады снова целый, рядом снимок с берега
		var ph := HBoxContainer.new(); ph.alignment = BoxContainer.ALIGNMENT_CENTER; ph.add_theme_constant_override("separation", 16); var pw := minf(300.0, (ui.safe.size.x - 90) / 2); for n: String in ["crew3", "shore"]: ph.add_child(ui.photo(n, "lamp", pw))
		v.add_child(ph)
	var g := GridContainer.new(); g.columns = 2 if ui.land else 1; g.add_theme_constant_override("h_separation", 16); g.add_theme_constant_override("v_separation", 14); v.add_child(g)
	for i in ENDS.size():
		var k: String = ENDS[i]; var ok := seen.has(k); var t: Array = D.S.ends[k]; var p := Paper.new("tk", 12); p.mouse_filter = MOUSE_FILTER_PASS; p.size_flags_horizontal = SIZE_EXPAND_FILL; p.custom_minimum_size.y = 82 if ui.land else 96; if not ok: p.base = Color("#25383a")
		var b := VBoxContainer.new(); p.add_child(b); var a := ui._lab(28, Color("#8c2415") if ok else UI.CREAM, true); a.text = "%d. %s" % [i + 1, t[0] if ok else D.t("НЕ ОТКРЫТА")]; b.add_child(a); var c := ui._lab(16, UI.INK if ok else UI.GREEN.lightened(0.25)); c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; c.text = t[2] if ok else D.t("Сыграй иначе, чтобы её открыть."); b.add_child(c); g.add_child(p)
		if ok: p.resized.connect(func(): p.punched = [Vector2(p.size.x - 26, 30)]; p.queue_redraw())
	var mk: Variant = D.load_k("marks"); var had: Dictionary = mk if mk is Dictionary else {}; h = ui._lab(30, UI.CREAM, true); h.text = D.t("ОТМЕТКИ В ЛИЧНОМ ДЕЛЕ: %d из %d") % [had.size(), Record.MARKS.size()]; h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; v.add_child(h); g = GridContainer.new(); g.columns = 2 if ui.land else 1; g.add_theme_constant_override("h_separation", 16); g.add_theme_constant_override("v_separation", 10); v.add_child(g)
	for k: String in Record.MARKS:
		var ok := had.has(k); var t: Array = D.S.marks[k]; var p := Paper.new("tk", 10); p.mouse_filter = MOUSE_FILTER_PASS; p.size_flags_horizontal = SIZE_EXPAND_FILL; if not ok: p.base = Color("#25383a")
		var b := VBoxContainer.new(); p.add_child(b); var a := ui._lab(24, Color("#8c2415") if ok else UI.CREAM, true); a.text = t[0]; b.add_child(a); var c := ui._lab(16, UI.INK if ok else UI.GREEN.lightened(0.25)); c.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; c.text = t[1] if ok else t[2]; b.add_child(c); g.add_child(p)
	v.add_child(ui.btn(D.t("Назад"), "go", func(): open(from)))
