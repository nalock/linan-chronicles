extends Node3D
## 《临安风云：山河与沧溟》皇宫 8 大殿宇真 3D 室内引擎（皇宫重构第一阶段）
## 复用垂拱殿全套宋代 PBR 建筑贴图 + HD-2D 墨线角色 + 专属殿宇 3D 家具与动态光影：
## 御书房御案奏折 / 枢密院北伐沙盘 / 格物阁旋转浑天仪 / 户部国库银箱 / 坤宁殿茶席 / 御花园荷池澄碧亭 / 福宁殿烛火寝宫

const TEX_DIR := "res://assets/court3d/"

var camera: Camera3D
var env_node: WorldEnvironment
var sun_light: DirectionalLight3D
var room_root: Node3D
var _spin_node: Node3D = null # 格物阁浑天仪旋转节点
var _anim_sprites: Array[Dictionary] = []
var _cam_base_pos: Vector3 = Vector3(0.0, 2.55, 6.2)
var _cam_base_look: Vector3 = Vector3(-0.35, 1.55, -2.5)
var _time: float = 0.0
var _smoke_tex: ImageTexture
var _contact_shadow_mat: StandardMaterial3D

func _ready() -> void:
	_make_helpers()
	_setup_env_and_camera()
	room_root = Node3D.new()
	room_root.name = "RoomRoot"
	add_child(room_root)

func _load_tex(fname: String) -> Texture2D:
	return SongTheme.load_texture(TEX_DIR + fname)

func _make_helpers() -> void:
	var sz := 64
	var img := Image.create_empty(sz, sz, false, Image.FORMAT_RGBA8)
	var img_sh := Image.create_empty(sz, sz, false, Image.FORMAT_RGBA8)
	for y in sz:
		for x in sz:
			var dx := (float(x) + 0.5 - 32.0) / 32.0
			var dy := (float(y) + 0.5 - 32.0) / 32.0
			var r2 := dx * dx + dy * dy
			var a := exp(-r2 * 4.0) * maxf(0.0, 1.0 - r2)
			img.set_pixel(x, y, Color(0.95, 0.92, 0.85, a))
			img_sh.set_pixel(x, y, Color(0.03, 0.02, 0.015, a * 0.65))
	_smoke_tex = ImageTexture.create_from_image(img)
	_contact_shadow_mat = StandardMaterial3D.new()
	_contact_shadow_mat.albedo_texture = ImageTexture.create_from_image(img_sh)
	_contact_shadow_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_contact_shadow_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_contact_shadow_mat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED

func _setup_env_and_camera() -> void:
	env_node = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.07, 0.05, 0.03)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.42, 0.30, 0.20)
	env.ambient_light_energy = 0.32
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.04
	env.ssao_enabled = true
	env.ssao_radius = 1.2
	env.ssao_intensity = 1.85
	env.glow_enabled = true
	env.glow_intensity = 0.38
	env.glow_bloom = 0.16
	env.glow_hdr_threshold = 0.90
	env.fog_enabled = true
	env.fog_light_color = Color(0.24, 0.16, 0.10)
	env.fog_density = 0.010
	env_node.environment = env
	add_child(env_node)

	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-32.0, -48.0, 0.0)
	sun_light.light_color = Color(1.0, 0.86, 0.60)
	sun_light.light_energy = 2.65
	sun_light.shadow_enabled = true
	sun_light.shadow_blur = 1.6
	sun_light.directional_shadow_max_distance = 28.0
	add_child(sun_light)

	camera = Camera3D.new()
	camera.fov = 45.0
	camera.near = 0.1
	camera.far = 60.0
	camera.position = _cam_base_pos
	add_child(camera)
	camera.look_at(_cam_base_look, Vector3.UP)
	camera.current = true

func _pbr_mat(albedo_f: String, normal_f: String = "", rough_f: String = "", uvs: Vector3 = Vector3.ONE, rough_v: float = 0.50, metal_v: float = 0.0, tint: Color = Color.WHITE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var t := _load_tex(albedo_f)
	if t != null: m.albedo_texture = t
	if not normal_f.is_empty():
		var nt := _load_tex(normal_f)
		if nt != null:
			m.normal_enabled = true
			m.normal_texture = nt
	if not rough_f.is_empty():
		var rt := _load_tex(rough_f)
		if rt != null: m.roughness_texture = rt
	m.albedo_color = tint
	m.roughness = rough_v
	m.metallic = metal_v
	m.uv1_scale = uvs
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m

func _add_m(parent: Node3D, mesh: Mesh, mat: Material, pos: Vector3, rot_deg: Vector3 = Vector3.ZERO, cast_sh: bool = true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = pos
	mi.rotation_degrees = rot_deg
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if cast_sh else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(mi)
	return mi

func _add_sprite(parent: Node3D, res_path: String, pos: Vector3, height_m: float, tint: Color = Color(0.98, 0.95, 0.90), phase: float = 0.0) -> void:
	var tex := SongTheme.load_texture(res_path)
	if tex == null:
		return
	var sh := PlaneMesh.new()
	sh.size = Vector2(height_m * 0.56, height_m * 0.36)
	_add_m(parent, sh, _contact_shadow_mat, Vector3(pos.x, pos.y + 0.018, pos.z), Vector3.ZERO, false)

	var sp := Sprite3D.new()
	sp.texture = tex
	sp.centered = true
	sp.pixel_size = height_m / float(maxi(1, tex.get_height()))
	sp.position = Vector3(pos.x, pos.y + height_m * 0.5, pos.z)
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sp.shaded = true
	sp.double_sided = true
	sp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
	sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sp.modulate = tint
	parent.add_child(sp)
	_anim_sprites.append({"sp": sp, "phase": phase})

func _add_censer(parent: Node3D, pos: Vector3) -> void:
	_add_sprite(parent, TEX_DIR + "censer.png", pos, 1.38, Color(0.98, 0.92, 0.82), 0.0)
	var smoke := GPUParticles3D.new()
	smoke.amount = 16
	smoke.lifetime = 4.2
	smoke.preprocess = 2.0
	smoke.position = pos + Vector3(0.0, 1.32, 0.0)
	var sm := ParticleProcessMaterial.new()
	sm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	sm.emission_sphere_radius = 0.06
	sm.direction = Vector3(0.05, 1.0, 0.02)
	sm.spread = 12.0
	sm.gravity = Vector3(0.02, 0.07, 0.0)
	sm.initial_velocity_min = 0.22
	sm.initial_velocity_max = 0.36
	sm.scale_min = 0.35
	sm.scale_max = 1.1
	sm.color = Color(0.95, 0.92, 0.84, 0.24)
	smoke.process_material = sm
	var smat := StandardMaterial3D.new()
	smat.albedo_texture = _smoke_tex
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	smat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smat.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	var sq := QuadMesh.new()
	sq.size = Vector2(0.65, 0.65)
	sq.material = smat
	smoke.draw_pass_1 = sq
	parent.add_child(smoke)

func _add_screen(parent: Node3D, pos: Vector3, h: float, ry_deg: float) -> void:
	var stex := _load_tex("screen.png")
	if stex == null: return
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = stex
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mat.alpha_scissor_threshold = 0.42
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.48
	var asp := float(stex.get_width()) / float(maxi(1, stex.get_height()))
	var q := QuadMesh.new()
	q.size = Vector2(h * asp, h)
	_add_m(parent, q, mat, Vector3(pos.x, pos.y + h * 0.5, pos.z), Vector3(0.0, ry_deg, 0.0))

func _add_lantern(parent: Node3D, pos: Vector3, light_col: Color = Color(1.0, 0.80, 0.44), energy: float = 1.45) -> void:
	var wm := StandardMaterial3D.new()
	wm.albedo_color = Color(0.24, 0.08, 0.06)
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color(1.0, 0.88, 0.58)
	gm.emission_enabled = true
	gm.emission = light_col
	gm.emission_energy_multiplier = 2.4
	var cm := CylinderMesh.new()
	cm.top_radius = 0.02; cm.bottom_radius = 0.02; cm.height = 1.6
	_add_m(parent, cm, wm, pos + Vector3(0, 0.95, 0), Vector3.ZERO, false)
	var bm := CylinderMesh.new()
	bm.top_radius = 0.22; bm.bottom_radius = 0.18; bm.height = 0.54; bm.radial_segments = 6
	_add_m(parent, bm, gm, pos, Vector3.ZERO, false)
	var ol := OmniLight3D.new()
	ol.position = pos - Vector3(0, 0.2, 0)
	ol.light_color = light_col
	ol.light_energy = energy
	ol.omni_range = 11.0
	parent.add_child(ol)

func _build_shell(parent: Node3D, is_garden: bool, floor_tint: Color, win_emit: float) -> void:
	var fmat := _pbr_mat("floor_gold.jpg", "floor_gold_normal.png", "floor_gold_rough.png", Vector3(5, 5, 1), 0.26, 0.14, floor_tint)
	fmat.clearcoat_enabled = true; fmat.clearcoat = 0.72; fmat.clearcoat_roughness = 0.16
	var fm := PlaneMesh.new()
	fm.size = Vector2(15.0, 16.0)
	_add_m(parent, fm, fmat, Vector3(0, 0, -2.0), Vector3.ZERO, false)

	var pmat := _pbr_mat("pillar_red.jpg", "pillar_red_normal.png", "", Vector3(2, 2.5, 1), 0.38, 0.06, Color(0.86, 0.76, 0.72))
	pmat.clearcoat_enabled = true; pmat.clearcoat = 0.30
	var pil := CylinderMesh.new()
	pil.top_radius = 0.34; pil.bottom_radius = 0.36; pil.height = 6.2; pil.radial_segments = 20
	var base := CylinderMesh.new()
	base.top_radius = 0.44; base.bottom_radius = 0.50; base.height = 0.26; base.radial_segments = 8
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.28, 0.25, 0.22); smat.roughness = 0.7

	for pz in [1.8, -3.2, -7.8]:
		for sx in [-4.6, 4.6]:
			_add_m(parent, pil, pmat, Vector3(sx, 3.1, pz))
			_add_m(parent, base, smat, Vector3(sx, 0.13, pz))

	var cmat := _pbr_mat("ceiling_coffer.jpg", "ceiling_coffer_normal.png", "", Vector3(3, 3, 1), 0.72, 0.04, Color(0.76, 0.70, 0.64))
	var cm := PlaneMesh.new()
	cm.size = Vector2(15.5, 16.5)
	_add_m(parent, cm, cmat, Vector3(0, 6.15, -2.0), Vector3(180, 0, 0), false)

	if not is_garden:
		var wmat := _pbr_mat("window_lattice.jpg", "window_lattice_normal.png", "", Vector3(1, 1, 1), 0.56)
		var etex := _load_tex("window_lattice_emit.jpg")
		if etex != null:
			wmat.emission_enabled = true
			wmat.emission_texture = etex
			wmat.emission_energy_multiplier = win_emit
		var wq := QuadMesh.new()
		wq.size = Vector2(5.2, 5.8)
		_add_m(parent, wq, wmat, Vector3(-6.8, 2.95, -0.5), Vector3(0, 90, 0), false)
		_add_m(parent, wq, wmat, Vector3(-6.8, 2.95, -5.6), Vector3(0, 90, 0), false)
		_add_m(parent, wq, wmat, Vector3( 6.8, 2.95, -0.5), Vector3(0, -90, 0), false)
		_add_m(parent, wq, wmat, Vector3( 6.8, 2.95, -5.6), Vector3(0, -90, 0), false)
		var back_q := QuadMesh.new()
		back_q.size = Vector2(14.0, 6.2)
		_add_m(parent, back_q, pmat, Vector3(0, 3.1, -8.5), Vector3.ZERO, false)

func load_room(room_id: String) -> void:
	for ch in room_root.get_children():
		ch.queue_free()
	_anim_sprites.clear()
	_spin_node = null

	var wood_mat := StandardMaterial3D.new()
	wood_mat.albedo_color = Color(0.24, 0.10, 0.07); wood_mat.roughness = 0.42
	var gold_mat := StandardMaterial3D.new()
	gold_mat.albedo_color = Color(0.84, 0.66, 0.28); gold_mat.metallic = 0.78; gold_mat.roughness = 0.28
	var paper_mat := StandardMaterial3D.new()
	paper_mat.albedo_color = Color(0.92, 0.86, 0.72); paper_mat.roughness = 0.88

	# 按不同殿宇定制光影色温、专属 3D 家具与 HD-2D 人物
	var env := env_node.environment
	match room_id:
		"yushufang":
			env.ambient_light_color = Color(0.45, 0.32, 0.20)
			sun_light.light_color = Color(1.0, 0.86, 0.58); sun_light.light_energy = 2.7
			_build_shell(room_root, false, Color(0.68, 0.56, 0.42), 1.55)
			_add_screen(room_root, Vector3(0.0, 0.0, -5.8), 3.3, 0.0)
			# 御案大书桌 + 堆叠奏折 + 玉玺
			var desk := BoxMesh.new(); desk.size = Vector3(3.4, 0.92, 1.35)
			_add_m(room_root, desk, wood_mat, Vector3(-0.3, 0.46, -2.6))
			var scroll_m := BoxMesh.new(); scroll_m.size = Vector3(0.42, 0.14, 0.30)
			_add_m(room_root, scroll_m, paper_mat, Vector3(-1.1, 0.99, -2.5), Vector3(0, 14, 0))
			_add_m(room_root, scroll_m, paper_mat, Vector3(0.45, 0.99, -2.6), Vector3(0, -10, 0))
			var seal_m := BoxMesh.new(); seal_m.size = Vector3(0.18, 0.18, 0.18)
			_add_m(room_root, seal_m, gold_mat, Vector3(-0.25, 1.01, -2.35))
			# 两侧博古书架
			var shelf := BoxMesh.new(); shelf.size = Vector3(0.65, 3.4, 2.8)
			_add_m(room_root, shelf, wood_mat, Vector3(-3.8, 1.7, -4.4))
			_add_m(room_root, shelf, wood_mat, Vector3( 3.8, 1.7, -4.4))
			_add_censer(room_root, Vector3(-3.0, 0.0, -1.2))
			_add_lantern(room_root, Vector3(-2.6, 4.4, -2.2))
			_add_lantern(room_root, Vector3( 2.6, 4.4, -2.2))
			_add_sprite(room_root, "res://assets/characters_hd2d/named_wen.png", Vector3(-1.45, 0.0, -0.8), 1.88, Color.WHITE, 0.4)
			_add_sprite(room_root, TEX_DIR + "hd2d/eunuch_l.png", Vector3(-3.3, 0.0, -2.4), 1.74, Color(0.92, 0.90, 0.86), 1.7)

		"shumiyuan":
			env.ambient_light_color = Color(0.32, 0.28, 0.26)
			sun_light.light_color = Color(1.0, 0.82, 0.56); sun_light.light_energy = 2.5
			_build_shell(room_root, false, Color(0.56, 0.50, 0.44), 1.15)
			_add_screen(room_root, Vector3(0.0, 0.0, -6.2), 3.4, 0.0)
			# 中央 3D 北伐军事沙盘（群山 + 汉水长江 + 宋蒙帅旗）
			var tbl := BoxMesh.new(); tbl.size = Vector3(4.2, 0.86, 2.8)
			_add_m(room_root, tbl, wood_mat, Vector3(-0.3, 0.43, -2.2))
			var sand_m := StandardMaterial3D.new(); sand_m.albedo_color = Color(0.52, 0.46, 0.32); sand_m.roughness = 0.92
			var sb := BoxMesh.new(); sb.size = Vector3(3.85, 0.10, 2.45)
			_add_m(room_root, sb, sand_m, Vector3(-0.3, 0.90, -2.2))
			var mtn_m := StandardMaterial3D.new(); mtn_m.albedo_color = Color(0.22, 0.38, 0.30); mtn_m.roughness = 0.85
			var cone := CylinderMesh.new(); cone.top_radius = 0.04; cone.bottom_radius = 0.36; cone.height = 0.42
			for mp in [Vector3(-1.3, 1.12, -2.6), Vector3(-0.8, 1.10, -1.8), Vector3(0.6, 1.14, -2.5), Vector3(1.1, 1.08, -1.7)]:
				_add_m(room_root, cone, mtn_m, mp)
			var flag_m := StandardMaterial3D.new(); flag_m.albedo_color = Color(0.86, 0.18, 0.14); flag_m.emission_enabled = true; flag_m.emission = Color(0.8, 0.2, 0.1); flag_m.emission_energy_multiplier = 0.6
			var fb := BoxMesh.new(); fb.size = Vector3(0.18, 0.35, 0.04)
			for fp in [Vector3(-0.6, 1.18, -2.1), Vector3(0.2, 1.18, -2.3), Vector3(-0.1, 1.18, -1.6)]:
				_add_m(room_root, fb, flag_m, fp)
			_add_lantern(room_root, Vector3(-2.6, 4.4, -2.0), Color(1.0, 0.72, 0.38), 1.6)
			_add_lantern(room_root, Vector3( 2.6, 4.4, -2.0), Color(1.0, 0.72, 0.38), 1.6)
			_add_sprite(room_root, "res://assets/characters_hd2d/named_meng.png", Vector3(-1.65, 0.0, -0.35), 1.92, Color.WHITE, 0.3)
			_add_sprite(room_root, TEX_DIR + "hd2d/guard_0.png", Vector3(-3.6, 0.0, -3.5), 1.84, Color(0.92, 0.90, 0.86), 1.2)
			_add_sprite(room_root, TEX_DIR + "hd2d/guard_1.png", Vector3( 3.2, 0.0, -3.5), 1.84, Color(0.92, 0.90, 0.86), 2.4)

		"gewuge":
			env.ambient_light_color = Color(0.32, 0.38, 0.40)
			sun_light.light_color = Color(0.96, 0.92, 0.78); sun_light.light_energy = 2.6
			_build_shell(room_root, false, Color(0.58, 0.56, 0.48), 1.65)
			_add_screen(room_root, Vector3(0.0, 0.0, -6.2), 3.2, 0.0)
			# 3D 缓慢旋转的宋代铜铸浑天仪（水运仪象台核心）
			var pl := CylinderMesh.new(); pl.top_radius = 0.75; pl.bottom_radius = 0.92; pl.height = 0.85; pl.radial_segments = 8
			_add_m(room_root, pl, wood_mat, Vector3(-0.4, 0.42, -2.5))
			_spin_node = Node3D.new()
			_spin_node.position = Vector3(-0.4, 2.05, -2.5)
			room_root.add_child(_spin_node)
			var ring := TorusMesh.new(); ring.inner_radius = 0.88; ring.outer_radius = 0.98
			_add_m(_spin_node, ring, gold_mat, Vector3.ZERO, Vector3(0, 0, 0))
			_add_m(_spin_node, ring, gold_mat, Vector3.ZERO, Vector3(90, 0, 0))
			_add_m(_spin_node, ring, gold_mat, Vector3.ZERO, Vector3(45, 45, 0))
			var core := SphereMesh.new(); core.radius = 0.24; core.height = 0.48
			_add_m(_spin_node, core, gold_mat, Vector3.ZERO)
			_add_lantern(room_root, Vector3(-2.8, 4.4, -2.0))
			_add_lantern(room_root, Vector3( 2.4, 4.4, -2.0))
			_add_sprite(room_root, "res://assets/characters_hd2d/named_qin.png", Vector3(-1.85, 0.0, -0.5), 1.88, Color.WHITE, 0.5)

		"hubu":
			env.ambient_light_color = Color(0.44, 0.34, 0.22)
			sun_light.light_color = Color(1.0, 0.88, 0.58); sun_light.light_energy = 2.6
			_build_shell(room_root, false, Color(0.66, 0.54, 0.38), 1.35)
			# 堆叠的 3D 左藏库朱漆鎏金银箱 + 税册案几
			var chest := BoxMesh.new(); chest.size = Vector3(1.15, 0.72, 0.78)
			var trim := BoxMesh.new(); trim.size = Vector3(1.18, 0.10, 0.81)
			for cp in [Vector3(-2.6, 0.36, -3.8), Vector3(-1.3, 0.36, -3.8), Vector3(-2.0, 1.08, -3.8), Vector3(1.4, 0.36, -3.8), Vector3(2.7, 0.36, -3.8)]:
				_add_m(room_root, chest, wood_mat, cp)
				_add_m(room_root, trim, gold_mat, cp + Vector3(0, 0.20, 0))
			var desk := BoxMesh.new(); desk.size = Vector3(2.8, 0.88, 1.2)
			_add_m(room_root, desk, wood_mat, Vector3(-0.3, 0.44, -1.9))
			_add_lantern(room_root, Vector3(-2.5, 4.4, -2.0))
			_add_lantern(room_root, Vector3( 2.5, 4.4, -2.0))
			_add_sprite(room_root, "res://assets/characters_hd2d/named_jia.png", Vector3(-1.45, 0.0, -0.5), 1.88, Color.WHITE, 0.2)
			_add_sprite(room_root, TEX_DIR + "hd2d/bg_02.png", Vector3(1.8, 0.0, -2.4), 1.78, Color(0.94, 0.90, 0.86), 1.5)

		"kunning":
			env.ambient_light_color = Color(0.48, 0.30, 0.28)
			sun_light.light_color = Color(1.0, 0.84, 0.66); sun_light.light_energy = 2.4
			_build_shell(room_root, false, Color(0.70, 0.56, 0.46), 1.5)
			_add_screen(room_root, Vector3(-1.8, 0.0, -5.2), 3.2, 16.0)
			_add_screen(room_root, Vector3( 2.0, 0.0, -5.2), 3.2, -16.0)
			var tea_t := CylinderMesh.new(); tea_t.top_radius = 0.72; tea_t.bottom_radius = 0.68; tea_t.height = 0.74
			_add_m(room_root, tea_t, wood_mat, Vector3(-0.2, 0.37, -2.0))
			_add_censer(room_root, Vector3(-3.1, 0.0, -1.4))
			_add_lantern(room_root, Vector3(-2.4, 4.3, -1.8), Color(1.0, 0.76, 0.54), 1.6)
			_add_lantern(room_root, Vector3( 2.4, 4.3, -1.8), Color(1.0, 0.76, 0.54), 1.6)
			_add_sprite(room_root, "res://assets/characters_hd2d/named_xie.png", Vector3(-1.35, 0.0, -0.6), 1.84, Color.WHITE, 0.3)

		"yuhuayuan":
			env.ambient_light_color = Color(0.36, 0.48, 0.44)
			sun_light.light_color = Color(1.0, 0.94, 0.76); sun_light.light_energy = 2.8
			_build_shell(room_root, true, Color(0.64, 0.62, 0.54), 1.0)
			# 澄碧亭外青碧荷池 + 荷叶莲花 + 雕花栏杆
			var water_m := StandardMaterial3D.new()
			water_m.albedo_color = Color(0.14, 0.38, 0.40); water_m.roughness = 0.14; water_m.metallic = 0.25
			var wm := PlaneMesh.new(); wm.size = Vector2(28.0, 18.0)
			_add_m(room_root, wm, water_m, Vector3(0.0, -0.18, -11.5), Vector3.ZERO, false)
			var pad_m := StandardMaterial3D.new(); pad_m.albedo_color = Color(0.18, 0.48, 0.26); pad_m.roughness = 0.65
			var pad := CylinderMesh.new(); pad.top_radius = 0.48; pad.bottom_radius = 0.48; pad.height = 0.04
			for lp in [Vector3(-2.4, -0.14, -7.2), Vector3(-1.2, -0.14, -8.5), Vector3(1.5, -0.14, -7.8), Vector3(2.8, -0.14, -9.0)]:
				_add_m(room_root, pad, pad_m, lp, Vector3.ZERO, false)
			var bal_m := StandardMaterial3D.new()
			var btex := _load_tex("balustrade.png")
			if btex != null: bal_m.albedo_texture = btex
			bal_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR; bal_m.alpha_scissor_threshold = 0.42; bal_m.cull_mode = BaseMaterial3D.CULL_DISABLED
			var bq := QuadMesh.new(); bq.size = Vector2(4.6, 1.0)
			_add_m(room_root, bq, bal_m, Vector3(-2.3, 0.50, -5.2))
			_add_m(room_root, bq, bal_m, Vector3( 2.3, 0.50, -5.2))
			_add_lantern(room_root, Vector3(-3.4, 4.4, -2.6))
			_add_lantern(room_root, Vector3( 3.4, 4.4, -2.6))
			_add_sprite(room_root, "res://assets/characters_hd2d/named_liu.png", Vector3(-1.35, 0.0, -0.7), 1.82, Color.WHITE, 0.6)

		"funing":
			env.ambient_light_color = Color(0.26, 0.16, 0.14)
			sun_light.light_color = Color(1.0, 0.72, 0.42); sun_light.light_energy = 1.45
			_build_shell(room_root, false, Color(0.54, 0.42, 0.34), 0.75)
			_add_screen(room_root, Vector3(0.0, 0.0, -5.4), 3.3, 0.0)
			_add_censer(room_root, Vector3(-2.8, 0.0, -1.6))
			_add_censer(room_root, Vector3( 2.8, 0.0, -1.6))
			_add_lantern(room_root, Vector3(-2.2, 4.2, -1.6), Color(1.0, 0.68, 0.36), 2.1)
			_add_lantern(room_root, Vector3( 2.2, 4.2, -1.6), Color(1.0, 0.68, 0.36), 2.1)
			_add_sprite(room_root, "res://assets/characters_hd2d/named_lin.png", Vector3(-1.35, 0.0, -0.6), 1.82, Color.WHITE, 0.4)

		_: # chuigong
			env.ambient_light_color = Color(0.38, 0.26, 0.18)
			sun_light.light_color = Color(1.0, 0.85, 0.56); sun_light.light_energy = 2.85
			_build_shell(room_root, false, Color(0.68, 0.56, 0.42), 1.55)
			var cmat := _pbr_mat("carpet.jpg", "carpet_normal.png", "", Vector3(1, 4, 1), 0.86)
			var cm := PlaneMesh.new(); cm.size = Vector2(3.0, 14.0)
			_add_m(room_root, cm, cmat, Vector3(0, 0.015, -2.0), Vector3.ZERO, false)
			_add_screen(room_root, Vector3(0.0, 0.0, -5.8), 3.5, 0.0)
			_add_censer(room_root, Vector3(-3.2, 0.0, -1.2))
			_add_censer(room_root, Vector3( 3.2, 0.0, -1.2))
			_add_lantern(room_root, Vector3(-2.8, 4.4, -2.2))
			_add_lantern(room_root, Vector3( 2.8, 4.4, -2.2))
			_add_sprite(room_root, "res://assets/characters_hd2d/named_lu.png", Vector3(-1.35, 0.0, -0.6), 1.88, Color.WHITE, 0.2)
			_add_sprite(room_root, TEX_DIR + "hd2d/eunuch_l.png", Vector3(-3.1, 0.0, -2.6), 1.74, Color(0.92, 0.90, 0.86), 1.4)
			_add_sprite(room_root, TEX_DIR + "hd2d/eunuch_r.png", Vector3( 2.9, 0.0, -2.6), 1.74, Color(0.92, 0.90, 0.86), 2.1)

func _process(delta: float) -> void:
	_time += delta
	if _spin_node != null and is_instance_valid(_spin_node):
		_spin_node.rotation.y += delta * 0.35
		_spin_node.rotation.x = sin(_time * 0.4) * 0.12
	if camera != null:
		# 极柔和的电影呼吸镜感（不随鼠标乱晃）
		camera.position = _cam_base_pos + Vector3(sin(_time * 0.32) * 0.14, sin(_time * 0.50) * 0.05, 0.0)
		camera.look_at(_cam_base_look, Vector3.UP)
	for e in _anim_sprites:
		var sp: Sprite3D = e["sp"]
		if is_instance_valid(sp):
			sp.scale.y = 1.0 + sin(_time * 1.8 + float(e["phase"])) * 0.008
