extends Node
## --tool=lines --out=папка: список всех фраз для озвучки: lines_ru.json и lines_en.json = [[голос, текст, ключ файла, попутчик]]
const ANY := ["hello", "helloR", "talk", "talkR", "aboutH", "aboutR", "nbR", "teaH", "teaR", "outH", "outR", "veraH", "veraR", "roadH", "roadR", "yearH", "yearR", "nightH", "nightR", "leftH", "leftR", "leftTy", "twinS"]
const NOT := ["name", "g", "born", "until", "from", "to", "look", "ticketName", "full", "flaw", "paper", "bag", "signs", "excuse", "bagSay", "photo", "offk", "gone", "ticketDate", "vouch"]
var L := []; var seen := {}
func add(id: String, t: String) -> void:
	if t.length() < 2 or "{" in t: return
	var k: String = Snd.vkey(id, t); if not seen.has(k): seen[k] = 1; L.append([id, t, k])
func deep(id: String, o: Variant) -> void:
	if o is String: for q in ["m", "f"] if "[[" in o else ["m"]: add(id, Folk.fem(o, "m", q))
	elif o is Array: for x in o: deep(id, x)
	elif o is Dictionary: for k in o: if not k in NOT: deep(id, o[k])
func run(tool: Node) -> void:
	for l in ["ru"]: # озвучка только на русском (владелец, 27 дек)
		D.set_lang(l); L = []; seen = {}; var S: Dictionary = D.S
		for n in S.nights: deep("radio", n.radio)
		for k: String in S.cast: deep({"gleb4": "gleb", "vera1": "vera", "vera7": "vera"}.get(k, k), S.cast[k])
		deep("vera", S.final.mirror); deep("radio", S.lure)
		for k: String in S.leftBy: add(k.trim_suffix("R"), S.leftBy[k])
		var own: Array = S.cast.keys().filter(func(k): return not k in ["gleb", "gleb4", "vera1", "vera7", "zoya", "widow", "doctor", "insurer", "groom"]) # кого можно довезти
		for k in ["hi", "clear", "many", "few", "fog"]: deep("staal", S.staal[k])
		for k: String in own: add(k, S.staal.by.get(k, S.staal.any)); if k == "tolik": add(k, S.staal.paid)
		for k: String in own: add(k, S.quay.hi.get(k, S.quay.know)); add(k, S.quay.full); if S.quay.me.has(k): add(k, S.quay.me[k]); add(k, S.veraN[absi(hash(k)) % S.veraN.size()])
		for k: String in S.help: if k != "": add({"vera7": "vera"}.get(k, k), S.help[k][1])
		add("vera", S.staal.nora); for n in ["4", "5", "6"]: for k: String in S.nora[n]: for t: String in S.nora[n][k]: if not t.begins_with("@"): add("vera", t)
		for k in ["say", "me"]: add("doctor", S.round[k])
		add("groom", S.emil); for k in ["ask", "truth", "lie"]: add("ebba", S.ebba[k])
		add("m2", S.patrol); add("zoya", S.last.say); add("bride", S.meet.bride); add("bride", S.meet.bride2); add("groom", S.meet.groom)
		for w: Dictionary in S.waves:
			if w.say != "": add(w.voice, w.say)
			if w.has("re"): add("vera" if w.re[0] != "gleb" else "gleb", w.re[1])
		for c in S.sellers: if c: for k in ["hi", "first", "buy", "poor", "out", "bye", "fine", "tele", "seen", "talk"]: if c.has(k): deep(c.key, c[k])
		for k: String in S.fin: if not S.fin[k][0].substr(1).is_valid_int(): add(S.fin[k][0], S.fin[k][1])
		for k: String in S.fates: if not k in ["zoya", "gleb", "switcher", "insurer"]: add(k, S.fates[k])
		var story := L.size(); for k: String in S.fin: add(S.fin[k][0], S.fin[k][1]); if k in ["sea_hat", "caught_rest"]: add("f" + S.fin[k][0][1], S.fin[k][1])
		for i in 4: for g: String in ["m", "f"]:
			var id := "%s%d" % [g, i + 1]; var f := func(t: String) -> void: for q in ["m", "f"] if "[[" in t else ["m"]: add(id, Folk.fem(t, g, q))
			for k: String in ANY: for t: String in S[k]: f.call(t)
			for src: String in ["q", "qR"]:
				for k: String in S[src]:
					for t: String in S[src][k]:
						for to: String in (S.route if "{to}" in t else S.towns if "{from}" in t else S.days if "{d}" in t else [""]): f.call(t.replace("{to}", to).replace("{from}", to).replace("{d}", to))
			for k: String in S.check: for t: String in S.check[k]: f.call(t)
			for t: String in S.quay.stranger + [S.quay.twin, S.quay.anon, S.help[""][1], S.fates.get("", "")] + S.veraN + S.veraRN + S.fromPort: f.call(t)
			for V: Array in S.vouchH + S.vouchR: f.call(V[0])
			for k: String in S.flawSay: f.call(S.flawSay[k])
			for k: String in S.trap: f.call(S.trap[k][1])
			for k: String in S.req: for t in S.req[k]: f.call(t)
			for k: String in S.req2: for a in S.req2[k]: for t in a: f.call(t)
		for k: String in S.cast: if S.cast[k].has("vouch"): add(k, S.cast[k].vouch[0]); add(S.cast[k].vouch[2], S.cast[k].vouch[1])
		for k: String in S.met: deep(k, S.met[k])
		for V: Array in S.vouchH + S.vouchR: if V[1] != "": add(V[2], V[1])
		var n := 0; for a in L: n += a[1].length()
		FileAccess.open("%s/lines_%s.json" % [tool.out, l], FileAccess.WRITE).store_string(JSON.stringify(L)); print("фраз ", l, ": сюжет ", story, ", всего ", L.size(), ", знаков ", n)
	get_tree().quit()
