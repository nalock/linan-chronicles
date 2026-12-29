extends Control
## 《临安风云：山河与沧溟》垂拱殿 2.5D 动态光影与氛围特效层
## 实时 60fps 绘制：铜鹤香炉袅袅青烟、窗格丁达尔流动晨光、浮尘金斑、宫灯烛火呼吸暖晕、四时段光影色调

var _time: float = 0.0
var _smoke_puffs: Array[Dictionary] = []
var _dust_motes: Array[Dictionary] = []
var _parallax_offset: Vector2 = Vector2.ZERO

# 垂拱殿 4 尊铜鹤香炉炉口归一化坐标
const CENSERS: Array[Vector2] = [
	Vector2(0.222, 0.555),
	Vector2(0.778, 0.555),
	Vector2(0.352, 0.515),
	Vector2(0.648, 0.515),
]

# 垂拱殿宫灯与落地灯归一化坐标
const LANTERNS: Array[Vector2] = [
	Vector2(0.140, 0.340),
	Vector2(0.268, 0.382),
	Vector2(0.732, 0.382),
	Vector2(0.860, 0.340),
	Vector2(0.146, 0.538),
	Vector2(0.854, 0.538),
]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_init_particles()

func set_parallax(offset: Vector2) -> void:
	_parallax_offset = offset

func _init_particles() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 123401
	_smoke_puffs.clear()
	for ci in CENSERS.size():
		for k in range(10):
			_smoke_puffs.append({
				"censer": ci,
				"age": float(k) / 10.0,
				"speed": rng.randf_range(0.16, 0.24),
				"drift": rng.randf_range(-14.0, 14.0),
				"phase": rng.randf_range(0.0, TAU),
				"base_r": rng.randf_range(6.0, 11.0),
			})
	_dust_motes.clear()
	for _i in range(42):
		_dust_motes.append({
			"x": rng.randf_range(0.15, 0.92),
			"y": rng.randf_range(0.18, 0.84),
			"vx": rng.randf_range(-0.008, -0.002),
			"vy": rng.randf_range(-0.006, 0.004),
			"r": rng.randf_range(1.2, 2.8),
			"phase": rng.randf_range(0.0, TAU),
		})

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	for p in _smoke_puffs:
		p["age"] = fmod(float(p["age"]) + delta * float(p["speed"]), 1.0)
	for m in _dust_motes:
		m["x"] = fmod(float(m["x"]) + delta * float(m["vx"]) + 1.0, 1.0)
		m["y"] = fmod(float(m["y"]) + delta * float(m["vy"]) + 1.0, 1.0)
	queue_redraw()

func _draw() -> void:
	var sz := size
	if sz.x < 10.0 or sz.y < 10.0:
		return

	# 1. 四时段全局氛围色调叠加（卯时金晨 / 午时清朗 / 酉时夕照 / 亥时烛夜）
	var slot: int = GameState.time_slot
	if slot == 0:
		draw_rect(Rect2(Vector2.ZERO, sz), Color(1.0, 0.88, 0.65, 0.05))
	elif slot == 2:
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.95, 0.56, 0.28, 0.09))
	elif slot == 3:
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.08, 0.14, 0.28, 0.22))

	# 2. 右侧高窗射入的流动丁达尔晨光光束（夜朝亥时自动减弱）
	var ray_strength := 0.10 if slot == 0 else (0.07 if slot == 1 else (0.08 if slot == 2 else 0.02))
	var ray_col := Color(1.0, 0.84, 0.50) if slot == 2 else Color(1.0, 0.94, 0.72)
	for ri in range(4):
		var sway := sin(_time * 0.45 + float(ri) * 1.3) * 16.0
		var pulse := 0.78 + 0.22 * sin(_time * 0.75 + float(ri) * 1.9)
		var rx0 := sz.x * (0.76 + float(ri) * 0.055) + _parallax_offset.x * 0.6
		var ry0 := sz.y * (0.28 + float(ri) * 0.04) + _parallax_offset.y * 0.6
		var bx0 := sz.x * (0.44 + float(ri) * 0.075) + sway + _parallax_offset.x * 0.9
		var by0 := sz.y * (0.72 + float(ri) * 0.03) + _parallax_offset.y * 0.9
		var w_top := 18.0 + float(ri) * 5.0
		var w_bot := 64.0 + float(ri) * 14.0
		var pts := PackedVector2Array([
			Vector2(rx0, ry0),
			Vector2(rx0 + w_top, ry0 + 18.0),
			Vector2(bx0 + w_bot, by0 + 28.0),
			Vector2(bx0, by0),
		])
		draw_colored_polygon(pts, Color(ray_col.r, ray_col.g, ray_col.b, ray_strength * pulse))

	# 3. 宫灯烛火呼吸暖晕
	var lantern_boost := 1.45 if slot == 3 else 1.0
	for li in LANTERNS.size():
		var lp := Vector2(LANTERNS[li].x * sz.x, LANTERNS[li].y * sz.y) + _parallax_offset * 0.85
		var flicker := 0.86 + 0.14 * sin(_time * 3.1 + float(li) * 2.1) + 0.06 * sin(_time * 7.3 + float(li))
		var base_a := 0.13 * lantern_boost * flicker
		draw_circle(lp, 44.0 * flicker, Color(1.0, 0.78, 0.34, base_a * 0.38))
		draw_circle(lp, 24.0 * flicker, Color(1.0, 0.86, 0.48, base_a * 0.65))
		draw_circle(lp, 10.0 * flicker, Color(1.0, 0.96, 0.78, base_a))

	# 4. 四尊铜鹤香炉袅袅青烟
	for p in _smoke_puffs:
		var ci: int = int(p["censer"])
		var age: float = float(p["age"])
		var origin := Vector2(CENSERS[ci].x * sz.x, CENSERS[ci].y * sz.y) + _parallax_offset * 0.95
		var rise := age * 115.0
		var curl := sin(_time * 1.4 + age * 5.2 + float(p["phase"])) * (6.0 + age * 18.0) + float(p["drift"]) * age
		var pos := origin + Vector2(curl, -rise)
		var rad := float(p["base_r"]) * (0.65 + age * 2.4)
		var alpha := sin(age * PI) * 0.24
		draw_circle(pos, rad, Color(0.92, 0.91, 0.86, alpha))

	# 5. 光束中的金色微尘浮斑
	for m in _dust_motes:
		var mx := float(m["x"]) * sz.x + _parallax_offset.x * 1.15
		var my := float(m["y"]) * sz.y + _parallax_offset.y * 1.15
		var tw := 0.35 + 0.65 * (0.5 + 0.5 * sin(_time * 2.2 + float(m["phase"])))
		draw_circle(Vector2(mx, my), float(m["r"]), Color(1.0, 0.94, 0.72, 0.38 * tw))
