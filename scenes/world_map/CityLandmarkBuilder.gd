class_name CityLandmarkBuilder
extends RefCounted
## 《临安风云：山河与沧溟》24 座精雕历史名城 3D 特色建筑 + 8 大文明重镇程序化网格生成器（Godot 4）
## 与网页版 city_landmarks_showcase.html / world_map_3d_demo.html 几何构造 100% 同源，
## 每座城池合并为单个多材质 ArrayMesh（普通/琉璃瓦/水体/鎏金/暖金发光），78 城同屏稳定 60 FPS。

const M_PLAIN := 0
const M_BRICK := 1
const M_ROOF  := 2
const M_WATER := 3
const M_GOLD  := 4
const M_GLOW  := 5
const M_GROUND := 6
const M_CLOTH := 7

# 5 个 Godot 材质桶索引
const BUCKET_OPAQUE := 0
const BUCKET_ROOF   := 1
const BUCKET_WATER  := 2
const BUCKET_GOLD   := 3
const BUCKET_GLOW   := 4

const P := {
	"SONG_W":   Color(0.54, 0.59, 0.65),
	"SONG_WL":  Color(0.69, 0.73, 0.78),
	"SONG_R":   Color(0.16, 0.29, 0.40),
	"VERM":     Color(0.78, 0.21, 0.18),
	"VERM_D":   Color(0.50, 0.13, 0.12),
	"GOLD":     Color(0.98, 0.80, 0.28),
	"GLOW":     Color(1.00, 0.90, 0.45),
	"WHITE":    Color(0.95, 0.93, 0.88),
	"MARBLE":   Color(0.90, 0.89, 0.86),
	"DARK":     Color(0.11, 0.13, 0.17),
	"STONE":    Color(0.54, 0.55, 0.58),
	"STONE_L":  Color(0.77, 0.76, 0.72),
	"JP_R":     Color(0.14, 0.19, 0.26),
	"SAKURA":   Color(0.97, 0.60, 0.72),
	"SAKURA_L": Color(1.00, 0.80, 0.87),
	"WOOD":     Color(0.54, 0.37, 0.22),
	"WOOD_D":   Color(0.34, 0.22, 0.13),
	"YURT":     Color(0.94, 0.90, 0.79),
	"CRIM":     Color(0.82, 0.18, 0.18),
	"SAND":     Color(0.86, 0.75, 0.54),
	"SAND_D":   Color(0.69, 0.57, 0.39),
	"TURQ":     Color(0.13, 0.64, 0.62),
	"TURQ_L":   Color(0.28, 0.80, 0.78),
	"BLUE_T":   Color(0.12, 0.40, 0.74),
	"RED_ST":   Color(0.76, 0.37, 0.24),
	"IRON_P":   Color(0.50, 0.23, 0.16),
	"ANGKOR":   Color(0.66, 0.60, 0.48),
	"CORAL":    Color(0.91, 0.88, 0.80),
	"EURO_B":   Color(0.20, 0.34, 0.62),
	"WATER":    Color(0.13, 0.47, 0.63),
	"WATER_L":  Color(0.22, 0.64, 0.76),
	"GRASS":    Color(0.44, 0.60, 0.29),
	"LEAF":     Color(0.16, 0.44, 0.22),
	"LEAF_L":   Color(0.26, 0.60, 0.28),
	"SAIL":     Color(0.97, 0.94, 0.84),
	"BRONZE":   Color(0.28, 0.52, 0.46),
	"SNOW":     Color(0.92, 0.95, 0.99),
	"SILVER":   Color(0.84, 0.88, 0.92),
	"TIBET_R":  Color(0.60, 0.16, 0.16),
	"EARTH":    Color(0.42, 0.34, 0.24),
	"CLIFF":    Color(0.44, 0.42, 0.40),
	"TEAL_C":   Color(0.24, 0.66, 0.62),
}

const BESPOKE_BASE := {
	"linan": "jiangnan", "quanzhou": "coast", "xiangyang": "river", "diaoyucheng": "cliff",
	"jiankang": "river", "chengdu": "plain", "suzhou": "jiangnan", "bianjing": "river",
	"yanjing": "plain", "changan": "plain", "karakorum": "steppe", "samarkand": "desert",
	"kamakura": "coast", "lhasa": "snow", "dali": "cliff", "kaesong": "plain",
	"angkor": "jungle", "malacca": "coast", "majapahit": "coast", "delhi": "plain",
	"ceylon": "coast", "baghdad": "river", "cairo": "desert",
	"constantinople": "coast", "venice": "lagoon",
}

const LANDMARK_NAMES := {
	"linan": "凤凰山三重飞檐大内 + 雷峰塔 + 断桥画舫 + 十里御街牌坊市集",
	"quanzhou": "开元寺东西双八角石塔 + 闽南红砖番坊 + 市舶司福船坞",
	"xiangyang": "汉水双子铁壁重瓮城 + 马面敌楼 + 烈焰烽燧 + 跨江浮桥",
	"diaoyucheng": "双层绝壁盘山石城 + 护国寺帅台 + 一字城墙水军码头",
	"jiankang": "六朝石头雄城 + 三层曲面阅江楼 + 长江水师楼船阵",
	"chengdu": "锦官蜀绣城 + 四层翠瓦望江崇丽阁 + 翠竹灌渠",
	"suzhou": "虎丘七层云岩砖塔 + 粉墙黛瓦水巷染坊 + 双石拱桥",
	"bianjing": "开宝寺七层琉璃铁塔 + 宣德门五凤阙楼 + 虹桥市集",
	"yanjing": "妙应寺洁白藏式大白塔 + 幽燕双层鼓楼 + 马面砖城",
	"changan": "七层方形大雁塔 + 汉唐四方城垣 + 丝路西市商棚",
	"karakorum": "万安宫绿瓦大殿 + 大汗鎏金金帐 + 传世银树酒泉 + 穹庐营",
	"samarkand": "雷吉斯坦三面蓝瓷伊万拱门 + 棱纹孔雀蓝穹顶 + 丝路巴扎",
	"kamakura": "石垣五重天守阁 + 露天青铜大佛 + 三重朱红鸟居樱林",
	"lhasa": "雪域红山百窗红白宫堡 + 三重鎏金歇山金顶 + 经幡白塔",
	"dali": "崇圣寺品字形洁白三塔 + 苍山白族合院与洱海牌坊",
	"kaesong": "满月台宏伟花岗岩御阶 + 高丽青瓷瓦重檐大殿",
	"angkor": "吴哥窟三层须弥回廊 + 五座玉米状莲花金塔 + 护城圣池",
	"malacca": "婆罗浮屠十六钟形佛龛大塔 + 海峡双炮堡 + 香料帆船港",
	"majapahit": "满者伯夷婆罗浮屠大塔群 + 南洋香料商港",
	"delhi": "五层红砂岩顾特卜高塔 + 红堡拱廊宫城 + 白大理石穹顶",
	"ceylon": "雪白佛牙大舍利塔 + 四门圣台 + 发光导航灯塔",
	"baghdad": "双层同心圆和平城 + 智慧宫黄金浑天仪观星台",
	"cairo": "吉萨三大金字塔 + 3D 狮身人面像 + 萨拉丁山崖城堡",
	"constantinople": "圣索菲亚巨型中央扁穹顶 + 狄奥多西三重红白砖墙",
	"venice": "圣马可红砖金尖钟楼 + 五穹顶大教堂 + 里亚托石桥大运河",
}

var _sts: Array[SurfaceTool] = []
var _counts: Array[int] = [0, 0, 0, 0, 0]

static func is_bespoke(city_id: String) -> bool:
	return BESPOKE_BASE.has(city_id)

static func get_landmark_title(city_id: String) -> String:
	return LANDMARK_NAMES.get(city_id, "")

static func create_shared_materials() -> Array[StandardMaterial3D]:
	var arr: Array[StandardMaterial3D] = []
	# 0: Opaque stone/brick/wood/foliage
	var m_op := StandardMaterial3D.new()
	m_op.vertex_color_use_as_albedo = true
	m_op.roughness = 0.78
	m_op.metallic = 0.04
	m_op.cull_mode = BaseMaterial3D.CULL_DISABLED
	arr.append(m_op)
	# 1: Glazed Roof tiles
	var m_rf := StandardMaterial3D.new()
	m_rf.vertex_color_use_as_albedo = true
	m_rf.roughness = 0.42
	m_rf.metallic = 0.16
	m_rf.cull_mode = BaseMaterial3D.CULL_DISABLED
	arr.append(m_rf)
	# 2: Water / Canal / Harbor
	var m_wt := StandardMaterial3D.new()
	m_wt.vertex_color_use_as_albedo = true
	m_wt.roughness = 0.14
	m_wt.metallic = 0.25
	m_wt.cull_mode = BaseMaterial3D.CULL_DISABLED
	arr.append(m_wt)
	# 3: Metallic Gold / Bronze
	var m_gd := StandardMaterial3D.new()
	m_gd.vertex_color_use_as_albedo = true
	m_gd.roughness = 0.24
	m_gd.metallic = 0.82
	m_gd.cull_mode = BaseMaterial3D.CULL_DISABLED
	arr.append(m_gd)
	# 4: Glowing Lanterns / Palace Windows / Beacons
	var m_gl := StandardMaterial3D.new()
	m_gl.vertex_color_use_as_albedo = true
	m_gl.roughness = 0.30
	m_gl.metallic = 0.0
	m_gl.emission_enabled = true
	m_gl.emission = Color(1.0, 0.82, 0.38)
	m_gl.emission_energy_multiplier = 1.65
	m_gl.cull_mode = BaseMaterial3D.CULL_DISABLED
	arr.append(m_gl)
	return arr

func _init() -> void:
	for i in range(5):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_sts.append(st)

func _bucket_for(mat_id: int) -> int:
	if mat_id == M_ROOF: return BUCKET_ROOF
	if mat_id == M_WATER: return BUCKET_WATER
	if mat_id == M_GOLD: return BUCKET_GOLD
	if mat_id == M_GLOW: return BUCKET_GLOW
	return BUCKET_OPAQUE

func _push_tri(a: Vector3, b: Vector3, c: Vector3, col: Color, mat_id: int = 0, ao_a: float = 1.0, ao_b: float = 1.0, ao_c: float = 1.0) -> void:
	var bi := _bucket_for(mat_id)
	var st := _sts[bi]
	var n := (b - a).cross(c - a)
	var nl := n.length()
	if nl < 1e-6: return
	n /= nl
	# Godot 4 正面绕序为顺时针 (a, c, b)，同时保持法线 n 朝外，确保 PBR 受光与阴影方向 100% 准确
	st.set_normal(n)
	st.set_color(Color(col.r * ao_a, col.g * ao_a, col.b * ao_a, 1.0)); st.add_vertex(a)
	st.set_color(Color(col.r * ao_c, col.g * ao_c, col.b * ao_c, 1.0)); st.add_vertex(c)
	st.set_color(Color(col.r * ao_b, col.g * ao_b, col.b * ao_b, 1.0)); st.add_vertex(b)
	_counts[bi] += 3

func _push_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, mat_id: int = 0, ao_bot: float = 0.74, ao_top: float = 1.0) -> void:
	_push_tri(a, b, c, col, mat_id, ao_bot, ao_bot, ao_top)
	_push_tri(a, c, d, col, mat_id, ao_bot, ao_top, ao_top)

func _box(cx: float, cy: float, cz: float, sx: float, sy: float, sz: float, col: Color, mat_id: int = 0, rot_y: float = 0.0, ao_bot: float = 0.74, ao_top: float = 1.0) -> void:
	var x0 := -sx * 0.5; var x1 := sx * 0.5
	var y0 := -sy * 0.5; var y1 := sy * 0.5
	var z0 := -sz * 0.5; var z1 := sz * 0.5
	var co := cos(rot_y); var si := sin(rot_y)
	var p := func(x: float, y: float, z: float) -> Vector3:
		return Vector3(cx + x * co - z * si, cy + y, cz + x * si + z * co)
	var v000: Vector3 = p.call(x0, y0, z0); var v100: Vector3 = p.call(x1, y0, z0)
	var v110: Vector3 = p.call(x1, y1, z0); var v010: Vector3 = p.call(x0, y1, z0)
	var v001: Vector3 = p.call(x0, y0, z1); var v101: Vector3 = p.call(x1, y0, z1)
	var v111: Vector3 = p.call(x1, y1, z1); var v011: Vector3 = p.call(x0, y1, z1)
	_push_quad(v001, v101, v111, v011, col, mat_id, ao_bot, ao_top)
	_push_quad(v100, v000, v010, v110, col, mat_id, ao_bot, ao_top)
	_push_quad(v101, v100, v110, v111, col, mat_id, ao_bot, ao_top)
	_push_quad(v000, v001, v011, v010, col, mat_id, ao_bot, ao_top)
	_push_quad(v011, v111, v110, v010, col, mat_id, ao_top, ao_top)
	_push_quad(v000, v100, v101, v001, col, mat_id, ao_bot, ao_bot)

func _frustum_box(cx: float, y0: float, cz: float, bw: float, bd: float, tw: float, td: float, h: float, col: Color, mat_id: int = M_BRICK, rot_y: float = 0.0) -> void:
	var co := cos(rot_y); var si := sin(rot_y)
	var p := func(x: float, y: float, z: float) -> Vector3:
		return Vector3(cx + x * co - z * si, y0 + y, cz + x * si + z * co)
	var b0: Vector3 = p.call(-bw*0.5, 0.0,  bd*0.5); var b1: Vector3 = p.call( bw*0.5, 0.0,  bd*0.5)
	var b2: Vector3 = p.call( bw*0.5, 0.0, -bd*0.5); var b3: Vector3 = p.call(-bw*0.5, 0.0, -bd*0.5)
	var t0: Vector3 = p.call(-tw*0.5, h,    td*0.5); var t1: Vector3 = p.call( tw*0.5, h,    td*0.5)
	var t2: Vector3 = p.call( tw*0.5, h,   -td*0.5); var t3: Vector3 = p.call(-tw*0.5, h,   -td*0.5)
	_push_quad(b0, b1, t1, t0, col, mat_id, 0.68, 1.0)
	_push_quad(b1, b2, t2, t1, col, mat_id, 0.68, 1.0)
	_push_quad(b2, b3, t3, t2, col, mat_id, 0.68, 1.0)
	_push_quad(b3, b0, t0, t3, col, mat_id, 0.68, 1.0)
	_push_quad(t0, t1, t2, t3, col, mat_id, 1.0, 1.0)

func _cyl(cx: float, cy: float, cz: float, rt: float, rb: float, h: float, seg: int, col: Color, mat_id: int = 0, rot_y: float = 0.0, ao_bot: float = 0.74, ao_top: float = 1.0) -> void:
	var y0 := cy - h * 0.5; var y1 := cy + h * 0.5
	for i in range(seg):
		var a0 := rot_y + (float(i) / float(seg)) * TAU
		var a1 := rot_y + (float(i + 1) / float(seg)) * TAU
		var c0 := cos(a0); var s0 := sin(a0); var c1 := cos(a1); var s1 := sin(a1)
		var b0 := Vector3(cx + rb*c0, y0, cz + rb*s0); var b1 := Vector3(cx + rb*c1, y0, cz + rb*s1)
		var t0 := Vector3(cx + rt*c0, y1, cz + rt*s0); var t1 := Vector3(cx + rt*c1, y1, cz + rt*s1)
		if rb > 0.001 and rt > 0.001:
			_push_quad(b0, b1, t1, t0, col, mat_id, ao_bot, ao_top)
		elif rb > 0.001:
			_push_tri(b0, b1, Vector3(cx, y1, cz), col, mat_id, ao_bot, ao_bot, ao_top)
		if rt > 0.001:
			_push_tri(Vector3(cx, y1, cz), t0, t1, col, mat_id, ao_top, ao_top, ao_top)

func _curved_roof(cx: float, y0: float, cz: float, w: float, d: float, h: float, roof_col: Color, ridge_col: Color = Color(0.98, 0.80, 0.28), rot_y: float = 0.0, add_brackets: bool = true) -> void:
	var co := cos(rot_y); var si := sin(rot_y)
	var p := func(x: float, y: float, z: float) -> Vector3:
		return Vector3(cx + x * co - z * si, y0 + y, cz + x * si + z * co)
	var steps := 5
	var ew := w * 1.32; var ed := d * 1.32
	var rw := w * 0.48
	var rings: Array = []
	for s in range(steps + 1):
		var t := float(s) / float(steps)
		var cw := lerpf(ew, rw, pow(t, 0.85))
		var cd := lerpf(ed, 0.14, pow(t, 0.85))
		var ch := h * pow(t, 1.35)
		var flare := 0.24 * (1.0 - t) * (1.0 - t)
		rings.append([
			p.call(-cw*0.5, ch + flare,  cd*0.5),
			p.call( cw*0.5, ch + flare,  cd*0.5),
			p.call( cw*0.5, ch + flare, -cd*0.5),
			p.call(-cw*0.5, ch + flare, -cd*0.5),
		])
	for s in range(steps):
		var r0: Array = rings[s]; var r1: Array = rings[s + 1]
		var ao0 := 0.72 + (float(s) / float(steps)) * 0.28
		var ao1 := 0.72 + (float(s + 1) / float(steps)) * 0.28
		for k in range(4):
			_push_quad(r0[k], r0[(k + 1) % 4], r1[(k + 1) % 4], r1[k], roof_col, M_ROOF, ao0, ao1)
	# 正脊 + 鎏金鸱吻
	_box(cx, y0 + h + 0.14, cz, rw + 0.42, 0.28, 0.28, ridge_col, M_GOLD, rot_y)
	for sx in [-1.0, 1.0]:
		var rx := sx * (rw * 0.5 + 0.14)
		var pt: Vector3 = p.call(rx, h + 0.40, 0.0)
		_box(pt.x, pt.y, pt.z, 0.30, 0.52, 0.24, ridge_col, M_GOLD, rot_y)
	# 四条垂脊
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			var p_bot: Vector3 = p.call(sx * ew * 0.5, 0.24, sz * ed * 0.5)
			var p_top: Vector3 = p.call(sx * rw * 0.5, h + 0.10, sz * 0.08)
			var mid := (p_bot + p_top) * 0.5
			var l := p_bot.distance_to(p_top)
			var dir_x := p_top.x - p_bot.x; var dir_z := p_top.z - p_bot.z
			var a := atan2(-dir_z, dir_x)
			_box(mid.x, mid.y + 0.08, mid.z, l * 0.92, 0.16, 0.16, ridge_col, M_GOLD, a)
	# 檐下斗拱阵列
	if add_brackets and w >= 3.2:
		var nx := maxi(3, int(floor(w / 1.45)))
		for i in range(nx):
			var bx := -w * 0.46 + (float(i) / float(maxi(1, nx - 1))) * w * 0.92
			for sz in [-d * 0.52, d * 0.52]:
				var pt: Vector3 = p.call(bx, -0.14, sz)
				_box(pt.x, pt.y, pt.z, 0.30, 0.28, 0.34, P["VERM_D"], M_PLAIN, rot_y, 0.55, 0.80)

func _banner(cx: float, y0: float, cz: float, h: float, flag_col: Color, rot_y: float = 0.0) -> void:
	_cyl(cx, y0 + h * 0.5, cz, 0.07, 0.10, h, 5, P["GOLD"], M_GOLD)
	_cyl(cx, y0 + h + 0.18, cz, 0.0, 0.18, 0.38, 6, P["GOLD"], M_GOLD)
	var co := cos(rot_y); var si := sin(rot_y)
	for s in range(3):
		var sx := 0.45 + float(s) * 0.62
		var fh := 1.10 - float(s) * 0.14
		var sz := sin(float(s) * 1.4) * 0.16
		_box(cx + sx * co - sz * si, y0 + h - 0.65 - float(s) * 0.06, cz + sx * si + sz * co, 0.65, fh, 0.09, flag_col, M_CLOTH, rot_y)

func _song_palace_hall(cx: float, y0: float, cz: float, w: float, d: float, wall_h: float, roof_col: Color, floors: int = 2, rot_y: float = 0.0) -> void:
	var co := cos(rot_y); var si := sin(rot_y)
	var p := func(x: float, y: float, z: float) -> Vector3:
		return Vector3(cx + x * co - z * si, y, cz + x * si + z * co)
	# 汉白玉须弥座 + 丹陛御阶
	_box(cx, y0 + 0.52, cz, w + 2.2, 1.04, d + 2.2, P["MARBLE"], M_BRICK, rot_y)
	_box(cx, y0 + 1.10, cz, w + 1.8, 0.24, d + 1.8, P["WHITE"], M_PLAIN, rot_y)
	for st_i in range(4):
		var pt: Vector3 = p.call(0.0, y0 + 0.16 + float(st_i) * 0.24, d * 0.5 + 1.5 - float(st_i) * 0.35)
		_box(pt.x, pt.y, pt.z, w * 0.40, 0.26, 0.58, P["MARBLE"], M_BRICK, rot_y)
	var cy := y0 + 1.18
	for f in range(floors):
		var sc := 1.0 - float(f) * 0.23
		var fw := w * sc; var fd := d * sc; var fh := wall_h * (1.0 - float(f) * 0.14)
		_box(cx, cy + fh * 0.5, cz, fw, fh, fd, P["VERM"], M_PLAIN, rot_y)
		# 回廊朱漆廊柱
		var cols := maxi(3, int(floor(fw / 1.45)))
		for i in range(cols):
			var px := -fw * 0.48 + (float(i) / float(maxi(1, cols - 1))) * fw * 0.96
			for sz in [-fd * 0.54, fd * 0.54]:
				var pt: Vector3 = p.call(px, cy + fh * 0.5, sz)
				_cyl(pt.x, pt.y, pt.z, 0.11, 0.13, fh, 6, P["VERM_D"])
		# 暖金发光窗格
		_box(cx, cy + fh * 0.46, cz, fw * 0.80, fh * 0.42, fd + 0.12, P["GLOW"], M_GLOW, rot_y)
		_box(cx, cy + fh * 0.46, cz, fw + 0.12, fh * 0.42, fd * 0.72, P["GLOW"], M_GLOW, rot_y)
		var rh := 1.9 + (0.6 if f == floors - 1 else 0.0)
		_curved_roof(cx, cy + fh, cz, fw, fd, rh, roof_col, P["GOLD"], rot_y, true)
		cy += fh + rh * 0.55

func _paifang(cx: float, y0: float, cz: float, rot_y: float = 0.0) -> void:
	var co := cos(rot_y); var si := sin(rot_y)
	for ox in [-2.3, -1.0, 1.0, 2.3]:
		var ph := 3.6 if absf(ox) < 1.5 else 2.8
		_cyl(cx + ox * co, y0 + ph * 0.5, cz + ox * si, 0.14, 0.18, ph, 6, P["VERM"])
	_box(cx, y0 + 2.9, cz, 5.2, 0.34, 0.32, P["VERM"], M_PLAIN, rot_y)
	_box(cx, y0 + 3.4, cz, 1.7, 0.44, 0.28, P["GOLD"], M_GOLD, rot_y)
	_curved_roof(cx, y0 + 3.65, cz, 2.2, 0.9, 0.95, P["SONG_R"], P["GOLD"], rot_y, false)
	for ox in [-1.65, 1.65]:
		_curved_roof(cx + ox * co, y0 + 2.85, cz + ox * si, 1.25, 0.75, 0.65, P["SONG_R"], P["GOLD"], rot_y, false)

func _market_stall(cx: float, y0: float, cz: float, cloth_col: Color = Color(0.82, 0.18, 0.18), rot_y: float = 0.0) -> void:
	var co := cos(rot_y); var si := sin(rot_y)
	for ox in [-0.75, 0.75]:
		for oz in [-0.55, 0.55]:
			_cyl(cx + ox*co - oz*si, y0 + 0.68, cz + ox*si + oz*co, 0.06, 0.07, 1.36, 4, P["WOOD_D"])
	_box(cx, y0 + 0.55, cz, 1.45, 0.42, 0.95, P["WOOD"], M_PLAIN, rot_y)
	_box(cx, y0 + 1.44, cz, 1.95, 0.22, 1.45, cloth_col, M_CLOTH, rot_y)
	_box(cx, y0 + 1.54, cz, 0.55, 0.16, 1.47, P["WHITE"], M_CLOTH, rot_y)

func _crenellated_walls(y0: float, w: float, d: float, h: float, wall_col: Color, roof_col: Color, gate_col: Color, flag_col: Color = Color(0.98, 0.80, 0.28), has_barbican: bool = true, has_corner_towers: bool = true) -> void:
	var bt := 1.42; var tt := 1.05
	_frustum_box(0.0, y0, -d*0.5, w, bt, w-0.3, tt, h, wall_col, M_BRICK)
	_frustum_box(-w*0.5, y0, 0.0, bt, d, tt, d-0.3, h, wall_col, M_BRICK)
	_frustum_box( w*0.5, y0, 0.0, bt, d, tt, d-0.3, h, wall_col, M_BRICK)
	var gw := 3.6; var sw := (w - gw) * 0.5
	_frustum_box(-gw*0.5 - sw*0.5, y0, d*0.5, sw, bt, sw-0.2, tt, h, wall_col, M_BRICK)
	_frustum_box( gw*0.5 + sw*0.5, y0, d*0.5, sw, bt, sw-0.2, tt, h, wall_col, M_BRICK)
	# 凸出马面敌台
	for mx in [-w*0.26, w*0.26]:
		_frustum_box(mx, y0, -d*0.5 - 0.55, 2.0, 1.2, 1.7, 1.0, h + 0.15, wall_col, M_BRICK)
	for mz in [-d*0.22, d*0.22]:
		_frustum_box(-w*0.5 - 0.55, y0, mz, 1.2, 2.0, 1.0, 1.7, h + 0.15, wall_col, M_BRICK)
		_frustum_box( w*0.5 + 0.55, y0, mz, 1.2, 2.0, 1.0, 1.7, h + 0.15, wall_col, M_BRICK)
	# 独立垛口女墙
	var x := -w * 0.46
	while x <= w * 0.46 + 0.01:
		_box(x, y0 + h + 0.34, -d*0.5 - 0.36, 0.68, 0.68, 0.34, wall_col, M_BRICK)
		if absf(x) > gw * 0.56:
			_box(x, y0 + h + 0.34,  d*0.5 + 0.36, 0.68, 0.68, 0.34, wall_col, M_BRICK)
		x += 1.42
	var z := -d * 0.44
	while z <= d * 0.44 + 0.01:
		_box(-w*0.5 - 0.36, y0 + h + 0.34, z, 0.34, 0.68, 0.68, wall_col, M_BRICK)
		_box( w*0.5 + 0.36, y0 + h + 0.34, z, 0.34, 0.68, 0.68, wall_col, M_BRICK)
		z += 1.42
	# 南城门城楼
	_box(0.0, y0 + h*0.38, d*0.5, gw*0.64, h*0.76, 0.85, P["DARK"], M_PLAIN)
	_box(0.0, y0 + h*0.86, d*0.5, gw+1.2, h*0.32, 1.75, wall_col, M_BRICK)
	_box(0.0, y0 + h + 1.15, d*0.5, gw+1.1, 2.0, 2.0, gate_col, M_PLAIN)
	_box(0.0, y0 + h + 1.15, d*0.5 + 1.04, gw*0.70, 0.72, 0.14, P["GLOW"], M_GLOW)
	_curved_roof(0.0, y0 + h + 2.15, d*0.5, gw+1.2, 2.1, 1.65, roof_col, P["GOLD"], 0.0, true)
	# 瓮城
	if has_barbican:
		var bw2 := gw + 3.2; var bd2 := 3.0
		_frustum_box(-bw2*0.5, y0, d*0.5 + bd2*0.5, 1.0, bd2, 0.8, bd2, h*0.84, wall_col, M_BRICK)
		_frustum_box( bw2*0.5, y0, d*0.5 + bd2*0.5, 1.0, bd2, 0.8, bd2, h*0.84, wall_col, M_BRICK)
		_frustum_box(0.0, y0, d*0.5 + bd2, bw2 + 0.9, 1.0, bw2 + 0.6, 0.8, h*0.84, wall_col, M_BRICK)
		_box(0.0, y0 + h*0.34, d*0.5 + bd2, 2.0, h*0.64, 1.15, P["DARK"], M_PLAIN)
		_box(0.0, y0 + h*0.84 + 0.6, d*0.5 + bd2, 2.8, 1.1, 1.4, gate_col, M_PLAIN)
		_curved_roof(0.0, y0 + h*0.84 + 1.15, d*0.5 + bd2, 2.9, 1.5, 1.0, roof_col, P["GOLD"], 0.0, false)
	# 四角敌楼
	if has_corner_towers:
		for sx in [-w*0.5, w*0.5]:
			for sz in [-d*0.5, d*0.5]:
				_frustum_box(sx, y0, sz, 2.8, 2.8, 2.4, 2.4, h + 1.2, wall_col, M_BRICK)
				_box(sx, y0 + h + 1.85, sz, 2.1, 1.25, 2.1, gate_col, M_PLAIN)
				_curved_roof(sx, y0 + h + 2.45, sz, 2.2, 2.2, 1.35, roof_col, P["GOLD"], 0.0, false)
	_banner(w*0.5, y0 + h + 1.1, d*0.5, 4.4, flag_col)

func _ornate_pagoda(cx: float, y0: float, cz: float, tiers: int, base_r: float, tier_h: float, sides: int, body_col: Color, eave_col: Color, rot_y: float = 0.0) -> void:
	_cyl(cx, y0 + 0.55, cz, base_r*1.28, base_r*1.42, 1.1, sides, P["MARBLE"], M_BRICK, rot_y)
	var cy := y0 + 1.1
	for i in range(tiers):
		var sc := 1.0 - float(i) * (0.54 / float(tiers))
		var r := base_r * sc; var h := tier_h * (1.0 - float(i) * 0.06)
		_cyl(cx, cy + h*0.5, cz, r*0.95, r, h, sides, body_col, M_BRICK, rot_y)
		if i % 2 == 0:
			_box(cx, cy + h*0.52, cz, r*0.55, h*0.42, r*2.04, P["GLOW"], M_GLOW, rot_y)
		_cyl(cx, cy + h + 0.26, cz, r*0.86, r*1.44, 0.54, sides, eave_col, M_ROOF, rot_y)
		cy += h + 0.42
	_cyl(cx, cy + 1.3, cz, 0.0, base_r*0.26, 2.8, 8, P["GOLD"], M_GOLD)
	_cyl(cx, cy + 1.8, cz, 0.34, 0.34, 0.24, 8, P["GOLD"], M_GOLD)

func _ornate_dome(cx: float, y0: float, cz: float, rad: float, h: float, dome_col: Color, drum_col: Color = Color(0.86, 0.75, 0.54), seg: int = 16) -> void:
	_cyl(cx, y0 + h*0.18, cz, rad*0.98, rad*1.03, h*0.36, seg, drum_col, M_BRICK)
	for i in range(6):
		var a := (float(i) / 6.0) * TAU
		_box(cx + cos(a)*rad*0.99, y0 + h*0.18, cz + sin(a)*rad*0.99, 0.36, h*0.20, 0.22, P["GLOW"], M_GLOW, -a)
	var rings := 6; var dy := y0 + h * 0.34
	for i in range(rings):
		var t0 := float(i) / float(rings); var t1 := float(i + 1) / float(rings)
		var r0 := rad * sin(acos(t0 * 0.96)) * (1.0 + 0.07 * sin(t0 * PI))
		var r1 := rad * sin(acos(t1 * 0.96)) * (1.0 + 0.07 * sin(t1 * PI))
		var py0 := dy + h * 0.66 * t0; var py1 := dy + h * 0.66 * t1
		_cyl(cx, (py0 + py1) * 0.5, cz, maxf(0.0, r1), r0, py1 - py0, seg, dome_col, M_ROOF)
	_cyl(cx, y0 + h + 1.15, cz, 0.0, 0.22, 2.3, 6, P["GOLD"], M_GOLD)
	_cyl(cx, y0 + h + 1.45, cz, 0.34, 0.34, 0.28, 8, P["GOLD"], M_GOLD)

func _minaret(cx: float, y0: float, cz: float, h: float, shaft_col: Color, cap_col: Color) -> void:
	_box(cx, y0 + 0.85, cz, 1.85, 1.7, 1.85, shaft_col, M_BRICK)
	_cyl(cx, y0 + 1.7 + h*0.5, cz, 0.54, 0.78, h, 10, shaft_col, M_BRICK)
	_cyl(cx, y0 + 1.7 + h*0.48, cz, 1.02, 0.88, 0.52, 10, cap_col, M_ROOF)
	_cyl(cx, y0 + 1.7 + h*0.84, cz, 1.06, 0.88, 0.64, 10, cap_col, M_ROOF)
	_cyl(cx, y0 + 1.7 + h + 1.0, cz, 0.0, 0.68, 2.1, 10, cap_col, M_ROOF)
	_cyl(cx, y0 + 1.7 + h + 2.3, cz, 0.0, 0.14, 0.9, 6, P["GOLD"], M_GOLD)

func _town_house(cx: float, y0: float, cz: float, w: float, d: float, h: float, wall_col: Color, roof_col: Color, style: String = "asian", rot_y: float = 0.0) -> void:
	_box(cx, y0 + h*0.5, cz, w, h, d, wall_col, M_BRICK, rot_y)
	_box(cx, y0 + h*0.48, cz, w*0.58, h*0.36, d + 0.09, P["GLOW"], M_GLOW, rot_y)
	if style == "asian":
		_curved_roof(cx, y0 + h, cz, w, d, h*0.64, roof_col, roof_col, rot_y, false)
	else:
		_cyl(cx, y0 + h + h*0.46, cz, 0.12, maxf(w, d)*0.76, h*0.92, 4, roof_col, M_ROOF, rot_y + PI*0.25)

func _gazebo(cx: float, y0: float, cz: float, roof_col: Color = Color(0.16, 0.29, 0.40)) -> void:
	_cyl(cx, y0 + 0.25, cz, 1.45, 1.6, 0.5, 6, P["MARBLE"], M_BRICK)
	for i in range(6):
		var a := (float(i) / 6.0) * TAU
		_cyl(cx + cos(a)*1.1, y0 + 1.3, cz + sin(a)*1.1, 0.08, 0.09, 1.8, 5, P["VERM"])
	_cyl(cx, y0 + 2.55, cz, 0.15, 1.9, 1.1, 6, roof_col, M_ROOF)
	_cyl(cx, y0 + 3.25, cz, 0.0, 0.22, 0.55, 6, P["GOLD"], M_GOLD)

func _arch_bridge(cx: float, y0: float, cz: float, length: float, w: float, rot_y: float = 0.0) -> void:
	_box(cx, y0 + 1.05, cz, length, 0.52, w, P["MARBLE"], M_BRICK, rot_y)
	_box(cx - length*0.36, y0 + 0.5, cz, length*0.28, 1.0, w, P["STONE_L"], M_BRICK, rot_y)
	_box(cx + length*0.36, y0 + 0.5, cz, length*0.28, 1.0, w, P["STONE_L"], M_BRICK, rot_y)
	_box(cx, y0 + 1.50, cz - w*0.44, length, 0.42, 0.24, P["WHITE"], M_PLAIN, rot_y)
	_box(cx, y0 + 1.50, cz + w*0.44, length, 0.42, 0.24, P["WHITE"], M_PLAIN, rot_y)

func _fu_ship(cx: float, y0: float, cz: float, rot_y: float = 0.0) -> void:
	_box(cx, y0 + 0.7, cz, 5.8, 1.25, 2.2, P["WOOD"], M_PLAIN, rot_y)
	_box(cx, y0 + 1.4, cz, 6.0, 0.28, 2.3, P["GOLD"], M_GOLD, rot_y)
	_box(cx - 2.2, y0 + 1.95, cz, 1.6, 1.05, 2.1, P["VERM"], M_PLAIN, rot_y)
	_box(cx - 2.2, y0 + 1.95, cz + 1.08, 0.9, 0.45, 0.12, P["GLOW"], M_GLOW, rot_y)
	var co := cos(rot_y); var si := sin(rot_y)
	for m in [[-0.4, 5.6, 2.9], [1.5, 4.2, 2.2]]:
		var mx := cx + float(m[0]) * co; var mz := cz + float(m[0]) * si
		_cyl(mx, y0 + 1.2 + float(m[1])*0.5, mz, 0.10, 0.14, float(m[1]), 6, P["WOOD_D"])
		_box(mx + 0.2, y0 + 1.4 + float(m[1])*0.54, mz, 0.24, float(m[1])*0.64, float(m[2]), P["SAIL"], M_CLOTH, rot_y + 0.28)

func _tree(cx: float, y0: float, cz: float, kind: String = "pine") -> void:
	if kind == "sakura":
		_cyl(cx, y0 + 1.3, cz, 0.20, 0.30, 2.6, 6, P["WOOD_D"])
		_cyl(cx, y0 + 2.8, cz, 1.1, 1.95, 1.4, 7, P["SAKURA"])
		_cyl(cx + 0.6, y0 + 3.5, cz + 0.3, 0.5, 1.45, 1.1, 7, P["SAKURA_L"])
	elif kind == "palm":
		_cyl(cx, y0 + 2.0, cz, 0.16, 0.28, 4.0, 6, P["WOOD"])
		for i in range(6):
			var a := (float(i) / 6.0) * TAU
			_box(cx + cos(a)*1.3, y0 + 3.9, cz + sin(a)*1.3, 2.5, 0.22, 0.58, P["LEAF_L"], M_PLAIN, -a)
	else:
		_cyl(cx, y0 + 0.9, cz, 0.18, 0.28, 1.8, 5, P["WOOD_D"])
		_cyl(cx, y0 + 2.2, cz, 0.15, 1.6, 1.9, 6, P["LEAF"])
		_cyl(cx, y0 + 3.4, cz, 0.08, 1.25, 1.7, 6, P["LEAF_L"])
		_cyl(cx, y0 + 4.4, cz, 0.0, 0.80, 1.3, 6, P["LEAF_L"])

func _lantern(cx: float, y0: float, cz: float) -> void:
	_cyl(cx, y0 + 0.85, cz, 0.08, 0.10, 1.7, 5, P["WOOD_D"])
	_box(cx, y0 + 1.78, cz, 0.44, 0.50, 0.44, P["GLOW"], M_GLOW)

func _build_hex_base(base_kind: String, faction_col: Color) -> void:
	var top_col: Color = P["GRASS"]
	if base_kind == "plain": top_col = Color(0.49, 0.64, 0.30)
	elif base_kind == "steppe": top_col = Color(0.64, 0.67, 0.36)
	elif base_kind == "desert": top_col = P["SAND"]
	elif base_kind == "jungle": top_col = Color(0.20, 0.44, 0.22)
	elif base_kind == "cliff": top_col = P["CLIFF"]
	elif base_kind == "snow": top_col = P["SNOW"]
	elif base_kind == "lagoon": top_col = P["WATER"]

	_cyl(0.0, 0.14, 0.0, 22.0, 22.8, 0.36, 6, faction_col, M_PLAIN, PI/6.0, 0.85, 1.0)
	_cyl(0.0, 0.28, 0.0, 21.0, 21.4, 0.24, 6, top_col, M_GROUND, PI/6.0, 0.92, 1.0)
	if base_kind == "jiangnan":
		_cyl(10.8, 0.34, 6.8, 9.2, 9.2, 0.25, 14, P["WATER_L"], M_WATER)
	elif base_kind == "coast":
		_box(12.6, 0.28, 2.5, 14.0, 0.26, 24.5, P["WATER"], M_WATER)
		_box(5.8,  0.38, 2.5,  1.8, 0.38, 23.5, P["SAND"], M_GROUND)
	elif base_kind == "river":
		_box(0.0, 0.34, 12.6, 37.0, 0.24, 5.6, P["WATER_L"], M_WATER)
		_box(0.0, 0.44,  9.7, 35.0, 0.36, 0.9, P["STONE_L"], M_BRICK)
	elif base_kind == "cliff":
		_cyl(0.0, 2.5, 0.0, 16.0, 21.0, 4.8, 8, P["CLIFF"], M_BRICK, 0.2, 0.60, 0.95)
		_cyl(0.0, 5.0, 0.0, 15.4, 16.0, 0.4, 8, P["GRASS"], M_GROUND, 0.2)
	elif base_kind == "lagoon":
		_cyl(0.0, 0.36, 0.0, 21.0, 21.5, 0.36, 6, P["WATER_L"], M_WATER, PI/6.0)
		_box(-4.2, 0.76, -0.5, 14.8, 0.95, 18.0, P["MARBLE"], M_BRICK)
		_box( 9.6, 0.76,  1.0,  8.8, 0.95, 14.8, P["MARBLE"], M_BRICK)

func _commit_mesh(shared_mats: Array[StandardMaterial3D]) -> ArrayMesh:
	var mesh := ArrayMesh.new()
	for i in range(5):
		if _counts[i] > 0:
			var surf_idx := mesh.get_surface_count()
			_sts[i].commit(mesh)
			mesh.surface_set_material(surf_idx, shared_mats[i])
	return mesh

func build_city_mesh(city: Dictionary, faction_col: Color, style_idx: int, shared_mats: Array[StandardMaterial3D]) -> ArrayMesh:
	var cid: String = str(city.get("id", ""))
	if BESPOKE_BASE.has(cid):
		var target_id := "malacca" if cid == "majapahit" else cid
		_build_bespoke(target_id, faction_col)
		return _commit_mesh(shared_mats)
	_build_regional(city, faction_col, style_idx)
	return _commit_mesh(shared_mats)

func _build_bespoke(city_id: String, faction_col: Color) -> void:
	var base_kind: String = BESPOKE_BASE.get(city_id, "plain")
	_build_hex_base(base_kind, faction_col)
	var Y := 5.1 if base_kind == "cliff" else 0.42

	if city_id == "linan":
		_crenellated_walls(Y, 19.6, 16.0, 3.6, P["SONG_W"], P["SONG_R"], P["VERM"], faction_col, true, true)
		_frustum_box(-2.8, Y, -2.8, 12.2, 9.2, 10.8, 7.8, 1.9, P["STONE_L"], M_BRICK)
		_song_palace_hall(-2.8, Y + 1.9, -2.8, 8.8, 5.8, 3.2, P["SONG_R"], 3)
		_paifang(-2.8, Y, 3.6, 0.0)
		_market_stall(-6.4, Y, 4.6, P["CRIM"]); _market_stall(-6.4, Y, 2.3, P["BLUE_T"])
		_market_stall( 0.8, Y, 4.6, P["CRIM"]); _market_stall( 0.8, Y, 2.3, P["TEAL_C"])
		for pt in [[-7.4,-0.8],[-7.4,5.4],[3.2,-4.6],[3.6,5.2]]:
			_town_house(float(pt[0]), Y, float(pt[1]), 3.0, 2.4, 2.0, P["WHITE"], P["SONG_R"], "asian")
		_lantern(-4.8, Y, 4.6); _lantern(-0.8, Y, 4.6); _lantern(10.8, Y + 0.6, 1.4)
		_ornate_pagoda(11.6, Y, 6.2, 5, 2.35, 1.85, 8, P["RED_ST"], P["SONG_R"])
		_arch_bridge(6.2, Y, 5.4, 5.6, 1.8, 0.35)
		_gazebo(7.6, Y, 1.6, P["SONG_R"])
		_fu_ship(12.2, Y, 11.4, -0.5)
		_tree(-8.2, Y, -5.8, "pine"); _tree(5.8, Y, -5.6, "pine"); _tree(14.8, Y, 3.2, "pine")

	elif city_id == "quanzhou":
		_crenellated_walls(Y, 15.2, 15.6, 3.3, P["RED_ST"], P["SONG_R"], P["VERM"], faction_col, false, true)
		_ornate_pagoda(-4.2, Y, -2.8, 5, 1.85, 1.85, 8, P["STONE_L"], P["STONE"])
		_ornate_pagoda( 1.2, Y, -2.8, 5, 1.85, 1.85, 8, P["STONE_L"], P["STONE"])
		_song_palace_hall(-1.5, Y, 2.6, 5.6, 3.8, 2.4, P["SONG_R"], 2)
		for pt in [[-5.6,2.8],[-5.4,5.6],[3.2,3.4]]:
			_town_house(float(pt[0]), Y, float(pt[1]), 2.8, 2.3, 1.9, P["RED_ST"], P["SONG_R"], "asian")
		_market_stall(2.6, Y, 0.4, P["CRIM"]); _market_stall(2.6, Y, 5.4, P["GOLD"])
		_box(8.8, Y + 0.4, 2.5, 4.6, 0.72, 12.6, P["WOOD"], M_PLAIN)
		_box(8.4, Y + 1.6, -1.6, 2.4, 1.9, 3.2, P["RED_ST"], M_BRICK)
		_curved_roof(8.4, Y + 2.55, -1.6, 2.5, 3.3, 1.1, P["SONG_R"], P["GOLD"], 0.0, false)
		_lantern(10.6, Y + 0.6, -2.2); _lantern(10.6, Y + 0.6, 7.2)
		_fu_ship(13.8, Y, -2.4, 0.16); _fu_ship(14.4, Y, 5.4, -0.20)
		_tree(-6.4, Y, -6.4, "palm"); _tree(5.4, Y, -6.2, "palm")

	elif city_id == "xiangyang":
		_crenellated_walls(Y, 18.6, 13.8, 4.7, P["SONG_W"], P["SONG_R"], P["VERM"], faction_col, true, true)
		_song_palace_hall(0.0, Y, -2.2, 8.2, 5.2, 3.0, P["SONG_R"], 2)
		for pt in [[-6.2,-3.0],[6.2,-3.0],[-5.8,2.6],[5.8,2.6]]:
			_town_house(float(pt[0]), Y, float(pt[1]), 3.0, 2.4, 2.0, P["STONE_L"], P["SONG_R"], "asian")
		for bx in [-6.8, 6.8]:
			_cyl(bx, Y + 5.8, 6.8, 0.62, 0.72, 1.4, 6, P["DARK"])
			_box(bx, Y + 6.75, 6.8, 1.15, 1.05, 1.15, P["GLOW"], M_GLOW)
		_banner(-9.2, Y + 5.2, -6.8, 4.6, P["CRIM"]); _banner(0.0, Y + 7.2, 6.8, 4.8, faction_col)
		_arch_bridge(0.0, Y, 12.6, 6.8, 3.2, PI*0.5)
		_frustum_box(7.8, Y, 16.4, 7.6, 4.8, 6.8, 4.2, 2.7, P["SONG_W"], M_BRICK)
		_curved_roof(7.8, Y + 2.7, 16.4, 3.2, 2.6, 1.4, P["SONG_R"], P["GOLD"], 0.0, false)

	elif city_id == "diaoyucheng":
		_crenellated_walls(Y, 16.4, 14.4, 3.2, P["CLIFF"], P["SONG_R"], P["VERM"], faction_col, false, true)
		_frustum_box(0.0, Y, -1.0, 10.6, 8.6, 9.2, 7.2, 2.5, P["STONE"], M_BRICK)
		_song_palace_hall(0.0, Y + 2.5, -1.0, 7.4, 4.8, 2.8, P["SONG_R"], 2)
		_town_house(-5.2, Y, 3.6, 3.2, 2.4, 2.0, P["STONE_L"], P["SONG_R"], "asian")
		_town_house( 5.2, Y, 3.6, 3.2, 2.4, 2.0, P["STONE_L"], P["SONG_R"], "asian")
		_paifang(0.0, Y, 4.4, 0.0)
		_box(12.2, 2.4, 5.2, 11.4, 2.8, 1.3, P["CLIFF"], M_BRICK, 0.42)
		_box(16.0, 1.0, 7.6, 3.8, 1.0, 4.8, P["WOOD"], M_PLAIN)
		_fu_ship(17.5, 0.4, 10.6, -0.45)
		_banner(-6.8, Y + 3.4, -5.8, 5.0, P["CRIM"]); _banner(6.8, Y + 3.4, 5.8, 5.0, faction_col)
		for pt in [[-7.2,-4.8],[7.0,-5.0],[-6.8,5.8],[7.2,5.6]]:
			_tree(float(pt[0]), Y, float(pt[1]), "pine")

	elif city_id == "jiankang":
		_crenellated_walls(Y, 19.0, 14.6, 4.2, P["STONE"], P["SONG_R"], P["VERM"], faction_col, true, true)
		_frustum_box(0.0, Y, -2.4, 10.2, 8.2, 9.0, 7.0, 2.8, P["STONE_L"], M_BRICK)
		_song_palace_hall(0.0, Y + 2.8, -2.4, 7.6, 5.0, 2.9, P["SONG_R"], 3)
		_paifang(0.0, Y, 3.6, 0.0)
		_market_stall(-4.4, Y, 4.2, P["CRIM"]); _market_stall(4.4, Y, 4.2, P["TEAL_C"])
		for pt in [[-6.8,-1.8],[6.8,-1.8],[-6.6,3.4],[6.6,3.4]]:
			_town_house(float(pt[0]), Y, float(pt[1]), 3.0, 2.4, 2.0, P["WHITE"], P["SONG_R"], "asian")
		_fu_ship(-8.8, Y, 12.6, 0.14); _fu_ship(8.8, Y, 12.6, -0.14)

	elif city_id == "chengdu":
		_crenellated_walls(Y, 17.8, 15.8, 3.4, P["SONG_W"], P["TEAL_C"], P["VERM"], faction_col, false, true)
		_ornate_pagoda(0.0, Y, -1.6, 4, 3.4, 2.5, 8, P["VERM"], P["TEAL_C"])
		_paifang(0.0, Y, 4.4, 0.0)
		_market_stall(-4.0, Y, 4.4, P["CRIM"]); _market_stall(4.0, Y, 4.4, P["GOLD"])
		for pt in [[-6.0,-4.4],[6.0,-4.4],[-5.8,2.2],[5.8,2.2]]:
			_town_house(float(pt[0]), Y, float(pt[1]), 3.4, 2.6, 2.1, P["WHITE"], P["SONG_R"], "asian")
		_box(0.0, Y + 0.12, 6.2, 16.2, 0.20, 2.2, P["WATER_L"], M_WATER)
		_arch_bridge(0.0, Y, 6.2, 3.8, 2.4, PI*0.5)
		for pt in [[-6.6,5.0],[-5.0,5.2],[5.2,5.0],[6.8,5.2]]:
			_tree(float(pt[0]), Y, float(pt[1]), "pine")

	elif city_id == "suzhou":
		_ornate_pagoda(-8.2, Y, -3.2, 7, 2.5, 1.85, 8, P["RED_ST"], P["SONG_R"])
		_box(1.8, Y + 0.10, 0.0, 4.6, 0.22, 26.0, P["WATER_L"], M_WATER)
		_arch_bridge(1.8, Y, -4.4, 6.4, 2.0, 0.0); _arch_bridge(1.8, Y, 4.8, 6.4, 2.0, 0.0)
		_gazebo(-3.2, Y, -5.8, P["SONG_R"])
		for pt in [[-3.6,1.6],[-3.6,5.8],[7.2,-5.6],[7.2,-0.8],[7.2,4.4]]:
			_town_house(float(pt[0]), Y, float(pt[1]), 4.4, 3.2, 2.4, P["WHITE"], P["JP_R"], "asian")
		_market_stall(-3.2, Y, -2.0, P["CRIM"]); _market_stall(-3.2, Y, 9.2, P["TEAL_C"])
		_fu_ship(1.8, Y, 0.4, PI*0.5)
		_tree(-12.6, Y, 3.0, "pine"); _tree(11.4, Y, -4.2, "pine")

	elif city_id == "bianjing":
		_crenellated_walls(Y, 19.8, 15.0, 4.1, P["SONG_W"], P["SONG_R"], P["VERM"], faction_col, true, true)
		_song_palace_hall(-3.2, Y, -2.0, 9.6, 6.0, 3.1, P["GOLD"], 2)
		_ornate_pagoda(6.4, Y, -2.2, 7, 2.3, 2.0, 8, P["IRON_P"], P["IRON_P"])
		_paifang(-3.2, Y, 4.2, 0.0)
		_market_stall(-6.6, Y, 4.6, P["CRIM"]); _market_stall(0.4, Y, 4.6, P["BLUE_T"]); _market_stall(5.8, Y, 4.6, P["GOLD"])
		_arch_bridge(0.0, Y, 12.6, 8.2, 3.2, PI*0.5)
		_fu_ship(-8.2, Y, 12.6, 0.12); _fu_ship(8.2, Y, 12.6, -0.10)

	elif city_id == "yanjing":
		_crenellated_walls(Y, 18.8, 16.8, 4.4, P["STONE"], P["JP_R"], P["CRIM"], faction_col, true, true)
		_cyl(-3.6, Y + 1.8, -1.6, 4.4, 5.1, 3.6, 8, P["MARBLE"], M_BRICK)
		_ornate_dome(-3.6, Y + 3.6, -1.6, 4.0, 6.4, P["WHITE"], P["MARBLE"], 18)
		_cyl(-3.6, Y + 11.4, -1.6, 0.25, 1.5, 4.6, 10, P["GOLD"], M_GOLD)
		_song_palace_hall(4.8, Y, 0.8, 6.4, 4.6, 3.1, P["CRIM"], 2)
		for pt in [[-5.6,5.2],[0.8,5.4],[5.2,-5.2]]:
			_town_house(float(pt[0]), Y, float(pt[1]), 3.6, 2.6, 2.1, P["STONE_L"], P["JP_R"], "asian")
		_market_stall(-1.2, Y, 5.4, P["CRIM"])

	elif city_id == "changan":
		_crenellated_walls(Y, 19.2, 17.2, 4.3, P["SAND_D"], P["SONG_R"], P["VERM"], faction_col, true, true)
		_ornate_pagoda(0.0, Y, -1.2, 7, 3.4, 2.2, 4, P["SAND"], P["RED_ST"], PI*0.25)
		_paifang(0.0, Y, 5.4, 0.0)
		for pt in [[-6.4,-5.0],[6.4,-5.0],[-6.4,4.2],[6.4,4.2]]:
			_town_house(float(pt[0]), Y, float(pt[1]), 4.0, 3.0, 2.3, P["WHITE"], P["SONG_R"], "asian")
		_market_stall(-3.4, Y, 5.0, P["CRIM"]); _market_stall(3.4, Y, 5.0, P["GOLD"])

	elif city_id == "karakorum":
		for i in range(20):
			var a := (float(i) / 20.0) * TAU
			_cyl(cos(a)*14.2, Y + 1.6, sin(a)*12.2, 0.36, 0.42, 3.2, 6, P["WOOD"])
		_song_palace_hall(0.0, Y, -5.2, 9.6, 5.6, 2.8, P["TEAL_C"], 2)
		_cyl(0.0, Y + 2.2, 2.2, 4.4, 4.7, 4.0, 16, P["YURT"])
		_cyl(0.0, Y + 5.7, 2.2, 0.2, 5.1, 3.2, 16, P["GOLD"], M_GOLD)
		_cyl(0.0, Y + 7.6, 2.2, 0.0, 0.50, 1.8, 8, P["GOLD"], M_GOLD)
		# 银树酒泉
		_cyl(6.8, Y + 0.5, 4.8, 1.9, 2.2, 1.0, 10, P["MARBLE"], M_BRICK)
		_cyl(6.8, Y + 3.2, 4.8, 0.32, 0.52, 4.8, 8, P["SILVER"], M_GOLD)
		for i in range(6):
			var a := (float(i) / 6.0) * TAU
			_box(6.8 + cos(a)*1.3, Y + 4.8, 4.8 + sin(a)*1.3, 2.4, 0.25, 0.25, P["SILVER"], M_GOLD, -a)
		_cyl(6.8, Y + 6.0, 4.8, 0.0, 0.65, 1.5, 8, P["GOLD"], M_GOLD)
		for pt in [[-7.6,-3.8],[7.6,-3.8],[-8.6,3.2],[-6.8,7.2],[7.6,8.2],[-1.2,9.2]]:
			_cyl(float(pt[0]), Y + 1.2, float(pt[1]), 2.1, 2.3, 2.3, 10, P["YURT"])
			_cyl(float(pt[0]), Y + 3.0, float(pt[1]), 0.1, 2.5, 1.6, 10, P["WHITE"])
		_banner(-9.6, Y, 0.6, 6.8, P["WHITE"]); _banner(9.6, Y, 0.6, 6.8, faction_col)

	elif city_id == "samarkand":
		_box(0.0, Y + 0.25, 1.8, 15.6, 0.5, 14.2, P["SAND"], M_BRICK)
		_box(0.0, Y + 5.2, -5.6, 11.4, 10.4, 2.8, P["BLUE_T"], M_BRICK)
		_box(0.0, Y + 3.3, -5.4, 4.4, 6.4, 3.1, P["DARK"], M_PLAIN)
		_ornate_dome(0.0, Y + 5.4, -7.8, 3.7, 5.0, P["TURQ"], P["BLUE_T"], 18)
		for sx in [-8.2, 8.2]:
			_box(sx, Y + 4.2, 0.8, 2.6, 8.4, 9.6, P["SAND"], M_BRICK)
			_box(sx, Y + 2.7, 0.8, 2.9, 5.2, 3.8, P["DARK"], M_PLAIN)
			_ornate_dome(sx, Y + 4.4, 0.8, 2.7, 3.5, P["TURQ_L"], P["BLUE_T"], 14)
		for pt in [[-7.0,-5.4],[7.0,-5.4],[-8.6,6.4],[8.6,6.4]]:
			_minaret(float(pt[0]), Y, float(pt[1]), 11.8, P["BLUE_T"], P["TURQ"])
		_market_stall(-3.6, Y + 0.5, 6.4, P["CRIM"]); _market_stall(0.0, Y + 0.5, 6.4, P["GOLD"]); _market_stall(3.6, Y + 0.5, 6.4, P["TURQ"])
		_tree(-13.2, Y, 4.6, "palm"); _tree(13.2, Y, 4.6, "palm")

	elif city_id == "kamakura":
		_cyl(-1.8, Y + 0.14, -2.0, 10.2, 10.6, 0.28, 4, P["WATER_L"], M_WATER, PI*0.25)
		_frustum_box(-1.8, Y + 0.2, -2.0, 12.2, 11.4, 8.8, 8.2, 4.8, P["STONE"], M_BRICK)
		var ty := Y + 5.0
		for i in range(5):
			var w := 7.6 - float(i) * 1.15; var h := 2.0 - float(i) * 0.12
			_box(-1.8, ty + h*0.5, -2.0, w, h, w*0.92, P["WHITE"], M_PLAIN)
			_box(-1.8, ty + h*0.48, -2.0, w*0.64, h*0.36, w*0.92 + 0.10, P["GLOW"], M_GLOW)
			_curved_roof(-1.8, ty + h, -2.0, w, w*0.92, 1.32, P["JP_R"], P["GOLD"], 0.0, i < 2)
			ty += h + 0.68
		_box(8.0, Y + 0.8, 0.6, 5.2, 1.6, 5.2, P["STONE_L"], M_BRICK)
		_cyl(8.0, Y + 3.2, 0.6, 1.8, 2.7, 3.2, 10, P["BRONZE"], M_GOLD)
		_cyl(8.0, Y + 5.4, 0.6, 1.25, 1.35, 2.0, 10, P["BRONZE"], M_GOLD)
		for tz in [6.4, 9.0, 11.4]:
			for ox in [-1.9, 1.9]:
				_cyl(-1.8 + ox, Y + 2.0, tz, 0.19, 0.24, 4.0, 6, P["VERM"])
			_box(-1.8, Y + 3.4, tz, 4.6, 0.36, 0.36, P["VERM"])
			_box(-1.8, Y + 4.1, tz, 5.6, 0.44, 0.48, P["VERM"])
		_town_house(-9.2, Y, 6.2, 3.6, 2.8, 2.1, P["WHITE"], P["JP_R"], "asian")
		_town_house( 5.8, Y, 7.6, 3.6, 2.8, 2.1, P["WHITE"], P["JP_R"], "asian")
		for pt in [[-10.4,-4.4],[-10.6,1.6],[6.4,-6.4],[11.6,-3.8],[11.4,4.8]]:
			_tree(float(pt[0]), Y, float(pt[1]), "sakura")

	elif city_id == "lhasa":
		_cyl(0.0, Y + 3.0, -0.8, 12.8, 19.2, 6.0, 8, P["STONE"], M_BRICK, 0.25)
		for st_i in range(6):
			_box(-8.5 + float(st_i)*1.7, Y + 1.0 + float(st_i)*0.85, 8.6 - float(st_i)*0.4, 3.8, 0.65, 1.8, P["WHITE"], M_BRICK, -0.22)
		_frustum_box(0.0, Y + 5.8, -0.6, 19.6, 11.4, 17.8, 9.8, 5.6, P["WHITE"], M_BRICK)
		for row in range(3):
			var x := -7.8
			while x <= 7.81:
				_box(x, Y + 7.2 + float(row)*1.55, 5.05 - float(row)*0.22, 0.56, 0.72, 0.18, P["DARK"], M_PLAIN)
				x += 1.65
		_frustum_box(0.0, Y + 11.4, -1.2, 11.4, 7.6, 10.2, 6.6, 4.6, P["TIBET_R"], M_BRICK)
		for gx in [-3.4, 0.0, 3.4]:
			_curved_roof(gx, Y + 16.0, -1.2, 3.2, 3.6, 1.8, P["GOLD"], P["GOLD"], 0.0, false)
		for pt in [[-11.8,6.8],[11.8,6.8]]:
			_cyl(float(pt[0]), Y + 1.4, float(pt[1]), 1.6, 2.0, 2.6, 8, P["WHITE"], M_BRICK)
			_cyl(float(pt[0]), Y + 3.6, float(pt[1]), 0.1, 1.2, 2.2, 8, P["GOLD"], M_GOLD)
		_banner(-9.6, Y + 11.4, 2.8, 4.6, P["CRIM"]); _banner(9.6, Y + 11.4, 2.8, 4.6, faction_col)

	elif city_id == "dali":
		_crenellated_walls(Y, 17.2, 14.8, 3.3, P["WHITE"], P["SONG_R"], P["VERM"], faction_col, false, true)
		_ornate_pagoda(0.0, Y, -3.2, 9, 2.5, 1.5, 4, P["WHITE"], P["STONE_L"], PI*0.25)
		_ornate_pagoda(-5.0, Y, 1.2, 6, 1.7, 1.35, 8, P["WHITE"], P["STONE_L"])
		_ornate_pagoda( 5.0, Y, 1.2, 6, 1.7, 1.35, 8, P["WHITE"], P["STONE_L"])
		_paifang(0.0, Y, 4.6, 0.0)
		_town_house(-5.8, Y, -4.4, 3.2, 2.5, 2.0, P["WHITE"], P["SONG_R"], "asian")
		_town_house( 5.8, Y, -4.4, 3.2, 2.5, 2.0, P["WHITE"], P["SONG_R"], "asian")
		_market_stall(-3.0, Y, 5.2, P["TEAL_C"]); _market_stall(3.0, Y, 5.2, P["CRIM"])

	elif city_id == "kaesong":
		_crenellated_walls(Y, 18.0, 15.8, 3.4, P["STONE_L"], P["TEAL_C"], P["VERM"], faction_col, false, true)
		for i in range(4):
			_box(0.0, Y + 0.55 + float(i)*1.1, -2.0, 14.8 - float(i)*1.6, 1.1, 9.6 - float(i)*1.0, P["STONE_L"], M_BRICK)
		_box(0.0, Y + 2.3, 3.8, 5.2, 4.4, 5.2, P["MARBLE"], M_BRICK)
		_song_palace_hall(0.0, Y + 4.4, -2.2, 8.6, 5.2, 2.9, P["TEAL_C"], 2)
		_town_house(-6.4, Y, 3.8, 3.4, 2.6, 2.0, P["WHITE"], P["TEAL_C"], "asian")
		_town_house( 6.4, Y, 3.8, 3.4, 2.6, 2.0, P["WHITE"], P["TEAL_C"], "asian")
		_tree(-7.4, Y, -5.8, "pine"); _tree(7.4, Y, -5.8, "pine")

	elif city_id == "angkor":
		_box(0.0, Y + 0.14, 0.0, 26.8, 0.28, 25.0, P["WATER_L"], M_WATER)
		_arch_bridge(0.0, Y, 10.6, 7.6, 2.8, PI*0.5)
		_frustum_box(0.0, Y + 0.2, -0.5, 19.6, 17.6, 18.4, 16.4, 2.2, P["ANGKOR"], M_BRICK)
		_frustum_box(0.0, Y + 2.4, -0.5, 14.6, 12.8, 13.4, 11.6, 2.4, P["ANGKOR"], M_BRICK)
		_frustum_box(0.0, Y + 4.8, -0.5, 9.8, 8.8, 8.8, 7.8, 2.5, P["ANGKOR"], M_BRICK)
		var lotus_pts := [[0.0,-0.5,11.8,2.5],[-4.8,-4.5,7.8,1.75],[4.8,-4.5,7.8,1.75],[-4.8,3.5,7.8,1.75],[4.8,3.5,7.8,1.75]]
		for lp in lotus_pts:
			var lx := float(lp[0]); var lz := float(lp[1]); var lh := float(lp[2]); var lr := float(lp[3])
			var py := Y + (7.3 if lx == 0.0 else 4.8)
			for seg in range(5):
				var t := float(seg) / 5.0
				var r0 := lr * (1.0 - t * 0.72); var r1 := lr * (1.0 - (t + 0.2) * 0.72)
				_cyl(lx, py + (t + 0.1) * lh, lz, r1, r0, lh * 0.21, 8, P["ANGKOR"], M_BRICK)
			_cyl(lx, py + lh + 0.9, lz, 0.0, lr * 0.36, 2.0, 8, P["GOLD"], M_GOLD)
		for pt in [[-14.2,-9.2],[14.2,-9.2],[-14.2,9.2],[14.2,9.2]]:
			_tree(float(pt[0]), Y, float(pt[1]), "palm")

	elif city_id == "malacca":
		_frustum_box(-2.8, Y, -1.8, 16.0, 14.8, 14.4, 13.2, 2.2, P["ANGKOR"], M_BRICK)
		_frustum_box(-2.8, Y + 2.2, -1.8, 12.2, 11.2, 10.8, 9.8, 2.2, P["ANGKOR"], M_BRICK)
		_cyl(-2.8, Y + 5.2, -1.8, 5.2, 5.8, 1.6, 14, P["STONE_L"], M_BRICK)
		for i in range(12):
			var a := (float(i) / 12.0) * TAU
			_cyl(-2.8 + cos(a)*4.4, Y + 6.7, -1.8 + sin(a)*4.4, 0.25, 0.65, 1.5, 6, P["ANGKOR"], M_BRICK)
		_ornate_dome(-2.8, Y + 6.0, -1.8, 2.7, 5.0, P["GOLD"], P["ANGKOR"], 14)
		_frustum_box(6.8, Y, -5.8, 4.6, 4.6, 3.8, 3.8, 3.8, P["RED_ST"], M_BRICK)
		_frustum_box(6.8, Y,  6.2, 4.6, 4.6, 3.8, 3.8, 3.8, P["RED_ST"], M_BRICK)
		_banner(6.8, Y + 3.8, 6.2, 4.6, faction_col)
		_market_stall(5.6, Y, 0.2, P["CRIM"]); _market_stall(5.6, Y, 2.6, P["GOLD"])
		_fu_ship(13.8, Y, 1.2, -0.20)
		_tree(-11.4, Y, 6.6, "palm"); _tree(-11.2, Y, -7.2, "palm")

	elif city_id == "delhi":
		_crenellated_walls(Y, 18.2, 16.0, 4.0, P["RED_ST"], P["WHITE"], P["RED_ST"], faction_col, false, true)
		var qy := Y
		for i in range(5):
			var r := 2.7 - float(i) * 0.36; var h := 3.6 - float(i) * 0.25
			_cyl(-5.6, qy + h*0.5, -1.4, r*0.86, r, h, 14, P["RED_ST"], M_BRICK)
			_cyl(-5.6, qy + h, -1.4, r*1.12, r*0.92, 0.45, 14, P["SAND"], M_BRICK)
			qy += h
		_box(3.4, Y + 3.0, -1.4, 9.6, 6.0, 8.8, P["RED_ST"], M_BRICK)
		_ornate_dome(3.4, Y + 6.0, -1.4, 3.7, 4.8, P["WHITE"], P["RED_ST"], 16)
		_ornate_dome(-0.6, Y + 5.6, 2.2, 1.7, 2.4, P["WHITE"], P["RED_ST"], 12)
		_ornate_dome( 7.4, Y + 5.6, 2.2, 1.7, 2.4, P["WHITE"], P["RED_ST"], 12)
		_market_stall(0.6, Y, 5.2, P["GOLD"]); _market_stall(4.0, Y, 5.2, P["CRIM"])

	elif city_id == "ceylon":
		_frustum_box(-2.4, Y, -1.0, 14.4, 14.4, 13.0, 13.0, 2.4, P["MARBLE"], M_BRICK)
		_ornate_dome(-2.4, Y + 2.4, -1.0, 5.8, 7.6, P["WHITE"], P["MARBLE"], 18)
		_box(-2.4, Y + 10.6, -1.0, 2.4, 1.5, 2.4, P["GOLD"], M_GOLD)
		_cyl(-2.4, Y + 13.2, -1.0, 0.0, 0.95, 4.2, 8, P["GOLD"], M_GOLD)
		_cyl(7.6, Y + 6.0, 5.8, 1.0, 1.8, 12.0, 10, P["WHITE"], M_BRICK)
		_cyl(7.6, Y + 6.0, 5.8, 1.45, 1.55, 2.4, 10, P["CRIM"], M_PLAIN)
		_cyl(7.6, Y + 12.8, 5.8, 1.25, 1.25, 1.7, 10, P["GLOW"], M_GLOW)
		_cyl(7.6, Y + 14.4, 5.8, 0.0, 1.4, 1.7, 10, P["CRIM"], M_ROOF)
		_fu_ship(13.8, Y, -2.0, 0.25)
		_tree(-10.8, Y, 6.2, "palm"); _tree(-10.8, Y, -7.2, "palm")

	elif city_id == "baghdad":
		for i in range(24):
			var a := (float(i) / 24.0) * TAU
			_box(cos(a)*14.0, Y + 1.9, sin(a)*14.0, 3.8, 3.8, 1.3, P["SAND"], M_BRICK, -a + PI*0.5)
			if i % 2 == 0:
				_box(cos(a)*8.8, Y + 1.5, sin(a)*8.8, 4.4, 3.0, 1.1, P["SAND_D"], M_BRICK, -a + PI*0.5)
		for i in range(4):
			var a := float(i) * PI * 0.5
			_box(cos(a)*14.2, Y + 2.8, sin(a)*14.2, 3.2, 5.6, 3.2, P["SAND"], M_BRICK, -a)
			_ornate_dome(cos(a)*14.2, Y + 5.6, sin(a)*14.2, 1.6, 2.2, P["TURQ"], P["SAND"], 10)
		_box(0.0, Y + 2.8, 0.0, 8.2, 5.6, 8.2, P["SAND"], M_BRICK)
		_ornate_dome(0.0, Y + 5.6, 0.0, 3.9, 5.2, P["TURQ"], P["SAND"], 18)
		_minaret(-5.0, Y, -5.0, 11.2, P["SAND"], P["TURQ"])
		_minaret( 5.0, Y, -5.0, 11.2, P["SAND"], P["TURQ"])
		_cyl(7.8, Y + 2.0, 6.8, 2.4, 2.8, 4.0, 10, P["MARBLE"], M_BRICK)
		_cyl(7.8, Y + 6.4, 6.8, 2.0, 2.0, 0.34, 16, P["GOLD"], M_GOLD)
		_cyl(7.8, Y + 6.4, 6.8, 0.34, 0.34, 3.8, 10, P["GOLD"], M_GOLD)

	elif city_id == "cairo":
		_cyl(-5.8, Y + 6.8, -5.4, 0.0, 10.6, 13.6, 4, P["SAND"], M_BRICK, PI*0.25)
		_cyl(-5.8, Y + 12.6, -5.4, 0.0, 1.7, 2.2, 4, P["GOLD"], M_GOLD, PI*0.25)
		_cyl( 5.8, Y + 5.0, -7.0, 0.0, 7.6, 10.0, 4, P["SAND_D"], M_BRICK, PI*0.25)
		_cyl(-11.2, Y + 3.2, 1.6, 0.0, 5.2, 6.4, 4, P["SAND"], M_BRICK, PI*0.25)
		# 3D 狮身人面像
		_box(-7.0, Y + 1.3, 6.2, 5.6, 2.2, 2.6, P["SAND"], M_BRICK)
		_box(-3.8, Y + 0.5, 5.3, 2.6, 0.85, 0.72, P["SAND"], M_BRICK)
		_box(-3.8, Y + 0.5, 7.1, 2.6, 0.85, 0.72, P["SAND"], M_BRICK)
		_box(-4.8, Y + 2.9, 6.2, 2.2, 2.3, 2.4, P["SAND_D"], M_BRICK)
		_box(-4.8, Y + 3.7, 6.2, 1.8, 0.45, 2.6, P["GOLD"], M_GOLD)
		_frustum_box(4.8, Y, 6.4, 11.4, 8.2, 10.8, 7.6, 4.8, P["SAND_D"], M_BRICK)
		_ornate_dome(4.8, Y + 4.8, 6.4, 3.3, 4.4, P["TURQ"], P["SAND"], 16)
		_minaret(-0.8, Y, 9.8, 10.8, P["SAND"], P["TURQ"])
		_minaret(10.2, Y, 3.2,  9.2, P["SAND"], P["TURQ"])
		_market_stall(-0.5, Y, 4.5, P["CRIM"]); _market_stall(-0.5, Y, 1.8, P["TEAL_C"])
		_tree(-13.4, Y, 5.0, "palm"); _tree(12.6, Y, 8.2, "palm")

	elif city_id == "constantinople":
		_crenellated_walls(Y, 18.2, 16.0, 4.4, P["STONE_L"], P["CRIM"], P["RED_ST"], faction_col, false, true)
		_box(-2.0, Y + 3.4, 0.0, 12.2, 6.6, 11.2, P["RED_ST"], M_BRICK)
		_ornate_dome(-2.0, Y + 6.6,  0.0, 5.6, 5.8, P["STONE_L"], P["RED_ST"], 18)
		_ornate_dome(-2.0, Y + 5.2, -5.0, 3.4, 3.5, P["STONE_L"], P["RED_ST"], 14)
		_ornate_dome(-2.0, Y + 5.2,  5.0, 3.4, 3.5, P["STONE_L"], P["RED_ST"], 14)
		_box(-2.0, Y + 14.4, 0.0, 0.55, 2.8, 0.55, P["GOLD"], M_GOLD)
		_box(-2.0, Y + 15.0, 0.0, 2.0,  0.55, 0.55, P["GOLD"], M_GOLD)
		for pt in [[-6.5,5.8],[2.6,5.8],[-6.5,-5.8]]:
			_town_house(float(pt[0]), Y, float(pt[1]), 3.2, 2.5, 2.0, P["CORAL"], P["CRIM"], "euro")
		_fu_ship(14.2, Y, 3.8, -0.3); _fu_ship(14.0, Y, -5.2, 0.25)

	else: # venice
		_box(-5.0, Y + 3.2, -2.0, 12.0, 5.0, 10.8, P["CORAL"], M_BRICK)
		var x := -10.0
		while x <= 0.01:
			_cyl(x, Y + 2.6, 3.5, 0.16, 0.18, 4.6, 6, P["WHITE"])
			x += 1.65
		_ornate_dome(-5.0, Y + 5.7, -2.0, 3.2, 3.9, P["EURO_B"], P["CORAL"], 14)
		for pt in [[-8.6,-2.0],[-1.4,-2.0],[-5.0,-5.4],[-5.0,1.4]]:
			_ornate_dome(float(pt[0]), Y + 5.5, float(pt[1]), 1.8, 2.2, P["EURO_B"], P["CORAL"], 10)
		_frustum_box(1.0, Y + 0.8, 5.2, 3.6, 3.6, 3.3, 3.3, 16.0, P["RED_ST"], M_BRICK)
		_box(1.0, Y + 17.8, 5.2, 3.8, 2.0, 3.8, P["MARBLE"], M_BRICK)
		_box(1.0, Y + 17.8, 7.15, 2.2, 1.2, 0.18, P["GLOW"], M_GLOW)
		_cyl(1.0, Y + 21.4, 5.2, 0.0, 2.6, 5.4, 4, P["GOLD"], M_GOLD, PI*0.25)
		_arch_bridge(5.0, Y + 0.4, 0.5, 6.4, 2.4, 0.0)
		_town_house(10.0, Y + 0.6, -2.8, 4.8, 4.2, 3.2, P["CORAL"], P["CRIM"], "euro")
		_town_house(10.0, Y + 0.6,  3.8, 4.8, 4.2, 2.8, P["CORAL"], P["RED_ST"], "euro")
		_market_stall(-6.2, Y + 0.8, 5.8, P["CRIM"]); _market_stall(-3.2, Y + 0.8, 5.8, P["EURO_B"])
		_fu_ship(4.8, Y + 0.1, 10.2, 1.55)

func _build_regional(city: Dictionary, faction_col: Color, si: int) -> void:
	var tier_s: String = str(city.get("tier", "T2"))
	var ti := 2 if tier_s == "T4" else (1 if tier_s == "T3" else 0)
	var is_port: bool = bool(city.get("is_port", false))
	var choke: bool = bool(city.get("chokepoint", false))
	var base_kind := "coast" if is_port else ("steppe" if si == 2 else ("desert" if si == 3 else ("jungle" if si == 5 else "plain")))
	_build_hex_base(base_kind, faction_col)
	var Y := 0.42

	if si == 0:
		_crenellated_walls(Y, 15.6 if ti == 2 else 13.4, 13.6 if ti == 2 else 11.6, 3.8 + float(ti)*0.4, P["SONG_W"], P["SONG_R"], P["VERM"], faction_col, choke, true)
		_song_palace_hall(0.0, Y, -1.2, 6.4 + float(ti)*1.1, 4.4 + float(ti)*0.5, 2.8 + float(ti)*0.3, P["SONG_R"], 2 if ti >= 1 else 1)
		if ti >= 1: _paifang(0.0, Y, 3.8, 0.0)
		_town_house(-4.4, Y, 2.8, 3.2, 2.4, 2.1, P["WHITE"], P["SONG_R"], "asian")
		_town_house( 4.4, Y, 2.8, 3.2, 2.4, 2.1, P["WHITE"], P["SONG_R"], "asian")
		_market_stall(-2.6, Y, 4.4, P["CRIM"]); _market_stall(2.6, Y, 4.4, P["TEAL_C"])
		_tree(-6.4, Y, -4.8, "pine"); _tree(6.4, Y, -4.8, "pine")
	elif si == 1:
		_frustum_box(0.0, Y, -1.2, 10.6, 9.6, 8.2, 7.2, 3.6, P["STONE"], M_BRICK)
		_song_palace_hall(0.0, Y + 3.6, -1.2, 6.8, 5.4, 2.5, P["JP_R"], 3 if ti >= 1 else 2)
		_town_house(-5.2, Y, 4.6, 3.4, 2.6, 2.1, P["WHITE"], P["JP_R"], "asian")
		_town_house( 4.8, Y, 4.6, 3.4, 2.6, 2.1, P["WHITE"], P["JP_R"], "asian")
		_tree(-7.4, Y, 0.4, "sakura"); _tree(7.4, Y, -2.0, "sakura")
		_banner(6.4, Y, 3.0, 5.2, faction_col)
	elif si == 2:
		for i in range(16):
			var a := (float(i) / 16.0) * TAU
			_cyl(cos(a)*10.4, Y + 1.4, sin(a)*9.4, 0.34, 0.40, 2.8, 6, P["WOOD"])
		_cyl(0.0, Y + 1.8, -0.8, 3.8, 4.1, 3.4, 14, P["YURT"])
		_cyl(0.0, Y + 4.8, -0.8, 0.2, 4.5, 2.8, 14, P["GOLD"] if ti == 2 else P["YURT"], M_GOLD if ti == 2 else M_PLAIN)
		for pt in [[-5.8,-3.6],[5.8,-3.6],[-5.4,4.2],[5.4,4.2]]:
			_cyl(float(pt[0]), Y+1.1, float(pt[1]), 2.0, 2.2, 2.1, 10, P["YURT"])
			_cyl(float(pt[0]), Y+2.8, float(pt[1]), 0.1, 2.4, 1.5, 10, P["WHITE"])
		_banner(-7.8, Y, 1.2, 6.2, faction_col); _banner(7.8, Y, 1.2, 6.2, P["WHITE"])
	elif si == 3:
		_crenellated_walls(Y, 14.4, 12.6, 3.8, P["SAND"], P["TURQ"], P["SAND_D"], faction_col, false, false)
		_box(0.0, Y + 2.6, -1.0, 7.6, 5.0, 6.8, P["SAND"], M_BRICK)
		_ornate_dome(0.0, Y + 5.1, -1.0, 3.3, 4.4, P["TURQ"], P["SAND"], 16)
		_minaret(-5.4, Y, -4.6, 10.2 + float(ti)*1.6, P["SAND"], P["TURQ"])
		_minaret( 5.4, Y, -4.6, 10.2 + float(ti)*1.6, P["SAND"], P["TURQ"])
		_tree(-6.4, Y, 4.8, "palm"); _tree(6.4, Y, 4.8, "palm")
	elif si == 4:
		_crenellated_walls(Y, 14.2, 12.4, 3.8, P["RED_ST"], P["WHITE"], P["RED_ST"], faction_col, false, false)
		_box(0.0, Y + 2.5, -1.2, 7.6, 4.8, 6.4, P["RED_ST"], M_BRICK)
		_ornate_dome(0.0, Y + 4.9, -1.2, 3.0, 3.9, P["WHITE"], P["RED_ST"], 14)
		_ornate_dome(-3.6, Y + 4.4, 1.6, 1.5, 2.1, P["WHITE"], P["RED_ST"], 10)
		_ornate_dome( 3.6, Y + 4.4, 1.6, 1.5, 2.1, P["WHITE"], P["RED_ST"], 10)
		_tree(-6.2, Y, 4.8, "palm"); _tree(6.2, Y, 4.8, "palm")
	elif si == 5:
		_frustum_box(0.0, Y, -0.5, 13.6, 12.0, 12.4, 10.8, 2.2, P["ANGKOR"], M_BRICK)
		_cyl(0.0, Y + 6.4, -0.5, 0.35, 2.6, 8.8, 8, P["ANGKOR"], M_BRICK)
		_cyl(0.0, Y + 11.4, -0.5, 0.0, 1.0, 2.2, 8, P["GOLD"], M_GOLD)
		for pt in [[-4.0, 2.2],[4.0, 2.2],[-4.0, -3.2],[4.0, -3.2]]:
			_cyl(float(pt[0]), Y + 4.4, float(pt[1]), 0.25, 1.5, 5.2, 8, P["ANGKOR"], M_BRICK)
			_cyl(float(pt[0]), Y + 7.4, float(pt[1]), 0.0, 0.55, 1.3, 8, P["GOLD"], M_GOLD)
		_banner(6.6, Y, 4.0, 5.4, faction_col)
	elif si == 6:
		_crenellated_walls(Y, 13.4, 11.8, 3.6, P["CORAL"], P["GOLD"], P["SAND_D"], faction_col, false, false)
		_box(0.0, Y + 2.6, -1.0, 6.8, 5.0, 5.8, P["CORAL"], M_BRICK)
		_ornate_dome(0.0, Y + 5.1, -1.0, 2.8, 3.6, P["GOLD"], P["CORAL"], 14)
		_tree(-6.0, Y, 4.4, "palm"); _tree(6.0, Y, 4.4, "palm")
	else:
		_crenellated_walls(Y, 14.4, 12.6, 4.0, P["STONE_L"], P["EURO_B"], P["STONE"], faction_col, false, false)
		_box(0.0, Y + 3.4, -1.4, 6.2, 6.6, 6.6, P["STONE_L"], M_BRICK)
		_cyl(0.0, Y + 9.8, -1.4, 0.0, 3.8, 6.6, 6, P["CRIM"] if ti == 2 else P["EURO_B"], M_ROOF)
		_cyl(-4.2, Y + 4.4, 2.4, 1.5, 1.6, 7.6, 10, P["STONE_L"], M_BRICK)
		_cyl(-4.2, Y + 9.4, 2.4, 0.0, 1.9, 3.4, 10, P["EURO_B"], M_ROOF)
		_cyl( 4.2, Y + 4.4, 2.4, 1.5, 1.6, 7.6, 10, P["STONE_L"], M_BRICK)
		_cyl( 4.2, Y + 9.4, 2.4, 0.0, 1.9, 3.4, 10, P["EURO_B"], M_ROOF)
	if is_port:
		_fu_ship(11.0, Y, 4.6, -0.35)
