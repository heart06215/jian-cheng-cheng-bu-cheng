class_name VoxelModel
extends Node3D
## Astra 体素模型接入点：存在指定 .glb 时替换灰盒；缺失时静默回退。
## 动画约定：idle / walk / attack / hit / death（Boss 额外 skill_a / skill_b）。

var animation_player: AnimationPlayer
var current_state: String = ""


func setup(model_path: String) -> bool:
	if model_path == "" or not ResourceLoader.exists(model_path):
		return false
	var packed: Resource = load(model_path)
	if not (packed is PackedScene):
		return false
	var instance: Node = (packed as PackedScene).instantiate()
	add_child(instance)
	animation_player = instance.find_child("AnimationPlayer", true, false) as AnimationPlayer
	play("idle")
	return true


func play(state: String) -> void:
	if animation_player == null or state == current_state:
		return
	current_state = state
	if animation_player.has_animation(state):
		animation_player.play(state)
