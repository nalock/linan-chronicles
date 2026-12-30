extends Control
## 《临安风云：山河与沧溟》凤凰山皇宫 8 大殿宇 2D 沉浸式大立绘舞台
## 全屏宋代界画室内背景 + 右侧透明去背高清工笔人物大立绘 + 底部宣纸奏对与八殿漫游栏

signal exit_to_3d_palace()
signal open_court_session()
signal open_panel_requested(panel_name: String)
signal switch_mode_requested(mode_name: String)

const ROOM_ORDER: Array[String] = [
	"chuigong", "yushufang", "shumiyuan", "hubu", "gewuge", "kunning", "yuhuayuan", "funing"
]

const ROOM_DEFS: Dictionary = {
	"chuigong": {
		"name": "垂拱殿", "sub": "临朝正殿 · 百官朝参之所",
		"bg": "res://assets/palace_rooms/chuigong.jpg", "npc_key": "lu",
		"npc_name": "中书舍人 · 陆秀夫",
		"npc_quote": "陛下驾临垂拱殿。文武百官已分列丹陛两侧，静候官家升座早朝、裁决军国大政。",
	},
	"yushufang": {
		"name": "御书房", "sub": "资政殿 · 朱批奏折与经筵治学",
		"bg": "res://assets/palace_rooms/yushufang.jpg", "npc_key": "wen",
		"npc_name": "经筵讲官 · 文天祥",
		"npc_quote": "陛下，今日江南与荆襄急奏已分拣齐备，案头另备《资治通鉴》与皇城司暗格密报。",
	},
	"shumiyuan": {
		"name": "枢密院", "sub": "军机沙盘堂 · 运筹帷幄决胜千里",
		"bg": "res://assets/palace_rooms/shumiyuan.jpg", "npc_key": "meng",
		"npc_name": "京湖制置使 · 孟珙",
		"npc_quote": "陛下请看沙盘！襄阳、江淮与川蜀三路防线皆已标明，粮械齐备即可挥师北伐！",
	},
	"hubu": {
		"name": "户部府库", "sub": "大内左藏库 · 州府税赋与会子司",
		"bg": "res://assets/palace_rooms/hubu.jpg", "npc_key": "jia",
		"npc_name": "权知临安府 · 贾似道",
		"npc_quote": "启禀陛下，六大核心州府税册、盐铁茶专卖账簿与会子雕版皆已备齐，请陛下御览。",
	},
	"gewuge": {
		"name": "天工格物阁", "sub": "皇家科学院 · 浑天仪与工业萌芽",
		"bg": "res://assets/palace_rooms/gewuge.jpg", "npc_key": "qin",
		"npc_name": "格物大宗师 · 秦九韶",
		"npc_quote": "陛下亲临格物阁！臣正推演水运仪象台齿轮与铜模铸炮算式，尚需陛下钦点研究方向。",
	},
	"kunning": {
		"name": "坤宁殿", "sub": "中宫后宫 · 六宫仪范与皇子储教",
		"bg": "res://assets/palace_rooms/kunning.jpg", "npc_key": "xie",
		"npc_name": "中宫皇后 · 谢道清",
		"npc_quote": "陛下理政辛劳，臣妾特烹了西湖龙井。皇子们今日功课颇有进益，请陛下移步检视。",
	},
	"yuhuayuan": {
		"name": "御花园", "sub": "澄碧亭 · 曲桥荷风与诗画雅集",
		"bg": "res://assets/palace_rooms/yuhuayuan.jpg", "npc_key": "liu",
		"npc_name": "樊楼才女 · 柳如眉",
		"npc_quote": "今日凤凰山风清日丽，澄碧亭下锦鲤戏莲。陛下不妨题诗抚琴，纾解朝政烦劳。",
	},
	"funing": {
		"name": "福宁殿", "sub": "皇帝寝宫 · 龙体休养与微服更衣",
		"bg": "res://assets/palace_rooms/funing.jpg", "npc_key": "lin",
		"npc_name": "观海楼 · 林挽澜",
		"npc_quote": "月照西湖，鹤炉香暖。陛下可在此安歇恢复精力，或换微服便装私访临安二十坊。",
	},
}

var current_room_id: String = "chuigong"
var vp_container: SubViewportContainer
var sub_vp: SubViewport
var room_3d: Node3D
var stage_portrait: TextureRect
var plaque_title: Label
var plaque_sub: Label
var npc_name_lbl: Label
var npc_quote_lbl: Label
var actions_row: HBoxContainer
var nav_row: HBoxContainer
var nav_buttons: Dictionary = {}
var _slot_action_done: Dictionary = {}

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = SongTheme.build_global_theme()

	# 1. 全屏真 3D 殿宇室内实时渲染舞台（御书房/枢密院/格物阁/户部/坤宁殿/御花园/福宁殿/垂拱殿）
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

	var r3d_script := load("res://scenes/palace/PalaceRoom3D.gd") as GDScript
	room_3d = r3d_script.new()
	sub_vp.add_child(room_3d)

	# 底部轻暗渐层，突出人物与交互区
	var bottom_scrim := ColorRect.new()
	bottom_scrim.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_scrim.offset_top = -210
	bottom_scrim.offset_bottom = 0
	bottom_scrim.color = Color(0.03, 0.04, 0.06, 0.56)
	add_child(bottom_scrim)

	# 2. 右侧沉浸式高清透明工笔半身大立绘（与真 3D 殿宇实景融合）
	stage_portrait = TextureRect.new()
	stage_portrait.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	stage_portrait.offset_left = -500
	stage_portrait.offset_right = -32
	stage_portrait.offset_top = -520
	stage_portrait.offset_bottom = -95
	stage_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stage_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	stage_portrait.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	stage_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(stage_portrait)

	# 3. 左上角（紧贴 52px 顶部雕栏条下方）：朱漆鎏金宫殿匾额
	var plaque := PanelContainer.new()
	plaque.set_anchors_preset(Control.PRESET_TOP_LEFT)
	plaque.offset_left = 18
	plaque.offset_right = 330
	plaque.offset_top = 64
	plaque.add_theme_stylebox_override("panel", SongTheme.make_crimson_panel())
	add_child(plaque)

	var pvb := VBoxContainer.new()
	pvb.add_theme_constant_override("separation", 2)
	plaque.add_child(pvb)
	plaque_title = Label.new()
	plaque_title.add_theme_font_size_override("font_size", 24)
	plaque_title.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	pvb.add_child(plaque_title)
	plaque_sub = Label.new()
	plaque_sub.add_theme_font_size_override("font_size", 13)
	plaque_sub.add_theme_color_override("font_color", SongTheme.COL_TEXT_LIGHT)
	pvb.add_child(plaque_sub)

	# 4. 底部御前奏对与殿宇漫游栏（避开右下角推进时段印章）
	var bottom_panel := PanelContainer.new()
	bottom_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	bottom_panel.offset_left = 14
	bottom_panel.offset_right = -212
	bottom_panel.offset_top = -188
	bottom_panel.offset_bottom = -14
	bottom_panel.add_theme_stylebox_override("panel", SongTheme.make_lacquer_panel(0.92))
	add_child(bottom_panel)

	var bvb := VBoxContainer.new()
	bvb.add_theme_constant_override("separation", 7)
	bottom_panel.add_child(bvb)

	# 人物名牌 + 台词
	var sp_row := HBoxContainer.new()
	sp_row.add_theme_constant_override("separation", 10)
	npc_name_lbl = Label.new()
	npc_name_lbl.add_theme_font_size_override("font_size", 16)
	npc_name_lbl.add_theme_color_override("font_color", SongTheme.COL_GOLD_BRIGHT)
	npc_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp_row.add_child(npc_name_lbl)

	var exit_btn := Button.new()
	exit_btn.text = "步出殿外 · 3D 皇城"
	SongTheme.style_button(exit_btn, "celadon")
	exit_btn.pressed.connect(func():
		EventBus.sound_requested.emit("click")
		visible = false
		if sub_vp != null: sub_vp.render_target_update_mode = SubViewport.UPDATE_DISABLED
		exit_to_3d_palace.emit()
	)
	sp_row.add_child(exit_btn)
	bvb.add_child(sp_row)

	npc_quote_lbl = Label.new()
	npc_quote_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	npc_quote_lbl.add_theme_font_size_override("font_size", 14)
	npc_quote_lbl.add_theme_color_override("font_color", SongTheme.COL_TEXT_LIGHT)
	bvb.add_child(npc_quote_lbl)

	actions_row = HBoxContainer.new()
	actions_row.add_theme_constant_override("separation", 8)
	bvb.add_child(actions_row)

	bvb.add_child(HSeparator.new())

	nav_row = HBoxContainer.new()
	nav_row.add_theme_constant_override("separation", 6)
	for rid in ROOM_ORDER:
		var rdef: Dictionary = ROOM_DEFS[rid]
		var nb := Button.new()
		nb.text = str(rdef["name"])
		nb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var room_key: String = rid
		nb.pressed.connect(func():
			EventBus.sound_requested.emit("click")
			open_room(room_key)
		)
		nav_row.add_child(nb)
		nav_buttons[rid] = nb
	bvb.add_child(nav_row)

	EventBus.time_advanced.connect(func(_y: int, _m: int, _s: int): _slot_action_done.clear())

func open_room(room_id: String) -> void:
	if not ROOM_DEFS.has(room_id):
		room_id = "chuigong"
	current_room_id = room_id
	var rdef: Dictionary = ROOM_DEFS[room_id]

	if sub_vp != null:
		sub_vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	if room_3d != null:
		room_3d.call("load_room", room_id)

	plaque_title.text = "【%s】" % str(rdef["name"])
	plaque_sub.text = str(rdef["sub"])
	npc_name_lbl.text = str(rdef["npc_name"])
	npc_quote_lbl.text = "“%s”" % str(rdef["npc_quote"])
	stage_portrait.texture = PixelArtFactory.make_portrait_texture(str(rdef["npc_key"]))

	for rid in nav_buttons:
		var nb: Button = nav_buttons[rid]
		SongTheme.style_button(nb, "crimson" if rid == room_id else "ink")

	_rebuild_room_actions(room_id)
	visible = true

func _rebuild_room_actions(room_id: String) -> void:
	for ch in actions_row.get_children():
		ch.queue_free()

	match room_id:
		"chuigong":
			_add_action("升殿上朝（三省六部 / 连环奏折）", "crimson", func(): open_court_session.emit())
			_add_action("垂拱殿科举殿试", "gold", func(): open_court_session.emit())
			_add_action("宣示国威（威望 +3）", "ink", func():
				_do_once_per_slot("chuigong_prestige", func():
					GameState.stats["prestige"] = mini(100, int(GameState.stats["prestige"]) + 3)
					EventBus.sound_requested.emit("drum")
					EventBus.toast_message.emit("垂拱殿鸣钟宣威，百官肃然，皇威 +3。")
					EventBus.state_changed.emit()
				)
			)
		"yushufang":
			_add_action("批阅连环奏折与大案", "crimson", func(): open_court_session.emit())
			_add_action("经筵治学（政务+3 策略+12）", "gold", func():
				_do_once_per_slot("study_read", func():
					GameState.stats["admin"] = mini(100, int(GameState.stats["admin"]) + 3)
					GameState.policy_points += 12
					EventBus.sound_requested.emit("coin")
					EventBus.toast_message.emit("与文天祥讲论经史治道，政务 +3，策略 +12。")
					EventBus.state_changed.emit()
				)
			)
			_add_action("皇城司暗格密报", "celadon", func(): open_panel_requested.emit("court"))
		"shumiyuan":
			_add_action("推演天下舆图（世界战棋）", "crimson", func(): switch_mode_requested.emit("world"))
			_add_action("襄阳防务战术沙盘", "gold", func(): switch_mode_requested.emit("battle"))
			_add_action("督造军械（武略+3 精铁+25）", "celadon", func():
				_do_once_per_slot("war_drill", func():
					GameState.stats["martial"] = mini(100, int(GameState.stats["martial"]) + 3)
					GameState.resources["iron"] = int(GameState.resources["iron"]) + 25
					EventBus.sound_requested.emit("drum")
					EventBus.toast_message.emit("与孟珙推演北伐兵法并加拨铁料，武略 +3，精铁 +25。")
					EventBus.state_changed.emit()
				)
			)
		"hubu":
			_add_action("六大核心州府建设 / 专卖 / 会子", "crimson", func(): open_panel_requested.emit("economy"))
			_add_action("核查税册防贪（实银+80 贪腐-2%）", "gold", func():
				_do_once_per_slot("hubu_audit", func():
					GameState.corruption = maxf(0.02, GameState.corruption - 0.02)
					GameState.silver += 80
					EventBus.sound_requested.emit("coin")
					EventBus.toast_message.emit("亲核户部账册，查出漏报税银 +80 贯，贪腐下降 2%。")
					EventBus.state_changed.emit()
				)
			)
		"gewuge":
			_add_action("双树科技与国策研究", "crimson", func(): open_panel_requested.emit("tech"))
			_add_action("与秦九韶论算格物（科研 +22）", "gold", func():
				_do_once_per_slot("gewu_study", func():
					GameState.science_points += 22
					EventBus.sound_requested.emit("coin")
					EventBus.toast_message.emit("亲临格物阁观摩水运仪象台，科研点 +22。")
					EventBus.state_changed.emit()
				)
			)
		"kunning":
			_add_action("后宫六院与皇子立储", "crimson", func(): open_panel_requested.emit("harem"))
			_add_action("与谢皇后品茗（精力+2 健康+8）", "gold", func():
				_do_once_per_slot("kunning_tea", func():
					GameState.recover_energy(2)
					GameState.stats["health"] = mini(100, int(GameState.stats["health"]) + 8)
					if GameState.harem.has("xie_queen"):
						GameState.harem["xie_queen"]["favor"] = mini(100, int(GameState.harem["xie_queen"]["favor"]) + 5)
					EventBus.sound_requested.emit("fanfare")
					EventBus.toast_message.emit("于坤宁殿品饮龙井，圣躬精力 +2、健康 +8，谢皇后好感 +5。")
					EventBus.state_changed.emit()
				)
			)
		"yuhuayuan":
			_add_action("澄碧亭题诗抚琴（精力+1 才艺+4）", "gold", func():
				_do_once_per_slot("garden_poem", func():
					GameState.recover_energy(1)
					GameState.stats["arts"] = mini(100, int(GameState.stats["arts"]) + 4)
					GameState.stats["health"] = mini(100, int(GameState.stats["health"]) + 5)
					EventBus.sound_requested.emit("fanfare")
					EventBus.toast_message.emit("荷风拂槛，抚琴赋词，精力 +1、才艺 +4、健康 +5。")
					EventBus.state_changed.emit()
				)
			)
			_add_action("御苑雅集 · 颁布恩赏", "celadon", func():
				_do_once_per_slot("garden_event", func():
					GameState.stats["benevolence"] = mini(100, int(GameState.stats["benevolence"]) + 4)
					GameState.city_prosperity = minf(100.0, GameState.city_prosperity + 2.0)
					SongTheme.show_edict_dialog(
						self,
						"澄碧亭御苑偶得",
						"端平宫廷雅事 · 仁德扬名",
						"陛下漫步御花园曲桥之际，遇太学士子献上《江南水利策》。陛下嘉勉赐茶并命刊印颁发各州，士林称颂，临安繁荣度 +2%，仁德 +4。",
						"御苑嘉话"
					)
					EventBus.state_changed.emit()
				)
			)
		"funing":
			_add_action("寝宫安歇（精力+3 健康+15 推进时段）", "crimson", func():
				GameState.recover_energy(3)
				GameState.stats["health"] = mini(100, int(GameState.stats["health"]) + 15)
				EventBus.sound_requested.emit("fanfare")
				EventBus.toast_message.emit("于福宁殿安歇养神，圣躬精力 +3、健康 +15。")
				GameState.advance_time()
			)
			_add_action("更衣换装（龙袍 / 微服）", "gold", func():
				GameState.is_incognito = not GameState.is_incognito
				EventBus.sound_requested.emit("click")
				EventBus.toast_message.emit("已于福宁殿更衣：" + ("微服便服（赵公子）" if GameState.is_incognito else "大宋明黄龙袍"))
				EventBus.state_changed.emit()
			)
			_add_action("保存御档（槽位 1）", "celadon", func(): GameState.save_game(1))

func _add_action(txt: String, kind: String, cb: Callable) -> void:
	var b := Button.new()
	b.text = txt
	b.custom_minimum_size = Vector2(0, 38)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	SongTheme.style_button(b, kind)
	b.pressed.connect(func():
		EventBus.sound_requested.emit("click")
		cb.call()
	)
	actions_row.add_child(b)

func _do_once_per_slot(action_key: String, fn: Callable) -> void:
	if _slot_action_done.get(action_key, false):
		EventBus.toast_message.emit("本时段已在殿内办理过此项事务，推进时段后可再行办理。")
		return
	_slot_action_done[action_key] = true
	fn.call()
