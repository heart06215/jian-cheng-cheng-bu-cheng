class_name FarHorde
extends Node3D
## 远景视觉人群：MultiMesh 渲染，不参与战斗、不计击杀。
## 用于在真实敌人（≤150）之外制造“千军”压迫感；按质量档可整体隐藏。

var multimesh: MultiMesh
var instance: MultiMeshInstance3D
var positions: Array[Vector3] = []
var speeds: Array[float] = []
var count: int = 0
var rng := RandomNumberGenerator.new()
var update_accum: float = 0.0
## 远景人群只做视觉，更新频率按画质分档；低画质整层隐藏时直接跳过。
var update_interval: float = 0.24


func setup(instance_count: int, seed_value: int) -> void:
	count = instance_count
	update_interval = 0.36 if Meta.quality == "low" else (0.3 if Meta.quality == "medium" else 0.24)
	rng.seed = hash(str(seed_value) + "|far_horde")
	var mesh := _build_mesh()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_colors = true
	multimesh.mesh = mesh
	multimesh.instance_count = count
	var colors := [
		Color(0.34, 0.18, 0.16), Color(0.40, 0.22, 0.18),
		Color(0.28, 0.16, 0.15), Color(0.45, 0.26, 0.20),
	]
	for i in count:
		var position := Vector3(rng.randf_range(-50.0, 50.0), 0.0, rng.randf_range(62.0, 96.0))
		positions.append(position)
		speeds.append(rng.randf_range(1.0, 2.2))
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, position))
		multimesh.set_instance_color(i, colors[rng.randi_range(0, colors.size() - 1)])
	instance = MultiMeshInstance3D.new()
	instance.multimesh = multimesh
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(instance)


func _build_mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	_add_box(surface, Vector3(0, 0.62, 0), Vector3(0.55, 1.05, 0.36), Color(0.38, 0.2, 0.17))
	_add_box(surface, Vector3(0, 1.35, 0), Vector3(0.36, 0.36, 0.36), Color(0.5, 0.28, 0.22))
	_add_box(surface, Vector3(-0.42, 0.9, 0), Vector3(0.14, 0.9, 0.14), Color(0.3, 0.16, 0.14))
	_add_box(surface, Vector3(0.42, 1.0, -0.1), Vector3(0.08, 1.7, 0.08), Color(0.45, 0.33, 0.2))
	surface.generate_normals()
	return surface.commit()


func _add_box(surface: SurfaceTool, center: Vector3, size: Vector3, color_value: Color) -> void:
	var half := size * 0.5
	var corners := [
		Vector3(-1, -1, -1), Vector3(1, -1, -1), Vector3(1, 1, -1), Vector3(-1, 1, -1),
		Vector3(-1, -1, 1), Vector3(1, -1, 1), Vector3(1, 1, 1), Vector3(-1, 1, 1),
	]
	var points: Array[Vector3] = []
	for corner: Vector3 in corners:
		points.append(center + Vector3(corner.x * half.x, corner.y * half.y, corner.z * half.z))
	var faces := [
		[0, 3, 2, 1], [4, 5, 6, 7], [0, 1, 5, 4],
		[2, 3, 7, 6], [0, 4, 7, 3], [1, 2, 6, 5],
	]
	for face: Array in faces:
		for index: int in [face[0], face[1], face[2], face[0], face[2], face[3]]:
			surface.set_color(color_value)
			surface.add_vertex(points[index])


func _process(delta: float) -> void:
	if not visible:
		return
	var d := GameClock.game_delta(delta)
	if d <= 0.0 or multimesh == null:
		return
	update_accum += d
	if update_accum < update_interval:
		return
	var step := update_accum
	update_accum = 0.0
	for i in count:
		var position: Vector3 = positions[i]
		position.z -= speeds[i] * step
		if position.z < 62.0:
			position.z = rng.randf_range(82.0, 96.0)
			position.x = rng.randf_range(-50.0, 50.0)
		positions[i] = position
		multimesh.set_instance_transform(i, Transform3D(Basis.IDENTITY, position))
