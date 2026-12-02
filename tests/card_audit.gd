extends Node
## 卡牌机制审计：逐张应用 83 张卡，检查字段、流派标签、羁绊、互斥/前置/武器/塔限制与运行时错误。
## 运行：godot --headless --path . res://tests/card_audit.tscn

var passed: int = 0
var failed: int = 0
var battle: Node3D


func _ready() -> void:
	Meta.qa_mode = true
	Meta.cheat_mode = false
	Run.start(Content.chapter("ch01"), 90210)
	Economy.setup(Run.chapter, 0.0, 0.0)
	battle = load("res://scenes/battle/battle.tscn").instantiate()
	add_child(battle)
	await get_tree().process_frame
	battle.waves_enabled = false
	battle.enemy_alive_cap = 0
	battle.boss_director.spawned = true
	print("[卡牌] 开始 content")
	_audit_content()
	print("[卡牌] 开始 availability")
	await _audit_availability()
	print("[卡牌] 开始 bonds")
	_audit_bonds()
	print("[卡牌] 开始 apply_all")
	_audit_apply_all()
	print("[卡牌] 结束")
	print("卡牌审计：%d 通过，%d 失败" % [passed, failed])
	battle.queue_free()
	await get_tree().process_frame
	get_tree().quit(0 if failed == 0 else 1)


func _check(condition: bool, message: String) -> void:
	if condition:
		passed += 1
	else:
		failed += 1
		print("  [失败] " + message)


func _cards() -> Array:
	return Content.list_of("upgrades")


func _audit_content() -> void:
	var cards := _cards()
	_check(cards.size() == 83, "卡池 83 张（实际 %d）" % cards.size())
	var ids: Dictionary = {}
	var tag_counts: Dictionary = {}
	for entry: Variant in cards:
		if not (entry is Dictionary):
			_check(false, "卡牌不是字典")
			continue
		var card := entry as Dictionary
		var id := String(card.get("id", ""))
		_check(id != "" and not ids.has(id), "卡牌 id 唯一：" + id)
		ids[id] = true
		_check(String(card.get("name", "")) != "", id + " 有卡名")
		_check(String(card.get("desc", "")) != "", id + " 有描述")
		var tags: Array = card.get("tags", [])
		_check(not tags.is_empty(), id + " 至少一个流派标签")
		for tag: Variant in tags:
			var tag_id := String(tag)
			_check(tag_id in ["hunt", "control", "formation", "arsenal", "valor", "bastion", "blast"], id + " 标签合法：" + tag_id)
			tag_counts[tag_id] = int(tag_counts.get(tag_id, 0)) + 1
		var payoff := not (card.get("effects", {}) as Dictionary).is_empty() \
			or not (card.get("grants", {}) as Dictionary).is_empty() \
			or not (card.get("support", "") as String).is_empty() \
			or not (card.get("special", {}) as Dictionary).is_empty()
		_check(payoff, id + " 有实际机制（不是纯数值/空卡）")
	for tag: String in ["hunt", "control", "formation", "arsenal", "valor", "bastion", "blast"]:
		_check(int(tag_counts.get(tag, 0)) >= 4, "流派 %s 至少有 4 张卡可升满羁绊" % tag)
	print("[卡牌] 标签分布：%s" % str(tag_counts))


func _audit_availability() -> void:
	var cards := _cards()
	var weapons := ["sword", "spear", "bow", "firelance", "miaodao"]
	for entry: Variant in cards:
		if not (entry is Dictionary):
			continue
		var card := entry as Dictionary
		var id := String(card.get("id", ""))
		if card.has("requires_weapon"):
			var required := String(card["requires_weapon"])
			for weapon: String in weapons:
				Run.hero_weapon = weapon
				var available: bool = battle._card_available(card)
				if weapon == required:
					# 仍可能被 tags/requires_card/exclusive 阻挡；这里只保证不误杀。
					pass
				else:
					_check(not available, "%s 不应在 %s 下出现" % [id, weapon])
		if card.has("requires_tower"):
			var tower_id := String(card["requires_tower"])
			var tower: TowerSlot = battle.towers[0]
			var saved := String(tower.type_id)
			tower.type_id = ""
			_check(not battle._card_available(card), "%s 无对应塔型时不可抽" % id)
			tower.type_id = tower_id
			var saved_taken: Array = Run.taken_upgrades.duplicate(true)
			if card.has("requires_card"):
				Run.taken_upgrades.append({"id": String(card["requires_card"])})
			_check(battle._card_available(card), "%s 在对应塔型下可抽" % id)
			Run.taken_upgrades = saved_taken
			tower.type_id = saved
	# 每把武器都应有可用的战斗卡与战前卡
	for weapon: String in weapons:
		Run.hero_weapon = weapon
		var pool := Content.prep_combat_cards(weapon, String(Content.weapon(weapon).get("type", "melee")) == "ranged")
		_check(pool.size() >= 3, "%s 战前议事至少 3 张可选" % weapon)
	Run.hero_weapon = "sword"


func _audit_bonds() -> void:
	var by_tag: Dictionary = {}
	for entry: Variant in _cards():
		if entry is Dictionary:
			for tag: Variant in (entry as Dictionary).get("tags", []):
				var tag_key := String(tag)
				if not by_tag.has(tag_key):
					by_tag[tag_key] = []
				by_tag[tag_key].append(String((entry as Dictionary).get("id", "")))
	for tag: String in ["hunt", "control", "formation", "arsenal", "valor", "bastion", "blast"]:
		var picks: Array = by_tag.get(tag, [])
		_check(picks.size() >= 4, "羁绊 %s 有足够卡牌" % tag)
		if picks.size() < 4:
			continue
		Run.taken_upgrades.clear()
		Run.bond_levels.clear()
		for i in 4:
			Run.taken_upgrades.append({"id": picks[i]})
			Run.refresh_bonds()
		_check(Run.bond_level(tag) == 4, "%s 四张不同卡升到 4 级羁绊" % tag)
	# 同一张卡重复不应重复计数
	Run.taken_upgrades.clear()
	Run.bond_levels.clear()
	Run.taken_upgrades.append({"id": "hunt_mark"})
	Run.taken_upgrades.append({"id": "hunt_mark"})
	Run.refresh_bonds()
	_check(int(Run.card_tag_counts().get("hunt", 0)) == 1, "同一张卡重复不重复计流派")
	Run.taken_upgrades.clear()
	Run.bond_levels.clear()


func _audit_apply_all() -> void:
	var problems: Array[String] = []
	for entry: Variant in _cards():
		if not (entry is Dictionary):
			continue
		var card := entry as Dictionary
		Run.taken_upgrades.clear()
		Run.grants.clear()
		Run.modifiers.clear()
		Run.support_abilities.clear()
		Run.bond_levels.clear()
		Run.hero_bow_tier = 0
		Run.tower_bow_tier = 0
		Run.hero_weapon = String(card.get("requires_weapon", "sword"))
		if card.has("requires_tower"):
			battle.towers[0].type_id = String(card["requires_tower"])
		battle.apply_upgrade(card)
		var changed := not Run.grants.is_empty() or not Run.modifiers.is_empty() \
			or not Run.support_abilities.is_empty() or Run.hero_bow_tier > 0 \
			or Run.tower_bow_tier > 0
		if not changed:
			problems.append(String(card.get("id", "")))
		_check(Run.taken_upgrades.size() == 1, String(card.get("id", "")) + " 应用后进入已习战法")
	print("[卡牌] 应用后无状态变化的卡：%s" % str(problems))
	# 进化共鸣：满足卡牌组合后应获得进化 grant
	for entry: Variant in Content.list_of("evolutions"):
		if not (entry is Dictionary):
			continue
		var evo := entry as Dictionary
		Run.grants.clear()
		Run.taken_upgrades.clear()
		for req: Variant in evo.get("requires", []):
			Run.taken_upgrades.append({"id": String(req)})
		battle._check_evolutions()
		_check(Run.grants.has(String(evo.get("id", ""))), "进化 %s 满足条件后生效" % String(evo.get("id", "")))
	# 卡牌等级字段：当前抽卡排除已持有卡，max_level 实际不可达
	var dead_level: Array[String] = []
	for entry: Variant in _cards():
		if entry is Dictionary and int((entry as Dictionary).get("max_level", 1)) > 1:
			dead_level.append(String((entry as Dictionary).get("id", "")))
	if not dead_level.is_empty():
		print("[卡牌] 配置了 max_level>1 但当前不可重复抽取（Lv2/Lv3 未实现）：%d 张" % dead_level.size())
	Run.taken_upgrades.clear()
	Run.grants.clear()
	Run.modifiers.clear()
	Run.support_abilities.clear()
	Run.bond_levels.clear()
