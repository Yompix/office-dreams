extends Node
## --tool=end --k=sea [--home=tolik,nina] [--lever=1] [--n=2] [--hunt=1] [--every=45]: концовка от начала до карточки, кадр каждые every
func run(T: Node) -> void:
	var g: Node = T.game; await T.fr(3); g.G = g.FRESH.duplicate(true); g.run += 1; g.menu.close(); g.G.night = int(D.args.get("n", 4)); g.G.used = {}; g.G.stat = {"left": [], "killed": [], "clean": true}; g.G.heat = 1.5; g.G.cab = []; g.G.box = {}; g.G.saved = 17
	for i in 4: g.G.cab.append({"p": [], "lock": false})
	for i in 3: var p := Folk.random("H", g.G); p.seat = 0; g.G.cab[i].p.append(p)
	for k: String in str(D.args.get("home", "")).split(",", false): g.G.home[k] = 1
	if D.args.has("lever"): g.G.found["lever"] = 1
	if D.args.has("hunt"): g.by_hunt = true; g.hunter = D.args.hunt
	var e := int(D.args.get("every", 45)); var n := 0; print("начало ", D.args.k); g.ending(D.args.k)
	while not g.ui.modal.visible and n < 400: await T.snap("%s_%03d" % [D.args.k, n], e); n += 1
	await T.snap("%s_card" % D.args.k, 40); print("готово, кадров ", n, " = ", n * e / 30.0, " с"); get_tree().quit()
