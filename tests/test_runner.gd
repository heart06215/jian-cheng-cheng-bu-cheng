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
	_test_copy_structure()
	_test_boss_pool()
	_test_audio_assets()
	_test_save_robustness()
	_test_save_migration()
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
	_test_chapter_unlock_progression()
	_test_miaodao_and_boss_skills()
	_test_colorblind_colors()
	_test_keybinds_and_ui_scale()
	_test_handheld_platform()
	_test_sol_delivery_assets()
	_test_sol_ground_skills_assets()
	_test_art013_assets()
	_test_art014_assets()
	_test_spear_combo_animations()
	_test_prep_combat_cards()
	_test_card_v2_system()
	_test_time_of_day()
	_test_short_session_polish()
	AudioManager.stop_all()
	await get_tree().create_timer(0.2).timeout
	AudioManager.shutdown()
	CombatUnit.clear_material_cache()
	await get_tree().create_timer(0.15).timeout
	print("测试结果：%d 通过，%d 失败" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)


func _test_handheld_platform() -> void:
	Platform.force_handheld = true
	check(Platform.is_handheld(), "Dora 掌机可通过 force_handheld 识别")
	check(Platform.base_viewport_size() == Vector2i(800, 600), "掌机逻辑分辨率为 800×600")
	check(Platform.ui_font_scale() > 1.0, "掌机字号倍率大于 1")
	check(UIKit.fs(17) == 22, "掌机 17 号字放大到 22")
	check(not Platform.prefers_touch_controls(), "掌机不启用触屏摇杆")
	check(Platform.detect_quality_tier() == "low", "掌机自动检测为低画质")
	check(Platform.default_quality() == "low", "掌机默认低画质")
	Platform.force_handheld = false
	check(not Platform.is_handheld(), "掌机标记复位")
	Platform.force_mobile = true
	check(Platform.is_mobile(), "手机端可通过 force_mobile 识别")
	check(Platform.QUALITY_TIERS.has(Platform.detect_quality_tier()), "手机自动检测返回低/中/高")
	check(Platform.default_quality() == Platform.detect_quality_tier(), "手机默认采用检测结果")
	check(Platform.mobile_base_size("low") == Platform.mobile_base_size("high"), "画质档不改变手机逻辑分辨率")
	check(Platform.mobile_base_size("low") in [Vector2i(1280, 720), Vector2i(1440, 810)], "手机逻辑分辨率按屏幕落到 720p/810p")
	check(not Platform.prefers_reduced_vfx(), "手机默认保留战斗反馈特效")
	Platform.force_mobile = false
	check(Platform.base_viewport_size() == Vector2i(1600, 900), "桌面逻辑分辨率保持 1600×900")
	check(UIKit.fs(17) == 19, "桌面字号全局 +2")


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
	check(Content.prep_combat_cards().size() >= 3, "战前起手卡池至少 3 张")
	check(Content.upgrades_for_phase("combat").size() >= 3, "战中卡池至少 3 张")
	var codex: Array = Content.list_of("codex")
	check(codex.size() >= 20, "图鉴扩展到至少 20 条")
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
	almost(ScoringService.escort_score(0, 300, 100.0, 100.0, 1.0), 0.80, "ch01 护撤：满城防满时长零击杀得 80 分")
	almost(ScoringService.escort_score(150, 300, 50.0, 100.0, 0.5), 0.50, "ch01 护撤：击杀/城防/生存各半得 50 分")
	almost(ScoringService.escort_score(0, 300, 0.0, 100.0, 0.0), 0.0, "ch01 护撤：全失守得 0 分")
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
	var total_cost := 0
	for entry: Variant in Content.list_of("tech"):
		if entry is Dictionary:
			total_cost += int(entry.get("cost", 0))
	check(total_cost >= 500 and total_cost <= 700, "武库总成本减半到三章可解锁大半")
	var saved_points := Meta.growth_points
	var saved_tech: Array[String] = Meta.unlocked_tech.duplicate()
	Meta.unlocked_tech = saved_tech.duplicate()
	Meta.unlocked_tech.erase("eco_farm")
	Meta.unlocked_tech.erase("eco_market")
	Meta.growth_points = 100
	# 前置未满足时拒绝
	check(not Meta.unlock_tech("eco_market"), "前置未满足时拒绝解锁")
	check(Meta.unlock_tech("eco_farm"), "无前置科技可解锁")
	check(Meta.growth_points == 86, "解锁扣除减半后的发展点数")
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
	check(Run.prep_card_limit >= 3, "科技增加整军议事次数")
	Meta.unlocked_tech = saved_tech
	Meta.growth_points = saved_points


func _test_chapters_and_events() -> void:
	for chapter_id: String in ["ch01", "ch02", "ch03"]:
		var chapter := Content.chapter(chapter_id)
		check(not chapter.is_empty(), "章节存在: " + chapter_id)
		check(not bool(chapter.get("locked", true)), "章节已开放: " + chapter_id)
	check(Content.list_of("events").size() >= 3, "天灾事件至少 3 种")
	check(float(Content.chapter("ch02").get("flank_event_at", 0.0)) > 0.0, "ch02 配置水门侧袭事件")
	check(int(Content.chapter("ch02").get("flank_event_count", 0)) >= 4, "ch02 侧袭有足够敌军")
	check(float(Content.chapter("ch03").get("last_stand_at", 0.0)) > 0.0, "ch03 配置背水一战事件")
	check((Content.chapter("ch01").get("enemy_pool", []) as Array).has("grunt"), "ch01 敌潮编成含海寇")
	check(not (Content.chapter("ch01").get("enemy_pool", []) as Array).has("ram"), "ch01 敌潮不刷攻城槌")
	check((Content.chapter("ch02").get("enemy_pool", []) as Array).has("raider"), "ch02 敌潮编成含精锐")
	check((Content.chapter("ch03").get("enemy_pool", []) as Array).has("ram"), "ch03 敌潮编成含攻城槌")
	check(float(Content.chapter("ch01").get("wall_hp", 0.0)) >= 10000.0, "ch01 城墙血量为旧值三分之一")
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


func _test_copy_structure() -> void:
	for chapter_id: String in ["ch01", "ch02", "ch03"]:
		var narrative := Content.chapter_narrative(chapter_id)
		check(String(narrative.get("intro", "")) != "", "章节有开场文案: " + chapter_id)
		check(String(narrative.get("victory", "")) != "", "章节有胜利文案: " + chapter_id)
		check(String(narrative.get("defeat", "")) != "", "章节有失败文案: " + chapter_id)
		var cutscene: Array = narrative.get("cutscene", [])
		check(cutscene.size() >= 5, "章节过场至少 5 句: " + chapter_id)
		var images: Dictionary = {}
		var portraits: Dictionary = {}
		for line: Variant in cutscene:
			if not (line is Dictionary):
				continue
			var image := String(line.get("image", ""))
			check(image != "", "过场保留 image: " + chapter_id)
			images[image] = true
			var portrait := String(line.get("portrait", ""))
			if portrait != "":
				portraits[portrait] = true
		var min_images := 4 if chapter_id == "ch01" else 2
		check(images.size() >= min_images, "过场插画数量达标: " + chapter_id)
		for image_path: String in images.keys():
			check(ResourceLoader.exists(image_path), "过场插画存在: " + image_path)
		if chapter_id == "ch01":
			check(cutscene.size() == 7, "ch01 过场为 7 句")
			check(portraits.size() >= 4, "ch01 过场使用 4 个头像")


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
	for path: String in AudioManager.STING_PATHS.values():
		check(ResourceLoader.exists(path), "胜负提示音存在: " + path)
	for track: String in ["menu", "prep", "battle_ch01", "battle_ch02", "battle_ch03", "boss", "results"]:
		var stream: AudioStream = load(String(AudioManager.MUSIC_PATHS[track]))
		check(stream is AudioStreamOggVorbis and (stream as AudioStreamOggVorbis).loop, "循环曲导入开启 loop: " + track)
	var cutscene_stream: AudioStream = load(String(AudioManager.MUSIC_PATHS["cutscene_ch01"]))
	check(cutscene_stream is AudioStreamOggVorbis and not (cutscene_stream as AudioStreamOggVorbis).loop, "过场曲不循环")
	check(AudioManager.sfx_players.size() == 8, "音效播放器池已建立")
	check(AudioManager.battle_music_track("ch02") == "battle_ch02", "战斗曲按章节选择")
	check(AudioManager.battle_music_track("ch99") == "battle_ch01", "未知章节回退到第一关战斗曲")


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
	check(int(ch01.get("opening_enemies", 8)) == 10, "ch01 起始敌人为 10")
	check(int(ch02.get("opening_enemies", 8)) == 4, "ch02 起始敌人下调为 4")
	check(int(ch03.get("opening_enemies", 8)) <= 6, "ch03 起始敌人不高于旧版")
	for entry: Array in [[ch01, 10], [ch02, 4], [ch03, 4]]:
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
	var chapter: Dictionary = {}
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
	almost(Run.tower_wall_hp_bonus(), 0.02, "木塔给城墙 +2% 耐久", 0.001)
	check(Run.upgrade_tower_defense(0) and Run.tower_defense(0) == "stone", "防御升级到石")
	almost(Run.tower_wall_hp_bonus(), 0.04, "石塔给城墙 +4% 耐久", 0.001)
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
	check(int(units["spear"].get("hp", 0)) == 760, "长枪兵生命已提高")
	check(int(units["sword"].get("hp", 0)) == 980, "刀盾兵生命已提高")
	check(int(units["archer"].get("hp", 0)) == 480, "弓箭手生命已提高")
	check(int(units["gunner"].get("hp", 0)) == 540, "火器手生命已提高")
	check(float(Content.weapon("sword").get("damage", 0)) < float(Content.enemy("grunt").get("hp", 0)), "盾刀不再一剑秒普通倭兵")
	check(float(Content.weapon("bow").get("damage", 0)) == 18.0, "弓伤害按首轮平衡下调")
	check(ScoringService.resource_merit({"food": 100, "materials": 100, "gold": 50}, true) == 30, "余资换功勋按比例折算")
	check(ScoringService.resource_merit({"food": 100, "materials": 100, "gold": 50}, false) == 18, "失败余资折算减半")
	check(ScoringService.resource_merit({"food": 99999, "materials": 99999, "gold": 99999}, true) == 40, "余资折算单局封顶")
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


func _test_chapter_unlock_progression() -> void:
	var old_cleared: Array[String] = Meta.cleared_chapters.duplicate()
	var old_cheat := Meta.cheat_mode
	var old_qa := Meta.qa_mode
	var old_growth := Meta.growth_points
	var old_total_growth := Meta.total_growth
	Meta.qa_mode = true
	Meta.cheat_mode = false
	Meta.cleared_chapters.clear()
	check(Meta.is_chapter_unlocked("ch01"), "第一章默认开放")
	check(not Meta.is_chapter_unlocked("ch02"), "未通关第一章时第二章锁定")
	check(not Meta.is_chapter_unlocked("ch03"), "未通关前第三章锁定")
	check(not Flow.can_start_chapter("ch02"), "锁定章节不可开始")
	check(not Flow.start_chapter("ch02", 99), "直接开始锁定章节被拒绝")
	check(not Meta.is_chapter_cleared("ch02"), "被拒绝的开战不会写入通关记录")

	Flow._record_chapter_clear({"victory": false, "chapter_id": "ch01"})
	check(not Meta.is_chapter_cleared("ch01"), "战败不记录章节通关")
	Flow._record_chapter_clear({"victory": true, "chapter_id": "ch01", "is_endless": true})
	check(not Meta.is_chapter_cleared("ch01"), "无尽模式不推进战役章节")
	check(not Meta.is_chapter_unlocked("ch02"), "无尽模式不解除第二章锁定")
	Flow._record_chapter_clear({"victory": true, "chapter_id": "ch01"})
	check(Meta.is_chapter_cleared("ch01"), "战役胜利记录第一章通关")
	check(Meta.is_chapter_unlocked("ch02"), "通关第一章后第二章开放")
	check(not Meta.is_chapter_unlocked("ch03"), "未通关第二章时第三章仍锁定")
	check(Meta.next_chapter_after("ch01") == "ch02", "结算页给出已解锁的下一关")

	Flow._record_chapter_clear({"victory": true, "chapter_id": "ch02"})
	check(Meta.is_chapter_unlocked("ch03"), "通关第二章后第三章开放")
	check(Meta.next_chapter_after("ch03") == "", "最终章不再给出下一关")
	var bonus_before := Meta.growth_points
	Flow._record_chapter_clear({"victory": true, "chapter_id": "ch03"})
	check(Meta.growth_points == bonus_before + 30, "章节首通额外 +30 功勋")

	Meta.cheat_mode = true
	Meta.cleared_chapters.clear()
	check(Meta.is_chapter_unlocked("ch02") and Meta.is_chapter_unlocked("ch03"), "演武模式全章自由选择")
	check(Flow.can_start_chapter("ch03"), "演武模式可直接开始第三章")
	Meta.cheat_mode = false
	check(not Flow.can_start_chapter("ch03"), "关闭演武模式后恢复顺序解锁")
	check(not Flow.can_start_chapter("ch99"), "未知章节不可开始")

	Meta.cleared_chapters = old_cleared
	Meta.cheat_mode = old_cheat
	Meta.qa_mode = old_qa
	Meta.growth_points = old_growth
	Meta.total_growth = old_total_growth


func _test_tutorial_chapter() -> void:
	var tutorial: Dictionary = Content.chapter("ch01")
	check(bool(tutorial.get("tutorial", false)), "ch01 是教程关")
	check(not tutorial.has("scripted_defeat_at"), "教程关已移除强制剧情杀")
	check(bool(tutorial.get("boss_kill_no_end", false)), "ch01 击退 Boss 不提前结束")
	check(float(tutorial.get("battle_seconds", 0.0)) >= 150.0, "ch01 撤离倒计时足够短时体验")
	check((tutorial.get("tutorial_techs", []) as Array).size() >= 8, "教程关临时开放基础科技")
	var old_tech: Array[String] = Meta.unlocked_tech.duplicate()
	Meta.unlocked_tech.clear()
	Run.start(tutorial, 4242)
	Flow.apply_run_bonuses(tutorial)
	check(Run.weapon_modifier("sword", "damage") > 0.0, "教程科技临时生效")
	check(Run.prep_card_limit >= 3, "教程关按章节配置给出备战卡次数")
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
	var tiers: Dictionary = Content.balance.get("tiers", {})
	check(
		absf(float(tiers.get("militia", {}).get("visual_scale", 0.0)) - 0.965) < 0.001
		and absf(float(tiers.get("elite", {}).get("visual_scale", 0.0)) - 1.035) < 0.001,
		"兵种档次按固定 10% 体型阶梯"
	)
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


func _test_colorblind_colors() -> void:
	var unit := CombatUnit.new()
	unit.team = CombatUnit.Team.ALLY
	Meta.colorblind_mode = false
	var normal_ally := unit.faction_color()
	unit.team = CombatUnit.Team.ENEMY
	var normal_enemy := unit.faction_color()
	Meta.colorblind_mode = true
	unit.team = CombatUnit.Team.ALLY
	var cb_ally := unit.faction_color()
	unit.team = CombatUnit.Team.ENEMY
	var cb_enemy := unit.faction_color()
	check(normal_ally != cb_ally, "色盲模式改变我方阵营色")
	check(normal_enemy != cb_enemy, "色盲模式改变敌方阵营色")
	check(cb_enemy.r > cb_enemy.b, "色盲模式敌方用暖橙而不是红色")
	check(cb_ally.b > cb_ally.r, "色盲模式我方用蓝色")
	Meta.colorblind_mode = false
	unit.free()


func _test_keybinds_and_ui_scale() -> void:
	var saved_keys := Meta.keybinds.duplicate()
	Meta.keybinds["skill"] = KEY_Q
	InputAdapter.reload_bindings()
	var has_q := false
	for event: InputEvent in InputMap.action_get_events("skill"):
		if event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_Q:
			has_q = true
	check(has_q, "键位重绑后技能键生效")
	Meta.keybinds = saved_keys
	InputAdapter.reload_bindings()
	var has_e := false
	for event: InputEvent in InputMap.action_get_events("skill"):
		if event is InputEventKey and (event as InputEventKey).physical_keycode == KEY_E:
			has_e = true
	check(has_e, "恢复默认后技能键回到 E")
	Meta.ui_scale = 1.15
	Meta.save_meta()
	check(is_equal_approx(Meta.ui_scale, 1.15), "界面缩放可保存")
	Meta.ui_scale = 1.0
	Meta.save_meta()


func _test_sol_delivery_assets() -> void:
	var paths: Array[String] = [
		"res://assets/glb/vfx/vfx_boss_break.glb",
		"res://assets/glb/vfx/vfx_last_stand.glb",
		"res://assets/glb/vfx/vfx_skyfire.glb",
		"res://assets/glb/vfx/vfx_soul_tide.glb",
		"res://assets/glb/vfx/vfx_rolling_logs.glb",
		"res://assets/glb/vfx/vfx_fire_barrel.glb",
		"res://assets/glb/vfx/vfx_bounce_hit.glb",
		"res://assets/glb/vfx/vfx_five_thunder.glb",
		"res://assets/glb/vfx/vfx_miaodao_slash.glb",
		"res://assets/glb/vfx/vfx_dash_afterimage.glb",
		"res://assets/glb/vfx/vfx_hit_spark.glb",
		"res://assets/glb/vfx/vfx_boss_poison.glb",
		"res://assets/glb/vfx/vfx_boss_cannon.glb",
		"res://assets/glb/vfx/vfx_boss_slam.glb",
		"res://assets/glb/vfx/vfx_shield_block.glb",
		"res://assets/glb/enemies/enemy_ram.glb",
		"res://assets/glb/enemies/enemy_ram_lod1.glb",
		"res://assets/glb/bosses/boss_liu_xiang.glb",
		"res://assets/glb/bosses/boss_liu_xiang_lod1.glb",
		"res://assets/glb/bosses/boss_he_zhaolong.glb",
		"res://assets/glb/bosses/boss_he_zhaolong_lod1.glb",
		"res://assets/glb/bosses/boss_brute_tieniu.glb",
		"res://assets/glb/bosses/boss_brute_tieniu_lod1.glb",
		"res://assets/glb/units/hero_with_miaodao.glb",
		"res://assets/glb/units/hero_with_miaodao_lod1.glb",
		"res://assets/glb/units/hero.glb",
		"res://assets/glb/units/hero_lod1.glb",
	]
	for path: String in paths:
		check(ResourceLoader.exists(path), "Sol 资产已接入: " + path)
	var ram_packed := load("res://assets/glb/enemies/enemy_ram.glb") as PackedScene
	check(ram_packed != null, "新攻城锤场景可加载")
	if ram_packed != null:
		var ram_node := ram_packed.instantiate()
		var ram_player := ram_node.find_child("AnimationPlayer", true, false) as AnimationPlayer
		check(ram_player != null and ram_player.has_animation("attack"), "新攻城锤含 attack 动作")
		ram_node.queue_free()
	var block_packed := load("res://assets/glb/vfx/vfx_shield_block.glb") as PackedScene
	check(block_packed != null, "盾刀格挡 VFX 场景可加载")
	if block_packed != null:
		var block_node := block_packed.instantiate()
		block_node.queue_free()
	for path: String in [
		"res://assets/ui/skin/panel_heavy.png",
		"res://assets/ui/skin/card_common.png",
		"res://assets/ui/icons/cards/tower.png",
		"res://assets/ui/icons/units/spear.png",
		"res://assets/ui/icons/weapons/miaodao.png",
		"res://assets/ui/icons/buildings/farm.png",
	]:
		check(ResourceLoader.exists(path), "ART-012 界面资源已接入: " + path)


func _test_art013_assets() -> void:
	for path: String in [
		"res://assets/glb/fort/battlefield_ground_v2.glb",
		"res://assets/glb/fort/landing_shore.glb",
		"res://assets/glb/fort/palisade.glb",
		"res://assets/glb/fort/palisade_damaged.glb",
		"res://assets/glb/fort/camp_gate.glb",
		"res://assets/glb/fort/camp_gate_damaged.glb",
		"res://assets/glb/fort/straw_hut.glb",
		"res://assets/glb/fort/camp_fire.glb",
		"res://assets/glb/props/wokou_ship.glb",
		"res://assets/glb/props/stump_a.glb",
		"res://assets/glb/props/cart_broken.glb",
		"res://assets/glb/props/rock_cluster.glb",
		"res://assets/glb/props/grass_tuft.glb",
		"res://assets/glb/props/banner_fallen.glb",
		"res://assets/glb/props/spike_barrier.glb",
		"res://assets/glb/props/tree_c.glb",
	]:
		check(ResourceLoader.exists(path), "ART-013 模型已接入: " + path)
	for chapter_id: String in ["ch01", "ch02", "ch03"]:
		check(ResourceLoader.exists("res://assets/ui/chapters/%s.png" % chapter_id), "ART-013 章节横幅已接入: " + chapter_id)
		check(ResourceLoader.exists("res://assets/ui/chapters/%s_wide.png" % chapter_id), "ART-013 宽幅章节图已接入: " + chapter_id)
	for art_id: String in ["victory", "defeat", "ch01_sacrifice"]:
		check(ResourceLoader.exists("res://assets/ui/results/%s.png" % art_id), "ART-013 结算插画已接入: " + art_id)
	for cutscene_id: String in ["ch02_01", "ch02_02", "ch03_01", "ch03_02"]:
		check(ResourceLoader.exists("res://assets/ui/cutscene/%s.png" % cutscene_id), "ART-013 过场插画已接入: " + cutscene_id)
	for boss_id: String in ["warlord_feng", "strategist_liu", "brute_tieniu", "liu_xiang", "he_zhaolong"]:
		check(ResourceLoader.exists("res://assets/ui/portraits/bosses/%s.png" % boss_id), "ART-013 敌将头像已接入: " + boss_id)
	for tower_id: String in ["attack_spear", "attack_bow", "attack_cannon", "attack_firelance"]:
		check(ResourceLoader.exists("res://assets/ui/icons/towers/%s.png" % tower_id), "ART-013 塔图标已接入: " + tower_id)
	var codex_art := 0
	for entry: Variant in Content.list_of("codex"):
		if entry is Dictionary:
			var path := "res://assets/ui/codex/%s.png" % String(entry.get("id", ""))
			check(ResourceLoader.exists(path), "ART-013 永昌志配图已接入: " + path)
			codex_art += 1
	check(codex_art >= 24, "永昌志 24 条均有配图")
	for path: String in ["res://assets/icon.png", "res://assets/icon_256.png", "res://assets/icon_128.png", "res://assets/icon_64.png", "res://assets/icon_32.png"]:
		check(ResourceLoader.exists(path), "ART-013 游戏图标已接入: " + path)
	for path: String in ["res://docs/press/cover_1920x1080.png", "res://docs/press/cover_square_1080.png", "res://docs/press/banner_1200x400.png"]:
		check(ResourceLoader.exists(path), "ART-013 宣传图已接入: " + path)


func _test_art014_assets() -> void:
	for path: String in [
		"res://assets/glb/units/hero_with_miaodao.glb",
		"res://assets/glb/units/hero_with_miaodao_lod1.glb",
		"res://assets/glb/vfx/vfx_enemy_telegraph_melee.glb",
		"res://assets/glb/vfx/vfx_enemy_telegraph_ranged.glb",
	]:
		check(ResourceLoader.exists(path), "ART-014 资产已接入: " + path)
	var packed: Resource = load("res://assets/glb/units/hero_with_miaodao.glb")
	if packed is PackedScene:
		var model := (packed as PackedScene).instantiate()
		var tallest_z := 0.0
		for node: Node in model.find_children("*", "MeshInstance3D", true, false):
			tallest_z = maxf(tallest_z, (node as MeshInstance3D).get_aabb().size.z)
		check(tallest_z <= 1.80, "苗刀包围盒不再是骑枪长度（z=%.2f）" % tallest_z)
		model.free()
	else:
		check(false, "苗刀模型可实例化")


func _test_spear_combo_animations() -> void:
	var model := VoxelModel.new()
	check(model.setup("res://assets/glb/units/hero_with_spear.glb", "res://assets/glb/units/hero_with_spear_lod1.glb"), "长枪模型可加载")
	check(
		model.has_animation("attack_1") and model.has_animation("attack_2") and model.has_animation("attack_3"),
		"长枪自带三段攻击动作"
	)
	check(model.has_animation("skill"), "长枪自带破阵突刺技能动作")
	model.free()


func _test_sol_ground_skills_assets() -> void:
	var ground_tiles: Array[String] = [
		"grass_a", "grass_b", "grass_c",
		"road_a", "road_b", "road_c",
		"shoulder_a", "shoulder_b", "shoulder_c",
	]
	for tile: String in ground_tiles:
		for suffix: String in ["", "_lod1"]:
			var path := "res://assets/glb/fort/ground/ground_%s%s.glb" % [tile, suffix]
			check(ResourceLoader.exists(path), "SOL-GS-01 地面模块已接入: " + path)
	var layout_path := "res://content/ground_layout.json"
	check(FileAccess.file_exists(layout_path), "SOL-GS-01 摆位表已接入")
	if FileAccess.file_exists(layout_path):
		var layout: Variant = JSON.parse_string(FileAccess.get_file_as_string(layout_path))
		check(layout is Array and (layout as Array).size() == 110, "SOL-GS-01 摆位表含 110 格")
	for weapon: String in ["sword", "spear", "bow", "firelance", "miaodao"]:
		for suffix: String in ["", "_64"]:
			var icon := "res://assets/ui/icons/skills/skill_%s%s.png" % [weapon, suffix]
			check(ResourceLoader.exists(icon), "SOL-GS-02 技能图标已接入: " + icon)
	for vfx: String in ["whirlwind", "arrow_rain", "thunder_crash", "five_thunder", "spear_dash"]:
		for suffix: String in ["", "_lod1"]:
			var path := "res://assets/glb/vfx/vfx_skill_%s%s.glb" % [vfx, suffix]
			check(ResourceLoader.exists(path), "SOL-GS-03 技能特效已接入: " + path)
	for unit: String in ["hero_with_bow", "hero_with_firelance", "hero_with_spear"]:
		for suffix: String in ["", "_lod1"]:
			var path := "res://assets/glb/units/%s%s.glb" % [unit, suffix]
			check(ResourceLoader.exists(path), "SOL-GS-04/07/09 英雄模型已接入: " + path)
	var bow := VoxelModel.new()
	if bow.setup("res://assets/glb/units/hero_with_bow.glb", "res://assets/glb/units/hero_with_bow_lod1.glb"):
		check(
			bow.has_animation("draw") and bow.has_animation("draw_hold") and bow.has_animation("release"),
			"SOL-GS-04 弓具备拉弦/满弓/松弦动作"
		)
		check(bow.has_animation("skill"), "SOL-GS-04 弓自带箭雨技能动作")
	bow.free()
	var boss_clips := {
		"boss_warlord_feng": ["charge_windup", "charge_run", "poison_cast", "summon"],
		"boss_strategist_liu": ["volley_windup", "volley_release", "summon"],
		"boss_brute_tieniu": ["charge_windup", "charge_run", "slam_windup", "slam_impact"],
		"boss_liu_xiang": ["charge_windup", "charge_run", "cannon_windup", "cannon_fire", "summon"],
		"boss_he_zhaolong": ["charge_windup", "charge_run", "slam_windup", "slam_impact"],
	}
	for boss: String in boss_clips.keys():
		var path := "res://assets/glb/bosses/%s.glb" % boss
		var packed := load(path) as PackedScene
		check(packed != null, "SOL-GS-05 Boss 模型可加载: " + path)
		if packed == null:
			continue
		var node := packed.instantiate()
		var player := node.find_child("AnimationPlayer", true, false) as AnimationPlayer
		check(player != null and player.has_animation("attack"), "SOL-GS-05 Boss 保留 attack: " + boss)
		check(player != null and player.has_animation("skill_a") and player.has_animation("skill_b"), "SOL-GS-05 Boss 保留 skill_a/skill_b: " + boss)
		for clip: String in boss_clips[boss]:
			check(player != null and player.has_animation(clip), "SOL-GS-05 Boss %s 具备 %s 动作" % [boss, clip])
		node.queue_free()


func _test_prep_combat_cards() -> void:
	var all_combat: Array = Content.upgrades_for_phase("combat")
	var cards: Array = Content.prep_combat_cards("bow", true)
	check(cards.size() > 7, "宗祠议事接入全部符合条件的战斗卡")
	var has_generic := false
	var has_bow := false
	var has_tower := false
	var has_keystone := false
	var has_locked := false
	var starter_ids := ["ctl_trip", "frm_rise", "ars_range", "val_harvest", "bas_solid", "blast_martyr", "hunt_mark"]
	for entry: Variant in cards:
		if not (entry is Dictionary):
			continue
		var card: Dictionary = entry
		var id := String(card.get("id", ""))
		if id in starter_ids:
			has_generic = true
		if String(card.get("requires_weapon", "")) == "bow":
			has_bow = true
		if card.has("requires_tower"):
			has_tower = true
		if bool(card.get("keystone", false)):
			has_keystone = true
		if card.has("requires_card"):
			has_locked = true
	check(has_generic, "宗祠仍包含七流派基础卡")
	check(has_bow, "宗祠会出当前武器专属卡")
	check(not has_tower, "未建对应塔时不出塔专属卡")
	check(not has_keystone, "流派层数不足时不出核心卡")
	check(not has_locked, "前置卡未持有时不提前出进化卡")
	check(cards.size() < all_combat.size(), "宗祠仍排除未满足条件的战斗卡")
	var unlocked: Array = Content.prep_combat_cards("bow", true, {"taken_ids": ["bow_pierce_1"]})
	check(unlocked.any(func(entry: Variant) -> bool: return entry is Dictionary and String(entry.get("id", "")) == "bow_pierce_2"), "前置卡持有后宗祠可出进化卡")
	var tower_pool: Array = Content.prep_combat_cards("bow", true, {"built_towers": ["bow_tower"]})
	check(tower_pool.any(func(entry: Variant) -> bool: return entry is Dictionary and String(entry.get("id", "")) == "tower_pierce_1"), "建塔后宗祠可出塔专属卡")
	check(
		Run.rng_tag("upgrade_0_0_0").seed != Run.rng_tag("upgrade_0_0_1").seed,
		"连续开卡使用不同随机序列"
	)


func _test_card_v2_system() -> void:
	check(Content.upgrade("hunt_mark").get("tags", []).has("hunt"), "新卡带斩将流派标签")
	check(Content.upgrade("blast_hero").get("tags", []).has("blast"), "新卡带爆破流派标签")
	check(Content.upgrade("hunt_key").has("requires_tags"), "斩将核心卡有流派门槛")
	check(Content.upgrade("eco_farm").is_empty(), "纯数值经济卡已移出卡池")
	check(Content.upgrade("combat_haste").is_empty(), "纯数值攻速卡已移出卡池")
	check(Content.upgrade("sword_guard").is_empty(), "纯数值减伤卡已移出卡池")
	var old_taken: Array = Run.taken_upgrades.duplicate(true)
	var old_bonds: Dictionary = Run.bond_levels.duplicate(true)
	var old_mods: Dictionary = Run.modifiers.duplicate(true)
	Run.taken_upgrades.clear()
	Run.bond_levels.clear()
	Run.modifiers.clear()
	Run.taken_upgrades.append({"id": "hunt_mark"})
	Run.taken_upgrades.append({"id": "hunt_rally"})
	var counts := Run.card_tag_counts()
	check(int(counts.get("hunt", 0)) == 2, "流派标签按不同卡计数")
	Run.refresh_bonds()
	check(Run.bond_level("hunt") == 2, "两张斩将触发 2 级羁绊")
	almost(Run.modifier("damage_vs_elite"), 0.20, "斩将 2 级提供对精锐加成", 0.001)
	Run.taken_upgrades.append({"id": "hunt_spoils"})
	Run.refresh_bonds()
	check(Run.bond_level("hunt") == 3, "三张斩将升到 3 级羁绊")
	almost(Run.modifier("boss_max_hp_reduction"), 0.20, "斩将 3 级降低敌将生命", 0.001)
	Run.taken_upgrades.clear()
	Run.bond_levels.clear()
	Run.modifiers = old_mods
	Run.taken_upgrades = old_taken
	Run.bond_levels = old_bonds


func _test_time_of_day() -> void:
	Run.start(Content.chapter("ch01"), 7777)
	var first := Run.time_of_day
	check(first in ["day", "dusk", "night"], "单局时段为白天/黄昏/夜晚")
	Run.start(Content.chapter("ch01"), 7777)
	check(Run.time_of_day == first, "同一随机种子时段可复现")
	for time_id: String in ["day", "dusk", "night"]:
		var preset: Dictionary = LightingPreset.for_time(time_id)
		check(not preset.is_empty() and preset.has("sun_energy"), "光照预设完整: " + time_id)


func _test_short_session_polish() -> void:
	var ch01 := Content.chapter("ch01")
	check(float(ch01.get("battle_seconds", 0.0)) == 180.0, "ch01 撤离倒计时 180 秒")
	check(bool(ch01.get("boss_kill_no_end", false)), "ch01 击退 Boss 不提前结束")
	check(int(ch01.get("opening_card_batch", 0)) == 3, "ch01 开局 3 次三选一")
	check(int(ch01.get("mid_card_batch", 0)) == 2, "ch01 半程 2 次三选一")
	check(int(ch01.get("enemy_alive_cap", 0)) == 80, "ch01 同屏敌军上限 80（教学关最轻）")
	check(is_equal_approx(float(ch01.get("wall_hp", 0.0)), 12000.0), "ch01 城墙耐久 12000")
	check(is_equal_approx(float(ch01.get("wall_damage_reduction", 0.0)), 0.10), "ch01 城墙减伤 10%")
	for chapter_id: String in ["ch02", "ch03"]:
		var other := Content.chapter(chapter_id)
		check(int(other.get("opening_card_batch", 0)) == 1, "%s 开局 1 次三选一" % chapter_id)
		check(int(other.get("mid_card_batch", 0)) == 1, "%s 半程 1 次三选一" % chapter_id)
	check(not ch01.has("scripted_defeat_at"), "ch01 取消强制败北")

	Run.start(ch01, 4242)
	Economy.setup(ch01, 0.0, 0.0)
	Economy.levels["farm"] = 1
	Economy.stock = {"food": 0.0, "materials": 0.0, "gold": 0.0}
	Economy.reserves = {"food": 1000.0, "materials": 1000.0, "gold": 1000.0}
	var first := Economy.collect_industry("farm")
	var first_gain := float(first.get("gained", 0.0))
	check(first_gain > 0.0, "产业首次收取成功")
	Economy.levels["farm"] = 2
	var pending := Economy.pending_collection_amount("farm")
	check(pending > 0.0, "升级后可补收差额")
	var second := Economy.collect_industry("farm")
	check(float(second.get("gained", 0.0)) > 0.0, "补收差额成功")
	check(Economy.pending_collection_amount("farm") <= 0.0, "补收后差额归零")

	Run.start(ch01, 4242)
	Economy.setup(ch01, 0.0, 0.0)
	Run.event_queue = ["wind"]
	Economy.season_mult["farm"] = 1.0
	Economy.apply_auto_event()
	check(Economy.season_mult["farm"] < 1.0, "天灾自动减产生效")
	check(Run.event_queue.is_empty(), "天灾不再排队弹窗")
	check(Economy.active_event_text != "", "天灾减产徽标文案存在")

	Run.start(ch01, 4242)
	check(not Run.weapon_picked, "新局武器选择未完成")


func _test_save_migration() -> void:
	Meta.qa_mode = false
	var temp_path := "user://qa_save_migration.json"
	Meta.save_path_override = temp_path
	for suffix: String in ["", ".bak", ".tmp"]:
		if FileAccess.file_exists(temp_path + suffix):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(temp_path + suffix))
	var legacy := {
		"version": 1,
		"growth_points": 7,
		"battles_played": 4,
		"victories": 9,
		"quality": "ultra",
		"resolution": "800x600",
		"carry_stock": {"food": -5, "materials": "12"},
		"city_progress": {
			"levels": {"farm": 0},
			"wall_material": "glass",
			"tower_attacks": ["stone_tower", "bow_tower"],
			"tower_defenses": ["wood", "lava"],
		},
		"unlocked_tech": ["eco_farm", "eco_farm", ""],
		"cleared_chapters": ["ch01", "ch01", "bogus"],
	}
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	file.store_string(JSON.stringify(legacy))
	file.close()
	Meta.load_meta()
	check(Meta.growth_points == 7, "旧存档保留发展点数")
	check(Meta.victories == 4, "旧存档胜场不超过总场次")
	check(Platform.QUALITY_TIERS.has(Meta.quality), "非法画质档回退到自动检测档")
	check(Meta.resolution == "1600x900", "非法分辨率回退默认值")
	check(Meta.RESOLUTION_MODES.has("1366x768"), "分辨率选项覆盖 1366x768 老笔记本")
	check(int(Meta.carry_stock.get("food", -1)) == 0, "旧存档负补给归零")
	check(int(Meta.carry_stock.get("materials", -1)) == 12, "旧存档字符串补给转整数")
	check(int(Meta.city_progress["levels"].get("farm", 0)) == 1, "旧存档建筑等级至少为 1")
	check(String(Meta.city_progress["wall_material"]) == "earth", "非法城墙材质回退土墙")
	check(String(Meta.city_progress["tower_attacks"][0]) == "spear_tower", "旧塔型 stone_tower 迁移为弓箭塔")
	check(Meta.city_progress["tower_attacks"].size() == 4, "塔位数组补齐为 4")
	check(String(Meta.city_progress["tower_defenses"][1]) == "earth", "非法塔防材质回退土")
	check(Meta.unlocked_tech == ["eco_farm"], "科技去重并去掉空项")
	check(Meta.cleared_chapters == ["ch01"], "章节通关记录去重并过滤未知章节")
	Meta.save_meta()
	var saved: Variant = JSON.parse_string(FileAccess.get_file_as_string(temp_path))
	check(saved is Dictionary and int(saved.get("version", 0)) == 2, "迁移后的存档写入当前版本")
	check(saved.is_empty() == false and bool(saved.get("colorblind_mode", true)) == false, "新存档字段带默认色盲模式")
	check(saved.is_empty() == false and (saved.get("cleared_chapters", []) as Array) == ["ch01"], "新存档写入章节通关记录")
	Meta.load_meta()
	check(int(Meta.city_progress["levels"].get("farm", 0)) == 1, "迁移后的存档可再次读取")
	check(Meta.is_chapter_cleared("ch01"), "重新读取后保留章节通关记录")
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
