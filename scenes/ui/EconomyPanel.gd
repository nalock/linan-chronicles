extends PanelContainer
## 模块 E：全帝国财政、会子金融引擎、78城特产商路与北方收复名城复苏面板

var summary_lbl: RichTextLabel
var tax_lbl: Label
var tax_slider: HSlider
var northern_box: VBoxContainer
var goods_box: VBoxContainer
var palace_box: VBoxContainer

func _ready() -> void:
	position = Vector2(90, 64)
	size = Vector2(1100, 590)
	visible = false

	var root := VBoxContainer.new()
	add_child(root)

	var top := HBoxContainer.new()
	var title := Label.new()
	title.text = "💰 大宋户部总署 · 会子金融 · 78城特产商路 · 北方名城复兴"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "关闭 [ESC]"
	close_btn.pressed.connect(func(): visible = false)
	top.add_child(close_btn)
	root.add_child(top)

	summary_lbl = RichTextLabel.new()
	summary_lbl.bbcode_enabled = true
	summary_lbl.custom_minimum_size = Vector2(0, 115)
	root.add_child(summary_lbl)

	# 税率与会子调控栏
	var ctrl_row := HBoxContainer.new()
	tax_lbl = Label.new()
	tax_lbl.custom_minimum_size = Vector2(160, 0)
	ctrl_row.add_child(tax_lbl)

	tax_slider = HSlider.new()
	tax_slider.min_value = 10.0
	tax_slider.max_value = 35.0
	tax_slider.step = 1.0
	tax_slider.custom_minimum_size = Vector2(180, 0)
	tax_slider.value_changed.connect(func(v: float):
		GameState.tax_rate = v / 100.0
		tax_lbl.text = "综合税率：%.0f%%" % v
	)
	ctrl_row.add_child(tax_slider)

	var btn_issue := Button.new()
	btn_issue.text = "紧急增发会子 (+600银/-14信用)"
	btn_issue.pressed.connect(func(): GameState.issue_huizi_emergency(); refresh())
	ctrl_row.add_child(btn_issue)

	var btn_stab := Button.new()
	btn_stab.text = "实银收兑旧会子 (-350银/+15信用)"
	btn_stab.pressed.connect(func(): GameState.stabilize_huizi(); refresh())
	ctrl_row.add_child(btn_stab)
	root.add_child(ctrl_row)

	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(tabs)

	var n_scroll := ScrollContainer.new()
	n_scroll.name = "🏯 北方收复名城复苏与知府委任"
	northern_box = VBoxContainer.new()
	northern_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n_scroll.add_child(northern_box)
	tabs.add_child(n_scroll)

	var p_scroll := ScrollContainer.new()
	p_scroll.name = "🏛️ 凤凰山皇城六大扩建工程"
	palace_box = VBoxContainer.new()
	palace_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p_scroll.add_child(palace_box)
	tabs.add_child(p_scroll)

	var g_scroll := ScrollContainer.new()
	g_scroll.name = "🚢 欧亚非名城特产与商路台账"
	goods_box = VBoxContainer.new()
	goods_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g_scroll.add_child(goods_box)
	tabs.add_child(g_scroll)

	EventBus.state_changed.connect(func(): if visible: refresh())

func refresh() -> void:
	var r := GameState.last_monthly_report
	summary_lbl.text = (
		"[b]国库实银：%d 贯[/b] | 会子信用：%d/100 | 隐藏贪腐：%.0f%% | 临安繁荣：%.1f%% | 当前都城：%s\n"
		+ "上月收支：田赋商税 +%d | 海陆商路 +%d（畅通 %d / 受阻 %d） | 朝贡 +%d | 三军军费 -%d => [b]月净结余 %+d 贯[/b]\n"
		+ "六大战略资源：粮草 %d | 精铁 %d | 煤炭 %d | 火药 %d | 战马 %d | 珍木 %d"
	) % [
		GameState.silver, GameState.huizi_credit, GameState.corruption * 100.0,
		GameState.city_prosperity, GameState.current_capital,
		int(r.get("tax", 0)), int(r.get("trade", 0)), int(r.get("active_routes", 0)), int(r.get("blocked_routes", 0)),
		int(r.get("tribute", 0)), int(r.get("upkeep", 0)), int(r.get("net", 0)),
		int(GameState.resources["food"]), int(GameState.resources["iron"]), int(GameState.resources["coal"]),
		int(GameState.resources["gunpowder"]), int(GameState.resources["horses"]), int(GameState.resources["timber"])
	]
	tax_slider.set_value_no_signal(round(GameState.tax_rate * 100.0))
	tax_lbl.text = "综合税率：%.0f%%" % round(GameState.tax_rate * 100.0)
	_rebuild_northern()
	_rebuild_palace_upgrades()
	_rebuild_goods()

func _rebuild_northern() -> void:
	for ch in northern_box.get_children():
		ch.queue_free()
	if GameState.northern_cities.is_empty():
		var tip := Label.new()
		tip.text = "尚未收复北方古都（汴京/洛阳/长安/太原/大都）。请在【HD-2D 世界舆图】调遣大宋三军北伐克复中原，即可开启北方名城四阶段自动复苏与汴京新大内重建！"
		tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		northern_box.add_child(tip)
		return
	var stage_names := ["", "Ⅰ·军管清墟", "Ⅱ·移民垦荒", "Ⅲ·坊市复兴", "Ⅳ·北方重镇/新都"]
	var govs := ["孟珙", "余玠", "陆秀夫", "文天祥", "秦九韶"]
	for cid in GameState.northern_cities:
		var nc: Dictionary = GameState.northern_cities[cid]
		var stg := int(nc["stage"])
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "🏯 %s | 阶段：%s (%.0f%%) | 知府：%s" % [
			nc["name"], stage_names[clampi(stg, 1, 4)], float(nc["progress"]),
			str(nc["governor"]) if str(nc["governor"]) != "" else "未委任"
		]
		row.add_child(lbl)
		for gname in govs:
			var b := Button.new()
			b.text = "委任" + gname
			b.pressed.connect(func(): GameState.assign_northern_governor(cid, gname); refresh())
			row.add_child(b)
		northern_box.add_child(row)

	if GameState.northern_palace_rebuilt:
		var cap_btn := Button.new()
		cap_btn.text = "👑 切换都城皇宫场景（当前：%s → 切换临安/汴京新大内）" % GameState.current_capital
		cap_btn.pressed.connect(func():
			GameState.current_capital = "临安" if GameState.current_capital == "汴京" else "汴京"
			EventBus.toast_message.emit("👑 圣驾已移驻【%s大内皇宫】！" % GameState.current_capital)
			EventBus.state_changed.emit()
		)
		northern_box.add_child(cap_btn)

func _rebuild_palace_upgrades() -> void:
	for ch in palace_box.get_children():
		ch.queue_free()
	var wings := [
		["geology_hall", "天工格物阁（科研产出+14/级）", 300, 40],
		["war_room", "枢密院天下沙盘殿（北伐指挥）", 260, 35],
		["harem_wings", "六宫别院与尚书房（后宫与皇子）", 240, 35],
		["garden_med", "后苑御花园与太医院（龙体健康）", 220, 30],
		["foreign_hall", "万邦鸿胪奇珍殿（外贸与外交）", 320, 45],
		["airship_tower", "皇家天工飞艇起降高塔（3级起飞飞艇）", 420, 60],
	]
	for w in wings:
		var key := str(w[0])
		var lv := int(GameState.palace_levels.get(key, 0))
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "%s — 当前等级 Lv.%d / 3" % [str(w[1]), lv]
		row.add_child(lbl)
		var btn := Button.new()
		btn.custom_minimum_size = Vector2(180, 30)
		if lv >= 3:
			btn.text = "✅ 已达帝国奇观"
			btn.disabled = true
		else:
			btn.text = "扩建 (-%d银 / -%d木)" % [int(w[2]), int(w[3])]
			btn.pressed.connect(func(): GameState.upgrade_palace_wing(key, int(w[2]), int(w[3])); refresh())
		row.add_child(btn)
		palace_box.add_child(row)

func _rebuild_goods() -> void:
	for ch in goods_box.get_children():
		ch.queue_free()
	var tbl: Dictionary = GameState.game_data.get("city_goods", {})
	for cid in tbl:
		var item: Dictionary = tbl[cid]
		var city_owner := str(GameState.city_owners.get(cid, "外国"))
		var lbl := Label.new()
		lbl.text = "• %s | 特产：%s | 贸易基础值：%d | 当前控制：%s" % [
			cid.to_upper(), str(item["good"]), int(item["value"]),
			"大宋（已接入商网）" if city_owner == "song" else city_owner
		]
		lbl.modulate = Color(0.65, 0.96, 0.72) if city_owner == "song" else Color(0.82, 0.80, 0.78)
		goods_box.add_child(lbl)
