extends Node
## --tool=babt: выдуманная речь по настоящим репликам игры на трёх языках. Длина, рот, время букв; несколько реплик пишет в out/*.wav, чтобы послушать
func run(tool: Node) -> void:
	var W := [["m1", "m", 30], ["f1", "f", 30], ["m2", "m", 45], ["f2", "f", 45], ["m3", "m", 30], ["f3", "f", 30], ["m4", "m", 70], ["f4", "f", 70], ["radio", "m", 30], ["gleb", "m", 30]]; var bad := 0; var n := 0; var cps := []
	for lang in ["ru", "en", "uk"]:
		D.set_lang(lang); var T: Array = ["Билет?", "Вот билет. До Зюдпорта.", "Мне холодно… Пустите погреться!", "Нет."].map(func(t): return D.t(t)); var st: Variant = D.rj("res://data/story%s.json" % ("" if lang == "ru" else "_" + lang)); grab(st, T)
		for i in T.size():
			var w: Array = W[i % W.size()]; var v := {"g": w[1], "pitch": 0.9 + (i % 9) * 0.03, "id": w[0], "old": w[2] > 60, "odd": i % 7 == 3, "probe": true}; var t: String = T[i]; var ev := Snd.VIS; var L := t.to_lower(); var E := []; for q in L.length(): E.append([q * 0.07, q, "a"])
			var r := Snd.babble(L, v, E, L.length() * 0.07); n += 1
			if r.is_empty(): bad += 1; print("пусто ", w[0], " ", t); continue
			var ln: float = (r.w as AudioStream).get_length(); var ok := absf(ln - r.dur) < 0.01; for q in range(1, E.size()): if E[q][0] < E[q - 1][0] - 0.001: ok = false
			if L.length() > 8: cps.append(L.length() / ln)
			if not ok or E[-1][0] > r.dur or absf(r.env.length() / 25.0 - ln) > 0.35: bad += 1; print("плохо ", ln, " ", r.dur, " ", r.env.length() / 25.0, " ", E[-1][0], " ", t)
			if i < 10: # так, как её раскодирует сам движок
				var pb: AudioStreamPlayback = (r.w as AudioStream).instantiate_playback(); pb.start(); var fr := pb.mix_audio(1.0, int(ln * AudioServer.get_mix_rate())); var o := AudioStreamWAV.new(); o.format = AudioStreamWAV.FORMAT_16_BITS; o.mix_rate = int(AudioServer.get_mix_rate()); var d := PackedByteArray(); d.resize(fr.size() * 2)
				for q in fr.size(): d.encode_s16(q * 2, int(clampf(fr[q].x, -1, 1) * 32767.0))
				o.data = d; o.save_to_wav("%s/%s_%d_%s.wav" % [tool.out, lang, i, w[0]])
	cps.sort(); print("выдуманная речь: реплик ", n, ", плохих ", bad, ", знаков в секунду: медиана ", snappedf(cps[cps.size() / 2], 0.1), ", от ", snappedf(cps[int(cps.size() * 0.05)], 0.1), " до ", snappedf(cps[int(cps.size() * 0.95)], 0.1)); get_tree().quit()
func grab(x: Variant, T: Array) -> void:
	if x is String:
		if x.length() > 3 and " " in x: T.append(x)
	elif x is Array: for y in x: grab(y, T)
	elif x is Dictionary: for k in x: grab(x[k], T)
