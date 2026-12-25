extends Node3D
## 《临安风云：山河与沧溟》HD-2D 混合精雕 3D 地标城池大舆图（Godot 4 终极版）
## 架构：6504×2345 原生 Nearest 像素六角格立体沙盘底座 + 78 座精雕真 3D 城池
## （含 24 座历史名城专属奇观建筑 + 54 座 8 大文明重镇）+ 实时太阳光投影 + L 键昼夜切换

const BOARD_W := 325.2   # 6504 / 20.0
const BOARD_D := 117.25  # 2345 / 20.0
const PX_SCALE := 20.0
const STEP_X := 39.0
const STEP_Y := 23.0

var cols: int = 166
var rows: int = 100
var factions: Dictionary = {}
var cities: Array = []
var routes: Array = []
var geo_features: Array = []
var city_nodes: Dictionary = {}

var camera: Camera3D
var cam_pivot: Node3D
var sun_light: DirectionalLight3D
var world_env: WorldEnvironment
var shared_mats: Array[StandardMaterial3D] = []
var light_mode: int = 0 # 0=白昼暖阳, 1=黄昏鎏金, 2=夜景灯火

var cam_dist: float = 28.0
const TILT_PITCH := -44.0
var dragging_pan: bool = false
var last_mouse := Vector2.ZERO
var show_geo: bool = true
var geo_root: Node3D

var faction_style_idx := {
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
var unit_anim_nodes: Array = []
var _unit_time: float = 0.0

func _ready() -> void:
	_load_data()
	shared_mats = CityLandmarkBuilder.create_shared_materials()
	_setup_lighting_and_camera()
	_build_crisp_pixel_hex_board()
	_build_all_3d_cities()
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
	world_env.environment = env
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-48, 34, 0)
	sun_light.light_color = Color(1.0, 0.94, 0.82)
	sun_light.light_energy = 1.45
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_max_distance = 180.0
	add_child(sun_light)

	cam_pivot = Node3D.new()
	cam_pivot.position = hex_to_world(133, 33) # 默认聚焦大宋行在临安
	add_child(cam_pivot)

	camera = Camera3D.new()
	camera.fov = 35.0
	camera.far = 480.0
	cam_pivot.add_child(camera)
	_update_camera()

func cycle_lighting() -> void:
	light_mode = (light_mode + 1) % 3
	var env := world_env.environment
	var glow_mat := shared_mats[CityLandmarkBuilder.BUCKET_GLOW]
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
	if camera == null: return
	var pr := deg_to_rad(TILT_PITCH)
	camera.position = Vector3(0.0, -sin(pr) * cam_dist, cos(pr) * cam_dist)
	camera.look_at(cam_pivot.position, Vector3.UP)

func hex_to_world(q: int, r: int) -> Vector3:
	var px := float(q) * STEP_X + (STEP_X * 0.5 if (r & 1) == 1 else 0.0) + 20.0
	var py := float(r) * STEP_Y + 34.0
	return Vector3(px / PX_SCALE - BOARD_W * 0.5, 0.0, py / PX_SCALE - BOARD_D * 0.5)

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
		var cid: String = str(c.get("id", ""))
		var q := int(c.get("q", 0))
		var r := int(c.get("r", 0))
		var pos := hex_to_world(q, r)
		var fac: Dictionary = factions.get(c["faction"], {})
		var fcol: Color = Color.html(str(fac.get("color", "#e6b84c")))
		var si: int = faction_style_idx.get(c["faction"], 0)
		var tier := 2 if c["tier"] == "T4" else (1 if c["tier"] == "T3" else 0)
		var is_bespoke := CityLandmarkBuilder.is_bespoke(cid)

		var root := Node3D.new()
		root.position = pos

		# 使用精雕多材质 ArrayMesh 生成真 3D 历史地标（单城单 MeshInstance3D，极速 60 FPS）
		var builder := CityLandmarkBuilder.new()
		var city_mesh := builder.build_city_mesh(c, fcol, si, shared_mats)
		var mi := MeshInstance3D.new()
		mi.mesh = city_mesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var sc := 0.047 if (is_bespoke and tier == 2) else (0.043 if is_bespoke else (0.044 if tier == 2 else (0.040 if tier == 1 else 0.036)))
		mi.scale = Vector3(sc, sc, sc)
		mi.rotation.y = -0.26 # 略微斜转 15° 展现立体正面与侧立面层次
		root.add_child(mi)

		var lbl := Label3D.new()
		var prefix := "👑" if tier == 2 else ("🛡️" if c.get("chokepoint", false) else ("⚓" if c.get("is_port", false) else ""))
		lbl.text = prefix + str(c["name"])
		lbl.position = Vector3(0.0, 1.35 if is_bespoke else (1.15 if tier == 2 else 0.95), 0.0)
		lbl.font_size = 34 if (tier == 2 or is_bespoke) else 25
		lbl.outline_size = 8
		lbl.modulate = Color(1.0, 0.94, 0.72) if (tier == 2 or is_bespoke) else Color(0.95, 0.92, 0.86)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		root.add_child(lbl)

		add_child(root)
		city_nodes[cid] = root

func _build_3d_routes() -> void:
	var by_id := {}
	for c in cities:
		by_id[c["id"]] = c
	var st_l := SurfaceTool.new()
	st_l.begin(Mesh.PRIMITIVE_LINES)
	var st_s := SurfaceTool.new()
	st_s.begin(Mesh.PRIMITIVE_LINES)
	for rt in routes:
		if not by_id.has(rt[0]) or not by_id.has(rt[1]): continue
		var ca = by_id[rt[0]]; var cb = by_id[rt[1]]
		var pa := hex_to_world(int(ca["q"]), int(ca["r"])) + Vector3(0, 0.06, 0)
		var pb := hex_to_world(int(cb["q"]), int(cb["r"])) + Vector3(0, 0.06, 0)
		if rt[2] == "land":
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
		lbl.text = g["name"]
		lbl.position = pos
		lbl.font_size = 24
		lbl.outline_size = 6
		lbl.modulate = Color(0.92, 0.96, 0.88, 0.88)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		geo_root.add_child(lbl)

func _build_all_3d_units() -> void:
	units_root = Node3D.new()
	add_child(units_root)
	var mesh_cache := {}
	for idx in UnitModelBuilder.WORLD_UNITS.size():
		var u: Dictionary = UnitModelBuilder.WORLD_UNITS[idx]
		var uid: String = str(u["id"])
		var dom: String = str(u["domain"])
		var fcol := Color.html(str(u["color"]))
		var cache_key := uid + "_" + str(u["color"])
		var umesh: ArrayMesh
		if mesh_cache.has(cache_key):
			umesh = mesh_cache[cache_key]
		else:
			var ub := UnitModelBuilder.new()
			umesh = ub.build_unit_mesh(uid, dom, fcol, shared_mats)
			mesh_cache[cache_key] = umesh

		var root := Node3D.new()
		root.position = hex_to_world(int(u["q"]), int(u["r"]))
		var mi := MeshInstance3D.new()
		mi.mesh = umesh
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		var sc := 0.044 if dom == "sea" else (0.040 if dom == "air" else 0.042)
		mi.scale = Vector3(sc, sc, sc)
		mi.rotation.y = -0.24
		root.add_child(mi)

		var lbl := Label3D.new()
		var icon := "⚓" if dom == "sea" else ("🎈" if dom == "air" else "⚔️")
		lbl.text = icon + str(u["name"]).split("·")[0]
		lbl.position = Vector3(0.0, 0.96 if dom == "air" else 0.72, 0.0)
		lbl.font_size = 22
		lbl.outline_size = 6
		lbl.modulate = Color(1.0, 0.95, 0.78) if fcol.r > 0.8 else Color(0.96, 0.90, 0.84)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		root.add_child(lbl)

		units_root.add_child(root)
		if dom == "air" or dom == "sea":
			unit_anim_nodes.append({"node": mi, "amp": 0.045 if dom == "air" else 0.012, "phase": float(idx) * 0.9})

func _process(delta: float) -> void:
	if unit_anim_nodes.is_empty(): return
	_unit_time += delta * 2.2
	for item in unit_anim_nodes:
		var mi: MeshInstance3D = item["node"]
		mi.position.y = sin(_unit_time + float(item["phase"])) * float(item["amp"])

func toggle_fog() -> void:
	show_geo = not show_geo
	if geo_root: geo_root.visible = show_geo

func explore_all_nearby() -> void:
	EventBus.toast_message.emit("HD-2D 3D 大舆图就绪（78 城 + 26 支三军精雕兵模 · L 昼夜 / V 生机 / U 兵棋）！")

func _unhandled_input(event: InputEvent) -> void:
	if not visible: return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_L:
			cycle_lighting()
		elif event.keycode == KEY_V and living_world:
			living_world.visible = not living_world.visible
			EventBus.toast_message.emit("🐎 已%s大地图生机动态（草原牛马/丝路驼队/远洋航船/飞鸟/炊烟）" % ("开启" if living_world.visible else "关闭"))
		elif event.keycode == KEY_U and units_root:
			units_root.visible = not units_root.visible
			EventBus.toast_message.emit("⚔️ 已%s陆海空三军 24 大精雕 3D 兵棋" % ("开启" if units_root.visible else "关闭"))
	elif event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam_dist = clampf(cam_dist * 0.85, 5.0, 145.0); _update_camera()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam_dist = clampf(cam_dist * 1.18, 5.0, 145.0); _update_camera()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			dragging_pan = event.pressed; last_mouse = event.position
	elif event is InputEventMouseMotion and dragging_pan:
		var d: Vector2 = event.position - last_mouse; last_mouse = event.position
		var speed := cam_dist * 0.0018
		cam_pivot.position.x = clampf(cam_pivot.position.x - d.x * speed, -BOARD_W * 0.5, BOARD_W * 0.5)
		cam_pivot.position.z = clampf(cam_pivot.position.z - d.y * speed, -BOARD_D * 0.5, BOARD_D * 0.5)
		_update_camera()
