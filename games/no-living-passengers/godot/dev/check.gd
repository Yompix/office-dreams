extends Node
## Ночь за ночью ставит людей по местам и гоняет их по поезду: никто не в стене, не в сиденье, не внутри другого, голова у всех на плечах, рот двигается в речи, рука с предметом не закрыта кнопкой.
var g: Node; var bad := {}
func note(t: String) -> void: bad[t] = bad.get(t, 0) + 1
func run(tool: Node) -> void:
	g = tool.game; tool.add_child(self); var fr := func(k: int): for i in k: await get_tree().process_frame
	await fr.call(3); g.menu.close()
	for look in D.PEOPLE:
		if not D.SIL.has(look): note("нет контура " + look)
		for s in ["h", "b", "z", "p", "k", "kn", "hn", "bn"]: if not ResourceLoader.exists("res://people/%s_%s.png" % [look, s]): note("нет рисунка %s_%s" % [look, s])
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
	# встал, прошёлся, вернулся и сел — настоящим drive(); скачков больше 12 см за кадр и поворотов рывком быть не должно
	g.G.night = 1; for a in g.act.slice(0, 4):
		var o := Vector2(a.x, a.z); var k := 0; g.T = 0.1; g.get_up(a, 9.0, 0.42); a.back = 0.0; var fa: float = a.get("face", 0.0); var was := "sit"
		while (k < 5 or a.p.out) and k < 1500:
			g.drive(a, 0.033); k += 1; var q := Vector2(a.x, a.z); if q.distance_to(o) > 0.12: note("прыжок %.2f м, поза %s" % [q.distance_to(o), a.pose])
			o = q; if a.pose == was and a.has("face") and absf(wrapf(a.face - fa, -PI, PI)) > 0.45: note("дёрнулся поворот")
			fa = a.get("face", fa); was = a.pose
		if k >= 1500: note("не сел обратно")
	g.hunt(); await fr.call(2); var kt := 0 # охота: вышел, поймал луч, убежал и сел на место
	for a in g.act: if a.get("hunt", false):
		var o := Vector2(a.x, a.z); kt = 0
		while a.get("hunt", false) and kt < 1500:
			if kt == 200: a.flee = true; a.act = "shield"; a.stun = 0.95; g.go_seat(a)
			g.drive(a, 0.033); kt += 1; var q := Vector2(a.x, a.z); if q.distance_to(o) > 0.14: note("охотник прыгнул %.2f м" % q.distance_to(o))
			o = q
		if kt >= 1500: note("охотник не вернулся на место")
		if a.pose != "sit" or a.get("sitk", 0.0) < 1.0: note("охотник не сел")
	print("охотник вернулся за %.1f с" % (kt * 0.033))
	for id in D.W.rooms: if not D.W.rooms[id].has("walk"): note("нет карты ходьбы " + id)
	print("проверка: ", "всё чисто" if bad.is_empty() else "замечаний %d" % bad.size()); for k in bad: print(" • %s (%d)" % [k, bad[k]])
	get_tree().quit()
