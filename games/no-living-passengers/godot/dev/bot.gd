extends Node
## Играет сам: --how=wise|kind|cruel|random. Печатает ход, концовку и всё, что не дошло до конца.
var hang := 0; var slip_h := 0; var g: Node; var how := "wise"; var n := 0; var quiet := 0; var said := {}; var hits := {}; var last := ""; var rooms := {}; var t0 := 0; var want := ""
var slip_w := ""
func play(tool: Node) -> void:
	g = tool.game; how = D.args.get("how", "wise"); tool.add_child(self); D.save_k("save", null); seed(int(D.args.get("seed", "1"))); t0 = Time.get_ticks_msec(); await get_tree().process_frame
	if D.args.has("from"): # --from=5 --home=major,nina: сразу с этой ночи
		var o: Dictionary = g.FRESH.duplicate(true); o.night = int(D.args.from); o.money = 90; o.coal = 5; o.locks = 2; o.saved = 15; o.mercy = 6.0; o.vera = "vera7"; o.found = {"lever": 1, "crew": 1, "key6": 1, "key5": 1, "key8": 1, "keyL": 1}
		for k in str(D.args.get("home", "major,nina,singer")).split(","): if k != "": o.home[k] = 1; o.met[k] = 1
		if o.home.has("tolik"): o.tim = 1
		o.glass = int(D.args.get("glass", 1)); g.G = o; g.run += 1; g.save()
		if D.args.has("stop"): get_tree().quit(); return
		g.go(false); return
	g.play_new()
func fin(t: String) -> void:
	print("БОТ %s семя %s: %s | ночь %s, счёт %.1f, спасено %s, деньги %s, штрафы %s | места %s | находки %s | за %.0f с" % [how, D.args.get("seed", "1"), t, g.G.get("night"), g.score() if not g.G.is_empty() else 0.0, g.G.get("saved"), g.G.get("money"), g.G.get("strikes"), ",".join(rooms.keys()), ",".join(g.G.get("found", {}).keys()), (Time.get_ticks_msec() - t0) / 1000.0]); print("дела: ", hits); set_process(false); get_tree().quit()
func hit(k: String) -> void: hits[k] = hits.get(k, 0) + 1
func _process(_d: float) -> void:
	n += 1; if n % 4: return
	if D.args.has("trace") and Time.get_ticks_msec() - tr_t > 4000: # --trace: раз в 4 с, где он и что делает
		tr_t = Time.get_ticks_msec(); print("след: ночь %s %s x%.1f z%.1f T%.2f идут часы %s busy %s on %s охота %s уголь %s жар %.2f бат %.1f стук %s | %s" % [g.G.get("night"), g.room, g.X, g.Z, g.T, g.clock_on, g.busy, g.on, g.hunting, g.G.get("coal"), g.G.get("heat", 0.0), g.G.get("batt", 0.0), g.knock_d.keys(), str(hits).right(160)], " | кнопки: ", g.ui.desk.find_children("*", "Button", true, false).map(func(b): return b.text + (" (нельзя)" if b.disabled else "")), " стол ", g.ui.desk_p.visible, " ", g.ui.shut, " речь ", not g.line.is_empty(), " деньги ", g.G.get("money"), " лавка ", hits.get("лавка"))
	if D.lang != "ru" and Engine.get_process_frames() % 7 == 0:
		cyr(g.ui); for q in [g.ui.hud.st, g.ui.hud.task, g.ui.act.t, g.ui.act.s, g.ui.lamp.t]: rus(str(q))
	var ui: UI = g.ui; quiet += 1; if quiet > 900: fin("ЗАСТРЯЛ: комната %s busy %s on %s линия %s панель %s модал %s" % [g.room, g.busy, g.on, not g.line.is_empty(), ui.desk_p.visible, ui.modal.visible]); return
	hang = hang + 1 if ui.say_p.visible and g.can() and (g.line.is_empty() or g.line.done) else 0; slip_h = slip_h + 1 if ui.slip_p.visible and slip_w == ui.slip_t.text + ui.slip_x.text else 0; slip_w = ui.slip_t.text + ui.slip_x.text
	if hang == 60: print("ЗАВИСЛО ОКНО РЕЧИ: %s | %s" % [g.room, ui.say_t.text]); hit("зависло окно")
	if slip_h == 80: print("ЗАВИСЛА ЗАПИСКА: ", ui.slip_t.text)
	if ui.modal.visible:
		var o: Array = ui.modal.get_meta("o"); var t: String = _title(); quiet = 0; hit("карточка"); var ok := o.filter(func(x): return not x.get("d", false)); var c: Dictionary = ok[0]
		if g.end_k != "" and o[-1].t == D.t("В главное меню"): fin("КОНЕЦ " + g.end_k); return
		if t == D.t("ОТПРАВИТЬ ПОЕЗД?"): c = o[1] if randf() < 0.9 else o[0]
		elif t == D.t("БИЛЕТА НЕТ"): c = ok[0]
		elif t == D.t("ОТКРЫТЬ?"): c = o[1] if (how == "wise" and not g_r) or how == "kind" or how == "random" and randf() < 0.5 else o[0]
		elif t == D.t("ВЫСАДИТЬ НА ХОДУ?"): c = o[0]
		if c == null: c = o[-1]
		ui.modal.visible = false; ui.modal.get_meta("w").done(c.get("v")); return
	if not g.line.is_empty() and (g.line.wait or not g.line.done): quiet = 0; g.tap_say(); return
	if ui.desk_p.visible and ui.shut < 0.5: _desk(); return
	if not g.G.is_empty(): rooms[g.room] = 1
	if g.can(): _walk()
var g_r := false; var tr_t := 0
func _title() -> String:
	for l in g.ui.modal_c.find_children("*", "Label", true, false): return l.text
	return ""
func press(b: Button) -> void: quiet = 0; b.pressed.emit()
func _desk() -> void:
	if n % 12: return
	var L: Array = g.ui.desk.find_children("*", "Button", true, false).filter(func(b): return not b.disabled); if L.is_empty(): return
	var by := func(t: String) -> Button:
		for b in L: if b.text.begins_with(t): return b
		return null
	if by.call(D.t("Чай с сахаром")): # лавка
		hit("лавка")
		if g.G.stock.values().all(func(q): return int(q) <= 0) if g.G.get("stock") is Dictionary else L.filter(func(b): return D.t("распродано") in b.get_meta("small", "")).size() >= 4: press(by.call(D.t("Отойти"))); return
		var by_ok := func(t: String) -> bool: return by.call(t) != null
		var w: String = "Поговорить" if by_ok.call(D.t("Поговорить")) else "Снять выговор — 25" if by_ok.call(D.t("Снять выговор — 25")) and g.G.money >= 25 else "Телеграмма — 20" if by_ok.call(D.t("Телеграмма — 20")) and g.G.money >= 20 else ["Уголь", "Батарейка", "Навесной замок", "Чай с сахаром"].pick_random() if g.G.money > 20 and g.G.coal < 4 or randf() < 0.1 else "Отойти"
		press(by.call(D.t(w))); return
	if not g.sv.is_empty() and not g.sv.over and by.call(D.t("Впустить")):
		if g.sv.busy: return
		var p: Dictionary = g.sv.p
		if g.G.get("shift", "") == "eyes" and not p.used.has("eyes") and not p.get("final", false) and by.call(D.t("Фонарь")): press(by.call(D.t("Фонарь"))); hit("проверка"); return # приказ на смену
		if by.call(D.t("Новый билет")) and p.get("flaw", "") in ["name", "date", "to"] and not p.has("excuse") and how in ["wise", "fake", "loop", "keeper"] and not p.rider: press(by.call(D.t("Новый билет"))); hit("новый билет"); return
		if randf() < 0.45: press(L.filter(func(b): return not b.text.begins_with(D.t("Впустить")) and not b.text.begins_with(D.t("Отказать")) and not b.text.begins_with(D.t("Отойти"))).pick_random()); hit("проверка"); return
		var fin_k: String = {"fake": "vera1", "loop": "-"}.get(how, "vera7"); var yes: bool = p.key == fin_k if p.get("final", false) else {"fake": p.kind or not p.rider and (p.get("flaw", "") == "" or p.has("excuse")), "loop": p.kind or not p.rider and (p.get("flaw", "") == "" or p.has("excuse")), "keeper": p.key == "vera7" if p.get("final", false) else not p.rider and p.get("flaw", "") == "" and randf() < 0.8, "wise": p.get("key", "") == "vera7" if p.get("final", false) else p.kind or not p.rider and (p.get("flaw", "") == "" or p.has("excuse") or p.get("key", "") == "tolik"), "kind": true if not p.get("final", false) else p.key == "vera7", "cruel": false, "sloppy": not p.rider and p.get("key", "") != "major", "random": randf() < 0.5}.get(how, true); hit("впустил" if yes else "отказал"); press(by.call(D.t("Впустить") if yes else D.t("Отказать"))); return
	var free: Array = L.filter(func(b): return b.text.begins_with(D.t("Купе %d").left(4)) and D.t("пусто") in b.get_meta("small", "")); if free.size(): press(free[0]); hit("посадил"); return
	if by.call(D.t("Высадить")) and how in ["wise", "fake", "loop", "keeper"] and Folk.r0(g.talk_p): press(by.call(D.t("Высадить"))); hit("высадил"); return
	if not g.a3.wave.is_empty() and how != "cruel": press(L[0] if randf() < 0.8 or L.size() < 3 else L[1]); hit("помощь"); return
	var no := L.filter(func(b): return not b.text.begins_with(D.t("Высадить")) or how == "cruel"); var b: Button = no.pick_random(); if randf() < 0.3 and by.call(D.t("Уйти")): b = by.call(D.t("Уйти"))
	if b: hit("разговор"); press(b)
func _walk() -> void:
	quiet = 0; g_r = g.knock_d.get("r", false)
	for a in g.act: if a.get("hunt", false) and not a.flee and g.room == "w7" and g.G.batt > 0 and how != "cruel":
		g.yaw = atan2(a.x - g.X, a.z - g.Z); if Vector2(a.x - g.X, a.z - g.Z).length() < 5 and g.sees(a): g.beam = 1.0; g.shine(); hit("посветил")
		else: g.X = a.x + (1.2 if a.x < 12 else -1.2); g.Z = 0.75
		return
	if g.hunting and g.room == "w7" and g.G.batt == 0 and how != "cruel":
		if g.G.heat < 0.2: # сначала огонь, потом свисток
			g.X = 2.6; g.Z = 0.9
			if n % 40 == 0:
				for q in g.spots_c: if q.id == "stove" and not q.get("off", false): g.use(q); hit("огонь при охоте"); return
			return
		if g.can_whistle(): g.flash(); hit("свистнул")
		g.X = 3.9; g.Z = 1.4; hit("к огню"); return
	if g.hunting and g.room != "w7": want = "back"
	if n % 40: return
	var S: Array = g.spots_c.filter(func(s): return not s.get("off", false)); if S.is_empty(): return
	var s: Dictionary = {}
	if g.room == "perron":
		var ps := S.filter(func(q): return str(q.id).begins_with("p") and q.get("mark", false)); if ps.size(): s = ps[0]
		else:
			s = S.filter(func(q): return q.id == "door")[0]
			for k in ["det", "shop"]: # на каждой станции раз заходит в лавку и смотрит находку
				var once := "%s%d" % [k, g.G.night]; if not said.has(once) and S.any(func(q): return q.id == k): said[once] = 1; s = S.filter(func(q): return q.id == k)[0]; break
			if randf() < 0.3: s = S.pick_random()
	else:
		if want != "": var w := S.filter(func(q): return q.id == want); if w.size(): s = w[0]; want = ""
		if s.is_empty(): var m := S.filter(func(q): return q.get("mark", false)); s = m.pick_random() if m.size() and randf() < 0.7 else S.pick_random()
		if g.G.heat < 0.8 and g.G.coal > 0:
			if g.room == "w7": s = S.filter(func(q): return q.id == "stove").front() if S.any(func(q): return q.id == "stove") else s
		elif g.G.heat < 0.8 and S.any(func(q): return q.id == "back"): s = S.filter(func(q): return q.id == "back")[0]
	if g.room != "perron" and (not g.a3.wave.is_empty() or not g.a3.rnd.is_empty()) and how != "cruel": # осада и обход доктора ждать не будут
		var u := S.filter(func(q): return q.id in ["post", "round"]); if u.size(): s = u[0]
		elif g.room != "w7": var bk := S.filter(func(q): return q.id == "back"); if bk.size(): s = bk[0]
	if s == null or s.is_empty(): return
	hit("дело " + str(s.id).rstrip("0123456789")); g.X = s.x if g.walkable(s.x, s.z) else g.X; g.Z = s.z if g.walkable(s.x, s.z) else g.Z; g.use(s)
## английская версия: любая кириллица на экране — пропущенный перевод
var seen_ru := {}
func cyr(n: Node) -> void:
	if n is Label or n is Button or n is RichTextLabel: rus(str(n.get("text"))); rus(str(n.get_meta("small", "")))
	for c in n.get_children(): if not c is CanvasItem or c.visible: cyr(c)
func rus(t: String) -> void:
	if t == "" or seen_ru.has(t): return
	for c in t: if (c >= "А" and c <= "я" or c == "ё") if D.lang == "en" else c in "ыэёъЫЭЁЪ": seen_ru[t] = 1; print("КИРИЛЛИЦА: ", t.left(120).replace("\n", " / ")); break
