class_name FortBuilder
extends Node3D
## 灰盒 + 体素模型混合的永昌堡：固定轮廓城墙、城门、敌台塔位、城内房舍与河渠。
## 模型存在时替换灰盒；缺失时自动回退。碰撞始终由代码生成。

const WALL_Z := -20.0
const WALL_HEIGHT := 6.0
const WALL_HALF_WIDTH := 32.0
const TOWER_X := [-25.0, -10.0, 10.0, 25.0]
const TOWER_Z := -16.2

const WALL_KIT := "res://assets/glb/fort/wall_kit.glb"
const WALL_MODELS := {
	"wood": "res://assets/glb/fort/wall_wood.glb",
	"earth": "res://assets/glb/fort/wall_earth.glb",
	"stone": "res://assets/glb/fort/wall_stone.glb",
}
const WALL_DAMAGED_MODELS := {
	"wood": "res://assets/glb/fort/wall_wood_damaged.glb",
	"earth": "res://assets/glb/fort/wall_earth_damaged.glb",
	"stone": "res://assets/glb/fort/wall_stone_damaged.glb",
}
const GATE_MODEL := "res://assets/glb/fort/gate.glb"
const BASTION_MODEL := "res://assets/glb/fort/bastion.glb"
const BATTLEFIELD_GROUND := "res://assets/glb/fort/battlefield_ground.glb"
const CITY_HALL := "res://assets/glb/fort/city_hall.glb"
const SMITHY := "res://assets/glb/fort/smithy.glb"
const GRANARY := "res://assets/glb/fort/granary.glb"
const WATCHTOWER := "res://assets/glb/fort/watchtower.glb"
const WATERFALL := "res://assets/glb/fort/waterfall.glb"
const HOUSE_MODELS := [
	"res://assets/glb/fort/house_a.glb",
	"res://assets/glb/fort/house_b.glb",
	"res://assets/glb/fort/house_c.glb",
]
const TREE_MODELS := ["res://assets/glb/props/tree_a.glb", "res://assets/glb/props/tree_b.glb"]
const PROP_MODELS := [
	"res://assets/glb/props/rock_a.glb",
	"res://assets/glb/props/barricade.glb",
	"res://assets/glb/props/cart.glb",
	"res://assets/glb/props/well.glb",
	"res://assets/glb/props/banner.glb",
	"res://assets/glb/props/field_patch.glb",
]

var tower_positions: Array[Vector3] = []
var wall_material: StandardMaterial3D
var gate_material: StandardMaterial3D
var _wall_base := Color(0.55, 0.52, 0.46)
var _gate_base := Color(0.34, 0.24, 0.18)
var _cache: Dictionary = {}
var _loaded_models: int = 0
var wall_segments: Array[Node3D] = []
var wall_segment_positions: Array[Vector3] = []
var segment_hidden: Array[bool] = []
var gate_door: MeshInstance3D = null
var _window_material: StandardMaterial3D


func build() -> void:
	_build_ground()
	_build_wall()
	_build_side_walls()
	_build_gate()
	_build_bastions()
	_build_city()
	_build_flags()
	_build_field_decor()


func _mat(color_value: Color) -> StandardMaterial3D:
	var key := color_value.to_html(false)
	if _cache.has(key):
		return _cache[key]
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color_value
	mat.roughness = 0.95
	_cache[key] = mat
	return mat


func _box(size: Vector3, pos: Vector3, color_value: Color, parent: Node3D = self, material: Material = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.position = pos
	mi.material_override = material if material != null else _mat(color_value)
	parent.add_child(mi)
	return mi


func _ground_material(base_color: Color, alt_color: Color, noise_scale: float) -> ShaderMaterial:
	var shader := Shader.new()
	shader.code = """
shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec3 base_color : source_color;
uniform vec3 alt_color : source_color;
uniform float noise_scale = 0.12;
varying vec3 world_pos;
float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p); vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i); float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0)); float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}
void vertex() { world_pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	float n = noise(world_pos.xz * noise_scale);
	float m = noise(world_pos.xz * noise_scale * 4.3);
	vec3 c = mix(base_color, alt_color, smoothstep(0.25, 0.8, n));
	c *= 0.9 + 0.2 * m;
	ALBEDO = c;
	ROUGHNESS = 0.98;
}
"""
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter("base_color", base_color)
	material.set_shader_parameter("alt_color", alt_color)
	material.set_shader_parameter("noise_scale", noise_scale)
	return material


func _spawn_model(relative_path: String, pos: Vector3, rotation_y: float = 0.0, model_scale: float = 1.0) -> Node3D:
	if not ResourceLoader.exists(relative_path):
		return null
	var packed: Resource = load(relative_path)
	if not (packed is PackedScene):
		return null
	var node := (packed as PackedScene).instantiate() as Node3D
	if node == null:
		return null
	add_child(node)
	node.position = pos
	node.rotation.y = rotation_y
	if not is_equal_approx(model_scale, 1.0):
		node.scale = Vector3.ONE * model_scale
	VoxelModel.apply_vertex_colors(node)
	_loaded_models += 1
	return node


func _build_ground() -> void:
	_box(Vector3(220, 0.2, 220), Vector3(0, -0.1, 0), Color(0.24, 0.31, 0.21), self,
		_ground_material(Color(0.22, 0.30, 0.19), Color(0.31, 0.38, 0.23), 0.10))
	_box(Vector3(38, 0.04, 60), Vector3(0, 0.02, 8), Color(0.44, 0.41, 0.33), self,
		_ground_material(Color(0.41, 0.38, 0.30), Color(0.50, 0.47, 0.38), 0.55))
	for x: float in [-19.2, 19.2]:
		_box(Vector3(0.5, 0.08, 58), Vector3(x, 0.05, 8), Color(0.5, 0.48, 0.42))
	for x: float in [-2.2, 2.2]:
		_box(Vector3(0.5, 0.03, 54), Vector3(x, 0.05, 8), Color(0.33, 0.30, 0.25))
	# 战场两侧的阶梯草坡/石岸，形成参考图的沙盘边缘。
	for side: float in [-1.0, 1.0]:
		for z: int in range(-20, 42, 4):
			_box(Vector3(2.1, 0.35, 4.0), Vector3(side * 23.2, 0.18, z), Color(0.08, 0.22, 0.10))
			_box(Vector3(2.1, 0.22, 4.0), Vector3(side * 23.2, 0.44, z), Color(0.13, 0.30, 0.14))
	for x: int in range(-24, 25, 4):
		_box(Vector3(4.0, 0.4, 2.2), Vector3(x, 0.2, 42.0), Color(0.08, 0.22, 0.10))
	# 沙盘边缘的深色石壁：让战场像一块岛，而不是漂浮的平面。
	for side: float in [-1.0, 1.0]:
		for z: int in range(-20, 43, 4):
			_box(Vector3(1.8, 2.2, 4.0), Vector3(side * 24.5, -1.0, z), Color(0.05, 0.08, 0.09))
	for x: int in range(-24, 25, 4):
		_box(Vector3(4.0, 2.2, 2.0), Vector3(x, -1.0, 42.6), Color(0.05, 0.08, 0.09))
	# 路侧水渠：深青水面 + 石岸，给沙盘增加水系层次。
	_box(Vector3(1.7, 0.04, 56.0), Vector3(-22.0, 0.045, 8.0), Color(0.06, 0.20, 0.24))
	for x: float in [-22.9, -21.1]:
		_box(Vector3(0.35, 0.16, 56.0), Vector3(x, 0.10, 8.0), Color(0.32, 0.34, 0.31))
	_spawn_model(WATERFALL, Vector3(-28.5, 0, -15.5))
	# 道路向远处延伸，避免镜头看到“空地边缘”。
	_box(Vector3(12.0, 0.04, 210.0), Vector3(0, 0.025, 148.0), Color(0.30, 0.32, 0.27), self,
		_ground_material(Color(0.25, 0.28, 0.24), Color(0.38, 0.38, 0.31), 0.55))
	for x: float in [-4.6, 4.6]:
		_box(Vector3(0.18, 0.03, 205.0), Vector3(x, 0.05, 148.0), Color(0.23, 0.22, 0.18))
	for z: int in range(48, 230, 14):
		_box(Vector3(0.8, 0.1, 0.35), Vector3(5.5, 0.06, z), Color(0.35, 0.33, 0.28))
		_box(Vector3(0.8, 0.1, 0.35), Vector3(-5.5, 0.06, z), Color(0.35, 0.33, 0.28))
	# 叠在旧地面着色器上的像素3D细节，不覆盖整块地面。
	_spawn_model(BATTLEFIELD_GROUND, Vector3(0, 0.055, 8))
	var rng := RandomNumberGenerator.new()
	rng.seed = 9911
	for i in 40:
		var x := rng.randf_range(-64.0, 64.0)
		var z := rng.randf_range(-8.0, 64.0)
		if absf(x) < 21.5:
			continue
		var tuft := _box(Vector3(0.55, 0.28, 0.55), Vector3(x, 0.14, z), Color(0.20, 0.30, 0.17))
		tuft.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if i % 3 == 0:
			var flower := _box(Vector3(0.12, 0.1, 0.12), Vector3(x + 0.15, 0.32, z - 0.1), Color(0.72, 0.62, 0.30))
			flower.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for x: float in [-70.0, 0.0, 70.0]:
		_box(Vector3(70.0, 8.0, 24.0), Vector3(x, 2.0, 96.0), Color(0.18, 0.25, 0.18))
	_box(Vector3(6.0, 0.05, 26.0), Vector3(0, 0.04, -34.0), Color(0.48, 0.46, 0.40))
	# 少量真实几何细节：车辙边的碎石与掉落的木片，避免整块地板漂浮
	var stone_rng := RandomNumberGenerator.new()
	stone_rng.seed = 4242
	for i in 10:
		var x := stone_rng.randf_range(-18.0, 18.0)
		var z := stone_rng.randf_range(-8.0, 30.0)
		var pebble := _box(Vector3(stone_rng.randf_range(0.25, 0.5), 0.12, stone_rng.randf_range(0.2, 0.45)),
			Vector3(x, 0.05, z), Color(0.34, 0.32, 0.27))
		pebble.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 6:
		var x := stone_rng.randf_range(-16.0, 16.0)
		var z := stone_rng.randf_range(2.0, 28.0)
		var stick := _box(Vector3(0.1, 0.08, stone_rng.randf_range(0.6, 1.2)),
			Vector3(x, 0.08, z), Color(0.35, 0.27, 0.18))
		stick.rotation.y = stone_rng.randf_range(0.0, 3.14)
	# 战场火盆/路灯：让夜战有局部暖光，不靠全局提亮。
	for z: float in [-8.0, 12.0, 26.0]:
		_add_torch(Vector3(-18.6, 0, z))
		_add_torch(Vector3(18.6, 0, z))
	# 敌军营地：帐篷与火堆（纯装饰）
	for i in 4:
		var x := -30.0 + i * 20.0
		var z := 44.0 + (i % 2) * 5.0
		_box(Vector3(4.4, 2.2, 4.0), Vector3(x, 1.1, z), Color(0.34, 0.26, 0.22))
		_box(Vector3(5.0, 0.3, 4.6), Vector3(x, 2.35, z), Color(0.22, 0.18, 0.15))
		_box(Vector3(0.2, 3.4, 0.2), Vector3(x + 2.6, 1.7, z), Color(0.3, 0.24, 0.18))
		_box(Vector3(1.4, 0.8, 0.06), Vector3(x + 3.3, 3.0, z), Color(0.62, 0.18, 0.16))
	_box(Vector3(1.6, 0.25, 1.6), Vector3(0, 0.12, 40.0), Color(0.30, 0.22, 0.16))
	_box(Vector3(0.6, 0.5, 0.6), Vector3(0, 0.4, 40.0), Color(1.0, 0.5, 0.15))
	for i in 9:
		_box(Vector3(0.35, 0.08, 0.35), Vector3(-2.6 + i * 0.65, 0.08, -22.0 - i * 0.1), Color(0.40, 0.38, 0.33))
	var ground_body := StaticBody3D.new()
	ground_body.position = Vector3(0, -0.2, 0)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(220, 0.2, 220)
	shape.shape = box
	ground_body.add_child(shape)
	add_child(ground_body)


func _build_wall() -> void:
	# 碰撞：无论用模型还是灰盒，城墙都是一整条实体
	var wall_body := StaticBody3D.new()
	wall_body.position = Vector3(0, WALL_HEIGHT * 0.5, WALL_Z)
	var wall_shape := CollisionShape3D.new()
	var shape_box := BoxShape3D.new()
	shape_box.size = Vector3(WALL_HALF_WIDTH * 2.0, WALL_HEIGHT, 2.2)
	wall_shape.shape = shape_box
	wall_body.add_child(wall_shape)
	add_child(wall_body)

	var loaded := 0
	for i in 8:
		if i == 3 or i == 4:
			# 中央留给城门模型，避免墙段与门楼互相穿插
			continue
		var x := -28.0 + i * 8.0
		var wall_path: String = WALL_MODELS.get(String(Run.wall_material), WALL_KIT)
		var segment := _spawn_model(wall_path, Vector3(x, 0, WALL_Z))
		if segment != null:
			wall_segments.append(segment)
			wall_segment_positions.append(Vector3(x, 0, WALL_Z))
			segment_hidden.append(false)
			loaded += 1
	if loaded >= 4:
		return
	_build_wall_boxes()


func _build_side_walls() -> void:
	var wall_path: String = WALL_MODELS.get(String(Run.wall_material), WALL_KIT)
	for side: float in [-1.0, 1.0]:
		for z: int in [-24, -32, -40, -48]:
			var pos := Vector3(side * WALL_HALF_WIDTH, 0, z)
			var segment := _spawn_model(wall_path, pos, PI * 0.5)
			if segment == null:
				_box(Vector3(2.2, WALL_HEIGHT, 8.0), Vector3(pos.x, WALL_HEIGHT * 0.5, z), _wall_base)
		var body := StaticBody3D.new()
		body.position = Vector3(side * WALL_HALF_WIDTH, WALL_HEIGHT * 0.5, -34.0)
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(2.2, WALL_HEIGHT, 34.0)
		shape.shape = box
		body.add_child(shape)
		add_child(body)


func _build_wall_boxes() -> void:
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
	_box(Vector3(WALL_HALF_WIDTH * 2.0, 0.3, 1.2), Vector3(0, WALL_HEIGHT - 0.8, WALL_Z + 1.4), Color(0.46, 0.43, 0.37))


func _build_gate() -> void:
	if _spawn_model(GATE_MODEL, Vector3(0, 0, WALL_Z)) != null:
		_add_gate_board(9.25)
		_build_gate_door()
		return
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
	for i in 3:
		_box(Vector3(8.6, 0.35, 0.35), Vector3(0, 1.4 + i * 1.8, WALL_Z + 1.35), Color(0.20, 0.16, 0.12))
	_box(Vector3(11.5, 0.5, 3.6), Vector3(0, WALL_HEIGHT + 1.3, WALL_Z), Color(0.36, 0.30, 0.24))
	_box(Vector3(7.2, 4.4, 0.25), Vector3(0, 2.2, WALL_Z - 1.35), Color(0.14, 0.11, 0.09))
	for i in 4:
		_box(Vector3(0.28, 4.4, 0.3), Vector3(-2.4 + i * 1.6, 2.2, WALL_Z - 1.5), Color(0.24, 0.18, 0.13))
	_box(Vector3(8.2, 0.4, 0.35), Vector3(0, 4.55, WALL_Z - 1.5), Color(0.30, 0.23, 0.17))
	_add_gate_board(8.05)
	_build_gate_door()


func _add_gate_board(height: float) -> void:
	var board := Label3D.new()
	board.text = "永昌堡"
	board.font_size = 64
	board.pixel_size = 0.004
	board.position = Vector3(0, height, WALL_Z - 1.55)
	board.rotation.y = PI
	board.modulate = Color(0.92, 0.82, 0.52)
	board.outline_size = 12
	board.outline_modulate = Color(0.12, 0.10, 0.08, 1.0)
	add_child(board)


func _build_gate_door() -> void:
	gate_door = MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(6.8, 4.2, 0.25)
	gate_door.mesh = mesh
	gate_door.position = Vector3(0, 2.1, WALL_Z - 1.55)
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.20, 0.13, 0.08)
	material.roughness = 1.0
	gate_door.material_override = material
	add_child(gate_door)
	var studs := MeshInstance3D.new()
	var stud_mesh := BoxMesh.new()
	stud_mesh.size = Vector3(5.2, 0.18, 0.08)
	studs.mesh = stud_mesh
	studs.position = Vector3(0, 0.4, 0.16)
	studs.material_override = _mat(Color(0.42, 0.30, 0.16))
	gate_door.add_child(studs)


func open_gate() -> void:
	if gate_door == null or not is_instance_valid(gate_door):
		return
	var tween := create_tween()
	tween.tween_property(gate_door, "position:y", gate_door.position.y + 5.2, 0.9).set_ease(Tween.EASE_IN_OUT)
	tween.tween_callback(func() -> void:
		if gate_door != null and is_instance_valid(gate_door):
			gate_door.visible = false
	)


func _build_bastions() -> void:
	tower_positions.clear()
	for x: float in TOWER_X:
		var pos := Vector3(x, 0, TOWER_Z)
		tower_positions.append(pos)
		if _spawn_model(BASTION_MODEL, pos) == null:
			_box(Vector3(4.2, 0.9, 4.2), pos + Vector3(0, 0.45, 0), Color(0.44, 0.42, 0.37))


func _build_city() -> void:
	# 城池下方（镜头近侧/南侧）靠河：水面、石岸、桥与渡口。
	_box(Vector3(72.0, 0.05, 7.0), Vector3(0, 0.03, -53.0), Color(0.06, 0.23, 0.29))
	for z: float in [-49.6, -56.4]:
		_box(Vector3(72.0, 0.18, 0.45), Vector3(0, 0.10, z), Color(0.34, 0.36, 0.33))
	# 石桥与桥栏，作为城池下方的主入口视线焦点。
	_box(Vector3(5.2, 0.22, 8.2), Vector3(0, 0.16, -53.0), Color(0.45, 0.44, 0.39))
	for x: float in [-2.3, 2.3]:
		_box(Vector3(0.22, 0.8, 7.4), Vector3(x, 0.6, -53.0), Color(0.32, 0.31, 0.27))
	# 小渡口与水面草
	_box(Vector3(5.0, 0.16, 2.0), Vector3(-18, 0.12, -51.4), Color(0.30, 0.21, 0.14))
	for x: float in [-28.0, -12.0, 12.0, 28.0]:
		_box(Vector3(0.6, 0.28, 0.6), Vector3(x, 0.18, -53.0), Color(0.14, 0.34, 0.18))
	# 城内两条纵向河渠，避开民居与中央街道
	for x: float in [-7.5, 7.5]:
		_box(Vector3(2.4, 0.05, 22.0), Vector3(x, 0.03, -33.0), Color(0.16, 0.30, 0.36))
		for edge: float in [-1.5, 1.5]:
			_box(Vector3(0.4, 0.08, 22.0), Vector3(x + edge, 0.06, -33.0), Color(0.44, 0.42, 0.37))

	var house_slots := [
		Vector3(-23, 0, -27), Vector3(-12, 0, -28.5), Vector3(11, 0, -27.5), Vector3(23, 0, -28),
		Vector3(-17, 0, -37), Vector3(-6, 0, -36.5), Vector3(7, 0, -37), Vector3(18, 0, -36),
	]
	var loaded := 0
	var rotations := [PI, PI + 0.28, PI - 0.32, PI + 0.2, PI - 0.24, PI + 0.36, PI - 0.18, PI + 0.26]
	var tints := [Color(1.0, 1.0, 1.0), Color(0.96, 0.98, 1.0), Color(1.02, 0.98, 0.9), Color(0.98, 1.0, 0.94),
		Color(1.0, 0.96, 0.9), Color(0.96, 1.0, 1.0), Color(1.0, 0.98, 0.92), Color(0.98, 0.96, 1.0)]
	for i in house_slots.size():
		var house_path: String = HOUSE_MODELS[i % HOUSE_MODELS.size()]
		var house := _spawn_model(house_path, house_slots[i], rotations[i])
		if house != null:
			_tint_model(house, tints[i])
			_add_warm_windows(house_slots[i], 2.0)
			loaded += 1
	if loaded < 3:
		var rng := RandomNumberGenerator.new()
		rng.seed = 20261121
		for i in 8:
			var x := -27.0 + (i % 4) * 15.0
			var z := -27.5 - floori(i / 4.0) * 13.0
			var w := rng.randf_range(4.5, 6.5)
			var h := rng.randf_range(2.6, 4.0)
			_box(Vector3(w, h, w), Vector3(x, h * 0.5, z), Color(0.52, 0.48, 0.42))
			_box(Vector3(w + 1.2, 0.5, w + 1.2), Vector3(x, h + 0.25, z), Color(0.32, 0.26, 0.21))

	if _spawn_model(CITY_HALL, Vector3(0, 0, -45), PI) == null:
		_box(Vector3(10, 5, 7), Vector3(0, 2.5, -45), Color(0.58, 0.54, 0.47))
		_box(Vector3(12, 0.6, 8.4), Vector3(0, 5.3, -45), Color(0.30, 0.25, 0.21))
	else:
		_add_warm_windows(Vector3(0, 0, -45), 3.0)
	# 城内花树/街灯：对照参考图的粉花树 + 暖色灯笼。
	_spawn_model(TREE_MODELS[0], Vector3(-16.0, 0, -21.5), 0.0, 1.15)
	_spawn_model(TREE_MODELS[0], Vector3(16.0, 0, -21.5), 0.0, 1.15)
	_spawn_model(SMITHY, Vector3(-27, 0, -39), PI)
	_spawn_model(GRANARY, Vector3(27, 0, -39), PI)
	_spawn_model(WATCHTOWER, Vector3(0, 0, -23), PI)
	for x: float in [-5.5, 5.5]:
		_add_torch(Vector3(x, 0, -24.5))
		_add_torch(Vector3(x, 0, -34.0))
	var hall_fill := OmniLight3D.new()
	hall_fill.position = Vector3(0, 2.8, -51.5)
	hall_fill.omni_range = 10.0
	hall_fill.light_energy = 2.4
	hall_fill.light_color = Color(1.0, 0.55, 0.24)
	hall_fill.shadow_enabled = false
	add_child(hall_fill)

	# 城内农田与生活道具
	_spawn_model("res://assets/glb/props/field_patch.glb", Vector3(-20, 0, -30.0))
	_spawn_model("res://assets/glb/props/field_patch.glb", Vector3(20, 0, -30.0))
	_spawn_model("res://assets/glb/props/well.glb", Vector3(-4, 0, -31))
	_spawn_model("res://assets/glb/props/cart.glb", Vector3(4, 0, -31.5))
	_spawn_model("res://assets/glb/props/barricade.glb", Vector3(-11.5, 0, -22.5))
	_spawn_model("res://assets/glb/props/barricade.glb", Vector3(11.5, 0, -22.5))
	_spawn_model("res://assets/glb/props/banner.glb", Vector3(-16, 0, -22.5))
	_spawn_model("res://assets/glb/props/banner.glb", Vector3(16, 0, -22.5))


func _tint_model(node: Node3D, tint: Color) -> void:
	for child: Node in node.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := child as MeshInstance3D
		if mesh_instance.mesh == null:
			continue
		for surface: int in mesh_instance.mesh.get_surface_count():
			var material := mesh_instance.get_active_material(surface)
			if material is StandardMaterial3D:
				var copy := (material as StandardMaterial3D).duplicate() as StandardMaterial3D
				copy.albedo_color = tint
				mesh_instance.set_surface_override_material(surface, copy)


func _add_torch(pos: Vector3) -> void:
	var post := _box(Vector3(0.16, 2.3, 0.16), pos + Vector3(0, 1.15, 0), Color(0.22, 0.15, 0.10))
	post.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lantern := _box(Vector3(0.42, 0.55, 0.42), pos + Vector3(0, 2.45, 0), Color(1.0, 0.72, 0.28))
	lantern.material_override = _warm_glow_material()
	lantern.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0, 2.45, 0)
	light.omni_range = 7.0
	light.light_energy = 0.82
	light.light_color = Color(1.0, 0.55, 0.24)
	light.shadow_enabled = false
	add_child(light)


func _warm_glow_material() -> StandardMaterial3D:
	if _window_material == null:
		_window_material = StandardMaterial3D.new()
		_window_material.albedo_color = Color(1.0, 0.72, 0.32)
		_window_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_window_material.emission_enabled = true
		_window_material.emission = Color(1.0, 0.55, 0.2)
		_window_material.emission_energy_multiplier = 2.2
	return _window_material


func _add_warm_windows(pos: Vector3, spread: float) -> void:
	# 民居在代码里旋转 PI，正面朝 -Z；窗灯贴在正立面外侧。
	var light := OmniLight3D.new()
	light.position = pos + Vector3(0, 1.6, -4.1)
	light.omni_range = 5.0
	light.light_energy = 1.45
	light.light_color = Color(1.0, 0.58, 0.26)
	light.shadow_enabled = false
	add_child(light)
	var offsets := [-1.15, 1.15] if spread <= 2.2 else [-2.2, 0.0, 2.2]
	for offset: float in offsets:
		var pane := MeshInstance3D.new()
		var mesh := BoxMesh.new()
		mesh.size = Vector3(0.54, 0.72, 0.06)
		pane.mesh = mesh
		pane.material_override = _warm_glow_material()
		pane.position = pos + Vector3(offset, 1.85, -2.62)
		pane.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(pane)


func _build_flags() -> void:
	if _loaded_models > 0:
		return
	for x: float in [-18.0, -8.0, 8.0, 18.0]:
		_box(Vector3(0.16, 0.16, 1.4), Vector3(x, 3.4, WALL_Z + 1.2), Color(0.28, 0.22, 0.15))
		var flame := _box(Vector3(0.3, 0.4, 0.3), Vector3(x, 4.2, WALL_Z + 1.2), Color(1.0, 0.55, 0.2))
		var flame_material := StandardMaterial3D.new()
		flame_material.albedo_color = Color(1.0, 0.5, 0.15)
		flame_material.emission_enabled = true
		flame_material.emission = Color(1.0, 0.45, 0.12)
		flame_material.emission_energy_multiplier = 1.6
		flame.material_override = flame_material
	_spawn_model("res://assets/glb/props/banner.glb", Vector3(-14, WALL_HEIGHT, WALL_Z - 0.9))
	_spawn_model("res://assets/glb/props/banner.glb", Vector3(14, WALL_HEIGHT, WALL_Z - 0.9))
	_spawn_model("res://assets/glb/props/banner.glb", Vector3(-27, WALL_HEIGHT, WALL_Z - 0.9))
	_spawn_model("res://assets/glb/props/banner.glb", Vector3(27, WALL_HEIGHT, WALL_Z - 0.9))


func _build_field_decor() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1559
	var loaded := 0
	for i in 8:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * rng.randf_range(38.0, 46.0)
		var z := rng.randf_range(-8.0, 30.0)
		var tree_path: String = TREE_MODELS[i % TREE_MODELS.size()]
		if _spawn_model(tree_path, Vector3(x, 0, z), 0.0, 1.15) != null:
			loaded += 1
	for i in 11:
		var x := -60.0 + i * 12.0
		if _spawn_model(TREE_MODELS[i % TREE_MODELS.size()], Vector3(x, 0, 88.0 + (i % 2) * 4.0), 0.0, 1.5) != null:
			loaded += 1
	for i in 14:
		var x := -90.0 + i * 13.0
		if _spawn_model(TREE_MODELS[i % TREE_MODELS.size()], Vector3(x, 0, 122.0 + (i % 3) * 8.0), 0.0, 1.6) != null:
			loaded += 1
	for i in 4:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * rng.randf_range(36.0, 42.0)
		var z := rng.randf_range(-4.0, 18.0)
		if _spawn_model("res://assets/glb/props/rock_a.glb", Vector3(x, 0, z)) != null:
			loaded += 1
	# 战场边缘的花树，强化参考图的粉花/绿地层次。
	_spawn_model(TREE_MODELS[0], Vector3(21.5, 0, -10.0), 0.0, 1.0)
	_spawn_model(TREE_MODELS[0], Vector3(-21.5, 0, 18.0), 0.0, 1.0)
	# 城门外的拒马
	for x: float in [-16.0, 16.0]:
		if _spawn_model("res://assets/glb/props/barricade.glb", Vector3(x, 0, -12.5)) != null:
			loaded += 1
	if loaded >= 6:
		return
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
	for x: float in [-9.0, 9.0]:
		_box(Vector3(2.4, 0.25, 0.25), Vector3(x, 0.9, -14.5), Color(0.35, 0.27, 0.18))
		_box(Vector3(0.25, 0.25, 2.4), Vector3(x, 0.9, -14.5), Color(0.35, 0.27, 0.18))


func wall_attack_point(x: float) -> Vector3:
	return Vector3(clampf(x, -30.0, 30.0), 0, WALL_Z + 1.7)


func set_damage_ratio(ratio: float) -> void:
	if wall_material != null:
		wall_material.albedo_color = _wall_base.lerp(Color(0.30, 0.18, 0.16), clampf(1.0 - ratio, 0.0, 1.0))
	if gate_material != null:
		gate_material.albedo_color = _gate_base.lerp(Color(0.18, 0.10, 0.08), clampf(1.0 - ratio, 0.0, 1.0))
	if wall_segments.is_empty():
		return
	var hide_count := 0
	if ratio < 0.6:
		hide_count = 1
	if ratio < 0.35:
		hide_count = 3
	if ratio < 0.15:
		hide_count = 5
	var order := [2, 0, 5, 1, 6, 7, 3, 4]
	var rng := RandomNumberGenerator.new()
	rng.seed = 1559
	for index in mini(hide_count, wall_segments.size()):
		var segment_index: int = order[index % order.size()]
		if segment_index >= wall_segments.size() or segment_hidden[segment_index]:
			continue
		segment_hidden[segment_index] = true
		var segment: Node3D = wall_segments[segment_index]
		segment.visible = false
		var position: Vector3 = wall_segment_positions[segment_index]
		var damaged_path: String = WALL_DAMAGED_MODELS.get(String(Run.wall_material), "")
		if damaged_path != "":
			_spawn_model(damaged_path, position)
		for piece in 4:
			var rubble := _box(
				Vector3(rng.randf_range(0.8, 1.8), rng.randf_range(0.4, 1.0), rng.randf_range(0.8, 1.6)),
				position + Vector3(rng.randf_range(-3.0, 3.0), 0.3, rng.randf_range(-1.0, 1.0)),
				Color(0.36, 0.34, 0.30)
			)
			rubble.rotation.y = rng.randf_range(0.0, 3.14)
