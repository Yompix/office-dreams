extends Node
## --tool=langt --due=1: язык в настройках. Из меню меняется сразу; посреди ночи ждёт следующей или кнопки; ход не теряется. --out=папка — снимки
var bad := 0
func g() -> Node: return get_tree().current_scene
func w(s: float) -> void: await get_tree().create_timer(s).timeout
func ok(t: String, v: bool) -> void: print(("да   " if v else "НЕТ  ") + t); bad += 0 if v else 1
func shot(n: String) -> void:
	if D.args.has("out") and DisplayServer.get_name() != "headless": await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png("%s/%s.png" % [D.args.out, n])
func run() -> void:
	D.save_k("save", null); D.cfg.erase("lang"); D.set_lang("ru"); g().title(); await w(1.2); var m: Menu = g().menu
	m.list_f.rows.any(func(r): return r.id == "lang"); for i in m.list_f.rows.size(): if m.list_f.rows[i].id == "lang": m._pick(i)
	await w(1.2); ok("строка «Язык» в меню открывает настройки", m.mode == "set"); ok("стоит русский", Punch.val("lang") == 2); await shot("set_ru")
	m.punch.set_v("lang", 0); await w(2.6); ok("сменился на украинский", D.lang == "uk" and D.t("Настройки") == "Налаштування"); ok("снова открыты настройки", g().menu.mode == "set" and Punch.val("lang") == 0); ok("запомнен", D.load_k("cfg").lang == "uk"); await shot("set_uk")
	g().menu.punch.set_v("lang", 1); await w(2.6); ok("сменился на английский", D.lang == "en"); await shot("set_en")
	g().menu.open("main"); await w(0.6); g().G = g().FRESH.duplicate(true); g().G.night = 1; g().G.money = 37; g().save(); g().play_cont(); await w(3.0); ok("ночь 2 началась", int(g().G.night) == 1 and g().w3.room == "perron1")
	g().menu.open("pause"); await w(0.6); g().menu.open("set"); await w(0.4); g().menu.punch.set_v("lang", 0); await w(1.2); ok("на паузе язык сразу не меняется", D.lang == "en" and D.due() and get_tree().paused); await shot("pause_set")
	g().menu.back(); await w(0.9); var i: int = -1; var R: Array = g().menu.rows(); for j in R.size(): if R[j].id == "relang": i = j
	ok("на паузе есть «Сменить язык сейчас»", i >= 0); await shot("pause"); g().menu._pick(i); await w(4.0); ok("ночь та же, язык украинский, деньги целы", D.lang == "uk" and int(g().G.night) == 1 and int(g().G.money) == 37 and g().w3.room == "perron1" and not get_tree().paused); await shot("night_uk")
	g().menu.open("pause"); await w(0.4); g().menu.open("set"); await w(0.4); g().menu.punch.set_v("lang", 2); await w(0.6); g().menu.close(); g().G.night = 2; g().save(); g().station(); await w(3.5); ok("следующая ночь — уже на новом языке", D.lang == "ru" and int(g().G.night) == 2)
	print("ИТОГ язык: не прошло %d" % bad); get_tree().quit(1 if bad else 0)
