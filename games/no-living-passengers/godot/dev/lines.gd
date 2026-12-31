extends Node
## --tool=lines --out=папка: список всех фраз для озвучки: lines_ru.json и lines_en.json = [[голос, текст, ключ файла, попутчик]]
const ANY := ["hello", "helloR", "talk", "talkR", "aboutH", "aboutR", "nbR", "teaH", "teaR", "outH", "outR", "veraH", "veraR", "roadH", "roadR", "yearH", "yearR", "nightH", "nightR", "leftH", "leftR", "leftTy", "twinS"]
const NOT := ["name", "g", "born", "until", "from", "to", "look", "ticketName", "full", "flaw", "paper", "bag", "signs", "excuse", "bagSay", "photo", "offk", "gone", "ticketDate", "vouch"]
const END := {"y": ["Спасибо. Спасибо вам.", "Тепло… Господи, как тепло.", "Я этого не забуду."], "r": ["Я подожду. Я умею.", "Тогда на следующей.", "Хорошо. Мы запомнили вагон."], "h": ["Пожалуйста… Я же замёрзну.", "Куда я теперь?", "Бог вам судья."]} # game.gd, конец проверки
const AGAIN := ["А чаю мне не принесёте?", "Моя варежка не нашлась?", "Посидите со мной?", "Вы посмотрели, кто едет со мной? Прошу вас.", "Лампы. Погасите, пожалуйста.", "Откройте тамбур. Пожалуйста."] # game.gd, talk()
var L := []; var seen := {}
## общие реплики голосами именных пассажиров: ровно те, что выберет Folk.dealp
func cast(S: Dictionary) -> void:
	for k: String in S.cast:
		var c: Dictionary = S.cast[k]; var id: String = {"gleb4": "gleb", "vera1": "vera", "vera7": "vera"}.get(k, k); var g: String = c.get("g", "m"); var rand: bool = c.get("rand", false); var dead: bool = c.get("rider", false); var live: bool = rand or not dead or c.get("kind", false); var r0: bool = (rand or dead) and not c.get("kind", false)
		var put := func(kk: String, a: Array) -> void: for x in Folk.own_lines(k, kk, a): for t: String in (x if x is Array else [x]): for q in ["m", "f"] if "[[" in t else ["m"]: add(id, Folk.fem(t, g, q))
		var flaw: String = c.get("flaw", "")
		for f: String in S.q: if not c.get("q", {}).has(f): put.call("q " + f, S.q[f])
		if k in ["gleb", "vera1", "vera7"]: (add("gleb", "Ты с кем говоришь? Я всю стоянку тут, у печки.") if k == "gleb" else null); continue # в вагоне у них свой разговор
		for h: String in ["breath", "eyes", "teeth", "hands", "bag"]: if not c.get("check", {}).has(h): (put.call("check " + h, S.check[h]) if live else null); (put.call("check " + h + "R", S.check.get(h + "R", S.check[h])) if r0 else null)
		if live:
			put.call("nightH", S.nightH); put.call("nightHo", S.nightH.slice(0, 3) + S.nightH.slice(5)); put.call("roadH", S.roadH); put.call("roadH5", S.roadH.slice(0, -1)); put.call("roadH5", S.roadH.slice(0, 6))
			for r: String in S.req: if not r in ["lamp", "door"]: put.call("req " + r, [S.req[r]] + S.req2.get(r, []))
			for t: String in AGAIN.slice(0, 4): add(id, t)
		if r0:
			put.call("nightR", S.nightR); put.call("nightRo", S.nightR.slice(0, 4)); put.call("roadR", S.roadR); put.call("roadH", S.roadH)
			for t: String in S.req.lamp + S.req.door + AGAIN.slice(4): add(id, t)
			for r: String in ["lamp", "door"]: put.call("req " + r, [S.req[r]] + S.req2.get(r, []))
		if c.get("year", "") == "": (put.call("yearH", S.yearH) if live else null); (put.call("yearR", S.yearR) if r0 else null)
		if c.get("nb", "") == "" or live: (put.call("aboutH", S.aboutH) if live else null); (put.call("aboutR", S.aboutR) if live else null); (put.call("nbR", S.nbR) if r0 else null); (add(id, "Вяжет и вяжет. Сухарь свой мне отдала, а сама ничего не ест. Мне с ней спокойно.") if live else null); (add(id, "Она всё время шепчет что-то в пол. И слушает, будто ей отвечают.") if live else null)
		if not (c.get("tea", "") is String and c.get("tea", "") != ""): (put.call("teaH", S.teaH) if live else null); (put.call("teaR", S.teaR) if dead or rand else null)
		if c.get("talk", []).size() < 2: put.call("veraN", S.veraN); put.call("veraH", S.veraH)
		if r0: put.call("outR", S.outR); put.call("veraRN", S.veraRN); put.call("veraR", S.veraR)
		if live and c.get("out_say", "") == "": put.call("outH", S.outH)
		if c.get("ok", "") == "": put.call("leftTy", S.leftTy); put.call("end1%d" % int(dead), END.y); if rand: put.call("end11", END.y)
		if c.get("no", "") == "": (put.call("end00", END.h) if live else null); (put.call("end01", END.r) if rand or dead else null)
		add(id, "Так билет же новый, только что выписан. Всё верно, спасибо.")
		if live and not S.leftBy.has(k): put.call("leftH", S.leftH)
		if r0 and not S.leftBy.has(k + "R"): put.call("leftR", S.leftR)
		if S.flawSay.has(flaw) and not c.get("q", {}).has(flaw): add(id, S.flawSay[flaw])

func add(id: String, t: String) -> void:
	if "|" in t and "{" in t: for q in ["m", "f"]: add(id, Folk.fem(t, q)) # род подставляется в игре: пишем оба
	if t.length() < 2 or "{" in t: return
	var k: String = Snd.vkey(id, t); if not seen.has(k): seen[k] = 1; L.append([id, t, k])
func deep(id: String, o: Variant, all := false) -> void: # all — ответы на вопросы и проверки: там name, to, bag это реплики
	if o is String: for q in ["m", "f"] if "[[" in o else ["m"]: add(id, Folk.fem(o, "m", q))
	elif o is Array: for x in o: deep(id, x, all)
	elif o is Dictionary: for k in o: if all or not k in NOT: deep(id, o[k], all or k in ["q", "check"])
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
		add("groom", S.emil); add("radio", "Говорит… Робин. Говорит Робин. Конец связи."); for k in ["ask", "truth", "lie"]: add("ebba", S.ebba[k])
		add("door", S.patrol); for x: Array in S.knockH: add("door", x[0])
		for x: String in S.knockR: add("door", x) # чужие голоса за дверью
		add("zoya", S.last.say); add("bride", S.meet.bride); add("bride", S.meet.bride2); add("groom", S.meet.groom)
		for w: Dictionary in S.waves:
			if w.say != "": add(w.voice, w.say)
			if w.has("re"): add("vera" if w.re[0] != "gleb" else "gleb", w.re[1])
		for c in S.sellers: if c: for k in ["hi", "first", "buy", "poor", "out", "bye", "fine", "tele", "seen", "talk"]: if c.has(k): deep(c.key, c[k])
		for k: String in S.fin: if not S.fin[k][0].substr(1).is_valid_int(): add(S.fin[k][0], S.fin[k][1])
		for k: String in S.fates: if not k in ["zoya", "gleb", "switcher", "insurer"]: add(k, S.fates[k])
		var story := L.size(); for k: String in S.fin: add(S.fin[k][0], S.fin[k][1]); if S.fin[k][0].substr(1).is_valid_int(): for q: String in ["f", "m"]: add(q + S.fin[k][0][1], S.fin[k][1])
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
			for t: String in END.y + END.r + END.h + AGAIN + ["Вяжет и вяжет. Сухарь свой мне отдала, а сама ничего не ест. Мне с ней спокойно.", "Она всё время шепчет что-то в пол. И слушает, будто ей отвечают.", "Так билет же новый, только что выписан. Всё верно, спасибо."]: f.call(t)
		for k: String in S.cast: if S.cast[k].has("vouch"): add(k, S.cast[k].vouch[0]); add(S.cast[k].vouch[2], S.cast[k].vouch[1])
		for k: String in S.met: deep(k, S.met[k])
		for V: Array in S.vouchH + S.vouchR: if V[1] != "": add(V[2], V[1])
		var n := 0; for a in L: n += a[1].length()
		FileAccess.open("%s/lines_%s.json" % [tool.out, l], FileAccess.WRITE).store_string(JSON.stringify(L)); print("фраз ", l, ": сюжет ", story, ", всего ", L.size(), ", знаков ", n)
		var had := {}; for a in L: had[a[2]] = 1
		L = []; cast(S); L = L.filter(func(a): return not had.has(a[2])); FileAccess.open("%s/lines_cast.json" % tool.out, FileAccess.WRITE).store_string(JSON.stringify(L)); print("общих реплик у именных: ", L.size())
	get_tree().quit()
