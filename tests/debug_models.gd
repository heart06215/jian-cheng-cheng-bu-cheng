extends Node


func _ready() -> void:
	for path: String in [
		"res://assets/glb/units/hero.glb",
		"res://assets/glb/units/unit_spear.glb",
		"res://assets/glb/towers/tower_bow.glb",
		"res://assets/glb/bosses/boss_warlord_feng.glb",
	]:
		var packed: PackedScene = load(path)
		var inst: Node = packed.instantiate()
		add_child(inst)
		var anim := inst.find_child("AnimationPlayer", true, false) as AnimationPlayer
		var names: Array[String] = []
		if anim != null:
			names.assign(anim.get_animation_list())
		var meshes := 0
		for node: Node in inst.find_children("*", "MeshInstance3D", true, false):
			meshes += 1
		print(path, " meshes=", meshes, " anims=", names, " players=", anim != null)
		var root: Node3D = inst as Node3D
		if root != null:
			print("  bounds=", _bounds(inst))
		inst.queue_free()


func _bounds(node: Node) -> AABB:
	var result := AABB()
	var first := true
	for child: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mi := child as MeshInstance3D
		if mi.mesh == null:
			continue
		var box := mi.get_aabb()
		if first:
			result = box
			first = false
		else:
			result = result.merge(box)
	return result
