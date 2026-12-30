## проверка листов и журнала: --tool=hunt --what=esc|turn|big|puff|mid [--big=1] (закрытие, поворот экрана, крупный текст, пар изо рта)
extends Node
var g: Node; var T: Node
func key(k: int) -> void:
	var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = true; Input.parse_input_event(e); await T.fr(2); e = e.duplicate(); e.pressed = false; Input.parse_input_event(e); await T.fr(2)
func pad(b: int) -> void:
	var e := InputEventJoypadButton.new(); e.button_index = b; e.pressed = true; Input.parse_input_event(e); await T.fr(2); e = e.duplicate(); e.pressed = false; Input.parse_input_event(e); await T.fr(2)
func st(n: String) -> void: print("ПРОВЕРКА ", n, " | лист ", g.ui.modal.visible, " читает ", g.reading, " меню ", g.menu.visible, "/", g.menu.mode, " тишина ", Snd.hold)
func bt(k: String) -> Button:
	for b: Button in g.ui.modal_c.find_children("*", "Button", true, false): if b.text.begins_with(k): return b
	return null
func scrl(n: String) -> void:
	var u: UI = g.ui; if not is_instance_valid(u.card_s): return
	print("РАЗМЕР ", n, " лист ", u.card_p.get_global_rect(), " экран ", u.size, " видно ", int(u.card_s.size.y), " всего ", int(u.card_b.size.y), " ШИРИНА ", int(u.card_b.get_combined_minimum_size().x), "/", int(u.card_s.size.x), " ПРОКРУТКА" if u.card_b.size.y > u.card_s.size.y + 4 else "")
func snap(n: String, w := 14) -> void: await T.snap(n, w); scrl(n)
func begin(n: int) -> void:
	g.G = g.FRESH.duplicate(true); g.G.night = n; g.G.strikes = 1; g.G.pages = {0: 1, 1: 1, 2: 1, 3: 1}; g.run += 1; g.menu.close(); g.station(); var t := 0
	while t < 3000 and not g.ui.modal.visible:
		await T.fr(3); t += 3
		if not g.line.is_empty(): g.tap_say()
		for b in g.ui.desk.find_children("*", "Button", true, false): if g.ui.desk_p.visible and not b.disabled: b.pressed.emit(); break
func run(t: Node) -> void:
	T = t; g = t.game; await T.fr(3); var what: String = D.args.get("what", "esc")
	call(what)
func esc() -> void:
	await begin(1); st("карточка ночи"); await snap("n_card", 20); await key(KEY_ESCAPE); st("Esc на карточке ночи"); bt("Выйти").pressed.emit(); await T.fr(20); st("перрон")
	await key(KEY_ESCAPE); st("Esc → пауза"); g.menu._pick(1); await T.fr(30); st("журнал открыт"); await snap("pc_book")
	await key(KEY_2); await snap("pc_tab2", 20); st("клавиша 2")
	await key(KEY_ESCAPE); await T.fr(20); st("Esc в журнале"); await snap("pc_esc")
	await key(KEY_ESCAPE); await T.fr(20); st("Esc ещё раз")
	await pad(JOY_BUTTON_B); await T.fr(20); st("B на геймпаде")
	g.menu._pick(1); await T.fr(30); await pad(JOY_BUTTON_RIGHT_SHOULDER); await T.fr(12); print("ПРОВЕРКА закладка ", g.ui.modal.get_meta("tab")); await pad(JOY_BUTTON_LEFT_SHOULDER); await pad(JOY_BUTTON_LEFT_SHOULDER); await T.fr(12); print("ПРОВЕРКА закладка ", g.ui.modal.get_meta("tab"))
	await pad(JOY_BUTTON_A); await T.fr(20); st("A на геймпаде без выбора")
	await pad(JOY_BUTTON_DPAD_DOWN); await pad(JOY_BUTTON_DPAD_DOWN); await snap("pad_down"); await pad(JOY_BUTTON_A); await T.fr(20); st("крестовина вниз x2 + A")
	if g.ui.modal.visible: g.notification(NOTIFICATION_WM_GO_BACK_REQUEST); await T.fr(20); st("назад Android")
	if g.ui.modal.visible: bt(D.t("Закрыть")).pressed.emit(); await T.fr(20); st("кнопка Закрыть")
	for i in 3: # быстро, повторно
		g.menu._pick(1); await T.fr(12); if bt(D.t("Закрыть")): bt(D.t("Закрыть")).pressed.emit(); bt(D.t("Закрыть"))
		await T.fr(12)
	st("три раза подряд"); g.menu._pick(0); await T.fr(20); st("продолжить"); print("часы ", g.clock_on, " занят ", g.busy, " сек ", g.sec)
	get_tree().quit()
func puff() -> void:
	for n in 7:
		await begin(n); var L: Array = g.act.map(func(a): return "%s(%s):%s%s" % [a.p.get("key", a.p.get("look", "?")), "чужой" if a.p.get("rider", false) else "свой", "ПАР" if a.get("puff", false) else "-", "/нет-пара" if a.p.get("signs", {}).has("breath") else ""]); print("НОЧЬ ", n + 1, " ", ", ".join(L))
		g.ui.modal.visible = false; g.ui.modal.get_meta("w").done(null); await T.fr(20)
		if n in [0, 3]:
			for wantr in [false, true]:
				var c: Array = g.act.filter(func(a): return a.p.get("st", "") == "wait" and a.p.rider == wantr and a.p.has("signs")); if c.is_empty(): continue
				var a: Dictionary = c[0]; g.X = a.x - 0.9; g.Z = a.z - 0.7; g.busy = true; g.meet(a); while not g.ui.desk_p.visible: await T.fr()
				await T.fr(40); await T.snap("puff%d_%d_a" % [n, int(wantr)], 1); var bb := Button.new(); g._check(g.sv, "breath", bb); await T.fr(130); await T.snap("puff%d_%d_b" % [n, int(wantr)], 1); print("  стекло ночь ", n + 1, " чужой ", wantr, " признак ", a.p.signs.has("breath"), " → пар ", a.get("puff", false)); g._fin(g.sv, "later"); await T.fr(40)
		if n == 6: g.X = 2.1; g.Z = 1.0; g.yaw = 0.95; await T.snap("puff6", 60)
	get_tree().quit()
func big() -> void:
	var G: Dictionary; await T.fr(2); g.menu.close(); g.G = g.FRESH.duplicate(true); g.run += 1; G = g.G; G.stat = {"left": [], "killed": [], "clean": true}; G.used = {}; G.over = false; G.cab = []; G.strikes = 1; g.room = "w7"; g.top(D.t("Утро")); g.dark_car(); print("big ", g.ui.big, " экран ", g.ui.size)
	seed(int(D.args.get("seed", "7"))); var Fo: Script = load("res://scripts/folk.gd"); var LL := []; for q in [["ok", "ЖИВА"], ["ok", "ЖИВ"], ["dead", "ПУСТОЕ\nМЕСТО"], ["frost", "НЕ\nЧЕЛОВЕК"], ["cold", "ЗАМЁРЗЛА"], ["gone", "СОШЛА"], ["ok", "ЖИВА"], ["ok", "ЖИВ"]]: LL.append({"p": Fo.random("H", G), "st": q[0], "t": D.t(q[1])})
	var card := func(a: Control) -> void: g.ui.card(D.t("УТРО"), "", [{"t": D.t("Дальше"), "c": "go"}], "", a)
	card.call(Book.morning(g.ui, [], 0, 0, false, [])); await snap("m0", 60)
	card.call(Book.morning(g.ui, LL.slice(4, 5), 0, 0, false, [D.t("Печка остыла.")])); await snap("m1", 60)
	card.call(Book.morning(g.ui, LL, 4, 36, true, [D.t("Печка остыла."), D.t("Эбба Альм сошла в порту и дальше не едет. Билет Тима остался у тебя."), D.t("%s сошла до рассвета. На полке одна варежка с буквой «Р».") % "Рут", D.S.kindN[0]])); await snap("m8", 170)
	var ns: Array = D.S.shifts.keys(); ns.sort_custom(func(a, b): return D.S.shifts[a][1].length() > D.S.shifts[b][1].length())
	for n in 7:
		G.night = n; var nx: Array = ([D.S.shifts[ns[0]][1]] if n in [1, 2, 3] else []) + ([D.S.stille[0]] if n == 4 else []) + ([D.t("У Стилле ларька нет: запасись здесь. Билет до Моря подорожал до 60 лютов, он понадобится Норе.")] if n == 3 else [])
		var how: String = D.t("\n\n%s в документе, чтобы спросить о ней.").strip_edges() % D.t("Слева внизу — ходьба, справа — осмотр. Коснись человека, чтобы подойти. Коснись строки") if n == 0 else ""
		g.ui.card(D.t("НОЧЬ %d. %s") % [n + 1, D.S.stations[n].to_upper()], "", [{"t": D.t("Выйти на перрон"), "c": "go"}], "", g.plan(n, nx, how, false)); await snap("p%d" % (n + 1), 30)
	G.night = 0; g.ui.card(D.t("НОЧЬ %d. %s") % [1, D.S.stations[0].to_upper()], "", [{"t": D.t("Выйти на перрон"), "c": "go"}], "", g.plan(0, [], "", true)); await snap("p1learn", 30)
	G.pages = {0: 1, 1: 1, 2: 1, 3: 1}; G.tele = 2; G.shift = ns[0]
	for q in [[1, 0], [2, 0], [3, 0], [5, 0], [6, 0], [3, 1], [6, 1], [3, 2], [6, 2], [3, 3]]:
		G.night = q[0]; Book.open(g, q[1]); await snap("b%d%d" % q, 24)
	for i in 5: bt("›").pressed.emit(); await snap("note%d" % (i + 1), 20)
	get_tree().quit()
func turn() -> void:
	g.menu.close(); g.G = g.FRESH.duplicate(true); g.run += 1; var G: Dictionary = g.G; G.stat = {"left": [], "killed": [], "clean": true}; G.over = false; G.strikes = 1; G.night = 3; G.pages = {0: 1, 1: 1}; g.room = "w7"; g.top(D.t("Утро")); g.dark_car(); var W := get_window(); var a := Vector2i(1386, 560); var b := Vector2i(560, 1200)
	for i in 4: W.size = a; await T.fr(10); Book.open(g, i); await T.fr(20); W.size = b; await snap("t%d_port" % i, 20)
	for i in 4: W.size = b; await T.fr(10); Book.open(g, i); await T.fr(20); W.size = a; await snap("t%d_land" % i, 20)
	seed(7); var Fo: Script = load("res://scripts/folk.gd"); var LL := []; for i in 8: LL.append({"p": Fo.random("H", G), "st": "ok", "t": "ЖИВ"})
	W.size = a; await T.fr(10); g.ui.card("УТРО", "", [{"t": "Дальше"}], "", Book.morning(g.ui, LL, 8, 72, true, ["Печка остыла."])); await T.fr(60); W.size = b; await snap("tm_port", 90)
	g.ui.card("НОЧЬ 4", "", [{"t": "Дальше"}], "", g.plan(3, [], "", false)); await T.fr(20); W.size = a; await snap("tp_land", 20)
	W.size = a; await T.fr(5); g.ui.card("НОЧЬ 4", "", [{"t": "Дальше"}], "", g.plan(3, [], "", false)); await T.fr(20); W.size = b; await snap("tp_port", 20)
	get_tree().quit()
func mid() -> void:
	# разговор
	seed(3); g.G = g.FRESH.duplicate(true); g.G.home = {"tolik": 1, "major": 1, "nina": 1, "singer": 1}; g.G.saved = 9; g.G.night = 6; g.run += 1; g.menu.close(); g.station(); var t := 0
	while t < 3000 and not g.ui.modal.visible: await T.fr(3); t += 3; if not g.line.is_empty(): g.tap_say()
	g.ui.modal.visible = false; g.ui.modal.get_meta("w").done(null); await T.fr(10); print("НОЧЬ 7 ", ", ".join(g.act.map(func(a): return "%s:%s%s" % [a.p.get("name", "?"), "ПАР" if a.get("puff", false) else "-", "/чужой" if a.p.get("signs", {}).has("breath") else ""])))
	g.X = 3.5; g.Z = 0.9; g.yaw = 0.7; for i in 4: await T.snap("q%d" % i, 22)
	await begin(0); g.ui.modal.visible = false; g.ui.modal.get_meta("w").done(null); await T.fr(20); if g.guide.visible: g.guide.visible = false
	var a: Dictionary = g.act.filter(func(q): return not q.p.get("rider", false) and q.p.get("st", "") == "wait" and not q.p.get("signs", {}).has("breath"))[0]; g.X = a.x - 0.9; g.Z = a.z - 0.7; g.busy = true; g.meet(a); while not g.ui.desk_p.visible: await T.fr()
	await T.fr(30); g._check(g.sv, "breath", Button.new()); await T.fr(200); g.hush(); await T.fr(2); for i in 5: await T.snap("v%d" % i, 16)
	g.say(a.p, "Длинная фраза, которую я говорю медленно, чтобы её успели прервать посреди слова и потом продолжить.", true); await T.fr(25); var s0: float = g.sec; var n0: int = g.ui.say_t.visible_characters
	g.pause(); st("пауза в разговоре"); g.menu._pick(1); await T.fr(40); await T.snap("talkbook", 1); print("ПРОВЕРКА речь стоит ", n0, "→", g.ui.say_t.visible_characters, " часы ", snappedf(s0, 0.1), "→", snappedf(g.sec, 0.1)); await key(KEY_2); await T.fr(20); await T.snap("talkbook2", 1); bt(D.t("Закрыть")).pressed.emit(); await T.fr(20); st("закрыл"); g.menu._pick(0); await T.fr(30); st("продолжил"); await T.snap("talkback", 1); print("ПРОВЕРКА речь дальше ", g.ui.say_t.visible_characters)
	# проверка идёт, а журнал открыт
	g.hush(); a.p.used = {}; g.sv.busy = false; g._check(g.sv, "breath", Button.new()); await T.fr(30); g.pause(); g.menu._pick(1); await T.fr(150); await T.snap("checkbook", 1); print("ПРОВЕРКА во время стекла: крупный план ", g.zoom.is_valid(), " реплика ", g.ui.say_p.visible, " отметок ", a.p.chips.size()); bt(D.t("Закрыть")).pressed.emit(); await T.fr(20); g.menu._pick(0); await T.fr(40); await T.snap("checkback", 1); g._fin(g.sv, "later"); await T.fr(30)
	# погоня
	var ps: Array = []; for i in 3: var p: Dictionary = load("res://scripts/folk.gd").random("R" if i == 1 else "H", g.G); p.seat = 0; ps.append(p)
	g.G.night = 2; g.run += 1; g.G.cab = []; for i in 4: g.G.cab.append({"p": [ps[i]] if i < 3 else [], "lock": false})
	g.night(); t = 0
	while t < 1500 and not g.can():
		await T.fr(3); t += 3
		if not g.line.is_empty(): g.tap_say()
		if g.ui.modal.visible: g.ui.modal.visible = false; g.ui.modal.get_meta("w").done(null)
	g.hunt(); await T.fr(60); g.X = 12.0; g.Z = 0.75; g.yaw = -1.5; await T.fr(20); await T.snap("ch0", 1); var h: Array = g.act.filter(func(q): return q.get("hunt", false)); print("ПРОВЕРКА охотников ", h.size())
	if h.size():
		var x0 := Vector2(h[0].x, h[0].z); var T0: float = g.T; g.pause(); await T.fr(5); g.menu._pick(1); await T.fr(200); st("журнал в погоне"); await T.snap("ch1", 1); print("ПРОВЕРКА охотник ", x0, "→", Vector2(h[0].x, h[0].z), " ночь ", T0, "→", g.T); bt(D.t("Закрыть")).pressed.emit(); await T.fr(20); g.menu._pick(0); await T.fr(20); st("вернулся"); await T.snap("ch2", 1)
	get_tree().quit()
