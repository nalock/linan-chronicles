class_name PixelArtFactory
## 程序化像素精灵与 32×32 宋韵人物半身像生成器（零外部图片依赖，带缓存）

static var _portrait_cache: Dictionary = {}

static func make_character_texture(primary: Color, accent: Color, skin: Color = Color(0.95, 0.82, 0.7), hat_color: Color = Color(0.15, 0.12, 0.12)) -> ImageTexture:
	var img := Image.create(16, 24, false, Image.FORMAT_RGBA8)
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
	var img := Image.create(16, 16, false, Image.FORMAT_RGBA8)
	for y in range(16):
		for x in range(16):
			var c := base_col
			if (x + y) % 4 == 0:
				c = c.lerp(detail_col, 0.25)
			if x == 0 or y == 0:
				c = c.darkened(0.12)
			img.set_pixel(x, y, c)
	return ImageTexture.create_from_image(img)

static func make_portrait_texture(key: String) -> ImageTexture:
	if _portrait_cache.has(key):
		return _portrait_cache[key]

	var presets: Dictionary = {
		"emperor": {"bg": Color(0.28, 0.12, 0.10), "robe": Color(0.92, 0.72, 0.16), "acc": Color(0.78, 0.18, 0.16), "hat": Color(0.14, 0.12, 0.12), "style": "crown", "beard": true},
		"incognito": {"bg": Color(0.12, 0.24, 0.28), "robe": Color(0.24, 0.48, 0.54), "acc": Color(0.90, 0.88, 0.82), "hat": Color(0.18, 0.20, 0.24), "style": "scholar", "beard": false},
		"meng": {"bg": Color(0.16, 0.22, 0.30), "robe": Color(0.62, 0.68, 0.74), "acc": Color(0.92, 0.74, 0.24), "hat": Color(0.38, 0.42, 0.48), "style": "helm", "beard": true},
		"qin": {"bg": Color(0.12, 0.26, 0.26), "robe": Color(0.18, 0.38, 0.56), "acc": Color(0.90, 0.86, 0.70), "hat": Color(0.14, 0.14, 0.18), "style": "winged", "beard": true},
		"wen": {"bg": Color(0.16, 0.24, 0.20), "robe": Color(0.86, 0.86, 0.82), "acc": Color(0.20, 0.42, 0.46), "hat": Color(0.14, 0.14, 0.18), "style": "winged", "beard": false},
		"xie": {"bg": Color(0.32, 0.12, 0.18), "robe": Color(0.76, 0.18, 0.22), "acc": Color(0.96, 0.78, 0.26), "hat": Color(0.14, 0.12, 0.14), "style": "phoenix", "beard": false},
		"jia": {"bg": Color(0.30, 0.14, 0.24), "robe": Color(0.82, 0.32, 0.46), "acc": Color(0.96, 0.82, 0.34), "hat": Color(0.16, 0.12, 0.16), "style": "hairpin", "beard": false},
		"su": {"bg": Color(0.14, 0.26, 0.22), "robe": Color(0.42, 0.72, 0.62), "acc": Color(0.94, 0.86, 0.70), "hat": Color(0.16, 0.14, 0.16), "style": "hairpin", "beard": false},
		"lin": {"bg": Color(0.10, 0.24, 0.34), "robe": Color(0.20, 0.52, 0.64), "acc": Color(0.88, 0.78, 0.46), "hat": Color(0.14, 0.14, 0.18), "style": "hairpin", "beard": false},
		"liu": {"bg": Color(0.32, 0.16, 0.22), "robe": Color(0.88, 0.48, 0.60), "acc": Color(0.96, 0.82, 0.32), "hat": Color(0.16, 0.12, 0.16), "style": "hairpin", "beard": false},
		"foreign": {"bg": Color(0.22, 0.14, 0.32), "robe": Color(0.46, 0.24, 0.64), "acc": Color(0.96, 0.80, 0.28), "hat": Color(0.88, 0.72, 0.24), "style": "phoenix", "beard": false},
	}
	var p: Dictionary = presets.get(key, presets["qin"])
	var img := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	var bg: Color = p["bg"]
	var robe: Color = p["robe"]
	var acc: Color = p["acc"]
	var hat: Color = p["hat"]
	var skin := Color(0.94, 0.80, 0.68)
	var style := str(p["style"])

	for y in 32:
		for x in 32:
			var is_border := (x == 0 or y == 0 or x == 31 or y == 31)
			img.set_pixel(x, y, Color(0.86, 0.70, 0.30) if is_border else bg)
	# 袍服肩部与胸襟
	for y in range(21, 31):
		for x in range(6, 26):
			var c := acc if (x == 15 or x == 16 or y == 22) else robe
			img.set_pixel(x, y, c)
	# 头部脸庞
	for y in range(10, 21):
		for x in range(11, 21):
			img.set_pixel(x, y, skin)
	# 眉眼与唇
	img.set_pixel(13, 14, Color(0.12, 0.12, 0.16)); img.set_pixel(18, 14, Color(0.12, 0.12, 0.16))
	img.set_pixel(15, 18, Color(0.76, 0.36, 0.34)); img.set_pixel(16, 18, Color(0.76, 0.36, 0.34))
	if bool(p["beard"]):
		for x in range(13, 19):
			img.set_pixel(x, 19, Color(0.18, 0.16, 0.16))
			img.set_pixel(x, 20, Color(0.18, 0.16, 0.16))
	# 冠帽与发髻
	for y in range(5, 11):
		for x in range(10, 22):
			img.set_pixel(x, y, hat)
	if style == "crown" or style == "winged":
		for x in range(3, 29):
			img.set_pixel(x, 7, acc if style == "crown" else hat)
	if style == "crown" or style == "phoenix":
		for x in range(12, 20):
			img.set_pixel(x, 5, acc)
		img.set_pixel(15, 4, acc); img.set_pixel(16, 4, acc)
	if style == "hairpin" or style == "phoenix":
		for y in range(11, 18):
			img.set_pixel(10, y, hat); img.set_pixel(21, y, hat)
		img.set_pixel(9, 7, acc); img.set_pixel(22, 7, acc)

	var tex := ImageTexture.create_from_image(img)
	_portrait_cache[key] = tex
	return tex
