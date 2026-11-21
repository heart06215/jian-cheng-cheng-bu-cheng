class_name ScoringService
extends RefCounted
## 基础评分：击杀 70% + 剩余城防 30%；胜利另加永久发展奖励。

static func base_score(kills: int, kill_reference: int, wall_hp: float, wall_max_hp: float) -> float:
	var kill_part := 0.0
	if kill_reference > 0:
		kill_part = clampf(float(kills) / float(kill_reference), 0.0, 1.0)
	var wall_part := 0.0
	if wall_max_hp > 0.0:
		wall_part = clampf(wall_hp / wall_max_hp, 0.0, 1.0)
	var balance: Dictionary = Content.balance.get("score", {})
	var kill_weight := float(balance.get("kill_weight", 0.7))
	var wall_weight := float(balance.get("wall_weight", 0.3))
	return kill_weight * kill_part + wall_weight * wall_part


static func growth_points(score: float, victory: bool) -> int:
	var balance: Dictionary = Content.balance.get("score", {})
	var base := float(balance.get("growth_base", 40))
	var bonus := float(balance.get("victory_bonus", 25)) if victory else 0.0
	return int(round(base * clampf(score, 0.0, 1.0) + bonus))
