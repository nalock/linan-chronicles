extends Control
## 《临安风云：山河与沧溟》垂拱殿皇帝第一人称上朝舞台（极简少字 · 百官立绘站列两旁 · 点击弹出详情）
## 默认进入时仅展示垂拱殿全景 + 左右两旁站立的文武大臣高清透明立绘（仅带姓名小牌）+ 顶部极简眉栏 + 底部 5 枚朝政玉牌
## 点击任意大臣立绘 → 弹出该大臣奏对详卡（赏赐/训斥/抄查/授官）；点击底部朝政玉牌 → 弹出对应宣纸/朱漆理政弹窗

signal court_closed()

var bg_rect: TextureRect
var atmosphere_fx: Control
var header_stats_lbl: Label
var stage_layer: Control

# 底部 5 枚朝政玉牌按钮
var deck_buttons: Dictionary = {}
var active_deck_key: String = ""

# 居中弹出层：大臣奏对卡 & 朝政理政弹窗（默认隐藏，点击才显示！）
var popup_scrim: ColorRect
var minister_popup: PanelContainer
var mp_portrait: TextureRect
var mp_name_lbl: Label
var mp_role_lbl: Label
var mp_stats_lbl: Label
var mp_actions_row: HBoxContainer
var mp_assign_row: HFlowContainer

var deck_popup: PanelContainer
var deck_title_lbl: Label
var deck_content: VBoxContainer

var selected_official_idx: int = -1
var session_records: Array[String] = []
var _decree_used_this_slot: Dictionary = {}
var _standing_nodes: Dictionary = {} # off_idx -> {holder, tex, home_pos, home_scale, phase}
var _stepped_out_idx: int = -1
var _anim_t: float = 0.0
var _cur_parallax: Vector2 = Vector2.ZERO

# 单排纵深透视站位（由远及近沿地毯两侧错落排开，绝不遮挡彼此姓名牌！）
const LEFT_SLOTS := [
	{"x": 0.34, "y": 0.48, "w": 148, "h": 190},
	{"x": 0.27, "y": 0.54, "w": 168, "h": 216},
	{"x": 0.20, "y": 0.60, "w": 190, "h": 244},
	{"x": 0.13, "y": 0.66, "w": 212, "h": 272},
	{"x": 0.06, "y": 0.72, "w": 230, "h": 294},
]
const RIGHT_SLOTS := [
	{"x": 0.66, "y": 0.48, "w": 148, "h": 190},
	{"x": 0.73, "y": 0.54, "w": 168, "h": 216},
	{"x": 0.80, "y": 0.60, "w": 190, "h": 244},
	{"x": 0.87, "y": 0.66, "w": 212, "h": 272},
	{"x": 0.94, "y": 0.72, "w": 230, "h": 294},
]

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = SongTheme.build_global_theme()

	# 1. 全屏垂拱殿 2.5D 视差背景（四周外扩 44px 供鼠标微动视差，绝不露黑边）
	bg_rect = TextureRect.new()
	bg_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_rect.offset_left = -44
	bg_rect.offset_right = 44
	bg_rect.offset_top = -26
	bg_rect.offset_bottom = 26
	bg_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bg_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	var tex := SongTheme.load_texture("res://assets/palace_rooms/chuigong.jpg")
	if tex != null:
		bg_rect.texture = tex
	add_child(bg_rect)

	# 2. 动态氛围特效层（香炉青烟 / 流动晨光 / 宫灯呼吸 / 金尘微光 / 四时段色调）
	atmosphere_fx = load("res://scenes/ui/CourtAtmosphereFX.gd").new()
	add_child(atmosphere_fx)

	# 3. 百官全身像站立舞台层（左右单排纵深站立，带脚底投影、呼吸微动与出班动画）
	stage_layer = Control.new()
	stage_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_layer.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(stage_layer)

	# 4. 顶部极简眉栏（48px 高，仅核心数据 + 退朝钮）
	var top_bar := PanelContainer.new()
	top_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_left = 0
	top_bar.offset_right = 0
	top_bar.offset_top = 0
	top_bar.offset_bottom = 48
	var bar_sb := SongTheme.make_panel_style(Color(0.24, 0.06, 0.06, 0.92), SongTheme.COL_GOLD, 0, 0, 14, 6)
	bar_sb.border_width_bottom = 2
	top_bar.add_theme_stylebox_override("panel", bar_sb)
	add_child(top_bar)

	var thb := HBoxContainer.new()
	thb.add_theme_constant_override("separation", 12)
	top_bar.add_child(thb)
	thb.add_child(SongTheme.make_seal_badge("垂拱早朝"))

	header_stats_lbl = Label.new()
	header_stats_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header_stats_lbl.add_theme_font_size_override("font_size", 14)
	header_stats_lbl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	thb.add_child(header_stats_lbl)

	var dismiss_btn := Button.new()
	dismiss_btn.text = "退朝还宫 [ESC]"
	dismiss_btn.custom_minimum_size = Vector2(128, 32)
	SongTheme.style_button(dismiss_btn, "gold")
	dismiss_btn.pressed.connect(_on_dismiss_court)
	thb.add_child(dismiss_btn)

	_add_side_tag("东班 · 文官", true)
	_add_side_tag("西班 · 武将", false)

	# 5. 底部居中：极简 5 枚朝政玉牌栏
	var bottom_bar := PanelContainer.new()
	bottom_bar.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bottom_bar.offset_left = -360
	bottom_bar.offset_right = 360
	bottom_bar.offset_top = -66
	bottom_bar.offset_bottom = -12
	var bsb := SongTheme.make_panel_style(Color(0.08, 0.09, 0.12, 0.90), SongTheme.COL_GOLD, 2, 10, 12, 8)
	bottom_bar.add_theme_stylebox_override("panel", bsb)
	add_child(bottom_bar)

	var b_row := HBoxContainer.new()
	b_row.alignment = BoxContainer.ALIGNMENT_CENTER
	b_row.add_theme_constant_override("separation", 10)
	bottom_bar.add_child(b_row)

	var decks := [
		["debate", "朝堂大议"],
		["memorial", "连环奏折"],
		["posts", "三省六部"],
		["exam", "科举殿试"],
		["decree", "六部下旨"],
	]
	for dk in decks:
		var k: String = str(dk[0])
		var lbl: String = str(dk[1])
		var btn := Button.new()
		btn.text = lbl
		btn.custom_minimum_size = Vector2(128, 36)
		SongTheme.style_button(btn, "ink")
		btn.pressed.connect(func(): _toggle_deck_popup(k))
		b_row.add_child(btn)
		deck_buttons[k] = btn

	# 6. 点击弹窗遮罩 + 大臣奏对详卡（靠右弹出，让出班大臣立在红毯左侧！） + 朝政弹窗
	popup_scrim = ColorRect.new()
	popup_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup_scrim.color = Color(0.02, 0.03, 0.05, 0.42)
	popup_scrim.visible = false
	popup_scrim.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_close_popups()
	)
	add_child(popup_scrim)

	_build_minister_popup()
	_build_deck_popup()

	EventBus.time_advanced.connect(func(_y: int, _m: int, _s: int): _decree_used_this_slot.clear())
	EventBus.state_changed.connect(func(): if visible: refresh())

func _process(delta: float) -> void:
	if not visible:
		return
	_anim_t += delta
	# 1. 皇帝视角 2.5D 鼠标微动视差
	var vp := get_viewport_rect().size
	if vp.x > 10.0 and vp.y > 10.0:
		var mp := get_viewport().get_mouse_position()
		var nx := clampf((mp.x / vp.x) * 2.0 - 1.0, -1.0, 1.0)
		var ny := clampf((mp.y / vp.y) * 2.0 - 1.0, -1.0, 1.0)
		var target := Vector2(-nx * 20.0, -ny * 10.0)
		_cur_parallax = _cur_parallax.lerp(target, minf(1.0, delta * 4.5))
		bg_rect.position = Vector2(-44.0, -26.0) + _cur_parallax
		if atmosphere_fx != null and atmosphere_fx.has_method("set_parallax"):
			atmosphere_fx.set_parallax(_cur_parallax)
		stage_layer.position = -_cur_parallax * 0.45

	# 2. 站立百官轻柔呼吸微动（底部中心为支点，不漂浮）
	for k in _standing_nodes:
		var item: Dictionary = _standing_nodes[k]
		var tr_node: TextureRect = item["tex"]
		if is_instance_valid(tr_node):
			var ph: float = float(item["phase"])
			var breath := 1.0 + sin(_anim_t * 1.85 + ph) * 0.013
			tr_node.scale = Vector2(1.0, breath)

func _add_side_tag(txt: String, is_left: bool) -> void:
	var p := PanelContainer.new()
	if is_left:
		p.set_anchors_preset(Control.PRESET_TOP_LEFT)
		p.offset_left = 18
		p.offset_right = 148
	else:
		p.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		p.offset_left = -148
		p.offset_right = -18
	p.offset_top = 60
	var sb := SongTheme.make_panel_style(Color(0.08, 0.09, 0.12, 0.78), SongTheme.COL_GOLD, 1, 6, 10, 4)
	sb.shadow_size = 0
	p.add_theme_stylebox_override("panel", sb)
	var l := Label.new()
	l.text = txt
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size", 13)
	l.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	p.add_child(l)
	add_child(p)

func _build_minister_popup() -> void:
	minister_popup = PanelContainer.new()
	minister_popup.set_anchors_preset(Control.PRESET_CENTER)
	minister_popup.offset_left = -120
	minister_popup.offset_right = 490
	minister_popup.offset_top = -175
	minister_popup.offset_bottom = 175
	minister_popup.visible = false
	minister_popup.z_index = 25
	minister_popup.add_theme_stylebox_override("panel", SongTheme.make_lacquer_panel(0.95))
	add_child(minister_popup)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	minister_popup.add_child(vb)

	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 14)
	vb.add_child(top)

	mp_portrait = TextureRect.new()
	mp_portrait.custom_minimum_size = Vector2(130, 130)
	mp_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	mp_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	mp_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	top.add_child(mp_portrait)

	var info := VBoxContainer.new()
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_theme_constant_override("separation", 6)
	top.add_child(info)

	var head := HBoxContainer.new()
	mp_name_lbl = Label.new()
	mp_name_lbl.add_theme_font_size_override("font_size", 22)
	mp_name_lbl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	mp_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close_b := Button.new()
	close_b.text = "✕"
	close_b.custom_minimum_size = Vector2(34, 30)
	SongTheme.style_button(close_b, "ink")
	close_b.pressed.connect(_close_popups)
	head.add_child(mp_name_lbl)
	head.add_child(close_b)
	info.add_child(head)

	mp_role_lbl = Label.new()
	mp_role_lbl.add_theme_font_size_override("font_size", 14)
	mp_role_lbl.add_theme_color_override("font_color", SongTheme.COL_TEXT_SUB)
	info.add_child(mp_role_lbl)

	mp_stats_lbl = Label.new()
	mp_stats_lbl.add_theme_font_size_override("font_size", 14)
	mp_stats_lbl.add_theme_color_override("font_color", SongTheme.COL_TEXT_LIGHT)
	info.add_child(mp_stats_lbl)

	mp_actions_row = HBoxContainer.new()
	mp_actions_row.add_theme_constant_override("separation", 8)
	info.add_child(mp_actions_row)

	vb.add_child(HSeparator.new())
	var cap := Label.new()
	cap.text = "钦命授官（点击改任京官）："
	cap.add_theme_font_size_override("font_size", 13)
	cap.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	vb.add_child(cap)

	mp_assign_row = HFlowContainer.new()
	mp_assign_row.add_theme_constant_override("h_separation", 6)
	mp_assign_row.add_theme_constant_override("v_separation", 6)
	vb.add_child(mp_assign_row)

func _build_deck_popup() -> void:
	deck_popup = PanelContainer.new()
	deck_popup.set_anchors_preset(Control.PRESET_CENTER)
	deck_popup.offset_left = -390
	deck_popup.offset_right = 390
	deck_popup.offset_top = -235
	deck_popup.offset_bottom = 225
	deck_popup.visible = false
	deck_popup.z_index = 25
	deck_popup.add_theme_stylebox_override("panel", SongTheme.make_lacquer_panel(0.96))
	add_child(deck_popup)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	deck_popup.add_child(vb)

	var head := HBoxContainer.new()
	deck_title_lbl = Label.new()
	deck_title_lbl.add_theme_font_size_override("font_size", 19)
	deck_title_lbl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	deck_title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var close_b := Button.new()
	close_b.text = "收起 ✕"
	SongTheme.style_button(close_b, "ink")
	close_b.pressed.connect(_close_popups)
	head.add_child(deck_title_lbl)
	head.add_child(close_b)
	vb.add_child(head)
	vb.add_child(HSeparator.new())

	var sc := ScrollContainer.new()
	sc.size_flags_vertical = Control.SIZE_EXPAND_FILL
	deck_content = VBoxContainer.new()
	deck_content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	deck_content.add_theme_constant_override("separation", 10)
	sc.add_child(deck_content)
	vb.add_child(sc)

func open_court(tab_idx: int = -1) -> void:
	session_records.clear()
	_close_popups()
	visible = true
	EventBus.sound_requested.emit("drum")
	refresh()
	if tab_idx == 1:
		_toggle_deck_popup("memorial")
	elif tab_idx == 2:
		_toggle_deck_popup("posts")
	elif tab_idx == 3:
		_toggle_deck_popup("exam")

func _return_stepped_out_minister() -> void:
	if _stepped_out_idx >= 0 and _standing_nodes.has(_stepped_out_idx):
		var item: Dictionary = _standing_nodes[_stepped_out_idx]
		var holder: Control = item["holder"]
		if is_instance_valid(holder):
			holder.z_index = int(item["base_z"])
			var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(holder, "position", item["home_pos"], 0.30)
			tw.tween_property(holder, "scale", Vector2.ONE, 0.30)
	_stepped_out_idx = -1

func _close_popups() -> void:
	_return_stepped_out_minister()
	popup_scrim.visible = false
	minister_popup.visible = false
	deck_popup.visible = false
	active_deck_key = ""
	for k in deck_buttons:
		SongTheme.style_button(deck_buttons[k] as Button, "ink")

func _toggle_deck_popup(deck_key: String) -> void:
	EventBus.sound_requested.emit("click")
	if active_deck_key == deck_key and deck_popup.visible:
		_close_popups()
		return
	_close_popups()
	active_deck_key = deck_key
	popup_scrim.visible = true
	deck_popup.visible = true
	for k in deck_buttons:
		SongTheme.style_button(deck_buttons[k] as Button, "crimson" if k == deck_key else "ink")
	_rebuild_deck_content()

func _open_minister_popup(idx: int) -> void:
	if idx < 0 or idx >= GameState.officials.size():
		return
	EventBus.sound_requested.emit("click")
	_close_popups()
	selected_official_idx = idx
	popup_scrim.visible = true
	minister_popup.visible = true
	_refresh_minister_popup()

	# 出班上前动画：该大臣平滑迈步至红毯中央左侧并微放大奏对！
	if _standing_nodes.has(idx):
		_stepped_out_idx = idx
		var item: Dictionary = _standing_nodes[idx]
		var holder: Control = item["holder"]
		if is_instance_valid(holder):
			var vp := get_viewport_rect().size
			if vp.x < 100.0: vp = Vector2(1280.0, 720.0)
			var dst := Vector2(vp.x * 0.28 - holder.size.x * 0.5, vp.y * 0.56 - holder.size.y * 0.5)
			holder.z_index = 22
			var tw := create_tween().set_parallel(true).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(holder, "position", dst, 0.36)
			tw.tween_property(holder, "scale", Vector2(1.16, 1.16), 0.36)

func refresh() -> void:
	header_stats_lbl.text = "精力 %d/%d  |  主战 %d%% · 主和 %d%% · 格物 %d%%  |  实银 %d 贯  |  贪腐 %.0f%%" % [
		GameState.emperor_energy, GameState.max_emperor_energy,
		GameState.war_faction_power, GameState.peace_faction_power, GameState.gewu_faction_power,
		GameState.silver, GameState.corruption * 100.0
	]
	if not minister_popup.visible:
		_rebuild_standing_ministers()
	else:
		_refresh_minister_popup()
	if deck_popup.visible:
		_rebuild_deck_content()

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

func _rebuild_standing_ministers() -> void:
	for ch in stage_layer.get_children():
		ch.queue_free()
	_standing_nodes.clear()
	_stepped_out_idx = -1

	var civils: Array[int] = []
	var mils: Array[int] = []
	for i in GameState.officials.size():
		var o: Dictionary = GameState.officials[i]
		var side: String = str(o.get("side", ""))
		if side.is_empty():
			var oid: String = str(o.get("id", ""))
			side = "military" if oid in ["meng", "yujie", "ding"] else "civil"
		if side == "military":
			mils.append(i)
		else:
			civils.append(i)

	var vp_size := get_viewport_rect().size
	if vp_size.x < 100.0:
		vp_size = Vector2(1280.0, 720.0)

	for ci in mini(civils.size(), LEFT_SLOTS.size()):
		_spawn_standing_figure(civils[ci], LEFT_SLOTS[ci], vp_size, false, ci + 1)
	for mi in mini(mils.size(), RIGHT_SLOTS.size()):
		_spawn_standing_figure(mils[mi], RIGHT_SLOTS[mi], vp_size, true, mi + 1)

func _spawn_standing_figure(off_idx: int, slot: Dictionary, vp_size: Vector2, flip_h: bool, depth_z: int) -> void:
	var o: Dictionary = GameState.officials[off_idx]
	var w: float = float(slot["w"])
	var h: float = float(slot["h"])
	var cx: float = vp_size.x * float(slot["x"])
	var cy: float = vp_size.y * float(slot["y"])

	var holder := Control.new()
	var home_pos := Vector2(cx - w * 0.5, cy - h * 0.5)
	holder.position = home_pos
	holder.size = Vector2(w, h + 28.0)
	holder.pivot_offset = Vector2(w * 0.5, h)
	holder.z_index = depth_z
	holder.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	stage_layer.add_child(holder)

	# 脚底柔和椭圆接地投影
	var shadow := Panel.new()
	shadow.position = Vector2(w * 0.16, h - 18.0)
	shadow.size = Vector2(w * 0.68, 22.0)
	var sh_sb := StyleBoxFlat.new()
	sh_sb.bg_color = Color(0.02, 0.02, 0.03, 0.46)
	sh_sb.corner_radius_top_left = 14
	sh_sb.corner_radius_top_right = 14
	sh_sb.corner_radius_bottom_left = 14
	sh_sb.corner_radius_bottom_right = 14
	shadow.add_theme_stylebox_override("panel", sh_sb)
	shadow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(shadow)

	# 优先加载全身像（assets/portraits_full/<key>.png），未生成前自动平滑回退现役高清工笔像
	var tex_rect := TextureRect.new()
	tex_rect.position = Vector2(0, 0)
	tex_rect.size = Vector2(w, h)
	tex_rect.pivot_offset = Vector2(w * 0.5, h)
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tex_rect.flip_h = flip_h
	tex_rect.texture = PixelArtFactory.make_fullbody_texture(_portrait_for_official(str(o.get("id", ""))))
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.add_child(tex_rect)

	# 脚下极简姓名牌（仅姓名，零重叠）
	var tag := PanelContainer.new()
	tag.position = Vector2(w * 0.5 - 42.0, h - 6.0)
	tag.custom_minimum_size = Vector2(84, 24)
	var tag_bg := Color(0.46, 0.11, 0.10, 0.92) if bool(o.get("corrupt", false)) else Color(0.08, 0.10, 0.14, 0.88)
	var sb := SongTheme.make_panel_style(tag_bg, SongTheme.COL_GOLD, 1, 5, 8, 2)
	sb.shadow_size = 2
	tag.add_theme_stylebox_override("panel", sb)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nl := Label.new()
	nl.text = str(o["name"])
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.add_theme_font_size_override("font_size", 13)
	nl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	tag.add_child(nl)
	holder.add_child(tag)

	_standing_nodes[off_idx] = {
		"holder": holder, "tex": tex_rect, "home_pos": home_pos,
		"base_z": depth_z, "phase": float(off_idx) * 1.15
	}

	var pick_i: int = off_idx
	holder.mouse_entered.connect(func():
		tex_rect.modulate = Color(1.14, 1.12, 1.05, 1.0)
	)
	holder.mouse_exited.connect(func():
		tex_rect.modulate = Color.WHITE
	)
	holder.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_open_minister_popup(pick_i)
	)

func _refresh_minister_popup() -> void:
	for ch in mp_actions_row.get_children(): ch.queue_free()
	for ch in mp_assign_row.get_children(): ch.queue_free()
	if selected_official_idx < 0 or selected_official_idx >= GameState.officials.size():
		return
	var o: Dictionary = GameState.officials[selected_official_idx]
	var oid: String = str(o.get("id", ""))
	var post_lbl := _get_official_post_label(oid)
	var role_txt := post_lbl if not post_lbl.is_empty() else str(o["role"])
	var integrity_tag := "账目可疑" if bool(o.get("corrupt", false)) else "清廉奉公"

	mp_portrait.texture = PixelArtFactory.make_portrait_texture(_portrait_for_official(oid))
	mp_name_lbl.text = str(o["name"])
	mp_role_lbl.text = "%s · %s · 特质《%s》 · %s" % [role_txt, str(o["faction"]), str(o.get("trait", "朝臣")), integrity_tag]
	mp_stats_lbl.text = "政务 %d   武略 %d   智谋 %d   清廉 %d   忠诚 %d" % [
		int(o.get("admin", 75)), int(o.get("martial", 65)), int(o.get("intellect", 75)),
		int(o.get("integrity", 70)), int(o.get("loyalty", 70))
	]

	var cur_i: int = selected_official_idx
	var b_rew := Button.new()
	b_rew.text = "御赐赏银 (120贯)"
	SongTheme.style_button(b_rew, "gold")
	b_rew.pressed.connect(func():
		var r := GameState.reward_official(cur_i)
		if not r.is_empty(): session_records.append("• " + r)
		refresh()
	)
	mp_actions_row.add_child(b_rew)

	var b_rep := Button.new()
	b_rep.text = "当朝训斥"
	SongTheme.style_button(b_rep, "ink")
	b_rep.pressed.connect(func():
		var r := GameState.reprimand_official(cur_i)
		if not r.is_empty(): session_records.append("• " + r)
		refresh()
	)
	mp_actions_row.add_child(b_rep)

	var b_aud := Button.new()
	b_aud.text = "皇城司抄查"
	SongTheme.style_button(b_aud, "crimson")
	b_aud.pressed.connect(func():
		var oname := str(o["name"])
		GameState.audit_official(cur_i)
		session_records.append("• 命皇城司抄查【%s】府邸。" % oname)
		refresh()
	)
	mp_actions_row.add_child(b_aud)

	# 快捷授官按钮
	for pdef in DomesticSystem.COURT_POSTS:
		var pid: String = str(pdef["id"])
		var is_cur: bool = (str(GameState.court_posts.get(pid, "")) == oid)
		var pb := Button.new()
		pb.text = str(pdef["dept"])
		SongTheme.style_button(pb, "crimson" if is_cur else "ink")
		var post_key: String = pid
		pb.pressed.connect(func():
			GameState.assign_court_post(post_key, "" if is_cur else oid)
			refresh()
		)
		mp_assign_row.add_child(pb)

func _rebuild_deck_content() -> void:
	for ch in deck_content.get_children(): ch.queue_free()
	match active_deck_key:
		"debate":
			deck_title_lbl.text = "朝堂大议 · 三派制衡"
			_fill_debate()
		"memorial":
			deck_title_lbl.text = "连环奏折与密报"
			_fill_memorials()
		"posts":
			deck_title_lbl.text = "三省六部 · 官职总览"
			_fill_court_posts()
		"exam":
			deck_title_lbl.text = "垂拱殿 · 科举殿试"
			_fill_exam()
		"decree":
			deck_title_lbl.text = "六部紧急下旨"
			_fill_six_ministries()

func _fill_debate() -> void:
	var crisis := GameState.get_faction_crisis()
	if not crisis.is_empty():
		var cl := Label.new()
		cl.text = crisis
		cl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cl.add_theme_color_override("font_color", Color(1.0, 0.45, 0.38))
		deck_content.add_child(cl)

	var d: Dictionary = GameState.current_debate
	if d.is_empty():
		return
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", SongTheme.make_parchment_panel())
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	card.add_child(vb)

	var t := Label.new()
	t.text = "【%s】" % str(d.get("title", ""))
	t.add_theme_font_size_override("font_size", 18)
	t.add_theme_color_override("font_color", Color(0.48, 0.11, 0.09))
	vb.add_child(t)

	var w_lbl := Label.new()
	w_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	w_lbl.add_theme_color_override("font_color", SongTheme.COL_TEXT_INK)
	w_lbl.text = "主战派【%s】：“%s”" % [str(d["war_speaker"]), str(d["war_arg"])]
	vb.add_child(w_lbl)

	var p_lbl := Label.new()
	p_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p_lbl.add_theme_color_override("font_color", SongTheme.COL_TEXT_INK)
	p_lbl.text = "主和派【%s】：“%s”" % [str(d["peace_speaker"]), str(d["peace_arg"])]
	vb.add_child(p_lbl)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	var b_war := Button.new()
	b_war.text = "准奏主战方略"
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
	var b_peace := Button.new()
	b_peace.text = "准奏主和方略"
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
	row.add_child(b_war); row.add_child(b_peace)
	vb.add_child(row)
	deck_content.add_child(card)

func _fill_memorials() -> void:
	for ci in GameState.active_chains.size():
		var ac: Dictionary = GameState.active_chains[ci]
		var cid: String = str(ac["id"])
		var stage_num: int = int(ac["stage"])
		var tpl: Dictionary = {}
		for t in DomesticSystem.get_chain_templates():
			if str(t["id"]) == cid:
				tpl = t
				break
		if tpl.is_empty(): continue
		var st_def: Dictionary = {}
		for st in tpl["stages"]:
			if int(st["stage"]) == stage_num:
				st_def = st
				break
		if st_def.is_empty(): continue

		var c_card := PanelContainer.new()
		c_card.add_theme_stylebox_override("panel", SongTheme.make_parchment_panel())
		var cvb := VBoxContainer.new()
		cvb.add_theme_constant_override("separation", 8)
		c_card.add_child(cvb)

		var chd := HBoxContainer.new()
		var ctl := Label.new()
		ctl.text = "%s（第 %d/%d 幕）" % [str(tpl["title"]), stage_num, tpl["stages"].size()]
		ctl.add_theme_font_size_override("font_size", 16)
		ctl.add_theme_color_override("font_color", Color(0.56, 0.09, 0.08))
		ctl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chd.add_child(ctl)
		chd.add_child(SongTheme.make_seal_badge("急奏"))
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
				if not msg.is_empty(): session_records.append("• " + msg)
				refresh()
			)
			crow.add_child(cb)
		cvb.add_child(crow)
		deck_content.add_child(c_card)

	for i in GameState.memorials.size():
		var m: Dictionary = GameState.memorials[i]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", SongTheme.make_parchment_panel())
		var vb := VBoxContainer.new()
		vb.add_theme_constant_override("separation", 6)
		card.add_child(vb)

		var tl := Label.new()
		tl.text = "【%s】%s（请款 %d 贯）" % [str(m["sender"]), str(m["title"]), int(m["cost"])]
		tl.add_theme_font_size_override("font_size", 15)
		tl.add_theme_color_override("font_color", Color(0.46, 0.11, 0.09))
		vb.add_child(tl)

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
		var b_ok := Button.new(); b_ok.text = "朱批准奏"; b_ok.disabled = resolved; SongTheme.style_button(b_ok, "crimson")
		b_ok.pressed.connect(func(): GameState.handle_memorial(idx_m, "approve"); session_records.append("• 准奏《%s》。" % m_title); refresh())
		var b_inv := Button.new(); b_inv.text = "皇城司暗查"; b_inv.disabled = resolved; SongTheme.style_button(b_inv, "gold")
		b_inv.pressed.connect(func(): GameState.handle_memorial(idx_m, "investigate"); session_records.append("• 暗查《%s》。" % m_title); refresh())
		var b_rej := Button.new(); b_rej.text = "留中驳回"; b_rej.disabled = resolved; SongTheme.style_button(b_rej, "ink")
		b_rej.pressed.connect(func(): GameState.handle_memorial(idx_m, "reject"); session_records.append("• 驳回《%s》。" % m_title); refresh())
		row.add_child(b_ok); row.add_child(b_inv); row.add_child(b_rej)
		vb.add_child(row)
		deck_content.add_child(card)

func _fill_court_posts() -> void:
	for pdef in DomesticSystem.COURT_POSTS:
		var pid: String = str(pdef["id"])
		var cur_oid: String = str(GameState.court_posts.get(pid, ""))
		var cur_o: Dictionary = GameState.get_official_by_id(cur_oid) if not cur_oid.is_empty() else {}
		var holder_txt := "空缺" if cur_o.is_empty() else "%s（能力 %d）" % [str(cur_o["name"]), GameState.get_post_stat(pid)]
		var row := HBoxContainer.new()
		var tl := Label.new()
		tl.text = "%s · %s — %s" % [str(pdef["dept"]), str(pdef["title"]), holder_txt]
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT if not cur_o.is_empty() else Color(0.95, 0.65, 0.55))
		row.add_child(tl)
		var tip := Label.new()
		tip.text = "点击两旁大臣立绘即可任免"
		tip.add_theme_font_size_override("font_size", 12)
		tip.add_theme_color_override("font_color", SongTheme.COL_TEXT_SUB)
		row.add_child(tip)
		deck_content.add_child(row)

func _fill_exam() -> void:
	var brow := HBoxContainer.new()
	brow.add_theme_constant_override("separation", 10)
	var b_reg := Button.new()
	b_reg.text = "常科殿试 (-120贯 -1精)"
	b_reg.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	SongTheme.style_button(b_reg, "gold")
	b_reg.pressed.connect(func(): if GameState.hold_imperial_exam(false): refresh())
	var b_spc := Button.new()
	b_spc.text = "特开恩科 (-220贯 -2精)"
	b_spc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	SongTheme.style_button(b_spc, "crimson")
	b_spc.pressed.connect(func(): if GameState.hold_imperial_exam(true): refresh())
	brow.add_child(b_reg); brow.add_child(b_spc)
	deck_content.add_child(brow)

	for i in GameState.exam_candidates.size():
		var c: Dictionary = GameState.exam_candidates[i]
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", SongTheme.make_parchment_panel())
		var row := HBoxContainer.new()
		card.add_child(row)
		var lbl := Label.new()
		lbl.text = "%s · %s · 《%s》 | 政%d 武%d 智%d 廉%d" % [
			str(c["name"]), str(c["faction"]), str(c["trait"]),
			int(c["admin"]), int(c["martial"]), int(c["intellect"]), int(c["integrity"])
		]
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.add_theme_color_override("font_color", SongTheme.COL_TEXT_INK)
		row.add_child(lbl)
		var pick_c: int = i
		var b_adm := Button.new()
		b_adm.text = "钦点入仕"
		SongTheme.style_button(b_adm, "crimson")
		b_adm.pressed.connect(func(): if GameState.admit_exam_candidate(pick_c): refresh())
		row.add_child(b_adm)
		deck_content.add_child(card)

func _fill_six_ministries() -> void:
	var decrees: Array[Dictionary] = [
		{"key": "min_hubu",   "title": "户部 · 实银收兑旧会子（信用 +15）", "btn": "-350贯 -1精", "kind": "gold"},
		{"key": "min_bingbu", "title": "兵部 · 加拨边饷（武略+4 铁+30 药+20）", "btn": "-150贯 -1精", "kind": "crimson"},
		{"key": "min_gongbu", "title": "工部 · 兴修水利（繁荣+3.5% 粮+150）", "btn": "-160贯 -1精", "kind": "celadon"},
		{"key": "min_libu",   "title": "礼部 · 扩招太学（策略+20 科研+18）", "btn": "-140贯 -1精", "kind": "gold"},
		{"key": "min_xingbu", "title": "刑部 · 颁行肃贪明旨（贪腐-4% 皇威+4）", "btn": "-15策略 -1精", "kind": "crimson"},
	]
	for item in decrees:
		var row := HBoxContainer.new()
		var tl := Label.new()
		tl.text = str(item["title"])
		tl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tl.add_theme_color_override("font_color", SongTheme.COL_TEXT_LIGHT)
		row.add_child(tl)
		var k: String = str(item["key"])
		var btn := Button.new()
		btn.text = "已颁旨" if _decree_used_this_slot.get(k, false) else str(item["btn"])
		btn.disabled = _decree_used_this_slot.get(k, false)
		btn.custom_minimum_size = Vector2(128, 36)
		SongTheme.style_button(btn, str(item["kind"]))
		btn.pressed.connect(func(): _execute_ministry_decree(k))
		row.add_child(btn)
		deck_content.add_child(row)

func _execute_ministry_decree(key: String) -> void:
	if _decree_used_this_slot.get(key, false): return
	match key:
		"min_hubu":
			if GameState.silver < 350 or not GameState.spend_energy(1): return
			GameState.stabilize_huizi()
			session_records.append("• 户部：收兑旧会子。")
		"min_bingbu":
			if GameState.silver < 150 or not GameState.spend_energy(1): return
			GameState.silver -= 150
			GameState.stats["martial"] = mini(100, int(GameState.stats["martial"]) + 4)
			GameState.resources["iron"] = int(GameState.resources["iron"]) + 30
			GameState.resources["gunpowder"] = int(GameState.resources["gunpowder"]) + 20
			EventBus.toast_message.emit("兵部领旨整军：武略+4，精铁+30，火药+20。")
			session_records.append("• 兵部：加拨边饷整军。")
		"min_gongbu":
			if GameState.silver < 160 or not GameState.spend_energy(1): return
			GameState.silver -= 160
			GameState.city_prosperity = minf(100.0, GameState.city_prosperity + 3.5)
			GameState.resources["food"] = int(GameState.resources["food"]) + 150
			EventBus.toast_message.emit("工部领旨兴修水利：繁荣+3.5%，粮草+150。")
			session_records.append("• 工部：兴修江南水利。")
		"min_libu":
			if GameState.silver < 140 or not GameState.spend_energy(1): return
			GameState.silver -= 140
			GameState.policy_points += 20
			GameState.science_points += 18
			EventBus.toast_message.emit("礼部领旨扩招太学：策略+20，科研+18。")
			session_records.append("• 礼部：扩招太学英才。")
		"min_xingbu":
			if GameState.policy_points < 15 or not GameState.spend_energy(1): return
			GameState.policy_points -= 15
			GameState.corruption = maxf(0.02, GameState.corruption - 0.04)
			GameState.stats["prestige"] = mini(100, int(GameState.stats["prestige"]) + 4)
			EventBus.toast_message.emit("刑部领旨肃贪：贪腐-4%，皇威+4。")
			session_records.append("• 刑部：颁行肃贪明旨。")
	_decree_used_this_slot[key] = true
	EventBus.state_changed.emit()
	refresh()

func _on_dismiss_court() -> void:
	EventBus.sound_requested.emit("click")
	if minister_popup.visible or deck_popup.visible:
		_close_popups()
		return
	if session_records.is_empty():
		visible = false
		court_closed.emit()
		return
	var summary := "本次垂拱殿早朝共颁布圣裁 %d 项：\n\n%s" % [session_records.size(), "\n".join(session_records)]
	SongTheme.show_edict_dialog(self, "垂拱殿退朝纪要", GameState.get_date_string(), summary, "退朝录", func():
		visible = false
		court_closed.emit()
	)
