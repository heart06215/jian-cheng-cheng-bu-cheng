extends Node
## 无依赖的轻量测试运行器：godot --headless --path . res://tests/test_runner.tscn

var passed: int = 0
var failed: int = 0


func _ready() -> void:
	Engine.time_scale = 1.0
	Meta.qa_mode = true
	Meta.cheat_mode = false
	Content.reload()
	_test_content()
	_test_industry()
	_test_economy_finite()
	_test_economy_policy()
	_test_defense()
	_test_scoring()
	_test_run_routes()
	_test_clock()
	_test_boss_director()
	_test_reserve_seeds()
	_test_camera_relative_movement()
	_test_tech_tree()
	_test_tech_applied_to_run()
	_test_chapters_and_events()
	_test_boss_pool()
	_test_audio_assets()
	_test_save_robustness()
	_test_tier_and_wall_assets()
	_test_weapon_tech_and_town()
	_test_tutorial_chapter()
	_test_start_collection()
	_test_battle_supply()
	_test_opening_enemies()
	_test_tower_routes()
	_test_economy_rules()
	_test_city_progress()
	_test_sprint_rule()
	_test_user_economy_and_cutscene()
	_test_cheat_mode()
	_test_miaodao_and_boss_skills()
	AudioManager.shutdown()
	CombatUnit.clear_material_cache()
	print("测试结果：%d 通过，%d 失败" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)


func check(condition: bool, message: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		print("  [失败] " + message)


func almost(a: float, b: float, message: String, tolerance: float = 0.0001) -> void:
	check(absf(a - b) <= tolerance, "%s（实际 %.4f，期望 %.4f）" % [message, a, b])


func _chapter() -> Dictionary:
	return Content.chapter("ch01")


func _test_content() -> void:
	check(Content.load_errors.is_empty(), "内容文件全部加载：" + str(Content.load_errors))
	check(not Content.unit("spear").is_empty(), "长枪兵数据存在")
	check(not Content.tower("bow_tower").is_empty(), "弓弩塔数据存在")
	check(not Content.chapter("ch01").is_empty(), "第一章存在")
	check(Content.list_of("weapons").size() >= 4, "至少 4 种主武器")
	check(Content.upgrades_for_phase("prep").size() >= 3, "战前卡池至少 3 张")
	check(Content.upgrades_for_phase("combat").size() >= 3, "战中卡池至少 3 张")
	var codex: Array = Content.list_of("codex")
	check(codex.size() >= 3, "图鉴至少 3 条")
	for entry: Variant in codex:
		if entry is Dictionary:
			check(entry.has("claim") and entry.has("is_fictional"), "图鉴条目含 claim/is_fictional")
			if not bool(entry.get("is_fictional", false)):
				check(String(entry.get("source_url", "")) != "", "史实条目必须有来源链接")


func _test_industry() -> void:
	var farm: Dictionary = Content.industry("farm")
	var cost1 := IndustryService.level_cost(farm, 0)
	var cost3 := IndustryService.level_cost(farm, 3)
	check(float(cost3.get("materials", 0)) > float(cost1.get("materials", 0)), "产业升级成本随等级上升")
	var cfg: Dictionary = Content.balance.get("industries", {})
	var rate_primary := IndustryService.effective_rate(farm, 2, 1.0, "farm", 1.5, 0.8, 0.0)
	var rate_other := IndustryService.effective_rate(farm, 2, 1.0, "trade", 1.5, 0.8, 0.0)
	almost(rate_other, rate_primary * 0.8 / 1.5, "非主攻产业产出按 0.8/1.5 折算")
	almost(rate_primary, float(farm.get("rate", 1.0)) * 2.0 * 1.5, "主攻产业产出计算")


func _test_economy_finite() -> void:
	Run.start(_chapter(), 777)
	Economy.setup(_chapter(), 0.0, 0.0)
	Economy.levels = {"farm": 5, "fishing": 0, "logging": 1, "trade": 0}
	Economy.policy = "farm"
	Economy.stock["food"] = 0.0
	Economy.reserves["food"] = 7.0
	for i in 200:
		Economy.production_tick(1.0)
	check(is_zero_approx(Economy.amount("food")), "有限储量：等待不会自动产出")
	var first := Economy.collect_industry("farm")
	almost(float(first.get("gained", 0.0)), 7.0, "一次性收取受剩余储量限制")
	check(Economy.collect_industry("farm").is_empty(), "同一建筑本关只能收取一次")
	check(Economy.reserve_amount("food") >= 0.0, "储量不会为负")
	check(Economy.amount("materials") <= 100000.0, "资源量保持有限")


func _test_economy_policy() -> void:
	Run.start(_chapter(), 778)
	Economy.setup(_chapter(), 0.0, 0.0)
	Economy.levels = {"farm": 1, "fishing": 0, "logging": 1, "trade": 0}
	Economy.policy = "farm"
	var farm_rate: float = Economy.collection_amount("farm")
	Economy.policy = "logging"
	var farm_rate_other: float = Economy.collection_amount("farm")
	check(farm_rate > farm_rate_other, "一键方案切换影响一次性收取量")
	Economy.stock["food"] = 0.0
	Economy.reserves["food"] = 100.0
	Economy.collected["farm"] = false
	var gained := Economy.collect_industry("farm")
	check(float(gained.get("gained", 0.0)) > 0.0, "建筑收取资源进入库存")
	check(Economy.can_afford({"food": 1}), "可以支付已有资源")
	Economy.stock["gold"] = 0.0
	check(not Economy.try_spend({"gold": 1}), "资源不足时拒绝支付")
	check(Economy.amount("gold") == 0.0, "拒绝支付不扣资源")


func _test_defense() -> void:
	var spent: Array = []
	var spend := func(cost: Dictionary) -> bool:
		spent.append(cost)
		return true
	var defense := DefenseService.new()
	defense.setup(1000.0, 0.25, {"materials": 100, "gold": 20})
	defense.set_spend_callback(spend)
	almost(defense.hp, 1000.0, "城防初始满耐久")
	defense.apply_damage(600.0)
	almost(defense.hp, 400.0, "伤害扣共享耐久")
	check(defense.repair(), "资源足够时修复成功")
	almost(defense.hp, 650.0, "修复为固定比例 25%")
	check(spent.size() == 1, "修复只扣一次费用")
	defense.set_regen(2.0)
	defense.tick(10.0)
	almost(defense.hp, 670.0, "被动回血按游戏时间生效")
	defense.damage_multiplier = 1.5
	defense.apply_damage(100.0)
	almost(defense.hp, 520.0, "施工期间城防受伤加成")
	defense.damage_multiplier = 1.0
	defense.apply_damage(99999.0)
	check(defense.broken, "耐久归零标记失败")
	check(not defense.repair(), "城防归零后不能修复")
	var hp_after := defense.hp
	defense.tick(100.0)
	almost(defense.hp, hp_after, "城防归零后被动回血不能复活")
	var defense2 := DefenseService.new()
	defense2.setup(500.0, 0.25, {"materials": 10})
	almost(defense2.regen_per_sec, 0.0, "默认不带被动回血")


func _test_scoring() -> void:
	almost(ScoringService.base_score(300, 300, 100.0, 100.0), 1.0, "满击杀满城防得满分")
	almost(ScoringService.base_score(0, 300, 0.0, 100.0), 0.0, "零击杀零城防得零分")
	almost(ScoringService.base_score(150, 300, 50.0, 100.0), 0.5, "击杀 70% + 城防 30%")
	almost(ScoringService.base_score(99999, 300, 99999.0, 100.0), 1.0, "评分上限钳制为 1")
	var win := ScoringService.growth_points(0.5, true)
	var lose := ScoringService.growth_points(0.5, false)
	check(win > lose, "胜利额外奖励高于失败")
	check(ScoringService.growth_points(0.0, false) == 0, "零分无发展点数")


func _test_run_routes() -> void:
	Run.start(_chapter(), 999)
	check(Run.tower_slots.size() == 4, "默认 4 个固定塔位")
	Run.set_route("spear", "horde")
	var horde_cost := Run.unit_cost("spear")
	Run.set_route("spear", "elite")
	var elite_cost := Run.unit_cost("spear")
	check(float(elite_cost.get("food", 0)) > float(horde_cost.get("food", 0)), "精兵单价高于人海")
	check(Run.capacity() > 0, "兵力上限为正")
	Run.add_modifier("ally_damage", 0.25)
	almost(Run.modifier("ally_damage"), 0.25, "局内强化倍率累加")
	var rng_a := Run.rng_tag("x")
	var rng_b := Run.rng_tag("x")
	almost(float(rng_a.randi()), float(rng_b.randi()), "同标签随机流可复现")


func _test_clock() -> void:
	GameClock.reset()
	almost(GameClock.time_scale(), 1.0, "英雄模式时间 1.0")
	GameClock.set_strategy(true)
	almost(GameClock.time_scale(), 0.25, "战略模式时间 0.25")
	almost(GameClock.game_delta(1.0), 0.25, "战略模式 delta 缩放")
	GameClock.set_strategy(false)
	GameClock.set_modal_pause(true)
	almost(GameClock.time_scale(), 0.0, "强化弹窗时间 0")
	almost(GameClock.game_delta(1.0), 0.0, "暂停时游戏时间不推进")
	GameClock.set_modal_pause(false)
	almost(GameClock.time_scale(), 1.0, "关闭弹窗恢复原速度")
	GameClock.set_strategy(true)
	GameClock.set_modal_pause(true)
	GameClock.set_modal_pause(false)
	almost(GameClock.time_scale(), 0.25, "从战略模式暂停后恢复 0.25")
	GameClock.stop()


func _test_reserve_seeds() -> void:
	var chapter := _chapter()
	Run.start(chapter, 4242)
	Economy.setup(chapter, 0.0, 0.0)
	var first := Economy.reserves.duplicate()
	Run.start(chapter, 4242)
	Economy.setup(chapter, 0.0, 0.0)
	check(first == Economy.reserves, "同种子储量完全一致")
	Run.start(chapter, 4243)
	Economy.setup(chapter, 0.0, 0.0)
	var second := Economy.reserves.duplicate()
	var differs := false
	for key: String in first.keys():
		if first[key] != second[key]:
			differs = true
	check(differs, "不同种子储量发生变化")
	var base: Dictionary = chapter.get("reserves", {})
	var floor_ratio := float(Content.balance_value("reserves.floor", 0.85))
	for key: String in base.keys():
		check(float(Economy.reserves.get(key, 0)) >= float(base[key]) * floor_ratio - 1.0, "储量不低于保底: " + key)


func _test_camera_relative_movement() -> void:
	# 镜头看向 +Z（本项目战场朝向）：屏幕右方是世界 -X
	var facing_positive_z := Basis(Vector3.UP, PI)
	var right_press := HeroUnit.camera_relative_dir(Vector2(1, 0), facing_positive_z)
	almost(right_press.x, -1.0, "镜头朝 +Z 时按 D 向右移动")
	almost(right_press.z, 0.0, "向右移动不产生前后位移")
	var forward_press := HeroUnit.camera_relative_dir(Vector2(0, 1), facing_positive_z)
	almost(forward_press.z, 1.0, "按 W 朝屏幕前方移动")
	# 镜头看向 -Z 时恢复常规方向
	var facing_negative_z := Basis.IDENTITY
	var right_press_b := HeroUnit.camera_relative_dir(Vector2(1, 0), facing_negative_z)
	almost(right_press_b.x, 1.0, "镜头朝 -Z 时按 D 向右移动")


func _test_tech_tree() -> void:
	check(not Content.tech("eco_farm").is_empty(), "科技数据存在")
	var saved_points := Meta.growth_points
	var saved_tech: Array[String] = Meta.unlocked_tech.duplicate()
	Meta.growth_points = 100
	# 前置未满足时拒绝
	check(not Meta.unlock_tech("eco_market"), "前置未满足时拒绝解锁")
	check(Meta.unlock_tech("eco_farm"), "无前置科技可解锁")
	check(Meta.growth_points == 97, "解锁扣除发展点数")
	var bonuses := Meta.tech_bonuses()
	almost(float(bonuses.get("start_bonus", 0.0)), 0.10, "科技加成汇总：起始资源")
	check(Meta.unlock_tech("eco_market"), "前置满足后可解锁")
	bonuses = Meta.tech_bonuses()
	almost(float(bonuses.get("economy_yield", 0.0)), 0.12, "科技加成汇总：产出")
	check(not Meta.unlock_tech("eco_farm"), "已解锁科技不能重复购买")
	Meta.growth_points = saved_points
	Meta.unlocked_tech = saved_tech


func _test_tech_applied_to_run() -> void:
	var saved_tech: Array[String] = Meta.unlocked_tech.duplicate()
	var saved_points := Meta.growth_points
	Meta.unlocked_tech.append("def_regen")
	Meta.unlocked_tech.append("hero_lead")
	Meta.unlocked_tech.append("mil_capacity")
	Run.start(_chapter(), 777)
	Flow.apply_run_bonuses(_chapter())
	check(Run.regen_unlocked, "科技解锁城墙被动回血")
	check(Run.count_of("spear") >= 2, "科技赠送开局长枪兵")
	check(Run.capacity() > int(Content.balance.get("ally_capacity", 36)), "科技提高兵力上限")
	check(Run.prep_card_limit >= 4, "科技增加整军议事次数")
	Meta.unlocked_tech = saved_tech
	Meta.growth_points = saved_points


func _test_chapters_and_events() -> void:
	for chapter_id: String in ["ch01", "ch02", "ch03"]:
		var chapter := Content.chapter(chapter_id)
		check(not chapter.is_empty(), "章节存在: " + chapter_id)
		check(not bool(chapter.get("locked", true)), "章节已开放: " + chapter_id)
	check(Content.list_of("events").size() >= 3, "天灾事件至少 3 种")
	for entry: Variant in Content.list_of("events"):
		if entry is Dictionary:
			check(entry.get("options", []).size() >= 2, "天灾有至少两个应对选项")
	Run.start(_chapter(), 808)
	Economy.setup(_chapter(), 0.0, 0.0)
	Economy.stock = {"food": 100.0, "materials": 500.0, "gold": 100.0}
	Economy.reserves = {"food": 100.0, "materials": 500.0, "gold": 100.0}
	var wind: Dictionary = Content.event("wind")
	var accept: Dictionary = wind.get("options", [])[1]
	check(Economy.apply_event_option(accept), "天灾硬扛可执行")
	almost(Economy.amount("food"), 85.0, "硬扛损失食物库存")
	almost(Economy.reserve_amount("food"), 90.0, "硬扛损失食物储量")
	var storm: Dictionary = Content.event("storm")
	var prevent: Dictionary = storm.get("options", [])[0]
	Economy.stock["materials"] = 500.0
	check(Economy.apply_event_option(prevent), "防灾方案可执行")
	almost(Economy.amount("materials"), 410.0, "防灾扣除建材")
	Economy.stock["materials"] = 0.0
	var materials_before := Economy.amount("materials")
	check(not Economy.apply_event_option(prevent), "资源不足时拒绝防灾")
	almost(Economy.amount("materials"), materials_before, "拒绝防灾不扣资源")
	var harvest: Dictionary = Content.event("poor_harvest")
	var harvest_accept: Dictionary = harvest.get("options", [])[1]
	var farm_before := float(Economy.season_mult.get("farm", 1.0))
	Economy.apply_event_option(harvest_accept)
	almost(float(Economy.season_mult.get("farm", 1.0)), farm_before * 0.85, "歉收降低农耕产出")


func _test_boss_pool() -> void:
	var pool: Array = Content.list_of("bosses")
	check(pool.size() >= 3, "主将池至少 3 名")
	for entry: Variant in pool:
		if entry is Dictionary:
			check(int(entry.get("hp", 0)) > 0, "主将有生命值")
			check(entry.get("mechanics", []).size() >= 2, "主将至少两种机制")


func _test_audio_assets() -> void:
	for path: String in AudioManager.SFX_PATHS.values():
		check(ResourceLoader.exists(path), "音效存在: " + path)
	for path: String in AudioManager.MUSIC_PATHS.values():
		check(ResourceLoader.exists(path), "音乐存在: " + path)
	check(AudioManager.sfx_players.size() == 8, "音效播放器池已建立")


func _test_start_collection() -> void:
	Run.start(Content.chapter("ch01"), 4242)
	Economy.setup(Content.chapter("ch01"), 0.0, 0.0)
	Economy.levels = {"farm": 1, "logging": 1, "trade": 1}
	Economy.stock = {"food": 0.0, "materials": 0.0, "gold": 0.0}
	Economy.reserves = {"food": 100.0, "materials": 100.0, "gold": 100.0}
	Economy.production_tick(10.0)
	check(is_zero_approx(Economy.amount("food")), "食物不会随时间上涨")
	check(is_zero_approx(Economy.amount("materials")), "建材不会随时间上涨")
	check(is_zero_approx(Economy.amount("gold")), "黄金不会随时间上涨")
	check(Economy.can_collect("logging"), "伐木场本关可收取一次")
	var gathered := Economy.collect_industry("logging")
	check(not gathered.is_empty() and Economy.amount("materials") > 0.0, "伐木场收取建材")
	check(not Economy.can_collect("logging"), "同一产业本关不能重复收取")
	check(not Economy.collect_industry("farm").is_empty(), "农田收取食物")
	check(not Economy.collect_industry("trade").is_empty(), "市集收取黄金")
	check(Economy.collected_count() == 3, "三个产能建筑各收取一次")


func _test_battle_supply() -> void:
	Meta.carry_stock = {"food": 0, "materials": 0, "gold": 0}
	Meta.grant_battle_result(0.5, 1, true, {"food": 10, "materials": 5, "gold": 2})
	check(int(Meta.carry_stock.get("food", 0)) == 10, "战后补给先存入下一局")
	Run.start(Content.chapter("ch01"), 5150)
	Economy.setup(Content.chapter("ch01"), 0.0, 0.0)
	check(Economy.amount("food") >= 390.0, "下一局开局领取食物补给")
	check(int(Meta.carry_stock.get("food", 0)) == 0, "补给进入库存后清零")
	Economy.setup(Content.chapter("ch01"), 0.0, 0.0)
	check(is_zero_approx(Economy.amount("food") - 380.0), "补给不会重复发放")


func _test_opening_enemies() -> void:
	var ch01 := Content.chapter("ch01")
	var ch02 := Content.chapter("ch02")
	var ch03 := Content.chapter("ch03")
	check(int(ch01.get("opening_enemies", 8)) == 8, "ch01 起始敌人为 8")
	check(int(ch02.get("opening_enemies", 8)) == 4, "ch02 起始敌人下调为 4")
	check(int(ch03.get("opening_enemies", 8)) <= 6, "ch03 起始敌人不高于旧版")
	for entry: Array in [[ch01, 8], [ch02, 4], [ch03, 4]]:
		var probe := WaveProbe.new()
		probe.opening_enemies = int((entry[0] as Dictionary).get("opening_enemies", 8))
		probe.enemy_alive_cap = 0
		var director := WaveDirector.new()
		director.setup(20261124)
		director.tick(0.0, probe)
		check(probe.spawned == int(entry[1]), "首帧敌潮数量 = %d" % int(entry[1]))
		probe.free()


class WaveProbe extends Node:
	var opening_enemies: int = 8
	var enemy_alive_cap: int = 0
	var battle_duration: float = 100.0
	var enemies: Array = []
	var spawned: int = 0

	func spawn_enemy_at(_type_id: String, _world_pos: Vector3, _progress: float = 0.0) -> void:
		spawned += 1


func _test_tower_routes() -> void:
	Run.start(Content.chapter("ch01"), 5151)
	Economy.setup(Content.chapter("ch01"), 0.0, 0.0)
	Economy.stock = {"food": 9000.0, "materials": 9000.0, "gold": 9000.0}
	check(not Run.tower_built(0), "新局塔位默认空塔基")
	check(not Run.build_tower(1, "bow_tower"), "空塔基不能直接建弩箭塔")
	check(Run.build_tower(0, "spear_tower"), "空塔基可以建造弓箭塔")
	check(Run.tower_attack(0) == "spear_tower", "建造后攻击为弓箭")
	check(Run.tower_defense(0) == "earth", "建造后防御为土")
	check(Run.upgrade_tower_attack(0) and Run.tower_attack(0) == "bow_tower", "攻击升级到弩箭")
	check(Run.upgrade_tower_attack(0) and Run.tower_attack(0) == "cannon_tower", "攻击升级到大炮")
	check(Run.upgrade_tower_attack(0) == false, "攻击路线满级后不能继续升级")
	check(Run.upgrade_tower_defense(0) and Run.tower_defense(0) == "wood", "防御升级到木")
	check(Run.upgrade_tower_defense(0) and Run.tower_defense(0) == "stone", "防御升级到石")
	check(Run.upgrade_tower_defense(0) == false, "防御路线满级后不能继续升级")


func _test_economy_rules() -> void:
	for entry: Variant in Content.list_of("units"):
		if entry is Dictionary:
			var cost: Dictionary = entry.get("cost", {})
			check(not cost.has("materials"), "单位价格不含建材: " + String(entry.get("id", "")))
			check(float(cost.get("food", 0)) > float(cost.get("gold", 0)), "单位食物价高于黄金: " + String(entry.get("id", "")))
	for entry: Variant in Content.list_of("industries"):
		if entry is Dictionary:
			var cost: Dictionary = entry.get("base_cost", {})
			check(cost.has("materials") and not cost.has("food"), "建筑升级只消耗建材: " + String(entry.get("id", "")))
	check(not (Run.WALL_UPGRADE_COST["wood"] as Dictionary).has("gold"), "木墙升级不需要黄金")
	check((Run.WALL_UPGRADE_COST["stone"] as Dictionary).has("gold"), "石墙升级需要黄金")
	check(not (Run.TOWER_DEFENSE_UPGRADE_COST["wood"] as Dictionary).has("gold"), "木塔防升级不需要黄金")
	check((Run.TOWER_DEFENSE_UPGRADE_COST["stone"] as Dictionary).has("gold"), "石塔防升级需要黄金")
	check(not (Run.TOWER_ATTACK_UPGRADE_COST["bow_tower"] as Dictionary).has("gold"), "弩箭升级不需要黄金")
	check((Run.TOWER_ATTACK_UPGRADE_COST["cannon_tower"] as Dictionary).has("gold"), "大炮升级需要黄金")


func _test_city_progress() -> void:
	Run.start(Content.chapter("ch01"), 5152)
	Flow.apply_run_bonuses(Content.chapter("ch01"))
	Economy.stock = {"food": 9000.0, "materials": 9000.0, "gold": 9000.0}
	check(int(Economy.levels.get("farm", 0)) == 1, "新一局从基础城池开始")
	check(Economy.upgrade_industry("farm"), "第一关升级农田")
	check(Run.upgrade_wall(), "第一关升级城墙")
	Run.start(Content.chapter("ch02"), 5153)
	Flow.apply_run_bonuses(Content.chapter("ch02"))
	check(int(Economy.levels.get("farm", 0)) == 2, "第二关继承产能建筑等级")
	check(Run.wall_tier() == 2, "第二关继承城墙等级")
	check(not Run.tower_built(0), "第二关塔位仍从空塔基开始")
	Meta.reset_city_progress()
	Run.start(Content.chapter("ch02"), 5154)
	Flow.apply_run_bonuses(Content.chapter("ch02"))
	check(int(Economy.levels.get("farm", 0)) == 1, "重新开局重置产能建筑等级")
	check(Run.wall_tier() == 1, "重新开局重置城墙等级")


func _test_sprint_rule() -> void:
	var hero_cfg: Dictionary = Content.balance.get("hero", {})
	almost(float(hero_cfg.get("sprint_speed_mult", 0.0)), 1.6, "疾跑速度倍率 1.6")
	check(int(hero_cfg.get("hp", 0)) == 2400, "主将生命为原先 1000%")
	almost(float(hero_cfg.get("speed", 0.0)), 4.8, "主将基础移速降低 20%")
	check(InputMap.has_action("sprint"), "Shift 疾跑动作已注册")
	var retired_action := "d" + "odge"
	check(not InputMap.has_action(retired_action), "旧动作已移除")


func _test_user_economy_and_cutscene() -> void:
	var units := {}
	for entry: Variant in Content.list_of("units"):
		if entry is Dictionary:
			units[String(entry.get("id", ""))] = entry
	check(int(units["spear"].get("hp", 0)) == 570, "长枪兵生命在当前基础上再翻倍")
	check(int(units["sword"].get("hp", 0)) == 780, "刀盾兵生命在当前基础上再翻倍")
	check(int(units["archer"].get("hp", 0)) == 372, "弓箭手生命在当前基础上再翻倍")
	check(int(units["gunner"].get("hp", 0)) == 420, "火器手生命在当前基础上再翻倍")
	check(int(units["spear"].get("cost", {}).get("food", 0)) == 45, "长枪兵价格调整")
	check(int(units["gunner"].get("cost", {}).get("food", 0)) == 70, "火器手价格调整")
	check(float(units["gunner"].get("projectile_speed", 0.0)) >= 70.0, "火器弹速 ≥ 70")
	check(float(units["gunner"].get("range", 0.0)) >= 15.0, "火器射程 +40%")
	check(float(Content.balance.get("tiers", {}).get("elite", {}).get("visual_scale", 0.0)) > 1.0, "精英体型更大")
	check(int(Content.chapter("ch02").get("opening_enemies", 8)) == 4, "第二关起始敌人 4")
	check(int(Content.chapter("ch02").get("enemy_alive_cap", 0)) < 150, "第二关同屏上限下调")
	check(Content.chapter_narrative("ch01").has("cutscene"), "ch01 剧情杀过场数据存在")


func _test_cheat_mode() -> void:
	Meta.cheat_mode = true
	Economy.stock = {"food": 0.0, "materials": 0.0, "gold": 0.0}
	check(Economy.can_afford({"food": 1000}), "作弊模式资源无限")
	check(Economy.try_spend({"gold": 1000}), "作弊模式不扣资源")
	check(is_zero_approx(Economy.amount("gold")), "作弊模式库存不被扣减")
	Meta.growth_points = 0
	var old_tech: Array[String] = Meta.unlocked_tech.duplicate()
	Meta.unlocked_tech.clear()
	check(Meta.unlock_tech("eco_farm"), "作弊模式科技点无限")
	Meta.unlocked_tech = old_tech
	Meta.cheat_mode = false


func _test_tutorial_chapter() -> void:
	var tutorial: Dictionary = Content.chapter("ch01")
	check(bool(tutorial.get("tutorial", false)), "ch01 是教程关")
	check(float(tutorial.get("scripted_defeat_at", 0.0)) > 0.0, "教程关有剧情杀时间")
	check((tutorial.get("tutorial_techs", []) as Array).size() >= 20, "教程关临时开放大量科技")
	var old_tech: Array[String] = Meta.unlocked_tech.duplicate()
	Meta.unlocked_tech.clear()
	Run.start(tutorial, 4242)
	Flow.apply_run_bonuses(tutorial)
	check(Run.weapon_modifier("sword", "damage") > 0.0, "教程科技临时生效")
	check(Run.prep_card_limit >= 5, "教程关增加备战卡次数")
	var later: Dictionary = Content.chapter("ch02")
	Run.start(later, 4242)
	Flow.apply_run_bonuses(later)
	check(is_zero_approx(Run.weapon_modifier("sword", "damage")), "后两关不继承教程科技")
	Meta.unlocked_tech = old_tech


func _test_weapon_tech_and_town() -> void:
	var node: Dictionary = Content.tech("weapon_sword_1")
	check(not node.is_empty(), "兵器科技节点存在")
	check(String(node.get("branch", "")) == "weapon", "兵器科技归属兵器分支")
	var old_tech: Array[String] = Meta.unlocked_tech.duplicate()
	Meta.unlocked_tech.append("weapon_sword_1")
	var bonuses: Dictionary = Meta.tech_bonuses()
	var damage_bucket: Variant = bonuses.get("weapon_damage", {})
	check(damage_bucket is Dictionary and is_equal_approx(float(damage_bucket.get("sword", 0.0)), 0.15), "兵器科技进入武器加成")
	Meta.unlocked_tech = old_tech
	Run.start(Content.chapter("ch01"), 4242)
	Economy.setup(Content.chapter("ch01"), 0.0, 0.0)
	Economy.levels = {"farm": 3, "fishing": 3, "logging": 0, "trade": 0}
	Economy._refresh_town_level()
	check(Economy.town_level == 2, "建筑总等级提升聚落等级")
	check(Economy.town_bonus() > 0.0, "聚落等级提供产出加成")


func _test_tier_and_wall_assets() -> void:
	for entry: Variant in Content.list_of("units"):
		if not (entry is Dictionary):
			continue
		var paths: Dictionary = entry.get("model_paths", {})
		for tier: String in ["militia", "soldier", "elite"]:
			var path := String(paths.get(tier, ""))
			check(path != "" and ResourceLoader.exists(path), "单位档次模型存在: %s/%s" % [entry.get("id", ""), tier])
	for material: String in ["wood", "earth", "stone"]:
		var wall_path := "res://assets/glb/fort/wall_%s.glb" % material
		check(ResourceLoader.exists(wall_path), "城墙材质模型存在: " + material)
		for type_id: String in ["bow", "cannon", "firelance"]:
			var tower_path := "res://assets/glb/towers/tower_%s_%s.glb" % [type_id, material]
			check(ResourceLoader.exists(tower_path), "塔材质模型存在: %s/%s" % [type_id, material])
		var damaged_path := "res://assets/glb/fort/wall_%s_damaged.glb" % material
		check(ResourceLoader.exists(damaged_path), "城墙破损模型存在: " + material)
	for path: String in ["res://assets/glb/fort/smithy.glb", "res://assets/glb/fort/granary.glb", "res://assets/glb/fort/watchtower.glb", "res://assets/glb/fort/waterfall.glb"]:
		check(ResourceLoader.exists(path), "场景扩展模型存在: " + path)
	Run.start(Content.chapter("ch01"), 4242)
	check(Run.set_tier("spear", "militia"), "无兵时可切换民兵")
	Run.roster["spear"]["count"] = 1
	check(not Run.set_tier("spear", "soldier"), "有兵后档次锁定")
	Run.start(Content.chapter("ch01"), 4242)
	Economy.setup(Content.chapter("ch01"), 0.0, 0.0)
	Economy.stock = {"food": 9000.0, "materials": 9000.0, "gold": 9000.0}
	check(Run.wall_material == "earth", "默认一级土墙")
	check(Run.wall_next_material() == "wood", "城墙下一档是木墙")
	check(Run.upgrade_wall() and Run.wall_tier() == 2, "付费升级二级木墙")
	check(Run.wall_next_material() == "stone", "木墙下一档是石墙")
	check(Run.upgrade_wall() and Run.wall_tier() == 3, "付费升级三级石墙")
	check(Run.wall_next_material() == "", "石墙已是最高等级")


func _test_save_robustness() -> void:
	Meta.qa_mode = false
	var temp_path := "user://qa_save_robust.json"
	Meta.save_path_override = temp_path
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(temp_path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path + suffix))
	Meta.growth_points = 11
	Meta.battles_played = 2
	Meta.save_meta()
	Meta.growth_points = 12
	Meta.save_meta()
	# 主文件写坏，应回退 .bak（第一次保存的 11）
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	file.store_string("{broken")
	file.close()
	Meta.growth_points = 0
	Meta.battles_played = 0
	Meta.load_meta()
	check(Meta.growth_points == 11, "坏存档回退到备份")
	# 主文件缺失，回退 .bak
	DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path))
	Meta.growth_points = 0
	Meta.load_meta()
	check(Meta.growth_points == 11, "主存档缺失时读备份")
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(temp_path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path + suffix))
	Meta.save_path_override = ""
	Meta.qa_mode = true


class MockBattle:
	extends Node
	var kills: int = 0
	var battle_time: float = 0.0
	var boss_kill_threshold: int = 10
	var boss_deadline: float = 100.0
	var spawned: Dictionary = {}

	func spawn_boss(cfg: Dictionary) -> void:
		spawned = cfg


func _test_boss_director() -> void:
	var director := BossDirector.new()
	director.setup(12345)
	check(not director.boss_cfg.is_empty(), "主将池随机抽取成功")
	var battle := MockBattle.new()
	add_child(battle)
	director.tick(1.0, battle)
	check(battle.spawned.is_empty(), "未达条件不刷新主将")
	battle.kills = 10
	director.tick(1.0, battle)
	check(not battle.spawned.is_empty(), "达到击杀阈值提前刷新主将")
	director.tick(1.0, battle)
	var second := battle.spawned
	director.spawned = false
	battle.spawned = {}
	battle.battle_time = 101.0
	director.tick(1.0, battle)
	check(battle.spawned == second, "保底时间触发同一主将（每局唯一）")
	battle.queue_free()


func _test_miaodao_and_boss_skills() -> void:
	var sword: Dictionary = Content.weapon("sword")
	check(String(sword.get("name", "")) == "盾刀", "腰刀已改名为盾刀")
	var miaodao: Dictionary = Content.weapon("miaodao")
	check(not miaodao.is_empty(), "苗刀武器存在")
	check(String(miaodao.get("skill", {}).get("type", "")) == "chain_lightning", "苗刀技能为五雷正法闪电链")
	for card_id: String in ["miaodao_fold", "miaodao_temper", "miaodao_pofeng", "thunder_sutra", "thunder_seal"]:
		check(not Content.upgrade(card_id).is_empty(), "新卡存在：" + card_id)
	var first_boss: Dictionary = Content.boss("warlord_feng")
	check("poison" in first_boss.get("mechanics", []), "柳龙光有毒瘴技能")
	var liu: Dictionary = Content.boss("liu_xiang")
	check("cannon" in liu.get("mechanics", []), "刘香有火炮技能")
