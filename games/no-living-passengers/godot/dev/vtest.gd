extends Node
## --tool=vtest: у каждой фразы из списка есть запись, она открывается, длина совпадает, рот закрыт в тишине
func run(tool: Node) -> void:
	for l in ["ru"]: # на английском записей нет, говорят слогами
		D.set_lang(l); var j: Variant = D.rj("res://voices/%s.json" % l); var n := 0; var bad := 0; var tot := 0.0
		for k: String in j:
			var w: AudioStream = load("res://voices/%s/%s.ogg" % [l, k]); n += 1
			if w == null or absf(w.get_length() - float(j[k][0])) > 0.15 or not "0" in str(j[k][1]) or float(j[k][0]) < 0.4: bad += 1; print("плохо ", l, " ", k, " ", j[k][0], " ", w.get_length() if w else -1.0)
			else: tot += w.get_length()
		var L: Array = JSON.parse_string(FileAccess.get_file_as_string("%s/lines_%s.json" % [tool.out, l])); var miss := L.filter(func(a): return not a[0] in ["m1", "m2", "m3", "m4", "f1", "f2", "f3", "f4"] and Snd.recorded(a[1], {"id": a[0]}).is_empty())
		print("голоса ", l, ": записей ", n, ", минут ", snappedf(tot / 60.0, 0.1), ", плохих ", bad, ", сюжетных без записи ", miss.size())
	D.set_lang("ru"); Snd._crowd_list(); var bad := 0; var sz := 0
	for k: String in Snd.crowd.k: var r := Snd._crowd(k, {"pitch": 1.0}); sz += int(Snd.crowd.k[k][4]); if r.is_empty() or absf((r.w as AudioStream).get_length() - r.dur) > 0.15: bad += 1; print("плохо ", k)
	print("случайные пассажиры: реплик ", Snd.crowd.k.size(), ", МБ ", sz / 1048576, ", плохих ", bad, ", голоса ", Snd.crowd.v.keys())
	get_tree().quit()
