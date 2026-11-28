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


const PREP_COMBAT_IDS := ["eco_ally_hp", "eco_ally_dmg", "eco_repair"]


## 宗祠议事只出战斗向卡牌：排除生产/库存/招募折扣，以及需要前置卡或特定塔型的进化卡。
func prep_combat_cards(hero_weapon: String = "", hero_ranged: bool = false) -> Array:
	var result: Array = []
	for entry: Variant in list_of("upgrades"):
		if not (entry is Dictionary):
			continue
		var card: Dictionary = entry
		var card_id := String(card.get("id", ""))
		var phase := String(card.get("phase", ""))
		if phase == "prep":
			if card_id in PREP_COMBAT_IDS:
				result.append(card)
			continue
		if phase != "combat":
			continue
		if String(card.get("requires_card", "")) != "":
			continue
		if String(card.get("requires_tower", "")) != "":
			continue
		var required_weapon := String(card.get("requires_weapon", ""))
		if required_weapon != "" and required_weapon != hero_weapon:
			continue
		if bool(card.get("requires_melee", false)) and hero_ranged:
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
