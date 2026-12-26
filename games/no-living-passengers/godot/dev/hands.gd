extends Node
## --tool=hands --who=a,b: все положения рук крупно, спереди и сбоку
func run(t: Node) -> void:
	var g: Node = t.game; g.G = g.FRESH.duplicate(true); g.run += 1; g.menu.close(); g.G.heat = 1.5; await t.fr(3)
	for id: String in str(D.args.get("who", "gleb,nina,miner,zoya")).split(","):
		var n := 0
		for q: Array in [["", ""], ["give", "hg"], ["give", "hp"], ["ask", ""], ["show", ""], ["claw", ""], ["shield", ""], ["keep", ""], ["talk", ""]]:
			for side in ([0.0, 0.9] if D.args.has("side") else [0.0]):
				var a := {"p": {"vis": "a"} if q[0] == "talk" else {}, "key": "h" + id + str(n), "sd": 6, "look": id, "x": 5.4, "z": 2.6, "room": "perron", "pose": "stand", "act": "" if q[0] == "talk" else q[0], "doc": q[1]}
				g.set_shot({"room": "perron0", "wide": true, "actors": [a], "st": {}, "cam": g.still(5.4 + sin(side) * 1.25, 1.35, 2.6 - cos(side) * 1.25, -side, -0.08, 1.0)}); await t.snap("%s_%02d" % [id, n], 40); n += 1
	get_tree().quit()
