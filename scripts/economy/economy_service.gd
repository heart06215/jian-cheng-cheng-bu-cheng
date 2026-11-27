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
## 本关是否已从该产业建筑收取过一次资源。资源不随时间增长。
var collected: Dictionary = {}
var collected_amounts: Dictionary = {"food": 0.0, "materials": 0.0, "gold": 0.0}
var collected_by_industry: Dictionary = {}
var active_event_id: String = ""
var active_event_text: String = ""
var active_event_detail: String = ""
const PRODUCTION_IDS := ["farm", "logging", "trade"]
## 一次性收取量按“当前产率 × 60 秒”折算，再受有限储量约束。
const COLLECT_SECONDS := 60.0


func _ready() -> void:
	reset_data()


func reset_data() -> void:
	stock = {"food": 0, "materials": 0, "gold": 0}
	reserves = {"food": 0, "materials": 0, "gold": 0}
	levels = {"farm": 1, "logging": 1, "trade": 1}
	policy = "farm"
	season_mult = {"farm": 1.0, "logging": 1.0, "trade": 1.0}
	active = false
	lifetime_produced = {"food": 0.0, "materials": 0.0, "gold": 0.0}
	town_level = 1
	collected.clear()
	collected_by_industry.clear()
	collected_amounts = {"food": 0.0, "materials": 0.0, "gold": 0.0}
	active_event_id = ""
	active_event_text = ""
	active_event_detail = ""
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
	collected.clear()
	collected_by_industry.clear()
	collected_amounts = {"food": 0.0, "materials": 0.0, "gold": 0.0}
	active_event_id = ""
	active_event_text = ""
	active_event_detail = ""
	for industry_id: String in PRODUCTION_IDS:
		collected[industry_id] = false
	# 上一关结算得到的补给在下一关开局进入库存；每关只消费一次。
	var carry: Dictionary = {}
	if Meta != null and Meta.has_method("consume_carry_stock"):
		carry = Meta.consume_carry_stock()
	for key: String in RES_KEYS:
		stock[key] = float(stock.get(key, 0.0)) + float(carry.get(key, 0))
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


## 所有资源都不随时间增长。这里保留接口给旧界面/战斗调用，但不再产出。
func rates_by_resource() -> Dictionary:
	return {"food": 0.0, "materials": 0.0, "gold": 0.0}


func industry_for_resource(key: String) -> String:
	for entry: Variant in Content.list_of("industries"):
		if entry is Dictionary and String(entry.get("resource", "")) == key:
			return String(entry.get("id", ""))
	return ""


func has_industry_for_resource(key: String) -> bool:
	var industry_id := industry_for_resource(key)
	return industry_id != "" and int(levels.get(industry_id, 0)) > 0


## 天灾不再弹窗二选一：开局直接作用为减产，备战界面只显示常驻徽标。
func apply_auto_event() -> void:
	active_event_id = ""
	active_event_text = ""
	active_event_detail = ""
	if Run == null or Run.event_queue.is_empty():
		return
	var event := Content.event(Run.event_queue[0])
	if event.is_empty():
		return
	var effect: Dictionary = event.get("auto_effect", {})
	for key: String in effect.keys():
		season_mult[key] = float(season_mult.get(key, 1.0)) * float(effect[key])
	active_event_id = String(event.get("id", ""))
	active_event_text = String(event.get("auto_text", event.get("name", "")))
	active_event_detail = String(event.get("warning", ""))
	Run.events_resolved += 1
	Run.event_queue.clear()
	changed.emit()


func has_uncollected_resource(key: String) -> bool:
	var industry_id := industry_for_resource(key)
	if industry_id == "" or int(levels.get(industry_id, 0)) <= 0:
		return false
	return pending_collection_amount(industry_id) > 0.0


func can_collect(industry_id: String) -> bool:
	return active and PRODUCTION_IDS.has(industry_id) and pending_collection_amount(industry_id) > 0.0


## 一次性收取量：当前等级/季节/主攻方案下 60 秒产量，减去本关该建筑已收量，再受剩余储量限制。
func pending_collection_amount(industry_id: String) -> float:
	if not PRODUCTION_IDS.has(industry_id):
		return 0.0
	var industry: Dictionary = Content.industry(industry_id)
	if industry.is_empty() or int(levels.get(industry_id, 0)) <= 0:
		return 0.0
	var key := String(industry.get("resource", ""))
	var raw := maxf(0.0, rate_for(industry_id) * COLLECT_SECONDS)
	var already := float(collected_by_industry.get(industry_id, 0.0))
	return floor(minf(float(reserves.get(key, 0.0)), maxf(0.0, raw - already)))


func collection_amount(industry_id: String) -> float:
	return pending_collection_amount(industry_id)


func collect_industry(industry_id: String) -> Dictionary:
	if not can_collect(industry_id):
		return {}
	var industry: Dictionary = Content.industry(industry_id)
	var key := String(industry.get("resource", "materials"))
	var gained := pending_collection_amount(industry_id)
	if gained <= 0.0:
		return {}
	stock[key] = float(stock.get(key, 0.0)) + gained
	reserves[key] = maxf(0.0, float(reserves.get(key, 0.0)) - gained)
	lifetime_produced[key] = float(lifetime_produced.get(key, 0.0)) + gained
	collected[industry_id] = true
	collected_by_industry[industry_id] = float(collected_by_industry.get(industry_id, 0.0)) + gained
	collected_amounts[key] = float(collected_amounts.get(key, 0.0)) + gained
	changed.emit()
	return {"resource": key, "gained": gained, "industry": industry_id}


## 开局前兜底：把还没收取的产业一次性收齐，避免玩家忘记点击而少资源。
func collect_all() -> Dictionary:
	var result := {}
	for industry_id: String in PRODUCTION_IDS:
		var gained := collect_industry(industry_id)
		if not gained.is_empty():
			result[industry_id] = gained
	return result


func is_collected(industry_id: String) -> bool:
	return bool(collected.get(industry_id, false))


func collected_amount_for_resource(key: String) -> float:
	return float(collected_amounts.get(key, 0.0))


func collected_count() -> int:
	var total := 0
	for industry_id: String in PRODUCTION_IDS:
		if bool(collected.get(industry_id, false)):
			total += 1
	return total


## 兼容旧调用：现在也只是一次性收取，不再有冷却。
func can_gather(industry_id: String) -> bool:
	return can_collect(industry_id)


func gather_amount(industry_id: String) -> float:
	return collection_amount(industry_id)


func manual_gather(industry_id: String) -> Dictionary:
	return collect_industry(industry_id)


func production_tick(_delta: float) -> void:
	pass


func can_afford(cost: Dictionary) -> bool:
	if Meta != null and Meta.cheat_mode:
		return true
	for key: String in cost.keys():
		if float(stock.get(key, 0.0)) < float(cost[key]):
			return false
	return true


func try_spend(cost: Dictionary) -> bool:
	if Meta != null and Meta.cheat_mode:
		return true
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
	if Meta != null and Meta.has_method("record_city_progress"):
		Meta.record_city_progress()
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
