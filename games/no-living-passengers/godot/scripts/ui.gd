class_name UI extends Control
## Всё поверх мира: бумаги, речь, карточки, полоска станции, кнопки ходьбы и джойстик. Две раскладки — стоя и лёжа.
const INK := Color("#0b0e12"); const CREAM := Color("#e3d7b4"); const AMBER := Color("#b27b3b"); const RED := Color("#c5331f"); const BROWN := Color("#4b2f21"); const GREEN := Color("#71897a")
var F1: Font = load("res://fonts/handjet.woff2")
var F2: Font # весь текст: тот же рисованный шрифт, что в заголовках, потоньше
var F3: Font = load("res://fonts/ptmono.woff2") # машинопись: только билет и паспорт
var head: Font
var land := false
var safe := Rect2()
var bar: Control; var bar_menu: Button; var hud: Hud
var info: Control  # видно ли поручение и ремень с запасами
var desk_p: PanelContainer; var desk_s: ScrollContainer; var desk: VBoxContainer
var say_p: PanelContainer; var say_n: Label; var say_t: Label; var say_wait := false; var say_k := 0.0
var close: TextureRect; var close_m: ShaderMaterial; var close_fr: Panel
var chips: HFlowContainer
var modal: ColorRect; var modal_s: ScrollContainer; var modal_c: CenterContainer
var slip_p: PanelContainer; var slip_t: Label; var slip_x: Label; var slip_tw: Tween
var stamp_l: Label
var ink: ColorRect; var shut := 0.0; var desk_k := 0.0; var desk_m := true
var walk: Control
var act := {"t": "", "s": "", "off": true, "show": false}
var lamp := {"t": "", "off": true, "show": false}
var act_r := Rect2(); var lamp_r := Rect2()
var joy_o := Vector2(); var joy_k := Vector2(); var joy_on := false; var joy_show := false
var big := 1.0
const TX := 1.22 # рисованный шрифт мельче машинописи при том же номере
var pad_h := 0.0  # пульт внизу, когда телефон стоит: джойстик и кнопки не закрывают руку
signal said
signal menu_pressed

## крупный текст: меняет и то, что уже на экране
func rescale(k: float) -> void:
	var q := k / big; big = k; theme.default_font_size = int(21 * big)
	for c: Control in find_children("*", "Control", true, false): for n in ["font_size", "normal_font_size"]: if c.has_theme_font_size_override(n): c.add_theme_font_size_override(n, roundi(c.get_theme_font_size(n) * q))
	layout()
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	var fv := FontVariation.new(); fv.base_font = F1; fv.variation_opentype = {"wght": 600}; head = fv; var ft := FontVariation.new(); ft.base_font = F1; ft.variation_opentype = {"wght": 480}; ft.spacing_glyph = 1; F2 = ft
	big = 1.18 if D.cfg.big or D.args.has("big") else 1.0
	var th := Theme.new(); th.default_font = F2; th.default_font_size = int(21 * big); theme = th
	th.set_stylebox("panel", "PanelContainer", sb(Color(INK, 0.94), CREAM, 0)); th.set_color("font_color", "Label", CREAM); th.set_constant("line_spacing", "Label", 3)
	for st in [["normal", BROWN, CREAM], ["hover", BROWN.lightened(0.08), CREAM], ["pressed", CREAM, INK], ["disabled", Color("#1d1814"), Color("#5a4c3c")], ["focus", Color(0, 0, 0, 0), AMBER]]: th.set_stylebox(st[0], "Button", tag(st[1], AMBER if st[0] != "disabled" else Color("#3a2c20"), 2) if st[0] != "focus" else sb(st[1], AMBER, 0)); 
	th.set_color("font_color", "Button", CREAM); th.set_color("font_hover_color", "Button", CREAM); th.set_color("font_pressed_color", "Button", INK); th.set_color("font_focus_color", "Button", CREAM); th.set_color("font_disabled_color", "Button", Color("#6d5c48"))
	close_fr = Panel.new(); close_fr.add_theme_stylebox_override("panel", sb(INK, CREAM, 3)); close_fr.mouse_filter = MOUSE_FILTER_IGNORE; add_child(close_fr)
	close = TextureRect.new(); close.mouse_filter = MOUSE_FILTER_IGNORE; close.texture_filter = TEXTURE_FILTER_NEAREST; close.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; close_m = _flat(1); close.material = close_m; add_child(close); close.visible = false; close_fr.visible = false
	walk = Control.new(); walk.set_anchors_and_offsets_preset(PRESET_FULL_RECT); walk.mouse_filter = MOUSE_FILTER_IGNORE; walk.draw.connect(_draw_walk); add_child(walk)
	hud = Hud.new(); hud.ui = self; hud.set_anchors_and_offsets_preset(PRESET_FULL_RECT); hud.mouse_filter = MOUSE_FILTER_IGNORE; add_child(hud); info = Control.new(); info.mouse_filter = MOUSE_FILTER_IGNORE; add_child(info)
	bar = Control.new(); bar.mouse_filter = MOUSE_FILTER_IGNORE; add_child(bar); bar_menu = btn("", "", func(): menu_pressed.emit()); bar_menu.draw.connect(func(): for i in 3: bar_menu.draw_rect(Rect2(bar_menu.size.x / 2 - 11, bar_menu.size.y / 2 - 9 + i * 8, 22, 3), CREAM)); bar_menu.mouse_filter = MOUSE_FILTER_STOP; bar_menu.custom_minimum_size = Vector2(54, 46); bar_menu.size = Vector2(54, 46); bar.add_child(bar_menu)
	chips = HFlowContainer.new(); chips.mouse_filter = MOUSE_FILTER_IGNORE; add_child(chips)
	desk_p = PanelContainer.new(); var de := StyleBoxEmpty.new(); de.set_content_margin_all(12); de.content_margin_top = 18; desk_p.add_theme_stylebox_override("panel", de); desk_p.draw.connect(_draw_desk); add_child(desk_p); desk_s = ScrollContainer.new(); desk_s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; desk_p.add_child(desk_s); desk = VBoxContainer.new(); desk.size_flags_horizontal = SIZE_EXPAND_FILL; desk.add_theme_constant_override("separation", 8); desk_s.add_child(desk)
	say_p = PanelContainer.new(); var se := StyleBoxEmpty.new(); se.content_margin_left = 20; se.content_margin_right = 20; se.content_margin_top = 20; se.content_margin_bottom = 14; say_p.add_theme_stylebox_override("panel", se); say_p.draw.connect(_draw_say); add_child(say_p); var v := VBoxContainer.new(); v.mouse_filter = MOUSE_FILTER_IGNORE; v.add_theme_constant_override("separation", 2); say_p.add_child(v)
	say_n = _lab(22, CREAM, true); say_t = _lab(19, CREAM); say_t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; say_t.custom_minimum_size.x = 380; say_t.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING; for x in [say_n, say_t]: v.add_child(x)
	say_n.visible = false
	say_p.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: said.emit()); say_p.visible = false
	stamp_l = _lab(64, RED, true); stamp_l.visible = false; stamp_l.add_theme_stylebox_override("normal", sb(Color(0, 0, 0, 0), RED, 6, 12)); add_child(stamp_l)
	slip_p = Paper.new("wire", 11); slip_p.mouse_filter = MOUSE_FILTER_IGNORE; add_child(slip_p); var sv := VBoxContainer.new(); sv.mouse_filter = MOUSE_FILTER_IGNORE; sv.add_theme_constant_override("separation", 9); slip_p.add_child(sv); slip_t = _lab(20, CREAM, true); slip_x = _lab(16, INK); slip_x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; sv.add_child(slip_t); sv.add_child(slip_x); slip_p.visible = false
	modal = ColorRect.new(); modal.color = Color(INK, 0.62); modal.set_anchors_and_offsets_preset(PRESET_FULL_RECT); add_child(modal); modal_s = ScrollContainer.new(); modal_s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; modal.add_child(modal_s); modal_c = CenterContainer.new(); modal_c.size_flags_horizontal = SIZE_EXPAND_FILL; modal_c.size_flags_vertical = SIZE_EXPAND_FILL; modal_s.add_child(modal_c); modal.visible = false
	ink = ColorRect.new(); ink.set_anchors_and_offsets_preset(PRESET_FULL_RECT); ink.mouse_filter = MOUSE_FILTER_IGNORE; var im := ShaderMaterial.new(); im.shader = load("res://shaders/ink.gdshader"); ink.material = im; add_child(ink)
	clr(); bar.visible = false; info.visible = false; resized.connect(fit); fit()

func _flat(mode: int) -> ShaderMaterial:
	var m := ShaderMaterial.new(); m.shader = load("res://shaders/flat.gdshader"); m.set_shader_parameter("mode", mode); pal(m, "night"); return m
static func pal(m: ShaderMaterial, n: String) -> void:
	var p := D.pal(n); var q := D.pal("lamp"); for i in 5: m.set_shader_parameter("p%d" % i, p[i])
	for i in 4: m.set_shader_parameter("q%d" % i, q[i])
static func sb(c: Color, b: Color, w: int, pad := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new(); s.bg_color = c; s.border_color = b; s.set_border_width_all(w); s.set_content_margin_all(pad); s.anti_aliasing = false; return s
## бирка со срезанными углами и твёрдой тенью
static func tag(c: Color, b: Color, w: int, pad := 10) -> StyleBoxFlat:
	var s := sb(c, b, w, pad); s.set_corner_radius_all(7); s.corner_detail = 1; s.anti_aliasing = true; s.shadow_color = Color(0, 0, 0, 0.6); s.shadow_size = 1; s.shadow_offset = Vector2(3, 4); return s
func _lab(sz: int, c: Color, h := false) -> Label:
	var l := Label.new(); l.add_theme_font_size_override("font_size", int(sz * big * (1.0 if h else TX))); l.add_theme_color_override("font_color", c); l.mouse_filter = MOUSE_FILTER_IGNORE
	if h: l.add_theme_font_override("font", head)
	return l

func fit() -> void:
	land = size.x > size.y * 1.1; safe = Rect2(Vector2.ZERO, size); var ds := DisplayServer.window_get_size()
	if D.mob and not D.web and ds.x > 0:
		var a := DisplayServer.get_display_safe_area(); var k := size.x / ds.x; safe = Rect2(Vector2(a.position) * k, Vector2(a.size) * k).intersection(Rect2(Vector2.ZERO, size))
	layout()

func dw() -> float: return clampf(safe.size.x * 0.44, 380, 560) if land else safe.size.x

## Свободная от панелей часть экрана — туда камера ставит лицо
func area() -> Rect2:
	var top := safe.position.y + (72 if bar.visible else 0); var r := Rect2(safe.position.x, top, safe.size.x, safe.end.y - top)
	if desk_p.visible:
		if land: r.size.x -= dw()
		else: r.size.y = desk_p.position.y - top
	elif pad_h > 0: r.size.y = safe.end.y - pad_h - top
	if say_p.visible: r.size.y = maxf(100, say_p.position.y - 16 - top)
	return r

func layout() -> void:
	if bar == null: return
	var s := safe; bar_menu.position = Vector2(s.end.x - 66 - (dw() if land and desk_p.visible else 0.0), s.position.y + 13)
	var sl := pow(1 - desk_k, 3)
	if desk_p.visible:
		var need := desk.get_combined_minimum_size().y + 30
		if land: desk_p.size = Vector2(dw(), s.size.y); desk_p.position = Vector2(s.end.x - dw() + dw() * sl, s.position.y); desk_s.custom_minimum_size.y = 0
		else: var h := minf(need, s.size.y * 0.6); desk_p.size = Vector2(s.size.x, h); desk_p.position = Vector2(s.position.x, s.end.y - h + h * sl)
	var fw := s.size.x - (dw() if land and desk_p.visible else 0.0)
	if say_p.visible:
		var jx := joy_o.x + 80.0 if land and joy_show and not desk_p.visible else s.position.x + 12.0 # лёжа окно речи не ложится на джойстик
		var w := maxf(260.0, minf(minf(fw - 24, 640), (act_r.position.x if act.show else s.end.x) - jx - 12.0 if land and not desk_p.visible else 9999.0)); say_p.size = Vector2(w, 0); say_p.reset_size(); say_p.size.x = w; var b := desk_p.position.y if desk_p.visible and not land else s.end.y - pad_h - (58 if info.visible and pad_h == 0 else 0); say_p.position = Vector2(maxf(jx if land else 0.0, minf(s.position.x + (fw - w) / 2, act_r.position.x - w - 12.0 if land and act.show and not desk_p.visible else 9999.0)), b - say_p.size.y - 12)
	chips.position = s.position + Vector2(14, 78); chips.size = Vector2(fw - 28, 0)
	var f := area(); var k := minf(f.size.x * 0.92 / 208.0, (f.size.y - 16) / 190.0); close.size = Vector2(208, 190) * k; close.position = f.get_center() - close.size / 2; close_fr.position = close.position - Vector2(5, 5); close_fr.size = close.size + Vector2(10, 10)
	slip_p.size = Vector2(minf(fw - 40, 420), 0); slip_p.reset_size(); slip_p.size.x = minf(fw - 40, 420); if slip_tw == null or not slip_tw.is_running(): 
		slip_p.position = Vector2(s.position.x + 20, s.position.y + (hud.h + 6 if info.visible else maxf(118.0, 84.0 + chips.size.y if chips.get_child_count() else 0.0 if desk_p.visible else hud.task_r.end.y - s.position.y + 10.0)))
		if land and desk_p.visible: slip_p.size.x = minf(dw() - 30, 420); slip_p.position = Vector2(s.end.x - slip_p.size.x - 12, s.end.y - slip_p.get_combined_minimum_size().y - 12) # лёжа записка ложится на пустой низ стола, а не на лицо
	stamp_l.reset_size(); stamp_l.position = f.get_center() - stamp_l.size / 2; stamp_l.pivot_offset = stamp_l.size / 2; stamp_l.rotation = -0.17
	modal_s.position = s.position; modal_s.size = s.size
	if modal.visible and is_instance_valid(card_p) and card_p.is_inside_tree():
		_card_turn(); card_p.custom_minimum_size.x = minf(s.size.x - 36, card_w if land else 560.0)
		if modal.has_meta("refit"): modal.get_meta("refit").call(land)
		card_p.size.x = 0; _card_low() # экран повернули при открытой карточке
	pad_h = 258.0 if joy_show and not land else 0.0; if pad_h > 0: act_r = Rect2(s.end.x - 294, s.end.y - 108, 276, 88); lamp_r = Rect2(s.end.x - 294, s.end.y - 198, 276, 76); if not joy_on: joy_o = Vector2(s.position.x + 122, s.end.y - 114)
	if pad_h == 0: act_r = Rect2(s.end.x - 268, s.end.y - 100, 252, 84); lamp_r = Rect2(s.end.x - 134, s.end.y - 198, 118, 86); if not joy_on: joy_o = Vector2(s.position.x + 98, s.end.y - 104)
	if not joy_show and not D.mob: act_r = Rect2(s.end.x - 266, s.end.y - 72, 252, 58); lamp_r = Rect2(s.end.x - 184, s.end.y - 142, 170, 60)
	if not joy_show and not D.mob and not land: act_r.position.y -= 58; lamp_r.position.y -= 58 # узкое окно на ПК: внизу полоса с запасами  # под мышь — меньше
	set_shut(shut); walk.queue_redraw()

func _process(_d: float) -> void:
	desk_k = minf(1, desk_k + _d * 4.5) if desk_p.visible and desk_m else 0.0 if not desk_p.visible else 1.0
	if not desk_p.visible: desk_m = true
	if desk_p.visible or say_p.visible: layout()
	if slip_p.visible and not desk_p.visible and info.visible and not hud.task_r.size.is_zero_approx(): slip_p.position.y = maxf(slip_p.position.y, hud.task_r.end.y + 8) # листок с делом стал выше — записка подвинулась
	if slip_p.visible:
		slip_p.size.y = 0; if land and desk_p.visible: slip_p.position.y = safe.end.y - slip_p.size.y - 12 # высоту первой записки движок узнаёт только на следующем кадре
	if modal.visible: _card_fit()
	if say_p.visible: say_k += _d; say_p.queue_redraw()

# ---------- кнопки и бумаги
func _word_fit(b: Button, base: int) -> void: # самое длинное слово помещается целиком: «Впустит-ь» не бывает
	var m := int(base * big); var bx := b.get_theme_stylebox("normal"); var bw := b.size.x - bx.get_margin(SIDE_LEFT) - bx.get_margin(SIDE_RIGHT)
	for q in b.text.split(" "): m = hud.fit(q, head, m, bw)
	if m != b.get_theme_font_size("font_size"): b.add_theme_font_size_override("font_size", m)
func btn(t: String, cls: String, cb: Callable, small := "", off := false, ic := "") -> Button:
	var b := Button.new(); b.text = t; b.disabled = off; b.focus_mode = FOCUS_NONE; b.custom_minimum_size.y = 58; b.size_flags_horizontal = SIZE_EXPAND_FILL; b.size_flags_vertical = SIZE_FILL; b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; b.add_theme_font_override("font", head); b.add_theme_font_size_override("font_size", int((21 if small != "" or ic != "" else 25) * big)); b.add_theme_constant_override("line_spacing", -5); var go := "go" in cls and not off; var no := "no" in cls; b.set_meta("small", small); b.mouse_filter = MOUSE_FILTER_PASS # PASS: лист и стол листаются пальцем и с кнопки
	b.resized.connect(_word_fit.bind(b, 21 if small != "" or ic != "" else 25))
	var bg := {"normal": CREAM if go else Color("#6b1a10") if no else Color("#231610") if "ink" in cls else BROWN, "hover": CREAM.lightened(0.3) if go else Color("#84261a") if no else BROWN.lightened(0.08), "pressed": INK if go else CREAM, "disabled": Color("#1d1814")}
	for q: String in bg: # место под значок слева и мелкую строку снизу
		var y := tag(bg[q], Color("#3a2c20") if q == "disabled" else RED if no else AMBER, 3 if go or no else 2, 7); if ic != "": y.content_margin_left = 44
		if small != "": y.content_margin_bottom = 9 + 16 * big; y.content_margin_top = 5
		b.add_theme_stylebox_override(q, y)
	if go: for q in ["font_color", "font_hover_color", "font_focus_color"]: b.add_theme_color_override(q, INK)
	if go: b.add_theme_color_override("font_pressed_color", CREAM)
	if "dim" in cls: b.modulate = Color(1, 1, 1, 0.55)
	if ic != "" or small != "": b.draw.connect(func(): _btn_face(b, small, ic, go))
	b.pressed.connect(func(): Snd.fx("click"); D.lg("  НАЖАЛ", b.text, 1.5); if cb.is_valid(): cb.call()); return b

func _btn_face(b: Button, small: String, ic: String, go: bool) -> void:
	var c := Color("#6d5c48") if b.disabled else (CREAM if go else INK) if b.button_pressed or b.get_draw_mode() == BaseButton.DRAW_PRESSED else INK if go else CREAM; var x := 44.0 if ic != "" else 7.0
	if ic != "": var i := Icon.t(ic); if i: b.draw_texture_rect(i, Rect2(8, b.size.y / 2 - 16, 32, 32), false, Color(c, 0.9) if go or b.disabled else AMBER.lightened(0.25) if c == CREAM else c)
	if small != "": var fs := hud.fit(small, F2, int(17 * big), b.size.x - x - 8 - b.get_meta("pr", 0.0), 9); b.draw_string(F2, Vector2(x, b.size.y - 9), small, HORIZONTAL_ALIGNMENT_CENTER, b.size.x - x - 7 - b.get_meta("pr", 0.0), fs, Color(c, 0.8))
## товар на прилавке: рисунок, цена на бирке, сколько осталось — точками
func good(t: String, ic: String, cost: int, left: int, small: String, dim: bool, cb: Callable) -> Button:
	var b := btn(t, "dim" if dim else "", cb, small if left != 0 else D.t("распродано"), false, ic); b.custom_minimum_size.y = 76; b.set_meta("pr", 6.0 + 11.0 * left if left > 0 else 0.0)
	for q in ["normal", "hover", "pressed", "disabled"]: b.get_theme_stylebox(q).content_margin_right = 48
	b.draw.connect(func(): var f := int(20 * big); var P := PackedVector2Array([Vector2(b.size.x - 46, 16), Vector2(b.size.x - 38, 8), Vector2(b.size.x + 3, 8), Vector2(b.size.x + 3, 38), Vector2(b.size.x - 38, 38), Vector2(b.size.x - 46, 30)]); b.draw_colored_polygon(P, CREAM); P.append(P[0]); b.draw_polyline(P, INK, 2.0); b.draw_circle(Vector2(b.size.x - 38, 23), 2.5, INK); b.draw_string(head, Vector2(b.size.x - 36, 23 + f * 0.35), str(cost), HORIZONTAL_ALIGNMENT_CENTER, 37, f, Color("#8c2415")); for i in maxi(0, left): b.draw_circle(Vector2(b.size.x - 12 - i * 11, b.size.y - 13), 3.5, AMBER))
	return b
func _draw_desk() -> void: # доски, медная кромка, гвозди
	var w := desk_p.size.x; var h := desk_p.size.y; desk_p.draw_rect(Rect2(0, 0, w, h + 40), Color("#21150f")); var y := 6.0; var i := 0
	while y < h:
		desk_p.draw_rect(Rect2(0, y, w, 1.5), INK)
		for q in 7: var x := fmod(i * 97.0 + q * 171.0, w); desk_p.draw_line(Vector2(x, y + 9 + q * 6 % 40), Vector2(minf(w, x + 60 + q * 13 % 50), y + 10 + q * 6 % 40), Color("#38251a"), 1.5)
		y += 52; i += 1
	if land: desk_p.draw_rect(Rect2(0, 0, 6, h), AMBER); desk_p.draw_rect(Rect2(6, 0, 2, h), INK)
	else: desk_p.draw_rect(Rect2(0, 0, w, 6), AMBER); desk_p.draw_rect(Rect2(0, 6, w, 2), INK); for x in [14, w - 14]: desk_p.draw_circle(Vector2(x, 3), 2, INK)
func _draw_say() -> void: # реплика: тёмный лист в рамке, имя — на красной бирке, хвостик к говорящему
	var w := say_p.size.x; var h := say_p.size.y; var n := say_n.text; var r := Rect2(0, 0, w, h); hud_plate(say_p, r, Color("#100d0c"), CREAM if n != "" else AMBER, 9.0, 3.0); hud_plate(say_p, r.grow(-6), Color(0, 0, 0, 0), Color(AMBER, 0.45), 6.0, 1.0, false)
	if n != "":
		var fs := int(22 * big); var tw := head.get_string_size(n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x + 28; var t := Rect2(18, -17, tw, 32); hud_plate(say_p, t, RED, INK, 5.0, 2.0); say_p.draw_circle(Vector2(27, -1), 3, INK); say_p.draw_string(head, Vector2(37, -1 + fs * 0.34), n, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, CREAM)
	if say_wait: var x := w - 26 + sin(say_k * 5) * 3; say_p.draw_colored_polygon(PackedVector2Array([Vector2(x - 8, h - 22), Vector2(x + 6, h - 14), Vector2(x - 8, h - 6)]), RED)
static func hud_plate(c: CanvasItem, r: Rect2, bg: Color, ln: Color, k: float, w: float, sh := true) -> void:
	if sh: c.draw_colored_polygon(Hud.cham(Rect2(r.position + Vector2(4, 5), r.size), k), Color(0, 0, 0, 0.5))
	var P := Hud.cham(r, k); if bg.a > 0: c.draw_colored_polygon(P, bg)
	P.append(P[0]); c.draw_polyline(P, ln, w)

func clr() -> void:
	for c in desk.get_children(): desk.remove_child(c); c.queue_free()
	desk_p.visible = false; act.show = false; lamp.show = false; joy_show = false; walk.queue_redraw(); layout()
func add(n: Control) -> void: desk.add_child(n); desk_p.visible = true
func row(ns: Array) -> HBoxContainer:
	var r := HBoxContainer.new(); r.add_theme_constant_override("separation", 8); for n in ns: r.add_child(n)
	return r
func grid(ns: Array, cols := 2) -> GridContainer:
	var g := GridContainer.new(); g.columns = cols; g.add_theme_constant_override("h_separation", 8); g.add_theme_constant_override("v_separation", 8); for n in ns: g.add_child(n)
	return g
## что в карманах: рисунок и число
func kit_row(L: Array) -> HBoxContainer:
	var o := HBoxContainer.new(); o.add_theme_constant_override("separation", 4)
	for q in L:
		var i := TextureRect.new(); i.texture = Icon.t(q[0]); i.modulate = Color("#8c2415") if q[0] == "coin" else INK; i.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED; i.custom_minimum_size = Vector2(32, 34); var l := _lab(22, INK, true); l.text = str(int(q[1])); l.size_flags_horizontal = SIZE_EXPAND_FILL; l.size_flags_vertical = SIZE_SHRINK_CENTER; o.add_child(i); o.add_child(l)
	return o
func note(t: String) -> Label:
	var l := _lab(17, CREAM); l.text = t; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; return l

## строка документа: коснись — спросишь
func line_b(label: String, val: String, cb: Callable) -> Button:
	var b := Button.new(); b.mouse_filter = MOUSE_FILTER_PASS; b.focus_mode = FOCUS_NONE; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size.y = 44; b.size_flags_horizontal = SIZE_EXPAND_FILL; b.text = label + "\n" + val; b.clip_text = true; b.add_theme_font_override("font", F3); b.add_theme_font_size_override("font_size", int(16 * big)); b.add_theme_constant_override("line_spacing", -3)
	var n := sb(Color(0, 0, 0, 0), Color(INK, 0.35), 0, 3); n.border_width_bottom = 2; b.add_theme_color_override("font_disabled_color", INK); for q in ["normal", "hover", "disabled"]: b.add_theme_stylebox_override(q, n)
	b.add_theme_stylebox_override("pressed", sb(Color(RED, 0.3), RED, 0, 3)); for q in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(q, INK)
	b.resized.connect(func():  # длинное имя не обрезать, а уменьшить
		var fs := int(16 * big); while fs > 10 and maxf(F3.get_string_size(val, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, F3.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) > b.size.x - 7: fs -= 1
		if fs != b.get_theme_font_size("font_size"): b.add_theme_font_size_override("font_size", fs))
	b.pressed.connect(func(): D.lg("  СПРОСИЛ", b.text, 1.5); b.add_theme_color_override("font_color", Color("#8c2415")); cb.call()); return b
func paper(kind: String, title: String, ns: Array) -> Paper:
	var p := Paper.new(kind, 9); p.size_flags_horizontal = SIZE_EXPAND_FILL; var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 1); p.add_child(v); var h := _lab(21, Color("#8c2415"), true); h.text = title; v.add_child(h); for n in ns: v.add_child(n)
	return p

var card_p: PanelContainer; var card_s: ScrollContainer; var card_b: Container; var card_w := 560.0; var card_h: VBoxContainer; var card_t := []; var card_g: GridContainer; var more: Control
func card_close() -> void: # «назад» и Esc закрывают журнал
	var B := modal_c.find_children("*", "Button", true, false); if not B.is_empty(): (B[-1] as Button).pressed.emit() # первые кнопки — закладки книжки, последняя закрывает
## длинный текст листается внутри листа, а кнопки всегда видны
func _card_fit() -> void:
	if not is_instance_valid(card_s) or not card_s.is_inside_tree(): return
	var rest := card_p.get_combined_minimum_size().y - card_s.custom_minimum_size.y; var h := minf(card_b.get_combined_minimum_size().y, maxf(120.0, safe.size.y - 16 - rest)); if absf(h - card_s.custom_minimum_size.y) > 1.0: card_s.custom_minimum_size.y = h; card_p.size.y = 0
	more.queue_redraw()
func _draw_more(m: Control) -> void: # внизу листа есть ещё текст
	if m != more or not is_instance_valid(card_s) or card_s.scroll_vertical + card_s.size.y > card_b.size.y - 6: return
	var c := card_s.global_position - more.global_position + Vector2(card_s.size.x / 2, card_s.size.y + 9 + sin(Time.get_ticks_msec() * 0.005)); more.draw_colored_polygon(PackedVector2Array([c + Vector2(-15, -8), c + Vector2(15, -8), c]), RED)
func slip_off() -> void:
	if slip_tw: slip_tw.kill()
	slip_tw = null; slip_p.visible = false
func card(title: String, body: String, opts: Array, cls := "", art: Control = null) -> Variant:
	if modal.visible and modal.has_meta("w"): modal.get_meta("w").done()
	for c in modal_c.get_children(): modal_c.remove_child(c); c.queue_free()
	var dark := "dark" in cls; var ink := CREAM if dark else INK; var p: PanelContainer = PanelContainer.new() if dark else Paper.new("note" if "paper" in cls else "book" if "book" in cls else "sheet", 22)
	if dark: p.add_theme_stylebox_override("panel", sb(Color("#120d0b"), AMBER, 3, 20))
	card_w = 960.0 if art else 760.0 if body.length() > 300 else 560.0; card_t = []; var w := minf(safe.size.x - 36, card_w if land else 560.0); card_p = p; card_s = null; p.mouse_filter = MOUSE_FILTER_PASS; p.custom_minimum_size.x = w; var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); p.add_child(v)
	var h := _lab(34, RED if not dark else AMBER, true); h.text = title; h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; h.add_theme_constant_override("line_spacing", -6); v.add_child(h); h.visible = title != ""; if not dark and title != "": v.add_child(Book.rule())
	var side := BoxContainer.new(); if art: card_t = [side]; if art.has_meta("turn"): card_t.append(art)
	if not art: side.vertical = true
	_card_turn(); if art: art.size_flags_vertical = SIZE_SHRINK_BEGIN; art.size_flags_stretch_ratio = 1.15
	if art: side.add_child(art)
	if body != "":
		var r := RichTextLabel.new(); r.bbcode_enabled = true; r.fit_content = true; r.text = body; r.mouse_filter = MOUSE_FILTER_IGNORE; r.add_theme_color_override("default_color", ink); r.add_theme_font_size_override("normal_font_size", int(22 * big)); r.add_theme_font_size_override("bold_font_size", int(22 * big)); r.add_theme_font_override("bold_font", head); r.add_theme_constant_override("line_separation", 3); r.size_flags_horizontal = SIZE_EXPAND_FILL; side.add_child(r)
	if side.get_child_count(): side.size_flags_horizontal = SIZE_EXPAND_FILL; card_b = side; card_s = ScrollContainer.new(); card_s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; card_s.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE; card_s.add_child(side); v.add_child(card_s); more = Control.new(); more.mouse_filter = MOUSE_FILTER_IGNORE; more.draw.connect(_draw_more.bind(more)); p.add_child(more)
	else: side.free()
	var wt := Wait.new(); var gr: Container = v
	if land and (opts.size() > 2 or opts.size() > 1 and body.length() > 300): gr = GridContainer.new(); gr.set("columns", 2); card_g = gr; gr.add_theme_constant_override("h_separation", 8); v.add_child(gr)
	for o: Dictionary in opts: gr.add_child(btn(o.t, o.get("c", "") if dark else o.get("c", "").replace("go", "ink"), func(): _leave(p); modal.visible = false; wt.done(o.get("v")), o.get("s", ""), o.get("d", false)))
	if "bottom" in cls: # сцена важнее листа: лица видны над ним или сбоку
		card_w = 420.0; card_h = VBoxContainer.new(); card_h.mouse_filter = MOUSE_FILTER_IGNORE; card_h.alignment = BoxContainer.ALIGNMENT_END; card_h.add_child(p); modal_c.add_child(card_h); _card_low()
	else: modal_c.add_child(p)
	modal_s.scroll_vertical = 0; modal.color.a = 0.35 if "low" in cls else 0.66; modal.visible = true; modal.set_meta("w", wt); modal.set_meta("o", opts); p.modulate.a = 0; var ca := modal.color.a; modal.color.a = 0; var tw := create_tween().set_parallel(); tw.tween_property(modal, "color:a", ca, 0.25); tw.tween_property(p, "modulate:a", 1.0, 0.16); await get_tree().process_frame; _card_fit()
	if is_instance_valid(p) and p.is_inside_tree(): p.pivot_offset = p.get_combined_minimum_size() / 2; p.scale = Vector2(1.07, 1.07); p.rotation = 0.035; tw = p.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); tw.tween_property(p, "scale", Vector2.ONE, 0.32); tw.tween_property(p, "rotation", 0.0, 0.32)
	D.lg("КАРТОЧКА", title + " | " + body + " | кнопки: " + ", ".join(opts.map(func(o: Dictionary) -> String: return o.t)), 1.0 + body.length() / 18.0); var got: Variant = await wt.val(); D.lg("  ВЫБРАЛ", str(got), 1.0); return got

## закрытый лист соскальзывает вниз, пока игра уже идёт дальше
func _card_turn() -> void: # боком картинка и текст стоят рядом, стоя — друг под другом; телефон могут повернуть при открытом листе
	for b in card_t: if is_instance_valid(b): b.vertical = not land; b.add_theme_constant_override("separation", 18 if land else 10)
	if is_instance_valid(card_g): card_g.columns = 2 if land else 1
func _card_low() -> void:
	if not is_instance_valid(card_h) or card_h.is_queued_for_deletion(): return
	card_h.custom_minimum_size = Vector2(safe.size.x - 24, safe.size.y - 24); card_p.size_flags_horizontal = SIZE_SHRINK_END if land else SIZE_SHRINK_CENTER; card_p.custom_minimum_size.x = minf(safe.size.x - 36, card_w if land else 560.0)
func _leave(p: Control) -> void:
	var at := p.global_position; p.get_parent().remove_child(p); p.process_mode = PROCESS_MODE_DISABLED; add_child(p); move_child(p, modal.get_index()); p.global_position = at; for c: Control in p.find_children("*", "Control", true, false): c.mouse_filter = MOUSE_FILTER_IGNORE
	p.mouse_filter = MOUSE_FILTER_IGNORE; var t := create_tween().set_parallel(); t.tween_property(p, "position:y", at.y + 160, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); t.tween_property(p, "modulate:a", 0.0, 0.22); t.tween_property(p, "rotation", -0.05, 0.24); t.chain().tween_callback(p.queue_free)
func slip(t: String, x: String) -> void:
	if not bar.visible: return # уже в меню: дело доделалось без игрока
	D.lg("записка", t + " | " + x, 1.0); slip_t.text = t; slip_x.text = x; slip_x.visible = x != ""; slip_p.visible = true; if slip_tw: slip_tw.kill()
	slip_tw = null; layout(); var to := slip_p.position; var off := size.x + 20 if land and desk_p.visible else -slip_p.size.x - 20; slip_p.position.x = off; slip_p.rotation = -0.02; slip_tw = create_tween(); slip_tw.tween_property(slip_p, "position:x", to.x, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); slip_tw.tween_interval(3.6); slip_tw.tween_property(slip_p, "position:x", off, 0.2); slip_tw.tween_callback(func(): slip_p.visible = false)
func chip(t: String, odd: bool) -> void:
	D.lg("  отметка", t); var l := _lab(17, INK if not odd else CREAM, true); l.text = t; l.add_theme_stylebox_override("normal", sb(CREAM if not odd else RED, INK, 2, 5)); chips.add_child(l)
func chips_clr() -> void:
	for c in chips.get_children(): c.queue_free()

func top(st: String, clock: bool, strikes: int, money: int) -> void:
	bar.visible = true; var i := st.rfind(". "); var tm := i > 0 and ":" in st.substr(i); hud.st = st.left(i) if tm else st; hud.ck = st.substr(i + 2) if tm else hud.ck if clock else ""
	if clock and not hud.count: hud.tot = 1.0
	hud.count = clock; hud.strikes = strikes; hud.set_money(money); hud.queue_redraw(); layout()

# ---------- крупный план, испуг, двери-занавес
## снимок в рамке для меню: та же картинка, что подносится к глазам, но стоит в вёрстке
func photo(n: String, p: String, w: float) -> Control:
	var b := PanelContainer.new(); b.add_theme_stylebox_override("panel", sb(INK, CREAM, 3)); b.mouse_filter = MOUSE_FILTER_PASS; b.size_flags_horizontal = SIZE_SHRINK_CENTER; var t := TextureRect.new(); t.mouse_filter = MOUSE_FILTER_IGNORE; t.texture = load("res://still/%s.png" % n); t.texture_filter = TEXTURE_FILTER_NEAREST; t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; t.custom_minimum_size = Vector2(w, w * 190.0 / 208.0); var m := _flat(1); t.material = m; pal(m, p); b.add_child(t); return b
func show_close(tex: Texture2D, frame: int, cols: int, rows: int, p: String) -> void:
	if tex == null: close.visible = false; close_fr.visible = false; return
	if cols * rows > 1: var a := AtlasTexture.new(); var s := tex.get_size() / Vector2(cols, rows); a.atlas = tex; a.region = Rect2(Vector2(frame % cols, frame / cols) * s, s); close.texture = a
	else: close.texture = tex
	if not close.visible: # картинка подносится к глазам, а не возникает
		for q: Control in [close, close_fr]: q.pivot_offset = Vector2(q.size.x * 0.5, q.size.y * 1.1); q.scale = Vector2(0.45, 0.45); q.rotation = 0.12; var t := create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); t.tween_property(q, "scale", Vector2.ONE, 0.32); t.tween_property(q, "rotation", 0.0, 0.32)
	pal(close_m, p); close.visible = true; close_fr.visible = true
func set_shut(k: float) -> void: shut = k; ink.visible = k > 0.001; var m: ShaderMaterial = ink.material; m.set_shader_parameter("k", k); m.set_shader_parameter("px", size)
## сцена зарастает штрихом и проступает обратно
var fade_n := 0; var before := Callable() # before — подготовить людей и комнату, пока закрыто
func fade(on: bool) -> void:
	fade_n += 1; var me := fade_n
	if (shut > 0.5) == on: set_shut(1.0 if on else 0.0); return
	if not on and before.is_valid():
		await get_tree().process_frame; if me != fade_n: return # сцену иногда ставят сразу после этой строки: дать ей встать
		await before.call(); if me != fade_n: return # пока готовили, сцену сменили: откроет уже следующий
	Snd.fx("slide", 0.0, -8.0); var t := create_tween(); t.tween_method(set_shut, shut, 1.0 if on else 0.0, 0.42 if on else 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT); await t.finished

## закрыто дольше обычного (браузер, слабый телефон): катится колесо, видно, что игра жива
var whl: Control
func wheel(on: bool) -> void:
	if not on:
		if whl: whl.queue_free(); whl = null
		return
	if whl: return
	var c := Control.new(); whl = c; c.mouse_filter = MOUSE_FILTER_IGNORE; c.set_anchors_preset(PRESET_CENTER); add_child(c); c.draw.connect(func():
		var a := Time.get_ticks_msec() * 0.004; c.draw_arc(Vector2.ZERO, 30, 0, TAU, 40, CREAM, 5.0, true); c.draw_circle(Vector2.ZERO, 7, CREAM)
		for i in 8: var v := Vector2.from_angle(a + i * TAU / 8); c.draw_line(v * 7, v * 28, CREAM, 2.5, true)
		c.draw_line(Vector2.from_angle(a) * 18, Vector2.from_angle(a) * 18 + Vector2(46, 0), RED, 5.0, true); c.draw_line(Vector2(-60, 35), Vector2(60, 35), CREAM, 2.0))
	get_tree().process_frame.connect(c.queue_redraw)

func say_show(n: String, t: String) -> void:
	D.lg("говорит " + n if n != "" else "мысль", t, 0.8 + t.length() / 14.0); say_n.text = n; say_wait = false; say_k = 0.0; say_t.text = t; say_t.visible_characters = 0; say_p.visible = true; layout()

func _draw_walk() -> void:
	if joy_show and pad_h > 0:
		var y := safe.end.y - pad_h; walk.draw_rect(Rect2(0, y, size.x, size.y - y), Color("#17120f")); walk.draw_rect(Rect2(0, y, size.x, 4), AMBER); walk.draw_rect(Rect2(0, y + 8, size.x, 2), BROWN)
		for q in [Vector2(14, y + 24), Vector2(size.x - 14, y + 24), Vector2(14, size.y - 14), Vector2(size.x - 14, size.y - 14)]: walk.draw_circle(q, 4, BROWN); walk.draw_line(q - Vector2(3, 2), q + Vector2(3, 2), INK, 2.0)
		walk.draw_circle(joy_o, 80, Color("#0b0807")); walk.draw_arc(joy_o, 80, 0, TAU, 48, BROWN, 4.0)
	if joy_show:
		walk.draw_arc(joy_o, 58, 0, TAU, 40, Color(CREAM, 0.5 if joy_on else 0.28), 3.0); for i in 8: var v := Vector2.from_angle(i * TAU / 8); walk.draw_line(joy_o + v * 50, joy_o + v * 58, Color(CREAM, 0.4), 2.0)
		walk.draw_circle(joy_o + joy_k * 40, 25, Color(CREAM, 0.85 if joy_on else 0.4)); walk.draw_arc(joy_o + joy_k * 40, 25, 0, TAU, 30, INK, 3.0)
	if act.show: _btn_draw(act_r, act.t, act.s, act.off, CREAM, act.get("i", ""))
	if lamp.show: _btn_draw(lamp_r, lamp.t, lamp.get("s", ""), lamp.off, AMBER, lamp.get("i", "lamp"))
func _btn_draw(r: Rect2, t: String, s: String, off: bool, c: Color, ic := "") -> void:
	if t == "": return
	var col := GREEN if off else INK; hud_plate(walk, r, Color("#1d1814") if off else c, AMBER if off else INK, 9.0, 3.0); hud_plate(walk, r.grow(-6), Color(0, 0, 0, 0), Color(col, 0.35), 6.0, 1.0, false)
	var x := r.position.x + 8; var w := r.size.x - 16; var tall := r.size.x < 130 and r.size.y > 60; var i := Icon.t(ic) if ic != "" else null
	if tall and i: # узкая: значок, название, под ним заряд
		var up := 14.0 if s != "" else 0.0; var ih := r.size.y - 38 - up; ih = minf(36, ih); walk.draw_texture_rect(i, Rect2(r.get_center().x - ih / 2, r.position.y + 7, ih, ih), false, col); walk.draw_string(head, Vector2(x, r.end.y - 11 - up), t, HORIZONTAL_ALIGNMENT_CENTER, w, hud.fit(t, head, int(19 * big), w), col)
		if s != "": walk.draw_string(F2, Vector2(x, r.end.y - 10), s, HORIZONTAL_ALIGNMENT_CENTER, w, hud.fit(s, F2, int(17 * big), w), Color(col, 0.85))
		return
	if i: walk.draw_texture_rect(i, Rect2(x + 6, r.get_center().y - 18, 36, 36), false, col); walk.draw_line(Vector2(x + 49, r.position.y + 14), Vector2(x + 49, r.end.y - 14), Color(col, 0.4), 1.5); x += 54; w -= 54
	var L := [t]; var fs := int(24 * big)
	if head.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > w and " " in t and s == "" and r.size.y > 56: # длинное дело — в две строки, а не мелко
		var q := t.split(" "); var best := 1e9; for k in range(1, q.size()): var a := " ".join(q.slice(0, k)); var b := " ".join(q.slice(k)); var m := maxf(head.get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, head.get_string_size(b, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x); if m < best: best = m; L = [a, b]
	for l in L: fs = mini(fs, hud.fit(l, head, fs, w))
	var low := r.size.y < 64; var y := r.get_center().y + fs * 0.34 - (L.size() - 1) * fs * 0.52 - ((7 if low else 9) * big if s != "" else 0.0)
	for l in L: walk.draw_string(head, Vector2(x, y), l, HORIZONTAL_ALIGNMENT_CENTER, w, fs, col); y += fs * 1.04
	if s != "": walk.draw_string(F2, Vector2(x, r.get_center().y + (17 if low else 22) * big), s, HORIZONTAL_ALIGNMENT_CENTER, w, hud.fit(s, F2, int(18 * big), w), Color(col, 0.85))
