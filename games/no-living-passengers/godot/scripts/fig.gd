class_name Fig extends Node3D
## Рисованный человек с объёмом: рисунок натянут на рельеф (перед + спина), корпус поворачивается с запаздыванием, голова ведёт. Кадры: тело (4 кадра) и голова (16 кадров — речь, моргание, «чужое лицо»).
const K := 0.00187
const KS := Vector2(688, 416) # размер листа со спиной (art/bake.js back)
const HEAD := {"m0": 0, "blink": 1, "a": 2, "e": 3, "i": 4, "o": 5, "u": 6, "f": 7, "s": 8, "l": 9, "k": 10, "slip": 11, "w5": 12, "w8": 13, "w10": 14, "wide": 15}
static var MAT: Shader = preload("res://shaders/mat.gdshader")
static var BODY: Shader = preload("res://shaders/body.gdshader")
static var PUFF: Shader = preload("res://shaders/puff.gdshader"); static var PUFF_HI: Shader = preload("res://shaders/puff_hi.gdshader"); static var HI := false
var body: MeshInstance3D
var head: MeshInstance3D
var neck: Node3D
var hm: ShaderMaterial
var bm: ShaderMaterial
## кости по порядку — имена клеток атласа (People.CELL)
const FREE := ["claw", "cap", "show", "none", "wind", "stab", "lost", "capk", "knife"] # обе руки заняты делом: портфеля в них нет
const BONES := ["body", "bsit", "ua", "fa", "ua", "fa", "th", "sh", "th", "sh", "tc", "tc", "hr", "hr", "hg", "he", "he", "bag", "ht", "hp", "hc", "hk", "hk", "hb", "hb", "ho", "ho", "hf"]
var B: PackedVector4Array = []
var W := 86.0
var SY := 134.0 # высота плечевого сустава: у длиннолицых плечи ниже
var fem := false
var own := "stand"
var wr := [Vector3.ZERO, Vector3.ZERO] # кисти, единицы рисунка: x вправо, y вниз от лица, z вперёд
var go := 0.0 # 0 — стоит, 1 — идёт
var pt := -1.0
var ln := 0.0
var yaw := 0.0
var ca := 0.0 # где глаза проводника: угол от корпуса
var born := false
static var GRID := {}
static var wide := false # экран лежит: руки протягивают выше, чтобы их не закрыло окно речи
var shadow: MeshInstance3D
var tn := 0.0 # переступает на месте, пока поворачивается
var sp := 0.0
var trail := -1 # номер последнего шага: след остаётся в снегу, рисует его World
var puff: MultiMeshInstance3D
var look := ""
var hf := -1
var say_t := 0.0 # сколько ещё держать жест после последнего звука
var gw := 0.0 # вес жеста: 0 — рука опущена, 1 — помогает говорить
static var LOD := 4.5; static var fwd := Vector3(0, 0, 1) # с какого расстояния человек рисуется грубее; куда смотрит камера
var cast: Array[MeshInstance3D] = []; var rough := false; var posed := false; var lit_was := Vector4(-9, 0, 0, 0)
var fk := [-1.0, -1.0] # 0 — кисть продолжает предплечье, 1 — лежит на другой руке; переходит плавно
var pl := [Vector3.ZERO, Vector3.ZERO] # куда смотрит локоть: переезжает плавно, а не щёлкает

## рисунки людей и вещей держим под рукой: без этого при каждом входе в вагон они распаковывались заново, и игра замирала. На телефоне памяти меньше, держим только недавних.
## Человек — 6 рисунков (около 14 МБ), на перроне до 15 человек: меньше 96 держать нельзя, иначе всё грузится заново на каждой двери
static var HAVE := {}; static var ORDER: Array[String] = []; static var LIM := 0; static var LOG := false; static var NEED := 0 # NEED — сколько нужно сцене прямо сейчас: меньше не держим, даже если памяти мало
static func img(p: String) -> Texture2D:
	if HAVE.has(p): ORDER.erase(p); ORDER.append(p); return HAVE[p]
	if LOG and "/people/" in p: print("ДОГРУЗКА ", p.get_file())
	return keep(p, load(p))
static func keep(p: String, t: Texture2D) -> Texture2D:
	if LIM == 0: LIM = 260 if not D.mob else 72 if D.web else 200 if int(OS.get_memory_info().get("physical", 0)) > 5500000000 else 96
	if not HAVE.has(p): ORDER.append(p)
	HAVE[p] = t
	while ORDER.size() > maxi(LIM, NEED): HAVE.erase(ORDER.pop_front())
	return t

# ---------- заготовка: рисунки и сетки людей готовятся до того, как их увидят. На телефоне и компьютере — в соседних потоках, в браузере потоков нет: понемногу, пока экран закрыт штрихом или открыт лист
const PARTS_T := ["b", "bn", "h", "hn", "k", "kn"]; const PARTS_M := [["body", false], ["body", true], ["head", false], ["head", true]]
static var THREADS := not OS.has_feature("web"); static var Q: Array = []; static var RUN: Array = []
static func want(L: Array) -> void:
	for id: String in L:
		if not D.SIL.has(id): continue
		want_tex(PARTS_T.map(func(k): return "res://people/%s_%s.png" % [id, k]))
		for m: Array in PARTS_M: var k: String = id + m[0] + ("~" if m[1] else ""); if not GRID.has(k) and not k in Q and not RUN.any(func(r): return r.k == k): Q.append(k)
static func want_tex(L: Array) -> void: for p: String in L: if not HAVE.has(p) and not p in Q and not RUN.any(func(r): return r.k == p) and ResourceLoader.exists(p): Q.append(p)
static func _split(k: String) -> Array: var lod := k.ends_with("~"); var s := k.trim_suffix("~"); return [s.left(-4), s.right(4), lod]
## всё ли готово, чтобы человек появился без заминки
static func ready(id: String) -> bool: return not D.SIL.has(id) or PARTS_T.all(func(k): return HAVE.has("res://people/%s_%s.png" % [id, k])) and PARTS_M.all(func(m): return GRID.has(id + m[0] + ("~" if m[1] else "")))
## выход посреди заготовки: дождаться соседних потоков, иначе программа закрывается с ошибкой
static func stop() -> void:
	Q.clear()
	for r: Dictionary in RUN:
		if r.has("id"): WorkerThreadPool.wait_for_task_completion(r.id)
		else: ResourceLoader.load_threaded_get(r.k)
	RUN.clear()
## шаг заготовки; true — всё готово. ms — сколько можно занять в этом кадре, если потоков нет
static func pump(ms := 6.0) -> bool:
	if not THREADS:
		var t := Time.get_ticks_usec()
		while not Q.is_empty():
			var k: String = Q.pop_front()
			if not k.begins_with("res:"): var s := _split(k); made(s[0], s[1], s[2])
			elif not HAVE.has(k): keep(k, load(k))
			if (Time.get_ticks_usec() - t) / 1000.0 > ms: break
		return Q.is_empty()
	while RUN.size() < (6 if ms < 20.0 else 24) and not Q.is_empty(): # под штрихом (ms большой) — сколько успеем, на ходу — понемногу
		var k: String = Q.pop_front()
		if k.begins_with("res:"):
			if not HAVE.has(k) and ResourceLoader.load_threaded_request(k) == OK: RUN.append({"k": k})
		elif not GRID.has(k): var box := []; var s := _split(k); RUN.append({"k": k, "box": box, "id": WorkerThreadPool.add_task(func(): box.append(arrays(s[0], s[1], s[2])))})
	for r: Dictionary in RUN.duplicate():
		if r.has("id"):
			if not WorkerThreadPool.is_task_completed(r.id): continue
			WorkerThreadPool.wait_for_task_completion(r.id); RUN.erase(r); if not GRID.has(r.k) and r.box.size(): GRID[r.k] = pack(r.box[0])
		else:
			var st := ResourceLoader.load_threaded_get_status(r.k); if st == ResourceLoader.THREAD_LOAD_IN_PROGRESS: continue
			RUN.erase(r); if st == ResourceLoader.THREAD_LOAD_LOADED: var x: Texture2D = ResourceLoader.load_threaded_get(r.k); if x: keep(r.k, x)
	return Q.is_empty() and RUN.is_empty()

static func quad(w: float, h: float) -> QuadMesh:
	var q := QuadMesh.new(); q.size = Vector2(w, h); return q

static func mat(t: Texture2D, r := Vector4(0, 0, 1, 1)) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = MAT; m.set_shader_parameter("tex", t); m.set_shader_parameter("rect", r); return m

## сетка части: перед и спина сходятся по контуру рисунка (data/sil.json) — получается замкнутая трубка; точки — от сустава
static func patch(st: SurfaceTool, r: Vector2, o: Vector2, u: float, nx: int, n0: int, uv: Rect2, bone: int, deep: float, S: Array, lod := false) -> void:
	var ny := n0; if lod: nx = 8 if nx > 8 else 4; ny = ceili(n0 / 3.0) if n0 > 11 else 6 # издали и для тени хватает грубой сетки
	for b in 2:
		var base: int = st.get_meta("n", 0)
		for y in ny + 1:
			var yy := roundi(float(y) * n0 / ny); var py := lerpf(S[0], S[1], float(yy) / n0); var xl: float = S[2 + yy * 2]; var xr: float = S[3 + yy * 2]
			for x in nx + 1:
				var c := -cos(PI * x / nx); var px := lerpf(xl, xr, c * 0.5 + 0.5); var q := Vector2(px / r.x, py / r.y); var e := x == 0 or x == nx or y == 0
				st.set_uv(uv.position + uv.size * q); st.set_uv2(Vector2(bone + b * 100, deep)); st.set_custom(0, Color(-c * c * c * minf(8.0, (xr - xl) * 0.2) / r.x * uv.size.x, 0.0 if e else sin(PI * x / nx), 0, 0)); st.set_normal(Vector3(0, 0, 1)); st.add_vertex(Vector3((px - o.x) * u, (o.y - py) * u, 0))
		for y in ny: for x in nx: var i := base + y * (nx + 1) + x; for k: int in [i, i + 1, i + nx + 1, i + 1, i + nx + 2, i + nx + 1]: st.add_index(k)
		st.set_meta("n", base + (nx + 1) * (ny + 1))

static func made(id: String, k: String, lod := false) -> ArrayMesh:
	var key := id + k + ("~" if lod else "")
	if not GRID.has(key): GRID[key] = pack(arrays(id, k, lod))
	return GRID[key]
static func arrays(id: String, k: String, lod: bool) -> Array: # только счёт, без видеокарты: можно в другом потоке
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES); st.set_custom_format(0, SurfaceTool.CUSTOM_RG_FLOAT); var Z: Dictionary = D.SIL[id]
	if k == "head": patch(st, Vector2(240, 290), Vector2(120, 145), K, 24, 41, Rect2(0, 0, 1, 1), 0, 110.0 * K, Z.head, lod)
	else:
		var P: Dictionary = D.PARTS; var S := Vector2(P.size[0], P.size[1])
		for i in BONES.size(): var c: Array = P.cell[BONES[i]]; var at: Array = P.at[BONES[i]]; var body := i < 2; patch(st, Vector2(c[0], c[1]), Vector2(c[3], c[4]), K / c[2], 16 if body else 8, 60 if body else 11, Rect2(at[0] / S.x, at[1] / S.y, c[0] / S.x, c[1] / S.y), i, 110.0 * K / c[2], Z[BONES[i]], lod)
	return st.commit_to_arrays()
static func pack(a: Array) -> ArrayMesh:
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, Mesh.ARRAY_CUSTOM_RG_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT); m.custom_aabb = AABB(Vector3(-0.7, -0.4, -0.7), Vector3(1.4, 2.3, 1.6)); return m

func shell(id: String, part: String, mk: String, par: Node3D) -> MeshInstance3D:
	var m := ShaderMaterial.new(); m.shader = BODY; m.set_shader_parameter("tex", img("res://people/%s_%s.png" % [id, part])); m.set_shader_parameter("rel", img("res://people/%s_%sn.png" % [id, part])); m.set_shader_parameter("rig", mk == "body"); m.set_shader_parameter("ktex", img("res://people/%s_k.png" % id)); m.set_shader_parameter("krel", img("res://people/%s_kn.png" % id))
	if mk == "head": m.set_shader_parameter("kr0", Vector4(0, 0, 240 / KS.x, 290 / KS.y))
	else:
		for i in 2: var at: Array = D.PARTS.at[BONES[i]]; m.set_shader_parameter("kr%d" % i, Vector4(([242.0, 464.0][i] - at[0]) / KS.x, -at[1] / KS.y, D.PARTS.size[0] / KS.x, D.PARTS.size[1] / KS.y))
	var q := MeshInstance3D.new(); q.mesh = made(id, mk); q.material_override = m; par.add_child(q); return q

func setup(id: String, k: float) -> void:
	look = id; scale = Vector3(k, k, k); W = D.PARTS.w.get(id, 86.0); SY = D.PARTS.get("sy", {}).get(id, 134.0); fem = bool(D.PARTS.fem.get(id, 0)); own = D.PARTS.pose.get(id, "stand"); B.resize(BONES.size() * 3)
	body = shell(id, "b", "body", self); bm = body.material_override
	neck = Node3D.new(); add_child(neck)
	head = shell(id, "h", "head", neck); hm = head.material_override; head.position = Vector3(0, 43 * K, 0.03)
	shadow = flat("shadow", 0.62, 0.27); body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; head.cast_shadow = body.cast_shadow
	for q: Array in [[body, "body"], [head, "head"]]: var c := MeshInstance3D.new(); c.mesh = made(id, q[1], true); c.material_override = q[0].material_override; c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY; q[0].add_child(c); cast.append(c)
	puff = MultiMeshInstance3D.new(); var mm := MultiMesh.new(); mm.transform_format = MultiMesh.TRANSFORM_3D; mm.mesh = quad(1, 1); mm.instance_count = 10
	for i in 10: mm.set_instance_transform(i, Transform3D.IDENTITY)
	puff.multimesh = mm; puff.custom_aabb = AABB(Vector3(-0.5, -0.5, -0.5), Vector3.ONE); var pm := ShaderMaterial.new(); pm.shader = PUFF_HI if HI else PUFF; puff.material_override = pm; puff.position = Vector3(0, 27 * K, 0.0); neck.add_child(puff)

func flat(t: String, w: float, h: float) -> MeshInstance3D:
	var m := MeshInstance3D.new(); m.mesh = quad(w, h); m.rotation.x = -PI / 2; m.material_override = mat(img("res://tex/%s.png" % t)); m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF; m.top_level = true; add_child(m); return m

func sync(a: Dictionary, cam: Vector3, t: float, amb: float, fog: float, gain: float, jit: float) -> void:
	var sd: float = a.get("sd", 1); var sit: bool = a.pose == "sit"; var lift: int = a.get("lift", 0)
	var dt := clampf(t - pt, 0.0, 0.1) if pt >= 0.0 else 9.0; pt = t; var mv := Vector2(a.x - position.x, a.z - position.z)
	position = Vector3(a.x, a.get("y", 0.0), a.z)
	# корпус стоит как стоял, пока на него не зайдут сбоку; голова следит за тобой
	var to := atan2(cam.x - a.x, cam.z - a.z); var still: bool = a.get("still", false)
	if not born: born = true; yaw = to + (0.0 if sit else (0.3 if int(sd) % 2 else -0.3))
	var walk: bool = a.get("moving", false) or lift != 0 or a.get("turn", false); var off := wrapf(yaw - to, -PI, PI); var want := to + clampf(off, -0.5, 0.5); var sk: float = a.get("sitk", 1.0) if sit else 0.0
	if not a.has("v") and mv.length() > 0.0005 and mv.length() < 0.5: a.face = atan2(mv.x, mv.y) # двигают без step()
	if a.get("fix", false): want = a.get("face", yaw) # отвернулся и стоит
	if walk: want = a.get("face", yaw) # идёт — корпус по ходу
	if sit: # на лавке купе сидят лицом к соседу, а к тебе — вполоборота
		var u := fposmod(a.x - 5.0, 2.0); if a.has("cab") or absf(u - 0.44) < 0.05 or absf(u - 1.56) < 0.05: var o := PI / 2 if u < 1.0 else -PI / 2; want = o if sk < 0.98 else to + clampf(wrapf(o - to, -PI, PI), -0.9, 0.9)
	var dy := wrapf(want - yaw, -PI, PI); if dt < 1.0: dy = clampf(dy * minf(1.0, dt * 14.0), -dt * 7.0, dt * 7.0)
	yaw += dy; off = wrapf(yaw - to, -PI, PI); sp += absf(dy); tn = move_toward(tn, 1.0 if absf(dy) > dt * 0.7 and dt < 1.0 and not sit and go < 0.5 else 0.0, dt * 5.0); if not walk and not sit and not a.get("fix", false): a.face = yaw
	var lk := clampf(-off * (0.72 if not walk else 0.35), -1.0, 1.0) if absf(off) < 1.9 else 0.0 # спиной к тебе — смотрит, куда идёт
	rotation.y = yaw + (0.0 if still else sin(t * 0.33 + sd * 1.7) * 0.05)
	neck.rotation.y = lerp_angle(neck.rotation.y, lk + (0.0 if still else sin(t * 0.41 + sd * 3.1) * 0.07), 0.12); neck.rotation.x = 0.0 if still else sin(t * 0.9 + sd) * 0.018
	if a.get("act", "") == "sip": neck.rotation.x += cu_h; neck.rotation.y *= 1.0 - 0.6 * clampf(cu_r, 0.0, 1.0)
	else: cu_t = -1.0; cu_r = 0.0; cu_v = 0.0; cu_g = 0.0; cu_m = ""; cu_h = 0.0
	var far := Vector2(cam.x - a.x, cam.z - a.z).length()
	if far > 1.4 and pt >= 0.0 and posed and (position - cam).dot(fwd) < -0.6: return # за спиной: не видно, и считать незачем
	posed = true; if rough != (far > LOD + (0.0 if rough else 0.5)): rough = not rough; body.mesh = made(look, "body", rough); head.mesh = made(look, "head", rough)
	ca = clampf(wrapf(to - rotation.y, -PI, PI), -1.1, 1.1); pose(a, t, dt, mv, sit, still, sd)
	if a.has("gloom"): var k0: float = a.get("size", 1.0); scale = Vector3(k0, k0, k0) # подходит рывками: размер меняется на ходу
	if a.has("flat"): scale.z = scale.y * a.flat; scale.x = scale.y # прижат к стеклу снаружи
	neck.rotation.z = a.get("tilt", 0.0) if still else -sin(t * 0.7 + sd * 2) * 0.012
	if a.has("gloom"): # чужой в темноте
		var mo: Array = D.PARTS.get("mo", {}).get(look, [37, 36, 18, -6]); var ey := Vector3(mo[2], mo[3], a.get("eyes", 0.0) * clampf(1.5 / maxf(a.get("size", 1.0), 0.3) - 0.45, 1.0, 2.1))
		for m: ShaderMaterial in [bm, hm]: m.set_shader_parameter("gloom", a.gloom); m.set_shader_parameter("rev", a.get("rev", 0.0)); m.set_shader_parameter("eyes", ey)
	var p: Dictionary = a.get("p", {}); var odd: float = a.get("odd", 0.0); var h := "m0"
	if odd > 0.0: h = "w10" if odd > 0.9 else "w8" if odd > 0.6 else "w5"
	elif p.get("slip", false): h = "slip"
	elif p.get("vis", "") != "": h = p.vis
	elif cu_m != "": h = cu_m
	elif a.get("wide", false): h = "wide"
	elif a.get("shut", false) or not a.get("still", false) and absi(hash(Vector2i(int(t * 7.0), int(sd)))) % 30 == 0: h = "blink"
	var i: int = HEAD[h]
	if i != hf: hf = i; hm.set_shader_parameter("rect", Vector4(i % 4 * 0.25, (i >> 2) * 0.25, 0.25, 0.25))
	var near := far < 3.0
	for c: MeshInstance3D in cast: c.visible = far >= 1.3 # кто стоит вплотную, не заслоняет фонарь
	shadow.visible = not sit and float(a.get("y", 0.0)) < 0.1; shadow.position = Vector3(a.x, 0.012, a.z)
	var lt := Vector4(amb + a.get("lit", 0.0), fog, gain, jit if near else 0.0)
	if lt != lit_was: # краску трогаем, только когда свет и правда изменился
		lit_was = lt; for m: ShaderMaterial in [bm, hm]: m.set_shader_parameter("amb", amb + a.get("lit", 0.0)); m.set_shader_parameter("fog", fog); m.set_shader_parameter("gain", gain); m.set_shader_parameter("jit", jit * (0.0 if not near else 0.0035 if m == hm else 0.0012))
		var sm: ShaderMaterial = shadow.material_override; sm.set_shader_parameter("amb", amb); sm.set_shader_parameter("fog", fog); sm.set_shader_parameter("gain", gain)
	puff.visible = a.get("puff", false); (puff.material_override as ShaderMaterial).set_shader_parameter("ph", sd * 0.77)

# ---------- чай: держит, подносит, дует, отпивает в два глотка, выдыхает, опускает ----------
var cu_t := -1.0; var cu_r := 0.0; var cu_v := 0.0; var cu_g := 0.0; var cu_h := 0.0; var cu_m := ""
## куда идёт кисть с кружкой. Край кружки приходит точно к губам, а кисть встаёт там, где ей велит наклон
func cup(dt: float, talk: bool, sd: float) -> Vector3:
	if cu_t < 0.0: cu_t = fposmod(sd * 1.7, 2.6)
	var c0 := cu_t; cu_t += minf(dt, 0.1); if c0 < 5.35 and cu_t >= 5.35 or c0 < 6.1 and cu_t >= 6.1: slurp("sip" if c0 < 5.6 else "gulp")
	if talk and cu_t < 7.4: cu_t = 0.0 # говорит — кружка опущена
	if cu_t > 10.5 + fposmod(sd * 0.9, 3.0): cu_t = 0.0
	var c := cu_t; var up := 0.0 if c < 2.6 or c > 7.4 else 0.86 if c < 4.9 else 1.0 if c < 6.9 else 0.8
	var a := (up - cu_r) * 26.0 - cu_v * 9.0; cu_v += a * minf(dt, 0.05); cu_r += cu_v * minf(dt, 0.05) # пружина: ни рывка, ни остановки на полпути
	var gulp := maxf(0.0, sin((c - 5.35) * PI / 0.72)) if c > 5.35 and c < 6.79 else 0.0; cu_g = lerpf(cu_g, (0.55 + 0.3 * gulp) if c > 5.2 and c < 6.85 else 0.12 if up > 0.5 else 0.0, 1.0 - exp(-dt * 7.0))
	cu_h = lerpf(cu_h, 0.13 if c > 3.3 and c < 4.9 else -0.1 - 0.05 * gulp if c > 5.2 and c < 6.85 else 0.05 if c >= 2.6 and c < 3.3 else 0.0, 1.0 - exp(-dt * 5.0))
	cu_m = "u" if c > 3.7 and c < 4.7 else "blink" if c > 5.3 and c < 6.7 else "a" if c > 7.1 and c < 7.7 else ""
	var y := cup_y(-1.0); var r := clampf(cu_r, 0.0, 1.05); var A := acos(clampf(y.y, -1.0, 1.0)); var mo: Array = D.PARTS.get("mo", {}).get(look, [37, 36]); var nb := neck.transform.basis
	var lip := nb * Vector3(0, 70.0 - mo[0] - 1.0 + 19.0 * sin(A), mo[1] + 17.0 + 19.0 * cos(A)) - Vector3(0, 13, 48) # 48 — кружка в листе кисти стоит впереди запястья; ближний край кружки ложится на нижнюю губу, куда бы ни повернулась голова
	var rim := Vector3(-30, 266 - 42, 144).lerp(Vector3(lip.x - 35.0, 70.0 - lip.y, lip.z), r); rim.z += sin(clampf(r, 0.0, 1.0) * PI) * 34.0 # дугой, чтобы не по пуговицам
	return Vector3(rim.x, rim.y + 45.0 * y.y, rim.z - 45.0 * y.z)
func slurp(n: String) -> void: # глоток слышно, если стоишь рядом
	var c := get_viewport().get_camera_3d(); if c and is_visible_in_tree(): var d := c.global_position.distance_to(global_position); if d < 3.0: Snd.fx(n, 0.0, -5.0 - d * 4.0, 0.94 + randf() * 0.12)
func cup_y(m: float) -> Vector3: return Vector3(m * 0.05, cos(0.3 * (1.0 - cu_r) + cu_g), -sin(0.3 * (1.0 - cu_r) + cu_g)).normalized()

# ---------- суставы ----------
func put(i: int, o: Vector3, x: Vector3, y: Vector3, z: Vector3) -> void: B[i * 3] = Vector4(x.x, x.y, x.z, o.x); B[i * 3 + 1] = Vector4(y.x, y.y, y.z, o.y); B[i * 3 + 2] = Vector4(z.x, z.y, z.z, o.z)
func hide_b(i: int) -> void: put(i, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO, Vector3.ZERO)
## кость от a к b, лицом к ref; m = –1 — зеркально
func bone(i: int, a: Vector3, b: Vector3, ref: Vector3, m := 1.0) -> void:
	var y := (a - b).normalized(); var z := (ref - y * ref.dot(y)).normalized(); put(i, a, y.cross(z) * m, y, z)
## два звена: где локоть или колено
static func mid(a: Vector3, b: Vector3, l1: float, l2: float, pole: Vector3) -> Array:
	var v := b - a; var d := clampf(v.length(), absf(l1 - l2) + 0.01, (l1 + l2) * 0.999); var n := v.normalized(); var x := (l1 * l1 - l2 * l2 + d * d) / (2 * d); var h := sqrt(maxf(0.0, l1 * l1 - x * x)); var p := (pole - n * pole.dot(n)).normalized()
	return [a + n * x + p * h, a + n * d]

func pose(a: Dictionary, t: float, dt: float, mv: Vector2, sit: bool, still: bool, sd: float) -> void:
	var L: Dictionary = D.PARTS.len; var sk: float = a.get("sitk", 1.0) if sit else 0.0; var se := smoothstep(0.0, 1.0, sk); var top := lerpf(866.0, 652.0, se); var walk: bool = (a.get("moving", false) or a.get("lift", 0) != 0) and a.get("v", 1.0) > 0.12
	go = move_toward(go, 1.0 if walk else 0.0, dt * 5.0); var sl: float = a.get("sl", 0.92); var ph: float = a.get("dist", 0.0) / 0.92 * TAU
	# шаг: опорная стопа стоит на земле и уходит назад ровно на столько, сколько прошло тело
	var ft := []; var drop := 0.0; var dir := Vector3(sin(a.get("face", yaw) - rotation.y), 0, cos(a.get("face", yaw) - rotation.y))
	for s in 2:
		var q := fposmod(ph / TAU + s * 0.5, 1.0); var z := (0.25 - q) * sl / K if q < 0.5 else (q - 0.75) * sl / K; var up := 0.0 if q < 0.5 else sin((q - 0.5) * TAU) * 52.0
		ft.append(Vector3(dir.x * z, up, dir.z * z) * go + Vector3(0, maxf(0.0, sin(sp * 5.0 + s * PI)) * 26.0 * tn, 0)); if q < 0.5: drop = 440.0 - sqrt(440.0 * 440.0 - z * z * go)
	if still: drop = 0.0
	var br := 0.0 if still else sin(t * 1.5 + sd); var P := func(x: float, y: float, z: float) -> Vector3: return Vector3(x, top - y - drop, z) * K
	# корпус
	ln = lerpf(ln, a.get("lean", 0.0) + go * 0.035 * sl / 0.92 + sin(se * PI) * 0.5, 1.0 - exp(-dt * 6.0)); var lean := ln; var by := Vector3(0, cos(lean), sin(lean)); var bz := Vector3(0, -sin(lean), cos(lean)) * (1.0 + br * 0.03); var hip: Vector3 = P.call(0, 420, 0); var tw := cos(ph) * 0.09 * go; var bx := Vector3(cos(tw), 0, -sin(tw)); bz = bz.rotated(Vector3.UP, tw); var tilt := func(v: Vector3) -> Vector3: var r := v - hip; return hip + bx * r.x + by * r.y + bz * r.z
	var on := 1 if se > 0.18 else 0; put(on, tilt.call(P.call(0, 0, 0)), bx, by, bz); hide_b(1 - on)
	neck.position = tilt.call(P.call(0, 70 - br * 1.6, 0))
	# руки
	# между словами рот закрывается по много раз в секунду, а рука этого не замечает: жест держится, пока человек говорит, и плавно уходит
	say_t = 0.9 if str(a.get("p", {}).get("vis", "")) not in ["", "m0"] else maxf(0.0, say_t - dt); var talk := say_t > 0.0; var st: String = a.get("act", ""); var base: String = "sit" if se > 0.45 else "stand" if go > 0.3 and own in ["clasp", "cross"] else own; var hand := ["hr", "hr"]; var k := 7.0
	var w := W; var T := [Vector3(-w - 6, SY + 276, 16), Vector3(w + 6, SY + 276, 16)]
	match base:
		"sit": T = [Vector3(-w * 0.42, 356, 128), Vector3(w * 0.42, 356, 128)]
		"clasp": T = [Vector3(-20, 318, 84), Vector3(16, 326, 76)]
		"cross": T = [Vector3(w * 0.1, SY + 108, 104), Vector3(-w * 0.12, SY + 90, 78)] # предплечья лежат на груди, кисти под чужими локтями
	if go > 0.3 and base != "clasp" and base != "cross": for s in 2: T[s].z -= ft[s].z * (0.25 if base == "bag" and s == 1 else 0.8); T[s].y -= absf(ft[s].z) * 0.12
	elif not still and not sit and base in ["stand", "bag"]: T[0] += Vector3(sin(t * 0.8 + sd) * 3, 0, sin(t * 0.6 + sd) * 7)
	gw = move_toward(gw, 1.0 if talk and st == "" and sin(t * 0.55 + sd * 1.3) > -0.25 else 0.0, dt * 2.2 if st == "" else dt * 6.0); var ge := smoothstep(0.0, 1.0, gw)
	if gw > 0.0: # говорит — помогает рукой
		var g := sin(t * 1.9 + sd * 2.3) * 0.5 + sin(t * 3.1 + sd) * 0.3; T[0] = (T[0] as Vector3).lerp(Vector3(-w * 0.62, 222 - g * 30, 176 + g * 26), ge) # кисть всё время продолжает предплечье: рисунок ладони не подменяется, поэтому нечему щёлкать
	match st:
		"reach": T[0] = Vector3(2 + sin(t * 9.0) * 7, SY + 44 + sin(t * 7.0) * 8, 42); k = 9.0; if wr[0].distance_to(T[0]) < 34.0: hand[0] = "" # кисть за пазухой
		"stow": T[0] = Vector3(2, SY + 46, 42); k = 8.0; hand[0] = a.get("doc", "hg") if wr[0].distance_to(T[0]) > 40.0 else ""
		"give": T[0] = Vector3(-92, a.get("gy", 142 if wide else 176), 286).rotated(Vector3.UP, ca); hand[0] = a.get("doc", "hg"); k = 8.0
		"ask": T[0] = Vector3(-86, 104 if wide else 146, 280).rotated(Vector3.UP, ca); hand[0] = "ho"; k = 8.0
		"none": T = [Vector3(-w * 0.95, 236, 150), Vector3(w * 0.95, 236, 150)]; hand = ["ho", "ho"]
		"sip": T[0] = cup(dt, talk, sd); hand[0] = "hc"; k = 60.0
		"blow": T[0] = Vector3(-26, 84, 92); hand[0] = a.get("doc", "ht"); k = 6.0 # свисток у губ
		"cap": T = [Vector3(-52, 26, 238).rotated(Vector3.UP, ca), Vector3(52, 30, 238).rotated(Vector3.UP, ca)]; hand = ["hk", "hk"]; k = 5.0 # берётся за чужую фуражку с двух сторон
		# нож: идёт — держит низко, клинком вперёд; замах — кисть у бедра сзади, локоть назад; удар — рука выброшена к тебе. "lost" — правой руки не видно: она нарисована крупно (kill.js)
		"knife": T[0] = Vector3(-w + 4, SY + 196, 130); hand[0] = "hf"
		"wind": T[0] = Vector3(-w - 14, SY + 170, 24); hand[0] = "hf"; k = 9.0; if a.get("grab", false): T[1] = Vector3(w + 14, SY + 6, 92).rotated(Vector3.UP, ca); hand[1] = "hk"
		"stab": T[0] = Vector3(-24, SY + 128, 262).rotated(Vector3.UP, ca); hand[0] = "hf"; k = 30.0; T[1] = Vector3(w + 14, SY + 6, 92).rotated(Vector3.UP, ca); hand[1] = "hk"
		"lost": T[1] = Vector3(w + 14, SY + 6, 92).rotated(Vector3.UP, ca); hand = ["", "hk"]
		"capk": T = [Vector3(-w - 2, SY + 230, 60), Vector3(58, 22, 176).rotated(Vector3.UP, ca)]; hand = ["hf", "hk"]; k = 5.0 # нож опущен, второй рукой снимает фуражку
		"keep": T[0] = Vector3(-30, 266, 158); hand[0] = "hc"; k = 3.5
		"show": T = [Vector3(-46, 196, 190).rotated(Vector3.UP, ca), Vector3(46, 196, 190).rotated(Vector3.UP, ca)]; hand = ["hb", "hb"]
		"shield": T[0] = Vector3(-8, 14, 118); hand[0] = "he"; k = 11.0
		"claw": T = [Vector3(-40, 150 + sin(t * 2.1) * 10, 262).rotated(Vector3.UP, ca), Vector3(44, 176 + sin(t * 1.7) * 10, 236).rotated(Vector3.UP, ca)]; hand = ["hk", "hk"]; k = 4.0
		"bag": T[1] = Vector3(w * 0.5, 262, 190)
	for s in 2:
		var m := -1.0 if s == 0 else 1.0; if wr[s] == Vector3.ZERO: wr[s] = T[s]
		wr[s] = wr[s].lerp(T[s], 1.0 - exp(-dt * k)); var S: Vector3 = tilt.call(P.call(m * (w - 12), SY, -4)); var v: Vector3 = wr[s]; var E: Vector3 = tilt.call(P.call(v.x, v.y, v.z)); var fold: bool = base == "cross" and (st != "bag" and st not in FREE if s == 1 else st == "" and gw < 0.3); var pole := Vector3(-0.35, -1.0, -0.1) if s == 0 and st == "stab" else Vector3(-0.4, 0.1, -1.0) if s == 0 and st == "wind" else Vector3(m * 0.55, -0.9, 0.12) if fold else Vector3(-1.0, -0.35, 0.25) if s == 0 and st in ["reach", "stow"] else Vector3(m * 0.3, -0.3, -1.0) if base in ["stand", "bag"] and hand[s] == "hr" and (s == 1 or gw < 0.3) else Vector3(-0.4, -0.75, 0.4) if st == "sip" and s == 0 else Vector3(0.45, -1.0, 0.1) if s == 1 and st == "capk" else Vector3(0.5, -1.0, 0.25) if s == 1 and hand[s] == "hk" and st in ["wind", "stab", "lost"] else Vector3(m * 0.3, -0.75, -0.6) if hand[s] == "ho" else Vector3(m * 0.75, -0.75, -0.45)
		if pl[s] == Vector3.ZERO: pl[s] = pole
		pl[s] = (pl[s] as Vector3).lerp(pole, 1.0 - exp(-dt * 7.0)); var J := mid(S, E, L.ua * K, L.fa * K, pl[s])
		var ref := Vector3(0, 0.55, 0.84); bone(2 + s * 2, S, J[0], ref); bone(3 + s * 2, J[0], J[1], ref)
		if s == 0 and st == "lost": hide_b(2); hide_b(3)
		var hi: Dictionary = {"hr": 12, "he": 16, "hg": 14, "ht": 18, "hp": 19, "hc": 20, "hk": 21, "hb": 23, "ho": 25, "hf": 27} if s == 0 else {"hr": 13, "he": 15, "hk": 22, "hb": 24, "ho": 26}; var kind: String = hand[s]
		for q: String in hi: if q != kind: hide_b(hi[q])
		fk[s] = float(fold) if fk[s] < 0.0 else move_toward(fk[s], float(fold), dt * 2.6)
		if kind == "hr": var d0: Vector3 = (J[1] - J[0]).normalized(); var d1: Vector3 = (tilt.call(P.call(-m * w * 0.9, SY + (118 if s == 0 else 86), 48 if s == 0 else 30)) - J[1]).normalized(); bone(12 + s, J[1], J[1] + d0.lerp(d1, smoothstep(0.0, 1.0, fk[s])), ref, m)
		elif kind == "hf": bone(27, J[1], J[0], Vector3(0, 0.62, 0.78)) if absf(((J[1] - J[0]) as Vector3).normalized().dot(Vector3(0, 0.62, 0.78))) < 0.96 else bone(27, J[1], J[0], Vector3(0, 1, 0))
		elif kind != "": # ладонь стоит, чуть откинута; пальцы вверх
			var y := Vector3(m * 0.08, 0.94, -0.3).normalized(); if kind == "ho": y = Vector3(m * 0.06, 0.97, 0.22).normalized() # ладонью вверх, к тебе
			if kind == "hk": y = (y * (0.12 if st == "capk" else 0.6) + (J[1] - J[0]).normalized() * 0.7).normalized() # кисть продолжает предплечье, а не стоит на нём торчком
			var z := (Vector3(0, 0.3, 1.0) - y * y.dot(Vector3(0, 0.3, 1.0))).normalized()
			if not kind in ["he", "hk", "hb", "ho"]: put(hi[kind], J[1], y.cross(z), y, z)
			else: put(hi[kind], J[1], y.cross(z) * m, y, z)
	if base == "bag" and not sit and st not in FREE: var c: Vector3 = tilt.call(P.call(wr[1].x, wr[1].y + 44, wr[1].z)); var ba := lerpf(0.4, 1.35, go); put(17, c, Vector3(cos(ba), 0, sin(ba)), Vector3.UP, Vector3(-sin(ba), 0, cos(ba))) # в ходьбе портфель вдоль ноги
	else: hide_b(17)
	# ноги; полы пальто идут за коленом. Садится: стопы стоят, таз уходит назад на лавку
	var kilt := 0.0
	for s in 2:
		var m := -1.0 if s == 0 else 1.0; var H: Vector3 = P.call(m * 33, 418, -4); var F: Vector3 = (Vector3(m * 37, 0, 0) + ft[s]) * K
		if sit: F = Vector3(m * lerpf(37, 28 if fem else 46, se), 6 * se, 214 * se) * K; H = tilt.call(P.call(m * lerpf(33, 30 if fem else 38, se), lerpf(418, 402, se), lerpf(-4, 6, se)))
		var J := mid(H, F, L.th * K, L.sh * K, Vector3(m * 0.12, 0.6 * se, 1.0)); var i := 6 + s * 2; var th := 10 + s if se > 0.18 and fem else i
		for q: int in [i, 10 + s]: if q != th: hide_b(q)
		bone(th, H, J[0], Vector3(0, 0.5, 0.86)); bone(i + 1, J[0], J[1], Vector3(m * 0.12, 0.25, 1.0))
		kilt = maxf(kilt, J[0].z - H.z)
	bm.set_shader_parameter("bones", B); bm.set_shader_parameter("kilt", 0.0 if se > 0.18 else kilt)

## где сейчас бумаги в протянутой руке (мир)
func palm() -> Vector3:
	var v := Vector3.ZERO; for i: int in [14, 16, 18, 19, 20]: v += Vector3(B[i * 3].w, B[i * 3 + 1].w, B[i * 3 + 2].w)
	var o := Vector3(B[25 * 3].w, B[25 * 3 + 1].w, B[25 * 3 + 2].w); if o != Vector3.ZERO: return to_global(o + Vector3(-4, -38, 8) * K) # раскрытая ладонь: пальцы вниз, к тебе
	return to_global(v + Vector3(19, 35, 0) * K)
