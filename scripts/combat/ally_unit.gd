class_name AllyUnit
extends CombatUnit
## 友军：全自动战斗，不区分敌人种类，只用距离/可达性规则选目标。

var anchor: Vector3 = Vector3.ZERO
var unit_id: String = ""
var route: String = "horde"
var tier: String = "elite"
var base_hp: float = 1.0
var base_damage: float = 1.0


func acquire_target() -> void:
	target = battlefield.find_nearest_enemy(self, 36.0)


func think(d: float) -> void:
	if not _has_live_target():
		target = null
		var dist := _flat_distance_to(anchor)
		if dist > 2.2:
			_desired_dir = _dir_to(anchor)
		else:
			_desired_dir = Vector3.ZERO
		return
	super.think(d)


func _projectile_color() -> Color:
	if unit_id == "gunner":
		return Color(1.0, 0.62, 0.3)
	return Color(0.95, 0.9, 0.7)
