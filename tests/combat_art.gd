extends Node3D
## Player-visible equipment and combat effects through the runtime scene loaders.

const WEAPON_SKILLS := {
	"sword": "whirlwind", "spear": "spear_dash", "bow": "arrow_rain",
	"firelance": "thunder_crash", "miaodao": "five_thunder",
}
const TOWER_SHOTS := {
	"spear_tower": "arrow.glb", "bow_tower": "tower_bolt.tscn",
	"cannon_tower": "proj_cannonball.glb", "firelance_tower": "proj_bullet.glb",
}

var passed := 0
var failed := 0
var capture := "--art-preview" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless"
var battle: Node3D


func _ready() -> void:
	Meta.qa_mode = true
	Meta.cheat_mode = false
	if capture:
		DirAccess.make_dir_recursive_absolute("res://.screenshots/combat_art")
	for low: bool in [false, true]:
		Platform.force_mobile = low
		Meta.quality = "low" if low else "high"
		Meta.reduced_vfx = low
		Run.start(Content.chapter("ch01"), 1901)
		Economy.setup(Run.chapter, 0.0, 0.0)
		battle = preload("res://scenes/battle/battle.tscn").instantiate()
		add_child(battle)
		battle.waves_enabled = false
		battle.boss_director.spawned = true
		battle.set_process(false)
		battle.hero_unit.hide()
		battle.hero_unit.set_physics_process(false)
		if capture:
			battle.camera_layer.hide()
		GameClock.set_strategy(low)
		await _test_heroes(low)
		await _test_towers(low)
		await _test_boss_warnings(low)
		_test_movement_and_revive()
		_test_wall_attack_animation()
		_test_boss_cast_clock()
		battle.free()
		await get_tree().process_frame
	Platform.force_mobile = false
	AudioManager.stop_all()
	await get_tree().create_timer(0.2).timeout
	AudioManager.shutdown()
	CombatUnit.clear_material_cache()
	await get_tree().create_timer(0.15).timeout
	print("战斗美术回归：%d 通过，%d 失败" % [passed, failed])
	get_tree().quit(1 if failed else 0)


func _test_heroes(low: bool) -> void:
	for weapon: String in WEAPON_SKILLS:
		var hero := HeroUnit.new()
		hero.battlefield = battle
		hero.prefer_low_model = low
		hero.setup_hero(weapon)
		add_child(hero)
		hero.set_physics_process(false)
		hero.global_position = Vector3(2, 0, 6)
		hero.aim_point = hero.global_position + Vector3(0, 0, 6)
		var model := hero.model_instance
		var path_stem := "hero" if weapon == "sword" else "hero_with_" + weapon
		var expected := path_stem + ("_lod1.glb" if low else ".glb")
		_check(model != null and model.full_model.scene_file_path.ends_with(expected) and _has_bound_geometry(model.full_model, &"weapon_r"),
			"%s/%s 使用指定角色模型，武器骨骼带有实际蒙皮几何" % [weapon, Meta.quality])
		if not low:
			_check(model != null and model.lod1_model != null and _has_bound_geometry(model.lod1_model, &"weapon_r"), weapon + " 切远景仍有武器")
		_check(model != null and model.has_animation("skill") and model.has_animation("dash"), weapon + " 技能和闪避动画接入")
		_test_attack_frames(hero)
		battle.vfx_budget = 0
		battle.critical_vfx_budget = 4
		if weapon == "miaodao":
			hero.aim_point = hero.global_position + Vector3(6, 0, 0)
		hero.try_skill()
		var effect := _find_scene(battle, "vfx_skill_%s%s.glb" % [WEAPON_SKILLS[weapon], "_lod1" if low else ""])
		_check(effect != null and _has_visible_geometry(effect), weapon + " 普通特效预算耗尽后仍有可见专属技能")
		if effect != null:
			if weapon == "miaodao":
				_check(is_equal_approx(hero.rotation.y, PI / 2.0) and is_equal_approx(effect.global_position.x, hero.global_position.x + 3.0), "五雷正法面向瞄准点，电弧从主将延伸至目标")
			var player := effect.find_child("AnimationPlayer", true, false) as AnimationPlayer
			_check(player != null and is_equal_approx(player.speed_scale, 0.25 if low else 1.0), weapon + " 技能特效跟随战斗时钟")
			if low and weapon == "sword":
				var clock := effect.get_node_or_null("ActiveEffectClock")
				var remaining := float(clock.remaining) if clock != null else 0.0
				GameClock.set_modal_pause(true)
				if clock != null:
					clock._process(1.0)
				_check(clock != null and player != null and is_equal_approx(clock.remaining, remaining)
					and player.speed_scale == 0.0, "暂停时主动技动画和清理计时都暂停")
				GameClock.set_modal_pause(false)
			if capture and player != null:
				player.seek(minf(hero._skill_hit_delay(), player.current_animation_length * 0.8), true)
				player.pause()
				if model != null and model.animation_player != null:
					model.animation_player.seek(hero._skill_hit_delay(), true)
				await _capture(Meta.quality + "_skill_" + weapon, hero.position + Vector3(0, 0, 3))
			effect.free()
		hero._tick_pending_attacks(hero._skill_hit_delay())
		await _test_melee_card_visual(hero)
		hero.free()


func _test_attack_frames(hero: HeroUnit) -> void:
	var frames: Dictionary = {
		"sword": [4, 5, 5],
		"spear": [4, 5, 7],
		"miaodao": [4, 4, 6],
	}
	if frames.has(hero.weapon_id):
		for i in 3:
			hero.combo_count = i
			hero.combo_last_time = GameClock.game_seconds
			hero.attack_cd = 0.0
			hero.attack_if_ready()
			var clip := "attack_%d" % (i + 1)
			var expected := float(frames[hero.weapon_id][i]) / 30.0 / HeroUnit.MELEE_ANIM_SPEED
			_check(hero.model_instance.current_state == clip and is_equal_approx(float(hero.pending_melee[0]["time"]), expected), "%s %s 在指定命中帧结算" % [hero.weapon_id, clip])
			hero._tick_pending_attacks(expected)
		return

	var is_bow := hero.weapon_id == "bow"
	var clip := "release" if is_bow else "attack"
	var delay := 2.0 / 30.0 / (1.0 if is_bow else HeroUnit.RANGED_ANIM_SPEED)
	var count: int = battle.projectiles.size()
	hero.attack_cd = 0.0
	hero.attack_if_ready(1.0 if is_bow else -1.0)
	_check(hero.model_instance.current_state == clip and battle.projectiles.size() == count, hero.weapon_id + " 起手动作先于弹体")
	GameClock.set_modal_pause(true)
	hero._physics_process(1.0)
	GameClock.set_modal_pause(false)
	hero._tick_pending_attacks(delay - 0.01)
	_check(battle.projectiles.size() == count, hero.weapon_id + " 暂停及击发帧前不生成弹体")
	hero._tick_pending_attacks(0.01)
	_check(battle.projectiles.size() == count + 1, hero.weapon_id + " 击发帧生成弹体")
	if battle.projectiles.size() > count:
		battle.projectiles.back().free()
		battle._prune_projectiles()
	hero.attack_cd = 0.0
	hero.attack_if_ready(1.0 if is_bow else -1.0)
	hero.try_dash()
	hero._tick_pending_attacks(delay)
	_check(battle.projectiles.size() == count and hero.model_instance.current_state == "dash", hero.weapon_id + " 击发前闪避会取消待发弹体")
	hero.dash_until = -1.0


func _test_movement_and_revive() -> void:
	var hero: HeroUnit = battle.hero_unit
	hero.enable_mobile_controls()
	hero.rotation.y = 0.0
	hero.aim_dir = Vector3.BACK
	hero.set_touch_move(Vector2.RIGHT)
	hero._manual_think(0.16)
	var forward := Vector3(sin(hero.rotation.y), 0, cos(hero.rotation.y))
	_check(forward.dot(hero._desired_dir.normalized()) > 0.9, "触屏走路朝向摇杆，保留独立瞄准方向")
	hero.set_touch_attack(true)
	hero.attack_cd = 10.0
	hero._manual_think(0.16)
	_check(is_zero_approx(hero.rotation.y), "触屏攻击回到瞄准方向")

	battle._spawn_ally("spear", Vector3(0, 0, 4))
	var ally: AllyUnit = battle.allies.back()
	ally.set_physics_process(false)
	ally.die()
	_check(ally.visible and ally.model_instance.current_state == "death", "友军倒地播放真实死亡动作")
	GameClock.set_modal_pause(true)
	ally._physics_process(5.0)
	_check(ally.visible, "暂停时倒地演出保持在当前帧")
	GameClock.set_modal_pause(false)
	ally._physics_process(0.5)
	_check(ally.visible, "死亡演出播完前保留角色")
	ally.revive_full()
	_check(ally.visible and ally.model_instance.current_state == "idle", "复活从倒地姿势切回待机")
	ally._desired_dir = Vector3.BACK
	ally._travel_speed = ally.move_speed
	ally._animate_walk(0.016)
	var player := ally.model_instance._active_player()
	player.seek(0.2, true)
	ally._travel_speed = ally.move_speed * 0.5
	ally._animate_walk(0.016)
	_check(ally.model_instance.current_state == "walk" and is_equal_approx(player.current_animation_position, 0.2) and is_equal_approx(ally.model_instance.playback_mult, 0.5), "友军减速时脚步降速，保留步态相位")
	ally._travel_speed = 0.0
	ally._animate_walk(0.016)
	_check(ally.model_instance.current_state == "idle", "被障碍挡停后停止原地走路")
	battle.allies.erase(ally)
	ally.free()


func _test_wall_attack_animation() -> void:
	battle.spawn_enemy_at("ram", Vector3(0, 0, -15), 0.0)
	var ram: EnemyUnit = battle.enemies.back()
	ram.set_physics_process(false)
	ram.global_position = ram.wall_point
	var wall_hp: float = battle.defense.hp
	ram.attack_wall()
	_check(ram.model_instance.current_state == "attack" and is_equal_approx(float(battle.defense.hp), wall_hp), "攻城槌接触城墙后先播放攻城动作")
	ram._tick_pending_attacks(0.59)
	_check(is_equal_approx(float(battle.defense.hp), wall_hp), "攻城槌命中前不扣城防")
	ram._tick_pending_attacks(0.01)
	_check(battle.defense.hp < wall_hp, "攻城槌撞击时扣城防")
	battle.enemies.erase(ram)
	ram.free()


func _test_boss_cast_clock() -> void:
	var strategy := GameClock.is_strategy()
	GameClock.set_strategy(true)
	battle.spawn_boss(Content.boss("he_zhaolong"))
	var boss: BossUnit = battle.boss
	boss.set_physics_process(false)
	boss._slam()
	_check(boss.model_instance.current_state == "slam_windup", "主将震地起手切到蓄力动作")
	boss.receive_damage(1.0, battle.hero_unit)
	_check(boss.model_instance.current_state == "slam_windup", "普通受击保留主将的蓄力动作")
	boss._tick_pending_attacks(GameClock.game_delta(0.6))
	_check(boss.model_instance.current_state == "slam_windup", "战略模式按战斗时间推进主将蓄力")
	GameClock.set_modal_pause(true)
	boss._tick_pending_attacks(GameClock.game_delta(2.0))
	_check(boss.model_instance.current_state == "slam_windup", "暂停期间不提前切到震地命中")
	GameClock.set_modal_pause(false)
	boss._tick_pending_attacks(GameClock.game_delta(0.8))
	_check(boss.model_instance.current_state == "slam_impact", "到达指定战斗时间才接震地命中动作")
	boss.poise = 0.001
	boss.receive_damage(10.0, battle.hero_unit)
	_check(boss.is_broken() and boss.model_instance.current_state == "hit" and battle.pending_aoe.is_empty(), "破防打断动作，并移除未命中的震地")
	battle.enemies.erase(boss)
	battle.boss = null
	boss.free()
	GameClock.set_strategy(strategy)


func _test_melee_card_visual(hero: HeroUnit) -> void:
	var grant := String({"sword": "shura_slash", "spear": "dragon_charge", "miaodao": "miaodao_pofeng"}.get(hero.weapon_id, ""))
	if grant.is_empty():
		return
	Run.grants[grant] = true
	hero.combo_count = 2
	hero.combo_last_time = GameClock.game_seconds
	hero.attack_cd = 0.0
	hero.attack_if_ready()
	var shot: Projectile = battle.projectiles.back() as Projectile if not battle.projectiles.is_empty() else null
	var expected := Projectile.SPEAR_WAVE_MODEL if hero.weapon_id == "spear" else Projectile.BLADE_WAVE_MODEL
	var visual := _find_scene(shot, expected.get_file()) if shot != null else null
	_check(visual != null and _has_visible_geometry(visual), hero.weapon_id + " 的卡牌弹体使用实际枪风或刀气")
	if shot != null:
		if capture and Meta.quality == "low":
			shot.set_physics_process(false)
			shot.global_position += shot.direction * 3.0
			await _capture("low_card_" + hero.weapon_id, hero.position + Vector3(0, 0, 2))
		shot.free()
		battle._prune_projectiles()
	Run.grants.erase(grant)


func _test_towers(low: bool) -> void:
	for type_id: String in TOWER_SHOTS:
		for material: String in Run.TOWER_DEFENSE_ORDER:
			var tower := TowerSlot.new()
			battle.add_child(tower)
			tower.position = Vector3(0, 0, 9)
			tower.setup(battle, 0, type_id, material)
			tower.set_process(false)
			_check(tower.model != null and tower.model.full_model.scene_file_path.contains("_" + material)
				and _has_visible_geometry(tower.model.full_model), "%s/%s/%s 塔身使用对应可见模型" % [type_id, material, Meta.quality])
			if type_id == "spear_tower":
				_check(tower.archer_model != null and _has_visible_geometry(tower.archer_model.full_model), material + " 弓箭塔有驻守弓箭手")
			elif type_id == "bow_tower":
				_check(tower.loaded_bolt != null and _has_visible_geometry(tower.loaded_bolt), material + " 弩箭塔待机有装填箭")
				if capture and low and material == "wood":
					await _capture("low_crossbow_loaded", tower.position + Vector3(0, 2.0, 2.0))
			if material == "wood":
				battle.spawn_enemy_at("grunt", Vector3(0, 0, 20))
				var foe := battle.enemies.back() as CombatUnit
				foe.set_physics_process(false)
				var before: int = battle.projectiles.size()
				tower.force_fire()
				var shot: Projectile = battle.projectiles.back() as Projectile if battle.projectiles.size() > before else null
				var visual := _find_scene(shot, TOWER_SHOTS[type_id]) if shot != null else null
				_check(visual != null and _has_visible_geometry(visual), type_id + " 发射时为正确可见弹体")
				if shot != null:
					if capture and low:
						shot.set_physics_process(false)
						shot.global_position += shot.direction * 2.4
						await _capture("low_shot_" + type_id, tower.position + Vector3(0, 2.0, 2.0))
					shot.free()
					battle._prune_projectiles()
				battle.enemies.erase(foe)
				foe.free()
			tower.free()


func _test_boss_warnings(low: bool) -> void:
	var point := Vector3(0, 0, 14)
	battle.vfx_budget = 0
	for kind: String in ["poison", "cannon", "slam", "volley", "charge"]:
		var warning: Node3D
		if kind == "charge":
			battle.show_charge_warning(point, Vector3.FORWARD, 1.8, 9.0)
			warning = battle.charge_warning
		else:
			battle.delayed_aoe(point, 4.0, 120.0, 1.0, CombatUnit.Team.ENEMY, battle.hero_unit, kind)
			warning = battle.pending_aoe.back()["node"] as Node3D
		_check(warning != null and warning.scene_file_path.ends_with("vfx_boss_telegraph_" + kind + ".glb")
			and _has_visible_geometry(warning), kind + " 的正式范围预警在低特效和预算满时也显示")
		if capture and low and warning != null:
			await _capture("low_warning_" + kind, point)
		if kind == "charge":
			battle.clear_charge_warning()
		else:
			battle.clear_pending_aoe(battle.hero_unit)
		await get_tree().process_frame


func _find_scene(root: Node, suffix: String) -> Node3D:
	for node: Node3D in root.find_children("*", "Node3D", true, false):
		if node.scene_file_path.ends_with(suffix):
			return node
	return null


func _meshes(root: Node3D) -> Array[MeshInstance3D]:
	var meshes: Array[MeshInstance3D] = []
	if root is MeshInstance3D:
		meshes.append(root as MeshInstance3D)
	for mesh: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		meshes.append(mesh)
	return meshes


func _has_visible_geometry(root: Node3D) -> bool:
	for instance in _meshes(root):
		if not instance.is_visible_in_tree() or instance.mesh == null:
			continue
		var extent := instance.get_aabb().size
		if extent.x * extent.y + extent.y * extent.z + extent.x * extent.z > 0.00001:
			return true
	return false


func _has_bound_geometry(root: Node3D, bone: StringName) -> bool:
	for instance in _meshes(root):
		if instance.mesh == null or instance.skin == null:
			continue
		var skeleton := instance.get_node_or_null(instance.skeleton) as Skeleton3D
		if skeleton == null:
			continue
		var bone_index := skeleton.find_bone(bone)
		if bone_index < 0:
			continue
		for bind in instance.skin.get_bind_count():
			if instance.skin.get_bind_name(bind) != bone and instance.skin.get_bind_bone(bind) != bone_index:
				continue
			for surface in instance.mesh.get_surface_count():
				var arrays := instance.mesh.surface_get_arrays(surface)
				if arrays[Mesh.ARRAY_BONES] == null or arrays[Mesh.ARRAY_WEIGHTS] == null:
					continue
				var joints: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
				var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
				for index in joints.size():
					if joints[index] == bind and weights[index] > 0.01:
						return true
	return false


func _capture(label: String, target: Vector3) -> void:
	battle.camera.global_position = target + Vector3(5, 15, -15)
	battle.camera.look_at(target)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://.screenshots/combat_art/" + label + ".png")


func _check(condition: bool, message: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		print("  [失败] " + message)
