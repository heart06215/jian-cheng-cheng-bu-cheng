class_name FortBuilder
extends Node3D
## 灰盒 + 体素模型混合的永昌堡：固定轮廓城墙、城门、敌台塔位、城内房舍与河渠。
## 模型存在时替换灰盒；缺失时自动回退。碰撞始终由代码生成。

const WALL_Z := -20.0
const WALL_HEIGHT := 6.0
const WALL_HALF_WIDTH := 44.2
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
const GATE_DAMAGED_MODEL := "res://assets/glb/fort/gate_damaged.glb"
const GROUND_V2 := "res://assets/glb/fort/battlefield_ground_v2.glb"
const GROUND_TILE_DIR := "res://assets/glb/fort/ground/"
const GROUND_LAYOUT := "res://content/ground_layout.json"
const LANDING_SHORE := "res://assets/glb/fort/landing_shore.glb"
const PALISADE := "res://assets/glb/fort/palisade.glb"
const PALISADE_DAMAGED := "res://assets/glb/fort/palisade_damaged.glb"
const CAMP_GATE := "res://assets/glb/fort/camp_gate.glb"
const CAMP_GATE_DAMAGED := "res://assets/glb/fort/camp_gate_damaged.glb"
const BASTION_MODEL := "res://assets/glb/fort/bastion.glb"
const CITY_HALL := "res://assets/glb/fort/city_hall.glb"
const SMITHY := "res://assets/glb/fort/smithy.glb"
const GRANARY := "res://assets/glb/fort/granary.glb"
const WATCHTOWER := "res://assets/glb/fort/watchtower.glb"
const WATERFALL := "res://assets/glb/fort/waterfall.glb"
## 2026-11-23：城内取消民居（house_*.glb 弃用）。以下为新增功能建筑与水系路径，文件缺失时用方块占位。
const BARRACKS := "res://assets/glb/fort/barracks.glb"
const MARKET := "res://assets/glb/fort/market_stall.glb"
const LOGGING_CAMP := "res://assets/glb/fort/logging_camp.glb"
const FARM_FISHERY := "res://assets/glb/fort/farm_fishery.glb"  # 农田与渔港合并为一个大院
const RIVERBANK := "res://assets/glb/fort/riverbank.glb"
const BRIDGE := "res://assets/glb/fort/bridge.glb"
const TREE_MODELS := ["res://assets/glb/props/tree_a.glb", "res://assets/glb/props/tree_b.glb", "res://assets/glb/props/tree_c.glb"]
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
## SOL-GS-01 模块化地面是否启用；启用后不再铺旧代码草地/石板。
var _using_ground_tiles: bool = false
## 静态小件（树/石/田畦/苇丛）先攒 Transform，最后按模型合并成 MultiMesh，减少 draw call 与每棵树的 WorldLOD 脚本。
var _model_batches: Dictionary = {}
var wall_segments: Array[Node3D] = []
var wall_segment_positions: Array[Vector3] = []
var segment_hidden: Array[bool] = []
## 视野虚化候选：城墙/翼墙/侧墙/城门/敌台。塔身由 BattleRoot 的 TowerSlot 另加。
var occlusion_nodes: Array[Node3D] = []
var gate_door: MeshInstance3D = null
var gate_node: Node3D = null
var gate_damaged_spawned: bool = false
var _window_material: StandardMaterial3D


func build() -> void:
	occlusion_nodes.clear()
	_build_ground()
	_build_wall()
	_build_side_walls()
	_build_gate()
	_build_bastions()
	_build_city()
	_build_flags()
	_build_field_decor()
	_build_flank_scenery()
	_flush_model_batches()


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
	var lod1_path := relative_path.get_basename() + "_lod1.glb"
	if ResourceLoader.exists(lod1_path):
		var low_packed: Resource = load(lod1_path)
		if low_packed is PackedScene:
			var low := (low_packed as PackedScene).instantiate() as Node3D
			if low != null:
				var wrapper := WorldLOD.new()
				wrapper.position = pos
				wrapper.rotation.y = rotation_y
				if not is_equal_approx(model_scale, 1.0):
					wrapper.scale = Vector3.ONE * model_scale
				add_child(wrapper)
				VoxelModel.apply_vertex_colors(node)
				VoxelModel.apply_vertex_colors(low)
				wrapper.setup(node, low, 62.0)
				_loaded_models += 1
				return wrapper
	add_child(node)
	node.position = pos
	node.rotation.y = rotation_y
	if not is_equal_approx(model_scale, 1.0):
		node.scale = Vector3.ONE * model_scale
	VoxelModel.apply_vertex_colors(node)
	_loaded_models += 1
	return node


func _batch_model(relative_path: String, pos: Vector3, rotation_y: float = 0.0, model_scale: float = 1.0) -> bool:
	if not ResourceLoader.exists(relative_path):
		return false
	# 批量摆件都在远景/侧翼，优先用 LOD1 资产，减少 MultiMesh 的总三角面。
	var batch_path := relative_path
	var lod1_path := relative_path.get_basename() + "_lod1.glb"
	if ResourceLoader.exists(lod1_path):
		batch_path = lod1_path
	var basis := Basis(Vector3.UP, rotation_y).scaled(Vector3.ONE * model_scale)
	var bucket: Array[Transform3D]
	if _model_batches.has(batch_path):
		bucket = _model_batches[batch_path]
	else:
		bucket = []
		_model_batches[batch_path] = bucket
	bucket.append(Transform3D(basis, pos))
	_loaded_models += 1
	return true


func _flush_model_batches() -> void:
	for relative_path: String in _model_batches.keys():
		var placements: Array[Transform3D] = _model_batches[relative_path]
		if not placements.is_empty():
			_scatter_multimesh(relative_path, placements)
	_model_batches.clear()


func _build_ground_tiles() -> bool:
	if not FileAccess.file_exists(GROUND_LAYOUT):
		return false
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(GROUND_LAYOUT))
	if not (parsed is Array):
		return false
	var buckets: Dictionary = {}
	var placed := 0
	for entry: Variant in parsed:
		if not (entry is Dictionary):
			continue
		var tile := String(entry.get("tile", ""))
		if tile == "":
			continue
		var path := GROUND_TILE_DIR + tile + ".glb"
		# 掌机/低画质直接用 LOD1，避免 110 格 × 550 面在移动端堆成 6 万面。
		var lod1_path := GROUND_TILE_DIR + tile + "_lod1.glb"
		if (Platform.is_handheld() or Meta.quality == "low") and ResourceLoader.exists(lod1_path):
			path = lod1_path
		if not ResourceLoader.exists(path):
			continue
		var yaw := deg_to_rad(float(entry.get("yaw", 0.0)))
		var pos := Vector3(float(entry.get("x", 0.0)), 0.0, float(entry.get("z", 0.0)))
		var bucket: Array[Transform3D]
		if buckets.has(path):
			bucket = buckets[path]
		else:
			bucket = []
			buckets[path] = bucket
		bucket.append(Transform3D(Basis(Vector3.UP, yaw), pos))
		placed += 1
	for path: String in buckets.keys():
		_scatter_multimesh(path, buckets[path])
	return placed > 0


func _build_ground_props() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 260127
	var prop_paths := [
		"res://assets/glb/props/stump_a.glb",
		"res://assets/glb/props/cart_broken.glb",
		"res://assets/glb/props/rock_cluster.glb",
		"res://assets/glb/props/grass_tuft.glb",
		"res://assets/glb/props/banner_fallen.glb",
		"res://assets/glb/props/spike_barrier.glb",
	]
	for i in 18:
		var path: String = prop_paths[i % prop_paths.size()]
		var side := -1.0 if i % 2 == 0 else 1.0
		var pos := Vector3(side * rng.randf_range(15.0, 18.5), 0, rng.randf_range(-12.0, 30.0))
		_spawn_model(path, pos, rng.randf_range(-PI, PI), rng.randf_range(0.8, 1.2))
	if Run.chapter_id == "ch01":
		_spawn_model("res://assets/glb/fort/straw_hut.glb", Vector3(-14, 0, -8), 0.0, 1.0)
		_spawn_model("res://assets/glb/fort/camp_fire.glb", Vector3(-9, 0, -6), 0.0, 1.0)
	_spawn_model(WATERFALL, Vector3(-28.5, 0, -15.5))


func _build_ground() -> void:
	_using_ground_tiles = _build_ground_tiles()
	if _using_ground_tiles:
		# SOL-GS-01 模块化地面已覆盖 x±44 / z−20…60；保留外围远景基底与海滩。
		_box(Vector3(220, 0.2, 220), Vector3(0, -0.12, 0), Color(0.20, 0.28, 0.18), self,
			_ground_material(Color(0.19, 0.27, 0.17), Color(0.28, 0.36, 0.21), 0.10))
		_spawn_model(LANDING_SHORE, Vector3(0, 0, 60))
		_build_ground_props()
		return
	if _spawn_model(GROUND_V2, Vector3(0, 0, 8)) != null:
		# 大地基底：新战场只覆盖官道与滩头，外围田野仍需一块远景地面承接树木和沙盘边缘。
		_box(Vector3(220, 0.2, 220), Vector3(0, -0.12, 0), Color(0.20, 0.28, 0.18), self,
			_ground_material(Color(0.19, 0.27, 0.17), Color(0.28, 0.36, 0.21), 0.10))
		_spawn_model(LANDING_SHORE, Vector3(0, 0, 36))
		_build_ground_props()
		return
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
	# 战场主路：夯土 / 石板交错，路口有车辙与路沿，不能是一整块灰色平台。
	var paving := [
		Color(0.43, 0.39, 0.31), Color(0.48, 0.43, 0.34),
		Color(0.38, 0.35, 0.29), Color(0.45, 0.40, 0.31),
	]
	for iz: int in range(0, 23):
		var z := -18.0 + iz * 2.4
		for ix: int in range(-6, 7):
			var x := ix * 3.0
			if absf(x) > 18.0:
				continue
			var shade: Color = paving[(ix + iz * 3 + 8) % paving.size()]
			var tile := _box(Vector3(2.86, 0.05, 2.28), Vector3(x, 0.055, z), shade)
			tile.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# 车辙与两侧路沿
	for x: float in [-3.1, 3.1]:
		_box(Vector3(0.20, 0.025, 54.0), Vector3(x, 0.085, 7.0), Color(0.27, 0.24, 0.19))
	for x: float in [-18.6, 18.6]:
		_box(Vector3(0.42, 0.18, 56.0), Vector3(x, 0.13, 7.0), Color(0.52, 0.49, 0.42))
	# 路侧拒马/木桩/草丛，让主路有边界和纵深。
	for z: int in range(-14, 31, 6):
		_box(Vector3(0.18, 1.3, 0.18), Vector3(-19.6, 0.65, z), Color(0.30, 0.22, 0.15))
		_box(Vector3(0.18, 1.3, 0.18), Vector3(19.6, 0.65, z + 3), Color(0.30, 0.22, 0.15))
		_box(Vector3(1.6, 0.22, 0.22), Vector3(-19.2, 0.9, z), Color(0.35, 0.27, 0.18))
		_box(Vector3(1.6, 0.22, 0.22), Vector3(19.2, 0.9, z + 3), Color(0.35, 0.27, 0.18))
	# 官道两侧的田畦：让战场边缘读成“城外田野”，而不是空平台。
	for side: float in [-1.0, 1.0]:
		for iz: int in range(0, 6):
			var z := -14.0 + iz * 8.0
			var x := side * 26.2
			_box(Vector3(6.2, 0.05, 6.4), Vector3(x, 0.045, z), Color(0.32, 0.27, 0.19))
			for row: int in range(4):
				_box(Vector3(5.6, 0.09, 0.22), Vector3(x, 0.12, z - 2.1 + row * 1.4), Color(0.24, 0.37, 0.16))
			_box(Vector3(0.16, 0.35, 6.8), Vector3(x - side * 3.1, 0.2, z), Color(0.24, 0.22, 0.17))
	# 道路向远处延伸，避免镜头看到“空地边缘”。
	_box(Vector3(12.0, 0.04, 210.0), Vector3(0, 0.025, 148.0), Color(0.30, 0.32, 0.27), self,
		_ground_material(Color(0.25, 0.28, 0.24), Color(0.38, 0.38, 0.31), 0.55))
	for x: float in [-4.6, 4.6]:
		_box(Vector3(0.18, 0.03, 205.0), Vector3(x, 0.05, 148.0), Color(0.23, 0.22, 0.18))
	for z: int in range(48, 230, 14):
		_box(Vector3(0.8, 0.1, 0.35), Vector3(5.5, 0.06, z), Color(0.35, 0.33, 0.28))
		_box(Vector3(0.8, 0.1, 0.35), Vector3(-5.5, 0.06, z), Color(0.35, 0.33, 0.28))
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


func _current_wall_model() -> String:
	if Run.chapter_id == "ch01" and String(Run.wall_material) == "earth":
		return PALISADE
	return String(WALL_MODELS.get(String(Run.wall_material), WALL_KIT))


func _current_damaged_wall_model() -> String:
	if Run.chapter_id == "ch01" and String(Run.wall_material) == "earth":
		return PALISADE_DAMAGED
	return String(WALL_DAMAGED_MODELS.get(String(Run.wall_material), ""))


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
	var wall_path := _current_wall_model()
	for i in 8:
		if i == 3 or i == 4:
			# 中央留给城门模型，避免墙段与门楼互相穿插
			continue
		var x := -28.0 + i * 8.0
		var segment := _spawn_model(wall_path, Vector3(x, 0, WALL_Z))
		if segment != null:
			wall_segments.append(segment)
			occlusion_nodes.append(segment)
			wall_segment_positions.append(Vector3(x, 0, WALL_Z))
			segment_hidden.append(false)
			loaded += 1
	# X 轴扩到 ±44.2 后，两侧各补两段翼墙，堵住侧翼缺口。
	for x: float in [-40.0, -36.0, 36.0, 40.0]:
		var wing := _spawn_model(wall_path, Vector3(x, 0, WALL_Z))
		if wing != null:
			wall_segments.append(wing)
			occlusion_nodes.append(wing)
			wall_segment_positions.append(Vector3(x, 0, WALL_Z))
			segment_hidden.append(false)
			loaded += 1
		else:
			_box(Vector3(8.0, WALL_HEIGHT, 2.2), Vector3(x, WALL_HEIGHT * 0.5, WALL_Z), _wall_base)
	# 城门宽 10.4m，正常墙段宽 8m；补两段 2.8m 的翼墙，堵住门楼两侧空隙。
	for x: float in [-6.6, 6.6]:
		var flank := _spawn_model(wall_path, Vector3(x, 0, WALL_Z))
		if flank != null:
			flank.scale.x *= 0.35
			occlusion_nodes.append(flank)
		else:
			_box(Vector3(2.8, WALL_HEIGHT, 2.2), Vector3(x, WALL_HEIGHT * 0.5, WALL_Z), _wall_base)
	if loaded >= 4:
		return
	_build_wall_boxes()


func _build_side_walls() -> void:
	var wall_path := _current_wall_model()
	for side: float in [-1.0, 1.0]:
		for z: int in [-24, -32, -40, -48]:
			var pos := Vector3(side * WALL_HALF_WIDTH, 0, z)
			var segment := _spawn_model(wall_path, pos, PI * 0.5)
			if segment == null:
				_box(Vector3(2.2, WALL_HEIGHT, 8.0), Vector3(pos.x, WALL_HEIGHT * 0.5, z), _wall_base)
			else:
				occlusion_nodes.append(segment)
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
	var count := int(ceil(WALL_HALF_WIDTH * 2.0 / 2.1)) + 1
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
	var camp := Run.chapter_id == "ch01"
	gate_node = _spawn_model(CAMP_GATE if camp else GATE_MODEL, Vector3(0, 0, WALL_Z))
	if gate_node != null:
		occlusion_nodes.append(gate_node)
		_add_gate_board(6.1 if camp else 9.25, "乡勇营寨" if camp else "永昌堡")
		if not camp:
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
	occlusion_nodes.append(gate)

	for x: float in [-4.7, 4.7]:
		_box(Vector3(1.1, WALL_HEIGHT + 1.2, 3.2), Vector3(x, (WALL_HEIGHT + 1.2) * 0.5, WALL_Z - 0.2), Color(0.44, 0.42, 0.38))
	for i in 3:
		_box(Vector3(8.6, 0.35, 0.35), Vector3(0, 1.4 + i * 1.8, WALL_Z + 1.35), Color(0.20, 0.16, 0.12))
	_box(Vector3(11.5, 0.5, 3.6), Vector3(0, WALL_HEIGHT + 1.3, WALL_Z), Color(0.36, 0.30, 0.24))
	_box(Vector3(7.2, 4.4, 0.25), Vector3(0, 2.2, WALL_Z - 1.35), Color(0.14, 0.11, 0.09))
	for i in 4:
		_box(Vector3(0.28, 4.4, 0.3), Vector3(-2.4 + i * 1.6, 2.2, WALL_Z - 1.5), Color(0.24, 0.18, 0.13))
	_box(Vector3(8.2, 0.4, 0.35), Vector3(0, 4.55, WALL_Z - 1.5), Color(0.30, 0.23, 0.17))
	_add_gate_board(8.05, "乡勇营寨" if Run.chapter_id == "ch01" else "永昌堡")
	if Run.chapter_id != "ch01":
		_build_gate_door()


func _add_gate_board(height: float, text: String = "永昌堡") -> void:
	var board := Label3D.new()
	board.text = text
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
		var bastion := _spawn_model(BASTION_MODEL, pos)
		if bastion == null:
			_box(Vector3(4.2, 0.9, 4.2), pos + Vector3(0, 0.45, 0), Color(0.44, 0.42, 0.37))
		else:
			occlusion_nodes.append(bastion)


func _build_city() -> void:
	# 2026-11-23 新布局（见 docs/handoff/astra_voxel_assets.md §3.2）：
	# 城内不再有民居，只保留功能/地标建筑；镜头近侧（−Z）靠河。
	# 正式模型存在则加载，缺失时用带“地标部件”的方块占位，保证现在就能认出每座建筑。
	_build_river()
	_build_streets()

	# 军事区（靠城门）
	_place_building(BARRACKS, Vector3(-20, 0, -26.5), PI * 0.5, "barracks")
	_place_building(SMITHY, Vector3(17, 0, -26.5), -PI * 0.5, "smithy")
	_place_building(WATCHTOWER, Vector3(6, 0, -23.5), -PI * 0.5, "watchtower")
	# 商贸区（十字街口）
	_place_building(GRANARY, Vector3(-16, 0, -38.5), 0.0, "granary")
	_place_building(MARKET, Vector3(15.5, 0, -38.5), 0.0, "market")
	# 礼制中轴：宗祠朝向石桥
	_place_building(CITY_HALL, Vector3(0, 0, -42), PI, "city_hall")
	# 生产区（靠河）
	_place_building(LOGGING_CAMP, Vector3(24.5, 0, -45), PI, "logging")
	# 农田/渔港：一个大院。原点在陆上部分底面中心，栈桥向河面（世界 −Z）伸出。
	_place_building(FARM_FISHERY, Vector3(-22, 0, -45.5), PI, "farm_fishery")

	# 广场与生活道具：空地靠道具和树填，不靠房子填。
	_spawn_model("res://assets/glb/props/well.glb", Vector3(0, 0, -33))
	_spawn_model("res://assets/glb/props/cart.glb", Vector3(10.5, 0, -34.2), PI * 0.5)
	_spawn_model("res://assets/glb/props/barricade.glb", Vector3(-3.5, 0, -22.4))
	_spawn_model("res://assets/glb/props/banner.glb", Vector3(-3.2, 0, -21.4))
	_spawn_model("res://assets/glb/props/banner.glb", Vector3(3.2, 0, -21.4))
	_spawn_model("res://assets/glb/props/crate_stack.glb", Vector3(10.8, 0, -35.5), PI * 0.5)
	_spawn_model("res://assets/glb/props/crate_stack.glb", Vector3(-10.8, 0, -35.5), -PI * 0.5)
	for p: Vector3 in [Vector3(-7.0, 0, -31.0), Vector3(7.0, 0, -31.0), Vector3(-15.0, 0, -47.0), Vector3(15.0, 0, -47.0)]:
		_spawn_model("res://assets/glb/props/lantern_post.glb", p)
	for p: Vector3 in [Vector3(-28.5, 0, -32.5), Vector3(28.5, 0, -32.5), Vector3(-12.5, 0, -45.5), Vector3(12.5, 0, -45.5)]:
		_spawn_model(TREE_MODELS[0], p, 0.0, 1.05)

	# 街灯：主街两侧 + 横街 + 河街，暖色灯笼形成夜间“动线”。
	for z: float in [-23.5, -28.0]:
		_add_torch(Vector3(-3.2, 0, z))
		_add_torch(Vector3(3.2, 0, z))
	for x: float in [-11.0, 11.0, -22.0, 22.0]:
		_add_torch(Vector3(x, 0, -31.2))
	for x: float in [-8.5, 8.5]:
		_add_torch(Vector3(x, 0, -46.8))
	# 宗祠门前与桥头的暖光，形成“过桥 → 见宗祠”的中轴对景。
	var hall_fill := OmniLight3D.new()
	hall_fill.position = Vector3(0, 2.8, -48.0)
	hall_fill.omni_range = 9.0
	hall_fill.light_energy = 2.0
	hall_fill.light_color = Color(1.0, 0.55, 0.24)
	hall_fill.shadow_enabled = false
	add_child(hall_fill)


func _build_river() -> void:
	# 河面 z −56.5…−49.5；驳岸顶 y=0.5；桥位 x −2.25…2.25 留空给石桥桥台。
	_box(Vector3(72.0, 0.05, 7.0), Vector3(0, 0.03, -53.0), Color(0.06, 0.23, 0.29))
	var bank_loaded := ResourceLoader.exists(RIVERBANK)
	for x: float in [-30.25, -22.25, -14.25, -6.25, 6.25, 14.25, 22.25, 30.25]:
		if bank_loaded:
			_spawn_model(RIVERBANK, Vector3(x, 0, -49.5), PI)
			_spawn_model(RIVERBANK, Vector3(x, 0, -56.5), 0.0)
		else:
			for z: float in [-49.5, -56.5]:
				_box(Vector3(8.0, 0.75, 1.0), Vector3(x, 0.125, z), Color(0.48, 0.46, 0.41))
				_box(Vector3(8.0, 0.25, 1.1), Vector3(x, 0.55, z), Color(0.64, 0.62, 0.56))
	if _spawn_model(BRIDGE, Vector3(0, 0, -53.0)) == null:
		_placeholder_bridge(Vector3(0, 0, -53.0))
	# 南岸芦苇
	for x: float in [-28.0, -12.0, 12.0, 28.0]:
		if _spawn_model("res://assets/glb/props/reed_patch.glb", Vector3(x, 0, -57.3)) == null:
			_box(Vector3(1.5, 0.5, 0.5), Vector3(x, 0.25, -57.3), Color(0.22, 0.30, 0.17))


func _build_streets() -> void:
	var paving := Color(0.50, 0.47, 0.40)
	var lane := Color(0.44, 0.41, 0.35)
	# 主街：城门 → 广场
	_box(Vector3(5.0, 0.04, 10.0), Vector3(0, 0.02, -25.0), paving)
	# 广场
	_box(Vector3(10.0, 0.045, 6.0), Vector3(0, 0.022, -33.0), paving)
	# 横街
	_box(Vector3(56.0, 0.035, 4.0), Vector3(0, 0.018, -33.0), lane)
	# 两条侧巷绕过宗祠通往河街
	for x: float in [-8.5, 8.5]:
		_box(Vector3(3.0, 0.035, 12.0), Vector3(x, 0.018, -42.0), lane)
	# 河街（西段让给农渔大院，从 x=−15.5 起）
	_box(Vector3(45.5, 0.035, 3.0), Vector3(7.25, 0.018, -48.0), lane)
	# 宗祠前到桥头的中轴步道
	_box(Vector3(4.5, 0.04, 2.5), Vector3(0, 0.02, -47.8), paving)


## 加载正式模型；缺失时用方块占位（占位同样带地标部件，便于现在就能区分建筑）。
func _place_building(path: String, pos: Vector3, rot_y: float, kind: String) -> Node3D:
	var node := _spawn_model(path, pos, rot_y)
	if node != null:
		_apply_building_level(node, kind)
		return node
	var holder := Node3D.new()
	holder.name = "Placeholder_" + kind
	holder.position = pos
	holder.rotation.y = rot_y
	add_child(holder)
	match kind:
		"barracks":
			_ph_barracks(holder)
		"smithy":
			_ph_smithy(holder)
		"market":
			_ph_market(holder)
		"logging":
			_ph_logging(holder)
		"farm_fishery":
			_ph_farm_fishery(holder)
		"granary":
			_ph_granary(holder)
		"watchtower":
			_ph_watchtower(holder)
		"city_hall":
			_ph_city_hall(holder)
	_apply_building_level(holder, kind)
	return holder


func _apply_building_level(node: Node3D, kind: String) -> void:
	var economy_key: String = String({"farm_fishery": "farm", "market": "trade"}.get(kind, kind))
	var level := int(Economy.levels.get(String(economy_key), 1))
	if level <= 1:
		return
	# 升级后的产业建筑更高，第三关能看出第二关留下的城池差异。
	var height := 1.0 + 0.10 * float(level - 1)
	node.scale.y *= height
	node.set_meta("city_level", level)


# ---- 占位体（局部坐标：底面中心为原点，正面朝 +Z；0.25 m 网格） ----

const PH_STONE := Color(0.48, 0.46, 0.41)
const PH_LIGHT_STONE := Color(0.64, 0.62, 0.56)
const PH_WOOD := Color(0.42, 0.29, 0.20)
const PH_DARK_WOOD := Color(0.25, 0.17, 0.12)
const PH_TILE := Color(0.31, 0.35, 0.37)
const PH_EARTH := Color(0.62, 0.52, 0.36)
const PH_CLOTH := Color(0.79, 0.75, 0.62)
const PH_GOLD := Color(0.79, 0.64, 0.29)
const PH_RED := Color(0.64, 0.23, 0.18)
const PH_IRON := Color(0.43, 0.42, 0.39)
const PH_INK := Color(0.14, 0.13, 0.11)


## 阶梯屋顶：从 y0 开始，每级退 step_in、升 0.25。
func _ph_roof(parent: Node3D, width: float, depth: float, y0: float, levels: int, step_in: float, color: Color, center: Vector3 = Vector3.ZERO) -> float:
	var y := y0
	for i in levels:
		var d := maxf(0.5, depth - i * step_in * 2.0)
		_box(Vector3(width, 0.25, d), center + Vector3(0, y + 0.125, 0), color, parent)
		y += 0.25
	return y


func _ph_lantern(parent: Node3D, pos: Vector3) -> void:
	var l := _box(Vector3(0.5, 0.5, 0.5), pos, PH_GOLD, parent, _warm_glow_material())
	l.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _ph_barracks(h: Node3D) -> void:
	_box(Vector3(9.5, 0.5, 6.5), Vector3(0, 0.25, 0), PH_STONE, h)
	_box(Vector3(9.0, 2.75, 5.5), Vector3(0, 0.5 + 1.375, 0), PH_WOOD, h)
	for x: float in [-4.25, -2.25, 2.25, 4.25]:
		_box(Vector3(0.5, 2.75, 0.25), Vector3(x, 1.875, 2.85), PH_DARK_WOOD, h)
	_box(Vector3(2.0, 2.25, 0.25), Vector3(0, 1.625, 2.8), PH_DARK_WOOD, h)
	_box(Vector3(2.0, 0.5, 0.25), Vector3(0, 3.0, 2.85), PH_CLOTH, h)
	_ph_roof(h, 10.0, 6.5, 3.25, 4, 0.5, PH_TILE)
	_ph_lantern(h, Vector3(-1.5, 2.4, 3.1))
	_ph_lantern(h, Vector3(1.5, 2.4, 3.1))
	# 校场（正面前方）
	_box(Vector3(7.0, 0.06, 7.0), Vector3(0, 0.03, 9.0), PH_EARTH, h)
	for c: Vector2 in [Vector2(-3.25, 5.75), Vector2(3.25, 5.75), Vector2(-3.25, 12.25), Vector2(3.25, 12.25)]:
		_box(Vector3(0.25, 1.0, 0.25), Vector3(c.x, 0.5, c.y), PH_DARK_WOOD, h)
	# 地标：7 m 营旗
	_box(Vector3(0.25, 7.0, 0.25), Vector3(2.5, 3.5, 10.5), PH_DARK_WOOD, h)
	_box(Vector3(0.5, 0.5, 0.5), Vector3(2.5, 7.25, 10.5), PH_GOLD, h)
	_box(Vector3(0.25, 1.75, 2.5), Vector3(2.5, 6.0, 9.15), PH_RED, h)
	_box(Vector3(0.25, 1.25, 0.75), Vector3(2.5, 5.75, 7.6), PH_RED, h)
	# 兵器架 + 战鼓
	_box(Vector3(2.0, 0.25, 0.5), Vector3(-2.0, 1.5, 7.0), PH_DARK_WOOD, h)
	for x: float in [-2.75, -2.25, -1.75, -1.25]:
		_box(Vector3(0.25, 1.75, 0.25), Vector3(x, 0.875, 7.0), PH_WOOD, h)
		_box(Vector3(0.25, 0.25, 0.25), Vector3(x, 1.875, 7.0), PH_IRON, h)
	_box(Vector3(1.0, 1.0, 1.0), Vector3(-2.0, 0.75, 11.0), PH_RED, h)
	_box(Vector3(1.25, 0.25, 1.25), Vector3(-2.0, 0.125, 11.0), PH_DARK_WOOD, h)


func _ph_smithy(h: Node3D) -> void:
	_box(Vector3(7.0, 0.25, 6.0), Vector3(0, 0.125, 0), PH_STONE, h)
	_box(Vector3(7.0, 2.75, 3.0), Vector3(0, 1.625, -1.5), Color(0.40, 0.38, 0.34), h)
	for x: float in [-3.25, -1.1, 1.1, 3.25]:
		_box(Vector3(0.5, 2.75, 0.5), Vector3(x, 1.625, 2.75), PH_DARK_WOOD, h)
	_ph_roof(h, 7.5, 6.5, 3.0, 3, 0.75, Color(0.22, 0.23, 0.24))
	# 炉膛 + 火光（自发光）
	_box(Vector3(1.5, 1.25, 1.25), Vector3(-1.5, 0.875, 0.3), PH_STONE, h)
	var fire := _box(Vector3(0.75, 0.5, 0.1), Vector3(-1.5, 0.75, 0.95), PH_GOLD, h, _warm_glow_material())
	fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var light := OmniLight3D.new()
	light.position = Vector3(-1.5, 1.0, 1.6)
	light.light_color = Color(1.0, 0.48, 0.18)
	light.light_energy = 1.8
	light.omni_range = 5.0
	light.shadow_enabled = false
	h.add_child(light)
	# 地标：粗烟囱
	_box(Vector3(1.0, 3.0, 1.0), Vector3(-1.5, 3.5, 0.3), PH_STONE, h)
	_box(Vector3(0.75, 0.5, 0.75), Vector3(-1.5, 5.25, 0.3), Color(0.36, 0.34, 0.31), h)
	# 铁砧、风箱、炭堆
	_box(Vector3(0.5, 0.5, 0.5), Vector3(1.0, 0.5, 1.2), PH_WOOD, h)
	_box(Vector3(0.75, 0.5, 0.5), Vector3(1.0, 1.0, 1.2), PH_IRON, h)
	_box(Vector3(1.0, 0.5, 0.75), Vector3(-2.75, 0.5, 0.4), Color(0.54, 0.42, 0.28), h)
	_box(Vector3(1.0, 0.5, 1.0), Vector3(2.5, 0.5, 0.0), PH_INK, h)


func _ph_market(h: Node3D) -> void:
	_box(Vector3(10.0, 0.25, 6.0), Vector3(0, 0.125, 0), PH_LIGHT_STONE, h)
	var goods := [PH_STONE, PH_RED, PH_EARTH]
	for i in 3:
		var cx := -3.25 + i * 3.25
		for c: Vector2 in [Vector2(-1.4, -1.4), Vector2(1.4, -1.4), Vector2(-1.4, 1.4), Vector2(1.4, 1.4)]:
			_box(Vector3(0.25, 2.5, 0.25), Vector3(cx + c.x, 1.5, c.y), PH_DARK_WOOD, h)
		# 条纹布棚：布米底 + 金色条
		_box(Vector3(3.25, 0.25, 3.25), Vector3(cx, 2.875, 0), PH_CLOTH, h)
		for sx: float in [-1.0, 0.0, 1.0]:
			_box(Vector3(0.5, 0.27, 3.27), Vector3(cx + sx, 2.875, 0), PH_GOLD, h)
		_box(Vector3(2.5, 1.0, 0.75), Vector3(cx, 0.75, 1.1), PH_WOOD, h)
		for g in 3:
			_box(Vector3(0.5, 0.5, 0.5), Vector3(cx - 0.75 + g * 0.75, 1.5, 1.1), goods[i], h)
	# 地标：竖幌子
	_box(Vector3(0.25, 4.0, 0.25), Vector3(5.25, 2.0, 2.25), PH_DARK_WOOD, h)
	_box(Vector3(0.25, 2.0, 0.75), Vector3(5.25, 2.75, 1.7), PH_GOLD, h)
	_box(Vector3(2.0, 1.0, 1.0), Vector3(-3.25, 0.75, -2.5), PH_DARK_WOOD, h)
	_ph_lantern(h, Vector3(0, 2.4, 0))


func _ph_logging(h: Node3D) -> void:
	_box(Vector3(8.0, 0.08, 6.0), Vector3(0, 0.04, 0), PH_EARTH, h)
	# 单坡工棚
	for x: float in [-3.75, -2.0, -0.25]:
		_box(Vector3(0.25, 2.5, 0.25), Vector3(x, 1.25, 1.2), PH_DARK_WOOD, h)
	_box(Vector3(3.75, 3.0, 0.25), Vector3(-2.0, 1.5, -1.4), PH_WOOD, h)
	_box(Vector3(4.25, 0.25, 1.25), Vector3(-2.0, 3.0, -0.9), PH_DARK_WOOD, h)
	_box(Vector3(4.25, 0.25, 1.25), Vector3(-2.0, 2.75, 0.3), PH_DARK_WOOD, h)
	_box(Vector3(4.25, 0.25, 0.75), Vector3(-2.0, 2.5, 1.3), PH_DARK_WOOD, h)
	# 地标：井字原木堆（6 层交叉）
	for layer in 6:
		var y := 0.25 + layer * 0.5
		for k: float in [-1.0, 0.0, 1.0]:
			if layer % 2 == 0:
				_box(Vector3(0.5, 0.5, 3.0), Vector3(2.0 + k, y, 0), PH_WOOD, h)
				_box(Vector3(0.26, 0.26, 3.02), Vector3(2.0 + k, y, 0), PH_EARTH, h)
			else:
				_box(Vector3(3.0, 0.5, 0.5), Vector3(2.0, y, k), PH_WOOD, h)
				_box(Vector3(3.02, 0.26, 0.26), Vector3(2.0, y, k), PH_EARTH, h)
	# 锯架、树桩
	_box(Vector3(2.0, 0.75, 0.5), Vector3(-1.5, 0.375, 2.3), PH_DARK_WOOD, h)
	_box(Vector3(2.5, 0.5, 0.5), Vector3(-1.5, 1.0, 2.3), PH_WOOD, h)
	for p: Vector2 in [Vector2(0.6, 2.4), Vector2(3.4, 2.4), Vector2(3.4, -2.4)]:
		_box(Vector3(0.75, 0.5, 0.75), Vector3(p.x, 0.25, p.y), PH_WOOD, h)


func _ph_farm_fishery(h: Node3D) -> void:
	# 局部坐标：陆上院落 12 × 7（x −6…6，z −3.5…3.5），+Z 朝河；栈桥 z 3.5…7.5 伸到河面上。
	_box(Vector3(12.0, 0.08, 7.0), Vector3(0, 0.04, 0), PH_EARTH, h)
	# 院墙：矮夯土墙 + 木桩，朝河一侧中间留门
	_box(Vector3(12.0, 0.75, 0.25), Vector3(0, 0.375, -3.4), PH_EARTH, h)
	for x: float in [-5.9, 5.9]:
		_box(Vector3(0.25, 0.75, 7.0), Vector3(x, 0.375, 0), PH_EARTH, h)
	for seg: Vector2 in [Vector2(-3.75, 4.5), Vector2(3.75, 4.5)]:
		_box(Vector3(seg.y, 0.75, 0.25), Vector3(seg.x, 0.375, 3.4), PH_EARTH, h)
	for x: float in [-1.5, 1.5]:
		_box(Vector3(0.5, 1.5, 0.5), Vector3(x, 0.75, 3.4), PH_DARK_WOOD, h)
	# 稻田 4 块（左半院）：田埂 + 秧苗色
	for c: Vector2 in [Vector2(-4.25, -1.5), Vector2(-1.75, -1.5), Vector2(-4.25, 1.0), Vector2(-1.75, 1.0)]:
		_box(Vector3(2.25, 0.06, 2.25), Vector3(c.x, 0.11, c.y), Color(0.24, 0.36, 0.38), h)
		for k: float in [-0.75, 0.0, 0.75]:
			_box(Vector3(2.0, 0.2, 0.25), Vector3(c.x, 0.2, c.y + k), Color(0.36, 0.42, 0.24), h)
	# 右半院：打谷场 + 稻草垛（地标之一）
	_box(Vector3(5.0, 0.06, 3.0), Vector3(3.0, 0.11, -1.75), Color(0.70, 0.62, 0.44), h)
	for c: Vector2 in [Vector2(1.75, -2.2), Vector2(4.25, -2.2)]:
		_box(Vector3(1.5, 0.75, 1.5), Vector3(c.x, 0.5, c.y), PH_EARTH, h)
		_box(Vector3(1.0, 0.5, 1.0), Vector3(c.x, 1.125, c.y), PH_CLOTH, h)
		_box(Vector3(0.5, 0.5, 0.5), Vector3(c.x, 1.625, c.y), PH_EARTH, h)
	# 开敞农具棚（单坡）
	for x: float in [1.25, 3.0, 4.75]:
		_box(Vector3(0.25, 2.25, 0.25), Vector3(x, 1.125, 1.75), PH_DARK_WOOD, h)
	_box(Vector3(4.25, 0.25, 1.5), Vector3(3.0, 2.375, 1.5), PH_DARK_WOOD, h)
	_box(Vector3(4.25, 0.25, 1.0), Vector3(3.0, 2.125, 0.4), PH_DARK_WOOD, h)
	for p: Vector2 in [Vector2(1.75, 0.8), Vector2(2.4, 0.8), Vector2(4.3, 0.6)]:
		_box(Vector3(0.5, 0.5, 0.5), Vector3(p.x, 0.35, p.y), PH_EARTH, h)
	# 地标：晾网架（竖网格，最高 3.25 m），立在院门边
	for x: float in [4.0, 5.5]:
		_box(Vector3(0.25, 3.0, 0.25), Vector3(x, 1.5, 2.9), PH_DARK_WOOD, h)
	_box(Vector3(1.75, 0.25, 0.25), Vector3(4.75, 3.125, 2.9), PH_DARK_WOOD, h)
	for i in 3:
		_box(Vector3(0.1, 2.25, 0.1), Vector3(4.25 + i * 0.5, 1.8, 2.9), PH_CLOTH, h)
	for j in 4:
		_box(Vector3(1.4, 0.1, 0.1), Vector3(4.75, 0.9 + j * 0.55, 2.9), PH_CLOTH, h)
	# 栈桥：从院门伸到河面（驳岸顶 0.5 m 之上）
	_box(Vector3(3.0, 0.25, 4.0), Vector3(0, 0.625, 5.5), PH_WOOD, h)
	for x: float in [-1.25, 1.25]:
		for z: float in [5.0, 7.25]:
			_box(Vector3(0.25, 1.25, 0.25), Vector3(x, 0.0, z), PH_DARK_WOOD, h)
		_box(Vector3(0.25, 0.75, 0.25), Vector3(x, 1.125, 7.25), PH_DARK_WOOD, h)
	# 渔船
	_box(Vector3(1.25, 0.5, 3.0), Vector3(2.6, 0.2, 6.0), PH_WOOD, h)
	_box(Vector3(0.75, 0.26, 2.0), Vector3(2.6, 0.36, 6.0), PH_DARK_WOOD, h)
	_box(Vector3(0.5, 0.5, 0.5), Vector3(-0.75, 0.95, 6.5), PH_EARTH, h)


func _ph_granary(h: Node3D) -> void:
	for x: float in [-2.25, 0.0, 2.25]:
		for z: float in [-1.0, 1.0]:
			_box(Vector3(0.5, 0.75, 0.5), Vector3(x - 1.25, 0.375, z), PH_DARK_WOOD, h)
	_box(Vector3(4.0, 0.25, 4.0), Vector3(-1.25, 0.875, 0), PH_WOOD, h)
	_box(Vector3(4.0, 2.5, 3.5), Vector3(-1.25, 2.25, 0), PH_WOOD, h)
	_ph_roof(h, 4.5, 4.5, 3.5, 3, 0.5, PH_TILE, Vector3(-1.25, 0, 0))
	# 地标：阶梯近似的圆形粮囤
	var cx := 2.0
	for layer in 6:
		var y := 0.25 + layer * 0.5
		_box(Vector3(2.5, 0.5, 1.5), Vector3(cx, y, 0), PH_EARTH, h)
		_box(Vector3(1.5, 0.5, 2.5), Vector3(cx, y, 0), PH_EARTH, h)
		_box(Vector3(2.0, 0.5, 2.0), Vector3(cx, y, 0), PH_EARTH, h)
	_box(Vector3(2.0, 0.5, 2.0), Vector3(cx, 3.25, 0), PH_CLOTH, h)
	_box(Vector3(1.25, 0.5, 1.25), Vector3(cx, 3.75, 0), PH_CLOTH, h)
	_box(Vector3(0.5, 0.5, 0.5), Vector3(cx, 4.25, 0), PH_EARTH, h)


func _ph_watchtower(h: Node3D) -> void:
	_box(Vector3(4.0, 1.0, 4.0), Vector3(0, 0.5, 0), PH_STONE, h)
	for c: Vector2 in [Vector2(-1.75, -1.75), Vector2(1.75, -1.75), Vector2(-1.75, 1.75), Vector2(1.75, 1.75)]:
		_box(Vector3(0.5, 7.0, 0.5), Vector3(c.x, 4.5, c.y), PH_DARK_WOOD, h)
	for y: float in [3.5, 6.0]:
		_box(Vector3(4.0, 0.25, 0.25), Vector3(0, y, 1.75), PH_DARK_WOOD, h)
		_box(Vector3(4.0, 0.25, 0.25), Vector3(0, y, -1.75), PH_DARK_WOOD, h)
	_box(Vector3(4.5, 0.25, 4.5), Vector3(0, 8.0, 0), PH_WOOD, h)
	_box(Vector3(4.5, 0.75, 0.25), Vector3(0, 8.5, 2.15), PH_WOOD, h)
	_box(Vector3(4.5, 0.75, 0.25), Vector3(0, 8.5, -2.15), PH_WOOD, h)
	var y := _ph_roof(h, 5.0, 5.0, 9.25, 3, 0.75, PH_TILE)
	_box(Vector3(0.5, 0.5, 0.5), Vector3(0, y + 0.25, 0), PH_TILE, h)
	_ph_lantern(h, Vector3(0, 8.75, 0))


func _ph_city_hall(h: Node3D) -> void:
	_box(Vector3(12.5, 0.75, 9.5), Vector3(0, 0.375, 0), PH_LIGHT_STONE, h)
	for i in 3:
		_box(Vector3(4.0, 0.25, 0.5), Vector3(0, 0.125 + i * 0.25, 5.0 - i * 0.5), PH_LIGHT_STONE, h)
	_box(Vector3(11.0, 3.0, 6.5), Vector3(0, 2.25, -0.75), PH_CLOTH, h)
	_box(Vector3(11.0, 0.5, 6.6), Vector3(0, 1.0, -0.75), PH_STONE, h)
	for i in 6:
		_box(Vector3(0.5, 3.0, 0.5), Vector3(-5.0 + i * 2.0, 2.25, 3.9), PH_DARK_WOOD, h)
	_box(Vector3(2.5, 2.5, 0.25), Vector3(0, 2.0, 2.55), PH_DARK_WOOD, h)
	_box(Vector3(3.0, 0.75, 0.25), Vector3(0, 3.6, 2.6), PH_INK, h)
	# 地标：重檐（下檐 + 墙身 + 上檐）
	var y := _ph_roof(h, 12.5, 9.5, 3.75, 4, 0.5, PH_TILE)
	_box(Vector3(9.0, 0.75, 4.5), Vector3(0, y + 0.375, -0.25), PH_CLOTH, h)
	y = _ph_roof(h, 10.5, 6.5, y + 0.75, 4, 0.5, PH_TILE, Vector3(0, 0, -0.25))
	for x: float in [-4.75, 4.75]:
		_box(Vector3(0.5, 0.5, 0.75), Vector3(x, y + 0.25, -0.25), PH_TILE, h)
	_ph_lantern(h, Vector3(-3.0, 3.0, 4.2))
	_ph_lantern(h, Vector3(3.0, 3.0, 4.2))
	for x: float in [-2.75, 2.75]:
		_box(Vector3(1.0, 1.25, 1.5), Vector3(x, 0.625, 5.6), PH_LIGHT_STONE, h)


func _placeholder_bridge(pos: Vector3) -> void:
	var h := Node3D.new()
	h.name = "Placeholder_bridge"
	h.position = pos
	add_child(h)
	# 桥面阶梯：两端 0.5 m 升到中间约 1.6 m
	var steps := [0.5, 0.75, 1.0, 1.25, 1.5, 1.5, 1.25, 1.0, 0.75, 0.5]
	for i in steps.size():
		var z := -4.0 + 0.4 + i * 0.8
		var top: float = steps[i]
		_box(Vector3(4.5, 0.25, 0.8), Vector3(0, top - 0.125, z), PH_LIGHT_STONE, h)
	# 桥台与拱：两端实心桥台，中间 4 级留空 = 阶梯拱洞；两侧桥栏随桥面升降。
	for i in steps.size():
		var z := -4.0 + 0.4 + i * 0.8
		var top: float = steps[i]
		if i < 3 or i > 6:
			var hgt := top + 0.5
			_box(Vector3(4.5, hgt - 0.25, 0.8), Vector3(0, (hgt - 0.25) * 0.5 - 0.5, z), PH_STONE, h)
		else:
			_box(Vector3(4.5, 0.25, 0.8), Vector3(0, top - 0.375, z), PH_STONE, h)
		for side: float in [-2.1, 2.1]:
			_box(Vector3(0.3, 0.75, 0.8), Vector3(side, top + 0.375, z), PH_STONE, h)
	for side: float in [-2.1, 2.1]:
		for z: float in [-3.6, 0.0, 3.6]:
			var top2: float = 1.5 if z == 0.0 else 0.5
			_box(Vector3(0.5, 1.0, 0.5), Vector3(side, top2 + 0.5, z), PH_LIGHT_STONE, h)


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
	# 2026-11-30：战场扩到 ±44.2 后，原 38–46 m 的树会站在战区里；
	# 全部移到翼墙之外，战区两侧改由低矮草丛/苇丛铺底。
	for i in 8:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * rng.randf_range(50.0, 58.0)
		var z := rng.randf_range(-14.0, 30.0)
		var tree_path: String = TREE_MODELS[i % TREE_MODELS.size()]
		if _batch_model(tree_path, Vector3(x, 0, z), 0.0, 1.15):
			loaded += 1
	for i in 11:
		var x := -120.0 + i * 24.0 + rng.randf_range(-7.0, 7.0)
		if _batch_model(TREE_MODELS[i % TREE_MODELS.size()], Vector3(x, 1.45, 180.0 + rng.randf_range(-6.0, 12.0)), rng.randf_range(0.0, TAU), rng.randf_range(1.25, 1.8)):
			loaded += 1
	for i in 14:
		var x := -160.0 + i * 24.0 + rng.randf_range(-8.0, 8.0)
		if _batch_model(TREE_MODELS[(i + 1) % TREE_MODELS.size()], Vector3(x, 1.45, 198.0 + rng.randf_range(-8.0, 16.0)), rng.randf_range(0.0, TAU), rng.randf_range(1.3, 1.9)):
			loaded += 1
	for i in 4:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * rng.randf_range(48.0, 56.0)
		var z := rng.randf_range(-4.0, 18.0)
		if _batch_model("res://assets/glb/props/rock_a.glb", Vector3(x, 0, z)):
			loaded += 1
	# 战场边缘的树：站在翼墙外，只露出树冠给场内做框景。
	_batch_model(TREE_MODELS[0], Vector3(47.5, 0, -10.0), 0.0, 1.0)
	_batch_model(TREE_MODELS[0], Vector3(-47.5, 0, 18.0), 0.0, 1.0)
	# 城门外的拒马
	for x: float in [-16.0, 16.0]:
		if _spawn_model("res://assets/glb/props/barricade.glb", Vector3(x, 0, -12.5)) != null:
			loaded += 1
	if loaded >= 6:
		return
	for i in 9:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * rng.randf_range(48.0, 56.0)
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
	return Vector3(clampf(x, -WALL_HALF_WIDTH, WALL_HALF_WIDTH), 0, WALL_Z + 1.7)


func set_damage_ratio(ratio: float) -> void:
	if wall_material != null:
		wall_material.albedo_color = _wall_base.lerp(Color(0.30, 0.18, 0.16), clampf(1.0 - ratio, 0.0, 1.0))
	if gate_material != null:
		gate_material.albedo_color = _gate_base.lerp(Color(0.18, 0.10, 0.08), clampf(1.0 - ratio, 0.0, 1.0))
	if ratio < 0.3 and gate_node != null and is_instance_valid(gate_node) and not gate_damaged_spawned:
		gate_damaged_spawned = true
		gate_node.visible = false
		_spawn_model(CAMP_GATE_DAMAGED if Run.chapter_id == "ch01" else GATE_DAMAGED_MODEL, Vector3(0, 0, WALL_Z))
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
		var damaged_path := _current_damaged_wall_model()
		if damaged_path != "":
			_spawn_model(damaged_path, position)
		for piece in 4:
			var rubble := _box(
				Vector3(rng.randf_range(0.8, 1.8), rng.randf_range(0.4, 1.0), rng.randf_range(0.8, 1.6)),
				position + Vector3(rng.randf_range(-3.0, 3.0), 0.3, rng.randf_range(-1.0, 1.0)),
				Color(0.36, 0.34, 0.30)
			)
			rubble.rotation.y = rng.randf_range(0.0, 3.14)


# ---------------------------------------------------------------- 战场两侧布景（2026-11-30）
## 用户反馈：战场外只有一块模糊的远景地面。这里用已交付的体素环境资产
## （树林、民居、草棚、望楼、田块、苇丛、礁石、倭船）把两侧与海滩外延补齐；
## 战区外的高物件全部放在翼墙 |x| > 47 之外，不挡住战斗。

func _build_flank_scenery() -> void:
	var handheld := Platform.is_handheld()
	_build_sea_and_far_shore()
	if not _using_ground_tiles:
		_build_flank_grass_mesh()
		_build_flank_ground_tiles(handheld)
	_build_flank_village(handheld)
	_build_flank_fields(handheld)
	_build_flank_groves(handheld)
	_build_flank_ground_cover(handheld)


## 海滩之外的水面与对岸林带：让战场远端是一条海线，而不是草地一直铺到天边。
func _build_sea_and_far_shore() -> void:
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.055, 0.20, 0.255)
	water.roughness = 0.16
	water.metallic = 0.30
	var plane := PlaneMesh.new()
	plane.size = Vector2(340.0, 96.0)
	var sea := MeshInstance3D.new()
	sea.name = "Sea"
	sea.mesh = plane
	sea.material_override = water
	# 远景人群（FarHorde）站在 z 62–96 的陆地上，海面必须从它后面开始。
	sea.position = Vector3(0, 0.02, 145.0)
	sea.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(sea)

	# 对岸低丘：顶面 1.45 m，承接远处的树列。
	_box(Vector3(340, 2.4, 64), Vector3(0, 0.35, 196), Color(0.15, 0.22, 0.14), self)

	var rng := RandomNumberGenerator.new()
	rng.seed = 1559
	# 近岸礁石：把沙滩与水面交界打散。
	for i in 12:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * rng.randf_range(24.0, 46.0)
		var z := rng.randf_range(46.0, 58.0)
		_batch_model("res://assets/glb/props/rock_cluster.glb", Vector3(x, 0, z), rng.randf_range(0.0, TAU), rng.randf_range(0.9, 1.7))
	# 三艘倭船压在海面上（船首朝 −Z，即朝城门）。
	_spawn_model("res://assets/glb/props/wokou_ship.glb", Vector3(-38.0, 0, 112.0), 0.22, 1.0)
	_spawn_model("res://assets/glb/props/wokou_ship.glb", Vector3(4.0, 0, 124.0), -0.16, 1.1)
	_spawn_model("res://assets/glb/props/wokou_ship.glb", Vector3(46.0, 0, 110.0), 0.32, 0.95)


## 翼墙外的水乡村落：民居、草棚、望楼、水井、板车、稻畦与灯笼。
func _build_flank_village(handheld: bool) -> void:
	for side: float in [-1.0, 1.0]:
		_spawn_model("res://assets/glb/fort/watchtower.glb", Vector3(side * 70.0, 0, 0.0), side * PI * 0.5)
		_spawn_model("res://assets/glb/fort/house_a.glb", Vector3(side * 60.0, 0, 6.0), side * -0.25)
		_spawn_model("res://assets/glb/fort/house_b.glb", Vector3(side * 64.0, 0, 18.0), side * 0.35)
		if not handheld:
			_spawn_model("res://assets/glb/fort/house_c.glb", Vector3(side * 56.0, 0, 27.0), side * -0.10)
		_spawn_model("res://assets/glb/fort/straw_hut.glb", Vector3(side * 53.0, 0, -9.0), side * 0.20)
		_spawn_model("res://assets/glb/props/well.glb", Vector3(side * 57.5, 0, 13.0), 0.0)
		_spawn_model("res://assets/glb/props/cart.glb", Vector3(side * 63.0, 0, 9.5), side * 0.70)
		# 田畦：靠水岸的两排稻田，边上压苇丛。
		for row in 2:
			for col in 2:
				if handheld and row == 1 and col == 1:
					continue
				var px := side * (74.0 + col * 9.0)
				var pz := 34.0 + row * 9.0
				_batch_model("res://assets/glb/props/field_patch.glb", Vector3(px, 0, pz), 0.0, 2.0)
				_batch_model("res://assets/glb/props/reed_patch.glb", Vector3(px - side * 4.2, 0, pz + 2.6), side * 0.3, 1.2)
		# 沿官道外侧的灯笼，给夜景一条引导线。
		for z: float in [2.0, 20.0, 38.0]:
			_spawn_model("res://assets/glb/props/lantern_post.glb", Vector3(side * 47.6, 0, z), 0.0)


## 战区两翼的草地：ground_v2 只有 38 m 宽，±19–44 m 原本是一整块放大的纯色 Shader。
## 这里按地面资产的 2 m 体素粒度生成一层顶点色草地（单 Mesh、一次绘制），
## 让英雄视角两侧有可读的草色块，而不是模糊色带。
func _build_flank_grass_mesh() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1559
	var palette := [
		Color(0.150, 0.205, 0.075), Color(0.180, 0.245, 0.090),
		Color(0.120, 0.170, 0.062), Color(0.205, 0.255, 0.105),
		Color(0.165, 0.190, 0.085),
	]
	var y := 0.03
	for side: float in [-1.0, 1.0]:
		var x := 19.0
		while x < 43.4:
			var z := -18.0
			while z < 58.0:
				var x0 := minf(side * x, side * (x + 2.0))
				var x1 := maxf(side * x, side * (x + 2.0))
				var z0 := z
				var z1 := z + 2.0
				var color: Color = palette[rng.randi_range(0, palette.size() - 1)]
				# 偶尔一块裸土，模仿被踩秃的田埂。
				if rng.randf() < 0.06:
					color = Color(0.30, 0.24, 0.13)
				st.set_color(color)
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(x0, y, z0))
				st.set_color(color)
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(x1, y, z0))
				st.set_color(color)
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(x1, y, z1))
				st.set_color(color)
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(x0, y, z0))
				st.set_color(color)
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(x1, y, z1))
				st.set_color(color)
				st.set_normal(Vector3.UP)
				st.add_vertex(Vector3(x0, y, z1))
				z += 2.0
			x += 2.0
	var mesh := st.commit()
	var material := StandardMaterial3D.new()
	material.vertex_color_use_as_albedo = true
	material.roughness = 1.0
	var node := MeshInstance3D.new()
	node.name = "FlankGrass"
	node.mesh = mesh
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)


## 战区两侧的草地铺装：用 4×4 m 的 ground_tile 把 38 m 宽的战场地面接到 44 m 的实际战区，
## 避免英雄视角两侧只剩一块放大的纯色 Shader 地面。MultiMesh 一次绘制，掌机也负担得起。
func _build_flank_ground_tiles(handheld: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1559
	var tiles: Array[Transform3D] = []
	var side_limit := 78.0 if handheld else 106.0
	var x := 48.0
	while x <= side_limit:
		for side: float in [-1.0, 1.0]:
			var z := -24.0
			while z <= 68.0:
				# 只铺翼墙之外；战区内保持干净的平地，不和田块抢视线。
				if rng.randf() < 0.72:
					var yaw := float(rng.randi_range(0, 1)) * PI
					var grow := rng.randf_range(1.5, 1.8)
					tiles.append(Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3(grow, 1.0, grow)), Vector3(side * x, 0.0, z)))
				z += 6.4
		x += 6.4
	_scatter_multimesh("res://assets/glb/fort/ground_tile.glb", tiles, Color(0.52, 0.60, 0.48))


## 田野拼布：翼墙外用 field_patch 铺出 8–12 m 的稻畦，和草地铺装形成层次。
func _build_flank_fields(handheld: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1559
	var patches: Array[Transform3D] = []
	var outer := 14 if handheld else 44
	for i in outer:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * rng.randf_range(50.0, 108.0)
		var z := rng.randf_range(-26.0, 68.0)
		var s := rng.randf_range(2.0, 3.0)
		var yaw := 0.0 if i % 2 == 0 else PI * 0.5
		patches.append(Transform3D(Basis(Vector3.UP, yaw + rng.randf_range(-0.06, 0.06)).scaled(Vector3(s, 1.0, s)), Vector3(x, 0.0, z)))
	_scatter_multimesh("res://assets/glb/props/field_patch.glb", patches, Color(0.60, 0.70, 0.56))


## 两侧树带：近处 14 组（掌机减半），远处交给对岸林带。
func _build_flank_groves(handheld: bool) -> void:
	var spots := [
		Vector2(52.0, -14.0), Vector2(58.0, -20.0), Vector2(66.0, -13.0), Vector2(78.0, -18.0),
		Vector2(92.0, -10.0), Vector2(97.0, 4.0), Vector2(88.0, 15.0), Vector2(98.0, 27.0),
		Vector2(90.0, 40.0), Vector2(82.0, 52.0), Vector2(72.0, 60.0), Vector2(64.0, 50.0),
		Vector2(56.0, 38.0), Vector2(51.0, 22.0),
	]
	var rng := RandomNumberGenerator.new()
	rng.seed = 1559
	var index := 0
	for spot: Vector2 in spots:
		if handheld and index % 2 == 1:
			index += 1
			continue
		for side: float in [-1.0, 1.0]:
			var tree_path: String = TREE_MODELS[index % TREE_MODELS.size()]
			_batch_model(tree_path, Vector3(side * (spot.x + rng.randf_range(-1.5, 1.5)), 0, spot.y + rng.randf_range(-1.5, 1.5)), rng.randf_range(0.0, TAU), rng.randf_range(1.0, 1.35))
		index += 1
	# 贴战区的树列：从英雄视角看，左右两侧有树冠框住战场，而不是空地。
	for side: float in [-1.0, 1.0]:
		# 战区四角的望楼与渔棚：最靠近战场的竖向地标。
		_spawn_model("res://assets/glb/fort/watchtower.glb", Vector3(side * 46.6, 0, 6.0), side * PI * 0.5)
		_spawn_model("res://assets/glb/fort/watchtower.glb", Vector3(side * 46.6, 0, 44.0), side * PI * 0.5)
		_spawn_model("res://assets/glb/fort/straw_hut.glb", Vector3(side * 48.5, 0, 52.0), side * 0.4)
		for k in 7:
			var z := -14.0 + k * 11.0
			var tree_path: String = TREE_MODELS[(k + (0 if side < 0.0 else 1)) % TREE_MODELS.size()]
			_batch_model(tree_path, Vector3(side * rng.randf_range(47.0, 50.5), 0, z + rng.randf_range(-1.0, 1.0)), rng.randf_range(0.0, TAU), rng.randf_range(0.95, 1.2))
	# 竹丛贴水岸，呼应江南水乡。
	for side: float in [-1.0, 1.0]:
		_batch_model(TREE_MODELS[2], Vector3(side * 50.5, 0, 42.0), 0.0, 1.2)
		_batch_model(TREE_MODELS[2], Vector3(side * 54.0, 0, 47.0), 0.8, 1.05)


## 战区两侧的草地/苇丛：MultiMesh 铺底，掌机减量，避免 640×480 上白占绘制。
func _build_flank_ground_cover(handheld: bool) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 260127
	var grass: Array[Transform3D] = []
	var grass_count := 150 if handheld else 420
	for i in grass_count:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * rng.randf_range(20.5, 43.5)
		var z := rng.randf_range(-16.0, 57.0)
		# 城门正面的冲锋通道保持干净，不挡视线。
		if absf(x) < 14.0 and z < 10.0:
			continue
		var s := rng.randf_range(1.0, 1.9)
		grass.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s, s)), Vector3(x, 0.0, z)))
	_scatter_multimesh("res://assets/glb/props/grass_tuft.glb", grass)

	var reeds: Array[Transform3D] = []
	var reed_count := 52 if handheld else 160
	for i in reed_count:
		var side := -1.0 if i % 2 == 0 else 1.0
		var x := side * rng.randf_range(20.0, 43.0)
		var z := rng.randf_range(44.0, 58.0)
		var s := rng.randf_range(0.8, 1.35)
		reeds.append(Transform3D(Basis(Vector3.UP, rng.randf_range(0.0, TAU)).scaled(Vector3(s, s, s)), Vector3(x, 0.0, z)))
	_scatter_multimesh("res://assets/glb/props/reed_patch.glb", reeds)


## 把模型里的每个 MeshInstance3D 做成一个 MultiMesh；适合草/苇这类重复小件。
func _scatter_multimesh(path: String, placements: Array[Transform3D], tint: Color = Color(1, 1, 1, 1)) -> void:
	if placements.is_empty() or not ResourceLoader.exists(path):
		return
	var packed: Resource = load(path)
	if not (packed is PackedScene):
		return
	var root := (packed as PackedScene).instantiate() as Node3D
	if root == null:
		return
	VoxelModel.apply_vertex_colors(root)
	var meshes: Array[MeshInstance3D] = []
	for child: Node in root.find_children("*", "MeshInstance3D", true, false):
		var mesh_instance := child as MeshInstance3D
		if mesh_instance.mesh != null:
			meshes.append(mesh_instance)
	for mesh_instance: MeshInstance3D in meshes:
		var local := Transform3D.IDENTITY
		var node: Node = mesh_instance
		while node != null and node != root:
			if node is Node3D:
				local = (node as Node3D).transform * local
			node = node.get_parent()
		var multi := MultiMesh.new()
		multi.transform_format = MultiMesh.TRANSFORM_3D
		multi.mesh = mesh_instance.mesh
		multi.instance_count = placements.size()
		for i in placements.size():
			multi.set_instance_transform(i, placements[i] * local)
		var node_3d := MultiMeshInstance3D.new()
		node_3d.multimesh = multi
		if tint != Color(1, 1, 1, 1):
			var tint_material := StandardMaterial3D.new()
			tint_material.albedo_color = tint
			tint_material.vertex_color_use_as_albedo = true
			tint_material.roughness = 1.0
			node_3d.material_override = tint_material
		else:
			node_3d.material_override = mesh_instance.material_override
		node_3d.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node_3d)
	root.free()
