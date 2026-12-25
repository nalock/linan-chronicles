extends "res://scenes/palace/PalaceLinan.gd"
## HD-2D 临安都城（二十坊无缝拓展入口，与凤凰山大内共用 5 倍扩容路网与建筑体系）
## 单独运行时默认聚焦十里御街与二十坊；在 Main.gd 中则由 PalaceLinan 无缝承载宫城与京城一体化巡幸。

func _ready() -> void:
	emp_pos = Vector2(0.0, -26.0)
	cam_dist = 165.0
	super._ready()
