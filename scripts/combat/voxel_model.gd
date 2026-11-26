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


func setup(model_path: String, lod1_path: String = "") -> bool:
	if model_path == "" or not ResourceLoader.exists(model_path):
		return false
	var packed: Resource = load(model_path)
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
	if lod1_path != "" and ResourceLoader.exists(lod1_path):
		var low_packed: Resource = load(lod1_path)
		if low_packed is PackedScene:
			lod1_model = (low_packed as PackedScene).instantiate() as Node3D
			if lod1_model != null:
				add_child(lod1_model)
				apply_vertex_colors(lod1_model)
				lod1_model.visible = false
				lod1_player = lod1_model.find_child("AnimationPlayer", true, false) as AnimationPlayer
	play("idle", true)
	return true


func _process(_delta: float) -> void:
	if animation_player != null:
		animation_player.speed_scale = GameClock.time_scale() * playback_mult
	if lod1_player != null:
		lod1_player.speed_scale = GameClock.time_scale() * playback_mult
	_update_lod()


func _update_lod() -> void:
	if full_model == null or lod1_model == null:
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		full_model.visible = true
		lod1_model.visible = false
		return
	var near := cam.global_position.distance_to(global_position) <= lod_switch_distance
	full_model.visible = near
	lod1_model.visible = not near


func has_animation(state: String) -> bool:
	return animation_player != null and animation_player.has_animation(state)


func play(state: String, restart: bool = false, speed_mult: float = 1.0) -> void:
	if animation_player == null:
		return
	var now := GameClock.game_seconds
	if not restart and state == current_state:
		return
	# 行走/待机不能打断攻击、受击、死亡与技能动作
	if (state == "walk" or state == "idle" or state == "run") and now < lock_until:
		return
	if not animation_player.has_animation(state):
		return
	if restart and animation_player.current_animation == state:
		animation_player.stop()
	playback_mult = speed_mult
	animation_player.speed_scale = GameClock.time_scale() * playback_mult
	animation_player.play(state)
	if lod1_player != null and lod1_player.has_animation(state):
		lod1_player.speed_scale = GameClock.time_scale() * playback_mult
		lod1_player.play(state)
	current_state = state
	var length := animation_player.get_animation(state).length
	if state == "death":
		lock_until = 1e20
		locked_state = state
	elif state in ["attack", "attack_1", "attack_2", "attack_3", "dash", "hit", "skill_a", "skill_b", "fire"]:
		# 连击/闪避也是完整动作；否则行走动画会在下一物理帧把它们顶掉，表现为“只有特效没有动作”。
		lock_until = now + maxf(0.12, length)
		locked_state = state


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
