extends Node
## Трейлер: сцены по отдельности, каждая ровно своей длины. --tool=trailer --seg=имя [--joy=1]; собирает art/trailer.py
var LEN := {"hook": 3.3, "splash": 5.4, "perron": 6.0, "docs": 6.0, "checks": 5.8, "stamps": 2.9, "black": 2.6, "car": 6.0, "hunt": 7.0, "frozen": 3.0, "knock": 3.0, "scare": 1.4, "title": 8.0, "thumb": 1.5, "menu": 13.5, "voices": 27.0}
var g: Node; var land := true; var top := CanvasLayer.new(); var veil := ColorRect.new(); var fr_n := 0; var capw := 1.0; var capx := 0.5 # сколько ширины свободно для подписей и где их середина (слева может стоять чат)
func w(s: float) -> void: await get_tree().create_timer(s).timeout
func man(id: String, x: float, z: float, o := {}) -> Dictionary: return g.man({"look": id, "sd": 3 + id.hash() % 5, "id": id, "g": "f" if id[0] in ["f", "v", "z", "w", "n"] else "m", "name": ""}, x, z, o)
func shot(r: String, L: Array, cam: Callable, st := {}) -> Dictionary: g.set_shot({"room": r, "wide": true, "actors": L, "st": st, "cam": cam}); g.cut = true; return st
func c(x: float, y: float, z: float, ya: float, pi: float, fov: float) -> Dictionary: return {"x": x, "y": y, "z": z, "yaw": ya, "pitch": pi, "fov": fov}
## подпись на билете: въезжает сбоку и чуть дрожит
func cap(t: String, dur: float, at := 0.8, red := "") -> void:
	var s: Vector2 = g.ui.size; var p := Paper.new("tk", 14); var r := RichTextLabel.new(); r.bbcode_enabled = true; r.fit_content = true; r.autowrap_mode = TextServer.AUTOWRAP_OFF; r.scroll_active = false
	r.add_theme_font_override("normal_font", g.ui.head); var fs := 50 if land else 46; r.add_theme_font_size_override("normal_font_size", fs); r.add_theme_color_override("default_color", UI.INK); r.text = t if red == "" else t.replace(red, "[color=#8c2415]%s[/color]" % red); p.add_child(r); top.add_child(p); await get_tree().process_frame; p.reset_size()
	if p.size.x > s.x * capw - 36: r.add_theme_font_size_override("normal_font_size", int(fs * (s.x * capw - 56) / p.size.x)); await get_tree().process_frame; p.reset_size()
	p.position = Vector2(s.x * capx - p.size.x / 2, s.y * at - p.size.y / 2); p.pivot_offset = p.size / 2; p.rotation = -0.012; var x := p.position.x; p.position.x = -p.size.x - 30; Snd.fx("paper", 0, -4)
	var tw := p.create_tween(); tw.tween_property(p, "position:x", x, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); tw.tween_property(p, "position:x", x + 10, maxf(0.05, dur - 0.38)); tw.tween_property(p, "position:x", s.x + 40, 0.16).set_ease(Tween.EASE_IN); tw.tween_callback(p.queue_free)
func run(tool: Node) -> void:
	g = tool.game; tool.add_child(self); var seg: String = D.args.get("seg", "splash"); seed(int(D.args.get("seed", "11"))); D.cfg.mus = 0 if seg != "voices" else 4; D.cfg.snd = 5; D.cfg.voi = 5 if seg != "voices" else 4; D.cfg.big = 0; D.cfg.scare = 1; Snd.apply()
	top.layer = 50; add_child(top); veil.color = Color.BLACK; veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); top.add_child(veil); g.ui.clr(); g.ui.bar.visible = false; g.ui.info.visible = false; land = g.ui.size.x > g.ui.size.y
	g.G = g.FRESH.duplicate(true); g.run += 1; g.menu.close(); g.G.used = {}; g.G.stat = {"left": [], "killed": [], "clean": true}; g.G.heat = 1.5; g.G.box = {}; g.G.cab = []; for i in 4: g.G.cab.append({"p": [], "lock": false})
	call(seg); for i in 12: await get_tree().process_frame  # первые кадры — разогрев, монтаж их срежет
	veil.visible = false; await w(LEN[seg]); get_tree().quit()
func hook() -> void:
	var F := [["zoya", "ONE"], ["miner", "OF THEM"], ["m03", "IS ALREADY DEAD"]]; await w(0.4)
	for i in 3:
		var odd := i == 2; var a := man(F[i][0], 0, 3.0, {"puff": not odd, "still": odd, "odd": 1.0 if odd else 0.0}); a.key = "h%d" % i; var t0 := i
		shot("perron0", [man("prof", 5.2, 3.3), man("singer", 6.6, 2.4, {"puff": true}), a.merged({"x": 4.1, "z": 2.3}, true)], func(t): return c(3.05 + t * 0.12, 1.58, 1.75, atan2(1.05, 0.55), -0.02, 0.62 if land else 0.6))
		Snd.fx("heart", 0, 3); cap(F[i][1], 0.95 if i < 2 else 1.4, 0.82, "DEAD"); await w(0.75)
func splash() -> void: await w(0.35); g.splash_on = false; g.splash()
func perron() -> void:
	var L := [man("zoya", 4.2, 2.4, {"puff": true, "tracks": true}), man("miner", 5.8, 3.0, {"puff": true, "tracks": true}), man("widow", 7.4, 2.4, {"still": true, "odd": 0.5}), man("prof", 9.2, 3.1, {"puff": true, "tracks": true}), man("singer", 10.8, 2.5, {"puff": true, "tracks": true}), man("boatman", 12.6, 3.1, {"puff": true})]
	shot("perron0", L, func(t): return c(0.6 + t * 0.42, 1.62, 1.35, 1.27 - t * 0.012, 0.015, 0.95 if land else 1.0)); Snd.fx("wind", 0, 2); await w(1.0); Snd.fx("snow", 0, -4); cap("FORTY DAYS OF SNOW", 2.5, 0.84, "FORTY DAYS"); for i in 5: Snd.fx("snow", i * 0.62, -5)
	await w(2.7); cap("ONE TRAIN STILL RUNS", 2.4, 0.84, "ONE"); Snd.fx("whistle", 0, -3)
func docs() -> void:
	g.G.night = 2; g.room = "perron"; g.act = []; var L: Script = load("res://scripts/folk.gd"); var p: Dictionary = L.random("H", g.G); p.st = "wait"; p.greet = "Here, take them. It's so cold."
	var a: Dictionary = g.man(p, 4.1, 2.3, {"room": "perron", "puff": true}); g.act = [a, man("prof", 6.2, 3.2, {"room": "perron", "puff": true}), man("clerk", 7.6, 2.4, {"room": "perron"})]; g.X = 3.2; g.Z = 1.6; g.on = true; g.busy = true; g.sec = 100; g.shot = {}; g.cut = true; await w(0.4); g.meet(a); g.ui.bar.visible = false; await w(0.7); cap("CHECK THE TICKET", 1.7, 0.11, "TICKET")
func big(look: String, f: int, pal: String) -> TextureRect:
	var t := TextureRect.new(); var a := AtlasTexture.new(); var tx: Texture2D = load("res://people/%s_z.png" % look); var q := tx.get_size() / Vector2(4, 3); a.atlas = tx; a.region = Rect2(Vector2(f % 4, f / 4) * q, q); t.texture = a; t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST; t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; var m: ShaderMaterial = g.ui._flat(1); UI.pal(m, pal); t.material = m
	var s: Vector2 = g.ui.size; var k := maxf(s.x / 208.0, s.y / 190.0) * 1.02; t.size = Vector2(208, 190) * k; t.position = (s - t.size) / 2; if not land: t.position.x = s.x / 2 - t.size.x * (0.28 if f < 3 else 0.31 if f > 7 else 0.5)  # стоя: один глаз или одна рука по центру
	t.pivot_offset = t.size / 2; top.add_child(t); return t
func checks() -> void:
	var R := [["m07", [5, 6, 7], "night", "BREATH", "breath"], ["f02", [0, 1, 2], "cold", "PUPILS", "click"], ["m11", [3, 3, 3], "night", "TEETH", "tick"], ["f09", [8, 8, 8], "lamp", "FINGERS", "paper"], ["m03", [0, 0, 0], "blood", "THE PUPILS DIDN'T SHRINK", "heart"]]
	await w(0.4)
	for q in R:
		var last: bool = q[2] == "blood"; Snd.fx(q[4], 0, 3); Snd.fx("tick"); cap(q[3], 0.95 if not last else 1.4, 0.89, "DIDN'T SHRINK"); var n := 3 if not last else 1
		var t := big(q[0], q[1][0], q[2]); var tw := t.create_tween(); tw.tween_property(t, "scale", Vector2.ONE * 1.09, 1.4); top.move_child(t, 0); var s := t.get_index()
		await w(0.34); var fw := t.texture as AtlasTexture; var z := fw.region.size; fw.region.position = Vector2(int(q[1][1]) % 4, int(q[1][1]) / 4) * z; await w(0.28); fw.region.position = Vector2(int(q[1][2]) % 4, int(q[1][2]) / 4) * z; await w(0.34 if not last else 1.2); t.queue_free()
func stamps() -> void:
	await w(0.4); var R := [["f13", "ADMITTED", UI.CREAM], ["m03", "REFUSED", UI.RED]]
	for q in R:
		var a := man(q[0], 4.1, 2.3, {"puff": q[0] != "m03", "odd": 1.0 if q[0] == "m03" else 0.0}); shot("perron2", [a, man("prof", 6.0, 3.2)], func(t): return c(2.85, 1.52, 1.62, atan2(1.25, 0.68), -0.03, 0.66 if land else 0.72)); await w(0.38)
		var l: Label = g.ui._lab(118 if land else 96, q[2], true); l.text = q[1]; l.add_theme_stylebox_override("normal", UI.sb(Color(0.03, 0.04, 0.05, 0.6), q[2], 9, 16)); top.add_child(l); l.reset_size(); l.position = (g.ui.size - l.size) / 2 + Vector2(0, g.ui.size.y * 0.2); l.pivot_offset = l.size / 2; l.rotation = -0.15; l.scale = Vector2(2.3, 2.3); l.create_tween().tween_property(l, "scale", Vector2.ONE, 0.09); Snd.fx("stamp", 0.05, 4); await w(0.8); l.queue_free()
func dark() -> ColorRect: var b := ColorRect.new(); b.color = Color("#07080a"); b.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); top.add_child(b); return b
func black() -> void: dark(); await w(0.7); Snd.fx("heart", 0, 5); cap("YOU WILL MAKE A MISTAKE", 2.0, 0.5, "MISTAKE"); await w(0.9); Snd.fx("heart", 0, 5)
func car() -> void:
	var gl: Dictionary = g.man(load("res://scripts/folk.gd").story("gleb", 1), 4.1, 0.95); gl.p.rider = false; gl.lit = 0.35; shot("w7", [gl], func(t): return c(1.6 + t * 0.3, 1.6, 0.74, 1.5, 0, 0.95 if land else 1.0), {"doors": {0: 1.0}}); await w(0.6); g.say(gl.p, "Everyone in? Then lock the doors."); await w(2.6); g.hush()
	var a := man("zoya", 5.44, 2.75, {"pose": "sit", "act": "sip"}); var b := man("m03", 6.56, 2.75, {"pose": "sit", "still": true, "odd": 0.8}); shot("w7", [a, b], func(t): return c(6.0, 1.3, 1.25 + t * 0.12, 0.0, -0.13, 0.86 if land else 1.0), {"doors": {0: 1.0}}); await w(0.4); cap("AT NIGHT THEY RIDE WITH YOU", 2.5, 0.13 if land else 0.2, "WITH YOU")
func hunt() -> void:
	var h := man("m03", 11.5, 0.75, {"odd": 1.0, "act": "claw", "lit": 0.0}); var st := shot("w7", [h], func(t): return c(3.0 - maxf(0, t - 4.6) * 0.25, 1.58, 0.75, 1.57 + sin(t * 1.3) * 0.012, 0, 0.92 if land else 0.98), {"power": 1.0, "beam": 0.0, "hold": ""}); await w(0.9)
	for k in [0.3, 1.0, 0.2, 0.8, 0.16]: st.power = k; Snd.fx("flick"); await w(0.09)
	cap("ONE OF THEM GETS UP", 2.3, 0.86, "GETS UP"); var n := 0.0; var k0 := 0
	while h.x > 5.6:
		await get_tree().process_frame; var d := 1.0 / 30 * 2.1; h.x -= d; h.dist = h.get("dist", 0.0) + d; h.moving = true; n += d; h.lit = clampf((n - 0.4) * 0.6, 0.0, 1.5)
		if int(n / 0.7) != k0: k0 = int(n / 0.7); Snd.fx("step", 0, -8 + k0 * 1.5, 0.8)
	h.moving = false; st.hold = "lamp"; st.beam = 1.0; st.power = 0.3; Snd.fx("click", 0, 4); Snd.fx("breath", 0.1, 3, 0.7); await w(0.75); h.act = "shield"; await w(0.75); st.beam = 0.0; Snd.fx("flick", 0, 4); await w(0.3); h.x = 4.05; h.act = "claw"; st.beam = 1.0; Snd.fx("heart", 0, 6); Snd.fx("breath", 0, 5, 0.55); await w(0.55); st.beam = 0.0; Snd.fx("flick", 0, 4)
func frozen() -> void:
	var a := man("prof", 8.4, 2.5, {"pose": "sit", "shut": true, "still": true}); var b := man("miner", 6.4, 0.5, {"pose": "sit", "shut": true, "still": true}); shot("w8", [a, b, man("singer", 4.4, 2.5, {"pose": "sit", "shut": true, "still": true})], func(t): var k := smoothstep(0.0, 2.4, t); return c(11.2 - k * 1.15, 1.42, 1.5 + k * 0.1, lerpf(-1.57, atan2(-1.65, 0.9), k), -0.06, lerpf(0.95, 0.6, k)), {"beam": 1.0, "hold": ""}); Snd.fx("wind", 0, 2); for i in 3: Snd.fx("step", 0.5 + i * 0.7, -4)
	await w(2.35); a.shut = false; Snd.fx("flick", 0, 5)
func knock() -> void:
	dark(); await w(0.7); for i in 3: Snd.fx("knock", 0, 6); await w(0.46)
	cap("DON'T OPEN", 1.2, 0.5, "DON'T")
func scare() -> void: await w(0.36); await g.scare("widow")
func title() -> void:
	shot("perron4", [man("me", 5.0, 2.2, {"still": true})], func(t): return c(1.4 + t * 0.09, 1.5, 1.7, 1.42, 0.05, 1.0), {"gain": 0.75}); var b := dark(); b.color.a = 0.5; var f := Logo.new(); f.auto = false; top.add_child(f); var s: Vector2 = g.ui.size; var lw := s.x * (0.72 if land else 0.92); f.put(lw, Vector2((s.x - lw) / 2, s.y * (0.4 if land else 0.38) - lw * 0.194)); f.k = 0.0; await w(0.5); f.create_tween().tween_property(f, "k", 1.0, 1.25); await w(2.0)
	var e: Label = g.ui._lab(40 if land else 38, UI.CREAM, true); e.text = "YOMPIX GAMES"; e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; top.add_child(e); e.size = Vector2(s.x, 50); e.position = Vector2(0, f.position.y + f.size.y + 34); e.modulate.a = 0; e.create_tween().tween_property(e, "modulate:a", 1.0, 0.35); await w(1.4)
	await e.create_tween().tween_property(e, "modulate:a", 0.0, 0.2).finished; e.text = "COMING SOON: PC, ANDROID"; e.create_tween().tween_property(e, "modulate:a", 1.0, 0.35); await w(1.2); Snd.fx("flick", 0, 4); f.blink(true); g.glitch = 0.04
func thumb() -> void: # обложка YouTube
	shot("perron4", [man("m03", 4.0, 2.35, {"still": true, "odd": 1.0, "lit": 0.5}), man("widow", 7.2, 2.0, {"still": true})], func(_t): return c(2.9, 1.5, 1.45, 1.17, 0.02, 0.62)); var f := Logo.new(); f.auto = false; top.add_child(f); f.put(g.ui.size.x * 0.6, Vector2(26, g.ui.size.y * 0.5 - g.ui.size.x * 0.6 * 0.194)); f.k = 2.0
func menu() -> void: # проверка меню на глаз: разделы один за другим, потом начало игры
	top.visible = false; g.title(); var m: Menu = g.menu; await w(2.2)
	for i in 3: m.list_f.hot = i; await w(0.35)
	for q in ["set", "main", "ends", "main", "about", "main", "sure"]: m.open(q); await w(0.95)
	g.G = g.FRESH.duplicate(true); g.go(false)

## проверка живых голосов: обычная громкость музыки, четыре человека подряд, снимки рта
func voices() -> void:
	Snd.music(str(D.args.get("mus", "night"))); var W := D.S.cast as Dictionary; var a: Dictionary = g.man(Folk.story("gleb", 0), 3.6, 0.9); var sg: Dictionary = g.man(Folk.story("singer", 0), 3.6, 0.9); var mj: Dictionary = g.man(Folk.story("major", 0), 3.6, 0.9)
	for x in [[a, "gleb", W.gleb.intro[0]], [sg, "singer", W.singer.hello], [mj, "major", W.major.hello]]:
		var p: Dictionary = x[0].p;  g.set_shot({"room": "w7", "wide": true, "actors": [x[0]], "st": {"doors": {0: 1.0}}, "cam": func(_t): return c(2.75, 1.6, 0.85, 1.5, -0.03, 0.75)}); g.cut = true; var t: String = x[2] if x[2] is String else x[2][0]
		print("голос ", x[1], " запись ", not Snd.recorded(t, Folk.voice(p)).is_empty(), " в ", Engine.get_process_frames(), " | ", t); g.say(p, t); await w(6.5)
	g.say(D.t("Радио"), D.S.nights[0].radio[0]); await w(7)
