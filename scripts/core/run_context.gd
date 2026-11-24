extends Node
## 单局上下文：章节、随机种子、阵容、塔位、英雄武器、局内强化倍率。
## 战前准备与决战场共用同一份状态。

var chapter_id: String = ""
var chapter: Dictionary = {}
var seed_value: int = 0
var rng := RandomNumberGenerator.new()
var roster: Dictionary = {}
var tower_slots: Array[String] = []
var hero_weapon: String = "sword"
var wall_material: String = "earth"
var weapon_modifiers: Dictionary = {}
var modifiers: Dictionary = {}
var prep_cards_taken: int = 0
var capacity_bonus: int = 0
var prep_card_limit: int = 3
var regen_unlocked: bool = false
var support_abilities: Array[String] = []
var hero_bow_tier: int = 0
var tower_bow_tier: int = 0
var grants: Dictionary = {}
var taken_upgrades: Array = []
var event_queue: Array[String] = []
var events_resolved: int = 0
var started: bool = false
var deployed: bool = false


func start(chapter_data: Dictionary, seed_in: int = 0) -> void:
	chapter = chapter_data
	chapter_id = String(chapter_data.get("id", ""))
	seed_value = seed_in
	if seed_value == 0:
		seed_value = int(Time.get_unix_time_from_system()) ^ int(randi())
	rng.seed = seed_value
	modifiers.clear()
	prep_cards_taken = 0
	capacity_bonus = 0
	prep_card_limit = 3
	regen_unlocked = false
	support_abilities.clear()
	hero_bow_tier = 0
	tower_bow_tier = 0
	grants.clear()
	weapon_modifiers.clear()
	taken_upgrades.clear()
	event_queue.clear()
	events_resolved = 0
	var event_rng := rng_tag("events")
	var event_pool: Array = Content.list_of("events").duplicate()
	if not event_pool.is_empty():
		var first := event_rng.randi_range(0, event_pool.size() - 1)
		event_queue.append(String(event_pool[first]["id"]))
		event_pool.remove_at(first)
		if not event_pool.is_empty() and event_rng.randf() < 0.7:
			event_queue.append(String(event_pool[event_rng.randi_range(0, event_pool.size() - 1)]["id"]))
	started = true
	deployed = false
	hero_weapon = "sword"
	wall_material = "earth"
	roster.clear()
	for entry: Variant in Content.list_of("units"):
		if entry is Dictionary:
			roster[String(entry["id"])] = {"count": 0, "quantity_level": 0, "quality_level": 0}
	var slot_count := int(Content.balance.get("tower_slots", 4))
	tower_slots.clear()
	for i in slot_count:
		tower_slots.append("bow_tower")


func rng_tag(tag: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(str(seed_value) + "|" + tag)
	return r


func modifier(key: String) -> float:
	return float(modifiers.get(key, 0.0))


func weapon_modifier(weapon_id: String, stat: String) -> float:
	var bucket: Dictionary = weapon_modifiers.get(stat, {})
	return float(bucket.get(weapon_id, 0.0))


func add_modifier(key: String, value: float) -> void:
	modifiers[key] = float(modifiers.get(key, 0.0)) + value


func route_of(unit_id: String) -> String:
	var entry: Dictionary = roster.get(unit_id, {})
	var quantity := int(entry.get("quantity_level", 0))
	var quality := int(entry.get("quality_level", 0))
	if quantity > quality:
		return "horde"
	if quality > quantity:
		return "elite"
	return "balanced"


func quantity_level_of(unit_id: String) -> int:
	return int(roster.get(unit_id, {}).get("quantity_level", 0))


func quality_level_of(unit_id: String) -> int:
	return int(roster.get(unit_id, {}).get("quality_level", 0))


func count_of(unit_id: String) -> int:
	var entry: Dictionary = roster.get(unit_id, {})
	return int(entry.get("count", 0))


func can_change_route(unit_id: String) -> bool:
	return count_of(unit_id) == 0


func set_route(unit_id: String, route: String) -> bool:
	# 兼容旧存档/旧界面：不再作为玩家手动开关，映射为一次数量/质量倾向。
	if not roster.has(unit_id):
		return false
	if route != "horde" and route != "elite":
		return false
	if count_of(unit_id) > 0:
		return false
	if route == "horde":
		roster[unit_id]["quantity_level"] = int(roster[unit_id].get("quantity_level", 0)) + 1
	else:
		roster[unit_id]["quality_level"] = mini(2, int(roster[unit_id].get("quality_level", 0)) + 1)
	return true


func tier_of(unit_id: String) -> String:
	var quality := quality_level_of(unit_id)
	if quality <= 0:
		return "militia"
	if quality == 1:
		return "soldier"
	return "elite"


func can_change_tier(unit_id: String) -> bool:
	return count_of(unit_id) == 0


func set_tier(unit_id: String, tier: String) -> bool:
	if not roster.has(unit_id):
		return false
	if count_of(unit_id) > 0:
		return false
	var levels := {"militia": 0, "soldier": 1, "elite": 2}
	if not levels.has(tier):
		return false
	roster[unit_id]["quality_level"] = int(levels[tier])
	return true


func tier_cfg(unit_id: String) -> Dictionary:
	return Content.balance.get("tiers", {}).get(tier_of(unit_id), {})


func unit_upgrade_cost(unit_id: String, kind: String) -> Dictionary:
	var unit: Dictionary = Content.unit(unit_id)
	var base: Dictionary = unit.get("cost", {})
	var level := quantity_level_of(unit_id) if kind == "quantity" else quality_level_of(unit_id)
	var mult := 1.0 + 0.85 * float(level)
	var result := {}
	for key: String in base.keys():
		result[key] = int(ceil(float(base[key]) * mult * 1.15))
	return result


func upgrade_quantity(unit_id: String) -> bool:
	if not roster.has(unit_id):
		return false
	if quantity_level_of(unit_id) >= 3:
		return false
	if total_units() + 2 > capacity():
		return false
	var cost := unit_upgrade_cost(unit_id, "quantity")
	if not Economy.try_spend(cost):
		return false
	roster[unit_id]["quantity_level"] = quantity_level_of(unit_id) + 1
	roster[unit_id]["count"] = count_of(unit_id) + 2
	return true


func upgrade_quality(unit_id: String) -> bool:
	if not roster.has(unit_id):
		return false
	if quality_level_of(unit_id) >= 2:
		return false
	var cost := unit_upgrade_cost(unit_id, "quality")
	if not Economy.try_spend(cost):
		return false
	roster[unit_id]["quality_level"] = quality_level_of(unit_id) + 1
	return true


const WALL_TIER := {"earth": 1, "wood": 2, "stone": 3}
const WALL_LABEL := {"earth": "一级·土墙", "wood": "二级·木墙", "stone": "三级·石墙"}
const WALL_ORDER := ["earth", "wood", "stone"]
const WALL_UPGRADE_COST := {
	"wood": {"materials": 180, "gold": 30},
	"stone": {"materials": 320, "gold": 80},
}


func set_wall_material(material: String) -> bool:
	if not WALL_TIER.has(material):
		return false
	wall_material = material
	return true


func wall_next_material() -> String:
	var index := WALL_ORDER.find(wall_material)
	if index < 0 or index >= WALL_ORDER.size() - 1:
		return ""
	return WALL_ORDER[index + 1]


func wall_upgrade_cost() -> Dictionary:
	var next := wall_next_material()
	return WALL_UPGRADE_COST.get(next, {}).duplicate()


func can_upgrade_wall() -> bool:
	var next := wall_next_material()
	if next == "":
		return false
	return Economy.can_afford(wall_upgrade_cost())


func upgrade_wall() -> bool:
	var next := wall_next_material()
	if next == "":
		return false
	var cost := wall_upgrade_cost()
	if not Economy.try_spend(cost):
		return false
	wall_material = next
	return true


func wall_tier() -> int:
	return int(WALL_TIER.get(wall_material, 1))


func wall_material_label() -> String:
	return String(WALL_LABEL.get(wall_material, WALL_LABEL["earth"]))


func total_units() -> int:
	var total := 0
	for unit_id: String in roster.keys():
		total += int(roster[unit_id].get("count", 0))
	return total


func capacity() -> int:
	return int(Content.balance.get("ally_capacity", 36)) + capacity_bonus


func unit_cost(unit_id: String) -> Dictionary:
	return unit_cost_for_route(unit_id, route_of(unit_id))


func unit_cost_for_route(unit_id: String, route: String) -> Dictionary:
	var unit: Dictionary = Content.unit(unit_id)
	var base_cost: Dictionary = unit.get("cost", {})
	var route_cfg: Dictionary = Content.balance.get("routes", {}).get(route, {})
	var mult := float(route_cfg.get("cost_mult", 1.0))
	var tier_mult := float(tier_cfg(unit_id).get("cost_mult", 1.0))
	var discount := float(grants.get("recruit_discount", 0.0))
	var result := {}
	for key: String in base_cost.keys():
		result[key] = int(ceil(float(base_cost[key]) * mult * tier_mult * maxf(0.1, 1.0 - discount)))
	return result


func total_cost_for(unit_id: String, route: String, amount: int) -> Dictionary:
	var unit_cost_value := unit_cost_for_route(unit_id, route)
	var result := {}
	for key: String in unit_cost_value.keys():
		result[key] = int(unit_cost_value[key]) * amount
	return result


func tower_cost(cost: Dictionary) -> Dictionary:
	var discount := float(grants.get("tower_discount", 0.0))
	var result := {}
	for key: String in cost.keys():
		result[key] = int(ceil(float(cost[key]) * maxf(0.1, 1.0 - discount)))
	return result


func grant(key: String, value: Variant) -> void:
	if value is float or value is int:
		if typeof(value) == TYPE_BOOL:
			grants[key] = value
		else:
			grants[key] = float(grants.get(key, 0.0)) + float(value)
	else:
		grants[key] = value


func hero_stat(key: String, fallback: float = 0.0) -> float:
	var weapon: Dictionary = Content.weapon(hero_weapon)
	return float(weapon.get(key, fallback))


func reset() -> void:
	started = false
	deployed = false
	chapter = {}
	chapter_id = ""
	modifiers.clear()
	roster.clear()
	tower_slots.clear()


func snapshot() -> Dictionary:
	return {
		"chapter_id": chapter_id,
		"seed": seed_value,
		"roster": roster.duplicate(true),
		"tower_slots": tower_slots.duplicate(),
		"hero_weapon": hero_weapon,
		"modifiers": modifiers.duplicate(true),
	}
