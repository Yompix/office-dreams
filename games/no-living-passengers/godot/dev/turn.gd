extends Node
## Поворотный стол: фигура под пятью углами (видно, есть ли объём и не разваливается ли она). --tool=turn --ids=zoya,major --out=папка
func run(tool: Node) -> void:
	tool.add_child(self); var vp := SubViewport.new(); vp.size = Vector2i(1500, 700); vp.own_world_3d = true; vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS; add_child(vp)
	var w := Node3D.new(); vp.add_child(w); var c := Camera3D.new(); c.fov = 30; c.position = Vector3(0, 1.0, 4.4); w.add_child(c); var l := OmniLight3D.new(); l.position = Vector3(-1.6, 2.5, 2.4); l.light_energy = 6.0; l.omni_range = 9; l.shadow_enabled = true; w.add_child(l)
	for id: String in D.args.get("ids", "zoya,major,gleb").split(","):
		var fs := []
		for i in 5:
			var f := Fig.new(); w.add_child(f); f.setup(id, 1.0); var x := (i - 2) * 0.92; var sit := i == 4
			f.sync({"x": x, "z": 0.0, "pose": "sit" if sit else "stand", "still": true, "sd": 1, "act": ["give", "reach", D.args.get("act", ""), "", ""][i], "moving": i == 3, "dist": 0.1, "p": {"vis": "a" if i == 1 else ""}}, Vector3(x, 1.5, 4.0), 0.0, 0.25, 0.0, 1.6, 0.0)
			f.rotation.y = [-0.6, -0.3, 0.0, 0.5, 0.4][i]; f.neck.rotation.y = 0.0; fs.append(f)
		for i in 6: await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s/turn_%s.png" % [D.args.get("out", "/tmp"), id])
		for f in fs: f.queue_free()
	get_tree().quit()
