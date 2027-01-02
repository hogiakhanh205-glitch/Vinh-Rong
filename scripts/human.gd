class_name Human
extends Node3D
## Người có xương (khuỷu, gối, cổ chân) với chuyển động viết bằng mã.

var bones := {}
var skel: Skeleton3D
var inner: Node3D
var phase := randf() * 6.0
var idle := randf() * 6.0
var size := 1.0
var kind := ""                # tên bộ dạng ("khai", "linh"...)

# ---- diễn xuất: cử chỉ đè lên dáng đi đứng ----
var gest := ""                # tên cử chỉ (xem gesture.gd)
var gest_t := 0.0
var gest_len := 0.0           # 0 = giữ tới khi đổi
var gest_arg: Variant = null  # bạn diễn (Human) hoặc điểm trong thế giới
var nod := ""                 # "nod" gật · "shake" lắc · "down" cúi · "up" hất
var nod_t := 0.0
var talking := false
var watch: Variant = null     # Human hoặc Vector3 đang được nhìn theo
var _over := {}               # kênh -> [trọng số, giá trị]
var _look := Vector2.ZERO
var _held := {}               # "R"/"L" -> [tên đồ, BoneAttachment3D]
static var _props := {}

func setup(look: String) -> Human:
	kind = look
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
	if down == 0.0 and (gest != "" or nod != "" or talking or watch != null or not _over.is_empty() or _look != Vector2.ZERO):
		_overlay(dt)

# ---------- diễn xuất ----------
func act(name: String, secs := 0.0, arg: Variant = null) -> void:
	gest = name
	gest_t = 0.0
	gest_len = secs
	gest_arg = arg

func nod_head(name: String) -> void:
	nod = name
	nod_t = 0.0

## Thôi diễn; phần thân trở lại dáng thường (đầu và tay hạ xuống từ từ).
func calm() -> void:
	act("")
	nod = ""
	talking = false
	watch = null

## Bỏ hẳn mọi dáng đang đè lên (dùng khi đặt người sang chỗ khác).
func reset_pose() -> void:
	calm()
	_over.clear()
	_look = Vector2.ZERO

static func _q(e: Vector3) -> Quaternion:
	return Basis.from_euler(e, EULER_ORDER_XYZ).get_rotation_quaternion()

# giá trị hiện tại của một kênh, để cử chỉ mới bắt đầu từ đúng chỗ tay đang ở
func _now(key: String, to: Variant) -> Variant:
	match key:
		"r":
			return skel.get_bone_global_pose(bones.handR).origin
		"l":
			return skel.get_bone_global_pose(bones.handL).origin
		"rp", "lp":
			return to
		"y":
			return 0.0
	return skel.get_bone_pose_rotation(bones[key]).get_euler(EULER_ORDER_XYZ)

func _overlay(dt: float) -> void:
	var spec := {}
	if gest != "":
		gest_t += dt
		if gest_len > 0.0 and gest_t >= gest_len:
			gest = ""
			gest_arg = null
		else:
			spec = Gesture.pose(self, gest, gest_t, gest_arg)
	for key in spec:
		var e: Array = _over.get(key, [])
		if e.is_empty():
			e = [0.0, _now(key, spec[key])]
			_over[key] = e
		e[0] = move_toward(e[0], 1.0, dt * 4.0)
		e[1] = lerp(e[1], spec[key], 1.0 - exp(-13.0 * dt))
	for key in _over.keys():
		if not spec.has(key):
			var e: Array = _over[key]
			e[0] = move_toward(e[0], 0.0, dt * 3.0)
			if e[0] <= 0.0:
				_over.erase(key)
	for key in _over:
		if key == "r" or key == "l" or key == "rp" or key == "lp":
			continue
		var e: Array = _over[key]
		var w := smoothstep(0.0, 1.0, e[0])
		if key == "y":
			var at := skel.get_bone_pose_position(bones.hips)
			skel.set_bone_pose_position(bones.hips, at + Vector3(0, e[1] * w, 0))
		else:
			var b: int = bones[key]
			skel.set_bone_pose_rotation(b, skel.get_bone_pose_rotation(b).slerp(_q(e[1]), w))
	_head(dt)
	_arm("R", "r", "rp")
	_arm("L", "l", "lp")

func _head(dt: float) -> void:
	var want := Vector2.ZERO
	if watch != null:
		var at: Variant = null
		if typeof(watch) == TYPE_VECTOR3:
			at = watch
		elif is_instance_valid(watch):
			at = watch.global_position + Vector3(0, 1.62 * watch.size, 0)
		else:
			watch = null
		if at != null:
			var l: Vector3 = skel.global_transform.affine_inverse() * at
			var flat := Vector2(l.x, l.z).length()
			var side := atan2(l.x, l.z)
			if flat > 0.1 and absf(side) < 2.3:
				want = Vector2(clampf(side, -1.1, 1.1), clampf(-atan2(l.y - 1.66, flat), -0.45, 0.4))
	_look = _look.lerp(want, 1.0 - exp(-7.0 * dt))
	if want == Vector2.ZERO and _look.length() < 0.004:
		_look = Vector2.ZERO
	var add := Vector3(_look.y, _look.x, 0)
	if talking:
		add.x += sin(idle * 9.0) * 0.045 + sin(idle * 3.2) * 0.035
		add.y += sin(idle * 1.9) * 0.07
	if nod != "":
		nod_t += dt
		var fade := maxf(0.0, 1.0 - nod_t / 1.3)
		match nod:
			"nod":
				add.x += sin(nod_t * 10.0) * 0.26 * fade
			"shake":
				add.y += sin(nod_t * 11.0) * 0.42 * fade
			"down":
				add.x += 0.36 * sin(minf(1.0, nod_t / 0.5) * PI / 2.0)
			"up":
				add.x -= 0.3 * sin(minf(1.0, nod_t / 0.4) * PI / 2.0)
		if (nod == "nod" or nod == "shake") and fade == 0.0:
			nod = ""
	if add == Vector3.ZERO:
		return
	for part in [["neck", 0.45], ["head", 0.55]]:
		var b: int = bones[part[0]]
		skel.set_bone_pose_rotation(b, skel.get_bone_pose_rotation(b) * _q(add * part[1]))

func _arm(side: String, key: String, pole: String) -> void:
	if not _over.has(key):
		return
	var w := smoothstep(0.0, 1.0, _over[key][0])
	var hint: Vector3 = _over[pole][1] if _over.has(pole) else (Gesture.POLE_R if side == "R" else Gesture.POLE_L)
	var q := _reach(side, _over[key][1], hint)
	var a: int = bones["arm" + side]
	var f: int = bones["fore" + side]
	skel.set_bone_pose_rotation(a, skel.get_bone_pose_rotation(a).slerp(q[0], w))
	skel.set_bone_pose_rotation(f, skel.get_bone_pose_rotation(f).slerp(q[1], w))

## Động học ngược hai khớp: góc vai và khuỷu để cổ tay tới được `target`
## (khung xương), khuỷu chĩa về phía `pole`.
func _reach(side: String, target: Vector3, pole: Vector3) -> Array:
	var chest := skel.get_bone_global_pose(bones.chest)
	var shoulder: Vector3 = chest * skel.get_bone_rest(bones["arm" + side]).origin
	var upper: Vector3 = skel.get_bone_rest(bones["fore" + side]).origin
	var lower: Vector3 = skel.get_bone_rest(bones["hand" + side]).origin
	var l1 := upper.length()
	var l2 := lower.length()
	var to := target - shoulder
	var d := clampf(to.length(), absf(l1 - l2) + 0.02, l1 + l2 - 0.004)
	var u := to.normalized() if to.length() > 0.001 else Vector3.DOWN
	var cos_a := clampf((l1 * l1 + d * d - l2 * l2) / (2.0 * l1 * d), -1.0, 1.0)
	var n := pole - u * pole.dot(u)
	if n.length() < 0.01:
		n = Vector3.BACK - u * u.z
	n = n.normalized()
	var up_dir := u * cos_a + n * sqrt(1.0 - cos_a * cos_a)
	var elbow := shoulder + up_dir * l1
	var low_dir := (shoulder + u * d - elbow).normalized()
	# khung cánh tay trên: trục -Y dọc cánh tay, +Z quay về phía cẳng tay gập
	var front := low_dir - up_dir * low_dir.dot(up_dir)
	if front.length() < 0.05:
		front = -n - up_dir * (-n).dot(up_dir)
	front = front.normalized()
	var aim := Basis((-up_dir).cross(front), -up_dir, front)
	var ry := -upper.normalized()
	var rz := (Vector3.BACK - ry * ry.z).normalized()
	var rest := Basis(ry.cross(rz), ry, rz)
	var shoulder_q := (aim * rest.inverse()).get_rotation_quaternion()
	var q1 := chest.basis.get_rotation_quaternion().inverse() * shoulder_q
	var q2 := Quaternion(lower.normalized(), (shoulder_q.inverse() * low_dir).normalized())
	return [q1, q2]

# ---------- đồ cầm tay ----------
func holding(hand := "R") -> String:
	return _held[hand][0] if _held.has(hand) else ""

func hold(id: String, hand := "R") -> void:
	if holding(hand) == id:
		return
	if _held.has(hand):
		_held[hand][1].queue_free()
		_held.erase(hand)
	if id == "":
		return
	var at := BoneAttachment3D.new()
	at.bone_name = "hand" + hand
	skel.add_child(at)
	at.add_child(prop_node(id))
	_held[hand] = [id, at]

## Một món đồ dựng bằng khối hộp, gốc nằm ở lòng bàn tay.
static func prop_node(id: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.material_override = Data.shared("solid", "lit")
	if id in ["pistol", "smg", "shotgun", "rifle"]:
		mi.mesh = _gun_mesh(id)
		mi.position = Vector3(0, 0.55, 0)
		return mi
	mi.position = Vector3(0, -0.085, 0.02)
	if not _props.has(id):
		var parts := []
		match id:
			"paper": parts = [[0, -0.07, 0, 0.19, 0.25, 0.008, "#ece7da"], [0.03, -0.13, 0, 0.06, 0.05, 0.012, "#c8303c"], [0, -0.02, 0, 0.13, 0.015, 0.012, "#55555c"], [0, -0.055, 0, 0.13, 0.015, 0.012, "#55555c"]]
			"card": parts = [[0, -0.045, 0.01, 0.1, 0.064, 0.012, "#ffc62e"], [-0.015, -0.045, 0.011, 0.03, 0.04, 0.014, "#7a5200"]]
			"radio": parts = [[0, -0.02, 0.01, 0.065, 0.13, 0.045, "#14161c"], [0.02, 0.09, 0.01, 0.012, 0.1, 0.012, "#30343e"], [0, 0.005, 0.035, 0.04, 0.02, 0.008, "#2ee6c5"]]
			"phone": parts = [[0, -0.03, 0.01, 0.07, 0.135, 0.016, "#101218"], [0, -0.03, 0.019, 0.056, 0.11, 0.004, "#5fb8ff"]]
			"money": parts = [[0, -0.03, 0.02, 0.17, 0.085, 0.075, "#4f9d69"], [0, -0.03, 0.02, 0.045, 0.089, 0.079, "#e8e1c8"]]
			"book": parts = [[0, -0.06, 0.02, 0.17, 0.23, 0.045, "#121317"], [0.035, -0.06, 0.02, 0.022, 0.232, 0.05, "#c8303c"]]
			"bag": parts = [[0, -0.19, 0, 0.19, 0.19, 0.44, "#27314f"], [0, -0.07, 0, 0.02, 0.07, 0.17, "#11151f"], [0, -0.18, 0, 0.196, 0.035, 0.446, "#c9a24a"]]
			"cig": parts = [[0, -0.02, 0.05, 0.012, 0.012, 0.075, "#f2efe6"], [0, -0.02, 0.092, 0.014, 0.014, 0.012, "#ff7a2f"]]
			"sticks": parts = [[-0.012, -0.05, 0.05, 0.007, 0.007, 0.2, "#8a5a2c"], [0.012, -0.05, 0.05, 0.007, 0.007, 0.2, "#8a5a2c"]]
			"bowl": parts = [[0, 0, 0, 0.17, 0.065, 0.17, "#e9eef6"], [0, 0.036, 0, 0.14, 0.012, 0.14, "#f0c56a"], [0.03, 0.046, 0.02, 0.05, 0.014, 0.05, "#c8503c"], [-0.035, 0.046, -0.02, 0.04, 0.012, 0.05, "#5aa05a"]]
			"stool": parts = [[0, 0.37, 0, 0.34, 0.05, 0.34, "#d8323c"], [-0.13, 0.17, -0.13, 0.045, 0.35, 0.045, "#d8323c"], [0.13, 0.17, -0.13, 0.045, 0.35, 0.045, "#d8323c"], [-0.13, 0.17, 0.13, 0.045, 0.35, 0.045, "#d8323c"], [0.13, 0.17, 0.13, 0.045, 0.35, 0.045, "#d8323c"]]
		_props[id] = box_mesh(parts)
	mi.mesh = _props[id]
	return mi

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
	_guns[id] = box_mesh(parts)
	return _guns[id]

static func box_mesh(parts: Array) -> ArrayMesh:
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
