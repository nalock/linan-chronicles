extends PanelContainer
## 模块 C：卯时早朝派系辩论、资政殿奏折批阅（含虚报识别）与皇城司暗格监控面板

var header_lbl: Label
var debate_box: VBoxContainer
var memorial_box: VBoxContainer
var bureau_box: VBoxContainer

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

	var d_scroll := ScrollContainer.new()
	d_scroll.name = "🏛️ 卯时早朝辩论与派系博弈"
	debate_box = VBoxContainer.new()
	debate_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	d_scroll.add_child(debate_box)
	tabs.add_child(d_scroll)

	var m_scroll := ScrollContainer.new()
	m_scroll.name = "📜 资政殿奏折朱批（防虚报）"
	memorial_box = VBoxContainer.new()
	memorial_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	m_scroll.add_child(memorial_box)
	tabs.add_child(m_scroll)

	var b_scroll := ScrollContainer.new()
	b_scroll.name = "🕵️ 皇城司暗格密报与肃贪"
	bureau_box = VBoxContainer.new()
	bureau_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b_scroll.add_child(bureau_box)
	tabs.add_child(b_scroll)

	EventBus.state_changed.connect(func(): if visible: refresh())

func refresh() -> void:
	header_lbl.text = "🏛️ 大宋朝堂 | 主战派势力：%d%% vs 主和权臣派：%d%% | 威望:%d 政务:%d 武略:%d | 贪腐:%.0f%%" % [
		GameState.war_faction_power, GameState.peace_faction_power,
		int(GameState.stats["prestige"]), int(GameState.stats["admin"]), int(GameState.stats["martial"]),
		GameState.corruption * 100.0
	]
	_rebuild_debate()
	_rebuild_memorials()
	_rebuild_bureau()

func _rebuild_debate() -> void:
	for ch in debate_box.get_children():
		ch.queue_free()
	var d := GameState.current_debate
	if d.is_empty():
		return
	var title := Label.new()
	title.text = "【本月早朝核心议题】：%s" % str(d.get("title", ""))
	title.modulate = Color(1.0, 0.92, 0.58)
	debate_box.add_child(title)

	var war_lbl := Label.new()
	war_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	war_lbl.text = "⚔️ 主战/革新派【%s】进言：\n    “%s”" % [str(d["war_speaker"]), str(d["war_arg"])]
	debate_box.add_child(war_lbl)

	var peace_lbl := Label.new()
	peace_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	peace_lbl.text = "💰 主和/守成派【%s】进言：\n    “%s”" % [str(d["peace_speaker"]), str(d["peace_arg"])]
	debate_box.add_child(peace_lbl)

	var row := HBoxContainer.new()
	var btn_war := Button.new()
	btn_war.text = "⚔️ 准奏主战/革新派方略"
	btn_war.disabled = GameState.morning_debate_done
	btn_war.pressed.connect(func(): GameState.resolve_morning_debate(true); refresh())
	row.add_child(btn_war)

	var btn_peace := Button.new()
	btn_peace.text = "💰 准奏主和/守成派方略"
	btn_peace.disabled = GameState.morning_debate_done
	btn_peace.pressed.connect(func(): GameState.resolve_morning_debate(false); refresh())
	row.add_child(btn_peace)
	debate_box.add_child(row)

	if GameState.morning_debate_done:
		var done := Label.new()
		done.text = "✅ 本月早朝已裁决，推进时段至下月将开启新的朝堂议题。"
		done.modulate = Color(0.55, 0.95, 0.65)
		debate_box.add_child(done)

func _rebuild_memorials() -> void:
	for ch in memorial_box.get_children():
		ch.queue_free()
	var tip := Label.new()
	tip.text = "提示：各地奏折中混有贪官虚报请款！请仔细辨别，或密令【皇城司核查】抓捕贪腐、追缴赃银。"
	tip.modulate = Color(0.95, 0.86, 0.60)
	memorial_box.add_child(tip)

	for i in GameState.memorials.size():
		var m: Dictionary = GameState.memorials[i]
		var card := PanelContainer.new()
		var vb := VBoxContainer.new()
		card.add_child(vb)

		var tl := Label.new()
		tl.text = "【%s】%s（请款：%d 贯）" % [str(m["sender"]), str(m["title"]), int(m["cost"])]
		vb.add_child(tl)

		var bd := Label.new()
		bd.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bd.text = str(m["body"])
		vb.add_child(bd)

		var row := HBoxContainer.new()
		var resolved := bool(m["resolved"])
		var b_ok := Button.new(); b_ok.text = "朱批准奏"; b_ok.disabled = resolved
		b_ok.pressed.connect(func(): GameState.handle_memorial(i, "approve"); refresh())
		var b_inv := Button.new(); b_inv.text = "🕵️ 皇城司暗查核实"; b_inv.disabled = resolved
		b_inv.pressed.connect(func(): GameState.handle_memorial(i, "investigate"); refresh())
		var b_rej := Button.new(); b_rej.text = "留中驳回"; b_rej.disabled = resolved
		b_rej.pressed.connect(func(): GameState.handle_memorial(i, "reject"); refresh())
		row.add_child(b_ok); row.add_child(b_inv); row.add_child(b_rej)
		vb.add_child(row)
		memorial_box.add_child(card)

func _rebuild_bureau() -> void:
	for ch in bureau_box.get_children():
		ch.queue_free()
	var tip := Label.new()
	tip.text = "🕵️ 皇城司暗桩实时监控文武百官忠诚与账目异动（查实贪墨可抄家追银并大幅降低贪腐）："
	bureau_box.add_child(tip)
	for i in GameState.officials.size():
		var o: Dictionary = GameState.officials[i]
		var row := HBoxContainer.new()
		var suspect_tag := " ⚠️[账目可疑]" if bool(o["corrupt"]) else " ✅[清廉]"
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.text = "%s（%s · %s）| 忠诚度：%d/100%s" % [str(o["name"]), str(o["role"]), str(o["faction"]), int(o["loyalty"]), suspect_tag]
		lbl.modulate = Color(1.0, 0.72, 0.62) if bool(o["corrupt"]) else Color(0.84, 0.94, 0.88)
		row.add_child(lbl)

		var btn := Button.new()
		btn.text = "皇城司抄查"
		btn.pressed.connect(func(): GameState.audit_official(i); refresh())
		row.add_child(btn)
		bureau_box.add_child(row)
