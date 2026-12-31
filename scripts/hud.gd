class_name Hud
extends CanvasLayer
## Nút cảm ứng, HUD, bản đồ, thông báo và các bảng menu.

const LABELS := [["CHỢ ĐÊM", -62, -12], ["THÁP HẮC LONG", 0, -136], ["XÓM CHÀI", -124, 116], ["BẾN CẢNG", 186, 40], ["BỆNH VIỆN", -124, -68], ["BẾN XE", -186, -8], ["BIỆT THỰ", -170, -186], ["CÔNG VIÊN", 0, -10], ["BÃI BIỂN", -70, 240], ["PHỐ ĐÊM", 0, 62], ["AN NINH", 186, -130]]
const INK := Color(0.04, 0.05, 0.12, 0.6)
const CREAM := Color("#f5efe2")
const GOLD := Color("#ffc145")
const RED := Color("#ff3b4e")
const JADE := Color("#2ee6c5")

var g: Game
var stick := Vector2.ZERO
var look := Vector2.ZERO
var held := {}
var run_on := false

var font: Font
var font_text: Font
var pad: Control
var title: Control
var title_box: VBoxContainer
var over: CanvasLayer
var overlay: Control
var over_box: VBoxContainer
var banner_box: Control
var map_screen: Control
var toasts: VBoxContainer
var objective_label: Label
var fade: ColorRect
var damage_rect: TextureRect
var tint_rect: TextureRect
var choice_cb := Callable()

var _fade := 0.0
var _hurt := 0.0
var _hit := 0.0
var _objective := ""
var _timer := ""
var _turn := ""
var _prog_label := ""
var _prog := 0.0
var _prompt: Array = []
var _stick_id := -1
var _stick_from := Vector2.ZERO
var _look_id := -1
var _ids := {}
var _map_tex: Texture2D

func _ready() -> void:
	font = _font("bungee-%s-400-normal", ["latin", "latin-ext", "vietnamese"])
	font_text = _font("be-vietnam-pro-%s-600-normal", ["latin", "latin-ext", "vietnamese"])
	_map_tex = Data.tex("map")
	damage_rect = _vignette(Color(1.0, 0.08, 0.16))
	tint_rect = _vignette(Color(0.18, 0.9, 0.77))
	pad = Control.new()
	pad.set_anchors_preset(Control.PRESET_FULL_RECT)
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.draw.connect(_draw_pad)
	add_child(pad)
	objective_label = Label.new()
	objective_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	objective_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	objective_label.add_theme_font_override("font", font_text)
	objective_label.add_theme_font_size_override("font_size", 24)
	var st := StyleBoxFlat.new()
	st.bg_color = Color(0.04, 0.05, 0.12, 0.78)
	st.set_corner_radius_all(10)
	st.border_color = GOLD
	st.border_width_bottom = 4
	st.content_margin_left = 16
	st.content_margin_right = 16
	st.content_margin_top = 8
	st.content_margin_bottom = 8
	objective_label.add_theme_stylebox_override("normal", st)
	objective_label.hide()
	add_child(objective_label)
	toasts = VBoxContainer.new()
	toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toasts.add_theme_constant_override("separation", 8)
	add_child(toasts)

	over = CanvasLayer.new()
	over.layer = 10
	add_child(over)
	fade = ColorRect.new()
	fade.color = Color(0.02, 0.024, 0.06, 0.0)
	fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	over.add_child(fade)
	title = _panel(Color(0.04, 0.05, 0.12, 0.35))
	title_box = _column(title, 560)
	overlay = _panel(Color(0.02, 0.024, 0.06, 0.75))
	overlay.hide()
	banner_box = _panel(Color(0.04, 0.05, 0.12, 0.72))
	banner_box.hide()
	map_screen = Control.new()
	map_screen.set_anchors_preset(Control.PRESET_FULL_RECT)
	map_screen.draw.connect(_draw_big)
	map_screen.gui_input.connect(_map_input)
	map_screen.hide()
	over.add_child(map_screen)

func _font(pattern: String, sets: Array) -> Font:
	var main_font: FontFile = load("res://fonts/%s.woff2" % (pattern % sets[0]))
	var more: Array[Font] = []
	for s in sets.slice(1):
		more.append(load("res://fonts/%s.woff2" % (pattern % s)))
	main_font.fallbacks = more
	return main_font

func _vignette(color: Color) -> TextureRect:
	var grad := Gradient.new()
	grad.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	grad.colors = PackedColorArray([Color(color, 0), Color(color, 0), Color(color, 0.75)])
	var tex := GradientTexture2D.new()
	tex.gradient = grad
	tex.fill = GradientTexture2D.FILL_RADIAL
	tex.fill_from = Vector2(0.5, 0.5)
	tex.fill_to = Vector2(1.05, 0.5)
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.set_anchors_preset(Control.PRESET_FULL_RECT)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.modulate.a = 0.0
	add_child(r)
	return r

func _panel(color: Color) -> Control:
	var c := ColorRect.new()
	c.color = color
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	over.add_child(c)
	return c

func _column(parent: Control, width: float) -> VBoxContainer:
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	parent.add_child(centre)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	box.custom_minimum_size = Vector2(width, 0)
	centre.add_child(box)
	return box

func make_label(box: Control, text: String, f: Font, size: int, color: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.add_theme_font_override("font", f)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_outline_color", Color(0.04, 0.05, 0.12, 0.92))
	l.add_theme_constant_override("outline_size", 9)
	box.add_child(l)
	return l

func style_button(b: Button, size := 28, primary := false) -> void:
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", font_text)
	b.add_theme_font_size_override("font_size", size)
	for state in ["normal", "hover", "pressed", "disabled"]:
		var s := StyleBoxFlat.new()
		s.bg_color = GOLD if state == "pressed" else (RED if primary else Color(0.08, 0.1, 0.22, 0.94))
		s.set_corner_radius_all(14)
		s.set_border_width_all(3)
		s.border_color = Color(GOLD, 0.3 if state == "disabled" else 1.0)
		s.content_margin_left = 14
		s.content_margin_right = 14
		b.add_theme_stylebox_override(state, s)
	b.add_theme_color_override("font_pressed_color", Color("#0a0d1f"))

func _button(box: Control, text: String, f: Callable, primary := false, height := 62.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, height)
	style_button(b, 26, primary)
	b.pressed.connect(func():
		g.sound.sfx("click")
		f.call())
	box.add_child(b)
	return b

func _empty(box: Node) -> void:
	for c in box.get_children():
		box.remove_child(c)
		c.queue_free()

# ---------- màn hình mở đầu ----------
func show_title() -> void:
	_empty(title_box)
	make_label(title_box, "Hành động thế giới mở · 2 nhân vật · 7 chương", font_text, 22, JADE)
	make_label(title_box, "VỊNH RỒNG", font, 92, GOLD)
	make_label(title_box, "Năm năm ngồi tù thay bạn thân. Đêm nay Khải trở về\nmột thành phố đã bị mua đứt.", font_text, 23, CREAM)
	if g.progress > 0:
		var next := g.next_mission()
		_button(title_box, "Chơi tiếp · Chương %d" % (g.progress + 1) if not next.is_empty() else "Chơi tiếp", func(): g.free_roam(true), true)
	_button(title_box, "Chơi lại từ đầu" if g.progress > 0 else "Bắt đầu cốt truyện", func():
		if g.progress == 0:
			g.new_game()
		else:
			ask("Chơi lại từ đầu?", "Tiến trình cốt truyện, tiền và súng sẽ bị xóa.", [["Giữ tiến trình", close], ["Xóa và chơi lại", func():
				close()
				g.new_game()]]), g.progress == 0)
	_button(title_box, "Dạo phố tự do", func(): g.free_roam(false))
	_button(title_box, "Cách chơi", func(): help(close))
	title.show()

# ---------- bảng ----------
func open(head_text: String, desc: String, items: Array, rows: Array = []) -> void:
	_empty(overlay)
	var box := _column(overlay, 620)
	over_box = box
	make_label(box, head_text, font, 36, GOLD)
	if desc != "":
		var l := make_label(box, desc, font_text, 20, CREAM)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size = Vector2(620, 0)
	var scroll := ScrollContainer.new()
	var count := items.size() + rows.size()
	scroll.custom_minimum_size = Vector2(620, minf(560.0, count * 64.0))
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	box.add_child(scroll)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)
	for r in rows:
		var l := make_label(list, "%s: %s" % [r[0], r[1]], font_text, 20, CREAM)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.mouse_filter = Control.MOUSE_FILTER_PASS
	for it in items:
		var b := _button(list, it[0], it[1], false, 56.0)
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		if it.size() > 2:
			b.disabled = it[2]
	release_all()
	overlay.show()

func ask(head_text: String, desc: String, items: Array) -> void:
	open(head_text, desc, items)

func close() -> void:
	overlay.hide()

func pause_menu() -> void:
	if g.state == "pause":
		resume()
		return
	if g.state != "play" or blocking() or g.downed != null:
		return
	g.state = "pause"
	g.sound.drive(null)
	g.sound.siren(0.0)
	_pause_items()

func _pause_items() -> void:
	var t := g.world.time
	var items := [["Tiếp tục", resume], ["Bản đồ", open_map], ["Chương truyện (%d/7)" % g.progress, chapters], ["Cài đặt", settings], ["Cách chơi", func(): help(_pause_items)]]
	if g.story.running():
		items.append(["Bỏ nhiệm vụ đang làm", func():
			resume()
			g.quit_mission()])
	else:
		var clock := "Ban ngày" if t > 7.0 and t < 16.0 else ("Hoàng hôn" if t >= 16.0 and t < 19.3 else ("Ban đêm" if t >= 19.3 or t < 5.0 else "Bình minh"))
		items.append(["Đổi giờ (đang: %s)" % clock, func():
			g.world.set_time(9.0 if t >= 19.3 or t < 5.0 else (17.6 if t < 16.0 else 21.0))
			_pause_items()])
	items.append(["Về màn hình chính", func():
		close()
		g.to_title()])
	items.append(["Thoát game", func():
		g.save_game()
		get_tree().quit()])
	open("TẠM DỪNG", "", items)

func resume() -> void:
	if choice_cb.is_valid():
		return
	close()
	if g.state == "pause":
		g.state = "play"

func chapters() -> void:
	var items := []
	for i in Missions.LIST.size():
		var m: Dictionary = Missions.LIST[i]
		var tag := "Chơi lại" if i < g.progress else ("Chơi" if i == g.progress else "Khóa")
		items.append(["%d. %s · %s" % [m.chapter, m.title, tag], func(): g.start_mission(m), i > g.progress])
	items.append(["‹ Quay lại", _pause_items])
	var desc := "Chương mới mở khi bạn hoàn thành chương trước."
	if not g.endings.is_empty():
		desc += "\nKết thúc đã mở: " + ", ".join(g.endings.map(func(i): return Missions.ENDINGS[i]))
	open("Chương truyện", desc, items)

func settings() -> void:
	var names: Dictionary = {"high": "Cao", "mid": "Vừa", "low": "Thấp"}
	open("Cài đặt", "", [
		["Âm thanh: %s" % ("Bật" if g.sound.on else "Tắt"), func():
			g.sound.on = not g.sound.on
			g.save_game()
			settings()],
		["Giọng đọc lời thoại: %s" % ("Tắt" if not g.voice else ("Bật" if g.cinema.voice_id != "" else "Máy chưa có giọng Việt")), func():
			g.voice = not g.voice
			g.save_game()
			settings()],
		["Trợ lái khi đua: %s" % ("Bật" if g.assist else "Tắt"), func():
			g.assist = not g.assist
			g.save_game()
			settings()],
		["Đồ hoạ: %s%s" % [names[g.quality], " (tự chỉnh)" if g.auto_quality else ""], func():
			g.auto_quality = false
			g.apply_quality({"high": "low", "low": "mid", "mid": "high"}[g.quality])
			g.save_game()
			settings()],
		["‹ Quay lại", _pause_items],
	])

func help(back: Callable) -> void:
	open("Cách chơi", "", [["Đã hiểu", back]], [
		["Nửa trái", "kéo để đi bộ hoặc bẻ lái"], ["Nửa phải", "kéo để xoay góc nhìn"], ["BẮN", "giữ để đánh, bắn (tự ngắm mục tiêu gần)"],
		["LÊN XE · DÙNG", "lấy xe, vào tiệm, bắt đầu nhiệm vụ"], ["GA · PHANH · DRIFT", "lái xe"], ["KỸ NĂNG", "làm chậm thời gian"],
		["Mẹo", "bị truy nã thì chạy khuất tầm nhìn hoặc lái vào tiệm Sơn Xe (✦). Hủ tiếu (♥) hồi máu. Tiệm súng (S), đua đêm (Đ), 12 đèn lồng đỏ, lên xe máy là có khách xe ôm."]])

func shop() -> void:
	if g.state == "play":
		g.state = "pause"
	var p := g.hero
	var items := []
	for id in Combat.ORDER.slice(1):
		var W: Dictionary = Combat.WEAPONS[id]
		var own: bool = p.ammo.has(id)
		var price: int = W.ammo_price if own else W.price
		var label := "%s · %s" % [W.name, "+%d đạn (còn %d) · %s" % [W.ammo, p.ammo[id], U.money(price)] if own else "Mua · " + U.money(price)]
		items.append([label, func():
			g.add_money(-price)
			p.ammo[id] = p.ammo.get(id, 0) + W.ammo
			if not own:
				p.set_weapon(id)
			g.sound.sfx("money")
			shop(), g.money < price])
	items.append(["Áo giáp chống đạn · %s" % ("Đang mặc" if p.armor >= 100.0 else U.money(1000000)), func():
		g.add_money(-1000000)
		p.armor = 100.0
		g.sound.sfx("money")
		shop(), g.money < 1000000 or p.armor >= 100.0])
	items.append(["Xong", resume])
	open("Đồ Nghề Ông Bảy", "Ví: %s · mua cho %s" % [U.money(g.money), "Khải" if g.cur == "khai" else "Linh"], items)

func choice(head_text: String, desc: String, options: Array, cb: Callable) -> void:
	choice_cb = cb
	var items := []
	for i in options.size():
		items.append([options[i], func():
			var f := choice_cb
			choice_cb = Callable()
			close()
			f.call(i)])
	open(head_text, desc, items)

func close_choice() -> void:
	if choice_cb.is_valid():
		choice_cb = Callable()
		close()

func banner(head_text: String, sub: String, actions: Array, bad := false) -> void:
	_empty(banner_box)
	var box := _column(banner_box, 700)
	make_label(box, head_text, font, 60, RED if bad else GOLD)
	var l := make_label(box, sub, font_text, 24, CREAM)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(700, 0)
	for i in actions.size():
		var a: Array = actions[i]
		_button(box, a[0], func():
			banner_box.hide()
			a[1].call(), i == 0)
	clear_toasts()
	release_all()
	banner_box.show()

func blocking() -> bool:
	return banner_box.visible or overlay.visible or choice_cb.is_valid() or map_screen.visible

func close_all() -> void:
	banner_box.hide()
	map_screen.hide()
	overlay.hide()
	choice_cb = Callable()

# ---------- chữ trên màn hình ----------
func objective(t: String) -> void:
	_objective = t

func timer(t: String) -> void:
	_timer = t

func turn_hint(t: String) -> void:
	_turn = t

func progress(label: String, val: float) -> void:
	_prog_label = label
	_prog = val

func toast(text: String, big := false) -> void:
	for c in toasts.get_children():
		if c.text == text:
			return
	var l := make_label(toasts, text, font if big else font_text, 34 if big else 23, GOLD if big else CREAM)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.set_meta("life", 1.8 if big else 3.8)
	while toasts.get_child_count() > 3:
		var old := toasts.get_child(0)
		toasts.remove_child(old)
		old.queue_free()

func clear_toasts() -> void:
	_empty(toasts)

func fade_flash() -> void:
	_fade = 1.0

func hurt() -> void:
	_hurt = minf(1.0, _hurt + 0.45)

func hit_mark() -> void:
	_hit = 0.14

# ---------- nhập liệu ----------
func release_all() -> void:
	stick = Vector2.ZERO
	look = Vector2.ZERO
	held.clear()
	_ids.clear()
	_stick_id = -1
	_look_id = -1

func playing() -> bool:
	return g.state == "play" and not g.cinema.active and not blocking() and g.downed == null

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
	var right := s.x - _insets().y
	var out := {
		"menu": [Vector2(right - 52, 196), 34.0, "II"],
		"map": [Vector2(right - 132, 196), 34.0, "BĐ"],
		"swap": [Vector2(right - 212, 196), 34.0, "ĐỔI"],
		"cam": [Vector2(right - 292, 196), 34.0, "GÓC"],
	}
	var use := not _prompt.is_empty() and (_prompt[1] as Callable).is_valid()
	if g.hero.vehicle != null:
		out["gas"] = [Vector2(right - 120, s.y - 145), 84.0, "GA"]
		out["brake"] = [Vector2(right - 298, s.y - 100), 66.0, "PHANH"]
		out["hand"] = [Vector2(right - 92, s.y - 310), 52.0, "DRIFT"]
		out["use"] = [Vector2(right - 225, s.y - 252), 52.0, "DÙNG" if use else "XUỐNG"]
		out["fire"] = [Vector2(right - 210, s.y - 372), 50.0, "BẮN"]
		out["ability"] = [Vector2(right - 345, s.y - 320), 42.0, "KỸ NĂNG"]
		out["horn"] = [Vector2(right - 385, s.y - 210), 42.0, "CÒI"]
		out["radio"] = [Vector2(right - 460, s.y - 110), 42.0, "RADIO"]
	else:
		out["fire"] = [Vector2(right - 118, s.y - 140), 86.0, "BẮN" if g.hero.weapon != "fists" else "ĐẤM"]
		out["jump"] = [Vector2(right - 296, s.y - 95), 56.0, "NHẢY"]
		out["run"] = [Vector2(right - 425, s.y - 120), 52.0, "CHẠY"]
		out["weapon"] = [Vector2(right - 280, s.y - 238), 50.0, "SÚNG"]
		out["ability"] = [Vector2(right - 245, s.y - 352), 44.0, "KỸ NĂNG"]
		if use or g.near_car != null:
			out["use"] = [Vector2(right - 108, s.y - 318), 60.0, "DÙNG" if use else "LÊN XE"]
	return out

func _input(e: InputEvent) -> void:
	if not playing():
		if g.cinema.active and e is InputEventKey and e.pressed and not e.echo:
			if e.physical_keycode == KEY_ENTER or e.physical_keycode == KEY_SPACE:
				g.cinema.advance()
		return
	if e is InputEventScreenTouch:
		if e.pressed:
			var all := buttons()
			for k in all:
				if e.position.distance_to(all[k][0]) <= all[k][1] * 1.12:
					_ids[e.index] = k
					held[k] = true
					g.on_action(k)
					return
			if not _prompt.is_empty() and Rect2(pad.size.x / 2 - 260, pad.size.y * 0.62 - 30, 520, 60).has_point(e.position):
				g.on_action("use")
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
		elif e.index == _look_id or _ids.get(e.index, "") == "fire":
			look += e.relative
	elif e is InputEventKey and e.pressed and not e.echo:
		var keys := {KEY_F: "use", KEY_E: "use", KEY_Q: "weapon", KEY_C: "ability", KEY_V: "cam", KEY_H: "horn", KEY_R: "radio", KEY_M: "map", KEY_TAB: "swap", KEY_ESCAPE: "menu"}
		if keys.has(e.physical_keycode):
			g.on_action(keys[e.physical_keycode])
		elif e.physical_keycode == KEY_SPACE and g.hero.vehicle == null:
			g.on_action("jump")

# ---------- mỗi khung hình ----------
func tick(dt: float) -> void:
	_fade = maxf(0.0, _fade - dt * 2.4)
	fade.color.a = _fade
	var low := 0.35 if g.state == "play" and not g.cinema.active and g.hero.hp < 30.0 else 0.0
	_hurt = maxf(low, _hurt - dt * 1.6)
	damage_rect.modulate.a = _hurt
	tint_rect.modulate.a = move_toward(tint_rect.modulate.a, 0.6 if g.ability_on else 0.0, dt * 4.0)
	_hit = maxf(0.0, _hit - dt)
	for c in toasts.get_children():
		var life: float = c.get_meta("life") - dt
		c.set_meta("life", life)
		c.modulate.a = clampf(life * 2.0, 0.0, 1.0)
		if life <= 0.0:
			toasts.remove_child(c)
			c.queue_free()
	var s := pad.size
	toasts.size = Vector2(minf(720.0, s.x * 0.5), 10)
	toasts.position = Vector2((s.x - toasts.size.x) / 2.0, s.y * 0.27)
	var shown := g.state != "title" and not g.cinema.active
	pad.visible = shown
	_prompt = []
	if shown and not blocking() and not g.hero.dead and g.switching == null:
		_prompt = g.acts.prompt()
		if _prompt.is_empty() and g.near_car != null:
			_prompt = ["Lên " + g.near_car.spec.name, func(): pass]
	objective_label.visible = shown and _objective != ""
	if objective_label.visible:
		objective_label.text = _objective
		var w := minf(640.0, s.x - 620.0)
		objective_label.custom_minimum_size = Vector2(w, 0)
		# nhãn tự xuống dòng: ép cao về 0 để nó co lại đúng bằng chữ
		objective_label.size = Vector2(w, 0)
		objective_label.position = Vector2((s.x - w) / 2.0, 16)
	pad.queue_redraw()
	if map_screen.visible:
		map_screen.queue_redraw()

func _text(at: Vector2, text: String, f: Font, size: int, color: Color, align := 1) -> void:
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	var p := at - Vector2(w * align * 0.5, 0)
	pad.draw_string_outline(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 8, Color(0.02, 0.03, 0.08, 0.85))
	pad.draw_string(f, p, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)

func _bar(right: float, y: float, k: float, color: Color) -> void:
	pad.draw_rect(Rect2(right - 210, y, 190, 11), Color(0, 0, 0, 0.55))
	pad.draw_rect(Rect2(right - 210, y, 190 * clampf(k, 0.0, 1.0), 11), color)

func _draw_pad() -> void:
	if g.state == "title" or g.cinema.active:
		return
	var s := pad.size
	var ins := _insets()
	var right := s.x - ins.y
	var p := g.hero
	var v := p.vehicle
	_draw_mini(Vector2(ins.x + 24 + 105, 24 + 105), 105.0)
	var blink := g.security.level > 0 and g.security.unseen > 1.0 and (Time.get_ticks_msec() / 250) % 2 == 0
	for i in 5:
		var c := Vector2(ins.x + 65 + i * 32, 252)
		var on := i < g.security.level and not blink
		var star := PackedVector2Array()
		for k in 10:
			star.append(c + Vector2.from_angle(-PI / 2 + k * PI / 5) * (15.0 if k % 2 == 0 else 6.5))
		pad.draw_colored_polygon(star, RED if on else Color(CREAM, 0.22))
	_text(Vector2(right - 20, 46), U.money(g.money), font, 30, GOLD, 2)
	_bar(right, 58, p.hp / p.max_hp, Color("#5ee07a"))
	_bar(right, 74, p.armor / 100.0, Color("#63b7ff"))
	_bar(right, 90, g.ability, GOLD)
	var w := p.weapon
	if v != null:
		w = "fists"
		for id in ["smg", "pistol"]:
			if p.ammo.get(id, 0) > 0:
				w = id
				break
	var weapon_text: String = ("Không có súng" if v != null else "Tay không") if w == "fists" else "%s  %d" % [Combat.WEAPONS[w].name, p.ammo.get(w, 0)]
	_text(Vector2(right - 20, 128), weapon_text, font_text, 22, CREAM, 2)
	_text(Vector2(right - 20, 152), "LINH" if g.cur == "linh" else "KHẢI", font, 18, JADE, 2)
	var top := 24.0 + (objective_label.size.y if objective_label.visible else 0.0)
	if _timer != "":
		_text(Vector2(s.x / 2, top + 38), _timer, font, 32, GOLD)
	if _turn != "":
		_text(Vector2(s.x / 2, s.y * 0.34), _turn, font, 34, CREAM)
	if not _prompt.is_empty():
		var t: String = _prompt[0]
		var tw := font_text.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 24).x
		var r := Rect2(s.x / 2 - tw / 2 - 20, s.y * 0.62 - 23, tw + 40, 46)
		pad.draw_rect(r, Color(0.04, 0.05, 0.12, 0.8))
		pad.draw_rect(r, JADE, false, 2.0)
		_text(Vector2(s.x / 2, s.y * 0.62 + 9), t, font_text, 24, CREAM)
	if _prog_label != "":
		_text(Vector2(s.x / 2, s.y * 0.54), _prog_label, font_text, 22, CREAM)
		pad.draw_rect(Rect2(s.x / 2 - 170, s.y * 0.54 + 10, 340, 13), Color(0, 0, 0, 0.6))
		pad.draw_rect(Rect2(s.x / 2 - 170, s.y * 0.54 + 10, 340 * clampf(_prog, 0.0, 1.0), 13), JADE)
	if v == null and p.weapon != "fists" and not p.dead:
		var locked := g.target != null or _hit > 0.0
		pad.draw_arc(s / 2, 17.0 if locked else 13.0, 0, TAU, 32, RED if locked else Color(CREAM, 0.85), 3.0, true)
		pad.draw_circle(s / 2, 2.5, CREAM)
	elif _hit > 0.0:
		pad.draw_arc(s / 2, 15.0, 0, TAU, 32, RED, 3.0, true)
	if v != null:
		var at := Vector2(s.x / 2, s.y - 34)
		_text(at, "%d km/h" % int(absf(v.speed) * 3.6), font, 40, GOLD)
		if g.sound.station > 0:
			_text(at + Vector2(0, -46), Sound.STATIONS[g.sound.station], font_text, 18, JADE)
	if not blocking():
		var all := buttons()
		for k in all:
			var b: Array = all[k]
			var on: bool = held.has(k) or (k == "run" and run_on) or (k == "ability" and g.ability_on)
			var bg := Color(GOLD, 0.85) if on else (Color(RED, 0.66) if k == "fire" or k == "gas" else INK)
			pad.draw_circle(b[0], b[1], bg)
			pad.draw_arc(b[0], b[1], 0, TAU, 48, Color(CREAM, 0.75), 3.0, true)
			var size := int(clampf(b[1] * 0.34, 15, 28))
			var tw := font_text.get_string_size(b[2], HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
			pad.draw_string(font_text, b[0] + Vector2(-tw / 2, size * 0.36), b[2], HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("#0a0d1f") if on else CREAM)
		var base := _stick_from if _stick_id >= 0 else Vector2(ins.x + 175, s.y - 165)
		pad.draw_circle(base, 105, Color(INK, 0.22))
		pad.draw_arc(base, 105, 0, TAU, 48, Color(CREAM, 0.5), 3.0, true)
		pad.draw_circle(base + Vector2(stick.x, -stick.y) * 70.0, 46, Color(CREAM, 0.6))
	_text(Vector2(ins.x + 28, 292), "%d FPS" % Engine.get_frames_per_second(), font_text, 18, Color(CREAM, 0.7), 0)

# ---------- bản đồ ----------
func _dot(c: CanvasItem, at: Vector2, color: Color, r: float) -> void:
	c.draw_circle(at, r, color)
	c.draw_arc(at, r, 0, TAU, 20, Color("#0a0d1f"), 2.5, true)

func _icon(c: CanvasItem, at: Vector2, i: Dictionary, r: float) -> void:
	if i.get("small", false):
		_dot(c, at, i.c, r * 0.55)
		return
	_dot(c, at, i.c, r)
	var size := int(r * 1.4)
	var w := font_text.get_string_size(i.t, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x
	c.draw_string(font_text, at + Vector2(-w / 2, size * 0.35), i.t, HORIZONTAL_ALIGNMENT_LEFT, -1, size, Color("#0a0d1f"))

func _arrow(c: CanvasItem, at: Vector2, rot: float, size: float) -> void:
	var pts := PackedVector2Array([Vector2(0, -size), Vector2(size * 0.72, size * 0.75), Vector2(0, size * 0.35), Vector2(-size * 0.72, size * 0.75)])
	for i in pts.size():
		pts[i] = at + pts[i].rotated(rot)
	c.draw_colored_polygon(pts, CREAM)

func _draw_mini(mid: Vector2, radius: float) -> void:
	var R: float = g.world.map_r
	var p := g.player_pos()
	var v := g.hero.vehicle
	var reach := 85.0 + absf(v.speed) * 1.2 if v != null else 62.0
	var m := radius / reach
	var rot := g.yaw + PI
	var pts := PackedVector2Array()
	var uvs := PackedVector2Array()
	for i in 48:
		var q := Vector2.from_angle(TAU * i / 48.0) * radius
		pts.append(mid + q)
		uvs.append((p + q.rotated(-rot) / m + Vector2(R, R)) / (R * 2.0))
	pad.draw_colored_polygon(pts, Color.WHITE, uvs, _map_tex)
	pad.draw_arc(mid, radius, 0, TAU, 64, Color(CREAM, 0.75), 4.0, true)
	# trả về vị trí trên bản đồ nhỏ, hoặc null nếu ngoài tầm (edge thì kéo về mép)
	var at := func(q: Vector2, edge: bool) -> Variant:
		var d := ((q - p) * m).rotated(rot)
		if d.length() > radius - 12.0:
			if not edge:
				return null
			d = d.limit_length(radius - 12.0)
		return mid + d
	var dot := func(q: Vector2, color: Color, r: float, edge: bool):
		var a = at.call(q, edge)
		if a != null:
			_dot(pad, a, color, r)
	for i in g.acts.icons(false):
		var a = at.call(i.p, i.get("edge", false))
		if a != null:
			_icon(pad, a, i, 10.0)
	for c in g.security.cars:
		if is_instance_valid(c) and not c.dead and not c.stand_down:
			dot.call(c.pos(), RED if (Time.get_ticks_msec() / 250) % 2 == 0 else Color("#3f7bff"), 6.0, false)
	for a: Actor in g.actors:
		if a.ai != null and not a.dead and a.vehicle == null and (a.team == "foe" or a.team == "sec"):
			dot.call(a.p, Color("#ff5566"), 4.5, false)
	var other: Actor = g.chars["linh" if g.cur == "khai" else "khai"]
	if not other.hidden:
		dot.call(other.p, Color("#6fb7ff"), 5.0, false)
	if g.waypoint != null:
		dot.call(g.waypoint, JADE, 8.0, true)
	var goal: Variant = g.goal()
	if goal != null:
		if goal.get("path") != null:
			var line := PackedVector2Array([mid])
			for q: Vector2 in goal.path:
				line.append(mid + (((q - p) * m).rotated(rot)).limit_length(radius - 6.0))
			pad.draw_polyline(line, Color(GOLD, 0.75), 7.0, true)
		if goal.get("next") != null:
			dot.call(goal.next, Color("#8a6a2a"), 6.0, false)
		dot.call(goal.p, RED if goal.get("foe", false) else GOLD, 9.0, true)
	_arrow(pad, mid, g.yaw - (v.heading if v != null else g.hero.heading), 13.0)

func open_map() -> void:
	if g.state != "play" and g.state != "pause":
		return
	close()
	release_all()
	g.state = "map"
	map_screen.show()

func close_map() -> void:
	map_screen.hide()
	g.state = "play"

func _map_rect() -> Rect2:
	var s := map_screen.size
	var side := minf(s.y * 0.88, s.x * 0.8)
	return Rect2((s - Vector2(side, side)) / 2.0 - Vector2(0, s.y * 0.03), Vector2(side, side))

func _draw_big() -> void:
	var c := map_screen
	var r := _map_rect()
	var R: float = g.world.map_r
	c.draw_rect(Rect2(Vector2.ZERO, c.size), Color("#070a18"))
	c.draw_texture_rect(_map_tex, r, false)
	var at := func(q: Vector2) -> Vector2: return r.position + (q + Vector2(R, R)) / (R * 2.0) * r.size.x
	for l in LABELS:
		var q: Vector2 = at.call(Vector2(l[1], l[2]))
		var w := font_text.get_string_size(l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		c.draw_string_outline(font_text, q - Vector2(w / 2, 0), l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 6, Color(0.04, 0.05, 0.12, 0.9))
		c.draw_string(font_text, q - Vector2(w / 2, 0), l[0], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, CREAM)
	for i in g.acts.icons(true):
		_icon(c, at.call(i.p), i, 13.0)
	if g.waypoint != null:
		_dot(c, at.call(g.waypoint), JADE, 13.0)
	var goal: Variant = g.goal()
	if goal != null:
		_dot(c, at.call(goal.p), RED if goal.get("foe", false) else GOLD, 14.0)
	_arrow(c, at.call(g.player_pos()), PI - (g.hero.vehicle.heading if g.hero.vehicle != null else g.hero.heading), 20.0)
	c.draw_string(font_text, Vector2(24, c.size.y - 24), "Chạm bản đồ để đặt điểm đến · Vàng: nhiệm vụ · Xanh: tiệm · Hồng: việc phụ", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, CREAM)
	var close_r := Rect2(c.size.x - 170, 20, 146, 60)
	c.draw_rect(close_r, Color(0.08, 0.1, 0.22))
	c.draw_rect(close_r, GOLD, false, 3.0)
	c.draw_string(font_text, Vector2(c.size.x - 132, 60), "Đóng", HORIZONTAL_ALIGNMENT_LEFT, -1, 28, CREAM)

func _map_input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT):
		return
	if Rect2(map_screen.size.x - 170, 20, 146, 60).has_point(e.position):
		g.sound.sfx("click")
		close_map()
		return
	var r := _map_rect()
	if not r.has_point(e.position):
		return
	var R: float = g.world.map_r
	var q: Vector2 = (e.position - r.position) / r.size.x * R * 2.0 - Vector2(R, R)
	g.waypoint = null if g.waypoint != null and g.waypoint.distance_to(q) < 18.0 else q
	g.sound.sfx("click")
