extends PanelContainer
## 模块 B：双科技树（四时代军事/工业/海权/空军）与帝国国策树面板

var tab_container: TabContainer
var tech_list_box: VBoxContainer
var policy_list_box: VBoxContainer
var header_lbl: Label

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

	tab_container = TabContainer.new()
	tab_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(tab_container)

	var tech_scroll := ScrollContainer.new()
	tech_scroll.name = "🔬 天工格物科技树 (4时代14项)"
	tech_list_box = VBoxContainer.new()
	tech_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tech_scroll.add_child(tech_list_box)
	tab_container.add_child(tech_scroll)

	var pol_scroll := ScrollContainer.new()
	pol_scroll.name = "📜 帝国国策策略树 (10项)"
	policy_list_box = VBoxContainer.new()
	policy_list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pol_scroll.add_child(policy_list_box)
	tab_container.add_child(pol_scroll)

	EventBus.state_changed.connect(func(): if visible: refresh())

func refresh() -> void:
	header_lbl.text = "【双树研发】当前：%s | 🔬科研点：%d | 📜策略点：%d | 已解锁科技 %d 项 / 国策 %d 项" % [
		GameState.get_era_name(), GameState.science_points, GameState.policy_points,
		GameState.unlocked_techs.size(), GameState.unlocked_policies.size()
	]
	_rebuild_techs()
	_rebuild_policies()

func _rebuild_techs() -> void:
	for ch in tech_list_box.get_children():
		ch.queue_free()
	var techs: Array = GameState.game_data.get("techs", [])
	for t in techs:
		var tid := str(t["id"])
		var row := HBoxContainer.new()
		var unlocked := GameState.has_tech(tid)
		var chk := GameState.can_unlock_tech(tid)
		var eureka_tag := " [💡尤里卡-35%]" if GameState.eurekas.has(tid) else ""
		var cost_disp := int(chk.get("cost", int(t["cost"])))
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.text = "[时代%d · %s] %s%s — %s" % [int(t["era"]), str(t["branch"]), str(t["name"]), eureka_tag, str(t["effect"])]
		lbl.modulate = Color(0.55, 0.96, 0.65) if unlocked else (Color(1.0, 0.94, 0.72) if bool(chk["ok"]) else Color(0.72, 0.72, 0.76))
		row.add_child(lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(150, 32)
		if unlocked:
			btn.text = "✅ 已研发"
			btn.disabled = true
		elif bool(chk["ok"]):
			btn.text = "研发 (%d科研)" % cost_disp
			btn.pressed.connect(func(): GameState.unlock_tech(tid); refresh())
		else:
			btn.text = str(chk["reason"])
			btn.disabled = true
		row.add_child(btn)
		tech_list_box.add_child(row)

func _rebuild_policies() -> void:
	for ch in policy_list_box.get_children():
		ch.queue_free()
	var pols: Array = GameState.game_data.get("policies", [])
	for p in pols:
		var pid := str(p["id"])
		var row := HBoxContainer.new()
		var unlocked := GameState.has_policy(pid)
		var chk := GameState.can_unlock_policy(pid)
		var lbl := Label.new()
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.text = "[%s] %s — %s" % [str(p["branch"]), str(p["name"]), str(p["effect"])]
		lbl.modulate = Color(0.55, 0.96, 0.65) if unlocked else (Color(1.0, 0.94, 0.72) if bool(chk["ok"]) else Color(0.72, 0.72, 0.76))
		row.add_child(lbl)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(160, 32)
		if unlocked:
			btn.text = "✅ 已颁行"
			btn.disabled = true
		elif bool(chk["ok"]):
			btn.text = "颁行 (%d策略)" % int(p["cost"])
			btn.pressed.connect(func(): GameState.unlock_policy(pid); refresh())
		else:
			btn.text = str(chk["reason"])
			btn.disabled = true
		row.add_child(btn)
		policy_list_box.add_child(row)
