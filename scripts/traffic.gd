class_name Traffic
extends Node3D
## Xe chạy theo làn và người đi bộ trên vỉa hè.

var world: World
var car_count := 11
var ped_count := 16
var cars: Array[Vehicle] = []
var peds: Array = []   # {h: Human, p: Vector2, heading, corners, k, dir, sp, flee, from, down, v}
var tick := 0.0
var ped_tick := 0.0

const TYPES := ["sedan", "sedan", "sedan", "taxi", "taxi", "scooter", "scooter", "scooter", "sport", "van"]

func _node(n: Vector2i) -> Vector2:
	return Vector2(world.road(n.x), world.road(n.y))

func _segment(a: Vector2i, b: Vector2i) -> Dictionary:
	var pa := _node(a)
	var pb := _node(b)
	var d := (pb - pa).sign()
	var r := Vector2(-d.y, d.x)
	var p0 := pa + d * 7.0 + r * 3.5
	var p1 := pb - d * 7.0 + r * 3.5
	return {"a": a, "b": b, "d": d, "r": r, "p0": p0, "p1": p1, "len": p0.distance_to(p1)}

func _neighbors(n: Vector2i) -> Array:
	var out := []
	for o in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
		var m: Vector2i = n + o
		if m.x >= 0 and m.x <= world.n_blocks and m.y >= 0 and m.y <= world.n_blocks:
			out.append(m)
	return out

func _next_node(a: Vector2i, b: Vector2i) -> Vector2i:
	var opts := _neighbors(b).filter(func(m): return m != a)
	var straight: Vector2i = b + (b - a)
	if straight in opts and randf() < 0.55:
		return straight
	return opts.pick_random()

func _bezier(p0: Vector2, c: Vector2, p1: Vector2) -> Dictionary:
	var length := 0.0
	var prev := p0
	for k in range(1, 9):
		var q := p0.bezier_interpolate(p0.lerp(c, 2.0 / 3.0), p1.lerp(c, 2.0 / 3.0), p1, k / 8.0)
		length += q.distance_to(prev)
		prev = q
	return {"p0": p0, "c": c, "p1": p1, "len": maxf(0.1, length)}

func _sample(path: Dictionary, s: float) -> Array:
	var t := clampf(s / path.len, 0.0, 1.0)
	var p0: Vector2 = path.p0
	var p1: Vector2 = path.p1
	if not path.has("c"):
		var d := p1 - p0
		return [p0.lerp(p1, t), atan2(d.x, d.y)]
	var c: Vector2 = path.c
	var p := p0 * (1 - t) * (1 - t) + c * 2 * (1 - t) * t + p1 * t * t
	var tan := (c - p0) * (1 - t) + (p1 - c) * t
	return [p, atan2(tan.x, tan.y)]

func spawn_car(centre: Vector2, lo: float, hi: float, others: Array) -> void:
	for attempt in 24:
		var a := Vector2i(randi_range(0, world.n_blocks), randi_range(0, world.n_blocks))
		var seg := _segment(a, _neighbors(a).pick_random())
		var s := randf() * float(seg.len)
		var sm := _sample(seg, s)
		var p: Vector2 = sm[0]
		var d := p.distance_to(centre)
		if d < lo or d > hi:
			continue
		if others.any(func(v): return Vector2(v.x, v.z).distance_to(p) < 11.0):
			continue
		var v := Vehicle.make(world, TYPES.pick_random(), p.x, p.y, sm[1])
		v.mode = "traffic"
		v.route = {"seg": seg, "s": s, "curve": null, "cruise": randf_range(8, 13), "v": 8.0, "blocked": 0.0, "ignore": 0.0, "after": 0.0}
		add_child(v)
		if v.type == "scooter":
			v.add_rider()
		cars.append(v)
		others.append(v)
		return

## Xe bị tông: khựng lại rồi tự tìm về làn.
func hit(v: Vehicle) -> void:
	if v.mode != "traffic":
		return
	v.mode = "stun"
	v.stun_t = 3.0
	v.throttle = 0.0
	v.brake = 0.0
	v.steer = 0.0

func _rejoin(v: Vehicle) -> void:
	var sp := world.block + world.road_w
	var r0 := world.road(0)
	var n := world.n_blocks
	var i := clampi(roundi((v.x - r0) / sp), 0, n)
	var j := clampi(roundi((v.z - r0) / sp), 0, n)
	var dx := absf(v.x - world.road(i))
	var dz := absf(v.z - world.road(j))
	if minf(dx, dz) > 9.0:
		v.mode = "parked"
		return
	var a: Vector2i
	var b: Vector2i
	if dx <= dz:
		var fwd := cos(v.heading) >= 0.0
		var k := clampi(floori((v.z - r0) / sp), 0, n - 1)
		a = Vector2i(i, k if fwd else k + 1)
		b = Vector2i(i, k + 1 if fwd else k)
	else:
		var fwd := sin(v.heading) >= 0.0
		var k := clampi(floori((v.x - r0) / sp), 0, n - 1)
		a = Vector2i(k if fwd else k + 1, j)
		b = Vector2i(k + 1 if fwd else k, j)
	var seg := _segment(a, b)
	var here := Vector2(v.x, v.z)
	var s := clampf((here - seg.p0).dot(seg.d), 0.0, maxf(0.0, seg.len - 10.0))
	var target: Vector2 = _sample(seg, s + 9.0)[0]
	var curve := _bezier(here, here + Vector2(sin(v.heading), cos(v.heading)) * 4.0, target)
	v.route = {"seg": seg, "s": 0.0, "after": s + 9.0, "curve": curve, "cruise": randf_range(8, 12), "v": 2.0, "blocked": 0.0, "ignore": 0.0}
	v.mode = "traffic"

func _blocked(v: Vehicle, all: Array, walker: Variant) -> bool:
	var f := Vector2(sin(v.heading), cos(v.heading))
	var reach := 5.5 + v.speed * 0.5
	var here := Vector2(v.x, v.z)
	for o: Vehicle in all:
		if o == v:
			continue
		var d := Vector2(o.x, o.z) - here
		var u := d.dot(f)
		if u > 0.5 and u < reach + o.spec.l / 2.0 and absf(d.cross(f)) < 2.1:
			return true
	if walker != null:
		var d: Vector2 = walker - here
		var u := d.dot(f)
		if u > 0.5 and u < reach and absf(d.cross(f)) < 2.1:
			return true
	return false

func _drive(v: Vehicle, dt: float, all: Array, walker: Variant) -> void:
	var r := v.route
	var want: float = r.cruise
	if r.ignore > 0.0:
		r.ignore -= dt
	elif _blocked(v, all, walker):
		want = 0.0
		r.blocked += dt
		if r.blocked > 5.0:
			r.blocked = 0.0
			r.ignore = 2.5
	else:
		r.blocked = 0.0
	r.v = move_toward(r.v, want, (24.0 if want < r.v else 6.0) * dt)
	r.s += r.v * dt
	var path: Dictionary = r.curve if r.curve != null else r.seg
	if r.s >= path.len:
		r.s -= path.len
		if r.curve != null:
			r.curve = null
			r.s += r.after
			r.after = 0.0
		else:
			var old: Dictionary = r.seg
			var next := _segment(old.b, _next_node(old.a, old.b))
			var corner: Vector2 = (old.p1 + next.p0) / 2.0 if old.d == next.d else _node(old.b) + (old.r + next.r) * 3.5
			r.curve = _bezier(old.p1, corner, next.p0)
			r.seg = next
		path = r.curve if r.curve != null else r.seg
	var sm := _sample(path, r.s)
	var p: Vector2 = sm[0]
	var h: float = sm[1]
	v.steer = clampf(-angle_difference(v.heading, h) * 12.0, -1.0, 1.0)
	v.x = p.x
	v.z = p.y
	v.heading = h
	v.speed = r.v
	v.vx = sin(h) * r.v
	v.vz = cos(h) * r.v
	v.y = lerpf(v.y, world.ground_y(p.x, p.y), 1.0 - exp(-18.0 * dt))

func update_cars(dt: float, focus: Vector2, all: Array, walker: Variant) -> void:
	for i in range(cars.size() - 1, -1, -1):
		var v := cars[i]
		if v.mode == "player" or v.keep:
			cars.remove_at(i)
			continue
		var d := Vector2(v.x, v.z).distance_to(focus)
		if d > 180.0 or (v.mode != "traffic" and d > 90.0):
			cars.remove_at(i)
			all.erase(v)
			v.queue_free()
	tick -= dt
	if cars.size() < car_count and tick <= 0.0:
		tick = 0.3
		spawn_car(focus, 60, 160, all)
	for v in cars:
		if v.mode == "traffic":
			_drive(v, dt, all, walker)
		elif v.mode == "stun":
			v.stun_t -= dt
			v.update(dt)
			if v.stun_t <= 0.0:
				_rejoin(v)

func _corners(i: int, j: int) -> Array:
	var x0 := world.road(i) + world.road_w / 2.0 + 1.8
	var z0 := world.road(j) + world.road_w / 2.0 + 1.8
	var x1 := world.road(i) + world.road_w / 2.0 + world.block - 1.8
	var z1 := world.road(j) + world.road_w / 2.0 + world.block - 1.8
	return [Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)]

func spawn_ped(centre: Vector2, lo: float, hi: float) -> void:
	for attempt in 20:
		var c := _corners(randi_range(0, world.n_blocks - 1), randi_range(0, world.n_blocks - 1))
		var k := randi() % 4
		var p: Vector2 = c[k].lerp(c[(k + 1) % 4], randf())
		var d := p.distance_to(centre)
		if d < lo or d > hi:
			continue
		var h := Human.new().setup("civ%d" % (randi() % 24))
		add_child(h)
		var dir := 1 if randf() < 0.5 else -1
		var ped := {"h": h, "p": p, "heading": 0.0, "c": c, "k": (k + 1) % 4 if dir > 0 else k, "dir": dir, "sp": randf_range(1.1, 1.8), "flee": 0.0, "from": p, "down": 0.0, "v": Vector2.ZERO}
		peds.append(ped)
		return

func panic(at: Vector2, r: float) -> void:
	for a in peds:
		if a.p.distance_to(at) < r:
			a.flee = randf_range(3.5, 6.0)
			a.from = at

func update_peds(dt: float, focus: Vector2, camera: Camera3D) -> void:
	for i in range(peds.size() - 1, -1, -1):
		if peds[i].p.distance_to(focus) > 120.0:
			peds[i].h.queue_free()
			peds.remove_at(i)
	ped_tick -= dt
	if peds.size() < ped_count and ped_tick <= 0.0:
		ped_tick = 0.25
		spawn_ped(focus, 45, 100)
	var cam := Vector2(camera.position.x, camera.position.z)
	for a in peds:
		var speed := 0.0
		var move := Vector2.ZERO
		var down := 0.0
		if a.down > 0.0:
			a.down -= dt
			down = clampf((2.6 - a.down) / 0.3, 0.0, 1.0) if a.down > 0.5 else clampf(a.down * 2.0, 0.0, 1.0)
			move = a.v
			a.v *= exp(-5.0 * dt)
		elif a.flee > 0.0:
			a.flee -= dt
			var away: Vector2 = a.p - a.from
			var ang := atan2(away.x, away.y)
			a.heading = lerp_angle(a.heading, ang, minf(1.0, 8.0 * dt))
			move = Vector2(sin(ang), cos(ang)) * 4.6
			speed = 4.6
		else:
			var d: Vector2 = a.c[a.k] - a.p
			if d.length() < 0.8:
				a.k = posmod(a.k + a.dir, 4)
			else:
				a.heading = lerp_angle(a.heading, atan2(d.x, d.y), minf(1.0, 8.0 * dt))
				move = d.normalized() * a.sp
				speed = a.sp
		var p: Vector2 = a.p + move * dt
		a.p = world.clamp_bounds(world.push_out(p, 0.38, 0.5)[0])
		var h: Human = a.h
		h.position = Vector3(a.p.x, world.ground_y(a.p.x, a.p.y), a.p.y)
		h.rotation.y = a.heading
		var dc: float = a.p.distance_to(cam)
		h.visible = dc < 110.0
		if dc < 60.0:
			h.animate(dt, speed, false, down)
