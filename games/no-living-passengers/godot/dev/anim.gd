extends Node
## Покадровая съёмка движения: --tool=anim --only=набор. Камера стоит, кадр каждые N.
var t: Node
var g: Node
var n := 0
func mk(id: String, x: float, z: float, o := {}) -> Dictionary: return g.man({"look": id, "sd": 3, "id": id, "g": "f" if id[0] in ["f", "z", "w"] else "m"}, x, z, o)
func cam(r: String, x: float, y: float, z: float, tx: float, ty: float, tz: float, actors: Array, st := {}, fov := 0.7) -> void:
	var d := Vector3(tx - x, ty - y, tz - z); g.set_shot({"room": r, "wide": true, "actors": actors, "st": st, "cam": g.still(x, y, z, atan2(d.x, d.z), atan2(d.y, Vector2(d.x, d.z).length()), fov)})
func shoot(k: String) -> void: await RenderingServer.frame_post_draw; get_tree().root.get_texture().get_image().save_png("%s/%s%02d.png" % [t.out, k, n]); n += 1
func walk(k: String, as_: Array, v: float, frames: int, ev: int) -> void:
	n = 0
	for i in frames:
		for a in as_: if a.has("way") and a.way.size() > 0: g.step(a, v, 1.0 / 30.0)
		await get_tree().process_frame
		if i % ev == 0: await shoot(k)
func run(tl: Node) -> void:
	t = tl; g = tl.game; tl.add_child(self) if get_parent() == null else null
	await t.fr(3); g.G = g.FRESH.duplicate(true); g.run += 1; g.menu.close(); g.G.used = {}; g.G.stat = {"left": [], "killed": [], "clean": true}; g.G.heat = 1.5; g.G.box = {}; g.G.cab = []; for i in 4: g.G.cab.append({"p": [], "lock": false})
	var W: PackedStringArray = str(D.args.get("only", "")).split(","); var who: String = str(D.args.get("who", "miner")); var ev := int(D.args.get("ev", "4")); var fr := int(D.args.get("fr", "48"))
	if "sip" in W: # пьют чай: --who=zoya,miner; сбоку, спереди и в три четверти, от подъёма до последнего глотка
		var i := 0
		for id: String in str(D.args.get("who", "zoya,miner")).split(","):
			var a := mk(id, 5.4, 2.2, {"act": "sip", "face": PI, "fix": true, "puff": false}); a.key = "sip%d" % i; var c: Array = [[4.55, 1.95], [5.4, 1.2], [4.8, 1.35]][i % 3]; cam("perron0", c[0], 1.55, c[1], 5.4, 1.5, 2.1, [a], {}, 0.62); i += 1; n = 0; await t.fr(3)
			var f: Node = g.w3.figs[a.key]; f.cu_t = 2.6
			for j in 13: await t.fr(10); await shoot("sip_%s_" % id)
	if "zoom" in W: # осмотр вблизи: --who=zoya,miner — глаза, зубы, руки, дыхание; живой и попутчик
		for id: String in str(D.args.get("who", "zoya,miner")).split(","):
			var a := mk(id, 5.4, 2.2, {"face": PI, "fix": true}); cam("perron0", 4.8, 1.55, 1.35, 5.4, 1.5, 2.1, [a], {}, 0.62); n = 0
			for k: String in ["eyes", "teeth", "hands", "breath"]:
				for b in 2: g.zoom_view(a.p, k, b == 1, 1.0); await t.fr(26); await shoot("zoom_%s_%s_" % [id, k])
		g.zoom = Callable()
	if "side" in W: # идёт поперёк взгляда
		var a := mk(who, 6.6, 3.2, {"tracks": true}); cam("perron0", 5.4, 1.2, 0.2, 5.4, 0.9, 3.2, [a]); await t.fr(12); a.way = [Vector2(4.2, 3.2)]; await walk("side", [a], 1.1, fr, ev)
	if "away" in W: # уходит
		var a := mk(who, 5.4, 2.4, {"tracks": true}); cam("perron0", 5.0, 1.6, 0.3, 5.4, 0.8, 3.2, [a]); await t.fr(12); a.way = [Vector2(5.6, 5.0)]; await walk("away", [a], 1.1, fr, ev)
	if "come" in W:
		var a := mk(who, 5.4, 5.0, {"tracks": true}); cam("perron0", 5.0, 1.6, 0.3, 5.4, 0.8, 3.2, [a]); await t.fr(12); a.way = [Vector2(5.4, 2.0)]; await walk("come", [a], 1.1, fr, ev)
	if "top" in W:
		var a := mk(who, 6.6, 3.2, {"tracks": true}); cam("perron0", 5.4, 3.6, 1.6, 5.4, 0.4, 3.2, [a]); await t.fr(12); a.way = [Vector2(4.2, 3.2)]; await walk("top", [a], 1.1, fr, ev)
	if "prof" in W:
		var a := mk(who, 6.2, 2.2, {"puff": true}); cam("perron0", 5.4, 1.35, 0.6, 5.4, 1.2, 2.2, [a], {}, 0.9); await t.fr(12); a.way = [Vector2(4.6, 2.2)]; await walk("prof", [a], 0.8, fr, ev)
	if "turn" in W: # углом: вбок, к вагону
		var a := mk(who, 6.4, 3.4, {"tracks": true}); cam("perron0", 4.2, 1.5, 0.5, 5.6, 0.85, 3.0, [a]); await t.fr(12); a.way = [Vector2(5.0, 3.4), Vector2(5.0, 1.8)]; await walk("turn", [a], 1.1, fr, ev)
	if "parade" in W: # разные люди идут вбок, к камере и от неё
		var L: PackedStringArray = str(D.args.get("who", "zoya,tolik,prof,major,singer,f00,f03,m03")).split(","); var A := []; var i := 0
		for id in L: var a := mk(id, 2.6 + i * 0.95, 2.6 + (i % 2) * 0.5); A.append(a); i += 1
		cam("perron0", 5.9, 1.35, -0.1 + 0.3, 5.9, 0.85, 3.0, A, {}, 1.15); await t.fr(12)
		for a in A: a.way = [Vector2(a.x + 1.4, a.z), Vector2(a.x + 1.4, a.z + 1.6)]
		await walk("parade", A, 1.1, fr, ev)
	if "hand" in W: # бумаги туда и обратно
		seed(int(D.args.get("seed", "4"))); g.G.night = 3; g.room = "perron"; var p: Dictionary = load("res://scripts/folk.gd").random("H", g.G); p.st = "wait"; var a: Dictionary = g.man(p, 4.1, 2.3, {"room": "perron", "puff": true}); g.act = [a]; g.X = 3.2; g.Z = 1.6; g.on = true; g.busy = true; g.sec = 100; g.top("Переезд 40 км", true); g.cut = true; g.meet(a); n = 0
		for i in 66: 
			await get_tree().process_frame
			if i % ev == 0 and i > 12: await shoot("ha")
		await t.fr(30); var bt: Array = g.ui.desk.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with("Отойти")); if bt.size(): bt[0].pressed.emit()
		n = 0
		for i in 48:
			await get_tree().process_frame
			if i % ev == 0: await shoot("hb")
	if "tea" in W:
		g.room = "w7"; var p: Dictionary = load("res://scripts/folk.gd").random("H", g.G); p.seat = 0; p.next = 9.0; p.out = false; p.look = who; var a: Dictionary = g.man(p, 6.8, 0.42, {"room": "w7", "cab": 0, "seat": 0}); g.sit_down(a); g.act = [a]; g.G.cab[0].p = [p]; g.X = 6.1; g.Z = 2.0; g.on = true; g.busy = true; g.hold = "tea"; g.look_at_p(a); g.cut = true; await t.fr(20); g.pass_tea(a); n = 0
		for i in 60:
			await get_tree().process_frame
			if i % ev == 0: await shoot("tea")
	if "carry" in W: # фонарь и чай в руке на ходу
		g.room = "w7"; g.act = []; g.X = 2.0; g.Z = 0.75; g.yaw = PI / 2; g.on = true; g.busy = false; g.cut = true; g.spots_f = g._night_spots; g.tick_f = Callable(); g.walk_view(); g.G.batt = 5
		for h in ["tea", "lamp"]:
			g.hold = "tea" if h == "tea" else ""; g.beam = 0.0 if h == "tea" else 99.0; await t.fr(10); n = 0
			for i in fr:
				g.J = Vector2(0, -1) if i > 6 and i < fr - 10 else Vector2.ZERO; await get_tree().process_frame
				if i % ev == 0: await shoot(h)
	if "hunt" in W: # охотник: вышел из купе, идёт на проводника, луч, бежит обратно
		g.room = "w7"; g.G.night = 2; var p: Dictionary = load("res://scripts/folk.gd").random("R", g.G); p.req = ""; p.seat = 0; p.next = 9.0; p.out = false; p.look = who; var a: Dictionary = g.man(p, 0, 0, {"room": "w7", "cab": 0, "seat": 0, "still": true}); g.sit_down(a); g.act = [a]; g.G.cab[0].p = [p]; g.X = 3.0; g.Z = 0.75; g.yaw = PI / 2; g.on = true; g.busy = false; g.cut = true; g.walk_view(); g.spots_f = g._night_spots; g.tick_f = (func(dt): g.drive(a, dt)); await t.fr(10); g.hunt(); a.wait = 0.3; a.me = true; n = 0
		for i in fr:
			if i == 150: g.beam = 3.0; g.shine()
			await get_tree().process_frame
			if i % ev == 0: await shoot("hunt")
	if "pea" in W: # фонарь сел: кнопка «Свисток», попутчик идёт на свист
		g.room = "w7"; g.G.night = 2; var p: Dictionary = load("res://scripts/folk.gd").random("R", g.G); p.req = ""; p.seat = 0; p.next = 9.0; p.out = false; p.look = who; var a: Dictionary = g.man(p, 0, 0, {"room": "w7", "cab": 0, "seat": 0, "still": true}); g.sit_down(a); g.act = [a]; g.G.cab[0].p = [p]; g.X = 3.0; g.Z = 0.75; g.yaw = PI / 2; g.on = true; g.busy = false; g.cut = true; g.walk_view(); g.spots_f = g._night_spots; g.tick_f = (func(dt): g.drive(a, dt)); await t.fr(10); g.G.batt = 0; g.G.heat = 0.6; g.hunt(); a.me = false; a.wait = 0.3; n = 0
		for i in fr:
			if i == 200: g.flash()
			await get_tree().process_frame
			if i % ev == 0: await shoot("pea")
	if "board" in W: # впустили: идёт в вагон мимо остальных
		g.room = "perron"; g.G.night = 1; var A := []; for q in [["m06", 5.75, 3.05], ["zoya", 4.1, 2.3], ["prof", 7.4, 2.3]]: A.append(mk(q[0], q[1], q[2], {"room": "perron", "tracks": true, "puff": true}))
		g.act = A; g.X = 1.2; g.Z = 3.4; cam("perron1", 3.6, 1.6, 3.6, 2.2, 1.0, 0.6, A, {}, 0.95); await t.fr(12); g.send(A[0], 2, 0.5); A[0].p.st = "in"; A[1].p.st = "wait"; A[2].p.st = "wait"; n = 0
		for i in fr:
			g._perron_tick(1.0 / 30.0); if A[0].room == "-": g.shot.actors = [A[1], A[2]]
			await get_tree().process_frame
			if i % ev == 0: await shoot("board")
	if "meet" in W: # двое навстречу в коридоре, и проводник стоит на пути
		g.room = "w7"; g.X = 3.6; g.Z = 0.75; var A := [mk("singer", 9.4, 0.75, {"room": "w7"}), mk("m06", 5.0, 0.75, {"room": "w7"})]; g.act = A; cam("w7", 3.6, 1.6, 0.75, 7.0, 1.1, 0.75, A, {"amb": 0.3}, 0.9); await t.fr(12); A[0].way = [Vector2(4.5, 0.75)]; A[1].way = [Vector2(9.6, 0.75)]; await walk("meet", A, 0.95, fr, ev)
	if "seat" in W: # садится и встаёт: настоящий drive
		g.room = "w7"; var p: Dictionary = load("res://scripts/folk.gd").random("H", g.G); p.seat = 0; p.next = 9.0; p.out = true; p.look = who; var a: Dictionary = g.man(p, 6.8, 0.42, {"room": "w7", "cab": 0, "seat": 0}); g.act = [a]; g.G.cab[0].p = [p]
		var A := [a]; if D.args.has("nb"): A.append(mk("zoya", 6.56, 2.75, {"pose": "sit"}))
		cam("w7", 6.05, 1.75, 0.55, 5.75, 0.75, 2.7, A, {"doors": {0: 1.0}, "amb": float(D.args.get("amb", "0"))}, 1.0); if D.args.has("hall"): cam("w7", 4.0, 1.7, 0.4, 6.0, 0.9, 1.4, A, {"doors": {0: 1.0}}, 0.9)
		await t.fr(12); a.going = true; g.go_seat(a); n = 0; var sk := int(D.args.get("skip", "0"))
		for i in fr:
			g.drive(a, 1.0 / 30.0); await get_tree().process_frame
			if i % ev == 0 and i >= sk: await shoot("seat")
		if D.args.has("up"):
			g.get_up(a, 6.8, 0.42); a.back = 99.0; n = 0
			for i in fr:
				g.drive(a, 1.0 / 30.0); await get_tree().process_frame
				if i % ev == 0: await shoot("up")
	get_tree().quit()
