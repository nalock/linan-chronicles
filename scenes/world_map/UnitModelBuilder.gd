class_name UnitModelBuilder
extends RefCounted
## 《临安风云：山河与沧溟》陆海空三军 24 大高精雕塑 3D 兵种网格生成器（Godot 4）
## 与网页版 units_3d_showcase.html / world_map_3d_demo.html 几何构造 100% 同源：
## 曲面放样战舰 + 鼓胀弧面风帆 + 真·辐条火炮轮 + 关节雕塑人马战象 + 天工空军，
## 复用 CityLandmarkBuilder 的 5 组共享 PBR 材质桶，支持昼夜光影切换与实时投影。

const M_PLAIN  := 0
const M_WOOD   := 1
const M_STEEL  := 2
const M_WATER  := 3
const M_GOLD   := 4
const M_GLOW   := 5
const M_GROUND := 6
const M_CLOTH  := 7
const M_PROP   := 8

const P := {
	"STEEL":   Color(0.72, 0.77, 0.83), "STEEL_L": Color(0.85, 0.89, 0.94),
	"STEEL_D": Color(0.36, 0.41, 0.48), "IRON":    Color(0.23, 0.26, 0.31),
	"GOLD":    Color(0.95, 0.77, 0.28), "BRONZE":  Color(0.74, 0.56, 0.28),
	"COPPER":  Color(0.80, 0.45, 0.25),
	"WOOD":    Color(0.54, 0.36, 0.21), "WOOD_L":  Color(0.68, 0.49, 0.31),
	"WOOD_D":  Color(0.34, 0.21, 0.12), "WOOD_R":  Color(0.56, 0.24, 0.18),
	"VERM":    Color(0.78, 0.19, 0.16), "CRIM":    Color(0.64, 0.12, 0.14),
	"SONG_B":  Color(0.16, 0.35, 0.58), "SONG_L":  Color(0.28, 0.52, 0.74),
	"WHITE":   Color(0.94, 0.93, 0.89), "SAIL":    Color(0.93, 0.88, 0.75),
	"DARK":    Color(0.15, 0.16, 0.20), "SKIN":    Color(0.88, 0.72, 0.58),
	"GREEN":   Color(0.18, 0.54, 0.34), "EURO_B":  Color(0.20, 0.40, 0.72),
	"FIRE":    Color(1.00, 0.56, 0.14), "GLOW":    Color(1.00, 0.86, 0.46),
	"HORSE_B": Color(0.46, 0.26, 0.14), "HORSE_W": Color(0.90, 0.88, 0.84),
	"HORSE_D": Color(0.22, 0.17, 0.15), "CAMEL":   Color(0.76, 0.60, 0.38),
	"ELEPH":   Color(0.48, 0.50, 0.54), "ELEPH_D": Color(0.36, 0.38, 0.42),
	"STONE":   Color(0.62, 0.62, 0.60), "WATER":   Color(0.18, 0.55, 0.72),
}

const WORLD_UNITS := [
	# 大宋陆军（7 支）
	{"q":125, "r":32, "id":"song_heavy_inf",   "domain":"land", "color":"#e5b53d", "name":"孟珙·襄阳忠顺步人甲"},
	{"q":119, "r":33, "id":"song_crossbow",    "domain":"land", "color":"#e5b53d", "name":"余玠·川蜀神臂突火枪营"},
	{"q":131, "r":30, "id":"song_beiwei",      "domain":"land", "color":"#e5b53d", "name":"赵葵·两淮复建背嵬重骑"},
	{"q":126, "r":33, "id":"song_cannon",      "domain":"land", "color":"#e5b53d", "name":"襄樊南岸·野战铜炮攻城阵"},
	{"q":134, "r":35, "id":"song_line_inf",    "domain":"land", "color":"#e5b53d", "name":"殿前司临安禁军·线列师"},
	{"q":130, "r":33, "id":"song_steam_car",   "domain":"land", "color":"#e5b53d", "name":"格物院·蒸汽装甲侦察营"},
	{"q":132, "r":35, "id":"song_supply",      "domain":"land", "color":"#e5b53d", "name":"大运河·北伐辎重大车队"},
	# 大宋水师（5 支）
	{"q":138, "r":34, "id":"song_fuship",      "domain":"sea",  "color":"#3ba4e6", "name":"大宋东海·水密隔舱福船"},
	{"q":136, "r":40, "id":"song_rocket_boat", "domain":"sea",  "color":"#3ba4e6", "name":"泉州刺桐·火龙出水炮艇"},
	{"q":117, "r":61, "id":"song_ironclad",    "domain":"sea",  "color":"#3ba4e6", "name":"南洋马六甲·蒸汽铁甲舰"},
	{"q":126, "r":52, "id":"song_submarine",   "domain":"sea",  "color":"#3ba4e6", "name":"南海航道·沧龙蒸汽潜艇"},
	{"q":94,  "r":58, "id":"song_carrier",     "domain":"sea",  "color":"#3ba4e6", "name":"天竺洋·鲲鹏号载机母舰"},
	# 大宋天工空军（4 支）
	{"q":129, "r":31, "id":"song_kite",        "domain":"air",  "color":"#e5594b", "name":"淮河前线·载人纸鸢/飞鸦"},
	{"q":124, "r":31, "id":"song_balloon",     "domain":"air",  "color":"#e5594b", "name":"襄阳上空·天灯热气球营"},
	{"q":136, "r":33, "id":"song_airship",     "domain":"air",  "color":"#e5594b", "name":"临安东海·镇海蒸汽飞艇"},
	{"q":140, "r":36, "id":"song_biplane",     "domain":"air",  "color":"#e5594b", "name":"东海空域·飞鸢双翼机队"},
	# 欧亚非 8 大文明特色劲敌与盟邦（10 支）
	{"q":128, "r":28, "id":"mongol_kheshig",   "domain":"land", "color":"#c94c4c", "name":"窝阔台·中原怯薛重骑"},
	{"q":116, "r":17, "id":"mongol_kheshig",   "domain":"land", "color":"#c94c4c", "name":"哈拉和林·大汗怯薛亲卫"},
	{"q":125, "r":30, "id":"mongol_trebuchet", "domain":"land", "color":"#c94c4c", "name":"襄樊北岸·蒙古回回炮营"},
	{"q":145, "r":30, "id":"japan_samurai",    "domain":"land", "color":"#d95757", "name":"镰仓幕府·九州大铠武士"},
	{"q":139, "r":28, "id":"korea_turtle",     "domain":"sea",  "color":"#4ba395", "name":"高丽王国·黄海龟甲战舰"},
	{"q":61,  "r":34, "id":"arab_mamluk",      "domain":"land", "color":"#43a86b", "name":"巴格达·马穆鲁克重骑战驼"},
	{"q":47,  "r":36, "id":"arab_mamluk",      "domain":"land", "color":"#43a86b", "name":"开罗·尼罗河马穆鲁克卫队"},
	{"q":92,  "r":41, "id":"india_elephant",   "domain":"land", "color":"#d49a3a", "name":"德里苏丹·恒河火炮战象"},
	{"q":26,  "r":20, "id":"euro_knight",      "domain":"land", "color":"#4e82c9", "name":"西欧·圣殿重装板甲骑士"},
	{"q":36,  "r":28, "id":"venice_galley",    "domain":"sea",  "color":"#c44358", "name":"威尼斯·地中海加莱舰队"},
]

var _sts: Array[SurfaceTool] = []
var _has_verts: Array[bool] = [false, false, false, false, false]

func _init() -> void:
	for i in 5:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_sts.append(st)

func _bucket(mat_id: int) -> int:
	if mat_id == M_GLOW: return CityLandmarkBuilder.BUCKET_GLOW
	if mat_id == M_GOLD or mat_id == M_PROP: return CityLandmarkBuilder.BUCKET_GOLD
	if mat_id == M_WATER: return CityLandmarkBuilder.BUCKET_WATER
	if mat_id == M_STEEL: return CityLandmarkBuilder.BUCKET_ROOF
	return CityLandmarkBuilder.BUCKET_OPAQUE

func _push_tri(a: Vector3, b: Vector3, c: Vector3, col: Color, mat_id: int = 0, ao0: float = 1.0, ao1: float = 1.0, ao2: float = 1.0) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-10: return
	n = n.normalized()
	var bi := _bucket(mat_id)
	var st := _sts[bi]
	_has_verts[bi] = true
	# Godot 4 正面绕序为顺时针 (a, c, b) 配合朝外法线 n
	st.set_normal(n); st.set_color(Color(col.r * ao0, col.g * ao0, col.b * ao0, 1.0)); st.add_vertex(a)
	st.set_normal(n); st.set_color(Color(col.r * ao2, col.g * ao2, col.b * ao2, 1.0)); st.add_vertex(c)
	st.set_normal(n); st.set_color(Color(col.r * ao1, col.g * ao1, col.b * ao1, 1.0)); st.add_vertex(b)

func _push_smooth_tri(a: Vector3, b: Vector3, c: Vector3, na: Vector3, nb: Vector3, nc: Vector3, col: Color, mat_id: int = 0, ao0: float = 1.0, ao1: float = 1.0, ao2: float = 1.0) -> void:
	var bi := _bucket(mat_id)
	var st := _sts[bi]
	_has_verts[bi] = true
	st.set_normal(na); st.set_color(Color(col.r * ao0, col.g * ao0, col.b * ao0, 1.0)); st.add_vertex(a)
	st.set_normal(nc); st.set_color(Color(col.r * ao2, col.g * ao2, col.b * ao2, 1.0)); st.add_vertex(c)
	st.set_normal(nb); st.set_color(Color(col.r * ao1, col.g * ao1, col.b * ao1, 1.0)); st.add_vertex(b)

func _push_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, mat_id: int = 0, ao_b: float = 1.0, ao_t: float = 1.0) -> void:
	_push_tri(a, b, c, col, mat_id, ao_b, ao_b, ao_t)
	_push_tri(a, c, d, col, mat_id, ao_b, ao_t, ao_t)

func _push_smooth_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, na: Vector3, nb: Vector3, nc: Vector3, nd: Vector3, col: Color, mat_id: int = 0, ao_b: float = 1.0, ao_t: float = 1.0) -> void:
	_push_smooth_tri(a, b, c, na, nb, nc, col, mat_id, ao_b, ao_b, ao_t)
	_push_smooth_tri(a, c, d, na, nc, nd, col, mat_id, ao_b, ao_t, ao_t)

func _box(cx: float, cy: float, cz: float, sx: float, sy: float, sz: float, col: Color, mat_id: int = 0, rot_y: float = 0.0, rot_z: float = 0.0, rot_x: float = 0.0, taper: float = 1.0, ao_b: float = 0.78, ao_t: float = 1.0) -> void:
	var cy_ := cos(rot_y); var sy_ := sin(rot_y)
	var cz_ := cos(rot_z); var sz_ := sin(rot_z)
	var cx_ := cos(rot_x); var sx_ := sin(rot_x)
	var hx := sx * 0.5; var hy := sy * 0.5; var hz := sz * 0.5
	var tx := hx * taper; var tz := hz * taper
	var pts: Array[Vector3] = []
	var raw := [
		Vector3(-hx,-hy,-hz), Vector3(hx,-hy,-hz), Vector3(tx,hy,-tz), Vector3(-tx,hy,-tz),
		Vector3(-hx,-hy, hz), Vector3(hx,-hy, hz), Vector3(tx,hy, tz), Vector3(-tx,hy, tz)
	]
	for p in raw:
		var y1: float = p.y * cx_ - p.z * sx_
		var z1: float = p.y * sx_ + p.z * cx_
		var x2: float = p.x * cz_ - y1 * sz_
		var y2: float = p.x * sz_ + y1 * cz_
		pts.append(Vector3(cx + x2 * cy_ - z1 * sy_, cy + y2, cz + x2 * sy_ + z1 * cy_))
	_push_quad(pts[4], pts[5], pts[6], pts[7], col, mat_id, ao_b, ao_t)
	_push_quad(pts[1], pts[0], pts[3], pts[2], col, mat_id, ao_b, ao_t)
	_push_quad(pts[5], pts[1], pts[2], pts[6], col, mat_id, ao_b, ao_t)
	_push_quad(pts[0], pts[4], pts[7], pts[3], col, mat_id, ao_b, ao_t)
	_push_quad(pts[7], pts[6], pts[2], pts[3], col, mat_id, ao_t, ao_t)
	_push_quad(pts[0], pts[1], pts[5], pts[4], col, mat_id, ao_b, ao_b)

func _cyl(cx: float, cy: float, cz: float, rt: float, rb: float, h: float, seg: int, col: Color, mat_id: int = 0, rot_y: float = 0.0, ao_b: float = 0.76, ao_t: float = 1.0, smooth: bool = true) -> void:
	var y0 := cy - h * 0.5; var y1 := cy + h * 0.5
	var slope := (rb - rt) / (h if absf(h) > 1e-4 else 1.0)
	for i in seg:
		var a0 := rot_y + float(i) / float(seg) * TAU
		var a1 := rot_y + float(i + 1) / float(seg) * TAU
		var c0 := cos(a0); var s0 := sin(a0); var c1 := cos(a1); var s1 := sin(a1)
		var b0 := Vector3(cx + rb * c0, y0, cz + rb * s0)
		var b1 := Vector3(cx + rb * c1, y0, cz + rb * s1)
		var t0 := Vector3(cx + rt * c0, y1, cz + rt * s0)
		var t1 := Vector3(cx + rt * c1, y1, cz + rt * s1)
		var n0 := Vector3(c0, slope, s0).normalized()
		var n1 := Vector3(c1, slope, s1).normalized()
		if rb > 0.001 and rt > 0.001:
			if smooth: _push_smooth_quad(b1, b0, t0, t1, n1, n0, n0, n1, col, mat_id, ao_b, ao_t)
			else: _push_quad(b1, b0, t0, t1, col, mat_id, ao_b, ao_t)
		elif rb > 0.001:
			if smooth: _push_smooth_tri(b1, b0, Vector3(cx, y1, cz), n1, n0, Vector3.UP, col, mat_id, ao_b, ao_b, ao_t)
			else: _push_tri(b1, b0, Vector3(cx, y1, cz), col, mat_id, ao_b, ao_b, ao_t)
		if rt > 0.001: _push_tri(Vector3(cx, y1, cz), t1, t0, col, mat_id, ao_t, ao_t, ao_t)
		if rb > 0.001: _push_tri(Vector3(cx, y0, cz), b0, b1, col, mat_id, ao_b, ao_b, ao_b)

func _tube(pa: Vector3, pb: Vector3, ra: float, rb: float, seg: int, col: Color, mat_id: int = 0, cap_a: bool = true, cap_b: bool = true) -> void:
	var d := pb - pa
	var l := d.length()
	if l < 1e-4: return
	var ax := d / l
	var ref := Vector3.UP if absf(ax.y) < 0.9 else Vector3.RIGHT
	var u := ref.cross(ax).normalized()
	var v := ax.cross(u)
	var slope := (ra - rb) / l
	for i in seg:
		var a0 := float(i) / float(seg) * TAU
		var a1 := float(i + 1) / float(seg) * TAU
		var r0 := u * cos(a0) + v * sin(a0)
		var r1 := u * cos(a1) + v * sin(a1)
		var p00 := pa + r0 * ra; var p01 := pa + r1 * ra
		var p10 := pb + r0 * rb; var p11 := pb + r1 * rb
		var n0 := (r0 + ax * slope).normalized()
		var n1 := (r1 + ax * slope).normalized()
		if ra > 0.001 and rb > 0.001:
			_push_smooth_quad(p00, p01, p11, p10, n0, n1, n1, n0, col, mat_id, 0.84, 0.98)
		elif ra > 0.001:
			_push_smooth_tri(p00, p01, pb, n0, n1, ax, col, mat_id, 0.84, 0.84, 1.0)
		elif rb > 0.001:
			_push_smooth_tri(pa, p11, p10, -ax, n1, n0, col, mat_id, 1.0, 0.86, 0.86)
		if cap_a and ra > 0.001: _push_tri(pa, p01, p00, col, mat_id, 0.82, 0.82, 0.82)
		if cap_b and rb > 0.001: _push_tri(pb, p10, p11, col, mat_id, 0.94, 0.94, 0.94)

func _ellipsoid(cx: float, cy: float, cz: float, rx: float, ry: float, rz: float, seg_h: int, seg_v: int, col: Color, mat_id: int = 0, stripe_mode: int = 0) -> void:
	for vi in seg_v:
		var t0 := -PI * 0.5 + float(vi) / float(seg_v) * PI
		var t1 := -PI * 0.5 + float(vi + 1) / float(seg_v) * PI
		var y0 := cy + sin(t0) * ry; var r0 := cos(t0)
		var y1 := cy + sin(t1) * ry; var r1 := cos(t1)
		var ao0 := 0.78 + float(vi) / float(seg_v) * 0.22
		var ao1 := 0.80 + float(vi + 1) / float(seg_v) * 0.20
		for hi in seg_h:
			var a0 := float(hi) / float(seg_h) * TAU
			var a1 := float(hi + 1) / float(seg_h) * TAU
			var p00 := Vector3(cx + cos(a0) * r0 * rx, y0, cz + sin(a0) * r0 * rz)
			var p10 := Vector3(cx + cos(a1) * r0 * rx, y0, cz + sin(a1) * r0 * rz)
			var p01 := Vector3(cx + cos(a0) * r1 * rx, y1, cz + sin(a0) * r1 * rz)
			var p11 := Vector3(cx + cos(a1) * r1 * rx, y1, cz + sin(a1) * r1 * rz)
			var c := col
			if stripe_mode == 1: # balloon gores
				c = P["VERM"] if (hi % 2 == 0) else P["GOLD"]
			elif stripe_mode == 2: # airship bands
				c = P["VERM"] if (vi == 5 or vi == 6) else (P["GOLD"] if (vi == 4 or vi == 7) else P["SAIL"])
			elif stripe_mode == 3: # submarine top/bot
				c = P["STEEL_D"] if vi > seg_v / 2 else P["BRONZE"]
			elif stripe_mode == 4: # turtle plates
				c = P["STEEL_D"] if ((hi + vi) % 2 == 0) else P["IRON"]
			var n00 := Vector3((p00.x - cx) / (rx * rx), (p00.y - cy) / (ry * ry), (p00.z - cz) / (rz * rz)).normalized()
			var n10 := Vector3((p10.x - cx) / (rx * rx), (p10.y - cy) / (ry * ry), (p10.z - cz) / (rz * rz)).normalized()
			var n01 := Vector3((p01.x - cx) / (rx * rx), (p01.y - cy) / (ry * ry), (p01.z - cz) / (rz * rz)).normalized()
			var n11 := Vector3((p11.x - cx) / (rx * rx), (p11.y - cy) / (ry * ry), (p11.z - cz) / (rz * rz)).normalized()
			if vi > 0 and vi < seg_v - 1:
				_push_smooth_quad(p10, p00, p01, p11, n10, n00, n01, n11, c, mat_id, ao0, ao1)
			elif vi == 0:
				_push_smooth_tri(p11, Vector3(cx, cy - ry, cz), p01, n11, Vector3.DOWN, n01, c, mat_id, 0.76, 0.70, 0.76)
			else:
				_push_smooth_tri(p10, p00, Vector3(cx, cy + ry, cz), n10, n00, Vector3.UP, c, mat_id, 0.94, 0.94, 1.0)

func _spoked_wheel(cx: float, cy: float, cz: float, radius: float, width: float, spokes: int, rim_col: Color, spoke_col: Color, hub_col: Color) -> void:
	var seg := maxi(12, spokes * 2)
	var r_in := radius * 0.76
	var hw := width * 0.5
	for i in seg:
		var a0 := float(i) / float(seg) * TAU
		var a1 := float(i + 1) / float(seg) * TAU
		var c0 := cos(a0); var s0 := sin(a0); var c1 := cos(a1); var s1 := sin(a1)
		var o_l0 := Vector3(cx - hw, cy + radius * s0, cz + radius * c0)
		var o_l1 := Vector3(cx - hw, cy + radius * s1, cz + radius * c1)
		var o_r0 := Vector3(cx + hw, cy + radius * s0, cz + radius * c0)
		var o_r1 := Vector3(cx + hw, cy + radius * s1, cz + radius * c1)
		_push_quad(o_l0, o_r0, o_r1, o_l1, hub_col, M_STEEL, 0.85, 0.95)
		var i_l0 := Vector3(cx - hw, cy + r_in * s0, cz + r_in * c0)
		var i_l1 := Vector3(cx - hw, cy + r_in * s1, cz + r_in * c1)
		var i_r0 := Vector3(cx + hw, cy + r_in * s0, cz + r_in * c0)
		var i_r1 := Vector3(cx + hw, cy + r_in * s1, cz + r_in * c1)
		_push_quad(i_r0, i_l0, i_l1, i_r1, rim_col, M_WOOD, 0.75, 0.85)
		_push_quad(i_l0, o_l0, o_l1, i_l1, rim_col, M_WOOD, 0.85, 0.95)
		_push_quad(o_r0, i_r0, i_r1, o_r1, rim_col, M_WOOD, 0.85, 0.95)
	for i in spokes:
		var a := float(i) / float(spokes) * TAU
		_tube(Vector3(cx, cy, cz), Vector3(cx, cy + (r_in + 0.08) * sin(a), cz + (r_in + 0.08) * cos(a)), radius * 0.07, radius * 0.055, 5, spoke_col, M_WOOD, false, false)
	_tube(Vector3(cx - hw * 1.45, cy, cz), Vector3(cx + hw * 1.45, cy, cz), radius * 0.24, radius * 0.24, 8, hub_col, M_STEEL)
	_tube(Vector3(cx - hw * 1.65, cy, cz), Vector3(cx + hw * 1.65, cy, cz), radius * 0.13, radius * 0.13, 6, P["GOLD"], M_GOLD)

func _sculpt_hull(base_y: float, length: float, beam: float, depth: float, hull_col: Color, deck_col: Color, trim_col: Color, mat_hull: int = M_WOOD, trim_mat: int = M_GOLD) -> void:
	var st := [
		[-0.50, 0.52, 0.30, 1.25, 0.25],
		[-0.34, 0.86, 0.62, 1.08, 0.06],
		[-0.10, 1.00, 0.78, 1.00, 0.00],
		[ 0.16, 0.96, 0.74, 1.02, 0.02],
		[ 0.36, 0.64, 0.42, 1.14, 0.12],
		[ 0.52, 0.04, 0.02, 1.36, 0.36],
	]
	var hw := beam * 0.5
	for i in st.size() - 1:
		var s0: Array = st[i]; var s1: Array = st[i + 1]
		var z0: float = s0[0] * length; var z1: float = s1[0] * length
		var yt0: float = base_y + s0[3] * depth; var yt1: float = base_y + s1[3] * depth
		var yb0: float = base_y + s0[4] * depth; var yb1: float = base_y + s1[4] * depth
		var ym0 := (yt0 + yb0) * 0.52; var ym1 := (yt1 + yb1) * 0.52
		var wt0: float = s0[1] * hw; var wt1: float = s1[1] * hw
		var wm0: float = (s0[1] * 0.92 + s0[2] * 0.16) * hw
		var wm1: float = (s1[1] * 0.92 + s1[2] * 0.16) * hw
		var wb0: float = s0[2] * hw; var wb1: float = s1[2] * hw
		_push_quad(Vector3(wm0,ym0,z0), Vector3(wt0,yt0,z0), Vector3(wt1,yt1,z1), Vector3(wm1,ym1,z1), hull_col, mat_hull, 0.84, 1.0)
		_push_quad(Vector3(wb0,yb0,z0), Vector3(wm0,ym0,z0), Vector3(wm1,ym1,z1), Vector3(wb1,yb1,z1), hull_col, mat_hull, 0.66, 0.84)
		_push_quad(Vector3(-wm1,ym1,z1), Vector3(-wt1,yt1,z1), Vector3(-wt0,yt0,z0), Vector3(-wm0,ym0,z0), hull_col, mat_hull, 0.84, 1.0)
		_push_quad(Vector3(-wb1,yb1,z1), Vector3(-wm1,ym1,z1), Vector3(-wm0,ym0,z0), Vector3(-wb0,yb0,z0), hull_col, mat_hull, 0.66, 0.84)
		var rh := 0.34
		_push_quad(Vector3(wt0,yt0,z0), Vector3(wt0*1.04,yt0+rh,z0), Vector3(wt1*1.04,yt1+rh,z1), Vector3(wt1,yt1,z1), trim_col, trim_mat, 0.9, 1.0)
		_push_quad(Vector3(-wt1,yt1,z1), Vector3(-wt1*1.04,yt1+rh,z1), Vector3(-wt0*1.04,yt0+rh,z0), Vector3(-wt0,yt0,z0), trim_col, trim_mat, 0.9, 1.0)
		_push_quad(Vector3(-wt0,yt0,z0), Vector3(-wt1,yt1,z1), Vector3(wt1,yt1,z1), Vector3(wt0,yt0,z0), deck_col, M_WOOD, 0.92, 0.98)
	var s_end: Array = st[0]; var zs: float = s_end[0] * length
	var yts: float = base_y + s_end[3] * depth; var ybs: float = base_y + s_end[4] * depth
	_push_quad(Vector3(s_end[2]*hw,ybs,zs), Vector3(-s_end[2]*hw,ybs,zs), Vector3(-s_end[1]*hw,yts,zs), Vector3(s_end[1]*hw,yts,zs), hull_col, mat_hull, 0.72, 0.95)

func _curved_sail(cx: float, cy: float, cz: float, w: float, h: float, camber: float, sail_col: Color, batten_col: Color, rot_y: float = 0.0, battens: bool = true, lateen: bool = false, cross_flag: bool = false, stripe_col: Color = Color(-1,0,0)) -> void:
	var co := cos(rot_y); var si := sin(rot_y)
	var nx := 6; var ny := 6
	var pts: Array = []
	for j in ny + 1:
		var v := float(j) / float(ny)
		var row: Array[Vector3] = []
		var w_sc := (1.0 - v * 0.88) if lateen else (0.94 + sin(v * PI) * 0.08 - v * 0.14)
		var x_sh := (v * w * 0.42) if lateen else 0.0
		for i in nx + 1:
			var u := float(i) / float(nx)
			var lx := ((u - 0.5) * w * w_sc) + x_sh
			var ly := (v - 0.5) * h
			var bulge := sin(u * PI) * sin(v * PI) * camber
			row.append(Vector3(cx + lx * co - bulge * si, cy + ly, cz + lx * si + bulge * co))
		pts.append(row)
	for j in ny:
		for i in nx:
			var p00: Vector3 = pts[j][i]; var p10: Vector3 = pts[j][i+1]
			var p11: Vector3 = pts[j+1][i+1]; var p01: Vector3 = pts[j+1][i]
			var c := sail_col
			if cross_flag and (absf(float(i) - float(nx) * 0.5 + 0.5) < 0.85 or absf(float(j) - float(ny) * 0.5 + 0.5) < 0.85):
				c = P["VERM"]
			if stripe_col.r >= 0.0 and j == 2:
				c = stripe_col
			# 双面绘制适配 Godot 背面剔除
			_push_quad(p00, p10, p11, p01, c, M_CLOTH, 0.88, 1.0)
			_push_quad(p10, p00, p01, p11, c, M_CLOTH, 0.84, 0.95)
	if battens:
		for j in range(0, ny + 1, 2):
			for i in nx:
				_tube(pts[j][i], pts[j][i+1], 0.08, 0.08, 5, batten_col, M_WOOD, false, false)

func _banner(x: float, y: float, z: float, h: float, flag_col: Color, trim_col: Color, rot_y: float = 0.0) -> void:
	_cyl(x, y + h * 0.5, z, 0.09, 0.13, h, 6, P["WOOD_D"], M_WOOD)
	_cyl(x, y + h + 0.42, z, 0.0, 0.22, 0.85, 6, P["GOLD"], M_GOLD)
	var co := cos(rot_y); var si := sin(rot_y)
	for s in 4:
		var sx := 0.58 + float(s) * 0.78
		var fh := 2.1 - float(s) * 0.16
		var sz := sin(float(s) * 1.2) * 0.22
		_box(x + sx * co - sz * si, y + h - 1.15 - float(s) * 0.07, z + sx * si + sz * co, 0.80, fh, 0.10, flag_col, M_CLOTH, rot_y)
		_box(x + sx * co - sz * si, y + h - 1.15 - float(s) * 0.07 + fh * 0.5, z + sx * si + sz * co, 0.80, 0.14, 0.12, trim_col, M_GOLD, rot_y)
	_box(x + 1.5 * co, y + h - 1.2, z + 1.5 * si, 0.95, 0.95, 0.15, trim_col, M_GOLD, rot_y)

func _loc(x: float, y: float, z: float, co: float, si: float, lx: float, ly: float, lz: float, sc: float = 1.0) -> Vector3:
	return Vector3(x + (lx * co - lz * si) * sc, y + ly * sc, z + (lx * si + lz * co) * sc)

func _soldier(x: float, y: float, z: float, rot_y: float, cfg: Dictionary) -> void:
	var co := cos(rot_y); var si := sin(rot_y)
	var armor: Color = cfg.get("armor", P["STEEL"])
	var cloth: Color = cfg.get("cloth", P["SONG_B"])
	var helm: Color  = cfg.get("helm", P["STEEL"])
	var trim: Color  = cfg.get("trim", P["GOLD"])
	var mat_a: int   = cfg.get("mat_a", M_STEEL)
	var sc: float    = cfg.get("scale", 1.0)
	var hstyle: String = cfg.get("helm_style", "song")

	# 腿部护胫与护膝
	for pair in [[-0.48, 0.12], [0.48, -0.10]]:
		var sx: float = pair[0]; var sz: float = pair[1]
		_tube(_loc(x,y,z,co,si,sx,0.25,sz,sc), _loc(x,y,z,co,si,sx,1.35,sz,sc), 0.26*sc, 0.30*sc, 6, P["DARK"], M_PLAIN)
		var pb := _loc(x,y,z,co,si,sx,0.22,sz+0.18,sc)
		_box(pb.x, pb.y, pb.z, 0.56*sc, 0.44*sc, 0.84*sc, P["DARK"], M_PLAIN, rot_y)
		var pk := _loc(x,y,z,co,si,sx,1.42,sz+0.24,sc)
		_ellipsoid(pk.x, pk.y, pk.z, 0.28*sc, 0.28*sc, 0.22*sc, 6, 5, armor, mat_a)
		_tube(_loc(x,y,z,co,si,sx,1.35,sz,sc), _loc(x,y,z,co,si,sx,2.35,0.0,sc), 0.32*sc, 0.36*sc, 6, cloth, M_PLAIN)

	# 分片甲裙 + 雕塑胸甲 + 护心镜
	var pf := _loc(x,y,z,co,si,0.0,2.05,0.48,sc)
	_box(pf.x, pf.y, pf.z, 1.32*sc, 1.05*sc, 0.18*sc, armor, mat_a, rot_y, 0.0, -0.18)
	var pbk := _loc(x,y,z,co,si,0.0,2.05,-0.48,sc)
	_box(pbk.x, pbk.y, pbk.z, 1.32*sc, 1.05*sc, 0.18*sc, armor, mat_a, rot_y, 0.0, 0.18)
	var pt := _loc(x,y,z,co,si,0.0,3.25,0.0,sc)
	_box(pt.x, pt.y, pt.z, 1.62*sc, 1.95*sc, 1.02*sc, armor, mat_a, rot_y, 0.0, 0.0, 1.15)
	var pbl := _loc(x,y,z,co,si,0.0,2.40,0.0,sc)
	_box(pbl.x, pbl.y, pbl.z, 1.76*sc, 0.30*sc, 1.14*sc, trim, M_GOLD, rot_y)
	if hstyle == "song" or hstyle == "mongol":
		var pm := _loc(x,y,z,co,si,0.0,3.45,0.58,sc)
		_ellipsoid(pm.x, pm.y, pm.z, 0.42*sc, 0.42*sc, 0.14*sc, 8, 5, P["GOLD"], M_GOLD)
	elif hstyle == "bucket":
		var pc := _loc(x,y,z,co,si,0.0,3.45,0.58,sc)
		_box(pc.x, pc.y, pc.z, 0.26*sc, 1.15*sc, 0.08*sc, P["CRIM"], M_PLAIN, rot_y)
		_box(pc.x, pc.y + 0.15*sc, pc.z, 0.90*sc, 0.26*sc, 0.08*sc, P["CRIM"], M_PLAIN, rot_y)

	if cfg.has("cape"):
		var pcp := _loc(x,y,z,co,si,0.0,2.85,-0.78,sc)
		_box(pcp.x, pcp.y, pcp.z, 1.68*sc, 2.55*sc, 0.12*sc, cfg["cape"], M_CLOTH, rot_y, 0.0, 0.22)

	for sx in [-1.0, 1.0]:
		var psh := _loc(x,y,z,co,si,sx*1.12,3.92,0.0,sc)
		_ellipsoid(psh.x, psh.y, psh.z, 0.52*sc, 0.44*sc, 0.56*sc, 6, 5, armor, mat_a)
		var sh := _loc(x,y,z,co,si,sx*1.12,3.70,0.0,sc)
		var el := _loc(x,y,z,co,si,sx*1.22,2.95,0.25,sc)
		var ha := _loc(x,y,z,co,si,sx*1.05,3.05,1.05,sc)
		_tube(sh, el, 0.24*sc, 0.22*sc, 6, cloth, M_PLAIN)
		_tube(el, ha, 0.22*sc, 0.20*sc, 6, armor, mat_a)

	# 头颅与各文明头盔
	var phd := _loc(x,y,z,co,si,0.0,4.92,0.0,sc)
	var fh: bool = cfg.get("full_helm", false)
	_ellipsoid(phd.x, phd.y, phd.z, 0.56*sc, 0.62*sc, 0.58*sc, 8, 6, helm if fh else P["SKIN"], mat_a if fh else M_PLAIN)
	if hstyle == "song":
		var ph := _loc(x,y,z,co,si,0.0,5.26,0.0,sc)
		_ellipsoid(ph.x, ph.y, ph.z, 0.68*sc, 0.55*sc, 0.70*sc, 10, 6, helm, mat_a)
		var pbr := _loc(x,y,z,co,si,0.0,5.14,0.0,sc)
		_cyl(pbr.x, pbr.y, pbr.z, 0.78*sc, 0.86*sc, 0.18*sc, 10, P["GOLD"], M_GOLD)
		_tube(_loc(x,y,z,co,si,0.0,6.10,0.0,sc), _loc(x,y,z,co,si,0.0,5.90,-0.75,sc), 0.16*sc, 0.06*sc, 5, P["CRIM"], M_CLOTH)
	elif hstyle == "samurai":
		var ph := _loc(x,y,z,co,si,0.0,5.22,0.0,sc)
		_ellipsoid(ph.x, ph.y, ph.z, 0.70*sc, 0.52*sc, 0.72*sc, 10, 6, P["DARK"], M_STEEL)
		_tube(_loc(x,y,z,co,si,0.0,5.55,0.62,sc), _loc(x,y,z,co,si,-0.72,6.45,0.52,sc), 0.14*sc, 0.04*sc, 5, P["GOLD"], M_GOLD)
		_tube(_loc(x,y,z,co,si,0.0,5.55,0.62,sc), _loc(x,y,z,co,si, 0.72,6.45,0.52,sc), 0.14*sc, 0.04*sc, 5, P["GOLD"], M_GOLD)
	elif hstyle == "turban":
		var ph := _loc(x,y,z,co,si,0.0,5.25,0.0,sc)
		_ellipsoid(ph.x, ph.y, ph.z, 0.88*sc, 0.44*sc, 0.88*sc, 10, 6, P["WHITE"], M_PLAIN)
		var pf2 := _loc(x,y,z,co,si,0.0,5.75,0.0,sc)
		_cyl(pf2.x, pf2.y, pf2.z, 0.04*sc, 0.44*sc, 0.85*sc, 8, P["GOLD"], M_GOLD)
	elif hstyle == "bucket":
		var ph := _loc(x,y,z,co,si,0.0,5.05,0.0,sc)
		_cyl(ph.x, ph.y, ph.z, 0.68*sc, 0.74*sc, 1.38*sc, 10, P["STEEL_L"], M_STEEL)
		var pv := _loc(x,y,z,co,si,0.0,5.05,0.76,sc)
		_box(pv.x, pv.y, pv.z, 0.18*sc, 1.02*sc, 0.09*sc, P["GOLD"], M_GOLD, rot_y)
		_box(pv.x, pv.y + 0.21*sc, pv.z, 0.78*sc, 0.16*sc, 0.09*sc, P["GOLD"], M_GOLD, rot_y)
	elif hstyle == "mongol":
		var ph := _loc(x,y,z,co,si,0.0,5.45,0.0,sc)
		_cyl(ph.x, ph.y, ph.z, 0.10*sc, 0.76*sc, 1.05*sc, 8, P["STEEL_D"], M_STEEL)
		_tube(_loc(x,y,z,co,si,0.0,6.00,0.0,sc), _loc(x,y,z,co,si,0.0,5.75,-0.80,sc), 0.16*sc, 0.05*sc, 5, P["CRIM"], M_CLOTH)
	elif hstyle == "line":
		var ph := _loc(x,y,z,co,si,0.0,5.46,0.0,sc)
		_cyl(ph.x, ph.y, ph.z, 0.62*sc, 0.66*sc, 0.86*sc, 10, P["SONG_B"], M_PLAIN)
		var pp := _loc(x,y,z,co,si,0.0,6.18,0.12,sc)
		_cyl(pp.x, pp.y, pp.z, 0.06*sc, 0.16*sc, 0.72*sc, 6, P["VERM"], M_CLOTH)

	# 战盾
	if cfg.get("shield", false):
		var sh_col: Color = cfg.get("shield_col", P["VERM"])
		var sstyle: String = cfg.get("shield_style", "tower")
		if sstyle == "round":
			_tube(_loc(x,y,z,co,si,-1.35,3.05,1.05,sc), _loc(x,y,z,co,si,-1.56,3.05,1.18,sc), 1.15*sc, 1.12*sc, 10, sh_col, M_STEEL)
		elif sstyle == "kite":
			var psk := _loc(x,y,z,co,si,-1.42,3.15,1.12,sc)
			_box(psk.x, psk.y, psk.z, 0.22*sc, 2.35*sc, 1.48*sc, sh_col, M_WOOD, rot_y + 0.38, 0.0, 0.0, 0.65)
		else:
			var pst := _loc(x,y,z,co,si,-1.46,2.95,1.15,sc)
			_box(pst.x, pst.y, pst.z, 0.26*sc, 2.95*sc, 1.88*sc, sh_col, M_WOOD, rot_y + 0.35)
			var psp := _loc(x,y,z,co,si,-1.62,3.08,1.22,sc)
			_ellipsoid(psp.x, psp.y, psp.z, 0.42*sc, 0.56*sc, 0.26*sc, 6, 5, P["GOLD"], M_GOLD)

	# 兵器
	var weap: String = cfg.get("weapon", "none")
	if weap == "glaive":
		_tube(_loc(x,y,z,co,si,1.18,0.4,0.85,sc), _loc(x,y,z,co,si,1.18,6.2,1.05,sc), 0.11*sc, 0.10*sc, 6, P["WOOD_D"], M_WOOD)
		var pb2 := _loc(x,y,z,co,si,1.18,7.25,1.15,sc)
		_box(pb2.x, pb2.y, pb2.z, 0.10*sc, 1.95*sc, 0.54*sc, P["STEEL_L"], M_STEEL, rot_y, 0.0, 0.0, 0.45)
	elif weap == "crossbow":
		var pc2 := _loc(x,y,z,co,si,0.85,3.18,1.65,sc)
		_box(pc2.x, pc2.y, pc2.z, 0.24*sc, 0.30*sc, 2.55*sc, P["WOOD"], M_WOOD, rot_y)
		_tube(_loc(x,y,z,co,si,0.85,3.22,2.65,sc), _loc(x,y,z,co,si,-0.55,3.22,2.05,sc), 0.11*sc, 0.07*sc, 5, P["WOOD_D"], M_WOOD)
		_tube(_loc(x,y,z,co,si,0.85,3.22,2.65,sc), _loc(x,y,z,co,si, 2.25,3.22,2.05,sc), 0.11*sc, 0.07*sc, 5, P["WOOD_D"], M_WOOD)
	elif weap == "firelance":
		_tube(_loc(x,y,z,co,si,0.95,3.05,0.45,sc), _loc(x,y,z,co,si,0.95,3.22,3.65,sc), 0.14*sc, 0.22*sc, 8, P["BRONZE"], M_GOLD)
		_tube(_loc(x,y,z,co,si,0.95,3.22,3.68,sc), _loc(x,y,z,co,si,0.95,3.28,5.25,sc), 0.34*sc, 0.06*sc, 6, P["FIRE"], M_GLOW)
	elif weap == "rifle":
		var pr := _loc(x,y,z,co,si,0.88,3.28,1.35,sc)
		_box(pr.x, pr.y, pr.z, 0.20*sc, 0.34*sc, 2.65*sc, P["WOOD"], M_WOOD, rot_y)
		_tube(_loc(x,y,z,co,si,0.88,3.42,1.25,sc), _loc(x,y,z,co,si,0.88,3.42,4.35,sc), 0.09*sc, 0.08*sc, 6, P["STEEL_D"], M_STEEL)
		_tube(_loc(x,y,z,co,si,0.88,3.30,4.15,sc), _loc(x,y,z,co,si,0.88,3.30,5.55,sc), 0.06*sc, 0.01*sc, 5, P["STEEL_L"], M_STEEL)
	elif weap == "katana":
		_tube(_loc(x,y,z,co,si,1.05,3.05,1.80,sc), _loc(x,y,z,co,si,1.12,4.15,4.55,sc), 0.11*sc, 0.02*sc, 5, P["STEEL_L"], M_STEEL)
	elif weap == "bow":
		_tube(_loc(x,y,z,co,si,0.95,3.35,1.75,sc), _loc(x,y,z,co,si,0.95,4.65,1.45,sc), 0.08*sc, 0.05*sc, 5, P["WOOD_L"], M_WOOD)
		_tube(_loc(x,y,z,co,si,0.95,3.35,1.75,sc), _loc(x,y,z,co,si,0.95,2.05,1.45,sc), 0.08*sc, 0.05*sc, 5, P["WOOD_L"], M_WOOD)
	elif weap == "lance":
		_tube(_loc(x,y,z,co,si,1.18,3.25,-1.6,sc), _loc(x,y,z,co,si,1.18,3.85,7.6,sc), 0.20*sc, 0.03*sc, 6, cfg.get("lance_col", P["GOLD"]), M_GOLD)

func _war_horse(x: float, y: float, z: float, rot_y: float, horse_col: Color, has_bard: bool, bard_col: Color, rider_cfg: Dictionary, opts: Dictionary = {}) -> void:
	var co := cos(rot_y); var si := sin(rot_y)
	var p1 := _loc(x,y,z,co,si,0.0,3.45, 1.25); _ellipsoid(p1.x,p1.y,p1.z, 1.08,1.05,1.35, 10,6, horse_col, M_PLAIN)
	var p2 := _loc(x,y,z,co,si,0.0,3.38, 0.00); _ellipsoid(p2.x,p2.y,p2.z, 1.02,0.96,1.65, 10,6, horse_col, M_PLAIN)
	var p3 := _loc(x,y,z,co,si,0.0,3.50,-1.35); _ellipsoid(p3.x,p3.y,p3.z, 1.12,1.08,1.40, 10,6, horse_col, M_PLAIN)
	var legs := [
		[-0.66, 1.48, 2.02, 2.35], [0.66, 1.48, 1.55, 1.32],
		[-0.66,-1.48,-1.95,-2.28], [0.66,-1.48,-1.52,-1.28],
	]
	for lg in legs:
		var hip := _loc(x,y,z,co,si,lg[0],3.10,lg[1])
		var kn  := _loc(x,y,z,co,si,lg[0],1.72,lg[2])
		var ft  := _loc(x,y,z,co,si,lg[0],0.22,lg[3])
		_tube(hip, kn, 0.34, 0.22, 6, horse_col, M_PLAIN)
		_tube(kn, ft, 0.20, 0.15, 6, horse_col, M_PLAIN)
		_cyl(ft.x, y + 0.14, ft.z, 0.18, 0.22, 0.28, 6, P["DARK"], M_PLAIN)
	_tube(_loc(x,y,z,co,si,0.0,3.75,1.65), _loc(x,y,z,co,si,0.0,5.45,2.65), 0.72, 0.44, 8, horse_col, M_PLAIN)
	_tube(_loc(x,y,z,co,si,0.0,5.55,2.62), _loc(x,y,z,co,si,0.0,4.92,3.92), 0.46, 0.26, 8, horse_col, M_PLAIN)
	_tube(_loc(x,y,z,co,si,0.0,3.65,-2.55), _loc(x,y,z,co,si,0.0,1.65,-3.45), 0.26, 0.08, 6, P["DARK"], M_CLOTH)
	if has_bard:
		var bmat: int = M_CLOTH if opts.get("cloth_bard", false) else M_STEEL
		var tcol: Color = opts.get("trim_col", P["GOLD"])
		var pb1 := _loc(x,y,z,co,si,0.0,3.45, 1.32); _ellipsoid(pb1.x,pb1.y,pb1.z, 1.24,1.18,1.48, 10,6, bard_col, bmat)
		var pb2 := _loc(x,y,z,co,si,0.0,3.48,-1.32); _ellipsoid(pb2.x,pb2.y,pb2.z, 1.26,1.18,1.50, 10,6, bard_col, bmat)
		for sx in [-1.14, 1.14]:
			var ps := _loc(x,y,z,co,si,sx,2.75,0.0)
			_box(ps.x, ps.y, ps.z, 0.16, 1.45, 3.65, bard_col, bmat, rot_y, 0.14 if sx > 0 else -0.14)
			var pt := _loc(x,y,z,co,si,sx*1.04,2.02,0.0)
			_box(pt.x, pt.y, pt.z, 0.20, 0.24, 3.72, tcol, M_GOLD, rot_y, 0.14 if sx > 0 else -0.14)
		_tube(_loc(x,y,z,co,si,0.0,5.62,2.75), _loc(x,y,z,co,si,0.0,5.02,3.98), 0.34, 0.18, 6, P["STEEL_L"], M_STEEL)
	if not rider_cfg.is_empty():
		var pr := _loc(x,y,z,co,si,0.0,3.45,-0.10)
		var rc := rider_cfg.duplicate()
		rc["scale"] = 0.94
		_soldier(pr.x, pr.y, pr.z, rot_y, rc)

func _war_camel(x: float, y: float, z: float, rot_y: float, rider_cfg: Dictionary) -> void:
	var co := cos(rot_y); var si := sin(rot_y)
	var p1 := _loc(x,y,z,co,si,0.0,3.85,0.0); _ellipsoid(p1.x,p1.y,p1.z, 1.15,1.10,2.15, 10,6, P["CAMEL"], M_PLAIN)
	var p2 := _loc(x,y,z,co,si,0.0,5.05,-0.15); _ellipsoid(p2.x,p2.y,p2.z, 0.85,0.92,1.15, 8,6, P["CRIM"], M_CLOTH)
	for pair in [[-0.68,1.35],[0.68,1.35],[-0.68,-1.35],[0.68,-1.35]]:
		_tube(_loc(x,y,z,co,si,pair[0],3.45,pair[1]), _loc(x,y,z,co,si,pair[0],0.18,pair[1]), 0.24, 0.20, 6, P["CAMEL"], M_PLAIN)
	_tube(_loc(x,y,z,co,si,0.0,3.95,1.75), _loc(x,y,z,co,si,0.0,3.55,2.65), 0.56, 0.42, 6, P["CAMEL"], M_PLAIN)
	_tube(_loc(x,y,z,co,si,0.0,3.55,2.65), _loc(x,y,z,co,si,0.0,5.65,3.15), 0.40, 0.32, 6, P["CAMEL"], M_PLAIN)
	_tube(_loc(x,y,z,co,si,0.0,5.68,3.05), _loc(x,y,z,co,si,0.0,5.45,4.18), 0.38, 0.24, 6, P["CAMEL"], M_PLAIN)
	var pr := _loc(x,y,z,co,si,0.0,4.25,-0.15)
	var rc := rider_cfg.duplicate(); rc["scale"] = 0.90
	_soldier(pr.x, pr.y, pr.z, rot_y, rc)

func build_unit_mesh(unit_id: String, domain: String, fac_col: Color, shared_mats: Array[StandardMaterial3D]) -> ArrayMesh:
	# 轻薄阵营战术底环（不遮挡六角地形）
	if domain == "land":
		_cyl(0.0, 0.14, 0.0, 9.2, 9.8, 0.34, 20, fac_col, M_GOLD)
		_cyl(0.0, 0.24, 0.0, 8.2, 8.4, 0.22, 20, Color(fac_col.r*0.42, fac_col.g*0.42, fac_col.b*0.42), M_PLAIN)
	elif domain == "sea":
		_cyl(0.0, 0.08, 0.0, 9.8, 10.4, 0.20, 20, Color(0.58, 0.86, 0.94), M_WATER)
	var Y := 0.36 if domain == "land" else 0.14

	match unit_id:
		"song_heavy_inf":
			var cfg := {"armor":P["STEEL_L"],"cloth":P["SONG_B"],"helm":P["STEEL_L"],"helm_style":"song","cape":P["CRIM"],"shield":true,"shield_col":P["VERM"],"weapon":"glaive"}
			_soldier(-4.0, Y, 2.6, 0.14, cfg)
			_soldier( 4.0, Y, 2.6,-0.14, cfg)
			var c2 := cfg.duplicate(); c2["armor"] = P["GOLD"]; c2["helm"] = P["GOLD"]; c2["mat_a"] = M_GOLD; c2["shield_col"] = P["GOLD"]
			_soldier(0.0, Y, -2.2, 0.0, c2)
			_banner(-1.2, Y, -5.8, 12.6, P["GOLD"], P["VERM"])
		"song_crossbow":
			_soldier(-4.1, Y, 2.2, 0.08, {"armor":P["SONG_B"],"cloth":P["SONG_B"],"helm":P["STEEL"],"helm_style":"song","cape":P["SONG_L"],"weapon":"crossbow"})
			_soldier( 4.1, Y, 2.2,-0.08, {"armor":P["VERM"],"cloth":P["SONG_B"],"helm":P["STEEL"],"helm_style":"song","cape":P["GOLD"],"weapon":"firelance"})
			_soldier( 0.0, Y,-2.4, 0.00, {"armor":P["STEEL"],"cloth":P["VERM"],"helm":P["GOLD"],"helm_style":"song","cape":P["VERM"],"weapon":"firelance"})
			_cyl(-6.6, Y+1.15, -1.8, 0.92, 1.02, 2.2, 10, P["WOOD_R"], M_WOOD)
			_banner(5.6, Y, -4.6, 11.8, P["GOLD"], P["CRIM"])
		"song_beiwei":
			var rc := {"armor":P["STEEL_L"],"cloth":P["VERM"],"helm":P["GOLD"],"helm_style":"song","cape":P["CRIM"],"shield":true,"shield_style":"round","shield_col":P["GOLD"],"weapon":"lance","lance_col":P["GOLD"]}
			_war_horse(-3.8, Y, 0.8, 0.12, P["HORSE_W"], true, P["STEEL"], rc)
			var rc2 := rc.duplicate(); rc2["armor"] = P["GOLD"]; rc2["mat_a"] = M_GOLD
			_war_horse( 3.9, Y,-1.0,-0.08, P["HORSE_B"], true, P["STEEL_D"], rc2)
			_banner(-6.4, Y, -4.8, 13.6, P["GOLD"], P["VERM"])
		"song_cannon":
			_tube(Vector3(0,Y+3.05,-3.9), Vector3(0,Y+4.15,4.9), 1.12, 0.78, 14, P["BRONZE"], M_GOLD)
			_ellipsoid(0, Y+2.98, -4.35, 0.45, 0.45, 0.45, 8, 6, P["GOLD"], M_GOLD)
			_tube(Vector3(0,Y+4.14,4.88), Vector3(0,Y+4.16,5.02), 0.56, 0.56, 10, P["DARK"], M_PLAIN)
			for sx in [-1.22, 1.22]:
				_box(sx, Y+2.55, -1.65, 0.52, 1.45, 7.2, P["WOOD_D"], M_WOOD, 0.0, 0.0, 0.20)
			_spoked_wheel(-2.65, Y+2.45, 0.55, 2.45, 0.46, 10, P["WOOD"], P["WOOD_L"], P["IRON"])
			_spoked_wheel( 2.65, Y+2.45, 0.55, 2.45, 0.46, 10, P["WOOD"], P["WOOD_L"], P["IRON"])
			for bp in [[-5.6,2.2],[-4.6,2.2],[-3.6,2.2],[-5.1,3.1],[-4.1,3.1],[-4.6,4.0]]:
				_ellipsoid(bp[0], Y+0.46, bp[1], 0.46, 0.46, 0.46, 8, 6, P["IRON"], M_STEEL)
			_box(0.0, Y+3.92, -3.3, 0.30, 0.38, 0.30, P["FIRE"], M_GLOW)
			_soldier(5.1, Y, -0.8, -0.42, {"armor":P["SONG_B"],"cloth":P["SONG_B"],"helm":P["STEEL"],"helm_style":"song","weapon":"none"})
		"song_line_inf":
			var lc := {"armor":P["SONG_B"],"cloth":P["WHITE"],"helm":P["SONG_B"],"helm_style":"line","trim":P["GOLD"],"mat_a":M_PLAIN,"weapon":"rifle"}
			for sx in [-4.8, -1.6, 1.6, 4.8]:
				_soldier(sx, Y, 2.2, 0.0, lc)
			_banner(0.0, Y, -3.6, 12.8, P["GOLD"], P["VERM"])
		"song_steam_car":
			_box(0.0, Y+2.45, 0.0, 5.2, 1.65, 10.6, P["STEEL_D"], M_STEEL, 0.0, 0.0, 0.0, 0.94)
			_box(0.0, Y+3.95, 0.4, 4.6, 1.55,  7.4, P["STEEL"],   M_STEEL, 0.0, 0.0, 0.0, 0.84)
			_box(0.0, Y+3.15, 5.0, 4.2, 1.35,  2.6, P["STEEL"],   M_STEEL, 0.0, 0.0, 0.24, 0.82)
			_box(0.0, Y+3.95, 4.1, 3.0, 0.58,  0.24, P["GLOW"],   M_GLOW)
			for sx in [-3.05, 3.05]:
				for sz in [-3.35, 3.25]:
					_spoked_wheel(sx, Y+1.85, sz, 1.85, 0.72, 8, P["IRON"], P["STEEL"], P["STEEL_D"])
			_cyl(0.0, Y+5.45, 0.9, 1.78, 2.15, 1.65, 8, P["STEEL_D"], M_STEEL, PI/8.0, 0.8, 1.0, false)
			for gx in [-0.36, 0.36]:
				_tube(Vector3(gx,Y+5.55,2.4), Vector3(gx,Y+5.65,6.8), 0.22, 0.15, 8, P["IRON"], M_STEEL)
			_cyl(0.0, Y+4.85, -3.55, 1.35, 1.42, 2.6, 12, P["BRONZE"], M_GOLD)
			_cyl(0.0, Y+7.25, -3.55, 0.62, 0.74, 3.2, 10, P["IRON"], M_STEEL)
			_banner(-2.3, Y+4.2, -4.6, 6.4, P["GOLD"], P["VERM"])
		"song_supply":
			_box(0.0, Y+2.45, -2.5, 4.6, 1.25, 6.8, P["WOOD"], M_WOOD)
			_tube(Vector3(0,Y+4.35,-5.7), Vector3(0,Y+4.35,0.7), 2.35, 2.35, 12, P["SAIL"], M_CLOTH)
			_spoked_wheel(-2.65, Y+2.05, -2.5, 2.05, 0.42, 10, P["WOOD"], P["WOOD_L"], P["IRON"])
			_spoked_wheel( 2.65, Y+2.05, -2.5, 2.05, 0.42, 10, P["WOOD"], P["WOOD_L"], P["IRON"])
			_cyl(0.0, Y+3.65, 1.35, 0.36, 0.36, 0.78, 8, P["GLOW"], M_GLOW)
			_war_horse(-1.9, Y, 4.4, 0.0, P["HORSE_B"], false, P["GOLD"], {})
			_war_horse( 1.9, Y, 4.4, 0.0, P["HORSE_W"], false, P["GOLD"], {})
		"song_fuship":
			_sculpt_hull(Y, 18.6, 6.2, 2.85, P["WOOD_R"], P["WOOD_L"], P["GOLD"], M_WOOD, M_GOLD)
			for sx in [-1.0, 1.0]:
				for pz in [-2.4, 0.6, 3.4]:
					_tube(Vector3(sx*2.6,Y+2.25,pz), Vector3(sx*3.65,Y+2.30,pz), 0.24, 0.18, 6, P["BRONZE"], M_GOLD)
			_tube(Vector3(0,Y+3.4,9.2), Vector3(0,Y+4.8,10.6), 0.72, 0.42, 8, P["GOLD"], M_GOLD)
			_box(0.0, Y+4.75, -6.2, 4.6, 2.4, 4.6, P["VERM"], M_WOOD)
			_box(0.0, Y+4.75, -3.86, 3.4, 0.95, 0.14, P["GLOW"], M_GLOW)
			_box(0.0, Y+6.15, -6.2, 5.8, 0.55, 5.6, P["STEEL_D"], M_STEEL, 0.0, 0.0, 0.0, 0.72)
			for ms in [[-2.4,10.2,6.8,6.4],[2.4,13.0,8.6,8.2],[6.6,8.0,5.0,4.8]]:
				_cyl(0.0, Y+2.8+ms[1]*0.5, ms[0], 0.16, 0.28, ms[1], 8, P["WOOD_D"], M_WOOD)
				_curved_sail(0.0, Y+3.0+ms[1]*0.54, ms[0]+0.55, ms[2], ms[3], 1.35, P["SAIL"], P["WOOD_D"], 0.15, true, false, false, P["VERM"])
			_banner(0.0, Y+6.6, -8.2, 5.8, P["GOLD"], P["VERM"])
		"song_rocket_boat":
			_sculpt_hull(Y, 17.8, 4.8, 2.15, P["WOOD_D"], P["WOOD"], P["VERM"], M_WOOD, M_PLAIN)
			for sx in [-1.25, 1.25]:
				_box(sx, Y+3.35, 4.0, 1.85, 1.75, 2.8, P["BRONZE"], M_GOLD, 0.0, 0.0, -0.22)
				_ellipsoid(sx, Y+3.85, 6.75, 0.85, 0.72, 0.95, 8, 6, P["FIRE"], M_GLOW)
			_cyl(0.0, Y+6.4, -2.0, 0.16, 0.24, 9.2, 8, P["WOOD_D"], M_WOOD)
			_curved_sail(0.0, Y+6.6, -1.5, 6.2, 5.4, 1.15, P["CRIM"], P["GOLD"], 0.14, true)
			for sx in [-1.0, 1.0]:
				for oz in [-4.2, -2.5, -0.8, 0.9, 2.4]:
					_tube(Vector3(sx*2.1,Y+1.8,oz), Vector3(sx*5.2,Y+0.25,oz-0.8), 0.09, 0.14, 5, P["WOOD_L"], M_WOOD)
			_banner(0.0, Y+3.2, -7.8, 5.8, P["GOLD"], P["VERM"])
		"song_ironclad":
			_sculpt_hull(Y, 20.0, 6.2, 2.8, P["STEEL_D"], P["WOOD"], P["STEEL_L"], M_STEEL, M_STEEL)
			_tube(Vector3(0,Y+1.3,9.6), Vector3(0,Y+1.0,11.4), 0.95, 0.06, 8, P["IRON"], M_STEEL)
			for td in [[4.8, 1.0], [-5.2, -1.0]]:
				_cyl(0.0, Y+4.85, td[0], 1.85, 2.12, 1.65, 8, P["STEEL"], M_STEEL, PI/8.0, 0.82, 1.0, false)
				for sx in [-0.58, 0.58]:
					_tube(Vector3(sx,Y+4.9,td[0]+td[1]*1.4), Vector3(sx,Y+5.15,td[0]+td[1]*5.8), 0.26, 0.18, 8, P["IRON"], M_STEEL)
			_box(0.0, Y+5.1, 0.4, 3.8, 3.6, 5.2, P["STEEL"], M_STEEL)
			_box(0.0, Y+7.5, 2.65, 2.2, 0.55, 0.14, P["GLOW"], M_GLOW)
			_cyl(0.0, Y+10.6, 1.6, 0.14, 0.24, 5.4, 8, P["STEEL_D"], M_STEEL)
			for sz in [-1.4, 0.8]:
				_cyl(0.0, Y+9.2, sz, 0.74, 0.84, 4.6, 10, P["IRON"], M_STEEL)
				_cyl(0.0, Y+10.5, sz, 0.78, 0.78, 0.72, 10, P["VERM"], M_PLAIN)
			_banner(0.0, Y+3.4, -8.8, 6.2, P["GOLD"], P["VERM"])
		"song_submarine":
			_ellipsoid(0.0, Y+1.65, 0.0, 2.75, 2.35, 9.6, 16, 10, P["BRONZE"], M_STEEL, 3)
			_box(0.0, Y+1.85,  5.6, 6.2, 0.24, 1.45, P["BRONZE"], M_GOLD)
			_box(0.0, Y+1.65, -7.8, 5.0, 0.24, 1.65, P["STEEL_D"], M_STEEL)
			_cyl(0.0, Y+5.2, 0.8, 1.25, 1.55, 2.8, 12, P["BRONZE"], M_GOLD)
			_ellipsoid(0.0, Y+5.4, 2.28, 0.56, 0.44, 0.24, 8, 6, P["GLOW"], M_GLOW)
			_cyl(0.35, Y+7.9, 1.0, 0.14, 0.18, 2.6, 6, P["GOLD"], M_GOLD)
			_box(0.0, Y+1.65, -9.9, 3.8, 0.48, 0.20, P["GOLD"], M_PROP)
			_box(0.0, Y+1.65, -9.9, 0.48, 3.8, 0.20, P["GOLD"], M_PROP)
		"song_carrier":
			_sculpt_hull(Y, 19.6, 5.8, 2.9, P["STEEL_D"], P["STEEL_D"], P["STEEL"], M_STEEL, M_STEEL)
			_box(0.0, Y+4.05, 0.0, 7.8, 0.58, 18.8, P["WOOD"], M_WOOD)
			_box(0.0, Y+4.38, 0.0, 0.34, 0.06, 17.6, P["WHITE"], M_PLAIN)
			_box(2.95, Y+6.1, -0.8, 1.75, 3.6, 5.6, P["STEEL"], M_STEEL)
			_box(2.95, Y+6.8,  2.05, 1.25, 0.55, 0.14, P["GLOW"], M_GLOW)
			_tube(Vector3(2.95,Y+7.6,-2.4), Vector3(3.45,Y+10.2,-3.0), 0.52, 0.44, 8, P["IRON"], M_STEEL)
			for pz in [5.4, 0.4, -4.6]:
				_box(-1.3, Y+4.82, pz, 0.52, 0.46, 2.75, P["VERM"], M_STEEL)
				_box(-1.3, Y+4.72, pz+0.45, 3.25, 0.12, 0.72, P["SAIL"], M_PLAIN)
				_box(-1.3, Y+5.36, pz+0.45, 3.35, 0.12, 0.72, P["SAIL"], M_PLAIN)
			_banner(2.95, Y+7.8, 0.8, 4.8, P["GOLD"], P["VERM"])
		"song_kite":
			var ay := Y + 8.6
			for sx in [-1.0, 1.0]:
				_box(sx*3.6, ay+0.45, 0.2, 7.2, 0.20, 4.6, P["VERM"], M_CLOTH, sx*0.18, sx*0.14)
				_box(sx*3.6, ay+0.56, 0.4, 5.2, 0.16, 2.2, P["GOLD"], M_GOLD,  sx*0.18, sx*0.14)
				_box(sx*1.4, ay-0.10,-5.0, 1.1, 0.12, 5.4, P["GOLD"], M_CLOTH,-sx*0.15)
				_tube(Vector3(sx*3.6,ay-0.45,2.2), Vector3(sx*3.6,ay-0.55,-1.8), 0.38, 0.44, 8, P["BRONZE"], M_GOLD)
				_tube(Vector3(sx*3.6,ay-0.55,-1.85), Vector3(sx*3.6,ay-0.60,-3.6), 0.44, 0.06, 6, P["FIRE"], M_GLOW)
			_box(0.0, ay-3.0, 0.0, 2.5, 1.65, 2.4, P["WOOD"], M_WOOD)
		"song_balloon":
			var ay := Y + 10.6
			_ellipsoid(0.0, ay, 0.0, 5.2, 5.9, 5.2, 16, 10, P["VERM"], M_CLOTH, 1)
			_ellipsoid(0.0, ay-6.0, 0.0, 1.15, 1.25, 1.15, 8, 6, P["FIRE"], M_GLOW)
			for i in 8:
				var a := float(i) / 8.0 * TAU
				_tube(Vector3(cos(a)*5.25,ay,sin(a)*5.25), Vector3(cos(a)*1.45,ay-7.8,sin(a)*1.45), 0.06, 0.06, 4, P["WOOD_D"], M_PLAIN)
			_box(0.0, ay-8.75, 0.0, 3.2, 2.0, 3.2, P["WOOD"], M_WOOD)
			_box(0.0, ay-7.85, 0.0, 3.45, 0.34, 3.45, P["GOLD"], M_GOLD)
		"song_airship":
			var ay := Y + 10.6
			_ellipsoid(0.0, ay, 0.0, 4.3, 4.3, 11.4, 18, 12, P["SAIL"], M_STEEL, 2)
			_tube(Vector3(0,ay,11.1), Vector3(0,ay,12.6), 1.1, 0.06, 8, P["GOLD"], M_GOLD)
			_box(0.0, ay, -9.6, 8.8, 0.24, 3.6, P["VERM"], M_PLAIN, 0.0, 0.0, 0.0, 0.72)
			_box(0.0, ay, -9.6, 0.24, 8.6, 3.6, P["VERM"], M_PLAIN, 0.0, 0.0, 0.0, 0.72)
			_box(0.0, ay-5.15, 0.8, 2.7, 2.1, 7.8, P["BRONZE"], M_GOLD, 0.0, 0.0, 0.0, 0.88)
			_box(0.0, ay-5.05, 4.72, 1.95, 0.68, 0.14, P["GLOW"], M_GLOW)
			for sx in [-1.0, 1.0]:
				_ellipsoid(sx*3.95, ay-4.6, -0.6, 0.65, 0.65, 1.65, 8, 6, P["STEEL_D"], M_STEEL)
				_box(sx*3.95, ay-4.6, -2.35, 0.22, 3.0, 0.16, P["GOLD"], M_PROP)
				_box(sx*3.95, ay-4.6, -2.35, 3.0, 0.22, 0.16, P["GOLD"], M_PROP)
		"song_biplane":
			var ay := Y + 8.6
			_tube(Vector3(0,ay,4.6), Vector3(0,ay+0.15,-5.8), 1.05, 0.28, 10, P["VERM"], M_STEEL)
			_tube(Vector3(0,ay,4.4), Vector3(0,ay,5.75), 1.12, 0.82, 10, P["GOLD"], M_GOLD)
			_box(0.0, ay-0.55, 1.4, 15.0, 0.26, 2.5, P["SAIL"], M_PLAIN)
			_box(0.0, ay+2.05, 1.7, 15.8, 0.26, 2.6, P["SAIL"], M_PLAIN)
			for sx in [-5.4, 5.4]:
				_cyl(sx, ay+2.22, 1.7, 0.92, 0.92, 0.08, 10, P["VERM"], M_PLAIN)
				_tube(Vector3(sx*0.84,ay-0.55,1.4), Vector3(sx*0.84,ay+2.05,1.6), 0.09, 0.09, 5, P["WOOD_D"], M_WOOD)
			_box(0.0, ay+0.35, -5.2, 5.6, 0.18, 1.65, P["SAIL"], M_PLAIN)
			_box(0.0, ay+1.35, -5.2, 0.20, 2.25, 1.85, P["VERM"], M_PLAIN)
			_box(0.0, ay, 6.05, 3.8, 0.36, 0.14, P["GOLD"], M_PROP)
			_box(0.0, ay, 6.05, 0.36, 3.8, 0.14, P["GOLD"], M_PROP)
		"mongol_kheshig":
			var mc := {"armor":P["CRIM"],"cloth":P["WOOD_D"],"helm":P["STEEL_D"],"helm_style":"mongol","cape":P["WOOD_D"],"shield":true,"shield_style":"round","shield_col":P["BRONZE"],"weapon":"bow"}
			_war_horse(-3.8, Y, 0.8, 0.15, P["HORSE_B"], true, P["WOOD_D"], mc, {"trim_col":P["BRONZE"]})
			var mc2 := mc.duplicate(); mc2["weapon"] = "lance"; mc2["lance_col"] = P["CRIM"]
			_war_horse( 3.9, Y,-0.8,-0.10, P["HORSE_D"], true, P["STEEL_D"], mc2)
			_banner(-6.4, Y, -4.8, 13.5, P["CRIM"], P["WHITE"])
		"mongol_trebuchet":
			_box(0.0, Y+0.65, 0.0, 7.2, 1.05, 11.8, P["WOOD_D"], M_WOOD)
			for sx in [-3.1, 3.1]:
				_tube(Vector3(sx,Y+1.4, 2.6), Vector3(sx,Y+8.9,0.0), 0.36, 0.32, 6, P["WOOD"], M_WOOD)
				_tube(Vector3(sx,Y+1.4,-2.6), Vector3(sx,Y+8.9,0.0), 0.36, 0.32, 6, P["WOOD"], M_WOOD)
			_tube(Vector3(-3.8,Y+8.8,0.0), Vector3(3.8,Y+8.8,0.0), 0.42, 0.42, 8, P["IRON"], M_STEEL)
			_tube(Vector3(0,Y+8.5,4.4), Vector3(0,Y+10.5,-8.8), 0.44, 0.28, 8, P["WOOD_L"], M_WOOD)
			for sx in [-1.65, 1.65]:
				_tube(Vector3(sx,Y+8.5,4.4), Vector3(sx,Y+5.8,4.4), 0.24, 0.24, 5, P["WOOD_D"], M_WOOD)
			_box(0.0, Y+4.2, 4.4, 3.8, 3.4, 3.2, P["WOOD"], M_WOOD, 0.0, 0.0, 0.0, 0.85)
			_box(0.0, Y+4.8, 4.4, 3.72, 0.28, 3.12, P["IRON"], M_STEEL)
			_spoked_wheel(-3.8, Y+2.45, -4.6, 1.95, 0.36, 8, P["WOOD"], P["WOOD_L"], P["IRON"])
			_ellipsoid(0.0, Y+11.4, -8.6, 1.32, 1.32, 1.32, 10, 8, P["FIRE"], M_GLOW)
			_soldier(5.6, Y, 1.4, -0.45, {"armor":P["CRIM"],"cloth":P["WOOD_D"],"helm":P["STEEL_D"],"helm_style":"mongol","weapon":"none"})
		"japan_samurai":
			var jc := {"armor":P["VERM"],"cloth":P["DARK"],"helm":P["DARK"],"helm_style":"samurai","trim":P["GOLD"],"weapon":"katana"}
			_soldier(-3.4, Y, 1.6, 0.14, jc)
			var jc2 := jc.duplicate(); jc2["armor"] = P["SONG_B"]
			_soldier( 3.4, Y,-1.2,-0.14, jc2)
			_banner(-3.4, Y+3.2, 0.5, 7.8, P["WHITE"], P["CRIM"])
			_banner( 3.4, Y+3.2,-2.3, 7.8, P["CRIM"], P["GOLD"])
		"korea_turtle":
			_sculpt_hull(Y, 17.6, 5.6, 2.4, P["WOOD"], P["WOOD_D"], P["WOOD_D"], M_WOOD, M_WOOD)
			_ellipsoid(0.0, Y+2.95, -0.2, 3.05, 2.35, 7.6, 14, 10, P["STEEL_D"], M_STEEL, 4)
			for z_i in range(-5, 6, 2):
				for sx in [-1.55, 0.0, 1.55]:
					_cyl(sx, Y+5.1 - absf(sx)*0.32 - absf(float(z_i))*0.08, float(z_i), 0.0, 0.16, 1.05, 5, P["STEEL_L"], M_STEEL)
			_tube(Vector3(0,Y+3.1,7.2), Vector3(0,Y+4.6,9.2), 0.92, 0.62, 8, P["BRONZE"], M_GOLD)
			_tube(Vector3(0,Y+4.55,10.1), Vector3(0,Y+4.45,11.8), 0.52, 0.08, 6, P["FIRE"], M_GLOW)
			for sx in [-1.0, 1.0]:
				for z_i in range(-4, 5, 2):
					_tube(Vector3(sx*2.5,Y+1.7,float(z_i)), Vector3(sx*5.8,Y+0.25,float(z_i)-0.7), 0.09, 0.14, 5, P["WOOD_L"], M_WOOD)
			_banner(0.0, Y+4.8, -6.4, 6.4, P["EURO_B"], P["WHITE"])
		"arab_mamluk":
			var ac := {"armor":P["GREEN"],"cloth":P["WHITE"],"helm":P["GOLD"],"helm_style":"turban","cape":P["WHITE"],"shield":true,"shield_style":"round","shield_col":P["GOLD"],"weapon":"katana"}
			_war_horse(-3.8, Y, 1.2, 0.15, P["HORSE_W"], true, P["GREEN"], ac, {"cloth_bard":true})
			var ac2 := ac.duplicate(); ac2["armor"] = P["WHITE"]; ac2["weapon"] = "lance"; ac2["lance_col"] = P["GREEN"]
			_war_camel(4.0, Y, -1.0, -0.14, ac2)
			_banner(-6.4, Y, -4.2, 13.0, P["GREEN"], P["GOLD"])
		"india_elephant":
			for lp in [[-1.95,2.65],[1.95,2.65],[-1.95,-2.55],[1.95,-2.55]]:
				_tube(Vector3(lp[0],Y+4.2,lp[1]), Vector3(lp[0],Y+0.2,lp[1]), 1.12, 0.96, 10, P["ELEPH"], M_PLAIN)
				_cyl(lp[0], Y+0.65, lp[1], 1.08, 1.12, 0.42, 10, P["GOLD"], M_GOLD)
			_ellipsoid(0.0, Y+5.6,  0.8, 3.25, 3.05, 3.6, 12, 8, P["ELEPH"], M_PLAIN)
			_ellipsoid(0.0, Y+5.3, -1.8, 3.05, 2.85, 3.2, 12, 8, P["ELEPH_D"], M_PLAIN)
			_box(0.0, Y+5.55, -0.2, 6.7, 3.3, 5.8, P["CRIM"], M_CLOTH, 0.0, 0.0, 0.0, 0.95)
			_box(0.0, Y+3.85, -0.2, 6.8, 0.48, 5.9, P["GOLD"], M_GOLD)
			_ellipsoid(0.0, Y+6.75, 4.45, 2.35, 2.35, 2.25, 12, 8, P["ELEPH"], M_PLAIN)
			_box(0.0, Y+7.55, 6.52, 1.85, 1.85, 0.32, P["GOLD"], M_GOLD)
			_ellipsoid(0.0, Y+7.65, 6.74, 0.56, 0.64, 0.20, 8, 6, P["CRIM"], M_GOLD)
			for sx in [-1.0, 1.0]:
				_ellipsoid(sx*2.65, Y+6.75, 3.85, 0.36, 2.15, 1.55, 8, 6, P["ELEPH"], M_PLAIN)
			var tpts := [Vector3(0,Y+5.9,6.2), Vector3(0,Y+4.4,7.0), Vector3(0,Y+3.1,7.5), Vector3(0,Y+2.6,8.4), Vector3(0,Y+3.4,9.1)]
			var trad := [0.88, 0.68, 0.52, 0.40, 0.30]
			for i in tpts.size() - 1:
				_tube(tpts[i], tpts[i+1], trad[i], trad[i+1], 8, P["ELEPH"], M_PLAIN)
			for sx in [-1.25, 1.25]:
				_tube(Vector3(sx,Y+5.3,6.1), Vector3(sx*1.12,Y+4.6,8.1), 0.34, 0.26, 8, P["WHITE"], M_PLAIN)
				_tube(Vector3(sx*1.12,Y+4.6,8.1), Vector3(sx*1.22,Y+5.2,9.9), 0.26, 0.18, 8, P["WHITE"], M_PLAIN)
				_tube(Vector3(sx*1.22,Y+5.2,9.9), Vector3(sx*1.28,Y+6.3,11.2), 0.18, 0.03, 8, P["STEEL_L"], M_STEEL)
			_box(0.0, Y+9.4, -0.5, 4.7, 2.4, 4.9, P["WOOD_R"], M_WOOD)
			_box(0.0, Y+10.7, -0.5, 5.0, 0.45, 5.2, P["GOLD"], M_GOLD)
			for pp in [[-1.95,-2.35],[1.95,-2.35],[-1.95,1.35],[1.95,1.35]]:
				_cyl(pp[0], Y+12.2, pp[1], 0.15, 0.18, 2.9, 6, P["GOLD"], M_GOLD)
			_cyl(0.0, Y+13.75, -0.5, 2.55, 2.95, 0.65, 10, P["VERM"], M_PLAIN)
			_ellipsoid(0.0, Y+14.75, -0.5, 2.25, 1.55, 2.25, 12, 8, P["GOLD"], M_GOLD)
			for gx in [-0.95, 0.95]:
				_tube(Vector3(gx,Y+10.95,1.6), Vector3(gx,Y+11.05,4.6), 0.26, 0.18, 8, P["BRONZE"], M_GOLD)
			_banner(-2.5, Y+9.6, -2.6, 6.2, P["GOLD"], P["CRIM"])
		"euro_knight":
			var ec := {"armor":P["WHITE"],"cloth":P["STEEL"],"helm":P["STEEL_L"],"helm_style":"bucket","full_helm":true,"cape":P["WHITE"],"trim":P["CRIM"],"shield":true,"shield_style":"kite","shield_col":P["WHITE"],"weapon":"lance","lance_col":P["CRIM"]}
			_war_horse(-3.8, Y, 0.8, 0.10, P["HORSE_W"], true, P["WHITE"], ec, {"cloth_bard":true,"trim_col":P["CRIM"]})
			_war_horse( 3.9, Y,-0.8,-0.10, P["HORSE_D"], true, P["WHITE"], ec, {"cloth_bard":true,"trim_col":P["CRIM"]})
			_banner(-6.4, Y, -4.8, 13.5, P["WHITE"], P["CRIM"])
		_: # venice_galley
			_sculpt_hull(Y, 19.6, 4.8, 2.2, P["WOOD"], P["WOOD_L"], P["CRIM"], M_WOOD, M_PLAIN)
			_tube(Vector3(0,Y+1.35,9.2), Vector3(0,Y+1.65,12.6), 0.65, 0.05, 8, P["BRONZE"], M_GOLD)
			for sx in [-1.0, 1.0]:
				for z_i in range(-5, 6, 2):
					_tube(Vector3(sx*2.1,Y+1.65,float(z_i)), Vector3(sx*5.6,Y+0.25,float(z_i)-0.8), 0.08, 0.13, 5, P["WOOD_D"], M_WOOD)
			_box(0.0, Y+3.45, -7.2, 4.0, 1.85, 3.8, P["CRIM"], M_WOOD)
			for lx in [-1.25, 0.0, 1.25]:
				_cyl(lx, Y+5.15, -8.85, 0.28, 0.24, 0.85, 6, P["GLOW"], M_GLOW)
			_cyl(0.0, Y+7.0, 0.6, 0.16, 0.26, 11.4, 8, P["WOOD_D"], M_WOOD)
			_curved_sail(0.0, Y+7.6, 1.15, 9.6, 7.6, 1.45, P["WHITE"], P["WOOD_D"], 0.16, false, true, true)
			_banner(0.0, Y+4.8, -8.6, 5.8, P["CRIM"], P["GOLD"])

	var mesh := ArrayMesh.new()
	for i in 5:
		if not _has_verts[i]: continue
		_sts[i].set_material(shared_mats[i])
		_sts[i].commit(mesh)
	return mesh
