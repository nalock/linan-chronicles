class_name LinanMetropolisBuilder
extends RefCounted
## 《临安风云：山河与沧溟》5倍扩容临安皇城与二十坊活态都城 3D 几何与路网生成器（Godot 4）
## 与网页版 linan_palace_city_3d.html 几何构造、五纵六横路网、14座石拱桥及避墙避河规则 100% 同源：
## - 凤凰山依山叠院三级台地皇城 + 四面红墙 + 和宁门唯一出入口 + 6大实时扩建工程
## - 20座宋代坊市 + 双运河（盐桥内河 z=-48 / 清波外河 z=-114）+ 14座石拱桥
## - 西湖苏堤三桥 + 湖心六层雷峰塔 + 钱塘五大码头船坞灯塔 + 四面木栅禁军大营（唯留南门）
## - 统一 ROAD_NODES(55) / ROAD_SEGS(81) / BRIDGES(14) 拓扑，严格保证皇帝与120市民绝不穿墙涉河！

const BUCKET_OPAQUE := 0
const BUCKET_ROOF   := 1
const BUCKET_WATER  := 2
const BUCKET_GOLD   := 3
const BUCKET_GLOW   := 4

const M_PLAIN  := 0
const M_BRICK  := 1
const M_ROOF   := 2
const M_WATER  := 3
const M_GOLD   := 4
const M_GLOW   := 5
const M_GROUND := 6
const M_CLOTH  := 7
const M_STEEL  := 8
const M_WIN    := 9

const CANAL_ZS := [-48.0, -114.0]

const BRIDGES := [
	# 盐桥内河五座跨河石拱桥（沿五条南北大街）
	{"x": -86.0, "z": -48.0, "len": 10.4, "w": 5.6, "rot": PI * 0.5},
	{"x": -46.0, "z": -48.0, "len": 10.4, "w": 6.4, "rot": PI * 0.5},
	{"x":   0.0, "z": -48.0, "len": 10.8, "w": 9.2, "rot": PI * 0.5},
	{"x":  48.0, "z": -48.0, "len": 10.4, "w": 6.4, "rot": PI * 0.5},
	{"x":  92.0, "z": -48.0, "len": 10.4, "w": 5.6, "rot": PI * 0.5},
	# 清波外河五座跨河石拱桥
	{"x": -86.0, "z": -114.0, "len": 10.4, "w": 5.6, "rot": PI * 0.5},
	{"x": -46.0, "z": -114.0, "len": 10.4, "w": 6.4, "rot": PI * 0.5},
	{"x":   0.0, "z": -114.0, "len": 10.8, "w": 9.2, "rot": PI * 0.5},
	{"x":  48.0, "z": -114.0, "len": 10.4, "w": 6.4, "rot": PI * 0.5},
	{"x":  92.0, "z": -114.0, "len": 10.4, "w": 5.6, "rot": PI * 0.5},
	# 西湖苏堤三拱桥（涌金口桥、断桥、映波桥）与湖心塔桥
	{"x":  -95.0, "z": -48.0, "len": 12.0, "w": 4.4, "rot": 0.0},
	{"x": -124.0, "z": -48.0, "len": 12.0, "w": 4.4, "rot": 0.0},
	{"x": -152.0, "z": -48.0, "len": 11.0, "w": 4.2, "rot": 0.0},
	{"x": -158.0, "z": -34.0, "len": 11.0, "w": 3.4, "rot": PI * 0.5},
]

const ZONES := {
	"daqing":   {"x":   0.0, "z":  94.0, "rx":   0.0, "rz":  84.0, "short": "大庆殿",       "name": "凤凰山·大庆殿与丹墀"},
	"chuigong": {"x":   0.0, "z":  64.0, "rx":   0.0, "rz":  56.0, "short": "垂拱殿",       "name": "凤凰山·垂拱殿（日常早朝）"},
	"shumi":    {"x": -34.0, "z":  64.0, "rx": -28.0, "rz":  56.0, "short": "枢密院沙盘",   "name": "西庑·枢密院（天下沙盘）"},
	"zizheng":  {"x":   0.0, "z":  38.0, "rx":   0.0, "rz":  32.0, "short": "资政殿",       "name": "中区·资政殿（御书房）"},
	"tiangong": {"x":  34.0, "z":  38.0, "rx":  28.0, "rz":  32.0, "short": "天工格物阁",   "name": "中区东·天工格物阁"},
	"funing":   {"x":   0.0, "z":  18.0, "rx":   0.0, "rz":  14.0, "short": "福宁/坤宁殿",  "name": "北区·福宁殿与坤宁殿"},
	"garden":   {"x": -38.0, "z":  22.0, "rx": -30.0, "rz":  22.0, "short": "御花园·澄碧亭","name": "西翼·后苑御花园与澄碧亭"},
	"airtower": {"x":  38.0, "z":  20.0, "rx":  32.0, "rz":  14.0, "short": "演武/飞艇塔",  "name": "东翼·崇政演武场 / 皇家飞艇塔"},
	"hening":   {"x":   0.0, "z":  -2.0, "rx":   0.0, "rz":  -2.0, "short": "和宁门",       "name": "和宁门（皇城北门·城宫交界）"},
	"yujie":    {"x":   0.0, "z": -26.0, "rx":   0.0, "rz": -26.0, "short": "十里御街·皇榜","name": "临安·十里御街与皇榜广场"},
	"qinghe":   {"x": -24.0, "z": -82.0, "rx": -46.0, "rz": -68.0, "short": "清河坊·樊楼",  "name": "临安·清河坊夜市与樊楼瓦舍"},
	"westlake": {"x": -132.0,"z": -48.0, "rx": -124.0,"rz": -48.0, "short": "西湖断桥·雷峰塔","name": "临安西·西湖苏堤断桥与雷峰塔影"},
	"arsenal":  {"x":  26.0, "z": -82.0, "rx":  48.0, "rz": -68.0, "short": "军器监·天工坊","name": "临安东·军器监与天工工业坊"},
	"shipyard": {"x": 112.0, "z": -68.0, "rx":  92.0, "rz": -68.0, "short": "钱塘皇家船坞", "name": "临安东·钱塘江码头与皇家船坞"},
	"camp":     {"x":  70.0, "z": -154.0,"rx":  70.0, "rz": -150.0,"short": "殿前司禁军营", "name": "临安东北·殿前司禁军大营"},
}

const P_BASE := {
	"TILE":       Color(0.18, 0.25, 0.34), "TILE_L":     Color(0.25, 0.33, 0.43),
	"TILE_G":     Color(0.12, 0.52, 0.41), "TILE_AU":    Color(0.76, 0.58, 0.20),
	"TILE_TERRA": Color(0.66, 0.33, 0.22),
	"VERM":       Color(0.72, 0.20, 0.16), "VERM_D":     Color(0.50, 0.14, 0.12),
	"CRIM":       Color(0.68, 0.14, 0.14),
	"WHITE":      Color(0.92, 0.90, 0.84), "PLASTER":    Color(0.87, 0.84, 0.77),
	"MARBLE":     Color(0.84, 0.82, 0.76), "SAND":       Color(0.74, 0.67, 0.50),
	"STONE":      Color(0.52, 0.53, 0.50), "STONE_D":    Color(0.36, 0.38, 0.39),
	"STONE_L":    Color(0.68, 0.67, 0.61),
	"WOOD":       Color(0.50, 0.33, 0.19), "WOOD_L":     Color(0.66, 0.48, 0.29),
	"WOOD_D":     Color(0.30, 0.19, 0.11), "BRICK_R":    Color(0.60, 0.28, 0.20),
	"GOLD":       Color(0.95, 0.78, 0.28), "BRONZE":     Color(0.62, 0.47, 0.24),
	"GLOW":       Color(1.00, 0.80, 0.38), "FIRE":       Color(0.98, 0.36, 0.12),
	"GRASS":      Color(0.50, 0.56, 0.30), "GRASS_L":    Color(0.58, 0.63, 0.34),
	"HILL":       Color(0.41, 0.49, 0.25), "ROCK":       Color(0.46, 0.47, 0.43),
	"LEAF":       Color(0.19, 0.37, 0.18), "LEAF_L":     Color(0.33, 0.52, 0.24),
	"WILLOW":     Color(0.55, 0.68, 0.31), "WILLOW_L":   Color(0.70, 0.79, 0.39),
	"MAPLE":      Color(0.84, 0.24, 0.14), "MAPLE_L":    Color(0.95, 0.41, 0.18),
	"SAKURA":     Color(0.93, 0.62, 0.70),
	"WATER":      Color(0.24, 0.56, 0.62), "LAKE":       Color(0.33, 0.65, 0.64),
	"LOTUS_G":    Color(0.24, 0.48, 0.24), "LOTUS_P":    Color(0.95, 0.56, 0.68),
	"ROAD":       Color(0.58, 0.56, 0.50), "ROAD_D":     Color(0.44, 0.43, 0.39),
	"COURT":      Color(0.68, 0.66, 0.60),
	"STEEL":      Color(0.64, 0.70, 0.76), "STEEL_D":    Color(0.30, 0.35, 0.41),
	"SAIL":       Color(0.92, 0.87, 0.74), "SONG_B":     Color(0.18, 0.36, 0.56),
	"JADE":       Color(0.16, 0.54, 0.44),
	"DARK":       Color(0.14, 0.15, 0.18), "SKIN":       Color(0.89, 0.74, 0.60),
	"SMOKE":      Color(0.84, 0.86, 0.88),
}

var P: Dictionary = {}
var _sts: Array[SurfaceTool] = []
var _has_verts: Array[bool] = [false, false, false, false, false]
var _lanterns: Array[Vector3] = []
var _smokes: Array[Vector3] = []

func _init() -> void:
	P = P_BASE.duplicate()
	for i in 5:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_sts.append(st)

# ============================================================================
# 1. 统一道路拓扑图与严格避墙避河寻路（与 HTML 原型 100% 一致）
# ============================================================================
static func build_road_graph() -> Dictionary:
	var nodes: Array[Dictionary] = []
	var node_map: Dictionary = {}
	var segs: Array[Dictionary] = []
	var adj: Array = []

	var add_n := func(id: String, x: float, z: float, area: String = "city") -> int:
		if node_map.has(id):
			return node_map[id]
		var idx := nodes.size()
		nodes.append({"id": id, "x": x, "z": z, "area": area})
		node_map[id] = idx
		adj.append([])
		return idx

	var add_e := func(id_a: String, id_b: String, w: float = 2.8, kind: String = "road") -> void:
		if not node_map.has(id_a) or not node_map.has(id_b):
			return
		var a: int = node_map[id_a]
		var b: int = node_map[id_b]
		var na: Dictionary = nodes[a]
		var nb: Dictionary = nodes[b]
		var length := Vector2(nb["x"] - na["x"], nb["z"] - na["z"]).length()
		var si := segs.size()
		segs.append({
			"a": a, "b": b,
			"ax": na["x"], "az": na["z"],
			"bx": nb["x"], "bz": nb["z"],
			"w": w, "len": length, "kind": kind
		})
		adj[a].append({"to": b, "seg": si, "len": length})
		adj[b].append({"to": a, "seg": si, "len": length})

	# 1. 凤凰山皇城内部路网（四面红墙围合，唯留和宁门 p_gate 出入！）
	add_n.call("p_gate", 0.0, -2.0, "palace")
	add_n.call("p_n0", 0.0, 14.0, "palace"); add_n.call("p_nw", -26.0, 14.0, "palace"); add_n.call("p_ne", 32.0, 14.0, "palace")
	add_n.call("p_g0", -30.0, 22.0, "palace"); add_n.call("p_g1", -38.0, 22.0, "palace")
	add_n.call("p_m0", 0.0, 32.0, "palace"); add_n.call("p_mw", -28.0, 32.0, "palace"); add_n.call("p_me", 28.0, 32.0, "palace")
	add_n.call("p_u0", 0.0, 56.0, "palace"); add_n.call("p_uw", -28.0, 56.0, "palace"); add_n.call("p_ue", 28.0, 56.0, "palace")
	add_n.call("p_t0", 0.0, 84.0, "palace"); add_n.call("p_tw", -28.0, 84.0, "palace"); add_n.call("p_te", 28.0, 84.0, "palace")

	add_e.call("p_gate", "p_n0", 3.4, "gate")
	add_e.call("p_n0", "p_m0", 3.4, "palace")
	add_e.call("p_m0", "p_u0", 3.6, "palace")
	add_e.call("p_u0", "p_t0", 4.0, "palace")
	add_e.call("p_nw", "p_n0", 2.6, "palace"); add_e.call("p_n0", "p_ne", 2.6, "palace")
	add_e.call("p_nw", "p_g0", 2.2, "palace"); add_e.call("p_g0", "p_g1", 1.6, "bridge")
	add_e.call("p_mw", "p_m0", 2.6, "palace"); add_e.call("p_m0", "p_me", 2.6, "palace")
	add_e.call("p_uw", "p_u0", 2.8, "palace"); add_e.call("p_u0", "p_ue", 2.8, "palace")
	add_e.call("p_tw", "p_t0", 2.8, "palace"); add_e.call("p_t0", "p_te", 2.8, "palace")
	add_e.call("p_nw", "p_mw", 2.4, "palace"); add_e.call("p_mw", "p_uw", 2.4, "palace"); add_e.call("p_uw", "p_tw", 2.4, "palace")
	add_e.call("p_ne", "p_me", 2.4, "palace"); add_e.call("p_me", "p_ue", 2.4, "palace"); add_e.call("p_ue", "p_te", 2.4, "palace")

	# 2. 临安京城五纵六横棋盘大街
	var xs := [-86.0, -46.0, 0.0, 48.0, 92.0]
	var zs := [-16.0, -34.0, -68.0, -96.0, -134.0, -176.0]
	for r in zs.size():
		for c in xs.size():
			add_n.call("g_%d_%d" % [c, r], xs[c], zs[r], "city")
	add_e.call("p_gate", "g_2_0", 4.4, "gate")
	for r in zs.size():
		for c in xs.size() - 1:
			add_e.call("g_%d_%d" % [c, r], "g_%d_%d" % [c + 1, r], 2.9, "road")
	for c in xs.size():
		var is_main := (c == 2)
		for r in zs.size() - 1:
			var crosses_canal := (r == 1 or r == 3)
			var w := (3.8 if is_main else 2.3) if crosses_canal else (5.0 if is_main else 3.0)
			add_e.call("g_%d_%d" % [c, r], "g_%d_%d" % [c, r + 1], w, "bridge" if crosses_canal else "road")

	# 3. 西湖苏堤长堤、涌金口桥、断桥、映波桥与雷峰塔岛支线
	add_n.call("wl_0", -86.0, -48.0, "lake")
	add_n.call("wl_1", -104.0, -48.0, "lake")
	add_n.call("wl_2", -124.0, -48.0, "lake")
	add_n.call("wl_3", -158.0, -48.0, "lake")
	add_n.call("wl_4", -176.0, -48.0, "lake")
	add_n.call("wl_isl", -158.0, -22.0, "lake")
	add_e.call("g_0_1", "wl_0", 2.4, "road")
	add_e.call("wl_0", "g_0_2", 2.4, "bridge")
	add_e.call("wl_0", "wl_1", 2.2, "bridge")
	add_e.call("wl_1", "wl_2", 2.0, "bridge")
	add_e.call("wl_2", "wl_3", 2.0, "bridge")
	add_e.call("wl_3", "wl_4", 2.0, "road")
	add_e.call("wl_3", "wl_isl", 1.6, "bridge")

	# 4. 殿前司禁军大营南门唯一入口
	add_n.call("camp_gate", 70.0, -134.0, "city")
	add_n.call("camp_in", 70.0, -150.0, "city")
	add_e.call("g_3_4", "camp_gate", 2.8, "road")
	add_e.call("camp_gate", "g_4_4", 2.8, "road")
	add_e.call("camp_gate", "camp_in", 2.8, "gate")

	# 5. 钱塘江主码头木栈道入口
	add_n.call("pier_1", 112.0, -68.0, "city")
	add_e.call("g_4_2", "pier_1", 2.2, "bridge")

	return {"nodes": nodes, "node_map": node_map, "segs": segs, "adj": adj}

static func _project_point_to_seg(x: float, z: float, s: Dictionary) -> Dictionary:
	var vx: float = s["bx"] - s["ax"]
	var vz: float = s["bz"] - s["az"]
	var l2 := vx * vx + vz * vz
	if l2 < 1e-6:
		l2 = 1.0
	var t := clampf(((x - s["ax"]) * vx + (z - s["az"]) * vz) / l2, 0.0, 1.0)
	var px: float = s["ax"] + vx * t
	var pz: float = s["az"] + vz * t
	return {"px": px, "pz": pz, "t": t, "d": Vector2(x - px, z - pz).length()}

static func project_to_road(graph: Dictionary, x: float, z: float) -> Dictionary:
	var segs: Array = graph["segs"]
	var best: Dictionary = {}
	var best_d := 1e18
	for i in segs.size():
		var s: Dictionary = segs[i]
		var pr := _project_point_to_seg(x, z, s)
		if pr["d"] < best_d:
			best_d = pr["d"]
			best = {"seg_idx": i, "seg": s, "px": pr["px"], "pz": pr["pz"], "t": pr["t"], "d": pr["d"]}
	return best

static func is_walkable_road(graph: Dictionary, x: float, z: float) -> bool:
	var segs: Array = graph["segs"]
	for s in segs:
		var pr := _project_point_to_seg(x, z, s)
		if pr["d"] <= s["w"]:
			return true
	return false

static func find_road_path(graph: Dictionary, x0: float, z0: float, x1: float, z1: float) -> Array[Vector2]:
	var st := project_to_road(graph, x0, z0)
	var gl := project_to_road(graph, x1, z1)
	var out: Array[Vector2] = []
	if st.is_empty() or gl.is_empty():
		return out
	if st["seg_idx"] == gl["seg_idx"]:
		out.append(Vector2(gl["px"], gl["pz"]))
		return out

	var nodes: Array = graph["nodes"]
	var adj: Array = graph["adj"]
	var n := nodes.size()
	var dist := PackedFloat64Array()
	dist.resize(n)
	var prev := PackedInt32Array()
	prev.resize(n)
	var vis := PackedByteArray()
	vis.resize(n)
	for i in n:
		dist[i] = 1e18
		prev[i] = -1
		vis[i] = 0

	var s0: Dictionary = st["seg"]
	dist[s0["a"]] = Vector2(st["px"] - s0["ax"], st["pz"] - s0["az"]).length()
	dist[s0["b"]] = Vector2(st["px"] - s0["bx"], st["pz"] - s0["bz"]).length()

	for _step in n:
		var u := -1
		var best_d := 1e18
		for i in n:
			if vis[i] == 0 and dist[i] < best_d:
				best_d = dist[i]
				u = i
		if u < 0:
			break
		vis[u] = 1
		for e in adj[u]:
			var nd: float = best_d + e["len"]
			var to_idx: int = e["to"]
			if nd < dist[to_idx]:
				dist[to_idx] = nd
				prev[to_idx] = u

	var s1: Dictionary = gl["seg"]
	var d_a: float = dist[s1["a"]] + Vector2(gl["px"] - s1["ax"], gl["pz"] - s1["az"]).length()
	var d_b: float = dist[s1["b"]] + Vector2(gl["px"] - s1["bx"], gl["pz"] - s1["bz"]).length()
	var cur: int = s1["a"] if d_a <= d_b else s1["b"]
	if dist[cur] >= 1e17:
		return out

	var chain: Array[Vector2] = []
	while cur != -1:
		chain.append(Vector2(nodes[cur]["x"], nodes[cur]["z"]))
		cur = prev[cur]
	chain.reverse()
	if Vector2(st["px"] - x0, st["pz"] - z0).length() > 0.3:
		chain.push_front(Vector2(st["px"], st["pz"]))
	chain.append(Vector2(gl["px"], gl["pz"]))
	return chain

static func terrain_height_at(x: float, z: float, is_bianjing: bool = false) -> float:
	var h1 := 0.6 if is_bianjing else 1.8
	var h2 := 1.0 if is_bianjing else 4.0
	var h3 := 1.4 if is_bianjing else 6.4
	if x > -56.5 and x < 56.5 and z > -1.0 and z < 112.0:
		if x > -35.2 and x < -28.4 and absf(z - 22.0) < 1.8:
			var u := (x - (-31.8)) / 6.2
			return h1 + 0.52 + cos(u * PI) * 1.65
		if z >= 78.0: return h3
		if z >= 74.0: return h2 + (h3 - h2) * ((z - 74.0) / 4.0)
		if z >= 44.0: return h2
		if z >= 40.0: return h1 + (h2 - h1) * ((z - 40.0) / 4.0)
		return h1
	for br in BRIDGES:
		var dx: float = x - br["x"]
		var dz: float = z - br["z"]
		var co := cos(-br["rot"])
		var si := sin(-br["rot"])
		var lx := dx * co - dz * si
		var lz := dx * si + dz * co
		if absf(lx) <= br["len"] * 0.52 and absf(lz) <= br["w"] * 0.56:
			var t := clampf(lx / br["len"], -0.5, 0.5)
			return 0.52 + cos(t * PI) * 1.85
	if x < -100.0 and absf(z + 48.0) < 2.6:
		return 0.68
	return 0.24

# ============================================================================
# 2. 共享 5 组 PBR 材质与底层网格基元（沿用 CityLandmarkBuilder 顺时针外法线规范）
# ============================================================================
static func create_materials(night_factor: float = 0.0) -> Array[Material]:
	var mats: Array[Material] = []

	# 0. BUCKET_OPAQUE: 像素颗粒草地斑驳 + 石板拼缝 + 砖墙肌理（含 sRGB->Linear 精准色彩还原！）
	var sh_opaque := Shader.new()
	sh_opaque.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 wpos;
varying vec3 wnrm;
float hash21(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 srgb = COLOR.rgb;
	vec3 base = pow(srgb, vec3(2.2));
	vec2 px_xz = floor(wpos.xz * 2.8);
	float n1 = hash21(px_xz);
	float n2 = hash21(floor(wpos.xz * 0.65));
	float up_mask = smoothstep(0.65, 0.92, wnrm.y);
	float grass_patch = (n1 - 0.5) * 0.22 + (n2 - 0.5) * 0.14;
	vec2 tile_uv = fract(wpos.xz * 0.55);
	float mortar = step(0.92, tile_uv.x) + step(0.92, tile_uv.y);
	float is_stone = step(abs(srgb.r - srgb.g), 0.055);
	float ground_mod = mix(grass_patch, -mortar * 0.16 + (n1 - 0.5) * 0.10, is_stone);
	vec2 wall_px = floor(vec2(wpos.x + wpos.z, wpos.y) * 3.0);
	float wall_n = (hash21(wall_px) - 0.5) * 0.16;
	float brick_row = step(0.88, fract(wpos.y * 1.45));
	float wall_mod = wall_n - brick_row * 0.10;
	ALBEDO = clamp(base * (1.0 + mix(wall_mod, ground_mod, up_mask)), vec3(0.01), vec3(0.95));
	ROUGHNESS = 0.88;
	METALLIC = 0.02;
}
"""
	var m_opaque := ShaderMaterial.new()
	m_opaque.shader = sh_opaque
	mats.append(m_opaque)

	# 1. BUCKET_ROOF: 宋式筒瓦垄沟 + 像素瓦楞层次 + 琉璃温润光泽
	var sh_roof := Shader.new()
	sh_roof.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 wpos;
varying vec3 wnrm;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	wnrm = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}
void fragment() {
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	float rib_x = sin(wpos.x * 11.5);
	float rib_z = sin(wpos.z * 11.5);
	float rib = mix(rib_x, rib_z, step(abs(wnrm.z), abs(wnrm.x)));
	float row_step = fract(wpos.y * 2.4);
	float tile_shade = rib * 0.14 + (step(0.86, row_step) * -0.14) + (row_step - 0.5) * 0.08;
	ALBEDO = clamp(base * (1.0 + tile_shade), vec3(0.01), vec3(0.95));
	ROUGHNESS = 0.38;
	METALLIC = 0.14;
	SPECULAR = 0.50;
}
"""
	var m_roof := ShaderMaterial.new()
	m_roof.shader = sh_roof
	mats.append(m_roof)

	# 2. BUCKET_WATER: 青碧江南水色 + 柔和波光流动与浅岸亮纹
	var sh_water := Shader.new()
	sh_water.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec3 base = pow(COLOR.rgb, vec3(2.2));
	float t = TIME * 0.9;
	float w1 = sin(wpos.x * 0.65 + t) * cos(wpos.z * 0.55 - t * 0.7);
	float w2 = sin((wpos.x + wpos.z) * 1.4 - t * 1.3);
	float foam = smoothstep(0.78, 0.97, w1 * 0.55 + w2 * 0.45);
	vec3 col = base + vec3(0.02, 0.04, 0.04) * w1 + vec3(0.16, 0.22, 0.22) * foam;
	ALBEDO = clamp(col, vec3(0.02), vec3(0.85));
	ROUGHNESS = 0.16;
	METALLIC = 0.10;
	SPECULAR = 0.65;
}
"""
	var m_water := ShaderMaterial.new()
	m_water.shader = sh_water
	mats.append(m_water)

	# 3. BUCKET_GOLD: 鎏金飞檐脊饰与宫殿牌匾
	var m_gold := StandardMaterial3D.new()
	m_gold.vertex_color_use_as_albedo = true
	m_gold.roughness = 0.28
	m_gold.metallic = 0.72
	mats.append(m_gold)

	# 4. BUCKET_GLOW: 宋式木格花窗 + 暖黄灯火（支持昼夜自发光平滑调节）
	var sh_glow := Shader.new()
	sh_glow.code = """
shader_type spatial;
uniform float night_factor = 0.0;
varying vec3 wpos;
void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}
void fragment() {
	vec2 g = fract(vec2(wpos.x + wpos.z, wpos.y) * 2.2);
	float mullion = max(step(0.84, g.x), step(0.84, g.y));
	vec3 warm = pow(COLOR.rgb, vec3(2.2));
	vec3 wood = vec3(0.06, 0.03, 0.015);
	ALBEDO = mix(warm, wood, mullion * 0.78);
	EMISSION = warm * (1.0 - mullion * 0.85) * mix(0.22, 2.2, night_factor);
	ROUGHNESS = 0.45;
}
"""
	var m_glow := ShaderMaterial.new()
	m_glow.shader = sh_glow
	m_glow.set_shader_parameter("night_factor", night_factor)
	mats.append(m_glow)

	return mats

func _bucket(mat_id: int) -> int:
	if mat_id == M_GLOW or mat_id == M_WIN: return BUCKET_GLOW
	if mat_id == M_GOLD: return BUCKET_GOLD
	if mat_id == M_WATER: return BUCKET_WATER
	if mat_id == M_ROOF or mat_id == M_STEEL: return BUCKET_ROOF
	return BUCKET_OPAQUE

func _push_tri(a: Vector3, b: Vector3, c: Vector3, col: Color, mat_id: int = 0, ao0: float = 1.0, ao1: float = 1.0, ao2: float = 1.0) -> void:
	var n := (b - a).cross(c - a)
	if n.length_squared() < 1e-10:
		return
	n = n.normalized()
	var bi := _bucket(mat_id)
	var st := _sts[bi]
	_has_verts[bi] = true
	st.set_normal(n); st.set_color(Color(col.r * ao0, col.g * ao0, col.b * ao0, 1.0)); st.add_vertex(a)
	st.set_normal(n); st.set_color(Color(col.r * ao2, col.g * ao2, col.b * ao2, 1.0)); st.add_vertex(c)
	st.set_normal(n); st.set_color(Color(col.r * ao1, col.g * ao1, col.b * ao1, 1.0)); st.add_vertex(b)

func _push_quad(a: Vector3, b: Vector3, c: Vector3, d: Vector3, col: Color, mat_id: int = 0, ao_b: float = 1.0, ao_t: float = 1.0) -> void:
	_push_tri(a, b, c, col, mat_id, ao_b, ao_b, ao_t)
	_push_tri(a, c, d, col, mat_id, ao_b, ao_t, ao_t)

func _box(cx: float, cy: float, cz: float, sx: float, sy: float, sz: float, col: Color, mat_id: int = 0, rot_y: float = 0.0, taper: float = 1.0) -> void:
	var hx := sx * 0.5; var hy := sy * 0.5; var hz := sz * 0.5
	var tx := hx * taper; var tz := hz * taper
	var co := cos(rot_y); var si := sin(rot_y)
	var raw := [
		Vector3(-hx, -hy, -hz), Vector3(hx, -hy, -hz), Vector3(hx, -hy, hz), Vector3(-hx, -hy, hz),
		Vector3(-tx,  hy, -tz), Vector3(tx,  hy, -tz), Vector3(tx,  hy, tz), Vector3(-tx,  hy, tz),
	]
	var p: Array[Vector3] = []
	for v in raw:
		p.append(Vector3(cx + v.x * co - v.z * si, cy + v.y, cz + v.x * si + v.z * co))
	_push_quad(p[3], p[2], p[6], p[7], col, mat_id, 0.80, 1.0)
	_push_quad(p[1], p[0], p[4], p[5], col, mat_id, 0.80, 1.0)
	_push_quad(p[2], p[1], p[5], p[6], col, mat_id, 0.80, 1.0)
	_push_quad(p[0], p[3], p[7], p[4], col, mat_id, 0.80, 1.0)
	_push_quad(p[7], p[6], p[5], p[4], col, mat_id, 1.0, 1.0)
	_push_quad(p[0], p[1], p[2], p[3], col, mat_id, 0.72, 0.72)

func _cyl(cx: float, cy: float, cz: float, rt: float, rb: float, h: float, seg: int, col: Color, mat_id: int = 0) -> void:
	var y0 := cy - h * 0.5
	var y1 := cy + h * 0.5
	for i in seg:
		var a0 := float(i) / float(seg) * TAU
		var a1 := float(i + 1) / float(seg) * TAU
		var c0 := cos(a0); var s0 := sin(a0); var c1 := cos(a1); var s1 := sin(a1)
		var b0 := Vector3(cx + rb * c0, y0, cz + rb * s0)
		var b1 := Vector3(cx + rb * c1, y0, cz + rb * s1)
		var t0 := Vector3(cx + rt * c0, y1, cz + rt * s0)
		var t1 := Vector3(cx + rt * c1, y1, cz + rt * s1)
		_push_quad(b0, b1, t1, t0, col, mat_id, 0.82, 1.0)
		if rt > 0.005:
			_push_tri(Vector3(cx, y1, cz), t1, t0, col, mat_id, 1.0, 1.0, 1.0)
		if rb > 0.005:
			_push_tri(Vector3(cx, y0, cz), b0, b1, col, mat_id, 0.72, 0.72, 0.72)

func _ellipsoid(cx: float, cy: float, cz: float, rx: float, ry: float, rz: float, seg_u: int, seg_v: int, col: Color, mat_id: int = 0, rot_y: float = 0.0) -> void:
	var co := cos(rot_y); var si := sin(rot_y)
	for iv in seg_v:
		var p0 := -PI * 0.5 + PI * float(iv) / float(seg_v)
		var p1 := -PI * 0.5 + PI * float(iv + 1) / float(seg_v)
		var ao0 := 0.74 + 0.26 * (float(iv) / float(seg_v))
		var ao1 := 0.74 + 0.26 * (float(iv + 1) / float(seg_v))
		for iu in seg_u:
			var u0 := TAU * float(iu) / float(seg_u)
			var u1 := TAU * float(iu + 1) / float(seg_u)
			var pts: Array[Vector3] = []
			for pair in [[p0, u0], [p0, u1], [p1, u1], [p1, u0]]:
				var pa: float = float(pair[0])
				var pb: float = float(pair[1])
				var lx: float = rx * cos(pa) * cos(pb)
				var ly: float = ry * sin(pa)
				var lz: float = rz * cos(pa) * sin(pb)
				pts.append(Vector3(cx + lx * co - lz * si, cy + ly, cz + lx * si + lz * co))
			if iv > 0:
				_push_tri(pts[0], pts[1], pts[2], col, mat_id, ao0, ao0, ao1)
			if iv < seg_v - 1:
				_push_tri(pts[0], pts[2], pts[3], col, mat_id, ao0, ao1, ao1)

func _beam(p0: Vector3, p1: Vector3, r: float, col: Color, mat_id: int = 0, seg: int = 5) -> void:
	var d := p1 - p0
	var length := d.length()
	if length < 1e-4:
		return
	var dir := d / length
	var up := Vector3.UP if absf(dir.y) < 0.92 else Vector3.RIGHT
	var side := dir.cross(up).normalized()
	var bitan := side.cross(dir).normalized()
	var r0: Array[Vector3] = []
	var r1: Array[Vector3] = []
	for i in seg:
		var a := float(i) / float(seg) * TAU
		var off := (side * cos(a) + bitan * sin(a)) * r
		r0.append(p0 + off)
		r1.append(p1 + off)
	for i in seg:
		var ni := (i + 1) % seg
		_push_quad(r0[i], r0[ni], r1[ni], r1[i], col, mat_id, 0.85, 1.0)
	for i in range(1, seg - 1):
		_push_tri(r0[0], r0[i + 1], r0[i], col, mat_id, 0.78, 0.78, 0.78)
		_push_tri(r1[0], r1[i], r1[i + 1], col, mat_id, 0.95, 0.95, 0.95)

# ============================================================================
# 3. 宋韵高精建筑组件（歇山飞檐、大殿台基、八角楼阁、宫墙和宁门、石拱桥、江南商铺）
# ============================================================================
func _palace_lantern(x: float, y: float, z: float, sc: float = 1.0) -> void:
	_cyl(x, y + 0.32 * sc, z, 0.04 * sc, 0.04 * sc, 0.30 * sc, 4, P["GOLD"], M_GOLD)
	_cyl(x, y + 0.16 * sc, z, 0.24 * sc, 0.28 * sc, 0.09 * sc, 6, P["GOLD"], M_GOLD)
	_ellipsoid(x, y - 0.08 * sc, z, 0.24 * sc, 0.28 * sc, 0.24 * sc, 6, 4, P["GLOW"], M_GLOW)
	_cyl(x, y - 0.35 * sc, z, 0.20 * sc, 0.12 * sc, 0.10 * sc, 6, P["GOLD"], M_GOLD)
	_lanterns.append(Vector3(x, y - 0.08 * sc, z))

func _song_roof(cx: float, base_y: float, cz: float, w: float, d: float, h: float, roof_col: Color, ridge_col: Color, rot_y: float = 0.0, lite: bool = false) -> void:
	var co := cos(rot_y); var si := sin(rot_y)
	var xform := func(lx: float, ly: float, lz: float) -> Vector3:
		return Vector3(cx + lx * co - lz * si, base_y + ly, cz + lx * si + lz * co)
	var hw := w * 0.5; var hd := d * 0.5
	var rw := maxf(w * 0.28, w - d * 0.62) * 0.5
	var lift := minf(h * 0.24, 0.42)
	var fl: Vector3 = xform.call(-hw, lift, hd); var fr: Vector3 = xform.call(hw, lift, hd)
	var bl: Vector3 = xform.call(-hw, lift, -hd); var br: Vector3 = xform.call(hw, lift, -hd)
	var fm: Vector3 = xform.call(0.0, lift * 0.12, hd * 1.01); var bm: Vector3 = xform.call(0.0, lift * 0.12, -hd * 1.01)
	var lm: Vector3 = xform.call(-hw * 1.01, lift * 0.12, 0.0); var rm: Vector3 = xform.call(hw * 1.01, lift * 0.12, 0.0)
	var rl: Vector3 = xform.call(-rw, h, 0.0); var rr: Vector3 = xform.call(rw, h, 0.0)
	var r_mid: Vector3 = xform.call(0.0, h * 1.015, 0.0)
	_push_quad(fl, fm, r_mid, rl, roof_col, M_ROOF, 0.88, 1.0)
	_push_quad(fm, fr, rr, r_mid, roof_col, M_ROOF, 0.88, 1.0)
	_push_quad(br, bm, r_mid, rr, roof_col, M_ROOF, 0.88, 1.0)
	_push_quad(bm, bl, rl, r_mid, roof_col, M_ROOF, 0.88, 1.0)
	_push_tri(bl, lm, rl, roof_col, M_ROOF, 0.88, 0.90, 1.0)
	_push_tri(lm, fl, rl, roof_col, M_ROOF, 0.90, 0.88, 1.0)
	_push_tri(fr, rm, rr, roof_col, M_ROOF, 0.88, 0.90, 1.0)
	_push_tri(rm, br, rr, roof_col, M_ROOF, 0.90, 0.88, 1.0)
	# 正脊与鸱吻
	_box(cx, base_y + h + 0.07, cz, rw * 2.0 + 0.34, 0.22, 0.26, ridge_col, M_GOLD, rot_y)
	for s in [-1.0, 1.0]:
		var sf: float = float(s)
		var px: float = cx + sf * rw * co
		var pz: float = cz + sf * rw * si
		_box(px, base_y + h + 0.30, pz, 0.28, 0.42, 0.30, ridge_col, M_GOLD, rot_y)
	if not lite:
		_box(cx, base_y - 0.14, cz, w * 0.94, 0.24, d * 0.94, P["WOOD_D"], M_PLAIN, rot_y)
		for pt in [fl, fr, bl, br]:
			var ptv: Vector3 = pt
			var rp: Vector3 = rl if ptv == fl or ptv == bl else rr
			_beam(rp, ptv, 0.09, ridge_col, M_ROOF, 4)

func _song_hall(cx: float, base_y: float, cz: float, w: float, d: float, story_h: float, tiers: int, roof_col: Color, wall_col: Color, rot_y: float = 0.0, plat_h: float = 0.9) -> void:
	var co := cos(rot_y); var si := sin(rot_y)
	var xform := func(lx: float, ly: float, lz: float) -> Vector3:
		return Vector3(cx + lx * co - lz * si, base_y + ly, cz + lx * si + lz * co)
	var cur_y := base_y
	if plat_h > 0.05:
		_box(cx, cur_y + plat_h * 0.24, cz, w + 3.0, plat_h * 0.48, d + 3.0, P["STONE_L"], M_BRICK, rot_y)
		_box(cx, cur_y + plat_h * 0.72, cz, w + 2.2, plat_h * 0.56, d + 2.2, P["MARBLE"], M_BRICK, rot_y)
		# 前后石阶
		var steps := maxi(3, int(round(plat_h * 3.0)))
		for s in steps:
			var frac := float(s + 1) / float(steps)
			var sy := plat_h * (1.0 - float(s) / float(steps))
			var sp: Vector3 = xform.call(0.0, sy * 0.5, d * 0.5 + 1.1 + frac * 1.45)
			_box(sp.x, sp.y, sp.z, minf(w * 0.38, 4.4), sy, 0.50, P["MARBLE"], M_BRICK, rot_y)
		cur_y += plat_h

	for t in tiers:
		var sc := pow(0.76, float(t))
		var tw := w * sc; var td := d * sc; var th := story_h * (1.0 if t == 0 else 0.84)
		_box(cx, cur_y + th * 0.5, cz, tw * 0.88, th, td * 0.86, wall_col, M_BRICK, rot_y)
		# 宫殿格子窗带与朱漆大门
		var bays := maxi(3, mini(7, int(floor(tw / 2.6))))
		for bi in bays:
			var bx := -tw * 0.37 + (float(bi) + 0.5) / float(bays) * tw * 0.74
			var is_center := (t == 0 and bi == (bays >> 1))
			for side in [1.0, -1.0]:
				var sf: float = float(side)
				var wp: Vector3 = xform.call(bx, cur_y - base_y + th * (0.42 if is_center else 0.50), sf * (td * 0.435 + 0.06))
				_box(wp.x, wp.y, wp.z, tw * 0.62 / float(bays), th * (0.76 if is_center else 0.52), 0.14, P["CRIM"] if is_center else P["GLOW"], M_PLAIN if is_center else M_WIN, rot_y)
		# 朱红檐柱
		var cols_n := maxi(4, int(round(tw / 2.8)))
		for i in cols_n:
			var lx := -tw * 0.46 + (float(i) / float(cols_n - 1)) * tw * 0.92
			for side in [-1.0, 1.0]:
				var sf: float = float(side)
				var pp: Vector3 = xform.call(lx, cur_y - base_y + th * 0.5, sf * td * 0.46)
				_cyl(pp.x, pp.y, pp.z, 0.15, 0.18, th, 6, P["VERM"], M_PLAIN)
		if t == 0:
			var bp: Vector3 = xform.call(0.0, cur_y - base_y + th * 0.86, td * 0.47 + 0.16)
			_box(bp.x, bp.y, bp.z, minf(tw * 0.28, 3.2), 0.72, 0.16, P["DARK"], M_PLAIN, rot_y)
			_box(bp.x, bp.y, bp.z, minf(tw * 0.26, 2.9), 0.56, 0.20, P["GOLD"], M_GOLD, rot_y)
			for side in [-1.0, 1.0]:
				var sf: float = float(side)
				var lp: Vector3 = xform.call(sf * minf(tw * 0.34, 3.2), cur_y - base_y + th * 0.74, td * 0.47 + 0.38)
				_palace_lantern(lp.x, lp.y, lp.z, 0.85)
		var is_top := (t == tiers - 1)
		_song_roof(cx, cur_y + th, cz, tw + 2.2, td + 2.2, (th * 0.76 if is_top else th * 0.48), roof_col, P["GOLD"], rot_y, false)
		cur_y += th + (0.65 if is_top else 0.48)

func _song_pagoda(cx: float, base_y: float, cz: float, radius: float, stories: int, sh: float, roof_col: Color, wall_col: Color) -> void:
	_cyl(cx, base_y + 0.55, cz, radius * 1.24, radius * 1.38, 1.1, 8, P["MARBLE"], M_BRICK)
	var cur_y := base_y + 1.1
	for i in stories:
		var sc := pow(0.86, float(i))
		var r := radius * sc; var h := sh * (1.0 - float(i) * 0.06)
		_cyl(cx, cur_y + h * 0.5, cz, r * 0.80, r * 0.84, h, 8, wall_col, M_BRICK)
		_cyl(cx, cur_y + h * 0.52, cz, r * 0.85, r * 0.85, h * 0.32, 8, P["GLOW"], M_WIN)
		_cyl(cx, cur_y + h + h * 0.24, cz, r * 0.52, r * 1.40, h * 0.48, 8, roof_col, M_ROOF)
		cur_y += h + h * 0.24
	_cyl(cx, cur_y + 1.05, cz, 0.06, 0.26, 2.1, 8, P["GOLD"], M_GOLD)

func _palace_wall(cx: float, base_y: float, cz: float, length: float, h: float, thick: float, rot_y: float, roof_col: Color, crenellated: bool = false) -> void:
	var co := cos(rot_y); var si := sin(rot_y)
	_box(cx, base_y + 0.45, cz, length + 0.2, 0.9, thick + 0.45, P["STONE_L"], M_BRICK, rot_y)
	_box(cx, base_y + h * 0.5 + 0.35, cz, length, h, thick, P["VERM_D"], M_BRICK, rot_y)
	if crenellated:
		var n := int(floor(length / 3.0))
		for i in n:
			var lx := -length * 0.5 + (float(i) + 0.5) * (length / float(n))
			_box(cx + lx * co, base_y + h + 0.65, cz + lx * si, 1.5, 0.65, thick * 0.55, P["VERM_D"], M_BRICK, rot_y)
	else:
		_box(cx, base_y + h + 0.55, cz, length + 0.3, 0.34, thick + 0.72, roof_col, M_ROOF, rot_y)

func _arch_bridge(cx: float, base_y: float, cz: float, length: float, w: float, rot_y: float) -> void:
	var co := cos(rot_y); var si := sin(rot_y)
	var xform := func(lx: float, ly: float, lz: float) -> Vector3:
		return Vector3(cx + lx * co - lz * si, base_y + ly, cz + lx * si + lz * co)
	var segs := 10
	for i in segs:
		var t0 := float(i) / float(segs) - 0.5
		var t1 := float(i + 1) / float(segs) - 0.5
		var tm := (t0 + t1) * 0.5
		var arch_y := cos(tm * PI) * 1.85
		var seg_l := length / float(segs) + 0.16
		var p: Vector3 = xform.call(tm * length, arch_y, 0.0)
		_box(p.x, p.y, p.z, seg_l, 0.46, w, P["MARBLE"], M_BRICK, rot_y)
		for side in [-1.0, 1.0]:
			var sf: float = float(side)
			var rp: Vector3 = xform.call(tm * length, arch_y + 0.58, sf * (w * 0.46))
			_box(rp.x, rp.y, rp.z, seg_l * 0.94, 0.58, 0.24, P["STONE_L"], M_BRICK, rot_y)
	for side in [-0.46, 0.46]:
		var sf: float = float(side)
		var ap: Vector3 = xform.call(sf * length, 0.2, 0.0)
		_box(ap.x, ap.y, ap.z, 1.4, 1.2, w + 0.6, P["STONE"], M_BRICK, rot_y)
	for side in [-1.0, 1.0]:
		var sf: float = float(side)
		var lp: Vector3 = xform.call(0.0, 2.75, sf * (w * 0.48))
		_palace_lantern(lp.x, lp.y, lp.z, 0.65)

func _paifang(cx: float, base_y: float, cz: float, w: float, h: float, rot_y: float = 0.0) -> void:
	var co := cos(rot_y); var si := sin(rot_y)
	for lx in [-w * 0.46, -w * 0.19, w * 0.19, w * 0.46]:
		var lxf: float = float(lx)
		var px: float = cx + lxf * co; var pz: float = cz + lxf * si
		_box(px, base_y + 0.45, pz, 0.90, 0.90, 0.90, P["MARBLE"], M_BRICK, rot_y)
		_cyl(px, base_y + h * 0.5, pz, 0.20, 0.24, h, 6, P["VERM"], M_PLAIN)
	_box(cx, base_y + h * 0.80, cz, w * 0.98, 0.54, 0.48, P["VERM"], M_PLAIN, rot_y)
	_box(cx, base_y + h * 0.93, cz, w * 0.34, 0.72, 0.26, P["GOLD"], M_GOLD, rot_y)
	_song_roof(cx, base_y + h + 0.15, cz, w * 0.44, 1.7, 0.88, P["TILE_G"], P["GOLD"], rot_y, true)
	for s in [-1.0, 1.0]:
		var sf: float = float(s)
		var px: float = cx + sf * w * 0.34 * co; var pz: float = cz + sf * w * 0.34 * si
		_song_roof(px, base_y + h * 0.83, pz, w * 0.30, 1.4, 0.65, P["TILE"], P["GOLD"], rot_y, true)

func _jiangnan_shop(cx: float, base_y: float, cz: float, w: float, d: float, floors: int, rot_y: float, opts: Dictionary) -> void:
	var fh := 2.45
	var total_h := float(floors) * fh
	var is_brick: bool = opts.get("brick", false)
	var is_tint: bool = opts.get("tint", false)
	var is_glaze: bool = opts.get("glaze", false)
	var is_closed: bool = opts.get("closed", false)
	var wall_col: Color = P["BRICK_R"] if is_brick else (P["PLASTER"] if is_tint else P["WHITE"])
	var roof_col: Color = P["TILE_G"] if is_glaze else (P["TILE_L"] if is_tint else P["TILE"])
	_box(cx, base_y + 0.16, cz, w + 0.4, 0.32, d + 0.4, P["STONE_L"], M_BRICK, rot_y)
	_box(cx, base_y + 0.32 + total_h * 0.5, cz, w, total_h, d, wall_col, M_BRICK, rot_y)
	# 马头墙
	var co := cos(rot_y); var si := sin(rot_y)
	if not is_brick:
		for s in [-1.0, 1.0]:
			var sf: float = float(s)
			var mx: float = cx + sf * (w * 0.51) * co; var mz: float = cz + sf * (w * 0.51) * si
			_box(mx, base_y + 0.32 + total_h * 0.55, mz, 0.28, total_h * 1.12, d * 1.02, P["WHITE"], M_BRICK, rot_y)
			_box(mx, base_y + 0.32 + total_h * 1.14, mz, 0.40, 0.18, d * 0.68, P["TILE"], M_ROOF, rot_y)
	# 底层商铺门面与二层格子窗
	var fx := cx - (d * 0.51) * si; var fz := cz + (d * 0.51) * co
	_box(fx, base_y + 0.32 + fh * 0.44, fz, w * 0.78, fh * 0.72, 0.16, P["WOOD_D"] if is_closed else P["GLOW"], M_PLAIN if is_closed else M_WIN, rot_y)
	if floors >= 2:
		_box(fx, base_y + 0.32 + fh * 1.48, fz, w * 0.72, fh * 0.46, 0.16, P["GLOW"], M_WIN, rot_y)
	_song_roof(cx, base_y + 0.32 + total_h, cz, w + 1.0, d + 1.0, 1.35, roof_col, P["STONE_L"], rot_y, true)
	if opts.get("scaffold", false):
		for s in [-1.0, 1.0]:
			var sf: float = float(s)
			var sx: float = cx + sf * (w * 0.56) * co - (d * 0.58) * si
			var sz: float = cz + sf * (w * 0.56) * si + (d * 0.58) * co
			_cyl(sx, base_y + total_h * 0.65, sz, 0.08, 0.10, total_h * 1.3, 4, P["WOOD_L"], M_PLAIN)
	if opts.get("lantern", false):
		var lx := cx - (d * 0.58) * si; var lz := cz + (d * 0.58) * co
		_palace_lantern(lx, base_y + fh * 0.92, lz, 0.62)
	if opts.get("banner", false):
		var bx := cx + (w * 0.42) * co - (d * 0.66) * si
		var bz := cz + (w * 0.42) * si + (d * 0.66) * co
		_box(bx, base_y + fh * 1.15, bz, 0.12, 1.35, 0.55, opts.get("banner_col", P["VERM"]), M_CLOTH, rot_y)

func _tree(x: float, y: float, z: float, sc: float, style: String) -> void:
	_cyl(x, y + 1.05 * sc, z, 0.16 * sc, 0.34 * sc, 2.2 * sc, 6, P["WOOD_D"], M_PLAIN)
	if style == "pine":
		_cyl(x, y + 2.25 * sc, z, 0.48 * sc, 1.78 * sc, 1.25 * sc, 7, P["LEAF"], M_PLAIN)
		_cyl(x + 0.18 * sc, y + 3.15 * sc, z - 0.12 * sc, 0.25 * sc, 1.35 * sc, 1.15 * sc, 7, P["LEAF_L"], M_PLAIN)
		_cyl(x - 0.10 * sc, y + 3.95 * sc, z + 0.08 * sc, 0.06 * sc, 0.85 * sc, 0.90 * sc, 6, P["LEAF"], M_PLAIN)
	elif style == "maple":
		# 烈焰红枫：主冠 + 错落橙红簇团，呼应参考图的明艳朱红点缀！
		_ellipsoid(x, y + 2.75 * sc, z, 1.72 * sc, 1.18 * sc, 1.72 * sc, 8, 5, P["MAPLE"], M_PLAIN)
		_ellipsoid(x + 0.78 * sc, y + 2.35 * sc, z - 0.42 * sc, 1.12 * sc, 0.86 * sc, 1.12 * sc, 7, 4, P["MAPLE_L"], M_PLAIN)
		_ellipsoid(x - 0.72 * sc, y + 2.45 * sc, z + 0.48 * sc, 1.05 * sc, 0.80 * sc, 1.05 * sc, 7, 4, P["MAPLE"], M_PLAIN)
		_ellipsoid(x + 0.12 * sc, y + 3.55 * sc, z + 0.10 * sc, 0.96 * sc, 0.72 * sc, 0.96 * sc, 7, 4, P["MAPLE_L"], M_PLAIN)
	elif style == "sakura":
		_ellipsoid(x, y + 2.68 * sc, z, 1.68 * sc, 1.15 * sc, 1.68 * sc, 8, 5, P["SAKURA"], M_PLAIN)
		_ellipsoid(x + 0.68 * sc, y + 2.32 * sc, z - 0.36 * sc, 1.08 * sc, 0.84 * sc, 1.08 * sc, 7, 4, P["SAKURA"], M_PLAIN)
	else:
		# 垂丝嫩柳：柔黄嫩绿树冠 + 6 束垂落柳帘，还原参考图滨水垂柳！
		_ellipsoid(x, y + 2.95 * sc, z, 1.78 * sc, 1.08 * sc, 1.78 * sc, 8, 5, P["WILLOW_L"], M_PLAIN)
		_ellipsoid(x, y + 2.35 * sc, z, 1.92 * sc, 0.92 * sc, 1.92 * sc, 8, 4, P["WILLOW"], M_PLAIN)
		for fi in 6:
			var ang := float(fi) / 6.0 * TAU + 0.35
			var fx := x + cos(ang) * 1.28 * sc
			var fz := z + sin(ang) * 1.28 * sc
			_box(fx, y + 1.48 * sc, fz, 0.42 * sc, 1.75 * sc, 0.42 * sc, P["WILLOW"] if fi % 2 == 0 else P["WILLOW_L"], M_PLAIN, ang, 0.65)

func _lotus_cluster(cx: float, y: float, cz: float, r: float, cnt: int) -> void:
	for i in cnt:
		var a := float(i) * 2.399
		var rr := r * sqrt(float(i + 1) / float(cnt))
		var lx := cx + cos(a) * rr; var lz := cz + sin(a) * rr
		_cyl(lx, y, lz, 0.42, 0.44, 0.06, 6, P["LOTUS_G"], M_PLAIN)
		if i % 3 == 0:
			_ellipsoid(lx, y + 0.16, lz, 0.22, 0.18, 0.22, 5, 3, P["LOTUS_P"], M_PLAIN)

func _incense_burner(x: float, y: float, z: float, sc: float = 1.0) -> void:
	_cyl(x, y + 0.32 * sc, z, 0.78 * sc, 0.95 * sc, 0.64 * sc, 8, P["MARBLE"], M_BRICK)
	_cyl(x, y + 1.05 * sc, z, 0.62 * sc, 0.54 * sc, 0.88 * sc, 8, P["BRONZE"], M_GOLD)
	_cyl(x, y + 1.56 * sc, z, 0.25 * sc, 0.56 * sc, 0.32 * sc, 8, P["GOLD"], M_GOLD)

func _market_stall(x: float, y: float, z: float, rot_y: float, col: Color) -> void:
	_box(x, y + 0.45, z, 2.6, 0.9, 1.3, P["WOOD"], M_PLAIN, rot_y)
	_box(x, y + 2.05, z, 2.9, 0.18, 1.8, col, M_CLOTH, rot_y)

func _wooden_cart(x: float, y: float, z: float, rot_y: float) -> void:
	_box(x, y + 0.65, z, 1.4, 0.7, 2.2, P["WOOD_L"], M_PLAIN, rot_y)
	_box(x, y + 1.15, z, 1.15, 0.48, 1.6, P["SAIL"], M_CLOTH, rot_y)

func _dock_warship(x: float, y: float, z: float, rot_y: float, ironclad: bool) -> void:
	var hull_col: Color = P["STEEL_D"] if ironclad else P["WOOD_D"]
	_box(x, y + 0.85, z, 4.0, 1.6, 13.5, hull_col, M_STEEL if ironclad else M_PLAIN, rot_y, 0.82)
	_box(x, y + 1.75, z, 3.3, 0.25, 11.5, P["WOOD_L"], M_PLAIN, rot_y)
	if ironclad:
		_box(x, y + 2.4, z - 1.2, 2.4, 1.2, 4.0, P["STEEL"], M_STEEL, rot_y)
		_cyl(x, y + 4.3, z - 1.5, 0.42, 0.48, 3.2, 8, P["DARK"], M_STEEL)
		_smokes.append(Vector3(x, y + 6.1, z - 1.5))
	else:
		for mz in [-2.6, 2.4]:
			_cyl(x, y + 4.6, z + mz, 0.10, 0.16, 6.2, 6, P["WOOD_D"], M_PLAIN)
			_box(x + 0.2, y + 4.8, z + mz, 0.14, 3.8, 3.0, P["SAIL"], M_CLOTH, rot_y + 0.18)

func _airship_mesh(x: float, y: float, z: float, rot_y: float, sc: float = 1.0) -> void:
	_ellipsoid(x, y, z, 6.6 * sc, 2.1 * sc, 2.2 * sc, 16, 10, P["SAIL"], M_CLOTH, rot_y)
	_box(x, y - 2.35 * sc, z, 3.2 * sc, 0.85 * sc, 1.1 * sc, P["WOOD_D"], M_PLAIN, rot_y)
	_box(x, y - 2.35 * sc, z, 2.6 * sc, 0.35 * sc, 1.18 * sc, P["GOLD"], M_GOLD, rot_y)

# ============================================================================
# 4. 组装完整的 5 倍临安皇城与二十坊活态都城 ArrayMesh
# ============================================================================
func build_metropolis(prosp: float, era_idx: int, policy: String, palace_levels: Dictionary, is_bianjing: bool = false, region_id: String = "linan") -> Dictionary:
	var eff_region := "bianjing" if is_bianjing else region_id
	var theme := RegionalCityTheme.get_theme(eff_region)
	P = P_BASE.duplicate()
	P["TILE"] = theme["roof_main"]
	P["TILE_L"] = (theme["roof_main"] as Color).lightened(0.10)
	P["TILE_G"] = theme["roof_accent"]
	P["WHITE"] = theme["wall_main"]
	P["PLASTER"] = (theme["wall_main"] as Color).darkened(0.06)
	P["VERM"] = theme["wall_trim"]
	P["ROAD"] = theme["street_col"]
	P["WATER"] = theme["water_col"]
	P["LAKE"] = (theme["water_col"] as Color).lightened(0.08)

	# --- A. 江南大地 + 西湖 + 钱塘江 + 双运河 ---
	_box(4.0, -1.0, -34.0, 480.0, 2.0, 380.0, P["GRASS"], M_GROUND)

	# 西湖与护堤、苏堤、六层雷峰塔
	_box(-164.0, 0.08, -61.0, 126.0, 0.25, 270.0, P["LAKE"], M_WATER)
	for seg in [[-196.0, -119.0], [-109.0, -53.0], [-43.0, 74.0]]:
		_box(-101.2, 0.38, (seg[0] + seg[1]) * 0.5, 1.8, 0.76, seg[1] - seg[0], P["STONE_L"], M_BRICK)
	_box(-140.0, 0.38, -48.0, 76.0, 0.56, 4.4, P["ROAD"], M_GROUND)
	_box(-140.0, 0.42, -50.2, 76.0, 0.62, 0.45, P["STONE_L"], M_BRICK)
	_box(-140.0, 0.42, -45.8, 76.0, 0.62, 0.45, P["STONE_L"], M_BRICK)
	for wx in [-108.0, -116.0, -134.0, -142.0, -166.0, -174.0]:
		_tree(wx, 0.66, -45.5, 1.05, "maple" if int(absf(wx)) % 4 == 0 else "willow")
		_tree(wx - 2.0, 0.66, -50.5, 1.0, "sakura" if int(absf(wx)) % 4 == 2 else "willow")
	_ellipsoid(-158.0, 0.1, -16.0, 14.5, 1.25, 12.5, 14, 6, P["SAND"], M_GROUND)
	_ellipsoid(-158.0, 0.25, -16.0, 12.8, 1.45, 10.8, 14, 6, P["GRASS_L"], M_GROUND)
	_song_pagoda(-158.0, 1.35, -16.0, 3.6, 6, 2.05, P["TILE_TERRA"], P["BRICK_R"])
	for tp in [[-166.0, -20.0], [-150.0, -21.0], [-165.0, -10.0], [-151.0, -9.0]]:
		_tree(tp[0], 0.9, tp[1], 1.1, "maple" if tp[0] < -158.0 else "willow")
	for lc in [[-114.0, -28.0, 4.2], [-130.0, -74.0, 4.8], [-116.0, -94.0, 4.0], [-146.0, 12.0, 4.4], [-178.0, -68.0, 5.0]]:
		_lotus_cluster(lc[0], 0.22, lc[1], lc[2], 8)

	# 钱塘江 + 捍海青石江堤 + 灯塔
	_box(172.0, 0.08, -41.0, 126.0, 0.25, 350.0, P["WATER"], M_WATER)
	for seg in [[-216.0, -119.0], [-109.0, -53.0], [-43.0, 134.0]]:
		_box(108.4, 0.64, (seg[0] + seg[1]) * 0.5, 3.2, 1.30, seg[1] - seg[0], P["STONE_L"], M_BRICK)
		_box(109.8, 1.36, (seg[0] + seg[1]) * 0.5, 0.45, 0.36, seg[1] - seg[0], P["MARBLE"], M_BRICK)
	_cyl(108.4, 4.6, -166.0, 1.25, 1.85, 9.0, 8, P["STONE_L"], M_BRICK)
	_cyl(108.4, 9.3, -166.0, 1.35, 1.35, 0.45, 8, P["MARBLE"], M_BRICK)
	_cyl(108.4, 10.3, -166.0, 0.96, 0.96, 1.5, 8, P["GLOW"], M_GLOW)
	_cyl(108.4, 11.5, -166.0, 0.10, 1.55, 1.2, 8, P["TILE_TERRA"], M_ROOF)

	# 双运河（盐桥内河 z=-48、清波外河 z=-114）+ 滨水沙石堤岸 + 夹岸垂柳红枫！
	for cz in CANAL_ZS:
		_box(4.0, 0.06, cz, 214.0, 0.22, 8.0, P["LAKE"], M_WATER)
		_box(4.0, 0.28, cz - 4.5, 212.0, 0.54, 1.15, P["SAND"], M_GROUND)
		_box(4.0, 0.28, cz + 4.5, 212.0, 0.54, 1.15, P["SAND"], M_GROUND)
		_box(4.0, 0.34, cz - 4.2, 212.0, 0.64, 0.65, P["STONE_L"], M_BRICK)
		_box(4.0, 0.34, cz + 4.2, 212.0, 0.64, 0.65, P["STONE_L"], M_BRICK)
		for cx_t in [-72.0, -58.0, -32.0, -18.0, 18.0, 34.0, 62.0, 78.0]:
			_tree(cx_t, 0.22, cz - 5.8, 1.02, "maple" if int(absf(cx_t)) % 3 == 0 else "willow")
			_tree(cx_t + 4.0, 0.22, cz + 5.8, 0.98, "willow" if int(absf(cx_t)) % 2 == 0 else "maple")

	# --- B. 凤凰山依山叠院三级皇城台地 ---
	var h1 := 0.6 if is_bianjing else 1.8
	var h2 := 1.0 if is_bianjing else 4.0
	var h3 := 1.4 if is_bianjing else 6.4
	_box(0.0, h1 * 0.5, 22.0, 112.0, h1, 46.0, P["HILL"], M_GROUND)
	_box(0.0, h2 * 0.5, 61.0, 110.0, h2, 34.0, P["HILL"], M_GROUND)
	_box(0.0, h3 * 0.5, 94.0, 108.0, h3, 32.0, P["HILL"], M_GROUND)
	_box(0.0, h2 * 0.5, 44.0, 110.4, h2 + 0.15, 0.9, P["STONE_L"], M_BRICK)
	_box(0.0, h3 * 0.5, 78.0, 108.4, h3 + 0.15, 0.9, P["STONE_L"], M_BRICK)
	for st_info in [[0.0, 10.0], [-28.0, 5.4], [28.0, 5.4]]:
		for s in 5:
			var sh1 := h1 + (h2 - h1) * (1.0 - float(s) / 5.0)
			_box(st_info[0], sh1 * 0.5, 43.6 - float(s) * 0.72, st_info[1], sh1, 0.78, P["MARBLE"], M_BRICK)
			var sh2 := h2 + (h3 - h2) * (1.0 - float(s) / 5.0)
			_box(st_info[0], sh2 * 0.5, 77.6 - float(s) * 0.72, st_info[1] + 0.6, sh2, 0.78, P["MARBLE"], M_BRICK)
	_box(0.0, h1 + 0.06, 22.0, 74.0, 0.14, 38.0, P["COURT"], M_BRICK)
	_box(0.0, h2 + 0.06, 60.0, 78.0, 0.14, 28.0, P["COURT"], M_BRICK)
	_box(0.0, h3 + 0.06, 92.0, 82.0, 0.14, 24.0, P["COURT"], M_BRICK)

	if not is_bianjing:
		for mtn in [[-46.0, 120.0, 26.0, 22.0, 16.0], [-14.0, 126.0, 30.0, 28.0, 18.0], [20.0, 124.0, 28.0, 25.0, 16.0], [52.0, 118.0, 24.0, 20.0, 15.0]]:
			_ellipsoid(mtn[0], 0.5, mtn[1], mtn[2], mtn[3], mtn[4], 10, 6, P["HILL"], M_GROUND)
		for pt in [[-38.0, 104.0, "pine"], [-20.0, 105.0, "maple"], [20.0, 105.0, "maple"], [38.0, 104.0, "pine"], [-48.0, 72.0, "willow"], [48.0, 72.0, "maple"], [-48.0, 48.0, "maple"], [48.0, 48.0, "willow"], [-16.0, 48.0, "maple"], [16.0, 48.0, "willow"]]:
			var ty := h3 if pt[1] > 78.0 else (h2 if pt[1] > 44.0 else h1)
			_tree(pt[0], ty, pt[1], 1.25, pt[2])

	# --- C. 四面红墙与翠瓦金脊和宁门 ---
	var at_lv: int = int(palace_levels.get("airship_tower", 0))
	var wall_h := 4.2 + float(at_lv) * 0.55
	var wall_roof: Color = P["TILE_G"]
	_palace_wall(-32.0, 0.0, -2.0, 48.0, wall_h, 2.4, 0.0, P["TILE"], true)
	_palace_wall( 32.0, 0.0, -2.0, 48.0, wall_h, 2.4, 0.0, P["TILE"], true)
	_palace_wall(-56.0, 0.0, 54.0, 112.0, wall_h, 2.4, PI * 0.5, P["TILE"], false)
	_palace_wall( 56.0, 0.0, 54.0, 112.0, wall_h, 2.4, PI * 0.5, P["TILE"], false)
	_palace_wall(  0.0, 0.0, 110.0, 114.0, wall_h, 2.4, 0.0, P["TILE"], false)
	_box(-6.0, 2.6, -2.0, 4.8, 5.2, 5.4, P["VERM_D"], M_BRICK)
	_box( 6.0, 2.6, -2.0, 4.8, 5.2, 5.4, P["VERM_D"], M_BRICK)
	_box( 0.0, 4.95, -2.0, 17.4, 1.4, 5.8, P["MARBLE"], M_BRICK)
	_box( 0.0, 4.00, -2.0, 7.2, 0.9, 5.3, P["VERM_D"], M_BRICK)
	_song_hall(0.0, 5.65, -2.0, 14.8, 4.8, 2.8, 2, wall_roof, P["VERM"], 0.0, 0.25)
	for cp in [[-56.0, -2.0], [56.0, -2.0], [-56.0, 110.0], [56.0, 110.0]]:
		_song_pagoda(cp[0], wall_h, cp[1], 2.8, 2, 2.0, P["TILE_TERRA"], P["VERM"])

	# --- D. 皇城核心五殿（翠绿琉璃金顶主殿 + 赭红宝塔 + 黛瓦配殿，完全呼应参考图配色！）---
	var roof_main: Color = P["TILE_AU"] if era_idx >= 3 else P["TILE_G"]
	_song_hall(0.0, h3, 96.0, 25.0, 13.6, 3.8, 3, roof_main, P["VERM"], 0.0, 2.4)
	_incense_burner(-8.0, h3 + 0.14, 85.0, 1.25); _incense_burner(8.0, h3 + 0.14, 85.0, 1.25)
	_song_hall(0.0, h2, 66.0, 19.6, 10.8, 3.3, 2, P["TILE_G"], P["VERM"], 0.0, 1.6)
	_incense_burner(-6.5, h2 + 0.14, 56.0, 1.0); _incense_burner(6.5, h2 + 0.14, 56.0, 1.0)
	_song_hall(0.0, h1, 39.0, 15.0, 8.6, 2.9, 2, P["TILE_G"], P["WHITE"], 0.0, 1.1)
	_song_hall(0.0, h1, 20.0, 13.8, 8.0, 2.7, 2, P["TILE_G"], P["VERM"], 0.0, 1.0)
	_song_hall(-17.0, h1, 19.0, 9.2, 6.4, 2.4, 1, P["TILE"], P["WHITE"], 0.0, 0.8)

	var war_lv: int = int(palace_levels.get("war_room", 1))
	var tg_lv: int = int(palace_levels.get("geology_hall", 1))
	var hr_lv: int = int(palace_levels.get("harem_wings", 1))
	var gd_lv: int = int(palace_levels.get("garden_med", 1))
	var hl_lv: int = int(palace_levels.get("foreign_hall", 0))

	_song_hall(38.0, h2, 64.0, 11.4, 7.6, 2.6, 2 if war_lv >= 2 else 1, P["TILE"], P["WHITE"], PI * 0.5, 0.9)
	_song_hall(-38.0, h2, 64.0, 11.4 + float(war_lv) * 1.6, 7.8, 2.6, mini(3, 1 + war_lv), P["TILE_G"] if war_lv >= 3 else P["TILE"], P["VERM"], -PI * 0.5, 1.0)
	_song_hall(38.0, h1, 38.0, 10.4 + float(tg_lv) * 1.8, 7.6, 2.6, mini(3, 1 + ((tg_lv + 1) >> 1)), P["TILE_G"] if tg_lv >= 3 else P["TILE"], P["BRICK_R"] if tg_lv >= 2 else P["WHITE"], PI * 0.5, 0.9)
	if tg_lv >= 2:
		_cyl(46.5, h1 + 4.0, 41.0, 0.55, 0.80, 8.0, 8, P["BRICK_R"], M_BRICK)
		_smokes.append(Vector3(46.5, h1 + 8.6, 41.0))

	_song_hall(17.0, h1, 19.0, 9.2, 6.4, 2.4, 2 if hr_lv >= 2 else 1, P["TILE"], P["WHITE"], 0.0, 0.8)
	if hr_lv >= 2:
		_song_hall(-38.0, h1, 38.0, 10.2, 6.8, 2.5, 2, P["TILE"], P["VERM"], -PI * 0.5, 0.8)
	# 后苑御花园与澄碧亭 + 曲桥
	var pond_r := 7.6 + float(gd_lv) * 1.1
	_cyl(-39.0, h1 + 0.18, 22.0, pond_r + 0.6, pond_r + 0.7, 0.42, 18, P["MARBLE"], M_BRICK)
	_cyl(-39.0, h1 + 0.22, 22.0, pond_r, pond_r, 0.36, 18, P["LAKE"], M_WATER)
	_lotus_cluster(-43.0, h1 + 0.40, 19.0, 2.4, 6)
	if gd_lv >= 1:
		_song_pagoda(-39.0, h1 + 0.35, 22.0, 2.5 + float(gd_lv) * 0.32, 2 if gd_lv >= 3 else 1, 2.2, P["TILE_G"] if gd_lv >= 2 else P["TILE"], P["VERM"])
	_arch_bridge(-31.8, h1 + 0.42, 22.0, 6.2, 2.4, 0.0)
	if hl_lv >= 1:
		_song_hall(-38.0, h3, 92.0, 10.6 + float(hl_lv) * 1.5, 7.8, 2.8, mini(3, hl_lv), P["TILE_G"], P["VERM"], -PI * 0.5, 1.1)
	_song_hall(38.0, h3, 92.0, 10.8, 7.6, 2.6, 2, P["TILE"], P["WHITE"], PI * 0.5, 1.0)
	_box(41.0, h1 + 0.14, 20.0, 15.0, 0.28, 13.0, P["COURT"], M_BRICK)
	if at_lv >= 2 or era_idx >= 3:
		_song_pagoda(42.0, h1, 20.0, 3.2, 3 if at_lv >= 3 else 2, 2.6, P["STEEL_D"], P["BRICK_R"])
		_cyl(42.0, h1 + 11.6, 20.0, 0.24, 0.54, 5.4, 8, P["GOLD"], M_GOLD)
		_airship_mesh(42.0, h1 + 16.8, 20.0, 0.35, 0.96)

	# --- E. 五纵六横大街、皇城御道与 14 座石拱桥 ---
	_box(0.0, h1 + 0.12, 18.0, 7.4, 0.16, 42.0, P["MARBLE"], M_BRICK)
	_box(0.0, h2 + 0.12, 60.0, 8.2, 0.16, 32.0, P["MARBLE"], M_BRICK)
	_box(0.0, h3 + 0.12, 86.0, 9.4, 0.16, 16.0, P["MARBLE"], M_BRICK)
	for hr in [[14.0, h1], [32.0, h1], [56.0, h2], [84.0, h3]]:
		_box(0.0, hr[1] + 0.11, hr[0], 62.0, 0.14, 4.8, P["MARBLE"], M_BRICK)
	for sx in [-28.0, 28.0]:
		_box(sx, h1 + 0.11, 28.0, 4.2, 0.14, 30.0, P["MARBLE"], M_BRICK)
		_box(sx, h2 + 0.11, 60.0, 4.2, 0.14, 32.0, P["MARBLE"], M_BRICK)
		_box(sx, h3 + 0.11, 84.0, 4.2, 0.14, 14.0, P["MARBLE"], M_BRICK)

	for ave in [[-86.0, 6.2], [-46.0, 6.8], [0.0, 11.4], [48.0, 6.8], [92.0, 6.2]]:
		var ax: float = ave[0]; var aw: float = ave[1]
		for zseg in [[-182.0, -119.0], [-109.0, -53.0], [-43.0, -2.0 if ax == 0.0 else -13.0]]:
			_box(ax, 0.12, (zseg[0] + zseg[1]) * 0.5, aw, 0.22, zseg[1] - zseg[0], P["ROAD"], M_GROUND)
			if ax == 0.0:
				_box(0.0, 0.16, (zseg[0] + zseg[1]) * 0.5, 4.4, 0.18, zseg[1] - zseg[0], P["COURT"], M_BRICK)
	for hz in [-16.0, -34.0, -68.0, -96.0, -134.0, -176.0]:
		_box(3.0, 0.12, hz, 186.0, 0.22, 6.2, P["ROAD"], M_GROUND)
	for br in BRIDGES:
		_arch_bridge(br["x"], 0.30, br["z"], br["len"], br["w"], br["rot"])
	for pz in [-22.0, -78.0, -104.0, -150.0]:
		_paifang(0.0, 0.16, pz, 12.6, 7.0, 0.0)
	if prosp >= 35.0:
		for m in [[-8.5, -24.0, PI * 0.5, P["VERM"]], [-8.5, -60.0, PI * 0.5, P["SONG_B"]], [8.5, -60.0, -PI * 0.5, P["GOLD"]], [-8.5, -126.0, PI * 0.5, P["JADE"]], [8.5, -126.0, -PI * 0.5, P["VERM"]]]:
			_market_stall(m[0], 0.16, m[1], m[2], m[3])
		for c in [[3.0, -28.0, 0.05], [-3.0, -62.0, PI], [3.0, -92.0, 0.0], [-3.0, -142.0, PI]]:
			_wooden_cart(c[0], 0.22, c[1], c[2])

	# --- F. 临安京城二十大坊市（完全落位街格内部，严格与道路分离）---
	var base_fl := 1 if prosp < 56.0 else (2 if prosp < 84.0 else 3)
	var is_closed := prosp < 26.0
	var is_building := (prosp >= 26.0 and prosp < 56.0)
	var trade_boost := 1 if policy == "trade" else 0
	var ind_boost := (1 if policy == "industry" else 0) + (1 if era_idx >= 2 else 0)
	var ban_cols: Array[Color] = [P["VERM"], P["SONG_B"], P["GOLD"], P["JADE"], P["CRIM"]]

	var place_ward := func(coords: Array, extra_fl: int, brick: bool, glaze: bool) -> void:
		for idx in coords.size():
			var c: Array = coords[idx]
			var fl := mini(3, maxi(1, base_fl + (1 if (idx % 3 == 0 and prosp > 48.0) else 0) + extra_fl))
			_jiangnan_shop(c[0], 0.15, c[1], c[2], c[3], fl, c[4], {
				"closed": is_closed and idx % 2 == 0,
				"scaffold": is_building and idx % 4 == 1,
				"lantern": prosp >= 40.0 and idx % 2 == 0,
				"banner": prosp >= 44.0 and idx % 3 == 0 and not brick,
				"banner_col": ban_cols[(idx + int(absf(c[0]))) % ban_cols.size()],
				"tint": idx % 3 == 1,
				"brick": brick,
				"glaze": glaze or (policy == "culture" and idx % 3 == 0),
			})

	# 坊群1：清河坊夜市 + 樊楼 (-24,-82) + 瓦舍戏台 (-24,-154)
	place_ward.call([[-14.0,-25.0,7.0,5.6,0.0],[-25.0,-25.0,7.4,5.8,0.0],[-36.0,-25.0,6.8,5.6,0.0]], trade_boost, false, false)
	_song_hall(-24.0, 0.15, -82.0, 13.4, 10.0, 2.9, mini(3, 1 + int(prosp / 34.0) + trade_boost), P["TILE"], P["VERM"], -PI * 0.5, 0.85)
	place_ward.call([[-14.0,-59.0,6.6,5.2,0.0],[-26.0,-59.0,7.0,5.2,0.0],[-37.0,-59.0,6.6,5.2,0.0],[-13.0,-82.0,5.8,5.0,PI*0.5],[-37.0,-82.0,5.8,5.0,-PI*0.5]], trade_boost, false, false)
	place_ward.call([[-14.0,-103.0,6.8,5.2,0.0],[-25.0,-103.0,7.2,5.2,0.0],[-36.0,-103.0,6.8,5.2,0.0]], trade_boost, false, false)
	_song_hall(-24.0, 0.15, -154.0, 13.4, 9.0, 2.7, 2, P["TILE_G"], P["VERM"], 0.0, 0.8)
	place_ward.call([[-14.0,-125.0,6.8,5.4,0.0],[-26.0,-125.0,7.2,5.4,0.0],[-37.0,-125.0,6.6,5.4,0.0],[-14.0,-166.0,7.0,5.4,0.0],[-26.0,-166.0,7.2,5.4,0.0],[-37.0,-166.0,6.8,5.4,0.0]], trade_boost, false, false)

	# 坊群2：西湖太学书院 (-66,-82) + 滨湖园林与江南民居
	_cyl(-66.0, 0.24, -25.0, 6.2, 6.2, 0.28, 14, P["LAKE"], M_WATER)
	_song_pagoda(-66.0, 0.35, -25.0, 2.4, 2, 1.9, P["TILE_G"], P["WHITE"])
	_song_hall(-66.0, 0.15, -82.0, 12.2, 8.6, 2.8, 2 if (policy == "culture" or prosp > 68.0) else 1, P["TILE_G"], P["WHITE"], -PI * 0.5, 0.8)
	place_ward.call([[-56.0,-59.0,6.6,5.2,0.0],[-74.0,-59.0,6.8,5.2,0.0],[-57.0,-103.0,6.8,5.2,0.0],[-73.0,-103.0,7.0,5.2,0.0],[-56.0,-125.0,6.8,5.4,0.0],[-67.0,-125.0,7.0,5.4,0.0],[-77.0,-125.0,6.4,5.4,0.0],[-56.0,-166.0,6.8,5.4,0.0],[-67.0,-166.0,7.0,5.4,0.0],[-77.0,-166.0,6.4,5.4,0.0]], 0, false, policy == "culture")

	# 坊群3：大宋中央银号 (+26,-25) + 军器监 (+26,-82) + 双焦炭高炉 + 官仓织造 (+26,-148)
	_song_hall(26.0, 0.15, -25.0, 11.6, 7.6, 2.8, 2, P["TILE"], P["WHITE"], PI * 0.5, 0.7)
	_box(26.0, 0.14, -82.0, 34.0, 0.18, 20.0, P["ROAD_D"], M_GROUND)
	_song_hall(26.0, 0.15, -82.0, 13.0, 9.0, 2.9, 2 if ind_boost > 0 else 1, P["STEEL_D"], P["BRICK_R"], PI * 0.5, 0.7)
	for fz in [-77.0, -87.0]:
		_cyl(14.0, 2.8, fz, 1.3, 1.9, 5.6, 8, P["BRICK_R"], M_BRICK)
		_box(14.0, 1.15, fz + 1.85, 1.15, 1.25, 0.35, P["FIRE"], M_GLOW)
		_cyl(14.0, 7.2, fz, 0.52, 0.80, 3.8, 8, P["DARK"], M_STEEL)
		_smokes.append(Vector3(14.0, 9.4, fz))
	place_ward.call([[25.0,-59.0,7.0,5.2,0.0],[38.0,-59.0,6.8,5.2,0.0],[14.0,-103.0,6.8,5.2,0.0],[26.0,-103.0,7.2,5.2,0.0],[38.0,-103.0,6.8,5.2,0.0]], 1 if ind_boost > 0 else 0, era_idx >= 1 or policy == "industry", false)
	_song_hall(26.0, 0.15, -148.0, 13.4, 8.6, 2.7, 2, P["TILE"], P["PLASTER"], 0.0, 0.75)
	place_ward.call([[14.0,-125.0,6.8,5.4,0.0],[26.0,-125.0,7.2,5.4,0.0],[38.0,-125.0,6.8,5.4,0.0],[14.0,-166.0,7.0,5.4,0.0],[26.0,-166.0,7.4,5.4,0.0],[38.0,-166.0,6.8,5.4,0.0]], 0, era_idx >= 2, false)

	# 坊群4：市舶司 (+70,-25) + 蕃坊圆顶商馆 + 钱塘五大码头船坞 + 四面木栅禁军大营
	_song_hall(70.0, 0.15, -25.0, 11.4, 7.6, 2.7, 2, P["TILE"], P["VERM"], PI * 0.5, 0.7)
	for dome in [[68.0, -74.0, P["LAKE"]], [68.0, -86.0, P["TILE_G"]]]:
		_box(dome[0], 2.1, dome[1], 8.8, 4.0, 8.0, P["WHITE"], M_BRICK)
		_box(dome[0], 1.6, dome[1] + 4.1, 2.4, 2.5, 0.32, P["GLOW"], M_WIN)
		_ellipsoid(dome[0], 4.6, dome[1], 3.1, 2.5, 3.1, 12, 6, dome[2], M_ROOF)
	place_ward.call([[58.0,-59.0,6.6,5.2,0.0],[81.0,-59.0,6.6,5.2,0.0],[60.0,-103.0,7.2,5.2,0.0],[78.0,-103.0,7.2,5.2,0.0]], trade_boost, false, false)

	for pz in [-28.0, -68.0, -94.0, -132.0, -156.0]:
		_box(116.0, 0.50, pz, 14.0, 0.40, 4.2, P["WOOD"], M_PLAIN)
	for gz in [-62.0, -74.0]:
		_cyl(120.0, 4.5, gz, 0.24, 0.30, 8.8, 6, P["WOOD_D"], M_PLAIN)
		_cyl(131.0, 4.5, gz, 0.24, 0.30, 8.8, 6, P["WOOD_D"], M_PLAIN)
		_box(125.5, 8.8, gz, 11.6, 0.48, 0.48, P["WOOD_D"], M_PLAIN)
	_dock_warship(126.0, 0.15, -68.0, 0.12, era_idx >= 3)
	if prosp >= 40.0:
		_dock_warship(128.0, 0.15, -94.0, -0.14, era_idx >= 3 and policy == "industry")
	if prosp >= 60.0:
		_dock_warship(127.0, 0.15, -136.0, 0.08, era_idx >= 3)

	# 禁军大营（四面完整木栅，唯留南门 x=70, z=-139 与路网连通！）
	_box(70.0, 0.22, -155.0, 32.0, 0.36, 32.0, P["ROAD_D"], M_GROUND)
	var px := 54.0
	while px <= 86.0:
		if absf(px - 70.0) > 3.6:
			_cyl(px, 1.2, -139.0, 0.04, 0.17, 2.4, 5, P["WOOD_D"], M_PLAIN)
		_cyl(px, 1.2, -171.0, 0.04, 0.17, 2.4, 5, P["WOOD_D"], M_PLAIN)
		px += 2.2
	var pz_c := -171.0
	while pz_c <= -139.0:
		_cyl(54.0, 1.2, pz_c, 0.04, 0.17, 2.4, 5, P["WOOD_D"], M_PLAIN)
		_cyl(86.0, 1.2, pz_c, 0.04, 0.17, 2.4, 5, P["WOOD_D"], M_PLAIN)
		pz_c += 2.2
	for wt in [[54.0,-139.0],[86.0,-139.0],[54.0,-171.0],[86.0,-171.0]]:
		_box(wt[0], 2.5, wt[1], 2.6, 4.8, 2.6, P["WOOD"], M_PLAIN)
		_song_roof(wt[0], 4.9, wt[1], 3.2, 3.2, 1.15, P["TILE"], P["GOLD"], 0.0, true)
	_song_hall(70.0, 0.35, -164.0, 12.6, 6.6, 2.7, 1, P["TILE"], P["VERM"], 0.0, 0.95)
	for tent in [[60.0,-145.0],[60.0,-153.0],[60.0,-161.0],[80.0,-145.0],[80.0,-153.0],[80.0,-161.0]]:
		_cyl(tent[0], 1.55, tent[1], 0.20, 2.45, 2.75, 8, P["SAIL"], M_CLOTH)

	# 城周林荫点缀
	for tree_item in [[-16.0,-8.0,"maple"],[16.0,-8.0,"sakura"],[-40.0,-8.0,"pine"],[40.0,-8.0,"maple"],[-70.0,-8.0,"willow"],[70.0,-8.0,"pine"],[-70.0,-186.0,"pine"],[-24.0,-186.0,"maple"],[24.0,-186.0,"pine"],[70.0,-186.0,"willow"]]:
		_tree(tree_item[0], 0.15, tree_item[1], 1.2, tree_item[2])

	# Phase 2：《清明上河图》高密度宋韵御街骑楼、布棚食摊、灯笼柱与码头市集细节
	_build_qingming_street_details(theme)

	var mesh := ArrayMesh.new()
	var surface_buckets: Array[int] = []
	for bi in 5:
		if _has_verts[bi]:
			_sts[bi].commit(mesh)
			surface_buckets.append(bi)
	return {
		"mesh": mesh,
		"surface_buckets": surface_buckets,
		"lanterns": _lanterns,
		"smokes": _smokes,
	}

func _build_qingming_street_details(theme: Dictionary) -> void:
	var awnings: Array = theme.get("awning_cols", [P["SONG_B"], P["VERM"], P["JADE"]])
	var idx := 0
	# 1. 十里御街两侧高密度挑檐布棚、食摊与朱漆灯笼柱（避开双运河桥口 z=-48, -114）
	for sz in [-18.0, -28.0, -36.0, -60.0, -70.0, -80.0, -90.0, -100.0, -126.0, -138.0, -150.0]:
		for side in [-1.0, 1.0]:
			var sx: float = side * 10.2
			var acol: Color = awnings[idx % awnings.size()]
			# 沿街彩色布棚挑檐 + 木柱
			_box(sx, 2.35, sz, 2.6, 0.16, 4.4, acol, M_CLOTH, side * 0.12)
			_cyl(sx - side * 1.1, 1.15, sz - 1.9, 0.11, 0.13, 2.3, 5, P["WOOD_D"], M_PLAIN)
			_cyl(sx - side * 1.1, 1.15, sz + 1.9, 0.11, 0.13, 2.3, 5, P["WOOD_D"], M_PLAIN)
			# 食摊/茶桌/瓷器柜台
			_box(sx + side * 0.35, 0.55, sz, 1.2, 0.92, 2.8, P["WOOD"], M_PLAIN)
			_box(sx + side * 0.35, 1.05, sz - 0.6, 0.55, 0.32, 0.55, P["WHITE"], M_PLAIN)
			_box(sx + side * 0.35, 1.05, sz + 0.7, 0.45, 0.28, 0.65, P["GOLD"], M_GOLD)
			# 挑杆宫灯柱（每两间设一座，夜色下成排亮起）
			if idx % 2 == 0:
				var lx: float = side * 7.6
				_cyl(lx, 2.2, sz, 0.10, 0.14, 4.4, 6, P["VERM_D"], M_PLAIN)
				_box(lx - side * 0.55, 4.2, sz, 1.2, 0.12, 0.12, P["WOOD_D"], M_PLAIN)
				_palace_lantern(lx - side * 1.0, 3.65, sz, 0.95)
			idx += 1

	# 2. 清河坊瓦舍与御街东市二层戏台茶楼加密点缀
	for vz in [-74.0, -88.0]:
		_song_hall(-16.5, 0.22, vz, 7.6, 5.8, 2.6, 2, P["TILE"], P["WHITE"], PI * 0.5, 0.4)
		_song_hall( 16.5, 0.22, vz, 7.6, 5.8, 2.6, 2, P["TILE_G"], P["WHITE"], -PI * 0.5, 0.4)
		_palace_lantern(-12.2, 4.5, vz, 1.1)
		_palace_lantern( 12.2, 4.5, vz, 1.1)

	# 3. 盐桥内河与钱塘码头货箱、丝绸捆包与系船石桩
	for mz in [-56.0, -68.0, -82.0, -94.0]:
		_box(104.5, 0.72, mz, 1.8, 1.1, 2.2, P["WOOD_L"], M_PLAIN)
		_box(104.8, 1.48, mz + 0.3, 1.2, 0.72, 1.2, P["SAIL"], M_CLOTH)
		_cyl(107.2, 0.9, mz - 1.5, 0.16, 0.20, 1.5, 6, P["STONE_D"], M_BRICK)

