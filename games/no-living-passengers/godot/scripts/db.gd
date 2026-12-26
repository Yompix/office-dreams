extends Node
## Тексты, комнаты, люди, настройки и сохранения.
var S: Dictionary
var W: Dictionary
var PEOPLE: Dictionary
var PARTS: Dictionary
var cfg := {"snd": 4, "mus": 4, "voi": 4, "ori": 0, "look": 3, "slow": 0, "scare": 1, "jit": 1, "vib": 1, "big": 0, "win": 1}
var args := {}
var web := OS.has_feature("web")
var mob := OS.has_feature("mobile") or OS.has_feature("web_android") or OS.has_feature("web_ios")  # телефон, в том числе в браузере

func _enter_tree() -> void:
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		args[kv[0]] = kv[1] if kv.size() > 1 else "1"
	S = rj("res://data/story.json"); W = rj("res://data/world.json"); PEOPLE = rj("res://data/people.json"); PARTS = rj("res://data/parts.json")
	var c = load_k("cfg")
	if c is Dictionary: cfg.merge(c, true)
	if web: cfg.win = 0  # полный экран браузер даёт только по щелчку

func rj(p: String) -> Variant:
	if not FileAccess.file_exists(p): return null
	return JSON.parse_string(FileAccess.get_file_as_string(p))

func load_k(k: String) -> Variant: return rj("user://%s.json" % k)

func save_k(k: String, v: Variant) -> void:
	if args.has("bot") and k != "cfg": return
	if v == null: DirAccess.remove_absolute("user://%s.json" % k); sync(); return
	var f := FileAccess.open("user://%s.tmp" % k, FileAccess.WRITE)
	if f == null: return
	f.store_string(JSON.stringify(v)); f.close()
	DirAccess.rename_absolute("user://%s.tmp" % k, "user://%s.json" % k); sync()
func sync() -> void: if web: JavaScriptBridge.force_fs_sync()  # иначе вкладку закроют раньше, чем браузер запишет

func save_cfg() -> void: save_k("cfg", cfg)

func pal(n: String) -> Array: return (W.pal[n] as Array).map(func(c): return Color(c))

static func money(n: int) -> String:
	var a := absi(n) % 100; var b := a % 10
	return "%d %s" % [n, "лютов" if a > 10 and a < 20 or b == 0 or b > 4 else "лют" if b == 1 else "люта"]
