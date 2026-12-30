extends Node
## 《临安风云：山河与沧溟》全局帝国状态与核心模拟引擎
## 整合：四时代双科技国策树、会子经济与78城商路、早朝派系与奏折、皇城司反贪、后宫与立储、北方名城复苏、外交与多槽位存档

const TIME_SLOTS := ["卯时·早朝", "午时·理政巡游", "酉时·暮色夜市", "亥时·大内休养"]
const SEASONS := ["春", "夏", "秋", "冬"]
const SAVE_DIR := "user://saves/"

# 时间（1234年端平元年正月开局）
var year: int = 1234
var month: int = 1
var time_slot: int = 0 # 0..3
var era: int = 1 # 1..4
var turn_count: int = 1

# 皇帝状态
var emperor_name: String = "赵昀"
var is_incognito: bool = false
var current_capital: String = "临安"
var stats: Dictionary = {
	"prestige": 55,
	"admin": 52,
	"martial": 48,
	"arts": 60,
	"health": 88,
	"benevolence": 55
}

# 财政、会子金融与经济引导
var silver: int = 1800
var huizi_credit: int = 78
var tax_rate: float = 0.16
var corruption: float = 0.18
var city_prosperity: float = 52.0
var city_focus: String = "balanced" # balanced | trade | industry | culture
var last_monthly_report: Dictionary = {
	"tax": 420, "trade": 210, "tribute": 0, "upkeep": 260, "net": 370, "active_routes": 6, "blocked_routes": 0
}

# 6 大战略资源
var resources: Dictionary = {
	"food": 1200, "iron": 260, "coal": 80, "gunpowder": 180, "horses": 60, "timber": 220
}

# 皇城扩建等级（0..3）
var palace_levels: Dictionary = {
	"geology_hall": 1, "war_room": 1, "harem_wings": 1,
	"garden_med": 1, "foreign_hall": 0, "airship_tower": 0
}
var northern_palace_unlocked: bool = false
var northern_palace_rebuilt: bool = false

# 北方收复名城复苏进度 {city_id: {name, stage(1..4), progress(0..100), governor, focus}}
var northern_cities: Dictionary = {}

# 双树科技与国策
var unlocked_techs: Array[String] = ["tech_thunder_bomb", "tech_fuchuan_ship", "tech_kite_scout"]
var unlocked_policies: Array[String] = ["pol_cut_redundant"]
var eurekas: Dictionary = {}
var science_points: int = 65
var policy_points: int = 45

# 圣躬精力与内政 2.0 状态
var emperor_energy: int = 10
var max_emperor_energy: int = 10
var inflation_rate: float = 0.0
var monopolies: Dictionary = {"salt": true, "iron": true, "tea": false}
var court_posts: Dictionary = {}
var provinces: Dictionary = {}
var exam_candidates: Array[Dictionary] = []
var last_exam_turn: int = 0
var active_chains: Array[Dictionary] = []
var completed_chain_ids: Array[String] = []

# 朝堂三派（主战/主和/格物 合计100%）、早朝议题、奏折与皇城司监控
var war_faction_power: int = 42   # 主战派（孟珙/余玠/陆秀夫/文天祥）
var peace_faction_power: int = 38 # 主和权臣派（贾似道/史嵩之/丁大全）
var gewu_faction_power: int = 20  # 格物革新派（秦九韶等）
var morning_debate_done: bool = false
var current_debate: Dictionary = {}
var memorials: Array[Dictionary] = []
var officials: Array[Dictionary] = []

# 后宫六院 + 战后俘获异域妃嫔
var harem: Dictionary = {
	"xie_queen": {"name": "谢道清", "rank": "皇后", "palace": "坤宁殿", "favor": 75, "origin": "大宋名门", "buff": "健康恢复+8 / 后宫安定", "portrait": "xie"},
	"jia_consort": {"name": "贾贵妃", "rank": "贵妃", "palace": "丽华阁", "favor": 60, "origin": "外戚", "buff": "筹饷+15%（增主和派势力）", "portrait": "jia"},
	"su_waner": {"name": "苏婉儿", "rank": "淑妃", "palace": "翠微轩", "favor": 68, "origin": "江南才女", "buff": "才艺+6 / 科研+8%", "portrait": "su"},
	"lin_wanlan": {"name": "林挽澜", "rank": "婕妤", "palace": "观海楼", "favor": 58, "origin": "泉州航海世家", "buff": "水师攻防+8% / 海贸+10%", "portrait": "lin"}
}

# 尚书房皇子培养与立储
var heirs: Array[Dictionary] = [
	{"id": "prince_qi", "name": "赵禥", "age": 8, "admin": 42, "martial": 34, "arts": 50, "tutor": "陆秀夫", "is_crown": false},
	{"id": "prince_shi", "name": "赵昰", "age": 6, "admin": 38, "martial": 48, "arts": 40, "tutor": "孟珙", "is_crown": false},
]

# 外交关系 {faction_id: "war"|"neutral"|"peace"|"alliance"|"tribute"}
var diplomacy: Dictionary = {
	"mongol": "war",
	"golden_horde": "war",
	"chagatai": "war",
	"japan": "neutral",
	"goryeo": "peace",
	"dai_viet": "peace",
	"dali": "alliance",
	"ryukyu": "tribute",
	"arab": "neutral",
	"india": "neutral",
	"byzantium": "neutral",
	"venice": "peace",
	"europe": "neutral",
}

# 大地图战棋持久快照（由 WorldMapHex 同步用于存档/读档与全局结算）
var city_owners: Dictionary = {}
var world_units_snapshot: Array[Dictionary] = []
var captured_capitals: Array[String] = []
var game_data: Dictionary = {}
var battle_victory_shown: bool = false

# 完整游戏规则引擎状态（五大历史阶段 / 民心与军粮 / 历史波次 / 停战与细作 / 临安陷落判负）
var current_stage: int = 1
var completed_stages: Array[int] = []
var popular_morale: int = 72
var army_starving: bool = false
var mongol_truce_months: int = 0
var enemies_defeated: int = 0
var active_disaster: String = ""
var disaster_months_left: int = 0
var triggered_waves: Array[String] = []
var maritime_treaties: Dictionary = {}
var spy_debuffs: Dictionary = {}
var linan_fallen: bool = false
var court_fear: int = 0
var waterway_safety: int = 65
var city_buildings: Dictionary = {}
var latest_gazette: Array[String] = []

func _ready() -> void:
	_load_game_data()
	_init_domestic_defaults()
	_generate_monthly_memorials()
	_generate_morning_debate()

func _init_domestic_defaults() -> void:
	officials = DomesticSystem.make_initial_officials()
	court_posts = DomesticSystem.make_initial_court_posts()
	provinces = DomesticSystem.make_initial_provinces()
	monopolies = {"salt": true, "iron": true, "tea": false}
	emperor_energy = 10
	max_emperor_energy = 10
	inflation_rate = 0.0
	war_faction_power = 42
	peace_faction_power = 38
	gewu_faction_power = 20
	exam_candidates.clear()
	last_exam_turn = 0
	active_chains.clear()
	completed_chain_ids.clear()
	current_stage = 1
	completed_stages.clear()
	popular_morale = 72
	army_starving = false
	mongol_truce_months = 0
	enemies_defeated = 0
	active_disaster = ""
	disaster_months_left = 0
	triggered_waves.clear()
	maritime_treaties = {"ryukyu": true}
	spy_debuffs.clear()
	linan_fallen = false
	court_fear = 0
	waterway_safety = 65
	city_buildings = {"linan": ["changping"], "quanzhou": ["shibo"]}
	latest_gazette = RulesEngine.build_monthly_gazette(self)
	_try_spawn_memorial_chain()

func _load_game_data() -> void:
	var path := "res://data/game_data.json"
	if FileAccess.file_exists(path):
		var file := FileAccess.open(path, FileAccess.READ)
		var parsed = JSON.parse_string(file.get_as_text())
		if typeof(parsed) == TYPE_DICTIONARY:
			game_data = parsed

func get_era_name() -> String:
	var names: Array = game_data.get("era_names", ["时代Ⅰ·抗蒙守成", "时代Ⅱ·中原复兴", "时代Ⅲ·远洋大航海", "时代Ⅳ·大宋工业革命"])
	var idx := clampi(era - 1, 0, names.size() - 1)
	return str(names[idx])

func get_season_name() -> String:
	return SEASONS[int(float(month - 1) / 3.0) % 4]

func get_date_string() -> String:
	return "端平%d年(%d年) %s·%d月 · %s" % [year - 1233, year, get_season_name(), month, TIME_SLOTS[time_slot]]

# ============================================================================
# 时间推进与月度帝国结算引擎
# ============================================================================
func advance_time() -> void:
	time_slot += 1
	if time_slot >= 4:
		time_slot = 0
		month += 1
		turn_count += 1
		if month > 12:
			month = 1
			year += 1
			for h in heirs:
				h["age"] = int(h["age"]) + 1
		_process_monthly_economy()
		_process_domestic_monthly()
		_process_northern_recovery()
		_process_heirs_monthly()
		_generate_monthly_memorials()
		_generate_morning_debate()
		morning_debate_done = false
	EventBus.time_advanced.emit(year, month, time_slot)
	EventBus.state_changed.emit()

func _process_monthly_economy() -> void:
	var song_cities := 0
	for cid in city_owners:
		if str(city_owners[cid]) == "song":
			song_cities += 1
	song_cities = maxi(song_cities, 12)

	var tax_mult := 1.25 if has_policy("pol_return_bianjing") else 1.0
	var base_tax: int = int((260.0 + float(song_cities) * 18.0 + city_prosperity * 7.5) * (tax_rate / 0.16) * (1.0 - corruption) * tax_mult)

	# 商路与特产收益计算
	var trade_mult := 1.0
	if has_tech("tech_fuchuan_ship"): trade_mult += 0.15
	if has_tech("tech_compass_chart"): trade_mult += 0.35
	if has_policy("pol_maritime_hub"): trade_mult += 0.35
	if city_focus == "trade": trade_mult += 0.20
	var goods_val := 0
	var goods_tbl: Dictionary = game_data.get("city_goods", {})
	for cid in goods_tbl:
		if str(city_owners.get(cid, "song" if cid in ["linan", "quanzhou", "guangzhou", "xiangyang", "chengdu"] else "")) == "song":
			goods_val += int(goods_tbl[cid].get("value", 40))
	var trade_income: int = int(float(maxi(140, goods_val)) * trade_mult * (1.0 - corruption * 0.5))

	# 朝贡收益
	var tribute_income := 0
	for fid in diplomacy:
		if str(diplomacy[fid]) == "tribute":
			tribute_income += 140 if has_policy("pol_open_ocean") else 90

	# 军费与百官俸禄维持费（南宋三冗财政张力）
	var upkeep_raw := 340
	for u in world_units_snapshot:
		if str(u.get("faction", "")) == "song":
			var udef: Dictionary = game_data.get("units", {}).get(str(u.get("id", "")), {})
			upkeep_raw += int(udef.get("upkeep", 28))
	var upkeep: int = int(float(upkeep_raw) * (0.85 if has_policy("pol_cut_redundant") else 1.0))

	var net_silver := base_tax + trade_income + tribute_income - upkeep
	silver += net_silver

	# 会子信用自动演化（须反贪稳政方能提升，贪腐过高将侵蚀信用）
	if has_policy("pol_central_bank"):
		huizi_credit = mini(100, huizi_credit + 3)
	elif silver < 0:
		huizi_credit = maxi(10, huizi_credit - 6)
	elif corruption > 0.25:
		huizi_credit = maxi(15, huizi_credit - 1)
	elif tax_rate <= 0.18 and corruption <= 0.20:
		huizi_credit = mini(100, huizi_credit + 1)

	# 贪腐缓慢演化（肃贪法减半）
	var corrupt_drift := 0.004 if has_policy("pol_clean_bureau") else 0.009
	corruption = clampf(corruption + corrupt_drift, 0.02, 0.45)

	# 民间资本驱动临安繁荣度自主生长
	var credit_factor := clampf(float(huizi_credit) / 80.0, 0.4, 1.35)
	var bank_boost := 1.25 if has_policy("pol_central_bank") else 1.0
	var growth := (0.24 - tax_rate) * 26.0 * credit_factor * bank_boost * (1.0 - corruption * 0.75)
	city_prosperity = clampf(city_prosperity + growth, 8.0, 100.0)

	# 科研点、策略点与 6 大战略资源产出
	var tech_bonus: int = int(palace_levels["geology_hall"]) * 14 + (18 if city_focus == "culture" else 0)
	var sci_mult := 1.35 if has_policy("pol_geology_academy") else 1.0
	if harem.has("su_waner") and int(harem["su_waner"]["favor"]) >= 70:
		sci_mult += 0.08
	science_points += int(float(28 + tech_bonus) * sci_mult)
	policy_points += 20 + int(float(stats["admin"]) * 0.22)

	var ind_mult := 1.5 if has_tech("tech_coke_iron") else 1.0
	var food_mult := 1.3 if has_policy("pol_northern_migration") else 1.0
	resources["food"] = int(resources["food"]) + int(160.0 * food_mult)
	resources["iron"] = int(resources["iron"]) + int(float(40 + (25 if city_focus == "industry" else 0)) * ind_mult)
	resources["coal"] = int(resources["coal"]) + int(float(20 + (45 if northern_palace_unlocked else 0)) * ind_mult)
	resources["gunpowder"] = int(resources["gunpowder"]) + 30
	resources["timber"] = int(resources["timber"]) + 35
	resources["horses"] = int(resources["horses"]) + (28 if northern_palace_unlocked else 12)

	# 皇后健康护持
	if harem.has("xie_queen"):
		stats["health"] = mini(100, int(stats["health"]) + 4)

	last_monthly_report = {
		"tax": base_tax, "trade": trade_income, "tribute": tribute_income,
		"upkeep": upkeep, "net": net_silver,
		"active_routes": maxi(3, song_cities >> 1),
		"blocked_routes": 1 if str(diplomacy.get("mongol", "war")) == "war" else 0,
	}
	RulesEngine.process_monthly_rules(self)

func _process_northern_recovery() -> void:
	var spd := 24.0 if has_policy("pol_northern_migration") else 14.0
	for cid in northern_cities:
		var nc: Dictionary = northern_cities[cid]
		var stage: int = int(nc["stage"])
		if stage >= 4:
			continue
		var gov_bonus := 10.0 if str(nc.get("governor", "")) != "" else 0.0
		var prog: float = float(nc["progress"]) + spd + gov_bonus
		if prog >= 100.0:
			nc["stage"] = mini(4, stage + 1)
			nc["progress"] = 0.0
			EventBus.toast_message.emit("🏯 北方名城【%s】已自动复苏至第 %d 阶段！" % [nc["name"], nc["stage"]])
			if cid == "bianjing" and int(nc["stage"]) >= 3 and not northern_palace_rebuilt:
				northern_palace_rebuilt = true
				EventBus.toast_message.emit("👑 汴京新大内皇宫竣工！可随时切换【移驾汴京新大内】！")
		else:
			nc["progress"] = prog

func _process_heirs_monthly() -> void:
	var bonus := 1.25 if has_policy("pol_geology_academy") else 1.0
	for h in heirs:
		var tutor := str(h.get("tutor", ""))
		if tutor == "孟珙" or tutor == "余玠":
			h["martial"] = mini(100, int(h["martial"]) + int(round(3.0 * bonus)))
		elif tutor == "陆秀夫" or tutor == "文天祥":
			h["admin"] = mini(100, int(h["admin"]) + int(round(3.0 * bonus)))
		elif tutor == "秦九韶":
			h["arts"] = mini(100, int(h["arts"]) + int(round(3.0 * bonus)))
			h["admin"] = mini(100, int(h["admin"]) + 1)

# ============================================================================
# 双树科技 & 国策研发接口
# ============================================================================
func has_tech(tech_id: String) -> bool:
	return tech_id == "" or unlocked_techs.has(tech_id)

func has_policy(pol_id: String) -> bool:
	return pol_id == "" or unlocked_policies.has(pol_id)

func can_unlock_tech(tech_id: String) -> Dictionary:
	if unlocked_techs.has(tech_id):
		return {"ok": false, "reason": "已研发"}
	var techs: Array = game_data.get("techs", [])
	for t in techs:
		if str(t["id"]) == tech_id:
			for req in t.get("prereq", []):
				if not unlocked_techs.has(str(req)):
					return {"ok": false, "reason": "前置科技未解锁"}
			var cost := int(t["cost"])
			if eurekas.has(tech_id):
				cost = int(float(cost) * 0.65)
			if science_points < cost:
				return {"ok": false, "reason": "科研点不足（需 %d）" % cost}
			return {"ok": true, "cost": cost, "tech": t}
	return {"ok": false, "reason": "未知科技"}

func unlock_tech(tech_id: String) -> bool:
	var chk := can_unlock_tech(tech_id)
	if not bool(chk["ok"]):
		EventBus.toast_message.emit(str(chk["reason"]))
		return false
	var t: Dictionary = chk["tech"]
	science_points -= int(chk["cost"])
	unlocked_techs.append(tech_id)
	var t_era := int(t.get("era", 1))
	if t_era > era:
		era = t_era
		EventBus.toast_message.emit("🌟 大宋迈入【%s】！" % get_era_name())
	EventBus.sound_requested.emit("fanfare")
	EventBus.tech_unlocked.emit(tech_id, str(t["name"]))
	EventBus.toast_message.emit("🔬 研发成功：【%s】—— %s" % [t["name"], t["effect"]])
	EventBus.state_changed.emit()
	return true

func trigger_eureka(tech_id: String, reason: String) -> void:
	if eurekas.has(tech_id) or unlocked_techs.has(tech_id):
		return
	eurekas[tech_id] = true
	EventBus.toast_message.emit("💡 触发格物尤里卡【%s】：研发花费永久 -35%%（%s）" % [tech_id, reason])
	EventBus.state_changed.emit()

func can_unlock_policy(pol_id: String) -> Dictionary:
	if unlocked_policies.has(pol_id):
		return {"ok": false, "reason": "已颁行"}
	if pol_id == "pol_return_bianjing" and not northern_palace_unlocked:
		return {"ok": false, "reason": "需先在世界大地图收复汴京！"}
	var pols: Array = game_data.get("policies", [])
	for p in pols:
		if str(p["id"]) == pol_id:
			for req in p.get("prereq", []):
				if not unlocked_policies.has(str(req)):
					return {"ok": false, "reason": "前置国策未颁行"}
			var cost := int(p["cost"])
			if policy_points < cost:
				return {"ok": false, "reason": "策略点不足（需 %d）" % cost}
			return {"ok": true, "cost": cost, "policy": p}
	return {"ok": false, "reason": "未知国策"}

func unlock_policy(pol_id: String) -> bool:
	var chk := can_unlock_policy(pol_id)
	if not bool(chk["ok"]):
		EventBus.toast_message.emit(str(chk["reason"]))
		return false
	var p: Dictionary = chk["policy"]
	policy_points -= int(chk["cost"])
	unlocked_policies.append(pol_id)
	if pol_id == "pol_return_bianjing":
		northern_palace_rebuilt = true
		stats["prestige"] = 100
	EventBus.sound_requested.emit("fanfare")
	EventBus.policy_unlocked.emit(pol_id, str(p["name"]))
	EventBus.toast_message.emit("📜 国策颁行：【%s】—— %s" % [p["name"], p["effect"]])
	EventBus.state_changed.emit()
	return true

# ============================================================================
# 早朝辩论、资政殿奏折与皇城司反贪
# ============================================================================
func _generate_morning_debate() -> void:
	var pool := [
		{
			"title": "端平北伐军费筹措之争",
			"war_speaker": "孟珙", "war_arg": "蒙古新灭金国，中原虚空！臣请增拨实银 240 贯扩军北伐，一举收复襄樊与汴洛！",
			"peace_speaker": "贾似道", "peace_arg": "国库拮据，连年用兵恐伤江南元气。不如暂且加税蓄财、遣使议和以保东南半壁！",
			"war_fx": {"silver": -180, "martial": 4, "prestige": 5, "war_p": 8, "horses": 20},
			"peace_fx": {"silver": 240, "admin": 3, "prestige": -3, "war_p": -8, "prosperity": 4.0},
		},
		{
			"title": "市舶司远洋海贸与造舰方略",
			"war_speaker": "张世杰", "war_arg": "请大造水密福船与火龙炮艇，护航南洋马六甲与天竺航路，立沧溟海权！",
			"peace_speaker": "史嵩之", "peace_arg": "海防耗资巨大，宜收紧市舶关税直入国库，不必兴师远洋。",
			"war_fx": {"silver": -150, "timber": 45, "science": 25, "war_p": 6},
			"peace_fx": {"silver": 280, "corruption": 0.02, "war_p": -6},
		},
		{
			"title": "天工格物阁扩建与科举增设算学科",
			"war_speaker": "秦九韶", "war_arg": "请于科举增设算学格物科，广纳天下巧匠，五年内可成焦炭炼钢与蒸汽机！",
			"peace_speaker": "丁大全", "peace_arg": "奇技淫巧岂可与圣贤经义并列？请维持旧制，省下经费修葺园林。",
			"war_fx": {"silver": -160, "science": 45, "arts": 4, "war_p": 5},
			"peace_fx": {"silver": 120, "policy": 25, "war_p": -5},
		},
	]
	current_debate = pool[(turn_count - 1) % pool.size()].duplicate(true)

func resolve_morning_debate(support_war: bool) -> void:
	if morning_debate_done:
		EventBus.toast_message.emit("本月早朝已议决，推进至下月将开启新朝议。")
		return
	var fx: Dictionary = current_debate["war_fx"] if support_war else current_debate["peace_fx"]
	silver += int(fx.get("silver", 0))
	science_points += int(fx.get("science", 0))
	policy_points += int(fx.get("policy", 0))
	resources["timber"] = int(resources["timber"]) + int(fx.get("timber", 0))
	resources["horses"] = int(resources["horses"]) + int(fx.get("horses", 0))
	stats["martial"] = clampi(int(stats["martial"]) + int(fx.get("martial", 0)), 0, 100)
	stats["admin"] = clampi(int(stats["admin"]) + int(fx.get("admin", 0)), 0, 100)
	stats["prestige"] = clampi(int(stats["prestige"]) + int(fx.get("prestige", 0)), 0, 100)
	stats["arts"] = clampi(int(stats["arts"]) + int(fx.get("arts", 0)), 0, 100)
	corruption = clampf(corruption + float(fx.get("corruption", 0.0)), 0.02, 0.45)
	city_prosperity = clampf(city_prosperity + float(fx.get("prosperity", 0.0)), 8.0, 100.0)
	var delta_w := int(fx.get("war_p", 0))
	war_faction_power = clampi(war_faction_power + delta_w, 10, 90)
	peace_faction_power = 100 - war_faction_power
	morning_debate_done = true
	EventBus.sound_requested.emit("drum" if support_war else "coin")
	EventBus.toast_message.emit("朝议已决：%s！" % ("采纳主战/革新方略" if support_war else "采纳主和/守成方略"))
	EventBus.state_changed.emit()

func _generate_monthly_memorials() -> void:
	memorials.clear()
	var pool := [
		{"id": "mem_1", "sender": "荆襄转运使", "title": "襄阳前线急请军粮与火药补给", "body": "蒙军游骑频扰汉水北岸，乞拨实银 120 贯采办军粮硝石。", "is_fake": false, "cost": 120, "reward_type": "military", "resolved": false},
		{"id": "mem_2", "sender": "浙西提举常平司", "title": "虚报太湖堤坝大修请款 260 贯", "body": "称太湖暴雨溃堤，急需 260 贯银两抢修（字迹含糊，账目可疑）。", "is_fake": true, "cost": 260, "reward_type": "corrupt", "resolved": false},
		{"id": "mem_3", "sender": "泉州市舶司", "title": "大食商船携星盘与香料入港", "body": "阿拉伯商队愿缴市舶关税并献西洋星盘，请准开市通商。", "is_fake": false, "cost": 0, "reward_type": "trade", "resolved": false},
		{"id": "mem_4", "sender": "江东盐铁转运副使", "title": "请拨 200 贯修缮官仓（夹带私账）", "body": "奏称官仓年久失修，然近月并无损毁回报。", "is_fake": true, "cost": 200, "reward_type": "corrupt", "resolved": false},
		{"id": "mem_5", "sender": "临安太学祭酒", "title": "举荐寒门格物奇才入天工院", "body": "请拨银 80 贯资助民间火器与算学诸生，可大幅提升科研。", "is_fake": false, "cost": 80, "reward_type": "science", "resolved": false},
	]
	var base_i := (turn_count * 2) % pool.size()
	for k in 3:
		memorials.append(pool[(base_i + k) % pool.size()].duplicate(true))

func handle_memorial(idx: int, action: String) -> void:
	if idx < 0 or idx >= memorials.size():
		return
	var m: Dictionary = memorials[idx]
	if bool(m["resolved"]):
		return
	m["resolved"] = true
	var is_fake: bool = bool(m["is_fake"])
	var cost: int = int(m["cost"])
	if action == "approve":
		if is_fake:
			silver -= cost
			corruption = clampf(corruption + 0.03, 0.02, 0.45)
			EventBus.toast_message.emit("⚠️ 奏折系虚报冒领！国库损失 %d 贯，贪腐上升！" % cost)
		else:
			silver -= cost
			match str(m["reward_type"]):
				"military":
					resources["food"] = int(resources["food"]) + 180
					resources["gunpowder"] = int(resources["gunpowder"]) + 60
					stats["martial"] = mini(100, int(stats["martial"]) + 2)
					EventBus.toast_message.emit("✅ 朱批准奏！襄阳军粮+180、火药+60！")
				"trade":
					silver += 220
					science_points += 20
					city_prosperity = minf(100.0, city_prosperity + 3.0)
					EventBus.toast_message.emit("✅ 准开市舶！实银+220、科研+20！")
				"science":
					science_points += 40
					stats["arts"] = mini(100, int(stats["arts"]) + 2)
					EventBus.toast_message.emit("✅ 拔擢格物才俊！科研点 +40！")
	elif action == "investigate":
		if is_fake:
			var recover := int(float(cost) * (1.4 if has_policy("pol_clean_bureau") else 1.0))
			silver += recover
			corruption = maxf(0.02, corruption - 0.04)
			stats["prestige"] = mini(100, int(stats["prestige"]) + 3)
			EventBus.sound_requested.emit("fanfare")
			EventBus.toast_message.emit("🕵️ 皇城司查实虚报贪墨！抄没赃银 +%d 贯，贪腐 -4%%！" % recover)
		else:
			stats["admin"] = maxi(10, int(stats["admin"]) - 1)
			EventBus.toast_message.emit("🕵️ 皇城司核查属实，此乃忠良急奏，已补发批复。")
			silver -= cost
	else:
		EventBus.toast_message.emit("已驳回奏折【%s】。" % m["title"])
	EventBus.state_changed.emit()

func audit_official(off_idx: int) -> void:
	if off_idx < 0 or off_idx >= officials.size():
		return
	var o: Dictionary = officials[off_idx]
	if bool(o["corrupt"]):
		var gain := 320 if has_policy("pol_clean_bureau") else 240
		silver += gain
		corruption = maxf(0.02, corruption - 0.05)
		o["corrupt"] = false
		o["loyalty"] = mini(100, int(o["loyalty"]) + 20)
		stats["prestige"] = mini(100, int(stats["prestige"]) + 4)
		EventBus.sound_requested.emit("fanfare")
		EventBus.toast_message.emit("⚖️ 皇城司查办【%s】贪墨案！追赃 +%d 银，朝纲肃清！" % [o["name"], gain])
		RulesEngine.on_official_purged(self)
	else:
		o["loyalty"] = maxi(20, int(o["loyalty"]) - 8)
		EventBus.toast_message.emit("🕵️ 【%s】清廉无瑕，无端暗查令其略生寒心（忠诚 -8）。" % o["name"])
	EventBus.state_changed.emit()

# ============================================================================
# 后宫互动、位份晋升、战后掠夺异域妃嫔与皇子立储
# ============================================================================
func interact_consort(key: String, mode: String) -> void:
	if not harem.has(key):
		return
	var c: Dictionary = harem[key]
	if mode == "visit":
		c["favor"] = mini(100, int(c["favor"]) + 8)
		stats["health"] = mini(100, int(stats["health"]) + 6)
		stats["arts"] = mini(100, int(stats["arts"]) + 3)
		EventBus.toast_message.emit("🏮 临幸【%s · %s】，好感+8，龙体健康+6！" % [c["palace"], c["name"]])
	elif mode == "gift":
		if silver < 100:
			EventBus.toast_message.emit("实银不足 100 贯，无法赏赐珍宝！")
			return
		silver -= 100
		c["favor"] = mini(100, int(c["favor"]) + 16)
		stats["prestige"] = mini(100, int(stats["prestige"]) + 2)
		EventBus.sound_requested.emit("coin")
		EventBus.toast_message.emit("🎁 赏赐【%s】江南织锦与官窑珍宝，好感 +16！" % c["name"])
	elif mode == "promote":
		var ranks: Array[String] = ["美人", "婕妤", "昭仪", "淑妃", "贵妃", "皇贵妃"]
		var cur := str(c["rank"])
		if cur == "皇后" or cur == "皇贵妃":
			EventBus.toast_message.emit("【%s】位份已至极尊！" % c["name"])
			return
		var idx := ranks.find(cur)
		var nxt: String = ranks[mini(ranks.size() - 1, idx + 1)] if idx >= 0 else "淑妃"
		c["rank"] = nxt
		c["favor"] = mini(100, int(c["favor"]) + 10)
		EventBus.sound_requested.emit("fanfare")
		EventBus.toast_message.emit("👑 册封【%s】晋位【%s】！六宫同贺！" % [c["name"], nxt])
	EventBus.state_changed.emit()

func add_war_spoils_consort(city_id: String, city_name: String) -> void:
	var pool := {
		"karakoram": {"key": "mongol_princess", "name": "孛儿帖·阿兰公主", "rank": "昭仪", "palace": "瀚海轩", "favor": 45, "origin": "漠北黄金家族", "buff": "骑兵攻击+10% / 草原战马+15", "portrait": "foreign"},
		"kyoto": {"key": "japan_princess", "name": "藤原千鹤姬", "rank": "婕妤", "palace": "樱华阁", "favor": 52, "origin": "东瀛公卿", "buff": "步兵武略+8% / 东海海贸+15%", "portrait": "foreign"},
		"baghdad": {"key": "arab_princess", "name": "雅斯敏公主", "rank": "昭仪", "palace": "星月楼", "favor": 55, "origin": "阿拔斯王室", "buff": "格物科研+15% / 西域香料+20%", "portrait": "foreign"},
		"constantinople": {"key": "byz_princess", "name": "海伦娜皇女", "rank": "淑妃", "palace": "紫宸别院", "favor": 58, "origin": "拜占庭皇室", "buff": "火炮与希腊火伤害+15%", "portrait": "foreign"},
		"delhi": {"key": "india_princess", "name": "帕德玛公主", "rank": "婕妤", "palace": "莲华殿", "favor": 50, "origin": "天竺王室", "buff": "乌兹精钢产出+20%", "portrait": "foreign"},
	}
	if pool.has(city_id):
		var p: Dictionary = pool[city_id]
		var k := str(p["key"])
		if not harem.has(k):
			harem[k] = p.duplicate(true)
			EventBus.toast_message.emit("👑 克复【%s】！异域王女【%s】归附大宋后宫【%s】！" % [city_name, p["name"], p["palace"]])

func set_heir_tutor(heir_idx: int, tutor_name: String) -> void:
	if heir_idx < 0 or heir_idx >= heirs.size():
		return
	heirs[heir_idx]["tutor"] = tutor_name
	EventBus.toast_message.emit("📚 已命【%s】出任皇子【%s】太傅！" % [tutor_name, heirs[heir_idx]["name"]])
	EventBus.state_changed.emit()

func designate_crown_prince(heir_idx: int) -> void:
	if heir_idx < 0 or heir_idx >= heirs.size():
		return
	for i in heirs.size():
		heirs[i]["is_crown"] = (i == heir_idx)
	stats["prestige"] = mini(100, int(stats["prestige"]) + 5)
	EventBus.sound_requested.emit("fanfare")
	EventBus.toast_message.emit("👑 诏告天下：册立皇子【%s】为大宋皇太子！国本永固！" % heirs[heir_idx]["name"])
	EventBus.state_changed.emit()

# ============================================================================
# 城池光复事件（北方名城复苏 + 战后事件触发）
# ============================================================================
func on_city_conquered_by_song(city_id: String, city_name: String, old_faction: String) -> void:
	city_owners[city_id] = "song"
	silver += 280
	stats["prestige"] = mini(100, int(stats["prestige"]) + 6)
	if not captured_capitals.has(city_id):
		captured_capitals.append(city_id)
	if city_id in ["bianjing", "luoyang", "changan", "taiyuan", "dadu"]:
		northern_palace_unlocked = true
		if not northern_cities.has(city_id):
			northern_cities[city_id] = {
				"name": city_name, "stage": 1, "progress": 10.0, "governor": "", "focus": "balanced"
			}
		if city_id == "bianjing":
			EventBus.toast_message.emit("🏯 捷报！大宋王师光复古都【汴京】！可在经济面板委任知府并重启还都大典！")
		elif city_id == "taiyuan":
			trigger_eureka("tech_coke_iron", "收复并州太原煤铁基地")
	add_war_spoils_consort(city_id, city_name)
	EventBus.sound_requested.emit("fanfare")
	EventBus.city_captured.emit(city_id, city_name, old_faction, "song")
	EventBus.state_changed.emit()

func assign_northern_governor(city_id: String, gov_name: String) -> void:
	if not northern_cities.has(city_id):
		return
	northern_cities[city_id]["governor"] = gov_name
	EventBus.toast_message.emit("🏛️ 已委任【%s】出任【%s】知府，复苏增速大幅提升！" % [gov_name, northern_cities[city_id]["name"]])
	EventBus.state_changed.emit()

func issue_huizi_emergency() -> void:
	silver += 600
	huizi_credit = maxi(15, huizi_credit - 14)
	EventBus.sound_requested.emit("coin")
	EventBus.toast_message.emit("紧急增发会子 +600 贯！会子信用下降至 %d" % huizi_credit)
	EventBus.state_changed.emit()

func stabilize_huizi() -> void:
	if silver < 350:
		EventBus.toast_message.emit("实银不足 350 贯，无法回笼会子！")
		return
	silver -= 350
	huizi_credit = mini(100, huizi_credit + 15)
	EventBus.sound_requested.emit("coin")
	EventBus.toast_message.emit("💰 以实银 350 贯收兑旧会子！会子信用回升至 %d/100" % huizi_credit)
	EventBus.state_changed.emit()

func upgrade_palace_wing(wing_key: String, cost_silver: int, cost_timber: int) -> bool:
	var eff_silver := int(round(float(cost_silver) * (1.0 + float(inflation_rate))))
	if silver < eff_silver or int(resources["timber"]) < cost_timber:
		EventBus.toast_message.emit("国库银两（需 %d 贯）或珍木不足，无法扩建！" % eff_silver)
		return false
	if int(palace_levels.get(wing_key, 0)) >= 3:
		EventBus.toast_message.emit("该宫殿院落已达帝国奇观最高级！")
		return false
	silver -= eff_silver
	resources["timber"] = int(resources["timber"]) - cost_timber
	palace_levels[wing_key] = int(palace_levels.get(wing_key, 0)) + 1
	stats["prestige"] = mini(100, int(stats["prestige"]) + 4)
	EventBus.sound_requested.emit("fanfare")
	EventBus.toast_message.emit("皇城扩建完成！新院落已落成。")
	EventBus.state_changed.emit()
	return true

func trigger_linan_fallen(attacker_faction: String) -> void:
	if linan_fallen:
		return
	linan_fallen = true
	EventBus.sound_requested.emit("bell")
	var detail := "端平%d年（%d年）%d月，行在临安终被【%s】攻破。\n钱塘烟火骤歇，大宋社稷倾覆，山河泣血。" % [year - 1233, year, month, attacker_faction]
	EventBus.game_over_triggered.emit("行在临安陷落", detail)
	EventBus.state_changed.emit()

# ============================================================================
# 多槽位存档与读档（user://saves/slot_1..3.json）
# ============================================================================
func get_save_slot_info(slot: int) -> String:
	var path := "%sslot_%d.json" % [SAVE_DIR, slot]
	if not FileAccess.file_exists(path):
		return "空存档位"
	var f := FileAccess.open(path, FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		return "损坏存档"
	return "端平%d年 %d月 | 实银:%d | 时代%d | 都城:%s" % [
		int(d.get("year", 1234)) - 1233, int(d.get("month", 1)),
		int(d.get("silver", 0)), int(d.get("era", 1)), str(d.get("current_capital", "临安"))
	]

func save_game(slot: int) -> bool:
	DirAccess.make_dir_recursive_absolute(SAVE_DIR)
	var path := "%sslot_%d.json" % [SAVE_DIR, slot]
	var payload := {
		"year": year, "month": month, "time_slot": time_slot, "era": era, "turn_count": turn_count,
		"emperor_name": emperor_name, "is_incognito": is_incognito, "current_capital": current_capital,
		"emperor_energy": emperor_energy, "max_emperor_energy": max_emperor_energy,
		"inflation_rate": inflation_rate, "monopolies": monopolies,
		"court_posts": court_posts, "provinces": provinces,
		"exam_candidates": exam_candidates, "last_exam_turn": last_exam_turn,
		"active_chains": active_chains, "completed_chain_ids": completed_chain_ids,
		"stats": stats, "silver": silver, "huizi_credit": huizi_credit, "tax_rate": tax_rate,
		"corruption": corruption, "city_prosperity": city_prosperity, "city_focus": city_focus,
		"resources": resources, "palace_levels": palace_levels,
		"northern_palace_unlocked": northern_palace_unlocked, "northern_palace_rebuilt": northern_palace_rebuilt,
		"northern_cities": northern_cities,
		"unlocked_techs": unlocked_techs, "unlocked_policies": unlocked_policies, "eurekas": eurekas,
		"science_points": science_points, "policy_points": policy_points,
		"war_faction_power": war_faction_power, "peace_faction_power": peace_faction_power, "gewu_faction_power": gewu_faction_power,
		"officials": officials, "harem": harem, "heirs": heirs, "diplomacy": diplomacy,
		"city_owners": city_owners, "world_units_snapshot": world_units_snapshot,
		"captured_capitals": captured_capitals,
		"current_stage": current_stage, "completed_stages": completed_stages,
		"popular_morale": popular_morale, "army_starving": army_starving,
		"mongol_truce_months": mongol_truce_months, "enemies_defeated": enemies_defeated,
		"active_disaster": active_disaster, "disaster_months_left": disaster_months_left,
		"triggered_waves": triggered_waves, "maritime_treaties": maritime_treaties,
		"spy_debuffs": spy_debuffs, "linan_fallen": linan_fallen,
		"court_fear": court_fear, "waterway_safety": waterway_safety,
		"city_buildings": city_buildings, "latest_gazette": latest_gazette,
	}
	var f := FileAccess.open(path, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(payload, "  "))
	f.close()
	EventBus.sound_requested.emit("coin")
	EventBus.toast_message.emit("💾 已保存至存档位 %d（%s）" % [slot, get_date_string()])
	return true

func load_game(slot: int) -> bool:
	var path := "%sslot_%d.json" % [SAVE_DIR, slot]
	if not FileAccess.file_exists(path):
		EventBus.toast_message.emit("存档位 %d 为空！" % slot)
		return false
	var f := FileAccess.open(path, FileAccess.READ)
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		return false
	year = int(d.get("year", 1234))
	month = int(d.get("month", 1))
	time_slot = int(d.get("time_slot", 0))
	era = int(d.get("era", 1))
	turn_count = int(d.get("turn_count", 1))
	emperor_name = str(d.get("emperor_name", "赵昀"))
	is_incognito = bool(d.get("is_incognito", false))
	current_capital = str(d.get("current_capital", "临安"))
	emperor_energy = int(d.get("emperor_energy", 10))
	max_emperor_energy = int(d.get("max_emperor_energy", 10))
	inflation_rate = float(d.get("inflation_rate", 0.0))
	monopolies = d.get("monopolies", {"salt": true, "iron": true, "tea": false})
	court_posts = d.get("court_posts", DomesticSystem.make_initial_court_posts())
	provinces = d.get("provinces", DomesticSystem.make_initial_provinces())
	exam_candidates.clear()
	for ec in d.get("exam_candidates", []): exam_candidates.append(ec)
	last_exam_turn = int(d.get("last_exam_turn", 0))
	active_chains.clear()
	for ch in d.get("active_chains", []): active_chains.append(ch)
	completed_chain_ids.clear()
	for cid in d.get("completed_chain_ids", []): completed_chain_ids.append(str(cid))
	current_stage = int(d.get("current_stage", 1))
	completed_stages.clear()
	for cs in d.get("completed_stages", []): completed_stages.append(int(cs))
	popular_morale = int(d.get("popular_morale", 72))
	army_starving = bool(d.get("army_starving", false))
	mongol_truce_months = int(d.get("mongol_truce_months", 0))
	enemies_defeated = int(d.get("enemies_defeated", 0))
	active_disaster = str(d.get("active_disaster", ""))
	disaster_months_left = int(d.get("disaster_months_left", 0))
	triggered_waves.clear()
	for tw in d.get("triggered_waves", []): triggered_waves.append(str(tw))
	maritime_treaties = d.get("maritime_treaties", {"ryukyu": true})
	spy_debuffs = d.get("spy_debuffs", {})
	linan_fallen = bool(d.get("linan_fallen", false))
	court_fear = int(d.get("court_fear", 0))
	waterway_safety = int(d.get("waterway_safety", 65))
	city_buildings = d.get("city_buildings", {"linan": ["changping"], "quanzhou": ["shibo"]})
	latest_gazette.clear()
	for gl in d.get("latest_gazette", []): latest_gazette.append(str(gl))
	if latest_gazette.is_empty():
		latest_gazette = RulesEngine.build_monthly_gazette(self)
	stats = d.get("stats", stats)
	silver = int(d.get("silver", 1800))
	huizi_credit = int(d.get("huizi_credit", 78))
	tax_rate = float(d.get("tax_rate", 0.16))
	corruption = float(d.get("corruption", 0.18))
	city_prosperity = float(d.get("city_prosperity", 52.0))
	city_focus = str(d.get("city_focus", "balanced"))
	resources = d.get("resources", resources)
	palace_levels = d.get("palace_levels", palace_levels)
	northern_palace_unlocked = bool(d.get("northern_palace_unlocked", false))
	northern_palace_rebuilt = bool(d.get("northern_palace_rebuilt", false))
	northern_cities = d.get("northern_cities", {})
	unlocked_techs.clear()
	for t in d.get("unlocked_techs", []): unlocked_techs.append(str(t))
	unlocked_policies.clear()
	for p in d.get("unlocked_policies", []): unlocked_policies.append(str(p))
	eurekas = d.get("eurekas", {})
	science_points = int(d.get("science_points", 65))
	policy_points = int(d.get("policy_points", 45))
	war_faction_power = int(d.get("war_faction_power", 42))
	peace_faction_power = int(d.get("peace_faction_power", 38))
	gewu_faction_power = int(d.get("gewu_faction_power", 20))
	officials.clear()
	for o in d.get("officials", []): officials.append(o)
	if officials.is_empty():
		officials = DomesticSystem.make_initial_officials()
	harem = d.get("harem", harem)
	heirs.clear()
	for h in d.get("heirs", []): heirs.append(h)
	diplomacy = d.get("diplomacy", diplomacy)
	city_owners = d.get("city_owners", {})
	world_units_snapshot.clear()
	for u in d.get("world_units_snapshot", []): world_units_snapshot.append(u)
	captured_capitals.clear()
	for c in d.get("captured_capitals", []): captured_capitals.append(str(c))
	_generate_monthly_memorials()
	_generate_morning_debate()
	EventBus.sound_requested.emit("fanfare")
	EventBus.time_advanced.emit(year, month, time_slot)
	EventBus.state_changed.emit()
	EventBus.toast_message.emit("📂 已读取存档位 %d（%s）" % [slot, get_date_string()])
	return true

func has_any_save() -> bool:
	for s in range(1, 4):
		if FileAccess.file_exists("%sslot_%d.json" % [SAVE_DIR, s]):
			return true
	return false

func get_latest_save_slot() -> int:
	var best_slot := -1
	var best_mtime: int = -1
	for s in range(1, 4):
		var path := "%sslot_%d.json" % [SAVE_DIR, s]
		if FileAccess.file_exists(path):
			var mt: int = int(FileAccess.get_modified_time(path))
			if mt > best_mtime:
				best_mtime = mt
				best_slot = s
	return best_slot

func reset_new_game() -> void:
	year = 1234
	month = 1
	time_slot = 0
	era = 1
	turn_count = 1
	emperor_name = "赵昀"
	is_incognito = false
	current_capital = "临安"
	stats = {"prestige": 55, "admin": 52, "martial": 48, "arts": 60, "health": 88, "benevolence": 55}
	silver = 1800
	huizi_credit = 78
	tax_rate = 0.16
	corruption = 0.18
	city_prosperity = 52.0
	city_focus = "balanced"
	resources = {"food": 1200, "iron": 260, "coal": 80, "gunpowder": 180, "horses": 60, "timber": 220}
	palace_levels = {"geology_hall": 1, "war_room": 1, "harem_wings": 1, "garden_med": 1, "foreign_hall": 0, "airship_tower": 0}
	northern_palace_unlocked = false
	northern_palace_rebuilt = false
	northern_cities.clear()
	unlocked_techs = ["tech_thunder_bomb", "tech_fuchuan_ship", "tech_kite_scout"]
	unlocked_policies = ["pol_cut_redundant"]
	eurekas.clear()
	science_points = 65
	policy_points = 45
	morning_debate_done = false
	_init_domestic_defaults()
	city_owners.clear()
	world_units_snapshot.clear()
	captured_capitals.clear()
	battle_victory_shown = false
	_generate_monthly_memorials()
	_generate_morning_debate()
	EventBus.time_advanced.emit(year, month, time_slot)
	EventBus.state_changed.emit()

# ============================================================================
# 内政 2.0：圣躬精力、三省六部、科举殿试、三派党争连环奏折、6 大州府建设与专卖
# ============================================================================
func spend_energy(cost: int) -> bool:
	if cost <= 0:
		return true
	if emperor_energy < cost:
		EventBus.toast_message.emit("⚡ 圣躬精力不足（需 %d 点，当前 %d/%d）！可往福宁殿安歇或推进至下月恢复。" % [cost, emperor_energy, max_emperor_energy])
		return false
	emperor_energy -= cost
	return true

func recover_energy(amount: int) -> void:
	emperor_energy = mini(max_emperor_energy, emperor_energy + amount)
	EventBus.state_changed.emit()

func get_official_by_id(oid: String) -> Dictionary:
	for o in officials:
		if str(o.get("id", "")) == oid:
			return o
	return {}

func get_post_stat(post_id: String) -> int:
	var oid: String = str(court_posts.get(post_id, ""))
	if oid.is_empty():
		return 0
	var o: Dictionary = get_official_by_id(oid)
	if o.is_empty():
		return 0
	var pdef: Dictionary = DomesticSystem.get_post_def(post_id)
	var skey: String = str(pdef.get("stat", "admin"))
	return int(o.get(skey, int(o.get("ability", 70))))

func adjust_factions(d_war: int, d_peace: int, d_gewu: int) -> void:
	var w := maxi(5, war_faction_power + d_war)
	var p := maxi(5, peace_faction_power + d_peace)
	var g := maxi(5, gewu_faction_power + d_gewu)
	var total := w + p + g
	war_faction_power = int(round(float(w) * 100.0 / float(total)))
	peace_faction_power = int(round(float(p) * 100.0 / float(total)))
	gewu_faction_power = maxi(5, 100 - war_faction_power - peace_faction_power)

func get_faction_crisis() -> String:
	if peace_faction_power >= 65:
		return "⚠️ 党争危机【权相专政】：主和派独大，每月贪腐加剧且策略产出减损！"
	if war_faction_power >= 65:
		return "⚠️ 党争危机【穷兵黩武】：主战派过盛，军费攀升且会子信用承压！"
	if gewu_faction_power >= 65:
		return "⚠️ 党争危机【清流非议】：格物派激进引发旧臣抵制，皇威与民心微降！"
	return ""

func assign_court_post(post_id: String, official_id: String) -> void:
	if not court_posts.has(post_id):
		return
	# 若该大臣原任其他京官，先卸任
	if not official_id.is_empty():
		for pid in court_posts:
			if str(court_posts[pid]) == official_id:
				court_posts[pid] = ""
	court_posts[post_id] = official_id
	var pdef: Dictionary = DomesticSystem.get_post_def(post_id)
	if official_id.is_empty():
		EventBus.toast_message.emit("已暂悬【%s】官缺。" % str(pdef.get("title", post_id)))
	else:
		var o: Dictionary = get_official_by_id(official_id)
		var fac: String = str(o.get("faction", ""))
		if fac == "主战派": adjust_factions(4, -2, -2)
		elif fac == "主和派": adjust_factions(-2, 4, -2)
		elif fac == "格物派": adjust_factions(-2, -2, 4)
		EventBus.sound_requested.emit("fanfare")
		EventBus.toast_message.emit("🎖️ 钦命【%s】出任【%s】！" % [str(o.get("name", "")), str(pdef.get("title", post_id))])
	EventBus.state_changed.emit()

func hold_imperial_exam(is_special: bool) -> bool:
	var cost_silver := 220 if is_special else 120
	var cost_energy := 2 if is_special else 1
	if not is_special and (turn_count - last_exam_turn) < 6 and last_exam_turn > 0:
		EventBus.toast_message.emit("常科每半年方开一科，可改行【特开恩科】提前延揽英才！")
		return false
	if silver < cost_silver:
		EventBus.toast_message.emit("实银不足 %d 贯，无法举行殿试！" % cost_silver)
		return false
	if not spend_energy(cost_energy):
		return false
	silver -= cost_silver
	last_exam_turn = turn_count
	var hr_stat := get_post_stat("minister_hr")
	var rites_stat := get_post_stat("minister_rites")
	exam_candidates = DomesticSystem.generate_exam_candidates(turn_count * 17 + month * 3 + silver, hr_stat + (rites_stat >> 1))
	EventBus.sound_requested.emit("fanfare")
	EventBus.toast_message.emit("🎓 垂拱殿亲策殿试已开！4 位新科进士候旨点选！")
	EventBus.state_changed.emit()
	return true

func admit_exam_candidate(idx: int) -> bool:
	if idx < 0 or idx >= exam_candidates.size():
		return false
	var cand: Dictionary = exam_candidates[idx]
	officials.append(cand.duplicate(true))
	exam_candidates.remove_at(idx)
	stats["prestige"] = mini(100, int(stats["prestige"]) + 2)
	EventBus.sound_requested.emit("coin")
	EventBus.toast_message.emit("📜 御笔钦点【%s】（%s · %s）授官入仕！" % [str(cand["name"]), str(cand["faction"]), str(cand["trait"])])
	EventBus.state_changed.emit()
	return true

func _try_spawn_memorial_chain() -> void:
	if active_chains.size() >= 2:
		return
	var templates: Array[Dictionary] = DomesticSystem.get_chain_templates()
	for tpl in templates:
		var cid: String = str(tpl["id"])
		if cid in completed_chain_ids:
			continue
		var already := false
		for ac in active_chains:
			if str(ac["id"]) == cid:
				already = true
				break
		if not already:
			active_chains.append({"id": cid, "stage": 1})
			return

func resolve_chain_choice(chain_idx: int, choice_idx: int) -> String:
	if chain_idx < 0 or chain_idx >= active_chains.size():
		return ""
	var ac: Dictionary = active_chains[chain_idx]
	var cid: String = str(ac["id"])
	var cur_stage: int = int(ac["stage"])
	var tpl: Dictionary = {}
	for t in DomesticSystem.get_chain_templates():
		if str(t["id"]) == cid:
			tpl = t
			break
	if tpl.is_empty():
		return ""
	var st_def: Dictionary = {}
	for st in tpl["stages"]:
		if int(st["stage"]) == cur_stage:
			st_def = st
			break
	if st_def.is_empty():
		return ""
	var choices: Array = st_def["choices"]
	if choice_idx < 0 or choice_idx >= choices.size():
		return ""
	var ch: Dictionary = choices[choice_idx]
	var e_cost: int = int(ch.get("energy", 0))
	if e_cost > 0 and not spend_energy(e_cost):
		return ""

	var eff: String = str(ch.get("effect", ""))
	match eff:
		"investigate_rice":
			stats["prestige"] = mini(100, int(stats["prestige"]) + 2)
		"stabilize_rice":
			resources["food"] = maxi(0, int(resources["food"]) - 180)
			stats["benevolence"] = mini(100, int(stats["benevolence"]) + 5)
		"purge_rice":
			silver += 420
			resources["food"] = int(resources["food"]) + 300
			corruption = maxf(0.02, corruption - 0.06)
			adjust_factions(5, -8, 3)
		"compromise_rice":
			silver += 200
			adjust_factions(-3, 5, -2)
		"investigate_port":
			stats["admin"] = mini(100, int(stats["admin"]) + 2)
		"ease_port":
			city_prosperity = minf(100.0, city_prosperity + 4.0)
			silver = maxi(0, silver - 80)
		"reform_port":
			silver += 360
			resources["timber"] = int(resources["timber"]) + 80
			adjust_factions(0, -5, 5)
		"punish_port":
			silver += 240
			corruption = maxf(0.02, corruption - 0.04)
			stats["prestige"] = mini(100, int(stats["prestige"]) + 5)
		"debate_gewu":
			science_points += 15
		"delay_gewu":
			policy_points += 15
			adjust_factions(2, 4, -6)
		"pass_gewu":
			silver = maxi(0, silver - 150)
			science_points += 55
			adjust_factions(-2, -8, 10)
		"middle_gewu":
			science_points += 25
			policy_points += 15
		"trace_huizi":
			stats["prestige"] = mini(100, int(stats["prestige"]) + 2)
		"bailout_huizi":
			silver = maxi(0, silver - 250)
			huizi_credit = mini(100, huizi_credit + 10)
		"new_huizi":
			silver = maxi(0, silver - 180)
			huizi_credit = mini(100, huizi_credit + 18)
			science_points += 20
		"old_huizi":
			huizi_credit = mini(100, huizi_credit + 6)
			stats["prestige"] = mini(100, int(stats["prestige"]) + 3)

	var nxt: int = int(ch.get("next", 0))
	if nxt > 0:
		ac["stage"] = nxt
	else:
		active_chains.remove_at(chain_idx)
		if not completed_chain_ids.has(cid):
			completed_chain_ids.append(cid)

	var log_msg: String = str(ch.get("log", "圣裁已行。"))
	EventBus.sound_requested.emit("drum")
	EventBus.toast_message.emit("📜 " + log_msg)
	EventBus.state_changed.emit()
	return log_msg

func assign_province_governor(prov_id: String, official_id: String) -> void:
	if not provinces.has(prov_id):
		return
	var p: Dictionary = provinces[prov_id]
	p["governor_id"] = official_id
	var oname := "暂缺" if official_id.is_empty() else str(get_official_by_id(official_id).get("name", ""))
	EventBus.sound_requested.emit("click")
	EventBus.toast_message.emit("🏛️ 已命【%s】出任【%s】知府！" % [oname, str(p["name"])])
	EventBus.state_changed.emit()

func start_province_build(prov_id: String, bld_key: String) -> bool:
	if not provinces.has(prov_id) or not DomesticSystem.BUILDING_DEFS.has(bld_key):
		return false
	var p: Dictionary = provinces[prov_id]
	var cur_lv: int = int(p["buildings"].get(bld_key, 1))
	if cur_lv >= 5:
		EventBus.toast_message.emit("该州府设施已达 5 级巅峰！")
		return false
	var bdef: Dictionary = DomesticSystem.BUILDING_DEFS[bld_key]
	var cost_s: int = int(bdef["cost"]) + (cur_lv - 1) * 70
	var cost_t: int = int(bdef["timber"]) + (cur_lv - 1) * 10
	if silver < cost_s or int(resources["timber"]) < cost_t:
		EventBus.toast_message.emit("实银（需 %d）或珍木（需 %d）不足！" % [cost_s, cost_t])
		return false
	if not spend_energy(1):
		return false
	silver -= cost_s
	resources["timber"] = int(resources["timber"]) - cost_t
	p["project"] = {"key": bld_key, "name": str(bdef["name"]), "progress": 25.0}
	EventBus.sound_requested.emit("coin")
	EventBus.toast_message.emit("🏗️ 已敕令【%s】兴建【%s Lv.%d】（知府与工部按月自动督建）！" % [str(p["name"]), str(bdef["name"]), cur_lv + 1])
	EventBus.state_changed.emit()
	return true

func relieve_province_disaster(prov_id: String) -> bool:
	if not provinces.has(prov_id):
		return false
	var p: Dictionary = provinces[prov_id]
	if str(p.get("disaster", "")).is_empty():
		return false
	if silver < 160 or int(resources["food"]) < 140:
		EventBus.toast_message.emit("赈灾需实银 160 贯与粮草 140！")
		return false
	if not spend_energy(1):
		return false
	silver -= 160
	resources["food"] = int(resources["food"]) - 140
	var dis_name: String = str(p["disaster"])
	p["disaster"] = ""
	p["order"] = mini(100, int(p["order"]) + 16)
	stats["benevolence"] = mini(100, int(stats["benevolence"]) + 4)
	EventBus.sound_requested.emit("fanfare")
	EventBus.toast_message.emit("🌾 已开仓平息【%s】之【%s】，百姓感恩戴德，民心 +16！" % [str(p["name"]), dis_name])
	EventBus.state_changed.emit()
	return true

func toggle_monopoly(key: String) -> void:
	if not monopolies.has(key):
		return
	monopolies[key] = not bool(monopolies[key])
	var mdef: Dictionary = DomesticSystem.MONOPOLY_DEFS.get(key, {})
	var mode_str := "官营专卖" if bool(monopolies[key]) else "通商惠民"
	EventBus.sound_requested.emit("click")
	EventBus.toast_message.emit("⚖️ 【%s】已调整为：%s" % [str(mdef.get("name", key)), mode_str])
	EventBus.state_changed.emit()

func _process_domestic_monthly() -> void:
	# 1. 恢复本月圣躬精力（受龙体健康加成）
	max_emperor_energy = 9 + int(float(stats["health"]) / 34.0)
	emperor_energy = max_emperor_energy

	# 2. 三省六部京官月度自动加成
	var chan_stat := get_post_stat("chancellor")
	var hr_stat := get_post_stat("minister_hr")
	var hubu_stat := get_post_stat("minister_hubu")
	var rites_stat := get_post_stat("minister_rites")
	var bing_stat := get_post_stat("minister_bingbu")
	var xing_stat := get_post_stat("minister_xingbu")
	var gong_stat := get_post_stat("minister_gongbu")

	policy_points += int(float(chan_stat) * 0.16)
	science_points += int(float(rites_stat) * 0.14)
	silver += int(float(hubu_stat) * 1.4)
	resources["iron"] = int(resources["iron"]) + int(float(bing_stat) * 0.18)
	resources["gunpowder"] = int(resources["gunpowder"]) + int(float(bing_stat) * 0.12)
	if xing_stat >= 70:
		corruption = maxf(0.02, corruption - 0.008)
	if hr_stat >= 70:
		for o in officials:
			o["loyalty"] = mini(100, int(o.get("loyalty", 70)) + 1)

	# 3. 盐铁茶专卖月度结算
	if bool(monopolies.get("salt", true)):
		silver += 140
	else:
		silver += 60
	if bool(monopolies.get("iron", true)):
		resources["iron"] = int(resources["iron"]) + 35
		resources["gunpowder"] = int(resources["gunpowder"]) + 15
		silver += 50
	else:
		city_prosperity = minf(100.0, city_prosperity + 0.6)
		resources["iron"] = int(resources["iron"]) + 15
	if bool(monopolies.get("tea", false)):
		resources["horses"] = int(resources["horses"]) + 14
		silver += 90
	else:
		huizi_credit = mini(100, huizi_credit + 1)
		silver += 45

	# 4. 会子通胀与党争危机判定
	if huizi_credit < 45:
		inflation_rate = clampf((45.0 - float(huizi_credit)) * 0.009, 0.0, 0.35)
		var inf_cost := int(float(maxi(100, last_monthly_report.get("upkeep", 200))) * inflation_rate)
		silver -= inf_cost
	else:
		inflation_rate = 0.0

	var crisis := get_faction_crisis()
	if not crisis.is_empty():
		if peace_faction_power >= 65:
			corruption = minf(0.45, corruption + 0.015)
		elif war_faction_power >= 65:
			huizi_credit = maxi(10, huizi_credit - 2)
		elif gewu_faction_power >= 65:
			stats["prestige"] = maxi(10, int(stats["prestige"]) - 2)

	# 5. 6 大核心州府产出、自动化建设推进与随机天灾
	var prov_silver := 0
	var prov_food := 0
	var prov_iron := 0
	var prov_coal := 0
	var prov_gun := 0
	var prov_sci := 0
	var prov_pol := 0

	var rng := RandomNumberGenerator.new()
	rng.seed = turn_count * 997 + month * 31
	for pid in provinces:
		var p: Dictionary = provinces[pid]
		var blds: Dictionary = p["buildings"]
		var gov_id: String = str(p.get("governor_id", ""))
		var gov_admin: int = 40
		if not gov_id.is_empty():
			var go: Dictionary = get_official_by_id(gov_id)
			gov_admin = int(go.get("admin", 75))
		var eff_mult: float = 0.8 + float(gov_admin) * 0.004
		var has_dis: bool = not str(p.get("disaster", "")).is_empty()
		if has_dis:
			eff_mult *= 0.55
			p["order"] = maxi(15, int(p["order"]) - 5)
		else:
			var ord_delta: int = (1 if not bool(monopolies.get("salt", true)) else -1) + (1 if int(blds.get("wall", 1)) >= 3 else 0)
			p["order"] = clampi(int(p["order"]) + ord_delta, 20, 100)
			if rng.randf() < 0.055 and int(blds.get("wall", 1)) < 4:
				var d_name: String = DomesticSystem.DISASTER_TYPES[rng.randi_range(0, DomesticSystem.DISASTER_TYPES.size() - 1)]
				p["disaster"] = d_name
				EventBus.toast_message.emit("⚠️ 急报：【%s】突发【%s】，请速赴户部州府面板开仓赈灾！" % [str(p["name"]), d_name])

		prov_food += int(float(int(blds.get("farm", 1)) * 45) * eff_mult)
		prov_silver += int(float(int(blds.get("market", 1)) * 55) * eff_mult)
		prov_iron += int(float(int(blds.get("workshop", 1)) * 18) * eff_mult)
		prov_coal += int(float(int(blds.get("workshop", 1)) * 12) * eff_mult)
		prov_gun += int(float(int(blds.get("workshop", 1)) * 10) * eff_mult)
		prov_sci += int(float(int(blds.get("academy", 1)) * 10) * eff_mult)
		prov_pol += int(float(int(blds.get("academy", 1)) * 6) * eff_mult)

		# 推进自动建设工程
		var proj: Dictionary = p.get("project", {})
		if not proj.is_empty():
			var spd: float = 28.0 + float(gov_admin) * 0.25 + float(gong_stat) * 0.22
			var np: float = float(proj.get("progress", 0.0)) + spd
			if np >= 100.0:
				var bk: String = str(proj["key"])
				blds[bk] = mini(5, int(blds.get(bk, 1)) + 1)
				EventBus.toast_message.emit("🏗️ 捷报：【%s】之【%s】已竣工升至 Lv.%d！" % [str(p["name"]), str(proj["name"]), int(blds[bk])])
				p["project"] = {}
			else:
				proj["progress"] = np

	silver += prov_silver
	resources["food"] = int(resources["food"]) + prov_food
	resources["iron"] = int(resources["iron"]) + prov_iron
	resources["coal"] = int(resources["coal"]) + prov_coal
	resources["gunpowder"] = int(resources["gunpowder"]) + prov_gun
	science_points += prov_sci
	policy_points += prov_pol

	_try_spawn_memorial_chain()

func reward_official(idx: int) -> String:
	if idx < 0 or idx >= officials.size():
		return ""
	if silver < 120:
		EventBus.toast_message.emit("实银不足 120 贯，无法御赐赏银！")
		return "实银不足"
	silver -= 120
	var o: Dictionary = officials[idx]
	o["loyalty"] = mini(100, int(o.get("loyalty", 70)) + 12)
	stats["benevolence"] = mini(100, int(stats["benevolence"]) + 2)
	EventBus.sound_requested.emit("coin")
	var msg := "已御赐【%s】锦帛实银 120 贯，忠诚度升至 %d！" % [str(o["name"]), int(o["loyalty"])]
	EventBus.toast_message.emit(msg)
	EventBus.state_changed.emit()
	return msg

func reprimand_official(idx: int) -> String:
	if idx < 0 or idx >= officials.size():
		return ""
	var o: Dictionary = officials[idx]
	o["loyalty"] = maxi(10, int(o.get("loyalty", 70)) - 10)
	stats["prestige"] = mini(100, int(stats["prestige"]) + 3)
	var extra := ""
	if bool(o.get("corrupt", false)):
		corruption = maxf(0.02, corruption - 0.03)
		silver += 150
		extra = "，震慑贪墨追回赃银 150 贯！"
	EventBus.sound_requested.emit("drum")
	var msg := "当朝训斥【%s】，皇威+3，忠诚降至 %d%s" % [str(o["name"]), int(o["loyalty"]), extra]
	EventBus.toast_message.emit(msg)
	EventBus.state_changed.emit()
	return msg

