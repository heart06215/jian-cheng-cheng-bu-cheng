extends Node
## 单局上下文：章节、随机种子、阵容、塔位、英雄武器、局内强化倍率。
## 战前准备与决战场共用同一份状态。

var chapter_id: String = ""
var chapter: Dictionary = {}
var mode: String = "campaign"
var seed_value: int = 0
var time_of_day: String = "night"
var rng := RandomNumberGenerator.new()
var roster: Dictionary = {}
var tower_slots: Array[String] = []
var tower_defenses: Array[String] = []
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
## 七大流派羁绊等级（2/3/4）与临时增益。
var bond_levels: Dictionary = {}
var temp_mods: Dictionary = {}
## 本局招募账本：只记录玩家实际花资源买的兵，撤回时按当时单价返还。
var recruit_ledger: Array[Dictionary] = []
var event_queue: Array[String] = []
var events_resolved: int = 0
var started: bool = false
var deployed: bool = false
var weapon_picked: bool = false


func is_endless() -> bool:
	return mode == "endless"


func start(chapter_data: Dictionary, seed_in: int = 0) -> void:
	chapter = chapter_data
	chapter_id = String(chapter_data.get("id", ""))
	mode = "endless" if bool(chapter_data.get("endless", false)) else "campaign"
	seed_value = seed_in
	if seed_value == 0:
		seed_value = int(Time.get_unix_time_from_system()) ^ int(randi())
	rng.seed = seed_value
	var time_rng := rng_tag("time_of_day")
	var time_roll := time_rng.randf()
	time_of_day = "day" if time_roll < 0.40 else ("dusk" if time_roll < 0.70 else "night")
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
	bond_levels.clear()
	temp_mods.clear()
	recruit_ledger.clear()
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
	weapon_picked = false
	hero_weapon = "sword"
	wall_material = "earth"
	roster.clear()
	for entry: Variant in Content.list_of("units"):
		if entry is Dictionary:
			roster[String(entry["id"])] = {"count": 0, "quantity_level": 0, "quality_level": 0}
	var slot_count := int(Content.balance.get("tower_slots", 4))
	tower_slots.clear()
	tower_defenses.clear()
	for i in slot_count:
		tower_slots.append("")
		tower_defenses.append("earth")


func rng_tag(tag: String) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash(str(seed_value) + "|" + tag)
	return r


func modifier(key: String) -> float:
	var total := float(modifiers.get(key, 0.0))
	var entries: Variant = temp_mods.get(key, [])
	if entries is Array:
		for entry: Variant in entries:
			if entry is Dictionary and float(entry.get("until", 0.0)) > GameClock.game_seconds:
				total += float(entry.get("value", 0.0))
	return total


func add_temp_modifier(key: String, value: float, duration: float) -> void:
	temp_mods[key] = [{"value": value, "until": GameClock.game_seconds + maxf(0.0, duration)}]


func tick_temp_mods(now: float) -> bool:
	var changed := false
	for key: String in temp_mods.keys():
		var before: Array = temp_mods[key]
		var kept: Array = []
		for entry: Variant in before:
			if entry is Dictionary and float(entry.get("until", 0.0)) > now:
				kept.append(entry)
		if kept.is_empty():
			temp_mods.erase(key)
			changed = true
		elif kept.size() != before.size():
			temp_mods[key] = kept
			changed = true
	return changed


## 按持有卡牌统计七大流派（不同卡计数，升级/重复不重复计）。
func card_tag_counts() -> Dictionary:
	var counts: Dictionary = {}
	var seen: Dictionary = {}
	for entry: Variant in taken_upgrades:
		if not (entry is Dictionary):
			continue
		var card_id := String(entry.get("id", ""))
		if card_id == "" or seen.has(card_id):
			continue
		seen[card_id] = true
		var card: Dictionary = Content.upgrade(card_id)
		for tag: Variant in card.get("tags", []):
			var tag_id := String(tag)
			counts[tag_id] = int(counts.get(tag_id, 0)) + 1
	return counts


func bond_level(tag: String) -> int:
	return int(bond_levels.get(tag, 0))


## 宗祠议事：所有满足当前武器、塔、前置卡与流派条件的战斗卡。
func prep_combat_cards() -> Array:
	var hero_ranged := String(Content.weapon(hero_weapon).get("type", "melee")) == "ranged"
	var taken_ids: Array = []
	for entry: Variant in taken_upgrades:
		if entry is Dictionary:
			taken_ids.append(String(entry.get("id", "")))
	var built_towers: Array = []
	for index in tower_slots.size():
		var attack_id := tower_attack(index)
		if attack_id != "":
			built_towers.append(attack_id)
	return Content.prep_combat_cards(hero_weapon, hero_ranged, {
		"taken_ids": taken_ids,
		"built_towers": built_towers,
		"tag_counts": card_tag_counts(),
		"support_abilities": support_abilities.duplicate(),
		"tower_sacrifice": grants.has("tower_sacrifice"),
	})


## 每次拿卡后重算羁绊；只补发新跨过的等级，避免重复叠加。
func refresh_bonds() -> void:
	var counts := card_tag_counts()
	for tag: String in ["hunt", "control", "formation", "arsenal", "valor", "bastion", "blast"]:
		var count := int(counts.get(tag, 0))
		var level := 4 if count >= 4 else (3 if count >= 3 else (2 if count >= 2 else 0))
		var applied := int(bond_levels.get(tag, 0))
		if level <= applied:
			continue
		for step in range(applied + 1, level + 1):
			_apply_bond_reward(tag, step)
		bond_levels[tag] = level


func _apply_bond_reward(tag: String, level: int) -> void:
	match tag:
		"hunt":
			if level == 2:
				add_modifier("damage_vs_elite", 0.20)
			elif level == 3:
				add_modifier("boss_max_hp_reduction", 0.20)
			elif level == 4:
				add_modifier("boss_damage", 0.40)
		"control":
			if level == 2:
				add_modifier("slow_duration", 1.0)
			elif level == 3:
				add_modifier("slow_strength", 0.20)
			elif level == 4:
				add_modifier("damage_vs_slowed_bond", 0.30)
		"formation":
			if level == 2:
				add_modifier("ally_hp", 0.20)
			elif level == 3:
				add_modifier("ally_damage", 0.20)
			elif level == 4:
				add_modifier("ally_haste", 0.20)
		"arsenal":
			if level == 2:
				add_modifier("tower_haste", 0.20)
			elif level == 3:
				add_modifier("tower_damage", 0.30)
			elif level == 4:
				add_modifier("ally_ranged_damage", 0.40)
		"valor":
			if level == 2:
				add_modifier("hero_max_hp", 0.30)
			elif level == 3:
				add_modifier("hero_damage", 0.30)
			elif level == 4:
				add_modifier("skill_cooldown", -0.50)
		"bastion":
			if level == 2:
				add_modifier("wall_max_hp", 0.16)
			elif level == 3:
				add_modifier("wall_damage_reduction", 0.20)
			elif level == 4:
				add_modifier("tower_damage", 0.30)
		"blast":
			if level == 2:
				add_modifier("blast_radius", 0.30)
			elif level == 3:
				add_modifier("blast_damage", 0.40)
			elif level == 4:
				add_modifier("blast_knockback", 2.0)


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


const TOWER_ATTACK_ORDER := ["spear_tower", "bow_tower", "cannon_tower"]
const TOWER_DEFENSE_ORDER := ["earth", "wood", "stone"]
const TOWER_ATTACK_LABEL := {"spear_tower": "弓箭", "bow_tower": "弩箭", "cannon_tower": "大炮"}
const TOWER_DEFENSE_LABEL := {"earth": "土", "wood": "木", "stone": "石"}
const TOWER_ATTACK_UPGRADE_COST := {
	"bow_tower": {"materials": 150},
	"cannon_tower": {"materials": 300, "gold": 70},
}
const TOWER_DEFENSE_UPGRADE_COST := {
	"wood": {"materials": 120},
	"stone": {"materials": 260, "gold": 60},
}

const WALL_TIER := {"earth": 1, "wood": 2, "stone": 3}
const WALL_LABEL := {"earth": "一级·土墙", "wood": "二级·木墙", "stone": "三级·石墙"}
const WALL_ORDER := ["earth", "wood", "stone"]
const WALL_UPGRADE_COST := {
	"wood": {"materials": 180},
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
	if Meta != null and Meta.has_method("record_city_progress"):
		Meta.record_city_progress()
	return true


func wall_tier() -> int:
	return int(WALL_TIER.get(wall_material, 1))


## 城墙材质档位提供的最大耐久加成；数值集中在 balance.wall.tier_hp_bonus。
func wall_hp_bonus(material: String = "") -> float:
	var key := material if material != "" else wall_material
	var table: Dictionary = Content.balance.get("wall", {}).get("tier_hp_bonus", {})
	return float(table.get(key, 0.0))


func wall_max_hp_for(chapter_data: Dictionary, material: String = "") -> float:
	var wall_cfg: Dictionary = Content.balance.get("wall", {})
	var base := float(chapter_data.get("wall_hp", wall_cfg.get("max_hp", 42000.0)))
	return base * (1.0 + wall_hp_bonus(material) + tower_wall_hp_bonus() + modifier("wall_max_hp"))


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


func record_recruit(unit_id: String, amount: int, unit_cost_value: Dictionary) -> void:
	if amount <= 0:
		return
	recruit_ledger.append({
		"unit_id": unit_id,
		"amount": amount,
		"cost": unit_cost_value.duplicate(),
	})


func refundable_count(unit_id: String) -> int:
	var total := 0
	for entry: Dictionary in recruit_ledger:
		if String(entry.get("unit_id", "")) == unit_id:
			total += int(entry.get("amount", 0))
	return total


## 按账本倒序撤回，返回实际返还的资源；路线/价格变了也不会多退。
func refund_recruit(unit_id: String, amount: int) -> Dictionary:
	var refund: Dictionary = {}
	var remaining := mini(amount, mini(count_of(unit_id), refundable_count(unit_id)))
	if remaining <= 0:
		return refund
	var left := remaining
	var index := recruit_ledger.size() - 1
	while index >= 0 and left > 0:
		var entry: Dictionary = recruit_ledger[index]
		if String(entry.get("unit_id", "")) == unit_id:
			var take := mini(left, int(entry.get("amount", 0)))
			var cost: Dictionary = entry.get("cost", {})
			for key: String in cost.keys():
				refund[key] = int(refund.get(key, 0)) + int(cost[key]) * take
			entry["amount"] = int(entry.get("amount", 0)) - take
			left -= take
			if int(entry.get("amount", 0)) <= 0:
				recruit_ledger.remove_at(index)
		index -= 1
	if not roster.has(unit_id):
		roster[unit_id] = {"count": 0, "quantity_level": 0, "quality_level": 0}
	roster[unit_id]["count"] = maxi(0, count_of(unit_id) - remaining)
	return refund


func tower_cost(cost: Dictionary) -> Dictionary:
	var discount := float(grants.get("tower_discount", 0.0))
	var result := {}
	for key: String in cost.keys():
		result[key] = int(ceil(float(cost[key]) * maxf(0.1, 1.0 - discount)))
	return result


func tower_attack(index: int) -> String:
	if index < 0 or index >= tower_slots.size():
		return ""
	var value := String(tower_slots[index])
	return "spear_tower" if value == "stone_tower" else value


func tower_built(index: int) -> bool:
	return tower_attack(index) != ""


func build_tower(index: int, attack_id: String) -> bool:
	if index < 0 or index >= tower_slots.size() or tower_built(index):
		return false
	# 空塔基只能先建弓箭塔；弩箭/大炮必须沿攻击路线逐级升级。
	if attack_id != TOWER_ATTACK_ORDER[0]:
		return false
	var cfg := Content.tower(attack_id)
	if cfg.is_empty():
		return false
	var cost: Dictionary = cfg.get("cost", {})
	if not Economy.try_spend(cost):
		return false
	tower_slots[index] = attack_id
	tower_defenses[index] = "earth"
	if Meta != null and Meta.has_method("record_city_progress"):
		Meta.record_city_progress()
	return true


func tower_defense(index: int) -> String:
	return tower_defenses[index] if index >= 0 and index < tower_defenses.size() else "earth"


func tower_attack_next(index: int) -> String:
	var current := tower_attack(index)
	var at := TOWER_ATTACK_ORDER.find(current)
	if at < 0 or at >= TOWER_ATTACK_ORDER.size() - 1:
		return ""
	return TOWER_ATTACK_ORDER[at + 1]


func tower_defense_next(index: int) -> String:
	var current := tower_defense(index)
	var at := TOWER_DEFENSE_ORDER.find(current)
	if at < 0 or at >= TOWER_DEFENSE_ORDER.size() - 1:
		return ""
	return TOWER_DEFENSE_ORDER[at + 1]


func tower_attack_upgrade_cost(index: int) -> Dictionary:
	return TOWER_ATTACK_UPGRADE_COST.get(tower_attack_next(index), {}).duplicate()


func tower_defense_upgrade_cost(index: int) -> Dictionary:
	return TOWER_DEFENSE_UPGRADE_COST.get(tower_defense_next(index), {}).duplicate()


func upgrade_tower_attack(index: int) -> bool:
	var next := tower_attack_next(index)
	if next == "":
		return false
	var cost: Dictionary = TOWER_ATTACK_UPGRADE_COST.get(next, {})
	if not Economy.try_spend(cost):
		return false
	tower_slots[index] = next
	if Meta != null and Meta.has_method("record_city_progress"):
		Meta.record_city_progress()
	return true


func upgrade_tower_defense(index: int) -> bool:
	var next := tower_defense_next(index)
	if next == "":
		return false
	var cost: Dictionary = TOWER_DEFENSE_UPGRADE_COST.get(next, {})
	if not Economy.try_spend(cost):
		return false
	tower_defenses[index] = next
	if Meta != null and Meta.has_method("record_city_progress"):
		Meta.record_city_progress()
	return true


func tower_attack_label(value: String) -> String:
	return String(TOWER_ATTACK_LABEL.get(value, value))


func tower_defense_label(value: String) -> String:
	return String(TOWER_DEFENSE_LABEL.get(value, value))


## 防御塔建材升级同时加固共享城墙：木 +2%、石 +4%（每座已建塔）。
func tower_material_wall_hp_bonus(material: String) -> float:
	match material:
		"wood":
			return 0.02
		"stone":
			return 0.04
	return 0.0


func tower_wall_hp_bonus() -> float:
	var total := 0.0
	for index in tower_defenses.size():
		if not tower_built(index):
			continue
		total += tower_material_wall_hp_bonus(tower_defense(index))
	return total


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
	tower_defenses.clear()


func snapshot() -> Dictionary:
	return {
		"chapter_id": chapter_id,
		"mode": mode,
		"seed": seed_value,
		"time_of_day": time_of_day,
		"roster": roster.duplicate(true),
		"tower_slots": tower_slots.duplicate(),
		"tower_defenses": tower_defenses.duplicate(),
		"wall_material": wall_material,
		"hero_weapon": hero_weapon,
		"modifiers": modifiers.duplicate(true),
	}
