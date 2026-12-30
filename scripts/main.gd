extends Node3D
## Vòng chơi: đi bộ, lên xe, lái, đổi vai, máy quay.

const SPOTS := {"khai": [Vector2(-124, 146.4), 0.0], "linh": [Vector2(62, 100.6), PI]}
const PARKED := [
	["scooter", -128.5, 146.6, PI / 2, "#e0232f"], ["sport", 70.0, 101.6, PI / 2, "#7c3aed"], ["scooter", -55.0, 27.0, -PI / 2, "#1565c0"],
	["sedan", -116.0, -49.0, PI / 2, ""], ["sport", 39.8, 12.0, 0.0, "#00b5d8"], ["scooter", -164.0, 14.0, 0.0, "#f4a300"], ["van", 180.0, 99.0, PI / 2, ""]
]
const QUALITY := {
	"high": {"scale": 1.0, "cars": 14, "peds": 22, "shadow": true, "msaa": true, "name": "Cao"},
	"mid": {"scale": 0.75, "cars": 11, "peds": 15, "shadow": true, "msaa": false, "name": "Vừa"},
	"low": {"scale": 0.6, "cars": 7, "peds": 9, "shadow": false, "msaa": false, "name": "Thấp"},
}

var world: World
var traffic: Traffic
var sound: Sound
var hud: Hud
var cam: Camera3D
var vehicles: Array = []
var parked: Array = []
var abandoned: Array = []   # xe người chơi bỏ lại, dọn dần cho nhẹ máy
var chars := {}
var cur := "khai"
var yaw := 0.0
var pitch := 0.24
var cam_mode := 0
var look_t := 9.0
var cam_pos := Vector3.ZERO
var cam_look := Vector3.ZERO
var cam_snap := true
var shake := 0.0
var switching: Variant = null
var started := false
var title_a := 0.6
var time_acc := 0.0
var park_t := 0.0
var fps_t := 0.0
var fps_n := 0
var quality := "mid"
var auto_quality := true

func _ready() -> void:
	Data.load_all()
	world = World.new()
	add_child(world)
	sound = Sound.new()
	add_child(sound)
	traffic = Traffic.new()
	traffic.world = world
	add_child(traffic)
	cam = Camera3D.new()
	cam.fov = 58.0
	cam.near = 0.3
	cam.far = 1400.0
	add_child(cam)
	for key in SPOTS:
		var h := Human.new().setup(key)
		add_child(h)
		var p: Vector2 = SPOTS[key][0]
		chars[key] = {"h": h, "p": p, "y": world.ground_y(p.x, p.y), "heading": SPOTS[key][1], "car": null, "speed": 0.0, "air": null, "lift": 0.0}
		_place_human(chars[key], 0.0)
	park()
	hud = Hud.new()
	add_child(hud)
	hud.start_pressed.connect(_start)
	hud.action.connect(_on_action)
	hud.menu_choice.connect(_on_menu)
	var cfg := ConfigFile.new()
	if cfg.load("user://settings.cfg") == OK:
		sound.on = cfg.get_value("g", "sound", true)
		auto_quality = cfg.get_value("g", "auto", true)
		quality = cfg.get_value("g", "quality", "mid")
	apply_quality(quality)
	var centre := Vector2(0, -60)
	for i in 30:
		if traffic.cars.size() < traffic.car_count:
			traffic.spawn_car(centre, 0, 200, vehicles)
		if traffic.peds.size() < traffic.ped_count:
			traffic.spawn_ped(centre, 0, 200)

func apply_quality(q: String) -> void:
	quality = q if QUALITY.has(q) else "mid"
	var Q: Dictionary = QUALITY[quality]
	var vp := get_viewport()
	vp.scaling_3d_scale = Q.scale
	vp.msaa_3d = Viewport.MSAA_2X if Q.msaa else Viewport.MSAA_DISABLED
	world.set_shadows(Q.shadow)
	traffic.car_count = Q.cars
	traffic.ped_count = Q.peds

func _save() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("g", "sound", sound.on)
	cfg.set_value("g", "auto", auto_quality)
	cfg.set_value("g", "quality", quality)
	cfg.save("user://settings.cfg")

func player() -> Dictionary:
	return chars[cur]

func park() -> void:
	var p: Vector2 = player().p
	parked.resize(PARKED.size())
	for i in PARKED.size():
		var d: Array = PARKED[i]
		var old = parked[i] if is_instance_valid(parked[i]) else null
		var spot := Vector2(d[1], d[2])
		if old != null:
			if Vector2(old.x, old.z).distance_to(spot) < 30.0 or old == player().car or Vector2(old.x, old.z).distance_to(p) < 70.0:
				continue
		if vehicles.any(func(v): return Vector2(v.x, v.z).distance_to(spot) < 6.0):
			continue
		if old != null:
			abandoned.erase(old)
			vehicles.erase(old)
			old.queue_free()
		var v := Vehicle.make(world, d[0], d[1], d[2], d[3], d[4])
		v.keep = true
		add_child(v)
		vehicles.append(v)
		parked[i] = v

func _start() -> void:
	hud.title.hide()
	started = true
	yaw = player().heading
	pitch = 0.24
	cam_snap = true

func near_vehicle() -> Vehicle:
	var best: Vehicle = null
	var dist := 4.6
	for v: Vehicle in vehicles:
		var d: float = Vector2(v.x, v.z).distance_to(player().p) - v.spec.l * 0.25
		if d < dist:
			dist = d
			best = v
	return best

func enter_vehicle(v: Vehicle) -> void:
	var a := player()
	if v == null or a.car != null:
		return
	if v.mode == "traffic" or v.mode == "stun":
		# giành xe: tài xế chạy mất
		traffic.spawn_ped(Vector2(v.x, v.z), 0, 400)
		var side := Vector2(-cos(v.heading), sin(v.heading))
		var ped: Dictionary = traffic.peds.back()
		ped.p = Vector2(v.x, v.z) - side * (v.radius() + 0.8)
		ped.flee = 5.0
		ped.from = Vector2(v.x, v.z)
		if v.rider != null:
			v.rider.queue_free()
			v.rider = null
	traffic.cars.erase(v)
	abandoned.erase(v)
	v.mode = "player"
	v.keep = false
	a.car = v
	a.air = null
	a.lift = 0.0
	var h: Human = a.h
	h.visible = v.is_bike()
	if v.is_bike():
		h.reparent(v.lean, false)
		h.position = Vector3(0, 0, -0.28)
		h.rotation = Vector3.ZERO
		h.animate(0.0, 0.0, true)
	yaw = v.heading

func exit_vehicle() -> void:
	var a := player()
	var v: Vehicle = a.car
	if v == null:
		return
	var h: Human = a.h
	if v.is_bike():
		h.reparent(self, false)
	h.visible = true
	var side := Vector2(cos(v.heading), -sin(v.heading))    # bên trái xe
	var here := Vector2(v.x, v.z)
	var p: Vector2 = here + side * (v.radius() + 0.75)
	if world.push_out(p, 0.38, 0.5)[1] != Vector2.ZERO:
		p = here - side * (v.radius() + 0.75)
	a.p = world.clamp_bounds(world.push_out(p, 0.38, 0.5)[0])
	a.y = world.ground_y(a.p.x, a.p.y)
	a.heading = v.heading
	a.car = null
	a.speed = 0.0
	v.mode = "parked"
	v.throttle = 0.0
	v.brake = 0.0
	v.steer = 0.0
	v.hand = true
	abandoned.append(v)
	_place_human(a, 0.0)

func tidy() -> void:
	var p: Vector2 = player().p
	for i in range(abandoned.size() - 1, -1, -1):
		var v: Vehicle = abandoned[i]
		var d := Vector2(v.x, v.z).distance_to(p)
		if d > 180.0 or (abandoned.size() > 6 and d > 40.0):
			abandoned.remove_at(i)
			vehicles.erase(v)
			v.queue_free()

func switch_char() -> void:
	if switching != null:
		return
	if player().car != null:
		exit_vehicle()
	var next := "linh" if cur == "khai" else "khai"
	switching = {"t": 0.0, "from": cam.position, "a": player().p, "next": next}

func _on_action(name: String) -> void:
	if switching != null:
		return
	match name:
		"menu":
			open_menu()
		"cam":
			cam_mode = (cam_mode + 1) % 3
		"swap":
			switch_char()
		"use":
			if player().car != null:
				exit_vehicle()
			else:
				enter_vehicle(near_vehicle())
		"jump":
			var a := player()
			if a.car == null and a.air == null:
				a.air = {"v": 5.6, "h": 0.0}
		"horn":
			sound.horn()
			if player().car != null:
				traffic.panic(Vector2(player().car.x, player().car.z), 7.0)

func open_menu() -> void:
	var t := world.time
	var clock := "Ban ngày" if t > 7.0 and t < 16.0 else ("Hoàng hôn" if t >= 16.0 and t < 19.3 else ("Ban đêm" if t >= 19.3 or t < 5.0 else "Bình minh"))
	hud.open_menu([
		["resume", "Tiếp tục"],
		["time", "Đổi giờ (đang: %s)" % clock],
		["quality", "Đồ hoạ: %s%s" % [QUALITY[quality].name, " (tự chỉnh)" if auto_quality else ""]],
		["sound", "Âm thanh: %s" % ("Bật" if sound.on else "Tắt")],
		["quit", "Thoát game"],
	])
	sound.drive(null)

func _on_menu(key: String) -> void:
	match key:
		"resume":
			hud.menu.hide()
			return
		"time":
			world.set_time(9.0 if world.time >= 19.3 or world.time < 5.0 else (17.6 if world.time < 16.0 else 21.0))
		"quality":
			auto_quality = false
			apply_quality({"high": "low", "low": "mid", "mid": "high"}[quality])
		"sound":
			sound.on = not sound.on
		"quit":
			get_tree().quit()
	_save()
	open_menu()

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if hud.menu.visible:
			hud.menu.hide()
		elif started:
			open_menu()
		else:
			get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_PAUSED and hud != null and started and not hud.menu.visible:
		open_menu()

func _place_human(a: Dictionary, dt: float) -> void:
	var h: Human = a.h
	var gy: float = world.ground_y(a.p.x, a.p.y) + a.lift
	a.y = gy if a.lift > 0.0 or dt == 0.0 else lerpf(a.y, gy, 1.0 - exp(-14.0 * dt))
	h.position = Vector3(a.p.x, a.y, a.p.y)
	h.rotation.y = a.heading
	h.animate(dt, a.speed)

func _control(dt: float) -> void:
	var a := player()
	var look := hud.look
	hud.look = Vector2.ZERO
	var ix := hud.stick.x
	var iy := hud.stick.y
	ix = clampf(ix + float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), -1, 1)
	iy = clampf(iy + float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S)), -1, 1)
	if look != Vector2.ZERO:
		yaw -= look.x * 0.0045
		pitch = clampf(pitch + look.y * 0.0035, -0.22, 1.25)
		look_t = 0.0
	else:
		look_t += dt
	if switching != null:
		a.speed = 0.0
		return
	var v: Vehicle = a.car
	if v != null:
		var gas := hud.held.has("gas") or Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W)
		var back := hud.held.has("brake") or Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S)
		v.throttle = 1.0 if gas else 0.0
		v.brake = 1.0 if back else 0.0
		v.hand = hud.held.has("hand") or Input.is_physical_key_pressed(KEY_SPACE)
		v.steer = move_toward(v.steer, ix, (5.0 if absf(ix) > absf(v.steer) else 9.0) * dt)
		a.p = Vector2(v.x, v.z)
		a.heading = v.heading
		return
	var mag := minf(1.0, Vector2(ix, iy).length())
	if mag > 0.08:
		var fwd := Vector2(sin(yaw), cos(yaw))
		var dir := Vector2(fwd.x * iy - fwd.y * ix, fwd.y * iy + fwd.x * ix).normalized()
		var sp := 7.2 if hud.held.has("run") or Input.is_physical_key_pressed(KEY_SHIFT) else 4.6 * maxf(0.45, mag)
		var p: Vector2 = a.p + dir * sp * dt
		a.p = world.clamp_bounds(world.push_out(p, 0.38, a.y + 0.5)[0])
		a.speed = sp
		a.heading = lerp_angle(a.heading, atan2(dir.x, dir.y), minf(1.0, 14.0 * dt))
	else:
		a.speed = 0.0
	if a.air != null:
		a.air.v -= 16.0 * dt
		a.air.h += a.air.v * dt
		if a.air.h <= 0.0:
			a.air = null
			a.lift = 0.0
		else:
			a.lift = a.air.h

func _circles(v: Vehicle) -> Array:
	var f := Vector2(sin(v.heading), cos(v.heading)) * v.half_len()
	var c := Vector2(v.x, v.z)
	return [c + f, c - f]

func _collide() -> void:
	var a := player()
	var mine: Vehicle = a.car
	for i in vehicles.size():
		var p: Vehicle = vehicles[i]
		for j in range(i + 1, vehicles.size()):
			var q: Vehicle = vehicles[j]
			if absf(p.x - q.x) > 7.0 or absf(p.z - q.z) > 7.0 or absf(p.y - q.y) > 1.8:
				continue
			if p.mode == "traffic" and q.mode == "traffic":
				continue
			var least := p.radius() + q.radius()
			var best := least
			var n := Vector2.ZERO
			for s: Vector2 in _circles(p):
				for t: Vector2 in _circles(q):
					var d := s.distance_to(t)
					if d < best:
						best = d
						n = (s - t) / maxf(d, 0.001)
			if n == Vector2.ZERO:
				continue
			traffic.hit(p)
			traffic.hit(q)
			var pen := least - best
			var mp: float = p.spec.mass
			var mq: float = q.spec.mass
			var kp := mq / (mp + mq)
			var kq := mp / (mp + mq)
			p.x += n.x * pen * kp
			p.z += n.y * pen * kp
			q.x -= n.x * pen * kq
			q.z -= n.y * pen * kq
			var rel := (p.vx - q.vx) * n.x + (p.vz - q.vz) * n.y
			if rel < 0.0:
				var push := -1.3 * rel
				p.vx += n.x * push * kp
				p.vz += n.y * push * kp
				q.vx -= n.x * push * kq
				q.vz -= n.y * push * kq
				if p == mine or q == mine:
					mine.crash = maxf(mine.crash, -rel)
	for v: Vehicle in vehicles:
		var vel := Vector2(v.vx, v.vz)
		var sp := vel.length()
		var f := Vector2(sin(v.heading), cos(v.heading))
		var r := Vector2(-f.y, f.x)
		var hu: float = v.spec.l / 2.0 + 0.3
		var hs: float = v.spec.w / 2.0 + 0.3
		for ped in traffic.peds:
			var d: Vector2 = ped.p - Vector2(v.x, v.z)
			if absf(d.x) > 5.0 or absf(d.y) > 5.0 or v.y > 1.6:
				continue
			var u := d.dot(f)
			var side := d.dot(r)
			if absf(u) > hu or absf(side) > hs:
				continue
			if sp > 5.0 and vel.dot(d.normalized()) > 2.0 and ped.down <= 0.0:
				ped.down = 2.6
				ped.v = (vel / sp + r * signf(side) * 0.5) * sp * 0.6
				ped.flee = 0.0
				if v == mine:
					sound.crash(sp * 0.5)
					traffic.panic(ped.p, 16.0)
					ped.flee = 4.0
					ped.from = Vector2(v.x, v.z)
			else:
				_push_aside(ped, u, side, hu, hs, f, r)
		if mine == null:
			var d: Vector2 = a.p - Vector2(v.x, v.z)
			var u := d.dot(f)
			var side := d.dot(r)
			if absf(u) < hu and absf(side) < hs and a.lift < 1.2:
				_push_aside(a, u, side, hu, hs, f, r)

func _push_aside(body: Dictionary, u: float, side: float, hu: float, hs: float, f: Vector2, r: Vector2) -> void:
	var out_s := hs - absf(side)
	var out_u := hu - absf(u)
	if out_s < out_u:
		body.p += r * out_s * (1.0 if side >= 0.0 else -1.0)
	else:
		body.p += f * out_u * (1.0 if u >= 0.0 else -1.0)

func _follow_pose() -> Array:
	var a := player()
	var v: Vehicle = a.car
	var f := Vector2(sin(yaw), cos(yaw))
	var tilt := pitch
	var dist: float
	var side := 0.0
	var t: Vector3
	if v != null:
		dist = [7.4, 10.8, 17.0][cam_mode] + absf(v.speed) * 0.045 + (-1.4 if v.is_bike() else 0.0)
		t = Vector3(v.x, v.y + 1.5, v.z)
		if cam_mode == 2:
			tilt = maxf(tilt, 0.75)
	else:
		dist = [4.6, 7.2, 14.0][cam_mode]
		t = Vector3(a.p.x, a.y + 1.64, a.p.y)
		if cam_mode == 0:
			side = 0.35
		if cam_mode == 2:
			tilt = maxf(tilt, 0.8)
	var right := Vector3(-f.y, 0, f.x)
	if side != 0.0 and world.ray(t, t + right * side, 0.32) < 1.0:
		side = 0.0
	t += right * side
	var back := func(ang: float) -> Vector3: return Vector3(t.x - f.x * cos(ang) * dist, t.y + sin(ang) * dist, t.z - f.y * cos(ang) * dist)
	var c: Vector3 = back.call(tilt)
	var k := world.ray(t, c, 0.3)
	# tường ép sát sau lưng thì nâng máy quay lên nhìn từ trên xuống
	if k * dist < 2.6:
		for extra in [0.35, 0.65, 0.95]:
			c = back.call(minf(1.35, tilt + extra))
			k = world.ray(t, c, 0.3)
			if k * dist >= 2.6:
				break
	if k < 1.0:
		c = t + (c - t) * maxf(0.12, k - 0.03)
	c.y = maxf(c.y, world.ground_y(c.x, c.z) + 0.4)
	return [c, t]

func _camera(dt: float) -> void:
	if switching != null:
		_switch_camera(dt)
		return
	var v: Vehicle = player().car
	if v != null and look_t > 1.3 and absf(v.speed) > 2.5:
		yaw += angle_difference(yaw, v.heading + (PI if v.speed < -4.0 else 0.0)) * minf(1.0, dt * 3.4)
		pitch = lerpf(pitch, 0.2, 1.0 - exp(-2.0 * dt))
	var pose := _follow_pose()
	if cam_snap:
		cam_pos = pose[0]
		cam_look = pose[1]
		cam_snap = false
	else:
		var k := 1.0 - exp(-(16.0 if v != null else 22.0) * dt)
		cam_pos = cam_pos.lerp(pose[0], k)
		cam_look = cam_look.lerp(pose[1], minf(1.0, k * 1.6))
	var at := cam_pos
	if shake > 0.004:
		at += Vector3(randf() - 0.5, randf() - 0.5, randf() - 0.5) * shake
		shake *= exp(-7.0 * dt)
	cam.look_at_from_position(at, cam_look, Vector3.UP)
	var fov := 58.0 + (minf(12.0, absf(v.speed) * 0.24) if v != null else 0.0)
	cam.fov = lerpf(cam.fov, fov, 1.0 - exp(-7.0 * dt))

# đổi vai: máy quay bay vút lên rồi đáp xuống người kia
func _switch_camera(dt: float) -> void:
	var s: Dictionary = switching
	s.t += dt
	var b: Dictionary = chars[s.next]
	var hi_a := Vector3(s.a.x, 140, s.a.y + 45)
	var hi_b := Vector3(b.p.x, 140, b.p.y + 45)
	if s.t < 0.55:
		cam.look_at_from_position(s.from.lerp(hi_a, smoothstep(0, 1, s.t / 0.55)), Vector3(s.a.x, 0, s.a.y), Vector3.UP)
		return
	if s.t < 1.45:
		var k := smoothstep(0.0, 1.0, (s.t - 0.55) / 0.9)
		var g: Vector2 = s.a.lerp(b.p, k)
		cam.look_at_from_position(hi_a.lerp(hi_b, k), Vector3(g.x, 0, g.y), Vector3.UP)
		return
	if cur != s.next:
		cur = s.next
		yaw = player().heading
		pitch = 0.24
		hud.who = "LINH" if cur == "linh" else "KHẢI"
	var k2 := smoothstep(0.0, 1.0, (s.t - 1.45) / 0.55)
	var pose := _follow_pose()
	cam.look_at_from_position(hi_b.lerp(pose[0], k2), Vector3(b.p.x, 0, b.p.y).lerp(pose[1], k2), Vector3.UP)
	if s.t >= 2.0:
		switching = null
		cam_snap = true

func _process(delta: float) -> void:
	var dt := minf(delta, 0.05)
	if hud.menu.visible:
		return
	if started:
		_control(dt)
	var a := player()
	var mine: Vehicle = a.car
	var focus: Vector2 = a.p if started else Vector2(0, -90)
	for v: Vehicle in vehicles:
		if v.mode == "player" or v.mode == "parked":
			# xe đậu yên thì khỏi tính
			if v.mode == "player" or v.air > 0.0 or absf(v.vx) + absf(v.vz) > 0.05:
				v.update(dt)
	var walker: Variant = a.p if mine == null else null
	traffic.update_cars(dt, focus, vehicles, walker)
	traffic.update_peds(dt, focus, cam)
	_collide()
	for v: Vehicle in vehicles:
		v.sync(dt)
	for key in chars:
		var c: Dictionary = chars[key]
		if c.car == null:
			if key != cur:
				c.speed = 0.0
			_place_human(c, dt)
			c.h.visible = Vector2(cam.position.x, cam.position.z).distance_to(c.p) < 110.0
	if mine != null:
		a.p = Vector2(mine.x, mine.z)
		if mine.crash > 6.0:
			sound.crash(mine.crash)
			shake = minf(0.7, mine.crash / 40.0)
		mine.crash = 0.0

	if started:
		_camera(dt)
	else:
		title_a += dt * 0.055
		cam.look_at_from_position(Vector3(sin(title_a) * 150, 84, -124 + cos(title_a) * 150), Vector3(0, 46, -124), Vector3.UP)
	time_acc += dt
	if time_acc > 0.4:
		world.set_time(world.time + time_acc * 24.0 / 720.0)
		time_acc = 0.0
	park_t -= dt
	if park_t <= 0.0:
		park_t = 1.0
		park()
		tidy()
	sound.drive(mine)
	hud.driving = mine != null
	hud.near_car = mine == null and near_vehicle() != null
	hud.speed_kmh = int(absf(mine.speed) * 3.6) if mine != null else 0
	hud.map_pos = a.p
	hud.map_heading = a.heading
	hud.cars_on_map = vehicles.map(func(v): return Vector2(v.x, v.z))
	_auto_quality(delta)

func _auto_quality(dt: float) -> void:
	if not auto_quality or not started or quality == "low" or not OS.has_feature("mobile"):
		return
	fps_t += dt
	fps_n += 1
	if fps_t < 6.0:
		return
	var fps := fps_n / fps_t
	fps_t = 0.0
	fps_n = 0
	if fps < 27.0:
		apply_quality("mid" if quality == "high" else "low")
