extends Node
## 数值试玩探针：用固定阵容直接跑 ch01，采集波次压力、城防、击杀与结算分。
## 运行：godot --headless --path . res://tests/balance_probe.tscn
## 注意：只做数值观察，不改玩法；qa_mode 下不会切场景。

const CHAPTER := "ch01"
const SCENARIOS := [
	{
		"name": "ch01 空手（0 兵 0 塔）",
		"roster": {},
		"towers": [],
		"seed": 7101,
	},
	{
		"name": "ch01 5 长枪（低于教学要求）",
		"roster": {"spear": 5},
		"towers": [],
		"seed": 7102,
	},
	{
		"name": "ch01 18 人 + 木墙 + 2 塔（教学目标）",
		"roster": {"spear": 12, "archer": 6},
		"towers": ["spear_tower", "bow_tower"],
		"wall": "wood",
		"seed": 7103,
	},
	{
		"name": "ch01 24 混编 + 4 塔（上限）",
		"roster": {"spear": 12, "sword": 6, "archer": 6},
		"towers": ["bow_tower", "cannon_tower", "firelance_tower", "spear_tower"],
		"seed": 7105,
	},
	{
		"name": "ch02 继承：20 人 + 木墙 + 3 廉价塔（主动）",
		"chapter": "ch02",
		"progress": true,
		"growth": 57,
		"total_growth": 127,
		"cleared": ["ch01"],
		"techs": ["eco_farm", "def_mason", "mil_drill", "hero_blade", "weapon_sword_1"],
		"roster": {"spear": 12, "archer": 8},
		"towers": ["spear_tower", "bow_tower", "spear_tower"],
		"wall": "wood",
		"active": true,
		"seed": 7201,
	},
	{
		"name": "ch03 继承：20 人 + 木墙 + 3 廉价塔（主动）",
		"chapter": "ch03",
		"progress": true,
		"growth": 130,
		"total_growth": 300,
		"cleared": ["ch01", "ch02"],
		"techs": ["eco_farm", "def_mason", "mil_drill", "hero_blade", "weapon_sword_1", "eco_market", "def_repair", "mil_armor", "weapon_bow_1"],
		"city": {
			"levels": {"farm": 2, "logging": 2, "trade": 2},
			"wall_material": "wood",
			"tower_attacks": ["", "", "", ""],
			"tower_defenses": ["earth", "earth", "earth", "earth"],
		},
		"roster": {"spear": 10, "sword": 4, "archer": 6},
		"towers": ["spear_tower", "bow_tower", "spear_tower"],
		"wall": "wood",
		"active": true,
		"seed": 7301,
	},
]


func _ready() -> void:
	Engine.time_scale = 6.0
	Meta.qa_mode = true
	Meta.cheat_mode = false
	Meta.reduced_vfx = true
	Meta.growth_points = 0
	Meta.cleared_chapters.clear()
	Meta.flags.clear()
	print("[数值] 开始 ch01 数值试玩，time_scale=%.1f" % Engine.time_scale)
	for scenario: Dictionary in SCENARIOS:
		await _run_scenario(scenario)
	Engine.time_scale = 1.0
	print("[数值] 完成")
	get_tree().quit(0)


func _apply_meta(scenario: Dictionary) -> void:
	Meta.growth_points = int(scenario.get("growth", 0))
	Meta.total_growth = int(scenario.get("total_growth", 0))
	Meta.cleared_chapters.clear()
	for id: Variant in scenario.get("cleared", []):
		Meta.cleared_chapters.append(String(id))
	var techs: Array[String] = ["bow_tower", "cannon_tower", "firelance_tower", "sword", "spear", "bow", "firelance"]
	for id: Variant in scenario.get("techs", []):
		techs.append(String(id))
	Meta.unlocked_tech = techs
	if scenario.has("city"):
		Meta.city_progress = (scenario["city"] as Dictionary).duplicate(true)
	else:
		Meta.city_progress = Meta._default_city_progress()


func _run_scenario(scenario: Dictionary) -> void:
	var chapter: Dictionary = Content.chapter(String(scenario.get("chapter", CHAPTER)))
	_apply_meta(scenario)
	Run.start(chapter, int(scenario["seed"]))
	if bool(scenario.get("progress", false)):
		Flow.apply_run_bonuses(chapter)
	else:
		Economy.setup(chapter, 0.0, 0.0)
		if chapter.has("wall_damage_reduction"):
			Run.add_modifier("wall_damage_reduction", float(chapter.get("wall_damage_reduction")))
	Run.roster.clear()
	for entry: Variant in Content.list_of("units"):
		if entry is Dictionary:
			var unit_id := String(entry.get("id", ""))
			Run.roster[unit_id] = {"count": 0, "route": "horde"}
	for unit_id: String in (scenario["roster"] as Dictionary).keys():
		var route := "elite" if unit_id in ["archer", "gunner"] else "horde"
		Run.roster[unit_id] = {"count": int(scenario["roster"][unit_id]), "route": route}
	Run.wall_material = String(scenario.get("wall", "earth"))
	Run.tower_slots = ["", "", "", ""]
	Run.tower_defenses = ["earth", "earth", "earth", "earth"]
	var towers: Array = scenario["towers"]
	for i in mini(towers.size(), Run.tower_slots.size()):
		Run.tower_slots[i] = String(towers[i])

	var start_stock := {
		"food": Economy.amount("food"),
		"materials": Economy.amount("materials"),
		"gold": Economy.amount("gold"),
	}
	var army_cost := {"food": 0.0, "materials": 0.0, "gold": 0.0}
	for unit_id: String in Run.roster.keys():
		var count := int(Run.roster[unit_id].get("count", 0))
		if count <= 0:
			continue
		var cost: Dictionary = Run.total_cost_for(unit_id, String(Run.roster[unit_id].get("route", "horde")), count)
		for key: String in army_cost.keys():
			army_cost[key] += float(cost.get(key, 0.0))
	print("[数值] ---- %s [%s] ----" % [scenario["name"], chapter.get("id", "")])
	print("[数值] 起始 粮%.0f 材%.0f 金%.0f ｜ 兵力成本 粮%.0f 材%.0f 金%.0f" % [
		start_stock["food"], start_stock["materials"], start_stock["gold"],
		army_cost["food"], army_cost["materials"], army_cost["gold"],
	])

	var battle: Node3D = load("res://scenes/battle/battle.tscn").instantiate()
	add_child(battle)
	await get_tree().process_frame
	battle._smoke = true
	if scenario.has("cap"):
		battle.enemy_alive_cap = int(scenario["cap"])
	battle.hero_unit.auto_mode = true
	battle.hero_unit.revive_wait = 25.0
	var next_log := 0.0
	var next_action := 20.0
	var active := bool(scenario.get("active", false))
	var wall_max := float(battle.defense.max_hp)
	var started := Time.get_ticks_msec()
	while not battle.ended and battle.battle_time < float(battle.battle_duration) + 5.0:
		await get_tree().process_frame
		if active and battle.battle_time >= next_action:
			next_action += 25.0
			if battle.defense.hp_ratio() < 0.62:
				battle.try_repair_wall()
			if battle.enemies_in_wall_zone(10.0).size() >= 5:
				battle.use_rolling_logs()
				battle.use_fire_barrel()
		if battle.battle_time >= next_log:
			next_log += 20.0
			print("[数值] t=%3.0fs 敌%3d 友%2d 城防%3d%% 击杀%3d 主将%s 英雄%3d%%" % [
				battle.battle_time, battle.enemies.size(), battle.alive_ally_count(),
				int(round(battle.defense.hp / wall_max * 100.0)), battle.kills,
				"登场" if battle.boss_fought else "未出",
				int(round(battle.hero_unit.hp / maxf(1.0, battle.hero_unit.max_hp) * 100.0)),
			])
		if Time.get_ticks_msec() - started > 90000:
			print("[数值] 超时中断")
			break
	var ratio: float = float(battle.defense.hp) / wall_max
	var score := ScoringService.escort_score(battle.kills, battle.kill_reference, battle.defense.hp, battle.defense.max_hp, clampf(battle.battle_time / maxf(1.0, battle.battle_duration), 0.0, 1.0))
	print("[数值] 结果 %s ｜ 时长%.0fs 击杀%d 城防%d%% 友军%d 主将%s ｜ 评分%.0f%%" % [
		"胜利" if battle.ended and battle.defense.hp > 0.0 else "失败/中断",
		battle.battle_time, battle.kills, int(round(ratio * 100.0)), battle.alive_ally_count(),
		"登场" if battle.boss_fought else "未出", score * 100.0,
	])
	battle.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
