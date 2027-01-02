class_name Actor
extends Human
## Người trong game: máu, giáp, súng, ngã, chết.

var g: Game
var p := Vector2.ZERO
var y := 0.0
var heading := 0.0
var lift := 0.0
var team := "civ"
var hp := 60.0
var max_hp := 60.0
var armor := 0.0
var speed := 0.0
var kick := Vector2.ZERO
var dead := false
var dead_t := 0.0
var down_t := 0.0
var punch_t := 0.0
var aim_t := 0.0
var vehicle: Vehicle = null
var hidden := false
var sit := false
var wave := false
var weapon := "fists"
var invuln := false
var removed := false
var ai: Variant = null     # bộ não chiến đấu (Dictionary)
var walk: Variant = null   # đường đi bộ (Dictionary)
var flee_t := 0.0
var from := Vector2.ZERO
var car: Vehicle = null    # xe an ninh đã chở tới
var stand_down := false
var ammo := {}
var locked := false

static func make(game: Game, look: String, at: Vector2, h := 0.0, side := "civ", health := 60.0, gun := "fists") -> Actor:
	var a := Actor.new()
	a.setup(look)
	a.g = game
	a.p = at
	a.heading = h
	a.team = side
	a.hp = health
	a.max_hp = health
	a.y = game.world.ground_y(at.x, at.y)
	game.add_child(a)
	game.actors.append(a)
	if gun != "fists":
		a.set_weapon(gun)
	a.sync(0.0)
	return a

func set_weapon(id: String) -> void:
	weapon = id
	set_gun(id)

func remove() -> void:
	if removed:
		return
	removed = true
	g.actors.erase(self)
	queue_free()

func move(v: Vector2, dt: float) -> void:
	p += v * dt
	speed = v.length()
	p = g.world.clamp_bounds(g.world.push_out(p, 0.38, y + 0.5)[0])

func face(a: float, dt: float, rate := 12.0) -> void:
	heading += U.diff(a, heading) * minf(1.0, rate * dt)

func face_to(at: Vector2) -> void:
	heading = atan2(at.x - p.x, at.y - p.y)
	sync(0.0)

func knock(dir: Vector2, power: float) -> void:
	kick = dir * power
	down_t = 1.7

func damage(n: float, src := {}) -> void:
	if dead or invuln:
		return
	if armor > 0.0:
		var used := minf(armor, n * 0.75)
		armor -= used
		n -= used
	hp -= n
	if ai != null:
		ai.alert = true
	if hp <= 0.0:
		hp = 0.0
		die(src)

func die(src := {}) -> void:
	if dead:
		return
	dead = true
	dead_t = 0.0
	speed = 0.0
	g.on_actor_dead(self, src)

func tick(dt: float) -> void:
	if kick != Vector2.ZERO:
		move(kick, dt)
		speed = 0.0
		kick *= exp(-5.0 * dt)
		if kick.length() < 0.3:
			kick = Vector2.ZERO
	if dead:
		dead_t += dt
	elif down_t > 0.0:
		down_t -= dt
	if punch_t > 0.0:
		punch_t = maxf(0.0, punch_t - dt * 3.2)
	if aim_t > 0.0:
		aim_t -= dt
	sync(dt)

func sync(dt: float) -> void:
	if vehicle != null:
		return
	var gy: float = g.world.ground_y(p.x, p.y) + lift
	y = gy if lift > 0.0 or dt == 0.0 else U.damp(y, gy, 14.0, dt)
	position = Vector3(p.x, y, p.y)
	rotation.y = heading
	var eye := g.cam.position
	var far := Vector2(eye.x, eye.z).distance_to(p)
	visible = not hidden and far < 115.0
	if not visible or (far > 65.0 and dt > 0.0):
		return
	var down := 0.0
	if dead:
		down = minf(1.0, dead_t * 3.2)
	elif down_t > 0.0:
		down = clampf((1.7 - down_t) / 0.3, 0.0, 1.0) if down_t > 1.4 else minf(1.0, down_t * 2.0)
	animate(dt, 0.0 if down > 0.0 else speed, sit, down, punch_t, down == 0.0 and aim_t > 0.0 and weapon != "fists", weapon != "fists" and weapon != "pistol", wave)
