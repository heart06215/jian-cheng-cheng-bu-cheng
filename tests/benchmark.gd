extends Node
## 性能基准：固定敌人规模与画质档，测量平均 FPS / P95 帧时间 / 最差帧。
## 用法（窗口运行，必须真实渲染）：
##   Godot --path . res://tests/benchmark.tscn --bench=150 --quality=high --seconds=15
## 结果追加到 docs/qa/performance_results.json

var target_count: int = 150
var quality: String = "high"
var mode: String = "fixed"
var measure_seconds: float = 15.0
var samples: Array[float] = []
var enemy_samples: Array[int] = []
var projectile_peak: int = 0
var measuring: bool = false
var battle: Node3D


func _ready() -> void:
	for argument: String in OS.get_cmdline_args():
		if argument.begins_with("--bench="):
			target_count = int(argument.split("=")[1])
		elif argument.begins_with("--quality="):
			quality = argument.split("=")[1]
		elif argument.begins_with("--seconds="):
			measure_seconds = float(argument.split("=")[1])
		elif argument.begins_with("--mode="):
			mode = argument.split("=")[1]
	if "--novsync" in OS.get_cmdline_args():
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Meta.qa_mode = true
	Engine.max_fps = 0
	Run.start(Content.chapter("ch01"), 4242)
	Economy.setup(Run.chapter, 0.0, 0.0)
	for unit_id: String in Run.roster.keys():
		Run.roster[unit_id]["count"] = 0
	Run.roster["spear"] = {"count": 18, "route": "horde"}
	Run.roster["archer"] = {"count": 18, "route": "elite"}
	battle = load("res://scenes/battle/battle.tscn").instantiate()
	add_child(battle)
	await get_tree().process_frame
	battle.battle_duration = 9999.0
	battle.boss_deadline = 9999.0
	battle.boss_kill_threshold = 999999
	battle.enemy_alive_cap = target_count
	if mode == "fixed":
		battle.waves_enabled = false
		battle.boss_director.spawned = true
	for i in target_count:
		battle.spawn_enemy_at("grunt", Vector3(randf_range(-20, 20), 0, randf_range(8, 30)), 0.35)
	if mode == "fixed":
		for enemy: CombatUnit in battle.enemies:
			enemy.move_speed = 0.0
			enemy.attack_interval = 99999.0
			enemy.attack_cd = 99999.0
		for ally: CombatUnit in battle.allies:
			ally.attack_interval = 99999.0
			ally.attack_cd = 99999.0
		if battle.hero_unit != null:
			battle.hero_unit.attack_interval = 99999.0
			battle.hero_unit.attack_cd = 99999.0
		for tower: TowerSlot in battle.towers:
			tower.set_process(false)
	if quality == "low":
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
		for node: Node in battle.find_children("*", "DirectionalLight3D", true, false):
			(node as DirectionalLight3D).shadow_enabled = false
		if battle.far_horde != null:
			battle.far_horde.visible = false
	await get_tree().create_timer(3.0).timeout
	measuring = true
	await get_tree().create_timer(measure_seconds).timeout
	measuring = false
	var result := _summarize()
	_store(result)
	print("BENCH %s" % JSON.stringify(result))
	get_tree().quit(0)


func _process(delta: float) -> void:
	if measuring:
		samples.append(delta)
		enemy_samples.append(battle.enemies.size())
		projectile_peak = maxi(projectile_peak, battle.projectiles.size())


func _summarize() -> Dictionary:
	var count := samples.size()
	if count == 0:
		return {"error": "no samples"}
	var total := 0.0
	var worst := 0.0
	for value: float in samples:
		total += value
		worst = maxf(worst, value)
	var sorted := samples.duplicate()
	sorted.sort()
	var p95_index := clampi(int(float(count) * 0.95), 0, count - 1)
	var average := total / float(count)
	var enemy_avg := 0.0
	var enemy_min := 0
	var enemy_max := 0
	if not enemy_samples.is_empty():
		for value: int in enemy_samples:
			enemy_avg += float(value)
		enemy_avg /= float(enemy_samples.size())
		enemy_min = enemy_samples.min()
		enemy_max = enemy_samples.max()
	return {
		"timestamp": int(Time.get_unix_time_from_system()),
		"enemy_target": target_count,
		"mode": mode,
		"enemy_avg": snappedf(enemy_avg, 0.1),
		"enemy_min": enemy_min,
		"enemy_max": enemy_max,
		"projectile_peak": projectile_peak,
		"vsync": DisplayServer.window_get_vsync_mode(DisplayServer.MAIN_WINDOW_ID),
		"quality": quality,
		"seconds": measure_seconds,
		"frames": count,
		"avg_fps": snappedf(1.0 / average, 0.1),
		"avg_frame_ms": snappedf(average * 1000.0, 0.01),
		"p95_frame_ms": snappedf(sorted[p95_index] * 1000.0, 0.01),
		"worst_frame_ms": snappedf(worst * 1000.0, 0.01),
		"resolution": "%dx%d" % [get_viewport().get_visible_rect().size.x, get_viewport().get_visible_rect().size.y],
		"gpu": RenderingServer.get_video_adapter_name(),
		"cpu": OS.get_processor_name(),
	}


func _store(result: Dictionary) -> void:
	var path := "res://docs/qa/performance_results.json"
	var rows: Array = []
	if FileAccess.file_exists(path):
		var text := FileAccess.get_file_as_string(path)
		var parsed: Variant = JSON.parse_string(text)
		if parsed is Array:
			rows = parsed
	rows.append(result)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(rows, "\t"))
		file.close()
