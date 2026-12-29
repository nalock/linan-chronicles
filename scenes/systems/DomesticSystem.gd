class_name DomesticSystem
extends RefCounted
## 《临安风云：山河与沧溟》内政 2.0 核心数据结构与模拟引擎
## 涵盖：三省六部 9 大京官槽位、科举殿试选才、三派党争制衡、多步骤连环奏折案、6 大核心州府分城建设与天灾民生、盐铁茶专卖与会子通胀

const COURT_POSTS: Array[Dictionary] = [
	{"id": "chancellor",       "title": "同平章事（宰相）", "dept": "中书省", "stat": "admin",     "desc": "总领百官，提升策略点产出与政务效率"},
	{"id": "minister_hr",      "title": "吏部尚书",         "dept": "吏部",   "stat": "integrity", "desc": "掌官吏考绩，每月恢复百官忠诚并提升科举人才质量"},
	{"id": "minister_hubu",    "title": "户部尚书",         "dept": "户部",   "stat": "admin",     "desc": "掌天下钱粮，提高赋税实收并稳固会子信用"},
	{"id": "minister_rites",   "title": "礼部尚书",         "dept": "礼部",   "stat": "intellect", "desc": "掌科举礼乐，提升皇威、科研与外交朝贡"},
	{"id": "minister_bingbu",  "title": "兵部尚书",         "dept": "兵部",   "stat": "martial",   "desc": "掌军政武备，降低军费维护并提升铁矿火药产出"},
	{"id": "minister_xingbu",  "title": "刑部尚书",         "dept": "刑部",   "stat": "integrity", "desc": "掌律法刑狱，强力压制贪腐滋长与州府治安"},
	{"id": "minister_gongbu",  "title": "工部尚书",         "dept": "工部",   "stat": "intellect", "desc": "掌营建水工，加速全国州府建设与煤木产出"},
	{"id": "shumi_envoy",      "title": "枢密使",           "dept": "枢密院", "stat": "martial",   "desc": "掌兵符战备，强化主战派战力与边镇防御"},
	{"id": "huangcheng_chief", "title": "皇城司都知",       "dept": "皇城司", "stat": "integrity", "desc": "掌秘察反贪，查抄贪官追赃翻倍并预警党争阴谋"},
]

const BUILDING_DEFS: Dictionary = {
	"farm":     {"name": "水利农田", "cost": 180, "timber": 20, "desc": "每级月产粮草 +45、稳定民心"},
	"market":   {"name": "市舶商坊", "cost": 220, "timber": 25, "desc": "每级月产商税 +55贯、提升繁荣"},
	"workshop": {"name": "铁煤工坊", "cost": 240, "timber": 30, "desc": "每级月产精铁 +18、煤矿 +12、火药 +10"},
	"academy":  {"name": "格物书院", "cost": 200, "timber": 20, "desc": "每级月产科研 +10、策略 +6"},
	"wall":     {"name": "坚城武备", "cost": 260, "timber": 35, "desc": "每级提升城防与治安，抵御天灾与兵祸"},
}

const MONOPOLY_DEFS: Dictionary = {
	"salt": {"name": "官盐专卖", "state_desc": "国库月增 +140贯，但州府民心微降", "free_desc": "通商惠民，民心每季回升，月收 +60贯"},
	"iron": {"name": "铁冶官营", "state_desc": "精铁月增 +35、火药 +15，银收 +50贯", "free_desc": "民间冶铁活跃，繁荣度 +0.6%/月，铁 +15"},
	"tea":  {"name": "茶马互市", "state_desc": "战马月增 +14、实银 +90贯", "free_desc": "民间茶坊兴盛，会子信用 +1/月，银 +45贯"},
}

const CANDIDATE_SURNAMES := ["赵", "陈", "谢", "王", "范", "虞", "吕", "张", "李", "周", "吴", "郑", "徐", "苏", "黄", "辛"]
const CANDIDATE_GIVEN := ["景明", "子瞻", "伯约", "元晦", "彦博", "叔敖", "宗泽", "世忠", "弃疾", "克庄", "德秀", "了翁", "应麟", "廷坚", "公度", "梦得"]
const CANDIDATE_TRAITS := [
	{"name": "清流直臣", "desc": "清廉极高，抑制贪腐", "bonus": "integrity"},
	{"name": "理财能吏", "desc": "善理财赋，户部奇才", "bonus": "admin"},
	{"name": "儒将之风", "desc": "文武兼备，可镇边州", "bonus": "martial"},
	{"name": "格物新锐", "desc": "精研算学工巧", "bonus": "intellect"},
	{"name": "世家子弟", "desc": "人脉广博，但易染奢靡", "bonus": "noble"},
]

const DISASTER_TYPES := ["旱灾", "水患", "蝗灾", "时疫"]

static func make_initial_provinces() -> Dictionary:
	return {
		"linan": {
			"id": "linan", "name": "临安府（京畿）", "specialty": "织锦官窑 · 帝国首善",
			"pop": 124, "order": 82, "disaster": "", "governor_id": "jia",
			"buildings": {"farm": 2, "market": 3, "workshop": 2, "academy": 3, "wall": 2},
			"project": {}
		},
		"quanzhou": {
			"id": "quanzhou", "name": "泉州（刺桐港）", "specialty": "市舶巨港 · 远洋海贸",
			"pop": 86, "order": 78, "disaster": "", "governor_id": "",
			"buildings": {"farm": 1, "market": 3, "workshop": 2, "academy": 1, "wall": 2},
			"project": {}
		},
		"xiangyang": {
			"id": "xiangyang", "name": "襄阳府（荆襄）", "specialty": "抗蒙锁钥 · 铁甲军镇",
			"pop": 64, "order": 74, "disaster": "", "governor_id": "meng",
			"buildings": {"farm": 2, "market": 1, "workshop": 3, "academy": 1, "wall": 3},
			"project": {}
		},
		"chengdu": {
			"id": "chengdu", "name": "成都府（川蜀）", "specialty": "天府粮仓 · 蜀锦茶马",
			"pop": 92, "order": 76, "disaster": "", "governor_id": "yujie",
			"buildings": {"farm": 3, "market": 2, "workshop": 2, "academy": 2, "wall": 2},
			"project": {}
		},
		"guangzhou": {
			"id": "guangzhou", "name": "广州（岭南）", "specialty": "南海番坊 · 香料珍木",
			"pop": 78, "order": 80, "disaster": "", "governor_id": "",
			"buildings": {"farm": 2, "market": 3, "workshop": 1, "academy": 1, "wall": 1},
			"project": {}
		},
		"jiankang": {
			"id": "jiankang", "name": "建康府（江淮）", "specialty": "六朝重镇 · 冶铁漕运",
			"pop": 88, "order": 75, "disaster": "", "governor_id": "",
			"buildings": {"farm": 2, "market": 2, "workshop": 3, "academy": 2, "wall": 2},
			"project": {}
		},
	}

static func make_initial_court_posts() -> Dictionary:
	return {
		"chancellor": "shi",
		"minister_hr": "",
		"minister_hubu": "jia",
		"minister_rites": "lu",
		"minister_bingbu": "yujie",
		"minister_xingbu": "",
		"minister_gongbu": "qin",
		"shumi_envoy": "meng",
		"huangcheng_chief": "wen",
	}

static func make_initial_officials() -> Array[Dictionary]:
	return [
		{"id": "meng",  "name": "孟珙",   "role": "京湖制置使",     "faction": "主战派", "side": "military", "admin": 78, "martial": 96, "intellect": 86, "integrity": 92, "ability": 95, "loyalty": 94, "corrupt": false, "trait": "国士无双", "assigned": ""},
		{"id": "yujie", "name": "余玠",   "role": "四川制置使",     "faction": "主战派", "side": "military", "admin": 84, "martial": 92, "intellect": 90, "integrity": 90, "ability": 91, "loyalty": 90, "corrupt": false, "trait": "山城奇谋", "assigned": ""},
		{"id": "qin",   "name": "秦九韶", "role": "天工格物大宗师", "faction": "格物派", "side": "civil",    "admin": 82, "martial": 62, "intellect": 98, "integrity": 86, "ability": 94, "loyalty": 88, "corrupt": false, "trait": "格物宗师", "assigned": ""},
		{"id": "lu",    "name": "陆秀夫", "role": "中书舍人",       "faction": "主战派", "side": "civil",    "admin": 91, "martial": 64, "intellect": 89, "integrity": 96, "ability": 89, "loyalty": 92, "corrupt": false, "trait": "清流直臣", "assigned": ""},
		{"id": "wen",   "name": "文天祥", "role": "太学待诏",       "faction": "主战派", "side": "civil",    "admin": 90, "martial": 82, "intellect": 94, "integrity": 99, "ability": 93, "loyalty": 96, "corrupt": false, "trait": "丹心照汗青", "assigned": ""},
		{"id": "jia",   "name": "贾似道", "role": "权知临安府",     "faction": "主和派", "side": "civil",    "admin": 82, "martial": 48, "intellect": 79, "integrity": 34, "ability": 74, "loyalty": 54, "corrupt": true,  "trait": "聚敛权臣", "assigned": ""},
		{"id": "shi",   "name": "史嵩之", "role": "参知政事",       "faction": "主和派", "side": "civil",    "admin": 84, "martial": 50, "intellect": 80, "integrity": 42, "ability": 78, "loyalty": 58, "corrupt": true,  "trait": "世家门阀", "assigned": ""},
		{"id": "ding",  "name": "丁大全", "role": "殿前司都虞候",   "faction": "主和派", "side": "military", "admin": 60, "martial": 68, "intellect": 62, "integrity": 30, "ability": 64, "loyalty": 46, "corrupt": true,  "trait": "阿谀幸进", "assigned": ""},
	]

## 生成 4 位科举殿试进士候选人
static func generate_exam_candidates(seed_base: int, hr_bonus: int) -> Array[Dictionary]:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_base * 7919 + 1234
	var out: Array[Dictionary] = []
	var factions: Array[String] = ["主战派", "格物派", "主和派"]
	for i in range(4):
		var sname: String = CANDIDATE_SURNAMES[rng.randi_range(0, CANDIDATE_SURNAMES.size() - 1)]
		var gname: String = CANDIDATE_GIVEN[rng.randi_range(0, CANDIDATE_GIVEN.size() - 1)]
		var tr_def: Dictionary = CANDIDATE_TRAITS[rng.randi_range(0, CANDIDATE_TRAITS.size() - 1)]
		var bonus_key: String = str(tr_def["bonus"])
		var base_boost: int = int(float(hr_bonus) * 0.12)
		var adm: int = clampi(rng.randi_range(58, 86) + base_boost + (10 if bonus_key == "admin" else 0), 45, 98)
		var mar: int = clampi(rng.randi_range(44, 82) + base_boost + (14 if bonus_key == "martial" else 0), 35, 96)
		var intl: int = clampi(rng.randi_range(58, 88) + base_boost + (10 if bonus_key == "intellect" else 0), 45, 98)
		var integ: int = clampi(rng.randi_range(55, 90) + (12 if bonus_key == "integrity" else (-18 if bonus_key == "noble" else 0)), 25, 99)
		var fac: String = "格物派" if bonus_key == "intellect" else factions[rng.randi_range(0, 2)]
		var side: String = "military" if mar >= adm + 6 else "civil"
		var avg_ab: int = int(float(adm + mar + intl) / 3.0)
		out.append({
			"id": "jinshi_%d_%d" % [seed_base, i],
			"name": sname + gname,
			"role": "新科进士",
			"faction": fac,
			"side": side,
			"admin": adm,
			"martial": mar,
			"intellect": intl,
			"integrity": integ,
			"ability": avg_ab,
			"loyalty": rng.randi_range(76, 92),
			"corrupt": integ < 48,
			"trait": str(tr_def["name"]),
			"trait_desc": str(tr_def["desc"]),
			"assigned": "",
		})
	return out

## 5 大多步骤连环奏折事件链库
static func get_chain_templates() -> Array[Dictionary]:
	return [
		{
			"id": "chain_rice",
			"title": "【连环大案】江南米贵囤粮案",
			"stages": [
				{
					"stage": 1, "sender": "御史中丞",
					"body": "启禀陛下！今春临安与两浙米价骤涨三成，城中牙行闭门惜售，百姓怨声载道。疑有豪商勾结官吏囤积居奇！",
					"choices": [
						{"label": "密令皇城司彻查米行账册 (-1精力)", "energy": 1, "next": 2, "effect": "investigate_rice", "log": "皇城司连夜查封三家大米行，缴获秘账！"},
						{"label": "开常平仓平粜稳价 (-180粮)", "energy": 0, "next": 0, "effect": "stabilize_rice", "log": "开仓放粮平抑米价，民心大安，但幕后黑手未除。"},
					]
				},
				{
					"stage": 2, "sender": "皇城司密探",
					"body": "密报陛下！账册直指户部转运司多名官吏，其背后竟有主和派勋贵暗股！若深挖恐震动半壁朝堂，是否继续追查？",
					"choices": [
						{"label": "一查到底！抄家追赃以儆效尤 (-1精力)", "energy": 1, "next": 0, "effect": "purge_rice", "log": "抄没囤粮贪官家产，追回实银 420 贯、粮草 300，贪腐大降 6%，主和派势力受挫！"},
						{"label": "令其吐出粮银，从轻发落换取朝堂安稳", "energy": 0, "next": 0, "effect": "compromise_rice", "log": "豪商官吏补交 200 贯罚银，朝堂暂稳，但主和派势力微升。"},
					]
				}
			]
		},
		{
			"id": "chain_quanzhou",
			"title": "【连环大案】泉州市舶抽分舞弊案",
			"stages": [
				{
					"stage": 1, "sender": "福建路提举市舶司",
					"body": "陛下明鉴！泉州刺桐港今年抵港番船创新高，然入库市舶抽分银反减两成，传闻有官吏私放番船走私避税！",
					"choices": [
						{"label": "派钦差核验泉州海船货单 (-1精力)", "energy": 1, "next": 2, "effect": "investigate_port", "log": "钦差突查刺桐港，扣押走私香料巨舶三艘！"},
						{"label": "下旨酌减抽分税率，宽商怀远", "energy": 0, "next": 0, "effect": "ease_port", "log": "宽减海税后商客云集，泉州繁荣大增，但短期税银微减。"},
					]
				},
				{
					"stage": 2, "sender": "钦差大臣",
					"body": "走私案查实乃当地海商世家与番坊通事串通所致。若全数收编为大宋皇家商队，既可充实国库又能壮大远洋海运！",
					"choices": [
						{"label": "罚没赃银并改制皇家市舶商队 (-1精力)", "energy": 1, "next": 0, "effect": "reform_port", "log": "充公实银 360 贯、珍木 80，泉州商坊与海贸步入正轨，格物派势力上升！"},
						{"label": "严刑惩办首恶，立威海疆", "energy": 0, "next": 0, "effect": "punish_port", "log": "严惩走私首恶，皇威 +5、贪腐 -4%，实银 +240 贯。"},
					]
				}
			]
		},
		{
			"id": "chain_gewu",
			"title": "【朝堂大争】太学格物科存废之议",
			"stages": [
				{
					"stage": 1, "sender": "礼部侍郎",
					"body": "陛下！近来太学诸生竞相研习秦九韶算学与火器冶铁，部分老臣上书痛斥此乃「奇技淫巧，有失圣贤之道」，请罢格物科！",
					"choices": [
						{"label": "命秦九韶与礼部老臣御前辩论 (-1精力)", "energy": 1, "next": 2, "effect": "debate_gewu", "log": "垂拱殿御前大辩，算学实效震动百官！"},
						{"label": "安抚旧臣，暂缓扩招格物科", "energy": 0, "next": 0, "effect": "delay_gewu", "log": "旧臣称颂陛下尊孔，政策点 +15，但格物派士气受挫。"},
					]
				},
				{
					"stage": 2, "sender": "秦九韶",
					"body": "陛下！臣以《数书九章》推演火炮弹道与水运齿轮，皆关乎抗蒙复国大业。恳请陛下钦定「经义与格物并重」入科举！",
					"choices": [
						{"label": "钦定格物算学入大宋科举！(-150贯)", "energy": 1, "next": 0, "effect": "pass_gewu", "log": "诏告天下增设格物进士科！科研 +55、格物派势力 +10%，工业曙光初现！"},
						{"label": "仅设皇家格物院特招，不改科举旧制", "energy": 0, "next": 0, "effect": "middle_gewu", "log": "折中处之，三派皆安，科研 +25、策略 +15。"},
					]
				}
			]
		},
		{
			"id": "chain_huizi",
			"title": "【金融危机】市面伪造会子大案",
			"stages": [
				{
					"stage": 1, "sender": "临安府尹",
					"body": "急奏陛下！近日临安瓦舍与建康钱庄涌现大批假会子，商贾拒收官钞，会子信用岌岌可危！",
					"choices": [
						{"label": "皇城司全城布控，顺藤摸瓜端窝点 (-1精力)", "energy": 1, "next": 2, "effect": "trace_huizi", "log": "皇城司在城郊破获地下雕版工坊，人赃并获！"},
						{"label": "立即拨实银 250 贯官兑稳市", "energy": 0, "next": 0, "effect": "bailout_huizi", "log": "官府敞开兑银稳住市心，会子信用 +10。"},
					]
				},
				{
					"stage": 2, "sender": "户部尚书",
					"body": "伪钞雕版已尽数缴获！工部与格物阁提议采用「三色套印 + 铜版暗记」发行新界会子，可彻底杜绝伪造。",
					"choices": [
						{"label": "拨款 180 贯印行铜版防伪新会子", "energy": 1, "next": 0, "effect": "new_huizi", "log": "铜版防伪新会子通行天下！会子信用 +18，科研 +20，通胀压力大减！"},
						{"label": "仅处斩伪钞罪犯，维持旧版印刷", "energy": 0, "next": 0, "effect": "old_huizi", "log": "斩首示众以儆效尤，会子信用 +6，皇威 +3。"},
					]
				}
			]
		},
	]

static func get_post_def(post_id: String) -> Dictionary:
	for p in COURT_POSTS:
		if str(p["id"]) == post_id:
			return p
	return {}
