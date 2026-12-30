class_name LivingWorld3D
extends Node3D
## 《临安风云：山河与沧溟》大地图生机动态生态系统（Godot 4 MultiMesh 极速版）
## 涵盖：草原奔马牧牛群 + 江南耕牛 + 丝路骆驼商队 + 海丝远洋福船 + 盘旋飞鸟 + 城池炊烟烽火
## 全图仅 6 个 MultiMeshInstance3D Draw Call，数百只 3D 活体生物稳定 60 FPS，按 V 键可随时开关。

var _horses_mm: MultiMesh
var _cattle_mm: MultiMesh
var _camels_mm: MultiMesh
var _ships_mm: MultiMesh
var _birds_mm: MultiMesh
var _smoke_mm: MultiMesh
var _clouds_mm: MultiMesh

var _horse_items: Array = []   # [{pos_a, pos_b, ox, oz, speed, phase, scale, is_graze_bias}]
var _cattle_items: Array = []
var _camel_items: Array = []   # [{a: Vector3, b: Vector3, dist, speed, phase, idx_in_train}]
var _ship_items: Array = []    # [{a: Vector3, b: Vector3, dist, speed, phase, scale}]
var _bird_items: Array = []    # [{center: Vector3, rx, rz, speed, phase, alt, row, side}]
var _smoke_items: Array = []   # [{origin: Vector3, phase, speed, is_beacon}]
var _cloud_items: Array = []   # [{x, y, z, sx, sz, speed}]

var _time: float = 0.0
var _rng := RandomNumberGenerator.new()

func setup(hex_grid: Array, cities: Array, routes: Array, hex_to_world_cb: Callable, computed_paths: Array = []) -> void:
	_rng.seed = 12340520
	var city_set := {}
	var by_id := {}
	for c in cities:
		var q := int(c.get("q", 0)); var r := int(c.get("r", 0))
		city_set["%d,%d" % [q, r]] = true
		by_id[str(c.get("id", ""))] = c

	var rows: int = hex_grid.size()
	var cols: int = (str(hex_grid[0]).length() if rows > 0 and typeof(hex_grid[0]) == TYPE_STRING else (int(hex_grid[0].size()) if rows > 0 else 0))

	var grass_hexes: Array = []
	var plain_hexes: Array = []
	for r in range(4, maxi(4, rows - 4)):
		var row_v = hex_grid[r]
		for q in range(4, maxi(4, cols - 4)):
			if city_set.has("%d,%d" % [q, r]): continue
			var tid := _read_tid(row_v, q)
			if tid == 4: grass_hexes.append(Vector2i(q, r))
			elif tid == 3: plain_hexes.append(Vector2i(q, r))

	# 1. 草原奔马 & 牧牛群（约 65 群） + 江南中原耕牛群（约 30 群）
	var used_centers: Array = []
	var try_spawn := func(q: int, r: int, kind: String, cnt: int) -> void:
		for u in used_centers:
			if (u.x - q) * (u.x - q) + (u.y - r) * (u.y - r) < 9: return
		used_centers.append(Vector2i(q, r))
		var p_a: Vector3 = hex_to_world_cb.call(q, r)
		# 找一个相邻同地貌格作为来回游牧点
		var p_b: Vector3 = p_a + Vector3(_rng.randf_range(-1.1, 1.1), 0.0, _rng.randf_range(-0.9, 0.9))
		for dq in [-1, 1]:
			var nq: int = q + int(dq)
			if nq > 2 and nq < cols - 2 and not city_set.has("%d,%d" % [nq, r]) and _read_tid(hex_grid[r], nq) == _read_tid(hex_grid[r], q):
				p_b = hex_to_world_cb.call(nq, r)
				break
		var herd_phase := _rng.randf() * 100.0
		var herd_spd := _rng.randf_range(0.05, 0.09) if kind == "horse" else _rng.randf_range(0.02, 0.04)
		for i in range(cnt):
			var ang := (float(i) / float(cnt)) * TAU + _rng.randf() * 0.7
			var rad := _rng.randf_range(0.22, 0.56)
			var coat := _pick_coat(kind)
			var item := {
				"a": p_a, "b": p_b, "ox": cos(ang) * rad, "oz": sin(ang) * rad,
				"speed": herd_spd, "phase": herd_phase, "m_phase": _rng.randf() * TAU,
				"scale": _rng.randf_range(0.9, 1.18), "col": coat, "graze": _rng.randf() * TAU
			}
			if kind == "horse": _horse_items.append(item)
			else: _cattle_items.append(item)

	# 优先在蒙古哈拉和林/华北/中亚草原 & 江南平原生成牧群
	for pt in [Vector2i(118,17), Vector2i(115,18), Vector2i(121,18), Vector2i(126,21), Vector2i(128,22), Vector2i(100,20), Vector2i(84,22), Vector2i(66,17)]:
		if pt.y < rows and pt.x < cols:
			try_spawn.call(pt.x, pt.y, "horse" if _rng.randf() < 0.65 else "cattle", 4)
	for _i in range(min(90, grass_hexes.size())):
		if used_centers.size() >= 65: break
		var g: Vector2i = grass_hexes[_rng.randi() % grass_hexes.size()]
		try_spawn.call(g.x, g.y, "horse" if _rng.randf() < 0.58 else "cattle", 3 + (_rng.randi() % 3))
	for pt in [Vector2i(132,33), Vector2i(133,32), Vector2i(131,30), Vector2i(129,30), Vector2i(126,30), Vector2i(118,33)]:
		if pt.y < rows and pt.x < cols and not city_set.has("%d,%d" % [pt.x, pt.y]):
			try_spawn.call(pt.x, pt.y, "buffalo", 3)
	for _i in range(min(50, plain_hexes.size())):
		if used_centers.size() >= 95: break
		var p: Vector2i = plain_hexes[_rng.randi() % plain_hexes.size()]
		try_spawn.call(p.x, p.y, "buffalo", 2 + (_rng.randi() % 2))

	# 2. 丝路骆驼商队 & 海丝远洋福船（严格沿 A* 平滑官道与海上航道运动，绝不穿陆直行）
	if not computed_paths.is_empty():
		for cp_entry in computed_paths:
			var pts: Array = cp_entry.get("pts", [])
			if pts.size() < 2:
				continue
			var meta: Dictionary = _build_polyline_meta(pts)
			var total_d: float = float(meta["total_len"])
			if total_d < 2.0:
				continue
			var is_sea: bool = bool(cp_entry.get("is_sea", false))
			if is_sea:
				var sc_ship: float = 1.15 if str(cp_entry.get("tier", "")) == "T4" else 0.90
				_ship_items.append({
					"pts": pts, "cum": meta["cum"], "dist": total_d,
					"speed": _rng.randf_range(0.65, 1.05), "phase": _rng.randf() * 2.0, "scale": sc_ship
				})
			elif total_d > 3.2:
				var c_phase: float = _rng.randf() * 2.0
				var c_spd: float = _rng.randf_range(0.32, 0.52)
				for k in range(3):
					_camel_items.append({
						"pts": pts, "cum": meta["cum"], "dist": total_d,
						"speed": c_spd, "phase": c_phase, "offset": float(k) * 0.28
					})
	else:
		for rt in routes:
			if not by_id.has(rt[0]) or not by_id.has(rt[1]): continue
			var ca = by_id[rt[0]]; var cb = by_id[rt[1]]
			var pa: Vector3 = hex_to_world_cb.call(int(ca["q"]), int(ca["r"]))
			var pb: Vector3 = hex_to_world_cb.call(int(cb["q"]), int(cb["r"]))
			var d := pa.distance_to(pb)
			if d < 2.2: continue
			var pts_fb: Array = [pa, pb]
			var meta_fb: Dictionary = _build_polyline_meta(pts_fb)
			if rt[2] == "sea":
				_ship_items.append({ "pts": pts_fb, "cum": meta_fb["cum"], "dist": d, "speed": _rng.randf_range(0.65, 1.05), "phase": _rng.randf() * 2.0, "scale": 1.15 if ca["tier"] == "T4" else 0.90 })
			elif d > 3.2:
				var c_phase := _rng.randf() * 2.0
				var c_spd := _rng.randf_range(0.32, 0.52)
				for k in range(3):
					_camel_items.append({ "pts": pts_fb, "cum": meta_fb["cum"], "dist": d, "speed": c_spd, "phase": c_phase, "offset": float(k) * 0.28 })

	# 3. 高空盘旋飞鸟（白鹤 / 漠北苍鹰 / 海鸥）
	var bird_spots := [
		[133,33,"crane"], [131,32,"crane"], [127,34,"crane"], [117,33,"crane"],
		[116,17,"eagle"], [126,23,"eagle"], [105,34,"eagle"], [80,24,"eagle"], [58,30,"eagle"],
		[136,36,"gull"],  [133,39,"gull"],  [115,61,"gull"],  [26,18,"gull"],  [42,22,"gull"]
	]
	for bs in bird_spots:
		var bc: Vector3 = hex_to_world_cb.call(int(bs[0]), int(bs[1]))
		var bkind: String = bs[2]
		var bcol := Color(0.35, 0.25, 0.16) if bkind == "eagle" else Color(0.98, 0.99, 1.0)
		var f_phase := _rng.randf() * TAU
		var f_rx := _rng.randf_range(2.2, 4.2)
		var f_rz := _rng.randf_range(1.6, 3.0)
		var f_spd := (0.24 if bkind == "eagle" else 0.36) * (1.0 if _rng.randf() < 0.5 else -1.0)
		var cnt := 2 if bkind == "eagle" else 4
		for k in range(cnt):
			_bird_items.append({
				"center": bc, "rx": f_rx, "rz": f_rz, "speed": f_spd, "phase": f_phase,
				"alt": 2.4 if bkind == "eagle" else 1.85, "row": int(ceil(float(k) / 2.0)),
				"side": 1.0 if (k % 2 == 1) else -1.0, "col": bcol
			})

	# 4. 城池炊烟 & 边关烽火狼烟
	for c in cities:
		var is_b: bool = bool(c.get("chokepoint", false)) or str(c.get("id", "")) in ["xiangyang", "diaoyucheng"]
		if str(c.get("tier", "")) == "T4" or is_b:
			var cp: Vector3 = hex_to_world_cb.call(int(c["q"]), int(c["r"]))
			for k in range(4):
				_smoke_items.append({ "origin": cp + Vector3(0.0, 0.55, 0.0), "phase": float(k) * 0.25 + _rng.randf() * 0.2, "speed": 0.38 if is_b else 0.24, "is_beacon": is_b })

	# 创建 6 个极速 MultiMeshInstance3D
	_horses_mm = _spawn_multimesh(_build_horse_mesh(), _horse_items.size(), false)
	for i in range(_horse_items.size()): _horses_mm.set_instance_color(i, _horse_items[i]["col"])

	_cattle_mm = _spawn_multimesh(_build_cattle_mesh(), _cattle_items.size(), false)
	for i in range(_cattle_items.size()): _cattle_mm.set_instance_color(i, _cattle_items[i]["col"])

	_camels_mm = _spawn_multimesh(_build_camel_mesh(), _camel_items.size(), false)
	for i in range(_camel_items.size()): _camels_mm.set_instance_color(i, Color(0.84, 0.68, 0.42))

	_ships_mm  = _spawn_multimesh(_build_ship_mesh(), _ship_items.size(), false)
	for i in range(_ship_items.size()): _ships_mm.set_instance_color(i, Color.WHITE)

	_birds_mm  = _spawn_multimesh(_build_bird_mesh(), _bird_items.size(), false)
	for i in range(_bird_items.size()): _birds_mm.set_instance_color(i, _bird_items[i]["col"])

	_smoke_mm  = _spawn_multimesh(_build_smoke_mesh(), _smoke_items.size(), true)
	for i in range(_smoke_items.size()):
		var sm = _smoke_items[i]
		_smoke_mm.set_instance_color(i, Color(0.28, 0.26, 0.28, 0.42) if sm["is_beacon"] else Color(0.95, 0.93, 0.88, 0.32))

	# Phase 3：《千里江山图》22 朵高空水墨绢白云带（1 Draw Call 缓缓东飘）
	_cloud_items.clear()
	for ci in 22:
		_cloud_items.append({
			"x": _rng.randf_range(-110.0, 110.0),
			"y": _rng.randf_range(8.5, 13.5),
			"z": _rng.randf_range(-62.0, 62.0),
			"sx": _rng.randf_range(5.5, 12.5),
			"sz": _rng.randf_range(1.8, 3.6),
			"speed": _rng.randf_range(0.45, 1.05),
		})
	_clouds_mm = _spawn_multimesh(_build_smoke_mesh(), _cloud_items.size(), true)
	for i in range(_cloud_items.size()):
		_clouds_mm.set_instance_color(i, Color(0.98, 0.95, 0.88, 0.24))

func _read_tid(row_v, q: int) -> int:
	if typeof(row_v) == TYPE_STRING:
		return row_v.substr(q, 1).hex_to_int()
	return int(row_v[q])

func _pick_coat(kind: String) -> Color:
	var r := _rng.randf()
	if kind == "horse":
		if r < 0.35: return Color(0.56, 0.34, 0.18)
		if r < 0.65: return Color(0.36, 0.21, 0.12)
		if r < 0.86: return Color(0.92, 0.89, 0.82)
		return Color(0.22, 0.19, 0.18)
	if kind == "cattle":
		if r < 0.5: return Color(0.28, 0.25, 0.23)
		if r < 0.8: return Color(0.88, 0.84, 0.76)
		return Color(0.54, 0.36, 0.24)
	return Color(0.32, 0.34, 0.38) # 江南水牛

func _spawn_multimesh(mesh: Mesh, count: int, is_smoke: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = mesh
	mm.instance_count = count
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	if is_smoke:
		mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	else:
		mat.roughness = 0.72
		mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	mmi.material_override = mat
	add_child(mmi)
	return mm

func _add_st_box(st: SurfaceTool, c: Vector3, sz: Vector3, col: Color) -> void:
	var hx := sz.x * 0.5; var hy := sz.y * 0.5; var hz := sz.z * 0.5
	var v000 := c + Vector3(-hx,-hy,-hz); var v100 := c + Vector3( hx,-hy,-hz)
	var v110 := c + Vector3( hx, hy,-hz); var v010 := c + Vector3(-hx, hy,-hz)
	var v001 := c + Vector3(-hx,-hy, hz); var v101 := c + Vector3( hx,-hy, hz)
	var v111 := c + Vector3( hx, hy, hz); var v011 := c + Vector3(-hx, hy, hz)
	var q := func(a: Vector3, b: Vector3, d: Vector3, e: Vector3, n: Vector3) -> void:
		st.set_normal(n); st.set_color(col)
		st.add_vertex(a); st.add_vertex(d); st.add_vertex(b)
		st.add_vertex(a); st.add_vertex(e); st.add_vertex(d)
	q.call(v001, v101, v111, v011, Vector3(0,0,1))
	q.call(v100, v000, v010, v110, Vector3(0,0,-1))
	q.call(v101, v100, v110, v111, Vector3(1,0,0))
	q.call(v000, v001, v011, v010, Vector3(-1,0,0))
	q.call(v011, v111, v110, v010, Vector3(0,1,0))

func _build_horse_mesh() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_st_box(st, Vector3(0, 0.08, 0), Vector3(0.16, 0.065, 0.06), Color.WHITE)
	_add_st_box(st, Vector3(0.09, 0.13, 0), Vector3(0.065, 0.06, 0.045), Color.WHITE)
	_add_st_box(st, Vector3(-0.09, 0.075, 0), Vector3(0.04, 0.055, 0.025), Color(0.35, 0.28, 0.24))
	_add_st_box(st, Vector3(0.05, 0.035, 0), Vector3(0.03, 0.07, 0.055), Color(0.75, 0.75, 0.75))
	_add_st_box(st, Vector3(-0.05, 0.035, 0), Vector3(0.03, 0.07, 0.055), Color(0.75, 0.75, 0.75))
	return st.commit()

func _build_cattle_mesh() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_st_box(st, Vector3(0, 0.075, 0), Vector3(0.15, 0.075, 0.08), Color.WHITE)
	_add_st_box(st, Vector3(0.085, 0.095, 0), Vector3(0.06, 0.055, 0.06), Color.WHITE)
	_add_st_box(st, Vector3(0.10, 0.13, 0), Vector3(0.02, 0.022, 0.095), Color(0.95, 0.90, 0.78))
	_add_st_box(st, Vector3(0.045, 0.03, 0), Vector3(0.035, 0.06, 0.07), Color(0.72, 0.72, 0.72))
	_add_st_box(st, Vector3(-0.045, 0.03, 0), Vector3(0.035, 0.06, 0.07), Color(0.72, 0.72, 0.72))
	return st.commit()

func _build_camel_mesh() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_st_box(st, Vector3(0, 0.085, 0), Vector3(0.16, 0.07, 0.065), Color.WHITE)
	_add_st_box(st, Vector3(0, 0.135, 0), Vector3(0.08, 0.055, 0.095), Color(0.86, 0.24, 0.20))
	_add_st_box(st, Vector3(0.095, 0.135, 0), Vector3(0.055, 0.075, 0.045), Color.WHITE)
	_add_st_box(st, Vector3(0, 0.038, 0), Vector3(0.11, 0.075, 0.055), Color(0.72, 0.65, 0.55))
	return st.commit()

func _build_ship_mesh() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_st_box(st, Vector3(0, 0.05, 0), Vector3(0.36, 0.08, 0.14), Color(0.54, 0.36, 0.20))
	_add_st_box(st, Vector3(0, 0.095, 0), Vector3(0.37, 0.02, 0.145), Color(0.95, 0.78, 0.28))
	_add_st_box(st, Vector3(-0.11, 0.13, 0), Vector3(0.10, 0.07, 0.12), Color(0.78, 0.22, 0.18))
	_add_st_box(st, Vector3(0.02, 0.24, 0), Vector3(0.03, 0.22, 0.21), Color(0.97, 0.94, 0.84))
	_add_st_box(st, Vector3(0.13, 0.19, 0), Vector3(0.025, 0.16, 0.15), Color(0.97, 0.94, 0.84))
	# Phase 3: 船尾白色 V 字泡沫航迹
	_add_st_box(st, Vector3(-0.28, 0.014,  0.07), Vector3(0.28, 0.012, 0.035), Color(0.88, 0.96, 0.98))
	_add_st_box(st, Vector3(-0.28, 0.014, -0.07), Vector3(0.28, 0.012, 0.035), Color(0.88, 0.96, 0.98))
	_add_st_box(st, Vector3(-0.44, 0.010,  0.12), Vector3(0.18, 0.008, 0.026), Color(0.76, 0.90, 0.94))
	_add_st_box(st, Vector3(-0.44, 0.010, -0.12), Vector3(0.18, 0.008, 0.026), Color(0.76, 0.90, 0.94))
	return st.commit()

func _build_bird_mesh() -> ArrayMesh:
	var st := SurfaceTool.new(); st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_st_box(st, Vector3(0, 0, 0), Vector3(0.14, 0.025, 0.04), Color.WHITE)
	_add_st_box(st, Vector3(-0.01, 0.02,  0.10), Vector3(0.06, 0.014, 0.16), Color.WHITE)
	_add_st_box(st, Vector3(-0.01, 0.02, -0.10), Vector3(0.06, 0.014, 0.16), Color.WHITE)
	return st.commit()

func _build_smoke_mesh() -> Mesh:
	var sp := SphereMesh.new()
	sp.radius = 0.09
	sp.height = 0.18
	sp.radial_segments = 8
	sp.rings = 4
	return sp

func _build_polyline_meta(pts: Array) -> Dictionary:
	var cum: Array[float] = [0.0]
	var total: float = 0.0
	for i: int in range(1, pts.size()):
		var p0: Vector3 = pts[i - 1]
		var p1: Vector3 = pts[i]
		total += p0.distance_to(p1)
		cum.append(total)
	return {"cum": cum, "total_len": total}

func _sample_polyline(pts: Array, cum: Array, total_len: float, dist_along: float) -> Dictionary:
	var target: float = clampf(dist_along, 0.0, total_len)
	var n: int = pts.size()
	if n < 2:
		return {"pos": Vector3.ZERO, "dir": Vector3.RIGHT}
	for i: int in range(n - 1):
		var d0: float = float(cum[i])
		var d1: float = float(cum[i + 1])
		if target <= d1 or i == n - 2:
			var seg_len: float = maxf(0.0001, d1 - d0)
			var frac: float = clampf((target - d0) / seg_len, 0.0, 1.0)
			var p0: Vector3 = pts[i]
			var p1: Vector3 = pts[i + 1]
			var dv: Vector3 = p1 - p0
			if dv.length_squared() < 1e-6:
				dv = Vector3.RIGHT
			return {"pos": p0.lerp(p1, frac), "dir": dv}
	var last_p: Vector3 = pts[n - 1]
	return {"pos": last_p, "dir": Vector3.RIGHT}

func _process(delta: float) -> void:
	if not visible: return
	_time += delta

	# 更新奔马与牧牛步态与游牧路线
	_update_herd_mm(_horses_mm, _horse_items, true)
	_update_herd_mm(_cattle_mm, _cattle_items, false)

	# 更新丝路骆驼商队（沿弯曲官道行进）
	if _camels_mm:
		for i in range(_camel_items.size()):
			var it: Dictionary = _camel_items[i]
			var dist_tot: float = maxf(1.0, float(it["dist"]))
			var cyc: float = fposmod(_time * float(it["speed"]) / dist_tot + float(it["phase"]) - float(it["offset"]) / dist_tot, 2.0)
			var f: float = cyc if cyc <= 1.0 else (2.0 - cyc)
			var dir_sign: float = 1.0 if cyc <= 1.0 else -1.0
			var sample: Dictionary = _sample_polyline(it["pts"], it["cum"], dist_tot, f * dist_tot)
			var pos: Vector3 = sample["pos"]
			pos.y += absf(sin(_time * 6.0 + float(i))) * 0.025
			var dv: Vector3 = (sample["dir"] as Vector3) * dir_sign
			var yaw: float = atan2(-dv.z, dv.x)
			_camels_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw), pos))

	# 更新海丝远洋福船（严格沿海上航道蜿蜒航行，含波浪轻摇）
	if _ships_mm:
		for i in range(_ship_items.size()):
			var sp: Dictionary = _ship_items[i]
			var dist_tot: float = maxf(1.0, float(sp["dist"]))
			var cyc: float = fposmod(_time * float(sp["speed"]) / dist_tot + float(sp["phase"]), 2.0)
			var f: float = cyc if cyc <= 1.0 else (2.0 - cyc)
			var dir_sign: float = 1.0 if cyc <= 1.0 else -1.0
			var sample: Dictionary = _sample_polyline(sp["pts"], sp["cum"], dist_tot, f * dist_tot)
			var pos: Vector3 = sample["pos"]
			pos.y += sin(_time * 3.0 + float(i) * 1.7) * 0.03
			var dv: Vector3 = (sample["dir"] as Vector3) * dir_sign
			var yaw: float = atan2(-dv.z, dv.x)
			var sc: float = float(sp["scale"])
			_ships_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(sc, sc, sc)), pos))

	# 更新高空盘旋飞鸟（V 编队 + 上下振翅律动）
	if _birds_mm:
		for i in range(_bird_items.size()):
			var bd = _bird_items[i]
			var t := _time * float(bd["speed"]) + float(bd["phase"])
			var cx: float = bd["center"].x + cos(t) * float(bd["rx"])
			var cz: float = bd["center"].z + sin(t) * float(bd["rz"])
			var vx := -sin(t) * float(bd["rx"]) * float(bd["speed"])
			var vz :=  cos(t) * float(bd["rz"]) * float(bd["speed"])
			var yaw := atan2(-vz, vx)
			var fwd := Vector3(vx, 0.0, vz).normalized()
			var right := Vector3(-fwd.z, 0.0, fwd.x)
			var pos := Vector3(cx, float(bd["alt"]) + sin(_time * 7.5 + float(i)) * 0.08, cz) - fwd * float(bd["row"]) * 0.35 + right * float(bd["side"]) * float(bd["row"]) * 0.26
			var bank := sin(_time * 7.5 + float(i)) * 0.25
			_birds_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, bank), pos))

	# 更新城池袅袅炊烟与边关烽火
	if _smoke_mm:
		for i in range(_smoke_items.size()):
			var sm = _smoke_items[i]
			var f := fposmod(_time * float(sm["speed"]) + float(sm["phase"]), 1.0)
			var pos: Vector3 = sm["origin"] + Vector3(f * 0.55 + sin(_time * 1.8 + float(i)) * 0.14, f * (1.35 if sm["is_beacon"] else 0.95), -f * 0.22)
			var sc := (0.45 + f * 1.25) * sin(f * PI)
			_smoke_mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(sc, sc, sc)), pos))

	# 更新高空水墨绢白云带（缓缓东飘）
	if _clouds_mm:
		for i in range(_cloud_items.size()):
			var cl: Dictionary = _cloud_items[i]
			var cx: float = fposmod(float(cl["x"]) + _time * float(cl["speed"]) + 120.0, 240.0) - 120.0
			var pos := Vector3(cx, float(cl["y"]) + sin(_time * 0.35 + float(i)) * 0.28, float(cl["z"]))
			_clouds_mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3(float(cl["sx"]), 0.38, float(cl["sz"]))), pos))

func _update_herd_mm(mm: MultiMesh, items: Array, is_horse: bool) -> void:
	if mm == null: return
	for i in range(items.size()):
		var it = items[i]
		var ph := _time * float(it["speed"]) + float(it["phase"])
		var grazing := sin(ph * 1.35) < -0.25
		var cyc := fposmod(ph * 0.42, 2.0)
		var f := cyc if cyc <= 1.0 else (2.0 - cyc)
		var dir := 1.0 if cyc <= 1.0 else -1.0
		var base_p: Vector3 = it["a"].lerp(it["b"], f)
		var pos := base_p + Vector3(
			float(it["ox"]) + sin(_time * 0.45 + float(it["m_phase"])) * 0.10,
			0.0 if grazing else absf(sin(_time * (10.0 if is_horse else 6.0) + float(it["m_phase"]))) * 0.032,
			float(it["oz"]) + cos(_time * 0.40 + float(it["m_phase"])) * 0.08
		)
		var dv: Vector3 = (it["b"] - it["a"]) * dir
		var yaw := float(it["graze"]) if grazing else atan2(-dv.z, dv.x)
		var pitch := -0.24 if grazing else 0.0
		var sc: float = it["scale"]
		mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.FORWARD, pitch).scaled(Vector3(sc, sc, sc)), pos))
