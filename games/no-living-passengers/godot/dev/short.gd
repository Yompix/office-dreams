extends "res://dev/trailer.gd"
## Шортс «Кого не пустишь?»: --tool=short --seg=имя --lang=ru --vox=ПАПКА_ЗАПИСЕЙ (ru.json и ru/*.ogg от voice/vox.py). Сцены те же по устройству, что в трейлере; собирает art/short.py
const G1 := "Один из этих троих замёрз неделю назад. И сам не знает."
const G2 := "Пустишь такого в вагон, и до утра доедут не все."
const G3 := "Ну? Кого не пустишь?"
const G4 := "Дай каждому стекло. Живой дыхнёт, и оно запотеет."
const G5 := "А у неё чистое."
const G6 := "Поздно. Она уже в вагоне."
const G7 := "В следующий раз смотри лучше."
const M := "Пустите! Я живой! Живой, слышите?"
const B := "Пустите бабушку погреться. Двое суток тут стою."
const F := "Добрый вечер. Вот билет. А мне не холодно, я подожду."
const F2 := "Я же говорила. Мне не холодно."
const RED := ["живой", "замёрз", "запотеет", "чистое", "холодно", "вагоне", "Поздно", "троих"]
var R := "perron1"; var vx := {}
func run(tool: Node) -> void:
	LEN = {"cry": 4.0, "three": 8.7, "two": 4.3, "her": 6.6, "pick": 5.0, "steam": 10.6, "train": 9.4, "end": 5.2, "look": 3.0}
	var d: String = D.args.get("vox", ""); var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(d + "/ru.json")) if d != "" else null
	if j is Dictionary:
		Snd.recorded("", {}); for k: String in j: var a := AudioStreamOggVorbis.load_from_file("%s/ru/%s.ogg" % [d, k]); a.take_over_path("res://voices/ru/%s.ogg" % k); vx[k] = a; Snd.rec[k] = j[k]
	tool.game.ui.say_p.modulate.a = 0.0; super.run(tool)
## реплика: голос из записи, подпись по словам в такт
func talk(id: String, t: String, a := {}) -> float:
	var v := {"g": "m" if id in ["gleb", "m1"] else "f", "id": id, "pitch": 1.0}; var ev: Dictionary
	if a.is_empty(): ev = Snd.speak(t, v)
	else: a.p.name = ""; g.say(a.p, t, false, v); ev = {"ev": g.line.ev, "dur": g.line.dur}
	words(t, ev); return ev.dur
func when(ev: Array, i: int) -> float:
	for e in ev: if e[1] >= i: return e[0]
	return 0.0
func words(t: String, sp: Dictionary) -> void:
	var W := t.split(" "); var P := []; var cur := ""; var at := 0; var i := 0
	for n in W.size(): # кусками до ~16 букв, точка всегда кончает кусок, одно слово в хвосте не бросаем
		var q := W[n]; var tail: bool = n + 1 < W.size() and W[n + 1][-1] in ".!?" and cur.length() + q.length() + W[n + 1].length() < 19
		if cur == "": at = i
		cur += ("" if cur == "" else " ") + q; i += q.length() + 1
		if cur.length() > 11 and not tail or q[-1] in ".!?": P.append([at, cur]); cur = ""
	if cur != "": P.append([at, cur])
	var T := []; for q in P: T.append(when(sp.ev, q[0]))
	var l := RichTextLabel.new(); l.bbcode_enabled = true; l.fit_content = true; l.autowrap_mode = TextServer.AUTOWRAP_OFF; l.scroll_active = false; l.add_theme_font_override("normal_font", g.ui.head); l.add_theme_color_override("default_color", UI.CREAM); l.add_theme_color_override("font_outline_color", Color("#07080a")); l.add_theme_constant_override("outline_size", 18); top.add_child(l)
	var t0 := 0.0; for n in P.size():
		var s: String = P[n][1]; var o := PackedStringArray()
		for q in s.split(" "): o.append("[color=#e8402c]%s[/color]" % q if q.rstrip(".,!?") in RED else q)
		l.modulate.a = 0.0; l.text = " ".join(o); l.add_theme_font_size_override("normal_font_size", 82); l.reset_size(); await get_tree().process_frame; l.reset_size(); var m: float = g.ui.size.x * 0.9
		if l.size.x > m: l.add_theme_font_size_override("normal_font_size", int(82 * m / l.size.x)); await get_tree().process_frame; l.reset_size()
		l.position = Vector2((g.ui.size.x - l.size.x) / 2, g.ui.size.y * 0.71 - l.size.y / 2); l.pivot_offset = l.size / 2; l.modulate.a = 1.0; l.scale = Vector2.ONE * 1.12; l.create_tween().tween_property(l, "scale", Vector2.ONE, 0.09)
		var z: float = T[n + 1] if n + 1 < P.size() else sp.dur + 0.3; await w(maxf(0.05, z - t0 - 0.034)); t0 = z
	l.queue_free()
func num(n: int, x := 0.5, y := 0.2, dur := 9.0, fs := 110) -> Label:
	var l: Label = g.ui._lab(fs, UI.INK, true); l.text = str(n); l.add_theme_stylebox_override("normal", UI.sb(UI.CREAM, UI.RED, 8, 22)); top.add_child(l); l.reset_size(); l.pivot_offset = l.size / 2; l.position = Vector2(g.ui.size.x * x, g.ui.size.y * y) - l.size / 2; l.rotation = [-0.06, 0.04, -0.03][n - 1]; l.scale = Vector2.ONE * 2.0; l.create_tween().tween_property(l, "scale", Vector2.ONE, 0.09); Snd.fx("stamp", 0, 2)
	var tw := l.create_tween(); tw.tween_interval(dur); tw.tween_callback(l.queue_free); return l
func one(x: float, z: float, o := {}) -> Dictionary: return man("m13", x, z, {"puff": false, "g": "m"}.merged(o, true))
func gran(x: float, z: float, o := {}) -> Dictionary: return man("f17", x, z, {"puff": false}.merged(o, true))
func lady(x: float, z: float, o := {}) -> Dictionary: return man("f09", x, z, {"still": true, "odd": 0.0}.merged(o, true))
func near(a: Dictionary, k0 := 0.0, more := []) -> Dictionary: a.x = 4.1; a.z = 2.3; return shot(R, [a] + more, func(t): var k := minf(1.0, t / 5.0) * 0.12 + k0; return c(3.05 + k, 1.6, 1.75 + k * 0.52, atan2(1.05, 0.55), -0.03, 0.62))
func cry() -> void: near(one(0, 0), 0.16); Snd.fx("wind", 0, -2); await w(0.45); talk("m1", M, g.shot.actors[0])
func row() -> Array: return [one(4.9, 1.62), gran(5.0, 2.4), lady(4.9, 3.18)]
func three() -> void:
	shot(R, row(), func(t): var k := smoothstep(0.0, 9.0, t); return c(2.3 + k * 0.55, 1.52, 2.4, PI / 2, 0.0, 0.95)); Snd.fx("wind", 0, -2); await w(0.5); var q := talk("gleb", G1); var L := [0.2, 0.5, 0.8]
	for i in 3: await w(0.42); num(i + 1, L[i], 0.29, q + 4.4 - i * 0.4, 92)
	await w(maxf(0.1, q - 1.26 + 0.35)); talk("gleb", G2)
func two() -> void: near(gran(0, 0)); num(2, 0.17, 0.2); await w(0.45); talk("f4", B, g.shot.actors[0])
func her() -> void: near(lady(0, 0)); num(3, 0.17, 0.2); await w(0.45); talk("f1", F, g.shot.actors[0])
func pick() -> void:
	shot(R, row(), func(t): return c(2.9 + t * 0.03, 1.52, 2.4, PI / 2, 0.0, 0.95)); for i in 3: num(i + 1, [0.17, 0.5, 0.83][i], 0.285, 9.0, 100)
	await w(0.5); var q := talk("gleb", G3); await w(q + 0.25); cap("Пиши номер в комментариях", 2.4, 0.13, "номер")
	for i in 3:
		var l: Label = g.ui._lab(190, UI.CREAM, true); l.text = str(3 - i); l.add_theme_color_override("font_outline_color", Color("#07080a")); l.add_theme_constant_override("outline_size", 26); top.add_child(l); l.reset_size(); l.position = Vector2((g.ui.size.x - l.size.x) / 2, g.ui.size.y * 0.7 - l.size.y / 2); l.pivot_offset = l.size / 2; l.create_tween().tween_property(l, "scale", Vector2.ONE * 0.75, 0.75); Snd.fx("tick", 0, 5); Snd.fx("heart", 0, 3); await w(0.78); l.queue_free()
func glass(look: String, L: Array) -> void: # крупный план из игры: губы и стекло, кадры по времени [[с, кадр]…]
	var tx: Texture2D = load("res://people/%s_z.png" % look); var t0: float = g.tick_t; Snd.fx("breath", 0.25, 6)
	g.zoom = func():
		var f: int = L[0][1]
		for q in L: if g.tick_t - t0 >= q[0]: f = q[1]
		var u: UI = g.ui; u.show_close(tx, f, 4, 3, Folk.PAL[1]); var ww: float = u.size.x * 0.9
		for c: Control in [u.close, u.close_fr]: c.size = Vector2(ww, ww * 190.0 / 208.0) + (Vector2(12, 12) if c == u.close_fr else Vector2.ZERO); c.position = Vector2((u.size.x - c.size.x) / 2, u.size.y * 0.4 - c.size.y / 2)
func steam() -> void:
	near(one(0, 0)); glass("m13", [[0.0, 5], [0.9, 6], [1.3, 7]]); await w(0.4); var q := talk("gleb", G4); await w(q * 0.5); g.cut = true; near(gran(0, 0)); glass("f17", [[0.0, 5], [0.6, 6], [1.0, 7]]); await w(q * 0.5 + 0.35)
	var a := lady(0, 0); a.x = 4.1; a.z = 2.3; g.cut = true; shot(R, [a], func(t): var k := smoothstep(2.4, 5.0, t); return c(3.05 + k * 0.34, 1.6, 1.75 + k * 0.18, atan2(1.05, 0.55), -0.01, 0.62 - k * 0.06)); glass("f09", [[0.0, 5]]); Snd.fx("heart", 0, 5); await w(1.2); talk("gleb", G5); await w(1.5); g.zoom = Callable(); g.ui.close.visible = false; g.ui.close_fr.visible = false; await w(0.5); a.odd = 1.0; Snd.fx("heart", 0, 6)
func train() -> void:
	var h := lady(11.5, 0.75, {"odd": 1.0, "act": "claw", "lit": 0.0}); var st := shot("w7", [h], func(t): return c(3.0 - maxf(0, t - 7.0) * 0.1, 1.58, 0.75, 1.57 + sin(t * 1.3) * 0.012, 0, 0.98), {"power": 1.0, "beam": 0.0, "hold": ""}); await w(0.4); var q := talk("gleb", G6); await w(q + 0.1)
	for k in [0.3, 1.0, 0.2, 0.8, 0.12]: st.power = k; Snd.fx("flick"); await w(0.09)
	var n := 0.0; var k0 := 0
	while h.x > 6.4: await get_tree().process_frame; var d := 1.0 / 30 * 3.4; h.x -= d; h.dist = h.get("dist", 0.0) + d; h.moving = true; n += d; h.lit = clampf((n - 0.4) * 0.6, 0.0, 1.2); if int(n / 0.85) != k0: k0 = int(n / 0.85); Snd.fx("step", 0, -8 + k0 * 1.5, 0.8)
	h.moving = false; st.power = 0.03; h.lit = 0.0; Snd.fx("flick", 0, 4); h.x = 3.62; h.act = ""; h.p.g = "f"; await w(0.5); q = talk("f1", F2); await w(q + 0.45); st.hold = "lamp"; st.beam = 1.0; h.x = 3.5; h.act = "claw"; h.lit = 1.0; Snd.fx("click", 0, 4); Snd.fx("scare", 0, 2); await w(1.0); st.beam = 0.0; st.power = 0.0; h.lit = 0.0; Snd.fx("flick", 0, 4)
func end() -> void:
	shot("perron4", [man("me", 5.0, 2.2, {"still": true})], func(t): return c(1.4 + t * 0.09, 1.5, 1.7, 1.42, 0.05, 1.0), {"gain": 0.75}); var b := dark(); b.color.a = 0.5; var f := Logo.new(); f.auto = false; top.add_child(f); var s: Vector2 = g.ui.size; var lw := s.x * 0.92; f.put(lw, Vector2((s.x - lw) / 2, s.y * 0.36 - lw * 0.194)); f.k = 0.0; await w(0.4); f.create_tween().tween_property(f, "k", 1.0, 0.8); await w(0.5); talk("gleb", G7); await w(0.7)
	var e: Label = g.ui._lab(44, UI.CREAM, true); e.text = "Играй прямо в браузере\nyompix.github.io/studio/nlp"; e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; top.add_child(e); e.reset_size(); e.position = Vector2((s.x - e.size.x) / 2, f.position.y + f.size.y + 36); e.modulate.a = 0; e.create_tween().tween_property(e, "modulate:a", 1.0, 0.3)
func look() -> void: # проба мест
	for r in 6: shot("perron%d" % r, row(), func(t): return c(2.5, 1.55, 2.4, PI / 2, 0.0, 0.95)); g.cut = true; await w(0.45)
