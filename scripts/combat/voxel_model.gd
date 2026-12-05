class_name VoxelModel
extends Node3D
## Astra/Blender 体素模型接入点：存在 .glb 时替换灰盒；缺失静默回退。
## 动画约定：idle / walk / attack / hit / death；Boss 额外 skill_a / skill_b；塔 idle / fire。
## 动画速度跟随 GameClock（战略模式 0.25、弹窗 0），攻击/受击不会被行走动画立刻覆盖。

var animation_player: AnimationPlayer
var full_model: Node3D = null
var lod1_model: Node3D = null
var lod1_player: AnimationPlayer = null
var lod_switch_distance: float = 52.0
var current_state: String = ""
var lock_until: float = -1.0
var locked_state: String = ""
var playback_mult: float = 1.0
var _lod_near: bool = true
var _lod_distance: float = 0.0
var _lod_cd: float = 0.0
var _last_speed: float = -999.0

const LOCOMOTION := ["idle", "walk", "run"]


func setup(model_path: String, lod1_path: String = "", low_model_only: bool = false) -> bool:
	if model_path == "" or not ResourceLoader.exists(model_path):
		return false
	# 手机/掌机按画质档更早切到低模，减少远处敌潮的三角面与材质开销。
	if Platform != null:
		lod_switch_distance = Platform.lod_switch_distance(Meta.quality)
	var use_low_only := low_model_only and lod1_path != "" and ResourceLoader.exists(lod1_path)
	var chosen_path := lod1_path if use_low_only else model_path
	var packed: Resource = load(chosen_path)
	if not (packed is PackedScene):
		return false
	var instance := (packed as PackedScene).instantiate() as Node3D
	if instance == null:
		return false
	add_child(instance)
	full_model = instance
	apply_vertex_colors(instance)
	animation_player = instance.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if animation_player != null:
		animation_player.playback_default_blend_time = 0.1
	if use_low_only:
		# 低画质普通敌军只保留一套低模，节点/骨骼数量直接减半。
		# 导出的角色 LOD1 根朝向与 LOD0 相反，必须转 180° 才和移动/攻击方向一致。
		if _lod1_needs_flip(lod1_path):
			instance.rotation.y = PI
		play("idle", true)
		return true
	if lod1_path != "" and ResourceLoader.exists(lod1_path):
		var low_packed: Resource = load(lod1_path)
		if low_packed is PackedScene:
			lod1_model = (low_packed as PackedScene).instantiate() as Node3D
			if lod1_model != null:
				add_child(lod1_model)
				apply_vertex_colors(lod1_model)
				if _lod1_needs_flip(lod1_path):
					lod1_model.rotation.y = PI
				lod1_model.visible = false
				lod1_player = lod1_model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	play("idle", true)
	return true


func _process(delta: float) -> void:
	_sync_playback_speed()
	_lod_cd -= delta
	if _lod_cd <= 0.0:
		_lod_cd = 0.25
		_update_lod()


func _sync_playback_speed() -> void:
	# 只驱动当前可见模型；低画质下远处 LOD 直接冻结动画，进一步降低大量 AnimationPlayer 的 CPU 开销。
	var freeze_far := not _lod_near and _lod_distance > 48.0 and Platform.is_mobile() and Meta.quality == "low"
	var speed := 0.0 if freeze_far else GameClock.time_scale() * playback_mult
	if not is_equal_approx(speed, _last_speed):
		_last_speed = speed
		var player := _active_player()
		if player != null:
			player.speed_scale = speed


func _lod1_needs_flip(path: String) -> bool:
	# SOL-GS-04~08 的新英雄/兵种/Boss 近远景已对齐；旧敌兵 LOD1 仍反 180°。
	return path.contains("/enemies/")


func _active_player() -> AnimationPlayer:
	if not _lod_near and lod1_player != null:
		return lod1_player
	return animation_player


func _update_lod() -> void:
	if full_model == null or lod1_model == null:
		return
	var cam := get_viewport().get_camera_3d()
	var near := true
	if cam != null:
		_lod_distance = cam.global_position.distance_to(global_position)
		near = _lod_distance <= lod_switch_distance
	if current_state != "" and lod1_player != null and not lod1_player.has_animation(current_state):
		near = true
	if near == _lod_near and full_model.visible == near:
		return
	var previous := _active_player()
	_lod_near = near
	full_model.visible = near
	lod1_model.visible = not near
	var current := _active_player()
	if current != null and current != previous:
		var pos := previous.current_animation_position if previous != null and previous.current_animation != "" else 0.0
		if current_state != "" and current.has_animation(current_state):
			current.play(current_state)
			current.seek(pos, true)
		if previous != null:
			previous.stop()
		_last_speed = -999.0
		_sync_playback_speed()


func has_animation(state: String) -> bool:
	return animation_player != null and animation_player.has_animation(state)


## 可复用动作：同骨架模型缺某个动作时，从 donor 复制动画资源，不新增美术。
func inherit_animations(donor_path: String, animation_names: Array, overwrite: bool = false) -> void:
	if animation_player == null or not ResourceLoader.exists(donor_path):
		return
	var packed := load(donor_path)
	if not (packed is PackedScene):
		return
	var donor := (packed as PackedScene).instantiate()
	var donor_player := donor.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if donor_player != null:
		for animation_name: String in animation_names:
			if (animation_player.has_animation(animation_name) and not overwrite) or not donor_player.has_animation(animation_name):
				continue
			var clip := donor_player.get_animation(animation_name)
			_add_animation_clip(animation_player, animation_name, clip, overwrite)
			if lod1_player != null:
				_add_animation_clip(lod1_player, animation_name, clip, overwrite)
	donor.free()


func _add_animation_clip(player: AnimationPlayer, animation_name: String, clip: Animation, overwrite: bool = false) -> void:
	var libraries := player.get_animation_library_list()
	var library_name := String(libraries[0]) if not libraries.is_empty() else ""
	var library := player.get_animation_library(library_name)
	if library == null:
		library = AnimationLibrary.new()
		player.add_animation_library(library_name, library)
	if overwrite and library.has_animation(animation_name):
		library.remove_animation(animation_name)
	library.add_animation(animation_name, clip)


func play(state: String, restart: bool = false, speed_mult: float = 1.0) -> void:
	if animation_player == null:
		return
	var now := GameClock.game_seconds
	# 行走/待机不能打断攻击、受击、死亡与技能动作
	if state in LOCOMOTION and now < lock_until:
		return
	if not animation_player.has_animation(state):
		return
	if not restart and state == current_state:
		if state in LOCOMOTION:
			playback_mult = speed_mult
			_sync_playback_speed()
		return
	if not _lod_near and lod1_player != null and not lod1_player.has_animation(state):
		lod1_player.stop()
		_lod_near = true
		full_model.show()
		lod1_model.hide()
	var player := _active_player()
	if player == null:
		return
	if restart and player.current_animation == state:
		player.stop()
	playback_mult = speed_mult
	_last_speed = -999.0
	_sync_playback_speed()
	player.play(state)
	current_state = state
	var length := player.get_animation(state).length
	if state == "death":
		lock_until = 1e20
		locked_state = state
	elif state in [
		"attack", "attack_1", "attack_2", "attack_3", "dash", "hit", "fire",
		"skill", "skill_a", "skill_b",
		"draw", "draw_hold", "release",
		"charge_windup", "charge_run", "slam_windup", "slam_impact",
		"volley_windup", "volley_release", "poison_cast",
		"cannon_windup", "cannon_fire", "summon",
	]:
		# 连击/闪避也是完整动作；按实际倍速缩放锁定时长，避免高攻速下动作播完仍卡住移动。
		lock_until = now + maxf(0.10, length / maxf(speed_mult, 0.1))
		locked_state = state


func reset_pose() -> void:
	lock_until = -1.0
	locked_state = ""
	play("idle", true)


func play_hit() -> void:
	if GameClock.game_seconds >= lock_until:
		play("hit", true)


func clear_attack_lock() -> void:
	if locked_state in ["attack", "attack_1", "attack_2", "attack_3", "draw", "draw_hold", "release"]:
		lock_until = -1.0
		locked_state = ""


static func apply_vertex_colors(root: Node) -> void:
	for node: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := node as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		for surface: int in mesh_instance.mesh.get_surface_count():
			var material: Material = mesh_instance.mesh.surface_get_material(surface)
			if material is BaseMaterial3D:
				var base := material as BaseMaterial3D
				base.vertex_color_use_as_albedo = true
				base.albedo_color = Color(1, 1, 1, 1)
