extends Control
## 战前准备：不限时经营、产业与一键方案、招募与人海/精兵路线、塔型、英雄武器、整军议事。

const SPEEDS := [1.0, 4.0, 8.0]
const PREP_CARD_LIMIT := 3

var speed_mult: float = 4.0
var refresh_timer: float = 0.0
var modal_open: bool = false
var prep_cards_taken: int = 0

var resource_label: Label
var rate_label: Label
var strategy_label: Label
var industry_rows: Dictionary = {}
var recruit_rows: Dictionary = {}
var tower_labels: Array[Label] = []
var tower_buttons: Array = []
var weapon_buttons: Dictionary = {}
var weapon_desc_label: Label
var roster_label: Label
var wall_material_buttons: Dictionary = {}
var wall_material_label: Label
var card_button: Button
var speed_buttons: Array[Button] = []
var event_label: Label
var event_timer: float = 16.0
var toast_label: Label
var toast_left: float = 0.0


func _ready() -> void:
	UIKit.apply(self)
	AudioManager.play_music("prep")
	if not Run.started:
		Flow.to_chapter_select()
		return
	_build()
	_refresh()
	if not Meta.qa_mode and not Meta.has_flag("chapter_intro_" + Run.chapter_id):
		_show_chapter_intro(true)


func _build() -> void:
	UIKit.background(self, UIKit.COL_BG)
	UIKit.frame(self, 16)
	var margin := UIKit.margin(22)
	add_child(margin)
	UIKit.full_rect(margin)
	var root := UIKit.vbox(10)
	margin.add_child(root)

	# 顶部
	var header := UIKit.hbox(16)
	root.add_child(header)
	var title_box := UIKit.vbox(2)
	header.add_child(title_box)
	var title_row := UIKit.hbox(12)
	title_row.add_child(UIKit.title(String(Run.chapter.get("name", "章节")), 30, UIKit.COL_GOLD))
	if bool(Run.chapter.get("tutorial", false)):
		title_row.add_child(UIKit.label("序章演武 · 武备全开", 14, UIKit.COL_RED))
	title_row.add_child(UIKit.seal("备战", 38))
	title_box.add_child(title_row)
	title_box.add_child(UIKit.label(
		"%s ｜ %s" % [
			String(Run.chapter.get("era", "")),
			String(Run.chapter.get("season_note", "")),
		],
		14,
		UIKit.COL_MUTED
	))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(gap)
	header.add_child(UIKit.button("战役纪事", _show_chapter_intro, 120))
	header.add_child(UIKit.button("永昌志", func() -> void: CodexPanel.open(self), 120))
	header.add_child(UIKit.button("返回章节", _confirm_leave, 120))
	var start_button := UIKit.button("开始决战", _start_battle, 200)
	start_button.add_theme_font_size_override("font_size", UIKit.fs(20))
	header.add_child(start_button)

	# 资源条
	var res_panel := UIKit.panel()
	root.add_child(res_panel)
	var res_row := UIKit.hbox(16)
	res_panel.add_child(res_row)
	var res_box := UIKit.vbox(2)
	res_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	res_row.add_child(res_box)
	resource_label = UIKit.label("", 18)
	res_box.add_child(resource_label)
	rate_label = UIKit.label("", 14, UIKit.COL_MUTED)
	res_box.add_child(rate_label)
	event_label = UIKit.label("", 13, UIKit.COL_GOLD)
	res_box.add_child(event_label)
	var speed_box := UIKit.vbox(2)
	res_row.add_child(speed_box)
	speed_box.add_child(UIKit.label("经营快进", 13, UIKit.COL_MUTED))
	var speed_row := UIKit.hbox(4)
	speed_box.add_child(speed_row)
	for mult: float in SPEEDS:
		var b := UIKit.button("×%d" % int(mult), func() -> void: _set_speed(mult), 56)
		speed_buttons.append(b)
		speed_row.add_child(b)
	speed_box.add_child(UIKit.label("不限时，但资源总量有限", 12, UIKit.COL_MUTED))

	# 主体三栏
	var body := UIKit.hbox(12)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)

	var left := UIKit.panel()
	left.custom_minimum_size = Vector2(380, 0)
	body.add_child(left)
	var left_box := UIKit.vbox(6)
	left.add_child(left_box)
	left_box.add_child(UIKit.label("产业与一键运营方案", 18, UIKit.COL_GOLD))
	left_box.add_child(UIKit.label("先建产业，再选主攻产业作为“一键方案”，其余产业产出降低。", 13, UIKit.COL_MUTED))
	strategy_label = UIKit.label("", 14, UIKit.COL_BLUE)
	left_box.add_child(strategy_label)
	left_box.add_child(UIKit.hsep())
	for entry: Variant in Content.list_of("industries"):
		if not (entry is Dictionary):
			continue
		left_box.add_child(_make_industry_row(entry))

	var middle := UIKit.panel()
	middle.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(middle)
	var mid_box := UIKit.vbox(6)
	middle.add_child(mid_box)
	mid_box.add_child(UIKit.label("兵营招募（战前自由招募，开战后不可补兵）", 18, UIKit.COL_GOLD))
	var hint_panel := UIKit.panel(UIKit.COL_PANEL_LIGHT)
	var hint_box := UIKit.vbox(4)
	hint_panel.add_child(hint_box)
	hint_box.add_child(UIKit.label("首局三步：招长枪 → 招弓手 → 选武器，然后开始决战。", 13, UIKit.COL_GOLD))
	var hint_row := UIKit.hbox(8)
	hint_box.add_child(hint_row)
	hint_row.add_child(UIKit.button("一键推荐编成", _recommend_build, 150))
	hint_row.add_child(UIKit.label("长枪 10（人海）+ 弓手 8（精兵）+ 盾刀", 12, UIKit.COL_MUTED))
	mid_box.add_child(hint_panel)
	roster_label = UIKit.label("", 14, UIKit.COL_BLUE)
	mid_box.add_child(roster_label)
	mid_box.add_child(UIKit.label("同一基础兵种可独立选择人海或精兵路线；路线在开战前锁定。", 13, UIKit.COL_MUTED))
	mid_box.add_child(UIKit.hsep())
	for entry: Variant in Content.list_of("units"):
		if entry is Dictionary:
			mid_box.add_child(_make_recruit_row(entry))
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid_box.add_child(fill)
	card_button = UIKit.button("整军议事（战前三选一，剩余 3 次）", _open_prep_cards, 0)
	mid_box.add_child(card_button)

	var right := UIKit.panel()
	right.custom_minimum_size = Vector2(400, 0)
	body.add_child(right)
	var right_box := UIKit.vbox(6)
	right.add_child(right_box)
	right_box.add_child(UIKit.label("城防塔型与主武器", 18, UIKit.COL_GOLD))
	right_box.add_child(UIKit.label("塔位固定，战前建造和逐级升级立即生效。", 13, UIKit.COL_MUTED))
	wall_material_label = UIKit.label("", 13, UIKit.COL_GOLD)
	right_box.add_child(wall_material_label)
	var wall_row := UIKit.hbox(4)
	right_box.add_child(wall_row)
	for entry: Array in [["earth", "一级土墙"], ["wood", "二级木墙"], ["stone", "三级石墙"]]:
		var material_id := String(entry[0])
		var b := UIKit.button(String(entry[1]), func() -> void:
			if Run.wall_next_material() != material_id:
				_show_toast("城墙需按土 → 木 → 石逐级升级")
				return
			if Run.upgrade_wall():
				_refresh()
				_show_toast("已升级为 %s，开战城防上限 %d" % [Run.wall_material_label(), int(Run.wall_max_hp_for(Run.chapter))])
			else:
				_show_toast("资源不足，无法升级城墙")
		, 0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		wall_material_buttons[material_id] = b
		wall_row.add_child(b)
	right_box.add_child(UIKit.hsep())
	for i in Run.tower_slots.size():
		right_box.add_child(_make_tower_row(i))
	right_box.add_child(UIKit.hsep())
	right_box.add_child(UIKit.label("主武器（本局不可更换）", 16))
	var weapon_row := UIKit.hbox(6)
	right_box.add_child(weapon_row)
	for entry: Variant in Content.list_of("weapons"):
		if entry is Dictionary:
			var weapon_id := String(entry.get("id", ""))
			var b := UIKit.button(String(entry.get("name", weapon_id)), func() -> void: _set_weapon(weapon_id), 0)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			weapon_buttons[weapon_id] = b
			weapon_row.add_child(b)
	var weapon_desc := UIKit.label("", 13, UIKit.COL_MUTED)
	weapon_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	weapon_desc_label = weapon_desc
	right_box.add_child(weapon_desc)
	var fill2 := Control.new()
	fill2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right_box.add_child(fill2)
	right_box.add_child(UIKit.label("提示：修缮城防无冷却但耗材颇多；城砖自愈需在永昌武库研习。", 12, UIKit.COL_MUTED))

	toast_label = UIKit.label("", 15, UIKit.COL_GOLD)
	root.add_child(toast_label)

	_set_speed(speed_mult)
	_update_weapon_desc()


func _make_industry_row(entry: Dictionary) -> Control:
	var industry_id := String(entry.get("id", ""))
	var box := UIKit.vbox(3)
	var label := UIKit.label("", 14)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(label)
	var row := UIKit.hbox(6)
	box.add_child(row)
	var collect_button := UIKit.button("收取", func() -> void:
		var result := Economy.collect_industry(industry_id)
		if result.is_empty():
			_show_toast("本关已收取，或储量不足")
		else:
			_show_toast("收取 %s：+%d" % [
				String(Economy.RES_NAMES.get(String(result.get("resource", "")), "资源")),
				int(round(float(result.get("gained", 0.0)))),
			])
		_refresh()
	, 88)
	row.add_child(collect_button)
	var policy_button := UIKit.button("一键方案", func() -> void:
		Economy.set_policy(industry_id)
		_refresh()
	, 96)
	row.add_child(policy_button)
	var upgrade_button := UIKit.button("升级", func() -> void:
		if Economy.upgrade_industry(industry_id):
			_refresh()
		else:
			_show_toast("升级失败：资源不足或已达上限")
	, 0)
	upgrade_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(upgrade_button)
	industry_rows[industry_id] = {"label": label, "collect": collect_button, "policy": policy_button, "upgrade": upgrade_button}
	return box


func _refresh_wall_material() -> void:
	if wall_material_label != null:
		wall_material_label.text = "%s · 开战城防上限 %d" % [Run.wall_material_label(), int(Run.wall_max_hp_for(Run.chapter))]
	var next := Run.wall_next_material()
	for key: String in wall_material_buttons.keys():
		var button: Button = wall_material_buttons[key]
		button.disabled = key != next or not Run.can_upgrade_wall()
		button.modulate = Color(1.0, 0.88, 0.55) if key == Run.wall_material else Color.WHITE
		button.tooltip_text = ""
		if key == next:
			button.tooltip_text = "城防 %d → %d · %s" % [
				int(Run.wall_max_hp_for(Run.chapter)),
				int(Run.wall_max_hp_for(Run.chapter, key)),
				UIKit.cost_text(Run.wall_upgrade_cost()),
			]


func _make_recruit_row(entry: Dictionary) -> Control:
	var unit_id := String(entry.get("id", ""))
	var panel := UIKit.panel(UIKit.COL_PANEL_LIGHT)
	var box := UIKit.vbox(4)
	panel.add_child(box)
	var top_row := UIKit.hbox(6)
	box.add_child(top_row)
	var label := UIKit.label("", 15)
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	top_row.add_child(label)
	var tier_button := UIKit.button("", func() -> void:
		var order := ["militia", "soldier", "elite"]
		var current := Run.tier_of(unit_id)
		var next_tier: String = String(order[(order.find(current) + 1) % order.size()])
		if not Run.set_tier(unit_id, next_tier):
			_show_toast("该兵种已有兵力，档次已锁定；如需改档请先减少到 0 人")
			return
		_refresh()
	, 82)
	top_row.add_child(tier_button)
	var route_button := UIKit.button("", func() -> void:
		var next_route := "elite" if Run.route_of(unit_id) == "horde" else "horde"
		if not Run.set_route(unit_id, next_route):
			_show_toast("该兵种已有兵力，路线已锁定；如需改线请先减少到 0 人")
			return
		_refresh()
	, 104)
	top_row.add_child(route_button)
	var add_one := UIKit.button("+1", func() -> void: _recruit(unit_id, 1), 70)
	top_row.add_child(add_one)
	var add_five := UIKit.button("募 5", func() -> void: _recruit(unit_id, 5), 78)
	add_five.tooltip_text = "一次招募 5 名；受兵力上限与资源限制"
	top_row.add_child(add_five)
	recruit_rows[unit_id] = {"label": label, "route": route_button, "tier": tier_button, "add1": add_one, "add5": add_five}
	return panel


func _make_tower_row(index: int) -> Control:
	var row := UIKit.hbox(6)
	var label := UIKit.label("", 14)
	label.custom_minimum_size = Vector2(118, 0)
	row.add_child(label)
	tower_labels.append(label)
	var buttons: Array[Button] = []
	for type_id: String in Run.TOWER_ATTACK_ORDER:
		var b := UIKit.button(_tower_short_name(type_id), func() -> void: _set_tower(index, type_id), 0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", UIKit.fs(13))
		row.add_child(b)
		buttons.append(b)
	tower_buttons.append(buttons)
	return row


func _tower_short_name(type_id: String) -> String:
	match type_id:
		"spear_tower":
			return "弓箭"
		"bow_tower":
			return "弩箭"
		"cannon_tower":
			return "大炮"
		_:
			return type_id


func _process(delta: float) -> void:
	if modal_open:
		return
	var step := delta * speed_mult
	Economy.production_tick(step)
	if not Run.event_queue.is_empty():
		event_timer -= step
		if event_timer <= 0.0:
			_trigger_event()
			return
	refresh_timer -= delta
	if refresh_timer <= 0.0:
		refresh_timer = 0.2
		_refresh()


func _refresh() -> void:
	_refresh_wall_material()
	resource_label.text = "粮 ∞ ｜ 材 ∞ ｜ 金 ∞" if Meta.cheat_mode else UIKit.format_resources(Economy.stock, Economy.reserves)
	rate_label.text = "本关资源在产能建筑中收取一次，不随时间增长 ｜ 储量剩余 %d%% ｜ 聚落 Lv.%d（+%d%%）" % [
		int(round(Economy.reserve_ratio() * 100.0)),
		Economy.town_level,
		int(round(Economy.town_bonus() * 100.0)),
	]
	var policy_name := String(Content.industry(Economy.policy).get("name", Economy.policy))
	strategy_label.text = "当前一键方案：%s（本产业 ×1.5，其余 ×0.8）" % policy_name

	for entry: Variant in Content.list_of("industries"):
		if not (entry is Dictionary):
			continue
		var industry_id := String(entry.get("id", ""))
		var data: Dictionary = industry_rows.get(industry_id, {})
		if data.is_empty():
			continue
		var level := int(Economy.levels.get(industry_id, 0))
		var cost := Economy.industry_cost(industry_id)
		var is_policy := Economy.policy == industry_id
		var collect_amount := int(round(Economy.collection_amount(industry_id)))
		var collected_text := "已收取" if Economy.is_collected(industry_id) else "待收取 +%d" % collect_amount
		(data["label"] as Label).text = "%s  Lv%d  %s  %s" % [
			String(entry.get("name", industry_id)),
			level,
			collected_text,
			"（当前方案）" if is_policy else "",
		]
		(data["label"] as Label).add_theme_color_override("font_color", UIKit.COL_GOLD if is_policy else UIKit.COL_TEXT)
		(data["collect"] as Button).disabled = Economy.is_collected(industry_id) or collect_amount <= 0
		(data["policy"] as Button).disabled = is_policy
		var up_btn: Button = data["upgrade"]
		up_btn.text = "满级" if level >= int(Content.balance_value("industries.max_level", 5)) else "升级 " + UIKit.cost_text(cost)
		up_btn.disabled = level >= int(Content.balance_value("industries.max_level", 5)) or not Economy.can_afford(cost)

	roster_label.text = "已招募 %d / %d 人（战前可自由调整；开战后不能补兵）" % [Run.total_units(), Run.capacity()]
	for entry: Variant in Content.list_of("units"):
		if not (entry is Dictionary):
			continue
		var unit_id := String(entry.get("id", ""))
		var data: Dictionary = recruit_rows.get(unit_id, {})
		if data.is_empty():
			continue
		var route := Run.route_of(unit_id)
		var route_cfg: Dictionary = Content.balance.get("routes", {}).get(route, {})
		var cost := Run.unit_cost(unit_id)
		var count := Run.count_of(unit_id)
		var space := Run.capacity() - Run.total_units()
		(data["label"] as Label).text = "%s ×%d ｜ %s ｜ 单价 %s" % [
			String(entry.get("name", unit_id)),
			count,
			String(route_cfg.get("name", route)),
			UIKit.cost_text(cost),
		]
		var tier_name := String(Content.balance.get("tiers", {}).get(Run.tier_of(unit_id), {}).get("name", Run.tier_of(unit_id)))
		(data["tier"] as Button).text = "档：%s" % tier_name
		(data["tier"] as Button).disabled = not Run.can_change_tier(unit_id)
		var locked := not Run.can_change_route(unit_id)
		(data["route"] as Button).text = "路线：%s%s" % [
			String(route_cfg.get("name", route)),
			"（锁定）" if locked else "",
		]
		(data["route"] as Button).disabled = locked
		(data["add1"] as Button).disabled = space < 1 or not Economy.can_afford(cost)
		if data.has("add5"):
			(data["add5"] as Button).disabled = space < 5 or not Economy.can_afford(Run.total_cost_for(unit_id, route, 5))

	for i in tower_labels.size():
		if i >= Run.tower_slots.size():
			continue
		var current := Run.tower_attack(i)
		var next: String = Run.TOWER_ATTACK_ORDER[0] if current == "" else Run.tower_attack_next(i)
		var current_name := String(Content.tower(current).get("name", "空塔基"))
		tower_labels[i].text = "塔位%d %s" % [i + 1, current_name]
		for j in tower_buttons[i].size():
			var type_id: String = Run.TOWER_ATTACK_ORDER[j]
			var b: Button = tower_buttons[i][j]
			b.disabled = true
			if type_id == next:
				var cost: Dictionary = Content.tower(type_id).get("cost", {}) if current == "" else Run.tower_attack_upgrade_cost(i)
				b.text = "%s %s" % [_tower_short_name(type_id), UIKit.cost_text(cost)]
				b.disabled = not Economy.can_afford(cost)
			else:
				b.text = _tower_short_name(type_id)

	for weapon_id: String in weapon_buttons.keys():
		var b: Button = weapon_buttons[weapon_id]
		b.disabled = weapon_id == Run.hero_weapon

	if Run.event_queue.is_empty():
		event_label.text = "天灾：本局已无预警"
	else:
		event_label.text = "天灾预警：%s（约 %.0f 秒后）" % [
			String(Content.event(Run.event_queue[0]).get("name", "")),
			maxf(event_timer, 0.0),
		]
	card_button.text = "整军议事（战前三选一，剩余 %d 次）" % maxi(0, Run.prep_card_limit - prep_cards_taken)
	card_button.disabled = prep_cards_taken >= Run.prep_card_limit

	for i in speed_buttons.size():
		speed_buttons[i].disabled = is_equal_approx(speed_mult, SPEEDS[i])

	if toast_left > 0.0:
		toast_left -= 0.2
		toast_label.visible = toast_left > 0.0


func _set_speed(mult: float) -> void:
	speed_mult = mult
	_refresh()


func _update_weapon_desc() -> void:
	var weapon: Dictionary = Content.weapon(Run.hero_weapon)
	if weapon_desc_label != null:
		weapon_desc_label.text = String(weapon.get("desc", ""))


func _recruit(unit_id: String, amount: int) -> void:
	var space := Run.capacity() - Run.total_units()
	if amount > space:
		_show_toast("兵力上限不足：只能再招 %d 人" % maxi(space, 0))
		return
	var total := Run.total_cost_for(unit_id, Run.route_of(unit_id), amount)
	if not Economy.can_afford(total):
		_show_toast("资源不足：需要 " + UIKit.cost_text(total))
		return
	if not Economy.try_spend(total):
		_show_toast("资源不足")
		return
	if not Run.roster.has(unit_id):
		Run.roster[unit_id] = {"count": 0, "route": "horde"}
	Run.roster[unit_id]["count"] = int(Run.roster[unit_id].get("count", 0)) + amount
	_refresh()


func _set_tower(index: int, type_id: String) -> void:
	if index < 0 or index >= Run.tower_slots.size():
		return
	var current := Run.tower_attack(index)
	if current == type_id:
		return
	var next: String = Run.TOWER_ATTACK_ORDER[0] if current == "" else Run.tower_attack_next(index)
	if type_id != next:
		_show_toast("弓箭塔需先建，攻击路线只能逐级升级")
		return
	var updated := Run.build_tower(index, type_id) if current == "" else Run.upgrade_tower_attack(index)
	if not updated:
		_show_toast("资源不足，无法换装该塔型")
		return
	_refresh()


func _set_weapon(weapon_id: String) -> void:
	if Content.weapon(weapon_id).is_empty():
		return
	Run.hero_weapon = weapon_id
	_update_weapon_desc()
	_refresh()


func _open_prep_cards() -> void:
	if prep_cards_taken >= Run.prep_card_limit or modal_open:
		return
	var hero_ranged := String(Content.weapon(Run.hero_weapon).get("type", "melee")) == "ranged"
	var pool: Array = Content.prep_combat_cards(Run.hero_weapon, hero_ranged)
	if pool.is_empty():
		return
	var taken_ids: Array[String] = []
	for entry: Variant in Run.taken_upgrades:
		if entry is Dictionary:
			taken_ids.append(String(entry.get("id", "")))
	var available: Array = []
	for card: Variant in pool:
		if card is Dictionary and not taken_ids.has(String(card.get("id", ""))):
			available.append(card)
	pool = available
	if pool.is_empty():
		return
	var rng := Run.rng_tag("prep_%d" % prep_cards_taken)
	var picks: Array = []
	var remaining: Array = pool.duplicate()
	while picks.size() < 3 and not remaining.is_empty():
		var index := rng.randi_range(0, remaining.size() - 1)
		picks.append(remaining[index])
		remaining.remove_at(index)
	modal_open = true
	UpgradeOverlay.open(self, "整军议事 · 三选一", picks, _apply_prep_card)


func _apply_prep_card(card: Dictionary) -> void:
	var effects: Dictionary = card.get("effects", {})
	for key: String in effects.keys():
		if key == "recruit_discount" or key == "tower_discount":
			Run.grant(key, float(effects[key]))
			continue
		Run.add_modifier(key, float(effects[key]))
		if key == "reserve_bonus":
			Economy.add_reserve_bonus(float(effects[key]))
	var grants: Dictionary = card.get("grants", {})
	for key: String in grants.keys():
		Run.grant(key, grants[key])
	var stock_gain: Dictionary = card.get("stock_gain", {})
	for key: String in stock_gain.keys():
		Economy.add_resource(key, float(stock_gain[key]))
	prep_cards_taken += 1
	Run.prep_cards_taken = prep_cards_taken
	Run.taken_upgrades.append({
		"phase": "prep",
		"id": String(card.get("id", "")),
		"name": String(card.get("name", "")),
		"desc": String(card.get("desc", "")),
	})
	Run.refresh_bonds()
	modal_open = false
	_refresh()
	_show_toast("已获得：" + String(card.get("name", "")))
	AudioManager.play_sfx("upgrade", -4.0)


func _trigger_event() -> void:
	if Run.event_queue.is_empty():
		return
	var event: Dictionary = Content.event(Run.event_queue[0])
	if event.is_empty():
		Run.event_queue.pop_front()
		return
	_show_event_choice(event)


func _show_event_choice(event: Dictionary) -> void:
	modal_open = true
	var overlay := Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	UIKit.full_rect(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.74)
	overlay.add_child(dim)
	UIKit.full_rect(dim)
	var center := CenterContainer.new()
	overlay.add_child(center)
	UIKit.full_rect(center)
	var panel := UIKit.panel(UIKit.COL_PANEL_LIGHT)
	panel.custom_minimum_size = Vector2(640, 0)
	center.add_child(panel)
	var box := UIKit.vbox(8)
	panel.add_child(box)
	box.add_child(UIKit.label("天灾预警：" + String(event.get("name", "")), 26, UIKit.COL_RED))
	var warning := UIKit.label(String(event.get("warning", "")), 16)
	warning.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(warning)
	box.add_child(UIKit.label("选择应对方式（不选不会继续经营）：", 14, UIKit.COL_MUTED))
	for option: Variant in event.get("options", []):
		if option is Dictionary:
			var opt: Dictionary = option
			var cost: Dictionary = opt.get("cost", {})
			var label := String(opt.get("label", "应对"))
			if not cost.is_empty():
				label += "　" + UIKit.cost_text(cost)
			var button := UIKit.button(label, func() -> void: _resolve_event(event, opt, overlay), 0)
			button.disabled = not cost.is_empty() and not Economy.can_afford(cost)
			box.add_child(button)
			var desc := UIKit.label(String(opt.get("desc", "")), 13, UIKit.COL_MUTED)
			desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			box.add_child(desc)


func _resolve_event(event: Dictionary, option: Dictionary, overlay: Control) -> void:
	if not Economy.apply_event_option(option):
		_show_toast("资源不足，无法选择该应对")
		return
	overlay.queue_free()
	Run.event_queue.pop_front()
	Run.events_resolved += 1
	event_timer = 30.0
	modal_open = false
	_show_toast("已应对天灾：%s" % String(event.get("name", "")))
	_refresh()


func _show_chapter_intro(mark_seen: bool = false) -> void:
	var narrative: Dictionary = Content.chapter_narrative(Run.chapter_id)
	if narrative.is_empty():
		return
	if mark_seen:
		Meta.set_flag("chapter_intro_" + Run.chapter_id, true)
	modal_open = true
	var overlay := Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	UIKit.full_rect(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.74)
	overlay.add_child(dim)
	UIKit.full_rect(dim)
	var center := CenterContainer.new()
	overlay.add_child(center)
	UIKit.full_rect(center)
	var panel := UIKit.panel(UIKit.COL_PANEL_LIGHT)
	panel.custom_minimum_size = Vector2(780, 0)
	center.add_child(panel)
	var box := UIKit.vbox(10)
	panel.add_child(box)
	var wide_path := "res://assets/ui/chapters/%s_wide.png" % Run.chapter_id
	if ResourceLoader.exists(wide_path):
		var wide := TextureRect.new()
		wide.texture = load(wide_path) as Texture2D
		wide.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		wide.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		wide.custom_minimum_size = Vector2(0, 232)
		wide.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(wide)
	box.add_child(UIKit.label("战役纪事 · " + String(narrative.get("title", "")), 26, UIKit.COL_GOLD))
	var intro := UIKit.label(String(narrative.get("intro", "")), 17)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(intro)
	var disclaimer := UIKit.label(String(narrative.get("disclaimer", "")), 14, UIKit.COL_MUTED)
	disclaimer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(disclaimer)
	box.add_child(UIKit.button("整备出征", func() -> void:
		overlay.queue_free()
		modal_open = false
	, 180))


func _show_toast(text: String) -> void:
	toast_label.text = text
	toast_label.visible = true
	toast_left = 2.0


func _start_battle() -> void:
	if modal_open:
		return
	if Run.total_units() == 0:
		_confirm(
			"零友军出战？",
			"没有友军时，敌军会直接冲击城墙，失败风险很高。仍要开战吗？",
			func() -> void:
				Economy.collect_all()
				Flow.begin_battle()
		)
		return
	Economy.collect_all()
	Flow.begin_battle()


func _confirm_leave() -> void:
	if Run.total_units() == 0 and prep_cards_taken == 0:
		Flow.to_chapter_select()
		return
	_confirm(
		"离开备战？",
		"当前招募、塔型、主武器与已使用的整军议事都会丢失，无法撤销。",
		func() -> void: Flow.to_chapter_select()
	)


func _recommend_build() -> void:
	var plan := [
		{"id": "spear", "route": "horde", "count": 10},
		{"id": "archer", "route": "elite", "count": 8},
	]
	var total_cost := {}
	var additions := {}
	for item: Dictionary in plan:
		var unit_id := String(item["id"])
		var route := String(item["route"])
		var wanted := int(item["count"]) - Run.count_of(unit_id)
		if wanted <= 0:
			continue
		if not Run.can_change_route(unit_id):
			_show_toast("%s 已有兵力，路线已锁定" % String(Content.unit(unit_id).get("name", unit_id)))
			return
		additions[unit_id] = {"count": wanted, "route": route}
		var cost := Run.total_cost_for(unit_id, route, wanted)
		for key: String in cost.keys():
			total_cost[key] = int(total_cost.get(key, 0)) + int(cost[key])
	var needed := 0
	for unit_id: String in additions.keys():
		needed += int(additions[unit_id]["count"])
	if Run.total_units() + needed > Run.capacity():
		_show_toast("推荐编成超出兵力上限")
		return
	if not Economy.can_afford(total_cost):
		_show_toast("资源不足：推荐编成需要 " + UIKit.cost_text(total_cost))
		return
	if not Economy.try_spend(total_cost):
		return
	for unit_id: String in additions.keys():
		Run.set_route(unit_id, String(additions[unit_id]["route"]))
		Run.roster[unit_id]["count"] = Run.count_of(unit_id) + int(additions[unit_id]["count"])
	Run.hero_weapon = "sword"
	_update_weapon_desc()
	_refresh()
	_show_toast("已按推荐编成招募：长枪 10（人海）+ 弓手 8（精兵）")


func _confirm(title: String, body: String, on_yes: Callable) -> void:
	var overlay := Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	UIKit.full_rect(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	overlay.add_child(dim)
	UIKit.full_rect(dim)
	var center := CenterContainer.new()
	overlay.add_child(center)
	UIKit.full_rect(center)
	var panel := UIKit.panel(UIKit.COL_PANEL_LIGHT)
	center.add_child(panel)
	var box := UIKit.vbox(10)
	panel.add_child(box)
	box.add_child(UIKit.label(title, 24, UIKit.COL_GOLD))
	var text := UIKit.label(body, 16)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(460, 0)
	box.add_child(text)
	var row := UIKit.hbox(10)
	box.add_child(row)
	row.add_child(UIKit.button("确认", func() -> void:
		overlay.queue_free()
		on_yes.call()
	, 140))
	row.add_child(UIKit.button("取消", func() -> void: overlay.queue_free(), 140))
