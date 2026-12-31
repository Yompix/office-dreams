extends Node
## временная проверка помощника (только в копии)
var g: Node; var T: Node; var ui: UI
func touch(p: Vector2, d: bool, i := 0) -> void:
	var e := InputEventScreenTouch.new(); e.index = i; e.position = p; e.pressed = d; get_viewport().push_input(e, true); var m := InputEventMouseButton.new(); m.button_index = MOUSE_BUTTON_LEFT; m.position = p; m.global_position = p; m.pressed = d; m.device = InputEvent.DEVICE_ID_EMULATION; get_viewport().push_input(m, true)
func dragv(a: Vector2, b: Vector2, fr: int) -> void:
	touch(a, true); await T.fr(2)
	for i in fr: var e := InputEventScreenDrag.new(); e.position = a.lerp(b, minf(1.0, i / 6.0)); get_viewport().push_input(e, true); await T.fr(1)
	touch(b, false); await T.fr(2)
func night(n: int, who := ["singer", "nina", "prof", "clerk"]) -> void:
	g.G = g.FRESH.duplicate(true); g.G.night = n; g.run += 1; g.menu.close(); g.save(); g.a3.g = g; g.a3.reset(); g.lit = false
	g.G.cab = []; for i in 4: g.G.cab.append({"p": [], "lock": false})
	g.G.merge({"heat": 1.5, "stat": {"left": [], "killed": [], "clean": true}, "stock": {}, "used": {}, "over": false, "shift": "", "box": {}}, true)
	for i in who.size(): var p: Dictionary = Folk.random("R", g.G) if who[i] == "R" else Folk.story(who[i], n); p.st = "in"; p.seat = i / 4; p.req = ""; g.G.cab[i % 4].p.append(p)
	D.cfg.learn = 0; g.night(); var t := 0
	while t < 900 and (not g.on or g.busy):
		await T.fr(3); t += 3
		if ui.modal.visible: ui.modal_c.find_children("*", "Button", true, false)[-1].pressed.emit()
		if not g.line.is_empty(): g.tap_say()
	g.ev = []; g.sc.q = []; for x in g.alive(): x.p.next = 9.0; x.p.req = ""
	ui.slip_off(); print("ночь ", n, " готова: on ", g.on, " busy ", g.busy)
func run(t: Node) -> void:
	T = t; g = T.game; ui = g.ui; await T.fr(5); seed(5); D.cfg.vib = 0; await call(str(D.args.get("what", "read"))); get_tree().quit()
func read() -> void: # третий выговор + журнал из паузы
	await night(1); g.G.strikes = 2; g.strike("проверка"); await T.fr(10); g.pause(); await T.fr(5); print("меню ", g.menu.visible, " ", g.menu.mode); g.menu._pick(1); await T.fr(20); print("журнал: reading ", g.reading, " modal ", ui.modal.visible)
	await T.fr(160); print("через 5 с: reading ", g.reading, " Snd.hold ", Snd.hold, " modal ", ui.modal.visible, " концовка ", is_instance_valid(g.fin), " end ", g.end_k)
	var c := 0
	while c < 3000 and not ui.modal.visible: await T.fr(10); c += 10; if c in [300, 900]: await T.snap("read%d" % c, 1); print("  линия: ", g.line.get("t", -1), " done ", g.line.get("done", "-"))
	print("бланк открылся через кадров ", c, " modal ", ui.modal.visible)
func joy() -> void:
	await night(1); g.X = 6.0; g.yaw = 1.57; await T.fr(10); var o: Vector2 = ui.joy_o; var d0: float = g.dist; await dragv(o, o + Vector2(0, -60), 20); print("без реплики прошёл ", snappedf(g.dist - d0, 0.01), " джойстик ", o, " экран ", ui.size)
	g.X = float(D.args.get("x", "6")); if D.args.has("x"): g.Z = 0.75; g.yaw = 0.0
	g.sc.call_lure(); await T.fr(10); print("реплика ", ui.say_p.get_global_rect(), " накрывает джойстик: ", ui.say_p.get_global_rect().has_point(ui.joy_o)); await T.snap("joy", 4); d0 = g.dist; await dragv(ui.joy_o, ui.joy_o + Vector2(0, -60), 20); print("при реплике прошёл ", snappedf(g.dist - d0, 0.01), " строка ещё есть ", not g.line.is_empty())
	var n := 0; while not g.line.is_empty() and n < 900: await T.fr(1); n += 1
	print("окно само ушло через кадров ", n)
func quit() -> void: # выход в меню во время благодарности
	await night(1); var a: Dictionary = g.act.filter(func(q): return q.p.has("key") and not q.has("gleb"))[0]; a.p.req = "sit"; g.X = 6.0; g.Z = 1.9; g.use({"go": g.talk.bind(a)}); await T.fr(20)
	for i in 60:
		await T.fr(4)
		if not g.line.is_empty(): g.tap_say()
		for b: Button in ui.desk.find_children("*", "Button", true, false): if b.text.begins_with(D.t("Посидеть рядом")): b.pressed.emit(); i = 99
		if a.p.get("askd", "") != "" and a.p.req == "": break
	print("просьба ", a.p.req, " line ", not g.line.is_empty()); await T.fr(5); g.pause(); await T.fr(5); g.menu._pick(3); await T.fr(12); print("меню ", g.menu.mode, " записка видна ", ui.slip_p.visible, " «", ui.slip_t.text, "»"); print("место записки ", ui.slip_p.position, ui.slip_p.modulate, ui.ink.visible); for i in 4: await T.snap("quit%d" % i, 10); print("место ", ui.slip_p.position, ui.slip_p.visible)
func hunted() -> void: # охотник дошёл, пока говоришь
	await night(3, ["singer", "nina", "R"]); g.G.batt = int(D.args.get("batt", "1")); g.X = 6.0; g.Z = 0.75; var a: Dictionary = g.act.filter(func(q): return q.p.get("rider", false))[0]; g.hunt(); a.me = true; print("охота ", g.hunting); await T.fr(5)
	var s: Dictionary = g.act.filter(func(q): return q.p.get("key", "") == "singer")[0]; g.use({"go": g.talk.bind(s)}); var n := 0
	while n < 3000 and a.get("eat", 0.0) < 1.7: await T.fr(5); n += 5; if not g.line.is_empty(): g.tap_say()
	print("говорим ", n / 30, " с, у охотника eat ", a.get("eat", 0)); await T.snap("hunted_talk", 1)
	for b: Button in ui.desk.find_children("*", "Button", true, false): if b.text.begins_with(D.t("Уйти")): b.pressed.emit()
	await T.fr(1); for i in 30: await T.fr(1); if g.cine == g.run: print("пойман через кадров после «Уйти»: ", i + 1); break
	await T.fr(60); print("заряд ", g.G.get("batt"), " over ", g.G.get("over"))
func helper() -> void: # помощник исчезает в начале следующей волны
	await night(6, ["singer", "nina", "prof", "clerk"]); g.a3.order(); var p := Folk.random("H", g.G); p.st = "in"; g.a3.extra.append(p); g.X = 13.0; g.yaw = 1.57; var i := 0; for q in D.S.waves.size(): if D.S.waves[q].post == "door": i = q
	g.a3.begin(i); await T.fr(20); g.busy = true; g.a3.helped(p); await T.fr(40); g.tap_say(); g.tap_say(); await T.fr(20); g.busy = false; g.walk_view(); print("волна пуста ", g.a3.wave.is_empty(), " помощник ", g.act.filter(func(q): return q.has("helper")).map(func(q): return [q.x, q.z]))
	g.yaw = 1.57; await T.snap("help0", 60); var j := 0; for q in D.S.waves.size(): if D.S.waves[q].post == "people": j = q
	g.a3.begin(j); await T.snap("help1", 1); await T.snap("help2", 4); await T.snap("help3", 30); print("следующая волна ", D.S.waves[j].post, " помощников ", g.act.filter(func(q): return q.has("helper")).size())
func pair() -> void: # две волны подряд, как в игре (пауза 1,5 с): помощник первой ещё в коридоре
	await night(6, ["major", "nina", "prof", "clerk", "singer", "switcher"])
	print(D.S.help.keys().map(func(k): return [k, D.S.help[k][0]]))
	g.a3.sq = 2; g.a3.begin(pst("light")); await T.fr(20); g.use({"go": g.a3.panel}); await T.fr(20); await yes("Позвать"); await T.fr(40); g.tap_say(); g.tap_say(); await T.fr(10); await T.fr(60); g.tap_say(); g.tap_say()
	g.a3.begin(pst("people")); await T.fr(120); g.tap_say(); g.tap_say(); g.X = 8.7; g.use({"go": g.a3.panel}); await T.fr(20); await yes("Позвать"); await T.fr(20)
	print("проводник ", g.X, " ", g.Z, " в коридоре ", g.act.filter(func(q): return q.room == "w7" and q.z < 1.3).map(func(q): return [q.p.get("name", q.key), snappedf(q.x, 0.1), snappedf(q.z, 0.1), q.has("helper")])); await T.snap("pair", 4)
func yes(t: String) -> void:
	for b: Button in ui.desk.find_children("*", "Button", true, false): if b.text.begins_with(t): print("жму ", b.text); b.pressed.emit(); return
func cards() -> void: # карточки и записка на столе лёжа/стоя: выговор при полном наборе проверок
	g.G = g.FRESH.duplicate(true); g.G.night = 3; g.G.money = 90; g.G.batt = 1; g.run += 1; g.menu.close(); D.cfg.learn = 0; g.station(); var t := 0
	while t < 1500 and not (g.can() and g.clock_on):
		await T.fr(3); t += 3
		if ui.modal.visible: ui.modal_c.find_children("*", "Button", true, false)[-1].pressed.emit()
		if not g.line.is_empty(): g.tap_say()
	var a: Dictionary = g.act.filter(func(q): return q.p.get("key", "") == "major")[0]; g.X = a.x - 1.0; g.Z = maxf(0.7, a.z - 0.8); g.use({"go": g.meet.bind(a)}); while not ui.desk_p.visible: await T.fr(2)
	await T.fr(40); await T.snap("desk", 2); for k in ["Фонарь", "Багаж", "Руки"]: await yes(k); await T.fr(12); await T.snap("chk_" + k, 2); while g.sv.busy: await T.fr(2)
	await T.snap("chips", 6); await yes("Отказать"); await T.fr(60); await T.snap("strike", 2); await T.fr(200); await T.snap("after", 2)

func pst(n: String) -> int:
	for q in D.S.waves.size(): if D.S.waves[q].post == n: return q
	return 0
func trio() -> void: # дверь, 6 с паузы, люди
	await night(6, ["nina", "major", "prof", "clerk", "singer", "switcher"]); g.a3.sq = 0; g.a3.begin(pst("door")); await T.fr(20); g.X = 14.0; g.use({"go": g.a3.panel}); await T.fr(30); await yes("Позвать: Рев"); await T.fr(60); g.tap_say(); g.tap_say(); await T.fr(6); print("разрыв ", g.a3.gap)
	await T.fr(180); g.a3.begin(pst("people"))
	for s in [3, 3, 3]:
		await T.fr(s * 30); if not g.line.is_empty(): g.tap_say(); g.tap_say()
		print(g.act.filter(func(q): return q.room == "w7" and q.z < 1.3).map(func(q): return [q.p.get("name", q.key), snappedf(q.x, 0.1), snappedf(q.z, 0.1), q.get("leave", 0)]))
		if s == 3 and g.act.any(func(q): return q.p.get("key", "") == "major" and q.x < 10.6): break
	g.X = 8.7; g.use({"go": g.a3.panel}); await T.fr(20); await yes("Позвать"); await T.fr(20); print("итог ", g.act.filter(func(q): return q.room == "w7" and q.z < 1.3).map(func(q): return [q.p.get("name", q.key), snappedf(q.x, 0.1), snappedf(q.z, 0.1)])); await T.snap("trio", 4)
func ends() -> void: # заставки концовок: пропуск, пауза, повтор ночи, выход и продолжение
	for k in ["knock", "fired", "empty", "loop"]:
		await night(2); g.G.over = true; g.ending(k); await T.fr(60); g.pause(); await T.fr(20); var c := 0
		while not ui.modal.visible and c < 900: await T.fr(5); c += 5
		print(k, ": бланк через ", c); await T.fr(60); await T.snap("e_" + k, 2); ui.modal_c.find_children("*", "Button", true, false)[-1].pressed.emit(); await T.fr(40); await T.snap("f_" + k, 2)
		var B := ui.modal_c.find_children("*", "Button", true, false); print("  кнопки ", B.map(func(b): return b.text)); var b0: Array = B.filter(func(b): return b.text.begins_with(D.t("Повторить эту ночь")) or b.text.begins_with(D.t("Вернуться"))); if b0.size(): b0[0].pressed.emit(); await T.fr(80); print("  после повтора: ночь ", g.G.get("night"), " on ", g.on, " бар ", ui.bar.visible, " over ", g.G.get("over"), " save ", D.load_k("save") is Dictionary)
func slipl() -> void: # выговор лёжа: где записка
	g.G = g.FRESH.duplicate(true); g.G.night = 3; g.G.money = 90; g.G.batt = 1; g.run += 1; g.menu.close(); D.cfg.learn = 0; g.station(); var t := 0
	while t < 1500 and not (g.can() and g.clock_on):
		await T.fr(3); t += 3
		if ui.modal.visible: ui.modal_c.find_children("*", "Button", true, false)[-1].pressed.emit()
		if not g.line.is_empty(): g.tap_say()
	var id: String = D.args.get("who", "major"); var a: Dictionary = g.act.filter(func(q): return q.p.get("key", "") == id or id == "F" and q.p.get("flaw", "") in ["name", "date", "to"])[0]; g.X = a.x - 1.0; g.Z = maxf(0.7, a.z - 0.8); g.use({"go": g.meet.bind(a)}); while not ui.desk_p.visible: await T.fr(2)
	await T.fr(40)
	if id == "F": await yes("Новый"); await T.fr(3)
	else: await yes("Отказать")
	for i in 12: await T.fr(10); print(i, " видна ", ui.slip_p.visible, " место ", ui.slip_p.position, " размер ", ui.slip_p.size, " стол ", ui.desk_p.visible, " «", ui.slip_t.text, "»"); if i == 5: await T.snap("slip_" + id, 1)
func slips() -> void: # разные записки подряд при открытом столе
	await night(1); g.on = false; g.busy = true; ui.slip("СНАЧАЛА", "Одна записка без стола, чтобы лист уже был свёрстан."); await T.fr(30); print("без стола ", ui.slip_p.position); ui.slip_off(); ui.add(ui.note("стол")); await T.fr(40)
	for q in [["ВЫГОВОР 1 из 3", "Причина: отказ ревизору дороги. Три выговора, и снимут с поезда."], ["НОВЫЙ БИЛЕТ", "–12 лютов. Имя, станция и число верные."], ["ОСМОТР", "Сначала посвети в глаза."], ["ЗРАЧОК", "Сжался. Живой глаз."], ["ВЫГОВОР 2 из 3", "Причина: паспорт просрочен."]]:
		ui.slip(q[0], q[1]); await T.fr(12); print(q[0], " y=", ui.slip_p.position.y, " высота ", ui.slip_p.size.y, " экран ", ui.size); await T.fr(130)
	ui.clr(); await T.fr(10); ui.slip("БЕЗ СТОЛА", "Снова обычная"); await T.fr(12); print("без стола ", ui.slip_p.position)
func hunt2() -> void: # пойман, пауза посреди испуга, выход, потом обычный стук
	await night(3, ["singer", "nina", "R", "R"]); g.G.batt = 0; g.G.heat = 0.0; for a in g.act: if a.p.get("rider", false): a.x = 7.0
	var L: Array = g.act.filter(func(q): return q.p.get("rider", false)); g.X = 9.0; g.caught(L[0]); await T.fr(40); g.pause(); await T.fr(5); print("в испуге: меню ", g.menu.visible, " пауза ", get_tree().paused); g.menu._pick(0); await T.fr(12); print("over ", g.G.get("over"), " by_hunt ", g.by_hunt); g.pause(); await T.fr(3); g.menu._pick(3); await T.fr(40); print("в меню: ", g.menu.mode, " by_hunt ", g.by_hunt, " сохранение ", D.load_k("save") is Dictionary)
	await night(3); g.G.over = true; g.ending("knock"); await T.fr(60); g.fin.stop(); var c := 0
	while not ui.modal.visible and c < 900: await T.fr(5); c += 5
	ui.modal_c.find_children("*", "Button", true, false)[-1].pressed.emit(); await T.fr(30); print("бланк после стука в дверь: ", ui.modal_c.find_children("*", "Label", true, false)[0].text, " | ждали ", D.S.ends.knock[0], ", погоня ", D.S.caught[0])
func rot() -> void: # поворот посреди сцен, журнал, разговор, занятый стол
	await night(2); var a: Dictionary = g.act.filter(func(q): return q.p.has("key") and not q.has("gleb"))[0]; g.X = 6.0; g.Z = 1.9; g.use({"go": g.talk.bind(a)}); await T.fr(40); g.tap_say(); g.tap_say(); await T.fr(20)
	for k in 3: get_tree().root.size = Vector2i(1170, 540) if k % 2 == 0 else Vector2i(540, 1170); await T.fr(20); print("размер ", ui.size, " лёжа ", ui.land, " стол ", ui.desk_p.get_global_rect(), " окно ", ui.say_p.visible); await T.snap("rot%d" % k, 4)
	for b: Button in ui.desk.find_children("*", "Button", true, false): if b.text.begins_with("Высадить"): b.pressed.emit()
	await T.fr(20); await T.snap("rot3", 4); get_tree().root.size = Vector2i(540, 1170); await T.fr(20); await T.snap("rot4", 4)
