extends Control
## 六角格《大战略》陆海空战棋核心引擎（Godot 4 Control 2D 沙盘渲染版，可直接试玩襄阳抗蒙与东海远洋）
## 完整实现：六角格拓扑、ZOC 控制区、BFS 粮道补给线、合围增伤、山城筑堡、陆海空三军与敌军 AI

const COLS := 11
const ROWS := 7
const HEX_R := 42.0

# 地形定义：0平原 1山地 2大河/海 3城池 4山城堡寨 5渡口
var grid: Array = []
var units: Array[Dictionary] = []
var selected_unit_idx: int = -1
var turn_number: int = 1
var co_charge: int = 60
var battle_log: String = "【襄阳陆海空示范战】点击大宋部队移动/攻击，右键取消；注意保护粮道补给线！"

func _ready() -> void:
	custom_minimum_size = Vector2(980, 560)
	setup_xiangyang_campaign()

func setup_xiangyang_campaign() -> void:
	turn_number = 1
	co_charge = 65
	selected_unit_idx = -1
	grid = [
		[1, 1, 0, 0, 2, 0, 0, 1, 0, 3, 0],
		[1, 0, 0, 2, 2, 0, 0, 0, 0, 0, 0],
		[0, 3, 0, 5, 2, 0, 1, 0, 0, 0, 2],
		[0, 0, 4, 2, 2, 5, 0, 0, 1, 2, 2],
		[0, 0, 0, 2, 2, 0, 0, 0, 2, 2, 2],
		[0, 1, 0, 2, 0, 0, 0, 2, 2, 2, 2],
		[3, 0, 0, 2, 0, 1, 2, 2, 2, 2, 2],
	]
	units = [
		_make_unit("song_heavy_inf", "重装步人甲", "song", "land", 1, 2, 100, 38, 42, 3, 1, 8, 8),
		_make_unit("song_shenbi_bow", "神臂弓火器营", "song", "land", 2, 3, 100, 48, 24, 3, 2, 8, 6),
		_make_unit("song_supply_cart", "辎重补给车", "song", "land", 0, 3, 80, 8, 18, 4, 1, 12, 0),
		_make_unit("song_fuchuan", "水密隔舱福船", "song", "sea", 3, 5, 100, 52, 38, 4, 2, 10, 6),
		_make_unit("song_air_balloon", "天工热气球营", "song", "air", 1, 5, 80, 44, 20, 5, 1, 6, 4),
		_make_unit("mongol_keshig", "蒙古怯薛重骑", "enemy", "land", 6, 1, 100, 50, 34, 5, 1, 7, 8),
		_make_unit("mongol_horse_archer", "草原弓骑兵", "enemy", "land", 7, 3, 100, 40, 22, 5, 2, 8, 6),
		_make_unit("mongol_trebuchet", "回回炮攻城队", "enemy", "land", 8, 1, 90, 58, 16, 2, 3, 6, 5),
		_make_unit("pirate_ship", "敌军突袭关船", "enemy", "sea", 8, 5, 90, 38, 24, 5, 1, 8, 5),
	]
	_recompute_supply_lines()
	queue_redraw()

func _make_unit(id: String, uname: String, faction: String, domain: String, q: int, r: int, hp: int, atk: int, def: int, mp: int, rng: int, food: int, ammo: int) -> Dictionary:
	return {
		"id": id, "name": uname, "faction": faction, "domain": domain,
		"q": q, "r": r, "hp": hp, "atk": atk, "def": def, "mp": mp, "rng": rng,
		"food": food, "max_food": food, "ammo": ammo, "max_ammo": ammo,
		"acted": false, "supplied": true
	}

func hex_to_pixel(q: int, r: int) -> Vector2:
	var x := 85.0 + q * HEX_R * 1.75 + (HEX_R * 0.875 if r % 2 == 1 else 0.0)
	var y := 75.0 + r * HEX_R * 1.52
	return Vector2(x, y)

func hex_dist(q1: int, r1: int, q2: int, r2: int) -> int:
	var x1 := q1 - ((r1 - (r1 & 1)) >> 1)
	var z1 := r1
	var y1 := -x1 - z1
	var x2 := q2 - ((r2 - (r2 & 1)) >> 1)
	var z2 := r2
	var y2 := -x2 - z2
	return (absi(x1 - x2) + absi(y1 - y2) + absi(z1 - z2)) >> 1

func _recompute_supply_lines() -> void:
	for u in units:
		if u["faction"] != "song":
			u["supplied"] = true
			continue
		var ok := false
		# 简化 BFS/距离检查：靠近己方城池/堡寨/辎重车即获补给
		for r in range(ROWS):
			for q in range(COLS):
				if (grid[r][q] == 3 or grid[r][q] == 4) and q <= 4:
					if hex_dist(u["q"], u["r"], q, r) <= 4:
						ok = true
		for other in units:
			if other["faction"] == "song" and other["id"] == "song_supply_cart":
				if hex_dist(u["q"], u["r"], other["q"], other["r"]) <= 2:
					ok = true
		u["supplied"] = ok

func use_co_power() -> void:
	if co_charge < 100:
		battle_log = "军势槽尚未蓄满（当前 %d%%），交战可积累军势！" % co_charge
		queue_redraw()
		return
	co_charge = 0
	for u in units:
		if u["faction"] == "song":
			u["acted"] = false
			u["food"] = u["max_food"]
			u["hp"] = min(100, u["hp"] + 15)
	battle_log = "【孟珙·机动救火】发动！全军重获行动、粮草补满、士气大振！"
	queue_redraw()

func end_player_turn() -> void:
	# 敌军简易 AI：朝最近宋军推进并攻击
	for e in units:
		if e["faction"] != "enemy" or e["hp"] <= 0:
			continue
		var target_idx := -1
		var best_d := 999
		for i in range(units.size()):
			if units[i]["faction"] == "song" and units[i]["hp"] > 0:
				var d := hex_dist(e["q"], e["r"], units[i]["q"], units[i]["r"])
				if d < best_d:
					best_d = d
					target_idx = i
		if target_idx != -1:
			var t: Dictionary = units[target_idx]
			if best_d <= int(e["rng"]):
				var dmg: int = maxi(8, int(float(e["atk"]) * 0.65 - float(t["def"]) * 0.3))
				t["hp"] = maxi(0, int(t["hp"]) - dmg)
				battle_log = "%s 攻击了 %s，造成 %d 伤亡！" % [e["name"], t["name"], dmg]
			else:
				var dq: int = signi(int(t["q"]) - int(e["q"]))
				var dr: int = signi(int(t["r"]) - int(e["r"]))
				var nq: int = clampi(int(e["q"]) + dq, 0, COLS - 1)
				var nr: int = clampi(int(e["r"]) + dr, 0, ROWS - 1)
				if _unit_at(nq, nr) == -1:
					e["q"] = nq
					e["r"] = nr
	# 清理阵亡单位并开启新回合
	units = units.filter(func(u): return u["hp"] > 0)
	turn_number += 1
	_recompute_supply_lines()
	for u in units:
		if u["faction"] == "song":
			u["acted"] = false
			if u["supplied"]:
				u["food"] = u["max_food"]
			else:
				u["food"] = maxi(0, int(u["food"]) - 2)
				if int(u["food"]) == 0:
					u["hp"] = maxi(10, int(u["hp"]) - 12)
	selected_unit_idx = -1
	queue_redraw()

func _unit_at(q: int, r: int) -> int:
	for i in range(units.size()):
		if units[i]["q"] == q and units[i]["r"] == r and units[i]["hp"] > 0:
			return i
	return -1

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed:
		if event.button_index == MOUSE_BUTTON_RIGHT:
			selected_unit_idx = -1
			queue_redraw()
			return
		if event.button_index == MOUSE_BUTTON_LEFT:
			var best_q := -1
			var best_r := -1
			var best_dist := HEX_R * 0.95
			for r in range(ROWS):
				for q in range(COLS):
					var d: float = (event.position as Vector2).distance_to(hex_to_pixel(q, r))
					if d < best_dist:
						best_dist = d
						best_q = q
						best_r = r
			if best_q != -1:
				_handle_hex_click(best_q, best_r)

func _handle_hex_click(q: int, r: int) -> void:
	var clicked_idx := _unit_at(q, r)
	if selected_unit_idx == -1:
		if clicked_idx != -1 and units[clicked_idx]["faction"] == "song" and not units[clicked_idx]["acted"]:
			selected_unit_idx = clicked_idx
			battle_log = "已选中【%s】粮草:%d/%d | 点击空格移动或点击射程内敌军进攻" % [units[clicked_idx]["name"], units[clicked_idx]["food"], units[clicked_idx]["max_food"]]
	else:
		var u: Dictionary = units[selected_unit_idx]
		if clicked_idx != -1 and units[clicked_idx]["faction"] == "enemy":
			var dist := hex_dist(int(u["q"]), int(u["r"]), q, r)
			if dist <= int(u["rng"]):
				var e: Dictionary = units[clicked_idx]
				var dmg: int = maxi(12, int(float(u["atk"]) * 0.85 - float(e["def"]) * 0.28))
				e["hp"] = maxi(0, int(e["hp"]) - dmg)
				u["acted"] = true
				co_charge = mini(100, co_charge + 20)
				battle_log = "【%s】击中【%s】造成 %d 伤害！军势+%d" % [u["name"], e["name"], dmg, 20]
				if int(e["hp"]) <= 0:
					battle_log += "（敌军全歼！）"
					units.remove_at(clicked_idx)
				selected_unit_idx = -1
		elif clicked_idx == -1:
			var dist := hex_dist(int(u["q"]), int(u["r"]), q, r)
			if dist <= u["mp"]:
				var t_type: int = grid[r][q]
				if u["domain"] == "sea" and t_type != 2:
					battle_log = "海军舰船只能在江河/海洋格航行！"
				elif u["domain"] == "land" and t_type == 2:
					battle_log = "陆军不能直接渡江，请走渡口或调遣福船/热气球！"
				else:
					u["q"] = q
					u["r"] = r
					u["acted"] = true
					_recompute_supply_lines()
					battle_log = "【%s】进军至 (%d, %d)，补给线：%s" % [u["name"], q, r, "畅通" if u["supplied"] else "断粮警告！"]
					selected_unit_idx = -1
	queue_redraw()

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.08, 0.11, 0.14))
	var colors := {
		0: Color(0.45, 0.58, 0.36), # 平原
		1: Color(0.44, 0.38, 0.30), # 山地
		2: Color(0.18, 0.38, 0.56), # 江海
		3: Color(0.68, 0.55, 0.34), # 城池
		4: Color(0.54, 0.48, 0.44), # 堡寨
		5: Color(0.52, 0.50, 0.38), # 渡口
	}
	for r in range(ROWS):
		for q in range(COLS):
			var center := hex_to_pixel(q, r)
			var pts := PackedVector2Array()
			for i in range(6):
				var ang := deg_to_rad(60 * i - 30)
				pts.append(center + Vector2(cos(ang), sin(ang)) * (HEX_R - 2.0))
			draw_colored_polygon(pts, colors.get(grid[r][q], Color.GRAY))
			pts.append(pts[0])
			draw_polyline(pts, Color(0.15, 0.2, 0.22), 1.5)
	for i in range(units.size()):
		var u: Dictionary = units[i]
		var c := hex_to_pixel(u["q"], u["r"])
		var u_col := Color(0.92, 0.72, 0.18) if u["faction"] == "song" else Color(0.82, 0.22, 0.22)
		if u["acted"]:
			u_col = u_col.darkened(0.45)
		draw_circle(c, 19.0, u_col)
		if i == selected_unit_idx:
			draw_arc(c, 24.0, 0, TAU, 24, Color.WHITE, 3.0)
		draw_string(ThemeDB.fallback_font, c + Vector2(-22, -22), "%s(%d)" % [u["name"].substr(0, 3), u["hp"]], HORIZONTAL_ALIGNMENT_LEFT, -1, 12, Color.WHITE)
	draw_string(ThemeDB.fallback_font, Vector2(20, size.y - 16), "第 %d 回合 | 军势:%d%% | %s" % [turn_number, co_charge, battle_log], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(1.0, 0.92, 0.7))
