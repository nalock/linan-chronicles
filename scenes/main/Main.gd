extends Node
## 主场景控制器：整合 HD-2D 凤凰山皇宫、临安都城六坊、3D 欧亚非世界大舆图、早朝内政与六角格战棋

var palace_scene: Node3D
var city_scene: Node3D
var world_map: Node2D
var hex_battle: Control
var hud_layer: CanvasLayer
var top_label: Label
var dialog_panel: PanelContainer
var dialog_text: Label
var court_panel: PanelContainer
var court_info: RichTextLabel
var city_toolbar: HBoxContainer
var battle_toolbar: HBoxContainer
var world_toolbar: HBoxContainer

func _ready() -> void:
	palace_scene = load("res://scenes/palace/PalaceLinan.gd").new()
	add_child(palace_scene)

	city_scene = load("res://scenes/city/CityLinan.gd").new()
	city_scene.visible = false
	add_child(city_scene)

	world_map = load("res://scenes/world_map/WorldMapHex.gd").new()
	world_map.visible = false
	add_child(world_map)

	hud_layer = CanvasLayer.new()
	add_child(hud_layer)
	_build_hud()

	EventBus.state_changed.connect(_refresh_top_bar)
	EventBus.dialogue_requested.connect(_show_dialogue)
	EventBus.toast_message.connect(func(msg): top_label.text = "%s  |  ★ %s" % [GameState.get_date_string(), msg])
	_refresh_top_bar()

func _build_hud() -> void:
	var top_bar := PanelContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 48
	var hbox := HBoxContainer.new()
	top_bar.add_child(hbox)

	top_label = Label.new()
	top_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hbox.add_child(top_label)

	_add_btn(hbox, "推进时段", func(): GameState.advance_time())
	_add_btn(hbox, "龙袍/微服换装", func():
		GameState.is_incognito = not GameState.is_incognito
		EventBus.toast_message.emit("已切换为：" + ("微服便服（赵公子）" if GameState.is_incognito else "大宋明黄龙袍"))
		EventBus.state_changed.emit()
	)
	_add_btn(hbox, "凤凰山皇宫", func(): _switch_mode("palace"))
	_add_btn(hbox, "临安都城(6坊)", func(): _switch_mode("city"))
	_add_btn(hbox, "早朝·科技·后宫", func(): _toggle_court_panel())
	_add_btn(hbox, "HD-2D 世界舆图", func(): _switch_mode("world"))
	_add_btn(hbox, "六角格战棋", func(): _switch_mode("battle"))
	hud_layer.add_child(top_bar)

	# 临安都城专属六坊移驾与政策引导底栏
	city_toolbar = HBoxContainer.new()
	city_toolbar.position = Vector2(16, 676)
	city_toolbar.visible = false
	_add_btn(city_toolbar, "十里御街", func(): city_scene.teleport_district(Vector3(0, 1.2, 14), "十里御街"))
	_add_btn(city_toolbar, "清河坊夜市", func(): city_scene.teleport_district(Vector3(2, 1.2, -11), "清河坊夜市与樊楼"))
	_add_btn(city_toolbar, "西湖太学", func(): city_scene.teleport_district(Vector3(-16, 1.2, -2), "西湖断桥与太学"))
	_add_btn(city_toolbar, "军器监", func(): city_scene.teleport_district(Vector3(17, 1.2, -11), "军器监与天工坊"))
	_add_btn(city_toolbar, "钱塘船坞", func(): city_scene.teleport_district(Vector3(17, 1.2, 7), "钱塘码头与皇家船坞"))
	_add_btn(city_toolbar, "禁军大营", func(): city_scene.teleport_district(Vector3(16, 1.2, 20), "殿前司禁军大营"))
	_add_btn(city_toolbar, "引导·重商", func(): city_scene.set_policy_guidance("trade"))
	_add_btn(city_toolbar, "引导·重工", func(): city_scene.set_policy_guidance("industry"))
	_add_btn(city_toolbar, "引导·重文", func(): city_scene.set_policy_guidance("culture"))
	hud_layer.add_child(city_toolbar)

	world_toolbar = HBoxContainer.new()
	world_toolbar.position = Vector2(20, 676)
	world_toolbar.visible = false
	_add_btn(world_toolbar, "左键平移 / 滚轮缩放 / 点击任意六角格或名城", func(): world_map.explore_all_nearby())
	_add_btn(world_toolbar, "切换山川地标", func(): world_map.toggle_fog())
	hud_layer.add_child(world_toolbar)

	hex_battle = load("res://scenes/hex_battle/HexBattle.gd").new()
	hex_battle.position = Vector2(120, 65)
	hex_battle.visible = false
	hud_layer.add_child(hex_battle)

	battle_toolbar = HBoxContainer.new()
	battle_toolbar.position = Vector2(120, 640)
	battle_toolbar.visible = false
	_add_btn(battle_toolbar, "发动军势技《孟珙·机动救火》", func(): hex_battle.use_co_power())
	_add_btn(battle_toolbar, "结束本回合（敌军行动）", func(): hex_battle.end_player_turn())
	_add_btn(battle_toolbar, "重置示范战役", func(): hex_battle.setup_xiangyang_campaign())
	hud_layer.add_child(battle_toolbar)

	court_panel = PanelContainer.new()
	court_panel.position = Vector2(180, 72)
	court_panel.size = Vector2(920, 560)
	court_panel.visible = false
	var cv := VBoxContainer.new()
	court_panel.add_child(cv)
	court_info = RichTextLabel.new()
	court_info.size_flags_vertical = Control.SIZE_EXPAND_FILL
	court_info.bbcode_enabled = true
	cv.add_child(court_info)
	var btn_row := HBoxContainer.new()
	_add_btn(btn_row, "紧急增发会子(+600银/-信用)", func(): GameState.issue_huizi_emergency(); _refresh_court_info())
	_add_btn(btn_row, "扩建天工格物阁(-300银/-40木)", func(): GameState.upgrade_palace_wing("geology_hall", 300, 40); _refresh_court_info())
	_add_btn(btn_row, "微服查案清除贪腐(-5%贪腐)", func():
		GameState.corruption = max(0.02, GameState.corruption - 0.05)
		GameState.silver += 220
		GameState.city_prosperity = minf(100.0, GameState.city_prosperity + 8.0)
		EventBus.toast_message.emit("宋慈查办贪官抄家 +220 银，临安繁荣度提升！")
		EventBus.state_changed.emit()
		_refresh_court_info()
	)
	_add_btn(btn_row, "关闭面板", func(): court_panel.visible = false)
	cv.add_child(btn_row)
	hud_layer.add_child(court_panel)

	dialog_panel = PanelContainer.new()
	dialog_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	dialog_panel.offset_top = -140
	dialog_panel.visible = false
	var dv := VBoxContainer.new()
	dialog_panel.add_child(dv)
	dialog_text = Label.new()
	dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(dialog_text)
	_add_btn(dv, "知道了", func(): dialog_panel.visible = false)
	hud_layer.add_child(dialog_panel)

func _add_btn(parent: Node, label: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = label
	b.pressed.connect(cb)
	parent.add_child(b)

func _refresh_top_bar() -> void:
	top_label.text = "%s | 实银:%d | 会子信用:%d | 临安繁荣:%.0f%% | 煤:%d 铁:%d 粮:%d" % [
		GameState.get_date_string(), GameState.silver, GameState.huizi_credit,
		GameState.city_prosperity, GameState.resources["coal"], GameState.resources["iron"], GameState.resources["food"]
	]

func _toggle_court_panel() -> void:
	court_panel.visible = not court_panel.visible
	if court_panel.visible:
		_refresh_court_info()

func _refresh_court_info() -> void:
	var s := "[b]=== 大宋早朝 · 内政、经济、科技与后宫总览 ===[/b]\n"
	s += "皇帝：%s | 装束：%s | 威望:%d 政务:%d 武略:%d 才艺:%d 健康:%d\n" % [
		GameState.emperor_name, ("微服便服" if GameState.is_incognito else "龙袍御驾"),
		GameState.stats["prestige"], GameState.stats["admin"], GameState.stats["martial"],
		GameState.stats["arts"], GameState.stats["health"]
	]
	s += "经济：实银 %d | 会子信用 %d/100 | 税率 %.0f%% | 隐藏贪腐 %.0f%% | 临安自主繁荣度 %.1f%%\n" % [
		GameState.silver, GameState.huizi_credit, GameState.tax_rate * 100, GameState.corruption * 100, GameState.city_prosperity
	]
	s += "科研点：%d | 策略点：%d | 天工格物阁 Lv.%d\n\n[b]后宫六院：[/b]\n" % [
		GameState.science_points, GameState.policy_points, GameState.palace_levels["geology_hall"]
	]
	for k in GameState.harem:
		var h = GameState.harem[k]
		s += "• %s（%s · %s）好感:%d — %s\n" % [h["name"], h["rank"], h["palace"], h["favor"], h["buff"]]
	court_info.text = s

func _switch_mode(mode: String) -> void:
	palace_scene.visible = (mode == "palace")
	city_scene.visible = (mode == "city")
	world_map.visible = (mode == "world")
	hex_battle.visible = (mode == "battle")
	city_toolbar.visible = (mode == "city")
	world_toolbar.visible = (mode == "world")
	battle_toolbar.visible = (mode == "battle")
	if world_map and world_map.camera:
		world_map.camera.enabled = (mode == "world")
	if mode == "palace" and palace_scene.camera:
		palace_scene.camera.current = true
	elif mode == "city" and city_scene.camera:
		city_scene.camera.current = true
	elif mode == "world" and world_map.camera:
		world_map.camera.make_current()

func _show_dialogue(speaker: String, title: String, text: String, _choices: Array) -> void:
	dialog_text.text = "【%s · %s】：\n%s" % [speaker, title, text]
	dialog_panel.visible = true
