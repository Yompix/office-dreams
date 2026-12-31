class_name Scares extends RefCounted
## Ночные страшные мелочи: лицо за окном, ладони на инее, шаги за спиной, двойник… Каждая сама ждёт удобной минуты и сама за собой убирает.
## Тексты — S.scares и S.lure (art/story.js). g — игра. Ничего здесь не убивает само, кроме голоса из радио: он уводит пассажира на мороз, если его не догнать.
var g: Node; var q: Array = []; var on := ""; var t := 0.0; var a := {}; var n := 0; var tx: Array = []; var o := {}; var dark := 0.0; var seen := []; var gap := 0.0; var lure := {}; var lt := 0.0; var thing := {}
const NIGHTLY := ["face", "hands", "steps", "turn", "wall", "double", "halt", "under"]

func plan(N: int) -> void:
	drop(); gap = 0.0; q = []; var L: Array = Folk.mix(NIGHTLY.filter(func(k): return not k in seen)); if N == 0: L = L.filter(func(k): return k in ["face", "hands", "steps"])
	if L.size() < 5: seen = []; for k in Folk.mix(NIGHTLY): if not k in L: L.append(k)
	var c: int = [1, 3, 3, 4, 3, 3, 0][N]; for i in c: q.append([(0.5 if N == 0 else 0.1 + (i + randf() * 0.6) * 0.84 / c), L[i]]); seen.append(L[i])
	if N and N < 6: q.append([randf_range(0.36, 0.7), "lure"])
	q.sort_custom(func(x, y): return x[0] < y[0])
## убрать всё со сцены: конец ночи, концовка, выход в меню
func drop() -> void:
	if not a.is_empty(): g.act.erase(a)
	if on == "turn" and o.has("L"): _back()
	if on == "halt": g.w3.halt(0.0, 0.0)
	a = {}; on = ""; o = {}; dark = 0.0; lure = {}; thing = {}; g.duck = 0.0
func say(k: String) -> void: tx = Folk.deal("sc " + k, g.S.scares[k])
func tell() -> void: g.ui.slip(tx[0], tx[1])
func ghost(look: String, x: float, z: float, e := {}) -> void:
	a = {"p": {}, "key": "sc%d" % n, "sd": 6, "look": look, "x": x, "z": z, "pose": "stand", "still": true, "room": "w7", "odd": 0.0, "size": 1.0, "fz": 9}; a.merge(e, true); n += 1; g.act.append(a)
func blink(s := 0.28) -> void: dark = s; Snd.fx("flick"); g.glitch = 0.05
func gone() -> void: g.act.erase(a); a = {}; on = ""
func calm() -> bool: return g.room == "w7" and not g.busy and not g.hunting and g.knock_d.is_empty() and g.line.is_empty() and g.kills.is_empty() and not g.resting and g.focus.is_empty() and lure.is_empty() and g.a3.rnd.is_empty() and g.a3.wave.is_empty()
func hall() -> bool: return Folk_cab() == -1
func Folk_cab() -> int: return g.cab_of(g.X, g.Z)
func empty(x: float, r := 1.5) -> bool: return not g.act.any(func(b): return b.room == "w7" and b.z < 1.4 and absf(b.x - x) < r)
func dir() -> float: return signf(sin(g.yaw)) if absf(sin(g.yaw)) > 0.5 else (1.0 if g.X < 8.0 else -1.0)
func ahead(d: float) -> float: return clampf(g.X + dir() * d, 0.9, 15.0)
func front_win(near := 1.0) -> float: # окно коридора в двух-трёх шагах впереди: его видно на ходу
	var d := signf(sin(g.yaw)) if absf(sin(g.yaw)) > 0.4 else (1.0 if g.X < 8.0 else -1.0); var b := -1.0; var bd := 9.0
	for w: float in [2.4, 4.6, 6.8, 9.0, 11.2, 13.3]: var e: float = (w - g.X) * d; if e > near and e < 4.2 and absf(e - 2.2) < bd: bd = absf(e - 2.2); b = w
	return b
func pier(x: float) -> float: # простенок между окнами
	var b := 5.7; for w: float in [3.5, 5.7, 7.9, 10.1, 12.25]: if absf(w - x) < absf(b - x): b = w
	return b
func can(k: String) -> bool:
	match k:
		"lure": return g.T < 0.86
		"under": return g.G.cab.any(func(c): return not c.lock)
		"turn": return Folk_cab() in range(4) and g.G.cab[Folk_cab()].p.any(func(p): return not p.out) or g.act.any(func(b): return vis(b))
		"wall", "double": var e := ahead(6.0 if k == "wall" else 7.2); return hall() and absf(e - g.X) > 4.8 and empty(e) and absf(sin(g.yaw)) > 0.8
		"face", "hands": return hall() and front_win() > 0.0
		"steps": return hall() and g.moving
	return hall()
func vis(b: Dictionary) -> bool: # этого пассажира сейчас видно
	if b.room != "w7" or b.has("fz") or not b.has("p") or not b.p.has("id"): return false
	var v := Vector2(b.x - g.X, b.z - g.Z); return v.length() < 6.0 and v.length() > 0.9 and absf(wrapf(atan2(v.x, v.y) - g.yaw, -PI, PI)) < 0.5 and g.cab_of(b.x, b.z) == Folk_cab()

func tick(dt: float) -> void:
	dark = maxf(0.0, dark - dt); if not lure.is_empty(): _lure(dt)
	if on != "": t += dt; gap = g.T + 0.05; call("_" + on, dt); return
	if q.is_empty() or g.T < q[0][0] or g.T > 0.96 or g.T < gap or not calm(): return
	for i in q.size():
		if g.T < q[i][0]: return
		if can(q[i][1]): var k: String = q[i][1]; q.remove_at(i); begin(k); return
func begin(k: String) -> void:
	t = 0.0; o = {}
	if k == "lure": call_lure(); return
	on = k; say(k)
	match k:
		"face": outside(front_win(), 0.5); o.s = 0; o.at = 0.0; Snd.fx("tick", 0.2, -6.0)
		"hands": o.x = front_win(); o.v = g.S.scares.hands.find(tx); g.w3.hands_clr(); o.i = 0
		"steps": o.s = 0.0; o.side = 1.0; o.idle = 0.0; g.w3.no_prints(); g.w3.pr_room = "w7"; g.w3.prints.visible = true
		"turn": blink(0.3); o.L = []
		"wall": var e := pier(ahead(6.0)); ghost(Folk.pick(["widow", "f17", "m11", "priest"]), e, 0.36, {"fix": true, "face": PI, "gloom": 0.75}); Snd.fx("tick", 0.0, -4.0)
		"double": var e := ahead(7.2); ghost("me", e, 0.75, {"still": false, "fix": true, "lit": 0.06, "face": -PI / 2 if e > g.X else PI / 2, "act": "ask" if g.S.scares.double.find(tx) == 1 else ""}); o.x0 = g.X; o.e = e; tell()
		"halt": Snd.fx("whistle", 0.0, -10.0); Snd.fx("steam", 0.8, -8.0); g.w3.halt(0.0, 0.0)
		"under":
			if g.S.scares.under.find(tx) == 0 and g.alive().any(func(x): return x.p.req == "lost"): tx = g.S.scares.under[1] # варежку как раз ищут: не путать
			var c := _shelf(); o.seat = World.seat(c.x)[c.y]; o.br = 0.0
## кто-то снаружи, в темноте. k — насколько близко: издали он меньше, а глаза всё равно на высоте твоих
func outside(x: float, k: float) -> void: ghost(Folk.pick(["f17", "widow", "f17", "widow", "vera1"]), x - 0.05 * signf(x - g.X), -0.15, {"flat": 0.12, "fix": true, "face": 0.0, "wide": true, "gloom": 1.0, "eyes": 0.0, "rev": 0.0, "tilt": 0.0}); nearer(k)
func turn_to() -> void: a.face = clampf(atan2(g.X - a.x, g.Z - a.z), -0.5, 0.5) # всем телом повёрнут к тебе
func nearer(k: float) -> void: a.size = k; a.y = 1.57 * (1.0 - k)
## чёрная фигура в поле, видно только глаза. Лампа мигнула — она ближе. Ещё раз — у самого стекла, ладони на инее, голова медленно клонится к плечу
func _face(_dt: float) -> void:
	turn_to()
	var d: float = absf(a.x - g.X); var back: bool = cos(atan2(a.x - g.X, a.z - g.Z) - g.yaw) < 0.2
	if g.room != "w7" or g.busy or g.hunting: gone(); return
	a.eyes = move_toward(a.eyes, 1.0, _dt * 1.4) if fmod(t, 2.9) > 0.13 else 0.0 # моргает
	if o.s == 0 and (t > 2.1 or d < 0.9): o.s = 1; o.at = t; blink(0.24); nearer(0.74); Snd.fx("breath", 0.15, -9.0)
	elif o.s == 1 and (t - o.at > 1.7 or d < 0.8 and t - o.at > 0.5): o.s = 2; o.at = t; blink(0.3); nearer(1.05); at_glass()
	elif o.s == 2:
		a.rev = move_toward(a.rev, 0.85, _dt * 3.0); a.tilt = 0.42 * smoothstep(0.7, 2.6, t - o.at)
		if t - o.at > 4.2 or t - o.at > 1.1 and (d < 0.6 or back): blink(0.35); Snd.fx("tick"); gone(); tell()
func at_glass() -> void: # шлёпнул обеими ладонями
	g.w3.hands_clr(); g.w3.hand_at(a.x - 0.34, 1.42, 5, 1.0); g.w3.hand_at(a.x + 0.3, 1.36, 5, -1.0); Snd.fx("knock", 0.0, -3.0, 0.62); Snd.fx("scare", 0.03, -13.0, 0.85); g.buzz(160)
func _hands(_dt: float) -> void:
	if g.room != "w7" or g.busy or g.hunting: on = ""; return
	var P: Array = [[[-0.17, 0.62, 5], [0.15, 0.66, 5]], [[0.05, 0.64, 6]], [[-0.1, 0.78, 5], [0.06, 0.62, 5], [-0.06, 0.45, 5], [0.04, 0.3, 5]]][maxi(0, o.v)]
	if o.i < P.size() and t > 0.5 + o.i * 0.9: var h: Array = P[o.i]; g.w3.hand_at(o.x + h[0], 1.0 + h[1], h[2], 1.0 if o.i % 2 else -1.0); o.i += 1; Snd.fx("pea", 0.0, -2.0, 0.7)
	elif t > 1.0 + P.size() * 0.9: on = ""; tell(); Snd.fx("breath")
func _steps(dt: float) -> void:
	o.idle = 0.0 if g.moving else o.idle + dt; o.s += dt; var last: bool = o.idle > 0.55 or t > 7.0; if g.room != "w7" or g.busy: on = ""; return
	if o.s < 0.44 and not last: return
	o.s = 0.0; o.side = -o.side; var b := 0.55 if last else 1.0; var x: float = g.X - sin(g.yaw) * b + cos(g.yaw) * 0.09 * o.side; var z: float = clampf(g.Z - cos(g.yaw) * b - sin(g.yaw) * 0.09 * o.side, 0.2, 1.3); if hall(): g.w3._print(x, z, g.yaw, "wet"); Snd.fx("step", 0.0, 3.0, 0.78)
	if last: on = ""; Snd.fx("breath", 0.5); g.buzz(80); tell()
func _turn(_dt: float) -> void:
	if g.busy or g.hunting: _back(); dark = 0.0; on = ""; return # заговорил или началась охота: лица сразу на место
	if t > 0.24 and o.L.is_empty():
		o.keep = g.w3.figs.values().map(func(f): return [f.bm, f.hm]) # рисунки остаются в памяти: вернуться к ним можно без заминки
		for b in g.act: if b.room == "w7" and not b.has("fz") and not b.has("lurk"): o.L.append([b, b.key, b.look, b.get("still", false), b.get("odd", 0.0)]); b.key = "tw" + str(b.key); b.look = "me"; b.still = true; b.wide = tx == g.S.scares.turn[-1]; b.odd = 0.0
		Snd.fx("scare", 0.05, -17.0); g.buzz(140)
	elif t > 1.45 and dark <= 0.0 and not o.has("b"): o.b = 1; blink(0.22)
	elif t > 1.55 and o.has("b"): _back(); on = ""; tell()
func _back() -> void: for r in o.L: r[0].key = r[1]; r[0].look = r[2]; r[0].erase("wide"); if not r[0].get("hunt", false): r[0].still = r[3]; r[0].odd = r[4]
func _wall(_dt: float) -> void:
	var d := Vector2(a.x - g.X, a.z - g.Z).length(); if fmod(t, 3.2) < _dt and d < 6.0: Snd.fx("tick", 0.0, -6.0)
	if d < 1.45 or t > 40.0 or g.hunting or g.room != "w7": var near: bool = g.room == "w7" and d < 1.6; blink(0.35); Snd.fx("breath", 0.2); g.buzz(100); gone(); if near: tell()
func _double(_dt: float) -> void:
	var was: float = a.x; a.x = clampf(o.e - (g.X - o.x0), 0.6, 15.3); a.z = lerpf(a.z, clampf(g.Z, 0.45, 1.05), 0.2); a.moving = absf(a.x - was) > 0.0005; a.dist = a.get("dist", 0.0) + absf(a.x - was)
	var d := absf(a.x - g.X)
	if d >= 3.0 and t < 18.0 and not g.hunting and not g.busy and g.room == "w7" and hall(): return
	if d < 3.0: Snd.fx("scare", 0.1, -15.0); g.buzz(200)
	blink(0.4); gone()
## мимо окон медленно проходит полный людей перрон
func _halt(_dt: float) -> void:
	o.rt = o.get("rt", 0.0) + g.get_process_delta_time(); var q: float = o.rt; var k := smoothstep(0.0, 1.2, q) * (1.0 - smoothstep(9.0, 10.4, q)); g.w3.halt(k, q * 0.8, smoothstep(2.4, 4.0, q), smoothstep(5.6, 7.2, q)) # своё время: ни разговор, ни отдых у печки полустанок не ускорят
	if q > 2.2 and not o.has("s"): o.s = 1; tell()
	if q > 7.6 and not o.has("n"): # все склонили головы, лампа мигнула, и один уже у твоего окна
		o.n = 1; var x := front_win(0.45); if x > 0.0 and hall() and not g.busy and not g.hunting and g.room == "w7": blink(0.3); outside(x, 1.05); a.eyes = 1.0; a.rev = 0.85; a.tilt = 0.42; turn_to(); at_glass()
	if not a.is_empty() and (q > 9.7 or g.busy or g.hunting or g.room != "w7"): g.act.erase(a); a = {}; blink(0.3); Snd.fx("tick")
	if q > 10.5: g.w3.halt(0.0, 0.0); on = ""
func _shelf() -> Vector2i: # где под полкой дышат: лучше под пустой
	var L := []; for i in 4: if not g.G.cab[i].lock: for s in 2: if not g.G.cab[i].p.any(func(p): return p.seat == s): L.append(Vector2i(i, s))
	return Folk.pick(L) if L.size() else Vector2i(randi() % 4, randi() % 2)
func _under(dt: float) -> void:
	var d := Vector2(o.seat.x - g.X, o.seat.y - g.Z).length(); o.br -= dt; if o.br <= 0.0 and g.room == "w7" and d < 4.0 and not g.busy: o.br = 2.6; Snd.fx("breath", 0.0, 2.0 - d * 3.0, 0.8)
	if t > 75.0 or g.T > 0.95: on = ""
func spot() -> Dictionary: return {"id": "under", "x": o.seat.x, "z": o.seat.y, "y": 0.35, "r": 1.5, "pri": -0.2, "t": D.t("Заглянуть под полку"), "s": D.t("там кто-то дышит"), "go": _look_under} if on == "under" and o.has("seat") else {}
func _look_under() -> void: # присел, заглянул, встал; что лежит — видно: варежка, ботинок или ничего
	var my: int = g.run; on = ""; var s: Vector2 = o.seat; var c: float = 5.0 + 2.0 * floorf((s.x - 5.0) / 2.0) + 1.0; var d := signf(s.x - c); var v: int = g.S.scares.under.find(tx); var ix := c + d * 0.47
	if v in [0, 1]: thing = {"t": ["mitt", "boot"][v], "x": ix, "z": s.y - 0.05, "y": 0.05, "ya": -d * PI / 2 + (0.5 if v == 0 else 0.85)}
	var at := Vector3(ix, 0.1, s.y - 0.05); await g.face(c - d * 0.22, s.y - 0.12, Vector3(ix, 0.95, at.z), 0.4)
	if my != g.run: return
	Snd.fx("paper", 0.1, -8.0); await _bend(1.1, atan2(at.y - 0.5, 0.69) * 0.86, 0.55)
	if my != g.run: return
	Snd.fx("breath"); await g.wait_s(0.9)
	if my != g.run: return
	tell(); await g.wait_s(2.2)
	if my != g.run: return
	if v == 2: Snd.fx("breath", 0.0, 5.0, 0.75); g.buzz(60)
	await _bend(0.0, -0.08, 0.6)
	if my == g.run and v == 1: Snd.fx("tick", 0.4); g.buzz(60)
func _bend(k: float, p: float, s: float) -> void: var y0: float = g.duck; var p0: float = g.pitch; var tw: Tween = g.create_tween(); tw.tween_method(func(q: float): g.duck = lerpf(y0, k, q); g.pitch = lerpf(p0, p, q), 0.0, 1.0, s).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT); await tw.finished

## голос из радио зовёт пассажира к двери: догонишь — опомнится, нет — выйдет на ходу
func call_lure() -> void:
	var L: Array = g.humans().filter(func(x): return not x.c.lock and not x.p.out and x.p.req == ""); if L.is_empty(): return
	var far := L.filter(func(x): var w: Dictionary = g.act_of(x.p); return not w.is_empty() and Vector2(w.x - g.X, w.z - g.Z).length() > 3.4); var x: Dictionary = Folk.pick(far if far.size() else L); var b: Dictionary = g.act_of(x.p); if b.is_empty(): return
	lure = b; lt = -2.6; Snd.fx("radio"); g.say(D.t("Радио"), Folk.deal("lure", g.S.lure))
func _lure(dt: float) -> void:
	var p: Dictionary = lure.p; var nm: String = p.name.split(" ")[0]
	if g.act_of(p).is_empty(): lure = {}; return
	if lt < 0.0:
		lt += dt; if lt < 0.0: return
		if lure.cab >= 0 and g.G.cab[lure.cab].lock or g.hunting or g.talk_p.get("id", -1) == p.id: lure = {}; return # успели запереть или заговорить: никуда не идёт
		lt = 0.0; g.get_up(lure, 14.6, 0.42); lure.spot = 14.6; lure.back = 9.0; lure.going = false; lure.erase("gt"); lure.lit = 0.14; g.ui.slip(D.t("ГОЛОС ИЗ РАДИО"), D.t("%s встаёт и идёт к двери в конце вагона, справа от печки. Догони, пока не поздно!") % nm); g.buzz(200); return
	lure.gt = lure.get("gt", 0.0) + dt
	if lure.gt > 1.4 and g.room == "w7" and Vector2(lure.x - g.X, lure.z - g.Z).length() < 1.5 or g.talk_p.get("id", -1) == p.id:
		lure.back = 0.0; lure.way = []; lure.erase("lit"); lure = {}; g.G.mercy += 0.25; Snd.fx("breath"); g.ui.slip(D.t("ОЧНУЛСЯ") if p.g == "m" else D.t("ОЧНУЛАСЬ"), D.t("%s трёт глаза и не помнит, как сюда попал.") % nm if p.g == "m" else D.t("%s трёт глаза и не помнит, как сюда попала.") % nm); return
	if not lure.way.is_empty() or g.busy: return
	var w := int(lt / 4.0); lt += dt; if int(lt / 4.0) != w: Snd.fx("lock", 0.0, 0.0 if g.room == "w7" else -9.0)
	if lt > 15.0: lure = {}; g.drop(p); g.G.stat.killed.append(p); g.G.died += 1; Snd.fx("door"); Snd.fx("wind", 0.2); g.buzz(300); g.ui.slip(D.t("ДВЕРЬ ХЛОПНУЛА"), D.t("%s: место пустое, на полу снег. Радио молчит.") % p.name)
