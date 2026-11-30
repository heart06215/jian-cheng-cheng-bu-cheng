class_name WaveDirector
extends RefCounted
## 单方向持续敌潮：开战即大规模进攻，随时间提高刷新频率、数量与兵种构成。

var spawn_timer: float = 0.0
var elapsed: float = 0.0
var rng := RandomNumberGenerator.new()
var initial_burst_done := false


func setup(seed_value: int) -> void:
	rng.seed = hash(str(seed_value) + "|waves")


func tick(d: float, bf: Node) -> void:
	elapsed += d
	if not initial_burst_done and elapsed >= 0.0:
		initial_burst_done = true
		var opening := maxi(0, int(bf.opening_enemies))
		for i in opening:
			_spawn(bf, 0.0)
		# 首帧只放起始敌军；普通波次从下一帧开始，HUD 数字与配置一致。
		return

	var duration: float = maxf(1.0, float(bf.battle_duration))
	var progress := clampf(elapsed / duration, 0.0, 1.0)
	if bool(bf.chapter.get("endless", false)):
		# 无尽模式没有固定时长：前 10 分钟逐步加压，之后维持高压。
		progress = clampf(elapsed / 600.0, 0.0, 1.0)
	spawn_timer -= d
	if spawn_timer > 0.0:
		return
	if bool(bf.chapter.get("endless", false)):
		var params: Dictionary = bf.chapter.get("endless_params", {})
		spawn_timer = lerpf(float(params.get("spawn_min", 0.55)), float(params.get("spawn_max", 0.12)), progress)
		var endless_group := 3 + int(progress * 9.0)
		var endless_cap: int = int(bf.enemy_alive_cap)
		for i in endless_group:
			if bf.enemies.size() >= endless_cap:
				break
			_spawn(bf, progress)
		return
	spawn_timer = lerpf(0.32, 0.10, progress)
	var group_size := 3 + int(progress * 7.0)
	var cap: int = int(bf.enemy_alive_cap)
	for i in group_size:
		if bf.enemies.size() >= cap:
			break
		_spawn(bf, progress)


func _spawn(bf: Node, progress: float) -> void:
	var pool: Array = Content.available_enemies(progress)
	var allowed: Array = bf.chapter.get("enemy_pool", [])
	if not allowed.is_empty():
		var filtered: Array = []
		for entry: Variant in pool:
			if entry is Dictionary and allowed.has(String(entry.get("id", ""))):
				filtered.append(entry)
		if not filtered.is_empty():
			pool = filtered
	if pool.is_empty():
		return
	var total_weight := 0.0
	for entry: Variant in pool:
		total_weight += float(entry.get("weight", 1.0))
	var pick := rng.randf_range(0.0, total_weight)
	var chosen: Dictionary = pool[0]
	for entry: Variant in pool:
		pick -= float(entry.get("weight", 1.0))
		if pick <= 0.0:
			chosen = entry
			break
	var x := rng.randf_range(-26.0, 26.0)
	var z := rng.randf_range(42.0, 50.0)
	bf.spawn_enemy_at(String(chosen.get("id", "grunt")), Vector3(x, 0.0, z), progress)
