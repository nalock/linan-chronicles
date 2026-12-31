extends Node3D
## 《临安风云：山河与沧溟》真 3D 垂拱殿 + HD-2D 百官上朝场景（方案 B）
## 特性：
## - 真实 3D 垂拱殿建筑（反光金砖、御道织锦地毯、12 根朱漆蟠龙柱、雕花御阶栏杆、发光格扇窗、宋代青绿藻井、4 座青铜香炉）
## - Forward+ 实时方向光阴影 + 体积感斜射晨光束 + 3D 香烟/金尘粒子 + 远景景深模糊
## - HD-2D Sprite3D 百官与蓝衣内侍（真实投射地面长影、受大殿光影着色、实时呼吸与礼拜、点击出班 + 3D 电影运镜推拉）

const TEX_DIR := "res://assets/court3d/"

var camera: Camera3D
var env_node: WorldEnvironment
var sun_light: DirectionalLight3D
var fill_light: DirectionalLight3D
var actors_root: Node3D
var _cam_tween: Tween
var _cam_pos_home: Vector3 = Vector3(0.0, 4.45, 7.90)
var _cam_target_home: Vector3 = Vector3(0.0, 1.85, -8.5)
var _cam_look_target: Vector3 = Vector3(0.0, 1.85, -8.5)

# 命名的前排重臣 Sprite3D 数据：off_idx -> Dictionary
var minister_nodes: Dictionary = {}
var _all_anim_sprites: Array[Dictionary] = []
var _stepped_out_idx: int = -1
var _hovered_idx: int = -1
var _time: float = 0.0

var _contact_shadow_mat: StandardMaterial3D
var _smoke_tex: ImageTexture
var _dust_tex: ImageTexture

# 严格对齐方案 B：紧凑对称双列纵深仪仗（红/紫/绿宋制公服，中央御道 X∈[-1.8, 1.8] 留空）
const LEFT_SLOTS_3D := [
	Vector3(-1.95, 0.0, -0.35),
	Vector3(-3.25, 0.0, -0.75),
	Vector3(-2.05, 0.0, -2.15),
	Vector3(-3.30, 0.0, -2.55),
	Vector3(-2.10, 0.0, -3.95),
]
const RIGHT_SLOTS_3D := [
	Vector3(1.95, 0.0, -0.35),
	Vector3(3.25, 0.0, -0.75),
	Vector3(2.05, 0.0, -2.15),
	Vector3(3.30, 0.0, -2.55),
	Vector3(2.10, 0.0, -3.95),
]

# 后排纵深文武百官（与前排连成完整双列仪仗，红/绿/紫宋制官袍交错）
const BG_CROWD_3D := [
	{"p": Vector3(-3.35, 0.0, -4.35), "robe": "official_green.png"},
	{"p": Vector3(-2.15, 0.0, -5.85), "robe": "official_green.png"},
	{"p": Vector3(-3.35, 0.0, -6.20), "robe": "official_purple.png"},
	{"p": Vector3(-2.18, 0.0, -7.75), "robe": "official_crimson.png"},
	{"p": Vector3(-3.38, 0.0, -8.10), "robe": "official_green.png"},
	{"p": Vector3(-2.22, 0.0, -9.75), "robe": "official_purple.png"},
	{"p": Vector3(-3.40, 0.0, -10.10), "robe": "official_crimson.png"},
	{"p": Vector3( 3.35, 0.0, -4.35), "robe": "official_green.png"},
	{"p": Vector3( 2.15, 0.0, -5.85), "robe": "official_green.png"},
	{"p": Vector3( 3.35, 0.0, -6.20), "robe": "official_purple.png"},
	{"p": Vector3( 2.18, 0.0, -7.75), "robe": "official_crimson.png"},
	{"p": Vector3( 3.38, 0.0, -8.10), "robe": "official_green.png"},
	{"p": Vector3( 2.22, 0.0, -9.75), "robe": "official_purple.png"},
	{"p": Vector3( 3.40, 0.0, -10.10), "robe": "official_crimson.png"},
]

func _ready() -> void:
	_make_procedural_particle_textures()
	_make_contact_shadow_mat()
	_setup_environment_and_lights()
	_setup_camera()
	_build_chuigong_architecture()
	_build_incense_burners_and_fx()

	actors_root = Node3D.new()
	actors_root.name = "ActorsRoot"
	add_child(actors_root)

func _load_tex(fname: String) -> Texture2D:
	return SongTheme.load_texture(TEX_DIR + fname)

func _make_procedural_particle_textures() -> void:
	# Soft Gaussian feathered cloud for incense smoke
	var sz := 64
	var img_s := Image.create_empty(sz, sz, false, Image.FORMAT_RGBA8)
	var img_d := Image.create_empty(32, 32, false, Image.FORMAT_RGBA8)
	for y in sz:
		for x in sz:
			var dx := (float(x) + 0.5 - 32.0) / 32.0
			var dy := (float(y) + 0.5 - 32.0) / 32.0
			var r2 := dx * dx + dy * dy
			var a := exp(-r2 * 4.2) * maxf(0.0, 1.0 - r2)
			img_s.set_pixel(x, y, Color(0.95, 0.93, 0.88, a))
	_smoke_tex = ImageTexture.create_from_image(img_s)

	for y in 32:
		for x in 32:
			var dx := (float(x) + 0.5 - 16.0) / 16.0
			var dy := (float(y) + 0.5 - 16.0) / 16.0
			var r2 := dx * dx + dy * dy
			var a := exp(-r2 * 5.0) * maxf(0.0, 1.0 - r2)
			img_d.set_pixel(x, y, Color(1.0, 0.92, 0.65, a))
	_dust_tex = ImageTexture.create_from_image(img_d)

func _make_contact_shadow_mat() -> void:
	var sz := 64
	var img := Image.create_empty(sz, sz, false, Image.FORMAT_RGBA8)
	for y in sz:
		for x in sz:
			var dx := (float(x) + 0.5 - 32.0) / 32.0
			var dy := (float(y) + 0.5 - 32.0) / 32.0
			var r2 := dx * dx + dy * dy
			var a := exp(-r2 * 3.8) * maxf(0.0, 1.0 - r2) * 0.62
			img.set_pixel(x, y, Color(0.03, 0.02, 0.015, a))
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = ImageTexture.create_from_image(img)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	_contact_shadow_mat = mat

func _setup_environment_and_lights() -> void:
	env_node = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.06, 0.04, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.36, 0.24, 0.15)
	env.ambient_light_energy = 0.24
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.00
	env.ssao_enabled = true
	env.ssao_radius = 1.4
	env.ssao_intensity = 2.0
	env.glow_enabled = true
	env.glow_intensity = 0.42
	env.glow_bloom = 0.18
	env.glow_hdr_threshold = 0.88
	env.fog_enabled = true
	env.fog_light_color = Color(0.24, 0.15, 0.09)
	env.fog_light_energy = 0.42
	env.fog_density = 0.009
	env_node.environment = env

	var cam_attr := CameraAttributesPractical.new()
	cam_attr.dof_blur_far_enabled = true
	cam_attr.dof_blur_far_distance = 19.5
	cam_attr.dof_blur_far_transition = 10.0
	cam_attr.dof_blur_amount = 0.05
	env_node.camera_attributes = cam_attr
	add_child(env_node)

	# 主晨光（深沉金辉：从左侧格扇高窗斜射入殿，高对比明暗与修长投影）
	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-31.0, -52.0, 0.0)
	sun_light.light_color = Color(1.0, 0.84, 0.56)
	sun_light.light_energy = 3.10
	sun_light.shadow_enabled = true
	sun_light.shadow_bias = 0.04
	sun_light.shadow_normal_bias = 0.6
	sun_light.shadow_blur = 1.5
	sun_light.directional_shadow_max_distance = 38.0
	add_child(sun_light)

	# 右侧柔和窗光补光
	fill_light = DirectionalLight3D.new()
	fill_light.rotation_degrees = Vector3(-28.0, 56.0, 0.0)
	fill_light.light_color = Color(0.88, 0.72, 0.48)
	fill_light.light_energy = 0.34
	fill_light.shadow_enabled = false
	add_child(fill_light)

	# 殿内暖灯环境点光源（烘托金砖反光与红柱层次）
	var lamp_positions := [
		Vector3(0.0, 4.4, 3.2),
		Vector3(-3.8, 5.4, -2.4),
		Vector3(3.8, 5.4, -2.4),
		Vector3(-3.8, 5.4, -9.2),
		Vector3(3.8, 5.4, -9.2),
	]
	for lp in lamp_positions:
		var ol := OmniLight3D.new()
		ol.position = lp
		ol.light_color = Color(1.0, 0.78, 0.44)
		ol.light_energy = 1.15
		ol.omni_range = 13.0
		ol.omni_attenuation = 1.6
		add_child(ol)

func _setup_camera() -> void:
	camera = Camera3D.new()
	camera.fov = 48.0
	camera.near = 0.1
	camera.far = 80.0
	camera.position = _cam_pos_home
	add_child(camera)
	camera.look_at(_cam_target_home, Vector3.UP)
	camera.current = true

func _make_pbr_mat(albedo_file: String, normal_file: String = "", rough_file: String = "", uv_scale: Vector3 = Vector3.ONE, rough_val: float = 0.55, metal_val: float = 0.0) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	var atex := _load_tex(albedo_file)
	if atex != null:
		mat.albedo_texture = atex
	if not normal_file.is_empty():
		var ntex := _load_tex(normal_file)
		if ntex != null:
			mat.normal_enabled = true
			mat.normal_texture = ntex
			mat.normal_scale = 0.85
	if not rough_file.is_empty():
		var rtex := _load_tex(rough_file)
		if rtex != null:
			mat.roughness_texture = rtex
	mat.roughness = rough_val
	mat.metallic = metal_val
	mat.uv1_scale = uv_scale
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return mat

func _add_mesh(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, cast_sh: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _build_chuigong_architecture() -> void:
	var arch := Node3D.new()
	arch.name = "Architecture"
	add_child(arch)

	# 1. 深沉金辉反光金砖地板（大殿主地面 Y=0，高光泽清漆镜面质感）
	var floor_mat := _make_pbr_mat("floor_gold.jpg", "floor_gold_normal.png", "floor_gold_rough.png", Vector3(7.0, 11.0, 1.0), 0.24, 0.16)
	floor_mat.albedo_color = Color(0.68, 0.56, 0.42)
	floor_mat.clearcoat_enabled = true
	floor_mat.clearcoat = 0.82
	floor_mat.clearcoat_roughness = 0.14
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(20.0, 32.0)
	_add_mesh(arch, floor_mesh, floor_mat, Vector3(0.0, 0.0, -5.0), Vector3.ZERO, false)

	# 2. 御道织锦地毯（中轴大道）
	var carpet_mat := _make_pbr_mat("carpet.jpg", "carpet_normal.png", "", Vector3(1.0, 7.5, 1.0), 0.86, 0.0)
	var carpet_mesh := PlaneMesh.new()
	carpet_mesh.size = Vector2(3.35, 24.0)
	_add_mesh(arch, carpet_mesh, carpet_mat, Vector3(0.0, 0.012, -9.2), Vector3.ZERO, false)

	# 3. 皇帝龙座御阶高台（Z = +4.4 .. +9.5, Y = 1.44）
	var dark_wood_mat := StandardMaterial3D.new()
	dark_wood_mat.albedo_color = Color(0.24, 0.09, 0.07)
	dark_wood_mat.roughness = 0.42
	dark_wood_mat.clearcoat_enabled = true
	dark_wood_mat.clearcoat = 0.3

	var gold_trim_mat := StandardMaterial3D.new()
	gold_trim_mat.albedo_color = Color(0.76, 0.58, 0.24)
	gold_trim_mat.metallic = 0.72
	gold_trim_mat.roughness = 0.32

	var dais_box := BoxMesh.new()
	dais_box.size = Vector3(18.0, 1.44, 5.2)
	_add_mesh(arch, dais_box, floor_mat, Vector3(0.0, 0.72, 7.0))

	# 御阶 6 级台阶（从 Z=4.4, Y=1.44 拾级而下到 Z=2.3, Y=0.0）
	var step_carpet_mat := _make_pbr_mat("carpet.jpg", "carpet_normal.png", "", Vector3(1.0, 0.35, 1.0), 0.86, 0.0)
	for s in 6:
		var sy := 1.44 - float(s + 1) * 0.24
		var sz := 4.25 - float(s) * 0.36
		var sb := BoxMesh.new()
		sb.size = Vector3(3.45, 0.24, 0.40)
		_add_mesh(arch, sb, dark_wood_mat, Vector3(0.0, sy + 0.12, sz))
		var sc := PlaneMesh.new()
		sc.size = Vector2(3.15, 0.38)
		_add_mesh(arch, sc, step_carpet_mat, Vector3(0.0, sy + 0.246, sz), Vector3.ZERO, false)

	# 4. 前景御阶雕花朱漆鎏金栏杆（带镂空透明遮挡！）
	var bal_mat := StandardMaterial3D.new()
	var bal_tex := _load_tex("balustrade.png")
	if bal_tex != null:
		bal_mat.albedo_texture = bal_tex
	var bal_n := _load_tex("balustrade_normal.png")
	if bal_n != null:
		bal_mat.normal_enabled = true
		bal_mat.normal_texture = bal_n
	bal_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	bal_mat.alpha_scissor_threshold = 0.42
	bal_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	bal_mat.roughness = 0.44
	bal_mat.metallic = 0.18

	var bal_quad := QuadMesh.new()
	bal_quad.size = Vector2(3.8, 0.88)
	_add_mesh(arch, bal_quad, bal_mat, Vector3(-4.05, 1.86, 4.48))
	_add_mesh(arch, bal_quad, bal_mat, Vector3(4.05, 1.86, 4.48))

	# 栏杆立柱与鎏金望柱头（纤细精巧，不挡视线）
	var post_box := BoxMesh.new()
	post_box.size = Vector3(0.14, 0.94, 0.14)
	var cap_box := BoxMesh.new()
	cap_box.size = Vector3(0.18, 0.10, 0.18)
	for px in [-5.90, -2.14, 2.14, 5.90]:
		_add_mesh(arch, post_box, dark_wood_mat, Vector3(px, 1.90, 4.48))
		_add_mesh(arch, cap_box, gold_trim_mat, Vector3(px, 2.41, 4.48))

	# 御案前龙椅扶手剪影（画面最下沿左右对称，强化皇帝第一视角临场感）
	var arm_mesh := BoxMesh.new()
	arm_mesh.size = Vector3(1.15, 0.18, 0.55)
	_add_mesh(arch, arm_mesh, dark_wood_mat, Vector3(-0.78, 2.72, 6.22), Vector3(0, 14, 0))
	_add_mesh(arch, arm_mesh, dark_wood_mat, Vector3(0.78, 2.72, 6.22), Vector3(0, -14, 0))
	var dragon_head := SphereMesh.new()
	dragon_head.radius = 0.12
	dragon_head.height = 0.20
	_add_mesh(arch, dragon_head, gold_trim_mat, Vector3(-0.34, 2.84, 6.08))
	_add_mesh(arch, dragon_head, gold_trim_mat, Vector3(0.34, 2.84, 6.08))
	var desk_lip := BoxMesh.new()
	desk_lip.size = Vector3(1.45, 0.26, 0.30)
	_add_mesh(arch, desk_lip, dark_wood_mat, Vector3(0.0, 2.68, 6.18))
	var desk_gold := BoxMesh.new()
	desk_gold.size = Vector3(1.38, 0.04, 0.32)
	_add_mesh(arch, desk_gold, gold_trim_mat, Vector3(0.0, 2.82, 6.18))

	# 5. 12 根朱漆蟠龙殿柱 + 石柱础 + 宋式斗拱横梁
	var pillar_mat := _make_pbr_mat("pillar_red.jpg", "pillar_red_normal.png", "", Vector3(2.0, 3.2, 1.0), 0.38, 0.06)
	pillar_mat.clearcoat_enabled = true
	pillar_mat.clearcoat = 0.35

	var stone_base_mat := StandardMaterial3D.new()
	stone_base_mat.albedo_color = Color(0.28, 0.25, 0.22)
	stone_base_mat.roughness = 0.72

	var beam_mat := StandardMaterial3D.new()
	beam_mat.albedo_color = Color(0.18, 0.24, 0.22)
	beam_mat.roughness = 0.62

	var pil_cyl := CylinderMesh.new()
	pil_cyl.top_radius = 0.42
	pil_cyl.bottom_radius = 0.45
	pil_cyl.height = 8.4
	pil_cyl.radial_segments = 24

	var plinth_cyl := CylinderMesh.new()
	plinth_cyl.top_radius = 0.54
	plinth_cyl.bottom_radius = 0.62
	plinth_cyl.height = 0.34
	plinth_cyl.radial_segments = 8

	var collar_cyl := CylinderMesh.new()
	collar_cyl.top_radius = 0.48
	collar_cyl.bottom_radius = 0.48
	collar_cyl.height = 0.14

	var dougong_box := BoxMesh.new()
	dougong_box.size = Vector3(1.15, 0.62, 1.15)

	var cross_beam := BoxMesh.new()
	cross_beam.size = Vector3(18.0, 0.58, 0.52)

	var pillar_zs: Array[float] = [2.4, -2.4, -7.2, -12.0, -16.8]
	var sides: Array[float] = [-1.0, 1.0]
	for pz: float in pillar_zs:
		for side: float in sides:
			var px: float = side * 5.25
			_add_mesh(arch, pil_cyl, pillar_mat, Vector3(px, 4.2, pz))
			_add_mesh(arch, plinth_cyl, stone_base_mat, Vector3(px, 0.17, pz))
			_add_mesh(arch, collar_cyl, gold_trim_mat, Vector3(px, 0.38, pz))
			_add_mesh(arch, dougong_box, beam_mat, Vector3(px, 8.05, pz))
		# 横跨大殿主梁
		_add_mesh(arch, cross_beam, dark_wood_mat, Vector3(0.0, 8.22, pz))

	# 纵向檐枋
	var long_beam := BoxMesh.new()
	long_beam.size = Vector3(0.55, 0.62, 27.0)
	_add_mesh(arch, long_beam, beam_mat, Vector3(-5.25, 7.92, -6.5))
	_add_mesh(arch, long_beam, beam_mat, Vector3(5.25, 7.92, -6.5))

	# 6. 发光宋式格扇窗墙面（左右两侧 + 远景大殿正门）
	var win_mat := _make_pbr_mat("window_lattice.jpg", "window_lattice_normal.png", "", Vector3(1.0, 1.0, 1.0), 0.58, 0.0)
	var emit_tex := _load_tex("window_lattice_emit.jpg")
	if emit_tex != null:
		win_mat.emission_enabled = true
		win_mat.emission_texture = emit_tex
		win_mat.emission_energy_multiplier = 1.65

	var win_quad := QuadMesh.new()
	win_quad.size = Vector2(4.8, 7.6)
	for wz in [0.0, -4.8, -9.6, -14.4, -18.2]:
		_add_mesh(arch, win_quad, win_mat, Vector3(-8.85, 3.85, wz), Vector3(0, 90, 0), false)
		_add_mesh(arch, win_quad, win_mat, Vector3(8.85, 3.85, wz), Vector3(0, -90, 0), false)

	# 远端大殿正门（中央敞亮格扇大门 + 两侧朱墙）
	var door_quad := QuadMesh.new()
	door_quad.size = Vector2(5.4, 6.4)
	_add_mesh(arch, door_quad, win_mat, Vector3(0.0, 3.25, -19.8), Vector3.ZERO, false)

	var rear_wall_mat := _make_pbr_mat("pillar_red.jpg", "pillar_red_normal.png", "", Vector3(2.0, 2.0, 1.0), 0.65, 0.0)
	var side_rear := QuadMesh.new()
	side_rear.size = Vector2(6.8, 8.6)
	_add_mesh(arch, side_rear, rear_wall_mat, Vector3(-6.0, 4.3, -19.85), Vector3.ZERO, false)
	_add_mesh(arch, side_rear, rear_wall_mat, Vector3(6.0, 4.3, -19.85), Vector3.ZERO, false)
	var top_rear := QuadMesh.new()
	top_rear.size = Vector2(5.6, 2.4)
	_add_mesh(arch, top_rear, dark_wood_mat, Vector3(0.0, 7.45, -19.82), Vector3.ZERO, false)

	# 7. 宋代青绿彩画藻井天花
	var ceil_mat := _make_pbr_mat("ceiling_coffer.jpg", "ceiling_coffer_normal.png", "", Vector3(4.0, 6.0, 1.0), 0.72, 0.05)
	var ceil_mesh := PlaneMesh.new()
	ceil_mesh.size = Vector2(18.5, 30.0)
	_add_mesh(arch, ceil_mesh, ceil_mat, Vector3(0.0, 8.50, -5.5), Vector3(180, 0, 0), false)

func _build_incense_burners_and_fx() -> void:
	var fx_root := Node3D.new()
	fx_root.name = "Atmosphere3D"
	add_child(fx_root)

	# 1. 宋代《千里江山》青绿金箔紫檀大屏风（填充殿内侧翼与后殿空间，消除空旷感）
	var scr_tex := _load_tex("screen.png")
	if scr_tex != null:
		var scr_mat := StandardMaterial3D.new()
		scr_mat.albedo_texture = scr_tex
		scr_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		scr_mat.alpha_scissor_threshold = 0.42
		scr_mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		scr_mat.roughness = 0.48
		scr_mat.metallic = 0.14
		var scr_aspect := float(scr_tex.get_width()) / float(maxi(1, scr_tex.get_height()))
		var screen_placements := [
			# 后殿正门左右八字护屏
			{"p": Vector3(-5.15, 0.0, -14.8), "h": 3.55, "ry":  22.0},
			{"p": Vector3( 5.15, 0.0, -14.8), "h": 3.55, "ry": -22.0},
			# 东西偏殿廊柱间礼仪屏风
			{"p": Vector3(-6.95, 0.0,  -4.6), "h": 3.15, "ry":  72.0},
			{"p": Vector3( 6.95, 0.0,  -4.6), "h": 3.15, "ry": -72.0},
			{"p": Vector3(-6.95, 0.0, -10.2), "h": 3.15, "ry":  76.0},
			{"p": Vector3( 6.95, 0.0, -10.2), "h": 3.15, "ry": -76.0},
		]
		for sp_def in screen_placements:
			var sh: float = float(sp_def["h"])
			var sw: float = sh * scr_aspect
			var sq := QuadMesh.new()
			sq.size = Vector2(sw, sh)
			var pos_v: Vector3 = sp_def["p"] as Vector3
			_add_mesh(fx_root, sq, scr_mat, Vector3(pos_v.x, sh * 0.5, pos_v.z), Vector3(0.0, float(sp_def["ry"]), 0.0), true)

	# 2. 6 盏垂拱殿鎏金朱漆宫灯（悬挂于大梁下方，暖光柔和泛光）
	var lantern_wood := StandardMaterial3D.new()
	lantern_wood.albedo_color = Color(0.26, 0.08, 0.06)
	lantern_wood.roughness = 0.40
	var lantern_glow := StandardMaterial3D.new()
	lantern_glow.albedo_color = Color(1.0, 0.88, 0.58)
	lantern_glow.emission_enabled = true
	lantern_glow.emission = Color(1.0, 0.82, 0.42)
	lantern_glow.emission_energy_multiplier = 2.2
	var cord_m := CylinderMesh.new()
	cord_m.top_radius = 0.025
	cord_m.bottom_radius = 0.025
	cord_m.height = 1.9
	var body_m := CylinderMesh.new()
	body_m.top_radius = 0.24
	body_m.bottom_radius = 0.20
	body_m.height = 0.62
	body_m.radial_segments = 6
	var cap_m := CylinderMesh.new()
	cap_m.top_radius = 0.14
	cap_m.bottom_radius = 0.32
	cap_m.height = 0.16
	cap_m.radial_segments = 6
	for lz in [-2.4, -7.2, -12.0]:
		for lx in [-3.85, 3.85]:
			_add_mesh(fx_root, cord_m, lantern_wood, Vector3(lx, 7.25, lz), Vector3.ZERO, false)
			_add_mesh(fx_root, body_m, lantern_glow, Vector3(lx, 6.02, lz), Vector3.ZERO, false)
			_add_mesh(fx_root, cap_m, lantern_wood, Vector3(lx, 6.40, lz), Vector3.ZERO, false)
			_add_mesh(fx_root, cap_m, lantern_wood, Vector3(lx, 5.65, lz), Vector3(180, 0, 0), false)

	# 3. 4 座高清古铜蟠龙三足香炉（HD-2D Sprite3D + 真实阴影 + 3D 袅袅青烟）
	var censer_tex := _load_tex("censer.png")
	var burner_positions := [
		Vector3(-4.55, 0.0, 0.75),
		Vector3( 4.55, 0.0, 0.75),
		Vector3(-4.55, 0.0, -6.5),
		Vector3( 4.55, 0.0, -6.5),
	]
	for bp in burner_positions:
		_create_bronze_burner(fx_root, censer_tex, bp)

	# 4. 斜射体积感晨光束（从左右格扇窗斜照殿内金砖）
	var beam_shader := load("res://shaders/court_sunbeam.gdshader") as Shader
	if beam_shader != null:
		var beam_mat := ShaderMaterial.new()
		beam_mat.shader = beam_shader
		beam_mat.set_shader_parameter("beam_color", Color(1.0, 0.86, 0.54, 0.14))
		var beam_mesh := QuadMesh.new()
		beam_mesh.size = Vector2(3.8, 11.5)
		for bz in [-0.5, -5.4, -10.4]:
			_add_mesh(fx_root, beam_mesh, beam_mat, Vector3(-5.8, 3.8, bz), Vector3(0.0, 20.0, -44.0), false)
			_add_mesh(fx_root, beam_mesh, beam_mat, Vector3(5.8, 3.8, bz), Vector3(0.0, -20.0, 44.0), false)

	# 5. 殿内漂浮的金色浮尘微光粒子（3D 空间真实景深）
	var dust := GPUParticles3D.new()
	dust.amount = 64
	dust.lifetime = 8.0
	dust.preprocess = 4.0
	dust.position = Vector3(0.0, 3.0, -4.5)
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = Vector3(6.5, 2.8, 9.0)
	pm.gravity = Vector3(0.02, 0.03, 0.0)
	pm.initial_velocity_min = 0.02
	pm.initial_velocity_max = 0.08
	pm.scale_min = 0.03
	pm.scale_max = 0.07
	dust.process_material = pm

	var dmat := StandardMaterial3D.new()
	dmat.albedo_texture = _dust_tex
	dmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dmat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	dmat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	dmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dmat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var dq := QuadMesh.new()
	dq.size = Vector2(0.14, 0.14)
	dq.material = dmat
	dust.draw_pass_1 = dq
	fx_root.add_child(dust)

func _create_bronze_burner(parent: Node3D, censer_tex: Texture2D, pos: Vector3) -> void:
	var g := Node3D.new()
	g.position = pos
	parent.add_child(g)

	# 脚底软接触阴影
	var sh_m := PlaneMesh.new()
	sh_m.size = Vector2(1.25, 0.85)
	_add_mesh(g, sh_m, _contact_shadow_mat, Vector3(0, 0.018, 0), Vector3.ZERO, false)

	if censer_tex != null:
		var sp := Sprite3D.new()
		sp.texture = censer_tex
		sp.centered = true
		var ch := 1.56
		sp.pixel_size = ch / float(maxi(1, censer_tex.get_height()))
		sp.position = Vector3(0.0, ch * 0.5, 0.0)
		sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		sp.shaded = true
		sp.double_sided = true
		sp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
		sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sp.modulate = Color(0.96, 0.90, 0.82)
		g.add_child(sp)

	# 3D 袅袅青烟粒子（真实柔和羽化烟雾）
	var smoke := GPUParticles3D.new()
	smoke.amount = 18
	smoke.lifetime = 4.6
	smoke.preprocess = 2.5
	smoke.position = Vector3(0, 1.48, 0)
	var sm := ParticleProcessMaterial.new()
	sm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	sm.emission_sphere_radius = 0.08
	sm.direction = Vector3(0.06, 1.0, 0.02)
	sm.spread = 14.0
	sm.gravity = Vector3(0.03, 0.08, 0.0)
	sm.initial_velocity_min = 0.26
	sm.initial_velocity_max = 0.42
	sm.scale_min = 0.45
	sm.scale_max = 1.35
	sm.color = Color(0.96, 0.93, 0.86, 0.26)
	smoke.process_material = sm

	var smat := StandardMaterial3D.new()
	smat.albedo_texture = _smoke_tex
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var sq := QuadMesh.new()
	sq.size = Vector2(0.75, 0.75)
	sq.material = smat
	smoke.draw_pass_1 = sq
	g.add_child(smoke)

func _spawn_hd2d_figure(tex: Texture2D, world_pos: Vector3, height_m: float, tint: Color = Color.WHITE, phase: float = 0.0) -> Dictionary:
	var root := Node3D.new()
	root.position = world_pos
	actors_root.add_child(root)

	# 脚底软接触阴影圆片（增强落地扎根感）
	var sh_mesh := PlaneMesh.new()
	sh_mesh.size = Vector2(height_m * 0.56, height_m * 0.36)
	_add_mesh(root, sh_mesh, _contact_shadow_mat, Vector3(0, 0.018, 0), Vector3.ZERO, false)

	var sp := Sprite3D.new()
	sp.texture = tex
	sp.centered = true
	var th := float(maxi(1, tex.get_height()))
	sp.pixel_size = height_m / th
	sp.position = Vector3(0.0, height_m * 0.50, 0.0)
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sp.shaded = true
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sp.modulate = tint
	root.add_child(sp)

	var entry := {
		"root": root,
		"sprite": sp,
		"home_pos": world_pos,
		"height": height_m,
		"base_tint": tint,
		"phase": phase,
		"bow_amount": 0.0,
	}
	_all_anim_sprites.append(entry)
	return entry

func rebuild_assembly(officials_list: Array, portrait_fn: Callable) -> void:
	for ch in actors_root.get_children():
		ch.queue_free()
	minister_nodes.clear()
	_all_anim_sprites.clear()
	_stepped_out_idx = -1
	_hovered_idx = -1

	var hd_dir := TEX_DIR + "hd2d/"
	var tex_crimson := SongTheme.load_texture(hd_dir + "official_crimson.png")
	var tex_purple := SongTheme.load_texture(hd_dir + "official_purple.png")
	var tex_green := SongTheme.load_texture(hd_dir + "official_green.png")

	# 1. 前景御阶两侧蓝衣内侍（2 位独立年轻面孔，绝不重复）
	var tex_eu_l := SongTheme.load_texture(hd_dir + "eunuch_l.png")
	var tex_eu_r := SongTheme.load_texture(hd_dir + "eunuch_r.png")
	if tex_eu_l != null:
		_spawn_hd2d_figure(tex_eu_l, Vector3(-3.20, 0.0, 1.25), 1.72, Color(0.98, 0.96, 0.94), 0.3)
	if tex_eu_r != null:
		_spawn_hd2d_figure(tex_eu_r, Vector3( 3.20, 0.0, 1.25), 1.72, Color(0.98, 0.96, 0.94), 1.9)

	# 2. 东班文官 & 西班武将命名重臣（每人独有真实面容 + 统一方案 B 宋制公服）
	var civils: Array[int] = []
	var mils: Array[int] = []
	for i in officials_list.size():
		var o: Dictionary = officials_list[i]
		var side: String = str(o.get("side", ""))
		if side.is_empty():
			var oid_chk: String = str(o.get("id", ""))
			side = "military" if (oid_chk in ["meng", "yujie", "ding"] or int(o.get("martial", 50)) > int(o.get("admin", 50))) else "civil"
		if side == "civil":
			civils.append(i)
		else:
			mils.append(i)

	var fallback_texs: Array[Texture2D] = [tex_crimson, tex_crimson, tex_purple, tex_green, tex_crimson]
	var p_idx := 0
	for k in mini(civils.size(), LEFT_SLOTS_3D.size()):
		var off_idx: int = civils[k]
		var oid: String = str(officials_list[off_idx].get("id", "wen"))
		var pkey: String = str(portrait_fn.call(oid))
		var tex := SongTheme.load_texture(hd_dir + "minister_%s.png" % pkey)
		if tex == null:
			tex = fallback_texs[k % fallback_texs.size()]
		if tex != null:
			var entry := _spawn_hd2d_figure(tex, LEFT_SLOTS_3D[k], 1.82, Color(1.0, 0.97, 0.92), float(p_idx) * 0.7)
			entry["off_idx"] = off_idx
			minister_nodes[off_idx] = entry
			p_idx += 1

	for k in mini(mils.size(), RIGHT_SLOTS_3D.size()):
		var off_idx: int = mils[k]
		var oid: String = str(officials_list[off_idx].get("id", "meng"))
		var pkey: String = str(portrait_fn.call(oid))
		var tex := SongTheme.load_texture(hd_dir + "minister_%s.png" % pkey)
		if tex == null:
			tex = fallback_texs[k % fallback_texs.size()]
		if tex != null:
			var entry := _spawn_hd2d_figure(tex, RIGHT_SLOTS_3D[k], 1.82, Color(1.0, 0.97, 0.92), float(p_idx) * 0.7)
			entry["off_idx"] = off_idx
			minister_nodes[off_idx] = entry
			p_idx += 1

	# 3. 后排 14 名纵深文武百官（bg_01..bg_14，14 张完全不同的独立面孔！）
	for i in BG_CROWD_3D.size():
		var item: Dictionary = BG_CROWD_3D[i]
		var rtex := SongTheme.load_texture(hd_dir + "bg_%02d.png" % (i + 1))
		if rtex == null:
			rtex = SongTheme.load_texture(hd_dir + str(item["robe"]))
		if rtex != null:
			_spawn_hd2d_figure(rtex, item["p"] as Vector3, 1.78, Color(0.94, 0.90, 0.85), float(i) * 0.55)

	# 4. 远端大殿正门 4 名披甲殿前司侍卫（4 张不同盔甲武将面孔！）
	var gxs: Array[float] = [-2.85, -1.55, 1.55, 2.85]
	for gi in gxs.size():
		var gtex := SongTheme.load_texture(hd_dir + "guard_%d.png" % gi)
		if gtex != null:
			_spawn_hd2d_figure(gtex, Vector3(gxs[gi], 0.0, -16.8), 1.86, Color(0.88, 0.84, 0.78), absf(gxs[gi]))

	apply_time_of_day(GameState.time_slot)

func apply_time_of_day(slot: int) -> void:
	if sun_light == null or env_node == null or env_node.environment == null:
		return
	var env := env_node.environment
	match slot:
		0: # 早朝·晨光金辉
			sun_light.light_color = Color(1.0, 0.89, 0.68)
			sun_light.light_energy = 2.45
			env.ambient_light_color = Color(0.58, 0.46, 0.32)
			env.fog_light_color = Color(0.66, 0.52, 0.35)
		1: # 午朝·清朗明昼
			sun_light.light_color = Color(1.0, 0.96, 0.88)
			sun_light.light_energy = 2.60
			env.ambient_light_color = Color(0.56, 0.52, 0.45)
			env.fog_light_color = Color(0.68, 0.62, 0.52)
		2: # 晚朝·残阳琥珀
			sun_light.light_color = Color(1.0, 0.68, 0.40)
			sun_light.light_energy = 2.05
			env.ambient_light_color = Color(0.54, 0.34, 0.22)
			env.fog_light_color = Color(0.58, 0.36, 0.22)
		_: # 夜议·烛火幽深
			sun_light.light_color = Color(0.95, 0.66, 0.36)
			sun_light.light_energy = 1.25
			env.ambient_light_color = Color(0.32, 0.24, 0.20)
			env.fog_light_color = Color(0.28, 0.20, 0.16)

func play_opening_bow_wave() -> void:
	var idx := 0
	for off_idx in minister_nodes:
		var entry: Dictionary = minister_nodes[off_idx]
		var sp: Sprite3D = entry["sprite"]
		if is_instance_valid(sp):
			var delay := float(idx) * 0.06
			var tw := create_tween()
			tw.tween_interval(delay)
			tw.tween_property(sp, "scale", Vector3(1.03, 0.93, 1.0), 0.28).set_trans(Tween.TRANS_SINE)
			tw.tween_property(sp, "scale", Vector3.ONE, 0.32).set_trans(Tween.TRANS_SINE)
		idx += 1

func set_hovered_minister(off_idx: int) -> void:
	if _hovered_idx == off_idx:
		return
	if _hovered_idx >= 0 and minister_nodes.has(_hovered_idx):
		var old_e: Dictionary = minister_nodes[_hovered_idx]
		var old_sp: Sprite3D = old_e["sprite"]
		if is_instance_valid(old_sp):
			old_sp.modulate = old_e["base_tint"] as Color
	_hovered_idx = off_idx
	if _hovered_idx >= 0 and minister_nodes.has(_hovered_idx):
		var new_e: Dictionary = minister_nodes[_hovered_idx]
		var new_sp: Sprite3D = new_e["sprite"]
		if is_instance_valid(new_sp):
			new_sp.modulate = Color(1.16, 1.12, 1.04)

func focus_minister(off_idx: int) -> void:
	reset_focus(false)
	if not minister_nodes.has(off_idx):
		return
	_stepped_out_idx = off_idx
	var entry: Dictionary = minister_nodes[off_idx]
	var root: Node3D = entry["root"]
	if not is_instance_valid(root):
		return

	# 出班至中央御道近前奏对
	var dst := Vector3(-0.72, 0.0, 0.45)
	var tw_m := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw_m.tween_property(root, "position", dst, 0.48)

	# 3D 电影镜头平滑推近（大臣位于画面左侧，右侧留给奏对御批卡）
	var cam_dst := Vector3(0.42, 2.38, 4.75)
	var look_dst := Vector3(0.55, 1.28, 0.25)
	_tween_camera(cam_dst, look_dst, 0.55)

func reset_focus(animate_cam: bool = true) -> void:
	if _stepped_out_idx >= 0 and minister_nodes.has(_stepped_out_idx):
		var entry: Dictionary = minister_nodes[_stepped_out_idx]
		var root: Node3D = entry["root"]
		if is_instance_valid(root):
			var tw_m := create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw_m.tween_property(root, "position", entry["home_pos"] as Vector3, 0.40)
	_stepped_out_idx = -1
	if animate_cam:
		_tween_camera(_cam_pos_home, _cam_target_home, 0.50)

func _tween_camera(pos_dst: Vector3, look_dst: Vector3, dur: float) -> void:
	if _cam_tween != null and _cam_tween.is_valid():
		_cam_tween.kill()
	_cam_tween = create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_cam_tween.tween_property(camera, "position", pos_dst, dur)
	_cam_tween.tween_property(self, "_cam_look_target", look_dst, dur)

func get_minister_screen_rect(off_idx: int) -> Rect2:
	if camera == null or not minister_nodes.has(off_idx):
		return Rect2()
	var entry: Dictionary = minister_nodes[off_idx]
	var root: Node3D = entry["root"]
	if not is_instance_valid(root):
		return Rect2()
	var h: float = float(entry["height"])
	var foot_w := root.global_position
	var head_w := foot_w + Vector3(0.0, h, 0.0)
	if camera.is_position_behind(head_w) or camera.is_position_behind(foot_w):
		return Rect2()
	var p_head := camera.unproject_position(head_w)
	var p_foot := camera.unproject_position(foot_w)
	var sh := maxf(24.0, absf(p_foot.y - p_head.y))
	var sw := sh * 0.46
	return Rect2(Vector2(p_foot.x - sw * 0.5, p_head.y), Vector2(sw, sh))

func _process(delta: float) -> void:
	_time += delta
	if camera != null:
		camera.look_at(_cam_look_target, Vector3.UP)
	# 柔和的 HD-2D 呼吸微动（绝不重影、不扭曲五官）
	for entry in _all_anim_sprites:
		var sp: Sprite3D = entry["sprite"]
		if not is_instance_valid(sp):
			continue
		var ph: float = float(entry["phase"])
		var breath := 1.0 + sin(_time * 1.8 + ph) * 0.008
		sp.scale.y = lerpf(sp.scale.y, breath, minf(1.0, delta * 8.0))
