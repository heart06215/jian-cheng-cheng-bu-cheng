class_name IndustryService
extends RefCounted
## 产业数值计算：只做纯函数，便于单元测试。

static func level_cost(industry: Dictionary, level: int) -> Dictionary:
	var base: Dictionary = industry.get("base_cost", {})
	var mult := 1.0 + 0.7 * float(level)
	var cost := {}
	for key: String in base.keys():
		cost[key] = int(ceil(float(base[key]) * mult))
	return cost


static func policy_multiplier(industry_id: String, policy_id: String, primary: float, other: float) -> float:
	return primary if industry_id == policy_id else other


static func effective_rate(
	industry: Dictionary,
	level: int,
	season_mult: float,
	policy_id: String,
	primary_mult: float,
	other_mult: float,
	yield_bonus: float
) -> float:
	if level <= 0:
		return 0.0
	var rate := float(industry.get("rate", 0.0)) * float(level)
	rate *= season_mult
	rate *= policy_multiplier(String(industry.get("id", "")), policy_id, primary_mult, other_mult)
	rate *= 1.0 + yield_bonus
	return rate
