extends PanelContainer
## 《临安风云：山河与沧溟》内政 2.0 · 户部总署（极简图标化宋风 UI）
## 核心州府建设/知府/赈灾、盐铁茶专卖、会子金融、皇城扩建、北方光复与欧亚商路

var _stat_lbls: Dictionary = {}
var _stat_nodes: Dictionary = {}
var _flow_lbl: Label
var tax_lbl: Label
var tax_slider: HSlider
var prov_list_box: VBoxContainer
var prov_detail_box: VBoxContainer
var monopoly_box: VBoxContainer
var northern_box: VBoxContainer
var goods_box: GridContainer
var palace_box: VBoxContainer
var selected_prov_id: String = "linan"

func _ready() -> void:
	position = Vector2(70, 56)
	size = Vector2(1140, 616)
	visible = false
	add_theme_stylebox_override("panel", SongTheme.make_lacquer_panel(0.96))

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	add_child(root)

	# 1. 顶部宋风眉栏：朱红印章 + 图标数字芯片 + 关闭钮
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 8)
	top.add_child(SongTheme.make_seal_badge("户部总署"))

	var chips_row := HBoxContainer.new()
	chips_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chips_row.add_theme_constant_override("separation", 6)
	var chip_specs: Array = [
		["silver", "icon_silver.png", Color(0.98, 0.88, 0.50), "国库实银（贯）"],
		["huizi", "icon_huizi.png", Color(0.68, 0.92, 0.86), "会子信用（低于45触发通胀）"],
		["corrupt", "icon_corruption.png", Color(0.96, 0.56, 0.48), "朝政贪腐率"],
		["energy", "icon_energy.png", Color(0.66, 0.94, 0.82), "圣躬精力"],
		["food", "icon_food.png", Color(0.86, 0.94, 0.58), "全国军粮库存"],
		["iron", "icon_iron.png", Color(0.80, 0.86, 0.94), "精铁库存"],
		["gunpowder", "icon_gunpowder.png", Color(0.98, 0.68, 0.46), "火药库存"],
		["net", "", Color(0.96, 0.92, 0.78), "上月基础财政结余（不含州府与专卖月产）"],
	]
	for spec in chip_specs:
		var key: String = str(spec[0])
		var chip := SongTheme.make_icon_chip(str(spec[1]), "--", spec[2] as Color, str(spec[3]), 18)
		chips_row.add_child(chip["node"] as PanelContainer)
		_stat_lbls[key] = chip["label"] as Label
		_stat_nodes[key] = chip["node"] as PanelContainer
	top.add_child(chips_row)

	var close_btn := Button.new()
	close_btn.text = "关闭 [ESC]"
	close_btn.custom_minimum_size = Vector2(94, 30)
	SongTheme.style_button(close_btn, "ink")
	close_btn.pressed.connect(func(): visible = false)
	top.add_child(close_btn)
	root.add_child(top)

	# 2. 紧凑财务/军工调控条（一行替代原多行文字墙）
	var ctrl_panel := PanelContainer.new()
	ctrl_panel.add_theme_stylebox_override("panel", SongTheme.make_panel_style(Color(0.10, 0.11, 0.15, 0.86), Color(0.62, 0.48, 0.24, 0.70), 1, 6, 10, 6))
	var ctrl_row := HBoxContainer.new()
	ctrl_row.add_theme_constant_override("separation", 10)
	ctrl_panel.add_child(ctrl_row)

	tax_lbl = Label.new()
	tax_lbl.custom_minimum_size = Vector2(88, 0)
	tax_lbl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	ctrl_row.add_child(tax_lbl)

	tax_slider = HSlider.new()
	tax_slider.min_value = 10.0
	tax_slider.max_value = 35.0
	tax_slider.step = 1.0
	tax_slider.custom_minimum_size = Vector2(140, 0)
	tax_slider.tooltip_text = "调整综合税率（10%~35%），过高会拖累州府民心"
	tax_slider.value_changed.connect(func(v: float):
		GameState.tax_rate = v / 100.0
		tax_lbl.text = "税率 %.0f%%" % v
	)
	ctrl_row.add_child(tax_slider)

	var btn_issue := Button.new()
	btn_issue.text = "增发会子 +600银"
	btn_issue.tooltip_text = "紧急增发会子：立得 600 贯实银，但会子信用 -14"
	SongTheme.style_button(btn_issue, "ink")
	btn_issue.pressed.connect(func(): GameState.issue_huizi_emergency(); refresh())
	ctrl_row.add_child(btn_issue)

	var btn_stab := Button.new()
	btn_stab.text = "收兑旧钞 +15信"
	btn_stab.tooltip_text = "实银收兑旧会子：消耗 350 贯实银，会子信用 +15"
	SongTheme.style_button(btn_stab, "gold")
	btn_stab.pressed.connect(func(): GameState.stabilize_huizi(); refresh())
	ctrl_row.add_child(btn_stab)

	_flow_lbl = Label.new()
	_flow_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_flow_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_flow_lbl.add_theme_font_size_override("font_size", 12)
	_flow_lbl.add_theme_color_override("font_color", SongTheme.COL_TEXT_SUB)
	ctrl_row.add_child(_flow_lbl)
	root.add_child(ctrl_panel)

	# 3. 极简无 Emoji 宋风分页
	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(tabs)

	# Tab 1: 州府治理
	var prov_split := HBoxContainer.new()
	prov_split.name = "州府治理"
	prov_split.add_theme_constant_override("separation", 10)
	var pl_scroll := ScrollContainer.new()
	pl_scroll.custom_minimum_size = Vector2(246, 0)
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

	# Tab 2: 盐铁茶专卖
	var m_scroll := ScrollContainer.new()
	m_scroll.name = "盐铁茶专卖"
	monopoly_box = VBoxContainer.new()
	monopoly_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	monopoly_box.add_theme_constant_override("separation", 8)
	m_scroll.add_child(monopoly_box)
	tabs.add_child(m_scroll)

	# Tab 3: 皇城扩建
	var p_scroll := ScrollContainer.new()
	p_scroll.name = "皇城扩建"
	palace_box = VBoxContainer.new()
	palace_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	palace_box.add_theme_constant_override("separation", 7)
	p_scroll.add_child(palace_box)
	tabs.add_child(p_scroll)

	# Tab 4: 北方复苏
	var n_scroll := ScrollContainer.new()
	n_scroll.name = "北方复苏"
	northern_box = VBoxContainer.new()
	northern_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	northern_box.add_theme_constant_override("separation", 8)
	n_scroll.add_child(northern_box)
	tabs.add_child(n_scroll)

	# Tab 5: 欧亚商路
	var g_scroll := ScrollContainer.new()
	g_scroll.name = "欧亚商路"
	goods_box = GridContainer.new()
	goods_box.columns = 3
	goods_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	goods_box.add_theme_constant_override("h_separation", 8)
	goods_box.add_theme_constant_override("v_separation", 8)
	g_scroll.add_child(goods_box)
	tabs.add_child(g_scroll)

	EventBus.state_changed.connect(func(): if visible: refresh())

func _make_progress_bar(val: float, max_v: float, fill_col: Color, width: float = 160.0) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.custom_minimum_size = Vector2(width, 14)
	pb.max_value = maxf(1.0, max_v)
	pb.value = clampf(val, 0.0, pb.max_value)
	pb.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.14, 0.14, 0.17, 0.92)
	bg.corner_radius_top_left = 4; bg.corner_radius_top_right = 4
	bg.corner_radius_bottom_left = 4; bg.corner_radius_bottom_right = 4
	var fl := StyleBoxFlat.new()
	fl.bg_color = fill_col
	fl.corner_radius_top_left = 4; fl.corner_radius_top_right = 4
	fl.corner_radius_bottom_left = 4; fl.corner_radius_bottom_right = 4
	pb.add_theme_stylebox_override("background", bg)
	pb.add_theme_stylebox_override("fill", fl)
	return pb

func refresh() -> void:
	var r: Dictionary = GameState.last_monthly_report
	var net_v: int = int(r.get("net", 0))
	var inf_pct: float = GameState.inflation_rate * 100.0

	(_stat_lbls["silver"] as Label).text = str(GameState.silver)
	var h_lbl: Label = _stat_lbls["huizi"] as Label
	h_lbl.text = "%d%s" % [GameState.huizi_credit, (" (+%.0f%%)" % inf_pct) if inf_pct > 0.1 else ""]
	h_lbl.add_theme_color_override("font_color", Color(1.0, 0.48, 0.40) if inf_pct > 0.1 else Color(0.68, 0.92, 0.86))
	(_stat_lbls["corrupt"] as Label).text = "%.0f%%" % (GameState.corruption * 100.0)
	(_stat_lbls["energy"] as Label).text = "%d/%d" % [GameState.emperor_energy, GameState.max_emperor_energy]
	(_stat_lbls["food"] as Label).text = str(int(GameState.resources["food"]))
	(_stat_lbls["iron"] as Label).text = str(int(GameState.resources["iron"]))
	(_stat_lbls["gunpowder"] as Label).text = str(int(GameState.resources["gunpowder"]))

	var net_lbl: Label = _stat_lbls["net"] as Label
	net_lbl.text = "月余 %+d" % net_v
	net_lbl.add_theme_color_override("font_color", Color(0.56, 0.94, 0.66) if net_v >= 0 else Color(1.0, 0.48, 0.42))
	var net_node: PanelContainer = _stat_nodes["net"] as PanelContainer
	net_node.tooltip_text = "上月收支明细：田赋 +%d | 商路 +%d | 朝贡 +%d | 军费 -%d" % [
		int(r.get("tax", 0)), int(r.get("trade", 0)), int(r.get("tribute", 0)), int(r.get("upkeep", 0))
	]

	_flow_lbl.text = "煤 %d  ·  马 %d  ·  木 %d  |  赋+%d 商+%d 贡+%d 军-%d" % [
		int(GameState.resources["coal"]), int(GameState.resources["horses"]), int(GameState.resources["timber"]),
		int(r.get("tax", 0)), int(r.get("trade", 0)), int(r.get("tribute", 0)), int(r.get("upkeep", 0))
	]

	tax_slider.set_value_no_signal(round(GameState.tax_rate * 100.0))
	tax_lbl.text = "税率 %.0f%%" % round(GameState.tax_rate * 100.0)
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
		var proj: Dictionary = p.get("project", {})
		var status_str := ""
		if not dis.is_empty():
			status_str = "  [灾:%s]" % dis
		elif not proj.is_empty():
			status_str = "  [建:%.0f%%]" % float(proj.get("progress", 0.0))

		var btn := Button.new()
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.custom_minimum_size = Vector2(0, 52)
		btn.text = "%s%s\n%d万口  ·  民心 %d" % [str(p["name"]), status_str, int(p["pop"]), int(p["order"])]
		SongTheme.style_button(btn, "crimson" if str(pid) == selected_prov_id else "ink")
		var key_p: String = str(pid)
		btn.pressed.connect(func():
			selected_prov_id = key_p
			refresh()
		)
		prov_list_box.add_child(btn)

	# 右侧选中州府详情：宣纸抬头卡
	var cur: Dictionary = GameState.provinces[selected_prov_id]
	var head_card := PanelContainer.new()
	head_card.add_theme_stylebox_override("panel", SongTheme.make_parchment_panel())
	var hvb := VBoxContainer.new()
	hvb.add_theme_constant_override("separation", 6)
	head_card.add_child(hvb)

	var gov_id: String = str(cur.get("governor_id", ""))
	var gov_txt := "知府：空缺"
	if not gov_id.is_empty():
		var go: Dictionary = GameState.get_official_by_id(gov_id)
		if not go.is_empty():
			gov_txt = "知府：%s (政%d)" % [str(go["name"]), int(go.get("admin", 75))]

	var htop := HBoxContainer.new()
	htop.add_theme_constant_override("separation", 8)
	var t_lbl := Label.new()
	t_lbl.text = str(cur["name"])
	t_lbl.add_theme_font_size_override("font_size", 19)
	t_lbl.add_theme_color_override("font_color", Color(0.46, 0.11, 0.09))
	htop.add_child(t_lbl)
	htop.add_child(SongTheme.make_tag_pill(str(cur["specialty"]), Color(0.48, 0.14, 0.12, 0.92), Color(1.0, 0.94, 0.80), Color(0.76, 0.56, 0.24)))

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	htop.add_child(spacer)

	htop.add_child(SongTheme.make_tag_pill("%d万口" % int(cur["pop"]), Color(0.18, 0.16, 0.14, 0.90), SongTheme.COL_GOLD_BRIGHT))
	htop.add_child(SongTheme.make_tag_pill("民心 %d" % int(cur["order"]), Color(0.14, 0.30, 0.24, 0.92), Color(0.84, 0.98, 0.88), SongTheme.COL_CELADON))
	htop.add_child(SongTheme.make_tag_pill(gov_txt, Color(0.24, 0.18, 0.12, 0.92), Color(0.98, 0.92, 0.78)))
	hvb.add_child(htop)

	# 天灾警报与一键赈灾
	var dis_now: String = str(cur.get("disaster", ""))
	if not dis_now.is_empty():
		var drow := HBoxContainer.new()
		drow.add_theme_constant_override("separation", 8)
		drow.add_child(SongTheme.make_tag_pill("天灾：%s" % dis_now, Color(0.66, 0.10, 0.09, 0.96), Color(1.0, 0.94, 0.86)))
		var dlbl := Label.new()
		dlbl.text = "产出 -45%，民心下滑"
		dlbl.add_theme_color_override("font_color", Color(0.68, 0.09, 0.08))
		dlbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var dbtn := Button.new()
		dbtn.text = "开仓赈灾 (-160银 -140粮)"
		dbtn.tooltip_text = "消耗 160 银、140 粮与 1 精力，立刻平息本州天灾并恢复民心"
		SongTheme.style_button(dbtn, "crimson")
		var pid_rel: String = selected_prov_id
		dbtn.pressed.connect(func(): GameState.relieve_province_disaster(pid_rel); refresh())
		drow.add_child(dlbl); drow.add_child(dbtn)
		hvb.add_child(drow)

	# 在建工程进度条
	var cur_proj: Dictionary = cur.get("project", {})
	if not cur_proj.is_empty():
		var prow := HBoxContainer.new()
		prow.add_theme_constant_override("separation", 8)
		prow.add_child(SongTheme.make_tag_pill("在建", Color(0.14, 0.34, 0.28, 0.95), Color(0.88, 0.98, 0.92), SongTheme.COL_CELADON))
		var plbl := Label.new()
		plbl.text = "%s  %.0f%%" % [str(cur_proj["name"]), float(cur_proj["progress"])]
		plbl.add_theme_color_override("font_color", SongTheme.COL_TEXT_INK)
		prow.add_child(plbl)
		prow.add_child(_make_progress_bar(float(cur_proj["progress"]), 100.0, Color(0.24, 0.64, 0.42), 200.0))
		hvb.add_child(prow)

	prov_detail_box.add_child(head_card)

	# 知府委任行
	var gov_row := HBoxContainer.new()
	gov_row.add_theme_constant_override("separation", 6)
	gov_row.add_child(SongTheme.make_tag_pill("委任知府", Color(0.24, 0.14, 0.10, 0.92), SongTheme.COL_GOLD_BRIGHT))
	var max_show := mini(GameState.officials.size(), 6)
	for oi in range(max_show):
		var o: Dictionary = GameState.officials[oi]
		var oid: String = str(o["id"])
		var gb := Button.new()
		gb.text = "%s · %d" % [str(o["name"]), int(o.get("admin", 75))]
		gb.tooltip_text = "委任 %s 出任知府（政务 %d），加速州府建设与税收" % [str(o["name"]), int(o.get("admin", 75))]
		SongTheme.style_button(gb, "gold" if oid == gov_id else "ink")
		var pid_g: String = selected_prov_id
		gb.pressed.connect(func(): GameState.assign_province_governor(pid_g, oid); refresh())
		gov_row.add_child(gb)
	prov_detail_box.add_child(gov_row)

	# 5 大州府设施升级卡
	var blds: Dictionary = cur["buildings"]
	for bk in DomesticSystem.BUILDING_DEFS:
		var bdef: Dictionary = DomesticSystem.BUILDING_DEFS[bk]
		var lv: int = int(blds.get(bk, 1))
		var cost_s: int = int(bdef["cost"]) + (lv - 1) * 70
		var cost_t: int = int(bdef["timber"]) + (lv - 1) * 10
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", SongTheme.make_panel_style(Color(0.11, 0.12, 0.16, 0.92), Color(0.62, 0.48, 0.24, 0.72), 1, 6, 10, 7))
		card.tooltip_text = str(bdef["desc"])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var bl := Label.new()
		bl.text = str(bdef["name"])
		bl.custom_minimum_size = Vector2(118, 0)
		bl.add_theme_font_size_override("font_size", 15)
		bl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
		row.add_child(bl)

		row.add_child(SongTheme.make_tag_pill("Lv.%d/5" % lv, Color(0.22, 0.16, 0.12, 0.92), SongTheme.COL_GOLD_BRIGHT))

		var dl := Label.new()
		dl.text = str(bdef["desc"])
		dl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dl.clip_text = true
		dl.add_theme_font_size_override("font_size", 12)
		dl.add_theme_color_override("font_color", SongTheme.COL_TEXT_SUB)
		row.add_child(dl)

		var b_up := Button.new()
		b_up.custom_minimum_size = Vector2(178, 34)
		if lv >= 5:
			b_up.text = "已满级"
			b_up.disabled = true
		elif not cur_proj.is_empty():
			b_up.text = "施工中"
			b_up.disabled = true
		else:
			b_up.text = "兴建 Lv.%d (-%d银 -%d木)" % [lv + 1, cost_s, cost_t]
			b_up.tooltip_text = "消耗 %d 银、%d 珍木与 1 精力" % [cost_s, cost_t]
			SongTheme.style_button(b_up, "celadon")
			var pid_b: String = selected_prov_id
			var bk_key: String = str(bk)
			b_up.pressed.connect(func(): GameState.start_province_build(pid_b, bk_key); refresh())
		row.add_child(b_up)
		prov_detail_box.add_child(card)

func _rebuild_monopolies() -> void:
	for ch in monopoly_box.get_children(): ch.queue_free()

	for mk in DomesticSystem.MONOPOLY_DEFS:
		var mdef: Dictionary = DomesticSystem.MONOPOLY_DEFS[mk]
		var is_state: bool = bool(GameState.monopolies.get(mk, false))
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", SongTheme.make_panel_style(Color(0.11, 0.12, 0.16, 0.92), SongTheme.COL_GOLD, 1, 7, 12, 9))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 12)
		card.add_child(row)

		var left_vb := VBoxContainer.new()
		left_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		left_vb.add_theme_constant_override("separation", 4)
		var head := HBoxContainer.new()
		head.add_theme_constant_override("separation", 8)
		var tl := Label.new()
		tl.text = str(mdef["name"])
		tl.add_theme_font_size_override("font_size", 16)
		tl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
		head.add_child(tl)
		head.add_child(SongTheme.make_tag_pill(
			"官营专卖" if is_state else "通商惠民",
			Color(0.54, 0.13, 0.12, 0.95) if is_state else Color(0.12, 0.32, 0.30, 0.95),
			Color(1.0, 0.94, 0.80) if is_state else Color(0.86, 0.98, 0.95)
		))
		left_vb.add_child(head)

		var cur_eff := Label.new()
		cur_eff.text = str(mdef["state_desc"]) if is_state else str(mdef["free_desc"])
		cur_eff.add_theme_font_size_override("font_size", 13)
		cur_eff.add_theme_color_override("font_color", SongTheme.COL_TEXT_LIGHT)
		left_vb.add_child(cur_eff)

		var alt_eff := Label.new()
		alt_eff.text = "切换后：" + (str(mdef["free_desc"]) if is_state else str(mdef["state_desc"]))
		alt_eff.add_theme_font_size_override("font_size", 12)
		alt_eff.add_theme_color_override("font_color", SongTheme.COL_TEXT_SUB)
		left_vb.add_child(alt_eff)
		row.add_child(left_vb)

		var btn := Button.new()
		btn.text = "改通商惠民" if is_state else "改官营专卖"
		btn.custom_minimum_size = Vector2(138, 38)
		SongTheme.style_button(btn, "celadon" if is_state else "crimson")
		var key_m: String = str(mk)
		btn.pressed.connect(func(): GameState.toggle_monopoly(key_m); refresh())
		row.add_child(btn)
		monopoly_box.add_child(card)

func _rebuild_northern() -> void:
	for ch in northern_box.get_children(): ch.queue_free()
	if GameState.northern_cities.is_empty():
		var empty_card := PanelContainer.new()
		empty_card.add_theme_stylebox_override("panel", SongTheme.make_panel_style(Color(0.11, 0.12, 0.16, 0.88), Color(0.62, 0.48, 0.24, 0.7), 1, 6, 14, 12))
		var tip := Label.new()
		tip.text = "尚未收复北方古都（汴京 / 洛阳 / 长安 / 太原 / 大都）。于「舆图」挥师北伐收复后，即可在此委任知府推进四阶段复兴。"
		tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		tip.add_theme_color_override("font_color", SongTheme.COL_TEXT_SUB)
		empty_card.add_child(tip)
		northern_box.add_child(empty_card)
		return

	var stage_names: Array[String] = ["", "Ⅰ·清墟", "Ⅱ·垦荒", "Ⅲ·复兴", "Ⅳ·重镇"]
	var govs: Array[String] = ["孟珙", "余玠", "陆秀夫", "文天祥", "秦九韶"]
	for cid in GameState.northern_cities:
		var nc: Dictionary = GameState.northern_cities[cid]
		var stg: int = clampi(int(nc["stage"]), 1, 4)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", SongTheme.make_panel_style(Color(0.11, 0.12, 0.16, 0.92), SongTheme.COL_GOLD, 1, 6, 10, 8))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var name_l := Label.new()
		name_l.text = str(nc["name"])
		name_l.custom_minimum_size = Vector2(72, 0)
		name_l.add_theme_font_size_override("font_size", 15)
		name_l.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
		row.add_child(name_l)
		row.add_child(SongTheme.make_tag_pill(stage_names[stg], Color(0.24, 0.16, 0.12, 0.92), SongTheme.COL_GOLD_BRIGHT))
		row.add_child(_make_progress_bar(float(nc["progress"]), 100.0, Color(0.86, 0.68, 0.28), 110.0))

		var cur_gov: String = str(nc.get("governor", ""))
		var g_lbl := Label.new()
		g_lbl.text = cur_gov if not cur_gov.is_empty() else "待委任"
		g_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g_lbl.add_theme_color_override("font_color", SongTheme.COL_TEXT_SUB)
		row.add_child(g_lbl)

		var cid_s: String = str(cid)
		for gname: String in govs:
			var b := Button.new()
			b.text = gname
			SongTheme.style_button(b, "gold" if cur_gov == gname else "ink")
			b.pressed.connect(func(): GameState.assign_northern_governor(cid_s, gname); refresh())
			row.add_child(b)
		northern_box.add_child(card)

	if GameState.northern_palace_rebuilt:
		var cap_btn := Button.new()
		cap_btn.text = "移驻都城（当前：%s → 切换临安/汴京）" % GameState.current_capital
		SongTheme.style_button(cap_btn, "gold")
		cap_btn.pressed.connect(func():
			GameState.current_capital = "临安" if GameState.current_capital == "汴京" else "汴京"
			EventBus.toast_message.emit("圣驾已移驻【%s大内皇宫】！" % GameState.current_capital)
			EventBus.state_changed.emit()
		)
		northern_box.add_child(cap_btn)

func _rebuild_palace_upgrades() -> void:
	for ch in palace_box.get_children(): ch.queue_free()
	var wings: Array = [
		["geology_hall", "天工格物阁", "科研 +14/级", 300, 40],
		["war_room", "枢密院沙盘殿", "北伐指挥增幅", 260, 35],
		["harem_wings", "六宫别院·尚书房", "后宫与储君培养", 240, 35],
		["garden_med", "御花园·太医院", "龙体康健恢复", 220, 30],
		["foreign_hall", "万邦鸿胪奇珍殿", "海贸与邦交收益", 320, 45],
		["airship_tower", "皇家天工飞艇塔", "3级解锁巡航飞艇", 420, 60],
	]
	for w in wings:
		var key: String = str(w[0])
		var lv: int = int(GameState.palace_levels.get(key, 0))
		var cost_s: int = int(w[3])
		var cost_t: int = int(w[4])
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", SongTheme.make_panel_style(Color(0.11, 0.12, 0.16, 0.92), Color(0.62, 0.48, 0.24, 0.72), 1, 6, 10, 7))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var lbl := Label.new()
		lbl.text = str(w[1])
		lbl.custom_minimum_size = Vector2(168, 0)
		lbl.add_theme_font_size_override("font_size", 15)
		lbl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
		row.add_child(lbl)

		var pips := ""
		for pi in 3:
			pips += "●" if pi < lv else "○"
		row.add_child(SongTheme.make_tag_pill("%s  Lv.%d/3" % [pips, lv], Color(0.24, 0.16, 0.12, 0.92), SongTheme.COL_GOLD_BRIGHT))

		var eff := Label.new()
		eff.text = str(w[2])
		eff.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		eff.add_theme_font_size_override("font_size", 13)
		eff.add_theme_color_override("font_color", SongTheme.COL_TEXT_SUB)
		row.add_child(eff)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(168, 32)
		if lv >= 3:
			btn.text = "已建成奇观"
			btn.disabled = true
		else:
			btn.text = "扩建 -%d银 -%d木" % [cost_s, cost_t]
			SongTheme.style_button(btn, "gold")
			btn.pressed.connect(func(): GameState.upgrade_palace_wing(key, cost_s, cost_t); refresh())
		row.add_child(btn)
		palace_box.add_child(card)

func _rebuild_goods() -> void:
	for ch in goods_box.get_children(): ch.queue_free()
	var goods_tbl: Dictionary = GameState.game_data.get("city_goods", {})
	for cid in goods_tbl:
		var g: Dictionary = goods_tbl[cid]
		var gname: String = str(g.get("good", g.get("name", "地方特产")))
		var gval: int = int(g.get("value", 40))
		var card := PanelContainer.new()
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.add_theme_stylebox_override("panel", SongTheme.make_panel_style(Color(0.11, 0.12, 0.16, 0.90), Color(0.56, 0.44, 0.22, 0.68), 1, 6, 10, 6))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var cl := Label.new()
		cl.text = str(cid)
		cl.add_theme_font_size_override("font_size", 14)
		cl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
		var gl := Label.new()
		gl.text = gname
		gl.add_theme_font_size_override("font_size", 12)
		gl.add_theme_color_override("font_color", SongTheme.COL_TEXT_SUB)
		info.add_child(cl); info.add_child(gl)
		row.add_child(info)

		var chip := SongTheme.make_icon_chip("icon_silver.png", "+%d/月" % gval, Color(0.98, 0.88, 0.50), "商路基础月产", 16)
		row.add_child(chip["node"] as PanelContainer)
		goods_box.add_child(card)
