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
var _action_facing_until: float = -1.0
var _action_yaw: float = 0.0
var _skill_winding_up: bool = false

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
## 游龙刺：长枪战技命中后的短暂削韧加成窗口。
var poise_bonus_until: float = -1.0
## 重击分类：本次攻击对 Boss 的削韧倍率与有效窗口。
var poise_mult: float = 1.0
var poise_mult_until: float = -1.0
var fury_until: float = -1.0
var fury_cd_until: float = -1.0
var weapon_model: Node3D
var guard_until: float = -1.0
var blocking: bool = false
var dash_cd_until: float = -1.0
var shift_started_at: float = -1.0
var buffered_attack_until: float = -1.0
var buffered_skill_until: float = -1.0
var buffered_secondary_until: float = -1.0
## 弓：只能蓄力攻击——按住蓄力，松开射出；点按/不足最短蓄力不发射。
var bow_charging: bool = false
var bow_charge_start: float = -1.0
var buffered_bow_charge: float = -1.0
var _bow_full_cued: bool = false
## 弓的最短蓄力时间；低于此值松开视为取消，不再有“点按速射”。
const BOW_MIN_CHARGE_SECONDS := 0.35
## 弓的满蓄时间：伤害随按住时长线性提升，2 秒封顶。
const BOW_MAX_CHARGE_SECONDS := 2.0
## SOL-GS 技能片段的命中帧（30 FPS，见 animation_timing.json）。
## 伤害在动作命中帧结算，避免按下技能键瞬间出伤、动作还没挥到。
const SKILL_HIT_FRAMES := {
	"sword": 5,
	"spear": 5,
	"bow": 11,
	"firelance": 6,
	"miaodao": 7,
}
const SKILL_ANIM_FPS := 30.0
## Sol animation_timing.json 的普攻命中帧（30 FPS）；顺序对应 attack_1/2/3。
const ATTACK_HIT_FRAMES := {
	"sword": [4, 5, 5],
	"spear": [4, 5, 7],
	"miaodao": [4, 4, 6],
}
## 普攻动画播放倍速；命中帧要按同样倍速提前。
const MELEE_ANIM_SPEED := 1.45
const RANGED_ANIM_SPEED := 1.45
var undying_uses: int = 0
## 移动端：虚拟摇杆与触摸按钮状态。桌面端保持 false/默认值。
var mobile_controls: bool = false
## 掌机/手柄：没有鼠标指针，但保留键盘式按键输入；瞄准走自动锁定。
var auto_aim_input: bool = false
var touch_move: Vector2 = Vector2.ZERO
## 触屏摇杆输出做一阶平滑：去掉触摸采样跳变，同时保留跟手速度。
var _touch_move_smoothed: Vector2 = Vector2.ZERO
var touch_attack: bool = false
var touch_block: bool = false
var touch_sprint: bool = false
var _touch_attack_pressed: bool = false
var _touch_attack_released: bool = false
var aim_indicator: Node3D = null
var aim_reticle: MeshInstance3D = null
## 攻击/技能后短暂锁向鼠标，其余时间朝移动方向平滑转身（Gemini 手感建议 §八.5）。
var _aim_snap_until: float = -1.0
var block_indicator: MeshInstance3D = null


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
	# 主将体型 +25%：模型加载后 _build_body 会把 visual.scale 重置为 1，必须在此显式放大。
	scale_body(1.25)
	# SOL-GS-04~08 的新模型已把武器烘进角色网格；不要再外接武器，避免双武器。
	_build_aim_indicator()
	_build_block_indicator()
	collision_layer = 2
	collision_mask = 1
	sprint_speed_mult = float(hero_cfg.get("sprint_speed_mult", 1.6))
	revive_wait = float(hero_cfg.get("revive_wait", 25.0))
	skill_cd_total = float(weapon.get("skill", {}).get("cooldown", 9.0))
	# 开局 0.6 秒内忽略窗口初始化产生的鼠标事件，主将先保持模型 +Z 朝向敌潮。
	_aim_gate_until_ms = Time.get_ticks_msec() + 600
	_aim_snap_until = -1.0
	damage_reduction = float(Run.grants.get("hero_armor", 0.0))
	bow_charging = false
	bow_charge_start = -1.0
	buffered_bow_charge = -1.0
	_bow_full_cued = false
	undying_uses = 0
	poise_mult = 1.0
	poise_mult_until = -1.0
	mobile_controls = false
	touch_move = Vector2.ZERO
	touch_attack = false
	touch_block = false
	touch_sprint = false
	_touch_attack_pressed = false
	_touch_attack_released = false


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
	# 弓模型本身长轴已经是 Y，不能再套 -90° X，否则会横过来/朝向反。
	if weapon_id == "bow":
		# 弓长轴保持竖直，再用 Y 180° 把弓背/弓弦方向翻正。
		weapon_model.rotation_degrees = Vector3(-90.0, 180.0, 0.0)
	else:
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
	elif weapon_id == "miaodao":
		weapon_interval_mult -= float(Run.grants.get("miaodao_haste", 0.0))
		attack_range *= 1.0 + float(Run.grants.get("miaodao_range", 0.0))
	elif weapon_id == "firelance":
		weapon_interval_mult -= float(Run.grants.get("firelance_haste", 0.0))
	attack_interval = float(weapon.get("interval", 0.5)) * maxf(0.2, weapon_interval_mult) / maxf(0.2, 1.0 + Run.modifier("army_haste"))
	damage_reduction = float(Run.grants.get("hero_armor", 0.0))
	hp_changed.emit(hp, max_hp)


func think(d: float) -> void:
	if dead:
		return
	skill_cd = maxf(0.0, skill_cd - d)
	secondary_cd = maxf(0.0, secondary_cd - d)
	if camera != null:
		_update_aim()
	if bow_charging and model_instance != null:
		var held := GameClock.game_seconds - bow_charge_start
		if held >= 0.38 and model_instance.current_state != "draw_hold" and model_instance.has_animation("draw_hold"):
			model_instance.play("draw_hold", true)

	sprinting = false
	if auto_mode:
		blocking = false
		if block_indicator != null:
			block_indicator.visible = false
		_auto_think(d)
	else:
		_manual_think(d)
	# 疾跑是按住加速：攻击动作期间回到基础移动速度；举盾时减速。
	var attacking := GameClock.game_seconds - last_attack_time < 0.22
	speed_mult = sprint_speed_mult if sprinting and not attacking else 1.0
	if blocking:
		speed_mult *= 0.6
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


func should_face_move_direction() -> bool:
	# 手动模式由 _manual_think 统一处理“跑图朝移动、出手锁瞄准”，基类不再抢朝向。
	# 自动模式交给基类朝移动方向，保持原有 AI 观感。
	return auto_mode and GameClock.game_seconds >= _action_facing_until


func _lock_action_facing(yaw: float, duration: float) -> void:
	_action_yaw = yaw
	_action_facing_until = GameClock.game_seconds + duration
	rotation.y = yaw


## 掌机（Dora 吉祥机）：实体手柄操作，攻击方向自动锁定最近敌人。
func enable_handheld_aim() -> void:
	auto_aim_input = true
	reset_default_facing()


func enable_mobile_controls() -> void:
	mobile_controls = true
	_touch_move_smoothed = touch_move


func set_touch_move(value: Vector2) -> void:
	touch_move = value.limit_length(1.0)


func set_touch_attack(pressed: bool) -> void:
	if touch_attack == pressed:
		return
	touch_attack = pressed
	if pressed:
		_touch_attack_pressed = true
	else:
		_touch_attack_released = true


func cancel_touch_attack() -> void:
	touch_attack = false
	_touch_attack_pressed = false
	_touch_attack_released = false
	buffered_attack_until = -1.0
	buffered_bow_charge = -1.0
	_cancel_bow_charge()


func _cancel_bow_charge() -> void:
	if bow_charging:
		bow_charging = false
		bow_charge_start = -1.0
		_bow_full_cued = false
		if model_instance != null and not dead:
			model_instance.clear_attack_lock()
			model_instance.play("idle", true)


func set_touch_block(pressed: bool) -> void:
	touch_block = pressed


func set_touch_sprint(pressed: bool) -> void:
	touch_sprint = pressed


func _manual_think(d: float) -> void:
	var mv := touch_move if mobile_controls else InputAdapter.get_move_vector()
	if mobile_controls:
		var blend := 1.0 - exp(-26.0 * maxf(d, 0.001))
		_touch_move_smoothed = _touch_move_smoothed.lerp(touch_move, blend)
		if touch_move.is_zero_approx() and _touch_move_smoothed.length() < 0.04:
			_touch_move_smoothed = Vector2.ZERO
		mv = _touch_move_smoothed
	var basis := Basis.IDENTITY
	if camera != null:
		basis = camera.global_transform.basis
	_desired_dir = camera_relative_dir(mv, basis)
	if _desired_dir.length() > 1.0:
		_desired_dir = _desired_dir.normalized()
	var now := GameClock.game_seconds
	var touch_attack_pressed := _touch_attack_pressed
	var touch_attack_released := _touch_attack_released
	_touch_attack_pressed = false
	_touch_attack_released = false
	var held_now := (mobile_controls and touch_attack) if mobile_controls else InputAdapter.attack_held()
	var pressed_now := touch_attack_pressed if mobile_controls else InputAdapter.attack_pressed()
	# 有出手意图时锁向瞄准方向；否则跑图朝移动方向平滑转身，站立时仍可瞄准。
	if pressed_now or held_now or InputAdapter.action_just_pressed("skill") or InputAdapter.action_just_pressed("secondary"):
		_aim_snap_until = maxf(_aim_snap_until, now + 0.24)
	blocking = weapon_id == "sword" and ((mobile_controls and touch_block) if mobile_controls else InputAdapter.action_pressed("block")) and not dead
	if block_indicator != null:
		block_indicator.visible = blocking
	var snapping := blocking or bow_charging or now < _aim_snap_until
	if now < _action_facing_until:
		rotation.y = _action_yaw
	elif snapping and aim_dir.length() > 0.1:
		_face_toward(position + aim_dir)
	elif _desired_dir.length() > 0.05:
		_turn_toward(position + _desired_dir, d, 15.0)
	elif aim_dir.length() > 0.1:
		_face_toward(position + aim_dir)
	# 桌面 Shift 短按闪避、长按疾跑；移动端用独立按钮。
	if mobile_controls:
		sprinting = touch_sprint
		shift_started_at = -1.0
	else:
		var shift_held := InputAdapter.action_pressed("sprint")
		if InputAdapter.action_just_pressed("sprint"):
			shift_started_at = now
		if shift_held and shift_started_at >= 0.0 and now - shift_started_at >= 0.22:
			sprinting = true
		if InputMap.has_action("sprint") and Input.is_action_just_released("sprint") and shift_started_at >= 0.0:
			if now - shift_started_at <= 0.22:
				try_dash()
			shift_started_at = -1.0
		# 掌机 RB 独立闪避；RT 短按复用上面的“短按闪避”。
		if InputAdapter.action_just_pressed("dash"):
			try_dash()
	var can_act := true
	if battlefield != null and battlefield.has_method("can_accept_combat_input"):
		can_act = battlefield.can_accept_combat_input()
	if not can_act:
		return
	var attack_pressed := pressed_now
	var attack_held := held_now
	var attack_released := touch_attack_released if mobile_controls else InputAdapter.attack_released()
	# 0.18 秒预输入：冷却将结束时按下不吞键。举盾时不能攻击/放技能。
	if not blocking:
		if weapon_id == "bow":
			# 同一帧先松手又按住时，先结算上一轮蓄力。
			if mobile_controls and attack_pressed and attack_released and attack_held:
				_release_bow_charge()
				_start_bow_charge()
			else:
				if attack_pressed:
					_start_bow_charge()
				if attack_released:
					_release_bow_charge()
			if buffered_bow_charge >= 0.0 and attack_cd <= 0.0:
				var ratio := buffered_bow_charge
				buffered_bow_charge = -1.0
				attack_if_ready(ratio)
		else:
			if attack_pressed:
				buffered_attack_until = now + 0.18
			if attack_held or now < buffered_attack_until:
				attack_if_ready()
				if attack_cd <= 0.0:
					buffered_attack_until = -1.0
		if InputAdapter.action_just_pressed("skill"):
			buffered_skill_until = now + 0.18
		if now < buffered_skill_until and skill_cd <= 0.0:
			if try_skill():
				buffered_skill_until = -1.0
		if InputAdapter.action_just_pressed("secondary"):
			buffered_secondary_until = now + 0.18
		if now < buffered_secondary_until and secondary_cd <= 0.0:
			try_secondary()
			buffered_secondary_until = -1.0
	if bow_charging:
		_desired_dir *= 0.55
	_update_aim_indicator()


func _auto_think(d: float) -> void:
	_cancel_bow_charge()
	buffered_bow_charge = -1.0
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
	if mobile_controls:
		_auto_aim_at_enemy()
		return
	var viewport := get_viewport()
	if viewport == null:
		return
	var mouse := viewport.get_mouse_position()
	if _accept_mouse_motion(mouse):
		_aim_at_screen(mouse)
	elif auto_aim_input:
		# 掌机没有鼠标（吉祥机轨迹球未动）时自动锁定最近敌人。
		_auto_aim_at_enemy()


## 无鼠标模式的自动瞄准：最近敌人 → 移动方向 → 当前朝向。
func _auto_aim_at_enemy() -> void:
	if battlefield != null and hero_unit_alive():
		var auto_target: CombatUnit = battlefield.find_nearest_enemy(self, maxf(attack_range + 4.0, 8.0))
		if auto_target != null and is_instance_valid(auto_target):
			var to_target := auto_target.global_position - position
			to_target.y = 0.0
			if to_target.length() > 0.05:
				aim_dir = to_target.normalized()
			aim_point = auto_target.global_position + Vector3(0, 0.9, 0)
			return
		if _desired_dir.length() > 0.05:
			aim_dir = _desired_dir.normalized()
			aim_point = position + aim_dir * minf(attack_range, 8.0)
		else:
			aim_dir = Vector3(sin(rotation.y), 0.0, cos(rotation.y))
			aim_point = position + aim_dir * minf(attack_range, 8.0)


func hero_unit_alive() -> bool:
	return alive and not dead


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
		if _mouse_accum < 3.0:
			return false
		_mouse_armed = true
		return true
	if mouse.distance_to(_last_mouse) < 0.3:
		return false
	_last_mouse = mouse
	return true


func _aim_at_screen(mouse: Vector2) -> void:
	if camera == null:
		return
	# 无边框窗口/多屏时鼠标坐标可能落到视口外；夹到视口内，避免射线朝屏幕外导致攻击方向异常。
	var view := get_viewport().get_visible_rect()
	mouse = Vector2(
		clampf(mouse.x, view.position.x, view.end.x),
		clampf(mouse.y, view.position.y, view.end.y)
	)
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


func _start_bow_charge() -> void:
	if weapon_id != "bow" or dead or auto_mode or bow_charging or attack_cd > 0.0 or _skill_winding_up or GameClock.game_seconds < dash_until:
		return
	bow_charging = true
	bow_charge_start = GameClock.game_seconds
	_bow_full_cued = false
	if model_instance != null:
		model_instance.clear_attack_lock()
		if model_instance.has_animation("draw"):
			model_instance.play("draw", true)
		elif model_instance.has_animation("attack"):
			# 旧模型兜底：用慢放 attack 起手表现拉弓。
			model_instance.play("attack", true, 0.28)


func _release_bow_charge() -> void:
	if not bow_charging:
		return
	var held := GameClock.game_seconds - bow_charge_start
	bow_charging = false
	bow_charge_start = -1.0
	# 点按/蓄力不足：取消本次射击，不再保留“点按速射”。
	if held < BOW_MIN_CHARGE_SECONDS:
		buffered_bow_charge = -1.0
		_bow_full_cued = false
		if model_instance != null:
			model_instance.clear_attack_lock()
			model_instance.play("idle", true)
		return
	var ratio := clampf(held / BOW_MAX_CHARGE_SECONDS, 0.0, 1.0)
	if attack_cd > 0.0:
		buffered_bow_charge = ratio
		return
	attack_if_ready(ratio)


func attack_if_ready(charge_ratio: float = -1.0) -> void:
	if attack_cd > 0.0 or dead or _skill_winding_up or GameClock.game_seconds < dash_until:
		return
	# 玩家操作弓：没有蓄力参数就不出箭（阻止点按/外部误触发速射）；
	# 自动战斗的主将没有蓄力输入，统一按高蓄力箭处理。
	if weapon_id == "bow" and charge_ratio <= 0.0:
		if auto_mode:
			charge_ratio = 0.85
		else:
			return
	if battlefield != null and battlefield.has_method("consume_soul_tide") and battlefield.consume_soul_tide():
		battlefield.soul_tide_strike(position, rotation.y)
	var fire_haste: float = battlefield.burn_wind_attack_speed()
	if String(weapon.get("type", "melee")) == "melee":
		attack_cd = attack_interval / fire_haste
		if GameClock.game_seconds < fury_until:
			attack_cd *= 0.5
		last_attack_time = GameClock.game_seconds
		battlefield.notify_hero_attack()
		var now := GameClock.game_seconds
		combo_count = combo_count + 1 if now - combo_last_time <= 1.2 else 1
		combo_last_time = now
		var combo_hit := ((combo_count - 1) % 3) + 1
		var shield_bash := weapon_id == "sword" and combo_hit == 2
		AudioManager.play_sfx("attack_swing", -8.0 if combo_hit == 3 else -10.5, 0.86 if combo_hit == 3 else -1.0)
		if model_instance != null:
			var combo_anim := "attack_%d" % combo_hit
			model_instance.play(combo_anim if model_instance.has_animation(combo_anim) else "attack", true, MELEE_ANIM_SPEED)
		var arc := float(weapon.get("arc", 90.0)) + Run.weapon_modifier(weapon_id, "arc")
		var reach := attack_range
		var damage_value := attack_damage
		if GameClock.game_seconds < fury_until:
			damage_value *= 1.5
		if Run.grants.has("sword_harvest_next"):
			damage_value *= 1.3
			Run.grants.erase("sword_harvest_next")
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
		elif weapon_id == "miaodao":
			arc += float(Run.grants.get("miaodao_arc", 0.0))
			if combo_hit == 3:
				arc += 24.0
				reach += 0.35
		if weapon_id == "sword":
			guard_until = now + 0.22
		if combo_hit == 3:
			damage_value *= 1.25
			reach += 0.2
		var whirlwind := bool(Run.grants.get("whirlwind", false)) and combo_count >= 3
		if whirlwind:
			combo_count = 0
			arc = 360.0
			reach = attack_range * 1.35
			damage_value = attack_damage * 1.4
			battlefield.spawn_aoe_effect(position, reach, Color(0.95, 0.75, 0.35))
		poise_mult = 1.0
		if combo_hit == 3:
			poise_mult = 1.8
		elif shield_bash:
			poise_mult = 1.5
		elif weapon_id == "miaodao":
			poise_mult = 1.4
		elif weapon_id == "spear":
			poise_mult = 1.3
		poise_mult_until = now + 0.35
		var push_force := 1.65 if combo_hit == 3 else (1.15 if shield_bash else 0.55)
		if weapon_id == "spear" and Run.grants.has("spear_sweep"):
			push_force += 2.0
		var apply_trip := Run.grants.has("ctl_trip") and randf() < float(Run.grants.get("ctl_trip", 0.3))
		var line_reach := attack_range * 1.5 if bool(Run.grants.get("spear_line", false)) and weapon_id == "spear" else 0.0
		var hit_delay := _melee_hit_delay(combo_hit)
		pending_melee.append({
			"arc_query": true,
			"reach": reach,
			"arc": arc,
			"damage": damage_value,
			"minimum_lifesteal": 0.25 if whirlwind and Run.grants.has("blood_whirl") else 0.0,
			"combo_hit": combo_hit,
			"push_force": push_force,
			"ctl_trip": apply_trip,
			"spear_line_reach": line_reach,
			"spear_line_damage": attack_damage * 0.55,
			# 盾击第二段：低伤害但强削韧和短减速，体现盾面前顶。
			"slow_factor": 0.5 if shield_bash else 0.0,
			"slow_duration": 0.6 if shield_bash else 0.0,
			"time": hit_delay,
		})
		var fx_reach := reach * (1.12 if combo_hit == 3 else 1.0)
		if weapon_id == "spear":
			battlefield.spawn_spear_thrust(position, rotation.y, fx_reach)
		elif weapon_id == "miaodao":
			battlefield.spawn_miaodao_slash(position, rotation.y, fx_reach)
		else:
			battlefield.spawn_slash(position, rotation.y, fx_reach, Color(1.0, 0.66, 0.2), 8 if arc >= 350.0 else 5, arc)
		battlefield.spawn_impact(position + Vector3(sin(rotation.y), 0.6, cos(rotation.y)) * 1.6, Color(1.0, 0.62, 0.24), 0.16 if combo_hit == 3 else 0.12)
		if weapon_id == "sword" and (Run.grants.has("shura_slash") or (Run.grants.has("sword_qi") and combo_count % 2 == 0)):
			var qi_dir := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
			battlefield.spawn_projectile_ray(
				self, position + Vector3(0, 1.0, 0) + qi_dir * 0.6, qi_dir,
				attack_damage * 0.75, 32.0, 16.0, 0.32, 1, 0.0,
				Color(0.86, 0.32, 0.24), 1.1, [], false, {}, 0.0, 0.0, Projectile.BLADE_WAVE_MODEL
			)
		if weapon_id == "miaodao" and combo_hit == 3 and Run.grants.has("miaodao_pofeng"):
			var pofeng_dir := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
			battlefield.spawn_projectile_ray(
				self, position + Vector3(0, 0.9, 0) + pofeng_dir * 0.7, pofeng_dir,
				attack_damage * 0.9, 30.0, 17.0, 0.45, 3, 0.0,
				Color(0.92, 0.84, 0.62), 1.2, [], false, {}, 0.0, 0.0, Projectile.BLADE_WAVE_MODEL
			)
		if weapon_id == "spear" and Run.grants.has("dragon_charge"):
			var dragon_dir := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
			battlefield.spawn_projectile_ray(
				self, position + Vector3(0, 1.0, 0) + dragon_dir * 0.6, dragon_dir,
				attack_damage * 1.15, 34.0, 20.0, 0.4, 3, 0.0,
				Color(0.62, 0.82, 0.95), 1.2, [], false, {"knockback": 3.0}, 0.0, 0.0, Projectile.SPEAR_WAVE_MODEL
			)
		var lunge := 3.0 if weapon_id == "miaodao" else 2.0
		knockback_velocity += Vector3(sin(rotation.y), 0.0, cos(rotation.y)) * lunge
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
	var charged := weapon_id == "bow" and charge_ratio >= 0.0
	if charged:
		var ratio := clampf(charge_ratio, 0.0, 1.0)
		damage_mult *= lerpf(0.90, 1.90, ratio)
		speed_mult *= lerpf(1.10, 0.85, ratio)
		interval_mult *= lerpf(0.85, 1.40, ratio)
		size_mult *= lerpf(0.90, 1.25, ratio)
		if ratio >= 0.65:
			penetration = maxi(penetration, 2)
			heavy = true
	var direction := aim_dir
	poise_mult = 1.0
	if weapon_id == "firelance":
		poise_mult = 1.5
	elif charged and charge_ratio >= 0.65:
		poise_mult = 1.8
	poise_mult_until = GameClock.game_seconds + 1.2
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
	if Run.grants.has("ctl_trip") and randf() < float(Run.grants["ctl_trip"]):
		on_hit["ctl_trip"] = true
	attack_cd = attack_interval * interval_mult / fire_haste
	last_attack_time = GameClock.game_seconds
	battlefield.notify_hero_attack()
	var clip := "attack"
	var clip_speed := RANGED_ANIM_SPEED
	var hit_frame := 2.0 if weapon_id == "firelance" else 5.0
	if weapon_id == "bow" and not auto_mode and model_instance != null and model_instance.has_animation("release"):
		clip = "release"
		clip_speed = 1.0
		hit_frame = 2.0
	var shot_delay := 0.0
	if model_instance != null and model_instance.has_animation(clip):
		model_instance.play(clip, true, clip_speed)
		shot_delay = hit_frame / SKILL_ANIM_FPS / clip_speed
	_lock_action_facing(atan2(direction.x, direction.z), shot_delay)
	var arrow_damage := attack_damage * damage_mult
	var extra_arrows := int(Run.grants.get("multishot", 0))
	var scatter := weapon_id == "firelance" and bool(Run.grants.get("gunner_scatter", false))
	var release_shot := func() -> void:
		if dead or not is_instance_valid(battlefield) or battlefield.ended:
			return
		AudioManager.play_sfx("attack_gun" if weapon_id == "firelance" else "attack_bow", -8.0 if weapon_id == "firelance" else -10.0)
		var origin := position + Vector3(0, 1.2, 0) + direction * 0.35
		if scatter:
			# 三眼铳：三道 48% 短铳，总夹角 18°；同一目标最多中两道。
			var scatter_hits: Dictionary = {}
			for i in 3:
				var offset := deg_to_rad(9.0 * (float(i) - 1.0))
				var shot_dir := direction.rotated(Vector3.UP, offset)
				var shot: Projectile = battlefield.spawn_projectile_ray(
					self, origin, shot_dir, arrow_damage * 0.48, projectile_speed, attack_range,
					float(weapon.get("projectile_radius", 0.32)), penetration, 0.0,
					Color(1.0, 0.88, 0.5), 0.9, [1.0, 0.65, 0.45], false, on_hit,
					explosive_radius, explosive_ratio
				)
				if shot != null:
					shot.shared_hits = scatter_hits
					shot.max_shared_hits = 2
		elif extra_arrows > 0:
			# 矢如飞蝗：主箭保持 100%，额外两支各 55%。
			battlefield.spawn_projectile_ray(
				self, origin, direction, arrow_damage, projectile_speed * speed_mult,
				attack_range, float(weapon.get("projectile_radius", 0.32)) * size_mult, penetration, 0.0,
				Color(1.0, 0.9, 0.55) if not heavy else Color(0.72, 0.58, 0.34),
				size_mult, [1.0, 0.65, 0.45], heavy, on_hit, explosive_radius, explosive_ratio
			)
			for i in extra_arrows:
				var offset := deg_to_rad(7.0 * (float(i) + 1.0) * (1.0 if i % 2 == 0 else -1.0))
				var shot_dir := direction.rotated(Vector3.UP, offset)
				battlefield.spawn_projectile_ray(
					self, origin, shot_dir, arrow_damage * 0.55, projectile_speed * speed_mult,
					attack_range, float(weapon.get("projectile_radius", 0.32)), penetration, 0.0,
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
		if not auto_mode and not GameClock.is_strategy() and (weapon_id == "firelance" or (charged and charge_ratio >= 0.95)):
			battlefield.add_shake(0.035)
		_attack_animation()
	if shot_delay > 0.0:
		pending_melee.append({"time": shot_delay, "callback": release_shot})
	else:
		release_shot.call()


func _animate_walk(d: float) -> void:
	if visual == null:
		return
	# 蓄力时保持 draw/draw_hold，不被 walk/idle 覆盖。
	if bow_charging:
		return
	if model_instance != null:
		var moving := _desired_dir.length() > 0.05 and _travel_speed > 0.05
		var since_attack := GameClock.game_seconds - last_attack_time
		var attack_lock_window := 0.20 if moving else 0.38
		# 攻击生效窗口（0.12s）内保护挥砍动画；移动时在 0.20s 后允许取消后摇直接切入跑动。
		if since_attack < attack_lock_window:
			return
		if moving:
			model_instance.clear_attack_lock()
		var running := sprinting and moving and speed_mult >= sprint_speed_mult
		if running and model_instance.has_animation("run"):
			var speed_ratio := clampf(_travel_speed / maxf(0.1, move_speed * sprint_speed_mult), 0.2, 1.8)
			model_instance.play("run", false, speed_ratio)
		else:
			super._animate_walk(d)
		return
	super._animate_walk(d)


func _unhandled_input(event: InputEvent) -> void:
	if dead or auto_mode or mobile_controls:
		return
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if _accept_mouse_motion(motion.position):
			_aim_at_screen(motion.position)
		return
	if event is InputEventMouseButton:
		var mb := event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if battlefield != null and battlefield.has_method("can_accept_combat_input") and not battlefield.can_accept_combat_input():
					return
				if weapon_id == "bow":
					_start_bow_charge()
				else:
					buffered_attack_until = GameClock.game_seconds + 0.18
					attack_if_ready()
			elif weapon_id == "bow":
				_release_bow_charge()


func is_sprinting() -> bool:
	return sprinting


func has_secondary() -> bool:
	return Run.support_abilities.has("firepot")


func try_secondary() -> void:
	_aim_snap_until = maxf(_aim_snap_until, GameClock.game_seconds + 0.3)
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


## 朝目标方向平滑转身（run 状态），避免“侧身/倒退跑”的僵硬感。
func _turn_toward(point: Vector3, d: float, speed: float) -> void:
	var dir := _dir_to(point)
	if dir.length() < 0.01:
		return
	var target := atan2(dir.x, dir.z)
	rotation.y = lerp_angle(rotation.y, target, clampf(speed * d, 0.0, 1.0))
	_facing = rotation.y


func try_dash() -> void:
	var now := GameClock.game_seconds
	if dead or _skill_winding_up or now < dash_cd_until:
		return
	_cancel_bow_charge()
	pending_melee.clear()
	_action_facing_until = -1.0
	var dash_dir := _desired_dir if _desired_dir.length() > 0.1 else aim_dir
	if dash_dir.length() < 0.1:
		dash_dir = Vector3(sin(rotation.y), 0.0, cos(rotation.y))
	dash_dir = dash_dir.normalized()
	dash_cd_until = now + 1.8
	invuln_until = now + 0.25
	dash_until = now + 0.20
	knockback_velocity = dash_dir * 30.0
	if model_instance != null:
		model_instance.clear_attack_lock()
		if model_instance.has_animation("dash"):
			model_instance.play("dash", true, 1.4)
	if battlefield != null:
		battlefield.spawn_dash_afterimage(global_position, dash_dir)
		battlefield.add_shake(0.05)
	AudioManager.play_sfx("skill", -14.0)


func _build_block_indicator() -> void:
	block_indicator = MeshInstance3D.new()
	var shield_mesh := BoxMesh.new()
	shield_mesh.size = Vector3(1.05, 0.92, 0.08)
	block_indicator.mesh = shield_mesh
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.albedo_color = Color(0.45, 0.80, 0.96, 0.34)
	block_indicator.material_override = mat
	block_indicator.position = Vector3(0.0, 1.05, 0.72)
	block_indicator.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	block_indicator.visible = false
	add_child(block_indicator)


func _build_aim_indicator() -> void:
	aim_indicator = Node3D.new()
	aim_indicator.top_level = true
	aim_indicator.scale = Vector3(1.5, 1.0, 1.5)
	add_child(aim_indicator)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_color = Color(0.92, 0.78, 0.36, 0.42)
	for i in 2:
		var part := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.06, 0.012, 0.32)
		part.mesh = box
		part.material_override = mat
		part.position = Vector3(0, 0, 0.20 + float(i) * 0.26)
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		aim_indicator.add_child(part)
	var head := MeshInstance3D.new()
	var head_mesh := BoxMesh.new()
	head_mesh.size = Vector3(0.06, 0.012, 0.28)
	head.mesh = head_mesh
	head.material_override = mat
	head.position = Vector3(0.0, 0, 0.68)
	head.rotation.y = PI * 0.25
	head.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	aim_indicator.add_child(head)
	var head2 := head.duplicate() as MeshInstance3D
	head2.rotation.y = -PI * 0.25
	aim_indicator.add_child(head2)
	aim_reticle = MeshInstance3D.new()
	aim_reticle.top_level = true
	var torus := TorusMesh.new()
	torus.inner_radius = 0.35
	torus.outer_radius = 0.42
	torus.rings = 8
	torus.ring_segments = 32
	aim_reticle.mesh = torus
	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.albedo_color = Color(0.50, 0.88, 0.98, 0.72)
	aim_reticle.material_override = ring_mat
	aim_reticle.rotation.x = -PI * 0.5
	aim_reticle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(aim_reticle)


func _update_aim_indicator() -> void:
	if aim_indicator != null:
		aim_indicator.global_position = global_position + Vector3(0, 0.035, 0)
		if aim_dir.length() > 0.1:
			aim_indicator.rotation.y = atan2(aim_dir.x, aim_dir.z)
		elif _desired_dir.length() > 0.1:
			aim_indicator.rotation.y = atan2(_desired_dir.x, _desired_dir.z)
		else:
			aim_indicator.rotation.y = rotation.y
	if aim_reticle != null:
		aim_reticle.global_position = aim_point + Vector3(0, 0.04, 0)
		var show_reticle := not auto_mode and (is_ranged or has_secondary() or String(weapon.get("skill", {}).get("type", "")) == "chain_lightning")
		aim_reticle.visible = show_reticle
		var charge_ratio := 0.0
		if bow_charging:
			charge_ratio = clampf((GameClock.game_seconds - bow_charge_start) / BOW_MAX_CHARGE_SECONDS, 0.0, 1.0)
			if charge_ratio >= 0.99 and not _bow_full_cued:
				_bow_full_cued = true
				AudioManager.play_sfx("ui_click", -12.0, 1.45)
		var pulse := 0.12 * sin(Time.get_ticks_msec() * 0.018) if charge_ratio >= 0.99 else 0.0
		aim_reticle.scale = Vector3.ONE * (1.0 + charge_ratio * 0.55 + pulse)
		var ring_mat := aim_reticle.material_override as StandardMaterial3D
		if ring_mat != null:
			ring_mat.albedo_color = Color(0.50 + charge_ratio * 0.45, 0.88 - charge_ratio * 0.25, 0.98 - charge_ratio * 0.55, 0.72)


func _clamp_to_arena(point: Vector3) -> Vector3:
	if battlefield != null and battlefield.has_method("arena_clamp_point"):
		return battlefield.arena_clamp_point(point)
	return point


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
	point = _clamp_to_arena(position + offset)
	point.y = 0.4
	return point


func try_skill() -> bool:
	if skill_cd > 0.0 or dead:
		return false
	var now := GameClock.game_seconds
	if not pending_melee.is_empty() or now < dash_until:
		buffered_skill_until = maxf(buffered_skill_until, maxf(now, dash_until) + 0.18)
		return false
	_cancel_bow_charge()
	buffered_bow_charge = -1.0
	_aim_snap_until = maxf(_aim_snap_until, now + 0.3)
	var skill: Dictionary = weapon.get("skill", {})
	var skill_type := String(skill.get("type", "aoe"))
	skill_cd = float(skill.get("cooldown", 9.0)) * maxf(0.3, 1.0 + Run.modifier("skill_cooldown"))
	poise_mult = 2.0
	poise_mult_until = GameClock.game_seconds + 0.5
	if model_instance != null and model_instance.has_animation("skill"):
		model_instance.play("skill", true)
	if weapon_id == "spear":
		skill_cd = maxf(1.0, skill_cd - float(Run.grants.get("spear_skill_cd", 0.0)))
	elif weapon_id == "miaodao":
		skill_cd = maxf(1.0, skill_cd - float(Run.grants.get("thunder_cooldown", 0.0)))
	var power := float(skill.get("damage", 40.0)) * (1.0 + Run.modifier("hero_damage"))
	var radius := float(skill.get("radius", 4.0))
	var origin := position
	var effect_point := position
	var vfx_origin := position
	var facing := rotation.y
	var path_length := 0.0
	if skill_type == "dash":
		var dash_dir := aim_dir if aim_dir.length() > 0.1 else Vector3(sin(rotation.y), 0.0, cos(rotation.y))
		var distance := float(skill.get("distance", 8.0))
		var destination := _clamp_to_arena(position + dash_dir * distance)
		var path := destination - position
		path_length = Vector2(path.x, path.z).length()
		if path_length > 0.001:
			facing = atan2(path.x, path.z)
		origin = destination
		effect_point = destination
	elif skill_type == "rain" or skill_type == "chain_lightning" or weapon_id == "firelance":
		effect_point = _cast_point(18.0)
		var path := effect_point - position
		path_length = Vector2(path.x, path.z).length()
		if path_length > 0.001:
			facing = atan2(path.x, path.z)
	var delay := _skill_hit_delay()
	_lock_action_facing(facing, delay)
	var payload := {
		"skill_type": skill_type,
		"power": power,
		"radius": radius,
		"origin": origin,
		"effect_point": effect_point,
		"facing": facing,
		"chains": int(skill.get("chains", 3)) + int(Run.grants.get("thunder_chain_plus", 0)),
	}
	# 特效在起手时播放；真正的伤害、削韧与命中反馈延后到动作命中帧。
	if battlefield != null and battlefield.has_method("spawn_hero_skill_vfx"):
		var directional := skill_type == "dash" or skill_type == "chain_lightning"
		battlefield.spawn_hero_skill_vfx(weapon_id, vfx_origin if directional else effect_point, facing, radius, path_length)
	if delay <= 0.0:
		_resolve_skill_hit(payload)
	else:
		_skill_winding_up = true
		pending_melee.append({"time": delay, "callback": _resolve_skill_hit.bind(payload)})
	skill_state.emit(skill_cd, skill_cd_total)
	return true


func _skill_hit_delay() -> float:
	var frame := int(SKILL_HIT_FRAMES.get(weapon_id, 0))
	return float(frame) / SKILL_ANIM_FPS


func _melee_hit_delay(combo_hit: int) -> float:
	var frames: Array = ATTACK_HIT_FRAMES.get(weapon_id, [4, 4, 4])
	var index := clampi(combo_hit - 1, 0, frames.size() - 1)
	return maxf(0.02, float(frames[index]) / SKILL_ANIM_FPS / MELEE_ANIM_SPEED)


func _resolve_skill_hit(payload: Dictionary) -> void:
	_skill_winding_up = false
	if dead or not is_instance_valid(battlefield) or battlefield.ended:
		return
	var skill_type := String(payload.get("skill_type", "aoe"))
	var power := float(payload.get("power", 0.0))
	var radius := float(payload.get("radius", 4.0))
	var origin: Vector3 = payload.get("origin", position)
	var effect_point: Vector3 = payload.get("effect_point", position)
	var facing := float(payload.get("facing", rotation.y))
	var chains := int(payload.get("chains", 3))
	match skill_type:
		"dash":
			position = origin
			if weapon_id == "spear" and Run.grants.has("spear_poise"):
				poise_bonus_until = GameClock.game_seconds + 0.25
			invuln_until = GameClock.game_seconds + 0.2
			battlefield.aoe_damage(team, origin, power, radius, self)
		"rain":
			battlefield.aoe_damage(team, effect_point, power, radius, self)
		"chain_lightning":
			battlefield.chain_lightning(self, effect_point, power, chains)
		_:
			if weapon_id == "firelance":
				battlefield.explosion_damage(team, effect_point, power, radius, self)
			else:
				battlefield.aoe_damage(team, origin, power, radius, self)
	if Run.grants.has("skill_pull") and battlefield.has_method("pull_enemies"):
		battlefield.pull_enemies(origin, 4.0, 1.4)
	if Run.grants.has("tower_volley") and battlefield.has_method("trigger_tower_volley"):
		battlefield.trigger_tower_volley()
	if Run.grants.has("ars_volley") and battlefield.has_method("reset_tower_fire_cooldowns"):
		battlefield.reset_tower_fire_cooldowns()
	if Run.grants.has("army_volley") and battlefield.has_method("trigger_army_volley"):
		battlefield.trigger_army_volley()
	if Run.grants.has("skill_echo") and battlefield.has_method("spawn_soul_echo"):
		battlefield.spawn_soul_echo(origin, facing)
	if Run.grants.has("ctl_daze") and battlefield.has_method("control_burst"):
		battlefield.control_burst(effect_point, radius, float(Run.grants.get("ctl_daze_slow", 0.52)), float(Run.grants.get("ctl_daze_dur", 4.5)), float(Run.grants.get("ctl_daze_push", 3.0)))
	if Run.grants.has("blast_hero"):
		var blast_radius := float(Run.grants.get("blast_hero_radius", 3.9))
		battlefield.explosion_damage(team, effect_point, float(Run.grants.get("blast_hero_dmg", 80.0)), blast_radius, self)
		battlefield.spawn_aoe_effect(effect_point, battlefield.explosion_radius(team, blast_radius), Color(1.0, 0.55, 0.2))
	if battlefield.has_method("consume_soul_tide") and battlefield.consume_soul_tide():
		battlefield.soul_tide_strike(origin, facing)
	var effect_radius: float = battlefield.explosion_radius(team, radius) if weapon_id == "firelance" else radius
	battlefield.spawn_aoe_effect(effect_point, effect_radius, Color(0.95, 0.78, 0.35))
	AudioManager.play_sfx("skill", -3.0)
	battlefield.add_shake(0.12)


func receive_damage(amount: float, source: Node = null) -> void:
	if dead or not alive:
		return
	if GameClock.game_seconds < invuln_until:
		return
	amount *= 1.0 - clampf(damage_reduction, 0.0, 0.9)
	if weapon_id == "sword" and GameClock.game_seconds < guard_until:
		amount *= 0.88
	if weapon_id == "sword" and blocking and source is Node3D:
		var attacker := source as Node3D
		var to_attacker := attacker.global_position - global_position
		to_attacker.y = 0.0
		var forward := Vector3(sin(rotation.y), 0.0, cos(rotation.y))
		if to_attacker.length() > 0.01 and forward.dot(to_attacker.normalized()) > 0.2:
			amount *= 0.65
			if battlefield != null and battlefield.has_method("spawn_shield_block"):
				battlefield.spawn_shield_block(global_position + forward * 0.7 + Vector3(0, 1.0, 0), rotation.y)
	hp -= amount
	_hit_flash()
	hp_changed.emit(hp, max_hp)
	if hp <= 0.0:
		if Run.grants.has("val_undying") and undying_uses < 1:
			undying_uses += 1
			hp = max_hp * clampf(float(Run.grants.get("val_undying_hp", 0.6)), 0.1, 1.0)
			invuln_until = GameClock.game_seconds + 1.2
			if battlefield != null and battlefield.has_method("spawn_aoe_effect"):
				battlefield.spawn_aoe_effect(global_position, 3.0, Color(1.0, 0.78, 0.35))
			hp_changed.emit(hp, max_hp)
			return
		hp = 0.0
		_die()


func _die() -> void:
	dead = true
	pending_melee.clear()
	_skill_winding_up = false
	_action_facing_until = -1.0
	is_dead = true
	alive = false
	blocking = false
	if block_indicator != null:
		block_indicator.visible = false
	cancel_touch_attack()
	touch_block = false
	touch_sprint = false
	if not _begin_death_pose():
		visible = false
	collision_layer = 0
	collision_mask = 0
	velocity = Vector3.ZERO
	knockback_velocity = Vector3.ZERO
	dash_until = -1.0
	buffered_skill_until = -1.0
	buffered_secondary_until = -1.0
	revive_timer = revive_wait
	died.emit()


func revive_full() -> void:
	dead = false
	is_dead = false
	alive = true
	visible = true
	collision_layer = 2
	collision_mask = 1
	hp = max_hp
	revive_timer = 0.0
	_death_pose_left = 0.0
	_travel_speed = 0.0
	if model_instance != null:
		model_instance.reset_pose()
	invuln_until = GameClock.game_seconds + 2.0
	if battlefield != null and battlefield.has_method("spawn_revive_effect"):
		battlefield.spawn_revive_effect(global_position)
	revived.emit()
	hp_changed.emit(hp, max_hp)


func _end_death_pose() -> void:
	_death_pose_left = 0.0
	visible = false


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
