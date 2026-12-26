extends PanelContainer
## 模块 D：大宋后宫六院、战后异域妃嫔与尚书房皇子培养立储面板

var header_lbl: Label
var harem_box: VBoxContainer
var heir_box: VBoxContainer

func _ready() -> void:
	position = Vector2(90, 64)
	size = Vector2(1100, 590)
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

	var tabs := TabContainer.new()
	tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(tabs)

	var h_scroll := ScrollContainer.new()
	h_scroll.name = "🏮 六宫妃嫔与异域王女"
	harem_box = VBoxContainer.new()
	harem_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h_scroll.add_child(harem_box)
	tabs.add_child(h_scroll)

	var e_scroll := ScrollContainer.new()
	e_scroll.name = "📚 尚书房皇子培养与立储"
	heir_box = VBoxContainer.new()
	heir_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	e_scroll.add_child(heir_box)
	tabs.add_child(e_scroll)

	EventBus.state_changed.connect(func(): if visible: refresh())

func refresh() -> void:
	header_lbl.text = "🏮 大内后宫与尚书房 | 龙体健康：%d | 才艺：%d | 威望：%d | 妃嫔：%d 位" % [
		int(GameState.stats["health"]), int(GameState.stats["arts"]),
		int(GameState.stats["prestige"]), GameState.harem.size()
	]
	_rebuild_harem()
	_rebuild_heirs()

func _rebuild_harem() -> void:
	for ch in harem_box.get_children():
		ch.queue_free()
	var tip := Label.new()
	tip.text = "提示：攻克哈拉和林、京都、巴格达、君士坦丁堡、德里等异域都城后，可解锁专属异域王女入驻六宫并提供帝国科技/军政加成！"
	tip.modulate = Color(1.0, 0.88, 0.62)
	tip.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	harem_box.add_child(tip)

	for key in GameState.harem:
		var c: Dictionary = GameState.harem[key]
		var card := PanelContainer.new()
		var row := HBoxContainer.new()
		card.add_child(row)

		var port := TextureRect.new()
		port.texture = PixelArtFactory.make_portrait_texture(str(c.get("portrait", "xie")))
		port.custom_minimum_size = Vector2(56, 56)
		port.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(port)

		var info := Label.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		info.text = "【%s · %s】（%s | 出身：%s）\n好感：%d/100 | 宫廷增益：%s" % [
			str(c["rank"]), str(c["name"]), str(c["palace"]), str(c["origin"]),
			int(c["favor"]), str(c["buff"])
		]
		row.add_child(info)

		var b_vis := Button.new(); b_vis.text = "💬 临幸雅叙 (+好感/+健康)"
		b_vis.pressed.connect(func():
			GameState.interact_consort(key, "visit")
			visible = false
			var line := "臣妾参见陛下！今日%s清风拂面，特备好龙井与琴瑟，愿为陛下解忧。" % str(c["palace"])
			EventBus.dialogue_requested.emit(str(c["name"]), "%s · %s" % [str(c["rank"]), str(c["palace"])], line, [])
		)
		var b_gift := Button.new(); b_gift.text = "赏赐珍宝 (-100银)"
		b_gift.pressed.connect(func(): GameState.interact_consort(key, "gift"); refresh())
		var b_pro := Button.new(); b_pro.text = "晋封位份"
		b_pro.pressed.connect(func(): GameState.interact_consort(key, "promote"); refresh())
		row.add_child(b_vis); row.add_child(b_gift); row.add_child(b_pro)
		harem_box.add_child(card)

func _rebuild_heirs() -> void:
	for ch in heir_box.get_children():
		ch.queue_free()
	var tutors := ["孟珙", "余玠", "陆秀夫", "文天祥", "秦九韶"]
	for i in GameState.heirs.size():
		var h: Dictionary = GameState.heirs[i]
		var card := PanelContainer.new()
		var vb := VBoxContainer.new()
		card.add_child(vb)

		var crown_tag := " 👑【当朝皇太子】" if bool(h["is_crown"]) else ""
		var lbl := Label.new()
		lbl.text = "皇子【%s】%s | %d岁 | 政务:%d 武略:%d 才艺:%d | 当前太傅：%s" % [
			str(h["name"]), crown_tag, int(h["age"]),
			int(h["admin"]), int(h["martial"]), int(h["arts"]), str(h["tutor"])
		]
		lbl.modulate = Color(1.0, 0.94, 0.56) if bool(h["is_crown"]) else Color.WHITE
		vb.add_child(lbl)

		var row := HBoxContainer.new()
		for tname in tutors:
			var bt := Button.new()
			bt.text = "太傅:" + tname
			bt.pressed.connect(func(): GameState.set_heir_tutor(i, tname); refresh())
			row.add_child(bt)
		var bc := Button.new()
		bc.text = "👑 册立为皇太子"
		bc.disabled = bool(h["is_crown"])
		bc.pressed.connect(func(): GameState.designate_crown_prince(i); refresh())
		row.add_child(bc)
		vb.add_child(row)
		heir_box.add_child(card)
