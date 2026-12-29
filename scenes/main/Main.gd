extends Node
## 《临安风云：山河与沧溟》总控主场景
## 整合：宋韵登录主界面 + 凤凰山皇宫 2D 殿宇室内 + 皇帝视角垂拱殿上朝系统 + 3D 临安皇城/二十坊 + 世界战略大舆图

var palace_scene: Node3D
var world_map: Node3D
var hex_battle: Control
var hud_layer: CanvasLayer
var hud_root: Control

var nation_panel: PanelContainer
var nation_header_lbl: Label
var nation_econ_lbl: Label
var nation_ore_lbl: Label
var nation_mil_lbl: Label

var action_menu_panel: PanelContainer
var action_menu_body: VBoxContainer
var action_toggle_btn: Button
var mute_menu_btn: Button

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
var title_screen: Control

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
	hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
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
	_refresh_hud()
	_set_hud_visible(false)
	AudioManager.set_bgm_mode("palace")

func _build_2d_scenes() -> void:
	# 皇宫 2D 殿宇室内场景（位于 HUD 下层，便于顶部国家概况与右上角菜单保持可见）
	palace_room_view = load("res://scenes/palace/PalaceRoomView.gd").new()
	palace_room_view.exit_to_3d_palace.connect(func(): _switch_mode("palace"))
	palace_room_view.open_court_session.connect(_open_court_session)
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
	# 1. 左上角：大宋国家概况面板
	# ========================================================================
	nation_panel = PanelContainer.new()
	nation_panel.set_anchors_preset(Control.PRESET_TOP_LEFT)
	nation_panel.offset_left = 14
	nation_panel.offset_top = 12
	nation_panel.custom_minimum_size = Vector2(540, 0)
	nation_panel.add_theme_stylebox_override("panel", SongTheme.make_lacquer_panel(0.91))
	hud_root.add_child(nation_panel)

	var nvb := VBoxContainer.new()
	nvb.add_theme_constant_override("separation", 3)
	nation_panel.add_child(nvb)

	nation_header_lbl = Label.new()
	nation_header_lbl.add_theme_font_size_override("font_size", 15)
	nation_header_lbl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	nvb.add_child(nation_header_lbl)

	nation_econ_lbl = Label.new()
	nation_econ_lbl.add_theme_font_size_override("font_size", 13)
	nation_econ_lbl.add_theme_color_override("font_color", SongTheme.COL_TEXT_LIGHT)
	nvb.add_child(nation_econ_lbl)

	nation_ore_lbl = Label.new()
	nation_ore_lbl.add_theme_font_size_override("font_size", 13)
	nation_ore_lbl.add_theme_color_override("font_color", Color(0.84, 0.92, 0.96))
	nvb.add_child(nation_ore_lbl)

	nation_mil_lbl = Label.new()
	nation_mil_lbl.add_theme_font_size_override("font_size", 13)
	nation_mil_lbl.add_theme_color_override("font_color", Color(0.98, 0.86, 0.72))
	nvb.add_child(nation_mil_lbl)

	# ========================================================================
	# 2. 右上角：可折叠【御前操作菜单】模块
	# ========================================================================
	action_menu_panel = PanelContainer.new()
	action_menu_panel.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	action_menu_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	action_menu_panel.offset_left = -520
	action_menu_panel.offset_right = -14
	action_menu_panel.offset_top = 12
	action_menu_panel.add_theme_stylebox_override("panel", SongTheme.make_lacquer_panel(0.91))
	hud_root.add_child(action_menu_panel)

	var mvb := VBoxContainer.new()
	mvb.add_theme_constant_override("separation", 5)
	action_menu_panel.add_child(mvb)

	var mhead := HBoxContainer.new()
	var mtitle := Label.new()
	mtitle.text = "📜 御前操作菜单"
	mtitle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mtitle.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	mhead.add_child(mtitle)
	action_toggle_btn = Button.new()
	action_toggle_btn.text = "收起 ▴"
	action_toggle_btn.pressed.connect(func():
		action_menu_body.visible = not action_menu_body.visible
		action_toggle_btn.text = "收起 ▴" if action_menu_body.visible else "展开 ▾"
	)
	mhead.add_child(action_toggle_btn)
	mvb.add_child(mhead)

	action_menu_body = VBoxContainer.new()
	action_menu_body.add_theme_constant_override("separation", 4)
	mvb.add_child(action_menu_body)

	# 分组 1：皇宫与疆域场景
	var r1 := HBoxContainer.new()
	_add_btn(r1, "🏛️ 皇宫殿内", func(): _open_palace_room("chuigong"), "crimson")
	_add_btn(r1, "🏯 3D皇城", func(): _switch_mode("palace"))
	_add_btn(r1, "🏮 二十坊", func(): _switch_mode("city"))
	_add_btn(r1, "🌍 世界战棋", func(): _switch_mode("world"))
	_add_btn(r1, "⚔️ 襄阳战", func(): _switch_mode("battle"))
	action_menu_body.add_child(r1)

	# 分组 2：上朝与治国理政
	var r2 := HBoxContainer.new()
	_add_btn(r2, "👑 升殿上朝", _open_court_session, "gold")
	_add_btn(r2, "🔬 双树科技", func(): _toggle_modal(tech_panel))
	_add_btn(r2, "💰 户部经济", func(): _toggle_modal(economy_panel))
	_add_btn(r2, "🏮 后宫立储", func(): _toggle_modal(harem_panel))
	action_menu_body.add_child(r2)

	# 分组 3：装束、御档与设置
	var r3 := HBoxContainer.new()
	_add_btn(r3, "👘 龙袍/微服", func():
		GameState.is_incognito = not GameState.is_incognito
		EventBus.sound_requested.emit("click")
		EventBus.toast_message.emit("已切换为：" + ("微服便服（赵公子）" if GameState.is_incognito else "大宋明黄龙袍"))
		EventBus.state_changed.emit()
	)
	_add_btn(r3, "💾 快速存档", func(): GameState.save_game(1))
	mute_menu_btn = Button.new()
	mute_menu_btn.text = "🔇 静音" if AudioManager.muted else "🔊 音效"
	mute_menu_btn.pressed.connect(func():
		var m := AudioManager.toggle_mute()
		mute_menu_btn.text = "🔇 静音" if m else "🔊 音效"
	)
	r3.add_child(mute_menu_btn)
	_add_btn(r3, "⚙️ 系统菜单", func(): _close_all_modals(); title_screen.open_pause())
	action_menu_body.add_child(r3)

	# ========================================================================
	# 3. 顶部居中：宋式朱金事件捷报浮条
	# ========================================================================
	toast_panel = PanelContainer.new()
	toast_panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast_panel.offset_left = -280
	toast_panel.offset_right = 280
	toast_panel.offset_top = 126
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
	# 4. 右下角：醒目朱金【回合结束】功能区
	# ========================================================================
	end_turn_panel = PanelContainer.new()
	end_turn_panel.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	end_turn_panel.offset_left = -236
	end_turn_panel.offset_right = -14
	end_turn_panel.offset_top = -108
	end_turn_panel.offset_bottom = -14
	end_turn_panel.add_theme_stylebox_override("panel", SongTheme.make_crimson_panel())
	hud_root.add_child(end_turn_panel)

	var evb := VBoxContainer.new()
	evb.add_theme_constant_override("separation", 4)
	end_turn_panel.add_child(evb)

	end_turn_btn = Button.new()
	end_turn_btn.custom_minimum_size = Vector2(200, 44)
	end_turn_btn.add_theme_font_size_override("font_size", 15)
	SongTheme.style_button(end_turn_btn, "gold")
	end_turn_btn.pressed.connect(_on_end_turn_pressed)
	evb.add_child(end_turn_btn)

	end_month_btn = Button.new()
	end_month_btn.text = "⏭️ 直接结束本月（结算财政）"
	end_month_btn.custom_minimum_size = Vector2(200, 26)
	SongTheme.style_button(end_month_btn, "ink")
	end_month_btn.pressed.connect(func():
		EventBus.sound_requested.emit("drum")
		GameState.time_slot = 3
		GameState.advance_time()
	)
	evb.add_child(end_month_btn)

	# ========================================================================
	# 5. 左下角：当前场景专属快捷底栏
	# ========================================================================
	city_toolbar = HBoxContainer.new()
	city_toolbar.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	city_toolbar.offset_left = 14
	city_toolbar.offset_top = -48
	city_toolbar.offset_bottom = -14
	city_toolbar.visible = false
	_add_btn(city_toolbar, "👑 上朝", _open_court_session, "crimson")
	_add_btn(city_toolbar, "🏛️ 进殿(2D)", func(): _open_palace_room("chuigong"), "gold")
	_add_btn(city_toolbar, "🌍 世界战棋(M)", func(): _switch_mode("world"), "celadon")
	_add_btn(city_toolbar, "大庆殿", func(): palace_scene.route_to_zone("daqing"))
	_add_btn(city_toolbar, "和宁门", func(): palace_scene.route_to_zone("hening"))
	_add_btn(city_toolbar, "御街", func(): palace_scene.route_to_zone("yujie"))
	_add_btn(city_toolbar, "清河坊", func(): palace_scene.route_to_zone("qinghe"))
	_add_btn(city_toolbar, "西湖", func(): palace_scene.route_to_zone("westlake"))
	_add_btn(city_toolbar, "军器监", func(): palace_scene.route_to_zone("arsenal"))
	_add_btn(city_toolbar, "船坞", func(): palace_scene.route_to_zone("shipyard"))
	_add_btn(city_toolbar, "禁军营", func(): palace_scene.route_to_zone("camp"))
	hud_root.add_child(city_toolbar)

	world_toolbar = HBoxContainer.new()
	world_toolbar.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	world_toolbar.offset_left = 14
	world_toolbar.offset_top = -48
	world_toolbar.offset_bottom = -14
	world_toolbar.visible = false
	_add_btn(world_toolbar, "🏛️ 返回临安(M)", func(): _switch_mode("palace"), "gold")
	_add_btn(world_toolbar, "🎯 下一部队(Tab)", func(): world_map.select_next_ready_unit())
	_add_btn(world_toolbar, "➕ 放大", func(): world_map.zoom_in())
	_add_btn(world_toolbar, "➖ 缩小", func(): world_map.zoom_out())
	_add_btn(world_toolbar, "📍 临安", func(): world_map.focus_linan())
	_add_btn(world_toolbar, "🌍 全图", func(): world_map.focus_world_overview())
	_add_btn(world_toolbar, "☀️ 昼夜(L)", func(): world_map.cycle_lighting())
	_add_btn(world_toolbar, "🗺️ 地标", func(): world_map.toggle_fog())
	_add_btn(world_toolbar, "📖 指引", func(): world_map.explore_all_nearby())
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
	battle_toolbar.offset_top = -48
	battle_toolbar.offset_bottom = -14
	battle_toolbar.visible = false
	_add_btn(battle_toolbar, "🏛️ 返回皇宫", func(): _open_palace_room("shumiyuan"), "gold")
	_add_btn(battle_toolbar, "发动军势技《孟珙·机动救火》", func(): hex_battle.use_co_power(), "crimson")
	_add_btn(battle_toolbar, "重置示范战役", func(): hex_battle.setup_xiangyang_campaign())
	hud_root.add_child(battle_toolbar)

	# 宋韵双人立绘对话页面
	dialogue_box = load("res://scenes/ui/DialogueBox.gd").new()
	hud_root.add_child(dialogue_box)

func _build_modals() -> void:
	tech_panel = load("res://scenes/ui/TechPolicyPanel.gd").new()
	hud_root.add_child(tech_panel)

	economy_panel = load("res://scenes/ui/EconomyPanel.gd").new()
	hud_root.add_child(economy_panel)

	court_panel = load("res://scenes/ui/CourtPanel.gd").new()
	hud_root.add_child(court_panel)

	harem_panel = load("res://scenes/ui/HaremPanel.gd").new()
	hud_root.add_child(harem_panel)

	city_manage_panel = load("res://scenes/ui/CityManagePanel.gd").new()
	hud_root.add_child(city_manage_panel)

	# 垂拱殿皇帝第一人称上朝全屏界面
	court_session_view = load("res://scenes/ui/CourtSessionView.gd").new()
	court_session_view.z_index = 60
	court_session_view.court_closed.connect(func():
		_refresh_hud()
	)
	hud_root.add_child(court_session_view)

	# 全屏宋韵登录页面 & 暂停菜单
	title_screen = load("res://scenes/ui/TitleScreen.gd").new()
	title_screen.z_index = 120
	title_screen.new_game_started.connect(func():
		_in_game_active = true
		if world_map != null:
			world_map._load_data()
			world_map._build_all_3d_units()
		_set_hud_visible(true)
		_open_palace_room("chuigong")
		EventBus.toast_message.emit("👑 端平元年正月卯时，陛下驾临【垂拱殿】！点击下方【升殿上朝】可临朝听政，或步出殿外巡幸 3D 临安皇城。")
	)
	title_screen.game_loaded.connect(func():
		_in_game_active = true
		if world_map != null:
			world_map._load_data()
			world_map._build_all_3d_units()
		_set_hud_visible(true)
		_open_palace_room("chuigong")
		_refresh_hud()
	)
	title_screen.returned_to_title.connect(func():
		_in_game_active = false
		_close_all_modals()
		court_session_view.visible = false
		palace_room_view.visible = false
		_set_hud_visible(false)
		current_mode = "title"
	)
	hud_root.add_child(title_screen)
	title_screen.open_title()

func _set_hud_visible(v: bool) -> void:
	nation_panel.visible = v
	action_menu_panel.visible = v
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
	toast_label.text = "★ " + msg
	toast_panel.visible = true
	toast_timer = 4.5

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

func _refresh_hud() -> void:
	var land_cnt := 0
	var sea_cnt := 0
	var air_cnt := 0
	for u in GameState.world_units_snapshot:
		if str(u.get("faction", "")) == "song":
			var dom := str(u.get("domain", "land"))
			if dom == "sea": sea_cnt += 1
			elif dom == "air": air_cnt += 1
			else: land_cnt += 1
	var song_cities := 0
	for cid in GameState.city_owners:
		if str(GameState.city_owners[cid]) == "song":
			song_cities += 1
	var outfit_txt := "微服便服" if GameState.is_incognito else "明黄龙袍"

	nation_header_lbl.text = "👑 大宋·%s | %s | ⚡精力:%d/%d | 第%d回合" % [
		GameState.current_capital, GameState.get_date_string(),
		GameState.emperor_energy, GameState.max_emperor_energy, GameState.turn_count
	]
	nation_econ_lbl.text = "💰 实银:%d贯  📜 会子:%d  🏮 繁荣:%.0f%%  🔬 科研:%d  🏛️ 策略:%d  ⚠️ 贪腐:%.0f%%" % [
		GameState.silver, GameState.huizi_credit, GameState.city_prosperity,
		GameState.science_points, GameState.policy_points, GameState.corruption * 100.0
	]
	nation_ore_lbl.text = "⛏️ 精铁:%d  🪨 煤矿:%d  💣 火药:%d  🌾 粮草:%d  🪵 珍木:%d  🐎 战马:%d" % [
		int(GameState.resources["iron"]), int(GameState.resources["coal"]),
		int(GameState.resources["gunpowder"]), int(GameState.resources["food"]),
		int(GameState.resources["timber"]), int(GameState.resources["horses"])
	]
	nation_mil_lbl.text = "⚔️ 三军装备: 陆%d / 海%d / 空%d（共%d师） | 🏯 领城:%d座 | 威望:%d | 装束:%s" % [
		land_cnt, sea_cnt, air_cnt, land_cnt + sea_cnt + air_cnt,
		maxi(song_cities, 12), int(GameState.stats["prestige"]), outfit_txt
	]

	if current_mode == "world":
		end_turn_btn.text = "⚔️ 结束战略回合\n（敌军推演 + 下月结算）"
		end_month_btn.visible = false
	elif current_mode == "battle":
		end_turn_btn.text = "⚔️ 结束战术回合\n（敌军行动）"
		end_month_btn.visible = false
	else:
		var nxt_slot: String = str(GameState.TIME_SLOTS[(GameState.time_slot + 1) % 4])
		end_turn_btn.text = "⏳ 结束本时段\n（→ %s）" % nxt_slot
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
		EventBus.toast_message.emit("🌍 已切换至【世界战略大地图】— 点击宋军行军攻城，按 Tab 轮切部队，按 M 返回临安")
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
			elif tech_panel.visible or economy_panel.visible or court_panel.visible or harem_panel.visible or city_manage_panel.visible:
				_close_all_modals()
			elif title_screen.visible:
				if title_screen.is_pause_mode:
					title_screen.visible = false
			elif _in_game_active:
				title_screen.open_pause()
		elif event.keycode == KEY_M:
			if _in_game_active and not dialogue_box.visible and not title_screen.visible and not court_session_view.visible:
				_switch_mode("palace" if current_mode == "world" else "world")
