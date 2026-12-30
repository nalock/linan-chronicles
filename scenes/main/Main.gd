extends Node
## 《临安风云：山河与沧溟》总控主场景（商业级极简宋韵顶部雕栏条 HUD）
## 顶部 50px 通栏「御前雕栏条」：左侧皇帝立绘徽章与年号精力、中央无 Emoji 极简国库资源项、右侧精炼朱金功能钮

var palace_scene: Node3D
var world_map: Node3D
var hex_battle: Control
var hud_layer: CanvasLayer
var hud_root: Control

var top_bar: PanelContainer
var emp_avatar_rect: TextureRect
var date_lbl: Label
var energy_lbl: Label
var res_labels: Dictionary = {}

var end_turn_panel: PanelContainer
var end_turn_btn: Button
var end_month_btn: Button

var toast_panel: PanelContainer
var toast_label: Label
var toast_timer: float = 0.0

var palace_room_view: Control
var court_session_view: Control
var dialogue_box: Control
var world_battle_hud: Control
var battle_cutscene: Control
var tech_panel: PanelContainer
var economy_panel: PanelContainer
var court_panel: PanelContainer
var harem_panel: PanelContainer
var city_manage_panel: PanelContainer
var rules_stage_panel: PanelContainer
var game_over_overlay: ColorRect
var title_screen: Control
var _nav_dots: Dictionary = {}
var _guide_panel: PanelContainer
var _guide_lbl: Label
var _guide_step: int = 0

var city_toolbar: HBoxContainer
var battle_toolbar: HBoxContainer
var world_toolbar: HBoxContainer
var current_mode: String = "title"
var _in_game_active: bool = false

func _ready() -> void:
	palace_scene = load("res://scenes/palace/PalaceLinan.gd").new()
	add_child(palace_scene)

	var wm_script = load("res://scenes/world_map/WorldMapHex.gd")
	if wm_script != null:
		world_map = wm_script.new()
		world_map.visible = false
		add_child(world_map)

	hud_layer = CanvasLayer.new()
	add_child(hud_layer)

	hud_root = Control.new()
	hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.theme = SongTheme.build_global_theme()
	hud_layer.add_child(hud_root)

	_build_2d_scenes()
	_build_hud()
	_build_modals()

	EventBus.state_changed.connect(_refresh_hud)
	EventBus.time_advanced.connect(func(_y: int, _m: int, _s: int): _refresh_hud())
	EventBus.dialogue_requested.connect(_show_dialogue)
	EventBus.modal_requested.connect(_on_modal_requested)
	EventBus.toast_message.connect(_show_toast)
	EventBus.game_over_triggered.connect(_show_game_over)
	_refresh_hud()
	_set_hud_visible(false)
	AudioManager.set_bgm_mode("palace")

func _build_2d_scenes() -> void:
	palace_room_view = load("res://scenes/palace/PalaceRoomView.gd").new()
	palace_room_view.exit_to_3d_palace.connect(func(): _switch_mode("palace"))
	palace_room_view.open_court_session.connect(func(): _open_court_session(0))
	palace_room_view.open_panel_requested.connect(func(pname: String):
		if pname == "court": _toggle_modal(court_panel)
		elif pname == "tech": _toggle_modal(tech_panel)
		elif pname == "economy": _toggle_modal(economy_panel)
		elif pname == "harem": _toggle_modal(harem_panel)
	)
	palace_room_view.switch_mode_requested.connect(func(mname: String): _switch_mode(mname))
	hud_root.add_child(palace_room_view)

func _build_hud() -> void:
	# ========================================================================
	# 1. 顶部通栏极简「御前雕栏条」（50px 高，绝不遮挡画面）
	# ========================================================================
	top_bar = PanelContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 0
	top_bar.offset_right = 0
	top_bar.offset_top = 0
	top_bar.offset_bottom = 52
	top_bar.z_index = 40
	var bar_sb := SongTheme.make_panel_style(Color(0.07, 0.08, 0.11, 0.94), SongTheme.COL_GOLD, 0, 0, 12, 4)
	bar_sb.border_width_bottom = 2
	top_bar.add_theme_stylebox_override("panel", bar_sb)
	hud_root.add_child(top_bar)

	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 10)
	top_bar.add_child(hb)

	# 左侧：皇帝高清立绘头像 + 年号时段 + 圣躬精力
	var av_frame := PanelContainer.new()
	var av_sb := SongTheme.make_panel_style(Color(0.24, 0.08, 0.08, 0.95), SongTheme.COL_GOLD_BRIGHT, 1, 4, 2, 2)
	av_sb.shadow_size = 0
	av_frame.add_theme_stylebox_override("panel", av_sb)
	emp_avatar_rect = TextureRect.new()
	emp_avatar_rect.custom_minimum_size = Vector2(36, 36)
	emp_avatar_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	emp_avatar_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	av_frame.add_child(emp_avatar_rect)
	hb.add_child(av_frame)

	var id_vb := VBoxContainer.new()
	id_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	id_vb.add_theme_constant_override("separation", 1)
	date_lbl = Label.new()
	date_lbl.add_theme_font_size_override("font_size", 13)
	date_lbl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	var en_row := HBoxContainer.new()
	en_row.add_theme_constant_override("separation", 4)
	en_row.tooltip_text = "圣躬精力（每旬恢复，处理朝政/微服消耗，可在福宁殿/坤宁殿/御花园休养）"
	var en_ico := TextureRect.new()
	en_ico.custom_minimum_size = Vector2(18, 18)
	en_ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	en_ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	en_ico.texture = SongTheme.load_texture("res://assets/ui/icons/icon_energy.png")
	energy_lbl = Label.new()
	energy_lbl.add_theme_font_size_override("font_size", 12)
	energy_lbl.add_theme_color_override("font_color", Color(0.68, 0.94, 0.84))
	en_row.add_child(en_ico)
	en_row.add_child(energy_lbl)
	id_vb.add_child(date_lbl)
	id_vb.add_child(en_row)
	hb.add_child(id_vb)

	hb.add_child(_make_vsep())

	# 中央：极简图标化国库资源栏（全图标+数字，悬停显示详注，大幅减少文字拥挤）
	var res_hb := HBoxContainer.new()
	res_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	res_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	res_hb.add_theme_constant_override("separation", 14)
	hb.add_child(res_hb)

	var res_specs := [
		["silver",    "icon_silver.png",     Color(0.95, 0.86, 0.48), "国库实银（贯）：军饷、赏赐与城建硬通货"],
		["huizi",     "icon_huizi.png",      Color(0.88, 0.78, 0.58), "大宋会子（纸钞）：商业流通与市舶贸易凭证"],
		["food",      "icon_food.png",       Color(0.76, 0.92, 0.56), "仓廪粮草（石）：养军北伐与赈灾安民之本"],
		["iron",      "icon_iron.png",       Color(0.76, 0.86, 0.96), "精铁玄钢（斤）：铸造步人甲与火炮军械"],
		["gunpowder", "icon_gunpowder.png",  Color(0.98, 0.68, 0.46), "火药军备（箱）：震天雷与霹雳火炮弹药"],
		["science",   "icon_science.png",    Color(0.58, 0.88, 0.96), "格物科研点：解锁蒸汽、火器与航海科技"],
		["prestige",  "icon_prestige.png",   Color(0.98, 0.82, 0.42), "大宋皇威：影响百官忠诚、外交与朝局稳定"],
		["corrupt",   "icon_corruption.png", Color(0.95, 0.50, 0.46), "朝政贪腐率：过高将折损税收并引发民变"],
	]
	for sp in res_specs:
		var pill := HBoxContainer.new()
		pill.alignment = BoxContainer.ALIGNMENT_CENTER
		pill.add_theme_constant_override("separation", 4)
		pill.tooltip_text = str(sp[3])
		var ico := TextureRect.new()
		ico.custom_minimum_size = Vector2(22, 22)
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		ico.texture = SongTheme.load_texture("res://assets/ui/icons/" + str(sp[1]))
		var vl := Label.new()
		vl.add_theme_font_size_override("font_size", 14)
		vl.add_theme_color_override("font_color", sp[2])
		pill.add_child(ico)
		pill.add_child(vl)
		res_hb.add_child(pill)
		res_labels[str(sp[0])] = vl

	hb.add_child(_make_vsep())

	# 右侧：精炼宋韵功能钮（含待办红点角标）
	var nav_hb := HBoxContainer.new()
	nav_hb.alignment = BoxContainer.ALIGNMENT_END
	nav_hb.add_theme_constant_override("separation", 5)
	hb.add_child(nav_hb)

	_add_btn(nav_hb, "殿内", func(): _open_palace_room("chuigong"), "crimson")
	_add_btn_with_dot(nav_hb, "上朝", "court", func(): _open_court_session(0); _advance_guide(1), "gold")
	_add_btn_with_dot(nav_hb, "国运", "rules", func(): _toggle_modal(rules_stage_panel); _advance_guide(2), "gold")
	_add_btn(nav_hb, "户部", func(): _toggle_modal(economy_panel), "ink")
	_add_btn(nav_hb, "格物", func(): _toggle_modal(tech_panel), "ink")
	_add_btn(nav_hb, "后宫", func(): _toggle_modal(harem_panel), "ink")
	_add_btn(nav_hb, "皇城", func(): _switch_mode("palace"), "celadon")
	_add_btn(nav_hb, "舆图", func(): _switch_mode("world"); _advance_guide(3), "celadon")
	_add_btn(nav_hb, "菜单", func(): _close_all_modals(); title_screen.open_pause(), "ink")

	# ========================================================================
	# 2. 顶部居中：宋式朱金事件捷报浮条（紧贴雕栏条下方）
	# ========================================================================
	toast_panel = PanelContainer.new()
	toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_panel.offset_left = -300
	toast_panel.offset_right = 300
	toast_panel.offset_top = 60
	toast_panel.visible = false
	toast_panel.z_index = 90
	toast_panel.add_theme_stylebox_override("panel", SongTheme.make_crimson_panel())
	toast_label = Label.new()
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	toast_label.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	toast_panel.add_child(toast_label)
	hud_root.add_child(toast_panel)

	# ========================================================================
	# 3. 右下角：精致朱金【推进时段】印章钮
	# ========================================================================
	end_turn_panel = PanelContainer.new()
	end_turn_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	end_turn_panel.offset_left = -196
	end_turn_panel.offset_right = -14
	end_turn_panel.offset_top = -94
	end_turn_panel.offset_bottom = -14
	end_turn_panel.z_index = 35
	end_turn_panel.add_theme_stylebox_override("panel", SongTheme.make_lacquer_panel(0.92))
	hud_root.add_child(end_turn_panel)

	var evb := VBoxContainer.new()
	evb.add_theme_constant_override("separation", 4)
	end_turn_panel.add_child(evb)

	end_turn_btn = Button.new()
	end_turn_btn.custom_minimum_size = Vector2(160, 38)
	end_turn_btn.add_theme_font_size_override("font_size", 14)
	SongTheme.style_button(end_turn_btn, "crimson")
	end_turn_btn.pressed.connect(_on_end_turn_pressed)
	evb.add_child(end_turn_btn)

	end_month_btn = Button.new()
	end_month_btn.text = "结算本月财政"
	end_month_btn.custom_minimum_size = Vector2(160, 24)
	end_month_btn.add_theme_font_size_override("font_size", 12)
	SongTheme.style_button(end_month_btn, "ink")
	end_month_btn.pressed.connect(func():
		EventBus.sound_requested.emit("drum")
		GameState.time_slot = 3
		GameState.advance_time()
	)
	evb.add_child(end_month_btn)

	# ========================================================================
	# 4. 左下角：3D 皇城 / 世界战棋专属快捷底栏
	# ========================================================================
	city_toolbar = HBoxContainer.new()
	city_toolbar.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	city_toolbar.offset_left = 14
	city_toolbar.offset_top = -46
	city_toolbar.offset_bottom = -14
	city_toolbar.visible = false
	_add_btn(city_toolbar, "步入殿内", func(): _open_palace_room("chuigong"), "crimson")
	_add_btn(city_toolbar, "垂拱上朝", func(): _open_court_session(0), "gold")
	_add_btn(city_toolbar, "大庆殿", func(): palace_scene.route_to_zone("daqing"))
	_add_btn(city_toolbar, "和宁门", func(): palace_scene.route_to_zone("hening"))
	_add_btn(city_toolbar, "御街", func(): palace_scene.route_to_zone("yujie"))
	_add_btn(city_toolbar, "清河坊", func(): palace_scene.route_to_zone("qinghe"))
	_add_btn(city_toolbar, "西湖", func(): palace_scene.route_to_zone("westlake"))
	_add_btn(city_toolbar, "军器监", func(): palace_scene.route_to_zone("arsenal"))
	_add_btn(city_toolbar, "船坞", func(): palace_scene.route_to_zone("shipyard"))
	_add_btn(city_toolbar, "禁军营", func(): palace_scene.route_to_zone("camp"))
	var reg_btn := Button.new()
	reg_btn.text = "巡幸：临安"
	SongTheme.style_button(reg_btn, "celadon")
	reg_btn.pressed.connect(func():
		EventBus.sound_requested.emit("click")
		var ids := RegionalCityTheme.ORDERED_IDS
		var cur_i := ids.find(palace_scene.current_region_id)
		var nxt_id: String = ids[(cur_i + 1) % ids.size()]
		palace_scene.switch_city_region(nxt_id)
		reg_btn.text = "巡幸：" + str(RegionalCityTheme.get_theme(nxt_id)["name"])
	)
	city_toolbar.add_child(reg_btn)
	hud_root.add_child(city_toolbar)

	world_toolbar = HBoxContainer.new()
	world_toolbar.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	world_toolbar.offset_left = 14
	world_toolbar.offset_top = -46
	world_toolbar.offset_bottom = -14
	world_toolbar.visible = false
	_add_btn(world_toolbar, "返回临安(M)", func(): _open_palace_room("shumiyuan"), "gold")
	_add_btn(world_toolbar, "下一部队(Tab)", func(): world_map.select_next_ready_unit())
	_add_btn(world_toolbar, "放大", func(): world_map.zoom_in())
	_add_btn(world_toolbar, "缩小", func(): world_map.zoom_out())
	var grid_btn := Button.new()
	grid_btn.text = "网格：自动"
	SongTheme.style_button(grid_btn, "ink")
	grid_btn.pressed.connect(func():
		EventBus.sound_requested.emit("click")
		var on: bool = world_map.toggle_hex_grid()
		grid_btn.text = "网格：常显" if on else "网格：自动"
	)
	world_toolbar.add_child(grid_btn)
	_add_btn(world_toolbar, "临安", func(): world_map.focus_linan())
	_add_btn(world_toolbar, "全图", func(): world_map.focus_world_overview())
	_add_btn(world_toolbar, "昼夜(L)", func(): world_map.cycle_lighting())
	_add_btn(world_toolbar, "地标", func(): world_map.toggle_fog())
	hud_root.add_child(world_toolbar)

	world_battle_hud = load("res://scenes/ui/WorldBattleHUD.gd").new()
	world_battle_hud.visible = false
	hud_root.add_child(world_battle_hud)
	battle_cutscene = load("res://scenes/ui/BattleCutsceneOverlay.gd").new()
	hud_root.add_child(battle_cutscene)
	if world_map != null:
		world_battle_hud.bind_world_map(world_map)
		world_map.unit_selected.connect(func(info: Dictionary): world_battle_hud.show_unit(info))
		world_map.unit_deselected.connect(func(): world_battle_hud.hide_unit())
		world_map.combat_logged.connect(func(entry: String): world_battle_hud.append_log(entry))
		world_map.battle_sequence_started.connect(func(payload: Dictionary): battle_cutscene.play_battle(payload))

	hex_battle = load("res://scenes/hex_battle/HexBattle.gd").new()
	hex_battle.position = Vector2(120, 120)
	hex_battle.visible = false
	hud_root.add_child(hex_battle)

	battle_toolbar = HBoxContainer.new()
	battle_toolbar.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	battle_toolbar.offset_left = 14
	battle_toolbar.offset_top = -46
	battle_toolbar.offset_bottom = -14
	battle_toolbar.visible = false
	_add_btn(battle_toolbar, "返回枢密院", func(): _open_palace_room("shumiyuan"), "gold")
	_add_btn(battle_toolbar, "军势技《孟珙·机动救火》", func(): hex_battle.use_co_power(), "crimson")
	_add_btn(battle_toolbar, "重置示范战役", func(): hex_battle.setup_xiangyang_campaign())
	hud_root.add_child(battle_toolbar)

	dialogue_box = load("res://scenes/ui/DialogueBox.gd").new()
	dialogue_box.z_index = 80
	hud_root.add_child(dialogue_box)

func _make_vsep() -> VSeparator:
	var vs := VSeparator.new()
	vs.custom_minimum_size = Vector2(2, 28)
	return vs

func _build_modals() -> void:
	tech_panel = load("res://scenes/ui/TechPolicyPanel.gd").new()
	tech_panel.z_index = 50
	hud_root.add_child(tech_panel)

	economy_panel = load("res://scenes/ui/EconomyPanel.gd").new()
	economy_panel.z_index = 50
	hud_root.add_child(economy_panel)

	court_panel = load("res://scenes/ui/CourtPanel.gd").new()
	court_panel.z_index = 50
	hud_root.add_child(court_panel)

	harem_panel = load("res://scenes/ui/HaremPanel.gd").new()
	harem_panel.z_index = 50
	hud_root.add_child(harem_panel)

	city_manage_panel = load("res://scenes/ui/CityManagePanel.gd").new()
	city_manage_panel.z_index = 50
	hud_root.add_child(city_manage_panel)

	var rs_script = load("res://scenes/ui/RulesStagePanel.gd")
	if rs_script != null:
		rules_stage_panel = rs_script.new()
		rules_stage_panel.z_index = 52
		hud_root.add_child(rules_stage_panel)

	court_session_view = load("res://scenes/ui/CourtSessionView.gd").new()
	court_session_view.z_index = 60
	court_session_view.court_closed.connect(func(): _refresh_hud())
	hud_root.add_child(court_session_view)

	title_screen = load("res://scenes/ui/TitleScreen.gd").new()
	title_screen.z_index = 120
	title_screen.new_game_started.connect(func():
		_in_game_active = true
		if world_map != null:
			world_map._load_data()
			world_map._build_all_3d_units()
		_set_hud_visible(true)
		_open_palace_room("chuigong")
		_start_beginner_guide()
		EventBus.toast_message.emit("端平元年正月卯时，圣驾临垂拱殿。可点击「升殿上朝」理政，或漫游八大宫殿。")
	)
	title_screen.game_loaded.connect(func():
		_in_game_active = true
		if world_map != null:
			world_map._load_data()
			world_map._build_all_3d_units()
		_set_hud_visible(true)
		_open_palace_room("chuigong")
		if _guide_panel != null:
			_guide_panel.visible = false
		_refresh_hud()
	)
	title_screen.returned_to_title.connect(func():
		_in_game_active = false
		_close_all_modals()
		court_session_view.visible = false
		palace_room_view.visible = false
		if _guide_panel != null:
			_guide_panel.visible = false
		_set_hud_visible(false)
		current_mode = "title"
	)
	hud_root.add_child(title_screen)
	_build_guide_card()
	title_screen.open_title()

func _set_hud_visible(v: bool) -> void:
	top_bar.visible = v
	end_turn_panel.visible = v
	if not v:
		city_toolbar.visible = false
		world_toolbar.visible = false
		world_battle_hud.visible = false
		battle_toolbar.visible = false

func _add_btn(parent: Node, label: String, cb: Callable, kind: String = "ink") -> void:
	var b := Button.new()
	b.text = label
	SongTheme.style_button(b, kind)
	b.pressed.connect(func():
		EventBus.sound_requested.emit("click")
		cb.call()
	)
	parent.add_child(b)

func _add_btn_with_dot(parent: Node, label: String, dot_key: String, cb: Callable, kind: String = "ink") -> void:
	var b := Button.new()
	b.text = label
	SongTheme.style_button(b, kind)
	b.pressed.connect(func():
		EventBus.sound_requested.emit("click")
		cb.call()
	)
	var dot := Panel.new()
	dot.custom_minimum_size = Vector2(9, 9)
	dot.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	dot.offset_left = -7; dot.offset_right = 2
	dot.offset_top = -2; dot.offset_bottom = 7
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dsb := StyleBoxFlat.new()
	dsb.bg_color = Color(0.96, 0.24, 0.20, 1.0)
	dsb.border_color = Color(1.0, 0.92, 0.65, 1.0)
	dsb.set_border_width_all(1)
	dsb.set_corner_radius_all(5)
	dot.add_theme_stylebox_override("panel", dsb)
	dot.visible = false
	b.add_child(dot)
	parent.add_child(b)
	_nav_dots[dot_key] = dot

func _build_guide_card() -> void:
	_guide_panel = PanelContainer.new()
	_guide_panel.visible = false
	_guide_panel.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	_guide_panel.offset_left = 18; _guide_panel.offset_right = 410
	_guide_panel.offset_top = -126; _guide_panel.offset_bottom = -18
	_guide_panel.z_index = 45
	_guide_panel.add_theme_stylebox_override("panel", SongTheme.make_panel_style(Color(0.08, 0.09, 0.12, 0.94), SongTheme.COL_GOLD_BRIGHT, 1, 6, 12, 8))
	hud_root.add_child(_guide_panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	_guide_panel.add_child(vb)

	var top_r := HBoxContainer.new()
	var t := Label.new()
	t.text = "🏮 司礼太监 · 新政三步指引"
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_theme_font_size_override("font_size", 13)
	t.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	top_r.add_child(t)
	var skip_b := Button.new()
	skip_b.text = "跳过"
	SongTheme.style_button(skip_b, "ink")
	skip_b.pressed.connect(func():
		_guide_step = 4
		_guide_panel.visible = false
	)
	top_r.add_child(skip_b)
	vb.add_child(top_r)

	_guide_lbl = Label.new()
	_guide_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_guide_lbl.add_theme_font_size_override("font_size", 12)
	_guide_lbl.add_theme_color_override("font_color", Color(0.92, 0.90, 0.84))
	vb.add_child(_guide_lbl)

func _start_beginner_guide() -> void:
	_guide_step = 1
	_update_guide_text()
	if _guide_panel != null:
		_guide_panel.visible = true

func _advance_guide(completed_step: int) -> void:
	if _guide_panel == null or not _guide_panel.visible:
		return
	if completed_step == _guide_step:
		_guide_step += 1
		if _guide_step > 3:
			_guide_panel.visible = false
			EventBus.toast_message.emit("👑 陛下已熟稔大宋枢机，祝大宋中兴万年！")
		else:
			_update_guide_text()

func _update_guide_text() -> void:
	if _guide_lbl == null:
		return
	match _guide_step:
		1: _guide_lbl.text = "【第 1/3 步】点击顶部「上朝」升垂拱殿，听取大臣奏对、批阅奏折并平衡朝堂三派。"
		2: _guide_lbl.text = "【第 2/3 步】点击顶部「国运」查看第一阶段「端平更化」目标、本月《临安邸报》与微服私访。"
		3: _guide_lbl.text = "【第 3/3 步】点击顶部「舆图」巡视大宋山河，调遣步人甲与水师抗击蒙元南侵！"

func _open_palace_room(room_id: String) -> void:
	_close_all_modals()
	court_session_view.visible = false
	current_mode = "room"
	palace_scene.visible = false
	if world_map != null:
		world_map.visible = false
		world_map.set_env_active(false)
	palace_scene.set_env_active(false)
	hex_battle.visible = false
	city_toolbar.visible = false
	world_toolbar.visible = false
	world_battle_hud.visible = false
	battle_toolbar.visible = false
	palace_room_view.open_room(room_id)
	AudioManager.set_bgm_mode("palace")
	_refresh_hud()

func _open_court_session(tab_idx: int = 0) -> void:
	_close_all_modals()
	court_session_view.open_court(tab_idx)

func _on_end_turn_pressed() -> void:
	EventBus.sound_requested.emit("drum")
	if current_mode == "world":
		world_map.end_strategic_turn()
	elif current_mode == "battle":
		hex_battle.end_player_turn()
	else:
		GameState.advance_time()
	_refresh_hud()

func _show_toast(msg: String) -> void:
	toast_label.text = msg
	toast_panel.visible = true
	toast_timer = 4.2

func _process(delta: float) -> void:
	if toast_timer > 0.0:
		toast_timer -= delta
		if toast_timer <= 0.0:
			toast_panel.visible = false

func _close_all_modals() -> void:
	tech_panel.visible = false
	economy_panel.visible = false
	court_panel.visible = false
	harem_panel.visible = false
	city_manage_panel.visible = false
	if rules_stage_panel != null:
		rules_stage_panel.visible = false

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

func _show_game_over(reason: String, detail: String) -> void:
	_close_all_modals()
	if game_over_overlay != null:
		game_over_overlay.queue_free()
	game_over_overlay = ColorRect.new()
	game_over_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	game_over_overlay.color = Color(0.05, 0.02, 0.02, 0.88)
	game_over_overlay.z_index = 140
	hud_root.add_child(game_over_overlay)

	var card := PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.custom_minimum_size = Vector2(540, 310)
	card.offset_left = -270; card.offset_right = 270
	card.offset_top = -155; card.offset_bottom = 155
	card.add_theme_stylebox_override("panel", SongTheme.make_panel_style(Color(0.11, 0.04, 0.04, 0.96), SongTheme.COL_GOLD, 2, 8, 28, 22))
	game_over_overlay.add_child(card)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 14)
	card.add_child(vb)

	var t := Label.new()
	t.text = "山河泣血 · " + reason
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.add_theme_font_size_override("font_size", 24)
	t.add_theme_color_override("font_color", Color(0.98, 0.42, 0.36))
	vb.add_child(t)

	var body := Label.new()
	body.text = detail
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	body.add_theme_font_size_override("font_size", 15)
	body.add_theme_color_override("font_color", Color(0.92, 0.88, 0.82))
	vb.add_child(body)

	var btn_hb := HBoxContainer.new()
	btn_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_hb.add_theme_constant_override("separation", 16)
	vb.add_child(btn_hb)

	_add_btn(btn_hb, "读取存档重振山河", func():
		game_over_overlay.queue_free()
		game_over_overlay = null
		title_screen.open_pause()
	, "gold")
	_add_btn(btn_hb, "返回主菜单", func():
		game_over_overlay.queue_free()
		game_over_overlay = null
		title_screen.open_title()
	, "crimson")

func _refresh_hud() -> void:
	emp_avatar_rect.texture = PixelArtFactory.make_portrait_texture("incognito" if GameState.is_incognito else "emperor")
	var slot_name: String = str(GameState.TIME_SLOTS[GameState.time_slot])
	date_lbl.text = "端平%d年·%d月 %s" % [GameState.year - 1233, GameState.month, slot_name]
	energy_lbl.text = "%d/%d · %s" % [GameState.emperor_energy, GameState.max_emperor_energy, GameState.current_capital]

	if res_labels.has("silver"):
		(res_labels["silver"] as Label).text = "%d" % GameState.silver
		(res_labels["huizi"] as Label).text = "%d" % GameState.huizi_credit
		(res_labels["food"] as Label).text = "%d" % int(GameState.resources["food"])
		(res_labels["iron"] as Label).text = "%d" % int(GameState.resources["iron"])
		(res_labels["gunpowder"] as Label).text = "%d" % int(GameState.resources["gunpowder"])
		(res_labels["science"] as Label).text = "%d" % GameState.science_points
		(res_labels["prestige"] as Label).text = "%d" % int(GameState.stats["prestige"])
		var clbl: Label = res_labels["corrupt"]
		clbl.text = "%.0f%%" % (GameState.corruption * 100.0)
		clbl.add_theme_color_override("font_color", Color(1.0, 0.45, 0.42) if GameState.corruption >= 0.25 else SongTheme.COL_TEXT_LIGHT)

	# 顶部待办红点角标实时刷新
	if _nav_dots.has("court"):
		var has_court_todo := (not GameState.morning_debate_done) or (not GameState.memorials.is_empty()) or (not GameState.exam_candidates.is_empty())
		(_nav_dots["court"] as Control).visible = has_court_todo
	if _nav_dots.has("rules"):
		var st_ev := RulesEngine.evaluate_stage(GameState, int(GameState.current_stage))
		var stage_ready := bool(st_ev["completed"]) and not GameState.completed_stages.has(int(GameState.current_stage))
		var has_crisis := bool(GameState.army_starving) or float(GameState.inflation_rate) >= 0.20 or str(GameState.active_disaster) != ""
		(_nav_dots["rules"] as Control).visible = stage_ready or has_crisis

	if current_mode == "world":
		end_turn_btn.text = "结束战略回合"
		end_month_btn.visible = false
	elif current_mode == "battle":
		end_turn_btn.text = "结束战术回合"
		end_month_btn.visible = false
	else:
		var nxt_slot: String = str(GameState.TIME_SLOTS[(GameState.time_slot + 1) % 4])
		end_turn_btn.text = "推进至 · " + nxt_slot.split("·")[0]
		end_month_btn.visible = true

func _switch_mode(mode: String) -> void:
	current_mode = mode
	_close_all_modals()
	court_session_view.visible = false
	palace_room_view.visible = false
	var in_linan := (mode == "palace" or mode == "city" or mode == "panorama")
	palace_scene.visible = in_linan
	if world_map != null:
		world_map.visible = (mode == "world")
		world_map.set_env_active(mode == "world")
	hex_battle.visible = (mode == "battle")
	palace_scene.set_env_active(in_linan)
	city_toolbar.visible = in_linan
	world_toolbar.visible = (mode == "world")
	world_battle_hud.visible = (mode == "world")
	battle_toolbar.visible = (mode == "battle")
	if in_linan and palace_scene.camera:
		palace_scene.camera.make_current()
		if mode == "palace":
			palace_scene.focus_palace()
			AudioManager.set_bgm_mode("palace")
		elif mode == "city":
			palace_scene.focus_city()
			AudioManager.set_bgm_mode("city")
		elif mode == "panorama":
			palace_scene.focus_panorama()
			AudioManager.set_bgm_mode("city")
	elif mode == "world" and world_map != null and world_map.camera:
		world_map.camera.make_current()
		world_map._update_camera()
		AudioManager.set_bgm_mode("world")
		EventBus.toast_message.emit("已切换至世界战略大舆图：点击宋军行军攻城，按 Tab 轮切部队，按 M 返回临安。")
	elif mode == "battle":
		AudioManager.set_bgm_mode("battle")
	_refresh_hud()

func _show_dialogue(speaker: String, title: String, text: String, choices: Array) -> void:
	_close_all_modals()
	dialogue_box.open_conversation(speaker, title, text, choices)

func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			if dialogue_box.visible:
				dialogue_box.close_dialogue()
			elif court_session_view.visible:
				court_session_view._on_dismiss_court()
			elif tech_panel.visible or economy_panel.visible or court_panel.visible or harem_panel.visible or city_manage_panel.visible or (rules_stage_panel != null and rules_stage_panel.visible):
				_close_all_modals()
			elif title_screen.visible:
				if title_screen.is_pause_mode:
					title_screen.visible = false
			elif _in_game_active:
				title_screen.open_pause()
		elif event.keycode == KEY_M:
			if _in_game_active and not dialogue_box.visible and not title_screen.visible and not court_session_view.visible:
				_switch_mode("palace" if current_mode == "world" else "world")
