extends Node
## 全局事件总线：解耦皇宫、临安城、3D 大舆图战棋、早朝、后宫、经济与音画系统

signal time_advanced(year: int, month: int, slot_index: int)
signal state_changed()
signal scene_switch_requested(target_scene: String, payload: Dictionary)
signal dialogue_requested(speaker: String, title: String, text: String, choices: Array)
signal battle_finished(campaign_id: String, victory: bool, summary: Dictionary)
signal toast_message(text: String)
signal city_captured(city_id: String, city_name: String, old_faction: String, new_faction: String)
signal tech_unlocked(tech_id: String, tech_name: String)
signal policy_unlocked(policy_id: String, policy_name: String)
signal sound_requested(sfx_name: String)
signal modal_requested(modal_name: String, payload: Dictionary)
