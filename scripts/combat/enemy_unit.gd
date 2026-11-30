class_name EnemyUnit
extends CombatUnit
## 敌军：优先攻击友军；无友军时转攻共享城防。
## 英雄主动攻击或进入交战范围后，附近敌人可改为攻击英雄。

var enemy_id: String = ""
var siege: bool = false
var special: bool = false
var loot: Dictionary = {}
var wall_point: Vector3 = Vector3.ZERO
var spawn_side: float = 0.0
## 攻墙兵：默认绕过英雄/友军直扑城门；被防守者攻击后短暂反击。
var wall_runner: bool = false
var provoked_until: float = -1.0
var provoked_by: CombatUnit = null


func acquire_target() -> void:
	var now := GameClock.game_seconds
	var hero: Node3D = battlefield.hero_unit
	if wall_runner:
		if provoked_by != null and is_instance_valid(provoked_by) and provoked_by.alive and now < provoked_until:
			target = provoked_by
			return
		if hero != null and is_instance_valid(hero) and hero.alive and _flat_distance_to(hero.position) <= 2.5:
			target = hero
			return
		target = null
		return
	var nearest_ally: CombatUnit = battlefield.find_nearest_ally(self, 999.0)
	if hero != null and is_instance_valid(hero) and hero.alive:
		var hero_dist := _flat_distance_to(hero.position)
		var hero_aggro := now < float(battlefield.hero_aggro_until)
		var ally_dist := INF
		if nearest_ally != null and is_instance_valid(nearest_ally) and nearest_ally.alive:
			ally_dist = _flat_distance_to(nearest_ally.position)
		# 英雄仇恨比旧版低：只有贴近或刚被英雄攻击时才优先转火，
		# 且贴脸友军仍然优先，避免所有敌军都被英雄吸走。
		if (hero_dist < 6.5 or (hero_aggro and hero_dist < 11.0)) and (nearest_ally == null or hero_dist + 0.3 < ally_dist):
			target = hero
			return
	if nearest_ally != null and is_instance_valid(nearest_ally) and nearest_ally.alive:
		target = nearest_ally
		return
	if hero != null and is_instance_valid(hero) and hero.alive:
		target = hero
		return
	target = null


func think(d: float) -> void:
	if _has_live_target():
		super.think(d)
		return
	# 攻墙兵不受“必须先清空防守者”的限制，会直接把城墙作为目标。
	if wall_runner:
		_advance_to_wall()
		return
	if battlefield.has_living_defenders():
		acquire_target()
		if _has_live_target():
			super.think(d)
		return
	_advance_to_wall()


func _advance_to_wall() -> void:
	var at_wall: bool = _flat_distance_to(wall_point) <= attack_range + 0.45
	if at_wall:
		_desired_dir = Vector3.ZERO
		_face_toward(wall_point)
		attack_wall()
	elif _flat_distance_to(wall_point) <= attack_range:
		_desired_dir = Vector3.ZERO
		_face_toward(wall_point)
		attack_wall()
	else:
		_desired_dir = _dir_to(wall_point)


func attack_wall() -> void:
	if attack_cd > 0.0:
		return
	attack_cd = attack_interval
	battlefield.damage_wall(attack_damage)
	_attack_animation()


func _projectile_color() -> Color:
	return Color(0.9, 0.5, 0.4)
