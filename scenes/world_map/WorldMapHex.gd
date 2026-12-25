extends Node3D
## 《临安风云：山河与沧溟》HD-2D 混合真 3D 城池大舆图（Godot 4 终极版）
## 架构：6504×2345 原生 Nearest 像素六角格立体沙盘底座 + 78 座 8 大文明真 3D 多部件微缩城池模型 + 实时太阳光投影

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
var cam_dist: float = 34.0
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

var mats: Dictionary = {}

func _ready() -> void:
	_load_data()
	_init_materials()
	_setup_lighting_and_camera()
	_build_crisp_pixel_hex_board()
	_build_all_3d_cities()
	_build_3d_routes()
	_build_geo_labels()

func _load_data() -> void:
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

func _make_mat(col: Color, rough: float = 0.72, metal: float = 0.08, emit: Color = Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = col; m.roughness = rough; m.metallic = metal
	if emit != Color.BLACK:
		m.emission_enabled = true; m.emission = emit; m.emission_energy_multiplier = 1.8
	return m

func _init_materials() -> void:
	var m_song_wall := StandardMaterial3D.new()
	var wall_alb := load("res://assets/maps/pbr_wall_albedo.jpg") as Texture2D
	if wall_alb:
		m_song_wall.albedo_texture = wall_alb
		m_song_wall.uv1_scale = Vector3(2.5, 1.2, 1.0)
	else:
		m_song_wall.albedo_color = Color(0.50, 0.54, 0.58)
	m_song_wall.roughness = 0.78
	mats["song_wall"] = m_song_wall
	mats["vermilion"] = _make_mat(Color(0.72, 0.21, 0.18), 0.62, 0.05)
	mats["song_roof"] = _make_mat(Color(0.18, 0.29, 0.38), 0.58, 0.14)
	mats["gold"]      = _make_mat(Color(0.95, 0.78, 0.32), 0.28, 0.78)
	mats["glow"]      = _make_mat(Color(1.0, 0.88, 0.48), 0.35, 0.0, Color(1.0, 0.78, 0.32))
	mats["white_wall"]= _make_mat(Color(0.94, 0.92, 0.88), 0.75, 0.02)
	mats["jp_roof"]   = _make_mat(Color(0.15, 0.19, 0.25), 0.52, 0.16)
	mats["sakura"]    = _make_mat(Color(0.95, 0.60, 0.70), 0.85, 0.0)
	mats["wood"]      = _make_mat(Color(0.52, 0.38, 0.24), 0.82, 0.02)
	mats["yurt"]      = _make_mat(Color(0.93, 0.89, 0.78), 0.82, 0.0)
	mats["crimson"]   = _make_mat(Color(0.78, 0.18, 0.18), 0.58, 0.06)
	mats["sand_wall"] = _make_mat(Color(0.84, 0.74, 0.54), 0.78, 0.03)
	mats["turquoise"] = _make_mat(Color(0.15, 0.64, 0.61), 0.32, 0.28)
	mats["red_stone"] = _make_mat(Color(0.76, 0.42, 0.28), 0.76, 0.04)
	mats["angkor"]    = _make_mat(Color(0.66, 0.60, 0.49), 0.82, 0.04)
	mats["coral"]     = _make_mat(Color(0.90, 0.87, 0.80), 0.78, 0.02)
	mats["euro_stone"]= _make_mat(Color(0.64, 0.66, 0.70), 0.74, 0.06)
	mats["euro_blue"] = _make_mat(Color(0.22, 0.34, 0.58), 0.54, 0.14)

func _setup_lighting_and_camera() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.06, 0.16, 0.28)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.78, 0.84, 0.92)
	env.ambient_light_energy = 0.68
	env.glow_enabled = true; env.glow_intensity = 0.38
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	var we := WorldEnvironment.new(); we.environment = env; add_child(we)

	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-48, 34, 0)
	sun_light.light_color = Color(1.0, 0.94, 0.82)
	sun_light.light_energy = 1.45
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_max_distance = 160.0
	add_child(sun_light)

	cam_pivot = Node3D.new()
	cam_pivot.position = hex_to_world(131, 33)
	add_child(cam_pivot)

	camera = Camera3D.new()
	camera.fov = 36.0; camera.far = 450.0
	cam_pivot.add_child(camera)
	_update_camera()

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
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	mat.roughness = 0.92
	mat.metallic = 0.0
	mi.material_override = mat
	add_child(mi)

func _add_box(parent: Node3D, sz: Vector3, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new(); bm.size = sz
	mi.mesh = bm; mi.position = pos; mi.material_override = mat
	parent.add_child(mi)

func _add_cyl(parent: Node3D, rt: float, rb: float, h: float, seg: int, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new(); cm.top_radius = rt; cm.bottom_radius = rb; cm.height = h; cm.radial_segments = seg
	mi.mesh = cm; mi.position = pos; mi.material_override = mat
	parent.add_child(mi)

func _add_sphere(parent: Node3D, rad: float, h: float, pos: Vector3, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new(); sm.radius = rad; sm.height = h; sm.radial_segments = 16; sm.rings = 10
	mi.mesh = sm; mi.position = pos; mi.material_override = mat
	parent.add_child(mi)

func _build_3d_city_model(root: Node3D, si: int, tier: int, fcol: Color) -> void:
	var s := 1.12 if tier == 2 else (0.86 if tier == 1 else 0.66)
	var fmat := _make_mat(fcol, 0.45, 0.15)

	# 底座势力光环
	_add_cyl(root, 1.02 * s, 1.08 * s, 0.06, 6, Vector3(0, 0.03, 0), fmat)

	if si == 0: # 大宋：青砖城郭 + 四角敌楼 + 朱红重檐歇山皇城 + 金脊 + 龙旗
		_add_box(root, Vector3(1.55*s, 0.42*s, 1.38*s), Vector3(0, 0.24*s, 0), mats["song_wall"])
		_add_box(root, Vector3(0.42*s, 0.34*s, 0.14*s), Vector3(0, 0.20*s, 0.72*s), mats["vermilion"])
		if tier >= 1:
			for sx in [-0.74*s, 0.74*s]:
				for sz in [-0.66*s, 0.66*s]:
					_add_box(root, Vector3(0.32*s, 0.62*s, 0.32*s), Vector3(sx, 0.34*s, sz), mats["song_wall"])
					_add_cyl(root, 0.04*s, 0.28*s, 0.26*s, 4, Vector3(sx, 0.76*s, sz), mats["song_roof"])
		_add_box(root, Vector3(0.98*s, 0.46*s, 0.80*s), Vector3(0, 0.66*s, 0), mats["vermilion"])
		_add_cyl(root, 0.26*s, 0.92*s, 0.36*s, 4, Vector3(0, 1.06*s, 0), mats["song_roof"])
		if tier == 2:
			_add_box(root, Vector3(0.58*s, 0.36*s, 0.50*s), Vector3(0, 1.34*s, 0), mats["vermilion"])
			_add_cyl(root, 0.08*s, 0.62*s, 0.34*s, 4, Vector3(0, 1.66*s, 0), mats["song_roof"])
			_add_box(root, Vector3(0.42*s, 0.09*s, 0.10*s), Vector3(0, 1.85*s, 0), mats["gold"])
			_add_box(root, Vector3(0.66*s, 0.14*s, 0.84*s), Vector3(0, 0.66*s, 0), mats["glow"])

	elif si == 1: # 日本：石垣 + 多重白墙黑瓦天守阁 + 金鯱 + 樱花 + 鸟居
		_add_cyl(root, 0.74*s, 0.96*s, 0.44*s, 4, Vector3(0, 0.24*s, 0), mats["euro_stone"])
		_add_box(root, Vector3(0.95*s, 0.40*s, 0.88*s), Vector3(0, 0.64*s, 0), mats["white_wall"])
		_add_cyl(root, 0.30*s, 0.96*s, 0.28*s, 4, Vector3(0, 0.96*s, 0), mats["jp_roof"])
		if tier >= 1:
			_add_box(root, Vector3(0.68*s, 0.34*s, 0.64*s), Vector3(0, 1.20*s, 0), mats["white_wall"])
			_add_cyl(root, 0.20*s, 0.72*s, 0.26*s, 4, Vector3(0, 1.48*s, 0), mats["jp_roof"])
		if tier == 2:
			_add_box(root, Vector3(0.44*s, 0.28*s, 0.42*s), Vector3(0, 1.70*s, 0), mats["white_wall"])
			_add_cyl(root, 0.05*s, 0.48*s, 0.24*s, 4, Vector3(0, 1.94*s, 0), mats["jp_roof"])
			_add_box(root, Vector3(0.32*s, 0.08*s, 0.08*s), Vector3(0, 2.08*s, 0), mats["gold"])
		_add_sphere(root, 0.24*s, 0.36*s, Vector3(-0.78*s, 0.44*s, 0.46*s), mats["sakura"])

	elif si == 2: # 蒙古：木栅寨墙 + 环绕白毡包 + 鎏金大汗金帐
		_add_cyl(root, 0.96*s, 1.02*s, 0.32*s, 10, Vector3(0, 0.18*s, 0), mats["wood"])
		_add_cyl(root, 0.56*s, 0.60*s, 0.44*s, 12, Vector3(0, 0.50*s, 0), mats["yurt"])
		_add_cyl(root, 0.04*s, 0.64*s, 0.48*s, 12, Vector3(0, 0.96*s, 0), mats["gold"] if tier == 2 else mats["yurt"])
		if tier >= 1:
			for ang in [0.0, 2.1, 4.2]:
				var ox := cos(ang) * 0.68 * s; var oz := sin(ang) * 0.62 * s
				_add_cyl(root, 0.24*s, 0.26*s, 0.26*s, 8, Vector3(ox, 0.38*s, oz), mats["yurt"])
				_add_cyl(root, 0.02*s, 0.28*s, 0.22*s, 8, Vector3(ox, 0.60*s, oz), mats["yurt"])

	elif si == 3: # 阿拉伯：沙石城郭 + 3D 孔雀蓝釉大穹顶 + 宣礼塔
		_add_box(root, Vector3(1.48*s, 0.46*s, 1.36*s), Vector3(0, 0.26*s, 0), mats["sand_wall"])
		_add_sphere(root, 0.56*s, 0.92*s, Vector3(0, 0.80*s, 0), mats["turquoise"])
		_add_cyl(root, 0.03*s, 0.06*s, 0.34*s, 6, Vector3(0, 1.38*s, 0), mats["gold"])
		if tier >= 1:
			var m_pos := [Vector3(-0.68*s, 0.86*s, -0.58*s), Vector3(0.68*s, 0.86*s, -0.58*s)]
			if tier == 2:
				m_pos.append(Vector3(-0.68*s, 0.78*s, 0.58*s))
				m_pos.append(Vector3(0.68*s, 0.78*s, 0.58*s))
			for mp in m_pos:
				_add_cyl(root, 0.11*s, 0.14*s, 1.25*s, 8, mp, mats["sand_wall"])
				_add_cyl(root, 0.0, 0.14*s, 0.32*s, 8, mp + Vector3(0, 0.76*s, 0), mats["turquoise"])

	elif si == 4: # 天竺：红砂岩宫城 + 层叠金塔 + 侧白圆顶
		_add_box(root, Vector3(1.44*s, 0.46*s, 1.32*s), Vector3(0, 0.26*s, 0), mats["red_stone"])
		_add_cyl(root, 0.08*s, 0.58*s, 1.25*s, 6, Vector3(0, 1.06*s, 0), mats["red_stone"])
		if tier >= 1:
			_add_sphere(root, 0.24*s, 0.36*s, Vector3(-0.56*s, 0.62*s, 0.42*s), mats["white_wall"])
			_add_sphere(root, 0.24*s, 0.36*s, Vector3(0.56*s, 0.62*s, 0.42*s), mats["white_wall"])
		if tier == 2:
			_add_cyl(root, 0.0, 0.28*s, 0.52*s, 6, Vector3(0, 1.80*s, 0), mats["gold"])

	elif si == 5: # 吴哥/南洋：石台 + 三联/五联莲花宝塔 + 金尖顶
		_add_box(root, Vector3(1.52*s, 0.34*s, 1.38*s), Vector3(0, 0.20*s, 0), mats["angkor"])
		_add_cyl(root, 0.06*s, 0.34*s, 1.30*s, 6, Vector3(0, 0.96*s, 0), mats["angkor"])
		if tier >= 1:
			for ox in [-0.52*s, 0.52*s]:
				_add_cyl(root, 0.04*s, 0.24*s, 0.92*s, 6, Vector3(ox, 0.76*s, 0), mats["angkor"])
		if tier == 2:
			_add_cyl(root, 0.0, 0.16*s, 0.42*s, 6, Vector3(0, 1.74*s, 0), mats["gold"])

	elif si == 6: # 东非黄金城邦：珊瑚白石方城 + 黄金圆顶商栈
		_add_box(root, Vector3(1.40*s, 0.50*s, 1.28*s), Vector3(0, 0.28*s, 0), mats["coral"])
		_add_box(root, Vector3(0.84*s, 0.42*s, 0.76*s), Vector3(0, 0.72*s, 0), mats["coral"])
		if tier >= 1:
			_add_sphere(root, 0.38*s, 0.58*s, Vector3(0, 1.06*s, 0), mats["gold"])

	else: # 欧洲/拜占庭：灰石棱堡 + 圆筒蓝顶角塔 + 红顶哥特尖塔主教堂
		_add_box(root, Vector3(1.46*s, 0.46*s, 1.34*s), Vector3(0, 0.26*s, 0), mats["euro_stone"])
		for sx in [-0.66*s, 0.66*s]:
			_add_cyl(root, 0.20*s, 0.22*s, 0.96*s, 8, Vector3(sx, 0.54*s, 0.46*s), mats["euro_stone"])
			_add_cyl(root, 0.0, 0.24*s, 0.44*s, 8, Vector3(sx, 1.22*s, 0.46*s), mats["euro_blue"])
		_add_box(root, Vector3(0.68*s, 0.84*s, 0.68*s), Vector3(0, 0.84*s, -0.10*s), mats["euro_stone"])
		_add_cyl(root, 0.0, 0.46*s, 0.82*s, 6, Vector3(0, 1.64*s, -0.10*s), mats["crimson"] if tier == 2 else mats["euro_blue"])
		if tier == 2:
			_add_box(root, Vector3(0.06*s, 0.30*s, 0.06*s), Vector3(0, 2.15*s, -0.10*s), mats["gold"])
			_add_box(root, Vector3(0.22*s, 0.06*s, 0.06*s), Vector3(0, 2.20*s, -0.10*s), mats["gold"])

	# 城头鎏金旗杆与势力战旗
	_add_cyl(root, 0.025*s, 0.03*s, 1.65*s, 6, Vector3(0.76*s, 0.88*s, 0.0), mats["gold"])
	_add_box(root, Vector3(0.56*s, 0.32*s, 0.04*s), Vector3(1.04*s, 1.48*s, 0.0), fmat)

func _build_all_3d_cities() -> void:
	for c in cities:
		var q := int(c.get("q", 0)); var r := int(c.get("r", 0))
		var pos := hex_to_world(q, r)
		var fac: Dictionary = factions.get(c["faction"], {})
		var fcol := Color.html(fac.get("color", "#e6b84c"))
		var si: int = faction_style_idx.get(c["faction"], 0)
		var tier := 2 if c["tier"] == "T4" else (1 if c["tier"] == "T3" else 0)

		var root := Node3D.new()
		root.position = pos
		_build_3d_city_model(root, si, tier, fcol)

		var lbl := Label3D.new()
		var prefix := "👑" if tier == 2 else ("🛡️" if c.get("chokepoint", false) else "")
		lbl.text = prefix + c["name"]
		lbl.position = Vector3(0, 2.55 if tier == 2 else 1.95, 0)
		lbl.font_size = 36 if tier == 2 else 26
		lbl.outline_size = 8
		lbl.modulate = Color(1.0, 0.94, 0.72) if tier == 2 else Color(0.95, 0.92, 0.86)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		root.add_child(lbl)

		add_child(root)
		city_nodes[c["id"]] = root

func _build_3d_routes() -> void:
	var by_id := {}; for c in cities: by_id[c["id"]] = c
	var st_l := SurfaceTool.new(); st_l.begin(Mesh.PRIMITIVE_LINES)
	var st_s := SurfaceTool.new(); st_s.begin(Mesh.PRIMITIVE_LINES)
	for rt in routes:
		if not by_id.has(rt[0]) or not by_id.has(rt[1]): continue
		var ca = by_id[rt[0]]; var cb = by_id[rt[1]]
		var pa := hex_to_world(int(ca["q"]), int(ca["r"])) + Vector3(0, 0.08, 0)
		var pb := hex_to_world(int(cb["q"]), int(cb["r"])) + Vector3(0, 0.08, 0)
		if rt[2] == "land": st_l.add_vertex(pa); st_l.add_vertex(pb)
		else: st_s.add_vertex(pa); st_s.add_vertex(pb)
	var ml := MeshInstance3D.new(); ml.mesh = st_l.commit()
	var mat_l := StandardMaterial3D.new(); mat_l.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_l.albedo_color = Color(0.95, 0.78, 0.36, 0.60); ml.material_override = mat_l; add_child(ml)
	var ms := MeshInstance3D.new(); ms.mesh = st_s.commit()
	var mat_s := StandardMaterial3D.new(); mat_s.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat_s.albedo_color = Color(0.45, 0.90, 0.88, 0.60); ms.material_override = mat_s; add_child(ms)

func _build_geo_labels() -> void:
	geo_root = Node3D.new(); add_child(geo_root)
	for g in geo_features:
		var px := float(g["x"]) * float(cols) * STEP_X
		var py := float(g["y"]) * float(rows) * STEP_Y + 14.0
		var pos := Vector3(px / PX_SCALE - BOARD_W * 0.5, 0.45, py / PX_SCALE - BOARD_D * 0.5)
		var lbl := Label3D.new()
		lbl.text = g["name"]; lbl.position = pos; lbl.font_size = 24; lbl.outline_size = 6
		lbl.modulate = Color(0.92, 0.96, 0.88, 0.88); lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		geo_root.add_child(lbl)

func toggle_fog() -> void:
	show_geo = not show_geo
	if geo_root: geo_root.visible = show_geo

func explore_all_nearby() -> void:
	EventBus.toast_message.emit("HD-2D 混合真 3D 城池大舆图就绪（像素六角格沙盘 + 78 座真 3D 城池模型）！")

func _unhandled_input(event: InputEvent) -> void:
	if not visible: return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam_dist = clampf(cam_dist * 0.86, 10.0, 145.0); _update_camera()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam_dist = clampf(cam_dist * 1.16, 10.0, 145.0); _update_camera()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			dragging_pan = event.pressed; last_mouse = event.position
	elif event is InputEventMouseMotion and dragging_pan:
		var d: Vector2 = event.position - last_mouse; last_mouse = event.position
		var speed := cam_dist * 0.0018
		cam_pivot.position.x = clampf(cam_pivot.position.x - d.x * speed, -BOARD_W * 0.5, BOARD_W * 0.5)
		cam_pivot.position.z = clampf(cam_pivot.position.z - d.y * speed, -BOARD_D * 0.5, BOARD_D * 0.5)
		_update_camera()
