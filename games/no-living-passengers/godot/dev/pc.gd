extends Node
## Проверка управления на ПК: настоящие события мыши, клавиш и геймпада, как у игрока. --tool=pc --out=папка
var g: Node; var bad := 0
func w(s: float) -> void: await get_tree().create_timer(s).timeout
func ok(t: String, c: bool) -> void: print(("да   " if c else "НЕТ  ") + t); if not c: bad += 1
func key(k: Key, hold := 0.05) -> void:
	for p in [true, false]: var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = p; Input.parse_input_event(e); await w(hold if p else 0.03)
func joy(b: JoyButton) -> void:
	for p in [true, false]: var e := InputEventJoypadButton.new(); e.button_index = b; e.pressed = p; e.pressure = 1.0 if p else 0.0; Input.parse_input_event(e); await w(0.05)
func axis(a: JoyAxis, v: float) -> void: var e := InputEventJoypadMotion.new(); e.axis = a; e.axis_value = v; Input.parse_input_event(e)
func look(d: Vector2) -> void: var e := InputEventMouseMotion.new(); e.relative = d; e.screen_relative = d; e.position = Vector2(get_window().size) / 2; Input.parse_input_event(e); await w(0.05)
func mouse(b: MouseButton) -> void:
	for p in [true, false]: var e := InputEventMouseButton.new(); e.button_index = b; e.pressed = p; e.position = Vector2(get_window().size) / 2; Input.parse_input_event(e); await w(0.05)
func shot(n: String) -> void: await w(0.2); if D.args.has("out"): get_viewport().get_texture().get_image().save_png("%s/%s.png" % [D.args.out, n])
func run(tool: Node) -> void:
	g = tool.game; tool.add_child(self); seed(7); var pc: Pc = g.pc; ok("режим ПК включён", pc != null); if pc == null: get_tree().quit(1); return
	if D.args.has("night"): await night(pc); print("ИТОГ ночь: не прошло %d" % bad); get_tree().quit(); return
	g.splash(); await w(0.6); await key(KEY_SPACE); await w(0.8); ok("заставка пропускается клавишей", not g.splash_on and g.menu.visible); await w(1.5)
	await key(KEY_DOWN); await key(KEY_DOWN); await shot("menu"); var R: Array = g.menu.list_f.rows; ok("стрелки в меню: %s" % R[pc.row].id, R[pc.row].id == "set")
	await key(KEY_ENTER); await w(0.8); ok("Enter открыл настройки", g.menu.mode == "set"); var m0 := int(D.cfg.mus); await key(KEY_DOWN); await key(KEY_DOWN); await key(KEY_DOWN); await key(KEY_LEFT); await w(0.4); ok("громкость стрелками %d → %d" % [m0, D.cfg.mus], int(D.cfg.mus) == m0 - 1); await key(KEY_RIGHT); await w(0.4); await shot("set"); await key(KEY_ESCAPE); await w(0.3); ok("Esc назад в меню", g.menu.mode == "main")
	await key(KEY_ESCAPE); await w(0.2); ok("Esc из меню не закрывает игру", g.menu.mode == "main")
	g.G = g.FRESH.duplicate(true); g.G.night = 0; g.run += 1; g.menu.close(); g.go(false)
	var t := 0.0
	while not pc.walking() and t < 40: await w(0.15); t += 0.15; await key(KEY_SPACE); if g.ui.modal.visible and t > 0: await shot("rules"); await key(KEY_1)
	ok("дошёл до перрона с клавиатуры за %.0f с" % t, pc.walking()); await w(0.3); ok("курсор захвачен", Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or DisplayServer.get_name() == "headless")
	var y0: float = g.yaw; await look(Vector2(60, 0)); await look(Vector2(60, 0)); ok("мышь поворачивает без кнопки", absf(g.yaw - y0) > 0.05); await look(Vector2(-120, 0))
	var p0 := Vector2(g.X, g.Z); await key(KEY_W, 0.5); ok("W идёт", p0.distance_to(Vector2(g.X, g.Z)) > 0.2)
	p0 = Vector2(g.X, g.Z); axis(JOY_AXIS_LEFT_Y, 0.9); await w(0.5); axis(JOY_AXIS_LEFT_Y, 0.0); await w(0.2); ok("стик идёт", p0.distance_to(Vector2(g.X, g.Z)) > 0.2); p0 = Vector2(g.X, g.Z); await w(0.3); ok("стик отпущен — стоит", p0.distance_to(Vector2(g.X, g.Z)) < 0.01)
	y0 = g.yaw; axis(JOY_AXIS_RIGHT_X, 0.9); await w(0.3); axis(JOY_AXIS_RIGHT_X, 0.0); ok("правый стик смотрит", absf(g.yaw - y0) > 0.05)
	var s: Array = g.spots_c.filter(func(q): return str(q.id).begins_with("p") and q.mark); g.go_spot(s[0], false) if false else null
	g.goal = {"way": g.route("perron", g.X, g.Z, s[0].x - 0.9, s[0].z + 0.5), "yaw": 0.0}; t = 0.0
	while not g.goal.is_empty() and t < 9: await w(0.1); t += 0.1
	g.yaw = atan2(s[0].x - g.X, s[0].z - g.Z); await w(0.2); await shot("near"); ok("рядом есть кого позвать: %s" % g.ui.act.t, g.ui.act.show); await mouse(MOUSE_BUTTON_LEFT); await w(0.3); ok("левая кнопка начала проверку", not pc.walking()); t = 0.0
	while not (g.ui.desk_p.visible and pc.btns().size() > 2) and t < 14: await w(0.2); t += 0.2; await key(KEY_SPACE)
	await w(0.6); ok("документы на столе, курсор свободен", g.ui.desk_p.visible and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE); await key(KEY_DOWN); await key(KEY_DOWN); await shot("desk"); ok("стрелки ходят по документам: %d" % pc.sel, pc.sel >= 0)
	await joy(JOY_BUTTON_DPAD_DOWN); await shot("pad"); ok("геймпад включился", pc.pad)
	var B: Array = pc.btns().filter(pc.plain); var i := -1; for k in B.size(): if B[k].text.begins_with(D.t("Отказать")): i = k
	ok("у «Отказать» есть цифра %d" % (i + 1), i >= 0 and i < 9); await key((KEY_1 + i) as Key); await w(0.15); ok("цифра нажала кнопку", g.ui.stamp_l.visible and g.ui.stamp_l.text == D.t("ОТКАЗ"))
	t = 0.0
	while not pc.walking() and t < 14: await w(0.2); t += 0.2; await key(KEY_SPACE); if g.ui.modal.visible: await key(KEY_1)
	await key(KEY_ESCAPE); await w(0.4); ok("Esc ставит паузу", g.menu.mode == "pause"); await shot("pause"); var X0: float = g.X; await key(KEY_W, 0.3); ok("на паузе не ходит", X0 == g.X); await key(KEY_ESCAPE); await w(0.3); ok("Esc снимает паузу", not g.menu.visible and pc.walking())
	await joy(JOY_BUTTON_START); await w(0.3); ok("Start — пауза", g.menu.mode == "pause"); await joy(JOY_BUTTON_B); await w(0.3); ok("B — назад", not g.menu.visible)
	await night(pc)
	print("ИТОГ ПК: ", "всё работает" if bad == 0 else "не прошло %d" % bad); get_tree().quit()
func night(pc: Pc) -> void:
	g.menu.close(); g.G = g.FRESH.duplicate(true); g.run += 1; g.G.used = {}; g.G.stat = {"left": [], "killed": [], "clean": true}; g.G.heat = 2.0; g.G.cab = []
	for i in 4: g.G.cab.append({"p": [], "lock": false})
	for q in 2: var p: Dictionary = Folk.random("H", g.G); p.seat = q; g.G.cab[q].p.append(p)
	g.night(); var t := 0.0
	while not (pc.walking() and g.room == "w7") and t < 45: await w(0.2); t += 0.2; await key(KEY_SPACE); if g.ui.modal.visible: await key(KEY_1)
	g.G.batt = 5; ok("ночь: можно ходить через %.0f с" % t, pc.walking()); await mouse(MOUSE_BUTTON_RIGHT); await w(0.3); ok("правая кнопка — фонарь", g.beam > 0); await shot("night")
