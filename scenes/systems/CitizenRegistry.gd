class_name CitizenRegistry
## 《临安风云：山河与沧溟》100 种南宋临安路人 / 宫廷人物图鉴注册表
## 对应 10×10 高清 HD-2D 纹理图集 res://assets/characters_hd2d/citizens_atlas_100.png
## 10 大南宋社会阶层 × 10 位独立身份 = 100 位差异化角色（含姓名、职衔、行当、区域与临安市井闲谈）

const ATLAS_PATH := "res://assets/characters_hd2d/citizens_atlas_100.png"
const LIBRARY_PATH := "res://assets/characters_hd2d/character_library.json"

static var _entries: Array[Dictionary] = []
static var _named_entries: Array[Dictionary] = []

static func get_all() -> Array[Dictionary]:
	if _entries.is_empty():
		_build_entries()
	return _entries

static func get_named_all() -> Array[Dictionary]:
	if _named_entries.is_empty():
		_build_entries()
	return _named_entries

static func get_citizen(cid: int) -> Dictionary:
	var all := get_all()
	return all[posmod(cid, all.size())]

static func get_ids_for_area(area: String) -> Array[int]:
	var out: Array[int] = []
	for e in get_all():
		if bool(e.get("enabled", true)) and str(e["area"]) == area:
			out.append(int(e["id"]))
	if out.is_empty():
		for e in get_all():
			if str(e["area"]) == area:
				out.append(int(e["id"]))
	return out

static func _load_from_library_json() -> bool:
	var abs_p := ProjectSettings.globalize_path(LIBRARY_PATH)
	var txt := ""
	if FileAccess.file_exists(LIBRARY_PATH):
		txt = FileAccess.get_file_as_string(LIBRARY_PATH)
	elif FileAccess.file_exists(abs_p):
		txt = FileAccess.get_file_as_string(abs_p)
	if txt.is_empty():
		return false
	var parsed = JSON.parse_string(txt)
	if typeof(parsed) != TYPE_DICTIONARY:
		return false
	var d: Dictionary = parsed
	if d.has("named") and typeof(d["named"]) == TYPE_ARRAY:
		_named_entries.clear()
		for item in d["named"]:
			if typeof(item) == TYPE_DICTIONARY:
				_named_entries.append(item)
	if d.has("citizens") and typeof(d["citizens"]) == TYPE_ARRAY and not (d["citizens"] as Array).is_empty():
		_entries.clear()
		for item in d["citizens"]:
			if typeof(item) == TYPE_DICTIONARY:
				var e: Dictionary = item
				if not e.has("role"):
					e["role"] = str(e.get("title", ""))
				_entries.append(e)
		return true
	return false

static func _build_entries() -> void:
	_entries.clear()
	if _load_from_library_json():
		return
	_build_fallback_entries()

const CLASSES := [
	{"row": 0, "group": "朝堂文官", "area": "palace", "roles": ["中书舍人", "翰林学士", "起居郎", "御史台察院", "太常博士", "户部郎中", "礼部员外郎", "国子监祭酒", "司农寺丞", "大理寺评事"]},
	{"row": 1, "group": "殿前禁军", "area": "palace", "roles": ["殿前司步人甲", "御前带刀侍卫", "龙卫军校尉", "神卫军枪卒", "皇城司巡检", "和宁门守将", "马军司斥候", "捧日军旗手", "天武军弩手", "临安巡城都头"]},
	{"row": 2, "group": "宫廷内侍", "area": "palace", "roles": ["入内内侍省押班", "御药院奉御", "垂拱殿司香内侍", "尚衣局典事", "御书房研墨小黄门", "宣赞舍人", "福宁殿值夜内侍", "御膳房传膳监", "内东门司通传", "御花园花木监"]},
	{"row": 3, "group": "太学士子", "area": "city",   "roles": ["太学上舍生", "武学进士", "临安府解元", "书院寒门学子", "抄书先生", "西湖诗社词人", "算学研习生", "茶肆说书秀才", "国史馆校书生", "游学蜀中举子"]},
	{"row": 4, "group": "临安豪商", "area": "city",   "roles": ["绸缎行大掌柜", "福建茶商", "两浙盐引商", "青瓷窑主", "会子兑坊东家", "川蜀药材行首", "金银交引铺老板", "珠玉行牙人", "漕运粮行东家", "临安酒楼大东家"]},
	{"row": 5, "group": "市井百工", "area": "city",   "roles": ["清河坊卖茶郎", "雕版印书匠", "铁匠铺打铁师", "西湖采莲船夫", "挑担卖花郎", "修伞补锅匠", "御街糖人小贩", "织锦机坊织工", "木雕斗拱巧匠", "瓦舍跑堂小二"]},
	{"row": 6, "group": "汴临仕女", "area": "city",   "roles": ["汴京南渡世家小姐", "西湖游船闺秀", "御街簪花娘子", "绣坊女红巧手", "茶楼点茶娘子", "书香门第夫人", "瓦舍琵琶乐伎", "香铺调香姑娘", "赏灯游春少女", "绸缎庄少奶奶"]},
	{"row": 7, "group": "江湖侠客", "area": "city",   "roles": ["江南镇远镖师", "太湖绿林义士", "终南山游侠", "京湖抗蒙义军", "川蜀独行刀客", "临安武馆教头", "押运盐纲护卫", "走马江湖枪客", "钱塘渡口剑客", "隐市奇门游侠"]},
	{"row": 8, "group": "释道医者", "area": "city",   "roles": ["灵隐寺知客僧", "净慈寺云游禅师", "太乙宫炼丹道长", "全真派游方道士", "太医局退休郎中", "惠民药局坐堂医", "采药老翁", "针灸推拿大夫", "西湖算卦先生", "天竺寺讲经法师"]},
	{"row": 9, "group": "番商海客", "area": "city",   "roles": ["大食香料巨商", "波斯琉璃行商", "占城稻米海客", "三佛齐船主", "高丽人参使商", "天竺宝石商人", "泉州福船大副", "钱塘码头水手长", "南洋胡椒牙商", "西洋星盘航海家"]},
]

const SURNAMES := [
	"赵", "钱", "孙", "李", "周", "吴", "郑", "王", "冯", "陈",
	"褚", "卫", "蒋", "沈", "韩", "杨", "朱", "秦", "尤", "许",
	"何", "吕", "施", "张", "孔", "曹", "严", "华", "金", "魏",
	"陶", "姜", "戚", "谢", "邹", "喻", "柏", "水", "窦", "章",
	"苏", "范", "欧阳", "司马", "陆", "辛", "岳", "叶", "林", "程",
]

const GIVEN_M := [
	"伯通", "子敬", "景行", "明远", "文渊", "铁柱", "阿七", "万福", "长卿", "仲谋",
	"玄德", "公瑾", "子瞻", "务观", "稼轩", "君实", "介甫", "希文", "延年", "正道",
	"德昌", "鸿渐", "守仁", "志远", "清源", "承宗", "继业", "元礼", "思齐", "克己",
]

const GIVEN_F := [
	"青娘", "素心", "婉儿", "若兰", "月娥", "玉娘", "清照", "云裳", "锦瑟", "明月",
	"凝香", "采薇", "碧莲", "翠微", "雪梅", "琼华", "秋水", "画屏", "含烟", "语嫣",
]

const FOREIGN_NAMES := [
	"阿卜杜拉", "蒲寿庚族侄", "哈桑·巴格达", "萨利姆", "马哈茂德",
	"高丽崔商", "占城黎客", "波斯法里德", "泉州林舵手", "钱塘陈大副",
]

const QUOTES_BY_ROW := [
	"今日垂拱殿议事，诸公皆言当先安内政、再图北伐。",
	"殿前司日夜操练步人甲阵，敢犯临安者必叫他有来无回！",
	"官家近日勤政爱民，御书房灯火常常亮至三更呢。",
	"太学里都在传诵新刻的《数书九章》，格物之学大兴！",
	"今年钱塘市舶司货船翻番，丝绸瓷器在南洋抢手得很！",
	"清河坊早市热闹非凡，一碗定胜糕配龙井茶最是舒坦。",
	"西湖十景春色正好，听说官家偶尔还会微服来断桥游赏呢。",
	"江湖传言襄阳城防坚如磐石，孟制置使真乃当世名将！",
	"灵隐寺晨钟暮鼓，惠民药局今年施药救了不少贫苦百姓。",
	"从泉州到临安的福船装满香料与青瓷，大宋海上丝路举世无双！",
]

static func _build_fallback_entries() -> void:
	for r in CLASSES.size():
		var cdef: Dictionary = CLASSES[r]
		var roles: Array = cdef["roles"]
		for c in 10:
			var cid := r * 10 + c
			var cname: String = ""
			if r == 9:
				cname = str(FOREIGN_NAMES[c % FOREIGN_NAMES.size()])
			elif r == 6:
				cname = str(SURNAMES[(cid * 3 + 7) % SURNAMES.size()]) + str(GIVEN_F[(cid * 5 + c) % GIVEN_F.size()])
			else:
				cname = str(SURNAMES[(cid * 7 + 3) % SURNAMES.size()]) + str(GIVEN_M[(cid * 11 + c) % GIVEN_M.size()])
			_entries.append({
				"id": cid,
				"col": c,
				"row": r,
				"name": cname,
				"role": str(roles[c % roles.size()]),
				"group": str(cdef["group"]),
				"area": str(cdef["area"]),
				"enabled": true,
				"quote": str(QUOTES_BY_ROW[r]),
			})
