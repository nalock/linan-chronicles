extends PanelContainer
## 「大宋国运 · 阶段里程碑、帝国危机与邦交」极简宋韵面板
## 减少冗长文字：以阶段徽标、条件打钩、绿/黄/红危机指示灯和一键邦交钮呈现全部核心规则

var _stage_tabs: HBoxContainer
var _stage_title_lbl: Label
var _stage_items_vb: VBoxContainer
var _stage_reward_lbl: Label
var _claim_btn: Button
var _crisis_hb: HBoxContainer
var _diplo_vb: VBoxContainer
var _selected_stage: int = 1

func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(780, 560)
	offset_left = -390
	offset_right = 390
	offset_top = -280
	offset_bottom = 280
	add_theme_stylebox_override("panel", SongTheme.make_lacquer_panel(0.96))

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 10)
	add_child(root_vb)

	# 顶部标题栏
	var hdr := HBoxContainer.new()
	var title := Label.new()
	title.text = "大宋国运 · 阶段里程碑与邦交"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(title)

	var close_btn := Button.new()
	close_btn.text = "✕ 关闭"
	SongTheme.style_button(close_btn, "crimson")
	close_btn.pressed.connect(func():
		EventBus.sound_requested.emit("click")
		visible = false
	)
	hdr.add_child(close_btn)
	root_vb.add_child(hdr)

	# 1. 帝国实时危机指示灯（极简胶囊）
	var crisis_box := PanelContainer.new()
	crisis_box.add_theme_stylebox_override("panel", SongTheme.make_panel_style(Color(0.09, 0.10, 0.13, 0.92), SongTheme.COL_GOLD, 1, 6, 10, 6))
	_crisis_hb = HBoxContainer.new()
	_crisis_hb.add_theme_constant_override("separation", 10)
	_crisis_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	crisis_box.add_child(_crisis_hb)
	root_vb.add_child(crisis_box)

	# 2. 五大历史阶段切换签
	_stage_tabs = HBoxContainer.new()
	_stage_tabs.add_theme_constant_override("separation", 6)
	_stage_tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	root_vb.add_child(_stage_tabs)

	# 阶段详情卡片
	var st_card := PanelContainer.new()
	st_card.add_theme_stylebox_override("panel", SongTheme.make_panel_style(Color(0.11, 0.10, 0.12, 0.92), SongTheme.COL_GOLD_BRIGHT, 1, 6, 14, 10))
	var st_vb := VBoxContainer.new()
	st_vb.add_theme_constant_override("separation", 6)
	st_card.add_child(st_vb)

	_stage_title_lbl = Label.new()
	_stage_title_lbl.add_theme_font_size_override("font_size", 15)
	_stage_title_lbl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	st_vb.add_child(_stage_title_lbl)

	_stage_items_vb = VBoxContainer.new()
	_stage_items_vb.add_theme_constant_override("separation", 4)
	st_vb.add_child(_stage_items_vb)

	var r_hb := HBoxContainer.new()
	r_hb.add_theme_constant_override("separation", 10)
	_stage_reward_lbl = Label.new()
	_stage_reward_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage_reward_lbl.add_theme_font_size_override("font_size", 12)
	_stage_reward_lbl.add_theme_color_override("font_color", Color(0.84, 0.88, 0.78))
	r_hb.add_child(_stage_reward_lbl)

	_claim_btn = Button.new()
	_claim_btn.text = "颁行国运"
	SongTheme.style_button(_claim_btn, "gold")
	_claim_btn.pressed.connect(func():
		if RulesEngine.claim_stage_reward(GameState, _selected_stage):
			_selected_stage = GameState.current_stage
			refresh()
	)
	r_hb.add_child(_claim_btn)
	st_vb.add_child(r_hb)
	root_vb.add_child(st_card)

	# 3. 邦交、市舶、议和与皇城司细作区
	var dip_hdr := Label.new()
	dip_hdr.text = "邦交国策 · 蒙宋停战 · 市舶通商 · 皇城司细作 · 和亲"
	dip_hdr.add_theme_font_size_override("font_size", 13)
	dip_hdr.add_theme_color_override("font_color", Color(0.92, 0.82, 0.56))
	root_vb.add_child(dip_hdr)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_diplo_vb = VBoxContainer.new()
	_diplo_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_diplo_vb.add_theme_constant_override("separation", 6)
	sc.add_child(_diplo_vb)
	root_vb.add_child(sc)

	EventBus.state_changed.connect(func():
		if visible:
			refresh()
	)

func refresh() -> void:
	_selected_stage = clampi(_selected_stage, 1, 5)
	_refresh_crises()
	_refresh_stages()
	_refresh_diplomacy()

func _refresh_crises() -> void:
	for c in _crisis_hb.get_children():
		c.queue_free()
	var cr := RulesEngine.evaluate_crises(GameState)
	var badges: Array = cr.get("badges", [])
	for b in badges:
		var pill := PanelContainer.new()
		var lvl := str(b["level"])
		var bg := Color(0.10, 0.24, 0.16, 0.90) if lvl == "ok" else (Color(0.32, 0.22, 0.08, 0.92) if lvl == "warn" else Color(0.36, 0.10, 0.10, 0.94))
		var bd := Color(0.45, 0.82, 0.58) if lvl == "ok" else (Color(0.96, 0.78, 0.34) if lvl == "warn" else Color(1.0, 0.42, 0.38))
		pill.add_theme_stylebox_override("panel", SongTheme.make_panel_style(bg, bd, 1, 12, 10, 3))
		var lbl := Label.new()
		lbl.text = "%s：%s" % [str(b["label"]), str(b["val"])]
		lbl.add_theme_font_size_override("font_size", 12)
		lbl.add_theme_color_override("font_color", Color(0.96, 0.95, 0.90))
		pill.add_child(lbl)
		_crisis_hb.add_child(pill)

func _refresh_stages() -> void:
	for c in _stage_tabs.get_children():
		c.queue_free()
	for sdef in RulesEngine.STAGE_DEFS:
		var idx: int = int(sdef["idx"])
		var done: bool = GameState.completed_stages.has(idx)
		var btn := Button.new()
		btn.text = ("%s ✓" if done else "%s") % str(sdef["code"])
		SongTheme.style_button(btn, "gold" if idx == _selected_stage else ("celadon" if done else "ink"))
		btn.pressed.connect(func():
			EventBus.sound_requested.emit("click")
			_selected_stage = idx
			_refresh_stages()
		)
		_stage_tabs.add_child(btn)

	var ev := RulesEngine.evaluate_stage(GameState, _selected_stage)
	var def: Dictionary = ev["def"]
	var already_done: bool = GameState.completed_stages.has(_selected_stage)
	_stage_title_lbl.text = str(def["title"]) + ("  【已达成】" if already_done else "")
	_stage_reward_lbl.text = "赏赐：" + str(def["reward_desc"])

	for c in _stage_items_vb.get_children():
		c.queue_free()
	for it in ev["items"]:
		var row := HBoxContainer.new()
		var ok := bool(it["done"])
		var lbl := Label.new()
		lbl.text = "%s  %s" % ["☑" if ok else "☐", str(it["label"])]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 13)
		lbl.add_theme_color_override("font_color", Color(0.62, 0.96, 0.68) if ok else Color(0.92, 0.90, 0.84))
		var prog := Label.new()
		prog.text = "%s / %s" % [str(it["current"]), str(it["target"])]
		prog.add_theme_font_size_override("font_size", 13)
		prog.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT if ok else Color(0.76, 0.78, 0.82))
		row.add_child(lbl)
		row.add_child(prog)
		_stage_items_vb.add_child(row)

	if already_done:
		_claim_btn.text = "已颁行"
		_claim_btn.disabled = true
	elif bool(ev["completed"]):
		_claim_btn.text = "领取阶段大赏"
		_claim_btn.disabled = false
	else:
		_claim_btn.text = "尚未齐备"
		_claim_btn.disabled = true

func _refresh_diplomacy() -> void:
	for c in _diplo_vb.get_children():
		c.queue_free()

	# 蒙元专项博弈条（停战议和 / 撕毁北伐 / 皇城司细作）
	var m_row := _make_diplo_row("蒙元（漠北）", str(GameState.diplomacy.get("mongol", "war")),
		"停战余 %d 月" % int(GameState.mongol_truce_months) if int(GameState.mongol_truce_months) > 0 else "交战状态",
		[
			{"label": "岁币停战(350银)" if int(GameState.mongol_truce_months) == 0 else "撕毁北伐", "kind": "crimson" if int(GameState.mongol_truce_months) > 0 else "gold", "cb": func():
				var res := RulesEngine.break_mongol_truce(GameState) if int(GameState.mongol_truce_months) > 0 else RulesEngine.negotiate_mongol_truce(GameState)
				if not bool(res["ok"]): EventBus.toast_message.emit(str(res["msg"]))
				refresh()
			},
			{"label": "皇城司细作(120银)", "kind": "ink", "cb": func():
				var res := RulesEngine.dispatch_huangchengsi_spy(GameState, "mongol")
				if not bool(res["ok"]): EventBus.toast_message.emit(str(res["msg"]))
				refresh()
			},
		])
	_diplo_vb.add_child(m_row)

	# 周边邦国（市舶通商 / 和亲结盟）
	for t in RulesEngine.DIPLO_TARGETS:
		var fid := str(t["id"])
		var rel := str(GameState.diplomacy.get(fid, "neutral"))
		var has_sea := bool(GameState.maritime_treaties.get(fid, false))
		var status_txt := "市舶已签" if has_sea else "未签市舶"
		var btns: Array = []
		if bool(t["sea_trade"]):
			btns.append({"label": "已签市舶" if has_sea else "市舶通商(150银)", "kind": "celadon" if has_sea else "gold", "disabled": has_sea, "cb": func():
				var res := RulesEngine.sign_maritime_treaty(GameState, fid)
				if not bool(res["ok"]): EventBus.toast_message.emit(str(res["msg"]))
				refresh()
			})
		btns.append({"label": "和亲结盟(260银)", "kind": "ink", "cb": func():
			var res := RulesEngine.royal_marriage_diplomacy(GameState, fid)
			if not bool(res["ok"]): EventBus.toast_message.emit(str(res["msg"]))
			refresh()
		})
		_diplo_vb.add_child(_make_diplo_row(str(t["name"]), rel, status_txt, btns))

func _make_diplo_row(nation_name: String, rel: String, sub_txt: String, actions: Array) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", SongTheme.make_panel_style(Color(0.09, 0.10, 0.13, 0.88), Color(0.36, 0.30, 0.20), 1, 5, 10, 5))
	var hb := HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	p.add_child(hb)

	var rel_map := {"war": "交战", "neutral": "中立", "peace": "和平", "alliance": "同盟", "tribute": "朝贡"}
	var lbl := Label.new()
	lbl.text = "%s · [%s] · %s" % [nation_name, str(rel_map.get(rel, rel)), sub_txt]
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", Color(0.95, 0.56, 0.50) if rel == "war" else Color(0.90, 0.90, 0.84))
	hb.add_child(lbl)

	for act in actions:
		var b := Button.new()
		b.text = str(act["label"])
		SongTheme.style_button(b, str(act.get("kind", "ink")))
		if bool(act.get("disabled", false)):
			b.disabled = true
		var cb: Callable = act["cb"]
		b.pressed.connect(func():
			EventBus.sound_requested.emit("click")
			cb.call()
		)
		hb.add_child(b)
	return p
