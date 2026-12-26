class_name Wait extends RefCounted
## Ожидание одного ответа: val() дождётся done(v), даже если ответ пришёл раньше.
signal hit
var fin := false
var v: Variant
func done(x: Variant = null) -> void:
	if fin: return
	fin = true; v = x; hit.emit()
func val() -> Variant:
	if not fin: await hit
	return v
