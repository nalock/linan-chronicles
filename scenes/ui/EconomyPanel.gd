extends PanelContainer
## 《临安风云：山河与沧溟》内政 2.0 · 户部总署（6 大核心州府建设/知府/赈灾、盐铁茶专卖、会子通胀、皇城扩建与北方光复）

var summary_lbl: RichTextLabel
var tax_lbl: Label
var tax_slider: HSlider
var prov_list_box: VBoxContainer
var prov_detail_box: VBoxContainer
var monopoly_box: VBoxContainer
var northern_box: VBoxContainer
var goods_box: VBoxContainer
var palace_box: VBoxContainer
var selected_prov_id: String = "linan"

func _ready() -> void:
	position = Vector2(70, 56)
	size = Vector2(1140, 610)
	visible = false

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	add_child(root)

	var top := HBoxContainer.new()
	var title := Label.new()
	title.text = "💰 大宋户部总署 · 核心州府建设 · 盐铁茶专卖 · 会子金融"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(title)
	var close_btn := Button.new()
	close_btn.text = "关闭 [ESC]"
	SongTheme.style_button(close_btn, "ink")
	close_btn.pressed.connect(func(): visible = false)
	top.add_child(close_btn)
	root.add_child(top)

	summary_lbl = RichTextLabel.new()
	summary_lbl.bbcode_enabled = true
	summary_lbl.custom_minimum_size = Vector2(0, 86)
	root.add_child(summary_lbl)

	# 税率与会子调控栏
	var ctrl_row := HBoxContainer.new()
	ctrl_row.add_theme_constant_override("separation", 8)
	tax_lbl = Label.new()
	tax_lbl.custom_minimum_size = Vector2(140, 0)
	ctrl_row.add_child(tax_lbl)

	tax_slider = HSlider.new()
	tax_slider.min_value = 10.0
	tax_slider.max_value = 35.0
	tax_slider.step = 1.0
	tax_slider.custom_minimum_size = Vector2(170, 0)
	tax_slider.value_changed.connect(func(v: float):
		GameState.tax_rate = v / 100.0
		tax_lbl.text = "综合税率：%.0f%%" % v
	)
	ctrl_row.add_child(tax_slider)

	var btn_issue := Button.new()
	btn_issue.text = "紧急增发会子 (+600银/-14信用)"
	SongTheme.style_button(btn_issue, "ink")
	btn_issue.pressed.connect(func(): GameState.issue_huizi_emergency(); refresh())
	ctrl_row.add_child(btn_issue)

	var btn_stab := Button.new()
	btn_stab.text = "实银收兑旧会子 (-350银/+15信用)"
	SongTheme.style_button(btn_stab, "gold")
	btn_stab.pressed.connect(func(): GameState.stabilize_huizi(); refresh())
	ctrl_row.add_child(btn_stab)
	root.add_child(ctrl_row)

	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(tabs)

	# Tab 1: 6 大核心州府分城治理
	var prov_split := HBoxContainer.new()
	prov_split.name = "🏯 核心州府治理"
	prov_split.add_theme_constant_override("separation", 10)
	var pl_scroll := ScrollContainer.new()
	pl_scroll.custom_minimum_size = Vector2(270, 0)
	prov_list_box = VBoxContainer.new()
	prov_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prov_list_box.add_theme_constant_override("separation", 6)
	pl_scroll.add_child(prov_list_box)
	prov_split.add_child(pl_scroll)

	var pd_scroll := ScrollContainer.new()
	pd_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prov_detail_box = VBoxContainer.new()
	prov_detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prov_detail_box.add_theme_constant_override("separation", 8)
	pd_scroll.add_child(prov_detail_box)
	prov_split.add_child(pd_scroll)
	tabs.add_child(prov_split)

	# Tab 2: 盐铁茶专卖与会子通胀
	var m_scroll := ScrollContainer.new()
	m_scroll.name = "⚖️ 盐铁茶专卖"
	monopoly_box = VBoxContainer.new()
	monopoly_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	monopoly_box.add_theme_constant_override("separation", 10)
	m_scroll.add_child(monopoly_box)
	tabs.add_child(m_scroll)

	# Tab 3: 皇城扩建
	var p_scroll := ScrollContainer.new()
	p_scroll.name = "🏛️ 皇城扩建"
	palace_box = VBoxContainer.new()
	palace_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	palace_box.add_theme_constant_override("separation", 6)
	p_scroll.add_child(palace_box)
	tabs.add_child(p_scroll)

	# Tab 4: 北方名城复苏
	var n_scroll := ScrollContainer.new()
	n_scroll.name = "🚩 北方名城复苏"
	northern_box = VBoxContainer.new()
	northern_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	n_scroll.add_child(northern_box)
	tabs.add_child(n_scroll)

	# Tab 5: 欧亚非商路
	var g_scroll := ScrollContainer.new()
	g_scroll.name = "🚢 欧亚非商路"
	goods_box = VBoxContainer.new()
	goods_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g_scroll.add_child(goods_box)
	tabs.add_child(g_scroll)

	EventBus.state_changed.connect(func(): if visible: refresh())

func refresh() -> void:
	var r := GameState.last_monthly_report
	var inf_txt := "[color=#ff7766]通胀 +%.0f%%（会子跌破45！）[/color]" % (GameState.inflation_rate * 100.0) if GameState.inflation_rate > 0.001 else "[color=#88ddaa]币值稳定（0%通胀）[/color]"
	summary_lbl.text = (
		"[b]国库实银：%d 贯[/b] | 会子信用：%d/100（%s） | 贪腐：%.0f%% | 精力：%d/%d\n"
		+ "上月收支：田赋 +%d | 商路 +%d | 朝贡 +%d | 军费 -%d => [b]基础结余 %+d 贯[/b]（另含 6 大州府与专卖月产）\n"
		+ "战略军工库存：🌾粮草 %d | ⛏️精铁 %d | 🪨煤炭 %d | 💣火药 %d | 🐎战马 %d | 🪵珍木 %d"
	) % [
		GameState.silver, GameState.huizi_credit, inf_txt, GameState.corruption * 100.0,
		GameState.emperor_energy, GameState.max_emperor_energy,
		int(r.get("tax", 0)), int(r.get("trade", 0)), int(r.get("tribute", 0)), int(r.get("upkeep", 0)), int(r.get("net", 0)),
		int(GameState.resources["food"]), int(GameState.resources["iron"]), int(GameState.resources["coal"]),
		int(GameState.resources["gunpowder"]), int(GameState.resources["horses"]), int(GameState.resources["timber"])
	]
	tax_slider.set_value_no_signal(round(GameState.tax_rate * 100.0))
	tax_lbl.text = "综合税率：%.0f%%" % round(GameState.tax_rate * 100.0)
	_rebuild_provinces()
	_rebuild_monopolies()
	_rebuild_palace_upgrades()
	_rebuild_northern()
	_rebuild_goods()

func _rebuild_provinces() -> void:
	for ch in prov_list_box.get_children(): ch.queue_free()
	for ch in prov_detail_box.get_children(): ch.queue_free()

	if GameState.provinces.is_empty():
		return
	if not GameState.provinces.has(selected_prov_id):
		selected_prov_id = str(GameState.provinces.keys()[0])

	for pid in GameState.provinces:
		var p: Dictionary = GameState.provinces[pid]
		var dis: String = str(p.get("disaster", ""))
		var dis_tag := " ⚠️" + dis if not dis.is_empty() else ""
		var proj: Dictionary = p.get("project", {})
		var proj_tag := " 🏗️%.0f%%" % float(proj.get("progress", 0.0)) if not proj.is_empty() else ""
		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 56)
		btn.text = "%s%s%s\n人口:%d万 | 民心:%d" % [str(p["name"]), dis_tag, proj_tag, int(p["pop"]), int(p["order"])]
		SongTheme.style_button(btn, "crimson" if str(pid) == selected_prov_id else "ink")
		var key_p: String = str(pid)
		btn.pressed.connect(func():
			selected_prov_id = key_p
			refresh()
		)
		prov_list_box.add_child(btn)

	# 右侧选中州府详情
	var cur: Dictionary = GameState.provinces[selected_prov_id]
	var head_card := PanelContainer.new()
	head_card.add_theme_stylebox_override("panel", SongTheme.make_parchment_panel())
	var hvb := VBoxContainer.new()
	hvb.add_theme_constant_override("separation", 6)
	head_card.add_child(hvb)

	var gov_id: String = str(cur.get("governor_id", ""))
	var gov_txt := "暂缺（效率 96%）"
	if not gov_id.is_empty():
		var go: Dictionary = GameState.get_official_by_id(gov_id)
		if not go.is_empty():
			gov_txt = "知府【%s】（政务 %d）" % [str(go["name"]), int(go.get("admin", 75))]

	var t_lbl := Label.new()
	t_lbl.text = "🏯 %s — %s" % [str(cur["name"]), str(cur["specialty"])]
	t_lbl.add_theme_font_size_override("font_size", 18)
	t_lbl.add_theme_color_override("font_color", Color(0.46, 0.11, 0.09))
	hvb.add_child(t_lbl)

	var s_lbl := Label.new()
	s_lbl.text = "人口：%d 万  |  民心：%d/100  |  %s" % [int(cur["pop"]), int(cur["order"]), gov_txt]
	s_lbl.add_theme_color_override("font_color", SongTheme.COL_TEXT_INK)
	hvb.add_child(s_lbl)

	# 天灾警报与开仓赈灾按钮
	var dis_now: String = str(cur.get("disaster", ""))
	if not dis_now.is_empty():
		var drow := HBoxContainer.new()
		var dlbl := Label.new()
		dlbl.text = "⚠️ 急报：本州正遭遇【%s】，产出锐减 45% 且民心持续下滑！" % dis_now
		dlbl.add_theme_color_override("font_color", Color(0.75, 0.08, 0.08))
		dlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var dbtn := Button.new()
		dbtn.text = "🌾 开仓赈灾 (-160银 -140粮 -1精)"
		SongTheme.style_button(dbtn, "crimson")
		var pid_rel: String = selected_prov_id
		dbtn.pressed.connect(func(): GameState.relieve_province_disaster(pid_rel); refresh())
		drow.add_child(dlbl); drow.add_child(dbtn)
		hvb.add_child(drow)

	# 正在进行的自动建设进度
	var cur_proj: Dictionary = cur.get("project", {})
	if not cur_proj.is_empty():
		var plbl := Label.new()
		plbl.text = "🏗️ 在建工程：【%s】当前进度 %.0f%%（每月由知府与工部尚书自动推进）" % [str(cur_proj["name"]), float(cur_proj["progress"])]
		plbl.add_theme_color_override("font_color", Color(0.15, 0.42, 0.22))
		hvb.add_child(plbl)

	prov_detail_box.add_child(head_card)

	# 知府委任行
	var gov_row := HBoxContainer.new()
	gov_row.add_theme_constant_override("separation", 6)
	var g_cap := Label.new()
	g_cap.text = "委任知府："
	g_cap.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	gov_row.add_child(g_cap)
	var max_show := mini(GameState.officials.size(), 6)
	for oi in range(max_show):
		var o: Dictionary = GameState.officials[oi]
		var oid: String = str(o["id"])
		var gb := Button.new()
		gb.text = "%s(政%d)" % [str(o["name"]), int(o.get("admin", 75))]
		SongTheme.style_button(gb, "gold" if oid == gov_id else "ink")
		var pid_g: String = selected_prov_id
		gb.pressed.connect(func(): GameState.assign_province_governor(pid_g, oid); refresh())
		gov_row.add_child(gb)
	prov_detail_box.add_child(gov_row)

	# 5 大州府设施升级
	var blds: Dictionary = cur["buildings"]
	for bk in DomesticSystem.BUILDING_DEFS:
		var bdef: Dictionary = DomesticSystem.BUILDING_DEFS[bk]
		var lv: int = int(blds.get(bk, 1))
		var cost_s: int = int(bdef["cost"]) + (lv - 1) * 70
		var cost_t: int = int(bdef["timber"]) + (lv - 1) * 10
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", SongTheme.make_lacquer_panel(0.92))
		var row := HBoxContainer.new()
		card.add_child(row)
		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var bl := Label.new()
		bl.text = "%s — Lv.%d / 5" % [str(bdef["name"]), lv]
		bl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
		var dl := Label.new()
		dl.text = str(bdef["desc"])
		dl.add_theme_font_size_override("font_size", 12)
		dl.add_theme_color_override("font_color", SongTheme.COL_TEXT_SUB)
		info.add_child(bl); info.add_child(dl)
		row.add_child(info)

		var b_up := Button.new()
		b_up.custom_minimum_size = Vector2(210, 38)
		if lv >= 5:
			b_up.text = "✅ 已达 5 级巅峰"
			b_up.disabled = true
		elif not cur_proj.is_empty():
			b_up.text = "⏳ 本城已有工程在建"
			b_up.disabled = true
		else:
			b_up.text = "兴建 Lv.%d (-%d银 -%d木 -1精)" % [lv + 1, cost_s, cost_t]
			SongTheme.style_button(b_up, "celadon")
			var pid_b: String = selected_prov_id
			var bk_key: String = str(bk)
			b_up.pressed.connect(func(): GameState.start_province_build(pid_b, bk_key); refresh())
		row.add_child(b_up)
		prov_detail_box.add_child(card)

func _rebuild_monopolies() -> void:
	for ch in monopoly_box.get_children(): ch.queue_free()

	var tip := Label.new()
	tip.text = "⚖️ 盐铁茶官营专卖政策（影响每月实银、军工矿产、战马与州府民心）："
	tip.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	monopoly_box.add_child(tip)

	for mk in DomesticSystem.MONOPOLY_DEFS:
		var mdef: Dictionary = DomesticSystem.MONOPOLY_DEFS[mk]
		var is_state: bool = bool(GameState.monopolies.get(mk, false))
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", SongTheme.make_lacquer_panel(0.92))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tl := Label.new()
		tl.text = "【%s】当前方针：%s" % [str(mdef["name"]), "官营专卖" if is_state else "通商惠民"]
		tl.add_theme_font_size_override("font_size", 16)
		tl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
		var dl := Label.new()
		dl.text = ("官营效果：" + str(mdef["state_desc"]) + "\n通商效果：" + str(mdef["free_desc"]))
		dl.add_theme_font_size_override("font_size", 13)
		dl.add_theme_color_override("font_color", SongTheme.COL_TEXT_SUB)
		info.add_child(tl); info.add_child(dl)
		row.add_child(info)

		var btn := Button.new()
		btn.text = "切换为【通商惠民】" if is_state else "切换为【官营专卖】"
		btn.custom_minimum_size = Vector2(176, 42)
		SongTheme.style_button(btn, "celadon" if is_state else "crimson")
		var key_m: String = str(mk)
		btn.pressed.connect(func(): GameState.toggle_monopoly(key_m); refresh())
		row.add_child(btn)
		monopoly_box.add_child(card)

func _rebuild_northern() -> void:
	for ch in northern_box.get_children(): ch.queue_free()
	if GameState.northern_cities.is_empty():
		var tip := Label.new()
		tip.text = "尚未收复北方古都（汴京/洛阳/长安/太原/大都）。请在【世界战略大地图】调遣大宋三军北伐克复中原，即可开启北方名城四阶段自动复苏！"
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
	for ch in palace_box.get_children(): ch.queue_free()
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
			SongTheme.style_button(btn, "gold")
			btn.pressed.connect(func(): GameState.upgrade_palace_wing(key, int(w[2]), int(w[3])); refresh())
		row.add_child(btn)
		palace_box.add_child(row)

func _rebuild_goods() -> void:
	for ch in goods_box.get_children(): ch.queue_free()
	var goods_tbl: Dictionary = GameState.game_data.get("city_goods", {})
	for cid in goods_tbl:
		var g: Dictionary = goods_tbl[cid]
		var lbl := Label.new()
		lbl.text = "🚢 %s：%s（基础商路价值 +%d 贯/月）" % [str(cid), str(g.get("name", "")), int(g.get("value", 40))]
		goods_box.add_child(lbl)
