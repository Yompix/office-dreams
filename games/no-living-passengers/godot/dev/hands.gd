extends Node
## --tool=hands --who=a,b: все положения рук крупно, спереди и сбоку
func run(t: Node) -> void:
	var g: Node = t.game; g.G = g.FRESH.duplicate(true); g.run += 1; g.menu.close(); g.G.heat = 1.5; await t.fr(3)
	if D.args.has("acts"): # --acts=sip --every=8 --n=14: движение по кадрам
		for ac: String in str(D.args.acts).split(","):
			for side: float in [0.0, 1.0]:
				var a := {"p": {}, "key": "x%s%s" % [ac, side], "sd": 2, "look": str(D.args.get("who", "gleb")), "x": 5.4, "z": 2.6, "room": "perron", "pose": str(D.args.get("pose", "stand")), "act": ac, "fix": true, "face": PI}
				g.set_shot({"room": "perron0", "wide": true, "actors": [a], "st": {}, "cam": g.still(5.4 + sin(side) * 1.35, 1.3, 2.6 - cos(side) * 1.35, -side, -0.1, 0.95)})
				for i in int(D.args.get("n", 14)): await t.snap("%s%d_%02d" % [ac, int(side), i], int(D.args.get("every", 8)))
		get_tree().quit(); return
	for id: String in str(D.args.get("who", "gleb,nina,miner,zoya")).split(","):
		var n := 0
		for q: Array in [["", ""], ["give", "hg"], ["give", "hp"], ["ask", ""], ["show", ""], ["claw", ""], ["shield", ""], ["keep", ""], ["talk", ""]]:
			for side in ([0.0, 0.9] if D.args.has("side") else [0.0]):
				var a := {"p": {"vis": "a"} if q[0] == "talk" else {}, "key": "h" + id + str(n), "sd": 6, "look": id, "x": 5.4, "z": 2.6, "room": "perron", "pose": "stand", "act": "" if q[0] == "talk" else q[0], "doc": q[1]}
				g.set_shot({"room": "perron0", "wide": true, "actors": [a], "st": {}, "cam": g.still(5.4 + sin(side) * 1.25, 1.35, 2.6 - cos(side) * 1.25, -side, -0.08, 1.0)}); await t.snap("%s_%02d" % [id, n], 40); n += 1
	get_tree().quit()
