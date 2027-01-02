class_name Vehicle
extends Node3D
## Xe: vật lý lái, độ bền, cháy nổ, còi đèn và tự lái.

var g: Game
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
var landed := 0.0
var speed := 0.0
var steer_vis := 0.0
var throttle := 0.0
var brake := 0.0
var steer := 0.0
var hand := false
var color := ""
var driver := ""       # "" | player | npc
var ai := ""           # "" | rail | stun | parked | pursuit
var keep := false
var invuln := false
var no_damage := false
var ghost := false
var boost := 1.0
var by_player := false
var rider: Human
var route := {}
var stun_t := 0.0
var ramp = null
var ramp_speed := 0.0
var hp := 100.0
var dead := false
var removed := false
var smoke_t := 0.0
var boom_t := 0.0
var burn_t := 0.0
var siren_on := false
var stand_down := false
var deployed := false
var los := false
var los_t := 0.0
var wp = null
var reverse_t := 0.0
var stuck_t := 0.0
var cd := 0.0
var lamps: Array = []

static func make(game: Game, kind: String, px: float, pz: float, h: float, color := "") -> Vehicle:
	var options: Array = Data.info.vehicles.filter(func(v): return v.type == kind and (color == "" or v.color == color))
	if options.is_empty():
		options = Data.info.vehicles.filter(func(v): return v.type == kind)
	var d: Dictionary = options[randi() % options.size()]
	var v := Vehicle.new()
	v.g = game
	v.world = game.world
	v.type = kind
	v.spec = d.spec
	v.color = d.color
	v.hp = d.spec.hp
	v.x = px
	v.z = pz
	v.heading = h
	v.y = game.world.ground_y(px, pz)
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
	if kind == "sec":
		for side in [1.0, -1.0]:
			var lamp := U.part(U.box(0.34, 0.14, 0.3), U.glow_mat(Color("#551016") if side > 0 else Color("#101c4a")), Vector3(0.34 * side, float(d.spec.h) + 0.02, -0.2))
			v.chassis.add_child(lamp)
			v.lamps.append(lamp)
	game.add_child(v)
	game.vehicles.append(v)
	v.sync(0.0)
	return v

static func _part(geo: Dictionary, shader: String) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = Data.mesh(geo)
	mi.material_override = Data.shared(shader, shader)
	return mi

func pos() -> Vector2:
	return Vector2(x, z)

func is_bike() -> bool:
	return spec.get("bike", false)

func radius() -> float:
	return 0.5 if is_bike() else spec.w / 2.0

func half_len() -> float:
	return 0.35 if is_bike() else spec.l / 2.0 - spec.w / 2.0

func place(px: float, pz: float, h: float) -> void:
	x = px
	z = pz
	heading = h
	vx = 0.0
	vz = 0.0
	speed = 0.0
	vy = 0.0
	air = 0.0
	y = world.ground_y(px, pz)
	sync(0.0)

func remove() -> void:
	if removed:
		return
	removed = true
	if g.hero.vehicle == self:
		g.exit_vehicle(true)
	g.vehicles.erase(self)
	g.abandoned.erase(self)
	queue_free()

func controls(t: float, b: float, s: float, h := false) -> void:
	throttle = t
	brake = b
	steer = s
	hand = h

func damage(n: float) -> void:
	if dead or invuln or no_damage:
		return
	hp -= n
	if hp <= 0.0:
		hp = 0.0
		dead = true
		boom_t = 2.6 if driver == "player" else 1.4
		throttle = 0.0
		g.on_vehicle_dead(self)

func impact(v: float) -> void:
	if v < 6.0:
		return
	var mine := driver == "player"
	damage((v - 6.0) * (1.1 if mine else 2.2))
	var d := g.player_pos().distance_to(pos())
	g.sound.sfx("crash", v / 22.0 if mine else (1.0 - d / 50.0) * 0.6)
	if mine:
		g.shake_cam(minf(0.7, v / 40.0))
	if d < 80.0:
		g.combat.sparks(Vector3(x + sin(heading) * spec.l / 2.0, y + 0.7, z + cos(heading) * spec.l / 2.0), 4)

func rider_human() -> void:
	rider = Human.new().setup("rider%d" % (randi() % 4))
	rider.position = Vector3(0, 0, -0.28)
	lean.add_child(rider)
	rider.animate(0.0, 0.0, true)

func drop_rider() -> void:
	if rider != null:
		rider.queue_free()
		rider = null

func update(dt: float) -> void:
	if dead:
		_wreck(dt)
	if ai == "rail":
		return
	var fx := sin(heading)
	var fz := cos(heading)
	var rx := -fz
	var rz := fx
	var vf := vx * fx + vz * fz
	var vr := vx * rx + vz * rz
	if air <= 0.0:
		var top: float = spec.max
		if dead:
			vf = move_toward(vf, 0.0, 14.0 * dt)
		else:
			if throttle > 0.0:
				if vf < -0.5:
					vf += 28.0 * dt
				else:
					vf += spec.accel * throttle * maxf(0.0, 1.0 - pow(vf / (top * boost), 2)) * dt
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
		if driver == "player" and absf(vr) > 6.0 and randf() < 0.3:
			g.sound.sfx("skid", 0.7)
			g.combat.puff(Vector3(x - fx * 1.6, y + 0.3, z - fz * 1.6), {"color": Color("#cfd3da"), "size": 1.0, "grow": 3.0, "life": 0.6, "op": 0.35})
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
			impact(-vn)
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
			landed = air
			air = 0.0
			y = ground
			vy = 0.0
			if driver == "player":
				g.shake_cam(0.5)
				g.sound.sfx("crash", 0.5)

func _wreck(dt: float) -> void:
	smoke_t -= dt
	if smoke_t <= 0.0 and (boom_t > 0.0 or burn_t > 0.0):
		smoke_t = 0.16
		g.combat.puff(Vector3(x, y + 1.2, z), {"color": Color("#555a66") if boom_t > 0.0 else Color("#23252c"), "size": 1.2, "grow": 3.0, "life": 1.3, "vy": 2.4, "op": 0.6})
	if boom_t > 0.0:
		boom_t -= dt
		if boom_t <= 0.0:
			g.combat.explosion(Vector3(x, y + 0.8, z), self)
			var burnt := U.glow_mat(Color("#141417"))
			for mi in chassis.find_children("*", "MeshInstance3D", true, false):
				mi.material_override = burnt
			burn_t = 14.0
	elif burn_t > 0.0:
		burn_t -= dt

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
	if not lamps.is_empty():
		var on := (Time.get_ticks_msec() / 180) % 2 if siren_on else -1
		lamps[0].material_override.albedo_color = Color("#ff2438") if on == 0 else Color("#551016")
		lamps[1].material_override.albedo_color = Color("#2a6bff") if on == 1 else Color("#101c4a")

## Lái tự động đến một điểm.
func drive_to(tx: float, tz: float, want: float, dt: float) -> void:
	var d := U.diff(atan2(tx - x, tz - z), heading)
	if reverse_t > 0.0:
		reverse_t -= dt
		controls(0.0, 1.0, clampf(d * 2.0, -1.0, 1.0))
		return
	steer = clampf(-d * 2.2, -1.0, 1.0)
	var slow := minf(want, 10.0) if absf(d) > 0.7 else want
	throttle = 1.0 if speed < slow else 0.0
	brake = 0.8 if speed > slow + 4.0 else 0.0
	hand = false
	stuck_t = stuck_t + dt if absf(speed) < 1.2 and want > 2.0 else 0.0
	if stuck_t > 1.6:
		stuck_t = 0.0
		reverse_t = 1.1

func _circles() -> Array:
	var f := Vector2(sin(heading), cos(heading)) * half_len()
	return [pos() + f, pos() - f]

## Va chạm giữa các xe và giữa xe với người.
static func collide(game: Game) -> void:
	var list := game.vehicles
	for i in list.size():
		var a: Vehicle = list[i]
		for j in range(i + 1, list.size()):
			var b: Vehicle = list[j]
			if absf(a.x - b.x) > 7.0 or absf(a.z - b.z) > 7.0 or absf(a.y - b.y) > 1.8:
				continue
			if (a.ai == "rail" and b.ai == "rail") or a.ghost or b.ghost:
				continue
			var least := a.radius() + b.radius()
			var best := least
			var n := Vector2.ZERO
			for s: Vector2 in a._circles():
				for t: Vector2 in b._circles():
					var d := s.distance_to(t)
					if d < best:
						best = d
						n = (s - t) / maxf(d, 0.001)
			if n == Vector2.ZERO:
				continue
			game.traffic.hit(a)
			game.traffic.hit(b)
			var pen := least - best
			var ma: float = a.spec.mass
			var mb: float = b.spec.mass
			var ka := mb / (ma + mb)
			var kb := ma / (ma + mb)
			a.x += n.x * pen * ka
			a.z += n.y * pen * ka
			b.x -= n.x * pen * kb
			b.z -= n.y * pen * kb
			var rel := (a.vx - b.vx) * n.x + (a.vz - b.vz) * n.y
			if rel < 0.0:
				var push := -1.3 * rel
				a.vx += n.x * push * ka
				a.vz += n.y * push * ka
				b.vx -= n.x * push * kb
				b.vz -= n.y * push * kb
				if -rel > 6.0:
					a.impact(-rel * kb * 1.4)
					b.impact(-rel * ka * 1.4)
					if a.driver == "player" or b.driver == "player":
						var other := b if a.driver == "player" else a
						if other.type == "sec":
							game.security.crime(8)
	for v: Vehicle in list:
		var vel := Vector2(v.vx, v.vz)
		var sp := vel.length()
		var f := Vector2(sin(v.heading), cos(v.heading))
		var r := Vector2(-f.y, f.x)
		var hu: float = v.spec.l / 2.0 + 0.3
		var hs: float = v.spec.w / 2.0 + 0.3
		for a: Actor in game.actors:
			if a.vehicle != null or a.dead or a.hidden or a.team == "cast":
				continue
			var d: Vector2 = a.p - v.pos()
			if absf(d.x) > 5.0 or absf(d.y) > 5.0 or v.y > 1.6 or a.lift > 1.2:
				continue
			var u := d.dot(f)
			var side := d.dot(r)
			if absf(u) > hu or absf(side) > hs:
				continue
			if sp > 5.0 and vel.dot(d.normalized()) > 2.0 and a.down_t <= 0.0:
				var mine := v.driver == "player"
				a.knock(vel / sp + r * signf(side) * 0.5, sp * 0.6)
				if a == game.hero:
					game.combat.hurt_player((sp - 4.0) * 1.6)
				else:
					a.damage(sp * (2.4 if a.team == "civ" else 3.2), {"by_player": mine})
				game.sound.sfx("punch", 1.0 if mine else 0.3)
				if mine:
					if a.team == "civ":
						game.security.crime(16)
						game.crowd.panic(a.p, 16.0)
					v.vx *= 0.92
					v.vz *= 0.92
			else:
				var out_s := hs - absf(side)
				var out_u := hu - absf(u)
				if out_s < out_u:
					a.p += r * out_s * (1.0 if side >= 0.0 else -1.0)
				else:
					a.p += f * out_u * (1.0 if u >= 0.0 else -1.0)
