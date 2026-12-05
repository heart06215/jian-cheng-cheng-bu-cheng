class_name BossUnit
extends EnemyUnit
## 随机主将：独立体素模型 + 冲锋 / 召集援军两种特殊机制。

enum State { NORMAL, TELEGRAPH, CHARGING }

var boss_cfg: Dictionary = {}
var state: int = State.NORMAL
var state_timer: float = 0.0
var charge_cd: float = 4.0
var summon_cd: float = 8.0
var volley_cd: float = 6.0
var slam_cd: float = 6.0
var poison_cd: float = 7.0
var cannon_cd: float = 7.0
var mechanics: Array = []
var charge_dir: Vector3 = Vector3.ZERO
var _charge_tick: float = 0.0
var _charge_prev_position: Vector3 = Vector3.ZERO
## 一次冲锋内每个单位只结算一次，避免扫掠线段重叠/原地卡住时重复扣血。
var _charge_hit_ids: Dictionary = {}
var telegraph_node: Node3D = null
var charge_length: float = 12.0
## 韧性：蓄力/冲锋/齐射被重击打断；破防 3 秒，期间受到伤害 +35%。
var poise_max: float = 120.0
var poise: float = 120.0
var break_until: float = -1.0
var skill_damage_scale: float = 1.0
var _casting_until: float = -1.0
const BASIC_HIT_FRAMES := {
	"warlord_feng": 7,
	"strategist_liu": 8,
	"brute_tieniu": 10,
	"liu_xiang": 8,
	"he_zhaolong": 10,
}


func configure_boss(cfg: Dictionary, team_value: int, stats: Dictionary) -> void:
	boss_cfg = cfg
	enemy_id = String(cfg.get("id", "boss"))
	configure(stats, team_value)
	display_name = String(cfg.get("name", display_name))
	mechanics = cfg.get("mechanics", [])
	charge_cd = float(cfg.get("charge_interval", 9.0))
	summon_cd = float(cfg.get("summon_interval", 13.0))
	volley_cd = float(cfg.get("volley_interval", 8.5))
	slam_cd = float(cfg.get("slam_interval", 8.0))
	poison_cd = float(cfg.get("poison_interval", 8.0))
	cannon_cd = float(cfg.get("cannon_interval", 8.0))
	poise_max = maxf(1.0, float(cfg.get("poise", 120.0)))
	poise = poise_max


func _ability_max_range() -> float:
	return maxf(attack_range, float(boss_cfg.get("range", attack_range))) + 2.0


func _charge_max_range() -> float:
	return maxf(attack_range, float(boss_cfg.get("range", attack_range))) + 8.0


func _line_to_target() -> bool:
	if not _has_live_target():
		return false
	if battlefield == null or not battlefield.has_method("has_line_of_sight"):
		return true
	return battlefield.has_line_of_sight(global_position, target.global_position)


func _ability_target_valid(max_range: float) -> bool:
	if not _has_live_target():
		return false
	if _flat_distance_to(target.position) > max_range:
		return false
	return _line_to_target()


func _play_anim(anim: String, fallback: String = "attack", speed: float = 1.0) -> void:
	if model_instance == null:
		return
	if model_instance.has_animation(anim):
		model_instance.play(anim, true, speed)
	elif fallback != "" and model_instance.has_animation(fallback):
		model_instance.play(fallback, true, speed)


func _begin_cast(duration: float) -> void:
	_casting_until = GameClock.game_seconds + duration
	_desired_dir = Vector3.ZERO


func _play_cast(windup: String, release: String, fallback: String, duration: float, hit_frame: float) -> void:
	_begin_cast(duration)
	if model_instance == null or not model_instance.has_animation(windup) or not model_instance.has_animation(release):
		_play_anim(fallback)
		return
	var windup_time := duration * 0.5
	var windup_length := model_instance.animation_player.get_animation(windup).length
	_play_anim(windup, fallback, windup_length / windup_time)
	var release_speed := hit_frame / 30.0 / (duration - windup_time)
	pending_melee.append({"time": windup_time, "callback": _play_anim.bind(release, fallback, release_speed)})


## 冲锋扫掠：按“上一采样点 → 当前位置”结算，命中范围与直道预警一致；
## 同一次冲锋内用 _charge_hit_ids 去重，末端补扫时不会重复伤害。
func _charge_sweep_damage() -> void:
	if battlefield == null:
		return
	var from := _charge_prev_position
	var to := position
	_charge_prev_position = to
	var damage := float(boss_cfg.get("charge_damage", 40)) * skill_damage_scale
	var radius := float(boss_cfg.get("charge_radius", 3.0))
	if battlefield.has_method("aoe_damage_segment"):
		battlefield.aoe_damage_segment(team, from, to, damage, radius, self, null, _charge_hit_ids)
	else:
		battlefield.aoe_damage(team, position, damage, radius, self)


func think(d: float) -> void:
	if is_broken():
		_desired_dir = Vector3.ZERO
		return
	if state == State.TELEGRAPH:
		# 前摇期间目标死亡/退到墙后：取消这次锁定，不隔墙冲锋。
		if not _ability_target_valid(_charge_max_range()):
			state = State.NORMAL
			state_timer = 0.0
			speed_mult = 1.0
			charge_cd = 2.0
			battlefield.clear_charge_warning()
			if model_instance != null:
				model_instance.reset_pose()
			return
		state_timer -= d
		_desired_dir = Vector3.ZERO
		if state_timer <= 0.0:
			state = State.CHARGING
			state_timer = 1.1
			speed_mult = 2.4
			_charge_tick = 0.0
			_charge_prev_position = position
			_charge_hit_ids.clear()
			_play_anim("charge_run", "skill_a", 1.2)
			# 冲锋方向在前摇开始时已锁定，出招时不再重算
		return

	if state == State.CHARGING:
		state_timer -= d
		_charge_tick -= d
		_desired_dir = charge_dir
		if _charge_tick <= 0.0:
			_charge_tick = 0.35
			_charge_sweep_damage()
			battlefield.add_shake(0.25)
		if state_timer <= 0.0:
			# 补最后一小段：采样间隔为 0.35 秒，若结束时不再扫一次，直道末端会漏判。
			_charge_sweep_damage()
			state = State.NORMAL
			charge_cd = float(boss_cfg.get("charge_interval", 9.0))
			speed_mult = 1.0
			battlefield.clear_charge_warning()
		return

	charge_cd -= d
	summon_cd -= d
	volley_cd -= d
	slam_cd -= d
	poison_cd -= d
	cannon_cd -= d
	if GameClock.game_seconds < _casting_until or not pending_melee.is_empty():
		_desired_dir = Vector3.ZERO
		return
	if state == State.NORMAL and (not _has_live_target() or not _line_to_target()):
		_advance_to_wall()
		return
	if state == State.NORMAL:
		if "charge" in mechanics and charge_cd <= 0.0 and _ability_target_valid(_charge_max_range()):
			state = State.TELEGRAPH
			state_timer = 0.85
			charge_dir = _dir_to(target.position)
			if charge_dir.length() < 0.01:
				charge_dir = Vector3(0, 0, 1)
			_face_toward(position + charge_dir)
			_desired_dir = Vector3.ZERO
			var warning_radius := float(boss_cfg.get("charge_radius", 3.0))
			var warning_length := move_speed * 2.4 * 1.1
			battlefield.show_charge_warning(position, charge_dir, warning_radius, warning_length)
			charge_length = warning_length
			_play_anim("charge_windup", "skill_a")
			if visual != null:
				# 冲锋前摇只做一次性鼓胀，必须回到归一后的基准体型，不能逐次叠加。
				var base := base_visual_scale
				visual.scale = base * 1.18
				var t := create_tween()
				t.tween_property(visual, "scale", base, 0.8)
			return
		if "volley" in mechanics and volley_cd <= 0.0 and _ability_target_valid(_ability_max_range()):
			volley_cd = float(boss_cfg.get("volley_interval", 8.5))
			_volley()
			return
		if "slam" in mechanics and slam_cd <= 0.0:
			slam_cd = float(boss_cfg.get("slam_interval", 8.0))
			_slam()
			return
		if "poison" in mechanics and poison_cd <= 0.0 and _ability_target_valid(_ability_max_range()):
			poison_cd = float(boss_cfg.get("poison_interval", 8.0))
			_poison()
			return
		if "cannon" in mechanics and cannon_cd <= 0.0 and _ability_target_valid(_ability_max_range()):
			cannon_cd = float(boss_cfg.get("cannon_interval", 8.0))
			_cannon()
			return
		if "summon" in mechanics and summon_cd <= 0.0:
			summon_cd = float(boss_cfg.get("summon_interval", 13.0))
			_play_anim("summon", "skill_b")
			var summon_delay := 19.0 / 30.0
			_begin_cast(summon_delay)
			pending_melee.append({"time": summon_delay, "callback": _summon})
			return
	super.think(d)


## Boss 普通近战复用英雄的“面向 + 范围挥砍 + 刀光”表现；远程 Boss 仍走弹道。
func attack_if_ready() -> void:
	if attack_cd > 0.0 or is_dead or not alive:
		return
	if is_ranged:
		super.attack_if_ready()
		return
	if target == null or not is_instance_valid(target) or not target.alive:
		return
	attack_cd = attack_interval
	var animation_speed := 1.1
	if model_instance != null:
		model_instance.play("attack", true, animation_speed)
	var delay := _basic_attack_hit_delay(animation_speed)
	pending_melee.append({"time": delay, "callback": _resolve_basic_attack.bind(rotation.y)})


func _basic_attack_hit_delay(animation_speed: float = 1.0) -> float:
	return float(BASIC_HIT_FRAMES.get(enemy_id, 8)) / 30.0 / animation_speed


func _resolve_basic_attack(facing: float) -> void:
	var forward := Vector3(sin(facing), 0.0, cos(facing))
	var hit_point := global_position + forward * attack_range * 0.55
	battlefield.aoe_damage(team, hit_point, attack_damage, attack_range * 0.9, self)
	if battlefield.has_method("spawn_slash"):
		battlefield.spawn_slash(global_position, facing, attack_range * 1.35, Color(0.92, 0.34, 0.22), 7, 115.0)
	if battlefield.has_method("add_shake"):
		battlefield.add_shake(0.06)


func is_broken() -> bool:
	return GameClock.game_seconds < break_until


func receive_damage(amount: float, source: Node = null) -> void:
	if is_dead or not alive:
		return
	var incoming := amount * (1.35 if is_broken() else 1.0)
	var before := hp
	super.receive_damage(incoming, source)
	var lost := maxf(0.0, before - hp)
	if lost <= 0.001 or is_broken() or not alive:
		return
	var poise_hit := lost * (0.28 if source is HeroUnit else 0.14)
	if source is TowerSlot:
		poise_hit *= 0.7
	poise_hit *= 1.0 + Run.modifier("boss_poise_damage")
	if source is HeroUnit:
		var attacker := source as HeroUnit
		if GameClock.game_seconds <= attacker.poise_mult_until:
			poise_hit *= attacker.poise_mult
		if attacker.weapon_id == "firelance" and Run.grants.has("firelance_iron"):
			poise_hit *= 1.25
		if attacker.weapon_id == "spear" and Run.grants.has("spear_poise") and GameClock.game_seconds <= attacker.poise_bonus_until:
			poise_hit *= 1.25
	poise = maxf(0.0, poise - poise_hit)
	if poise > 0.0:
		return
	break_until = GameClock.game_seconds + 3.0
	poise = poise_max
	state = State.NORMAL
	state_timer = 0.0
	speed_mult = 1.0
	_casting_until = -1.0
	pending_melee.clear()
	if model_instance != null:
		model_instance.play("hit", true)
	if battlefield != null:
		if battlefield.has_method("clear_charge_warning"):
			battlefield.clear_charge_warning()
		if battlefield.has_method("clear_pending_aoe"):
			battlefield.clear_pending_aoe(self)
		if battlefield.has_method("spawn_boss_break"):
			battlefield.spawn_boss_break(global_position, 3.2)
		elif battlefield.has_method("spawn_aoe_effect"):
			battlefield.spawn_aoe_effect(global_position, 3.2, Color(1.0, 0.72, 0.30))
		if Run.grants.has("break_shock") and battlefield.has_method("boss_break_shock"):
			battlefield.boss_break_shock(global_position, 4.5, self)
		battlefield.add_shake(0.22)
		if battlefield.hud != null:
			battlefield.hud.show_toast("敌将破防！趁势猛攻！")
	GameClock.hitstop(0.045)


func die() -> void:
	super.die()
	if battlefield != null:
		if battlefield.has_method("clear_charge_warning"):
			battlefield.clear_charge_warning()
		if battlefield.has_method("clear_pending_aoe"):
			battlefield.clear_pending_aoe(self)


func _volley() -> void:
	if not _ability_target_valid(_ability_max_range()):
		return
	var aim: Node3D = target
	var point := global_position + Vector3(0, 0, -8)
	if aim != null:
		point = aim.global_position
	var duration := 0.85
	_play_cast("volley_windup", "volley_release", "skill_b", duration, 16.0)
	battlefield.delayed_aoe(point, float(boss_cfg.get("volley_radius", 5.0)), float(boss_cfg.get("volley_damage", 30)) * skill_damage_scale, duration, team, self, "volley")


func _slam() -> void:
	var duration := 0.65
	_play_cast("slam_windup", "slam_impact", "skill_a", duration, 10.0)
	battlefield.spawn_boss_vfx("slam", global_position, float(boss_cfg.get("slam_radius", 5.0)))
	battlefield.delayed_aoe(global_position, float(boss_cfg.get("slam_radius", 5.0)), float(boss_cfg.get("slam_damage", 55)) * skill_damage_scale, duration, team, self, "slam")
	battlefield.add_shake(0.2)


func _poison() -> void:
	if not _ability_target_valid(_ability_max_range()):
		return
	var aim: Node3D = target
	var point := global_position + Vector3(0, 0, -6)
	if aim != null:
		point = aim.global_position
	var duration := 0.8
	_begin_cast(duration)
	_play_anim("poison_cast", "skill_a", 14.0 / 30.0 / duration)
	battlefield.spawn_boss_vfx("poison", point, float(boss_cfg.get("poison_radius", 4.2)))
	battlefield.delayed_aoe(point, float(boss_cfg.get("poison_radius", 4.2)), float(boss_cfg.get("poison_damage", 28)) * skill_damage_scale, duration, team, self, "poison")


func _cannon() -> void:
	if not _ability_target_valid(_ability_max_range()):
		return
	var aim: Node3D = target
	var point := global_position + Vector3(0, 0, -8)
	if aim != null:
		point = aim.global_position
	var duration := 0.85
	_play_cast("cannon_windup", "cannon_fire", "skill_a", duration, 16.0)
	battlefield.spawn_boss_vfx("cannon", point, float(boss_cfg.get("cannon_radius", 4.5)))
	battlefield.delayed_aoe(point, float(boss_cfg.get("cannon_radius", 4.5)), float(boss_cfg.get("cannon_damage", 60)) * skill_damage_scale, duration, team, self, "cannon")
	battlefield.add_shake(0.18)


func _summon() -> void:
	var unit_type := String(boss_cfg.get("summon_type", "grunt"))
	var count := int(boss_cfg.get("summon_count", 5))
	var rng: RandomNumberGenerator = null
	if battlefield != null and battlefield.get("rng") != null:
		rng = battlefield.rng
	battlefield.spawn_aoe_effect(position, 4.5, Color(0.9, 0.25, 0.2))
	for i in count:
		var offset := Vector3.ZERO
		if rng != null:
			offset = Vector3(rng.randf_range(-4.0, 4.0), 0.0, rng.randf_range(-3.0, 3.0))
		else:
			offset = Vector3(randf_range(-4.0, 4.0), 0.0, randf_range(-3.0, 3.0))
		battlefield.spawn_enemy_at(unit_type, position + offset)
