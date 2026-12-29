extends Control
## 《临安风云：山河与沧溟》左右对阵军队战斗演出面板（类《高级战争》/《火焰纹章》分屏演出）
## 进攻/反击/攻城时自动弹出：左侧我方军阵 vs 右侧敌军/城池壁垒
## 包含：冲锋/弹道齐射、命中震屏、火花爆炸、兵力条实时扣减、克制徽章、反击回合与点击/空格快进跳过

var backdrop: ColorRect
var card: PanelContainer
var title_lbl: Label
var counter_badge_lbl: Label
var left_name_lbl: Label
var right_name_lbl: Label
var left_hp_bar: ProgressBar
var right_hp_bar: ProgressBar
var left_hp_fill: StyleBoxFlat
var right_hp_fill: StyleBoxFlat
var left_hp_lbl: Label
var right_hp_lbl: Label
var summary_lbl: Label
var skip_btn: Button
var stage: Control

var _active: bool = false
var _elapsed: float = 0.0
var _duration: float = 2.35
var _data: Dictionary = {}

# 战斗阶段时间轴
const T_STRIKE_HIT := 0.52
const T_COUNTER_START := 1.02
const T_COUNTER_HIT := 1.46

var _hit1_sound_played: bool = false
var _hit2_sound_played: bool = false

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()

func _make_style(bg_col: Color, border_col: Color, bw: int = 2, radius: int = 10) -> StyleBoxFlat:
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
	sb.content_margin_left = 14
	sb.content_margin_right = 14
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	return sb

func _build_ui() -> void:
	backdrop = ColorRect.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.color = Color(0.02, 0.03, 0.06, 0.52)
	add_child(backdrop)

	card = PanelContainer.new()
	card.set_anchors_preset(Control.PRESET_CENTER)
	card.offset_left = -430
	card.offset_right = 430
	card.offset_top = -205
	card.offset_bottom = 205
	card.add_theme_stylebox_override("panel", _make_style(Color(0.07, 0.09, 0.13, 0.96), Color(0.88, 0.72, 0.30), 3, 12))
	add_child(card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	card.add_child(vb)

	# 顶部标题栏 + 克制徽章
	var top_row := HBoxContainer.new()
	title_lbl = Label.new()
	title_lbl.add_theme_font_size_override("font_size", 17)
	title_lbl.modulate = Color(1.0, 0.90, 0.54)
	title_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(title_lbl)

	counter_badge_lbl = Label.new()
	counter_badge_lbl.add_theme_font_size_override("font_size", 14)
	counter_badge_lbl.modulate = Color(1.0, 0.58, 0.30)
	top_row.add_child(counter_badge_lbl)
	vb.add_child(top_row)

	# 左右双方名牌 + 血条
	var hdr_row := HBoxContainer.new()
	hdr_row.add_theme_constant_override("separation", 18)

	var l_box := VBoxContainer.new()
	l_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_name_lbl = Label.new()
	left_name_lbl.add_theme_font_size_override("font_size", 15)
	left_name_lbl.modulate = Color(0.98, 0.88, 0.48)
	l_box.add_child(left_name_lbl)
	var l_hp_row := HBoxContainer.new()
	left_hp_bar = ProgressBar.new()
	left_hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	left_hp_bar.custom_minimum_size = Vector2(0, 16)
	left_hp_bar.show_percentage = false
	left_hp_fill = _style_bar(left_hp_bar, Color(0.26, 0.82, 0.46))
	l_hp_row.add_child(left_hp_bar)
	left_hp_lbl = Label.new()
	left_hp_lbl.add_theme_font_size_override("font_size", 13)
	l_hp_row.add_child(left_hp_lbl)
	l_box.add_child(l_hp_row)
	hdr_row.add_child(l_box)

	var vs_lbl := Label.new()
	vs_lbl.text = "⚔️ VS"
	vs_lbl.add_theme_font_size_override("font_size", 18)
	vs_lbl.modulate = Color(1.0, 0.78, 0.28)
	hdr_row.add_child(vs_lbl)

	var r_box := VBoxContainer.new()
	r_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_name_lbl = Label.new()
	right_name_lbl.add_theme_font_size_override("font_size", 15)
	right_name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	right_name_lbl.modulate = Color(1.0, 0.62, 0.56)
	r_box.add_child(right_name_lbl)
	var r_hp_row := HBoxContainer.new()
	right_hp_lbl = Label.new()
	right_hp_lbl.add_theme_font_size_override("font_size", 13)
	r_hp_row.add_child(right_hp_lbl)
	right_hp_bar = ProgressBar.new()
	right_hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right_hp_bar.custom_minimum_size = Vector2(0, 16)
	right_hp_bar.show_percentage = false
	right_hp_fill = _style_bar(right_hp_bar, Color(0.92, 0.30, 0.26))
	r_hp_row.add_child(right_hp_bar)
	r_box.add_child(r_hp_row)
	hdr_row.add_child(r_box)
	vb.add_child(hdr_row)

	# 中央左右对阵动态战场舞台
	stage = Control.new()
	stage.custom_minimum_size = Vector2(820, 224)
	stage.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage.draw.connect(_draw_battle_stage)
	vb.add_child(stage)

	# 底部战报总结与跳过按钮
	var bot_row := HBoxContainer.new()
	summary_lbl = Label.new()
	summary_lbl.add_theme_font_size_override("font_size", 14)
	summary_lbl.modulate = Color(0.96, 0.94, 0.86)
	summary_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bot_row.add_child(summary_lbl)

	skip_btn = Button.new()
	skip_btn.text = "跳过演出 (Space)"
	skip_btn.pressed.connect(close_cutscene)
	bot_row.add_child(skip_btn)
	vb.add_child(bot_row)

func _style_bar(bar: ProgressBar, fill_col: Color) -> StyleBoxFlat:
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0.14, 0.16, 0.20, 1.0)
	bg.corner_radius_top_left = 4
	bg.corner_radius_top_right = 4
	bg.corner_radius_bottom_left = 4
	bg.corner_radius_bottom_right = 4
	var fl := StyleBoxFlat.new()
	fl.bg_color = fill_col
	fl.corner_radius_top_left = 4
	fl.corner_radius_top_right = 4
	fl.corner_radius_bottom_left = 4
	fl.corner_radius_bottom_right = 4
	bar.add_theme_stylebox_override("background", bg)
	bar.add_theme_stylebox_override("fill", fl)
	return fl

func play_battle(payload: Dictionary) -> void:
	_data = payload.duplicate(true)
	_elapsed = 0.0
	_hit1_sound_played = false
	_hit2_sound_played = false
	var has_counter: bool = int(_data.get("counter_dmg", 0)) > 0
	_duration = 2.45 if has_counter else 1.85
	_active = true
	visible = true

	var is_siege: bool = bool(_data.get("is_siege", false))
	var terrain: String = str(_data.get("terrain", "平原"))
	title_lbl.text = "🔥 攻城拔寨 · %s战场" % terrain if is_siege else "⚔️ 两军交锋 · %s战场" % terrain

	var ctr_tag: String = str(_data.get("counter_tag", ""))
	counter_badge_lbl.text = ("★ %s" % ctr_tag) if ctr_tag != "" else ""

	var l_fac: String = "【大宋】" if str(_data.get("atk_faction", "song")) == "song" else "【敌军】"
	var r_fac: String = "【大宋】" if str(_data.get("def_faction", "mongol")) == "song" else ("【敌城】" if is_siege else "【敌军】")
	left_name_lbl.text = "%s %s (攻%d)" % [l_fac, str(_data.get("atk_name", "宋军")), int(_data.get("atk_power", 30))]
	right_name_lbl.text = "%s %s (防%d)" % [r_fac, str(_data.get("def_name", "敌军")), int(_data.get("def_power", 20))]

	left_hp_bar.max_value = float(maxi(1, int(_data.get("atk_max_hp", 100))))
	right_hp_bar.max_value = float(maxi(1, int(_data.get("def_max_hp", 100))))
	_update_bars()

	summary_lbl.text = "⚔️ %s 发起突击……" % str(_data.get("atk_name", "攻方"))
	EventBus.sound_requested.emit("drum")
	stage.queue_redraw()

func close_cutscene() -> void:
	_active = false
	visible = false

func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventMouseButton and event.pressed:
		close_cutscene()

func _unhandled_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_SPACE or event.keycode == KEY_ENTER or event.keycode == KEY_ESCAPE:
			close_cutscene()
			get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if not _active:
		return
	_elapsed += delta

	if not _hit1_sound_played and _elapsed >= T_STRIKE_HIT:
		_hit1_sound_played = true
		EventBus.sound_requested.emit("cannon")
		var dmg: int = int(_data.get("dmg", 20))
		var def_after: int = int(_data.get("def_hp_after", 0))
		var is_siege: bool = bool(_data.get("is_siege", false))
		if def_after <= 0:
			summary_lbl.text = "🎉 破城光复！【%s】城防彻底瓦解（-%d）！" % [str(_data.get("def_name", "")), dmg] if is_siege else "💥 敌军全歼！%s 造成 %d 点致命打击！" % [str(_data.get("atk_name", "")), dmg]
		else:
			summary_lbl.text = "💥 %s 重创 %s（-%d 兵力）！" % [str(_data.get("atk_name", "")), str(_data.get("def_name", "")), dmg]

	var counter_dmg: int = int(_data.get("counter_dmg", 0))
	if counter_dmg > 0 and not _hit2_sound_played and _elapsed >= T_COUNTER_HIT:
		_hit2_sound_played = true
		EventBus.sound_requested.emit("click")
		summary_lbl.text = "🛡️ %s 反击造成 -%d 伤害！双方稳住阵脚。" % [str(_data.get("def_name", "")), counter_dmg]

	_update_bars()
	stage.queue_redraw()

	if _elapsed >= _duration:
		close_cutscene()

func _update_bars() -> void:
	var a_before: float = float(int(_data.get("atk_hp_before", 100)))
	var a_after: float = float(int(_data.get("atk_hp_after", 100)))
	var a_max: int = maxi(1, int(_data.get("atk_max_hp", 100)))

	var d_before: float = float(int(_data.get("def_hp_before", 100)))
	var d_after: float = float(int(_data.get("def_hp_after", 100)))
	var d_max: int = maxi(1, int(_data.get("def_max_hp", 100)))

	var d_t: float = clampf((_elapsed - T_STRIKE_HIT) / 0.35, 0.0, 1.0)
	var d_cur: float = lerpf(d_before, d_after, d_t)

	var a_cur: float = a_before
	if int(_data.get("counter_dmg", 0)) > 0:
		var a_t: float = clampf((_elapsed - T_COUNTER_HIT) / 0.35, 0.0, 1.0)
		a_cur = lerpf(a_before, a_after, a_t)

	left_hp_bar.value = a_cur
	right_hp_bar.value = d_cur
	left_hp_lbl.text = "%d/%d" % [int(round(a_cur)), a_max]
	right_hp_lbl.text = "%d/%d" % [int(round(d_cur)), d_max]

func _draw_battle_stage() -> void:
	var sz: Vector2 = stage.size
	var w: float = sz.x
	var h: float = sz.y
	if w < 10.0 or h < 10.0:
		return

	var terrain: String = str(_data.get("terrain", "平原"))
	var atk_dom: String = str(_data.get("atk_domain", "land"))
	var def_dom: String = str(_data.get("def_domain", "land"))
	var is_siege: bool = bool(_data.get("is_siege", false))
	var counter_dmg: int = int(_data.get("counter_dmg", 0))

	# 震屏偏移
	var shake := Vector2.ZERO
	if _elapsed >= T_STRIKE_HIT and _elapsed < T_STRIKE_HIT + 0.24:
		var amp: float = (1.0 - (_elapsed - T_STRIKE_HIT) / 0.24) * 7.0
		shake = Vector2(sin(_elapsed * 95.0) * amp, cos(_elapsed * 78.0) * amp * 0.6)
	elif counter_dmg > 0 and _elapsed >= T_COUNTER_HIT and _elapsed < T_COUNTER_HIT + 0.22:
		var amp2: float = (1.0 - (_elapsed - T_COUNTER_HIT) / 0.22) * 5.0
		shake = Vector2(sin(_elapsed * 88.0) * amp2, cos(_elapsed * 72.0) * amp2 * 0.5)

	# 1. 背景天空 + 地形大地（左右双阵营分屏背景）
	var sky_col := Color(0.20, 0.36, 0.54)
	var gnd_col := Color(0.25, 0.44, 0.26)
	if "海" in terrain or "江" in terrain or atk_dom == "sea":
		sky_col = Color(0.16, 0.34, 0.56)
		gnd_col = Color(0.11, 0.36, 0.54)
	elif "山" in terrain or "岭" in terrain or "雪" in terrain:
		sky_col = Color(0.24, 0.33, 0.46)
		gnd_col = Color(0.36, 0.38, 0.36)
	elif "漠" in terrain:
		sky_col = Color(0.38, 0.36, 0.30)
		gnd_col = Color(0.62, 0.52, 0.34)

	stage.draw_rect(Rect2(Vector2.ZERO, Vector2(w, h * 0.56)), sky_col)
	stage.draw_rect(Rect2(Vector2(0.0, h * 0.56), Vector2(w, h * 0.44)), gnd_col)
	# 中线分界 + 宋韵鎏金边线
	stage.draw_line(Vector2(w * 0.5, 0.0), Vector2(w * 0.5, h), Color(0.95, 0.80, 0.36, 0.32), 2.0)
	stage.draw_line(Vector2(0.0, h * 0.56), Vector2(w, h * 0.56), Color(0.92, 0.86, 0.68, 0.35), 2.0)

	# 远景青绿山峦剪影
	for m_idx in range(6):
		var mx: float = float(m_idx) * (w / 5.0)
		var mh: float = 28.0 + float((m_idx * 17) % 26)
		var pts := PackedVector2Array([
			Vector2(mx - 60.0, h * 0.56),
			Vector2(mx + 20.0, h * 0.56 - mh),
			Vector2(mx + 100.0, h * 0.56)
		])
		stage.draw_colored_polygon(pts, Color(0.16, 0.30, 0.28, 0.55))

	# 2. 计算左右阵营偏移与存活士兵数
	var atk_col := Color(0.95, 0.78, 0.24) if str(_data.get("atk_faction", "song")) == "song" else Color(0.86, 0.28, 0.24)
	var def_col := Color(0.95, 0.78, 0.24) if str(_data.get("def_faction", "mongol")) == "song" else Color(0.86, 0.28, 0.24)

	var a_ratio: float = clampf(left_hp_bar.value / maxf(1.0, left_hp_bar.max_value), 0.0, 1.0)
	var d_ratio: float = clampf(right_hp_bar.value / maxf(1.0, right_hp_bar.max_value), 0.0, 1.0)
	var a_cnt: int = clampi(int(ceil(a_ratio * 5.0)), 0, 5)
	var d_cnt: int = clampi(int(ceil(d_ratio * 5.0)), 0, 5)

	var is_ranged: bool = int(_data.get("atk_rng", 1)) > 1 or atk_dom == "air" or atk_dom == "sea"
	var l_lunge: float = 0.0
	if not is_ranged:
		if _elapsed < T_STRIKE_HIT:
			l_lunge = lerpf(0.0, 118.0, clampf(_elapsed / T_STRIKE_HIT, 0.0, 1.0))
		elif _elapsed < T_STRIKE_HIT + 0.32:
			l_lunge = lerpf(118.0, 0.0, clampf((_elapsed - T_STRIKE_HIT) / 0.32, 0.0, 1.0))

	var r_recoil: float = 0.0
	if _elapsed >= T_STRIKE_HIT and _elapsed < T_STRIKE_HIT + 0.32:
		r_recoil = sin(clampf((_elapsed - T_STRIKE_HIT) / 0.32, 0.0, 1.0) * PI) * 26.0

	var r_lunge: float = 0.0
	if counter_dmg > 0 and _elapsed >= T_COUNTER_START:
		if _elapsed < T_COUNTER_HIT:
			r_lunge = lerpf(0.0, -96.0, clampf((_elapsed - T_COUNTER_START) / (T_COUNTER_HIT - T_COUNTER_START), 0.0, 1.0))
		elif _elapsed < T_COUNTER_HIT + 0.30:
			r_lunge = lerpf(-96.0, 0.0, clampf((_elapsed - T_COUNTER_HIT) / 0.30, 0.0, 1.0))

	var l_recoil: float = 0.0
	if counter_dmg > 0 and _elapsed >= T_COUNTER_HIT and _elapsed < T_COUNTER_HIT + 0.30:
		l_recoil = -sin(clampf((_elapsed - T_COUNTER_HIT) / 0.30, 0.0, 1.0) * PI) * 22.0

	# 3. 绘制左侧军阵
	var l_base := Vector2(w * 0.24 + l_lunge + l_recoil, h * 0.64) + shake
	_draw_squad(l_base, a_cnt, 1.0, atk_col, atk_dom, str(_data.get("atk_id", "")), false)

	# 4. 绘制右侧军阵或雄城壁垒
	var r_base := Vector2(w * 0.76 + r_recoil + r_lunge, h * 0.64) + shake
	if is_siege:
		_draw_fortress(r_base, def_col, d_ratio)
	else:
		_draw_squad(r_base, d_cnt, -1.0, def_col, def_dom, str(_data.get("def_id", "")), false)

	# 5. 远程弹道 / 炮火齐射动画（攻方 -> 守方）
	if _elapsed < T_STRIKE_HIT:
		var prog: float = clampf(_elapsed / T_STRIKE_HIT, 0.0, 1.0)
		if is_ranged:
			for p_idx in range(4):
				var p_off: float = float(p_idx) * 0.08
				var pt: float = clampf((prog - p_off) / maxf(0.2, 1.0 - p_off), 0.0, 1.0)
				var p_from := Vector2(w * 0.28, h * 0.56 + float(p_idx - 1) * 14.0)
				var p_to := Vector2(w * 0.74, h * 0.60 + float(p_idx - 1) * 12.0)
				var p_pos: Vector2 = p_from.lerp(p_to, pt) + Vector2(0.0, -sin(pt * PI) * 58.0)
				stage.draw_circle(p_pos, 5.5, Color(1.0, 0.84, 0.26))
				stage.draw_circle(p_pos - Vector2(8.0, 0.0), 3.0, Color(1.0, 0.45, 0.12, 0.75))

	# 反击弹道（守方 -> 攻方）
	if counter_dmg > 0 and _elapsed >= T_COUNTER_START and _elapsed < T_COUNTER_HIT:
		var cprog: float = clampf((_elapsed - T_COUNTER_START) / (T_COUNTER_HIT - T_COUNTER_START), 0.0, 1.0)
		for p_idx in range(3):
			var p_from := Vector2(w * 0.72, h * 0.58 + float(p_idx - 1) * 14.0)
			var p_to := Vector2(w * 0.26, h * 0.62 + float(p_idx - 1) * 12.0)
			var p_pos: Vector2 = p_from.lerp(p_to, cprog) + Vector2(0.0, -sin(cprog * PI) * 44.0)
			stage.draw_circle(p_pos, 4.5, Color(1.0, 0.42, 0.30))

	# 6. 命中爆炸火花 + 飘字伤害
	if _elapsed >= T_STRIKE_HIT and _elapsed < T_STRIKE_HIT + 0.65:
		var et: float = (_elapsed - T_STRIKE_HIT) / 0.65
		var rad: float = 14.0 + sin(et * PI) * 42.0
		var alpha: float = 1.0 - et
		stage.draw_circle(r_base + Vector2(0.0, -14.0), rad, Color(1.0, 0.52, 0.14, alpha * 0.55))
		stage.draw_circle(r_base + Vector2(0.0, -14.0), rad * 0.55, Color(1.0, 0.92, 0.42, alpha * 0.85))
		var dmg_txt := "-%d" % int(_data.get("dmg", 20))
		stage.draw_string(ThemeDB.fallback_font, r_base + Vector2(-24.0, -54.0 - et * 32.0), dmg_txt, HORIZONTAL_ALIGNMENT_CENTER, 72, 26, Color(1.0, 0.28, 0.20, alpha))

	if counter_dmg > 0 and _elapsed >= T_COUNTER_HIT and _elapsed < T_COUNTER_HIT + 0.65:
		var et2: float = (_elapsed - T_COUNTER_HIT) / 0.65
		var rad2: float = 12.0 + sin(et2 * PI) * 32.0
		var alpha2: float = 1.0 - et2
		stage.draw_circle(l_base + Vector2(0.0, -14.0), rad2, Color(1.0, 0.34, 0.22, alpha2 * 0.55))
		var cdmg_txt := "-%d" % counter_dmg
		stage.draw_string(ThemeDB.fallback_font, l_base + Vector2(-24.0, -54.0 - et2 * 30.0), cdmg_txt, HORIZONTAL_ALIGNMENT_CENTER, 72, 24, Color(1.0, 0.72, 0.26, alpha2))

func _draw_squad(center: Vector2, count: int, facing: float, team_col: Color, dom: String, uid: String, _unused: bool) -> void:
	if count <= 0:
		return
	var hd_tex: Texture2D = UnitModelBuilder.load_hd2d_texture(uid)
	if hd_tex != null:
		var offsets_hd: Array[Vector2] = [
			Vector2(-44.0, -10.0), Vector2(-12.0, -22.0), Vector2(20.0, -8.0),
			Vector2(-28.0, 14.0), Vector2(12.0, 16.0)
		]
		var aspect: float = float(hd_tex.get_width()) / maxf(1.0, float(hd_tex.get_height()))
		var draw_h: float = 96.0
		var draw_w: float = draw_h * aspect
		for i in range(mini(count, offsets_hd.size())):
			var bob: float = sin(_elapsed * 14.0 + float(i) * 1.4) * 3.0
			var p: Vector2 = center + Vector2(offsets_hd[i].x * facing, offsets_hd[i].y + bob)
			var rect := Rect2(p.x - draw_w * 0.5, p.y - draw_h * 0.85, draw_w, draw_h)
			if facing < 0.0:
				rect = Rect2(p.x + draw_w * 0.5, p.y - draw_h * 0.85, -draw_w, draw_h)
			stage.draw_texture_rect(hd_tex, rect, false)
		return
	var is_cav: bool = ("kheshig" in uid or "beiwei" in uid or "mamluk" in uid or "knight" in uid)
	var offsets: Array[Vector2] = [
		Vector2(-38.0, -14.0), Vector2(-10.0, -24.0), Vector2(18.0, -12.0),
		Vector2(-26.0, 14.0), Vector2(12.0, 16.0)
	]
	for i in range(mini(count, offsets.size())):
		var bob: float = sin(_elapsed * 14.0 + float(i) * 1.4) * 3.0
		var p: Vector2 = center + Vector2(offsets[i].x * facing, offsets[i].y + bob)
		if dom == "sea":
			# 战舰剪影
			stage.draw_rect(Rect2(p + Vector2(-24.0, -6.0), Vector2(48.0, 14.0)), Color(0.45, 0.30, 0.18))
			stage.draw_rect(Rect2(p + Vector2(-16.0, -24.0), Vector2(22.0, 18.0)), Color(0.95, 0.92, 0.84))
			stage.draw_rect(Rect2(p + Vector2(-24.0, -10.0), Vector2(48.0, 4.0)), team_col)
		elif dom == "air":
			# 飞艇 / 热气球剪影
			var air_p := p + Vector2(0.0, -46.0)
			stage.draw_circle(air_p, 18.0, team_col)
			stage.draw_circle(air_p + Vector2(-4.0, -4.0), 8.0, Color(1.0, 0.94, 0.74, 0.45))
			stage.draw_rect(Rect2(air_p + Vector2(-7.0, 20.0), Vector2(14.0, 8.0)), Color(0.42, 0.28, 0.16))
		elif is_cav:
			# 骑兵剪影（战马 + 披甲骑士 + 长枪）
			stage.draw_rect(Rect2(p + Vector2(-16.0, -6.0), Vector2(32.0, 14.0)), Color(0.44, 0.28, 0.18))
			stage.draw_rect(Rect2(p + Vector2(-8.0, -22.0), Vector2(14.0, 18.0)), team_col)
			stage.draw_circle(p + Vector2(-1.0, -27.0), 6.0, Color(0.94, 0.84, 0.72))
			stage.draw_line(p + Vector2(0.0, -16.0), p + Vector2(26.0 * facing, -26.0), Color(0.92, 0.92, 0.94), 2.5)
		else:
			# 步兵/炮兵剪影（甲胄 + 头盔 + 盾/兵刃）
			stage.draw_rect(Rect2(p + Vector2(-9.0, -20.0), Vector2(18.0, 22.0)), team_col)
			stage.draw_circle(p + Vector2(0.0, -26.0), 6.5, Color(0.94, 0.84, 0.72))
			stage.draw_rect(Rect2(p + Vector2(-7.0, -32.0), Vector2(14.0, 5.0)), Color(0.24, 0.28, 0.34))
			stage.draw_line(p + Vector2(6.0 * facing, -12.0), p + Vector2(22.0 * facing, -24.0), Color(0.92, 0.92, 0.95), 2.5)

func _draw_fortress(center: Vector2, team_col: Color, hp_ratio: float) -> void:
	# 雄城壁垒与城楼
	stage.draw_rect(Rect2(center + Vector2(-62.0, -28.0), Vector2(124.0, 54.0)), Color(0.44, 0.46, 0.50))
	for b in range(6):
		stage.draw_rect(Rect2(center + Vector2(-58.0 + float(b) * 21.0, -38.0), Vector2(12.0, 10.0)), Color(0.52, 0.54, 0.58))
	# 城楼飞檐与大旗
	stage.draw_rect(Rect2(center + Vector2(-34.0, -64.0), Vector2(68.0, 28.0)), Color(0.68, 0.20, 0.18))
	var roof := PackedVector2Array([
		center + Vector2(-46.0, -64.0),
		center + Vector2(0.0, -86.0),
		center + Vector2(46.0, -64.0)
	])
	stage.draw_colored_polygon(roof, Color(0.16, 0.34, 0.42))
	# 战旗
	stage.draw_line(center + Vector2(0.0, -86.0), center + Vector2(0.0, -114.0), Color(0.92, 0.80, 0.42), 2.5)
	stage.draw_rect(Rect2(center + Vector2(0.0, -114.0), Vector2(24.0, 14.0)), team_col)
	# 城防受损裂痕/浓烟
	if hp_ratio < 0.65:
		stage.draw_circle(center + Vector2(-24.0, -34.0), 14.0, Color(0.20, 0.18, 0.18, 0.55))
		stage.draw_circle(center + Vector2(22.0, -46.0), 12.0, Color(0.95, 0.44, 0.14, 0.62))
