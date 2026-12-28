extends Node
## --tool=gust: говорит Густав (--id=…), снимок каждые 10 кадров — смотреть, не дёргается ли рука
func run(T: Node) -> void:
	var g: Node = T.game; g.G = g.FRESH.duplicate(true); g.run += 1; g.menu.close(); g.G.merge({"used": {}, "box": {}, "stat": {"left": [], "killed": [], "clean": true}, "heat": 1.4, "night": 2, "cab": [], "shift": ""}, true); for i in 4: g.G.cab.append({"p": [], "lock": false})
	var id := str(D.args.get("id", "gleb")); var a: Dictionary = g.man({"look": id, "sd": 3, "id": id, "g": "m"}, 4.4, 0.62, {"face": -PI / 2, "pose": "stand"}); g.set_shot({"room": "w7", "wide": true, "actors": [a], "cam": g.still(3.1, 1.6, 0.85, 1.72, -0.22, 0.8)}); await T.fr(20); var tx: Array = D.S.cast.gleb.intro
	var ev: Array = Snd.speak(tx[0] + " " + tx[1], {"g": "m", "id": "gleb"}).ev; var k := 0; var t := 0.0
	for i in 160: # 5,3 с речи: рот по звукам, руки как в игре
		t += 1.0 / 30.0; while k < ev.size() and ev[k][0] <= t: a.p.vis = ev[k][2] if ev[k][2] != "" else "m0"; k += 1
		if i in [96, 102, 112, 130, 158]: await T.snap("gw_%03d" % i, 1)
		else: await T.fr(1)
	get_tree().quit()
