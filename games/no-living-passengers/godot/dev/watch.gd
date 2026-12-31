extends Node
## --watch=8: печатает каждый кадр, где игра сама (без видеокарты) считала дольше стольких мс: ночь, комната, что происходит. Вместе с --tool=run или bot, без окна. В конце — сводка
var g: Node; var lim := 8.0; var last := 0; var sum := {}; var cnt := {}; var big := {}; var n := 0
func _ready() -> void: process_priority = 100000; process_mode = PROCESS_MODE_ALWAYS; lim = float(D.args.watch); Fig.LOG = true
func _process(_dt: float) -> void:
	var now := Time.get_ticks_usec(); var ms := (now - last) / 1000.0; last = now; n += 1; if n < 3: return
	var r: String = str(g.w3.room); var k: String = "н%d %s" % [int(g.G.get("night", -1)) if g.G is Dictionary else -1, r]; sum[k] = sum.get(k, 0.0) + ms; cnt[k] = cnt.get(k, 0) + 1
	if ms > lim: big[k] = big.get(k, 0) + 1; print("ЗАМИНКА %.0f мс кадр %d %s людей %d реплика «%s» карта %s стол %s" % [ms, n, k, g.w3.figs.size(), str(g.line.get("t", "")).left(24), g.ui.modal.visible, g.ui.desk_p.visible])
func _exit_tree() -> void: for k in cnt: print("СРЕДНЕЕ %s: %.2f мс, кадров %d, заминок %d" % [k, sum[k] / cnt[k], cnt[k], big.get(k, 0)])
