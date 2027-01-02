class_name Cinema
extends CanvasLayer
## Cảnh điện ảnh: máy quay theo đường dẫn, khung đen, phụ đề, giọng đọc.

const WHO := {"KHẢI": ["#ff9a52", 0.8], "LINH": ["#2ee6c5", 1.25], "CÔ SÁU": ["#ffc145", 1.1], "TÙNG BẠC": ["#c9d4ff", 0.95], "LÃ QUYỀN": ["#ff5a6a", 0.6], "ĐẠI ÚY VŨ": ["#9fb6ff", 0.7], "HỔ MẬP": ["#ff9a9a", 0.7], "CHÚ TƯ": ["#8ee891", 0.75], "PHONG": ["#b8f0ff", 1.0], "DẪN CHUYỆN": ["#f5efe2", 0.9]}

var g: Game
var active := false
var shots: Array = []
var i := 0
var t := 0.0
var dur := 4.0
var shot := {}
var full := ""
var open_k := 0.0
var card_t := 0.0
var voice_id := ""
var stage: Director

var root: Control
var top_bar: ColorRect
var bot_bar: ColorRect
var sub_box: VBoxContainer
var who_label: Label
var text_label: Label
var skip_btn: Button
var card: VBoxContainer
var card_ch: Label
var card_name: Label

func _init(game: Game) -> void:
	g = game
	layer = 5
	stage = Director.new(game)

func build(hud: Hud) -> void:
	root = Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.gui_input.connect(func(e):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			advance())
	add_child(root)
	top_bar = ColorRect.new()
	bot_bar = ColorRect.new()
	for b in [top_bar, bot_bar]:
		b.color = Color.BLACK
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		root.add_child(b)
	sub_box = VBoxContainer.new()
	sub_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_box.alignment = BoxContainer.ALIGNMENT_END
	root.add_child(sub_box)
	who_label = hud.make_label(sub_box, "", hud.font, 24, Color("#ffc145"))
	text_label = hud.make_label(sub_box, "", hud.font_text, 30, Color.WHITE)
	text_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text_label.custom_minimum_size = Vector2(0, 90)
	var hint := hud.make_label(sub_box, "Chạm màn hình để tiếp", hud.font_text, 17, Color(1, 1, 1, 0.55))
	hint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	skip_btn = Button.new()
	skip_btn.text = "Bỏ qua ▶▶"
	hud.style_button(skip_btn, 24)
	skip_btn.pressed.connect(skip)
	root.add_child(skip_btn)
	card = VBoxContainer.new()
	card.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(card)
	card_ch = hud.make_label(card, "", hud.font_text, 24, Color("#2ee6c5"))
	card_name = hud.make_label(card, "", hud.font, 60, Color("#f5efe2"))
	card_ch.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	card_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	card.hide()
	_show(false)
	if DisplayServer.has_feature(DisplayServer.FEATURE_TEXT_TO_SPEECH):
		var list := DisplayServer.tts_get_voices_for_language("vi")
		if not list.is_empty():
			voice_id = list[0]

func _show(on: bool) -> void:
	sub_box.visible = on
	skip_btn.visible = on
	root.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE

func _hush() -> void:
	if voice_id != "":
		DisplayServer.tts_stop()

func play(list: Array) -> void:
	g.moves.cancel()
	shots = list
	i = -1
	active = true
	_show(true)
	g.hud.clear_toasts()
	g.hud.release_all()
	card.hide()
	card_t = 0.0
	g.ability_on = false
	g.slow_t = 0.0
	stage.start(shots)
	_next()

func _next() -> void:
	i += 1
	if i >= shots.size():
		end()
		return
	shot = shots[i]
	t = 0.0
	_apply(shot)
	if shot.get("fade", false):
		g.hud.fade_flash()
	if shot.has("sfx"):
		g.sound.sfx(shot.sfx)
	if shot.has("title"):
		title_card(shot.title[0], shot.title[1])
	full = shot.get("text", "")
	_hush()
	sub_box.visible = full != ""
	if full != "":
		var w: Array = WHO.get(shot.get("who", ""), ["#ffffff", 1.0])
		who_label.text = shot.get("who", "")
		who_label.add_theme_color_override("font_color", Color(w[0]))
		text_label.text = full
		text_label.visible_characters = 0
		if voice_id != "" and g.voice and g.sound.on:
			DisplayServer.tts_speak(full.replace("...", ", "), voice_id, 70, w[1], 1.08)
	dur = shot.get("dur", maxf(3.2, 1.7 + full.length() * 0.058))
	stage.cue(shot, dur)
	_frame()

func _apply(s: Dictionary) -> void:
	if s.has("time"):
		g.world.set_time(s.time)
	if s.has("run"):
		s.run.call()

func _frame(dt := 0.0) -> void:
	var k := smoothstep(0.0, 1.0, t / float(shot.get("move", dur)))
	var at: Vector3
	var tgt: Vector3
	var fov: float = shot.get("fov", 48.0)
	var h: float = shot.get("hand", 0.025)
	var auto: Array = stage.frame(shot, k, dt)
	if not auto.is_empty():
		at = auto[0]
		tgt = auto[1]
		fov = shot.get("fov", auto[2])
		h = shot.get("hand", 0.012)
	elif shot.has("from"):
		var a: Vector3 = shot.from
		var la: Vector3 = shot.look
		at = a.lerp(shot.get("to", a), k)
		# "hold": đứng yên nhìn một lúc rồi mới lia sang look_to
		var lk := smoothstep(float(shot.hold), 1.0, t / dur) if shot.has("hold") else k
		tgt = la.lerp(shot.get("look_to", la), lk)
	else:
		return
	var n := Time.get_ticks_msec() * 0.001
	at += Vector3(sin(n * 1.3) * h, sin(n * 1.9) * h * 0.7, cos(n * 1.1) * h)
	g.cam.look_at_from_position(at, tgt, Vector3.UP)
	var size := root.size
	if size.x < size.y:
		fov = minf(80.0, fov * (1.0 + (1.0 - size.x / size.y) * 0.6))
	g.cam.fov = fov

func tick(dt: float) -> void:
	var size := root.size
	open_k = move_toward(open_k, 1.0 if active else 0.0, dt * 2.0)
	var bar := size.y * 0.11 * open_k
	top_bar.position = Vector2.ZERO
	top_bar.size = Vector2(size.x, bar)
	bot_bar.position = Vector2(0, size.y - bar)
	bot_bar.size = Vector2(size.x, bar)
	sub_box.size = Vector2(minf(size.x * 0.82, 1000.0), size.y * 0.34)
	sub_box.position = Vector2((size.x - sub_box.size.x) / 2.0, size.y * 0.89 - sub_box.size.y)
	skip_btn.size = Vector2(190, 58)
	skip_btn.position = Vector2(size.x - 214, 14)
	card.position = Vector2(size.x * 0.06, size.y * 0.13 if active else size.y * 0.5)
	if card_t > 0.0:
		card_t -= dt
		card.modulate.a = clampf(card_t, 0.0, 1.0)
		if card_t <= 0.0:
			card.hide()
	if not active:
		return
	t += dt
	if full != "":
		text_label.visible_characters = mini(full.length(), int(t * 46.0))
	stage.tick(dt)
	_frame(dt)
	var talking := voice_id != "" and DisplayServer.tts_is_speaking()
	if t >= dur and (not talking or t > dur + 6.0):
		_next()

func advance() -> void:
	if not active:
		return
	if full != "" and t * 46.0 < full.length():
		t = full.length() / 46.0 + 0.02
	elif t > 0.35:
		_next()

func skip() -> void:
	if not active:
		return
	for k in range(i + 1, shots.size()):
		_apply(shots[k])
		stage.cue(shots[k])
	i = shots.size()
	end()

func end() -> void:
	active = false
	stage.finish()
	_show(false)
	card.hide()
	card_t = 0.0
	_hush()
	g.on_cinema_end()

func title_card(chapter: String, name: String, secs := 3.4) -> void:
	card_ch.text = chapter
	card_name.text = name
	card_t = secs
	card.modulate.a = 1.0
	card.show()
	g.sound.sfx("hood")
