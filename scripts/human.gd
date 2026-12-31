class_name Human
extends Node3D
## Người có xương (khuỷu, gối, cổ chân) với chuyển động viết bằng mã.

var bones := {}
var skel: Skeleton3D
var inner: Node3D
var phase := randf() * 6.0
var idle := randf() * 6.0
var size := 1.0

func setup(look: String) -> Human:
	var l: Dictionary = Data.looks[look]
	inner = Node3D.new()
	add_child(inner)
	skel = Skeleton3D.new()
	inner.add_child(skel)
	for b in Data.info.bones:
		var i := skel.add_bone(b.name)
		bones[b.name] = i
		if b.parent != null:
			skel.set_bone_parent(i, bones[b.parent])
		skel.set_bone_rest(i, Transform3D(Basis(), Vector3(b.pos[0], b.pos[1], b.pos[2])))
	skel.reset_bone_poses()
	var mi := MeshInstance3D.new()
	mi.mesh = Data.mesh(l.geo)
	mi.material_override = Data.shared("h_" + look, "lit", {"tex": Data.tex("h_" + look), "self_light": 0.11})
	skel.add_child(mi)
	mi.skin = skel.create_skin_from_rest_transforms()
	mi.skeleton = NodePath("..")
	size = l.scale
	scale = Vector3.ONE * size
	return self

func _rot(bone: String, x: float, y := 0.0, z := 0.0) -> void:
	skel.set_bone_pose_rotation(bones[bone], Quaternion.from_euler(Vector3(x, y, z)) if y == 0.0 and z == 0.0
		else Basis.from_euler(Vector3(x, y, z), EULER_ORDER_XYZ).get_rotation_quaternion())

func animate(dt: float, speed: float, sit := false, down := 0.0, punch := 0.0, aim := false, two := false, wave := false) -> void:
	var moving := speed > 0.15
	if moving:
		phase += dt * (2.4 + speed * 1.15)
	idle += dt
	var amp := minf(1.05, 0.22 + speed * 0.13) if moving else 0.0
	var run := clampf((speed - 2.5) / 3.0, 0.0, 1.0)
	var s := sin(phase)
	var c := cos(phase)
	var sw := s * amp
	var breathe := sin(idle * 1.7) * 0.015
	var ll := sw * 0.9
	var lr := -sw * 0.9
	var kl := maxf(0.0, -c) * amp * (1.2 + run * 0.7) + 0.06 if moving else 0.02
	var kr := maxf(0.0, c) * amp * (1.2 + run * 0.7) + 0.06 if moving else 0.02
	var al := -sw * 0.8
	var ar := sw * 0.8
	var zl := 0.07 + breathe
	var zr := -0.07 - breathe
	var el := -0.14 - amp * 0.2 - run * 1.15
	var er := el
	var spine := run * 0.16 + breathe * 0.4
	var twist := sw * 0.1
	var head := -run * 0.1
	var lift := absf(c) * amp * 0.045 if moving else 0.0
	var spread := 0.0
	if sit:
		ll = -1.45
		lr = -1.45
		kl = 1.3
		kr = 1.3
		al = -0.85
		ar = -0.85
		el = -0.55
		er = -0.55
		zl = 0.05
		zr = -0.05
		spine = 0.12
		twist = 0.0
		head = -0.08
		lift = -0.12
		spread = 0.14
	if punch > 0.0:
		var k := sin((1.0 - punch) * PI)
		ar = -k * 1.55 + 0.35 * punch * (1.0 - k)
		er = -2.1 * (1.0 - k) - 0.1
		al = -0.7
		el = -1.9
		zr = 0.06
		twist = 0.3 * k - 0.1
		spine = 0.1
	if aim:
		ar = -PI / 2.0
		er = 0.0
		zr = 0.0
		twist = 0.0
		if two:
			al = -1.15
			zl = -0.55
			el = -0.65
	if wave:
		al = -2.75
		zl = 0.35
		el = -0.5 + sin(Time.get_ticks_msec() * 0.009) * 0.45
	_rot("legL", ll, 0.0, spread)
	_rot("legR", lr, 0.0, -spread)
	_rot("shinL", kl)
	_rot("shinR", kr)
	_rot("footL", -kl * 0.25)
	_rot("footR", -kr * 0.25)
	_rot("armL", al, 0.0, zl)
	_rot("armR", ar, 0.0, zr)
	_rot("foreL", el)
	_rot("foreR", er)
	_rot("spine", spine * 0.5, twist)
	_rot("chest", spine * 0.5 + breathe, twist)
	_rot("neck", head, -twist)
	_rot("head", 0.0, -twist * 0.8)
	_rot("hips", 0.0, -twist * 0.9)
	skel.set_bone_pose_position(bones.hips, Vector3(0, 0.95 + (0.0 if down > 0.0 else lift), 0))
	inner.rotation.x = -PI / 2.0 * down
	inner.position.y = 0.14 * down if down > 0.0 else 0.0

var _gun: BoneAttachment3D
var _gun_id := "fists"
static var _guns := {}

static func _gun_mesh(id: String) -> ArrayMesh:
	if _guns.has(id):
		return _guns[id]
	var c := "#1b1e25"
	var parts := []
	match id:
		"pistol": parts = [[0, -0.72, 0.06, 0.05, 0.23, 0.07, c], [0, -0.63, 0.005, 0.045, 0.06, 0.12, c]]
		"smg": parts = [[0, -0.78, 0.06, 0.075, 0.36, 0.1, c], [0, -0.74, -0.06, 0.045, 0.07, 0.19, c], [0, -1.0, 0.07, 0.03, 0.09, 0.03, "#555b66"]]
		"shotgun": parts = [[0, -0.92, 0.07, 0.06, 0.68, 0.065, c], [0, -0.84, 0.01, 0.075, 0.21, 0.06, "#7a4a2a"], [0, -0.56, -0.01, 0.06, 0.19, 0.1, "#7a4a2a"]]
		_: parts = [[0, -0.9, 0.06, 0.065, 0.66, 0.09, c], [0, -0.8, -0.07, 0.045, 0.08, 0.19, c], [0, -0.78, 0.13, 0.035, 0.23, 0.045, "#c9a24a"], [0, -1.27, 0.07, 0.026, 0.13, 0.026, "#555b66"]]
	var mesh := ArrayMesh.new()
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for p in parts:
		var box := BoxMesh.new()
		box.size = Vector3(p[3], p[4], p[5])
		var a := box.get_mesh_arrays()
		var col := Color(p[6]).srgb_to_linear()
		var at := Vector3(p[0], p[1], p[2])
		for i in a[Mesh.ARRAY_INDEX]:
			st.set_color(col)
			st.set_normal(a[Mesh.ARRAY_NORMAL][i])
			st.set_uv(Vector2.ZERO)
			st.add_vertex(a[Mesh.ARRAY_VERTEX][i] + at)
	st.commit(mesh)
	_guns[id] = mesh
	return mesh

func set_gun(id: String) -> void:
	if id == _gun_id:
		return
	_gun_id = id
	if _gun != null:
		_gun.queue_free()
		_gun = null
	if id == "fists":
		return
	_gun = BoneAttachment3D.new()
	_gun.bone_name = "handR"
	skel.add_child(_gun)
	var mi := MeshInstance3D.new()
	mi.mesh = _gun_mesh(id)
	mi.material_override = Data.shared("solid", "lit")
	mi.position = Vector3(0, 0.55, 0)
	_gun.add_child(mi)
