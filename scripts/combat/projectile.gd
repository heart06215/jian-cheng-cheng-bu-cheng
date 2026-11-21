class_name Projectile
extends Node3D
## 通用弹道：伤害在命中时由 Battlefield 统一结算。

var battlefield: Node = null
var source_node: Node = null
var team: int = CombatUnit.Team.ALLY
var damage: float = 1.0
var aoe_radius: float = 0.0
var target: CombatUnit = null
var target_point: Vector3 = Vector3.ZERO
var speed: float = 26.0
var life: float = 4.0
var mesh: MeshInstance3D


func setup(
	bf: Node,
	source: Node,
	team_value: int,
	target_unit: CombatUnit,
	point: Vector3,
	damage_value: float,
	aoe: float,
	speed_value: float,
	color: Color
) -> void:
	battlefield = bf
	source_node = source
	team = team_value
	target = target_unit
	target_point = point
	damage = damage_value
	aoe_radius = aoe
	speed = speed_value
	position = _start_position()
	_build_mesh(color)


func _start_position() -> Vector3:
	if source_node is Node3D:
		return (source_node as Node3D).global_position + Vector3(0, 1.2, 0)
	return target_point


func _build_mesh(color: Color) -> void:
	mesh = MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(0.14, 0.14, 0.75)
	mesh.mesh = box
	var mat := StandardMaterial3D.new()
	mat.albedo_color = color
	mat.emission_enabled = true
	mat.emission = color
	mat.emission_energy_multiplier = 0.6
	mesh.material_override = mat
	add_child(mesh)


func _physics_process(delta: float) -> void:
	var d := GameClock.game_delta(delta)
	if d <= 0.0:
		return
	if target != null and is_instance_valid(target) and target.alive:
		target_point = target.global_position + Vector3(0, 0.9, 0)
	var to := target_point - global_position
	var dist := to.length()
	var step := speed * d
	life -= d
	if dist <= maxf(step, 0.5) or life <= 0.0:
		_impact()
		return
	global_position += to.normalized() * step
	if to.length() > 0.15:
		look_at(target_point, Vector3.UP)


func _impact() -> void:
	if battlefield == null or not is_instance_valid(battlefield):
		queue_free()
		return
	if aoe_radius > 0.0:
		battlefield.aoe_damage(team, target_point, damage, aoe_radius, source_node)
	elif target != null and is_instance_valid(target) and target.alive:
		battlefield.apply_damage(source_node, target, damage)
	queue_free()
