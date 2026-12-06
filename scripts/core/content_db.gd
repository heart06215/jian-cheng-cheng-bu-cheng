extends Node
## 内容数据库：所有章节/兵种/敌人/塔/产业/卡牌/武器的数值来源。
## 数据驱动，禁止把数值散落到场景脚本里。

const FILES := {
	"chapters": "res://content/chapters/chapters.json",
	"units": "res://content/units/units.json",
	"enemies": "res://content/enemies/enemies.json",
	"bosses": "res://content/bosses/bosses.json",
	"towers": "res://content/towers/towers.json",
	"industries": "res://content/industries/industries.json",
	"upgrades": "res://content/upgrades/upgrades.json",
	"tech": "res://content/tech/tech.json",
	"events": "res://content/events/events.json",
	"evolutions": "res://content/evolutions/evolutions.json",
	"weapons": "res://content/weapons.json",
	"codex": "res://content/historical_codex/codex.json",
	"endless": "res://content/endless/endless.json",
}
const BALANCE_PATH := "res://content/balance.json"

var data: Dictionary = {}
var balance: Dictionary = {}
var narrative: Dictionary = {}
var _index: Dictionary = {}
var load_errors: Array[String] = []


func _ready() -> void:
	reload()


func reload() -> void:
	load_errors.clear()
	data.clear()
	_index.clear()
	for category: String in FILES.keys():
		var parsed: Variant = _read_json(FILES[category])
		if parsed is Array:
			data[category] = parsed
			_index[category] = {}
			for item: Variant in parsed:
				if item is Dictionary and item.has("id"):
					_index[category][String(item["id"])] = item
		else:
			data[category] = []
			_index[category] = {}
	var narrative_data: Variant = _read_json("res://content/narrative/narrative.json")
	narrative = narrative_data if narrative_data is Dictionary else {}
	balance = _read_json(BALANCE_PATH)
	if not (balance is Dictionary):
		balance = {}
		load_errors.append("balance.json 读取失败")


func _read_json(path: String) -> Variant:
	if not FileAccess.file_exists(path):
		load_errors.append("缺少内容文件: " + path)
		return null
	var text := FileAccess.get_file_as_string(path)
	var json := JSON.new()
	if json.parse(text) != OK:
		load_errors.append("%s 解析失败: %s (line %d)" % [path, json.get_error_message(), json.get_error_line()])
		return null
	return json.data


func list_of(category: String) -> Array:
	return data.get(category, [])


func get_entry(category: String, id: String) -> Dictionary:
	var bucket: Dictionary = _index.get(category, {})
	return bucket.get(id, {})


func chapter(id: String) -> Dictionary:
	return get_entry("chapters", id)


func endless() -> Dictionary:
	return get_entry("endless", "endless")


func unit(id: String) -> Dictionary:
	return get_entry("units", id)


func enemy(id: String) -> Dictionary:
	return get_entry("enemies", id)


func boss(id: String) -> Dictionary:
	return get_entry("bosses", id)


func tower(id: String) -> Dictionary:
	return get_entry("towers", id)


func industry(id: String) -> Dictionary:
	return get_entry("industries", id)


func weapon(id: String) -> Dictionary:
	return get_entry("weapons", id)


func codex_entry(id: String) -> Dictionary:
	return get_entry("codex", id)


## 宗祠议事卡池：接入所有当前满足条件的战斗卡（2026-12-06 起不再限定 7 张起手卡）。
## state 可传入 taken_ids / built_towers / tag_counts / support_abilities / tower_sacrifice。
func prep_combat_cards(hero_weapon: String = "", hero_ranged: bool = false, state: Dictionary = {}) -> Array:
	var taken_ids: Array = state.get("taken_ids", [])
	var built_towers: Array = state.get("built_towers", [])
	var tag_counts: Dictionary = state.get("tag_counts", {})
	var support_abilities: Array = state.get("support_abilities", [])
	var tower_sacrifice := bool(state.get("tower_sacrifice", false))
	var result: Array = []
	for entry: Variant in list_of("upgrades"):
		if not (entry is Dictionary):
			continue
		var card: Dictionary = entry
		if String(card.get("phase", "")) != "combat":
			continue
		var card_id := String(card.get("id", ""))
		if taken_ids.has(card_id):
			continue
		var required_weapon := String(card.get("requires_weapon", ""))
		if required_weapon != "" and required_weapon != hero_weapon:
			continue
		if bool(card.get("requires_melee", false)) and hero_ranged:
			continue
		if tower_sacrifice and (card.has("requires_tower") or bool(card.get("requires_tower_fire", false))):
			continue
		if card.has("requires_tower") and not built_towers.has(String(card["requires_tower"])):
			continue
		if card.has("requires_card") and not taken_ids.has(String(card["requires_card"])):
			continue
		var tags_ok := true
		for tag: Variant in card.get("requires_tags", {}).keys():
			if int(tag_counts.get(String(tag), 0)) < int(card["requires_tags"][tag]):
				tags_ok = false
				break
		if not tags_ok:
			continue
		var conflicts := false
		for conflict: Variant in card.get("conflicts_with", []):
			if taken_ids.has(String(conflict)):
				conflicts = true
				break
		if conflicts:
			continue
		if card.has("exclusive_group"):
			var group := String(card["exclusive_group"])
			var required := String(card.get("requires_card", ""))
			var blocked := false
			for taken_id: Variant in taken_ids:
				var previous := upgrade(String(taken_id))
				if String(previous.get("exclusive_group", "")) == group and String(taken_id) != required:
					blocked = true
					break
			if blocked:
				continue
		var support_id := String(card.get("support", ""))
		if support_id != "" and support_abilities.has(support_id):
			continue
		result.append(card)
	return result


func upgrades_for_phase(phase: String) -> Array:
	var result: Array = []
	for entry: Variant in list_of("upgrades"):
		if entry is Dictionary and String(entry.get("phase", "")) == phase:
			result.append(entry)
	return result


func upgrade(id: String) -> Dictionary:
	return get_entry("upgrades", id)


func event(id: String) -> Dictionary:
	return get_entry("events", id)


func chapter_narrative(chapter_id: String) -> Dictionary:
	var chapters: Dictionary = narrative.get("chapters", {})
	return chapters.get(chapter_id, {})


func support_copy(id: String) -> Dictionary:
	var support: Dictionary = narrative.get("support", {})
	return support.get(id, {})


func tech(id: String) -> Dictionary:
	return get_entry("tech", id)


func available_enemies(progress: float) -> Array:
	var result: Array = []
	for entry: Variant in list_of("enemies"):
		if entry is Dictionary and float(entry.get("unlock_at", 0.0)) <= progress:
			result.append(entry)
	return result


func balance_value(path: String, fallback: Variant = null) -> Variant:
	var node: Variant = balance
	for part: String in path.split("."):
		if node is Dictionary and node.has(part):
			node = node[part]
		else:
			return fallback
	return node
