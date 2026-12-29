extends Control
## 《临安风云：山河与沧溟》2D 假 Live2D 朝臣动画角色组件
## 驱动：自然呼吸、广袖袍摆微拂、头部独立微倾点头、作揖拱手行礼、出班奏对气泡与垂拱殿暖金光影融合

signal figure_clicked(official_idx: int)

var official_idx: int = -1
var home_pos: Vector2 = Vector2.ZERO
var base_z: int = 1

var tex_rect: TextureRect
var shadow_rect: TextureRect
var name_tag: PanelContainer
var bubble_panel: PanelContainer
var bubble_lbl: Label

var _mat: ShaderMaterial
var _time: float = 0.0
var _bow_val: float = 0.0
var _nod_val: float = 0.0
var _salute_val: float = 0.0
var _hover_val: float = 0.0
var _hover_target: float = 0.0
var _bubble_timer: float = 0.0

static var _shared_shader: Shader = null

func setup(
	off_idx: int,
	off_name: String,
	is_corrupt: bool,
	portrait_tex: Texture2D,
	shadow_tex: Texture2D,
	fig_w: float,
	fig_h: float,
	depth_dim: float,
	phase: float
) -> void:
	official_idx = off_idx
	size = Vector2(fig_w, fig_h)
	pivot_offset = Vector2(fig_w * 0.5, fig_h)
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	# 1. 脚底高斯柔化接地阴影
	shadow_rect = TextureRect.new()
	shadow_rect.texture = shadow_tex
	shadow_rect.position = Vector2(fig_w * 0.14, fig_h - 18.0)
	shadow_rect.size = Vector2(fig_w * 0.72, 26.0)
	shadow_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shadow_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shadow_rect)

	# 2. 全身像 + 独立 Live2D ShaderMaterial
	if _shared_shader == null:
		_shared_shader = load("res://shaders/court_live2d.gdshader") as Shader

	tex_rect = TextureRect.new()
	tex_rect.position = Vector2.ZERO
	tex_rect.size = Vector2(fig_w, fig_h)
	tex_rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tex_rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tex_rect.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	tex_rect.texture = portrait_tex
	tex_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if _shared_shader != null:
		_mat = ShaderMaterial.new()
		_mat.shader = _shared_shader
		_mat.set_shader_parameter("u_phase", phase)
		_mat.set_shader_parameter("u_depth_dim", depth_dim)
		_mat.set_shader_parameter("u_ambient_tint", Color(1.0, 0.95, 0.87, 1.0))
		tex_rect.material = _mat
	add_child(tex_rect)

	# 3. 脚下极简姓名牌
	name_tag = PanelContainer.new()
	name_tag.position = Vector2(fig_w * 0.5 - 38.0, fig_h - 6.0)
	name_tag.custom_minimum_size = Vector2(76, 22)
	var tag_bg := Color(0.46, 0.11, 0.10, 0.92) if is_corrupt else Color(0.08, 0.10, 0.14, 0.88)
	var sb := SongTheme.make_panel_style(tag_bg, SongTheme.COL_GOLD, 1, 5, 6, 1)
	sb.shadow_size = 2
	name_tag.add_theme_stylebox_override("panel", sb)
	name_tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var nl := Label.new()
	nl.text = off_name
	nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	nl.add_theme_font_size_override("font_size", 12)
	nl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	name_tag.add_child(nl)
	add_child(name_tag)

	# 4. 头顶宋风简短奏对气泡（平时隐藏，行礼/奏对时浮现）
	bubble_panel = PanelContainer.new()
	bubble_panel.position = Vector2(fig_w * 0.5 - 78.0, -34.0)
	bubble_panel.custom_minimum_size = Vector2(156, 28)
	bubble_panel.visible = false
	bubble_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bsb := SongTheme.make_panel_style(Color(0.95, 0.90, 0.78, 0.95), Color(0.62, 0.42, 0.18, 0.95), 1, 6, 8, 3)
	bsb.shadow_size = 3
	bubble_panel.add_theme_stylebox_override("panel", bsb)
	bubble_lbl = Label.new()
	bubble_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bubble_lbl.add_theme_font_size_override("font_size", 12)
	bubble_lbl.add_theme_color_override("font_color", SongTheme.COL_TEXT_INK)
	bubble_panel.add_child(bubble_lbl)
	add_child(bubble_panel)

	mouse_entered.connect(func():
		_hover_target = 1.0
		play_nod(0.55)
	)
	mouse_exited.connect(func():
		_hover_target = 0.0
	)
	gui_input.connect(func(ev: InputEvent):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			figure_clicked.emit(official_idx)
	)

func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_time += delta
	_hover_val = lerpf(_hover_val, _hover_target, minf(1.0, delta * 9.0))
	if _mat != null:
		_mat.set_shader_parameter("u_time", _time)
		_mat.set_shader_parameter("u_bow", _bow_val)
		_mat.set_shader_parameter("u_nod", _nod_val)
		_mat.set_shader_parameter("u_salute", _salute_val)
		_mat.set_shader_parameter("u_hover", _hover_val)
	if _bubble_timer > 0.0:
		_bubble_timer -= delta
		if _bubble_timer <= 0.45:
			bubble_panel.modulate.a = clampf(_bubble_timer / 0.45, 0.0, 1.0)
		if _bubble_timer <= 0.0:
			bubble_panel.visible = false

func _set_bow(v: float) -> void:
	_bow_val = v

func _set_nod(v: float) -> void:
	_nod_val = v

func _set_salute(v: float) -> void:
	_salute_val = v

## 恭敬作揖拱手行礼（开朝入殿 / 领旨谢恩 / 训斥惶恐）
func play_bow(strength: float = 0.85, delay: float = 0.0) -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_method(_set_bow, _bow_val, strength, 0.38)
	tw.parallel().tween_method(_set_salute, _salute_val, strength * 0.8, 0.34)
	tw.tween_interval(0.28)
	tw.tween_method(_set_bow, strength, 0.0, 0.46)
	tw.parallel().tween_method(_set_salute, strength * 0.8, 0.0, 0.46)

## 轻柔点头奏对（鼠标悬停 / 进言互动）
func play_nod(strength: float = 0.7) -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_method(_set_nod, _nod_val, strength, 0.18)
	tw.tween_method(_set_nod, strength, 0.0, 0.24)

## 出班拱手抬笏并弹出简短古风奏对气泡
func speak_with_salute(line: String, duration: float = 2.8) -> void:
	bubble_lbl.text = line
	bubble_panel.modulate.a = 1.0
	bubble_panel.visible = true
	_bubble_timer = duration
	play_bow(0.72, 0.0)
