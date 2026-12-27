@tool
extends Node3D
## 《临安风云：山河与沧溟》大宋三军 16 兵种 3D 检阅展厅（支持直接在 Godot 4.8 编辑器 3D 视口内实时预览！）
## 用法：
## 1. 在 Godot 文件系统双击打开 res://scenes/preview/SongUnitsGallery.tscn，即可直接在 3D 编辑器里旋转缩放检视全部 16 个大宋兵模
## 2. 若修改了 UnitModelBuilder.gd，勾选右侧检查器里的 rebuild_now 即可一键刷新模型
## 3. 也可按 F6 运行当前场景，用鼠标左键拖拽旋转、滚轮缩放、WASD 移动

@export var rebuild_now: bool = false:
	set(v):
		if v:
			_rebuild_gallery()
		rebuild_now = false

@export var show_foreign_units: bool = false:
	set(v):
		show_foreign_units = v
		if is_inside_tree():
			_rebuild_gallery()

var _gallery_root: Node3D
var _cam_pivot: Node3D
var _cam: Camera3D
var _yaw: float = -0.35
var _pitch: float = -0.48
var _dist: float = 28.0
var _dragging: bool = false
var _last_mouse := Vector2.ZERO

const SONG_SHOWCASE := [
	# 第 1 排：大宋陆军（前 4）
	{"id":"song_heavy_inf",   "domain":"land", "color":"#e5b53d", "name":"重装步人甲"},
	{"id":"song_crossbow",    "domain":"land", "color":"#e5b53d", "name":"神臂弓突火枪营"},
	{"id":"song_beiwei",      "domain":"land", "color":"#e5b53d", "name":"复建背嵬重骑"},
	{"id":"song_cannon",      "domain":"land", "color":"#e5b53d", "name":"大宋铜炮攻城阵"},
	# 第 2 排：大宋陆军（后 3）+ 水师（1）
	{"id":"song_line_inf",    "domain":"land", "color":"#e5b53d", "name":"近代线列步枪师"},
	{"id":"song_steam_car",   "domain":"land", "color":"#e5b53d", "name":"蒸汽装甲侦察营"},
	{"id":"song_supply",      "domain":"land", "color":"#e5b53d", "name":"北伐辎重补给队"},
	{"id":"song_fuship",      "domain":"sea",  "color":"#3ba4e6", "name":"水密隔舱福船"},
	# 第 3 排：大宋水师（后 4）
	{"id":"song_rocket_boat", "domain":"sea",  "color":"#3ba4e6", "name":"火龙出水炮艇"},
	{"id":"song_ironclad",    "domain":"sea",  "color":"#3ba4e6", "name":"蒸汽铁甲战列舰"},
	{"id":"song_submarine",   "domain":"sea",  "color":"#3ba4e6", "name":"沧龙蒸汽潜艇"},
	{"id":"song_carrier",     "domain":"sea",  "color":"#3ba4e6", "name":"鲲鹏载机母舰"},
	# 第 4 排：大宋天工空军（4）
	{"id":"song_kite",        "domain":"air",  "color":"#e5594b", "name":"载人飞鸦纸鸢营"},
	{"id":"song_balloon",     "domain":"air",  "color":"#e5594b", "name":"天灯热气球营"},
	{"id":"song_airship",     "domain":"air",  "color":"#e5594b", "name":"镇海蒸汽飞艇"},
	{"id":"song_biplane",     "domain":"air",  "color":"#e5594b", "name":"飞鸢双翼机队"},
]

const FOREIGN_SHOWCASE := [
	{"id":"mongol_kheshig",   "domain":"land", "color":"#c94c4c", "name":"蒙古怯薛重骑"},
	{"id":"mongol_trebuchet", "domain":"land", "color":"#c94c4c", "name":"蒙古回回炮营"},
	{"id":"japan_samurai",    "domain":"land", "color":"#d95757", "name":"镰仓大铠武士"},
	{"id":"korea_turtle",     "domain":"sea",  "color":"#4ba395", "name":"高丽龟甲战舰"},
	{"id":"arab_mamluk",      "domain":"land", "color":"#43a86b", "name":"马穆鲁克重骑"},
	{"id":"india_elephant",   "domain":"land", "color":"#d49a3a", "name":"德里火炮战象"},
	{"id":"euro_knight",      "domain":"land", "color":"#4e82c9", "name":"圣殿板甲骑士"},
	{"id":"venice_galley",    "domain":"sea",  "color":"#c44358", "name":"威尼斯加莱舰队"},
]

func _ready() -> void:
	_rebuild_gallery()

func _rebuild_gallery() -> void:
	if _gallery_root != null and is_instance_valid(_gallery_root):
		_gallery_root.queue_free()
	_gallery_root = Node3D.new()
	_gallery_root.name = "GalleryRoot"
	add_child(_gallery_root)

	# 1. 柔和清透棚拍光影（无偏色）
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.13, 0.16, 0.21)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.86, 0.90, 0.96)
	env.ambient_light_energy = 0.78
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	_gallery_root.add_child(we)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46.0, 34.0, 0.0)
	sun.light_color = Color(1.0, 0.98, 0.94)
	sun.light_energy = 1.15
	sun.shadow_enabled = true
	_gallery_root.add_child(sun)

	# 2. 展台地板
	var floor_mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(36.0, 36.0)
	floor_mi.mesh = pm
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.18, 0.21, 0.25)
	fmat.roughness = 0.85
	floor_mi.material_override = fmat
	_gallery_root.add_child(floor_mi)

	# 3. 批量生成 16 个大宋精雕兵模（可选附带 8 个外邦兵模）
	var shared_mats: Array[StandardMaterial3D] = CityLandmarkBuilder.create_shared_materials()
	var items: Array = []
	for it in SONG_SHOWCASE:
		items.append(it)
	if show_foreign_units:
		for it in FOREIGN_SHOWCASE:
			items.append(it)

	var cols: int = 4
	var spacing: float = 5.4
	var rows_cnt: int = int(ceil(float(items.size()) / float(cols)))
	var ox: float = -float(cols - 1) * spacing * 0.5
	var oz: float = -float(rows_cnt - 1) * spacing * 0.5

	for idx: int in range(items.size()):
		var u: Dictionary = items[idx]
		var col_i: int = idx % cols
		var row_i: int = int(floor(float(idx) / float(cols)))
		var pos := Vector3(ox + float(col_i) * spacing, 0.0, oz + float(row_i) * spacing)

		var slot := Node3D.new()
		slot.name = str(u["id"])
		slot.position = pos
		_gallery_root.add_child(slot)

		var ub := UnitModelBuilder.new()
		var umesh: ArrayMesh = ub.build_unit_mesh(str(u["id"]), str(u["domain"]), Color.html(str(u["color"])), shared_mats)
		var mi := MeshInstance3D.new()
		mi.mesh = umesh
		mi.scale = Vector3(0.18, 0.18, 0.18)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		slot.add_child(mi)

		var lbl := Label3D.new()
		lbl.text = "%s\n(%s)" % [str(u["name"]), str(u["id"])]
		lbl.position = Vector3(0.0, 0.18, 2.15)
		lbl.rotation_degrees = Vector3(-35.0, 0.0, 0.0)
		lbl.font_size = 42
		lbl.outline_size = 8
		lbl.modulate = Color(1.0, 0.92, 0.56)
		slot.add_child(lbl)

	# 4. F6 运行时自由检视镜头
	if not Engine.is_editor_hint():
		_cam_pivot = Node3D.new()
		_gallery_root.add_child(_cam_pivot)
		_cam = Camera3D.new()
		_cam.fov = 38.0
		_cam_pivot.add_child(_cam)
		_cam.make_current()
		_update_orbit_camera()

func _update_orbit_camera() -> void:
	if _cam == null or _cam_pivot == null:
		return
	var cp: float = cos(_pitch)
	_cam.position = Vector3(sin(_yaw) * cp * _dist, -sin(_pitch) * _dist, cos(_yaw) * cp * _dist)
	_cam.look_at(_cam_pivot.global_position, Vector3.UP)

func _unhandled_input(event: InputEvent) -> void:
	if Engine.is_editor_hint():
		return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_LEFT:
			_dragging = event.pressed
			_last_mouse = event.position
		elif event.button_index == MOUSE_BUTTON_WHEEL_UP and event.pressed:
			_dist = clampf(_dist * 0.86, 5.0, 65.0)
			_update_orbit_camera()
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN and event.pressed:
			_dist = clampf(_dist * 1.15, 5.0, 65.0)
			_update_orbit_camera()
	elif event is InputEventMouseMotion and _dragging:
		var d: Vector2 = event.position - _last_mouse
		_last_mouse = event.position
		_yaw -= d.x * 0.008
		_pitch = clampf(_pitch - d.y * 0.008, -1.35, -0.15)
		_update_orbit_camera()

func _process(delta: float) -> void:
	if Engine.is_editor_hint() or _cam_pivot == null:
		return
	var move := Vector2.ZERO
	if Input.is_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP): move.y -= 1.0
	if Input.is_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN): move.y += 1.0
	if Input.is_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT): move.x -= 1.0
	if Input.is_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT): move.x += 1.0
	if move.length_squared() > 0.01:
		var spd: float = _dist * 0.65 * delta
		_cam_pivot.position.x = clampf(_cam_pivot.position.x + move.x * spd, -16.0, 16.0)
		_cam_pivot.position.z = clampf(_cam_pivot.position.z + move.y * spd, -16.0, 16.0)
		_update_orbit_camera()
