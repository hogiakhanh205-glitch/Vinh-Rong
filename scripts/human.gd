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

func animate(dt: float, speed: float, sit := false, down := 0.0) -> void:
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
