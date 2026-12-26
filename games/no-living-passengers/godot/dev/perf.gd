extends Node
## Вес сцен: сколько треугольников и вызовов в кадре на каждом перроне и в вагоне. --tool=perf
func run(tool: Node) -> void:
	var g: Node = tool.game
	for r: String in ["perron0", "perron1", "perron2", "perron3", "perron4", "w7", "w6", "w5", "loco"]:
		if not D.W.rooms.has(r): continue
		var L := []; var ids := ["zoya", "major", "gleb", "selma", "m03", "f02", "miner", "nina"]
		for i in (8 if r.begins_with("perron") else 2): L.append({"key": "q%d" % i, "look": ids[i], "sd": i, "x": 3.5 + i * 1.2, "z": 1.2 + (i % 3) * 0.7, "pose": "stand", "still": false, "size": 1.0, "p": {}})
		g.set_shot({"room": r, "actors": L, "cam": func(_t: float) -> Dictionary: return {"x": 1.8, "y": 1.6, "z": 1.0, "yaw": 1.4, "pitch": 0.0, "fov": 1.1}})
		for i in 12: await RenderingServer.frame_post_draw
		var t := Time.get_ticks_usec(); for i in 20: await RenderingServer.frame_post_draw
		print("ВЕС %s треугольников %d вызовов %d кадр %.1f мс" % [r, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), (Time.get_ticks_usec() - t) / 20000.0])
	g.get_tree().quit()
