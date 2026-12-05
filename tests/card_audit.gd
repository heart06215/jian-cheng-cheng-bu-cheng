extends Node
## 卡牌机制审计：逐张应用 83 张卡，检查字段、流派标签、羁绊、互斥/前置/武器/塔限制与运行时错误。
## 运行：godot --headless --path . res://tests/card_audit.tscn

var passed: int = 0
var failed: int = 0
var battle: Node3D


func _ready() -> void:
	Meta.qa_mode = true
	Meta.cheat_mode = false
	Run.start(Content.chapter("ch01"), 90210)
	Economy.setup(Run.chapter, 0.0, 0.0)
	battle = load("res://scenes/battle/battle.tscn").instantiate()
	add_child(battle)
	await get_tree().process_frame
	battle.waves_enabled = false
	battle.boss_director.spawned = true
	battle.set_process(false)
	print("[卡牌] 开始 content")
	_audit_content()
	print("[卡牌] 开始 availability")
	await _audit_availability()
	print("[卡牌] 开始 bonds")
	_audit_bonds()
	print("[卡牌] 开始 apply_all")
	_audit_apply_all()
	_test_reroll()
	_test_blast()
	_test_hunt()
	_test_revival_damage()
	_test_tower_volleys()
	_test_fire_and_arsenal_timers()
	_test_tower_sacrifice()
	_test_projectile_effects()
	_test_evolution_effects()
	battle.free()
	await get_tree().process_frame
	AudioManager.stop_all()
	await get_tree().create_timer(0.2).timeout
	AudioManager.shutdown()
	CombatUnit.clear_material_cache()
	await get_tree().create_timer(0.15).timeout
	print("卡牌审计：%d 通过，%d 失败" % [passed, failed])
	get_tree().quit(0 if failed == 0 else 1)


func _check(condition: bool, message: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		print("  [失败] " + message)


func _cards() -> Array:
	return Content.list_of("upgrades")


func _audit_content() -> void:
	var cards := _cards()
	_check(cards.size() == 83, "卡池 83 张（实际 %d）" % cards.size())
	var ids: Dictionary = {}
	var tag_counts: Dictionary = {}
	for entry: Variant in cards:
		if not (entry is Dictionary):
			_check(false, "卡牌不是字典")
			continue
		var card := entry as Dictionary
		var id := String(card.get("id", ""))
		_check(id != "" and not ids.has(id), "卡牌 id 唯一：" + id)
		ids[id] = true
		_check(String(card.get("name", "")) != "", id + " 有卡名")
		_check(String(card.get("desc", "")) != "", id + " 有描述")
		_check(int(card.get("max_level", 1)) == 1, id + " 当前版本为单级卡")
		var tags: Array = card.get("tags", [])
		_check(not tags.is_empty(), id + " 至少一个流派标签")
		for tag: Variant in tags:
			var tag_id := String(tag)
			_check(tag_id in ["hunt", "control", "formation", "arsenal", "valor", "bastion", "blast"], id + " 标签合法：" + tag_id)
			tag_counts[tag_id] = int(tag_counts.get(tag_id, 0)) + 1
		var payoff := not (card.get("effects", {}) as Dictionary).is_empty() \
			or not (card.get("grants", {}) as Dictionary).is_empty() \
			or not (card.get("support", "") as String).is_empty() \
			or not (card.get("special", {}) as Dictionary).is_empty()
		_check(payoff, id + " 有实际机制（不是纯数值/空卡）")
	for tag: String in ["hunt", "control", "formation", "arsenal", "valor", "bastion", "blast"]:
		_check(int(tag_counts.get(tag, 0)) >= 4, "流派 %s 至少有 4 张卡可升满羁绊" % tag)
	print("[卡牌] 标签分布：%s" % str(tag_counts))


func _audit_availability() -> void:
	var cards := _cards()
	var weapons := ["sword", "spear", "bow", "firelance", "miaodao"]
	for entry: Variant in cards:
		if not (entry is Dictionary):
			continue
		var card := entry as Dictionary
		var id := String(card.get("id", ""))
		if card.has("requires_weapon"):
			var required := String(card["requires_weapon"])
			for weapon: String in weapons:
				Run.hero_weapon = weapon
				var available: bool = battle._card_available(card)
				if weapon == required:
					# 仍可能被 tags/requires_card/exclusive 阻挡；这里只保证不误杀。
					pass
				else:
					_check(not available, "%s 不应在 %s 下出现" % [id, weapon])
		if card.has("requires_tower"):
			var tower_id := String(card["requires_tower"])
			var tower: TowerSlot = battle.towers[0]
			var saved := String(tower.type_id)
			tower.type_id = ""
			_check(not battle._card_available(card), "%s 无对应塔型时不可抽" % id)
			tower.type_id = tower_id
			var saved_taken: Array = Run.taken_upgrades.duplicate(true)
			if card.has("requires_card"):
				Run.taken_upgrades.append({"id": String(card["requires_card"])})
			_check(battle._card_available(card), "%s 在对应塔型下可抽" % id)
			Run.taken_upgrades = saved_taken
			tower.type_id = saved
	# 每把武器都应有可用的战斗卡与战前卡
	for weapon: String in weapons:
		Run.hero_weapon = weapon
		var pool := Content.prep_combat_cards(weapon, String(Content.weapon(weapon).get("type", "melee")) == "ranged")
		_check(pool.size() >= 3, "%s 战前议事至少 3 张可选" % weapon)
	Run.hero_weapon = "sword"


func _audit_bonds() -> void:
	var by_tag: Dictionary = {}
	for entry: Variant in _cards():
		if entry is Dictionary:
			for tag: Variant in (entry as Dictionary).get("tags", []):
				var tag_key := String(tag)
				if not by_tag.has(tag_key):
					by_tag[tag_key] = []
				by_tag[tag_key].append(String((entry as Dictionary).get("id", "")))
	for tag: String in ["hunt", "control", "formation", "arsenal", "valor", "bastion", "blast"]:
		var picks: Array = by_tag.get(tag, [])
		_check(picks.size() >= 4, "羁绊 %s 有足够卡牌" % tag)
		if picks.size() < 4:
			continue
		Run.taken_upgrades.clear()
		Run.bond_levels.clear()
		for i in 4:
			Run.taken_upgrades.append({"id": picks[i]})
			Run.refresh_bonds()
		_check(Run.bond_level(tag) == 4, "%s 四张不同卡升到 4 级羁绊" % tag)
	# 同一张卡重复不应重复计数
	Run.taken_upgrades.clear()
	Run.bond_levels.clear()
	Run.taken_upgrades.append({"id": "hunt_mark"})
	Run.taken_upgrades.append({"id": "hunt_mark"})
	Run.refresh_bonds()
	_check(int(Run.card_tag_counts().get("hunt", 0)) == 1, "同一张卡重复不重复计流派")
	Run.taken_upgrades.clear()
	Run.bond_levels.clear()


func _audit_apply_all() -> void:
	for entry: Variant in _cards():
		if not (entry is Dictionary):
			continue
		var card := entry as Dictionary
		Run.taken_upgrades.clear()
		Run.grants.clear()
		Run.modifiers.clear()
		Run.support_abilities.clear()
		Run.bond_levels.clear()
		Run.hero_bow_tier = 0
		Run.tower_bow_tier = 0
		Run.hero_weapon = String(card.get("requires_weapon", "sword"))
		if card.has("requires_tower"):
			battle.towers[0].type_id = String(card["requires_tower"])
		battle.apply_upgrade(card)
		var changed := not Run.grants.is_empty() or not Run.modifiers.is_empty() \
			or not Run.support_abilities.is_empty() or Run.hero_bow_tier > 0 \
			or Run.tower_bow_tier > 0
		_check(changed, String(card.get("id", "")) + " 至少改变一项局内状态")
		_check(Run.taken_upgrades.size() == 1, String(card.get("id", "")) + " 应用后进入已习战法")
	# 进化共鸣：满足卡牌组合后应获得进化 grant
	for entry: Variant in Content.list_of("evolutions"):
		if not (entry is Dictionary):
			continue
		var evo := entry as Dictionary
		Run.grants.clear()
		Run.taken_upgrades.clear()
		for req: Variant in evo.get("requires", []):
			Run.taken_upgrades.append({"id": String(req)})
			if Run.taken_upgrades.size() < (evo.get("requires", []) as Array).size():
				battle._check_evolutions()
				_check(not Run.grants.has(String(evo["id"])), "进化 %s 在条件不足时不会触发" % String(evo["id"]))
		battle._check_evolutions()
		_check(Run.grants.has(String(evo.get("id", ""))), "进化 %s 满足条件后生效" % String(evo.get("id", "")))
		var history_count := Run.taken_upgrades.size()
		battle._check_evolutions()
		_check(Run.taken_upgrades.size() == history_count, "进化 %s 只记入已习战法一次" % String(evo["id"]))
	_reset_cards()


func _reset_cards() -> void:
	Run.taken_upgrades.clear()
	Run.grants.clear()
	Run.modifiers.clear()
	Run.temp_mods.clear()
	Run.support_abilities.clear()
	Run.bond_levels.clear()
	Run.hero_bow_tier = 0
	Run.tower_bow_tier = 0
	Run.hero_weapon = "sword"
	battle._refresh_from_modifiers()


func _test_reroll() -> void:
	var cost := int(Content.balance_value("battle.reroll_cost", {"gold": 40}).get("gold", 40))
	Economy.stock["gold"] = cost * 3
	battle._offer_upgrade()
	var first: Array = battle._offered_upgrade_ids.duplicate()
	_check(first.size() == 3 and GameClock.is_modal_paused(), "三选一卡牌弹窗暂停战斗")
	battle._reroll_upgrade()
	var second: Array = battle._offered_upgrade_ids.duplicate()
	_check(second.size() == 3 and not second.any(func(id: String) -> bool: return first.has(id)), "卡池充足时付费换出全新三张")
	_check(int(Economy.stock["gold"]) == cost * 2, "换牌只扣一次报价金额")
	for card: Dictionary in _cards():
		if not second.has(String(card["id"])):
			Run.taken_upgrades.append({"id": String(card["id"])})
	battle._reroll_upgrade()
	_check(int(Economy.stock["gold"]) == cost * 2 and battle._offered_upgrade_ids == second, "无备选牌时不扣钱并保留现有选项")
	_check(GameClock.is_modal_paused(), "无备选牌时仍可从当前弹窗继续")
	battle._on_upgrade_picked(Content.upgrade(String(second[0])))
	_check(not GameClock.is_modal_paused() and not battle.upgrade_open, "选完卡恢复战斗")
	_reset_cards()


func _spawn_target(id: String, point: Vector3, health: float) -> CombatUnit:
	battle.spawn_enemy_at(id, point, 0.0)
	var unit: CombatUnit = battle.enemies.back()
	unit.max_hp = health
	unit.hp = health
	return unit


func _test_blast() -> void:
	var point := Vector3(0, 0, 18)
	var center := _spawn_target("grunt", point, 100.0)
	var neighbor := _spawn_target("grunt", point + Vector3(2.5, 0, 0), 100.0)
	var edge := _spawn_target("grunt", point + Vector3(5, 0, 0), 100.0)
	Run.grants["blast_powder"] = 0.3
	Run.grants["blast_key"] = true
	Run.modifiers["blast_radius"] = 0.2
	Run.modifiers["blast_damage"] = 0.2
	battle.aoe_damage(CombatUnit.Team.ALLY, point, 10.0, 2.3, battle)
	_check(is_equal_approx(center.hp, 90.0) and is_equal_approx(neighbor.hp, 100.0), "普通范围伤害不吃爆破伤害或半径")
	center.hp = 1.0
	battle.aoe_damage(CombatUnit.Team.ALLY, point, 10.0, 1.0, battle)
	_check(not center.alive and is_equal_approx(neighbor.hp, 100.0), "普通范围攻击击杀不触发连环炮")
	var first := _spawn_target("grunt", point, 1.0)
	battle.explosion_damage(CombatUnit.Team.ALLY, point, 20.0, 1.0, battle)
	_check(not first.alive and is_equal_approx(neighbor.hp, 70.0), "连环炮复制加成后的爆炸伤害，不重复乘加成")
	neighbor.hp = 1.0
	_spawn_target("grunt", point, 1.0)
	battle.explosion_damage(CombatUnit.Team.ALLY, point, 20.0, 1.0, battle)
	_check(not neighbor.alive and is_equal_approx(edge.hp, 100.0), "连环炮的二次爆炸击杀不会继续连锁")
	battle.enemies.erase(edge)
	edge.queue_free()
	_reset_cards()


func _test_hunt() -> void:
	battle.apply_upgrade(Content.upgrade("hunt_ram"))
	battle.apply_upgrade(Content.upgrade("opportunist"))
	var elite := _spawn_target("raider", Vector3(0, 0, 18), 100.0)
	var grunt := _spawn_target("grunt", Vector3(0, 0, 20), 100.0)
	_check(not Run.grants.has("damage_vs_elite"), "未持有擒贼擒王")
	_check(is_equal_approx(battle.apply_damage(battle, elite, 10.0, true), 12.0), "两张斩将卡使精锐承伤增加 20%")
	_check(is_equal_approx(battle.apply_damage(battle, grunt, 10.0, true), 10.0), "普通敌兵不受斩将羁绊影响")
	var boss_cfg := Content.boss(String(Run.chapter["boss_id"]))
	battle.spawn_boss(boss_cfg)
	var active_boss: BossUnit = battle.boss
	var base_hp := active_boss.max_hp
	active_boss.hp = base_hp * 0.5
	battle.apply_upgrade(Content.upgrade("hunt_spoils"))
	_check(is_equal_approx(active_boss.max_hp, base_hp * 0.8) and is_equal_approx(active_boss.hp_ratio(), 0.5), "三张斩将卡即时减已登场主将上限，保留当前血量比例")
	battle.apply_upgrade(Content.upgrade("val_harvest"))
	_check(is_equal_approx(active_boss.max_hp, base_hp * 0.8), "再选其他卡时不会重复降低主将血量")
	battle.enemies.erase(active_boss)
	active_boss.queue_free()
	battle.boss = null
	battle.spawn_boss(boss_cfg)
	_check(is_equal_approx(float(battle.boss.max_hp), base_hp * 0.8), "先凑羁绊的主将以降低后的血量登场")
	battle.enemies.erase(battle.boss)
	battle.boss.queue_free()
	battle.boss = null
	for target: CombatUnit in [elite, grunt]:
		battle.enemies.erase(target)
		target.queue_free()
	_reset_cards()


func _test_revival_damage() -> void:
	battle.apply_upgrade(Content.upgrade("frm_rise"))
	battle._spawn_ally("spear", Vector3(0, 0, 12))
	var revived: AllyUnit = battle.allies.back()
	battle._spawn_ally("spear", Vector3(0, 0, 12))
	var other: AllyUnit = battle.allies.back()
	Run.add_temp_modifier("ally_damage", 0.4, 12.0)
	battle._refresh_from_modifiers()
	revived.die()
	_check(is_equal_approx(revived.revive_timer, 8.0), "收拢残兵让友军首死 8 秒复活")
	Run.add_modifier("ally_hp", 0.2)
	battle._refresh_from_modifiers()
	revived.revive_full()
	_check(is_equal_approx(revived.hp, revived.base_hp * 1.2), "倒地期间选到的生命强化在复活时到账")
	_check(is_equal_approx(Run.modifier("ally_damage"), 0.4), "个人复活增伤不会覆盖已有全军增伤")
	_check(is_equal_approx(other.attack_damage_multiplier(), 1.0), "未阵亡友军不获得个人复活增伤")
	var target := _spawn_target("grunt", revived.global_position + Vector3(0, 0, 1), 100.0)
	revived.target = target
	revived.attack_cd = 0.0
	revived.attack_if_ready()
	_check(not revived.pending_melee.is_empty() and is_equal_approx(float(revived.pending_melee[0]["damage"]), other.attack_damage * 1.15), "复活者实际近战伤害提高 15%")
	var previous_time := GameClock.game_seconds
	GameClock.game_seconds += 4.0
	_check(is_equal_approx(revived.attack_damage_multiplier(), 1.0), "个人复活增伤到期")
	GameClock.game_seconds = previous_time
	battle.enemies.erase(target)
	target.queue_free()
	_reset_cards()


func _test_tower_volleys() -> void:
	var tower: TowerSlot = battle.towers[0]
	tower.setup(battle, 0, "bow_tower")
	var target := _spawn_target("grunt", tower.global_position + Vector3(0, 0, 8), 100.0)
	var hero: HeroUnit = battle.hero_unit
	var skill := {"origin": hero.position, "effect_point": hero.position}
	battle.apply_upgrade(Content.upgrade("ars_volley"))
	tower.cooldown = 2.0
	var shot_count: int = battle.projectiles.size()
	hero._resolve_skill_hit(skill)
	_check(is_zero_approx(tower.cooldown) and battle.projectiles.size() == shot_count, "齐射只清防御塔攻击冷却")
	_reset_cards()
	battle.apply_upgrade(Content.upgrade("tower_volley"))
	tower.cooldown = 2.0
	hero._resolve_skill_hit(skill)
	_check(is_equal_approx(tower.cooldown, 2.0) and battle.projectiles.size() == shot_count + 1, "狼烟烽燧额外射出弹体并保留原冷却")
	battle.apply_upgrade(Content.upgrade("ars_volley"))
	hero._resolve_skill_hit(skill)
	_check(is_zero_approx(tower.cooldown) and battle.projectiles.size() == shot_count + 2, "两张塔卡同时生效，额外齐射一次并清冷却")
	battle.enemies.erase(target)
	target.queue_free()
	_reset_cards()


func _test_fire_and_arsenal_timers() -> void:
	var tower: TowerSlot = battle.towers[0]
	var hero: HeroUnit = battle.hero_unit
	var target := _spawn_target("grunt", tower.global_position + Vector3(0, 0, 8), 100.0)
	target.apply_burn(3.0, 4.0)
	battle.apply_upgrade(Content.upgrade("burn_wind"))
	hero.weapon_id = "firelance"
	hero.weapon = Content.weapon("firelance")
	hero.refresh_modifiers()
	hero.attack_cd = 0.0
	hero.attack_if_ready()
	_check(is_equal_approx(hero.attack_cd, hero.attack_interval / 1.03), "顺风火攻缩短火铳实际射击间隔")
	hero._tick_pending_attacks(0.2)
	tower.force_fire()
	_check(is_equal_approx(tower.cooldown, float(tower.cfg["interval"]) / 1.03), "顺风火攻缩短防御塔实际射击间隔")
	hero.weapon_id = "sword"
	hero.weapon = Content.weapon("sword")
	_reset_cards()

	battle._spawn_ally("archer", Vector3(0, 0, -12))
	var archer: AllyUnit = battle.allies.back()
	var base_damage := tower.damage_value()
	Run.add_temp_modifier("tower_damage", 0.4, 12.0)
	battle.apply_upgrade(Content.upgrade("ars_key"))
	tower.cooldown = 2.0
	archer.attack_cd = 2.0
	battle._tick_card_timers(0.1)
	_check(is_zero_approx(tower.cooldown) and is_zero_approx(archer.attack_cd), "万箭齐发清除塔与远程友军的冷却")
	_check(is_equal_approx(tower.damage_value(), base_damage * 2.4) and is_equal_approx(archer.attack_damage, archer.base_damage * 2.0), "万箭齐发期间 +100% 伤害，与迎敌同时生效")
	var previous_time := GameClock.game_seconds
	GameClock.game_seconds += 1.0
	if Run.tick_temp_mods(GameClock.game_seconds):
		battle._refresh_from_modifiers()
	_check(is_equal_approx(tower.damage_value(), base_damage * 1.4) and is_equal_approx(archer.attack_damage, archer.base_damage), "万箭齐发在一秒后结束，迎敌的塔伤仍在")
	GameClock.game_seconds = previous_time
	battle.enemies.erase(target)
	target.queue_free()
	_reset_cards()


func _test_tower_sacrifice() -> void:
	var tower: TowerSlot = battle.towers[0]
	var hero: HeroUnit = battle.hero_unit
	var ally: AllyUnit = battle.allies.back()
	var normal_interval := hero.attack_interval
	var target := _spawn_target("grunt", hero.global_position + Vector3(0, 0, 1), 1000.0)
	battle.apply_upgrade(Content.upgrade("tower_sacrifice"))
	hero.rotation.y = 0.0
	hero.combo_count = 0
	hero.attack_cd = 0.0
	hero.attack_if_ready()
	hero._resolve_melee_entry(hero.pending_melee.pop_back())
	_check(is_equal_approx(target.max_hp - target.hp, hero.attack_damage * 1.45), "破釜沉舟的主将近战伤害只乘一次 1.45")
	_check(is_equal_approx(battle.apply_damage(ally, target, 10.0, true), 14.5), "破釜沉舟为友军提供 45% 伤害")
	_check(is_equal_approx(hero.attack_interval, normal_interval / 1.25) and is_equal_approx(ally.attack_speed_mult, 1.25), "破釜沉舟为主将与友军提供 25% 攻速")
	var shot_count: int = battle.projectiles.size()
	tower.force_fire()
	_check(battle.projectiles.size() == shot_count, "破釜沉舟使防御塔停火")
	_check(not battle._card_available(Content.upgrade("ars_range")) and not battle._card_available(Content.upgrade("tower_pierce_1")), "弃守后不会抽到只影响塔火力的卡")
	battle.enemies.erase(target)
	target.queue_free()
	_reset_cards()


func _test_projectile_effects() -> void:
	var hero: HeroUnit = battle.hero_unit
	var initial := Vector3(1, 0, 18)
	var hit := _spawn_target("grunt", initial, 100.0)
	var neighbor := _spawn_target("grunt", initial + Vector3(1.5, 0, 0), 100.0)
	var next_hit := _spawn_target("grunt", initial + Vector3(0, 0, 5), 100.0)
	hit.slow_factor = 0.2
	hit.slow_until = GameClock.game_seconds - 0.1
	battle.apply_upgrade(Content.upgrade("ctl_trip"))
	var shot: Projectile = battle.spawn_projectile_ray(
		hero, initial + Vector3(0, 0.9, -2), Vector3.BACK, 20.0, 50.0, 12.0,
		0.3, 2, 0.0, Color.WHITE, 1.0, [1.0, 0.65], false, {"ctl_trip": true}, 2.2, 0.5
	)
	GameClock.hitstop_until_ms = 0
	shot._physics_process(0.06)
	_check(is_equal_approx(neighbor.hp, 90.0), "爆裂弹穿透时首个命中触发爆炸")
	_check(is_equal_approx(hit.slow_factor, 0.44), "远程触发绊马索，过期的减速不会改变新强度")
	GameClock.hitstop_until_ms = 0
	shot._physics_process(0.12)
	_check(is_equal_approx(next_hit.hp, 87.0) and is_equal_approx(neighbor.hp, 90.0), "爆裂弹仍能穿透，单发只爆一次")
	for target: CombatUnit in [hit, neighbor, next_hit]:
		battle.enemies.erase(target)
		target.queue_free()
	_reset_cards()


func _test_evolution_effects() -> void:
	var hero: HeroUnit = battle.hero_unit
	Run.hero_weapon = "firelance"
	hero.weapon_id = "firelance"
	hero.weapon = Content.weapon("firelance")
	battle.apply_upgrade(Content.upgrade("gunner_scatter"))
	battle.apply_upgrade(Content.upgrade("firelance_blast"))
	var start: int = battle.projectiles.size()
	hero.attack_cd = 0.0
	hero.attack_if_ready()
	hero._tick_pending_attacks(0.2)
	_check(battle.projectiles.size() == start + 3, "雷火齐鸣保留散铳的三道弹丸")
	for i in range(start, battle.projectiles.size()):
		var shot: Projectile = battle.projectiles[i]
		_check(shot.explosive_radius > 0.0 and shot.has_node("ThunderVolleyGlow"), "雷火齐鸣的每道弹丸都有爆裂火光")
	_reset_cards()
	hero.weapon_id = "sword"
	hero.weapon = Content.weapon("sword")
	battle.apply_upgrade(Content.upgrade("combat_lifesteal"))
	battle.apply_upgrade(Content.upgrade("combat_whirlwind"))
	var target := _spawn_target("grunt", hero.global_position + Vector3(0, 0, 1), 1000.0)
	hero.rotation.y = 0.0
	hero.hp = hero.max_hp * 0.25
	hero.combo_count = 0
	for i in 3:
		hero.attack_cd = 0.0
		hero.attack_if_ready()
		var before := hero.hp
		var target_before := target.hp
		hero._resolve_melee_entry(hero.pending_melee.pop_back())
		var expected := 0.25 if i == 2 else 0.08
		_check(target.hp < target_before and is_equal_approx(hero.hp - before, (target_before - target.hp) * expected), "旋风血斩只有旋风一击吸血 25%，其余维持 8%")
