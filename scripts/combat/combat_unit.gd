class_name CombatUnit
extends CharacterBody3D
## 战斗单位基类：大阵营、生命、近战/远程攻击、简单朝向与死亡。
## 伤害必须经 Battlefield 统一入口，单位自身不直接改别人的生命。

enum Team { ALLY = 1, ENEMY = 2 }

static var _material_cache: Dictionary = {}

var battlefield: Node = null
var team: int = Team.ALLY
## 低画质普通敌军只加载低模，减少同屏骨骼/节点开销。
var prefer_low_model: bool = false
## 普通敌军死亡后回收到对象池，避免反复实例化 GLB 造成帧尖峰。
var pool_recycle: bool = false
var display_name: String = ""
var max_hp: float = 10.0
var hp: float = 10.0
var move_speed: float = 3.0
var attack_range: float = 2.0
var attack_damage: float = 5.0
var attack_interval: float = 1.0
var is_ranged: bool = false
var projectile_speed: float = 26.0
var projectile_radius: float = 0.36
var body_radius: float = 0.45
var attack_cd: float = 0.0
var retarget_cd: float = 0.0
## 移动端把普通单位的 AI 决策降到 20Hz；移动/动画仍逐帧，观感几乎不变。
var ai_tick_interval: float = 0.0
var _ai_tick_accum: float = 0.0
var target: CombatUnit = null
var alive: bool = true
var is_dead: bool = false
var invuln_until: float = -1.0
var visual: Node3D
var body_mesh: MeshInstance3D
var model_instance: VoxelModel
var collision_shape: CollisionShape3D
var sep_timer: float = 0.0
var sep_vector: Vector3 = Vector3.ZERO
var _desired_dir: Vector3 = Vector3.ZERO
var _facing: float = 0.0
var is_strategy_ai: bool = false
var speed_mult: float = 1.0
var aura_damage_bonus: float = 0.0
var combat_offset: Vector3 = Vector3.ZERO
var attack_speed_mult: float = 1.0
var damage_reduction: float = 0.0
var slow_until: float = -1.0
var slow_factor: float = 1.0
var burn_dps: float = 0.0
var burn_until: float = -1.0
var burn_accum: float = 0.0
var burn_stacks: int = 0
var knockback_velocity: Vector3 = Vector3.ZERO
var dash_until: float = -1.0
var pending_melee: Array = []

var _beat_phase: float = 0.0
var _travel_speed: float = 0.0
var _death_pose_left: float = 0.0
var status_ring: MeshInstance3D
var status_material: StandardMaterial3D
var burn_vfx: Node3D = null
var base_visual_scale: Vector3 = Vector3.ONE
var _scale_tween: Tween
const BURN_VFX_PATH := "res://assets/glb/vfx/vfx_burn.glb"
var _flash_materials: Array[StandardMaterial3D] = []
var _flash_tween: Tween


func configure(stats: Dictionary, team_value: int) -> void:
	team = team_value
	display_name = String(stats.get("name", ""))
	max_hp = maxf(float(stats.get("hp", 10.0)), 1.0)
	hp = max_hp
	move_speed = float(stats.get("speed", 3.0))
	attack_range = float(stats.get("range", 2.0))
	attack_damage = float(stats.get("damage", 5.0))
	attack_interval = maxf(float(stats.get("interval", 1.0)), 0.1)
	is_ranged = bool(stats.get("ranged", false))
	projectile_speed = float(stats.get("projectile_speed", 26.0))
	projectile_radius = float(stats.get("projectile_radius", 0.36))
	body_radius = float(stats.get("radius", 0.45))
	_beat_phase = randf() * TAU
	_build_body(stats)
	_build_collision()


func _collect_flash_materials(root: Node3D) -> void:
	# 只给英雄/Boss/攻城槌等少数大体型单位做材质闪光，避免 300 个杂兵各复制一份材质
	if max_hp < 100.0:
		return
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		for surface: int in mesh_instance.mesh.get_surface_count():
			var source := mesh_instance.get_active_material(surface)
			if source is StandardMaterial3D:
				var copy := (source as StandardMaterial3D).duplicate() as StandardMaterial3D
				copy.emission_enabled = true
				copy.emission = Color(1.0, 0.74, 0.4)
				copy.emission_energy_multiplier = 0.0
				mesh_instance.set_surface_override_material(surface, copy)
				_flash_materials.append(copy)


func _build_status_ring() -> void:
	status_ring = MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = body_radius * 1.05
	mesh.bottom_radius = body_radius * 1.05
	mesh.height = 0.018
	mesh.radial_segments = 20
	status_ring.mesh = mesh
	status_material = StandardMaterial3D.new()
	status_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	status_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	status_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	status_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	status_ring.material_override = status_material
	status_ring.position.y = 0.035
	status_ring.visible = false
	add_child(status_ring)


func _build_collision() -> void:
	collision_layer = 2
	collision_mask = 1
	var shape := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = body_radius
	capsule.height = 1.6
	shape.shape = capsule
	shape.position.y = 0.8
	collision_shape = shape
	add_child(shape)


func scale_body(multiplier: float) -> void:
	if multiplier <= 0.0:
		return
	if visual != null:
		visual.scale *= multiplier
		base_visual_scale = visual.scale
	body_radius *= multiplier
	if collision_shape != null and collision_shape.shape is CapsuleShape3D:
		var capsule := collision_shape.shape as CapsuleShape3D
		capsule.radius *= multiplier
		capsule.height *= multiplier
		collision_shape.position.y *= multiplier


## 模型原始高度（未乘 visual.scale）；用于把 Boss 归一到固定身高，而不是拍脑袋放大。
func visual_height() -> float:
	if model_instance != null:
		var tallest := 0.0
		for node: Node in model_instance.find_children("*", "MeshInstance3D", true, false):
			var mi := node as MeshInstance3D
			if mi.mesh != null:
				tallest = maxf(tallest, mi.get_aabb().size.y)
		if tallest > 0.0:
			return tallest
	return 1.8


func set_collision_size(radius: float, height: float) -> void:
	body_radius = radius
	if collision_shape != null and collision_shape.shape is CapsuleShape3D:
		var capsule := collision_shape.shape as CapsuleShape3D
		capsule.radius = radius
		capsule.height = height
		collision_shape.position.y = height * 0.5


func apply_slow(factor: float, duration: float) -> void:
	var duration_bonus := Run.modifier("slow_duration") if team == Team.ENEMY else 0.0
	var strength_bonus := Run.modifier("slow_strength") if team == Team.ENEMY else 0.0
	factor = maxf(0.1, clampf(factor, 0.1, 1.0) - strength_bonus)
	duration += duration_bonus
	slow_factor = minf(slow_factor, factor) if slow_until > GameClock.game_seconds else factor
	slow_until = maxf(slow_until, GameClock.game_seconds + duration)


func apply_burn(dps: float, duration: float, stacks: int = 1) -> void:
	if burn_until <= GameClock.game_seconds:
		burn_stacks = 0
	burn_stacks += maxi(1, stacks)
	burn_dps = maxf(burn_dps, dps) + 0.35 * float(maxi(0, burn_stacks - 1))
	burn_until = maxf(burn_until, GameClock.game_seconds + duration)
	if burn_stacks >= 5 and team == Team.ENEMY and Run.grants.has("skyfire") and battlefield != null and battlefield.has_method("burn_detonate"):
		battlefield.burn_detonate(self)


func apply_knockback(direction: Vector3, force: float) -> void:
	knockback_velocity = direction.normalized() * force


func _build_body(stats: Dictionary) -> void:
	visual = Node3D.new()
	visual.name = "Visual"
	add_child(visual)
	var model_path := String(stats.get("model_path", ""))
	if model_path != "" and ResourceLoader.exists(model_path):
		var model := VoxelModel.new()
		visual.add_child(model)
		var lod1_path := model_path.get_basename() + "_lod1.glb"
		if not ResourceLoader.exists(lod1_path):
			lod1_path = ""
		if model.setup(model_path, lod1_path, prefer_low_model):
			model_instance = model
			# _collect_flash_materials(model)
			visual.scale = Vector3.ONE
			base_visual_scale = visual.scale
			return
		model.queue_free()
	var color := Color(String(stats.get("color", "#c8c8c8")))
	var scale_value := float(stats.get("scale", 1.0))
	visual.scale = Vector3.ONE * scale_value
	base_visual_scale = visual.scale
	body_mesh = MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(0.72, 1.0, 0.5)
	body_mesh.mesh = mesh
	body_mesh.position.y = 0.62
	body_mesh.material_override = _material(color)
	visual.add_child(body_mesh)

	var head := MeshInstance3D.new()
	var head_mesh := BoxMesh.new()
	head_mesh.size = Vector3(0.44, 0.44, 0.44)
	head.mesh = head_mesh
	head.position.y = 1.32
	head.material_override = _material(color.lightened(0.18))
	visual.add_child(head)


func faction_color() -> Color:
	if Meta.colorblind_mode:
		# 蓝/橙对比：避免红绿难辨，同时保留阵营明度差。
		return Color(0.25, 0.68, 1.0) if team == Team.ALLY else Color(1.0, 0.58, 0.12)
	return Color(0.34, 0.63, 0.96) if team == Team.ALLY else Color(0.92, 0.28, 0.20)


## 头顶血条统一由 BattleRoot 的 MultiMesh 绘制；这里只提供可见性规则。
func should_show_health_bar() -> bool:
	if not alive or is_dead or self is BossUnit:
		return false
	var elite: bool = get("special") == true or get("siege") == true
	if team == Team.ENEMY and elite:
		return true
	return hp_ratio() < 0.999


static func clear_material_cache() -> void:
	_material_cache.clear()


static func _material(color: Color) -> StandardMaterial3D:
	var key := color.to_html(false)
	if _material_cache.has(key):
		return _material_cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.85
	mat.metallic = 0.0
	_material_cache[key] = mat
	return mat


func _physics_process(delta: float) -> void:
	var d := GameClock.game_delta(delta)
	if d <= 0.0:
		return
	if is_dead or not alive:
		if _death_pose_left > 0.0:
			_death_pose_left = maxf(0.0, _death_pose_left - d)
			if is_zero_approx(_death_pose_left):
				_end_death_pose()
		return
	attack_cd = maxf(0.0, attack_cd - d)
	retarget_cd = maxf(0.0, retarget_cd - d)
	_tick_pending_attacks(d)
	if not alive:
		return
	sep_timer -= d
	if sep_timer <= 0.0:
		sep_timer = 0.2
		sep_vector = Vector3.ZERO
		if battlefield != null and battlefield.has_method("separation_for"):
			sep_vector = battlefield.separation_for(self)
	_beat_phase += d * 7.0

	var think_step := d
	var run_think := true
	if ai_tick_interval > 0.0:
		_ai_tick_accum += d
		if _ai_tick_accum < ai_tick_interval:
			run_think = false
		else:
			think_step = _ai_tick_accum
			_ai_tick_accum = 0.0
	if run_think:
		if retarget_cd <= 0.0:
			retarget_cd = 0.35 + randf() * 0.25
			acquire_target()
		think(think_step)

	var move_scale := GameClock.time_scale()
	var slow := slow_factor if GameClock.game_seconds < slow_until else 1.0
	var dashing := GameClock.game_seconds < dash_until
	var effective_sep := Vector3.ZERO if dashing else sep_vector
	var velocity_target := (_desired_dir * move_speed * speed_mult * slow + effective_sep + knockback_velocity) * move_scale
	velocity.x = velocity_target.x
	velocity.z = velocity_target.z
	velocity.y = 0.0
	var kb_decay := 9.0 if dashing else 6.0
	knockback_velocity = knockback_velocity.lerp(Vector3.ZERO, minf(1.0, kb_decay * d))
	if burn_until > GameClock.game_seconds and burn_dps > 0.0:
		burn_accum += d
		if burn_accum >= 0.5:
			var tick := burn_accum
			burn_accum = 0.0
			if battlefield != null:
				battlefield.apply_damage(null, self, burn_dps * tick, true)
				if battlefield.has_method("spawn_impact"):
					battlefield.spawn_impact(global_position, Color(1.0, 0.45, 0.15), 0.07)
	elif burn_until > 0.0 and burn_until <= GameClock.game_seconds:
		burn_dps = 0.0
		burn_stacks = 0
		burn_until = -1.0
	_update_status_ring()
	# 静止单位不必每帧走物理移动；只在有速度/推挤/击退时调用，降低 300 人固定负荷开销。
	var before_move := global_position
	if velocity.x * velocity.x + velocity.z * velocity.z > 0.0004:
		if battlefield != null and battlefield.has_method("should_use_simple_movement") and battlefield.should_use_simple_movement(self):
			# 远处单位只做位置积分，省掉碰撞求解；靠近英雄后恢复 move_and_slide。
			global_position += Vector3(velocity.x, 0.0, velocity.z) * delta
		else:
			move_and_slide()
	# 战场空气墙：英雄、友军、敌军、击退和冲刺都走同一个夹取入口。
	if battlefield != null and battlefield.has_method("clamp_unit_to_arena"):
		battlefield.clamp_unit_to_arena(self)
	var movement := global_position - before_move
	_travel_speed = Vector2(movement.x, movement.z).length() / d
	if _desired_dir.length() > 0.05 and should_face_move_direction():
		_face_toward(position + _desired_dir)
	_animate_walk(d)


func _tick_pending_attacks(d: float) -> void:
	if d <= 0.0 or pending_melee.is_empty():
		return
	var queued := pending_melee
	pending_melee = []
	for entry: Dictionary in queued:
		entry["time"] = float(entry["time"]) - d
		if float(entry["time"]) <= 0.00001:
			_resolve_melee_entry(entry)
			if not alive:
				return
		else:
			pending_melee.append(entry)


## 英雄用鼠标瞄准时由 HeroUnit 覆盖，避免基类每帧把朝向改回移动方向。
func should_face_move_direction() -> bool:
	return true


func _resolve_melee_entry(entry: Dictionary) -> void:
	if battlefield == null:
		return
	# 技能命中帧结算：条目只带一个回调，伤害/特效在动作命中帧统一落地。
	var callback: Variant = entry.get("callback", null)
	if callback is Callable:
		var action := callback as Callable
		if action.is_valid():
			action.call()
		return
	if bool(entry.get("arc_query", false)):
		var reach := float(entry.get("reach", attack_range))
		var arc := float(entry.get("arc", 90.0))
		var hits: Array = battlefield.enemies_in_arc(global_position, reach, rotation.y, arc)
		var line_reach := float(entry.get("spear_line_reach", 0.0))
		if line_reach > 0.0:
			var extra: Array = battlefield.enemies_in_arc(global_position, line_reach, rotation.y, 45.0)
			for candidate: Variant in extra:
				if candidate is CombatUnit and not hits.has(candidate):
					battlefield.apply_damage(self, candidate as CombatUnit, float(entry.get("spear_line_damage", attack_damage * 0.55)))
					break
		var push_force := float(entry.get("push_force", 0.0))
		var apply_trip := bool(entry.get("ctl_trip", false))
		var slow_factor := float(entry.get("slow_factor", 0.0))
		var slow_duration := float(entry.get("slow_duration", 0.0))
		var minimum_lifesteal := float(entry.get("minimum_lifesteal", 0.0))
		for victim: Variant in hits:
			if is_instance_valid(victim) and victim is CombatUnit and victim.alive:
				var target_unit := victim as CombatUnit
				battlefield.apply_damage(self, target_unit, float(entry.get("damage", attack_damage)), false, false, minimum_lifesteal)
				if apply_trip and target_unit.alive:
					target_unit.apply_slow(float(Run.grants.get("ctl_trip_slow", 0.44)), float(Run.grants.get("ctl_trip_dur", 3.0)))
				if slow_factor > 0.0 and slow_duration > 0.0 and target_unit.alive:
					target_unit.apply_slow(slow_factor, slow_duration)
				if push_force > 0.0 and target_unit.alive:
					var push_dir := target_unit.global_position - global_position
					push_dir.y = 0.0
					if push_dir.length() < 0.05:
						push_dir = Vector3(sin(rotation.y), 0.0, cos(rotation.y))
					target_unit.apply_knockback(push_dir, push_force * (0.2 if target_unit is BossUnit else 1.0))
		if int(entry.get("combo_hit", 1)) == 3 and not hits.is_empty() and not GameClock.is_strategy():
			GameClock.hitstop(0.038)
			if battlefield.has_method("add_shake"):
				battlefield.add_shake(0.06)
		return
	for victim: Variant in entry.get("targets", []):
		if is_instance_valid(victim) and victim is CombatUnit and victim.alive:
			if global_position.distance_to(victim.global_position) <= attack_range + 1.2:
				battlefield.apply_damage(self, victim, float(entry["damage"]))


func think(_d: float) -> void:
	if not _has_live_target():
		_desired_dir = Vector3.ZERO
		return
	# 攻击判定与刀光/枪风半径严格一致：按中心到中心距离停步，不再额外加体型半径。
	var dist := _flat_distance_to(target.position)
	if dist <= attack_range:
		_desired_dir = Vector3.ZERO
		# 进入攻击距离后也要面向目标，避免背对敌人挥刀。
		_face_toward(target.position)
		attack_if_ready()
	else:
		_desired_dir = _dir_to(target.position + combat_offset)


func acquire_target() -> void:
	# 由子类覆盖
	pass


func _has_live_target() -> bool:
	return target != null and is_instance_valid(target) and target.alive and not target.is_dead


func _flat_distance_to(point: Vector3) -> float:
	var delta := point - position
	delta.y = 0.0
	return delta.length()


func _dir_to(point: Vector3) -> Vector3:
	var delta := point - position
	delta.y = 0.0
	if delta.length() < 0.05:
		return Vector3.ZERO
	return delta.normalized()


func _face_toward(point: Vector3) -> void:
	var dir := _dir_to(point)
	if dir.length() < 0.01:
		return
	_facing = atan2(dir.x, dir.z)
	rotation.y = _facing


func _update_status_ring() -> void:
	var burning := GameClock.game_seconds < burn_until and burn_dps > 0.0
	_update_burn_vfx(burning)
	var slowed := GameClock.game_seconds < slow_until and slow_factor < 0.99
	if not burning and not slowed:
		if status_ring != null:
			status_ring.visible = false
		return
	if status_ring == null:
		_build_status_ring()
	status_ring.visible = true
	var pulse := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.012 + _beat_phase)
	var color := Color(1.0, 0.42, 0.12, 0.28 + 0.1 * pulse)
	if slowed and not burning:
		color = Color(0.45, 0.72, 1.0, 0.22 + 0.08 * pulse)
	elif slowed and burning:
		color = Color(0.95, 0.62, 0.38, 0.26 + 0.1 * pulse)
	status_material.albedo_color = color
	var ring_scale := 1.0 + 0.06 * pulse
	status_ring.scale = Vector3(ring_scale, 1.0, ring_scale)


func _update_burn_vfx(burning: bool) -> void:
	if Meta.reduced_vfx or (Platform.is_mobile() and Meta.quality == "low"):
		return
	if not burning:
		if burn_vfx != null and is_instance_valid(burn_vfx):
			var old := burn_vfx
			burn_vfx = null
			var player := old.find_child("AnimationPlayer", true, false) as AnimationPlayer
			if player != null and player.has_animation("end"):
				player.play("end")
				var old_ref: WeakRef = weakref(old)
				get_tree().create_timer(0.35).timeout.connect(func() -> void:
					var node: Node = old_ref.get_ref() as Node
					if node != null and is_instance_valid(node):
						node.queue_free()
				)
			else:
				old.queue_free()
		return
	if burn_vfx != null or not ResourceLoader.exists(BURN_VFX_PATH):
		return
	var packed := load(BURN_VFX_PATH)
	if not (packed is PackedScene):
		return
	burn_vfx = (packed as PackedScene).instantiate() as Node3D
	if burn_vfx == null:
		return
	add_child(burn_vfx)
	burn_vfx.position = Vector3.ZERO
	VoxelModel.apply_vertex_colors(burn_vfx)
	var player := burn_vfx.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if player != null and player.has_animation("idle"):
		player.play("idle")


func _animate_walk(d: float) -> void:
	if visual == null:
		return
	var moving := _desired_dir.length() > 0.05 and _travel_speed > 0.05
	if model_instance != null:
		var pace := clampf(_travel_speed / maxf(0.1, move_speed), 0.2, 1.8) if moving else 1.0
		model_instance.play("walk" if moving else "idle", false, pace)
		return
	var bob := sin(_beat_phase) * 0.05
	visual.position.y = bob
	if moving:
		visual.rotation.z = sin(_beat_phase) * 0.06
	else:
		visual.rotation.z = 0.0


func attack_if_ready() -> void:
	if attack_cd > 0.0:
		return
	attack_cd = attack_interval / maxf(0.2, attack_speed_mult)
	if target == null or not is_instance_valid(target):
		return
	if team == Team.ENEMY and battlefield != null and battlefield.has_method("spawn_enemy_telegraph"):
		battlefield.spawn_enemy_telegraph(self)
	if model_instance != null:
		model_instance.play("attack", true)
	var final_damage := attack_damage * (1.0 + aura_damage_bonus) * attack_damage_multiplier()
	if is_ranged:
		battlefield.spawn_projectile(self, target, final_damage, 0.0, projectile_speed, _projectile_color())
	else:
		pending_melee.append({"targets": [target], "damage": final_damage, "time": _basic_attack_hit_delay()})
		if battlefield != null and battlefield.has_method("spawn_unit_melee_effect"):
			battlefield.spawn_unit_melee_effect(self)
	_attack_animation()


func _basic_attack_hit_delay(animation_speed: float = 1.0) -> float:
	return 0.1 / animation_speed


func attack_damage_multiplier() -> float:
	return 1.0


func _attack_animation() -> void:
	if visual == null or model_instance != null:
		return
	if _scale_tween != null and _scale_tween.is_valid():
		_scale_tween.kill()
	visual.scale = base_visual_scale
	_scale_tween = create_tween()
	_scale_tween.tween_property(visual, "scale", base_visual_scale * Vector3(1.16, 0.86, 1.16), 0.07)
	_scale_tween.tween_property(visual, "scale", base_visual_scale, 0.11)


func _projectile_color() -> Color:
	return Color(0.95, 0.93, 0.8)


func receive_damage(amount: float, source: Node = null) -> void:
	if is_dead or not alive:
		return
	if GameClock.game_seconds < invuln_until:
		return
	var incoming := amount
	if team == Team.ALLY and source is EnemyUnit and not (source as CombatUnit).is_ranged:
		incoming *= 1.0 - clampf(Run.modifier("ally_melee_reduction"), 0.0, 0.5)
	hp -= incoming * (1.0 - clampf(damage_reduction, 0.0, 0.9))
	_hit_flash()
	if model_instance != null:
		model_instance.play_hit()
	if hp <= 0.0:
		hp = 0.0
		die()


func _hit_flash() -> void:
	if visual != null:
		if _scale_tween != null and _scale_tween.is_valid():
			_scale_tween.kill()
		visual.scale = base_visual_scale
		_scale_tween = create_tween()
		_scale_tween.tween_property(visual, "scale", base_visual_scale * Vector3(1.12, 0.9, 1.12), 0.05)
		_scale_tween.tween_property(visual, "scale", base_visual_scale, 0.09)
	if not _flash_materials.is_empty():
		if _flash_tween != null and _flash_tween.is_valid():
			_flash_tween.kill()
		for material: StandardMaterial3D in _flash_materials:
			material.emission_energy_multiplier = 1.5
		_flash_tween = create_tween()
		_flash_tween.tween_method(func(value: float) -> void:
			for material: StandardMaterial3D in _flash_materials:
				material.emission_energy_multiplier = value
		, 1.5, 0.0, 0.18)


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
	if _begin_death_pose():
		return
	if visual != null:
		var t := create_tween()
		t.tween_property(visual, "scale", Vector3(0.05, 0.05, 0.05), 0.28)
		t.tween_callback(queue_free)
	else:
		_end_death_pose()


func _begin_death_pose() -> bool:
	if model_instance == null or not model_instance.has_animation("death"):
		return false
	model_instance.play("death", true)
	_death_pose_left = model_instance.animation_player.get_animation("death").length
	return true


func _end_death_pose() -> void:
	_death_pose_left = 0.0
	if pool_recycle and is_instance_valid(battlefield) and battlefield.has_method("recycle_enemy"):
		battlefield.recycle_enemy(self)
	else:
		queue_free()


func heal(amount: float) -> void:
	if is_dead:
		return
	hp = minf(max_hp, hp + amount)


func hp_ratio() -> float:
	return hp / max_hp if max_hp > 0.0 else 0.0
