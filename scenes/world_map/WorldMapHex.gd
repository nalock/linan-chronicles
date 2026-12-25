extends Node2D
## 《临安风云：山河与沧溟》HD-2D 像素战棋六角格大舆图（Godot 4 原生版）
## 画风：八方旅人 HD-2D 像素美术 × 高级战争/文明六角格大战略
## 特性：
##   - 166×100（16,600 格）真实欧亚非六角格地图，12 种战略地形，放大 4 倍依然像素锐利
##   - 自动海岸沙滩与拍岸白沫描边 + 62 条连续顺流动态像素河道
##   - 5 大文明像素城郭精灵 + 势力疆域金/红边线 + 56 处山川湖林地标
##   - 纯正北俯视视角：左键平移、滚轮缩放、点击任意六角格或 78 座历史名城查看战术/城池详情

const TW := 40
const TH := 60
const STEP_X := 39.0
const STEP_Y := 23.0
const CW := 44
const CH := 48

var cols: int = 166
var rows: int = 100
var grid: Array = []          # Array[PackedByteArray]
var terrains: Array = []
var rivers: Array = []
var factions: Dictionary = {}
var cities: Array = []
var cities_by_qr: Dictionary = {}
var routes: Array = []
var geo_features: Array = []

var tileset_tex: Texture2D
var city_tex: Texture2D
var camera: Camera2D

var show_grid: bool = true
var show_routes: bool = true
var show_geo: bool = true
var dragging_pan: bool = false
var drag_moved: bool = false
var last_mouse := Vector2.ZERO
var hover_hex := Vector2i(-1, -1)
var selected_hex := Vector2i(-1, -1)
var anim_time: float = 0.0

var style_idx_map := {"song": 0, "japan": 0, "steppe": 1, "arab": 2, "india": 3, "euro": 4}

func _top_y_for(tid: int) -> float:
	if tid == 0 or tid == 1: return 26.0
	if tid == 2: return 23.0
	if tid == 7 or tid == 8: return 18.0
	if tid == 9: return 17.0
	return 21.0

func _hex_verts_for(top_y: float) -> Array[Vector2]:
	return [
		Vector2(20, top_y), Vector2(39, top_y + 7), Vector2(39, top_y + 23),
		Vector2(20, top_y + 30), Vector2(0, top_y + 23), Vector2(0, top_y + 7)
	]

func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	tileset_tex = load("res://assets/maps/hex_tileset_hd2d.png") as Texture2D
	city_tex = load("res://assets/maps/city_sprites_hd2d.png") as Texture2D
	_load_all_data()
	_setup_camera()

func _load_all_data() -> void:
	var hpath := "res://data/hex_world_map.json"
	if FileAccess.file_exists(hpath):
		var parsed = JSON.parse_string(FileAccess.open(hpath, FileAccess.READ).get_as_text())
		if typeof(parsed) == TYPE_DICTIONARY:
			cols = int(parsed.get("cols", 166))
			rows = int(parsed.get("rows", 100))
			terrains = parsed.get("terrains", [])
			rivers = parsed.get("rivers", [])
			var raw_rows: Array = parsed.get("grid", [])
			var hex_chars := "0123456789ab"
			grid.clear()
			for r_str in raw_rows:
				var row_bytes := PackedByteArray()
				row_bytes.resize(cols)
				for q in range(mini(cols, r_str.length())):
					var idx := hex_chars.find(r_str.substr(q, 1))
					row_bytes[q] = maxi(0, idx)
				grid.append(row_bytes)

	var wpath := "res://data/world_map_data.json"
	if FileAccess.file_exists(wpath):
		var wp = JSON.parse_string(FileAccess.open(wpath, FileAccess.READ).get_as_text())
		if typeof(wp) == TYPE_DICTIONARY:
			factions = wp.get("factions", {})
			cities = wp.get("cities", [])
			routes = wp.get("routes", [])
			for c in cities:
				cities_by_qr[Vector2i(int(c.get("q", 0)), int(c.get("r", 0)))] = c

	var gpath := "res://data/geo_features.json"
	if FileAccess.file_exists(gpath):
		var gp = JSON.parse_string(FileAccess.open(gpath, FileAccess.READ).get_as_text())
		if typeof(gp) == TYPE_DICTIONARY:
			geo_features = gp.get("features", [])

func _setup_camera() -> void:
	camera = Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 10.0
	camera.zoom = Vector2(1.5, 1.5)
	var linan_pos := hex_to_pixel(131, 33)
	camera.position = linan_pos
	camera.enabled = false
	add_child(camera)

func hex_to_pixel(q: int, r: int) -> Vector2:
	return Vector2(float(q) * STEP_X + (STEP_X * 0.5 if (r & 1) == 1 else 0.0), float(r) * STEP_Y)

func hex_center(q: int, r: int) -> Vector2:
	var ty := 21.0
	if r >= 0 and r < grid.size() and q >= 0 and q < cols:
		ty = _top_y_for(grid[r][q])
	return hex_to_pixel(q, r) + Vector2(20.0, ty + 15.0)

func pixel_to_hex(pos: Vector2) -> Vector2i:
	var r := clampi(int(round((pos.y - 36.0) / STEP_Y)), 0, rows - 1)
	var shift := STEP_X * 0.5 if (r & 1) == 1 else 0.0
	var q := clampi(int(round((pos.x - 20.0 - shift) / STEP_X)), 0, cols - 1)
	return Vector2i(q, r)

func _is_sea(q: int, r: int) -> bool:
	if q < 0 or q >= cols or r < 0 or r >= rows: return true
	var t: int = grid[r][q]
	return t == 0 or t == 1

func _hex_neighbor(q: int, r: int, edge_idx: int) -> Vector2i:
	if (r & 1) == 1:
		const OFFS := [Vector2i(1,-1), Vector2i(1,0), Vector2i(1,1), Vector2i(0,1), Vector2i(-1,0), Vector2i(0,-1)]
		return Vector2i(q, r) + OFFS[edge_idx]
	else:
		const OFFS := [Vector2i(0,-1), Vector2i(1,0), Vector2i(0,1), Vector2i(-1,1), Vector2i(-1,0), Vector2i(-1,-1)]
		return Vector2i(q, r) + OFFS[edge_idx]

func _process(delta: float) -> void:
	if not visible: return
	anim_time += delta
	queue_redraw()

func _draw() -> void:
	if grid.is_empty() or tileset_tex == null or camera == null: return

	var vp_size := get_viewport_rect().size / camera.zoom
	var tl := camera.position - vp_size * 0.5 - Vector2(80, 90)
	var br := camera.position + vp_size * 0.5 + Vector2(80, 90)

	draw_rect(Rect2(tl - Vector2(200, 200), br - tl + Vector2(400, 400)), Color(0.06, 0.16, 0.28))

	var q0 := clampi(int(floor(tl.x / STEP_X)) - 1, 0, cols - 1)
	var q1 := clampi(int(ceil(br.x / STEP_X)) + 1, 0, cols - 1)
	var r0 := clampi(int(floor(tl.y / STEP_Y)) - 1, 0, rows - 1)
	var r1 := clampi(int(ceil(br.y / STEP_Y)) + 1, 0, rows - 1)

	# 1. 从后往前（由北至南）逐行绘制 2.5D 倾斜伪 3D 像素六角格（立体岩壁 + 直立山峰松林自然叠压！）
	for r in range(r0, r1 + 1):
		var row_bytes: PackedByteArray = grid[r]
		for q in range(q0, q1 + 1):
			var tid: int = row_bytes[q]
			var var_idx: int = (q * 7 + r * 13) % 3
			var pos := hex_to_pixel(q, r)
			var src := Rect2(float(var_idx * TW), float(tid * TH), float(TW), float(TH))
			draw_texture_rect_region(tileset_tex, Rect2(pos, Vector2(TW, TH)), src)

			# 在陆地 3D 台壁紧邻海域的崖脚绘制轻柔动态白沫浪花
			if tid >= 3:
				var sea_verts := _hex_verts_for(26.0)
				for ei in [2, 3]:
					var nb := _hex_neighbor(q, r, ei)
					if _is_sea(nb.x, nb.y):
						var surf_a := 0.45 + 0.35 * sin(anim_time * 2.2 + float(q + r))
						var a := pos + sea_verts[ei] + Vector2(0, 1.5)
						var b := pos + sea_verts[(ei + 1) % 6] + Vector2(0, 1.5)
						draw_line(a, b, Color(0.86, 0.96, 1.0, surf_a), 1.8)

	# 2. 62 条连续顺流像素河道（贴合 2.5D 倾斜地面）
	for rv in rivers:
		var pts: Array = rv.get("pts", [])
		if pts.size() < 2: continue
		var wpts := PackedVector2Array()
		var any_vis := false
		for p in pts:
			var wp := Vector2(float(p[0]) * STEP_X + 20.0, float(p[1]) * STEP_Y + 34.0)
			if wp.x >= tl.x and wp.x <= br.x and wp.y >= tl.y and wp.y <= br.y:
				any_vis = true
			wpts.append(wp)
		if not any_vis: continue
		var is_major := int(rv.get("w", 1)) >= 2
		draw_polyline(wpts, Color(0.13, 0.36, 0.50, 0.92), 4.6 if is_major else 3.0, false)
		draw_polyline(wpts, Color(0.32, 0.70, 0.85, 0.96), 2.8 if is_major else 1.7, false)
		var accum := 0.0
		var phase := fmod(anim_time * 18.0, 14.0)
		for i in range(wpts.size() - 1):
			var p0 := wpts[i]; var p1 := wpts[i + 1]
			var seg_len := p0.distance_to(p1)
			if seg_len < 0.1: continue
			var d := fmod(phase - accum, 14.0)
			if d < 0.0: d += 14.0
			while d < seg_len:
				var t0 := d / seg_len
				var t1 := minf(1.0, (d + 4.5) / seg_len)
				draw_line(p0.lerp(p1, t0), p0.lerp(p1, t1), Color(0.80, 0.96, 1.0, 0.86), 1.5 if is_major else 1.0)
				d += 14.0
			accum += seg_len

	# 3. 丝路与海上航线
	if show_routes:
		var by_id := {}
		for c in cities: by_id[c["id"]] = c
		for rt in routes:
			if not by_id.has(rt[0]) or not by_id.has(rt[1]): continue
			var ca = by_id[rt[0]]; var cb = by_id[rt[1]]
			var pa := hex_center(int(ca["q"]), int(ca["r"]))
			var pb := hex_center(int(cb["q"]), int(cb["r"]))
			var col := Color(0.95, 0.78, 0.38, 0.42) if rt[2] == "land" else Color(0.45, 0.90, 0.90, 0.44)
			draw_dashed_line(pa, pb, col, 1.5, 7.0)

	# 4. 贴合地形高度的势力疆域光环 + 5 大文明直立像素城郭 + 铭牌
	var font := ThemeDB.fallback_font
	for c in cities:
		var q := int(c["q"]); var r := int(c["r"])
		if q < q0 - 1 or q > q1 + 1 or r < r0 - 1 or r > r1 + 1: continue
		var pos := hex_to_pixel(q, r)
		var ty := _top_y_for(grid[r][q])
		var verts := _hex_verts_for(ty)
		var fac: Dictionary = factions.get(c["faction"], {})
		var fcol := Color.html(fac.get("color", "#e6b84c"))

		var ring_pts := PackedVector2Array()
		for v in verts: ring_pts.append(pos + v)
		ring_pts.append(pos + verts[0])
		draw_polyline(ring_pts, Color(fcol.r, fcol.g, fcol.b, 0.88), 2.2)

		var si: int = style_idx_map.get(fac.get("style", "song"), 0)
		var is_cap: bool = (c["tier"] == "T4")
		var csrc := Rect2(float(si * CW), float(CH if is_cap else 0), float(CW), float(CH))
		draw_texture_rect_region(city_tex, Rect2(pos + Vector2(-2, ty - 24.0), Vector2(CW, CH)), csrc)

		if camera.zoom.x >= 0.75 or is_cap or c.get("chokepoint", false):
			var cname: String = c["name"]
			var fs := 12 if is_cap else 10
			var tsize := font.get_string_size(cname, HORIZONTAL_ALIGNMENT_CENTER, -1, fs)
			var bx := pos.x + 20.0 - tsize.x * 0.5 - 5.0
			var by := pos.y + ty - 34.0
			draw_rect(Rect2(bx, by, tsize.x + 10.0, 16.0), Color(0.05, 0.09, 0.13, 0.86))
			draw_rect(Rect2(bx, by, tsize.x + 10.0, 16.0), fcol, false, 1.2)
			draw_string(font, Vector2(bx + 5.0, by + 12.0), cname, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.94, 0.76) if is_cap else Color(0.95, 0.92, 0.86))

	# 5. 山川湖林地标标注
	if show_geo and camera.zoom.x >= 0.65:
		for g in geo_features:
			var gp := Vector2(float(g["x"]) * float(cols) * STEP_X, float(g["y"]) * float(rows) * STEP_Y + 14.0)
			if gp.x < tl.x or gp.x > br.x or gp.y < tl.y or gp.y > br.y: continue
			draw_string(font, gp, g["name"], HORIZONTAL_ALIGNMENT_CENTER, -1, 10, Color(0.92, 0.96, 0.88, 0.86))

	# 6. 高度自适应鎏金战棋光标（完美贴合海面/平原/丘陵/雪山顶面）
	for target_hex in [hover_hex, selected_hex]:
		if target_hex.x < 0 or target_hex.y < 0: continue
		var hpos := hex_to_pixel(target_hex.x, target_hex.y)
		var hty := _top_y_for(grid[target_hex.y][target_hex.x])
		var hverts := _hex_verts_for(hty)
		var pts := PackedVector2Array()
		for v in hverts: pts.append(hpos + v)
		pts.append(hpos + hverts[0])
		var is_sel := (target_hex == selected_hex)
		draw_polyline(pts, Color(1.0, 0.92, 0.50, 0.98) if is_sel else Color(1.0, 1.0, 1.0, 0.65), 2.8 if is_sel else 1.6)

func toggle_fog() -> void: show_geo = not show_geo
func explore_all_nearby() -> void: EventBus.toast_message.emit("HD-2D 像素六角格大舆图就绪（166×100格 · 78座名城 · 62条顺流河道）！")

func _unhandled_input(event: InputEvent) -> void:
	if not visible or camera == null: return
	if event is InputEventMouseButton:
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			var z := clampf(camera.zoom.x * 1.18, 0.35, 3.6)
			camera.zoom = Vector2(z, z)
		elif event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			var z := clampf(camera.zoom.x * 0.85, 0.35, 3.6)
			camera.zoom = Vector2(z, z)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed:
				dragging_pan = true; drag_moved = false; last_mouse = event.position
			else:
				dragging_pan = false
				if not drag_moved:
					var h := pixel_to_hex(get_global_mouse_position())
					selected_hex = h
					_report_hex_info(h)
	elif event is InputEventMouseMotion:
		hover_hex = pixel_to_hex(get_global_mouse_position())
		if dragging_pan:
			var d: Vector2 = event.position - last_mouse
			if d.length() > 3.0: drag_moved = true
			last_mouse = event.position
			camera.position -= d / camera.zoom
			camera.position.x = clampf(camera.position.x, 0.0, float(cols) * STEP_X)
			camera.position.y = clampf(camera.position.y, 0.0, float(rows) * STEP_Y)

func _report_hex_info(h: Vector2i) -> void:
	if cities_by_qr.has(h):
		var c = cities_by_qr[h]
		var fac: Dictionary = factions.get(c["faction"], {})
		EventBus.toast_message.emit("【%s】%s · %s · 特产：%s" % [c["name"], fac.get("name", ""), c["role"], c["res"]])
	elif h.y >= 0 and h.y < grid.size():
		var tid: int = grid[h.y][h.x]
		if tid < terrains.size():
			var t = terrains[tid]
			EventBus.toast_message.emit("六角格(%d,%d) 【%s】移动消耗:%d · 防御+%d%% — %s" % [h.x, h.y, t["name"], int(t["move"]), int(t["def"]), t["desc"]])
