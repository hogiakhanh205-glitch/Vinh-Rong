class_name Data
extends RefCounted
## Đọc hình khối, ảnh phủ và dữ liệu va chạm đã chuyển từ bản web.

static var info: Dictionary
static var bin: PackedByteArray
static var _meshes := {}
static var _mats := {}
static var looks := {}

static func load_all() -> void:
	if not info.is_empty():
		return
	info = JSON.parse_string(FileAccess.get_file_as_string("res://data/models.json"))
	bin = FileAccess.get_file_as_bytes("res://data/models.bin")
	for l in info.looks:
		looks[l.key] = l

static func _raw(ref: Array) -> PackedByteArray:
	return bin.slice(int(ref[0]), int(ref[0]) + int(ref[1]))

static func mesh(geo: Dictionary) -> ArrayMesh:
	var key := int(geo.pos[0])
	if _meshes.has(key):
		return _meshes[key]
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = _raw(geo.pos).to_vector3_array()
	a[Mesh.ARRAY_NORMAL] = _raw(geo.nor).to_vector3_array()
	a[Mesh.ARRAY_INDEX] = _raw(geo.idx).to_int32_array()
	if geo.has("uv"):
		a[Mesh.ARRAY_TEX_UV] = _raw(geo.uv).to_vector2_array()
	if geo.has("col"):
		a[Mesh.ARRAY_COLOR] = _raw(geo.col).to_color_array()
	if geo.has("bones"):
		a[Mesh.ARRAY_BONES] = _raw(geo.bones).to_int32_array()
		a[Mesh.ARRAY_WEIGHTS] = _raw(geo.weights).to_float32_array()
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	_meshes[key] = m
	return m

static func tex(name: String) -> Texture2D:
	return load("res://data/tex/%s.png" % name)

static func shader_mat(shader: String, params := {}) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/%s.gdshader" % shader)
	for k in params:
		m.set_shader_parameter(k, params[k])
	return m

static func shared(key: String, shader: String, params := {}) -> ShaderMaterial:
	if not _mats.has(key):
		_mats[key] = shader_mat(shader, params)
	return _mats[key]

static func v3(c: Color) -> Vector3:
	return Vector3(c.r, c.g, c.b)
