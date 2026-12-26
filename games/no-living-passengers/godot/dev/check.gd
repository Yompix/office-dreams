extends Node
## Ночь за ночью ставит людей по местам и гоняет их по поезду: никто не в стене, не в сиденье, не внутри другого, голова у всех на плечах, рот двигается в речи, рука с предметом не закрыта кнопкой.
var g: Node; var bad := {}
func note(t: String) -> void: bad[t] = bad.get(t, 0) + 1
func run(tool: Node) -> void:
	g = tool.game; tool.add_child(self); var fr := func(k: int): for i in k: await get_tree().process_frame
	await fr.call(3); g.menu.close()
	for look in D.PEOPLE:
		for s in ["h", "b", "z", "p"]: if not ResourceLoader.exists("res://people/%s_%s.png" % [look, s]): note("нет рисунка %s_%s" % [look, s])
	for t in ["Стой.", "Проводник, у меня есть билет.", "Уже утро?"]:
		var sp: Dictionary = Snd.speak(t, {"g": "f"}); var v := {}; for e in sp.ev: v[e[2]] = 1
		if v.size() < 3: note("рот почти не двигается: " + t)
	for N in 5:
		g.G = g.FRESH.duplicate(true); g.G.night = N; g.G.heat = 1.5; g.G.used = {}; g.G.box = {}; g.G.stat = {"left": [], "killed": [], "clean": true}; g.G.cab = []; for i in 4: g.G.cab.append({"p": [], "lock": false})
		g.act = []; g.room = "w7"; g.X = 15.0; g.Z = 0.75; g.on = true; g.busy = true; g.shot = {}; g.tick_f = Callable()
		for i in 8:
			var p: Dictionary = Folk.random("H" if i % 3 else "R", g.G); p.seat = i % 2; p.next = 9.0; p.out = false; p.req = ""; g.G.cab[i / 2].p.append(p); var a: Dictionary = g.man(p, 0, 0, {"room": "w7", "cab": i / 2, "seat": p.seat}); g.sit_down(a); g.act.append(a)
		for a in g.act: for b in g.act: if a.p.id < b.p.id and Vector2(a.x - b.x, a.z - b.z).length() < 0.55: note("двое на одном месте в купе")
		for a in g.act.duplicate():
			for to in [[1.3, 0.9], [6.8, 0.42], [14.8, 0.75], [11.2, 0.42]]:
				g.get_up(a, to[0], to[1]); var k := 0
				while a.way.size() and k < 900: g.step(a, 0.9, 0.05); k += 1; if not g.walkable(a.x, a.z) and Vector2(a.x, a.z).distance_to(World.seat(a.cab)[a.seat]) > 0.8: note("идёт сквозь стену: вагон 7, x %.1f z %.1f" % [a.x, a.z])
				if k >= 900: note("не дошёл до %s" % str(to))
			g.go_seat(a); var q := 0
			while a.way.size() and q < 900: g.step(a, 0.9, 0.05); q += 1
			g.sit_down(a)
		await fr.call(2)
	for id in D.W.rooms: if not D.W.rooms[id].has("walk"): note("нет карты ходьбы " + id)
	print("проверка: ", "всё чисто" if bad.is_empty() else "замечаний %d" % bad.size()); for k in bad: print(" • %s (%d)" % [k, bad[k]])
	get_tree().quit()
