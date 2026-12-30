extends Control
## 《临安风云：山河与沧溟》宋韵双人立绘对话页面（支持双方头像高亮切换、多轮往复对话、打字机演出与互动选项）

var dim_bg: ColorRect
var card_panel: PanelContainer
var left_portrait_box: PanelContainer
var left_portrait: TextureRect
var left_name_lbl: Label
var right_portrait_box: PanelContainer
var right_portrait: TextureRect
var right_name_lbl: Label
var speaker_badge: Label
var body_label: RichTextLabel
var choices_box: VBoxContainer
var next_btn: Button

var _lines: Array[Dictionary] = []
var _choices: Array = []
var _line_idx: int = 0
var _full_text: String = ""
var _shown_chars: float = 0.0
var _typing: bool = false
var _npc_key: String = "qin"

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP

	# 半透明水墨暗底，突出人物对话剧场感
	dim_bg = ColorRect.new()
	dim_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim_bg.color = Color(0.03, 0.05, 0.08, 0.42)
	add_child(dim_bg)

	# 底部居中宋韵朱漆鎏金对话主框
	card_panel = PanelContainer.new()
	card_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	card_panel.offset_left = 68
	card_panel.offset_right = -68
	card_panel.offset_top = -246
	card_panel.offset_bottom = -18
	card_panel.add_theme_stylebox_override("panel", SongTheme.make_lacquer_panel(0.96))
	add_child(card_panel)

	var main_row := HBoxContainer.new()
	main_row.add_theme_constant_override("separation", 18)
	card_panel.add_child(main_row)

	# 左侧：皇帝高清立绘区
	var left_col := VBoxContainer.new()
	left_col.alignment = BoxContainer.ALIGNMENT_CENTER
	left_portrait_box = PanelContainer.new()
	left_portrait_box.add_theme_stylebox_override("panel", SongTheme.make_panel_style(Color(0.14, 0.10, 0.08, 0.85), SongTheme.COL_GOLD, 2, 8, 4, 4))
	left_portrait = TextureRect.new()
	left_portrait.custom_minimum_size = Vector2(168, 168)
	left_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	left_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	left_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	left_portrait_box.add_child(left_portrait)
	left_col.add_child(left_portrait_box)
	left_name_lbl = Label.new()
	left_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left_name_lbl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	left_col.add_child(left_name_lbl)
	main_row.add_child(left_col)

	# 中央：说话人名牌 + 对话正文 + 选项/继续按钮
	var mid_col := VBoxContainer.new()
	mid_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mid_col.add_theme_constant_override("separation", 8)
	main_row.add_child(mid_col)

	speaker_badge = Label.new()
	speaker_badge.add_theme_font_size_override("font_size", 20)
	speaker_badge.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	mid_col.add_child(speaker_badge)

	body_label = RichTextLabel.new()
	body_label.bbcode_enabled = true
	body_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body_label.add_theme_font_size_override("normal_font_size", 17)
	body_label.add_theme_color_override("default_color", SongTheme.COL_TEXT_LIGHT)
	mid_col.add_child(body_label)

	choices_box = VBoxContainer.new()
	choices_box.add_theme_constant_override("separation", 6)
	mid_col.add_child(choices_box)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	next_btn = Button.new()
	next_btn.text = "继续对话 [Space]"
	next_btn.custom_minimum_size = Vector2(160, 34)
	SongTheme.style_button(next_btn, "crimson")
	next_btn.pressed.connect(_on_next_pressed)
	btn_row.add_child(next_btn)
	var close_btn := Button.new()
	close_btn.text = "告辞 [ESC]"
	close_btn.custom_minimum_size = Vector2(110, 34)
	SongTheme.style_button(close_btn, "ink")
	close_btn.pressed.connect(close_dialogue)
	btn_row.add_child(close_btn)
	mid_col.add_child(btn_row)

	# 右侧：受访人物高清立绘区
	var right_col := VBoxContainer.new()
	right_col.alignment = BoxContainer.ALIGNMENT_CENTER
	right_portrait_box = PanelContainer.new()
	right_portrait_box.add_theme_stylebox_override("panel", SongTheme.make_panel_style(Color(0.11, 0.13, 0.16, 0.85), SongTheme.COL_GOLD, 2, 8, 4, 4))
	right_portrait = TextureRect.new()
	right_portrait.custom_minimum_size = Vector2(168, 168)
	right_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	right_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	right_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	right_portrait_box.add_child(right_portrait)
	right_col.add_child(right_portrait_box)
	right_name_lbl = Label.new()
	right_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right_name_lbl.add_theme_color_override("font_color", SongTheme.COL_TEXT_LIGHT)
	right_col.add_child(right_name_lbl)
	main_row.add_child(right_col)

func _make_box_style(bg_col: Color, border_col: Color, bw: int, radius: int) -> StyleBoxFlat:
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
	sb.content_margin_left = 12
	sb.content_margin_right = 12
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb

func open_conversation(speaker: String, title: String, first_text: String, choices: Array = []) -> void:
	_npc_key = _portrait_key_for_speaker(speaker)
	var emp_key := "incognito" if GameState.is_incognito else "emperor"
	var emp_title := "微服 · 赵公子" if GameState.is_incognito else ("大宋官家 · " + GameState.emperor_name)

	left_portrait.texture = PixelArtFactory.make_portrait_texture(emp_key)
	left_name_lbl.text = emp_title
	right_portrait.texture = PixelArtFactory.make_portrait_texture(_npc_key)
	right_name_lbl.text = "%s\n[%s]" % [speaker, title]

	# 自动编排双人往复对话（受访人物先言 → 皇帝回应 → 弹出互动选项）
	var emp_reply := _build_emperor_reply(speaker)
	_lines = [
		{"side": "right", "speaker": "%s · %s" % [speaker, title], "text": first_text},
		{"side": "left", "speaker": emp_title, "text": emp_reply},
	]
	_choices = choices if not choices.is_empty() else _build_default_choices(speaker)
	_line_idx = 0
	visible = true
	_show_current_line()
	EventBus.sound_requested.emit("click")

func _build_emperor_reply(speaker: String) -> String:
	if GameState.is_incognito:
		return "多谢%s坦诚相告，在下定将今日所闻铭记于心，不负临安百姓。" % speaker
	if "孟珙" in speaker:
		return "爱卿镇守荆襄劳苦功高！朕定全力筹措军械粮饷，早日共复中原故土！"
	if "秦九韶" in speaker:
		return "格物致知乃大宋中兴之本，朕准爱卿放手研造蒸汽与火器奇观！"
	if "谢" in speaker or "苏" in speaker or "贾" in speaker:
		return "皇后与六宫辛苦了。待江山稳固，朕定常来御花园与爱妃共赏西湖月色。"
	if "林挽澜" in speaker:
		return "沧溟海权关乎大宋国运，钱塘船坞务必日夜赶工，早成铁甲巨舰！"
	if "文天祥" in speaker:
		return "少年强则大宋强，太学多出如卿这般栋梁，何愁神州不复！"
	return "爱卿所言甚善，朕已知晓，这就传旨施行！"

func _build_default_choices(speaker: String) -> Array:
	var out: Array = []
	if "孟珙" in speaker:
		out.append({"label": "⚔️ 拨银 100 贯犒赏荆襄三军（武略+3，火药+40）", "cb": func():
			if GameState.silver >= 100:
				GameState.silver -= 100
				GameState.stats["martial"] = mini(100, int(GameState.stats["martial"]) + 3)
				GameState.resources["gunpowder"] = int(GameState.resources["gunpowder"]) + 40
				EventBus.toast_message.emit("⚔️ 犒赏三军成功！武略+3、火药+40！")
				EventBus.state_changed.emit()
		})
	elif "秦九韶" in speaker:
		out.append({"label": "🔬 拨银 100 贯资助天工格物院（科研点+35）", "cb": func():
			if GameState.silver >= 100:
				GameState.silver -= 100
				GameState.science_points += 35
				EventBus.toast_message.emit("🔬 资助格物院成功！科研点 +35！")
				EventBus.state_changed.emit()
		})
	elif "柳如眉" in speaker:
		out.append({"label": "🕵️ 顺藤摸瓜查办贪腐（追赃+180银，贪腐-3%）", "cb": func():
			GameState.silver += 180
			GameState.corruption = maxf(0.02, GameState.corruption - 0.03)
			GameState.city_prosperity = minf(100.0, GameState.city_prosperity + 4.0)
			EventBus.toast_message.emit("🕵️ 暗访破案！追缴赃银+180，临安繁荣+4%！")
			EventBus.state_changed.emit()
		})
	elif "谢" in speaker:
		out.append({"label": "🍵 留宿坤宁殿品茗小憩（健康+8，皇后好感+6）", "cb": func():
			GameState.stats["health"] = mini(100, int(GameState.stats["health"]) + 8)
			if GameState.harem.has("xie_queen"):
				GameState.harem["xie_queen"]["favor"] = mini(100, int(GameState.harem["xie_queen"]["favor"]) + 6)
			EventBus.toast_message.emit("🍵 坤宁殿小憩，龙体健康+8，皇后好感+6！")
			EventBus.state_changed.emit()
		})
	elif "文天祥" in speaker:
		out.append({"label": "📜 与太学诸生论政（政务+2，策略点+20）", "cb": func():
			GameState.stats["admin"] = mini(100, int(GameState.stats["admin"]) + 2)
			GameState.policy_points += 20
			EventBus.toast_message.emit("📜 太学论政大有所获！政务+2，策略点+20！")
			EventBus.state_changed.emit()
		})
	elif "林挽澜" in speaker:
		out.append({"label": "⚓ 拨银 100 贯增购造船良材（珍木+50，繁荣+3%）", "cb": func():
			if GameState.silver >= 100:
				GameState.silver -= 100
				GameState.resources["timber"] = int(GameState.resources["timber"]) + 50
				GameState.city_prosperity = minf(100.0, GameState.city_prosperity + 3.0)
				EventBus.toast_message.emit("⚓ 钱塘船坞备料充足！珍木+50，繁荣+3%！")
				EventBus.state_changed.emit()
		})
	out.append({"label": "👋 勉励几句并继续巡幸（威望+1）", "cb": func():
		GameState.stats["prestige"] = mini(100, int(GameState.stats["prestige"]) + 1)
		EventBus.state_changed.emit()
	})
	return out

func _show_current_line() -> void:
	for ch in choices_box.get_children():
		ch.queue_free()
	var line: Dictionary = _lines[_line_idx]
	var is_left := (str(line["side"]) == "left")
	speaker_badge.text = "【%s】" % str(line["speaker"])
	_full_text = str(line["text"])
	_shown_chars = 0.0
	_typing = true
	body_label.text = ""

	# 正在说话的一方高亮，倾听的一方柔暗
	left_portrait_box.modulate = Color(1.0, 1.0, 1.0) if is_left else Color(0.58, 0.58, 0.65)
	right_portrait_box.modulate = Color(0.58, 0.58, 0.65) if is_left else Color(1.0, 1.0, 1.0)

	var is_last := (_line_idx >= _lines.size() - 1)
	next_btn.visible = not is_last
	if is_last:
		_populate_choices()

func _populate_choices() -> void:
	for ch in choices_box.get_children():
		ch.queue_free()
	for item in _choices:
		var b := Button.new()
		b.text = str(item.get("label", "确定"))
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(func():
			var cb = item.get("cb", item.get("callback", null))
			if cb is Callable:
				cb.call()
			EventBus.sound_requested.emit("coin")
			close_dialogue()
		)
		choices_box.add_child(b)

func _on_next_pressed() -> void:
	if _typing:
		_typing = false
		body_label.text = _full_text
		return
	if _line_idx < _lines.size() - 1:
		_line_idx += 1
		_show_current_line()
		EventBus.sound_requested.emit("click")
	else:
		close_dialogue()

func close_dialogue() -> void:
	visible = false

func _process(delta: float) -> void:
	if not visible or not _typing:
		return
	_shown_chars += delta * AudioManager.text_speed
	var count := mini(_full_text.length(), int(_shown_chars))
	body_label.text = _full_text.substr(0, count)
	if count >= _full_text.length():
		_typing = false

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER:
			_on_next_pressed()
			get_viewport().set_input_as_handled()
		elif event.keycode == KEY_ESCAPE:
			close_dialogue()
			get_viewport().set_input_as_handled()

func _portrait_key_for_speaker(speaker: String) -> String:
	if "孟珙" in speaker: return "meng"
	if "秦九韶" in speaker: return "qin"
	if "文天祥" in speaker: return "wen"
	if "谢" in speaker: return "xie"
	if "柳如眉" in speaker: return "liu"
	if "林挽澜" in speaker: return "lin"
	if "苏婉儿" in speaker: return "su"
	if "贾" in speaker: return "jia"
	if "公主" in speaker or "皇女" in speaker or "姬" in speaker: return "foreign"
	return "incognito" if GameState.is_incognito else "emperor"
