extends Node3D
## HD-2D 临安都城（6大无缝坊区 + 龙袍/微服双模式 + 活态城市自主演化系统）
## 对齐 linan_city_design.md：十里御街、清河坊夜市、西湖太学、军器监、钱塘码头船坞、殿前司禁军大营

var player: CharacterBody3D
var player_sprite: Sprite3D
var camera: Camera3D
var sun_light: DirectionalLight3D
var lantern_lights: Array[OmniLight3D] = []
var interactables: Array[Dictionary] = []
var crowd_nodes: Array[Dictionary] = []
var active_prompt_label: Label3D

# 活态自主生长可视化节点组（随 GameState.city_prosperity 自动切换显示）
var scaffolding_group: Node3D
var prosperous_upper_group: Node3D
var industrial_miracle_group: Node3D
var airship_node: Node3D
var policy_focus: String = "trade" # trade | industry | culture

func _ready() -> void:
	_setup_hd2d_environment()
	_build_six_districts()
	_build_growth_layers()
	_spawn_city_npcs_and_crowds()
	_spawn_emperor()
	_update_lighting()
	_refresh_growth_visuals()
	EventBus.time_advanced.connect(func(_y, _m, _s): _update_lighting(); _refresh_growth_visuals())
	EventBus.state_changed.connect(_on_state_changed)

func _setup_hd2d_environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.11, 0.16, 0.23)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.58, 0.60, 0.66)
	env.ambient_light_energy = 0.58
	env.glow_enabled = true
	env.glow_intensity = 0.85
	env.glow_bloom = 0.28
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	we.environment = env
	add_child(we)

	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-46, 36, 0)
	sun_light.shadow_enabled = true
	add_child(sun_light)

func _add_box(parent: Node3D, pos: Vector3, sz: Vector3, col: Color, tex: Texture2D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = sz
	mi.mesh = bm
	mi.position = pos + Vector3(0, sz.y * 0.5, 0)
	var mat := StandardMaterial3D.new()
	if tex:
		mat.albedo_texture = tex
		mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		mat.uv1_scale = Vector3(maxf(1.0, sz.x * 0.5), maxf(1.0, sz.z * 0.5), 1.0)
	else:
		mat.albedo_color = col
	mat.roughness = 0.82
	mi.material_override = mat
	parent.add_child(mi)
	return mi

func _add_song_building(parent: Node3D, title: String, pos: Vector3, sz: Vector3, wall_col: Color, roof_col: Color) -> void:
	# 台基 + 殿身 + 飞檐坡顶 + 牌匾
	_add_box(parent, pos, Vector3(sz.x + 0.8, 0.35, sz.z + 0.8), Color(0.55, 0.53, 0.48))
	_add_box(parent, pos + Vector3(0, 0.35, 0), sz, wall_col)
	var roof := MeshInstance3D.new()
	var pm := PrismMesh.new()
	pm.size = Vector3(sz.x + 1.4, 1.45, sz.z + 1.4)
	roof.mesh = pm
	roof.position = pos + Vector3(0, sz.y + 1.05, 0)
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = roof_col
	roof.material_override = rmat
	parent.add_child(roof)

	if title != "":
		var lbl := Label3D.new()
		lbl.text = title
		lbl.position = pos + Vector3(0, sz.y + 2.3, 0)
		lbl.font_size = 30
		lbl.modulate = Color(1.0, 0.90, 0.62)
		lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		parent.add_child(lbl)

func _build_six_districts() -> void:
	# 临安全城青石板与草地大基底（宽 96 × 深 68）
	var ground := StaticBody3D.new()
	var tex := PixelArtFactory.make_tile_texture(Color(0.36, 0.40, 0.35), Color(0.28, 0.33, 0.28))
	_add_box(ground, Vector3(0, -0.5, 0), Vector3(96, 0.5, 68), Color.WHITE, tex)
	var cs := CollisionShape3D.new()
	var shape := BoxShape3D.new(); shape.size = Vector3(96, 0.5, 68)
	cs.shape = shape; cs.position = Vector3(0, -0.25, 0)
	ground.add_child(cs)
	add_child(ground)

	# 十里御街主轴青石大道与东西坊道
	_add_box(self, Vector3(0, 0.02, 0), Vector3(7.5, 0.06, 62), Color(0.42, 0.41, 0.38))
	_add_box(self, Vector3(0, 0.02, -12), Vector3(68, 0.06, 4.5), Color(0.42, 0.41, 0.38))
	_add_box(self, Vector3(0, 0.02, 8), Vector3(74, 0.06, 4.8), Color(0.42, 0.41, 0.38))

	# 西翼：西湖碧波水面 + 断桥苏堤
	var west_lake := MeshInstance3D.new()
	var wl_mesh := PlaneMesh.new(); wl_mesh.size = Vector2(24, 38)
	west_lake.mesh = wl_mesh; west_lake.position = Vector3(-34, 0.08, 0)
	var wl_mat := StandardMaterial3D.new()
	wl_mat.albedo_color = Color(0.10, 0.38, 0.48, 0.92)
	wl_mat.roughness = 0.16; wl_mat.metallic = 0.18
	west_lake.material_override = wl_mat
	add_child(west_lake)
	_add_box(self, Vector3(-25, 0.10, 8), Vector3(14, 0.3, 2.6), Color(0.76, 0.72, 0.64)) # 断桥

	# 东翼：钱塘江入海口水面 + 木质码头栈桥
	var qt_river := MeshInstance3D.new()
	var qt_mesh := PlaneMesh.new(); qt_mesh.size = Vector2(22, 66)
	qt_river.mesh = qt_mesh; qt_river.position = Vector3(38, 0.08, 0)
	qt_river.material_override = wl_mat
	add_child(qt_river)
	_add_box(self, Vector3(29, 0.12, 6), Vector3(8, 0.35, 2.2), Color(0.46, 0.30, 0.18))
	_add_box(self, Vector3(29, 0.12, 11), Vector3(8, 0.35, 2.2), Color(0.46, 0.30, 0.18))

	# 1. 南端和宁门（通往凤凰山皇宫）与十里御街
	_add_song_building(self, "和宁门（通往凤凰山皇宫）", Vector3(0, 0, 25), Vector3(11, 3.8, 4.5), Color(0.64, 0.18, 0.16), Color(0.20, 0.26, 0.32))
	_add_song_building(self, "大宋市易务 · 中央银号", Vector3(-9, 0, 12), Vector3(6.8, 3.0, 4.6), Color(0.56, 0.32, 0.22), Color(0.22, 0.28, 0.34))
	_add_song_building(self, "朝天门丝绸瓷器大行", Vector3(9, 0, 12), Vector3(6.8, 3.0, 4.6), Color(0.52, 0.30, 0.22), Color(0.24, 0.30, 0.36))

	# 2. 清河坊夜市 & 樊楼瓦舍
	_add_song_building(self, "樊楼瓦舍（清河坊夜市）", Vector3(9.5, 0, -16), Vector3(8.2, 4.2, 5.2), Color(0.68, 0.22, 0.18), Color(0.18, 0.24, 0.30))
	_add_song_building(self, "临安清风茶肆", Vector3(-9.5, 0, -16), Vector3(6.5, 2.8, 4.5), Color(0.48, 0.34, 0.24), Color(0.22, 0.28, 0.34))

	# 3. 西湖胜景 & 太学武学
	_add_song_building(self, "大宋太学 · 国家格物院", Vector3(-19, 0, -8), Vector3(8.0, 3.4, 5.0), Color(0.24, 0.42, 0.38), Color(0.18, 0.24, 0.30))

	# 4. 军器监 & 天工工业坊
	_add_song_building(self, "军器监 · 天工工业坊", Vector3(21, 0, -16), Vector3(9.0, 3.6, 5.6), Color(0.32, 0.35, 0.38), Color(0.20, 0.22, 0.26))

	# 5. 钱塘江码头、市舶司 & 皇家船坞
	_add_song_building(self, "钱塘市舶司 · 皇家船坞", Vector3(21, 0, 4), Vector3(8.5, 3.4, 5.2), Color(0.26, 0.38, 0.46), Color(0.18, 0.26, 0.32))
	_add_song_building(self, "蕃坊异域商馆", Vector3(21, 0, 14), Vector3(6.5, 2.8, 4.5), Color(0.74, 0.60, 0.40), Color(0.18, 0.48, 0.46))

	# 6. 殿前司禁军大营
	_add_song_building(self, "殿前司禁军大营 & 校场", Vector3(20, 0, 24), Vector3(9.5, 3.4, 5.5), Color(0.54, 0.18, 0.18), Color(0.20, 0.22, 0.26))

	# 清河坊与十里御街红灯笼点光源（酉/亥时自动亮起）
	for p in [Vector3(-4.5, 2.5, 10), Vector3(4.5, 2.5, 10), Vector3(-5.5, 2.6, -13), Vector3(5.5, 2.6, -13), Vector3(17, 2.6, 5)]:
		var l := OmniLight3D.new()
		l.position = p; l.light_color = Color(1.0, 0.72, 0.36); l.omni_range = 13.0; l.light_energy = 1.8
		add_child(l)
		lantern_lights.append(l)

func _build_growth_layers() -> void:
	# 阶段1：自主建设木构脚手架
	scaffolding_group = Node3D.new()
	for pos in [Vector3(-9, 0, 12), Vector3(9.5, 0, -16), Vector3(21, 0, -16)]:
		_add_box(scaffolding_group, pos + Vector3(-4.2, 0, 2.8), Vector3(0.25, 4.2, 0.25), Color(0.76, 0.58, 0.34))
		_add_box(scaffolding_group, pos + Vector3(4.2, 0, 2.8), Vector3(0.25, 4.2, 0.25), Color(0.76, 0.58, 0.34))
		_add_box(scaffolding_group, pos + Vector3(0, 2.4, 2.8), Vector3(8.6, 0.22, 0.25), Color(0.76, 0.58, 0.34))
	add_child(scaffolding_group)

	# 阶段2：繁华鼎盛重檐加高层
	prosperous_upper_group = Node3D.new()
	_add_song_building(prosperous_upper_group, "", Vector3(9.5, 4.2, -16), Vector3(5.2, 2.4, 3.6), Color(0.74, 0.22, 0.18), Color(0.92, 0.76, 0.32))
	_add_song_building(prosperous_upper_group, "", Vector3(-9, 3.0, 12), Vector3(4.5, 2.2, 3.2), Color(0.62, 0.34, 0.22), Color(0.88, 0.72, 0.30))
	add_child(prosperous_upper_group)

	# 阶段3：时代Ⅳ工业奇迹（焦炭高炉烟囱 + 钱塘江蒸汽铁甲舰 + 空中“镇海号”大宋飞艇！）
	industrial_miracle_group = Node3D.new()
	_add_box(industrial_miracle_group, Vector3(26.5, 0, -16), Vector3(1.6, 9.5, 1.6), Color(0.38, 0.24, 0.20))
	_add_box(industrial_miracle_group, Vector3(35, 0.2, 7), Vector3(3.2, 1.4, 9.5), Color(0.32, 0.38, 0.44)) # 蒸汽铁甲舰
	airship_node = Node3D.new()
	airship_node.position = Vector3(-18, 12.5, -14)
	var hull := MeshInstance3D.new()
	var sp := SphereMesh.new(); sp.radius = 2.2; sp.height = 9.0
	hull.mesh = sp; hull.rotation_degrees = Vector3(0, 0, 90)
	var hmat := StandardMaterial3D.new(); hmat.albedo_color = Color(0.90, 0.82, 0.62)
	hull.material_override = hmat
	airship_node.add_child(hull)
	industrial_miracle_group.add_child(airship_node)
	add_child(industrial_miracle_group)

func _spawn_npc(n_name: String, title: String, pos: Vector3, robe_col: Color, hat_col: Color, royal_txt: String, incog_txt: String) -> void:
	var sp := Sprite3D.new()
	sp.texture = PixelArtFactory.make_character_texture(robe_col, hat_col)
	sp.pixel_size = 0.085
	sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	sp.position = pos + Vector3(0, 1.25, 0)
	add_child(sp)
	var lbl := Label3D.new()
	lbl.text = n_name; lbl.position = Vector3(0, 1.55, 0); lbl.font_size = 26
	lbl.modulate = Color(0.95, 0.92, 0.80); lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sp.add_child(lbl)
	interactables.append({"name": n_name, "title": title, "pos": pos, "royal": royal_txt, "incog": incog_txt})

func _spawn_city_npcs_and_crowds() -> void:
	_spawn_npc("柳如眉", "樊楼掌柜", Vector3(6.5, 0, -12), Color(0.78, 0.28, 0.42), Color(0.18, 0.16, 0.20),
		"民女参见陛下！清河坊歌舞升平，一切安好。（提示：换微服便服再来可听真实民情与贪腐线索！）",
		"赵公子！清河坊南口有贪官私收过街钱，若召宋慈大人查办，可追回赃银并大幅提振临安繁荣！")
	_spawn_npc("余玠", "落魄奇才", Vector3(-6.5, 0, -12), Color(0.28, 0.46, 0.66), Color(0.16, 0.18, 0.22),
		"草民远拜圣驾。（微服便服来茶肆方能深谈招贤！）",
		"赵兄！抗蒙当以钓鱼城等山城连点成网，若得朝廷重用，某愿为大宋死守川蜀！")
	_spawn_npc("秦九韶", "西湖太学大宗师", Vector3(-16.5, 0, -4), Color(0.24, 0.56, 0.48), Color(0.90, 0.82, 0.50),
		"陛下！西湖太学书声琅琅，扩建格物院即可开启焦炭炼铁与蒸汽机时代！",
		"赵兄也喜算学与蒸汽机图纸？来日必当共同献策朝廷！")
	_spawn_npc("陈铁山", "军器监大匠", Vector3(17.5, 0, -12), Color(0.68, 0.36, 0.22), Color(0.22, 0.22, 0.24),
		"陛下！城东军器监已备好震天雷与火炮胚件，只要煤铁充足即可升级蒸汽兵工厂！",
		"赵公子，这军器监重地闲人免进，除非是官家亲临批条！")
	_spawn_npc("林挽澜", "钱塘船坞总工", Vector3(17.5, 0, 7.5), Color(0.26, 0.58, 0.68), Color(0.86, 0.78, 0.56),
		"陛下！水密隔舱福船已待命，可直航琉球、吕宋与马六甲！",
		"赵公子想包船下南洋？咱们钱塘船坞的福船天下第一！")
	_spawn_npc("孟珙", "殿前司抗蒙主帅", Vector3(16.5, 0, 20.5), Color(0.68, 0.22, 0.22), Color(0.85, 0.72, 0.25),
		"陛下御驾亲临禁军大营！背嵬新军听候陛下校阅北伐！",
		"陛下微服至此？军营耳目众多，还请穿龙袍亲临校阅以振军心！")

	# 市井游走百姓与异域蕃坊商客
	for i in range(18):
		var sp := Sprite3D.new()
		var col := Color(0.75, 0.60, 0.38) if i % 4 == 0 else Color(0.36, 0.50, 0.58)
		sp.texture = PixelArtFactory.make_character_texture(col, Color(0.20, 0.22, 0.24))
		sp.pixel_size = 0.075; sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
		var start_p := Vector3(-14.0 + (i * 4.3), 1.15, -10.0 + ((i * 7) % 24))
		sp.position = start_p
		add_child(sp)
		crowd_nodes.append({"node": sp, "dir": 1.0 if i % 2 == 0 else -1.0, "spd": 1.4 + float(i % 3) * 0.5})

func _spawn_emperor() -> void:
	player = CharacterBody3D.new()
	player.position = Vector3(0, 1.2, 16)
	var col := CollisionShape3D.new()
	var cap := CapsuleShape3D.new(); cap.radius = 0.45; cap.height = 1.6
	col.shape = cap; player.add_child(col)

	player_sprite = Sprite3D.new()
	player_sprite.pixel_size = 0.09
	player_sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	player_sprite.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
	player.add_child(player_sprite)
	_refresh_emperor_sprite()

	active_prompt_label = Label3D.new()
	active_prompt_label.text = "[E] 交谈 / 巡视"
	active_prompt_label.position = Vector3(0, 1.9, 0)
	active_prompt_label.font_size = 24
	active_prompt_label.modulate = Color(1.0, 0.92, 0.55)
	active_prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	active_prompt_label.visible = false
	player.add_child(active_prompt_label)

	camera = Camera3D.new()
	camera.fov = 38.0
	camera.position = Vector3(0, 11.5, 14.5)
	camera.rotation_degrees = Vector3(-37, 0, 0)
	player.add_child(camera)
	add_child(player)

func _refresh_emperor_sprite() -> void:
	if player_sprite == null:
		return
	if GameState.is_incognito:
		player_sprite.texture = PixelArtFactory.make_character_texture(Color(0.24, 0.42, 0.52), Color(0.18, 0.24, 0.30))
	else:
		player_sprite.texture = PixelArtFactory.make_character_texture(Color(0.92, 0.72, 0.18), Color(0.14, 0.14, 0.18))

func _refresh_growth_visuals() -> void:
	var p: float = GameState.city_prosperity
	if scaffolding_group:
		scaffolding_group.visible = (p >= 26.0 and p <= 55.0)
	if prosperous_upper_group:
		prosperous_upper_group.visible = (p > 55.0)
	if industrial_miracle_group:
		industrial_miracle_group.visible = (p >= 85.0)

func _update_lighting() -> void:
	if sun_light == null:
		return
	var slot: int = GameState.time_slot % 4
	var colors := [Color(0.88, 0.92, 1.0), Color(1.0, 0.96, 0.88), Color(1.0, 0.64, 0.38), Color(0.28, 0.36, 0.56)]
	var energies := [1.0, 1.45, 1.1, 0.35]
	sun_light.light_color = colors[slot]
	sun_light.light_energy = energies[slot]
	for l in lantern_lights:
		l.light_energy = 2.6 if slot >= 2 else 0.4

func _on_state_changed() -> void:
	_refresh_emperor_sprite()
	_refresh_growth_visuals()

func set_policy_guidance(pol: String) -> void:
	policy_focus = pol
	GameState.city_prosperity = minf(100.0, GameState.city_prosperity + 6.0)
	var names := {"trade": "重商海贸（蕃坊与码头扩张）", "industry": "重工强军（军器监与高炉扩张）", "culture": "重文休养（西湖太学兴盛）"}
	EventBus.toast_message.emit("临安政策已引导至：%s，繁荣度提升至 %.0f%%！" % [names.get(pol, pol), GameState.city_prosperity])
	EventBus.state_changed.emit()

func teleport_district(pos: Vector3, label: String) -> void:
	if player:
		player.position = pos
		EventBus.toast_message.emit("已移驾至【%s】" % label)

func _physics_process(delta: float) -> void:
	if not visible or player == null:
		return
	var dir := Vector3.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): dir.z -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): dir.z += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): dir.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): dir.x += 1.0
	if dir.length() > 0.01:
		dir = dir.normalized()
	player.velocity = dir * 9.5
	player.move_and_slide()
	player.position.x = clampf(player.position.x, -42.0, 32.0)
	player.position.z = clampf(player.position.z, -28.0, 28.0)

	# 动态人群漫步与空中“镇海号”飞艇巡航
	for c in crowd_nodes:
		c["node"].position.x += c["dir"] * c["spd"] * delta
		if absf(c["node"].position.x) > 26.0:
			c["dir"] *= -1.0
	if airship_node and industrial_miracle_group.visible:
		airship_node.position.x += delta * 2.8
		if airship_node.position.x > 46.0:
			airship_node.position.x = -46.0

	var near = _find_nearest_interactable()
	active_prompt_label.visible = (near != null)

func _find_nearest_interactable():
	var best = null; var bd := 3.8
	for item in interactables:
		var d := player.position.distance_to(item["pos"])
		if d < bd:
			bd = d; best = item
	return best

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and event.keycode == KEY_E:
		var near = _find_nearest_interactable()
		if near != null:
			var txt: String = near["incog"] if GameState.is_incognito else near["royal"]
			EventBus.dialogue_requested.emit(near["name"], near["title"], txt, [])
