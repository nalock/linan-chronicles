extends Node
## 《临安风云：山河与沧溟》宋韵五声立体声配乐与多声道音效引擎
## 支持 5 首古筝/洞箫/编钟/战鼓多乐器无缝循环背景音乐（双轨淡入淡出切换）+ 12 种古风拟真音效（8 声道复音池）

const AUDIO_DIR := "res://assets/audio/"
const SETTINGS_PATH := "user://settings.cfg"

var muted: bool = false
var bgm_volume: float = 0.75
var sfx_volume: float = 0.85
var text_speed: float = 52.0
var bgm_mode: String = ""

var _bgm_players: Array[AudioStreamPlayer] = []
var _bgm_active_idx: int = 0
var _bgm_tween: Tween
var _sfx_pool: Array[AudioStreamPlayer] = []
var _sfx_cursor: int = 0
var _wav_cache: Dictionary = {}

func _ready() -> void:
	# 双轨 BGM 播放器（用于场景切换时 0.8s 平滑交叉淡入淡出）
	for i in 2:
		var p := AudioStreamPlayer.new()
		p.volume_db = -80.0
		add_child(p)
		_bgm_players.append(p)

	# 8 声道复音 SFX 池（点击/银两/盖印/战鼓/编钟同时触发互不打断）
	for i in 8:
		var sp := AudioStreamPlayer.new()
		add_child(sp)
		_sfx_pool.append(sp)

	load_settings()
	_apply_volumes()
	EventBus.sound_requested.connect(play_sfx)
	set_bgm_mode("palace")

func _load_wav(res_path: String, loop_enabled: bool = false) -> AudioStreamWAV:
	var cache_key := res_path + ("_L" if loop_enabled else "")
	if _wav_cache.has(cache_key):
		return _wav_cache[cache_key] as AudioStreamWAV

	var abs_p := ProjectSettings.globalize_path(res_path)
	var bytes := PackedByteArray()
	if FileAccess.file_exists(res_path):
		bytes = FileAccess.get_file_as_bytes(res_path)
	elif FileAccess.file_exists(abs_p):
		bytes = FileAccess.get_file_as_bytes(abs_p)
	if bytes.size() < 44:
		return null

	# 解析标准 PCM16 WAV 头，直接构造 AudioStreamWAV（免等待 .import 首次即响）
	var channels: int = bytes.decode_u16(22)
	var sample_rate: int = bytes.decode_u32(24)
	var bits: int = bytes.decode_u16(34)
	var offset: int = 12
	var data_offset: int = 44
	var data_size: int = bytes.size() - 44
	while offset + 8 <= bytes.size():
		var cid := bytes.slice(offset, offset + 4).get_string_from_ascii()
		var csz: int = bytes.decode_u32(offset + 4)
		if cid == "data":
			data_offset = offset + 8
			data_size = mini(csz, bytes.size() - data_offset)
			break
		offset += 8 + csz + (csz & 1)

	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS if bits == 16 else AudioStreamWAV.FORMAT_8_BITS
	wav.mix_rate = sample_rate
	wav.stereo = (channels == 2)
	wav.data = bytes.slice(data_offset, data_offset + data_size)
	if loop_enabled:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_begin = 0
		var bytes_per_frame: int = maxi(1, channels * (bits / 8))
		wav.loop_end = data_size / bytes_per_frame
	_wav_cache[cache_key] = wav
	return wav

func _target_bgm_db() -> float:
	if muted or bgm_volume <= 0.01:
		return -80.0
	return linear_to_db(bgm_volume) - 10.0

func _target_sfx_db() -> float:
	if muted or sfx_volume <= 0.01:
		return -80.0
	return linear_to_db(sfx_volume) - 4.0

func _apply_volumes() -> void:
	if _bgm_players.size() == 2:
		var cur_p: AudioStreamPlayer = _bgm_players[_bgm_active_idx]
		if cur_p.playing:
			cur_p.volume_db = _target_bgm_db()
		var idle_p: AudioStreamPlayer = _bgm_players[1 - _bgm_active_idx]
		idle_p.volume_db = -80.0
	for sp in _sfx_pool:
		sp.volume_db = _target_sfx_db()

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
	var mapped := mode
	if mapped not in ["palace", "court", "city", "world", "battle"]:
		mapped = "palace"
	if bgm_mode == mapped:
		return
	bgm_mode = mapped
	var wav := _load_wav(AUDIO_DIR + "bgm_%s.wav" % mapped, true)
	if wav == null or _bgm_players.size() < 2:
		return

	var old_p: AudioStreamPlayer = _bgm_players[_bgm_active_idx]
	_bgm_active_idx = 1 - _bgm_active_idx
	var new_p: AudioStreamPlayer = _bgm_players[_bgm_active_idx]
	new_p.stream = wav
	new_p.volume_db = -42.0 if not muted else -80.0
	new_p.play()

	if _bgm_tween != null and _bgm_tween.is_valid():
		_bgm_tween.kill()
	_bgm_tween = create_tween().set_parallel(true)
	_bgm_tween.tween_property(new_p, "volume_db", _target_bgm_db(), 0.85)
	if old_p.playing:
		_bgm_tween.tween_property(old_p, "volume_db", -50.0, 0.85)
		_bgm_tween.chain().tween_callback(func(): old_p.stop())

func toggle_mute() -> bool:
	muted = not muted
	_apply_volumes()
	save_settings()
	return muted

func play_sfx(sfx_name: String) -> void:
	if muted or sfx_volume <= 0.01 or _sfx_pool.is_empty():
		return
	var valid := ["click", "hover", "coin", "drum", "bell", "seal", "scroll", "fanfare", "cannon", "sword", "horn", "chime"]
	var key := sfx_name if sfx_name in valid else "click"
	var wav := _load_wav(AUDIO_DIR + "sfx_%s.wav" % key, false)
	if wav == null:
		return
	var sp: AudioStreamPlayer = _sfx_pool[_sfx_cursor]
	_sfx_cursor = (_sfx_cursor + 1) % _sfx_pool.size()
	sp.stream = wav
	sp.volume_db = _target_sfx_db()
	sp.pitch_scale = randf_range(0.96, 1.04) if key in ["click", "coin", "hover", "scroll"] else 1.0
	sp.play()
