extends RefCounted
class_name RegionalCityTheme
## 大宋六大核心名城地域风貌主题引擎（Phase 2 城市街区重构）
## 覆盖：临安（江南粉墙黛瓦）、泉州（刺桐红砖海港）、襄阳（荆襄雄关铁壁）、
## 成都（天府蜀锦竹韵）、建康（六朝金陵秦淮）、汴京（东京梦华皇城）

const THEMES: Dictionary = {
	"linan": {
		"id": "linan",
		"name": "临安",
		"subtitle": "东南形胜 · 江南粉墙黛瓦",
		"roof_main": Color(0.18, 0.24, 0.29),
		"roof_accent": Color(0.15, 0.34, 0.30),
		"wall_main": Color(0.91, 0.89, 0.84),
		"wall_trim": Color(0.56, 0.20, 0.16),
		"street_col": Color(0.58, 0.60, 0.59),
		"water_col": Color(0.14, 0.36, 0.38),
		"sun_tint": Color(1.0, 0.94, 0.84),
		"fog_tint": Color(0.74, 0.82, 0.86),
		"awning_cols": [Color(0.18, 0.36, 0.48), Color(0.68, 0.22, 0.18), Color(0.24, 0.44, 0.34)],
		"signs": ["sign_jiulou.png", "sign_washe.png", "sign_chafang.png", "sign_silk.png", "sign_book.png", "sign_huizi.png"],
	},
	"quanzhou": {
		"id": "quanzhou",
		"name": "泉州",
		"subtitle": "东方第一大港 · 刺桐红砖燕尾",
		"roof_main": Color(0.52, 0.22, 0.15),
		"roof_accent": Color(0.16, 0.32, 0.44),
		"wall_main": Color(0.76, 0.38, 0.28),
		"wall_trim": Color(0.90, 0.82, 0.66),
		"street_col": Color(0.64, 0.58, 0.50),
		"water_col": Color(0.08, 0.30, 0.48),
		"sun_tint": Color(1.0, 0.95, 0.82),
		"fog_tint": Color(0.72, 0.84, 0.92),
		"awning_cols": [Color(0.14, 0.34, 0.56), Color(0.78, 0.42, 0.16), Color(0.66, 0.18, 0.18)],
		"signs": ["sign_shibo.png", "sign_huizi.png", "sign_jiulou.png", "sign_silk.png", "sign_shibo.png", "sign_chafang.png"],
	},
	"xiangyang": {
		"id": "xiangyang",
		"name": "襄阳",
		"subtitle": "铁打襄阳 · 荆襄雄关军镇",
		"roof_main": Color(0.16, 0.17, 0.20),
		"roof_accent": Color(0.26, 0.24, 0.22),
		"wall_main": Color(0.56, 0.55, 0.52),
		"wall_trim": Color(0.42, 0.16, 0.14),
		"street_col": Color(0.48, 0.47, 0.45),
		"water_col": Color(0.16, 0.32, 0.30),
		"sun_tint": Color(0.98, 0.90, 0.78),
		"fog_tint": Color(0.72, 0.74, 0.76),
		"awning_cols": [Color(0.46, 0.18, 0.16), Color(0.32, 0.34, 0.36), Color(0.56, 0.40, 0.20)],
		"signs": ["sign_jiulou.png", "sign_huizi.png", "sign_book.png", "sign_chafang.png", "sign_washe.png", "sign_jiulou.png"],
	},
	"chengdu": {
		"id": "chengdu",
		"name": "成都",
		"subtitle": "锦官天府 · 蜀锦竹影茶香",
		"roof_main": Color(0.20, 0.26, 0.24),
		"roof_accent": Color(0.24, 0.40, 0.30),
		"wall_main": Color(0.88, 0.85, 0.76),
		"wall_trim": Color(0.44, 0.28, 0.18),
		"street_col": Color(0.54, 0.56, 0.52),
		"water_col": Color(0.14, 0.40, 0.32),
		"sun_tint": Color(0.98, 0.94, 0.84),
		"fog_tint": Color(0.76, 0.84, 0.78),
		"awning_cols": [Color(0.22, 0.46, 0.34), Color(0.62, 0.24, 0.44), Color(0.72, 0.52, 0.22)],
		"signs": ["sign_silk.png", "sign_chafang.png", "sign_jiulou.png", "sign_book.png", "sign_washe.png", "sign_huizi.png"],
	},
	"jiankang": {
		"id": "jiankang",
		"name": "建康",
		"subtitle": "虎踞龙盘 · 秦淮画舫金陵",
		"roof_main": Color(0.16, 0.22, 0.32),
		"roof_accent": Color(0.22, 0.30, 0.44),
		"wall_main": Color(0.84, 0.84, 0.82),
		"wall_trim": Color(0.60, 0.18, 0.16),
		"street_col": Color(0.54, 0.56, 0.58),
		"water_col": Color(0.14, 0.30, 0.42),
		"sun_tint": Color(1.0, 0.92, 0.82),
		"fog_tint": Color(0.72, 0.78, 0.86),
		"awning_cols": [Color(0.66, 0.20, 0.20), Color(0.20, 0.34, 0.52), Color(0.74, 0.56, 0.24)],
		"signs": ["sign_jiulou.png", "sign_washe.png", "sign_book.png", "sign_chafang.png", "sign_silk.png", "sign_huizi.png"],
	},
	"bianjing": {
		"id": "bianjing",
		"name": "汴京",
		"subtitle": "东京梦华 · 八荒争凑帝都",
		"roof_main": Color(0.68, 0.50, 0.16),
		"roof_accent": Color(0.20, 0.32, 0.42),
		"wall_main": Color(0.86, 0.80, 0.68),
		"wall_trim": Color(0.68, 0.18, 0.14),
		"street_col": Color(0.62, 0.58, 0.50),
		"water_col": Color(0.22, 0.38, 0.34),
		"sun_tint": Color(1.0, 0.92, 0.76),
		"fog_tint": Color(0.84, 0.80, 0.72),
		"awning_cols": [Color(0.74, 0.22, 0.16), Color(0.78, 0.58, 0.18), Color(0.22, 0.38, 0.46)],
		"signs": ["sign_jiulou.png", "sign_washe.png", "sign_huizi.png", "sign_silk.png", "sign_chafang.png", "sign_book.png"],
	},
}

const ORDERED_IDS: Array[String] = ["linan", "quanzhou", "xiangyang", "chengdu", "jiankang", "bianjing"]

static func get_theme(region_id: String) -> Dictionary:
	if THEMES.has(region_id):
		return THEMES[region_id]
	return THEMES["linan"]
