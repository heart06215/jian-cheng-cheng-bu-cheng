extends Node
## 战斗规则专项回归：弹道线段命中、穿透、过期、暂停、AI 瞄准、卡牌互斥、活体预算、英雄倒地计数。
## godot --headless --path . --quit-after 1200 res://tests/combat_rules.tscn

var battle: Node3D
var passed: int = 0
var failed: int = 0
var targets: Array[CombatUnit] = []


func _ready() -> void:
	Engine.time_scale = 1.0
	Meta.qa_mode = true
	Meta.cheat_mode = false
	Run.start(Content.chapter("ch01"), 4242)
	Economy.setup(Run.chapter, 0.0, 0.0)
	Run.roster.clear()
	Run.hero_weapon = "bow"
	Run.tower_slots[0] = "cannon_tower"
	Run.tower_slots[1] = "bow_tower"
	Economy.stock = {"food": 9000.0, "materials": 9000.0, "gold": 9000.0}
	battle = load("res://scenes/battle/battle.tscn").instantiate()
	add_child(battle)
	await get_tree().process_frame
	battle.enemy_alive_cap = 50
	battle.boss_director.spawned = true
	battle.waves_enabled = false
	await _test_cards()
	await _test_mechanics()
	await _test_profiles()
	await _test_normal_mode_and_save()
	await _clear_battlefield()
	await _test_projectile_hits()
	await _test_pause()
	await _test_ai_aim()
	await _test_cap()
	await _test_hero_death()
	await _test_same_frame_order()
	await _test_zero_ally_and_resources()
	await _test_arena_and_los()
	await _test_wall_runner()
	await _test_wall_durability()
	await _test_aoe_edges()
	await _test_boss_telegraphs()
	await _test_cutscene_advance()
	await _test_mobile_stick_mapping()
	await _test_enemy_pool()
	await _test_lod1_orientation()
	await _test_ally_revive()
	await _test_sword_block()
	await _test_damage_stats()
	await _test_mouse_facing()
	await _test_bow_charge()
	await _test_skill_hit_timing()
	await _test_melee_hit_timing()
	await _test_gemini_cards()
	await _test_card_v2_effects()
	await _test_card_queue()
	await _test_team_buff_separation()
	await _test_combat_feel()
	print("战斗规则回归：%d 通过，%d 失败" % [passed, failed])
	battle.ended = true
	battle._end_resolved = true
	battle._resolution_queued = false
	battle.queue_free()
	await get_tree().process_frame
	await get_tree().process_frame
	AudioManager.stop_all()
	await get_tree().create_timer(0.2).timeout
	AudioManager.shutdown()
	CombatUnit.clear_material_cache()
	await get_tree().create_timer(0.15).timeout
	get_tree().quit(1 if failed > 0 else 0)


func check(condition: bool, message: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		print("  [失败] " + message)


func almost(a: float, b: float, message: String, tolerance: float = 0.05) -> void:
	check(absf(a - b) <= tolerance, "%s（实际 %.3f，期望 %.3f）" % [message, a, b])


func _clear_battlefield() -> void:
	for ally: CombatUnit in battle.allies.duplicate():
		ally.queue_free()
	battle.allies.clear()
	for enemy: CombatUnit in battle.enemies.duplicate():
		enemy.queue_free()
	battle.enemies.clear()
	for tower: TowerSlot in battle.towers.duplicate():
		tower.queue_free()
	battle.towers.clear()
	await get_tree().process_frame


func _spawn_targets() -> void:
	targets.clear()
	for projectile: Node in battle.projectiles.duplicate():
		if is_instance_valid(projectile):
			projectile.queue_free()
	battle.projectiles.clear()
	await _clear_battlefield()
	await get_tree().process_frame
	var positions := [Vector3(0, 0, 10), Vector3(0, 0, 12), Vector3(0, 0, 14)]
	for position: Vector3 in positions:
		battle.spawn_enemy_at("grunt", position, 0.0)
		var unit: CombatUnit = battle.enemies[battle.enemies.size() - 1]
		unit.move_speed = 0.0
		unit.attack_cd = 9999.0
		unit.attack_interval = 9999.0
		targets.append(unit)
	await get_tree().process_frame


func _fire(damage: float, penetration: int, max_distance: float = 20.0, speed: float = 40.0) -> Projectile:
	return battle.spawn_projectile_ray(
		battle.hero_unit, Vector3(0, 1.2, 4), Vector3(0, 0, 1), damage, speed,
		max_distance, 0.3, penetration, 0.0, Color(1, 1, 1), 1.0, [1.0, 0.65, 0.45]
	)


func _test_projectile_hits() -> void:
	await _spawn_targets()
	var before := []
	for unit: CombatUnit in targets:
		before.append(unit.hp)
	_fire(5.0, 1)
	await get_tree().create_timer(0.45).timeout
	almost(targets[0].hp, before[0] - 5.0, "基础箭只命中第一个目标")
	almost(targets[1].hp, before[1], "基础箭不会伤到第二个目标")
	almost(targets[2].hp, before[2], "基础箭不会伤到第三个目标")

	for unit: CombatUnit in targets:
		unit.hp = unit.max_hp
	_fire(5.0, 2)
	await get_tree().create_timer(0.45).timeout
	almost(targets[0].hp, before[0] - 5.0, "穿透 I 命中第一人满伤")
	almost(targets[1].hp, before[1] - 3.25, "穿透 I 第二人 65%")
	almost(targets[2].hp, before[2], "穿透 I 不伤第三人")

	for unit: CombatUnit in targets:
		unit.hp = unit.max_hp
	_fire(5.0, 3)
	await get_tree().create_timer(0.45).timeout
	almost(targets[0].hp, before[0] - 5.0, "穿透 II 第一人满伤")
	almost(targets[1].hp, before[1] - 3.25, "穿透 II 第二人 65%")
	almost(targets[2].hp, before[2] - 2.25, "穿透 II 第三人 45%")

	for unit: CombatUnit in targets:
		unit.hp = unit.max_hp
	_fire(5.0, 1, 2.0)
	await get_tree().create_timer(0.4).timeout
	almost(targets[0].hp, before[0], "超距箭不造成伤害")


func _test_pause() -> void:
	for unit: CombatUnit in targets:
		unit.hp = unit.max_hp
	var projectile := _fire(1.0, 1, 20.0, 2.0)
	await get_tree().create_timer(0.2).timeout
	var z_before := projectile.global_position.z
	GameClock.set_modal_pause(true)
	await get_tree().create_timer(0.35).timeout
	almost(projectile.global_position.z, z_before, "暂停时弹体不移动")
	GameClock.set_modal_pause(false)
	await get_tree().create_timer(0.25).timeout
	check(projectile.global_position.z > z_before + 0.05, "恢复后弹体继续飞行")


func _test_ai_aim() -> void:
	for unit: CombatUnit in targets:
		unit.hp = unit.max_hp
	battle.hero_unit.global_position = Vector3(0, 0, -2)
	battle.hero_unit.aim_dir = Vector3(0, 0, -1)
	battle.hero_unit.auto_mode = true
	battle.hero_unit.attack_cd = 0.0
	var count_before: int = battle.projectiles.size()
	battle.hero_unit.attack_if_ready(1.0)
	battle.hero_unit._tick_pending_attacks(0.2)
	await get_tree().process_frame
	check(battle.projectiles.size() > count_before, "战略 AI 在鼠标反方向仍能出手")
	if battle.projectiles.size() > count_before:
		var projectile: Projectile = battle.projectiles[battle.projectiles.size() - 1]
		check(projectile.direction.z > 0.8, "AI 弹道朝合法目标而非鼠标方向")
	battle.hero_unit.auto_mode = false


func _test_cards() -> void:
	Run.hero_weapon = "bow"
	check(battle._card_available(Content.upgrade("bow_pierce_1")), "弓专精在弓箭局可用")
	check(not battle._card_available(Content.upgrade("bow_pierce_2")), "贯阵箭 II 需要前置")
	check(battle._card_available(Content.upgrade("tower_pierce_1")), "弩车专精在有弓弩塔时可用")
	battle.apply_upgrade(Content.upgrade("bow_pierce_1"))
	check(Run.hero_bow_tier == 1, "贯阵箭 I 写入专精层数")
	check(battle._card_available(Content.upgrade("bow_pierce_2")), "贯阵箭 II 前置满足后可抽")
	check(not battle._card_available(Content.upgrade("bow_heavy")), "贯阵箭与重矢互斥")
	battle.apply_upgrade(Content.upgrade("bow_pierce_2"))
	check(Run.hero_bow_tier == 2, "贯阵箭 II 升到第 2 层")
	battle.apply_upgrade(Content.upgrade("tower_pierce_1"))
	check(Run.tower_bow_tier == 1, "弩车专精写入层数")
	check(not battle._card_available(Content.upgrade("tower_heavy")), "连贯弩与重弩矢互斥")
	Run.hero_weapon = "sword"
	check(not battle._card_available(Content.upgrade("arrow_frost")), "非弓武器不会抽到弓箭专精")
	Run.hero_weapon = "bow"
	check(battle._card_available(Content.upgrade("arrow_frost")), "弓箭局可抽到寒霜箭")
	battle.apply_upgrade(Content.upgrade("arrow_frost"))
	check(bool(Run.grants.get("frost", false)), "寒霜箭写入局内标记")
	Run.grants.clear()
	battle.apply_upgrade(Content.upgrade("arrow_frost"))
	battle.apply_upgrade(Content.upgrade("arrow_multishot"))
	check(bool(Run.grants.get("frost_fan", false)), "寒霜 + 连珠触发冰霜扇射")
	Run.grants.clear()
	battle.apply_upgrade(Content.upgrade("bow_pierce_1"))
	battle.apply_upgrade(Content.upgrade("arrow_burn"))
	check(bool(Run.grants.get("flame_pierce", false)), "贯阵 + 火油触发烈焰贯阵")
	Run.hero_weapon = "spear"
	check(battle._card_available(Content.upgrade("spear_line")), "长枪局可抽破阵枪")
	check(not battle._card_available(Content.upgrade("gunner_scatter")), "非火铳局不抽散铳")
	Run.hero_weapon = "firelance"
	check(battle._card_available(Content.upgrade("gunner_scatter")), "火铳局可抽散铳")
	check(battle._card_available(Content.upgrade("firelance_haste")), "火铳局可抽连珠快铳")
	check(battle._card_available(Content.upgrade("firelance_iron")), "火铳局可抽铁砂破甲")
	check(battle._card_available(Content.upgrade("firelance_burn")), "火铳局可抽炽焰铳管")
	check(battle._card_available(Content.upgrade("firelance_blast")), "火铳局可抽震天爆弹")
	Run.hero_weapon = "sword"
	check(battle._card_available(Content.upgrade("sword_quick")), "腰刀局可抽快刀乱麻")
	check(battle._card_available(Content.upgrade("sword_sweep")), "腰刀局可抽横扫千军")
	check(battle._card_available(Content.upgrade("sword_qi")), "腰刀局可抽破风刀气")
	check(battle._card_available(Content.upgrade("sword_harvest")), "腰刀局可抽血刃收割")
	battle.apply_upgrade(Content.upgrade("sword_sweep"))
	battle.apply_upgrade(Content.upgrade("sword_qi"))
	check(Run.grants.has("shura_slash"), "横扫 + 破风触发修罗血斩")
	Run.hero_weapon = "spear"
	battle.apply_upgrade(Content.upgrade("spear_line"))
	battle.apply_upgrade(Content.upgrade("spear_reach"))
	check(Run.grants.has("dragon_charge"), "破阵枪 + 长驱触发游龙破阵")
	Run.hero_weapon = "firelance"
	battle.apply_upgrade(Content.upgrade("gunner_scatter"))
	battle.apply_upgrade(Content.upgrade("firelance_blast"))
	check(Run.grants.has("thunder_volley"), "散铳 + 震天爆弹触发雷火齐鸣")
	var allies_before: int = int(battle.allies.size())
	battle.apply_upgrade(Content.upgrade("reinforce_3"))
	check(battle.allies.size() >= allies_before + 1, "义兵补阵立即补充友军")
	Run.hero_weapon = "bow"


func _test_normal_mode_and_save() -> void:
	Meta.qa_mode = false
	var normal_battle: Node3D = load("res://scenes/battle/battle.tscn").instantiate()
	add_child(normal_battle)
	await get_tree().process_frame
	check(not Meta.qa_mode, "普通战斗不会强制打开 QA 模式")
	normal_battle.queue_free()
	await get_tree().process_frame
	var temp_path := "user://qa_meta_test.json"
	Meta.save_path_override = temp_path
	Meta.growth_points = 0
	Meta.battles_played = 0
	Meta.unlocked_tech = []
	Meta.grant_battle_result(0.5, 7, true)
	Meta.growth_points = 0
	Meta.battles_played = 0
	Meta.load_meta()
	check(Meta.growth_points == 7, "普通存档重启后发展点仍在")
	check(Meta.battles_played == 1, "普通存档重启后场次仍在")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
	Meta.save_path_override = ""
	Meta.qa_mode = true


func _test_mechanics() -> void:
	# 连珠箭
	Run.grants.clear()
	Run.grants["multishot"] = 2
	battle.hero_unit.auto_mode = false
	battle.hero_unit.aim_dir = Vector3(0, 0, 1)
	battle.hero_unit.attack_cd = 0.0
	var before_count: int = battle.projectiles.size()
	battle.hero_unit.attack_if_ready(1.0)
	battle.hero_unit._tick_pending_attacks(0.2)
	await get_tree().process_frame
	check(battle.projectiles.size() - before_count == 3, "连珠箭一次射出 3 支箭")
	for projectile: Node in battle.projectiles.duplicate():
		projectile.queue_free()
	battle.projectiles.clear()
	# 爆裂箭
	Run.grants.clear()
	Run.grants["explosive"] = true
	battle.hero_unit.attack_cd = 0.0
	battle.hero_unit.attack_if_ready(1.0)
	battle.hero_unit._tick_pending_attacks(0.2)
	await get_tree().process_frame
	var explosive_projectile: Projectile = battle.projectiles[battle.projectiles.size() - 1]
	check(explosive_projectile.explosive_radius > 0.0, "爆裂箭带爆炸半径")
	for projectile: Node in battle.projectiles.duplicate():
		projectile.queue_free()
	battle.projectiles.clear()
	# 寒霜 / 灼烧（只清敌人，保留友军与塔供后续测试）
	for enemy: CombatUnit in battle.enemies.duplicate():
		enemy.queue_free()
	battle.enemies.clear()
	targets.clear()
	await get_tree().process_frame
	battle.spawn_enemy_at("grunt", Vector3(0, 0, 10), 0.0)
	var victim: CombatUnit = battle.enemies[battle.enemies.size() - 1]
	victim.move_speed = 0.0
	victim.attack_cd = 9999.0
	victim.hp = 60.0
	battle.spawn_projectile_ray(
		battle.hero_unit, Vector3(0, 1.2, 4), Vector3(0, 0, 1), 1.0, 40.0, 20.0, 0.4, 1, 0.0,
		Color.WHITE, 1.0, [], false, {"frost": true, "burn": true}
	)
	await get_tree().create_timer(0.4).timeout
	check(victim.slow_until > GameClock.game_seconds, "寒霜命中施加减速")
	check(victim.burn_until > GameClock.game_seconds, "火油命中施加灼烧")
	# 吸血
	Run.grants.clear()
	Run.grants["lifesteal"] = 0.5
	battle.hero_unit.hp = 100.0
	var target_hp := victim.hp
	battle.apply_damage(battle.hero_unit, victim, 10.0)
	check(battle.hero_unit.hp > 100.0, "饮血按伤害回复生命")
	check(victim.hp < target_hp, "吸血测试目标确实掉血")
	# 荆棘
	Run.grants.clear()
	Run.grants["thorns"] = 0.5
	var ally: CombatUnit = battle.allies[0] if not battle.allies.is_empty() else null
	if ally != null:
		ally.invuln_until = -1.0
		battle.spawn_enemy_at("grunt", ally.global_position + Vector3(0.8, 0, 0), 0.0)
		var attacker: CombatUnit = battle.enemies[battle.enemies.size() - 1]
		var attacker_hp := attacker.hp
		battle.apply_damage(attacker, ally, 10.0)
		check(attacker.hp < attacker_hp, "荆棘反弹近战伤害")
	# 招募折扣
	Run.grants.clear()
	var full_cost: int = int(Run.unit_cost("spear").get("food", 0))
	Run.grants["recruit_discount"] = 0.5
	var discounted: int = int(Run.unit_cost("spear").get("food", 0))
	check(discounted < full_cost, "招募令降低招募费用")
	# 火炮范围
	Run.grants.clear()
	Run.grants["cannon_aoe"] = 0.3
	battle.spawn_enemy_at("grunt", Vector3(battle.towers[0].global_position.x, 0, -2), 0.0)
	battle.towers[0].cooldown = 0.0
	battle.towers[0]._fire()
	var cannon_projectile: Projectile = battle.projectiles[battle.projectiles.size() - 1]
	check(cannon_projectile.aoe_radius > 3.0, "爆裂火药提高火炮爆炸半径")
	Run.grants.clear()


func _test_profiles() -> void:
	battle.hero_unit.auto_mode = false
	battle.hero_unit.aim_dir = Vector3(0, 0, 1)
	for tier in [1, 2, 3]:
		Run.hero_bow_tier = tier
		battle.hero_unit.attack_cd = 0.0
		battle.hero_unit.attack_if_ready(1.0)
		battle.hero_unit._tick_pending_attacks(0.2)
		var projectile: Projectile = battle.projectiles[battle.projectiles.size() - 1]
		if tier == 1:
			check(projectile.penetration == 2, "英雄贯阵箭 I 命中上限 2")
		elif tier == 2:
			check(projectile.penetration == 3, "英雄贯阵箭 II 命中上限 3")
		else:
			check(projectile.is_heavy, "英雄重矢为重型弹体")
			almost(projectile.damage, battle.hero_unit.attack_damage * 1.38 * 1.90, "重矢伤害 ×1.38（含满蓄 1.9）", 0.3)
			check(projectile.speed < 34.0, "重矢弹速下降")
			check(battle.hero_unit.attack_cd > battle.hero_unit.attack_interval, "重矢出手间隔变长")
	# 弩塔重弩矢
	var tower: TowerSlot = battle.towers[1]
	battle.spawn_enemy_at("grunt", Vector3(tower.global_position.x, 0, -4), 0.0)
	Run.tower_bow_tier = 3
	tower.cooldown = 0.0
	tower._fire()
	var tower_projectile: Projectile = battle.projectiles[battle.projectiles.size() - 1]
	check(tower_projectile.is_heavy, "重弩矢为重型弹体")
	almost(tower_projectile.damage, tower.damage_value() * 1.55, "重弩矢伤害 ×1.55", 0.2)


func _test_cap() -> void:
	await _clear_battlefield()
	targets.clear()
	battle.enemy_alive_cap = 1
	battle.spawn_enemy_at("grunt", Vector3(0, 0, 10), 0.0)
	battle.spawn_enemy_at("grunt", Vector3(2, 0, 10), 0.0)
	check(battle.enemies.size() == 1, "活体上限为 1 时只生成一个普通敌人")
	battle.enemy_alive_cap = 50


func _test_same_frame_order() -> void:
	await _clear_battlefield()
	targets.clear()
	battle.upgrade_open = false
	battle.enemy_alive_cap = 10
	battle.defense.hp = 1.0
	battle.spawn_enemy_at("grunt", Vector3(0, 0, 8), 0.0)
	var victim: CombatUnit = battle.enemies[battle.enemies.size() - 1]
	victim.hp = 1.0
	var kills_before: int = int(battle.kills)
	battle.apply_damage(battle.hero_unit, victim, 999.0)
	check(battle.kills == kills_before + 1, "击杀仍计入统计")
	check(not battle.upgrade_open, "击杀不会按数量触发卡牌")
	battle.damage_wall(999.0)
	await get_tree().create_timer(0.25).timeout
	check(battle.ended, "同帧破城与击杀后立即结束")
	check(not battle.upgrade_open, "终局帧不会先弹出强化")
	check(battle._wall_broken_end, "同帧裁决记录城防归零")


func _test_zero_ally_and_resources() -> void:
	await _clear_battlefield()
	battle.ended = false
	battle._end_resolved = false
	battle._wall_broken_end = false
	battle._boss_killed_end = false
	battle._timeout_end = false
	battle.upgrade_open = false
	GameClock.set_modal_pause(false)
	battle.defense.max_hp = 200.0
	battle.defense.hp = 100.0
	battle.defense.broken = false
	battle.hero_unit.revive_full()
	battle.hero_unit.invuln_until = -1.0
	battle.waves_enabled = false
	battle.spawn_enemy_at("grunt", Vector3(0, 0, 12), 0.0)
	var enemy: CombatUnit = battle.enemies[battle.enemies.size() - 1]
	enemy.move_speed = 0.0
	battle.hero_unit.global_position = Vector3(0, 0, -120)
	enemy.acquire_target()
	check(enemy.target == null, "攻城门敌军默认不追远处英雄")
	battle.hero_unit.global_position = enemy.global_position + Vector3(0, 0, 2.0)
	enemy.acquire_target()
	check(enemy.target == battle.hero_unit, "英雄贴脸时敌军才短暂转火")
	battle.hero_unit.alive = false
	battle.hero_unit.is_dead = true
	enemy.acquire_target()
	check(enemy.target == null, "英雄倒地后敌军继续回城门目标")
	Economy.stock = {"food": 0.0, "materials": 0.0, "gold": 0.0}
	check(not battle.try_repair_wall(), "零资源时修复被拒绝")
	check(absf(battle.defense.hp - 100.0) < 0.01, "零资源修复失败不扣城防")
	battle.damage_wall(999.0)
	await get_tree().process_frame
	check(battle._wall_broken_end, "零友军时城防仍可被击破并进入结算")


func _test_arena_and_los() -> void:
	await _clear_battlefield()
	battle.ended = false
	var clamped: Vector3 = battle.arena_clamp_point(Vector3(999.0, 0.0, 999.0))
	check(absf(clamped.x - battle.ARENA_X) < 0.01, "战场 X 边界夹取")
	check(absf(clamped.z - battle.ARENA_Z_MAX) < 0.01, "战场 Z 边界夹取")
	check(battle.ARENA_X >= 44.0, "战场 X 扩到 30% 以上")
	check(battle.ARENA_Z_MAX >= 59.0, "战场 Z 向远程扩到 30% 以上")
	await get_tree().physics_frame
	check(not battle.has_line_of_sight(Vector3(0, 0, 10), Vector3(0, 0, -30)), "城墙阻挡 Boss 视线")
	# 扩宽后检查正面与两翼没有缺口。
	for x: float in [-43.5, -40.0, -36.0, 0.0, 36.0, 40.0, 43.5]:
		check(not battle.has_line_of_sight(Vector3(x, 0, 10), Vector3(x, 0, -30)), "城墙正面无缺口 x=%.1f" % x)
	check(not battle.has_line_of_sight(Vector3(44.2, 0, 0), Vector3(44.2, 0, -30)), "右侧墙封闭")
	check(not battle.has_line_of_sight(Vector3(-44.2, 0, 0), Vector3(-44.2, 0, -30)), "左侧墙封闭")
	almost(float(FortBuilder.WALL_HALF_WIDTH), battle.ARENA_X, "城墙宽度与战场 X 边界一致", 0.01)
	var min_wall_x := INF
	var max_wall_x := -INF
	for pos: Vector3 in battle.fort.wall_segment_positions:
		min_wall_x = minf(min_wall_x, pos.x)
		max_wall_x = maxf(max_wall_x, pos.x)
	check(min_wall_x <= -36.0 and max_wall_x >= 36.0, "左右翼墙段已覆盖扩展区")


func _test_wall_durability() -> void:
	await _clear_battlefield()
	Run.modifiers.erase("wall_max_hp")
	Run.wall_material = "earth"
	var earth_max: float = battle.wall_max_hp_value()
	Run.wall_material = "wood"
	var wood_max: float = battle.wall_max_hp_value()
	Run.wall_material = "stone"
	var stone_max: float = battle.wall_max_hp_value()
	check(wood_max > earth_max and stone_max > wood_max, "土→木→石逐级提高城防上限")

	Run.wall_material = "earth"
	battle.defense.broken = false
	battle.defense.max_hp = battle.wall_max_hp_value()
	battle.defense.hp = battle.defense.max_hp * 0.5
	var before_hp: float = battle.defense.hp
	var before_max: float = battle.defense.max_hp
	Run.add_modifier("wall_max_hp", 0.5)
	battle._refresh_from_modifiers()
	almost(battle.defense.max_hp, before_max * 1.5, "城防上限按 +50% 提升", 0.5)
	almost(battle.defense.hp, before_hp + before_max * 0.5, "上限提升同时补足等量当前耐久", 0.5)
	Run.modifiers.erase("wall_max_hp")
	battle.defense.max_hp = battle.wall_max_hp_value()
	battle.defense.hp = battle.defense.max_hp
	battle.defense.hp_changed.emit(battle.defense.hp, battle.defense.max_hp)


func _test_aoe_edges() -> void:
	await _clear_battlefield()
	battle.ended = false
	var center := Vector3(0, 0, 20)
	battle.spawn_enemy_at("grunt", center + Vector3(4.99, 0, 0), 0.0)
	var edge_in: CombatUnit = battle.enemies[battle.enemies.size() - 1]
	edge_in.max_hp = 500.0
	edge_in.hp = 500.0
	edge_in.move_speed = 0.0
	battle.spawn_enemy_at("grunt", center + Vector3(5.01, 0, 0), 0.0)
	var edge_out: CombatUnit = battle.enemies[battle.enemies.size() - 1]
	edge_out.max_hp = 500.0
	edge_out.hp = 500.0
	edge_out.move_speed = 0.0
	battle.aoe_damage(CombatUnit.Team.ALLY, center, 10.0, 5.0, null)
	almost(edge_in.hp, 490.0, "预警圈内侧边缘会被命中", 0.1)
	almost(edge_out.hp, 500.0, "越过预警圈边缘不会受伤", 0.1)

	await _clear_battlefield()
	var from := Vector3(0, 0, 20)
	var to := Vector3(0, 0, 30)
	battle.spawn_enemy_at("grunt", Vector3(2.99, 0, 25), 0.0)
	var lane_in: CombatUnit = battle.enemies[battle.enemies.size() - 1]
	lane_in.max_hp = 500.0
	lane_in.hp = 500.0
	lane_in.move_speed = 0.0
	battle.spawn_enemy_at("grunt", Vector3(3.01, 0, 25), 0.0)
	var lane_out: CombatUnit = battle.enemies[battle.enemies.size() - 1]
	lane_out.max_hp = 500.0
	lane_out.hp = 500.0
	lane_out.move_speed = 0.0
	battle.aoe_damage_segment(CombatUnit.Team.ALLY, from, to, 10.0, 3.0, null)
	almost(lane_in.hp, 490.0, "冲锋直道内侧边缘会命中", 0.1)
	almost(lane_out.hp, 500.0, "越过冲锋直道边缘不会命中", 0.1)

	# 直道末端半圆：终点后一个半径内仍应命中，越过则安全。
	await _clear_battlefield()
	battle.spawn_enemy_at("grunt", Vector3(0, 0, 32.99), 0.0)
	var end_in: CombatUnit = battle.enemies[battle.enemies.size() - 1]
	end_in.max_hp = 500.0
	end_in.hp = 500.0
	end_in.move_speed = 0.0
	battle.spawn_enemy_at("grunt", Vector3(0, 0, 33.01), 0.0)
	var end_out: CombatUnit = battle.enemies[battle.enemies.size() - 1]
	end_out.max_hp = 500.0
	end_out.hp = 500.0
	end_out.move_speed = 0.0
	battle.aoe_damage_segment(CombatUnit.Team.ALLY, from, to, 10.0, 3.0, null)
	almost(end_in.hp, 490.0, "冲锋直道末端内侧会命中", 0.1)
	almost(end_out.hp, 500.0, "越过冲锋直道末端不会命中", 0.1)

	# 同一次冲锋的扫掠线段会重叠；hit_once 保证每个单位只扣一次血。
	await _clear_battlefield()
	battle.spawn_enemy_at("grunt", Vector3(0, 0, 25), 0.0)
	var sweep_once: CombatUnit = battle.enemies[battle.enemies.size() - 1]
	sweep_once.max_hp = 500.0
	sweep_once.hp = 500.0
	sweep_once.move_speed = 0.0
	var hit_log := {}
	battle.aoe_damage_segment(CombatUnit.Team.ALLY, from, to, 10.0, 3.0, null, null, hit_log)
	battle.aoe_damage_segment(CombatUnit.Team.ALLY, from, to, 10.0, 3.0, null, null, hit_log)
	almost(sweep_once.hp, 490.0, "重叠冲锋扫掠只结算一次", 0.1)

	await _clear_battlefield()
	battle.spawn_enemy_at("grunt", Vector3(0, 0, 20), 0.0)
	var stand_still: CombatUnit = battle.enemies[battle.enemies.size() - 1]
	stand_still.max_hp = 500.0
	stand_still.hp = 500.0
	stand_still.move_speed = 0.0
	var still_log := {}
	battle.aoe_damage_segment(CombatUnit.Team.ALLY, from, from, 10.0, 3.0, null, null, still_log)
	battle.aoe_damage_segment(CombatUnit.Team.ALLY, from, from, 10.0, 3.0, null, null, still_log)
	almost(stand_still.hp, 490.0, "原地冲锋卡住只结算一次", 0.1)


func _test_boss_telegraphs() -> void:
	await _clear_battlefield()
	battle.ended = false
	var point := Vector3(2, 0, 12)
	var circles := {"poison": 4.2, "cannon": 4.5, "slam": 5.2, "volley": 5.0}
	for kind: String in circles.keys():
		var radius := float(circles[kind])
		battle.clear_pending_aoe(null)
		battle.delayed_aoe(point, radius, 0.0, 60.0, CombatUnit.Team.ENEMY, null, kind)
		var warning: Node3D = battle.pending_aoe[battle.pending_aoe.size() - 1].get("node")
		check(warning != null, "Boss 预警 %s 已接入" % kind)
		if warning == null:
			continue
		check(warning.scale.is_equal_approx(Vector3(radius, 1.0, radius)), "%s 预警按半径缩放" % kind)
		var mesh := _first_telegraph_mesh(warning)
		check(mesh != null, "%s 预警包含网格" % kind)
		if mesh != null:
			var bounds: AABB = mesh.global_transform * mesh.get_aabb()
			almost(bounds.size.x, radius * 2.0, "%s 预警直径与命中半径一致" % kind, 0.1)
			almost(bounds.size.z, radius * 2.0, "%s 预警纵深与命中半径一致" % kind, 0.1)
	battle.clear_pending_aoe(null)

	var origin := Vector3(8, 0, 8)
	var radius := 3.0
	var length := 7.0
	battle.show_charge_warning(origin, Vector3(0, 0, 1), radius, length)
	var charge_node: Node3D = battle.charge_warning
	check(charge_node != null, "冲锋直道预警已接入")
	if charge_node != null:
		var mesh := _first_telegraph_mesh(charge_node)
		check(mesh != null, "冲锋直道包含网格")
		if mesh != null:
			var bounds: AABB = mesh.global_transform * mesh.get_aabb()
			almost(bounds.size.x, radius * 2.0, "冲锋直道宽度与命中宽度一致", 0.1)
			almost(bounds.size.z, length + radius * 2.0, "冲锋直道长度覆盖起终点两个半径", 0.1)
			almost(bounds.position.z, origin.z - radius, "冲锋直道从起点后一个半径开始", 0.1)
			var surface := mesh.material_override as ShaderMaterial
			check(surface != null, "冲锋预警用扫掠线段裁剪两端")
			if surface != null:
				check(surface.get_shader_parameter("start_xz") == Vector2(origin.x, origin.z), "预警裁剪与伤害同起点")
				almost(float(surface.get_shader_parameter("travel_length")), length, "预警裁剪与伤害同路径长", 0.001)
				almost(float(surface.get_shader_parameter("radius")), radius, "预警裁剪与伤害同半径", 0.001)
	battle.clear_charge_warning()


func _test_cutscene_advance() -> void:
	await _clear_battlefield()
	battle.ended = false
	var lines := [
		{"speaker": "旁白", "text": "第一幕"},
		{"speaker": "旁白", "text": "第二幕"},
		{"speaker": "旁白", "text": "第三幕"},
	]
	battle.hud.show_cutscene(lines, func() -> void: pass)
	await get_tree().process_frame
	var timers: Array[Node] = battle.hud.find_children("CutsceneTimer", "Timer", true, false)
	check(timers.is_empty(), "过场不再自动跳场景")
	var next: Button = null
	for node: Node in battle.hud.find_children("*", "Button", true, false):
		var button := node as Button
		if button != null and button.text == "继续":
			next = button
			break
	check(next != null, "过场继续按钮存在")
	if next != null:
		next.pressed.emit()
		next.pressed.emit()
		await get_tree().process_frame
		var found_progress := false
		for node: Node in battle.hud.find_children("*", "Label", true, false):
			var label := node as Label
			if label != null and label.text == "2 / 3":
				found_progress = true
				break
		check(found_progress, "同一帧连续继续也只前进一张")
	battle.hud._cutscene_skip.call()
	await get_tree().process_frame


func _test_mobile_stick_mapping() -> void:
	var controls := MobileControls.new()
	controls.hero = battle.hero_unit
	controls._on_move(Vector2(0.0, -1.0))
	check(battle.hero_unit.touch_move.y > 0.5, "左摇杆向上对应前进")
	controls._on_move(Vector2(1.0, 0.0))
	check(battle.hero_unit.touch_move.x > 0.5, "左摇杆向右对应右移")
	controls._on_move(Vector2(0.0, 0.0))
	check(battle.hero_unit.touch_move.is_zero_approx(), "左摇杆松开后回到零")
	controls.free()
	var stick := MobileControls.TouchStick.new()
	add_child(stick)
	await get_tree().process_frame
	check(stick.is_processing_input(), "摇杆开启全局松手监听，滑出区域也能归零")
	stick.active = true
	stick.value = Vector2(0.0, 1.0)
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	stick._input(release)
	check(stick.value.is_zero_approx(), "摇杆在区域外松开鼠标也会归零")
	stick.queue_free()
	battle.hero_unit.set_touch_move(Vector2.ZERO)


func _test_enemy_pool() -> void:
	await _clear_battlefield()
	battle.ended = false
	battle._enemy_pool.clear()
	battle.spawn_enemy_at("grunt", Vector3(0, 0, 10), 0.0)
	check(battle.enemies.size() == 1, "对象池测试先生成 1 名敌军")
	var first: EnemyUnit = battle.enemies[0]
	battle.recycle_enemy(first)
	check(battle.enemies.is_empty(), "回收后敌军移出活动列表")
	battle.spawn_enemy_at("grunt", Vector3(0, 0, 12), 0.0)
	check(battle.enemies.size() == 1, "对象池可再次生成敌军")
	var second: EnemyUnit = battle.enemies[0]
	check(second == first, "同类型敌军复用原实例")
	check(second.alive and not second.is_dead, "复用后恢复存活状态")
	check(second.collision_layer == 2, "复用后恢复碰撞层")


func _test_lod1_orientation() -> void:
	var model := VoxelModel.new()
	add_child(model)
	var ok := model.setup(
		"res://assets/glb/enemies/enemy_grunt.glb",
		"res://assets/glb/enemies/enemy_grunt_lod1.glb",
		true
	)
	check(ok and model.full_model != null, "低画质敌军 LOD1 可加载")
	if ok and model.full_model != null:
		almost(model.full_model.rotation.y, PI, "角色 LOD1 已翻转 180° 面向目标", 0.01)
	model.queue_free()


func _first_telegraph_mesh(node: Node3D) -> MeshInstance3D:
	var found := node.find_children("*", "MeshInstance3D", true, false)
	if node is MeshInstance3D:
		found.push_front(node)
	return found[0] as MeshInstance3D if not found.is_empty() else null


func _test_wall_runner() -> void:
	await _clear_battlefield()
	battle.ended = false
	battle.hero_unit.revive_full()
	battle.hero_unit.global_position = Vector3(0, 0, 0)
	battle.spawn_enemy_at("grunt", Vector3(20, 0, 30), 0.0)
	var enemy: EnemyUnit = battle.enemies[battle.enemies.size() - 1] as EnemyUnit
	check(enemy.wall_runner, "普通敌军默认以城门为唯一目标")
	check(absf(enemy.wall_point.x) < 0.01, "敌军攻墙点固定在城门中心")
	enemy.wall_runner = true
	enemy.target = null
	enemy.think(0.1)
	check(enemy.target == null, "攻墙兵默认不被英雄吸走")
	check(enemy._desired_dir.z < 0.0, "攻墙兵朝城门方向移动")
	battle.hero_unit.global_position = enemy.global_position + Vector3(0, 0, 4.5)
	enemy.acquire_target()
	check(enemy.target == battle.hero_unit, "英雄进入 5 米内时攻墙兵转火")
	battle.hero_unit.global_position = enemy.global_position + Vector3(0, 0, 7.0)
	enemy.acquire_target()
	check(enemy.target == null, "英雄离开 5 米后攻墙兵回城门目标")
	enemy.provoked_until = GameClock.game_seconds + 3.0
	enemy.provoked_by = battle.hero_unit
	enemy.acquire_target()
	check(enemy.target == battle.hero_unit, "被英雄攻击后攻墙兵短暂转火")


func _test_ally_revive() -> void:
	await _clear_battlefield()
	battle.ended = false
	battle._wall_broken_end = false
	battle._boss_killed_end = false
	battle._timeout_end = false
	battle._scripted_defeat_end = false
	battle._end_resolved = false
	battle._resolution_queued = false
	battle.battle_time = 0.0
	battle._spawn_ally("spear", Vector3(0, 0, -10))
	var ally: AllyUnit = battle.allies[battle.allies.size() - 1] as AllyUnit
	ally.hp = 1.0
	ally.revive_wait = 1.0
	battle.apply_damage(null, ally, 999.0)
	check(battle.allies.has(ally), "友军倒地后仍保留在队伍中")
	check(ally.is_dead and battle.alive_ally_count() == 0, "倒地友军不计入存活")
	ally.revive_timer = 0.0
	ally.tick_revive(0.01)
	check(ally.alive and not ally.is_dead, "友军计时结束后复活")
	check(battle.alive_ally_count() == 1, "复活后重新计入存活")
	ally.queue_free()
	battle.allies.clear()

	# 鸳鸯阵：前两次复活快速 + 增伤，之后回到基础无限复活节奏。
	Run.grants.clear()
	Run.grants["frm_key"] = true
	Run.grants["frm_key_delay"] = 4.0
	Run.grants["frm_key_pct"] = 0.3
	Run.grants["frm_key_dur"] = 8.0
	battle._spawn_ally("spear", Vector3(0, 0, -10))
	var fast: AllyUnit = battle.allies[battle.allies.size() - 1] as AllyUnit
	fast.hp = 1.0
	battle.apply_damage(null, fast, 999.0)
	almost(fast.revive_timer, 4.0, "鸳鸯阵第一次复活缩短到 4 秒", 0.01)
	check(fast.revive_rush_uses == 1, "鸳鸯阵第一次快速复活计数")
	fast.revive_timer = 0.0
	fast.tick_revive(0.01)
	almost(fast.attack_damage_multiplier(), 1.3, "鸳鸯阵使复活者获得 30% 增伤", 0.01)
	fast.invuln_until = -1.0
	fast.hp = 1.0
	battle.apply_damage(null, fast, 999.0)
	almost(fast.revive_timer, 4.0, "鸳鸯阵第二次复活仍为 4 秒", 0.01)
	check(fast.revive_rush_uses == 2, "鸳鸯阵第二次快速复活计数")
	fast.revive_timer = 0.0
	fast.tick_revive(0.01)
	fast.invuln_until = -1.0
	fast.hp = 1.0
	battle.apply_damage(null, fast, 999.0)
	almost(fast.revive_timer, 14.0, "两次快速复活后回到基础 14 秒", 0.01)
	fast.queue_free()
	battle.allies.clear()
	Run.grants.clear()
	Run.temp_mods.clear()


func _test_sword_block() -> void:
	await _clear_battlefield()
	battle.ended = false
	battle.hero_unit.revive_full()
	battle.hero_unit.invuln_until = -1.0
	battle.hero_unit.guard_until = -1.0
	battle.hero_unit.weapon_id = "sword"
	battle.hero_unit.rotation.y = 0.0
	var source := Node3D.new()
	battle.add_child(source)
	source.global_position = battle.hero_unit.global_position + Vector3(0, 0, 3)
	battle.hero_unit.blocking = true
	var before: float = float(battle.hero_unit.hp)
	battle.hero_unit.receive_damage(100.0, source)
	var blocked_loss: float = before - float(battle.hero_unit.hp)
	battle.hero_unit.blocking = false
	before = float(battle.hero_unit.hp)
	battle.hero_unit.receive_damage(100.0, source)
	var normal_loss: float = before - float(battle.hero_unit.hp)
	check(blocked_loss < normal_loss, "盾刀正面格挡降低伤害")
	almost(blocked_loss, 65.0, "格挡减伤约 35%")
	source.queue_free()


func _test_damage_stats() -> void:
	await _clear_battlefield()
	battle.ended = false
	battle.hero_unit.revive_full()
	battle.hero_unit.invuln_until = -1.0
	battle.damage_stats = {"hero": 0.0, "ally": 0.0, "tower": 0.0, "other": 0.0}
	battle.spawn_enemy_at("grunt", Vector3(0, 0, 10), 0.0)
	var enemy: CombatUnit = battle.enemies[battle.enemies.size() - 1]
	enemy.max_hp = 1000.0
	enemy.hp = 1000.0
	battle.apply_damage(battle.hero_unit, enemy, 10.0)
	battle._spawn_ally("spear", Vector3(0, 0, -10))
	var ally: AllyUnit = battle.allies[battle.allies.size() - 1] as AllyUnit
	battle.apply_damage(ally, enemy, 20.0)
	var tower := TowerSlot.new()
	battle.add_child(tower)
	battle.apply_damage(tower, enemy, 30.0)
	check(is_equal_approx(float(battle.damage_stats["hero"]), 10.0), "英雄伤害单独统计")
	check(is_equal_approx(float(battle.damage_stats["ally"]), 20.0), "友军伤害单独统计")
	check(is_equal_approx(float(battle.damage_stats["tower"]), 30.0), "防御塔伤害单独统计")
	check(is_equal_approx(float(battle.damage_stats["hero"]) + float(battle.damage_stats["ally"]) + float(battle.damage_stats["tower"]), 60.0), "伤害统计合计正确")
	tower.queue_free()
	ally.queue_free()
	battle.allies.clear()
	enemy.queue_free()
	battle.enemies.clear()


func _test_mouse_facing() -> void:
	await _clear_battlefield()
	battle.ended = false
	battle.hero_unit.revive_full()
	battle.hero_unit.auto_mode = false
	battle.hero_unit._mouse_seen = true
	battle.hero_unit._aim_gate_until_ms = Time.get_ticks_msec() + 10000
	battle.hero_unit.aim_dir = Vector3(1, 0, 0)
	battle.hero_unit.rotation.y = 0.0
	battle.hero_unit._desired_dir = Vector3(0, 0, 1)
	battle.hero_unit._aim_snap_until = -1.0
	check(not battle.hero_unit.should_face_move_direction(), "英雄手动处理朝向，基类不抢方向")
	battle.hero_unit.rotation.y = PI * 0.5
	Input.action_press("move_forward")
	battle.hero_unit.think(0.05)
	Input.action_release("move_forward")
	var move_err := absf(angle_difference(battle.hero_unit.rotation.y, 0.0))
	check(move_err > 0.1 and move_err < 1.2, "非攻击时平滑转向移动方向（不是瞬间锁瞄准）")
	battle.hero_unit._aim_snap_until = GameClock.game_seconds + 0.3
	battle.hero_unit.think(0.016)
	var snap_err := absf(angle_difference(battle.hero_unit.rotation.y, PI * 0.5))
	check(snap_err < 0.12, "出手时锁向鼠标瞄准")
	print("[手感] 移动朝向误差=%.2f rad 出手转向误差=%.2f rad" % [move_err, snap_err])


func _test_bow_charge() -> void:
	await _clear_battlefield()
	_clear_projectiles()
	GameClock.reset()
	battle.ended = false
	battle.upgrade_open = false
	battle.hero_unit.revive_full()
	battle.hero_unit.invuln_until = -1.0
	battle.hero_unit.pending_melee.clear()
	battle.hero_unit.knockback_velocity = Vector3.ZERO
	battle.hero_unit.auto_mode = false
	battle.hero_unit.weapon_id = "bow"
	battle.hero_unit.weapon = Content.weapon("bow")
	battle.hero_unit.global_position = Vector3(0, 0, 0)
	battle.hero_unit.aim_dir = Vector3(0, 0, 1)
	Run.grants.clear()
	Run.hero_bow_tier = 0
	battle.hero_unit.attack_cd = 0.0
	var before_shot: int = battle.projectiles.size()
	battle.hero_unit.attack_if_ready()
	await get_tree().process_frame
	check(battle.projectiles.size() == before_shot, "无蓄力参数时弓不发射（取消点按速射）")
	battle.hero_unit.bow_charging = true
	battle.hero_unit.bow_charge_start = GameClock.game_seconds - 0.1
	battle.hero_unit._release_bow_charge()
	await get_tree().process_frame
	check(battle.projectiles.size() == before_shot, "蓄力不足 0.35 秒松开不发射")
	_clear_projectiles()
	battle.hero_unit.attack_cd = 0.0
	battle.hero_unit.attack_if_ready(0.5)
	battle.hero_unit._tick_pending_attacks(0.2)
	await get_tree().process_frame
	var mid: Projectile = battle.projectiles[battle.projectiles.size() - 1]
	var mid_damage := mid.damage
	var mid_speed := mid.speed
	_clear_projectiles()
	battle.hero_unit.attack_cd = 0.0
	battle.hero_unit.attack_if_ready(1.0)
	battle.hero_unit._tick_pending_attacks(0.2)
	await get_tree().process_frame
	var charged: Projectile = battle.projectiles[battle.projectiles.size() - 1]
	check(charged.damage > mid_damage * 1.25, "蓄满伤害明显高于半蓄力")
	check(charged.speed < mid_speed, "蓄满箭弹速低于半蓄力")
	check(charged.penetration >= 2, "蓄满弓获得穿透")
	check(charged.is_heavy, "蓄满弓视为重箭")

	# 伤害随蓄力时长提升，2 秒封顶。
	_clear_projectiles()
	battle.hero_unit.attack_cd = 0.0
	battle.hero_unit.bow_charging = true
	battle.hero_unit.bow_charge_start = GameClock.game_seconds - 1.0
	battle.hero_unit._release_bow_charge()
	battle.hero_unit._tick_pending_attacks(0.2)
	await get_tree().process_frame
	var one_sec: Projectile = battle.projectiles[battle.projectiles.size() - 1]
	var one_sec_damage := one_sec.damage
	_clear_projectiles()
	battle.hero_unit.attack_cd = 0.0
	battle.hero_unit.bow_charging = true
	battle.hero_unit.bow_charge_start = GameClock.game_seconds - 2.0
	battle.hero_unit._release_bow_charge()
	battle.hero_unit._tick_pending_attacks(0.2)
	await get_tree().process_frame
	var two_sec: Projectile = battle.projectiles[battle.projectiles.size() - 1]
	var two_sec_damage := two_sec.damage
	_clear_projectiles()
	battle.hero_unit.attack_cd = 0.0
	battle.hero_unit.bow_charging = true
	battle.hero_unit.bow_charge_start = GameClock.game_seconds - 3.0
	battle.hero_unit._release_bow_charge()
	battle.hero_unit._tick_pending_attacks(0.2)
	await get_tree().process_frame
	var three_sec: Projectile = battle.projectiles[battle.projectiles.size() - 1]
	var three_sec_damage := three_sec.damage
	check(two_sec_damage > one_sec_damage * 1.2, "蓄力 2 秒伤害明显高于 1 秒")
	almost(two_sec_damage, three_sec_damage, "蓄力超过 2 秒伤害封顶", 0.01)
	_clear_projectiles()
	Run.hero_bow_tier = 0


func _test_skill_hit_timing() -> void:
	await _clear_battlefield()
	_clear_projectiles()
	GameClock.reset()
	battle.ended = false
	battle.upgrade_open = false
	battle.hero_unit.revive_full()
	battle.hero_unit.invuln_until = -1.0
	battle.hero_unit.pending_melee.clear()
	battle.hero_unit.knockback_velocity = Vector3.ZERO
	battle.hero_unit.auto_mode = false
	battle.hero_unit.weapon_id = "sword"
	battle.hero_unit.weapon = Content.weapon("sword")
	battle.hero_unit.global_position = Vector3(0, 0, 0)
	battle.hero_unit.rotation.y = 0.0
	battle.hero_unit.skill_cd = 0.0
	battle.hero_unit.dead = false
	Run.grants.clear()
	battle.spawn_enemy_at("grunt", Vector3(1.5, 0, 0), 0.0)
	var target: CombatUnit = battle.enemies[battle.enemies.size() - 1]
	target.max_hp = 500.0
	target.hp = 500.0
	target.move_speed = 0.0
	target.attack_cd = 9999.0
	await get_tree().process_frame

	var expected := 5.0 / 30.0
	battle.hero_unit.try_skill()
	almost(target.hp, 500.0, "技能起手瞬间不结算伤害", 0.1)
	check(not battle.hero_unit.pending_melee.is_empty(), "技能伤害进入命中帧队列")
	if not battle.hero_unit.pending_melee.is_empty():
		almost(float(battle.hero_unit.pending_melee[0].get("time", -1.0)), expected, "盾刀技能按第 5 帧命中", 0.001)
	await get_tree().create_timer(expected + 0.30).timeout
	check(target.hp < 500.0, "到达命中帧后技能伤害落地")
	battle.hero_unit.pending_melee.clear()
	var hit_frames := {"sword": 5, "spear": 5, "bow": 11, "firelance": 6, "miaodao": 7}
	for weapon: String in hit_frames.keys():
		battle.hero_unit.weapon_id = weapon
		almost(
			battle.hero_unit._skill_hit_delay(),
			float(hit_frames[weapon]) / 30.0,
			"技能命中帧映射 " + weapon,
			0.001
		)
	var hero: HeroUnit = battle.hero_unit
	hero.weapon_id = "spear"
	hero.weapon = Content.weapon("spear")
	hero.skill_cd = 0.0
	hero.position = Vector3.ZERO
	hero.aim_dir = Vector3(0, 0, 1)
	hero.try_skill()
	check(hero.position.is_equal_approx(Vector3.ZERO), "破阵突刺起手留在原地")
	await get_tree().create_timer(hero._skill_hit_delay() + 0.12).timeout
	check(hero.position.z > 4.0, "破阵突刺到命中帧才抵达终点")
	hero.skill_cd = 0.0
	hero.try_skill()
	hero._die()
	check(hero.pending_melee.is_empty(), "死亡清除待结算技能")
	hero.revive_full()
	# 恢复测试环境默认弓，避免后续用例读到盾刀 weapon 字典走成近战分支。
	battle.hero_unit.weapon_id = "bow"
	battle.hero_unit.weapon = Content.weapon("bow")
	_clear_projectiles()
	await _clear_battlefield()


func _test_melee_hit_timing() -> void:
	await _clear_battlefield()
	_clear_projectiles()
	GameClock.reset()
	battle.ended = false
	battle.upgrade_open = false
	battle.hero_unit.revive_full()
	battle.hero_unit.invuln_until = -1.0
	battle.hero_unit.pending_melee.clear()
	battle.hero_unit.auto_mode = false
	battle.hero_unit.weapon_id = "sword"
	battle.hero_unit.weapon = Content.weapon("sword")
	battle.hero_unit.global_position = Vector3.ZERO
	battle.hero_unit.rotation.y = 0.0
	battle.hero_unit.attack_cd = 0.0
	battle.hero_unit.combo_count = 0
	battle.hero_unit.combo_last_time = -10.0
	Run.grants.clear()
	battle.spawn_enemy_at("grunt", Vector3(0, 0, 1.5), 0.0)
	var target: CombatUnit = battle.enemies[battle.enemies.size() - 1]
	target.max_hp = 500.0
	target.hp = 500.0
	target.move_speed = 0.0
	target.attack_cd = 9999.0
	await get_tree().process_frame

	battle.hero_unit.attack_if_ready()
	almost(target.hp, 500.0, "普攻起手瞬间不结算伤害", 0.1)
	check(not battle.hero_unit.pending_melee.is_empty(), "普攻伤害进入命中帧队列")
	if not battle.hero_unit.pending_melee.is_empty():
		almost(float(battle.hero_unit.pending_melee[0].get("time", -1.0)), 4.0 / 30.0 / 1.45, "盾刀第一段按第 4 帧命中", 0.001)
	await get_tree().create_timer(0.22).timeout
	check(target.hp < 500.0, "普攻到达命中帧后落地")

	battle.hero_unit.pending_melee.clear()
	battle.hero_unit.attack_cd = 0.0
	battle.hero_unit.combo_count = 1
	battle.hero_unit.combo_last_time = GameClock.game_seconds
	target.hp = 500.0
	target.slow_factor = 1.0
	target.slow_until = -1.0
	battle.hero_unit.attack_if_ready()
	if not battle.hero_unit.pending_melee.is_empty():
		almost(float(battle.hero_unit.pending_melee[0].get("slow_factor", 0.0)), 0.5, "盾刀第二段为盾击减速", 0.01)
		almost(float(battle.hero_unit.pending_melee[0].get("time", -1.0)), 5.0 / 30.0 / 1.45, "盾击按第 5 帧命中", 0.001)
	await get_tree().create_timer(0.22).timeout
	check(target.slow_until > GameClock.game_seconds, "盾击命中后目标短暂减速")
	battle.hero_unit.pending_melee.clear()
	# 恢复后续用例依赖的默认弓与削韧状态。
	battle.hero_unit.weapon_id = "bow"
	battle.hero_unit.weapon = Content.weapon("bow")
	battle.hero_unit.combo_count = 0
	battle.hero_unit.combo_last_time = -10.0
	battle.hero_unit.poise_mult = 1.0
	battle.hero_unit.poise_mult_until = -1.0
	battle.hero_unit.guard_until = -1.0
	battle.hero_unit.attack_cd = 0.0
	Run.hero_bow_tier = 0
	await _clear_battlefield()


func _test_gemini_cards() -> void:
	await _clear_battlefield()
	_clear_projectiles()
	battle.ended = false
	battle.upgrade_open = false
	GameClock.reset()
	GameClock.set_modal_pause(false)
	battle.hero_unit.revive_full()
	battle.hero_unit.invuln_until = -1.0
	battle.hero_unit.pending_melee.clear()
	battle.hero_unit.knockback_velocity = Vector3.ZERO
	battle.hero_unit.auto_mode = false
	battle.hero_unit.global_position = Vector3(0, 0, 0)
	battle.hero_unit.aim_dir = Vector3(0, 0, 1)
	Run.hero_bow_tier = 0
	Run.grants.clear()

	# 矢如飞蝗：主箭 100%，额外两箭各 55%。
	battle.hero_unit.weapon_id = "bow"
	battle.hero_unit.attack_cd = 0.0
	var count_before: int = battle.projectiles.size()
	battle.hero_unit.attack_if_ready(1.0)
	battle.hero_unit._tick_pending_attacks(0.2)
	await get_tree().process_frame
	var volley: Array = []
	for i in range(count_before, battle.projectiles.size()):
		volley.append(battle.projectiles[i])
	check(volley.size() == 1, "未抽连珠时只射 1 支箭")
	_clear_projectiles()
	Run.grants["multishot"] = 2
	battle.hero_unit.attack_cd = 0.0
	count_before = battle.projectiles.size()
	battle.hero_unit.attack_if_ready(1.0)
	battle.hero_unit._tick_pending_attacks(0.2)
	await get_tree().process_frame
	volley.clear()
	for i in range(count_before, battle.projectiles.size()):
		volley.append(battle.projectiles[i])
	check(volley.size() == 3, "连珠箭一次射出 3 支箭")
	if volley.size() == 3:
		var damages: Array = []
		for shot: Projectile in volley:
			damages.append(shot.damage)
		damages.sort()
		var main_damage := float(damages[2])
		almost(float(damages[0]), main_damage * 0.55, "连珠箭额外箭 55%", 0.1)
		almost(float(damages[1]), main_damage * 0.55, "连珠箭第二支额外箭 55%", 0.1)
	_clear_projectiles()

	# 三眼铳：三道 48% 短铳，同一目标最多中两道。
	Run.grants.clear()
	Run.grants["gunner_scatter"] = true
	battle.hero_unit.weapon_id = "firelance"
	battle.spawn_enemy_at("grunt", Vector3(0, 0, 3.0), 0.0)
	var scatter_target: CombatUnit = battle.enemies[battle.enemies.size() - 1]
	scatter_target.max_hp = 500.0
	scatter_target.hp = 500.0
	scatter_target.move_speed = 0.0
	scatter_target.attack_cd = 9999.0
	battle.hero_unit.attack_cd = 0.0
	var hp_before := scatter_target.hp
	battle.hero_unit.attack_if_ready()
	await get_tree().create_timer(0.5).timeout
	var scatter_loss := hp_before - scatter_target.hp
	almost(scatter_loss, battle.hero_unit.attack_damage * 0.48 * 2.0, "散铳同一目标最多中两道", 2.0)
	# 炽焰铳管：每秒 4 点灼烧。
	scatter_target.burn_stacks = 0
	scatter_target.burn_dps = 0.0
	scatter_target.burn_until = 0.0
	Run.grants.clear()
	Run.grants["firelance_burn"] = true
	battle.apply_on_hit(scatter_target, {"burn": true}, battle.hero_unit)
	almost(scatter_target.burn_dps, 4.0, "炽焰铳管每秒 4 点灼烧", 0.1)
	_clear_projectiles()
	for enemy: CombatUnit in battle.enemies.duplicate():
		enemy.queue_free()
	battle.enemies.clear()
	await get_tree().process_frame

	# 天火焚城：火油命中灼烧目标时引爆层数。
	Run.grants.clear()
	battle.spawn_enemy_at("grunt", Vector3(5, 0, 8), 0.0)
	var burning: CombatUnit = battle.enemies[battle.enemies.size() - 1]
	burning.max_hp = 500.0
	burning.hp = 500.0
	burning.apply_burn(3.0, 4.0)
	var burning_before := burning.hp
	battle.firepot_ignite(CombatUnit.Team.ALLY, burning.global_position, 10.0, 4.5, battle.hero_unit)
	check(burning.burn_stacks == 0, "火油引爆灼烧层数")
	check(burning.hp < burning_before, "火油引爆造成爆发伤害")
	for enemy: CombatUnit in battle.enemies.duplicate():
		enemy.queue_free()
	battle.enemies.clear()
	await get_tree().process_frame

	# 血战收割：击杀后下一次挥砍 +30%，并消耗该增益。
	Run.grants.clear()
	Run.grants["sword_harvest"] = true
	battle.hero_unit.weapon_id = "sword"
	battle.hero_unit.weapon = Content.weapon("sword")
	battle.spawn_enemy_at("grunt", Vector3(0, 0, 2.5), 0.0)
	var victim: CombatUnit = battle.enemies[battle.enemies.size() - 1]
	victim.hp = 1.0
	battle.apply_damage(battle.hero_unit, victim, 50.0)
	check(Run.grants.has("sword_harvest_next"), "血战收割击杀后获得下一刀增益")
	battle.hero_unit.attack_cd = 0.0
	battle.hero_unit.attack_if_ready()
	check(not Run.grants.has("sword_harvest_next"), "下一刀挥出后消耗收割增益")
	for enemy: CombatUnit in battle.enemies.duplicate():
		enemy.queue_free()
	battle.enemies.clear()
	await get_tree().process_frame

	# 三棱透甲：对攻城槌与敌将 +40%，普通兵不吃加成。
	Run.grants.clear()
	Run.grants["spear_armor_pierce"] = true
	battle.hero_unit.weapon_id = "spear"
	battle.spawn_enemy_at("ram", Vector3(0, 0, 6), 0.0)
	var ram: CombatUnit = battle.enemies[battle.enemies.size() - 1]
	ram.max_hp = 1000.0
	ram.hp = 1000.0
	battle.spawn_enemy_at("grunt", Vector3(3, 0, 6), 0.0)
	var normal: CombatUnit = battle.enemies[battle.enemies.size() - 1]
	normal.max_hp = 1000.0
	normal.hp = 1000.0
	var ram_before := ram.hp
	var normal_before := normal.hp
	battle.apply_damage(battle.hero_unit, ram, 10.0)
	battle.apply_damage(battle.hero_unit, normal, 10.0)
	almost(ram_before - ram.hp, 14.0, "透甲枪尖对攻城槌 +40%", 0.1)
	almost(normal_before - normal.hp, 10.0, "透甲枪尖不对普通兵加成", 0.1)
	for enemy: CombatUnit in battle.enemies.duplicate():
		enemy.queue_free()
	battle.enemies.clear()
	await get_tree().process_frame

	# 敌将削韧：游龙刺战技窗口 +25%，铁砂破甲弹 +25%。
	battle.spawn_boss(Content.boss("warlord_feng"))
	await get_tree().process_frame
	var boss: BossUnit = battle.boss
	if boss != null:
		Run.grants.clear()
		boss.poise = boss.poise_max
		var base_before := boss.poise
		boss.receive_damage(10.0, battle.hero_unit)
		var base_poise := base_before - boss.poise
		battle.hero_unit.poise_mult = 1.8
		battle.hero_unit.poise_mult_until = GameClock.game_seconds + 1.0
		boss.poise = boss.poise_max
		var heavy_before := boss.poise
		boss.receive_damage(10.0, battle.hero_unit)
		almost(heavy_before - boss.poise, base_poise * 1.8, "重击分类提高 Boss 削韧", 0.05)
		battle.hero_unit.poise_mult = 1.0
		battle.hero_unit.poise_mult_until = -1.0
		Run.grants["spear_poise"] = true
		battle.hero_unit.weapon_id = "spear"
		battle.hero_unit.poise_bonus_until = GameClock.game_seconds + 1.0
		boss.poise = boss.poise_max
		var spear_before := boss.poise
		boss.receive_damage(10.0, battle.hero_unit)
		var spear_poise := spear_before - boss.poise
		almost(spear_poise, base_poise * 1.25, "游龙刺提高长枪削韧", 0.05)
		Run.grants.clear()
		Run.grants["firelance_iron"] = true
		battle.hero_unit.weapon_id = "firelance"
		boss.poise = boss.poise_max
		var gun_before := boss.poise
		boss.receive_damage(10.0, battle.hero_unit)
		var gun_poise := gun_before - boss.poise
		almost(gun_poise, base_poise * 1.25, "铁砂破甲弹提高火铳削韧", 0.05)
		boss.queue_free()
		battle.boss = null
		battle.enemies.erase(boss)
		await get_tree().process_frame

	# 裂甲震荡：敌将破防时震伤周围杂兵，不重复伤 Boss。
	battle.spawn_boss(Content.boss("warlord_feng"))
	await get_tree().process_frame
	var shock_boss: BossUnit = battle.boss
	if shock_boss != null:
		Run.grants.clear()
		Run.grants["break_shock"] = true
		battle.spawn_enemy_at("grunt", shock_boss.global_position + Vector3(0, 0, 1.5), 0.0)
		var neighbor: CombatUnit = battle.enemies[battle.enemies.size() - 1]
		neighbor.max_hp = 500.0
		neighbor.hp = 500.0
		neighbor.move_speed = 0.0
		neighbor.attack_cd = 9999.0
		var neighbor_before := neighbor.hp
		for _i in 20:
			if shock_boss.is_broken():
				break
			battle.apply_damage(battle.hero_unit, shock_boss, 40.0)
		check(shock_boss.is_broken(), "连续削韧使敌将进入破防")
		check(neighbor.hp < neighbor_before, "裂甲震荡震伤破防周围杂兵")
		shock_boss.queue_free()
		battle.boss = null
		battle.enemies.erase(shock_boss)
		for enemy: CombatUnit in battle.enemies.duplicate():
			enemy.queue_free()
		battle.enemies.clear()
		await get_tree().process_frame
	Run.grants.clear()
	Run.hero_bow_tier = 0


func _clear_projectiles() -> void:
	for projectile: Variant in battle.projectiles.duplicate():
		if is_instance_valid(projectile):
			(projectile as Node).queue_free()
	battle.projectiles.clear()


func _test_card_queue() -> void:
	# 3 连抽的队列数包含当前这张；回归 4+3 多送卡问题。
	battle.ended = false
	battle.upgrade_open = false
	battle.hud.hide_upgrade()
	battle._queued_upgrade_picks = 3
	battle._upgrade_offer_index = 0
	var card: Dictionary = Content.upgrade("hunt_mark")
	for i in 3:
		battle._on_upgrade_picked(card)
		battle.upgrade_open = false
		battle.hud.hide_upgrade()
	check(battle._upgrade_offer_index == 2, "3 连抽只补弹 2 次（共 3 张，不再多一张）")
	battle._queued_upgrade_picks = 0


func _test_card_v2_effects() -> void:
	await _clear_battlefield()
	_clear_projectiles()
	GameClock.reset()
	battle.ended = false
	battle.upgrade_open = false
	battle._wall_broken_end = false
	battle._boss_killed_end = false
	battle._timeout_end = false
	battle._scripted_defeat_end = false
	battle._end_resolved = false
	battle._resolution_queued = false
	battle.battle_time = 0.0
	battle.defense.broken = false
	battle.defense.damage_multiplier = 1.0
	battle.hero_unit.revive_full()
	battle.hero_unit.invuln_until = -1.0
	battle.hero_unit.weapon_id = "bow"
	battle.hero_unit.weapon = Content.weapon("bow")
	battle.hero_unit.global_position = Vector3(0, 0, 0)
	battle.hero_unit.aim_dir = Vector3(0, 0, 1)
	Run.grants.clear()
	Run.modifiers.clear()
	Run.taken_upgrades.clear()
	Run.bond_levels.clear()
	Run.taken_upgrades.append({"id": "hunt_mark"})
	check(not battle._card_available(Content.upgrade("hunt_key")), "斩将核心卡未满 2 张时不可抽")
	Run.taken_upgrades.append({"id": "hunt_rally"})
	check(battle._card_available(Content.upgrade("hunt_key")), "斩将 2 张后核心卡进入卡池")

	# 斩将：对精锐 +30%，普通兵不吃。
	Run.grants["damage_vs_elite"] = 0.30
	battle.spawn_enemy_at("raider", Vector3(0, 0, 8), 0.0)
	var raider: CombatUnit = battle.enemies[battle.enemies.size() - 1]
	raider.max_hp = 500.0
	raider.hp = 500.0
	battle.spawn_enemy_at("grunt", Vector3(3, 0, 8), 0.0)
	var grunt: CombatUnit = battle.enemies[battle.enemies.size() - 1]
	grunt.max_hp = 500.0
	grunt.hp = 500.0
	var raider_before := raider.hp
	var grunt_before := grunt.hp
	battle.apply_damage(battle.hero_unit, raider, 10.0)
	battle.apply_damage(battle.hero_unit, grunt, 10.0)
	almost(raider_before - raider.hp, 13.0, "斩将对精锐伤害 +30%", 0.1)
	almost(grunt_before - grunt.hp, 10.0, "斩将不对普通兵加成", 0.1)

	# 拒敌：对减速目标 +24%。
	Run.grants.clear()
	Run.grants["damage_vs_slowed"] = 0.24
	grunt.hp = 500.0
	grunt.apply_slow(0.5, 3.0)
	grunt_before = grunt.hp
	battle.apply_damage(battle.hero_unit, grunt, 10.0)
	almost(grunt_before - grunt.hp, 12.4, "迎头痛击对减速目标 +24%", 0.1)

	# 勇：残血主将伤害 +40%。
	Run.grants.clear()
	Run.grants["val_lastditch"] = 0.40
	Run.grants["val_lastditch_threshold"] = 0.5
	battle.hero_unit.hp = battle.hero_unit.max_hp * 0.4
	grunt.hp = 500.0
	grunt.slow_until = -1.0
	grunt_before = grunt.hp
	battle.apply_damage(battle.hero_unit, grunt, 10.0)
	almost(grunt_before - grunt.hp, 14.0, "背水残血伤害 +40%", 0.1)

	# 城：普通伤害 -16%，攻城槌不受金汤保护。
	Run.grants.clear()
	Run.grants["bas_solid"] = 0.16
	battle.defense.max_hp = 10000.0
	battle.defense.hp = 10000.0
	var wall_before: float = float(battle.defense.hp)
	battle.damage_wall(100.0, grunt)
	almost(wall_before - battle.defense.hp, 84.0, "金汤降低普通攻城伤害 16%", 0.1)
	Run.grants.clear()
	Run.grants["ram_wall_reduction"] = 0.40
	battle.spawn_enemy_at("ram", Vector3(6, 0, 8), 0.0)
	var ram: CombatUnit = battle.enemies[battle.enemies.size() - 1]
	battle.defense.hp = 10000.0
	wall_before = battle.defense.hp
	battle.damage_wall(100.0, ram)
	almost(wall_before - battle.defense.hp, 60.0, "拒槌降低攻城槌伤害 40%", 0.1)

	# 爆：精炼火药提高爆炸伤害。
	Run.grants.clear()
	Run.grants["blast_powder"] = 0.30
	grunt.hp = 500.0
	grunt_before = grunt.hp
	battle.explosion_damage(CombatUnit.Team.ALLY, grunt.global_position, 10.0, 1.0, battle.hero_unit)
	almost(grunt_before - grunt.hp, 13.0, "精炼火药爆炸伤害 +30%", 0.1)

	# 阵：定时救护回复友军。
	Run.grants.clear()
	Run.grants["frm_medic"] = true
	Run.grants["frm_medic_every"] = 6.0
	Run.grants["frm_medic_pct"] = 0.16
	battle._spawn_ally("spear", Vector3(0, 0, -8))
	await get_tree().process_frame
	var ally: CombatUnit = battle.allies[battle.allies.size() - 1]
	ally.hp = ally.max_hp * 0.5
	var ally_before := ally.hp
	battle._tick_card_timers(6.0)
	check(ally.hp > ally_before, "救护定时回复友军生命")

	# 城：滚木礌石定时砸城墙前敌军。
	Run.grants.clear()
	Run.grants["bas_logs"] = true
	Run.grants["bas_logs_every"] = 5.0
	Run.grants["bas_logs_dmg"] = 60.0
	Run.grants["bas_logs_depth"] = 4.0
	battle.spawn_enemy_at("grunt", Vector3(0, 0, FortBuilder.WALL_Z + 2.0), 0.0)
	var wall_enemy: CombatUnit = battle.enemies[battle.enemies.size() - 1]
	wall_enemy.max_hp = 500.0
	wall_enemy.hp = 500.0
	var wall_enemy_before := wall_enemy.hp
	battle._tick_card_timers(5.0)
	check(wall_enemy.hp < wall_enemy_before, "滚木礌石砸伤城墙前敌军")

	# 新卡池三选一能正常构建（含流派标签与羁绊进度）。
	battle.ended = false
	battle.upgrade_open = false
	battle._smoke = false
	GameClock.reset()
	Run.taken_upgrades.clear()
	Run.bond_levels.clear()
	Run.grants.clear()
	battle._offer_upgrade()
	check(battle.upgrade_open, "新卡池可打开三选一")
	check(battle.hud != null and battle.hud.card_box.get_child_count() == 3, "三选一显示三张新卡")
	battle.hud.hide_upgrade()
	battle.upgrade_open = false
	GameClock.set_modal_pause(false)

	for enemy: CombatUnit in battle.enemies.duplicate():
		enemy.queue_free()
	battle.enemies.clear()
	for ally_unit: CombatUnit in battle.allies.duplicate():
		ally_unit.queue_free()
	battle.allies.clear()
	await get_tree().process_frame
	Run.grants.clear()
	Run.modifiers.clear()
	Run.taken_upgrades.clear()
	Run.bond_levels.clear()
	GameClock.reset()
	battle.ended = true
	battle._end_resolved = true
	battle._resolution_queued = false


func _test_team_buff_separation() -> void:
	await _clear_battlefield()
	_clear_projectiles()
	GameClock.reset()
	battle.ended = false
	battle.upgrade_open = false
	battle._wall_broken_end = false
	battle._boss_killed_end = false
	battle._timeout_end = false
	battle._scripted_defeat_end = false
	battle._end_resolved = false
	battle._resolution_queued = false
	battle.battle_time = 0.0
	battle.defense.broken = false
	battle.defense.damage_multiplier = 1.0
	battle.hero_unit.revive_full()
	battle.hero_unit.invuln_until = -1.0
	battle.hero_unit.weapon_id = "bow"
	battle.hero_unit.weapon = Content.weapon("bow")
	battle.hero_unit.global_position = Vector3(0, 0, 0)
	Run.grants.clear()
	Run.modifiers.clear()

	# 精炼火药只加强我方爆炸。
	Run.grants["blast_powder"] = 0.30
	battle.spawn_enemy_at("grunt", Vector3(0, 0, 6), 0.0)
	var enemy: CombatUnit = battle.enemies[battle.enemies.size() - 1]
	enemy.max_hp = 500.0
	enemy.hp = 500.0
	var enemy_before := enemy.hp
	battle.explosion_damage(CombatUnit.Team.ALLY, enemy.global_position, 10.0, 1.0, battle.hero_unit)
	almost(enemy_before - enemy.hp, 13.0, "精炼火药加强我方爆炸", 0.1)
	battle._spawn_ally("spear", Vector3(3, 0, -8))
	await get_tree().process_frame
	var ally: CombatUnit = battle.allies[battle.allies.size() - 1]
	ally.max_hp = 500.0
	ally.hp = 500.0
	var ally_before := ally.hp
	battle.explosion_damage(CombatUnit.Team.ENEMY, ally.global_position, 10.0, 1.0, null)
	almost(ally_before - ally.hp, 10.0, "敌方爆炸不吃玩家精炼火药", 0.1)

	# 减速强度/持续时间羁绊只作用于敌方。
	Run.grants.clear()
	Run.modifiers["slow_strength"] = 0.20
	Run.modifiers["slow_duration"] = 1.0
	enemy.slow_until = -1.0
	enemy.slow_factor = 1.0
	enemy.apply_slow(0.6, 2.0)
	almost(enemy.slow_factor, 0.4, "拒敌羁绊加强我方对敌减速", 0.01)
	check(enemy.slow_until - GameClock.game_seconds >= 2.9, "拒敌羁绊延长对敌减速")
	ally.slow_until = -1.0
	ally.slow_factor = 1.0
	ally.apply_slow(0.6, 2.0)
	almost(ally.slow_factor, 0.6, "敌方减速我方不吃拒敌羁绊", 0.01)

	# 弹射飞矢只给我方弹体。
	Run.grants.clear()
	Run.grants["bounce_shot"] = true
	var enemy_shot: Projectile = battle.spawn_projectile(enemy, ally, 10.0, 0.0, 30.0, Color.WHITE)
	check(enemy_shot != null and enemy_shot.bounces_left == 0, "敌方弹体不触发弹射飞矢")
	var player_shot: Projectile = battle.spawn_projectile(battle.hero_unit, enemy, 10.0, 0.0, 30.0, Color.WHITE)
	check(player_shot != null and player_shot.bounces_left == 1, "我方弹体触发弹射飞矢")
	_clear_projectiles()

	# 天火焚城只引爆敌方身上的灼烧，不引爆我方友军。
	Run.grants.clear()
	Run.grants["skyfire"] = true
	ally.burn_stacks = 0
	ally.burn_until = -1.0
	for _i in 5:
		ally.apply_burn(3.0, 4.0)
	check(ally.alive and ally.burn_stacks == 5, "敌方灼烧我方不触发天火焚城")

	for unit: CombatUnit in battle.enemies.duplicate():
		unit.queue_free()
	battle.enemies.clear()
	for ally_unit: CombatUnit in battle.allies.duplicate():
		ally_unit.queue_free()
	battle.allies.clear()
	await get_tree().process_frame
	Run.grants.clear()
	Run.modifiers.clear()
	GameClock.reset()


func _test_hero_death() -> void:
	await _clear_battlefield()
	battle.hero_unit.revive_full()
	battle.hero_unit.invuln_until = -1.0
	var before: int = battle.hero_deaths
	battle.apply_damage(null, battle.hero_unit, 99999.0)
	await get_tree().process_frame
	battle.apply_damage(null, battle.hero_unit, 1.0)
	await get_tree().process_frame
	check(battle.hero_deaths == before + 1, "一次倒地只计一次")
	battle.hero_unit.revive_full()
	battle.hero_unit.invuln_until = -1.0
	battle.apply_damage(null, battle.hero_unit, 99999.0)
	await get_tree().process_frame
	check(battle.hero_deaths == before + 2, "复活后再次倒地正常计数")


func _test_combat_feel() -> void:
	await _clear_battlefield()
	_clear_projectiles()
	GameClock.reset()
	battle.ended = false
	battle.upgrade_open = false
	battle.hero_unit.revive_full()
	battle.hero_unit.invuln_until = -1.0
	battle.hero_unit.pending_melee.clear()
	battle.hero_unit.knockback_velocity = Vector3.ZERO
	battle.hero_unit.auto_mode = false
	battle.hero_unit.weapon_id = "sword"
	battle.hero_unit.weapon = Content.weapon("sword")
	battle.hero_unit.refresh_modifiers()
	battle.hero_unit.global_position = Vector3(0, 0, 0)
	battle.hero_unit._mouse_seen = true
	battle.hero_unit._aim_gate_until_ms = Time.get_ticks_msec() + 10000
	battle.hero_unit.rotation.y = PI
	battle.hero_unit.aim_dir = Vector3(0, 0, -1)
	battle.hero_unit.combo_count = 0
	battle.hero_unit.attack_cd = 0.0

	# 1. 右键与 Shift 都可以闪避；格挡保留 Q/LB。
	var has_right_dash := false
	for ev: InputEvent in InputMap.action_get_events("dash"):
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
			has_right_dash = true
			break
	check(has_right_dash, "右键已绑定闪避 dash")
	var has_right_block := false
	for ev: InputEvent in InputMap.action_get_events("block"):
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
			has_right_block = true
			break
	check(not has_right_block, "右键不再和格挡绑定")

	# 2. 近战挥砍在 0.12s 生效帧实时采样：起手背对敌人，生效前鼠标转向敌军仍能命中并产生微击退。
	battle.spawn_enemy_at("grunt", Vector3(0, 0, 2.0), 0.0)
	var foe: CombatUnit = battle.enemies[battle.enemies.size() - 1]
	foe.max_hp = 500.0
	foe.hp = 500.0
	foe.move_speed = 0.0
	foe.attack_cd = 9999.0
	var hp_before := foe.hp
	battle.hero_unit.attack_if_ready()
	battle.hero_unit.aim_dir = Vector3(0, 0, 1)
	battle.hero_unit.rotation.y = 0.0
	await get_tree().create_timer(0.18).timeout
	check(foe.hp < hp_before, "近战生效帧实时采样命中转向后的敌军")
	check(foe.knockback_velocity.z > 0.05, "英雄近战命中产生向外微击退")

	# 3. 闪避设置 dash_until，且不报错。
	battle.hero_unit.dash_cd_until = -1.0
	battle.hero_unit.try_dash()
	check(battle.hero_unit.dash_until > GameClock.game_seconds, "闪避激活瞬时冲刺窗口")

	# 4. VoxelModel.clear_attack_lock() 解除攻击动作锁定。
	if battle.hero_unit.model_instance != null:
		battle.hero_unit.model_instance.lock_until = GameClock.game_seconds + 5.0
		battle.hero_unit.model_instance.locked_state = "attack_1"
		battle.hero_unit.model_instance.clear_attack_lock()
		check(battle.hero_unit.model_instance.lock_until < 0.0, "移动取消后摇清除攻击锁定")

	# 5. 盾刀举盾：右键动作生效时显示身前护盾。
	battle.hero_unit.weapon_id = "sword"
	battle.hero_unit.weapon = Content.weapon("sword")
	battle.hero_unit.refresh_modifiers()
	battle.hero_unit.attack_cd = 0.0
	Input.action_press("block")
	battle.hero_unit.think(0.016)
	check(battle.hero_unit.blocking and battle.hero_unit.block_indicator.visible, "举盾时显示身前护盾")
	Input.action_release("block")
	battle.hero_unit.think(0.016)
	check(not battle.hero_unit.block_indicator.visible, "松开举盾隐藏护盾")

	# 6. 弓满蓄：高音提示 + 准星脉冲放大。
	battle.hero_unit.weapon_id = "bow"
	battle.hero_unit.weapon = Content.weapon("bow")
	battle.hero_unit.refresh_modifiers()
	battle.hero_unit.bow_charging = true
	battle.hero_unit.bow_charge_start = GameClock.game_seconds - 2.05
	battle.hero_unit._bow_full_cued = false
	battle.hero_unit._update_aim_indicator()
	var reticle_scale: float = battle.hero_unit.aim_reticle.scale.x
	check(battle.hero_unit._bow_full_cued, "弓满蓄触发提示")
	check(reticle_scale > 1.4, "满蓄准星放大")
	battle.hero_unit.bow_charging = false

	# 7. 英雄模式镜头朝瞄准方向前瞻。
	battle.hero_unit.weapon_id = "sword"
	battle.hero_unit.weapon = Content.weapon("sword")
	battle.hero_unit.refresh_modifiers()
	battle.hero_unit.auto_mode = false
	battle.hero_unit.aim_dir = Vector3(1, 0, 0)
	battle._look_point = battle.hero_unit.global_position + Vector3(0, 2, 3.5)
	for i in 14:
		battle._update_camera(0.12)
	var look_dx: float = battle._look_point.x - battle.hero_unit.global_position.x
	check(look_dx > 1.8, "镜头朝瞄准方向前瞻约 2.2 m")

	# 8. 命中顿帧：40 ms 内游戏时间压到 8%，随后恢复。
	GameClock.reset()
	GameClock.hitstop(0.04)
	var stop_scale := GameClock.time_scale()
	check(stop_scale < 0.1, "命中顿帧把游戏时间压到 8%")
	await get_tree().create_timer(0.12).timeout
	var restore_scale := GameClock.time_scale()
	check(restore_scale > 0.9, "顿帧 40 ms 后恢复")

	# 9. 普攻前踏冲量。
	battle.hero_unit.attack_cd = 0.0
	battle.hero_unit.dash_until = -1.0
	battle.hero_unit.knockback_velocity = Vector3.ZERO
	battle.hero_unit.aim_dir = Vector3(0, 0, 1)
	battle.hero_unit.rotation.y = 0.0
	battle.hero_unit.attack_if_ready()
	var lunge_speed: float = battle.hero_unit.knockback_velocity.length()
	check(lunge_speed > 1.5, "普攻带前踏冲量")

	# 10. 战斗音效随机微音高。
	AudioManager._last_played_ms.clear()
	AudioManager.play_sfx("attack_swing", -30.0)
	var played_index := (AudioManager._next_player - 1 + AudioManager.sfx_players.size()) % AudioManager.sfx_players.size()
	var played := AudioManager.sfx_players[played_index]
	var pitch_ok := played.pitch_scale >= 0.93 and played.pitch_scale <= 1.07
	check(pitch_ok, "战斗音效随机微音高")
	print("[手感] 护盾=%.2f 满蓄=%.2f 镜头前瞻=%.2f 顿帧=%.2f 前踏=%.2f 音高=%.2f" % [
		1.0 if battle.hero_unit.block_indicator != null else 0.0,
		reticle_scale, look_dx, stop_scale, lunge_speed, played.pitch_scale,
	])

	for unit: CombatUnit in battle.enemies.duplicate():
		unit.queue_free()
	battle.enemies.clear()
	await get_tree().process_frame
