extends Node
## --tool=scare --only=face,hands,… --step=N --n=N: ночь с пассажирами, страшилка запускается сразу, снимки каждые N кадров. closer — перрон
var g: Node; var T: Node
func run(t: Node) -> void:
	T = t; g = t.game; var W: PackedStringArray = str(D.args.get("only", "face")).split(","); var st := int(D.args.get("step", 20)); var cnt := int(D.args.get("n", 8)); var v := int(D.args.get("v", 0))
	g.G = g.FRESH.duplicate(true); g.run += 1; g.menu.close(); g.G.merge({"used": {}, "box": {}, "stat": {"left": [], "killed": [], "clean": true}, "heat": 1.4, "night": 2, "cab": [], "shift": ""}, true); for i in 4: g.G.cab.append({"p": [], "lock": false})
	g.G.over = false; g.a3.g = g; g.a3.reset(); await T.fr(4)
	for k in W:
		g.act = []; g.sc.drop(); g.shot = {}; g.focus = {}; g.cut = true; g.on = true; g.busy = false; g.room = "w7"; g.X = 5.2; g.Z = 0.95; g.yaw = PI / 2 + 0.55; g.pitch = 0.0; g.T = 0.3; g.ev = []; g.items = []; g.goal = {}; g.guide.stop()
		for c in g.G.cab: c.p = []
		for i in 4: for s in 2: if i != 2 or s: var p := Folk.random("H" if s else "R", g.G); p.seat = s; p.req = ""; p.out = false; p.done = {}; p.next = 9.0; g.G.cab[i].p.append(p); var a: Dictionary = g.man(p, 0, 0, {"room": "w7", "cab": i, "seat": s, "still": not s}); g.sit_down(a); g.act.append(a)
		g.tick_f = g._night_tick; g.spots_f = g._night_spots
		if k in ["face", "hands", "halt"]: g.X = 6.0; g.Z = 1.05; g.yaw = PI / 2 + 0.75
		if k == "turn": g.X = 8.0; g.Z = 1.5; g.yaw = 0.0
		if k == "under": g.X = 10.0; g.Z = 1.4; g.yaw = 0.0
		if k == "wall" or k == "double": g.X = 2.5; g.Z = 0.75; g.yaw = PI / 2
		if k == "lure": g.X = 1.2 if D.args.has("far") else 9.0; g.Z = 0.7; g.yaw = PI / 2
		if k == "closer":
			g.room = "perron"; g.act = []; g.G.night = 1; var cr: Array = D.W.rooms.perron1.crowd; for i in 6: var p := Folk.random("H", g.G); p.st = "wait"; g.act.append(g.man(p, cr[i][0], cr[i][1], {"room": "perron", "tracks": true, "puff": true})); g.act[-1].home = Vector2(cr[i][0], cr[i][1])
			g.X = 3.0; g.Z = 1.4; g.yaw = 1.2; g.tick_f = g._perron_tick; g.spots_f = g._perron_spots; g.w3.no_prints(); g.ps = []; g.coal_left = false
		await T.fr(20); print("== ", k)
		for i in v: Folk.deal("sc " + k, D.S.scares.get(k, [0, 1, 2]))
		if k == "closer": await T.snap("closer%d_aa" % v, 4); print(g.act.map(func(a): return [a.p.st, a.x, a.z, a.get("way")])); g.closer(); await T.fr(60); print(g.act.map(func(a): return [a.p.st, a.x, a.z, a.get("way")]), " я ", g.X, g.Z, g.room, g.closer_t)
		if k in ["lunge", "murder"]: # наскок (вид — --v=0..2) и убийство в купе (--cab=N, --lock=1)
			g.X = float(D.args.get("x", "5.2")); g.Z = 0.75; g.yaw = PI / 2; g.scare_n = v
			if k == "lunge": g.scare(str(D.args.get("look", "m07")))
			else: var ci := int(D.args.get("cab", 1)); g.G.cab[ci].lock = D.args.has("lock"); var kr: Dictionary = g.G.cab[0].p[0]; g.kill(kr, g.G.cab[ci].p[-1], ci)
			for i in cnt: await T.snap("%s%d_%02d" % [k, v, i], st)
			continue
		if k != "closer": g.sc.begin(k)
		if k == "face": g.sc.a.x = 6.8
		if k == "hands": g.sc.o.x = 6.8
		for i in cnt:
			if D.args.has("dbg"): print(k, i, " ", g.sc.on, " ", g.sc.a.get("x"), " я ", g.X, " t ", g.sc.t, " busy ", g.busy, " figs ", g.w3.figs.keys())
			if k == "steps": g.J = Vector2(0, -0.8) if i < cnt - 3 else Vector2.ZERO
			if k in ["wall", "double"]: for j in 2: g.go1(0.09 * st / 6.0, 0)
			await T.snap("%s%d_%02d" % [k, v, i], st)
			if k == "steps" and i == cnt - 3: g.yaw = -PI / 2; g.pitch = -0.45; g.look_t = -1.0
		if k == "under": var s: Dictionary = g.sc.spot(); print(s.get("t")); g.use(s); for i in 6: await T.snap("%s%d_b%02d" % [k, v, i], 26)
	get_tree().quit()
