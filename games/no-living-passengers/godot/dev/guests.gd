extends Node
## --tool=guests: новые пассажиры в полный рост и лицом
func run(T: Node) -> void:
	var g: Node = T.game; g.G = g.FRESH.duplicate(true); g.run += 1; g.menu.close(); g.G.merge({"used": {}, "box": {}, "stat": {"left": [], "killed": [], "clean": true}, "heat": 1.4, "night": 1, "cab": [], "shift": ""}, true); for i in 4: g.G.cab.append({"p": [], "lock": false})
	var L: Array = D.S.guests; print(L)
	for n in 2:
		var A := []; for i in 5: var p := Folk.story(L[n * 5 + i], 1); p.vis = "m0"; A.append(g.man(p, 3.0 + i * 0.72, 2.6, {"face": PI, "room": "perron1"}))
		g.set_shot({"room": "perron1", "wide": true, "actors": A, "cam": g.still(4.45, 1.35, 0.1, 0.0, -0.1, 1.05)}); await T.snap("g%d" % n, 40)
		for i in 5: g.set_shot({"room": "perron1", "wide": true, "actors": A, "cam": g.still(3.0 + i * 0.72, 1.6, 1.75, 0.0, 0.0, 0.75)}); await T.snap("h%d%d" % [n, i], 30)
	get_tree().quit()
