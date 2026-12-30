class_name Vehicle
extends Node3D
## Xe: vật lý lái chuyển nguyên từ bản web.

var world: World
var spec: Dictionary
var type: String
var lean: Node3D
var chassis: Node3D
var wheels: Array[Node3D] = []
var steer_pivots: Array[Node3D] = []
var x := 0.0
var z := 0.0
var y := 0.0
var heading := 0.0
var vx := 0.0
var vz := 0.0
var vy := 0.0
var air := 0.0
var speed := 0.0
var steer_vis := 0.0
var throttle := 0.0
var brake := 0.0
var steer := 0.0
var hand := false
var mode := "parked"   # parked | player | traffic | stun
var keep := false
var rider: Human
var route := {}
var stun_t := 0.0
var ramp = null
var ramp_speed := 0.0
var crash := 0.0       # va chạm mạnh nhất trong khung hình, để phát tiếng và rung

static func make(w: World, kind: String, px: float, pz: float, h: float, color := "") -> Vehicle:
	var options: Array = Data.info.vehicles.filter(func(v): return v.type == kind and (color == "" or v.color == color))
	var d: Dictionary = options[randi() % options.size()]
	var v := Vehicle.new()
	v.world = w
	v.type = kind
	v.spec = d.spec
	v.x = px
	v.z = pz
	v.heading = h
	v.y = w.ground_y(px, pz)
	v.lean = Node3D.new()
	v.chassis = Node3D.new()
	v.add_child(v.lean)
	v.lean.add_child(v.chassis)
	v.chassis.add_child(_part(d.body, "paint"))
	v.chassis.add_child(_part(d.light, "glow"))
	var wheel_mesh := Data.mesh(d.wheel)
	for wd in d.wheels:
		var pivot := Node3D.new()
		pivot.position = Vector3(wd[0], wd[1], wd[2])
		var mi := MeshInstance3D.new()
		mi.mesh = wheel_mesh
		mi.material_override = Data.shared("paint", "paint")
		pivot.add_child(mi)
		v.lean.add_child(pivot)
		v.wheels.append(mi)
		if wd[3]:
			v.steer_pivots.append(pivot)
	v.sync(0.0)
	return v

static func _part(geo: Dictionary, shader: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Data.mesh(geo)
	mi.material_override = Data.shared(shader, shader)
	return mi

func is_bike() -> bool:
	return spec.get("bike", false)

func radius() -> float:
	return 0.5 if is_bike() else spec.w / 2.0

func half_len() -> float:
	return 0.35 if is_bike() else spec.l / 2.0 - spec.w / 2.0

func add_rider() -> void:
	rider = Human.new().setup("rider%d" % (randi() % 4))
	rider.position = Vector3(0, 0, -0.28)
	lean.add_child(rider)
	rider.animate(0.0, 0.0, true)

func update(dt: float) -> void:
	var fx := sin(heading)
	var fz := cos(heading)
	var rx := -fz
	var rz := fx
	var vf := vx * fx + vz * fz
	var vr := vx * rx + vz * rz
	if air <= 0.0:
		var top: float = spec.max
		if throttle > 0.0:
			if vf < -0.5:
				vf += 28.0 * dt
			else:
				vf += spec.accel * throttle * maxf(0.0, 1.0 - pow(vf / top, 2)) * dt
		if brake > 0.0:
			if vf > 0.6:
				vf -= 30.0 * brake * dt
			else:
				vf = maxf(vf - spec.accel * 0.6 * brake * dt, -top * 0.3)
		if throttle == 0.0 and brake == 0.0:
			vf = move_toward(vf, 0.0, (1.6 + absf(vf) * 0.2) * dt)
		if hand:
			vf = move_toward(vf, 0.0, 7.0 * dt)
		vr *= exp(-(1.6 if hand else float(spec.grip)) * dt)
		var k := clampf(absf(vf) / 7.0, 0.0, 1.0) * (-1.0 if vf < 0.0 else 1.0)
		var rate: float = spec.turn * (1.0 - 0.4 * clampf(absf(vf) / top, 0.0, 1.0)) * (1.45 if hand else 1.0)
		heading -= steer * rate * k * dt
	vx = fx * vf + rx * vr
	vz = fz * vf + rz * vr
	speed = vf
	var steps := maxi(1, ceili(Vector2(vx, vz).length() * dt / 0.6))
	for i in steps:
		x += vx * dt / steps
		z += vz * dt / steps
		_collide()
	_vertical(dt)

func _collide() -> void:
	var fx := sin(heading)
	var fz := cos(heading)
	for o in [half_len(), -half_len()]:
		var p := Vector2(x + fx * o, z + fz * o)
		var res := world.push_out(p, radius(), y + 0.3)
		var n: Vector2 = res[1]
		if n == Vector2.ZERO:
			continue
		var q: Vector2 = res[0]
		x += q.x - p.x
		z += q.y - p.y
		var vn := vx * n.x + vz * n.y
		if vn < 0.0:
			vx -= 1.25 * vn * n.x
			vz -= 1.25 * vn * n.y
			var torque: float = (fz * o) * (n.x * -vn) - (fx * o) * (n.y * -vn)
			heading += clampf(torque * 0.004, -0.04, 0.04)
			crash = maxf(crash, -vn)
	var b := world.clamp_bounds(Vector2(x, z))
	if b != Vector2(x, z):
		x = b.x
		z = b.y
		vx *= 0.5
		vz *= 0.5

func _vertical(dt: float) -> void:
	var ground := world.ground_y(x, z)
	if air <= 0.0:
		for r in world.ramps:
			var dx: float = x - r.x
			var dz: float = z - r.z
			var u: float = dx * r.dx + dz * r.dz
			var s: float = -dx * r.dz + dz * r.dx
			if u >= 0.0 and u <= r.len and absf(s) <= r.w / 2.0:
				var fwd: float = vx * r.dx + vz * r.dz
				if fwd > 0.0:
					y = ground + u / r.len * r.h
					ramp = r
					ramp_speed = fwd
					return
		if ramp != null:
			var r: Dictionary = ramp
			ramp = null
			if (x - r.x) * r.dx + (z - r.z) * r.dz > r.len - 0.8 and ramp_speed > 9.0:
				vy = ramp_speed * 0.34
				air = 0.001
				return
		y = lerpf(y, ground, 1.0 - exp(-18.0 * dt))
	else:
		air += dt
		vy -= 18.0 * dt
		y += vy * dt
		if y <= ground and vy < 0.0:
			air = 0.0
			y = ground
			vy = 0.0
			crash = maxf(crash, 9.0)

func sync(dt: float) -> void:
	position = Vector3(x, y, z)
	rotation.y = heading
	var spin: float = speed * dt / spec.r
	for w in wheels:
		w.rotation.x = fmod(w.rotation.x + spin, TAU) if absf(w.rotation.x) < TAU else 0.0
	steer_vis = lerpf(steer_vis, steer, 1.0 - exp(-9.0 * dt))
	for p in steer_pivots:
		p.rotation.y = -steer_vis * 0.42
	var v := clampf(absf(speed) / 20.0, 0.0, 1.0)
	if is_bike():
		lean.rotation.z = steer_vis * v * 0.5
	else:
		chassis.rotation.z = -steer_vis * v * 0.045
	lean.rotation.x = -clampf(vy * 0.025, -0.3, 0.3) if air > 0.0 else 0.0
