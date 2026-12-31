extends Node
## --tool=use --only=coal,tea,… : запускает настоящее действие в игре и снимает его каждые N кадров
var game: Node; var T: Node
func run(t: Node) -> void:
	T = t; game = t.game; var W: PackedStringArray = str(D.args.get("only", "coal")).split(","); var st: int = int(D.args.get("step", 6))
	game.G = game.FRESH.duplicate(true); game.run += 1; game.menu.close(); game.G.used = {}; game.G.stat = {"left": [], "killed": [], "clean": true}; game.G.heat = 0.5; game.G.coal = 5; game.G.tea = 3; game.G.locks = 2; game.G.batt = 3; game.G.night = 2; game.G.cab = []; for i in 4: game.G.cab.append({"p": [], "lock": false})
	game.G.box = {}; await T.fr(6)
	var A := {"coal": ["w7", 3.4, 0.7, -1.2, func(): await game._coal()], "crate": ["w7", 3.0, 0.5, -0.6, func(): await game.burn()], "tea": ["w7", 3.0, 0.8, 0.3, func(): await game._tea()], "pour": ["w7", 3.0, 0.8, 0.3, func(): game.hold = "tea"; await game._tea()], "drink": ["w7", 3.4, 2.3, 0.3, func(): game.hold = "tea"; await game._drink(Vector3(3.92, 0.8, 3.28))],
		"lock": ["w7", 5.6, 0.7, 0.3, func(): await game._lock(game.G.cab[0], 6.0)], "win": ["w7", 11.6, 0.9, 3.0, func(): await game._window()], "mir": ["w7", 13.2, 0.7, 0.4, func(): await game._mirror()], "door": ["w7", 14.6, 0.75, 1.57, func(): await game.go_room("w6", 0.7, 1.05, 1.57).call()], "door0": ["w6", 1.4, 1.05, -1.57, func(): await game.go_room("w7", 15.2, 0.75, -1.57).call()],
		"piano": ["w6", 4.8, 1.2, 0.4, func(): await game._piano()], "bar": ["w6", 3.2, 1.0, -0.2, func(): await sr("bar")], "table": ["w6", 9.0, 1.3, 0.4, func(): await sr("table")],
		"c1": ["w5", 1.6, 1.4, 0.6, func(): await sr("c1")], "c2": ["w5", 3.8, 1.5, 3.2, func(): await sr("c2")], "c3": ["w5", 5.2, 1.4, 0.3, func(): await sr("c3")], "c4": ["w5", 8.2, 1.2, 0.3, func(): await sr("c4")], "safe": ["w5", 9.8, 1.4, 0.4, func(): await sr("safe")],
		"fire": ["loco", 3.0, 1.5, 1.57, func(): await game._fire()], "lever": ["loco", 3.6, 1.5, 0.8, func(): await game._lever()], "key": ["w5", 6.4, 1.5, 1.57, func(): await game._pick_up(game.items[0])], "page": ["w7", 8.4, 0.75, 1.57, func(): await game._pick_up(game.items[0])], "froz": ["w8", 9.4, 1.5, -1.0, func(): await game._frozen(game.act[0], "fz0")],
		"fuse": ["w7", 4.0, 0.7, 0.8, func(): game.G.dark = 2; await game._fuse()], "lurk": ["w8", 7.5, 1.5, -1.57, func(): game.walk_view(); await T.fr(4); game.go_spot(game.spots_c.filter(func(q): return q.id == "seat")[0]); await T.fr(100000)], "seat": ["w8", 1.6, 1.5, -1.57, func(): await game._empty_seat()], "chief": ["loco", 2.6, 1.5, 0.3, func(): await game._chief()], "dig": ["perron", 0, 0, 0, func(): var sp: Dictionary = D.W.rooms["perron2"].spots; await game._dig(Vector3(sp.coal[0], 0.42, sp.coal[1]))]}
	for k in W:
		var a: Array = A[k]; game.room = a[0]; game.X = a[1]; game.Z = a[2]; game.yaw = a[3]; game.pitch = 0.0; game.shot = {}; game.focus = {}; game.cut = true; game.items = []; game.act = []; game.mv = {}; game.hold = ""; game.lit = false; game.goal = {}; game.G.dark = 0
		if k == "key": game.items = [{"id": 1, "x": 7.4, "z": 1.7, "y": 0.02, "room": "w5", "k": "key8"}]
		if k == "page": game.items = [{"id": 1, "x": 9.4, "z": 0.7, "y": 0.02, "room": "w7", "k": 3}]
		if k == "lurk": game.act = [{"lurk": true, "p": {}, "key": "lurkw8", "sd": 6, "look": "priest", "x": 1.6, "z": 1.5, "pose": "stand", "still": true, "room": "w8", "odd": 0.8, "size": 1.0}]; game.on = true; game.T = 0.3; game.ev = []; game.tick_f = game._night_tick; game.spots_f = game._night_spots
		if k == "froz": game.act = [game.man({"look": "prof", "sd": 3, "id": 9, "g": "m"}, 8.4, 2.5, {"pose": "sit", "shut": true, "room": "w8", "fz": 0})]
		if k == "dig": var sp: Dictionary = D.W.rooms["perron2"].spots; game.X = sp.coal[0] - 1.6; game.Z = sp.coal[1] - 0.6; game.yaw = 1.2; game.coal_left = true
		await T.fr(14); print("== ", k); var done := [false]; var go := func(): await a[4].call(); done[0] = true
		go.call(); var n := 0
		while n < int(D.args.get("n", 14)): await T.snap("%s_%02d" % [k, n], st); n += 1
		print(k, " готово: ", done[0]); game.run += 1; await T.fr(20); game.ui.clr(); game.zoom = Callable(); game.mine = {}; game.busy = false
	get_tree().quit()
func sr(id: String) -> void: await game.search(id, 0, 0, 0, "", func(): return "coal").go.call()
