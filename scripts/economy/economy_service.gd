extends Node
## 唯一资源入口：库存 stock、有限储量 reserves、产出、消费、战利品。
## 战前准备与决战场共用同一份储量，杜绝无限刷资源。

signal changed

const RES_KEYS := ["food", "materials", "gold"]
const RES_NAMES := {"food": "食物", "materials": "建材", "gold": "黄金"}

var stock: Dictionary = {"food": 0, "materials": 0, "gold": 0}
var reserves: Dictionary = {"food": 0, "materials": 0, "gold": 0}
var levels: Dictionary = {}
var policy: String = "farm"
var season_mult: Dictionary = {}
var active: bool = false
var lifetime_produced: Dictionary = {"food": 0.0, "materials": 0.0, "gold": 0.0}
var town_level: int = 1
var last_gather_ms: Dictionary = {}
const GATHER_COOLDOWN_MS := 700
const MANUAL_INDUSTRIES := ["logging"]


func _ready() -> void:
	reset_data()


func reset_data() -> void:
	stock = {"food": 0, "materials": 0, "gold": 0}
	reserves = {"food": 0, "materials": 0, "gold": 0}
	levels = {"farm": 1, "logging": 1, "trade": 0}
	policy = "farm"
	season_mult = {"farm": 1.0, "logging": 1.0, "trade": 1.0}
	active = false
	lifetime_produced = {"food": 0.0, "materials": 0.0, "gold": 0.0}
	town_level = 1
	last_gather_ms.clear()
	changed.emit()


func setup(chapter: Dictionary, reserve_bonus: float = 0.0, start_bonus: float = 0.0) -> void:
	reset_data()
	var start: Dictionary = chapter.get("start", {})
	var base_reserves: Dictionary = chapter.get("reserves", {})
	season_mult = chapter.get("season_mult", {}).duplicate()
	var reserve_cfg: Dictionary = Content.balance.get("reserves", {})
	var jitter := float(reserve_cfg.get("jitter", 0.0))
	var floor_ratio := float(reserve_cfg.get("floor", 0.85))
	var reserve_rng := RandomNumberGenerator.new()
	reserve_rng.seed = hash(str(Run.seed_value) + "|reserves|" + String(chapter.get("id", "")))
	for key: String in RES_KEYS:
		stock[key] = int(round(float(start.get(key, 0)) * (1.0 + start_bonus)))
		var base_value := float(base_reserves.get(key, 0))
		var jitter_mult := 1.0
		if jitter > 0.0:
			jitter_mult = maxf(floor_ratio, 1.0 + reserve_rng.randf_range(-jitter, jitter))
		reserves[key] = int(round(base_value * jitter_mult * (1.0 + reserve_bonus)))
	active = true
	changed.emit()


func add_reserve_bonus(ratio: float) -> void:
	for key: String in RES_KEYS:
		var extra := int(round(float(reserves[key]) * ratio))
		reserves[key] += extra
	changed.emit()


func yield_bonus() -> float:
	return Run.modifier("economy_yield")


func _refresh_town_level() -> void:
	var total := 0
	for key: String in levels.keys():
		total += int(levels.get(key, 0))
	if total >= 18:
		town_level = 4
	elif total >= 12:
		town_level = 3
	elif total >= 6:
		town_level = 2
	else:
		town_level = 1


func town_bonus() -> float:
	return [0.0, 0.0, 0.08, 0.16, 0.24][clampi(town_level, 0, 4)]


func rate_for(industry_id: String) -> float:
	var industry: Dictionary = Content.industry(industry_id)
	if industry.is_empty():
		return 0.0
	var cfg: Dictionary = Content.balance.get("industries", {})
	var level := int(levels.get(industry_id, 0))
	var season := float(season_mult.get(industry_id, 1.0))
	return IndustryService.effective_rate(
		industry,
		level,
		season,
		policy,
		float(cfg.get("policy_primary", 1.5)),
		float(cfg.get("policy_other", 0.8)),
		yield_bonus()
	) * (1.0 + town_bonus())


func rates_by_resource() -> Dictionary:
	var result := {"food": 0.0, "materials": 0.0, "gold": 0.0}
	for entry: Variant in Content.list_of("industries"):
		if entry is Dictionary:
			var key := String(entry.get("resource", ""))
			result[key] = float(result.get(key, 0.0)) + auto_rate_for(String(entry.get("id", "")))
	return result


func can_gather(industry_id: String) -> bool:
	if not MANUAL_INDUSTRIES.has(industry_id):
		return false
	if not last_gather_ms.has(industry_id):
		return true
	var now := Time.get_ticks_msec()
	return now - int(last_gather_ms[industry_id]) >= GATHER_COOLDOWN_MS


func gather_amount(industry_id: String) -> float:
	if not MANUAL_INDUSTRIES.has(industry_id):
		return 0.0
	var industry: Dictionary = Content.industry(industry_id)
	var key := String(industry.get("resource", "materials"))
	return minf(float(reserves.get(key, 0.0)), maxf(8.0, rate_for(industry_id) * 10.0))


func manual_gather(industry_id: String) -> Dictionary:
	if not can_gather(industry_id):
		return {}
	var industry: Dictionary = Content.industry(industry_id)
	if industry.is_empty():
		return {}
	var key := String(industry.get("resource", "materials"))
	var gained := gather_amount(industry_id)
	if gained <= 0.0:
		return {}
	stock[key] = float(stock.get(key, 0.0)) + gained
	reserves[key] = maxf(0.0, float(reserves.get(key, 0.0)) - gained)
	lifetime_produced[key] = float(lifetime_produced.get(key, 0.0)) + gained
	last_gather_ms[industry_id] = Time.get_ticks_msec()
	changed.emit()
	return {"resource": key, "gained": gained}


func auto_rate_for(industry_id: String) -> float:
	if MANUAL_INDUSTRIES.has(industry_id):
		return 0.0
	return rate_for(industry_id)


func production_tick(delta: float) -> void:
	if not active or delta <= 0.0:
		return
	for entry: Variant in Content.list_of("industries"):
		if not (entry is Dictionary):
			continue
		var industry: Dictionary = entry
		var industry_id := String(industry.get("id", ""))
		var rate := auto_rate_for(industry_id)
		if rate <= 0.0:
			continue
		var key := String(industry.get("resource", ""))
		var available := float(reserves.get(key, 0.0))
		if available <= 0.0:
			continue
		var gained := minf(available, rate * delta)
		stock[key] = float(stock.get(key, 0.0)) + gained
		reserves[key] = available - gained
		lifetime_produced[key] = float(lifetime_produced.get(key, 0.0)) + gained
	changed.emit()


func can_afford(cost: Dictionary) -> bool:
	for key: String in cost.keys():
		if float(stock.get(key, 0.0)) < float(cost[key]):
			return false
	return true


func try_spend(cost: Dictionary) -> bool:
	if not can_afford(cost):
		return false
	for key: String in cost.keys():
		stock[key] = float(stock.get(key, 0.0)) - float(cost[key])
	changed.emit()
	return true


func add_resource(key: String, amount: float) -> void:
	if not RES_KEYS.has(key):
		return
	stock[key] = float(stock.get(key, 0.0)) + amount
	changed.emit()


func apply_event_option(option: Dictionary) -> bool:
	var cost: Dictionary = option.get("cost", {})
	if not cost.is_empty() and not try_spend(cost):
		return false
	var effect: Dictionary = option.get("effect", {})
	if effect.has("reserve_loss"):
		var losses: Dictionary = effect["reserve_loss"]
		for key: String in losses.keys():
			reserves[key] = maxf(0.0, float(reserves.get(key, 0.0)) * (1.0 - float(losses[key])))
	if effect.has("stock_loss"):
		var stock_losses: Dictionary = effect["stock_loss"]
		for key: String in stock_losses.keys():
			stock[key] = maxf(0.0, float(stock.get(key, 0.0)) * (1.0 - float(stock_losses[key])))
	if effect.has("season_mult"):
		var seasons: Dictionary = effect["season_mult"]
		for key: String in seasons.keys():
			season_mult[key] = float(season_mult.get(key, 1.0)) * float(seasons[key])
	changed.emit()
	return true


func add_loot(loot: Dictionary) -> void:
	for key: String in loot.keys():
		add_resource(key, float(loot[key]))


func set_policy(industry_id: String) -> void:
	if Content.industry(industry_id).is_empty():
		return
	policy = industry_id
	changed.emit()


func upgrade_industry(industry_id: String) -> bool:
	var industry: Dictionary = Content.industry(industry_id)
	if industry.is_empty():
		return false
	var level := int(levels.get(industry_id, 0))
	var max_level := int(Content.balance_value("industries.max_level", 5))
	if level >= max_level:
		return false
	var cost := IndustryService.level_cost(industry, level)
	if not try_spend(cost):
		return false
	levels[industry_id] = level + 1
	_refresh_town_level()
	changed.emit()
	return true


func industry_cost(industry_id: String) -> Dictionary:
	var industry: Dictionary = Content.industry(industry_id)
	if industry.is_empty():
		return {}
	return IndustryService.level_cost(industry, int(levels.get(industry_id, 0)))


func amount(key: String) -> float:
	return float(stock.get(key, 0.0))


func reserve_amount(key: String) -> float:
	return float(reserves.get(key, 0.0))


func reserve_ratio() -> float:
	var total := 0.0
	var remain := 0.0
	for key: String in RES_KEYS:
		total += float(reserves.get(key, 0.0)) + float(lifetime_produced.get(key, 0.0))
		remain += float(reserves.get(key, 0.0))
	if total <= 0.0:
		return 0.0
	return remain / total


func stock_snapshot() -> Dictionary:
	var result := {}
	for key: String in RES_KEYS:
		result[key] = int(floor(float(stock.get(key, 0.0))))
	return result


func export_state() -> Dictionary:
	return {
		"stock": stock.duplicate(),
		"reserves": reserves.duplicate(),
		"levels": levels.duplicate(),
		"policy": policy,
		"town_level": town_level,
		"season_mult": season_mult.duplicate(),
		"lifetime_produced": lifetime_produced.duplicate(),
	}


func import_state(state: Dictionary) -> void:
	stock = state.get("stock", stock).duplicate()
	reserves = state.get("reserves", reserves).duplicate()
	levels = state.get("levels", levels).duplicate()
	policy = String(state.get("policy", policy))
	town_level = int(state.get("town_level", 1))
	season_mult = state.get("season_mult", season_mult).duplicate()
	lifetime_produced = state.get("lifetime_produced", lifetime_produced).duplicate()
	changed.emit()
