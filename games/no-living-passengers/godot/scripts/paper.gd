class_name Paper extends PanelContainer
## Бумага: билет с отрывным краем и дырками, паспорт, карточка. Рисуется сама.
var kind := "tk"
var base := Color("#e3d7b4")
var edge := Color("#0b0e12")
var punched := []
func _init(k := "tk", pad := 14) -> void:
	kind = k; var s := StyleBoxEmpty.new(); s.set_content_margin_all(pad)
	if k == "tk": s.content_margin_top = pad + 8; s.content_margin_bottom = pad + 6
	add_theme_stylebox_override("panel", s)
func _draw() -> void:
	var w := size.x; var h := size.y; var P := PackedVector2Array(); var r := 5.0; var n := maxi(4, int(w / 16.0)); var st := w / n
	draw_rect(Rect2(5, 7, w, h), Color(0, 0, 0, 0.55))
	if kind == "tk":
		for i in n: P.append_array([Vector2(i * st, 0), Vector2(i * st + st / 2 - r, 0), Vector2(i * st + st / 2, r), Vector2(i * st + st / 2 + r, 0)])
		P.append(Vector2(w, 0))
		for i in range(n, 0, -1): P.append_array([Vector2(i * st, h), Vector2(i * st - st / 2 + r, h), Vector2(i * st - st / 2, h - r), Vector2(i * st - st / 2 - r, h)])
		P.append(Vector2(0, h))
	elif kind == "note": P = PackedVector2Array([Vector2(0, 3), Vector2(w * 0.3, 0), Vector2(w - 2, 4), Vector2(w, h - 6), Vector2(w - 18, h), Vector2(3, h - 3)])
	else: P = PackedVector2Array([Vector2(8, 0), Vector2(w - 8, 0), Vector2(w, 8), Vector2(w, h - 8), Vector2(w - 8, h), Vector2(8, h), Vector2(0, h - 8), Vector2(0, 8)])
	draw_colored_polygon(P, base)
	if kind == "wire": var hh: float = get_child(0).get_child(0).size.y + 15.0 if get_child_count() and get_child(0).get_child_count() else 34.0; draw_colored_polygon(PackedVector2Array([Vector2(8, 0), Vector2(w - 8, 0), Vector2(w, 8), Vector2(w, hh), Vector2(0, hh), Vector2(0, 8)]), Color("#c5331f")); draw_line(Vector2(0, hh), Vector2(w, hh), edge, 2.0)
	P.append(P[0]); draw_polyline(P, edge, 2.0)
	var dk := base.darkened(0.08)   # волокна и тень сгиба
	for i in range(4 if kind == "wire" else 0, int(h / 9.0)): var y := i * 9.0 + 6; var x := fmod(i * 73.7, maxf(1, w - 60)); draw_line(Vector2(x + 8, y), Vector2(x + 8 + fmod(i * 31.3, 46), y), dk, 1.0)
	if kind in ["sheet", "book"]: # гравюрная рамка: штриховка гуще к правому нижнему углу, двойная линейка, уголки
		var a := 3.0; var ink := Color(edge, 0.5); var x0 := 7.0
		while x0 < w + h: # косые штрихи только по кромке
			var m := 6.0 if int(x0 / 7.0) % 3 else 11.0; var b := h - 8.0; if x0 < w - 8: draw_line(Vector2(x0, b), Vector2(minf(w - 8, x0 + m), b - minf(m, w - 8 - x0)), ink, 2.0)
			else: var yy := b - (x0 - w + 8); if yy > 26: draw_line(Vector2(w - 8, yy), Vector2(w - 8 - m, yy + m) if yy + m < b else Vector2(w - 8 - (b - yy), b), ink, 2.0)
			x0 += 7.0
		draw_rect(Rect2(8, 8, w - 16, h - 16), edge, false, a); draw_rect(Rect2(13, 13, w - 26, h - 26), Color(edge, 0.7), false, 1.0)
		for q: Vector2 in [Vector2(8, 8), Vector2(w - 8, 8), Vector2(8, h - 8), Vector2(w - 8, h - 8)]: draw_rect(Rect2(q - Vector2(7, 7), Vector2(14, 14)), edge); draw_rect(Rect2(q - Vector2(3, 3), Vector2(6, 6)), UI.RED)
	if kind == "book": # переплёт: корешок и край стопки листов
		for i in 3: draw_line(Vector2(w + 2 + i * 3, 12 + i * 2), Vector2(w + 2 + i * 3, h - 4 + i * 2), base.darkened(0.25) if i % 2 else edge, 2.0)
	if kind == "pp": draw_line(Vector2(w / 2, 4), Vector2(w / 2, h - 4), dk, 2.0)
	for q in punched: draw_circle(q, 7, edge)
