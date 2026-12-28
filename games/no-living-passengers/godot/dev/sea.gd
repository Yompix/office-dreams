extends Node
## --tool=sea: берег моря с разных точек
func run(T: Node) -> void:
	var g: Node = T.game; g.G = g.FRESH.duplicate(true); g.run += 1; g.menu.close(); var A := []; for i in 4: var p := Folk.random("H", g.G); A.append(g.man(p, 2.0 + i * 1.5, 4.0 + i * 0.7, {"face": 0.0, "puff": false, "tracks": true, "room": "sea"}))
	var C := [[6.0, 1.6, 0.8, 0.0, -0.02, 1.0], [9.5, 1.5, 9.4, PI + 0.5, 0.02, 1.0], [-3.0, 1.3, 3.0, 1.1, 0.0, 1.0], [6.0, 4.2, 1.0, 0.0, -0.25, 1.1]]
	for n in C.size(): var c: Array = C[n]; g.set_shot({"room": "sea", "wide": true, "actors": A, "cam": g.still(c[0], c[1], c[2], c[3], c[4], c[5])}); await T.snap("s%d" % n, 40)
	get_tree().quit()
