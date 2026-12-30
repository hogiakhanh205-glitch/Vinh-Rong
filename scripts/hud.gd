class_name Hud
extends CanvasLayer
## Nút cảm ứng, bản đồ nhỏ, màn hình mở đầu và menu tạm dừng.

signal start_pressed
signal action(name: String)
signal menu_choice(name: String)

var stick := Vector2.ZERO
var look := Vector2.ZERO
var held := {}                 # tên nút -> đang giữ
var driving := false
var near_car := false
var speed_kmh := 0
var who := "KHẢI"
var map_pos := Vector2.ZERO
var map_heading := 0.0
var cars_on_map: Array = []

var pad: Control
var title: Control
var menu: Control
var menu_box: VBoxContainer
var font: Font
var font_text: Font

var _stick_id := -1
var _stick_from := Vector2.ZERO
var _look_id := -1
var _ids := {}                 # ngón tay -> nút
var _map_tex: Texture2D

func _ready() -> void:
	font = _font("bungee-%s-400-normal", ["latin", "latin-ext", "vietnamese"])
	font_text = _font("be-vietnam-pro-%s-600-normal", ["latin", "latin-ext", "vietnamese"])
	_map_tex = Data.tex("map")
	pad = Control.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.draw.connect(_draw_pad)
	add_child(pad)
	_build_title()
	_build_menu()

func _font(pattern: String, sets: Array) -> Font:
	var main: FontFile = load("res://fonts/%s.woff2" % (pattern % sets[0]))
	var more: Array[Font] = []
	for s in sets.slice(1):
		more.append(load("res://fonts/%s.woff2" % (pattern % s)))
	main.fallbacks = more
	return main

func _panel(color: Color) -> Control:
	var c := ColorRect.new()
	c.color = color
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	return c

func _column(parent: Control) -> VBoxContainer:
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(centre)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.custom_minimum_size = Vector2(520, 0)
	centre.add_child(box)
	return box

func _label(box: VBoxContainer, text: String, f: Font, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.12, 0.9))
	l.add_theme_constant_override("outline_size", 10)
	box.add_child(l)
	return l

func _button(box: VBoxContainer, text: String, f: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(0, 72)
	b.add_theme_font_override("font", font_text)
	b.add_theme_font_size_override("font_size", 28)
	for state in ["normal", "hover", "pressed"]:
		var s := StyleBoxFlat.new()
		s.bg_color = Color("#ffc145") if state == "pressed" else Color(0.08, 0.1, 0.22, 0.92)
		s.set_corner_radius_all(16)
		s.set_border_width_all(3)
		s.border_color = Color("#ffc145")
		b.add_theme_stylebox_override(state, s)
	b.add_theme_color_override("font_pressed_color", Color("#0a0d1f"))
	b.pressed.connect(f)
	box.add_child(b)
	return b

func _build_title() -> void:
	title = _panel(Color(0.04, 0.05, 0.12, 0.35))
	var box := _column(title)
	_label(box, "VỊNH RỒNG", font, 92, Color("#ffc145"))
	_label(box, "Bản Godot · đợt 1: dạo phố và lái xe", font_text, 28, Color("#f5efe2"))
	_button(box, "VÀO PHỐ", func(): start_pressed.emit())

func _build_menu() -> void:
	menu = _panel(Color(0.04, 0.05, 0.12, 0.72))
	menu_box = _column(menu)
	menu.hide()

func open_menu(items: Array) -> void:
	for c in menu_box.get_children():
		c.queue_free()
	_label(menu_box, "TẠM DỪNG", font, 44, Color("#ffc145"))
	for it in items:
		var key: String = it[0]
		_button(menu_box, it[1], func(): menu_choice.emit(key))
	release_all()
	menu.show()

func release_all() -> void:
	stick = Vector2.ZERO
	look = Vector2.ZERO
	held.clear()
	_ids.clear()
	_stick_id = -1
	_look_id = -1

func playing() -> bool:
	return not title.visible and not menu.visible

## Lề an toàn (tai thỏ, góc bo) quy về toạ độ giao diện.
func _insets() -> Vector2:
	var win := Vector2(DisplayServer.window_get_size())
	var safe := DisplayServer.get_display_safe_area()
	if not OS.has_feature("mobile") or win.x <= 0:
		return Vector2.ZERO
	var k := pad.size.x / win.x
	return Vector2(maxf(0, safe.position.x) * k, maxf(0, win.x - safe.end.x) * k)

## Các nút tròn: tên -> [tâm, bán kính, chữ]
func buttons() -> Dictionary:
	var s := pad.size
	var ins := _insets()
	var right := s.x - ins.y
	var out := {
		"menu": [Vector2(right - 62, 58), 38.0, "II"],
		"cam": [Vector2(right - 152, 58), 38.0, "GÓC"],
		"swap": [Vector2(right - 242, 58), 38.0, who],
	}
	if driving:
		out["gas"] = [Vector2(right - 120, s.y - 150), 84.0, "GA"]
		out["brake"] = [Vector2(right - 300, s.y - 100), 66.0, "PHANH"]
		out["hand"] = [Vector2(right - 92, s.y - 325), 52.0, "DRIFT"]
		out["use"] = [Vector2(right - 242, s.y - 265), 52.0, "XUỐNG"]
		out["horn"] = [Vector2(right - 390, s.y - 215), 42.0, "CÒI"]
	else:
		out["jump"] = [Vector2(right - 115, s.y - 125), 70.0, "NHẢY"]
		out["run"] = [Vector2(right - 285, s.y - 105), 62.0, "CHẠY"]
		if near_car:
			out["use"] = [Vector2(right - 135, s.y - 290), 64.0, "LÊN XE"]
	return out

func _input(e: InputEvent) -> void:
	if not playing():
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			var all := buttons()
			for k in all:
				if e.position.distance_to(all[k][0]) <= all[k][1] * 1.15:
					_ids[e.index] = k
					held[k] = true
					action.emit(k)
					return
			if e.position.x < pad.size.x * 0.42 and _stick_id < 0:
				_stick_id = e.index
				_stick_from = e.position
			elif _look_id < 0:
				_look_id = e.index
		else:
			if _ids.has(e.index):
				held.erase(_ids[e.index])
				_ids.erase(e.index)
			if e.index == _stick_id:
				_stick_id = -1
				stick = Vector2.ZERO
			if e.index == _look_id:
				_look_id = -1
	elif e is InputEventScreenDrag:
		if e.index == _stick_id:
			var d: Vector2 = (e.position - _stick_from) / 95.0
			stick = Vector2(d.x, -d.y).limit_length(1.0)
		elif e.index == _look_id:
			look += e.relative

func _process(_dt: float) -> void:
	pad.visible = not title.visible
	pad.queue_redraw()

func _draw_pad() -> void:
	if not playing():
		return
	var ink := Color(0.04, 0.05, 0.12, 0.55)
	var cream := Color("#f5efe2")
	var gold := Color("#ffc145")
	for k in buttons():
		var b: Array = buttons()[k]
		var on: bool = held.has(k)
		pad.draw_circle(b[0], b[1], Color(gold, 0.85) if on else ink)
		pad.draw_arc(b[0], b[1], 0, TAU, 48, Color(cream, 0.75), 3.0, true)
		var size := int(clampf(b[1] * 0.36, 15, 30))
		var w := font_text.get_string_size(b[2], HORIZONTAL_ALIGNMENT_CENTER, -1, size).x
		pad.draw_string(font_text, b[0] + Vector2(-w / 2, size * 0.36), b[2], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("#0a0d1f") if on else cream)
	var ins := _insets()
	var base := _stick_from if _stick_id >= 0 else Vector2(ins.x + 175, pad.size.y - 165)
	pad.draw_circle(base, 105, Color(ink, 0.35))
	pad.draw_arc(base, 105, 0, TAU, 48, Color(cream, 0.5), 3.0, true)
	pad.draw_circle(base + Vector2(stick.x, -stick.y) * 70.0, 46, Color(cream, 0.6))
	_draw_map(Vector2(ins.x + 24, 24), 210.0)
	if driving:
		var text := "%d km/h" % speed_kmh
		var w := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
		var at := Vector2(pad.size.x / 2 - w / 2, pad.size.y - 40)
		pad.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, 10, Color(0, 0, 0, 0.7))
		pad.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, gold)
	var fps := "%d FPS" % Engine.get_frames_per_second()
	pad.draw_string_outline(font_text, Vector2(ins.x + 28, 266), fps, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 8, Color(0, 0, 0, 0.7))
	pad.draw_string(font_text, Vector2(ins.x + 28, 266), fps, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, cream)

func _draw_map(at: Vector2, side: float) -> void:
	var world_r: float = Data.info.world.map_r
	var k := _map_tex.get_width() / (world_r * 2.0)     # điểm ảnh bản đồ trên mỗi mét
	var span := 150.0 * k
	var src := Rect2((map_pos + Vector2(world_r, world_r)) * k - Vector2(span, span) / 2, Vector2(span, span))
	pad.draw_rect(Rect2(at - Vector2(4, 4), Vector2(side + 8, side + 8)), Color(0.04, 0.05, 0.12, 0.8))
	pad.draw_texture_rect_region(_map_tex, Rect2(at, Vector2(side, side)), src)
	var mid := at + Vector2(side, side) / 2
	var zoom := side / 150.0
	for c: Vector2 in cars_on_map:
		var d := (c - map_pos) * zoom
		if absf(d.x) < side / 2 - 4 and absf(d.y) < side / 2 - 4:
			pad.draw_circle(mid + d, 4.0, Color("#2ee6c5"))
	var f := Vector2(sin(map_heading), cos(map_heading))
	var r := Vector2(-f.y, f.x)
	pad.draw_colored_polygon(PackedVector2Array([mid + f * 13, mid - f * 8 + r * 8, mid - f * 8 - r * 8]), Color("#ff3b4e"))
