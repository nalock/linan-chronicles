class_name PixelArtFactory
## 程序化像素精灵与 64×64 宋韵人物半身立绘生成器（零外部图片依赖，带缓存）

static var _portrait_cache: Dictionary = {}

static func make_character_texture(primary: Color, accent: Color, skin: Color = Color(0.95, 0.82, 0.7), hat_color: Color = Color(0.15, 0.12, 0.12)) -> ImageTexture:
	var img := Image.create_empty(16, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in range(2, 6):
		for x in range(5, 11):
			img.set_pixel(x, y, hat_color)
	img.set_pixel(7, 2, accent)
	img.set_pixel(8, 2, accent)
	for y in range(6, 11):
		for x in range(5, 11):
			img.set_pixel(x, y, skin)
	img.set_pixel(6, 8, Color(0.1, 0.1, 0.15))
	img.set_pixel(9, 8, Color(0.1, 0.1, 0.15))
	for y in range(11, 20):
		for x in range(4, 12):
			var c := accent if (x == 7 or x == 8) else primary
			img.set_pixel(x, y, c)
	for x in range(4, 12):
		img.set_pixel(x, 15, accent)
	for y in range(20, 23):
		for x in range(5, 7):
			img.set_pixel(x, y, Color(0.12, 0.1, 0.1))
		for x in range(9, 11):
			img.set_pixel(x, y, Color(0.12, 0.1, 0.1))
	return ImageTexture.create_from_image(img)

static func make_tile_texture(base_col: Color, detail_col: Color) -> ImageTexture:
	var img := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	for y in range(16):
		for x in range(16):
			var c := base_col
			if (x + y) % 4 == 0:
				c = c.lerp(detail_col, 0.25)
			if x == 0 or y == 0:
				c = c.darkened(0.12)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

static func _fill_rect(img: Image, x0: int, y0: int, w: int, h: int, col: Color) -> void:
	for y in range(maxi(0, y0), mini(img.get_height(), y0 + h)):
		for x in range(maxi(0, x0), mini(img.get_width(), x0 + w)):
			img.set_pixel(x, y, col)

static var _fullbody_cache: Dictionary = {}
static var _hd2d_char_cache: Dictionary = {}

static func make_hd2d_character_texture(key: String) -> Texture2D:
	if _hd2d_char_cache.has(key):
		return _hd2d_char_cache[key]
	var hd_path := "res://assets/characters_hd2d/named_%s.png" % key
	var tex: Texture2D = SongTheme.load_texture(hd_path)
	if tex != null:
		_hd2d_char_cache[key] = tex
		return tex
	return make_fullbody_texture(key)

static func make_fullbody_texture(key: String) -> Texture2D:
	if _fullbody_cache.has(key):
		return _fullbody_cache[key]
	var full_path := "res://assets/portraits_full/%s.png" % key
	var tex: Texture2D = SongTheme.load_texture(full_path)
	if tex != null:
		_fullbody_cache[key] = tex
		return tex
	return make_portrait_texture(key)

static func make_portrait_texture(key: String) -> Texture2D:
	if _portrait_cache.has(key):
		return _portrait_cache[key]

	var alias_map: Dictionary = {
		"emperor": "emperor",
		"incognito": "incognito",
		"xie": "xie",
		"meng": "meng",
		"yujie": "meng",
		"ding": "meng",
		"qin": "qin",
		"wen": "wen",
		"lu": "lu",
		"jia": "jia",
		"shi": "jia",
		"lin": "lin",
		"foreign": "lin",
		"liu": "liu",
		"su": "liu",
	}
	var mapped: String = str(alias_map.get(key, "wen"))
	var res_path := "res://assets/portraits/%s.png" % mapped
	var hd_tex: Texture2D = SongTheme.load_texture(res_path)
	if hd_tex != null:
		_portrait_cache[key] = hd_tex
		return hd_tex

	var presets: Dictionary = {
		"emperor": {"bg": Color(0.32, 0.13, 0.11), "bg2": Color(0.20, 0.08, 0.08), "robe": Color(0.92, 0.72, 0.18), "acc": Color(0.76, 0.16, 0.14), "hat": Color(0.14, 0.12, 0.12), "style": "crown", "beard": true, "female": false},
		"incognito": {"bg": Color(0.12, 0.25, 0.30), "bg2": Color(0.08, 0.16, 0.21), "robe": Color(0.24, 0.48, 0.54), "acc": Color(0.92, 0.90, 0.84), "hat": Color(0.18, 0.20, 0.24), "style": "scholar", "beard": false, "female": false},
		"meng": {"bg": Color(0.16, 0.22, 0.32), "bg2": Color(0.10, 0.14, 0.22), "robe": Color(0.58, 0.64, 0.72), "acc": Color(0.92, 0.74, 0.24), "hat": Color(0.34, 0.39, 0.46), "style": "helm", "beard": true, "female": false},
		"qin": {"bg": Color(0.12, 0.26, 0.26), "bg2": Color(0.08, 0.17, 0.18), "robe": Color(0.18, 0.38, 0.56), "acc": Color(0.92, 0.86, 0.68), "hat": Color(0.14, 0.14, 0.18), "style": "winged", "beard": true, "female": false},
		"wen": {"bg": Color(0.15, 0.24, 0.20), "bg2": Color(0.09, 0.16, 0.14), "robe": Color(0.86, 0.86, 0.82), "acc": Color(0.20, 0.44, 0.48), "hat": Color(0.14, 0.14, 0.18), "style": "winged", "beard": false, "female": false},
		"xie": {"bg": Color(0.36, 0.13, 0.19), "bg2": Color(0.22, 0.08, 0.12), "robe": Color(0.78, 0.18, 0.22), "acc": Color(0.96, 0.80, 0.28), "hat": Color(0.14, 0.12, 0.14), "style": "phoenix", "beard": false, "female": true},
		"jia": {"bg": Color(0.32, 0.14, 0.26), "bg2": Color(0.20, 0.09, 0.18), "robe": Color(0.82, 0.32, 0.46), "acc": Color(0.96, 0.82, 0.34), "hat": Color(0.15, 0.12, 0.16), "style": "hairpin", "beard": false, "female": true},
		"su": {"bg": Color(0.13, 0.28, 0.24), "bg2": Color(0.08, 0.18, 0.16), "robe": Color(0.40, 0.72, 0.62), "acc": Color(0.95, 0.88, 0.72), "hat": Color(0.15, 0.13, 0.15), "style": "hairpin", "beard": false, "female": true},
		"lin": {"bg": Color(0.10, 0.24, 0.36), "bg2": Color(0.06, 0.15, 0.24), "robe": Color(0.20, 0.52, 0.66), "acc": Color(0.90, 0.78, 0.44), "hat": Color(0.14, 0.14, 0.18), "style": "hairpin", "beard": false, "female": true},
		"liu": {"bg": Color(0.34, 0.16, 0.22), "bg2": Color(0.22, 0.10, 0.15), "robe": Color(0.88, 0.46, 0.58), "acc": Color(0.96, 0.82, 0.32), "hat": Color(0.16, 0.12, 0.16), "style": "hairpin", "beard": false, "female": true},
		"foreign": {"bg": Color(0.24, 0.14, 0.34), "bg2": Color(0.15, 0.09, 0.24), "robe": Color(0.48, 0.24, 0.66), "acc": Color(0.96, 0.80, 0.28), "hat": Color(0.88, 0.72, 0.24), "style": "phoenix", "beard": false, "female": true},
	}
	var p: Dictionary = presets.get(key, presets["qin"])
	var img := Image.create_empty(64, 64, false, Image.FORMAT_RGBA8)
	var bg: Color = p["bg"]
	var bg2: Color = p["bg2"]
	var robe: Color = p["robe"]
	var robe_d: Color = robe.darkened(0.24)
	var acc: Color = p["acc"]
	var hat: Color = p["hat"]
	var skin := Color(0.95, 0.82, 0.70)
	var skin_s := Color(0.84, 0.68, 0.56)
	var style := str(p["style"])
	var is_fem := bool(p["female"])
	var gold_frame := Color(0.86, 0.70, 0.32)

	# 渐变宋韵底色 + 暗纹回字金框
	for y in 64:
		var t := float(y) / 63.0
		var row_c := bg.lerp(bg2, t)
		for x in 64:
			var border := (x <= 1 or y <= 1 or x >= 62 or y >= 62)
			var inner_b := (x == 3 or y == 3 or x == 60 or y == 60)
			if border:
				img.set_pixel(x, y, gold_frame)
			elif inner_b:
				img.set_pixel(x, y, gold_frame.darkened(0.35))
			else:
				img.set_pixel(x, y, row_c)

	# 颈部与袍服双肩（带交领镶边与胸前纹饰）
	_fill_rect(img, 27, 38, 10, 6, skin_s)
	_fill_rect(img, 10, 42, 44, 20, robe)
	_fill_rect(img, 10, 42, 7, 20, robe_d)
	_fill_rect(img, 47, 42, 7, 20, robe_d)
	# 宋式交领与金襟
	for i in 12:
		_fill_rect(img, 20 + i, 42 + i, 3, 2, acc)
		_fill_rect(img, 41 - i, 42 + i, 3, 2, acc)
	_fill_rect(img, 28, 52, 8, 8, acc)

	# 脸庞与侧影立体明暗
	_fill_rect(img, 21, 18, 22, 22, skin)
	_fill_rect(img, 21, 18, 3, 22, skin_s)
	_fill_rect(img, 40, 20, 3, 20, skin_s)
	_fill_rect(img, 23, 38, 18, 3, skin_s)
	# 耳朵
	_fill_rect(img, 19, 26, 2, 6, skin_s)
	_fill_rect(img, 43, 26, 2, 6, skin_s)

	# 眉、眼（带高光）、腮红、唇
	_fill_rect(img, 24, 24, 5, 1, Color(0.16, 0.14, 0.15))
	_fill_rect(img, 35, 24, 5, 1, Color(0.16, 0.14, 0.15))
	_fill_rect(img, 25, 27, 4, 3, Color(0.10, 0.10, 0.14))
	_fill_rect(img, 35, 27, 4, 3, Color(0.10, 0.10, 0.14))
	img.set_pixel(26, 27, Color(0.95, 0.96, 1.0))
	img.set_pixel(36, 27, Color(0.95, 0.96, 1.0))
	if is_fem:
		_fill_rect(img, 23, 31, 4, 2, Color(0.94, 0.64, 0.64))
		_fill_rect(img, 37, 31, 4, 2, Color(0.94, 0.64, 0.64))
		_fill_rect(img, 29, 34, 6, 2, Color(0.84, 0.24, 0.28))
	else:
		_fill_rect(img, 29, 34, 6, 2, Color(0.72, 0.42, 0.38))
	if bool(p["beard"]):
		_fill_rect(img, 26, 36, 12, 3, Color(0.18, 0.16, 0.16))
		_fill_rect(img, 28, 39, 8, 4, Color(0.16, 0.14, 0.14))

	# 冠帽 / 发髻 / 展脚幞头 / 凤冠 / 战盔
	_fill_rect(img, 20, 10, 24, 10, hat)
	_fill_rect(img, 19, 16, 3, 10, hat)
	_fill_rect(img, 42, 16, 3, 10, hat)
	if style == "crown" or style == "winged":
		_fill_rect(img, 5, 13, 54, 3, acc if style == "crown" else hat)
		_fill_rect(img, 24, 7, 16, 4, acc if style == "crown" else hat)
	if style == "helm":
		_fill_rect(img, 18, 12, 28, 8, hat)
		_fill_rect(img, 29, 5, 6, 8, acc)
		_fill_rect(img, 17, 18, 4, 14, hat.darkened(0.2))
		_fill_rect(img, 43, 18, 4, 14, hat.darkened(0.2))
	if style == "phoenix":
		_fill_rect(img, 22, 6, 20, 5, acc)
		_fill_rect(img, 28, 4, 8, 3, Color(0.95, 0.24, 0.24))
		_fill_rect(img, 17, 18, 4, 22, hat)
		_fill_rect(img, 43, 18, 4, 22, hat)
		_fill_rect(img, 16, 15, 3, 3, acc)
		_fill_rect(img, 45, 15, 3, 3, acc)
	elif style == "hairpin":
		_fill_rect(img, 24, 7, 16, 4, hat)
		_fill_rect(img, 17, 18, 4, 22, hat)
		_fill_rect(img, 43, 18, 4, 22, hat)
		_fill_rect(img, 15, 12, 34, 2, acc)

	var tex := ImageTexture.create_from_image(img)
	_portrait_cache[key] = tex
	return tex
