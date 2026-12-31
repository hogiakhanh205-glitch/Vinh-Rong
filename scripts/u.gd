class_name U
extends RefCounted
## Tiện ích chung.

static func money(n: float) -> String:
	var s := str(int(round(absf(n))))
	var out := ""
	while s.length() > 3:
		out = "." + s.substr(s.length() - 3) + out
		s = s.substr(0, s.length() - 3)
	return ("-" if n < 0 else "") + s + out + "₫"

## a - b, gói trong [-PI, PI]
static func diff(a: float, b: float) -> float:
	return angle_difference(b, a)

static func damp(a: float, b: float, k: float, dt: float) -> float:
	return lerpf(a, b, 1.0 - exp(-k * dt))

static func pick(a: Array) -> Variant:
	return a[randi() % a.size()]

static func flat(x: float, z: float) -> Vector2:
	return Vector2(x, z)

static func glow_mat(color: Color, add := false, alpha := 1.0, two_sided := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(color, alpha)
	if alpha < 1.0 or add:
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	if add:
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	if two_sided:
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

static func part(mesh: Mesh, mat: Material, pos := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

static func box(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b
