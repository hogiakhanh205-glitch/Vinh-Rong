class_name Track
extends RefCounted
## Đường đua qua các cột sáng, trợ lái người chơi và tay lái đối thủ.

var p: Array
var at: Array = [0.0]
var length := 0.0

func _init(points: Array) -> void:
	p = points
	for i in range(1, points.size()):
		at.append(at[i - 1] + points[i - 1].distance_to(points[i]))
	length = at[points.size() - 1]

func seg(s: float) -> int:
	var i := 0
	while i < p.size() - 2 and s >= at[i + 1]:
		i += 1
	return i

## Trả về {p, h} tại quãng đường s.
func point(s: float) -> Dictionary:
	s = clampf(s, 0.0, length)
	var i := seg(s)
	var a: Vector2 = p[i]
	var b: Vector2 = p[i + 1]
	var k: float = (s - at[i]) / maxf(at[i + 1] - at[i], 0.001)
	return {"p": a.lerp(b, k), "h": atan2(b.x - a.x, b.y - a.y)}

## Vị trí của q trên đoạn i: quãng đường s và độ lệch ngang.
func project(i: int, q: Vector2) -> Dictionary:
	var a: Vector2 = p[i]
	var d: Vector2 = p[i + 1] - a
	var l := maxf(d.length(), 0.001)
	var u := (q - a).dot(d) / l
	var k := clampf(u, 0.0, l)
	return {"u": u, "s": at[i] + k, "off": q.distance_to(a + d / l * k), "len": l}

## Góc ngoặt ở cuối đoạn i (dương là rẽ trái).
func turn(i: int) -> float:
	if i + 2 >= p.size():
		return 0.0
	var a: Vector2 = p[i + 1] - p[i]
	var b: Vector2 = p[i + 2] - p[i + 1]
	return U.diff(atan2(b.x, b.y), atan2(a.x, a.y))

func corner(i: int, s: float) -> Dictionary:
	for k in range(i, p.size() - 2):
		var t := turn(k)
		if absf(t) > 0.5:
			return {"dist": at[k + 1] - s, "turn": t}
	return {"dist": length - s, "turn": 0.0}

static func limit(dist: float, corner_speed: float, decel: float) -> float:
	return sqrt(corner_speed * corner_speed + 2.0 * decel * maxf(0.0, dist - 11.0))

static func rival_drive(car: Vehicle, track: Track, st: Dictionary, want: float) -> void:
	st.s = maxf(st.s, track.project(track.seg(st.s), car.pos()).s)
	var i := track.seg(st.s)
	var c := track.corner(i, st.s)
	var target := minf(want, limit(c.dist, 16.0, 18.0)) if c.turn != 0.0 else want
	var aim: Vector2 = track.point(st.s + 6.0 + absf(car.speed) * 0.3).p
	if track.project(i, car.pos()).off > 9.0:
		target = minf(target, 10.0)
	car.steer = clampf(-U.diff(atan2(aim.x - car.x, aim.y - car.z), car.heading) * 2.6, -1.0, 1.0)
	car.throttle = 1.0 if car.speed < target else 0.0
	car.brake = minf(1.0, (car.speed - target) / 8.0) if car.speed > target + 2.0 else 0.0
	car.hand = false

## Trợ lái: tự hãm trước cua và kéo nhẹ tay lái theo đường.
static func assist(car: Vehicle, track: Track, idx: int, s: float, raw: float, st: Dictionary, dt: float) -> void:
	st.raw = move_toward(st.raw, raw, (5.0 if absf(raw) > absf(st.raw) else 9.0) * dt)
	if car.speed < -0.5 or car.air > 0.0:
		return
	var aim: Vector2 = track.point(s + 7.0 + car.speed * 0.34).p
	var off := U.diff(atan2(aim.x - car.x, aim.y - car.z), car.heading)
	if absf(off) < 2.2:
		var want := clampf(-off * 2.6, -1.0, 1.0)
		var w: float = 0.85 if car.hand else 0.2 + 0.5 * minf(1.0, absf(st.raw))
		car.steer = lerpf(want, st.raw, w)
	var c := track.corner(idx, s)
	if c.turn != 0.0 and not car.hand:
		var top := limit(c.dist, 15.5, 17.0)
		if car.speed > top:
			car.throttle = 0.0
			car.brake = maxf(car.brake, minf(1.0, (car.speed - top) / 5.0))
