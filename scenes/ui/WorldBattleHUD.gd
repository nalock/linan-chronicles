extends Control
## 《临安风云：山河与沧溟》大地图战略战斗 HUD
## - 左下角（工具栏上方）：选中部队战术卡（血条/攻防移射/地形/补给线/换装/补员/撤回/待命）
## - 右下角（回合结束按钮上方）：前线战报滚动日志

var world_map_ref: Node = null

var unit_card: PanelContainer
var unit_title_lbl: Label
var unit_state_lbl: Label
var hp_bar: ProgressBar
var hp_fill_style: StyleBoxFlat
var unit_hp_lbl: Label
var unit_supply_lbl: Label
var unit_stats_lbl: Label
var btn_upgrade: Button
var btn_resupply: Button
var btn_undo: Button
var btn_wait: Button

var log_card: PanelContainer
var log_lbl: Label
var log_entries: Array[String] = []
const MAX_LOG_LINES := 5

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_unit_card()
	_build_log_card()

func bind_world_map(wmap: Node) -> void:
	world_map_ref = wmap

func _make_style(bg_col: Color, border_col: Color, bw: int = 2, radius: int = 8) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.border_width_left = bw
	sb.border_width_right = bw
	sb.border_width_top = bw
	sb.border_width_bottom = bw
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	return sb

func _build_unit_card() -> void:
	unit_card = PanelContainer.new()
	unit_card.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	unit_card.offset_left = 14
	unit_card.offset_right = 464
	unit_card.offset_top = -224
	unit_card.offset_bottom = -56
	unit_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	unit_card.visible = false
	unit_card.add_theme_stylebox_override("panel", _make_style(Color(0.07, 0.09, 0.13, 0.93), Color(0.86, 0.70, 0.30), 2, 8))
	add_child(unit_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 5)
	unit_card.add_child(vb)

	# 第一行：部队名称 + 行动状态
	var top_row := HBoxContainer.new()
	unit_title_lbl = Label.new()
	unit_title_lbl.add_theme_font_size_override("font_size", 15)
	unit_title_lbl.modulate = Color(1.0, 0.90, 0.54)
	unit_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(unit_title_lbl)

	unit_state_lbl = Label.new()
	unit_state_lbl.add_theme_font_size_override("font_size", 13)
	top_row.add_child(unit_state_lbl)
	vb.add_child(top_row)

	# 第二行：兵力进度条 + 数值 + 补给状态
	var hp_row := HBoxContainer.new()
	hp_row.add_theme_constant_override("separation", 8)

	hp_bar = ProgressBar.new()
	hp_bar.custom_minimum_size = Vector2(150, 16)
	hp_bar.show_percentage = false
	var hp_bg := StyleBoxFlat.new()
	hp_bg.bg_color = Color(0.14, 0.16, 0.20, 1.0)
	hp_bg.corner_radius_top_left = 4
	hp_bg.corner_radius_top_right = 4
	hp_bg.corner_radius_bottom_left = 4
	hp_bg.corner_radius_bottom_right = 4
	hp_fill_style = StyleBoxFlat.new()
	hp_fill_style.bg_color = Color(0.28, 0.80, 0.44, 1.0)
	hp_fill_style.corner_radius_top_left = 4
	hp_fill_style.corner_radius_top_right = 4
	hp_fill_style.corner_radius_bottom_left = 4
	hp_fill_style.corner_radius_bottom_right = 4
	hp_bar.add_theme_stylebox_override("background", hp_bg)
	hp_bar.add_theme_stylebox_override("fill", hp_fill_style)
	hp_row.add_child(hp_bar)

	unit_hp_lbl = Label.new()
	unit_hp_lbl.add_theme_font_size_override("font_size", 13)
	unit_hp_lbl.modulate = Color(0.95, 0.95, 0.90)
	hp_row.add_child(unit_hp_lbl)

	unit_supply_lbl = Label.new()
	unit_supply_lbl.add_theme_font_size_override("font_size", 12)
	unit_supply_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	unit_supply_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	hp_row.add_child(unit_supply_lbl)
	vb.add_child(hp_row)

	# 第三行：攻防移射、地形与射程内敌标
	unit_stats_lbl = Label.new()
	unit_stats_lbl.add_theme_font_size_override("font_size", 13)
	unit_stats_lbl.modulate = Color(0.84, 0.92, 0.96)
	unit_stats_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(unit_stats_lbl)

	# 第四行：战术指令按钮
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 6)

	btn_upgrade = Button.new()
	btn_upgrade.text = "⬆️ 换装(G)"
	btn_upgrade.pressed.connect(func():
		EventBus.sound_requested.emit("click")
		if world_map_ref and world_map_ref.has_method("upgrade_selected_unit"):
			world_map_ref.call("upgrade_selected_unit")
	)
	btn_row.add_child(btn_upgrade)

	btn_resupply = Button.new()
	btn_resupply.text = "🏥 补员(-60银)"
	btn_resupply.pressed.connect(func():
		EventBus.sound_requested.emit("click")
		if world_map_ref and world_map_ref.has_method("resupply_selected_unit"):
			world_map_ref.call("resupply_selected_unit")
	)
	btn_row.add_child(btn_resupply)

	btn_undo = Button.new()
	btn_undo.text = "↩️ 撤回行军"
	btn_undo.pressed.connect(func():
		EventBus.sound_requested.emit("click")
		if world_map_ref and world_map_ref.has_method("undo_selected_move"):
			world_map_ref.call("undo_selected_move")
	)
	btn_row.add_child(btn_undo)

	btn_wait = Button.new()
	btn_wait.text = "✅ 待命"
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
	log_card.offset_left = -384
	log_card.offset_right = -14
	log_card.offset_top = -252
	log_card.offset_bottom = -114
	log_card.grow_vertical = Control.GROW_DIRECTION_BEGIN
	log_card.add_theme_stylebox_override("panel", _make_style(Color(0.07, 0.09, 0.13, 0.88), Color(0.76, 0.60, 0.28), 2, 8))
	add_child(log_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 4)
	log_card.add_child(vb)

	var head := Label.new()
	head.text = "📜 前线战报日志"
	head.add_theme_font_size_override("font_size", 14)
	head.modulate = Color(1.0, 0.88, 0.52)
	vb.add_child(head)

	log_lbl = Label.new()
	log_lbl.add_theme_font_size_override("font_size", 12)
	log_lbl.modulate = Color(0.92, 0.92, 0.86)
	log_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	vb.add_child(log_lbl)

	append_log("💡 点击宋军军团行军/攻城，右键撤回，Tab 轮切未行动部队")

func show_unit(info: Dictionary) -> void:
	var dom := str(info.get("domain", "land"))
	var dom_icon := "🛡️ 陆军"
	if dom == "sea":
		dom_icon = "⚓ 水师"
	elif dom == "air":
		dom_icon = "✈️ 航空"

	var uname := str(info.get("name", "大宋军团"))
	var hp := int(info.get("hp", 100))
	var max_hp := maxi(1, int(info.get("max_hp", 100)))
	var atk := int(info.get("atk", 20))
	var def_val := int(info.get("def", 15))
	var mp := int(info.get("mp", 2))
	var rng := int(info.get("rng", 1))
	var supplied := bool(info.get("supplied", true))
	var moved := bool(info.get("moved", false))
	var acted := bool(info.get("acted", false))
	var can_undo := bool(info.get("can_undo", false))
	var upg_name := str(info.get("upgrade_name", ""))
	var terrain := str(info.get("terrain", "平原"))
	var enemies_in_rng := int(info.get("enemies_in_range", 0))

	unit_title_lbl.text = "%s · %s" % [dom_icon, uname]

	if acted:
		unit_state_lbl.text = "⚪ 本回合已行动"
		unit_state_lbl.modulate = Color(0.68, 0.72, 0.78)
	elif moved:
		unit_state_lbl.text = "🟡 已行军 · 可攻击"
		unit_state_lbl.modulate = Color(1.0, 0.86, 0.36)
	else:
		unit_state_lbl.text = "🟢 待命可出击"
		unit_state_lbl.modulate = Color(0.45, 0.96, 0.58)

	hp_bar.max_value = float(max_hp)
	hp_bar.value = float(hp)
	var ratio: float = float(hp) / float(max_hp)
	if ratio >= 0.65:
		hp_fill_style.bg_color = Color(0.26, 0.80, 0.44, 1.0)
	elif ratio >= 0.35:
		hp_fill_style.bg_color = Color(0.94, 0.72, 0.22, 1.0)
	else:
		hp_fill_style.bg_color = Color(0.92, 0.26, 0.22, 1.0)

	unit_hp_lbl.text = "兵力 %d/%d" % [hp, max_hp]
	if supplied:
		unit_supply_lbl.text = "✅ 粮道畅通 (+15/回合)"
		unit_supply_lbl.modulate = Color(0.55, 0.96, 0.66)
	else:
		unit_supply_lbl.text = "⚠️ 孤军断粮 (-20%攻)"
		unit_supply_lbl.modulate = Color(1.0, 0.48, 0.40)

	unit_stats_lbl.text = "⚔️ 攻:%d  🛡️ 防:%d  👢 移:%d  🎯 射:%d  |  ⛰️ 地形:%s  🔴 射程敌标:%d" % [
		atk, def_val, mp, rng, terrain, enemies_in_rng
	]

	if upg_name != "":
		btn_upgrade.text = "⬆️ 换装:%s" % upg_name
		btn_upgrade.disabled = false
	else:
		btn_upgrade.text = "⬆️ 已达顶配"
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
