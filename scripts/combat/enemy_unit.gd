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


## 对象池复用：保留模型/碰撞，只刷新数值与状态，避免重新实例化 GLB。
func reset_for_spawn(stats: Dictionary, world_pos: Vector3, ai_interval: float) -> void:
	display_name = String(stats.get("name", display_name))
	max_hp = maxf(float(stats.get("hp", max_hp)), 1.0)
	hp = max_hp
	move_speed = float(stats.get("speed", move_speed))
	attack_range = float(stats.get("range", attack_range))
	attack_damage = float(stats.get("damage", attack_damage))
	attack_interval = maxf(float(stats.get("interval", attack_interval)), 0.1)
	is_ranged = bool(stats.get("ranged", is_ranged))
	projectile_speed = float(stats.get("projectile_speed", projectile_speed))
	projectile_radius = float(stats.get("projectile_radius", projectile_radius))
	_beat_phase = randf() * TAU
	alive = true
	is_dead = false
	target = null
	provoked_by = null
	provoked_until = -1.0
	attack_cd = 0.0
	retarget_cd = 0.0
	slow_until = -1.0
	slow_factor = 1.0
	burn_until = -1.0
	burn_dps = 0.0
	burn_accum = 0.0
	burn_stacks = 0
	knockback_velocity = Vector3.ZERO
	dash_until = -1.0
	_death_pose_left = 0.0
	_travel_speed = 0.0
	pending_melee.clear()
	sep_timer = 0.0
	sep_vector = Vector3.ZERO
	_desired_dir = Vector3.ZERO
	_ai_tick_accum = 0.0
	ai_tick_interval = ai_interval
	pool_recycle = true
	collision_layer = 2
	collision_mask = 1
	visible = true
	process_mode = Node.PROCESS_MODE_INHERIT
	set_process(true)
	set_physics_process(true)
	global_position = world_pos
	velocity = Vector3.ZERO
	if status_ring != null:
		status_ring.visible = false
	if burn_vfx != null and is_instance_valid(burn_vfx):
		burn_vfx.queue_free()
		burn_vfx = null
	if visual != null:
		visual.scale = base_visual_scale
	if model_instance != null:
		model_instance.visible = true
		model_instance._lod_near = true
		if model_instance.full_model != null:
			model_instance.full_model.visible = true
		if model_instance.lod1_model != null:
			model_instance.lod1_model.visible = false
		if model_instance.lod1_player != null:
			model_instance.lod1_player.stop()
		model_instance.reset_pose()


func acquire_target() -> void:
	var now := GameClock.game_seconds
	var hero: Node3D = battlefield.hero_unit
	if wall_runner:
		if provoked_by != null and is_instance_valid(provoked_by) and provoked_by.alive and now < provoked_until:
			target = provoked_by
			return
		# 攻墙兵也会先处理贴脸的防守者，避免从友军小兵身上穿过去只撞墙。
		var nearby_ally: CombatUnit = battlefield.find_nearest_ally(self, 999.0)
		if nearby_ally != null and is_instance_valid(nearby_ally) and nearby_ally.alive and _flat_distance_to(nearby_ally.position) <= 2.0:
			target = nearby_ally
			return
		if hero != null and is_instance_valid(hero) and hero.alive and _flat_distance_to(hero.position) <= 6.0:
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
	else:
		_desired_dir = _dir_to(wall_point)


func attack_wall() -> void:
	if attack_cd > 0.0 or not alive:
		return
	attack_cd = attack_interval
	if model_instance != null:
		model_instance.play("attack", true)
	else:
		_attack_animation()
	pending_melee.append({"time": _basic_attack_hit_delay(), "callback": _resolve_wall_attack})


func _basic_attack_hit_delay(animation_speed: float = 1.0) -> float:
	if siege and model_instance != null:
		# 攻城槌横梁在高低模攻击片段的第 18 帧撞到最前端。
		return 18.0 / 30.0 / animation_speed
	return super._basic_attack_hit_delay(animation_speed)


func _resolve_wall_attack() -> void:
	if _flat_distance_to(wall_point) <= attack_range + 0.45:
		battlefield.damage_wall(attack_damage, self)


func _projectile_color() -> Color:
	return Color(0.9, 0.5, 0.4)
