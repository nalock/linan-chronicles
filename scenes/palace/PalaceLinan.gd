extends Node3D
## 《临安风云：山河与沧溟》无缝 5 倍扩容凤凰山皇城 + 临安二十坊 HD-2D 主场景控制器（Godot 4）
## 特性：
## 1. 锁定中轴 HD-2D 倾斜俯视视角（FIXED_YAW=0°, FIXED_PITCH=0.74rad/~42.5°, FOV=38°），左键拖拽平移、滚轮缩放、点击路面自动沿路寻路
## 2. 统一 ROAD_NODES(55)/ROAD_SEGS(81)/BRIDGES(14) 路网：皇帝与 120 名宫廷/市井人物严格沿街道、和宁门与石拱桥移动，绝不穿墙涉河
## 3. 4 时段光影（卯/午/酉/亥）+ 夜景灯火自发光 + 炉窑烟柱 + 西湖画舫 + 天工飞艇巡航 + 城市繁荣演化

const FIXED_YAW   := 0.0        # 锁定正面中轴俯视（端正面对和宁门、十里御街与凤凰山大内！）
const FIXED_PITCH := 0.68       # ~39° 正面倾斜俯视，端庄开阔、纵深层次清晰
const CAM_FOV     := 30.0       # 精致微缩透视，无广角畸变
const DIST_MIN    := 65.0
const DIST_MAX    := 440.0
const EMP_SPEED   := 18.0

var road_graph: Dictionary = {}
var world_mesh_inst: MeshInstance3D
var world_materials: Array[Material] = []
var route_mesh_inst: MeshInstance3D
var citizens_mm: MultiMeshInstance3D
var smoke_mm: MultiMeshInstance3D
var airship_node: Node3D
var lake_boats: Array[Node3D] = []

var camera: Camera3D
var world_env: WorldEnvironment
var sun_light: DirectionalLight3D
var lantern_lights: Array[OmniLight3D] = []

# 皇帝主角与严格沿路寻路状态
var emp_node: Node3D
var emp_sprite: Sprite3D
var emp_pos := Vector2(0.0, 14.0)
var emp_yaw := PI
var emp_path: Array[Vector2] = []
var emp_moving := false
var active_prompt_label: Label3D

# 固定正面中轴 HD-2D 镜头状态
var cam_mode := "follow" # "follow" | "pan"
var cam_focus := Vector3(0.0, 2.0, 14.0)
var cam_dist := 150.0
var is_dragging := false
var drag_moved := false
var drag_start := Vector2.ZERO

# 120 位沿路漫步官民 + 11 位四时段历史名臣/名流 + 动态烟柱
var citizens: Array[Dictionary] = []
var smoke_anchors: Array[Vector3] = []
var npc_nodes: Array[Dictionary] = []
var interactables: Array[Dictionary] = []
var anim_time := 0.0
var last_build_sig := ""
var _walk_4dir_shader: Shader = null

const FAMOUS_NPCS := [
	{
		"id": "meng", "name": "孟珙", "title": "京湖制置使",
		"col": Color(0.64, 0.70, 0.76), "acc": Color(0.92, 0.73, 0.26),
		"sched": [
			{"x": -4.0, "z": 56.0, "royal": "陛下！襄阳急报，蒙军正集结回回炮，臣请拨军器监火炮增援汉水！", "incog": "陛下微服出行？前线军情紧急，还请早归垂拱殿议定北伐！"},
			{"x": -26.0, "z": 56.0, "royal": "臣正在枢密院推演北伐中原沙盘，步人甲与背嵬骑配合可破铁骑！", "incog": "赵公子也关心荆襄防务？大宋男儿自当寸土不让！"},
			{"x": 32.0, "z": 14.0, "royal": "酉时臣在东翼演武场督训禁军枪阵，练兵千日，用兵一时！", "incog": "军营重地，赵公子切莫久留。"},
			{"x": 70.0, "z": -148.0, "royal": "夜巡殿前司大营，士气高昂，只待陛下誓师渡江！", "incog": "陛下微服至此？还请换上龙袍校阅三军以振士气！"},
		]
	},
	{
		"id": "qin", "name": "秦九韶", "title": "大宋算学与格物宗师",
		"col": Color(0.17, 0.34, 0.54), "acc": Color(0.90, 0.88, 0.82),
		"sched": [
			{"x": 28.0, "z": 32.0, "royal": "陛下恕罪！臣彻夜推演《数书九章》弹道算式，新式火炮射程可增三成！", "incog": "赵兄亦通算学？这焦炭高炉与蒸汽机图纸正缺知音！"},
			{"x": 28.0, "z": 32.0, "royal": "天工格物阁扩建后，臣可将水密隔舱与蒸汽机联动试验！", "incog": "格物致知，乃兴宋富民之本。"},
			{"x": 48.0, "z": -76.0, "royal": "臣来军器监督造铜模铸炮，焦炭高炉已全速炼钢！", "incog": "赵公子请看，城东高炉已能日炼精铁千斤！"},
			{"x": 28.0, "z": 32.0, "royal": "亥时灯下最宜治学，陛下若拨专款，今年便可点亮新科技！", "incog": "夜深了，算筹犹热，愿大宋早启工业奇观！"},
		]
	},
	{
		"id": "xie", "name": "谢皇后", "title": "中宫皇后",
		"col": Color(0.68, 0.18, 0.15), "acc": Color(0.92, 0.73, 0.26),
		"sched": [
			{"x": -16.0, "z": 14.0, "royal": "陛下早朝辛苦，臣妾已在坤宁殿备好龙井与安神参茶。", "incog": "陛下今日换了微服？出和宁门体察民情千万带好暗卫！"},
			{"x": -30.0, "z": 22.0, "royal": "今日御花园荷花初绽，陛下理政之余不妨过曲桥来澄碧亭小憩片刻。", "incog": "陛下便服漫步御花园，倒添了几分雅士风流。"},
			{"x": -16.0, "z": 14.0, "royal": "后宫诸事井然，杨太后听闻前线捷报亦甚是欣慰。", "incog": "微服私访归来，可曾听得临安百姓真言？"},
			{"x": -4.0, "z": 14.0, "royal": "夜深露重，请陛下早些回福宁殿安歇，保重龙体。", "incog": "夜已深，陛下快歇息罢。"},
		]
	},
	{
		"id": "liu", "name": "柳如眉", "title": "樊楼东家",
		"col": Color(0.92, 0.64, 0.74), "acc": Color(0.92, 0.73, 0.26),
		"sched": [
			{"x": -46.0, "z": -74.0, "royal": "民女参见陛下！清河坊歌舞升平，商客云集！（微服来可听真实民情）", "incog": "赵公子！清河坊早市刚开，有牙行私抬粮价，若召宋慈大人查办可大振民心！"},
			{"x": -46.0, "z": -74.0, "royal": "陛下驾临樊楼，实乃蓬荜生辉！", "incog": "客官里边请！楼上正唱新词，南洋波斯商客出手阔绰得很！"},
			{"x": -46.0, "z": -74.0, "royal": "酉时灯笼一亮，清河坊与瓦舍戏楼便如不夜之城！", "incog": "赵公子快坐，听闻城东官吏克扣市舶银，街坊议论纷纷呢！"},
			{"x": -46.0, "z": -74.0, "royal": "恭送圣驾！愿大宋万年长乐！", "incog": "夜半酒客多吐真言，公子务必留心漕运贪腐！"},
		]
	},
	{
		"id": "wen", "name": "文天祥", "title": "同平章事·文臣",
		"col": Color(0.90, 0.88, 0.82), "acc": Color(0.13, 0.14, 0.17),
		"sched": [
			{"x": -86.0, "z": -76.0, "royal": "太学诸生晨读经史，闻陛下励精图治，皆愿投笔从戎、克复神州！", "incog": "赵兄所见略同！今日大宋须文武兼修、兼收格物新学！"},
			{"x": -124.0, "z": -48.0, "royal": "断桥烟雨，西湖如画，然中原父老尚在涂炭，臣愿为陛下牧守北疆！", "incog": "西湖苏堤虽美，吾辈书生岂可忘汴京故土？"},
			{"x": -86.0, "z": -76.0, "royal": "重文休养之下，活字印书坊日出千卷，天下才俊尽归临安！", "incog": "赵兄有空常来太学论道！"},
			{"x": -86.0, "z": -76.0, "royal": "书院夜灯长明，愿大宋文治武功远迈汉唐！", "incog": "夜读兵书，静待北伐之日！"},
		]
	},
	{
		"id": "lin", "name": "林挽澜", "title": "皇家船坞总管",
		"col": Color(0.15, 0.48, 0.52), "acc": Color(0.58, 0.45, 0.24),
		"sched": [
			{"x": 92.0, "z": -68.0, "royal": "陛下请看！新下水的水密隔舱远洋福船抗风浪极佳，可直抵马六甲与天竺！", "incog": "赵公子想包船下南洋？咱们钱塘五大码头的福船天下第一！"},
			{"x": 92.0, "z": -68.0, "royal": "钱塘江潮正盛，五大码头与干船坞昼夜赶工，待钢铁突破便造蒸汽铁甲巨舰！", "incog": "这干船坞龙门架可是秦九韶大人亲自改良的！"},
			{"x": 92.0, "z": -82.0, "royal": "蕃坊刚靠岸三艘阿拉伯香料船，市舶司今日收银颇丰！", "incog": "蕃坊市集热闹非凡，西洋星盘与南洋香料应有尽有！"},
			{"x": 92.0, "z": -68.0, "royal": "江畔灯塔已亮，夜间船坞炉火不熄，护我大宋海疆！", "incog": "夜航有钱塘灯塔引路，绝无触礁之虞！"},
		]
	},
	{
		"id": "lu", "name": "陆秀夫", "title": "户部尚书·文臣",
		"col": Color(0.76, 0.22, 0.18), "acc": Color(0.92, 0.80, 0.42),
		"sched": [
			{"x": 14.0, "z": 56.0, "royal": "陛下，六州秋税与市舶银账册已核清，可拨付三成充作荆襄军饷。", "incog": "公子也在看宫城早朝气象？愿圣上恤民省赋、充盈国库。"},
			{"x": 0.0, "z": -26.0, "royal": "臣正巡查御街交子务与平准库，今岁会子兑银尚算平稳。", "incog": "米价微涨，赵兄莫慌，户部常平仓明日便会平价粜粮。"},
			{"x": 14.0, "z": 32.0, "royal": "资政殿外已备好下月财政预算奏折，请陛下御览朱批。", "incog": "官署重地，若无公干还请在外街等候。"},
			{"x": 0.0, "z": 32.0, "royal": "亥时灯下核对各地漕运损耗，一文国帑皆系百姓膏血，不敢懈怠。", "incog": "夜深露重，公子早些归家歇息吧。"},
		]
	},
	{
		"id": "jia", "name": "贾似道", "title": "参知政事·权臣",
		"col": Color(0.54, 0.18, 0.46), "acc": Color(0.95, 0.82, 0.36),
		"sched": [
			{"x": -14.0, "z": 56.0, "royal": "陛下宽心，前线小股蒙骑不足为虑，临安歌舞升平才是太平气象。", "incog": "哟，这位公子面生得很，倒有几分贵气。"},
			{"x": 16.0, "z": 84.0, "royal": "大庆殿礼仪章程臣已悉数打点妥当，诸司官员莫敢不从。", "incog": "宫禁之内非闲人可入，公子还是去清河坊听曲更自在。"},
			{"x": -46.0, "z": -68.0, "royal": "微臣偶尔出宫体察商情……绝非流连瓦舍，请陛下明鉴！", "incog": "今夜樊楼斗蟋蟀押注百贯，赵公子要不要凑个热闹？"},
			{"x": 0.0, "z": -16.0, "royal": "夜色已深，臣刚从和宁门外巡视回府，恭送圣驾。", "incog": "御街宵禁将至，赵公子快回罢。"},
		]
	},
	{
		"id": "shi", "name": "史弥远", "title": "礼部尚书·旧臣",
		"col": Color(0.68, 0.16, 0.16), "acc": Color(0.86, 0.72, 0.36),
		"sched": [
			{"x": 0.0, "z": 84.0, "royal": "老臣参见陛下！祖宗成法行之二百余载，变法轻举恐动国本啊。", "incog": "年轻后生切莫妄议朝政，守成方能长久。"},
			{"x": 20.0, "z": 56.0, "royal": "垂拱殿诸司礼制井然，太学经义科举不可因格物奇技而偏废。", "incog": "礼法纲常乃立国之基，公子当多读圣贤书。"},
			{"x": -18.0, "z": 32.0, "royal": "臣正与中书舍人校勘旧典，若陛下欲行新政，还请三思而行。", "incog": "资政殿外清净雅致，老夫在此散步养神。"},
			{"x": 16.0, "z": 14.0, "royal": "老臣年迈精力不济，嘱托内侍照料殿宇香火，先行告退。", "incog": "夜风渐凉，老夫也要回府歇息了。"},
		]
	},
	{
		"id": "yujie", "name": "余玠", "title": "兵部尚书·蜀帅",
		"col": Color(0.28, 0.42, 0.34), "acc": Color(0.88, 0.74, 0.36),
		"sched": [
			{"x": -28.0, "z": 56.0, "royal": "陛下，臣已绘就川蜀钓鱼城等八大山城舆图，依山结寨可困蒙军十年！", "incog": "赵兄若懂山川形胜，不妨与余某共论守蜀方略！"},
			{"x": 32.0, "z": 14.0, "royal": "演武场新募工兵已熟练架设回回炮防盾与山地鹿砦。", "incog": "练兵不仅靠勇武，更靠地利与后勤粮道。"},
			{"x": 48.0, "z": -68.0, "royal": "臣来军器监催验新铸震天雷与神臂弓，川蜀前线急需补给！", "incog": "工坊炉火不息，大宋山河便有脊梁！"},
			{"x": -28.0, "z": 32.0, "royal": "西庑值房灯火犹明，臣正核算各路关隘屯田军粮。", "incog": "夜深研读兵图，只盼早日收复汉中关陇。"},
		]
	},
	{
		"id": "ding", "name": "丁大全", "title": "殿前都指挥使",
		"col": Color(0.42, 0.24, 0.20), "acc": Color(0.90, 0.72, 0.32),
		"sched": [
			{"x": 0.0, "z": -2.0, "royal": "末将率殿前司禁军拱卫和宁门，皇城内外水泄不通，请陛下安心！", "incog": "和宁门乃大内门户，闲杂人等不得擅闯！"},
			{"x": 70.0, "z": -150.0, "royal": "殿前司三万精锐正在大营演练步人甲方阵，随时听候陛下调遣！", "incog": "禁军重地，公子止步！"},
			{"x": 0.0, "z": -16.0, "royal": "臣正带队巡查十里御街治安，绝不容细作混入临安！", "incog": "御街巡防严密，百姓自可安居乐业。"},
			{"x": 0.0, "z": 14.0, "royal": "宫城夜巡换岗完毕，各殿火烛无虞，恭请圣安！", "incog": "夜间宫禁森严，请速速出示腰牌！"},
		]
	},
]

func _ready() -> void:
	road_graph = LinanMetropolisBuilder.build_road_graph()
	_setup_hd2d_environment()
	_rebuild_metropolis(true)
	_spawn_emperor_and_camera()
	_spawn_npcs()
	_init_citizens()
	_init_dynamic_props()
	_init_route_preview()
	_update_lighting()
	_update_npc_schedules()
	EventBus.time_advanced.connect(_on_time_advanced)
	EventBus.state_changed.connect(_on_state_changed)

var _cached_env: Environment

func _setup_hd2d_environment() -> void:
	world_env = WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.45, 0.58, 0.68)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.46, 0.54, 0.66)
	env.ambient_light_energy = 0.42
	env.ssao_enabled = true
	env.ssao_radius = 2.4
	env.ssao_intensity = 1.85
	env.fog_enabled = true
	env.fog_light_color = Color(0.68, 0.74, 0.72)
	env.fog_density = 0.00045
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.14
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.12
	env.adjustment_contrast = 1.05
	_cached_env = env
	world_env.environment = env
	add_child(world_env)

	sun_light = DirectionalLight3D.new()
	sun_light.rotation_degrees = Vector3(-44.0, 28.0, 0.0)
	sun_light.shadow_enabled = true
	sun_light.directional_shadow_max_distance = 620.0
	sun_light.shadow_bias = 0.04
	add_child(sun_light)

func set_env_active(active: bool) -> void:
	if world_env:
		world_env.environment = _cached_env if active else null

func _compute_build_sig() -> String:
	var prosp_tier := int(floor(GameState.city_prosperity / 15.0))
	var lv := GameState.palace_levels
	return "%d_%d_%s_%d_%d_%d_%d_%d_%d_%s_%s" % [
		prosp_tier, GameState.era, GameState.city_focus,
		lv.get("geology_hall", 1), lv.get("war_room", 1), lv.get("harem_wings", 1),
		lv.get("garden_med", 1), lv.get("foreign_hall", 0), lv.get("airship_tower", 0),
		str(GameState.current_capital == "汴京"), current_region_id
	]

var current_region_id: String = "linan"
var _city_props_root: Node3D

func switch_city_region(region_id: String) -> void:
	current_region_id = region_id
	var theme := RegionalCityTheme.get_theme(region_id)
	_rebuild_metropolis(true)
	if sun_light != null:
		sun_light.light_color = theme["sun_tint"]
	if world_env != null and world_env.environment != null:
		world_env.environment.fog_light_color = theme["fog_tint"]
	focus_city()
	EventBus.sound_requested.emit("chime")
	EventBus.toast_message.emit("🏯 圣驾巡幸【%s】· %s" % [str(theme["name"]), str(theme["subtitle"])])

func _rebuild_metropolis(force: bool = false) -> void:
	var sig := _compute_build_sig()
	if not force and sig == last_build_sig:
		return
	last_build_sig = sig

	if world_mesh_inst != null:
		world_mesh_inst.queue_free()
	for l in lantern_lights:
		l.queue_free()
	lantern_lights.clear()

	var night_f := 1.0 if GameState.time_slot >= 3 else (0.55 if GameState.time_slot == 2 else 0.0)
	world_materials = LinanMetropolisBuilder.create_materials(night_f)
	var builder := LinanMetropolisBuilder.new()
	var built := builder.build_metropolis(
		GameState.city_prosperity,
		maxi(0, GameState.era - 1),
		GameState.city_focus,
		GameState.palace_levels,
		GameState.current_capital == "汴京" or current_region_id == "bianjing",
		current_region_id
	)

	world_mesh_inst = MeshInstance3D.new()
	world_mesh_inst.mesh = built["mesh"]
	var buckets: Array = built["surface_buckets"]
	for surf_idx in buckets.size():
		world_mesh_inst.set_surface_override_material(surf_idx, world_materials[buckets[surf_idx]])
	add_child(world_mesh_inst)

	smoke_anchors.clear()
	for sp in built["smokes"]:
		smoke_anchors.append(sp)

	# 关键节点暖色宫灯/夜市点光源（节制数量，确保流畅帧率）
	for lp in [
		Vector3(0.0, 5.5, 14.0), Vector3(0.0, 7.0, 56.0), Vector3(0.0, 4.5, -26.0),
		Vector3(-24.0, 5.5, -82.0), Vector3(26.0, 5.5, -82.0), Vector3(92.0, 5.0, -68.0),
		Vector3(-124.0, 4.5, -48.0), Vector3(70.0, 5.0, -150.0)
	]:
		var light := OmniLight3D.new()
		light.position = lp
		light.light_color = Color(1.0, 0.76, 0.38)
		light.omni_range = 34.0
		light.light_energy = 2.6 if GameState.time_slot >= 2 else 0.0
		light.visible = (GameState.time_slot >= 2)
		add_child(light)
		lantern_lights.append(light)
	_spawn_palace_hd2d_props()
	_spawn_qingming_city_props()

var _palace_props_root: Node3D

func _spawn_palace_hd2d_props() -> void:
	if _palace_props_root != null and is_instance_valid(_palace_props_root):
		_palace_props_root.queue_free()
	_palace_props_root = Node3D.new()
	_palace_props_root.name = "PalaceHD2DProps"
	add_child(_palace_props_root)

	var is_b := (GameState.current_capital == "汴京")
	# 1. 御道织锦地毯（和宁门至垂拱殿中轴大道）
	var carp_tex := SongTheme.load_texture("res://assets/court3d/carpet.jpg")
	if carp_tex != null:
		var cmat := StandardMaterial3D.new()
		cmat.albedo_texture = carp_tex
		cmat.uv1_scale = Vector3(1.0, 12.0, 1.0)
		cmat.roughness = 0.85
		for seg_z in [12.0, 26.0, 42.0, 56.0]:
			var sy := LinanMetropolisBuilder.terrain_height_at(0.0, seg_z, is_b) + 0.08
			var pm := PlaneMesh.new()
			pm.size = Vector2(3.6, 13.5)
			var mi := MeshInstance3D.new()
			mi.mesh = pm
			mi.material_override = cmat
			mi.position = Vector3(0.0, sy, seg_z)
			_palace_props_root.add_child(mi)

	# 2. 6 座高清宋代古铜蟠龙三足香炉（垂拱殿/御书房/坤宁殿中轴对称陈设）
	var cen_tex := SongTheme.load_texture("res://assets/court3d/censer.png")
	if cen_tex != null:
		var ch := 3.1
		var psize := ch / float(maxi(1, cen_tex.get_height()))
		for cz in [14.0, 34.0, 54.0]:
			for cx in [-6.8, 6.8]:
				var cy := LinanMetropolisBuilder.terrain_height_at(cx, cz, is_b)
				var sp := Sprite3D.new()
				sp.texture = cen_tex
				sp.centered = true
				sp.pixel_size = psize
				sp.position = Vector3(cx, cy + ch * 0.5, cz)
				sp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
				sp.shaded = true
				sp.double_sided = true
				sp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
				sp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				_palace_props_root.add_child(sp)

	# 3. 雕花朱漆鎏金御阶栏杆（凤凰山台地阶梯两侧）
	var bal_tex := SongTheme.load_texture("res://assets/court3d/balustrade.png")
	if bal_tex != null:
		var bmat := StandardMaterial3D.new()
		bmat.albedo_texture = bal_tex
		bmat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		bmat.alpha_scissor_threshold = 0.42
		bmat.cull_mode = BaseMaterial3D.CULL_DISABLED
		var bq := QuadMesh.new()
		bq.size = Vector2(7.5, 1.8)
		for bz in [24.0, 48.0]:
			for bx in [-7.2, 7.2]:
				var by := LinanMetropolisBuilder.terrain_height_at(bx, bz, is_b)
				var bmi := MeshInstance3D.new()
				bmi.mesh = bq
				bmi.material_override = bmat
				bmi.position = Vector3(bx, by + 0.9, bz)
				_palace_props_root.add_child(bmi)

func _spawn_qingming_city_props() -> void:
	if _city_props_root != null and is_instance_valid(_city_props_root):
		_city_props_root.queue_free()
	_city_props_root = Node3D.new()
	_city_props_root.name = "QingmingCityHD2DProps"
	add_child(_city_props_root)

	var theme := RegionalCityTheme.get_theme(current_region_id)
	var signs: Array = theme.get("signs", ["sign_jiulou.png", "sign_washe.png", "sign_chafang.png"])

	# 1. 御街无缝青石板路面覆盖（z=-14..-40 与 z=-56..-106）
	var flag_tex := SongTheme.load_texture("res://assets/city_hd2d/street_flagstone.png")
	if flag_tex != null:
		var fmat := StandardMaterial3D.new()
		fmat.albedo_texture = flag_tex
		fmat.albedo_color = (theme["street_col"] as Color).lightened(0.28)
		fmat.uv1_scale = Vector3(2.2, 10.0, 1.0)
		fmat.roughness = 0.82
		for seg in [[-26.0, 26.0], [-81.0, 48.0], [-142.0, 42.0]]:
			var pm := PlaneMesh.new()
			pm.size = Vector2(9.2, float(seg[1]))
			var mi := MeshInstance3D.new()
			mi.mesh = pm
			mi.material_override = fmat
			mi.position = Vector3(0.0, 0.28, float(seg[0]))
			_city_props_root.add_child(mi)

	# 2. 沿御街与清河坊挂设 12 块高清宋代木刻金字牌匾
	var s_idx := 0
	for sz in [-20.0, -34.0, -64.0, -76.0, -90.0, -134.0]:
		for side in [-1.0, 1.0]:
			var sname := str(signs[s_idx % signs.size()])
			var stex := SongTheme.load_texture("res://assets/city_hd2d/" + sname)
			if stex != null:
				var sp := Sprite3D.new()
				sp.texture = stex
				sp.centered = true
				sp.pixel_size = 2.6 / float(maxi(1, stex.get_width()))
				sp.position = Vector3(side * 10.8, 4.35, sz)
				sp.rotation.y = (-PI * 0.5) if side > 0.0 else (PI * 0.5)
				sp.double_sided = true
				sp.shaded = false
				sp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
				sp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				_city_props_root.add_child(sp)
			s_idx += 1

	# 3. 12 面迎风宋代竖式酒旗招幌
	var ban_tex := SongTheme.load_texture("res://assets/city_hd2d/sign_banner.png")
	if ban_tex != null:
		var b_ps := 2.4 / float(maxi(1, ban_tex.get_height()))
		for bz in [-18.0, -30.0, -62.0, -74.0, -88.0, -128.0]:
			for side in [-1.0, 1.0]:
				var bsp := Sprite3D.new()
				bsp.texture = ban_tex
				bsp.centered = true
				bsp.pixel_size = b_ps
				bsp.position = Vector3(side * 8.4, 3.6, bz)
				bsp.billboard = BaseMaterial3D.BILLBOARD_FIXED_Y
				bsp.double_sided = true
				bsp.shaded = true
				bsp.alpha_cut = SpriteBase3D.ALPHA_CUT_OPAQUE_PREPASS
				bsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
				_city_props_root.add_child(bsp)

	# 4. 6 条横跨十里御街的朱红鎏金花灯串（黄昏/夜晚自发光）
	var lan_tex := SongTheme.load_texture("res://assets/city_hd2d/song_lantern_string.png")
	if lan_tex != null:
		var l_ps := 16.4 / float(maxi(1, lan_tex.get_width()))
		var is_eve := GameState.time_slot >= 2
		for lz in [-22.0, -38.0, -64.0, -80.0, -96.0, -132.0]:
			var lsp := Sprite3D.new()
			lsp.texture = lan_tex
			lsp.centered = true
			lsp.pixel_size = l_ps
			lsp.position = Vector3(0.0, 6.2, lz)
			lsp.double_sided = true
			lsp.shaded = not is_eve
			lsp.modulate = Color(1.18, 1.05, 0.88) if is_eve else Color(1.0, 0.96, 0.90)
			lsp.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			_city_props_root.add_child(lsp)

var _shadow_mat: ShaderMaterial
var _vol_char_sh: Shader
var _emp_mesh_inst: MeshInstance3D
var cit_shadow_mm: MultiMeshInstance3D

func _get_shadow_mat() -> ShaderMaterial:
	if _shadow_mat != null:
		return _shadow_mat
	var sh := Shader.new()
	sh.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;
void fragment() {
	vec2 d = (UV - vec2(0.5)) * 2.0;
	float r = length(d);
	float alpha = smoothstep(1.0, 0.12, r) * 0.48;
	ALBEDO = vec3(0.05, 0.04, 0.06);
	ALPHA = alpha;
}
"""
	_shadow_mat = ShaderMaterial.new()
	_shadow_mat.shader = sh
	return _shadow_mat

func _make_ground_shadow_disc(radius: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(radius * 2.0, radius * 1.45)
	mi.mesh = pm
	mi.material_override = _get_shadow_mat()
	mi.position = Vector3(0.0, 0.06, 0.0)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi

func _make_volumetric_char_node(tex: Texture2D, h_world: float, sway_speed: float = 2.6) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var aspect := float(maxi(1, tex.get_width())) / float(maxi(1, tex.get_height()))
	var qm := QuadMesh.new()
	qm.size = Vector2(h_world * aspect, h_world)
	mi.mesh = qm
	mi.position = Vector3(0.0, h_world * 0.5, 0.0)
	if _vol_char_sh == null:
		_vol_char_sh = load("res://shaders/hd2d_character_volume.gdshader")
	if _vol_char_sh != null:
		var sm := ShaderMaterial.new()
		sm.shader = _vol_char_sh
		sm.set_shader_parameter("char_tex", tex)
		sm.set_shader_parameter("sway_speed", sway_speed)
		mi.material_override = sm
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return mi

func _spawn_emperor_and_camera() -> void:
	emp_node = Node3D.new()
	var y0 := LinanMetropolisBuilder.terrain_height_at(emp_pos.x, emp_pos.y, GameState.current_capital == "汴京")
	emp_node.position = Vector3(emp_pos.x, y0, emp_pos.y)
	add_child(emp_node)

	emp_node.add_child(_make_ground_shadow_disc(1.35))
	_refresh_emperor_skin()

	active_prompt_label = Label3D.new()
	active_prompt_label.text = ""
	active_prompt_label.font_size = 42
	active_prompt_label.modulate = Color(1.0, 0.94, 0.56)
	active_prompt_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(active_prompt_label)

	# 锁定中轴 HD-2D 倾斜俯视镜头（禁止旋转，仅允许平移、缩放与跟随）
	camera = Camera3D.new()
	camera.fov = CAM_FOV
	camera.near = 1.0
	camera.far = 1300.0
	var attrs := CameraAttributesPractical.new()
	attrs.dof_blur_far_enabled = true
	attrs.dof_blur_far_distance = 360.0
	attrs.dof_blur_far_transition = 140.0
	camera.attributes = attrs
	add_child(camera)
	cam_focus = emp_node.position
	_apply_fixed_camera()

func _apply_fixed_camera() -> void:
	if camera == null:
		return
	var horiz := cam_dist * cos(FIXED_PITCH)
	var vert := cam_dist * sin(FIXED_PITCH)
	# 从北向南仰望凤凰山大内与十里御街（与网页版 FIXED_YAW=0.0 完全一致）
	camera.position = cam_focus + Vector3(sin(FIXED_YAW) * horiz, vert, -cos(FIXED_YAW) * horiz)
	camera.look_at(cam_focus, Vector3.UP)

var _emp_walk_mat: ShaderMaterial
var _emp_dir_row: int = 0
var _emp_walk_t: float = 0.0
var _emp_prev_pos: Vector2 = Vector2.ZERO

func _get_walk_4dir_shader() -> Shader:
	if _walk_4dir_shader == null:
		_walk_4dir_shader = load("res://shaders/hd2d_walk_4dir.gdshader") as Shader
	return _walk_4dir_shader

func _make_walk_4dir_visual(char_id: String, height_m: float, init_row: int = 0) -> Dictionary:
	var sheet_path := "res://assets/characters_hd2d/%s_pixel_sheet.png" % char_id
	var sheet_tex := SongTheme.load_texture(sheet_path)
	var walk_sh := _get_walk_4dir_shader()
	if sheet_tex == null or walk_sh == null:
		return {}
	var mi := MeshInstance3D.new()
	var qm := QuadMesh.new()
	qm.size = Vector2(height_m, height_m)
	mi.mesh = qm
	mi.position = Vector3(0.0, height_m * 0.5, 0.0)
	var smat := ShaderMaterial.new()
	smat.shader = walk_sh
	smat.set_shader_parameter("sheet_tex", sheet_tex)
	smat.set_shader_parameter("frame_col", 0.0)
	smat.set_shader_parameter("frame_row", float(init_row))
	mi.material_override = smat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	return {"mesh": mi, "mat": smat}

func _refresh_emperor_skin() -> void:
	if emp_node == null:
		return
	if _emp_mesh_inst != null and is_instance_valid(_emp_mesh_inst):
		_emp_mesh_inst.queue_free()
		_emp_mesh_inst = null
	_emp_walk_mat = null

	var key := "incognito" if GameState.is_incognito else "emperor"
	var w4 := _make_walk_4dir_visual(key, 3.85, _emp_dir_row)
	if not w4.is_empty():
		_emp_mesh_inst = w4["mesh"] as MeshInstance3D
		_emp_walk_mat = w4["mat"] as ShaderMaterial
		emp_node.add_child(_emp_mesh_inst)
		return

	var tex := PixelArtFactory.make_hd2d_character_texture(key)
	if tex != null:
		_emp_mesh_inst = _make_volumetric_char_node(tex, 3.85, 2.5)
		emp_node.add_child(_emp_mesh_inst)

func _spawn_npcs() -> void:
	var idx := 0
	for info in FAMOUS_NPCS:
		var holder := Node3D.new()
		holder.add_child(_make_ground_shadow_disc(1.22))
		var nid: String = str(info.get("id", "wen"))
		var walk_mat: ShaderMaterial = null
		var w4 := _make_walk_4dir_visual(nid, 3.70, 0)
		if not w4.is_empty():
			holder.add_child(w4["mesh"] as MeshInstance3D)
			walk_mat = w4["mat"] as ShaderMaterial
		else:
			var tex := PixelArtFactory.make_hd2d_character_texture(nid)
			if tex != null:
				holder.add_child(_make_volumetric_char_node(tex, 3.70, 2.2 + float(idx % 4) * 0.25))

		var tag := Label3D.new()
		tag.text = "%s\n[%s]" % [info["name"], info["title"]]
		tag.position = Vector3(0.0, 4.35, 0.0)
		tag.font_size = 36
		tag.modulate = Color(1.0, 0.94, 0.78)
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		holder.add_child(tag)
		add_child(holder)

		npc_nodes.append({
			"info": info,
			"node": holder,
			"walk_mat": walk_mat,
			"pos": Vector2.ZERO,
			"anchor": Vector2.ZERO,
			"patrol_path": [] as Array[Vector2],
			"pause_t": 1.0 + float(idx % 5) * 0.65,
			"dir_row": 0,
			"walk_t": 0.0,
			"speed": 4.8 + float(idx % 4) * 0.45,
			"seed": int((idx + 17) * 2654435761) & 0x7FFFFFFF,
			"interact_ref": {},
		})
		idx += 1

func _update_npc_schedules() -> void:
	interactables.clear()
	var slot := GameState.time_slot % 4
	var is_b := (GameState.current_capital == "汴京")
	for entry in npc_nodes:
		var info: Dictionary = entry["info"]
		var sc: Dictionary = info["sched"][slot]
		var ax: float = float(sc["x"])
		var az: float = float(sc["z"])
		var pr: Dictionary = LinanMetropolisBuilder.project_to_road(road_graph, ax, az)
		var sx: float = float(pr["px"]) if not pr.is_empty() else ax
		var sz: float = float(pr["pz"]) if not pr.is_empty() else az
		var y := LinanMetropolisBuilder.terrain_height_at(sx, sz, is_b)
		var pos := Vector3(sx, y, sz)
		entry["node"].position = pos
		entry["pos"] = Vector2(sx, sz)
		entry["anchor"] = Vector2(sx, sz)
		var empty_path: Array[Vector2] = []
		entry["patrol_path"] = empty_path
		entry["pause_t"] = 1.4 + float(int(entry["seed"]) % 25) * 0.12
		entry["walk_t"] = 0.0
		entry["dir_row"] = 0
		var wmat: ShaderMaterial = entry["walk_mat"] as ShaderMaterial
		if wmat != null:
			wmat.set_shader_parameter("frame_row", 0.0)
			wmat.set_shader_parameter("frame_col", 0.0)
		var iref: Dictionary = {
			"name": info["name"],
			"title": info["title"],
			"pos": pos,
			"royal": sc["royal"],
			"incog": sc["incog"],
		}
		entry["interact_ref"] = iref
		interactables.append(iref)

func _pick_npc_patrol_path(entry: Dictionary) -> Array[Vector2]:
	var anchor: Vector2 = entry["anchor"] as Vector2
	var cur: Vector2 = entry["pos"] as Vector2
	var nodes: Array = road_graph["nodes"]
	var anchor_in_palace: bool = (anchor.y >= -4.0 and absf(anchor.x) <= 44.0)
	var candidates: Array[Vector2] = []
	for nd in nodes:
		var nd_dict: Dictionary = nd as Dictionary
		var nd_area: String = str(nd_dict["area"])
		if anchor_in_palace and nd_area != "palace":
			continue
		if not anchor_in_palace and nd_area == "palace":
			continue
		var p := Vector2(float(nd_dict["x"]), float(nd_dict["z"]))
		var da := p.distance_to(anchor)
		var dc := p.distance_to(cur)
		if da <= 38.0 and dc >= 8.0:
			candidates.append(p)
	if anchor.distance_to(cur) >= 6.0:
		candidates.append(anchor)
	if candidates.is_empty():
		var fallback: Array[Vector2] = []
		return fallback
	var next_seed: int = (int(entry["seed"]) * 1664525 + 1013904223) & 0x7FFFFFFF
	entry["seed"] = next_seed
	var goal: Vector2 = candidates[next_seed % candidates.size()]
	return LinanMetropolisBuilder.find_road_path(road_graph, cur.x, cur.y, goal.x, goal.y)

func _step_famous_npcs(delta: float, is_b: bool) -> void:
	if npc_nodes.is_empty() or camera == null:
		return
	var cam_r := Vector2(camera.global_transform.basis.x.x, camera.global_transform.basis.x.z).normalized()
	var cam_f := Vector2(-camera.global_transform.basis.z.x, -camera.global_transform.basis.z.z).normalized()

	for entry in npc_nodes:
		var holder: Node3D = entry["node"] as Node3D
		if holder == null:
			continue
		var pos2: Vector2 = entry["pos"] as Vector2
		var wmat: ShaderMaterial = entry["walk_mat"] as ShaderMaterial
		var iref: Dictionary = entry["interact_ref"] as Dictionary

		# 皇帝靠近时礼貌驻足面向圣驾，方便点击与 [E] 交谈
		if pos2.distance_to(emp_pos) < 10.5:
			if wmat != null:
				entry["dir_row"] = 0
				entry["walk_t"] = 0.0
				wmat.set_shader_parameter("frame_row", 0.0)
				wmat.set_shader_parameter("frame_col", 0.0)
			continue

		var ppath: Array[Vector2] = entry["patrol_path"] as Array[Vector2]
		if ppath.is_empty():
			var pt: float = float(entry["pause_t"]) - delta
			entry["pause_t"] = pt
			if wmat != null:
				entry["walk_t"] = 0.0
				wmat.set_shader_parameter("frame_col", 0.0)
			if pt <= 0.0:
				var new_path: Array[Vector2] = _pick_npc_patrol_path(entry)
				entry["patrol_path"] = new_path
				if new_path.is_empty():
					entry["pause_t"] = 3.2
			continue

		var target: Vector2 = ppath[0]
		var diff: Vector2 = target - pos2
		var dist: float = diff.length()
		var step: float = float(entry["speed"]) * delta
		var moved := Vector2.ZERO
		if dist <= step:
			moved = diff
			pos2 = target
			ppath.remove_at(0)
			if ppath.is_empty():
				var ns: int = (int(entry["seed"]) * 1664525 + 1013904223) & 0x7FFFFFFF
				entry["seed"] = ns
				entry["pause_t"] = 2.4 + float(ns % 24) * 0.10
		else:
			moved = (diff / dist) * step
			pos2 += moved

		entry["pos"] = pos2
		entry["patrol_path"] = ppath
		var ny := LinanMetropolisBuilder.terrain_height_at(pos2.x, pos2.y, is_b)
		var pos3 := Vector3(pos2.x, ny, pos2.y)
		holder.position = pos3
		if not iref.is_empty():
			iref["pos"] = pos3

		if wmat != null and moved.length_squared() > 0.00001:
			var sx: float = moved.dot(cam_r)
			var sy: float = moved.dot(cam_f)
			var drow: int = 0
			if absf(sx) >= absf(sy):
				drow = 2 if sx > 0.0 else 3
			else:
				drow = 1 if sy > 0.0 else 0
			var wt: float = float(entry["walk_t"]) + delta * 5.2
			entry["dir_row"] = drow
			entry["walk_t"] = wt
			wmat.set_shader_parameter("frame_row", float(drow))
			wmat.set_shader_parameter("frame_col", float(int(floor(wt)) % 4))

func _init_citizens() -> void:
	var segs: Array = road_graph["segs"]
	var nodes: Array = road_graph["nodes"]
	var palace_segs: Array[int] = []
	var city_segs: Array[int] = []
	for i in segs.size():
		var sg: Dictionary = segs[i]
		var na: Dictionary = nodes[sg["a"]]
		var nb: Dictionary = nodes[sg["b"]]
		if na["area"] == "palace" and nb["area"] == "palace":
			palace_segs.append(i)
		elif sg["kind"] != "gate":
			city_segs.append(i)

	var palace_ids: Array[int] = CitizenRegistry.get_ids_for_area("palace")
	var city_ids: Array[int] = CitizenRegistry.get_ids_for_area("city")

	var rng := RandomNumberGenerator.new()
	rng.seed = 1234099
	var total_citizens := 120
	for i in total_citizens:
		var in_palace := (i < 30)
		var pool := palace_segs if in_palace else city_segs
		var seg_idx: int = pool[rng.randi() % pool.size()]
		var sg: Dictionary = segs[seg_idx]
		var forward := (rng.randf() < 0.5)
		var from_n: int = sg["a"] if forward else sg["b"]
		var to_n: int = sg["b"] if forward else sg["a"]
		var t := rng.randf()
		var lane: float = (rng.randf() - 0.5) * minf(2.2, float(sg["w"]) * 0.9)
		var cid: int = palace_ids[i % palace_ids.size()] if in_palace else city_ids[(i - 30) % city_ids.size()]
		var cinfo: Dictionary = CitizenRegistry.get_citizen(cid)
		citizens.append({
			"from": from_n, "to": to_n, "seg": seg_idx, "t": t, "lane": lane,
			"speed": 6.2 + rng.randf() * 4.8,
			"phase": rng.randf() * TAU,
			"cid": cid, "col_idx": int(cinfo["col"]), "row_idx": int(cinfo["row"]),
			"flip": 1.0 if forward else -1.0,
			"in_palace": in_palace,
			"seed": int(i * 2654435761) & 0x7FFFFFFF,
		})

	# GPU 实例化 100 种高清 HD-2D 南宋路人（单次 DrawCall + 圆柱面向 + 步行律动 + 实时投影）
	citizens_mm = MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.instance_count = total_citizens
	var quad := QuadMesh.new()
	quad.size = Vector2(2.35, 3.52)
	mm.mesh = quad
	var atlas_shader := load("res://shaders/citizen_hd2d_atlas.gdshader") as Shader
	var atlas_tex := SongTheme.load_texture(CitizenRegistry.ATLAS_PATH)
	if atlas_shader != null and atlas_tex != null:
		var smat := ShaderMaterial.new()
		smat.shader = atlas_shader
		smat.set_shader_parameter("atlas_tex", atlas_tex)
		smat.set_shader_parameter("grid_size", Vector2(10.0, 10.0))
		citizens_mm.material_override = smat
	citizens_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	citizens_mm.multimesh = mm
	for i in total_citizens:
		var c: Dictionary = citizens[i]
		mm.set_instance_custom_data(i, Color(float(c["col_idx"]), float(c["row_idx"]), float(c["phase"]), float(c["flip"])))
	add_child(citizens_mm)

	# 120 位路人脚下柔和接地阴影（1 Draw Call，消除漂浮纸片感）
	cit_shadow_mm = MultiMeshInstance3D.new()
	var smm := MultiMesh.new()
	smm.transform_format = MultiMesh.TRANSFORM_3D
	smm.instance_count = total_citizens
	var spm := PlaneMesh.new()
	spm.size = Vector2(2.0, 1.45)
	smm.mesh = spm
	cit_shadow_mm.multimesh = smm
	cit_shadow_mm.material_override = _get_shadow_mat()
	cit_shadow_mm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cit_shadow_mm)

func _init_dynamic_props() -> void:
	# 炉窑升腾白烟粒子（MultiMesh）
	smoke_mm = MultiMeshInstance3D.new()
	var sm := MultiMesh.new()
	sm.transform_format = MultiMesh.TRANSFORM_3D
	sm.instance_count = 36
	var sph := SphereMesh.new()
	sph.radius = 0.72
	sph.height = 1.44
	sm.mesh = sph
	var smat := StandardMaterial3D.new()
	smat.albedo_color = Color(0.84, 0.86, 0.88, 0.62)
	smat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smat.roughness = 0.95
	smoke_mm.material_override = smat
	smoke_mm.multimesh = sm
	add_child(smoke_mm)

	# 西湖两艘游湖画舫（南北开阔水域环行，绝不触碰苏堤）
	for i in 2:
		var boat := Node3D.new()
		var hull := MeshInstance3D.new()
		var hm := BoxMesh.new(); hm.size = Vector3(2.2, 0.8, 6.2)
		hull.mesh = hm
		var hmat := StandardMaterial3D.new(); hmat.albedo_color = Color(0.48, 0.31, 0.18)
		hull.material_override = hmat
		boat.add_child(hull)
		var cabin := MeshInstance3D.new()
		var cm := BoxMesh.new(); cm.size = Vector3(1.8, 1.3, 3.0)
		cabin.mesh = cm; cabin.position = Vector3(0.0, 0.9, 0.0)
		var cmat := StandardMaterial3D.new(); cmat.albedo_color = Color(0.68, 0.18, 0.15)
		cabin.material_override = cmat
		boat.add_child(cabin)
		add_child(boat)
		lake_boats.append(boat)

	# 时代Ⅳ空中巡航“镇海号”天工飞艇
	airship_node = Node3D.new()
	var body := MeshInstance3D.new()
	var sp := SphereMesh.new(); sp.radius = 2.6; sp.height = 14.0
	body.mesh = sp; body.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	var bmat := StandardMaterial3D.new(); bmat.albedo_color = Color(0.91, 0.85, 0.72)
	body.material_override = bmat
	airship_node.add_child(body)
	var gondola := MeshInstance3D.new()
	var gm := BoxMesh.new(); gm.size = Vector3(4.2, 1.1, 1.5)
	gondola.mesh = gm; gondola.position = Vector3(0.0, -3.1, 0.0)
	var gmat := StandardMaterial3D.new(); gmat.albedo_color = Color(0.48, 0.31, 0.18)
	gondola.material_override = gmat
	airship_node.add_child(gondola)
	add_child(airship_node)

func _init_route_preview() -> void:
	route_mesh_inst = MeshInstance3D.new()
	var rmat := StandardMaterial3D.new()
	rmat.albedo_color = Color(1.0, 0.84, 0.28)
	rmat.emission_enabled = true
	rmat.emission = Color(1.0, 0.80, 0.25)
	rmat.emission_energy_multiplier = 1.6
	rmat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	route_mesh_inst.material_override = rmat
	add_child(route_mesh_inst)

func _rebuild_route_ribbon() -> void:
	if route_mesh_inst == null:
		return
	if emp_path.is_empty():
		route_mesh_inst.mesh = null
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var is_b := (GameState.current_capital == "汴京")
	var pts: Array[Vector2] = [emp_pos]
	pts.append_array(emp_path)
	var hw := 0.55
	for i in pts.size() - 1:
		var a := pts[i]; var b := pts[i + 1]
		var d := b - a
		var length := d.length()
		if length < 0.2:
			continue
		var dir := d / length
		var perp := Vector2(-dir.y, dir.x) * hw
		var segs := maxi(1, int(ceil(length / 3.2)))
		for s in segs:
			if s % 2 == 1:
				continue
			var t0 := float(s) / float(segs)
			var t1 := minf(1.0, (float(s) + 0.72) / float(segs))
			var p0 := a + d * t0
			var p1 := a + d * t1
			var y0 := LinanMetropolisBuilder.terrain_height_at(p0.x, p0.y, is_b) + 0.42
			var y1 := LinanMetropolisBuilder.terrain_height_at(p1.x, p1.y, is_b) + 0.42
			var v0 := Vector3(p0.x - perp.x, y0, p0.y - perp.y)
			var v1 := Vector3(p0.x + perp.x, y0, p0.y + perp.y)
			var v2 := Vector3(p1.x + perp.x, y1, p1.y + perp.y)
			var v3 := Vector3(p1.x - perp.x, y1, p1.y - perp.y)
			st.add_vertex(v0); st.add_vertex(v2); st.add_vertex(v1)
			st.add_vertex(v0); st.add_vertex(v3); st.add_vertex(v2)
	route_mesh_inst.mesh = st.commit()

# ============================================================================
# 公共外部接口（供 Main.gd 切换宫城/坊区、沿路巡幸与政策引导）
# ============================================================================
func route_emperor_to(gx: float, gz: float) -> void:
	emp_path = LinanMetropolisBuilder.find_road_path(road_graph, emp_pos.x, emp_pos.y, gx, gz)
	cam_mode = "follow"
	_rebuild_route_ribbon()

func route_to_zone(zone_id: String) -> void:
	if not LinanMetropolisBuilder.ZONES.has(zone_id):
		return
	var z: Dictionary = LinanMetropolisBuilder.ZONES[zone_id]
	route_emperor_to(z["rx"], z["rz"])
	EventBus.toast_message.emit("圣驾沿御道与石桥前往【%s】" % z["name"])

func focus_palace() -> void:
	cam_mode = "follow"
	cam_dist = 148.0
	route_to_zone("funing")

func focus_city() -> void:
	cam_mode = "follow"
	cam_dist = 175.0
	route_to_zone("yujie")

func focus_panorama() -> void:
	cam_mode = "pan"
	cam_focus = Vector3(0.0, 2.0, -56.0)
	cam_dist = 385.0
	_apply_fixed_camera()

func teleport_district(pos: Vector3, label: String) -> void:
	route_emperor_to(pos.x, pos.z)
	EventBus.toast_message.emit("圣驾正沿道路巡幸【%s】" % label)

func set_policy_guidance(pol: String) -> void:
	GameState.city_focus = pol
	GameState.city_prosperity = minf(100.0, GameState.city_prosperity + 6.0)
	var names := {"trade": "重商海贸（清河坊与船坞扩张）", "industry": "重工强军（军器监高炉扩张）", "culture": "重文休养（西湖太学兴盛）"}
	EventBus.toast_message.emit("临安国策引导至：%s，繁荣度升至 %.0f%%！" % [names.get(pol, pol), GameState.city_prosperity])
	EventBus.state_changed.emit()

# ============================================================================
# 昼夜四时段光影 & 状态响应
# ============================================================================
func _update_lighting() -> void:
	if sun_light == null:
		return
	var slot := GameState.time_slot % 4
	var sun_cols: Array[Color] = [Color(1.0, 0.90, 0.72), Color(1.0, 0.94, 0.80), Color(0.98, 0.62, 0.36), Color(0.30, 0.40, 0.68)]
	var sun_e: Array[float] = [1.05, 1.22, 0.92, 0.34]
	var bg_cols: Array[Color] = [Color(0.46, 0.56, 0.64), Color(0.50, 0.64, 0.74), Color(0.50, 0.32, 0.24), Color(0.06, 0.09, 0.16)]
	sun_light.light_color = sun_cols[slot]
	sun_light.light_energy = sun_e[slot]
	if world_env and world_env.environment:
		world_env.environment.background_color = bg_cols[slot]
		world_env.environment.fog_light_color = bg_cols[slot]
	var night_f := 1.0 if slot == 3 else (0.55 if slot == 2 else 0.0)
	if world_materials.size() > LinanMetropolisBuilder.BUCKET_GLOW:
		var gm: Material = world_materials[LinanMetropolisBuilder.BUCKET_GLOW]
		if gm is ShaderMaterial:
			(gm as ShaderMaterial).set_shader_parameter("night_factor", night_f)
	for l in lantern_lights:
		l.visible = (slot >= 2)
		l.light_energy = 3.2 if slot == 3 else 1.8

func _on_time_advanced(_y: int, _m: int, _s: int) -> void:
	_update_lighting()
	_update_npc_schedules()
	_rebuild_metropolis()

func _on_state_changed() -> void:
	_refresh_emperor_skin()
	_rebuild_metropolis()

# ============================================================================
# 镜头交互（45° 等轴左键平移 + 滚轮缩放 + 点击路面沿路寻路，绝不旋转视角）
# ============================================================================
func _unhandled_input(event: InputEvent) -> void:
	if not visible or camera == null:
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			cam_dist = clampf(cam_dist * 0.90, DIST_MIN, DIST_MAX)
			_apply_fixed_camera()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			cam_dist = clampf(cam_dist * 1.11, DIST_MIN, DIST_MAX)
			_apply_fixed_camera()
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				is_dragging = true
				drag_moved = false
				drag_start = event.position
			else:
				if is_dragging and not drag_moved:
					_handle_ground_click(event.position)
				is_dragging = false
	elif event is InputEventMouseMotion and is_dragging:
		var delta: Vector2 = event.relative
		if (event.position - drag_start).length() > 6.0:
			drag_moved = true
			cam_mode = "pan"
			var pan_scale := cam_dist * 0.00095
			var right_xz := Vector2(camera.global_transform.basis.x.x, camera.global_transform.basis.x.z).normalized()
			var fwd_xz := Vector2(-camera.global_transform.basis.z.x, -camera.global_transform.basis.z.z).normalized()
			var move_xz := -right_xz * (delta.x * pan_scale) + fwd_xz * (delta.y * pan_scale * 1.45)
			cam_focus.x = clampf(cam_focus.x + move_xz.x, -190.0, 150.0)
			cam_focus.z = clampf(cam_focus.z + move_xz.y, -195.0, 118.0)
			_apply_fixed_camera()
	elif event is InputEventKey and event.pressed and event.keycode == KEY_E:
		var near := _find_nearest_interactable()
		if not near.is_empty():
			var txt: String = near["incog"] if GameState.is_incognito else near["royal"]
			EventBus.dialogue_requested.emit(near["name"], near["title"], txt, [])

func _handle_ground_click(screen_pos: Vector2) -> void:
	var orig := camera.project_ray_origin(screen_pos)
	var dir := camera.project_ray_normal(screen_pos)
	if absf(dir.y) < 1e-4:
		return
	var t := (0.4 - orig.y) / dir.y
	if t <= 0.0:
		return
	var hit := orig + dir * t
	# 直接点击任意历史人物（半径 6.5 内）即可弹出双人立绘对话页面！
	for item in interactables:
		var ipos: Vector3 = item["pos"]
		if Vector2(hit.x - ipos.x, hit.z - ipos.z).length() <= 6.5:
			var txt: String = item["incog"] if GameState.is_incognito else item["royal"]
			EventBus.dialogue_requested.emit(item["name"], item["title"], txt, [])
			route_emperor_to(ipos.x, ipos.z)
			return
	route_emperor_to(hit.x, hit.z)

# ============================================================================
# 主循环：皇帝严格沿路移动 + 120 市民沿路漫步 + 烟柱/画舫/飞艇动态演出
# ============================================================================
func _physics_process(delta: float) -> void:
	if not visible or emp_node == null:
		return
	anim_time += delta
	var is_b := (GameState.current_capital == "汴京")

	# 1. WASD 手动沿路行走（与 45° 等轴镜头屏幕方向完全对齐，严格校验 is_walkable_road！）
	var screen_inp := Vector2.ZERO
	if Input.is_action_pressed("move_up") or Input.is_key_pressed(KEY_W): screen_inp.y += 1.0
	if Input.is_action_pressed("move_down") or Input.is_key_pressed(KEY_S): screen_inp.y -= 1.0
	if Input.is_action_pressed("move_left") or Input.is_key_pressed(KEY_A): screen_inp.x -= 1.0
	if Input.is_action_pressed("move_right") or Input.is_key_pressed(KEY_D): screen_inp.x += 1.0

	emp_moving = false
	if screen_inp.length_squared() > 0.01:
		var right_xz := Vector2(camera.global_transform.basis.x.x, camera.global_transform.basis.x.z).normalized()
		var fwd_xz := Vector2(-camera.global_transform.basis.z.x, -camera.global_transform.basis.z.z).normalized()
		var inp := (right_xz * screen_inp.x + fwd_xz * screen_inp.y).normalized() * EMP_SPEED * delta
		emp_path.clear()
		if route_mesh_inst.mesh != null:
			route_mesh_inst.mesh = null
		cam_mode = "follow"
		var nx := emp_pos.x + inp.x
		var nz := emp_pos.y + inp.y
		if LinanMetropolisBuilder.is_walkable_road(road_graph, nx, nz):
			emp_pos = Vector2(nx, nz)
			emp_moving = true
		elif LinanMetropolisBuilder.is_walkable_road(road_graph, nx, emp_pos.y):
			emp_pos.x = nx
			emp_moving = true
		elif LinanMetropolisBuilder.is_walkable_road(road_graph, emp_pos.x, nz):
			emp_pos.y = nz
			emp_moving = true
	elif not emp_path.is_empty():
		var target := emp_path[0]
		var diff := target - emp_pos
		var dist := diff.length()
		var step := EMP_SPEED * delta
		if dist <= step:
			emp_pos = target
			emp_path.remove_at(0)
			_rebuild_route_ribbon()
		else:
			emp_pos += diff / dist * step
			emp_yaw = atan2(diff.x, diff.y)
		emp_moving = true

	var emp_y := LinanMetropolisBuilder.terrain_height_at(emp_pos.x, emp_pos.y, is_b)
	var dmove := emp_pos - _emp_prev_pos
	_emp_prev_pos = emp_pos
	if _emp_walk_mat != null and camera != null:
		if emp_moving and dmove.length_squared() > 0.0001:
			var cam_r := Vector2(camera.global_transform.basis.x.x, camera.global_transform.basis.x.z).normalized()
			var cam_f := Vector2(-camera.global_transform.basis.z.x, -camera.global_transform.basis.z.z).normalized()
			var sx := dmove.dot(cam_r)
			var sy := dmove.dot(cam_f)
			if absf(sx) >= absf(sy):
				_emp_dir_row = 2 if sx > 0.0 else 3
			else:
				_emp_dir_row = 1 if sy > 0.0 else 0
			_emp_walk_t += delta * 6.5
			_emp_walk_mat.set_shader_parameter("frame_row", float(_emp_dir_row))
			_emp_walk_mat.set_shader_parameter("frame_col", float(int(floor(_emp_walk_t)) % 4))
		else:
			_emp_walk_t = 0.0
			_emp_walk_mat.set_shader_parameter("frame_col", 0.0)
	emp_node.position = Vector3(emp_pos.x, emp_y, emp_pos.y)
	if cam_mode == "follow":
		cam_focus = cam_focus.lerp(emp_node.position + Vector3(0.0, 2.0, 0.0), minf(1.0, delta * 7.5))
		_apply_fixed_camera()

	# 2. 11 位核心命名大臣/名流沿所属区域路网小范围漫步 + 四方向行走动画
	_step_famous_npcs(delta, is_b)

	# 3. 120 名市民严格沿 ROAD_SEGS 边对边移动（绝不跨墙跨河！）
	_step_citizens(delta, is_b)

	# 3. 炉窑烟柱、西湖画舫、天工飞艇动画
	_step_dynamic_props()

	# 4. NPC 交互提示
	var near := _find_nearest_interactable()
	if not near.is_empty():
		active_prompt_label.text = "[E] 与 %s 交谈" % near["name"]
		active_prompt_label.position = near["pos"] + Vector3(0.0, 5.2, 0.0)
	else:
		active_prompt_label.text = ""

func _step_citizens(delta: float, is_b: bool) -> void:
	if citizens_mm == null:
		return
	var nodes: Array = road_graph["nodes"]
	var segs: Array = road_graph["segs"]
	var adj: Array = road_graph["adj"]
	var mm := citizens_mm.multimesh
	var smm: MultiMesh = cit_shadow_mm.multimesh if cit_shadow_mm != null else null
	var vis_cnt := mini(citizens.size(), maxi(30, int(float(citizens.size()) * (0.28 + GameState.city_prosperity / 115.0))))
	for i in citizens.size():
		var c: Dictionary = citizens[i]
		if i >= vis_cnt:
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -100, 0)))
			if smm != null:
				smm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ZERO), Vector3(0, -100, 0)))
			continue
		var na: Dictionary = nodes[c["from"]]
		var nb: Dictionary = nodes[c["to"]]
		var dx: float = nb["x"] - na["x"]
		var dz: float = nb["z"] - na["z"]
		var length := maxf(1.0, sqrt(dx * dx + dz * dz))
		c["t"] += (c["speed"] * delta) / length
		if c["t"] >= 1.0:
			var cur: int = c["to"]
			var prev: int = c["from"]
			var choices: Array[Dictionary] = []
			var fallback: Array[Dictionary] = []
			for e in adj[cur]:
				var dst: Dictionary = nodes[e["to"]]
				var allowed: bool = (dst["area"] == "palace") if c["in_palace"] else (dst["area"] != "palace" and dst["id"] != "camp_in")
				if not allowed:
					continue
				fallback.append(e)
				if e["to"] != prev:
					choices.append(e)
			var pool := choices if not choices.is_empty() else fallback
			if not pool.is_empty():
				c["seed"] = (int(c["seed"]) * 1664525 + 1013904223) & 0x7FFFFFFF
				var pick: Dictionary = pool[c["seed"] % pool.size()]
				c["from"] = cur
				c["to"] = pick["to"]
				c["seg"] = pick["seg"]
				c["t"] = 0.0
				var sg_new: Dictionary = segs[c["seg"]]
				c["lane"] = clampf(c["lane"], -sg_new["w"] * 0.48, sg_new["w"] * 0.48)
			else:
				c["from"] = cur
				c["to"] = prev
				c["t"] = 0.0
		var a2: Dictionary = nodes[c["from"]]
		var b2: Dictionary = nodes[c["to"]]
		var dx2: float = b2["x"] - a2["x"]
		var dz2: float = b2["z"] - a2["z"]
		var l2 := maxf(1.0, sqrt(dx2 * dx2 + dz2 * dz2))
		var nx := -dz2 / l2; var nz := dx2 / l2
		var sg: Dictionary = segs[c["seg"]]
		var eff_lane: float = c["lane"] * (0.45 if sg["kind"] == "bridge" else 1.0)
		var cx: float = a2["x"] + dx2 * c["t"] + nx * eff_lane
		var cz: float = a2["z"] + dz2 * c["t"] + nz * eff_lane
		var cy: float = LinanMetropolisBuilder.terrain_height_at(cx, cz, is_b)
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(cx, cy, cz)))
		if smm != null:
			smm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(cx, cy + 0.05, cz)))

func _step_dynamic_props() -> void:
	if smoke_mm != null and not smoke_anchors.is_empty():
		var mm := smoke_mm.multimesh
		for i in mm.instance_count:
			var anchor := smoke_anchors[i % smoke_anchors.size()]
			var life := fmod(anim_time * 0.35 + float(i) * 0.21, 1.0)
			var pos := anchor + Vector3(sin(anim_time + float(i)) * 0.8 + life * 2.4, life * 11.5, cos(anim_time * 0.7 + float(i)) * 0.6)
			var sc := 0.5 + life * 2.2
			mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * sc), pos))

	if lake_boats.size() >= 2:
		# 北湖水域画舫（严格避开 z=-48 苏堤）
		var a0 := anim_time * 0.18
		lake_boats[0].position = Vector3(-135.0 + cos(a0) * 24.0, 0.45, -88.0 + sin(a0) * 18.0)
		lake_boats[0].rotation.y = -a0
		# 南湖水域画舫
		var a1 := -anim_time * 0.15 + 1.4
		lake_boats[1].position = Vector3(-130.0 + cos(a1) * 18.0, 0.45, 16.0 + sin(a1) * 16.0)
		lake_boats[1].rotation.y = -a1 + PI

	if airship_node != null:
		var show_air := (GameState.era >= 4 or GameState.city_prosperity >= 85.0 or int(GameState.palace_levels.get("airship_tower", 0)) >= 3)
		airship_node.visible = show_air
		if show_air:
			var ang := anim_time * 0.12
			airship_node.position = Vector3(cos(ang) * 95.0, 34.0 + sin(anim_time * 0.8) * 1.8, -56.0 + sin(ang) * 75.0)
			airship_node.rotation.y = -ang + PI * 0.5

func _find_nearest_interactable() -> Dictionary:
	var best: Dictionary = {}
	var best_d := 8.5
	for item in interactables:
		var d := emp_node.position.distance_to(item["pos"])
		if d < best_d:
			best_d = d
			best = item
	return best
