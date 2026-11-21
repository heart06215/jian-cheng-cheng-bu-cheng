class_name FortBuilder
extends Node3D
## 灰盒永昌堡：固定轮廓城墙、城门、敌台塔位、城内房舍与河渠。
## 所有尺寸为玩法空间占位，不代表真实测绘数据。

const WALL_Z := -20.0
const WALL_HEIGHT := 6.0
const WALL_HALF_WIDTH := 32.0
const TOWER_X := [-25.0, -10.0, 10.0, 25.0]
const TOWER_Z := -17.6

var tower_positions: Array[Vector3] = []
var wall_material: StandardMaterial3D
var gate_material: StandardMaterial3D
var _wall_base := Color(0.55, 0.52, 0.46)
var _gate_base := Color(0.34, 0.24, 0.18)
var _cache: Dictionary = {}


func build() -> void:
	_build_ground()
	_build_wall()
	_build_gate()
	_build_bastions()
	_build_city()
	_build_flags()
	_build_field_decor()


func _mat(color: Color) -> StandardMaterial3D:
	var key := color.to_html(false)
	if _cache.has(key):
		return _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.95
	_cache[key] = mat
	return mat


func _box(size: Vector3, pos: Vector3, color: Color, parent: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = _mat(color)
	parent.add_child(mi)
	return mi


func _build_ground() -> void:
	_box(Vector3(150, 0.2, 150), Vector3(0, -0.1, 0), Color(0.26, 0.33, 0.22))
	_box(Vector3(38, 0.04, 60), Vector3(0, 0.02, 8), Color(0.43, 0.41, 0.34))
	var ground_body := StaticBody3D.new()
	ground_body.position = Vector3(0, -0.2, 0)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(150, 0.2, 150)
	shape.shape = box
	ground_body.add_child(shape)
	add_child(ground_body)


func _build_wall() -> void:
	wall_material = StandardMaterial3D.new()
	wall_material.albedo_color = _wall_base
	wall_material.roughness = 1.0
	var wall := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(WALL_HALF_WIDTH * 2.0, WALL_HEIGHT, 2.2)
	wall.mesh = mesh
	wall.position = Vector3(0, WALL_HEIGHT * 0.5, WALL_Z)
	wall.material_override = wall_material
	add_child(wall)

	var wall_body := StaticBody3D.new()
	wall_body.position = Vector3(0, WALL_HEIGHT * 0.5, WALL_Z)
	var wall_shape := CollisionShape3D.new()
	var shape_box := BoxShape3D.new()
	shape_box.size = Vector3(WALL_HALF_WIDTH * 2.0, WALL_HEIGHT, 2.2)
	wall_shape.shape = shape_box
	wall_body.add_child(wall_shape)
	add_child(wall_body)

	# 城垛：批量实例化，避免每个砖块一个节点
	var merlon_mesh := BoxMesh.new()
	merlon_mesh.size = Vector3(1.3, 1.0, 1.3)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = merlon_mesh
	var count := 30
	mm.instance_count = count
	for i in count:
		var x := -WALL_HALF_WIDTH + 2.0 + i * 2.1
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, Vector3(x, WALL_HEIGHT + 0.5, WALL_Z - 0.6)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = _mat(Color(0.50, 0.47, 0.41))
	add_child(mmi)

	# 城墙内侧步道
	_box(Vector3(WALL_HALF_WIDTH * 2.0, 0.3, 1.2), Vector3(0, WALL_HEIGHT - 0.8, WALL_Z + 1.4), Color(0.46, 0.43, 0.37))


func _build_gate() -> void:
	gate_material = StandardMaterial3D.new()
	gate_material.albedo_color = _gate_base
	gate_material.roughness = 1.0
	var gate := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(8.0, WALL_HEIGHT + 0.4, 2.6)
	gate.mesh = mesh
	gate.position = Vector3(0, (WALL_HEIGHT + 0.4) * 0.5, WALL_Z - 0.1)
	gate.material_override = gate_material
	add_child(gate)

	for x: float in [-4.7, 4.7]:
		_box(Vector3(1.1, WALL_HEIGHT + 1.2, 3.2), Vector3(x, (WALL_HEIGHT + 1.2) * 0.5, WALL_Z - 0.2), Color(0.44, 0.42, 0.38))
	# 门钉横梁
	for i in 3:
		_box(Vector3(8.6, 0.35, 0.35), Vector3(0, 1.4 + i * 1.8, WALL_Z + 1.35), Color(0.20, 0.16, 0.12))
	# 门楼屋檐
	_box(Vector3(11.5, 0.5, 3.6), Vector3(0, WALL_HEIGHT + 1.3, WALL_Z), Color(0.36, 0.30, 0.24))
	# 内侧门洞：从堡内看时，城门在画面下方仍有可辨认的深色门扇
	_box(Vector3(7.2, 4.4, 0.25), Vector3(0, 2.2, WALL_Z - 1.35), Color(0.14, 0.11, 0.09))
	for i in 4:
		_box(Vector3(0.28, 4.4, 0.3), Vector3(-2.4 + i * 1.6, 2.2, WALL_Z - 1.5), Color(0.24, 0.18, 0.13))
	_box(Vector3(8.2, 0.4, 0.35), Vector3(0, 4.55, WALL_Z - 1.5), Color(0.30, 0.23, 0.17))
	# 门额
	var board := Label3D.new()
	board.text = "永昌堡"
	board.font_size = 64
	board.pixel_size = 0.004
	board.position = Vector3(0, 8.05, WALL_Z - 1.55)
	board.rotation.y = PI
	board.modulate = Color(0.92, 0.82, 0.52)
	board.outline_size = 12
	board.outline_modulate = Color(0.12, 0.10, 0.08, 1.0)
	add_child(board)


func _build_bastions() -> void:
	tower_positions.clear()
	for x: float in TOWER_X:
		var pos := Vector3(x, 0, TOWER_Z)
		tower_positions.append(pos)
		_box(Vector3(4.2, 0.9, 4.2), pos + Vector3(0, 0.45, 0), Color(0.44, 0.42, 0.37))


func _build_city() -> void:
	for z: float in [-29.0, -36.0]:
		_box(Vector3(50, 0.06, 2.6), Vector3(0, 0.03, z), Color(0.16, 0.30, 0.36))
	var rng := RandomNumberGenerator.new()
	rng.seed = 20261121
	for i in 8:
		var x := -27.0 + (i % 4) * 15.0
		var z := -27.5 - floori(i / 4.0) * 13.0
		var w := rng.randf_range(4.5, 6.5)
		var h := rng.randf_range(2.6, 4.0)
		_box(Vector3(w, h, w), Vector3(x, h * 0.5, z), Color(0.52, 0.48, 0.42))
		_box(Vector3(w + 1.2, 0.5, w + 1.2), Vector3(x, h + 0.25, z), Color(0.32, 0.26, 0.21))


func _build_flags() -> void:
	for x: float in [-22.0, -8.0, 8.0, 22.0]:
		_box(Vector3(0.16, 4.5, 0.16), Vector3(x, WALL_HEIGHT + 2.2, WALL_Z - 0.8), Color(0.30, 0.25, 0.18))
		_box(Vector3(1.9, 1.2, 0.08), Vector3(x + 1.0, WALL_HEIGHT + 3.6, WALL_Z - 0.8), Color(0.62, 0.18, 0.16))


func wall_attack_point(x: float) -> Vector3:
	return Vector3(clampf(x, -30.0, 30.0), 0, WALL_Z + 1.7)


func set_damage_ratio(ratio: float) -> void:
	if wall_material != null:
		wall_material.albedo_color = _wall_base.lerp(Color(0.30, 0.18, 0.16), clampf(1.0 - ratio, 0.0, 1.0))
	if gate_material != null:
		gate_material.albedo_color = _gate_base.lerp(Color(0.18, 0.10, 0.08), clampf(1.0 - ratio, 0.0, 1.0))


func _build_field_decor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1559
	# 战场两侧的树与石块：低面数装饰，避开中央进攻通道
	for i in 9:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * rng.randf_range(27.0, 34.0)
		var z := rng.randf_range(-8.0, 30.0)
		_box(Vector3(0.5, 2.2, 0.5), Vector3(x, 1.1, z), Color(0.28, 0.20, 0.13))
		_box(Vector3(2.2, 2.0, 2.2), Vector3(x, 3.0, z), Color(0.18, 0.30, 0.17))
	for i in 7:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * rng.randf_range(16.0, 25.0)
		var z := rng.randf_range(8.0, 30.0)
		_box(Vector3(1.2, 0.7, 1.0), Vector3(x, 0.35, z), Color(0.38, 0.37, 0.35))
	# 城门外的拒马与旗杆
	for x: float in [-9.0, 9.0]:
		_box(Vector3(2.4, 0.25, 0.25), Vector3(x, 0.9, -14.5), Color(0.35, 0.27, 0.18))
		_box(Vector3(0.25, 0.25, 2.4), Vector3(x, 0.9, -14.5), Color(0.35, 0.27, 0.18))
