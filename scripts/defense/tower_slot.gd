class_name TowerSlot
extends Node3D
## 固定塔位：战前可免费改型（准备阶段），战中改型需付费并施工。
## 施工期间该塔停火，城墙受到的伤害提高（由 Battlefield 统一计算）。

var battlefield: Node = null
var slot_index: int = 0
var type_id: String = ""
var defense_material: String = "earth"
var cfg: Dictionary = {}
var cooldown: float = 0.0
var construction_left: float = 0.0
var construction_total: float = 8.0
var pending_type: String = ""
var body: Node3D
var muzzle_timer: float = 0.0
var model: VoxelModel = null
var archer_model: VoxelModel = null
var range_ring: MeshInstance3D = null


func setup(bf: Node, index: int, initial_type: String, initial_defense: String = "earth") -> void:
	battlefield = bf
	slot_index = index
	type_id = initial_type
	defense_material = initial_defense
	construction_left = 0.0
	pending_type = ""
	cfg = Content.tower(type_id)
	_build()


func _build() -> void:
	if body != null:
		body.queue_free()
	archer_model = null
	body = Node3D.new()
	add_child(body)
	if type_id == "" or cfg.is_empty():
		_build_empty_base()
		_add_label(2.0)
		# 决战中已不能建塔，空塔基不再显示，避免误导玩家还有塔位可操作。
		visible = false
		return
	var model_path := String(cfg.get("model_path", ""))
	# 塔的防御材质独立于城墙：土/木/石。
	var variant := model_path.get_basename() + "_" + defense_material + ".glb"
	if ResourceLoader.exists(variant):
		model_path = variant
	var tower_color := Color(String(cfg.get("color", "#9a9a9a")))
	if defense_material == "wood":
		tower_color = tower_color.lerp(Color(0.55, 0.38, 0.22), 0.45)
	elif defense_material == "stone":
		tower_color = tower_color.lerp(Color(0.68, 0.68, 0.64), 0.5)
	var height := float(cfg.get("height", 5.0))
	var loaded_model := false
	model = null
	if model_path != "" and ResourceLoader.exists(model_path):
		var loaded := VoxelModel.new()
		body.add_child(loaded)
		var lod1_path := model_path.get_basename() + "_lod1.glb"
		if not ResourceLoader.exists(lod1_path):
			lod1_path = ""
		if loaded.setup(model_path, lod1_path):
			loaded_model = true
			model = loaded
		else:
			loaded.queue_free()

	if not loaded_model:
		_build_boxes(tower_color, height)
	if type_id == "spear_tower":
		_add_archer(height)
	_add_label(height)


func _add_archer(height: float) -> void:
	var tier_path := "res://assets/glb/units/militia_archer.glb"
	if defense_material == "wood":
		tier_path = "res://assets/glb/units/soldier_archer.glb"
	elif defense_material == "stone":
		tier_path = "res://assets/glb/units/unit_archer.glb"
	if not ResourceLoader.exists(tier_path):
		tier_path = "res://assets/glb/units/militia_archer.glb"
	if not ResourceLoader.exists(tier_path):
		return
	archer_model = VoxelModel.new()
	body.add_child(archer_model)
	if archer_model.setup(tier_path, ""):
		archer_model.scale = Vector3.ONE * 0.58
		archer_model.position = Vector3(0, maxf(2.3, height - 0.25), 0.1)
	else:
		archer_model.queue_free()
		archer_model = null


func _build_empty_base() -> void:
	var base := MeshInstance3D.new()
	var base_mesh := BoxMesh.new()
	base_mesh.size = Vector3(3.0, 0.45, 3.0)
	base.mesh = base_mesh
	base.position.y = 0.225
	base.material_override = _mat(Color(0.32, 0.30, 0.26))
	body.add_child(base)
	for x: float in [-1.25, 1.25]:
		for z: float in [-1.25, 1.25]:
			var post := MeshInstance3D.new()
			var post_mesh := BoxMesh.new()
			post_mesh.size = Vector3(0.18, 0.75, 0.18)
			post.mesh = post_mesh
			post.position = Vector3(x, 0.82, z)
			post.material_override = _mat(Color(0.45, 0.31, 0.19))
			body.add_child(post)


func _build_boxes(tower_color: Color, height: float) -> void:
	var base := MeshInstance3D.new()
	var base_mesh := BoxMesh.new()
	base_mesh.size = Vector3(3.0, 1.0, 3.0)
	base.mesh = base_mesh
	base.position.y = 0.5
	base.material_override = _mat(Color(0.42, 0.41, 0.38))
	body.add_child(base)

	var shaft := MeshInstance3D.new()
	var shaft_mesh := BoxMesh.new()
	shaft_mesh.size = Vector3(1.7, height - 1.0, 1.7)
	shaft.mesh = shaft_mesh
	shaft.position.y = 1.0 + (height - 1.0) * 0.5
	shaft.material_override = _mat(tower_color)
	body.add_child(shaft)

	var top := MeshInstance3D.new()
	var top_mesh := BoxMesh.new()
	top_mesh.size = Vector3(2.5, 0.45, 2.5)
	top.mesh = top_mesh
	top.position.y = height + 0.2
	top.material_override = _mat(tower_color.darkened(0.2))
	body.add_child(top)

	var pole := MeshInstance3D.new()
	var pole_mesh := BoxMesh.new()
	pole_mesh.size = Vector3(0.12, 2.2, 0.12)
	pole.mesh = pole_mesh
	pole.position = Vector3(1.0, height + 1.4, 0.0)
	pole.material_override = _mat(Color(0.75, 0.68, 0.5))
	body.add_child(pole)

func _mat(color: Color) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.roughness = 0.9
	return mat


func defense_rank() -> int:
	return maxi(0, Run.TOWER_DEFENSE_ORDER.find(defense_material))


func damage_value() -> float:
	if type_id == "":
		return 0.0
	var damage := float(cfg.get("damage", 10.0)) * (1.0 + Run.modifier("tower_damage"))
	if Run.grants.has("bas_desperate") and battlefield != null and battlefield.defense != null:
		var lost: float = 1.0 - float(battlefield.defense.hp_ratio())
		damage *= 1.0 + float(Run.grants.get("bas_desperate", 0.04)) * floorf(lost / 0.1)
	return damage


func range_value() -> float:
	if type_id == "":
		return 0.0
	# 防御材质越高，塔身越高、视野稍远；攻击类型仍决定火力。
	return float(cfg.get("range", 18.0)) * (1.0 + 0.06 * float(defense_rank())) * (1.0 + Run.modifier("tower_range"))


func is_constructing() -> bool:
	return construction_left > 0.0


func construction_progress() -> float:
	if construction_left <= 0.0:
		return 1.0
	return clampf(1.0 - construction_left / construction_total, 0.0, 1.0)


func request_conversion(new_type: String) -> bool:
	if is_constructing():
		return false
	if new_type == type_id:
		return false
	# 空塔基只能先建弓箭塔；之后只能沿弓箭→弩箭→大炮逐级改造。
	var current_index := Run.TOWER_ATTACK_ORDER.find(type_id)
	var new_index := Run.TOWER_ATTACK_ORDER.find(new_type)
	if type_id == "":
		if new_type != Run.TOWER_ATTACK_ORDER[0]:
			return false
	elif new_index != current_index + 1:
		return false
	var new_cfg: Dictionary = Content.tower(new_type)
	if new_cfg.is_empty():
		return false
	var cost: Dictionary = Run.tower_cost(new_cfg.get("cost", {}))
	if not Economy.try_spend(cost):
		return false
	pending_type = new_type
	construction_total = 8.0
	construction_left = construction_total
	if battlefield != null and battlefield.has_method("on_construction_started"):
		battlefield.on_construction_started()
	return true


func cancel_construction() -> void:
	construction_left = 0.0
	pending_type = ""


func _process(delta: float) -> void:
	if range_ring != null:
		range_ring.visible = GameClock.is_strategy()
	var d := GameClock.game_delta(delta)
	if d <= 0.0:
		return
	if construction_left > 0.0:
		construction_left = maxf(0.0, construction_left - d)
		if construction_left <= 0.0 and pending_type != "":
			type_id = pending_type
			pending_type = ""
			cfg = Content.tower(type_id)
			_build()
			if battlefield != null and battlefield.has_method("spawn_upgrade_effect"):
				battlefield.spawn_upgrade_effect(global_position, 4.0, 4.8)
			if battlefield != null and battlefield.has_method("on_construction_finished"):
				battlefield.on_construction_finished()
		return
	cooldown = maxf(0.0, cooldown - d)
	if cooldown <= 0.0:
		_fire()


func _fire() -> void:
	if battlefield == null or type_id == "":
		return
	if Run.grants.has("tower_sacrifice"):
		return
	var enemy: CombatUnit = battlefield.find_nearest_enemy_to(global_position, range_value())
	if enemy == null:
		return
	var interval := float(cfg.get("interval", 0.6))
	var damage := damage_value()
	var speed := float(cfg.get("projectile_speed", 34.0))
	var penetration := 1
	var size_mult := 1.0
	var heavy := false
	if type_id == "bow_tower":
		match Run.tower_bow_tier:
			1:
				penetration = 2
			2:
				penetration = 3
			3:
				heavy = true
				damage *= 1.55
				speed *= 0.80
				interval *= 1.35
				size_mult = 1.5
	cooldown = maxf(0.12, interval * maxf(0.3, 1.0 - Run.modifier("tower_haste")))
	var origin := global_position + Vector3(0, 5.0, 0)
	var direction: Vector3 = battlefield.lead_point(enemy, origin, speed) - origin
	var on_hit: Dictionary = {}
	if type_id == "bow_tower":
		if bool(Run.grants.get("tower_frost", false)):
			on_hit["frost"] = true
		if bool(Run.grants.get("tower_burn", false)):
			on_hit["burn"] = true
	var aoe_radius := float(cfg.get("aoe", 0.0))
	if type_id == "cannon_tower":
		aoe_radius *= 1.0 + float(Run.grants.get("cannon_aoe", 0.0))
	battlefield.spawn_projectile_ray(
		self, origin, direction, damage, speed, range_value(),
		float(cfg.get("projectile_radius", 0.3)) * size_mult, penetration, aoe_radius,
		Color(0.72, 0.58, 0.34) if heavy else Color(String(cfg.get("color", "#e8d8a0"))),
		size_mult, [1.0, 0.65, 0.45], heavy, on_hit
	)
	if model != null:
		model.play("fire", true)
	if archer_model != null:
		archer_model.play("attack", true)
	AudioManager.play_sfx("tower_fire", -18.0)
	_recoil()


func force_fire() -> void:
	if is_constructing() or type_id == "":
		return
	cooldown = 0.0
	_fire()


func on_wall_hit() -> void:
	if type_id == "" or body == null:
		return
	var t := create_tween()
	t.tween_property(body, "scale", Vector3(1.05, 1.0, 1.05), 0.05)
	t.tween_property(body, "scale", Vector3.ONE, 0.12)
	if battlefield != null and battlefield.has_method("spawn_wall_dust"):
		battlefield.spawn_wall_dust(global_position + Vector3(0, 1.2, 0))


func _recoil() -> void:
	if body == null:
		return
	var t := create_tween()
	t.tween_property(body, "position", Vector3(0, 0, -0.18), 0.05)
	t.tween_property(body, "position", Vector3.ZERO, 0.12)


func _add_label(height: float) -> void:
	var label := Label3D.new()
	if type_id == "":
		label.text = "塔%d 空塔基" % (slot_index + 1)
	else:
		label.text = "塔%d %s·%s" % [
			slot_index + 1,
			String(Run.TOWER_ATTACK_LABEL.get(type_id, "塔")),
			String(Run.TOWER_DEFENSE_LABEL.get(defense_material, "土")),
		]
	label.font_size = 40
	label.pixel_size = 0.009
	label.position = Vector3(0, height + 2.2, 0)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(0.95, 0.9, 0.72)
	label.outline_size = 10
	label.outline_modulate = Color(0.08, 0.07, 0.05, 0.9)
	# 决战中不显示塔位名称/状态；塔本身仍保留。
	label.visible = false
	body.add_child(label)
	var ring := MeshInstance3D.new()
	var ring_mesh := CylinderMesh.new()
	ring_mesh.top_radius = range_value()
	ring_mesh.bottom_radius = range_value()
	ring_mesh.height = 0.05
	ring_mesh.radial_segments = 32
	ring.mesh = ring_mesh
	var ring_material := StandardMaterial3D.new()
	ring_material.albedo_color = Color(0.9, 0.75, 0.4, 0.07)
	ring_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring.material_override = ring_material
	ring.position.y = 0.04
	ring.visible = false
	add_child(ring)
	range_ring = ring
