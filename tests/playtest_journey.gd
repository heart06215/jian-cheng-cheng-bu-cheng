extends Node
## 自动“试玩”流程：按真实玩家路径点按钮、打一局、看结算，沿途截图并记录耗时与异常。
## 运行：godot --path . --resolution 1600x900 res://tests/playtest_journey.tscn

const SHOT_DIR := "res://.screenshots/playtest"
const SAVE_OVERRIDE := "user://playtest_journey_save.json"

var _t0: int = 0


func _ready() -> void:
	if has_meta("journey_driver"):
		print("[试玩] 常驻驱动启动")
		await _run()
		return
	# 主场景根节点的 parent 也是 /root，必须用 meta 区分“常驻驱动”。
	print("[试玩] 生成常驻驱动")
	var clone: Node = (get_script() as GDScript).new()
	clone.set_meta("journey_driver", true)
	get_tree().root.call_deferred("add_child", clone)
	# 保留当前场景，等 Flow 替换。


func _run() -> void:
	print("[试玩] run start")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOT_DIR))
	var absolute := ProjectSettings.globalize_path(SAVE_OVERRIDE)
	if FileAccess.file_exists(absolute):
		DirAccess.remove_absolute(absolute)
	Meta.save_path_override = SAVE_OVERRIDE
	_reset_meta_for_new_player()
	# 固定窗口与逻辑分辨率一致，点击坐标才不会受无边框全屏缩放影响。
	var target := Vector2i(1600, 900)
	for arg: String in OS.get_cmdline_args():
		if arg.begins_with("--playtest-res="):
			var parts := arg.split("=")[1].split("x")
			if parts.size() == 2:
				target = Vector2i(int(parts[0]), int(parts[1]))
	if get_window() != null:
		get_window().size = target
		DisplayServer.window_set_size(target)
		DisplayServer.window_set_position(Vector2i(80, 60))
	_t0 = Time.get_ticks_msec()
	await _wait(1.0)
	await _shot("01_menu")
	_log("主菜单")

	if not await _click_text("开始游戏"):
		_log("!! 找不到开始游戏")
		_finish()
		return
	await _wait(1.5)
	await _shot("02_chapters")
	_log("章节选择 scene=" + _scene_name())

	if not await _click_text("进入备战"):
		_log("!! 找不到进入备战")
		_finish()
		return
	await _wait(2.0)
	await _shot("03_prep_intro")
	_log("备战：章节引子")

	if await _click_text("整备出征"):
		await _wait(0.8)
	await _shot("04_prep_tutorial")
	_log("备战：首战教学")

	if await _click_text("开始第一步"):
		await _wait(0.8)
	await _shot("05_weapon_picker")
	_log("备战：选武器")

	if await _click_text("择定"):
		await _wait(0.8)
	await _shot("06_prep_after_weapon")
	_log("备战：选完武器")

	# 按教学按钮推进：收物资 → 聚焦兵营 → 聚焦城门。
	if await _click_text("一键收取"):
		await _wait(0.8)
	await _shot("07_guide_progress")
	_log("备战：一键收取")
	if await _click_text("去兵营"):
		await _wait(0.4)
	if await _click_text("去城门"):
		await _wait(0.4)

	# 以玩家点击建筑的方式打开兵营，招 5 人。
	var scene := get_tree().current_scene
	if scene != null and scene.has_method("_open_context"):
		scene.call("_open_context", "barracks")
		await _wait(0.8)
		await _shot("08_barracks")
		for i in 4:
			await _click_text("募 5")
			await _wait(0.4)
		await _shot("09_barracks_after_recruit")
		if scene.has_method("_close_context"):
			scene.call("_close_context")
		await _wait(0.4)

	# 建两座塔（教学要求），再打开城门面板看看升级入口。
	if scene != null and scene.has_method("_open_context"):
		for i in 2:
			scene.call("_open_context", "tower_%d" % i)
			await _wait(0.6)
			await _click_text("建造")
			await _wait(0.5)
			if scene.has_method("_close_context"):
				scene.call("_close_context")
			await _wait(0.3)
		scene.call("_open_context", "wall")
		await _wait(0.8)
		await _shot("10_wall_panel")
		if scene.has_method("_close_context"):
			scene.call("_close_context")
		await _wait(0.4)

	if not await _click_text("开始决战"):
		_log("!! 找不到开始决战")
		_finish()
		return
	await _wait(1.0)
	# 零兵/未整备确认：选择“仍要出战（跳过）”。
	if await _click_text("仍要出战"):
		_log("整备确认：跳过后出战")
	await _wait(2.0)
	await _shot("11_battle_cutscene")
	_log("决战：开场过场 scene=" + _scene_name())

	if await _click_text("跳过"):
		await _wait(1.2)
	# 开场 3 连抽：逐张选第一张。
	for i in 3:
		await _wait(1.0)
		await _shot("12_card_%d" % (i + 1))
		if not await _click_text("选择"):
			_log("!! 第 %d 张卡找不到选择按钮" % (i + 1))
			break
		await _wait(0.6)
	await _click_text("知道了")
	await _wait(0.5)
	_log("决战：开场三连抽")

	# 简单打 8 秒：向前走并按住攻击。
	Input.action_press("move_forward")
	Input.action_press("attack")
	await _wait(4.0)
	Input.action_release("attack")
	Input.action_release("move_forward")
	await _shot("13_battle_fight")
	_log("决战：交战")

	# Tab 切战略模式。
	_send_key(KEY_TAB)
	await _wait(1.5)
	await _shot("14_strategy")
	_send_key(KEY_TAB)
	await _wait(1.0)

	# 把时间推过 50%，触发半程选卡；选完再推到撤离结束。
	var battle := get_tree().current_scene
	if battle != null and "battle_time" in battle:
		battle.battle_time = float(battle.battle_duration) * 0.52
	await _wait(1.0)
	for i in 10:
		if _scene_name().contains("results"):
			break
		await _click_text("选择")
		await _click_text("知道了")
		await _wait(0.6)
	if battle != null and is_instance_valid(battle) and "battle_time" in battle:
		battle.battle_time = maxf(0.0, float(battle.battle_duration) - 1.0)
	for i in 16:
		if _scene_name().contains("results"):
			break
		await _wait(0.8)
		await _click_text("选择")
		await _click_text("知道了")
	await _wait(1.8)
	var taken_names: Array[String] = []
	for entry: Variant in Run.taken_upgrades:
		if entry is Dictionary:
			taken_names.append("%s[%s]" % [String(entry.get("name", entry.get("id", ""))), String(entry.get("phase", "?"))])
	print("[试玩卡牌] prep_cards_taken=%d / limit=%d" % [Run.prep_cards_taken, Run.prep_card_limit])
	print("[试玩卡牌] 已选 %d 张：%s ｜ 标签 %s ｜ 羁绊 %s ｜ 关键 grants %s" % [
		taken_names.size(), "、".join(taken_names), str(Run.card_tag_counts()),
		str(Run.bond_levels), str(Run.grants.keys()),
	])
	await _shot("15_results")
	_log("结算 scene=" + _scene_name())

	if await _click_text("永昌武库"):
		await _wait(1.5)
		await _shot("16_tech_tree")
		_log("武库 scene=" + _scene_name())

	_finish()


func _reset_meta_for_new_player() -> void:
	Meta.load_meta()
	Meta.growth_points = 0
	Meta.total_growth = 0
	Meta.best_score = 0.0
	Meta.battles_played = 0
	Meta.victories = 0
	Meta.endless_runs = 0
	Meta.endless_best_time = 0.0
	Meta.endless_best_bosses = 0
	Meta.cleared_chapters.clear()
	Meta.flags.clear()
	Meta.cheat_mode = false
	Meta.qa_mode = false
	Meta.growth_points = 0
	Meta.save_meta()
	print("[试玩] meta reset")
	await get_tree().process_frame
	print("[试玩] to_menu")
	Flow.to_menu()
	print("[试玩] to_menu called")


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout


func _scene_name() -> String:
	var scene := get_tree().current_scene
	return scene.scene_file_path if scene != null else "<null>"


func _log(text: String) -> void:
	var elapsed := (Time.get_ticks_msec() - _t0) / 1000.0
	print("[试玩 %6.2fs] %s" % [elapsed, text])


func _shot(name: String) -> void:
	# headless 下 frame_post_draw 不一定触发；用两帧 process 代替，窗口模式仍能拿到画面。
	await get_tree().process_frame
	await get_tree().process_frame
	var image := get_viewport().get_texture().get_image()
	var path := SHOT_DIR + "/" + name + ".png"
	image.save_png(path)
	print("[试玩截图] " + path)


func _click_text(contains: String) -> bool:
	var scene := get_tree().current_scene
	if scene == null:
		return false
	for node: Node in scene.find_children("*", "Button", true, false):
		var button := node as Button
		if button == null or not button.is_visible_in_tree() or button.disabled:
			continue
		if not String(button.text).contains(contains):
			continue
		# 逻辑坐标 → 窗口坐标（非 1600×900 时 content scale 会缩放）。
		var center := get_viewport().get_final_transform() * button.get_global_rect().get_center()
		await _click_at(center)
		return true
	return false


func _click_at(pos: Vector2) -> void:
	var motion := InputEventMouseMotion.new()
	motion.position = pos
	motion.global_position = pos
	Input.parse_input_event(motion)
	var press := InputEventMouseButton.new()
	press.button_index = MOUSE_BUTTON_LEFT
	press.pressed = true
	press.position = pos
	press.global_position = pos
	Input.parse_input_event(press)
	await get_tree().process_frame
	var release := InputEventMouseButton.new()
	release.button_index = MOUSE_BUTTON_LEFT
	release.pressed = false
	release.position = pos
	release.global_position = pos
	Input.parse_input_event(release)
	await get_tree().process_frame


func _send_key(keycode: Key) -> void:
	var event := InputEventKey.new()
	event.keycode = keycode
	event.physical_keycode = keycode
	event.pressed = true
	Input.parse_input_event(event)
	var release := InputEventKey.new()
	release.keycode = keycode
	release.physical_keycode = keycode
	release.pressed = false
	Input.parse_input_event(release)


func _finish() -> void:
	_log("完成")
	Meta.save_path_override = ""
	await get_tree().create_timer(0.3).timeout
	get_tree().quit(0)
