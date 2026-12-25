extends Node3D
## HD-2D 临安凤凰山大内皇宫 & 活态临安京城共享 3D 场景控制器
## 采用 3D 阶梯宋式建筑 + Sprite3D 像素皇帝/NPC + WorldEnvironment 移轴景深(DoF)与四时段光影

var mode: String = "palace" # "palace" or "city"
var player: CharacterBody3D
var player_sprite: Sprite3D
var camera: Camera3D
var sun_light: DirectionalLight3D
var lantern_lights: Array[OmniLight3D] = []
var interactables: Array[Dictionary] = []
var active_prompt_label: Label3D

func _ready() -> void:
	_setup_hd2d_environment()
	_build_world()
	_spawn_emperor()
	_update_lighting()
	EventBus.time_advanced.connect(func(_y, _m, _s): _update_lighting())
	EventBus.state_changed.connect(_on_state_changed)

func _setup_hd2d_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.12, 0.16, 0.22)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.58, 0.65)
	env.ambient_light_energy = 0.55
	env.glow_enabled = true
	env.glow_intensity = 0.75
	env.glow_bloom = 0.25
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	world_env.environment = env
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-48, 35, 0)
	sun_light.shadow_enabled = true
	add_child(sun_light)

func _build_world() -> void:
	# 地面（青石板/临安御街）
	var ground := StaticBody3D.new()
	var g_mesh := MeshInstance3D.new()
	var plane := BoxMesh.new()
	plane.size = Vector3(36, 0.5, 28)
	g_mesh.mesh = plane
	var g_mat := StandardMaterial3D.new()
	g_mat.albedo_texture = PixelArtFactory.make_tile_texture(Color(0.45, 0.48, 0.44), Color(0.32, 0.36, 0.34))
	g_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	g_mat.uv1_scale = Vector3(16, 12, 1)
	g_mesh.material_override = g_mat
	ground.add_child(g_mesh)
	var col := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(36, 0.5, 28)
	col.shape = shape
	ground.add_child(col)
	ground.position = Vector3(0, -0.25, 0)
	add_child(ground)

	# 宋风依山宫殿与街区建筑
	_add_song_hall("大庆殿 / 垂拱殿", Vector3(0, 0, -8), Vector3(10, 4.2, 5), Color(0.62, 0.2, 0.18), Color(0.24, 0.28, 0.32))
	_add_song_hall("资政殿（御书房）", Vector3(-9, 0, -2), Vector3(6, 3.2, 4.5), Color(0.55, 0.24, 0.2), Color(0.22, 0.26, 0.3))
	_add_song_hall("天工格物阁", Vector3(9, 0, -2), Vector3(6, 3.2, 4.5), Color(0.32, 0.42, 0.45), Color(0.2, 0.24, 0.28))
	_add_song_hall("坤宁殿与六宫别院", Vector3(-9, 0, 7), Vector3(7, 3.0, 4.5), Color(0.68, 0.32, 0.36), Color(0.26, 0.3, 0.34))
	_add_song_hall("钱塘船坞与清河坊", Vector3(9, 0, 7), Vector3(7, 3.0, 4.5), Color(0.28, 0.42, 0.52), Color(0.22, 0.26, 0.3))

	# 宫灯点光源
	for p in [Vector3(-4, 2.2, -5), Vector3(4, 2.2, -5), Vector3(-5, 2.2, 4), Vector3(5, 2.2, 4)]:
		var light := OmniLight3D.new()
		light.position = p
		light.light_color = Color(1.0, 0.78, 0.42)
		light.omni_range = 8.0
		light.light_energy = 1.6
		add_child(light)
		lantern_lights.append(light)

	# 核心历史 NPC
	_spawn_npc("孟珙", "荆襄抗蒙主帅", Vector3(-2.5, 0, -4.5), Color(0.25, 0.38, 0.58), Color(0.85, 0.72, 0.25),
		"陛下！1234年联蒙灭金后，蒙古铁骑已陈兵汉水之北。请早作襄阳防务，臣愿率军死守并伺机收复汴京！")
	_spawn_npc("秦九韶", "格物院大宗师", Vector3(7.5, 0, 0.8), Color(0.22, 0.52, 0.46), Color(0.9, 0.82, 0.5),
		"陛下！只要收复太原煤铁并扩建天工格物阁，臣必能带领工匠造出焦炭高炉、蒸汽铁甲舰与天工飞艇！")
	_spawn_npc("谢道清", "大宋皇后", Vector3(-7.5, 0, 4.2), Color(0.76, 0.24, 0.34), Color(0.95, 0.82, 0.3),
		"陛下日理万机，切莫熬夜伤了龙体。后宫六院臣妾自会安抚稳妥，愿陛下早成中兴大业。")
	_spawn_npc("张世杰", "沧溟水师大都督", Vector3(7.5, 0, 4.2), Color(0.18, 0.34, 0.62), Color(0.82, 0.86, 0.92),
		"陛下！泉州与临安船坞已备好水密隔舱福船，随时可经日本、琉球、菲律宾与马六甲直抵印度与欧非！")

func _add_song_hall(title: String, pos: Vector3, size: Vector3, wall_col: Color, roof_col: Color) -> void:
	var root := Node3D.new()
	root.position = pos
	# 殿身
	var body := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	body.mesh = bm
	body.position.y = size.y * 0.5
	var mat := StandardMaterial3D.new()
	mat.albedo_texture = PixelArtFactory.make_tile_texture(wall_col, wall_col.darkened(0.2))
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	body.material_override = mat
	root.add_child(body)
	# 宋式青灰飞檐屋顶
	var roof := MeshInstance3D.new()
	var rm := BoxMesh.new()
	rm.size = Vector3(size.x + 1.4, 0.9, size.z + 1.4)
	roof.mesh = rm
	roof.position.y = size.y + 0.45
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = roof_col
	roof.material_override = rmat
	root.add_child(roof)
	# 牌匾
	var lbl := Label3D.new()
	lbl.text = title
	lbl.position = Vector3(0, size.y + 1.4, size.z * 0.5)
	lbl.font_size = 38
	lbl.modulate = Color(1.0, 0.92, 0.68)
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	root.add_child(lbl)
	add_child(root)

func _spawn_npc(npc_name: String, role: String, pos: Vector3, col: Color, acc: Color, speech: String) -> void:
	var spr := Sprite3D.new()
	spr.texture = PixelArtFactory.make_character_texture(col, acc)
	spr.pixel_size = 0.09
	spr.position = pos + Vector3(0, 1.05, 0)
	spr.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	spr.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	spr.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	add_child(spr)

	var tag := Label3D.new()
	tag.text = "%s\n[%s]" % [npc_name, role]
	tag.position = pos + Vector3(0, 2.35, 0)
	tag.font_size = 24
	tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(tag)

	interactables.append({
		"name": npc_name,
		"role": role,
		"pos": pos,
		"speech": speech
	})

func _spawn_emperor() -> void:
	player = CharacterBody3D.new()
	player.position = Vector3(0, 0.2, 1.5)
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 1.6
	col.shape = cap
	player.add_child(col)

	player_sprite = Sprite3D.new()
	player_sprite.pixel_size = 0.1
	player_sprite.position = Vector3(0, 1.05, 0)
	player_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	player_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	player_sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	player.add_child(player_sprite)
	_refresh_emperor_skin()

	# HD-2D 移轴透视跟随镜头
	camera = Camera3D.new()
	camera.fov = 36.0
	camera.position = Vector3(0, 10.5, 13.0)
	camera.rotation_degrees = Vector3(-38, 0, 0)
	var attrs := CameraAttributesPractical.new()
	attrs.dof_blur_far_enabled = true
	attrs.dof_blur_far_distance = 22.0
	attrs.dof_blur_near_enabled = true
	attrs.dof_blur_near_distance = 6.0
	camera.attributes = attrs
	player.add_child(camera)
	add_child(player)

	active_prompt_label = Label3D.new()
	active_prompt_label.text = ""
	active_prompt_label.font_size = 26
	active_prompt_label.modulate = Color(1.0, 0.95, 0.55)
	active_prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(active_prompt_label)

func _refresh_emperor_skin() -> void:
	if player_sprite == null:
		return
	if GameState.is_incognito:
		# 微服青衫便服
		player_sprite.texture = PixelArtFactory.make_character_texture(Color(0.24, 0.46, 0.52), Color(0.88, 0.88, 0.82))
	else:
		# 大宋明黄龙袍
		player_sprite.texture = PixelArtFactory.make_character_texture(Color(0.86, 0.66, 0.14), Color(0.78, 0.18, 0.15))

func _on_state_changed() -> void:
	_refresh_emperor_skin()

func _update_lighting() -> void:
	if sun_light == null:
		return
	match GameState.time_slot:
		0: # 卯时·清晨金光
			sun_light.light_color = Color(1.0, 0.86, 0.68)
			sun_light.light_energy = 1.1
		1: # 午时·正午晴空
			sun_light.light_color = Color(1.0, 0.98, 0.92)
			sun_light.light_energy = 1.45
		2: # 酉时·黄昏晚霞
			sun_light.light_color = Color(0.98, 0.58, 0.36)
			sun_light.light_energy = 0.9
		3: # 亥时·星夜宫灯
			sun_light.light_color = Color(0.32, 0.42, 0.68)
			sun_light.light_energy = 0.35
	for l in lantern_lights:
		l.visible = (GameState.time_slot >= 2)

func _physics_process(_delta: float) -> void:
	if not visible or player == null:
		return
	var dir := Vector3.ZERO
	if Input.is_action_pressed("move_up"): dir.z -= 1.0
	if Input.is_action_pressed("move_down"): dir.z += 1.0
	if Input.is_action_pressed("move_left"): dir.x -= 1.0
	if Input.is_action_pressed("move_right"): dir.x += 1.0
	if dir.length() > 0.01:
		dir = dir.normalized()
		player.velocity = dir * 7.5
		player.move_and_slide()
		player.position.x = clampf(player.position.x, -16.0, 16.0)
		player.position.z = clampf(player.position.z, -11.5, 11.5)

	# 检测附近可交互 NPC
	var nearest: Dictionary = {}
	var best_d := 3.2
	for item in interactables:
		var d := player.position.distance_to(item["pos"])
		if d < best_d:
			best_d = d
			nearest = item
	if not nearest.is_empty():
		active_prompt_label.text = "[E] 与 %s 交谈" % nearest["name"]
		active_prompt_label.position = nearest["pos"] + Vector3(0, 3.0, 0)
		if Input.is_action_just_pressed("interact"):
			EventBus.dialogue_requested.emit(nearest["name"], nearest["role"], nearest["speech"], [])
	else:
		active_prompt_label.text = ""
