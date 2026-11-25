class_name HeroUnit
extends CombatUnit
## 英雄：完全手动动作战斗；切到战略模式后由最低限度规则 AI 接管。
## 死亡不会直接导致失败，可花资源快速复活或等待免费复活。

signal hp_changed(hp: float, max_hp: float)
signal died
signal revived
signal skill_state(cooldown_left: float, cooldown_total: float)

var weapon_id: String = "sword"
var weapon: Dictionary = {}
var camera: Camera3D = null
var aim_point: Vector3 = Vector3.ZERO
var aim_dir: Vector3 = Vector3(0, 0, 1)
var _mouse_seen: bool = false
var _mouse_armed: bool = false
var _mouse_accum: float = 0.0
var _last_mouse: Vector2 = Vector2(-1, -1)
var _aim_gate_until_ms: int = 0

var sprinting: bool = false
var sprint_speed_mult: float = 1.6
var sprint_retreat_time: float = 0.0
var sprint_retreat_dir: Vector3 = Vector3.ZERO
var skill_cd: float = 0.0
var skill_cd_total: float = 9.0
var secondary_cd: float = 0.0
var secondary_cd_total: float = 12.0

var dead: bool = false
var revive_timer: float = 0.0
var revive_wait: float = 25.0
var auto_mode: bool = false
var home_anchor: Vector3 = Vector3.ZERO
var last_attack_time: float = -10.0
var combo_count: int = 0
var combo_last_time: float = -10.0
var fury_until: float = -1.0
var fury_cd_until: float = -1.0
var weapon_model: Node3D


func setup_hero(weapon_key: String) -> void:
	weapon_id = weapon_key
	weapon = Content.weapon(weapon_key)
	if weapon.is_empty():
		weapon = Content.list_of("weapons")[0]
		weapon_id = String(weapon.get("id", "sword"))
	var hero_cfg: Dictionary = Content.balance.get("hero", {})
	var hero_model := String(hero_cfg.get("model_path", "res://assets/glb/units/hero.glb"))
	if weapon_id != "sword":
		var weapon_model := "res://assets/glb/units/hero_with_%s.glb" % weapon_id
		if ResourceLoader.exists(weapon_model):
			hero_model = weapon_model
	var stats := {
		"name": "主将",
		"hp": float(hero_cfg.get("hp", 2400.0)) * (1.0 + Run.modifier("hero_max_hp")),
		"damage": float(weapon.get("damage", 20.0)) * (1.0 + Run.modifier("hero_damage") + Run.weapon_modifier(weapon_id, "damage")),
		"range": float(weapon.get("range", 2.4)) + Run.weapon_modifier(weapon_id, "range"),
		"interval": float(weapon.get("interval", 0.5)) * maxf(0.45, 1.0 + Run.weapon_modifier(weapon_id, "interval")),
		"speed": float(hero_cfg.get("speed", 4.8)),
		"ranged": String(weapon.get("type", "melee")) == "ranged",
		"projectile_speed": float(weapon.get("projectile_speed", 30.0)),
		"color": "#e8d27a",
		"scale": 1.12,
		"model_path": hero_model,
	}
	configure(stats, Team.ALLY)
	_attach_weapon()
	collision_layer = 2
	collision_mask = 1
	sprint_speed_mult = float(hero_cfg.get("sprint_speed_mult", 1.6))
	revive_wait = float(hero_cfg.get("revive_wait", 25.0))
	skill_cd_total = float(weapon.get("skill", {}).get("cooldown", 9.0))
	# 开局 0.6 秒内忽略窗口初始化产生的鼠标事件，主将先保持模型 +Z 朝向敌潮。
	_aim_gate_until_ms = Time.get_ticks_msec() + 600
	damage_reduction = float(Run.grants.get("hero_armor", 0.0))


func _attach_weapon() -> void:
	if model_instance == null:
		return
	var skeleton := find_child("Skeleton3D", true, false) as Skeleton3D
	if skeleton == null:
		return
	var path := "res://assets/glb/weapons/hero_%s.glb" % weapon_id
	if not ResourceLoader.exists(path):
		return
	var packed := load(path)
	if not (packed is PackedScene):
		return
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = "weapon_r"
	skeleton.add_child(attachment)
	weapon_model = (packed as PackedScene).instantiate() as Node3D
	if weapon_model == null:
		attachment.queue_free()
		return
	attachment.add_child(weapon_model)
	# 武器源文件的长轴朝 Godot +Z；握持时转为向上，贴合手臂。
	weapon_model.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	VoxelModel.apply_vertex_colors(weapon_model)


func apply_strategy_fury() -> void:
	if GameClock.game_seconds < fury_cd_until:
		return
	fury_until = GameClock.game_seconds + 4.0
	fury_cd_until = GameClock.game_seconds + 15.0


func is_fury() -> bool:
	return GameClock.game_seconds < fury_until


func reduce_cooldowns(seconds: float) -> void:
	skill_cd = maxf(0.0, skill_cd - seconds)
	secondary_cd = maxf(0.0, secondary_cd - seconds)


func refresh_modifiers() -> void:
	var hero_cfg: Dictionary = Content.balance.get("hero", {})
	var new_max := float(hero_cfg.get("hp", 2400.0)) * (1.0 + Run.modifier("hero_max_hp"))
	var gain := maxf(0.0, new_max - max_hp)
	max_hp = new_max
	hp = minf(max_hp, hp + gain)
	move_speed = float(hero_cfg.get("speed", 4.8)) * (1.0 + Run.modifier("hero_speed"))
	attack_damage = float(weapon.get("damage", 20.0)) * (1.0 + Run.modifier("hero_damage") + Run.weapon_modifier(weapon_id, "damage"))
	attack_range = float(weapon.get("range", 2.4)) + Run.weapon_modifier(weapon_id, "range")
	var weapon_interval_mult := 1.0 + Run.weapon_modifier(weapon_id, "interval")
	if weapon_id == "sword":
		weapon_interval_mult -= float(Run.grants.get("sword_haste", 0.0))
	elif weapon_id == "firelance":
		weapon_interval_mult -= float(Run.grants.get("firelance_haste", 0.0))
	var sacrifice_haste := 0.25 if Run.grants.has("tower_sacrifice") else 0.0
	attack_interval = float(weapon.get("interval", 0.5)) * maxf(0.2, weapon_interval_mult - sacrifice_haste)
	damage_reduction = float(Run.grants.get("hero_armor", 0.0))
	hp_changed.emit(hp, max_hp)


func think(d: float) -> void:
	if dead:
		return
	skill_cd = maxf(0.0, skill_cd - d)
	secondary_cd = maxf(0.0, secondary_cd - d)
	if camera != null:
		_update_aim()

	sprinting = false
	if auto_mode:
		_auto_think(d)
	else:
		_manual_think()
	# 疾跑是按住加速：攻击动作期间回到基础移动速度。
	var attacking := GameClock.game_seconds - last_attack_time < 0.22
	speed_mult = sprint_speed_mult if sprinting and not attacking else 1.0
	if is_fury():
		speed_mult *= 1.4
	skill_state.emit(skill_cd, skill_cd_total)


static func camera_relative_dir(mv: Vector2, cam_basis: Basis) -> Vector3:
	# 镜头可能朝向 +Z：屏幕右方 = 镜头局部 +X，屏幕前方 = 镜头局部 -Z
	var forward := -cam_basis.z
	forward.y = 0.0
	var right := cam_basis.x
	right.y = 0.0
	if forward.length() > 0.01:
		forward = forward.normalized()
	if right.length() > 0.01:
		right = right.normalized()
	return right * mv.x + forward * mv.y


func _manual_think() -> void:
	var mv := InputAdapter.get_move_vector()
	var basis := Basis.IDENTITY
	if camera != null:
		basis = camera.global_transform.basis
	_desired_dir = camera_relative_dir(mv, basis)
	if _desired_dir.length() > 1.0:
		_desired_dir = _desired_dir.normalized()
	if _desired_dir.length() > 0.1:
		_face_toward(position + _desired_dir)
	if aim_dir.length() > 0.1:
		_face_toward(position + aim_dir)
	var can_act := true
	if battlefield != null and battlefield.has_method("can_accept_combat_input"):
		can_act = battlefield.can_accept_combat_input()
	if not can_act:
		return
	if InputAdapter.attack_held():
		attack_if_ready()
	sprinting = InputAdapter.action_pressed("sprint")
	if InputAdapter.action_just_pressed("skill"):
		try_skill()
	if InputAdapter.action_just_pressed("secondary"):
		try_secondary()


func _auto_think(d: float) -> void:
	var enemy: CombatUnit = battlefield.find_nearest_enemy(self, 14.0)
	if sprint_retreat_time > 0.0:
		sprint_retreat_time = maxf(0.0, sprint_retreat_time - d)
		_desired_dir = sprint_retreat_dir
		sprinting = true
		if _has_live_target() and _flat_distance_to(target.position) <= attack_range:
			attack_if_ready()
		return
	if hp_ratio() < 0.3:
		var retreat := Vector3(position.x * 0.6, 0.0, -13.0)
		if _flat_distance_to(retreat) > 2.0:
			_desired_dir = _dir_to(retreat)
		else:
			_desired_dir = Vector3.ZERO
		if _has_live_target() and _flat_distance_to(target.position) <= attack_range:
			attack_if_ready()
	else:
		if enemy == null:
			if _flat_distance_to(home_anchor) > 2.5:
				_desired_dir = _dir_to(home_anchor)
			else:
				_desired_dir = Vector3.ZERO
		else:
			target = enemy
			var dist := _flat_distance_to(enemy.position) - enemy.body_radius
			if dist > attack_range * 0.85:
				_desired_dir = _dir_to(enemy.position)
			else:
				_desired_dir = Vector3.ZERO
				attack_if_ready()
	if skill_cd <= 0.0 and battlefield.count_enemies_near(position, 6.0) >= 3:
		try_skill()
	if battlefield.count_enemies_near(position, 2.6) >= 3:
		# 被包围时向远离最近敌人的方向疾跑后撤 1 秒。
		var away := Vector3(0, 0, -1)
		if enemy != null and is_instance_valid(enemy):
			away = position - enemy.position
			away.y = 0.0
		if away.length() < 0.1:
			away = Vector3(0, 0, -1)
		sprint_retreat_dir = away.normalized()
		sprint_retreat_time = 1.0
		sprinting = true
	if secondary_cd <= 0.0 and battlefield.count_enemies_near(aim_point, 4.0) >= 3:
		try_secondary()


func _update_aim() -> void:
	var viewport := get_viewport()
	if viewport == null:
		return
	var mouse := viewport.get_mouse_position()
	if _accept_mouse_motion(mouse):
		_aim_at_screen(mouse)


func reset_default_facing() -> void:
	aim_dir = Vector3(0, 0, 1)
	aim_point = position + Vector3(0, 0, 2)
	rotation.y = 0.0
	_mouse_seen = false
	_mouse_armed = false
	_mouse_accum = 0.0
	_aim_gate_until_ms = Time.get_ticks_msec() + 600


func _accept_mouse_motion(mouse: Vector2) -> bool:
	# 窗口初始化时会送来一个“鼠标已在某处”的事件；不要让它把主将转成朝左/朝后。
	if Time.get_ticks_msec() < _aim_gate_until_ms:
		_last_mouse = mouse
		return false
	if not _mouse_seen:
		_mouse_seen = true
		_last_mouse = mouse
		return false
	if not _mouse_armed:
		_mouse_accum += mouse.distance_to(_last_mouse)
		_last_mouse = mouse
		if _mouse_accum < 10.0:
			return false
		_mouse_armed = true
		return true
	if mouse.distance_to(_last_mouse) < 0.5:
		return false
	_last_mouse = mouse
	return true


func _aim_at_screen(mouse: Vector2) -> void:
	if camera == null:
		return
	var origin := camera.project_ray_origin(mouse)
	var normal := camera.project_ray_normal(mouse)
	if absf(normal.y) < 0.0001:
		return
	var t := (0.7 - origin.y) / normal.y
	if t <= 0.0:
		return
	aim_point = origin + normal * t
	var to := aim_point - position
	to.y = 0.0
	if to.length() > 0.2:
		aim_dir = to.normalized()


func attack_if_ready() -> void:
	if attack_cd > 0.0 or dead:
		return
	if battlefield != null and battlefield.has_method("consume_soul_tide") and battlefield.consume_soul_tide():
		battlefield.soul_tide_strike(position, rotation.y)
	# 英雄覆盖了 CombatUnit.attack_if_ready，必须自己驱动模型攻击动作。
	if model_instance != null:
		model_instance.play("attack", true, 1.45)
	if String(weapon.get("type", "melee")) == "melee":
		attack_cd = attack_interval
		if Run.grants.has("burn_wind") and battlefield != null and battlefield.has_method("count_burning_enemies"):
			var burning := int(battlefield.count_burning_enemies())
			attack_cd /= 1.0 + minf(0.45, float(burning) * 0.03)
		if GameClock.game_seconds < fury_until:
			attack_cd *= 0.5
		last_attack_time = GameClock.game_seconds
		battlefield.notify_hero_attack()
		var now := GameClock.game_seconds
		combo_count = combo_count + 1 if now - combo_last_time <= 1.2 else 1
		combo_last_time = now
		var arc := float(weapon.get("arc", 90.0)) + Run.weapon_modifier(weapon_id, "arc")
		var reach := attack_range
		var damage_value := attack_damage
		if Run.grants.has("tower_sacrifice"):
			damage_value *= 1.45
		if GameClock.game_seconds < fury_until:
			damage_value *= 1.5
		if Run.grants.has("sword_harvest") and Run.grants.has("sword_harvest_next"):
			damage_value *= 1.3
		if weapon_id == "sword":
			arc += float(Run.grants.get("sword_arc", 0.0))
			reach *= 1.0 + float(Run.grants.get("sword_range", 0.0))
			if Run.grants.has("shura_slash"):
				arc += 40.0
				damage_value *= 1.2
		elif weapon_id == "spear":
			reach += float(Run.grants.get("spear_reach", 0.0))
			if Run.grants.has("spear_sweep"):
				arc = maxf(arc, 120.0)
		if bool(Run.grants.get("whirlwind", false)) and combo_count >= 3:
			combo_count = 0
			arc = 360.0
			reach = attack_range * 1.35
			damage_value = attack_damage * 1.4
			battlefield.spawn_aoe_effect(position, reach, Color(0.95, 0.75, 0.35))
		var hits: Array = battlefield.enemies_in_arc(position, reach, rotation.y, arc)
		if bool(Run.grants.get("spear_line", false)) and weapon_id == "spear":
			var extra: Array = battlefield.enemies_in_arc(position, attack_range * 1.5, rotation.y, 45.0)
			for candidate: Variant in extra:
				if candidate is CombatUnit and not hits.has(candidate):
					hits.append(candidate)
					pending_melee.append({"targets": [candidate], "damage": attack_damage * 0.55, "time": 0.12})
					break
		pending_melee.append({"targets": hits, "damage": damage_value, "time": 0.12})
		if weapon_id == "spear":
			battlefield.spawn_spear_thrust(position, rotation.y, reach)
		else:
			battlefield.spawn_slash(position, rotation.y, reach, Color(1.0, 0.66, 0.2), 8 if arc >= 350.0 else 5, arc)
		battlefield.spawn_impact(position + Vector3(sin(rotation.y), 0.6, cos(rotation.y)) * 1.6, Color(1.0, 0.62, 0.24), 0.12)
		if weapon_id == "sword" and (Run.grants.has("shura_slash") or (Run.grants.has("sword_qi") and combo_count % 2 == 0)):
			var qi_dir := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
			battlefield.spawn_projectile_ray(
				self, position + Vector3(0, 1.0, 0) + qi_dir * 0.6, qi_dir,
				attack_damage * 0.75, 32.0, 16.0, 0.32, 1, 0.0,
				Color(0.86, 0.32, 0.24), 1.1
			)
		if weapon_id == "spear" and Run.grants.has("dragon_charge"):
			var dragon_dir := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
			battlefield.spawn_projectile_ray(
				self, position + Vector3(0, 1.0, 0) + dragon_dir * 0.6, dragon_dir,
				attack_damage * 1.15, 34.0, 20.0, 0.4, 3, 0.0,
				Color(0.62, 0.82, 0.95), 1.2
			)
		knockback_velocity += Vector3(sin(rotation.y), 0.0, cos(rotation.y)) * 1.2
		_attack_animation()
		return

	var tier := Run.hero_bow_tier
	var damage_mult := 1.0
	var speed_mult := 1.0
	var interval_mult := 1.0
	var penetration := 1 + int(Run.weapon_modifier(weapon_id, "penetration"))
	if weapon_id == "firelance" and Run.grants.has("firelance_iron"):
		penetration += 1
	var size_mult := 1.0
	var heavy := false
	match tier:
		1:
			penetration = 2
		2:
			penetration = 3
		3:
			heavy = true
			damage_mult = 1.38
			speed_mult = 0.82
			interval_mult = 1.22
			size_mult = 1.35
	var direction := aim_dir
	var arrow_frost := bool(Run.grants.get("frost", false))
	var arrow_burn := bool(Run.grants.get("burn", false))
	var on_hit: Dictionary = {}
	if arrow_frost:
		on_hit["frost"] = true
	if arrow_burn:
		on_hit["burn"] = true
	if weapon_id == "firelance" and Run.grants.has("firelance_burn"):
		on_hit["burn"] = true
	if Run.grants.has("knockback"):
		on_hit["knockback"] = float(Run.grants.get("knockback", 0.0))
	var explosive_radius := 0.0
	var explosive_ratio := 0.0
	if bool(Run.grants.get("explosive", false)) or (weapon_id == "firelance" and Run.grants.has("firelance_blast")):
		explosive_radius = 2.4 if weapon_id == "firelance" else 2.2
		explosive_ratio = 0.55 if weapon_id == "firelance" else 0.5
	if auto_mode:
		var auto_target: CombatUnit = target
		if auto_target == null or not is_instance_valid(auto_target) or not auto_target.alive:
			auto_target = battlefield.find_nearest_enemy(self, attack_range)
		if auto_target == null:
			return
		var auto_origin := position + Vector3(0, 1.2, 0)
		direction = (battlefield.lead_point(auto_target, auto_origin, projectile_speed * speed_mult) - auto_origin).normalized()
	if direction.length() < 0.01:
		direction = Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	attack_cd = attack_interval * interval_mult
	last_attack_time = GameClock.game_seconds
	battlefield.notify_hero_attack()
	var origin := position + Vector3(0, 1.2, 0) + direction * 0.35
	var arrows := 1 + int(Run.grants.get("multishot", 0))
	var spread_deg := 7.0
	var arrow_factor := 0.55
	if weapon_id == "firelance" and bool(Run.grants.get("gunner_scatter", false)):
		arrows = 3
		spread_deg = 9.0
		arrow_factor = 0.48
	var arrow_damage := attack_damage * damage_mult
	if arrows > 1:
		arrow_damage *= arrow_factor
		for i in arrows:
			var offset := deg_to_rad(spread_deg * (float(i) - float(arrows - 1) * 0.5))
			var shot_dir := direction.rotated(Vector3.UP, offset)
			battlefield.spawn_projectile_ray(
				self, origin, shot_dir, arrow_damage, projectile_speed, attack_range,
				float(weapon.get("projectile_radius", 0.32)), penetration, 0.0,
				Color(1.0, 0.88, 0.5), 0.9, [1.0, 0.65, 0.45], false, on_hit,
				explosive_radius, explosive_ratio
			)
	else:
		battlefield.spawn_projectile_ray(
			self, origin, direction, arrow_damage, projectile_speed * speed_mult,
			attack_range, float(weapon.get("projectile_radius", 0.32)) * size_mult, penetration, 0.0,
			Color(1.0, 0.9, 0.55) if not heavy else Color(0.72, 0.58, 0.34),
			size_mult, [1.0, 0.65, 0.45], heavy, on_hit, explosive_radius, explosive_ratio
		)
	_attack_animation()


func _animate_walk(d: float) -> void:
	if visual == null:
		return
	if model_instance != null:
		var moving := _desired_dir.length() > 0.05
		var attacking := GameClock.game_seconds - last_attack_time < 0.22
		if sprinting and moving and not attacking and model_instance.has_animation("run"):
			var speed_ratio := clampf(velocity.length() / 5.0, 0.75, 1.8)
			model_instance.play("run", false, speed_ratio)
		elif sprinting and moving and not attacking:
			model_instance.play("walk", false, 1.4)
		else:
			model_instance.play("walk" if moving else "idle")
		return
	super._animate_walk(d)


func _unhandled_input(event: InputEvent) -> void:
	if dead or auto_mode:
		return
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if _accept_mouse_motion(motion.position):
			_aim_at_screen(motion.position)
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			if battlefield != null and battlefield.has_method("can_accept_combat_input") and not battlefield.can_accept_combat_input():
				return
			attack_if_ready()


func is_sprinting() -> bool:
	return sprinting


func has_secondary() -> bool:
	return Run.support_abilities.has("firepot")


func try_secondary() -> void:
	if not has_secondary() or secondary_cd > 0.0 or dead:
		return
	secondary_cd = secondary_cd_total
	var power := 70.0 * (1.0 + Run.modifier("hero_damage"))
	var cast_point := _cast_point(15.0)
	var origin := position + Vector3(0, 1.2, 0)
	var to_point := cast_point - origin
	if to_point.length() > 0.1:
		battlefield.spawn_projectile_ray(
			self, origin, to_point.normalized(), power, 18.0, to_point.length() + 2.0,
			0.5, 1, 4.5, Color(1.0, 0.65, 0.28), 1.25, [], false, {},
			0.0, 0.0, "res://assets/glb/props/proj_firepot.glb"
		)
		battlefield.add_shake(0.2)
	AudioManager.play_sfx("skill", -3.0)
	if model_instance != null:
		model_instance.play("attack", true)


func _cast_point(max_range: float) -> Vector3:
	var point := aim_point
	if auto_mode:
		var auto_target: CombatUnit = battlefield.find_nearest_enemy(self, max_range)
		if auto_target != null:
			point = auto_target.global_position
		else:
			point = position + Vector3(sin(rotation.y), 0.0, cos(rotation.y)) * minf(max_range, 8.0)
	var offset := point - position
	offset.y = 0.0
	if offset.length() > max_range:
		offset = offset.normalized() * max_range
	point = position + offset
	point.x = clampf(point.x, -34.0, 34.0)
	point.z = clampf(point.z, -16.0, 34.0)
	point.y = 0.4
	return point


func try_skill() -> void:
	if skill_cd > 0.0 or dead:
		return
	var skill: Dictionary = weapon.get("skill", {})
	var skill_type := String(skill.get("type", "aoe"))
	skill_cd = float(skill.get("cooldown", 9.0)) * maxf(0.3, 1.0 + Run.modifier("skill_cooldown"))
	if weapon_id == "spear":
		skill_cd = maxf(1.0, skill_cd - float(Run.grants.get("spear_skill_cd", 0.0)))
	var power := float(skill.get("damage", 40.0)) * (1.0 + Run.modifier("hero_damage"))
	var radius := float(skill.get("radius", 4.0))
	match skill_type:
		"dash":
			var dash_dir := aim_dir if aim_dir.length() > 0.1 else Vector3(sin(rotation.y), 0.0, cos(rotation.y))
			var distance := float(skill.get("distance", 8.0))
			var destination := position + dash_dir * distance
			destination.x = clampf(destination.x, -34.0, 34.0)
			destination.z = clampf(destination.z, -17.0, 34.0)
			position = destination
			battlefield.aoe_damage(team, position, power, radius, self)
			invuln_until = GameClock.game_seconds + 0.2
		"rain":
			battlefield.aoe_damage(team, _cast_point(18.0), power, radius, self)
		_:
			var point := _cast_point(18.0) if weapon_id == "firelance" else position
			battlefield.aoe_damage(team, point, power, radius, self)
	var effect_point := position
	if skill_type == "rain" or weapon_id == "firelance":
		effect_point = _cast_point(18.0)
	if Run.grants.has("skill_pull") and battlefield.has_method("pull_enemies"):
		battlefield.pull_enemies(position, 4.0, 1.4)
	if Run.grants.has("tower_volley") and battlefield.has_method("trigger_tower_volley"):
		battlefield.trigger_tower_volley()
	if Run.grants.has("army_volley") and battlefield.has_method("trigger_army_volley"):
		battlefield.trigger_army_volley()
	if Run.grants.has("skill_echo") and battlefield.has_method("spawn_soul_echo"):
		battlefield.spawn_soul_echo(position, rotation.y)
	if battlefield != null and battlefield.has_method("consume_soul_tide") and battlefield.consume_soul_tide():
		battlefield.soul_tide_strike(position, rotation.y)
	battlefield.spawn_aoe_effect(effect_point, radius, Color(0.95, 0.78, 0.35))
	AudioManager.play_sfx("skill", -3.0)
	battlefield.add_shake(0.12)
	skill_state.emit(skill_cd, skill_cd_total)


func receive_damage(amount: float, source: Node = null) -> void:
	if dead or not alive:
		return
	if GameClock.game_seconds < invuln_until:
		return
	hp -= amount
	_hit_flash()
	hp_changed.emit(hp, max_hp)
	if hp <= 0.0:
		hp = 0.0
		_die()


func _die() -> void:
	dead = true
	alive = false
	visible = false
	collision_layer = 0
	collision_mask = 0
	velocity = Vector3.ZERO
	revive_timer = revive_wait
	died.emit()


func revive_full() -> void:
	dead = false
	alive = true
	visible = true
	collision_layer = 2
	collision_mask = 1
	hp = max_hp
	revive_timer = 0.0
	invuln_until = GameClock.game_seconds + 2.0
	if battlefield != null and battlefield.has_method("spawn_revive_effect"):
		battlefield.spawn_revive_effect(global_position)
	revived.emit()
	hp_changed.emit(hp, max_hp)


func tick_revive(d: float) -> bool:
	if not dead:
		return false
	revive_timer = maxf(0.0, revive_timer - d)
	if revive_timer <= 0.0:
		revive_full()
		return true
	return false


func hp_ratio() -> float:
	return hp / max_hp if max_hp > 0.0 else 0.0
