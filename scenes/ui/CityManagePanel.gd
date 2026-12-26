extends PanelContainer
## 模块 A3 & A4：世界大地图城池征兵、特产检视与多国外交面板

var city_data: Dictionary = {}
var world_map_ref: Node = null
var header_lbl: Label
var info_lbl: Label
var content_box: VBoxContainer

func _ready() -> void:
	position = Vector2(210, 90)
	size = Vector2(860, 520)
	visible = false

	var root := VBoxContainer.new()
	add_child(root)

	var top := HBoxContainer.new()
	header_lbl = Label.new()
	header_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(header_lbl)
	var close_btn := Button.new()
	close_btn.text = "关闭 [ESC]"
	close_btn.pressed.connect(func(): visible = false)
	top.add_child(close_btn)
	root.add_child(top)

	info_lbl = Label.new()
	info_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	root.add_child(info_lbl)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_box = VBoxContainer.new()
	content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(content_box)
	root.add_child(scroll)

func open_for_city(c: Dictionary, map_ref: Node) -> void:
	city_data = c
	world_map_ref = map_ref
	visible = true
	refresh()

func refresh() -> void:
	if city_data.is_empty():
		return
	var cid := str(city_data.get("id", ""))
	var cname := str(city_data.get("name", cid))
	var city_owner := str(city_data.get("owner", "song"))
	var good_info: Dictionary = GameState.game_data.get("city_goods", {}).get(cid, {"good": "地方丝茶粮盐", "value": 45})
	header_lbl.text = "🏯 城池总览：【%s】 | 归属：%s | 城防：%d/%d" % [
		cname, "大宋" if city_owner == "song" else city_owner, int(city_data.get("hp", 100)), int(city_data.get("max_hp", 100))
	]
	info_lbl.text = "特产：%s（商贸值 %d） | 实银：%d 铁:%d 煤:%d 木:%d 马:%d" % [
		str(good_info["good"]), int(good_info["value"]),
		GameState.silver, int(GameState.resources["iron"]), int(GameState.resources["coal"]),
		int(GameState.resources["timber"]), int(GameState.resources["horses"])
	]

	for ch in content_box.get_children():
		ch.queue_free()

	if city_owner == "song":
		var sub := Label.new()
		sub.text = "⚔️ 城池征兵（招募后直接生成 3D 精雕军团部署于本城或邻近水域）："
		content_box.add_child(sub)
		var units_tbl: Dictionary = GameState.game_data.get("units", {})
		for uid in units_tbl:
			var u: Dictionary = units_tbl[uid]
			if str(u.get("faction", "")) != "song":
				continue
			var row := HBoxContainer.new()
			var req := str(u.get("req_tech", ""))
			var ok_tech := GameState.has_tech(req)
			var dom := str(u.get("domain", "land"))
			var icon := "⚓" if dom == "sea" else ("🎈" if dom == "air" else "⚔️")
			var lbl := Label.new()
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.text = "%s %s [攻%d 防%d 移%d 射%d] — 银%d 铁%d 煤%d 木%d 马%d" % [
				icon, str(u["name"]), int(u["atk"]), int(u["def"]), int(u["mp"]), int(u["rng"]),
				int(u.get("cost_silver", 150)), int(u.get("cost_iron", 0)), int(u.get("cost_coal", 0)),
				int(u.get("cost_timber", 0)), int(u.get("cost_horses", 0))
			]
			row.add_child(lbl)
			var btn := Button.new()
			btn.custom_minimum_size = Vector2(130, 30)
			if not ok_tech:
				btn.text = "需研发科技"
				btn.disabled = true
			else:
				btn.text = "立即招募"
				btn.pressed.connect(func():
					if world_map_ref and world_map_ref.recruit_unit_at_city(cid, uid):
						refresh()
				)
			row.add_child(btn)
			content_box.add_child(row)
	else:
		var rel := str(GameState.diplomacy.get(city_owner, "neutral"))
		var rel_names := {"war": "⚔️ 交战中", "neutral": "🤝 中立", "peace": "🕊️ 和平互市", "alliance": "🛡️ 军事同盟", "tribute": "👑 藩属朝贡"}
		var dip_lbl := Label.new()
		dip_lbl.text = "🌍 外交关系（势力 %s）：当前状态【%s】" % [city_owner, str(rel_names.get(rel, rel))]
		content_box.add_child(dip_lbl)

		var row := HBoxContainer.new()
		var b_war := Button.new()
		b_war.text = "⚔️ 正式宣战"
		b_war.pressed.connect(func():
			GameState.diplomacy[city_owner] = "war"
			EventBus.sound_requested.emit("drum")
			EventBus.toast_message.emit("⚔️ 大宋已向【%s】正式宣战！大军可发起进攻与攻城！" % city_owner)
			refresh()
		)
		row.add_child(b_war)

		var b_peace := Button.new()
		b_peace.text = "🕊️ 遣使议和 (-150银)"
		b_peace.pressed.connect(func():
			if GameState.silver < 150:
				EventBus.toast_message.emit("实银不足 150 贯！")
				return
			GameState.silver -= 150
			GameState.diplomacy[city_owner] = "peace"
			EventBus.toast_message.emit("🕊️ 已与【%s】缔结和约，重启商路！" % city_owner)
			refresh()
		)
		row.add_child(b_peace)

		var b_ally := Button.new()
		b_ally.text = "🛡️ 结为同盟 (-260银)"
		b_ally.pressed.connect(func():
			if GameState.silver < 260:
				EventBus.toast_message.emit("实银不足 260 贯！")
				return
			GameState.silver -= 260
			GameState.diplomacy[city_owner] = "alliance"
			EventBus.toast_message.emit("🛡️ 已与【%s】结为远洋同盟！" % city_owner)
			refresh()
		)
		row.add_child(b_ally)

		var b_trib := Button.new()
		b_trib.text = "👑 诏令纳贡（需威望≥70）"
		b_trib.pressed.connect(func():
			if int(GameState.stats["prestige"]) < 70:
				EventBus.toast_message.emit("大宋威望不足 70（当前 %d），不足以令其称臣纳贡！" % int(GameState.stats["prestige"]))
				return
			GameState.diplomacy[city_owner] = "tribute"
			EventBus.sound_requested.emit("fanfare")
			EventBus.toast_message.emit("👑 【%s】遣使奉表称臣，岁岁纳贡！" % city_owner)
			refresh()
		)
		row.add_child(b_trib)
		content_box.add_child(row)
