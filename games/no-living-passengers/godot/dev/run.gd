extends Node
## Прохождение для видео: --tool=run --joy=1 --night=0…6 [--seed=N]. Играет как живой человек: ходит, читает, касается экрана настоящими касаниями.
## Каждая ночь — отдельный запуск с обычного сохранения игры (user://save.json), в конце ночи игра сохраняется сама. Метки времени для монтажа: строки «МЕТКА кадр что».
var g: Node; var ui: UI; var N := 0; var top := CanvasLayer.new(); var fin := Control.new(); var P := Vector2(-99, -99); var pa := 0.0; var down := false
var once := {}; var tool_n := 0; var last := ""; var last_n := 0; var ended := false; var fall := 0; var quietf := 0
func mark(k: String) -> void: print("МЕТКА %d %s" % [Engine.get_process_frames(), k])
func w(s: float) -> void: await get_tree().create_timer(s).timeout
func first(k: String) -> bool: var b := not once.has(k); once[k] = 1; return b
# ---------- палец
func _draw_f() -> void:
	if pa <= 0.01: return
	var r := 15.0 if down else 15.0 + (1.0 - pa) * 16.0; fin.draw_circle(P, r, Color(0.89, 0.84, 0.7, 0.32 * pa)); fin.draw_arc(P, r, 0, TAU, 40, Color(0.89, 0.84, 0.7, 0.9 * pa), 2.0, true); fin.draw_arc(P, r + 2.0, 0, TAU, 40, Color(0.04, 0.05, 0.07, 0.6 * pa), 1.5, true)
func _process(dt: float) -> void: pa = 1.0 if down else maxf(0.0, pa - dt * 2.8); fin.queue_redraw()
func ev(p: Vector2, d: bool) -> void:
	var e := InputEventScreenTouch.new(); e.position = p; e.pressed = d; get_viewport().push_input(e, true); var m := InputEventMouseButton.new(); m.button_index = MOUSE_BUTTON_LEFT; m.position = p; m.global_position = p; m.pressed = d; m.device = InputEvent.DEVICE_ID_EMULATION; get_viewport().push_input(m, true)
func tap(p: Vector2) -> void: P = p; down = true; await w(0.1); ev(p, true); await w(0.1); ev(p, false); down = false; await w(0.07)
func show_tap(p: Vector2) -> void: P = p; down = true; await w(0.15); down = false
func click(b: BaseButton) -> void:
	if b == null or not is_instance_valid(b): return
	if ui.desk_s and ui.desk.is_ancestor_of(b): ui.desk_s.ensure_control_visible(b)
	await w(0.06); if not is_instance_valid(b): return
	var hit := [false]; var f := func(): hit[0] = true
	b.pressed.connect(f); await tap(b.get_global_rect().get_center())
	if is_instance_valid(b): b.pressed.disconnect(f); if not hit[0] and not b.disabled: fall += 1; print("мимо кнопки: ", b.get("text"), " ", b.get_global_rect()); b.pressed.emit()
func bt(t: String) -> Button:
	for b in ui.desk.find_children("*", "Button", true, false): if b.text.begins_with(t) and not b.disabled and b.is_visible_in_tree(): return b
	return null
func near_t() -> void: pass
# ---------- чтение
func speech() -> void: # слушает до конца, потом касается; чужие реплики без ожидания сами уйдут
	var l: Dictionary = g.line; var t := 0.0
	while g.line == l and not l.is_empty() and not l.done and t < 40: await w(0.1); t += 0.1
	if g.line == l and l.get("wait", false): await w(0.45); if g.line == l: await tap(ui.size * Vector2(0.5, 0.86) if ui.say_p.visible == false else ui.say_p.get_global_rect().get_center())
func card() -> void:
	var o: Array = ui.modal.get_meta("o"); var L: Array = ui.modal_c.find_children("*", "Label", true, false); var t: String = L[0].text if L.size() else ""; var n := 0; for q in ui.modal_c.find_children("*", "RichTextLabel", true, false): n += q.get_parsed_text().length()
	for q in L: n += q.text.length()
	mark("карта " + t); var k := 0
	if g.end_k != "" and o[-1].t == D.t("В главное меню"):
		ended = true; mark("КОНЕЦ " + g.end_k); print("ИТОГ: %s, довезено %s, оставлено %s, счёт %.1f" % [g.end_k, g.G.saved, g.G.left, g.score()]); await w(11.0); k = o.size() - 1
	elif t == "ОТКРЫТЬ?": await w(1.6); k = 0 if kn_r else 1
	elif t == "БИЛЕТА НЕТ":
		await w(2.0)
		while o[k].get("d", false): k += 1
	else: await w(clampf(n * 0.024, 1.6, 7.0))
	if not ui.modal.visible: return
	for b: Button in ui.modal.find_children("*", "Button", true, false): if b.text.begins_with(o[k].t) and b.is_visible_in_tree(): await click(b); break
	var c := 0.0
	while ui.modal.visible and ui.modal.get_meta("o") == o and c < 2: await w(0.1); c += 0.1
var kn_r := false
# ---------- ход
func run(tool: Node) -> void:
	g = tool.game; ui = g.ui; tool.add_child(self); top.layer = 60; add_child(top); fin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); fin.mouse_filter = Control.MOUSE_FILTER_IGNORE; fin.draw.connect(_draw_f); top.add_child(fin)
	N = int(D.args.get("night", "0")); D.cfg.learn = 0; D.cfg.mus = 3; D.cfg.voi = 5; D.cfg.snd = 4; D.cfg.vib = 0; Snd.apply(); seed(int(D.args.get("seed", "21")) * 100 + N); Folk.bags = {}; var b: Variant = D.load_k("bags"); if b is Dictionary and N: Folk.uid = int(b.uid); for k in b.bags: Folk.bags[k] = (b.bags[k] as Array).map(func(x): return int(x)) if b.bags[k] is Array else int(b.bags[k])
	if N == 0:
		D.save_k("save", null); mark("заставка"); g.splash(); while g.splash_on: await w(0.1)
		mark("меню"); await w(3.4)
		for i in g.menu.list_f.rows.size(): if g.menu.list_f.rows[i].id == "new": await show_tap(g.menu.list_f.get_global_transform() * (g.menu.list_f.line(i) as Rect2).get_center())
		g.menu.close(); g.play_new()
	else: g.menu.close(); g.play_cont("save" if D.load_k("save") is Dictionary else "chk") # погиб — «Повторить эту ночь»
	mark("старт %d" % N); var idle := 0.0
	while true:
		if ended: break
		if int(g.G.get("night", N)) != N: mark("конец ночи"); D.save_k("bags", {"uid": Folk.uid, "bags": Folk.bags}); await w(0.8); break
		var did := true
		if ui.modal.visible: await card()
		elif not g.line.is_empty() and not (serving() and g.line.done): await speech()
		elif serving(): await inspect()
		elif ui.desk_p.visible and not g.a3.wave.is_empty() and bt("Отойти"): await w(1.4); var hb: Array = ui.desk.find_children("*", "Button", true, false).filter(func(x): return not x.disabled); mark("помощь " + hb[0].text); await click(hb[0]); await w(0.4)
		elif ui.desk_p.visible and bt(D.S.ebba.b[0]): await w(2.0); await click(bt(D.S.ebba.b[0])); await w(0.4)
		elif ui.desk_p.visible and bt(D.S.round.b[1]): await w(1.4); await click(bt(D.S.round.b[1])); await w(0.4)
		elif ui.desk_p.visible and bt("Дыхнуть"): await w(1.2); mark("зеркало"); await click(bt("Дыхнуть"))
		elif ui.desk_p.visible and bt("Купе"): await seat()
		elif ui.desk_p.visible and ui.desk.find_children("*", "Button", true, false).any(func(x): return x.text.begins_with("Чай с сахаром")): await shop()
		elif ui.desk_p.visible and bt("Уйти"): await topics()
		elif g.can() and g.room == "perron": await perron()
		elif g.can(): await night()
		else: did = false
		idle = 0.0 if did else idle + 0.05; if idle > 45: print("ЗАСТРЯЛ комната %s busy %s on %s кнопки %s" % [g.room, g.busy, g.on, ui.desk.find_children("*", "Button", true, false).map(func(x): return x.text)]); break
		await w(0.05)
	if ended: await w(3.5); g.menu.open("ends"); mark("список концовок"); await w(4.5)
	mark("стоп"); print("мимо кнопок ", fall); get_tree().quit()
func serving() -> bool: return not g.sv.is_empty() and not g.sv.over and ui.desk_p.visible and bt("Впустить") != null
func go(id: String) -> bool: # подойти и сделать: касание по месту, проводник идёт сам, как у игрока
	var s := spot(id); if s.is_empty() or s.get("off", false): return false
	last_n = last_n + 1 if id == last else 0; last = id
	if last_n > 3: skip[id] = g.T; last_n = 0; return false
	var q: Vector3 = g.w3.project(Vector3(s.x, s.get("y", 1.2), s.z)); if q.z > 0 and q.x > 0.05 and q.x < 0.95 and q.y > 0.1 and q.y < 0.9: await show_tap(Vector2(q.x, q.y) * ui.size)
	g.go_spot(s); var t := 0.0; var h: bool = g.hunting
	while not g.busy and t < 16 and g.can():
		if g.goal.is_empty() and t > 0.3: break
		if g.hunting and not h: g.goal = {}; return true
		await w(0.05); t += 0.05
	await w(0.06)
	if g.busy: mark("дело " + id); return true
	if g.can() and id.begins_with("cab"): mark("дело " + id); return true
	var s2 := spot(id); if g.can() and s2.size() and Vector2(s2.x - g.X, s2.z - g.Z).length() < 2.4: await face(s2.x, s2.z, 0.3); g.use(s2); mark("дело " + id)
	return true
var skip := {}
func spot(id: String) -> Dictionary:
	for s in g.spots_c: if s.id == id: return s
	return {}
func face(x: float, z: float, s := 0.35) -> void:
	var t := 0.0
	while t < s: var d := get_process_delta_time(); t += d; g.yaw = lerp_angle(g.yaw, atan2(x - g.X, z - g.Z), minf(1.0, d * 9.0)); await get_tree().process_frame
# ---------- перрон
func perron() -> void:
	var ps: Array = g.spots_c.filter(func(s): return str(s.id).begins_with("p") and s.id != "piano" and s.get("mark", false)); var low: bool = g.sec < 32
	if first("оглядеться"): var y: float = g.yaw; await face(g.X + 6, g.Z + 6, 0.9); await face(g.X + sin(y), g.Z + cos(y), 0.6)
	if ps.size() and not low:
		ps.sort_custom(func(a, b): return rank(a) < rank(b)); await go(ps[0].id); return
	if g.sec > 55 or N < 4 and g.sec > 45:
		if spot("board").get("mark", false) and first("board"): await go("board"); return
		if spot("det").size() and first("det"): await go("det"); return
		if g.coal_left and g.G.coal < 3 and first("coal"): await go("coal"); return
	if spot("shop").size() and first("shop"): await go("shop"); return
	await go("door")
func rank(s: Dictionary) -> float: var a: Dictionary = g.act.filter(func(q): return "p" + str(q.p.get("id", -1)).trim_suffix(".0") == s.id)[0]; return s.x + (100.0 if a.p.get("key", "") == "vera7" else 50.0 if a.p.get("final", false) else 0.0)
func hear(mx := 9.0) -> void: # дослушать ответ за столом
	var t := 0.0; await w(0.15)
	while not g.line.is_empty() and not g.line.done and t < mx: await w(0.1); t += 0.1
	await w(0.35)
func check(t: String) -> void:
	var b: Button = null; for x in ui.desk.find_children("*", "Button", true, false): if x.has_meta("t") and x.get_meta("t") == t and not x.disabled: b = x
	if b == null: return
	mark("проверка " + t); await click(b); await w(0.3)
	while g.sv.busy:
		if t == "vouch" and not g.line.is_empty(): await speech()
		await w(0.1)
	await hear()
func second(bad: Array, p: Dictionary, me: Dictionary) -> void: # на попутчике раз за ночь показать и вторую примету
	if not Folk.r0(p) or bad.size() < 2 or me.over or not first("два %d" % N): return
	for x in bad:
		if not p.get("used", {}).has(x): await check(x); return
func ask(t: String) -> void:
	var b := bt(t)
	if b: await click(b); await hear()
func inspect() -> void:
	var me: Dictionary = g.sv; var p: Dictionary = me.p; var S: Dictionary = p.signs; var fl: String = p.get("flaw", ""); var back: bool = p.has("seen_run"); p.seen_run = 1
	if not back:
		mark("человек %s %s %s" % [p.get("key", "R" if Folk.r0(p) else "H"), p.name, fl]); await hear(7.0)
		if fl != "" and p.docs.has("ticket") and fl in ["name", "date", "to"]: await click(bt({"name": "ИМЯ", "date": "ЧИСЛО", "to": "ДО СТАНЦИИ"}[fl])); await hear()
		elif fl == "until": await click(bt("СРОК ДО")); await hear()
		elif fl == "photo": for q in ui.desk.find_children("*", "TextureButton", true, false): await click(q); await w(2.7); await hear(); break
		elif not p.docs.has("ticket"): await ask("СПРОСИТЬ")
		elif p.docs.has("paper"): pass
		if me.over: return
		var T: Array = ["breath", "eyes", "teeth", "bag", "hands", "vouch"].filter(func(x): return g.has_tool(x) and (x != "eyes" or g.G.batt > 7 or N == 1 and first("глаза"))); var bad := T.filter(func(x): return S.has(x))
		if p.get("final", false):
			var qb := bt("Спросить")
			if qb: await click(qb); await w(0.4)
			while g.sv.busy: await w(0.1)
		if p.get("final", false): await hear(12.0)
		elif bad.size(): await check(bad.pick_random()); await second(bad, p, me)
		else: tool_n += 1; await check(T[(tool_n + N) % T.size()])
	if me.over or g.sv != me: return
	if g.G.get("shift", "") == "eyes" and not p.used.has("eyes") and not p.get("final", false): await check("eyes"); await w(2.0) # приказ на смену
	if me.over or g.sv != me: return
	var paid: bool = bt("Новый билет") != null or bt("Билет до Моря") != null
	if not back and paid and (p.get("key", "") == "vera7" or not p.rider and not p.has("excuse") and fl in ["name", "date", "to"]): mark("новый билет"); await click(bt("Билет до Моря") if p.get("final", false) else bt("Новый билет")); await w(1.0); return
	if back: await w(0.8)
	var yes: bool = p.get("key", "") == "vera7" if p.get("final", false) else p.kind or not p.rider and (p.get("flaw", "") == "" or p.has("excuse") or p.get("key", "") == "tolik")
	mark(("впустить " if yes else "отказать ") + p.name); await click(bt("Впустить" if yes else "Отказать")); await w(0.5)
	var t := 0.0; while not me.over and t < 14 and not ui.modal.visible: await w(0.1); t += 0.1
func seat() -> void:
	await w(0.7); var L: Array = ui.desk.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with("Купе") and not b.disabled); var e := L.filter(func(b): return "пусто" in str(b.get_meta("small", "")))
	if L.size(): mark("купе"); await click((e if e.size() else L)[0]); await w(0.4)
func shop() -> void:
	await w(0.5); var G: Dictionary = g.G; var keep := 20 if N == 3 else 28 if N == 2 else 6; var b: Button = null
	if bt("Поговорить") and first("shop talk"): b = bt("Поговорить")
	elif G.strikes > 1 and G.money >= 25 + (keep if N == 2 else 0): b = bt("Снять выговор")
	elif buy("batt", 8, keep): b = bt("Батарейка")
	elif G.money >= 20 + keep: b = bt("Телеграмма")
	if b == null and buy("coal", 3, keep): b = bt("Уголь")
	if b == null and buy("tea", 2, keep): b = bt("Чай с сахаром")
	mark("лавка " + (b.text if b else "уйти")); await click(b if b else bt("Отойти")); await w(0.6)
func buy(k: String, mx: int, keep: int) -> bool: return g.G[k] < mx and g.G.stock[k] > 0 and g.G.money - g.price(k) >= keep
# ---------- ночь
var asked := {}; var susp := {}
func topics() -> void:
	await w(0.5); var p: Dictionary = g.talk_p; var b: Button = null
	if p.is_empty(): # Густав
		if first("gleb hint") : b = bt("Что делать")
	else:
		var id := str(p.id); if not asked.has(id): asked[id] = 0
		if p.req != "" and p.req == "tea" and g.hold == "tea": b = bt("Отдать чай")
		elif not Folk.r0(p) and p.req in ["lost", "sit", "look"]: b = bt({"lost": "Отдать варежку", "sit": "Посидеть", "look": "Проверить"}[p.req])
		elif Folk.r0(p) and susp.has(id) and g.G.batt > 7 and asked[id] == 0: asked[id] = 1; b = bt("Посветить")
		elif Folk.r0(p) and susp.has(id): b = bt("Высадить")
		elif asked[id] < (2 if p.has("key") else 1): var A: Array = [g.S.ask.self, g.S.ask.vera]; b = bt(A[asked[id]] if p.has("key") else A[randi() % 2]); asked[id] += 1
	if b: mark("разговор " + b.text); await click(b); await w(0.3)
	else: await click(bt("Уйти")); await w(0.3)
func fight() -> void:
	var H: Array = g.act.filter(func(a): return a.get("hunt", false) and not a.flee); if H.is_empty(): await w(0.1); return
	H.sort_custom(func(a, b): return absf(a.x - g.X) < absf(b.x - g.X)); var a: Dictionary = H[0]; if first("охота %d %d" % [N, g.G.hunts]): mark("ОХОТА")
	if g.G.batt < 1:
		if g.G.heat < 0.2 and spot("stove").size() and not spot("stove").get("off", false): await go("stove"); return
		if g.can_whistle(): mark("свисток"); await tap(ui.lamp_r.get_center())
		if g.X > 4.2 and g.goal.is_empty(): g.goal = {"way": g.route("w7", g.X, g.Z, 3.6, 0.9), "yaw": 1.5}
		await w(0.1); return
	var d := Vector2(a.x - g.X, a.z - g.Z).length()
	if g.cab_of(g.X, g.Z) != -1 and g.cab_of(a.x, a.z) == -1 or d > 4.6:
		var x: float = clampf(a.x - signf(a.x - g.X) * 2.6, 1.0, 15.2); if g.goal.is_empty() or absf(g.goal.get("tx", -9.0) - x) > 0.8: g.goal = {"way": g.route("w7", g.X, g.Z, x, 0.75), "yaw": 1.57 if a.x > g.X else -1.57, "tx": x}
		await w(0.05); return
	g.goal = {}; await face(a.x, a.z, 0.5); var t := 0.0
	while a.get("wait", 0.0) > 0.0 and t < 2.6 and d > 1.6: await face(a.x, a.z, 0.1); t += 0.1; d = Vector2(a.x - g.X, a.z - g.Z).length()
	await face(a.x, a.z, 0.12)
	if g.sees(a): mark("ВСПЫШКА"); await tap(ui.lamp_r.get_center()); await w(1.0)
	else: var x: float = clampf(a.x - signf(a.x - g.X) * 1.4, 1.0, 15.2); g.goal = {"way": g.route("w7", g.X, g.Z, x, 0.75), "yaw": 1.57 if a.x > g.X else -1.57}; await w(0.5)
func ok(id: String) -> bool: var s := spot(id); return s.size() > 0 and not s.get("off", false) and not (skip.has(id) and g.T - skip[id] < 0.12)
func night() -> void:
	var G: Dictionary = g.G; var r: String = g.room; var T: float = g.T; if first("обход"): mark("НОЧЬ")
	if g.hunting:
		if r == "w7": await fight()
		elif ok("back"): await go("back")
		return
	if not g.a3.wave.is_empty() or not g.a3.rnd.is_empty():
		if r != "w7": await go("back"); return
		for q in ["post", "round"]: if spot(q).size(): await go(q); return
		await w(0.1); return
	if not g.knock_d.is_empty(): kn_r = g.knock_d.r
	if r == "w7":
		if G.dark == 2 and ok("fuse"): await go("fuse"); return
		if not g.knock_d.is_empty() and not kn_r and ok("far"): mark("СТУК"); await go("far"); return
		if G.glebN != N and ok("gleb"): await go("gleb"); return
		if G.heat < 0.75 and ok("stove"): await go("stove"); return
		if want() != "" and g.knock_d.is_empty(): await toward(want()); return
		# просьбы
		for x in g.alive():
			var p: Dictionary = x.p; var id := "p%d" % p.id; if skip.has(id) and T - skip[id] < 0.12: continue
			var need: bool = p.get("ask", 0) == 1 or p.req != "" and not Folk.r0(p) and (p.req != "look" or x.c.p.size() > 1 and not x.c.p.any(func(q): return q.out)) and (p.req != "lost" or G.glove) and (p.req != "tea" or G.tea > 0 or g.hold == "tea")
			if Folk.r0(p) and (N in [1, 3] and g.act_of(p).get("going", false) == false or susp.has(str(p.id))) and T > 0.12 and T < 0.7 and G.hunts > 0 and riders_n() > 0: susp[str(p.id)] = 1; need = true
			if p.has("key") and not need and not asked.has(str(p.id)) and T < 0.85 and asked.size() < 3: need = true
			if x.c.lock or not need: continue
			if p.req == "tea" and g.hold != "tea": if ok("desk"): await go("desk"); return
			if ok(id): await go(id); return
			if not p.out and ok("cab%d" % x.i) : await go("cab%d" % x.i); await settle(); if ok(id): await go(id)
			return
		if first("glance %d" % N) and N in [0, 2, 4] and ok("win"): await go("win"); return
	if g.rm().dark and G.batt < 2 and ok("back"): await go("back"); return
	# красные метки: сначала в этой комнате, двери потом
	var M: Array = g.spots_c.filter(func(s): return s.get("mark", false) and ok(s.id) and not str(s.id).begins_with("cab") and not (str(s.id).begins_with("p") and str(s.id).substr(1, 1).is_valid_int()) and not s.id in ["rest", "stove", "far", "out", "fwd", "back"])
	if M.size(): M.sort_custom(func(a, b): return Vector2(a.x - g.X, a.z - g.Z).length() < Vector2(b.x - g.X, b.z - g.Z).length()); await go(M[0].id); return
	if r == "w6" and first("piano") and ok("piano"): await go("piano"); return
	if r == "w5" and N > 1 and first("c1") and ok("c1"): await go("c1"); return
	if r == "w8" and N == 2: for q in ["fz1", "fz3"]: if first(q) and ok(q): await go(q); return
	if r == "loco" and first("fire") and ok("fire"): await go("fire"); return
	if want() != "" and g.knock_d.is_empty() and want() != r: await toward(want()); return
	if r != "w7": await go("back"); return
	if g.knock_d.size() and kn_r: await w(0.5); if g.X > 12: await go("cab3"); return
	if ok("rest"): await go("rest"); await w(0.5)
	else: await w(0.2)
## куда зовёт задание, пока хватает ночи и фонаря
const ROW := ["w8", "w7", "w6", "w5", "loco"]
func want() -> String:
	var k: String = {"crew": "w6", "w6": "w6", "key5": "w6", "w5": "w5", "key8": "w5", "w8": "w8", "keyL": "w8", "loco": "loco"}.get(g.task_k, "")
	if k == "" or g.T > 0.74 or k != "w6" and k != "w8" and g.G.batt < 2 or k == "w6" and not g.got("key6"): return ""
	return k
func toward(k: String) -> void:
	var a := ROW.find(g.room); var b := ROW.find(k); if a == b: return
	var id: String = "back" if g.room == "w8" or b < a and g.room != "w7" else "out" if b < a else "far" if g.room == "w7" else "fwd"
	if ok(id): await go(id)
	elif g.room != "w7" and ok("back"): await go("back")
	else: await w(0.2)
func riders_n() -> int: return g.riders().size()
func settle() -> void: var t := 0.0; while (not g.goal.is_empty() or t < 0.4) and t < 6 and g.can(): await w(0.05); t += 0.05
