class_name SoulEcho
extends Node3D
## 武魂残影：释放武器技能后留下的短暂分身，只做视觉与自动攻击，不参与碰撞/仇恨。

var battlefield: Node
var hero: HeroUnit
var visual: Node3D
var weapon_id: String = "sword"
var life: float = 4.0
var attack_timer: float = 0.25
var attack_interval: float = 0.55


func setup(bf: Node, owner: HeroUnit) -> void:
	battlefield = bf
	hero = owner
	weapon_id = owner.weapon_id
	var model_path := "res://assets/glb/units/hero.glb"
	if weapon_id != "sword":
		var variant := "res://assets/glb/units/hero_with_%s.glb" % weapon_id
		if ResourceLoader.exists(variant):
			model_path = variant
	visual = Node3D.new()
	add_child(visual)
	var model := VoxelModel.new()
	visual.add_child(model)
	if not model.setup(model_path, ""):
		model.queue_free()
	for node: Node in visual.find_children("*", "GeometryInstance3D", true, false):
		var geometry := node as GeometryInstance3D
		if geometry != null:
			geometry.transparency = 0.45
	scale = Vector3.ONE * 0.92
	life = 4.0
	attack_timer = 0.2


func _process(delta: float) -> void:
	var d := GameClock.game_delta(delta)
	if d <= 0.0:
		return
	life -= d
	attack_timer -= d
	if life <= 0.0:
		queue_free()
		return
	if attack_timer <= 0.0:
		attack_timer = attack_interval
		_attack()


func _attack() -> void:
	if battlefield == null or hero == null or not is_instance_valid(hero):
		return
	var target: CombatUnit = battlefield.find_nearest_enemy_to(global_position, 9.0)
	if target == null or not is_instance_valid(target) or not target.alive:
		return
	var direction := target.global_position - global_position
	direction.y = 0.0
	if direction.length() < 0.1:
		return
	direction = direction.normalized()
	rotation.y = atan2(direction.x, direction.z)
	if weapon_id == "spear":
		battlefield.spawn_spear_thrust(global_position, rotation.y, 3.0)
	else:
		battlefield.spawn_slash(global_position, rotation.y, 2.8, Color(0.55, 0.78, 1.0), 4, 100.0)
	battlefield.apply_damage(hero, target, hero.attack_damage * 0.45)
	for node: Node in find_children("*", "AnimationPlayer", true, false):
		var player := node as AnimationPlayer
		if player != null and player.has_animation("attack"):
			player.play("attack")
