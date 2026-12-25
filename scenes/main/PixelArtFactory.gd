class_name PixelArtFactory
## 程序化像素精灵生成器：保证 Godot 4 原型零外部资源依赖，开箱即呈现精致像素人物与宋风材质

static func make_character_texture(primary: Color, accent: Color, skin: Color = Color(0.95, 0.82, 0.7), hat_color: Color = Color(0.15, 0.12, 0.12)) -> ImageTexture:
	var img := Image.create(16, 24, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	# 乌纱/皇冠/发髻
	for y in range(2, 6):
		for x in range(5, 11):
			img.set_pixel(x, y, hat_color)
	# 金冠饰
	img.set_pixel(7, 2, accent)
	img.set_pixel(8, 2, accent)
	# 头部脸庞
	for y in range(6, 11):
		for x in range(5, 11):
			img.set_pixel(x, y, skin)
	# 眼睛
	img.set_pixel(6, 8, Color(0.1, 0.1, 0.15))
	img.set_pixel(9, 8, Color(0.1, 0.1, 0.15))
	# 袍服躯干
	for y in range(11, 20):
		for x in range(4, 12):
			var c := primary
			if x == 7 or x == 8:
				c = accent
			img.set_pixel(x, y, c)
	# 玉带
	for x in range(4, 12):
		img.set_pixel(x, 15, accent)
	# 官靴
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
