extends Node
## 《临安风云：山河与沧溟》程序化宋韵五声调式配乐与音效合成器（零外部音频文件依赖）
## 使用 Godot 4 AudioStreamGenerator 实时合成古筝/竹笛五声音阶背景音乐与点击/银币/战鼓/炮火音效

var muted: bool = false
var bgm_volume: float = 0.75
var sfx_volume: float = 0.85
var text_speed: float = 52.0
var bgm_mode: String = "palace" # "palace" | "city" | "world" | "battle"
var _bgm_player: AudioStreamPlayer
var _bgm_pb: AudioStreamGeneratorPlayback
var _sfx_player: AudioStreamPlayer
var _sfx_pb: AudioStreamGeneratorPlayback

var _sample_rate: float = 22050.0
var _bgm_phase: float = 0.0
var _bgm_note_t: float = 0.0
var _bgm_step: int = 0
var _bgm_freq: float = 261.63
var _sfx_queue: Array[Dictionary] = []

# 宫商角徵羽五声音阶（C4..G5）
const PENTA_PALACE := [261.63, 293.66, 329.63, 392.00, 440.00, 523.25, 440.00, 392.00, 329.63, 293.66, 392.00, 329.63]
const PENTA_CITY   := [329.63, 392.00, 440.00, 523.25, 587.33, 523.25, 440.00, 392.00, 440.00, 523.25, 392.00, 329.63]
const PENTA_WORLD  := [196.00, 220.00, 261.63, 293.66, 329.63, 392.00, 329.63, 293.66, 261.63, 220.00, 293.66, 261.63]
const PENTA_BATTLE := [146.83, 146.83, 220.00, 196.00, 146.83, 261.63, 220.00, 196.00]
const SETTINGS_PATH := "user://settings.cfg"

func _ready() -> void:
	_bgm_player = AudioStreamPlayer.new()
	var bgm_gen := AudioStreamGenerator.new()
	bgm_gen.mix_rate = _sample_rate
	bgm_gen.buffer_length = 0.25
	_bgm_player.stream = bgm_gen
	add_child(_bgm_player)
	_bgm_player.play()
	_bgm_pb = _bgm_player.get_stream_playback() as AudioStreamGeneratorPlayback

	_sfx_player = AudioStreamPlayer.new()
	var sfx_gen := AudioStreamGenerator.new()
	sfx_gen.mix_rate = _sample_rate
	sfx_gen.buffer_length = 0.25
	_sfx_player.stream = sfx_gen
	add_child(_sfx_player)
	_sfx_player.play()
	_sfx_pb = _sfx_player.get_stream_playback() as AudioStreamGeneratorPlayback

	load_settings()
	_apply_volumes()
	EventBus.sound_requested.connect(play_sfx)

func _apply_volumes() -> void:
	if _bgm_player == null or _sfx_player == null:
		return
	if muted or bgm_volume <= 0.01:
		_bgm_player.volume_db = -80.0
	else:
		_bgm_player.volume_db = linear_to_db(bgm_volume) - 14.0
	if muted or sfx_volume <= 0.01:
		_sfx_player.volume_db = -80.0
	else:
		_sfx_player.volume_db = linear_to_db(sfx_volume) - 8.0

func set_bgm_volume(v: float) -> void:
	bgm_volume = clampf(v, 0.0, 1.0)
	_apply_volumes()

func set_sfx_volume(v: float) -> void:
	sfx_volume = clampf(v, 0.0, 1.0)
	_apply_volumes()

func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "muted", muted)
	cfg.set_value("audio", "bgm_volume", bgm_volume)
	cfg.set_value("audio", "sfx_volume", sfx_volume)
	cfg.set_value("ui", "text_speed", text_speed)
	cfg.set_value("display", "fullscreen", DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)
	cfg.save(SETTINGS_PATH)

func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(SETTINGS_PATH) != OK:
		return
	muted = bool(cfg.get_value("audio", "muted", false))
	bgm_volume = clampf(float(cfg.get_value("audio", "bgm_volume", 0.75)), 0.0, 1.0)
	sfx_volume = clampf(float(cfg.get_value("audio", "sfx_volume", 0.85)), 0.0, 1.0)
	text_speed = clampf(float(cfg.get_value("ui", "text_speed", 52.0)), 20.0, 120.0)
	if bool(cfg.get_value("display", "fullscreen", false)):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)

func set_bgm_mode(mode: String) -> void:
	if bgm_mode != mode:
		bgm_mode = mode
		_bgm_step = 0
		_bgm_note_t = 0.0

func toggle_mute() -> bool:
	muted = not muted
	_apply_volumes()
	save_settings()
	return muted

func play_sfx(sfx_name: String) -> void:
	if muted:
		return
	match sfx_name:
		"click":
			_sfx_queue.append({"freq": 587.33, "dur": 0.07, "t": 0.0, "noise": false, "sweep": 120.0})
		"coin":
			_sfx_queue.append({"freq": 880.0, "dur": 0.09, "t": 0.0, "noise": false, "sweep": 320.0})
		"drum":
			_sfx_queue.append({"freq": 110.0, "dur": 0.22, "t": 0.0, "noise": true, "sweep": -55.0})
		"cannon":
			_sfx_queue.append({"freq": 85.0, "dur": 0.30, "t": 0.0, "noise": true, "sweep": -45.0})
		"fanfare":
			_sfx_queue.append({"freq": 523.25, "dur": 0.24, "t": 0.0, "noise": false, "sweep": 261.0})
		_:
			_sfx_queue.append({"freq": 440.0, "dur": 0.08, "t": 0.0, "noise": false, "sweep": 0.0})

func _process(_delta: float) -> void:
	if muted:
		return
	_fill_bgm()
	_fill_sfx()

func _fill_bgm() -> void:
	if _bgm_pb == null:
		return
	var frames := _bgm_pb.get_frames_available()
	if frames <= 0:
		return
	var notes: Array = PENTA_PALACE
	var note_dur := 0.85
	if bgm_mode == "city":
		notes = PENTA_CITY
		note_dur = 0.62
	elif bgm_mode == "world":
		notes = PENTA_WORLD
		note_dur = 0.95
	elif bgm_mode == "battle":
		notes = PENTA_BATTLE
		note_dur = 0.42

	var dt := 1.0 / _sample_rate
	for _i in frames:
		_bgm_note_t += dt
		if _bgm_note_t >= note_dur:
			_bgm_note_t -= note_dur
			_bgm_step = (_bgm_step + 1) % notes.size()
			_bgm_freq = float(notes[_bgm_step])
		# 模拟古筝拨弦包络（快速起音 + 指数衰减 + 泛音）
		var env := exp(-_bgm_note_t * (4.2 if bgm_mode == "battle" else 2.6)) * minf(1.0, _bgm_note_t * 60.0)
		_bgm_phase = fmod(_bgm_phase + _bgm_freq * dt, 1.0)
		var wave := sin(_bgm_phase * TAU) * 0.65 + sin(_bgm_phase * TAU * 2.0) * 0.22 + sin(_bgm_phase * TAU * 3.0) * 0.08
		var s := wave * env * 0.24
		_bgm_pb.push_frame(Vector2(s, s))

func _fill_sfx() -> void:
	if _sfx_pb == null:
		return
	var frames := _sfx_pb.get_frames_available()
	if frames <= 0:
		return
	var dt := 1.0 / _sample_rate
	for _i in frames:
		var sample := 0.0
		var idx := _sfx_queue.size() - 1
		while idx >= 0:
			var sfx: Dictionary = _sfx_queue[idx]
			var t: float = float(sfx["t"])
			var dur: float = float(sfx["dur"])
			if t >= dur:
				_sfx_queue.remove_at(idx)
			else:
				var frac := t / dur
				var env := (1.0 - frac) * (1.0 - frac)
				var f := maxf(30.0, float(sfx["freq"]) + float(sfx["sweep"]) * frac)
				var w := sin(t * f * TAU)
				if bool(sfx["noise"]):
					w = w * 0.55 + (randf() * 2.0 - 1.0) * 0.45
				sample += w * env * 0.38
				sfx["t"] = t + dt
			idx -= 1
		sample = clampf(sample, -0.85, 0.85)
		_sfx_pb.push_frame(Vector2(sample, sample))
