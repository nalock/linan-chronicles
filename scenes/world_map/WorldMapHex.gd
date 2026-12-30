extends Node3D
## 《临安风云：山河与沧溟》HD-2D 3D 大舆图 × 陆海空六角格战略战棋核心引擎（Godot 4.8 深度战棋版）
## 完整实装：
## - A1: 选中宋军 3D 军团 BFS 高亮可行军格与射程敌标，支持【先移动后攻击】、平滑沿路行军动画与撤回行军
## - A2: 完整兵种克制（步克骑/骑克远/炮克城/潜克舰/空制陆）、地形防御加成、补给线断粮判定、3D 弹道炮火爆炸与飘字伤害
## - A3: 城池征兵、老兵跨时代 3D 换装升级、就地休整补员
## - A4: 敌方多格 BFS 战略 AI（蒙古南下围攻襄阳/两淮、多国外交、敌都增援）与 Tab 快速轮切未行动部队
## - A5: 破城换旗与北方光复/尤里卡/异域后宫战后事件触发

signal unit_selected(unit_info: Dictionary)
signal unit_deselected()
signal combat_logged(entry: String)
signal battle_sequence_started(payload: Dictionary)

const BOARD_RAW_W := 325.2
const X_SCALE := 0.68 # 修正六角格横向拉伸：使每个六角格还原为正六边形（1.155:1），全图比例还原为 1.88:1
const BOARD_W := BOARD_RAW_W * X_SCALE
const BOARD_D := 117.25
const PX_SCALE := 20.0
const STEP_X := 39.0
const STEP_Y := 23.0

var cols: int = 166
var rows: int = 100
var factions: Dictionary = {}
var cities: Array = []
var city_by_id: Dictionary = {}
var city_by_hex: Dictionary = {}
var routes: Array = []
var computed_route_paths: Array[Dictionary] = []
var geo_features: Array = []
var city_nodes: Dictionary = {}
var city_labels: Dictionary = {}

var camera: Camera3D
var cam_pivot: Node3D
var sun_light: DirectionalLight3D
var world_env: WorldEnvironment
var shared_mats: Array[StandardMaterial3D] = []
var light_mode: int = 0

var cam_dist: float = 42.0
const TILT_PITCH := -58.0
var _cached_env: Environment
var dragging_pan: bool = false
var drag_moved: bool = false
var drag_start := Vector2.ZERO
var last_mouse := Vector2.ZERO
var show_geo: bool = true
var geo_root: Node3D

var faction_style_idx: Dictionary = {
	"song": 0, "dali": 0, "goryeo": 0, "ryukyu": 0, "dai_viet": 0, "tibet": 0,
	"japan": 1,
	"mongol": 2, "chagatai": 2, "golden_horde": 2,
	"arab": 3, "ilkhan": 3, "rum": 3,
	"india": 4,
	"champa": 5, "srivijaya": 5, "java": 5, "burma": 5,
	"africa": 6,
	"byzantium": 7, "venice": 7, "europe": 7
}

var hex_grid: Array = []
var living_world: LivingWorld3D
var units_root: Node3D
var unit_mesh_cache: Dictionary = {}
var unit_records: Array[Dictionary] = []
var _unit_time: float = 0.0

# 战棋选中、BFS 路径、撤回状态与 3D 特效池
var selected_unit_idx: int = -1
var reachable_hexes: Dictionary = {} # "q,r" -> Vector2i
var reachable_parent: Dictionary = {} # "q,r" -> parent "q,r"
var attackable_hexes: Dictionary = {} # "q,r" -> Vector2i
var _undo_origin: Vector2i = Vector2i(-1, -1)
var _can_undo_move: bool = false

var highlight_root: Node3D
var vfx_root: Node3D
var _move_mat: StandardMaterial3D
var _atk_mat: StandardMaterial3D
var _sel_mat: StandardMaterial3D
var _proj_mat: StandardMaterial3D
var _boom_mat: StandardMaterial3D

var _march_anims: Array[Dictionary] = []
var _projectiles: Array[Dictionary] = []
var _explosions: Array[Dictionary] = []
var _float_texts: Array[Dictionary] = []

const TERRAIN_NAMES := {
	0: "深海", 1: "近海/大江", 2: "荒漠", 3: "平原", 4: "草原",
	5: "丘陵", 6: "密林", 7: "峻岭", 8: "雪峰", 9: "湿地", 10: "农田", 11: "城池"
}

func _ready() -> void:
	_load_data()
	shared_mats = CityLandmarkBuilder.create_shared_materials()
	_setup_lighting_and_camera()
	_build_crisp_pixel_hex_board()
	_build_all_3d_cities()
	_init_highlight_and_vfx()
	_build_all_3d_units()
	_build_3d_routes()
	_build_geo_labels()
	_build_living_world()
	if not EventBus.invasion_wave_spawned.is_connected(_on_invasion_wave_spawned):
		EventBus.invasion_wave_spawned.connect(_on_invasion_wave_spawned)

func _load_data() -> void:
	var hpath := "res://data/hex_world_map.json"
	if FileAccess.file_exists(hpath):
		var hp = JSON.parse_string(FileAccess.open(hpath, FileAccess.READ).get_as_text())
		if typeof(hp) == TYPE_DICTIONARY:
			hex_grid = hp.get("grid", [])
	var wpath := "res://data/world_map_data.json"
	if FileAccess.file_exists(wpath):
		var wp = JSON.parse_string(FileAccess.open(wpath, FileAccess.READ).get_as_text())
		if typeof(wp) == TYPE_DICTIONARY:
			factions = wp.get("factions", {})
			cities = wp.get("cities", [])
			routes = wp.get("routes", [])
	var gpath := "res://data/geo_features.json"
	if FileAccess.file_exists(gpath):
		var gp = JSON.parse_string(FileAccess.open(gpath, FileAccess.READ).get_as_text())
		if typeof(gp) == TYPE_DICTIONARY:
			geo_features = gp.get("features", [])

	for c in cities:
		var cid := str(c.get("id", ""))
		var city_owner := str(GameState.city_owners.get(cid, str(c.get("faction", "song"))))
		c["owner"] = city_owner
		c["hp"] = 180 if str(c.get("tier", "")) == "T4" else (130 if str(c.get("tier", "")) == "T3" else 90)
		c["max_hp"] = int(c["hp"])
		GameState.city_owners[cid] = city_owner
		city_by_id[cid] = c
		city_by_hex["%d,%d" % [int(c.get("q", 0)), int(c.get("r", 0))]] = c

func _build_living_world() -> void:
	living_world = LivingWorld3D.new()
	add_child(living_world)
	living_world.setup(hex_grid, cities, routes, hex_to_world, computed_route_paths)

func _setup_lighting_and_camera() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.11, 0.24, 0.34)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.88, 0.92, 0.86)
	env.ambient_light_energy = 0.78
	env.fog_enabled = true
	env.fog_light_color = Color(0.72, 0.82, 0.80)
	env.fog_density = 0.0028
	env.glow_enabled = true
	env.glow_intensity = 0.26
	env.glow_bloom = 0.10
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.20
	env.adjustment_contrast = 1.08
	world_env = WorldEnvironment.new()
	_cached_env = env
	world_env.environment = null
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-46, 34, 0)
	sun_light.light_color = Color(1.0, 0.95, 0.84)
	sun_light.light_energy = 1.15
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_max_distance = 260.0
	add_child(sun_light)

	cam_pivot = Node3D.new()
	cam_pivot.position = hex_to_world(128, 32) # 默认聚焦襄阳—临安中原前线
	add_child(cam_pivot)

	camera = Camera3D.new()
	camera.fov = 38.0
	camera.far = 650.0
	cam_pivot.add_child(camera)
	_update_camera()

func set_env_active(active: bool) -> void:
	if world_env:
		world_env.environment = _cached_env if active else null

func zoom_in() -> void:
	cam_dist = clampf(cam_dist * 0.82, 8.0, 185.0)
	_update_camera()

func zoom_out() -> void:
	cam_dist = clampf(cam_dist * 1.22, 8.0, 185.0)
	_update_camera()

func focus_linan() -> void:
	cam_pivot.position = hex_to_world(133, 33)
	cam_dist = 36.0
	_update_camera()

func focus_world_overview() -> void:
	cam_pivot.position = Vector3(8.0, 0.0, -4.0)
	cam_dist = 135.0
	_update_camera()

func focus_on_hex(q: int, r: int) -> void:
	cam_pivot.position = hex_to_world(q, r)
	cam_dist = clampf(cam_dist, 18.0, 42.0)
	_update_camera()

func _init_highlight_and_vfx() -> void:
	highlight_root = Node3D.new()
	add_child(highlight_root)
	vfx_root = Node3D.new()
	add_child(vfx_root)

	_move_mat = StandardMaterial3D.new()
	_move_mat.albedo_color = Color(0.24, 0.90, 0.96, 0.54)
	_move_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_move_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_atk_mat = StandardMaterial3D.new()
	_atk_mat.albedo_color = Color(0.98, 0.24, 0.20, 0.68)
	_atk_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_atk_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_sel_mat = StandardMaterial3D.new()
	_sel_mat.albedo_color = Color(1.0, 0.86, 0.22, 0.82)
	_sel_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_sel_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

	_proj_mat = StandardMaterial3D.new()
	_proj_mat.albedo_color = Color(1.0, 0.82, 0.24)
	_proj_mat.emission_enabled = true
	_proj_mat.emission = Color(1.0, 0.52, 0.12)
	_proj_mat.emission_energy_multiplier = 2.8

	_boom_mat = StandardMaterial3D.new()
	_boom_mat.albedo_color = Color(1.0, 0.45, 0.14, 0.85)
	_boom_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_boom_mat.emission_enabled = true
	_boom_mat.emission = Color(1.0, 0.62, 0.18)
	_boom_mat.emission_energy_multiplier = 3.2

func cycle_lighting() -> void:
	light_mode = (light_mode + 1) % 3
	var env := _cached_env
	if env == null:
		return
	var glow_mat: StandardMaterial3D = shared_mats[CityLandmarkBuilder.BUCKET_GLOW]
	if light_mode == 0:
		sun_light.rotation_degrees = Vector3(-52, 30, 0)
		sun_light.light_color = Color(0.98, 0.99, 1.0)
		sun_light.light_energy = 1.05
		env.ambient_light_color = Color(0.84, 0.91, 0.98)
		env.ambient_light_energy = 0.74
		env.background_color = Color(0.08, 0.20, 0.34)
		glow_mat.emission_energy_multiplier = 1.45
		EventBus.toast_message.emit("☀️ 已切换至【青绿白昼】光照")
	elif light_mode == 1:
		sun_light.rotation_degrees = Vector3(-26, 62, 0)
		sun_light.light_color = Color(1.0, 0.62, 0.34)
		sun_light.light_energy = 1.60
		env.ambient_light_color = Color(0.66, 0.44, 0.48)
		env.ambient_light_energy = 0.56
		env.background_color = Color(0.14, 0.09, 0.14)
		glow_mat.emission_energy_multiplier = 2.40
		EventBus.toast_message.emit("🌇 已切换至【黄昏鎏金】光照")
	else:
		sun_light.rotation_degrees = Vector3(-52, -32, 0)
		sun_light.light_color = Color(0.42, 0.58, 0.92)
		sun_light.light_energy = 0.62
		env.ambient_light_color = Color(0.20, 0.28, 0.48)
		env.ambient_light_energy = 0.42
		env.background_color = Color(0.02, 0.05, 0.12)
		glow_mat.emission_energy_multiplier = 3.80
		EventBus.toast_message.emit("🌙 已切换至【夜景灯火】万家灯火模式")

func _update_camera() -> void:
	if camera == null:
		return
	var pr := deg_to_rad(TILT_PITCH)
	camera.position = Vector3(0.0, -sin(pr) * cam_dist, cos(pr) * cam_dist)
	camera.look_at(cam_pivot.position, Vector3.UP)

func hex_to_world(q: int, r: int) -> Vector3:
	var px := float(q) * STEP_X + (STEP_X * 0.5 if (r & 1) == 1 else 0.0) + 20.0
	var py := float(r) * STEP_Y + 34.0
	return Vector3((px / PX_SCALE - BOARD_RAW_W * 0.5) * X_SCALE, 0.0, py / PX_SCALE - BOARD_D * 0.5)

func world_to_hex(wpos: Vector3) -> Vector2i:
	var px := (wpos.x / X_SCALE + BOARD_RAW_W * 0.5) * PX_SCALE
	var py := (wpos.z + BOARD_D * 0.5) * PX_SCALE
	var r := clampi(int(round((py - 34.0) / STEP_Y)), 0, rows - 1)
	var offset := STEP_X * 0.5 if (r & 1) == 1 else 0.0
	var q := clampi(int(round((px - 20.0 - offset) / STEP_X)), 0, cols - 1)
	return Vector2i(q, r)

func hex_distance(q1: int, r1: int, q2: int, r2: int) -> int:
	var x1 := q1 - ((r1 - (r1 & 1)) >> 1)
	var z1 := r1
	var y1 := -x1 - z1
	var x2 := q2 - ((r2 - (r2 & 1)) >> 1)
	var z2 := r2
	var y2 := -x2 - z2
	return (absi(x1 - x2) + absi(y1 - y2) + absi(z1 - z2)) >> 1

func hex_neighbors(q: int, r: int) -> Array[Vector2i]:
	var dirs: Array = [[1,0],[-1,0],[0,-1],[1,-1],[0,1],[1,1]] if (r & 1) == 1 else [[1,0],[-1,0],[-1,-1],[0,-1],[-1,1],[0,1]]
	var out: Array[Vector2i] = []
	for d in dirs:
		var nq := q + int(d[0])
		var nr := r + int(d[1])
		if nq >= 0 and nq < cols and nr >= 0 and nr < rows:
			out.append(Vector2i(nq, nr))
	return out

func get_terrain_id(q: int, r: int) -> int:
	if r < 0 or r >= hex_grid.size():
		return 0
	var row_v = hex_grid[r]
	if typeof(row_v) == TYPE_STRING:
		var s := str(row_v)
		if q < 0 or q >= s.length():
			return 0
		var ch: String = s[q]
		return int(ch.hex_to_int())
	if typeof(row_v) == TYPE_ARRAY and q >= 0 and q < row_v.size():
		return int(row_v[q])
	return 0

func get_terrain_name(q: int, r: int) -> String:
	if city_by_hex.has("%d,%d" % [q, r]):
		return "城池（防+25%）"
	var tid := get_terrain_id(q, r)
	var base := str(TERRAIN_NAMES.get(tid, "平原"))
	if tid == 7 or tid == 8: return base + "（防+30%）"
	if tid == 5 or tid == 6: return base + "（防+15%）"
	return base

func _is_water_tid(tid: int) -> bool:
	return tid == 0 or tid == 1

func _move_cost(domain: String, q: int, r: int) -> int:
	if domain == "air":
		return 1
	var tid := get_terrain_id(q, r)
	var is_w := _is_water_tid(tid)
	if domain == "sea":
		if is_w or city_by_hex.has("%d,%d" % [q, r]):
			return 1
		return 99
	if is_w:
		return 99
	if tid == 7 or tid == 8:
		return 2
	return 1

var _board_mat: ShaderMaterial
var _always_show_grid: bool = false

func _build_crisp_pixel_hex_board() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(BOARD_W, BOARD_D)
	pm.subdivide_width = 160
	pm.subdivide_depth = 96
	mi.mesh = pm

	var sh: Shader = load("res://shaders/world_qianli_jiangshan.gdshader")
	var alb_tex := SongTheme.load_texture("res://assets/maps/hex_board_hd2d.png")
	var mask_tex := SongTheme.load_texture("res://assets/maps/world_relief_mask.png")
	if sh != null and alb_tex != null and mask_tex != null:
		_board_mat = ShaderMaterial.new()
		_board_mat.shader = sh
		_board_mat.set_shader_parameter("albedo_tex", alb_tex)
		_board_mat.set_shader_parameter("relief_mask_tex", mask_tex)
		_board_mat.set_shader_parameter("relief_height", 3.4)
		_board_mat.set_shader_parameter("hex_grid_alpha", 0.0)
		_board_mat.set_shader_parameter("grid_cols", 166.0)
		_board_mat.set_shader_parameter("grid_rows", 100.0)
		mi.material_override = _board_mat
	else:
		var mat := StandardMaterial3D.new()
		mat.albedo_texture = alb_tex
		mat.albedo_color = Color(0.92, 0.99, 0.96)
		mat.roughness = 0.90
		mi.material_override = mat
	add_child(mi)

func toggle_hex_grid() -> bool:
	_always_show_grid = not _always_show_grid
	_update_tactical_grid_visibility()
	EventBus.toast_message.emit("🗺️ 鎏金战术六角格：%s" % ("常显" if _always_show_grid else "平时隐藏（选中部队自动显现）"))
	return _always_show_grid

func _update_tactical_grid_visibility() -> void:
	if _board_mat == null:
		return
	var show_grid := _always_show_grid or (selected_unit_idx >= 0)
	_board_mat.set_shader_parameter("hex_grid_alpha", 0.56 if show_grid else 0.0)

func _build_all_3d_cities() -> void:
	for c in cities:
		var cid := str(c.get("id", ""))
		var q := int(c.get("q", 0))
		var r := int(c.get("r", 0))
		var pos := hex_to_world(q, r)
		var city_owner := str(c.get("owner", str(c.get("faction", "song"))))
		var fac: Dictionary = factions.get(city_owner, {})
		var fcol: Color = Color.html(str(fac.get("color", "#e6b84c")))
		var si: int = int(faction_style_idx.get(city_owner, 0))
		var tier := 2 if str(c["tier"]) == "T4" else (1 if str(c["tier"]) == "T3" else 0)
		var is_bespoke := CityLandmarkBuilder.is_bespoke(cid)

		var root := Node3D.new()
		root.position = pos
		var builder := CityLandmarkBuilder.new()
		var city_mesh := builder.build_city_mesh(c, fcol, si, shared_mats)
		var mi := MeshInstance3D.new()
		mi.mesh = city_mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var sc := 0.047 if (is_bespoke and tier == 2) else (0.043 if is_bespoke else (0.044 if tier == 2 else (0.040 if tier == 1 else 0.036)))
		mi.scale = Vector3(sc, sc, sc)
		mi.rotation.y = -0.26
		root.add_child(mi)

		var lbl := Label3D.new()
		var prefix := "👑" if tier == 2 else ("🛡️" if bool(c.get("chokepoint", false)) else ("⚓" if bool(c.get("is_port", false)) else ""))
		lbl.text = prefix + str(c["name"])
		lbl.position = Vector3(0.0, 1.35 if is_bespoke else (1.15 if tier == 2 else 0.95), 0.0)
		lbl.font_size = 34 if (tier == 2 or is_bespoke) else 25
		lbl.outline_size = 8
		lbl.modulate = Color(1.0, 0.94, 0.62) if city_owner == "song" else Color(0.95, 0.86, 0.82)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		root.add_child(lbl)

		add_child(root)
		city_nodes[cid] = root
		city_labels[cid] = lbl

func _refresh_city_label(c: Dictionary) -> void:
	var cid := str(c["id"])
	if not city_labels.has(cid):
		return
	var lbl: Label3D = city_labels[cid]
	var city_owner := str(c["owner"])
	var tier := 2 if str(c["tier"]) == "T4" else (1 if str(c["tier"]) == "T3" else 0)
	var prefix := "👑" if tier == 2 else ("🛡️" if bool(c.get("chokepoint", false)) else ("⚓" if bool(c.get("is_port", false)) else ""))
	var hp_tag := "" if int(c["hp"]) >= int(c["max_hp"]) else " [%d/%d]" % [int(c["hp"]), int(c["max_hp"])]
	lbl.text = "%s%s%s" % [prefix, str(c["name"]), hp_tag]
	lbl.modulate = Color(1.0, 0.94, 0.56) if city_owner == "song" else Color(0.98, 0.72, 0.68)

func _route_step_cost(q: int, r: int, is_sea: bool) -> float:
	var tid: int = get_terrain_id(q, r)
	if is_sea:
		if tid == 0 or tid == 1:
			return 1.0
		return 18.0
	if tid == 0:
		return 36.0
	if tid == 1:
		return 3.2
	if tid == 7 or tid == 8:
		return 6.5
	if tid == 5 or tid == 6 or tid == 9:
		return 1.6
	if tid == 2:
		return 1.8
	return 1.0

func _find_route_hex_path(start: Vector2i, goal: Vector2i, is_sea: bool) -> Array[Vector2i]:
	var start_k: String = "%d,%d" % [start.x, start.y]
	var open_nodes: Array[Vector2i] = [start]
	var open_f: Array[float] = [float(hex_distance(start.x, start.y, goal.x, goal.y))]
	var g_score: Dictionary = {start_k: 0.0}
	var came_from: Dictionary = {}
	var closed: Dictionary = {}
	var expansions: int = 0
	var max_exp: int = 1600
	var best_node: Vector2i = start
	var best_h: int = hex_distance(start.x, start.y, goal.x, goal.y)

	while not open_nodes.is_empty() and expansions < max_exp:
		var best_idx: int = 0
		var min_f: float = open_f[0]
		for oi: int in range(1, open_f.size()):
			if open_f[oi] < min_f:
				min_f = open_f[oi]
				best_idx = oi
		var cur: Vector2i = open_nodes[best_idx]
		open_nodes.remove_at(best_idx)
		open_f.remove_at(best_idx)
		var cur_k: String = "%d,%d" % [cur.x, cur.y]
		if closed.has(cur_k):
			continue
		closed[cur_k] = true
		expansions += 1

		var cur_h: int = hex_distance(cur.x, cur.y, goal.x, goal.y)
		if cur_h < best_h:
			best_h = cur_h
			best_node = cur
		if cur == goal:
			best_node = goal
			break

		var cur_g: float = float(g_score[cur_k])
		for nb in hex_neighbors(cur.x, cur.y):
			var nk: String = "%d,%d" % [nb.x, nb.y]
			if closed.has(nk):
				continue
			var step_c: float = 1.0 if nb == goal else _route_step_cost(nb.x, nb.y, is_sea)
			var tent_g: float = cur_g + step_c
			if not g_score.has(nk) or tent_g < float(g_score[nk]):
				g_score[nk] = tent_g
				came_from[nk] = cur_k
				var h_val: float = float(hex_distance(nb.x, nb.y, goal.x, goal.y)) * 1.15
				open_nodes.append(nb)
				open_f.append(tent_g + h_val)

	var rev: Array[Vector2i] = []
	var walk_k: String = "%d,%d" % [best_node.x, best_node.y]
	var guard: int = 0
	while walk_k != start_k and came_from.has(walk_k) and guard < 240:
		var parts: PackedStringArray = walk_k.split(",")
		rev.append(Vector2i(int(parts[0]), int(parts[1])))
		walk_k = str(came_from[walk_k])
		guard += 1
	rev.append(start)
	rev.reverse()
	if best_node != goal:
		rev.append(goal)
	return rev

func _smooth_road_points(pts: Array[Vector3]) -> Array[Vector3]:
	var cur: Array[Vector3] = pts
	for _pass: int in range(2):
		if cur.size() < 3:
			return cur
		var nxt: Array[Vector3] = [cur[0]]
		for i: int in range(cur.size() - 1):
			var p0: Vector3 = cur[i]
			var p1: Vector3 = cur[i + 1]
			nxt.append(p0.lerp(p1, 0.25))
			nxt.append(p0.lerp(p1, 0.75))
		nxt.append(cur[cur.size() - 1])
		cur = nxt
	return cur

func _append_ribbon(st: SurfaceTool, pts: Array[Vector3], half_w: float, y_off: float, col: Color, dashed: bool) -> void:
	if pts.size() < 2:
		return
	var n: int = pts.size()
	for i: int in range(n - 1):
		if dashed and (i & 1) == 1:
			continue
		var p0: Vector3 = pts[i]
		var p1: Vector3 = pts[i + 1]
		var seg: Vector3 = p1 - p0
		seg.y = 0.0
		var seg_len: float = seg.length()
		if seg_len < 0.001:
			continue
		var perp: Vector3 = Vector3(-seg.z / seg_len, 0.0, seg.x / seg_len) * half_w
		var v0: Vector3 = Vector3(p0.x - perp.x, y_off, p0.z - perp.z)
		var v1: Vector3 = Vector3(p0.x + perp.x, y_off, p0.z + perp.z)
		var v2: Vector3 = Vector3(p1.x + perp.x, y_off, p1.z + perp.z)
		var v3: Vector3 = Vector3(p1.x - perp.x, y_off, p1.z - perp.z)
		st.set_normal(Vector3.UP)
		st.set_color(col)
		st.add_vertex(v0); st.add_vertex(v2); st.add_vertex(v1)
		st.add_vertex(v0); st.add_vertex(v3); st.add_vertex(v2)

func _build_3d_routes() -> void:
	computed_route_paths.clear()
	var st_land := SurfaceTool.new()
	st_land.begin(Mesh.PRIMITIVE_TRIANGLES)
	var st_sea := SurfaceTool.new()
	st_sea.begin(Mesh.PRIMITIVE_TRIANGLES)

	var curb_col := Color(0.34, 0.26, 0.17)
	var pave_col := Color(0.76, 0.67, 0.48)
	var sea_col := Color(0.40, 0.86, 0.90, 0.72)

	for rt in routes:
		if not city_by_id.has(rt[0]) or not city_by_id.has(rt[1]):
			continue
		var ca: Dictionary = city_by_id[rt[0]]
		var cb: Dictionary = city_by_id[rt[1]]
		var ha := Vector2i(int(ca["q"]), int(ca["r"]))
		var hb := Vector2i(int(cb["q"]), int(cb["r"]))
		var is_sea: bool = (str(rt[2]) != "land")
		var hpath: Array[Vector2i] = _find_route_hex_path(ha, hb, is_sea)
		var wpts: Array[Vector3] = []
		for hp in hpath:
			wpts.append(hex_to_world(hp.x, hp.y))
		var smooth: Array[Vector3] = _smooth_road_points(wpts)
		computed_route_paths.append({
			"is_sea": is_sea,
			"pts": smooth,
			"tier": str(ca.get("tier", "T2")),
		})
		if not is_sea:
			# 宋代官道：深褐石砌路基 + 暖石黄土主路面（顺应地形山谷蜿蜒）
			_append_ribbon(st_land, smooth, 0.115, 0.044, curb_col, false)
			_append_ribbon(st_land, smooth, 0.068, 0.052, pave_col, false)
		else:
			# 海上丝绸之路：绕岸蜿蜒虚线航道
			_append_ribbon(st_sea, smooth, 0.055, 0.048, sea_col, true)

	var ml := MeshInstance3D.new()
	ml.mesh = st_land.commit()
	var mat_l := StandardMaterial3D.new()
	mat_l.vertex_color_use_as_albedo = true
	mat_l.vertex_color_is_srgb = true
	mat_l.roughness = 0.88
	mat_l.cull_mode = BaseMaterial3D.CULL_DISABLED
	ml.material_override = mat_l
	add_child(ml)

	var ms := MeshInstance3D.new()
	ms.mesh = st_sea.commit()
	var mat_s := StandardMaterial3D.new()
	mat_s.vertex_color_use_as_albedo = true
	mat_s.vertex_color_is_srgb = true
	mat_s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat_s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_s.cull_mode = BaseMaterial3D.CULL_DISABLED
	ms.material_override = mat_s
	add_child(ms)

func _build_geo_labels() -> void:
	geo_root = Node3D.new()
	add_child(geo_root)
	for g in geo_features:
		var px := float(g["x"]) * float(cols) * STEP_X
		var py := float(g["y"]) * float(rows) * STEP_Y + 14.0
		var pos := Vector3((px / PX_SCALE - BOARD_RAW_W * 0.5) * X_SCALE, 0.45, py / PX_SCALE - BOARD_D * 0.5)
		var lbl := Label3D.new()
		lbl.text = str(g["name"])
		lbl.position = pos
		lbl.font_size = 24
		lbl.outline_size = 6
		lbl.modulate = Color(0.92, 0.96, 0.88, 0.88)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		geo_root.add_child(lbl)

# ============================================================================
# 3D 战棋军团生成、补给判定、招募与换装升级
# ============================================================================
func _get_unit_mesh(uid: String, dom: String, col_hex: String) -> ArrayMesh:
	var key := uid + "_" + col_hex
	if unit_mesh_cache.has(key):
		return unit_mesh_cache[key]
	var ub := UnitModelBuilder.new()
	var umesh := ub.build_unit_mesh(uid, dom, Color.html(col_hex), shared_mats)
	unit_mesh_cache[key] = umesh
	return umesh

func _spawn_unit_record(u_data: Dictionary) -> Dictionary:
	var uid := str(u_data["id"])
	var udef: Dictionary = GameState.game_data.get("units", {}).get(uid, {})
	var dom := str(u_data.get("domain", str(udef.get("domain", "land"))))
	var fac := str(u_data.get("faction", str(udef.get("faction", "song"))))
	var col_hex := str(u_data.get("color", "#e5b53d" if fac == "song" else "#c94c4c"))
	var q := int(u_data["q"])
	var r := int(u_data["r"])
	var hp := int(u_data.get("hp", int(udef.get("hp", 100))))
	var max_hp := int(udef.get("hp", 100))

	var root := Node3D.new()
	root.position = hex_to_world(q, r)
	var sc: float = 0.044 if dom == "sea" else (0.040 if dom == "air" else 0.042)
	var mi: Node3D = UnitModelBuilder.create_unit_visual(uid, dom, Color.html(col_hex), shared_mats, sc)
	mi.rotation.y = -0.24
	root.add_child(mi)

	var lbl := Label3D.new()
	lbl.position = Vector3(0.0, 0.96 if dom == "air" else 0.72, 0.0)
	lbl.font_size = 22
	lbl.outline_size = 6
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	root.add_child(lbl)
	units_root.add_child(root)

	var rec := {
		"id": uid, "name": str(u_data.get("name", str(udef.get("name", uid)))),
		"faction": fac, "domain": dom, "color": col_hex,
		"q": q, "r": r, "hp": hp, "max_hp": max_hp,
		"atk": int(udef.get("atk", 42)), "def": int(udef.get("def", 30)),
		"mp": int(udef.get("mp", 4)), "rng": int(udef.get("rng", 1)),
		"siege_bonus": float(udef.get("siege_bonus", 1.0)),
		"xp": int(u_data.get("xp", 0)),
		"vet_rank": int(u_data.get("vet_rank", 0)),
		"moved": bool(u_data.get("acted", false)),
		"acted": bool(u_data.get("acted", false)),
		"supplied": true,
		"root": root, "mi": mi, "lbl": lbl,
		"phase": float(unit_records.size()) * 0.9,
	}
	_refresh_unit_label(rec)
	unit_records.append(rec)
	return rec

func _grant_unit_xp(rec: Dictionary, amount: int) -> void:
	if int(rec.get("vet_rank", 0)) >= 3:
		return
	var xp: int = int(rec.get("xp", 0)) + amount
	var rank: int = int(rec.get("vet_rank", 0))
	while xp >= 100 and rank < 3:
		xp -= 100
		rank += 1
		rec["atk"] = int(round(float(rec["atk"]) * 1.10))
		rec["def"] = int(round(float(rec["def"]) * 1.10))
		rec["max_hp"] = int(rec["max_hp"]) + 15
		rec["hp"] = mini(int(rec["max_hp"]), int(rec["hp"]) + 15)
		_spawn_float_text(hex_to_world(int(rec["q"]), int(rec["r"])) + Vector3(0.0, 0.45, 0.0), "⭐ 晋升%d星精锐！" % rank, Color(1.0, 0.92, 0.34))
		combat_logged.emit("⭐ 【%s】屡立战功，晋升 %d 星精锐！" % [rec["name"], rank])
	rec["xp"] = xp
	rec["vet_rank"] = rank

func _refresh_unit_label(rec: Dictionary) -> void:
	var lbl: Label3D = rec["lbl"]
	var dom := str(rec["domain"])
	var icon := "⚓" if dom == "sea" else ("🎈" if dom == "air" else "⚔️")
	var short_name := str(rec["name"]).split("·")[0]
	var stars := "★".repeat(int(rec.get("vet_rank", 0)))
	var sup_mark := "" if bool(rec.get("supplied", true)) else "⚠️"
	var act_mark := "✓" if bool(rec["acted"]) else ("·" if bool(rec.get("moved", false)) else "")
	lbl.text = "%s%s%s%s(%d)%s" % [icon, sup_mark, short_name, stars, int(rec["hp"]), act_mark]
	if str(rec["faction"]) == "song":
		lbl.modulate = Color(0.62, 0.62, 0.65) if bool(rec["acted"]) else Color(1.0, 0.95, 0.58)
	else:
		lbl.modulate = Color(1.0, 0.66, 0.60)

func _recompute_supply() -> void:
	var supply_hexes: Array[Vector2i] = []
	for c in cities:
		if str(c["owner"]) == "song":
			supply_hexes.append(Vector2i(int(c["q"]), int(c["r"])))
	for u in unit_records:
		if str(u["faction"]) == "song" and str(u["id"]) == "song_supply":
			supply_hexes.append(Vector2i(int(u["q"]), int(u["r"])))
	for u in unit_records:
		if str(u["faction"]) != "song":
			u["supplied"] = true
			continue
		var ok := false
		for sh in supply_hexes:
			if hex_distance(int(u["q"]), int(u["r"]), sh.x, sh.y) <= 5:
				ok = true
				break
		u["supplied"] = ok
		_refresh_unit_label(u)

func _build_all_3d_units() -> void:
	if units_root != null:
		units_root.queue_free()
	units_root = Node3D.new()
	add_child(units_root)
	unit_records.clear()

	if not GameState.world_units_snapshot.is_empty():
		for u in GameState.world_units_snapshot:
			_spawn_unit_record(u)
	else:
		for u in UnitModelBuilder.WORLD_UNITS:
			var uid := str(u["id"])
			var udef: Dictionary = GameState.game_data.get("units", {}).get(uid, {})
			var fac := str(udef.get("faction", "song" if uid.begins_with("song_") else "mongol"))
			var copy: Dictionary = u.duplicate()
			copy["faction"] = fac
			_spawn_unit_record(copy)
	_recompute_supply()
	_sync_units_to_gamestate()

func _sync_units_to_gamestate() -> void:
	GameState.world_units_snapshot.clear()
	for rec in unit_records:
		GameState.world_units_snapshot.append({
			"id": rec["id"], "name": rec["name"], "faction": rec["faction"],
			"domain": rec["domain"], "color": rec["color"],
			"q": rec["q"], "r": rec["r"], "hp": rec["hp"], "acted": rec["acted"]
		})

func recruit_unit_at_city(city_id: String, unit_id: String) -> bool:
	if not city_by_id.has(city_id):
		return false
	var c: Dictionary = city_by_id[city_id]
	if str(c["owner"]) != "song":
		EventBus.toast_message.emit("只能在大宋控制下的城池征兵！")
		return false
	var udef: Dictionary = GameState.game_data.get("units", {}).get(unit_id, {})
	if udef.is_empty():
		return false
	if not GameState.has_tech(str(udef.get("req_tech", ""))):
		EventBus.toast_message.emit("尚未研发前置科技，无法招募【%s】！" % udef["name"])
		return false
	var cost_s := int(udef.get("cost_silver", 150))
	if str(udef.get("domain", "land")) == "sea" and GameState.has_policy("pol_maritime_hub"):
		cost_s = int(float(cost_s) * 0.8)
	cost_s = int(round(float(cost_s) * (1.0 + float(GameState.inflation_rate))))
	var cost_i := int(udef.get("cost_iron", 0))
	var cost_c := int(udef.get("cost_coal", 0))
	var cost_t := int(udef.get("cost_timber", 0))
	var cost_h := int(udef.get("cost_horses", 0))
	if GameState.silver < cost_s or int(GameState.resources["iron"]) < cost_i or int(GameState.resources["coal"]) < cost_c or int(GameState.resources["timber"]) < cost_t or int(GameState.resources["horses"]) < cost_h:
		EventBus.toast_message.emit("资源不足（需银%d 铁%d 煤%d 木%d 马%d）！" % [cost_s, cost_i, cost_c, cost_t, cost_h])
		return false

	var dom := str(udef.get("domain", "land"))
	var cq := int(c["q"]); var cr := int(c["r"])
	var spawn_hex := Vector2i(-1, -1)
	var candidates: Array[Vector2i] = [Vector2i(cq, cr)]
	candidates.append_array(hex_neighbors(cq, cr))
	for h in candidates:
		if _unit_index_at(h.x, h.y) != -1:
			continue
		if _move_cost(dom, h.x, h.y) < 99:
			spawn_hex = h
			break
	if spawn_hex.x < 0:
		EventBus.toast_message.emit("【%s】周边已满或缺少该兵种可通行水域/陆地！" % c["name"])
		return false

	GameState.silver -= cost_s
	GameState.resources["iron"] = int(GameState.resources["iron"]) - cost_i
	GameState.resources["coal"] = int(GameState.resources["coal"]) - cost_c
	GameState.resources["timber"] = int(GameState.resources["timber"]) - cost_t
	GameState.resources["horses"] = int(GameState.resources["horses"]) - cost_h

	var col_hex := "#3ba4e6" if dom == "sea" else ("#e5594b" if dom == "air" else "#e5b53d")
	var rec := _spawn_unit_record({
		"id": unit_id, "name": "%s·%s" % [c["name"], udef["name"]],
		"faction": "song", "domain": dom, "color": col_hex,
		"q": spawn_hex.x, "r": spawn_hex.y, "acted": false,
	})
	if GameState.has_policy("pol_imperial_guard"):
		rec["atk"] = int(float(rec["atk"]) * 1.12)
		rec["def"] = int(float(rec["def"]) * 1.12)
	_recompute_supply()
	_sync_units_to_gamestate()
	EventBus.sound_requested.emit("drum")
	var log_msg := "⚔️ 【%s】新募军团：%s 部署就绪！" % [c["name"], udef["name"]]
	combat_logged.emit(log_msg)
	EventBus.toast_message.emit(log_msg)
	EventBus.state_changed.emit()
	return true

func upgrade_selected_unit() -> bool:
	return upgrade_unit_at_index(selected_unit_idx)

func upgrade_unit_at_index(idx: int) -> bool:
	if idx < 0 or idx >= unit_records.size():
		return false
	var rec: Dictionary = unit_records[idx]
	if str(rec["faction"]) != "song":
		return false
	var udef: Dictionary = GameState.game_data.get("units", {}).get(str(rec["id"]), {})
	var target_id := str(udef.get("upgrade_to", ""))
	if target_id == "":
		EventBus.toast_message.emit("该部队已是当前兵种线最高级！")
		return false
	var ndef: Dictionary = GameState.game_data.get("units", {}).get(target_id, {})
	if not GameState.has_tech(str(ndef.get("req_tech", ""))):
		EventBus.toast_message.emit("需先在双树科技解锁【%s】对应的前置科技！" % ndef.get("name", target_id))
		return false
	var upg_cost := int(round(180.0 * (1.0 + float(GameState.inflation_rate))))
	if GameState.silver < upg_cost:
		EventBus.toast_message.emit("换装升级需要实银 %d 贯！" % upg_cost)
		return false
	GameState.silver -= upg_cost
	var vet_r: int = int(rec.get("vet_rank", 0))
	var vet_mult: float = 1.0 + float(vet_r) * 0.10
	rec["id"] = target_id
	rec["name"] = str(ndef["name"])
	rec["atk"] = int(round(float(ndef["atk"]) * vet_mult))
	rec["def"] = int(round(float(ndef["def"]) * vet_mult))
	rec["mp"] = int(ndef["mp"])
	rec["rng"] = int(ndef["rng"])
	rec["max_hp"] = int(ndef["hp"]) + vet_r * 15
	rec["hp"] = int(rec["max_hp"])
	var old_mi: Node3D = rec["mi"]
	var dom_u: String = str(rec["domain"])
	var sc_u: float = 0.044 if dom_u == "sea" else (0.040 if dom_u == "air" else 0.042)
	var new_mi: Node3D = UnitModelBuilder.create_unit_visual(target_id, dom_u, Color.html(str(rec["color"])), shared_mats, sc_u)
	new_mi.rotation.y = -0.24
	(rec["root"] as Node3D).add_child(new_mi)
	if old_mi != null and is_instance_valid(old_mi):
		old_mi.queue_free()
	rec["mi"] = new_mi
	_refresh_unit_label(rec)
	_sync_units_to_gamestate()
	EventBus.sound_requested.emit("fanfare")
	_spawn_float_text(hex_to_world(int(rec["q"]), int(rec["r"])), "⬆️ 换装升级！", Color(1.0, 0.90, 0.35))
	combat_logged.emit("⬆️ 【%s】完成跨时代换装！" % ndef["name"])
	EventBus.toast_message.emit("⬆️ 换装成功！已升级为新时代 3D 兵模【%s】！" % ndef["name"])
	EventBus.state_changed.emit()
	_emit_selected_info()
	return true

func resupply_selected_unit() -> void:
	if selected_unit_idx < 0 or selected_unit_idx >= unit_records.size():
		return
	var rec: Dictionary = unit_records[selected_unit_idx]
	if bool(rec["acted"]):
		EventBus.toast_message.emit("该部队本回合已行动完毕！")
		return
	if int(rec["hp"]) >= int(rec["max_hp"]):
		EventBus.toast_message.emit("该部队兵力已满编！")
		return
	if GameState.silver < 60:
		EventBus.toast_message.emit("实银不足 60 贯，无法就地补员！")
		return
	GameState.silver -= 60
	var heal := mini(30, int(rec["max_hp"]) - int(rec["hp"]))
	rec["hp"] = int(rec["hp"]) + heal
	rec["moved"] = true
	rec["acted"] = true
	_refresh_unit_label(rec)
	_sync_units_to_gamestate()
	_spawn_float_text(hex_to_world(int(rec["q"]), int(rec["r"])), "+%d 补员" % heal, Color(0.45, 0.98, 0.58))
	combat_logged.emit("🏥 【%s】就地休整补员 +%d 兵力" % [rec["name"], heal])
	EventBus.sound_requested.emit("coin")
	EventBus.state_changed.emit()
	_clear_highlights()

func undo_selected_move() -> void:
	if not _can_undo_move or selected_unit_idx < 0 or selected_unit_idx >= unit_records.size():
		return
	var u: Dictionary = unit_records[selected_unit_idx]
	u["q"] = _undo_origin.x
	u["r"] = _undo_origin.y
	u["moved"] = false
	(u["root"] as Node3D).position = hex_to_world(_undo_origin.x, _undo_origin.y)
	_can_undo_move = false
	_recompute_supply()
	_sync_units_to_gamestate()
	_select_unit(selected_unit_idx)
	EventBus.toast_message.emit("↩️ 已撤回【%s】行军" % u["name"])

func wait_selected_unit() -> void:
	if selected_unit_idx < 0 or selected_unit_idx >= unit_records.size():
		return
	var u: Dictionary = unit_records[selected_unit_idx]
	u["moved"] = true
	u["acted"] = true
	_refresh_unit_label(u)
	_sync_units_to_gamestate()
	_clear_highlights()

func select_next_ready_unit() -> void:
	var start: int = selected_unit_idx + 1
	var total: int = unit_records.size()
	if total <= 0:
		return
	for offset: int in total:
		var i: int = (start + offset) % total
		var u: Dictionary = unit_records[i]
		if str(u["faction"]) == "song" and not bool(u["acted"]):
			_select_unit(i)
			focus_on_hex(int(u["q"]), int(u["r"]))
			return
	EventBus.toast_message.emit("✅ 所有大宋军团本回合均已行动完毕，可点击右下角【结束战略回合】！")

# ============================================================================
# A1 / A2: 选中、BFS 路径、先移后攻、兵种克制与 3D 战斗特效
# ============================================================================
func _unit_index_at(q: int, r: int) -> int:
	for i in unit_records.size():
		if int(unit_records[i]["q"]) == q and int(unit_records[i]["r"]) == r and int(unit_records[i]["hp"]) > 0:
			return i
	return -1

func _is_hostile(fac_a: String, fac_b: String) -> bool:
	if fac_a == fac_b:
		return false
	if fac_a == "song":
		return str(GameState.diplomacy.get(fac_b, "war")) == "war"
	if fac_b == "song":
		return str(GameState.diplomacy.get(fac_a, "war")) == "war"
	return false

func _clear_highlights() -> void:
	selected_unit_idx = -1
	_can_undo_move = false
	reachable_hexes.clear()
	reachable_parent.clear()
	attackable_hexes.clear()
	for ch in highlight_root.get_children():
		ch.queue_free()
	_update_tactical_grid_visibility()
	unit_deselected.emit()

func _emit_selected_info() -> void:
	if selected_unit_idx < 0 or selected_unit_idx >= unit_records.size():
		unit_deselected.emit()
		return
	var u: Dictionary = unit_records[selected_unit_idx]
	var udef: Dictionary = GameState.game_data.get("units", {}).get(str(u["id"]), {})
	var upg_id := str(udef.get("upgrade_to", ""))
	var upg_name := ""
	if upg_id != "":
		var ndef: Dictionary = GameState.game_data.get("units", {}).get(upg_id, {})
		upg_name = str(ndef.get("name", upg_id))
	unit_selected.emit({
		"name": u["name"], "domain": u["domain"],
		"hp": u["hp"], "max_hp": u["max_hp"],
		"atk": u["atk"], "def": u["def"], "mp": u["mp"], "rng": u["rng"],
		"supplied": u["supplied"], "moved": u["moved"], "acted": u["acted"],
		"can_undo": _can_undo_move, "upgrade_name": upg_name,
		"terrain": get_terrain_name(int(u["q"]), int(u["r"])),
		"enemies_in_range": attackable_hexes.size(),
	})

func _select_unit(idx: int) -> void:
	for ch in highlight_root.get_children():
		ch.queue_free()
	reachable_hexes.clear()
	reachable_parent.clear()
	attackable_hexes.clear()
	selected_unit_idx = idx
	_update_tactical_grid_visibility()
	var u: Dictionary = unit_records[idx]
	var sq := int(u["q"]); var sr := int(u["r"])
	var mp := int(u["mp"]); var rng := int(u["rng"])
	var dom := str(u["domain"])

	# 1. 未移动则计算 BFS 可行军六角格（保存父节点以支持平滑沿路行军）
	if not bool(u["moved"]) and not bool(u["acted"]):
		var start_k := "%d,%d" % [sq, sr]
		var best_cost := {start_k: 0}
		var queue: Array[Vector3i] = [Vector3i(sq, sr, 0)]
		while not queue.is_empty():
			var cur: Vector3i = queue.pop_front()
			var cur_k := "%d,%d" % [cur.x, cur.y]
			for nb in hex_neighbors(cur.x, cur.y):
				var step_c := _move_cost(dom, nb.x, nb.y)
				var nc := cur.z + step_c
				if nc > mp:
					continue
				var k := "%d,%d" % [nb.x, nb.y]
				if not best_cost.has(k) or nc < int(best_cost[k]):
					best_cost[k] = nc
					reachable_parent[k] = cur_k
					if _unit_index_at(nb.x, nb.y) == -1:
						reachable_hexes[k] = nb
					queue.append(Vector3i(nb.x, nb.y, nc))

	# 2. 只要未攻击（acted == false），就高亮当前射程内的敌军与敌城（支持先移动后攻击！）
	if not bool(u["acted"]):
		for other in unit_records:
			if int(other["hp"]) <= 0:
				continue
			if _is_hostile("song", str(other["faction"])):
				if hex_distance(sq, sr, int(other["q"]), int(other["r"])) <= rng:
					attackable_hexes["%d,%d" % [int(other["q"]), int(other["r"])]] = Vector2i(int(other["q"]), int(other["r"]))
		for c in cities:
			if _is_hostile("song", str(c["owner"])):
				if hex_distance(sq, sr, int(c["q"]), int(c["r"])) <= rng:
					attackable_hexes["%d,%d" % [int(c["q"]), int(c["r"])]] = Vector2i(int(c["q"]), int(c["r"]))

	_spawn_hex_ring(sq, sr, _sel_mat, 0.84)
	for k in reachable_hexes:
		var h: Vector2i = reachable_hexes[k]
		_spawn_hex_ring(h.x, h.y, _move_mat, 0.72)
	for k in attackable_hexes:
		var h: Vector2i = attackable_hexes[k]
		_spawn_hex_ring(h.x, h.y, _atk_mat, 0.88)

	_emit_selected_info()

func _spawn_hex_ring(q: int, r: int, mat: StandardMaterial3D, radius: float) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = radius
	cm.bottom_radius = radius
	cm.height = 0.04
	cm.radial_segments = 6
	mi.mesh = cm
	mi.material_override = mat
	mi.position = hex_to_world(q, r) + Vector3(0.0, 0.08, 0.0)
	highlight_root.add_child(mi)

func _get_counter_bonus(a: Dictionary, d: Dictionary) -> Dictionary:
	var aid := str(a["id"])
	var did := str(d["id"])
	var is_a_inf := ("heavy_inf" in aid or "line_inf" in aid or "samurai" in aid)
	var is_d_cav := ("kheshig" in did or "beiwei" in did or "mamluk" in did or "knight" in did)
	var is_a_cav := ("kheshig" in aid or "beiwei" in aid or "mamluk" in aid or "knight" in aid)
	var is_d_rng := ("crossbow" in did or "cannon" in did or "trebuchet" in did)
	if is_a_inf and is_d_cav:
		return {"mult": 1.25, "tag": "枪阵克骑+25%"}
	if is_a_cav and is_d_rng:
		return {"mult": 1.25, "tag": "铁骑破远+25%"}
	if "submarine" in aid and str(d["domain"]) == "sea":
		return {"mult": 1.35, "tag": "水下奇袭+35%"}
	if str(a["domain"]) == "air" and str(d["domain"]) != "air":
		return {"mult": 1.18, "tag": "制空轰炸+18%"}
	return {"mult": 1.0, "tag": ""}

func _spawn_projectile(from_w: Vector3, to_w: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.16; sm.height = 0.32
	mi.mesh = sm
	mi.material_override = _proj_mat
	mi.position = from_w + Vector3(0.0, 0.55, 0.0)
	vfx_root.add_child(mi)
	_projectiles.append({"node": mi, "from": from_w + Vector3(0.0, 0.55, 0.0), "to": to_w + Vector3(0.0, 0.35, 0.0), "t": 0.0, "dur": 0.34})

func _spawn_explosion(pos_w: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.45; sm.height = 0.90
	mi.mesh = sm
	mi.material_override = _boom_mat
	mi.position = pos_w + Vector3(0.0, 0.35, 0.0)
	vfx_root.add_child(mi)
	_explosions.append({"node": mi, "t": 0.0, "dur": 0.38})

func _spawn_float_text(pos_w: Vector3, txt: String, col: Color) -> void:
	var lbl := Label3D.new()
	lbl.text = txt
	lbl.position = pos_w + Vector3(0.0, 1.25, 0.0)
	lbl.font_size = 34
	lbl.outline_size = 8
	lbl.modulate = col
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	vfx_root.add_child(lbl)
	_float_texts.append({"node": lbl, "t": 0.0, "dur": 1.15})

func _resolve_unit_attack(atk_idx: int, def_idx: int) -> void:
	var a: Dictionary = unit_records[atk_idx]
	var d: Dictionary = unit_records[def_idx]
	var pos_a := hex_to_world(int(a["q"]), int(a["r"]))
	var pos_d := hex_to_world(int(d["q"]), int(d["r"]))
	_spawn_projectile(pos_a, pos_d)

	var a_hp_before: int = int(a["hp"])
	var d_hp_before: int = int(d["hp"])
	var terrain_label: String = get_terrain_name(int(d["q"]), int(d["r"]))
	var tid := get_terrain_id(int(d["q"]), int(d["r"]))
	var terr_def := 1.30 if (tid == 7 or tid == 8) else (1.25 if city_by_hex.has("%d,%d" % [int(d["q"]), int(d["r"])]) else (1.15 if (tid == 5 or tid == 6) else 1.0))
	var tech_mult := 1.15 if (str(a["faction"]) == "song" and GameState.has_tech("tech_thunder_bomb")) else 1.0
	var sup_mult := 1.0 if bool(a.get("supplied", true)) else 0.80
	var ctr := _get_counter_bonus(a, d)
	var rmods := RulesEngine.get_combat_modifiers(GameState, a, d)
	var naval_mult := 1.0
	if str(a["faction"]) == "song" and str(a["domain"]) == "land":
		for su in unit_records:
			if str(su["faction"]) == "song" and str(su["domain"]) == "sea":
				if hex_distance(int(su["q"]), int(su["r"]), int(d["q"]), int(d["r"])) <= 3:
					naval_mult = 1.15
					_spawn_float_text(pos_d + Vector3(0.0, 0.55, 0.0), "⚓ 水师炮援 +15%", Color(0.54, 0.88, 1.0))
					break
	var raw_dmg := float(a["atk"]) * tech_mult * sup_mult * float(ctr["mult"]) * float(rmods["atk_mult"]) * naval_mult * 0.90 - float(d["def"]) * terr_def * float(rmods["def_mult"]) * 0.32
	var dmg := maxi(14, int(round(raw_dmg)))
	d["hp"] = maxi(0, int(d["hp"]) - dmg)
	a["moved"] = true
	a["acted"] = true
	EventBus.sound_requested.emit("cannon" if int(a["rng"]) >= 2 else "drum")
	_spawn_float_text(pos_d, "-%d%s" % [dmg, " 💥" if float(ctr["mult"]) > 1.0 else ""], Color(1.0, 0.36, 0.28))

	var ctr_txt := ("【%s】" % str(ctr["tag"])) if str(ctr["tag"]) != "" else ""
	var msg := "⚔️ %s%s 击中 %s (-%d)" % [a["name"], ctr_txt, d["name"], dmg]

	# 反击判定（空军对无防空陆海军免反击！）
	var counter_dmg: int = 0
	var can_counter := int(d["hp"]) > 0 and hex_distance(int(a["q"]), int(a["r"]), int(d["q"]), int(d["r"])) <= int(d["rng"])
	if str(a["domain"]) == "air" and str(d["domain"]) != "air" and int(d["rng"]) < 2:
		can_counter = false
	if can_counter:
		counter_dmg = maxi(6, int(round(float(d["atk"]) * 0.45 - float(a["def"]) * 0.28)))
		a["hp"] = maxi(0, int(a["hp"]) - counter_dmg)
		_spawn_float_text(pos_a, "-%d" % counter_dmg, Color(1.0, 0.72, 0.36))
		msg += "，反击-%d" % counter_dmg

	if str(a["faction"]) == "song":
		battle_sequence_started.emit({
			"is_siege": false,
			"terrain": terrain_label,
			"counter_tag": str(ctr["tag"]),
			"atk_id": str(a["id"]), "atk_name": str(a["name"]), "atk_faction": str(a["faction"]),
			"atk_domain": str(a["domain"]), "atk_power": int(a["atk"]), "atk_rng": int(a["rng"]),
			"atk_hp_before": a_hp_before, "atk_hp_after": int(a["hp"]), "atk_max_hp": int(a["max_hp"]),
			"def_id": str(d["id"]), "def_name": str(d["name"]), "def_faction": str(d["faction"]),
			"def_domain": str(d["domain"]), "def_power": int(d["def"]),
			"def_hp_before": d_hp_before, "def_hp_after": int(d["hp"]), "def_max_hp": int(d["max_hp"]),
			"dmg": dmg, "counter_dmg": counter_dmg,
		})

	var killed_def := int(d["hp"]) <= 0
	if killed_def:
		msg += " 💥 敌军全歼！"
		if str(a["faction"]) == "song":
			GameState.enemies_defeated += 1
			if GameState.enemies_defeated % 2 == 1 or str(d["id"]) == "mongol_trebuchet":
				RulesEngine.trigger_battle_prisoner_event(GameState, str(d["name"]), str(d["id"]))
		if str(d["id"]) == "mongol_trebuchet" and str(a["faction"]) == "song":
			GameState.trigger_eureka("tech_bronze_cannon", "战场缴获蒙古回回炮图纸")
		(d["root"] as Node3D).queue_free()
		unit_records.remove_at(def_idx)
		if def_idx < atk_idx:
			atk_idx -= 1
	else:
		_refresh_unit_label(d)

	if atk_idx >= 0 and atk_idx < unit_records.size():
		if int(a["hp"]) <= 0:
			(a["root"] as Node3D).queue_free()
			unit_records.remove_at(atk_idx)
		else:
			if str(a["faction"]) == "song":
				_grant_unit_xp(a, 60 if killed_def else 35)
			_refresh_unit_label(a)

	_sync_units_to_gamestate()
	combat_logged.emit(msg)
	EventBus.toast_message.emit(msg)

func _resolve_city_siege(atk_idx: int, c: Dictionary) -> void:
	var a: Dictionary = unit_records[atk_idx]
	var pos_a := hex_to_world(int(a["q"]), int(a["r"]))
	var pos_c := hex_to_world(int(c["q"]), int(c["r"]))
	_spawn_projectile(pos_a, pos_c)

	var c_hp_before: int = int(c["hp"])
	var c_max_hp: int = int(c["max_hp"])
	var siege_mult := float(a.get("siege_bonus", 1.0))
	if str(a["faction"]) == "song" and GameState.has_tech("tech_bronze_cannon"):
		siege_mult += 0.25
	var def_mod := 0.80 if (str(c["owner"]) == "song" and GameState.has_policy("pol_mountain_fort")) else 1.0
	if str(c["owner"]) == "song" and GameState.completed_stages.has(2):
		def_mod *= 0.85
	var dmg := maxi(20, int(round(float(a["atk"]) * 0.96 * siege_mult * def_mod)))
	var c_hp_after: int = maxi(0, c_hp_before - dmg)
	c["hp"] = c_hp_after
	a["moved"] = true
	a["acted"] = true

	# 城墙箭楼自动反击（城池尚存且敌军在 2 格内）
	var tower_counter := 0
	if c_hp_after > 0 and hex_distance(int(a["q"]), int(a["r"]), int(c["q"]), int(c["r"])) <= 2 and str(a["domain"]) != "air":
		var fort_bonus := 1.25 if (str(c["owner"]) == "song" and (GameState.has_policy("pol_mountain_fort") or GameState.completed_stages.has(2))) else 1.0
		tower_counter = maxi(8, int(round(18.0 * fort_bonus - float(a["def"]) * 0.16)))
		a["hp"] = maxi(0, int(a["hp"]) - tower_counter)
		_spawn_float_text(pos_a, "🏹 城防反击 -%d" % tower_counter, Color(1.0, 0.78, 0.34))

	_refresh_unit_label(a)
	EventBus.sound_requested.emit("cannon")
	_spawn_float_text(pos_c, "城防 -%d 🔥" % dmg, Color(1.0, 0.56, 0.18))

	if str(a["faction"]) == "song":
		battle_sequence_started.emit({
			"is_siege": true,
			"terrain": "雄城壁垒",
			"counter_tag": "攻城破壁" if siege_mult > 1.0 else "",
			"atk_id": str(a["id"]), "atk_name": str(a["name"]), "atk_faction": str(a["faction"]),
			"atk_domain": str(a["domain"]), "atk_power": int(a["atk"]), "atk_rng": int(a["rng"]),
			"atk_hp_before": int(a["hp"]) + tower_counter, "atk_hp_after": int(a["hp"]), "atk_max_hp": int(a["max_hp"]),
			"def_id": str(c["id"]), "def_name": str(c["name"]), "def_faction": str(c["owner"]),
			"def_domain": "land", "def_power": 30,
			"def_hp_before": c_hp_before, "def_hp_after": c_hp_after, "def_max_hp": c_max_hp,
			"dmg": dmg, "counter_dmg": tower_counter,
		})

	if int(c["hp"]) <= 0:
		var old_fac := str(c["owner"])
		c["owner"] = str(a["faction"])
		c["hp"] = int(float(c["max_hp"]) * 0.6)
		_refresh_city_label(c)
		if str(a["faction"]) == "song":
			_grant_unit_xp(a, 65)
			_spawn_float_text(pos_c + Vector3(0.0, 0.8, 0.0), "👑 光复 %s！" % c["name"], Color(1.0, 0.94, 0.36))
			GameState.on_city_conquered_by_song(str(c["id"]), str(c["name"]), old_fac)
			combat_logged.emit("👑 王师攻克名城【%s】！" % c["name"])
		else:
			GameState.city_owners[str(c["id"])] = str(a["faction"])
			combat_logged.emit("⚠️ 急报！【%s】被敌军攻陷！" % c["name"])
			EventBus.toast_message.emit("⚠️ 急报！【%s】被敌军攻陷！" % c["name"])
			if str(c["id"]) == "linan":
				GameState.trigger_linan_fallen(str(a["faction"]))
	else:
		_refresh_city_label(c)
		if str(a["faction"]) == "song" and int(a["hp"]) > 0:
			_grant_unit_xp(a, 30)
		var msg := "🔥 %s 猛攻【%s】，城防 -%d（余 %d/%d）%s" % [a["name"], c["name"], dmg, int(c["hp"]), int(c["max_hp"]), ("，箭楼反击-%d" % tower_counter) if tower_counter > 0 else ""]
		combat_logged.emit(msg)
		EventBus.toast_message.emit(msg)
	if int(a["hp"]) <= 0 and atk_idx >= 0 and atk_idx < unit_records.size():
		(a["root"] as Node3D).queue_free()
		unit_records.remove_at(atk_idx)
	_recompute_supply()
	_sync_units_to_gamestate()

# ============================================================================
# A4: 结束战略回合 & 敌军多格 BFS 推进与攻城 AI
# ============================================================================
func end_strategic_turn() -> void:
	_clear_highlights()
	_recompute_supply()
	for spy_k in GameState.spy_debuffs.keys():
		var rem: int = int(GameState.spy_debuffs[spy_k]) - 1
		if rem <= 0:
			GameState.spy_debuffs.erase(spy_k)
		else:
			GameState.spy_debuffs[spy_k] = rem

	# 1. 宋军补给回血 / 断粮损耗（含冬季严寒加成） & 重置行动
	var smod := RulesEngine.get_season_modifiers(GameState.month)
	var winter_pen := 4 if bool(smod["winter_harsh"]) else 0
	for u in unit_records:
		u["moved"] = false
		u["acted"] = false
		if str(u["faction"]) == "song":
			if bool(u["supplied"]):
				if int(u["hp"]) < int(u["max_hp"]):
					u["hp"] = mini(int(u["max_hp"]), int(u["hp"]) + 15)
			else:
				var loss := 8 + winter_pen
				u["hp"] = maxi(10, int(u["hp"]) - loss)
				_spawn_float_text(hex_to_world(int(u["q"]), int(u["r"])), "⚠️ %s-%d" % ["严寒断粮" if winter_pen > 0 else "断粮", loss], Color(0.95, 0.55, 0.25))
		_refresh_unit_label(u)

	# 2. 敌军多格推进 AI：寻最近宋军或宋城，推进最多 2 格并攻击/攻城
	var ai_actions := 0
	var idx := 0
	while idx < unit_records.size():
		var e: Dictionary = unit_records[idx]
		if str(e["faction"]) == "song" or not _is_hostile("song", str(e["faction"])):
			idx += 1
			continue
		var eq := int(e["q"]); var er := int(e["r"])
		var best_song_i := -1; var best_d := 999
		for si in unit_records.size():
			if str(unit_records[si]["faction"]) == "song":
				var d := hex_distance(eq, er, int(unit_records[si]["q"]), int(unit_records[si]["r"]))
				if d < best_d:
					best_d = d; best_song_i = si
		# 若射程外且在 16 格战区内，最多连续推进 2 步
		if best_song_i != -1 and best_d > int(e["rng"]) and best_d <= 16:
			var tq := int(unit_records[best_song_i]["q"])
			var target_r := int(unit_records[best_song_i]["r"])
			var steps_left := mini(2, int(e["mp"]))
			for _st in steps_left:
				var best_nb := Vector2i(eq, er)
				var best_nd := hex_distance(eq, er, tq, target_r)
				for nb in hex_neighbors(eq, er):
					if _unit_index_at(nb.x, nb.y) != -1:
						continue
					if _move_cost(str(e["domain"]), nb.x, nb.y) < 99:
						var nd := hex_distance(nb.x, nb.y, tq, target_r)
						if nd < best_nd:
							best_nd = nd
							best_nb = nb
				if best_nb.x != eq or best_nb.y != er:
					eq = best_nb.x; er = best_nb.y
					e["q"] = eq; e["r"] = er
					(e["root"] as Node3D).position = hex_to_world(eq, er)
					ai_actions += 1
					if best_nd <= int(e["rng"]):
						break
				else:
					break
			best_d = hex_distance(eq, er, tq, target_r)

		if best_song_i != -1 and best_song_i < unit_records.size() and best_d <= int(e["rng"]):
			_resolve_unit_attack(idx, best_song_i)
			ai_actions += 1
		else:
			# 射程内若有大宋城池则攻城！
			for c in cities:
				if str(c["owner"]) == "song" and hex_distance(eq, er, int(c["q"]), int(c["r"])) <= int(e["rng"]):
					_resolve_city_siege(idx, c)
					ai_actions += 1
					break
		idx += 1

	# 3. 蒙元敌城定期自动征兵增援（每3回合、非停战期且蒙军少于14支时）
	if int(GameState.mongol_truce_months) <= 0 and str(GameState.diplomacy.get("mongol", "war")) == "war" and (GameState.turn_count % 3 == 0):
		var mongol_cnt := 0
		for u in unit_records:
			if str(u["faction"]) == "mongol":
				mongol_cnt += 1
		if mongol_cnt < 14:
			_spawn_mongol_reinforcements(1, "常规南下增援")

	_sync_units_to_gamestate()
	GameState.time_slot = 3
	GameState.advance_time()
	EventBus.sound_requested.emit("drum")
	var msg := "🗓️ 战略回合推进至 %s（敌军行动 %d 次，宋军全员重整完毕）" % [GameState.get_date_string(), ai_actions]
	combat_logged.emit(msg)
	EventBus.toast_message.emit(msg)

func _on_invasion_wave_spawned(_wave_id: String, count: int, _target_hint: String) -> void:
	_spawn_mongol_reinforcements(count, "历史大举南侵精锐")

func _spawn_mongol_reinforcements(count: int, tag_msg: String) -> void:
	var mongol_cities: Array[Dictionary] = []
	for c in cities:
		if str(c["owner"]) == "mongol":
			mongol_cities.append(c)
	if mongol_cities.is_empty():
		return
	var spawned := 0
	var pool := ["mongol_heavy_cav", "mongol_horse_archer", "mongol_trebuchet"]
	for i in count:
		var c: Dictionary = mongol_cities[(GameState.turn_count + i) % mongol_cities.size()]
		var cq := int(c["q"]); var cr := int(c["r"])
		var spawn_h := Vector2i(-1, -1)
		for nb in hex_neighbors(cq, cr):
			if _unit_index_at(nb.x, nb.y) == -1 and _move_cost("land", nb.x, nb.y) < 99:
				spawn_h = nb
				break
		if spawn_h.x >= 0:
			var uid: String = pool[(GameState.turn_count + i) % pool.size()]
			var col_h := str(factions.get("mongol", {}).get("color", "#c0392b"))
			_spawn_unit_record({"id": uid, "faction": "mongol", "color": col_h, "q": spawn_h.x, "r": spawn_h.y})
			spawned += 1
	if spawned > 0:
		_sync_units_to_gamestate()
		EventBus.toast_message.emit("🐎 边关急报！蒙元集结 %d 支【%s】军团压境！" % [spawned, tag_msg])
		combat_logged.emit("🐎 蒙元在北方前线增派 %d 支【%s】！" % [spawned, tag_msg])

# ============================================================================
# 鼠标点击（先移动后攻击 + 平滑沿路行军动画 + 城池征兵/外交）
# ============================================================================
func _reconstruct_world_path(from_h: Vector2i, to_h: Vector2i) -> Array[Vector3]:
	var rev: Array[Vector3] = []
	var cur_k := "%d,%d" % [to_h.x, to_h.y]
	var start_k := "%d,%d" % [from_h.x, from_h.y]
	var guard := 0
	while cur_k != start_k and reachable_parent.has(cur_k) and guard < 24:
		var parts := cur_k.split(",")
		rev.append(hex_to_world(int(parts[0]), int(parts[1])))
		cur_k = str(reachable_parent[cur_k])
		guard += 1
	rev.append(hex_to_world(from_h.x, from_h.y))
	rev.reverse()
	return rev

func _handle_map_click(screen_pos: Vector2) -> void:
	var orig := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	if absf(dir.y) < 1e-4:
		return
	var t := -orig.y / dir.y
	if t <= 0.0:
		return
	var hit := orig + dir * t
	var h := world_to_hex(hit)
	var hk := "%d,%d" % [h.x, h.y]
	var clicked_u := _unit_index_at(h.x, h.y)

	# 1. 若已有选中宋军，优先处理攻击与【先移动后攻击】
	if selected_unit_idx != -1 and selected_unit_idx < unit_records.size():
		if attackable_hexes.has(hk):
			if clicked_u != -1 and _is_hostile("song", str(unit_records[clicked_u]["faction"])):
				_resolve_unit_attack(selected_unit_idx, clicked_u)
				_clear_highlights()
				return
			elif city_by_hex.has(hk) and _is_hostile("song", str(city_by_hex[hk]["owner"])):
				_resolve_city_siege(selected_unit_idx, city_by_hex[hk])
				_clear_highlights()
				return
		if reachable_hexes.has(hk) and clicked_u == -1:
			var u: Dictionary = unit_records[selected_unit_idx]
			var old_h := Vector2i(int(u["q"]), int(u["r"]))
			var wpath := _reconstruct_world_path(old_h, h)
			_undo_origin = old_h
			_can_undo_move = true
			u["q"] = h.x; u["r"] = h.y
			u["moved"] = true
			_march_anims.append({"root": u["root"], "pts": wpath, "seg": 0, "t": 0.0})
			_recompute_supply()
			_sync_units_to_gamestate()
			EventBus.sound_requested.emit("click")
			# 移动后立即重新高亮射程内可攻击目标！
			_select_unit(selected_unit_idx)
			if attackable_hexes.is_empty():
				EventBus.toast_message.emit("🚩 【%s】已推进至 (%d, %d)（射程内无敌军，可点击待命或撤回）" % [u["name"], h.x, h.y])
			else:
				EventBus.toast_message.emit("🎯 【%s】已就位！射程内发现 %d 个敌方目标，点击红圈发起进攻！" % [u["name"], attackable_hexes.size()])
			return

	# 2. 点击宋军单位 -> 选中并高亮行军/攻击范围
	if clicked_u != -1 and str(unit_records[clicked_u]["faction"]) == "song":
		_can_undo_move = false
		_select_unit(clicked_u)
		return

	# 3. 点击任意城池 -> 打开城池征兵/外交面板
	var target_city: Dictionary = {}
	if city_by_hex.has(hk):
		target_city = city_by_hex[hk]
	else:
		for nb in hex_neighbors(h.x, h.y):
			var nk := "%d,%d" % [nb.x, nb.y]
			if city_by_hex.has(nk):
				target_city = city_by_hex[nk]
				break
	if not target_city.is_empty():
		_clear_highlights()
		EventBus.modal_requested.emit("city_manage", target_city)
		return

	_clear_highlights()

# ============================================================================
# 主循环：WASD 平移 + 行军动画 + 炮弹/爆炸/伤害飘字特效 + 舰船空军律动
# ============================================================================
func _process(delta: float) -> void:
	if visible and cam_pivot != null:
		var pan := Vector2.ZERO
		if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): pan.y -= 1.0
		if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): pan.y += 1.0
		if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): pan.x -= 1.0
		if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): pan.x += 1.0
		if pan.length_squared() > 0.01:
			var pspd := cam_dist * 0.95 * delta
			cam_pivot.position.x = clampf(cam_pivot.position.x + pan.x * pspd, -BOARD_W * 0.5, BOARD_W * 0.5)
			cam_pivot.position.z = clampf(cam_pivot.position.z + pan.y * pspd, -BOARD_D * 0.5, BOARD_D * 0.5)
			_update_camera()

	# 平滑沿六角格行军动画
	var mi_idx := _march_anims.size() - 1
	while mi_idx >= 0:
		var anim: Dictionary = _march_anims[mi_idx]
		var pts: Array = anim["pts"]
		var seg: int = int(anim["seg"])
		var root: Node3D = anim["root"]
		if not is_instance_valid(root) or seg >= pts.size() - 1:
			_march_anims.remove_at(mi_idx)
		else:
			var nt: float = float(anim["t"]) + delta * 6.5
			if nt >= 1.0:
				root.position = pts[seg + 1]
				anim["seg"] = seg + 1
				anim["t"] = 0.0
			else:
				anim["t"] = nt
				var p0: Vector3 = pts[seg]
				var p1: Vector3 = pts[seg + 1]
				root.position = p0.lerp(p1, nt) + Vector3(0.0, sin(nt * PI) * 0.14, 0.0)
		mi_idx -= 1

	# 3D 抛物线炮弹动画
	var pi := _projectiles.size() - 1
	while pi >= 0:
		var pr: Dictionary = _projectiles[pi]
		var nt: float = float(pr["t"]) + delta
		var dur: float = float(pr["dur"])
		var node: MeshInstance3D = pr["node"]
		if nt >= dur:
			_spawn_explosion(pr["to"])
			node.queue_free()
			_projectiles.remove_at(pi)
		else:
			pr["t"] = nt
			var frac := nt / dur
			var p0: Vector3 = pr["from"]
			var p1: Vector3 = pr["to"]
			node.position = p0.lerp(p1, frac) + Vector3(0.0, sin(frac * PI) * 2.2, 0.0)
		pi -= 1

	# 3D 炮火爆炸膨胀淡出
	var ei := _explosions.size() - 1
	while ei >= 0:
		var ex: Dictionary = _explosions[ei]
		var nt: float = float(ex["t"]) + delta
		var dur: float = float(ex["dur"])
		var node: MeshInstance3D = ex["node"]
		if nt >= dur:
			node.queue_free()
			_explosions.remove_at(ei)
		else:
			ex["t"] = nt
			var frac := nt / dur
			var sc := 0.5 + sin(frac * PI) * 2.4
			node.scale = Vector3(sc, sc, sc)
		ei -= 1

	# 3D 飘字伤害上升
	var fi := _float_texts.size() - 1
	while fi >= 0:
		var ft: Dictionary = _float_texts[fi]
		var nt: float = float(ft["t"]) + delta
		var dur: float = float(ft["dur"])
		var lbl: Label3D = ft["node"]
		if nt >= dur:
			lbl.queue_free()
			_float_texts.remove_at(fi)
		else:
			ft["t"] = nt
			lbl.position.y += delta * 1.45
			lbl.modulate.a = 1.0 - (nt / dur)
		fi -= 1

	if unit_records.is_empty():
		return
	_unit_time += delta * 2.2
	for rec in unit_records:
		var dom := str(rec["domain"])
		if dom == "air" or dom == "sea":
			var mi: Node3D = rec["mi"]
			var amp := 0.045 if dom == "air" else 0.012
			mi.position.y = sin(_unit_time + float(rec["phase"])) * amp

func toggle_fog() -> void:
	show_geo = not show_geo
	if geo_root:
		geo_root.visible = show_geo

func explore_all_nearby() -> void:
	EventBus.toast_message.emit("⚔️ 点击宋军先移动后攻击 | Tab 切下一支部队 | G 换装升级 | 右键取消 | 滚轮/+-缩放！")

func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMagnifyGesture:
		var f: float = float(event.factor)
		if f > 0.01:
			cam_dist = clampf(cam_dist / f, 8.0, 185.0)
			_update_camera()
	elif event is InputEventMouseButton and event.pressed:
		var my: float = float(event.position.y)
		if my > 115.0 and my < get_viewport().get_visible_rect().size.y - 60.0:
			if event.button_index == MOUSE_BUTTON_WHEEL_UP:
				zoom_in()
			elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
				zoom_out()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_L:
			cycle_lighting()
		elif event.keycode == KEY_V and living_world:
			living_world.visible = not living_world.visible
			EventBus.toast_message.emit("🐎 已%s大地图生机动态" % ("开启" if living_world.visible else "关闭"))
		elif event.keycode == KEY_U and units_root:
			units_root.visible = not units_root.visible
			EventBus.toast_message.emit("⚔️ 已%s陆海空三军 3D 兵棋" % ("开启" if units_root.visible else "关闭"))
		elif event.keycode == KEY_G and selected_unit_idx != -1:
			upgrade_unit_at_index(selected_unit_idx)
		elif event.keycode == KEY_TAB:
			select_next_ready_unit()
		elif event.keycode == KEY_EQUAL or event.keycode == KEY_KP_ADD:
			zoom_in()
		elif event.keycode == KEY_MINUS or event.keycode == KEY_KP_SUBTRACT:
			zoom_out()
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
			if _can_undo_move:
				undo_selected_move()
			else:
				_clear_highlights()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				dragging_pan = true
				drag_moved = false
				drag_start = event.position
				last_mouse = event.position
			else:
				if dragging_pan and not drag_moved:
					_handle_map_click(event.position)
				dragging_pan = false
	elif event is InputEventMouseMotion and dragging_pan:
		var d: Vector2 = event.position - last_mouse
		last_mouse = event.position
		if (event.position - drag_start).length() > 6.0:
			drag_moved = true
		var speed := cam_dist * 0.0020
		cam_pivot.position.x = clampf(cam_pivot.position.x - d.x * speed, -BOARD_W * 0.5, BOARD_W * 0.5)
		cam_pivot.position.z = clampf(cam_pivot.position.z - d.y * speed, -BOARD_D * 0.5, BOARD_D * 0.5)
		_update_camera()
