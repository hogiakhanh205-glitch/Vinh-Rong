class_name Sound
extends Node
## Hiệu ứng, động cơ, còi hụ, mưa, radio và nhạc phim (file trong data/sfx).

const STATIONS := ["Tắt radio", "Sóng Vịnh FM · synthwave", "Trà Đá Radio · lo-fi", "Xóm Chài Beat · trap"]
const RATE := 22050
var engine: AudioStreamPlayer
var siren_p: AudioStreamPlayer
var rain_p: AudioStreamPlayer
var music_p: AudioStreamPlayer
var pool: Array = []
var next_player := 0
var streams := {}
var on := true:
	set(v):
		on = v
		AudioServer.set_bus_mute(0, not v)
var station := 0
var _music := ""
var _siren := 0.0
var _rain := false

func _ready() -> void:
	engine = _player(_engine_wave())
	engine.volume_db = -14.0
	for n in ["pistol", "smg", "shotgun", "rifle", "punch", "hit", "crash", "boom", "skid", "horn", "click", "pickup", "money", "fail", "win", "hood", "whoosh", "count", "go"]:
		streams[n] = load("res://data/sfx/%s.wav" % n)
	for i in 10:
		pool.append(_player(null))
	siren_p = _player(_loop("siren"))
	rain_p = _player(_loop("rain"))
	rain_p.volume_db = -10.0
	music_p = _player(null)
	music_p.volume_db = -5.0
	for n in ["radio1", "radio2", "radio3", "cine"]:
		streams[n] = _loop(n)

func _loop(name: String) -> AudioStreamOggVorbis:
	var s: AudioStreamOggVorbis = load("res://data/sfx/%s.ogg" % name)
	s.loop = true
	return s

func _engine_wave() -> AudioStreamWAV:
	var n := int(RATE * 0.5)
	var bytes := PackedByteArray()
	bytes.resize(n * 2)
	for i in n:
		var t := float(i) / RATE
		var v := (fposmod(t * 60.0, 1.0) - 0.5) * 0.5 + sin(TAU * 30.0 * t) * 0.35 + sin(TAU * 120.0 * t) * 0.12
		bytes.encode_s16(i * 2, int(clampf(v, -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = RATE
	s.data = bytes
	s.loop_mode = AudioStreamWAV.LOOP_FORWARD
	s.loop_end = n
	return s

func _player(s: AudioStream) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = s
	add_child(p)
	return p

func sfx(name: String, vol := 1.0) -> void:
	if not on or vol <= 0.03 or not streams.has(name):
		return
	next_player = (next_player + 1) % pool.size()
	var p: AudioStreamPlayer = pool[next_player]
	p.stream = streams[name]
	p.volume_db = linear_to_db(clampf(vol, 0.0, 1.0))
	p.play()

func drive(v: Vehicle) -> void:
	if v == null or v.dead or not on:
		if engine.playing:
			engine.stop()
		return
	if not engine.playing:
		engine.play()
	var k := clampf(absf(v.speed) / float(v.spec.max), 0.0, 1.0)
	var r := k * 4.6
	var rpm := r - floorf(r)     # tiếng sang số
	engine.pitch_scale = (1.5 if v.is_bike() else 0.9) + floorf(r) * 0.22 + rpm * 0.7 + v.throttle * 0.1
	engine.volume_db = -18.0 + k * 6.0 + v.throttle * 3.0

func siren(v: float) -> void:
	_siren = clampf(v, 0.0, 1.0)
	if _siren > 0.02 and on:
		siren_p.volume_db = linear_to_db(_siren * 0.35)
		if not siren_p.playing:
			siren_p.play()
	elif siren_p.playing:
		siren_p.stop()

func rain(v: bool) -> void:
	if v and not rain_p.playing:
		rain_p.play()
	elif not v:
		rain_p.stop()

func radio(n: int) -> String:
	station = posmod(n, STATIONS.size())
	return STATIONS[station]

func music(in_car: bool, cinema: bool) -> void:
	var want := "cine" if cinema else ("radio%d" % station if in_car and station > 0 else "")
	if not on:
		want = ""
	if want == _music:
		return
	_music = want
	if want == "":
		music_p.stop()
	else:
		music_p.stream = streams[want]
		music_p.play()

func crash(power: float) -> void:
	sfx("crash", clampf(power / 22.0, 0.1, 1.0))

func horn() -> void:
	sfx("horn")
