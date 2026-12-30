extends RefCounted
class_name RulesEngine
## 《临安风云：山河与沧溟》完整游戏规则引擎
## 负责：五大历史阶段里程碑、临安陷落判负、月度军粮/通胀/贪腐/派系危机、
## 1234-1279 历史危机波次与动态天灾、名将统率光环、以及市舶/议和/皇城司/和亲外交规则。

const STAGE_DEFS: Array[Dictionary] = [
	{
		"idx": 1, "code": "Ⅰ·端平更化", "title": "第一阶段 · 端平更化（稳政兴财）",
		"reward_desc": "实银+600 · 策略+60 · 皇威+8 · 国运「中兴气象」（全税+10%）"
	},
	{
		"idx": 2, "code": "Ⅱ·固守江淮", "title": "第二阶段 · 固守江淮（抗蒙保襄）",
		"reward_desc": "精铁+200 · 火药+150 · 粮草+400 · 国运「铁血江淮」（守城+15%）"
	},
	{
		"idx": 3, "code": "Ⅲ·克复中原", "title": "第三阶段 · 克复中原（收复汴洛燕云）",
		"reward_desc": "皇威+15 · 战马+120 · 国运「北定中原」（北伐战力+12%，产马翻倍）"
	},
	{
		"idx": 4, "code": "Ⅳ·格物天工", "title": "第四阶段 · 格物天工（东方工业革命）",
		"reward_desc": "科研+150 · 实银+800 · 国运「天工开物」（火器+15%，产能+25%）"
	},
	{
		"idx": 5, "code": "Ⅴ·沧溟万国", "title": "第五阶段 · 沧溟万国（海权与平定漠北）",
		"reward_desc": "传奇勋章「大宋永乐盛世」· 全资源产出+20% · 无限沙盒续玩"
	},
]

const DIPLO_TARGETS: Array[Dictionary] = [
	{"id": "goryeo",  "name": "高丽",   "sea_trade": true,  "princess": "高丽王姬·金氏", "buff": "水师士气+8% / 海贸+60贯"},
	{"id": "japan",   "name": "日本",   "sea_trade": true,  "princess": "扶桑藤原姬",     "buff": "刀剑精铁+20 / 海贸+70贯"},
	{"id": "dali",    "name": "大理",   "sea_trade": false, "princess": "大理段氏郡主",   "buff": "滇马产出+18 / 西南稳固"},
	{"id": "dai_viet","name": "安南",   "sea_trade": true,  "princess": "安南陈氏公主",   "buff": "岭南粮草+50 / 海贸+55贯"},
	{"id": "ryukyu",  "name": "琉球",   "sea_trade": true,  "princess": "琉球尚氏王女",   "buff": "东海航道+80贯"},
	{"id": "arab",    "name": "大食",   "sea_trade": true,  "princess": "波斯丝路明珠",   "buff": "香料市舶+110贯 / 火药+15"},
	{"id": "venice",  "name": "威尼斯", "sea_trade": true,  "princess": "地中海商盟贵女", "buff": "远洋商税+120贯 / 科研+15"},
]

const HISTORICAL_WAVES: Array[Dictionary] = [
	{
		"id": "wave_1234_ru_luo", "year": 1234, "month": 6,
		"speaker": "孟珙 · 枢密副使", "title": "端平入洛之议（1234年夏）",
		"text": "陛下！金国既灭，中原空虚。朝中主战诸公力主发兵收复汴京、洛阳三京，然粮道漫长、蒙骑虎视眈眈。请圣裁：",
		"choices": [
			{"label": "御准北伐！发兵三京扬我大宋国威（皇威+8，粮-200，主战+8%）", "effect": "wave_ruluo_attack"},
			{"label": "稳扎稳打：先固江淮、积草屯粮（粮+260，实银+200，会子+5）", "effect": "wave_ruluo_steady"},
		]
	},
	{
		"id": "wave_1235_ogedei", "year": 1235, "month": 3,
		"speaker": "余玠 · 边防急报", "title": "窝阔台汗三路南侵（1235年春）",
		"text": "急报！蒙古大汗窝阔台分兵三路南下，直扑川蜀、荆襄与两淮！前线急需军饷与火药支援！",
		"choices": [
			{"label": "尽起内帑支前！调拨军饷火药死守（实银-260，火药+90，皇威+6）", "effect": "wave_1235_defend"},
			{"label": "令地方豪绅助饷，暂保国库（实银+180，贪腐+3%，民心-6）", "effect": "wave_1235_levy"},
		]
	},
	{
		"id": "wave_1236_flood", "year": 1236, "month": 8,
		"speaker": "户部尚书 · 赈灾急奏", "title": "江南大水与常平仓危机（1236年秋）",
		"text": "太湖与钱塘江连旬暴雨，两浙田禾被淹，米价骤涨！若不及时开仓，恐酿流民之变。",
		"choices": [
			{"label": "开常平仓平粜赈济（粮草-280，民心+10，皇威+5）", "effect": "wave_flood_relief"},
			{"label": "减半赈济并严查河工贪墨（实银-120，贪腐-4%，民心+4）", "effect": "wave_flood_audit"},
		]
	},
	{
		"id": "wave_1238_xiangyang", "year": 1238, "month": 4,
		"speaker": "孟珙 · 荆襄大营", "title": "孟珙驰援襄阳（1238年春）",
		"text": "蒙军精锐压境荆襄，臣请率神臂弓与重甲步人甲夜袭敌营、稳固襄樊防线！",
		"choices": [
			{"label": "准奏！赐震天雷与精铁全军出击（铁-80，火药-60，击破敌军+2，皇威+8）", "effect": "wave_1238_strike"},
			{"label": "依托坚城与水师稳守消耗（粮-120，守城气势大振，主战+5%）", "effect": "wave_1238_hold"},
		]
	},
	{
		"id": "wave_1241_locust", "year": 1241, "month": 7,
		"speaker": "淮西转运使", "title": "淮西蝗灾警报（1241年夏）",
		"text": "淮西数州蝗蝻蔽日，军屯夏粮受损严重，请陛下速发救灾诏令！",
		"choices": [
			{"label": "重赏捕蝗并免当地夏税（实银-180，民心+8，避免歉收）", "effect": "wave_locust_save"},
			{"label": "令驻军就地清剿，国库暂不拨银（粮-220，民心-5）", "effect": "wave_locust_army"},
		]
	},
	{
		"id": "wave_1251_mongke", "year": 1251, "month": 3,
		"speaker": "皇城司 · 漠北密报", "title": "蒙哥汗登基改制南征（1251年春）",
		"text": "漠北新主蒙哥汗即位，遣忽必烈经略云南大理、图谋迂回包抄我大宋腹心！",
		"choices": [
			{"label": "联结大理、强化巴蜀山城防御（实银-240，大理好感提升，策略+40）", "effect": "wave_1251_ally"},
			{"label": "加紧格物院研发新型火炮以技克骑（科研+65，火药+80，格物+8%）", "effect": "wave_1251_tech"},
		]
	},
	{
		"id": "wave_1259_diaoyu", "year": 1259, "month": 6,
		"speaker": "巴蜀山城守将", "title": "钓鱼城与鄂州血战（1259年夏）",
		"text": "蒙哥汗亲率大军围攻合州钓鱼城，忽必烈亦渡江逼近鄂州，此乃大宋生死存亡之秋！",
		"choices": [
			{"label": "诏谕死守山城、倾力死战！（粮-260，铁-100，击破敌军+2，皇威+12）", "effect": "wave_1259_fight"},
			{"label": "密遣使臣试探议和换取喘息（实银-300，停战6月，主和+8%）", "effect": "wave_1259_truce"},
		]
	},
]

# ============================================================================
# 1. 五大历史阶段目标评估与领奖
# ============================================================================
static func get_stage_def(stage_idx: int) -> Dictionary:
	var i := clampi(stage_idx - 1, 0, STAGE_DEFS.size() - 1)
	return STAGE_DEFS[i]

static func evaluate_stage(gs: Node, stage_idx: int) -> Dictionary:
	var items: Array[Dictionary] = []
	match stage_idx:
		1:
			var hc: int = int(gs.huizi_credit)
			var corr_pct: int = int(round(float(gs.corruption) * 100.0))
			var tp_cnt: int = gs.unlocked_techs.size() + gs.unlocked_policies.size()
			items.append({"label": "会子信用 ≥ 85", "current": str(hc), "target": "85", "done": hc >= 85})
			items.append({"label": "朝政贪腐 ≤ 15%", "current": "%d%%" % corr_pct, "target": "15%", "done": corr_pct <= 15})
			items.append({"label": "科技与国策 ≥ 5", "current": str(tp_cnt), "target": "5", "done": tp_cnt >= 5})
		2:
			var linan_ok := str(gs.city_owners.get("linan", "song")) == "song"
			var xy_ok := str(gs.city_owners.get("xiangyang", "song")) == "song"
			var kills: int = int(gs.enemies_defeated)
			var survived := int(gs.year) >= 1238 or kills >= 3
			items.append({"label": "固守临安与襄阳", "current": "稳固" if (linan_ok and xy_ok) else "危急", "target": "双城在手", "done": linan_ok and xy_ok})
			items.append({"label": "击破敌军 ≥ 3 或守至1238年", "current": "%d胜/%d年" % [kills, int(gs.year)], "target": "3胜/1238", "done": survived})
		3:
			var north_cnt := 0
			for cid in ["bianjing", "luoyang", "yanjing"]:
				if str(gs.city_owners.get(cid, "")) == "song":
					north_cnt += 1
			items.append({"label": "收复汴京/洛阳/燕京 ≥ 2", "current": str(north_cnt), "target": "2座", "done": north_cnt >= 2})
			items.append({"label": "大宋皇威 ≥ 70", "current": str(int(gs.stats.get("prestige", 50))), "target": "70", "done": int(gs.stats.get("prestige", 50)) >= 70})
		4:
			var t_cnt: int = gs.unlocked_techs.size()
			var geo_lv: int = int(gs.palace_levels.get("geology_hall", 1))
			items.append({"label": "解锁科技 ≥ 10 项", "current": str(t_cnt), "target": "10", "done": t_cnt >= 10})
			items.append({"label": "格物阁等级 ≥ 2", "current": "Lv.%d" % geo_lv, "target": "Lv.2", "done": geo_lv >= 2})
		_:
			var allies := 0
			for fid in gs.diplomacy:
				var rel := str(gs.diplomacy[fid])
				if rel == "tribute" or rel == "alliance":
					allies += 1
			var karakoram_ok := str(gs.city_owners.get("karakoram", "")) == "song"
			var prosp := int(round(float(gs.city_prosperity)))
			items.append({"label": "朝贡/同盟 ≥ 3 或克和林", "current": "%d邦%s" % [allies, "(克和林)" if karakoram_ok else ""], "target": "3邦", "done": allies >= 3 or karakoram_ok})
			items.append({"label": "临安繁荣度 ≥ 80", "current": str(prosp), "target": "80", "done": prosp >= 80})

	var all_done := true
	for it in items:
		if not bool(it["done"]):
			all_done = false
			break
	return {"completed": all_done, "items": items, "def": get_stage_def(stage_idx)}

static func claim_stage_reward(gs: Node, stage_idx: int) -> bool:
	if gs.completed_stages.has(stage_idx):
		return false
	var ev := evaluate_stage(gs, stage_idx)
	if not bool(ev["completed"]):
		return false
	gs.completed_stages.append(stage_idx)
	match stage_idx:
		1:
			gs.silver += 600
			gs.policy_points += 60
			gs.stats["prestige"] = mini(100, int(gs.stats["prestige"]) + 8)
		2:
			gs.resources["iron"] = int(gs.resources["iron"]) + 200
			gs.resources["gunpowder"] = int(gs.resources["gunpowder"]) + 150
			gs.resources["food"] = int(gs.resources["food"]) + 400
		3:
			gs.stats["prestige"] = mini(100, int(gs.stats["prestige"]) + 15)
			gs.resources["horses"] = int(gs.resources["horses"]) + 120
			gs.northern_palace_unlocked = true
		4:
			gs.science_points += 150
			gs.silver += 800
		5:
			gs.stats["prestige"] = 100
			gs.silver += 1500
	if gs.current_stage == stage_idx and stage_idx < 5:
		gs.current_stage = stage_idx + 1
	EventBus.sound_requested.emit("fanfare")
	EventBus.toast_message.emit("🏆 阶段里程碑达成！【%s】国运已颁行天下！" % str(get_stage_def(stage_idx)["code"]))
	EventBus.state_changed.emit()
	return true

# ============================================================================
# 2. 实时帝国危机评估（通胀、军粮、贪腐民怨、派系失衡、停战）
# ============================================================================
static func evaluate_crises(gs: Node) -> Dictionary:
	var inflation: float = float(gs.inflation_rate)
	var cost_mult: float = 1.0 + inflation
	var starving: bool = bool(gs.army_starving)
	var corr: float = float(gs.corruption)
	var morale: int = int(gs.popular_morale)
	var unrest: bool = corr > 0.25 or morale < 40

	var dominant_faction := ""
	if int(gs.war_faction_power) > 65:
		dominant_faction = "主战派独大"
	elif int(gs.peace_faction_power) > 65:
		dominant_faction = "主和派独大"
	elif int(gs.gewu_faction_power) > 65:
		dominant_faction = "格物派独大"

	var badges: Array[Dictionary] = []
	badges.append({
		"key": "food", "label": "军粮", "val": "缺粮(-20%战力)" if starving else "充足",
		"level": "danger" if starving else "ok"
	})
	badges.append({
		"key": "inflation", "label": "物价", "val": "+%d%%" % int(round(inflation * 100.0)),
		"level": "danger" if inflation >= 0.30 else ("warn" if inflation >= 0.12 else "ok")
	})
	badges.append({
		"key": "morale", "label": "民心", "val": "%d" % morale,
		"level": "danger" if morale < 40 else ("warn" if morale < 60 else "ok")
	})
	badges.append({
		"key": "faction", "label": "朝局", "val": dominant_faction if dominant_faction != "" else "三派制衡",
		"level": "warn" if dominant_faction != "" else "ok"
	})
	if int(gs.mongol_truce_months) > 0:
		badges.append({
			"key": "truce", "label": "蒙宋停战", "val": "余%d月" % int(gs.mongol_truce_months),
			"level": "ok"
		})
	var ws := compute_waterway_safety(gs)
	badges.append({
		"key": "waterway", "label": "航道", "val": "%d%%" % ws,
		"level": "ok" if ws >= 70 else ("warn" if ws >= 45 else "danger")
	})
	if int(gs.court_fear) >= 35:
		badges.append({
			"key": "fear", "label": "朝堂恐慌", "val": "%d" % int(gs.court_fear),
			"level": "danger" if int(gs.court_fear) >= 50 else "warn"
		})
	if str(gs.active_disaster) != "":
		badges.append({
			"key": "disaster", "label": "天灾", "val": str(gs.active_disaster),
			"level": "danger"
		})

	return {
		"army_starving": starving,
		"inflation_pct": int(round(inflation * 100.0)),
		"cost_mult": cost_mult,
		"peasant_unrest": unrest,
		"dominant_faction": dominant_faction,
		"policy_cost_mult": 1.25 if dominant_faction != "" else 1.0,
		"badges": badges,
	}

# ============================================================================
# 3. 月度规则引擎结算（由 GameState._process_monthly_economy 尾部调用）
# ============================================================================
static func process_monthly_rules(gs: Node) -> void:
	# 3.1 阶段永久国运加成（阶段Ⅰ+10%税银，阶段Ⅲ战马翻倍，阶段Ⅳ工业产能+25%，阶段Ⅴ全产出+20%）
	if gs.completed_stages.has(1):
		gs.silver += int(float(gs.last_monthly_report.get("tax", 200)) * 0.10)
	if gs.completed_stages.has(3):
		gs.resources["horses"] = int(gs.resources["horses"]) + 18
	if gs.completed_stages.has(4):
		gs.resources["iron"] = int(gs.resources["iron"]) + 20
		gs.resources["gunpowder"] = int(gs.resources["gunpowder"]) + 15
	if gs.completed_stages.has(5):
		gs.silver += 150
		gs.resources["food"] = int(gs.resources["food"]) + 80

	# 3.2 市舶通商条约月度收益
	var sea_bonus := 0
	for fid in gs.maritime_treaties:
		if bool(gs.maritime_treaties[fid]):
			sea_bonus += 65
	if sea_bonus > 0:
		gs.silver += sea_bonus
		gs.last_monthly_report["trade"] = int(gs.last_monthly_report.get("trade", 0)) + sea_bonus

	# 3.3 常备军粮草维护费（每支大宋军团每月消耗 25 石粮草）
	var song_units := 0
	for u in gs.world_units_snapshot:
		if str(u.get("faction", "")) == "song":
			song_units += 1
	var food_upkeep := song_units * 25
	if str(gs.active_disaster) != "":
		# 天灾持续期间粮食减产惩罚
		food_upkeep += 65
		gs.disaster_months_left = maxi(0, int(gs.disaster_months_left) - 1)
		if int(gs.disaster_months_left) == 0:
			EventBus.toast_message.emit("☀️ 【%s】灾情已平息，农桑逐步恢复。" % str(gs.active_disaster))
			gs.active_disaster = ""

	var cur_food: int = int(gs.resources.get("food", 0))
	if cur_food < food_upkeep:
		gs.resources["food"] = 0
		gs.army_starving = true
		gs.popular_morale = maxi(10, int(gs.popular_morale) - 5)
		EventBus.toast_message.emit("⚠️ 仓廪告急！军粮断绝，全军战力下降 20%，请速筹粮草！")
	else:
		gs.resources["food"] = cur_food - food_upkeep
		gs.army_starving = false

	# 3.4 会子通胀与挤兑危机
	var target_inf := 0.0
	if int(gs.silver) < 0:
		target_inf += clampf(float(-gs.silver) / 1600.0, 0.12, 0.45)
	if int(gs.huizi_credit) < 45:
		target_inf += float(45 - int(gs.huizi_credit)) * 0.012
	gs.inflation_rate = clampf(lerpf(float(gs.inflation_rate), target_inf, 0.55), 0.0, 0.80)
	if float(gs.inflation_rate) >= 0.30:
		gs.city_prosperity = maxf(8.0, float(gs.city_prosperity) - 2.2)
		EventBus.toast_message.emit("⚠️ 会子挤兑！物价上涨 +%d%%，征兵与城建费用暴涨！" % int(round(float(gs.inflation_rate) * 100.0)))

	# 3.5 民心与贪腐惩罚
	var morale_delta := 0
	if float(gs.tax_rate) > 0.22:
		morale_delta -= 4
	elif float(gs.tax_rate) <= 0.14:
		morale_delta += 3
	if float(gs.corruption) > 0.25:
		morale_delta -= 4
	if float(gs.city_prosperity) >= 65.0:
		morale_delta += 2
	gs.popular_morale = clampi(int(gs.popular_morale) + morale_delta, 5, 100)

	if float(gs.corruption) > 0.25 or int(gs.popular_morale) < 40:
		var loss := int(float(gs.last_monthly_report.get("tax", 200)) * 0.18)
		gs.silver -= loss
		gs.stats["prestige"] = maxi(5, int(gs.stats["prestige"]) - 2)
		EventBus.toast_message.emit("⚠️ 贪腐民怨并发！地方盗匪滋扰，折损税银 %d 贯、皇威 -2。" % loss)

	# 3.6 对蒙停战倒计时
	if int(gs.mongol_truce_months) > 0:
		gs.mongol_truce_months -= 1
		if int(gs.mongol_truce_months) == 0:
			gs.diplomacy["mongol"] = "war"
			EventBus.toast_message.emit("⚔️ 蒙宋停战期满！漠北铁骑重燃战火！")

	# 3.7 阶段里程碑自动检测提示
	var cur_ev := evaluate_stage(gs, int(gs.current_stage))
	if bool(cur_ev["completed"]) and not gs.completed_stages.has(int(gs.current_stage)):
		EventBus.sound_requested.emit("chime")
		EventBus.toast_message.emit("✨ 【%s】达成条件已齐备！点击顶部「国运」领取阶段大赏！" % str(get_stage_def(int(gs.current_stage))["code"]))

	# 3.8 历史危机波次触发
	_check_historical_waves(gs)

	# 3.9 夏秋动态天灾抽检（6-9月，无活跃历史波次时触发）
	if str(gs.active_disaster) == "" and (int(gs.month) == 7 or int(gs.month) == 9) and int(gs.turn_count) > 4:
		var rng_val := (int(gs.year) * 13 + int(gs.month) * 7 + int(gs.turn_count)) % 10
		if rng_val == 0:
			_trigger_random_disaster(gs)

	# 3.10 深度子系统月度结算（四季农时、航道护航、官僚三维、三年科举、皇子封王、专精建筑、尤里卡、后宫秘闻、临安邸报）
	_process_deep_subsystems(gs)

static func _check_historical_waves(gs: Node) -> void:
	for w in HISTORICAL_WAVES:
		var wid := str(w["id"])
		if gs.triggered_waves.has(wid):
			continue
		if int(gs.year) > int(w["year"]) or (int(gs.year) == int(w["year"]) and int(gs.month) >= int(w["month"])):
			gs.triggered_waves.append(wid)
			if wid in ["wave_1235_ogedei", "wave_1238_xiangyang", "wave_1251_mongke", "wave_1259_diaoyu"] and int(gs.mongol_truce_months) <= 0:
				var spawn_cnt := 2 if wid == "wave_1238_xiangyang" else 3
				EventBus.invasion_wave_spawned.emit(wid, spawn_cnt, "xiangyang")
			var choices: Array = []
			for ch in w["choices"]:
				var eff := str(ch["effect"])
				choices.append({
					"label": str(ch["label"]),
					"callback": func(): apply_wave_choice(gs, eff)
				})
			EventBus.sound_requested.emit("bell")
			EventBus.dialogue_requested.emit(str(w["speaker"]), str(w["title"]), str(w["text"]), choices)
			return

static func _trigger_random_disaster(gs: Node) -> void:
	var disasters := ["两浙水患", "江淮旱灾", "荆湖蝗灾"]
	var dname: String = disasters[(int(gs.year) + int(gs.month)) % disasters.size()]
	gs.active_disaster = dname
	gs.disaster_months_left = 3
	var choices: Array = [
		{"label": "开常平仓放粮赈灾（粮草-180，民心+8，立解灾荒）", "callback": RulesEngine._apply_misc_choice.bind(gs, "disaster_granary", dname)},
		{"label": "派钦差携银赈济并督修水利（实银-160，民心+5，灾期减半）", "callback": RulesEngine._apply_misc_choice.bind(gs, "disaster_envoy", dname)},
		{"label": "令地方自行筹措，国库暂不拨款（民心-10，未来3月减产）", "callback": RulesEngine._apply_misc_choice.bind(gs, "disaster_ignore", dname)},
	]
	EventBus.sound_requested.emit("bell")
	EventBus.dialogue_requested.emit("户部 · 灾情急奏", "天灾预警 · %s" % dname, "地方急报突发【%s】，田亩受损、米价波动！请陛下速降赈灾圣旨：" % dname, choices)

static func apply_wave_choice(gs: Node, eff: String) -> void:
	match eff:
		"wave_ruluo_attack":
			gs.stats["prestige"] = mini(100, int(gs.stats["prestige"]) + 8)
			gs.resources["food"] = maxi(0, int(gs.resources["food"]) - 200)
			gs.war_faction_power = mini(80, int(gs.war_faction_power) + 8)
			gs.diplomacy["mongol"] = "war"
			EventBus.toast_message.emit("⚔️ 王师北出端平入洛！皇威+8，主战派大振！")
		"wave_ruluo_steady":
			gs.resources["food"] = int(gs.resources["food"]) + 260
			gs.silver += 200
			gs.huizi_credit = mini(100, int(gs.huizi_credit) + 5)
			EventBus.toast_message.emit("🌾 圣裁稳健整军，粮草+260、实银+200、会子+5！")
		"wave_1235_defend":
			gs.silver -= 260
			gs.resources["gunpowder"] = int(gs.resources["gunpowder"]) + 90
			gs.stats["prestige"] = mini(100, int(gs.stats["prestige"]) + 6)
			EventBus.toast_message.emit("🔥 军饷火药星夜驰援前线，三路宋军士气高昂！")
		"wave_1235_levy":
			gs.silver += 180
			gs.corruption = clampf(float(gs.corruption) + 0.03, 0.02, 0.55)
			gs.popular_morale = maxi(10, int(gs.popular_morale) - 6)
			EventBus.toast_message.emit("💰 豪绅助饷银+180，然地方贪腐微升、民心略损。")
		"wave_flood_relief":
			gs.resources["food"] = maxi(0, int(gs.resources["food"]) - 280)
			gs.popular_morale = mini(100, int(gs.popular_morale) + 10)
			gs.stats["prestige"] = mini(100, int(gs.stats["prestige"]) + 5)
			EventBus.toast_message.emit("🌾 常平仓大开平粜，两浙百姓齐呼万岁！")
		"wave_flood_audit":
			gs.silver -= 120
			gs.corruption = clampf(float(gs.corruption) - 0.04, 0.02, 0.55)
			gs.popular_morale = mini(100, int(gs.popular_morale) + 4)
			EventBus.toast_message.emit("⚖️ 查办河工硕鼠，朝政贪腐-4%、灾民得安！")
		"wave_1238_strike":
			gs.resources["iron"] = maxi(0, int(gs.resources["iron"]) - 80)
			gs.resources["gunpowder"] = maxi(0, int(gs.resources["gunpowder"]) - 60)
			gs.enemies_defeated += 2
			gs.stats["prestige"] = mini(100, int(gs.stats["prestige"]) + 8)
			EventBus.toast_message.emit("🏆 孟珙夜袭襄阳大捷！连破蒙军两营，威震荆襄！")
		"wave_1238_hold":
			gs.resources["food"] = maxi(0, int(gs.resources["food"]) - 120)
			gs.war_faction_power = mini(80, int(gs.war_faction_power) + 5)
			EventBus.toast_message.emit("🛡️ 襄阳城防坚如磐石，蒙军久攻不下！")
		"wave_locust_save":
			gs.silver -= 180
			gs.popular_morale = mini(100, int(gs.popular_morale) + 8)
			EventBus.toast_message.emit("🌾 悬赏捕蝗奏效，淮西秋粮得以保全！")
		"wave_locust_army":
			gs.resources["food"] = maxi(0, int(gs.resources["food"]) - 220)
			gs.popular_morale = maxi(10, int(gs.popular_morale) - 5)
			EventBus.toast_message.emit("⚠️ 淮西粮产折损 220 石，民心微降。")
		"wave_1251_ally":
			gs.silver -= 240
			gs.diplomacy["dali"] = "alliance"
			gs.policy_points += 40
			EventBus.toast_message.emit("🤝 宋大理盟约巩固，西南防线联防成形！")
		"wave_1251_tech":
			gs.science_points += 65
			gs.resources["gunpowder"] = int(gs.resources["gunpowder"]) + 80
			gs.gewu_faction_power = mini(80, int(gs.gewu_faction_power) + 8)
			EventBus.toast_message.emit("⚙️ 格物院火器研试大进！科研+65、火药+80！")
		"wave_1259_fight":
			gs.resources["food"] = maxi(0, int(gs.resources["food"]) - 260)
			gs.resources["iron"] = maxi(0, int(gs.resources["iron"]) - 100)
			gs.enemies_defeated += 2
			gs.stats["prestige"] = mini(100, int(gs.stats["prestige"]) + 12)
			EventBus.toast_message.emit("🏯 钓鱼城血战大捷！蒙军统帅受挫，天下震动！")
		"wave_1259_truce":
			gs.silver -= 300
			gs.mongol_truce_months = maxi(int(gs.mongol_truce_months), 6)
			gs.diplomacy["mongol"] = "peace"
			gs.peace_faction_power = mini(80, int(gs.peace_faction_power) + 8)
			EventBus.toast_message.emit("📜 蒙宋达成6个月临时停战，抓紧整军备战！")
	EventBus.state_changed.emit()

# ============================================================================
# 4. 军事名将光环 + 补给/缺粮 + 细作减防加成（供 WorldMapHex 调用）
# ============================================================================
static func get_combat_modifiers(gs: Node, atk: Dictionary, def: Dictionary) -> Dictionary:
	var atk_mult := 1.0
	var def_mult := 1.0
	var tags: Array[String] = []

	if str(atk.get("faction", "")) == "song":
		if bool(gs.army_starving):
			atk_mult *= 0.80
			tags.append("缺粮-20%")
		# 名将统率光环（检查在任官僚）
		for off in gs.officials:
			var oname := str(off.get("name", ""))
			if oname == "孟珙" and str(atk.get("domain", "land")) == "land":
				atk_mult *= 1.10
				tags.append("孟珙统帅+10%")
			elif oname == "秦九韶" and int(atk.get("rng", 1)) >= 2:
				atk_mult *= 1.10
				tags.append("秦九韶火器+10%")
		# 阶段永久国运
		if gs.completed_stages.has(3):
			atk_mult *= 1.12
		if gs.completed_stages.has(4) and int(atk.get("rng", 1)) >= 2:
			atk_mult *= 1.15
		# 皇城司细作对敌减防
		var def_fac := str(def.get("faction", ""))
		if int(gs.spy_debuffs.get(def_fac, 0)) > 0:
			def_mult *= 0.85
			tags.append("细作破防")

	if str(def.get("faction", "")) == "song":
		if bool(gs.army_starving):
			def_mult *= 0.85
		for off in gs.officials:
			var oname := str(off.get("name", ""))
			if oname == "余玠":
				def_mult *= 1.12
			elif oname == "文天祥" and int(def.get("hp", 100)) < int(def.get("max_hp", 100)) * 0.5:
				def_mult *= 1.15
		if gs.completed_stages.has(2):
			def_mult *= 1.15

	return {"atk_mult": atk_mult, "def_mult": def_mult, "tags": tags}

# ============================================================================
# 5. 四大外交动作（市舶通商 / 蒙宋议和 / 皇城司细作 / 和亲质子）
# ============================================================================
static func sign_maritime_treaty(gs: Node, fid: String) -> Dictionary:
	if bool(gs.maritime_treaties.get(fid, false)):
		return {"ok": false, "msg": "已与该国签订市舶通商条约。"}
	if int(gs.emperor_energy) < 1:
		return {"ok": false, "msg": "圣躬精力不足（需 1 点精力）。"}
	if int(gs.silver) < 150:
		return {"ok": false, "msg": "国库实银不足（需 150 贯使节礼金）。"}
	gs.emperor_energy -= 1
	gs.silver -= 150
	gs.maritime_treaties[fid] = true
	if str(gs.diplomacy.get(fid, "neutral")) == "neutral":
		gs.diplomacy[fid] = "peace"
	EventBus.sound_requested.emit("seal")
	EventBus.toast_message.emit("⛵ 市舶通商条约签订成功！每月稳定增收 65 贯海贸税银。")
	EventBus.state_changed.emit()
	return {"ok": true, "msg": "签订成功"}

static func negotiate_mongol_truce(gs: Node) -> Dictionary:
	if int(gs.mongol_truce_months) > 0:
		return {"ok": false, "msg": "当前正处于蒙宋停战期内（余 %d 月）。" % int(gs.mongol_truce_months)}
	if int(gs.emperor_energy) < 2:
		return {"ok": false, "msg": "圣躬精力不足（需 2 点精力）。"}
	if int(gs.silver) < 350:
		return {"ok": false, "msg": "岁币礼银不足（需 350 贯）。"}
	gs.emperor_energy -= 2
	gs.silver -= 350
	gs.mongol_truce_months = 12
	gs.diplomacy["mongol"] = "peace"
	gs.stats["prestige"] = maxi(5, int(gs.stats["prestige"]) - 5)
	gs.peace_faction_power = mini(80, int(gs.peace_faction_power) + 6)
	gs.war_faction_power = maxi(10, int(gs.war_faction_power) - 6)
	EventBus.sound_requested.emit("scroll")
	EventBus.toast_message.emit("📜 蒙宋达成 12 个月停战和约！岁币-350贯、皇威-5，请抓紧休养生息。")
	EventBus.state_changed.emit()
	return {"ok": true, "msg": "停战12个月"}

static func break_mongol_truce(gs: Node) -> Dictionary:
	gs.mongol_truce_months = 0
	gs.diplomacy["mongol"] = "war"
	gs.stats["prestige"] = mini(100, int(gs.stats["prestige"]) + 5)
	gs.war_faction_power = mini(80, int(gs.war_faction_power) + 6)
	EventBus.sound_requested.emit("horn")
	EventBus.toast_message.emit("⚔️ 诏告天下北伐抗蒙！停战作废，皇威+5，三军枕戈待旦！")
	EventBus.state_changed.emit()
	return {"ok": true, "msg": "重启北伐"}

static func dispatch_huangchengsi_spy(gs: Node, target_fid: String) -> Dictionary:
	if int(gs.emperor_energy) < 2:
		return {"ok": false, "msg": "圣躬精力不足（需 2 点精力）。"}
	if int(gs.silver) < 120:
		return {"ok": false, "msg": "密探经费不足（需 120 贯）。"}
	gs.emperor_energy -= 2
	gs.silver -= 120
	gs.spy_debuffs[target_fid] = int(gs.spy_debuffs.get(target_fid, 0)) + 3
	EventBus.sound_requested.emit("scroll")
	EventBus.toast_message.emit("🕵️ 皇城司细作已潜入【%s】！敌军防御削弱 15%（持续3回合）。" % target_fid)
	EventBus.state_changed.emit()
	return {"ok": true, "msg": "细作潜入成功"}

static func royal_marriage_diplomacy(gs: Node, fid: String) -> Dictionary:
	if int(gs.emperor_energy) < 2:
		return {"ok": false, "msg": "圣躬精力不足（需 2 点精力）。"}
	if int(gs.silver) < 260:
		return {"ok": false, "msg": "聘礼不足（需 260 贯）。"}
	gs.emperor_energy -= 2
	gs.silver -= 260
	var cur_rel := str(gs.diplomacy.get(fid, "neutral"))
	if cur_rel == "alliance":
		gs.diplomacy[fid] = "tribute"
	else:
		gs.diplomacy[fid] = "alliance"
	# 若对应邦国有异域公主且尚未入宫，则迎入后宫
	for t in DIPLO_TARGETS:
		if str(t["id"]) == fid:
			var hkey := "diplomacy_" + fid
			if not gs.harem.has(hkey):
				gs.harem[hkey] = {
					"name": str(t["princess"]), "rank": "昭仪", "palace": "瀚海轩",
					"favor": 62, "origin": str(t["name"]) + "和亲", "buff": str(t["buff"]), "portrait": "foreign"
				}
			break
	gs.stats["prestige"] = mini(100, int(gs.stats["prestige"]) + 4)
	EventBus.sound_requested.emit("fanfare")
	EventBus.toast_message.emit("👑 和亲邦交达成！与【%s】升格为【%s】，皇威+4！" % [fid, str(gs.diplomacy[fid])])
	EventBus.state_changed.emit()
	return {"ok": true, "msg": "和亲结盟成功"}

# ============================================================================
# 6. 四季节气农时、水路航道护航、官僚三维、皇子封王、专精建筑与沉浸奇遇
# ============================================================================
const CITY_FACILITIES: Dictionary = {
	"shibo":    {"name": "市舶司",   "cost_silver": 240, "cost_timber": 40, "desc": "月增海贸实银 +75 贯"},
	"junqi":    {"name": "军器监",   "cost_silver": 260, "cost_timber": 50, "desc": "月增精铁 +22、火药 +18（点亮焦炭炼铁尤里卡）"},
	"changping":{"name": "常平仓",   "cost_silver": 180, "cost_timber": 35, "desc": "月增粮草 +70，天灾减损减半"},
	"gewu":     {"name": "格物书院", "cost_silver": 280, "cost_timber": 45, "desc": "月增科研点 +28"},
}

const PRINCE_POSTS: Dictionary = {
	"xiangyang": {"name": "镇守襄阳", "desc": "荆襄守城+15% · 全军攻击+5%"},
	"quanzhou":  {"name": "督理泉州", "desc": "每月市舶海贸 +90 贯"},
	"chengdu":   {"name": "安抚成都", "desc": "每月巴蜀粮草 +80、精铁 +25"},
	"linan":     {"name": "临安监国", "desc": "每月策略点 +12、贪腐 -0.5%"},
}

static func get_season_modifiers(m: int) -> Dictionary:
	if m >= 3 and m <= 5:
		return {"name": "春耕", "food_mult": 1.15, "winter_harsh": false}
	elif m >= 6 and m <= 8:
		return {"name": "夏长", "food_mult": 1.0, "winter_harsh": false}
	elif m >= 9 and m <= 11:
		return {"name": "秋收", "food_mult": 1.55, "winter_harsh": false}
	return {"name": "冬藏", "food_mult": 0.75, "winter_harsh": true}

static func compute_waterway_safety(gs: Node) -> int:
	var navy_cnt := 0
	for u in gs.world_units_snapshot:
		if str(u.get("faction", "")) == "song" and str(u.get("domain", "")) == "sea":
			navy_cnt += 1
	var base_s := 55 + navy_cnt * 15
	if str(gs.diplomacy.get("mongol", "war")) == "war":
		base_s -= 18
	if gs.has_tech("tech_fuchuan_ship"):
		base_s += 8
	if gs.has_policy("pol_maritime_hub"):
		base_s += 10
	return clampi(base_s, 15, 100)

static func _process_deep_subsystems(gs: Node) -> void:
	# A. 四季节气农时修正
	var smod := get_season_modifiers(int(gs.month))
	var food_delta := int(round(160.0 * (float(smod["food_mult"]) - 1.0)))
	if food_delta != 0:
		gs.resources["food"] = maxi(0, int(gs.resources["food"]) + food_delta)

	# B. 航道与运粮/商船护航结算
	var ws := compute_waterway_safety(gs)
	gs.waterway_safety = ws
	if ws >= 70:
		var bonus := int(float(gs.last_monthly_report.get("trade", 150)) * 0.15)
		gs.silver += bonus
	elif ws < 45 and str(gs.diplomacy.get("mongol", "war")) == "war":
		var raid_s := 75
		var raid_f := 60
		gs.silver -= raid_s
		gs.resources["food"] = maxi(0, int(gs.resources["food"]) - raid_f)
		EventBus.toast_message.emit("⚠️ 江海航道水师空虚！运粮商船遭袭，折损实银 %d、粮草 %d！" % [raid_s, raid_f])

	# C. 官僚三维（清廉/忠诚）与朝堂恐慌度自然衰减
	var corrupt_add := 0.0
	var disloyal_cnt := 0
	for off in gs.officials:
		var integ: int = int(off.get("integrity", 65))
		var loy: int = int(off.get("loyalty", 70))
		if integ < 45:
			corrupt_add += 0.004
		if loy < 45:
			disloyal_cnt += 1
	if corrupt_add > 0.0:
		gs.corruption = clampf(float(gs.corruption) + corrupt_add, 0.02, 0.55)
	if disloyal_cnt > 0:
		gs.silver -= disloyal_cnt * 35
	if int(gs.court_fear) > 0:
		gs.court_fear = maxi(0, int(gs.court_fear) - 6)

	# D. 三年一科举自动诏告（1235、1238、1241... 2月）
	if int(gs.month) == 2 and (int(gs.year) - 1235) >= 0 and (int(gs.year) - 1235) % 3 == 0:
		if gs.has_method("hold_imperial_exam"):
			gs.hold_imperial_exam()
		else:
			EventBus.toast_message.emit("📜 三年一届大宋礼部春闱放榜！可前往早朝选拔寒门/世家/格物新秀。")

	# E. 皇子成年封王派驻加成
	for h in gs.heirs:
		var post := str(h.get("governor_city", ""))
		if post == "quanzhou":
			gs.silver += 90
		elif post == "chengdu":
			gs.resources["food"] = int(gs.resources["food"]) + 80
			gs.resources["iron"] = int(gs.resources["iron"]) + 25
		elif post == "linan":
			gs.policy_points += 12
			gs.corruption = clampf(float(gs.corruption) - 0.005, 0.02, 0.55)

	# F. 名城功能专精建筑月度产出
	var has_junqi := false
	for cid in gs.city_buildings:
		var b_arr: Array = gs.city_buildings[cid]
		for bkey in b_arr:
			match str(bkey):
				"shibo":
					gs.silver += 75
				"junqi":
					has_junqi = true
					gs.resources["iron"] = int(gs.resources["iron"]) + 22
					gs.resources["gunpowder"] = int(gs.resources["gunpowder"]) + 18
				"changping":
					gs.resources["food"] = int(gs.resources["food"]) + 70
				"gewu":
					gs.science_points += 28

	# G. 科技尤里卡自动检测
	var sea_cnt := 0
	for fid in gs.maritime_treaties:
		if bool(gs.maritime_treaties[fid]):
			sea_cnt += 1
	if sea_cnt >= 2:
		gs.trigger_eureka("tech_compass_chart", "签订多国市舶条约，航海罗盘研发减半")
	if has_junqi:
		gs.trigger_eureka("tech_coke_iron", "名城军器监落成，焦炭炼铁研发减半")

	# H. 春秋概率触发后宫秘闻随机事件
	if (int(gs.month) == 4 or int(gs.month) == 10) and int(gs.turn_count) > 2:
		if (int(gs.year) * 5 + int(gs.month)) % 4 == 0:
			_trigger_harem_secret_event(gs)

	# I. 生成当月《临安邸报》极简头条
	gs.latest_gazette = build_monthly_gazette(gs)

static func on_official_purged(gs: Node) -> void:
	gs.court_fear = mini(100, int(gs.court_fear) + 18)
	if int(gs.court_fear) >= 50:
		for off in gs.officials:
			off["loyalty"] = maxi(15, int(off.get("loyalty", 70)) - 8)
		EventBus.toast_message.emit("⚠️ 连续抄家引发百官恐慌（%d）！朝臣忠诚普降，谨防派系反扑！" % int(gs.court_fear))

static func assign_prince_governor(gs: Node, heir_idx: int, city_id: String) -> Dictionary:
	if heir_idx < 0 or heir_idx >= gs.heirs.size():
		return {"ok": false, "msg": "皇子索引无效。"}
	var h: Dictionary = gs.heirs[heir_idx]
	if int(h.get("age", 6)) < 12:
		return {"ok": false, "msg": "皇子【%s】尚未年满12岁，暂不可封王外派。" % str(h["name"])}
	if not PRINCE_POSTS.has(city_id):
		return {"ok": false, "msg": "未知派驻名城。"}
	h["governor_city"] = city_id
	EventBus.sound_requested.emit("fanfare")
	EventBus.toast_message.emit("👑 册封皇子【%s】为亲王，赴任【%s】！" % [str(h["name"]), str(PRINCE_POSTS[city_id]["name"])])
	EventBus.state_changed.emit()
	return {"ok": true, "msg": "封王派驻成功"}

static func build_city_facility(gs: Node, city_id: String, fkey: String) -> Dictionary:
	if not CITY_FACILITIES.has(fkey):
		return {"ok": false, "msg": "未知专精设施。"}
	var fdef: Dictionary = CITY_FACILITIES[fkey]
	var cur_list: Array = gs.city_buildings.get(city_id, [])
	if cur_list.has(fkey):
		return {"ok": false, "msg": "该城已建成【%s】。" % str(fdef["name"])}
	var cost_s := int(round(float(fdef["cost_silver"]) * (1.0 + float(gs.inflation_rate))))
	var cost_t := int(fdef["cost_timber"])
	if int(gs.silver) < cost_s or int(gs.resources.get("timber", 0)) < cost_t:
		return {"ok": false, "msg": "银两(需%d)或珍木(需%d)不足。" % [cost_s, cost_t]}
	gs.silver -= cost_s
	gs.resources["timber"] = int(gs.resources["timber"]) - cost_t
	cur_list.append(fkey)
	gs.city_buildings[city_id] = cur_list
	if fkey == "junqi":
		gs.trigger_eureka("tech_coke_iron", "军器监落成")
	EventBus.sound_requested.emit("coin")
	EventBus.toast_message.emit("🏯 【%s】建成专精设施【%s】！" % [city_id, str(fdef["name"])])
	EventBus.state_changed.emit()
	return {"ok": true, "msg": "兴建完成"}

static func go_incognito_adventure(gs: Node) -> Dictionary:
	if int(gs.emperor_energy) < 1:
		return {"ok": false, "msg": "圣躬精力不足（微服私访需 1 点精力）。"}
	gs.emperor_energy -= 1
	gs.is_incognito = true
	var idx := (int(gs.turn_count) + int(gs.month) * 3 + int(gs.silver)) % 4
	var title := ""
	var text := ""
	var choices: Array = []
	match idx:
		0:
			title = "瓦舍茶楼 · 暗访贪吏账册"
			text = "微服步入临安御街茶楼，听闻两浙盐运判官勾结豪商私吞官盐。小二低声称其账房就在后巷！"
			choices = [
				{"label": "密召皇城司突袭抄没（实银+220，贪腐-3%）", "callback": RulesEngine._apply_misc_choice.bind(gs, "incog_salt_raid", "")},
				{"label": "打草惊蛇令其暗中退赃（实银+120，民心+4）", "callback": RulesEngine._apply_misc_choice.bind(gs, "incog_salt_warn", "")},
			]
		1:
			title = "钱塘码头 · 偶遇民间神匠"
			text = "在钱塘江畔偶遇一位精通水力风箱与火药配比的落第工匠，正因无资财买铁而叹息。"
			choices = [
				{"label": "赐银100贯招入皇家格物院（科研+45，火药+40）", "callback": RulesEngine._apply_misc_choice.bind(gs, "incog_craft_hire", "")},
				{"label": "勉励数语赐酒而别（皇威+2，民心+3）", "callback": RulesEngine._apply_misc_choice.bind(gs, "incog_craft_drink", "")},
			]
		2:
			title = "米市风波 · 体察民间疾苦"
			text = "城南米行前百姓排起长龙，老妪叹息会子折价、新米偏贵。你决定："
			choices = [
				{"label": "暗中命户部平价抛粮稳市（粮-100，民心+9，会子+4）", "callback": RulesEngine._apply_misc_choice.bind(gs, "incog_rice_sell", "")},
				{"label": "记下市情回宫议政（策略+25，精力不白费）", "callback": RulesEngine._apply_misc_choice.bind(gs, "incog_rice_note", "")},
			]
		_:
			title = "西湖书院 · 寒门士子论政"
			text = "白堤茶肆中几名太学生慷慨陈词北伐与革弊之策，见解颇为老辣。"
			choices = [
				{"label": "破格召见赐宴论政（策略+30，皇威+4，主战+4%）", "callback": RulesEngine._apply_misc_choice.bind(gs, "incog_scholar_war", "")},
				{"label": "暗中记名留待春闱（科研+25，格物+4%）", "callback": RulesEngine._apply_misc_choice.bind(gs, "incog_scholar_gewu", "")},
			]
	EventBus.sound_requested.emit("scroll")
	EventBus.dialogue_requested.emit("微服私访 · 临安市井", title, text, choices)
	EventBus.state_changed.emit()
	return {"ok": true, "msg": "微服出宫"}

static func trigger_battle_prisoner_event(gs: Node, enemy_name: String, enemy_id: String) -> void:
	var is_siege_craft := (enemy_id == "mongol_trebuchet" or enemy_id.find("cannon") != -1)
	var p_title := "战场俘获 · %s" % ("西域回回炮匠" if is_siege_craft else ("%s 降将" % enemy_name))
	var p_text := "王师大捷，活捉敌军【%s】核心将佐与随军工匠，如何处置？" % enemy_name
	var choices: Array = [
		{"label": "厚礼劝降入仕（科研+35，精铁+30，战马+15）", "callback": RulesEngine._apply_misc_choice.bind(gs, "prisoner_recruit", "")},
		{"label": "索要赎金放归（实银+240，战马+25）", "callback": RulesEngine._apply_misc_choice.bind(gs, "prisoner_ransom", "")},
		{"label": "斩首祭旗立威（皇威+6，主战派+5%）", "callback": RulesEngine._apply_misc_choice.bind(gs, "prisoner_execute", "")},
	]
	EventBus.dialogue_requested.emit("前线捷报 · 俘虏处置", p_title, p_text, choices)

static func _trigger_harem_secret_event(gs: Node) -> void:
	var choices: Array = [
		{"label": "赏赐织锦嘉奖并召皇子同席（皇子才干+3，实银-60）", "callback": RulesEngine._apply_misc_choice.bind(gs, "harem_banquet", "")},
		{"label": "收下异域珍玩充实格物与国库（科研+25，实银+90）", "callback": RulesEngine._apply_misc_choice.bind(gs, "harem_treasure", "")},
	]
	EventBus.dialogue_requested.emit("坤宁殿 · 宫廷秘闻", "后宫雅集与献宝", "春日御花园雅集，众妃嫔呈上江南新贡与西域星图奇珍，并请圣上考校诸皇子功课。", choices)

static func _apply_misc_choice(gs: Node, code: String, extra: String = "") -> void:
	match code:
		"disaster_granary":
			gs.resources["food"] = maxi(0, int(gs.resources["food"]) - 180)
			gs.popular_morale = mini(100, int(gs.popular_morale) + 8)
			gs.active_disaster = ""
			gs.disaster_months_left = 0
			EventBus.toast_message.emit("🌾 开仓放粮安民，【%s】已化险为夷！" % extra)
		"disaster_envoy":
			gs.silver -= 160
			gs.popular_morale = mini(100, int(gs.popular_morale) + 5)
			gs.disaster_months_left = 1
			EventBus.toast_message.emit("🏯 钦差抵境赈灾，【%s】灾情大为缓和！" % extra)
		"disaster_ignore":
			gs.popular_morale = maxi(10, int(gs.popular_morale) - 10)
			EventBus.toast_message.emit("⚠️ 未加赈济，【%s】引发流民四起，粮产骤减！" % extra)
		"incog_salt_raid":
			gs.silver += 220
			gs.corruption = clampf(float(gs.corruption) - 0.03, 0.02, 0.55)
			EventBus.toast_message.emit("🕵️ 暗访破获盐贪大案！追回实银 220 贯、贪腐-3%！")
		"incog_salt_warn":
			gs.silver += 120
			gs.popular_morale = mini(100, int(gs.popular_morale) + 4)
			EventBus.toast_message.emit("📜 盐吏惶恐退赃，市价回稳，民心+4！")
		"incog_craft_hire":
			gs.silver -= 100
			gs.science_points += 45
			gs.resources["gunpowder"] = int(gs.resources["gunpowder"]) + 40
			EventBus.toast_message.emit("⚙️ 民间神匠入格物院！科研+45、火药+40！")
		"incog_craft_drink":
			gs.stats["prestige"] = mini(100, int(gs.stats["prestige"]) + 2)
			gs.popular_morale = mini(100, int(gs.popular_morale) + 3)
			EventBus.toast_message.emit("🍵 与民同乐，贤名远播临安！")
		"incog_rice_sell":
			gs.resources["food"] = maxi(0, int(gs.resources["food"]) - 100)
			gs.popular_morale = mini(100, int(gs.popular_morale) + 9)
			gs.huizi_credit = mini(100, int(gs.huizi_credit) + 4)
			EventBus.toast_message.emit("🌾 平价放粮安民！民心+9、会子信用+4！")
		"incog_rice_note":
			gs.policy_points += 25
			EventBus.toast_message.emit("📝 掌握真实市情，治国策略点 +25！")
		"incog_scholar_war":
			gs.policy_points += 30
			gs.stats["prestige"] = mini(100, int(gs.stats["prestige"]) + 4)
			gs.war_faction_power = mini(80, int(gs.war_faction_power) + 4)
			EventBus.toast_message.emit("📚 寒门才俊感念圣恩，策略+30、皇威+4！")
		"incog_scholar_gewu":
			gs.science_points += 25
			gs.gewu_faction_power = mini(80, int(gs.gewu_faction_power) + 4)
			EventBus.toast_message.emit("⚙️ 录名太学新锐，科研+25！")
		"prisoner_recruit":
			gs.science_points += 35
			gs.resources["iron"] = int(gs.resources["iron"]) + 30
			gs.resources["horses"] = int(gs.resources["horses"]) + 15
			EventBus.toast_message.emit("🤝 敌将工匠归心大宋！科研+35、精铁+30、战马+15！")
		"prisoner_ransom":
			gs.silver += 240
			gs.resources["horses"] = int(gs.resources["horses"]) + 25
			EventBus.toast_message.emit("💰 敌部纳银赎人！国库+240贯、战马+25！")
		"prisoner_execute":
			gs.stats["prestige"] = mini(100, int(gs.stats["prestige"]) + 6)
			gs.war_faction_power = mini(80, int(gs.war_faction_power) + 5)
			EventBus.toast_message.emit("⚔️ 阵前祭旗震慑漠北！皇威+6，三军士气大振！")
		"harem_banquet":
			gs.silver -= 60
			for h in gs.heirs:
				h["admin"] = mini(100, int(h.get("admin", 40)) + 3)
			EventBus.toast_message.emit("👑 后宫和睦，诸皇子学业精进！")
		"harem_treasure":
			gs.science_points += 25
			gs.silver += 90
			EventBus.toast_message.emit("🎁 后宫献宝助国，科研+25、实银+90！")
	EventBus.state_changed.emit()

static func build_monthly_gazette(gs: Node) -> Array[String]:
	var smod := get_season_modifiers(int(gs.month))
	var lines: Array[String] = []
	lines.append("【节气农时】端平%d年%d月（%s）：农产系数 %.0f%%，仓廪余粮 %d 石。" % [
		int(gs.year) - 1233, int(gs.month), str(smod["name"]), float(smod["food_mult"]) * 100.0, int(gs.resources.get("food", 0))
	])
	var inf_pct := int(round(float(gs.inflation_rate) * 100.0))
	lines.append("【市井行情】临安会子信用 %d，物价指数 +%d%%，民心 %d。" % [int(gs.huizi_credit), inf_pct, int(gs.popular_morale)])
	lines.append("【江海航道】长江与海丝航道安全度 %d%%，在册市舶条约 %d 邦。" % [int(gs.waterway_safety), gs.maritime_treaties.size()])
	var war_str := "蒙宋停战余 %d 月" % int(gs.mongol_truce_months) if int(gs.mongol_truce_months) > 0 else "北境与蒙元激战中（已破敌 %d 支）" % int(gs.enemies_defeated)
	lines.append("【边关战报】%s；朝堂三派：主战%d%% / 主和%d%% / 格物%d%%。" % [
		war_str, int(gs.war_faction_power), int(gs.peace_faction_power), int(gs.gewu_faction_power)
	])
	return lines
