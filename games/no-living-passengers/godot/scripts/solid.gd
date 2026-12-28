class_name Solid extends RefCounted
## Объёмные вещи. Сетки собирает art/solid.js и art/world.js, здесь они только распаковываются (без циклов по вершинам, поэтому грузятся мгновенно) и держатся в памяти: одна и та же вещь — одна сетка.
## Имя сетки: «текстура», «текстура!» — светится сама, «текстура^» — освещена ровно (плоский лист, нормаль 0), «ink» — чёрный контур по силуэту, «имя~train» — часть, которая едет вместе с поездом.
static var EDGE: Shader = preload("res://shaders/edge.gdshader")
static var MESH := {}

static func mesh(ref: Array, glow: bool, flat := false) -> ArrayMesh:
	var k := int(ref[0])
	if MESH.has(k): return MESH[k]
	var b := Marshalls.base64_to_raw(D.W.mesh[k]).decompress(int(ref[1]), FileAccess.COMPRESSION_DEFLATE); var n := b.decode_s32(0); var o := 8; var a := []; a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = b.slice(o, o + n * 12).to_vector3_array(); o += n * 12; a[Mesh.ARRAY_NORMAL] = b.slice(o, o + n * 12).to_vector3_array(); o += n * 12
	a[Mesh.ARRAY_TEX_UV] = b.slice(o, o + n * 8).to_vector2_array(); o += n * 8; a[Mesh.ARRAY_INDEX] = b.slice(o).to_int32_array()
	var c := PackedColorArray(); c.resize(n); c.fill(Color(1, 1, 0) if glow else Color(1, 1, 1) if flat else Color(0, 0, 0)); a[Mesh.ARRAY_COLOR] = c   # R — ровный свет, G — светится сама
	if glow or flat: var up := PackedVector3Array(); up.resize(n); up.fill(Vector3.UP); a[Mesh.ARRAY_NORMAL] = up
	var m := ArrayMesh.new(); m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a); MESH[k] = m; return m

## одна сетка с её краской; mats — сюда складываются материалы, которым world.gd каждый кадр задаёт свет
static func piece(key: String, ref: Array, mats: Array[ShaderMaterial]) -> MeshInstance3D:
	var glow := key.ends_with("!"); var even := key.ends_with("^"); var t := key.trim_suffix("!").trim_suffix("^").get_slice("~", 0); var i := MeshInstance3D.new(); i.mesh = mesh(ref, glow, even); var m: ShaderMaterial
	if t == "ink": m = ShaderMaterial.new(); m.shader = EDGE; i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else: m = Fig.mat(Fig.img("res://tex/%s.png" % t)); m.set_meta("lamp", t == "lampg"); mats.append(m)
	if t in ["shade", "snowt"] or glow: i.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	i.material_override = m; return i

## вещь целиком: дверь, замок, ключ, страница, свёрток, метка (комнаты «prop_…» в data/world.json); начало координат — точка опоры
static func prop(n: String, mats: Array[ShaderMaterial]) -> Node3D:
	var r := Node3D.new(); var s: Dictionary = D.W.rooms["prop_" + n].s
	for k: String in s: r.add_child(piece(k, s[k], mats))
	return r
