extends Node
## Снимки третьего действия: --part=staal|nora|round|quay|wave|last|dawn [--home=…] [--w=0,1,…]
var g: Node; var T: Node; var k := 0
func sn(n: String, w := 12) -> void: await T.snap(n, w)
func tap() -> void: # закрыть реплику
	for i in 3: if not g.line.is_empty(): g.tap_say(); await get_tree().process_frame
func lines(pre: String, n: int, w := 26) -> void: # n реплик подряд, каждую снять
	for i in n:
		var t := 0
		while g.line.is_empty() and t < 200: t += 1; await get_tree().process_frame
		if g.line.is_empty(): return
		await sn("%s%d" % [pre, i], w); await tap(); await T.fr(3)
func press(t: String) -> void:
	for i in 200:
		for q in g.ui.desk.find_children("*", "Button", true, false): if q.text.begins_with(t): q.pressed.emit(); return
		await get_tree().process_frame
	print("нет кнопки ", t, g.ui.desk.find_children("*", "Button", true, false).map(func(b): return b.text))
func run(t: Node) -> void:
	T = t; g = T.game; g.clock_on = false; var part: String = D.args.get("part", "staal"); var o: Dictionary = g.FRESH.duplicate(true); seed(int(D.args.get("seed", 3)))
	o.night = 5 if part in ["staal", "round", "nora"] else 6; o.money = 90; o.coal = 5; o.locks = 2; o.saved = 15; o.mercy = 20.0; o.vera = "vera7"; o.found = {"lever": 1, "crew": 1}; for q in str(D.args.get("home", "major,nina,singer,switcher,strongman,clerk,prof,miner")).split(","): if q != "": o.home[q] = 1; o.met[q] = 1
	o.glass = int(D.args.get("glass", 0 if part == "staal" else 1)); g.G = o; g.run += 1; g.menu.close(); g.save(); D.cfg.sound = 0
	if part == "staal":
		g.go(false); var L := 0
		while g.G.glass == 0 or L < 60 and not g.on: # интро
			L += 1
			if g.ui.modal.visible: await sn("m%d" % k, 6); k += 1; g.ui.modal.visible = false; g.ui.modal.get_meta("w").done(null)
			if not g.line.is_empty(): await sn("t%d" % k, 24); k += 1; await tap()
			if not g.ui.desk.find_children("*", "Button", true, false).is_empty(): await press(D.t("Пар из термоса") if D.args.has("fog") else D.t("Дыхнуть честно")); await sn("br1", 12); await sn("br2", 34)
			await T.fr(2)
			if L > 400: break
		while not g.clock_on or g.ui.modal.visible or not g.line.is_empty(): await T.fr(2); await clr()
		for q in g.act: if q.p.get("st", "") == "loc" and D.args.has("loc"): g.X = q.x; g.Z = 4.7; g.look_at_p(q); await sn("loc_%s" % str(q.x), 16)
		g.walk_view(); g.sec = 900; g.X = 9.0; g.Z = 1.8; g.yaw = 0.0; await sn("walk", 30)
		for a in g.act: if a.p.get("key", "") in ["ebba", "groom", "doctor", "lightman"]: await meet(a)
	else:
		if part == "quay":
			g.on = false; g.go(false); await T.fr(30)
			await T.fr(8); while g.act.filter(func(q): return q.p.get("st", "") == "wait").is_empty() or not g.on or g.ui.modal.visible or not g.line.is_empty(): await T.fr(2); await clr()
		if part == "quay": await sn("q0", 30); g.X = 14; g.Z = 2.2; g.yaw = 0.0; await sn("q1", 20); g.yaw = -1.0; await sn("q2", 20)
		if part == "quay":
			var s: Array = g.spots_c.filter(func(q): return str(q.id).begins_with("p") and q.get("mark", false)); print("точек ", g.spots_c.map(func(q): return q.t)); if s.size(): g.use(s[0]); await sn("call", 30); await tap(); await sn("in", 40)
			get_tree().quit(); return
		g.a3.g = g; g.a3.reset(); g.lit = false; g.sec = 999; g.G.cab = []; for i in 4: g.G.cab.append({"p": [], "lock": false})
		g.G.merge({"heat": 1.5, "stat": {"left": [], "killed": [], "clean": true}, "stock": {}, "used": {}, "over": false, "shift": "", "box": {}}, true); var ks: Array = g.G.home.keys(); if part == "round": ks = ["doctor", "lightman", "groom", "ebba", "nina"]
		if part == "nora": ks = ["ebba", "groom"]
		for i in mini(8, ks.size()): var p: Dictionary = g.a3.own(ks[i], 6); p.st = "in"; p.seat = i / 4; p.req = ""; g.G.cab[i % 4].p.append(p)
		if part in ["wave", "last", "dawn"] and not D.args.has("bare"): var p := Folk.random("H", g.G); p.st = "in"; g.a3.extra.append(p)
		g.night()
		while not g.on: await get_tree().process_frame; await clr()
		g.guide.stop(); g.ev = []; await T.fr(5)
		if part == "nora":
			g.X = 5.8; g.Z = 0.75; g.yaw = -1.1; await sn("n0", 30); g.X = 4.0; g.Z = 0.8; g.yaw = 0.2; await sn("n1", 30); var a: Dictionary = g.act.filter(func(q): return q.has("nora"))[0]; g.use({"go": g.a3.nora_talk.bind(a)}); await lines("nt", 3); await sn("menu", 20)
			for b: Button in g.ui.desk.find_children("*", "Button", true, false): print(b.text)
			g.run += 1; g.busy = false; g.ui.clr(); g.walk_view(); await T.fr(10)
			for x in g.alive(): if x.p.key == "ebba": g.busy = true; g.look_at_p(g.act_of(x.p)); g.a3.ebba(g.act_of(x.p)); await lines("eb", 1, 40); await sn("eb_m", 20)
		if part == "round":
			if D.args.has("jump"): var d: Dictionary = g.a3.key("doctor"); d.c.p.erase(d.p); g.act.erase(g.act_of(d.p)); g.G.stat.left.append(d.p); g.X = 7.0; g.yaw = 1.57; g.a3.round_go(); for i in 6: await sn("j%d" % i, 40)
			g.X = 5.0; g.Z = 0.75; g.yaw = 1.57; g.a3.round_go(); for i in 5: await sn("r%d" % i, 40); await tap()
			var a: Dictionary = g.a3.rnd.a; g.X = a.x; g.Z = 0.7; g.yaw = 0.0; await sn("r_door", 20); g.use({"go": g.a3.round_stop}); await sn("r_ask", 20)
			await press(D.S.round.b[1]); await sn("r_hand", 14); await sn("r_hand2", 30); await tap(); await sn("r_end", 30); g.a3.patrol(); await sn("pat", 20)
		if part == "wave":
			for w in str(D.args.get("w", "0,1,2,3")).split(","):
				var i := int(w); g.X = 9.0; g.Z = 0.75; g.G.heat = 1.6; g.a3.begin(i); var P: Array = g.a3.POST[g.a3.wave.post]; g.yaw = atan2(P[0] - g.X, P[1] - g.Z); await sn("w%d_a" % i, 24); await tap(); if D.args.has("bare"): g.G.locks = 0
				if i == 5: for q in 3: g.X = [9.6, 6.0, 9.0][q]; g.Z = 0.9; g.yaw = [-2.5, PI, 2.4][q]; await sn("w5_win%d" % q, 16)
				g.X = {"door": 12.6, "stove": 4.2, "light": 7.0, "people": 7.4}[g.a3.wave.post]; g.yaw = atan2(P[0] - g.X, P[1] - g.Z); await sn("w%d_b" % i, 40); await tap()
				var sp: Dictionary = g.a3.spot(); g.X = clampf(P[0] - (0.9 if g.a3.wave.post == "door" else 0.4), 0.6, 15); g.Z = 0.7; await T.fr(4); g.use(sp); await sn("w%d_p" % i, 46)
				var B: Array = g.ui.desk.find_children("*", "Button", true, false); print(i, " ", g.a3.wave.post, " ", B.map(func(b): return b.text + "|" + str(b.get_meta("small", "")))); if D.args.has("pay"): await press(D.S.post.pay[g.a3.wave.post][0]); for q in 5: await sn("w%d_h%d" % [i, q], 9)
				else:
					B[0].pressed.emit(); await sn("w%d_h" % i, 44); await tap()
				await T.fr(8); await tap(); await sn("w%d_z" % i, 20); await tap(); await T.fr(60)
		if part == "last":
			g.busy = false; g.use({"go": g.a3.last}); await lines("l", 1, 50)
			while not g.ui.modal.visible: await T.fr(2); await tap()
			await sn("l0"); print("люди ", g.act.map(func(q): return [q.look, q.x, q.z, q.room])); await sn("card", 10); g.ui.modal.visible = false; g.ui.modal.get_meta("w").done(1); await sn("l_h", 22); await sn("l_h2", 14); await sn("l_h3", 20); await sn("l_z", 80)
		if part == "dawn":
			g.on = false; g.G.coal8 = 1; g.a3.held = [["Гуннар", "door"], ["Стефан", "stove"], ["Тора", "light"], ["Нина", "people"], ["Густав", "stove"], ["Нора", "door"]]; g.a3.dawn(); await sn("card", 20); g.ui.modal.visible = false; g.ui.modal.get_meta("w").done(1); await lines("d", 2, 50); await press(D.t("Дыхнуть на стекло")); await sn("d_b", 30); await sn("d_b2", 60); await T.fr(60)
	get_tree().quit()
func meet(a: Dictionary) -> void:
	g.X = a.x; g.Z = a.z - 1.6; g.ui.clr(); g.use({"go": g.serve.bind(a.p, a)}); await T.fr(3)
	for i in 5:
		var t := 0
		while g.line.is_empty() and t < 60: t += 1; await get_tree().process_frame
		if g.line.is_empty(): break
		await sn("%s%d" % [a.p.key, i], 24); await tap(); await T.fr(4)
	await sn("%s_desk" % a.p.key, 40)
	for b: Button in g.ui.desk.find_children("*", "Button", true, false): if b.text == D.t("Поручитель"): b.pressed.emit(); await T.fr(4); for i in 3: await lines("%s_v%d_" % [a.p.key, i], 1); 
	await sn("%s_chip" % a.p.key, 20); g.run += 0; if not g.sv.is_empty(): await press(D.t("Отойти")); await T.fr(20); await clr()
func clr() -> void:
	if g.ui.modal.visible: g.ui.modal.visible = false; g.ui.modal.get_meta("w").done(null)
	if not g.line.is_empty(): await tap()
