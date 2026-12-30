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

static func _check_historical_waves(gs: Node) -> void:
	for w in HISTORICAL_WAVES:
		var wid := str(w["id"])
		if gs.triggered_waves.has(wid):
			continue
		if int(gs.year) > int(w["year"]) or (int(gs.year) == int(w["year"]) and int(gs.month) >= int(w["month"])):
			gs.triggered_waves.append(wid)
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
		{"label": "开常平仓放粮赈灾（粮草-180，民心+8，立解灾荒）", "callback": func():
			gs.resources["food"] = maxi(0, int(gs.resources["food"]) - 180)
			gs.popular_morale = mini(100, int(gs.popular_morale) + 8)
			gs.active_disaster = ""
			gs.disaster_months_left = 0
			EventBus.toast_message.emit("🌾 开仓放粮安民，【%s】已化险为夷！" % dname)
			EventBus.state_changed.emit()
		},
		{"label": "派钦差携银赈济并督修水利（实银-160，民心+5，灾期减半）", "callback": func():
			gs.silver -= 160
			gs.popular_morale = mini(100, int(gs.popular_morale) + 5)
			gs.disaster_months_left = 1
			EventBus.toast_message.emit("🏯 钦差抵境赈灾，【%s】灾情大为缓和！" % dname)
			EventBus.state_changed.emit()
		},
		{"label": "令地方自行筹措，国库暂不拨款（民心-10，未来3月减产）", "callback": func():
			gs.popular_morale = maxi(10, int(gs.popular_morale) - 10)
			EventBus.toast_message.emit("⚠️ 未加赈济，【%s】引发流民四起，粮产骤减！" % dname)
			EventBus.state_changed.emit()
		},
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
