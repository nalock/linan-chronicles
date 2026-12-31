extends Control
## 《临安风云：山河与沧溟》垂拱殿皇帝第一人称上朝舞台（极简少字 · 百官立绘站列两旁 · 点击弹出详情）
## 默认进入时仅展示垂拱殿全景 + 左右两旁站立的文武大臣高清透明立绘（仅带姓名小牌）+ 顶部极简眉栏 + 底部 5 枚朝政玉牌
## 点击任意大臣立绘 → 弹出该大臣奏对详卡（赏赐/训斥/抄查/授官）；点击底部朝政玉牌 → 弹出对应宣纸/朱漆理政弹窗

signal court_closed()

var vp_container: SubViewportContainer
var sub_vp: SubViewport
var hall_3d: Node3D
var _court_stat_lbls: Dictionary = {}
var stage_layer: Control
var speech_bubble: PanelContainer
var speech_lbl: Label
var _speech_target_idx: int = -1
var _speech_timer: float = 0.0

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
var _nameplates: Dictionary = {} # off_idx -> PanelContainer
var _hitboxes: Dictionary = {}   # off_idx -> Button

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = SongTheme.build_global_theme()

	# 1. 真 3D 垂拱殿 + HD-2D 百官舞台（独立 3D 世界，4x MSAA，4K 阴影贴图）
	vp_container = SubViewportContainer.new()
	vp_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	vp_container.stretch = true
	vp_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(vp_container)

	sub_vp = SubViewport.new()
	sub_vp.own_world_3d = true
	sub_vp.msaa_3d = Viewport.MSAA_4X
	sub_vp.positional_shadow_atlas_size = 4096
	sub_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
	vp_container.add_child(sub_vp)

	var hall_script := load("res://scenes/ui/CourtHall3D.gd") as GDScript
	if hall_script != null:
		hall_3d = hall_script.new()
		sub_vp.add_child(hall_3d)

	# 2. 3D 投影悬浮名牌 + 人物点击热区层
	stage_layer = Control.new()
	stage_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_layer.mouse_filter = Control.MOUSE_FILTER_PASS
	add_child(stage_layer)

	# 悬浮奏对气泡（跟随 3D 大臣头顶）
	speech_bubble = PanelContainer.new()
	speech_bubble.visible = false
	speech_bubble.z_index = 16
	speech_bubble.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb_bub := SongTheme.make_panel_style(Color(0.96, 0.92, 0.82, 0.95), SongTheme.COL_GOLD, 2, 8, 12, 6)
	speech_bubble.add_theme_stylebox_override("panel", sb_bub)
	speech_lbl = Label.new()
	speech_lbl.add_theme_font_size_override("font_size", 14)
	speech_lbl.add_theme_color_override("font_color", Color(0.16, 0.11, 0.08))
	speech_bubble.add_child(speech_lbl)
	add_child(speech_bubble)

	# 4. 顶部极简眉栏
	var top_bar := PanelContainer.new()
	top_bar.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top_bar.offset_bottom = 48
	var bar_sb := SongTheme.make_panel_style(Color(0.24, 0.06, 0.06, 0.94), SongTheme.COL_GOLD, 0, 0, 14, 6)
	bar_sb.border_width_bottom = 2
	top_bar.add_theme_stylebox_override("panel", bar_sb)
	add_child(top_bar)

	var thb := HBoxContainer.new()
	thb.add_theme_constant_override("separation", 14)
	top_bar.add_child(thb)
	thb.add_child(SongTheme.make_seal_badge("垂拱早朝"))

	var chips_hb := HBoxContainer.new()
	chips_hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	chips_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	chips_hb.add_theme_constant_override("separation", 18)
	thb.add_child(chips_hb)
	for cspec in [
		["energy", "icon_energy.png", Color(0.68, 0.94, 0.84), "圣躬精力"],
		["war", "icon_war.png", Color(0.96, 0.56, 0.48), "主战派势力"],
		["peace", "icon_peace.png", Color(0.62, 0.90, 0.86), "主和派势力"],
		["gewu", "icon_gewu.png", Color(0.96, 0.82, 0.44), "格物派势力"],
		["silver", "icon_silver.png", Color(0.96, 0.88, 0.52), "国库实银（贯）"],
		["corrupt", "icon_corruption.png", Color(0.95, 0.52, 0.46), "朝政贪腐率"],
	]:
		var ch := HBoxContainer.new()
		ch.alignment = BoxContainer.ALIGNMENT_CENTER
		ch.add_theme_constant_override("separation", 4)
		ch.tooltip_text = str(cspec[3])
		var ci := TextureRect.new()
		ci.custom_minimum_size = Vector2(20, 20)
		ci.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ci.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ci.texture = SongTheme.load_texture("res://assets/ui/icons/" + str(cspec[1]))
		var cl := Label.new()
		cl.add_theme_font_size_override("font_size", 14)
		cl.add_theme_color_override("font_color", cspec[2])
		ch.add_child(ci)
		ch.add_child(cl)
		chips_hb.add_child(ch)
		_court_stat_lbls[str(cspec[0])] = cl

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
	bottom_bar.z_index = 18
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

	# 6. 点击弹窗遮罩 + 大臣奏对详卡 + 朝政弹窗
	popup_scrim = ColorRect.new()
	popup_scrim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	popup_scrim.color = Color(0.02, 0.03, 0.05, 0.42)
	popup_scrim.visible = false
	popup_scrim.z_index = 20
	popup_scrim.gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			_close_popups()
	)
	add_child(popup_scrim)

	_build_minister_popup()
	_build_deck_popup()

	EventBus.time_advanced.connect(func(_y: int, _m: int, _s: int): _decree_used_this_slot.clear())
	EventBus.state_changed.connect(func(): if visible: refresh())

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
	minister_popup.offset_left = -60
	minister_popup.offset_right = 520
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

func _show_speech(off_idx: int, txt: String, dur: float = 2.5) -> void:
	_speech_target_idx = off_idx
	_speech_timer = dur
	speech_lbl.text = txt
	speech_bubble.visible = true

func _process(delta: float) -> void:
	if not visible or hall_3d == null:
		return
	var show_tags := not (minister_popup.visible or deck_popup.visible)
	for off_idx in _hitboxes:
		var r: Rect2 = hall_3d.call("get_minister_screen_rect", off_idx) as Rect2
		var hb: Button = _hitboxes[off_idx]
		var np: PanelContainer = _nameplates.get(off_idx)
		if r.size.x <= 1.0 or not show_tags:
			if is_instance_valid(hb): hb.visible = false
			if is_instance_valid(np): np.visible = false
			continue
		if is_instance_valid(hb):
			hb.visible = true
			hb.position = r.position
			hb.size = r.size
		if is_instance_valid(np):
			np.visible = true
			var np_w := np.size.x if np.size.x > 10.0 else 108.0
			var np_h := np.size.y if np.size.y > 10.0 else 28.0
			np.position = Vector2(r.position.x + r.size.x * 0.5 - np_w * 0.5, r.position.y - np_h - 6.0)

	if _speech_timer > 0.0:
		_speech_timer -= delta
		if _speech_timer <= 0.0:
			speech_bubble.visible = false
		elif _speech_target_idx >= 0:
			var sr: Rect2 = hall_3d.call("get_minister_screen_rect", _speech_target_idx) as Rect2
			if sr.size.x > 1.0:
				var bw := speech_bubble.size.x if speech_bubble.size.x > 20.0 else 150.0
				var bh := speech_bubble.size.y if speech_bubble.size.y > 10.0 else 32.0
				speech_bubble.position = Vector2(sr.position.x + sr.size.x * 0.5 - bw * 0.5, sr.position.y - bh - 12.0)

func open_court(tab_idx: int = -1) -> void:
	session_records.clear()
	_close_popups()
	visible = true
	if sub_vp != null:
		sub_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	AudioManager.set_bgm_mode("court")
	EventBus.sound_requested.emit("drum")
	EventBus.sound_requested.emit("bell")
	refresh()
	if hall_3d != null:
		hall_3d.call("reset_focus", false)
		hall_3d.call("play_opening_bow_wave")
		var m_dict: Dictionary = hall_3d.get("minister_nodes") as Dictionary
		if not m_dict.is_empty():
			var first_idx: int = int(m_dict.keys()[0])
			_show_speech(first_idx, "臣等恭请圣安！", 2.8)
	if tab_idx == 1:
		_toggle_deck_popup("memorial")
	elif tab_idx == 2:
		_toggle_deck_popup("posts")
	elif tab_idx == 3:
		_toggle_deck_popup("exam")

func _close_popups() -> void:
	if hall_3d != null:
		hall_3d.call("reset_focus", true)
	popup_scrim.visible = false
	minister_popup.visible = false
	deck_popup.visible = false
	active_deck_key = ""
	for k in deck_buttons:
		SongTheme.style_button(deck_buttons[k] as Button, "ink")

func _toggle_deck_popup(deck_key: String) -> void:
	EventBus.sound_requested.emit("scroll")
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
	EventBus.sound_requested.emit("scroll")
	_close_popups()
	selected_official_idx = idx
	popup_scrim.visible = true
	minister_popup.visible = true
	_refresh_minister_popup()

	# 真 3D 出班至御道 + 电影级 3D 推近镜头！
	if hall_3d != null:
		hall_3d.call("focus_minister", idx)
	var oname: String = str(GameState.officials[idx]["name"])
	_show_speech(idx, "臣%s听候圣裁！" % oname, 2.8)

func refresh() -> void:
	if _court_stat_lbls.has("energy"):
		(_court_stat_lbls["energy"] as Label).text = "%d/%d" % [GameState.emperor_energy, GameState.max_emperor_energy]
		(_court_stat_lbls["war"] as Label).text = "%d%%" % GameState.war_faction_power
		(_court_stat_lbls["peace"] as Label).text = "%d%%" % GameState.peace_faction_power
		(_court_stat_lbls["gewu"] as Label).text = "%d%%" % GameState.gewu_faction_power
		(_court_stat_lbls["silver"] as Label).text = str(GameState.silver)
		(_court_stat_lbls["corrupt"] as Label).text = "%.0f%%" % (GameState.corruption * 100.0)
	if not minister_popup.visible:
		_rebuild_standing_ministers()
	else:
		_refresh_minister_popup()
	if deck_popup.visible:
		_rebuild_deck_content()

func _portrait_for_official(oid: String) -> String:
	if oid in ["meng", "yujie", "ding", "qin", "wen", "lu", "jia", "shi", "lin", "xie", "liu"]:
		return oid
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
	_nameplates.clear()
	_hitboxes.clear()

	if hall_3d == null:
		return
	hall_3d.call("rebuild_assembly", GameState.officials, Callable(self, "_portrait_for_official"))
	var m_dict: Dictionary = hall_3d.get("minister_nodes") as Dictionary

	# 为每位 3D 命名重臣创建隐形点击热区 + 宋风暗漆鎏金悬浮名牌（实时投影跟随 3D 位置）
	for off_idx in m_dict:
		var idx_i: int = int(off_idx)
		var o: Dictionary = GameState.officials[idx_i]
		var oid: String = str(o.get("id", ""))
		var oname: String = str(o.get("name", ""))
		var tag_txt := oname
		var is_corrupt: bool = bool(o.get("corrupt", false))

		# 1. 透明 3D 身体点击热区
		var hb := Button.new()
		hb.flat = true
		hb.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var empty_sb := StyleBoxEmpty.new()
		hb.add_theme_stylebox_override("normal", empty_sb)
		hb.add_theme_stylebox_override("hover", empty_sb)
		hb.add_theme_stylebox_override("pressed", empty_sb)
		hb.add_theme_stylebox_override("focus", empty_sb)
		hb.pressed.connect(func(): _open_minister_popup(idx_i))
		hb.mouse_entered.connect(func():
			if hall_3d != null: hall_3d.call("set_hovered_minister", idx_i)
		)
		hb.mouse_exited.connect(func():
			if hall_3d != null: hall_3d.call("set_hovered_minister", -1)
		)
		stage_layer.add_child(hb)
		_hitboxes[idx_i] = hb

		# 2. 宋风暗漆鎏金悬浮名牌（参考方案 B 效果图）
		var np := PanelContainer.new()
		np.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var border_col := Color(0.88, 0.36, 0.28) if is_corrupt else SongTheme.COL_GOLD
		var np_sb := SongTheme.make_panel_style(Color(0.08, 0.07, 0.06, 0.84), border_col, 1, 5, 9, 3)
		np_sb.shadow_size = 2
		np.add_theme_stylebox_override("panel", np_sb)
		var nl := Label.new()
		nl.text = tag_txt
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		nl.add_theme_font_size_override("font_size", 12)
		nl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
		np.add_child(nl)
		stage_layer.add_child(np)
		_nameplates[idx_i] = np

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
		_show_speech(cur_i, "谢陛下隆恩！", 2.5)
		refresh()
	)
	mp_actions_row.add_child(b_rew)

	var b_rep := Button.new()
	b_rep.text = "当朝训斥"
	SongTheme.style_button(b_rep, "ink")
	b_rep.pressed.connect(func():
		var r := GameState.reprimand_official(cur_i)
		if not r.is_empty(): session_records.append("• " + r)
		_show_speech(cur_i, "微臣惶恐请罪！", 2.5)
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

	for pdef in DomesticSystem.COURT_POSTS:
		var pid: String = str(pdef["id"])
		var is_cur: bool = (str(GameState.court_posts.get(pid, "")) == oid)
		var pb := Button.new()
		pb.text = str(pdef["dept"])
		SongTheme.style_button(pb, "crimson" if is_cur else "ink")
		var post_key: String = pid
		pb.pressed.connect(func():
			GameState.assign_court_post(post_key, "" if is_cur else oid)
			_show_speech(cur_i, "臣领旨谢恩！", 2.4)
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
		if sub_vp != null: sub_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		AudioManager.set_bgm_mode("palace")
		court_closed.emit()
		return
	EventBus.sound_requested.emit("seal")
	var summary := "本次垂拱殿早朝共颁布圣裁 %d 项：\n\n%s" % [session_records.size(), "\n".join(session_records)]
	SongTheme.show_edict_dialog(self, "垂拱殿退朝纪要", GameState.get_date_string(), summary, "退朝录", func():
		visible = false
		if sub_vp != null: sub_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		AudioManager.set_bgm_mode("palace")
		court_closed.emit()
	)
