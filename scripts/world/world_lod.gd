class_name WorldLOD
extends Node3D
## 静态场景 LOD：同一位置保留 LOD0 与 Sol 交付的 LOD1，按相机距离切换。

var full_model: Node3D = null
var low_model: Node3D = null
var switch_distance: float = 62.0


func setup(full: Node3D, low: Node3D, distance: float = 62.0) -> void:
	full_model = full
	low_model = low
	switch_distance = distance
	add_child(full_model)
	if low_model != null:
		add_child(low_model)
		low_model.visible = false
	_update_lod()


func _process(_delta: float) -> void:
	_update_lod()


func _update_lod() -> void:
	if full_model == null or low_model == null:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		full_model.visible = true
		low_model.visible = false
		return
	var near := camera.global_position.distance_to(global_position) <= switch_distance
	full_model.visible = near
	low_model.visible = not near
