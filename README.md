# 《临安风云：山河与沧溟》Godot 4 工程与 WebGL 3D 原型集

基于 **Godot 4.2+** 打造的南宋 1234 端平元年 **HD-2D 皇帝模拟经营 × 陆海空六角格《大战略》战棋** 工程。

## 核心已实装内容
1. **5 倍扩容无缝临安皇城与二十坊活态都城**（[`LinanMetropolisBuilder.gd`](scenes/palace/LinanMetropolisBuilder.gd)、[`PalaceLinan.gd`](scenes/palace/PalaceLinan.gd)）
   - 凤凰山三级依山叠院皇城（大庆殿/垂拱殿/资政殿/福宁坤宁殿/枢密院/天工格物阁/御花园澄碧亭/皇家飞艇塔）+ 四面红墙与和宁门唯一通道。
   - 20 座宋代坊市（五纵六横大街）+ 盐桥内河与清波外河双运河 + 14 座石拱桥（含西湖苏堤涌金口桥、断桥、映波桥、湖心雷峰塔桥）+ 钱塘五大码头船坞灯塔 + 四面木栅禁军大营。
   - **统一道路图与严格避墙避河寻路**：`ROAD_NODES(55)` / `ROAD_SEGS(81)` / `BRIDGES(14)`，皇帝点击路面与 WASD 移动、以及 120 名宫廷与市井百姓全部严格沿街道、和宁门与石拱桥移动，绝不穿墙涉水。
   - **锁定中轴 HD-2D 倾斜视角**：支持左键拖拽平移、滚轮缩放、点击路面自动沿路过桥巡行（带金色虚线路径预览）及卯/午/酉/亥四时段光影演出。
2. **欧亚非 3D 立体大舆图与活态世界**（[`WorldMapHex.gd`](scenes/world_map/WorldMapHex.gd)、[`CityLandmarkBuilder.gd`](scenes/world_map/CityLandmarkBuilder.gd)、[`LivingWorld3D.gd`](scenes/world_map/LivingWorld3D.gd)）
   - 48 块高精 3D PBR 地形瓦片、54 座欧亚非名城（含 24 座专属 3D 地标）、动态草原牛马羊群、丝路驼队、海运帆船与飞鸟炊烟。
3. **陆海空三军 24 大高精雕塑 3D 兵种**（[`UnitModelBuilder.gd`](scenes/world_map/UnitModelBuilder.gd)）
   - 大宋陆海空三军（步人甲、神臂突火枪、背嵬重骑、铜炮、线列师、蒸汽装甲车、福船、火龙炮艇、蒸汽铁甲舰、沧龙潜艇、鲲鹏母舰、飞鸦纸鸢、热气球、镇海飞艇、双翼机等）与欧亚非八大文明特色强敌。
4. **独立 WebGL 浏览器交互原型（免装引擎即开即玩）**
   - `web_prototypes/linan_palace_city_3d.html`：5 倍临安皇城与二十坊无缝 3D 交互原型（严格沿路寻路与 120 市民漫步）
   - `web_prototypes/world_map_3d_demo.html`：欧亚非 3D 大舆图 + 54 名城 + 活态生态 + 24 兵种实装原型
   - `web_prototypes/units_3d_showcase.html`：24 大陆海空 3D 兵模陈列馆
   - `web_prototypes/city_landmarks_showcase.html`：24 座欧亚非名城 3D 地标陈列馆
   - `web_prototypes/terrain_tiles_showcase.html`：48 块 PBR 地形瓦片展示

## Godot 4 本地运行方式
1. 安装 [Godot Engine 4.2+](https://godotengine.org/)；
2. 点击 **Import** 导入本目录下的 `project.godot`；
3. 按 `F5` 运行（内置程序化 3D 建筑/兵模与像素精灵，开箱即跑）。

## 操作说明
- **鼠标左键拖拽 / 滚轮**：平移与缩放锁定倾角 HD-2D 视角
- **鼠标左键点击路面 / 底部坊区按钮**：皇帝自动沿街道、和宁门与石拱桥寻路巡幸
- **`W / A / S / D` 或方向键**：严格沿道路手动步行（遇墙体/河道自动阻挡并沿街滑行）
- **`E`**：与附近的历史名臣/皇后/掌柜/总管（孟珙、秦九韶、谢皇后、柳如眉、文天祥、林挽澜）交谈（龙袍/微服对话不同）
- **顶部按钮**：推进时段（卯/午/酉/亥）、龙袍/微服换装、皇宫/二十坊/全城鸟瞰切换、早朝科技后宫面板、3D 世界舆图与六角格战棋
