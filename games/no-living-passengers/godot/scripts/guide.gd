class_name Guide extends Control
## Первый раз в игре: первого пассажира и первую ночь проходим за руку. Записка говорит одно дело, рамка показывает куда.
## Три вида записок: «прочти и коснись», «нажми именно это» (остальное закрыто), «сделай сам» (ничего не закрыто). Часы всё это время стоят.
var g: Node; var ui: UI
var txt := ""; var mode := ""; var hole := Callable(); var until := Callable(); var w: Wait; var k := 0.0; var my := -1; var n := 0
var only := -1; var hold := false; var dead := false; var seen := {}; var hr := Rect2(); var box := Rect2(); var skip := Rect2(); var eat := false; var world := false; var turn := 0; var side := 0; var L := PackedStringArray()
func _ready() -> void: set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_STOP; visible = false
static func on() -> bool: return D.cfg.learn and (not D.args.has("tool") or D.args.has("learn"))
func block() -> bool: return mode in ["ok", "press"]
func say(t: String, m: String, h := Callable(), u := Callable(), in_world := false) -> bool:
	if dead or my != g.run: return false
	txt = t; mode = m; hole = h; until = u; world = in_world; k = 0.0; n += 1; w = Wait.new(); D.lg("ПОДСКАЗКА", t, 1.0); Snd.fx("paper", 0.0, -6.0); _process(0.0); await w.val(); return not dead and my == g.run
func next() -> void:
	if mode == "": return
	mode = ""; visible = false; hole = Callable(); until = Callable(); w.done()
func stop() -> void: dead = true; only = -1; hold = false; next()
func off() -> void: D.cfg.learn = 0; D.save_cfg()
func _process(dt: float) -> void:
	if mode == "": visible = false; return
	if my != g.run: stop(); return
	if until.is_valid() and until.call(): next(); return
	visible = not ui.modal.visible and not g.menu.visible and ui.shut < 0.5; k += dt; turn = 0; hr = hole.call() if hole.is_valid() else Rect2(); _place(); queue_redraw()
func _place() -> void:
	var s := ui.safe; var fs := int(18 * ui.big); var bw := minf(s.size.x - 28, 430.0); L = ui.hud._lines(txt, bw - 36, fs); var tw := 0.0; for q in L: tw = maxf(tw, ui.F2.get_string_size(q, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x)
	bw = maxf(minf(bw, tw + 36), 250.0); var bh := L.size() * (fs + 6) + (62.0 if mode == "ok" else 34.0); var x := s.get_center().x - bw / 2; var y := s.position.y + ui.hud.h + 26
	if ui.land and ui.desk_p.visible: x = minf(x, ui.desk_p.get_global_rect().position.x - bw - 14) # лёжа стол справа: записка не лезет на кнопки
	if hr.size.x > 0 and not world:
		x = clampf(hr.get_center().x - bw / 2, s.position.x + 14, s.end.x - bw - 14); y = hr.end.y + 34
		if y + bh > s.end.y - 44: y = hr.position.y - bh - 26
		if y < s.position.y + 70: y = clampf(hr.get_center().y - bh / 2, s.position.y + 78, s.end.y - bh - 50); x = hr.position.x - bw - 26 if hr.get_center().x > s.get_center().x else hr.end.x + 26; x = clampf(x, s.position.x + 14, s.end.x - bw - 14)
	box = Rect2(x, y, bw, bh); var sw := ui.F2.get_string_size(D.t("Пропустить обучение"), HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * ui.big)).x + 22; skip = Rect2(box.end.x - sw, box.end.y + 5, sw, 32); if hr.size.x > 0 and skip.intersects(hr.grow(8)): skip.position.y = box.position.y - 37
func _has_point(p: Vector2) -> bool:
	if skip.has_point(p): return true
	if mode == "free" or ui.bar_menu.get_global_rect().has_point(p): return false
	return mode == "ok" or not hr.grow(4).has_point(p)
func _gui_input(e: InputEvent) -> void:
	accept_event()
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT and not e.pressed:
		if skip.has_point(e.position):
			Snd.fx("click"); off(); stop()
			if g.on: (g.rules_p if g.room == "perron" else g.rules_n).call()
		elif mode == "ok" and k > 0.35: Snd.fx("click"); next()
## мышь захвачена или играют с клавиш и геймпада
func _input(e: InputEvent) -> void:
	if mode != "ok" or not visible or k < 0.35: return
	var yes: bool = e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ENTER, KEY_SPACE, KEY_E, KEY_KP_ENTER] or e is InputEventJoypadButton and e.pressed and e.button_index == JOY_BUTTON_A or e is InputEventMouseButton and e.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if yes: get_viewport().set_input_as_handled(); Snd.fx("click"); next()
func _draw() -> void:
	var a := minf(1.0, k * 5.0); var sh := Color(0.02, 0.03, 0.04, 0.6 * a); var h := hr.grow(7)
	if block():
		if hr.size.x > 0: draw_rect(Rect2(0, 0, size.x, h.position.y), sh); draw_rect(Rect2(0, h.end.y, size.x, size.y - h.end.y), sh); draw_rect(Rect2(0, h.position.y, h.position.x, h.size.y), sh); draw_rect(Rect2(h.end.x, h.position.y, size.x - h.end.x, h.size.y), sh)
		else: draw_rect(Rect2(Vector2.ZERO, size), Color(sh, 0.35 * a))
	var b := 0.5 + 0.5 * sin(k * 5.0)
	if world and turn != 0: # цель за краем экрана: большая стрелка, куда повернуться
		var c := Vector2(ui.safe.end.x - 34 + b * 10 if turn > 0 else ui.safe.position.x + 34 - b * 10, ui.safe.position.y + ui.safe.size.y * 0.42); var T := PackedVector2Array([c + Vector2(-34 * turn, -34), c + Vector2(-34 * turn, 34), c]); draw_colored_polygon(T, UI.RED); T.append(T[0]); draw_polyline(T, UI.CREAM, 3.0)
	if hr.size.x > 0:
		if not world: var P := Hud.cham(h.grow(b * 4), 9.0); P.append(P[0]); draw_polyline(P, UI.RED, 4.0); P = Hud.cham(h.grow(b * 4 + 4), 11.0); P.append(P[0]); draw_polyline(P, UI.CREAM, 1.5)
		else: var c := Vector2(hr.get_center().x, hr.position.y - 16 - b * 12); var T := PackedVector2Array([c + Vector2(-20, -30), c + Vector2(20, -30), c]); draw_colored_polygon(T, UI.RED); T.append(T[0]); draw_polyline(T, UI.CREAM, 3.0)
	var r := box; r.position.y += (1.0 - a) * 14; var fs := int(18 * ui.big); UI.hud_plate(self, r, UI.CREAM, UI.INK, 8.0, 2.5); draw_rect(Rect2(r.position + Vector2(8, 0), Vector2(r.size.x - 16, 7)), UI.RED)
	for i in L.size(): draw_string(ui.F2, r.position + Vector2(18, 20 + fs * 0.85 + i * (fs + 6)), L[i], HORIZONTAL_ALIGNMENT_LEFT, -1, fs, UI.INK)
	if mode == "ok": var t := D.t("Понятно"); var f := int(20 * ui.big); var tw := ui.head.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, f).x; var q := Rect2(r.end.x - tw - 58, r.end.y - 41, tw + 46, 31); UI.hud_plate(self, q, UI.BROWN, UI.INK, 5.0, 2.0, false); draw_string(ui.head, q.position + Vector2(10, 16 + f * 0.34), t, HORIZONTAL_ALIGNMENT_LEFT, -1, f, UI.CREAM); var x := q.end.x - 16 + b * 3; draw_colored_polygon(PackedVector2Array([Vector2(x - 8, q.position.y + 9), Vector2(x + 3, q.position.y + 16), Vector2(x - 8, q.position.y + 23)]), UI.AMBER)
	draw_rect(skip, Color(UI.INK, 0.8)); draw_string(ui.F2, skip.position + Vector2(11, 21), D.t("Пропустить обучение"), HORIZONTAL_ALIGNMENT_LEFT, -1, int(14 * ui.big), UI.CREAM)

# ---------- куда показывать
func at(x: float, y: float, z: float) -> Rect2:
	var q: Vector3 = g.w3.project(Vector3(x, y, z)); turn = 0
	if q.z < 0 or q.x < 0.02 or q.x > 0.98: side = side if side != 0 else 1 if (g.w3.cam.global_transform.affine_inverse() * Vector3(x, y, z)).x > 0 else -1; turn = side; return Rect2() # сторону держим, пока цель не покажется: иначе за спиной стрелка скачет
	side = 0; return Rect2(Vector2(q.x, clampf(q.y, 0.24, 0.8)) * ui.size - Vector2(18, 18), Vector2(36, 36))
func bt(t: String) -> Rect2:
	for b in ui.desk.find_children("*", "Button", true, false): if b.text.begins_with(t): return b.get_global_rect()
	return Rect2()
func pap(kind: String) -> Rect2:
	for p in ui.desk.find_children("*", "", true, false): if p is Paper and p.kind == kind: return p.get_global_rect()
	return Rect2()
func rest(f: Callable) -> bool: # подождать, пока само случится
	while not dead and my == g.run and not f.call(): await get_tree().process_frame
	return not dead and my == g.run

# ---------- первая станция
func station(p: Dictionary) -> void:
	my = g.run; dead = false; n = 0; hold = true; only = p.id; var a: Dictionary = g.act_of(p); var mob: bool = D.mob or D.args.has("joy"); var d0: float = g.dist; var y0: float = g.yaw; var pad: bool = g.pc != null and g.pc.pad; var sv := func() -> bool: return not g.sv.is_empty() and g.sv.p == p
	var out := func() -> bool: return p.st != "wait" or sv.call() and g.sv.over
	await say(D.t("Это джойстик. Сдвинь его пальцем вверх, чтобы идти.") if mob else D.t("Чтобы идти, наклоняй левый стик.") if pad else D.t("Чтобы идти, нажимай W, A, S, D."), "free", func(): return Rect2(ui.joy_o - Vector2(70, 70), Vector2(140, 140)) if mob else Rect2(), func(): return g.dist > d0 + 0.7 or g.busy)
	y0 = g.yaw
	await say(D.t("Чтобы осмотреться, веди пальцем по правой половине экрана.") if mob else D.t("Чтобы осмотреться, наклоняй правый стик.") if pad else D.t("Чтобы осмотреться, двигай мышь."), "free", Callable(), func(): return absf(wrapf(g.yaw - y0, -PI, PI)) > 0.3 or g.busy)
	while not dead and my == g.run and not g.busy: # отвернулся или ушёл — снова показываем, к кому идти
		await say(D.t("Подойди к человеку, над которым красная метка. Можно просто коснуться его.") if mob else D.t("Подойди к человеку, над которым красная метка."), "free", func(): return at(a.x, 1.95, a.z), func(): return g.busy or g.near().get("id", "") == "p%d" % p.id, true)
		await say(D.t("Нажми «Проверить», чтобы попросить билет и паспорт.") if mob else D.t("Нажми A, чтобы попросить билет и паспорт.") if pad else D.t("Нажми E или левую кнопку мыши, чтобы попросить билет и паспорт."), "free", func(): return ui.act_r if ui.act.show else Rect2(), func(): return g.busy or g.near().get("id", "") != "p%d" % p.id)
	if not await rest(func(): return sv.call() and ui.desk_p.visible and ui.desk_k >= 1.0 or p.st != "wait"): return
	await say(D.t("Билет. Имя должно быть как в паспорте. Число сегодняшнее: %s.") % g.today(), "ok", pap.bind("tk"), out)
	await say(D.t("Паспорт. Имена совпадают? О любой строке можно спросить: просто нажми на неё."), "ok", pap.bind("pp"), out)
	await say(D.t("Бумаги бывают и у мертвецов. Нажми «Стекло»: поднесёшь зеркальце к губам пассажира. Это займёт 10 секунд стоянки."), "press", func(): return bt(D.t("Стекло")), func(): return p.used.has("breath") or out.call())
	await rest(func(): return p.chips.size() > 0 and not g.sv.busy or out.call())
	await say(D.t("Запотело: человек живой. Если стекло чистое, перед тобой попутчик, то есть мертвец. Таких в вагон не пускай."), "ok", func(): return Rect2(ui.chips.get_child(0).get_global_rect()) if ui.chips.get_child_count() else Rect2(), out)
	await say(D.t("Имя верное, число верное, человек живой. Нажми «Впустить»."), "press", func(): return bt(D.t("Впустить")), out)
	await rest(func(): return bt(D.t("Купе %d").left(4)).size.x > 0 or p.st != "wait")
	await say(D.t("Выбери купе. Ехать до рассвета, там людей заберут сани. Кому не веришь, того посади отдельно и ночью запри на замок."), "free", Callable(), func(): return p.st != "wait")
	await rest(func(): return g.can())
	if not dead and my == g.run: g.sec = 180.0; g.clock_ui()
	await say(D.t("Это твои часы. Стоянка три минуты. Когда красный круг исчезнет, поезд уйдёт."), "ok", func(): return ui.hud.watch_r)
	await say(D.t("Остальных проверь так же. Ларёк в конце перрона. Закончишь раньше, нажми «Отправить поезд» у двери вагона. Правила в журнале: кнопка меню справа вверху."), "ok", func(): return ui.bar_menu.get_global_rect())
	if my == g.run: only = -1; hold = false
# ---------- первая ночь
func night() -> void:
	my = g.run; dead = false; seen = {}; var mob: bool = D.mob or D.args.has("joy"); var pad: bool = g.pc != null and g.pc.pad; var hd := ui.hud; var cell := func(i: int) -> Rect2: return Rect2(hd.belt_x + hd.belt_c * i, hd.belt_r.position.y, hd.belt_c, hd.belt_r.size.y)
	await rest(func(): return g.ui.info.visible and hd.task == g.task_now() and hd.task_t > 1.3) # записка-задание должна приехать, потом на неё показываем
	await say(D.t("Здесь, вверху, всегда написано, что делать дальше."), "ok", func(): return hd.task_r)
	await say(D.t("Слева направо: жар в печке, уголь, чай, батарейки, замки. Печка и батарейки мигают, когда кончаются."), "ok", func(): return hd.belt_r)
	look(3.8, 3.0, -0.2)
	await say(D.t("Вот бак с чаем. Угощай пассажиров: живые чай пьют, а попутчик только держит кружку."), "ok", func(): return at(3.5, 1.2, 3.08), Callable(), true)
	look(2.2, 1.5, -0.3, Vector2(2.24, 0.42)) # Густав стоит сбоку и печку не загораживает
	await say(D.t("А вот печка. Когда она гаснет, люди мёрзнут, поэтому вовремя подбрасывай в неё уголь."), "ok", func(): return at(2.19, 1.15, 1.5), Callable(), true)
	var on_st := func() -> bool: return g.near().get("id", "") == "stove"
	var c0: int = g.G.coal; var fin := func() -> bool: return g.busy or g.G.coal != c0 or g.room != "w7"
	if c0 and g.G.heat < 2.4: # пусть первый раз подбросит сам
		while not dead and my == g.run and not fin.call():
			if not on_st.call(): await say(D.t("Подойди к печке."), "free", func(): return at(2.19, 1.15, 1.5), func(): return on_st.call() or fin.call(), true)
			else: await say(D.t("Подбрось сейчас: нажми кнопку «Подбросить угля».") if mob else D.t("Подбрось сейчас: нажми A.") if pad else D.t("Подбрось сейчас: нажми E или левую кнопку мыши."), "free", func(): return ui.act_r if ui.act.show else Rect2(), func(): return fin.call() or not on_st.call())
		await rest(func(): return g.can())
	await say(D.t("Говори с людьми. Красная метка над человеком или купе значит, что там нужна твоя помощь."), "ok")
## повернуть взгляд игрока к тому, о чём речь
func look(x: float, z: float, p := 0.0, to := Vector2.INF) -> void:
	if g.room != "w7" or not g.can(): return
	var x0: float = g.X; var z0: float = g.Z; var e := Vector2(x0, z0) if to == Vector2.INF else to; var y0: float = g.yaw; var dy := wrapf(atan2(x - e.x, z - e.y) - y0, -PI, PI); var p0: float = g.pitch; g.goal = {}; var tw := create_tween(); tw.tween_method(func(k: float): g.X = lerpf(x0, e.x, k); g.Z = lerpf(z0, e.y, k); g.yaw = y0 + dy * k; g.pitch = lerpf(p0, p, k), 0.0, 1.0, 0.7 if e.x == x0 else 1.1).set_trans(Tween.TRANS_SINE)
## один раз, когда случилось впервые; ждёт, пока руки свободны
func once(id: String, t: String, h := Callable(), still := Callable()) -> void:
	if not on() or g.G.night > 0 or seen.has(id): return
	if my != g.run: my = g.run; dead = false
	seen[id] = 1
	if not await rest(func(): return g.can() and mode == ""): return
	if still.is_valid() and not still.call(): return
	await say(t, "ok", h)
