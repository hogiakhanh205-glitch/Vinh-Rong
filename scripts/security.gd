class_name Security
extends RefCounted
## Truy nã của An ninh Hắc Long và trí tuệ chiến đấu của địch.

const THRESH := [0, 10, 45, 100, 180, 280]

var g: Game
var heat := 0.0
var level := 0
var unseen := 0.0
var cars: Array[Vehicle] = []
var units: Array[Actor] = []
var spawn_t := 0.0
var arrest_t := 0.0
var locked := false

func _init(game: Game) -> void:
	g = game

static func spawn_foe(game: Game, at: Vector2, o := {}) -> Actor:
	var weapon: String = o.get("weapon", "fists")
	var look: String = o.get("look", "thug%d" % (randi() % 4))
	var a := Actor.make(game, look, at, o.get("heading", randf_range(0, TAU)), "foe", o.get("hp", 60.0), weapon)
	var by := func(d: Dictionary, other: float) -> float: return d.get(weapon, other)
	a.ai = {
		"melee": weapon == "fists", "acc": o.get("acc", 0.34), "dmg": o.get("dmg", by.call({"smg": 4.0, "shotgun": 13.0, "rifle": 9.0}, 7.0)),
		"rate": o.get("rate", by.call({"smg": 0.6, "shotgun": 2.0, "rifle": 1.0}, 1.45)), "sight": o.get("sight", 20.0),
		"alert": o.get("alert", false), "hold": o.get("hold", false), "pref": 7.0 if weapon == "shotgun" else 13.0, "cd": randf_range(0.8, 1.6),
		"los_t": 0.0, "los": false, "side": 1.0 if randf() < 0.5 else -1.0, "strafe": 0.0, "strafe_t": 0.0, "stuck": 0.0, "officer": false, "no_hit": false,
	}
	return a

static func fighter(game: Game, a: Actor, dt: float) -> void:
	var f: Dictionary = a.ai
	var p := game.hero
	a.speed = 0.0
	if a.dead or a.down_t > 0.0 or p.dead:
		return
	var tp := game.player_pos()
	var ty := p.vehicle.y if p.vehicle != null else p.y
	var d := tp - a.p
	var dist := d.length()
	f.los_t -= dt
	if f.los_t <= 0.0:
		f.los = dist < 80.0 and game.world.ray(Vector3(a.p.x, a.y + 1.5, a.p.y), Vector3(tp.x, ty + 1.2, tp.y)) >= 1.0
		f.los_t = 0.22 + randf() * 0.2
	if not f.alert:
		if dist < f.sight and f.los:
			f.alert = true
			for o: Actor in game.actors:
				if o.ai != null and o.team == a.team and o.p.distance_to(a.p) < 18.0 and o.ai.sight > 0.0:
					o.ai.alert = true
		return
	a.face(atan2(d.x, d.y), dt, 9.0)
	var m := Vector2.ZERO
	var n := d / maxf(dist, 0.001)
	var side := Vector2(-n.y, n.x)
	if f.melee:
		if dist > 1.5:
			m = n * (4.6 if f.officer else 4.0)
		elif p.vehicle == null and not f.no_hit:
			f.cd -= dt
			if f.cd <= 0.0:
				f.cd = randf_range(0.9, 1.4)
				a.punch_t = 1.0
				game.combat.hurt_player(f.dmg)
				game.sound.sfx("punch", 0.8)
	else:
		if not f.hold and (not f.los or dist > f.pref + 4.0):
			m = n * 3.6
		elif not f.hold and dist < 5.0:
			m = -n * 2.4
		f.strafe_t -= dt
		if f.strafe_t <= 0.0:
			f.strafe_t = randf_range(0.8, 2.0)
			f.strafe = 0.0 if f.hold else U.pick([-1.0, 0.0, 0.0, 1.0]) * 1.7
		m += side * f.strafe
		if f.los and dist < 34.0:
			f.cd -= dt
			if f.cd < 0.5:
				a.aim_t = 0.4
			if f.cd <= 0.0:
				f.cd = randf_range(f.rate * 0.8, f.rate * 1.4)
				a.aim_t = 0.7
				game.combat.enemy_shot(a.p.x, a.y, a.p.y, a.heading, f.acc, f.dmg)
	if not f.los and not f.hold:
		m += side * f.side * 2.0
	if m != Vector2.ZERO:
		var before := a.p
		a.move(m, dt)
		if a.p.distance_to(before) < m.length() * dt * 0.35:
			f.stuck += dt
			if f.stuck > 0.6:
				f.side *= -1.0
				f.stuck = 0.0

func crime(points: float) -> void:
	if g.no_heat or g.downed != null or g.cinema.active:
		return
	heat = minf(420.0, heat + points)
	var lv := 0
	for i in range(1, 6):
		if heat >= THRESH[i]:
			lv = i
	unseen = 0.0
	if lv > level:
		level = lv
		g.hud.toast("An ninh Hắc Long truy nã bạn · mức %d" % lv)
		g.sound.sfx("whoosh", 0.7)

func set_level(n: int) -> void:
	if n > level:
		g.sound.sfx("whoosh", 0.7)
	level = n
	heat = THRESH[n]
	unseen = 0.0
	spawn_t = 0.0

func clear(silent := false) -> void:
	if level > 0 and not silent:
		g.hud.toast("Đã cắt đuôi an ninh")
		g.sound.sfx("pickup")
	level = 0
	heat = 0.0
	unseen = 0.0
	arrest_t = 0.0
	locked = false
	for c in cars:
		if is_instance_valid(c):
			c.stand_down = true
			c.siren_on = false
	for u in units:
		if is_instance_valid(u):
			u.stand_down = true
	g.sound.siren(0.0)

func reset() -> void:
	clear(true)
	for c in cars:
		if is_instance_valid(c) and c != g.hero.vehicle:
			c.remove()
	for u in units:
		if is_instance_valid(u):
			u.remove()
	cars.clear()
	units.clear()

func spawn_car() -> void:
	var p := g.player_pos()
	var nodes := []
	for i in g.world.n_blocks + 1:
		for j in g.world.n_blocks + 1:
			var q := Vector2(g.world.road(i), g.world.road(j))
			var d := q.distance_to(p)
			if d > 55.0 and d < 115.0 and not g.vehicles.any(func(v): return v.pos().distance_to(q) < 8.0):
				nodes.append(q)
	if nodes.is_empty():
		return
	var at: Vector2 = nodes.pick_random()
	var car := Vehicle.make(g, "sec", at.x, at.y, atan2(p.x - at.x, p.y - at.y))
	car.driver = "npc"
	car.ai = "pursuit"
	car.siren_on = true
	cars.append(car)

func _waypoint(car: Vehicle, t: Vector2) -> Vector2:
	var sp := g.world.block + g.world.road_w
	var r0 := g.world.road(0)
	var n := g.world.n_blocks
	if car.wp == null or car.pos().distance_to(car.wp) < 9.0:
		var i := clampi(roundi((car.x - r0) / sp), 0, n)
		var j := clampi(roundi((car.z - r0) / sp), 0, n)
		if car.pos().distance_to(Vector2(g.world.road(i), g.world.road(j))) < 13.0:
			var ti := clampi(roundi((t.x - r0) / sp), 0, n)
			var tj := clampi(roundi((t.y - r0) / sp), 0, n)
			if i != ti and absi(ti - i) >= absi(tj - j):
				i += signi(ti - i)
			elif j != tj:
				j += signi(tj - j)
		car.wp = Vector2(g.world.road(i), g.world.road(j))
	return car.wp

func _deploy(car: Vehicle) -> void:
	car.deployed = true
	var right := Vector2(-cos(car.heading), sin(car.heading))
	for s in [-1.0, 1.0]:
		if units.size() >= 8:
			break
		var weapon := ("smg" if level >= 4 else "pistol") if level >= 2 else "fists"
		var a := spawn_foe(g, car.pos() + right * s * 1.9, {"look": "sec", "weapon": weapon, "hp": 55.0 + level * 8.0, "acc": 0.24 + level * 0.035, "dmg": 4.0 if level >= 4 else 6.0, "rate": 0.8 if level >= 4 else 1.7 - level * 0.1, "alert": true, "sight": 60.0})
		a.team = "sec"
		a.ai.officer = true
		a.car = car
		units.append(a)

func _pursue(car: Vehicle, dt: float) -> void:
	var p := g.hero
	var pv := p.vehicle
	var t := g.player_pos()
	var d := car.pos().distance_to(t)
	car.los_t -= dt
	if car.los_t <= 0.0:
		car.los = g.world.ray(Vector3(car.x, 1.2, car.z), Vector3(t.x, 1.2, t.y), 1.0) >= 1.0
		car.los_t = 0.3
	if car.deployed:
		car.controls(0.0, 1.0 if car.speed > 0.6 else 0.0, 0.0)
		if d > 30.0:
			car.deployed = false
			for u in units:
				if is_instance_valid(u) and u.car == car:
					u.stand_down = true
		return
	if pv == null and d < 15.0 and car.los:
		car.throttle = 0.0
		car.brake = 1.0 if car.speed > 0.6 else 0.0
		if absf(car.speed) < 5.0:
			_deploy(car)
		return
	var goal := t
	if pv != null:
		goal += Vector2(pv.vx, pv.vz) * 0.45
	if not car.los or d > 75.0:
		goal = _waypoint(car, t)
	else:
		car.wp = null
	car.drive_to(goal.x, goal.y, car.spec.max * (0.55 + level * 0.08), dt)

func tick(dt: float) -> void:
	var p := g.hero
	var t := g.player_pos()
	if level > 0:
		var seen := false
		for c in cars:
			if is_instance_valid(c) and not c.dead and not c.stand_down and c.pos().distance_to(t) < 55.0 and c.los:
				seen = true
				break
		if not seen:
			for u in units:
				if is_instance_valid(u) and not u.dead and not u.stand_down and u.ai.los and u.p.distance_to(t) < 40.0:
					seen = true
					break
		unseen = 0.0 if seen else unseen + dt
		if unseen > 8.0 + level * 2.5 and not locked:
			clear()
		spawn_t -= dt
		var want: int = [0, 1, 2, 3, 4, 4][level]
		var active := cars.filter(func(c): return is_instance_valid(c) and not c.dead and not c.stand_down and not c.deployed).size()
		if level > 0 and spawn_t <= 0.0 and active < want and cars.size() < 7:
			spawn_car()
			spawn_t = 4.0 - level * 0.4
	var near := 999.0
	for i in range(cars.size() - 1, -1, -1):
		var c = cars[i]
		if not is_instance_valid(c) or c.removed:
			cars.remove_at(i)
			continue
		if c.driver == "player":
			c.siren_on = false
			cars.remove_at(i)
			continue
		var d: float = c.pos().distance_to(t)
		if d > 190.0 or (c.dead and c.boom_t <= 0.0 and c.burn_t <= 0.0) or (c.stand_down and d > 70.0):
			cars.remove_at(i)
			c.remove()
			continue
		if c.dead:
			c.siren_on = false
			c.ai = ""
		elif c.stand_down:
			c.controls(0.0, 0.7 if c.speed > 0.6 else 0.0, 0.0)
		else:
			_pursue(c, dt)
			near = minf(near, d)
	for i in range(units.size() - 1, -1, -1):
		var u = units[i]
		if not is_instance_valid(u) or u.removed:
			units.remove_at(i)
			continue
		var d: float = u.p.distance_to(t)
		if d > 130.0 or (u.dead and u.dead_t > 9.0) or (u.stand_down and d > 45.0):
			units.remove_at(i)
			u.remove()
			continue
		if u.stand_down:
			u.speed = 0.0
			continue
		if level >= 2 and u.ai.melee:
			u.ai.melee = false
			u.set_weapon("pistol")
			u.ai.dmg = 6.0
			u.ai.rate = 1.5
		u.ai.no_hit = level == 1
	# bị tóm khi ở mức 1
	var grabbed := false
	if level == 1 and not p.dead:
		if p.vehicle == null:
			grabbed = units.any(func(u): return not u.dead and not u.stand_down and u.down_t <= 0.0 and u.p.distance_to(p.p) < 2.2)
		else:
			grabbed = absf(p.vehicle.speed) < 1.0 and cars.any(func(c): return not c.dead and not c.stand_down and c.pos().distance_to(t) < 6.5)
	arrest_t = arrest_t + dt if grabbed else maxf(0.0, arrest_t - dt * 2.0)
	if arrest_t > 1.5:
		arrest_t = 0.0
		g.player_down("arrest")
	g.sound.siren(1.0 - near / 110.0 if level > 0 and near < 110.0 else 0.0)
