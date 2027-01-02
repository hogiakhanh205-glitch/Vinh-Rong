class_name Story
extends RefCounted
## Bộ điều phối nhiệm vụ.

var g: Game
var run: Missions = null
var def := {}
var retry := false
var cast: Array = []
var foes: Array = []
var cars: Array = []
var props: Array = []
var allies: Array = []
var fw := 0.0
var _fw_t := 0.0
var ending := -1
var fail_reason := ""

func _init(game: Game) -> void:
	g = game

func running() -> bool:
	return run != null

func start(mission: Dictionary, again := false) -> void:
	abort()
	retry = again
	g.security.reset()
	g.combat.clear_pickups()
	g.acts.cancel()
	def = mission
	run = Missions.new()
	run.s = self
	run.g = g
	g.add_child(run)
	run.play(mission.id)

func tick(dt: float) -> void:
	var r := run
	if r == null:
		return
	if fw > 0.0:
		_fireworks(dt)
	if not g.cinema.active:
		_allies(dt)
	r.step_tick.emit(dt)
	if run != r:
		return
	if fail_reason != "":
		fail(fail_reason)
	elif r.finished:
		var done := def
		var how := ending
		_drop()
		cleanup()
		g.on_mission_complete(done, how)

func fail(reason: String) -> void:
	if run == null:
		return
	var lost := def
	_drop()
	cleanup()
	g.on_mission_fail(lost, reason)

func abort() -> void:
	_drop()
	cleanup()

func _drop() -> void:
	if run != null:
		run.queue_free()
		run = null

func cleanup() -> void:
	for a in cast + foes:
		if is_instance_valid(a):
			a.remove()
	for c in cars:
		if not is_instance_valid(c):
			continue
		if c != g.hero.vehicle:
			c.remove()
		else:
			c.keep = false
			c.invuln = false
	for o in props:
		if is_instance_valid(o):
			o.queue_free()
	cast = []
	foes = []
	cars = []
	props = []
	allies = []
	fw = 0.0
	ending = -1
	fail_reason = ""
	g.marker = null
	g.hud.objective("")
	g.hud.timer("")
	g.hud.progress("", 0.0)
	g.hud.turn_hint("")
	g.hud.close_choice()
	g.hero.locked = false
	g.no_heat = false
	g.security.locked = false
	if g.hero.vehicle != null:
		g.hero.vehicle.boost = 1.0
		g.hero.vehicle.no_damage = false
	if g.racing:
		g.racing = false
		g.traffic.fill()
	g.world.set_rain(false)
	g.send_home("linh" if g.cur == "khai" else "khai")

func _allies(dt: float) -> void:
	for a: Actor in allies:
		if a.dead or a == g.hero:
			continue
		var cd: float = a.get_meta("cd", 1.0) - dt
		a.set_meta("cd", cd)
		var t: Actor = null
		var best := 32.0
		for f in foes:
			if is_instance_valid(f) and not f.removed and not f.dead:
				var d: float = f.p.distance_to(a.p)
				if d < best:
					best = d
					t = f
		if t == null:
			continue
		a.face(atan2(t.p.x - a.p.x, t.p.y - a.p.y), dt)
		a.aim_t = 0.3
		var from := Vector3(a.p.x, a.y + 1.5, a.p.y)
		if cd <= 0.0 and g.world.ray(from, Vector3(t.p.x, t.y + 1.3, t.p.y)) >= 1.0:
			a.set_meta("cd", randf_range(0.9, 1.6))
			g.combat.tracer(from - Vector3(0, 0.05, 0), Vector3(t.p.x, t.y + 1.2, t.p.y), Color("#9ffcee"))
			g.combat.flash(Vector3(a.p.x + sin(a.heading) * 0.6, a.y + 1.45, a.p.y + cos(a.heading) * 0.6), 0.6)
			g.sound.sfx("pistol", 0.35)
			t.damage(14.0)

func _fireworks(dt: float) -> void:
	fw -= dt
	_fw_t -= dt
	if _fw_t > 0.0:
		return
	_fw_t = 0.32
	var at := Vector3(randf_range(-38, 38), randf_range(108, 140), -124 + randf_range(-22, 22))
	var d := at - g.cam.position
	if d.length() < 34.0:
		at = g.cam.position + (d.normalized() if d.length() > 0.1 else Vector3.UP) * 34.0
		at.y = maxf(at.y, 110.0)
	var col: Color = U.pick([Color("#ff3b4e"), Color("#ffc145"), Color("#2ee6c5"), Color("#b388ff"), Color("#ff6ad5")])
	for i in 22:
		var u := randf_range(-1, 1)
		var a := randf_range(0, TAU)
		var r := sqrt(1.0 - u * u) * 13.0
		g.combat.puff(at, {"color": col, "add": true, "size": 1.8, "life": randf_range(0.9, 1.5), "vx": cos(a) * r, "vy": u * 13.0, "vz": sin(a) * r, "g": 7.0})
	g.sound.sfx("boom", 0.22)

# ---- đạo cụ ----
func place(a: Actor, x: float, z: float, h := 0.0, lift := 0.0) -> Actor:
	a.p = Vector2(x, z)
	a.heading = h
	a.speed = 0.0
	a.lift = lift
	a.dead = false
	a.down_t = 0.0
	a.dead_t = 0.0
	a.kick = Vector2.ZERO
	a.aim_t = 0.0
	a.sit = false
	a.hidden = false
	a.y = g.world.ground_y(x, z) + lift
	a.sync(0.0)
	return a

func as_char(key: String, x: float, z: float, h: float) -> Actor:
	g.set_char(key)
	g.exit_vehicle(true)
	place(g.hero, x, z, h)
	g.hero.hp = g.hero.max_hp
	g.yaw = h
	g.pitch = 0.22
	g.snap_camera()
	g.traffic.fill()
	g.crowd.fill()
	return g.hero

func actor(look: String, x: float, z: float, h := 0.0, lift := 0.0) -> Actor:
	var a := Actor.make(g, look, Vector2(x, z), h, "cast")
	cast.append(a)
	return place(a, x, z, h, lift)

func car(type: String, x: float, z: float, h: float, color := "") -> Vehicle:
	for v: Vehicle in g.vehicles.duplicate():
		if v != g.hero.vehicle and v.driver != "player" and not cars.has(v) and v.pos().distance_to(Vector2(x, z)) < 6.0:
			v.remove()
	var v := Vehicle.make(g, type, x, z, h, color)
	v.keep = true
	cars.append(v)
	return v

func foe(x: float, z: float, o := {}) -> Actor:
	var a := Security.spawn_foe(g, Vector2(x, z), o)
	foes.append(a)
	return a

func prop(x: float, z: float) -> void:
	var n := Node3D.new()
	n.add_child(U.part(U.box(1.1, 1.5, 0.7), U.glow_mat(Color("#343c52")), Vector3(0, 0.75, 0)))
	n.add_child(U.part(U.box(0.9, 0.12, 0.74), U.glow_mat(Color("#2ee6c5")), Vector3(0, 1.2, 0)))
	n.position = Vector3(x, g.world.ground_y(x, z), z)
	g.add_child(n)
	props.append(n)

func arm(key: String, ammo: Dictionary) -> void:
	var c: Actor = g.chars[key]
	for w in ammo:
		c.ammo[w] = maxi(c.ammo.get(w, 0), ammo[w])

func give(key: String, w: String, n: int) -> void:
	var c: Actor = g.chars[key]
	c.ammo[w] = c.ammo.get(w, 0) + n

func cam_at(a: Actor, ang: float, dist: float, height: float) -> Vector3:
	return Vector3(a.p.x + sin(a.heading + ang) * dist, a.y + height, a.p.y + cos(a.heading + ang) * dist)

func head(a: Actor) -> Vector3:
	return Vector3(a.p.x, a.y + 1.66 * a.size, a.p.y)

## Cảnh một nhân vật đang nói (hoặc nghe bộ đàm): máy quay tự đứng theo người đó.
## extra có thể thêm "cam" (med/close/low/full/two), "b" (người đối diện), "do" (diễn xuất).
func say(a: Actor, who: String, text: String, side := 0.45, extra := {}) -> Dictionary:
	var shot := {"who": who, "text": text, "cam": "med", "a": a, "side": side}
	var todo := []
	if text.begins_with("(Bộ đàm)"):
		shot["listen"] = a
		todo.append([0.0, a, "radio"])
	else:
		shot["talk"] = a
	todo.append_array(extra.get("do", []))
	shot.merge(extra, true)
	shot["do"] = todo
	if extra.has("from"):
		shot.erase("cam")
	return shot
