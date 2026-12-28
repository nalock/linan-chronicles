extends Control
## 《临安风云：山河与沧溟》垂拱殿上朝系统（皇帝第一人称视角 × 《皇帝养成计划》式六部理政）
## 左侧文官班列、右侧武将班列、中央丹陛奏对（早朝辩论 / 奏折朱批 / 六部下旨 / 大臣召对赏罚）

signal court_closed()

var bg_rect: TextureRect
var header_stats_lbl: Label
var civil_list: VBoxContainer
var military_list: VBoxContainer
var center_tabs: TabContainer
var debate_box: VBoxContainer
var memorial_box: VBoxContainer
var decree_box: VBoxContainer
var minister_detail_panel: PanelContainer
var m_portrait: TextureRect
var m_title_lbl: Label
var m_stats_lbl: Label
var m_actions_row: HBoxContainer

var selected_official_idx: int = -1
var session_records: Array[String] = []
var _decree_used_this_slot: Dictionary = {}

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = SongTheme.build_global_theme()

	# 1. 垂拱殿皇帝第一人称俯视背景
	bg_rect = TextureRect.new()
	bg_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var tex := SongTheme.load_texture("res://assets/palace_rooms/chuigong.jpg")
	if tex != null:
		bg_rect.texture = tex
	add_child(bg_rect)

	var scrim := ColorRect.new()
	scrim.set_anchors_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.03, 0.04, 0.06, 0.34)
	add_child(scrim)

	# 主布局：顶部御前匾额 + 中央三栏（文官 | 丹陛御案 | 武将）+ 底部退朝栏
	var root := VBoxContainer.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 16
	root.offset_right = -16
	root.offset_top = 12
	root.offset_bottom = -12
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	# 顶部龙椅视角朝堂概况条
	var top_bar := PanelContainer.new()
	top_bar.add_theme_stylebox_override("panel", SongTheme.make_panel_style(Color(0.28, 0.07, 0.07, 0.94), SongTheme.COL_GOLD_BRIGHT, 2, 10, 16, 8))
	root.add_child(top_bar)

	var thb := HBoxContainer.new()
	thb.add_theme_constant_override("separation", 12)
	top_bar.add_child(thb)
	thb.add_child(SongTheme.make_seal_badge("垂拱殿早朝"))

	header_stats_lbl = Label.new()
	header_stats_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_stats_lbl.add_theme_font_size_override("font_size", 15)
	header_stats_lbl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	thb.add_child(header_stats_lbl)

	var dismiss_btn := Button.new()
	dismiss_btn.text = "🔔 退朝还宫 [ESC]"
	dismiss_btn.custom_minimum_size = Vector2(156, 36)
	SongTheme.style_button(dismiss_btn, "gold")
	dismiss_btn.pressed.connect(_on_dismiss_court)
	thb.add_child(dismiss_btn)

	# 中央三栏：左文官 | 中丹陛御案 | 右武将
	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 12)
	root.add_child(mid)

	# 左栏：文官东班
	var left_card := PanelContainer.new()
	left_card.custom_minimum_size = Vector2(276, 0)
	left_card.add_theme_stylebox_override("panel", SongTheme.make_lacquer_panel(0.88))
	mid.add_child(left_card)
	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 6)
	left_card.add_child(lvb)
	var l_head := Label.new()
	l_head.text = "📜 东班 · 文官列席（点击召对）"
	l_head.add_theme_font_size_override("font_size", 15)
	l_head.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	lvb.add_child(l_head)
	lvb.add_child(HSeparator.new())
	var l_scroll := ScrollContainer.new()
	l_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	civil_list = VBoxContainer.new()
	civil_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	civil_list.add_theme_constant_override("separation", 6)
	l_scroll.add_child(civil_list)
	lvb.add_child(l_scroll)

	# 中栏：丹陛御案（召对大臣详情卡 + 3 大朝政分页）
	var center_col := VBoxContainer.new()
	center_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_col.add_theme_constant_override("separation", 8)
	mid.add_child(center_col)

	# 召对大臣卡片（默认显示选中大臣，可御赐/训斥/抄查）
	minister_detail_panel = PanelContainer.new()
	minister_detail_panel.add_theme_stylebox_override("panel", SongTheme.make_celadon_panel())
	center_col.add_child(minister_detail_panel)
	var mhb := HBoxContainer.new()
	mhb.add_theme_constant_override("separation", 12)
	minister_detail_panel.add_child(mhb)

	m_portrait = TextureRect.new()
	m_portrait.custom_minimum_size = Vector2(68, 68)
	m_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	m_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mhb.add_child(m_portrait)

	var m_info := VBoxContainer.new()
	m_info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_title_lbl = Label.new()
	m_title_lbl.add_theme_font_size_override("font_size", 16)
	m_title_lbl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	m_stats_lbl = Label.new()
	m_stats_lbl.add_theme_font_size_override("font_size", 13)
	m_stats_lbl.add_theme_color_override("font_color", SongTheme.COL_TEXT_LIGHT)
	m_actions_row = HBoxContainer.new()
	m_actions_row.add_theme_constant_override("separation", 8)
	m_info.add_child(m_title_lbl)
	m_info.add_child(m_stats_lbl)
	m_info.add_child(m_actions_row)
	mhb.add_child(m_info)

	# 3 大理政分页
	center_tabs = TabContainer.new()
	center_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_col.add_child(center_tabs)

	var t1 := ScrollContainer.new()
	t1.name = "🏛️ 朝堂大议"
	debate_box = VBoxContainer.new()
	debate_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	debate_box.add_theme_constant_override("separation", 10)
	t1.add_child(debate_box)
	center_tabs.add_child(t1)

	var t2 := ScrollContainer.new()
	t2.name = "🖋️ 朱批奏折"
	memorial_box = VBoxContainer.new()
	memorial_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	memorial_box.add_theme_constant_override("separation", 10)
	t2.add_child(memorial_box)
	center_tabs.add_child(t2)

	var t3 := ScrollContainer.new()
	t3.name = "⚖️ 六部下旨"
	decree_box = VBoxContainer.new()
	decree_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	decree_box.add_theme_constant_override("separation", 10)
	t3.add_child(decree_box)
	center_tabs.add_child(t3)

	# 右栏：武将西班
	var right_card := PanelContainer.new()
	right_card.custom_minimum_size = Vector2(276, 0)
	right_card.add_theme_stylebox_override("panel", SongTheme.make_lacquer_panel(0.88))
	mid.add_child(right_card)
	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 6)
	right_card.add_child(rvb)
	var r_head := Label.new()
	r_head.text = "⚔️ 西班 · 武将列席（点击召对）"
	r_head.add_theme_font_size_override("font_size", 15)
	r_head.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	rvb.add_child(r_head)
	rvb.add_child(HSeparator.new())
	var r_scroll := ScrollContainer.new()
	r_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	military_list = VBoxContainer.new()
	military_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	military_list.add_theme_constant_override("separation", 6)
	r_scroll.add_child(military_list)
	rvb.add_child(r_scroll)

	EventBus.time_advanced.connect(func(_y: int, _m: int, _s: int): _decree_used_this_slot.clear())
	EventBus.state_changed.connect(func(): if visible: refresh())

func open_court() -> void:
	session_records.clear()
	if selected_official_idx < 0 and not GameState.officials.is_empty():
		selected_official_idx = 0
	visible = true
	EventBus.sound_requested.emit("drum")
	refresh()

func refresh() -> void:
	header_stats_lbl.text = "%s | 主战派:%d%% vs 主和派:%d%% | 实银:%d贯 | 策略:%d | 贪腐:%.0f%% | 皇威:%d" % [
		GameState.get_date_string(),
		GameState.war_faction_power, GameState.peace_faction_power,
		GameState.silver, GameState.policy_points,
		GameState.corruption * 100.0, int(GameState.stats["prestige"])
	]
	_rebuild_minister_columns()
	_rebuild_selected_minister()
	_rebuild_debate()
	_rebuild_memorials()
	_rebuild_six_ministries()

func _portrait_for_official(oid: String) -> String:
	if oid in ["meng", "qin", "wen", "lin", "xie", "liu"]:
		return oid
	if oid == "yujie" or oid == "ding":
		return "meng"
	return "wen"

func _rebuild_minister_columns() -> void:
	for ch in civil_list.get_children():
		ch.queue_free()
	for ch in military_list.get_children():
		ch.queue_free()

	for i in GameState.officials.size():
		var o: Dictionary = GameState.officials[i]
		var side: String = str(o.get("side", ""))
		if side.is_empty():
			var oid: String = str(o.get("id", ""))
			side = "military" if oid in ["meng", "yujie", "ding"] else "civil"
		var card := _make_minister_card(i, o)
		if side == "military":
			military_list.add_child(card)
		else:
			civil_list.add_child(card)

func _make_minister_card(idx: int, o: Dictionary) -> Button:
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(0, 62)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	var corrupt_mark := " ⚠️" if bool(o.get("corrupt", false)) else ""
	var ability_val: int = int(o.get("ability", 80))
	var loyalty_val: int = int(o.get("loyalty", 70))
	btn.text = "%s · %s%s\n[%s] 才干:%d  忠诚:%d" % [
		str(o["name"]), str(o["role"]), corrupt_mark,
		str(o["faction"]), ability_val, loyalty_val
	]
	SongTheme.style_button(btn, "crimson" if idx == selected_official_idx else "ink")
	var pick_i: int = idx
	btn.pressed.connect(func():
		EventBus.sound_requested.emit("click")
		selected_official_idx = pick_i
		refresh()
	)
	return btn

func _rebuild_selected_minister() -> void:
	for ch in m_actions_row.get_children():
		ch.queue_free()
	if selected_official_idx < 0 or selected_official_idx >= GameState.officials.size():
		m_title_lbl.text = "点击两侧文武百官，宣召出班奏对"
		m_stats_lbl.text = "可查看大臣才干、派系、忠诚与清廉度，并当朝赏赐、训斥或命皇城司暗查。"
		return
	var o: Dictionary = GameState.officials[selected_official_idx]
	var oid: String = str(o.get("id", ""))
	m_portrait.texture = PixelArtFactory.make_portrait_texture(_portrait_for_official(oid))
	var corrupt_txt := "⚠️ 皇城司密报：账目可疑" if bool(o.get("corrupt", false)) else "✅ 清廉奉公"
	m_title_lbl.text = "出班奏对：【%s】%s（%s）" % [str(o["name"]), str(o["role"]), str(o["faction"])]
	m_stats_lbl.text = "才干：%d/100   忠诚：%d/100   操守：%s" % [
		int(o.get("ability", 80)), int(o.get("loyalty", 70)), corrupt_txt
	]

	var cur_i: int = selected_official_idx
	var b_rew := Button.new()
	b_rew.text = "🎖️ 御赐赏银 (120贯)"
	SongTheme.style_button(b_rew, "gold")
	b_rew.pressed.connect(func():
		var r := GameState.reward_official(cur_i)
		if not r.is_empty():
			session_records.append("• " + r)
		refresh()
	)
	m_actions_row.add_child(b_rew)

	var b_rep := Button.new()
	b_rep.text = "⚡ 当朝训斥"
	SongTheme.style_button(b_rep, "ink")
	b_rep.pressed.connect(func():
		var r := GameState.reprimand_official(cur_i)
		if not r.is_empty():
			session_records.append("• " + r)
		refresh()
	)
	m_actions_row.add_child(b_rep)

	var b_aud := Button.new()
	b_aud.text = "🕵️ 皇城司抄查"
	SongTheme.style_button(b_aud, "crimson")
	b_aud.pressed.connect(func():
		var oname := str(o["name"])
		GameState.audit_official(cur_i)
		session_records.append("• 命皇城司抄查【%s】账目府邸。" % oname)
		refresh()
	)
	m_actions_row.add_child(b_aud)

func _rebuild_debate() -> void:
	for ch in debate_box.get_children():
		ch.queue_free()
	var d: Dictionary = GameState.current_debate
	if d.is_empty():
		return

	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", SongTheme.make_parchment_panel())
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	var t := Label.new()
	t.text = "【本月早朝军国大议】%s" % str(d.get("title", ""))
	t.add_theme_font_size_override("font_size", 19)
	t.add_theme_color_override("font_color", Color(0.48, 0.11, 0.09))
	vb.add_child(t)

	var w_lbl := Label.new()
	w_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	w_lbl.add_theme_font_size_override("font_size", 15)
	w_lbl.add_theme_color_override("font_color", SongTheme.COL_TEXT_INK)
	w_lbl.text = "⚔️ 主战 / 革新派【%s】出班进言：\n    “%s”" % [str(d["war_speaker"]), str(d["war_arg"])]
	vb.add_child(w_lbl)

	var p_lbl := Label.new()
	p_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p_lbl.add_theme_font_size_override("font_size", 15)
	p_lbl.add_theme_color_override("font_color", SongTheme.COL_TEXT_INK)
	p_lbl.text = "💰 主和 / 守成派【%s】出班进言：\n    “%s”" % [str(d["peace_speaker"]), str(d["peace_arg"])]
	vb.add_child(p_lbl)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var b_war := Button.new()
	b_war.text = "⚔️ 准奏主战/革新方略"
	b_war.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_war.custom_minimum_size = Vector2(0, 42)
	b_war.disabled = GameState.morning_debate_done
	SongTheme.style_button(b_war, "crimson")
	b_war.pressed.connect(func():
		GameState.resolve_morning_debate(true)
		session_records.append("• 朝堂大议：准奏主战/革新派【%s】方略。" % str(d["war_speaker"]))
		refresh()
	)
	row.add_child(b_war)

	var b_peace := Button.new()
	b_peace.text = "💰 准奏主和/守成方略"
	b_peace.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_peace.custom_minimum_size = Vector2(0, 42)
	b_peace.disabled = GameState.morning_debate_done
	SongTheme.style_button(b_peace, "celadon")
	b_peace.pressed.connect(func():
		GameState.resolve_morning_debate(false)
		session_records.append("• 朝堂大议：准奏主和/守成派【%s】方略。" % str(d["peace_speaker"]))
		refresh()
	)
	row.add_child(b_peace)
	vb.add_child(row)

	if GameState.morning_debate_done:
		var done := Label.new()
		done.text = "✅ 本月早朝大议已降旨裁决，下月早朝将呈报新议题。"
		done.add_theme_color_override("font_color", Color(0.16, 0.44, 0.22))
		vb.add_child(done)

	debate_box.add_child(card)

func _rebuild_memorials() -> void:
	for ch in memorial_box.get_children():
		ch.queue_free()

	for i in GameState.memorials.size():
		var m: Dictionary = GameState.memorials[i]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", SongTheme.make_parchment_panel())
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 6)
		card.add_child(vb)

		var hd := HBoxContainer.new()
		var tl := Label.new()
		tl.text = "【%s 呈奏】%s（请款：%d 贯）" % [str(m["sender"]), str(m["title"]), int(m["cost"])]
		tl.add_theme_font_size_override("font_size", 16)
		tl.add_theme_color_override("font_color", Color(0.46, 0.11, 0.09))
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hd.add_child(tl)
		if bool(m["resolved"]):
			hd.add_child(SongTheme.make_seal_badge("已批"))
		vb.add_child(hd)

		var bd := Label.new()
		bd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bd.add_theme_font_size_override("font_size", 14)
		bd.add_theme_color_override("font_color", SongTheme.COL_TEXT_INK)
		bd.text = str(m["body"])
		vb.add_child(bd)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var resolved := bool(m["resolved"])
		var idx_m: int = i
		var m_title: String = str(m["title"])

		var b_ok := Button.new()
		b_ok.text = "🔴 朱批准奏"
		b_ok.disabled = resolved
		SongTheme.style_button(b_ok, "crimson")
		b_ok.pressed.connect(func():
			GameState.handle_memorial(idx_m, "approve")
			session_records.append("• 朱批准奏《%s》。" % m_title)
			refresh()
		)

		var b_inv := Button.new()
		b_inv.text = "🕵️ 皇城司暗查"
		b_inv.disabled = resolved
		SongTheme.style_button(b_inv, "gold")
		b_inv.pressed.connect(func():
			GameState.handle_memorial(idx_m, "investigate")
			session_records.append("• 命皇城司暗查奏折《%s》。" % m_title)
			refresh()
		)

		var b_rej := Button.new()
		b_rej.text = "⬛ 留中驳回"
		b_rej.disabled = resolved
		SongTheme.style_button(b_rej, "ink")
		b_rej.pressed.connect(func():
			GameState.handle_memorial(idx_m, "reject")
			session_records.append("• 留中驳回《%s》。" % m_title)
			refresh()
		)

		row.add_child(b_ok)
		row.add_child(b_inv)
		row.add_child(b_rej)
		vb.add_child(row)
		memorial_box.add_child(card)

func _rebuild_six_ministries() -> void:
	for ch in decree_box.get_children():
		ch.queue_free()

	var decrees: Array[Dictionary] = [
		{
			"key": "min_hubu", "dept": "💰 户部", "title": "稳固会子信用（收兑旧钞）",
			"desc": "动用 350 贯实银收兑市面旧会子，会子信用 +15，提振临安商贸信心。",
			"btn": "下旨收兑 (-350贯)", "kind": "gold"
		},
		{
			"key": "min_bingbu", "dept": "⚔️ 兵部", "title": "加拨边饷 · 整军备战",
			"desc": "拨银 150 贯犒赏荆襄与殿前司禁军，武略 +4、精铁 +30、火药 +20。",
			"btn": "下旨整军 (-150贯)", "kind": "crimson"
		},
		{
			"key": "min_gongbu", "dept": "🌾 工部", "title": "敕修江南水利与农桑",
			"desc": "拨银 160 贯疏浚运河农渠，临安繁荣度 +3.5%、粮草 +150、仁德 +3。",
			"btn": "下旨兴工 (-160贯)", "kind": "celadon"
		},
		{
			"key": "min_libu", "dept": "📚 礼部", "title": "开恩科延揽天下英才",
			"desc": "拨银 140 贯扩招太学与格物科，策略点 +20、科研点 +18、政务 +3。",
			"btn": "下旨开科 (-140贯)", "kind": "gold"
		},
		{
			"key": "min_xingbu", "dept": "⚖️ 刑部", "title": "颁行《端平肃贪明旨》",
			"desc": "消耗策略点 15，震慑六部与转运使司贪墨之风，贪腐 -4%、皇威 +4。",
			"btn": "下旨肃贪 (-15策略)", "kind": "crimson"
		},
	]

	for item in decrees:
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", SongTheme.make_lacquer_panel(0.92))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tl := Label.new()
		tl.text = "%s · %s" % [str(item["dept"]), str(item["title"])]
		tl.add_theme_font_size_override("font_size", 16)
		tl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
		var dl := Label.new()
		dl.text = str(item["desc"])
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.add_theme_font_size_override("font_size", 13)
		dl.add_theme_color_override("font_color", SongTheme.COL_TEXT_SUB)
		info.add_child(tl)
		info.add_child(dl)
		row.add_child(info)

		var k: String = str(item["key"])
		var btn := Button.new()
		btn.text = "✅ 本时段已颁旨" if _decree_used_this_slot.get(k, false) else str(item["btn"])
		btn.disabled = _decree_used_this_slot.get(k, false)
		btn.custom_minimum_size = Vector2(162, 42)
		SongTheme.style_button(btn, str(item["kind"]))
		btn.pressed.connect(func(): _execute_ministry_decree(k))
		row.add_child(btn)
		decree_box.add_child(card)

func _execute_ministry_decree(key: String) -> void:
	if _decree_used_this_slot.get(key, false):
		return
	match key:
		"min_hubu":
			if GameState.silver < 350:
				EventBus.toast_message.emit("实银不足 350 贯！")
				return
			GameState.stabilize_huizi()
			session_records.append("• 户部领旨：动用 350 贯实银收兑旧会子，稳固金融信用。")
		"min_bingbu":
			if GameState.silver < 150:
				EventBus.toast_message.emit("实银不足 150 贯！")
				return
			GameState.silver -= 150
			GameState.stats["martial"] = mini(100, int(GameState.stats["martial"]) + 4)
			GameState.resources["iron"] = int(GameState.resources["iron"]) + 30
			GameState.resources["gunpowder"] = int(GameState.resources["gunpowder"]) + 20
			EventBus.sound_requested.emit("drum")
			EventBus.toast_message.emit("⚔️ 兵部领旨整军！武略+4，精铁+30，火药+20")
			session_records.append("• 兵部领旨：加拨军饷 150 贯，三军备战精铁+30、火药+20。")
		"min_gongbu":
			if GameState.silver < 160:
				EventBus.toast_message.emit("实银不足 160 贯！")
				return
			GameState.silver -= 160
			GameState.city_prosperity = minf(100.0, GameState.city_prosperity + 3.5)
			GameState.resources["food"] = int(GameState.resources["food"]) + 150
			GameState.stats["benevolence"] = mini(100, int(GameState.stats["benevolence"]) + 3)
			EventBus.sound_requested.emit("coin")
			EventBus.toast_message.emit("🌾 工部领旨兴修水利！繁荣度+3.5%，粮草+150")
			session_records.append("• 工部领旨：疏浚江南农渠，繁荣度+3.5%，粮草+150。")
		"min_libu":
			if GameState.silver < 140:
				EventBus.toast_message.emit("实银不足 140 贯！")
				return
			GameState.silver -= 140
			GameState.policy_points += 20
			GameState.science_points += 18
			GameState.stats["admin"] = mini(100, int(GameState.stats["admin"]) + 3)
			EventBus.sound_requested.emit("fanfare")
			EventBus.toast_message.emit("📚 礼部领旨开科取士！策略+20，科研+18，政务+3")
			session_records.append("• 礼部领旨：开恩科延揽人才，策略+20，科研+18。")
		"min_xingbu":
			if GameState.policy_points < 15:
				EventBus.toast_message.emit("策略点不足 15，无法颁行肃贪明旨！")
				return
			GameState.policy_points -= 15
			GameState.corruption = maxf(0.02, GameState.corruption - 0.04)
			GameState.stats["prestige"] = mini(100, int(GameState.stats["prestige"]) + 4)
			EventBus.sound_requested.emit("drum")
			EventBus.toast_message.emit("⚖️ 刑部领旨颁行肃贪明旨！贪腐-4%，皇威+4")
			session_records.append("• 刑部领旨：颁布《端平肃贪明旨》，贪腐下降 4%，皇威+4。")
	_decree_used_this_slot[key] = true
	EventBus.state_changed.emit()
	refresh()

func _on_dismiss_court() -> void:
	EventBus.sound_requested.emit("click")
	if session_records.is_empty():
		visible = false
		court_closed.emit()
		return
	var summary := "本次垂拱殿早朝共颁布圣裁 %d 项：\n\n%s" % [
		session_records.size(), "\n".join(session_records)
	]
	SongTheme.show_edict_dialog(
		self,
		"垂拱殿退朝纪要",
		GameState.get_date_string() + " · 起居注录",
		summary,
		"退朝录",
		func():
			visible = false
			court_closed.emit()
	)
