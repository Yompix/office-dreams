class_name Act3 extends RefCounted
## Третье действие: Нора в вагоне, комендант Зюдпорта, обход доктора, причал и осада последней ночи. g — игра, S — тексты (art/act3.js).
const SEA := 42.0 # сколько очков нужно, чтобы стекло запотело
const ROPE := [[4.8, 6.3], [9.9, 6.4], [3.0, 6.6], [1.9, 6.35], [6.1, 6.6], [8.65, 6.5]] # места за верёвкой оцепления
const GATE := Vector2(7.35, 5.1)
const POST := {"door": [15.25, 0.75, 1.4], "stove": [2.35, 1.5, 0.95], "light": [4.85, 1.45, 1.42], "people": [9.0, 0.75, 1.3]}
const HELP := {"door": [14.7, 0.9], "stove": [1.35, 0.72], "light": [5.8, 0.66], "people": [10.2, 0.7]}
const MINE := {"door": 13.2, "stove": 2.62, "light": 4.35, "people": 8.7} # где в это время стоит проводник
## осада: минуты ночи и сколько секунд на пост; четвёртая и восьмая идут сразу за соседней
const TM := [0.095, 0.214, 0.333, 0.345, 0.5, 0.62, 0.8, 0.812]
const SEC := [26.0, 26.0, 24.0, 24.0, 22.0, 20.0, 18.0, 20.0]
const ACT := {"singer": "show", "clerk": "give", "photog": "show", "major": "give", "lightman": "show", "switcher": "show", "strongman": "none", "prof": "show", "ebba": "none", "beekeeper": "none"} # остальные просто помогают речи рукой
var g: Node; var S: Dictionary; var rnd := {}; var wave := {}; var pend := []; var things := []; var used := {}; var extra := []; var tt := 0.0; var gap := 0.0; var ord := []; var sq := 0; var called := 0; var held := []
func reset() -> void: S = g.S; things = []; rnd = {}; wave = {}; pend = []; used = {}; held = []; tt = 0.0; gap = 0.0; sq = 0
func key(k: String) -> Dictionary: # кто из вагона под этим ключом
	for x in g.alive(): if x.p.get("key", "") == k: return x
	return {}
func locl(k: String) -> Dictionary:
	for a in g.act: if a.p.get("key", "") == k and a.p.get("st", "") == "loc": return a
	return {}
func vo(id: String, gen: String) -> Dictionary: return {"g": gen, "pitch": 0.98, "id": id}

# ================= НОРА В ВАГОНЕ =================
func nora() -> Dictionary:
	var v := Folk.story("vera7", 4); v.name = D.t("Нора"); return g.man(v, 4.38, 2.42, {"gleb": true, "nora": true, "room": "w7", "key": "nora", "face": PI, "fix": true})
func own(k: String, N: int) -> Dictionary: # кого довёз: точно свой, без странностей
	var p := Folk.story(k, N); if not p.kind: p.rider = false; p.signs = S.cast[k].get("signs", {}).duplicate(); p.signs.erase("breath"); p.talk = [S.quay.me[k], S.veraN[absi(hash(k)) % S.veraN.size()]] if N == 6 and S.quay.me.has(k) else S.cast[k].get("talk", [])
	return p
func line_of(t: String) -> String: return S.final.mirror[int(t.substr(1))] if t.begins_with("@") else t
func nora_first(p: Dictionary) -> void:
	var my: int = g.run; var N: int = g.G.night; g.G.nora = N
	for t: String in S.nora[str(N)].first:
		await g.say(p, line_of(t), true)
		if my != g.run: return
func nora_talk(a: Dictionary) -> void:
	var my: int = g.run; var N: int = g.G.night; var L: Dictionary = S.nora[str(N)]; g.look_at_p(a); g.ui.clr()
	if g.G.nora != N:
		await nora_first(a.p); if my != g.run: return
	if not a.has("said"): a.said = {}
	var done := {}
	while true:
		var q := []; for k: String in ["self", "robin", "road", "riders"]: q.append([k, S.nora.ask[k], "", ""])
		var v: String = await g.topics(q, done); if my != g.run or v == "": return
		done[v] = 1; var i: int = a.said.get(v, 0); a.said[v] = i + 1; g.ui.clr(); await g.say(a.p, L[v][i % L[v].size()], true)
		if my != g.run: return
## не подошёл к ней за ночь — под утро подойдёт сама: без этих слов концовка непонятна
func nora_must() -> void:
	if g.G.night < 4 or g.G.night > 5 or g.G.nora == g.G.night: return
	g.act = g.act.filter(func(q): return not q.has("nora")); var my: int = g.run; var a := nora(); a.x = 4.0; a.z = 0.8; g.X = 5.6; g.Z = 0.75; g.act.append(a); g.on = false; await g.ui.fade(true); if my != g.run: return
	g.cut = true; g.look_at_p(a); await g.ui.fade(false); if my != g.run: return
	await nora_first(a.p)

# ================= ЗЮДПОРТ =================
func locals() -> void: # за верёвкой: те, кого довёз, а кого не хватает — горожане
	var L: Array = by_order(); L = L.filter(func(k): return k != "ebba"); var i := 0
	for k: String in L.slice(0, 4): put(own(k, 5), i); i += 1
	if g.G.home.has("bride") and locl("bride").is_empty(): put(own("bride", 5), i); i += 1
	if g.G.home.has("tolik") and locl("tolik").is_empty(): put(own("tolik", 5), i); i += 1
	while i < ROPE.size(): put(Folk.random("H", g.G), i); i += 1
	var c: Dictionary = S.staal; g.act.append(g.man({"key": "staal", "look": c.look, "name": c.name, "g": "f", "id": "staal", "sd": 44, "rider": false, "st": "loc", "seen": true}, GATE.x, GATE.y - 0.15, {"room": "perron", "face": PI, "puff": false, "tracks": false}))
func put(p: Dictionary, i: int) -> void:
	if i >= ROPE.size(): return
	p.st = "loc"; p.seen = true; g.act.append(g.man(p, ROPE[i][0], ROPE[i][1], {"room": "perron", "face": PI, "puff": false, "tracks": false}))
func by_order() -> Array:
	var L: Array = g.G.home.keys().filter(func(k): return S.cast.has(k)); var A: Array = ["major", "nina", "tolik", "prof", "singer", "clerk"].filter(func(k): return L.has(k)); for k in L: if not A.has(k): A.append(k)
	return A
func breath(clear: bool) -> void: # крупно своё стекло: пар держится миг или ложится
	var t0: float = g.tick_t; Snd.fx("breath"); g.zoom = func(): var k: float = (g.tick_t - t0) / 2.4; g.ui.show_close(load("res://still/mirror%d.png" % ((1 if k > 0.15 and k < 0.35 else 0) if clear else 2 if k > 0.25 else 0)), 0, 1, 1, "port")
func staal() -> void:
	var my: int = g.run; var a := locl("staal"); var p: Dictionary = a.p; var c: Dictionary = S.staal; var G: Dictionary = g.G; await g.ui.fade(true); if my != g.run: return
	g.X = 7.2; g.Z = 3.5; g.yaw = 0.0; g.cut = true; g.look_at_p(a); g.ui.clr(); await g.ui.fade(false); if my != g.run: return
	await g.say(p, c.hi[0], true); if my != g.run: return
	await g._hand_over(a, "hp", "p", true); if my != g.run: return
	await g.say(p, c.hi[1], true); if my != g.run: return
	await g._hand_over(a, "hp", "p", false); if my != g.run: return
	await g.say(p, c.hi[2], true); if my != g.run: return
	if G.strikes > 1 and G.tea < 1: G.tea = 1; g.ui.slip(D.t("ТЕРМОС"), D.t("Густав сунул его тебе за пазуху. Ещё горячий.")) # с двумя выговорами честный выдох может снять с поезда: выход есть всегда
	var n: int = G.home.size(); var w: Wait = Wait.new(); g.ui.clr(); g.ui.add(g.ui.note(D.t("Комендант ждёт. От твоего дыхания стекло не запотеет.")))
	g.ui.add(g.ui.grid([g.ui.btn(D.t("Дыхнуть честно"), "go", func(): w.done(1), D.t("за тебя поручатся: %d") % n if n > 2 else D.t("мало людей, будет выговор") if G.strikes < 2 else D.t("третий выговор, снимут с поезда"), false, "glass"), g.ui.btn(D.t("Пар из термоса"), "", func(): w.done(2), D.t("минус чай, пустят троих") if G.tea else D.t("чая нет"), G.tea < 1, "tea")]))
	var v: int = await w.val(); if my != g.run: return
	g.ui.clr(); G.glass = v; breath(v == 1); await g.wait_s(2.6); if my != g.run: return
	if v == 2:
		G.tea -= 1; await g.say(p, c.fog, true); if my != g.run: return
		g.zoom = Callable(); g.walk_view(); return
	await g.say(p, c.clear, true); if my != g.run: return
	g.zoom = Callable(); var L: Array = by_order().slice(0, 4)
	for k: String in L: # выходят к верёвке по одному
		var q := locl(k); if q.is_empty(): continue
		g.X = q.x + 0.1; g.Z = 4.6; g.look_at_p(q); q.act = "show"; await g.say(q.p, c.paid if k == "tolik" and G.tim else c.by.get(k, c.any), true); if my != g.run: return
		q.act = ""
	if L.is_empty():
		var v7 := Folk.story("vera7", 4); v7.st = "loc"; var q: Dictionary = g.man(v7, 5.9, 4.3, {"room": "perron", "face": 1.2, "puff": false}); g.act.append(q); g.X = 6.9; g.Z = 3.4; g.look_at_p(q); await g.say(v7, c.nora, true); if my != g.run: return
		q.p.st = "in"; g.send(q, 2, 0.5)
	g.X = 7.2; g.Z = 3.5; g.look_at_p(a); await g.say(p, c.many if n > 2 else c.few, true); if my != g.run: return
	if n > 2: G.mercy += 1
	else: g.strike(D.t("стекло чистое, поручителей мало."))
	g.walk_view()
## встречи у верёвки: Эбба и Тим, Эмиль и Линнея
func reunion(a: Dictionary) -> void:
	var my: int = g.run; var k: String = a.p.get("key", ""); var o := locl({"ebba": "tolik", "groom": "bride"}.get(k, "-")); if o.is_empty() or a.p.has("met2"): return
	a.p.met2 = 1; await g.say(a.p, a.p.greet, true); if my != g.run: return
	var x: float = g.X; var z: float = g.Z; g.X = o.x; g.Z = 4.7; g.look_at_p(o)
	await g.say(o.p, S.fin.sea_tim[1] if k == "ebba" else S.meet.bride, true); if my != g.run: return
	o.act = ""; g.X = x; g.Z = z; g.look_at_p(a); await g.say(a.p, S.fin.sea_mum[1] if k == "ebba" else S.meet.groom, true); if my != g.run: return
	if k == "groom":
		g.X = o.x; g.Z = 4.7; g.look_at_p(o); await g.say(o.p, S.meet.bride2, true); if my != g.run: return
		g.X = x; g.Z = z; g.look_at_p(a)
	else: g.G.timTruth = 3
	g.G.mercy += 1; a.p.merge(S.met[k], true) # нашли друг друга: больше не ищут
func late() -> bool: return g.sv.is_empty() or g.sv.over # стоянка кончилась, пока он говорил
## поручитель: слова пассажира, потом ответ из-за верёвки. true — странность
func vouch(p: Dictionary, a: Dictionary) -> bool:
	if not p.has("vouch") or not p.vouch is Array: var bad := Folk.r0(p) and randf() < 0.75; p.vouch = Folk.deal("vouchR" if bad else "vouchH", S.vouchR if bad else S.vouchH); p.vodd = bad
	var my: int = g.run; var V: Array = p.vouch; var odd: bool = p.get("vodd", p.get("key", "") in ["doctor", "groom"]); await g.say(p, V[0], true); if my != g.run or late(): return odd
	var gen: String = str(V[2]).left(1) if V.size() > 2 else "m"; var L: Array = g.act.filter(func(q): return q.p.get("st", "") == "loc" and q.p.get("key", "") != "staal" and q.p.g == gen and not q.p.has("key"))
	if V[1] == "":
		Snd.fx("wind"); await g.wait_s(1.0); if my != g.run or late(): return true
		await g.say("", D.t("За верёвкой никто не отзывается."), true); return true
	if L.size(): var q: Dictionary = L[0]; var x: float = g.X; var z: float = g.Z; g.X = q.x; g.Z = 4.7; g.look_at_p(q); q.act = "show"; var nm: String = q.p.name; q.p.name = D.t("Из-за верёвки"); await g.say(q.p, Folk.fem(V[1], p.g), true, vo(V[2] if V.size() > 2 else Folk.voice(q.p).id, q.p.g)); q.p.name = nm; q.act = ""; g.X = x; g.Z = z; if my == g.run: g.look_at_p(a)
	else: await g.say(D.t("Из-за верёвки"), Folk.fem(V[1], p.g), true, vo(V[2] if V.size() > 2 else gen + "2", gen))
	return odd

# ================= НОЧЬ В ЗЮДПОРТЕ =================
func plan(N: int, ev: Array) -> void:
	if N == 5: ev.append([0.571, "patrol"]); ev.append([randf_range(0.3, 0.36), "round"]); ev.append([0.955, "emil"])
	if N == 6: order(); for i in TM.size(): ev.append([TM[i], "wave%d" % i])
	if N == 6: ev.append([0.955, "last"])
## первая и последняя волны на своих местах, остальные каждую ночь идут в другом порядке, но не на один пост дважды подряд
func order() -> void:
	for n in 40:
		ord = [0] + Folk.mix(range(1, S.waves.size() - 1)) + [S.waves.size() - 1]; var ok := true
		for i in ord.size() - 1: if S.waves[ord[i]].post == S.waves[ord[i + 1]].post: ok = false
		if ok: return
func ready() -> bool: return not g.busy and not g.hunting and g.kills.is_empty() and g.knock_d.is_empty() and g.room == "w7" and rnd.is_empty() and wave.is_empty() and g.talk_p.is_empty() and g.sc.lure.is_empty()
func event(e: String) -> void: pend.append(e)
func tick(dt: float) -> void:
	if g.room != "w7": things = [] # замок снял, когда проходил сам
	gap = maxf(0.0, gap - dt)
	if pend.size() and ready() and gap <= 0.0:
		var e: String = pend.pop_front()
		if e == "patrol": patrol()
		elif e == "round": round_go()
		elif e == "emil": emil()
		elif e == "last": g.use({"go": last})
		elif e.begins_with("wave"):
			sq = int(e.substr(4)); if S.waves[ord[sq]].post != "people" or g.humans().any(func(x): return not x.c.lock): begin(ord[sq], SEC[sq]) # некого выманивать — волны нет
	if g.busy: return
	if not rnd.is_empty():
		rnd.left -= dt; rnd.v.puff = false; var q: Dictionary = rnd.a; if q.way.is_empty(): q.fix = true; q.face = lerp_angle(q.get("face", 0.0), atan2(rnd.v.x - q.x, rnd.v.z - q.z), minf(1.0, dt * 5.0)); q.act = "claw"
		if rnd.left <= 0.0: var o := rnd; round_end(); g.kills.append([o.p, o.v.p, o.i])
	if not wave.is_empty(): wave_tick(dt)
func patrol() -> void:
	if g.T > 0.9: return
	g.knock_d = {"r": false, "n": 1, "till": minf(g.T + 0.2, 0.94), "p": {}, "patrol": 1}; Snd.fx("knock"); g.buzz(70); g.ui.slip(D.t("СТУЧАТ"), D.t("Дверь в конце вагона, справа. Сколько раз стучали?"))
func patrol_open() -> void:
	var my: int = g.run; Snd.fx("door"); await g.say(D.t("За дверью"), S.patrol, true, vo("door", "m")); if my != g.run: return
	await g.gain("batt")
func emil() -> void:
	var x := key("groom"); if x.is_empty() or x.c.lock: return
	var a: Dictionary = g.act_of(x.p); if a.is_empty(): return
	if not x.p.out: g.get_up(a, 9.0, 0.42); a.back = 9.0
	g.say(x.p, x.p.get("late", S.emil))
func ebba(a: Dictionary) -> void:
	var my: int = g.run; var p: Dictionary = a.p; p.ask = 0; g.ui.clr(); await g.say(p, S.ebba.ask, true); if my != g.run: return
	var w: Wait = Wait.new(); g.ui.clr(); g.ui.add(g.ui.grid([g.ui.btn(S.ebba.b[0], "", func(): w.done(1), "", false, "talk"), g.ui.btn(S.ebba.b[1], "", func(): w.done(2), "", false, "talk")])); var v: int = await w.val(); if my != g.run: return
	g.ui.clr(); g.G.timTruth = v; if v == 1: g.G.mercy += 1
	await g.say(p, S.ebba.truth if v == 1 else S.ebba.lie, true)
## доктор встаёт над соседом и считает его вдохи. Не остановить — сосед не проснётся
func round_go() -> void:
	var d := key("doctor"); if d.is_empty(): jump(); return
	if d.c.lock: return
	var a: Dictionary = g.act_of(d.p); var L: Array = g.humans().filter(func(x): return not x.p.out and not x.c.lock and x.p != d.p); var N: Array = L.filter(func(x): return x.c == d.c); if N.size(): L = N
	if L.is_empty() or a.is_empty(): return
	var x: Dictionary = L[0]; var v: Dictionary = g.act_of(x.p); g.get_up(a, 6.0 + x.i * 2, 2.0); a.back = 9.0; a.cabwas = a.cab; rnd = {"a": a, "p": d.p, "v": v, "i": x.i, "left": 30.0 * (1.6 if D.cfg.slow else 1.0)}; a.round = 1
	g.ui.slip(S.round.slip[0], S.round.slip[1] % (x.i + 1)); g.buzz(150); Snd.fx("breath", 0.4); g.say(d.p, S.round.say)
## не пустил доктора на перроне: он запрыгнул на подножку и сам нашёл себе место; обход чуть позже
func jump() -> void:
	var L: Array = g.G.stat.left.filter(func(q): return q.get("key", "") == "doctor" and not q.has("jump")); if L.is_empty(): return
	var p: Dictionary = L[0]; p.jump = 1; p.done = {}; if g.board(p) < 0: return
	g.G.stat.left.erase(p); var a: Dictionary = g.act_of(p); a.x = 0.7 if g.X > 9.0 else 15.3; a.z = 0.75; a.pose = "stand"; a.sitk = 0.0; p.out = true; a.going = true; g.go_seat(a)
	Snd.fx("door"); Snd.fx("wind"); g.buzz(150); g.ui.slip(S.round.jump[0], S.round.jump[1]); g.ev.append([g.T + 0.07, "round"]); g.ev.sort_custom(func(m, n): return m[0] < n[0])
func round_end() -> void: var a: Dictionary = rnd.a; rnd.v.puff = true; a.act = ""; a.fix = false; a.erase("round"); a.back = g.T; rnd = {}
func round_stop() -> void:
	var my: int = g.run; var r := rnd; if r.is_empty(): return
	var a: Dictionary = r.a; var G: Dictionary = g.G; g.look_at_p(a); g.hush(); var w: Wait = Wait.new(); g.ui.clr(); g.ui.add(g.ui.grid([g.ui.btn(S.round.b[0], "", func(): w.done(1), S.round.bs[0] if G.batt else D.t("фонарь сел"), G.batt < 1, "eye"), g.ui.btn(S.round.b[1], "", func(): w.done(2), S.round.bs[1], false, "hands")])); var v: int = await w.val(); if my != g.run: return
	g.ui.clr(); a.act = ""; var f0: float = a.get("face", 0.0); var df := wrapf(atan2(g.X - a.x, g.Z - a.z) - f0, -PI, PI); var tw := g.create_tween(); tw.tween_method(func(k: float): a.face = f0 + df * k, 0.0, 1.0, 0.4).set_trans(Tween.TRANS_SINE) # оборачивается: и свет, и слова — в лицо, а не в затылок
	if v == 1:
		G.batt -= 1; Snd.fx("click"); g.aim_l = true; await g.wait_s(0.3); if my != g.run: return
		a.act = "shield"; await g.wait_s(1.2); g.aim_l = false; if my != g.run: return
		Snd.fx("bad")
	else:
		G.heat = maxf(0.05, G.heat - 0.6); Snd.fx("breath"); await g.say(a.p, S.round.me, true); if my != g.run: return
		a.act = ""
	G.mercy += 0.5; round_end(); g.ui.slip(D.t("ОБХОД ОКОНЧЕН"), D.t("%s дышит. Доктор возвращается на место.") % r.v.p.name.split(" ")[0])

# ================= ПРИЧАЛ =================
func quay() -> Array: # свои, пара безымянных, которых тоже довёз, и двое чужих
	reset(); extra = []; called = 0; boat = []; var G: Dictionary = g.G; if G.timTruth == 3 and G.home.has("tolik"): G.home["ebba"] = 1 # нашли друг друга, на причале стоят вдвоём
	var L: Array = by_order().filter(func(k): return k != "ebba" or G.timTruth != 1)
	var o := []; for k: String in L: var p := own(k, 6); p.st = "wait"; p.seen = true; if o.size() < 8: o.append(p)
	elif G.glass != 2: extra.append(p)
	for i in clampi(int(G.saved) - G.home.size(), 0, 2 if G.glass != 2 else maxi(0, 3 - o.size())): var p := Folk.random("H", G); p.st = "wait"; o.append(p)
	nobody = o.is_empty()
	for i in 2: var p := Folk.random("R", G); p.signs["breath"] = 1; p.st = "wait"; o.append(p)
	var K: Array = o.filter(func(p): return p.has("key") and p.key != "tolik"); if K.size() > 1: var k: Dictionary = Folk.pick(K); var t: Dictionary = o[-1]; t.name = k.name; t.look = k.look; t.g = k.g; t.tw = 1 # двойник: то же лицо и имя, а пара изо рта нет
	return Folk.mix(o)
var boat := []; var nobody := false
func full3() -> bool: return g.G.glass == 2 and aboard() >= 3 # выпустили по термосу: Стааль отпустила только троих
func aboard() -> int: return g.humans().size() + extra.size()
func call_in(a: Dictionary) -> void:
	var my: int = g.run; var p: Dictionary = a.p; g.look_at_p(a); var r := Folk.r0(p); var no: bool = not r and full3(); var t: String = S.quay.twin if p.has("tw") else Folk.deal("quayR", S.quay.stranger) if r else S.quay.full if no else S.quay.hi.get(p.key, S.quay.know) if p.has("key") else S.quay.anon
	await g.say(p, t); if my != g.run: return
	a.act = ""; if no: p.st = "out"; p.final = true; boat.append(p.get("key", "")); return # сам доберётся, никто его не бросил
	if r: g.G.stat["let"] = 1 # впустил чужого
	p.st = "in"; p.req = ""; var ok := false
	for c in g.G.cab: if c.p.size() < 2: p.seat = 1 if c.p.any(func(x): return x.seat == 0) else 0; c.p.append(p); ok = true; break
	if not ok: extra.append(p)
	g.hush(); g.send(a, 2, 0.5); g.ui.slip(S.quay["in"][0], S.quay["in"][1] % (aboard() + (g.riders().size())))
func ours_left() -> bool: return not full3() and g.act.any(func(a): return a.p.st == "wait" and not Folk.r0(a.p))

# ================= ПОСЛЕДНЯЯ НОЧЬ =================
## коридор свободен: помощники из ресторана ушли, Густав у себя; clean — и остальные на местах
func tidy(clean := false) -> void:
	for a in g.act.duplicate():
		if a.has("helper"): g.act.erase(a)
		elif a.has("nora"): a.x = 4.38; a.z = 2.42; a.face = PI; a.fix = true; a.act = ""; a.pose = "stand"
		elif a.key == "gleb": a.x = 3.12; a.z = 1.05; a.fix = false; a.act = ""; a.erase("face")
		elif clean and a.has("cab") and a.pose != "sit": g.sit_down(a); a.fix = false; a.act = ""; a.leave = 0
func begin(i: int, sec := 26.0) -> void:
	if g.act.any(func(a): return a.has("helper")): g.sc.drop(); g.sc.dark = 0.45; Snd.fx("flick") # помощник уходит к себе в темноте, а не пропадает на глазах
	tidy(); things = []; var n := 0; var seen := {}; var w: Dictionary = S.waves[i]; wave = w.duplicate(); wave.i = i; wave.left = sec * (1.6 if D.cfg.slow else 1.0); wave.all = wave.left; tt = 0.0; Snd.music("hunt"); g.buzz(250); Snd.fx("flick"); g.ui.slip(w.slip[0], w.slip[1]); var dk: float = g.sc.dark; g.sc.drop(); g.sc.dark = dk
	if w.say != "": g.say(D.t("Попутчик") if w.look == "insurer" and not "insurer" in g.G.guests else w.name, w.say, false, {"g": w.g, "pitch": 0.74 if w.voice == "radio" else 0.95, "id": w.voice, "odd": w.voice != "radio"})
	match w.post:
		"stove":
			g.sc.dark = 0.3; ghost(w.look, 2.35, 0.4, 0.2)
			for a in g.act: if a.key == "gleb": a.x = 1.25; a.z = 1.05; a.face = 1.2; a.fix = true # отскочил от чужого к стенке: не закрывает его
		"light":
			g.dim = true; g.G.dark = 1; if w.voice != "": ghost(w.look, 6.3, 0.42, -PI / 2)
			else:
				wave.more = []
				for x: float in [2.4, 4.6, 6.8, 9.0, 11.2, 13.3]: g.sc.ghost("me", x, -0.055, {"flat": 0.07, "fix": true, "face": 0.0, "odd": 0.4, "y": 0.02, "lit": 0.5}); wave.more.append(g.sc.a); g.sc.a = {}
		"door": ghost(w.look, 15.94, 0.98, -PI / 2, 0.8); wave.gh.flat = 0.07
		"people": for x in g.humans(): if not x.c.lock and not x.p.out: var a: Dictionary = g.act_of(x.p); if not a.is_empty(): _rise(a, 10.9 + n * 0.5, 0.85 if n % 2 else 0.5, 0.9 * seen.get(x.i, 0)); seen[x.i] = 1; n += 1
func _rise(a: Dictionary, x: float, z: float, late: float) -> void: # сосед по купе выходит следом, а не в одну дверь разом
	var w := wave; if late > 0.0: await g.wait_s(late); if not is_same(w, wave) or not is_same(g.act_of(a.p), a): return
	g.get_up(a, x, z); a.back = 9.0; a.leave = 1
func ghost(look: String, x: float, z: float, face: float, lit := 0.0) -> void: g.sc.ghost(look, x, z, {"fix": true, "face": face, "lit": lit, "act": "claw" if look == "m12" else ""}); wave.gh = g.sc.a; g.sc.a = {}
func banish() -> void:
	if wave.has("gh"): g.act.erase(wave.gh); wave.erase("gh")
	for a in wave.get("more", []): g.act.erase(a)
func wave_tick(dt: float) -> void:
	var p: String = wave.post; wave.left -= dt; tt -= dt; var near: float = 1.0 - wave.left / wave.all
	if p == "door" and g.room == "w7": g.mv.d1 = clampf(0.62 + near * 0.34 + maxf(0.0, sin(g.tick_t * 9.0)) * 0.06, 0.0, 1.0)
	if p == "stove": g.G.heat = maxf(0.12, g.G.heat - dt * 0.05)
	if tt <= 0.0:
		tt = 1.5 - near * 0.7
		if p == "door": Snd.fx("knock", 0.0, -4.0 + near * 6.0); g.buzz(40)
		elif p == "light": g.sc.dark = 0.12 + near * 0.3; Snd.fx("flick", 0.0, -6.0)
		elif p == "stove": Snd.fx("wind", 0.0, -8.0)
		else: Snd.fx("step", 0.0, -4.0)
	if wave.left <= 0.0: g.use({"go": fail})
func spot() -> Dictionary:
	if wave.is_empty(): return {}
	var q: Array = POST[wave.post]; return {"id": "post", "x": q[0], "z": q[1], "y": q[2], "r": 2.1, "pri": -0.6, "t": S.post.t[wave.post], "s": S.post.s, "mark": true, "my": 2.05, "go": panel}
func task() -> String: return "" if wave.is_empty() else "%s: %d" % [wave.slip[0], ceili(maxf(0.0, wave.left))]
## кто может встать на этот пост: свой человек с поста и один безымянный
func can_help(post: String) -> Array:
	var o := []; var anon := []
	for p: Dictionary in g.alive().filter(func(x): return not x.c.lock).map(func(x): return x.p) + extra:
		if used.has(p.id) or p.get("kind", false) and not S.help.has(p.get("key", "")): continue
		var k: String = p.get("key", ""); var h: Array = S.help.get(k, S.help[""])
		if h[0] == post: o.append(p)
		elif h[0] == "any": anon.append(p)
	if anon.size(): anon.sort_custom(func(a, b): return a.id < b.id); o.append(anon[0])
	if post == "stove" and not used.has("gleb"): var gl := Folk.story("gleb", 6); gl.name = D.t("Густав"); gl.rider = false; o.append(gl)
	if post == "door" and o.is_empty() and g.G.locks < 1 and not used.has("vera7"): for a in g.act: if a.has("nora"): o.append(a.p) # больше некому: встаёт сама
	return o
func panel() -> void:
	var my: int = g.run; var post: String = wave.post; var G: Dictionary = g.G; var q: Array = POST[post]; await g.face(clampf(q[0] - (1.0 if post == "door" else 0.0), 0.6, 15.0), 0.62 if post in ["stove", "light"] else 0.75 if not g.ui.land else 0.25 if post == "door" else 0.4, Vector3(q[0] + (1.0 if post == "door" else 3.0 if post == "people" else 0.01), 1.45 if post == "people" else q[2], q[1])); if my != g.run: return
	var w: Wait = Wait.new(); var B := []; g.ui.clr(); g.ui.add(g.ui.note(S.post.note[post]))
	for p: Dictionary in can_help(post).slice(0, 5): B.append(g.ui.btn(S.post.call % p.name.split(" ")[0], "go", func(): w.done(p), D.t("поможет один раз"), false, "talk"))
	var pay: Array = S.post.pay["block" if post == "people" and G.tea < 1 else post]; var off: bool = {"door": G.locks < 1, "stove": G.coal < 1, "light": G.batt < 1, "people": false}[post]; B.append(g.ui.btn(pay[0], "", func(): w.done("pay"), pay[1] if not off else D.t("нет в запасе"), off, {"door": "locks", "stove": "coal", "light": "batt", "people": "tea" if G.tea else "hands"}[post]))
	g.ui.add(g.ui.grid(B)); g.ui.add(g.ui.btn(D.t("Отойти"), "", func(): w.done(""), "", false, "back")); var v: Variant = await w.val(); if my != g.run: return
	g.ui.clr(); if v is String and v == "": return
	g.hush()
	if v is Dictionary: await helped(v)
	else: await paid()
func helped(p: Dictionary) -> void:
	var my: int = g.run; var post: String = wave.post; var k: String = p.get("key", ""); used[k if k in ["gleb", "vera7"] else p.id] = 1; var h: Array = HELP[post]; var a: Dictionary = {}
	for q in g.act: if q.p.get("id", -1) == p.id or k == "gleb" and q.key == "gleb": a = q
	g.sc.dark = 0.3; Snd.fx("flick"); await g.wait_s(0.16); if my != g.run: return
	if not Folk.r0(p):
		banish()
		if post == "light": g.dim = false; g.G.dark = 0
		if post == "door": g.mv.d1 = 0.0; Snd.fx("door")
	if a.is_empty(): a = g.man(p, 0, 0, {"room": "w7", "gleb": true, "helper": true}); g.act.append(a) # ехал в ресторане
	else: p.out = true; a.back = 9.0; a.going = false
	for q in g.act: if q.key == "gleb" and q != a: q.x = 3.12; q.z = 1.05; q.fix = false; q.erase("face")
	a.pose = "stand"; a.turn = false; a.x = h[0]; a.z = h[1]; a.way = []; a.moving = false; a.lift = 0; a.fix = true; a.leave = 0; g.cut = true; g.X = MINE[post]; g.Z = 0.72; a.face = atan2(g.X - a.x, g.Z - a.z)
	var row := 0
	if post == "people":
		for q in g.act: if q != a and q.has("cab") and q.get("leave", 0): q.pose = "stand"; q.sitk = 0.0; q.way = []; q.moving = false; q.lift = 0; q.x = a.x + 0.95 + 0.5 * row; q.z = 0.85 if row % 2 else 0.5; q.face = -PI / 2; row += 1 # остановил всех у себя за спиной
	else: for q in g.act: if q != a and q.room == "w7" and q.z < 1.25 and absf(q.x - a.x) < 1.6 and not q.has("fz") and not q.has("nora"): q.x = a.x + signf(a.x - g.X) * (1.2 + 0.5 * absf(q.x - a.x)) if q.has("cab") else q.x
	g.look_at_p(a); a.act = ACT.get(k, "")
	if Folk.r0(p): # чужой с причала: под шапкой не то лицо
		p.slip = true; await g.say(p, S.help[""][1]); if my != g.run: return
		p.slip = false; await g.scare(p.look); if my != g.run: return
		g.drop(p); g.walk_view(); g.ui.slip(D.t("ЭТО НЕ СВОЙ"), D.t("С причала сел чужой. Зови кого-то ещё.")); return
	called += 1; held.append([p.name.split(" ")[0], post, p.id]); g.G.helpers = called; if a.act == "give": a.doc = "hp" if k == "major" else "hg"
	g.G.helpers = called; g.G.mercy += 0.25; await g.say(p, S.help.get(k, S.help[""])[1], true); if my != g.run: return
	if k == "photog" or k == "lightman": g.glitch = 0.08; Snd.fx("click")
	if k == "operator": Snd.fx("radio")
	a.act = "none" if post == "door" else ""; done()
func paid() -> void:
	var my: int = g.run; var post: String = wave.post; var G: Dictionary = g.G
	match post:
		"door":
			G.locks -= 1; if g.ui.land: await g.face(g.X, 0.75, Vector3(16.6, 1.3, 0.75), 0.2); if my != g.run: return
			await g.hand("l", Vector3(15.7, 1.05, 0.75), 0.0, 1.0, 0.35); if my != g.run: return
			await g.wait_s(0.35); if my != g.run: return
			var gh: Dictionary = wave.get("gh", {}); if not gh.is_empty(): var x0: float = gh.x; g.create_tween().tween_method(func(k: float): gh.x = x0 + k, 0.0, 0.9, 0.16) # створка выталкивает его в тамбур
			await g.swing("d1", 0.0, 0.18); if my != g.run: return
			banish(); things = [{"id": "lock", "x": 15.93, "y": 1.02, "z": 0.75, "ya": -PI / 2, "t": "lock"}]
		"stove": await g._coal(); if my != g.run: return
		"light": G.batt -= 1; Snd.fx("click"); g.aim_l = true; await g.wait_s(1.0); g.aim_l = false; if my != g.run: return
		"people" when G.tea > 0:
			G.tea -= 1; await serve(); if my != g.run: return
		"people": G.heat = maxf(0.05, G.heat - 0.5); g.look_at_p(g.act_of(g.humans()[0].p)) if g.humans().size() and not g.act_of(g.humans()[0].p).is_empty() else g.walk_view(); g.ui.slip(S.waves[wave.i].slip[0], D.t("Стоишь поперёк прохода и никого не пускаешь.")); await g.wait_s(5.0); if my != g.run: return
	Snd.fx("lock"); if post == "door": await g.hand("r", g.mine.at if not g.mine.is_empty() else Vector3.ZERO, 1.0, 0.0, 0.3); if my != g.run: return
	done()
## стакан в руки первому: остальные сами тянутся за чаем и садятся
func serve() -> void:
	var my: int = g.run; var L: Array = g.act.filter(func(a): return a.get("leave", 0) and a.has("cab")); if L.is_empty(): return
	L.sort_custom(func(a, b): return absf(a.x - g.X) < absf(b.x - g.X)); var a: Dictionary = L[0]; a.way = []; a.moving = false; a.lift = 0; a.pose = "stand"; a.fix = true; g.X = a.x - 1.35; g.Z = 0.72; a.z = 0.75; a.face = -PI / 2; g.cut = true; g.look_at_p(a); for i in range(1, L.size()): var q: Dictionary = L[i]; q.way = []; q.moving = false; q.lift = 0; q.fix = true; q.x = a.x + 0.5 + 0.5 * i; q.z = 0.85 if i % 2 else 0.5; q.face = -PI / 2
	if not g.ui.land: a.cam.x = a.x - 1.65 # в узком кадре видно и руку, и кружку
	if g.ui.land: g.create_tween().tween_method(func(k: float): a.dip = k, 0.0, -0.3, 0.3) # взгляд на руки
	a.act = "ask"; await g.wait_s(0.4); if my != g.run: return
	await g.reach_out(a, "c", 0.0, 1.0, 0.45); if my != g.run: return
	Snd.fx("tea"); a.act = "keep"; await g.reach_out(a, "", 1.0, 0.0, 0.3); g.mine = {}
	if g.ui.land: g.create_tween().tween_method(func(k: float): a.dip = k, -0.3, 0.0, 0.4)
	await g.wait_s(1.2)
func clear() -> void: # напавших нет: дверь, лампы и люди на местах
	var n := 1
	banish()
	g.mv.d1 = 0.0; g.dim = false; g.G.dark = 0; g.sc.dark = 0.15; Snd.fx("flick"); Snd.music("siege")
	for a in g.act: if a.get("leave", 0): a.leave = 0; a.back = g.T + 0.004 * n; n += 1
	for a in g.act: if a.has("cab") and a.get("back", 0.0) == 9.0 and a.pose != "sit" and not a.has("round"): a.back = g.T + 0.004 * n; n += 1; a.fix = false; a.act = "" # расходятся по одному
	wave = {}; gap = 1.5 if sq in [2, 6] else 6.0
func done() -> void:
	var w := wave; if w.is_empty(): return
	if w.post == "stove": g.G.heat = maxf(g.G.heat, 1.3)
	clear(); g.ui.slip(S.post.ok[w.post][0], S.post.ok[w.post][1]); g.walk_view()
	if w.has("re"): var n := Folk.story("gleb" if w.re[0] == "gleb" else "vera7", 4); n.name = D.t("Густав") if w.re[0] == "gleb" else D.t("Нора"); g.say(n, w.re[1])
func fail() -> void:
	var my: int = g.run; var w := wave; var G: Dictionary = g.G; g.hush()
	if w.post == "door" and G.locks < 1 and G.batt < 1: clear(); G.over = true; g.hunter = w.look; g.ending("knock"); return # дверь настежь, и посветить нечем
	if w.post == "door":
		if G.locks > 0: G.locks -= 1; clear(); Snd.fx("bad"); g.ui.slip(S.post.bad.door[0], S.post.bad.door[1]); return
		clear(); await g.scare(w.look); if my != g.run: return
		G.batt -= 1; g.ui.slip(D.t("ТАМБУР"), D.t("Свет в лицо, дверь на засов. Потрачен один заряд.")); g.walk_view(); return
	if w.post == "stove": G.heat = minf(G.heat, 0.2)
	if w.post == "light": G.batt = maxi(0, G.batt - 1)
	clear(); var L: Array = g.humans().filter(func(x): return not x.c.lock); if L.is_empty(): Snd.fx("wind"); g.ui.slip(D.t("НИКОГО"), D.t("Прошли по вагону, подёргали двери и вышли.")); return
	var v: Dictionary = Folk.pick(L).p; g.drop(v); G.stat.killed.append(v); G.died += 1; G.saved = maxi(0, G.saved - 1); if v.has("key"): G.home.erase(v.key)
	await g.scare(w.look if w.post != "people" else "m07"); if my != g.run: return
	g.walk_view(); g.ui.slip(S.post.bad.lost[0], S.post.bad.lost[1] % v.name)
## стук прекратился: они стоят у подножки, и решать тебе
func last() -> void:
	var my: int = g.run; var G: Dictionary = g.G; var L := S.last as Dictionary; Snd.music("menu"); await g.ui.fade(true); if my != g.run: return
	tidy(true); g.X = 12.6; g.Z = 0.75; g.goal = {}; g.mv.d1 = 1.0; g.cut = true; var A := []; var who := ["zoya", "m07", "f10", "m11", "f17"]
	for i in 5: var p: Dictionary = Folk.story("zoya", 0) if i == 0 else {"g": "m", "rider": true, "look": who[i], "id": "ls%d" % i}; A.append(g.man(p, 14.2 if i == 0 else 14.75 + (i - 1) / 2 * 0.55, 0.75 + (0.0 if i == 0 else (0.36 if i < 3 else 0.13) * (1 if i % 2 else -1)), {"room": "w7", "gleb": true, "fz": 9, "still": true, "fix": true, "face": -PI / 2, "lit": 0.35, "size": 0.95 if i < 3 else 1.08}))
	g.act.append_array(A); g.look_at_p(A[0]); await g.ui.fade(false); if my != g.run: return
	Snd.fx("wind"); await g.say(A[0].p, L.say, true); if my != g.run: return
	var v: int = await g.ui.card(L.t, L.d, [{"t": L.b[0], "s": L.bs[0] if G.coal else L.none if G.heat > 0.0 else D.t("угля нет"), "d": not G.coal and G.heat <= 0.0, "c": "", "v": 1}, {"t": L.b[1], "s": L.bs[1], "c": "", "v": 0}], "dark low bottom"); if my != g.run: return
	if v: G.coal8 = 1; G.heat = minf(G.heat, 0.5) if G.coal else minf(G.heat, 0.1); G.coal = 0; G.mercy += 1.5; await bucket(); if my != g.run: return
	await g.ui.fade(true); if my != g.run: return
	for a in A: g.act.erase(a)
	things = []; g.mv.d1 = 0.0; g.cut = true; g.walk_view(); Snd.fx("door"); await g.ui.fade(false); if my == g.run: g.ui.slip(L.gave[0] if v else L.shut[0], L.gave[1] if v else L.shut[1])
## ставит ведро с углём к их ногам
func bucket() -> void:
	var my: int = g.run; g.ui.slip_off(); await g.face(12.6, 0.75, Vector3(13.55, 0.35, 0.75), 0.45); if my != g.run: return
	var b := {"id": "coals", "x": 13.42, "y": 0.62, "z": 0.75, "ya": PI / 2, "t": "coals"}; things = [b]; var tw := g.create_tween(); tw.tween_method(func(y: float): b.y = y, 0.95, 0.62, 0.3); g.hand("q", Vector3(13.42, 1.07, 0.75), 0.0, 1.0, 0.3); await tw.finished; if my != g.run: return
	tw = g.create_tween(); tw.tween_method(func(y: float): b.y = y; if y < 0.12 and things.size() == 1: things.append({"id": "shade", "x": 13.42, "y": 0.02, "z": 0.75, "ya": 0.0, "t": "shade"}), 0.62, 0.02, 0.6).set_trans(Tween.TRANS_SINE); await g.slide(Vector3(13.42, 0.46, 0.75), 0.0, 0.6); if my != g.run: return
	Snd.fx("coal"); g.buzz(60); await g.hand("r", Vector3(13.42, 0.46, 0.75), 1.0, 0.0, 0.35); if my != g.run: return
	await g.wait_s(0.5)
## кто где держал вагон: карточка утра после осады
func morning() -> void:
	var L := []; var on := {}; var more := []
	for h in held: # на каждый пост по строчке, остальные помощники списком
		if not on.has(h[1]): on[h[1]] = 1; L.append(S.dawn7[h[1]] % h[0])
		elif not more.has(h[0]): more.append(h[0])
	if more.size(): L.append(S.dawn7.more % ", ".join(more))
	if called == 0 and (g.humans().size() or extra.size()): L.append(S.dawn7.solo)
	for p in g.G.stat.killed.slice(0, 3): L.append(S.dawn7.lost % p.name)
	for x in g.riders(): L.append(D.t("• %s: полка пуста, на ней иней. Это был не человек.") % x.p.name)
	var all: bool = g.G.stat.killed.is_empty() and not g.G.stat.has("let"); await g.ui.card(S.dawn7.all if all else S.dawn7.some, "%s\n\n%s" % [S.dawn7.d if all else S.dawn7.d2, "\n".join(L)], [{"t": D.t("Дальше"), "c": "go"}])
## рассвет: Нора подаёт стекло
func dawn() -> void:
	var my: int = g.run; var G: Dictionary = g.G; if g.humans().size() or extra.size() or G.stat.killed.size(): await morning(); if my != g.run: return
	await g.ui.fade(true); if my != g.run: return
	g.ui.slip_p.visible = false
	var on: Array = g.humans().map(func(x): return x.p.get("key", "")) + extra.map(func(p): return p.get("key", ""))
	for k in G.home.keys(): if not k in on and not k in boat and not (G.glass == 2 and G.timTruth == 3 and k in ["tolik", "ebba"]): G.home.erase(k) # на берегу только те, кто доехал, и те, кого Стааль не пустила: они добрались на лодке
	if G.timTruth == 3 and not G.home.has("tolik"): G.timTruth = 5
	var v := Folk.story("vera7", 4); Snd.music("sea"); var s: Vector2 = World.seat(0)[0]; var nv: Dictionary = g.man(v, s.x, s.y, {"pose": "sit", "look": "vera7g", "doc": "ht", "gy": 84.0 if g.ui.land else 130.0}); g.set_shot({"room": "w7", "wide": false, "actors": [nv], "st": {"doors": {0: 1.0}, "amb": 0.2, "view": 1}, "cam": g.still(6.62, 1.42, 1.95, atan2(s.x - 6.62, s.y - 1.95), -0.2, 0.7)}); g.ui.clr(); g.top(D.t("Утро")); await g.ui.fade(false); if my != g.run: return
	await g.say("", "%s %s" % [S.last.dawn, S.last.frost if G.get("coal8", 0) else S.last.cold if G.heat <= 0.0 else S.last.warm], true); if my != g.run: return
	nv.act = "give"; Snd.fx("paper");
	await g.say(v, S.final.mirror[2], true); if my != g.run: return
	var good: bool = g.score() >= SEA; var B := {"t0": -1.0}; g.zoom = func(): var k: float = 0.0 if B.t0 < 0 else (g.tick_t - B.t0) / 3.2; g.ui.show_close(load("res://still/mirror%d.png" % ((3 if k > 0.75 else 2 if k > 0.4 else 1 if k > 0.05 else 0) if good else 1 if k > 0.05 and k < 0.6 else 0)), 0, 1, 1, "night")
	var w: Wait = Wait.new(); g.ui.add(g.ui.btn(D.t("Дыхнуть на стекло"), "go", func(): B.t0 = g.tick_t; Snd.fx("breath"); w.done())); await w.val(); if my != g.run: return
	g.ui.clr(); await g.wait_s(4.2); if my == g.run: g.ending("sea" if good else "keeper")
