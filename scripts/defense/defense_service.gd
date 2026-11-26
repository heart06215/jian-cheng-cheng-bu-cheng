class_name DefenseService
extends RefCounted
## 共享城防耐久：城墙与城门共用一条 HP。
## 修复无冷却、固定成本、固定比例；被动回血必须由科技解锁。

signal hp_changed(hp: float, max_hp: float)
signal broke

var max_hp: float = 42000.0
var hp: float = 42000.0
var repair_ratio: float = 0.25
var repair_ratio_bonus: float = 0.0
var repair_discount: float = 0.0
var base_repair_cost: Dictionary = {"materials": 140, "gold": 45}
var regen_per_sec: float = 0.0
var damage_multiplier: float = 1.0
var spend_callback: Callable = Callable()
var broken: bool = false


func setup(max_hp_value: float, repair_ratio_value: float, repair_cost: Dictionary) -> void:
	max_hp = maxf(max_hp_value, 1.0)
	hp = max_hp
	repair_ratio = repair_ratio_value
	base_repair_cost = repair_cost.duplicate()
	regen_per_sec = 0.0
	damage_multiplier = 1.0
	repair_ratio_bonus = 0.0
	repair_discount = 0.0
	broken = false
	hp_changed.emit(hp, max_hp)


func set_spend_callback(callback: Callable) -> void:
	spend_callback = callback


func set_regen(per_sec: float) -> void:
	regen_per_sec = maxf(per_sec, 0.0)


func apply_damage(amount: float) -> void:
	if broken or amount <= 0.0:
		return
	hp = maxf(0.0, hp - amount * damage_multiplier)
	hp_changed.emit(hp, max_hp)
	if hp <= 0.0 and not broken:
		broken = true
		broke.emit()


func repair_cost() -> Dictionary:
	var cost := {}
	for key: String in base_repair_cost.keys():
		cost[key] = int(ceil(float(base_repair_cost[key]) * (1.0 - repair_discount)))
	return cost


func repair_amount() -> float:
	return max_hp * (repair_ratio + repair_ratio_bonus)


func can_repair() -> bool:
	if broken or spend_callback.is_null():
		return true
	return bool(spend_callback.call(repair_cost()))


func repair() -> bool:
	if broken or hp >= max_hp:
		return false
	if not spend_callback.is_null() and not bool(spend_callback.call(repair_cost())):
		return false
	hp = minf(max_hp, hp + repair_amount())
	hp_changed.emit(hp, max_hp)
	return true


func tick(delta: float) -> void:
	if broken or delta <= 0.0 or regen_per_sec <= 0.0:
		return
	if hp >= max_hp:
		return
	hp = minf(max_hp, hp + regen_per_sec * delta)
	hp_changed.emit(hp, max_hp)


func hp_ratio() -> float:
	return hp / max_hp if max_hp > 0.0 else 0.0
