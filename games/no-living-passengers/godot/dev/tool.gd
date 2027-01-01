extends Node
## Только для разработки, в сборку не входит. --tool=shots снимает экраны, --tool=bot играет сама, --tool=check проверяет фигуры и руки.
var game: Node
var out := "/tmp/tm"
func _ready() -> void:
	out = D.args.get("out", out); DirAccess.make_dir_recursive_absolute(out)
	if D.args.has("watch"): var wa: Node = load("res://dev/watch.gd").new(); wa.g = game; add_child(wa)
	match D.args.tool:
		"shots": shots()
		"bot": load("res://dev/bot.gd").new().play(self)
		"turn": load("res://dev/turn.gd").new().run(self)
		"demo": load("res://dev/demo.gd").new().run(self)
		"learn": load("res://dev/learn.gd").new().run(self)
		"pc": load("res://dev/pc.gd").new().run(self)
		"trailer": load("res://dev/trailer.gd").new().run(self)
		"streamer": load("res://dev/streamer.gd").new().run(self)
		"short": load("res://dev/short.gd").new().run(self)
		"anim": var an: Node = load("res://dev/anim.gd").new(); add_child(an); an.run(self)
		"check": load("res://dev/check.gd").new().run(self)
		"lines": var ln: Node = load("res://dev/lines.gd").new(); add_child(ln); ln.run(self)
		"babble": load("res://dev/babble.gd").new().run(self)
		"babt": var bt: Node = load("res://dev/babt.gd").new(); add_child(bt); bt.run(self)
		"vtest": var vt: Node = load("res://dev/vtest.gd").new(); add_child(vt); vt.run(self)
		"twitch": var tq: Node = load("res://dev/twitch.gd").new(); add_child(tq); tq.run(self)
		"langt": var lt: Node = load("res://dev/langt.gd").new(); get_tree().root.add_child.call_deferred(lt); lt.run.call_deferred()
		"cardt": add_child(load("res://dev/cardt.gd").new())
		"prept": add_child(load("res://dev/prept.gd").new())
		"speed": var sp: Node = load("res://dev/speed.gd").new(); add_child(sp); sp.run(self)
		"run": load("res://dev/run.gd").new().run(self)
		"use": var us: Node = load("res://dev/use.gd").new(); add_child(us); us.run(self)
		"hunt": var hu: Node = load("res://dev/hunt.gd").new(); add_child(hu); hu.run(self)
		"guests": var gs: Node = load("res://dev/guests.gd").new(); add_child(gs); gs.run(self)
		"sea": var se: Node = load("res://dev/sea.gd").new(); add_child(se); se.run(self)
		"act3": var a3: Node = load("res://dev/act3.gd").new(); add_child(a3); a3.run(self)
		"end": var en: Node = load("res://dev/end.gd").new(); add_child(en); en.run(self)
		"gust": var gu: Node = load("res://dev/gust.gd").new(); add_child(gu); gu.run(self)
		"bug": var bg: Node = load("res://dev/bug.gd").new(); add_child(bg); bg.run(self)
		"wall": var wl: Node = load("res://dev/wall.gd").new(); add_child(wl); wl.run(self)
		"scare": var sr: Node = load("res://dev/scare.gd").new(); add_child(sr); sr.run(self)
		"perf": var pf: Node = load("res://dev/perf.gd").new(); add_child(pf); pf.run(self)
		"hands": var hn: Node = load("res://dev/hands.gd").new(); add_child(hn); hn.run(self)
		"checks": var ck: Node = load("res://dev/checks.gd").new(); add_child(ck); ck.run(self)
func fr(n := 4) -> void: for i in n: await get_tree().process_frame
func snap(n: String, wait := 14) -> void:
	await fr(wait); if DisplayServer.get_name() == "headless": return
	await RenderingServer.frame_post_draw; get_tree().root.get_texture().get_image().save_png("%s/%s.png" % [out, n]); print("снимок ", n)
func cam(r: String, x: float, z: float, ya: float, actors := [], st := {}, y := 1.6, pi := 0.0) -> void: game.set_shot({"room": r, "wide": true, "actors": actors, "st": st, "cam": game.still(x, y, z, ya, pi, 1.0)})
func shots() -> void:
	var W: PackedStringArray = str(D.args.get("only", "")).split(","); var on := func(k: String) -> bool: return W[0] == "" or k in W
	var L: Script = load("res://scripts/folk.gd")
	await fr(3)
	if on.call("splash"):
		game.splash()
		for i in 16: await snap("s%02d" % i, 11)
	for k in W: if k.begins_with("props"): await load("res://dev/props.gd").new().run(self, k)
	if on.call("menu"): game.title(); await snap("menu", 90); game.menu.open("set"); await snap("set"); game.menu.punch.tool_p = game.menu.punch.spots[7][0]; game.menu.punch.tool_on = 9.0; await snap("punch", 2); game.menu.open("ends"); await snap("ends"); game.menu.open("about"); await snap("about")
	game.G = game.FRESH.duplicate(true); game.run += 1; game.menu.close(); game.G.used = {}; game.G.stat = {"left": [], "killed": [], "clean": true}; game.G.heat = 1.5; game.G.cab = []; for i in 4: game.G.cab.append({"p": [], "lock": false})
	game.G.box = {}
	var mk := func(id: String, x: float, z: float, o := {}) -> Dictionary: return game.man({"look": id, "sd": 3, "id": id, "g": "m"}, x, z, o)
	if on.call("w7"): cam("w7", 1.5, 0.75, 1.5, [mk.call("gleb", 3.6, 0.9)], {"doors": {0: 1.0}}); await snap("w7", 24)
	if on.call("cab"): cam("w7", 6.0, 1.5, 0.0, [mk.call("zoya", 5.44, 2.75, {"pose": "sit"}), mk.call("miner", 6.56, 2.75, {"pose": "sit"})], {"doors": {0: 1.0}}); await snap("cab")
	if on.call("dawn"): cam("w7", 4.0, 0.75, 1.5, [], {"view": 1, "amb": 0.2}); await snap("dawn", 24); cam("w7", 4.6, 0.9, 2.5, [], {"view": 1, "amb": 0.2}); await snap("dawn2", 24)
	if on.call("sea"): cam("w7", 6.0, 0.9, 0.0, [mk.call("vera7", 5.44, 2.75, {"pose": "sit"}), mk.call("me", 6.56, 2.75, {"pose": "sit"})], {"doors": {0: 1.0}, "view": 2, "amb": 0.2, "speed": 0.35}); await snap("sea", 24)
	if on.call("w6"): cam("w6", 0.8, 1.0, 1.5, [mk.call("singer", 4.2, 1.2)]); await snap("w6")
	if on.call("w5"): cam("w5", 1.0, 1.5, 1.57, [mk.call("widow", 5.0, 1.5, {"odd": 0.8})], {"beam": 1.0, "hold": "lamp", "power": 0.2}); await snap("w5", 24)
	if on.call("w8"): cam("w8", 11.0, 1.5, -1.57, [mk.call("prof", 8.4, 2.5, {"pose": "sit", "shut": true})], {"beam": 1.0, "hold": "lamp"}); await snap("w8", 24)
	if on.call("loco"): cam("loco", 0.8, 1.5, 1.5); await snap("loco")
	if on.call("gust"): game.gleb_shot(Folk.story("gleb", 0)); game.ui.say_show("Густав", "Вот печка. Пока она горит, люди в вагоне доживут до утра, поэтому за углём следи."); await snap("st_h", 120)
	if on.call("stove"): # печка: как видна при входе, вплотную, с откидного места; ларёк глазами игрока
		cam("w7", 4.0, 0.75, -1.25); await snap("st_a", 20); cam("w7", 2.2, 0.55, 0.0, [], {}, 1.6, -0.15); await snap("st_b", 20); cam("w7", 8.0, 0.75, -1.57); await snap("st_c", 20); game.set_shot({"room": "w7", "wide": false, "cam": game.rest_cam()}); await snap("st_d", 20); cam("w7", 2.1, 1.0, 0.0, [], {}, 1.6, -0.35); await snap("st_e", 20); game.G.heat = 0.0; cam("w7", 2.42, 0.3, -0.15, [], {"heat": 0.0}, 1.14, -0.14); await snap("st_f", 20); cam("w7", 2.42, 0.3, -0.15, [], {"heat": 0.4}, 1.14, -0.14); await snap("st_g", 20)
		for n in 4: var sp: Dictionary = D.W.rooms["perron%d" % n].spots; cam("perron%d" % n, sp.shop[0], sp.shop[1] - 1.0, 0.0, [mk.call(D.S.sellers[n].key, sp.seller[0], sp.seller[1], {"y": sp.seller[2], "face": PI})], {}, 1.6, -0.25); await snap("sh%d" % n, 20)
	if on.call("tea"): cam("w7", 1.5, 0.75, 1.5, [mk.call("tolik", 3.6, 0.9)], {"hold": "tea"}); await snap("tea")
	for n in 5: if on.call("w%d_" % n) or on.call("walls"): # станция по кругу: вид от двери, вдоль, к ларьку, назад, крупно ларёк и деталь
		var rr: Dictionary = D.W.rooms["perron%d" % n]; var sp: Dictionary = rr.spots; var cr: Array = rr.crowd; var pp := []; var who := ["m03", "f05", "major", "boatman", "m07", "f02"]; for i in 6: pp.append(mk.call(who[i], cr[i][0], cr[i][1], {"tracks": true, "puff": true}))
		cam("perron%d" % n, 1.9, 1.0, 0.95, pp); await snap("w%d_a" % n, 12); cam("perron%d" % n, 9.6, 1.2, 0.35, pp); await snap("w%d_b" % n, 12); cam("perron%d" % n, 12.8, 2.0, 0.95, pp); await snap("w%d_c" % n, 12); cam("perron%d" % n, 22.5, 3.2, -1.25, pp); await snap("w%d_d" % n, 12)
		var sh: Array = sp.get("seller", [19.6, 6.0, 0]); cam("perron%d" % n, sh[0] - 0.2, sh[1] - 1.9, 0.1, [mk.call("zoya", sh[0], sh[1], {"face": PI})] if sp.has("seller") else []); await snap("w%d_e" % n, 14); cam("perron%d" % n, sp.det[0] - 0.9, minf(sp.det[1] - 1.6, 4.9), 0.5, []); await snap("w%d_f" % n, 12)
	for n in 5: if on.call("p%d" % n): cam("perron%d" % n, 1.8, 1.0, 1.0, [mk.call("m03", 4.1, 2.3, {"puff": true}), mk.call("f05", 5.75, 3.0, {"tracks": true, "puff": true}), mk.call("major", 7.4, 2.3), mk.call("boatman", 9.0, 3.0)]); await snap("p%d" % n)
	if on.call("hunt"): # охотник в коридоре: без света, в луче, вплотную; чай из рук в руки
		var hu: Dictionary = mk.call("m03", 6.5, 0.72, {"odd": 1.0, "act": "claw"})
		cam("w7", 3.0, 0.75, 1.57, [hu], {"power": 0.16}); await snap("h0", 20); cam("w7", 3.0, 0.75, 1.57, [hu], {"power": 0.16, "beam": 1.0, "hold": "lamp"}); await snap("h1", 20); hu.x = 4.4; await snap("h2", 20); hu.act = "shield"; await snap("h3", 20)
		var te: Dictionary = mk.call("zoya", 5.44, 2.75, {"pose": "sit"}); te.act = "sip"; te.sd = 1; cam("w7", 6.1, 1.5, -0.5, [te], {"doors": {0: 1.0}}); await snap("h4", 40)
		var wk: Dictionary = mk.call("singer", 6.0, 0.75); cam("w7", 2.0, 0.75, 1.57, [wk]); for i in 4: (func(): for q in 8: wk.x -= 0.03; wk.dist = wk.get("dist", 0.0) + 0.03; wk.moving = true; await get_tree().process_frame).call(); await snap("w%d" % i, 8)
	if on.call("docs"): # из рук в руки: кадры каждые 0,2 с
		seed(int(D.args.get("seed", "4"))); game.G.night = 3; game.act = []; game.room = "perron"; var p: Dictionary = L.random("H", game.G); p.st = "wait"; var a: Dictionary = game.man(p, 4.1, 2.3, {"room": "perron", "puff": true}); game.act = [a]; game.X = 3.2; game.Z = 1.6; game.on = true; game.busy = true; game.sec = 100; game.top("Переезд 40 км", true); game.meet(a)
		for i in 14: await fr(12); await snap("d%02d" % i, 1)
		var bt: Array = game.ui.desk.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with("Отойти")); if bt.size(): bt[0].pressed.emit()
		for i in 9: await fr(10); await snap("e%02d" % i, 1)
	if on.call("serve"):
		game.G.night = 3; game.act = []; game.room = "perron"; var p: Dictionary = L.random("F", game.G); p.st = "wait"; var a: Dictionary = game.man(p, 4.1, 2.3, {"room": "perron", "puff": true}); game.act = [a]; game.X = 3.2; game.Z = 1.6; game.on = true; game.busy = true; game.sec = 100; game.top("Переезд 40 км", true); game.look_at_p(a); game.serve(p, a); await snap("serve", 60); game.zoom_view(p, "eyes", false); await snap("eyes", 70); game.zoom_view(p, "teeth", true); await snap("teeth"); game.zoom_view(p, "hands", false); await snap("hands", 70); game.zoom_view(p, "hands", true); await snap("hands2", 70); game.zoom = Callable(); game.hush(); await fr(3)
		game._fin(game.sv, "later"); game.ui.clr(); game.ui.card("НОЧЬ 1. СЕВЕРНАЯ", "[b]Сегодня 12.01.58[/b]\n\n• " + "\n• ".join(D.S.nights[0].news), [{"t": "Выйти на перрон", "c": "go"}]); await snap("card", 20); game.ui.modal.visible = false; game.walk_view(); game.busy = false; game.on = false
	if on.call("map"): # карта на карточке каждой ночи
		for n in 7: game.G.night = n; game.ui.clr(); game.ui.card(D.t("НОЧЬ %d. %s") % [n + 1, D.S.stations[n].to_upper()], "", [{"t": D.t("Выйти на перрон"), "c": "go"}], "", game.plan(n, [D.S.shifts.dark[1]] if n == 2 else [], D.t("\n\n%s в документе, чтобы спросить о ней.").strip_edges() % D.t("WASD — идти, мышь — смотреть, E или левая кнопка — действие, F или правая кнопка — фонарь. Esc — пауза. Геймпад тоже работает. Щёлкни по строке") if n == 0 else "", false)); await snap("map%d" % n, 62 if n else 20)
		game.ui.modal.visible = false
	if on.call("book"): # утренний лист, служебная книжка по страницам, карточки ночей
		var G: Dictionary = game.G; seed(7); var P := []; for i in 7: P.append(L.random("H", G))
		var Q := [[P[0], "ok", "ЖИВ"], [P[1], "ok", "ЖИВ"], [P[2], "ok", "ЖИВ"], [P[3], "dead", "ПУСТОЕ\nМЕСТО"], [P[4], "frost", "НЕ\nЧЕЛОВЕК"], [P[5], "cold", "ЗАМЁРЗ"], [P[6], "gone", "СОШЁЛ"]]; var LL := Q.map(func(q): return {"p": q[0], "st": q[1], "t": D.t(q[2])}); game.top(D.t("Утро"))
		game.ui.card(D.t("УТРО"), "", [{"t": D.t("Дальше"), "c": "go"}], "", Book.morning(game.ui, LL.slice(0, 5), 3, 27, true, [D.S.sled])); await snap("bk_m", 130); game.ui.card(D.t("УТРО"), "", [{"t": D.t("Дальше"), "c": "go"}], "", Book.morning(game.ui, LL + LL.slice(0, 2), 5, 45, false, [D.t("Печка остыла."), D.S.kindN[0]])); await snap("bk_m9", 190)
		for q: Array in [[0, 0], [3, 0], [3, 1], [0, 1], [2, 2], [3, 3], [5, 0], [6, 1]]: G.night = q[0]; G.pages = {0: 1, 1: 1}; G.strikes = 1; G.shift = "dark" if q[0] == 2 else ""; Book.open(game, q[1]); await snap("bk_%d%d" % q, 30)
		G.shift = ""; game.ui.modal.visible = false
	if on.call("walk"):
		game.G.night = 0; game.room = "w7"; game.X = 4.6; game.Z = 0.75; game.yaw = 1.2; var p: Dictionary = L.random("H", game.G); p.seat = 0; p.next = 9.0; p.out = false; p.req = "tea"; game.G.cab[0].p = [p]; var a: Dictionary = game.man(p, 0, 0, {"room": "w7", "cab": 0, "seat": 0}); game.sit_down(a); game.act = [a]; game.walk_view(); game.shot = {}; game.busy = false; game.on = true; game.spots_f = game._night_spots; game.tick_f = Callable(); game.set_task(); game.top(D.t("Вагон 7") + ". 23:00"); await snap("walk", 30); game.ui.slip("НАХОДКА", D.S.finds.coal); game.beam = 5.0; await snap("walklamp", 30); game.X = 6.0; game.Z = 1.9; game.yaw = -0.4; await fr(30); game.use(game.spots_c.filter(func(s): return s.id == "p%d" % p.id)[0]); await fr(30); game.tap_say(); game.tap_say(); await snap("talk", 40)
	if on.call("eco"): # новый билет, киоск, телеграмма, последняя станция после рычага
		var G: Dictionary = game.G; seed(5); G.night = 1; G.money = 80; G.strikes = 1; G.poster = 1; G.stock = {"tea": 3, "batt": 2, "coal": 0, "locks": 2}; game.room = "perron"; var p: Dictionary = L.random("F", G)
		while not p.flaw in ["name", "date"]: p = L.random("F", G)
		p.st = "wait"; var a: Dictionary = game.man(p, 4.1, 2.3, {"room": "perron", "puff": true}); a.home = Vector2(4.1, 2.3); game.act = [a]; game.X = 3.2; game.Z = 1.6; game.on = true; game.busy = true; game.sec = 100; game.top("Тальвальд", true); game.meet(a)
		while not game.ui.desk_p.visible: await fr()
		await snap("eco_desk", 70); var was: String = p.flaw; game._new_ticket(game.sv); await snap("eco_new", 30); print("билет: было ", was, ", стало «", p.flaw, "», денег ", G.money, " (ждём 68), доброта ", G.mercy, ", документ ", p.docs.ticket, " паспорт ", p.docs["pass"].name)
		game._fin(game.sv, "later"); await fr(40)
		G.night = 4; G.found = {"lever": 1}; game.run += 1; game.station(); var t := 0
		while t < 900 and not (game.ui.modal.visible): await fr(3); t += 3; if not game.line.is_empty(): game.tap_say()
		await snap("eco_n5", 10); game.ui.modal.visible = false; game.ui.modal.get_meta("w").done(null); await fr(20); print("стоянка ", game.sec, " на перроне ", game.act.size()); game.X = 6.4; game.Z = 1.6; game.yaw = 0.95; await snap("eco_five", 30)
	for n in 4: if on.call("sell%d" % n): # лавка целиком: настоящая станция, подойти, купить, снять выговор, поговорить
		var G: Dictionary = game.G; seed(5); G.night = n; G.money = 90; G.strikes = 1; G.poster = n; G.coal = 2; game.run += 1; game.station(); var t := 0
		while t < 900 and not game.ui.modal.visible: await fr(3); t += 3; if not game.line.is_empty(): game.tap_say()
		game.ui.modal.visible = false; game.ui.modal.get_meta("w").done(null); await fr(20)
		if n == 3: G.tele = 2
		await fr(10); game.X = 14.0; game.Z = 2.6; game.yaw = 0.8; await snap("sell%d_a" % n, 30); var d: Dictionary = game.spots_c.filter(func(q): return q.id == "det")[0]; var at: Vector2 = game.stand(d); game.X = at.x; game.Z = at.y; game.use(d); await snap("sell%d_b" % n, 50); game.tap_say(); game.tap_say(); await fr(12)
		var s: Dictionary = game.spots_c.filter(func(q): return q.id == "shop")[0]; at = game.stand(s); game.X = at.x; game.Z = at.y; await fr(6); game.use(s); await snap("sell%d_c" % n, 40)
		var nx := func() -> void:
			for q in 60:
				await fr(3)
				if not game.line.is_empty() and game.line.wait: game.tap_say()
				elif game.ui.desk_p.visible: break
		var pr := func(k: String) -> bool:
			for q: Button in game.ui.desk.find_children("*", "Button", true, false): if q.text.begins_with(k): q.pressed.emit(); return true
			print("нет кнопки ", k); return false
		await nx.call(); await snap("sell%d_d" % n, 20); var m0: int = G.money; pr.call("Батарейка"); await fr(20)
		for q in 40:
			await fr(3)
			if not game.line.is_empty() and game.line.wait: game.tap_say()
			elif game.mine.has("k"): break
		await snap("sell%d_e" % n, 8); await snap("sell%d_f" % n, 14); await nx.call(); print("лавка ", n, ": батарейка стоила ", m0 - G.money, ", заряд ", G.batt); m0 = G.money; pr.call("Снять"); await snap("sell%d_g" % n, 16); await nx.call(); print("  выговор: ", G.strikes, ", ушло ", m0 - G.money)
		if n in [1, 2]: pr.call("Телеграмма"); await fr(30); await nx.call(); print("  телеграмма: ", G.tele, ", денег ", G.money)
		G.money = 0; pr.call("Уголь"); await snap("sell%d_h" % n, 20); pr.call("Поговорить"); await snap("sell%d_i" % n, 60); await nx.call(); pr.call("Отойти"); await fr(30); print("  часы ", game.clock_on, " сек ", snappedf(game.sec, 0.1), " занят ", game.busy)
	if on.call("steps"): # следы остаются на месте, человек уходит
		var wk: Dictionary = mk.call("miner", 4.6, 2.4, {"puff": true, "tracks": true}); var stn: Dictionary = mk.call("zoya", 6.6, 3.0, {"puff": true, "tracks": true}); var od: Dictionary = mk.call("m03", 8.2, 2.4, {"still": true})
		cam("perron0", 1.2, 3.9, 1.95, [wk, stn, od], {}, 2.1, -0.32); await snap("st0", 20); wk.way = [Vector2(4.4, 1.5), Vector2(1.9, 1.3)]
		var go := func() -> void: while wk.way.size() > 0: game.step(wk, 1.1, 1.0 / 30.0); await get_tree().process_frame
		go.call(); for u in 4: await snap("st%d" % (u + 1), 24)
	if on.call("scare"): # три испуга подряд, по три кадра
		for i in 3:
			game.scare("widow"); for j in 3: await snap("scare%d%d" % [i, j], 9 if j else 5)
			await fr(60)
	if on.call("dark"): # третья ночь: свет погас, щиток, фигура за спиной; потом стук оставленного и радио
		game.G.night = 2; game.room = "w7"; game.X = 7.0; game.Z = 0.75; game.yaw = -1.5; game.act = []; game.items = []; game.walk_view(); game.shot = {}; game.busy = false; game.on = true; game.T = 0.4; game.spots_f = game._night_spots; game.tick_f = Callable(); game.blackout(); await snap("dark0", 40); game.X = 5.0; game.Z = 0.7; game.yaw = 0.0; await snap("dark1", 20); game.beam = 9.0; await snap("dark2", 20)
		game.beam = 0; game.busy = true; game.act = [game.man(L.story("gleb", 2), 3.12, 1.05, {"gleb": true, "room": "w7", "key": "gleb"})]; game._fuse(); for u in 9: await snap("dark3%d" % u, 6)
		await fr(40); await snap("dark5");  game.tap_say(); game.tap_say(); await fr(6); game.busy = false
		var q: Dictionary = L.story("tolik", 0); q.has("x"); q.came = 1; game.G.stat.left = [q]; game.ev = []; game.knock_d = {"r": false, "n": 2, "till": 9.0, "p": q}; game.open_door(); await fr(50); await snap("left0", 40); game.tap_say(); game.tap_say(); await fr(12); await snap("left1", 20); game.ui.modal.visible = false; game.ui.modal.get_meta("w").done(1); game.X = 14.8; await snap("left2", 60); await snap("left3", 30); game.tap_say(); game.tap_say(); await fr(10); game.tick_f = func(dt): for z in game.act: if z.p.has("next"): game.drive(z, dt)
		for u in 3: await snap("left4%d" % u, 24)
		print("вошёл: купе ", game.G.cab.map(func(c): return c.p.size()), " на перроне ", game.G.stat.left.size())
	get_tree().quit()
