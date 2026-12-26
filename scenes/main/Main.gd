extends Node
## 《临安风云：山河与沧溟》总控主场景
## 完整整合：
## - 5 倍扩容无缝临安皇城与二十坊（PalaceLinan）
## - 3D 欧亚非 78 城陆海空战略战棋大舆图（WorldMapHex）
## - 襄阳六角格战术示范战棋（HexBattle）
## - 朝堂早朝/奏折/皇城司（CourtPanel）、双树科技国策（TechPolicyPanel）、户部经济与北方复兴（EconomyPanel）
## - 后宫六院与皇子立储（HaremPanel）、城池征兵外交（CityManagePanel）、主菜单/3槽位存档（MainMenuOverlay）、像素立绘对话与宋韵配乐

var palace_scene: Node3D
var world_map: Node3D
var hex_battle: Control
var hud_layer: CanvasLayer
var top_label: Label
var dialog_panel: PanelContainer
var dialog_portrait: TextureRect
var dialog_text: Label

var tech_panel: PanelContainer
var economy_panel: PanelContainer
var court_panel: PanelContainer
var harem_panel: PanelContainer
var city_manage_panel: PanelContainer
var main_menu: ColorRect

var city_toolbar: HBoxContainer
var battle_toolbar: HBoxContainer
var world_toolbar: HBoxContainer
var current_mode: String = "palace"

func _ready() -> void:
	palace_scene = load("res://scenes/palace/PalaceLinan.gd").new()
	add_child(palace_scene)

	world_map = load("res://scenes/world_map/WorldMapHex.gd").new()
	world_map.visible = false
	add_child(world_map)

	hud_layer = CanvasLayer.new()
	add_child(hud_layer)
	_build_hud()
	_build_modals()

	EventBus.state_changed.connect(_refresh_top_bar)
	EventBus.dialogue_requested.connect(_show_dialogue)
	EventBus.modal_requested.connect(_on_modal_requested)
	EventBus.toast_message.connect(func(msg: String): top_label.text = "%s  |  ★ %s" % [GameState.get_date_string(), msg])
	_refresh_top_bar()
	AudioManager.set_bgm_mode("palace")

func _build_hud() -> void:
	var top_bar := PanelContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 66
	var top_vb := VBoxContainer.new()
	top_vb.add_theme_constant_override("separation", 2)
	top_bar.add_child(top_vb)

	top_label = Label.new()
	top_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_label.clip_text = true
	top_vb.add_child(top_label)

	var hbox := HBoxContainer.new()
	top_vb.add_child(hbox)

	_add_btn(hbox, "推进时段", func(): GameState.advance_time())
	_add_btn(hbox, "龙袍/微服", func():
		GameState.is_incognito = not GameState.is_incognito
		EventBus.sound_requested.emit("click")
		EventBus.toast_message.emit("已切换为：" + ("微服便服（赵公子）" if GameState.is_incognito else "大宋明黄龙袍"))
		EventBus.state_changed.emit()
	)
	_add_btn(hbox, "皇宫", func(): _switch_mode("palace"))
	_add_btn(hbox, "二十坊", func(): _switch_mode("city"))
	_add_btn(hbox, "鸟瞰", func(): _switch_mode("panorama"))
	_add_btn(hbox, "世界战棋", func(): _switch_mode("world"))
	_add_btn(hbox, "襄阳战术", func(): _switch_mode("battle"))
	_add_btn(hbox, "朝堂奏折", func(): _toggle_modal(court_panel))
	_add_btn(hbox, "双树科技", func(): _toggle_modal(tech_panel))
	_add_btn(hbox, "户部经济", func(): _toggle_modal(economy_panel))
	_add_btn(hbox, "后宫立储", func(): _toggle_modal(harem_panel))
	_add_btn(hbox, "菜单/存档", func(): _close_all_modals(); main_menu.open_menu(true))
	hud_layer.add_child(top_bar)

	# 临安二十坊沿路巡幸与政策引导底栏
	city_toolbar = HBoxContainer.new()
	city_toolbar.position = Vector2(16, 676)
	city_toolbar.visible = true
	_add_btn(city_toolbar, "大庆殿", func(): palace_scene.route_to_zone("daqing"))
	_add_btn(city_toolbar, "和宁门", func(): palace_scene.route_to_zone("hening"))
	_add_btn(city_toolbar, "十里御街", func(): palace_scene.route_to_zone("yujie"))
	_add_btn(city_toolbar, "清河坊·樊楼", func(): palace_scene.route_to_zone("qinghe"))
	_add_btn(city_toolbar, "西湖断桥", func(): palace_scene.route_to_zone("westlake"))
	_add_btn(city_toolbar, "军器监高炉", func(): palace_scene.route_to_zone("arsenal"))
	_add_btn(city_toolbar, "钱塘船坞", func(): palace_scene.route_to_zone("shipyard"))
	_add_btn(city_toolbar, "禁军大营", func(): palace_scene.route_to_zone("camp"))
	_add_btn(city_toolbar, "引导·重商", func(): palace_scene.set_policy_guidance("trade"))
	_add_btn(city_toolbar, "引导·重工", func(): palace_scene.set_policy_guidance("industry"))
	_add_btn(city_toolbar, "引导·重文", func(): palace_scene.set_policy_guidance("culture"))
	hud_layer.add_child(city_toolbar)

	# 世界大舆图战略战棋工具栏
	world_toolbar = HBoxContainer.new()
	world_toolbar.position = Vector2(16, 676)
	world_toolbar.visible = false
	_add_btn(world_toolbar, "🗓️ 结束战略回合", func(): world_map.end_strategic_turn())
	_add_btn(world_toolbar, "➕ 放大", func(): world_map.zoom_in())
	_add_btn(world_toolbar, "➖ 缩小", func(): world_map.zoom_out())
	_add_btn(world_toolbar, "📍 临安", func(): world_map.focus_linan())
	_add_btn(world_toolbar, "🌍 全图", func(): world_map.focus_world_overview())
	_add_btn(world_toolbar, "☀️ 昼夜(L)", func(): world_map.cycle_lighting())
	_add_btn(world_toolbar, "🗺️ 地标", func(): world_map.toggle_fog())
	_add_btn(world_toolbar, "📖 指引", func(): world_map.explore_all_nearby())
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

	# 带 32x32 宋韵像素立绘的底部对话框
	dialog_panel = PanelContainer.new()
	dialog_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	dialog_panel.offset_top = -150
	dialog_panel.visible = false
	var dh := HBoxContainer.new()
	dialog_panel.add_child(dh)
	dialog_portrait = TextureRect.new()
	dialog_portrait.custom_minimum_size = Vector2(96, 96)
	dialog_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dialog_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	dh.add_child(dialog_portrait)
	var dv := VBoxContainer.new()
	dv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dh.add_child(dv)
	dialog_text = Label.new()
	dialog_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	dv.add_child(dialog_text)
	_add_btn(dv, "知道了", func(): dialog_panel.visible = false)
	hud_layer.add_child(dialog_panel)

func _build_modals() -> void:
	tech_panel = load("res://scenes/ui/TechPolicyPanel.gd").new()
	hud_layer.add_child(tech_panel)

	economy_panel = load("res://scenes/ui/EconomyPanel.gd").new()
	hud_layer.add_child(economy_panel)

	court_panel = load("res://scenes/ui/CourtPanel.gd").new()
	hud_layer.add_child(court_panel)

	harem_panel = load("res://scenes/ui/HaremPanel.gd").new()
	hud_layer.add_child(harem_panel)

	city_manage_panel = load("res://scenes/ui/CityManagePanel.gd").new()
	hud_layer.add_child(city_manage_panel)

	main_menu = load("res://scenes/ui/MainMenuOverlay.gd").new()
	main_menu.game_loaded.connect(func():
		world_map._load_data()
		world_map._build_all_3d_units()
		_refresh_top_bar()
	)
	hud_layer.add_child(main_menu)
	main_menu.open_menu(false)

func _add_btn(parent: Node, label: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = label
	b.pressed.connect(func():
		EventBus.sound_requested.emit("click")
		cb.call()
	)
	parent.add_child(b)

func _close_all_modals() -> void:
	tech_panel.visible = false
	economy_panel.visible = false
	court_panel.visible = false
	harem_panel.visible = false
	city_manage_panel.visible = false

func _toggle_modal(target: PanelContainer) -> void:
	var was_vis := target.visible
	_close_all_modals()
	if not was_vis:
		target.visible = true
		if target.has_method("refresh"):
			target.refresh()

func _on_modal_requested(modal_name: String, payload: Dictionary) -> void:
	_close_all_modals()
	if modal_name == "city_manage":
		city_manage_panel.open_for_city(payload, world_map)

func _refresh_top_bar() -> void:
	top_label.text = "%s | %s | 银:%d 会子:%d 繁荣:%.0f%% 科研:%d 策略:%d" % [
		GameState.get_date_string(), GameState.get_era_name(),
		GameState.silver, GameState.huizi_credit, GameState.city_prosperity,
		GameState.science_points, GameState.policy_points
	]

func _switch_mode(mode: String) -> void:
	current_mode = mode
	_close_all_modals()
	var in_linan := (mode == "palace" or mode == "city" or mode == "panorama")
	palace_scene.visible = in_linan
	world_map.visible = (mode == "world")
	hex_battle.visible = (mode == "battle")
	palace_scene.set_env_active(in_linan)
	world_map.set_env_active(mode == "world")
	city_toolbar.visible = in_linan
	world_toolbar.visible = (mode == "world")
	battle_toolbar.visible = (mode == "battle")
	if in_linan and palace_scene.camera:
		palace_scene.camera.current = true
		if mode == "palace":
			palace_scene.focus_palace()
			AudioManager.set_bgm_mode("palace")
		elif mode == "city":
			palace_scene.focus_city()
			AudioManager.set_bgm_mode("city")
		elif mode == "panorama":
			palace_scene.focus_panorama()
			AudioManager.set_bgm_mode("city")
	elif mode == "world" and world_map.camera:
		world_map.camera.current = true
		world_map._update_camera()
		AudioManager.set_bgm_mode("world")
	elif mode == "battle":
		AudioManager.set_bgm_mode("battle")

func _portrait_key_for_speaker(speaker: String) -> String:
	if "孟珙" in speaker: return "meng"
	if "秦九韶" in speaker: return "qin"
	if "文天祥" in speaker: return "wen"
	if "谢" in speaker: return "xie"
	if "柳如眉" in speaker: return "liu"
	if "林挽澜" in speaker: return "lin"
	if "苏婉儿" in speaker: return "su"
	if "贾" in speaker: return "jia"
	return "incognito" if GameState.is_incognito else "emperor"

func _show_dialogue(speaker: String, title: String, text: String, _choices: Array) -> void:
	dialog_portrait.texture = PixelArtFactory.make_portrait_texture(_portrait_key_for_speaker(speaker))
	dialog_text.text = "【%s · %s】：\n%s" % [speaker, title, text]
	dialog_panel.visible = true

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		if tech_panel.visible or economy_panel.visible or court_panel.visible or harem_panel.visible or city_manage_panel.visible or dialog_panel.visible:
			_close_all_modals()
			dialog_panel.visible = false
		else:
			if main_menu.visible:
				main_menu.visible = false
			else:
				main_menu.open_menu(true)
