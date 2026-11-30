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
	if model_instance != null:
		model_instance.play("death")
		var t := create_tween()
		t.tween_interval(0.9)
		t.tween_callback(func() -> void:
			if is_instance_valid(self) and is_dead:
				visible = false
		)
	elif visual != null:
		var fall := create_tween()
		fall.tween_property(visual, "scale", Vector3(0.05, 0.05, 0.05), 0.28)
		fall.tween_callback(func() -> void:
			if is_instance_valid(self) and is_dead:
				visible = false
		)


func tick_revive(d: float) -> bool:
	if not is_dead:
		return false
	revive_timer = maxf(0.0, revive_timer - d)
	if revive_timer <= 0.0:
		revive_full()
		return true
	return false


func revive_full() -> void:
	is_dead = false
	alive = true
	hp = max_hp
	target = null
	revive_timer = 0.0
	if Run.grants.has("frm_key"):
		Run.add_temp_modifier("ally_damage", float(Run.grants.get("frm_key_pct", 0.3)), float(Run.grants.get("frm_key_dur", 8.0)))
	elif Run.grants.has("frm_rise"):
		Run.add_temp_modifier("ally_damage", 0.15, 4.0)
	if battlefield != null and battlefield.has_method("_refresh_from_modifiers"):
		battlefield._refresh_from_modifiers()
	collision_layer = 2
	collision_mask = 1
	visible = true
	if visual != null:
		visual.scale = base_visual_scale
	if model_instance != null:
		model_instance.play("idle", true)
	if battlefield != null and battlefield.has_method("ally_revive_point"):
		global_position = battlefield.ally_revive_point()
	invuln_until = GameClock.game_seconds + 1.8
	if battlefield != null and battlefield.has_method("spawn_revive_effect"):
		battlefield.spawn_revive_effect(global_position)


func _projectile_color() -> Color:
	if unit_id == "gunner":
		return Color(1.0, 0.62, 0.3)
	return Color(0.95, 0.9, 0.7)
