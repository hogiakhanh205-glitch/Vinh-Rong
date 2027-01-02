class_name Game
extends Node3D
## Vòng chơi: điều khiển, máy quay, nhiệm vụ, lưu tiến trình (chuyển từ main.js).

const SPOTS := {"khai": [Vector2(-124, 146.4), 0.0], "linh": [Vector2(62, 102.4), PI]}
const HOSPITAL := [Vector2(-124, -51), 0.0]
const STATION := [Vector2(186, -103), 0.0]
const SPRAY := Vector2(109, -62)
const SAVE := "user://save.json"
const QUALITY := {
	"high": {"scale": 1.0, "cars": 14, "peds": 22, "shadow": true, "msaa": true},
	"mid": {"scale": 0.75, "cars": 11, "peds": 15, "shadow": true, "msaa": false},
	"low": {"scale": 0.6, "cars": 7, "peds": 9, "shadow": false, "msaa": false},
}

var world: World
var traffic: Traffic
var crowd: Crowd
var combat: Combat
var security: Security
var cinema: Cinema
var story: Story
var acts: Acts
var moves: Moves
var sound: Sound
var hud: Hud
var cam: Camera3D

var vehicles: Array[Vehicle] = []
var actors: Array[Actor] = []
var abandoned: Array = []
var chars := {}
var cur := "khai"
var hero: Actor
var state := "title"       # title | play | pause | map

var yaw := 0.0
var pitch := 0.24
var cam_mode := 0
var look_t := 9.0
var cam_pos := Vector3.ZERO
var cam_look := Vector3.ZERO
var cam_snap := true
var shake := 0.0
var switching: Variant = null
var title_a := 0.6

var input_x := 0.0
var input_gas := false
var input_brake := false
var marker: Variant = null     # {p, foe, next, path}
var target: Actor = null
var waypoint: Variant = null
var near_car: Vehicle = null

var money := 500000
var progress := 0
var lanterns: Array = []
var endings: Array = []
var race_wins := 0
var voice := true
var assist := true
var quality := "mid"
var auto_quality := true

var ability_on := false
var ability := 1.0
var downed: Variant = null     # {kind, t, done}
var hurt_t := 9.0
var no_heat := false
var racing := false
var slow_t := 0.0
var air: Variant = null

var time_acc := 0.0
var tidy_t := 0.0
var fps_t := 0.0
var fps_n := 0
var beacons := {}
var pointer: MeshInstance3D

func _ready() -> void:
	Data.load_all()
	lanterns.resize(12)
	lanterns.fill(false)
	world = World.new()
	add_child(world)
	sound = Sound.new()
	add_child(sound)
	cam = Camera3D.new()
	cam.fov = 58.0
	cam.near = 0.3
	cam.far = 1400.0
	add_child(cam)
	combat = Combat.new(self)
	add_child(combat)
	security = Security.new(self)
	traffic = Traffic.new(self)
	crowd = Crowd.new(self)
	for key in SPOTS:
		var p: Vector2 = SPOTS[key][0]
		var a := Actor.make(self, key, p, SPOTS[key][1], "player" if key == "khai" else "ally", 100.0)
		a.invuln = key != "khai"
		chars[key] = a
	hero = chars.khai
	cinema = Cinema.new(self)
	add_child(cinema)
	story = Story.new(self)
	acts = Acts.new(self)
	add_child(acts)
	moves = Moves.new(self)
	hud = Hud.new()
	hud.g = self
	add_child(hud)
	cinema.build(hud)
	_init_markers()
	quality = "mid" if OS.has_feature("mobile") else "high"
	load_game()
	apply_quality(quality)
	_title_scene()

# ---------- lưu tiến trình ----------
func save_game() -> void:
	var people := {}
	for k in chars:
		var c: Actor = chars[k]
		people[k] = {"ammo": c.ammo, "weapon": c.weapon, "armor": roundi(c.armor)}
	var f := FileAccess.open(SAVE, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify({"v": 1, "money": money, "progress": progress, "lanterns": lanterns, "endings": endings, "race_wins": race_wins,
			"sound": sound.on, "voice": voice, "assist": assist, "quality": "" if auto_quality else quality, "chars": people}))

func load_game() -> void:
	if not FileAccess.file_exists(SAVE):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	if not (d is Dictionary) or int(d.get("v", 0)) != 1:
		return
	money = int(d.get("money", 500000))
	progress = clampi(int(d.get("progress", 0)), 0, Missions.LIST.size())
	var l: Array = d.get("lanterns", [])
	for i in mini(12, l.size()):
		lanterns[i] = bool(l[i])
	endings = d.get("endings", []).map(func(i): return int(i))
	race_wins = int(d.get("race_wins", 0))
	sound.on = d.get("sound", true)
	voice = d.get("voice", true)
	assist = d.get("assist", true)
	var q: String = d.get("quality", "")
	if QUALITY.has(q):
		quality = q
		auto_quality = false
	for k in chars:
		var s: Dictionary = d.get("chars", {}).get(k, {})
		if s.is_empty():
			continue
		var c: Actor = chars[k]
		c.ammo = {}
		for w in s.get("ammo", {}):
			c.ammo[w] = int(s.ammo[w])
		c.armor = float(s.get("armor", 0))
		var w: String = s.get("weapon", "fists")
		c.set_weapon(w if c.ammo.get(w, 0) > 0 else "fists")

# ---------- tiện ích chung ----------
func player_pos() -> Vector2:
	if state == "title":
		return Vector2(0, -80)
	return hero.vehicle.pos() if hero.vehicle != null else hero.p

func spray_at() -> Vector2:
	return SPRAY

func shake_cam(a: float) -> void:
	shake = maxf(shake, a)

func snap_camera() -> void:
	cam_snap = true

func add_money(n: int) -> void:
	money = maxi(0, money + n)
	save_game()

func next_mission() -> Dictionary:
	return Missions.LIST[progress] if progress < Missions.LIST.size() else {}

func goal() -> Variant:
	if marker != null:
		return marker
	if story.running():
		return null
	var m := next_mission()
	return {"p": m.at} if not m.is_empty() else null

func on_gunshot(at: Vector2) -> void:
	for a in actors:
		if a.ai != null and not a.dead and a.ai.sight > 0.0 and a.p.distance_to(at) < 42.0:
			a.ai.alert = true
	if not story.running():
		security.crime(3)

func on_actor_dead(a: Actor, src: Dictionary) -> void:
	if a == hero:
		player_down("dead")
		return
	var mine: bool = src.get("by_player", false)
	if a.team == "foe" or a.team == "sec":
		var r := randf()
		if r < 0.35:
			combat.pickup("money", a.p, randi_range(1, 6) * 50000)
		elif r < 0.55:
			combat.pickup("health", a.p, 35)
		elif r < 0.78 and a.weapon != "fists":
			combat.pickup("ammo", a.p, 24)
		ability = minf(1.0, ability + 0.15)
		if a.team == "sec" and mine:
			security.crime(45)
	elif a.team == "civ":
		if mine:
			security.crime(30)
		if randf() < 0.4:
			combat.pickup("money", a.p, randi_range(1, 4) * 20000)
	crowd.panic(a.p, 25.0)

func on_vehicle_dead(v: Vehicle) -> void:
	if v.driver == "player":
		hud.toast("Xe sắp nổ! Xuống xe ngay!", true)
		return
	if v.type == "sec" and v.by_player:
		security.crime(40)
	if v.driver == "npc" and (v.ai == "rail" or v.ai == "stun"):
		_eject(v, true)

# ---------- lên xuống xe ----------
func _eject(v: Vehicle, dying := false) -> void:
	var side := Vector2(cos(v.heading), -sin(v.heading))
	var a := spawn_driver(v, v.pos() + side * (v.spec.w / 2.0 + 0.9), dying)
	if a.team == "civ":
		a.knock(side, 4.0)

## Đưa người đang lái ra khỏi xe thành một người thật ở chỗ `at`.
func spawn_driver(v: Vehicle, at: Vector2, dying := false) -> Actor:
	var look: String = v.rider.kind if v.rider != null else ""
	v.drop_rider()
	var a: Actor
	if v.type == "sec":
		a = Security.spawn_foe(self, at, {"look": "sec", "weapon": "pistol", "alert": true, "sight": 60.0, "hp": 60.0, "dmg": 5.0})
		a.team = "sec"
		a.ai.officer = true
		security.units.append(a)
		if not dying:
			security.crime(45)
	else:
		a = Actor.make(self, look if look != "" else Crowd.civ_look(), at, 0.0, "civ", 30.0)
		a.flee_t = 999.0
		a.from = v.pos()
		a.walk = {"c": [at, at, at, at], "k": 0, "dir": 1, "sp": 1.0}
		crowd.list.append(a)
		if not dying and not story.running():
			security.crime(14)
	v.driver = ""
	v.ai = ""
	return a

func enter_vehicle(v: Vehicle, instant := false) -> void:
	var p := hero
	if v == null or p.vehicle == v:
		return
	if p.vehicle != null:
		exit_vehicle(true)
	if v.driver == "npc":
		_eject(v)
	v.driver = "player"
	v.ai = ""
	v.keep = true
	v.siren_on = false
	v.stand_down = false
	abandoned.erase(v)
	traffic.cars.erase(v)
	p.vehicle = v
	p.lift = 0.0
	air = null
	p.aim_t = 0.0
	p.punch_t = 0.0
	p.kick = Vector2.ZERO
	if v.is_bike():
		p.reparent(v.lean, false)
		p.position = Vector3(0, 0, -0.28)
		p.rotation = Vector3.ZERO
		p.visible = true
		p.animate(0.0, 0.0, true)
	else:
		p.visible = false
	p.p = v.pos()
	p.y = v.y
	p.heading = v.heading
	if not instant:
		sound.sfx("punch", 0.35)
	if sound.station == 0:
		sound.radio(1)
	look_t = 9.0

func exit_vehicle(silent := false) -> void:
	var p := hero
	var v := p.vehicle
	if v == null:
		return
	p.vehicle = null
	if p.get_parent() != self:
		p.reparent(self, false)
	p.visible = not p.hidden
	v.driver = ""
	v.ai = ""
	v.controls(0.0, 0.0, 0.0, true)
	var side := Vector2(cos(v.heading), -sin(v.heading))    # bên trái xe
	var off: float = v.spec.w / 2.0 + 0.75
	var at: Vector2 = v.pos() + side * off
	if world.push_out(at, 0.38, v.y + 0.5)[1] != Vector2.ZERO:
		at = v.pos() - side * off
	p.p = world.clamp_bounds(world.push_out(at, 0.38, v.y + 0.5)[0])
	p.y = world.ground_y(p.p.x, p.p.y)
	p.heading = v.heading
	p.speed = 0.0
	if not story.cars.has(v) and not abandoned.has(v):
		abandoned.append(v)
	p.sync(0.0)
	if not silent:
		sound.sfx("punch", 0.3)
		var sp := absf(v.speed)
		if sp > 14.0:
			p.knock(Vector2(sin(v.heading), cos(v.heading)), sp * 0.3)
			p.damage((sp - 14.0) * 1.1)

func _find_near() -> Vehicle:
	var p := hero
	if p.vehicle != null or p.dead:
		return null
	var best: Vehicle = null
	var bd := 1.9
	for v in vehicles:
		if v.dead or v.invuln or v.air > 0.0 or absf(v.y - p.y) > 2.0:
			continue
		if story.running() and v.driver == "npc" and story.cars.has(v):
			continue
		var f := Vector2(sin(v.heading), cos(v.heading))
		var half: float = maxf(0.0, v.spec.l / 2.0 - v.spec.w / 2.0)
		var u := clampf((p.p - v.pos()).dot(f), -half, half)
		var d: float = p.p.distance_to(v.pos() + f * u) - v.spec.w / 2.0
		if d < bd:
			bd = d
			best = v
	return best

func use() -> void:
	var p := hero
	if downed != null or p.dead or switching != null or p.locked or moves.busy():
		return
	if racing:
		hud.toast("Đang đua, chưa xuống xe được")
		return
	var pr := acts.prompt()
	if not pr.is_empty() and (pr[1] as Callable).is_valid():
		pr[1].call()
	elif p.vehicle != null:
		moves.leave()
	else:
		moves.enter(_find_near())

# ---------- hành động ----------
func on_action(name: String) -> void:
	if name == "menu":
		hud.pause_menu()
		return
	if state != "play" or cinema.active or hud.blocking() or switching != null:
		return
	var p := hero
	match name:
		"map":
			hud.open_map()
		"cam":
			cam_mode = (cam_mode + 1) % 3
		"swap":
			switch_char()
		"use":
			use()
		"jump":
			if p.vehicle == null and not p.dead and not p.locked and p.down_t <= 0.0 and air == null and p.lift == 0.0:
				air = {"v": 5.6, "h": 0.0}
		"run":
			hud.run_on = not hud.run_on
		"weapon":
			next_weapon()
		"ability":
			if ability_on:
				ability_on = false
			elif ability > 0.15:
				ability_on = true
				sound.sfx("whoosh")
			else:
				hud.toast("Kỹ năng đang hồi")
		"horn":
			if p.vehicle != null:
				sound.horn()
				crowd.panic(p.vehicle.pos(), 7.0)
		"radio":
			hud.toast("Radio: " + sound.radio(sound.station + 1))

func next_weapon() -> void:
	var p := hero
	var own := Combat.ORDER.filter(func(w): return w == "fists" or p.ammo.get(w, 0) > 0)
	if own.size() == 1:
		hud.toast("Chưa có súng. Ghé tiệm Đồ Nghề Ông Bảy (S trên bản đồ)")
		return
	p.set_weapon(own[(own.find(p.weapon) + 1) % own.size()])
	sound.sfx("click")

# ---------- hai nhân vật ----------
func set_char(key: String) -> void:
	if key == cur:
		return
	moves.cancel()
	if hero.vehicle != null:
		exit_vehicle(true)
	var old := hero
	old.team = "ally"
	old.invuln = true
	old.aim_t = 0.0
	old.speed = 0.0
	old.lift = 0.0
	cur = key
	hero = chars[key]
	hero.team = "player"
	hero.invuln = false
	hero.hidden = false
	hero.dead = false
	hero.down_t = 0.0
	hero.dead_t = 0.0
	hero.visible = true
	air = null
	target = null

func send_home(key: String) -> void:
	if key == cur:
		return
	var a: Actor = chars[key]
	var h: Array = SPOTS[key]
	story.place(a, h[0].x, h[0].y, h[1])
	a.punch_t = 0.0
	a.hp = a.max_hp

func switch_char() -> void:
	if switching != null or cinema.active or downed != null:
		return
	if story.running():
		hud.toast("Đang làm nhiệm vụ, chưa đổi vai được")
		return
	if security.level > 0:
		hud.toast("Cắt đuôi an ninh rồi mới đổi vai")
		return
	if hero.vehicle != null:
		if absf(hero.vehicle.speed) > 6.0:
			hud.toast("Dừng xe rồi mới đổi vai")
			return
		exit_vehicle(true)
	moves.cancel()
	acts.cancel()
	ability_on = false
	switching = {"t": 0.0, "next": "linh" if cur == "khai" else "khai", "done": false, "from": cam.position, "a": hero.p}
	sound.sfx("whoosh")

# ---------- gục ngã, bị bắt, hồi sinh ----------
func player_down(kind: String) -> void:
	if downed != null or state == "title":
		return
	downed = {"kind": kind, "t": 0.0, "done": false}
	moves.cancel()
	ability_on = false
	slow_t = 0.0
	air = null
	if hero.vehicle != null:
		exit_vehicle(true)
	sound.sfx("fail")
	sound.siren(0.0)

func revive() -> void:
	hero.dead = false
	hero.dead_t = 0.0
	hero.down_t = 0.0
	hero.kick = Vector2.ZERO
	hero.hp = hero.max_hp
	hero.lift = 0.0
	hero.locked = false
	air = null
	downed = null

func place_hero(at: Vector2, h: float) -> void:
	hero.heading = h
	hero.lift = 0.0
	hero.p = world.push_out(at, 0.4, 0.6)[0]
	hero.y = world.ground_y(hero.p.x, hero.p.y)
	hero.sync(0.0)
	yaw = h
	pitch = 0.24
	cam_snap = true

func respawn(arrest: bool) -> void:
	moves.cancel()
	revive()
	security.reset()
	exit_vehicle(true)
	var s: Array = STATION if arrest else HOSPITAL
	place_hero(s[0], s[1])
	traffic.fill()
	crowd.fill()

# ---------- nhiệm vụ ----------
func start_mission(def: Dictionary, retry := false) -> void:
	moves.cancel()
	if cinema.active:
		cinema.end()
	hud.close_all()
	revive()
	ability_on = false
	switching = null
	state = "play"
	story.start(def, retry)

func quit_mission() -> void:
	if not story.running():
		return
	moves.cancel()
	if cinema.active:
		cinema.end()
	story.abort()
	security.reset()
	revive()
	if hero.y > 20.0:
		place_hero(Vector2(0, -96), 0.0)
	hud.toast("Đã bỏ nhiệm vụ")

func on_mission_complete(def: Dictionary, ending: int) -> void:
	money += def.reward
	if def.chapter > 0:
		progress = maxi(progress, def.chapter)
	else:
		race_wins += 1
	sound.sfx("win")
	var head_text := "HOÀN THÀNH"
	var sub := "%s%s\n+%s" % ["Chương %d: " % def.chapter if def.chapter > 0 else "", def.title, U.money(def.reward)]
	var actions := []
	var next := next_mission()
	if def.id == "m7" and ending >= 0:
		if not endings.has(ending):
			endings.append(ending)
		head_text = Missions.ENDINGS[ending].to_upper()
		sub = "Kết thúc đã mở: %d/3 · +%s\nThành phố giờ là của bạn. Chơi lại chương 7 để xem kết thúc khác." % [endings.size(), U.money(def.reward)]
	elif def.chapter > 0 and not next.is_empty():
		sub += "\nTiếp theo: %s" % next.title
		actions.append(["Chơi chương tiếp ▶", func(): start_mission(next)])
	actions.append(["Dạo phố", func(): pass])
	save_game()
	hud.banner(head_text, sub, actions)

func on_mission_fail(def: Dictionary, reason: String) -> void:
	var arrest: bool = downed != null and downed.kind == "arrest"
	sound.sfx("fail")
	hud.banner("THẤT BẠI", reason, [
		["Chơi lại", func(): start_mission(def, true)],
		["Dạo phố", func():
			if downed != null:
				respawn(arrest)
			elif hero.y > 20.0:
				place_hero(Vector2(0, -96), 0.0)],
	], true)

# ---------- màn hình chính ----------
func _title_scene() -> void:
	state = "title"
	world.set_rain(false)
	world.set_time(18.25)
	traffic.fill()
	crowd.fill()
	sound.drive(null)
	sound.siren(0.0)
	hud.show_title()

func to_title() -> void:
	moves.cancel()
	if cinema.active:
		cinema.end()
	story.abort()
	acts.cancel()
	security.reset()
	revive()
	ability_on = false
	switching = null
	slow_t = 0.0
	exit_vehicle(true)
	if hero.y > 20.0:
		place_hero(Vector2(0, -96), 0.0)
	save_game()
	hud.close_all()
	hud.clear_toasts()
	hud.progress("", 0.0)
	_title_scene()

func _enter_play() -> void:
	moves.cancel()
	hud.title.hide()
	hud.close_all()
	revive()
	exit_vehicle(true)
	state = "play"
	cam_snap = true
	world.set_time(18.1)

func _refill() -> void:
	traffic.clear()
	crowd.clear()
	traffic.fill()
	crowd.fill()
	acts.park()

func free_roam(near: bool) -> void:
	_enter_play()
	var m := next_mission() if near else {}
	if not m.is_empty():
		var spot: Vector2 = m.at
		for o in [Vector2(8, 0), Vector2(-8, 0), Vector2(0, 7), Vector2(0, -7)]:
			if world.push_out(m.at + o, 0.6, 0.6)[1] == Vector2.ZERO:
				spot = m.at + o
				break
		place_hero(spot, atan2(m.at.x - spot.x, m.at.y - spot.y))
	else:
		place_hero(SPOTS[cur][0], SPOTS[cur][1])
	_refill()
	var next := next_mission()
	hud.toast("Đến cột sáng vàng để chơi Chương %d: %s" % [next.chapter, next.title] if not next.is_empty() else "Thành phố là của bạn. Vui đi!")

func new_game() -> void:
	money = 500000
	progress = 0
	lanterns.fill(false)
	endings = []
	race_wins = 0
	waypoint = null
	_enter_play()
	for k in chars:
		chars[k].ammo = {}
		chars[k].armor = 0.0
		chars[k].set_weapon("fists")
	save_game()
	_refill()
	start_mission(Missions.LIST[0])

# ---------- máy quay ----------
func _follow_pose() -> Array:
	var v := hero.vehicle
	var f := Vector2(sin(yaw), cos(yaw))
	var tilt := pitch
	var dist: float
	var side := 0.0
	var t: Vector3
	if v != null:
		dist = [7.4, 10.8, 17.0][cam_mode] + absf(v.speed) * 0.045 + (3.0 if v.type == "truck" else (-1.4 if v.is_bike() else 0.0))
		t = Vector3(v.x, v.y + (2.9 if v.type == "truck" else 1.5), v.z)
		if cam_mode == 2:
			tilt = maxf(tilt, 0.75)
	else:
		dist = [4.6, 7.2, 14.0][cam_mode]
		t = Vector3(hero.p.x, hero.y + 1.64, hero.p.y)
		if cam_mode == 0:
			side = 0.8 if hero.weapon != "fists" else 0.35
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
	var v := hero.vehicle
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
	var fov := 58.0 + (minf(12.0, absf(v.speed) * 0.24) if v != null else 0.0) - (6.0 if ability_on else 0.0)
	cam.fov = lerpf(cam.fov, fov, 1.0 - exp(-7.0 * dt))

# đổi vai: máy quay bay vút lên rồi đáp xuống người kia
func _switch_camera(dt: float) -> void:
	var s: Dictionary = switching
	s.t += dt
	var b: Actor = chars[s.next]
	var hi_a := Vector3(s.a.x, 140, s.a.y + 45)
	var hi_b := Vector3(b.p.x, 140, b.p.y + 45)
	if s.t < 0.55:
		cam.look_at_from_position(s.from.lerp(hi_a, smoothstep(0, 1, s.t / 0.55)), Vector3(s.a.x, 0, s.a.y), Vector3.UP)
		return
	if s.t < 1.45:
		var k := smoothstep(0.0, 1.0, (s.t - 0.55) / 0.9)
		var q: Vector2 = s.a.lerp(b.p, k)
		cam.look_at_from_position(hi_a.lerp(hi_b, k), Vector3(q.x, 0, q.y), Vector3.UP)
		return
	if not s.done:
		s.done = true
		set_char(s.next)
		yaw = hero.heading
		pitch = 0.24
		traffic.fill()
		crowd.fill()
		hud.toast("KHẢI · \"Cáo\"" if cur == "khai" else "LINH · \"Én\"", true)
	var k2 := smoothstep(0.0, 1.0, (s.t - 1.45) / 0.65)
	var pose := _follow_pose()
	cam.look_at_from_position(hi_b.lerp(pose[0], k2), Vector3(hero.p.x, 0, hero.p.y).lerp(pose[1], k2), Vector3.UP)
	if s.t >= 2.1:
		switching = null
		cam_snap = true

func on_cinema_end() -> void:
	cam.fov = 58.0
	cam_snap = true
	hud.release_all()

# ---------- cột sáng đánh dấu ----------
func _beacon(color: Color, r: float, h: float, alpha: float) -> Node3D:
	var n := Node3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = r
	cyl.bottom_radius = r
	cyl.height = h
	cyl.radial_segments = 20
	cyl.cap_top = false
	cyl.cap_bottom = false
	n.add_child(U.part(cyl, U.glow_mat(color, true, alpha, true), Vector3(0, h / 2.0, 0)))
	var ring := TorusMesh.new()
	ring.inner_radius = r * 1.05
	ring.outer_radius = r * 1.4
	ring.rings = 28
	ring.ring_segments = 4
	var rm := U.part(ring, U.glow_mat(color, false, 0.85), Vector3(0, 0.06, 0))
	rm.scale.y = 0.08
	n.add_child(rm)
	n.visible = false
	add_child(n)
	return n

func _init_markers() -> void:
	beacons = {
		"main": _beacon(Color("#ffc145"), 1.4, 22, 0.3), "next": _beacon(Color("#ffc145"), 0.8, 10, 0.16), "side": _beacon(Color("#ff7ad9"), 1.1, 14, 0.3),
		"way": _beacon(Color("#2ee6c5"), 1.0, 16, 0.26), "race": _beacon(Color("#ff7ad9"), 2.2, 7, 0.16),
	}
	var cone := CylinderMesh.new()
	cone.top_radius = 0.42
	cone.bottom_radius = 0.0
	cone.height = 0.85
	cone.radial_segments = 6
	pointer = U.part(cone, U.glow_mat(Color("#ff3b4e")))
	pointer.visible = false
	add_child(pointer)

func _put(key: String, at: Variant) -> void:
	var b: Node3D = beacons[key]
	b.visible = at != null
	if at == null:
		return
	b.position = Vector3(at.x, world.ground_y(at.x, at.y), at.y)
	var k := 1.0 + sin(Time.get_ticks_msec() * 0.004) * 0.08
	b.get_child(1).scale = Vector3(k, 0.08, k)

func _update_markers() -> void:
	var show := state != "title" and not cinema.active
	var aim: Variant = goal() if show else null
	var foe: bool = aim != null and aim.get("foe", false)
	_put("main", aim.p if aim != null and not foe else null)
	_put("next", aim.get("next") if aim != null else null)
	_put("side", acts.mark() if show else null)
	_put("way", waypoint if show else null)
	_put("race", Acts.RACE if show and not story.running() else null)
	pointer.visible = foe
	if foe:
		var tall := vehicles.any(func(v): return v.type == "truck" and v.pos().distance_to(aim.p) < 1.0)
		pointer.position = Vector3(aim.p.x, (4.8 if tall else 3.2) + sin(Time.get_ticks_msec() * 0.006) * 0.15, aim.p.y)
		pointer.rotation.y = Time.get_ticks_msec() * 0.003

# ---------- điều khiển ----------
func _read_input() -> Vector2:
	var ix := clampf(hud.stick.x + float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)), -1.0, 1.0)
	var iy := clampf(hud.stick.y + float(Input.is_physical_key_pressed(KEY_W)) - float(Input.is_physical_key_pressed(KEY_S)), -1.0, 1.0)
	input_x = ix
	input_gas = hud.held.has("gas") or Input.is_physical_key_pressed(KEY_UP) or Input.is_physical_key_pressed(KEY_W)
	input_brake = hud.held.has("brake") or Input.is_physical_key_pressed(KEY_DOWN) or Input.is_physical_key_pressed(KEY_S)
	return Vector2(ix, iy)

func _control(dt: float, rdt: float) -> void:
	var p := hero
	var move := _read_input()
	var look := hud.look
	hud.look = Vector2.ZERO
	if look != Vector2.ZERO:
		yaw -= look.x * 0.0045
		pitch = clampf(pitch + look.y * 0.0035, -0.22, 1.25)
		look_t = 0.0
	else:
		look_t += rdt
	# đang diễn lên/xuống xe, ngồi ăn thì nhân vật tự làm
	if moves.busy():
		target = null
		moves.tick(dt, move)
		return
	var blocked := p.dead or hud.blocking() or switching != null
	var fire := hud.held.has("fire") or Input.is_physical_key_pressed(KEY_J)
	var v := p.vehicle
	if v != null:
		if blocked or p.locked or v.dead:
			v.controls(0.0, 0.0, 0.0, true)
		else:
			v.throttle = 1.0 if input_gas else 0.0
			v.brake = 1.0 if input_brake else 0.0
			v.hand = hud.held.has("hand") or Input.is_physical_key_pressed(KEY_SPACE)
			v.steer = move_toward(v.steer, move.x, (5.0 if absf(move.x) > absf(v.steer) else 9.0) * rdt)
			if fire:
				combat.player_attack()
	else:
		var mag := 0.0 if blocked or p.locked or p.down_t > 0.0 else minf(1.0, move.length())
		if mag > 0.08:
			var fwd := Vector2(sin(yaw), cos(yaw))
			var dir := Vector2(fwd.x * move.y - fwd.y * move.x, fwd.y * move.y + fwd.x * move.x).normalized()
			var running := hud.run_on or Input.is_physical_key_pressed(KEY_SHIFT) or hud.stick.length() > 0.97
			var sp := 7.2 if running else 4.6 * maxf(0.45, mag)
			p.move(dir * sp, dt)
			if p.aim_t <= 0.0 and p.punch_t <= 0.0:
				p.face(atan2(dir.x, dir.y), dt, 14.0)
		else:
			p.speed = 0.0
		if fire and not blocked and not p.locked:
			combat.player_attack()
		if air != null:
			air.v -= 16.0 * dt
			air.h += air.v * dt
			if air.h <= 0.0:
				air = null
				p.lift = 0.0
				p.p = world.push_out(p.p, 0.38, p.y + 0.5)[0]
			else:
				p.lift = air.h
	var armed: bool = p.weapon != "fists" if p.vehicle == null else (p.ammo.get("smg", 0) > 0 or p.ammo.get("pistol", 0) > 0)
	target = null
	if armed and not blocked and not p.locked:
		target = combat.aim_target(42.0 if p.vehicle != null else Combat.WEAPONS[p.weapon].range, 0.62)

# ---------- chất lượng ----------
func apply_quality(q: String) -> void:
	quality = q if QUALITY.has(q) else "mid"
	var Q: Dictionary = QUALITY[quality]
	var vp := get_viewport()
	vp.scaling_3d_scale = Q.scale
	vp.msaa_3d = Viewport.MSAA_2X if Q.msaa else Viewport.MSAA_DISABLED
	world.set_shadows(Q.shadow)
	traffic.count = Q.cars
	crowd.count = Q.peds

func _auto_quality(dt: float) -> void:
	if not auto_quality or quality == "low" or cinema.active or not OS.has_feature("mobile"):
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

# ---------- hệ thống ----------
func _notification(what: int) -> void:
	if hud == null:
		return
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if hud.map_screen.visible:
			hud.close_map()
		elif hud.overlay.visible:
			if not hud.choice_cb.is_valid():
				hud.close()
				if state == "pause":
					state = "play"
		elif state == "play":
			if hud.banner_box.visible:
				return
			hud.pause_menu()
		else:
			get_tree().quit()
	elif what == NOTIFICATION_APPLICATION_PAUSED:
		save_game()
		if state == "play":
			hud.pause_menu()

# dọn xe bỏ lại cho nhẹ máy
func _tidy() -> void:
	var p := player_pos()
	for i in range(abandoned.size() - 1, -1, -1):
		var v = abandoned[i]
		if not is_instance_valid(v) or v.removed or v == hero.vehicle:
			abandoned.remove_at(i)
			continue
		var d: float = v.pos().distance_to(p)
		if d > 180.0 or (d > 60.0 and v.dead and v.boom_t <= 0.0 and v.burn_t <= 0.0):
			v.remove()
	while abandoned.size() > 8:
		abandoned[0].remove()

func _vehicles(dt: float) -> void:
	for v: Vehicle in vehicles.duplicate():
		if v.removed:
			continue
		# xe đậu yên thì khỏi tính
		if v.driver != "" or v.dead or v.air > 0.0 or absf(v.vx) + absf(v.vz) > 0.05:
			v.update(dt)

func _actors(dt: float) -> void:
	for a: Actor in actors.duplicate():
		if not a.removed:
			a.tick(dt)

func _process(delta: float) -> void:
	var rdt := minf(delta, 0.05)
	if state == "pause" or state == "map":
		hud.tick(rdt)
		sound.drive(null)
		return
	if state == "title":
		title_a += rdt * 0.055
		cam.look_at_from_position(Vector3(sin(title_a) * 150, 84, -124 + cos(title_a) * 150), Vector3(0, 46, -124), Vector3.UP)
		traffic.update(rdt)
		crowd.update(rdt)
		_vehicles(rdt)
		for v in vehicles:
			v.sync(rdt)
		_actors(rdt)
		combat.tick(rdt, rdt)
		_update_markers()
		hud.tick(rdt)
		return
	if slow_t > 0.0:
		slow_t -= rdt
	var dt := rdt * (0.35 if ability_on or slow_t > 0.0 else 1.0)
	if ability_on:
		ability -= rdt / 6.0
		if ability <= 0.0:
			ability = 0.0
			ability_on = false
	else:
		ability = minf(1.0, ability + rdt / 28.0)
	hurt_t += rdt
	if hurt_t > 6.0 and not hero.dead and hero.hp < hero.max_hp * 0.5:
		hero.hp = minf(hero.max_hp * 0.5, hero.hp + rdt * 5.0)

	if cinema.active:
		air = null
		if hero.vehicle != null:
			hero.vehicle.controls(0.0, 0.0, 0.0, true)
	elif downed == null:
		_control(dt, rdt)

	if downed != null:
		downed.t += rdt
		if not downed.done and downed.t > 1.8:
			downed.done = true
			var arrest: bool = downed.kind == "arrest"
			if story.running():
				story.fail("Bạn bị An ninh Hắc Long tóm." if arrest else "Bạn đã gục ngã.")
			else:
				var fee := mini(money, 500000 if arrest else 300000)
				hud.banner("BỊ TÓM" if arrest else "GỤC NGÃ", "Đóng phạt %s để được thả." % U.money(fee) if arrest else "Viện phí %s." % U.money(fee),
					[["Đứng dậy", func():
						add_money(-fee)
						respawn(arrest)]], true)
	else:
		story.tick(dt)

	cinema.tick(rdt)
	var cine := cinema.active
	traffic.update(dt)
	crowd.update(dt)
	if cine:
		sound.siren(0.0)
	else:
		security.tick(dt)
		for a: Actor in actors.duplicate():
			if a.ai != null and not a.removed:
				Security.fighter(self, a, dt)
	_vehicles(dt)
	if not cine:
		Vehicle.collide(self)
	for v in vehicles:
		v.sync(dt)
	_actors(dt)
	var car := hero.vehicle
	if car != null:
		hero.p = car.pos()
		hero.y = car.y
		hero.heading = car.heading
	combat.tick(dt, rdt)
	acts.tick(dt, rdt)
	if not cinema.active:
		_camera(rdt)
	near_car = null if moves.busy() else _find_near()

	if not story.running() and not cine:
		time_acc += rdt
		if time_acc > 0.4:
			world.set_time(world.time + time_acc * 24.0 / 720.0)
			time_acc = 0.0
	if world.raining:
		world.rain.position = cam.position
	_update_markers()
	if waypoint != null and waypoint.distance_to(hero.p) < 9.0:
		waypoint = null
		hud.toast("Đã đến điểm đánh dấu")
	sound.drive(car if not cine else null)
	sound.music(car != null, cine)
	sound.rain(world.raining)
	hud.tick(rdt)
	tidy_t -= rdt
	if tidy_t <= 0.0:
		tidy_t = 1.0
		_tidy()
	_auto_quality(delta)
