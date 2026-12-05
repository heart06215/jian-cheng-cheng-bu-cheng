class_name AllyUnit
extends CombatUnit
## 友军：全自动战斗，不区分敌人种类，只用距离/可达性规则选目标。

var anchor: Vector3 = Vector3.ZERO
var unit_id: String = ""
var route: String = "horde"
var tier: String = "elite"
var base_hp: float = 1.0
var base_damage: float = 1.0
## 友军与英雄同款无限复活：倒地后保留实例，计时结束在城门前归队。
var revive_wait: float = 14.0
var revive_timer: float = 0.0
## 收拢残兵 / 鸳鸯阵：每名友军的快速复活次数与复活后增益。
var revive_rush_uses: int = 0
var pending_revive_buff: Dictionary = {}
var revive_damage_bonus: float = 0.0
var revive_damage_until: float = -1.0


func attack_damage_multiplier() -> float:
	return 1.0 + revive_damage_bonus if GameClock.game_seconds < revive_damage_until else 1.0


func _basic_attack_hit_delay(animation_speed: float = 1.0) -> float:
	if unit_id == "spear" and model_instance != null:
		return 4.0 / 30.0 / animation_speed
	return super._basic_attack_hit_delay(animation_speed)


func acquire_target() -> void:
	target = battlefield.find_nearest_enemy(self, 36.0)


func think(d: float) -> void:
	var order := String(battlefield.get("ally_order")) if battlefield != null else ""
	if order == "retreat":
		target = null
		var retreat := Vector3(0, 0, -15.0)
		if _flat_distance_to(retreat) > 1.6:
			_desired_dir = _dir_to(retreat)
		else:
			_desired_dir = Vector3.ZERO
		return
	if order == "hold":
		var near_enemy: CombatUnit = battlefield.find_nearest_enemy(self, 8.0)
		if near_enemy != null and is_instance_valid(near_enemy) and near_enemy.alive:
			target = near_enemy
			super.think(d)
			return
		target = null
		var hold_dist := _flat_distance_to(anchor)
		if hold_dist > 2.2:
			_desired_dir = _dir_to(anchor)
		else:
			_desired_dir = Vector3.ZERO
		return
	if order == "assault":
		var far_enemy: CombatUnit = battlefield.find_nearest_enemy(self, 60.0)
		if far_enemy != null and is_instance_valid(far_enemy) and far_enemy.alive:
			target = far_enemy
			super.think(d)
			return
		target = null
		return
	if not _has_live_target():
		target = null
		var dist := _flat_distance_to(anchor)
		if dist > 2.2:
			_desired_dir = _dir_to(anchor)
		else:
			_desired_dir = Vector3.ZERO
		return
	super.think(d)


func die() -> void:
	if is_dead:
		return
	if status_ring != null:
		status_ring.visible = false
	if burn_vfx != null and is_instance_valid(burn_vfx):
		burn_vfx.queue_free()
		burn_vfx = null
	pending_melee.clear()
	alive = false
	is_dead = true
	target = null
	collision_layer = 0
	collision_mask = 0
	velocity = Vector3.ZERO
	knockback_velocity = Vector3.ZERO
	revive_timer = revive_wait
	revive_damage_until = -1.0
	pending_revive_buff.clear()
	# 基础规则仍是无限复活；两张阵系卡只提供有限次“快速复活 + 复活后增伤”。
	if Run.grants.has("frm_key") and revive_rush_uses < 2:
		revive_timer = float(Run.grants.get("frm_key_delay", 4.0))
		revive_rush_uses += 1
		pending_revive_buff = {
			"pct": float(Run.grants.get("frm_key_pct", 0.3)),
			"dur": float(Run.grants.get("frm_key_dur", 8.0)),
		}
	elif Run.grants.has("frm_rise") and revive_rush_uses < 1:
		revive_timer = float(Run.grants.get("frm_rise_delay", 8.0))
		revive_rush_uses += 1
		pending_revive_buff = {"pct": 0.15, "dur": 4.0}
	if _begin_death_pose():
		return
	if visual != null:
		if _scale_tween != null and _scale_tween.is_valid():
			_scale_tween.kill()
		_scale_tween = create_tween()
		_scale_tween.tween_property(visual, "scale", Vector3(0.05, 0.05, 0.05), 0.28)
		_scale_tween.tween_callback(func() -> void:
			if is_instance_valid(self) and is_dead:
				visible = false
		)
	else:
		_end_death_pose()


func _end_death_pose() -> void:
	_death_pose_left = 0.0
	visible = false


func tick_revive(d: float) -> bool:
	if not is_dead:
		return false
	revive_timer = maxf(0.0, revive_timer - d)
	if revive_timer <= 0.0:
		revive_full()
		return true
	return false


## 卡牌中途到手时，让已经在倒地的友军也吃到快速复活。
func accelerate_revive() -> void:
	if not is_dead or not pending_revive_buff.is_empty():
		return
	if Run.grants.has("frm_key") and revive_rush_uses < 2:
		revive_rush_uses += 1
		revive_timer = minf(revive_timer, float(Run.grants.get("frm_key_delay", 4.0)))
		pending_revive_buff = {
			"pct": float(Run.grants.get("frm_key_pct", 0.3)),
			"dur": float(Run.grants.get("frm_key_dur", 8.0)),
		}
	elif Run.grants.has("frm_rise") and revive_rush_uses < 1:
		revive_rush_uses += 1
		revive_timer = minf(revive_timer, float(Run.grants.get("frm_rise_delay", 8.0)))
		pending_revive_buff = {"pct": 0.15, "dur": 4.0}


func revive_full() -> void:
	is_dead = false
	alive = true
	hp = max_hp
	target = null
	revive_timer = 0.0
	_death_pose_left = 0.0
	_travel_speed = 0.0
	if not pending_revive_buff.is_empty():
		revive_damage_bonus = float(pending_revive_buff.get("pct", 0.0))
		revive_damage_until = GameClock.game_seconds + float(pending_revive_buff.get("dur", 0.0))
		pending_revive_buff.clear()
	collision_layer = 2
	collision_mask = 1
	visible = true
	if _scale_tween != null and _scale_tween.is_valid():
		_scale_tween.kill()
	if visual != null:
		visual.scale = base_visual_scale
	if model_instance != null:
		model_instance.reset_pose()
	if battlefield != null and battlefield.has_method("ally_revive_point"):
		global_position = battlefield.ally_revive_point()
	invuln_until = GameClock.game_seconds + 1.8
	if battlefield != null and battlefield.has_method("spawn_revive_effect"):
		battlefield.spawn_revive_effect(global_position)


func _projectile_color() -> Color:
	if unit_id == "gunner":
		return Color(1.0, 0.62, 0.3)
	return Color(0.95, 0.9, 0.7)
