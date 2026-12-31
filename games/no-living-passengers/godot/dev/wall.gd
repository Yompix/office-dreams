extends Node
## --tool=wall --out=папка [--n=12]: рябят ли стены. Камера ползёт по вагонам по полтора миллиметра, картинка почти стоит. Точка, которая при этом сменила краску «туда и обратно», — рябь. Карта ряби — в папке (белое пятно сплошняком — две плоскости дерутся за одно место)
func run(T: Node) -> void:
	var g: Node = T.game; await T.fr(3); g.G = g.FRESH.duplicate(true); g.run += 1; g.menu.close(); g.ui.bar.visible = false; var n := int(D.args.get("n", 12)); g.pf.off = true; var sum := 0.0; var tot := 0.0; var L := [["коридор", "w7", 12.0, 0.75, -1.57], ["стена", "w7", 9.0, 0.6, -0.55], ["купе", "w7", 6.0, 1.9, 0.2], ["печка", "w7", 3.6, 0.9, -0.9], ["багаж", "w8", 4.0, 1.0, 1.3], ["ресторан", "w5", 5.0, 1.0, 1.4], ["шестой", "w6", 8.0, 0.75, -1.4], ["паровоз", "loco", 1.6, 1.4, 1.2]]
	for q: Array in L:
		var i := [0]; g.set_shot({"room": q[1], "wide": true, "actors": [], "st": {"power": 1.0, "doors": {0: 1.0, 1: 0.0, 2: 0.0, 3: 0.0}, "speed": 0.0}, "cam": func(_t: float) -> Dictionary: return {"x": q[2] + i[0] * 0.0015, "y": 1.6 + i[0] * 0.0004, "z": q[3], "yaw": q[4], "pitch": 0.0, "fov": 1.12}}); await T.fr(8)
		var F: Array[PackedByteArray] = []; var w := 0; var h := 0; var last: Image
		for k in n: i[0] = k; await T.fr(1); await RenderingServer.frame_post_draw; last = g.inked.get_texture().get_image(); last.convert(Image.FORMAT_RGB8); w = last.get_width(); h = last.get_height(); F.append(last.get_data())
		var m := Image.create(w, h, false, Image.FORMAT_L8); var bad := 0; var ch := 0
		for y in h: for x in w:
			var p := (y * w + x) * 3; var c := 0; var last_ch := -9
			for k in range(1, n): if F[k][p] != F[k - 1][p] or F[k][p + 1] != F[k - 1][p + 1]: c += 1
			if c > 1: bad += 1; m.set_pixel(x, y, Color.WHITE * minf(1.0, c / 5.0))
			ch += c
		print("%s: рябит %.1f%% точек, смен краски на точку %.3f" % [q[0], 100.0 * bad / (w * h), 1.0 * ch / (w * h)]); sum += 100.0 * bad / (w * h); tot += 1; last.save_png("%s/%s.png" % [T.out, q[1] + "_" + str(int(tot))]); m.save_png("%s/%s_map.png" % [T.out, q[1] + "_" + str(int(tot))])
	print("в среднем %.2f%%" % (sum / tot)); get_tree().quit()
