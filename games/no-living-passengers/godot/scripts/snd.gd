extends Node
## Звук: музыка с плавной сменой, эффекты, речь (записи или выдуманный язык) — один ход времени ведёт голос, текст и рот.
const VOW := {"а": "a", "я": "a", "о": "o", "ё": "o", "у": "u", "ю": "u", "э": "e", "е": "e", "ы": "y", "и": "i", "й": "i", "і": "i", "ї": "i", "є": "e", "a": "a", "o": "o", "u": "u", "e": "e", "i": "i", "y": "i"}
const VIS := {"а": "a", "я": "a", "о": "o", "ё": "o", "у": "u", "ю": "u", "э": "e", "е": "e", "ы": "i", "и": "i", "й": "i", "і": "i", "ї": "i", "є": "e", "ґ": "k", "м": "m0", "п": "m0", "б": "m0", "ф": "f", "в": "f", "с": "s", "з": "s", "ц": "s", "ч": "s", "ш": "s", "щ": "s", "ж": "s", "л": "l", "н": "l", "т": "l", "д": "l", "р": "l", "к": "k", "г": "k", "х": "k", "a": "a", "o": "o", "u": "u", "e": "e", "i": "i", "y": "i", "m": "m0", "p": "m0", "b": "m0", "f": "f", "v": "f", "w": "u", "s": "s", "z": "s", "c": "s", "j": "s", "l": "l", "n": "l", "t": "l", "d": "l", "r": "l", "k": "k", "g": "k", "q": "k", "x": "k", "h": "k"}
const VARY := {"step": 4, "snow": 4, "paper": 4, "boot": 2, "knock": 2, "breath": 2}
var pool: Array[AudioStreamPlayer] = []
var mus: Array[AudioStreamPlayer] = []
var vo: Array[AudioStreamPlayer] = []
var cur := ""
var mi := 0
var bank: PackedByteArray; var ix := {}; var last := {} # выдуманная речь: voices/babble.bin и .json (voice/babble.py, dev/babble.gd)
var cache := {}
var duck_k := 1.0; var talk_k := 1.0; var live := false
var tw: Tween; var hold := false; var gen := 0
var probe: Array[AudioStreamPlayer] = [] # проба голоса в настройках: реплику, что стоит на паузе, не трогает

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for b in ["Music", "Fx", "Voice"]:
		AudioServer.add_bus(); AudioServer.set_bus_name(AudioServer.bus_count - 1, b)
	AudioServer.add_bus_effect(0, AudioEffectHardLimiter.new())
	for i in 14: pool.append(_pl("Fx"))
	for i in 2: mus.append(_pl("Music")); vo.append(_pl("Voice")); probe.append(_pl("Voice"))
	bank = FileAccess.get_file_as_bytes("res://voices/babble.bin"); var bj: Variant = D.rj("res://voices/babble.json"); ix = bj if bj is Dictionary else {}
	apply()
	if OS.has_feature("web"): # вкладку спрятали — тишина, вернулись — звук
		vis = JavaScriptBridge.create_callback(func(_a): AudioServer.set_bus_mute(0, bool(JavaScriptBridge.eval("document.hidden", true)))); JavaScriptBridge.get_interface("document").addEventListener("visibilitychange", vis)

var vis: JavaScriptObject
func _pl(bus: String) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new(); p.bus = bus; add_child(p); return p

func apply() -> void:
	var v := func(n: int) -> float: return linear_to_db(pow(n / 5.0, 1.6) + 0.0001)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Fx"), v.call(D.cfg.snd) + 1.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Voice"), v.call(D.cfg.voi) - 1.0)
	AudioServer.set_bus_volume_db(AudioServer.get_bus_index("Music"), v.call(D.cfg.mus) + linear_to_db(duck_k * talk_k) - 3.0)

func fx(n: String, delay := 0.0, vol := 0.0, pitch := 1.0) -> void:
	if delay > 0.0: # на паузе ждёт, а после выхода в меню не догоняет
		var g0 := gen; await get_tree().create_timer(delay, false).timeout; if g0 != gen: return
	var k := n
	if VARY.has(n):
		var r := randi() % int(VARY[n]) + 1
		if r > 1: k = n + str(r)
	if not cache.has(k): cache[k] = load("res://snd/%s.wav" % k)
	if cache[k] == null: return
	for p in pool:
		if not p.playing: p.stream = cache[k]; p.volume_db = vol; p.pitch_scale = pitch; p.play(); return

## фон места: вагон на ходу, ветер на перроне. Играет сам по кругу, при смене места перетекает
const BED := {"train": -9.0, "yard": -8.0, "fire": -14.0}
var beds := {}
func bed(n: String, dt: float, k := 1.0, fire := 0.0) -> void: # fire — огонь рядом, поверх фона места
	if fire > 0.0 and not beds.has("fire"): bed("fire", 0.0)
	if n != "" and not beds.has(n): var q := _pl("Fx"); q.stream = load("res://snd/%s.ogg" % n); if q.stream: q.stream.loop = true; q.volume_db = -60.0; q.play(randf_range(0.0, 8.0)); beds[n] = [q, 0.0]
	for m: String in beds:
		var b: Array = beds[m]; b[1] = move_toward(b[1], maxf(fire if m == "fire" else 0.0, k if m == n else 0.0), dt * (0.9 if m == n else 1.4)); var q: AudioStreamPlayer = b[0]; q.volume_db = float(BED[m]) + linear_to_db(b[1] + 0.0001); var off: bool = b[1] <= 0.0 and m != n and (m != "fire" or fire <= 0.0)
		if q.stream_paused != off: q.stream_paused = off

func note(n: int, delay := 0.0) -> void: fx("note", delay, 2.0, pow(2.0, (n - 69) / 12.0))

var mt: Array[Tween] = [null, null] # у каждого плеера своё затухание: старое не должно выключить новую тему
var at := {} # где остановилась каждая тема: ночь после охоты продолжается, а не начинается заново
func music(n: String) -> void:
	if cur == n: return
	if D.args.has("log"): print("музыка: ", cur, " → ", n)
	var a := mus[mi]; var ai := mi; mi = 1 - mi; var b := mus[mi]; var quick := n in ["hunt", ""]
	if a.playing: at[cur] = a.get_playback_position(); if mt[ai]: mt[ai].kill()
	if a.playing: var t := create_tween(); mt[ai] = t; t.tween_property(a, "volume_db", -50.0, 0.5 if quick else 1.6); t.tween_callback(a.stop)
	cur = n
	if n == "": return
	var s: AudioStreamOggVorbis = load("res://snd/%s.ogg" % n); if s == null: return
	s.loop = true
	if mt[mi]: mt[mi].kill()
	b.stream = s; b.volume_db = -40.0; b.play(at.get(n, 0.0) if n in ["night", "dread", "siege"] else 0.0); mt[mi] = create_tween(); mt[mi].tween_property(b, "volume_db", 2.0, 0.3 if quick else 0.8 if n in ["siege", "kill"] else 2.0)

## пока звучит записанный голос, музыка чуть тише
func _process(dt: float) -> void:
	for p in vo: if p.stream_paused != (hold or get_tree().paused): p.stream_paused = not p.stream_paused # пауза — молчат и голоса
	var to := 0.55 if live and vo[0].playing else 1.0
	if absf(talk_k - to) > 0.005: talk_k = move_toward(talk_k, to, dt * 2.0); apply()

func duck(k: float) -> void:
	if tw: tw.kill()
	tw = create_tween(); tw.tween_method(func(x): duck_k = x; apply(), duck_k, k, 0.4)

## Возвращает {ev: [[время, буква, рот]…], dur}. Рот и текст идут по тому же времени, что и голос.
func speak(text: String, v: Dictionary) -> Dictionary:
	var ev := []; var t := 0.0; var L := text.to_lower(); var n := L.length(); var P: Array[AudioStreamPlayer] = probe if v.get("probe", false) else vo
	for i in n:
		var c := L[i]; var vs: String = VIS.get(c, ""); var s := 0.015; var nx := L[i + 1] if i + 1 < n else " "; var pv := L[i - 1] if i else " "
		if c == "e" and i > 1 and not (nx >= "a" and nx <= "z") and pv >= "a" and not VOW.has(pv) and L[i - 2] >= "a" or c == pv and c >= "a" and c <= "z": ev.append([t, i, vs]); continue # немая e и двойные буквы
		if VOW.has(c): s = 0.092
		elif c in "мнлрвбдйmnlrvbdw": s = 0.055
		elif c in "0123456789": s = 0.092; vs = "a" if i % 2 else "i"
		elif c in ".!?…": s = 0.24 if i + 1 < n and nx in " \n" else 0.06; vs = "m0"
		elif c in ",:;—": s = 0.12; vs = "m0"
		elif c == " ": s = 0.022
		elif vs != "" or c >= "a" and c <= "z": s = 0.046
		ev.append([t, i, vs]); t += s
	if v.get("mute", false): t /= float(v.get("pitch", 1.0)); for e in ev: e[0] /= float(v.get("pitch", 1.0))
	if v.get("mute", false) or n == 0: return {"ev": ev, "dur": t}
	var r := recorded(text, v)
	if r.is_empty(): r = babble(L, v, ev, t)
	else: var m: float = r.dur / maxf(t, 0.01); for e in ev: e[0] *= m
	if r.is_empty(): return {"ev": ev, "dur": t}
	var pp: float = r.pp; for e in ev: var x := int(e[0] * 25.0); e[0] /= pp; if x < r.env.length() and r.env[x] == "0": e[2] = "m0" # рот идёт по живой записи: где тишина, закрыт
	live = true; P[0].stream = r.w; P[0].pitch_scale = pp; P[0].volume_db = 2.0; P[0].play()
	if v.get("odd", false): P[1].stream = r.w; P[1].pitch_scale = pp * 0.985; P[1].volume_db = -9.0; P[1].play() # у попутчика голос чуть двоится
	return {"ev": ev, "dur": r.dur / pp}

## Речь на выдуманном языке: живые голоса говорят слогами. Каждому куску текста (до знака препинания) — фраза того же вида и похожей длины; буквы куска идут вместе с ней.
## Виды: a b c — короткая, средняя, длинная, q вопрос, w восклицание, z «не живой». Куски сжаты QOA, кадры по 5120 отсчётов не зависят друг от друга, поэтому их можно просто сложить подряд
func babble(L: String, v: Dictionary, ev: Array, all: float) -> Dictionary:
	var id: String = v.get("id", ""); var g: String = v.get("g", "m"); if not ix.has(id): id = g + "4" if v.get("old", false) else "%s%d" % [g, absi(id.hash()) % 3 + 1]
	if not ix.has(id) or bank.is_empty(): return {}
	var cut := [0]; var n := L.length(); var c0 := 0
	for i in n: # режем по знакам, длинное без знаков — по пробелу
		if L[i] in ".!?…,:;—" and i - c0 > 4 and n - i > 4 and L[i + 1] == " " or L[i] == " " and i - c0 > 42 and n - i > 12: cut.append(i + 1); c0 = i + 1
	cut.append(n); var data := PackedByteArray(); var env := ""; var tot := 0; var tm := []
	for j in cut.size() - 1:
		var part := L.substr(cut[j], cut[j + 1] - cut[j]).strip_edges(); var k := "z" if v.get("odd", false) else "q" if part.ends_with("?") else "w" if part.ends_with("!") else ""; var want := part.length() / 13.0; var C := []
		for q: String in ([k] if k != "" else ["a", "b", "c"]): C.append_array(ix[id].get(q, []))
		if C.is_empty(): return {}
		C.sort_custom(func(a, b): return absf(a[2] - want) + (9.0 if a[0] in last.get(id, []) else 0.0) < absf(b[2] - want) + (9.0 if b[0] in last.get(id, []) else 0.0))
		var c: Array = C[randi() % mini(2, C.size())]; var H: Array = last.get(id, []); H.append(c[0]); if H.size() > (2 if k != "" else 6): H.pop_front()
		last[id] = H; tm.append([tot / 24000.0, c[2]]); data.append_array(bank.slice(int(c[0]), int(c[0]) + int(c[1]))); var x := int(tot * 25.0 / 24000.0); env = env.left(x).rpad(x, "0") + str(c[3]); tot += int(c[1]) / 2072 * 5120
	var w := AudioStreamWAV.new(); w.format = AudioStreamWAV.FORMAT_QOA; w.mix_rate = 24000; var hd := PackedByteArray([0x71, 0x6f, 0x61, 0x66, tot >> 24 & 255, tot >> 16 & 255, tot >> 8 & 255, tot & 255]); hd.append_array(data); w.data = hd
	var T := ev.map(func(e): return e[0]); T.append(all)
	for e in ev:
		var j := 0; while e[1] >= cut[j + 1]: j += 1
		var a: float = T[cut[j]]; var b: float = T[cut[j + 1]]; e[0] = tm[j][0] + (e[0] - a) / maxf(b - a, 0.01) * tm[j][1]
	return {"w": w, "dur": tot / 24000.0, "env": env, "pp": 0.95 + fposmod(float(v.get("pitch", 1.0)) * 7.3, 1.0) * 0.1}

## записанные голоса: voices/<язык>.json {ключ: [длина, громкость по 25 знаков в секунду]}, файлы voices/<язык>/<ключ>.ogg. Нет записи — говорит на выдуманном языке, babble()
var rec := {}; var rec_l := ""
static func vkey(id: String, text: String) -> String: return (id + "|" + text).md5_text().left(12)
func recorded(text: String, v: Dictionary) -> Dictionary:
	if rec_l != D.lang: rec_l = D.lang; var p := "res://voices/%s.json" % D.lang; var j: Variant = D.rj(p) if FileAccess.file_exists(p) else {}; rec = j if j is Dictionary else {}
	var k := vkey(v.get("id", ""), text); if not rec.has(k):
		if D.args.has("tool") and D.lang == "ru": # проверочный прогон: что прозвучало бы слогами
			if crowd.is_empty(): _crowd_list()
			if not crowd.k.has(k): print("НЕМО ", k, " ", v.get("id", "?"), "|", text)
		return _crowd(k, v)
	var w: AudioStream = load("res://voices/%s/%s.ogg" % [D.lang, k]); if w == null: return {}
	return {"w": w, "dur": float(rec[k][0]), "env": str(rec[k][1]), "pp": 1.0}

## случайные пассажиры: восемь голосов, каждый одним файлом voices/crowd/<голос>.bin (voice/crowd.py). У каждого человека своя высота, чтобы люди с одним голосом различались
var crowd := {}; var blob := {}; var web: HTTPRequest; var web_v := ""; var web_try := 0; var web_save := -1; var web_part := {}; var web_want := ""; var web_all := false; const CHUNK := 2 << 20 # экономия трафика на телефоне: голоса не качаем
func _crowd(k: String, v: Dictionary) -> Dictionary:
	if D.lang != "ru": return {}
	if crowd.is_empty(): _crowd_list()
	if not crowd.k.has(k): return {}
	var c: Array = crowd.k[k]; var b := PackedByteArray()
	if OS.has_feature("web"):
		if not blob.has(c[2]): fetch(c[2]); return {}
		b = (blob[c[2]] as PackedByteArray).slice(int(c[3]), int(c[3]) + int(c[4]))
	else:
		var f := FileAccess.open("res://voices/crowd/%s.bin" % c[2], FileAccess.READ); if f == null: return {}
		f.seek(int(c[3])); b = f.get_buffer(int(c[4]))
	var w := AudioStreamOggVorbis.load_from_buffer(b); if w == null: return {}
	if OS.has_feature("web"): JavaScriptBridge.eval("window.NLPS=(window.NLPS||0)+1", true)
	return {"w": w, "dur": float(c[0]), "env": str(c[1]), "pp": 1.0 if str(c[2]).length() != 2 else clampf(0.955 + fposmod(float(v.get("pitch", 1.0)) * 7.3, 1.0) * 0.09, 0.95, 1.05)}
func _crowd_list() -> void: var p := "res://voices/ru_crowd.json"; var j: Variant = D.rj(p) if FileAccess.file_exists(p) else null; crowd = j if j is Dictionary else {"v": {}, "k": {}}
## в браузере голоса догружаются по одному, пока человек уже играет: кусками по 2 МБ, после обрыва — с того же места. Первым — тот, кто сейчас говорит. Пока голоса нет, пассажир говорит на выдуманном языке
func fetch(first := "") -> void:
	if first != "": web_want = first
	if not OS.has_feature("web") or D.lang != "ru" or web_v != "" or D.cfg.voi == 0: return
	if web_save < 0: web_save = int(JavaScriptBridge.eval("navigator.connection&&navigator.connection.saveData?1:0", true))
	if web_save: return
	if crowd.is_empty(): _crowd_list()
	var n := web_want if crowd.v.has(web_want) and not blob.has(web_want) else ""
	if n == "": for v in crowd.v: if not blob.has(v) and (n == "" or web_part.has(v) and not web_part.has(n)): n = v # начатый голос сначала докачиваем
	if n == "": return
	if web == null: web = HTTPRequest.new(); web.process_mode = Node.PROCESS_MODE_ALWAYS; web.download_chunk_size = 1 << 20; web.accept_gzip = false; add_child(web); web.request_completed.connect(_got)
	web_v = n; var o: int = web_part[n].size() if web_part.has(n) else 0
	var whole := web_all or web_try % 3 == 2; web.timeout = 300.0 if whole else 120.0 # браузер, который просит кусок сжатым, получает мусор: каждая третья попытка — файл целиком, помогло — дальше так же
	if web.request(str(JavaScriptBridge.eval("new URL('%s', location.href).href" % crowd.v[n][0], true)), PackedStringArray() if whole else PackedStringArray(["Range: bytes=%d-%d" % [o, mini(o + CHUNK, int(crowd.v[n][1])) - 1]])) != OK: _got(1, 0, PackedStringArray(), PackedByteArray())
func _got(res: int, code: int, _h: PackedStringArray, b: PackedByteArray) -> void:
	var n := web_v; var all := int(crowd.v[n][1]); var had: PackedByteArray = web_part.get(n, PackedByteArray()); var good := res == HTTPRequest.RESULT_SUCCESS
	if good and code == 200 and b.size() == all: had = b; web_all = true # сервер без кусков отдал файл целиком
	elif good and code == 206 and b.size() == mini(CHUNK, all - had.size()): had.append_array(b)
	else: good = false; web_all = false
	if good:
		web_try = 0
		if had.size() == all: blob[n] = had; web_part.erase(n); JavaScriptBridge.eval("window.NLPV=%d" % blob.size(), true)
		else: web_part[n] = had
	else: web_try += 1; await get_tree().create_timer(minf(60.0, 3.0 * web_try), true, false, true).timeout
	web_v = ""; fetch()

func shut() -> void:
	for p in vo: p.stop()
