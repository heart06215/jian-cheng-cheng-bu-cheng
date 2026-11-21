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
	_apply_vertex_color_materials(instance)
	animation_player = instance.find_child("AnimationPlayer", true, false) as AnimationPlayer
	play("idle")
	return true


func _apply_vertex_color_materials(root: Node) -> void:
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


func play(state: String) -> void:
	if animation_player == null or state == current_state:
		return
	current_state = state
	if animation_player.has_animation(state):
		animation_player.play(state)
