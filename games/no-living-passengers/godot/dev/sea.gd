extends Node
## --tool=sea: берег моря с разных точек; --room=perron1 — паровоз на станции
func run(T: Node) -> void:
	var g: Node = T.game; g.G = g.FRESH.duplicate(true); g.run += 1; g.menu.close(); var A := []; for i in 4: var p := Folk.random("H", g.G); A.append(g.man(p, 2.0 + i * 1.5, 4.0 + i * 0.7, {"face": 0.0, "puff": false, "tracks": true, "room": "sea"}))
	var C := [[6.0, 1.6, 0.8, 0.0, -0.02, 1.0], [-17.0, 1.4, 4.6, 2.2, 0.02, 1.0], [-21.5, 0.5, -0.9, 1.45, 0.12, 1.0], [-3.0, 1.6, 3.0, -1.2, 0.0, 1.0], [-10.0, 1.6, 4.2, -2.7, 0.0, 1.1], [6.0, 4.2, 1.0, 0.0, -0.25, 1.1]]
	if D.args.has("c"): C = Array(str(D.args.c).split(";")).map(func(q): return Array(q.split_floats(",")))
	for n in C.size(): var c: Array = C[n]; g.set_shot({"room": D.args.get("room", "sea"), "wide": true, "actors": A, "cam": g.still(c[0], c[1], c[2], c[3], c[4], c[5]), "st": {"items": [{"t": "sled", "x": 4.0, "y": 0.05, "z": 3.4, "ya": 1.0}, {"t": "cap", "x": 5.0, "y": 0.05, "z": 2.4, "ya": 0.4}]}}); await T.snap("s%d" % n, 40)
	get_tree().quit()
