class_name UI extends Control
## Всё поверх мира: бумаги, речь, карточки, полоска станции, кнопки ходьбы и джойстик. Две раскладки — стоя и лёжа.
const INK := Color("#0b0e12"); const CREAM := Color("#e3d7b4"); const AMBER := Color("#b27b3b"); const RED := Color("#c5331f"); const BROWN := Color("#4b2f21"); const GREEN := Color("#71897a")
var F1: Font = load("res://fonts/handjet.woff2")
var F2: Font = load("res://fonts/ptmono.woff2")
var head: Font
var land := false
var safe := Rect2()
var bar: HBoxContainer
var bar_st: Label; var bar_ck: Label; var bar_sk: Label; var bar_mo: Label; var bar_menu: Button
var info: VBoxContainer; var task_l: Label; var stat_l: RichTextLabel
var desk_p: PanelContainer; var desk_s: ScrollContainer; var desk: VBoxContainer
var say_p: PanelContainer; var say_n: Label; var say_t: Label; var say_m: Label
var close: TextureRect; var close_m: ShaderMaterial; var close_fr: Panel
var full: TextureRect; var full_m: ShaderMaterial; var full_bg: ColorRect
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
var pad_h := 0.0  # пульт внизу, когда телефон стоит: джойстик и кнопки не закрывают руку
signal said
signal menu_pressed

## крупный текст: меняет и то, что уже на экране
func rescale(k: float) -> void:
	var q := k / big; big = k; theme.default_font_size = int(17 * big)
	for c: Control in find_children("*", "Control", true, false): for n in ["font_size", "normal_font_size"]: if c.has_theme_font_size_override(n): c.add_theme_font_size_override(n, roundi(c.get_theme_font_size(n) * q))
	layout()
func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT); mouse_filter = MOUSE_FILTER_IGNORE
	var fv := FontVariation.new(); fv.base_font = F1; fv.variation_opentype = {"wght": 600}; head = fv
	big = 1.18 if D.cfg.big else 1.0
	var th := Theme.new(); th.default_font = F2; th.default_font_size = int(17 * big); theme = th
	th.set_stylebox("panel", "PanelContainer", sb(Color(INK, 0.94), CREAM, 0)); th.set_color("font_color", "Label", CREAM); th.set_constant("line_spacing", "Label", 3)
	for st in [["normal", BROWN, CREAM], ["hover", BROWN.lightened(0.08), CREAM], ["pressed", CREAM, INK], ["disabled", Color("#1d1814"), Color("#5a4c3c")], ["focus", Color(0, 0, 0, 0), AMBER]]: th.set_stylebox(st[0], "Button", sb(st[1], AMBER if st[0] != "disabled" else Color("#3a2c20"), 2)); 
	th.set_color("font_color", "Button", CREAM); th.set_color("font_hover_color", "Button", CREAM); th.set_color("font_pressed_color", "Button", INK); th.set_color("font_focus_color", "Button", CREAM); th.set_color("font_disabled_color", "Button", Color("#6d5c48"))
	close_fr = Panel.new(); close_fr.add_theme_stylebox_override("panel", sb(INK, CREAM, 3)); close_fr.mouse_filter = MOUSE_FILTER_IGNORE; add_child(close_fr)
	close = TextureRect.new(); close.mouse_filter = MOUSE_FILTER_IGNORE; close.texture_filter = TEXTURE_FILTER_NEAREST; close.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; close_m = _flat(1); close.material = close_m; add_child(close); close.visible = false; close_fr.visible = false
	walk = Control.new(); walk.set_anchors_and_offsets_preset(PRESET_FULL_RECT); walk.mouse_filter = MOUSE_FILTER_IGNORE; walk.draw.connect(_draw_walk); add_child(walk)
	info = VBoxContainer.new(); info.mouse_filter = MOUSE_FILTER_IGNORE; add_child(info); task_l = _lab(17, CREAM); task_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; _shadow(task_l); info.add_child(task_l)
	stat_l = RichTextLabel.new(); stat_l.bbcode_enabled = true; stat_l.fit_content = true; stat_l.mouse_filter = MOUSE_FILTER_IGNORE; stat_l.add_theme_font_size_override("normal_font_size", int(15 * big)); stat_l.add_theme_color_override("default_color", CREAM); stat_l.add_theme_constant_override("outline_size", 6); stat_l.add_theme_color_override("font_outline_color", INK); info.add_child(stat_l)
	bar = HBoxContainer.new(); bar.add_theme_constant_override("separation", 14); add_child(bar)
	bar_st = _lab(24, CREAM, true); bar_st.size_flags_horizontal = SIZE_EXPAND_FILL; bar_st.clip_text = true; bar_ck = _lab(32, CREAM, true); bar_sk = _lab(22, RED, true); bar_mo = _lab(24, AMBER, true); bar_menu = btn("", "", func(): menu_pressed.emit()); bar_menu.draw.connect(func(): for i in 3: bar_menu.draw_rect(Rect2(bar_menu.size.x / 2 - 11, bar_menu.size.y / 2 - 9 + i * 8, 22, 3), CREAM)); bar_menu.custom_minimum_size = Vector2(56, 46); bar_menu.size_flags_horizontal = 0
	for x: Label in [bar_st, bar_ck, bar_sk, bar_mo]: _shadow(x); bar.add_child(x)
	var lut := TextureRect.new(); lut.texture = load("res://lut.svg"); lut.modulate = AMBER; lut.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; lut.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED; lut.custom_minimum_size = Vector2(17, 20); bar.add_child(lut); bar.add_child(bar_menu); bar.add_theme_constant_override("separation", 8)
	chips = HFlowContainer.new(); chips.mouse_filter = MOUSE_FILTER_IGNORE; add_child(chips)
	desk_p = PanelContainer.new(); desk_p.add_theme_stylebox_override("panel", sb(Color(INK, 0.9), AMBER, 0, 10)); add_child(desk_p); desk_s = ScrollContainer.new(); desk_s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED; desk_p.add_child(desk_s); desk = VBoxContainer.new(); desk.size_flags_horizontal = SIZE_EXPAND_FILL; desk.add_theme_constant_override("separation", 8); desk_s.add_child(desk)
	say_p = PanelContainer.new(); say_p.add_theme_stylebox_override("panel", sb(Color(INK, 0.95), CREAM, 2, 14)); add_child(say_p); var v := VBoxContainer.new(); v.mouse_filter = MOUSE_FILTER_IGNORE; v.add_theme_constant_override("separation", 2); say_p.add_child(v)
	say_n = _lab(21, AMBER, true); say_t = _lab(19, CREAM); say_t.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; say_t.visible_characters_behavior = TextServer.VC_CHARS_AFTER_SHAPING; say_m = _lab(17, AMBER, true); say_m.text = D.t("» дальше"); say_m.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT; for x in [say_n, say_t, say_m]: v.add_child(x)
	say_p.gui_input.connect(func(e): if e is InputEventMouseButton and e.pressed: said.emit()); say_p.visible = false
	stamp_l = _lab(64, RED, true); stamp_l.visible = false; stamp_l.add_theme_stylebox_override("normal", sb(Color(0, 0, 0, 0), RED, 6, 12)); add_child(stamp_l)
	slip_p = PanelContainer.new(); slip_p.mouse_filter = MOUSE_FILTER_IGNORE; slip_p.add_theme_stylebox_override("panel", sb(CREAM, INK, 2, 10)); add_child(slip_p); var sv := VBoxContainer.new(); sv.mouse_filter = MOUSE_FILTER_IGNORE; sv.add_theme_constant_override("separation", 0); slip_p.add_child(sv); slip_t = _lab(20, RED, true); slip_x = _lab(16, INK); slip_x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; sv.add_child(slip_t); sv.add_child(slip_x); slip_p.visible = false
	full_bg = ColorRect.new(); full_bg.color = Color("#0c0506"); full_bg.set_anchors_and_offsets_preset(PRESET_FULL_RECT); add_child(full_bg); full = TextureRect.new(); full.texture_filter = TEXTURE_FILTER_NEAREST; full.expand_mode = TextureRect.EXPAND_IGNORE_SIZE; full_m = _flat(0); full.material = full_m; full.mouse_filter = MOUSE_FILTER_IGNORE; add_child(full); full.visible = false; full_bg.visible = false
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
func _lab(sz: int, c: Color, h := false) -> Label:
	var l := Label.new(); l.add_theme_font_size_override("font_size", int(sz * big)); l.add_theme_color_override("font_color", c); l.mouse_filter = MOUSE_FILTER_IGNORE
	if h: l.add_theme_font_override("font", head)
	return l
func _shadow(l: Label) -> void: l.add_theme_constant_override("outline_size", 7); l.add_theme_color_override("font_outline_color", INK)

func fit() -> void:
	land = size.x > size.y * 1.1; safe = Rect2(Vector2.ZERO, size); var ds := DisplayServer.window_get_size()
	if D.mob and not D.web and ds.x > 0:
		var a := DisplayServer.get_display_safe_area(); var k := size.x / ds.x; safe = Rect2(Vector2(a.position) * k, Vector2(a.size) * k).intersection(Rect2(Vector2.ZERO, size))
	layout()

func dw() -> float: return clampf(safe.size.x * 0.44, 380, 560) if land else safe.size.x

## Свободная от панелей часть экрана — туда камера ставит лицо
func area() -> Rect2:
	var top := safe.position.y + (54 if bar.visible else 0); var r := Rect2(safe.position.x, top, safe.size.x, safe.end.y - top)
	if desk_p.visible:
		if land: r.size.x -= dw()
		else: r.size.y = desk_p.position.y - top
	elif pad_h > 0: r.size.y = safe.end.y - pad_h - top
	if say_p.visible: r.size.y = maxf(100, say_p.position.y - top)
	return r

func layout() -> void:
	if bar == null: return
	var s := safe; bar.position = s.position + Vector2(12, 6); bar.size = Vector2(s.size.x - 24 - (dw() if land and desk_p.visible else 0.0), 46); info.position = s.position + Vector2(14, 58); info.size = Vector2(minf(s.size.x - 28, 470), 0)
	var sl := pow(1 - desk_k, 3)
	if desk_p.visible:
		var need := desk.get_combined_minimum_size().y + 20
		if land: desk_p.size = Vector2(dw(), s.size.y); desk_p.position = Vector2(s.end.x - dw() + dw() * sl, s.position.y); desk_s.custom_minimum_size.y = 0
		else: var h := minf(need, s.size.y * 0.56); desk_p.size = Vector2(s.size.x, h); desk_p.position = Vector2(s.position.x, s.end.y - h + h * sl)
	var fw := s.size.x - (dw() if land and desk_p.visible else 0.0)
	if say_p.visible:
		var w := minf(fw - 24, 640); say_p.size = Vector2(w, 0); say_p.reset_size(); say_p.size.x = w; var b := desk_p.position.y if desk_p.visible and not land else s.end.y; say_p.position = Vector2(s.position.x + (fw - w) / 2, b - say_p.size.y - 12)
	chips.position = s.position + Vector2(14, 58); chips.size = Vector2(fw - 28, 0)
	var f := area(); var k := minf(f.size.x * 0.92 / 208.0, (f.size.y - 16) / 190.0); close.size = Vector2(208, 190) * k; close.position = f.get_center() - close.size / 2; close_fr.position = close.position - Vector2(5, 5); close_fr.size = close.size + Vector2(10, 10)
	var q := maxf(size.x / 240.0, size.y / 290.0) * 1.1 if size.x < size.y else size.y / 290.0 * 1.5; full.size = Vector2(240, 290) * q; full.pivot_offset = full.size * Vector2(0.5, 0.45); full.position = size / 2 - full.pivot_offset
	slip_p.size = Vector2(minf(fw - 40, 420), 0); slip_p.reset_size(); slip_p.size.x = minf(fw - 40, 420); if slip_tw == null or not slip_tw.is_running(): slip_p.position = Vector2(s.position.x + 20, s.position.y + (maxf(118.0, 68.0 + info.size.y) if info.visible else 118.0))
	stamp_l.reset_size(); stamp_l.position = f.get_center() - stamp_l.size / 2; stamp_l.pivot_offset = stamp_l.size / 2; stamp_l.rotation = -0.17
	modal_s.position = s.position; modal_s.size = s.size
	if modal.visible and is_instance_valid(card_p) and card_p.is_inside_tree(): card_p.custom_minimum_size.x = minf(s.size.x - 36, 560); card_p.size.x = 0 # экран повернули при открытой карточке
	pad_h = 232.0 if joy_show and not land else 0.0; if pad_h > 0: act_r = Rect2(s.end.x - 294, s.end.y - 108, 276, 88); lamp_r = Rect2(s.end.x - 294, s.end.y - 208, 276, 84); if not joy_on: joy_o = Vector2(s.position.x + 122, s.end.y - 114)
	if pad_h == 0: act_r = Rect2(s.end.x - 268, s.end.y - 100, 252, 84); lamp_r = Rect2(s.end.x - 132, s.end.y - 188, 116, 74); if not joy_on: joy_o = Vector2(s.position.x + 98, s.end.y - 104)
	if not joy_show and not D.mob: act_r = Rect2(s.end.x - 226, s.end.y - 72, 212, 58); lamp_r = Rect2(s.end.x - 124, s.end.y - 134, 110, 54)  # под мышь — меньше
	set_shut(shut); walk.queue_redraw()

func _process(_d: float) -> void:
	desk_k = minf(1, desk_k + _d * 4.5) if desk_p.visible and desk_m else 0.0 if not desk_p.visible else 1.0
	if not desk_p.visible: desk_m = true
	if desk_p.visible or say_p.visible: layout()
	if slip_p.visible: slip_p.size.y = 0

# ---------- кнопки и бумаги
func btn(t: String, cls: String, cb: Callable, small := "", off := false) -> Button:
	var b := Button.new(); b.text = t + ("\n" + small if small != "" else ""); b.disabled = off; b.focus_mode = FOCUS_NONE; b.custom_minimum_size.y = 58; b.size_flags_horizontal = SIZE_EXPAND_FILL; b.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; b.add_theme_font_override("font", head); b.add_theme_font_size_override("font_size", int((21 if small != "" else 25) * big)); b.add_theme_constant_override("line_spacing", -4)
	if "go" in cls and not off: for q in ["normal", "hover"]: b.add_theme_stylebox_override(q, sb(CREAM, AMBER, 3)); 
	if "go" in cls and not off: for q in ["font_color", "font_hover_color", "font_focus_color"]: b.add_theme_color_override(q, INK)
	if "no" in cls: for q in ["normal", "hover"]: b.add_theme_stylebox_override(q, sb(Color("#6b1a10"), RED, 3))
	if "dim" in cls: b.modulate = Color(1, 1, 1, 0.55)
	b.pressed.connect(func(): Snd.fx("click"); D.lg("  НАЖАЛ", b.text, 1.5); if cb.is_valid(): cb.call()); return b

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
func note(t: String) -> Label:
	var l := _lab(17, CREAM); l.text = t; l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; return l

## строка документа: коснись — спросишь
func line_b(label: String, val: String, cb: Callable) -> Button:
	var b := Button.new(); b.focus_mode = FOCUS_NONE; b.alignment = HORIZONTAL_ALIGNMENT_LEFT; b.custom_minimum_size.y = 44; b.size_flags_horizontal = SIZE_EXPAND_FILL; b.text = label + "\n" + val; b.clip_text = true; b.add_theme_font_size_override("font_size", int(16 * big)); b.add_theme_constant_override("line_spacing", -3)
	var n := sb(Color(0, 0, 0, 0), Color(INK, 0.35), 0, 3); n.border_width_bottom = 2; b.add_theme_color_override("font_disabled_color", INK); for q in ["normal", "hover", "disabled"]: b.add_theme_stylebox_override(q, n)
	b.add_theme_stylebox_override("pressed", sb(Color(RED, 0.3), RED, 0, 3)); for q in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]: b.add_theme_color_override(q, INK)
	b.resized.connect(func():  # длинное имя не обрезать, а уменьшить
		var fs := int(16 * big); while fs > 10 and maxf(F2.get_string_size(val, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x, F2.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x) > b.size.x - 7: fs -= 1
		if fs != b.get_theme_font_size("font_size"): b.add_theme_font_size_override("font_size", fs))
	b.pressed.connect(func(): D.lg("  СПРОСИЛ", b.text, 1.5); b.add_theme_color_override("font_color", Color("#8c2415")); cb.call()); return b
func paper(kind: String, title: String, ns: Array) -> Paper:
	var p := Paper.new(kind, 9); p.size_flags_horizontal = SIZE_EXPAND_FILL; var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 1); p.add_child(v); var h := _lab(21, Color("#8c2415"), true); h.text = title; v.add_child(h); for n in ns: v.add_child(n)
	return p

var card_p: PanelContainer
func slip_off() -> void:
	if slip_tw: slip_tw.kill()
	slip_tw = null; slip_p.visible = false
func card(title: String, body: String, opts: Array, cls := "") -> Variant:
	for c in modal_c.get_children(): modal_c.remove_child(c); c.queue_free()
	var dark := "dark" in cls; var ink := CREAM if dark else INK; var p: PanelContainer = PanelContainer.new() if dark else Paper.new("note" if "paper" in cls else "pp", 20)
	if dark: p.add_theme_stylebox_override("panel", sb(Color("#120d0b"), AMBER, 3, 20))
	var w := minf(safe.size.x - 36, 560); card_p = p; p.custom_minimum_size.x = w; var v := VBoxContainer.new(); v.add_theme_constant_override("separation", 10); p.add_child(v)
	var h := _lab(34, RED if not dark else AMBER, true); h.text = title; h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART; h.add_theme_constant_override("line_spacing", -6); v.add_child(h)
	if body != "":
		var r := RichTextLabel.new(); r.bbcode_enabled = true; r.fit_content = true; r.text = body; r.mouse_filter = MOUSE_FILTER_IGNORE; r.add_theme_color_override("default_color", ink); r.add_theme_font_size_override("normal_font_size", int(18 * big)); r.add_theme_font_size_override("bold_font_size", int(18 * big)); r.add_theme_font_override("bold_font", F2); r.add_theme_constant_override("line_separation", 3); v.add_child(r)
	var wt := Wait.new(); var gr: Container = v
	if land and opts.size() > 2: gr = GridContainer.new(); gr.set("columns", 2); gr.add_theme_constant_override("h_separation", 8); v.add_child(gr)
	for o: Dictionary in opts: gr.add_child(btn(o.t, o.get("c", ""), func(): _leave(p); modal.visible = false; wt.done(o.get("v")), o.get("s", ""), o.get("d", false)))
	modal_c.add_child(p); modal_s.scroll_vertical = 0; modal.color.a = 0.35 if "low" in cls else 0.66; modal.visible = true; modal.set_meta("w", wt); modal.set_meta("o", opts); p.modulate.a = 0; var ca := modal.color.a; modal.color.a = 0; var tw := create_tween().set_parallel(); tw.tween_property(modal, "color:a", ca, 0.25); tw.tween_property(p, "modulate:a", 1.0, 0.16); await get_tree().process_frame
	if is_instance_valid(p) and p.is_inside_tree(): p.pivot_offset = p.size / 2; p.scale = Vector2(1.07, 1.07); p.rotation = 0.035; tw = p.create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT); tw.tween_property(p, "scale", Vector2.ONE, 0.32); tw.tween_property(p, "rotation", 0.0, 0.32)
	D.lg("КАРТОЧКА", title + " | " + body + " | кнопки: " + ", ".join(opts.map(func(o: Dictionary) -> String: return o.t)), 1.0 + body.length() / 18.0); var got: Variant = await wt.val(); D.lg("  ВЫБРАЛ", str(got), 1.0); return got

## закрытый лист соскальзывает вниз, пока игра уже идёт дальше
func _leave(p: Control) -> void:
	var at := p.global_position; modal_c.remove_child(p); p.process_mode = PROCESS_MODE_DISABLED; add_child(p); move_child(p, modal.get_index()); p.global_position = at; for c: Control in p.find_children("*", "Control", true, false): c.mouse_filter = MOUSE_FILTER_IGNORE
	p.mouse_filter = MOUSE_FILTER_IGNORE; var t := create_tween().set_parallel(); t.tween_property(p, "position:y", at.y + 160, 0.24).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN); t.tween_property(p, "modulate:a", 0.0, 0.22); t.tween_property(p, "rotation", -0.05, 0.24); t.chain().tween_callback(p.queue_free)
func slip(t: String, x: String) -> void:
	D.lg("записка", t + " | " + x, 1.0); slip_t.text = t; slip_x.text = x; slip_x.visible = x != ""; slip_p.visible = true; if slip_tw: slip_tw.kill()
	slip_tw = null; layout(); var to := slip_p.position; slip_p.position.x = -slip_p.size.x - 20; slip_p.rotation = -0.02; slip_tw = create_tween(); slip_tw.tween_property(slip_p, "position:x", to.x, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT); slip_tw.tween_interval(3.6); slip_tw.tween_property(slip_p, "position:x", -slip_p.size.x - 20, 0.2); slip_tw.tween_callback(func(): slip_p.visible = false)
func chip(t: String, odd: bool) -> void:
	D.lg("  отметка", t); var l := _lab(17, INK if not odd else CREAM, true); l.text = t; l.add_theme_stylebox_override("normal", sb(CREAM if not odd else RED, INK, 2, 5)); chips.add_child(l)
func chips_clr() -> void:
	for c in chips.get_children(): c.queue_free()

func top(st: String, clock: bool, strikes: int, money: int) -> void:
	bar.visible = true; bar_st.text = st; bar_ck.visible = clock; bar_sk.visible = strikes > 0; bar_sk.text = D.t("ВЫГОВОР %d/3") % strikes; bar_mo.text = str(money); layout()

# ---------- крупный план, испуг, двери-занавес
func show_close(tex: Texture2D, frame: int, cols: int, rows: int, p: String) -> void:
	if tex == null: close.visible = false; close_fr.visible = false; return
	if cols * rows > 1: var a := AtlasTexture.new(); var s := tex.get_size() / Vector2(cols, rows); a.atlas = tex; a.region = Rect2(Vector2(frame % cols, frame / cols) * s, s); close.texture = a
	else: close.texture = tex
	pal(close_m, p); close.visible = true; close_fr.visible = true
func show_full(look: String, frame: int) -> void:
	full.visible = look != ""; full_bg.visible = look != ""
	if look == "": return
	var a := AtlasTexture.new(); a.atlas = load("res://people/%s_h.png" % look); a.region = Rect2(frame % 4 * 240, (frame >> 2) * 290, 240, 290); full.texture = a; pal(full_m, "blood")
func set_shut(k: float) -> void: shut = k; ink.visible = k > 0.001; var m: ShaderMaterial = ink.material; m.set_shader_parameter("k", k); m.set_shader_parameter("px", size)
## сцена зарастает штрихом и проступает обратно
func fade(on: bool) -> void:
	if (shut > 0.5) == on: set_shut(1.0 if on else 0.0); return
	Snd.fx("slide", 0.0, -8.0); var t := create_tween(); t.tween_method(set_shut, shut, 1.0 if on else 0.0, 0.42 if on else 0.55).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT); await t.finished

func say_show(n: String, t: String) -> void:
	D.lg("говорит " + n if n != "" else "мысль", t, 0.8 + t.length() / 14.0); say_n.text = n; say_n.visible = n != ""; say_t.text = t; say_t.visible_characters = 0; say_m.modulate.a = 0.0; say_p.visible = true; layout()

func _draw_walk() -> void:
	if bar.visible: walk.draw_rect(Rect2(0, 0, size.x - (dw() if land and desk_p.visible else 0.0), info.position.y + info.size.y + 6 if info.visible else safe.position.y + 56), Color(INK, 0.62))
	if joy_show and pad_h > 0:
		var y := safe.end.y - pad_h; walk.draw_rect(Rect2(0, y, size.x, size.y - y), Color("#17120f")); walk.draw_rect(Rect2(0, y, size.x, 4), AMBER); walk.draw_rect(Rect2(0, y + 8, size.x, 2), BROWN)
		for q in [Vector2(14, y + 24), Vector2(size.x - 14, y + 24), Vector2(14, size.y - 14), Vector2(size.x - 14, size.y - 14)]: walk.draw_circle(q, 4, BROWN); walk.draw_line(q - Vector2(3, 2), q + Vector2(3, 2), INK, 2.0)
		walk.draw_circle(joy_o, 84, Color("#0b0807")); walk.draw_arc(joy_o, 84, 0, TAU, 48, BROWN, 4.0)
	if joy_show:
		walk.draw_arc(joy_o, 58, 0, TAU, 40, Color(CREAM, 0.5 if joy_on else 0.28), 3.0); for i in 8: var v := Vector2.from_angle(i * TAU / 8); walk.draw_line(joy_o + v * 50, joy_o + v * 58, Color(CREAM, 0.4), 2.0)
		walk.draw_circle(joy_o + joy_k * 40, 25, Color(CREAM, 0.85 if joy_on else 0.4)); walk.draw_arc(joy_o + joy_k * 40, 25, 0, TAU, 30, INK, 3.0)
	if act.show: _btn_draw(act_r, act.t, act.s, act.off, CREAM)
	if lamp.show: _btn_draw(lamp_r, lamp.t, lamp.get("s", ""), lamp.off, AMBER)
func _btn_draw(r: Rect2, t: String, s: String, off: bool, c: Color) -> void:
	if t == "": return
	walk.draw_rect(Rect2(r.position + Vector2(4, 5), r.size), Color(0, 0, 0, 0.5)); walk.draw_rect(r, Color("#1d1814") if off else c); walk.draw_rect(r, AMBER if off else INK, false, 3.0); var col := GREEN if off else INK; var fs := int(24 * big); while fs > 13 and head.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > r.size.x - 14: fs -= 1
	var y := r.position.y + r.size.y * (0.46 if s != "" else 0.62); walk.draw_string(head, Vector2(r.position.x, y), t, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, fs, col)
	if s != "": var f2 := int(15 * big); while f2 > 9 and F2.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, f2).x > r.size.x - 12: f2 -= 1
	if s != "": walk.draw_string(F2, Vector2(r.position.x, r.position.y + r.size.y * 0.8), s, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, int(minf(15 * big, 15.0 * (r.size.x - 12) / maxf(1.0, F2.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x))), Color(col, 0.85))
