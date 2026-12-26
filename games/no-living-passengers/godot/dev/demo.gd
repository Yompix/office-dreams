extends Node
## Ролик игры: сама проходит меню, проверку, ночь. Запись: --write-movie файл.avi -- --tool=demo --part=1|2
var g: Node
func w(s: float) -> void: await get_tree().create_timer(s).timeout
func b(t: String) -> void:
	for x in g.ui.desk.find_children("*", "Button", true, false): if x.text.begins_with(t) and not x.disabled: x.pressed.emit(); return
	print("нет кнопки ", t)
func mod(i := 0) -> void: g.ui.modal.visible = false; g.ui.modal.get_meta("w").done(g.ui.modal.get_meta("o")[i].get("v"))
func skip() -> void: while not g.line.is_empty() and g.line.wait: await w(0.2); if not g.line.is_empty() and g.line.done: await w(0.7); g.tap_say()
func run(tool: Node) -> void:
	g = tool.game; tool.add_child(self); seed(int(D.args.get("seed", "5")))
	if D.args.get("part", "1") == "1": await one()
	else: await two()
	get_tree().quit()
func one() -> void:
	g.splash(); while g.splash_on: await w(0.1)
	await w(4.5); g.G = g.FRESH.duplicate(true); g.G.night = 1; g.run += 1; g.menu.close(); g.go(false); await w(1.2); await skip()
	while not g.ui.modal.visible: await w(0.1)
	await w(1.6); mod(); await w(1.0)
	for i in 1:
		var s: Array = g.spots_c.filter(func(q): return str(q.id).begins_with("p") and q.mark); if s.is_empty(): break
		g.go_spot(s[0]); while g.sv.is_empty() or g.sv.over: await w(0.1)
		while not g.ui.desk_p.visible: await w(0.1)
		await w(1.4); b("Стекло"); await w(4.8); b("Фонарь"); await w(4.4); b("ДО СТАНЦИИ"); await w(2.0); b("Впустить" if not g.sv.p.rider or g.sv.p.kind else "Отказать"); await w(2.6)
		var q := 0.0
		while q < 6.0 and not g.ui.desk.find_children("*", "Button", true, false).any(func(x): return x.text.begins_with("Купе")): await w(0.2); q += 0.2
		await w(0.8); b("Купе %d" % (i + 1))
		await w(1.6)
func two() -> void:
	g.menu.close(); g.G = g.FRESH.duplicate(true); g.G.night = 1; g.run += 1; g.G.used = {}; g.G.stat = {"left": [], "killed": [], "clean": true}; g.G.heat = 2.0; g.G.batt = 6; g.G.cab = []; for i in 4: g.G.cab.append({"p": [], "lock": false})
	for i in 3: var p: Dictionary = Folk.random("H" if i != 1 else "R", g.G); p.seat = i % 2; g.G.cab[i].p.append(p)
	g.night(); await w(2.0); while g.busy: await w(0.1)
	g.goal = {"way": g.route("w7", g.X, g.Z, 6.0, 1.95), "yaw": 0.0}; await w(4.5); var s: Array = g.spots_c.filter(func(q): return str(q.id).begins_with("p") and str(q.id) != "pg0"); if s.size(): g.use(s[0]); await w(1.0); await skip2(); b("О дороге"); await w(3.2); await skip2(); b("О себе"); await w(3.0); await skip2(); b("Уйти"); await w(0.8); g.goal = {"way": g.route("w7", g.X, g.Z, 3.0, 0.75), "yaw": 1.57}; await w(4.0); g.hunt(); await w(3.5)
	for i in 60:
		var h: Array = g.act.filter(func(a): return a.get("hunt", false) and not a.flee); if h.is_empty(): break
		g.yaw = lerp_angle(g.yaw, atan2(h[0].x - g.X, h[0].z - g.Z), 0.25); if i % 10 == 0: print("охота ", h[0].x, " ", h[0].z, " я ", g.X, " ", g.sees(h[0]))
		if i > 24 and g.sees(h[0]):
			g.flash(); print("вспышка ", h[0].x, " ", h[0].z, " я ", g.X, " ", g.Z, " взгляд ", g.yaw)
			for k in 6: await w(0.25); print("  после ", h[0].x, " ", h[0].z, " ", h[0].act, " путь ", h[0].way.size()); if D.args.has("out"): get_tree().root.get_texture().get_image().save_png("%s/k%d.png" % [D.args.out, k])
			break
		await w(0.1)
	await w(4.0)
func skip2() -> void: await skip()
