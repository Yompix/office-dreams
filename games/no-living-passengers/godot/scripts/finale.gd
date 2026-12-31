class_name Finale extends Node
## Концовки живыми сценами. Сцена — несколько планов подряд; кнопка «Пропустить» есть всегда, касание проматывает реплику.
var g: Node; var my := 0; var skip := false; var tick := Callable(); var go: Array = []; var bars: Control; var top: Control; var bt: Button; var t := 0.0; var bk := 0.0; var out := false; var visor: Polygon2D; var vk := 0.0
const DOOR := 2.0
func ok() -> bool: return g.run == my and not skip
func w(s: float) -> bool:
	var q := 0.0
	while q < s and ok():
		await get_tree().process_frame
		if not g.menu.visible: q += get_process_delta_time()
	return ok()
func play(game: Node, k: String) -> void:
	g = game; my = g.run; g.add_child(self); bars = Control.new(); top = Control.new()
	for c: Control in [bars, top]: c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT); c.mouse_filter = Control.MOUSE_FILTER_IGNORE; g.add_child(c)
	g.move_child(bars, g.ui.get_index()); g.move_child(top, g.ui.get_index() + 1); visor = Polygon2D.new(); visor.color = Color("#0b0808"); visor.visible = false; bars.add_child(visor)
	for i in 2: var r := ColorRect.new(); r.color = Color.BLACK; r.mouse_filter = Control.MOUSE_FILTER_IGNORE; bars.add_child(r)
	bt = g.ui.btn(D.t("Пропустить"), "dim", stop); bt.autowrap_mode = TextServer.AUTOWRAP_OFF; bt.custom_minimum_size = Vector2(150, 44); bt.size = Vector2(150, 44); top.add_child(bt); lay(); g.w3.no_prints()
	await call(k)
	if g.run == my: g.hush(); await g.ui.fade(true)
	clear()
func stop() -> void: skip = true; g.hush()
func clear() -> void:
	tick = Callable(); go = []; g.mine = {}; g.mv = {}; g.zoom = Callable(); eyes()
	for c in [bars, top]: c.queue_free()
	queue_free()
func lay() -> void:
	var s: Vector2 = g.ui.size; var h := s.y * (0.085 if s.x > s.y else 0.05) * smoothstep(0.0, 1.0, bk); var e: Rect2 = g.ui.safe
	bars.get_child(1).size = Vector2(s.x, h); bars.get_child(1).position = Vector2.ZERO; bars.get_child(2).size = Vector2(s.x, h); bars.get_child(2).position = Vector2(0, s.y - h); bt.position = Vector2(e.end.x - bt.size.x - 12, e.position.y + 10)
	if visor.visible: # козырёк опускается на глаза
		var y := lerpf(-s.y * 0.4, s.y * 0.2, smoothstep(0.0, 1.0, vk)); var P := PackedVector2Array([Vector2(-20, -900), Vector2(s.x + 20, -900)]); for i in 25: var u := 1.0 - i / 24.0; P.append(Vector2(s.x * u + (u - 0.5) * 60, y + s.y * 0.16 * (1.0 - pow(absf(u - 0.5) * 2.0, 2.2))))
		visor.polygon = P
func _process(dt: float) -> void:
	if g == null or g.menu.visible: return
	t += dt; bk = move_toward(bk, 0.0 if skip else 1.0, dt * 1.6); lay()
	for a: Dictionary in go:
		if a.has("wait"):
			a.wait -= dt; if a.wait <= 0.0: a.erase("wait")
		elif a.has("in"): # из тамбура к двери: по одному, не друг в друге
			a["in"] += dt / 0.7; var c := minf(a["in"], 1.0); a.moving = true; a.v = 0.8; a.dist = a.get("dist", 0.0) + dt * 0.9; a.x = lerpf(DOOR - 1.0, DOOR, c); a.z = lerpf(-1.0, -0.45, smoothstep(0.2, 1.0, c)); a.face = lerpf(PI / 2, 0.0, smoothstep(0.45, 1.0, c)); a.fix = true; if c >= 1.0: a.erase("in")
		elif a.has("dn"): down(a, dt)
		elif a.has("way") and not a.way.is_empty(): a.fix = false; g.step(a, a.get("spd", 0.95), dt)
		elif a.has("way"):
			if a.get("moving", false): a.moving = false; a.lift = 0
			if a.has("end"): a.fix = true; a.face = lerp_angle(a.get("face", a.end), a.end, minf(1.0, dt * 5.0))
	if tick.is_valid(): tick.call(dt)
	if g.shot.has("st"): g.shot.st.mine = g.mine; g.shot.st.mv = g.mv

# ---------- кирпичики ----------
func plan(room: String, acts: Array, cam: Callable, st := {}) -> void:
	g.hush(); g.mine = {}; st.mv = g.mv; tick = Callable(); g.cut = true; if g.w3.room != room: g.w3.no_prints()
	g.set_shot({"room": room, "wide": true, "actors": acts, "cam": cam, "st": st}); go = acts
func still(x: float, y: float, z: float, tx: float, ty: float, tz: float, fov := 1.0) -> Callable: return dolly(Vector3(x, y, z), Vector3(x, y, z), Vector3(tx, ty, tz), Vector3(tx, ty, tz), 1.0, fov)
## камера едет из a в b и смотрит с ta на tb
func dolly(a: Vector3, b: Vector3, ta: Vector3, tb: Vector3, s: float, fov := 1.0) -> Callable: return func(q: float) -> Dictionary:
	var k := smoothstep(0.0, 1.0, clampf(q / s, 0.0, 1.0)) if s > 1.0 else 0.0; var p := a.lerp(b, k); var v := ta.lerp(tb, k) - p; return {"x": p.x, "y": p.y, "z": p.z, "yaw": atan2(v.x, v.z), "pitch": atan2(v.y, Vector2(v.x, v.z).length()), "fov": fov}
func who(look: String, id: String, gender := "m", nm := "") -> Dictionary: return {"look": look, "id": id, "name": nm, "g": gender, "sd": absi(hash(id)) % 40 + 1, "rider": false, "kind": false}
func hero(k: String) -> Dictionary: var p := Folk.story(k, 4); return p
func man(p: Dictionary, x: float, z: float, o := {}) -> Dictionary: var q := {"room": "shot", "way": [], "trail": 0, "puff": true}; q.merge(o, true); return g.man(p, x, z, q)
func to(a: Dictionary, pts: Array, spd := 0.95, end: Variant = null) -> void: a.way = pts.duplicate(); a.spd = spd; if end != null: a.end = end
func says(p: Variant, k: String, hold := 0.9) -> bool:
	if not ok(): return false
	var vo := {}; if p is Dictionary: vo = Folk.voice(p).duplicate(); vo.id = g.S.fin[k][0]; if vo.id.length() == 2: vo.id = p.g + vo.id[1]
	g.say(p, g.S.fin[k][1], false, vo); var l: Dictionary = g.line # реплика идёт сама; ждём, пока договорит
	while ok() and is_same(g.line, l) and not l.is_empty() and not l.done: await get_tree().process_frame
	return await w(hold)
func pic(n: String, pal := "night") -> void: g.zoom = func(): g.ui.show_close(load("res://still/%s.png" % n), 0, 1, 1, pal)
func no_pic() -> void: g.zoom = Callable()
## сходит по подножке на землю: две ступени, потом шаг в сторону
func down(a: Dictionary, dt: float) -> void:
	a.dn += dt / 1.35; var c := minf(a.dn, 1.0); a.moving = true; a.lift = 1; a.v = 0.8; a.sl = 0.5; a.dist = a.get("dist", 0.0) + dt / 1.35 * 0.92; a.face = 0.0; a.fix = true
	a.z = lerpf(-0.45, 0.66, smoothstep(0.0, 0.95, c)); a.y = 0.54 - 0.27 * smoothstep(0.2, 0.46, c) - 0.27 * smoothstep(0.58, 0.88, c)
	if c >= 1.0: a.erase("dn"); a.y = 0.0; a.tracks = a.get("leaves", true); a.trail = int(floor(a.dist / 0.46 + 0.001)); Snd.fx("snow", 0.0, -10.0)
func inside(p: Dictionary, wait: float, o := {}) -> Dictionary: var a := man(p, DOOR - 1.0, -1.0, {"y": 0.54, "face": PI / 2, "fix": true, "in": 0.0, "dn": 0.0, "wait": wait, "tracks": false}); a.merge(o, true); return a
func steam(at: Vector3, n := 14, dir := Vector3(0, 1, 0), tone := 0.62) -> void: # 0.62 — чёрный дым из трубы, 1.2 — серый пар у колёс
	var c := CPUParticles3D.new(); var m := SphereMesh.new(); m.radius = 0.32; m.height = 0.64; m.radial_segments = 9; m.rings = 5; c.mesh = m; var q := Fig.mat(g.w3.tex("snowt")); q.set_shader_parameter("amb", tone); q.set_shader_parameter("fog", 0.0); c.material_override = q; c.amount = n; c.color = Color(0.0, 1.0, 1.0); c.one_shot = true; c.explosiveness = 0.35; c.lifetime = 2.4; c.direction = dir; c.spread = 30.0; c.initial_velocity_min = 0.5; c.initial_velocity_max = 1.5; c.gravity = Vector3(0.5, 0.45, 0); var k := Curve.new(); k.add_point(Vector2(0, 0.25)); k.add_point(Vector2(0.4, 1.0)); k.add_point(Vector2(1, 0.0)); c.scale_amount_curve = k; c.scale_amount_min = 0.7; c.scale_amount_max = 1.9; c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; g.w3.root.add_child(c); c.position = at; c.emitting = true; c.finished.connect(c.queue_free)
## поезд едет: сдвиг состава от a к b
func train(a: float, b: float, s: float, ease_out := true) -> void: var st: Dictionary = g.shot.st; st.train = a; create_tween().tween_method(func(k: float): st.train = lerpf(a, b, 1.0 - pow(1.0 - k, 2.2) if ease_out else k * k), 0.0, 1.0, s)
func dip(f: Callable) -> bool: # через темноту: другое место или время
	if not ok(): return false
	g.hush(); await g.ui.fade(true)
	if g.run != my: return false
	if skip: return false
	f.call(); await get_tree().process_frame; g.ui.fade(false); return ok()
func surf(dt: float) -> void: # волны и чайки сами по себе
	sea_t -= dt; if sea_t <= 0.0: sea_t = randf_range(3.0, 4.2); Snd.fx("wave", 0.0, -8.0)
	gull_t -= dt; if gull_t <= 0.0: gull_t = randf_range(5.0, 10.0); Snd.fx("gull", 0.0, -17.0, randf_range(0.9, 1.1))
var sea_t := 0.0; var gull_t := 3.0

# ================= МОРЕ =================
func sea() -> void:
	Snd.music("sea"); var v := hero("vera7"); var s: Array = World.seat(0); var home: Array = g.home_list()
	plan("w7", [g.man(v, s[0].x, s[0].y, {"pose": "sit"})], still(6.25, 1.35, 1.75, s[0].x, 1.05 if g.ui.land else 1.28, s[0].y, 0.72), {"doors": {0: 1.0}, "amb": 0.08}); g.ui.fade(false)
	if not await w(0.7) or not await says(v, "sea_glass"): return
	# капель: иней уходит со стекла, Густав закрывает печку
	var gl := hero("gleb"); plan("w7", [g.man(gl, 2.84, 1.36)], dolly(Vector3(6.6, 1.5, 0.62), Vector3(5.1, 1.5, 0.56), Vector3(4.6, 1.5, 0.0), Vector3(2.7, 1.35, 1.36), 6.5, 1.0), {"view": 2, "amb": 0.22, "speed": 0.5, "heat": 0.35}); g.mv = {"sdoor": 1.0}; var q := {"t": 0.0, "d": 0.0}
	tick = func(dt: float):
		q.t += dt; q.d -= dt
		for x: float in [4.6, 6.8]: g.w3.unfrost(Vector3(x + sin(q.t * 9.0) * 0.5, 2.05 - fmod(q.t * 0.24, 1.0), 0.0))
		if q.d <= 0.0: q.d = randf_range(0.35, 0.9); Snd.fx("drip", 0.0, -7.0, randf_range(0.8, 1.2))
	if not await w(3.6): return
	Snd.fx("lock", 0.1, -8.0); g.swing("sdoor", 0.0, 0.35)
	if not await w(0.5) or not await says(gl, "sea_stove", 1.0): return
	# рельсы кончаются в песке
	if not await dip(func(): plan("sea", [], still(-26.4, 0.4, -0.95, -10.0, 1.7, -0.95, 0.95), {"train": 60.0}); tick = surf; train(60.0, 0.0, 6.0)): return
	Snd.fx("whistle", 0.3, -4.0)
	for i in 12:
		if i % 2 == 0: steam(Vector3(-17.0 + g.shot.st.train, 3.7, -0.95), 8)
		Snd.fx("step%s" % ["", "2"][i % 2], 0.0, -6.0); if not await w(0.3 + i * 0.045): return
	Snd.fx("steam"); for z: float in [-2.2, 0.4]: steam(Vector3(-17.4, 0.7, z), 18, Vector3(-0.6, 0.4, signf(z)), 1.2)
	if not await w(2.6): return
	# сходят
	var H: Array = g.alive().filter(func(x): return not x.p.rider).map(func(x): return x.p); var L: Array = (H.filter(func(p): return not p.has("key")) + H.filter(func(p): return p.has("key"))).slice(0, 3) # только те, кто ехал
	var A := []; for i in L.size(): var a := inside(L[i], 0.05 + i * 1.7); a.way = [Vector2(2.2 + i * 0.5, 1.6), Vector2(3.4 + i * 1.5, 5.6 + i * 0.4)]; a.end = 0.0; a.spd = 0.85; A.append(a)
	if L.size():
		plan("sea", A, dolly(Vector3(-1.6, 1.35, 4.3), Vector3(0.2, 1.5, 4.9), Vector3(2.0, 1.25, 0.0), Vector3(3.0, 1.1, 2.6), 9.0, 0.95)); tick = surf; Snd.fx("door")
		if not await w(3.1): return
		var hat := who(L[0].look, "hat", L[0].g, L[0].name); if home.is_empty():
			if not await says(L[0], "sea_hat"): return
		if not await w(4.6): return
	# те, кого довёз, уже здесь: сани привезли их к морю
	var n := 0
	for k: String in home.slice(0, 4):
		if not await meet(k, n): return
		n += 1
	# восьмой вагон
	if g.got("lever"):
		var five := [hero("zoya"), hero("gleb"), who("f10", "r1", "f"), who("m11", "r2"), who("m07", "r3")]; A = []
		for i in 5: var a := inside(five[i], i * 1.2, {"leaves": false, "puff": false}); a.way = [Vector2(2.4 + i * 0.4, 1.7), Vector2(3.4 + i * 1.1, 7.0), Vector2(3.8 + i * 1.3, 13.5)]; a.spd = 0.9; a.end = 0.0; A.append(a)
		plan("sea", A, dolly(Vector3(4.9, 0.55, 3.4), Vector3(4.4, 0.7, 4.3), Vector3(2.0, 0.85, 0.2), Vector3(2.7, 1.05, 1.6), 5.0, 0.95)); tick = surf; Snd.fx("door")
		if not await w(6.2): return
		var b := man(five[0], 4.6, 4.3, {"tracks": false, "puff": false}); plan("sea", [b], still(3.75, 1.5, 3.35, 4.6, 1.4, 4.3, 0.95)); tick = surf
		if not await w(1.5): return
		pic("mitts_" + ("en" if D.lang == "en" else "ru")); Snd.fx("paper")
		if not await says(five[0], "sea_mitt", 1.0): return
		no_pic(); A = []; for i in 5: var a := man(five[i], 3.2 + i * 1.35, 6.0 + (i % 2) * 0.5, {"tracks": false, "puff": false}); a.way = [Vector2(3.0 + i * 1.6, 15.0)]; a.spd = 0.8; a.end = 0.0; A.append(a)
		plan("sea", A, dolly(Vector3(5.9, 1.7, 1.4), Vector3(5.9, 1.9, 2.4), Vector3(5.9, 1.2, 9.0), Vector3(5.9, 1.2, 12.0), 8.0, 0.95)); tick = func(dt: float):
				surf(dt); for a: Dictionary in A: a.y = -clampf((a.z - 7.4) * 0.11, 0.0, 0.9) # вода всё глубже
		if not await w(6.5): return
	else:
		var b := man(v, 4.6, 4.3); plan("sea", [b], still(3.75, 1.5, 3.35, 4.6, 1.4, 4.3, 0.95)); tick = surf
		if not await w(1.4): return
		pic("mitts_" + ("en" if D.lang == "en" else "ru"))
		if not await says(v, "sea_mitt2", 1.0): return
	# письмо, которого она ждала семь лет
	var nv := man(v, 6.6, 4.5); plan("sea", [nv], still(6.5, 1.5, 3.2, 6.6, 1.38, 4.5, 0.95)); tick = surf
	for i in 4:
		pic("letter_%s%d" % [D.lang, i]); if i: Snd.fx("pencil")
		if not await w(0.9 if i < 3 else 1.5): return
	no_pic(); nv.doc = "ht"; nv.gy = 104.0 if g.ui.size.x > g.ui.size.y else 146.0; nv.act = "ask"; if not await w(0.3): return
	await g.reach_out(nv, "n", 0.0, 1.0, 0.5); if not ok(): return
	Snd.fx("paper"); nv.act = "give"; g.reach_out(nv, "", 1.0, 0.0, 0.35); if not await w(1.4): return
	if not await says(nv.p, "sea_letter", 0.4): return
	nv.act = "stow"; if not await w(1.2): return
	# фуражка на буфере
	plan("sea", [], dolly(Vector3(-18.9, 1.32, 0.35), Vector3(-18.75, 1.3, -0.05), Vector3(-18.2, 1.12, -1.57), Vector3(-18.2, 1.14, -1.57), 3.5, 0.8)); tick = surf; var at := Vector3(-18.24, 1.13, -1.57)
	if not await w(0.5): return
	await g.hand("x", at, 0.0, 1.0, 0.7); if not ok(): return
	g.shot.st.items = [{"t": "cap", "x": -18.2, "y": 1.12, "z": -1.57, "ya": 0.5}]; Snd.fx("paper", 0.0, -6.0); g.mine.what = ""; await g.hand("", at, 1.0, 0.0, 0.6)
	if not await w(1.3): return
	# двое у воды
	var me := man(who("me0", "me"), 5.2, 1.7, {"tracks": true, "puff": true}); nv = man(v, 6.3, 1.9, {"tracks": true}); me.way = [Vector2(5.3, 6.5)]; nv.way = [Vector2(6.35, 6.5)]
	for a: Dictionary in [me, nv]: a.spd = 0.8; a.end = 0.0; a.face = 0.0; a.fix = true
	plan("sea", [me, nv], dolly(Vector3(5.8, 1.5, 0.3), Vector3(5.8, 1.5, 2.7), Vector3(5.8, 1.35, 6.0), Vector3(5.8, 1.35, 9.0), 7.5, 0.95)); tick = surf
	if not await w(5.6): return
	Snd.fx("horn", 0.0, -6.0); if not await w(3.6): return
	Snd.duck(0.25); Snd.fx("howl", 0.0, -9.0); if not await w(1.5): return
	me.end = -1.9; nv.end = -1.7; if not await w(1.6): return
	if not await says(v, "sea_dog", 0.9): return
	Snd.duck(1.0); dog_prints()
	plan("sea", [], dolly(Vector3(4.3, 1.0, 2.0), Vector3(4.9, 0.85, 3.0), Vector3(5.6, 0.0, 4.0), Vector3(5.8, 0.0, 5.0), 6.0, 0.95)); tick = surf
	if not await w(6.0): return
	await credits()
## две цепочки следов к воде, а между ними мелкие, от самых дюн
func dog_prints() -> void:
	var w3: World = g.w3; w3.no_prints(); for i in 13: for s: Array in [[5.25, 0.0], [6.35, 0.2]]: w3._print(s[0] + (0.08 if i % 2 else -0.08), 1.6 + i * 0.4 + s[1], 0.0, "x", true)
	var p := Vector2(0.2, 1.2); for i in 30: var a := Vector2(5.8, 3.2) if p.x < 5.4 else Vector2(5.8, 7.2); var d := (a - p).normalized(); var side := Vector2(d.y, -d.x) * (0.05 if i % 2 else -0.05); p += d * 0.27; w3._print(p.x + side.x, p.y + side.y, atan2(d.x, d.y), "x", true, 0.42)
## человек у моря: свой жест и своя строка
const ACT := {"singer": "show", "clerk": "show", "photog": "show", "beekeeper": "none", "operator": "", "barber": "none", "boatman": "ask", "sweep": "show", "insurer": "none", "strongman": "none"}
const AT := [Vector2(3.4, 4.6), Vector2(8.9, 4.2), Vector2(12.2, 5.4), Vector2(1.2, 5.8)]
func mum() -> bool: return g.G.timTruth in [0, 2] or g.G.timTruth == 3 and g.G.home.has("ebba") # мать Тима стоит с ним у моря
func fate(k: String) -> String:
	if k == "tolik" and not mum(): return g.S.cast.tolik.no
	return g.S.ebba.truth if k == "ebba" and g.G.timTruth == 5 else g.S.fates[k]
func meet(k: String, n: int) -> bool:
	var p := hero(k); var at: Vector2 = AT[n % 4]; if k in ["swimmer", "bride"]: at.y = 10.0 if k == "swimmer" else 9.2
	var a := man(p, at.x, at.y, {"tracks": true, "y": -clampf((at.y - 7.4) * 0.11, 0.0, 0.9), "face": 0.0, "fix": true, "act": ""}); a.erase("trail"); if k == "swimmer": a.tracks = false
	var A := [a]; var st := {}; if k == "tolik" and mum(): A.append(man(hero("ebba") if g.S.cast.has("ebba") else who("f04", "ebba", "f", D.t("Эбба Альм")), at.x + 0.85, at.y + 0.35, {"tracks": true, "face": -2.2, "fix": true}))
	if not ok(): return false
	var off := 1.9 if n % 4 == 1 else 0.0 # солнце не за самой головой
	plan("sea", A, dolly(Vector3(at.x - 0.75 - off, 1.5, at.y - 2.3), Vector3(at.x - 0.3 - off, 1.5, at.y - 1.75), Vector3(at.x + 0.05, 1.3, at.y), Vector3(at.x + (0.3 if k == "tolik" else 0.05), 1.34, at.y), 3.0, 0.95), st); tick = surf
	if not await w(0.7): return false
	a.end = 2.15 if k == "tolik" else PI + 0.25; if not await w(0.7): return false # обернулся на шаги
	a.act = ACT.get(k, "")
	if k == "tolik" and g.G.timTruth in [0, 2]: # если они ещё не встретились в Зюдпорте
		if not await says(p, "sea_tim", 0.3) or not await says(A[1].p, "sea_mum", 0.5): return false
	g.say(p, fate(k)); var l: Dictionary = g.line
	while ok() and is_same(g.line, l) and not l.is_empty() and not l.done: await get_tree().process_frame
	return await w(1.2)
## титры на фоне моря: все, кого довёз
func credits() -> void:
	var L: Array = g.home_list().slice(4); if not ok(): return # первых четырёх уже видели на берегу
	plan("sea", [], dolly(Vector3(5.8, 1.6, 2.5), Vector3(5.8, 2.4, 4.5), Vector3(5.8, 1.6, 20.0), Vector3(5.8, 4.0, 20.0), 14.0, 1.0)); tick = surf
	var rows := []; for k: String in L: rows.append([g.S.cast[k].name, fate(k)])
	if g.got("lever"): for k: String in ["zoya", "gleb"]: rows.append([g.S.cast[k].name, g.S.fates[k]])
	rows.append([D.t("Довезено людей: %d") % g.G.saved, D.t("Спасибо, что топили печку.")]); rows.append(["NO LIVING PASSENGERS", "Yompix Games"])
	for r: Array in rows:
		var v := VBoxContainer.new(); v.mouse_filter = Control.MOUSE_FILTER_IGNORE; v.add_theme_constant_override("separation", 4); var s: Vector2 = g.ui.size; var ww := minf(s.x - 60, 620)
		for i in 2: var lb: Label = g.ui._lab(30 if i == 0 else 20, UI.CREAM, i == 0); lb.text = r[i]; lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; lb.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; lb.custom_minimum_size.x = ww; lb.add_theme_font_override("font", g.ui.F2 if i else g.ui.head); lb.add_theme_constant_override("outline_size", 10); lb.add_theme_color_override("font_outline_color", UI.INK); lb.add_theme_stylebox_override("normal", UI.sb(Color(UI.INK, 0.78), Color(UI.INK, 0.0), 0, 10)); v.add_child(lb)
		top.add_child(v); v.position = Vector2((s.x - ww) / 2, s.y * 0.66); v.modulate.a = 0.0; var tw := create_tween(); tw.tween_property(v, "modulate:a", 1.0, 0.4)
		var go_on := await w(2.8); v.queue_free(); if not go_on: return
	pic("shore", "lamp"); Snd.fx("flick"); await w(3.4) # снимок на память

# ================= ПОСЛЕДНИЙ ПРОВОДНИК =================
func keeper() -> void:
	Snd.music("sea"); var v := hero("vera7"); var s: Array = World.seat(0); var nv: Dictionary = g.man(v, s[0].x, s[0].y, {"pose": "sit"})
	plan("w7", [nv], still(6.25, 1.35, 1.75, s[0].x, 1.05 if g.ui.land else 1.28, s[0].y, 0.72), {"doors": {0: 1.0}, "amb": 0.08}); g.ui.fade(false)
	if not await w(0.5) or not await says(v, "keep_again", 0.3): return
	pic("mirror0"); Snd.fx("breath"); if not await w(0.5): return
	pic("mirror1"); if not await w(0.7): return
	pic("mirror0"); Snd.duck(0.2); if not await w(2.0): return
	pic("mitts_" + ("en" if D.lang == "en" else "ru")); Snd.fx("paper"); if not await says(v, "keep_mitts", 1.4): return
	Snd.duck(1.0)
	# она сходит, ты нет
	if not await dip(func(): var a := inside(v, 0.6); a.way = [Vector2(2.2, 2.0), Vector2(2.5, 3.9)]; a.end = PI; a.spd = 0.8; nv = a; plan("sea", [a, man(Folk.random("H", g.G), 4.4, 5.2, {"tracks": true, "face": 0.0, "fix": true}), man(Folk.random("H", g.G), 6.0, 6.0, {"tracks": true, "face": 0.2, "fix": true})], still(-0.7, 1.6, 4.4, 2.1, 1.25, 1.2, 0.95)); tick = surf): return
	Snd.fx("door"); if not await w(4.4): return
	var me := man(who("me", "me"), 2.0, -0.42, {"y": 0.54, "face": 0.0, "fix": true, "still": true}); plan("sea", [me], still(2.7, 1.5, 3.1, 2.0, 1.75, -0.3, 0.8)); tick = surf
	if not await w(2.0): return
	nv = man(v, 2.35, 3.5, {"tracks": true, "face": PI, "fix": true}); plan("sea", [nv], still(2.0, 2.05, -0.1, 2.3, 1.3, 3.5, 1.0)); tick = surf; var mz := "z_en" if D.lang == "en" else "z"; var mx := 1.72 if g.ui.size.x > g.ui.size.y else 1.88; g.hand(mz, Vector3(mx, 2.0, 0.9), 0.0, 1.0, 0.7)
	if not await w(0.8): return
	for i in 4: g.slide(Vector3(mx + (0.07 if i % 2 else -0.07), 2.0, 0.9), 0.14 if i % 2 else -0.14, 0.26); if not await w(0.28): return
	if not await says(v, "keep_tea", 1.2): return
	# поезд пятится, она одна у воды
	plan("sea", [nv], func(q: float): var o := pow(q, 1.7) * 0.75; return {"x": 2.0 + o, "y": 2.05, "z": 0.1, "yaw": atan2(2.35 - 2.0 - o * 0.92, 3.4), "pitch": -0.07, "fov": 1.0}); tick = surf; nv.end = 0.0; tick = func(dt: float): surf(dt); g.shot.st.train = pow(g.tick_t - g.shot.t0, 1.7) * 0.75
	Snd.fx("whistle", 0.0, -4.0); Snd.fx("steam", 0.4)
	if not await w(6.0): return
	# Винтерхольм, через год
	var a1 := man(who("f03", "k1", "f", D.t("Пассажирка")), 3.1, 1.9, {"face": PI + 0.3, "fix": true}); var a2 := man(who("m04", "k2"), 3.9, 2.3, {"face": PI + 0.6, "fix": true}); me = man(who("me", "me"), 2.0, -0.4, {"y": 0.54, "face": 0.2, "fix": true, "still": true, "puff": false})
	if not await dip(func(): plan("perron0", [a1, a2, me], dolly(Vector3(0.6, 1.6, 4.6), Vector3(1.0, 1.6, 3.9), Vector3(2.5, 1.5, 0.6), Vector3(2.4, 1.55, 0.4), 4.0, 0.95)); Snd.fx("wind")): return
	if not await w(2.4): return
	a1.x = 2.35; a1.z = 1.95; a1.face = PI; a2.x = 1.4; a2.z = 2.9; plan("perron0", [a1, a2], still(2.0, 2.0, -0.1, 2.3, 1.4, 1.95, 0.95)); var at := Vector3(2.02, 1.42, 1.15); g.hand(mz, at, 0.0, 1.0, 0.8)
	if not await w(1.0): return
	if not await says(a1.p, "keep_ok", 0.3): return
	a1.act = "ask"; if not await w(0.45): return
	if g.w3.figs.has(a1.key): g.slide(g.w3.figs[a1.key].palm(), 0.0, 0.5)
	if not await w(1.1): return
	nv = man(v, 15.0, 4.4, {"face": -PI / 2, "fix": true, "act": "keep"}); plan("perron0", [nv], dolly(Vector3(12.9, 1.55, 3.6), Vector3(13.5, 1.5, 3.8), Vector3(15.0, 1.35, 4.4), Vector3(15.0, 1.35, 4.4), 4.0, 0.9)); Snd.fx("tea", 0.3, -4.0)
	if not await w(2.2): return
	nv.act = "sip"; if not await w(2.4): return
	pic("mirror0"); if not await w(0.9): return
	pic("mirror1"); Snd.fx("breath"); if not await w(1.5): return
	pic("mirror0"); await w(1.4)

# ================= ПОПУТЧИЦА =================
## вид из уходящего поезда: перрон отъезжает
func leave(x: float, k := 0.5, zz := 0.12) -> Callable: return func(q: float): var o := pow(q, 1.6) * k; return {"x": x - o, "y": 1.95, "z": zz, "yaw": 0.55 + minf(0.75, q * 0.09), "pitch": -0.06, "fov": 1.0}
func fake() -> void:
	Snd.music("hunt"); var v1 := hero("vera1"); var v7 := hero("vera7"); var s: Array = World.seat(0)
	var run_ := man(v7, 6.4, 3.0, {"face": -PI / 2, "fix": true}); run_.way = [Vector2(-3.5, 1.5)]; run_.spd = 1.1; run_.end = -PI / 2; plan("perron4", [run_], leave(3.6, 0.42), {"train": -120.0}); g.ui.fade(false); Snd.fx("whistle", 0.0, -5.0); Snd.fx("knock", 1.7); Snd.fx("knock", 2.3)
	if not await w(4.6): return
	var a: Dictionary = g.man(v1, s[0].x, s[0].y, {"pose": "sit", "still": true}); plan("w7", [a], dolly(Vector3(6.35, 1.4, 1.5), Vector3(6.2, 1.35, 1.85), Vector3(s[0].x, 1.2, s[0].y), Vector3(s[0].x, 1.1, s[0].y), 5.0, 0.85), {"doors": {0: 1.0}, "power": 0.7})
	if not await w(0.7) or not await says(v1, "fake_look", 0.9): return
	if not await says(v1, "fake_hold", 0.1): return
	g.hush(); a.doc = "ht"; a.gy = 104.0 if g.ui.size.x > g.ui.size.y else 146.0; a.act = "ask"; if not await w(0.4): return
	await g.reach_out(a, "h", 0.0, 1.0, 0.6); if not ok(): return
	Snd.fx("coin", 0.0, -8.0); a.act = "give"; g.reach_out(a, "", 1.0, 0.0, 0.4); if not await w(0.7): return
	a.act = "blow"; a.odd = 0.5; Snd.duck(0.0); if not await w(1.8): return
	# она свистит. Тихо. Двери открываются сами
	var D4 := {0: 0.0, 1: 0.0, 2: 0.0, 3: 0.0}; var R := [["f10", 0], ["m11", 1], ["f17", 2], ["m07", 3]]; var A := []; for r: Array in R: A.append(man(who(r[0], "o%d" % r[1], r[0].left(1)), 6.0 + r[1] * 2, 2.3, {"face": PI, "fix": true, "still": true, "puff": false, "odd": 0.62}))
	plan("w7", A, dolly(Vector3(3.2, 1.55, 0.7), Vector3(4.0, 1.55, 0.7), Vector3(12.0, 1.35, 1.0), Vector3(12.0, 1.35, 1.0), 6.0, 1.0), {"doors": D4, "power": 0.75})
	for i in 4:
		Snd.fx("door", 0.0, -6.0); create_tween().tween_method(func(k: float): D4[i] = k, 0.0, 1.0, 0.5); to(A[i], [Vector2(6.0 + i * 2, 1.35)], 0.5, -PI / 2)
		if not await w(0.75): return
	if not await w(1.6): return
	Snd.duck(1.0); var c := man(who("vera1c", "vc", "f", v1.name), 2.0, -0.4, {"y": 0.54, "face": 0.3, "fix": true, "still": true, "puff": false}); c.p.key = "vera1"; A = [c]; for i in 4: A.append(man(Folk.random("H", g.G), 0.9 - i * 0.75, 1.5 + (i % 2) * 0.7, {"face": PI - 0.45 - 0.12 * i, "fix": true}))
	if not await dip(func(): plan("perron1", A, dolly(Vector3(4.6, 1.6, 3.9), Vector3(3.1, 1.6, 2.0), Vector3(1.6, 1.55, 0.4), Vector3(2.0, 1.78, -0.35), 5.5, 0.9))): return
	if not await w(1.8): return
	c.act = "ask"; if not await says(c.p, "fake_all", 0.8): return
	c.odd = 0.62; Snd.fx("tick"); if not await w(1.1): return
	if not await dip(func(): plan("perron4", [], still(9.0, 1.6, 2.0, 9.0, 1.2, 6.0, 1.0), {"train": -120.0}); pic("chalk0"); Snd.music("sea")): return
	if not await w(1.0): return
	pic("chalk1"); Snd.fx("chalk"); if not await w(0.35): return
	pic("chalk2"); if not await w(1.6): return
	no_pic(); var b := man(v7, 8.6, 3.2, {"face": 1.4, "fix": true, "tracks": true}); to(b, [Vector2(21.0, 4.2)], 0.9); plan("perron4", [b], still(6.2, 1.5, 2.7, 12.0, 1.2, 3.6, 0.9), {"train": -120.0}); await w(4.5)

# ================= КРУГ =================
func loop() -> void:
	Snd.music("st4"); var v7 := hero("vera7"); var b := man(v7, 8.2, 3.4, {"face": -PI / 2, "fix": true, "tracks": true}); plan("perron4", [b], leave(3.6, 0.4), {"train": -120.0}); g.ui.fade(false); Snd.fx("whistle", 0.0, -5.0)
	if not await w(1.4): return
	to(b, [Vector2(-1.2, 1.6)], 1.9, -PI / 2); if not await says(v7, "loop_stop", 2.4): return
	# та же рация, те же слова
	var f := {"k": 1.0}; plan("w7", [], dolly(Vector3(13.4, 1.55, 0.72), Vector3(11.4, 1.55, 0.72), Vector3(2.0, 1.4, 0.8), Vector3(2.0, 1.4, 0.8), 9.0, 1.05), {"power": 1.0}); tick = func(_dt: float): if randf() < 0.08: f.k = 0.2 if f.k > 0.5 else 1.0
	var st: Dictionary = g.shot.st; var flick := tick; tick = func(dt: float): flick.call(dt); st.power = f.k
	Snd.fx("radio"); if not await w(0.7): return
	if not await quote(D.t("Радио"), g.S.nights[0].radio[0], 0.8): return
	var gl := hero("gleb"); var a: Dictionary = g.man(gl, 2.84, 1.36, {"face": 0.3, "fix": true}); plan("w7", [a], still(4.3, 1.5, 0.55, 2.84, 1.4, 1.36, 0.85)); if not await w(1.0): return
	a.fix = false; if not await quote(gl, g.S.cast.gleb.intro[0], 0.8): return
	# фуражка ждёт на скамье
	if not await dip(func(): plan("perron0", [], dolly(Vector3(8.2, 1.6, 4.4), Vector3(5.9, 1.35, 5.7), Vector3(5.6, 0.6, 6.7), Vector3(5.6, 0.5, 6.72), 4.0, 0.9), {"items": [{"t": "cap", "x": 5.6, "y": 0.5, "z": 6.68, "ya": PI + 0.2}]})): return
	Snd.fx("wind"); if not await w(4.2): return
	var at := Vector3(5.6, 0.6, 6.68); await g.hand("", at, 0.0, 1.0, 0.7); if not ok(): return
	Snd.fx("paper"); g.shot.st.items = []; g.mine.what = "x"; if not await w(0.25): return
	Snd.fx("snow"); g.slide(at + Vector3(0, 0.75, -0.5), 0.0, 0.9); if not await w(0.9): return
	visor.visible = true; create_tween().tween_property(self, "vk", 1.0, 0.9).from(0.0); g.mine = {}; if not await w(1.1): return
	plan("perron0", [], dolly(Vector3(4.4, 1.6, 4.4), Vector3(2.5, 1.6, 2.0), Vector3(2.0, 1.6, 0.0), Vector3(2.0, 1.6, -0.4), 4.5, 1.0)); Snd.fx("door"); for i in 5: Snd.fx("snow", 0.6 + i * 0.6, -8.0)
	await w(4.4)
func quote(p: Variant, txt: String, hold: float) -> bool: # старая запись: те же слова, что в первую ночь
	if not ok(): return false
	g.say(p, txt); var l: Dictionary = g.line
	while ok() and is_same(g.line, l) and not l.is_empty() and not l.done: await get_tree().process_frame
	return await w(hold)

# ================= ТРЕТИЙ ВЫГОВОР =================
func fired() -> void:
	Snd.music("st4"); var N: int = clampi(g.G.night, 0, 6); var rm := "perron%d" % N
	plan(rm, [], dolly(Vector3(4.6, 1.6, 2.7), Vector3(3.2, 1.6, 2.2), Vector3(2.0, 1.7, 0.0), Vector3(2.0, 1.8, -0.4), 4.0, 0.95)); g.ui.fade(false); Snd.fx("radio")
	if not await w(0.5) or not await says(D.t("Радио") if N != 5 else {"name": g.S.staal.name, "look": "f05", "g": "f", "key": "staal", "sd": 44, "rider": false, "kind": false}, "fired_radio" if N != 5 else "fired_staal", 0.4): return
	var nw := who("me0", "nw", "m", D.t("Проводник")); nw.sd = 9; var a := man(nw, 2.25, 1.7, {"puff": false, "still": true, "face": 0.4, "fix": true}); plan(rm, [a], still(2.6, 1.55, 2.95, 2.25, 1.42, 1.7, 0.95)); if not await w(0.5): return
	a.act = "ask"; if not await w(0.4): return
	await g.reach_out(a, "x", 0.0, 1.0, 0.7); if not ok(): return
	Snd.fx("paper"); if not await w(0.12): return
	# он уже в дверях, и фуражка ему впору
	nw = who("me", "nw2", "m", D.t("Проводник")); a = man(nw, 2.0, -0.4, {"y": 0.54, "puff": false, "still": true, "face": 0.25, "fix": true, "odd": 0.0}); plan(rm, [a], still(2.35, 1.6, 2.0, 2.0, 1.75, -0.35, 0.95)); Snd.fx("door")
	var n := 2 if N < 3 else 1; var at := Vector3(2.8, 1.5, 0.06)
	for i in n:
		await g.hand("q", at, 0.75, 1.0, 0.16); if not ok(): return
		Snd.fx("knock"); g.buzz(60); await g.hand("q", at, 1.0, 0.75, 0.16); if not await w(0.3): return
	g.hand("q", at, 0.75, 0.0, 0.35); if not await w(0.9): return
	if not await says(nw, "fired_breathe", 0.2): return
	pic("mirror0"); Snd.fx("breath"); if not await w(2.0): return
	no_pic(); Snd.fx("lock"); if not await w(0.7): return
	var me := man(who("me0", "me"), 3.7, 2.1, {"face": PI + 0.3, "fix": true, "still": false}); var A := [me]; for i in 4: A.append(man(who(["m11", "f10", "m07", "f17"][i], "q%d" % i, ["m", "f", "m", "f"][i], D.t("Человек в снегу")), 5.3 + i * 0.7, 1.9 + (i % 2) * 0.75, {"puff": false, "still": true, "face": -PI / 2, "fix": true}))
	plan(rm, A, dolly(Vector3(0.9, 1.65, 3.1), Vector3(1.5, 1.6, 2.9), Vector3(4.6, 1.35, 1.9), Vector3(4.9, 1.35, 2.2), 7.0, 1.0), {"train": 0.0}); Snd.fx("whistle"); Snd.fx("steam", 0.5); train(0.0, -95.0, 7.0, false)
	if not await w(3.4): return
	var f: Dictionary = A[1]; to(f, [Vector2(4.65, 2.35)], 0.5, -1.7); f.still = false; if not await w(0.9): return
	if not await says(f.p, "fired_join", 0.5): return
	me.fix = true; create_tween().tween_method(func(v: float): me.face = v, PI + 0.3, PI / 2 + 0.2, 0.8); await w(2.4)

# ================= СТУК =================
const CROWD := ["m07", "f10", "m11", "f17", "m03", "f02", "m09", "f12"]
const CAST := {"knock": CROWD + ["me"], "fired": ["me0", "me", "m11", "f10", "m07", "f17"], "keeper": ["vera7", "me0"], "empty": ["me0", "me"], "loop": ["me0", "me", "vera1"], "fake": ["vera1", "vera1c", "me0"]}
func knock() -> void:
	if g.by_hunt: await caught(); return
	Snd.music("dread"); var N: int = g.G.night; plan("w7", [], still(13.5, 1.55, 0.72, 16.0, 1.45, 0.76, 1.0), {"power": 0.8}); g.ui.fade(false); if not await w(0.4): return
	for i in (3 if N < 3 else 2): Snd.fx("knock"); g.buzz(80); g.glitch = 0.02; if not await w(0.62): return
	var at: Vector3 = g.w3.mpt("d1", Vector3(0.68, 1.09, 0.06)); await g.hand("q", at, 0.0, 1.0, 0.5); if not ok(): return
	Snd.fx("lock"); Snd.fx("door", 0.15); g.swing("d1", 1.0, 0.8); g.hand("q", at, 1.0, 0.0, 0.4); Snd.fx("wind", 0.3); if not await w(1.4): return
	# никого, только мокрые следы
	plan("w7", [], dolly(Vector3(12.6, 1.5, 0.7), Vector3(11.0, 1.35, 0.72), Vector3(15.2, 0.3, 0.75), Vector3(12.6, 0.0, 0.75), 4.6, 1.0), {"power": 0.55}); g.w3.no_prints(); g.w3.prints.visible = true
	for i in 34:
		var r := i % 3; g.w3._print(15.6 - (i / 3) * 0.42 - r * 0.13, 0.42 + r * 0.33 + (0.07 if (i / 3) % 2 else -0.07), -PI / 2, "x", true); if i % 2 == 0: Snd.fx("snow", 0.0, -9.0, 0.8)
		if not await w(0.12): return
	if not await w(0.5): return
	var A := []; for i in 12: var lk: String = CROWD[i % 8]; A.append(man(who(lk, "c%d" % i, lk.left(1), D.t("Пассажир") if lk[0] == "m" else D.t("Пассажирка")), 9.4 - i * 0.55, 0.5 + (i % 2) * 0.42, {"face": PI / 2, "fix": true, "still": true, "puff": false, "odd": 0.0 if i == 0 else 0.55}))
	var S0 := {"power": 0.0}; plan("w7", A, dolly(Vector3(11.4, 1.55, 0.72), Vector3(10.9, 1.55, 0.72), Vector3(5.0, 1.45, 0.72), Vector3(5.0, 1.45, 0.72), 5.0, 1.0), S0)
	for p: float in [0.7, 0.0, 0.5, 0.05, 0.75]: S0.power = p; Snd.fx("flick", 0.0, -6.0); if not await w(0.13): return
	visor.visible = true; vk = 1.0; Snd.fx("crowd"); if not await w(0.7): return
	if not await says(A[0].p, "knock_in", 0.7): return
	# фуражку снимают с твоей головы
	g.hush(); to(A[0], [Vector2(10.0, 0.72)], 0.6, PI / 2); ck = {"x": 10.9, "y": 1.55, "z": 0.72, "yaw": -PI / 2, "pitch": -0.03, "roll": 0.0, "fov": 1.0}; go_b = {}; g.shot.cam = func(_q: float) -> Dictionary: return ck
	A[0].act = "knife"; visor.visible = false; if not await w(1.0): return
	tick = pulse; crowd = A.slice(1); if not await stabbed(A[0], S0): return
	bpm = 0.0; tick = Callable(); eyes(0.0, 0.0, 1.0); go_b = {}; S0.erase("gore"); crowd = []
	g.ui.fade(true); if not await w(0.5): return
	eyes(); g.ui.fade(false); Snd.music("dread")
	visor.visible = false; var cn := who("me", "cn", "m", D.t("Проводник")); cn.rider = true; var c := man(cn, 9.9, 0.72, {"face": PI / 2, "fix": true, "still": true, "puff": false, "odd": 0.35}); A[0] = c; plan("w7", A, dolly(Vector3(11.0, 1.55, 0.72), Vector3(10.8, 1.55, 0.72), Vector3(9.9, 1.5, 0.72), Vector3(9.9, 1.5, 0.72), 3.0, 0.85), {"power": 0.6}); Snd.fx("tick")
	if not await w(0.4) or not await says(cn, "knock_ticket", 0.4): return
	c.odd = 1.0; Snd.fx("bad", 0.0, -8.0); g.glitch = 0.05; if not await w(0.9): return
	# снаружи: во всех дверях и на подножке одна и та же фуражка
	A = []; for i in 7: A.append(man(who("me", "o%d" % i), 2.0 if i == 0 else 3.4 + i * 1.3, -0.4 if i == 0 else 1.0, {"y": 0.54 if i == 0 else 0.0, "face": 0.2, "fix": true, "still": true, "puff": false, "odd": 0.55}))
	plan("perron4", A, dolly(Vector3(4.4, 1.6, 3.4), Vector3(6.4, 1.7, 5.4), Vector3(3.6, 1.5, 0.6), Vector3(6.4, 1.4, 0.8), 5.0, 1.0)); Snd.fx("whistle", 0.4); await w(4.6)
# ---------- нож: удар, руки на животе, плывёт в глазах, колени, пол ----------
var ck := {}; var go_b := {}; var beat := 0.0; var bpm := 0.0; var pool: MeshInstance3D
## глаза: плывёт, темнеет по краям, веки
func eyes(swim := 0.0, tun := 0.0, lid := 0.0) -> void: for q: Array in [["swim", swim], ["tun", tun], ["lid", lid]]: g.post.set_shader_parameter(q[0], q[1])
func ez(f: Callable, a: Variant, b: Variant, s: float, tr := Tween.TRANS_SINE, e := Tween.EASE_IN_OUT) -> void: create_tween().tween_method(f, a, b, s).set_trans(tr).set_ease(e)
func cam_to(k: String, v: float, s: float, tr := Tween.TRANS_SINE, e := Tween.EASE_IN_OUT) -> void: ez(func(x: float): ck[k] = x, float(ck[k]), v, s, tr, e)
func gore_to(k: String, v: float, s: float, tr := Tween.TRANS_SINE, e := Tween.EASE_IN_OUT) -> void: ez(func(x: float): go_b[k] = x, float(go_b.get(k, 0.0)), v, s, tr, e)
func bleed_floor(at: Vector3, r: float, s: float) -> void:
	var m := ArrayMesh.new(); var V := PackedVector3Array(); var N := PackedVector3Array(); var U := PackedVector2Array(); var C := PackedColorArray(); var n := 48
	for i in n:
		for q: int in [-1, i, (i + 1) % n]:
			var a := q * TAU / n; var l := 0.0 if q < 0 else 1.0 + 0.16 * sin(a * 3.0 + 1.0) + 0.1 * sin(a * 7.0) + 0.06 * sin(a * 11.0 + 2.0); var v := Vector3(cos(a) * l, 0, sin(a) * l * 0.8); V.append(v); N.append(Vector3.UP); U.append(Vector2(v.x, v.z) * 14.0 + Vector2(0.5, 0.5)); C.append(Color(1, 1, 1))
	var A := []; A.resize(Mesh.ARRAY_MAX); A[Mesh.ARRAY_VERTEX] = V; A[Mesh.ARRAY_NORMAL] = N; A[Mesh.ARRAY_TEX_UV] = U; A[Mesh.ARRAY_COLOR] = C; m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, A)
	pool = MeshInstance3D.new(); pool.mesh = m; var q := Fig.mat(g.w3.tex("red")); q.set_shader_parameter("amb", 0.42); q.set_shader_parameter("fog", 0.0); pool.material_override = q; pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; pool.position = at; pool.scale = Vector3(0.02, 1, 0.02); g.w3.root.add_child(pool); var P := pool; ez(func(x: float): if is_instance_valid(P): P.scale = Vector3(x, 1.0, x), 0.02, r, s, Tween.TRANS_QUAD, Tween.EASE_OUT)
var crowd := []
func pulse(dt: float) -> void: # сердце: слышно, видно и чувствуется
	if bpm <= 0.0: return
	beat += dt * bpm / 60.0; if beat >= 1.0: beat -= 1.0; Snd.fx("heart", 0.0, 1.0 if bpm > 60.0 else -3.0); g.buzz(35)
## a — кто бьёт (стоит лицом к камере, камера смотрит на него вдоль −x), st — состояние плана с "power". take — после удара забирает фуражку
func stabbed(a: Dictionary, st: Dictionary, key := "caught_rest") -> bool:
	var hard: bool = D.cfg.scare; var vol := 0.0 if hard else -9.0; var p: Dictionary = a.p; st.gore = go_b; a.act = "wind"; a.grab = true; if not await w(0.42): return false
	# удар
	a.act = "stab"; var x0: float = a.x; ez(func(v: float): a.x = v, x0, float(ck.x) - 0.6, 0.1, Tween.TRANS_QUAD, Tween.EASE_IN); if not await w(0.085): return false
	Snd.music(""); Snd.fx("stab", 0.0, vol + 2.0); Snd.fx("gasp", 0.05, vol); g.buzz(260); ez(func(v: float): eyes(v * 0.8, v * 0.3, v * 0.72), 1.0, 0.0, 0.45, Tween.TRANS_QUAD, Tween.EASE_OUT) # от боли зажмурился
	cam_to("x", float(ck.x) + 0.13, 0.09, Tween.TRANS_QUAD, Tween.EASE_OUT); cam_to("roll", 0.07, 0.09); cam_to("pitch", 0.09, 0.08); if not await w(0.13): return false
	# взгляд вниз: нож в животе
	go_b.merge({"k": 1, "arm": 0, "out": 0.0, "blood": 0.0, "lit": 0.95}, true); cam_to("pitch", -1.2, 0.5, Tween.TRANS_CUBIC); cam_to("roll", -0.02, 0.6); cam_to("fov", 0.86, 0.5); 
	for i in 30: # крупную руку с ножом подставляем в тот же кадр, когда прячем правую руку фигуры
		if go_b.get("top", false): break
		if not await w(0.01): return false
	go_b.arm = 1; a.act = "lost"; gore_to("blood", 0.16, 1.1); if not await w(0.75): return false
	Snd.fx("twist", 0.0, vol - 2.0); gore_to("tw", 0.1, 0.35); g.buzz(90); ez(func(v: float): go_b.sh = Vector2(sin(v * 40.0) * 3.0, sin(v * 31.0) * 2.0) * (1.0 - v), 0.0, 1.0, 0.5); if not await w(0.75): return false
	# вытаскивает
	go_b.bl = 1; Snd.fx("pull", 0.0, vol); gore_to("out", 0.34, 0.8, Tween.TRANS_QUAD, Tween.EASE_IN); gore_to("tw", 0.0, 0.7); gore_to("blood", 0.62, 2.6, Tween.TRANS_QUAD, Tween.EASE_OUT); bpm = 104.0; Snd.music("kill"); if not await w(0.62): return false
	# руки сами хватаются за живот
	Snd.fx("breath_hurt", 0.1, vol + 1.0); gore_to("l", 1.0, 0.34, Tween.TRANS_QUAD, Tween.EASE_OUT); create_tween().tween_callback(func(): gore_to("r", 1.0, 0.32, Tween.TRANS_QUAD, Tween.EASE_OUT)).set_delay(0.09); if not await w(0.44): return false
	go_b.arm = 0; go_b.l = 1.8; go_b.r = 1.8; gore_to("l", 2.0, 0.15); gore_to("r", 2.0, 0.15); go_b.tr = 1.0; Snd.fx("cloth", 0.0, vol - 2.0); gore_to("wet", 0.95, 3.4, Tween.TRANS_QUAD, Tween.EASE_OUT); a.act = "knife"; a.grab = false; ez(func(v: float): eyes(v, v * 0.32), 0.0, 1.0, 2.2); if not await w(1.7): return false
	# поднимаем глаза: он рядом и спокоен
	a.odd = 0.0; cam_to("pitch", 0.02, 1.25, Tween.TRANS_CUBIC); cam_to("fov", 1.0, 1.2); cam_to("y", float(ck.y) - 0.12, 1.4); if not await w(1.15): return false
	visor.visible = true; vk = 1.0; a.act = "capk"; if not await w(0.65): return false
	create_tween().tween_property(self, "vk", 0.0, 0.8); Snd.fx("cloth", 0.0, vol - 6.0); if not await w(0.75): return false
	visor.visible = false; a.act = "knife"; ez(func(v: float): eyes(1.0 + v * 0.5, 0.32 + v * 0.08), 0.0, 1.0, 2.0); if not await says(p, key, 0.35): return false
	# колени подгибаются
	bpm = 78.0; cam_to("y", 0.98, 0.62, Tween.TRANS_QUAD, Tween.EASE_IN); cam_to("pitch", -0.34, 0.6); cam_to("roll", 0.12, 0.6); if not await w(0.6): return false
	Snd.fx("knees", 0.0, vol); g.buzz(140); cam_to("y", 1.03, 0.12, Tween.TRANS_QUAD, Tween.EASE_OUT); if not await w(0.14): return false
	cam_to("y", 0.96, 0.5); cam_to("pitch", 0.1, 0.7); Snd.fx("breath_hurt", 0.05, vol - 3.0, 0.9); if not await w(0.75): return false
	# и на бок
	cam_to("y", 0.17, 0.72, Tween.TRANS_CUBIC, Tween.EASE_IN); cam_to("roll", 1.34, 0.76, Tween.TRANS_CUBIC, Tween.EASE_IN); cam_to("pitch", 0.05, 0.8); cam_to("z", float(ck.z) + 0.16, 0.7); go_b.k = 0; if not await w(0.72): return false
	Snd.fx("fall", 0.0, vol + 1.0); g.buzz(320); ez(func(v: float): eyes(1.5, 0.3 + v * 0.3, v), 1.0, 0.0, 0.5)
	cam_to("y", 0.2, 0.1, Tween.TRANS_QUAD, Tween.EASE_OUT); cam_to("roll", 1.27, 0.12); gore_to("fall", 1.0, 0.3, Tween.TRANS_QUAD, Tween.EASE_OUT); if not await w(0.12): return false
	ez(func(v: float): st.power = v, float(st.power), 0.92, 1.6); cam_to("y", 0.165, 0.16, Tween.TRANS_QUAD, Tween.EASE_IN); cam_to("roll", 1.36, 0.3); bleed_floor(Vector3(float(ck.x) - 0.5, 0.008, float(ck.z) + 0.04), 0.5, 11.0); bpm = 52.0; ez(func(v: float): eyes(1.5 - v, 0.3, 0.1 * v), 0.0, 1.0, 1.5); if not await w(1.7): return false
	# уходит не спеша. Веки тяжелеют
	to(a, [Vector2(float(a.x) - 6.5, a.z)], 0.62); a.still = false; for q in crowd: to(q, [Vector2(float(q.x) - 6.5, q.z)], 0.62); q.still = false
	Snd.fx("breath_last", 0.6, vol); if not await w(1.5): return false
	for q: Array in [[0.12, 0.8, 0.55], [0.8, 0.25, 0.7], [0.25, 0.86, 0.6], [0.86, 0.45, 0.9], [0.45, 1.0, 1.3]]:
		bpm = maxf(0.0, bpm - 8.0); ez(func(v: float): eyes(0.6 + v * 0.5, 0.32 + v * 0.35, v), q[0], q[1], q[2]); if not await w(float(q[2]) + 0.12): return false
	bpm = 0.0; g.w3.root.visible = true; return await w(1.3)
func caught() -> void:
	Snd.music("dread"); var look: String = g.hunter if g.hunter != "" else "m07"; var fem: bool = look.left(1) == "f" and look != "fz" or g.S.cast.get(look, {}).get("g", "") == "f"; var st := {"power": 0.16, "beam": 1.0, "hold": "lamp"}; ck = {"x": 8.0, "y": 1.55, "z": 0.74, "yaw": -PI / 2, "pitch": -0.03, "roll": 0.0, "fov": 1.0}; go_b = {}; plan("w7", [], func(_q: float) -> Dictionary: return ck, st); g.ui.fade(false)
	for b: float in [0.0, 1.0, 0.0, 1.0, 0.0]:
		st.beam = b; Snd.fx("click", 0.0, -8.0); if not await w(0.4): return
	st.beam = 0.0; st.power = 0.02; st.hold = ""
	for i in 3: Snd.fx("empty"); if not await w(0.5 + i * 0.15): return
	# темно. Кто-то идёт по вагону и не торопится; лампа мигает — и каждый раз он ближе
	var p := who(look, "hn", "f" if fem else "m", D.t("Попутчица") if fem else D.t("Попутчик")); p.rider = true; var a := man(p, 2.4, 0.74, {"face": PI / 2, "fix": true, "still": true, "puff": false, "odd": 0.0, "act": "knife"}); go = [a]; g.shot.actors = go
	for q: Array in [[4.3, 3, 0.62, 0.5], [6.1, 3, 0.56, 0.34]]:
		for i in int(q[1]): Snd.fx("boot", 0.0, -9.0 + (float(q[0]) - 4.3) * 2.6, 0.95); if not await w(float(q[2])): return
		a.x = q[0]; st.power = 0.62; Snd.fx("flick", 0.0, -4.0); if not await w(float(q[3])): return
		st.power = 0.02
	Snd.fx("creak", 0.1, -6.0); if not await w(1.5): return
	Snd.fx("breath_near", 0.0, 1.0); if not await w(1.4): return
	a.x = 7.12; a.wide = true; st.power = 0.5; Snd.fx("flick"); Snd.fx("sting", 0.0, -3.0 if D.cfg.scare else -14.0); g.buzz(120)
	tick = pulse
	if not await stabbed(a, st): return
	eyes(0.0, 0.0, 1.0); go_b = {}; st.erase("gore")
	bpm = 0.0; var D4 := {2: 0.0}; var cn := who("me", "cn", "m", D.t("Проводник")); cn.rider = true; var c := man(cn, 7.7, 0.62, {"puff": false, "still": false}); to(c, [Vector2(9.35, 0.62)], 0.8, 0.25); var s: Array = World.seat(2); var v := Folk.random("H", g.G); v.name = D.t("Из-за двери")
	if not await dip(func(): plan("w7", [c, g.man(v, s[1].x, s[1].y, {"pose": "sit"})], still(12.4, 0.75, 0.62, 9.0, 1.3, 0.95, 0.95), {"power": 0.7, "view": 1, "amb": 0.06, "doors": D4}); eyes()): return
	Snd.music("night"); if not await w(2.0): return
	Snd.fx("lock", 0.0, -6.0); if not await w(1.5): return
	Snd.fx("lock", 0.0, -4.0); if not await says(v, "caught_who", 0.4): return
	if not await says(cn, "caught_me", 0.4): return
	Snd.fx("door"); create_tween().tween_method(func(k: float): D4[2] = k, 0.0, 1.0, 0.7); if not await w(1.0): return
	c.odd = 0.62; to(c, [Vector2(10.0, 0.8), Vector2(10.0, 1.9)], 0.6, 0.0); await w(2.0)

# ================= ПУСТОЙ ВАГОН =================
func empty() -> void:
	Snd.music("night"); var st := {"heat": 0.25, "power": 0.7}; plan("w7", [], still(2.5, 1.2, 0.3, 2.2, 0.75, 1.46, 0.9), st); g.mv = {"sdoor": 1.0}; g.ui.fade(false); if not await w(2.0): return
	st.heat = 0.0; Snd.fx("breath", 0.0, -6.0); Snd.duck(0.3); if not await w(2.0): return
	var D4 := {0: 1.0, 1: 1.0, 2: 1.0, 3: 0.0}; plan("w7", [], dolly(Vector3(5.2, 1.5, 0.66), Vector3(10.6, 1.5, 0.66), Vector3(6.2, 1.0, 2.8), Vector3(11.0, 1.0, 2.8), 7.0, 1.05), {"power": 0.6, "doors": D4, "heat": 0.0, "amb": 0.03, "view": 1})
	for i in 4: Snd.fx("tick", 0.4 + i * 1.5, -8.0)
	if not await w(6.6): return
	# твоё купе. Кто-то пробует ручки
	var my_d := {0: 0.0, 1: 0.0, 2: 0.0, 3: 0.0}; plan("w7", [], dolly(Vector3(12.0, 1.35, 3.1), Vector3(12.0, 1.35, 2.95), Vector3(12.0, 1.25, 1.5), Vector3(12.0, 1.2, 1.5), 6.0, 0.95), {"power": 0.4, "doors": my_d, "heat": 0.0})
	for i in 4:
		for j in 2: Snd.fx("lock", j * 0.16, [-20.0, -14.0, -8.0, 0.0][i], 0.9)
		if i == 3: g.buzz(120); var tw := create_tween(); for j in 6: tw.tween_method(func(k: float): my_d[3] = k, 0.0 if j % 2 == 0 else 0.03, 0.03 if j % 2 == 0 else 0.0, 0.07)
		if not await w(1.15): return
	var v := Folk.random("R", g.G); v.name = D.t("За дверью"); if not await says(v, "empty_warm", 1.2): return
	var dr := who("m03", "dr", "m", D.t("Возница")); var a := man(dr, 3.6, 2.7, {"tracks": true, "face": -2.6, "fix": true}); a.erase("trail"); var N: int = clampi(g.G.night, 0, 6)
	if not await dip(func(): plan("perron%d" % [1, 2, 3, 3, 5, 6, 6][N], [a], dolly(Vector3(5.6, 1.6, 4.8), Vector3(5.0, 1.6, 4.3), Vector3(2.8, 1.45, 1.4), Vector3(2.8, 1.45, 1.2), 7.0, 0.95)); Snd.music("sea")): return
	if not await w(1.0): return
	Snd.fx("door"); if not await says(dr, "empty_many", 2.6): return
	to(a, [Vector2(9.0, 5.2)], 0.8); await w(3.6)
