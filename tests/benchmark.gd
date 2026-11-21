extends Node
## 性能基准：固定敌人规模与画质档，测量平均 FPS / P95 帧时间 / 最差帧。
## 用法（窗口运行，必须真实渲染）：
##   Godot --path . res://tests/benchmark.tscn --bench=150 --quality=high --seconds=15
## 结果追加到 docs/qa/performance_results.json

var target_count: int = 150
var quality: String = "high"
var measure_seconds: float = 15.0
var samples: Array[float] = []
var measuring: bool = false


func _ready() -> void:
	for argument: String in OS.get_cmdline_args():
		if argument.begins_with("--bench="):
			target_count = int(argument.split("=")[1])
		elif argument.begins_with("--quality="):
			quality = argument.split("=")[1]
		elif argument.begins_with("--seconds="):
			measure_seconds = float(argument.split("=")[1])
	Meta.qa_mode = true
	Engine.max_fps = 0
	Run.start(Content.chapter("ch01"), 4242)
	Economy.setup(Run.chapter, 0.0, 0.0)
	for unit_id: String in Run.roster.keys():
		Run.roster[unit_id]["count"] = 0
	Run.roster["spear"] = {"count": 18, "route": "horde"}
	Run.roster["archer"] = {"count": 18, "route": "elite"}
	var battle: Node3D = load("res://scenes/battle/battle.tscn").instantiate()
	add_child(battle)
	await get_tree().process_frame
	battle.battle_duration = 9999.0
	battle.boss_deadline = 9999.0
	battle.boss_kill_threshold = 999999
	battle.enemy_alive_cap = target_count + 20
	for i in target_count:
		battle.spawn_enemy_at("grunt", Vector3(randf_range(-20, 20), 0, randf_range(8, 30)), 0.35)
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
	return {
		"timestamp": int(Time.get_unix_time_from_system()),
		"enemy_target": target_count,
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
