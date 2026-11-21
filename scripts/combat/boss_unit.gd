class_name BossUnit
extends EnemyUnit
## 随机主将：独立体素模型 + 冲锋 / 召集援军两种特殊机制。

enum State { NORMAL, TELEGRAPH, CHARGING }

var boss_cfg: Dictionary = {}
var state: int = State.NORMAL
var state_timer: float = 0.0
var charge_cd: float = 4.0
var summon_cd: float = 8.0
var charge_dir: Vector3 = Vector3.ZERO
var _charge_tick: float = 0.0


func configure_boss(cfg: Dictionary, team_value: int, stats: Dictionary) -> void:
	boss_cfg = cfg
	enemy_id = String(cfg.get("id", "boss"))
	configure(stats, team_value)
	display_name = String(cfg.get("name", display_name))
	charge_cd = float(cfg.get("charge_interval", 9.0))
	summon_cd = float(cfg.get("summon_interval", 13.0))


func think(d: float) -> void:
	if state == State.TELEGRAPH:
		state_timer -= d
		_desired_dir = Vector3.ZERO
		if state_timer <= 0.0:
			state = State.CHARGING
			state_timer = 0.75
			_charge_tick = 0.0
			var aim_target: Node3D = target
			if aim_target == null or not is_instance_valid(aim_target) or not aim_target.alive:
				aim_target = battlefield.find_nearest_ally(self, 40.0)
			if aim_target != null:
				charge_dir = _dir_to(aim_target.position)
			else:
				charge_dir = Vector3(0, 0, -1)
		return

	if state == State.CHARGING:
		state_timer -= d
		_charge_tick -= d
		_desired_dir = charge_dir
		if _charge_tick <= 0.0:
			_charge_tick = 0.35
			battlefield.aoe_damage(team, position, float(boss_cfg.get("charge_damage", 40)), float(boss_cfg.get("charge_radius", 3.0)), self)
		if state_timer <= 0.0:
			state = State.NORMAL
			charge_cd = float(boss_cfg.get("charge_interval", 9.0))
		return

	charge_cd -= d
	summon_cd -= d
	if state == State.NORMAL:
		if charge_cd <= 0.0 and _has_live_target():
			state = State.TELEGRAPH
			state_timer = 0.85
			visual.scale = visual.scale * 1.18
			var t := create_tween()
			t.tween_property(visual, "scale", visual.scale, 0.8)
			return
		if summon_cd <= 0.0:
			summon_cd = float(boss_cfg.get("summon_interval", 13.0))
			_summon()
	super.think(d)


func _summon() -> void:
	var unit_type := String(boss_cfg.get("summon_type", "grunt"))
	var count := int(boss_cfg.get("summon_count", 5))
	var rng: RandomNumberGenerator = null
	if battlefield != null and battlefield.get("rng") != null:
		rng = battlefield.rng
	for i in count:
		var offset := Vector3.ZERO
		if rng != null:
			offset = Vector3(rng.randf_range(-4.0, 4.0), 0.0, rng.randf_range(-3.0, 3.0))
		else:
			offset = Vector3(randf_range(-4.0, 4.0), 0.0, randf_range(-3.0, 3.0))
		battlefield.spawn_enemy_at(unit_type, position + offset)


func die() -> void:
	super.die()
	if battlefield != null and battlefield.has_method("on_boss_killed"):
		battlefield.on_boss_killed(self)
