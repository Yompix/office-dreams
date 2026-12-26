extends RefCounted
## Осмотр вещей: каждая прямо, сбоку под 60° и сверху. --tool=shots --only=props (все) или props_w7, props_perron, props_w6, props_w5, props_w8, props_loco, props_items
## [имя, комната, x, y, z, куда смотрит камера спереди, расстояние, состояние]
const IT := [{"t": "key", "x": 10.0, "y": 0.05, "z": 1.1}, {"t": "page", "x": 4.5, "y": 0.8, "z": 3.05}, {"t": "box", "x": 3.95, "y": 0.05, "z": 2.0}, {"t": "box", "x": 11.0, "y": 0.05, "z": 0.5}]
const L := [
	["radio", "w7", 4.62, 0.95, 3.4, 0.0, 0.9, {}], ["kettle", "w7", 3.55, 0.95, 3.3, 0.0, 1.0, {}, -1.0], ["desk", "w7", 4.0, 0.9, 3.2, 0.0, 1.6, {}, 0.55], ["coal", "w7", 2.68, 0.3, 1.75, 0.0, 1.0, {}], ["stove", "w7", 2.25, 1.1, 1.8, 0.0, 1.5, {}, -0.5], ["fuse", "w7", 4.85, 1.42, 1.42, 0.0, 0.9, {}], ["fuse2", "w7", 4.85, 1.42, 1.42, 0.0, 0.9, {"palm": true}], ["mirror", "w7", 13.7, 1.3, 1.4, 0.0, 1.2, {}],
	["lamp", "w7", 5.9, 2.2, 0.75, 1.57, 0.9, {}, 0.5], ["door", "w7", 8.0, 1.1, 1.5, 0.0, 1.25, {"doors": {1: 0.4}, "locked": [0, 1, 0, 0]}], ["window", "w7", 9.0, 1.4, 0.05, 3.1416, 1.3, {}], ["exit", "w7", 0.1, 1.2, 0.75, -1.57, 1.4, {}, 0.5], ["bunk", "w7", 6.6, 1.6, 2.8, 1.2, 1.1, {"doors": {0: 1.0}}], ["table", "w7", 6.0, 0.9, 3.2, 0.0, 1.5, {"doors": {0: 1.0}}, 0.5],
	["key", "items", 10.0, 0.1, 1.1, 0.0, 0.9, {"items": IT}], ["page", "items", 4.5, 0.85, 3.05, 0.0, 0.9, {"items": IT}], ["box", "items", 11.0, 0.12, 0.5, 3.1416, 0.7, {"items": IT}],
	["post", "perron", 4.6, 1.8, 5.6, 0.0, 3.6, {}], ["kiosk", "perron", 19.3, 1.4, 5.6, 0.0, 3.2, {}], ["board", "perron", 12.45, 1.2, 6.2, 0.0, 2.4, {}], ["heap", "perron", 16.0, 0.4, 5.6, 0.0, 2.2, {}], ["traindoor", "perron", 2.0, 1.3, 0.0, 3.1416, 2.6, {}], ["trainside", "perron", 6.0, 1.6, 0.0, 3.1416, 2.8, {}],
	["bar", "w6", 2.8, 1.2, 2.3, 0.0, 1.9, {}], ["piano", "w6", 5.4, 0.8, 2.6, 0.0, 1.7, {}], ["photo", "w6", 7.3, 0.85, 2.3, 0.0, 1.1, {}], ["dinner", "w6", 9.3, 0.7, 2.5, 0.0, 1.7, {}], ["win6", "w6", 4.4, 1.5, 0.05, 3.1416, 1.4, {}],
	["crate", "w5", 2.4, 0.9, 2.4, 0.0, 1.8, {"beam": 1.0}], ["barrel", "w5", 1.2, 0.5, 2.62, 0.0, 1.4, {"beam": 1.0}, -0.7], ["chest", "w5", 8.6, 0.5, 2.45, 0.0, 1.5, {"beam": 1.0}], ["suit", "w5", 5.6, 1.1, 2.4, 0.0, 1.4, {"beam": 1.0}], ["safe", "w5", 10.2, 0.6, 2.4, 0.0, 1.5, {"beam": 1.0}],
	["bench", "w8", 4.4, 0.8, 2.5, 0.6, 1.6, {"beam": 1.0}], ["empty", "w8", 0.4, 0.8, 1.5, -1.57, 1.5, {"beam": 1.0}],
	["fire", "loco", 5.5, 1.0, 1.5, 1.57, 2.0, {}, -0.6], ["coat", "loco", 2.85, 1.3, 2.85, 0.0, 1.6, {}], ["mic", "loco", 3.45, 0.9, 2.55, 0.0, 1.5, {}], ["lever", "loco", 4.6, 0.8, 2.5, 0.0, 1.5, {}]]
func run(t: Node, only: String) -> void:
	var w := only.trim_prefix("props").trim_prefix("_"); var g: Node = t.game
	for q: Array in L:
		if w != "" and w != q[1] and w != q[0] and not (w == "items" and q[1] == "items"): continue
		if w == "" and q[1] == "items" and false: continue
		var room: String = {"perron": "perron0", "items": "w7"}.get(q[1], q[1])
		for v: Array in [["a", 0.0, 0.0], ["b", 1.05, 0.12], ["c", 0.35, 0.85]]:
			var ya: float = q[5] + v[1] * (q[8] if q.size() > 8 else 1.0); var d: float = q[6]; var h: float = d * sin(v[2]); var r: float = d * cos(v[2])
			var y: float = q[3] + h; if y > 2.38 and room != "perron0": r *= maxf(0.35, (2.38 - q[3]) / maxf(h, 0.01)) ; y = 2.38
			var x: float = q[2] - sin(ya) * r; var z: float = q[4] - cos(ya) * r; var pi := atan2(q[3] - y, Vector2(q[2] - x, q[4] - z).length())
			g.set_shot({"room": room, "wide": true, "actors": [], "st": q[7], "cam": g.still(x, y, z, ya, pi, 0.95)}); await t.snap("%s_%s" % [q[0], v[0]], 5)
