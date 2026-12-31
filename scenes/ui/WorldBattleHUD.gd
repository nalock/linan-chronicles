extends Control
## 《临安风云：山河与沧溟》大地图战略战斗 HUD（极简图标化宋风 UI）
## - 左下角（工具栏上方）：选中部队战术卡（兵种铭牌/血条/粮道图标/四维精炼数/宋风指令钮）
## - 右下角（回合结束按钮上方）：可折叠前线军报卡

var world_map_ref: Node = null

var unit_card: PanelContainer
var dom_pill: PanelContainer
var dom_pill_lbl: Label
var unit_title_lbl: Label
var state_pill: PanelContainer
var state_pill_lbl: Label
var hp_bar: ProgressBar
var hp_fill_style: StyleBoxFlat
var unit_hp_lbl: Label
var supply_chip: PanelContainer
var supply_lbl: Label
var _stat_val_lbls: Dictionary = {}
var terrain_pill_lbl: Label
var enemy_pill: PanelContainer
var enemy_pill_lbl: Label
var btn_upgrade: Button
var btn_resupply: Button
var btn_undo: Button
var btn_wait: Button

var log_card: PanelContainer
var log_lbl: Label
var log_toggle_btn: Button
var _log_collapsed: bool = false
var log_entries: Array[String] = []
const MAX_LOG_LINES := 5

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = SongTheme.build_global_theme()
	_build_unit_card()
	_build_log_card()

func bind_world_map(wmap: Node) -> void:
	world_map_ref = wmap

func _build_unit_card() -> void:
	unit_card = PanelContainer.new()
	unit_card.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	unit_card.offset_left = 14
	unit_card.offset_right = 474
	unit_card.offset_top = -222
	unit_card.offset_bottom = -56
	unit_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	unit_card.visible = false
	unit_card.add_theme_stylebox_override("panel", SongTheme.make_lacquer_panel(0.95))
	add_child(unit_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	unit_card.add_child(vb)

	# 第一行：兵种铭牌 + 部队名 + 行动状态铭牌
	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 8)
	dom_pill = SongTheme.make_tag_pill("陆军", Color(0.48, 0.12, 0.11, 0.94), SongTheme.COL_GOLD_BRIGHT)
	dom_pill_lbl = dom_pill.get_child(0) as Label
	top_row.add_child(dom_pill)

	unit_title_lbl = Label.new()
	unit_title_lbl.add_theme_font_size_override("font_size", 15)
	unit_title_lbl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	unit_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(unit_title_lbl)

	state_pill = SongTheme.make_tag_pill("待命", Color(0.14, 0.36, 0.24, 0.94), Color(0.76, 0.98, 0.82), SongTheme.COL_CELADON)
	state_pill_lbl = state_pill.get_child(0) as Label
	top_row.add_child(state_pill)
	vb.add_child(top_row)

	# 第二行：兵力条 + 数值 + 粮道图标芯片
	var hp_row := HBoxContainer.new()
	hp_row.add_theme_constant_override("separation", 8)
	hp_row.alignment = BoxContainer.ALIGNMENT_CENTER

	hp_bar = ProgressBar.new()
	hp_bar.custom_minimum_size = Vector2(158, 15)
	hp_bar.show_percentage = false
	var hp_bg := StyleBoxFlat.new()
	hp_bg.bg_color = Color(0.14, 0.15, 0.19, 1.0)
	hp_bg.corner_radius_top_left = 4; hp_bg.corner_radius_top_right = 4
	hp_bg.corner_radius_bottom_left = 4; hp_bg.corner_radius_bottom_right = 4
	hp_fill_style = StyleBoxFlat.new()
	hp_fill_style.bg_color = Color(0.28, 0.78, 0.44, 1.0)
	hp_fill_style.corner_radius_top_left = 4; hp_fill_style.corner_radius_top_right = 4
	hp_fill_style.corner_radius_bottom_left = 4; hp_fill_style.corner_radius_bottom_right = 4
	hp_bar.add_theme_stylebox_override("background", hp_bg)
	hp_bar.add_theme_stylebox_override("fill", hp_fill_style)
	hp_row.add_child(hp_bar)

	unit_hp_lbl = Label.new()
	unit_hp_lbl.add_theme_font_size_override("font_size", 13)
	unit_hp_lbl.add_theme_color_override("font_color", SongTheme.COL_TEXT_LIGHT)
	unit_hp_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_row.add_child(unit_hp_lbl)

	var sup := SongTheme.make_icon_chip("icon_food.png", "粮通", Color(0.58, 0.96, 0.68), "粮道畅通：回合自动补给 +15", 16)
	supply_chip = sup["node"] as PanelContainer
	supply_lbl = sup["label"] as Label
	hp_row.add_child(supply_chip)
	vb.add_child(hp_row)

	# 第三行：四维精炼芯片 + 地形 + 敌标徽章
	var stat_row := HBoxContainer.new()
	stat_row.add_theme_constant_override("separation", 6)
	var sspecs: Array = [
		["atk", "icon_war.png", "攻击力"],
		["def", "icon_peace.png", "防御力"],
		["mp", "", "行军力"],
		["rng", "", "射程"],
	]
	for sp in sspecs:
		var k: String = str(sp[0])
		var chip := SongTheme.make_icon_chip(str(sp[1]), "--", Color(0.92, 0.94, 0.96), str(sp[2]), 15)
		stat_row.add_child(chip["node"] as PanelContainer)
		_stat_val_lbls[k] = chip["label"] as Label

	var st_sp := Control.new()
	st_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stat_row.add_child(st_sp)

	var terr_pill := SongTheme.make_tag_pill("平原", Color(0.14, 0.17, 0.20, 0.92), Color(0.84, 0.92, 0.90))
	terrain_pill_lbl = terr_pill.get_child(0) as Label
	stat_row.add_child(terr_pill)

	enemy_pill = SongTheme.make_tag_pill("敌 0", Color(0.56, 0.12, 0.11, 0.95), Color(1.0, 0.92, 0.84), Color(0.96, 0.56, 0.44))
	enemy_pill_lbl = enemy_pill.get_child(0) as Label
	stat_row.add_child(enemy_pill)
	vb.add_child(stat_row)

	# 第四行：4 枚宋风指令按钮
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 6)

	btn_upgrade = Button.new()
	btn_upgrade.text = "换装(G)"
	btn_upgrade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	SongTheme.style_button(btn_upgrade, "gold")
	btn_upgrade.pressed.connect(func():
		EventBus.sound_requested.emit("click")
		if world_map_ref and world_map_ref.has_method("upgrade_selected_unit"):
			world_map_ref.call("upgrade_selected_unit")
	)
	btn_row.add_child(btn_upgrade)

	btn_resupply = Button.new()
	btn_resupply.text = "补员 -60银"
	btn_resupply.tooltip_text = "消耗 60 贯实银为本军团就地补员"
	SongTheme.style_button(btn_resupply, "celadon")
	btn_resupply.pressed.connect(func():
		EventBus.sound_requested.emit("click")
		if world_map_ref and world_map_ref.has_method("resupply_selected_unit"):
			world_map_ref.call("resupply_selected_unit")
	)
	btn_row.add_child(btn_resupply)

	btn_undo = Button.new()
	btn_undo.text = "撤回"
	btn_undo.tooltip_text = "撤回本回合行军（或点击鼠标右键）"
	SongTheme.style_button(btn_undo, "ink")
	btn_undo.pressed.connect(func():
		EventBus.sound_requested.emit("click")
		if world_map_ref and world_map_ref.has_method("undo_selected_move"):
			world_map_ref.call("undo_selected_move")
	)
	btn_row.add_child(btn_undo)

	btn_wait = Button.new()
	btn_wait.text = "待命"
	btn_wait.tooltip_text = "结束本军团本回合行动"
	SongTheme.style_button(btn_wait, "crimson")
	btn_wait.pressed.connect(func():
		EventBus.sound_requested.emit("click")
		if world_map_ref and world_map_ref.has_method("wait_selected_unit"):
			world_map_ref.call("wait_selected_unit")
	)
	btn_row.add_child(btn_wait)

	vb.add_child(btn_row)

func _build_log_card() -> void:
	log_card = PanelContainer.new()
	log_card.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	log_card.offset_left = -364
	log_card.offset_right = -14
	log_card.offset_top = -248
	log_card.offset_bottom = -112
	log_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	log_card.add_theme_stylebox_override("panel", SongTheme.make_lacquer_panel(0.90))
	add_child(log_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	log_card.add_child(vb)

	var head_row := HBoxContainer.new()
	head_row.add_theme_constant_override("separation", 8)
	head_row.add_child(SongTheme.make_seal_badge("军报"))
	var head := Label.new()
	head.text = "前线战况"
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_theme_font_size_override("font_size", 14)
	head.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	head_row.add_child(head)

	log_toggle_btn = Button.new()
	log_toggle_btn.text = "收起"
	log_toggle_btn.custom_minimum_size = Vector2(52, 24)
	log_toggle_btn.add_theme_font_size_override("font_size", 11)
	SongTheme.style_button(log_toggle_btn, "ink")
	log_toggle_btn.pressed.connect(_toggle_log_card)
	head_row.add_child(log_toggle_btn)
	vb.add_child(head_row)

	log_lbl = Label.new()
	log_lbl.add_theme_font_size_override("font_size", 12)
	log_lbl.add_theme_color_override("font_color", SongTheme.COL_TEXT_LIGHT)
	log_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(log_lbl)

	append_log("左键选军行军攻城 · 右键撤回 · Tab 轮切部队")

func _toggle_log_card() -> void:
	_log_collapsed = not _log_collapsed
	log_lbl.visible = not _log_collapsed
	log_toggle_btn.text = "展开" if _log_collapsed else "收起"
	log_card.offset_top = -156 if _log_collapsed else -248

func _set_pill_style(pill: PanelContainer, bg: Color, border: Color) -> void:
	var sb := SongTheme.make_panel_style(bg, border, 1, 4, 7, 2)
	sb.shadow_size = 0
	pill.add_theme_stylebox_override("panel", sb)

func show_unit(info: Dictionary) -> void:
	var dom: String = str(info.get("domain", "land"))
	if dom == "sea":
		dom_pill_lbl.text = "水师"
		_set_pill_style(dom_pill, Color(0.12, 0.30, 0.34, 0.95), SongTheme.COL_CELADON)
	elif dom == "air":
		dom_pill_lbl.text = "飞艇"
		_set_pill_style(dom_pill, Color(0.46, 0.32, 0.12, 0.95), SongTheme.COL_GOLD_BRIGHT)
	else:
		dom_pill_lbl.text = "陆军"
		_set_pill_style(dom_pill, Color(0.48, 0.12, 0.11, 0.95), SongTheme.COL_GOLD)

	var uname: String = str(info.get("name", "大宋军团"))
	var hp: int = int(info.get("hp", 100))
	var max_hp: int = maxi(1, int(info.get("max_hp", 100)))
	var atk: int = int(info.get("atk", 20))
	var def_val: int = int(info.get("def", 15))
	var mp: int = int(info.get("mp", 2))
	var rng: int = int(info.get("rng", 1))
	var supplied: bool = bool(info.get("supplied", true))
	var moved: bool = bool(info.get("moved", false))
	var acted: bool = bool(info.get("acted", false))
	var can_undo: bool = bool(info.get("can_undo", false))
	var upg_name: String = str(info.get("upgrade_name", ""))
	var terrain: String = str(info.get("terrain", "平原"))
	var enemies_in_rng: int = int(info.get("enemies_in_range", 0))

	unit_title_lbl.text = uname

	if acted:
		state_pill_lbl.text = "已行动"
		state_pill_lbl.add_theme_color_override("font_color", Color(0.76, 0.78, 0.82))
		_set_pill_style(state_pill, Color(0.18, 0.19, 0.22, 0.92), Color(0.46, 0.48, 0.52, 0.75))
	elif moved:
		state_pill_lbl.text = "可攻击"
		state_pill_lbl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
		_set_pill_style(state_pill, Color(0.42, 0.30, 0.10, 0.95), SongTheme.COL_GOLD_BRIGHT)
	else:
		state_pill_lbl.text = "待命"
		state_pill_lbl.add_theme_color_override("font_color", Color(0.68, 0.98, 0.76))
		_set_pill_style(state_pill, Color(0.12, 0.34, 0.22, 0.95), Color(0.42, 0.84, 0.56))

	hp_bar.max_value = float(max_hp)
	hp_bar.value = float(hp)
	var ratio: float = float(hp) / float(max_hp)
	if ratio >= 0.65:
		hp_fill_style.bg_color = Color(0.26, 0.78, 0.44, 1.0)
	elif ratio >= 0.35:
		hp_fill_style.bg_color = Color(0.92, 0.70, 0.22, 1.0)
	else:
		hp_fill_style.bg_color = Color(0.90, 0.26, 0.22, 1.0)

	unit_hp_lbl.text = "%d/%d" % [hp, max_hp]
	if supplied:
		supply_lbl.text = "粮通"
		supply_lbl.add_theme_color_override("font_color", Color(0.58, 0.96, 0.68))
		supply_chip.tooltip_text = "粮道畅通：回合结束自动补给 +15 兵力"
	else:
		supply_lbl.text = "断粮"
		supply_lbl.add_theme_color_override("font_color", Color(1.0, 0.48, 0.40))
		supply_chip.tooltip_text = "孤军断粮：攻击力 -20%，请速接通补给线"

	(_stat_val_lbls["atk"] as Label).text = "%d" % atk
	(_stat_val_lbls["def"] as Label).text = "%d" % def_val
	(_stat_val_lbls["mp"] as Label).text = "移%d" % mp
	(_stat_val_lbls["rng"] as Label).text = "射%d" % rng

	terrain_pill_lbl.text = terrain
	enemy_pill.visible = (enemies_in_rng > 0)
	enemy_pill_lbl.text = "敌 %d" % enemies_in_rng

	if not upg_name.is_empty():
		btn_upgrade.text = "换装·%s" % upg_name
		btn_upgrade.tooltip_text = "按快捷键 G 升级换装为【%s】（保留老兵星级）" % upg_name
		btn_upgrade.disabled = false
	else:
		btn_upgrade.text = "已达顶配"
		btn_upgrade.tooltip_text = "当前军团已装备本时代最高级兵装"
		btn_upgrade.disabled = true

	btn_resupply.disabled = acted or hp >= max_hp
	btn_undo.disabled = not can_undo
	btn_wait.disabled = acted
	unit_card.visible = true

func hide_unit() -> void:
	unit_card.visible = false

func append_log(entry: String) -> void:
	if entry.is_empty():
		return
	log_entries.append(entry)
	while log_entries.size() > MAX_LOG_LINES:
		log_entries.pop_front()
	log_lbl.text = "\n".join(log_entries)
