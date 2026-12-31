class_name Gore extends Control
## Смерть от первого лица: смотрим вниз на себя. Слои нарисованы в art/kill.js, здесь они встают под взгляд камеры и двигаются.
## b: k — видно ли; out — на сколько метров вытащен нож (0 — вошёл по рукоять); arm — есть ли чужая рука; bl — кровь на нём; blood, wet — кровь на шинели и на руках 0…1; l, r — наши руки 0 нет … 1 тянутся … 2 зажали; tr — дрожь; fall — рука на полу 0…1
var L := {}; var g: Dictionary
static func v3(a: Array) -> Vector3: return Vector3(a[0], a[1], a[2])
func _init() -> void: g = D.W.kill; mouse_filter = MOUSE_FILTER_IGNORE; visible = false
func lay(n: String) -> TextureRect:
	if L.has(n): return L[n]
	var r := TextureRect.new(); r.texture = load("res://tex/kill_%s.png" % n); r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.stretch_mode = TextureRect.STRETCH_SCALE; r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS; var m := ShaderMaterial.new(); m.shader = load("res://shaders/gore.gdshader"); if n in ["coat", "l1", "r1", "fall"]: m.set_shader_parameter("wet", load("res://tex/kill_%s%s.png" % [n, "_b" if n != "fall" else ""]))
	r.material = m; r.visible = false; r.z_index = {"coat": 0, "arm": 1, "arm_b": 1, "l0": 2, "l1": 2, "r0": 3, "r1": 3, "fall": 4}[n]; add_child(r); L[n] = r; return r
func scr(p: Vector3) -> Vector3: var c := cos(g.th); var s := sin(g.th); var z := p.z * c + p.y * s; return Vector3(g.c[0] + g.f * p.x / z, g.c[1] + g.f * (p.y * c - p.z * s) / z, z)
## лист L ставится так, чтобы его точка p легла на экран в at; k — масштаб
func put(n: String, p: Vector2, at: Vector2, k: float, rot := 0.0) -> TextureRect:
	var r := lay(n); r.visible = true; r.size = Vector2(g.s[0], g.s[1]) * k; r.pivot_offset = p * k; r.position = at - p * k; r.rotation = rot; return r
func sync(b: Dictionary, s: Vector2, f: float, pitch: float, roll: float, lit: float, t: float) -> void:
	visible = not b.is_empty(); for q: TextureRect in L.values(): q.visible = false
	if not visible: return
	size = s; var u := maxf(maxf(f / float(g.f) * 1.32, s.y / 760.0), s.x / 860.0); var mid := s / 2.0
	if b.get("fall", 0.0) > 0.0: # рука упала перед глазами
		var e := smoothstep(0.0, 1.0, float(b.fall)); var fu := minf(u, s.x / 440.0); var q := put("fall", Vector2(g.c[0], g.c[1]), mid + (Vector2(20, minf(84.0, s.x * 0.24 / fu - 140.0)) + Vector2(240, -150) * (1.0 - e)).rotated(roll) * fu, fu * 1.05, roll); (q.material as ShaderMaterial).set_shader_parameter("lit", lit); return
	var dy := pitch + float(g.th); if b.get("k", 0) == 0 or absf(dy) > 1.2: return
	var c := Vector2(g.c[0], g.c[1]); var o: Vector2 = mid + Vector2(0, tan(dy) * f * 1.32) + (b.get("sh", Vector2.ZERO) as Vector2) * u; var at := func(p: Vector2) -> Vector2: return o + (p - c) * u
	var w := scr(v3(g.w)); var W := Vector2(w.x, w.y); var br := sin(t * 2.3) * 2.5 * float(b.get("tr", 0.0))
	var q := put("coat", W, at.call(W), u); var m: ShaderMaterial = q.material; m.set_shader_parameter("blood", float(b.get("blood", 0.0))); m.set_shader_parameter("lit", lit)
	b["top"] = o.y - c.y * u <= 0.0 # верх листа ушёл за экран: срез чужой руки не виден
	if b.get("arm", 0):
		var h0 := scr(v3(g.hold)); var kd := v3(g.kd); var h := scr(v3(g.hold) - kd * float(b.get("out", 0.0))); var H0 := Vector2(h0.x, h0.y); var k := h0.z / h.z; var tw: float = b.get("tw", 0.0)
		q = put("arm_b" if b.get("bl", 0) else "arm", H0, at.call(Vector2(h.x, h.y)), u * k, tw); m = q.material; m.set_shader_parameter("lit", lit); var d := (W - H0).normalized(); m.set_shader_parameter("cut", Vector4(0, 0, 0, 0))
		var wl := H0 + (W - Vector2(h.x, h.y)).rotated(-tw) / k; m.set_shader_parameter("cut", Vector4(wl.x, wl.y, d.x, d.y))
	for side: String in ["l", "r"]:
		var a: float = b.get(side, 0.0); if a <= 0.0: continue
		var m1 := -1.0 if side == "l" else 1.0; var tr: float = b.get("tr", 0.0); var j := Vector2(sin(t * 31.0 + m1) + sin(t * 47.0), cos(t * 37.0 + m1 * 2.0)) * 1.1 * tr + Vector2(0, br)
		if a < 1.7: var e := smoothstep(0.0, 1.0, minf(a, 1.0)); q = put(side + "0", W, at.call(W + Vector2(m1 * 330.0, 210.0) * (1.0 - e) + j), u * (1.0 + 0.12 * (1.0 - e)), m1 * -0.35 * (1.0 - e))
		else: q = put(side + "1", W, at.call(W + j + Vector2(0, 5.0) * (2.0 - minf(a, 2.0))), u); (q.material as ShaderMaterial).set_shader_parameter("blood", float(b.get("wet", 0.0)))
		(q.material as ShaderMaterial).set_shader_parameter("lit", lit)
func drop() -> void: for q in L.values(): q.queue_free()
