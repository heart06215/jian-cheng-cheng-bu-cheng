extends Node
## 主状态机与场景切换：菜单 → 章节 → 备战 → 决战 → 结算。

enum State { MENU, CHAPTER_SELECT, PREPARATION, COMBAT, RESULTS }

const SCENES := {
	"menu": "res://scenes/menus/main_menu.tscn",
	"tech": "res://scenes/menus/tech_tree.tscn",
	"chapters": "res://scenes/menus/chapter_select.tscn",
	"prep": "res://scenes/prep/city_preparation.tscn",
	"battle": "res://scenes/battle/battle.tscn",
	"results": "res://scenes/menus/results.tscn",
}

var state: int = State.MENU
var results: Dictionary = {}
var last_chapter_id: String = ""
## 结算 → 武库 → 下一关：只在本次流程中保留，进入下一关后清空。
var pending_next_chapter: String = ""


func can_start_chapter(chapter_id: String) -> bool:
	return not Content.chapter(chapter_id).is_empty() and Meta.is_chapter_unlocked(chapter_id)


func start_chapter(chapter_id: String, seed_value: int = 0) -> bool:
	pending_next_chapter = ""
	var chapter: Dictionary = Content.chapter(chapter_id)
	if chapter.is_empty():
		push_error("未知章节: " + chapter_id)
		return false
	if not can_start_chapter(chapter_id):
		return false
	last_chapter_id = chapter_id
	Run.start(chapter, seed_value)
	apply_run_bonuses(chapter)
	state = State.PREPARATION
	var era := String(chapter.get("era", ""))
	if era.contains("·"):
		era = era.split("·")[0].strip_edges()
	_change_scene(SCENES.prep, String(chapter.get("name", "")), era)
	return true


func start_endless(seed_value: int = 0) -> bool:
	var endless: Dictionary = Content.endless()
	if endless.is_empty():
		push_error("缺少无尽模式配置")
		return false
	pending_next_chapter = ""
	last_chapter_id = "endless"
	Run.start(endless, seed_value)
	apply_run_bonuses(endless)
	state = State.PREPARATION
	_change_scene(SCENES.prep, String(endless.get("name", "无尽守城")), String(endless.get("era", "永昌烽火")))
	return true


func apply_run_bonuses(chapter: Dictionary) -> void:
	var tech := Meta.tech_bonuses()
	# 教程关临时开放科技，不写入局外解锁；后两关从零开始。
	if bool(chapter.get("tutorial", false)):
		var tutorial: Dictionary = Meta.tech_bonuses_for(chapter.get("tutorial_techs", []))
		for key: String in tutorial.keys():
			var value: Variant = tutorial[key]
			if value is Dictionary:
				var bucket: Dictionary = tech.get(key, {})
				for sub_key: String in value.keys():
					bucket[sub_key] = float(bucket.get(sub_key, 0.0)) + float(value[sub_key])
				tech[key] = bucket
			else:
				tech[key] = float(tech.get(key, 0.0)) + float(value)
	for key: String in ["ally_hp", "ally_damage", "ally_haste", "ally_melee_reduction", "tower_damage", "hero_damage", "hero_max_hp", "hero_speed", "hero_kill_heal", "skill_cooldown", "boss_poise_damage", "wall_max_hp", "repair_discount", "economy_yield"]:
		if tech.has(key):
			Run.add_modifier(key, float(tech[key]))
	# 章节级守城宽容：ch01 新手关可配置 10% 城墙减伤（数据在 chapters.json）。
	var chapter_wall_reduction := float(chapter.get("wall_damage_reduction", 0.0))
	if chapter_wall_reduction > 0.0:
		Run.add_modifier("wall_damage_reduction", chapter_wall_reduction)
	for stat: String in ["damage", "interval", "range", "penetration", "arc"]:
		var bucket: Variant = tech.get("weapon_" + stat, {})
		if bucket is Dictionary:
			for weapon_id: String in bucket.keys():
				if not Run.weapon_modifiers.has(stat):
					Run.weapon_modifiers[stat] = {}
				Run.weapon_modifiers[stat][weapon_id] = float(Run.weapon_modifiers[stat].get(weapon_id, 0.0)) + float(bucket[weapon_id])
	Run.capacity_bonus = int(tech.get("capacity", 0))
	Run.prep_card_limit = int(chapter.get("prep_cards", 3)) + int(tech.get("prep_cards", 0)) + int(chapter.get("tutorial_prep_cards", 0))
	Run.regen_unlocked = bool(tech.get("regen_unlock", 0))
	var starting_units: Dictionary = tech.get("start_units", {})
	for unit_id: String in starting_units.keys():
		if Run.roster.has(unit_id):
			Run.roster[unit_id]["count"] = int(Run.roster[unit_id].get("count", 0)) + int(starting_units[unit_id])
	Economy.setup(chapter, Meta.growth_bonus() + float(tech.get("reserve_bonus", 0.0)), Meta.start_bonus() + float(tech.get("start_bonus", 0.0)))
	# 产能建筑与城墙等级跨关继承；ch01/无尽是新一局的起点，重置城池。
	if String(chapter.get("id", "")) == "ch01" or bool(chapter.get("endless", false)):
		Meta.reset_city_progress()
	else:
		Meta.apply_city_progress()


func begin_battle() -> void:
	if not Run.started:
		return
	Run.deployed = true
	state = State.COMBAT
	_change_scene(SCENES.battle, "决战", String(Run.chapter.get("name", "")))


func finish_battle(result: Dictionary) -> void:
	if state == State.RESULTS:
		return
	results = result
	var victory := bool(result.get("victory", false))
	var score := float(result.get("base_score", 0.0))
	var growth := int(result.get("growth_points", 0))
	var supply: Dictionary = result.get("supply", {})
	if bool(result.get("is_endless", false)):
		Meta.grant_endless_result(growth, float(result.get("endless_time", 0.0)), int(result.get("endless_bosses", 0)))
	else:
		Meta.grant_battle_result(score, growth, victory, supply)
		_record_chapter_clear(result)
	state = State.RESULTS
	_change_scene(SCENES.results)


## 只有战役胜利才推进章节解锁；无尽模式与失败局都不解锁下一章。
func _record_chapter_clear(result: Dictionary) -> void:
	if bool(result.get("is_endless", false)) or not bool(result.get("victory", false)):
		return
	var chapter_id := String(result.get("chapter_id", ""))
	if chapter_id == "":
		chapter_id = last_chapter_id
	if Meta.mark_chapter_cleared(chapter_id):
		result["chapter_clear_bonus"] = Meta.CHAPTER_CLEAR_MERIT


func to_menu() -> void:
	state = State.MENU
	pending_next_chapter = ""
	GameClock.stop()
	_change_scene(SCENES.menu)


func to_tech_tree() -> void:
	state = State.MENU
	GameClock.stop()
	_change_scene(SCENES.tech)


func to_chapter_select() -> void:
	state = State.CHAPTER_SELECT
	GameClock.stop()
	_change_scene(SCENES.chapters)


## 场景切换：墨色淡出 → 换场景 → 淡入。可带一行楷体标题（进入备战 / 决战时的章节卡）。
## QA 截图模式与无头模式下直接切换，保证测试时序不变。
const FADE_OUT := 0.24
const FADE_IN := 0.34
const CAPTION_HOLD := 0.75

var _fade_layer: CanvasLayer = null
var _fade_rect: ColorRect = null
var _caption_box: VBoxContainer = null
var _caption_title: Label = null
var _caption_sub: Label = null
var _transitioning: bool = false
var _pending_path: String = ""


func is_transitioning() -> bool:
	return _transitioning


func _change_scene(path: String, caption: String = "", subcaption: String = "") -> void:
	if Meta.qa_mode or DisplayServer.get_name() == "headless":
		get_tree().change_scene_to_file(path)
		return
	if _transitioning:
		_pending_path = path
		return
	_transitioning = true
	_pending_path = path
	_ensure_fade()
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_STOP
	var has_caption := caption != ""
	_caption_title.text = caption
	_caption_sub.text = subcaption
	_caption_sub.visible = subcaption != ""
	_caption_box.modulate.a = 0.0

	var out := _fade_layer.create_tween()
	out.set_ignore_time_scale(true)
	out.tween_property(_fade_rect, "color:a", 1.0, FADE_OUT * (1.4 if has_caption else 1.0)).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_SINE)
	if has_caption:
		out.tween_property(_caption_box, "modulate:a", 1.0, 0.28)
	await out.finished

	get_tree().change_scene_to_file(_pending_path)
	_pending_path = ""
	await get_tree().process_frame
	await get_tree().process_frame
	if has_caption:
		await get_tree().create_timer(CAPTION_HOLD, true, false, true).timeout

	var back := _fade_layer.create_tween()
	back.set_ignore_time_scale(true)
	if has_caption:
		back.tween_property(_caption_box, "modulate:a", 0.0, 0.22)
	back.tween_property(_fade_rect, "color:a", 0.0, FADE_IN).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_SINE)
	await back.finished
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_transitioning = false
	if _pending_path != "":
		var next := _pending_path
		_pending_path = ""
		_change_scene(next)


func _ensure_fade() -> void:
	if _fade_layer != null and is_instance_valid(_fade_layer):
		return
	_fade_layer = CanvasLayer.new()
	_fade_layer.layer = 100
	_fade_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_fade_layer)
	_fade_rect = ColorRect.new()
	_fade_rect.color = Color(0.035, 0.032, 0.027, 0.0)
	_fade_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_layer.add_child(_fade_rect)
	_fade_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fade_rect.add_child(center)
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_caption_box = VBoxContainer.new()
	_caption_box.add_theme_constant_override("separation", 10)
	_caption_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.add_child(_caption_box)
	_caption_title = UIKit.title("", 64, UIKit.COL_GOLD)
	_caption_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_box.add_child(_caption_title)
	var orn := UIKit.ornament(360.0, Color(0.70, 0.53, 0.28, 0.8))
	orn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_caption_box.add_child(orn)
	_caption_sub = UIKit.label("", 20, UIKit.COL_MUTED)
	_caption_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_caption_box.add_child(_caption_sub)
