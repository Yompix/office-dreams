class_name Folk extends RefCounted
## Пассажиры: документы, странности, ответы. Всё о людях, без картинки.
const PAL := ["night", "coal", "pine", "storm", "blood"]
const ALL := ["breath", "eyes", "teeth", "hands"]
const GOOD := ["bread", "cloth", "book", "photo", "shoes", "tool"]
const ODD := ["tickets", "earth", "buttons", "empty", "hats"]
const PLAN := [["H", "zoya", "R", "F", "tolik"], ["T", "singer", "R", "nina", "miner", "widow"], ["prof", "clerk", "R", "F", "boatman", "T"], ["major", "R", "T", "gleb4", "H", "F"], ["H", "T", "R", "vera1", "vera7"]]
const FEM := {"ехал": "ехала", "нашёл": "нашла", "надевал": "надевала", "забыл": "забыла", "считал": "считала", "выбирал": "выбирала", "проверял": "проверяла", "попросил": "попросила", "лежал": "лежала", "доехал": "доехала", "просрочен": "просрочена", "допил": "допила", "обронил": "обронила"}
static var uid := 1

static func pick(a: Array) -> Variant: return a[randi() % a.size()]
## реплики не повторяются, пока не прозвучат все
static var bags := {}
static func deal(k: String, a: Array) -> Variant:
	var b: Array = bags.get(k, []); b = b.filter(func(i): return i < a.size()); if b.is_empty(): b = mix(range(a.size())); if b.size() > 1 and b[-1] == bags.get(k + "!", -1): b.reverse()
	var i: int = b.pop_back(); bags[k] = b; bags[k + "!"] = i; return a[i]
## порядок на перроне: каждую партию другой; первый пассажир первой ночи и обе Норы стоят на своих местах
static func plan(N: int) -> Array:
	var L: Array = PLAN[N].duplicate(); if N == 0: return [L[0]] + mix(L.slice(1))
	return mix(L.slice(0, 3)) + L.slice(3) if N == 4 else mix(L)
static func mix(a: Array) -> Array: var b := a.duplicate(); b.shuffle(); return b
static func fem(t: String, g: String) -> String:
	if g != "f" or D.lang != "ru": return t
	for k: String in FEM:
		if k == "просрочен" and not t.begins_with("Я не"): continue
		for q: String in [k, k.substr(0, 1).to_upper() + k.substr(1)]:
			var i := t.find(q)
			while i >= 0:
				var e := i + q.length(); var a := i == 0 or not _let(t[i - 1]); var b := e >= t.length() or not _let(t[e])
				if a and b: var r2: String = FEM[k]; t = t.substr(0, i) + (r2 if q[0] == k[0] else r2.substr(0, 1).to_upper() + r2.substr(1)) + t.substr(e)
				i = t.find(q, i + q.length())
	return t
static func _let(c: String) -> bool: var u := c.to_lower().unicode_at(0); return u >= 1072 and u <= 1103 or u == 1105

static func signs(N: int) -> Array: return ALL.slice(0, mini(4, N + 1))

static func docs(p: Dictionary, c: Dictionary, N: int) -> Dictionary:
	var d := {}; p.docs = d
	if c.get("noDocs", false): return p
	if not c.get("noTicket", false): d.ticket = {"name": c.get("ticketName", p.name), "to": p.to, "date": "%s.%s" % [D.S.days[N], str(int(c.get("dateYear", D.S.year)))], "num": randi_range(1000, 9998)}
	d["pass"] = {"name": c.get("full", p.name), "born": str(p.get("born", "20")), "from": p.get("from", ""), "until": str(p.get("until", "60")), "photo": c.get("photo", p.look)}
	if c.has("paper"): d.paper = c.paper
	return p

static func story(key: String, N: int) -> Dictionary:
	var c: Dictionary = D.S.cast[key]; var rider: bool = randf() < 0.5 if c.get("rand", false) else bool(c.get("rider", false)); var p := c.duplicate(true); uid += 1
	p.merge({"key": key, "id": uid, "sd": uid, "look": c.get("look", key), "rider": rider, "kind": bool(c.get("kind", false)), "g": c.get("g", "m")}, true)
	p.to = c.get("to", pick(D.S.route)); p.signs = c.get("signs", {}).duplicate(); p.bag = (c.bag if c.has("bag") else mix(ODD if rider else GOOD)).slice(0, 3); p.q = c.get("q", {}); p.check = c.get("check", {})
	if p.get("flaw", "") == "none" and key != "tolik": p.flaw = ""
	if c.get("rand", false) and rider: var s := mix(signs(N)); p.signs = {s[0]: 1}; p.signs[s[1 % s.size()]] = 1; p.talk = c.get("talkR", c.get("talk", []))
	return docs(p, c, N)

## kind: H — человек, F — человек с бумажной ошибкой, T — человек с одной странностью, R — попутчик
static func random(kind: String, G: Dictionary) -> Dictionary:
	var g := "m" if randf() < 0.5 else "f"; var N: int = G.night; var rider := kind == "R"; var names: Dictionary = D.S.names; var sn := ""; var nm := ""
	for i in 60:
		sn = pick(names.s); nm = "%s %s" % [pick(names[g]), sn]
		if not G.used.has(nm): break
	G.used[nm] = 1; var look := face(g, G); var ag := int(D.PEOPLE.get(look, 0)); var age := randi_range(55, 74) if ag > 1 else randi_range(36, 51) if ag == 1 else randi_range(19, 32); var Y := int(D.S.year); uid += 1
	var p := {"id": uid, "sd": uid, "g": g, "look": look, "name": nm, "rider": rider, "kind": false, "to": pick(D.S.route.slice(mini(N, 3))), "born": "%02d" % ((Y + 100 - age) % 100), "age": age, "from": pick(D.S.towns.filter(func(t): return not t in D.S.stations[N])), "until": str(Y + 1 + randi() % 6), "signs": {}, "q": {}, "check": {}, "bag": mix(GOOD).slice(0, 3), "flaw": ""}
	if rider:
		var s := mix(signs(N)); for k in s.slice(0, 1 if N < 1 else 2 if N < 3 else 3): p.signs[k] = 1
		if randf() < 0.75: p.bag[randi() % 3] = pick(ODD)
		p.age = age + randi_range(12, 26)
	if kind == "T": var s: String = "breath" if N == 1 else pick(signs(N)); var tr: Array = D.S.trap[s]; p.signs[s] = 1; p.bag[randi() % 3] = tr[0]; p.check[s] = D.S.trapF.get(s, tr[1]) if g == "f" else tr[1]
	docs(p, {}, N)
	if kind == "F" or rider and N > 0 and randf() < 0.35:
		var L := ["name", "date"]; if N > 0: L.append("to")
		if N > 1: L.append("until")
		if N > 2: L.append_array(["photo", "photo"])
		var f: String = pick(L); p.flaw = f
		if f == "name": var o := names.s.filter(func(x): return x != sn) as Array; p.docs.ticket.name = "%s %s" % [pick(names[g]), pick(o)]
		if f == "date": p.docs.ticket.date = "%02d.01.%d" % [9 + N, Y]
		if f == "to": p.to = pick(D.S.badStations); p.docs.ticket.to = p.to
		if f == "until": p.docs["pass"].until = str(Y - 1 - randi() % 2)
		if f == "photo": p.docs["pass"].photo = face(g, G)
		p.q[f] = D.S.flawSay[f]
	return p

static func face(g: String, G: Dictionary) -> String:  # 40 незнакомцев, за игру лица не повторяются
	var L := []; for i in 20: var k := "%s%02d" % [g, i]; if not G.faces.has(k): L.append(k)
	if L.is_empty(): for k: String in G.faces.keys(): if k[0] == g: G.faces.erase(k)
	var r: String = pick(L) if not L.is_empty() else "%s%02d" % [g, randi() % 20]; G.faces[r] = 1; return r

static func answer(p: Dictionary, f: String) -> String:
	if p.q.has(f): return p.q[f]
	var odd: bool = p.rider and not p.has("key") and randf() < 0.55; var src: Dictionary = D.S.qR if odd else D.S.q; var t: String = deal(("qR " if odd else "q ") + f, src.get(f, D.S.q.none)); var d: Dictionary = p.docs; var tk: Dictionary = d.get("ticket", {})
	return fem(t.replace("{n}", p.name).replace("{to}", tk.get("to", p.to)).replace("{d}", tk.get("date", "")).replace("{b}", str(p.get("born", ""))).replace("{from}", p.get("from", "")).replace("{u}", d.get("pass", {}).get("until", "")).replace("{age}", str(int(p.get("age", 40)))), p.g)

static func voice(p: Dictionary) -> Dictionary:
	if not p.has("voice"): var s := int(p.sd) * 37 % 100 / 100.0; p.voice = {"g": p.g, "pitch": 0.9 + s * 0.28 - int(D.PEOPLE.get(p.look, 0)) * 0.03, "odd": p.rider and not p.kind}
	p.voice.id = {"gleb4": "gleb", "vera1": "vera", "vera7": "vera"}.get(p.key, p.key) if p.has("key") else "%s%d" % [p.g, int(p.sd) % 3 + 1]; return p.voice # чей записанный голос
static func r0(p: Dictionary) -> bool: return p.rider and not p.kind  # «настоящий» попутчик
