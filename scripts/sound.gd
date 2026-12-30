class_name Sound
extends Node
## Âm thanh tự tổng hợp: động cơ, còi, va chạm, bước đệm nhạc nền nhẹ.

const RATE := 22050
var engine: AudioStreamPlayer
var crash_p: AudioStreamPlayer
var horn_p: AudioStreamPlayer
var on := true

func _ready() -> void:
	engine = _player(_wave(0.5, func(t, _i): return (fposmod(t * 60.0, 1.0) - 0.5) * 0.5 + sin(TAU * 30.0 * t) * 0.35 + sin(TAU * 120.0 * t) * 0.12, true))
	engine.volume_db = -14.0
	crash_p = _player(_wave(0.45, func(t, _i): return randf_range(-1.0, 1.0) * exp(-t * 9.0) * 0.8, false))
	horn_p = _player(_wave(0.4, func(t, _i): return (signf(sin(TAU * 370.0 * t)) + signf(sin(TAU * 466.0 * t))) * 0.18, false))

func _wave(length: float, f: Callable, loop: bool) -> AudioStreamWAV:
	var n := int(RATE * length)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		bytes.encode_s16(i * 2, int(clampf(f.call(float(i) / RATE, i), -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = bytes
	if loop:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = n
	return s

func _player(s: AudioStreamWAV) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = s
	add_child(p)
	return p

func drive(v: Vehicle) -> void:
	if v == null or not on:
		if engine.playing:
			engine.stop()
		return
	if not engine.playing:
		engine.play()
	var k := clampf(absf(v.speed) / float(v.spec.max), 0.0, 1.0)
	engine.pitch_scale = (1.5 if v.is_bike() else 0.9) + k * 1.8 + v.throttle * 0.15
	engine.volume_db = -18.0 + k * 6.0 + v.throttle * 3.0

func crash(power: float) -> void:
	if on:
		crash_p.volume_db = linear_to_db(clampf(power / 22.0, 0.1, 1.0))
		crash_p.play()

func horn() -> void:
	if on:
		horn_p.play()
