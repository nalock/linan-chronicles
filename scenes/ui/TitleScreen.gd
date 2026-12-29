extends Control
## 《临安风云：山河与沧溟》宋韵登录主界面 & 暂停御档菜单
## 包含：新建游戏、继续游戏（3 槽位御档）、系统设置（音量/全屏/语速持久化）、离开游戏（宋式确认框）

signal new_game_started()
signal game_loaded()
signal resume_requested()
signal returned_to_title()

var bg_rect: TextureRect
var dim_scrim: ColorRect
var is_pause_mode: bool = false

var btn_primary: Button
var btn_continue: Button
var btn_saves: Button
var btn_settings: Button
var btn_back_title: Button
var btn_quit: Button

var right_drawer: PanelContainer
var saves_box: VBoxContainer
var settings_box: VBoxContainer
var slot_rows: Array[Dictionary] = []

var bgm_slider: HSlider
var bgm_val_lbl: Label
var sfx_slider: HSlider
var sfx_val_lbl: Label
var speed_slider: HSlider
var speed_val_lbl: Label
var fullscreen_chk: CheckButton
var mute_chk: CheckButton

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = SongTheme.build_global_theme()

	# 1. 全屏青绿山水临安皇城登录画卷
	bg_rect = TextureRect.new()
	bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var bg_tex := SongTheme.load_texture("res://assets/ui/title_screen_bg.jpg")
	if bg_tex != null:
		bg_rect.texture = bg_tex
	add_child(bg_rect)

	dim_scrim = ColorRect.new()
	dim_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim_scrim.color = Color(0.04, 0.05, 0.08, 0.42)
	add_child(dim_scrim)

	# 2. 左侧宋韵竖排牌匾与主功能列
	var left_panel := PanelContainer.new()
	left_panel.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	left_panel.offset_left = 48
	left_panel.offset_right = 430
	left_panel.offset_top = 46
	left_panel.offset_bottom = -46
	left_panel.add_theme_stylebox_override("panel", SongTheme.make_panel_style(Color(0.08, 0.09, 0.12, 0.88), SongTheme.COL_GOLD, 3, 12, 26, 24))
	add_child(left_panel)

	var lvb := VBoxContainer.new()
	lvb.add_theme_constant_override("separation", 14)
	left_panel.add_child(lvb)

	var seal_row := HBoxContainer.new()
	seal_row.alignment = BoxContainer.ALIGNMENT_CENTER
	seal_row.add_theme_constant_override("separation", 10)
	seal_row.add_child(SongTheme.make_seal_badge("端平元年"))
	var era_lbl := Label.new()
	era_lbl.text = "公元一二三四年 · 南宋临安"
	era_lbl.add_theme_font_size_override("font_size", 14)
	era_lbl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	seal_row.add_child(era_lbl)
	lvb.add_child(seal_row)

	var title_lbl := Label.new()
	title_lbl.text = "临安风云"
	title_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title_lbl.add_theme_font_size_override("font_size", 46)
	title_lbl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	lvb.add_child(title_lbl)

	var sub_lbl := Label.new()
	sub_lbl.text = "— 山河与沧溟 —"
	sub_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub_lbl.add_theme_font_size_override("font_size", 20)
	sub_lbl.add_theme_color_override("font_color", SongTheme.COL_TEXT_LIGHT)
	lvb.add_child(sub_lbl)

	var desc_lbl := Label.new()
	desc_lbl.text = "皇帝模拟经营 × 大宋皇宫上朝 × 陆海空大战略"
	desc_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc_lbl.add_theme_font_size_override("font_size", 13)
	desc_lbl.add_theme_color_override("font_color", SongTheme.COL_TEXT_SUB)
	lvb.add_child(desc_lbl)

	lvb.add_child(HSeparator.new())

	# 主按钮组
	btn_primary = _make_menu_btn("👑  新建游戏 · 登基临朝", "crimson", _on_primary_pressed)
	lvb.add_child(btn_primary)

	btn_continue = _make_menu_btn("📜  继续游戏 · 读取御档", "gold", _on_continue_pressed)
	lvb.add_child(btn_continue)

	btn_saves = _make_menu_btn("💾  保存 / 读取御档", "celadon", func(): _show_drawer("saves"))
	lvb.add_child(btn_saves)

	btn_settings = _make_menu_btn("⚙️  系统设置", "ink", func(): _show_drawer("settings"))
	lvb.add_child(btn_settings)

	btn_back_title = _make_menu_btn("🏯  返回主标题", "ink", _on_back_to_title_pressed)
	lvb.add_child(btn_back_title)

	btn_quit = _make_menu_btn("🚪  离开游戏", "ink", _on_quit_pressed)
	lvb.add_child(btn_quit)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lvb.add_child(spacer)

	var foot := Label.new()
	foot.text = "Godot 4.8 · 凤凰山大内御制"
	foot.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	foot.add_theme_font_size_override("font_size", 12)
	foot.add_theme_color_override("font_color", Color(0.70, 0.68, 0.62, 0.80))
	lvb.add_child(foot)

	# 3. 右侧抽屉面板（用于展开 3 槽位御档 或 系统设置）
	right_drawer = PanelContainer.new()
	right_drawer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	right_drawer.offset_left = 470
	right_drawer.offset_right = -48
	right_drawer.offset_top = 74
	right_drawer.offset_bottom = -74
	right_drawer.visible = false
	right_drawer.add_theme_stylebox_override("panel", SongTheme.make_panel_style(Color(0.08, 0.09, 0.12, 0.92), SongTheme.COL_GOLD, 2, 12, 24, 20))
	add_child(right_drawer)

	var r_wrap := VBoxContainer.new()
	r_wrap.add_theme_constant_override("separation", 12)
	right_drawer.add_child(r_wrap)

	_build_saves_box(r_wrap)
	_build_settings_box(r_wrap)

	open_title()

func _make_menu_btn(txt: String, kind: String, cb: Callable) -> Button:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(0, 48)
	b.add_theme_font_size_override("font_size", 17)
	SongTheme.style_button(b, kind)
	b.pressed.connect(func():
		EventBus.sound_requested.emit("click")
		cb.call()
	)
	return b

func _build_saves_box(parent: VBoxContainer) -> void:
	saves_box = VBoxContainer.new()
	saves_box.add_theme_constant_override("separation", 12)
	saves_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(saves_box)

	var head := HBoxContainer.new()
	var title := Label.new()
	title.text = "📜 大宋帝国御档（3 槽位本地存档）"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close_b := Button.new()
	close_b.text = "收起 ✕"
	SongTheme.style_button(close_b, "ink")
	close_b.pressed.connect(func(): right_drawer.visible = false)
	head.add_child(close_b)
	saves_box.add_child(head)
	saves_box.add_child(HSeparator.new())

	for s in range(1, 4):
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", SongTheme.make_panel_style(Color(0.13, 0.12, 0.14, 0.94), Color(0.68, 0.55, 0.28), 2, 8, 16, 12))
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)
		card.add_child(row)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var s_title := Label.new()
		s_title.text = "御档槽位 %d" % s
		s_title.add_theme_font_size_override("font_size", 16)
		s_title.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
		var s_desc := Label.new()
		s_desc.add_theme_font_size_override("font_size", 14)
		s_desc.add_theme_color_override("font_color", SongTheme.COL_TEXT_LIGHT)
		info_vb.add_child(s_title)
		info_vb.add_child(s_desc)
		row.add_child(info_vb)

		var b_save := Button.new()
		b_save.text = "💾 保存"
		b_save.custom_minimum_size = Vector2(96, 38)
		SongTheme.style_button(b_save, "celadon")
		var slot_idx: int = s
		b_save.pressed.connect(func():
			GameState.save_game(slot_idx)
			refresh_slots()
		)

		var b_load := Button.new()
		b_load.text = "📂 读取"
		b_load.custom_minimum_size = Vector2(96, 38)
		SongTheme.style_button(b_load, "crimson")
		b_load.pressed.connect(func():
			if GameState.load_game(slot_idx):
				visible = false
				right_drawer.visible = false
				game_loaded.emit()
		)
		row.add_child(b_save)
		row.add_child(b_load)
		saves_box.add_child(card)
		slot_rows.append({"slot": s, "lbl": s_desc, "save_btn": b_save, "load_btn": b_load})

func _build_settings_box(parent: VBoxContainer) -> void:
	settings_box = VBoxContainer.new()
	settings_box.add_theme_constant_override("separation", 14)
	settings_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(settings_box)

	var head := HBoxContainer.new()
	var title := Label.new()
	title.text = "⚙️ 系统与视听设置"
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(title)
	var close_b := Button.new()
	close_b.text = "收起 ✕"
	SongTheme.style_button(close_b, "ink")
	close_b.pressed.connect(func(): right_drawer.visible = false)
	head.add_child(close_b)
	settings_box.add_child(head)
	settings_box.add_child(HSeparator.new())

	# BGM 音量
	var r_bgm := HBoxContainer.new()
	var l_bgm := Label.new()
	l_bgm.text = "🎵 宋韵配乐音量"
	l_bgm.custom_minimum_size = Vector2(180, 0)
	bgm_slider = HSlider.new()
	bgm_slider.min_value = 0.0
	bgm_slider.max_value = 100.0
	bgm_slider.step = 1.0
	bgm_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bgm_val_lbl = Label.new()
	bgm_val_lbl.custom_minimum_size = Vector2(56, 0)
	bgm_slider.value_changed.connect(func(v: float):
		AudioManager.set_bgm_volume(v / 100.0)
		bgm_val_lbl.text = "%d%%" % int(v)
	)
	r_bgm.add_child(l_bgm); r_bgm.add_child(bgm_slider); r_bgm.add_child(bgm_val_lbl)
	settings_box.add_child(r_bgm)

	# SFX 音量
	var r_sfx := HBoxContainer.new()
	var l_sfx := Label.new()
	l_sfx.text = "🔔 界面与战鼓音效"
	l_sfx.custom_minimum_size = Vector2(180, 0)
	sfx_slider = HSlider.new()
	sfx_slider.min_value = 0.0
	sfx_slider.max_value = 100.0
	sfx_slider.step = 1.0
	sfx_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sfx_val_lbl = Label.new()
	sfx_val_lbl.custom_minimum_size = Vector2(56, 0)
	sfx_slider.value_changed.connect(func(v: float):
		AudioManager.set_sfx_volume(v / 100.0)
		sfx_val_lbl.text = "%d%%" % int(v)
	)
	r_sfx.add_child(l_sfx); r_sfx.add_child(sfx_slider); r_sfx.add_child(sfx_val_lbl)
	settings_box.add_child(r_sfx)

	# 对话文字速度
	var r_spd := HBoxContainer.new()
	var l_spd := Label.new()
	l_spd.text = "✍️ 奏折对话语速"
	l_spd.custom_minimum_size = Vector2(180, 0)
	speed_slider = HSlider.new()
	speed_slider.min_value = 20.0
	speed_slider.max_value = 120.0
	speed_slider.step = 4.0
	speed_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	speed_val_lbl = Label.new()
	speed_val_lbl.custom_minimum_size = Vector2(72, 0)
	speed_slider.value_changed.connect(func(v: float):
		AudioManager.text_speed = v
		speed_val_lbl.text = "%d字/秒" % int(v)
	)
	r_spd.add_child(l_spd); r_spd.add_child(speed_slider); r_spd.add_child(speed_val_lbl)
	settings_box.add_child(r_spd)

	# 静音与全屏
	mute_chk = CheckButton.new()
	mute_chk.text = "🔇 全局静音"
	mute_chk.toggled.connect(func(pressed: bool):
		AudioManager.muted = pressed
		AudioManager._apply_volumes()
	)
	settings_box.add_child(mute_chk)

	fullscreen_chk = CheckButton.new()
	fullscreen_chk.text = "🖥️ 全屏沉浸显示"
	fullscreen_chk.toggled.connect(func(pressed: bool):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if pressed else DisplayServer.WINDOW_MODE_WINDOWED)
	)
	settings_box.add_child(fullscreen_chk)

	var save_row := HBoxContainer.new()
	save_row.alignment = BoxContainer.ALIGNMENT_END
	var b_apply := Button.new()
	b_apply.text = "✅ 保存设置"
	b_apply.custom_minimum_size = Vector2(140, 42)
	SongTheme.style_button(b_apply, "crimson")
	b_apply.pressed.connect(func():
		AudioManager.save_settings()
		EventBus.sound_requested.emit("coin")
		EventBus.toast_message.emit("⚙️ 系统设置已保存至本地！")
	)
	save_row.add_child(b_apply)
	settings_box.add_child(save_row)

func _sync_settings_ui() -> void:
	bgm_slider.set_value_no_signal(AudioManager.bgm_volume * 100.0)
	bgm_val_lbl.text = "%d%%" % int(AudioManager.bgm_volume * 100.0)
	sfx_slider.set_value_no_signal(AudioManager.sfx_volume * 100.0)
	sfx_val_lbl.text = "%d%%" % int(AudioManager.sfx_volume * 100.0)
	speed_slider.set_value_no_signal(AudioManager.text_speed)
	speed_val_lbl.text = "%d字/秒" % int(AudioManager.text_speed)
	mute_chk.set_pressed_no_signal(AudioManager.muted)
	fullscreen_chk.set_pressed_no_signal(DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN)

func _show_drawer(which: String) -> void:
	right_drawer.visible = true
	saves_box.visible = (which == "saves")
	settings_box.visible = (which == "settings")
	if which == "saves":
		refresh_slots()
	else:
		_sync_settings_ui()

func open_title() -> void:
	is_pause_mode = false
	bg_rect.visible = true
	dim_scrim.color = Color(0.04, 0.05, 0.08, 0.36)
	btn_primary.text = "👑  新建游戏 · 登基临朝"
	btn_continue.visible = true
	btn_continue.disabled = not GameState.has_any_save()
	btn_continue.text = "📜  继续游戏 · 续写大宋" if GameState.has_any_save() else "📜  继续游戏（暂无御档）"
	btn_saves.visible = false
	btn_back_title.visible = false
	right_drawer.visible = false
	refresh_slots()
	visible = true

func open_pause() -> void:
	is_pause_mode = true
	bg_rect.visible = false
	dim_scrim.color = Color(0.03, 0.04, 0.07, 0.72)
	btn_primary.text = "▶  继续理政 · 返回游戏"
	btn_continue.visible = false
	btn_saves.visible = true
	btn_back_title.visible = true
	right_drawer.visible = false
	refresh_slots()
	visible = true

func open_menu(in_game: bool) -> void:
	if in_game:
		open_pause()
	else:
		open_title()

func refresh_slots() -> void:
	for item in slot_rows:
		var s: int = int(item["slot"])
		var lbl: Label = item["lbl"]
		var save_b: Button = item["save_btn"]
		var load_b: Button = item["load_btn"]
		var info := GameState.get_save_slot_info(s)
		lbl.text = info
		save_b.visible = is_pause_mode
		load_b.disabled = (info == "空存档位" or info == "损坏存档")

func _on_primary_pressed() -> void:
	if is_pause_mode:
		visible = false
		resume_requested.emit()
	else:
		GameState.reset_new_game()
		visible = false
		EventBus.sound_requested.emit("fanfare")
		new_game_started.emit()

func _on_continue_pressed() -> void:
	if not GameState.has_any_save():
		return
	_show_drawer("saves")

func _on_back_to_title_pressed() -> void:
	SongTheme.show_confirm_dialog(
		self,
		"返回登录主界面",
		"返回主标题前请确认已保存御档，未保存的本回合进度将不会自动写入存档。是否返回主界面？",
		"返回主标题",
		"留在大内",
		func():
			returned_to_title.emit()
			open_title()
	)

func _on_quit_pressed() -> void:
	SongTheme.show_confirm_dialog(
		self,
		"退朝离宫 · 离开游戏",
		"陛下确定要离开《临安风云：山河与沧溟》吗？建议离开前先在御档中保存当前大宋社稷进度。",
		"确定离开",
		"继续理政",
		func(): get_tree().quit()
	)
