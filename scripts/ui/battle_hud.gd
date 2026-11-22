class_name BattleHUD
extends Control
## 决战 HUD：资源、共享城防、倒计时、Boss、英雄状态、修复、塔型改造与强化三选一。

var battle: Node = null

var res_label: Label
var rate_label: Label
var wall_bar: ProgressBar
var wall_label: Label
var timer_label: Label
var stats_label: Label
var mode_label: Label
var strategy_button: Button
var repair_button: Button
var boss_panel: PanelContainer
var boss_bar: ProgressBar
var boss_label: Label
var hero_bar: ProgressBar
var hero_label: Label
var skill_label: Label
var dodge_label: Label
var secondary_label: Label
var revive_button: Button
var tower_labels: Array[Label] = []
var tower_buttons: Array = []
var overlay: Control
var card_box: HBoxContainer
var upgrade_title: Label
var toast_label: Label
var end_label: Label
var gate_marker: Label
var info_open: bool = false
var info_overlay: Control = null
var abandon_armed: bool = false
var abandon_button: Button = null
var narrative_panel: PanelContainer = null
var toast_left: float = 0.0
var _upgrade_callback: Callable = Callable()
var _reroll_callback: Callable = Callable()
var reroll_button: Button


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	UIKit.frame(self, 8)


func _build() -> void:
	var margin := UIKit.margin(14)
	add_child(margin)
	UIKit.full_rect(margin)
	var root := UIKit.vbox(8)
	margin.add_child(root)

	var top := UIKit.hbox(12)
	root.add_child(top)

	# 资源
	var res_panel := UIKit.panel()
	res_panel.custom_minimum_size = Vector2(560, 0)
	top.add_child(res_panel)
	var res_box := UIKit.vbox(4)
	res_panel.add_child(res_box)
	res_label = UIKit.label("", 17)
	res_box.add_child(res_label)
	rate_label = UIKit.label("", 14, UIKit.COL_MUTED)
	res_box.add_child(rate_label)

	# 城防
	var wall_panel := UIKit.panel()
	wall_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(wall_panel)
	var wall_box := UIKit.vbox(4)
	wall_panel.add_child(wall_box)
	var wall_row := UIKit.hbox(12)
	wall_box.add_child(wall_row)
	wall_label = UIKit.label("城防耐久", 17, UIKit.COL_TEXT)
	wall_row.add_child(wall_label)
	var gap1 := Control.new()
	gap1.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	wall_row.add_child(gap1)
	timer_label = UIKit.label("", 17, UIKit.COL_GOLD)
	wall_row.add_child(timer_label)
	wall_bar = UIKit.bar(UIKit.COL_RED, 20.0)
	wall_box.add_child(wall_bar)
	stats_label = UIKit.label("", 13, UIKit.COL_MUTED)
	wall_box.add_child(stats_label)

	boss_panel = UIKit.panel(UIKit.COL_PANEL)
	boss_panel.visible = false
	wall_box.add_child(boss_panel)
	var boss_box := UIKit.vbox(2)
	boss_panel.add_child(boss_box)
	boss_label = UIKit.label("主将", 14, Color(0.9, 0.55, 0.45))
	boss_box.add_child(boss_label)
	boss_bar = UIKit.bar(Color(0.72, 0.24, 0.2), 12.0)
	boss_box.add_child(boss_bar)

	# 模式与操作
	var mode_panel := UIKit.panel()
	mode_panel.custom_minimum_size = Vector2(270, 0)
	top.add_child(mode_panel)
	var mode_box := UIKit.vbox(6)
	mode_panel.add_child(mode_box)
	mode_label = UIKit.label("英雄模式 ×1.0", 17, UIKit.COL_GOLD)
	mode_box.add_child(mode_label)
	strategy_button = UIKit.button("切换战略模式 (Tab)", _toggle_strategy)
	mode_box.add_child(strategy_button)
	repair_button = UIKit.button("修复城防", _repair_wall)
	mode_box.add_child(repair_button)
	mode_box.add_child(UIKit.button("战况 / 暂停 (Esc)", toggle_info_panel))

	var expand := Control.new()
	expand.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(expand)

	var bottom := UIKit.hbox(12)
	root.add_child(bottom)

	# 英雄
	var hero_panel := UIKit.panel()
	hero_panel.custom_minimum_size = Vector2(420, 0)
	bottom.add_child(hero_panel)
	var hero_box := UIKit.vbox(4)
	hero_panel.add_child(hero_box)
	hero_label = UIKit.label("主将", 16)
	hero_box.add_child(hero_label)
	hero_bar = UIKit.bar(UIKit.COL_GREEN, 16.0)
	hero_box.add_child(hero_bar)
	var hero_state := UIKit.hbox(14)
	hero_box.add_child(hero_state)
	skill_label = UIKit.label("", 14, UIKit.COL_MUTED)
	hero_state.add_child(skill_label)
	dodge_label = UIKit.label("", 14, UIKit.COL_MUTED)
	hero_state.add_child(dodge_label)
	secondary_label = UIKit.label("", 14, UIKit.COL_MUTED)
	hero_state.add_child(secondary_label)
	revive_button = UIKit.button("快速复活", _revive_hero)
	revive_button.visible = false
	hero_state.add_child(revive_button)

	var gap2 := Control.new()
	gap2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bottom.add_child(gap2)

	# 塔位
	var tower_panel := UIKit.panel()
	tower_panel.custom_minimum_size = Vector2(520, 0)
	bottom.add_child(tower_panel)
	var tower_box := UIKit.vbox(4)
	tower_panel.add_child(tower_box)
	tower_box.add_child(UIKit.label("固定塔位（战中改造需付费并施工）", 14, UIKit.COL_MUTED))
	for i in 4:
		var row := UIKit.hbox(6)
		tower_box.add_child(row)
		var label := UIKit.label("塔位%d" % (i + 1), 13)
		label.custom_minimum_size = Vector2(190, 0)
		row.add_child(label)
		tower_labels.append(label)
		var buttons: Array[Button] = []
		for type_id: String in ["bow_tower", "cannon_tower", "firelance_tower"]:
			var b := UIKit.button(_tower_short_name(type_id), Callable(), 0)
			b.add_theme_font_size_override("font_size", 12)
			b.pressed.connect(func() -> void: _convert_tower(i, type_id))
			row.add_child(b)
			buttons.append(b)
		tower_buttons.append(buttons)

	gate_marker = UIKit.label("", 16, UIKit.COL_GOLD)
	gate_marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gate_marker.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	gate_marker.offset_left = -90
	gate_marker.offset_right = 90
	gate_marker.offset_top = -40
	gate_marker.offset_bottom = -12
	gate_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gate_marker.visible = false
	add_child(gate_marker)

	toast_label = UIKit.label("", 17, UIKit.COL_GOLD)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_label.visible = false
	root.add_child(toast_label)

	end_label = UIKit.label("", 40, UIKit.COL_GOLD)
	end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_label.visible = false
	root.add_child(end_label)

	# 强化三选一覆盖层
	overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.visible = false
	add_child(overlay)
	UIKit.full_rect(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	overlay.add_child(dim)
	UIKit.full_rect(dim)
	var center := CenterContainer.new()
	overlay.add_child(center)
	UIKit.full_rect(center)
	var up_panel := UIKit.panel(UIKit.COL_PANEL_LIGHT)
	center.add_child(up_panel)
	var up_box := UIKit.vbox(10)
	up_panel.add_child(up_box)
	upgrade_title = UIKit.label("战场强化 · 游戏已暂停", 26, UIKit.COL_GOLD)
	up_box.add_child(upgrade_title)
	card_box = UIKit.hbox(12)
	up_box.add_child(card_box)
	reroll_button = UIKit.button("换一批", func() -> void:
		if _reroll_callback.is_valid():
			_reroll_callback.call()
	, 200)
	reroll_button.visible = false
	up_box.add_child(reroll_button)


func _tower_short_name(type_id: String) -> String:
	match type_id:
		"bow_tower":
			return "弓弩"
		"cannon_tower":
			return "火炮"
		"firelance_tower":
			return "火铳"
		_:
			return type_id


func refresh() -> void:
	if battle == null or not is_instance_valid(battle):
		return
	var defense: DefenseService = battle.defense
	res_label.text = UIKit.format_resources(Economy.stock, Economy.reserves)
	var rates: Dictionary = Economy.rates_by_resource()
	var policy_name := String(Content.industry(Economy.policy).get("name", Economy.policy))
	rate_label.text = "产出  食 %.1f/s  材 %.1f/s  金 %.1f/s ｜ 方案：%s ｜ 储量剩余 %d%%" % [
		float(rates.get("food", 0.0)),
		float(rates.get("materials", 0.0)),
		float(rates.get("gold", 0.0)),
		policy_name,
		int(round(Economy.reserve_ratio() * 100.0)),
	]

	wall_bar.max_value = defense.max_hp
	wall_bar.value = defense.hp
	wall_label.text = "城防耐久 %d / %d（%d%%）" % [
		int(round(defense.hp)),
		int(round(defense.max_hp)),
		int(round(defense.hp_ratio() * 100.0)),
	]
	var remain := maxf(0.0, float(battle.battle_duration) - float(battle.battle_time))
	timer_label.text = "决战剩余 %.0f 秒" % remain
	var ally_count: int = battle.allies.size()
	var enemy_count: int = battle.enemies.size()
	stats_label.text = "友军 %d ｜ 敌军 %d ｜ 击杀 %d ｜ 出兵上限 %d" % [
		ally_count, enemy_count, int(battle.kills), int(battle.enemy_alive_cap)
	]

	if GameClock.is_strategy():
		mode_label.text = "战略模式 ×0.25"
		mode_label.add_theme_color_override("font_color", UIKit.COL_BLUE)
	else:
		mode_label.text = "英雄模式 ×1.0"
		mode_label.add_theme_color_override("font_color", UIKit.COL_GOLD)

	var cost: Dictionary = defense.repair_cost()
	repair_button.text = "修复城防 +%d%%  %s" % [
		int(round(defense.repair_amount() / maxf(1.0, defense.max_hp) * 100.0)),
		UIKit.cost_text(cost),
	]
	repair_button.disabled = defense.broken or defense.hp >= defense.max_hp or not Economy.can_afford(cost)

	var boss_unit: Node = battle.boss
	if boss_unit != null and is_instance_valid(boss_unit) and boss_unit.alive:
		boss_panel.visible = true
		boss_label.text = "主将：%s  %d / %d" % [String(boss_unit.display_name), int(boss_unit.hp), int(boss_unit.max_hp)]
		boss_bar.max_value = boss_unit.max_hp
		boss_bar.value = boss_unit.hp
	else:
		boss_panel.visible = false

	var hero: HeroUnit = battle.hero_unit
	hero_bar.max_value = hero.max_hp
	hero_bar.value = hero.hp
	if hero.dead:
		hero_label.text = "主将战败 · 免费复活倒计时 %.1f 秒" % hero.revive_timer
		hero_bar.value = 0.0
		revive_button.visible = true
		revive_button.text = "快速复活 %s" % UIKit.cost_text(battle.fast_revive_cost())
		revive_button.disabled = not Economy.can_afford(battle.fast_revive_cost())
	else:
		hero_label.text = "主将生命 %d / %d" % [int(hero.hp), int(hero.max_hp)]
		revive_button.visible = false
	skill_label.text = "技能(E) " + ("就绪" if hero.skill_cd <= 0.01 else "%.1fs" % hero.skill_cd)
	dodge_label.text = "闪避(Space) " + ("就绪" if hero.dodge_cd <= 0.01 else "%.1fs" % hero.dodge_cd)
	if hero.has_secondary():
		secondary_label.visible = true
		secondary_label.text = "副技能(R) " + ("就绪" if hero.secondary_cd <= 0.01 else "%.1fs" % hero.secondary_cd)
	else:
		secondary_label.visible = false

	for i in tower_labels.size():
		if i >= battle.towers.size():
			continue
		var slot: TowerSlot = battle.towers[i]
		if slot.is_constructing():
			tower_labels[i].text = "塔位%d 施工中 %d%%" % [i + 1, int(slot.construction_progress() * 100.0)]
		else:
			tower_labels[i].text = "塔位%d %s" % [i + 1, String(slot.cfg.get("name", ""))]
		for b: Button in tower_buttons[i]:
			b.disabled = slot.is_constructing()

	if toast_left > 0.0:
		toast_left -= get_process_delta_time()
		toast_label.visible = toast_left > 0.0


func set_gate_marker(text: String, show: bool) -> void:
	if gate_marker == null:
		return
	gate_marker.visible = show
	if show:
		gate_marker.text = text


func show_hint_panel(text: String, button_text: String, on_close: Callable) -> void:
	var panel := UIKit.panel(UIKit.COL_PANEL_LIGHT)
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.offset_left = -370
	panel.offset_right = 370
	panel.offset_top = -190
	panel.offset_bottom = -70
	add_child(panel)
	var box := UIKit.vbox(6)
	panel.add_child(box)
	var label := UIKit.label(text, 16)
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(label)
	var row := UIKit.hbox(8)
	box.add_child(row)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(gap)
	var close := UIKit.button(button_text, func() -> void:
		panel.queue_free()
		on_close.call()
	, 120)
	row.add_child(close)
	close.grab_focus.call_deferred()


func is_info_open() -> bool:
	return info_open


func toggle_info_panel() -> void:
	if info_open:
		close_info()
	else:
		open_info()


func open_info() -> void:
	if battle == null or info_open or bool(battle.upgrade_open):
		return
	info_open = true
	abandon_armed = false
	GameClock.set_modal_pause(true)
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
	panel.custom_minimum_size = Vector2(860, 0)
	center.add_child(panel)
	var box := UIKit.vbox(8)
	panel.add_child(box)
	box.add_child(UIKit.label("战况与关卡信息 · 已暂停", 26, UIKit.COL_GOLD))
	box.add_child(UIKit.label("章节：%s" % String(battle.chapter.get("name", "")), 17))
	var objective := String(battle.chapter.get("objective", ""))
	if objective != "":
		var objective_label := UIKit.label("目标：" + objective, 16, UIKit.COL_BLUE)
		objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(objective_label)
	var remain := maxf(0.0, float(battle.battle_duration) - float(battle.battle_time))
	box.add_child(UIKit.label(
		"战局编号 %d ｜ 模式 %s ｜ 剩余 %.0f 秒 ｜ 击杀 %d" % [
			int(Run.seed_value),
			"战略 ×0.25" if GameClock.is_strategy() else "英雄 ×1.0",
			remain,
			int(battle.kills),
		],
		15,
		UIKit.COL_MUTED
	))
	box.add_child(UIKit.label(
		"城防 %d / %d ｜ 友军 %d ｜ 敌军 %d ｜ 出兵上限 %d" % [
			int(round(battle.defense.hp)), int(round(battle.defense.max_hp)),
			battle.allies.size(), battle.enemies.size(), int(battle.enemy_alive_cap),
		],
		15,
		UIKit.COL_MUTED
	))
	box.add_child(UIKit.hsep())
	box.add_child(UIKit.label("构筑总览", 16, UIKit.COL_GOLD))
	box.add_child(UIKit.label(
		"英雄伤害 ×%.2f ｜ 友军伤害 ×%.2f ｜ 友军生命 ×%.2f ｜ 塔伤害 ×%.2f ｜ 经济 ×%.2f" % [
			1.0 + Run.modifier("hero_damage"),
			1.0 + Run.modifier("ally_damage"),
			1.0 + Run.modifier("ally_hp"),
			1.0 + Run.modifier("tower_damage"),
			1.0 + Run.modifier("economy_yield"),
		],
		14,
		UIKit.COL_MUTED
	))
	var extra: Array[String] = []
	if Run.hero_bow_tier > 0:
		extra.append("弓专精 " + ["", "贯阵 I", "贯阵 II", "重矢"][mini(Run.hero_bow_tier, 3)])
	if Run.tower_bow_tier > 0:
		extra.append("弩车 " + ["", "连贯 I", "连贯 II", "重弩"][mini(Run.tower_bow_tier, 3)])
	if Run.grants.has("hero_armor"):
		extra.append("英雄减伤 %d%%" % int(float(Run.grants["hero_armor"]) * 100.0))
	if Run.grants.has("ally_haste"):
		extra.append("友军攻速 +%d%%" % int(float(Run.grants["ally_haste"]) * 100.0))
	if not extra.is_empty():
		box.add_child(UIKit.label(" ｜ ".join(extra), 13, UIKit.COL_MUTED))
	box.add_child(UIKit.hsep())
	box.add_child(UIKit.label("本局强化", 16, UIKit.COL_GOLD))
	if Run.taken_upgrades.is_empty():
		box.add_child(UIKit.label("暂无。战前三选一与战中击杀都会加入这里。", 14, UIKit.COL_MUTED))
	else:
		for entry: Variant in Run.taken_upgrades:
			if entry is Dictionary:
				box.add_child(UIKit.label(
					"[%s] %s：%s" % [
						"战前" if String(entry.get("phase", "")) == "prep" else "战中",
						String(entry.get("name", "")),
						String(entry.get("desc", "")),
					],
					14
				))
	box.add_child(UIKit.hsep())
	box.add_child(UIKit.label(
		"WASD 移动 ｜ 鼠标瞄准 ｜ 左键攻击 ｜ Space 闪避 ｜ E 技能 ｜ Tab 战略模式",
		14,
		UIKit.COL_MUTED
	))
	var buttons := UIKit.hbox(10)
	box.add_child(buttons)
	buttons.add_child(UIKit.button("继续", close_info, 140))
	buttons.add_child(UIKit.button("设置", func() -> void: SettingsPanel.open(self), 120))
	abandon_button = UIKit.button("放弃本局", _confirm_abandon, 220)
	buttons.add_child(abandon_button)
	info_overlay = overlay


func close_info() -> void:
	if info_overlay != null and is_instance_valid(info_overlay):
		info_overlay.queue_free()
	info_overlay = null
	info_open = false
	if battle != null and not bool(battle.upgrade_open):
		GameClock.set_modal_pause(false)


func _confirm_abandon() -> void:
	if not abandon_armed:
		abandon_armed = true
		if abandon_button != null:
			abandon_button.text = "再次点击确认放弃"
		return
	if battle != null:
		battle.abandon_battle()


func show_narrative(title: String, text: String) -> void:
	if narrative_panel != null and is_instance_valid(narrative_panel):
		narrative_panel.queue_free()
	var panel := UIKit.panel(UIKit.COL_PANEL)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)
	panel.set_anchors_preset(Control.PRESET_CENTER_TOP)
	panel.offset_left = -360
	panel.offset_right = 360
	panel.offset_top = 150
	panel.offset_bottom = 150
	var box := UIKit.vbox(4)
	panel.add_child(box)
	box.add_child(UIKit.label(title, 20, UIKit.COL_GOLD))
	var body := UIKit.label(text, 16)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(body)
	narrative_panel = panel
	var timer := get_tree().create_timer(7.0)
	timer.timeout.connect(func() -> void:
		if is_instance_valid(panel):
			panel.queue_free()
	)


func show_toast(text: String) -> void:
	if toast_label == null:
		return
	toast_label.text = text
	toast_label.visible = true
	toast_left = 2.6


func show_upgrade(cards: Array, callback: Callable, reroll_callback: Callable = Callable(), reroll_text: String = "", can_afford: bool = true) -> void:
	_upgrade_callback = callback
	_reroll_callback = reroll_callback
	reroll_button.visible = reroll_callback.is_valid()
	reroll_button.text = reroll_text
	reroll_button.disabled = not can_afford
	for child: Node in card_box.get_children():
		child.queue_free()
	var first_button: Button = null
	for card: Variant in cards:
		if card is Dictionary:
			var card_control := _make_card(card)
			card_box.add_child(card_control)
			if first_button == null:
				first_button = card_control.get_meta("pick_button", null)
	overlay.visible = true
	move_child(overlay, get_child_count() - 1)
	if first_button != null:
		first_button.grab_focus.call_deferred()


func hide_upgrade() -> void:
	overlay.visible = false


func _make_card(card: Dictionary) -> Control:
	var rarity := String(card.get("rarity", "common"))
	var panel := UIKit.paper_panel(UIKit.rarity_color(rarity))
	panel.custom_minimum_size = Vector2(276, 250)
	var box := UIKit.vbox(5)
	panel.add_child(box)
	var top := UIKit.hbox(6)
	box.add_child(top)
	top.add_child(UIKit.label(String(card.get("category", "战法")), 12, Color(0.38, 0.28, 0.16)))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(gap)
	top.add_child(UIKit.label(UIKit.rarity_name(rarity), 12, UIKit.rarity_color(rarity)))
	box.add_child(UIKit.label(String(card.get("name", "")), 22, UIKit.COL_RED))
	var desc := UIKit.label(String(card.get("desc", "")), 14, UIKit.COL_INK)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(240, 80)
	box.add_child(desc)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(fill)
	var pick := UIKit.button("择之", func() -> void:
		if _upgrade_callback.is_valid():
			_upgrade_callback.call(card)
	)
	pick.focus_mode = Control.FOCUS_ALL
	panel.set_meta("pick_button", pick)
	box.add_child(pick)
	return panel


func show_end_notice(victory: bool, reason: String) -> void:
	end_label.text = ("守城成功 · " if victory else "城防失守 · ") + reason
	end_label.add_theme_color_override("font_color", UIKit.COL_GOLD if victory else UIKit.COL_RED)
	end_label.visible = true


func _toggle_strategy() -> void:
	if battle == null or bool(battle.upgrade_open) or info_open:
		return
	GameClock.set_strategy(not GameClock.is_strategy())


func _repair_wall() -> void:
	if battle == null or info_open:
		return
	if battle.upgrade_open:
		return
	if not battle.try_repair_wall():
		show_toast("修复失败：资源不足、城防已满或正在选择强化")


func _revive_hero() -> void:
	if battle == null or info_open:
		return
	if not battle.fast_revive():
		show_toast("快速复活失败：资源不足")


func _convert_tower(index: int, type_id: String) -> void:
	if battle == null or bool(battle.upgrade_open):
		return
	var new_cfg: Dictionary = Content.tower(type_id)
	if new_cfg.is_empty():
		return
	if not Economy.can_afford(Run.tower_cost(new_cfg.get("cost", {}))):
		show_toast("改造失败：资源不足")
		return
	if not battle.request_tower_conversion(index, type_id):
		show_toast("改造失败：施工中或已是该塔型")
		return
