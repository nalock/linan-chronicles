# 《临安风云：山河与沧溟》全局开发工作清单与进度盘点

> 截至 2026-12-25 · Godot 4 工程（GitHub `nalock/linan-chronicles` `b64fc2b` & Google Drive 同步包）共 **4,197 行 GDScript** + 10 份完整系统设计文档 + 5 个独立可交互 WebGL 3D 检阅/实景原型。

---

## 一、已完成模块（✅ 设计 + 视觉资产 + Godot 4 同步落地）

### 1. 顶层策划与全套数值世界观文档（10/10 完成）
- [x] **游戏总纲与四时代双科技树**（[game_design_document.md](file:///home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/992a4f4c-6c4a-489b-bb15-6d7e6ca9b628/game_design_document.md)）
- [x] **关键人物与敌我阵营背景设定**（[character_bible.md](file:///home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/992a4f4c-6c4a-489b-bb15-6d7e6ca9b628/character_bible.md)）
- [x] **世界地图地形系统（12 类地貌）**（[world_terrain_design.md](file:///home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/992a4f4c-6c4a-489b-bb15-6d7e6ca9b628/world_terrain_design.md)）
- [x] **陆海空三军与四时代升级兵种树**（[units_and_upgrades.md](file:///home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/992a4f4c-6c4a-489b-bb15-6d7e6ca9b628/units_and_upgrades.md)）
- [x] **欧亚非 78 座历史名城与要塞地理志**（[world_cities_gazetteer.md](file:///home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/992a4f4c-6c4a-489b-bb15-6d7e6ca9b628/world_cities_gazetteer.md)）
- [x] **临安凤凰山皇宫与北方重建皇宫方案**（[imperial_palace_design.md](file:///home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/992a4f4c-6c4a-489b-bb15-6d7e6ca9b628/imperial_palace_design.md)）
- [x] **临安京城六坊活态自动生长与引导方案**（[linan_city_design.md](file:///home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/992a4f4c-6c4a-489b-bb15-6d7e6ca9b628/linan_city_design.md)）
- [x] **后宫养成、妃嫔事件与战后掠夺后宫系统**（[imperial_harem_design.md](file:///home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/992a4f4c-6c4a-489b-bb15-6d7e6ca9b628/imperial_harem_design.md)）
- [x] **会子货币、税收、海外市舶经济体系**（[economy_system_design.md](file:///home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/992a4f4c-6c4a-489b-bb15-6d7e6ca9b628/economy_system_design.md)）
- [x] **城市特产、产业链与生产体系**（[city_production_and_goods.md](file:///home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/992a4f4c-6c4a-489b-bb15-6d7e6ca9b628/city_production_and_goods.md)）

### 2. 世界大地图 3D 美术与可视化基建（100% 合并落地）
- [x] **12 类雕塑 3D 地貌 × 4 变体（48 块高精 3D 烘焙地块）**
  - 检阅台：[terrain_tiles_showcase.html](file:///home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/992a4f4c-6c4a-489b-bb15-6d7e6ca9b628/terrain_tiles_showcase.html) · 已烘焙 `8130×2931` 整盘与 `hex_tileset_hd2d.png`，合入网页版与 Godot 4。
- [x] **24 座历史名城专属奇观 + 54 座 8 大文明 3D 城池 + 长城 + 河道石桥**
  - 检阅台：[city_landmarks_showcase.html](file:///home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/992a4f4c-6c4a-489b-bb15-6d7e6ca9b628/city_landmarks_showcase.html) · 网页大地图 [world_map_3d_demo.html](file:///home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/992a4f4c-6c4a-489b-bb15-6d7e6ca9b628/world_map_3d_demo.html) · Godot 4 [CityLandmarkBuilder.gd](file:///home/antigravity/linan_chronicles/scenes/world_map/CityLandmarkBuilder.gd) & [WorldMapHex.gd](file:///home/antigravity/linan_chronicles/scenes/world_map/WorldMapHex.gd)。
- [x] **大地图生机动态生态（草原牛马、水牛、丝路驼队、远洋帆船、飞鸟、炊烟烽火、鲸跃）**
  - 已合并进网页大地图与 Godot 4 [LivingWorld3D.gd](file:///home/antigravity/linan_chronicles/scenes/world_map/LivingWorld3D.gd)（`V` 键一键开关）。
- [x] **陆海空三军 24 大高精雕塑 3D 兵模（94,980 三角面）与 26 支欧亚非部署军团**
  - 检阅台：[units_3d_showcase.html](file:///home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/992a4f4c-6c4a-489b-bb15-6d7e6ca9b628/units_3d_showcase.html) · 已合并进网页大地图与 Godot 4 [UnitModelBuilder.gd](file:///home/antigravity/linan_chronicles/scenes/world_map/UnitModelBuilder.gd)（`U` 键一键开关）。
- [x] **GitHub 与 Google Drive 双向同步工程骨架**
  - GitHub `nalock/linan-chronicles`（最新提交 `b64fc2b`）与云盘 `linan_chronicles_godot4.zip` 已打通。

---

## 二、已出 3D 原型 / 待确认与移植模块（🟡 进行中）

- [ ] **临安凤凰山大内皇城 × 临安京城六坊 HD-2D 3D 实景**
  - ✅ 已完成网页版一体化 3D 实景漫游原型：[linan_palace_city_3d.html](file:///home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/992a4f4c-6c4a-489b-bb15-6d7e6ca9b628/linan_palace_city_3d.html)（含四时段光影、名臣作息、龙袍/微服切换、皇城 6 大扩建、京城繁荣/政策/时代实时生长、汴京新大内预览）。
  - ⏳ **待完成**：等待你审阅与细化（如殿宇内部精细度/人物精细度/建筑材质细节），确认后再同步升级 Godot 4 中的 [PalaceLinan.gd](file:///home/antigravity/linan_chronicles/scenes/palace/PalaceLinan.gd) 与 [CityLinan.gd](file:///home/antigravity/linan_chronicles/scenes/city/CityLinan.gd)（目前 Godot 里还是早期初版简模）。

---

## 三、尚未开发的核心游戏玩法系统（⬜ 待开发清单）

> 当前“**世界大地图视觉 + 3D 城池/地貌/生机/兵模 + 临安皇城京城 3D 场景**”的皮相与沙盘底座已成型，接下来真正决定“好玩耐玩”的是以下 **6 大可玩系统**（均需同时接入 Godot 4 `GameState.gd` / `EventBus.gd` 形成完整游戏循环）：

### 模块 A：大地图战略战棋核心玩法（类《高级战争 / 大战略》）
- [ ] **A1. 军团行军与六角格寻路系统**：选中 3D 军团高亮可行军范围（按地形移动消耗、陆/海/空通行规则、海峡/渡江/运输船逻辑）。
- [ ] **A2. 陆海空战斗结算与兵种克制**：远程火力（炮兵/火箭艇/空军）、近战反击、地形防御加成、士气与补给线断粮惩罚、攻城战（城防血量/攻城器械加成/占领城市换旗）。
- [ ] **A3. 城市征兵、补员与四时代兵种换装**：在已占领城池消耗白银/人口/军械招募对应兵种，科技解锁后一键将老部队升级为下一时代 3D 兵模。
- [ ] **A4. 敌方势力战略 AI 与回合推进**：蒙古南下围攻襄阳/两淮、海路异域势力舰队巡防、多势力外交（宣战/议和/朝贡/结盟）。
- [ ] **A5. 战后事件触发器**：攻克敌国都城/要塞触发**北方收复重建**、**战后俘虏/掠夺后宫**、**割地赔款**与历史捷报。

### 模块 B：双科技树与国策策略系统
- [ ] **B1. 军事/工业科技树界面与研发队列**：连接天工格物阁科研产出，逐项点亮四时代关键科技（震天雷→水密福船→热气球→焦炭高炉→蒸汽铁甲舰→飞艇→双翼机/线列师）。
- [ ] **B2. 内政/外交策略国策树**：减税重商、军政改革、裁汰冗兵、海禁开放、还都汴京等永久国策 Buff。

### 模块 C：朝堂早朝、奏折批阅与权臣博弈（皇宫玩法深化）
- [ ] **C1. 卯时早朝辩论与投票系统**：主战派（孟珙/余玠/陆秀夫）vs 主和权臣派（贾似道/史弥远旧党）派系博弈与朝议抉择。
- [ ] **C2. 资政殿奏折批阅系统**：每回合随机生成各地灾荒/军报/贪墨/海贸奏折（含虚报识别机制）。
- [ ] **C3. 皇城司暗格密报系统**：监控百官与将领忠诚度，触发反贪抄家、防兵变事件。

### 模块 D：后宫、子嗣培养与战后掠夺后宫系统
- [ ] **D1. 妃嫔好感、位份册封与六宫交互**：谢皇后、贾贵妃、苏婉儿、异域公主及战后俘获异域妃嫔的专属剧情与数值联动（健康/才艺/外戚关系/异域科技加速）。
- [ ] **D2. 尚书房皇子培养与立储系统**：指派名臣任太傅、属性养成与皇位继承衔接。

### 模块 E：经济、会子货币与城市特产贸易网络
- [ ] **E1. 全帝国财政与会子通胀引擎**：田赋/商税/市舶关税/军费维护/皇城与北方城池营建开支闭环，防止会子恶性贬值。
- [ ] **E2. 78 城特产供应链与陆海商路收益**：丝绸/瓷器/茶叶/煤铁/战马/香料按路线自动结算商税，商路被敌军截断时实时断供。
- [ ] **E3. 北方收复名城知府委任与四阶段自动复苏**：收复汴京/洛阳/长安/太原后指派知府并按引导方向自动复苏，解锁汴京新皇宫可自由走动场景。

### 模块 F：视听体验、主菜单、存档与最终打磨
- [ ] **F1. 人物像素立绘 & 对话演出系统**：主角（皇帝龙袍/微服）与 20+ 历史名臣/妃嫔高清像素半身像。
- [ ] **F2. 宋风配乐与环境音效**：古琴/笛萧/战鼓/炮火/海浪/夜市人声动态音轨切换。
- [ ] **F3. 完整主菜单、多槽位存档/读档（JSON/Godot `user://`）与新手引导流程**。
- [ ] **F4. 宫城 ↔ 京城 ↔ 世界大地图无缝场景切换整合**（在 Godot 4 `Main.gd` 中打通全流程可游玩闭环）。

---

## 四、建议下一步推进顺序（高性价比路线）

1. **先定稿【临安皇城 + 京城】3D 美术与细节** → 审阅并打磨 [linan_palace_city_3d.html](file:///home/antigravity/.gemini/jetski/brain/v1/default/jetski_remote_agents_3p_devbox/992a4f4c-6c4a-489b-bb15-6d7e6ca9b628/linan_palace_city_3d.html)，确认后同步升级 Godot 4 工程。
2. **打通【大地图战棋可玩循环】（模块 A1~A4）** → 让大地图上 26 支 3D 军团真正能够**行军、开火、攻城、征兵、过回合**，先把核心战棋乐趣跑通。
3. **接入【双科技树 + 经济财政 + 早朝奏折 + 后宫】（模块 B~E）** → 把“皇宫理政 → 京城造兵造船 → 大地图北伐出海”三条主线彻底串联成完整游戏！
4. **收尾【立绘、音效、存档与全流程打磨】（模块 F）**。
