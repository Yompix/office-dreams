class_name Fig extends Node3D
## Рисованный человек с объёмом: рисунок натянут на рельеф (перед + спина), корпус поворачивается с запаздыванием, голова ведёт. Кадры: тело (4 кадра) и голова (16 кадров — речь, моргание, «чужое лицо»).
const K := 0.00187
const HEAD := {"m0": 0, "blink": 1, "a": 2, "e": 3, "i": 4, "o": 5, "u": 6, "f": 7, "s": 8, "l": 9, "k": 10, "slip": 11, "w5": 12, "w8": 13, "w10": 14, "wide": 15}
static var MAT: Shader = preload("res://shaders/mat.gdshader")
static var BODY: Shader = preload("res://shaders/body.gdshader")
static var PUFF: Shader = preload("res://shaders/puff.gdshader")
var body: MeshInstance3D
var head: MeshInstance3D
var neck: Node3D
var hm: ShaderMaterial
var bm: ShaderMaterial
## кости по порядку — имена клеток атласа (People.CELL)
const BONES := ["body", "bsit", "ua", "fa", "ua", "fa", "th", "sh", "th", "sh", "tc", "tc", "hr", "hr", "hg", "he", "he", "bag", "ht", "hp", "hc"]
var B: PackedVector4Array = []
var W := 86.0
var fem := false
var own := "stand"
var wr := [Vector3.ZERO, Vector3.ZERO] # кисти, единицы рисунка: x вправо, y вниз от лица, z вперёд
var go := 0.0 # 0 — стоит, 1 — идёт
var pt := -1.0
var ln := 0.0
var yaw := 0.0
var born := false
static var GRID := {}
var shadow: MeshInstance3D
var steps: MeshInstance3D
var puff: MultiMeshInstance3D
var look := ""
var hf := -1

static func quad(w: float, h: float) -> QuadMesh:
	var q := QuadMesh.new(); q.size = Vector2(w, h); return q

static func mat(t: Texture2D, r := Vector4(0, 0, 1, 1)) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = MAT; m.set_shader_parameter("tex", t); m.set_shader_parameter("rect", r); return m

## сетка части: прямоугольник рисунка, перед и спина; точки — от сустава
static func patch(st: SurfaceTool, r: Rect2, o: Vector2, u: float, nx: int, ny: int, uv: Rect2, bone: int, deep: float) -> void:
	for b in 2:
		var base: int = st.get_meta("n", 0)
		for y in ny + 1: for x in nx + 1: var q := Vector2(float(x) / nx, float(y) / ny); st.set_uv(uv.position + uv.size * q); st.set_uv2(Vector2(bone + b * 100, deep)); st.set_normal(Vector3(0, 0, 1)); st.add_vertex(Vector3((r.size.x * q.x - o.x) * u, (o.y - r.size.y * q.y) * u, 0))
		for y in ny: for x in nx: var i := base + y * (nx + 1) + x; for k: int in [i, i + 1, i + nx + 1, i + 1, i + nx + 2, i + nx + 1]: st.add_index(k)
		st.set_meta("n", base + (nx + 1) * (ny + 1))

static func made(k: String) -> ArrayMesh:
	if GRID.has(k): return GRID[k]
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	if k == "head": patch(st, Rect2(0, 0, 240, 290), Vector2(120, 145), K, 33, 41, Rect2(0, 0, 1, 1), 0, 110.0 * K)
	else:
		var P: Dictionary = D.PARTS; var S := Vector2(P.size[0], P.size[1])
		for i in BONES.size(): var c: Array = P.cell[BONES[i]]; var at: Array = P.at[BONES[i]]; var body := i < 2; patch(st, Rect2(0, 0, c[0], c[1]), Vector2(c[3], c[4]), K / c[2], 16 if body else 7, 30 if body else 11, Rect2(at[0] / S.x, at[1] / S.y, c[0] / S.x, c[1] / S.y), i, 110.0 * K / c[2])
	var m := st.commit(); m.custom_aabb = AABB(Vector3(-0.7, -0.4, -0.7), Vector3(1.4, 2.3, 1.6)); GRID[k] = m; return m

func shell(id: String, part: String, mk: String, par: Node3D) -> MeshInstance3D:
	var m := ShaderMaterial.new(); m.shader = BODY; m.set_shader_parameter("tex", load("res://people/%s_%s.png" % [id, part])); m.set_shader_parameter("rel", load("res://people/%s_%sn.png" % [id, part])); m.set_shader_parameter("rig", mk == "body")
	var q := MeshInstance3D.new(); q.mesh = made(mk); q.material_override = m; par.add_child(q); return q

func setup(id: String, k: float) -> void:
	look = id; scale = Vector3(k, k, k); W = D.PARTS.w.get(id, 86.0); fem = bool(D.PARTS.fem.get(id, 0)); own = D.PARTS.pose.get(id, "stand"); B.resize(BONES.size() * 3)
	body = shell(id, "b", "body", self); bm = body.material_override
	neck = Node3D.new(); add_child(neck)
	head = shell(id, "h", "head", neck); hm = head.material_override; head.position = Vector3(0, 43 * K, 0.03)
	shadow = flat("shadow", 0.62, 0.27); steps = flat("steps", 1.8, 0.3)
	puff = MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = quad(1, 1); mm.instance_count = 7
	for i in 7: mm.set_instance_transform(i, Transform3D.IDENTITY)
	puff.multimesh = mm; puff.custom_aabb = AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE); var pm := ShaderMaterial.new(); pm.shader = PUFF; puff.material_override = pm; puff.position = Vector3(0, -44 * K, 0.0); neck.add_child(puff)

func flat(t: String, w: float, h: float) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = quad(w, h); m.rotation.x = -PI / 2; m.material_override = mat(load("res://tex/%s.png" % t)); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.top_level = true; add_child(m); return m

func sync(a: Dictionary, cam: Vector3, t: float, amb: float, fog: float, gain: float, jit: float) -> void:
	var sd: float = a.get("sd", 1); var sit: bool = a.pose == "sit"; var lift: int = a.get("lift", 0)
	var dt := clampf(t - pt, 0.0, 0.1) if pt >= 0.0 else 9.0; pt = t; var mv := Vector2(a.x - position.x, a.z - position.z)
	position = Vector3(a.x, a.get("y", 0.0), a.z)
	# корпус стоит как стоял, пока на него не зайдут сбоку; голова следит за тобой
	var to := atan2(cam.x - a.x, cam.z - a.z); var still: bool = a.get("still", false)
	if not born: born = true; yaw = to + (0.0 if sit else (0.3 if int(sd) % 2 else -0.3))
	var off := wrapf(yaw - to, -PI, PI); off = clampf(off, -0.5, 0.5); if lift != 0: off *= 0.9
	if sit: # на лавке купе сидят лицом к соседу, а к тебе — вполоборота
		var u := fposmod(a.x - 5.0, 2.0); if absf(u - 0.44) < 0.05 or absf(u - 1.56) < 0.05: off = clampf(wrapf((PI / 2 if u < 1.0 else -PI / 2) - to, -PI, PI), -0.62, 0.62)
	yaw = to + off; rotation.y = yaw + (0.0 if still else sin(t * 0.33 + sd * 1.7) * 0.05)
	neck.rotation.y = lerp_angle(neck.rotation.y, -off * 0.72 + (0.0 if still else sin(t * 0.41 + sd * 3.1) * 0.07), 0.12); neck.rotation.x = 0.0 if still else sin(t * 0.9 + sd) * 0.018
	pose(a, t, dt, mv, sit, still, sd)
	neck.rotation.z = 0.0 if still else -sin(t * 0.7 + sd * 2) * 0.012
	var p: Dictionary = a.get("p", {}); var odd: float = a.get("odd", 0.0); var h := "m0"; var tick := int(t * 4.0)
	if odd > 0.0: h = "w10" if odd > 0.9 else "w8" if odd > 0.6 else "w5"
	elif p.get("slip", false): h = "slip"
	elif p.get("vis", "") != "": h = p.vis
	elif a.get("wide", false): h = "wide"
	elif a.get("shut", false) or not a.get("still", false) and (tick + int(sd) * 7) % (17 + int(sd) % 9) == 0: h = "blink"
	var i: int = HEAD[h]
	if i != hf: hf = i; hm.set_shader_parameter("rect", Vector4(i % 4 * 0.25, (i >> 2) * 0.25, 0.25, 0.25))
	var near := Vector2(cam.x - a.x, cam.z - a.z).length() < 3.0
	var sh := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if Vector2(cam.x - a.x, cam.z - a.z).length() < 1.3 else GeometryInstance3D.SHADOW_CASTING_SETTING_ON # кто стоит вплотную, не заслоняет фонарь
	if body.cast_shadow != sh: body.cast_shadow = sh; head.cast_shadow = sh
	for m: ShaderMaterial in [bm, hm]: m.set_shader_parameter("amb", amb + a.get("lit", 0.0)); m.set_shader_parameter("fog", fog); m.set_shader_parameter("gain", gain); m.set_shader_parameter("jit", jit * (0.0 if not near else 0.0035 if m == hm else 0.0012))
	shadow.visible = not sit; shadow.position = Vector3(a.x, 0.012, a.z)
	steps.visible = a.get("tracks", false); steps.position = Vector3(a.x + 1.2, 0.014, a.z + 0.05)
	for m: MeshInstance3D in [shadow, steps]: m.material_override.set_shader_parameter("amb", amb); m.material_override.set_shader_parameter("fog", fog); m.material_override.set_shader_parameter("gain", gain)
	puff.visible = a.get("puff", false); (puff.material_override as ShaderMaterial).set_shader_parameter("ph", sd * 0.77)

# ---------- суставы ----------
func put(i: int, o: Vector3, x: Vector3, y: Vector3, z: Vector3) -> void: B[i * 3] = Vector4(x.x, x.y, x.z, o.x); B[i * 3 + 1] = Vector4(y.x, y.y, y.z, o.y); B[i * 3 + 2] = Vector4(z.x, z.y, z.z, o.z)
func hide_b(i: int) -> void: put(i, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)
## кость от a к b, лицом к ref; m = −1 — зеркально
func bone(i: int, a: Vector3, b: Vector3, ref: Vector3, m := 1.0) -> void:
	var y := (a - b).normalized(); var z := (ref - y * ref.dot(y)).normalized(); put(i, a, y.cross(z) * m, y, z)
## два звена: где локоть или колено
static func mid(a: Vector3, b: Vector3, l1: float, l2: float, pole: Vector3) -> Array:
	var v := b - a; var d := clampf(v.length(), absf(l1 - l2) + 0.01, (l1 + l2) * 0.999); var n := v.normalized(); var x := (l1 * l1 - l2 * l2 + d * d) / (2 * d); var h := sqrt(maxf(0.0, l1 * l1 - x * x)); var p := (pole - n * pole.dot(n)).normalized()
	return [a + n * x + p * h, a + n * d]

func pose(a: Dictionary, t: float, dt: float, mv: Vector2, sit: bool, still: bool, sd: float) -> void:
	var L: Dictionary = D.PARTS.len; var top := 652.0 if sit else 866.0; var walk: bool = a.get("moving", false) or a.get("lift", 0) != 0
	go = move_toward(go, 1.0 if walk else 0.0, dt * 5.0); var ph: float = a.get("dist", 0.0) / 0.92 * TAU
	# шаг: опорная стопа стоит на земле и уходит назад ровно на столько, сколько прошло тело
	var ft := []; var drop := 0.0; var dir := Vector3(sin(a.get("face", yaw) - rotation.y), 0, cos(a.get("face", yaw) - rotation.y))
	if mv.length() > 0.0005 and mv.length() < 0.5: a.face = atan2(mv.x, mv.y); dir = Vector3(sin(a.face - rotation.y), 0, cos(a.face - rotation.y))
	for s in 2:
		var q := fposmod(ph / TAU + s * 0.5, 1.0); var z := (0.25 - q) * 0.92 / K if q < 0.5 else (q - 0.75) * 0.92 / K; var up := 0.0 if q < 0.5 else sin((q - 0.5) * TAU) * 52.0
		ft.append(Vector3(dir.x * z, up, dir.z * z) * go); if q < 0.5: drop = 440.0 - sqrt(440.0 * 440.0 - z * z * go)
	if still: drop = 0.0
	var br := 0.0 if still else sin(t * 1.5 + sd); var P := func(x: float, y: float, z: float) -> Vector3: return Vector3(x, top - y - drop, z) * K
	# корпус
	ln = lerpf(ln, a.get("lean", 0.0) + go * 0.035, 1.0 - exp(-dt * 6.0)); var lean := ln; var by := Vector3(0, cos(lean), sin(lean)); var bz := Vector3(0, -sin(lean), cos(lean)) * (1.0 + br * 0.03); var hip: Vector3 = P.call(0, 420, 0); var tilt := func(v: Vector3) -> Vector3: var r := v - hip; return hip + Vector3(r.x, 0, 0) + by * r.y + bz * r.z
	var on := 1 if sit else 0; put(on, tilt.call(P.call(0, 0, 0)), Vector3.RIGHT, by, bz); hide_b(1 - on)
	neck.position = tilt.call(P.call(0, 70 - br * 1.6, 0))
	# руки
	var talk: bool = str(a.get("p", {}).get("vis", "")) not in ["", "m0"]; var st: String = a.get("act", ""); var base: String = "sit" if sit else own; var hand := ["hr", "hr"]; var k := 7.0
	var w := W; var T := [Vector3(-w - 8, 402, 16), Vector3(w + 8, 402, 16)]
	match base:
		"sit": T = [Vector3(-w * 0.42, 356, 128), Vector3(w * 0.42, 356, 128)]
		"clasp": T = [Vector3(-20, 318, 84), Vector3(16, 326, 76)]
		"cross": T = [Vector3(w * 0.2, 232, 88), Vector3(-w * 0.24, 214, 74)]
	if go > 0.3 and base != "clasp" and base != "cross": for s in 2: T[s].z -= ft[s].z * (0.25 if base == "bag" and s == 1 else 0.55); T[s].y -= absf(ft[s].z) * 0.08
	elif not still and not sit and base in ["stand", "bag"]: T[0] += Vector3(sin(t * 0.8 + sd) * 3, 0, sin(t * 0.6 + sd) * 7)
	if talk and st == "": # говорит — помогает рукой
		var g := sin(t * 1.9 + sd * 2.3) * 0.5 + sin(t * 3.1 + sd) * 0.3; if sin(t * 0.55 + sd * 1.3) > -0.25: T[0] = Vector3(-w * 0.72, 262 - g * 26, 150 + g * 30); hand[0] = "he"
	match st:
		"reach": T[0] = Vector3(6 + sin(t * 9.0) * 7, 170 + sin(t * 7.0) * 8, 46); k = 9.0; if wr[0].distance_to(T[0]) < 60.0: hand[0] = "" # кисть за пазухой
		"stow": T[0] = Vector3(6, 172, 46); k = 8.0; hand[0] = a.get("doc", "hg") if wr[0].distance_to(T[0]) > 62.0 else ""
		"give": T[0] = Vector3(-14, 214, 292); hand[0] = a.get("doc", "hg"); k = 8.0
		"ask": T[0] = Vector3(-18, 236, 284); hand[0] = "he"; k = 8.0
		"none": T = [Vector3(-w * 0.95, 236, 150), Vector3(w * 0.95, 236, 150)]; hand = ["he", "he"]
		"sip": T[0] = Vector3(-16, 92 if fmod(t + sd, 7.0) < 2.2 else 262, 108); hand[0] = "hc"; k = 3.5
		"show": T = [Vector3(-46, 172, 190), Vector3(46, 172, 190)]; hand = ["he", "he"]
		"shield": T[0] = Vector3(-8, 14, 118); hand[0] = "he"; k = 11.0
		"claw": T = [Vector3(-40, 150 + sin(t * 2.1) * 10, 262), Vector3(44, 176 + sin(t * 1.7) * 10, 236)]; hand = ["he", "he"]; k = 4.0
		"bag": T[1] = Vector3(w * 0.5, 262, 190)
	for s in 2:
		var m := -1.0 if s == 0 else 1.0; if wr[s] == Vector3.ZERO: wr[s] = T[s]
		wr[s] = wr[s].lerp(T[s], 1.0 - exp(-dt * k)); var S: Vector3 = tilt.call(P.call(m * (w - 12), 92 + 30, -4)); var v: Vector3 = wr[s]; var E: Vector3 = tilt.call(P.call(v.x, v.y, v.z)); var J := mid(S, E, L.ua * K, L.fa * K, Vector3(m * 0.75, -0.75, -0.45))
		var ref := Vector3(0, 0.55, 0.84); bone(2 + s * 2, S, J[0], ref); bone(3 + s * 2, J[0], J[1], ref)
		var hi: Dictionary = {"hr": 12, "he": 16, "hg": 14, "ht": 18, "hp": 19, "hc": 20} if s == 0 else {"hr": 13, "he": 15}; var kind: String = hand[s]
		for q: String in hi: if q != kind: hide_b(hi[q])
		if kind == "hr": bone(12 + s, J[1], J[1] + (J[1] - J[0]), ref, m)
		elif kind != "": # ладонь стоит, чуть откинута; пальцы вверх
			var y := Vector3(m * 0.08, 0.94, -0.3).normalized(); if kind == "he" and st in ["ask", "none", ""]: y = Vector3(m * 0.25, 0.5, 0.8).normalized()
			var z := (Vector3(0, 0.3, 1.0) - y * y.dot(Vector3(0, 0.3, 1.0))).normalized(); if y.z > 0.5: z = (Vector3(0, 1, 0) - y * y.y).normalized()
			if kind != "he": put(hi[kind], J[1], y.cross(z), y, z)
			else: put(hi[kind], J[1], y.cross(z) * m, y, z)
	if base == "bag" and not sit: var c: Vector3 = tilt.call(P.call(wr[1].x, wr[1].y + 44, wr[1].z)); put(17, c, Vector3.RIGHT, Vector3.UP, Vector3.BACK)
	else: hide_b(17)
	# ноги; полы пальто идут за коленом
	var kilt := 0.0
	for s in 2:
		var m := -1.0 if s == 0 else 1.0; var H: Vector3 = P.call(m * 33, 418, -4); var F := Vector3(m * 37, 14 if sit else 0, 0) * K
		if sit: F = Vector3(m * 46, 6, 214) * K; H = P.call(m * 38, 402, 6)
		else: F = (Vector3(m * 37, 0, 0) + ft[s]) * K
		var J := mid(H, F, L.th * K, L.sh * K, Vector3(m * 0.12, 0.6 if sit else 0.0, 1.0)); var i := 6 + s * 2; var th := 10 + s if sit and fem else i
		for q: int in [i, 10 + s]: if q != th: hide_b(q)
		bone(th, H, J[0], Vector3(0, 0.5, 0.86)); bone(i + 1, J[0], J[1], Vector3(m * 0.12, 0.25, 1.0))
		kilt = maxf(kilt, J[0].z - H.z)
	bm.set_shader_parameter("bones", B); bm.set_shader_parameter("kilt", 0.0 if sit else kilt)

## где сейчас бумаги в протянутой руке (мир)
func palm() -> Vector3: return to_global(Vector3(B[14 * 3].w + B[16 * 3].w + B[18 * 3].w + B[19 * 3].w + B[20 * 3].w, B[14 * 3 + 1].w + B[16 * 3 + 1].w + B[18 * 3 + 1].w + B[19 * 3 + 1].w + B[20 * 3 + 1].w, B[14 * 3 + 2].w + B[16 * 3 + 2].w + B[18 * 3 + 2].w + B[19 * 3 + 2].w + B[20 * 3 + 2].w) + Vector3(0, 26 * K, 0))
