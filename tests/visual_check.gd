extends Node
## 生成界面截图，供开发期视觉检查：godot --path . res://tests/visual_check.tscn


func _ready() -> void:
	DirAccess.make_dir_recursive_absolute("res://.screenshots")
	for argument: String in OS.get_cmdline_args():
		if argument.begins_with("--shot-res="):
			var parts := argument.split("=")[1].split("x")
			if parts.size() == 2:
				get_window().size = Vector2i(int(parts[0]), int(parts[1]))
				await get_tree().process_frame
				await get_tree().process_frame
	Meta.qa_mode = true
	Meta.cheat_mode = false
	Meta.reduced_vfx = false
	if "--prep-only" in OS.get_cmdline_args():
		await _shot_prep()
		AudioManager.shutdown()
		await get_tree().create_timer(0.15).timeout
		print("[截图] 完成")
		get_tree().quit(0)
		return
	if "--tactics-gif" in OS.get_cmdline_args():
		Run.start(Content.chapter("ch01"), 20261121)
		Economy.setup(Run.chapter, 0.0, 0.0)
		Economy.stock = {"food": 9000.0, "materials": 9000.0, "gold": 9000.0}
		Run.hero_weapon = "bow"
		Meta.reduced_vfx = true
		var battle: Node3D = load("res://scenes/battle/battle.tscn").instantiate()
		add_child(battle)
		battle.waves_enabled = false
		battle.enemy_alive_cap = 0
		battle.hero_unit.auto_mode = true
		await _frames(8)
		battle.hud.visible = false
		battle.use_rolling_logs()
		for i in 26:
			await _frames(2)
			await _capture("seq_logs_%02d.png" % i)
		await _frames(30)
		battle.use_fire_barrel()
		for i in 26:
			await _frames(2)
			await _capture("seq_fire_%02d.png" % i)
		Meta.reduced_vfx = false
		battle.queue_free()
		AudioManager.shutdown()
		await get_tree().create_timer(0.15).timeout
		print("[截图] GIF 帧序列完成")
		get_tree().quit(0)
		return
	if "--tactics-shot" in OS.get_cmdline_args():
		Run.start(Content.chapter("ch01"), 20261121)
		Economy.setup(Run.chapter, 0.0, 0.0)
		Economy.stock = {"food": 9000.0, "materials": 9000.0, "gold": 9000.0}
		Meta.reduced_vfx = "--reduced" in OS.get_cmdline_args()
		var battle: Node3D = load("res://scenes/battle/battle.tscn").instantiate()
		add_child(battle)
		battle.waves_enabled = false
		battle.enemy_alive_cap = 0
		battle.hero_unit.auto_mode = true
		await _frames(8)
		battle.hud.visible = false
		battle.use_rolling_logs()
		await _frames(2)
		await _capture("30_rolling_logs_a.png")
		await _frames(6)
		await _capture("30_rolling_logs_b.png")
		await _frames(10)
		await _capture("30_rolling_logs_c.png")
		battle.use_fire_barrel()
		await _frames(2)
		await _capture("31_fire_barrel_a.png")
		await _frames(7)
		await _capture("31_fire_barrel_b.png")
		await _frames(8)
		await _capture("31_fire_barrel_c.png")
		Meta.reduced_vfx = false
		battle.queue_free()
		AudioManager.shutdown()
		await get_tree().create_timer(0.15).timeout
		get_tree().quit(0)
		return
	if "--scenery-shot" in OS.get_cmdline_args():
		Run.start(Content.chapter("ch01"), 20261121)
		Economy.setup(Run.chapter, 0.0, 0.0)
		var battle: Node3D = load("res://scenes/battle/battle.tscn").instantiate()
		add_child(battle)
		battle.hud.visible = false
		battle.waves_enabled = false
		battle.enemy_alive_cap = 0
		await _frames(8)
		var cam := Camera3D.new()
		cam.fov = 55.0
		battle.add_child(cam)
		cam.current = true
		cam.position = Vector3(-8, 16, 20)
		cam.look_at(Vector3(58, 2, 34), Vector3.UP)
		await _frames(6)
		await _capture("20_flank_right.png")
		cam.position = Vector3(8, 16, 20)
		cam.look_at(Vector3(-58, 2, 34), Vector3.UP)
		await _frames(4)
		await _capture("21_flank_left.png")
		cam.position = Vector3(0, 22, 40)
		cam.look_at(Vector3(0, 0, 120), Vector3.UP)
		await _frames(4)
		await _capture("22_far_shore.png")
		battle.queue_free()
		AudioManager.shutdown()
		await get_tree().create_timer(0.15).timeout
		get_tree().quit(0)
		return
	if "--battle-only" in OS.get_cmdline_args():
		Run.start(Content.chapter("ch01"), 20261121)
		Economy.setup(Run.chapter, 0.0, 0.0)
		Run.roster["spear"] = {"count": 12, "route": "horde"}
		Run.roster["archer"] = {"count": 10, "route": "elite"}
		await _shot_battle()
		AudioManager.shutdown()
		await get_tree().create_timer(0.15).timeout
		print("[截图] 完成")
		get_tree().quit(0)
		return
	await _shot_menu()
	await _shot_chapters()
	await _shot_codex()
	await _shot_settings()
	await _shot_help()
	await _shot_tech()
	await _shot_prep()
	await _shot_battle()
	await _shot_arrow()
	await _shot_results()
	AudioManager.shutdown()
	await get_tree().create_timer(0.15).timeout
	print("[截图] 完成")
	get_tree().quit(0)


func _frames(count: int) -> void:
	for i in count:
		await get_tree().process_frame


func _capture(file_name: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	var path := "res://.screenshots/" + file_name
	image.save_png(path)
	print("[截图] " + path)


func _shot_menu() -> void:
	var menu: Control = load("res://scenes/menus/main_menu.tscn").instantiate()
	add_child(menu)
	await _frames(12)
	await _capture("01_main_menu.png")
	menu.queue_free()
	await _frames(2)


func _shot_chapters() -> void:
	var chapters: Control = load("res://scenes/menus/chapter_select.tscn").instantiate()
	add_child(chapters)
	await _frames(12)
	await _capture("02_chapters.png")
	chapters.queue_free()
	await _frames(2)


func _shot_codex() -> void:
	var menu: Control = load("res://scenes/menus/main_menu.tscn").instantiate()
	add_child(menu)
	await _frames(4)
	menu.call("_on_codex")
	await _frames(12)
	await _capture("02d_codex.png")
	menu.queue_free()
	await _frames(2)


func _shot_settings() -> void:
	var menu: Control = load("res://scenes/menus/main_menu.tscn").instantiate()
	add_child(menu)
	await _frames(4)
	menu.call("_on_settings")
	await _frames(12)
	await _capture("02e_settings.png")
	menu.queue_free()
	await _frames(2)


func _shot_help() -> void:
	var menu: Control = load("res://scenes/menus/main_menu.tscn").instantiate()
	add_child(menu)
	await _frames(4)
	menu.call("_on_help")
	await _frames(12)
	await _capture("02f_help.png")
	menu.queue_free()
	await _frames(2)


func _shot_tech() -> void:
	Meta.growth_points = 24
	var tech: Control = load("res://scenes/menus/tech_tree.tscn").instantiate()
	add_child(tech)
	await _frames(12)
	await _capture("02b_tech_tree.png")
	if tech.has_method("_refresh"):
		tech.current_branch = "weapon"
		tech.selected_id = tech.call("_default_selection", "weapon")
		tech.call("_refresh")
		await _frames(8)
		await _capture("02c_tech_weapon.png")
	tech.queue_free()
	Meta.growth_points = 0
	await _frames(2)


func _shot_prep() -> void:
	Run.start(Content.chapter("ch01"), 20261121)
	Economy.setup(Run.chapter, 0.0, 0.0)
	Economy.stock = {"food": 1200.0, "materials": 1200.0, "gold": 400.0}
	Run.roster["spear"] = {"count": 12, "route": "horde"}
	Run.roster["archer"] = {"count": 10, "route": "elite"}
	var prep: Node = load("res://scenes/prep/city_preparation.tscn").instantiate()
	add_child(prep)
	await _frames(20)
	await _capture("03_preparation.png")
	if prep.has_method("_set_hovered"):
		prep.call("_set_hovered", "farm")
		await _frames(8)
		await _capture("03a_hover.png")
		prep.call("_set_hovered", "")
	if prep.has_method("_open_context"):
		prep.call("_open_context", "barracks")
		await _frames(5)
		await _capture("03b_barracks.png")
		prep.call("_open_context", "logging")
		await _frames(5)
		await _capture("03c_logging.png")
		prep.call("_collect_industry", "logging")
		prep.call("_collect_industry", "farm")
		prep.call("_collect_industry", "trade")
		await _frames(4)
		await _capture("03d_collected.png")
		prep.call("_open_context", "wall")
		await _frames(5)
		await _capture("03e_wall.png")
		prep.call("_upgrade_wall")
		await _frames(8)
		await _capture("03f_wall_upgraded.png")
		prep.call("_focus_on", "tower_0")
		await get_tree().create_timer(0.9).timeout
		await _capture("03g_tower.png")
	if prep.has_method("_show_weapon_picker"):
		Run.weapon_picked = false
		prep.call("_show_weapon_picker")
		await _frames(10)
		await _capture("03h_weapon.png")
	prep.queue_free()
	await _frames(2)


func _shot_battle() -> void:
	var battle: Node3D = load("res://scenes/battle/battle.tscn").instantiate()
	add_child(battle)
	battle.hero_unit.auto_mode = true
	await _frames(1)
	GameClock.set_modal_pause(true)
	battle.hud.refresh()
	await _capture("04a_battle_start.png")
	var cut_lines: Array = Content.chapter_narrative("ch01").get("cutscene", [])
	if not cut_lines.is_empty():
		battle.hud.show_cutscene(cut_lines, func() -> void: pass)
		await _frames(3)
		await _capture("13_cutscene.png")
		battle.hud._cutscene_skip.call()
		await _frames(2)
	GameClock.set_modal_pause(false)
	await _fx_showcase(battle)
	await _frames(600)
	battle.hud.hide_upgrade()
	battle.upgrade_open = false
	GameClock.set_modal_pause(false)
	await _frames(2)
	await _capture("04_battle_hero.png")
	GameClock.set_strategy(true)
	await _frames(150)
	await _capture("05_battle_strategy.png")
	battle.hud.visible = false
	var city_camera := Camera3D.new()
	city_camera.fov = 42.0
	city_camera.position = Vector3(0, 27, -70)
	battle.add_child(city_camera)
	city_camera.look_at(Vector3(0, 3, -35), Vector3.UP)
	city_camera.current = true
	await _frames(4)
	await _capture("12_city.png")
	city_camera.queue_free()
	battle.camera.current = true
	battle.hud.visible = true
	battle.hud.open_info()
	await _frames(20)
	await _capture("08_info_panel.png")
	battle.hud.close_info()
	await _frames(10)
	battle._offer_upgrade()
	await _frames(20)
	await _capture("06_upgrade_picker.png")
	battle.hud.hide_upgrade()
	GameClock.set_modal_pause(false)
	battle.queue_free()
	await _frames(2)
	GameClock.stop()


func _shot_arrow() -> void:
	Run.start(Content.chapter("ch01"), 20261122)
	Run.hero_weapon = "bow"
	Economy.setup(Run.chapter, 0.0, 0.0)
	Run.roster["archer"] = {"count": 6, "route": "elite"}
	var battle: Node3D = load("res://scenes/battle/battle.tscn").instantiate()
	add_child(battle)
	battle.hero_unit.auto_mode = false
	battle.waves_enabled = false
	battle.enemy_alive_cap = 0
	battle.boss_director.spawned = true
	battle.hud.visible = false
	await _frames(8)
	# 放一支近乎静止的箭在镜头前，检查箭矢模型/朝向/拖尾。
	var p: Vector3 = battle.hero_unit.global_position
	battle.spawn_projectile_ray(
		battle.hero_unit, p + Vector3(1.8, 1.35, 2.2), Vector3(0, 0, -1),
		1.0, 0.01, 4.0, 0.2, 1, 0.0, Color(0.88, 0.72, 0.42), 3.0
	)
	GameClock.set_modal_pause(true)
	await _frames(2)
	await _capture("11_arrow.png")
	GameClock.set_modal_pause(false)
	battle.queue_free()
	await _frames(2)
	GameClock.stop()


func _fx_showcase(battle: Node3D) -> void:
	GameClock.set_modal_pause(true)
	var p: Vector3 = battle.hero_unit.global_position
	var facing: float = battle.hero_unit.rotation.y
	battle.hero_unit.apply_burn(0.1, 2.0)
	battle.hero_unit.apply_slow(0.55, 2.0)
	battle.hero_unit._hit_flash()
	battle.spawn_slash(p, facing, 2.6, Color(1.0, 0.62, 0.18), 5, 100.0)
	battle.spawn_impact(p + Vector3(1.6, 0, 1.4), Color(1.0, 0.55, 0.2), 0.24)
	for i in 2:
		battle.spawn_damage_number(p + Vector3(randf_range(-0.9, 0.9), 0, randf_range(-0.9, 1.2)), randf_range(8, 22), Color(1.0, 0.84, 0.45))
	await _frames(3)
	await _capture("09_fx_showcase.png")
	await get_tree().create_timer(0.1).timeout
	battle.spawn_aoe_effect(p + Vector3(0, 0, 4.0), 3.4, Color(1.0, 0.36, 0.12))
	battle.spawn_death_burst(p + Vector3(-2.2, 0, 1.8), Color(0.9, 0.5, 0.4))
	battle.spawn_muzzle_flash(p + Vector3(0.4, 1.2, 0.2), Color(1.0, 0.9, 0.55), 1.2)
	battle.spawn_gun_muzzle(p + Vector3(1.4, 1.8, 0.2), Vector3(0, 0, 1), 1.0)
	battle.spawn_gun_hit(p + Vector3(2.2, 1.1, 1.2), Vector3(0, 0, 1))
	battle.spawn_upgrade_effect(p + Vector3(-2.4, 0, 0.2), 4.0, 3.4)
	battle.spawn_wall_dust(p + Vector3(-1.4, 1.2, 2.0))
	await _frames(3)
	await _capture("09b_fx_showcase.png")
	battle.spawn_soul_echo(p + Vector3(1.7, 0, 1.5), 0.0)
	await _frames(4)
	await _capture("17_soul_echo.png")
	# ART-005 单独留档：升级特效与火铳枪口/命中，避免被爆炸环遮住。
	await get_tree().create_timer(1.1).timeout
	battle.spawn_upgrade_effect(p + Vector3(0, 0, 2.2), 4.0, 3.4)
	await get_tree().create_timer(0.55).timeout
	await _capture("15_art005_upgrade.png")
	battle.spawn_gun_muzzle(p + Vector3(0.8, 1.4, 2.2), Vector3(0, 0, 1), 1.0)
	battle.spawn_gun_hit(p + Vector3(2.4, 1.0, 2.2), Vector3(0, 0, 1))
	await _frames(3)
	await _capture("16_art005_gun.png")
	GameClock.set_modal_pause(false)


func _shot_results() -> void:
	Flow.results = {
		"victory": true,
		"reason": "坚守：城防坚持到决战结束",
		"kills": 486,
		"wall_hp": 2410.0,
		"wall_max_hp": 4200.0,
		"wall_ratio": 0.574,
		"base_score": 0.74,
		"growth_points": 55,
		"elapsed": 240.0,
		"boss_name": "倭寇首领·柳龙光",
		"chapter_id": "ch02",
		"supply": {"food": 180, "materials": 120, "gold": 48},
	}
	Meta.grant_battle_result(0.74, 55, true, Flow.results["supply"])
	var results: Control = load("res://scenes/menus/results.tscn").instantiate()
	add_child(results)
	await _frames(12)
	await _capture("07_results.png")
	results.queue_free()
	await _frames(2)
