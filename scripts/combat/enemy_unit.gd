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


func acquire_target() -> void:
	var hero: Node3D = battlefield.hero_unit
	var nearest_ally: CombatUnit = battlefield.find_nearest_ally(self, 999.0)
	if hero != null and is_instance_valid(hero) and hero.alive:
		var hero_dist := _flat_distance_to(hero.position)
		var hero_aggro := GameClock.game_seconds < float(battlefield.hero_aggro_until)
		var ally_dist := INF
		if nearest_ally != null and is_instance_valid(nearest_ally) and nearest_ally.alive:
			ally_dist = _flat_distance_to(nearest_ally.position)
		# 主将的仇恨略高：主动近身或攻击后 8 秒内，附近敌人更愿意转火；
		# 但仍不越过贴脸的己方小兵。
		if (hero_dist < 8.5 or (hero_aggro and hero_dist < 14.0)) and (nearest_ally == null or hero_dist + 0.8 < ally_dist):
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
	# 只要还有任何己方单位存活，就先追单位；全部清空后才允许拆城墙。
	if battlefield.has_living_defenders():
		acquire_target()
		if _has_live_target():
			super.think(d)
		return
	var at_wall: bool = position.z <= battlefield.wall_plane_z() + attack_range + 0.45 and absf(position.x) <= 31.0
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
