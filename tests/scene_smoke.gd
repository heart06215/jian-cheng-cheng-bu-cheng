extends Node
## 场景级冒烟测试：实例化准备界面、决战场与结算界面，检查关键交互不报错。
## godot --headless --path . res://tests/scene_smoke.tscn

var passed: int = 0
var failed: int = 0


func _ready() -> void:
	Engine.time_scale = 1.0
	Meta.qa_mode = true
	Run.start(Content.chapter("ch01"), 4242)
	Economy.setup(Run.chapter, 0.0, 0.0)
	Economy.stock = {"food": 9000.0, "materials": 9000.0, "gold": 9000.0}
	await _test_prep()
	await _test_battle()
	await _test_results()
	await _test_tech_scene()
	await _test_settings_panel()
	await _test_weather()
	AudioManager.shutdown()
	CombatUnit.clear_material_cache()
	print("场景冒烟：%d 通过，%d 失败" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)


func check(condition: bool, message: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		print("  [失败] " + message)


func _test_prep() -> void:
	var prep: Control = load("res://scenes/prep/preparation.tscn").instantiate()
	add_child(prep)
	await get_tree().process_frame
	await get_tree().process_frame
	check(prep.industry_rows.size() == 4, "产业行构建完成")
	check(prep.recruit_rows.size() == 4, "招募行构建完成")
	check(prep.tower_labels.size() == 4, "塔位行构建完成")
	check(Run.can_change_route("spear"), "未招兵时路线可改")
	check(Run.set_route("spear", "horde"), "空编队可设置路线")
	var food_before := Economy.amount("food")
	prep._recruit("spear", 5)
	check(Run.count_of("spear") == 5, "招募 5 名长枪兵")
	check(Economy.amount("food") < food_before, "招募扣除食物")
	check(not Run.set_route("spear", "elite"), "已有兵力后路线锁定")
	var space := Run.capacity() - Run.total_units()
	prep._recruit("spear", space + 1)
	check(Run.total_units() <= Run.capacity(), "招募不会超过兵力上限")
	# +5 可用性必须按 5 人总价与 5 个空位判断
	var one_cost := Run.total_cost_for("spear", Run.route_of("spear"), 1)
	var food_one := int(one_cost.get("food", 0))
	Economy.stock["food"] = float(food_one)
	prep._recruit("spear", 0)
	prep._refresh()
	check(not prep.recruit_rows["spear"]["add1"].disabled, "恰好够 1 人时 +1 可用")
	check(prep.recruit_rows["spear"]["add5"].disabled, "只够 1 人时 +5 不可用")
	Economy.stock["food"] = 9000.0
	prep._set_weapon("bow")
	check(Run.hero_weapon == "bow", "主武器可选")
	prep._set_tower(1, "cannon_tower")
	check(Run.tower_slots[1] == "cannon_tower", "战前塔型可更换")
	var reserve_before := Economy.reserve_amount("food")
	prep._apply_prep_card({"effects": {"reserve_bonus": 0.1}})
	check(Economy.reserve_amount("food") > reserve_before, "军屯积谷增加储量")
	prep._open_prep_cards()
	check(prep.modal_open, "整军议事打开三选一")
	prep.queue_free()
	await get_tree().process_frame


func _test_battle() -> void:
	Run.tower_slots[0] = "bow_tower"
	Run.regen_unlocked = true
	var battle: Node3D = load("res://scenes/battle/battle.tscn").instantiate()
	add_child(battle)
	await get_tree().process_frame
	check(battle.towers.size() == 4, "决战场生成 4 个塔位")
	check(battle.hero_unit != null, "英雄实例存在")
	check(battle.defense.max_hp > 0.0, "共享城防已初始化")
	check(battle.defense.regen_per_sec > 0.0, "科技解锁后城墙被动回血生效")
	Run.regen_unlocked = false
	check(battle.hud != null, "HUD 构建完成")
	check(battle.far_horde != null and battle.far_horde.count == 320, "远景视觉人群已生成")
	check(battle.fort.wall_segments.size() > 0, "城墙段已加载")
	check(battle.fort.gate_door != null, "城门门扇已生成")
	battle.fort.set_damage_ratio(0.1)
	var hidden := 0
	for flag: bool in battle.fort.segment_hidden:
		if flag:
			hidden += 1
	check(hidden > 0, "低城防时出现墙体缺口与瓦砾")
	check(not Content.chapter_narrative("ch01").is_empty(), "章节纪事文案存在")
	check(not battle.allies.is_empty(), "友军已出城部署")
	var model_ally: AllyUnit = battle.allies[0] as AllyUnit
	check(model_ally.model_instance != null, "友军使用体素模型")
	if model_ally.model_instance != null and model_ally.model_instance.animation_player != null:
		check(model_ally.model_instance.animation_player.current_animation != "", "模型动画已开始播放")
		GameClock.set_strategy(true)
		await get_tree().process_frame
		check(absf(model_ally.model_instance.animation_player.speed_scale - 0.25) < 0.001, "战略模式动画速度 0.25")
		GameClock.set_strategy(false)
	var melee_z := -100.0
	var ranged_z := -100.0
	for ally: CombatUnit in battle.allies:
		if ally.is_ranged:
			ranged_z = maxf(ranged_z, ally.anchor.z)
		else:
			melee_z = maxf(melee_z, ally.anchor.z)
	check(melee_z > ranged_z, "近战在前、远程在后的自动阵型")

	battle.defense.apply_damage(600.0)
	var hp_before: float = battle.defense.hp
	check(battle.defense.repair(), "战中可即时修复")
	check(battle.defense.hp > hp_before, "修复恢复共享耐久")

	var converted: bool = battle.request_tower_conversion(0, "cannon_tower")
	check(converted, "战中塔型改造请求成功")
	check(battle.towers[0].is_constructing(), "改造进入施工状态")

	var ally_before: float = battle.allies[0].attack_damage if not battle.allies.is_empty() else 0.0
	battle.apply_upgrade({"effects": {"ally_damage": 0.25}})
	if not battle.allies.is_empty():
		check(battle.allies[0].attack_damage > ally_before, "友军伤害强化对现存友军生效")
		var base_hp: float = battle.allies[0].base_hp
		battle.apply_upgrade({"effects": {"ally_hp": 0.2}})
		check(absf(battle.allies[0].max_hp - base_hp * 1.2) < 0.01, "友军生命强化只乘一次（不重复叠乘）")
		battle.apply_upgrade({"effects": {"ally_hp": 0.2}})
		check(absf(battle.allies[0].max_hp - base_hp * 1.4) < 0.01, "追加同卡只增加声明效果")

	# 辅助流派与跨流派副技能
	battle.apply_upgrade({"id": "support_banner", "support": "banner", "effects": {}})
	battle.apply_upgrade({"id": "support_heal", "support": "heal", "effects": {}})
	battle.apply_upgrade({"id": "support_firepot", "support": "firepot", "effects": {}})
	check(Run.support_abilities.has("banner"), "战旗光环已解锁")
	check(Run.support_abilities.has("heal"), "治疗光环已解锁")
	check(battle.hero_unit.has_secondary(), "跨流派副技能已解锁")
	battle.hero_unit.secondary_cd = 0.0
	battle.hero_unit.try_secondary()
	check(battle.hero_unit.secondary_cd > 0.0, "副技能释放后进入冷却")

	# MECH-04：强化阈值消费 + 暂停守卫
	battle.kills_per_upgrade = 18
	battle.kills_since_offer = 20
	battle._offer_upgrade()
	check(GameClock.is_modal_paused(), "强化弹窗暂停全局")
	var food_paused := Economy.amount("food")
	battle.defense.apply_damage(200.0)
	check(not battle.try_repair_wall(), "暂停时拒绝修复")
	check(absf(Economy.amount("food") - food_paused) < 0.001, "暂停时修复不扣资源")
	battle._on_upgrade_picked({})
	check(battle.kills_since_offer == 2, "强化触发后消费阈值并保留余数")
	check(not GameClock.is_modal_paused(), "选择后恢复时间")

	# 同帧裁决：城防归零优先于斩将
	battle._wall_broken_end = true
	battle._boss_killed_end = true
	check(battle._end_decision() == "wall", "同帧城防归零优先于斩将")

	battle.spawn_enemy_at("grunt", Vector3(0, 0, 12), 0.0)
	await get_tree().process_frame
	check(not battle.enemies.is_empty(), "敌人可生成")

	GameClock.set_strategy(true)
	await get_tree().process_frame
	check(battle.hero_unit.auto_mode, "战略模式启用英雄自动接管")
	GameClock.set_strategy(false)
	check(not battle.hero_unit.auto_mode, "返回英雄模式交还手动控制")

	# 战况信息面板：打开即暂停，关闭恢复
	battle.hud.open_info()
	await get_tree().process_frame
	check(GameClock.is_modal_paused(), "战况面板打开时暂停")
	check(battle.hud.is_info_open(), "战况面板可打开")
	battle.hud.close_info()
	await get_tree().process_frame
	check(not GameClock.is_modal_paused(), "关闭战况面板后恢复")
	check(not battle.hud.is_info_open(), "战况面板可关闭")

	battle.queue_free()
	await get_tree().process_frame
	GameClock.stop()


func _test_weather() -> void:
	var saved := Run.snapshot()
	Run.start(Content.chapter("ch02"), 4242)
	Economy.setup(Run.chapter, 0.0, 0.0)
	Run.roster["spear"] = {"count": 2, "route": "horde"}
	var battle: Node3D = load("res://scenes/battle/battle.tscn").instantiate()
	add_child(battle)
	await get_tree().process_frame
	var rain_found := false
	for node: Node in battle.find_children("*", "CPUParticles3D", true, false):
		rain_found = true
	check(rain_found, "雨天章节生成降雨粒子")
	battle.queue_free()
	await get_tree().process_frame
	Run.start(Content.chapter("ch01"), 4242)
	Economy.setup(Run.chapter, 0.0, 0.0)


func _test_settings_panel() -> void:
	var host := Control.new()
	add_child(host)
	var panel := SettingsPanel.open(host)
	await get_tree().process_frame
	check(panel.get_child_count() > 0, "设置面板构建完成")
	host.queue_free()
	await get_tree().process_frame


func _test_tech_scene() -> void:
	Meta.qa_mode = true
	Meta.growth_points = 20
	var scene: Control = load("res://scenes/menus/tech_tree.tscn").instantiate()
	add_child(scene)
	await get_tree().process_frame
	check(scene.get_child_count() > 0, "科技树界面构建完成")
	Meta.growth_points = 0
	scene.queue_free()
	await get_tree().process_frame


func _test_results() -> void:
	Flow.results = {
		"victory": true,
		"reason": "测试结算",
		"kills": 120,
		"wall_hp": 3000.0,
		"wall_max_hp": 4200.0,
		"wall_ratio": 0.714,
		"base_score": 0.49,
		"growth_points": 45,
		"elapsed": 180.0,
		"boss_name": "测试主将",
	}
	var results: Control = load("res://scenes/menus/results.tscn").instantiate()
	add_child(results)
	await get_tree().process_frame
	check(results.get_child_count() > 0, "结算界面构建完成")
	results.queue_free()
	await get_tree().process_frame
