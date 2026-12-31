class_name World
extends Node3D
## Thành phố, va chạm, trời, nước, ngày đêm.

var colliders: Array = []
var grid := {}
var ramps: Array
var pier_x: float
var map_r: float
var keys: Array
var time := 17.5
var night := 0.3
var half: float
var block: float
var road_w: float
var n_blocks: int

var sun: DirectionalLight3D
var env: Environment
var sky_mat: ShaderMaterial
var water_mat: ShaderMaterial
var lamp_mat: ShaderMaterial
var lamps: MultiMeshInstance3D
var rain: MultiMeshInstance3D
var raining := false

func _ready() -> void:
	var w: Dictionary = Data.info.world
	ramps = w.ramps
	pier_x = w.pier_x
	map_r = w.map_r
	keys = w.keys
	n_blocks = int(w.C.N)
	block = w.C.B
	road_w = w.C.R
	half = w.C.HALF
	for c in w.colliders:
		var box := PackedFloat32Array([c[0], c[1], c[2], c[3], c[4]])
		colliders.append(box)
		for i in range(floori(box[0] / 16.0), floori(box[2] / 16.0) + 1):
			for j in range(floori(box[1] / 16.0), floori(box[3] / 16.0) + 1):
				var k := Vector2i(i, j)
				if not grid.has(k):
					grid[k] = []
				grid[k].append(box)
	_build_city()
	_build_lamps(w.lamps)
	_build_sky()
	_build_rain()
	set_time(time)

func _build_city() -> void:
	var mats := {
		"solid": Data.shared("solid", "lit"),
		"leaf": Data.shared("leaf", "lit2"),
		"road": Data.shared("road", "lit", {"tex": Data.tex("road")}),
		"cross": Data.shared("cross", "lit", {"tex": Data.tex("cross")}),
		"walk": Data.shared("walk", "lit", {"tex": Data.tex("walk")}),
		"glow": Data.shared("glow", "glow"),
		"sign": Data.shared("sign", "sign", {"tex": Data.tex("sign")}),
	}
	for k in ["glass", "office", "apart", "house", "ware"]:
		mats[k] = Data.shared(k, "lit", {"tex": Data.tex(k), "glow_tex": Data.tex(k + "_e"), "use_windows": 1.0})
	for part in Data.info.city:
		var mi := MeshInstance3D.new()
		mi.mesh = Data.mesh(part.geo)
		mi.material_override = mats[part.name]
		if part.name in ["road", "cross", "walk", "glow", "sign"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

func _build_lamps(pts: Array) -> void:
	lamp_mat = Data.shader_mat("lamp", {"tex": Data.tex("lamp")})
	var quad := QuadMesh.new()
	quad.size = Vector2(3.4, 3.4)
	quad.material = lamp_mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = pts.size() / 3
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(pts[i * 3], pts[i * 3 + 1], pts[i * 3 + 2])))
	lamps = MultiMeshInstance3D.new()
	lamps.multimesh = mm
	lamps.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lamps)

func _build_sky() -> void:
	sky_mat = Data.shader_mat("sky")
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_REALTIME
	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_DISABLED
	env.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	sun.directional_shadow_max_distance = 55.0
	sun.shadow_normal_bias = 1.4
	add_child(sun)

	water_mat = Data.shader_mat("water")
	var plane := PlaneMesh.new()
	plane.size = Vector2(2600, 2600)
	plane.material = water_mat
	var water := MeshInstance3D.new()
	water.mesh = plane
	water.position.y = -0.75
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(water)

func _build_rain() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(0.018, 0.85)
	quad.material = Data.shader_mat("rain")
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = 900
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in mm.instance_count:
		mm.set_instance_transform(i, Transform3D())
		mm.set_instance_custom_data(i, Color(rng.randf_range(-22, 22), rng.randf_range(0, 26), rng.randf_range(-22, 22)))
	rain = MultiMeshInstance3D.new()
	rain.multimesh = mm
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.custom_aabb = AABB(Vector3(-30, -10, -30), Vector3(60, 50, 60))
	rain.visible = false
	add_child(rain)

func set_rain(on: bool) -> void:
	raining = on
	rain.visible = on
	set_time(time)

func set_time(t: float) -> void:
	time = fposmod(t, 24.0)
	var a: Dictionary = keys[0]
	var b: Dictionary = keys[1]
	for i in keys.size() - 1:
		if time >= keys[i].t and time <= keys[i + 1].t:
			a = keys[i]
			b = keys[i + 1]
			break
	var f: float = (time - a.t) / maxf(0.001, b.t - a.t)
	var col := func(k: String) -> Color: return Color(a[k]).lerp(Color(b[k]), f)
	var num := func(k: String) -> float: return lerpf(a[k], b[k], f)
	night = num.call("night")
	var day := time > 5.6 and time < 19.3
	var ang := clampf((time - 5.6) / 13.7, 0.0, 1.0) * PI
	var dir := Vector3(cos(ang) * 0.85, sin(ang) * 0.85 + 0.12, 0.42).normalized() if day else Vector3(0.35, 0.72, -0.45).normalized()
	var top: Color = col.call("top")
	var hor: Color = col.call("hor")
	var sc: Color = col.call("sun")
	var fog: Color = col.call("fog")
	var sun_i: float = num.call("sunI")
	if raining:
		fog = fog.lerp(Color("#1a2036"), 0.55)
		top = top.lerp(Color("#1a2036"), 0.6)
		hor = hor.lerp(Color("#39415e"), 0.6)
		sun_i *= 0.55
	RenderingServer.global_shader_parameter_set("fog_near", 40.0 if raining else 110.0)
	RenderingServer.global_shader_parameter_set("fog_far", 300.0 if raining else 560.0)
	sky_mat.set_shader_parameter("top", Data.v3(top))
	sky_mat.set_shader_parameter("hor", Data.v3(hor))
	sky_mat.set_shader_parameter("sun_col", Data.v3(sc))
	sky_mat.set_shader_parameter("sun_dir", dir)
	sky_mat.set_shader_parameter("night", night)
	RenderingServer.global_shader_parameter_set("sun_color", Data.v3(sc) * sun_i)
	sun.look_at_from_position(dir * 50.0, Vector3.ZERO, Vector3.UP)
	var hemi: float = num.call("hemiI")
	RenderingServer.global_shader_parameter_set("hemi_sky", Data.v3(col.call("hs")) * hemi)
	RenderingServer.global_shader_parameter_set("hemi_ground", Data.v3(col.call("hg")) * hemi)
	RenderingServer.global_shader_parameter_set("window_glow", (0.04 + night * 0.95) * 0.6)
	RenderingServer.global_shader_parameter_set("sign_glow", 0.62 + night * 0.38)
	RenderingServer.global_shader_parameter_set("fog_color", Data.v3(fog))
	var strength := clampf((night - 0.15) * 1.3, 0.0, 1.0)
	lamps.visible = strength > 0.02
	lamp_mat.set_shader_parameter("strength", strength)
	water_mat.set_shader_parameter("sky_col", Data.v3(hor.lerp(top, 0.35)))
	water_mat.set_shader_parameter("deep", Data.v3(Color("#0d4a66").lerp(Color("#060d22"), night)))
	water_mat.set_shader_parameter("sun_dir", dir)
	water_mat.set_shader_parameter("sun_col", Data.v3(sc) * (1.0 if day else 0.4))

func ground_y(x: float, z: float) -> float:
	if z > 223.0 and absf(x - pier_x) < 3.4:
		return 0.32
	if absf(x) < half and absf(z) < half:
		var s := block + road_w
		if fposmod(x + half, s) > road_w and fposmod(z + half, s) > road_w:
			return 0.17
	return 0.0

## Đẩy một hình tròn ra khỏi công trình. Trả về [vị trí mới, pháp tuyến (hoặc ZERO)].
func push_out(p: Vector2, rad: float, y := 0.0) -> Array:
	var hit := Vector2.ZERO
	var r := rad + 0.5
	for i in range(floori((p.x - r) / 16.0), floori((p.x + r) / 16.0) + 1):
		for j in range(floori((p.y - r) / 16.0), floori((p.y + r) / 16.0) + 1):
			var list = grid.get(Vector2i(i, j))
			if list == null:
				continue
			for c: PackedFloat32Array in list:
				if y > c[4]:
					continue
				var q := Vector2(clampf(p.x, c[0], c[2]), clampf(p.y, c[1], c[3]))
				var d := p - q
				var d2 := d.length_squared()
				if d2 >= rad * rad:
					continue
				if d2 > 1e-8:
					var dist := sqrt(d2)
					d /= dist
					p += d * (rad - dist)
				else:
					var l := p.x - c[0]
					var rr: float = c[2] - p.x
					var t := p.y - c[1]
					var b: float = c[3] - p.y
					var m := minf(minf(l, rr), minf(t, b))
					if m == l:
						d = Vector2(-1, 0)
						p.x = c[0] - rad
					elif m == rr:
						d = Vector2(1, 0)
						p.x = c[2] + rad
					elif m == t:
						d = Vector2(0, -1)
						p.y = c[1] - rad
					else:
						d = Vector2(0, 1)
						p.y = c[3] + rad
				hit = d
	return [p, hit]

func clamp_bounds(p: Vector2) -> Vector2:
	var q := Vector2(clampf(p.x, -250.0, 246.0), clampf(p.y, -270.0, 254.0))
	if p.y > 254.0 and absf(p.x - pier_x) < 4.0:
		q = Vector2(clampf(p.x, pier_x - 2.6, pier_x + 2.6), minf(p.y, 298.0))
	return q

## Tỉ lệ (0..1) đầu tiên mà đoạn thẳng đụng công trình.
func ray(a: Vector3, b: Vector3, pad := 0.0) -> float:
	var best := 1.0
	var d := b - a
	var lo := Vector2(minf(a.x, b.x) - pad, minf(a.z, b.z) - pad)
	var hi := Vector2(maxf(a.x, b.x) + pad, maxf(a.z, b.z) + pad)
	for c: PackedFloat32Array in colliders:
		if c[2] < lo.x or c[0] > hi.x or c[3] < lo.y or c[1] > hi.y:
			continue
		var t0 := 0.0
		var t1 := 1.0
		if absf(d.x) < 1e-6:
			if a.x < c[0] - pad or a.x > c[2] + pad:
				continue
		else:
			var u := (c[0] - pad - a.x) / d.x
			var v := (c[2] + pad - a.x) / d.x
			t0 = maxf(t0, minf(u, v))
			t1 = minf(t1, maxf(u, v))
		if absf(d.z) < 1e-6:
			if a.z < c[1] - pad or a.z > c[3] + pad:
				continue
		else:
			var u := (c[1] - pad - a.z) / d.z
			var v := (c[3] + pad - a.z) / d.z
			t0 = maxf(t0, minf(u, v))
			t1 = minf(t1, maxf(u, v))
		if t0 > t1 or t0 >= best or a.y + d.y * t0 > c[4]:
			continue
		best = t0
	return best

func road(k: int) -> float:
	return -half + road_w / 2.0 + k * (block + road_w)

func set_shadows(on: bool) -> void:
	sun.shadow_enabled = on
	RenderingServer.global_shader_parameter_set("shadow_pass", on)
