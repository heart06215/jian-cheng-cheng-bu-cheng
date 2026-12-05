class_name Projectile
extends Node3D
const ARROW_MODEL := "res://assets/glb/props/arrow.glb"
const BLADE_WAVE_MODEL := "res://scenes/battle/projectile_blade_wave.tscn"
const SPEAR_WAVE_MODEL := "res://scenes/battle/projectile_spear_wave.tscn"
const CANNONBALL_MODEL := "res://assets/glb/props/proj_cannonball.glb"
const GUN_BULLET_MODEL := "res://assets/glb/props/proj_bullet.glb"
## 快照式弹道：发射时锁定方向、伤害与射程；沿实际线段逐段检测，命中后按穿透次数递减。
## 不再追踪目标：目标移动后可能射空，这是武器手感的一部分。

var battlefield: Node = null
var source_node: Node = null
var team: int = CombatUnit.Team.ALLY
var direction: Vector3 = Vector3(0, 0, 1)
var damage: float = 1.0
var speed: float = 26.0
var max_distance: float = 24.0
var traveled: float = 0.0
var hit_radius: float = 0.28
var penetration: int = 1
var falloff: Array = [1.0, 0.65, 0.45]
var aoe_radius: float = 0.0
var hit_count: int = 0
var life: float = 6.0
var mesh: MeshInstance3D
var visual_scale: float = 1.0
var tint: Color = Color(0.95, 0.9, 0.7)
var hit_ids: Dictionary = {}
var is_heavy: bool = false
var on_hit: Dictionary = {}
var explosive_radius: float = 0.0
var explosive_ratio: float = 0.0
var visual_override: String = ""
var bounces_left: int = 0
## 散射类连发共用命中计数：同一目标最多承受 max_shared_hits 道。
var shared_hits: Dictionary = {}
var max_shared_hits: int = 0


func setup_ray(
	bf: Node,
	source: Node,
	team_value: int,
	origin: Vector3,
	direction_value: Vector3,
	damage_value: float,
	speed_value: float,
	max_distance_value: float,
	radius: float,
	penetration_value: int,
	aoe: float,
	color_value: Color,
	visual_size: float = 1.0,
	falloff_value: Array = [],
	heavy: bool = false,
	on_hit_effects: Dictionary = {},
	explosive: float = 0.0,
	explosive_damage_ratio: float = 0.0,
	model_override: String = ""
) -> void:
	battlefield = bf
	source_node = source
	team = team_value
	position = origin
	direction = direction_value.normalized()
	if direction.length() < 0.01:
		direction = Vector3(0, 0, 1)
	var up := Vector3.RIGHT if absf(direction.dot(Vector3.UP)) > 0.99 else Vector3.UP
	basis = Basis.looking_at(direction, up)
	damage = damage_value
	speed = maxf(speed_value, 1.0)
	max_distance = maxf(max_distance_value, 0.5)
	hit_radius = maxf(radius, 0.05)
	penetration = maxi(penetration_value, 1)
	aoe_radius = maxf(aoe, 0.0)
	visual_scale = maxf(visual_size, 0.5)
	is_heavy = heavy
	on_hit = on_hit_effects
	explosive_radius = explosive
	explosive_ratio = explosive_damage_ratio
	visual_override = model_override
	tint = color_value
	if not falloff_value.is_empty():
		falloff = falloff_value
	_build_mesh()


func _build_mesh() -> void:
	var width := 0.12 * visual_scale * (1.5 if is_heavy else 1.0)
	var length := 0.8 * visual_scale * (1.25 if is_heavy else 1.0)
	var arrow_loaded := false
	var source_type := ""
	if is_instance_valid(source_node) and source_node is TowerSlot:
		source_type = (source_node as TowerSlot).type_id
	if not arrow_loaded and visual_override != "" and ResourceLoader.exists(visual_override):
		var override_packed := load(visual_override)
		if override_packed is PackedScene:
			var override_node := (override_packed as PackedScene).instantiate() as Node3D
			if override_node != null:
				add_child(override_node)
				override_node.rotation.y = PI
				override_node.scale = Vector3.ONE * maxf(0.8, visual_scale)
				VoxelModel.apply_vertex_colors(override_node)
				arrow_loaded = true
	if not arrow_loaded and source_type == "bow_tower":
		var bolt := TowerSlot.BOLT_VISUAL.instantiate() as Node3D
		bolt.rotation.y = PI
		bolt.scale = Vector3(1.45, 1.45, 1.28) * visual_scale
		add_child(bolt)
		arrow_loaded = true
	if not arrow_loaded and _is_firearm_shot() and ResourceLoader.exists(GUN_BULLET_MODEL):
		var gun_packed := load(GUN_BULLET_MODEL)
		if gun_packed is PackedScene:
			var gun_bullet := (gun_packed as PackedScene).instantiate() as Node3D
			if gun_bullet != null:
				add_child(gun_bullet)
				# GLB 局部 +Z 朝前；Projectile 的 look_at 前方是 -Z。
				gun_bullet.rotation.y = PI
				gun_bullet.scale = Vector3.ONE * maxf(0.9, 1.25 * visual_scale)
				if source_type == "firelance_tower":
					gun_bullet.scale *= 1.6
				VoxelModel.apply_vertex_colors(gun_bullet)
				arrow_loaded = true
	if not arrow_loaded and _is_firearm_shot():
		mesh = MeshInstance3D.new()
		var bullet := BoxMesh.new()
		bullet.size = Vector3(0.07 * visual_scale, 0.07 * visual_scale, 0.28 * visual_scale)
		mesh.mesh = bullet
		var bullet_mat := StandardMaterial3D.new()
		bullet_mat.albedo_color = tint
		bullet_mat.emission_enabled = true
		bullet_mat.emission = tint
		bullet_mat.emission_energy_multiplier = 0.18
		mesh.material_override = bullet_mat
		add_child(mesh)
		arrow_loaded = true
	if not arrow_loaded and aoe_radius > 0.0 and ResourceLoader.exists(CANNONBALL_MODEL):
		var ball_packed := load(CANNONBALL_MODEL)
		if ball_packed is PackedScene:
			var ball := (ball_packed as PackedScene).instantiate() as Node3D
			if ball != null:
				add_child(ball)
				ball.scale = Vector3.ONE * maxf(0.65, visual_scale)
				if source_type == "cannon_tower":
					ball.scale *= 1.8
				VoxelModel.apply_vertex_colors(ball)
				arrow_loaded = true
	# 投矛塔已改为弓箭塔：不再使用长矛弹体，走默认箭矢。
	if not arrow_loaded and ResourceLoader.exists(ARROW_MODEL):
		var packed := load(ARROW_MODEL)
		if packed is PackedScene:
			var arrow := (packed as PackedScene).instantiate() as Node3D
			if arrow != null:
				add_child(arrow)
				# 模型前端为 Godot +Z；Projectile 的 look_at 前方是 -Z。
				arrow.rotation.y = PI
				arrow.scale = Vector3.ONE * (0.9 * visual_scale * (1.25 if is_heavy else 1.0))
				if source_type == "spear_tower":
					arrow.scale *= Vector3(1.55, 1.55, 1.2)
				VoxelModel.apply_vertex_colors(arrow)
				arrow_loaded = true
	if not arrow_loaded:
		mesh = MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(width, width, length)
		mesh.mesh = box
		var material := StandardMaterial3D.new()
		material.albedo_color = tint
		material.emission_enabled = true
		material.emission = tint
		material.emission_energy_multiplier = 0.9 if is_heavy else 0.55
		mesh.material_override = material
		add_child(mesh)

	# 箭矢不发光：不再叠加大光晕/拖尾，避免看成激光。
	var thunder_volley := explosive_radius > 0.0 and source_node is HeroUnit and _is_firearm_shot() and Run.grants.has("thunder_volley")
	var has_glow := aoe_radius > 0.0 or is_heavy or thunder_volley
	var glow_color := Color(1.0, 0.49, 0.12) if thunder_volley else tint
	if has_glow:
		var halo := MeshInstance3D.new()
		if thunder_volley:
			halo.name = "ThunderVolleyGlow"
		var halo_mesh := BoxMesh.new()
		halo_mesh.size = Vector3(width * 2.2, width * 1.8, length * 1.6)
		halo.mesh = halo_mesh
		var halo_material := StandardMaterial3D.new()
		halo_material.albedo_color = Color(glow_color.r, glow_color.g, glow_color.b, 0.38 if thunder_volley else 0.08)
		halo_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		halo_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		halo_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		halo_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		halo.material_override = halo_material
		halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(halo)
	if not Meta.reduced_vfx and has_glow:
		var trail := MeshInstance3D.new()
		var trail_mesh := BoxMesh.new()
		trail_mesh.size = Vector3(width * 0.8, width * 0.8, length * 1.6)
		trail.mesh = trail_mesh
		var trail_material := StandardMaterial3D.new()
		trail_material.albedo_color = Color(glow_color.r, glow_color.g, glow_color.b, 0.22 if thunder_volley else 0.025)
		trail_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		trail_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		trail_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		trail_material.cull_mode = BaseMaterial3D.CULL_DISABLED
		trail.material_override = trail_material
		trail.position.z = length * 1.1
		trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(trail)

func _is_firearm_shot() -> bool:
	if source_node == null or not is_instance_valid(source_node):
		return false
	if source_node is HeroUnit:
		return String((source_node as HeroUnit).weapon_id) == "firelance"
	if source_node is AllyUnit:
		return String((source_node as AllyUnit).unit_id) == "gunner"
	if source_node.get("type_id") != null:
		return String(source_node.get("type_id")) == "firelance_tower"
	return false


func _physics_process(delta: float) -> void:
	var d := GameClock.game_delta(delta)
	if d <= 0.0:
		return
	life -= d
	if life <= 0.0:
		_finish(false)
		return
	var remaining := max_distance - traveled
	if remaining <= 0.001:
		_finish(true)
		return
	var step := minf(speed * d, remaining)
	var from := global_position
	var to := from + direction * step

	var wall_point: Variant = _segment_wall_hit(from, to)
	if wall_point != null:
		global_position = wall_point
		if battlefield != null and battlefield.has_method("spawn_wall_dust"):
			battlefield.spawn_wall_dust(wall_point)
		if battlefield != null and _is_firearm_shot() and battlefield.has_method("spawn_gun_hit"):
			battlefield.spawn_gun_hit(wall_point, -direction)
		_finish(true)
		return

	var candidates: Array = battlefield.units_on_segment(team, from, to, hit_radius, hit_ids)
	if aoe_radius > 0.0:
		if not candidates.is_empty():
			global_position = candidates[0]["point"]
			_finish(true)
			return
	else:
		for entry: Dictionary in candidates:
			if hit_count >= penetration:
				break
			var unit: CombatUnit = entry["unit"]
			if not is_instance_valid(unit) or not unit.alive:
				continue
			var point: Vector3 = entry["point"]
			var unit_id := unit.get_instance_id()
			if max_shared_hits > 0:
				var shared_count := int(shared_hits.get(unit_id, 0))
				if shared_count >= max_shared_hits:
					# 同一目标已达散射上限：本弹掠过，不再重复扣血。
					hit_ids[unit_id] = true
					continue
				shared_hits[unit_id] = shared_count + 1
			hit_ids[unit_id] = true
			var factor := float(falloff[mini(hit_count, falloff.size() - 1)])
			battlefield.apply_damage(source_node, unit, damage * factor)
			if not on_hit.is_empty():
				battlefield.apply_on_hit(unit, on_hit, source_node)
			if hit_count == 0 and explosive_radius > 0.0:
				battlefield.explosion_damage(team, point, damage * explosive_ratio, explosive_radius, source_node, unit)
				battlefield.spawn_aoe_effect(point, battlefield.explosion_radius(team, explosive_radius), tint)
			hit_count += 1
			if bounces_left > 0 and aoe_radius <= 0.0 and battlefield != null:
				bounces_left -= 1
				if battlefield.has_method("spawn_bounce_hit"):
					battlefield.spawn_bounce_hit(point)
				var next_target: CombatUnit = battlefield.find_bounce_target(point, 6.0, [unit, source_node])
				if next_target != null:
					var bounce_dir := next_target.global_position + Vector3(0, 0.9, 0) - point
					if bounce_dir.length() > 0.1:
						var bounce: Projectile = battlefield.spawn_projectile_ray(
							source_node, point, bounce_dir.normalized(), damage * 0.65,
							speed, 8.0, hit_radius, 1, 0.0, tint, visual_scale,
							[], false, {}, 0.0, 0.0, visual_override, 0
						)
						if bounce != null:
							bounce.bounces_left = 0
			if hit_count >= penetration:
				global_position = point
				_finish(true)
				return

	global_position = to
	traveled += step
	if traveled >= max_distance - 0.001:
		_finish(true)


func battle_damage_enabled() -> bool:
	return aoe_radius <= 0.0


func _segment_wall_hit(from: Vector3, to: Vector3) -> Variant:
	if from.z >= -18.8 and to.z >= -18.8:
		return null
	if from.z <= -21.2 and to.z <= -21.2:
		return null
	if absf(from.x) > 32.0 and absf(to.x) > 32.0:
		return null
	var denom := to.z - from.z
	if absf(denom) < 0.0001:
		return null
	var t := (-18.9 - from.z) / denom
	if t < 0.0 or t > 1.0:
		return null
	var point := from.lerp(to, t)
	if point.y > 6.2:
		return null
	return point


func _finish(at_destination: bool) -> void:
	if battlefield != null and is_instance_valid(battlefield):
		if aoe_radius > 0.0:
			if team == CombatUnit.Team.ALLY and visual_override.contains("proj_firepot") and Run.grants.has("skyfire") and battlefield.has_method("firepot_ignite"):
				battlefield.firepot_ignite(team, global_position, damage, aoe_radius, source_node)
			else:
				battlefield.explosion_damage(team, global_position, damage, aoe_radius, source_node)
			if battlefield.has_method("spawn_aoe_effect"):
				battlefield.spawn_aoe_effect(global_position, battlefield.explosion_radius(team, aoe_radius), tint)
		elif not at_destination and hit_count == 0:
			# 超距/过期：只在真实位置清理，不结算伤害
			battlefield.spawn_impact(global_position, tint, 0.08)
	queue_free()
