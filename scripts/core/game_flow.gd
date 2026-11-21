extends Node
## 主状态机与场景切换：菜单 → 章节 → 备战 → 决战 → 结算。

enum State { MENU, CHAPTER_SELECT, PREPARATION, COMBAT, RESULTS }

const SCENES := {
	"menu": "res://scenes/menus/main_menu.tscn",
	"chapters": "res://scenes/menus/chapter_select.tscn",
	"prep": "res://scenes/prep/preparation.tscn",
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
	Economy.setup(chapter, Meta.growth_bonus(), Meta.start_bonus())
	state = State.PREPARATION
	_change_scene(SCENES.prep)
	return true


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


func to_chapter_select() -> void:
	state = State.CHAPTER_SELECT
	GameClock.stop()
	_change_scene(SCENES.chapters)


func _change_scene(path: String) -> void:
	get_tree().change_scene_to_file(path)
