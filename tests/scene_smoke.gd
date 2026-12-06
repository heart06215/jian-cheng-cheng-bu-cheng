extends Node
## 场景级冒烟测试：实例化准备界面、决战场与结算界面，检查关键交互不报错。
## godot --headless --path . res://tests/scene_smoke.tscn

var passed: int = 0
var failed: int = 0


func _ready() -> void:
	Engine.time_scale = 1.0
	Meta.qa_mode = true
	Meta.cheat_mode = false
	Run.start(Content.chapter("ch01"), 4242)
	Economy.setup(Run.chapter, 0.0, 0.0)
	Economy.stock = {"food": 9000.0, "materials": 9000.0, "gold": 9000.0}
	await _test_prep()
	await _test_battle()
	await _test_results()
	await _test_chapter_select_locks()
	await _test_tech_scene()
	await _test_settings_panel()
	await _test_weather()
	await _test_city_prep()
	await _test_endless_entry()
	await _test_mobile_controls()
	await _test_handheld_mode()
	await _test_tactics_vfx()
	AudioManager.stop_all()
	await get_tree().create_timer(0.2).timeout
	AudioManager.shutdown()
	CombatUnit.clear_material_cache()
	# 让音频服务器混完最后一帧再退出，避免误报资源泄漏。
	await get_tree().create_timer(0.15).timeout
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
	check(prep.industry_rows.size() == 3, "产业行构建完成")
	check(prep.recruit_rows.size() == 4, "招募行构建完成")
	check(prep.tower_labels.size() == 4, "塔位行构建完成")
	check(Run.can_change_route("spear"), "未招兵时路线可改")
	check(Run.set_route("spear", "horde"), "空编队可设置路线")
	var food_before := Economy.amount("food")
	prep._recruit("spear", 1)
	check(Run.count_of("spear") == 1, "招募 1 名长枪兵")
	check(Economy.amount("food") < food_before, "招募扣除食物")
	check(not Run.set_route("spear", "elite"), "已有兵力后路线锁定")
	check(prep.recruit_rows["spear"].has("add5"), "招募提供 +1 / 募 5 两种入口")
	prep._recruit("spear", 5)
	check(Run.count_of("spear") == 6, "募 5 一次增加 5 名")
	var space := Run.capacity() - Run.total_units()
	prep._recruit("spear", space + 1)
	check(Run.total_units() <= Run.capacity(), "招募不会超过兵力上限")
	Economy.stock["food"] = 9000.0
	prep._set_weapon("bow")
	check(Run.hero_weapon == "bow", "主武器可选")
	prep._set_tower(1, "spear_tower")
	prep._set_tower(1, "bow_tower")
	prep._set_tower(1, "cannon_tower")
	check(Run.tower_slots[1] == "cannon_tower", "战前塔型沿弓箭→弩箭→大炮升级")
	var reserve_before := Economy.reserve_amount("food")
	prep._apply_prep_card({"effects": {"reserve_bonus": 0.1}})
	check(Economy.reserve_amount("food") > reserve_before, "军屯积谷增加储量")
	prep._open_prep_cards()
	check(prep.modal_open, "整军议事打开三选一")
	prep.queue_free()
	await get_tree().process_frame


func _test_city_prep() -> void:
	Run.start(Content.chapter("ch01"), 4243)
	Economy.setup(Run.chapter, 0.0, 0.0)
	var prep: Node3D = load("res://scenes/prep/city_preparation.tscn").instantiate()
	add_child(prep)
	await get_tree().process_frame
	check(prep.get("fort") != null, "3D 城池备战场景可加载")
	prep.call("_focus_on", "tower_0")
	check(is_equal_approx(float(prep.get("cam_yaw_target")), 0.0), "点选塔位镜头转到正面")
	prep.call("_open_context", "farm")
	check(prep.get("context_panel") != null and is_equal_approx(float(prep.context_panel.anchor_top), 1.0), "产能建筑卷宗贴在页面下方")
	check(not bool(prep.call("_guide_states")[2]), "初始兵力不算完成招募教学")
	prep.call("_open_context", "barracks")
	await get_tree().process_frame
	var context_panel: Control = prep.get("context_panel")
	check(context_panel != null and not context_panel.find_children("*", "ScrollContainer", true, false).is_empty(), "兵营卷宗使用可滚动容器")
	if context_panel != null:
		check(context_panel.get_global_rect().end.y <= prep.get_viewport().get_visible_rect().size.y + 1.0, "兵营卷宗不超出屏幕底边")
	Economy.stock = {"food": 9000.0, "materials": 9000.0, "gold": 9000.0}
	var food_before := Economy.amount("food")
	var spear_cost: Dictionary = Run.unit_cost("spear")
	prep.call("_recruit", "spear", 5)
	check(Run.count_of("spear") == 5, "备战可招募 5 名长枪")
	check(not bool(prep.call("_guide_states")[2]), "招募不足 18 人时教学步骤不打勾")
	prep.call("_recruit", "spear", 13)
	check(Run.count_of("spear") == 18, "可继续补到教学要求的 18 名")
	check(bool(prep.call("_guide_states")[2]), "招募满 18 人后教学步骤打勾")
	var food_after_buy := Economy.amount("food")
	prep.call("_refund_recruit", "spear", 2)
	check(Run.count_of("spear") == 16, "撤回 2 名后剩余 16 名")
	check(not bool(prep.call("_guide_states")[2]), "回退到 16 人后取消招募教学勾选")
	check(absf(Economy.amount("food") - (food_after_buy + float(spear_cost.get("food", 0)) * 2.0)) < 0.01, "撤回按购买时单价返还食物")
	check(food_before > food_after_buy, "招募确实扣除了食物")
	var warnings: Array = prep.call("_start_warnings")
	check(warnings.size() > 0, "开战前会提示未收取/未招募的整备")
	prep.call("_build_tower", 0, "spear_tower")
	var preview: TowerSlot = prep.tower_visuals[0]
	check(preview.archer_model != null and preview.model.full_model.scene_file_path.contains("tower_archer_earth"), "备战土弓箭塔显示弓手和独立塔身")
	prep.call("_upgrade_tower_defense", 0)
	preview = prep.tower_visuals[0]
	check(preview.archer_model != null and preview.model.full_model.scene_file_path.contains("tower_archer_wood"), "升级木塔显示对应塔身和弓手")
	prep.call("_upgrade_tower_attack", 0)
	preview = prep.tower_visuals[0]
	check(preview.defense_material == "wood" and preview.archer_model == null and preview.model.full_model.scene_file_path.contains("tower_bow_wood"), "换弩箭塔保留木材质并更换塔顶")
	prep.call("_open_context", "wall")
	var current_hp := int(Run.wall_max_hp_for(Run.chapter))
	var wood_hp := int(Run.wall_max_hp_for(Run.chapter, "wood"))
	var preview_text := "城防 %d → %d" % [current_hp, wood_hp]
	var has_wall_preview := false
	for button: Button in prep.context_box.find_children("*", "Button", true, false):
		has_wall_preview = has_wall_preview or button.text.contains(preview_text)
	check(has_wall_preview and wood_hp > current_hp, "城墙按钮显示升级前后的实际城防")
	prep.call("_upgrade_wall")
	check(Run.wall_material == "wood" and int(Run.wall_max_hp_for(Run.chapter)) == wood_hp, "城墙升级后兑现预览耐久")
	Economy.collect_all()
	Economy.stock = {"food": 0.0, "materials": 0.0, "gold": 0.0}
	var peaceful: Array = prep.call("_start_warnings")
	check(peaceful.is_empty(), "无钱且产业收完后不再提示花钱建筑")
	prep.queue_free()
	await get_tree().process_frame


func _test_battle() -> void:
	Run.tower_slots[0] = "bow_tower"
	Run.tower_defenses[0] = "stone"
	Run.regen_unlocked = true
	var battle: Node3D = load("res://scenes/battle/battle.tscn").instantiate()
	add_child(battle)
	await get_tree().process_frame
	check(battle.towers.size() == 4, "决战场生成 4 个塔位")
	var crossbow: TowerSlot = battle.towers[0]
	check(crossbow.model.full_model.scene_file_path.contains("tower_bow_stone"), "决战弩箭塔加载石质模型")
	check(crossbow.loaded_bolt != null and crossbow.loaded_bolt.visible, "床弩待机时有清晰的装填箭")
	check(battle.hero_unit != null, "英雄实例存在")
	check(battle.defense.max_hp > 0.0, "共享城防已初始化")
	check(battle.defense.regen_per_sec > 0.0, "科技解锁后城墙被动回血生效")
	Run.regen_unlocked = false
	check(battle.hud != null, "HUD 构建完成")
	check(battle.UNIT_BAR_WIDTH <= 0.24, "单位血条已收窄到 0.24 m 以内")
	check(battle.UNIT_BAR_HEIGHT <= 0.03, "单位血条竖向高度已压成窄条")
	check(battle.hud.wall_bar.custom_minimum_size.y >= 20.0, "城墙血条高度已加强")
	check(battle.far_horde != null and battle.far_horde.count == 320, "远景视觉人群已生成")
	check(battle.far_horde.update_interval >= 0.24, "远景人群降低更新频率")
	for i in 60:
		battle.damage_number_budget = 12
		battle.spawn_damage_number(Vector3(0, 0, 0), 12.0, Color.WHITE)
	check(battle._damage_labels.size() <= 48, "伤害数字节点使用固定池")
	check(battle._damage_labels.size() < 60, "伤害数字不会无限新建节点")
	# ART-009/010/011 高难度 VFX 已接入：调用一次，确认 GLB 能加载。
	battle.vfx_budget = 20
	battle.spawn_boss_break(Vector3(0, 0, 4), 3.2)
	battle.spawn_last_stand(Vector3(0, 0, 4))
	battle.spawn_skyfire(Vector3(0, 0, 4), 3.5)
	battle.spawn_soul_tide(Vector3(0, 0, 4), 0.0)
	battle.spawn_rolling_logs(Vector3(0, 0, 4))
	battle.spawn_fire_barrel(Vector3(0, 0, 4), 5.0)
	battle.spawn_bounce_hit(Vector3(0, 0, 4))
	battle.spawn_shield_block(Vector3(0, 0, 4), 0.0)
	await get_tree().process_frame
	check(battle._effect_scene_cache.size() >= 7, "Sol 高难度战斗 VFX 已加载")
	check(battle._effect_scene_cache.has(battle.VFX_SHIELD_BLOCK), "盾刀格挡 VFX 已加载")
	check(battle.fort.wall_segments.size() > 0, "城墙段已加载")
	if String(Run.chapter_id) == "ch01":
		check(battle.fort.gate_door == null, "第一关营寨门不生成城门门扇")
	else:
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
	# 英雄攻击必须真正播放动作，而不是只有特效。
	var hero_model = battle.hero_unit.model_instance
	check(hero_model != null, "英雄使用体素模型")
	if hero_model != null:
		GameClock.set_modal_pause(false)
		battle.hero_unit.attack_cd = 0.0
		battle.hero_unit.attack_if_ready()
		var progressed := false
		for _i in 8:
			await get_tree().create_timer(0.03).timeout
			if hero_model.animation_player.current_animation_position > 0.01:
				progressed = true
		check(progressed, "英雄攻击动作实际推进")
	if model_ally.model_instance != null and model_ally.model_instance.animation_player != null:
		check(model_ally.model_instance.animation_player.current_animation != "", "模型动画已开始播放")
		GameClock.set_strategy(true)
		await get_tree().create_timer(0.05).timeout
		var active := model_ally.model_instance._active_player()
		check(is_equal_approx(active.speed_scale, model_ally.model_instance.playback_mult * 0.25), "战略模式按当前步频的 0.25 倍播放")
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

	# 过场按钮回归：回调必须在按钮创建后仍可用（防止 lambda 捕获空 Callable）。
	var cutscene_state := {"done": false}
	battle.hud.show_cutscene([
		{"speaker": "测试", "text": "第一句", "image": ""},
	], func() -> void: cutscene_state["done"] = true)
	await get_tree().process_frame
	for node: Node in battle.hud.find_children("*", "Button", true, false):
		if (node as Button).text.contains("跳"):
			(node as Button).pressed.emit()
			break
	await get_tree().process_frame
	check(bool(cutscene_state["done"]), "过场“跳过”按钮可触发回调")

	GameClock.set_modal_pause(true)
	var resume_state := {"done": false}
	battle.hud.show_cutscene([
		{"speaker": "测试", "text": "恢复时钟", "image": ""},
	], func() -> void:
		GameClock.set_modal_pause(false)
		resume_state["done"] = true
	)
	await get_tree().process_frame
	for node: Node in battle.hud.find_children("*", "Button", true, false):
		if (node as Button).text.contains("跳"):
			(node as Button).pressed.emit()
			break
	await get_tree().process_frame
	check(bool(resume_state["done"]), "过场跳过执行完成回调")
	check(not GameClock.is_modal_paused(), "过场结束后恢复游戏时钟")

	var continue_state := {"done": false}
	battle.hud.show_cutscene([
		{"speaker": "测试", "text": "第一句", "image": ""},
		{"speaker": "测试", "text": "第二句", "image": ""},
	], func() -> void: continue_state["done"] = true)
	await get_tree().process_frame
	var continue_button: Button = null
	for node: Node in battle.hud.find_children("*", "Button", true, false):
		if (node as Button).text.contains("继"):
			continue_button = node as Button
			break
	check(continue_button != null, "过场“继续”按钮存在")
	if continue_button != null:
		continue_button.pressed.emit()
		await get_tree().process_frame
		check(not bool(continue_state["done"]), "过场“继续”先进入下一句")
		await get_tree().create_timer(0.24).timeout
		continue_button.pressed.emit()
		await get_tree().process_frame
		check(bool(continue_state["done"]), "最后一句“继续”结束过场")

	battle.spawn_enemy_at("grunt", crossbow.global_position + Vector3(0, 0, 9), 0.0)
	battle._prune_projectiles()
	var bolt_count: int = battle.projectiles.size()
	var usual_limit: int = battle.projectile_limit
	var expired := Node3D.new()
	battle.projectiles_root.add_child(expired)
	battle.projectiles.append(expired)
	battle.projectile_limit = bolt_count + 1
	expired.queue_free()
	crossbow.force_fire()
	check(battle.projectiles.size() == bolt_count + 1 and battle.projectiles.back() is Projectile, "预算满时先清理待释放弹体，为弩箭腾出位置")
	if battle.projectiles.size() > bolt_count:
		var bolt := battle.projectiles.back() as Projectile
		if bolt != null:
			check(bolt.global_position.is_equal_approx(crossbow.projectile_muzzle()), "弩箭从床弩前端出现")
			check(bolt.has_node("TowerBolt") and (-bolt.global_basis.z).dot(bolt.direction) > 0.999, "专用弩箭从生成帧就沿弹道朝向")
	check(not crossbow.loaded_bolt.visible, "发射后床弩暂时空载")
	crossbow.bolt_reload_left = 0.001
	crossbow._process(0.1)
	check(crossbow.loaded_bolt.visible, "短暂装填后床弩再次显示弩箭")
	crossbow.force_fire()
	check(crossbow.loaded_bolt.visible, "全部弹体预算占用时塔保留装填箭")
	battle.projectile_limit = usual_limit
	var converted: bool = battle.request_tower_conversion(0, "cannon_tower")
	check(converted, "战中塔型改造请求成功")
	check(battle.towers[0].is_constructing(), "改造进入施工状态")
	crossbow.construction_left = 0.001
	crossbow._process(0.1)
	check(crossbow.type_id == "cannon_tower" and crossbow.defense_material == "stone" and crossbow.model.full_model.scene_file_path.contains("tower_cannon_stone"), "改造完成后换炮台，石质塔身保持")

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

	# 强化弹窗暂停守卫（击杀数不再参与卡牌触发）
	battle._offer_upgrade()
	check(GameClock.is_modal_paused(), "强化弹窗暂停全局")
	var food_paused := Economy.amount("food")
	battle.defense.apply_damage(200.0)
	check(not battle.try_repair_wall(), "暂停时拒绝修复")
	check(absf(Economy.amount("food") - food_paused) < 0.001, "暂停时修复不扣资源")
	battle._on_upgrade_picked({})
	check(not GameClock.is_modal_paused(), "选择后恢复时间")

	# 同帧裁决：城防归零优先于斩将
	battle._wall_broken_end = true
	battle._boss_killed_end = true
	check(battle._end_decision() == "wall", "同帧城防归零优先于斩将")

	battle.spawn_enemy_at("grunt", Vector3(0, 0, 12), 0.0)
	await get_tree().process_frame
	check(not battle.enemies.is_empty(), "敌人可生成")
	check(battle.unit_rings_mm != null and battle.unit_rings_mm.visible_instance_count > 0, "单位脚圈 MultiMesh 已合批")
	var telegraph_enemy: CombatUnit = battle.enemies.back()
	telegraph_enemy.target = battle.hero_unit
	battle.spawn_enemy_telegraph(telegraph_enemy)
	check(
		battle._effect_scene_cache.has("res://assets/glb/vfx/vfx_enemy_telegraph_melee.glb"),
		"敌方近战范围提示可生成"
	)

	GameClock.set_strategy(true)
	await get_tree().process_frame
	check(battle.hero_unit.auto_mode, "战略模式启用英雄自动接管")
	check(battle.use_ally_order("hold"), "战略模式可下达友军号令")
	check(battle.ally_order == "hold" and battle.ally_order_cd > 0.0, "友军号令进入持续/冷却")
	battle.ally_order = ""
	battle.ally_order_until = -1.0
	battle.ally_order_cd = 0.0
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
	Run.start(Content.chapter("ch01"), 4242)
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

	# ch02 水门侧袭：只触发一次，并生成侧翼精锐。
	Run.start(Content.chapter("ch02"), 4242)
	Economy.setup(Run.chapter, 0.0, 0.0)
	Run.roster["spear"] = {"count": 2, "route": "horde"}
	var ch02_battle: Node3D = load("res://scenes/battle/battle.tscn").instantiate()
	add_child(ch02_battle)
	await get_tree().process_frame
	ch02_battle.enemy_alive_cap = 20
	for index in 20 - ch02_battle.enemies.size():
		ch02_battle.spawn_enemy_at("grunt", Vector3(float(index % 10), 0, 37))
	var before_flank: int = ch02_battle.enemies.size()
	check(before_flank == 20, "水门侧袭前已到移动低档常规敌军上限")
	ch02_battle.battle_time = 110.0
	ch02_battle._update_chapter_events()
	check(ch02_battle._flank_event_done, "ch02 水门侧袭已触发")
	check(ch02_battle.enemies.size() == before_flank + 6, "常规敌军占满时仍生成六名侧袭敌军")
	var flank_left := 0
	var flank_right := 0
	for unit: EnemyUnit in ch02_battle.enemies.slice(before_flank):
		if unit.enemy_id == "raider" and unit.position.x < -20.0:
			flank_left += 1
		elif unit.enemy_id == "raider" and unit.position.x > 20.0:
			flank_right += 1
	check(flank_left == 3 and flank_right == 3, "水门侧袭在两翼各生成三名精锐")
	ch02_battle._update_chapter_events()
	ch02_battle.spawn_enemy_at("grunt", Vector3(0, 0, 40))
	check(ch02_battle.enemies.size() == before_flank + 6, "侧袭只刷一次，常规敌军继续服从上限")
	# ART-013：Boss 登场面板读取敌将头像。
	ch02_battle.spawn_boss(Content.boss("liu_xiang"))
	await get_tree().process_frame
	ch02_battle.hud.refresh()
	check(ch02_battle.hud.boss_panel.visible, "Boss 登场面板显示")
	check(ch02_battle.hud.boss_portrait.texture != null, "Boss 头像已接入 HUD")
	check(ch02_battle.boss.is_ranged, "刘香按火枪远程 Boss 处理")
	check(absf(ch02_battle.boss.visual_height() * ch02_battle.boss.visual.scale.y - 2.7) < 0.08, "Boss 身高归一为普通小兵 1.5 倍")
	ch02_battle.queue_free()
	await get_tree().process_frame

	Run.start(Content.chapter("ch03"), 4242)
	Economy.setup(Run.chapter, 0.0, 0.0)
	var ch03_battle: Node3D = load("res://scenes/battle/battle.tscn").instantiate()
	add_child(ch03_battle)
	await get_tree().process_frame
	ch03_battle.spawn_enemy_at("raider", Vector3(1, 0, 12))
	var wounded: CombatUnit = ch03_battle.enemies.back()
	wounded.hp = wounded.max_hp * 0.3
	var previous_max := wounded.max_hp
	var previous_vfx := Meta.reduced_vfx
	Meta.reduced_vfx = true
	ch03_battle.vfx_budget = 0
	ch03_battle.battle_time = float(Run.chapter.get("last_stand_at", 95.0))
	ch03_battle._update_last_stand_event()
	check(is_equal_approx(wounded.max_hp, previous_max * 1.3) and is_equal_approx(wounded.hp_ratio(), 0.3), "背水一战提升敌军生命上限并保留原有血量比例")
	check(is_equal_approx(ch03_battle.last_stand_damage_multiplier(), 1.35), "背水一战主将与友军实际得到伤害加成")
	var event_fx := false
	for child: Node in ch03_battle.get_children():
		if child.scene_file_path.ends_with("vfx_last_stand.glb"):
			event_fx = true
	check(event_fx, "特效减量与普通预算用满时仍显示背水一战演出")
	Meta.reduced_vfx = previous_vfx
	ch03_battle.queue_free()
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


func _test_chapter_select_locks() -> void:
	var old_cleared: Array[String] = Meta.cleared_chapters.duplicate()
	var old_cheat := Meta.cheat_mode
	Meta.cleared_chapters.clear()
	Meta.cheat_mode = false
	var scene: Control = load("res://scenes/menus/chapter_select.tscn").instantiate()
	add_child(scene)
	await get_tree().process_frame
	var first := _count_chapter_buttons(scene)
	check(first[0] == 2 and first[1] == 2, "新存档可进入第一章和无尽模式")
	scene.queue_free()
	await get_tree().process_frame

	Meta.mark_chapter_cleared("ch01")
	var second_scene: Control = load("res://scenes/menus/chapter_select.tscn").instantiate()
	add_child(second_scene)
	await get_tree().process_frame
	var second := _count_chapter_buttons(second_scene)
	check(second[0] == 3 and second[1] == 1, "通关第一章后第二章开放")
	second_scene.queue_free()
	await get_tree().process_frame

	Meta.cheat_mode = true
	var cheat_scene: Control = load("res://scenes/menus/chapter_select.tscn").instantiate()
	add_child(cheat_scene)
	await get_tree().process_frame
	var cheat := _count_chapter_buttons(cheat_scene)
	check(cheat[0] == 4 and cheat[1] == 0, "演武模式选关全章可进入")
	cheat_scene.queue_free()
	await get_tree().process_frame

	Meta.cleared_chapters = old_cleared
	Meta.cheat_mode = old_cheat


func _count_chapter_buttons(scene: Node) -> Array:
	var open := 0
	var locked := 0
	for node: Node in scene.find_children("*", "Button", true, false):
		var text := (node as Button).text
		if text.contains("进入备战"):
			open += 1
		elif text.contains("尚未解锁"):
			locked += 1
	return [open, locked]


func _test_tech_scene() -> void:
	Meta.qa_mode = true
	Meta.growth_points = 20
	Flow.pending_next_chapter = "ch02"
	var scene: Control = load("res://scenes/menus/tech_tree.tscn").instantiate()
	add_child(scene)
	await get_tree().process_frame
	check(scene.get_child_count() > 0, "科技树界面构建完成")
	var has_next_chapter := false
	for node: Node in scene.find_children("*", "Button", true, false):
		if (node as Button).text.contains("继续下一关"):
			has_next_chapter = true
	check(has_next_chapter, "武库可从结算直接继续下一关")
	Flow.pending_next_chapter = ""
	Meta.growth_points = 0
	scene.queue_free()
	await get_tree().process_frame


func _test_endless_entry() -> void:
	var menu: Control = load("res://scenes/menus/main_menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	var has_endless := false
	for node: Node in menu.find_children("*", "Button", true, false):
		if (node as Button).text.contains("无尽守城"):
			has_endless = true
	check(not has_endless, "主菜单的无尽守城入口已迁移")
	menu.queue_free()
	await get_tree().process_frame
	var select: Control = load("res://scenes/menus/chapter_select.tscn").instantiate()
	add_child(select)
	await get_tree().process_frame
	var fourth := select.find_child("Chapter_endless", true, false) as PanelContainer
	check(fourth != null and fourth.get_index() == 3, "无尽守城在关卡选择页排第四")
	if fourth != null:
		var enter := fourth.find_child("StartButton", true, false) as Button
		check(enter != null and not enter.disabled and Flow.can_start_chapter("endless"), "无尽模式可直接进入备战")
		var texts: Array[String] = []
		for label: Label in fourth.find_children("*", "Label", true, false):
			texts.append(label.text)
		check(texts.has("无尽模式") and texts.has("不限时") and texts.has("首轮敌将"), "无尽卡显示无尽模式、无时限和首轮敌将")
	select.queue_free()
	await get_tree().process_frame
	Run.start(Content.endless(), 4242)
	Economy.setup(Run.chapter, 0.0, 0.0)
	var prep: Node3D = load("res://scenes/prep/city_preparation.tscn").instantiate()
	add_child(prep)
	await get_tree().process_frame
	check(Run.is_endless(), "无尽模式可进入备战")
	check(prep.get("fort") != null, "无尽备战城池可加载")
	prep.queue_free()
	await get_tree().process_frame


func _test_mobile_controls() -> void:
	Platform.force_mobile = true
	Run.start(Content.chapter("ch01"), 4244)
	Economy.setup(Run.chapter, 0.0, 0.0)
	Economy.stock = {"food": 9000.0, "materials": 9000.0, "gold": 9000.0}
	var battle: Node3D = load("res://scenes/battle/battle.tscn").instantiate()
	add_child(battle)
	await get_tree().process_frame
	check(battle.mobile_controls != null, "移动端战斗创建触摸控件")
	check(battle.hero_unit.mobile_controls, "移动端主将启用触摸输入")
	check(battle.mobile_controls.visible, "移动端控件默认可见")
	battle.mobile_controls.joystick.changed.emit(Vector2(1.0, 0.0))
	check(battle.hero_unit.touch_move.x > 0.9, "虚拟摇杆写入移动向量")
	var controls: MobileControls = battle.mobile_controls
	var attack_at := controls.attack_button.get_global_transform_with_canvas() * (controls.attack_button.size * 0.5)
	_push_touch(2, attack_at, true)
	check(battle.hero_unit.touch_attack, "攻击按钮按下写入按住状态")
	battle.hero_unit.attack_cd = 0.0
	battle.hero_unit._manual_think(0.016)
	check(battle.hero_unit.attack_cd > 0.0, "按住攻击时正常出手")
	_push_touch(3, attack_at, false)
	check(battle.hero_unit.touch_attack, "其他手指松开不打断按住攻击")
	_push_touch(2, Vector2(12, 12), false)
	check(not battle.hero_unit.touch_attack, "同一手指在按钮外松开立即结束连击")
	_push_touch(2, attack_at, true)
	_push_touch(2, attack_at, false)
	battle.hero_unit.attack_cd = 0.0
	battle.hero_unit._manual_think(0.016)
	check(battle.hero_unit.attack_cd > 0.0, "同一物理帧内按下与松开仍能触发一次攻击")
	battle.hero_unit.attack_cd = 0.0
	GameClock.game_seconds += 0.25
	battle.hero_unit._manual_think(0.016)
	check(battle.hero_unit.attack_cd == 0.0, "松开后冷却结束也不再补发攻击")
	_push_touch(2, attack_at, true)
	var drag := InputEventScreenDrag.new()
	drag.index = 2
	drag.position = Vector2(12, 12)
	get_tree().root.push_input(drag, true)
	check(not battle.hero_unit.touch_attack, "手指滑出攻击键取消连击")
	_push_touch(3, attack_at, true)
	_push_touch(3, attack_at, false, true)
	check(not battle.hero_unit.touch_attack, "系统取消触摸时清除攻击状态")
	_push_touch(2, attack_at, true)
	GameClock.set_modal_pause(true)
	check(not battle.hero_unit.touch_attack, "暂停弹窗出现时清除按住状态")
	GameClock.set_modal_pause(false)
	_push_touch(2, attack_at, true)
	controls.notification(Node.NOTIFICATION_APPLICATION_FOCUS_OUT)
	check(not battle.hero_unit.touch_attack, "应用失焦时清除攻击状态")
	var hero: HeroUnit = battle.hero_unit
	hero.weapon_id = "bow"
	hero.weapon = Content.weapon("bow")
	hero.attack_cd = 0.0
	_push_touch(3, attack_at, true)
	hero._manual_think(0.016)
	check(hero.bow_charging, "触屏按住弓攻击仍可蓄力")
	GameClock.game_seconds += 0.55
	_push_touch(3, attack_at, false, true)
	hero._manual_think(0.016)
	check(not hero.bow_charging and hero.attack_cd == 0.0, "系统取消触摸时丢弃蓄力，不发出箭")
	GameClock.set_strategy(true)
	controls._process(0.0)
	battle.hud.refresh()
	check(not controls.joystick.visible and controls.attack_button.disabled and controls.sprint_button.disabled,
		"触屏战略模式不提供会被自动迎敌忽略的移动和普攻操作")
	check(battle.hud.strategy_button.text == "英雄模式", "触屏模式按钮不显示键盘 Tab 提示")
	_push_touch(2, attack_at, true)
	check(not hero.touch_attack, "战略模式按普攻位置不会留下触屏攻击状态")
	GameClock.set_strategy(false)
	controls._process(0.0)
	check(controls.joystick.visible and not controls.attack_button.disabled, "返回英雄模式恢复手动操作")
	battle.hero_unit.set_touch_move(Vector2.ZERO)
	battle.free()
	await get_tree().process_frame
	await get_tree().process_frame
	Platform.force_mobile = false
	check(not is_instance_valid(battle), "移动端战斗已释放")


func _push_touch(index: int, point: Vector2, pressed: bool, canceled: bool = false) -> void:
	var event := InputEventScreenTouch.new()
	event.index = index
	event.position = point
	event.pressed = pressed
	event.canceled = canceled
	get_tree().root.push_input(event, true)


func _test_handheld_mode() -> void:
	Platform.force_mobile = false
	Platform.force_handheld = true
	Run.start(Content.chapter("ch01"), 4245)
	Economy.setup(Run.chapter, 0.0, 0.0)
	Economy.stock = {"food": 9000.0, "materials": 9000.0, "gold": 9000.0}
	var battle: Node3D = load("res://scenes/battle/battle.tscn").instantiate()
	add_child(battle)
	await get_tree().process_frame
	check(battle.mobile_controls == null, "掌机不创建虚拟摇杆浮层")
	check(battle.hero_unit.auto_aim_input, "掌机主将启用自动瞄准")
	check(not battle.hud.tower_cards.is_empty() and not battle.hud.tower_cards[0].is_visible_in_tree(), "掌机战斗隐藏塔位栏")
	battle.free()
	await get_tree().process_frame
	await get_tree().process_frame
	var menu: Control = load("res://scenes/menus/main_menu.tscn").instantiate()
	add_child(menu)
	await get_tree().process_frame
	check(menu.get_child_count() > 0, "掌机主菜单构建完成")
	menu.queue_free()
	await get_tree().process_frame
	var chapters: Control = load("res://scenes/menus/chapter_select.tscn").instantiate()
	add_child(chapters)
	await get_tree().process_frame
	var vertical := false
	for node: Node in chapters.find_children("*", "ScrollContainer", true, false):
		for child: Node in node.get_children():
			if child is GridContainer and (child as GridContainer).columns == 1:
				vertical = true
	check(vertical, "掌机章节列表改为单列滚动")
	chapters.queue_free()
	await get_tree().process_frame
	Platform.force_handheld = false
	check(not Platform.is_handheld() or Platform.force_handheld, "掌机标记可复位")


func _test_tactics_vfx() -> void:
	# 用户反馈：低特效/掌机档位下滚木、火油看不见。关键战法必须始终有可见反馈。
	Meta.reduced_vfx = true
	Run.start(Content.chapter("ch01"), 4246)
	Economy.setup(Run.chapter, 0.0, 0.0)
	var battle: Node3D = load("res://scenes/battle/battle.tscn").instantiate()
	add_child(battle)
	battle.waves_enabled = false
	await get_tree().process_frame
	battle.spawn_rolling_logs(Vector3(0, 0, -10))
	battle.spawn_fire_barrel(Vector3(0, 0, -8), 5.0)
	check(battle.find_child("LogRollFX", true, false) != null, "低特效下滚木仍有可见表现")
	check(battle.find_child("FireBarrelFX", true, false) != null, "低特效下火油仍有可见表现")
	# 战略视角：战法应自动选中远处敌群，而不是砸在固定空地上。
	Economy.stock = {"food": 9000.0, "materials": 9000.0, "gold": 9000.0}
	GameClock.set_modal_pause(false)
	GameClock.set_strategy(true)
	battle.spawn_enemy_at("grunt", Vector3(0, 0, FortBuilder.WALL_Z + 22.0), 0.0)
	var far_enemy: CombatUnit = battle.enemies[battle.enemies.size() - 1]
	far_enemy.max_hp = 100000.0
	far_enemy.hp = 100000.0
	var before_log := far_enemy.hp
	battle.use_rolling_logs()
	await get_tree().process_frame
	await get_tree().process_frame
	check(far_enemy.hp < before_log, "战略模式滚木自动命中远处敌群")
	for unit: CombatUnit in battle.enemies:
		if unit != far_enemy:
			unit.alive = false
			unit.hp = 0.0
	var before_fire := far_enemy.hp
	battle.use_fire_barrel()
	for i in 80:
		await get_tree().process_frame
	check(far_enemy.hp < before_fire, "战略模式火油自动命中远处敌群")
	GameClock.set_strategy(false)
	Meta.reduced_vfx = false
	battle.free()
	await get_tree().process_frame


func _test_results() -> void:
	var already_cleared := Meta.is_chapter_cleared("ch01")
	if not already_cleared:
		Meta.mark_chapter_cleared("ch01")
	Flow.results = {
		"victory": true,
		"reason": "测试结算",
		"kills": 120,
		"wall_hp": 3000.0,
		"wall_max_hp": 4200.0,
		"wall_ratio": 0.714,
		"base_score": 0.49,
		"growth_points": 63,
		"merit_from_resources": 18,
		"remaining_stock": {"food": 120, "materials": 80, "gold": 30},
		"elapsed": 180.0,
		"boss_name": "测试主将",
		"chapter_id": "ch01",
		"damage_stats": {"hero": 600.0, "ally": 300.0, "tower": 100.0, "other": 0.0},
		"damage_total": 1000.0,
		"damage_shares": {"hero": 0.6, "ally": 0.3, "tower": 0.1, "other": 0.0},
	}
	var results: Control = load("res://scenes/menus/results.tscn").instantiate()
	add_child(results)
	await get_tree().process_frame
	check(results.get_child_count() > 0, "结算界面构建完成")
	var has_damage := false
	for node: Node in results.find_children("*", "Label", true, false):
		if (node as Label).text.contains("伤害构成"):
			has_damage = true
	check(has_damage, "结算页显示伤害构成")
	var has_merit := false
	for node: Node in results.find_children("*", "Label", true, false):
		if (node as Label).text.contains("余资折算"):
			has_merit = true
	check(has_merit, "结算页显示余资折算功勋")
	var has_tech := false
	var has_next := false
	for node: Node in results.find_children("*", "Button", true, false):
		var text := (node as Button).text
		if text.contains("永昌武库"):
			has_tech = true
		if text.contains("下一关"):
			has_next = true
	check(has_tech, "结算页可直接进入永昌武库")
	check(has_next, "结算页可直接进入下一关")
	results.queue_free()
	await get_tree().process_frame
	if not already_cleared:
		Meta.cleared_chapters.erase("ch01")
