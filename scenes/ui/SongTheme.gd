class_name SongTheme
extends RefCounted
## 《临安风云：山河与沧溟》宋韵美学 UI 主题与对话弹窗工具箱
## 统一视觉规范：宋代沉墨玄黑 × 朱砂宫红 × 鎏金边饰 × 汝窑天青 × 宣纸奏折

const COL_INK_BG       := Color(0.08, 0.09, 0.12, 0.93)
const COL_ROSEWOOD_BG  := Color(0.14, 0.10, 0.08, 0.95)
const COL_CRIMSON_BG   := Color(0.32, 0.08, 0.08, 0.95)
const COL_CELADON_BG   := Color(0.10, 0.17, 0.19, 0.93)
const COL_PARCHMENT_BG := Color(0.93, 0.88, 0.76, 0.98)

const COL_GOLD         := Color(0.86, 0.69, 0.30, 1.0)
const COL_GOLD_BRIGHT  := Color(1.00, 0.91, 0.58, 1.0)
const COL_CRIMSON      := Color(0.76, 0.18, 0.15, 1.0)
const COL_CELADON      := Color(0.45, 0.72, 0.70, 1.0)
const COL_TEXT_LIGHT   := Color(0.95, 0.92, 0.85, 1.0)
const COL_TEXT_SUB     := Color(0.78, 0.76, 0.70, 1.0)
const COL_TEXT_INK     := Color(0.14, 0.11, 0.09, 1.0)

static var _tex_cache: Dictionary = {}
static var _song_font: SystemFont = null

static func get_song_font() -> Font:
	if _song_font == null:
		_song_font = SystemFont.new()
		_song_font.font_names = PackedStringArray([
			"Noto Serif CJK SC", "Source Han Serif SC", "Songti SC", "STSong",
			"SimSun", "FangSong", "KaiTi", "Microsoft YaHei", "PingFang SC"
		])
		_song_font.antialiasing = TextServer.FONT_ANTIALIASING_LCD
	return _song_font

static func load_texture(res_path: String) -> Texture2D:
	if _tex_cache.has(res_path):
		return _tex_cache[res_path]
	if ResourceLoader.exists(res_path):
		var res: Resource = ResourceLoader.load(res_path)
		if res is Texture2D:
			_tex_cache[res_path] = res
			return res
	var abs_path: String = ProjectSettings.globalize_path(res_path)
	if FileAccess.file_exists(abs_path):
		var img := Image.new()
		if img.load(abs_path) == OK:
			var tex := ImageTexture.create_from_image(img)
			_tex_cache[res_path] = tex
			return tex
	return null

static func make_9slice_style(res_path: String, margin: float = 36.0, pad_x: int = 14, pad_y: int = 10, modulate_col: Color = Color.WHITE) -> StyleBox:
	var tex := load_texture(res_path)
	if tex != null:
		var st := StyleBoxTexture.new()
		st.texture = tex
		st.texture_margin_left = margin
		st.texture_margin_right = margin
		st.texture_margin_top = margin
		st.texture_margin_bottom = margin
		st.content_margin_left = float(pad_x)
		st.content_margin_right = float(pad_x)
		st.content_margin_top = float(pad_y)
		st.content_margin_bottom = float(pad_y)
		st.modulate_color = modulate_col
		return st
	return make_panel_style(COL_INK_BG, COL_GOLD, 2, 8, pad_x, pad_y)

static func make_panel_style(bg: Color, border: Color, bw: int = 2, radius: int = 8, pad_x: int = 12, pad_y: int = 9) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.border_width_left = bw
	sb.border_width_right = bw
	sb.border_width_top = bw
	sb.border_width_bottom = bw
	sb.corner_radius_top_left = radius
	sb.corner_radius_top_right = radius
	sb.corner_radius_bottom_left = radius
	sb.corner_radius_bottom_right = radius
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y
	sb.shadow_color = Color(0.0, 0.0, 0.0, 0.38)
	sb.shadow_size = 6
	sb.shadow_offset = Vector2(0, 3)
	return sb

static func make_lacquer_panel(alpha: float = 0.93) -> StyleBox:
	return make_9slice_style("res://assets/ui/panel_lacquer_9slice.png", 26.0, 20, 14, Color(1.0, 1.0, 1.0, alpha))

static func make_crimson_panel() -> StyleBox:
	return make_9slice_style("res://assets/ui/btn_crimson_9slice.png", 26.0, 24, 14, Color.WHITE)

static func make_parchment_panel() -> StyleBox:
	return make_9slice_style("res://assets/ui/panel_parchment_9slice.png", 26.0, 22, 16, Color.WHITE)

static func make_celadon_panel() -> StyleBoxFlat:
	return make_panel_style(COL_CELADON_BG, COL_CELADON, 2, 8, 12, 9)

static func style_button(btn: Button, kind: String = "ink") -> void:
	var bg_norm := Color(0.14, 0.15, 0.19, 0.94)
	var bg_hov  := Color(0.24, 0.20, 0.14, 0.98)
	var bg_prs  := Color(0.36, 0.12, 0.10, 0.98)
	var bd_norm := Color(0.72, 0.58, 0.28, 0.92)
	var bd_hov  := COL_GOLD_BRIGHT
	var txt_col := COL_TEXT_LIGHT

	if kind == "crimson":
		bg_norm = Color(0.48, 0.11, 0.10, 0.96)
		bg_hov  = Color(0.62, 0.15, 0.13, 1.0)
		bg_prs  = Color(0.34, 0.07, 0.07, 1.0)
		bd_norm = COL_GOLD_BRIGHT
		txt_col = COL_GOLD_BRIGHT
	elif kind == "gold":
		bg_norm = Color(0.62, 0.45, 0.15, 0.97)
		bg_hov  = Color(0.76, 0.57, 0.20, 1.0)
		bg_prs  = Color(0.46, 0.32, 0.10, 1.0)
		bd_norm = COL_GOLD_BRIGHT
		txt_col = Color(0.09, 0.06, 0.04, 1.0)
	elif kind == "celadon":
		bg_norm = Color(0.13, 0.27, 0.29, 0.95)
		bg_hov  = Color(0.18, 0.36, 0.38, 1.0)
		bg_prs  = Color(0.09, 0.20, 0.22, 1.0)
		bd_norm = COL_CELADON
		txt_col = Color(0.92, 0.98, 0.96, 1.0)
	elif kind == "parchment":
		bg_norm = Color(0.86, 0.79, 0.64, 0.98)
		bg_hov  = Color(0.94, 0.87, 0.72, 1.0)
		bg_prs  = Color(0.76, 0.68, 0.52, 1.0)
		bd_norm = Color(0.55, 0.38, 0.16, 1.0)
		txt_col = COL_TEXT_INK

	var s_norm := make_panel_style(bg_norm, bd_norm, 2, 6, 10, 6)
	s_norm.shadow_size = 2
	var s_hov := make_panel_style(bg_hov, bd_hov, 2, 6, 10, 6)
	s_hov.shadow_size = 4
	var s_prs := make_panel_style(bg_prs, COL_GOLD_BRIGHT, 2, 6, 10, 6)
	s_prs.shadow_size = 1
	var s_dis := make_panel_style(Color(0.12, 0.12, 0.14, 0.55), Color(0.35, 0.33, 0.30, 0.50), 1, 6, 10, 6)
	s_dis.shadow_size = 0

	btn.add_theme_stylebox_override("normal", s_norm)
	btn.add_theme_stylebox_override("hover", s_hov)
	btn.add_theme_stylebox_override("pressed", s_prs)
	btn.add_theme_stylebox_override("disabled", s_dis)
	btn.add_theme_stylebox_override("focus", s_hov)
	btn.add_theme_color_override("font_color", txt_col)
	btn.add_theme_color_override("font_hover_color", COL_GOLD_BRIGHT if kind != "gold" and kind != "parchment" else txt_col)
	btn.add_theme_color_override("font_pressed_color", COL_GOLD_BRIGHT if kind != "gold" and kind != "parchment" else txt_col)
	btn.add_theme_color_override("font_disabled_color", Color(0.55, 0.54, 0.52, 0.75))

static func build_global_theme() -> Theme:
	var th := Theme.new()
	th.default_font = get_song_font()
	th.default_font_size = 14
	th.set_stylebox("panel", "PanelContainer", make_lacquer_panel(0.95))

	var b_norm := make_panel_style(Color(0.14, 0.15, 0.19, 0.94), Color(0.68, 0.55, 0.26, 0.88), 2, 6, 10, 6)
	b_norm.shadow_size = 2
	var b_hov := make_panel_style(Color(0.24, 0.19, 0.14, 0.98), COL_GOLD_BRIGHT, 2, 6, 10, 6)
	b_hov.shadow_size = 3
	var b_prs := make_panel_style(Color(0.36, 0.12, 0.10, 0.98), COL_GOLD_BRIGHT, 2, 6, 10, 6)
	b_prs.shadow_size = 1
	var b_dis := make_panel_style(Color(0.12, 0.12, 0.14, 0.55), Color(0.35, 0.33, 0.30, 0.5), 1, 6, 10, 6)
	b_dis.shadow_size = 0

	th.set_stylebox("normal", "Button", b_norm)
	th.set_stylebox("hover", "Button", b_hov)
	th.set_stylebox("pressed", "Button", b_prs)
	th.set_stylebox("disabled", "Button", b_dis)
	th.set_stylebox("focus", "Button", b_hov)
	th.set_color("font_color", "Button", COL_TEXT_LIGHT)
	th.set_color("font_hover_color", "Button", COL_GOLD_BRIGHT)
	th.set_color("font_pressed_color", "Button", COL_GOLD_BRIGHT)
	th.set_color("font_disabled_color", "Button", Color(0.55, 0.54, 0.52, 0.7))

	th.set_color("font_color", "Label", COL_TEXT_LIGHT)

	var tab_sel := make_panel_style(Color(0.34, 0.11, 0.10, 0.98), COL_GOLD_BRIGHT, 2, 6, 14, 8)
	tab_sel.shadow_size = 0
	var tab_unsel := make_panel_style(Color(0.11, 0.12, 0.16, 0.92), Color(0.52, 0.42, 0.22, 0.8), 1, 6, 12, 7)
	tab_unsel.shadow_size = 0
	var tab_panel := make_panel_style(Color(0.09, 0.10, 0.13, 0.95), COL_GOLD, 2, 8, 12, 10)
	tab_panel.shadow_size = 0
	th.set_stylebox("tab_selected", "TabContainer", tab_sel)
	th.set_stylebox("tab_unselected", "TabContainer", tab_unsel)
	th.set_stylebox("tab_hovered", "TabContainer", b_hov)
	th.set_stylebox("panel", "TabContainer", tab_panel)
	th.set_color("font_selected_color", "TabContainer", COL_GOLD_BRIGHT)
	th.set_color("font_unselected_color", "TabContainer", COL_TEXT_SUB)

	var sep_sb := StyleBoxFlat.new()
	sep_sb.bg_color = Color(0.84, 0.68, 0.30, 0.45)
	sep_sb.content_margin_top = 1
	sep_sb.content_margin_bottom = 1
	th.set_stylebox("separator", "HSeparator", sep_sb)
	return th

static func make_seal_badge(stamp_text: String = "御览") -> PanelContainer:
	var p := PanelContainer.new()
	var sb := make_panel_style(Color(0.68, 0.12, 0.10, 0.96), Color(0.95, 0.78, 0.42), 2, 4, 8, 4)
	sb.shadow_size = 2
	p.add_theme_stylebox_override("panel", sb)
	var lbl := Label.new()
	lbl.text = stamp_text
	lbl.add_theme_font_size_override("font_size", 14)
	lbl.add_theme_color_override("font_color", Color(1.0, 0.94, 0.82))
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(lbl)
	return p

## 极简宋风图标数字芯片（图标 + 精炼数值 + 悬停说明），返回 {"node": PanelContainer, "label": Label}
static func make_icon_chip(
	icon_file: String,
	val_text: String = "",
	val_col: Color = COL_TEXT_LIGHT,
	tip: String = "",
	icon_px: int = 18
) -> Dictionary:
	var p := PanelContainer.new()
	var sb := make_panel_style(Color(0.10, 0.11, 0.15, 0.90), Color(0.64, 0.50, 0.24, 0.75), 1, 5, 8, 3)
	sb.shadow_size = 0
	p.add_theme_stylebox_override("panel", sb)
	p.tooltip_text = tip

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 5)
	p.add_child(hb)

	if not icon_file.is_empty():
		var ico := TextureRect.new()
		ico.custom_minimum_size = Vector2(float(icon_px), float(icon_px))
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.texture = load_texture("res://assets/ui/icons/" + icon_file)
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		hb.add_child(ico)

	var lbl := Label.new()
	lbl.text = val_text
	lbl.add_theme_font_size_override("font_size", 13)
	lbl.add_theme_color_override("font_color", val_col)
	hb.add_child(lbl)
	return {"node": p, "label": lbl}

## 极简宋风小铭牌（无 Emoji，用于兵种/状态/政策/关系短标）
static func make_tag_pill(
	tag_text: String,
	bg_col: Color = Color(0.16, 0.17, 0.22, 0.92),
	txt_col: Color = COL_GOLD_BRIGHT,
	border_col: Color = Color(0.72, 0.56, 0.26, 0.85),
	font_sz: int = 12
) -> PanelContainer:
	var p := PanelContainer.new()
	var sb := make_panel_style(bg_col, border_col, 1, 4, 7, 2)
	sb.shadow_size = 0
	p.add_theme_stylebox_override("panel", sb)
	var lbl := Label.new()
	lbl.text = tag_text
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", txt_col)
	p.add_child(lbl)
	return p

## 弹出宋式朱漆鎏金确认对话框（用于退出游戏、覆写存档、重大诏书决策等）
static func show_confirm_dialog(
	parent: Node,
	title_txt: String,
	body_txt: String,
	ok_txt: String = "准奏确认",
	cancel_txt: String = "再议取消",
	on_ok: Callable = Callable(),
	on_cancel: Callable = Callable()
) -> Control:
	var overlay := ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.02, 0.03, 0.05, 0.68)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 200
	parent.add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(480, 230)
	card.add_theme_stylebox_override("panel", make_panel_style(COL_ROSEWOOD_BG, COL_GOLD_BRIGHT, 3, 10, 22, 18))
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 12)
	card.add_child(vb)

	var head := HBoxContainer.new()
	head.add_theme_constant_override("separation", 10)
	head.add_child(make_seal_badge("圣裁"))
	var t_lbl := Label.new()
	t_lbl.text = title_txt
	t_lbl.add_theme_font_size_override("font_size", 21)
	t_lbl.add_theme_color_override("font_color", COL_GOLD_BRIGHT)
	t_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(t_lbl)
	vb.add_child(head)

	var sep := HSeparator.new()
	vb.add_child(sep)

	var b_lbl := Label.new()
	b_lbl.text = body_txt
	b_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b_lbl.add_theme_font_size_override("font_size", 16)
	b_lbl.add_theme_color_override("font_color", COL_TEXT_LIGHT)
	b_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(b_lbl)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	btn_row.add_theme_constant_override("separation", 12)

	var b_cancel := Button.new()
	b_cancel.text = cancel_txt
	b_cancel.custom_minimum_size = Vector2(128, 38)
	style_button(b_cancel, "ink")
	b_cancel.pressed.connect(func():
		EventBus.sound_requested.emit("click")
		overlay.queue_free()
		if on_cancel.is_valid():
			on_cancel.call()
	)
	btn_row.add_child(b_cancel)

	var b_ok := Button.new()
	b_ok.text = ok_txt
	b_ok.custom_minimum_size = Vector2(128, 38)
	style_button(b_ok, "crimson")
	b_ok.pressed.connect(func():
		EventBus.sound_requested.emit("drum")
		overlay.queue_free()
		if on_ok.is_valid():
			on_ok.call()
	)
	btn_row.add_child(b_ok)
	vb.add_child(btn_row)
	return overlay

## 弹出宋式宣纸诏书 / 捷报 / 退朝纪要卷轴框
static func show_edict_dialog(
	parent: Node,
	title_txt: String,
	subtitle_txt: String,
	body_txt: String,
	stamp_txt: String = "御览之宝",
	on_close: Callable = Callable()
) -> Control:
	var overlay := ColorRect.new()
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.color = Color(0.02, 0.03, 0.05, 0.72)
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.z_index = 200
	parent.add_child(overlay)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(620, 380)
	card.add_theme_stylebox_override("panel", make_parchment_panel())
	center.add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	var head := HBoxContainer.new()
	var title_box := VBoxContainer.new()
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var t_lbl := Label.new()
	t_lbl.text = title_txt
	t_lbl.add_theme_font_size_override("font_size", 24)
	t_lbl.add_theme_color_override("font_color", Color(0.46, 0.11, 0.09))
	title_box.add_child(t_lbl)
	if not subtitle_txt.is_empty():
		var s_lbl := Label.new()
		s_lbl.text = subtitle_txt
		s_lbl.add_theme_font_size_override("font_size", 14)
		s_lbl.add_theme_color_override("font_color", Color(0.38, 0.28, 0.16))
		title_box.add_child(s_lbl)
	head.add_child(title_box)
	head.add_child(make_seal_badge(stamp_txt))
	vb.add_child(head)

	var sep := HSeparator.new()
	vb.add_child(sep)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var b_lbl := Label.new()
	b_lbl.text = body_txt
	b_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	b_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_lbl.add_theme_font_size_override("font_size", 16)
	b_lbl.add_theme_color_override("font_color", COL_TEXT_INK)
	scroll.add_child(b_lbl)
	vb.add_child(scroll)

	var btn_row := HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_END
	var b_ok := Button.new()
	b_ok.text = "朕已知晓 · 收卷"
	b_ok.custom_minimum_size = Vector2(160, 40)
	style_button(b_ok, "crimson")
	b_ok.pressed.connect(func():
		EventBus.sound_requested.emit("click")
		overlay.queue_free()
		if on_close.is_valid():
			on_close.call()
	)
	btn_row.add_child(b_ok)
	vb.add_child(btn_row)
	return overlay
