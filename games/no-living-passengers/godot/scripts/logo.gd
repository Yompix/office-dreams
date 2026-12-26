class_name Logo extends Control
## Название игры: резные буквы, красное LIVING мигает, как лампа, а человек вместо буквы иногда уходит.
const W := 1240.0; const H := 482.0
static var T := []
var k := 0.0; var lit := 1.0; var man := 1.0; var t := 0.0; var next := 7.0; var seq := []; var auto := true
func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE; texture_filter = TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	if T.is_empty(): for n in ["a", "b", "m"]: var im: Image = (load("res://ui/logo_%s.png" % n) as Texture2D).get_image(); im.decompress(); im.generate_mipmaps(); T.append(ImageTexture.create_from_image(im))
func put(w: float, p: Vector2) -> void: size = Vector2(w, w * H / W); position = p; queue_redraw()
func blink(gone := false) -> void: # лампа моргнула: человек исчез или вернулся
	seq = [[0.06, 0.15], [0.05, 1.0], [0.09, 0.1], [0.05, 0.8], [0.2, 0.0, 0.0 if gone else 1.0], [0.05, 1.0]]
func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	t += dt; next -= dt
	if seq.size():
		seq[0][0] -= dt; lit = seq[0][1]; if seq[0].size() > 2: man = seq[0][2]
		if seq[0][0] <= 0: seq.pop_front()
	elif auto and next < 0: next = randf_range(3, 5) if man > 0.5 else randf_range(8, 15); blink(man > 0.5); Snd.fx("flick", 0, -12)
	queue_redraw()
func _draw() -> void:
	var e := func(d: float) -> float: var q := clampf((k - d) / 0.55, 0, 1); return 1 - pow(1 - q, 4)
	var a: float = e.call(0.0); var b: float = e.call(0.22); var f := func(i: int, q: float, off: float, m: float) -> void: draw_texture_rect(T[i], Rect2(Vector2(-off * (1 - q), 0), size), false, Color(m, m, m, minf(1, q * 1.4)))
	f.call(0, a, 46.0, 1.0); var l := 0.22 + 0.78 * lit; f.call(1, b, 46.0, l); if man > 0.01: f.call(2, e.call(0.45), 0.0, l)
