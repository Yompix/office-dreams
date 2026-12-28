extends Node
## --tool=speed: на что уходит кадр. Без окна: сборка людей и вход в комнаты; с окном: цена света, теней, людей, интерфейса и последнего прохода
var g: Node
func ms(n := 14) -> float:
	for i in 4: await RenderingServer.frame_post_draw
	var t := Time.get_ticks_usec(); for i in n: await RenderingServer.frame_post_draw
	return (Time.get_ticks_usec() - t) / 1000.0 / n
func crowd(r: String, n: int) -> void:
	var ids := ["zoya", "major", "gleb", "selma", "m03", "f02", "miner", "nina"]; var L := []
	for i in n: L.append({"key": "q%d" % i, "look": ids[i], "sd": i, "x": 3.5 + i * 1.2, "z": 1.2 + (i % 3) * 0.7, "pose": "stand", "still": false, "size": 1.0, "p": {}})
	g.set_shot({"room": r, "actors": L, "st": {"beam": 1.0}, "cam": func(_t: float) -> Dictionary: return {"x": 1.8, "y": 1.6, "z": 1.0, "yaw": 1.4, "pitch": 0.0, "fov": 1.1}})
func run(tool: Node) -> void:
	g = tool.game; await tool.fr(5)
	if DisplayServer.get_name() != "headless":
		for r: String in str(D.args.get("rooms", "perron1,w7")).split(","):
			crowd(r, 6); await ms(6); var o := [r, await ms()]; var rid: RID = g.w3.get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(rid, true); await ms(3); o.append("команды %.1f" % RenderingServer.viewport_get_measured_render_time_cpu(rid))
			g.ui.visible = false; o.append("без интерфейса %.0f" % await ms()); g.ui.visible = true
			g.w3.beam.shadow_enabled = false; o.append("без тени фонаря %.0f" % await ms()); g.w3.beam.shadow_enabled = true
			for l in g.w3.lamps: l.visible = false
			o.append("без ламп %.0f" % await ms())
			for l in g.w3.lamps: l.visible = true
			crowd(r, 0); o.append("без людей %.0f" % await ms()); var s: Vector2i = g.w3.size; g.w3.size = s / 4; o.append("мир мелко %.0f" % await ms()); g.w3.size = s; print("КАДР ", o)
		get_tree().quit(); return
	var t := Time.get_ticks_usec(); for i: String in ["zoya", "major", "gleb", "selma"]: Fig.made(i, "body"); Fig.made(i, "head")
	print("сборка одного человека %.1f мс" % ((Time.get_ticks_usec() - t) / 4000.0))
	for r: String in ["perron0", "perron1", "w7", "w6", "w5", "w8", "loco"]:
		var st := {"room": r, "actors": []}; g.set_process(false); t = Time.get_ticks_usec(); g.w3.sync(st, 0.016); var a := Time.get_ticks_usec() - t
		t = Time.get_ticks_usec(); for i in 60: g.w3.sync(st, 0.016)
		print("%s: вход %.1f мс, кадр мира %.2f мс" % [r, a / 1000.0, (Time.get_ticks_usec() - t) / 60000.0])
	get_tree().quit()
