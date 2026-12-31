extends PanelContainer
## 《临安风云：山河与沧溟》世界大地图城池征兵、特产检视与多国外交面板（极简图标化宋风 UI）

var city_data: Dictionary = {}
var world_map_ref: Node = null

var _seal_lbl: Label
var _title_lbl: Label
var _owner_pill: PanelContainer
var _owner_pill_lbl: Label
var _hp_bar: ProgressBar
var _hp_lbl: Label
var _good_lbl: Label
var _res_lbls: Dictionary = {}
var _extra_res_lbl: Label
var content_box: VBoxContainer

func _ready() -> void:
	position = Vector2(190, 82)
	size = Vector2(900, 540)
	visible = false
	add_theme_stylebox_override("panel", SongTheme.make_lacquer_panel(0.96))

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 8)
	add_child(root)

	# 1. 顶部眉栏：朱印 + 城名 + 归属铭牌 + 城防进度条 + 关闭钮
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 10)
	var seal := SongTheme.make_seal_badge("州府总览")
	_seal_lbl = seal.get_child(0) as Label
	top.add_child(seal)

	_title_lbl = Label.new()
	_title_lbl.add_theme_font_size_override("font_size", 20)
	_title_lbl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	top.add_child(_title_lbl)

	_owner_pill = SongTheme.make_tag_pill("大宋", Color(0.48, 0.12, 0.11, 0.95), SongTheme.COL_GOLD_BRIGHT)
	_owner_pill_lbl = _owner_pill.get_child(0) as Label
	top.add_child(_owner_pill)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(spacer)

	var hp_wrap := HBoxContainer.new()
	hp_wrap.add_theme_constant_override("separation", 6)
	hp_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	var def_cap := Label.new()
	def_cap.text = "城防"
	def_cap.add_theme_font_size_override("font_size", 12)
	def_cap.add_theme_color_override("font_color", SongTheme.COL_TEXT_SUB)
	hp_wrap.add_child(def_cap)

	_hp_bar = ProgressBar.new()
	_hp_bar.custom_minimum_size = Vector2(110, 14)
	_hp_bar.show_percentage = false
	var hp_bg := StyleBoxFlat.new()
	hp_bg.bg_color = Color(0.14, 0.14, 0.18, 0.95)
	hp_bg.corner_radius_top_left = 4; hp_bg.corner_radius_top_right = 4
	hp_bg.corner_radius_bottom_left = 4; hp_bg.corner_radius_bottom_right = 4
	var hp_fl := StyleBoxFlat.new()
	hp_fl.bg_color = Color(0.84, 0.64, 0.24, 1.0)
	hp_fl.corner_radius_top_left = 4; hp_fl.corner_radius_top_right = 4
	hp_fl.corner_radius_bottom_left = 4; hp_fl.corner_radius_bottom_right = 4
	_hp_bar.add_theme_stylebox_override("background", hp_bg)
	_hp_bar.add_theme_stylebox_override("fill", hp_fl)
	hp_wrap.add_child(_hp_bar)

	_hp_lbl = Label.new()
	_hp_lbl.add_theme_font_size_override("font_size", 13)
	_hp_lbl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	hp_wrap.add_child(_hp_lbl)
	top.add_child(hp_wrap)

	var close_btn := Button.new()
	close_btn.text = "关闭 [ESC]"
	close_btn.custom_minimum_size = Vector2(92, 30)
	SongTheme.style_button(close_btn, "ink")
	close_btn.pressed.connect(func(): visible = false)
	top.add_child(close_btn)
	root.add_child(top)

	# 2. 特产与国库军工资源图标芯片栏
	var res_panel := PanelContainer.new()
	res_panel.add_theme_stylebox_override("panel", SongTheme.make_panel_style(Color(0.10, 0.11, 0.15, 0.88), Color(0.62, 0.48, 0.24, 0.72), 1, 6, 10, 5))
	var res_row := HBoxContainer.new()
	res_row.add_theme_constant_override("separation", 8)
	res_panel.add_child(res_row)

	var good_chip := SongTheme.make_icon_chip("icon_silver.png", "--", Color(0.98, 0.90, 0.56), "本城特产与商贸月值", 16)
	_good_lbl = good_chip["label"] as Label
	res_row.add_child(good_chip["node"] as PanelContainer)

	var mid_sp := Control.new()
	mid_sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	res_row.add_child(mid_sp)

	var rspecs: Array = [
		["silver", "icon_silver.png", Color(0.98, 0.88, 0.50), "国库实银"],
		["iron", "icon_iron.png", Color(0.80, 0.86, 0.94), "精铁库存"],
		["gunpowder", "icon_gunpowder.png", Color(0.98, 0.68, 0.46), "火药库存"],
	]
	for rsp in rspecs:
		var k: String = str(rsp[0])
		var c := SongTheme.make_icon_chip(str(rsp[1]), "0", rsp[2] as Color, str(rsp[3]), 16)
		res_row.add_child(c["node"] as PanelContainer)
		_res_lbls[k] = c["label"] as Label

	_extra_res_lbl = Label.new()
	_extra_res_lbl.add_theme_font_size_override("font_size", 12)
	_extra_res_lbl.add_theme_color_override("font_color", SongTheme.COL_TEXT_SUB)
	res_row.add_child(_extra_res_lbl)
	root.add_child(res_panel)

	# 3. 主内容滚动区
	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content_box = VBoxContainer.new()
	content_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content_box.add_theme_constant_override("separation", 7)
	scroll.add_child(content_box)
	root.add_child(scroll)

func open_for_city(c: Dictionary, map_ref: Node) -> void:
	city_data = c
	world_map_ref = map_ref
	visible = true
	refresh()

func _format_owner_name(owner_id: String) -> String:
	var tbl: Dictionary = {
		"song": "大宋", "mongol": "蒙元", "jin": "金国", "dali": "大理",
		"japan": "日本", "goryeo": "高丽", "dai_viet": "交趾",
		"srivijaya": "三佛齐", "java": "爪哇", "delhi": "德里苏丹",
		"abbasid": "巴格达", "mamluk": "马穆鲁克", "hre": "神圣罗马",
		"venice": "威尼斯", "france": "法兰西",
	}
	return str(tbl.get(owner_id, owner_id))

func _format_unit_cost(u: Dictionary) -> String:
	var parts: Array[String] = []
	var cs: int = int(u.get("cost_silver", 150))
	var ci: int = int(u.get("cost_iron", 0))
	var cc: int = int(u.get("cost_coal", 0))
	var ct: int = int(u.get("cost_timber", 0))
	var ch: int = int(u.get("cost_horses", 0))
	if cs > 0: parts.append("银%d" % cs)
	if ci > 0: parts.append("铁%d" % ci)
	if cc > 0: parts.append("煤%d" % cc)
	if ct > 0: parts.append("木%d" % ct)
	if ch > 0: parts.append("马%d" % ch)
	return " ".join(parts)

func refresh() -> void:
	if city_data.is_empty():
		return
	var cid: String = str(city_data.get("id", ""))
	var cname: String = str(city_data.get("name", cid))
	var city_owner: String = str(city_data.get("owner", "song"))
	var hp: int = int(city_data.get("hp", 100))
	var max_hp: int = maxi(1, int(city_data.get("max_hp", 100)))
	var good_info: Dictionary = GameState.game_data.get("city_goods", {}).get(cid, {"good": "地方丝茶粮盐", "value": 45})
	var gname: String = str(good_info.get("good", good_info.get("name", "地方丝茶")))

	_seal_lbl.text = "大宋州府" if city_owner == "song" else "异域邦国"
	_title_lbl.text = cname
	_owner_pill_lbl.text = _format_owner_name(city_owner)
	_hp_bar.max_value = float(max_hp)
	_hp_bar.value = float(hp)
	_hp_lbl.text = "%d/%d" % [hp, max_hp]
	_good_lbl.text = "%s (+%d)" % [gname, int(good_info.get("value", 45))]

	(_res_lbls["silver"] as Label).text = str(GameState.silver)
	(_res_lbls["iron"] as Label).text = str(int(GameState.resources["iron"]))
	(_res_lbls["gunpowder"] as Label).text = str(int(GameState.resources["gunpowder"]))
	_extra_res_lbl.text = "煤 %d · 木 %d · 马 %d" % [
		int(GameState.resources["coal"]), int(GameState.resources["timber"]), int(GameState.resources["horses"])
	]

	for ch in content_box.get_children():
		ch.queue_free()

	if city_owner == "song":
		var units_tbl: Dictionary = GameState.game_data.get("units", {})
		for uid in units_tbl:
			var u: Dictionary = units_tbl[uid]
			if str(u.get("faction", "")) != "song":
				continue
			var uid_s: String = str(uid)
			var req: String = str(u.get("req_tech", ""))
			var ok_tech: bool = GameState.has_tech(req)
			var dom: String = str(u.get("domain", "land"))

			var dom_txt := "陆军"
			var dom_bg := Color(0.46, 0.14, 0.12, 0.94)
			if dom == "sea":
				dom_txt = "水师"
				dom_bg = Color(0.12, 0.30, 0.34, 0.94)
			elif dom == "air":
				dom_txt = "飞艇"
				dom_bg = Color(0.42, 0.30, 0.12, 0.94)

			var card := PanelContainer.new()
			card.add_theme_stylebox_override("panel", SongTheme.make_panel_style(Color(0.11, 0.12, 0.16, 0.92), Color(0.62, 0.48, 0.24, 0.72), 1, 6, 10, 6))
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 10)
			card.add_child(row)

			row.add_child(SongTheme.make_tag_pill(dom_txt, dom_bg, SongTheme.COL_GOLD_BRIGHT))

			var name_l := Label.new()
			name_l.text = str(u["name"])
			name_l.custom_minimum_size = Vector2(148, 0)
			name_l.add_theme_font_size_override("font_size", 15)
			name_l.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT if ok_tech else SongTheme.COL_TEXT_SUB)
			row.add_child(name_l)

			var stat_l := Label.new()
			stat_l.text = "攻 %d   防 %d   移 %d   射 %d" % [int(u["atk"]), int(u["def"]), int(u["mp"]), int(u["rng"])]
			stat_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			stat_l.add_theme_font_size_override("font_size", 13)
			stat_l.add_theme_color_override("font_color", Color(0.84, 0.92, 0.96))
			row.add_child(stat_l)

			var cost_pill := SongTheme.make_tag_pill(_format_unit_cost(u), Color(0.16, 0.14, 0.11, 0.92), Color(0.98, 0.88, 0.56))
			row.add_child(cost_pill)

			var btn := Button.new()
			btn.custom_minimum_size = Vector2(118, 32)
			if not ok_tech:
				btn.text = "未解锁"
				btn.tooltip_text = "需先于格物院研发科技：%s" % req
				btn.disabled = true
			else:
				btn.text = "招募部署"
				btn.tooltip_text = "于本城或邻近水域部署【%s】" % str(u["name"])
				SongTheme.style_button(btn, "crimson" if dom == "land" else ("celadon" if dom == "sea" else "gold"))
				btn.pressed.connect(func():
					if world_map_ref and world_map_ref.recruit_unit_at_city(cid, uid_s):
						refresh()
				)
			row.add_child(btn)
			content_box.add_child(card)
	else:
		var rel: String = str(GameState.diplomacy.get(city_owner, "neutral"))
		var rel_names: Dictionary = {"war": "交战", "neutral": "中立", "peace": "互市和约", "alliance": "远洋同盟", "tribute": "藩属朝贡"}
		var rel_cols: Dictionary = {
			"war": Color(0.64, 0.12, 0.11, 0.95),
			"neutral": Color(0.24, 0.24, 0.28, 0.95),
			"peace": Color(0.14, 0.36, 0.34, 0.95),
			"alliance": Color(0.18, 0.42, 0.28, 0.95),
			"tribute": Color(0.62, 0.44, 0.14, 0.95),
		}

		var dip_card := PanelContainer.new()
		dip_card.add_theme_stylebox_override("panel", SongTheme.make_parchment_panel())
		var dvb := VBoxContainer.new()
		dvb.add_theme_constant_override("separation", 12)
		dip_card.add_child(dvb)

		var dhead := HBoxContainer.new()
		dhead.add_theme_constant_override("separation", 10)
		var d_title := Label.new()
		d_title.text = "邦交国书 · %s" % _format_owner_name(city_owner)
		d_title.add_theme_font_size_override("font_size", 18)
		d_title.add_theme_color_override("font_color", Color(0.46, 0.11, 0.09))
		d_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dhead.add_child(d_title)
		dhead.add_child(SongTheme.make_tag_pill(str(rel_names.get(rel, rel)), rel_cols.get(rel, Color(0.24, 0.24, 0.28, 0.95)) as Color, Color(1.0, 0.96, 0.86), SongTheme.COL_GOLD, 14))
		dvb.add_child(dhead)

		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 10)

		var b_war := Button.new()
		b_war.text = "正式宣战"
		b_war.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_war.custom_minimum_size = Vector2(0, 42)
		SongTheme.style_button(b_war, "crimson")
		b_war.pressed.connect(func():
			GameState.diplomacy[city_owner] = "war"
			EventBus.sound_requested.emit("drum")
			EventBus.toast_message.emit("大宋已向【%s】正式宣战，三军可攻伐其城池！" % _format_owner_name(city_owner))
			refresh()
		)
		row.add_child(b_war)

		var b_peace := Button.new()
		b_peace.text = "遣使议和 (-150银)"
		b_peace.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_peace.custom_minimum_size = Vector2(0, 42)
		SongTheme.style_button(b_peace, "celadon")
		b_peace.pressed.connect(func():
			if GameState.silver < 150:
				EventBus.toast_message.emit("实银不足 150 贯！")
				return
			GameState.silver -= 150
			GameState.diplomacy[city_owner] = "peace"
			EventBus.toast_message.emit("已与【%s】缔结和约，重启商路！" % _format_owner_name(city_owner))
			refresh()
		)
		row.add_child(b_peace)

		var b_ally := Button.new()
		b_ally.text = "结为同盟 (-260银)"
		b_ally.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_ally.custom_minimum_size = Vector2(0, 42)
		SongTheme.style_button(b_ally, "ink")
		b_ally.pressed.connect(func():
			if GameState.silver < 260:
				EventBus.toast_message.emit("实银不足 260 贯！")
				return
			GameState.silver -= 260
			GameState.diplomacy[city_owner] = "alliance"
			EventBus.toast_message.emit("已与【%s】结为远洋同盟！" % _format_owner_name(city_owner))
			refresh()
		)
		row.add_child(b_ally)

		var b_trib := Button.new()
		b_trib.text = "诏令纳贡 (威望≥70)"
		b_trib.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b_trib.custom_minimum_size = Vector2(0, 42)
		SongTheme.style_button(b_trib, "gold")
		b_trib.pressed.connect(func():
			if int(GameState.stats["prestige"]) < 70:
				EventBus.toast_message.emit("大宋威望不足 70（当前 %d），不足以令其称臣纳贡！" % int(GameState.stats["prestige"]))
				return
			GameState.diplomacy[city_owner] = "tribute"
			EventBus.sound_requested.emit("fanfare")
			EventBus.toast_message.emit("【%s】遣使奉表称臣，岁岁纳贡！" % _format_owner_name(city_owner))
			refresh()
		)
		row.add_child(b_trib)

		dvb.add_child(row)
		content_box.add_child(dip_card)
