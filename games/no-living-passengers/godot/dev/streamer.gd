extends "res://dev/trailer.gd"
## Трейлер для стримеров: игра идёт «в эфире», чат решает, кого пустить, и ошибается. --tool=streamer --seg=имя --lang=ru|en --joy=1 + --write-movie (1920×1080).
## Сцены cam_* — веб-камера: рисованная стримерша в наушниках. Чат, рамки, музыку и склейки добавляет art/streamer.py
const T := { # подписи
	"ru": {"dead": "ОДИН ИЗ НИХ УЖЕ МЁРТВ", "dead_r": "МЁРТВ", "check": "БИЛЕТ НАСТОЯЩИЙ", "check_r": "НАСТОЯЩИЙ", "br": "ДЫХАНИЕ", "pu": "ЗРАЧКИ", "te": "ЗУБЫ", "fi": "ПАЛЬЦЫ", "in": "ПУСТИТЬ", "wrong": "ЧАТ ОШИБСЯ", "wrong_r": "ОШИБСЯ", "up": "ОН ВСТАЛ", "up_r": "ВСТАЛ", "say1": "Пустите. Я человек. У меня билет.", "say2": "Тише. Они дышат.", "f": ["7 НОЧЕЙ, 7 КОНЦОВОК", "КАЖДЫЙ РАЗ НОВЫЕ ПАССАЖИРЫ", "СТРИМИТЬ И СНИМАТЬ МОЖНО", "МУЗЫКА СВОЯ"], "free": "Бесплатно в браузере", "say3": "Вы запомнили моё лицо? А я ваше помню."},
	"en": {"dead": "ONE OF THEM IS ALREADY DEAD", "dead_r": "DEAD", "check": "THE TICKET IS REAL", "check_r": "REAL", "br": "BREATH", "pu": "PUPILS", "te": "TEETH", "fi": "FINGERS", "in": "ADMIT", "wrong": "CHAT WAS WRONG", "wrong_r": "WRONG", "up": "HE GOT UP", "up_r": "UP", "say1": "Let me in. I have a ticket.", "say2": "Quiet. They're breathing.", "f": ["7 NIGHTS, 7 ENDINGS", "NEW PASSENGERS EVERY RUN", "STREAMS AND VIDEOS WELCOME", "ALL ORIGINAL MUSIC"], "free": "Play free in your browser", "say3": "Do you remember my face? I remember yours."}}
const HIM := "m03"; const V := {"g": "m", "id": "m1", "pitch": 1.0, "odd": true}
var t_: Dictionary; var her: Dictionary
func run(tool: Node) -> void:
	LEN = {"cold": 1.8, "arrive": 4.6, "meet": 6.2, "docs": 4.4, "checks": 4.6, "stamp": 2.6, "black": 2.4, "car": 6.4, "hunt": 7.0, "card": 9.4, "cam_calm": 10.0, "cam_shock": 2.6, "cam_final": 11.6, "look": 9.4}
	capw = 0.78; capx = 0.6; t_ = T["ru" if D.lang == "ru" else "en"]; tool.game.ui.say_p.modulate.a = 1.0; super.run(tool)
func cold() -> void: # тьма, щелчок фонаря — лицо вплотную
	var h := man("widow", 4.6, 0.75, {"odd": 1.0, "act": "claw", "lit": 0.0}); var st := shot("w7", [h], func(t): return c(3.0 + sin(t * 61.0) * 0.012, 1.58 + sin(t * 47.0) * 0.01, 0.75, 1.57 + sin(t * 53.0) * 0.012, 0.02, 0.92), {"power": 0.06, "beam": 0.0, "hold": "lamp"}); await w(0.58)
	st.beam = 1.0; h.lit = 1.0; Snd.fx("click", 0, 4); Snd.fx("scare", 0, 3); var n := 0.0
	while n < 0.8: await get_tree().process_frame; n += 1.0 / 30; h.x = lerpf(4.6, 3.56, minf(1.0, n / 0.14)) - n * 0.14
func arrive() -> void:
	var L := [man("zoya", 4.2, 2.4, {"puff": true, "tracks": true}), man("miner", 5.8, 3.0, {"puff": true, "tracks": true}), man(HIM, 7.2, 2.4, {"still": true, "odd": 0.4}), man("prof", 9.2, 3.1, {"puff": true, "tracks": true}), man("singer", 10.8, 2.5, {"puff": true, "tracks": true}), man("boatman", 12.6, 3.1, {"puff": true})]
	shot("perron0", L, func(t): return c(0.8 + t * 0.5, 1.62, 1.35, 1.27 - t * 0.012, 0.015, 0.95)); Snd.fx("wind", 0, 2); for i in 5: Snd.fx("snow", 0.5 + i * 0.62, -5)
	await w(1.3); cap(t_.dead, 2.7, 0.84, t_.dead_r)
func near(a: Dictionary, k := 0.02) -> void: a.x = 4.1; a.z = 2.3; shot("perron2", [a, man("prof", 6.0, 3.2, {"puff": true}), man("clerk", 7.4, 2.4, {"puff": true})], func(t): return c(3.0 + t * k, 1.58, 1.74 + t * k * 0.5, atan2(1.05, 0.55), -0.03, 0.62))
func meet() -> void:
	var a := man(HIM, 0, 0, {"still": true}); near(a); Snd.fx("wind", 0, -2); await w(0.6); g.say(a.p, t_.say1, false, V); print("запись ", not Snd.recorded(t_.say1, V).is_empty(), " длина ", g.line.dur)
func docs() -> void:
	seed(5); g.G.night = 2; g.room = "perron"; g.act = []; var p: Dictionary = Folk.random("H", g.G); while p.g != "m": p = Folk.random("H", g.G)
	p.look = HIM; p.st = "wait"; p.greet = ""
	var a: Dictionary = g.man(p, 4.1, 2.3, {"room": "perron", "still": true}); g.act = [a, man("prof", 6.2, 3.2, {"room": "perron", "puff": true}), man("clerk", 7.6, 2.4, {"room": "perron"})]; g.X = 3.2; g.Z = 1.6; g.on = true; g.busy = true; g.sec = 100; g.shot = {}; g.cut = true; await w(0.4); g.meet(a); g.ui.bar.visible = false; g.ui.hud.modulate.a = 0.0; g.ui.say_p.modulate.a = 0.0; await w(1.35); capw = 0.35; capx = 0.385; cap(t_.check, 2.6, 0.9, t_.check_r)
func checks() -> void:
	var R := [["m07", [5, 6, 7], "night", t_.br, "breath"], ["f02", [0, 1, 2], "cold", t_.pu, "click"], ["m11", [3, 3, 3], "night", t_.te, "tick"], ["f09", [8, 8, 8], "lamp", t_.fi, "paper"]]
	await w(0.4)
	for q in R:
		Snd.fx(q[4], 0, 3); Snd.fx("tick"); cap(q[3], 0.98, 0.89); var t := big(q[0], q[1][0], q[2]); t.position.x -= g.ui.size.x * 0.06; t.create_tween().tween_property(t, "scale", Vector2.ONE * 1.12, 1.4); top.move_child(t, 0)
		var fw := t.texture as AtlasTexture; var z := fw.region.size; await w(0.36); fw.region.position = Vector2(int(q[1][1]) % 4, int(q[1][1]) / 4) * z; await w(0.3); fw.region.position = Vector2(int(q[1][2]) % 4, int(q[1][2]) / 4) * z; await w(0.38); t.queue_free()
func stamp() -> void:
	var a := man(HIM, 0, 0, {"still": true}); near(a); await w(1.25)
	var l: Label = g.ui._lab(128, UI.CREAM, true); l.text = t_["in"]; l.add_theme_stylebox_override("normal", UI.sb(Color(0.03, 0.04, 0.05, 0.6), UI.CREAM, 9, 16)); top.add_child(l); l.reset_size(); l.position = Vector2(g.ui.size.x * 2 * capx - l.size.x, g.ui.size.y - l.size.y) / 2 + Vector2(0, g.ui.size.y * 0.24); l.pivot_offset = l.size / 2; l.rotation = -0.13; l.scale = Vector2(2.3, 2.3); l.create_tween().tween_property(l, "scale", Vector2.ONE, 0.09); Snd.fx("stamp", 0.05, 5); await w(0.5); a.odd = 1.0
func black() -> void: dark(); await w(0.6); Snd.fx("heart", 0, 5); cap(t_.wrong, 1.7, 0.5, t_.wrong_r); await w(0.9); Snd.fx("heart", 0, 5)
func car() -> void:
	var a := man("zoya", 5.44, 2.75, {"pose": "sit", "act": "sip"}); var b := man(HIM, 6.56, 2.75, {"pose": "sit", "still": true, "odd": 0.8}); shot("w7", [a, b], func(t): return c(6.0 + t * 0.03, 1.3, 1.2 + t * 0.1, 0.0, -0.13, 0.86), {"doors": {0: 1.0}}); await w(1.2); g.say(b.p, t_.say2, false, V); print("запись ", not Snd.recorded(t_.say2, V).is_empty(), " длина ", g.line.dur)
func hunt() -> void:
	var h := man(HIM, 11.5, 0.75, {"odd": 1.0, "act": "claw", "lit": 0.0}); var st := shot("w7", [h], func(t): return c(3.0 - maxf(0, t - 4.6) * 0.25, 1.58, 0.75, 1.57 + sin(t * 1.3) * 0.012, 0, 0.92), {"power": 1.0, "beam": 0.0, "hold": ""}); await w(0.9)
	for k in [0.3, 1.0, 0.2, 0.8, 0.16]: st.power = k; Snd.fx("flick"); await w(0.09)
	cap(t_.up, 1.7, 0.86, t_.up_r); var n := 0.0; var k0 := 0
	while h.x > 5.6:
		await get_tree().process_frame; var d := 1.0 / 30 * 2.1; h.x -= d; h.dist = h.get("dist", 0.0) + d; h.moving = true; n += d; h.lit = clampf((n - 0.4) * 0.6, 0.0, 1.5)
		if int(n / 0.7) != k0: k0 = int(n / 0.7); Snd.fx("step", 0, -8 + k0 * 1.5, 0.8)
	h.moving = false; st.hold = "lamp"; st.beam = 1.0; st.power = 0.3; Snd.fx("click", 0, 4); Snd.fx("breath", 0.1, 3, 0.7); await w(0.75); h.act = "shield"; await w(0.75); st.beam = 0.0; Snd.fx("flick", 0, 4); await w(0.3); h.x = 4.05; h.act = "claw"; st.beam = 1.0; Snd.fx("heart", 0, 6); Snd.fx("breath", 0, 5, 0.55); await w(0.55); st.beam = 0.0; Snd.fx("flick", 0, 4)

func card() -> void:
	shot("perron4", [man("me", 5.0, 2.2, {"still": true})], func(t): return c(1.4 + t * 0.09, 1.5, 1.7, 1.42, 0.05, 1.0), {"gain": 0.75}); var b := dark(); b.color.a = 0.62; var f := Logo.new(); f.auto = false; top.add_child(f); var s: Vector2 = g.ui.size; var lw := s.x * 0.6; f.put(lw, Vector2((s.x - lw) / 2, s.y * 0.25 - lw * 0.194)); f.k = 0.0; await w(0.4); f.create_tween().tween_property(f, "k", 1.0, 1.0); await w(1.3)
	for i in 4:
		var l: Label = g.ui._lab(int(s.y * 0.05), UI.INK, true); l.text = t_.f[i]; l.add_theme_stylebox_override("normal", UI.sb(UI.CREAM, UI.RED if i == 2 else UI.INK, 4, 12)); top.add_child(l); l.reset_size(); l.position = Vector2(s.x * (0.27 if i % 2 == 0 else 0.73) - l.size.x / 2, s.y * (0.56 if i < 2 else 0.68) - l.size.y / 2); l.pivot_offset = l.size / 2; l.rotation = [-0.015, 0.012, 0.01, -0.02][i]; l.scale = Vector2.ONE * 1.9; l.create_tween().tween_property(l, "scale", Vector2.ONE, 0.09); Snd.fx("stamp", 0.05, 3); await w(0.72)
	var e: Label = g.ui._lab(int(s.y * 0.062), UI.CREAM, true); e.text = t_.free + "\nyompix.github.io/studio/nlp"; e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; top.add_child(e); e.reset_size(); e.position = Vector2((s.x - e.size.x) / 2, s.y * 0.875 - e.size.y / 2); e.modulate.a = 0; e.create_tween().tween_property(e, "modulate:a", 1.0, 0.3)

## --- веб-камера ---
## Наушники с микрофоном: настоящие объёмные детали на голове (ребёнок Fig.head), поэтому едут, дышат и темнеют вместе с ней. Единицы — точки рисунка головы: 0,0 — лицо, y вниз
func tube(P: Array, R: Array, grow: float, sides := 14) -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); var ring: Array = []
	for i in P.size():
		var d: Vector3 = ((P[mini(i + 1, P.size() - 1)] as Vector3) - (P[maxi(i - 1, 0)] as Vector3)).normalized(); var u := d.cross(Vector3.BACK if absf(d.z) < 0.9 else Vector3.UP).normalized(); var v := d.cross(u); var row: Array = []
		for k in sides + 1: var z := TAU * k / sides; var n := u * cos(z) + v * sin(z); row.append([((P[i] as Vector3) + n * (R[i] + grow)) * Fig.K, n, Vector2(k * 0.12, i * 0.12)])
		ring.append(row)
	for i in P.size() - 1:
		for k in sides:
			for q: Array in [ring[i][k], ring[i + 1][k], ring[i][k + 1], ring[i][k + 1], ring[i + 1][k], ring[i + 1][k + 1]]: st.set_color(Color.BLACK); st.set_normal(q[1]); st.set_uv(q[2]); st.add_vertex(q[0])
	return st.commit()
var wear: Array[ShaderMaterial] = []; var worn: Node3D
func part(t: String, P: Array, R: Array, rim := 2.6) -> void:
	var m := MeshInstance3D.new(); m.mesh = tube(P, R, 0.0); var q := Fig.mat(g.w3.tex(t)); m.material_override = q; m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; worn.add_child(m); wear.append(q)
	var e := MeshInstance3D.new(); e.mesh = tube(P, R, rim); var b := ShaderMaterial.new(); b.shader = Solid.EDGE; b.set_shader_parameter("w", 0.0); e.material_override = b; e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; worn.add_child(e)
func wear_phones(f: Fig) -> void:
	worn = Node3D.new(); f.head.add_child(worn); wear.clear(); var A: Array = []; var R: Array = []
	for i in 29: var z := PI * i / 28.0; A.append(Vector3(-cos(z) * BAND.x, sin(z) * BAND.y + BAND.z, 0)); R.append(5.0)
	part("red", A, R)
	for s: float in [-1.0, 1.0]:
		var X := func(x: float) -> Vector3: return Vector3(s * x, BAND.z - 4, 2)
		part("dark", [X.call(EAR - 9), X.call(EAR - 8), X.call(EAR), X.call(EAR + 1)], [0.1, 21.0, 21.0, 0.1]); part("red", [X.call(EAR), X.call(EAR + 1), X.call(EAR + 9), X.call(EAR + 14), X.call(EAR + 15)], [0.1, 24.0, 24.0, 18.0, 0.1])
	var M: Array = []; var a := Vector3(-EAR - 6, BAND.z - 22, 12); var b := Vector3(-EAR - 2, -30, 46); var d := Vector3(-31, -25, 62)
	for i in 13: var k := i / 12.0; M.append(a.lerp(b, k).lerp(b.lerp(d, k), k))
	var W: Array = []; W.resize(13); W.fill(2.0); part("bone", M, W, 1.6); part("red", [d + Vector3(-5, 0, 0), d + Vector3(-4, 0, 0), d, d + Vector3(6, 0, 0), d + Vector3(7, 0, 0)], [0.1, 4.5, 6.0, 4.5, 0.1], 1.6)
const BAND := Vector3(64, 105, 20); const EAR := 54.0
func cam(more := [], st := {}, o := {}) -> Dictionary:
	her = man("f01", 4.1, 2.3, {"still": true}.merged(o)); return shot("w7", [her] + more, func(t): return c(3.05, 1.55, 1.75, atan2(1.05, 0.55), 0.0, 0.62), {"doors": {0: 1.0}}.merged(st, true))
## она чуть покачивается, как живой человек у экрана
func _process(_d: float) -> void:
	if her.is_empty(): return
	var t := Engine.get_process_frames() / 30.0; var d := 0.012 * sin(t * 1.1); var a := atan2(1.05, 0.55); her.x = 4.1 + cos(a) * d; her.z = 2.3 - sin(a) * d
	var f: Fig = g.w3.figs.get(her.key); if f == null: return
	if not is_instance_valid(worn) or worn.get_parent() != f.head: wear_phones(f)
	for m in wear: for k in ["amb", "fog", "gain"]: m.set_shader_parameter(k, f.hm.get_shader_parameter(k))
func cam_calm() -> void: cam()
func cam_shock() -> void: cam([], {}, {"act": "shield"})
func cam_final() -> void:
	var h := man(HIM, 5.6, 2.5, {"still": true, "odd": 1.0, "lit": 0.0}); var st := cam([]); await w(2.4)
	for i in 3:
		for k in [0.3, 0.9, 0.06]: st.power = k; Snd.fx("flick", 0, 2); await w(0.1)
		if i == 0: g.shot.actors.append(h)
		h.x = [5.6, 4.75, 4.4][i]; h.z = [2.1, 1.95, 2.74][i]; h.odd = [0.0, 0.6, 1.0][i]; h.lit = [0.5, 0.7, 1.0][i]; await w(0.25); st.power = [0.55, 0.5, 0.45][i]; Snd.fx("heart", 0, 5); await w([0.9, 0.8, 0.5][i])
	g.say(h.p, t_.say3, false, V); print("запись ", not Snd.recorded(t_.say3, V).is_empty(), " длина ", g.line.dur) # окно речи из игры появляется уже «в жизни»
func look() -> void:
	var h := man(HIM, 5.6, 2.5, {"still": true, "odd": 1.0, "lit": 0.6}); cam([h]); await w(0.4)
	for q in [[5.6, 2.1], [5.0, 2.2], [4.62, 2.62], [4.7, 1.9], [5.3, 1.7], [4.4, 2.8], [5.2, 3.0], [6.2, 2.4], [3.9, 2.9]]: h.x = q[0]; h.z = q[1]; await w(0.5)
	her.act = "shield"; await w(0.5); her.act = ""; g.cut = true
