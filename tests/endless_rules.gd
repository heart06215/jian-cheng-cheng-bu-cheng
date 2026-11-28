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
	battle.waves_enabled = false
	battle.boss_director.spawned = true
	# 独立 Boss 刷新
	battle.endless_boss_timer = 0.0
	battle._tick_endless_boss(0.1)
	await get_tree().process_frame
	check(battle.boss != null and is_instance_valid(battle.boss), "无尽模式独立刷出敌将")
	var boss_before: int = battle.endless_bosses
	if battle.boss != null:
		battle.apply_damage(battle.hero_unit, battle.boss, 999999.0)
		await get_tree().process_frame
	check(battle.endless_bosses == boss_before + 1, "击杀敌将计入无尽计数")
	check(not battle.ended, "击杀敌将不会结束无尽模式")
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
