extends Node
## --tool=cardt: сколько мс стоит первый и второй раз открыть лист и стол
func _ready() -> void:
	var g: Node = get_parent().game; await get_tree().process_frame; if D.args.has("warm"): await g.warm()
	await get_tree().process_frame; await get_tree().process_frame; var ui: UI = g.ui
	if D.args.has("glyph"):
		var AB := "АБВГДЕЖЗИКЛМНОПРСТУФХЦЧШЩЭЮЯабвгдежзийклмнопрстуфхцчшщъыьэюя0123456789.,:;!?«»()—-№ёЁ"
		for f: Font in [ui.F1, ui.F2, ui.F3, ui.head]: for z in [16, 17, 18, 21, 22, 26, 34]: var t := Time.get_ticks_usec(); var l := Label.new(); l.add_theme_font_override("font", f); l.add_theme_font_size_override("font_size", z); l.text = AB; ui.add_child(l); await get_tree().process_frame; print("шрифт %d: %.1f" % [z, (Time.get_ticks_usec() - t) / 1000.0]); l.queue_free()
	g.G = g.FRESH.duplicate(true); g.G.night = 1
	for i in 3:
		await get_tree().process_frame; var t := Time.get_ticks_usec(); var pl: Control = g.plan(1, ["проба"], "", false); var t1 := Time.get_ticks_usec(); ui.card("НОЧЬ 2. ТЕСТ", "", [{"t": "Дальше", "c": "go"}], "", pl); var t2 := Time.get_ticks_usec(); await get_tree().process_frame; await get_tree().process_frame; print("лист %d: план %.1f, карта %.1f, показ %.1f" % [i, (t1 - t) / 1000.0, (t2 - t1) / 1000.0, (Time.get_ticks_usec() - t2) / 1000.0]); ui.modal.visible = false
	for i in 3:
		await get_tree().process_frame; var p := Folk.random("H", g.G); var t := Time.get_ticks_usec(); g.serve(p, g.man(p, 3, 1)); var t1 := Time.get_ticks_usec(); await get_tree().process_frame; await get_tree().process_frame; print("стол %d: %.1f, показ %.1f" % [i, (t1 - t) / 1000.0, (Time.get_ticks_usec() - t1) / 1000.0]); ui.clr()
	get_tree().quit()
