class_name Record extends RefCounted
## «Личное дело проводника»: бланк после концовки. Строки впечатываются, потом ложатся звание-штамп и отметки.
const MARKS := ["loaf", "nobody", "stove", "hand", "points", "glass", "full", "warm"]
static func rank(g: Node, k: String) -> int:
	var s: float = g.score(); var n: int = g.G.saved
	if k == "sea" and s >= Act3.SEA + 14 and g.G.left == 0: return 4
	if k in ["sea", "keeper"] and s >= Act3.SEA: return 3
	if k in ["sea", "keeper"] and n >= 12: return 2
	return 1 if n >= 6 else 0
static func earned(g: Node, k: String) -> Array:
	var G: Dictionary = g.G; var end := k in ["sea", "keeper", "fake", "loop"]; var L := [] # дошёл до пятой ночи
	if G.tim and "tolik" in g.home_list(): L.append("loaf")
	if end and G.left == 0: L.append("nobody")
	if end and G.cold == 0: L.append("stove")
	if G.pages.size() >= 4: L.append("hand")
	if g.got("lever"): L.append("points")
	if k in ["sea", "keeper"]:
		if G.glass == 1: L.append("glass")
		if G.helpers >= 6: L.append("full")
		if G.coal8: L.append("warm")
	return L
static func _row(ui: UI, a: String, b: String) -> Control:
	var h := HBoxContainer.new(); h.mouse_filter = Control.MOUSE_FILTER_IGNORE; h.add_theme_constant_override("separation", 8); var l: Label = ui._lab(19, UI.INK); l.text = a; h.add_child(l)
	var d: Label = ui._lab(19, Color(UI.INK, 0.45)); d.text = ".".repeat(90); d.clip_text = true; d.size_flags_horizontal = Control.SIZE_EXPAND_FILL; h.add_child(d); var r: Label = ui._lab(21, Color("#8c2415"), true); r.text = b; h.add_child(r); return h
static func show(g: Node, k: String, title: String) -> void:
	var ui: UI = g.ui; var S: Dictionary = g.S; var G: Dictionary = g.G; var got: Array = earned(g, k); var o: Variant = D.load_k("marks"); var had: Dictionary = o if o is Dictionary else {}; var fresh := got.filter(func(m): return not had.has(m)); for m: String in got: had[m] = 1
	D.save_k("marks", had); var best: Variant = D.load_k("rank"); var rk := rank(g, k); if best == null or int(best) < rk: D.save_k("rank", rk)
	var box := VBoxContainer.new(); box.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.size_flags_horizontal = Control.SIZE_EXPAND_FILL; box.add_theme_constant_override("separation", 5); var steps := []; var art: Control = box; var side := box
	if ui.land and not got.is_empty(): # широкий экран: отметки справа, без прокрутки
		var hb := HBoxContainer.new(); hb.mouse_filter = Control.MOUSE_FILTER_IGNORE; hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL; hb.add_theme_constant_override("separation", 26); side = VBoxContainer.new(); side.mouse_filter = Control.MOUSE_FILTER_IGNORE; side.size_flags_horizontal = Control.SIZE_EXPAND_FILL; side.add_theme_constant_override("separation", 5); hb.add_child(box); hb.add_child(side); art = hb
	for r: Array in [[D.t("Ночей в пути"), str(mini(int(G.night) + 1, 7))], [D.t("Довезено живых"), str(G.saved)], [D.t("Осталось на перронах"), str(G.left)], [D.t("Помогли в последнюю ночь"), str(G.helpers)] if k in ["sea", "keeper"] else [D.t("Выговоров"), str(mini(G.strikes, 3))], [D.t("Концовка"), title]]: var c := _row(ui, r[0], r[1]); box.add_child(c); steps.append([c, "tick", 0.28])
	var st: Label = ui._lab(34, UI.RED, true); st.text = S.ranks[rk][0]; st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; st.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; st.size_flags_horizontal = Control.SIZE_SHRINK_CENTER; st.custom_minimum_size.x = minf(340 if side != box else 380, ui.safe.size.x - 110); st.add_theme_stylebox_override("normal", UI.sb(Color(0, 0, 0, 0), UI.RED, 5, 8)); var gap := Control.new(); gap.custom_minimum_size.y = 6; gap.mouse_filter = Control.MOUSE_FILTER_IGNORE; box.add_child(gap); box.add_child(st); steps.append([st, "stamp", 0.75])
	var q: Label = ui._lab(17, UI.INK); q.text = S.ranks[rk][1]; q.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; box.add_child(q); steps.append([q, "", 0.5])
	for m: String in got: var l := VBoxContainer.new(); l.mouse_filter = Control.MOUSE_FILTER_IGNORE; l.add_theme_constant_override("separation", -3); var a: Label = ui._lab(21, Color("#8c2415"), true); a.text = S.marks[m][0] + (" — " + D.t("новая отметка") if m in fresh else ""); l.add_child(a); var b: Label = ui._lab(16, UI.INK); b.text = S.marks[m][1]; b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; l.add_child(b); side.add_child(l); steps.append([l, "pencil" if m in fresh else "tick", 0.45])
	var ct: Label = ui._lab(16, Color(UI.INK, 0.7)); ct.text = D.t("Отметок собрано: %d из %d") % [had.size(), MARKS.size()]; side.add_child(ct); steps.append([ct, "", 0.3]); for s: Array in steps: s[0].modulate.a = 0.0
	var tw := box.create_tween(); tw.tween_interval(0.45) # строки ложатся по одной
	for s: Array in steps:
		var c: Control = s[0]; tw.tween_callback(func(): if s[1] != "": Snd.fx(s[1], 0.0, -4.0))
		if c == st: tw.tween_callback(func(): c.pivot_offset = c.size / 2; c.rotation = -0.05; g.buzz(60)); tw.tween_property(c, "scale", Vector2.ONE, 0.14).from(Vector2(1.9, 1.9)); tw.parallel().tween_property(c, "modulate:a", 1.0, 0.08)
		else: tw.tween_property(c, "modulate:a", 1.0, 0.12)
		tw.tween_interval(s[2] - 0.12)
	await ui.card(D.t("ЛИЧНОЕ ДЕЛО ПРОВОДНИКА"), "", [{"t": D.t("Дальше"), "c": "go"}], "low", art)
