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


func start_chapter(chapter_id: String, seed_value: int = 0) -> bool:
	var chapter: Dictionary = Content.chapter(chapter_id)
	if chapter.is_empty():
		push_error("未知章节: " + chapter_id)
		return false
	if bool(chapter.get("locked", false)):
		return false
	last_chapter_id = chapter_id
	Run.start(chapter, seed_value)
	apply_run_bonuses(chapter)
	state = State.PREPARATION
	_change_scene(SCENES.prep)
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
	for key: String in ["ally_hp", "ally_damage", "tower_damage", "hero_damage", "hero_max_hp", "wall_max_hp", "repair_discount", "economy_yield"]:
		if tech.has(key):
			Run.add_modifier(key, float(tech[key]))
	for stat: String in ["damage", "interval", "range", "penetration", "arc"]:
		var bucket: Variant = tech.get("weapon_" + stat, {})
		if bucket is Dictionary:
			for weapon_id: String in bucket.keys():
				if not Run.weapon_modifiers.has(stat):
					Run.weapon_modifiers[stat] = {}
				Run.weapon_modifiers[stat][weapon_id] = float(Run.weapon_modifiers[stat].get(weapon_id, 0.0)) + float(bucket[weapon_id])
	Run.capacity_bonus = int(tech.get("capacity", 0))
	Run.prep_card_limit = 3 + int(tech.get("prep_cards", 0)) + int(chapter.get("tutorial_prep_cards", 0))
	Run.regen_unlocked = bool(tech.get("regen_unlock", 0))
	var starting_units: Dictionary = tech.get("start_units", {})
	for unit_id: String in starting_units.keys():
		if Run.roster.has(unit_id):
			Run.roster[unit_id]["count"] = int(Run.roster[unit_id].get("count", 0)) + int(starting_units[unit_id])
	Economy.setup(chapter, Meta.growth_bonus() + float(tech.get("reserve_bonus", 0.0)), Meta.start_bonus() + float(tech.get("start_bonus", 0.0)))


func begin_battle() -> void:
	if not Run.started:
		return
	Run.deployed = true
	state = State.COMBAT
	_change_scene(SCENES.battle)


func finish_battle(result: Dictionary) -> void:
	if state == State.RESULTS:
		return
	results = result
	var victory := bool(result.get("victory", false))
	var score := float(result.get("base_score", 0.0))
	var growth := int(result.get("growth_points", 0))
	Meta.grant_battle_result(score, growth, victory)
	state = State.RESULTS
	_change_scene(SCENES.results)


func to_menu() -> void:
	state = State.MENU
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


func _change_scene(path: String) -> void:
	get_tree().change_scene_to_file(path)
