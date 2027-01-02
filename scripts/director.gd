class_name Director
extends RefCounted
## Đạo diễn cảnh cinema: ai nói, ai nghe, đi đâu, làm gì và máy quay đứng chỗ nào.
## Mỗi cảnh có thể kèm "do": [[giây, ai, việc, tham số...], ...].

# cử chỉ tay khi nói, theo tính cách từng người
const STYLE := {
	"KHẢI": ["talk1", "self", "chop", "low"],
	"LINH": ["talk1", "open", "talk2"],
	"CÔ SÁU": ["talk2", "wag", "open", "talk1"],
	"TÙNG BẠC": ["talk2", "open", "talk1", "self"],
	"LÃ QUYỀN": ["back", "wag", "open"],
	"ĐẠI ÚY VŨ": ["chop", "point", "wag", "talk1"],
	"HỔ MẬP": ["chop", "pump", "open", "point"],
	"CHÚ TƯ": ["talk2", "open", "talk1", "low"],
	"PHONG": ["talk1", "low", "talk2"],
}
# dáng đứng nghe (chỉ khi tay không)
const LISTEN := {"linh": "crossed", "tung": "hips", "quyen": "back", "vu": "back", "tu": "hips", "ho": "crossed", "sec": "back"}
# đang làm những việc này thì không tự quay người
const BUSY := ["tinker", "crouch", "crouch_radio", "sit_low", "eat", "kneel", "kneel_up", "look_up"]
# những dáng được giữ nguyên khi sang lượt người khác nói
const KEEP := ["tinker", "crouch", "crouch_radio", "sit_low", "eat", "kneel", "kneel_up", "look_up", "cuffed", "look_phone", "back", "crossed", "hips", "check_gun", "smoke", "read", "sad", "hands_up", "wave"]
const PAIR := {"dap": 2.3, "hug": 2.0, "fistbump": 1.5, "shake": 1.6}
const GUNS := ["pistol", "smg", "shotgun", "rifle"]
# cỡ máy: [xa lúc đầu, xa lúc cuối, cao máy so với đầu, điểm nhìn so với đầu, góc]
const CAMS := {
	"med": [2.9, 2.5, -0.02, -0.24, 40.0],
	"close": [1.85, 1.65, 0.07, -0.02, 34.0],
	"low": [2.6, 2.3, -0.9, -0.18, 46.0],
	"full": [4.8, 4.3, -0.25, -0.6, 42.0],
}

var g: Game
var cast: Array = []
var queue: Array = []         # [giây, ai, việc, tham số]
var walks := {}               # ai -> {to, speed, face, turn}
var turns := {}               # ai -> góc cần quay tới
var flying: Array = []        # đồ đang bay
var until := {}               # ai -> lúc cử chỉ được chỉ đạo kết thúc
var radios: Array = []
var weapons := {}             # ai -> súng cầm trước khi đạo diễn đổi
var speaker: Actor = null
var last_speaker: Actor = null
var partner: Actor = null
var style: Array = []
var style_i := 0
var gesture_at := 0.0
var talk_until := 0.0
var t := 0.0
var cam_fresh := true
var cam_dir := 0.0
var cam_near := 99.0
var focus := Vector3.ZERO

func _init(game: Game) -> void:
	g = game

func _actor(v: Variant) -> Actor:
	if typeof(v) != TYPE_OBJECT or not is_instance_valid(v) or not v is Actor:
		return null
	return null if v.removed else v

func _join(v: Variant) -> void:
	var a := _actor(v)
	if a == null or cast.has(a):
		return
	cast.append(a)
	a.speed = 0.0
	a.calm()

func start(shots: Array) -> void:
	_clear()
	for s: Dictionary in shots:
		for k in ["talk", "a", "b", "listen"]:
			_join(s.get(k))
		for c: Array in s.get("do", []):
			for v in c:
				_join(v)

func _push(at: float, who: Actor, verb: String, args: Array) -> void:
	var i := queue.size()
	while i > 0 and queue[i - 1][0] > at:
		i -= 1
	queue.insert(i, [at, who, verb, args])

## Vào cảnh mới: làm nốt cảnh cũ, chọn người nói, người nghe và xếp lịch diễn.
func cue(shot: Dictionary, dur := 4.0) -> void:
	flush()
	t = 0.0
	cam_fresh = true
	until.clear()
	for a in radios:
		if _actor(a) != null:
			a.hold("", "R")
			if a.gest in ["radio", "radio_talk", "crouch_radio"]:
				a.act("")
	radios.clear()
	speaker = _actor(shot.get("talk"))
	var hearer := _actor(shot.get("listen"))
	talk_until = minf(dur - 0.5, 0.6 + String(shot.get("text", "")).length() * 0.055)
	var busy := {}
	for c: Array in shot.get("do", []):
		var who := _actor(c[1])
		if who == null:
			continue
		_push(float(c[0]), who, c[2], c.slice(3))
		if c[2] in ["walk", "step", "face", "put"] or PAIR.has(c[2]):
			busy[who] = true
	for a in cast:
		if _actor(a) != null:
			a.talking = false
			if speaker == null and hearer == null:
				a.watch = null
	partner = _actor(shot.get("b"))
	var focus_on := speaker if speaker != null else hearer
	if focus_on != null:
		if partner == null:
			partner = _partner_of(focus_on)
		for a in cast:
			if _actor(a) == null or a == focus_on or not _near(a, focus_on, 14.0):
				continue
			a.watch = focus_on
			if not busy.has(a) and _free(a) and speaker != null and _near(a, focus_on, 8.0):
				if absf(U.diff(_angle(a, focus_on), a.heading)) > 0.6:
					turns[a] = _angle(a, focus_on)
			_stance(a)
	if speaker != null:
		if speaker.gest in KEEP and not speaker.gest in BUSY:
			speaker.act("")
		if partner != null:
			speaker.watch = partner
			if not busy.has(speaker) and _free(speaker):
				turns[speaker] = _angle(speaker, partner)
		else:
			speaker.watch = null
		style = STYLE.get(shot.get("who", ""), ["talk1", "talk2"])
		style_i = randi() % style.size()
		gesture_at = 0.2
		last_speaker = speaker
	tick(0.0)

func _near(a: Actor, b: Actor, r: float) -> bool:
	return absf(a.y - b.y) < 3.0 and a.p.distance_to(b.p) < r

func _partner_of(s: Actor) -> Actor:
	if last_speaker != null and _actor(last_speaker) != null and last_speaker != s and _near(s, last_speaker, 9.0):
		return last_speaker
	var best: Actor = null
	var d := 12.0
	for a in cast:
		if _actor(a) == null or a == s or not _near(a, s, d):
			continue
		d = a.p.distance_to(s.p)
		best = a
	return best

## Còn được tự do quay người (không đang ngắm bắn hay làm việc gì dở tay).
func _free(a: Actor) -> bool:
	return a.vehicle == null and not (a.aim_t > 0.0 and a.weapon != "fists") and not a.gest in BUSY

func _stance(a: Actor) -> void:
	if walks.has(a) or a.weapon != "fists" or a.holding("R") != "" or a.gest in KEEP or a.gest in PAIR:
		return
	var want: String = LISTEN.get(a.kind, "")
	if a.gest != want:
		a.act(want)

func _angle(a: Actor, target: Variant) -> float:
	var kind := typeof(target)
	if kind == TYPE_NIL or (kind == TYPE_OBJECT and not is_instance_valid(target)):
		return a.heading      # người hoặc điểm cần nhìn không còn nữa
	if kind == TYPE_FLOAT or kind == TYPE_INT:
		return float(target)
	var at: Vector2 = target if kind == TYPE_VECTOR2 else target.p
	return atan2(at.x - a.p.x, at.y - a.p.y)

func _holster(a: Actor) -> void:
	if not weapons.has(a):
		weapons[a] = a.weapon
	a.aim_t = 0.0
	a.set_weapon("fists")

## `ref` và các tham số có thể là nhân vật đã bị dọn khỏi cảnh (bỏ qua phim, đổi nhiệm vụ).
func _do(ref: Variant, verb: String, args: Array) -> void:
	var a := _actor(ref)
	if a == null:
		return
	var x := args.duplicate()
	for i in x.size():
		if typeof(x[i]) == TYPE_OBJECT and not is_instance_valid(x[i]):
			x[i] = null
	match verb:
		"act":        # tên, giây (0 = giữ), bạn diễn hoặc điểm nhìn
			var secs: float = x[1] if x.size() > 1 else 0.0
			# mấy dáng tay không thì cất súng trước, kẻo súng chọc ra sau lưng hay chỉ vào người
			if x[0] in ["back", "point", "shrug", "hips"] and a.weapon != "fists" and a.aim_t <= 0.0:
				_holster(a)
			a.act(x[0], secs, x[2] if x.size() > 2 else null)
			if x[0] == "":
				until.erase(a)
			else:
				until[a] = t + (secs if secs > 0.0 else 999.0)
		"walk", "step":   # đích, tốc độ, hướng mặt khi tới (step: đi mà không quay người)
			walks[a] = {"to": x[0], "speed": x[1] if x.size() > 1 else 1.3, "face": x[2] if x.size() > 2 else null, "turn": verb == "walk"}
			turns.erase(a)
		"put":        # đặt thẳng vào chỗ, hướng mặt
			walks.erase(a)
			turns.erase(a)
			a.p = x[0]
			if x.size() > 1:
				a.heading = _angle(a, x[1])
			a.speed = 0.0
			a.sync(0.0)
		"face":
			turns[a] = _angle(a, x[0])
		"nod":
			a.nod_head(x[0])
		"watch":
			a.watch = x[0]
		"prop":       # tay, món đồ ("" = cất)
			a.hold(x[1], x[0])
		"radio":
			_holster(a)
			a.hold("radio", "R")
			radios.append(a)
			a.act(x[0] if x.size() > 0 else "radio")
			until[a] = t + 999.0
		"hand":       # người nhận, món đồ
			var taker := _actor(x[0])
			if taker == null:
				return
			for who: Actor in [a, taker]:
				until[who] = t + 1.3
			a.act("give", 1.3)
			taker.act("take", 1.3)
			turns[a] = _angle(a, taker)
			turns[taker] = _angle(taker, a)
			_push(t + 0.55, a, "prop", ["R", ""])
			_push(t + 0.55, taker, "prop", ["R", x[1]])
		"throw":      # người bắt, món đồ
			var taker := _actor(x[0])
			if taker == null:
				return
			a.hold(x[1], "R")
			a.act("toss", 0.9)
			taker.act("catch", 1.4)
			until[a] = t + 0.9
			until[taker] = t + 1.4
			turns[a] = _angle(a, taker)
			_push(t + 0.32, a, "release", [taker, x[1]])
		"release":
			_release(a, _actor(x[0]), x[1])
		"dap", "hug", "fistbump", "shake":
			var other := _actor(x[0])
			if other == null:
				return
			var secs: float = x[1] if x.size() > 1 else PAIR[verb]
			turns[a] = _angle(a, other)
			turns[other] = _angle(other, a)
			for pair: Array in [[a, other], [other, a]]:
				pair[0].act(verb, secs, pair[1])
				pair[0].watch = pair[1]
				until[pair[0]] = t + secs
		"aim":
			a.aim_t = 90.0 if x[0] else 0.0
		"draw":
			if not weapons.has(a):
				weapons[a] = a.weapon
			a.set_weapon(x[0])
		"holster":
			_holster(a)

func _release(a: Actor, taker: Actor, id: String) -> void:
	var from: Vector3 = a.skel.global_transform * a.skel.get_bone_global_pose(a.bones.handR).origin
	a.hold("", "R")
	if taker == null:
		return
	var node := Node3D.new()
	var mi := Human.prop_node(id)
	mi.position = Vector3(0, 0.67, 0) if id in GUNS else Vector3.ZERO
	node.add_child(mi)
	g.add_child(node)
	node.position = from
	flying.append({"node": node, "from": from, "taker": taker, "id": id, "k": 0.0})
	g.sound.sfx("whoosh", 0.4)

func _land(f: Dictionary) -> void:
	if is_instance_valid(f.node):
		f.node.queue_free()
	if _actor(f.taker) != null:
		f.taker.hold(f.id, "R")

func tick(dt: float) -> void:
	t += dt
	while not queue.is_empty() and queue[0][0] <= t:
		var c: Array = queue.pop_front()
		_do(c[1], c[2], c[3])
	_walk(dt)
	_turn(dt)
	for i in range(flying.size() - 1, -1, -1):
		var f: Dictionary = flying[i]
		f.k = minf(1.0, f.k + dt / 0.45)
		if _actor(f.taker) != null:
			var to: Vector3 = f.taker.global_transform * Vector3(-0.09, 1.22, 0.4)
			f.node.position = f.from.lerp(to, f.k) + Vector3(0, sin(f.k * PI) * 0.35, 0)
			f.node.rotation.x = f.k * TAU
		if f.k >= 1.0:
			_land(f)
			flying.remove_at(i)
	# đang ngắm bắn thì tay phải theo dáng ngắm
	for a in cast:
		if _actor(a) != null and a.gest != "" and a.aim_t > 0.0 and a.weapon != "fists":
			a.act("")
	if _actor(speaker) == null:
		return
	speaker.talking = t < talk_until
	if t >= gesture_at and dt > 0.0:
		gesture_at = t + randf_range(1.6, 2.3)
		if t < talk_until - 0.3 and until.get(speaker, 0.0) <= t and not speaker.gest in BUSY \
				and speaker.weapon == "fists" and speaker.holding("R") == "" and speaker.vehicle == null:
			style_i += 1
			var name: String = style[style_i % style.size()]
			if name == "point" and partner == null:
				name = "chop"
			speaker.act(name, randf_range(1.2, 1.7), partner if name == "point" else null)

func _walk(dt: float) -> void:
	for a in walks.keys():
		if _actor(a) == null:
			walks.erase(a)
			continue
		var w: Dictionary = walks[a]
		var d: Vector2 = w.to - a.p
		var left := d.length()
		var step: float = w.speed * dt
		if left <= step + 0.02:
			_arrive(a, w)
			walks.erase(a)
			continue
		a.p += d / left * step
		a.speed = w.speed if w.turn else minf(w.speed, 0.9)
		if w.turn:
			a.heading += U.diff(atan2(d.x, d.y), a.heading) * minf(1.0, 9.0 * dt)

func _arrive(a: Actor, w: Dictionary) -> void:
	a.p = w.to
	a.speed = 0.0
	if w.face != null:
		turns[a] = _angle(a, w.face)

func _turn(dt: float) -> void:
	for a in turns.keys():
		if _actor(a) == null:
			turns.erase(a)
			continue
		var d := U.diff(turns[a], a.heading)
		if absf(d) < 0.02:
			a.heading = turns[a]
			turns.erase(a)
			if not walks.has(a):
				a.speed = 0.0
			continue
		a.heading += d * minf(1.0, 7.0 * dt)
		if not walks.has(a):
			a.speed = 0.4 if absf(d) > 0.6 else 0.0     # nhích chân khi xoay người

## Làm xong ngay mọi việc còn dang dở (đổi cảnh hoặc bấm bỏ qua).
func flush() -> void:
	var n := 0
	while not queue.is_empty() and n < 200:
		var c: Array = queue.pop_front()
		_do(c[1], c[2], c[3])
		n += 1
	queue.clear()
	for a in walks.keys():
		if _actor(a) != null:
			_arrive(a, walks[a])
	walks.clear()
	for a in turns.keys():
		if _actor(a) != null:
			a.heading = turns[a]
			a.speed = 0.0
	turns.clear()
	for f in flying:
		_land(f)
	flying.clear()

func finish() -> void:
	flush()
	for a in cast:
		if _actor(a) == null:
			continue
		a.calm()
		a.speed = 0.0
		a.hold("", "R")
		a.hold("", "L")
		if weapons.has(a):
			a.set_weapon(weapons[a])
		a.sync(0.0)
	_clear()

func _clear() -> void:
	for f in flying:
		if is_instance_valid(f.node):
			f.node.queue_free()
	cast.clear()
	queue.clear()
	walks.clear()
	turns.clear()
	flying.clear()
	until.clear()
	radios.clear()
	weapons.clear()
	speaker = null
	last_speaker = null
	partner = null

# ---------- máy quay tự dàn ----------
func _head_at(a: Actor) -> Vector3:
	return a.skel.global_transform * a.skel.get_bone_global_pose(a.bones.head).origin

## Trả về [chỗ đặt máy, điểm nhìn, góc]; rỗng nếu cảnh dùng đường máy viết sẵn.
func frame(shot: Dictionary, k: float, dt: float) -> Array:
	var a := _actor(shot.get("a"))
	if a == null or not shot.has("cam"):
		return []
	var other: Actor = _actor(partner)
	if other == a:
		other = _actor(speaker)
	if other == a:
		other = null
	var head := _head_at(a)
	var side: float = shot.get("side", 0.45)
	if cam_fresh:
		focus = head
		cam_dir = turns.get(a, a.heading)
		cam_near = 99.0
		if other != null and _near(a, other, 14.0):
			var from: Vector2 = walks[a].to if walks.has(a) else a.p
			var to: Vector2 = walks[other].to if walks.has(other) else other.p
			if from.distance_to(to) > 0.2:
				cam_dir = atan2(to.x - from.x, to.y - from.y)
				cam_near = from.distance_to(to)
		cam_fresh = false
	else:
		focus = focus.lerp(head, 1.0 - exp(-5.0 * dt))
	var pos: Vector3
	var look: Vector3
	var fov := 40.0
	if shot.cam == "two" and other != null:
		var mid := (a.p + other.p) * 0.5
		var line := atan2(other.p.x - a.p.x, other.p.y - a.p.y)
		var ang := line + (PI / 2.0 if side >= 0.0 else -PI / 2.0) + side * 0.35 * (1.0 - k)
		var d := maxf(3.0, a.p.distance_to(other.p) * 1.4 + 2.0) - 0.3 * k
		pos = Vector3(mid.x + sin(ang) * d, focus.y - 0.1, mid.y + cos(ang) * d)
		look = Vector3(mid.x, focus.y - 0.4, mid.y)
	else:
		var spec: Array = CAMS.get(shot.cam, CAMS.med)
		var d: float = lerpf(spec[0], spec[1], k)
		# người đối diện đứng gần thì né máy sang bên để khỏi bị che
		if cam_near < d + 0.6:
			side = signf(side if side != 0.0 else 1.0) * maxf(absf(side), 0.72)
		var ang := cam_dir + side * lerpf(1.0, 0.75, k)
		pos = Vector3(focus.x + sin(ang) * d, focus.y + spec[2], focus.z + cos(ang) * d)
		look = focus + Vector3(0, spec[3], 0)
		fov = spec[4]
	var hit: float = g.world.ray(look, pos, 0.2)
	if hit < 1.0:
		pos = look.lerp(pos, maxf(0.4, hit - 0.08))
	for v: Vehicle in g.vehicles:
		var top: float = v.y + float(v.spec.h) + 0.3
		if pos.y < top and v.pos().distance_to(Vector2(pos.x, pos.z)) < float(v.spec.w) * 0.5 + 0.4:
			pos.y = top
	return [pos, look, fov]
