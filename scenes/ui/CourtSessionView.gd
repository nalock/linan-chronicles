extends Control
## 《临安风云：山河与沧溟》内政 2.0 · 垂拱殿上朝系统（皇帝第一人称视角）
## 整合：东班文官 / 西班武将召对 + 三派党争制衡 + 多步骤连环奏折 + 三省六部 9 大京官任免 + 科举殿试 + 六部下旨

signal court_closed()

var bg_rect: TextureRect
var header_stats_lbl: Label
var civil_list: VBoxContainer
var military_list: VBoxContainer
var center_tabs: TabContainer
var debate_box: VBoxContainer
var memorial_box: VBoxContainer
var posts_box: VBoxContainer
var exam_box: VBoxContainer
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
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = SongTheme.build_global_theme()

	bg_rect = TextureRect.new()
	bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var tex := SongTheme.load_texture("res://assets/palace_rooms/chuigong.jpg")
	if tex != null:
		bg_rect.texture = tex
	add_child(bg_rect)

	var scrim := ColorRect.new()
	scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	scrim.color = Color(0.03, 0.04, 0.06, 0.34)
	add_child(scrim)

	var root := VBoxContainer.new()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.offset_left = 14
	root.offset_right = -14
	root.offset_top = 12
	root.offset_bottom = -12
	root.add_theme_constant_override("separation", 10)
	add_child(root)

	# 顶部龙椅视角朝堂概况条
	var top_bar := PanelContainer.new()
	top_bar.add_theme_stylebox_override("panel", SongTheme.make_panel_style(Color(0.28, 0.07, 0.07, 0.94), SongTheme.COL_GOLD_BRIGHT, 2, 10, 14, 8))
	root.add_child(top_bar)

	var thb := HBoxContainer.new()
	thb.add_theme_constant_override("separation", 10)
	top_bar.add_child(thb)
	thb.add_child(SongTheme.make_seal_badge("垂拱殿早朝"))

	header_stats_lbl = Label.new()
	header_stats_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_stats_lbl.add_theme_font_size_override("font_size", 14)
	header_stats_lbl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	thb.add_child(header_stats_lbl)

	var dismiss_btn := Button.new()
	dismiss_btn.text = "🔔 退朝还宫 [ESC]"
	dismiss_btn.custom_minimum_size = Vector2(150, 36)
	SongTheme.style_button(dismiss_btn, "gold")
	dismiss_btn.pressed.connect(_on_dismiss_court)
	thb.add_child(dismiss_btn)

	# 中央三栏：左文官 | 中丹陛御案 | 右武将
	var mid := HBoxContainer.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.add_theme_constant_override("separation", 10)
	root.add_child(mid)

	# 左栏：文官东班
	var left_card := PanelContainer.new()
	left_card.custom_minimum_size = Vector2(262, 0)
	left_card.add_theme_stylebox_override("panel", SongTheme.make_lacquer_panel(0.88))
	mid.add_child(left_card)
	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 6)
	left_card.add_child(lvb)
	var l_head := Label.new()
	l_head.text = "📜 东班 · 文官（点选召对/授官）"
	l_head.add_theme_font_size_override("font_size", 14)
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

	# 中栏：上方丹陛大立绘舞台 + 下方 5 大理政御案
	var center_col := VBoxContainer.new()
	center_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	center_col.add_theme_constant_override("separation", 8)
	mid.add_child(center_col)

	# 丹陛出班奏对舞台（透明无框大立绘站在大殿中央 + 右侧御前赏罚卡）
	var stage_row := HBoxContainer.new()
	stage_row.custom_minimum_size = Vector2(0, 210)
	stage_row.add_theme_constant_override("separation", 12)
	center_col.add_child(stage_row)

	m_portrait = TextureRect.new()
	m_portrait.custom_minimum_size = Vector2(210, 210)
	m_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	m_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	m_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	stage_row.add_child(m_portrait)

	minister_detail_panel = PanelContainer.new()
	minister_detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	minister_detail_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	minister_detail_panel.add_theme_stylebox_override("panel", SongTheme.make_lacquer_panel(0.88))
	stage_row.add_child(minister_detail_panel)

	var m_info := VBoxContainer.new()
	m_info.add_theme_constant_override("separation", 8)
	minister_detail_panel.add_child(m_info)
	m_title_lbl = Label.new()
	m_title_lbl.add_theme_font_size_override("font_size", 17)
	m_title_lbl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	m_stats_lbl = Label.new()
	m_stats_lbl.add_theme_font_size_override("font_size", 13)
	m_stats_lbl.add_theme_color_override("font_color", SongTheme.COL_TEXT_LIGHT)
	m_actions_row = HBoxContainer.new()
	m_actions_row.add_theme_constant_override("separation", 8)
	m_info.add_child(m_title_lbl)
	m_info.add_child(m_stats_lbl)
	m_info.add_child(m_actions_row)

	center_tabs = TabContainer.new()
	center_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	center_col.add_child(center_tabs)

	debate_box = _add_tab("朝堂大议")
	memorial_box = _add_tab("连环奏折")
	posts_box = _add_tab("三省六部")
	exam_box = _add_tab("科举殿试")
	decree_box = _add_tab("六部下旨")

	# 右栏：武将西班
	var right_card := PanelContainer.new()
	right_card.custom_minimum_size = Vector2(248, 0)
	right_card.add_theme_stylebox_override("panel", SongTheme.make_lacquer_panel(0.86))
	mid.add_child(right_card)
	var rvb := VBoxContainer.new()
	rvb.add_theme_constant_override("separation", 6)
	right_card.add_child(rvb)
	var r_head := Label.new()
	r_head.text = "西班 · 武将列席"
	r_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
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

func _add_tab(tab_title: String) -> VBoxContainer:
	var sc := ScrollContainer.new()
	sc.name = tab_title
	var vb := VBoxContainer.new()
	vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	vb.add_theme_constant_override("separation", 10)
	sc.add_child(vb)
	center_tabs.add_child(sc)
	return vb

func open_court(tab_idx: int = 0) -> void:
	session_records.clear()
	if selected_official_idx < 0 and not GameState.officials.is_empty():
		selected_official_idx = 0
	visible = true
	center_tabs.current_tab = clampi(tab_idx, 0, center_tabs.get_tab_count() - 1)
	EventBus.sound_requested.emit("drum")
	refresh()

func refresh() -> void:
	header_stats_lbl.text = "圣躬精力 %d/%d  |  主战 %d%% · 主和 %d%% · 格物 %d%%  |  实银 %d 贯  |  策略 %d  |  贪腐 %.0f%%" % [
		GameState.emperor_energy, GameState.max_emperor_energy,
		GameState.war_faction_power, GameState.peace_faction_power, GameState.gewu_faction_power,
		GameState.silver, GameState.policy_points, GameState.corruption * 100.0
	]
	_rebuild_minister_columns()
	_rebuild_selected_minister()
	_rebuild_debate()
	_rebuild_memorials()
	_rebuild_court_posts()
	_rebuild_exam()
	_rebuild_six_ministries()

func _portrait_for_official(oid: String) -> String:
	if oid in ["meng", "qin", "wen", "lu", "jia", "lin", "xie", "liu"]:
		return oid
	if oid == "yujie" or oid == "ding":
		return "meng"
	if oid == "shi":
		return "jia"
	return "wen"

func _get_official_post_label(oid: String) -> String:
	for pid in GameState.court_posts:
		if str(GameState.court_posts[pid]) == oid:
			var pdef: Dictionary = DomesticSystem.get_post_def(pid)
			return str(pdef.get("title", pid))
	return ""

func _rebuild_minister_columns() -> void:
	for ch in civil_list.get_children(): ch.queue_free()
	for ch in military_list.get_children(): ch.queue_free()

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
	btn.custom_minimum_size = Vector2(0, 58)
	btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
	btn.expand_icon = true
	btn.icon = PixelArtFactory.make_portrait_texture(_portrait_for_official(str(o.get("id", ""))))
	var corrupt_mark: String = " [疑]" if bool(o.get("corrupt", false)) else ""
	var post_lbl := _get_official_post_label(str(o.get("id", "")))
	var role_txt: String = post_lbl if not post_lbl.is_empty() else str(o["role"])
	btn.text = "%s · %s%s\n%s  政%d 武%d 忠%d" % [
		str(o["name"]), role_txt, corrupt_mark, str(o["faction"]),
		int(o.get("admin", 75)), int(o.get("martial", 65)), int(o.get("loyalty", 70))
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
	for ch in m_actions_row.get_children(): ch.queue_free()
	if selected_official_idx < 0 or selected_official_idx >= GameState.officials.size():
		m_title_lbl.text = "点击两侧文武百官，宣召出班奏对或授任六部官职"
		m_stats_lbl.text = "选中大臣后，可在下方【三省六部】页一键钦命出任尚书、宰相或枢密使。"
		return
	var o: Dictionary = GameState.officials[selected_official_idx]
	var oid: String = str(o.get("id", ""))
	m_portrait.texture = PixelArtFactory.make_portrait_texture(_portrait_for_official(oid))
	var corrupt_txt: String = "⚠️ 账目可疑" if bool(o.get("corrupt", false)) else "✅ 清廉奉公"
	var trait_txt: String = str(o.get("trait", "朝臣"))
	m_title_lbl.text = "出班奏对：【%s】%s · [%s] · 特质《%s》" % [str(o["name"]), str(o["role"]), str(o["faction"]), trait_txt]
	m_stats_lbl.text = "政务:%d  武略:%d  智谋:%d  清廉:%d  忠诚:%d  %s" % [
		int(o.get("admin", 75)), int(o.get("martial", 65)), int(o.get("intellect", 75)),
		int(o.get("integrity", 70)), int(o.get("loyalty", 70)), corrupt_txt
	]

	var cur_i: int = selected_official_idx
	var b_rew := Button.new()
	b_rew.text = "🎖️ 御赐赏银 (120贯)"
	SongTheme.style_button(b_rew, "gold")
	b_rew.pressed.connect(func():
		var r := GameState.reward_official(cur_i)
		if not r.is_empty(): session_records.append("• " + r)
		refresh()
	)
	m_actions_row.add_child(b_rew)

	var b_rep := Button.new()
	b_rep.text = "⚡ 当朝训斥"
	SongTheme.style_button(b_rep, "ink")
	b_rep.pressed.connect(func():
		var r := GameState.reprimand_official(cur_i)
		if not r.is_empty(): session_records.append("• " + r)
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
	for ch in debate_box.get_children(): ch.queue_free()

	# 三派党争制衡条与专权危机预警
	var fac_card := PanelContainer.new()
	fac_card.add_theme_stylebox_override("panel", SongTheme.make_lacquer_panel(0.92))
	var fvb := VBoxContainer.new()
	fvb.add_theme_constant_override("separation", 4)
	fac_card.add_child(fvb)
	var ft := Label.new()
	ft.text = "⚖️ 朝堂三派制衡（单派 ≥ 65% 将触发党争危机）：⚔️主战 %d%%  |  💰主和 %d%%  |  🔬格物 %d%%" % [
		GameState.war_faction_power, GameState.peace_faction_power, GameState.gewu_faction_power
	]
	ft.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	fvb.add_child(ft)
	var crisis := GameState.get_faction_crisis()
	if not crisis.is_empty():
		var cl := Label.new()
		cl.text = crisis
		cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cl.add_theme_color_override("font_color", Color(1.0, 0.45, 0.38))
		fvb.add_child(cl)
	debate_box.add_child(fac_card)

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
	t.add_theme_font_size_override("font_size", 18)
	t.add_theme_color_override("font_color", Color(0.48, 0.11, 0.09))
	vb.add_child(t)

	var w_lbl := Label.new()
	w_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	w_lbl.add_theme_color_override("font_color", SongTheme.COL_TEXT_INK)
	w_lbl.text = "⚔️ 主战 / 革新派【%s】进言：\n    “%s”" % [str(d["war_speaker"]), str(d["war_arg"])]
	vb.add_child(w_lbl)

	var p_lbl := Label.new()
	p_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p_lbl.add_theme_color_override("font_color", SongTheme.COL_TEXT_INK)
	p_lbl.text = "💰 主和 / 守成派【%s】进言：\n    “%s”" % [str(d["peace_speaker"]), str(d["peace_arg"])]
	vb.add_child(p_lbl)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var b_war := Button.new()
	b_war.text = "⚔️ 准奏主战/革新方略"
	b_war.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_war.custom_minimum_size = Vector2(0, 40)
	b_war.disabled = GameState.morning_debate_done
	SongTheme.style_button(b_war, "crimson")
	b_war.pressed.connect(func():
		GameState.resolve_morning_debate(true)
		GameState.adjust_factions(6, -5, 1)
		session_records.append("• 朝堂大议：准奏主战派【%s】方略。" % str(d["war_speaker"]))
		refresh()
	)
	row.add_child(b_war)

	var b_peace := Button.new()
	b_peace.text = "💰 准奏主和/守成方略"
	b_peace.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_peace.custom_minimum_size = Vector2(0, 40)
	b_peace.disabled = GameState.morning_debate_done
	SongTheme.style_button(b_peace, "celadon")
	b_peace.pressed.connect(func():
		GameState.resolve_morning_debate(false)
		GameState.adjust_factions(-5, 6, -1)
		session_records.append("• 朝堂大议：准奏主和派【%s】方略。" % str(d["peace_speaker"]))
		refresh()
	)
	row.add_child(b_peace)
	vb.add_child(row)

	if GameState.morning_debate_done:
		var done := Label.new()
		done.text = "✅ 本月早朝大议已裁决，下月早朝开启新议题。"
		done.add_theme_color_override("font_color", Color(0.16, 0.44, 0.22))
		vb.add_child(done)
	debate_box.add_child(card)

func _rebuild_memorials() -> void:
	for ch in memorial_box.get_children(): ch.queue_free()

	# 1. 多步骤连环大案奏折（高亮置顶）
	for ci in GameState.active_chains.size():
		var ac: Dictionary = GameState.active_chains[ci]
		var cid: String = str(ac["id"])
		var stage_num: int = int(ac["stage"])
		var tpl: Dictionary = {}
		for t in DomesticSystem.get_chain_templates():
			if str(t["id"]) == cid:
				tpl = t
				break
		if tpl.is_empty():
			continue
		var st_def: Dictionary = {}
		for st in tpl["stages"]:
			if int(st["stage"]) == stage_num:
				st_def = st
				break
		if st_def.is_empty():
			continue

		var c_card := PanelContainer.new()
		c_card.add_theme_stylebox_override("panel", SongTheme.make_panel_style(Color(0.95, 0.87, 0.72, 0.98), Color(0.76, 0.16, 0.14), 3, 8, 16, 12))
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 8)
		c_card.add_child(cvb)

		var chd := HBoxContainer.new()
		var ctl := Label.new()
		ctl.text = "%s（第 %d/%d 幕 · %s呈奏）" % [str(tpl["title"]), stage_num, tpl["stages"].size(), str(st_def["sender"])]
		ctl.add_theme_font_size_override("font_size", 16)
		ctl.add_theme_color_override("font_color", Color(0.56, 0.09, 0.08))
		ctl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chd.add_child(ctl)
		chd.add_child(SongTheme.make_seal_badge("急奏连环"))
		cvb.add_child(chd)

		var cbd := Label.new()
		cbd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cbd.add_theme_color_override("font_color", SongTheme.COL_TEXT_INK)
		cbd.text = str(st_def["body"])
		cvb.add_child(cbd)

		var crow := HBoxContainer.new()
		crow.add_theme_constant_override("separation", 8)
		var choices: Array = st_def["choices"]
		var chain_i: int = ci
		for chi in choices.size():
			var ch_def: Dictionary = choices[chi]
			var cb := Button.new()
			cb.text = str(ch_def["label"])
			cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			SongTheme.style_button(cb, "crimson" if chi == 0 else "celadon")
			var pick_ch: int = chi
			cb.pressed.connect(func():
				var msg := GameState.resolve_chain_choice(chain_i, pick_ch)
				if not msg.is_empty():
					session_records.append("• " + msg)
				refresh()
			)
			crow.add_child(cb)
		cvb.add_child(crow)
		memorial_box.add_child(c_card)

	# 2. 常规各地请款奏折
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
		tl.add_theme_font_size_override("font_size", 15)
		tl.add_theme_color_override("font_color", Color(0.46, 0.11, 0.09))
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hd.add_child(tl)
		if bool(m["resolved"]):
			hd.add_child(SongTheme.make_seal_badge("已批"))
		vb.add_child(hd)

		var bd := Label.new()
		bd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bd.add_theme_color_override("font_color", SongTheme.COL_TEXT_INK)
		bd.text = str(m["body"])
		vb.add_child(bd)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		var resolved := bool(m["resolved"])
		var idx_m: int = i
		var m_title: String = str(m["title"])

		var b_ok := Button.new(); b_ok.text = "🔴 朱批准奏"; b_ok.disabled = resolved
		SongTheme.style_button(b_ok, "crimson")
		b_ok.pressed.connect(func():
			GameState.handle_memorial(idx_m, "approve")
			session_records.append("• 朱批准奏《%s》。" % m_title)
			refresh()
		)
		var b_inv := Button.new(); b_inv.text = "🕵️ 皇城司暗查"; b_inv.disabled = resolved
		SongTheme.style_button(b_inv, "gold")
		b_inv.pressed.connect(func():
			GameState.handle_memorial(idx_m, "investigate")
			session_records.append("• 命皇城司暗查奏折《%s》。" % m_title)
			refresh()
		)
		var b_rej := Button.new(); b_rej.text = "⬛ 留中驳回"; b_rej.disabled = resolved
		SongTheme.style_button(b_rej, "ink")
		b_rej.pressed.connect(func():
			GameState.handle_memorial(idx_m, "reject")
			session_records.append("• 留中驳回《%s》。" % m_title)
			refresh()
		)
		row.add_child(b_ok); row.add_child(b_inv); row.add_child(b_rej)
		vb.add_child(row)
		memorial_box.add_child(card)

func _rebuild_court_posts() -> void:
	for ch in posts_box.get_children(): ch.queue_free()

	var sel_name := "（请先在左右班列点击选中一位大臣）"
	var sel_id := ""
	if selected_official_idx >= 0 and selected_official_idx < GameState.officials.size():
		var so: Dictionary = GameState.officials[selected_official_idx]
		sel_id = str(so["id"])
		sel_name = "当前候任：【%s】（%s · 政%d/武%d/智%d/廉%d）" % [
			str(so["name"]), str(so["faction"]),
			int(so.get("admin", 75)), int(so.get("martial", 65)), int(so.get("intellect", 75)), int(so.get("integrity", 70))
		]
	var tip := Label.new()
	tip.text = "🎖️ 三省六部与枢密院 9 大核心京官（按月自动推动国家运转） | " + sel_name
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tip.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	posts_box.add_child(tip)

	for pdef in DomesticSystem.COURT_POSTS:
		var pid: String = str(pdef["id"])
		var cur_oid: String = str(GameState.court_posts.get(pid, ""))
		var cur_o: Dictionary = GameState.get_official_by_id(cur_oid) if not cur_oid.is_empty() else {}
		var holder_txt := "【空缺】"
		if not cur_o.is_empty():
			var st_val: int = GameState.get_post_stat(pid)
			holder_txt = "现任：【%s】（%s · 核心能力 %d）" % [str(cur_o["name"]), str(cur_o["faction"]), st_val]

		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", SongTheme.make_lacquer_panel(0.92))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tl := Label.new()
		tl.text = "%s · %s — %s" % [str(pdef["dept"]), str(pdef["title"]), holder_txt]
		tl.add_theme_font_size_override("font_size", 14)
		tl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT if not cur_o.is_empty() else Color(0.95, 0.68, 0.55))
		var dl := Label.new()
		dl.text = str(pdef["desc"])
		dl.add_theme_font_size_override("font_size", 12)
		dl.add_theme_color_override("font_color", SongTheme.COL_TEXT_SUB)
		info.add_child(tl); info.add_child(dl)
		row.add_child(info)

		var post_key: String = pid
		var b_set := Button.new()
		b_set.text = "钦命任命"
		b_set.disabled = sel_id.is_empty() or sel_id == cur_oid
		b_set.custom_minimum_size = Vector2(96, 36)
		SongTheme.style_button(b_set, "crimson")
		var target_oid: String = sel_id
		b_set.pressed.connect(func():
			GameState.assign_court_post(post_key, target_oid)
			session_records.append("• 钦命【%s】出任【%s】。" % [str(GameState.get_official_by_id(target_oid).get("name", "")), str(pdef["title"])])
			refresh()
		)
		row.add_child(b_set)

		if not cur_oid.is_empty():
			var b_clr := Button.new()
			b_clr.text = "罢免"
			b_clr.custom_minimum_size = Vector2(64, 36)
			SongTheme.style_button(b_clr, "ink")
			b_clr.pressed.connect(func():
				GameState.assign_court_post(post_key, "")
				refresh()
			)
			row.add_child(b_clr)

		posts_box.add_child(card)

func _rebuild_exam() -> void:
	for ch in exam_box.get_children(): ch.queue_free()

	var top_card := PanelContainer.new()
	top_card.add_theme_stylebox_override("panel", SongTheme.make_lacquer_panel(0.92))
	var tvb := VBoxContainer.new()
	tvb.add_theme_constant_override("separation", 8)
	top_card.add_child(tvb)
	var tl := Label.new()
	tl.text = "🎓 垂拱殿亲策科举殿试（吏部尚书与礼部尚书能力越高，新科进士资质越强！）"
	tl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	tvb.add_child(tl)

	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 10)
	var b_reg := Button.new()
	b_reg.text = "📜 举行常科殿试 (-120贯, -1精力)"
	b_reg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	SongTheme.style_button(b_reg, "gold")
	b_reg.pressed.connect(func():
		if GameState.hold_imperial_exam(false):
			session_records.append("• 于垂拱殿主持常科殿试，广纳天下英才。")
			refresh()
	)
	var b_spc := Button.new()
	b_spc.text = "👑 特开恩科殿试 (-220贯, -2精力)"
	b_spc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	SongTheme.style_button(b_spc, "crimson")
	b_spc.pressed.connect(func():
		if GameState.hold_imperial_exam(true):
			session_records.append("• 特开恩科殿试，破格延揽新科进士。")
			refresh()
	)
	brow.add_child(b_reg); brow.add_child(b_spc)
	tvb.add_child(brow)
	exam_box.add_child(top_card)

	if GameState.exam_candidates.is_empty():
		var empty_lbl := Label.new()
		empty_lbl.text = "当前殿试金榜暂无待选士子，点击上方按钮即可开科取士。"
		empty_lbl.add_theme_color_override("font_color", SongTheme.COL_TEXT_SUB)
		exam_box.add_child(empty_lbl)
		return

	for i in GameState.exam_candidates.size():
		var c: Dictionary = GameState.exam_candidates[i]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", SongTheme.make_parchment_panel())
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var info := VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var name_l := Label.new()
		name_l.text = "【新科进士】%s · %s · 特质《%s》" % [str(c["name"]), str(c["faction"]), str(c["trait"])]
		name_l.add_theme_font_size_override("font_size", 16)
		name_l.add_theme_color_override("font_color", Color(0.46, 0.11, 0.09))
		var stat_l := Label.new()
		stat_l.text = "政务:%d  武略:%d  智谋:%d  清廉:%d  （%s）" % [
			int(c["admin"]), int(c["martial"]), int(c["intellect"]), int(c["integrity"]), str(c.get("trait_desc", ""))
		]
		stat_l.add_theme_color_override("font_color", SongTheme.COL_TEXT_INK)
		info.add_child(name_l); info.add_child(stat_l)
		row.add_child(info)

		var pick_c: int = i
		var cname: String = str(c["name"])
		var b_adm := Button.new()
		b_adm.text = "🖋️ 钦点授官"
		b_adm.custom_minimum_size = Vector2(118, 42)
		SongTheme.style_button(b_adm, "crimson")
		b_adm.pressed.connect(func():
			if GameState.admit_exam_candidate(pick_c):
				session_records.append("• 殿试钦点新科进士【%s】入仕。" % cname)
				refresh()
		)
		row.add_child(b_adm)
		exam_box.add_child(card)

func _rebuild_six_ministries() -> void:
	for ch in decree_box.get_children(): ch.queue_free()

	var decrees: Array[Dictionary] = [
		{"key": "min_hubu",   "dept": "💰 户部", "title": "稳固会子信用（收兑旧钞）", "desc": "动用 350 贯实银与 1 点精力，会子信用 +15，遏制通胀。", "btn": "下旨 (-350贯 -1精)", "kind": "gold"},
		{"key": "min_bingbu", "dept": "⚔️ 兵部", "title": "加拨边饷 · 整军备战",     "desc": "拨银 150 贯与 1 点精力，武略 +4、精铁 +30、火药 +20。", "btn": "下旨 (-150贯 -1精)", "kind": "crimson"},
		{"key": "min_gongbu", "dept": "🌾 工部", "title": "敕修江南水利与农桑",       "desc": "拨银 160 贯与 1 点精力，繁荣 +3.5%、粮草 +150、仁德 +3。", "btn": "下旨 (-160贯 -1精)", "kind": "celadon"},
		{"key": "min_libu",   "dept": "📚 礼部", "title": "扩招太学延揽英才",         "desc": "拨银 140 贯与 1 点精力，策略 +20、科研 +18、政务 +3。", "btn": "下旨 (-140贯 -1精)", "kind": "gold"},
		{"key": "min_xingbu", "dept": "⚖️ 刑部", "title": "颁行《端平肃贪明旨》",     "desc": "耗策略 15 与 1 点精力，贪腐 -4%、皇威 +4。", "btn": "下旨 (-15策 -1精)", "kind": "crimson"},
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
		tl.add_theme_font_size_override("font_size", 15)
		tl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
		var dl := Label.new()
		dl.text = str(item["desc"])
		dl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		dl.add_theme_font_size_override("font_size", 13)
		dl.add_theme_color_override("font_color", SongTheme.COL_TEXT_SUB)
		info.add_child(tl); info.add_child(dl)
		row.add_child(info)

		var k: String = str(item["key"])
		var btn := Button.new()
		btn.text = "✅ 本时段已颁旨" if _decree_used_this_slot.get(k, false) else str(item["btn"])
		btn.disabled = _decree_used_this_slot.get(k, false)
		btn.custom_minimum_size = Vector2(168, 40)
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
			if not GameState.spend_energy(1): return
			GameState.stabilize_huizi()
			session_records.append("• 户部领旨：动用 350 贯实银收兑旧会子，稳固金融信用。")
		"min_bingbu":
			if GameState.silver < 150:
				EventBus.toast_message.emit("实银不足 150 贯！")
				return
			if not GameState.spend_energy(1): return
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
			if not GameState.spend_energy(1): return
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
			if not GameState.spend_energy(1): return
			GameState.silver -= 140
			GameState.policy_points += 20
			GameState.science_points += 18
			GameState.stats["admin"] = mini(100, int(GameState.stats["admin"]) + 3)
			EventBus.sound_requested.emit("fanfare")
			EventBus.toast_message.emit("📚 礼部领旨扩招太学！策略+20，科研+18，政务+3")
			session_records.append("• 礼部领旨：扩招太学英才，策略+20，科研+18。")
		"min_xingbu":
			if GameState.policy_points < 15:
				EventBus.toast_message.emit("策略点不足 15，无法颁行肃贪明旨！")
				return
			if not GameState.spend_energy(1): return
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
