class_name Gesture
extends RefCounted
## Thư viện cử chỉ. Toạ độ tính trong khung người (chưa nhân tỉ lệ): gốc ở chân,
## +Z là trước mặt, +X là bên TRÁI. "r"/"l" là chỗ đặt cổ tay, "rp"/"lp" là hướng khuỷu.
## Các kênh còn lại là góc xoay của xương; "y" là độ nâng hạ của hông.

const POLE_R := Vector3(-0.5, -0.5, -0.7)
const POLE_L := Vector3(0.5, -0.5, -0.7)

static func m(v: Vector3) -> Vector3:
	return Vector3(-v.x, v.y, v.z)

static func _local(h: Human, world: Vector3) -> Vector3:
	return h.skel.global_transform.affine_inverse() * world

## Điểm trên người bạn diễn (theo khung của họ) đổi sang khung của mình.
static func _on(h: Human, other: Human, at: Vector3) -> Vector3:
	return _local(h, other.skel.global_transform * at)

## Điểm giữa hai người để hai bàn tay gặp nhau.
static func _meet(h: Human, other: Human, height: float) -> Vector3:
	var mid := (h.global_position + other.global_position) * 0.5
	mid.y += height * (h.size + other.size) * 0.5
	var to := _local(h, mid)
	to.z -= 0.035
	return to

static func _partner(arg: Variant) -> Human:
	if typeof(arg) == TYPE_OBJECT and is_instance_valid(arg):
		return arg as Human
	return null

static func _sit_low(out: Dictionary) -> void:
	out.y = -0.47
	out.legL = Vector3(-1.75, 0, 0.14)
	out.legR = Vector3(-1.75, 0, -0.14)
	out.shinL = Vector3(1.95, 0, 0)
	out.shinR = Vector3(1.95, 0, 0)
	out.footL = Vector3(-0.2, 0, 0)
	out.footR = Vector3(-0.2, 0, 0)

static func _crouch(out: Dictionary) -> void:
	out.y = -0.4
	out.legL = Vector3(-1.45, 0, 0.1)
	out.shinL = Vector3(1.9, 0, 0)
	out.footL = Vector3(-0.45, 0, 0)
	out.legR = Vector3(-0.35, 0, -0.08)
	out.shinR = Vector3(1.95, 0, 0)
	out.footR = Vector3(0.45, 0, 0)
	out.spine = Vector3(0.2, 0, 0)

static func _kneel(out: Dictionary) -> void:
	out.y = -0.46
	out.legL = Vector3(0.05, 0, 0.08)
	out.shinL = Vector3(1.62, 0, 0)
	out.footL = Vector3(0.5, 0, 0)
	out.legR = Vector3(0.02, 0, -0.08)
	out.shinR = Vector3(1.65, 0, 0)
	out.footR = Vector3(0.5, 0, 0)

static func pose(h: Human, name: String, t: float, arg: Variant) -> Dictionary:
	var out := {}
	var o := _partner(arg)
	match name:
		# ---- tay khi nói ----
		"talk1":
			out.r = Vector3(-0.21 + sin(t * 3.1) * 0.05, 1.19 + sin(t * 6.3) * 0.05, 0.33 + sin(t * 3.1 + 1.0) * 0.045)
		"talk2":
			var k := sin(t * 2.8) * 0.5 + 0.5
			out.r = Vector3(-0.16 - 0.11 * k, 1.17 + sin(t * 6.0) * 0.035, 0.31)
			out.l = Vector3(0.16 + 0.11 * k, 1.17 + sin(t * 6.0 + 1.2) * 0.035, 0.31)
		"chop":
			out.r = Vector3(-0.19, 1.34 - maxf(0.0, sin(t * 5.6)) * 0.2, 0.37)
			out.spine = Vector3(0.07, 0, 0)
		"self":
			out.r = Vector3(-0.03, 1.33, 0.2 + sin(t * 4.0) * 0.02)
			out.rp = Vector3(-1.0, -0.5, 0.1)
		"open":
			out.r = Vector3(-0.44, 1.14 + sin(t * 3.6) * 0.03, 0.2)
			out.l = m(out.r)
			out.chest = Vector3(-0.05, 0, 0)
		"low":
			out.r = Vector3(-0.26 + cos(t * 4.0) * 0.05, 1.04 + sin(t * 4.0) * 0.045, 0.27)
		"wag":
			out.r = Vector3(-0.2 + sin(t * 9.0) * 0.05, 1.45, 0.33)
		"point":
			var sh := Vector3(-0.225, 1.45, 0.0)
			var to := Vector3(-0.1, 1.42, 1.0)
			if o != null:
				to = _on(h, o, Vector3(0, 1.3, 0))
			elif arg is Vector3:
				to = _local(h, arg)
			var u := (to - sh).normalized()
			u.z = maxf(u.z, -0.2)
			out.r = sh + u.normalized() * (0.53 + sin(t * 8.0) * 0.008)
		# ---- thế đứng ----
		"crossed":
			out.r = Vector3(0.12, 1.25, 0.18)
			out.rp = Vector3(-1.0, -0.75, 0.15)
			out.l = Vector3(-0.12, 1.2, 0.21)
			out.lp = Vector3(1.0, -0.75, 0.15)
		"hips":
			out.r = Vector3(-0.2, 1.04, 0.02)
			out.rp = Vector3(-1.0, 0.15, -0.2)
			out.l = m(out.r)
			out.lp = m(out.rp)
		"back":
			out.r = Vector3(-0.04, 1.0, -0.17)
			out.rp = Vector3(-1.0, 0.0, -0.3)
			out.l = Vector3(0.05, 1.03, -0.17)
			out.lp = Vector3(1.0, 0.0, -0.3)
			out.chest = Vector3(-0.05, 0, 0)
		"cuffed":
			out = pose(h, "back", t, null)
			out.head = Vector3(0.35, 0, 0)
		"think":
			out.r = Vector3(-0.02, 1.49, 0.2)
			out.rp = Vector3(-0.5, -1.0, 0.1)
			out.l = Vector3(0.1, 1.2, 0.18)
			out.lp = Vector3(1.0, -0.5, 0.0)
		# ---- đầu, mắt ----
		"look_up":
			out.neck = Vector3(-0.22, 0, 0)
			out.head = Vector3(-0.38, 0, 0)
		"look_around":
			out.head = Vector3(0, sin(t * 2.6) * 0.85, 0)
			out.chest = Vector3(0, sin(t * 2.6) * 0.18, 0)
		"sad":
			out.head = Vector3(0.38, 0, 0)
			out.neck = Vector3(0.12, 0, 0)
			out.spine = Vector3(0.07, 0, 0)
		"breathe":
			out.r = Vector3(-0.46, 1.06, 0.07)
			out.l = m(out.r)
			out.chest = Vector3(-0.14 - sin(t * 2.2) * 0.04, 0, 0)
			out.head = Vector3(-0.26, 0, 0)
		# ---- cảm xúc ----
		"surprise":
			out.r = Vector3(-0.33, 1.6 + sin(t * 11.0) * 0.035, 0.22)
			out.l = m(out.r)
			out.rp = Vector3(-1.0, -1.0, 0.0)
			out.lp = m(out.rp)
			out.spine = Vector3(-0.08, 0, 0)
		"gasp":
			out.r = Vector3(-0.02, 1.565, 0.2)
			out.rp = Vector3(-0.8, -1.0, 0.0)
			out.spine = Vector3(-0.06, 0, 0)
		"laugh":
			var shake := sin(t * 17.0)
			out.head = Vector3(-0.3 + shake * 0.06, 0, 0)
			out.chest = Vector3(-0.1 + shake * 0.035, 0, 0)
			out.r = Vector3(-0.12, 1.1 + shake * 0.012, 0.19)
			out.rp = Vector3(-1.0, -0.3, 0.0)
		"shrug":
			var up := sin(minf(t * 2.6, PI))
			out.r = Vector3(-0.42, 1.08 + up * 0.14, 0.18)
			out.l = m(out.r)
			out.head = Vector3(0, 0, up * 0.14)
		"recoil":
			out.r = Vector3(-0.3, 1.43, 0.27)
			out.l = m(out.r)
			out.spine = Vector3(-0.22, 0, 0)
			out.head = Vector3(-0.1, 0, 0)
		"hands_up":
			out.r = Vector3(-0.39, 1.75 + sin(t * 3.0) * 0.012, 0.08)
			out.rp = Vector3(-1.0, -1.0, 0.0)
			out.l = m(out.r)
			out.lp = m(out.rp)
		"cheer":
			out.r = Vector3(-0.3, 1.87 + sin(t * 9.0) * 0.07, 0.1)
			out.l = m(out.r)
		"clap":
			var k := absf(sin(t * 8.5))
			out.r = Vector3(-0.035 - 0.1 * k, 1.3, 0.31)
			out.l = m(out.r)
		"fist":
			out.r = Vector3(-0.13, 1.3 + sin(t * 7.0) * 0.02, 0.34)
			out.rp = Vector3(-1.0, -0.8, 0.0)
		"pump":
			out.r = Vector3(-0.26, 1.45 + sin(t * 11.0) * 0.1, 0.28)
		"palm":
			var k := maxf(0.0, sin(t * 6.0))
			out.l = Vector3(0.045, 1.23, 0.3)
			out.r = Vector3(-0.035 - 0.16 * (1.0 - k), 1.23, 0.3)
			out.rp = Vector3(-1.0, -0.5, -0.2)
			out.lp = Vector3(1.0, -0.5, -0.2)
		"chest_thump":
			out.r = Vector3(-0.01, 1.37, 0.18 + maxf(0.0, sin(t * 8.0)) * 0.08)
			out.rp = Vector3(-1.0, -0.3, 0.0)
		"cut_throat":
			var k := clampf((t - 0.3) / 0.45, 0.0, 1.0)
			out.r = Vector3(-0.16 + 0.27 * k, 1.54, 0.18)
			out.rp = Vector3(-1.0, -0.2, 0.0)
			out.head = Vector3(0, 0, -0.1 * k)
		# ---- đồ cầm tay ----
		"radio":
			out.r = Vector3(-0.15, 1.6, 0.11)
			out.rp = Vector3(-1.0, -0.7, 0.2)
			out.head = Vector3(0.08, 0, 0.1)
		"radio_talk":
			out.r = Vector3(-0.05, 1.58, 0.2)
			out.rp = Vector3(-1.0, -0.8, 0.1)
			out.l = Vector3(0.3, 1.08 + sin(t * 4.0) * 0.07, 0.24 + sin(t * 2.3) * 0.05)
		"look_phone":
			out.r = Vector3(-0.08, 1.3, 0.3)
			out.head = Vector3(0.32, 0, 0)
			out.neck = Vector3(0.14, 0, 0)
		"read":
			out.r = Vector3(-0.1, 1.27, 0.33)
			out.l = m(out.r)
			out.head = Vector3(0.3, 0, 0)
			out.neck = Vector3(0.12, 0, 0)
		"show":
			out.r = Vector3(-0.15, 1.43, 0.43 + sin(t * 2.0) * 0.015)
		"announce":
			out.r = Vector3(-0.25, 1.74 + sin(t * 6.0) * 0.045, 0.22)
			out.l = Vector3(0.34, 1.12 + sin(t * 4.0) * 0.05, 0.26)
		"give":
			out.r = Vector3(-0.09, 1.17, 0.5)
			out.spine = Vector3(0.09, 0, 0)
		"take":
			out.r = Vector3(-0.09, 1.14, 0.5)
			out.spine = Vector3(0.09, 0, 0)
		"give2":
			out.r = Vector3(-0.19, 1.15, 0.4)
			out.l = Vector3(0.17, 1.2, 0.43)
			out.spine = Vector3(0.09, 0, 0)
		"tremble":
			var n := sin(t * 41.0) * 0.012
			out.r = Vector3(-0.09 + n, 1.14 + sin(t * 57.0) * 0.012, 0.47)
			out.head = Vector3(0.3, 0, 0)
		"count":
			out.r = Vector3(-0.045 + sin(t * 13.0) * 0.03, 1.18, 0.29)
			out.l = Vector3(0.08, 1.15, 0.29)
			out.head = Vector3(0.3, 0, 0)
		"count_fingers":
			out.l = Vector3(0.05, 1.25, 0.31)
			out.r = Vector3(-0.05, 1.27 + absf(sin(t * 4.5)) * 0.06, 0.31)
		"check_gun":
			out.r = Vector3(-0.11, 1.26, 0.31)
			out.l = Vector3(0.0, 1.22 + sin(t * 8.0) * 0.012, 0.31)
			out.head = Vector3(0.3, 0, 0)
		"smoke":
			out.r = Vector3(-0.04, 1.62, 0.18) if fmod(t, 3.2) < 1.1 else Vector3(-0.28, 1.04, 0.13)
		"tinker":
			out.r = Vector3(-0.13 + sin(t * 7.0) * 0.045, 1.22 + sin(t * 11.0) * 0.035, 0.43)
			out.l = Vector3(0.14, 1.27 + sin(t * 9.0) * 0.035, 0.41)
			out.head = Vector3(0.12, 0, 0)
		"toss":
			out.r = Vector3(-0.3, 0.98, -0.15) if t < 0.32 else Vector3(-0.14, 1.36, 0.5)
		"catch":
			out.r = Vector3(-0.09, 1.22, 0.42)
			out.l = Vector3(0.08, 1.2, 0.42)
		"go":
			out.r = Vector3(-0.34, 1.44, 0.26 + sin(t * 8.0) * 0.14)
		"wave":
			out.r = Vector3(-0.42 + sin(t * 9.0) * 0.1, 1.77, 0.1)
			out.rp = Vector3(-1.0, -0.8, 0.0)
		# ---- tương tác hai người ----
		"reach":
			if o != null:
				out.r = _on(h, o, Vector3(0.18, 1.45, 0.04))
		"shush":
			if o != null:
				out.r = _on(h, o, Vector3(0.02, 1.62, 0.2))
		"shove":
			out.r = Vector3(-0.17, 1.3, 0.2) if t < 0.22 else Vector3(-0.15, 1.33, 0.56)
			out.l = m(out.r)
			out.spine = Vector3(0.12 if t > 0.22 else -0.05, 0, 0)
		"hug":
			if o != null:
				var pat := maxf(0.0, sin(t * 7.0)) * 0.05
				out.r = _on(h, o, Vector3(0.09, 1.34, -0.15 - pat))
				out.l = _on(h, o, Vector3(-0.09, 1.2, -0.15))
				out.rp = Vector3(-1.0, -0.2, 0.0)
				out.lp = Vector3(1.0, -0.2, 0.0)
				out.spine = Vector3(0.1, 0, 0)
				out.head = Vector3(0.06, -0.25, 0)
		"fistbump":
			if o != null:
				out.r = _meet(h, o, 1.24)
				if t < 0.35:
					out.r = Vector3(-0.22, 1.25, 0.18)
		"dap":
			if o != null:
				if t < 0.34:
					out.r = Vector3(-0.42, 1.57, 0.14)
					out.rp = Vector3(-1.0, -1.0, 0.0)
				elif t < 0.8:
					out.r = _meet(h, o, 1.24)
				elif t < 1.75:
					var pat := maxf(0.0, sin((t - 0.8) * 11.0)) * 0.06
					out.r = _meet(h, o, 1.22)
					out.l = _on(h, o, Vector3(-0.08, 1.34, -0.15 - pat))
					out.lp = Vector3(1.0, -0.2, 0.0)
					out.spine = Vector3(0.14, 0, 0)
				else:
					out.r = Vector3(-0.2, 1.14, 0.26)
		"shake":
			if o != null:
				out.r = _meet(h, o, 1.16)
				out.r.y += sin(t * 12.0) * 0.035 if t > 0.4 else 0.0
		# ---- cả người ----
		"crouch":
			_crouch(out)
		"crouch_radio":
			_crouch(out)
			out.r = Vector3(-0.13, 1.17, 0.24)
			out.rp = Vector3(-1.0, -0.7, 0.2)
		"kneel":
			_kneel(out)
			out.head = Vector3(0.3, 0, 0)
		"kneel_up":
			_kneel(out)
			out.r = Vector3(-0.39, 1.29, 0.08)
			out.rp = Vector3(-1.0, -1.0, 0.0)
			out.l = m(out.r)
			out.lp = m(out.rp)
		"sit_low":
			_sit_low(out)
		"eat":
			_sit_low(out)
			out.spine = Vector3(0.22, 0, 0)
			var k := smoothstep(-0.35, 0.55, sin(t * 3.4))
			out.r = Vector3(-0.07, 0.78, 0.33).lerp(Vector3(-0.03, 1.08, 0.3), k)
			out.rp = Vector3(-1.0, -0.8, 0.0)
			out.l = Vector3(0.09, 0.82, 0.31)
			out.head = Vector3(0.34 - 0.2 * k, 0, 0)
		"open_door":
			out.r = Vector3(-0.12, 1.02, 0.48)
			out.spine = Vector3(0.28, 0, 0)
			out.y = -0.06
		"yank":
			var pull := clampf((t - 0.3) / 0.25, 0.0, 1.0)
			out.r = Vector3(-0.13, 1.2, 0.5).lerp(Vector3(-0.34, 1.12, -0.05), pull)
			out.l = Vector3(0.12, 1.15, 0.48).lerp(Vector3(-0.12, 1.1, 0.12), pull)
			out.spine = Vector3(0.25 - 0.4 * pull, -0.5 * pull, 0)
		"duck":
			out.y = -0.3
			out.spine = Vector3(0.55, 0, 0)
			out.legL = Vector3(-1.1, 0, 0)
			out.shinL = Vector3(1.4, 0, 0)
			out.legR = Vector3(-0.4, 0, 0)
			out.shinR = Vector3(1.2, 0, 0)
			out.r = Vector3(-0.22, 1.05, 0.4)
		"mount":
			var k := sin(clampf(t / 0.45, 0.0, 1.0) * PI)
			out.legR = Vector3(-0.3 * k, 0, -1.25 * k)
			out.shinR = Vector3(1.3 * k, 0, 0)
			out.spine = Vector3(0.35 * k, 0, 0)
			out.r = Vector3(-0.2, 1.08, 0.4)
			out.l = Vector3(0.2, 1.08, 0.4)
		"pay":
			out.r = Vector3(-0.09, 1.17, 0.5)
	if out.has("r") and not out.has("rp"):
		out.rp = POLE_R
	if out.has("l") and not out.has("lp"):
		out.lp = POLE_L
	return out
