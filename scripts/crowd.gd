class_name Crowd
extends RefCounted
## Người đi bộ trên vỉa hè.

var g: Game
var count := 16
var list: Array[Actor] = []
var tick := 0.0

func _init(game: Game) -> void:
	g = game

func corners(i: int, j: int) -> Array:
	var w := g.world
	var x0 := w.road(i) + w.road_w / 2.0 + 1.8
	var z0 := w.road(j) + w.road_w / 2.0 + 1.8
	var x1 := w.road(i) + w.road_w / 2.0 + w.block - 1.8
	var z1 := w.road(j) + w.road_w / 2.0 + w.block - 1.8
	return [Vector2(x0, z0), Vector2(x1, z0), Vector2(x1, z1), Vector2(x0, z1)]

static func civ_look() -> String:
	return "civ%d" % (randi() % 24)

func spawn(centre: Vector2, lo: float, hi: float) -> Actor:
	for attempt in 20:
		var c := corners(randi_range(0, g.world.n_blocks - 1), randi_range(0, g.world.n_blocks - 1))
		var k := randi() % 4
		var p: Vector2 = c[k].lerp(c[(k + 1) % 4], randf())
		var d := p.distance_to(centre)
		if d < lo or d > hi:
			continue
		var a := Actor.make(g, civ_look(), p, 0.0, "civ", 30.0)
		var dir := 1 if randf() < 0.5 else -1
		a.walk = {"c": c, "k": (k + 1) % 4 if dir > 0 else k, "dir": dir, "sp": randf_range(1.1, 1.8)}
		list.append(a)
		return a
	return null

func panic(at: Vector2, r: float) -> void:
	for a in list:
		if not a.dead and a.p.distance_to(at) < r:
			a.flee_t = randf_range(3.5, 6.0)
			a.from = at

func update(dt: float) -> void:
	var centre := g.player_pos()
	for i in range(list.size() - 1, -1, -1):
		var a := list[i]
		if a.removed or a.p.distance_to(centre) > 120.0 or (a.dead and a.dead_t > 7.0):
			list.remove_at(i)
			a.remove()
	tick -= dt
	if list.size() < count and tick <= 0.0:
		tick = 0.25
		spawn(centre, 45, 100)
	for a in list:
		if a.dead:
			continue
		a.speed = 0.0
		if a.down_t > 0.0:
			continue
		if a.flee_t > 0.0:
			a.flee_t -= dt
			var ang := atan2(a.p.x - a.from.x, a.p.y - a.from.y)
			a.face(ang, dt, 8.0)
			a.move(Vector2(sin(ang), cos(ang)) * 4.6, dt)
		else:
			var w: Dictionary = a.walk
			var d: Vector2 = w.c[w.k] - a.p
			if d.length() < 0.8:
				w.k = posmod(w.k + w.dir, 4)
			else:
				a.face(atan2(d.x, d.y), dt, 8.0)
				a.move(d.normalized() * float(w.sp), dt)

func fill() -> void:
	var centre := g.player_pos()
	for i in 80:
		if list.size() >= count:
			break
		spawn(centre, 8, 95)

func clear() -> void:
	for a in list:
		a.remove()
	list.clear()
