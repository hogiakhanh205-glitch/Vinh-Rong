class_name Acts
extends Node3D
## Việc phụ: tiệm súng, quán hủ tiếu, tiệm sơn xe, đèn lồng, xe ôm, đua đêm, cú bay.

const GUN := Vector2(39.8, 0)
const FOOD := Vector2(-62, 17)
const RACE := Vector2(155, 190)
# hai chiếc ghế nhựa đỏ bên quầy hủ tiếu: [chỗ ngồi, hướng quay vào bàn]
const STOOLS := [[Vector2(-64.8, 15.6), -PI / 2], [Vector2(-59.2, 15.6), PI / 2]]
const PARKED := [
	["scooter", -128.5, 146.6, PI / 2, "#e0232f"], ["sport", 70.0, 101.6, PI / 2, "#7c3aed"], ["scooter", -55.0, 27.0, -PI / 2, "#1565c0"],
	["sedan", -116.0, -49.0, PI / 2, ""], ["sport", 39.8, 12.0, 0.0, "#00b5d8"], ["scooter", -164.0, 14.0, 0.0, "#f4a300"], ["van", 180.0, 99.0, PI / 2, ""]
]
const LANTERNS := [[-124, 132], [-180, 22], [8, 10], [20, 296], [-244, 100], [236, 0], [-40, -250], [10, -44], [-40, -101.6], [190, 71], [124, 186], [-124, -186]]
const DESTS := [["Chợ Đêm", -62, 27], ["Bến Xe", -164, 4], ["Bệnh Viện", -124, -50], ["Bến Cảng số 4", 186, 95], ["Tháp Hắc Long", 0, -100], ["Xóm Chài", -124, 151], ["Bãi Biển", 20, 221], ["Khu Biệt Thự", -186, -158]]

var g: Game
var job: Variant = null
var wait := 3.0
var spray_cd := 0.0
var park_t := 0.0
var t := 0.0
var parked: Array = []
var lamps: Array = []
var leaving: Array = []     # khách đã xuống xe: trả tiền, vẫy chào rồi đi

func _init(game: Game) -> void:
	g = game

func _ready() -> void:
	var red := U.glow_mat(Color("#ff2a3c"))
	var gold := U.glow_mat(Color("#ffc145"))
	var ball := SphereMesh.new()
	ball.radius = 0.42
	ball.height = 0.72
	ball.radial_segments = 12
	ball.rings = 6
	for i in LANTERNS.size():
		var at: Array = LANTERNS[i]
		var n := Node3D.new()
		n.add_child(U.part(ball, red))
		for dy in [0.39, -0.39]:
			n.add_child(U.part(U.box(0.34, 0.1, 0.34), gold, Vector3(0, dy, 0)))
		n.add_child(U.part(U.box(0.07, 0.36, 0.07), gold, Vector3(0, -0.62, 0)))
		n.position = Vector3(at[0], g.world.ground_y(at[0], at[1]) + 1.3, at[1])
		add_child(n)
		lamps.append({"node": n, "p": Vector2(at[0], at[1])})
	parked.resize(PARKED.size())

## Luôn có xe để lấy gần các điểm quen.
func park() -> void:
	var p := g.player_pos()
	for i in PARKED.size():
		var d: Array = PARKED[i]
		var old = parked[i] if is_instance_valid(parked[i]) else null
		var spot := Vector2(d[1], d[2])
		if old != null and not old.removed and not old.dead and old.pos().distance_to(spot) < 30.0:
			continue
		if old != null and (old == g.hero.vehicle or (not old.removed and old.pos().distance_to(p) < 70.0)):
			continue
		if g.vehicles.any(func(v): return v.pos().distance_to(spot) < 6.0):
			continue
		var v := Vehicle.make(g, d[0], d[1], d[2], d[3], d[4])
		v.keep = true
		parked[i] = v

func cancel() -> void:
	if job == null:
		return
	var rider = job.rig
	job = null
	wait = 7.0
	if is_instance_valid(rider):
		rider.queue_free()
	if not g.story.running():
		g.hud.timer("")

func mark() -> Variant:
	return job.p if job != null else null

func eat() -> void:
	var p := g.hero
	if p.hp >= p.max_hp:
		g.hud.toast("Cô Sáu: \"No rồi thì để bụng tối ăn con.\"")
		return
	var seat: Array = STOOLS[0] if p.p.x < FOOD.x else STOOLS[1]
	g.moves.eat(seat[0], seat[1], _served)

# ăn xong mới tính tiền và hồi máu
func _served() -> void:
	var p := g.hero
	if g.money < 50000:
		g.hud.toast("Cô Sáu: \"Ghi sổ thôi, lần này cô đãi.\"")
		p.hp = p.max_hp
		return
	g.add_money(-50000)
	p.hp = p.max_hp
	g.sound.sfx("pickup")
	g.hud.toast("Cô Sáu: \"Ăn cho nóng!\" Máu đã đầy.")

## Việc bấm DÙNG tại chỗ: [nhãn, hàm] hoặc [].
func prompt() -> Array:
	var p := g.hero
	var pos := g.player_pos()
	if p.dead or g.moves.busy():
		return []
	if not g.story.running():
		var m := g.next_mission()
		if not m.is_empty() and pos.distance_to(m.at) < 4.5:
			if g.security.level > 0:
				return ["Cắt đuôi an ninh trước đã", Callable()]
			return ["Bắt đầu Chương %d: %s" % [m.chapter, m.title], func(): g.start_mission(m)]
		if pos.distance_to(RACE) < 7.0 and g.security.level == 0:
			return ["Đua đêm · thưởng 1.500.000₫", func(): g.start_mission(Missions.SIDE_RACE)]
	if p.vehicle == null and p.p.distance_to(GUN) < 3.2:
		return ["Vào tiệm Đồ Nghề Ông Bảy", func(): g.hud.shop()]
	if p.vehicle == null and p.p.distance_to(FOOD) < 3.2:
		return ["Ăn tô hủ tiếu · 50.000₫", eat]
	return []

## Biểu tượng trên bản đồ: {p, c, t, edge, small}
func icons(big: bool) -> Array:
	var list := [
		{"p": GUN, "c": Color("#2ee6c5"), "t": "S"}, {"p": FOOD, "c": Color("#2ee6c5"), "t": "♥"},
		{"p": g.spray_at(), "c": Color("#2ee6c5"), "t": "✦"}, {"p": RACE, "c": Color("#ff7ad9"), "t": "Đ"}
	]
	if job != null:
		list.append({"p": job.p, "c": Color("#ff7ad9"), "t": "★", "edge": true})
	if big:
		for i in lamps.size():
			if not g.lanterns[i]:
				list.append({"p": lamps[i].p, "c": Color("#ff3b4e"), "small": true})
	return list

func _spray(dt: float) -> void:
	var v := g.hero.vehicle
	if spray_cd > 0.0:
		spray_cd -= dt
	if v == null or v.dead or v.type == "truck" or spray_cd > 0.0 or g.security.locked:
		return
	if v.pos().distance_to(g.spray_at()) > 6.0 or absf(v.speed) > 9.0:
		return
	var wanted := g.security.level > 0
	if not wanted and v.hp >= v.spec.hp * 0.97:
		return
	g.add_money(-mini(g.money, 500000))
	g.security.clear(true)
	v.hp = v.spec.hp
	spray_cd = 12.0
	g.hud.fade_flash()
	g.sound.sfx("pickup")
	g.hud.toast("Sơn mới, biển số mới. Hết truy nã!" if wanted else "Chú Tư đã sửa xe như mới")

func _xeom(dt: float) -> void:
	var v := g.hero.vehicle
	var on_bike := v != null and v.is_bike() and not v.dead
	var free := not g.story.running() and g.security.level == 0 and not g.cinema.active
	if job == null:
		if not on_bike or not free:
			return
		wait -= dt
		if wait > 0.0:
			return
		var p := g.player_pos()
		var w := g.world
		for n in 30:
			var x0 := w.road(randi_range(0, w.n_blocks - 1)) + w.road_w / 2.0
			var z0 := w.road(randi_range(0, w.n_blocks - 1)) + w.road_w / 2.0
			var along := randf_range(6.0, w.block - 6.0)
			var side := randi() % 4
			var at := Vector2(
				x0 + (along if side < 2 else (1.2 if side == 2 else w.block - 1.2)),
				z0 + (1.2 if side == 0 else (w.block - 1.2 if side == 1 else along)))
			var d := at.distance_to(p)
			if d < 40.0 or d > 110.0 or w.push_out(at, 0.5, 0.5)[1] != Vector2.ZERO:
				continue
			var rig := Human.new().setup(Crowd.civ_look())
			add_child(rig)
			rig.position = Vector3(at.x, w.ground_y(at.x, at.y), at.y)
			job = {"stage": "pickup", "p": at, "rig": rig}
			g.hud.toast("Có khách gọi xe ôm! Theo dấu ★ màu hồng")
			return
		return
	var j: Dictionary = job
	if j.stage == "pickup":
		var p := g.player_pos()
		j.rig.animate(dt, 0.0, false, 0.0, 0.0, false, false, true)
		j.rig.rotation.y = atan2(p.x - j.p.x, p.y - j.p.y)
		if not free or p.distance_to(j.p) > 170.0:
			cancel()
			return
		if on_bike and v.pos().distance_to(j.p) < 3.8 and absf(v.speed) < 5.0:
			var far := DESTS.filter(func(d): return Vector2(d[1], d[2]).distance_to(j.p) > 95.0)
			var dest: Array = far.pick_random()
			var to := Vector2(dest[1], dest[2])
			var dist := to.distance_to(j.p)
			var right := Vector2(-cos(v.heading), sin(v.heading))
			var s := 1.0 if (j.p - v.pos()).dot(right) > 0.0 else -1.0
			j.merge({"stage": "walk", "from": j.p, "p": to, "name": dest[0], "bike": v, "side": s, "t": 0.0, "time": dist / 9.0 + 14.0, "pay": roundi(dist * 3.0) * 1000, "hp": v.hp}, true)
			j.at = j.from
			g.sound.sfx("pickup")
			g.hud.toast("\"Chở tui tới %s nha!\"" % dest[0])
		return
	if j.stage == "walk" or j.stage == "climb":
		_board(j, v, dt, free and on_bike and v == j.bike)
		return
	j.time -= dt
	if not free or v != j.bike or not on_bike or j.time <= 0.0:
		g.hud.toast("\"Trễ quá rồi, tui đi bộ!\"" if j.time <= 0.0 else "\"Thôi tui xuống đây!\"")
		cancel()
		return
	g.hud.timer("XE ÔM → %s · %ds" % [j.name.to_upper(), ceili(j.time)])
	if v.pos().distance_to(j.p) < 9.0 and absf(v.speed) < 3.5:
		var tip: int = roundi(j.pay * 0.3 / 1000.0) * 1000 if v.hp >= j.hp - 1.0 else 0
		g.add_money(j.pay + tip)
		g.sound.sfx("money")
		g.hud.toast("+%s%s" % [U.money(j.pay + tip), " (có tiền boa chạy êm)" if tip > 0 else ""])
		_alight(j, v)
		job = null
		g.hud.timer("")
		wait = 5.0

# chỗ đứng cạnh yên sau và chỗ ngồi sau lưng tài xế
func _beside(v: Vehicle, s: float) -> Vector2:
	return v.pos() + Vector2(-cos(v.heading), sin(v.heading)) * s * 0.62 - Vector2(sin(v.heading), cos(v.heading)) * 0.66

func _stand(rig: Human, at: Vector2, face: float) -> void:
	rig.position = Vector3(at.x, g.world.ground_y(at.x, at.y), at.y)
	rig.rotation.y = face

## Khách đi bộ tới cạnh xe rồi vắt chân leo lên yên sau.
func _board(j: Dictionary, v: Vehicle, dt: float, ok: bool) -> void:
	var rig: Human = j.rig
	# chạy mất thì khách đứng lại chờ tiếp
	if not ok or (j.stage == "walk" and (absf(v.speed) > 3.0 or v.pos().distance_to(j.at) > 7.0)):
		if not ok:
			cancel()
			return
		rig.reset_pose()
		j.stage = "pickup"
		j.p = j.at
		return
	var s: float = j.side
	var side := _beside(v, s)
	j.t += dt
	if j.stage == "walk":
		var d: Vector2 = side - j.at
		var step := 2.6 * dt
		if d.length() > step and j.t < 4.0:
			j.at += d.normalized() * step
			_stand(rig, j.at, atan2(d.x, d.y))
			rig.animate(dt, 2.6)
		else:
			j.stage = "climb"
			j.t = 0.0
			rig.act("mount")
		return
	var u := smoothstep(0.0, 1.0, j.t / 0.5)
	var seat := v.lean.to_global(Vector3(0, 0.04, -0.66))
	rig.position = Vector3(side.x, g.world.ground_y(side.x, side.y), side.y).lerp(seat, u)
	rig.rotation.y = v.heading
	rig.animate(dt, 0.0, u > 0.7)
	# đã leo được nửa chừng mà tài xế rồ ga thì coi như ngồi yên luôn
	if j.t >= 0.5 or absf(v.speed) > 3.0:
		rig.reset_pose()
		rig.reparent(v.lean, false)
		rig.position = Vector3(0, 0.04, -0.66)
		rig.rotation = Vector3.ZERO
		rig.animate(0.0, 0.0, true)
		j.stage = "ride"

## Tới nơi: khách leo xuống, đưa tiền, vẫy chào rồi đi bộ đi.
func _alight(j: Dictionary, v: Vehicle) -> void:
	var rig: Human = j.rig
	var seat := rig.global_position
	rig.reparent(self, false)
	rig.position = seat
	rig.reset_pose()
	rig.act("mount")
	var s: float = j.side
	leaving.append({"rig": rig, "t": 0.0, "seat": seat, "to": _beside(v, s * 1.35), "heading": v.heading})

func _depart(dt: float) -> void:
	for i in range(leaving.size() - 1, -1, -1):
		var l: Dictionary = leaving[i]
		var rig: Human = l.rig
		var was: float = l.t
		l.t += dt
		var to: Vector2 = l.to
		var ground := Vector3(to.x, g.world.ground_y(to.x, to.y), to.y)
		var hero := g.player_pos()
		var look := atan2(hero.x - to.x, hero.y - to.y)
		if l.t < 0.5:
			rig.position = (l.seat as Vector3).lerp(ground, smoothstep(0.0, 1.0, l.t / 0.5))
			rig.rotation.y = lerp_angle(l.heading, look, l.t / 0.5)
			rig.animate(dt, 0.0)
		elif l.t < 1.7:
			if was < 0.5:
				rig.hold("money", "R")
				rig.act("pay")
			rig.position = ground
			rig.rotation.y = look
			rig.animate(dt, 0.0)
		elif l.t < 2.8:
			if was < 1.7:
				rig.hold("", "R")
				rig.act("wave")
			rig.animate(dt, 0.0)
		elif l.t < 6.5:
			if was < 2.8:
				rig.act("")
			# quay lưng đi khỏi xe
			var away := (to - hero).normalized()
			if away == Vector2.ZERO:
				away = Vector2(1, 0)
			to = g.world.push_out(to + away * 1.5 * dt, 0.35, 0.6)[0]
			l.to = to
			_stand(rig, to, atan2(away.x, away.y))
			rig.animate(dt, 1.5)
		else:
			rig.queue_free()
			leaving.remove_at(i)

func tick(dt: float, rdt: float) -> void:
	var v := g.hero.vehicle
	var pos := g.player_pos()
	t += rdt
	for i in lamps.size():
		var l: Dictionary = lamps[i]
		var node: Node3D = l.node
		node.visible = not g.lanterns[i] and not g.cinema.active
		if not node.visible:
			continue
		node.rotation.y += rdt * 1.5
		node.position.y = g.world.ground_y(l.p.x, l.p.y) + 1.25 + sin(t * 2.0 + i) * 0.15
		if not g.cinema.active and not g.hero.dead and pos.distance_to(l.p) < (2.8 if v != null else 1.6) and g.hero.y < 3.0:
			g.lanterns[i] = true
			var n := g.lanterns.count(true)
			g.add_money(500000)
			g.sound.sfx("win")
			g.hud.toast("Đèn lồng %d/12  +500.000₫" % n, true)
			if n == 12:
				g.add_money(15000000)
				g.hero.armor = 100.0
				g.hud.toast("Đủ 12 đèn lồng! +15.000.000₫")
	park_t -= rdt
	if park_t <= 0.0:
		park_t = 3.0
		if not g.story.running():
			park()
	if g.cinema.active:
		return
	if v != null:
		if v.air > 0.2:
			g.slow_t = maxf(g.slow_t, 0.08)
		if v.landed > 0.6:
			var r := roundi(v.landed * 6.0) * 50000
			g.add_money(r)
			g.sound.sfx("win")
			g.hud.toast("CÚ BAY %.1fs  +%s" % [v.landed, U.money(r)], true)
		v.landed = 0.0
	_spray(rdt)
	_xeom(dt)
	_depart(dt)
