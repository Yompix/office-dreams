class_name Book extends RefCounted
## Бумаги проводника: утренний лист с портретами и штампами, служебная книжка с картинками вместо списков. Всё рисуется тушью, слов почти нет.
const PAIR := {"quay": [7, 5, "Пар есть", "Пара нет"], "breath": [7, 5, "Стекло: пар", "Стекло: чисто"], "eyes": [2, 0, "Зрачок сжался", "Зрачок не дрогнул"], "teeth": [3, 4, "Зубы разные", "Зубы ровные"], "hands": [8, 9, "Пальцы обычные", "Лишний сустав"]}
const TOOL := ["breath", "eyes", "teeth", "hands"]
const OKC := Color("#2c4640"); const DK := Color("#8c2415")
static func box(v: bool, gap: int) -> BoxContainer:
	var b := BoxContainer.new(); b.vertical = v; b.mouse_filter = Control.MOUSE_FILTER_IGNORE; b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.add_theme_constant_override("separation", gap); return b
static func lab(ui: UI, t: String, sz: int, c := UI.INK, wrap := true) -> Label:
	var l: Label = ui._lab(sz, c, true); l.text = t; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_constant_override("line_spacing", -5); if wrap: l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return l
static func seal(ui: UI, t: String, c: Color, sz: int) -> Label: # оттиск штампа
	var l: Label = ui._lab(sz, c, true); l.text = t; l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.add_theme_constant_override("line_spacing", -7); l.add_theme_stylebox_override("normal", UI.sb(Color(UI.CREAM, 0.88), c, 3, 4)); return l

## рисунок тушью внутри рамки
class Ink extends Control:
	var f: Callable
	func _init(w: float, h: float, cb: Callable) -> void: custom_minimum_size = Vector2(w, h); f = cb; mouse_filter = MOUSE_FILTER_IGNORE; size_flags_horizontal = SIZE_SHRINK_CENTER
	func _draw() -> void: f.call(self)
	func hatch(r: Rect2, c: Color, gap := 6.0, w := 2.0) -> void: # косая штриховка, обрезанная по рамке
		var x := r.position.x - r.size.y
		while x < r.end.x:
			var a := Vector2(x, r.end.y); var b := Vector2(x + r.size.y, r.position.y)
			if a.x < r.position.x: a = Vector2(r.position.x, r.end.y - (r.position.x - x))
			if b.x > r.end.x: b = Vector2(r.end.x, r.position.y + (x + r.size.y - r.end.x))
			draw_line(a, b, c, w); x += gap
	func tick(p: Vector2, s := 1.0) -> void: draw_polyline(PackedVector2Array([p + Vector2(-9, 0) * s, p + Vector2(-2, 8) * s, p + Vector2(11, -10) * s]), OKC, 5.0 * s)
	func cross(p: Vector2, s := 1.0) -> void:
		for k: float in [-1.0, 1.0]: draw_line(p + Vector2(-9, -9 * k) * s, p + Vector2(9, 9 * k) * s, UI.RED, 5.0 * s)
	func mark(ok: bool, p: Vector2, s := 1.0) -> void:
		if ok: tick(p, s)
		else: cross(p, s)
	func sign_at(ui: UI, j: int, vague: bool) -> void:
		if vague and j == 0: draw_string(ui.head, Vector2(0, 25), "?", HORIZONTAL_ALIGNMENT_CENTER, 30, 28, UI.INK)
		else: mark(j == 0, Vector2(15, 16), 0.85)
	func ring(c: Vector2, r: Vector2) -> void: # обведено карандашом от руки
		var P := PackedVector2Array(); for i in 27: var a := i / 24.0 * TAU - 2.2; P.append(c + Vector2(cos(a) * r.x, sin(a) * r.y) * (1.0 + 0.05 * sin(i * 1.9) + i * 0.003))
		draw_polyline(P, UI.RED, 3.0)

# ---------- утро: посадочный лист
## L: [{p, st: ok|dead|frost|cold|gone, t: штамп}]
static func morning(ui: UI, L: Array, n: int, pay: int, cut: bool, notes: Array) -> Control:
	var art := box(true, 10); var fl := HFlowContainer.new(); fl.mouse_filter = Control.MOUSE_FILTER_IGNORE; fl.alignment = FlowContainer.ALIGNMENT_CENTER; fl.add_theme_constant_override("h_separation", 8 if L.size() > 7 and ui.land else 16); fl.add_theme_constant_override("v_separation", 8); art.add_child(fl); var tw := art.create_tween(); tw.tween_interval(0.35)
	var k := (1.5 if L.size() <= 6 else 1.3 if L.size() <= 7 else 1.05) if ui.land else 1.5 if L.size() <= 6 else 1.2
	for i in L.size(): var c := card(ui, L[i], k, i); fl.add_child(c); c.modulate.a = 0.0; var s: Control = c.get_meta("seal"); s.modulate.a = 0.0; _drop(tw, c, s, L[i].st)
	if L.is_empty(): art.add_child(lab(ui, D.t("В вагоне никого не осталось."), 22))
	var ln := box(false, 14); ln.alignment = BoxContainer.ALIGNMENT_CENTER; art.add_child(rule()); art.add_child(ln)
	ln.add_child(lab(ui, D.t("Довезено: %d") % n, 26, UI.INK, false)); var ic := TextureRect.new(); ic.texture = Icon.t("coin"); ic.modulate = DK; ic.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED; ic.custom_minimum_size = Vector2(34, 34); ic.mouse_filter = Control.MOUSE_FILTER_IGNORE; ln.add_child(ic); ln.add_child(lab(ui, "+%d" % pay, 30, DK, false))
	if cut: ln.add_child(seal(ui, D.t("ВЫГОВОР СНЯТ"), OKC, 19))
	for t: String in notes: art.add_child(lab(ui, t, 20))
	return art
static func _drop(tw: Tween, c: Control, s: Control, st: String) -> void:
	tw.tween_callback(func(): Snd.fx("paper", 0.0, -8.0); c.pivot_offset = c.size / 2); tw.tween_property(c, "modulate:a", 1.0, 0.1); tw.parallel().tween_property(c, "scale", Vector2.ONE, 0.16).from(Vector2(1.25, 1.25)).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): Snd.fx("stamp", 0.0, -3.0 if st == "ok" else 1.0); s.pivot_offset = s.size / 2); tw.tween_property(s, "modulate:a", 1.0, 0.05); tw.parallel().tween_property(s, "scale", Vector2.ONE, 0.1).from(Vector2(1.8, 1.8)); tw.tween_interval(0.07 if st == "ok" else 0.3)
static func card(ui: UI, d: Dictionary, k: float, i: int) -> Control:
	var w := 64.0 * k; var h := 76.0 * k; var v := box(true, 0); v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.custom_minimum_size.x = maxf(w + 14, 92.0 if k < 1.1 else 116.0); var f := "res://people/%s_p.png" % d.p.look; var tx: Texture2D = load(f) if ResourceLoader.exists(f) else null; var st: String = d.st
	var im := Ink.new(w + 12, h + 12, func(q: Ink):
		var r := Rect2(6, 6, w, h); q.draw_set_transform(Vector2.ZERO, [-0.025, 0.02, -0.01, 0.03][i % 4]); q.draw_rect(Rect2(9, 10, w + 4, h + 4), Color(UI.INK, 0.35)); q.draw_rect(r.grow(5), Color("#f3ead0")); q.draw_rect(r.grow(5), UI.INK, false, 2.0)
		if tx: q.draw_texture_rect(tx, r, false, Color.WHITE if st in ["ok", "gone"] else Color(0.62, 0.55, 0.5) if st == "dead" else Color(0.75, 0.86, 0.9))
		if st == "dead": q.hatch(r, Color(UI.INK, 0.75), 7.0, 3.0); for j in 3: q.draw_line(r.position + Vector2(w * (0.3 + j * 0.24), h * 0.08), r.position + Vector2(w * (0.08 + j * 0.24), h * 0.92), UI.RED, 5.0)
		if st in ["frost", "cold"]: # иней наползает с краёв крупной точкой
			var rn := RandomNumberGenerator.new(); rn.seed = 40 + i; var a := 3.0
			for y in int(h / a): for x in int(w / a):
				var e := minf(minf(x, w / a - x) / (w / a), minf(y, h / a - y) / (h / a)) * 2.0; if rn.randf() > e * 1.55 + 0.12: q.draw_rect(Rect2(r.position + Vector2(x, y) * a, Vector2(a, a)), Color("#f4f6f0"))
		q.draw_rect(r, UI.INK, false, 2.0))
	im.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; v.add_child(im)
	var s := seal(ui, d.t, OKC if st == "ok" else UI.INK if st == "gone" else UI.RED, 18 if st == "ok" else 17); im.add_child(s); s.reset_size(); s.position = Vector2((im.custom_minimum_size.x - s.size.x) / 2, h - s.size.y + 8); s.rotation = [-0.12, 0.09, -0.07][i % 3]; v.set_meta("seal", s)
	var nm := lab(ui, d.p.name, 18, UI.INK if st == "ok" else DK); nm.custom_minimum_size.x = v.custom_minimum_size.x; v.add_child(nm); return v
static func rule() -> Ink: # толстая и тонкая линейка, как в бланке
	var r := Ink.new(10, 9, func(q: Ink): q.draw_rect(Rect2(0, 1, q.size.x, 3), UI.INK); q.draw_rect(Rect2(0, 6, q.size.x, 1), UI.INK)); r.size_flags_horizontal = Control.SIZE_EXPAND_FILL; return r

# ---------- картинки правил
## живой и чужой рядом: те же крупные планы, что видны при проверке
static func pair(ui: UI, t: String, w: float, vague := false) -> Control: # vague: запотевшее стекло с ночи 3 ничего не доказывает, вместо галочки знак вопроса
	var q: Array = PAIR[t]; var h := box(false, 6); h.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; var tex: Texture2D = load("res://people/m07_z.png"); var s := tex.get_size() / Vector2(4, 3)
	for j in 2:
		var v := box(true, 0); v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; var fr := PanelContainer.new(); fr.mouse_filter = Control.MOUSE_FILTER_IGNORE; fr.add_theme_stylebox_override("panel", UI.sb(UI.INK, UI.INK if j == 0 else UI.RED, 3, 3)); var a := AtlasTexture.new(); a.atlas = tex; a.region = Rect2(Vector2(q[j] % 4, q[j] / 4) * s, s); var im := TextureRect.new(); im.texture = a; im.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; im.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; im.custom_minimum_size = Vector2(w, w * s.y / s.x); im.mouse_filter = Control.MOUSE_FILTER_IGNORE; var m := ui._flat(1); UI.pal(m, "lamp" if t in ["hands", "eyes"] else "night"); im.material = m; fr.add_child(im); v.add_child(fr)
		var mk := Ink.new(30, 30, func(z: Ink): z.draw_rect(Rect2(0, 0, 30, 30), UI.CREAM); z.draw_rect(Rect2(0, 0, 30, 30), UI.INK, false, 2.0); z.sign_at(ui, j, vague)); im.add_child(mk); mk.position = Vector2(w - 30, 0)
		var l := lab(ui, D.t(q[2 + j]), 18, UI.INK if j == 0 else DK); l.custom_minimum_size.x = w; v.add_child(l); h.add_child(v)
	return h
## билет и паспорт: что сверять, обведено
static func papers(ui: UI, N: int) -> Control:
	var fs := int(15 * minf(ui.big, 1.1)); var tx: Texture2D = load("res://people/m07_p.png"); var im := Ink.new(420, 214, func(q: Ink):
		var F: Font = ui.head; var w := func(t: String, x: float, y: float, c := UI.INK, z := fs) -> void: q.draw_string(F, Vector2(x, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, z, c)
		var a := Rect2(6, 12, 196, 190); q.draw_rect(Rect2(a.position + Vector2(5, 6), a.size), Color(UI.INK, 0.4)); q.draw_rect(a, Color("#f1e7ca")); q.draw_rect(a, UI.INK, false, 3.0); q.draw_rect(Rect2(a.position, Vector2(a.size.x, 30)), UI.INK); w.call(D.t("БИЛЕТ"), 18, 34, UI.CREAM, fs + 5)
		for i in 9: q.draw_circle(Vector2(6, 24 + i * 21), 4, UI.CREAM); q.draw_circle(Vector2(202, 24 + i * 21), 4, UI.CREAM)
		var R := [[D.t("ИМЯ"), {"ru": "Юхан Берг", "uk": "Юган Берг"}.get(D.lang, "Johan Berg")], [D.t("ЧИСЛО"), ui.get_parent().today() if ui.get_parent().has_method("today") else "12.01"], [D.t("ДО СТАНЦИИ"), D.S.route[-1]]]
		for i in 3: var y := 60.0 + i * 52; w.call(R[i][0], 36, y, Color(UI.INK, 0.6)); w.call(R[i][1], 36, y + 20, UI.INK, fs + 5)
		var b := Rect2(222, 12, 192, 190); q.draw_rect(Rect2(b.position + Vector2(5, 6), b.size), Color(UI.INK, 0.4)); q.draw_rect(b, Color("#f1e7ca")); q.draw_rect(b, UI.INK, false, 3.0); q.draw_rect(Rect2(b.position, Vector2(b.size.x, 30)), UI.BROWN); w.call(D.t("ПАСПОРТ"), 234, 34, UI.CREAM, fs + 5)
		q.draw_texture_rect(tx, Rect2(234, 50, 64, 76), false); q.draw_rect(Rect2(234, 50, 64, 76), UI.INK, false, 2.0); w.call(D.t("ИМЯ"), 324, 66, Color(UI.INK, 0.6)); w.call({"ru": "Юхан", "uk": "Юган"}.get(D.lang, "Johan"), 324, 87, UI.INK, fs + 5); w.call("Berg" if D.lang == "en" else "Берг", 324, 106, UI.INK, fs + 5); w.call(D.t("СРОК ДО"), 244, 160, Color(UI.INK, 0.6)); w.call("19" + str(int(D.S.year) % 100 + 4), 244, 180, UI.INK, fs + 5)
		q.ring(Vector2(100, 66), Vector2(86, 24)); q.ring(Vector2(354, 84), Vector2(48, 36)); q.draw_polyline(PackedVector2Array([Vector2(188, 62), Vector2(236, 47), Vector2(301, 72)]), UI.RED, 3.0); q.ring(Vector2(100, 118), Vector2(86, 24))
		if N > 0: q.ring(Vector2(100, 170), Vector2(86, 24))
		if N > 1: q.ring(Vector2(272, 167), Vector2(46, 27))
		if N > 2: q.draw_rect(Rect2(230, 46, 72, 84), UI.RED, false, 4.0))
	im.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; var v := box(true, 4); v.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; v.add_child(im); v.add_child(_cap(ui, "stamp", D.t("Ошибся кассир? Выпиши новый билет."))); return v
static func _cap(ui: UI, ic: String, t: String, c := UI.INK) -> Control:
	var h := box(false, 8); h.alignment = BoxContainer.ALIGNMENT_CENTER; var i := TextureRect.new(); i.texture = Icon.t(ic); i.modulate = DK; i.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED; i.custom_minimum_size = Vector2(34, 34); i.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_child(i); var l := lab(ui, t, 19, c); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; h.add_child(l); return h
## стук в дверь: сколько раз стучат люди
static func knock(ui: UI, N: int, k := 1.0) -> Control:
	var v := box(true, 2); var h := box(false, 12); h.alignment = BoxContainer.ALIGNMENT_CENTER; v.add_child(h)
	for n: int in ([1, 2, 3] if N > 2 else [2, 3]):
		var good := n == (1 if N > 2 else 2); h.add_child(Ink.new(104 * k, 132 * k, func(q: Ink):
			q.draw_set_transform(Vector2.ZERO, 0, Vector2(k, k))
			q.draw_rect(Rect2(0, 0, 104, 132), UI.INK); q.draw_rect(Rect2(6, 6, 92, 126), Color("#5a3a28")); for i in 4: q.draw_line(Vector2(29 + i * 23, 6), Vector2(29 + i * 23, 132), UI.INK, 2.0)
			q.hatch(Rect2(6, 6, 92, 40), Color(UI.INK, 0.55), 7.0, 2.0); q.draw_circle(Vector2(88, 84), 5, UI.AMBER); q.draw_arc(Vector2(88, 84), 5, 0, TAU, 12, UI.INK, 2.0)
			for i in n: # след удара: точка и лучи
				var c := Vector2(52 + (i - (n - 1) / 2.0) * 27, 68); q.draw_circle(c, 5.5, UI.CREAM); for j in 8: var d := Vector2.from_angle(j * TAU / 8 + 0.3); q.draw_line(c + d * 9, c + d * 13, UI.CREAM, 2.0)
			q.draw_rect(Rect2(34, 98, 36, 34), UI.CREAM); q.draw_rect(Rect2(34, 98, 36, 34), UI.INK, false, 2.0); q.mark(good, Vector2(52, 116))))
	v.add_child(lab(ui, D.t("Теперь люди стучат один раз.") if N > 2 else D.t("Ночью люди стучат два раза."), 19)); return v
static func count(ui: UI) -> Control: # одна странность и две
	var h := box(false, 22); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	for n in [1, 2]:
		var b := box(false, 8); b.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; b.add_child(Ink.new(30 * n + 4, 34, func(q: Ink): for i in n: q.draw_circle(Vector2(16 + i * 30, 17), 12, UI.RED); q.draw_arc(Vector2(16 + i * 30, 17), 12, 0, TAU, 20, UI.INK, 2.0))); var l := lab(ui, D.t("Одна странность: выслушай") if n == 1 else D.t("Две: не впускай"), 19, UI.INK if n == 1 else DK, false); l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; b.add_child(l); h.add_child(b)
	return h

# ---------- служебная книжка
static func tabs(g: Node) -> Array:
	var L := [["eye", D.t("Приметы")], ["ticket", D.t("Бумаги")], ["door", D.t("Дорога")], ["note", D.t("Записки")]]; if g.G.night >= 6: L[1] = ["locks", D.t("Причал")]
	return L
static func open(g: Node, first := 0) -> void:
	var ui: UI = g.ui; var art := box(true, 10); var bar := box(false, 6); art.add_child(bar); var page := box(true, 8); art.add_child(page); var st := {"i": first, "n": 0}; var B := []; var T := tabs(g)
	var turn := func(i: int) -> void:
		st.i = i; ui.modal.set_meta("tab", i); for c in page.get_children(): page.remove_child(c); c.queue_free()
		for j in B.size(): for q: String in ["normal", "hover", "pressed", "focus"]: B[j].add_theme_stylebox_override(q, _tab(j == i))
		fill(g, page, i, st); page.pivot_offset = page.size / 2; page.create_tween().tween_property(page, "modulate:a", 1.0, 0.18).from(0.0)
		if is_instance_valid(ui.card_s): ui.card_s.scroll_vertical = 0; await ui.get_tree().process_frame; ui._card_fit()
	for i in T.size():
		var b := Button.new(); b.focus_mode = Control.FOCUS_NONE; b.mouse_filter = Control.MOUSE_FILTER_PASS; b.set_meta("tab", i); b.size_flags_horizontal = Control.SIZE_EXPAND_FILL; b.custom_minimum_size.y = 46; b.text = T[i][1]; b.clip_text = true; b.add_theme_font_override("font", ui.head); b.add_theme_font_size_override("font_size", int(20 * minf(ui.big, 1.1))); for q: String in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(q, UI.CREAM)
		if ui.land: b.icon = Icon.t(T[i][0]); b.add_theme_color_override("icon_normal_color", UI.CREAM); b.add_theme_constant_override("h_separation", 8)
		b.pressed.connect(func(): if st.i != i: Snd.fx("paper"); turn.call(i)); B.append(b); bar.add_child(b)
	var was := [[ui.land, int(ui.safe.size.x)]]; var refit := func(ld: bool) -> void: # телефон повернули: страница рисуется заново под новую ширину
		var now := [ld, int(ui.safe.size.x)]
		if now == was[0]: return
		was[0] = now; for j in B.size(): B[j].icon = Icon.t(T[j][0]) if ld else null
		turn.call(st.i)
	ui.modal.set_meta("refit", refit); turn.call(first); await ui.card("", "", [{"t": D.t("Закрыть"), "c": "go"}], "book", art); if ui.modal.has_meta("refit") and ui.modal.get_meta("refit") == refit: ui.modal.remove_meta("refit")
static func leaf(g: Node, d: int) -> void: # LB и RB листают закладки
	var L: Array = g.ui.modal_c.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("tab")); if L.size() > 0: L[posmod(int(g.ui.modal.get_meta("tab", 0)) + d, L.size())].pressed.emit()
static func _tab(on: bool) -> StyleBoxFlat: # закладка: выбранная сливается с книжкой
	var s := UI.sb(UI.RED if on else UI.BROWN, UI.INK, 2, 5); s.corner_radius_top_left = 8; s.corner_radius_top_right = 8; s.corner_detail = 1; s.border_width_bottom = 0 if on else 5; return s
static func fill(g: Node, page: Control, i: int, st: Dictionary) -> void:
	var ui: UI = g.ui; var G: Dictionary = g.G; var N: int = G.night; var wide: float = minf(ui.safe.size.x - 36, 960.0 if ui.land else 560.0) - 44
	if i == 0:
		var L := TOOL.filter(func(t): return g.has_tool(t)); var gr := GridContainer.new(); gr.columns = mini(2, L.size()); gr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; gr.mouse_filter = Control.MOUSE_FILTER_IGNORE; gr.add_theme_constant_override("h_separation", 26 if ui.land else 14); gr.add_theme_constant_override("v_separation", 8); page.add_child(gr); var w := minf((wide - 70) / 4.0, (121.0 if ui.big < 1.05 else 100.0) if L.size() > 2 else 190.0) if ui.land or L.size() > 1 else 200.0
		for t: String in L: gr.add_child(pair(ui, t, w, t == "breath" and N > 1))
		var ft := box(not ui.land, 14); page.add_child(rule()); page.add_child(ft); if N > 0 and N < 6: ft.add_child(count(ui))
		if N == 5: ft.add_child(_cap(ui, "talk", D.t("Поручитель путается, молчит или помнит похороны? Это тоже странность.")))
		elif N > 1 and N < 5: ft.add_child(_cap(ui, "glass", D.t("Запотевшее стекло ничего не доказывает.")))
		else: ft.add_child(_cap(ui, "tea", D.t("Попутчик чай не пьёт.")))
	elif i == 1 and N >= 6:
		page.add_child(pair(ui, "quay", 190.0)); page.add_child(lab(ui, D.t("Чужих видно по дыханию: пара изо рта нет."), 20)); page.add_child(rule()); var h := box(false, 10); page.add_child(h)
		for q: Array in [["door", D.t("Дверь")], ["fire", D.t("Печка")], ["lamp", D.t("Лампы")], ["talk", D.t("Люди")]]: h.add_child(_cap(ui, q[0], q[1]))
		page.add_child(lab(ui, D.t("Попутчики ломятся по очереди. Свои помогут, каждый один раз."), 20))
	elif i == 1:
		var b := box(not ui.land, 18); page.add_child(b); b.add_child(papers(ui, N)); b.add_child(knock(ui, N))
	elif i == 2:
		var sd := box(not ui.land, 16); page.add_child(sd); var mp: Control = g.route_map(); mp.size_flags_stretch_ratio = 2.6; mp.size_flags_vertical = Control.SIZE_SHRINK_BEGIN; sd.add_child(mp); page = box(true, 10); sd.add_child(page); var h := box(ui.land, 14); h.alignment = BoxContainer.ALIGNMENT_CENTER; h.add_child(lab(ui, g.today(), 26, UI.INK, false)); h.add_child(Ink.new(96, 34, func(q: Ink): for j in 3: q.draw_circle(Vector2(17 + j * 31, 17), 12, UI.RED if j < G.strikes else Color(UI.INK, 0.12)); q.draw_arc(Vector2(17 + j * 31, 17), 12, 0, TAU, 20, UI.INK, 2.0))); h.add_child(lab(ui, D.t("Три выговора, и снимают с поезда"), 19)); page.add_child(h)
		if G.get("shift", "") != "": page.add_child(_cap(ui, "wire", D.S.shifts[G.shift][1]))
	else:
		var L := [""]; for k in 4: if G.pages.has(k): L.append(D.S.journal[k])
		if G.tele == 2: L.append(D.S.tele.back)
		var n: int = clampi(st.n, 0, L.size() - 1); var row := box(false, 10); page.add_child(row); var go := func(d: int) -> void:
			st.n = posmod(n + d, L.size()); Snd.fx("paper"); for c in page.get_children(): page.remove_child(c); c.queue_free()
			fill(g, page, 3, st); if is_instance_valid(ui.card_s): await ui.get_tree().process_frame; ui._card_fit()
		var arrow := func(t: String, d: int) -> Button: var b: Button = ui.btn(t, "", func(): go.call(d)); b.size_flags_horizontal = Control.SIZE_FILL; b.custom_minimum_size = Vector2(52, 90); b.size_flags_vertical = Control.SIZE_SHRINK_CENTER; b.visible = L.size() > 1; return b
		row.add_child(arrow.call("‹", -1)); var p := Paper.new("note", 18); p.mouse_filter = Control.MOUSE_FILTER_IGNORE; p.base = Color("#f1e7ca"); p.size_flags_horizontal = Control.SIZE_EXPAND_FILL; row.add_child(p); row.add_child(arrow.call("›", 1))
		if n == 0: p.add_child(ident(ui, G.night))
		else: var l := lab(ui, L[n], 22); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; l.add_theme_constant_override("line_spacing", 0); p.add_child(l)
		page.add_child(lab(ui, "%d / %d" % [n + 1, L.size()] if L.size() > 1 else D.t("Листы прежнего проводника ещё где-то в поезде."), 18, Color(UI.INK, 0.65)))
static func ident(ui: UI, N: int) -> Control: # удостоверение: дата выдачи проступает не сразу
	var h := box(false, 18); h.alignment = BoxContainer.ALIGNMENT_CENTER; var tx: Texture2D = load("res://people/me_p.png") if ResourceLoader.exists("res://people/me_p.png") else null; var im := Ink.new(108, 126, func(q: Ink): q.draw_rect(Rect2(4, 4, 102, 120), UI.INK); if tx: q.draw_texture_rect(tx, Rect2(7, 7, 96, 114), false)); im.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; h.add_child(im); var v := box(true, 4); h.add_child(v)
	for q: Array in [[D.t("УДОСТОВЕРЕНИЕ"), 20, DK], [D.t("Робин Вейн"), 30, UI.INK], [D.t("Проводник вагона № 7"), 20, UI.INK]] + ([[D.t("Выдано 11.01.51."), 20, DK]] if N > 2 else []): var l := lab(ui, q[0], q[1], q[2]); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT; v.add_child(l)
	return h
## что нового этой ночью: картинки рядом с картой
## лёжа приметы и стук рядом: карточка влезает без прокрутки
static func side(ui: UI, t: String, N: int) -> Control:
	var h := box(false, 14); h.alignment = BoxContainer.ALIGNMENT_CENTER; var q := 1.0 if ui.big < 1.05 else 0.86; h.add_child(pair(ui, t, 104.0 * q)); h.add_child(knock(ui, N, 0.72 * q)); return h
static func news(g: Node, N: int) -> Array:
	var ui: UI = g.ui; var w := 112.0 if not ui.land or ui.big < 1.05 else 88.0
	match N:
		0: return [side(ui, "breath", 0)] if ui.land else [pair(ui, "breath", w), knock(ui, 0)]
		1: return [pair(ui, "eyes", w), _cap(ui, "ticket", D.t("Станция в билете должна быть на карте.")), _cap(ui, "talk", D.t("Одна странность: выслушай")), _cap(ui, "no", D.t("Две: не впускай"), DK)]
		2: return [pair(ui, "teeth", w), _cap(ui, "glass", D.t("Попутчики научились дышать. Запотевшее стекло уже ничего не доказывает.")), _cap(ui, "bag", D.t("Загляни в багаж и проверь срок паспорта."))]
		3: return [side(ui, "hands", 3), _cap(ui, "eye", D.t("Сверяй лицо с фото."))] if ui.land else [pair(ui, "hands", w), knock(ui, 3), _cap(ui, "eye", D.t("Сверяй лицо с фото."))]
		5: return [_cap(ui, "talk", D.t("«Поручитель»: пассажир называет человека и одну мелочь.")), _cap(ui, "no", D.t("Поручитель путается, молчит или помнит похороны? Это тоже странность."), DK)]
		6: return [pair(ui, "quay", w), lab(ui, D.t("Чужих видно по дыханию: пара изо рта нет."), 19)]
	return []
