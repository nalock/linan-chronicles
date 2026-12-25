extends Node
## 全局事件总线：解耦皇宫、临安城、早朝内政与六角格战棋之间的通信

signal time_advanced(year: int, month: int, slot_index: int)
signal state_changed()
signal scene_switch_requested(target_scene: String, payload: Dictionary)
signal dialogue_requested(speaker: String, title: String, text: String, choices: Array)
signal battle_finished(campaign_id: String, victory: bool, summary: Dictionary)
signal toast_message(text: String)
