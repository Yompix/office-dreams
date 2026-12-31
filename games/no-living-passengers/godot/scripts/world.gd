class_name World extends SubViewport
## Объёмный мир: комнаты из data/world.json, лампы и фонарь — настоящий свет Godot, люди — плоские (fig.gd). Гравюрой всё делает post.gdshader поверх.
const H2 := 2.45
static var WINDOW: Shader = preload("res://shaders/window.gdshader"); static var FROST: Shader = preload("res://shaders/frost.gdshader") # держим всегда: иначе видеокарта собирает их при каждом входе в вагон
var cam: Camera3D
var root: Node3D
var beam: SpotLight3D
var held: TextureRect
var train: Node3D # заставка: поезд за табличкой
var mine: TextureRect # рука проводника: берёт и отдаёт бумаги, чай
var room := ""
var R: Dictionary
var lamps: Array = []; var fusem: ShaderMaterial; var palm := false
var mats: Array[ShaderMaterial] = []
var doors: Array = []
var movers := {} # подвижные части комнаты: дверца печки, кран, крышки, рычаг; имя → {n, t, r, p, g} (art/world.js, mv)
var heat_v := 1.5
var cabs: Array[Node3D] = []
var win: MeshInstance3D
var winm: ShaderMaterial
var snow: MultiMeshInstance3D
var figs := {}; var lazy := false; var late := {}; var t_late := 0.0
var prints: MultiMeshInstance3D # следы на снегу: каждый лежит там, где ступили, и через полминуты его заносит
var pr := []
var pr_i := 0; var pr_m := 0
var my_step := -1
const PN := 220
var props := {}
var stove: OmniLight3D; var fire: Node3D
var near_l: OmniLight3D
var time := 0.0
var speed := 1.0
var tan_h := 1.0
var tan_v := 1.0
var beam_k := 0.0; var lit_was := Vector4(-9, 0, 0, 0); var mats_n := -1
## качество: 0 — всё, 1 — чуть мельче, 2 — ещё и без тени от фонаря, 3 — самое лёгкое
var level := 0
var hi := false; var dust: MultiMeshInstance3D
func quality(n: int) -> void: # −1 — высокая: пыль в свете, сглаженные края
	hi = n < 0; Fig.HI = hi; level = n; beam.shadow_enabled = n < 2; Fig.LOD = 9.0 if hi else [4.5, 3.2, 2.2, 1.6][n]; msaa_3d = Viewport.MSAA_4X if hi else Viewport.MSAA_DISABLED; fine()
	if hi and dust == null: dust = MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = Fig.quad(2, 2); mm.instance_count = 420; dust.multimesh = mm; dust.custom_aabb = AABB(Vector3(-200, -50, -200), Vector3(400, 100, 400)); var dm := ShaderMaterial.new(); dm.shader = load("res://shaders/dust.gdshader"); dust.material_override = dm; dust.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; add_child(dust)
	if dust: dust.visible = hi
func fine() -> void:
	for h: TextureRect in [held, mine]: h.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if hi else CanvasItem.TEXTURE_FILTER_NEAREST; (h.material as ShaderMaterial).set_shader_parameter("fine", hi)
	(snow.material_override as ShaderMaterial).set_shader_parameter("fine", hi)
	if winm: winm.set_shader_parameter("fine", hi)
var steam: ColorRect; var sip := {} # {n — рисунок, q — насколько поднят, dy — опущен}
var gore: Gore; var held_n := ""; var held_k := 0.0; var held_y := 0.0; var held_l := 0.0 # что в руке, поднята ли, поворот камеры и отставание кисти

func _ready() -> void:
	own_world_3d = true; render_target_update_mode = SubViewport.UPDATE_ALWAYS; msaa_3d = Viewport.MSAA_DISABLED; canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST; handle_input_locally = false; gui_disable_input = true
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color.BLACK; env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)
	cam = Camera3D.new(); cam.near = 0.05; cam.far = 170.0; add_child(cam); cam.make_current()
	beam = SpotLight3D.new(); beam.spot_range = 15.0; beam.spot_angle = 30.0; beam.spot_angle_attenuation = 0.7; beam.spot_attenuation = 0.55; beam.shadow_enabled = true; beam.shadow_bias = 0.06; beam.position = Vector3(0.22, -0.22, 0.05); cam.add_child(beam); near_l = OmniLight3D.new(); near_l.omni_range = 5.0; near_l.omni_attenuation = 0.6; near_l.position = Vector3(-0.4, 0.1, 0.0); cam.add_child(near_l)
	root = Node3D.new(); add_child(root)
	snow = MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = Fig.quad(2, 2); mm.instance_count = 760
	for i in 320: mm.set_instance_transform(i, Transform3D.IDENTITY)
	snow.multimesh = mm; snow.custom_aabb = AABB(Vector3(-200, -50, -200), Vector3(400, 100, 400)); var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/snow.gdshader"); snow.material_override = sm; add_child(snow)
	prints = MultiMeshInstance3D.new(); var pm := MultiMesh.new(); pm.transform_format = MultiMesh.TRANSFORM_3D; pm.mesh = Fig.quad(0.115, 0.29); pm.instance_count = PN; prints.multimesh = pm; prints.material_override = Fig.mat(tex("print")); prints.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; prints.custom_aabb = AABB(Vector3(-20, -1, -5), Vector3(70, 3, 30)); add_child(prints); no_prints()
	var cl := CanvasLayer.new(); add_child(cl); held = TextureRect.new(); held.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; held.stretch_mode = TextureRect.STRETCH_SCALE; var hm := ShaderMaterial.new(); hm.shader = load("res://shaders/held.gdshader"); held.material = hm; held.visible = false; cl.add_child(held); mine = held.duplicate(); cl.add_child(mine)

func tex(n: String) -> Texture2D: return Fig.img("res://tex/%s.png" % n)

func hand(n: String) -> Texture2D: return tex(n + "_h" if hi else n) # рука крупно: для высокой графики свой рисунок
func load_room(id: String) -> void:
	if id == room: return
	lit_was.x = -9.0; room = id; R = D.W.rooms[id]; for c in root.get_children(): c.queue_free()
	lamps.clear(); mats.clear(); doors.clear(); cabs.clear(); figs.clear(); movers.clear(); props.clear(); win = null; stove = null
	train = null; for t: String in R.s: _mesh(R.s[t], t)
	for l in R.lights:
		var o := OmniLight3D.new(); o.position = Vector3(l[0], l[1], l[2]); o.omni_range = l[3] * 1.35; o.omni_attenuation = 0.35; root.add_child(o); lamps.append(o)
	if id == "w7":
		stove = OmniLight3D.new(); stove.position = Vector3(2.2, 0.8, 1.22); stove.omni_range = 3.6; root.add_child(stove); fire = Solid.prop("fire", mats); fire.position = Vector3(2.19, 0.485, 1.503); fire.rotation.y = PI; root.add_child(fire)
		for d in R.doors: doors.append(_door(d))
	if R.win.size() > 0: _windows()
	if id == "sea": # вода: ровный лист, волны и пена — в шейдере
		var w := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(170, 58); w.mesh = pm; w.position = Vector3(6, 0.015, 35.4); var wm := ShaderMaterial.new(); wm.shader = load("res://shaders/sea.gdshader"); w.material_override = wm; root.add_child(w)
	frost = null; if id == "w7": _frost()
	hard = float(R.get("hard", 0.0)); var sk: Dictionary = R.get("sky", {}); snow.multimesh.visible_instance_count = int(320 * float(sk.get("n", 1))); var snm: ShaderMaterial = snow.material_override; snm.set_shader_parameter("speed", sk.get("v", 1.0)); snm.set_shader_parameter("wind", sk.get("sl", 0.7)); var dr: Array = sk.get("dry", [-9, -9]); snm.set_shader_parameter("dry", Vector2(dr[0], dr[1]))
	snow.visible = bool(R.out) and snow.multimesh.visible_instance_count != 0; prints.visible = bool(R.out) or id == pr_room
	if R.out and id != pr_room: pr_room = id; no_prints() # заглянули в вагон и вернулись: следы на месте

## сетка комнаты (Solid распаковывает); «~train» — всё, что едет вместе с поездом на заставке, «~c0…3» — нутро купе
func _mesh(ref: Array, t: String) -> void:
	var mi := Solid.piece(t, ref, mats)
	if t.contains("~c"):   # нутро купе: за закрытой дверью его не видно, и рисовать незачем
		var i := int(t.get_slice("~c", 1)); while cabs.size() <= i: var n := Node3D.new(); root.add_child(n); cabs.append(n)
		cabs[i].add_child(mi)
	elif t.contains("~m"):
		var nm := t.trim_suffix("!").trim_suffix("^").get_slice("~m", 1)
		if not movers.has(nm): var q: Dictionary = R.mv[nm]; var a: Array = q.t; var b := Transform3D(Vector3(a[0], a[1], a[2]), Vector3(a[3], a[4], a[5]), Vector3(a[6], a[7], a[8]), Vector3(a[9], a[10], a[11])); var n := Node3D.new(); root.add_child(n); movers[nm] = {"n": n, "t": b, "r": Vector3(q.r[0], q.r[1], q.r[2]), "p": Vector3(q.p[0], q.p[1], q.p[2]), "g": bool(q.g)}; mover(nm, 0.0)
		movers[nm].n.add_child(mi); mi.transform = (movers[nm].t as Transform3D).affine_inverse()
	elif t.contains("~"):
		if train == null or not is_instance_valid(train):
			train = Node3D.new(); root.add_child(train); for i in (5 if room == "splash" else 0): var o := OmniLight3D.new(); o.position = Vector3(-17 + i * 8.5, 1.7, 3.9); o.omni_range = 6.5; o.omni_attenuation = 0.4; o.light_energy = 2.6; train.add_child(o)
		train.add_child(mi)
	else: root.add_child(mi)
	if t == "fuse": fusem = mi.material_override; palm = false

## часть на доле пути k: 0 — закрыто, 1 — открыто
## стрелка часов: h — часовая, m — минутная (шагает раз в полминуты, как вокзальная), s — секундная: щёлкает и чуть отыгрывает назад
var now := 82620.0; var sec_i := -1
func hand_k(c: String) -> float:
	var t := now if tick_real < 0.0 else tick_real; var f := t - floorf(t); var kick := 0.35 * exp(-f * 22.0) * sin(f * 60.0) if f < 0.25 else 0.0
	return fposmod(now / 43200.0, 1.0) if c == "h" else fposmod((now if tick_real >= 0.0 else floorf(now / 30.0) * 30.0) / 3600.0, 1.0) if c == "m" else fposmod(floorf(t) + kick, 60.0) / 60.0
var tick_real := -1.0 # в поезде ночь идёт быстрее: минутная стрелка по времени игры, секундная — по настоящему
func clock_at() -> Array: return movers.keys().filter(func(n): return n.begins_with("cks")).map(func(n): return (movers[n].n as Node3D).global_position)
func mover(n: String, k: float) -> void:
	var m: Dictionary = movers[n]; m.k = k; var b := Basis.from_euler(m.r * k); if m.g: b = b.scaled(Vector3(1, maxf(k, 0.001), 1)); m.n.visible = k > 0.01
	(m.n as Node3D).transform = (m.t as Transform3D) * Transform3D(b, m.p * k)
func mpt(n: String, v: Vector3) -> Vector3: return (movers[n].n as Node3D).transform * v # где сейчас точка этой части
## горсть искр, снега или угольной пыли
func burst(at: Vector3, tx: String, glow: bool, dir: Vector3, n := 24, sz := 0.014) -> void:
	var c := CPUParticles3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(0.005, 0.02, 0.005) if glow else Vector3.ONE * sz; c.mesh = bm; c.particle_flag_align_y = glow; var m := Fig.mat(tex(tx)); mats.append(m); c.material_override = m; c.color = Color(0, 1, 0) if glow else Color(1, 1, 1); c.amount = n; c.one_shot = true; c.explosiveness = 0.85; c.lifetime = 0.8; c.direction = dir; c.spread = 38.0; c.initial_velocity_min = 0.5; c.initial_velocity_max = 1.5; c.gravity = Vector3(0, 0.6 if glow else -4.0, 0); c.scale_amount_min = 0.4; c.scale_amount_max = 1.3; c.angular_velocity_max = 0.0 if glow else 300.0; c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(c); c.position = at; c.emitting = true
	await get_tree().create_timer(1.2, false).timeout
	mats.erase(m); if is_instance_valid(c): c.queue_free()

# ---------- следы ----------
var pr_room := ""
const PM := 80 # столько последних следов проводника; остальные места — для чужих
func no_prints() -> void: pr.clear(); pr.resize(PN); pr_i = 0; pr_m = 0; my_step = -1; for i in PN: prints.multimesh.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3.ZERO))
var hard := 0.0 # до этой глубины под ногами камень или доски: следов нет
func _print(x: float, z: float, ya: float, key: String, hold := false, big := 1.0) -> void:
	if z < hard: return
	var i := PM + pr_i; if key == "me": i = pr_m; pr_m = (pr_m + 1) % PM
	else: pr_i = (pr_i + 1) % (PN - PM)
	pr[i] = {"x": x, "z": z, "ya": ya, "key": key, "t": INF if hold else time, "k": -1.0, "b": big}
## живой оставляет след там, где стопа коснулась снега; кто пришёл раньше тебя, стоит в конце своей цепочки
func _trail(a: Dictionary, f: Fig) -> void:
	var n := int(floor(float(a.get("dist", 0.0)) / 0.46 + 0.001)); var kx := cos(f.rotation.y); var kz := -sin(f.rotation.y)
	if a.get("trail", -1) < 0:
		a.trail = n; var bend := 0.05 + 0.03 * (int(a.get("sd", 1)) % 4)
		for i in 7: var d := i * 0.44; _print(a.x + d, a.z + (0.085 if i % 2 else -0.085) + bend * d * d * 0.5, -PI / 2 - bend * d, a.key, true)
	elif n > a.trail and a.get("moving", false):
		for q in pr: if q != null and q.key == a.key and q.t == INF: q.t = time
		a.trail = n; var s := -1.0 if n % 2 == 0 else 1.0; var fa: float = a.get("face", f.rotation.y); _print(a.x + sin(fa) * 0.23 + kx * 0.075 * s, a.z + cos(fa) * 0.23 + kz * 0.075 * s, fa, a.key)
func _prints(st: Dictionary, amb: float, gain: float) -> void:
	var me: Array = st.get("me", [])
	if me.size() > 0:
		var n := int(me[3] / 0.72)
		if my_step >= 0 and n > my_step: var s := -1.0 if n % 2 else 1.0; _print(me[0] + cos(me[2]) * 0.1 * s, me[1] - sin(me[2]) * 0.1 * s, me[2], "me")
		my_step = n
	for i in PN:
		var q: Variant = pr[i]; if q == null: continue
		var k := clampf(1.0 - (time - q.t - 24.0) / 12.0, 0.0, 1.0) if q.t != INF else 1.0; if k == q.k: continue
		q.k = k; prints.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, q.ya + PI) * Basis(Vector3.RIGHT, -PI / 2) * Basis.from_scale(Vector3.ONE * k * float(q.get("b", 1.0))), Vector3(q.x, (0.012 if R.out else 0.03) + i * 0.00002, q.z)))
		if k <= 0.0: pr[i] = null
	var m: ShaderMaterial = prints.material_override; m.set_shader_parameter("amb", amb); m.set_shader_parameter("fog", R.fog); m.set_shader_parameter("gain", gain)

func _windows() -> void:
	var m := ArrayMesh.new(); var P := PackedVector3Array()
	for w in R.win:
		var x: float = w[0]; var z: float = w[4] + signf(float(w[4]) - float(w[1])) * 0.3; var y: float = w[3]; var A := Vector3(x - 1.1, y - 0.3, z); var B := Vector3(x + 1.1, y + 1.4, z) # чуть за рамой: между стеклом и лесом помещается лицо снаружи
		P.append_array([A, Vector3(B.x, A.y, z), B, A, B, Vector3(A.x, B.y, z)])
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = P; m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); win = MeshInstance3D.new(); win.mesh = m; winm = ShaderMaterial.new(); winm.shader = WINDOW; winm.set_shader_parameter("fine", hi); win.material_override = winm; win.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(win)

## иней на стёклах коридора и на зеркале: перья от краёв к середине; где провели ладонью, чисто, через полминуты затягивает
var frost: ShaderMaterial; var rubs: PackedVector4Array = []; var rub_i := 0
func _frost() -> void:
	rubs = []; rubs.resize(32); rubs.fill(Vector4(0, -9, 0, -99)); rub_i = 0; frost = ShaderMaterial.new(); frost.shader = FROST; frost.set_shader_parameter("rubs", rubs); frost.set_shader_parameter("tex", tex("rime"))
	var P := PackedVector3Array(); var U := PackedVector2Array(); var C := PackedColorArray()
	var q := func(c: Vector3, w: float, h: float, d: float, o: float):
		for v: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, 1), Vector2(-1, 1)]: P.append(c + Vector3(v.x * w, v.y * h, 0)); U.append(v); C.append(Color(d, o, 0))
	for w in R.win: if w[1] < 0.5 and w[2] > 0: q.call(Vector3(w[0], w[3] + 0.53, w[4] + 0.004), 0.55, 0.47, 0.95 if absf(w[0] - 11.2) < 0.1 else 0.5, 0.0)
	q.call(Vector3(13.71, 1.6, 1.483), 0.255, 0.38, 0.85, 1.0)
	var a := []; a.resize(Mesh.ARRAY_MAX); a[Mesh.ARRAY_VERTEX] = P; a[Mesh.ARRAY_TEX_UV] = U; a[Mesh.ARRAY_COLOR] = C; var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); var mi := MeshInstance3D.new(); mi.mesh = m; mi.material_override = frost; mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; root.add_child(mi)
## ладони на инее: пятно дыхания, а в нём чистый след. fg — сколько пальцев, side — какая рука
var pw_h: PackedVector4Array = [Vector4(), Vector4(), Vector4(), Vector4()]; var pw_i := 0
func hands_clr() -> void: pw_h.fill(Vector4(0, -9, -99, 5)); pw_i = 0; if frost: frost.set_shader_parameter("hn", 0)
func hand_at(x: float, y: float, fg: int, side: float) -> void:
	if frost == null: return
	pw_h[pw_i] = Vector4(x, y, time, fg * side); pw_i = (pw_i + 1) % 4; frost.set_shader_parameter("hands", pw_h); frost.set_shader_parameter("hn", 4)
## полустанок за окном: k — насколько виден, x — сколько проехали
func halt(k: float, x: float, e := 0.0, tl := 0.0) -> void: if winm: winm.set_shader_parameter("halt", k); winm.set_shader_parameter("hx", x); winm.set_shader_parameter("he", e); winm.set_shader_parameter("ht", tl)
func unfrost(at: Vector3) -> void:
	if frost == null: return
	var l := rubs[(rub_i + 31) % 32]; if time - l.w < 1.0 and Vector2(l.x - at.x, l.y - at.y).length() < 0.02: return
	rubs[rub_i] = Vector4(at.x, at.y, at.z, time); rub_i = (rub_i + 1) % 32; frost.set_shader_parameter("rubs", rubs)

## дверь купе: настоящая створка с обвязкой, стеклом и номером; замок навешивается со стороны коридора
func _door(d: Dictionary) -> Dictionary:
	var n := Solid.prop(d.t, mats); n.position = Vector3(d.x, 0, d.z); root.add_child(n)
	var b := Solid.prop("lock", mats); b.position = Vector3(-0.4, 1.0, -0.066); b.rotation.y = PI; n.add_child(b)
	return {"n": n, "x": d.x, "box": b}

## st: room, actors, items, doors, locked, power, beam, hold, step, amb, gain, heat, out_speed
var hold := false # экран закрыт, идёт заготовка (game.gd prep): комнату и людей пока не собираем
func room_tex(id: String) -> Array: return D.W.rooms[id].s.keys().map(func(k): return "res://tex/%s.png" % k.trim_suffix("!").trim_suffix("^").get_slice("~", 0))
func sync(st: Dictionary, dt: float) -> void:
	if hold: return
	t_late += dt; if late.size() and Fig.Q.is_empty() and Fig.RUN.is_empty(): late.clear()
	load_room(st.room); time += dt; var pw: float = st.get("power", 1.0); var amb: float = (R.amb + st.get("amb", 0.0)) * (0.4 + 0.6 * pw); var out := bool(R.out); var fixed := out or room == "loco"; var gain: float = st.get("gain", 1.0)
	var see: float = 0.24 * pw * pw if not out and R.amb > 0.055 else 0.0 # при свете люди в вагоне не сливаются с тёмной стеной; мигнуло — снова тени
	for i in lamps.size():
		var o: OmniLight3D = lamps[i]; var fl := 1.0 + 0.007 * sin(time * 2.3 + o.position.x * 3.0) # сильнее нельзя: от каждого колебания шевелится штрих на стенах
		if room == "w7" and i == 6 and fmod(time, 11.0) < 0.35 and D.cfg.jit: fl *= 0.35 + 0.6 * randf()
		if out and i == int(R.get("fire", -1)): fl = 1.25 + 0.3 * sin(time * 11.0) * sin(time * 7.3) + 0.12 * randf()
		o.light_energy = (1.0 if out else 3.2 if room == "loco" else 0.95) * (1.0 if fixed else pw) * fl
	if dust and hi: dust.visible = not out
	if room == "w7" and fusem and palm != bool(st.get("palm", false)): palm = not palm; fusem.set_shader_parameter("tex", tex("fuse2" if palm else "fuse"))
	heat_v = lerpf(heat_v, st.get("heat", 1.5), minf(1.0, dt * 5.0)); for n: String in movers: var k: float = st.get("mv", {}).get(n, 0.0) if not n.begins_with("ck") else hand_k(n[2]); if k != movers[n].k: mover(n, k)
	if stove: stove.light_energy = clampf(heat_v, 0.0, 1.6) * (0.85 + 0.09 * sin(time * 13.0) + 0.06 * sin(time * 7.3))
	if stove: # огонь виден: чем меньше жара, тем он ниже; погасла печка — темно
		var ht := clampf(heat_v, 0.0, 1.6) / 1.6; fire.visible = ht > 0.01; fire.scale = Vector3(1.0, (0.3 + 0.7 * ht) * (1.0 + 0.09 * sin(time * 11.0) + 0.07 * sin(time * 6.1)), 0.6)
	if out and room != "splash" and is_instance_valid(train): train.position.x = st.get("train", 0.0); train.visible = train.position.x > -90.0
	if room == "splash" and is_instance_valid(train): train.position.x = st.get("train", -60.0); train.visible = absf(train.position.x) < 45.0; lamps[0].light_energy = 1.5 * float(st.get("near", 0.0))
	var lt := Vector4(amb, R.fog, gain, clampf(pw * 1.6, 0.12, 1.0)); if not lt.is_equal_approx(lit_was) or mats.size() != mats_n: # сотня красок трогается, только когда свет изменился
		lit_was = lt; mats_n = mats.size(); for m in mats: m.set_shader_parameter("amb", amb); m.set_shader_parameter("fog", R.fog); m.set_shader_parameter("gain", gain * (lt.w if m.get_meta("lamp", false) else 1.0)) # щиток выбило: плафоны не светят
	if frost: frost.set_shader_parameter("now", time); frost.set_shader_parameter("pw", pw); frost.set_shader_parameter("view", int(st.get("view", 0)))
	if winm and win: winm.set_shader_parameter("speed", st.get("speed", 1.0)); winm.set_shader_parameter("view", int(st.get("view", 0)))
	near_l.light_energy = 0.85 * float(st.get("near", 1.0)) if out else 0.0  # на перроне у проводника свой огонёк: лица рядом видно
	beam_k = lerpf(beam_k, st.get("beam", 0.0), minf(1.0, dt * 18.0)); beam.visible = beam_k > 0.02; beam.light_energy = beam_k * (11.0 if room == "w5" else 9.0) * (1.0 if randf() > 0.015 else 0.4)
	beam.rotation.x = 0.02 + sin(time * 1.3) * 0.008; beam.rotation.y = 0.03 + sin(time * 0.9) * 0.01
	for i in doors.size(): var k: float = st.get("doors", {}).get(i, 0.0); doors[i].n.position.x = doors[i].x + k * 0.8; doors[i].box.visible = bool(st.get("locked", [0, 0, 0, 0])[i]); if i < cabs.size(): cabs[i].visible = k > 0.004 or cam.global_position.z > 1.45
	var seen := {}; var cp := cam.global_position; Fig.fwd = -cam.global_transform.basis.z
	for a: Dictionary in st.get("actors", []):
		var k: String = a.key; seen[k] = 1; var f: Fig = figs.get(k)
		if f == null and lazy and not Fig.ready(a.look): # появился посреди игры, а рисунки ещё не распакованы: покажется через несколько кадров, зато игра не замрёт
			if not late.has(k): late[k] = t_late; Fig.want([a.look])
			if t_late - late[k] < 0.7: continue
		if f == null: f = Fig.new(); root.add_child(f); f.setup(a.look, a.get("size", 1.0)); figs[k] = f
		f.sync(a, cp, time, amb + (0.2 if out else 0.03 + see), R.fog * (1.0 - see), gain * (1.3 if out else 0.84 + see * 1.6), float(D.cfg.jit)); if out and a.get("tracks", false): _trail(a, f)
	if prints.visible: _prints(st, amb, gain)
	for k in figs.keys(): if not seen.has(k): figs[k].queue_free(); figs.erase(k)
	seen.clear()
	for it: Dictionary in st.get("items", []):
		var k: String = it.id if it.has("id") else "%s_%.1f_%.1f" % [it.t, it.x, it.z]; seen[k] = 1; var m: Node3D = props.get(k)
		if m == null: var ms: Array[ShaderMaterial] = []; m = Solid.prop(it.t, ms); for q in ms: q.set_shader_parameter("amb", 1.3 if it.t == "mark" else 0.6)
		if m.get_parent() == null: root.add_child(m); props[k] = m; m.rotation.y = it.ya if it.has("ya") else 0.0 if it.t == "mark" else PI + sin(it.x * 7.0 + it.z * 3.0) * 0.55   # вещь лежит, как упала, и не вертится за игроком
		if it.t == "mark": m.position = Vector3(it.x, it.y + 0.13 + sin(time * 2.0 + it.x) * 0.02, it.z); m.rotation.y = time * 0.9
		else: m.position = Vector3(it.x, 0.004 if it.y < 0.2 else it.y - 0.02, it.z)   # y в game.gd — чуть выше опоры: пол 0,05, стол 0,8
	for k in props.keys(): if not seen.has(k): props[k].queue_free(); props.erase(k)
	var mn: Dictionary = st.get("mine", {}); mine.visible = false
	if not mn.is_empty() and (mn.key == "" or figs.has(mn.key)):
		var tf: bool = mn.live and mn.key != ""; var q := project((figs[mn.key] as Fig).palm() if tf else mn.at); if tf: mn.at = (figs[mn.key] as Fig).palm()
		if q.z > 0: # кончики пальцев приходят точно к чужой руке; рукав уходит за край кадра, а не обрывается в воздухе
			var s := Vector2(size); var u := s.y / 2.0 / (tan_v * q.z) * Fig.K * 1.12 / 1.3; var e: float = mn.k; var hit := Vector2(q.x, q.y) * s; var sl := Vector2(540, 520).rotated(minf(0.0, mn.get("r", 0.0))); u = maxf(u, minf((s.x - hit.x) / sl.x, (s.y - hit.y) / maxf(sl.y, 1.0)) * (1.12 if mn.get("r", 0.0) < 0.0 else 1.0)); var an := Vector2(66, 118) if mn.what in ["s", "s0"] else Vector2(120, 150); var off := Vector2(s.x * 0.12, s.y - hit.y + 160 * u) * (1.0 - e); mine.visible = true; mine.texture = tex("grab" + ("_" + mn.what if mn.what != "" else ""))
			mine.size = mine.texture.get_size() * u; mine.pivot_offset = an * u; mine.rotation = mn.get("r", 0.0); mine.position = hit - an * u + off; mine.position.x = maxf(mine.position.x, 4.0 - (0.0 if mn.what in ["s", "s0", "x"] else 55.0) * u) # чужая рука ушла за край — нашу и бумагу всё равно видно
	var gb: Dictionary = st.get("gore", {})
	if not gb.is_empty() and gore == null: gore = Gore.new(); held.get_parent().add_child(gore)
	if gore: gore.sync(gb, Vector2(size), size.y / 2.0 / tan_v, cam.rotation.x, cam.rotation.z, float(gb.get("lit", 1.0)), time)
	if gore and gb.is_empty(): gore.queue_free(); gore = null # картинки большие: держим в памяти только на время сцены
	if not sip.is_empty(): # пьёт сам: от «стакан в руке» (q = 0) до губ (q = 1), точка схода листа (0.8, 0.2) едет к середине экрана
		var s := Vector2(size); var u := minf(s.x, s.y) * 0.41; var q: float = sip.q; var v0 := Vector2(s.x * (0.45 if s.x > s.y else 0.36) + 0.5 * u, s.y * (1.0 - float(st.get("lift", 0.0))) - 1.65 * u); var v := v0.lerp(s / 2.0, q) + Vector2(0, (float(sip.get("dy", 0.0)) - (0.5 * q if s.x > s.y else 0.0)) * u + sin(time * 1.5) * 0.004 * s.y)
		held.visible = true; held.texture = hand(sip.n); held.size = Vector2(2.5, 2.6) * u; held.position = v - Vector2(0.8, 0.2) * u; held_n = "tea"; held_k = 1.0; (held.material as ShaderMaterial).set_shader_parameter("lit", 0.8 if pw > 0.5 else 0.5)
		if steam == null: steam = ColorRect.new(); var sm := ShaderMaterial.new(); sm.shader = load("res://shaders/steam.gdshader"); steam.material = sm; held.get_parent().add_child(steam)
		var gy := lerpf(1.02, 0.72, q) # край стакана на листе
		steam.size = Vector2(1.5, 1.5) * u; steam.position = v + Vector2(lerpf(0.1, 0.0, q), gy) * u - Vector2(0.75, 1.42) * u; var sk := steam.material as ShaderMaterial; var st0: float = sk.get_shader_parameter("k") if sk.get_shader_parameter("k") != null else 0.0; sk.set_shader_parameter("k", move_toward(st0, float(sip.get("st", 0.0)), dt * 1.6)); var bl0: float = sk.get_shader_parameter("blow") if sk.get_shader_parameter("blow") != null else 0.0; sk.set_shader_parameter("blow", move_toward(bl0, float(sip.get("bl", 0.0)), dt * 2.5)); return
	if steam: steam.queue_free(); steam = null
	var h: String = st.get("hold", ""); held.visible = h != ""; if h != held_n: held_n = h; held_k = 0.0
	held_k = minf(1.0, held_k + dt * 3.5); var cy := cam.rotation.y; held_l = lerpf(held_l, clampf(wrapf(cy - held_y, -PI, PI) / maxf(dt, 0.001) * 0.03, -0.06, 0.06), minf(1.0, dt * 9.0)); held_y = cy # рука поднимается снизу и чуть отстаёт от поворота
	if h != "":
		var lm := h != "tea"; var s := Vector2(size); var hn := "htea" if not lm else "hlamp" if s.x > s.y else "hlampp"; held.texture = hand(hn); var u := minf(s.x, s.y) * 0.41; var wh: Array = D.W.tex[hn]; var b := sin(float(st.get("step", 0.0)) * 4.36) * 0.012 * s.y; var land := s.x > s.y
		held.size = Vector2(wh[0], wh[1]) * u; held.position = Vector2(s.x * (-float(st.get("side", 0.0)) + (0.5 if lm else 0.45) if land else 0.45 if lm else 0.36) + b + held_l * s.x, s.y * (1.0 - st.get("lift", 0.0)) - u * ((1.35 if land else 1.3) if lm else 1.2) + absf(b) + sin(time * 1.5) * 0.004 * s.y + pow(1.0 - held_k, 2.0) * held.size.y * 0.8); (held.material as ShaderMaterial).set_shader_parameter("lit", 1.0 if beam_k > 0.3 or pw > 0.5 else 0.5)

## fov — по короткой стороне экрана; ox, oy — куда на экране (–1..1) поставить точку на расстоянии d
func aim(c: Dictionary) -> void:
	var land := size.x > size.y; Fig.wide = land; cam.keep_aspect = Camera3D.KEEP_HEIGHT if land else Camera3D.KEEP_WIDTH; cam.fov = rad_to_deg(c.fov); var t := tan(c.fov / 2.0); var asp := float(size.x) / size.y
	tan_v = t if land else t / asp; tan_h = t * asp if land else t
	cam.position = Vector3(c.x, c.y, c.z); cam.rotation = Vector3(c.pitch, c.yaw + PI, c.get("roll", 0.0)); var d: float = c.get("d", 1.0); cam.h_offset = -c.get("ox", 0.0) * d * tan_h; cam.v_offset = -c.get("oy", 0.0) * d * tan_v

func project(p: Vector3) -> Vector3:  # доли экрана и расстояние; z < 0 — за спиной
	var q := cam.global_transform.affine_inverse() * p
	if q.z > -0.08: return Vector3(0, 0, -1)
	var s := cam.unproject_position(p); return Vector3(s.x / size.x, s.y / size.y, -q.z)

static func seat(i: int) -> Array: return [Vector2(5 + i * 2 + 0.44, 2.75), Vector2(5 + i * 2 + 1.56, 2.75)]
