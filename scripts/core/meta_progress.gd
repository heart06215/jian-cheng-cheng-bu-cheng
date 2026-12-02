extends Node
## 局外永久成长存档：发展点数、最佳战绩、解锁列表。
## 首版规则：发展点数按比例提高每局起始资源与可用储量（占位平衡，需用户确认）。

signal changed

const SAVE_PATH := "user://meta_progress.json"
const SAVE_VERSION := 2
## 改名前的 Windows 用户数据目录；首次启动时自动搬运主存档。
const LEGACY_USER_DIR_NAMES := ["永昌堡：守城 Roguelite", "永昌堡"]
## 战役章节顺序：必须按序通关，后一章才在选关界面开放。
const CHAPTER_ORDER := ["ch01", "ch02", "ch03"]
## 章节首通额外功勋：配合武库成本减半，三章打完可解锁大半节点。
const CHAPTER_CLEAR_MERIT := 30

var growth_points: int = 0
var total_growth: int = 0
var best_score: float = 0.0
var battles_played: int = 0
var victories: int = 0
var endless_runs: int = 0
var endless_best_time: float = 0.0
var endless_best_bosses: int = 0
var unlocked_tech: Array[String] = ["bow_tower", "cannon_tower", "firelance_tower", "sword", "spear", "bow", "firelance"]
var log_entries: Array = []
## 上一关结算后留给下一关开局的资源补给；进入下一关时消费一次。
var carry_stock: Dictionary = {"food": 0, "materials": 0, "gold": 0}
## 已通关的战役章节；只由战役胜利写入，无尽模式不计入。
var cleared_chapters: Array[String] = []
## 第二关升级后带进第三关的城池状态；第二关开局始终重置为基础版。
var city_progress: Dictionary = {}
var cheat_mode: bool = false
var qa_mode: bool = false
var flags: Dictionary = {}
var music_volume: float = 0.6
var sfx_volume: float = 0.8
var fullscreen: bool = false
var quality: String = "high"
## 玩家是否亲手改过画质；旧存档没有此标记，移动端首次加载会回到流畅档。
var quality_explicit: bool = false
var screen_shake: bool = true
var reduced_vfx: bool = false
var colorblind_mode: bool = false
var ui_scale: float = 1.0
var keybinds: Dictionary = {}
var borderless: bool = true
var resolution: String = "1600x900"
const RESOLUTION_MODES := ["1280x720", "1366x768", "1600x900", "1920x1080", "2560x1440", "3840x2160"]
var save_path_override: String = ""


func _ready() -> void:
	# 首次启动按硬件自动选择低/中/高；玩家手动改过后沿用其选择。
	quality = Platform.detect_quality_tier()
	reduced_vfx = Platform.prefers_reduced_vfx()
	load_meta()
	if OS.is_debug_build():
		print("[画质] 自动检测=%s 当前=%s 手动固定=%s" % [
			Platform.detect_quality_tier(), quality, str(quality_explicit),
		])
	if get_window() != null:
		# 掌机 800×600；手机按画质档切换 720p/810p/900p。
		Platform.apply_display_profile(get_window(), quality)
		var target_scale := maxf(ui_scale, Platform.mobile_ui_scale())
		if not Platform.is_handheld():
			get_window().content_scale_factor = clampf(target_scale, 1.0, 1.3)
		apply_window_mode()


## 启动即无边框窗口（铺满当前屏幕），避免鼠标移出窗口后丢失攻击方向。
func apply_window_mode() -> void:
	if OS.has_feature("mobile") or Platform.is_mobile():
		return
	if DisplayServer.get_name() == "headless":
		return
	var has_cli_resolution := "--resolution" in OS.get_cmdline_args()
	if fullscreen:
		DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, false)
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, borderless)
	if has_cli_resolution:
		return
	if borderless:
		var screen := DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
		DisplayServer.window_set_size(screen)
		DisplayServer.window_set_position(Vector2i.ZERO)
	elif resolution != "":
		var parts := resolution.split("x")
		if parts.size() == 2:
			var screen := DisplayServer.screen_get_size(DisplayServer.window_get_current_screen())
			var target := Vector2i(int(parts[0]), int(parts[1]))
			if screen.x > 0 and screen.y > 0:
				target = target.min(screen)
			DisplayServer.window_set_size(target)
			if screen.x > 0 and screen.y > 0:
				DisplayServer.window_set_position((screen - target) / 2)


func _migrate_legacy_save(path: String) -> void:
	if save_path_override != "" or FileAccess.file_exists(path):
		return
	var parent := OS.get_user_data_dir().get_base_dir()
	for legacy_name: String in LEGACY_USER_DIR_NAMES:
		var legacy_path := parent.path_join(legacy_name).path_join("meta_progress.json")
		if not FileAccess.file_exists(legacy_path):
			continue
		var text := FileAccess.get_file_as_string(legacy_path)
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file != null:
			file.store_string(text)
			file.close()
			push_warning("已迁移旧版存档：%s" % legacy_path)
		return


func _default_city_progress() -> Dictionary:
	return {
		"levels": {"farm": 1, "logging": 1, "trade": 1},
		"wall_material": "earth",
		"tower_attacks": ["", "", "", ""],
		"tower_defenses": ["earth", "earth", "earth", "earth"],
	}


func load_meta() -> void:
	city_progress = _default_city_progress()
	var path := save_path_override if save_path_override != "" else SAVE_PATH
	_migrate_legacy_save(path)
	var text := ""
	if FileAccess.file_exists(path):
		text = FileAccess.get_file_as_string(path)
	var parsed: Variant = _parse_save(text)
	if not (parsed is Dictionary):
		var backup_path := path + ".bak"
		if FileAccess.file_exists(backup_path):
			parsed = _parse_save(FileAccess.get_file_as_string(backup_path))
	if not (parsed is Dictionary):
		if text != "":
			push_warning("局外存档损坏，使用默认值")
		return
	var save: Dictionary = _migrate_save(parsed)
	growth_points = int(save.get("growth_points", 0))
	total_growth = int(save.get("total_growth", 0))
	best_score = float(save.get("best_score", 0.0))
	battles_played = int(save.get("battles_played", 0))
	victories = int(save.get("victories", 0))
	endless_runs = maxi(0, int(save.get("endless_runs", 0)))
	endless_best_time = maxf(0.0, float(save.get("endless_best_time", 0.0)))
	endless_best_bosses = maxi(0, int(save.get("endless_best_bosses", 0)))
	music_volume = clampf(float(save.get("music_volume", 0.6)), 0.0, 1.0)
	sfx_volume = clampf(float(save.get("sfx_volume", 0.8)), 0.0, 1.0)
	fullscreen = bool(save.get("fullscreen", false))
	quality = String(save.get("quality", Platform.detect_quality_tier()))
	quality_explicit = bool(save.get("quality_explicit", false))
	if quality == "auto" or not Platform.QUALITY_TIERS.has(quality):
		quality = Platform.detect_quality_tier()
		quality_explicit = false
	if not quality_explicit:
		quality = Platform.detect_quality_tier()
	cheat_mode = bool(save.get("cheat_mode", false))
	screen_shake = bool(save.get("screen_shake", true))
	reduced_vfx = bool(save.get("reduced_vfx", Platform.prefers_reduced_vfx()))
	colorblind_mode = bool(save.get("colorblind_mode", false))
	borderless = bool(save.get("borderless", true))
	ui_scale = clampf(float(save.get("ui_scale", 1.0)), 1.0, 1.3)
	resolution = String(save.get("resolution", "1600x900"))
	var stored_keys: Variant = save.get("keybinds", {})
	keybinds = stored_keys.duplicate() if stored_keys is Dictionary else {}
	var stored_flags: Variant = save.get("flags", {})
	if stored_flags is Dictionary:
		flags = stored_flags.duplicate()
	var stored_carry: Variant = save.get("carry_stock", {})
	carry_stock = {"food": 0, "materials": 0, "gold": 0}
	if stored_carry is Dictionary:
		for key: String in ["food", "materials", "gold"]:
			carry_stock[key] = maxi(0, int(stored_carry.get(key, 0)))
	var stored_city: Variant = save.get("city_progress", {})
	if stored_city is Dictionary:
		city_progress = _default_city_progress()
		var stored_levels: Variant = stored_city.get("levels", {})
		if stored_levels is Dictionary:
			for key: String in ["farm", "logging", "trade"]:
				city_progress["levels"][key] = maxi(1, int(stored_levels.get(key, 1)))
		city_progress["wall_material"] = String(stored_city.get("wall_material", "earth"))
		if not ["earth", "wood", "stone"].has(String(city_progress["wall_material"])):
			city_progress["wall_material"] = "earth"
		var attacks: Variant = stored_city.get("tower_attacks", [])
		if attacks is Array:
			for i in mini(4, attacks.size()):
				var attack := String(attacks[i])
				if attack == "stone_tower":
					attack = "spear_tower"
				city_progress["tower_attacks"][i] = attack
		var defenses: Variant = stored_city.get("tower_defenses", [])
		if defenses is Array:
			for i in mini(4, defenses.size()):
				city_progress["tower_defenses"][i] = String(defenses[i])
	var tech: Variant = save.get("unlocked_tech", [])
	if tech is Array:
		unlocked_tech.clear()
		for item: Variant in tech:
			unlocked_tech.append(String(item))
	cleared_chapters.clear()
	var cleared: Variant = save.get("cleared_chapters", [])
	if cleared is Array:
		for item: Variant in cleared:
			var chapter_id := String(item)
			if CHAPTER_ORDER.has(chapter_id) and not cleared_chapters.has(chapter_id):
				cleared_chapters.append(chapter_id)


## 把旧版存档补齐到当前结构。只做安全归一化，不凭空增加玩家进度。
func _migrate_save(raw: Dictionary) -> Dictionary:
	var save := raw.duplicate(true)
	var version := int(save.get("version", 0))
	if version < 2:
		# v0/v1：缺少年级字段时给安全默认值；旧塔型 stone_tower 迁移到 spear_tower。
		if not (save.get("carry_stock", null) is Dictionary):
			save["carry_stock"] = {"food": 0, "materials": 0, "gold": 0}
		if not (save.get("city_progress", null) is Dictionary):
			save["city_progress"] = _default_city_progress()
		if not (save.get("flags", null) is Dictionary):
			save["flags"] = {}
	var quality := String(save.get("quality", Platform.detect_quality_tier()))
	if not Platform.QUALITY_TIERS.has(quality):
		save["quality"] = Platform.detect_quality_tier()
	var resolution := String(save.get("resolution", "1600x900"))
	if not RESOLUTION_MODES.has(resolution):
		save["resolution"] = "1600x900"
	save["music_volume"] = clampf(float(save.get("music_volume", 0.6)), 0.0, 1.0)
	save["sfx_volume"] = clampf(float(save.get("sfx_volume", 0.8)), 0.0, 1.0)
	save["ui_scale"] = clampf(float(save.get("ui_scale", 1.0)), 1.0, 1.3)
	save["borderless"] = bool(save.get("borderless", true))
	if not (save.get("keybinds", null) is Dictionary):
		save["keybinds"] = {}
	save["growth_points"] = maxi(0, int(save.get("growth_points", 0)))
	save["total_growth"] = maxi(0, int(save.get("total_growth", 0)))
	save["battles_played"] = maxi(0, int(save.get("battles_played", 0)))
	save["victories"] = mini(maxi(0, int(save.get("victories", 0))), int(save["battles_played"]))
	save["endless_runs"] = maxi(0, int(save.get("endless_runs", 0)))
	save["endless_best_time"] = maxf(0.0, float(save.get("endless_best_time", 0.0)))
	save["endless_best_bosses"] = maxi(0, int(save.get("endless_best_bosses", 0)))
	var carry_variant: Variant = save.get("carry_stock", {})
	var carry: Dictionary = carry_variant if carry_variant is Dictionary else {}
	for key: String in ["food", "materials", "gold"]:
		carry[key] = maxi(0, int(carry.get(key, 0)))
	save["carry_stock"] = carry
	var city_variant: Variant = save.get("city_progress", {})
	var city: Dictionary = city_variant if city_variant is Dictionary else {}
	var levels_variant: Variant = city.get("levels", {})
	var levels: Dictionary = levels_variant if levels_variant is Dictionary else {}
	for key: String in ["farm", "logging", "trade"]:
		levels[key] = maxi(1, int(levels.get(key, 1)))
	city["levels"] = levels
	var wall := String(city.get("wall_material", "earth"))
	city["wall_material"] = wall if ["earth", "wood", "stone"].has(wall) else "earth"
	var attacks_variant: Variant = city.get("tower_attacks", [])
	var defenses_variant: Variant = city.get("tower_defenses", [])
	var attacks: Array = attacks_variant if attacks_variant is Array else []
	var defenses: Array = defenses_variant if defenses_variant is Array else []
	var normalized_attacks: Array[String] = ["", "", "", ""]
	var normalized_defenses: Array[String] = ["earth", "earth", "earth", "earth"]
	for i in 4:
		if i < attacks.size():
			var attack := String(attacks[i])
			normalized_attacks[i] = "spear_tower" if attack == "stone_tower" else attack
		if i < defenses.size():
			var defense := String(defenses[i])
			normalized_defenses[i] = defense if ["earth", "wood", "stone"].has(defense) else "earth"
	city["tower_attacks"] = normalized_attacks
	city["tower_defenses"] = normalized_defenses
	save["city_progress"] = city
	var tech: Variant = save.get("unlocked_tech", [])
	if not (tech is Array):
		save["unlocked_tech"] = []
	else:
		var cleaned: Array[String] = []
		for item: Variant in tech:
			var tech_id := String(item)
			if tech_id != "" and not cleaned.has(tech_id):
				cleaned.append(tech_id)
		save["unlocked_tech"] = cleaned
	var cleared_variant: Variant = save.get("cleared_chapters", [])
	var cleared: Array[String] = []
	if cleared_variant is Array:
		for item: Variant in cleared_variant:
			var chapter_id := String(item)
			if CHAPTER_ORDER.has(chapter_id) and not cleared.has(chapter_id):
				cleared.append(chapter_id)
	save["cleared_chapters"] = cleared
	save["version"] = SAVE_VERSION
	return save


func _parse_save(text: String) -> Variant:
	if text == "":
		return null
	var parser := JSON.new()
	if parser.parse(text) != OK:
		return null
	return parser.data


func save_meta() -> void:
	if qa_mode:
		return
	var payload := {
		"version": SAVE_VERSION,
		"growth_points": growth_points,
		"total_growth": total_growth,
		"best_score": best_score,
		"battles_played": battles_played,
		"victories": victories,
		"endless_runs": endless_runs,
		"endless_best_time": endless_best_time,
		"endless_best_bosses": endless_best_bosses,
		"unlocked_tech": unlocked_tech,
		"cleared_chapters": cleared_chapters,
		"flags": flags,
		"carry_stock": carry_stock,
		"city_progress": city_progress,
		"music_volume": music_volume,
		"sfx_volume": sfx_volume,
		"fullscreen": fullscreen,
		"quality": quality,
		"quality_explicit": quality_explicit,
		"cheat_mode": cheat_mode,
		"screen_shake": screen_shake,
		"reduced_vfx": reduced_vfx,
		"colorblind_mode": colorblind_mode,
		"borderless": borderless,
		"ui_scale": ui_scale,
		"keybinds": keybinds,
		"resolution": resolution,
	}
	var path := save_path_override if save_path_override != "" else SAVE_PATH
	var temp_path := path + ".tmp"
	var file := FileAccess.open(temp_path, FileAccess.WRITE)
	if file == null:
		push_error("无法写入存档: %s" % temp_path)
		return
	file.store_string(JSON.stringify(payload, "	"))
	file.close()
	if FileAccess.file_exists(path):
		DirAccess.copy_absolute(path, path + ".bak")
	DirAccess.rename_absolute(temp_path, path)
	changed.emit()


func grant_battle_result(score: float, growth: int, victory: bool, supply: Dictionary = {}) -> void:
	growth_points += maxi(growth, 0)
	total_growth += maxi(growth, 0)
	battles_played += 1
	if victory:
		victories += 1
	if not cheat_mode:
		best_score = maxf(best_score, score)
	for key: String in ["food", "materials", "gold"]:
		carry_stock[key] = maxi(0, int(carry_stock.get(key, 0))) + maxi(0, int(supply.get(key, 0)))
	log_entries.append({
		"score": score,
		"growth": growth,
		"victory": victory,
		"supply": supply.duplicate(),
		"unix": int(Time.get_unix_time_from_system()),
	})
	if log_entries.size() > 30:
		log_entries.pop_front()
	save_meta()


## 无尽结算：只发封顶功勋，不写入战役胜场/最佳战绩，避免破坏常规成长平衡。
func grant_endless_result(growth: int, elapsed: float, bosses: int) -> void:
	var cap := int(Content.endless().get("endless_params", {}).get("merit_cap", 60))
	var reward := mini(maxi(0, cap), maxi(0, growth))
	growth_points += reward
	total_growth += reward
	endless_runs += 1
	endless_best_time = maxf(endless_best_time, maxf(0.0, elapsed))
	endless_best_bosses = maxi(endless_best_bosses, maxi(0, bosses))
	log_entries.append({
		"mode": "endless",
		"growth": reward,
		"elapsed": maxf(0.0, elapsed),
		"bosses": maxi(0, bosses),
		"unix": int(Time.get_unix_time_from_system()),
	})
	if log_entries.size() > 30:
		log_entries.pop_front()
	save_meta()


## 进入下一关时调用：把上一关补给并入库存，并清零。
func consume_carry_stock() -> Dictionary:
	var result := carry_stock.duplicate()
	carry_stock = {"food": 0, "materials": 0, "gold": 0}
	if result.get("food", 0) != 0 or result.get("materials", 0) != 0 or result.get("gold", 0) != 0:
		save_meta()
	return result


func reset_city_progress() -> void:
	city_progress = _default_city_progress()
	save_meta()


func record_city_progress() -> void:
	if Economy == null or Run == null:
		return
	city_progress = {
		"levels": {
			"farm": int(Economy.levels.get("farm", 1)),
			"logging": int(Economy.levels.get("logging", 1)),
			"trade": int(Economy.levels.get("trade", 1)),
		},
		"wall_material": String(Run.wall_material),
		"tower_attacks": Run.tower_slots.duplicate(),
		"tower_defenses": Run.tower_defenses.duplicate(),
	}
	save_meta()


func apply_city_progress() -> void:
	if Economy == null or Run == null:
		return
	var levels: Dictionary = city_progress.get("levels", {})
	for key: String in ["farm", "logging", "trade"]:
		Economy.levels[key] = maxi(1, int(levels.get(key, 1)))
	Economy._refresh_town_level()
	Run.wall_material = String(city_progress.get("wall_material", "earth"))
	# P1-21：每关塔位重新从空塔基开始；不把上一关的塔型带进下一关。


func growth_bonus() -> float:
	var cfg: Dictionary = Content.balance.get("growth", {})
	var cap := int(cfg.get("max_points_for_bonus", 60))
	var per_point := float(cfg.get("reserve_bonus_per_point", 0.012))
	return minf(float(growth_points), float(cap)) * per_point


func start_bonus() -> float:
	var cfg: Dictionary = Content.balance.get("growth", {})
	var cap := int(cfg.get("max_points_for_bonus", 60))
	var per_point := float(cfg.get("start_bonus_per_point", 0.008))
	return minf(float(growth_points), float(cap)) * per_point


func clear_save() -> void:
	cheat_mode = false
	growth_points = 0
	total_growth = 0
	best_score = 0.0
	battles_played = 0
	victories = 0
	carry_stock = {"food": 0, "materials": 0, "gold": 0}
	city_progress = _default_city_progress()
	cleared_chapters.clear()
	log_entries.clear()
	save_meta()


## 返回某章的前置章节；第一章返回空串。
func chapter_previous(chapter_id: String) -> String:
	var index := CHAPTER_ORDER.find(chapter_id)
	if index <= 0:
		return ""
	return String(CHAPTER_ORDER[index - 1])


func is_chapter_cleared(chapter_id: String) -> bool:
	return cleared_chapters.has(chapter_id)


## 只在战役胜利后调用；重复记录不会产生副作用。
func mark_chapter_cleared(chapter_id: String) -> bool:
	if not CHAPTER_ORDER.has(chapter_id) or cleared_chapters.has(chapter_id):
		return false
	cleared_chapters.append(chapter_id)
	growth_points += CHAPTER_CLEAR_MERIT
	total_growth += CHAPTER_CLEAR_MERIT
	save_meta()
	return true


## 选关与开战共用的解锁判定：按序通关；演武模式（作弊模式）全章自由选择。
func is_chapter_unlocked(chapter_id: String) -> bool:
	if cheat_mode:
		return true
	var index := CHAPTER_ORDER.find(chapter_id)
	if index < 0:
		return false
	if bool(Content.chapter(chapter_id).get("locked", false)):
		return false
	if index == 0:
		return true
	return cleared_chapters.has(String(CHAPTER_ORDER[index - 1]))


## 结算页“下一关”入口：只有下一章已解锁才返回其 id。
func next_chapter_after(chapter_id: String) -> String:
	var index := CHAPTER_ORDER.find(chapter_id)
	if index < 0 or index + 1 >= CHAPTER_ORDER.size():
		return ""
	var candidate := String(CHAPTER_ORDER[index + 1])
	return candidate if is_chapter_unlocked(candidate) else ""


func is_unlocked(id: String) -> bool:
	return unlocked_tech.has(id)


func has_tech(id: String) -> bool:
	return Content.tech(id).is_empty() == false and unlocked_tech.has(id)


func unlock_tech(id: String) -> bool:
	var node: Dictionary = Content.tech(id)
	if node.is_empty() or has_tech(id):
		return false
	for requirement: Variant in node.get("requires", []):
		if not unlocked_tech.has(String(requirement)):
			return false
	var cost := int(node.get("cost", 0))
	if not cheat_mode:
		if growth_points < cost:
			return false
		growth_points -= cost
	unlocked_tech.append(id)
	save_meta()
	changed.emit()
	return true


func tech_bonuses() -> Dictionary:
	return tech_bonuses_for(unlocked_tech)


func tech_bonuses_for(tech_ids: Array) -> Dictionary:
	var result: Dictionary = {}
	for tech_id_value: Variant in tech_ids:
		var tech_id := String(tech_id_value)
		var node: Dictionary = Content.tech(tech_id)
		if node.is_empty():
			continue
		var effects: Dictionary = node.get("effects", {})
		for key: String in effects.keys():
			var value: Variant = effects[key]
			if value is Dictionary:
				var bucket: Dictionary = result.get(key, {})
				for sub_key: String in value.keys():
					bucket[sub_key] = float(bucket.get(sub_key, 0.0)) + float(value[sub_key])
				result[key] = bucket
			else:
				result[key] = float(result.get(key, 0.0)) + float(value)
	return result


func has_flag(flag_name: String) -> bool:
	return bool(flags.get(flag_name, false))


func set_flag(flag_name: String, value: bool = true) -> void:
	flags[flag_name] = value
	save_meta()
