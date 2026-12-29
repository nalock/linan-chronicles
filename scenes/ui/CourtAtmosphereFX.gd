extends Control
## 《临安风云：山河与沧溟》垂拱殿 2.5D 动态光影与氛围特效层
## 使用高斯柔化渐变贴图绘制：铜鹤香炉轻烟、流动丁达尔晨光、宫灯暖晕、浮尘金斑与四时段光影

var _time: float = 0.0
var _smoke_puffs: Array[Dictionary] = []
var _dust_motes: Array[Dictionary] = []
var _parallax_offset: Vector2 = Vector2.ZERO

var _soft_smoke_tex: ImageTexture
var _soft_glow_tex: ImageTexture

# 仅对齐画面中最清晰的两尊近景铜鹤香炉炉口
const CENSERS: Array[Vector2] = [
	Vector2(0.220, 0.545),
	Vector2(0.780, 0.545),
]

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
	_soft_smoke_tex = _make_radial_tex(64, Color(0.95, 0.93, 0.88, 1.0), 3.6)
	_soft_glow_tex = _make_radial_tex(64, Color(1.0, 0.82, 0.40, 1.0), 3.0)
	_init_particles()

func _make_radial_tex(sz: int, tint: Color, falloff: float) -> ImageTexture:
	var img := Image.create_empty(sz, sz, false, Image.FORMAT_RGBA8)
	var half := float(sz) * 0.5
	for y in sz:
		for x in sz:
			var dx := (float(x) + 0.5 - half) / half
			var dy := (float(y) + 0.5 - half) / half
			var r2 := dx * dx + dy * dy
			var a := exp(-r2 * falloff) * maxf(0.0, 1.0 - r2)
			img.set_pixel(x, y, Color(tint.r, tint.g, tint.b, clampf(a, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)

func set_parallax(offset: Vector2) -> void:
	_parallax_offset = offset

func _init_particles() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 123401
	_smoke_puffs.clear()
	for ci in CENSERS.size():
		for k in range(14):
			_smoke_puffs.append({
				"censer": ci,
				"age": float(k) / 14.0,
				"speed": rng.randf_range(0.11, 0.16),
				"drift": rng.randf_range(-10.0, 10.0),
				"phase": rng.randf_range(0.0, TAU),
				"base_r": rng.randf_range(12.0, 20.0),
			})
	_dust_motes.clear()
	for _i in range(36):
		_dust_motes.append({
			"x": rng.randf_range(0.20, 0.88),
			"y": rng.randf_range(0.20, 0.82),
			"vx": rng.randf_range(-0.006, -0.002),
			"vy": rng.randf_range(-0.005, 0.003),
			"r": rng.randf_range(1.2, 2.4),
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

	# 1. 四时段全局氛围色调
	var slot: int = GameState.time_slot
	if slot == 0:
		draw_rect(Rect2(Vector2.ZERO, sz), Color(1.0, 0.90, 0.68, 0.04))
	elif slot == 2:
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.95, 0.56, 0.28, 0.08))
	elif slot == 3:
		draw_rect(Rect2(Vector2.ZERO, sz), Color(0.08, 0.14, 0.28, 0.22))

	# 2. 右侧窗格流动丁达尔晨光（柔和低透明）
	var ray_strength := 0.075 if slot == 0 else (0.055 if slot == 1 else (0.065 if slot == 2 else 0.018))
	var ray_col := Color(1.0, 0.84, 0.50) if slot == 2 else Color(1.0, 0.94, 0.72)
	for ri in range(3):
		var sway := sin(_time * 0.42 + float(ri) * 1.4) * 14.0
		var pulse := 0.80 + 0.20 * sin(_time * 0.70 + float(ri) * 2.0)
		var rx0 := sz.x * (0.78 + float(ri) * 0.055) + _parallax_offset.x * 0.6
		var ry0 := sz.y * (0.28 + float(ri) * 0.045) + _parallax_offset.y * 0.6
		var bx0 := sz.x * (0.46 + float(ri) * 0.08) + sway + _parallax_offset.x * 0.9
		var by0 := sz.y * (0.74 + float(ri) * 0.03) + _parallax_offset.y * 0.9
		var pts := PackedVector2Array([
			Vector2(rx0, ry0),
			Vector2(rx0 + 22.0, ry0 + 18.0),
			Vector2(bx0 + 78.0, by0 + 24.0),
			Vector2(bx0, by0),
		])
		draw_colored_polygon(pts, Color(ray_col.r, ray_col.g, ray_col.b, ray_strength * pulse))

	# 3. 宫灯柔和暖晕（高斯羽化贴图，无硬圆边）
	if _soft_glow_tex != null:
		var lantern_boost := 1.45 if slot == 3 else 1.0
		for li in LANTERNS.size():
			var lp := Vector2(LANTERNS[li].x * sz.x, LANTERNS[li].y * sz.y) + _parallax_offset * 0.85
			var flicker := 0.88 + 0.12 * sin(_time * 2.8 + float(li) * 2.1)
			var rad := 56.0 * flicker
			draw_texture_rect(_soft_glow_tex, Rect2(lp - Vector2(rad, rad), Vector2(rad * 2.0, rad * 2.0)), false, Color(1.0, 0.85, 0.45, 0.28 * lantern_boost * flicker))

	# 4. 铜鹤香炉柔羽轻烟（高斯柔化薄雾，袅袅升腾，绝无圆球泡泡感）
	if _soft_smoke_tex != null:
		for p in _smoke_puffs:
			var ci: int = int(p["censer"])
			var age: float = float(p["age"])
			var origin := Vector2(CENSERS[ci].x * sz.x, CENSERS[ci].y * sz.y) + _parallax_offset * 0.95
			var rise := age * 125.0
			var curl := sin(_time * 1.15 + age * 4.6 + float(p["phase"])) * (5.0 + age * 14.0) + float(p["drift"]) * age
			var pos := origin + Vector2(curl, -rise)
			var rw := float(p["base_r"]) * (0.75 + age * 2.1)
			var rh := rw * 1.35
			var alpha := sin(age * PI) * 0.11
			draw_texture_rect(_soft_smoke_tex, Rect2(pos - Vector2(rw, rh), Vector2(rw * 2.0, rh * 2.0)), false, Color(0.95, 0.94, 0.90, alpha))

	# 5. 金色浮尘微光
	for m in _dust_motes:
		var mx := float(m["x"]) * sz.x + _parallax_offset.x * 1.15
		var my := float(m["y"]) * sz.y + _parallax_offset.y * 1.15
		var tw := 0.30 + 0.70 * (0.5 + 0.5 * sin(_time * 2.0 + float(m["phase"])))
		draw_circle(Vector2(mx, my), float(m["r"]), Color(1.0, 0.95, 0.76, 0.32 * tw))
