class_name Combat
extends Node3D
## Vũ khí, đạn đạo, hiệu ứng khói lửa và vật phẩm.

const WEAPONS := {
	"fists": {"name": "Tay không"},
	"pistol": {"name": "Súng lục K9", "dmg": 26.0, "cd": 0.3, "range": 60.0, "spread": 0.012, "price": 800000, "ammo": 40, "ammo_price": 200000},
	"smg": {"name": "Tiểu liên Ong Vàng", "dmg": 14.0, "cd": 0.09, "range": 50.0, "spread": 0.04, "price": 3500000, "ammo": 120, "ammo_price": 500000},
	"shotgun": {"name": "Hoa Cải 12 ly", "dmg": 14.0, "pellets": 7, "cd": 0.8, "range": 28.0, "spread": 0.075, "price": 4500000, "ammo": 24, "ammo_price": 400000},
	"rifle": {"name": "Rồng Lửa AR", "dmg": 34.0, "cd": 0.14, "range": 95.0, "spread": 0.012, "price": 9000000, "ammo": 90, "ammo_price": 800000},
}
const ORDER := ["fists", "pistol", "smg", "shotgun", "rifle"]

var g: Game
var cd := 0.0
var parts: Array = []
var pi_next := 0
var tracers: Array = []
var lines := ImmediateMesh.new()
var pickups: Array = []
var combo := 0
var combo_on: Actor = null

func _init(game: Game) -> void:
	g = game

func _ready() -> void:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.55, 1.0])
	grad.colors = PackedColorArray([Color(1, 1, 1, 1), Color(1, 1, 1, 0.6), Color(1, 1, 1, 0)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.0, 0.5)
	tex.width = 64
	tex.height = 64
	var quad := QuadMesh.new()
	for i in 110:
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		m.billboard_keep_scale = true
		m.albedo_texture = tex
		m.disable_receive_shadows = true
		var s := U.part(quad, m)
		s.visible = false
		add_child(s)
		parts.append({"node": s, "mat": m, "u": {}})
	var lm := StandardMaterial3D.new()
	lm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lm.vertex_color_use_as_albedo = true
	var li := U.part(lines, lm)
	li.custom_aabb = AABB(Vector3(-500, -10, -500), Vector3(1000, 300, 1000))
	add_child(li)

func puff(at: Vector3, o: Dictionary) -> void:
	pi_next = (pi_next + 1) % parts.size()
	var s: Dictionary = parts[pi_next]
	var node: MeshInstance3D = s.node
	var m: StandardMaterial3D = s.mat
	var size: float = o.get("size", 1.0)
	node.visible = true
	node.position = at
	node.scale = Vector3.ONE * size
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD if o.get("add", false) else BaseMaterial3D.BLEND_MODE_MIX
	var op: float = o.get("op", 1.0)
	m.albedo_color = Color(o.get("color", Color.WHITE), op)
	s.u = {"t": 0.0, "life": o.get("life", 0.5), "size": size, "grow": o.get("grow", 0.0), "v": Vector3(o.get("vx", 0.0), o.get("vy", 0.0), o.get("vz", 0.0)), "g": o.get("g", 0.0), "op": op}

func sparks(at: Vector3, n := 3, color := Color("#ffc46b")) -> void:
	for i in n:
		puff(at, {"color": color, "add": true, "size": 0.22, "life": 0.25 + randf() * 0.2, "vx": randf_range(-4, 4), "vy": randf_range(0, 4), "vz": randf_range(-4, 4), "g": 12.0})

func flash(at: Vector3, size := 0.7) -> void:
	puff(at, {"color": Color("#ffd27a"), "add": true, "size": size, "life": 0.06})

func tracer(a: Vector3, b: Vector3, color := Color("#ffe9a8")) -> void:
	tracers.append({"a": a, "b": b, "c": color, "life": 0.09})

func explosion(at: Vector3, source: Vehicle) -> void:
	var d := g.player_pos().distance_to(Vector2(at.x, at.z))
	g.sound.sfx("boom", clampf(1.2 - d / 90.0, 0.1, 1.0))
	g.shake_cam(clampf(1.1 - d / 40.0, 0.0, 0.9))
	for i in 16:
		puff(at + Vector3(randf_range(-1.5, 1.5), randf_range(0, 1.5), randf_range(-1.5, 1.5)), {"color": U.pick([Color("#ff7a2a"), Color("#ffb340"), Color("#ff4a1a")]), "add": true, "size": randf_range(2, 3.6), "grow": 3.0, "life": randf_range(0.35, 0.8), "vx": randf_range(-4, 4), "vy": randf_range(1, 5), "vz": randf_range(-4, 4)})
	for i in 10:
		puff(at + Vector3(randf_range(-1.5, 1.5), randf_range(0.5, 2), randf_range(-1.5, 1.5)), {"color": Color("#2a2c33"), "size": randf_range(2, 3), "grow": 3.5, "life": randf_range(1.2, 2.2), "vy": randf_range(2, 4), "op": 0.7})
	sparks(at + Vector3.UP, 14)
	var centre := Vector2(at.x, at.z)
	var mine := {"by_player": source != null and source.by_player}
	for a: Actor in g.actors.duplicate():
		if a.dead or a.hidden or a.vehicle != null or a.team == "cast":
			continue
		var ad := a.p.distance_to(centre)
		if ad > 8.0:
			continue
		a.knock((a.p - centre) / maxf(ad, 0.001), 12.0 - ad)
		if a == g.hero:
			hurt_player(50.0 * (1.0 - ad / 9.0))
		else:
			a.damage(100.0 * (1.0 - ad / 10.0), mine)
	for v: Vehicle in g.vehicles.duplicate():
		if v != source:
			var vd := v.pos().distance_to(centre)
			if vd < 8.0:
				v.damage(110.0 * (1.0 - vd / 9.0))
				g.traffic.hit(v)
	if source != null and g.hero.vehicle == source:
		g.exit_vehicle(true)
		hurt_player(45.0)
	g.crowd.panic(centre, 45.0)

## Địch gần hướng ngắm nhất.
func aim_target(reach: float, cone: float) -> Actor:
	var p := g.player_pos()
	var py := g.hero.y
	var best: Actor = null
	var score := 1e9
	for a: Actor in g.actors:
		if a.dead or a.hidden or (a.team != "foe" and a.team != "sec"):
			continue
		var d := a.p.distance_to(p)
		if d > reach:
			continue
		var ang := absf(U.diff(atan2(a.p.x - p.x, a.p.y - p.y), g.yaw))
		if ang > cone and d > 5.0:
			continue
		if g.world.ray(Vector3(p.x, py + 1.4, p.y), Vector3(a.p.x, a.y + 1.2, a.p.y)) < 1.0:
			continue
		var s := ang * 1.6 + d / reach
		if s < score:
			score = s
			best = a
	return best

func player_attack() -> void:
	var p := g.hero
	var v := p.vehicle
	if cd > 0.0 or p.dead or p.down_t > 0.0:
		return
	var id := p.weapon
	if v != null:
		id = ""
		for w in ["smg", "pistol"]:
			if p.ammo.get(w, 0) > 0:
				id = w
				break
	if v == null and id == "fists":
		melee()
		return
	if id == "":
		g.hud.toast("Cần súng lục hoặc tiểu liên còn đạn để bắn từ xe")
		cd = 1.5
		return
	if p.ammo.get(id, 0) <= 0:
		g.hud.toast("Hết đạn " + WEAPONS[id].name)
		cd = 0.5
		var next := "fists"
		for w in ORDER:
			if p.ammo.get(w, 0) > 0:
				next = w
		p.set_weapon(next)
		return
	var W: Dictionary = WEAPONS[id]
	p.ammo[id] -= 1
	cd = W.cd
	var bx := v.x if v != null else p.p.x
	var by := v.y + 1.25 if v != null else p.y + 1.45
	var bz := v.z if v != null else p.p.y
	var t := g.target
	var aim: Vector3
	if t != null and is_instance_valid(t) and not t.dead:
		aim = Vector3(t.p.x, t.y + 1.15, t.p.y)
	else:
		var dir := -g.cam.global_transform.basis.z
		var c := g.cam.position
		var k := g.world.ray(c, c + dir * 70.0)
		aim = c + dir * 70.0 * k
		aim.y = maxf(0.3, aim.y)
		var far := Vector2(aim.x - bx, aim.z - bz).length()
		if far < 2.0 or far > 120.0:
			aim = Vector3(bx + sin(g.yaw) * 30.0, by, bz + cos(g.yaw) * 30.0)
		elif absf(aim.y - by) < 6.0:
			aim.y = by
	var yaw := atan2(aim.x - bx, aim.z - bz)
	var fx := sin(yaw)
	var fz := cos(yaw)
	if v == null:
		p.heading = yaw
		p.aim_t = 0.8
	var off: float = v.spec.w / 2.0 + 0.2 if v != null else 0.55
	var o := Vector3(bx + fx * off - fz * 0.25, by, bz + fz * off + fx * 0.25)
	var d := Vector3(aim.x - o.x, aim.y - by, aim.z - o.z).normalized()
	for i in int(W.get("pellets", 1)):
		var s: float = W.spread
		fire_ray(o, d + Vector3(randf_range(-s, s), randf_range(-s, s) * 0.5, randf_range(-s, s)), W.range, W.dmg)
	flash(o)
	g.sound.sfx(id)
	g.shake_cam(0.22 if id == "shotgun" else (0.08 if id == "rifle" else 0.04))
	g.crowd.panic(Vector2(bx, bz), 30.0)
	g.on_gunshot(Vector2(bx, bz))

func fire_ray(o: Vector3, d: Vector3, reach: float, dmg: float) -> void:
	d = d.normalized()
	var best := reach * g.world.ray(o, o + d * reach)
	var hit: Actor = null
	var veh: Vehicle = null
	var h2 := maxf(d.x * d.x + d.z * d.z, 1e-6)
	var flat_o := Vector2(o.x, o.z)
	var flat_d := Vector2(d.x, d.z)
	for a: Actor in g.actors:
		if a == g.hero or a.dead or a.hidden or a.vehicle != null or a.team == "cast" or a.team == "ally":
			continue
		var u := (a.p - flat_o).dot(flat_d) / h2
		if u < 0.0 or u > best or (flat_o + flat_d * u).distance_to(a.p) > 0.55:
			continue
		var hy := o.y + d.y * u
		if hy < a.y - 0.2 or hy > a.y + 2.2:
			continue
		best = u
		hit = a
		veh = null
	for v: Vehicle in g.vehicles:
		if v == g.hero.vehicle:
			continue
		var f := Vector2(sin(v.heading), cos(v.heading))
		var h: float = 0.0 if v.is_bike() else v.spec.l / 2.0 - v.spec.w / 2.0
		for k in [h, -h]:
			var c: Vector2 = v.pos() + f * k
			var u := (c - flat_o).dot(flat_d) / h2
			if u < 0.0 or u > best or (flat_o + flat_d * u).distance_to(c) > v.radius():
				continue
			var hy := o.y + d.y * u
			if hy < v.y or hy > v.y + v.spec.h:
				continue
			best = u
			veh = v
			hit = null
	var e := o + d * best
	tracer(o, e)
	if hit != null:
		sparks(e, 3, Color("#fff1d0"))
		g.sound.sfx("hit", 0.8)
		if hit.team == "civ":
			g.security.crime(14)
		hit.damage(dmg, {"by_player": true})
		if not hit.dead:
			hit.kick += flat_d * 1.5
		g.hud.hit_mark()
	elif veh != null:
		sparks(e, 3)
		veh.by_player = true
		veh.damage(dmg * 0.6)
		g.traffic.hit(veh)
		if veh.type == "sec":
			g.security.crime(5)
	elif best < reach - 0.1:
		sparks(e, 2)

func melee() -> void:
	var p := g.hero
	cd = 0.4
	p.punch_t = 1.0
	var best: Actor = null
	var bd := 2.6
	for a: Actor in g.actors:
		if a == p or a.dead or a.hidden or a.vehicle != null or a.team == "cast" or a.team == "ally":
			continue
		var d := a.p.distance_to(p.p)
		var to := atan2(a.p.x - p.p.x, a.p.y - p.p.y)
		if d < bd and (absf(U.diff(to, p.heading)) < 1.4 or absf(U.diff(to, g.yaw)) < 0.9):
			bd = d
			best = a
	if best == null:
		return
	p.heading = atan2(best.p.x - p.p.x, best.p.y - p.p.y)
	var dir := (best.p - p.p) / maxf(bd, 0.001)
	combo = combo + 1 if combo_on == best else 1
	combo_on = best
	if best.team == "civ":
		g.security.crime(12)
	if combo % 3 == 0:
		best.knock(dir, 7.0)
		g.shake_cam(0.2)
	else:
		best.kick += dir * 2.4
		g.shake_cam(0.08)
	best.damage(30.0 if combo % 3 == 0 else 17.0, {"by_player": true})
	g.sound.sfx("punch")
	sparks(Vector3(best.p.x, best.y + 1.5, best.p.y), 2, Color("#fff1d0"))
	g.hud.hit_mark()

## Địch bắn về phía người chơi.
func enemy_shot(ex: float, ey: float, ez: float, heading: float, acc: float, dmg: float) -> void:
	var p := g.hero
	var v := p.vehicle
	var tx := v.x if v != null else p.p.x
	var ty := v.y if v != null else p.y
	var tz := v.z if v != null else p.p.y
	var o := Vector3(ex + sin(heading) * 0.6, ey + 1.4, ez + cos(heading) * 0.6)
	var d := Vector2(o.x - tx, o.z - tz).length()
	var chance := acc * clampf(1.15 - d / 55.0, 0.2, 1.0)
	if (absf(v.speed) if v != null else p.speed) > 4.0:
		chance *= 0.55
	if g.ability_on:
		chance *= 0.4
	var hit := randf() < chance
	var m := 0.15 if hit else 2.2
	tracer(o, Vector3(tx + randf_range(-m, m), ty + 1.1 + randf_range(-m, m) * 0.4, tz + randf_range(-m, m)), Color("#ff9a7a"))
	flash(o, 0.55)
	g.sound.sfx("pistol", clampf(1.0 - g.player_pos().distance_to(Vector2(o.x, o.z)) / 60.0, 0.0, 0.6))
	if hit:
		hurt_player(dmg)

func hurt_player(n: float) -> void:
	var p := g.hero
	if p.dead or p.invuln or g.downed != null or g.cinema.active or n <= 0.0:
		return
	var v := p.vehicle
	if v != null:
		v.damage(n * 0.9)
		n *= 0.8 if v.is_bike() else 0.3
	g.hurt_t = 0.0
	p.damage(n)
	g.hud.hurt()

func pickup(kind: String, at: Vector2, amount: int) -> void:
	var col: Color = {"money": Color("#4fe07a"), "health": Color("#ff5a7a"), "armor": Color("#63b7ff"), "ammo": Color("#ffc145")}[kind]
	var n := Node3D.new()
	var m := U.glow_mat(col)
	match kind:
		"money":
			for i in 3:
				var b := U.part(U.box(0.5, 0.09, 0.28), m, Vector3(0, i * 0.11, 0))
				b.rotation.y = i * 0.3
				n.add_child(b)
		"health":
			n.add_child(U.part(U.box(0.5, 0.17, 0.17), m))
			n.add_child(U.part(U.box(0.17, 0.5, 0.17), m))
		"armor":
			n.add_child(U.part(U.box(0.4, 0.4, 0.4), m))
		_:
			n.add_child(U.part(U.box(0.42, 0.28, 0.28), m))
	n.position = Vector3(at.x, g.world.ground_y(at.x, at.y) + 0.6, at.y)
	add_child(n)
	pickups.append({"kind": kind, "p": at, "amount": amount, "node": n, "t": 0.0})

func clear_pickups() -> void:
	for k in pickups:
		k.node.queue_free()
	pickups.clear()

func tick(dt: float, rdt: float) -> void:
	if cd > 0.0:
		cd -= rdt
	for s in parts:
		var node: MeshInstance3D = s.node
		if not node.visible:
			continue
		var u: Dictionary = s.u
		u.t += dt
		if u.t >= u.life:
			node.visible = false
			continue
		var k: float = u.t / u.life
		var v: Vector3 = u.v
		v.y -= u.g * dt
		u.v = v
		node.position += v * dt
		node.scale = Vector3.ONE * (u.size + u.grow * k)
		s.mat.albedo_color.a = u.op * (1.0 - k * k)
	lines.clear_surfaces()
	for i in range(tracers.size() - 1, -1, -1):
		tracers[i].life -= dt
		if tracers[i].life <= 0.0:
			tracers.remove_at(i)
	if not tracers.is_empty():
		var eye := g.cam.position
		lines.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
		for t in tracers:
			var a: Vector3 = t.a
			var b: Vector3 = t.b
			var side := (b - a).cross(eye - a).normalized() * 0.03
			lines.surface_set_color(Color(t.c, t.life / 0.09 * 0.9))
			for q in [a + side, b + side, b - side, a + side, b - side, a - side]:
				lines.surface_add_vertex(q)
		lines.surface_end()
	var p := g.player_pos()
	var c := g.hero
	var v := c.vehicle
	for i in range(pickups.size() - 1, -1, -1):
		var k: Dictionary = pickups[i]
		k.t += dt
		var node: Node3D = k.node
		node.rotation.y += dt * 2.4
		node.position.y = g.world.ground_y(k.p.x, k.p.y) + 0.65 + sin(k.t * 3.0) * 0.12
		if k.t > 45.0:
			node.queue_free()
			pickups.remove_at(i)
			continue
		node.visible = not g.cinema.active
		if g.cinema.active:
			continue
		if g.state == "play" and p.distance_to(k.p) < (2.8 if v != null else 1.3):
			match k.kind:
				"money":
					g.add_money(k.amount)
					g.sound.sfx("money")
				"health":
					c.hp = minf(c.max_hp, c.hp + k.amount)
					g.sound.sfx("pickup")
					g.hud.toast("+%d máu" % k.amount)
				"armor":
					c.armor = minf(100.0, c.armor + k.amount)
					g.sound.sfx("pickup")
					g.hud.toast("+%d giáp" % k.amount)
				"ammo":
					var w := c.weapon if c.weapon != "fists" else "pistol"
					c.ammo[w] = c.ammo.get(w, 0) + k.amount
					g.sound.sfx("pickup")
					g.hud.toast("+%d đạn %s" % [k.amount, WEAPONS[w].name])
			node.queue_free()
			pickups.remove_at(i)
