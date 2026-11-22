class_name BossDirector
extends RefCounted
## 每局随机且唯一的主将：达到击杀阈值提前登场，否则按保底时间登场。

var rng := RandomNumberGenerator.new()
var boss_cfg: Dictionary = {}
var spawned: bool = false


func setup(seed_value: int, forced_boss_id: String = "") -> void:
	rng.seed = hash(str(seed_value) + "|boss")
	if forced_boss_id != "":
		var forced: Dictionary = Content.boss(forced_boss_id)
		if not forced.is_empty():
			boss_cfg = forced
			return
	var pool: Array = Content.list_of("bosses")
	if pool.is_empty():
		return
	boss_cfg = pool[rng.randi_range(0, pool.size() - 1)]


func tick(_d: float, bf: Node) -> void:
	if spawned or boss_cfg.is_empty():
		return
	if bf.kills >= int(bf.boss_kill_threshold) or bf.battle_time >= float(bf.boss_deadline):
		spawned = true
		bf.spawn_boss(boss_cfg)
