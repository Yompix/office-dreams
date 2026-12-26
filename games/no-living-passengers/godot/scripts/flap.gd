class_name Flap extends Control
## Вокзальное табло: каждая буква перелистывается, пока не встанет на место.
const ABC := " АБВГДЕЖЗИКЛМНОПРСТУФХЦЧШЫЬЭЮЯ0123456789"
signal picked(i: int)
var cols := 16; var cw := 30.0; var ch := 44.0; var gap := 10.0
var rows: Array = []      # {t, big, id}
var cells: Array = []     # [буква, цель, осталось листов, таймер, фаза]
var hot := -1; var snd := 0.0; var face := Color("#17120f"); var fg := Color("#f0dba9"); var fnt: Font
func setup(r: Array, c: int, w: float, h: float) -> void:
	rows = r; cols = c; cw = w; ch = h; var old := cells; cells = []
	for y in r.size():
		var L := []; var t: String = (r[y].t as String).to_upper().rpad(cols).left(cols)
		for x in cols: var o: String = old[y][x][0] if y < old.size() and x < old[y].size() else " "; L.append([o, t[x], (3 + randi() % 5 + x / 2) if o != t[x] else 0, 0.0, 1.0])
		cells.append(L)
	custom_minimum_size = Vector2(cols * cw + 20, r.size() * (ch + gap) + 14); size = custom_minimum_size; queue_redraw()
func swap(y: int, t: String) -> void:
	if y >= cells.size(): return
	t = t.to_upper().rpad(cols).left(cols); rows[y].t = t
	for x in cols: if cells[y][x][1] != t[x]: cells[y][x][1] = t[x]; cells[y][x][2] = 2 + randi() % 4
func still() -> bool: return cells.all(func(L): return L.all(func(c): return c[2] == 0))
func _process(dt: float) -> void:
	if not is_visible_in_tree(): return
	var ch_ := false; snd -= dt
	for L in cells: for c in L:
		if c[4] < 1.0: c[4] = minf(1, c[4] + dt * 16); ch_ = true
		if c[2] <= 0: continue
		c[3] -= dt; if c[3] > 0: continue
		c[3] = 0.045 + randf() * 0.02; c[2] -= 1; c[0] = c[1] if c[2] == 0 else ABC[randi() % ABC.length()]; c[4] = 0.0; ch_ = true
		if snd <= 0: snd = 0.035; Snd.fx("flap", 0, -13)
	if ch_: queue_redraw()
func _draw() -> void:
	draw_rect(Rect2(6, 8, size.x, size.y), Color(0, 0, 0, 0.6)); draw_rect(Rect2(Vector2.ZERO, size), Color("#0b0807")); draw_rect(Rect2(Vector2.ZERO, size), Color("#b27b3b"), false, 3.0)
	for q in [Vector2(7, 7), Vector2(size.x - 7, 7), Vector2(7, size.y - 7), Vector2(size.x - 7, size.y - 7)]: draw_circle(q, 2.5, Color("#b27b3b"))
	var fs := int(ch * 0.86); var asc := fnt.get_ascent(fs); var hh := fnt.get_height(fs)
	for y in cells.size():
		var red: bool = rows[y].get("red", false); var act: bool = rows[y].has("id"); var Y := 10 + y * (ch + gap)
		for x in cols:
			var c: Array = cells[y][x]; var r := Rect2(10 + x * cw + 1, Y, cw - 2, ch); draw_rect(r, face.lightened(0.12) if hot == y else face); var s: String = c[0]
			if s != " ": var w := fnt.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x; draw_string(fnt, Vector2(r.position.x + (r.size.x - w) / 2, Y + (ch - hh) / 2 + asc), s, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color("#ff5128") if red else fg)
			var k: float = c[4]; if k < 1: var h := ch / 2 * absf(cos(k * PI)); draw_rect(Rect2(r.position.x, Y + ch / 2 - (h if k < 0.5 else 0.0), r.size.x, h), Color("#4b2f21"))
			draw_line(Vector2(r.position.x, Y + ch / 2), Vector2(r.end.x, Y + ch / 2), Color("#050404"), 2.0)
			if not act and s == " ": pass
func at(p: Vector2) -> int:
	var y := int((p.y - 6) / (ch + gap)); return y if p.x >= 0 and p.x < size.x and y >= 0 and y < rows.size() and rows[y].has("id") else -1
func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseMotion: var h := at(e.position); if h != hot: hot = h; queue_redraw()
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: hot = at(e.position); queue_redraw()
		else: var h := at(e.position); if h >= 0 and h == hot: picked.emit(h)
