class_name Moves
extends RefCounted
## Tương tác trong lúc chơi (kiểu GTA): mở cửa lên xe, lôi tài xế, leo xe máy, xuống xe, ngồi ăn.
## Trong lúc `busy()` thì nhân vật tự diễn, người chơi không điều khiển được.

# Cửa xe từng loại, toạ độ trong khung xe: x hông thân, xg hông kính, z0 mép sau, z1 bản lề,
# y0 đáy, yb đường eo, y1 đỉnh kính, rake độ ngả trụ trước, climb độ nhấc người khi chui vào,
# band dải sơn ngang [đáy, đỉnh, màu]. Màu tính theo hệ tuyến tính giống màu đỉnh của xe.
const DOORS := {
	"sedan": {"x": 0.96, "xg": 0.86, "z0": -0.3, "z1": 0.96, "y0": 0.42, "yb": 1.04, "y1": 1.47, "rake": 0.5, "climb": -0.22},
	"taxi": {"x": 0.96, "xg": 0.86, "z0": -0.3, "z1": 0.96, "y0": 0.42, "yb": 1.04, "y1": 1.47, "rake": 0.5, "climb": -0.22,
		"band": [[0.65, 0.79, Color(1.0, 0.533, 0.06)]]},
	"sec": {"x": 0.96, "xg": 0.86, "z0": -0.3, "z1": 0.98, "y0": 0.42, "yb": 1.04, "y1": 1.47, "rake": 0.5, "climb": -0.22,
		"band": [[0.49, 0.97, Color(0.006, 0.007, 0.015)], [0.74, 0.86, Color(1.0, 0.533, 0.06)]]},
	"luxury": {"x": 0.96, "xg": 0.86, "z0": -0.38, "z1": 1.18, "y0": 0.42, "yb": 1.04, "y1": 1.47, "rake": 0.55, "climb": -0.22,
		"band": [[0.755, 0.805, Color(0.584, 0.361, 0.068)]]},
	"sport": {"x": 1.01, "xg": 0.85, "z0": -0.55, "z1": 0.82, "y0": 0.38, "yb": 0.95, "y1": 1.25, "rake": 0.6, "climb": -0.34},
	"van": {"x": 1.07, "xg": 1.07, "z0": 1.12, "z1": 2.1, "y0": 0.72, "yb": 1.4, "y1": 2.05, "rake": 0.3, "climb": 0.22,
		"band": [[1.02, 1.12, Color(0.027, 0.791, 0.558)]]},
	"truck": {"x": 1.24, "xg": 1.24, "z0": 1.4, "z1": 2.8, "y0": 1.0, "yb": 1.72, "y1": 2.4, "rake": 0.35, "climb": 0.6},
}
const GLASS := Color(0.011, 0.024, 0.065)
const DARK := Color(0.003, 0.003, 0.005)
const SEAT := Color(0.028, 0.02, 0.016)

var g: Game
var job: Variant = null

func _init(game: Game) -> void:
	g = game

func busy() -> bool:
	return job != null

## Bỏ dở giữa chừng (bị bắn gục, vào cảnh phim, đổi nhiệm vụ...).
func cancel() -> void:
	if job == null:
		return
	var j: Dictionary = job
	job = null
	if is_instance_valid(j.get("door")):
		j.door.queue_free()
	if is_instance_valid(j.get("driver")):
		j.driver.sit = false
	var p: Actor = j.hero
	if is_instance_valid(p):
		_free_hero(p)
		if p.vehicle == null:
			p.visible = not p.hidden
	var v = j.get("v")
	# tài xế còn ngồi trong xe thì trả xe về cho luồng giao thông
	if j.get("rail", false) and is_instance_valid(v) and not v.removed and v.driver == "npc" and not v.dead:
		v.keep = false
		v.ai = "rail"
		g.traffic.cars.append(v)

func _free_hero(p: Actor) -> void:
	p.lift = 0.0
	p.speed = 0.0
	p.reset_pose()
	p.hold("", "R")
	p.hold("", "L")
	p.set_gun(p.weapon)

func _take_hero(p: Actor) -> void:
	p.aim_t = 0.0
	p.punch_t = 0.0
	p.kick = Vector2.ZERO
	p.speed = 0.0
	p.set_gun("fists")     # cất súng cho rảnh tay

static func _left(v: Vehicle) -> Vector2:
	return Vector2(cos(v.heading), -sin(v.heading))

static func _fwd(v: Vehicle) -> Vector2:
	return Vector2(sin(v.heading), cos(v.heading))

## Điểm trên xe: `side` +1 bên trái (ghế lái), -1 bên phải.
static func _on(v: Vehicle, side: float, x: float, z: float) -> Vector2:
	return v.pos() + _left(v) * (side * x) + _fwd(v) * z

static func _door_point(v: Vehicle, side: float) -> Vector2:
	if v.is_bike():
		return _on(v, side, 0.62, -0.25)
	var d: Dictionary = DOORS[v.type]
	return _on(v, side, d.x + 0.55, d.z0 - 0.02)

static func _seat(v: Vehicle, side: float) -> Vector2:
	if v.is_bike():
		return _on(v, side, 0.0, -0.28)
	var d: Dictionary = DOORS[v.type]
	return _on(v, side, d.x * 0.42, d.z0 + 0.42)

## Chọn bên lên/xuống: phía người đang đứng, bị tường chắn thì sang bên kia.
func _side_for(v: Vehicle, prefer: float) -> float:
	for s: float in [prefer, -prefer]:
		var at := _door_point(v, s)
		if g.world.push_out(at, 0.3, v.y + 0.5)[1] == Vector2.ZERO:
			return s
	return prefer

# ---------- lên xe ----------
func enter(v: Vehicle) -> void:
	var p := g.hero
	if job != null or v == null or p.vehicle != null or p.dead or p.down_t > 0.0 or g.air != null or p.lift > 0.5:
		return
	if not v.is_bike() and not DOORS.has(v.type):
		g.enter_vehicle(v)
		return
	var s := _side_for(v, 1.0 if (p.p - v.pos()).dot(_left(v)) >= -0.2 else -1.0)
	var rail := v.ai == "rail"
	if v.driver == "npc":
		g.traffic.cars.erase(v)
		v.keep = true
		v.ai = ""
		v.controls(0.0, 0.0, 0.0)
	_take_hero(p)
	job = {"kind": "enter", "step": "walk", "t": 0.0, "v": v, "side": s, "hero": p, "rail": rail, "last": p.p}
	var way: Variant = _detour(v, p.p, _door_point(v, s), s)
	if way != null:
		job.way = way

## Đường thẳng tới cửa mà cắt ngang thân xe thì đi vòng qua góc xe.
func _detour(v: Vehicle, from: Vector2, to: Vector2, s: float) -> Variant:
	var hw: float = v.spec.w / 2.0
	var hl: float = v.spec.l / 2.0
	for i in range(1, 10):
		var d := from.lerp(to, i / 10.0) - v.pos()
		if absf(d.dot(_left(v))) < hw + 0.1 and absf(d.dot(_fwd(v))) < hl + 0.05:
			var end := 1.0 if (from - v.pos()).dot(_fwd(v)) > 0.0 else -1.0
			return _on(v, s, hw + 0.55, end * (hl + 0.5))
	return null

# ---------- xuống xe ----------
func leave() -> void:
	var p := g.hero
	var v := p.vehicle
	if job != null or v == null:
		return
	# đang chạy nhanh thì nhảy ra luôn, không diễn
	if absf(v.speed) > 6.0 or v.dead or v.air > 0.0 or (not v.is_bike() and not DOORS.has(v.type)):
		g.exit_vehicle()
		return
	var s := _side_for(v, 1.0)
	job = {"kind": "leave", "step": "open", "t": 0.0, "v": v, "side": s, "hero": p}
	if not v.is_bike():
		job.door = _door(v, s)
		g.sound.sfx("punch", 0.2)

# ---------- ngồi ăn ----------
## `done` được gọi khi ăn xong; bị ngắt giữa chừng thì không gọi.
func eat(at: Vector2, heading: float, done: Callable) -> void:
	var p := g.hero
	if job != null or p.vehicle != null or p.dead or p.down_t > 0.0 or g.air != null:
		return
	_take_hero(p)
	job = {"kind": "eat", "step": "walk", "t": 0.0, "hero": p, "at": at, "face": heading, "done": done, "last": p.p}

# ---------- diễn ----------
func tick(dt: float, stick: Vector2) -> void:
	if job == null:
		return
	var j: Dictionary = job
	var p: Actor = j.hero
	if p != g.hero or p.dead or p.down_t > 0.0:
		cancel()
		return
	var v: Vehicle = null
	if j.has("v"):
		if not is_instance_valid(j.v) or j.v.removed or j.v.dead:
			cancel()
			return
		v = j.v
	j.t += dt
	match j.kind:
		"enter":
			_tick_enter(j, p, v, dt, stick)
		"leave":
			_tick_leave(j, p, v)
		"eat":
			_tick_eat(j, p, dt)

func _next(j: Dictionary, step: String) -> void:
	j.step = step
	j.t = 0.0

# đi bộ tới một điểm; trả về true khi đã tới nơi
func _walk(j: Dictionary, p: Actor, to: Vector2, dt: float) -> bool:
	var d := to - p.p
	var dist := d.length()
	if dist <= 4.2 * dt or j.t > 3.0:
		p.p = to
		p.speed = 0.0
		j.last = to
		return true
	p.speed = 4.2
	p.face(atan2(d.x, d.y), dt, 16.0)
	p.p += d / dist * 4.2 * dt
	j.last = p.p
	return false

func _tick_enter(j: Dictionary, p: Actor, v: Vehicle, dt: float, stick: Vector2) -> void:
	var s: float = j.side
	if p.vehicle != null:
		cancel()
		return
	# xe còn trớn thì ghìm lại cho đứng hẳn
	var k := exp(-9.0 * dt)
	v.vx *= k
	v.vz *= k
	v.speed *= k
	var inward := atan2(-s * _left(v).x + _fwd(v).x * 0.3, -s * _left(v).y + _fwd(v).y * 0.3)
	match j.step:
		"walk":
			# đang đi tới xe mà đẩy cần mạnh thì đổi ý; bị đặt sang chỗ khác cũng thôi
			if (stick.length() > 0.75 and j.t > 0.3) or p.p.distance_to(j.last) > 2.5:
				cancel()
				return
			if j.has("way"):
				if _walk(j, p, j.way, dt):
					j.erase("way")
					j.t = 0.0
			elif _walk(j, p, _door_point(v, s), dt):
				if v.is_bike():
					_after_door(j, p, v)
				else:
					_next(j, "open")
					p.act("open_door")
					j.door = _door(v, s)
					g.sound.sfx("punch", 0.25)
		"open":
			p.p = _door_point(v, s)
			p.face(inward, dt, 14.0)
			if j.t >= 0.32:
				_after_door(j, p, v)
		"yank":
			p.p = _door_point(v, s)
			p.face(inward, dt, 14.0)
			var a = j.get("driver")
			if is_instance_valid(a) and not a.dead:
				var u := smoothstep(0.0, 1.0, clampf((j.t - 0.28) / 0.34, 0.0, 1.0))
				# ô tô: kéo ra phía cửa đang mở; xe máy: hất sang bên kia
				var drop := _on(v, -s, 1.15, -0.2) if v.is_bike() else _on(v, s, float(DOORS[v.type].x) + 1.25, float(DOORS[v.type].z0) - 0.95)
				a.p = _seat(v, s).lerp(drop, u)
				a.sit = j.t < 0.3 and not v.is_bike()
				if j.t >= 0.28 and not j.get("pulled", false):
					j.pulled = true
					g.sound.sfx("punch", 0.8)
			if j.t >= 0.7:
				_next(j, "in")
				p.act("mount" if v.is_bike() else "duck")
				j.from = p.p
		"in":
			var len := 0.45 if v.is_bike() else 0.38
			var u := smoothstep(0.0, 1.0, j.t / len)
			p.p = (j.from as Vector2).lerp(_seat(v, s), u)
			p.face(v.heading, dt, 12.0)
			p.lift = 0.0 if v.is_bike() else float(DOORS[v.type].climb) * u
			p.speed = 0.0
			if j.t >= len:
				job = null
				_free_hero(p)
				if is_instance_valid(j.get("door")):
					j.door.want = 0.0
					g.sound.sfx("punch", 0.35)
				g.enter_vehicle(v, true)

# cửa đã mở (hoặc đã đứng cạnh xe máy): có người lái thì lôi xuống, không thì lên luôn
func _after_door(j: Dictionary, p: Actor, v: Vehicle) -> void:
	var s: float = j.side
	var has_driver: bool = v.driver == "npc" or (v.is_bike() and v.rider != null)
	if has_driver:
		_next(j, "yank")
		p.act("yank")
		var a: Actor = g.spawn_driver(v, _seat(v, s))
		# quay mặt sao cho ngã ngửa ra đúng phía bị kéo
		var l := _left(v) * (-s if v.is_bike() else s)
		a.heading = atan2(-l.x, -l.y)
		a.down_t = 1.98      # đứng nguyên một nhịp rồi mới ngã
		a.sit = not v.is_bike()
		a.sync(0.0)
		j.driver = a
		j.rail = false
	else:
		_next(j, "in")
		p.act("mount" if v.is_bike() else "duck")
		j.from = p.p

func _tick_leave(j: Dictionary, p: Actor, v: Vehicle) -> void:
	var s: float = j.side
	match j.step:
		"open":
			if p.vehicle != v:
				cancel()
				return
			v.controls(0.0, 0.0, 0.0, true)
			if v.is_bike() or j.t >= 0.2:
				g.exit_vehicle(true)
				_take_hero(p)
				p.p = _seat(v, s)
				p.heading = v.heading
				p.lift = 0.0 if v.is_bike() else float(DOORS[v.type].climb)
				p.y = v.y + p.lift
				p.act("mount" if v.is_bike() else "duck")
				p.sync(0.0)
				_next(j, "out")
		"out":
			if p.vehicle != null:
				cancel()
				return
			var len := 0.42
			var u := smoothstep(0.0, 1.0, j.t / len)
			var to := _door_point(v, s)
			p.p = _seat(v, s).lerp(to, u)
			p.lift = 0.0 if v.is_bike() else float(DOORS[v.type].climb) * (1.0 - u)
			p.speed = 0.0
			if j.t >= len:
				job = null
				_free_hero(p)
				p.p = g.world.clamp_bounds(g.world.push_out(to, 0.38, v.y + 0.5)[0])
				if is_instance_valid(j.get("door")):
					j.door.want = 0.0
					g.sound.sfx("punch", 0.35)

func _tick_eat(j: Dictionary, p: Actor, dt: float) -> void:
	if p.vehicle != null:
		cancel()
		return
	match j.step:
		"walk":
			if p.p.distance_to(j.last) > 2.5:
				cancel()
				return
			if _walk(j, p, j.at, dt):
				_next(j, "eat")
				p.act("eat")
				p.hold("bowl", "L")
				p.hold("sticks", "R")
		"eat":
			p.p = j.at
			p.speed = 0.0
			p.face(j.face, dt, 10.0)
			p.lift = move_toward(p.lift, 0.08, dt * 0.4)     # ghế nhựa hơi cao
			if j.t >= 3.4:
				_next(j, "up")
				p.act("")
				p.hold("", "R")
				p.hold("", "L")
		"up":
			# đứng dậy, bước ra khỏi ghế
			p.speed = 0.0
			p.lift = move_toward(p.lift, 0.0, dt * 0.4)
			p.p = (j.at as Vector2).lerp(j.at + Vector2(0, 0.65), smoothstep(0.0, 1.0, j.t / 0.45))
			if j.t >= 0.45:
				job = null
				_free_hero(p)
				(j.done as Callable).call()

# ---------- cánh cửa ----------
## Cửa dựng riêng, phủ lên thân xe; chỉ tồn tại trong lúc mở ra đóng vào.
class Door extends Node3D:
	var hinge: Node3D
	var side := 1.0
	var open := 0.0
	var want := 1.0

	func _process(dt: float) -> void:
		open = move_toward(open, want, dt * 3.8)
		hinge.rotation.y = -side * smoothstep(0.0, 1.0, open) * 1.1
		if want == 0.0 and open == 0.0:
			queue_free()

static func _door(v: Vehicle, s: float) -> Door:
	var d: Dictionary = DOORS[v.type]
	var paint := Color(v.color).srgb_to_linear()
	var z0: float = d.z0
	var z1: float = d.z1
	var y0: float = d.y0
	var yb: float = d.yb
	var y1: float = d.y1
	var x: float = d.x
	var xg: float = d.xg
	var top: float = z1 - float(d.rake)
	var door := Door.new()
	door.side = s
	# khoang tối và lưng ghế lộ ra khi cửa mở
	var hole := _mesh()
	_slab(hole, s * (x + 0.002), s * (x + 0.005), [Vector2(z0, y0), Vector2(z1, y0), Vector2(z1, yb), Vector2(z0, yb)], DARK)
	_slab(hole, s * (xg + 0.002), s * (xg + 0.005), [Vector2(z0, yb), Vector2(z1, yb), Vector2(top, y1 - 0.04), Vector2(z0, y1 - 0.04)], DARK)
	_slab(hole, s * (x + 0.006), s * (x + 0.009), [Vector2(z0 + 0.08, y0 + 0.2), Vector2(z0 + 0.46, y0 + 0.2), Vector2(z0 + 0.34, yb), Vector2(z0 + 0.04, yb)], SEAT)
	door.add_child(_instance(hole))
	# cánh cửa quay quanh bản lề phía trước
	door.hinge = Node3D.new()
	door.hinge.position = Vector3(s * x, 0, z1)
	door.add_child(door.hinge)
	var leaf := _mesh()
	var back := z0 - z1
	var top_rel := top - z1
	_slab(leaf, s * 0.012, s * 0.05, [Vector2(back, y0), Vector2(0, y0), Vector2(0, yb), Vector2(back, yb)], paint)
	for b: Array in d.get("band", []):
		_slab(leaf, s * 0.05, s * 0.056 if b[1] - b[0] > 0.3 else s * 0.062, [Vector2(back, b[0]), Vector2(0, b[0]), Vector2(0, b[1]), Vector2(back, b[1])], b[2])
	var gx := xg - x      # phần kính lùi vào trong so với thân cửa
	_slab(leaf, s * (gx + 0.012), s * (gx + 0.022), [Vector2(back, yb), Vector2(0, yb), Vector2(top_rel, y1), Vector2(back, y1)], GLASS)
	var a := s * (gx + 0.008)
	var c := s * (gx + 0.045)
	_slab(leaf, a, c, [Vector2(back, y1 - 0.06), Vector2(top_rel, y1 - 0.06), Vector2(top_rel - 0.03, y1), Vector2(back, y1)], paint)
	_slab(leaf, a, c, [Vector2(back, yb), Vector2(back + 0.07, yb), Vector2(back + 0.07, y1), Vector2(back, y1)], paint)
	_slab(leaf, a, c, [Vector2(-0.08, yb), Vector2(0, yb), Vector2(top_rel, y1), Vector2(top_rel - 0.08, y1)], paint)
	_slab(leaf, s * (gx + 0.008), s * 0.05, [Vector2(back, yb - 0.04), Vector2(0, yb - 0.04), Vector2(0, yb), Vector2(back, yb)], paint)
	_slab(leaf, s * 0.05, s * 0.075, [Vector2(back + 0.1, yb - 0.16), Vector2(back + 0.28, yb - 0.16), Vector2(back + 0.28, yb - 0.11), Vector2(back + 0.1, yb - 0.11)], GLASS)
	door.hinge.add_child(_instance(leaf))
	v.chassis.add_child(door)
	return door

static func _mesh() -> Dictionary:
	return {"v": PackedVector3Array(), "n": PackedVector3Array(), "c": PackedColorArray()}

static func _instance(m: Dictionary) -> MeshInstance3D:
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = m.v
	arr[Mesh.ARRAY_NORMAL] = m.n
	arr[Mesh.ARRAY_COLOR] = m.c
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = Data.shared("paint", "paint")
	return mi

# tấm phẳng: đa giác lồi (z, y) kéo dày từ x0 tới x1; vẽ cả hai mặt cho khỏi lo chiều tam giác
static func _slab(m: Dictionary, x0: float, x1: float, poly: Array, col: Color) -> void:
	var tri := func(a: Vector3, b: Vector3, c: Vector3, n: Vector3) -> void:
		for q: Vector3 in [a, b, c, a, c, b]:
			m.v.append(q)
			m.n.append(n)
			m.c.append(col)
	var lo := minf(x0, x1)
	var hi := maxf(x0, x1)
	var mid := Vector2.ZERO
	for q: Vector2 in poly:
		mid += q / poly.size()
	for i in range(1, poly.size() - 1):
		for face: Array in [[lo, Vector3.LEFT], [hi, Vector3.RIGHT]]:
			tri.call(Vector3(face[0], poly[0].y, poly[0].x), Vector3(face[0], poly[i].y, poly[i].x), Vector3(face[0], poly[i + 1].y, poly[i + 1].x), face[1])
	for i in poly.size():
		var a: Vector2 = poly[i]
		var b: Vector2 = poly[(i + 1) % poly.size()]
		var e := b - a
		var out := Vector2(e.y, -e.x).normalized()
		if out.dot((a + b) * 0.5 - mid) < 0.0:
			out = -out
		var n := Vector3(0, out.y, out.x)
		tri.call(Vector3(lo, a.y, a.x), Vector3(hi, a.y, a.x), Vector3(hi, b.y, b.x), n)
		tri.call(Vector3(lo, a.y, a.x), Vector3(hi, b.y, b.x), Vector3(lo, b.y, b.x), n)
