extends Node
## --tool=babble --src=ПАПКА (из voice/babble.py): собирает voices/babble.bin и babble.json. Каждая фраза: [откуда, сколько байт, секунд, рот 25 раз в секунду]
func run(_tool: Node) -> void:
	var src: String = D.args.src; var bin := PackedByteArray(); var ix := {}
	for v in DirAccess.get_directories_at(src):
		ix[v] = {}; var F := Array(DirAccess.get_files_at(src + "/" + v)).filter(func(f): return f.ends_with(".wav") and not f.begins_with("_")); F.sort()
		for f: String in F:
			var p := AudioStreamWAV.load_from_file(src + "/" + v + "/" + f, {"compress/mode": 0, "force/mono": true}); var d := p.data; var n := d.size() / 2; var e := ""; var M := 1.0; var E := []
			for i in range(0, n, 960): # средняя громкость за 1/25 секунды
				var s := 0.0; for x in range(i, mini(n, i + 960), 4): var z := d.decode_s16(x * 2) / 32768.0; s += z * z
				E.append(sqrt(s / 240.0))
			M = maxf(0.001, E.max()); for x: float in E: e += "0" if x < M * 0.07 else str(mini(9, 1 + int(x / M * 8.9)))
			var q := AudioStreamWAV.load_from_file(src + "/" + v + "/" + f, {"compress/mode": 2, "force/mono": true}); var b := q.data; if b.slice(0, 4).get_string_from_ascii() != "qoaf" or q.mix_rate != 24000 or (b.size() - 8) % 2072 != 0: print("НЕ ТО: ", f, " ", b.size(), " ", q.mix_rate, " ", b.slice(0, 4)); continue
			b = b.slice(8); var k := f.left(1); if not ix[v].has(k): ix[v][k] = []
			ix[v][k].append([bin.size(), b.size(), snappedf(n / 24000.0, 0.01), e]); bin.append_array(b)
	var o := FileAccess.open("res://voices/babble.bin", FileAccess.WRITE); o.store_buffer(bin); o = FileAccess.open("res://voices/babble.json", FileAccess.WRITE); o.store_string(JSON.stringify(ix)); o.close()
	print("выдуманная речь: голосов ", ix.size(), ", КБ ", bin.size() / 1024); (Engine.get_main_loop() as SceneTree).quit()
