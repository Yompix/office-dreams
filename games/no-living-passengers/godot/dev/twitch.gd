extends Node
## --tool=twitch: каждый герой произносит две фразы, а мы считаем, сколько раз сменилась кисть и как резко дёрнулась рука (без окна)
func run(tool: Node) -> void:
	var g: Node = tool.game; await tool.fr(5); g.set_process(false); var bad := 0
	for id: String in D.PARTS.pose:
		if not ResourceLoader.exists("res://people/%s_b.png" % id): continue
		var f := Fig.new(); add_child(f); f.setup(id, 1.0); var a := {"key": "q", "look": id, "sd": 3, "x": 2.0, "z": 1.0, "pose": "stand", "p": {"vis": "m0"}}; var t := 0.0; var sw := 0; var last := -1; var pk := 0.0; var p0 := Vector3.ZERO; var v0 := Vector3.ZERO; var q0 := Vector3.ZERO; var tu := 0.0; var tx: Array = D.S.cast.gleb.intro
		var ev: Array = Snd.speak(tx[0] + " " + tx[1], {"g": "m", "id": "gleb"}).ev; Snd.shut(); var k := 0
		for i in 900:
			t += 1.0 / 60.0; while k < ev.size() and ev[k][0] <= t: a.p.vis = ev[k][2] if ev[k][2] != "" else "m0"; k += 1
			f.sync(a, Vector3(2, 1.6, -1), t, 0.1, 0.0, 1.0, 0.0); var h := -1
			for b: int in [12, 14, 16, 18, 19, 20, 21, 23, 25]: if absf(f.B[b * 3].x) + absf(f.B[b * 3 + 1].y) + absf(f.B[b * 3].y) > 0.0: h = b
			if h != last and last >= 0: sw += 1
			last = h; var p := Vector3(f.B[3 * 3].w, f.B[3 * 3 + 1].w, f.B[3 * 3 + 2].w); var v := p - p0
			if i > 20: pk = maxf(pk, (v - v0).length() * 1000.0)
			p0 = p; v0 = v; var qv := Vector3(f.B[37].x, f.B[37].y, f.B[37].z).normalized()
			if i > 20 and qv != Vector3.ZERO and q0 != Vector3.ZERO: tu = maxf(tu, rad_to_deg(q0.angle_to(qv)))
			q0 = qv
		if sw > 8 or pk > 9.0 or tu > 10.0: bad += 1
		if id in ["gleb", "zoya", "major", "nina"] or sw > 8 or pk > 9.0 or tu > 10.0: print("%s: кисть сменилась %d раз, рывок %.1f мм, поворот %.1f° за кадр" % [id, sw, pk, tu])
		f.queue_free()
	print("ДЁРГАЮТСЯ: %d" % bad); get_tree().quit()
