extends Control
## No Living Passengers. Ход игры: перрон (3 минуты) → купе → ночь (ходишь по поезду) → утро → следующая станция.
const LANE := {"w7": 0.75, "w6": 1.0, "w5": 1.5, "w8": 1.5, "loco": 1.4}
const FRESH := {"night": 0, "money": 20, "strikes": 0, "coal": 2, "tea": 3, "batt": 5, "locks": 1, "found": {}, "pages": {}, "poster": -1, "look": {}, "mir": -1, "glebN": -1, "glove": 0, "dark": 0, "saved": 0, "left": 0, "died": 0, "thrown": 0, "kept": 0, "mercy": 0.0, "tele": 0, "met": {}, "vera": "", "faces": {"m06": 1, "f05": 1, "m12": 1, "m16": 1, "f14": 1, "f04": 1, "m07": 1, "f10": 1, "m11": 1, "f17": 1}, "hunts": 0, "stows": 0, "guests": [], "shifts": [], "home": {}, "cold": 0, "tim": 0, "glass": 0, "coal8": 0, "timTruth": 0, "helpers": 0, "nora": -1}
var sc := Scares.new() # ночные страшилки
var a3 := Act3.new() # Нора в вагоне, Зюдпорт, последняя ночь
const NIGHT := 190.0
var S: Dictionary
var w3: World
var view: TextureRect
var post: ShaderMaterial
var ui: UI
var menu: Menu
var G: Dictionary = {}
var run := 0
var clock_on := false
var sec := 0.0
var warned := false
var time_up := Callable()
var line: Dictionary = {}
var zoom := Callable()
var lit := false; var dim := false; var scare_n := -1
var tick_t := 0.0
var glitch := 0.0
# ходьба
var on := false; var busy := false; var moving := false; var room := "w7"; var X := 2.0; var Z := 1.0; var yaw := 0.0; var pitch := 0.0; var dist := 0.0
var goal: Dictionary = {}; var hold := ""; var beam := 0.0; var items: Array = []; var act: Array = []; var doors := {}; var task := ""; var hunting := false
var shot: Dictionary = {}; var focus: Dictionary = {}; var talk_p: Dictionary = {}; var cut := true
var T := 0.0; var drain := 0.0; var knock_d: Dictionary = {}; var ev: Array = []; var clock_s := ""; var night_end: Wait; var kills: Array = []
var spots_f := Callable(); var tick_f := Callable(); var cancel := Callable()
var J := Vector2.ZERO; var touches := {}; var step_n := 0; var spots_c: Array = []; var ambi: AudioStreamPlayer; var next_amb := 5.0
var C := {"x": 2.0, "y": 1.6, "z": 1.0, "yaw": 0.0, "pitch": 0.0, "fov": 1.1, "ox": 0.0, "oy": 0.0, "d": 1.0}
var res_k := 1.0; var pal_was := ""; var gl_was := -1.0; var end_k := ""

var guide: Guide
func _ready() -> void:
	S = D.S; sc.g = self; randomize(); if D.args.has("seed"): seed(int(D.args.seed))
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	view = TextureRect.new(); view.set_anchors_and_offsets_preset(PRESET_FULL_RECT); view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; view.texture_filter = TEXTURE_FILTER_NEAREST; view.mouse_filter = MOUSE_FILTER_IGNORE; post = ShaderMaterial.new(); post.shader = load("res://shaders/post.gdshader"); inked = SubViewport.new(); inked.disable_3d = true; inked.render_target_update_mode = SubViewport.UPDATE_ALWAYS; inked.gui_disable_input = true; add_child(inked); w3 = World.new(); inked.add_child(w3); var ink := TextureRect.new(); ink.set_anchors_and_offsets_preset(PRESET_FULL_RECT); ink.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; ink.stretch_mode = TextureRect.STRETCH_SCALE; ink.texture_filter = TEXTURE_FILTER_NEAREST; ink.texture = w3.get_texture(); ink.material = post; inked.add_child(ink); ink_r = ink; view.texture = inked.get_texture(); add_child(view) # гравюру кладём в размере мира, а на большой экран она только растягивается: монитор 4К не грузит видеокарту
	ui = UI.new(); add_child(ui); ui.said.connect(tap_say); ui.menu_pressed.connect(pause); ui.before = prep; menu = Menu.new(); menu.game = self; add_child(menu)
	if not D.mob and not D.args.has("joy") and DisplayServer.get_name() != "headless": pc = Pc.new(); pc.g = self; add_child(pc)
	w3.lazy = not D.args.has("tool") or D.args.has("watch"); guide = Guide.new(); guide.g = self; guide.ui = ui; add_child(guide)
	get_tree().root.size_changed.connect(fit); apply_ori(); hz_cap(); gfx_cfg(); fit.call_deferred()
	if D.args.has("tool") and not D.again: var t: Node = load("res://dev/tool.gd").new(); t.set("game", self); add_child(t)
	elif D.again:
		D.again = false; var to: String = D.after; D.after = ""; ui.set_shut(1.0)
		if to == "cont" and D.load_k("save") is Dictionary: play_cont()
		else:
			title()
			if to == "set": menu.open("set"); if pc: pc.row = 0
	else: await warm(); splash()

# ---------- экран
func apply_ori() -> void:
	if D.mob and not D.web: DisplayServer.screen_set_orientation([DisplayServer.SCREEN_SENSOR, DisplayServer.SCREEN_SENSOR_PORTRAIT, DisplayServer.SCREEN_SENSOR_LANDSCAPE][int(D.cfg.ori)])
func fit() -> void:
	var r := get_tree().root; var s := Vector2(r.size); var land := s.x > s.y * 1.1; var want := (Vector2i(1120, 630) if pc else Vector2i(960, 540)) if land else Vector2i(540, 960)
	if r.content_scale_size != want: r.content_scale_size = want
	res()
	if ui: ui.fit(); menu.fit()
## размер картинки мира; hq — доля чёткости высокой графики: тяжёлая сцена чуть мягче, зато плавно
var hq := 1.0
func res() -> void:
	var s := Vector2(get_tree().root.size); var land := s.x > s.y * 1.1
	var q := (330.0 / s.y if land else 270.0 / s.x) * res_k; if w3.hi: q = minf(1.0, 900.0 / s.y if land else 620.0 / s.x) * hq
	for i in bloom.size(): bloom[i].size = Vector2i(maxi(16, int(s.x * q / (4.0 + 4.0 * mini(i, 1)))), maxi(16, int(s.y * q / (4.0 + 4.0 * mini(i, 1))))); var pr: Vector2 = Vector2.ONE / Vector2(bloom[i - 1].size) if i else Vector2.ONE / Vector2(s * q); (bloom[i].get_child(0).material as ShaderMaterial).set_shader_parameter("px", [pr, Vector2(pr.x, 0), Vector2(0, pr.y)][i])
	w3.size = Vector2i(maxi(64, int(s.x * q)), maxi(64, int(s.y * q))); inked.size = w3.size
## графика: «авто» сама ищет, где игра идёт плавно; не помогло (экран сам на 30 кадров) — возвращает красоту
var inked: SubViewport; var pf := {"n": 0, "t": 0.0, "was": 0.0, "bad": 0, "off": false}
var ink_r: TextureRect; var bloom: Array[SubViewport] = []
func gfx(n: int) -> void:
	ui.close_m.set_shader_parameter("fine", n < 0); w3.quality(n); res_k = [1.0, 0.85, 0.72, 0.58][maxi(n, 0)]; pf.n = 0; pf.t = -0.7
	if (n < 0) != (post.shader.resource_path.ends_with("hi.gdshader")): post.shader = load("res://shaders/post_hi.gdshader" if n < 0 else "res://shaders/post.gdshader"); pal_was = ""; gl_was = -1.0
	view.texture_filter = TEXTURE_FILTER_LINEAR if n < 0 else TEXTURE_FILTER_NEAREST; ink_r.texture_filter = view.texture_filter
	if n < 0 and bloom.is_empty(): # яркое → четверть размера → размыть вдоль и поперёк
		for i in 3:
			var b := SubViewport.new(); b.disable_3d = true; b.gui_disable_input = true; b.render_target_update_mode = SubViewport.UPDATE_ALWAYS; var r := TextureRect.new(); r.set_anchors_and_offsets_preset(PRESET_FULL_RECT); r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; r.texture_filter = TEXTURE_FILTER_LINEAR; r.texture = w3.get_texture() if i == 0 else bloom[i - 1].get_texture()
			var m := ShaderMaterial.new(); m.shader = load("res://shaders/bloom.gdshader"); m.set_shader_parameter("part", mini(i, 1)); r.material = m; b.add_child(r); inked.add_child(b); inked.move_child(b, 1 + i); bloom.append(b)
	elif n >= 0: for b in bloom: b.queue_free()
	if n >= 0: bloom.clear()
	else: post.set_shader_parameter("glow", bloom[2].get_texture())
	fit()
func gfx_cfg() -> void: hq = 1.0; pf = {"n": 0, "t": 0.0, "was": 0.0, "bad": 0, "off": false}; gfx([-1 if not D.cfg.hino and not (D.web and D.mob) and DisplayServer.get_name() != "headless" and not D.args.has("tool") else 0, 2, 0, -1][int(D.args.get("gfx", D.cfg.gfx))]) # «авто»: сначала красиво; не тянет — шаг вниз
func perf(dt: float) -> void:
	if D.cfg.gfx and D.cfg.gfx != 3 or pf.off or D.args.has("tool") or D.args.has("bot") or not get_window().has_focus(): return
	var now := Time.get_ticks_usec(); dt = (now - int(pf.get("last", now))) / 1e6; pf.last = now # настоящее время кадра: в _process оно уже срезано до 0,1
	if dt > 0.24 and not pf.get("long", false): pf.long = true; return # одна заминка — загрузка комнаты; подряд — тормоза
	pf.long = dt > 0.24
	pf.t += dt; if pf.t <= dt: pf.n = 0; return
	pf.n += 1; if pf.t < (0.8 if w3.level < 0 else 1.6) or pf.n < 12: return
	var ms: float = pf.t / pf.n * 1000.0; pf.n = 0; pf.t = 0.0
	if D.args.has("pflog"): print("ПЛАВНОСТЬ %.1f мс, уровень %d, чёткость %.2f, картинка %s, хуже подряд %d" % [ms, w3.level, hq, w3.size, pf.bad])
	if pf.was > 0.0: pf.bad = pf.bad + 1 if ms > pf.was * 0.94 else 0; pf.was = 0.0
	hz(ms)
	if w3.level < 0: # высокая: тяжело — сразу чуть мягче картинка; на самой мягкой не держит — обычная, и больше не пробуем
		if ms > tgt * 1.12:
			pf.calm = 0.0; if pf.get("try", 0.0) > 0.0: pf.top = hq - 0.12 # только что пробовали чётче, и не потянул: выше не поднимаем
			pf.try = 0.0
			if hq > 0.65: hq -= 0.12; res(); pf.t = -0.25
			elif ms > tgt * 1.3: pf.bad += 1 # «высокую» выбрали сами — остаётся высокой, меняется только чёткость
			if pf.bad >= 3 and not D.cfg.gfx: pf.bad = 0; hq = 1.0; D.cfg.hino = 1; D.save_cfg(); gfx(0)
		else:
			pf.bad = 0; pf.calm = pf.get("calm", 0.0) + 0.8; pf.try = maxf(0.0, pf.get("try", 0.0) - 0.8)
			if pf.calm > 20.0 and hq < 0.99 and hq + 0.11 < pf.get("top", 1.0): hq = minf(1.0, hq + 0.12); pf.calm = 0.0; pf.try = 6.0; res(); pf.t = -0.25
		return
	if ms < (20.5 if w3.level < 2 or not D.mob else 27.0): return
	if w3.level == 0: pf.base = ms
	if pf.bad >= 2: pf.off = true; gfx(0 if ms > float(pf.get("base", ms)) * 0.9 else w3.level); return # не помогло совсем — красота обратно; помогло раньше — так и остаёмся
	if w3.level < 3: pf.was = ms; gfx(w3.level + 1)
## экран на 120 кадров: рисуем 60, иначе телефон греется и через несколько минут сам сбавляет ход
var hz_n := 0; var tgt := 16.7 # сколько мс на кадр у этого экрана (быстрее 60 не гонимся)
func hz_cap() -> void:
	var hzs := DisplayServer.screen_get_refresh_rate(); if hzs > 25.0: tgt = 1000.0 / minf(hzs, 60.0)
	if D.mob and not D.web and DisplayServer.screen_get_refresh_rate() > 100.0: Engine.max_fps = 60
func hz(ms: float) -> void: # в браузере частоту экрана не узнать, только измерить
	if not (D.web and D.mob) or Engine.max_fps: return
	hz_n = hz_n + 1 if ms < 10.5 else 0; if hz_n >= 2: Engine.max_fps = 60
## люди и комната готовятся, пока экран закрыт штрихом: раньше они распаковывались в первом же кадре, и игра замирала на полсекунды при каждом выходе на перрон
var prep_n := 0
func prep() -> void:
	prep_n += 1; var me := prep_n; var free: bool = not shot.is_empty() or G.is_empty(); var r: String = shot.get("room", "perron0") if free else rid(); var L: Array = shot.get("actors", []).map(func(a): return a.look)
	if not G.is_empty(): for a: Dictionary in act: if not free or a.room != "perron": L.append(a.look)
	Fig.want(L); if r != w3.room: Fig.want_tex(w3.room_tex(r))
	Fig.NEED = L.size() * 6 + 36; w3.hold = true; w3.render_target_update_mode = SubViewport.UPDATE_DISABLED; var t0 := Time.get_ticks_msec(); var nf := 0 # мир за штрихом не рисуем: видеокарта и кадры — заготовке
	while not Fig.pump(24.0):
		nf += 1; if Time.get_ticks_msec() - t0 > 300: ui.wheel(not menu.visible)
		if D.args.has("watch"): OS.delay_msec(4) # замер заминок: как в игре, по кадрам
		elif D.args.has("tool") and not D.args.has("due"): OS.delay_msec(2); continue # в проверках ждём на месте: число кадров одинаковое, и прохождение с тем же семенем повторяется
		await get_tree().process_frame
		if me != prep_n: return
	if D.args.has("due"): print("ЗАГОТОВКА %s людей %d: %d мс, кадров %d" % [r, L.size(), Time.get_ticks_msec() - t0, nf])
	w3.hold = false; w3.render_target_update_mode = SubViewport.UPDATE_ALWAYS; cut = true; for i in 2: await get_tree().process_frame # первый показ — тоже под штрихом: видеокарта получает рисунки здесь
	if me == prep_n: ui.wheel(false); pf.t = -0.4
func _exit_tree() -> void: Fig.stop()
## заранее, пока игрок читает лист: кто понадобится дальше
func ahead(L: Array) -> void: Fig.want(L)
func coming(N: int) -> Array: # кто точно будет на следующей станции и в вагоне
	var L := ["gleb"]; if N > 6: return L
	for k in Folk.PLAN[N] + Folk.GUESTS[N].filter(func(i): return i < G.guests.size()).map(func(i): return G.guests[i]): if k.length() > 2: L.append(S.cast[k].get("look", k))
	if N < S.sellers.size() and S.sellers[N]: L.append(S.sellers[N].get("look", S.sellers[N].key))
	return L
var read_t := 0.0
func idle_prep(dt: float) -> void:
	read_t = read_t + dt if ui.modal.visible or intro_on else 0.0
	if Fig.Q.is_empty() and Fig.RUN.is_empty(): return
	if Fig.THREADS: Fig.pump()
	elif not w3.late.is_empty(): Fig.pump(1.0) # кто-то ждёт появления
	elif read_t > 0.8 and Engine.get_process_frames() % 3 == 0: Fig.pump(1.0)
var intro_on := false
## разогрев: пока экран чёрный, каждая краска, лампа и тень показываются по разу. Иначе видеокарта собирает их посреди игры, и та замирает
func warm() -> void:
	var bl := ColorRect.new(); bl.color = Color("#0b0e12"); bl.set_anchors_and_offsets_preset(PRESET_FULL_RECT); add_child(bl); var l := ui._lab(24, UI.CREAM, true); l.text = D.t("Топим печь…"); l.set_anchors_and_offsets_preset(PRESET_FULL_RECT); l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER; l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER; bl.add_child(l); warming = true
	for r: String in ["perron0", "w7", "w5", "w6", "w8", "loco"]:
		var L := []; for i in 2: L.append({"key": "z%d" % i, "look": "widow", "sd": 4, "x": [3.4, 6.2][i], "z": 1.5, "pose": "stand", "size": 1.0, "puff": r == "perron0", "tracks": r == "perron0", "p": {}})
		for b in 2: set_shot({"room": r, "wide": true, "actors": L, "cam": still(1.6, 1.6, 1.4, 1.5), "st": {"beam": 1.0 - b, "hold": ["lamp", "tea"][b], "power": 1.0, "doors": {0: 1.0, 1: 1.0}, "items": [{"t": "mark", "x": 3.0, "y": 1.0, "z": 1.2}, {"t": "box", "x": 3.2, "y": 0.8, "z": 1.6}], "me": [1.6, 1.4, 1.5, 0.0] if r == "perron0" else []}}); await get_tree().process_frame; await get_tree().process_frame
	await warm_ui(); warming = false; pf.t = -1.0; bl.queue_free(); if D.web: JavaScriptBridge.eval("window.NLP_READY=1")
var warming := false
## первый лист и первый стол с документами тоже открываются заранее, под заставкой: буквы и бумага готовятся один раз
func warm_ui() -> void:
	bar_z(true); G = FRESH.duplicate(true); var p := Folk.random("H", G); serve(p, man(p, 3, 1)); var m := sv
	for i in 2: await get_tree().process_frame
	_fin(m, "later"); sv = {}; ui.clr(); ui.card(D.t("НОЧЬ %d. %s") % [1, S.stations[0].to_upper()], S.sled, [{"t": D.t("Дальше"), "c": "go"}], "", plan(0, [], "", false))
	for i in 2: await get_tree().process_frame
	ui.modal.get_meta("w").done(); ui.modal.visible = false; ui.chips_clr(); ui.bar.visible = false; G = {}; bar_z(false)
func bar_z(on: bool) -> void: ui.modulate.a = 0.004 if on else 1.0 # не ноль: иначе движок ничего не нарисует и не подготовит

func _notification(w: int) -> void:
	if w == NOTIFICATION_WM_GO_BACK_REQUEST:
		if menu and menu.visible: menu.back()
		elif reading and ui.modal.visible: ui.card_close()
		elif ui and (ui.bar.visible or is_instance_valid(fin)): pause()
	if w == NOTIFICATION_APPLICATION_PAUSED and ui and ui.bar.visible and menu: pause()
	if w == NOTIFICATION_APPLICATION_PAUSED or w == NOTIFICATION_WM_WINDOW_FOCUS_OUT: J = Vector2.ZERO; touches.clear(); if ui: ui.joy_on = false; ui.joy_k = Vector2.ZERO

func _process(dt: float) -> void:
	dt = minf(dt, 0.1); perf(dt); idle_prep(dt); mouths(dt); var stopped: bool = ui.modal.visible or menu.visible or guide.block()
	if clock_on and not stopped and not guide.hold: sec -= dt * rate(); clock_ui()
	walk_tick(dt, stopped); camera(dt); w3.aim(C); clocks(); w3.sync(state(), dt); overlay(dt); ambient(dt)
	if w3.R.has("pal") and pal_was != str(w3.R.pal): pal_was = str(w3.R.pal); var p := D.pal(w3.R.pal); for i in 5: post.set_shader_parameter("p%d" % i, p[i])
	if glitch != gl_was: gl_was = glitch; post.set_shader_parameter("glitch", glitch)
	glitch = maxf(0.0, glitch - dt * 0.05)

func overlay(dt: float) -> void:
	tick_t += dt
	if ui.info.visible and (busy or not on): ui.info.visible = false
	ui.hud.visible = not menu.visible; ui.modulate.a = 0.0 if cine == run else 1.0
	if zoom.is_valid(): zoom.call()
	elif ui.close.visible: ui.show_close(null, 0, 1, 1, "night")

func ambient(dt: float) -> void: # вагон гудит на ходу, на перроне ветер; изредка порыв, скрип или гудок вдалеке
	var free: bool = not shot.is_empty() or G.is_empty(); var r: String = shot.get("room", "perron0") if free else rid(); var out: bool = menu.visible or bool(D.W.rooms[r].out); var go: float = shot.get("st", {}).get("speed", 1.0) if free else 0.0 if G.night == 6 else 1.0
	Snd.bed("" if r == "splash" else "yard" if out else "train" if go > 0.1 else "", dt, 1.0 if out else 1.25 if r == "loco" else 1.0, 1.0 if resting and G.heat > 0.02 else 0.0 if free or not r in ["w7", "loco"] or r == "w7" and float(G.get("heat", 0.0)) <= 0.02 else clampf(1.15 - Vector2(X - (2.2 if r == "w7" else 5.6), Z - 1.6).length() / 3.6, 0.0, 1.0))
	next_amb -= dt
	if next_amb > 0: return
	next_amb = randf_range(11, 22)
	if r == "splash": return
	if out: Snd.fx("wind", 0, -13, randf_range(0.85, 1.1))
	elif go > 0.1: var q := randf(); Snd.fx("creak" if q < 0.7 else "whistle" if q > 0.9 else "wind", 0, -17.0 if q < 0.7 else -25.0, randf_range(0.85, 1.1))

# ---------- время
func alive_run(my: int) -> bool: return my == run
func wait_s(s: float) -> void: await get_tree().create_timer(s, false).timeout
func rate() -> float: return [0.55, 0.65, 0.7, 0.7, 0.65, 0.7, 0.75][G.night] * (0.5 if D.cfg.slow else 1.0) * (0.5 if not line.is_empty() and not line.done else 1.0)
func clock_ui() -> void:
	var s := maxi(0, ceili(sec)); ui.hud.ck = "%d:%02d" % [s / 60, s % 60]; ui.hud.sec = sec; ui.hud.tot = maxf(ui.hud.tot, sec)
	if sec < 30 and not warned: warned = true; Snd.fx("whistle")
	if sec <= 0 and clock_on: clock_on = false; if time_up.is_valid(): time_up.call()
func buzz(ms: int) -> void:
	if not D.cfg.vib: return
	if pc:
		if pc.pad: Input.start_joy_vibration(0, 0.4, 0.6, ms / 1000.0)
	else: Input.vibrate_handheld(ms)
func today() -> String: return "%s.%d" % [S.days[G.night], int(S.year)]
func top(st: String, ck := false) -> void: ui.top(st, ck, G.strikes, G.money); if ck: clock_ui()

# ---------- речь: текст, голос и рот идут по одному времени
func mouths(dt: float) -> void:
	if line.is_empty() or reading: return
	if line.done: # сказано и ответа не ждут: дочитал — окно само уходит; за проверкой документов ответ висит, пока не тронешь
		if not line.wait and not (not sv.is_empty() and not sv.over and ui.desk_p.visible): line.hold -= dt; if line.hold <= 0: line = {}; ui.say_p.visible = false; ui.layout()
		return
	line.t += dt; var e: Array = line.ev
	while line.k < e.size() and e[line.k][0] <= line.t: line.vis = e[line.k][2]; line.n = e[line.k][1] + 1; line.k += 1
	if line.p is Dictionary: line.p.vis = line.vis if line.vis != "" else "m0"
	ui.say_t.visible_characters = line.n
	if line.t >= line.dur: end_line()
func end_line() -> void:
	if line.is_empty() or line.done: return
	line.done = true; Snd.shut(); if line.p is Dictionary: line.p.vis = ""
	ui.say_t.visible_characters = -1
	if line.wait: ui.say_wait = true
	else: line.w.done()
func say(p: Variant, text: String, wt := false, vo := {}) -> void:
	if G.is_empty(): return
	hush(); var isp := p is Dictionary; if isp: text = Folk.fem(text, p.get("g", "m"), text_nb(p))
	var v: Dictionary = vo if not vo.is_empty() else Folk.voice(p) if isp else {"g": "m", "pitch": 0.74, "id": "radio"} if p == D.t("Радио") else {"mute": true, "pitch": 1.45}
	ui.say_show(p.name if isp else p, text); var sp := Snd.speak(text, v); var w := Wait.new(); line = {"p": p if isp else null, "ev": sp.ev, "dur": sp.dur, "t": 0.0, "k": 0, "n": 0, "vis": "", "wait": wt, "done": false, "w": w, "hold": 1.4 + text.length() * 0.04}
	if D.args.has("bot"): line.dur = 0.05
	await w.val()
func tap_say() -> void:
	if line.is_empty(): return
	if not line.done: end_line(); return
	var l := line; line = {}; ui.say_p.visible = false; ui.layout(); l.w.done()
func hush() -> void:
	var l := line; line = {}; ui.say_p.visible = false
	if l.is_empty(): return
	Snd.shut(); if l.p is Dictionary: l.p.vis = ""
	l.w.done()

# ---------- меню
func pause() -> void:
	if is_instance_valid(fin): fin.stop(); return # в концовке Esc и «назад» — пропустить сцену
	if ui.modal.visible or menu.visible or G.is_empty(): return
	touches.clear(); joy_home(); menu.open("pause")
func route_map() -> Route: return Route.new(G.night, S.stations, S.route, ui.head, ui.big)
func book() -> void:
	reading = true; Snd.hold = true; await Book.open(self)
	reading = false; Snd.hold = false

# ---------- ходьба
func rid() -> String: return "perron%d" % G.night if room == "perron" else room
func rm(id := "") -> Dictionary: return D.W.rooms[id if id != "" else rid()]
static func cab_of(x: float, z: float) -> int: return -1 if z < 1.4 else int((x - 5) / 2) if x > 5 and x < 13 else 9 if x < 5 else -1
static func mid_x(c: int) -> float: return 4.0 if c == 9 else 6.0 + c * 2
func shut_cab(q: Array) -> bool: return q.size() > 4 and room == "w7" and G.cab[int(q[4])].lock
func walkable(x: float, z: float) -> bool:
	for q: Array in rm().walk: if x >= q[0] - 0.001 and x <= q[2] + 0.001 and z >= q[1] - 0.001 and z <= q[3] + 0.001 and not shut_cab(q): return true
	return false
func route(r: String, x0: float, z0: float, x1: float, z1: float) -> Array:
	if r == "perron": return [Vector2(x1, z1)]
	var L: float = LANE[r]
	if r == "w7":
		var a := cab_of(x0, z0); var b := cab_of(x1, z1); if a == b and a != -1: return [Vector2(x1, z1)]
		var o := []; if a != -1: o.append_array([Vector2(mid_x(a), minf(z0, 2.2)), Vector2(mid_x(a), L)])
		if b != -1: o.append_array([Vector2(mid_x(b), L), Vector2(mid_x(b), 2)])
		else: o.append(Vector2(x1, L))
		o.append(Vector2(x1, z1)); return o
	return [Vector2(x0, L), Vector2(x1, L), Vector2(x1, z1)]
func stand(s: Dictionary) -> Vector2:
	var b := Vector2(X, Z); var bd := 99.0; var L: float = LANE.get(room, Z)
	for q: Array in rm().walk:
		if shut_cab(q): continue
		var p := Vector2(clampf(s.x, q[0], q[2]), clampf(s.z, q[1], q[3])); var d := p.distance_to(Vector2(s.x, s.z)); if d < bd - 0.01: bd = d; b = p
	if bd < 0.8:
		var bx := 0.0 if room == "w7" and cab_of(b.x, b.y) != -1 else signf(X - s.x) if absf(X - s.x) > 0.001 else 1.0; var v := Vector2(bx, L - s.z); if v.length() < 0.01: v = Vector2(1, 0)
		var q := Vector2(s.x, s.z) + v.normalized() * 0.95; if walkable(q.x, q.y): b = q
		elif walkable(s.x + bx * 0.95, b.y): b = Vector2(s.x + bx * 0.95, b.y)
	return b
func go_spot(s: Dictionary) -> void: var p := stand(s); goal = {"way": route(room, X, Z, p.x, p.y), "id": s.id}

var look_t := -1.0
func walk_tick(dt: float, stopped: bool) -> void:
	if not on: return
	moving = false
	if not stopped and not busy:
		var kx := float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)); var ky := float(Input.is_physical_key_pressed(KEY_W) or Input.is_physical_key_pressed(KEY_UP)) - float(Input.is_physical_key_pressed(KEY_S) or Input.is_physical_key_pressed(KEY_DOWN))
		yaw -= (float(Input.is_physical_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_LEFT))) * 2.1 * dt
		var m := Vector2(J.x + kx, -J.y + ky)
		if m.length() > 0.12: goal = {}; var k := minf(1.0, m.length()) / m.length() * 1.9 * dt; var s := sin(yaw); var c := cos(yaw); go1((s * m.y - c * m.x) * k, (c * m.y + s * m.x) * k)
		elif not goal.is_empty(): auto(dt)
		if moving and look_t >= 0.0 and tick_t - look_t > 0.7: pitch *= exp(-dt * 2.2) # на телефоне взгляд на ходу сам возвращается к лицам
		if moving and int(dist / 0.72) != step_n: step_n = int(dist / 0.72); Snd.fx("snow" if room == "w8" or room == "perron" and Z > float(rm().get("hard", 0.0)) else "step", 0, -4)
	give_way(dt); doors_tick(dt)
	if not stopped and tick_f.is_valid(): tick_f.call(dt * 9.0 if resting else dt * 0.3 if busy else dt)
	if on and not busy and spots_f.is_valid(): spots_c = spots_f.call(); walk_ui()
	elif ui.joy_show or ui.act.show: ui.act.show = false; ui.lamp.show = false; ui.joy_show = false; ui.info.visible = false; ui.walk.queue_redraw()
## люди не прозрачные: проводник обходит того, кто стоит на дороге
func around(n: Vector2) -> Vector2:
	var r := 0.34 if room == "w7" else 0.5; var me := Vector2(X, Z)
	for a in act:
		if a.room != room or a.pose == "sit" or a.has("climb") or a.has("lurk") or a.get("hunt", false): continue
		var b := Vector2(a.x, a.z); var v := n - b; var d := v.length()
		if d < r and d < me.distance_to(b): n = b + (v / d if d > 0.02 else Vector2(0, 1)) * r
	return n
## на перроне кто-то идёт прямо на проводника: тот сам отступает в сторону, лицо не упирается в экран
func give_way(dt: float) -> void:
	if room != "perron" or not focus.is_empty() or not shot.is_empty() or ui.modal.visible: return
	for a in act:
		if a.room != room or not a.get("moving", false) or a.has("climb"): continue
		var v := Vector2(X - a.x, Z - a.z); var d := v.length(); if d >= 1.0 or d < 0.01: continue
		var f := Vector2(sin(a.get("face", 0.0)), cos(a.get("face", 0.0))); if v.dot(f) < -0.3: continue
		var s := v - f * v.dot(f); s = s.normalized() if s.length() > 0.05 else Vector2(f.y, -f.x); var m := (s + v / d * 0.5).normalized() * minf(1.0 - d, 1.4 * dt)
		if walkable(X + m.x, Z + m.y): X += m.x; Z += m.y
		else: m = -(s - v / d).normalized() * m.length(); if walkable(X + m.x, Z + m.y): X += m.x; Z += m.y
func home_floor() -> void:
	if walkable(X, Z): return
	var bd := 1e9; var b := Vector2(X, Z)
	for q: Array in rm().walk:
		if shut_cab(q): continue
		var p := Vector2(clampf(X, q[0], q[2]), clampf(Z, q[1], q[3])); var d := p.distance_to(Vector2(X, Z)); if d < bd: bd = d; b = p
	X = b.x; Z = b.y
func go1(dx: float, dz: float) -> void:
	home_floor()
	var a := Vector2(X, Z); var n := around(a + Vector2(dx, dz)); dx = n.x - X; dz = n.y - Z
	if walkable(X + dx, Z + dz): X += dx; Z += dz
	elif walkable(X + dx, Z): X += dx
	elif walkable(X, Z + dz): Z += dz
	var d := a.distance_to(Vector2(X, Z)); if d > 0.0005: dist += d; moving = true
func auto(dt: float) -> void:
	var left := 1.9 * dt
	while goal.way.size() > 0 and left > 0:
		var q: Vector2 = goal.way[0]; var v := q - Vector2(X, Z); var d := v.length(); if d < 0.03: goal.way.pop_front(); continue
		var m := minf(d, left); yaw += wrapf(atan2(v.x, v.y) - yaw, -PI, PI) * minf(1, dt * 6); var to := Vector2(X, Z) + v / d * m; var n := around(to); if n != to and walkable(n.x, n.y) and goal.get("st", 0.0) < 0.8: goal.st = goal.get("st", 0.0) + (dt if n.distance_to(q) > d - m * 0.3 else 0.0); to = n
		X = to.x; Z = to.y; dist += m; left -= m; moving = true
	if goal.way.size() > 0: return
	var s: Dictionary = {}; for q: Dictionary in spots_c: if q.id == goal.get("id", ""): s = q
	if s.is_empty(): yaw = goal.get("yaw", yaw); goal = {}; return
	var ty := atan2(s.x - X, s.z - Z); var e := wrapf(ty - yaw, -PI, PI); if absf(e) > 0.12: yaw += e * minf(1, dt * 8); return
	yaw = ty; goal = {}; if Vector2(s.x - X, s.z - Z).length() < s.get("r", 1.6) + 0.5: use(s)
func doors_tick(dt: float) -> void:
	if room != "w7" or not G.has("cab"): return
	for i in 4:
		var cx := 6.0 + i * 2; var me: bool = not G.cab[i].lock and absf(X - cx) < 0.75 and (Z > 1.05 or cos(yaw) > 0.4); var np := false
		for a in act: if a.room == "w7" and a.get("moving", false) and absf(a.x - cx) < 0.5 and a.z > 0.8 and a.z < 2.4: np = true
		var t := 1.0 if me or np else 0.0; var d: float = doors.get(i, 0.0); if t > 0 and d == 0.0: Snd.fx("slide", 0, -6)
		doors[i] = clampf(d + (1.0 if t > 0 else -1.0) * dt * 3.2, 0, 1)
func near() -> Dictionary:
	var b := {}; var bd := 9.0
	for s: Dictionary in spots_c:
		var v := Vector2(s.x - X, s.z - Z); var d := v.length(); if d > s.get("r", 1.6): continue
		var a := absf(wrapf(atan2(v.x, v.y) - yaw, -PI, PI)); if a > 0.8 and d > 0.45: continue
		var k: float = a + d * 0.22 + s.get("pri", 0.0); if k < bd: bd = k; b = s
	return b
func use(s: Dictionary) -> void:
	if busy or s.is_empty() or s.get("off", false): return
	busy = true; goal = {}; joy_home(); var my := run; await s.go.call()
	if my == run: busy = false; if on: walk_view()
func walk_view() -> void:
	if G.is_empty(): return
	zoom = Callable(); shot = {}; focus = {}
func look_at_p(a: Dictionary) -> void:
	zoom = Callable(); shot = {}; var v := Vector2(X - a.x, Z - a.z); var d := maxf(v.length(), 0.01); var k := clampf(d, 0.85, 1.25); focus = a; a.cam = Vector2(a.x, a.z) + v / d * k; yaw = atan2(-v.x, -v.y); pitch = 0
func set_shot(o: Dictionary) -> void: zoom = Callable(); focus = {}; o.t0 = tick_t; shot = o
static func still(x: float, y: float, z: float, ya: float, pi := 0.0, fov := 1.1) -> Callable: return func(_t): return {"x": x, "y": y, "z": z, "yaw": ya, "pitch": pi, "fov": fov}
static func man(p: Dictionary, x: float, z: float, o := {}) -> Dictionary:
	var a := {"p": p, "key": "p" + str(p.get("id", p.look)), "look": p.look, "sd": p.get("sd", 3), "x": x, "z": z, "pose": "stand", "size": 0.95 if p.get("g", "m") == "f" else 1.0, "room": ""}; a.merge(o, true); return a
func gleb_shot(gl: Dictionary) -> void: set_shot({"room": "w7", "wide": false, "actors": [man(gl, 2.84, 1.36)], "cam": still(2.5, 1.4, 0.24, -0.02, -0.12, 1.2)})

var was_shot := false; var reading := false
func camera(dt: float) -> void:
	var f := ui.area(); var s := ui.size; var ox := 2 * f.get_center().x / s.x - 1; var oy := 1 - 2 * f.get_center().y / s.y; var t: Dictionary; var k := 1.0; var land := s.x > s.y
	if not shot.is_empty():
		t = shot.cam.call(tick_t - shot.t0); var wd: bool = shot.get("wide", false); t.ox = 0.0 if wd else ox; t.oy = 0.0 if wd else oy; t.d = 1.1
	elif not focus.is_empty():
		var a := focus; var h := 1.145 if a.pose == "sit" else 1.545; var v := Vector2(a.x, a.z) - a.cam as Vector2; var d := v.length(); var ppm := minf(f.size.y / 0.72, f.size.x * 0.94 / 0.62); var q := clampf(2 * d * ppm / minf(s.x, s.y), 1.3, 5.0)
		t = {"x": a.cam.x, "y": h * a.size + 0.06 + a.get("y", 0.0), "z": a.cam.y, "yaw": atan2(v.x, v.y), "pitch": -0.05 + a.get("dip", 0.0), "fov": 2 * atan(1 / q), "ox": ox, "oy": oy, "d": d}; k = 1 - exp(-dt * 8)
	else:
		t = {"x": X, "y": 1.6 - duck + (absf(sin(dist * 4.36)) * 0.028 if moving else 0.0), "z": Z, "yaw": yaw, "pitch": pitch, "fov": 1.12 if land else 1.0, "ox": ox if land and busy and ui.desk_p.visible else 0.0, "oy": 0.0, "d": 1.0}; k = 1 - exp(-dt * (9 if Vector2(C.x - X, C.z - Z).length() > 0.5 or absf(C.fov - t.fov) > 0.05 else 24))
	if was_shot or cut: k = 1.0
	if not shot.is_empty() and shot.has("ease") and tick_t - shot.t0 < 1.4: k = 1 - exp(-dt * 6)
	cut = false; was_shot = not shot.is_empty(); for q in ["x", "y", "z", "pitch", "fov", "ox", "oy", "d"]: C[q] += (t[q] - C[q]) * k
	C.yaw += wrapf(t.yaw - C.yaw, -PI, PI) * k; C.roll = (sin(tick_t * 0.8) * 0.004 if room != "perron" else 0.0) + float(t.get("roll", 0.0))

func power() -> float: return 0.03 if sc.dark > 0.0 else 1.0 if lit else 0.1 if int(G.get("dark", 0)) == 2 else (0.45 if randf() < 0.06 else 0.16) if hunting else (0.42 if G.dark else 0.66 if G.get("shift", "") == "dark" else 1.0) * (0.75 if G.get("heat", 1.0) <= 0 else 1.0)
func state() -> Dictionary:
	if not shot.is_empty() or G.is_empty():
		var o := {"room": shot.get("room", "perron0"), "actors": shot.get("actors", []), "power": 1.0}; o.merge(shot.get("st", {}), true); return o
	var r := rid(); var dk := bool(rm(r).dark); var lit: bool = beam > 0 or dk and G.batt > 0 or aim_l; var I := []
	for i in items: if i.room == room: I.append({"x": i.x, "z": i.z, "y": i.y, "t": "page" if i.k is int else "key" if str(i.k).begins_with("key") else "box"})
	if room == "w7" and not sc.thing.is_empty(): I.append(sc.thing)
	if room == "w7": I.append_array(a3.things)
	if room == "w7" and cup_on: I.append({"t": "cup", "x": 3.5, "y": 0.82, "z": 3.085, "ya": 0.9})
	if on and not busy: for s: Dictionary in spots_c: if s.get("mark", false): I.append({"x": s.x, "z": s.z, "y": s.get("my", 1.95), "t": "mark"})
	return {"room": r, "actors": act.filter(func(a): return a.room == room and (room == "perron" or Vector2(a.x - C.x, a.z - C.z).length() > (0.62 if focus.is_empty() else 0.42))), "items": I, "doors": doors, "locked": G.cab.map(func(c): return c.lock) if G.has("cab") else [0, 0, 0, 0], "power": 1.0 if room == "perron" else power(), "gain": 0.12 if room == "perron" and sc.dark > 0.0 else 1.0, "beam": 1.0 if lit else 0.0, "mv": mv, "hold": "lamp" if aim_l else "" if not focus.is_empty() or zoom.is_valid() or not mine.is_empty() and mine.key == "" else "lamp" if lit else hold, "step": dist, "me": [X, Z, yaw, dist] if room == "perron" else [], "mine": mine, "palm": G.get("box", {}).has("palm"), "side": ui.dw() / ui.size.x * 0.5 if aim_l and ui.land and ui.desk_p.visible else 0.0, "lift": (ui.size.y - ui.desk_p.position.y) / ui.size.y if aim_l and not ui.land and ui.desk_p.visible else (ui.pad_h + ui.size.y - ui.safe.end.y) / ui.size.y if ui.pad_h > 0 else (ui.size.y - ui.safe.end.y + 50.0) / ui.size.y if ui.info.visible and hold != "" and ui.size.x < 1300 else 0.0, "heat": G.get("heat", 1.5)}

# ---------- управление: слева джойстик, справа осмотр, касание — подойти
func can() -> bool: return on and not busy and not ui.modal.visible and not menu.visible and not guide.block()
func joy_home() -> void:
	J = Vector2.ZERO; ui.joy_k = Vector2.ZERO; ui.joy_on = false; ui.layout()
	for k in touches: touches[k].j = false; touches[k].far = true
func _unhandled_input(e: InputEvent) -> void:
	if splash_on:
		if (e is InputEventMouseButton or e is InputEventScreenTouch or e is InputEventKey) and e.is_pressed(): splash_on = false; title()
		return
	if e is InputEventScreenTouch:
		if e.pressed: press(e.index, e.position, true)
		else: release(e.index, e.canceled)
	elif e is InputEventScreenDrag: drag(e.index, e.position)
	elif e is InputEventMouseButton and e.device != InputEvent.DEVICE_ID_EMULATION and e.button_index == MOUSE_BUTTON_LEFT:
		if e.pressed: press(99, e.position, false)
		else: release(99, false)
	elif e is InputEventMouseMotion and e.device != InputEvent.DEVICE_ID_EMULATION and touches.has(99): drag(99, e.position)
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode in [KEY_SPACE, KEY_ENTER] and not line.is_empty(): tap_say()
		elif e.keycode == KEY_ESCAPE: pause()
		elif can() and e.physical_keycode == KEY_E: use(near())
		elif can() and e.physical_keycode == KEY_F: flash()
func press(i: int, p: Vector2, touch: bool) -> void:
	if can():
		if ui.act.show and ui.act_r.grow(8).has_point(p): Snd.fx("click"); use(near()); return
		if ui.lamp.show and ui.lamp_r.grow(8).has_point(p): flash(); return
	var j := can() and touch and p.x < ui.size.x * 0.45 and p.y > ui.size.y * 0.45; for q in touches.values(): if q.j: j = false
	touches[i] = {"p": p, "p0": p, "t": tick_t, "j": j, "far": false}; if j: ui.joy_on = true; if ui.pad_h == 0: ui.joy_o = p
	if j: ui.walk.queue_redraw()
func drag(i: int, p: Vector2) -> void:
	if not touches.has(i): return
	var q: Dictionary = touches[i]; var d: Vector2 = p - q.p; q.p = p; if p.distance_to(q.p0) > 9: q.far = true
	if not can():
		if q.j: joy_home()
		return
	if q.j: J = ((p - q.p0) / 46.0).limit_length(1.0); ui.joy_k = J; ui.walk.queue_redraw()
	elif q.far: goal = {}; look_t = tick_t; var k: float = 0.35 + D.cfg.look * 0.22; yaw = wrapf(yaw - d.x * 0.0068 * k, -PI, PI); pitch = clampf(pitch - d.y * 0.005 * k, -0.75, 0.6)
func release(i: int, canceled: bool) -> void:
	if not touches.has(i): return
	var q: Dictionary = touches[i]; touches.erase(i); if q.j: joy_home(); ui.walk.queue_redraw()
	if not canceled and not q.far and tick_t - q.t < 0.45: tap(q.p0)
func tap(p: Vector2) -> void:
	if not line.is_empty(): var over: bool = line.done and not line.wait; tap_say(); if not over: return
	if not can(): return
	var b := {}; var bd := 74.0
	for s: Dictionary in spots_c:
		var q := w3.project(Vector3(s.x, s.get("y", 1.2), s.z)); if q.z < 0: continue
		var v := Vector2(q.x, q.y) * ui.size - p; v.y *= 0.6; var id := str(s.id)
		if id in ["gleb", "sell", "shop"] or id.begins_with("p") and id.substr(1, 1).is_valid_int(): # человек: касаться можно всей фигуры, от шапки (и метки над ней) до ног
			var hi := w3.project(Vector3(s.x, 2.1, s.z)).y * ui.size.y - 50; var lo := w3.project(Vector3(s.x, 0.1, s.z)).y * ui.size.y; v.y = 0.0 if p.y > hi and p.y < lo else 0.6 * minf(absf(p.y - hi), absf(p.y - lo))
		var d := v.length() + q.z * 5; if d < bd: bd = d; b = s
	if not b.is_empty():
		if Vector2(b.x - X, b.z - Z).length() < b.get("r", 1.6) and not b.get("off", false): use(b)
		else: go_spot(b)
		return
	var sp := p / ui.size * Vector2(w3.size); var o := w3.cam.project_ray_origin(sp); var n := w3.cam.project_ray_normal(sp); if n.y > -0.06: return
	var h := o + n * (-o.y / n.y); var st := stand({"x": h.x, "z": h.z}); goal = {"way": route(room, X, Z, st.x, st.y)}
func burn() -> void: # уголь кончился — последний огонь на ночь, чтобы было куда бежать
	var my := run; G.used.crate = 1; G.money -= mini(5, G.money); Snd.fx("knock"); await stoke("w", "r"); if my != run: return
	G.heat = 0.6; ui.slip(D.t("ОГОНЬ"), D.t("Ящик горит. Второго сегодня нет.")); await shut_stove()
func _coal() -> void:
	var my := run; G.coal -= 1; await stoke("s", "s0"); if my != run: return
	G.heat = minf(3, G.heat + 1.6); await shut_stove()
func chased(a: Dictionary) -> bool: return a.get("hunt", false) and not a.flee and a.get("me", false)
func can_whistle() -> bool: return G.batt < 1 and hunting and room == "w7" and act.any(func(a): return a.get("hunt", false) and not a.flee and not a.get("me", false))
func whistle() -> void: # фонарь сел, а он идёт за пассажиром: свистнуть, увести на себя и довести до огня
	Snd.fx("pea"); buzz(60)
	for a in act: if a.get("hunt", false) and not a.flee: a.me = true; a.vic = {}; a.way = []; a.aim = 0.0; a.eat = 0.0; a.wait = 0.0
	ui.slip(D.t("СВИСТОК"), D.t("Попутчик идёт на тебя. Отступай к печке!") if G.heat > 0.15 else D.t("Попутчик идёт на тебя. Печка остыла: разожги её!"))
func flash() -> void:
	if not busy and on and can_whistle(): whistle(); return
	if busy or not on or G.batt < 1 or beam > 0 or room == "perron" or rm().dark: return  # в тёмных вагонах фонарь и так горит
	if not hunting or room != "w7": # светить просто так можно даром
		beam = 1.6; Snd.fx("click"); if not lamp_told: lamp_told = true; ui.slip(D.t("ФОНАРЬ"), D.t("Заряд не потрачен. Свет нужен, когда ночью кто-то выйдет в коридор."))
		return
	beam = 1.6; Snd.fx("click"); if not shine() and hunting and room == "w7" and act.any(func(a): return a.get("hunt", false) and not a.flee):
		if not missed: missed = true; G.batt += 1
		ui.slip(D.t("МИМО"), D.t("Подойди ближе и посмотри прямо на него."))
func walk_ui() -> void:
	var s := near(); var out := room == "perron"; ui.act = {"t": (pc.key("use") + " · " if pc and not s.is_empty() else "") + s.get("t", ""), "s": s.get("s", ""), "off": s.get("off", false), "show": not s.is_empty(), "i": "talk" if not out and str(s.get("id", "")).begins_with("p") and s.get("id", "") != "piano" and not str(s.get("id", "")).begins_with("pg") else Icon.of(str(s.get("id", "")))}; ui.lamp = {"t": (pc.key("lamp") + " · " if pc else "") + D.t("Фонарь"), "s": D.t("заряд %d") % G.batt if G.batt else D.t("сел"), "off": G.batt < 1, "show": not out and not rm().dark}; if not out and can_whistle(): ui.lamp.t = (pc.key("lamp") + " · " if pc else "") + D.t("Свисток"); ui.lamp.s = D.t("отвлечь"); ui.lamp.off = false; ui.lamp.i = "whistle"
	elif not out and G.batt < 1 and hunting and room == "w7" and act.any(chased): ui.lamp.s = D.t("беги к печке") if G.heat > 0.15 else D.t("разожги печку")
	ui.joy_show = D.mob or D.args.has("joy"); if ui.pad_h == 0 and ui.joy_show and not ui.land: ui.layout()
	ui.info.visible = true; ui.hud.set_task(task if out else task_now()); var kit := {} if out else {"fire": G.heat}; for k in ["coal", "tea", "batt", "locks"]: kit[k] = G[k]
	ui.hud.set_kit(kit)
	ui.walk.queue_redraw()

func send(a: Dictionary, x: float, z: float) -> void:
	if a.pose == "sit" and not a.has("cab"): a.pose = "stand" # с лавки купе встаёт в step()
	a.way = route(a.room, a.x, a.z, x, z)
## дверь купе узкая: пока один в проёме, другой ждёт
func door_busy(a: Dictionary, w: Array) -> bool:
	var inn: bool = a.z < 1.25; var c := -1
	if inn:
		for q: Vector2 in w: if q.y > 1.4: c = cab_of(q.x, q.y)
	elif a.z > 2.2 and w.any(func(q: Vector2): return q.y < 1.4): c = cab_of(a.x, a.z)
	if c < 0 or c > 3 or inn and absf(a.x - mid_x(c)) > 0.8: return false
	return act.any(func(o: Dictionary) -> bool: return o != a and o.room == "w7" and o.pose != "sit" and absf(o.x - mid_x(c)) < 0.95 and o.z > 1.25 and (inn or o.z < 2.2))
func step(a: Dictionary, v: float, dt: float) -> bool:
	var w: Array = a.get("way", []); var me := Vector2(a.x, a.z)
	if a.pose == "sit": # встаёт: стопы на месте, корпус вперёд и вверх
		var s: Vector2 = World.seat(a.cab)[a.seat]; a.sitk = maxf(0.0, a.get("sitk", 1.0) - dt / 0.7); var p: Vector2 = front(s).lerp(s, smoothstep(0.0, 1.0, a.sitk)); a.x = p.x; a.z = p.y; a.moving = false; a.lift = 0; a.v = 0.0
		if a.sitk <= 0.0: a.pose = "stand"; a.face = PI / 2 if front(s).x > s.x else -PI / 2
		return false
	while w.size() > 0 and me.distance_to(w[0]) < (0.02 if w.size() == 1 else 0.2): w.pop_front() # углы срезает, как живой
	if w.is_empty() or v <= 0.0: a.moving = false; a.lift = 0; a.v = 0.0; return w.is_empty()
	if a.room == "w7" and not a.get("hunt", false) and not a.get("flee", false) and door_busy(a, w): a.moving = false; a.lift = 0; a.v = 0.0; return false
	var rest := 0.0; var q0 := me; for q: Vector2 in w: rest += q0.distance_to(q); q0 = q
	if not a.get("moving", false): # длина шага под путь: начинает и кончает со стопами вместе
		a.sl = clampf(rest / (maxf(1.0, roundf(rest / (0.57 + 0.32 * v) * 2.0)) * 0.5), 0.4, 1.5); a.dist = (floorf(a.get("dist", 0.0) / 0.46) + 0.5) * 0.46; a.v = 0.0; a.turn = false
	var to: Vector2 = w[0] - me; var ya := atan2(to.x, to.y); var tr := dt * (6.0 if v < 1.4 else 10.0); a.face = a.get("face", ya) + clampf(wrapf(ya - a.get("face", ya), -PI, PI), -tr, tr)
	a.v = move_toward(a.get("v", 0.0), minf(v * clampf(cos(ya - a.face) * 1.3, 0.0, 1.0), 0.25 + rest * 4.0), dt * 6.0 * v); var left: float = a.v * dt
	while w.size() > 0 and left > 0:
		var q: Vector2 = w[0]; var d := Vector2(a.x, a.z).distance_to(q); if d < 0.02: w.pop_front(); continue
		var m := minf(d, left); a.x += (q.x - a.x) / d * m; a.z += (q.y - a.z) / d * m; a.dist = a.get("dist", 0.0) + m * 0.92 / a.sl; left -= m
	if not a.get("hunt", false) and (a.room != "w7" or a.z < 1.25): # расходится со встречными: берёт вправо или мимо того, кто стоит
		var R := Vector2(cos(a.face), -sin(a.face)); var F := Vector2(sin(a.face), cos(a.face)); var L: Array = act.filter(func(o): return o != a and o.room == a.room and o.pose != "sit").map(func(o): return Vector2(o.x, o.z)); var push := 0.0
		if room == a.room: L.append(Vector2(X, Z))
		for o: Vector2 in L:
			var d := o - Vector2(a.x, a.z); var la := d.dot(R); if d.length() < 1.05 and d.dot(F) > -0.15 and absf(la) < 0.55 and rest > 0.4: push += (1.0 if absf(la) < 0.12 else -signf(la)) * (1.15 - d.length())
		push = clampf(push, -0.7, 0.7) * dt; var nz: float = a.z + R.y * push
		if a.room != "w7": a.x += R.x * push; a.z = nz
		elif absf(F.x) > 0.7 and nz > 0.36 and nz < 1.12: a.z = nz # в коридоре — только вдоль стены, в дверь не толкает
	a.moving = w.size() > 0; a.lift = (1 if int(a.get("dist", 0.0) / 0.36) % 2 else -1) if a.moving else 0; return not a.moving

# ================= ПЕРРОН =================
var ps: Array = []; var st_out: Wait; var coal_left := false
const TOOLS := ["breath", "eyes", "teeth", "hands", "bag", "vouch"]
const TI := {"breath": "glass", "eyes": "lamp", "teeth": "teeth", "hands": "hands", "bag": "bag", "vouch": "talk"}
const TN := {"breath": "Стекло", "eyes": "Фонарь", "teeth": "Зубы", "hands": "Руки", "bag": "Багаж", "vouch": "Поручитель"}
func has_tool(t: String) -> bool: return G.night == 5 if t == "vouch" else {"breath": 0, "eyes": 1, "teeth": 2, "bag": 2, "hands": 3}[t] <= G.night
func act_of(p: Dictionary) -> Dictionary:
	for a in act: if a.p.get("id", -1) == p.id: return a
	return {}
func station() -> void:
	if D.due(): relang("cont"); return # язык выбрали посреди прошлой ночи: сохранение уже записано
	if w3.level > 0 and not D.cfg.gfx and not pf.off: pf.was = 0.0; pf.bad = 0; gfx(w3.level - 1) # вдруг тормозило не у нас: каждую ночь пробуем на шаг красивее
	lit = false; dim = false; w3.no_prints(); sc.drop(); var my := run; var N: int = G.night; G.cab = []; for i in 4: G.cab.append({"p": [], "lock": false})
	G.heat = 2.0 if N == 0 else 1.5; G.stat = {"left": [], "killed": [], "clean": true}; G.stock = {"tea": 3, "batt": 2, "coal": 2, "locks": 2}; G.used = {}; G.over = false; sec = 90 if N == 6 else 180 if N != 4 or got("lever") else 115; a3.g = self; a3.reset(); warned = false; st_out = Wait.new(); coal_left = N < 4 or N == 5; var out := st_out
	if G.guests.size() < 5: G.guests = Folk.mix(S.guests).slice(0, 5) # из десяти гостей в эту партию едут пятеро
	G.shift = "" # приказ на смену: каждую ночь что-то по-другому
	if N > 0 and N < 4: var sh := Folk.mix(S.shifts.keys()).filter(func(k): return not k in G.shifts and (k != "extra" or N == 3) and (k != "dark" or N != 2) and (k != "short" or N > 1) and (k != "pricey" or N != 2)); G.shift = sh[0]; G.shifts.append(sh[0])
	ps = a3.quay() if N == 6 else []; for k: String in Folk.plan(N, G.guests) + (["H"] if G.shift == "extra" else []): var p := Folk.story(k, N) if k.length() > 2 else Folk.random(k, G); p.st = "wait"; ps.append(p)
	if N < 4 or N == 5: sec += 22 * maxi(0, ps.size() - 6)
	if G.shift == "short": sec -= 20
	var learn: bool = N == 0 and Guide.on()
	if learn: # первый пассажир для обучения: живой и с верными бумагами
		var ok := func(q: Dictionary) -> bool: return q.get("flaw", "") == "" and not q.has("excuse") and q.signs.is_empty() and q.docs.size() == 2
		for i in 60:
			if ok.call(ps[0]): break
			ps[0] = Folk.random("H", G); ps[0].st = "wait"
	var sp: Dictionary = D.W.rooms["perron%d" % N].spots; var cr: Array = D.W.rooms["perron%d" % N].crowd; act = []; for i in ps.size(): var p: Dictionary = ps[i]; var v7: bool = p.get("key", "") == "vera7"; act.append(man(p, 22.0 if v7 else cr[i % cr.size()][0], 3.6 if v7 else cr[i % cr.size()][1], {"room": "perron", "still": Folk.r0(p), "puff": N == 6 and not p.signs.has("breath"), "tracks": not p.rider or randf() < 0.4}))
	if N == 4 and got("lever"): # рычаг повёрнут: восьмой вагон наконец выходит
		var fz := ["zoya", "m07", "f10", "gleb", "m11"]; for i in 5: act.append(man({"look": fz[i], "sd": 20 + i, "id": "fz%d" % i, "st": "fz", "g": "m", "rider": true, "seen": true}, 9.4 + i * 1.75, 5.2 - (i % 2) * 0.5, {"room": "perron", "still": true, "tracks": false}))
	if N == 5: a3.locals()
	if N < S.sellers.size() and S.sellers[N]: # живой продавец за прилавком, на каждой станции свой
		var c: Dictionary = S.sellers[N]; act.append(man({"key": c.key, "look": c.get("look", c.key), "name": c.name, "g": c.g, "id": "sell", "sd": 31 + N, "rider": N == 2, "kind": true, "st": "sell", "seen": true, "bye": 0}, sp.seller[0], sp.seller[1], {"room": "perron", "y": sp.seller[2], "face": PI, "puff": false, "tracks": false}))
	for a in act: a.home = Vector2(a.x, a.z)
	mine = {}; mv = {}; room = "perron"; X = 2.1; Z = 1.0; yaw = 0.95; pitch = 0; goal = {}; hold = ""; beam = 0; items = []; doors = {}; task = D.t("Кто-то копает снег в конце перрона. Назовётся Норой, спроси про собаку.") if N == 4 else S.tasks.p6n if N == 6 and a3.nobody else S.tasks["p%d" % N if N > 4 else "p"]; low_batt = false; on = true; busy = true; hunting = false; talk_p = {}; T = 0; cut = true; shot = {}; focus = {}; zoom = Callable(); kills = []
	tick_f = _perron_tick; spots_f = _perron_spots; ui.chips_clr(); ui.clr(); top(S.stations[N], true); Snd.music("st%d" % [0, 1, 2, 3, 4, 0, 3][N]); Snd.fx("steam"); Snd.fx("wind", 1.0); await ui.fade(false)
	if my != run: return
	for t in S.nights[N].radio.slice(0, 1 if learn else 9): # остальное скажут, когда до этого дойдёт дело
		await say(D.t("Радио"), t, true)
		if my != run: return
	if N == 0:
		var gl := Folk.story("gleb", N); gleb_shot(gl)
		for t in S.cast.gleb.intro:
			await say(gl, t, true)
			if my != run: return
		walk_view()
	if N == 5:
		await a3.staal()
		if my != run or G.over: return
	var how := D.t("\n\n%s в документе, чтобы спросить о ней.") % (D.t("Слева внизу — ходьба, справа — осмотр. Коснись человека, чтобы подойти. Коснись строки") if D.mob else D.t("WASD — идти, мышь — смотреть, E или левая кнопка — действие, F или правая кнопка — фонарь. Esc — пауза. Геймпад тоже работает. Щёлкни по строке")) if N == 0 else ""
	var nx: Array = ([S.shifts[G.shift][1]] if G.shift != "" else []) + ([S.stille[1 if got("lever") else 0]] if N == 4 else []) + ([D.t("У Стилле ларька нет: запасись здесь. Билет до Моря подорожал до 60 лютов, он понадобится Норе.")] if N == 3 else [])
	await ui.card(D.t("НОЧЬ %d. %s") % [N + 1, S.stations[N].to_upper()], "", [{"t": D.t("Выйти на перрон"), "c": "go"}], "", plan(N, nx, how.strip_edges(), learn))
	if my != run: return
	if N == 3 and G.tele == 1:
		G.tele = 2; G.mercy += 1; Snd.fx("paper"); await ui.card(D.t("ТЕЛЕГРАММА"), S.tele.back, [{"t": D.t("Спрятать в карман"), "c": "go"}], "paper")
		if my != run: return
	Snd.fx("door"); clock_on = true; closer_t = randf_range(14, 60) if N and N != 4 else 0.0; time_up = func(): _station_end(out)
	busy = false; if learn: guide.station(ps[0])
	await out.val()
	if my != run: return
	clock_on = false; time_up = Callable(); guide.stop(); hush()
	while busy: await wait_s(0.06); if my != run: return
	busy = true; ui.clr(); ui.chips_clr(); if G.over: return
	if sec <= 0.0:
		walk_view(); Snd.fx("whistle"); ui.slip(D.t("ВРЕМЯ ВЫШЛО"), D.t("Поезд трогается. Кто не в вагоне, тот остаётся.")); await wait_s(2.2)
		if my != run: return
	for p in ps: if p.st != "in": G.stat.left.append(p)
	await depart()
func _station_end(out: Wait) -> void:
	if cancel.is_valid(): cancel.call()
	out.done()
func _perron_tick(dt: float) -> void:
	if not low_batt and not busy and clock_on and G.night in [1, 2, 3, 5] and G.batt < (6 if G.night == 3 else 3) and G.stock.batt > 0 and G.money >= price("batt") and not slip_busy():
		low_batt = true; ui.slip(D.t("ФОНАРЬ"), D.t("В Стилле лавки нет. Купи батарейки здесь.") if G.night == 3 else D.t("Заряд: %d. Батарейки есть в лавке.") % G.batt)
	sc.dark = maxf(0.0, sc.dark - dt); if G.night > 0 and closer_t > 0.0 and clock_on and not busy: closer_t -= dt; if closer_t <= 0.0: closer()
	for a in act:
		if a.has("climb"): climb(a, dt)
		elif a.has("way") and a.way.size() > 0: if step(a, 1.5 if a.p.st == "in" else 0.9, dt) and a.p.st == "in": a.climb = 0.0
		elif a.p.st == "out" and not a.p.rider: a.fix = true; a.face = rotate_toward(a.get("face", 0.0), 0.35, dt * 1.6) # кому отказали, тот отворачивается; попутчик продолжает смотреть
## две ступеньки вагона (нарисованы на 0,24 и 0,54 м) и в дверь: пропадает уже за бортом, а не на снегу
## фонари мигнули — и все, кто ждёт, стоят на шаг ближе. Снег между вами не тронут
var closer_t := 0.0
func closer() -> void:
	var my := run; var L := act.filter(func(a): return a.room == "perron" and a.p.st == "wait" and a.get("way", []).is_empty() and Vector2(a.x - X, a.z - Z).length() > 2.6); if L.size() < 2: closer_t = 6.0; return
	sc.dark = 0.7; Snd.fx("flick"); glitch = 0.05; await wait_s(0.4)
	if my != run or room != "perron": return
	for a in L:
		var v := Vector2(X - a.x, Z - a.z); var d := v.length(); var p := Vector2(a.x, a.z) + v / d * minf(1.1, d - 1.5)
		if walkable(p.x, p.y) and not act.any(func(b): return b != a and Vector2(b.x, b.z).distance_to(p) < 0.6): a.x = p.x; a.z = p.y; a.home = p; a.p.slip = Folk.r0(a.p)
	Snd.fx("breath", 0.35); buzz(120); sc.say("closer"); await wait_s(0.9)
	if my == run: sc.tell()
	for a in L: a.p.slip = false
func climb(a: Dictionary, dt: float) -> void:
	a.climb += dt / 1.1; var c: float = a.climb; a.face = a.get("face", PI) + clampf(wrapf(PI - a.get("face", PI), -PI, PI), -dt * 6.0, dt * 6.0); a.moving = true; a.lift = 1; a.v = 0.8; a.sl = 0.5; a.dist = a.get("dist", 0.0) + dt / 1.1 * 0.92; a.tracks = false
	a.z = lerpf(0.5, -0.45, smoothstep(0.1, 1.0, c)); a.y = 0.27 * smoothstep(0.12, 0.4, c) + 0.27 * smoothstep(0.48, 0.76, c); if c >= 1.0: a.erase("climb"); a.y = 0.0; a.moving = false; a.lift = 0; a.room = "-"
func _perron_spots() -> Array:
	var o := []; var N: int = G.night; var left := false
	for a in act: if a.room == "perron" and a.p.st == "wait" and (guide.only < 0 or a.p.id == guide.only): left = true; o.append({"id": "p%d" % a.p.id, "x": a.x, "z": a.z, "y": 1.3, "t": S.quay.call, "s": a.p.name if a.p.has("key") or a.p.has("tw") else S.quay.some, "my": 2.0, "r": 1.9, "mark": a.p.has("key") or a.p.has("tw"), "go": a3.call_in.bind(a)} if N == 6 else {"id": "p%d" % a.p.id, "x": a.x, "z": a.z, "y": 1.3, "t": D.t("Проверить: ") + a.p.name if a.p.get("seen") else D.t("Проверить"), "s": "" if a.p.get("seen") else D.t("посмотреть документы"), "my": 2.0, "r": 1.9, "mark": not a.p.get("seen", false), "go": meet.bind(a)})
	if guide.only >= 0: return o
	o.append({"id": "door", "x": 2.0, "z": 0.0, "y": 1.4, "t": D.t("Отправить поезд"), "s": (D.t("трое в вагоне, больше нельзя") if a3.full3() else S.quay.wait if a3.ours_left() else S.quay.none if a3.nobody else S.quay.aboard) if N == 6 else D.t("не все проверены") if left else D.t("все проверены"), "pri": 0.3, "go": _send_train.bind(a3.ours_left() if N == 6 else left)})
	if N == 6: return o
	var sp: Dictionary = rm().spots; o.append({"id": "board", "x": sp.board[0], "z": sp.board[1], "y": 1.4, "t": D.t("Доска объявлений"), "s": D.t("прочитано") if G.poster == N else "", "mark": G.poster != N, "my": 2.1, "go": func(): G.poster = N; await look_still("poster%d" % N, "night", S.posters[N])})
	if coal_left: o.append({"id": "coal", "x": sp.coal[0], "z": sp.coal[1], "y": 0.5, "t": D.t("Набрать угля"), "s": D.t("займёт 8 с"), "go": _dig.bind(Vector3(sp.coal[0], 0.42, sp.coal[1]))})
	if N < S.sellers.size() and S.sellers[N]: o.append({"id": "shop", "x": sp.shop[0], "z": sp.shop[1], "y": 1.5, "t": S.sellers[N].place, "s": D.t("чай, батарейки, замки"), "go": shop})
	o.append({"id": "det", "x": sp.det[0], "z": sp.det[1], "y": sp.det[2], "t": S.spots[N][0], "s": D.t("осмотрено") if G.look.has(N) else D.t("осмотреть"), "pri": 0.2, "go": _look_det})
	return o
func _look_det() -> void: # мелочь, которую можно не заметить: на каждой станции своя
	var N: int = G.night; var c: Array = rm().spots.det; var my := run; var was := clock_on; clock_on = false; ui.info.visible = false; G.look[N] = 1; var up: float = c[3] if c.size() > 3 else maxf(c[2] + 0.12, 1.15); var far: float = c[4] if c.size() > 4 else 1.05; var v := Vector2(c[0] - X, c[1] - Z); var d := maxf(v.length(), 0.4); var q := Vector2(c[0], c[1]) - v / d * far; yaw = atan2(v.x, v.y)
	set_shot({"room": rid(), "wide": false, "actors": act.filter(func(a): return a.room == "perron"), "st": {}, "ease": 1, "cam": still(q.x, up, q.y, yaw, -atan2(maxf(0.0, up - c[2]) + 0.16, far), 0.95)}); Snd.fx("paper"); await say("", S.spots[N][1], true)
	if my != run: return
	walk_view(); clock_on = was
func _dig(at: Vector3) -> void:
	var my := run; coal_left = false; sec -= 8; ui.hud.lose(8); await step_up(at, 1.0); if my != run: return
	at += Vector3(sin(yaw), 0, cos(yaw)) * 0.22 + Vector3(0, 0.1, 0)
	await hand("s0", at, 0.0, 1.0, 0.32); if my != run: return
	Snd.fx("coal"); w3.burst(at, "coals", false, Vector3.UP, 18, 0.02); await slide(at + Vector3(0, -0.06, 0.08), -0.12, 0.2); if my != run: return
	mine.what = "s"; await slide(at + Vector3(0, 0.12, 0), 0.0, 0.2); if my != run: return
	G.coal += 1; await hand("s", at + Vector3(0, 0.12, 0), 1.0, 0.0, 0.34); if my == run: ui.slip(D.t("УГОЛЬ"), D.t("+1. Хватит на одну топку."))
func _send_train(left: bool) -> void:
	var my := run; var out := st_out; var v: Variant = 1
	if left or G.night == 4: v = await ui.card(D.t("ОТПРАВИТЬ ПОЕЗД?"), (S.stille[2] if G.night == 4 else "") + ("\n\n" if left and G.night == 4 else "") + (D.t("Все, кто ещё ждёт, останутся на перроне.") if left else ""), [{"t": D.t("Отправить"), "c": "no", "v": 1}, {"t": D.t("Остаться"), "c": "go", "v": 0}])
	if v and my == run: out.done()
func look_still(n: String, p: String, text: String) -> void:
	zoom = func(): ui.show_close(load("res://still/%s.png" % n), 0, 1, 1, p)
	Snd.fx("paper"); await say("", text, true); zoom = Callable()
func meet(a: Dictionary) -> void:
	var my := run; var p: Dictionary = a.p; p.seen = true; look_at_p(a); ui.clr(); mine = {}; var was_ck := clock_on; clock_on = false
	if not p.has("greet"): var hk := "helloR" if p.rider and randf() < 0.6 else "hello"; p.greet = p.get("hello", "") if p.get("hello", "") != "" else Folk.fem(Folk.deal(hk, S[hk]), p.g)
	if G.night == 5: await a3.reunion(a); if my != run: return
	say(p, p.greet); await pass_docs(a, false)
	if my != run: return
	clock_on = was_ck; var v: String = await serve(p, a)
	while v == "again" and my == run: v = await serve(p, a)
	if my != run: return
	zoom = Callable(); hush(); ui.chips_clr(); ui.clr(); a.act = ""; a.lean = 0.0
	if G.over: await wait_s(6.0); return # уволили: купе уже не выбирают, сейчас будет концовка
	if v != "time":
		was_ck = clock_on; clock_on = false; await pass_docs(a, true)
		if my != run: return
		clock_on = was_ck
	mine = {}
	if v == "time" or v == "later": return
	if v == "in":
		if not p.get("final", false): await seat(p)
		if my != run: return
		p.st = "in"; send(a, 2, 0.5); if p.get("final", false): st_out.done()
	else:
		p.st = "out"; send(a, a.home.x + (0.9 if p.rider else 1.7), minf(5.0, a.home.y + (1.2 if p.rider else 2.1)))
		if p.get("key", "") == "gleb4":
			var gl := Folk.story("gleb", G.night); var was := clock_on; gleb_shot(gl); clock_on = false; ui.clr(); await say(gl, D.t("Ты с кем говоришь? Я всю стоянку тут, у печки."), true)
			if my != run: return
			clock_on = was

# ---------- рукой проводника ----------
var mv := {} # подвижные части комнаты: имя → 0…1
func swing(n: String, k: float, s: float) -> void: var k0: float = mv.get(n, 0.0); var tw := create_tween(); tw.tween_method(func(x: float): mv[n] = x, k0, k, s).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT); await tw.finished
var duck := 0.0 # присел: насколько опустились глаза
## встать в (x, z) и посмотреть на точку
func face(x: float, z: float, at: Vector3, s := 0.32) -> void:
	if not pc: look_t = tick_t # после дела взгляд на ходу сам вернётся к лицам
	focus = {}; var x0 := X; var z0 := Z; var y0 := yaw; var p0 := pitch; var v := Vector2(at.x - x, at.z - z); var dy := wrapf(atan2(v.x, v.y) - y0, -PI, PI); var p := clampf(atan2(at.y - 1.6, maxf(v.length(), 0.3)) * 0.86, -0.85, 0.5)
	var tw := create_tween(); tw.tween_method(func(k: float): X = lerpf(x0, x, k); Z = lerpf(z0, z, k); yaw = y0 + dy * k; pitch = lerpf(p0, p, k), 0.0, 1.0, s).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT); await tw.finished
## шагнуть к точке, если она дальше вытянутой руки
func step_up(at: Vector3, d := 0.85) -> void:
	var v := Vector2(X - at.x, Z - at.z); var q := Vector2(X, Z); if v.length() > d: var t := Vector2(at.x, at.z) + v.normalized() * d; if walkable(t.x, t.y): q = t
	await face(q.x, q.y, at)
## рука тянется к точке (0→1) или уходит (1→0); what — что в пальцах; r — тянется, f — плашмя, q — взялась за ручку
func hand(what: String, at: Vector3, k0: float, k1: float, s: float) -> void:
	if mine.is_empty() or mine.key != "" or k0 <= 0.0: mine = {"key": "", "live": false, "r": 0.0}
	mine.what = what; mine.at = at; mine.k = k0; var m := mine; var tw := create_tween(); tw.tween_method(func(x: float): m.k = x, k0, k1, s).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if k1 > k0 else Tween.EASE_IN); await tw.finished
	if k1 <= 0.0 and is_same(mine, m): mine = {}
## рука уже у точки: провести её дальше, наклонить
func slide(at: Vector3, r: float, s: float) -> void:
	var m := mine; var a0: Vector3 = m.at; var r0: float = m.get("r", 0.0); var tw := create_tween(); tw.tween_method(func(k: float): m.at = a0.lerp(at, k); m.r = lerpf(r0, r, k), 0.0, 1.0, s).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT); await tw.finished
func stoke(what: String, empty: String) -> void: # дверца печки, взмах, огонь, дверца
	var my := run; var at := Vector3(2.19, 0.7, 1.46); if X > 2.7: await face(X, 0.42, at, 0.18); if my != run: return
	await face(2.2, 0.46, at); if my != run: return
	Snd.fx("click"); await swing("sdoor", 1.0, 0.3); if my != run: return
	await hand(what, at, 0.0, 1.0, 0.34); if my != run: return
	await slide(at + Vector3(0, 0.02, 0.1), -0.5 if ui.size.x < ui.size.y else -0.16, 0.16); if my != run: return
	Snd.fx("coal"); mine.what = empty; w3.burst(Vector3(2.19, 0.62, 1.42), "bright", true, Vector3(0, 0.8, -0.7)); buzz(25)
func shut_stove() -> void:
	var my := run; await hand(mine.get("what", ""), Vector3(2.19, 0.72, 1.5), 1.0, 0.0, 0.3); if my != run: return
	await swing("sdoor", 0.0, 0.22); Snd.fx("lock", 0.0, -8.0)
## дверь в конце вагона: рука на рычаге, створка пошла, шаг вперёд
func end_door() -> void:
	var my := run; var n := "d0" if X < float(rm().walk[0][2]) * 0.5 else "d1"; if not w3.movers.has(n): return
	var at: Vector3 = w3.mpt(n, Vector3(0.68, 1.09, 0.06)); var h: Vector3 = w3.mpt(n, Vector3(0.42, 1.3, 0)); var sd := signf(X - h.x); await face(h.x + sd * 0.95, h.z, h, 0.26); if my != run: return
	await hand("q", at, 0.0, 1.0, 0.26); if my != run: return
	Snd.fx("door"); swing(n, 1.0, 0.5); hand("q", at, 1.0, 0.0, 0.3); await wait_s(0.2)

# ---------- из рук в руки ----------
var mine: Dictionary = {}; var aim_l := false # фонарь поднят к чужому лицу
func reach_out(a: Dictionary, what: String, k0: float, k1: float, s: float) -> void: # рука проводника тянется к чужой (0→1) или уходит с тем, что взяла
	if mine.is_empty() or mine.key != a.key: mine = {"key": a.key, "k": k0, "live": true, "at": Vector3.ZERO, "what": what}
	mine.what = what; mine.live = k1 > k0; var m := mine; var tw := create_tween(); tw.tween_method(func(x: float): m.k = x, k0, k1, s).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT if k1 > k0 else Tween.EASE_IN); await wait_s(s)
func pass_docs(a: Dictionary, back: bool) -> void:
	var d: Dictionary = a.p.docs; var k := "b" if d.has("ticket") and d.has("pass") else "t" if d.has("ticket") else "p" if d.has("pass") else ""; var my := run
	if k == "":
		if not back: a.act = "none"; await wait_s(1.1); a.act = ""
		return
	a.doc = {"b": "hg", "t": "ht", "p": "hp"}[k]
	if back:
		a.act = "ask"; await wait_s(0.15); await reach_out(a, k, 0.0, 1.0, 0.4)
		if my != run: return
		Snd.fx("paper"); a.act = "give"; await reach_out(a, "", 1.0, 0.0, 0.3); a.act = "stow"; await wait_s(0.55); a.act = ""
	else:
		a.act = "reach"; await wait_s(0.35); Snd.fx("paper"); await wait_s(0.4)
		if my != run: return
		a.act = "give"; await wait_s(0.3); await reach_out(a, "", 0.0, 1.0, 0.45)
		if my != run: return
		Snd.fx("paper"); a.act = "ask"; mine.what = k; await wait_s(0.08); await reach_out(a, k, 1.0, 0.0, 0.35); a.act = ""
	mine = {}
func pass_tea(a: Dictionary) -> void:
	if a.pose == "sit": create_tween().tween_method(func(k: float): a.dip = k, 0.0, -0.15 if ui.land else -0.4, 0.3) # взгляд на руки
	a.doc = "hc"; a.act = "ask"; await wait_s(0.35); await reach_out(a, "c", 0.0, 1.0, 0.45); Snd.fx("tea"); a.act = "give"; await reach_out(a, "", 1.0, 0.0, 0.3); mine = {}; a.act = "keep" if a.p.rider else "sip" # чужой кружку держит, но не пьёт
	if a.has("dip"): create_tween().tween_method(func(k: float): a.dip = k, a.dip, 0.0, 0.4)
var sv: Dictionary = {}
func serve(p: Dictionary, a: Dictionary) -> String:
	var w := Wait.new(); var my := run; sv = {"busy": false, "over": false, "w": w, "p": p, "my": my, "a": a}; var me := sv; cancel = func(): _fin(me, "time")
	if not p.has("used"): p.used = {}; p.asked = {}; p.chips = []
	ui.chips_clr(); for c in p.chips: ui.chip(c[0], c[1])
	top(D.t("Сегодня %s") % today(), true)
	ui.clr(); var d: Dictionary = p.docs; var L := []; var ln := func(l: String, v: String, f: String) -> Button: return ui.line_b(l, v, func(): _ask(me, f))
	if d.has("ticket"): L.append(ui.paper("tk", D.t("БИЛЕТ №%d") % d.ticket.num, [ln.call(D.t("ИМЯ"), d.ticket.name, "name"), ln.call(D.t("ДО СТАНЦИИ"), d.ticket.to, "to"), ln.call(D.t("ЧИСЛО"), d.ticket.date, "date")]))
	else: L.append(ui.paper("note", D.t("БИЛЕТА НЕТ"), [ln.call(D.t("СПРОСИТЬ"), D.t("Где билет?"), "none")]))
	if d.has("pass"):
		var q: Dictionary = d["pass"]; var im := TextureButton.new(); im.texture_normal = load("res://people/%s_p.png" % q.photo); im.texture_filter = TEXTURE_FILTER_NEAREST; im.ignore_texture_size = true; im.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED; im.custom_minimum_size = Vector2(68, 82) if ui.land else Vector2(84, 100); im.pressed.connect(func(): _photo(me, im.texture_normal))
		var nm: Button = ln.call(D.t("ИМЯ"), q.name, "name"); var fr: Button = ln.call(D.t("ОТКУДА"), q.from, "from"); var v := VBoxContainer.new(); v.size_flags_horizontal = SIZE_EXPAND_FILL; v.add_child(nm); v.add_child(fr); var top_r := ui.row([im, v])
		L.append(ui.paper("pp", D.t("ПАСПОРТ"), [top_r, ui.row([ln.call(D.t("ГОД РОЖД."), ("18" if int(q.born) > int(S.year) else "19") + q.born, "born"), ln.call(D.t("СРОК ДО"), "19" + q.until, "until")])]))
	ui.add(ui.row(L)); if d.has("paper"): ui.add(ui.paper("note", d.paper[0], [ln.call("", d.paper[1].replace("\n", " "), "paper")]))
	var tr := []
	for t: String in TOOLS: if has_tool(t): var b := ui.btn(D.t(TN[t]), "", Callable(), (D.t("по приказу") if G.get("shift", "") == "eyes" else D.t("заряд %d") % G.batt) if t == "eyes" else D.t("займёт 10 с"), p.used.has(t) or t == "eyes" and G.batt < 1 and G.get("shift", "") != "eyes", TI[t]); b.set_meta("t", t); b.pressed.connect(func(): _check(me, t, b)); tr.append(b)
	if p.get("final", false): var b := ui.btn(D.t("Спросить"), "", Callable(), D.t("про собаку"), false, "talk"); b.pressed.connect(func(): _dog(me, b)); tr.append(b)
	if d.has("ticket") and d.has("pass") and not p.has("newt"): tr.append(ui.btn(D.t("Билет до Моря") if p.get("final", false) else D.t("Новый билет"), "", func(): _new_ticket(me), D.t("%d лютов") % fare(), G.money < fare(), "stamp"))
	var aw := ui.btn(D.t("Отойти"), "", Callable(), D.t("на перрон"), false, "back"); aw.pressed.connect(func(): if not me.busy: _fin(me, "later")); var end := []
	if tr.size() % 3 == 2: tr.append(aw)
	else: end.append(aw)
	var two := [ui.btn(D.t("Отказать"), "no", func(): _decide(me, false), "", false, "no"), ui.btn(D.t("Впустить"), "go", func(): _decide(me, true), "", false, "yes")]; for b in two: b.custom_minimum_size.y = 62 if ui.land else 74 # решение не отменить: крупно и с зазором, чтобы не промахнуться
	ui.add(ui.grid(tr, 3)); var fin := ui.row(end + two); fin.add_theme_constant_override("separation", 18); ui.add(fin)
	_slip_face(p); return await w.val()
## выписать билет за свои: имя, станция и число станут верными; паспорт это не исправит
func fare() -> int: return [12, 12, 16, 20, 60, 24, 24][G.night]
func _new_ticket(me: Dictionary) -> void:
	if me.busy or me.over or G.money < fare(): return
	var p: Dictionary = me.p; G.money -= fare(); p.newt = 1; Snd.fx("coin"); Snd.fx("stamp", 0.15); var t: Dictionary = p.docs.ticket; t.name = p.docs["pass"].name; t.date = today(); t.num = randi_range(1000, 9998)
	var was: bool = p.get("flaw", "") in ["name", "date", "to"]; if not p.to in S.route: p.to = S.route[-1]
	t.to = p.to
	if p.get("final", false): # подарок Норе: дальше Стилле ей никто не выписывал
		if not p.rider: G.mercy += 1
		p.q["to"] = p.sea; p.asked.erase("to"); me.busy = true; hush(); top(S.stations[G.night], true); await say(p, p.sea, true); if me.my != run: return
		me.busy = false; _fin(me, "again"); return
	if p.get("flaw", "") in ["name", "date", "to"]:
		if not p.rider and not p.has("excuse"): G.mercy += 1
		p.flaw = ""
	for f in ["name", "date", "to"]: p.q[f] = D.t("Так билет же новый, только что выписан. Всё верно, спасибо."); p.asked.erase(f)
	top(S.stations[G.night], true); ui.slip(D.t("НОВЫЙ БИЛЕТ"), (D.t("–%d лютов. Имя, станция и число верные.") if was else D.t("–%d лютов. Старый билет тоже был верным.")) % fare()); _fin(me, "again")
func _fin(me: Dictionary, v: String) -> void:
	if me.over: return
	me.over = true; cancel = Callable(); if room == "perron": top(S.stations[G.night], true)
	me.w.done(v)
func _slip_face(p: Dictionary) -> void:
	if not Folk.r0(p) or randf() > 0.32: return
	await wait_s(randf_range(0.5, 2.0)); p.slip = true; Snd.fx("tick"); await wait_s(0.17); p.slip = false
## коснулся фото — оно подносится к глазам, рядом живое лицо
func _photo(me: Dictionary, tex: Texture2D) -> void:
	if me.busy or me.over: return
	_ask(me, "photo"); me.pic = me.get("pic", 0) + 1; var n: int = me.pic; var z := func(): ui.show_close(tex, 0, 1, 1, "lamp")
	zoom = z; await wait_s(2.6); if zoom == z and me.pic == n: zoom = Callable()
func _ask(me: Dictionary, f: String) -> void:
	if me.busy or me.over: return
	var p: Dictionary = me.p; Snd.fx("paper"); if not p.asked.has(f): p.asked[f] = Folk.answer(p, f)
	_slip_face(p); say(p, p.asked[f])
func _dog(me: Dictionary, b: Button) -> void:
	if me.busy or me.over: return
	me.busy = true; b.disabled = true; await say(D.t("Ты"), S.final.ask); await wait_s(0.3); me.busy = false; if not me.over: say(me.p, me.p.dog)
func zoom_view(p: Dictionary, t: String, bad: bool, dur := 2.3) -> void:
	var t0 := tick_t; var pl: String = "lamp" if t == "hands" else Folk.PAL[G.night]; var F: Array = {"eyes": [0, 0, 0] if bad else [0, 1, 2], "teeth": [4, 4, 4] if bad else [3, 3, 3], "breath": [5, 5, 5] if bad else [5, 6, 7], "hands": [9, 9, 9] if bad else [8, 8, 8]}[t]; var tex: Texture2D = load("res://people/%s_z.png" % p.look)
	zoom = func(): var k := (tick_t - t0) / dur * 1.3; ui.show_close(tex, F[0 if k < 0.3 else 1 if k < 0.6 else 2], 4, 3, pl); ui.close.position += Vector2(randf_range(-1, 1), randf_range(-1, 1)) * float(D.cfg.jit)
func _check(me: Dictionary, t: String, b: Button) -> void:
	if me.busy or me.over: return
	var p: Dictionary = me.p; var own: bool = G.get("shift", "") != "eyes"; if t == "eyes" and own and G.batt < 1: return
	if t == "eyes" and own: G.batt -= 1
	if t == "vouch":
		me.busy = true; p.used[t] = 1; b.disabled = true; sec -= 10; ui.hud.lose(10); hush(); var od: bool = await a3.vouch(p, me.a); if me.over or me.my != run: return
		var vt: String = D.t("Поручитель: не сошлось") if od else D.t("Поручитель: сошлось"); p.chips.append([vt, od]); ui.chip(vt, od); Snd.fx("tick"); me.busy = false; return
	me.busy = true; p.used[t] = 1; b.disabled = true; sec -= 5 if t == "eyes" else 10; ui.hud.lose(5 if t == "eyes" else 10); hush(); var bad: bool = p.signs.has(t); Snd.fx({"bag": "paper", "breath": "breath", "eyes": "click"}.get(t, "tick"))
	var act_w: String = {"hands": "show", "bag": "bag", "eyes": "shield"}.get(t, ""); me.a.act = act_w; if t in ["breath", "teeth"]: me.a.lean = 0.16
	if t == "eyes": aim_l = true
	if t in ["breath", "teeth"]: var at := Vector3(me.a.x, 1.44 * me.a.size + (0.07 if t == "teeth" else 0.04), me.a.z); p.vis = "i" if t == "teeth" else ""; at += (Vector3(C.x, C.y if t == "teeth" else at.y, C.z) - at).normalized() * 0.2; await hand("m" if t == "breath" else "r", at, 0.0, 1.0, 0.4); await wait_s(0.3)
	else: await wait_s(0.55)
	aim_l = false; p.vis = ""; if me.over or me.my != run: return
	if t == "bag":
		for it: String in p.bag:
			var tx: Texture2D = load("res://still/bag_%s.png" % it); zoom = func(): ui.show_close(tx, 0, 1, 1, "lamp")
			Snd.fx("paper"); say(D.t("Багаж"), S.items[it]); await wait_s(1.7)
			if me.over or me.my != run: return
		hush()
	else: zoom_view(p, t, bad); await wait_s(2.4)
	if me.over or me.my != run: return
	var odd := bad; if t == "bag": odd = p.bag.any(func(x): return x in Folk.ODD)
	var txt: String = {"breath": [D.t("Стекло: пар"), D.t("Стекло: чисто")], "eyes": [D.t("Зрачок сжался"), D.t("Зрачок не дрогнул")], "teeth": [D.t("Зубы разные"), D.t("Зубы ровные")], "hands": [D.t("Пальцы обычные"), D.t("Лишний сустав")], "bag": [D.t("Багаж обычный"), D.t("Багаж странный")]}[t][1 if odd else 0]
	if t == "breath" and not bad: me.a.puff = true # пар виден только после стекла: с виду чужого не отличить
	p.chips.append([txt, odd]); ui.chip(txt, odd); Snd.fx("tick"); if mine.get("key", "-") == "": hand(mine.what, mine.at, 1.0, 0.0, 0.3)
	await wait_s(0.4); zoom = Callable()
	me.a.act = ""; me.a.lean = 0.0; me.busy = false; if me.over or me.my != run: return
	var src: Array = S.check.get(t + "R", S.check[t]) if Folk.r0(p) else S.check[t]; say(p, p.check[t] if p.check.has(t) else Folk.fem(Folk.dealp(p, "check " + t + ("R" if Folk.r0(p) else ""), src), p.g)); _slip_face(p); if Folk.r0(p): Snd.fx("wind")
func _decide(me: Dictionary, yes: bool) -> void:
	if me.busy or me.over: return
	var p: Dictionary = me.p; var paid := false; var my := run
	if yes and G.get("shift", "") == "eyes" and not p.used.has("eyes") and not p.get("final", false): Snd.fx("bad"); ui.slip(S.shifts.eyes[0], D.t("Сначала посвети в глаза.")); return
	if yes and p.get("final", false):
		var rest := ps.filter(func(q): return q.st == "wait" and q.id != p.id).size()
		if rest: var v: int = await ui.card(D.t("ВПУСТИТЬ?"), D.t("Впустишь её, и поезд сразу тронется. На перроне ещё ждут: %d. Норой может назваться кто угодно.") % rest, [{"t": D.t("Впустить"), "c": "go", "v": 1}, {"t": D.t("Назад"), "v": 0}]); if me.over or my != run or not v: return
	if yes and p.get("key", "") == "tolik":
		var v: int = await ui.card(D.t("БИЛЕТА НЕТ"), D.t("Тиму пятнадцать. Билет до моря стоит 15 лютов."), [{"t": D.t("Купить ему билет"), "s": D.t("15 лютов из своих"), "c": "go", "v": 1, "d": G.money < 15}, {"t": D.t("Впустить так"), "s": D.t("будет выговор"), "v": 2}, {"t": D.t("Назад"), "v": 0}])
		if me.over or my != run or v == 0: return
		if v == 1: G.money -= 15; paid = true; G.tim = 1; Snd.fx("coin")
	me.busy = true; cancel = Callable(); hush(); ui.stamp_l.text = (D.t("ВПУЩЕНА") if p.g == "f" else D.t("ВПУЩЕН")) if yes else D.t("ОТКАЗ"); ui.stamp_l.modulate = Color(0.6, 1.4, 0.9) if false else Color.WHITE; ui.layout(); ui.stamp_l.visible = true; ui.stamp_l.scale = Vector2(2.4, 2.4); create_tween().tween_property(ui.stamp_l, "scale", Vector2.ONE, 0.09); Snd.fx("stamp", 0.06); buzz(40)
	for b in ui.desk.find_children("*", "Button", true, false): b.disabled = true
	await wait_s(0.8); ui.stamp_l.visible = false
	if my != run: return
	ui.chips_clr(); var fl: String = p.get("flaw", ""); var flaw: bool = fl != "" and not p.has("excuse") and not paid or p.get("noDocs", false)
	if yes:
		if p.has("key") and not p.get("final", false): G.met[p.key] = 1
		if fl != "" and not p.has("excuse") and (not p.rider or p.kind): G.mercy += 1
		if p.get("final", false): G.vera = p.key
		elif flaw: strike({"name": D.t("имя в билете чужое."), "date": D.t("билет не на сегодня."), "to": D.t("такой станции нет на маршруте."), "until": D.t("паспорт просрочен."), "photo": D.t("на фото другой человек."), "none": D.t("пассажир без билета.")}.get(fl, D.t("пассажир без документов.")))
	elif p.get("key", "") == "major": strike(D.t("отказ ревизору дороги."))
	top(S.stations[G.night], true)
	if not G.over:
		var t: String = p.get("ok" if yes else "no", ""); if t == "": t = Folk.dealp(p, "end%d%d" % [int(yes), int(p.rider)], [D.t("Спасибо. Спасибо вам."), D.t("Тепло… Господи, как тепло."), D.t("Я этого не забуду.")] if yes else [D.t("Я подожду. Я умею."), D.t("Тогда на следующей."), D.t("Хорошо. Мы запомнили вагон.")] if p.rider else [D.t("Пожалуйста… Я же замёрзну."), D.t("Куда я теперь?"), D.t("Бог вам судья.")])
		await say(p, t); await wait_s(0.5)
		if my != run: return
	_fin(me, "in" if yes else "out")
func strike(t: String) -> void:
	if G.strikes == 0: guide.once("strike", D.t("Это выговор. За третий тебя уволят. Убрать один можно в ларьке за 25 лютов или отработав ночь без ошибок."))
	G.strikes += 1; G.stat.clean = false; Snd.fx("bad"); buzz(180); ui.slip(D.t("ВЫГОВОР %d из 3") % G.strikes, D.t("Причина: ") + t + (D.t(" Три выговора, и снимут с поезда.") if G.strikes == 1 else ""))
	if G.strikes >= 3: G.over = true; clock_on = false; var my := run; await wait_s(2.4); if my == run: ending("fired")
func seat(p: Dictionary) -> void:
	set_shot({"room": "w7", "wide": false, "st": {"speed": 0.0}, "cam": still(4.6, 1.6, 0.7, 1.45, -0.02, 1.05)}); var w := Wait.new(); ui.clr(); ui.add(ui.note(D.t("%s: в какое купе? Если это попутчик, ночью он нападёт на того, кто рядом.") % p.name)); var L := []
	for i in 4: var c: Dictionary = G.cab[i]; L.append(ui.btn(D.t("Купе %d") % (i + 1), "" if c.p.size() else "go", func(): w.done(i), ", ".join(c.p.map(func(x): return x.name.split(" ")[0])) if c.p.size() else D.t("пусто"), c.p.size() > 1, "door"))
	ui.add(ui.grid(L)); var old := time_up; time_up = func(): w.done(-1)
	if G.cab.all(func(c): return c.p.size() > 1): w.done(0)
	var i: int = await w.val(); var late := i < 0; time_up = old; if i < 0: i = 0
	if late: for q in 4: if G.cab[q].p.size() < 2: i = q; break
	var c: Dictionary = G.cab[i]; p.seat = 1 if c.p.any(func(x): return x.seat == 0) else 0; c.p.append(p); Snd.fx("door"); ui.clr(); if late and old.is_valid(): old.call()
func depart() -> void:
	var my := run; Snd.fx("whistle"); Snd.fx("door", 0.4); if G.night == 4 and G.vera != "vera7": on = false; finale(); return
	if G.night == 6 and a3.full3(): for p in G.stat.left: if not Folk.r0(p): p.final = true # Стааль пустила троих, остальные доберутся на лодке
	var L: Array = G.stat.left.filter(func(p): return not p.get("final", false)) # свои на причале (ночь 7) не брошены: они просто не поедут
	for p in L: if Folk.r0(p): G.kept += 1
	for p in L: if not p.rider and G.night != 6: G.left += 1
	if L.size():
		var as_ := act.filter(func(a): return a.p.st != "in"); var A := 99.0; var B := -9.0
		for a in as_: a.moving = false; a.lift = 0; a.way = []; a.home = Vector2.ZERO; a.act = ""; A = A if a.p.st in ["sell", "loc"] else minf(A, a.x - 2.2); B = B if a.p.st in ["sell", "loc"] else maxf(B, a.x + 1); if Folk.r0(a.p): a.odd = 1.0; a.puff = false
		on = false; tick_f = Callable(); set_shot({"room": "perron%d" % G.night, "actors": as_, "wide": true, "st": {}, "cam": func(t): var k := minf(1, t / 4.3); shot.st.gain = 1 - k * 0.5; return {"x": A + (B - A) * k * (0.4 + 0.6 * k), "y": 1.9, "z": 0.5, "yaw": 0.25, "pitch": -0.03, "fov": 1.0}})
		var rs := L.filter(func(p): return Folk.r0(p)).size(); ui.slip(D.t("ОСТАЛИСЬ НА ПЕРРОНЕ"), (D.t("Свои: %d. Попутчики: %d. К морю они не попадут.") if G.night == 6 else D.t("Люди: %d. Попутчики: %d.")) % [L.size() - rs, rs]); if rs: Snd.fx("wind")
		await wait_s(4.4)
		if my != run: return
	on = false; night()
func price(k: String) -> int: return 0 if k == "coal" and G.get("shift", "") == "coal" else ceili((1.4 if G.get("shift", "") == "pricey" else 1.0) * {"tea": 2, "batt": 5, "coal": 6, "locks": 9}[k] * (S.sellers[G.night].price if S.sellers[G.night].has("price") else 1.0 + (0.5 if k in ["coal", "locks"] else 0.25) * G.night)) # зима дорожает; у Сельмы цены старые
## лавка: продавец живой, стоит за прилавком, говорит и подаёт товар из рук в руки; часы стоят
func shop() -> void:
	var my := run; var N: int = G.night; var c: Dictionary = S.sellers[N]; var a: Dictionary = act.filter(func(x): return x.p.st == "sell")[0]; var p: Dictionary = a.p; var was := clock_on; clock_on = false; mine = {}; look_at_p(a); ui.clr(); ui.info.visible = false
	var IT := [["tea", D.t("Чай с сахаром"), D.t("на одну кружку")], ["batt", D.t("Батарейка"), D.t("для фонаря")], ["coal", D.t("Уголь"), D.t("на одну топку")], ["locks", D.t("Навесной замок"), D.t("запереть купе")]]
	var met: int = p.get("met", 0); p.met = met + 1; var said := {}; var q: Array = [c.hi[0]] if met == 0 else [c.hi[1]] if met == 1 else []
	if c.has("seen") and G.look.has(N) and not p.has("saw"): p.saw = 1; q.append(c.seen)
	for t in q:
		await say(p, t, true)
		if my != run: return
	while true:
		ui.clr(); ui.add(ui.paper("note", c.place, [ui.kit_row([["coin", G.money], ["coal", G.coal], ["tea", G.tea], ["batt", G.batt], ["locks", G.locks]])])); var w := Wait.new(); var L := []
		for x: Array in IT: var n: int = G.stock[x[0]]; L.append(ui.good(x[1], x[0], price(x[0]), n, x[2], n < 1 or G.money < price(x[0]), func(): w.done(x[0])))
		if G.strikes and c.has("fine"): L.append(ui.btn(D.t("Снять выговор — 25"), "dim" if G.money < 25 else "", func(): w.done("fine"), D.t("станет на один меньше"), false, "stamp"))
		if G.tele == 0 and N in [1, 2] and G.poster == N: L.append(ui.btn(D.t("Телеграмма — 20"), "dim" if G.money < 20 else "", func(): w.done("tele"), D.t("тому, кто дал объявление"), false, "wire"))
		if p.get("told", 0) < c.talk.size(): L.append(ui.btn(D.t("Поговорить"), "", func(): w.done("talk"), D.t("время стоит"), false, "talk"))
		ui.add(ui.grid(L)); ui.add(ui.btn(D.t("Отойти"), "go", func(): w.done(""), "", false, "back")); ui.layout(); var v: String = await w.val()
		if my != run: return
		if v == "": break
		if v == "talk":
			ui.clr(); var k: int = p.get("told", 0); p.told = k + 1
			for t in c.talk[k]:
				await say(p, t, true)
				if my != run: return
			continue
		var cost: int = {"fine": 25, "tele": 20}.get(v, price(v) if G.stock.has(v) else 0)
		if G.stock.has(v) and G.stock[v] < 1: say(p, c.out); continue
		if G.money < cost: say(p, c.poor); continue
		ui.clr(); hush(); G.money -= cost; Snd.fx("coin"); top(S.stations[N], true)
		if v == "fine": say(p, c.fine); await _hand_over(a, "ht", "t", true); if my != run: return
		if v == "fine": G.strikes -= 1; Snd.fx("stamp"); ui.slip(D.t("ВЫГОВОР СНЯТ"), D.t("Осталось: %d из 3.") % G.strikes)
		elif v == "tele": say(p, c.tele); await _hand_over(a, "ht", "t", true); if my != run: return
		if v == "tele": G.tele = 1; Snd.fx("tick"); ui.slip(D.t("ТЕЛЕГРАММА УШЛА"), S.tele.sent)
		if v not in ["fine", "tele"]:
			if c.has("first") and not p.has("sold"):
				await say(p, c.first, true)
				if my != run: return
			p.sold = 1; G.stock[v] -= 1; G[v] += 1
			if not said.has(v) and not p.has("got_" + v): p["got_" + v] = 1; say(p, c.buy[v])
			await _hand_over(a, "hp", "g", false)
		if my != run: return
		top(S.stations[N], true)
	ui.clr(); mine = {}; a.act = ""; if p.bye == 0: p.bye = 1; say(p, c.bye)
	walk_view(); clock_on = was
## товар с прилавка идёт из рук в руки; бланк — наоборот, от проводника продавцу
func _hand_over(a: Dictionary, doc: String, what: String, back: bool) -> void:
	var my := run; a.doc = doc
	if back:
		a.act = "ask"; await reach_out(a, what, 0.0, 1.0, 0.45)
		if my != run: return
		Snd.fx("paper"); a.act = "give"; await reach_out(a, "", 1.0, 0.0, 0.3); a.act = "stow"; await wait_s(0.55)
	else:
		a.act = "reach"; await wait_s(0.7)
		if my != run: return
		a.act = "give"; await wait_s(0.25); await reach_out(a, "", 0.0, 1.0, 0.4)
		if my != run: return
		Snd.fx("paper"); a.act = "ask"; await reach_out(a, what, 1.0, 0.0, 0.35)
	mine = {}; a.act = ""

# ================= НОЧЬ =================
func alive() -> Array:
	var o := []; for i in 4: for p in G.cab[i].p: o.append({"p": p, "c": G.cab[i], "i": i})
	return o
func humans() -> Array: return alive().filter(func(x): return not x.p.rider)
func riders() -> Array: return alive().filter(func(x): return Folk.r0(x.p))
func drop(p: Dictionary) -> void:
	if p.get("key", "") == "ebba": G.timTruth = 4 # не доехала: у моря Тим один
	if p.get("key", "") == "tolik" and G.timTruth == 3: G.timTruth = 5 # погиб уже после встречи с матерью
	a3.held = a3.held.filter(func(h): return h[2] != p.id) # погибший помощник утром вагон не держит
	for c in G.cab: c.p = c.p.filter(func(x): return x.id != p.id)
	act = act.filter(func(a): return a.p.get("id", -1) != p.id)
	if hunting and not act.any(func(a): return a.get("hunt", false)): hunting = false
func sit_down(a: Dictionary) -> void: var s: Vector2 = World.seat(a.cab)[a.seat]; a.x = s.x; a.z = s.y; a.pose = "sit"; a.sitk = 1.0; a.turn = false; a.way = []; a.moving = false; a.lift = 0; a.p.out = false; a.going = false
func get_up(a: Dictionary, x: float, z: float) -> void: a.p.out = true; send(a, x, z)
func go_seat(a: Dictionary) -> void: var s := front(World.seat(a.cab)[a.seat]); send(a, s.x, s.y)
static func front(s: Vector2) -> Vector2: return s + Vector2(0.39 if fposmod(s.x - 5.0, 2.0) < 1.0 else -0.39, 0) # где стоят перед лавкой
## дошёл до лавки: повернулся к ней спиной и сел. true — сидит
func settle(a: Dictionary, dt: float) -> bool:
	var s: Vector2 = World.seat(a.cab)[a.seat]; var f := front(s); var want := PI / 2 if f.x > s.x else -PI / 2
	if a.pose != "sit":
		var e := wrapf(want - a.get("face", want), -PI, PI); a.face = a.get("face", want) + clampf(e, -dt * 5.0, dt * 5.0); a.turn = true; if absf(e) < 0.06: a.pose = "sit"; a.sitk = 0.0; a.turn = false
		return false
	a.sitk = minf(1.0, a.sitk + dt / 0.8); var p := f.lerp(s, smoothstep(0.0, 1.0, a.sitk)); a.x = p.x; a.z = p.y; return a.sitk >= 1.0
func got(k: String) -> bool: return G.found.has(k)
func find(k: String) -> void: G.found[k] = 1
var task_k := ""
func set_task() -> void:
	if G.night > 3: task_k = "wait"; task = S.tasks.wait; return # всё, что искали, позади
	var N: int = G.night; var L := [["key6", "key6"], ["crew", "w6"], ["", 1], ["key5", "key5"], ["suit", "w5"], ["", 2], ["key8", "key8"], ["seat", "w8"], ["", 3], ["keyL", "keyL"], ["lever", "loco"]]
	for q in L:
		if q[0] == "": if N < q[1]: break
		if q[0] != "" and not got(q[0]): task_k = q[1]; task = S.tasks[task_k]; return
	task_k = "wait"; task = S.tasks.wait
## записка на сейчас: дошёл до вагона — что в нём сделать; всё нашёл — кто о чём просит
func can_help(p: Dictionary, c: Dictionary) -> bool: # просьба, которую сейчас можно исполнить
	return p.get("ask", 0) == 1 and not c.lock or p.req != "" and not c.lock and (p.req != "tea" or G.tea > 0 or hold == "tea") and (p.req != "look" or c.p.size() > 1)
func task_now() -> String:
	if not a3.wave.is_empty(): return a3.task()
	if not a3.rnd.is_empty(): return D.t("Останови доктора. Купе %d.") % (a3.rnd.i + 1)
	if G.night == 6 and room != "w7" and a3.pend.size(): return D.t("Стучат в седьмом. Беги назад!")
	if G.night > 3 and G.nora != G.night: return S.tasks.wait4
	if G.night == 5 and T < 0.4 and on: return S.tasks.wait5
	if G.night == 6: return S.tasks.wait6
	if task_k == room: return S.tasks.get(task_k + "i", task)
	if task_k != "wait": return task
	for x in alive(): if x.p.get("ask", 0) == 1 and not x.c.lock: return S.ebba.t % (x.i + 1)
	for x in alive(): if can_help(x.p, x.c): return D.t({"tea": "%s просит чаю. Купе %d.", "lost": "%s ищет варежку. Купе %d.", "sit": "%s просит посидеть рядом. Купе %d.", "look": "%s боится, что рядом мертвец. Купе %d.", "lamp": "%s просит погасить лампы. Купе %d.", "door": "%s просит открыть тамбур. Купе %d."}[x.p.req]) % [x.p.name.split(" ")[0], x.i + 1]
	return D.t("Обойди купе. Всё спокойно? Присядь у печки и жди рассвета.")
func gain(k: String, n := 1) -> void:
	if k == "lut": G.money += 3
	elif G.has(k): G[k] += n
	Snd.fx("coin" if k == "lut" else "paper"); ui.slip(D.t("НАХОДКА"), S.finds[k]); top(clock_s); await wait_s(0.4)
func read_page(i: int) -> void: G.pages[i] = 1; Snd.fx("paper"); await ui.card(D.t("ПОСЛЕДНЯЯ СТРАНИЦА") if i == 3 else D.t("ЖУРНАЛ ПРЕЖНЕГО ПРОВОДНИКА"), S.journal[i], [{"t": D.t("Закрыть"), "c": "go"}], "paper")
func dark_car() -> void: set_shot({"room": "w7", "wide": true, "st": {"power": 0.2}, "cam": func(t): return {"x": 1 + minf(4, t * 0.12), "y": 1.6, "z": 0.75, "yaw": 1.57, "pitch": 0.0, "fov": 1.1}})
func put(id: String, r: String, x: float, z: float, k: Variant, y := 0.05) -> void: items.append({"id": id, "room": r, "x": x, "z": z, "k": k, "y": y})
func rules_n() -> void: await ui.card(D.t("НОЧЬ"), D.t("Ходи по поезду: двери купе открываются сами. Говори с людьми, носи им чай, ищи ключи и находки.\n\nСледи за печкой. Попутчик чай не пьёт.\n\nПод утро попутчики выйдут в коридор. Если у кого-то меняется лицо, свети фонарём прямо в него."), [{"t": D.t("Начать обход"), "c": "go"}], "dark")
## карточка ночи: карта, число и что нового — картинками
func plan(N: int, more: Array, how: String, lesson: bool) -> Control:
	var nw := Book.box(not ui.land, 18); nw.set_meta("turn", 1); nw.add_child(route_map()); var nv := Book.box(true, 10); nw.add_child(nv); nv.add_child(Book.lab(ui, D.t("Сегодня %s") % today(), 26, UI.RED))
	if lesson: nv.add_child(Book.lab(ui, D.t("Первого пассажира проверим вместе. Подсказки на экране скажут, что делать."), 22)); return nw
	for c: Control in Book.news(self, N): nv.add_child(c)
	for q: String in more: nv.add_child(Book.lab(ui, q, 21))
	if how != "": nv.add_child(Book.lab(ui, how, 18))
	return nw
func rules_p() -> void:
	await ui.card(D.t("НОЧЬ %d. %s") % [1, S.stations[0].to_upper()], "", [{"t": D.t("Понятно"), "c": "go"}], "", plan(0, [], "", false))
func night() -> void:
	var my := run; var N: int = G.night; await ui.fade(true); hush(); Snd.music("night")
	if my != run: return
	if alive().is_empty() and N < 4: top(D.t("НОЧЬ")); dark_car(); await ui.fade(false); await ui.card(D.t("НИКОГО"), D.t("В вагоне ни одного пассажира. Только печка гудит."), [{"t": D.t("Ждать утра"), "c": "go"}], "dark"); if my == run: ending("empty")
	if my != run or alive().is_empty() and N < 4: return
	var gl := Folk.story("gleb", N); gl.rider = false; a3.g = self; act = [man(gl, 3.12, 1.05, {"gleb": true, "room": "w7", "key": "gleb"})]
	if N > 3: act.append(a3.nora())
	for x in alive(): var p: Dictionary = x.p; p.out = false; p.next = 0.06 + randf() * 0.5; p.req = ""; p.done = {}; var a := man(p, 0, 0, {"room": "w7", "cab": x.i, "seat": p.seat, "still": Folk.r0(p)}); sit_down(a); act.append(a)
	var fz := ["zoya", "m07", "f10", "gleb", "m11"]; for i in 5: act.append({"fz": i, "p": {"g": "m"}, "key": "fz%d" % i, "sd": 20 + i, "look": fz[i], "room": "w8", "x": 2.36 + i * 2, "z": 2.5 if i % 2 else 0.5, "pose": "sit", "shut": true, "still": true, "size": 1.0})
	var hs := Folk.mix(humans()); var rs := Folk.mix(riders()); var kinds := ["tea", "lost", "sit"]; if N: kinds.append("look")
	kinds.shuffle(); items = []
	for i in mini(2, hs.size()):
		var x: Dictionary = hs[i]; x.p.req = "tea" if kinds[i] == "look" and x.c.p.size() < 2 else kinds[i]
		if x.p.req == "lost" and got("key6") and randf() < 0.5: put("glove", "w6", 3 + randf() * 6, 1.4, "glove")
		elif x.p.req == "lost": put("glove", "w7", Folk.pick([1.0, 7.0, 11.0, 14.6]), 0.5, "glove")
	items = items.filter(func(q): return hs.slice(0, 2).any(func(x): return x.p.req == "lost"))
	if N == 6:
		items = []; for x in alive(): x.p.req = ""
	if N == 5 and G.timTruth == 0: for x in alive(): if x.p.get("key", "") == "ebba": x.p.ask = 1
	if N < 6 and rs.size() and N and randf() < 0.7: rs[0].p.req = Folk.pick(["lamp", "door"])
	if not got("key6"): put("key6", "w7", 10, 1.1, "key6")
	if not G.pages.has(0): put("pg0", "w7", 4.5, 3.05, 0, 0.8)
	if not G.pages.has(1): put("pg1", "w6", 9.3, 2.35, 1, 0.78)
	if not G.pages.has(2) and N: put("pg2", "w5", 11.2, 1.7, 2)
	if not G.pages.has(3) and N > 1: put("pg3", "w8", 3.6, 1.6, 3)
	var loot := Folk.mix(["coal", "tea", "batt", "lut", "lut", "tea"]); put("l0", "w6", 2 + randf() * 8, 0.5, loot[0]); put("l1", "w5", 5.6, 0.8, loot[1]); put("l2", "w8", 3 + randf() * 7, 1.4, loot[2]); put("l3", "w7", 3.4 + randf(), 2, loot[3]); G.box = {}
	if N: for r in ["w5", "w8"]: act.append({"lurk": true, "p": {}, "key": "lurk" + r, "sd": 6, "look": "f17" if r == "w5" else "priest", "x": 10.8 if r == "w5" else 1.6, "z": 1.5, "pose": "stand", "still": true, "room": r, "odd": 0.8, "size": 1.0})
	cup_on = false; mine = {}; mv = {}; extra = false; lamp_told = false; room = "w7"; X = 3.9; Z = 0.72; yaw = -1.12; pitch = -0.08; goal = {}; hold = ""; beam = 0; on = true; busy = true; doors = {}; T = 0; drain = 0; hunting = false; knock_d = {}; talk_p = {}; cut = true; kills = []; clock_s = ""
	ev = [[randf_range(0.18, 0.4), "knock"], [randf_range(0.76, 0.87), "hunt"]]; if N == 0 or randf() < 0.75: ev.append([randf_range(0.6, 0.71), "knock"])
	if N: ev.append([randf_range(0.42, 0.55), "hunt"])
	if N > 1 and randf() < 0.5: ev.append([randf_range(0.2, 0.33), "hunt"])
	if N and randf() < 0.8: ev.append([0.15, "piano"])
	if N == 2: ev.append([randf_range(0.34, 0.4), "dark"])
	ev.append([randf_range(0.5, 0.6) if N == 1 else randf_range(0.3, 0.38), "stow"])
	if N > 1: ev.append([randf_range(0.58, 0.66), "stow"])
	if N == 6: ev = [[0.63, "hunt"]] if riders().size() else [] # здесь ломятся по очереди, остальное не мешает
	ahead(["me"]); a3.plan(N, ev); ev.sort_custom(func(a, b): return a[0] < b[0]); sc.plan(N); set_task(); spots_f = _night_spots; tick_f = _night_tick; walk_view(); ui.clr(); clock_n(); await ui.fade(false)
	if my != run: return
	if N == 0 and not Guide.on(): await rules_n()
	if my != run: return
	night_end = Wait.new(); busy = false; if N == 0 and Guide.on(): guide.night()
	if N and G.batt < 1: G.batt = 1; Snd.fx("paper"); ui.slip(D.t("ГУСТАВ"), D.t("Отдал тебе батарейку из своего фонаря: без света в коридор нельзя."))
	await night_end.val()
	if my != run or G.over: return
	while busy or kills.size(): await wait_s(0.12); if my != run or G.over: return
	if N == 0 and Guide.on(): guide.off()
	guide.stop(); sc.drop(); on = false; hush(); ui.info.visible = false; ui.clr(); G.dark = 0; dim = false
	if N == 6: await a3.dawn(); return
	await a3.nora_must()
	if my == run: await morning()
## часы в мире: на станции — сколько до отхода в 23:00, в поезде — время ночи; рядом слышно, как тикают
var tick_s := -1
func clocks() -> void:
	var tr := room.begins_with("w") or room == "loco"; w3.now = 82620.0 + tick_t if G.is_empty() else 82800.0 + clampf(T, 0.0, 1.0) * 25200.0 if tr else 82800.0 - maxf(0.0, sec)
	w3.tick_real = tick_t if tr else -1.0; var i := floori(tick_t if tr else w3.now); if i == tick_s: return
	tick_s = i; if menu.visible or not shot.is_empty() or not line.is_empty(): return
	var d := 9.0; for p: Vector3 in w3.clock_at(): d = minf(d, Vector2(p.x - X, p.z - Z).length())
	if d < 3.2: Snd.fx("tick", 0.0, -9.0 - d * 5.0, 0.94 if i % 2 else 1.0)
func clock_n() -> void:
	var m := 23 * 60 + int(T * 420); var c := "%s. %02d:%d0" % [{"w7": D.t("Вагон 7"), "w6": D.t("Ресторан"), "w5": D.t("Багажный"), "w8": D.t("Вагон 8"), "loco": D.t("Паровоз")}[room], m / 60 % 24, m % 60 / 10]; if c != clock_s: clock_s = c; top(c)
func _night_tick(dt: float) -> void:
	var N: int = G.night; var sl := 0.6 if D.cfg.slow else 1.0; T = minf(1.0, T + dt / NIGHT * sl * (0.6 if N == 6 else 1.0)); var was: float = G.heat; G.heat = maxf(0, G.heat - dt / 66 * sl * (0.65 if N == 6 else 1.0)); if was > 0 and G.heat <= 0: G.cold += 1
	if was > 0 and G.heat <= 0 and humans().size(): ui.slip(D.t("ПЕЧКА ПОГАСЛА"), (D.t("%s стучит зубами. Подбрось угля.") if N == 6 else D.t("%s стучит зубами. Не подбросишь угля, к утру кто-то замёрзнет.")) % Folk.pick(humans()).p.name.split(" ")[0]); buzz(150)
	beam = maxf(0, beam - dt); clock_n(); sc.tick(dt); a3.tick(dt); mood(dt)
	if rm().dark and G.batt > 0: drain += dt * sl; if drain > 28: drain = 0; G.batt -= 1
	while ev.size() and T >= ev[0][0]:
		var e: String = ev.pop_front()[1]
		if e == "knock": knock()
		elif e == "hunt": hunt()
		elif e == "dark": blackout()
		elif e == "dark2":
			if G.dark == 2 and not hunting: hunt()
		elif e == "stow": stow()
		elif e != "piano": a3.event(e)
		elif room != "w6": for q in [[69, 0.0], [72, 0.5], [70, 1.0], [65, 1.7]]: Snd.note(q[0], q[1])
		if e == "piano" and room != "w6": ui.slip(D.t("РЕСТОРАН"), D.t("Там кто-то играет на пианино."))
	if not knock_d.is_empty() and T > knock_d.till: var kr: bool = knock_d.r; knock_d = {}; ui.slip(D.t("ТАМБУР"), D.t("Кто-то провёл ногтем по двери сверху донизу.") if kr else D.t("За дверью больше никого."))
	for a in act.duplicate():
		if a.has("fz") or a.has("gleb"): continue
		if a.has("lurk"):
			if a.room != room or busy: continue
			var v := Vector2(a.x - X, a.z - Z); var d := v.length(); var lit: bool = G.batt > 0 and absf(wrapf(atan2(v.x, v.y) - yaw, -PI, PI)) < 0.55; a.moving = not lit; a.lift = 0 # идёт ногами, а не едет
			if not lit: var m := minf(d, (1.05 + N * 0.1) * sl * dt); a.x -= v.x / d * m; a.z -= v.y / d * m; a.dist = a.get("dist", 0.0) + m; if randf() < dt * 0.8: Snd.fx("step")
			if not lit and d < 0.7: lurked(a); continue
			# посветил в упор — уходит до утра: иначе мимо него не пройти ни к пустому месту, ни к паровозу
			a.lit = a.get("lit", 0.0) + dt if lit and d < 3.4 else 0.0
			if a.lit > 0.6: act.erase(a); glitch = 0.09; Snd.fx("flick"); Snd.fx("breath", 0.12); ui.slip(D.t("СВЕТ В УПОР"), D.t("Лампа мигнула, и в проходе уже никого. Можно идти."))
			continue
		drive(a, dt)
	if kills.size() and not busy: var k: Array = kills.pop_front(); kill(k[0], k[1], k[2])
	for x in alive():
		var p: Dictionary = x.p; var a := act_of(p); if a.is_empty() or p.out or x.c.lock or hunting or a.get("hunt") or talk_p.get("id", -1) == p.id or p.req != "" or N == 6 or not a3.rnd.is_empty() or T <= p.next or T >= 0.75: continue
		if act.filter(func(q): return q.p.get("out", false)).size() < 2: var to: Array = Folk.pick(([[4.9, 0.42], [14.6, 0.42], [6 + x.i * 2, 0.42]] if Folk.r0(p) else [[1.5, 0.42], [6.8, 0.42], [9.0, 0.42], [11.2, 0.42], [13.2, 0.42]]).filter(func(s): return not act.any(func(q): return q.p.get("out", false) and Vector2(q.x - s[0], q.z - s[1]).length() < 1.3 or q.has("spot") and q.p.get("out", false) and absf(q.spot - s[0]) < 1.3)) + [[7.9, 0.42]]); get_up(a, to[0], to[1]); a.spot = to[0]; a.back = T + 0.1 + randf() * 0.1
	if T >= 1 and N == 5: a3.pend.clear() # рассвет: что не успело случиться, уже не случится
	if T >= 1 and night_end and a3.wave.is_empty() and a3.pend.is_empty() and a3.rnd.is_empty(): night_end.done()
func drive(a: Dictionary, dt: float) -> void:
	if a.room == "-": return # на время сцены спрятан
	var p: Dictionary = a.p; if talk_p.get("id", -1) == p.id: a.moving = false; a.lift = 0; return
	if a.get("hunt", false): stalk(a, dt); return
	if not p.out or not (a.get("going", false) and a.way.is_empty()) and not step(a, 0.85, dt): return
	if a.get("going", false):
		if settle(a, dt): a.going = false; a.act = ""; sit_down(a); p.next = T + 0.2 + randf() * 0.5
	elif T > a.get("back", 0.0): a.going = true; go_seat(a)
## чужой прыгает на подножку посреди ночи, входит через тамбур и садится среди людей: высадил прежнего — всё равно не спи
func stow() -> void:
	if riders().size() >= (2 if G.night > 2 and T < 0.5 else 1) or G.night == 0 and humans().size() < 2: return
	var here := cab_of(X, Z) if room == "w7" else -1; var c: Array = G.cab.filter(func(q): return q.p.size() == 1 and not q.lock and G.cab.find(q) != here); if c.is_empty(): c = G.cab.filter(func(q): return q.p.is_empty() and not q.lock and G.cab.find(q) != here)
	if c.is_empty(): return
	var p := Folk.random("R", G); var q: Dictionary = Folk.pick(c); p.st = "in"; p.stow = 1
	if G.night > 1 and randf() < 0.5: # двойник
		var L := humans().filter(func(x): return x.c != q); if L.size(): var o: Dictionary = Folk.pick(L).p; p.name = o.name; p.look = o.look; p.g = o.g; p.twin = true
	p.seat = 1 if q.p.any(func(x): return x.seat == 0) else 0; q.p.append(p); p.req = ""; p.next = T + 0.3; p.done = {}
	var a := man(p, 0.7 if room == "w7" and X > 9 else 15.3, 0.75, {"room": "w7", "cab": G.cab.find(q), "seat": p.seat, "still": true}); p.out = true; a.going = true; act.append(a); go_seat(a)
	Snd.fx("door"); Snd.fx("wind"); buzz(120); G.stows += 1; ui.slip(D.t("КТО-ТО СЕЛ НА ХОДУ") if G.stows < 2 else S.twin[0], D.t("На одного больше. Посвети в глаза и высади лишнего.") if G.stows < 3 else S.twin[1])
func board(p: Dictionary) -> int: # тот, кого оставили, вошёл с подножки: ищет свободное место
	for i in 4:
		var c: Dictionary = G.cab[i]; if c.lock or c.p.size() > 1: continue
		p.st = "in"; p.out = false; p.next = T + 0.15; p.req = ""; p.seat = 1 if c.p.any(func(x): return x.seat == 0) else 0; c.p.append(p); var a := man(p, 0, 0, {"room": "w7", "cab": i, "seat": p.seat}); sit_down(a); act.append(a); return i
	return -1
## третья ночь: во всём поезде гаснет свет, щиток у купе проводника
func blackout() -> void: dim = G.dark == 1; G.dark = 2; Snd.fx("flick"); Snd.fx("door", 0.5); buzz(200); ui.slip(S.dark3[0], S.dark3[1]); ev.append([T + 0.09, "dark2"]); ev.sort_custom(func(a, b): return a[0] < b[0])
func _fuse() -> void: # щелчок, поворот в темноте, вспышка: за спиной стоит кто-то с лицом из зеркала
	var my := run; var fx := {"x": 4.85, "z": 1.5, "pose": "stand", "size": 0.93, "key": "fuse"}; walk_view(); ui.slip_p.visible = false; look_at_p(fx); await wait_s(0.25); if my != run: return
	var sw := Vector3(4.85, 1.42, 1.47); await hand("q", sw, 0.0, 1.0, 0.32); if my != run: return
	Snd.fx("click"); await slide(sw + Vector3(0, 0.07, 0), 0.0, 0.14); await hand("q", sw, 1.0, 0.0, 0.25); if my != run: return
	var far := func(x: float) -> float: return act.filter(func(q): return q.room == "w7").map(func(q): return Vector2(q.x - x, q.z - 0.75).length()).reduce(func(m, d): return minf(m, d), 9.0)
	Z = 0.75; var xl := clampf(X - 1.5, 0.6, 15.0); var xr := clampf(X + 1.5, 0.6, 15.0); var a := {"p": {}, "key": "fuse", "sd": 6, "look": "me", "x": xr if far.call(xr) >= far.call(xl) else xl, "z": 0.75, "pose": "stand", "still": true, "room": "w7", "odd": 0.9, "act": "claw", "size": 1.0, "fz": 9}
	var hid := act.filter(func(q): return q.room == "w7" and (Vector2(q.x - a.x, q.z - 0.75).length() < 1.7 or Vector2(q.x - X, q.z - 0.75).length() < 1.5)); for q in hid: q.room = "-" # никто не должен слиться с фигурой
	act.append(a); look_at_p(a); await wait_s(0.6)
	if my != run: return
	lit = true; Snd.fx("scare", 0, -14.0); buzz(120); await wait_s(0.3)
	if my != run: return
	a.x += signf(X - a.x) * 0.3; await wait_s(0.16)
	if my != run: return
	Snd.fx("flick"); lit = false; act.erase(a); G.dark = 2; await wait_s(0.16)
	if my != run: return
	G.dark = 1 if dim else 0; G.box.palm = 1; lit = true; for q in hid: q.room = "w7"
	look_at_p(fx); await wait_s(0.35)
	if my != run: return
	await say("", S.dark3on, true); lit = false; walk_view()
func hunt() -> void:
	if not a3.rnd.is_empty() or not a3.wave.is_empty(): ev.append([T + 0.03, "hunt"]); ev.sort_custom(func(a, b): return a[0] < b[0]); return
	if not riders().any(func(x): return not x.c.lock or x.c.p.any(func(v): return not v.rider and not v.out)): # выходить некому: заперты или высажены
		if riders().size() and room == "w7": Snd.fx("lock"); ui.slip(D.t("КУПЕ %d") % (riders()[0].i + 1), D.t("Кто-то скребёт дверь изнутри. Замок держит."))
		elif riders().is_empty() and not extra and T < 0.9: extra = true; stow(); if riders().size(): ev.append([T + 0.05, "hunt"]); ev.sort_custom(func(a, b): return a[0] < b[0]) # всех чужих отсеял: один ещё прыгнет на подножку
		return
	G.hunts += 1; Snd.fx("flick"); hunting = true; glitch = 0.05; var n := 0; var N2: bool = G.night > 1
	for x in riders():
		var a := act_of(x.p); if a.is_empty(): continue
		if x.c.lock: for v in x.c.p: if not v.rider and not v.out: kills.append([x.p, v, x.i]); break
		if x.c.lock: continue
		a.hunt = true; a.act = "claw"; a.odd = 1.0; a.still = false; a.going = false; a.eat = 0.0; a.wait = 4.5 if room == "w7" else 10.0; a.vic = {}; a.me = N2 and n == 0 and randf() < 0.4; a.flee = false; x.p.out = true; send(a, 6 + x.i * 2, 0.72); n += 1
	if n: guide.once("hunt", D.t("Попутчик вышел в коридор за жертвой. Подойди, посмотри прямо на него и нажми «Фонарь»: свет его прогонит. Фонарь сел? Жми «Свисток» и отходи к горящей печке."), func(): return ui.lamp_r, func(): return hunting)
	if n: Snd.music("hunt"); ui.slip(D.t("СВЕТ МИГНУЛ") if room == "w7" else D.t("ШУМ В СЕДЬМОМ"), ((D.t("Фонарь сел, а попутчик идёт за тобой. Беги к печке!") if G.heat > 0.15 and act.any(chased) else D.t("Фонарь сел. Свистни и веди попутчика к печке!") if G.heat > 0.15 else D.t("Фонарь сел, печка остыла. Разожги её и свистни!")) if G.batt < 1 else D.t("Кто-то вышел в коридор. Свети!") if G.hunts < 3 else "") if room == "w7" else D.t("Беги назад!")); buzz(250); Snd.fx("wind"); Snd.fx("heart", 0.8); Snd.fx("heart", 1.8); Snd.fx("heart", 2.7)
	else: ui.slip(D.t("СВЕТ МИГНУЛ"), D.t("Все на местах.") if G.hunts < 3 else ""); hunting = false
## музыка ночи по обстановке: идёт охота — погоня; рядом кто-то есть, темно или стучат — тянет холодом; осада — своя тема
var calm_t := 0.0
func mood(dt: float) -> void:
	var m := "night"
	if hunting or not a3.wave.is_empty(): m = "hunt"
	elif G.night == 6: m = "siege"
	elif int(G.get("dark", 0)) > 0 or not knock_d.is_empty() or not sc.lure.is_empty() or sc.on in ["face", "hands", "steps", "wall", "double", "under"] or kills.size() or bool(rm().dark) or act.any(func(a): return a.has("lurk") and a.room == room): m = "dread"
	calm_t = 0.0 if m != "night" else calm_t + dt
	if m == "night" and Snd.cur in ["dread", "hunt"] and calm_t < 4.0: return # тревога отпускает не сразу
	Snd.music(m)
func hunt_over(a: Dictionary) -> void:
	a.act = ""; a.hunt = false; a.lit = 0.0; a.stun = 0.0; a.odd = 0.0; a.flee = false; a.still = true; sit_down(a); a.p.next = 2.0
	if not act.any(func(x): return x.get("hunt", false)): hunting = false
func stalk(a: Dictionary, dt: float) -> void:
	if a.get("stun", 0.0) > 0.0: # луч пригвоздил: стоит, закрывается рукой, и только потом бежит
		a.stun -= dt; a.moving = false; return
	a.lit = 0.8 if a.flee else 0.4; if a.flee: a.act = "" # бежит — руку от лица убрал
	if a.flee: if (a.way.is_empty() or step(a, 2.5, dt)) and settle(a, dt * 1.6): hunt_over(a)
	if a.get("flee", false) or not a.hunt: return
	if a.wait > 0: if step(a, 1, dt): a.wait -= dt
	if a.wait > 0: return
	if a.get("me", false): if room != "w7": a.me = false # этот идёт не к пассажирам, а к проводнику
	if not a.get("me", false) and (a.vic.is_empty() or not alive().any(func(x): return x.p.id == a.vic.id and not (x.c.lock and not x.p.out))):
		var best := {}; for v in G.cab[a.cab].p: if not v.rider and not v.out: best = v
		if best.is_empty(): var bd := 99.0; for x in humans(): var q := act_of(x.p); if not x.c.lock and not q.is_empty() and absf(q.x - a.x) < bd: bd = absf(q.x - a.x); best = x.p
		a.vic = best; a.aim = 0.0
	var t := Vector2(X, Z); if not a.vic.is_empty(): var q := act_of(a.vic); t = Vector2(q.x, q.z)
	elif room != "w7": hunt_over(a); return
	var d := t.distance_to(Vector2(a.x, a.z))
	if a.vic.is_empty() and X < 5.0 and d < 2.4 and G.heat > 0.15 and not busy: # сел фонарь — спасает огонь: к горящей печке замёрзшие не подходят
		a.flee = true; a.act = "shield"; a.eat = 0.0; a.stun = 0.7; go_seat(a); Snd.fx("bad"); ui.slip(D.t("ОГОНЬ"), D.t("К горящей печке попутчики не подходят.")); return
	if d < 0.8:
		a.way = []; step(a, 0, dt); a.eat += dt; if a.vic.is_empty() and busy: a.eat = minf(a.eat, 0.4) # договорил — есть секунда поднять фонарь
		if not a.vic.is_empty() and a.eat > 3.4:
			var v: Dictionary = a.vic; hunt_over(a); for i in 4: if G.cab[i].p.any(func(x): return x.id == v.id): kills.append([a.p, v, i])
		elif a.vic.is_empty() and a.eat > 1.6 and not busy: a.eat = 0.0; caught(a)
		return
	a.aim = a.get("aim", 0.0) - dt; if a.aim <= 0 and (a.way.is_empty() or (a.way[-1] as Vector2).distance_to(t) > 0.35): a.aim = 0.6; a.way = route("w7", a.x, a.z, t.x, t.y)
	step(a, (0.72 + G.night * 0.07) * (0.6 if D.cfg.slow else 1.0), dt)
func sees(a: Dictionary) -> bool:
	var v := Vector2(a.x - X, a.z - Z); var ca := cab_of(a.x, a.z); var cw := cab_of(X, Z)
	return v.length() < 6.5 and absf(wrapf(atan2(v.x, v.y) - yaw, -PI, PI)) < 0.42 and (ca == cw or ca == -1 and absf(mid_x(cw) - a.x) < 0.8 or cw == -1 and absf(mid_x(ca) - X) < 0.8)
var extra := false; var lamp_told := false; var dark_told := ""
func slip_busy() -> bool: return ui.slip_p.visible
var low_batt := false # на перроне напомнили про батарейки
var cup_on := false # выпил и поставил стакан под кран
var missed := false # первый промах заряда не стоит
func shine() -> bool:
	G.batt -= 1; if room != "w7": return false
	var h := act.filter(func(a): return a.get("hunt", false) and not a.flee and sees(a)); if h.is_empty(): return false
	for a in h: a.flee = true; a.act = "shield"; a.eat = 0.0; a.stun = 0.95; a.lit = 1.3; go_seat(a)
	Snd.fx("bad"); ui.slip(D.t("СВЕТ"), D.t("Свет спугнул: %s. Купе %d.") % [", ".join(h.map(func(a): return a.p.name.split(" ")[0])), h[0].cab + 1]); return true
## испуг — не картинка во весь экран, а сам вагон: свет гаснет, у самого уха дышат, лампа мигает — и он уже рядом. Лицо спокойное, это и страшно
## 0 — темнота и сразу вплотную; 1 — три вспышки, каждая ближе; 2 — впереди пусто, шаги за спиной, оборачиваешься
func scare(look: String, from := {}) -> void:
	var my := run; var hard: bool = D.cfg.scare; var vol := 0.0 if hard else -10.0; scare_n += 1; var kind := scare_n % 3 if hard else 0; var was := shot; hush()
	var ox: float = X if room != "perron" else C.x; var oz: float = Z if room != "perron" else C.z; var ya := yaw
	if not from.is_empty() and from.get("room", "") == room and Vector2(from.x - ox, from.z - oz).length() < 3.0 and Vector2(from.x - ox, from.z - oz).length() > 0.05: ya = atan2(from.x - ox, from.z - oz)
	elif room == "w7" and cab_of(ox, oz) == -1: ya = PI / 2 * (1.0 if ox < 2.0 else -1.0 if ox > 14.0 else signf(sin(yaw)) if absf(sin(yaw)) > 0.05 else 1.0)
	elif room == "w7": ya = PI
	var far := func(d: float) -> bool: return room != "perron" and walkable(ox + sin(ya) * d, oz + cos(ya) * d) and walkable(ox + sin(ya) * d * 0.5, oz + cos(ya) * d * 0.5)
	if kind == 1 and not far.call(3.2): kind = 0
	var g := man({"look": look, "id": -7, "rider": true}, 0, 0, {"key": "scr%d" % scare_n, "room": room, "fix": true, "still": true, "puff": false, "wide": true, "act": "knife", "lit": 0.12}); var near := 0.46 if hard else 1.1; cine = my
	var put_at := func(d: float) -> void: g.x = ox + sin(cs.ya) * d; g.z = oz + cos(cs.ya) * d; g.face = cs.ya + PI
	var cs0 := {"ya": ya, "back": 0.0, "roll": 0.0, "pitch": 0.0}; cs = cs0; var st := {"doors": doors, "power": 0.02, "gain": 0.12 if room == "perron" else 1.0, "beam": 0.0, "heat": G.get("heat", 1.5), "locked": G.cab.map(func(c): return c.lock) if G.has("cab") else [0, 0, 0, 0]}; var L := act.filter(func(a): return a.room == room and not is_same(a, from) and Vector2(a.x - ox, a.z - oz).length() > 1.7)
	set_shot({"room": rid(), "wide": true, "actors": L, "st": st, "cam": func(_t): return {"x": ox - sin(cs0.ya) * cs0.back, "y": 1.6 - duck, "z": oz - cos(cs0.ya) * cs0.back, "yaw": cs0.ya, "pitch": cs0.pitch, "roll": cs0.roll, "fov": 1.05}})
	var on_off := func(p: float) -> void: st.power = p; st.gain = maxf(p, 0.12) if room == "perron" else 1.0; Snd.fx("flick", 0.0, vol - 4.0)
	Snd.duck(0.12); on_off.call(0.02); await wait_s(0.5); if my != run: return
	if kind == 1:
		for q: Array in [[3.2, 0.2], [1.7, 0.16]]:
			put_at.call(q[0]); shot.actors = L + [g]; on_off.call(0.6); await wait_s(q[1]); if my != run: return
			st.power = 0.02; Snd.fx("boot", 0.12, vol - 5.0); Snd.fx("boot", 0.42, vol - 2.0); await wait_s(0.72); if my != run: return
	elif kind == 2:
		on_off.call(0.6); await wait_s(0.6); if my != run: return
		Snd.fx("boot", 0.0, vol - 7.0); Snd.fx("boot", 0.45, vol - 4.0); await wait_s(0.8); if my != run: return
		st.power = 0.02; cs0.ya += PI
	Snd.fx("breath_near", 0.0, vol + 1.0); await wait_s(1.0); if my != run: return
	put_at.call(near + 0.3); shot.actors = L + [g]; on_off.call(0.62); Snd.fx("sting", 0.0, vol - 2.0); buzz(420 if hard else 120)
	if hard: var tw := create_tween().set_parallel(); tw.tween_method(func(v: float): put_at.call(near + 0.3 * (1.0 - v)); cs0.back = 0.1 * v; cs0.roll = 0.05 * sin(v * 5.0); cs0.pitch = 0.03 * sin(v * 3.0), 0.0, 1.0, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD); Snd.fx("gasp", 0.08, vol - 3.0)
	await wait_s(0.85); if my != run: return
	on_off.call(0.02); shot.actors = L; await wait_s(0.45); if my != run: return
	Snd.duck(1.0); shot = was; cut = true; cine = -1
var cs := {}; var cine := -1 # на испуге кнопок и чисел на экране нет
## попутчик добрался до человека: ты это слышишь, а когда лампа загорается — видишь, кто стоит в дверях купе
func kill_seen(p: Dictionary, v: Dictionary, i: int) -> void:
	var my := run; var cx := 6.0 + i * 2.0; var sd := -1.0 if i > 1 else 1.0; var vol := 0.0 if D.cfg.scare else -8.0; var shut: bool = G.cab[i].lock; hush()
	var D1 := doors.duplicate(); D1[i] = 0.0 if shut else 1.0; var st := {"doors": D1, "power": 0.02, "beam": 0.0, "heat": G.heat, "locked": G.cab.map(func(c): return c.lock)}; var k := man({"look": p.look, "id": -8, "rider": true}, cx, 1.22, {"key": "kl%d" % scare_n, "room": "w7", "fix": true, "still": true, "puff": false, "wide": true, "act": "knife", "lit": 0.1}); scare_n += 1; k.face = atan2(sd * 2.1, -0.62); cine = my
	set_shot({"room": "w7", "wide": true, "actors": [], "st": st, "cam": func(t): return {"x": cx + sd * (2.1 - 0.05 * t), "y": 1.55, "z": 0.6, "yaw": atan2(-sd * 2.1, 0.62), "pitch": -0.05, "fov": 1.0}})
	Snd.duck(0.15); Snd.fx("flick", 0.0, vol); await wait_s(0.7); if my != run: return
	Snd.fx("stab", 0.0, vol - 5.0, 0.9); Snd.fx("gasp" if v.g == "m" else "gasp_f", 0.08, vol - 5.0); Snd.fx("fall", 0.9, vol - 6.0); await wait_s(1.7); if my != run: return
	if shut: # купе на замке: видно только дверь
		st.power = 0.55; Snd.fx("flick", 0.0, vol - 4.0); for q in 3: Snd.fx("knock", 0.3 + q * 0.5, vol - 6.0 - q * 4.0, 0.9)
		await wait_s(2.2)
	else:
		st.power = 0.6; shot.actors = [k]; Snd.fx("flick", 0.0, vol - 4.0); Snd.fx("sting", 0.0, vol - 7.0); buzz(160); await wait_s(1.5); if my != run: return
		st.power = 0.02; Snd.fx("flick", 0.0, vol - 4.0); await wait_s(0.6); if my != run: return
		shot.actors = []; st.power = 0.6; Snd.fx("flick", 0.0, vol - 6.0); await wait_s(0.9)
	if my == run: Snd.duck(1.0); cine = -1
func kill(p: Dictionary, v: Dictionary, i: int) -> void:
	var my := run; if G.over or not alive().any(func(x): return x.p.id == v.id) or not alive().any(func(x): return x.p.id == p.id): return
	busy = true; drop(v); G.stat.killed.append(v); G.died += 1; if G.night == 6: G.saved = maxi(0, G.saved - 1)
	if room == "w7": await kill_seen(p, v, i)
	else: Snd.fx("gasp" if v.g == "m" else "gasp_f", 0.0, -14.0); Snd.fx("fall", 0.7, -12.0); await wait_s(1.4) # ты в другом вагоне: только слышно
	if my != run: return
	walk_view(); await say("", D.t("Купе %d. %s: пустое место, ещё тёплое.") % [i + 1, v.name], true); if my == run: busy = false
func caught(a: Dictionary) -> void:
	var my := run; busy = true; for q in act: q.eat = 0.0 # второй не ловит, пока пугает первый
	if G.batt < 1: G.over = true; by_hunt = true; hunter = a.look; ending("knock"); return # дальше — finale.gd: темнота и нож
	await scare(a.look, a)
	if my != run: return
	if G.batt > 0: G.batt -= 1; a.flee = true; go_seat(a); walk_view(); busy = false; ui.slip(D.t("ФОНАРЬ ПОМОГ"), D.t("Попутчик отступил. Потрачен один заряд."))
func lurked(a: Dictionary) -> void:
	var my := run; busy = true; await scare(a.look, a)
	if my != run: return
	if G.batt > 0: G.batt -= 1
	var b: bool = a.room == "w5"; a.x = 10.8 if b else 1.6; a.z = 1.5; room = "w7"; X = 15.0 if b else 1.0; Z = 0.75; yaw = -1.57 if b else 1.57; goal = {}; cut = true; walk_view(); busy = false; ui.slip(D.t("ТЕМНОТА"), S.finds.lurk)
func knock() -> void:
	if not knock_d.is_empty(): # один стук за раз: иначе идёшь открывать людям, а там уже не они
		if T < 0.9: ev.append([T + 0.04, "knock"]); ev.sort_custom(func(a, b): return a[0] < b[0])
		return
	var my := run; var N: int = G.night; var r := randf() < 0.5; var who := {}
	if randf() < 0.65 and G.cab.any(func(c): return c.p.size() < 2 and not c.lock): # стучит тот, кого оставили на перроне
		var L: Array = G.stat.left.filter(func(p): return not p.has("came") and not p.has("met2") and not p.get("final", false)); if L.size(): who = Folk.pick(L); who.came = 1; r = Folk.r0(who)
	var n: int = (3 if N < 3 else Folk.pick([2, 3])) if r else 2 if N < 3 else 1; knock_d = {"r": r, "n": n, "till": T + (0.09 if r else 0.16), "p": who}; Snd.duck(0.3)
	for i in n:
		Snd.fx("knock"); buzz(70); await wait_s(0.62)
		if my != run: return
	if knock_d.is_empty(): Snd.duck(1); return
	Snd.duck(1); ui.slip(D.t("СТУЧАТ"), D.t("Дверь в конце вагона, справа. Два удара: люди. Три: не люди.") if N == 0 else D.t("Дверь в конце вагона, справа. Теперь люди стучат один раз.") if N == 3 else D.t("Дверь в конце вагона, справа. Сколько раз стучали?")); guide.once("knock", D.t("В дверь стучат. Два удара: это люди, иди в конец вагона и открой. Три удара: не люди. Не открывай, просто жди, пока стихнет."), Callable(), func(): return not knock_d.is_empty())
func open_door() -> void:
	if knock_d.is_empty(): return # уже открыли или стук кончился, а точка у двери ещё не погасла
	if knock_d.has("patrol"): knock_d = {}; await a3.patrol_open(); return
	var my := run; var r: bool = knock_d.r; var who: Dictionary = knock_d.get("p", {}); knock_d = {}; var g: Array = ["", ""] if r or not who.is_empty() else Folk.deal("knockH", S.knockH); var t: String = (Folk.deal("knockR", S.knockR) if r else g[0]) if who.is_empty() else S.leftBy.get(who.get("key", "") + ("R" if r else ""), Folk.dealp(who, "leftR", S.leftR) if r else Folk.dealp(who, "leftH", S.leftH)); t = Folk.fem(t, who.get("g", "m")); await say(D.t("За дверью"), t, true, Folk.voice(who) if not who.is_empty() else {"g": "m", "pitch": 0.94, "id": "door", "odd": r})
	if my != run: return
	var v: int = await ui.card(D.t("ОТКРЫТЬ?"), t, [{"t": D.t("Не открывать"), "v": 0}, {"t": D.t("Открыть"), "c": "go", "v": 1}], "dark")
	if my != run: return
	if not v: ui.slip(D.t("ТАМБУР"), Folk.deal("goR", [D.t("Шаги удаляются. Там больше двух ног."), D.t("Никто не уходит. Просто стало тихо."), D.t("Скрип снега. На полном ходу, снаружи."), D.t("Кто-то провёл ногтем по двери сверху донизу.")]) if r else D.t("Шаги удаляются. Обычные, усталые.")); return
	Snd.fx("door")
	if not r and not who.is_empty():
		var i := board(who)
		if i >= 0:
			G.stat.left.erase(who); G.mercy += 0.5; if not who.rider: G.left -= 1
			if who.has("key"): G.met[who.key] = 1
			if who.get("key", "") == "ebba" and G.timTruth == 0: # вошла по стуку: на перроне её не проверили
				if G.home.has("tolik"): G.timTruth = 3
				else: who.ask = 1
			var a := act_of(who); talk_p = who; who.out = true; a.pose = "stand"; a.x = 15.15; a.z = 0.75; a.puff = false; X = minf(X, 13.95); Z = 0.75; await ui.fade(true); cut = true; look_at_p(a); Snd.fx("wind"); await ui.fade(false)
			if my != run: return
			await say(who, who.ok if who.get("ok", "") != "" else Folk.fem(Folk.dealp(who, "leftTy", S.leftTy), who.g), true)
			if my != run: return
			await ui.fade(true); talk_p = {}; sit_down(a); walk_view(); cut = true; ui.slip(D.t("ТАМБУР"), D.t("%s едет дальше. Купе %d.") % [who.name, i + 1]); await ui.fade(false); return
		G.mercy += 0.5; ui.slip(D.t("ТАМБУР"), D.t("Свободных мест нет. Человек согрелся в тамбуре и сошёл на полустанке.")); G.stat.left.erase(who); return
	if not r:
		if g[1] != "": await gain(g[1])
		else: G.mercy += 0.5; G.money += 4; ui.slip(D.t("ТАМБУР"), D.t("Человек постоял рядом и оставил монеты."))
		return
	await scare(who.look if who.has("look") else Folk.face("m", G))
	if my != run: return
	if G.batt > 0: G.batt -= 1; ui.slip(D.t("ТАМБУР"), D.t("Свет в лицо, дверь на засов. Потрачен один заряд."))
	else: G.over = true; ending("knock")
func go_room(to: String, x: float, z: float, ya: float) -> Callable: return func():
	var my := run; await end_door(); if my != run: return
	await ui.fade(true); if my != run: return
	mine = {}; mv = {}; for q in [["c1", "cl1"], ["c2", "cl2"], ["c3", "case"], ["c4", "lid"], ["safe", "sdr"], ["bar", "till"]]: if G.box.has(q[0]): mv[q[1]] = 1.0 # что открыл, так и стоит открытым
	if got("lever"): mv.lev = 1.0
	room = to; X = x; Z = z; yaw = ya; pitch = 0; goal = {}; cut = true; walk_view(); clock_s = ""; clock_n(); await wait_s(0.12); if my != run: return
	await ui.fade(false); if my == run and rm().dark and not G.batt and dark_told != str(G.night) + room: dark_told = str(G.night) + room; ui.slip(D.t("ТЕМНО"), D.t("Без фонаря здесь опасно."))
func search(id: String, x: float, z: float, y: float, t: String, loot: Callable, mark := false) -> Dictionary:
	var b: bool = G.box.has(id); return {"id": id, "x": x, "z": z, "y": y, "t": t, "s": D.t("пусто") if b else "", "off": b, "mark": mark and not b, "my": y + 0.45, "go": _search.bind(id, loot)}
func _search(id: String, loot: Callable) -> void:
	var my := run; G.box[id] = 1; var q: Array = {"bar": ["till", Vector3(2.52, 1.12, 2.08), Vector3(2.52, 1.15, 2.05)], "table": ["", Vector3(9.55, 0.8, 2.35), Vector3(9.52, 0.8, 2.38)], "c1": ["cl1", Vector3(2.3, 1.68, 2.2), Vector3(2.3, 1.73, 2.4)], "c2": ["cl2", Vector3(3.45, 1.53, 0.78), Vector3(3.48, 1.58, 0.6)], "c3": ["case", Vector3(5.6, 1.16, 2.24), Vector3(5.62, 1.16, 2.36)], "c4": ["lid", Vector3(8.6, 0.6, 2.12), Vector3(8.62, 0.44, 2.42)], "safe": ["sdr", Vector3(10.2, 0.62, 2.28), Vector3(10.2, 0.6, 2.45)]}[id]; var at: Vector3 = q[1]
	await step_up(at, 0.9); if my != run: return
	await hand("r" if q[0] == "" else "q", at, 0.0, 1.0, 0.3); if my != run: return
	if q[0] != "": # крышка, ящик, дверца идут за рукой
		Snd.fx("slide" if id == "bar" else "knock"); var loc: Vector3 = (w3.movers[q[0]].n as Node3D).transform.affine_inverse() * at; var m := mine; var lim := 0.45 if id == "safe" else 1.0
		var tw := create_tween(); tw.tween_method(func(x: float): mv[q[0]] = x; m.at = w3.mpt(q[0], loc) if x <= lim else m.at, 0.0, 1.0, 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT); await tw.finished; if my != run: return
	at = q[2]; mine.what = "r"; await slide(at, 0.0, 0.26); if my != run: return
	var k: String = loot.call(); if k != "empty": Snd.fx("paper"); await slide(mine.at + Vector3(-0.09, -0.03, 0.0), -0.12, 0.25); if my != run: return
	await hand("k" if k.begins_with("key") else "r" if k in ["empty", "hand", "suit", "doll"] else TAKE.get(k, "g"), at, 1.0, 0.0, 0.36); if my != run: return
	if k == "hand": Snd.fx("scare"); buzz(200); await say("", S.finds.hand, true)
	elif k in ["suit", "doll"]: G.mercy += 0.5; await _tell(k, S.finds[k])
	elif k.begins_with("key"): Snd.fx("coin"); await _tell(k, S.finds[k])
	elif k == "empty": ui.slip(D.t("ПУСТО"), S.finds.empty)
	else: await gain(k)
const TAKE := {"coal": "o", "tea": "e", "batt": "y", "lut": "u"} # что видно в руке, когда нашёл (art/people.js SMALL)
func rl() -> String: return Folk.pick(["coal", "lut", "tea", "batt", "empty", "empty", "lut"])
func _pick_up(it: Dictionary) -> void:
	var my := run; var at := Vector3(it.x, it.y + 0.03, it.z); await step_up(at, 0.7); if my != run: return
	await hand("r", at, 0.0, 1.0, 0.3); if my != run: return
	items = items.filter(func(x): return x.id != it.id); Snd.fx("paper"); await hand("n" if it.k is int else "k" if str(it.k).begins_with("key") else "v" if it.k == "glove" else TAKE.get(it.k, "g"), at, 1.0, 0.0, 0.4); if my != run: return
	if it.k is int: await read_page(it.k)
	elif it.k == "key6": find("key6"); Snd.fx("coin"); ui.slip(D.t("КЛЮЧ"), S.finds.key6); set_task()
	elif it.k == "glove": G.glove = 1; Snd.fx("paper"); ui.slip(D.t("НАХОДКА"), S.finds.glove)
	else: await gain(it.k)
func _tell(k: String, t: String) -> void: var my := run; find(k); await say("", t, true); if my == run: set_task()
func _go_cab(x: float) -> void:
	var my := run; await get_tree().process_frame; if my == run: (func(): goal = {"way": route("w7", X, Z, x, 1.95), "yaw": 0.0}).call_deferred()
func _night_spots() -> Array:
	var N: int = G.night; var r := room; var o := []
	for it in items: if it.room == r: o.append({"id": it.id, "x": it.x, "z": it.z, "y": it.y + 0.1, "t": D.t("Поднять страницу") if it.k is int else D.t("Поднять"), "pri": -0.35, "mark": it.k is int or it.k == "glove" or str(it.k).begins_with("key"), "my": it.y + 0.4, "go": _pick_up.bind(it)})
	if r == "w7":
		var ic := cab_of(X, Z)
		for a in act:
			if a.room != "w7" or a.has("fz") or a.get("hunt", false): continue
			var ac := cab_of(a.x, a.z); if ac != -1 and ac != ic and doors.get(ac, 0.0) < 0.6: continue
			if a.has("helper") or a.get("round", 0): continue
			if a.has("nora"): o.append({"id": "nora", "x": a.x, "z": a.z, "t": D.t("Поговорить: Нора"), "mark": G.nora != N, "my": 2.0, "go": a3.nora_talk.bind(a)})
			elif a.has("gleb"): o.append({"id": "gleb", "x": a.x, "z": a.z, "t": D.t("Поговорить: Густав"), "mark": G.glebN != N, "my": 2.0, "go": gleb_talk.bind(a)})
			else: var sit: bool = a.pose == "sit"; o.append({"id": "p%d" % a.p.id, "x": a.x, "z": a.z, "y": 1.1 if sit else 1.4, "t": D.t("Поговорить: ") + a.p.name, "s": D.t("есть просьба") if a.p.req != "" or a.p.get("ask", 0) else "", "mark": a.p.req != "" or a.p.get("ask", 0) == 1, "my": 1.65 if sit else 2.0, "r": 1.7, "go": talk.bind(a)})
		var ps3 := a3.spot(); if not ps3.is_empty(): o.append(ps3)
		if not a3.rnd.is_empty(): var ra: Dictionary = a3.rnd.a; o.append({"id": "round", "x": ra.x, "z": ra.z, "y": 1.4, "r": 1.9, "pri": -0.4, "t": D.t("Остановить доктора"), "s": D.t("осталось %d с") % ceili(a3.rnd.left), "mark": true, "my": 2.0, "go": a3.round_stop})
		var un := sc.spot(); if not un.is_empty() and (ic == -1 or ic == cab_of(un.x, un.z)) and not G.cab[cab_of(un.x, un.z)].lock: o.append(un)
		if Z > 1.25 or a3.wave.get("post", "") == "stove": pass # из закутка с чаем печку не достать: между ними стенка
		elif not G.coal and G.heat < 0.3 and not G.used.has("crate"): o.append({"id": "stove", "x": 2.2, "z": 1.66, "y": 0.9, "t": D.t("Сжечь ящик"), "s": D.t("спишут лютов: %d") % mini(5, G.money), "mark": true, "my": 1.75, "go": burn})
		else: o.append({"id": "stove", "x": 2.2, "z": 1.66, "y": 0.9, "t": D.t("Подбросить угля"), "s": D.t("печка полна") if G.heat > 2.4 else D.t("уголь: %d") % G.coal if G.coal else D.t("угля нет"), "off": not G.coal or G.heat > 2.4, "mark": G.heat < 0.7 or guide.visible and guide.mode == "free", "my": 1.75, "go": _coal})
		var tea := hold == "tea"; o.append({"id": "desk", "x": 3.6, "z": 3.1, "y": 1.0, "r": 1.5, "t": D.t("Выпить чай") if tea else D.t("Налить чай"), "s": D.t("согреть руки") if tea else D.t("осталось %d") % G.tea, "off": not tea and not G.tea, "go": _tea})
		if knock_d.is_empty() and not hunting and sc.lure.is_empty() and a3.wave.is_empty() and a3.rnd.is_empty() and T < 0.95: o.append({"id": "rest", "x": 2.3, "z": 0.2, "y": 0.55, "r": 1.5, "pri": 0.05, "t": D.t("Присесть у печки"), "s": D.t("время пойдёт быстрее"), "mark": task_k == "wait" and not alive().any(func(q): return can_help(q.p, q.c)), "my": 1.3, "go": _rest})
		for i in 4:
			var c: Dictionary = G.cab[i]; var x := 6.0 + i * 2; if ic == i: continue
			o.append({"id": "cab%d" % i, "x": x, "z": 1.5, "y": 1.2, "r": 1.2, "t": D.t("Купе %d") % (i + 1), "s": D.t("заперто до утра") if c.lock else ", ".join(c.p.filter(func(p): return not p.out).map(func(p): return p.name.split(" ")[0])) if c.p.any(func(p): return not p.out) else D.t("пусто"), "off": c.lock, "my": 2.08, "mark": c.p.any(func(p): return can_help(p, c) and not p.out), "go": _go_cab.bind(x)})
			if G.locks and not c.lock and c.p.size() and Z <= 1.25: var ou: bool = c.p.any(func(p): return p.out); o.append({"id": "lock%d" % i, "x": x + 0.62, "z": 1.45, "y": 1.0, "r": 1.0, "pri": 0.12, "t": D.t("Запереть купе %d") % (i + 1), "s": D.t("кто-то вышел") if ou else D.t("замков %d") % G.locks, "off": ou, "go": _lock.bind(c, x)})
		if G.dark == 2 and Z < 1.5: o.append({"id": "fuse", "x": 4.85, "z": 1.45, "y": 1.4, "r": 1.4, "pri": -0.3, "t": S.dark3btn, "mark": true, "my": 1.78, "go": _fuse})
		if ic == -1: o.append({"id": "mirror", "x": 13.7, "z": 1.45, "y": 1.6, "r": 1.3, "t": D.t("Зеркало"), "mark": G.mir != N, "my": 2.12, "go": _mirror}); o.append({"id": "win", "x": 11.2, "z": 0.05, "y": 1.5, "r": 1.2, "pri": 0.15, "t": D.t("Посмотреть в окно"), "go": _window})
		o.append({"id": "out", "x": 0.1, "z": 0.75, "y": 1.4, "t": D.t("Восьмой вагон"), "s": D.t("дверь открыта"), "mark": task_k in ["w8", "keyL"], "my": 2.1, "go": go_room("w8", 12.3, 1.5, -1.57)} if got("key8") else {"id": "out", "x": 0.1, "z": 0.75, "y": 1.4, "t": D.t("Дверь в вагон 8"), "s": D.t("заперта"), "off": true})
		if a3.wave.get("post", "") != "door": o.append({"id": "far", "x": 15.9, "z": 0.75, "y": 1.4, "t": D.t("Ответить на стук"), "mark": true, "my": 2.1, "go": open_door} if not knock_d.is_empty() else {"id": "far", "x": 15.9, "z": 0.75, "y": 1.4, "t": D.t("В ресторан"), "s": D.t("вагон 6"), "mark": task_k in ["w6", "key5", "w5", "key8", "loco"], "my": 2.1, "go": go_room("w6", 0.7, 1.05, 1.57)} if got("key6") else {"id": "far", "x": 15.9, "z": 0.75, "y": 1.4, "t": D.t("Дверь в ресторан"), "s": D.t("заперта, нужен ключ"), "off": true})
	if r == "w6":
		var k5 := N > 0 and not got("key5"); o.append({"id": "back", "x": 0.1, "z": 1.05, "y": 1.4, "t": D.t("В вагон 7"), "go": go_room("w7", 15.2, 0.75, -1.57)}); o.append(search("bar", 2.8, 2.05, 1.1, D.t("Обыскать стойку"), func(): return "key5" if k5 else rl(), k5)); o.append({"id": "piano", "x": 5.4, "z": 2.45, "y": 0.9, "t": D.t("Сыграть"), "go": _piano})
		o.append({"id": "crew", "x": 7.3, "z": 2.3, "y": 0.9, "t": D.t("Снимок на столе"), "mark": not got("crew") or N > 2 and not got("crew2"), "my": 1.2, "go": func(): var c2 := "crew2" if N > 2 else "crew"; find("crew"); find(c2); set_task(); await look_still(c2, "lamp", S.finds[c2])}); o.append(search("table", 9.75, 2.4, 0.8, D.t("Осмотреть стол"), rl))
		o.append({"id": "fwd", "x": 10.9, "z": 1.05, "y": 1.4, "t": D.t("В багажный"), "s": D.t("темно, нужен фонарь"), "mark": task_k in ["w5", "key8", "loco"], "my": 2.1, "go": go_room("w5", 0.7, 1.5, 1.57)} if got("key5") else {"id": "fwd", "x": 10.9, "z": 1.05, "y": 1.4, "t": D.t("Дверь в багажный"), "s": D.t("заперта, нужен ключ"), "off": true})
	if r == "w5":
		var k8 := N > 1 and not got("key8"); o.append({"id": "back", "x": 0.1, "z": 1.5, "y": 1.4, "t": D.t("В ресторан"), "go": go_room("w6", 10.3, 1.05, -1.57)}); o.append(search("c1", 2.2, 2.1, 0.8, D.t("Вскрыть ящики"), func(): return rl() if got("doll") else "doll")); o.append(search("c2", 3.4, 0.85, 0.6, D.t("Вскрыть ящик"), func(): return "hand" if randf() < 0.35 else Folk.pick(["coal", "locks", "coal"]))); o.append(search("c3", 5.6, 2.2, 1.1, D.t("Красный чемодан"), func(): return "empty" if got("suit") else "suit", not got("suit"))); o.append(search("c4", 8.6, 2.05, 0.7, D.t("Открыть сундук"), rl)); o.append(search("safe", 10.2, 2.3, 0.7, D.t("Сейф"), func(): return "key8" if k8 else Folk.pick(["lut", "batt", "empty"]), k8))
		o.append({"id": "fwd", "x": 11.9, "z": 1.5, "y": 1.4, "t": D.t("К паровозу"), "mark": not got("lever"), "my": 2.1, "go": go_room("loco", 0.7, 1.5, 1.57)} if got("keyL") else {"id": "fwd", "x": 11.9, "z": 1.5, "y": 1.4, "t": D.t("Дверь к паровозу"), "s": D.t("заперта, нужен ключ"), "off": true})
	if r == "w8":
		o.append({"id": "back", "x": 12.9, "z": 1.5, "y": 1.4, "t": D.t("В вагон 7"), "go": go_room("w7", 0.8, 0.75, 1.57)}); o.append({"id": "seat", "x": 0.4, "z": 1.5, "y": 0.7, "t": D.t("Пустое место"), "mark": not got("seat") or N > 2 and not got("keyL"), "my": 1.45, "go": _empty_seat})
		for a in act: if a.has("fz"): var k := "fz%d" % a.fz; o.append({"id": k, "x": a.x, "z": a.z, "y": 1.1, "t": D.t("Стряхнуть снег с лица"), "off": G.box.has(k), "s": D.t("уже осмотрено") if G.box.has(k) else "", "go": _frozen.bind(a, k)})
	if r == "loco":
		o.append({"id": "back", "x": 0.1, "z": 1.5, "y": 1.4, "t": D.t("В багажный"), "go": go_room("w5", 11.2, 1.5, -1.57)}); o.append({"id": "fire", "x": 5.5, "z": 1.5, "y": 0.9, "t": D.t("Заглянуть в топку"), "go": _fire}); o.append({"id": "chief", "x": 2.9, "z": 2.85, "y": 1.5, "t": D.t("Начальник поезда"), "mark": not got("chief"), "my": 2.2, "go": _chief}); o.append({"id": "lever", "x": 4.6, "z": 2.5, "y": 1.0, "t": D.t("Повернуть рычаг"), "s": D.t("«Стилле»"), "off": got("lever") or N > 3, "mark": not got("lever") and N < 4, "my": 1.5, "go": _lever})
	return o
## всё сделано — присел у печки, и время летит до первого же события
static func rest_cam() -> Callable: return still(2.42, 1.14, 0.3, atan2(-0.2, 1.3), -0.14, 1.12)
func _rest() -> void:
	var my := run; var n0 := ev.size(); var h0: float = G.heat; var go := {"on": true}; var rst := {"heat": h0, "power": power()}; resting = true; set_shot({"room": "w7", "wide": false, "cam": rest_cam(), "ease": 1, "st": rst}); ui.clr(); ui.add(ui.btn(D.t("Встать"), "go", func(): go.on = false, "", false, "back")); Snd.fx("coal")
	while my == run and go.on and T < 0.985 and ev.size() == n0 and knock_d.is_empty() and not hunting and kills.is_empty() and (G.heat > 0.25 or h0 <= 0.25): rst.heat = G.heat; rst.power = power(); await get_tree().process_frame
	resting = false; if my == run: ui.clr(); walk_view(); was_shot = false # встал, а не перескочил
	if my == run and G.heat <= 0.25 and h0 > 0.25: ui.slip(D.t("ПЕЧКА"), D.t("Еле тлеет. Подбрось угля."))
var resting := false
func _tea() -> void:
	var my := run; var at := Vector3(3.5, 0.845, 3.085); await face(3.62, 2.36, at); if my != run: return
	if hold == "tea": await _drink(at); return
	G.tea -= 1
	if cup_on: await hand("", at, 0.0, 1.0, 0.3); if my != run: return # тот же стакан: взял со стола
	if cup_on: cup_on = false; mine.what = "c"
	else: await hand("c", at, 0.0, 1.0, 0.34)
	if my != run: return
	swing("tapk", 1.0, 0.15); await swing("tap", 1.0, 0.15); Snd.fx("tea"); w3.burst(at + Vector3(0, 0.1, 0), "snowt", false, Vector3.UP, 5, 0.006); await wait_s(0.75); if my != run: return
	swing("tapk", 0.0, 0.12); await swing("tap", 0.0, 0.12); await hand("c", at, 1.0, 0.0, 0.3); if my != run: return
	hold = "tea"; ui.slip(D.t("ЧАЙ"), D.t("Кружка в руке. Отнеси кому-нибудь или выпей сам."))
## выпить самому: подуть, три глотка (чая в стакане всё меньше), выдохнуть, поставить стакан на место
func _drink(at: Vector3) -> void:
	var my := run; var L := []; for i in 9: L.append("tea_a%d" % i); L.append("tea_c%d" % i)
	for j in 4: for i in 5: L.append("tea_t%d%d" % [j, i])
	var keep := []; for i in L.size(): keep.append(w3.hand(L[i])); if i % 6 == 5: await get_tree().process_frame # картинки — заранее, чтобы рука не дёргалась
	if my != run: return
	var p0 := pitch; var pr := {"st": 1.0, "bl": 0.0}; var put := func(n: String, q: float, dy := 0.0) -> void: w3.sip = {"n": n, "q": q, "dy": dy, "st": pr.st, "bl": pr.bl}
	var go := func(f: Callable, a: float, b: float, s: float) -> void: var tw := create_tween(); tw.tween_method(func(k: float): if my == run: f.call(k), a, b, s).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT); await tw.finished
	var up := func(k: float) -> void: put.call("tea_a%d" % roundi(k * 8.0), k); pitch = lerpf(p0, -0.06, k)
	await go.call(up, 0.0, 0.62, 0.7); if my != run: return
	await wait_s(0.5); if my != run: return
	pr.bl = 1.0; up.call(0.62); Snd.fx("breath", 0.05, -5.0); await wait_s(0.95); if my != run: return # дует на чай, пар сносит
	pr.bl = 0.0; pr.st = 0.8
	await go.call(up, 0.62, 1.0, 0.45); if my != run: return
	for j in 3:
		pr.st = 0.2 if j < 2 else 0.0; var tilt := func(k: float) -> void: put.call("tea_t%d%d" % [j, roundi(k * 4.0)], 1.0, 0.0); pitch = -0.06 + k * (0.1 + j * 0.05)
		Snd.fx("sip", 0.12, 0.0, 1.0 - j * 0.04); await go.call(tilt, 0.0, 1.0, 0.5); if my != run: return
		await wait_s(0.3 + j * 0.12); if my != run: return
		Snd.fx("gulp", 0.05); if j == 2: Snd.fx("gulp", 0.5, -2.0, 0.93); await wait_s(0.45); if my != run: return
		var back := func(k: float) -> void: put.call("tea_t%d%d" % [j + 1, roundi(k * 4.0)], 1.0, 0.0); pitch = -0.06 + k * (0.1 + j * 0.05)
		await go.call(back, 1.0, 0.0, 0.42); if my != run: return
		if j == 2: break
		var low := func(k: float) -> void: put.call("tea_t%d0" % (j + 1), 1.0, k * 0.42)
		await go.call(low, 0.0, 1.0, 0.4); if my != run: return
		pr.st = 0.65 - j * 0.3; low.call(1.0); await wait_s(0.7); if my != run: return
		await go.call(low, 1.0, 0.0, 0.4); if my != run: return
	Snd.fx("breath", 0.1, -3.0); await go.call(func(k: float) -> void: put.call("tea_c%d" % roundi(k * 8.0), k); pitch = lerpf(p0, -0.06, k), 1.0, 0.0, 0.8); if my != run: return
	hold = ""; w3.sip = {}; await face(X, Z, at, 0.22); if my != run: return
	Snd.fx("cup", 0.26); await hand("c", at, 0.0, 1.0, 0.3); if my != run: return
	cup_on = true; mine.what = ""; await hand("", at, 1.0, 0.0, 0.3); if my != run: return # стакан остался на столе
	missed = false; ui.slip(D.t("ЧАЙ"), D.t("Руки согрелись. Первый промах фонарём не потратит заряд."))
func _lock(c: Dictionary, x: float) -> void:
	var my := run; var at := Vector3(x - 0.4, 0.98, 1.47); G.locks -= 1; await face(x, 0.62, at); if my != run: return
	await hand("l", at, 0.0, 1.0, 0.34); if my != run: return
	if c.p.any(func(p): return p.out): G.locks += 1; await hand("l", at, 1.0, 0.0, 0.3); return # успел встать и выйти
	c.lock = true; Snd.fx("lock"); await hand("r", at, 1.0, 0.0, 0.3); if my == run: ui.slip(D.t("ЗАПЕРТО"), D.t("Из этого купе до утра никто не выйдет."))
## ладонь ведёт по стеклу, и иней под ней сходит
func rub(to: Vector3, r: float, s: float) -> void:
	var a0: Vector3 = mine.at; var tw := create_tween(); tw.tween_method(func(k: float): w3.unfrost(a0.lerp(to, k)), 0.0, 1.0, s).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT); await slide(to, r, s)
## стереть рукой иней или пар
func wipe(at: Vector3, d: Vector3) -> void:
	var my := run; await hand("f", at - d, 0.0, 1.0, 0.28); if my != run: return
	Snd.fx("breath"); await rub(at + d, 0.12, 0.26); if my != run: return
	await rub(at - d * 0.7 + Vector3(0, -0.1, 0), -0.08, 0.26); if my != run: return
	await hand("f", at - d * 0.7 + Vector3(0, -0.1, 0), 1.0, 0.0, 0.26)
func _window() -> void:
	var my := run; var at := Vector3(11.2, 1.5, 0.02); await face(11.2, 0.85, at); if my != run: return
	await wipe(at, Vector3(0.14, 0.03, 0)); if my != run: return
	Snd.fx("wind"); await say("", S.windows[G.night], true)
func _mirror() -> void:
	var my := run; var at := Vector3(13.71, 1.58, 1.48); await face(13.71, 0.62, at); if my != run: return
	await wipe(at, Vector3(-0.12, 0.03, 0)); if my != run: return
	G.mir = G.night; var t0 := tick_t; Snd.fx("breath"); zoom = func(): ui.show_close(load("res://still/mirror%d.png" % (1 if tick_t - t0 > 0.5 and tick_t - t0 < 1.6 else 0)), 0, 1, 1, "night")
	await say("", S.mirrors[mini(G.night, S.mirrors.size() - 1)], true); zoom = Callable()
func _piano() -> void:
	var L := [69, 72, 70, 69, 65]; var my := run; var kx := func(i: int) -> Vector3: return Vector3(5.4 - (L[i] - 69) * 0.045, 0.78, 2.46)
	await face(5.4, 1.5, Vector3(5.4, 0.8, 2.46)); if my != run: return
	await hand("r", kx.call(0), 0.0, 1.0, 0.3)
	for i in 5:
		if my != run: return
		await slide(kx.call(i), 0.0, 0.16); if my != run: return
		Snd.note(L[i], 0.0); await slide(kx.call(i) + Vector3(0, -0.045, 0), 0.05, 0.08); if my != run: return
		await slide(kx.call(i), 0.0, 0.18)
	if my != run: return
	await hand("r", kx.call(4), 1.0, 0.0, 0.3); await wait_s(0.3); if my == run and not G.box.has("piano"): G.box.piano = 1; await say("", Folk.deal("piano", S.finds.piano), true)
func _empty_seat() -> void:
	var my := run; await _tell("seat", S.finds.seat); if my == run and G.night > 2 and not got("keyL"): Snd.fx("coin"); await _tell("keyL", S.finds.keyL)
func _frozen(a: Dictionary, k: String) -> void:
	var my := run; G.box[k] = 1; look_at_p(a); await wait_s(0.35); if my != run: return
	var at := Vector3(a.x, 1.12 if a.pose == "sit" else 1.52, a.z); at += (Vector3(C.x, at.y, C.z) - at).normalized() * 0.16; Snd.fx("wind"); await hand("f", at + Vector3(0, 0.08, 0), 0.0, 1.0, 0.3); if my != run: return
	w3.burst(at, "snowt", false, Vector3(0, 0.3, 0), 30, 0.016); await slide(at + Vector3(0, -0.12, 0), 0.2, 0.3); if my != run: return
	await hand("f", at + Vector3(0, -0.12, 0), 1.0, 0.0, 0.28); if my != run: return
	a.shut = false; Snd.fx("flick"); await say("", S.finds.frozen[int(a.fz) % S.finds.frozen.size()], true)
func _fire() -> void:
	if not G.box.has("fire"): G.box.fire = 1; G.coal += 1
	var my := run; await face(4.75, 1.5, Vector3(5.6, 0.95, 1.5), 0.45); if my != run: return
	Snd.fx("coal"); w3.burst(Vector3(5.45, 0.9, 1.5), "bright", true, Vector3(-1, 0.6, 0)); await say("", S.finds.fire, true)
func _lever() -> void:
	var my := run; var kn := func() -> Vector3: return w3.mpt("lev", Vector3(0.255, 0.86, 0.05))
	await face(4.6, 1.62, Vector3(4.55, 1.05, 2.5)); if my != run: return
	await hand("q", kn.call(), 0.0, 1.0, 0.34); if my != run: return
	Snd.fx("slide"); var m := mine; var tw := create_tween(); tw.tween_method(func(k: float): mv.lev = k; m.at = kn.call(), 0.0, 1.0, 0.8).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); await tw.finished; if my != run: return
	G.mercy += 1; Snd.fx("stamp"); Snd.fx("steam"); buzz(200); w3.burst(Vector3(5.2, 1.4, 2.2), "snowt", false, Vector3(-1, 0.6, -0.4), 40, 0.02); await hand("q", kn.call(), 1.0, 0.0, 0.35); if my == run: await _tell("lever", S.finds.lever)
func _chief() -> void: Snd.fx("radio"); await _tell("chief", S.finds.chief); await say(D.t("Радио"), D.t("Говорит… Робин. Говорит Робин. Конец связи."), true)
func gleb_talk(a: Dictionary) -> void:
	var my := run; var g: Dictionary = a.p; var c: Dictionary = S.cast.gleb; var N: int = G.night; look_at_p(a); ui.clr(); var L: Array = c.talk[str(N)]
	if G.glebN != N:
		G.glebN = N; for t in L:
			await say(g, t, true)
			if my != run: return
	while true:
		var v: String = await topics([["self", S.ask.self, "", ""], ["vera", S.ask.vera, "", ""], ["year", S.ask.year, "", ""], ["hint", D.t("Что делать?"), "", ""]], {}); if my != run or v == "": return
		ui.clr(); await say(g, hint(c.talk) if v == "hint" else c.vera3 if v == "vera" and N > 3 else c.get(v + "2", c[v]) if N > 1 else c[v], true)
		if my != run: return
## Густав отвечает по делу: что ищем сейчас, про то и говорит
func hint(t: Dictionary) -> String:
	if G.night > 3: return t["h%d" % G.night]
	for q: Array in [["key6", "0", 0, 0], ["key5", "1", 1, 1], ["suit", "h", 0, 1], ["key8", "2", 1, 2], ["seat", "h", 1, 2], ["keyL", "h", 2, 3], ["lever", "3", 0, 3]]:
		if G.night >= q[3] and not got(q[0]): return t[q[1]][q[2]]
	return t["0"][1]
func topics(L: Array, done: Dictionary) -> String:
	var w := Wait.new(); ui.clr(); var b := []; for q in L: b.append(ui.btn(q[1], q[3] + (" dim" if done.has(q[0]) else ""), func(): w.done(q[0]), q[2], q[5] if q.size() > 5 else false, q[4] if q.size() > 4 else "talk"))
	ui.add(ui.grid(b)); ui.add(ui.btn(D.t("Уйти"), "", func(): w.done(""), "", false, "back")); var v: String = await w.val(); if talk_p.is_empty() or v == "": ui.clr()
	return v
func talk(a: Dictionary) -> void:
	var my := run; var p: Dictionary = a.p; var c: Dictionary = G.cab[a.cab]; if not p.has("done"): p.done = {}
	if p.get("ask", 0) == 1: look_at_p(a); await a3.ebba(a); if my != run: return
	var done: Dictionary = p.done; talk_p = p; look_at_p(a); ui.clr(); hush(); var nb := {}; for x in c.p: if x.id != p.id: nb = x
	if p.req == "look" and nb.is_empty(): p.req = "" # бояться больше некого
	var r0 := Folk.r0(p); var Q: Dictionary = S.req; var again: bool = p.req != "" and p.get("askd", "") == p.req; p.askd = p.req; var nl: Array = S.nightR if r0 else S.nightH; var nk := "nightR" if r0 else "nightH"
	if p.out: nk += "o"; nl = nl.slice(0, 4) if r0 else nl.slice(0, 3) + nl.slice(5) # в коридоре не говорят «я лежу»
	await say(p, D.t({"tea": "А чаю мне не принесёте?", "lost": "Моя варежка не нашлась?", "sit": "Посидите со мной?", "look": "Вы посмотрели, кто едет со мной? Прошу вас.", "lamp": "Лампы. Погасите, пожалуйста.", "door": "Откройте тамбур. Пожалуйста."}[p.req]) if again else Folk.fem(req_t(p)[0], p.g) if p.req != "" else Folk.dealp(p, nk, nl), p.req == "")
	if my != run: return
	while true:
		var L := []; if p.req != "" and p.req != "tea" and (p.req != "lost" or G.glove): L.append(["req", {"lost": D.t("Отдать варежку"), "sit": D.t("Посидеть рядом"), "look": D.t("Проверить, кто рядом"), "lamp": D.t("Погасить лампы"), "door": D.t("Открыть тамбур")}[p.req], D.t("место пустое") if p.req == "look" and nb.get("out", false) else D.t("просьба"), "go", "talk", p.req == "look" and nb.get("out", false)])
		if hold == "tea": L.append(["tea", D.t("Отдать чай"), D.t("просьба") if p.req == "tea" else "", "go", "tea"])
		L.append(["self", S.ask.self, "", ""]); L.append(["vera", S.ask.vera, "", ""]); if not nb.is_empty(): L.append(["nb", S.ask.nb, nb.name.split(" ")[0], ""])
		L.append(["road", S.ask.road, "", ""]); if G.night > 1 or G.met.has("prof"): L.append(["year", S.ask.year, "", ""])
		if G.batt: L.append(["light", D.t("Посветить в глаза"), D.t("заряд %d") % G.batt, "", "eye"])
		L.append(["out", D.t("Высадить"), D.t("на ходу"), "no", "kick"]); var v := await topics(L, done)
		if my != run: return
		if v == "": break
		if v in ["self", "vera", "road", "year", "nb"]: done[v] = 1
		ui.clr()
		if v == "out":
			if await expel(p): talk_p = {}; return
			if my != run: return
		elif v == "light":
			G.batt -= 1; var bad: bool = p.signs.has("eyes") or r0; Snd.fx("click"); hush(); a.act = "shield"; aim_l = true; await wait_s(0.6); aim_l = false; if my != run: return
			a.act = ""; zoom_view(p, "eyes", bad, 1.6); await wait_s(2.3)
			if my != run: return
			zoom = Callable(); ui.slip(D.t("ЗРАЧОК"), D.t("Не дрогнул.") if bad else D.t("Сжался. Живой глаз."))
		elif v == "tea":
			hold = ""; if not p.rider: G.mercy += 0.25
			hush(); await pass_tea(a)
			if my != run: return
			await say(p, p.get("tea", "") if p.get("tea", "") is String and p.get("tea", "") != "" else Folk.fem(Folk.dealp(p, "teaR" if p.rider else "teaH", S.teaR if p.rider else S.teaH), p.g), true)
			if my != run: return
			if p.req == "tea": await reward(p)
			if my != run: return
		elif v == "req":
			var k: String = p.req
			if k == "lamp": dim = true; G.dark = maxi(1, int(G.dark)); p.req = ""; Snd.fx("flick"); await say(p, Q.lamp[1], true)
			elif k == "door":
				if G.heat > 0 and G.heat <= 1.4: G.cold += 1
				G.heat = maxf(0, G.heat - 1.4); p.req = ""; Snd.fx("door"); Snd.fx("wind"); await say(p, Q.door[1], true)
			else:
				if k == "sit": hush(); await wait_s(1.8)
				if k == "lost": G.glove = 0; hush(); a.doc = "hc"; a.act = "ask"; await wait_s(0.25); await reach_out(a, "v", 0.0, 1.0, 0.45); Snd.fx("paper"); a.act = "stow"; await reach_out(a, "", 1.0, 0.0, 0.3); mine = {}; await wait_s(0.3); a.act = ""
				if k == "look" and not nb.is_empty(): var bad: bool = Folk.r0(nb) or nb.signs.has("eyes"); hush(); zoom_view(nb, "eyes", bad, 1.6); await wait_s(2.4); zoom = Callable(); ui.slip(nb.name.split(" ")[0].to_upper(), D.t("Зрачок не дрогнул.") if bad else D.t("Зрачок сжался. Живой глаз."))
				if my != run: return
				await reward(p)
			if my != run: return
		else:
			if not p.has("ans"): p.ans = {}
			var tk: Array = p.get("talk", []); var t := ""
			if not p.ans.has(v):
				match v:
					"self": t = Folk.deal("twinS", S.twinS) if p.get("twin", false) else tk[0] if tk.size() else Folk.deal("talkR" if r0 else "talk5" if G.night > 4 else "talk", S.talkR if r0 else S.talk.slice(0, 10) + S.talk.slice(13) if G.night > 4 else S.talk)
					"vera": t = tk[1] if tk.size() > 1 else Folk.dealp(p, "veraRN" if r0 else "veraN", S.veraRN if r0 else S.veraN) if G.night > 3 else Folk.dealp(p, "veraR" if r0 else "veraH", S.veraR if r0 else S.veraH)
					"road": var rk := "roadR" if r0 and randf() < 0.7 else "roadH"; t = Folk.dealp(p, rk + "5", S.roadH.slice(0, -1 if G.night == 5 else 6)) if rk == "roadH" and G.night > 4 else Folk.dealp(p, rk, S[rk]) # Зюдпорт уже позади
					"year": t = p.year if p.get("year", "") != "" else S.yearR[0] if p.kind else Folk.dealp(p, "yearR" if r0 else "yearH", S.yearR if r0 else S.yearH)
					"nb": t = nb_say(p, nb)
				p.ans[v] = t
			await say(p, Folk.fem(p.ans[v], p.g), true)
			if my != run: return
			if p.get("key", "") == "prof": G.met.prof = 1
			if r0 and randf() < 0.4: p.slip = true; Snd.fx("flick"); await wait_s(0.22); p.slip = false
	talk_p = {}; hush(); if not a.get("act", "") in ["sip", "keep"]: a.act = ""
func text_nb(p: Dictionary) -> String: # пол соседа по купе, если реплика о нём
	for x in alive(): if str(x.p.id) == str(p.get("id", -1)): for y in x.c.p: if str(y.id) != str(p.id): return y.g
	return "m"
func nb_say(p: Dictionary, nb: Dictionary) -> String:
	if p.get("nb", "") != "" and (p.rider or not Folk.r0(nb)): return p.nb # живой гость о мертвеце говорит, что видит
	if Folk.r0(p): return Folk.dealp(p, "nbR", S.nbR)
	if nb.get("key", "") == "zoya": return D.t("Вяжет и вяжет. Сухарь свой мне отдала, а сама ничего не ест. Мне с ней спокойно.")
	if nb.get("kind", false): return Folk.dealp(p, "aboutR", S.aboutR)
	if not Folk.r0(nb): return Folk.dealp(p, "aboutH", S.aboutH)
	if nb.get("key", "") == "widow": return D.t("Она всё время шепчет что-то в пол. И слушает, будто ей отвечают.")
	return Folk.dealp(p, "aboutR", S.aboutR)
func req_t(p: Dictionary) -> Array: # просьба и благодарность из одной пары
	if p.get("rq", [""])[0] != p.req: p.rq = [p.req, Folk.dealp(p, "req " + p.req, [S.req[p.req]] + S.req2.get(p.req, []))]
	return p.rq[1]
func reward(p: Dictionary) -> void:
	var my := run; var t: String = req_t(p)[1]; p.req = ""; p.helped = 1; G.mercy += 0.5; G.money += 5; Snd.fx("coin"); await say(p, t, true)
	if my != run: return
	ui.slip(D.t("СПАСИБО"), D.t("+5 лютов.")); top(clock_s)
func expel(p: Dictionary) -> bool:
	var my := run; var y: int = await ui.card(D.t("ВЫСАДИТЬ НА ХОДУ?"), D.t("%s. За дверью минус сорок и темнота. Назад не вернуть.") % p.name, [{"t": D.t("Высадить"), "c": "no", "v": 1}, {"t": D.t("Нет"), "c": "go", "v": 0}], "dark")
	if my != run or not y: return false
	await say(p, Folk.dealp(p, "outR", S.outR) if Folk.r0(p) else p.out_say if p.get("out_say", "") != "" else Folk.dealp(p, "outH", S.outH), true)
	if my != run: return false
	Snd.fx("door"); Snd.fx("wind"); await ui.fade(true)
	if my != run: return false
	drop(p); G.stat["let"] = 1; focus = {}; cut = true; Snd.fx("door", 0.5); await wait_s(0.5); await ui.fade(false)
	if my != run: return false
	if Folk.r0(p): G.kept += 1; ui.slip(D.t("ЗА ДВЕРЬЮ"), Folk.deal("offR", [D.t("Никто не упал. Кто-то пошёл рядом с поездом."), D.t("Ни крика, ни удара. На стекле снаружи остался след ладони."), D.t("Стоит между рельсов и машет. Всё дальше и дальше.")]))
	else: G.thrown += 1; G.saved = maxi(0, G.saved - (1 if G.night == 6 else 0)); ui.slip(D.t("ЗА ДВЕРЬЮ"), p.offk if p.get("offk", "") != "" else D.t("Тихо. На снегу осталась варежка.") if p.kind else D.t("Крик. Потом только ветер."))
	return true
func morning() -> void:
	var my := run; await ui.fade(true); var fr := {}; if G.heat <= 0 and humans().size(): var h: Dictionary = Folk.pick(humans()); fr = h.p; drop(fr); G.died += 1
	var hs := humans(); var rs := alive().filter(func(x): return x.p.rider); var pay := hs.size() * 9; G.saved += hs.size(); G.money += pay; var cut_s := false; if G.stat.clean and G.strikes: G.strikes -= 1; cut_s = true
	for x in rs: if x.p.kind: G.mercy += 1
	for x in hs: if x.p.has("key"): G.home[x.p.key] = 1
	if G.timTruth == 1: G.home.erase("ebba") # узнала правду и дальше не поехала
	Snd.music("menu"); hunting = false; Snd.duck(1); set_shot({"room": "w7", "wide": true, "st": {"view": 1, "amb": 0.2}, "cam": func(t): return {"x": 3 + minf(5, t * 0.15), "y": 1.6, "z": 0.75, "yaw": 1.5, "pitch": 0.0, "fov": 1.1}}); top(D.t("Утро")); await ui.fade(false)
	if my != run: return
	if G.night < 6 and not hs.is_empty(): ahead(coming(G.night + 1))
	var li := []; var nt := []; for x in hs: li.append({"p": x.p, "st": "ok", "t": D.t("ЖИВА") if x.p.g == "f" else D.t("ЖИВ")})
	for p in G.stat.killed: li.append({"p": p, "st": "dead", "t": D.t("ПУСТОЕ\nМЕСТО")})
	if not fr.is_empty(): li.append({"p": fr, "st": "cold", "t": D.t("ЗАМЁРЗЛА") if fr.g == "f" else D.t("ЗАМЁРЗ")}); nt.append(D.t("Печка остыла."))
	if G.timTruth == 1 and hs.any(func(x): return x.p.get("key", "") == "ebba"): nt.append(D.t("Эбба Альм сошла в порту и дальше не едет. Билет Тима остался у тебя."))
	for x in rs:
		if x.p.get("gone", "") != "" or x.p.kind: li.append({"p": x.p, "st": "gone", "t": D.t("СОШЛА") if x.p.g == "f" else D.t("СОШЁЛ")}); nt.append("%s %s." % [x.p.name, x.p.gone] if x.p.get("gone", "") != "" else D.t("%s сошла до рассвета. На полке одна варежка с буквой «Р».") % x.p.name)
		else: li.append({"p": x.p, "st": "frost", "t": D.t("НЕ\nЧЕЛОВЕК")})
	if hs.any(func(x): return x.p.has("helped")): nt.append(Folk.deal("kindN", S.kindN))
	if G.night == 5: nt.append(S.quay.morn)
	elif G.night == 0 and hs.size(): nt.append(S.sled)
	D.lg("УТРО", ", ".join(li.map(func(q): return q.p.name + ": " + q.t.replace("\n", " "))) + " | " + " ".join(nt), 6.0); await ui.card(D.t("УТРО"), "", [{"t": D.t("Дальше"), "c": "go"}], "", Book.morning(ui, li, hs.size(), pay, cut_s, nt))
	if my != run: return
	if hs.is_empty() and G.night < 4: ending("empty"); return # дальше с тобой Нора: вагон уже не пустой
	G.night += 1; G.dark = 0; save(); await ui.fade(true); if my == run: station()

# ================= ФИНАЛ =================
func score() -> float: return G.saved + 2 * G.mercy + 0.3 * G.kept - 1.5 * G.left - G.died - 2 * G.thrown
func finale() -> void:
	var my := run; for x in alive(): if not x.p.rider: G.saved += 1
	for x in alive(): if Folk.r0(x.p): G.died += 1
	for p in G.stat.left: if not p.rider and not p.get("final", false): G.left += 1
	if G.vera == "vera1": await scare("vera1"); if my == run: ending("fake")
	if G.vera != "vera7": if my == run and G.vera == "": ending("loop")
func ending(k: String) -> void:
	reading = false; w3.sip = {}; Snd.hold = false; aim_l = false; lit = false; dim = false; sc.drop(); ui.slip_off(); run += 1; var my := run; on = false; busy = false; talk_p = {}; hunting = false; ui.modal.visible = false; clock_on = false; time_up = Callable(); cancel = Callable(); hush(); ui.info.visible = false; await ui.fade(true); if my != run: return # вышел в меню, пока темнело: сохранение цело
	ui.chips_clr(); ui.clr(); ui.bar.visible = false; ui.stamp_l.visible = false; zoom = Callable(); Snd.duck(1)
	if not k in ["knock", "empty", "fake"]: Snd.music("sea" if k in ["sea", "keeper"] else "st4") # у этих трёх своя музыка с первой секунды
	var seen: Dictionary = D.load_k("ends") if D.load_k("ends") is Dictionary else {}; seen[k] = 1; D.save_k("ends", seen); D.save_k("save", null); end_k = k
	Fig.NEED = 120; ahead(Finale.CAST.get(k, []) if k != "sea" else ["vera7", "me0", "gleb"] + home_list().slice(0, 8).map(func(n): return S.cast[n].get("look", n)) + alive().map(func(x): return x.p.look))
	fin = Finale.new(); await fin.play(self, k); fin = null
	if my != run: return
	if k == "sea": set_shot({"room": "sea", "wide": true, "actors": [], "cam": still(5.8, 1.7, 2.4, 0.0, 0.02, 1.0)})
	elif k == "keeper": set_shot({"room": "perron0", "wide": true, "actors": [], "cam": still(6.0, 1.65, 3.0, 1.45, -0.02, 1.0)})
	else: dark_car()
	ui.fade(false)
	var chk: Variant = D.load_k("chk"); var retry: bool = chk is Dictionary; var last := k in ["sea", "keeper", "loop", "fake"]; var st: Variant = D.load_k("stille"); var two: bool = k in ["sea", "keeper"] and st is Dictionary; var e: Array = S.caught if by_hunt and k == "knock" else S.ends[k]; if k == "knock" and not by_hunt and G.night == 6: e = [e[0], e[1], S.siege]
	by_hunt = false; await Record.show(self, k, e[0])
	if my != run: return
	var L := []; if two: L.append({"t": S.backs, "c": "", "v": 2})
	if retry: L.append({"t": S.again if two else S.back if last else D.t("Повторить эту ночь"), "c": "" if last else "go", "v": 1})
	L.append({"t": D.t("В главное меню"), "c": "" if retry and not last else "go", "v": 0}); var v: int = await ui.card(e[0], D.t("%s\n\n[b]%s[/b]\n\nДовезено людей: %d. Осталось на перронах: %d. Концовок открыто: %d из 7.") % [e[1], e[2], G.saved, G.left, seen.size()], L, "dark low")
	if my != run: return
	if v:
		G = revive(st if int(v) == 2 else chk); run += 1; my = run; save(); await ui.fade(true); if my == run: station()
	else: title()

# ================= НАЧАЛО =================
func save() -> void:
	var o := {}; for k in FRESH: o[k] = G[k]
	D.save_k("save", o); D.save_k("chk", o); if G.night == 4: D.save_k("stille", o)
func revive(o: Dictionary) -> Dictionary:  # JSON превращает целые в дробные, а ключи страниц — в строки
	var g := FRESH.duplicate(true); g.merge(o, true); g.faces.merge(FRESH.faces); # лица новых людей заняты и в старых сохранениях
	if not o.has("cold"): g.cold = 1 # сохранение до 0.16: гасла ли печка, неизвестно
	for k in ["night", "money", "strikes", "coal", "tea", "batt", "locks", "poster", "mir", "glebN", "glove", "dark", "saved", "left", "died", "thrown", "kept", "tele", "hunts", "stows", "cold", "tim", "glass", "coal8", "timTruth", "helpers", "nora"]: g[k] = int(g[k])
	var pg := {}; for k in g.pages: pg[int(k)] = 1
	g.pages = pg; var lk := {}; for k in g.look: lk[int(k)] = 1
	g.look = lk; return g
## заставка студии: ночь, табличка, мимо проносится поезд; после него у таблички кто-то стоит
var splash_on := false; var by_hunt := false; var hunter := ""; var fin: Finale
## кого из именных довёз: сани отвезли их к морю. Первыми — те, с кем больше связано
func home_list() -> Array:
	var L: Array = G.home.keys(); for x in alive(): if not x.p.rider and x.p.has("key") and not L.has(x.p.key): L.append(x.p.key)
	if L.has("tolik"): L.erase("ebba") # они у моря вместе
	L = L.filter(func(k): return S.fates.has(k) and S.cast.has(k)); var A: Array = ["tolik", "nina", "singer", "prof"].filter(func(k): return L.has(k)); for k in Folk.mix(L): if not A.has(k): A.append(k)
	return A
var pc: Pc # только на компьютере
func splash() -> void:
	splash_on = true; run += 1; var my := run; ui.clr(); ui.bar.visible = false; ui.info.visible = false; ui.set_shut(0); menu.close(); var st := {"near": 0.0, "train": -60.0, "power": 1.0}; var who := {"key": "sp", "look": "widow", "sd": 4, "x": -1.12, "z": 2.0, "pose": "stand", "still": true, "size": 1.0, "odd": 0.6, "p": {}}
	set_shot({"room": "splash", "wide": true, "actors": [], "st": st, "cam": func(t: float): return {"x": sin(t * 0.7) * 0.05, "y": 1.5 + minf(t, 6.0) * 0.012, "z": -1.7 + minf(t, 6.0) * 0.07, "yaw": 0.0, "pitch": 0.06, "fov": 0.86}}); var sh := shot; Snd.fx("wind")
	var on_at := func(s: float) -> bool: await wait_s(s); return my == run and splash_on
	if not await on_at.call(0.5): return
	Snd.fx("whistle")
	for k in [0.6, 0.0, 0.35, 0.0, 1.0]:
		st.near = k
		if k > 0.0: Snd.fx("tick")
		if not await on_at.call(0.09): return
	create_tween().tween_method(func(x: float): st.train = x, -46.0, 46.0, 2.5); Snd.fx("steam")
	for i in 14:
		Snd.fx("step%s" % ["", "2"][i % 2]); st.near = randf_range(0.7, 1.0); buzz(12)
		if not await on_at.call(0.17): return
	st.near = 1.0
	if not await on_at.call(0.75): return
	Snd.fx("flick"); st.near = 0.0
	if not await on_at.call(0.2): return
	sh.actors = [who]; st.near = 1.0; Snd.fx("tick"); glitch = 0.03
	if not await on_at.call(0.85): return
	Snd.fx("flick"); st.near = 0.0; sh.actors = []
	if not await on_at.call(0.3): return
	splash_on = false; title()
func title() -> void:
	if D.due(): relang(); return
	aim_l = false; lit = false; dim = false; reading = false; w3.sip = {}; Snd.hold = false; by_hunt = false; ui.slip_off(); w3.no_prints()
	Snd.gen += 1; run += 1; G = {}; sv = {}; mine = {}; on = false; busy = false; talk_p = {}; hunting = false; clock_on = false; time_up = Callable(); cancel = Callable(); hush(); ui.modal.visible = false; ui.chips_clr(); ui.clr(); ui.bar.visible = false; ui.info.visible = false; ui.stamp_l.visible = false; ui.set_shut(1); ui.fade(false); zoom = Callable(); Snd.duck(1); var L := []; var q := [["zoya", 4.4, 2.5], ["miner", 6.0, 3.0], ["singer", 7.6, 2.5], ["prof", 9.4, 3.2], ["gleb", 11.0, 2.6]]
	for i in 5: L.append({"key": "t%d" % i, "look": q[i][0], "sd": i + 2, "x": q[i][1], "z": q[i][2], "pose": "stand", "puff": i != 2, "still": i == 2, "tracks": i != 2, "size": 1.0, "p": {}})
	var sv: Variant = D.load_k("save"); var at: int = clampi(int(sv.get("night", 0)), 0, 6) if sv is Dictionary else 0 # в меню — та станция, до которой доехали
	set_shot({"room": "perron%d" % at, "wide": true, "actors": L, "cam": func(t): var mc: Dictionary = menu.cam; var wide := ui.size.x > ui.size.y; return {"x": 1.9 + sin(t * 0.09) * 0.35 + mc.x, "y": 1.55, "z": 1.9, "yaw": (1.55 if wide else 1.36) + sin(t * 0.13) * 0.04 + mc.yaw, "pitch": 0.06 + mc.pitch, "fov": 0.98 + mc.fov}}); Snd.music("menu"); menu.open("main")
## другой язык: игра собирается заново и открывается там же — в настройках, в меню или в начале этой ночи
func relang(to := "") -> void:
	run += 1; hush(); D.set_lang(D.want_lang()); D.again = true; D.after = to
	if D.web: JavaScriptBridge.eval("try{localStorage.setItem('nlp-lang','%s')}catch(e){}" % D.lang)
	get_tree().paused = false; await ui.fade(true); get_tree().reload_current_scene()
func play_new() -> void: G = FRESH.duplicate(true); missed = false; run += 1; save(); go(true)
func play_cont(from := "save") -> void: var o: Variant = D.load_k(from); if o is Dictionary: G = revive(o); run += 1; save(); go(false)
func go(intro: bool) -> void:
	var my := run; menu.close()
	if intro:
		intro_on = true; ahead(coming(0))
		for t in S.intro:
			await say("", t, true)
			if my != run: intro_on = false; return
		intro_on = false
	await ui.fade(true); if my == run: station()
