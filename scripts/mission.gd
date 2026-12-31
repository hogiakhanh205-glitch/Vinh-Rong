class_name Mission
extends Node
## Các bước dựng sẵn cho nhiệm vụ. Mỗi nhiệm vụ là một hàm chạy dần theo từng khung hình;
## bỏ nhiệm vụ chỉ cần giải phóng node này.

signal step_tick(dt: float)
signal never
signal chosen(index: int)

var g: Game
var s: Story
var finished := false

func cine(shots: Array) -> void:
	g.cinema.play(shots)
	while g.cinema.active:
		await step_tick
	g.snap_camera()

func wait(secs: float) -> void:
	var t := 0.0
	while t < secs:
		t += await step_tick

func title(n: int, name: String) -> void:
	g.cinema.title_card("CHƯƠNG %d" % n, name)

func obj(text: String) -> void:
	g.hud.objective(text)

## Thua: báo lên bộ điều phối rồi đứng yên mãi (node sẽ bị giải phóng).
func lose(reason: String) -> void:
	s.fail_reason = reason
	await never

func until(cond: Callable, text: String, at: Vehicle = null) -> void:
	obj(text)
	while not cond.call():
		g.marker = {"p": at.pos()} if at != null else null
		await step_tick
	g.marker = null
	obj("")

func reach(x: float, z: float, r: float, text: String) -> void:
	obj(text)
	while true:
		g.marker = {"p": Vector2(x, z)}
		if g.player_pos().distance_to(Vector2(x, z)) < r:
			break
		await step_tick
	g.marker = null
	obj("")

func kill(list: Array, text: String) -> void:
	while true:
		var alive := list.filter(func(a): return is_instance_valid(a) and not a.removed and not a.dead)
		if alive.is_empty():
			break
		obj("%s · còn %d" % [text, alive.size()])
		var p := g.player_pos()
		var best: Actor = alive[0]
		for a in alive:
			if a.p.distance_to(p) < best.p.distance_to(p):
				best = a
		g.marker = {"p": best.p, "foe": true}
		await step_tick
	g.marker = null
	obj("")
	await wait(0.9)

func interact(x: float, z: float, text: String, secs: float, label: String) -> void:
	var prog := 0.0
	obj(text)
	while prog < 1.0:
		g.marker = {"p": Vector2(x, z)}
		var dt: float = await step_tick
		var p := g.hero
		var near := p.vehicle == null and not p.dead and p.p.distance_to(Vector2(x, z)) < 3.2
		prog = clampf(prog + (dt / secs if near else -dt / (secs * 4.0)), 0.0, 1.0)
		g.hud.progress(label if near or prog > 0.0 else "", prog)
	g.hud.progress("", 0.0)
	g.marker = null
	obj("")
	g.sound.sfx("pickup")

func lose_heat() -> void:
	obj("Cắt đuôi an ninh: chạy khỏi tầm nhìn, hoặc lái xe vào tiệm Sơn Xe Chú Tư")
	while g.security.level > 0:
		g.marker = {"p": g.spray_at()}
		await step_tick
	g.marker = null
	obj("")

func choice(head_text: String, desc: String, options: Array) -> int:
	g.hud.choice(head_text, desc, options, func(i: int): chosen.emit(i))
	return await chosen

func race(route: Array, rival: Vehicle, pace := 27.0) -> bool:
	var p := g.hero
	var car := p.vehicle
	var points: Array = [(car.pos() + rival.pos()) / 2.0]
	points.append_array(route)
	var track := Track.new(points)
	# trong lúc đua: đường vắng, xe không hỏng, không bị truy nã, đối thủ không húc
	g.racing = true
	g.no_heat = true
	g.traffic.clear()
	for v: Vehicle in g.abandoned.duplicate():
		if v != car:
			v.remove()
	g.abandoned.clear()
	car.no_damage = true
	car.boost = 0.76
	car.hp = car.spec.hp
	rival.driver = "npc"
	rival.invuln = true
	rival.ghost = true
	var idx := 0
	var stuck := 0.0
	var lost := 0.0
	var rs := {"s": 0.0}
	var st := {"raw": 0.0}
	p.locked = true
	obj("Đạp GA và về đích đầu tiên. Xe tự hãm trước khúc cua")
	g.marker = {"p": route[0], "next": route[1], "path": route}
	for n in ["3", "2", "1"]:
		g.hud.clear_toasts()
		g.hud.toast(n, true)
		g.sound.sfx("count")
		await wait(0.9)
	g.hud.clear_toasts()
	g.hud.toast("CHẠY!", true)
	g.sound.sfx("go")
	p.locked = false
	var t := 0.0
	while true:
		var next: Variant = route[idx + 1] if idx + 1 < route.size() else null
		g.marker = {"p": route[idx], "next": next, "path": route.slice(idx)}
		var dt: float = await step_tick
		t += dt
		if t > 6.0:
			obj("")
		var at := track.project(idx, car.pos())
		if car.pos().distance_to(route[idx]) < 17.0 or (at.u > at.len - 3.0 and at.off < 18.0):
			idx += 1
			g.sound.sfx("pickup")
			if idx >= route.size():
				break
		var me := track.project(idx, car.pos())
		if g.assist:
			Track.assist(car, track, idx, me.s, g.input_x, st, dt)
		# kẹt hoặc lạc khỏi đường đua thì tự đưa xe về
		stuck = stuck + dt if absf(car.speed) < 2.5 and (g.input_gas or g.input_brake) else 0.0
		lost = lost + dt if me.off > 24.0 else 0.0
		if stuck > 1.3 or lost > 2.5:
			var q := track.point(maxf(track.at[idx] + 2.0, minf(me.s, track.at[idx + 1] - 24.0)))
			car.place(q.p.x, q.p.y, q.h)
			car.vx = sin(q.h) * 8.0
			car.vz = cos(q.h) * 8.0
			g.yaw = q.h
			g.snap_camera()
			g.hud.toast("Đưa xe về đường đua")
			stuck = 0.0
			lost = 0.0
			st.raw = 0.0
		var lead: float = rs.s - me.s
		var k := 0.74 if lead > 25.0 else (0.86 if lead > 5.0 else (1.1 if lead < -60.0 else 1.0))
		Track.rival_drive(rival, track, rs, pace * k)
		if rs.s >= track.length - 6.0:
			_race_end(car, rival)
			return false
		var turn := track.corner(idx, me.s)
		g.hud.timer("CHẶNG %d/%d · HẠNG %d/2" % [idx + 1, route.size(), 2 if lead > 0.0 else 1])
		if turn.dist < 90.0 and turn.turn != 0.0:
			g.hud.turn_hint("%s · %dm" % ["◀ Rẽ trái" if turn.turn > 0.0 else "Rẽ phải ▶", maxi(0, roundi(turn.dist / 5.0) * 5)])
		else:
			g.hud.turn_hint("▲ Chạy thẳng")
	_race_end(car, rival)
	return true

func _race_end(car: Vehicle, rival: Vehicle) -> void:
	g.hud.timer("")
	g.hud.turn_hint("")
	g.marker = null
	obj("")
	g.racing = false
	car.boost = 1.0
	car.no_damage = false
	rival.controls(0.0, 1.0, 0.0)
	if g.hero.vehicle == car:
		car.throttle = 0.0
		car.brake = 1.0

## Đuổi và đập hỏng một chiếc xe. o: stop_at, speed, text, bar, lose, fail_dead, tick
func chase(target: Vehicle, route: Array, o: Dictionary) -> void:
	var k := 0
	var lost := 0.0
	var full: float = target.spec.hp
	var stop: float = full * o.stop_at
	target.driver = "npc"
	obj(o.text)
	while target.hp > stop:
		var dt: float = await step_tick
		if target.dead:
			break
		var t: Vector2 = route[k % route.size()]
		var d := target.pos().distance_to(t)
		if d < 11.0:
			k += 1
		target.drive_to(t.x, t.y, minf(o.speed, 13.0) if d < 26.0 else float(o.speed), dt)
		g.marker = {"p": target.pos(), "foe": true}
		g.hud.progress(o.bar, clampf((target.hp - stop) / (full - stop), 0.0, 1.0))
		var gap := g.player_pos().distance_to(target.pos())
		if o.has("lose"):
			lost = lost + dt if gap > o.lose else 0.0
			g.hud.timer("MẤT DẤU %d" % ceili(8.0 - lost) if lost > 0.0 else "")
			if lost > 8.0:
				await lose("Mục tiêu đã chạy thoát")
		if o.has("tick"):
			o.tick.call(dt, gap)
	if target.dead and o.has("fail_dead"):
		await lose(o.fail_dead)
	target.controls(0.0, 1.0, 0.0)
	target.driver = ""
	g.hud.progress("", 0.0)
	g.hud.timer("")
	g.marker = null
	obj("")
