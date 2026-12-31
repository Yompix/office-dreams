extends Node
## --tool=prept: заготовка людей много раз подряд, как за десятки партий; ловит зависание. --mode=t только рисунки, m только сетки
func _ready() -> void:
	var ids: Array = D.SIL.keys(); var md: String = D.args.get("mode", ""); await get_tree().process_frame; seed(int(D.args.get("seed", "1"))); var worst := 0
	for i in int(D.args.get("n", "150")):
		Fig.HAVE.clear(); Fig.ORDER.clear(); Fig.GRID.clear(); ids.shuffle(); Fig.want(ids.slice(0, 12)); if md == "t": Fig.Q = Fig.Q.filter(func(k): return k.begins_with("res:"))
		if md == "m": Fig.Q = Fig.Q.filter(func(k): return not k.begins_with("res:"))
		var t := Time.get_ticks_msec()
		while not Fig.pump(24.0):
			if Time.get_ticks_msec() - t > 8000: print("ЗАВИСЛО круг ", i, " очередь ", Fig.Q.size(), " в работе ", Fig.RUN); OS.kill(OS.get_process_id())
			await get_tree().process_frame
		worst = maxi(worst, Time.get_ticks_msec() - t)
	print("ЦЕЛО, худший круг ", worst, " мс"); get_tree().quit()
