class_name Pc extends Control
## Компьютер: обзор мышью без зажатой кнопки, клавиши, геймпад, выбор кнопок стрелками, полный экран.
## Телефону не мешает: узел создаётся только на ПК (Game._ready).
var g: Node; var ui: UI; var menu: Menu
var sel := -1; var row := -1; var pad := false; var cap := false; var was_cap := false; var last := ""; var stick := false; var rep := 0.0
func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS; ui = g.ui; menu = g.menu; set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	if not quiet() and not D.web: DisplayServer.window_set_min_size(Vector2i(800, 450)); window()
static func quiet() -> bool: return not D.args.get("tool", "pc") in ["pc"] # снимки и ролики: курсор и окно не трогать
static func window() -> void:
	if DisplayServer.get_name() == "headless" or quiet(): return
	var want := DisplayServer.WINDOW_MODE_FULLSCREEN if D.cfg.win else DisplayServer.WINDOW_MODE_WINDOWED
	if DisplayServer.window_get_mode() == want: return
	DisplayServer.window_set_mode(want)
	if not D.cfg.win:
		var sc := DisplayServer.window_get_current_screen(); var r := DisplayServer.screen_get_usable_rect(sc); var w := mini(int(r.size.x * 0.8), int(r.size.y * 0.8 * 16 / 9)); var s := Vector2i(w, w * 9 / 16)
		DisplayServer.window_set_size(s); DisplayServer.window_set_position(r.position + (r.size - s) / 2)
func walking() -> bool: return g.can() and not ui.modal.visible and not menu.visible and not g.splash_on
func key(k: String) -> String: return {"use": "A", "lamp": "X"}[k] if pad else {"use": "E", "lamp": "F"}[k]

## кнопки, которые сейчас можно нажать: карточка поверх всего, иначе стол с документами
func btns() -> Array:
	if menu.visible: return menu.shelf.find_children("*", "Button", true, false) if menu.mode in ["ends", "about"] else []
	var root: Control = ui.modal if ui.modal.visible else ui.desk_p if ui.desk_p.visible else null
	var gd: Guide = g.guide; if gd.visible and gd.mode == "ok": return [] # обучение: клавиши не обходят то, что закрыто для мыши
	return [] if root == null else root.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() and not b.disabled and (not gd.visible or gd.mode != "press" or gd.hr.grow(4).has_point(b.get_global_rect().get_center())))
func plain(b: Button) -> bool: return b.alignment == HORIZONTAL_ALIGNMENT_CENTER

func _process(dt: float) -> void:
	var want: bool = walking() and get_window().has_focus()
	if D.web: web_mouse(want, dt)
	elif want != cap: cap = want; if not quiet(): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if cap else Input.MOUSE_MODE_VISIBLE
	var at := "%s%s%s%d" % [menu.mode, ui.modal.visible, ui.desk_p.visible, ui.desk.get_child_count()]
	if at != last: last = at; sel = -1; row = 0 if pad and menu.visible else -1
	var l := Vector2(Input.get_joy_axis(0, JOY_AXIS_LEFT_X), Input.get_joy_axis(0, JOY_AXIS_LEFT_Y)); var r := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
	if l.length() > 0.22 or r.length() > 0.22: pad = true
	if walking():
		if l.length() > 0.22: g.J = l.limit_length(1.0); stick = true
		elif stick: g.J = Vector2.ZERO; stick = false
		if r.length() > 0.22: var k: float = 0.35 + D.cfg.look * 0.22; g.goal = {}; g.yaw = wrapf(g.yaw - r.x * absf(r.x) * 2.6 * k * dt, -PI, PI); g.pitch = clampf(g.pitch - r.y * absf(r.y) * 1.7 * k * dt, -0.75, 0.6)
	else:
		if stick: g.J = Vector2.ZERO; stick = false
		rep -= dt
		if l.length() < 0.5: rep = 0.0
		elif rep <= 0: rep = 0.28; move(Vector2i(signi(int(l.x * 2)), 0) if absf(l.x) > absf(l.y) else Vector2i(0, signi(int(l.y * 2))))
	if not (cap and was_cap): queue_redraw()
	was_cap = cap

## Браузер прячет курсор только после щелчка, а Esc забирает себе и сам его возвращает.
var asked := false; var miss := 0; var wait_c := 0.0; var free := false; var full_t := 0.0
func web_mouse(want: bool, dt: float) -> void:
	var real := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED; wait_c += dt
	if D.cfg.win and DisplayServer.window_get_mode() != DisplayServer.WINDOW_MODE_FULLSCREEN:
		full_t += dt; if full_t > 1.5: D.cfg.win = 0; menu.punch.queue_redraw()
	else: full_t = 0.0
	if cap and not real: # Esc или другая вкладка
		cap = false; asked = true
		if want: g.pause()
		return
	if not want:
		asked = false
		if real: Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif not real and not asked and not free: asked = true; wait_c = 0.0; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	cap = want and real; if cap: miss = 0
func need_click() -> bool: return D.web and not cap and not free and walking() and wait_c > 0.4
func _input(e: InputEvent) -> void:
	if D.web and not g.splash_on and e is InputEventMouseButton and e.pressed and walking() and not cap and not free:
		if e.button_index == MOUSE_BUTTON_LEFT: miss += 1; wait_c = 0.0; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; free = miss > 3 # браузер не даёт курсор: осмотр с зажатой кнопкой
		done(); return
	if g.splash_on:
		if e is InputEventJoypadButton and e.pressed: pad = true; g.splash_on = false; g.title(); done()
		return
	if e is InputEventMouseMotion:
		if e.device == InputEvent.DEVICE_ID_EMULATION: return
		if e.relative.length() > 2: pad = false
		if cap:
			var k: float = 0.35 + D.cfg.look * 0.22; var d: Vector2 = e.screen_relative; if D.web and d.length() > 500: return  # скачок курсора при захвате
			g.goal = {}; g.yaw = wrapf(g.yaw - d.x * 0.0024 * k, -PI, PI); g.pitch = clampf(g.pitch - d.y * 0.0021 * k, -0.75, 0.6); done()
		elif menu.visible and menu.mode in Menu.BRD:
			row = -1
			for i in menu.list_f.rows.size():
				if line(i).has_point(e.position): row = i
		else: sel = -1
	elif e is InputEventMouseButton and cap:
		if e.pressed and e.button_index == MOUSE_BUTTON_LEFT: hand()
		if e.pressed and e.button_index == MOUSE_BUTTON_RIGHT: g.flash()
		done()
	elif e is InputEventKey and e.pressed:
		pad = false
		if e.keycode == KEY_F11 or e.keycode == KEY_ENTER and e.alt_pressed:
			if not e.echo: D.cfg.win = 0 if D.cfg.win else 1; D.save_cfg(); window(); menu.punch.queue_redraw()
			done(); return
		if e.echo and not e.keycode in [KEY_UP, KEY_DOWN, KEY_LEFT, KEY_RIGHT]: return
		if e.keycode == KEY_ESCAPE: esc(); done(); return
		if walking(): return
		var v: Vector2i = {KEY_UP: Vector2i.UP, KEY_DOWN: Vector2i.DOWN, KEY_LEFT: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT, KEY_W: Vector2i.UP, KEY_S: Vector2i.DOWN, KEY_A: Vector2i.LEFT, KEY_D: Vector2i.RIGHT}.get(e.physical_keycode, Vector2i.ZERO)
		if v != Vector2i.ZERO: move(v); done()
		elif e.keycode in [KEY_ENTER, KEY_KP_ENTER, KEY_SPACE] or e.physical_keycode == KEY_E: ok(); done()
		elif e.keycode >= KEY_1 and e.keycode <= KEY_9 and not menu.visible:
			var B := btns().filter(plain); var i: int = e.keycode - KEY_1
			if i < B.size(): B[i].pressed.emit()
			done()
	elif e is InputEventJoypadButton and e.pressed:
		pad = true; done()
		match e.button_index:
			JOY_BUTTON_START: esc()
			JOY_BUTTON_B: if not walking(): esc(true)
			JOY_BUTTON_A: ok_pad()
			JOY_BUTTON_X, JOY_BUTTON_RIGHT_SHOULDER:
				if g.reading and e.button_index != JOY_BUTTON_X: Book.leaf(g, 1)
				elif walking(): g.flash()
			JOY_BUTTON_LEFT_SHOULDER: if g.reading: Book.leaf(g, -1)
			JOY_BUTTON_DPAD_UP: move(Vector2i.UP)
			JOY_BUTTON_DPAD_DOWN: move(Vector2i.DOWN)
			JOY_BUTTON_DPAD_LEFT: move(Vector2i.LEFT)
			JOY_BUTTON_DPAD_RIGHT: move(Vector2i.RIGHT)
func ok_pad() -> void:
	if walking(): hand()
	else: ok()
func done() -> void: get_viewport().set_input_as_handled()
func hand() -> void: var s: Dictionary = g.near(); if not s.is_empty() and not s.get("off", false): Snd.fx("click"); g.use(s)
## Esc закрывает настройки и паузу; из главного меню случайно не выкидывает
func esc(soft := false) -> void:
	if menu.visible:
		if menu.mode != "main": menu.back()
	elif g.reading and ui.modal.visible: ui.card_close()
	elif not soft and not ui.modal.visible: g.pause()
func ok() -> void:
	if menu.visible:
		if menu.mode in Menu.BRD and row >= 0: menu._pick(row)
		elif menu.mode in ["ends", "about"]: menu.back()
		return
	var B := btns()
	if (ui.modal.visible or g.guide.visible and g.guide.mode == "press") and B.size() == 1: B[0].pressed.emit()
	elif not ui.modal.visible and not g.line.is_empty() and (not g.line.done or g.line.wait): g.tap_say()
	elif sel >= 0 and sel < B.size(): B[sel].pressed.emit()
	elif g.reading and ui.modal.visible: ui.card_close()
func move(v: Vector2i) -> void:
	if walking(): return
	if menu.visible:
		if menu.mode in Menu.BRD: row = posmod((row if row >= 0 or v.y < 0 else -1) + v.y, menu.list_f.rows.size()); Snd.fx("tick"); menu.list_f.hot = row
		elif menu.mode in ["ends", "about"]: menu.shelf.scroll_vertical += v.y * 90
		elif menu.mode == "set": sets(v)
		return
	if ui.modal.visible and v.y and is_instance_valid(ui.card_s) and ui.card_b.size.y > ui.card_s.size.y + 4: ui.card_s.scroll_vertical += v.y * 60 # длинный лист листается стрелками
	var B := btns(); if B.is_empty(): return
	if sel < 0 or sel >= B.size(): sel = 0; return
	var o: Rect2 = B[sel].get_global_rect(); var best := -1; var bd := 1e9; var d := Vector2(v)
	for i in B.size():
		if i == sel: continue
		var q: Vector2 = B[i].get_global_rect().get_center() - o.get_center(); var along := q.dot(d); if along < 6: continue
		var c := along + absf(q.dot(d.orthogonal())) * 2.2; if c < bd: bd = c; best = i
	if best >= 0: sel = best; Snd.fx("tick"); if ui.desk_p.visible and not ui.modal.visible: ui.desk_s.ensure_control_visible(B[sel])
func sets(v: Vector2i) -> void:
	var p: Punch = menu.punch; row = clampi((row if row >= 0 else 0 if v.y else 0) + (v.y if row >= 0 else 0), 0, p.ROWS.size())
	if v.x == 0 or row >= p.ROWS.size(): Snd.fx("tick"); return
	var q: Array = p.ROWS[row]; var lo := 0; var hi: int = 5 if q[2] is int else q[2].size() - 1
	if q[0] == "look": lo = 1
	var n := clampi(int(D.cfg[q[0]]) + v.x, lo, hi); if n != int(D.cfg[q[0]]): p.set_v(q[0], n)

func line(i: int) -> Rect2: var r := menu.list_f.line(i); r.position += menu.list_f.global_position; return r
func _draw() -> void:
	if g.splash_on: return
	if need_click():
		var t := D.t("Щёлкни, чтобы осмотреться"); var w := ui.head.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 26).x; var o := size / 2 + Vector2(-w / 2, 60); draw_rect(Rect2(o - Vector2(16, 30), Vector2(w + 32, 44)), Color(UI.INK, 0.9)); draw_string(ui.head, o, t, HORIZONTAL_ALIGNMENT_LEFT, -1, 26, UI.CREAM); return
	if cap or quiet() and walking(): draw_circle(size / 2, 2.6, UI.INK); draw_circle(size / 2, 1.6, UI.CREAM); return
	if menu.visible:
		if menu.mode == "set" and row >= 0:
			var p: Punch = menu.punch
			if row >= p.ROWS.size(): draw_rect(Rect2(p.position + p.stub_r.position, p.stub_r.size), UI.RED, false, 3.0)
			else:
				for s in p.spots: if s[1] == p.ROWS[row][0]: draw_rect(Rect2(p.position + Vector2(s[6] - 8, s[5] + 3), Vector2(p.W / (2 if p.two else 1) - 24, s[4] - 6)), UI.RED, false, 3.0); break
		return
	var B := btns()
	if not pad:
		var n := 0; var fs := 12; var clip: Rect2 = ui.modal_s.get_global_rect() if ui.modal.visible else ui.desk_s.get_global_rect()
		for b in B: if plain(b) and n < 9: n += 1; var q: Vector2 = b.global_position + Vector2(5, 13); if clip.has_point(q): draw_string(ui.F2, q, str(n), HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(b.get_theme_color("font_color"), 0.6))
	if sel >= 0 and sel < B.size(): draw_rect(B[sel].get_global_rect().grow(3), UI.RED, false, 3.0)
func _notification(w: int) -> void:
	if w == NOTIFICATION_APPLICATION_FOCUS_OUT and g and is_inside_tree() and not quiet() and not g.splash_on and ui.bar.visible: g.pause()
