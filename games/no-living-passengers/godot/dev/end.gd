extends Node
## --tool=end --k=sea [--home=tolik,nina] [--lever=1] [--n=2] [--hunt=1] [--every=45]: концовка от начала до карточки, кадр каждые every
func run(T: Node) -> void:
	var g: Node = T.game; await T.fr(3); g.G = g.FRESH.duplicate(true); g.run += 1; g.menu.close(); g.G.night = int(D.args.get("n", 4)); g.G.used = {}; g.G.stat = {"left": [], "killed": [], "clean": true}; g.G.heat = 1.5; g.G.cab = []; g.G.box = {}; g.G.saved = 17
	for i in 4: g.G.cab.append({"p": [], "lock": false})
	for i in 3: var p := Folk.random("H", g.G); p.seat = 0; g.G.cab[i].p.append(p)
	for k: String in str(D.args.get("home", "")).split(",", false): g.G.home[k] = 1
	if D.args.has("truth"): g.G.timTruth = int(D.args.truth) # 3 встретились, 4 погибла Эбба, 5 погиб Тим
	if D.args.has("lever"): g.G.found["lever"] = 1
	if D.args.has("hunt"): g.by_hunt = true; g.hunter = D.args.hunt
	if D.args.has("card"): # только бланк и меню концовок
		D.save_k("ends", {"sea": 1}); g.G.home.tolik = 1; g.G.tim = 1; g.G.saved = 21; g.G.mercy = 13; g.G.found["lever"] = 1; g.G.pages = {0: 1, 1: 1, 2: 1, 3: 1}; g.set_shot({"room": "sea", "wide": true, "actors": [], "cam": g.still(5.8, 1.7, 2.4, 0.0, 0.02, 1.0)}); Record.show(g, "sea", D.S.ends.sea[0])
		await T.snap("card_a", 75); await T.snap("card_b", 210); g.ui.modal.visible = false; g.title(); await T.fr(30); g.menu.open("ends"); await T.snap("card_m", 40); for c in g.menu.find_children("*", "ScrollContainer", true, false): c.scroll_vertical = 9999
		await T.snap("card_n", 10); get_tree().quit(); return
	var e := int(D.args.get("every", 45)); var n := 0; print("начало ", D.args.k); g.ending(D.args.k)
	if D.args.has("from"): Engine.time_scale = 5.0; await T.fr(int(float(D.args.from) * 6.0)); Engine.time_scale = 1.0 # --from=20: проскочить начало, --max=20 кадров
	while not g.ui.modal.visible and n < int(D.args.get("max", 400)): await T.snap("%s_%03d" % [D.args.k, n], e); n += 1
	await T.snap("%s_card" % D.args.k, 40); print("готово, кадров ", n, " = ", n * e / 30.0, " с"); get_tree().quit()
