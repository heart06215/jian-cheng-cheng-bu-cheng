class_name VoxelModel
extends Node3D
## Astra/Blender 体素模型接入点：存在 .glb 时替换灰盒；缺失静默回退。
## 动画约定：idle / walk / attack / hit / death；Boss 额外 skill_a / skill_b；塔 idle / fire。
## 动画速度跟随 GameClock（战略模式 0.25、弹窗 0），攻击/受击不会被行走动画立刻覆盖。

var animation_player: AnimationPlayer
var current_state: String = ""
var lock_until: float = -1.0
var locked_state: String = ""
var playback_mult: float = 1.0


func setup(model_path: String) -> bool:
	if model_path == "" or not ResourceLoader.exists(model_path):
		return false
	var packed: Resource = load(model_path)
	if not (packed is PackedScene):
		return false
	var instance: Node = (packed as PackedScene).instantiate()
	add_child(instance)
	apply_vertex_colors(instance)
	animation_player = instance.find_child("AnimationPlayer", true, false) as AnimationPlayer
	if animation_player != null:
		animation_player.playback_default_blend_time = 0.1
	play("idle", true)
	return true


func _process(_delta: float) -> void:
	if animation_player == null:
		return
	animation_player.speed_scale = GameClock.time_scale() * playback_mult


func has_animation(state: String) -> bool:
	return animation_player != null and animation_player.has_animation(state)


func play(state: String, restart: bool = false, speed_mult: float = 1.0) -> void:
	if animation_player == null:
		return
	var now := GameClock.game_seconds
	if not restart and state == current_state:
		return
	# 行走/待机不能打断攻击、受击、死亡与技能动作
	if (state == "walk" or state == "idle") and now < lock_until:
		return
	if not animation_player.has_animation(state):
		return
	if restart and animation_player.current_animation == state:
		animation_player.stop()
	playback_mult = speed_mult
	animation_player.speed_scale = GameClock.time_scale() * playback_mult
	animation_player.play(state)
	current_state = state
	var length := animation_player.get_animation(state).length
	if state == "death":
		lock_until = 1e20
		locked_state = state
	elif state in ["attack", "hit", "skill_a", "skill_b", "fire"]:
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
