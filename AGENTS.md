# 《临安风云：山河与沧溟》本地 AI 协作指引 (AGENTS.md)

本项目是一款基于 **Godot 4.8 (Forward Plus)** 的南宋（1234 年起）皇帝养成 × 3D 六角格大战略游戏。
在开始任何开发任务前，请先阅读 [`docs/DEV_LOG_AND_HANDOFF.md`](docs/DEV_LOG_AND_HANDOFF.md)（完整沟通决策、踩坑记录与待办路线图）以及 [`docs/game_rules_specification.md`](docs/game_rules_specification.md)（11 章游戏规则白皮书）。

## 核心开发铁律

1. **引擎与零外部依赖**：纯 Godot 4.8 (Forward Plus) + GDScript + GLSL Shader，不引入外部运行时依赖。
2. **Godot 4.8 GDScript 严格解析规范**：
   - 禁止在字典字面量 `{ ... }` 内写多行 `func():` Lambda；改用单行 lambda 或命名方法 `.bind(...)`。
   - 禁止在同类内部使用 `ClassName.static_func.bind(...)`；改用单行 `func(): _static_func(...)`。
   - 禁止对无类型数组字面量的 `for` 循环变量使用 `:=` 推断；必须显式声明 `: String` / `: int`。
3. **美术与 UI 统一标准（方案 B）**：
   - 风格锁定为 **HD-2D（《八方旅人》/《逸剑风云决》）+ 实时 3D 宋风场景/青绿山水大地图**。
   - UI 坚持**极简图标化、少文字墙**（图标 + 精炼数字，人物先展形象、点击后出详情）。
   - 角色四方向行走精灵表必须按单方向独立生成 4 帧真实步态关键帧（Contact-Passing-Contact-Passing），禁止静态图程序变形假走路，且四方向站立帧必须归一化到统一高度（`222px`，脚底基线对齐）。
4. **沟通方式**：
   - 复杂玩法/规则/UI 重构前，优先用**“你问我答”**方式与用户对齐方案；
   - 重大美术改动先给预览图/效果图确认，再批量落地进工程。
   - 全程使用简体中文简洁回复。

## 当前优先待办

1. 复用皇帝主角管线（`emperor_pixel_sheet.png` + `hd2d_walk_4dir.gdshader`），批量制作 13 位命名大臣与路人的四方向四帧 HD-2D 行走图集。
2. 将 `EconomyPanel.gd`、`CityManagePanel.gd`、`WorldBattleHUD.gd` 统一改造为极简图标化宋风 UI。
3. 补齐 `assets/characters_hd2d/citizens_atlas_100.png` 第 6 排女性路人的零重复人脸。
