extends Node
## 全局帝国状态管理器（国库、会子信用、战略资源、皇帝六维、双树科技、皇城扩建、活态京城、后宫）

const TIME_SLOTS := ["卯时·早朝", "午时·理政巡游", "酉时·暮色夜市", "亥时·大内休养"]
const SEASONS := ["春", "夏", "秋", "冬"]

# 时间（1234年端平元年正月开局）
var year: int = 1234
var month: int = 1
var time_slot: int = 0 # 0..3
var era: int = 1 # 1:抗蒙守成 2:中原复兴 3:格物启蒙 4:大宋工业革命

# 皇帝状态
var emperor_name: String = "赵昀"
var is_incognito: bool = false # false=龙袍御驾, true=微服便服
var current_capital: String = "临安"
var stats := {
	"prestige": 55,    # 威望
	"admin": 52,       # 政务
	"martial": 48,     # 武略
	"arts": 60,        # 才艺（琴棋书画）
	"health": 88,      # 健康/精力
	"benevolence": 55  # 仁德(高) <-> 铁腕(低)
}

# 财政、会子金融与经济引导
var silver: int = 1800         # 实银（贯/万两）
var huizi_credit: int = 78     # 会子信用（0~100，过低引发恶性通胀）
var tax_rate: float = 0.16     # 综合税率（0.10 ~ 0.40）
var corruption: float = 0.18   # 隐藏贪腐漏损（靠微服查案/宋慈清除）
var city_prosperity: float = 42.0 # 临安自主发展繁荣度（0~100）
var city_focus: String = "balanced" # balanced / trade / industry / culture
var industrial_slider := { "army": 45, "navy": 35, "air": 10, "civil": 10 }

# 6 大战略资源
var resources := {
	"food": 1200,
	"iron": 260,
	"coal": 80,
	"gunpowder": 180, # 硝石硫磺合成
	"horses": 60,
	"timber": 220
}

# 皇城扩建等级（0=空地/未建, 1..3=升级演化）
var palace_levels := {
	"geology_hall": 1,   # 天工格物阁
	"war_room": 1,       # 枢密院海图馆
	"harem_wings": 1,    # 六宫别院与尚书房
	"garden_med": 1,     # 御花园与太医院
	"foreign_hall": 0,   # 万邦鸿胪馆
	"airship_tower": 0   # 皇家飞艇起降塔（时代3/4）
}
var northern_palace_unlocked: bool = false
var northern_palace_rebuilt: bool = false

# 双树科技与国策（已解锁 ID 列表）
var unlocked_techs: Array[String] = ["tech_thunder_bomb", "tech_fuchuan_ship", "tech_kite_scout"]
var unlocked_policies: Array[String] = ["pol_cut_redundant"]
var science_points: int = 45
var policy_points: int = 35

# 后宫状态（核心示例）
var harem := {
	"xie_queen": {"name": "谢道清", "rank": "皇后", "palace": "坤宁殿", "favor": 75, "origin": "大宋名门", "buff": "健康恢复+10 / 后宫安定"},
	"jia_consort": {"name": "贾贵妃", "rank": "贵妃", "palace": "丽华阁", "favor": 60, "origin": "外戚", "buff": "筹饷+20%（增外戚势力）"},
	"su_waner": {"name": "苏婉儿", "rank": "淑妃", "palace": "翠微轩", "favor": 68, "origin": "江南才女", "buff": "雅集才艺+8 / 减压"},
	"lin_wanlan": {"name": "林挽澜", "rank": "婕妤", "palace": "观海楼", "favor": 58, "origin": "泉州航海世家", "buff": "舰队航速+1 / 海图视野+1"}
}

# 静态配置表
var game_data: Dictionary = {}

func _ready() -> void:
	_load_game_data()

func _load_game_data() -> void:
	var path := "res://data/game_data.json"
	if FileAccess.file_exists(path):
		var file := FileAccess.open(path, FileAccess.READ)
		var parsed = JSON.parse_string(file.get_as_text())
		if typeof(parsed) == TYPE_DICTIONARY:
			game_data = parsed

func get_season_name() -> String:
	return SEASONS[int((month - 1) / 3) % 4]

func get_date_string() -> String:
	return "端平%d年(%d年) %s·%d月 · %s" % [year - 1233, year, get_season_name(), month, TIME_SLOTS[time_slot]]

func advance_time() -> void:
	time_slot += 1
	if time_slot >= 4:
		time_slot = 0
		month += 1
		if month > 12:
			month = 1
			year += 1
		_process_monthly_economy()
	EventBus.time_advanced.emit(year, month, time_slot)
	EventBus.state_changed.emit()

func _process_monthly_economy() -> void:
	# 1. 计算月度税收（受繁荣度、税率与隐藏贪腐影响）
	var base_tax := int((300.0 + city_prosperity * 8.5) * (tax_rate / 0.16) * (1.0 - corruption))
	var trade_income := int(160.0 + (90.0 if city_focus == "trade" else 0.0))
	var upkeep := 260
	silver += (base_tax + trade_income - upkeep)

	# 2. 民间资本驱动临安城市自主生长（繁荣度演化）
	var credit_factor := clampf(float(huizi_credit) / 80.0, 0.4, 1.35)
	var growth := (0.24 - tax_rate) * 28.0 * credit_factor * (1.0 - corruption * 0.8)
	city_prosperity = clampf(city_prosperity + growth, 5.0, 100.0)

	# 3. 科研与策略点、资源月产出
	var tech_bonus: int = int(palace_levels["geology_hall"]) * 12 + (15 if city_focus == "culture" else 0)
	science_points += 25 + tech_bonus
	policy_points += 18 + int(float(stats["admin"]) * 0.2)
	resources["food"] = int(resources["food"]) + 140
	resources["iron"] = int(resources["iron"]) + 35 + (25 if city_focus == "industry" else 0)
	resources["coal"] = int(resources["coal"]) + 15 + (45 if northern_palace_unlocked else 0)
	resources["gunpowder"] = int(resources["gunpowder"]) + 25
	resources["timber"] = int(resources["timber"]) + 30

func issue_huizi_emergency() -> void:
	silver += 600
	huizi_credit = maxi(15, huizi_credit - 14)
	EventBus.toast_message.emit("紧急增发会子 +600 贯！会子信用下降至 %d" % huizi_credit)
	EventBus.state_changed.emit()

func upgrade_palace_wing(wing_key: String, cost_silver: int, cost_timber: int) -> bool:
	if silver < cost_silver or int(resources["timber"]) < cost_timber:
		EventBus.toast_message.emit("国库银两或珍木不足，无法扩建！")
		return false
	if int(palace_levels.get(wing_key, 0)) >= 3:
		EventBus.toast_message.emit("该宫殿院落已达帝国奇观最高级！")
		return false
	silver -= cost_silver
	resources["timber"] = int(resources["timber"]) - cost_timber
	palace_levels[wing_key] = int(palace_levels.get(wing_key, 0)) + 1
	stats["prestige"] = mini(100, int(stats["prestige"]) + 4)
	EventBus.toast_message.emit("皇城扩建完成！新院落已落成。")
	EventBus.state_changed.emit()
	return true
