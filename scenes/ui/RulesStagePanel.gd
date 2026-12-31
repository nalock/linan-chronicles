extends PanelContainer
## 「大宋国运 · 阶段里程碑、临安邸报、名城专精与邦交」四标签极简宋韵面板

var _crisis_hb: HBoxContainer
var _tab_btns: Array[Button] = []
var _tab_pages: Array[Control] = []
var _active_tab: int = 0

# Tab 0: 五大历史阶段
var _stage_tabs: HBoxContainer
var _stage_title_lbl: Label
var _stage_items_vb: VBoxContainer
var _stage_reward_lbl: Label
var _claim_btn: Button
var _selected_stage: int = 1

# Tab 1: 临安邸报 / 微服私访 / 皇子封王
var _gazette_vb: VBoxContainer
var _princes_vb: VBoxContainer

# Tab 2: 名城专精建筑
var _cities_vb: VBoxContainer

# Tab 3: 邦交与细作
var _diplo_vb: VBoxContainer

func _ready() -> void:
	visible = false
	set_anchors_preset(Control.PRESET_CENTER)
	custom_minimum_size = Vector2(820, 580)
	offset_left = -410
	offset_right = 410
	offset_top = -290
	offset_bottom = 290
	add_theme_stylebox_override("panel", SongTheme.make_lacquer_panel(0.96))

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 9)
	add_child(root_vb)

	# 顶部标题与 4 标签切页
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	var title := Label.new()
	title.text = "大宋国运枢机"
	title.add_theme_font_size_override("font_size", 18)
	title.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	hdr.add_child(title)

	var tab_names := ["阶段国运", "邸报·微服·封王", "名城专精", "邦交细作"]
	for i in tab_names.size():
		var tb := Button.new()
		tb.text = tab_names[i]
		var idx := i
		tb.pressed.connect(func():
			EventBus.sound_requested.emit("click")
			_switch_tab(idx)
		)
		hdr.add_child(tb)
		_tab_btns.append(tb)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(spacer)

	var close_btn := Button.new()
	close_btn.text = "✕ 关闭"
	SongTheme.style_button(close_btn, "crimson")
	close_btn.pressed.connect(func():
		EventBus.sound_requested.emit("click")
		visible = false
	)
	hdr.add_child(close_btn)
	root_vb.add_child(hdr)

	# 顶部常驻：帝国实时危机指示灯（极简胶囊）
	var crisis_box := PanelContainer.new()
	crisis_box.add_theme_stylebox_override("panel", SongTheme.make_panel_style(Color(0.09, 0.10, 0.13, 0.92), SongTheme.COL_GOLD, 1, 6, 10, 5))
	_crisis_hb = HBoxContainer.new()
	_crisis_hb.add_theme_constant_override("separation", 8)
	_crisis_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	crisis_box.add_child(_crisis_hb)
	root_vb.add_child(crisis_box)

	# 四大内容页容器
	var body := Control.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root_vb.add_child(body)

	_tab_pages.append(_build_tab_stages(body))
	_tab_pages.append(_build_tab_gazette_and_princes(body))
	_tab_pages.append(_build_tab_city_facilities(body))
	_tab_pages.append(_build_tab_diplomacy(body))
	_switch_tab(0)

	EventBus.state_changed.connect(func():
		if visible:
			refresh()
	)

func _build_tab_stages(parent: Control) -> Control:
	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.add_theme_constant_override("separation", 10)
	parent.add_child(vb)

	_stage_tabs = HBoxContainer.new()
	_stage_tabs.add_theme_constant_override("separation", 6)
	_stage_tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(_stage_tabs)

	var st_card := PanelContainer.new()
	st_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	st_card.add_theme_stylebox_override("panel", SongTheme.make_panel_style(Color(0.11, 0.10, 0.12, 0.92), SongTheme.COL_GOLD_BRIGHT, 1, 6, 16, 14))
	var st_vb := VBoxContainer.new()
	st_vb.add_theme_constant_override("separation", 10)
	st_card.add_child(st_vb)

	_stage_title_lbl = Label.new()
	_stage_title_lbl.add_theme_font_size_override("font_size", 16)
	_stage_title_lbl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	st_vb.add_child(_stage_title_lbl)

	_stage_items_vb = VBoxContainer.new()
	_stage_items_vb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_stage_items_vb.add_theme_constant_override("separation", 8)
	st_vb.add_child(_stage_items_vb)

	var r_hb := HBoxContainer.new()
	r_hb.add_theme_constant_override("separation", 10)
	_stage_reward_lbl = Label.new()
	_stage_reward_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_stage_reward_lbl.add_theme_font_size_override("font_size", 13)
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
	vb.add_child(st_card)
	return vb

func _build_tab_gazette_and_princes(parent: Control) -> Control:
	var vb := VBoxContainer.new()
	vb.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vb.add_theme_constant_override("separation", 10)
	parent.add_child(vb)

	# 上半：《临安邸报》 + 微服私访一键出发
	var gz_card := PanelContainer.new()
	gz_card.add_theme_stylebox_override("panel", SongTheme.make_panel_style(Color(0.12, 0.10, 0.08, 0.94), SongTheme.COL_GOLD, 1, 6, 14, 10))
	var gz_wrap := VBoxContainer.new()
	gz_wrap.add_theme_constant_override("separation", 6)
	gz_card.add_child(gz_wrap)

	var gz_top := HBoxContainer.new()
	var gz_t := Label.new()
	gz_t.text = "📜 本月《临安邸报》"
	gz_t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gz_t.add_theme_font_size_override("font_size", 15)
	gz_t.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	gz_top.add_child(gz_t)

	var incog_btn := Button.new()
	incog_btn.text = "微服私访临安（-1精力）"
	SongTheme.style_button(incog_btn, "gold")
	incog_btn.pressed.connect(func():
		EventBus.sound_requested.emit("click")
		var res := RulesEngine.go_incognito_adventure(GameState)
		if not bool(res["ok"]):
			EventBus.toast_message.emit(str(res["msg"]))
		else:
			visible = false
	)
	gz_top.add_child(incog_btn)
	gz_wrap.add_child(gz_top)

	_gazette_vb = VBoxContainer.new()
	_gazette_vb.add_theme_constant_override("separation", 4)
	gz_wrap.add_child(_gazette_vb)
	vb.add_child(gz_card)

	# 下半：皇子成年封王派驻名城
	var pr_hdr := Label.new()
	pr_hdr.text = "👑 皇嗣封王监国（年满12岁可册封亲王派驻重镇）"
	pr_hdr.add_theme_font_size_override("font_size", 14)
	pr_hdr.add_theme_color_override("font_color", Color(0.92, 0.84, 0.60))
	vb.add_child(pr_hdr)

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_princes_vb = VBoxContainer.new()
	_princes_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_princes_vb.add_theme_constant_override("separation", 6)
	sc.add_child(_princes_vb)
	vb.add_child(sc)
	return vb

func _build_tab_city_facilities(parent: Control) -> Control:
	var sc := ScrollContainer.new()
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_cities_vb = VBoxContainer.new()
	_cities_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_cities_vb.add_theme_constant_override("separation", 8)
	sc.add_child(_cities_vb)
	parent.add_child(sc)
	return sc

func _build_tab_diplomacy(parent: Control) -> Control:
	var sc := ScrollContainer.new()
	sc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_diplo_vb = VBoxContainer.new()
	_diplo_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_diplo_vb.add_theme_constant_override("separation", 6)
	sc.add_child(_diplo_vb)
	parent.add_child(sc)
	return sc

func _switch_tab(idx: int) -> void:
	_active_tab = clampi(idx, 0, _tab_pages.size() - 1)
	for i in _tab_pages.size():
		_tab_pages[i].visible = (i == _active_tab)
		SongTheme.style_button(_tab_btns[i], "gold" if i == _active_tab else "ink")
	refresh()

func refresh() -> void:
	_selected_stage = clampi(_selected_stage, 1, 5)
	_refresh_crises()
	match _active_tab:
		0: _refresh_stages()
		1: _refresh_gazette_and_princes()
		2: _refresh_city_facilities()
		3: _refresh_diplomacy()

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
		pill.add_theme_stylebox_override("panel", SongTheme.make_panel_style(bg, bd, 1, 12, 8, 3))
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
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", Color(0.62, 0.96, 0.68) if ok else Color(0.92, 0.90, 0.84))
		var prog := Label.new()
		prog.text = "%s / %s" % [str(it["current"]), str(it["target"])]
		prog.add_theme_font_size_override("font_size", 14)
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

func _refresh_gazette_and_princes() -> void:
	for c in _gazette_vb.get_children():
		c.queue_free()
	var lines: Array = GameState.latest_gazette
	if lines.is_empty():
		lines = RulesEngine.build_monthly_gazette(GameState)
	for ln in lines:
		var l := Label.new()
		l.text = str(ln)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.add_theme_font_size_override("font_size", 13)
		l.add_theme_color_override("font_color", Color(0.92, 0.88, 0.78))
		_gazette_vb.add_child(l)

	for c in _princes_vb.get_children():
		c.queue_free()
	for i in GameState.heirs.size():
		var h: Dictionary = GameState.heirs[i]
		var age: int = int(h.get("age", 6))
		var post := str(h.get("governor_city", ""))
		var post_name := str(RulesEngine.PRINCE_POSTS[post]["name"]) if RulesEngine.PRINCE_POSTS.has(post) else "尚书房就学"
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", SongTheme.make_panel_style(Color(0.09, 0.10, 0.13, 0.90), Color(0.38, 0.32, 0.22), 1, 5, 10, 6))
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 6)
		card.add_child(hb)

		var lbl := Label.new()
		lbl.text = "%s（%d岁 · 政%d/武%d）· [%s]" % [str(h["name"]), age, int(h.get("admin", 35)), int(h.get("martial", 35)), post_name]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 13)
		hb.add_child(lbl)

		var h_idx: int = i
		for cid in ["xiangyang", "quanzhou", "chengdu", "linan"]:
			var b := Button.new()
			b.text = str(RulesEngine.PRINCE_POSTS[cid]["name"])
			b.tooltip_text = str(RulesEngine.PRINCE_POSTS[cid]["desc"])
			SongTheme.style_button(b, "celadon" if post == str(cid) else "ink")
			b.disabled = (age < 12)
			var target_cid: String = str(cid)
			b.pressed.connect(func():
				var res := RulesEngine.assign_prince_governor(GameState, h_idx, target_cid)
				if not bool(res["ok"]): EventBus.toast_message.emit(str(res["msg"]))
				refresh()
			)
			hb.add_child(b)
		_princes_vb.add_child(card)

func _refresh_city_facilities() -> void:
	for c in _cities_vb.get_children():
		c.queue_free()
	var core_cities := [
		{"id": "linan", "name": "临安（行在）"},
		{"id": "quanzhou", "name": "泉州（刺桐港）"},
		{"id": "xiangyang", "name": "襄阳（荆襄重镇）"},
		{"id": "chengdu", "name": "成都（天府）"},
	]
	for cc in core_cities:
		var cid := str(cc["id"])
		var built: Array = GameState.city_buildings.get(cid, [])
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", SongTheme.make_panel_style(Color(0.09, 0.10, 0.13, 0.90), SongTheme.COL_GOLD, 1, 6, 12, 8))
		var hb := HBoxContainer.new()
		hb.add_theme_constant_override("separation", 8)
		card.add_child(hb)

		var lbl := Label.new()
		lbl.text = "%s（已建 %d/4）" % [str(cc["name"]), built.size()]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_font_size_override("font_size", 14)
		lbl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
		hb.add_child(lbl)

		for fkey in ["shibo", "junqi", "changping", "gewu"]:
			var fdef: Dictionary = RulesEngine.CITY_FACILITIES[fkey]
			var is_built := built.has(fkey)
			var b := Button.new()
			b.text = ("%s ✓" % str(fdef["name"])) if is_built else ("%s (%d银)" % [str(fdef["name"]), int(round(float(fdef["cost_silver"]) * (1.0 + float(GameState.inflation_rate))))])
			b.tooltip_text = str(fdef["desc"])
			SongTheme.style_button(b, "celadon" if is_built else "gold")
			b.disabled = is_built
			var tc: String = cid
			var tf: String = str(fkey)
			b.pressed.connect(func():
				var res := RulesEngine.build_city_facility(GameState, tc, tf)
				if not bool(res["ok"]): EventBus.toast_message.emit(str(res["msg"]))
				refresh()
			)
			hb.add_child(b)
		_cities_vb.add_child(card)

func _refresh_diplomacy() -> void:
	for c in _diplo_vb.get_children():
		c.queue_free()

	var truce_active := int(GameState.mongol_truce_months) > 0
	var m_row := _make_diplo_row("蒙元（漠北）", str(GameState.diplomacy.get("mongol", "war")),
		"停战余 %d 月" % int(GameState.mongol_truce_months) if truce_active else "交战状态",
		[
			{"label": "撕毁北伐" if truce_active else "岁币停战(350银)", "kind": "crimson" if truce_active else "gold", "cb": _on_diplo_mongol_truce},
			{"label": "皇城司细作(120银)", "kind": "ink", "cb": _on_diplo_mongol_spy},
		])
	_diplo_vb.add_child(m_row)

	for t in RulesEngine.DIPLO_TARGETS:
		var fid := str(t["id"])
		var rel := str(GameState.diplomacy.get(fid, "neutral"))
		var has_sea := bool(GameState.maritime_treaties.get(fid, false))
		var status_txt := "市舶已签" if has_sea else "未签市舶"
		var btns: Array = []
		if bool(t["sea_trade"]):
			btns.append({"label": "已签市舶" if has_sea else "市舶通商(150银)", "kind": "celadon" if has_sea else "gold", "disabled": has_sea, "cb": _on_diplo_sea_treaty.bind(fid)})
		btns.append({"label": "和亲结盟(260银)", "kind": "ink", "cb": _on_diplo_marriage.bind(fid)})
		_diplo_vb.add_child(_make_diplo_row(str(t["name"]), rel, status_txt, btns))

func _on_diplo_mongol_truce() -> void:
	var res := RulesEngine.break_mongol_truce(GameState) if int(GameState.mongol_truce_months) > 0 else RulesEngine.negotiate_mongol_truce(GameState)
	if not bool(res["ok"]):
		EventBus.toast_message.emit(str(res["msg"]))
	refresh()

func _on_diplo_mongol_spy() -> void:
	var res := RulesEngine.dispatch_huangchengsi_spy(GameState, "mongol")
	if not bool(res["ok"]):
		EventBus.toast_message.emit(str(res["msg"]))
	refresh()

func _on_diplo_sea_treaty(fid: String) -> void:
	var res := RulesEngine.sign_maritime_treaty(GameState, fid)
	if not bool(res["ok"]):
		EventBus.toast_message.emit(str(res["msg"]))
	refresh()

func _on_diplo_marriage(fid: String) -> void:
	var res := RulesEngine.royal_marriage_diplomacy(GameState, fid)
	if not bool(res["ok"]):
		EventBus.toast_message.emit(str(res["msg"]))
	refresh()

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
