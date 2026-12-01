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


## 第一章是“护撤”关：按 生存/护撤 35% + 城防 45% + 击杀 20% 计分，
## 避免护撤成功但击杀少时只拿到 17 分。其余章节仍用 base_score 的 70/30。
static func escort_score(kills: int, kill_reference: int, wall_hp: float, wall_max_hp: float, survival_ratio: float) -> float:
	var kill_part := 0.0
	if kill_reference > 0:
		kill_part = clampf(float(kills) / float(kill_reference), 0.0, 1.0)
	var wall_part := 0.0
	if wall_max_hp > 0.0:
		wall_part = clampf(wall_hp / wall_max_hp, 0.0, 1.0)
	var survive_part := clampf(survival_ratio, 0.0, 1.0)
	var balance: Dictionary = Content.balance.get("score", {})
	var kill_weight := float(balance.get("escort_kill_weight", 0.20))
	var wall_weight := float(balance.get("escort_wall_weight", 0.45))
	var survive_weight := float(balance.get("escort_survive_weight", 0.35))
	return kill_weight * kill_part + wall_weight * wall_part + survive_weight * survive_part


static func growth_points(score: float, victory: bool) -> int:
	var balance: Dictionary = Content.balance.get("score", {})
	var base := float(balance.get("growth_base", 40))
	var bonus := float(balance.get("victory_bonus", 25)) if victory else 0.0
	return int(round(base * clampf(score, 0.0, 1.0) + bonus))


## 结算余资换功勋：粮/材/金按比例折算，单局封顶；失败减半。
static func resource_merit(stock: Dictionary, victory: bool) -> int:
	var cfg: Dictionary = Content.balance.get("settlement", {})
	var food := maxf(0.0, float(stock.get("food", 0.0)))
	var materials := maxf(0.0, float(stock.get("materials", 0.0)))
	var gold := maxf(0.0, float(stock.get("gold", 0.0)))
	var raw := food / maxf(1.0, float(cfg.get("food_per_merit", 10.0)))
	raw += materials / maxf(1.0, float(cfg.get("materials_per_merit", 10.0)))
	raw += gold / maxf(1.0, float(cfg.get("gold_per_merit", 5.0)))
	var mult := 1.0 if victory else float(cfg.get("defeat_mult", 0.6))
	return mini(int(cfg.get("merit_cap", 40)), maxi(0, int(round(raw * mult))))
