extends ColorRect
## 模块 F3：宋韵主菜单、3 槽位存档/读档面板、新手引导与音效设置

signal new_game_started()
signal game_loaded()

var slot_rows: Array[Dictionary] = []
var guide_box: PanelContainer
var mute_btn: Button
var is_in_game_menu: bool = false
var resume_btn: Button

func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	color = Color(0.05, 0.08, 0.13, 0.88)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	var panel := PanelContainer.new()
	panel.custom_minimum_size = Vector2(760, 540)
	center.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var title := Label.new()
	title.text = "《临安风云：山河与沧溟》"
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 32)
	title.modulate = Color(1.0, 0.90, 0.56)
	vb.add_child(title)

	var sub := Label.new()
	sub.text = "端平元年(1234) HD-2D 皇帝模拟经营 × 陆海空六角格《大战略》完整版"
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.modulate = Color(0.84, 0.88, 0.92)
	vb.add_child(sub)

	var act_row := HBoxContainer.new()
	act_row.alignment = BoxContainer.ALIGNMENT_CENTER
	resume_btn = Button.new()
	resume_btn.text = "▶ 进入临安皇宫 / 继续游戏"
	resume_btn.custom_minimum_size = Vector2(220, 40)
	resume_btn.pressed.connect(func():
		visible = false
		EventBus.sound_requested.emit("fanfare")
		if not is_in_game_menu:
			is_in_game_menu = true
			new_game_started.emit()
	)
	act_row.add_child(resume_btn)

	mute_btn = Button.new()
	mute_btn.text = "🔊 宋韵配乐：开启"
	mute_btn.custom_minimum_size = Vector2(160, 40)
	mute_btn.pressed.connect(func():
		var m := AudioManager.toggle_mute()
		mute_btn.text = "🔇 宋韵配乐：静音" if m else "🔊 宋韵配乐：开启"
	)
	act_row.add_child(mute_btn)

	var guide_btn := Button.new()
	guide_btn.text = "📖 新手玩法指引"
	guide_btn.custom_minimum_size = Vector2(150, 40)
	guide_btn.pressed.connect(func(): guide_box.visible = not guide_box.visible)
	act_row.add_child(guide_btn)
	vb.add_child(act_row)

	# 3 槽位存档 / 读档区
	var save_title := Label.new()
	save_title.text = "💾 帝国御档（3 槽位本地存档 user://saves/）"
	save_title.modulate = Color(0.95, 0.86, 0.58)
	vb.add_child(save_title)

	for s in range(1, 4):
		var row := HBoxContainer.new()
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(lbl)
		var b_save := Button.new()
		b_save.text = "保存至槽位 %d" % s
		b_save.pressed.connect(func(): GameState.save_game(s); refresh_slots())
		var b_load := Button.new()
		b_load.text = "读取槽位 %d" % s
		b_load.pressed.connect(func():
			if GameState.load_game(s):
				is_in_game_menu = true
				visible = false
				game_loaded.emit()
		)
		row.add_child(b_save); row.add_child(b_load)
		vb.add_child(row)
		slot_rows.append({"slot": s, "lbl": lbl})

	# 新手引导折叠说明
	guide_box = PanelContainer.new()
	guide_box.visible = true
	var g_lbl := Label.new()
	g_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	g_lbl.text = (
		"【四步开局指引】\n"
		+ "1. 临安皇宫 & 二十坊：左键拖拽平移视角、滚轮缩放、点击路面或底部坊区按钮自动沿街道过桥巡幸；按 E 与名臣对话（换微服可闻民间贪腐真言）。\n"
		+ "2. 早朝·奏折·皇城司：点击顶部【朝堂奏折】裁决主战/主和派辩论、识别虚报奏折并命皇城司抄家追赃。\n"
		+ "3. 科技·国策·经济：在【双树科技】点亮铜炮/焦炭高炉/蒸汽铁甲舰/飞艇；在【户部经济】调税率、稳会子、扩建皇城与委任北方知府。\n"
		+ "4. 3D 世界大舆图战棋：点击大宋 3D 军团高亮行军与攻击范围，点击宋城征兵、按 G 跨时代换装、点击敌城攻城或外交，点【结束战略回合】推演天下！"
	)
	guide_box.add_child(g_lbl)
	vb.add_child(guide_box)
	refresh_slots()

func open_menu(in_game: bool) -> void:
	is_in_game_menu = in_game
	resume_btn.text = "▶ 返回游戏" if in_game else "▶ 端平元年 · 开始新局"
	refresh_slots()
	visible = true

func refresh_slots() -> void:
	for item in slot_rows:
		var s: int = int(item["slot"])
		var lbl: Label = item["lbl"]
		lbl.text = "存档位 %d：%s" % [s, GameState.get_save_slot_info(s)]
