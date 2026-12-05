extends Node
## 无尽模式专项：配置、无限敌潮、Boss 循环、城破才结束、功勋封顶。
## godot --headless --path . --quit-after 2400 res://tests/endless_rules.tscn

var battle: Node3D
var passed: int = 0
var failed: int = 0


func _ready() -> void:
	Engine.time_scale = 1.0
	Meta.qa_mode = true
	Meta.cheat_mode = false
	var endless: Dictionary = Content.endless()
	check(not endless.is_empty(), "无尽模式配置存在")
	Run.start(endless, 4242)
	check(Run.is_endless(), "Run 进入无尽模式")
	check(float(endless.get("battle_seconds", 1.0)) == 0.0, "无尽模式没有固定时长")
	check(bool(endless.get("boss_kill_no_end", false)), "无尽模式击杀 Boss 不结束")
	Economy.setup(endless, 0.0, 0.0)
	Economy.stock = {"food": 9000.0, "materials": 9000.0, "gold": 9000.0}
	battle = load("res://scenes/battle/battle.tscn").instantiate()
	add_child(battle)
	await get_tree().process_frame
	check(battle.is_endless(), "战场识别无尽模式")
	check(battle.battle_duration == 0.0, "无尽战场不设倒计时")
	check(battle.waves_enabled, "无尽模式持续刷怪")
	battle.hud.refresh()
	check(battle.hud.timer_caption.text == "已坚守", "无尽 HUD 显示正计时")
	check(battle.hud.endless_boss_status.text.contains("第1轮"), "无尽 HUD 提示首轮倒计时")
	battle.battle_time = 75.0
	battle.hud.open_info()
	var info_texts: Array[String] = []
	for label: Label in battle.hud.info_overlay.find_children("*", "Label", true, false):
		info_texts.append(label.text)
	check(info_texts.has("1:15") and info_texts.has("已坚守") and not info_texts.has("决战剩余"), "无尽暂停战况显示已坚守时间")
	check(info_texts.any(func(value: String) -> bool: return value.contains("第1轮还有")), "无尽暂停战况也能查看下一轮敌将")
	battle.hud.close_info()
	battle.battle_time = 0.0
	battle.waves_enabled = false
	var first_delay: float = battle.endless_boss_timer
	battle._tick_endless_boss(0.0)
	check(battle.boss == null and is_equal_approx(battle.endless_boss_timer, first_delay), "暂停时敌将倒计时冻结")
	battle._tick_endless_boss(first_delay - 0.2)
	check(battle.boss == null, "首轮倒计时到点之前不刷敌将")
	var roster_size := Content.list_of("bosses").size()
	var visited: Array[String] = []
	var first_stats := Vector4.ZERO
	var first_name := ""
	var previous_wait := INF
	for round_index in maxi(10, roster_size + 1):
		battle._tick_endless_boss(float(battle.endless_boss_timer) + 0.01)
		var commander: BossUnit = battle.boss
		check(is_instance_valid(commander), "顺利刷出第 %d 轮敌将" % (round_index + 1))
		if not is_instance_valid(commander):
			break
		battle._tick_endless_boss(200.0)
		check(battle.boss == commander, "当前轮敌将存活时不叠刷")
		if round_index < roster_size:
			check(not visited.has(commander.enemy_id), "一个轮回内敌将不重复")
			visited.append(commander.enemy_id)
		if round_index == 0:
			first_stats = Vector4(commander.max_hp, commander.attack_damage, commander.poise_max, commander.skill_damage_scale)
			first_name = commander.enemy_id
			battle.hud.refresh()
			check(battle.hud.endless_boss_status.text.contains("交战中"), "敌将登场后 HUD 显示当前轮次")
		elif round_index == roster_size:
			check(commander.enemy_id == first_name, "完整轮换后同一名敌将会再次来袭")
			check(commander.max_hp > first_stats.x and commander.attack_damage > first_stats.y
				and commander.poise_max > first_stats.z and commander.skill_damage_scale > first_stats.w,
				"再次登场的敌将生命、普攻、技能伤害和韧性均提高")
		battle.apply_damage(battle.hero_unit, commander, 999999.0)
		battle.on_boss_killed(commander)
		check(battle.endless_bosses == round_index + 1 and battle.boss == null and not battle.ended,
			"击退只计一次，并继续无尽战斗")
		var wait: float = battle.endless_boss_timer
		check(wait <= previous_wait and wait >= 18.0, "换轮间隔递减并保留最短喘息时间")
		previous_wait = wait
	check(is_equal_approx(previous_wait, 18.0), "后期刷将间隔达到下限")
	battle.battle_time = 600.0
	battle.spawn_enemy_at("grunt", Vector3(0, 0, 43), 1.0)
	var early: CombatUnit = battle.enemies.back()
	battle.battle_time = 1800.0
	battle.spawn_enemy_at("grunt", Vector3(4, 0, 43), 1.0)
	var late: CombatUnit = battle.enemies.back()
	check(late.max_hp > early.max_hp and late.attack_damage > early.attack_damage, "十分钟后生成的普通敌军仍提升生命和伤害")
	battle.damage_wall(1.0)
	check(not battle.ended, "城防未归零时无尽模式继续")
	# 结算奖励封顶与战役统计隔离
	var saved_best := Meta.best_score
	var saved_victories := Meta.victories
	var saved_growth := Meta.growth_points
	Meta.grant_endless_result(999, 125.0, 3)
	check(Meta.growth_points == saved_growth + 60, "无尽功勋按 60 封顶")
	check(Meta.best_score == saved_best, "无尽不污染战役最佳战绩")
	check(Meta.victories == saved_victories, "无尽不增加战役胜场")
	check(absf(Meta.endless_best_time - 125.0) < 0.01, "无尽最佳坚守时间记录")
	check(Meta.endless_best_bosses == 3, "无尽最佳击退敌将记录")
	battle.damage_wall(battle.defense.hp * 10.0)
	battle._tick_endless_boss(999.0)
	check(battle.boss == null, "城破后终止敌将轮换")
	await get_tree().process_frame
	check(battle.ended, "城防归零真正结束无尽战斗")
	# 还原存档内存，避免影响后续测试
	Meta.growth_points = saved_growth
	Meta.endless_best_time = 0.0
	Meta.endless_best_bosses = 0
	battle.queue_free()
	await get_tree().process_frame
	AudioManager.stop_all()
	await get_tree().create_timer(0.2).timeout
	AudioManager.shutdown()
	CombatUnit.clear_material_cache()
	print("无尽模式回归：%d 通过，%d 失败" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)


func check(condition: bool, message: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		print("  [失败] " + message)
