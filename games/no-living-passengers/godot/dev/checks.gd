extends Node
## --tool=checks: проверка пассажира по шагам — стекло, свет в глаза, зубы, руки
func run(t: Node) -> void:
	var g: Node = t.game; g.G = g.FRESH.duplicate(true); g.run += 1; g.menu.close(); g.G.night = 3; g.G.batt = 5; g.G.used = {}; g.G.cab = []; for i in 4: g.G.cab.append({"p": [], "lock": false})
	g.G.stat = {"left": [], "killed": [], "clean": true}; await t.fr(3)
	g.act = []; g.room = "perron"; g.on = true; g.sec = 200.0; var p: Dictionary = Folk.random("H", g.G); p.st = "wait"; var a: Dictionary = g.man(p, 4.1, 2.3, {"room": "perron", "puff": true}); g.act.append(a); g.look_at_p(a); g.serve(p, a); await t.fr(40)
	for q: String in ["breath", "eyes", "teeth", "hands"]:
		var B: Array = g.ui.desk.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("t") and b.get_meta("t") == q); if B.is_empty(): print("нет кнопки ", q); continue
		B[0].pressed.emit(); for i in 5: await t.snap("%s_%d" % [q, i], [9, 7, 60, 20, 8][i])
		while g.sv.busy: await t.fr(2)
	get_tree().quit()
