extends Node
## --tool=learn --learn=1 --joy=1 --out=папка [--skip=N]: новичок проходит обучение настоящими касаниями; снимок на каждой записке.
var t: Node; var g: Node; var ui: UI; var gd: Guide; var bad := 0
func touch(p: Vector2, down: bool) -> void:
	var e := InputEventScreenTouch.new(); e.position = p; e.pressed = down; get_viewport().push_input(e, true); var m := InputEventMouseButton.new(); m.button_index = MOUSE_BUTTON_LEFT; m.position = p; m.global_position = p; m.pressed = down; m.device = InputEvent.DEVICE_ID_EMULATION; get_viewport().push_input(m, true)
func drag(a: Vector2, b: Vector2, fr: int) -> void:
	touch(a, true); await t.fr(2)
	for i in fr: var e := InputEventScreenDrag.new(); e.position = a.lerp(b, minf(1.0, i / 6.0)) if fr < 60 else a.lerp(b, minf(1.0, i / 12.0)); get_viewport().push_input(e, true); await t.fr(1)
	touch(b, false); await t.fr(2)
func tap(p: Vector2) -> void: touch(p, true); await t.fr(3); touch(p, false); await t.fr(3)
func run(tool: Node) -> void:
	t = tool; g = t.game; ui = g.ui; gd = g.guide; t.add_child(self); await t.fr(5); D.cfg.learn = 1; g.play_new(); var last := 0; var idle := 0; var night := false; var skip := int(D.args.get("skip", "-1")); var tag := ""; var fin := false
	for step in int(D.args.get("steps", "2600")):
		await t.fr(2); idle += 1
		if idle > 500: print("НЕТ  застрял: записка «%s» вид %s busy %s окно %s модал %s стол %s" % [gd.txt, gd.mode, g.busy, not g.line.is_empty(), ui.modal.visible, ui.desk_p.visible]); await t.snap("stuck"); bad = 1; break
		if g.G.get("night", 0) == 0 and g.room == "w7" and g.on and not night: night = true; last = 0; tag = "n"; print("да   ночь началась")
		if ui.modal.visible:
			if not is_instance_valid(ui.card_p): continue
			var B := ui.modal_c.find_children("*", "Button", true, false); if B.size(): await t.fr(12); await t.snap("card%d" % step, 2); await tap(B[0].get_global_rect().get_center()); idle = 0
			continue
		if gd.mode != "" and gd.visible:
			if gd.n != last:
				last = gd.n; idle = 0; await t.snap("%s%02d" % [tag, gd.n], 14); print("да   ", gd.n, " ", gd.mode, " ", gd.txt)
				if gd.n == skip: await tap(gd.skip.get_center()); print("пропустил: ", gd.mode == "" and D.cfg.learn == 0); continue
				if gd.box.position.x < 0 or gd.box.end.x > ui.size.x or gd.box.end.y > ui.size.y or gd.hr.size.x > 0 and not gd.world and gd.box.intersects(gd.hr): print("НЕТ  записка налезла или вылезла: ", gd.box, " ", gd.hr); bad = 1
			if gd.mode == "ok": await tap(gd.box.get_center())
			elif gd.mode == "press" and gd.hr.size.x > 0: await tap(Vector2(20, ui.size.y * 0.4)); await tap(gd.hr.get_center())
			elif gd.bt(D.t("Купе %d").left(4)).size.x > 0: await tap(gd.bt(D.t("Купе %d").left(4)).get_center())
			elif "\u0434\u0436\u043e\u0439" in gd.txt or "stick" in gd.txt: await drag(ui.joy_o, ui.joy_o + Vector2(0, -60), 40)
			elif not gd.hole.is_valid(): await drag(Vector2(ui.size.x * 0.8, ui.size.y * 0.4), Vector2(ui.size.x * 0.45, ui.size.y * 0.4), 20)
			elif gd.world and gd.turn != 0: print("да   метка за краем, стрелка ", gd.turn, " yaw %.2f x %.2f z %.2f" % [g.yaw, g.X, g.Z], " чел ", g.act.map(func(q): return Vector2(q.x, q.z)).slice(0, 2), " место ", g.near().get("id", "")); var a := Vector2(ui.size.x * 0.8, ui.size.y * 0.4); var b := a - Vector2(ui.size.x * 0.09, 0); var tr: int = gd.turn; await drag(a if tr > 0 else b, b if tr > 0 else a, 12)
			elif gd.hr.size.x > 0: await tap(gd.hr.get_center() + (Vector2(0, 60) if gd.world else Vector2.ZERO)); await t.fr(10)
			continue
		if not g.line.is_empty(): await tap(ui.size * Vector2(0.5, 0.45)); idle = mini(idle, 300); continue
		if night and gd.mode == "" and gd.seen.is_empty() and last >= 4 or skip > 0 and D.cfg.learn == 0:
			print("да   дальше сам: можно ходить %s, часы идут %s" % [g.can(), g.clock_on and not gd.hold]); fin = true; break
		if not night and gd.only < 0 and g.can() and last > 0: # прошёл станцию: сразу в вагон
			var s0: float = g.sec; await t.fr(40); print("да   " if g.sec < s0 else "НЕТ  ", "часы пошли: %.1f → %.1f" % [s0, g.sec]); g.st_out.done(); last = 0; await t.fr(30)
	if not fin and not bad: bad = 1; print("НЕТ  не дошёл: записка %d «%s», busy %s, окно %s, карточка %s, комната %s, размер %s" % [gd.n, gd.txt, g.busy, not g.line.is_empty(), ui.modal.visible, g.room, ui.size])
	print("ИТОГ ОБУЧЕНИЕ: ", "всё работает" if bad == 0 else "есть ошибки"); get_tree().quit()
