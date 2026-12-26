extends Node3D
## 《临安风云：山河与沧溟》HD-2D 3D 大舆图 × 陆海空六角格战略战棋核心引擎（Godot 4 完整可玩版）
## 模块 A1-A5 全实装：
## - 78 座精雕 3D 历史名城 + 48 块 PBR 地形沙盘 + 活态生态 + 24 大高精雕塑 3D 兵模
## - A1: 选中宋军 3D 军团高亮 BFS 可行军六角格（陆/海/空通行与地形消耗）与射程内敌标
## - A2: 陆海空战斗结算（射程、反击、地形防御、补给线回血、攻城耐久与破城换旗）
## - A3: 点击宋城征兵（直接生成 3D 军团）、老兵跨时代一键换装升级 3D 兵模
## - A4: 敌方势力战略 AI（蒙古南下/异域巡防）与多国外交（宣战/议和/结盟/纳贡）
## - A5: 攻克汴京/太原/海外都城触发北方收复、尤里卡与战后异域后宫事件

const BOARD_W := 325.2
const BOARD_D := 117.25
const PX_SCALE := 20.0
const STEP_X := 39.0
const STEP_Y := 23.0

var cols: int = 166
var rows: int = 100
var factions: Dictionary = {}
var cities: Array = []
var city_by_id: Dictionary = {}
var city_by_hex: Dictionary = {} # "q,r" -> city dict
var routes: Array = []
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
var unit_records: Array[Dictionary] = [] # 动态战棋单位数组
var _unit_time: float = 0.0

# 战棋选中与高亮状态
var selected_unit_idx: int = -1
var reachable_hexes: Dictionary = {} # "q,r" -> Vector2i(q, r)
var attackable_hexes: Dictionary = {} # "q,r" -> Vector2i(q, r)
var highlight_root: Node3D
var _move_mat: StandardMaterial3D
var _atk_mat: StandardMaterial3D
var _sel_mat: StandardMaterial3D

func _ready() -> void:
	_load_data()
	shared_mats = CityLandmarkBuilder.create_shared_materials()
	_setup_lighting_and_camera()
	_build_crisp_pixel_hex_board()
	_build_all_3d_cities()
	_init_highlight_materials()
	_build_all_3d_units()
	_build_3d_routes()
	_build_geo_labels()
	_build_living_world()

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

	# 初始化城市归属与城防血量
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
	living_world.setup(hex_grid, cities, routes, hex_to_world)

func _setup_lighting_and_camera() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.06, 0.16, 0.28)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.84, 0.92)
	env.ambient_light_energy = 0.68
	env.glow_enabled = true
	env.glow_intensity = 0.42
	env.glow_bloom = 0.18
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	world_env = WorldEnvironment.new()
	_cached_env = env
	world_env.environment = null # 默认隐藏，切入世界舆图时由 Main.gd 激活
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-52, 30, 0)
	sun_light.light_color = Color(1.0, 0.94, 0.82)
	sun_light.light_energy = 1.45
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_max_distance = 260.0
	add_child(sun_light)

	cam_pivot = Node3D.new()
	cam_pivot.position = hex_to_world(133, 33) # 默认聚焦临安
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
	cam_pivot.position = Vector3(15.0, 0.0, -4.0)
	cam_dist = 155.0
	_update_camera()

func _init_highlight_materials() -> void:
	highlight_root = Node3D.new()
	add_child(highlight_root)
	_move_mat = StandardMaterial3D.new()
	_move_mat.albedo_color = Color(0.25, 0.88, 0.95, 0.52)
	_move_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_move_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_atk_mat = StandardMaterial3D.new()
	_atk_mat.albedo_color = Color(0.98, 0.24, 0.22, 0.64)
	_atk_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_atk_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_sel_mat = StandardMaterial3D.new()
	_sel_mat.albedo_color = Color(1.0, 0.86, 0.22, 0.78)
	_sel_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_sel_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED

func cycle_lighting() -> void:
	light_mode = (light_mode + 1) % 3
	var env := _cached_env
	if env == null:
		return
	var glow_mat: StandardMaterial3D = shared_mats[CityLandmarkBuilder.BUCKET_GLOW]
	if light_mode == 0:
		sun_light.rotation_degrees = Vector3(-48, 34, 0)
		sun_light.light_color = Color(1.0, 0.94, 0.82)
		sun_light.light_energy = 1.45
		env.ambient_light_color = Color(0.78, 0.84, 0.92)
		env.ambient_light_energy = 0.68
		env.background_color = Color(0.06, 0.16, 0.28)
		glow_mat.emission_energy_multiplier = 1.35
		EventBus.toast_message.emit("☀️ 已切换至【白昼暖阳】光照")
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
	return Vector3(px / PX_SCALE - BOARD_W * 0.5, 0.0, py / PX_SCALE - BOARD_D * 0.5)

func world_to_hex(wpos: Vector3) -> Vector2i:
	var px := (wpos.x + BOARD_W * 0.5) * PX_SCALE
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
		var ch := s[q]
		return int(ch.hex_to_int())
	if typeof(row_v) == TYPE_ARRAY and q >= 0 and q < row_v.size():
		return int(row_v[q])
	return 0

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
	# land
	if is_w:
		return 99
	if tid == 7 or tid == 8: # 山脉/雪峰
		return 2
	return 1

func _build_crisp_pixel_hex_board() -> void:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(BOARD_W, BOARD_D)
	mi.mesh = pm
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = load("res://assets/maps/hex_board_hd2d.png")
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mat.roughness = 0.88
	mat.metallic = 0.0
	mi.material_override = mat
	add_child(mi)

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

func _build_3d_routes() -> void:
	var st_l := SurfaceTool.new(); st_l.begin(Mesh.PRIMITIVE_LINES)
	var st_s := SurfaceTool.new(); st_s.begin(Mesh.PRIMITIVE_LINES)
	for rt in routes:
		if not city_by_id.has(rt[0]) or not city_by_id.has(rt[1]):
			continue
		var ca: Dictionary = city_by_id[rt[0]]
		var cb: Dictionary = city_by_id[rt[1]]
		var pa := hex_to_world(int(ca["q"]), int(ca["r"])) + Vector3(0, 0.06, 0)
		var pb := hex_to_world(int(cb["q"]), int(cb["r"])) + Vector3(0, 0.06, 0)
		if str(rt[2]) == "land":
			st_l.add_vertex(pa); st_l.add_vertex(pb)
		else:
			st_s.add_vertex(pa); st_s.add_vertex(pb)
	var ml := MeshInstance3D.new(); ml.mesh = st_l.commit()
	var mat_l := StandardMaterial3D.new(); mat_l.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_l.albedo_color = Color(0.95, 0.78, 0.36, 0.60); ml.material_override = mat_l; add_child(ml)
	var ms := MeshInstance3D.new(); ms.mesh = st_s.commit()
	var mat_s := StandardMaterial3D.new(); mat_s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_s.albedo_color = Color(0.45, 0.90, 0.88, 0.60); ms.material_override = mat_s; add_child(ms)

func _build_geo_labels() -> void:
	geo_root = Node3D.new()
	add_child(geo_root)
	for g in geo_features:
		var px := float(g["x"]) * float(cols) * STEP_X
		var py := float(g["y"]) * float(rows) * STEP_Y + 14.0
		var pos := Vector3(px / PX_SCALE - BOARD_W * 0.5, 0.45, py / PX_SCALE - BOARD_D * 0.5)
		var lbl := Label3D.new()
		lbl.text = str(g["name"])
		lbl.position = pos
		lbl.font_size = 24
		lbl.outline_size = 6
		lbl.modulate = Color(0.92, 0.96, 0.88, 0.88)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		geo_root.add_child(lbl)

# ============================================================================
# 3D 战棋军团生成、招募、跨时代升级与状态同步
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
	var mi := MeshInstance3D.new()
	mi.mesh = _get_unit_mesh(uid, dom, col_hex)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	var sc := 0.044 if dom == "sea" else (0.040 if dom == "air" else 0.042)
	mi.scale = Vector3(sc, sc, sc)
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
		"acted": bool(u_data.get("acted", false)),
		"root": root, "mi": mi, "lbl": lbl,
		"phase": float(unit_records.size()) * 0.9,
	}
	_refresh_unit_label(rec)
	unit_records.append(rec)
	return rec

func _refresh_unit_label(rec: Dictionary) -> void:
	var lbl: Label3D = rec["lbl"]
	var dom := str(rec["domain"])
	var icon := "⚓" if dom == "sea" else ("🎈" if dom == "air" else "⚔️")
	var short_name := str(rec["name"]).split("·")[0]
	var act_mark := "✓" if bool(rec["acted"]) else ""
	lbl.text = "%s%s(%d)%s" % [icon, short_name, int(rec["hp"]), act_mark]
	if str(rec["faction"]) == "song":
		lbl.modulate = Color(0.65, 0.65, 0.65) if bool(rec["acted"]) else Color(1.0, 0.95, 0.62)
	else:
		lbl.modulate = Color(1.0, 0.68, 0.62)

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
	var req_tech := str(udef.get("req_tech", ""))
	if not GameState.has_tech(req_tech):
		EventBus.toast_message.emit("尚未研发前置科技，无法招募【%s】！" % udef["name"])
		return false
	var cost_s := int(udef.get("cost_silver", 150))
	if str(udef.get("domain", "land")) == "sea" and GameState.has_policy("pol_maritime_hub"):
		cost_s = int(float(cost_s) * 0.8)
	var cost_i := int(udef.get("cost_iron", 0))
	var cost_c := int(udef.get("cost_coal", 0))
	var cost_t := int(udef.get("cost_timber", 0))
	var cost_h := int(udef.get("cost_horses", 0))
	if GameState.silver < cost_s or int(GameState.resources["iron"]) < cost_i or int(GameState.resources["coal"]) < cost_c or int(GameState.resources["timber"]) < cost_t or int(GameState.resources["horses"]) < cost_h:
		EventBus.toast_message.emit("资源不足（需银%d 铁%d 煤%d 木%d 马%d）！" % [cost_s, cost_i, cost_c, cost_t, cost_h])
		return false

	# 寻找城池或相邻合法空六角格放置新军团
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
	_sync_units_to_gamestate()
	EventBus.sound_requested.emit("drum")
	EventBus.toast_message.emit("⚔️ 【%s】已成功招募新军：%s！" % [c["name"], udef["name"]])
	EventBus.state_changed.emit()
	return true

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
		EventBus.toast_message.emit("需先在科技树解锁【%s】对应的前置科技！" % ndef.get("name", target_id))
		return false
	if GameState.silver < 180:
		EventBus.toast_message.emit("换装升级需要实银 180 贯！")
		return false
	GameState.silver -= 180
	rec["id"] = target_id
	rec["name"] = str(ndef["name"])
	rec["atk"] = int(ndef["atk"])
	rec["def"] = int(ndef["def"])
	rec["mp"] = int(ndef["mp"])
	rec["rng"] = int(ndef["rng"])
	rec["hp"] = int(ndef["hp"])
	rec["max_hp"] = int(ndef["hp"])
	var mi: MeshInstance3D = rec["mi"]
	mi.mesh = _get_unit_mesh(target_id, str(rec["domain"]), str(rec["color"]))
	_refresh_unit_label(rec)
	_sync_units_to_gamestate()
	EventBus.sound_requested.emit("fanfare")
	EventBus.toast_message.emit("⬆️ 换装成功！已升级为新时代 3D 兵模【%s】！" % ndef["name"])
	EventBus.state_changed.emit()
	return true

# ============================================================================
# A1 / A2: 选中、BFS 寻路范围、战斗与攻城占领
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
	reachable_hexes.clear()
	attackable_hexes.clear()
	for ch in highlight_root.get_children():
		ch.queue_free()

func _select_unit(idx: int) -> void:
	_clear_highlights()
	selected_unit_idx = idx
	var u: Dictionary = unit_records[idx]
	var sq := int(u["q"]); var sr := int(u["r"])
	var mp := int(u["mp"]); var rng := int(u["rng"])
	var dom := str(u["domain"])

	# BFS 计算可行军六角格
	if not bool(u["acted"]):
		var best_cost := {"%d,%d" % [sq, sr]: 0}
		var queue: Array[Vector3i] = [Vector3i(sq, sr, 0)]
		while not queue.is_empty():
			var cur: Vector3i = queue.pop_front()
			for nb in hex_neighbors(cur.x, cur.y):
				var step_c := _move_cost(dom, nb.x, nb.y)
				var nc := cur.z + step_c
				if nc > mp:
					continue
				var k := "%d,%d" % [nb.x, nb.y]
				if not best_cost.has(k) or nc < int(best_cost[k]):
					best_cost[k] = nc
					if _unit_index_at(nb.x, nb.y) == -1:
						reachable_hexes[k] = nb
					queue.append(Vector3i(nb.x, nb.y, nc))

		# 计算射程内可攻击的敌军与敌城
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

	_spawn_hex_ring(sq, sr, _sel_mat, 0.82)
	for k in reachable_hexes:
		var h: Vector2i = reachable_hexes[k]
		_spawn_hex_ring(h.x, h.y, _move_mat, 0.72)
	for k in attackable_hexes:
		var h: Vector2i = attackable_hexes[k]
		_spawn_hex_ring(h.x, h.y, _atk_mat, 0.86)

	var udef: Dictionary = GameState.game_data.get("units", {}).get(str(u["id"]), {})
	var upg_hint := "（按 G 可换装升级！）" if str(udef.get("upgrade_to", "")) != "" else ""
	EventBus.toast_message.emit("已选中【%s】血量:%d 攻:%d 防:%d 移:%d 射:%d %s" % [u["name"], int(u["hp"]), int(u["atk"]), int(u["def"]), mp, rng, upg_hint])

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

func _resolve_unit_attack(atk_idx: int, def_idx: int) -> void:
	var a: Dictionary = unit_records[atk_idx]
	var d: Dictionary = unit_records[def_idx]
	var tid := get_terrain_id(int(d["q"]), int(d["r"]))
	var terr_def := 1.25 if (tid == 7 or tid == 8) else (1.15 if city_by_hex.has("%d,%d" % [int(d["q"]), int(d["r"])]) else 1.0)
	var tech_mult := 1.15 if (str(a["faction"]) == "song" and GameState.has_tech("tech_thunder_bomb")) else 1.0
	var raw_dmg := float(a["atk"]) * tech_mult * 0.88 - float(d["def"]) * terr_def * 0.34
	var dmg := maxi(12, int(round(raw_dmg)))
	d["hp"] = maxi(0, int(d["hp"]) - dmg)
	a["acted"] = true
	EventBus.sound_requested.emit("cannon" if int(a["rng"]) >= 2 else "drum")

	var msg := "⚔️ 【%s】重创【%s】-%d 兵力！" % [a["name"], d["name"], dmg]
	# 近战反击
	if int(d["hp"]) > 0 and hex_distance(int(a["q"]), int(a["r"]), int(d["q"]), int(d["r"])) <= int(d["rng"]):
		var counter := maxi(6, int(round(float(d["atk"]) * 0.45 - float(a["def"]) * 0.28)))
		a["hp"] = maxi(0, int(a["hp"]) - counter)
		msg += "（敌反击 -%d）" % counter

	if int(d["hp"]) <= 0:
		msg += " 💥 敌军全歼！"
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
			_refresh_unit_label(a)

	_sync_units_to_gamestate()
	EventBus.toast_message.emit(msg)

func _resolve_city_siege(atk_idx: int, c: Dictionary) -> void:
	var a: Dictionary = unit_records[atk_idx]
	var siege_mult := float(a.get("siege_bonus", 1.0))
	if str(a["faction"]) == "song" and GameState.has_tech("tech_bronze_cannon"):
		siege_mult += 0.25
	var dmg := maxi(18, int(round(float(a["atk"]) * 0.95 * siege_mult)))
	c["hp"] = maxi(0, int(c["hp"]) - dmg)
	a["acted"] = true
	_refresh_unit_label(a)
	EventBus.sound_requested.emit("cannon")

	if int(c["hp"]) <= 0:
		var old_fac := str(c["owner"])
		c["owner"] = str(a["faction"])
		c["hp"] = int(float(c["max_hp"]) * 0.6)
		_refresh_city_label(c)
		if str(a["faction"]) == "song":
			GameState.on_city_conquered_by_song(str(c["id"]), str(c["name"]), old_fac)
		else:
			GameState.city_owners[str(c["id"])] = str(a["faction"])
			EventBus.toast_message.emit("⚠️ 急报！【%s】被敌军攻陷！" % c["name"])
	else:
		_refresh_city_label(c)
		EventBus.toast_message.emit("🔥 【%s】猛攻城池【%s】，城防 -%d（剩余 %d/%d）！" % [a["name"], c["name"], dmg, int(c["hp"]), int(c["max_hp"])])
	_sync_units_to_gamestate()

# ============================================================================
# A4: 结束战略回合 & 敌军 AI 推进
# ============================================================================
func end_strategic_turn() -> void:
	_clear_highlights()
	# 1. 宋军补给回血 & 重置行动
	var supply_hexes: Array[Vector2i] = []
	for c in cities:
		if str(c["owner"]) == "song":
			supply_hexes.append(Vector2i(int(c["q"]), int(c["r"])))
	for u in unit_records:
		if str(u["faction"]) == "song" and str(u["id"]) == "song_supply":
			supply_hexes.append(Vector2i(int(u["q"]), int(u["r"])))

	for u in unit_records:
		u["acted"] = false
		if str(u["faction"]) == "song":
			var supplied := false
			for sh in supply_hexes:
				if hex_distance(int(u["q"]), int(u["r"]), sh.x, sh.y) <= 4:
					supplied = true
					break
			if supplied and int(u["hp"]) < int(u["max_hp"]):
				u["hp"] = mini(int(u["max_hp"]), int(u["hp"]) + 15)
		_refresh_unit_label(u)

	# 2. 敌军 AI 行动（交战中的敌军向最近宋军或宋城推进并进攻）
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
		if best_song_i != -1 and best_d <= int(e["rng"]):
			_resolve_unit_attack(idx, best_song_i)
			ai_actions += 1
		elif best_song_i != -1 and best_d <= 12:
			# 朝目标宋军前进一步
			var tq := int(unit_records[best_song_i]["q"])
			var target_r := int(unit_records[best_song_i]["r"])
			var best_nb := Vector2i(eq, er)
			var best_nd := best_d
			for nb in hex_neighbors(eq, er):
				if _unit_index_at(nb.x, nb.y) != -1:
					continue
				if _move_cost(str(e["domain"]), nb.x, nb.y) < 99:
					var nd := hex_distance(nb.x, nb.y, tq, target_r)
					if nd < best_nd:
						best_nd = nd
						best_nb = nb
			if best_nb.x != eq or best_nb.y != er:
				e["q"] = best_nb.x; e["r"] = best_nb.y
				(e["root"] as Node3D).position = hex_to_world(best_nb.x, best_nb.y)
				ai_actions += 1
		idx += 1

	_sync_units_to_gamestate()
	# 战略回合直接推进 1 个月（走完整月度财政/复苏/奏折结算）
	GameState.time_slot = 3
	GameState.advance_time()
	EventBus.sound_requested.emit("drum")
	EventBus.toast_message.emit("🗓️ 战略回合推进至 %s（敌军行动 %d 次，宋军已重整完毕）！" % [GameState.get_date_string(), ai_actions])

# ============================================================================
# 鼠标点击/拖拽与键盘交互
# ============================================================================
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

	# 1. 若已有选中宋军，优先处理攻击与行军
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
			u["q"] = h.x; u["r"] = h.y
			u["acted"] = true
			(u["root"] as Node3D).position = hex_to_world(h.x, h.y)
			_refresh_unit_label(u)
			_sync_units_to_gamestate()
			EventBus.sound_requested.emit("click")
			EventBus.toast_message.emit("🚩 【%s】已行军至六角格 (%d, %d)" % [u["name"], h.x, h.y])
			_clear_highlights()
			return

	# 2. 点击宋军单位 -> 选中并高亮行军/攻击范围
	if clicked_u != -1 and str(unit_records[clicked_u]["faction"]) == "song":
		_select_unit(clicked_u)
		return

	# 3. 点击任意城池（精确格或邻近 1 格内）-> 打开城池征兵/外交面板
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

	if unit_records.is_empty():
		return
	_unit_time += delta * 2.2
	for rec in unit_records:
		var dom := str(rec["domain"])
		if dom == "air" or dom == "sea":
			var mi: MeshInstance3D = rec["mi"]
			var amp := 0.045 if dom == "air" else 0.012
			mi.position.y = sin(_unit_time + float(rec["phase"])) * amp

func toggle_fog() -> void:
	show_geo = not show_geo
	if geo_root:
		geo_root.visible = show_geo

func explore_all_nearby() -> void:
	EventBus.toast_message.emit("⚔️ 滚轮/+-放大缩小 | 拖拽/WASD平移 | 点击宋军行军攻击 | 点击城池征兵外交！")

func _input(event: InputEvent) -> void:
	if not visible:
		return
	# 无论顶部按钮是否持有焦点，滚轮、触控板双指缩放与 +/- 键均可直接缩放世界地图！
	if event is InputEventMagnifyGesture:
		var f: float = float(event.factor)
		if f > 0.01:
			cam_dist = clampf(cam_dist / f, 8.0, 185.0)
			_update_camera()
	elif event is InputEventMouseButton and event.pressed:
		var my := event.position.y
		if my > 70.0 and my < get_viewport().get_visible_rect().size.y - 52.0:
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
		elif event.keycode == KEY_EQUAL or event.keycode == KEY_KP_ADD:
			zoom_in()
		elif event.keycode == KEY_MINUS or event.keycode == KEY_KP_SUBTRACT:
			zoom_out()
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_RIGHT and event.pressed:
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
