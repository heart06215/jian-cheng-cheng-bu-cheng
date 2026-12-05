class_name BattleHUD
extends Control
## 决战 HUD：资源、共享城防、倒计时、Boss、英雄状态、修复、塔型改造与强化三选一。
## 2026-11-23 按帝国时代式 RTS 布局重排：左上资源条、正中城防悬旗、右上模式/菜单、
## 底部一整条指挥栏（主将头像 | 技能格 | 塔位指挥卡）。
## 城防低于 35% 时屏幕边缘出现脉动红晕。

var battle: Node = null

var wall_bar: ProgressBar
var wall_label: Label
var timer_label: Label
var stats_label: Label
var mode_label: Label
var strategy_button: Button
var repair_button: Button
var rolling_log_button: Button
var fire_barrel_button: Button
var order_row: HBoxContainer
var order_buttons: Array[Button] = []
const ALLY_ORDER_LABELS := {"hold": "固守", "assault": "突击", "retreat": "回防"}
var boss_panel: PanelContainer
var boss_bar: ProgressBar
var boss_poise_bar: ProgressBar
var boss_poise_label: Label
var boss_label: Label
var endless_boss_status: Label
var boss_portrait: TextureRect
var hero_bar: ProgressBar
var hero_label: Label
var skill_label: Label
var _cutscene_skip: Callable = Callable()
var sprint_label: Label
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
var hint_panel: Control = null
var toast_left: float = 0.0
var _upgrade_callback: Callable = Callable()
var _reroll_callback: Callable = Callable()
var reroll_button: Button

# 新的呈现层引用
var res_values: Dictionary = {}
var wall_fill: StyleBoxFlat
var wall_title: Label
var timer_caption: Label
var boss_hp_label: Label
var mode_panel_style: UIKit.AoeFrame
var secondary_box: Control
var tower_rows: VBoxContainer
var tower_summary: Label
var tower_toggle: Button
var tower_expanded: bool = false
var toast_panel: PanelContainer
var end_panel: PanelContainer
var danger_edge: DangerEdge
var danger_hint: Label
var danger_left: float = 0.0
var skill_tile: AbilityTile
var sprint_tile: AbilityTile
var secondary_tile: AbilityTile
var tower_cards: Array = []
var tower_progress: Array = []
var _current_tower_style: UIKit.AoeFrame = null


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_current_tower_style = UIKit.frame_style(Color(0.30, 0.24, 0.12, 0.95), Color(0.18, 0.14, 0.07, 0.95), UIKit.COL_GOLD, 6, 4, false)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_build()
	UIKit.frame(self, 8)


func _hud_panel(min_width: float = 0.0, border_alpha: float = 0.6) -> PanelContainer:
	var p := UIKit.frame_panel(Color(0.112, 0.102, 0.085, 0.88), Color(0.062, 0.056, 0.047, 0.88), Color(0.30, 0.40, 0.54, border_alpha + 0.2), 14, 9, false)
	p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	if min_width > 0.0:
		p.custom_minimum_size = Vector2(min_width, 0)
	return p


func _small(button: Button, size: int = 14) -> Button:
	button.add_theme_font_size_override("font_size", UIKit.fs(size))
	return button


func _weapon_glyph(weapon_id: String) -> String:
	return {
		"sword": "盾", "spear": "枪", "bow": "弓", "firelance": "铳", "miaodao": "苗",
	}.get(weapon_id, "将")


func _vline(height: float = 96.0) -> Control:
	var l := ColorRect.new()
	l.color = Color(0.425, 0.386, 0.324, 0.55)
	l.custom_minimum_size = Vector2(1, height)
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


func _section_title(text: String) -> Label:
	var l := UIKit.label(text, 12, UIKit.COL_FAINT)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## 布局（参考帝国时代式 RTS HUD）：
##   左上 资源条（粮/材/金/兵 + 储量）   正中 城防 + 倒计时“悬旗”   右上 模式切换 / 修城 / 菜单
##   主将血条在正中悬旗下方独占一行
##   底部一整条指挥栏：[主将头像 + 生命] | [技能格 E / Shift 疾跑 / R] | [4 个塔位卡片，含改造按钮]
func _build() -> void:
	var handheld := Platform.is_handheld()
	danger_edge = DangerEdge.new()
	danger_edge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(danger_edge)
	UIKit.full_rect(danger_edge)
	danger_hint = UIKit.label("", 17, Color(1.0, 0.62, 0.46))
	danger_hint.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	danger_hint.offset_top = 118 if handheld else 150
	danger_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	danger_hint.visible = false
	add_child(danger_hint)

	# ---------- 左上：资源条 ----------
	var res_panel := UIKit.frame_panel(Color(0.112, 0.102, 0.085, 0.90), Color(0.062, 0.056, 0.047, 0.90), UIKit.COL_LINE, 14, 7, false)
	res_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	res_panel.offset_left = 8 if handheld else 14
	res_panel.offset_top = 6 if handheld else 14
	res_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(res_panel)
	var res_box := UIKit.vbox(2)
	res_panel.add_child(res_box)
	var res_row := UIKit.hbox(8 if handheld else 16)
	res_box.add_child(res_row)
	for key: String in ["food", "materials", "gold"]:
		var badge := UIKit.res_badge(key, 14 if handheld else 19)
		res_row.add_child(badge)
		res_values[key] = badge.get_meta("value_label")
	var res_divider := _vline(18.0 if handheld else 24.0)
	res_divider.visible = not handheld
	res_row.add_child(res_divider)
	var troop := UIKit.hbox(6)
	troop.visible = not handheld
	res_row.add_child(troop)
	troop.add_child(UIKit.res_icon("troops", 20 if handheld else 27))
	var troop_value := UIKit.label("0", 14 if handheld else 19)
	troop.add_child(troop_value)
	res_values["troops"] = troop_value

	# ---------- 正中：城防悬旗 ----------
	var banner_style := UIKit.frame_style(Color(0.123, 0.112, 0.094, 0.94), Color(0.062, 0.056, 0.047, 0.94), UIKit.COL_LINE, 22, 8, false)
	banner_style.top_accent = UIKit.COL_GOLD
	banner_style.top_accent_h = 2.0
	var wall_panel := PanelContainer.new()
	wall_panel.add_theme_stylebox_override("panel", banner_style)
	wall_panel.custom_minimum_size = Vector2(318, 0) if handheld else Vector2(640, 0)
	wall_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	wall_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	wall_panel.offset_top = 5 if handheld else 10
	wall_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(wall_panel)
	var wall_box := UIKit.vbox(4)
	wall_panel.add_child(wall_box)
	var wall_row := UIKit.hbox(10)
	wall_box.add_child(wall_row)
	wall_title = UIKit.title("城防", 15 if handheld else 22, UIKit.COL_GOLD)
	wall_title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wall_row.add_child(wall_title)
	wall_label = UIKit.label("城防耐久", 11 if handheld else 18, UIKit.COL_TEXT)
	wall_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wall_row.add_child(wall_label)
	wall_row.add_child(UIKit.hspacer())
	timer_caption = UIKit.label("决战剩余", 10, UIKit.COL_MUTED)
	timer_caption.visible = not handheld
	timer_caption.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wall_row.add_child(timer_caption)
	timer_label = UIKit.title("", 20 if handheld else 34, UIKit.COL_GOLD)
	wall_row.add_child(timer_label)
	var sec := UIKit.label("秒", 10 if handheld else 12, UIKit.COL_MUTED)
	sec.visible = not battle.is_endless()
	sec.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wall_row.add_child(sec)
	wall_bar = ProgressBar.new()
	wall_bar.show_percentage = false
	wall_bar.custom_minimum_size = Vector2(0, 12 if handheld else 24)
	wall_bar.max_value = 100.0
	wall_bar.value = 100.0
	wall_fill = StyleBoxFlat.new()
	wall_fill.bg_color = UIKit.COL_RED
	wall_bar.add_theme_stylebox_override("fill", wall_fill)
	wall_box.add_child(wall_bar)
	stats_label = UIKit.label("", 10 if handheld else 12, UIKit.COL_MUTED)
	stats_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	wall_box.add_child(stats_label)
	if battle.is_endless():
		endless_boss_status = UIKit.label("", 10 if handheld else 12, UIKit.COL_GOLD)
		endless_boss_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		wall_box.add_child(endless_boss_status)

	# ---------- 右上：模式 / 修城 / 菜单 ----------
	mode_panel_style = UIKit.frame_style(Color(0.112, 0.102, 0.085, 0.90), Color(0.062, 0.056, 0.047, 0.90), UIKit.COL_LINE, 12, 8, false)
	var mode_panel := PanelContainer.new()
	mode_panel.add_theme_stylebox_override("panel", mode_panel_style)
	mode_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	mode_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	mode_panel.offset_right = -8 if handheld else -14
	mode_panel.offset_top = 5 if handheld else 14
	mode_panel.custom_minimum_size = Vector2(186, 0) if handheld else Vector2(300, 0)
	add_child(mode_panel)
	var mode_box := UIKit.vbox(6)
	mode_panel.add_child(mode_box)
	var mode_row := UIKit.hbox(8)
	mode_box.add_child(mode_row)
	mode_label = UIKit.title("英雄模式", 13 if handheld else 18, UIKit.COL_GOLD)
	mode_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mode_row.add_child(mode_label)
	mode_row.add_child(UIKit.hspacer())
	var menu_btn := _small(UIKit.ghost_button("≡ 菜单", toggle_info_panel, 0, 11 if handheld else 14), 11 if handheld else 14)
	menu_btn.tooltip_text = "战况 / 暂停（Esc）"
	mode_row.add_child(menu_btn)
	var btn_row := UIKit.hbox(6)
	mode_box.add_child(btn_row)
	var strategy_text := "战略" if handheld else ("战略模式" if Platform.is_mobile() else "战略模式  Tab")
	strategy_button = _small(UIKit.button(strategy_text, _toggle_strategy), 10 if handheld else 13)
	strategy_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_row.add_child(strategy_button)
	repair_button = _small(UIKit.button("修城", _repair_wall), 10 if handheld else 13)
	repair_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	btn_row.add_child(repair_button)
	var tactic_row := UIKit.hbox(6)
	mode_box.add_child(tactic_row)
	rolling_log_button = _small(UIKit.button("滚木 ×2", _use_rolling_logs, 0), 10 if handheld else 13)
	rolling_log_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tactic_row.add_child(rolling_log_button)
	fire_barrel_button = _small(UIKit.button("火油 ×2", _use_fire_barrel, 0), 10 if handheld else 13)
	fire_barrel_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tactic_row.add_child(fire_barrel_button)

	# 战略模式友军号令：只在战略模式显示，避免英雄模式多一排按钮。
	order_row = UIKit.hbox(6)
	order_row.visible = false
	mode_box.add_child(order_row)
	for order_id: String in ["hold", "assault", "retreat"]:
		var captured_order := order_id
		var label := String(ALLY_ORDER_LABELS.get(order_id, order_id))
		var button := _small(UIKit.button(label, func() -> void: battle.use_ally_order(captured_order), 0), 10 if handheld else 12)
		button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		button.tooltip_text = {
			"hold": "友军收缩到当前位置附近，只迎击近身敌人（8 秒）",
			"assault": "友军主动追击 60 m 内敌人（8 秒）",
			"retreat": "友军退回城门前，不再追击（8 秒）",
		}.get(order_id, "")
		button.set_meta("order_id", order_id)
		order_row.add_child(button)
		order_buttons.append(button)

	# ---------- 主将血条（悬旗下方独占一行） ----------
	var boss_style := UIKit.frame_style(Color(0.16, 0.04, 0.035, 0.92), Color(0.08, 0.02, 0.02, 0.92), Color(0.88, 0.32, 0.24, 0.9), 18, 8, false)
	boss_style.corner_color = Color(0.98, 0.46, 0.36)
	boss_panel = PanelContainer.new()
	boss_panel.add_theme_stylebox_override("panel", boss_style)
	boss_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_panel.visible = false
	boss_panel.anchor_left = 0.04
	boss_panel.anchor_right = 0.96
	boss_panel.anchor_top = 0.0
	boss_panel.anchor_bottom = 0.0
	boss_panel.offset_left = 0.0
	boss_panel.offset_right = 0.0
	boss_panel.offset_top = 112
	boss_panel.offset_bottom = 112
	add_child(boss_panel)
	var boss_box := UIKit.vbox(4)
	boss_panel.add_child(boss_box)
	var boss_row := UIKit.hbox(10)
	boss_box.add_child(boss_row)
	boss_portrait = TextureRect.new()
	boss_portrait.custom_minimum_size = Vector2(46, 46)
	boss_portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	boss_portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	boss_portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boss_portrait.visible = false
	boss_row.add_child(boss_portrait)
	boss_row.add_child(UIKit.chip("敌将", Color(0.98, 0.46, 0.36), 12))
	boss_label = UIKit.title("主将", 24, Color(0.99, 0.90, 0.84))
	boss_row.add_child(boss_label)
	boss_row.add_child(UIKit.hspacer())
	boss_hp_label = UIKit.label("", 14, Color(0.96, 0.72, 0.64))
	boss_hp_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	boss_row.add_child(boss_hp_label)
	boss_bar = UIKit.bar(Color(0.86, 0.24, 0.18), 18.0)
	boss_box.add_child(boss_bar)
	var poise_row := UIKit.hbox(8)
	boss_box.add_child(poise_row)
	boss_poise_label = UIKit.label("韧性", 11, Color(0.92, 0.78, 0.44))
	boss_poise_label.custom_minimum_size = Vector2(66, 0)
	poise_row.add_child(boss_poise_label)
	boss_poise_bar = UIKit.bar(Color(0.82, 0.64, 0.28), 5.0)
	boss_poise_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	poise_row.add_child(boss_poise_bar)

	# ---------- 底部指挥栏 ----------
	var bar_style := UIKit.frame_style(Color(0.150, 0.132, 0.110, 1.0), Color(0.080, 0.070, 0.058, 1.0), UIKit.COL_LINE, 18, 10, true)
	bar_style.heavy = true
	bar_style.top_accent = UIKit.COL_GOLD
	bar_style.top_accent_h = 2.0
	bar_style.top_line = Color(1, 1, 1, 0.06)
	var command := PanelContainer.new()
	command.add_theme_stylebox_override("panel", UIKit.skin_or("panel_heavy", bar_style))
	command.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	command.offset_left = 8 if handheld else 14
	command.offset_right = -8 if handheld else (-360 if Platform.is_mobile() else -14)
	command.offset_top = -96 if handheld else (-120 if Platform.is_mobile() else -150)
	command.offset_bottom = -4 if handheld else -8
	command.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(command)
	var cmd_row := UIKit.hbox(10 if handheld else 18)
	command.add_child(cmd_row)

	# 左：主将
	var hero_col := UIKit.hbox(12)
	hero_col.custom_minimum_size = Vector2(232, 0) if handheld else Vector2(380, 0)
	cmd_row.add_child(hero_col)
	var weapon_name := String(Content.weapon(String(Run.hero_weapon)).get("name", "主将"))
	var portrait_path := "res://assets/ui/icons/weapons/%s.png" % String(Run.hero_weapon)
	var portrait_size := 50 if handheld else 74
	var portrait: Control = UIKit.icon_tile("", UIKit.COL_GOLD, portrait_size, portrait_path) if ResourceLoader.exists(portrait_path) else UIKit.seal(_weapon_glyph(String(Run.hero_weapon)), portrait_size)
	portrait.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hero_col.add_child(portrait)
	var hero_box := UIKit.vbox(5)
	hero_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hero_col.add_child(hero_box)
	var hero_row := UIKit.hbox(8)
	hero_box.add_child(hero_row)
	hero_row.add_child(UIKit.title("主将", 14 if handheld else 20, UIKit.COL_GOLD))
	var wtag := UIKit.chip(weapon_name, UIKit.COL_BLUE, 9 if handheld else 12)
	hero_row.add_child(wtag)
	hero_row.add_child(UIKit.hspacer())
	hero_label = UIKit.label("主将", 10 if handheld else 14)
	hero_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hero_row.add_child(hero_label)
	hero_bar = UIKit.bar(UIKit.COL_GREEN, 9.0 if handheld else 14.0)
	hero_box.add_child(hero_bar)
	revive_button = UIKit.primary_button("快速复活", _revive_hero, 0, 12 if handheld else 15)
	revive_button.visible = false
	hero_box.add_child(revive_button)

	cmd_row.add_child(_vline())

	# 中：技能格
	var skill_col := UIKit.vbox(4)
	skill_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cmd_row.add_child(skill_col)
	skill_col.add_child(_section_title("技能"))
	var tiles := UIKit.hbox(8)
	skill_col.add_child(tiles)
	skill_tile = _ability_tile("技", "X" if handheld else ("技" if Platform.is_mobile() else "E"), "武器技能")
	tiles.add_child(skill_tile)
	skill_label = skill_tile.get_meta("value_label")
	sprint_tile = _ability_tile("闪", "RT" if handheld else ("闪" if Platform.is_mobile() else "Shift"), "短按闪避 / 长按疾跑" if handheld else ("点击闪避 / 疾跑开关" if Platform.is_mobile() else "短按闪避 / 长按疾跑"))
	tiles.add_child(sprint_tile)
	sprint_label = sprint_tile.get_meta("value_label")
	secondary_tile = _ability_tile("副", "Y" if handheld else ("火" if Platform.is_mobile() else "R"), "投掷火油" if handheld or Platform.is_mobile() else "副技能")
	tiles.add_child(secondary_tile)
	secondary_label = secondary_tile.get_meta("value_label")
	secondary_box = secondary_tile

	var tower_divider := _vline()
	tower_divider.visible = false
	cmd_row.add_child(tower_divider)

	# 决战中不再显示塔位：开战后不能建塔，塔位卡只会占用操作栏。
	var tower_col := UIKit.vbox(4)
	tower_col.visible = false
	tower_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tower_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cmd_row.add_child(tower_col)
	var tower_head := UIKit.hbox(10)
	tower_col.add_child(tower_head)
	tower_head.add_child(_section_title("塔位"))
	tower_head.add_child(UIKit.hspacer())
	tower_summary = UIKit.label("", 12, UIKit.COL_MUTED)
	tower_head.add_child(tower_summary)
	tower_toggle = Button.new()
	tower_toggle.visible = false
	tower_head.add_child(tower_toggle)
	tower_rows = UIKit.vbox(0)
	tower_col.add_child(tower_rows)
	var cards := UIKit.hbox(8)
	tower_rows.add_child(cards)
	for i in 4:
		var card := UIKit.frame_panel(Color(0.144, 0.131, 0.11, 0.95), Color(0.09, 0.082, 0.069, 0.95), UIKit.COL_LINE_SOFT, 10, 6, false)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cards.add_child(card)
		tower_cards.append(card)
		var cb := UIKit.vbox(4)
		card.add_child(cb)
		var label := UIKit.label("塔位%d" % (i + 1), 13)
		label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		label.custom_minimum_size = Vector2(120, 0)
		cb.add_child(label)
		tower_labels.append(label)
		var prog := UIKit.bar(UIKit.COL_BLUE, 4.0)
		prog.visible = false
		prog.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cb.add_child(prog)
		tower_progress.append(prog)
		var row := UIKit.hbox(4)
		cb.add_child(row)
		var buttons: Array[Button] = []
		for type_id: String in Run.TOWER_ATTACK_ORDER:
			var b := UIKit.button(_tower_glyph(type_id), Callable(), 0)
			b.custom_minimum_size = Vector2(38, 32)
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_font_override("font", UIKit.title_font())
			b.add_theme_font_size_override("font_size", UIKit.fs(15))
			var tower_icon_key: String = {
				"spear_tower": "attack_spear",
				"bow_tower": "attack_bow",
				"cannon_tower": "attack_cannon",
				"firelance_tower": "attack_firelance",
			}.get(type_id, type_id)
			var tower_icon := UIKit.icon_texture("res://assets/ui/icons/towers/%s.png" % tower_icon_key)
			if tower_icon != null:
				b.text = ""
				b.icon = tower_icon
				b.expand_icon = true
				b.add_theme_constant_override("icon_max_width", 24)
				b.tooltip_text = _tower_short_name(type_id)
			b.set_meta("type_id", type_id)
			b.pressed.connect(func() -> void: _convert_tower(i, type_id))
			row.add_child(b)
			buttons.append(b)
		tower_buttons.append(buttons)

	gate_marker = UIKit.label("", 16, UIKit.COL_GOLD)
	gate_marker.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gate_marker.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	gate_marker.offset_left = -90
	gate_marker.offset_right = 90
	gate_marker.offset_top = -190
	gate_marker.offset_bottom = -162
	gate_marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	gate_marker.visible = false
	add_child(gate_marker)

	# 提示条：屏幕上方三分之一处。
	toast_panel = UIKit.frame_panel(Color(0.123, 0.112, 0.094, 0.94), Color(0.069, 0.063, 0.053, 0.94), UIKit.COL_GOLD, 22, 8, false)
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	toast_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_panel.offset_top = 236
	toast_panel.offset_bottom = 236
	toast_panel.visible = false
	add_child(toast_panel)
	toast_label = UIKit.label("", 17, UIKit.COL_GOLD_BRIGHT)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_panel.add_child(toast_label)

	# 终局横幅
	var end_style := UIKit.style(Color(0.032, 0.029, 0.025, 0.92), UIKit.COL_GOLD, 0, 0, 40, 22)
	end_style.border_width_top = 1
	end_style.border_width_bottom = 1
	end_panel = PanelContainer.new()
	end_panel.add_theme_stylebox_override("panel", end_style)
	end_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	end_panel.set_anchors_and_offsets_preset(Control.PRESET_HCENTER_WIDE)
	end_panel.offset_top = -64
	end_panel.offset_bottom = 64
	end_panel.visible = false
	add_child(end_panel)
	end_label = UIKit.title("", 48, UIKit.COL_GOLD)
	end_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	end_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	end_panel.add_child(end_label)

	# 强化三选一覆盖层
	overlay = Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	overlay.visible = false
	add_child(overlay)
	UIKit.full_rect(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.021, 0.019, 0.016, 0.80)
	overlay.add_child(dim)
	UIKit.full_rect(dim)
	var center := CenterContainer.new()
	overlay.add_child(center)
	UIKit.full_rect(center)
	var up_style := UIKit.frame_style(Color(0.112, 0.102, 0.085, 0.98), Color(0.062, 0.056, 0.047, 0.98), UIKit.COL_LINE, 14 if handheld else 26, 12 if handheld else 22, true)
	up_style.heavy = true
	up_style.top_accent = UIKit.COL_GOLD
	up_style.top_accent_h = 2.0
	var up_panel := PanelContainer.new()
	up_panel.add_theme_stylebox_override("panel", up_style)
	center.add_child(up_panel)
	var up_box := UIKit.vbox(6 if handheld else 12)
	up_panel.add_child(up_box)
	upgrade_title = UIKit.title("阵前悟道", 22 if handheld else 30, UIKit.COL_GOLD)
	upgrade_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	up_box.add_child(upgrade_title)
	var up_sub := UIKit.label("", 14, UIKit.COL_MUTED)
	up_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	up_sub.visible = false
	up_box.add_child(up_sub)
	var orn := UIKit.ornament(640.0 if handheld else 900.0, Color(0.90, 0.75, 0.45, 0.55))
	orn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	up_box.add_child(orn)
	card_box = UIKit.hbox(8 if handheld else 18)
	card_box.alignment = BoxContainer.ALIGNMENT_CENTER
	up_box.add_child(card_box)
	reroll_button = UIKit.ghost_button("换一批", func() -> void:
		if _reroll_callback.is_valid():
			_reroll_callback.call()
	, 220, 16)
	reroll_button.visible = false
	reroll_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	up_box.add_child(reroll_button)


## 技能格：72×72 方格 + 大字图标 + 右上键帽 + 冷却遮罩；返回的格子 meta "value_label" 为冷却文字。
func _ability_tile(glyph: String, key: String, caption: String) -> AbilityTile:
	var t := AbilityTile.new()
	t.glyph = glyph
	t.key = key
	var icon_id := String({"E": "skill", "X": "skill", "技": "skill", "Shift": "sprint", "RT": "sprint", "R": "secondary", "Y": "secondary"}.get(key, ""))
	if icon_id == "skill":
		var weapon_icon := "skill_%s" % Run.hero_weapon
		if ResourceLoader.exists("res://assets/ui/icons/skills/%s.png" % weapon_icon):
			icon_id = weapon_icon
	t.icon = UIKit.icon_texture("res://assets/ui/icons/skills/%s.png" % icon_id)
	t.custom_minimum_size = Vector2(54, 54) if Platform.is_handheld() else Vector2(72, 72)
	t.tooltip_text = "%s（%s）" % [caption, key]
	t.mouse_filter = Control.MOUSE_FILTER_PASS
	var v := UIKit.label("", 9 if Platform.is_handheld() else 12, UIKit.COL_MUTED)
	v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	v.offset_top = -18
	v.offset_bottom = -2
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	t.add_child(v)
	t.set_meta("value_label", v)
	return t


func _set_cd(target: Label, cd: float) -> void:
	if cd <= 0.01:
		target.text = "就绪"
		target.add_theme_color_override("font_color", UIKit.COL_GOLD_BRIGHT)
	else:
		target.text = "%.1fs" % cd
		target.add_theme_color_override("font_color", UIKit.COL_TEXT)


func _wall_color(ratio: float) -> Color:
	if ratio >= 0.6:
		return Color(0.80, 0.75, 0.62)
	if ratio >= 0.35:
		return Color(0.95, 0.68, 0.28)
	return Color(0.98, 0.28, 0.20)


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


func _tower_glyph(type_id: String) -> String:
	match type_id:
		"spear_tower":
			return "弓"
		"bow_tower":
			return "弩"
		"cannon_tower":
			return "炮"
		_:
			return "?"


func refresh() -> void:
	if battle == null or not is_instance_valid(battle):
		return
	var defense: DefenseService = battle.defense
	for key: String in ["food", "materials", "gold"]:
		var v: Label = res_values.get(key)
		if v != null:
			v.text = "∞" if Meta.cheat_mode else "%d" % int(floor(float(Economy.stock.get(key, 0.0))))
	var troop_value: Label = res_values.get("troops")
	if troop_value != null:
		troop_value.text = "%d/%d" % [battle.alive_ally_count(), battle.allies.size()]
	var ratio: float = defense.hp_ratio()
	wall_bar.max_value = defense.max_hp
	wall_bar.value = defense.hp
	wall_fill.bg_color = _wall_color(ratio)
	wall_label.text = "%d / %d（%d%%）" % [
		int(round(defense.hp)),
		int(round(defense.max_hp)),
		int(round(ratio * 100.0)),
	]
	wall_label.add_theme_color_override("font_color", Color(1.0, 0.62, 0.52) if ratio < 0.35 else UIKit.COL_TEXT)
	danger_edge.intensity = clampf((0.35 - ratio) / 0.35, 0.0, 1.0)
	var remain := maxf(0.0, float(battle.battle_duration) - float(battle.battle_time))
	if battle.is_endless():
		timer_caption.text = "已坚守"
		timer_label.text = _elapsed_text()
		timer_label.add_theme_color_override("font_color", UIKit.COL_GOLD)
	else:
		timer_caption.text = "决战剩余"
		timer_label.text = "%d" % int(ceil(remain))
		timer_label.add_theme_color_override("font_color", Color(1.0, 0.50, 0.38) if remain <= 30.0 else UIKit.COL_GOLD)
	var ally_count: int = battle.alive_ally_count()
	var enemy_count: int = battle.enemies.size()
	stats_label.text = "友军 %d/%d ｜ 敌军 %d ｜ 击杀 %d" % [
		ally_count, battle.allies.size(), enemy_count, int(battle.kills)
	]
	if battle.is_endless():
		endless_boss_status.text = _endless_round_text()
	elif battle.last_stand_damage_multiplier() > 1.0:
		stats_label.text += " ｜ 背水一战"

	if GameClock.is_strategy():
		mode_label.text = "战略模式 · 1/4 速"
		mode_label.add_theme_color_override("font_color", UIKit.COL_BLUE)
		mode_panel_style.border = Color(0.36, 0.62, 0.95, 0.95)
		mode_panel_style.top_accent = UIKit.COL_BLUE
		mode_panel_style.top_accent_h = 2.0
		strategy_button.text = _mode_button_text("英雄")
	else:
		mode_label.text = "英雄模式 · 常速"
		mode_label.add_theme_color_override("font_color", UIKit.COL_GOLD)
		mode_panel_style.border = UIKit.COL_LINE
		mode_panel_style.top_accent = UIKit.COL_GOLD
		mode_panel_style.top_accent_h = 2.0
		strategy_button.text = _mode_button_text("战略")

	var strategy_now := GameClock.is_strategy()
	if order_row != null:
		order_row.visible = strategy_now
		for button: Button in order_buttons:
			var order_id := String(button.get_meta("order_id", ""))
			var base_label := String(ALLY_ORDER_LABELS.get(order_id, order_id))
			var cooldown := float(battle.ally_order_cd)
			button.text = base_label + ("  %.0fs" % ceil(cooldown) if cooldown > 0.0 else "")
			button.disabled = not strategy_now or cooldown > 0.0
			button.add_theme_color_override("font_color", UIKit.COL_GOLD_BRIGHT if battle.ally_order == order_id else UIKit.COL_TEXT)

	var cost: Dictionary = defense.repair_cost()
	repair_button.text = "修城" if Platform.is_handheld() else "修城 +%d%%" % int(round(defense.repair_amount() / maxf(1.0, defense.max_hp) * 100.0))
	repair_button.tooltip_text = "修复城防：" + UIKit.cost_text(cost)
	repair_button.disabled = defense.broken or defense.hp >= defense.max_hp or not Economy.can_afford(cost)
	if rolling_log_button != null:
		rolling_log_button.text = "滚木 ×%d" % int(battle.rolling_log_uses)
		rolling_log_button.disabled = int(battle.rolling_log_uses) <= 0 or not Economy.can_afford(battle.ROLLING_LOG_COST)
	if fire_barrel_button != null:
		fire_barrel_button.text = "火油 ×%d" % int(battle.fire_barrel_uses)
		fire_barrel_button.disabled = int(battle.fire_barrel_uses) <= 0 or not Economy.can_afford(battle.FIRE_BARREL_COST)

	var boss_unit: Node = battle.boss
	if boss_unit != null and is_instance_valid(boss_unit) and boss_unit.alive:
		boss_panel.visible = true
		boss_label.text = String(boss_unit.display_name)
		var boss_id := String(boss_unit.enemy_id)
		var boss_art := "res://assets/ui/portraits/bosses/%s.png" % boss_id
		boss_portrait.texture = UIKit.icon_texture(boss_art)
		boss_portrait.visible = boss_portrait.texture != null
		boss_hp_label.text = "%d / %d" % [int(boss_unit.hp), int(boss_unit.max_hp)]
		boss_bar.max_value = boss_unit.max_hp
		boss_bar.value = boss_unit.hp
		if boss_unit is BossUnit:
			var boss := boss_unit as BossUnit
			boss_poise_bar.max_value = maxf(1.0, boss.poise_max)
			boss_poise_bar.value = boss.poise
			boss_poise_label.text = "破防 · 易伤" if boss.is_broken() else "韧性"
			boss_poise_label.add_theme_color_override("font_color", Color(1.0, 0.45, 0.32) if boss.is_broken() else Color(0.92, 0.78, 0.44))
	else:
		boss_panel.visible = false

	var hero: HeroUnit = battle.hero_unit
	hero_bar.max_value = hero.max_hp
	hero_bar.value = hero.hp
	if hero.dead:
		hero_label.text = "战败 · 免费复活 %.1f 秒" % hero.revive_timer
		hero_label.add_theme_color_override("font_color", Color(1.0, 0.58, 0.48))
		hero_bar.value = 0.0
		revive_button.visible = true
		revive_button.text = "快速复活  %s" % UIKit.cost_text(battle.fast_revive_cost())
		revive_button.disabled = not Economy.can_afford(battle.fast_revive_cost())
	else:
		hero_label.text = ("格挡中 · %d / %d" if hero.blocking else "%d / %d") % [int(hero.hp), int(hero.max_hp)]
		hero_label.add_theme_color_override("font_color", UIKit.COL_BLUE if hero.blocking else UIKit.COL_TEXT)
		revive_button.visible = false
	_set_cd(skill_label, hero.skill_cd)
	skill_tile.set_cd(hero.skill_cd)
	sprint_label.text = "疾跑中" if hero.is_sprinting() else "闪 / 跑"
	sprint_tile.set_cd(0.0)
	sprint_tile.modulate = Color(1.0, 0.92, 0.62) if hero.is_sprinting() else Color.WHITE
	if hero.has_secondary():
		secondary_tile.visible = true
		_set_cd(secondary_label, hero.secondary_cd)
		secondary_tile.set_cd(hero.secondary_cd)
	else:
		secondary_tile.visible = false

	var counts: Dictionary = {}
	var building := 0
	for i in tower_labels.size():
		if i >= battle.towers.size():
			continue
		var slot: TowerSlot = battle.towers[i]
		var tower_name := String(slot.cfg.get("name", ""))
		var current_id := String(slot.cfg.get("id", ""))
		var constructing := slot.is_constructing()
		var prog: ProgressBar = tower_progress[i]
		prog.visible = constructing
		if constructing:
			building += 1
			tower_labels[i].text = "塔位%d · 施工 %d%%" % [i + 1, int(slot.construction_progress() * 100.0)]
			tower_labels[i].add_theme_color_override("font_color", UIKit.COL_BLUE)
			prog.value = slot.construction_progress() * 100.0
		else:
			if current_id == "":
				tower_labels[i].text = "塔位%d · 空 · 点击建造" % (i + 1)
				tower_labels[i].add_theme_color_override("font_color", UIKit.COL_GOLD)
			else:
				tower_labels[i].text = "塔位%d · %s·%s" % [
					i + 1, tower_name, Run.tower_defense_label(slot.defense_material)
				]
				tower_labels[i].add_theme_color_override("font_color", UIKit.COL_TEXT)
				counts[tower_name] = int(counts.get(tower_name, 0)) + 1
		var current_attack_index := Run.TOWER_ATTACK_ORDER.find(slot.type_id)
		var next_attack_id: String = String(Run.TOWER_ATTACK_ORDER[current_attack_index + 1]) if current_attack_index >= 0 and current_attack_index + 1 < Run.TOWER_ATTACK_ORDER.size() else ""
		for b: Button in tower_buttons[i]:
			var type_id := String(b.get_meta("type_id", ""))
			var is_current := type_id == current_id
			var price := Run.tower_cost(Content.tower(type_id).get("cost", {}))
			var valid_next: bool = (slot.type_id == "" and type_id == Run.TOWER_ATTACK_ORDER[0]) or (slot.type_id != "" and type_id == next_attack_id)
			b.disabled = constructing or is_current or not valid_next
			b.tooltip_text = ("当前塔型：" if is_current else "改造为") + String(Content.tower(type_id).get("name", type_id)) + ("" if is_current else "  " + UIKit.cost_text(price))
			b.add_theme_color_override("font_disabled_color", UIKit.COL_GOLD_BRIGHT if is_current else Color(0.487, 0.443, 0.372))
			if is_current:
				b.add_theme_stylebox_override("disabled", _current_tower_style)
			else:
				b.remove_theme_stylebox_override("disabled")
	var parts: Array[String] = []
	for tn: String in counts.keys():
		parts.append("%s×%d" % [tn, int(counts[tn])])
	if building > 0:
		parts.append("施工 %d" % building)
	var empty_count := 0
	for slot: TowerSlot in battle.towers:
		if slot.type_id == "":
			empty_count += 1
	if empty_count > 0:
		parts.append("空塔基 %d" % empty_count)
	tower_summary.text = " · ".join(parts)

	if toast_left > 0.0:
		toast_left -= get_process_delta_time()
		toast_panel.visible = toast_left > 0.0


func set_gate_marker(text: String, show: bool) -> void:
	if gate_marker == null:
		return
	gate_marker.visible = show
	if show:
		gate_marker.text = text


func show_hint_panel(text: String, button_text: String, on_close: Callable) -> void:
	var panel := UIKit.panel(UIKit.COL_PANEL_LIGHT)
	hint_panel = panel
	panel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	panel.offset_left = -370
	panel.offset_right = 370
	panel.offset_top = -300
	panel.offset_bottom = -170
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
		if hint_panel == panel:
			hint_panel = null
		panel.queue_free()
		on_close.call()
	, 120)
	row.add_child(close)
	close.grab_focus.call_deferred()


func has_hint_open() -> bool:
	return hint_panel != null and is_instance_valid(hint_panel)


## 外部（自动收起/选卡）关闭首战操作提示；标记由调用方负责。
func close_hint_panel() -> void:
	if hint_panel != null and is_instance_valid(hint_panel):
		hint_panel.queue_free()
	hint_panel = null


func show_cutscene(lines: Array, on_done: Callable) -> void:
	var handheld := Platform.is_handheld()
	var overlay := Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(overlay)
	UIKit.full_rect(overlay)
	UIKit.background(overlay, Color(0.008, 0.012, 0.020, 0.98))

	# ART-005：1920×1080 剧情插画；没有图时退回深色文字层。
	var image_view := TextureRect.new()
	image_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	image_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	image_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(image_view)
	UIKit.full_rect(image_view)
	image_view.visible = false

	var shade := ColorRect.new()
	shade.color = Color(0.004, 0.008, 0.014, 0.20)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(shade)
	UIKit.full_rect(shade)

	# 底部渐暗，保证对话框压住插画下缘仍可读。
	var gradient := Gradient.new()
	gradient.set_color(0, Color(0.004, 0.008, 0.014, 0.0))
	gradient.set_color(1, Color(0.004, 0.008, 0.014, 0.92))
	var gradient_texture := GradientTexture2D.new()
	gradient_texture.gradient = gradient
	gradient_texture.fill_from = Vector2(0.0, 0.36)
	gradient_texture.fill_to = Vector2(0.0, 1.0)
	gradient_texture.width = 8
	gradient_texture.height = 256
	var bottom_fade := TextureRect.new()
	bottom_fade.texture = gradient_texture
	bottom_fade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	bottom_fade.stretch_mode = TextureRect.STRETCH_SCALE
	bottom_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(bottom_fade)
	UIKit.full_rect(bottom_fade)

	var panel := PanelContainer.new()
	panel.anchor_left = 0.035
	panel.anchor_right = 0.965
	panel.anchor_top = 1.0
	panel.anchor_bottom = 1.0
	panel.offset_top = -206.0 if handheld else -292.0
	panel.offset_bottom = -10.0 if handheld else -28.0
	var panel_style := UIKit.frame_style(Color(0.046, 0.042, 0.035, 0.96), Color(0.029, 0.026, 0.022, 0.97), Color(0.62, 0.53, 0.34, 0.95), 24, 18, true)
	panel_style.top_accent = UIKit.COL_GOLD
	panel_style.top_accent_h = 2.0
	panel_style.heavy = true
	panel.add_theme_stylebox_override("panel", UIKit.skin_or("panel_heavy", panel_style))
	overlay.add_child(panel)
	var row := UIKit.hbox(22)
	panel.add_child(row)

	var portrait_frame := PanelContainer.new()
	var portrait_size := 104.0 if handheld else 176.0
	portrait_frame.custom_minimum_size = Vector2(portrait_size, portrait_size)
	portrait_frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var portrait_style := UIKit.frame_style(Color(0.10, 0.075, 0.050, 0.98), Color(0.035, 0.028, 0.020, 0.98), Color(0.76, 0.60, 0.34, 0.95), 4, 4, false)
	portrait_frame.add_theme_stylebox_override("panel", portrait_style)
	row.add_child(portrait_frame)
	var portrait := TextureRect.new()
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_frame.add_child(portrait)
	UIKit.full_rect(portrait)
	var portrait_fallback := UIKit.title("史", 52, UIKit.COL_GOLD)
	portrait_fallback.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	portrait_fallback.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	portrait_fallback.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait_frame.add_child(portrait_fallback)
	UIKit.full_rect(portrait_fallback)

	var copy := UIKit.vbox(7)
	copy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	copy.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row.add_child(copy)
	var title_row := UIKit.hbox(10)
	copy.add_child(title_row)
	var speaker := UIKit.title("", 16 if handheld else 24, UIKit.COL_GOLD)
	title_row.add_child(speaker)
	var progress := UIKit.label("", 13, UIKit.COL_FAINT)
	progress.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	title_row.add_child(progress)
	title_row.add_child(UIKit.hspacer())
	var text := UIKit.label("", 16 if handheld else 26, UIKit.COL_PAPER)
	text.add_theme_font_override("font", UIKit.flavor_font())
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(560, 82) if handheld else Vector2(720, 82)
	text.size_flags_vertical = Control.SIZE_EXPAND_FILL
	copy.add_child(text)

	var action_row := UIKit.hbox(10)
	copy.add_child(action_row)
	var hint := UIKit.label("A 继续 / B 跳过" if handheld else ("点击继续 / 跳过" if Platform.is_mobile() else "点击继续　Esc 跳过"), 13, UIKit.COL_FAINT)
	action_row.add_child(hint)
	action_row.add_child(UIKit.hspacer())
	# 用字典持有回调，避免 lambda 在 finish/advance 赋值前捕获到空 Callable；
	# 这是“继续/跳过点了没反应”的根因。
	var state := {"index": 0, "finished": false, "last_advance_ms": 0}
	var calls := {"finish": Callable(), "advance": Callable()}
	var skip := UIKit.button("跳过", func() -> void: calls["finish"].call(), 100)
	action_row.add_child(skip)
	var next := UIKit.primary_button("继续", func() -> void: calls["advance"].call(), 140, 16)
	action_row.add_child(next)

	calls["finish"] = func() -> void:
		if bool(state["finished"]):
			return
		state["finished"] = true
		_cutscene_skip = Callable()
		# 断开闭包对 calls 字典的自引用，避免退出时残留脚本/音频资源。
		calls["finish"] = Callable()
		calls["advance"] = Callable()
		overlay.queue_free()
		on_done.call()
	_cutscene_skip = calls["finish"]
	calls["advance"] = func() -> void:
		if bool(state["finished"]):
			return
		# 连续点击或触摸+键位可能同一帧触发多次；220ms 内只接受一次前进，
		# 避免一次操作跳过两张，表现为过场漏场景。
		var now_ms := Time.get_ticks_msec()
		if now_ms - int(state.get("last_advance_ms", 0)) < 220:
			return
		state["last_advance_ms"] = now_ms
		state["index"] = int(state["index"]) + 1
		var index := int(state["index"])
		if index >= lines.size():
			calls["finish"].call()
			return
		_apply_cutscene_frame(lines, index, image_view, portrait, portrait_fallback, speaker, text, progress)
	if lines.is_empty():
		calls["finish"].call()
		return
	_apply_cutscene_frame(lines, 0, image_view, portrait, portrait_fallback, speaker, text, progress)
	next.grab_focus.call_deferred()


func _apply_cutscene_frame(
	lines: Array,
	index: int,
	image_view: TextureRect,
	portrait_view: TextureRect,
	portrait_fallback: Label,
	speaker: Label,
	text: Label,
	progress: Label
) -> void:
	if index < 0 or index >= lines.size():
		return
	var line: Dictionary = lines[index]
	var speaker_name := String(line.get("speaker", "旁白"))
	var image_path := String(line.get("image", ""))
	if image_path != "" and ResourceLoader.exists(image_path):
		var image_texture := load(image_path) as Texture2D
		if image_texture != null:
			if image_view.texture != image_texture:
				image_view.texture = image_texture
				image_view.modulate = Color(1.0, 1.0, 1.0, 0.0)
				var fade := create_tween()
				fade.tween_property(image_view, "modulate:a", 1.0, 0.18)
			elif image_view.modulate.a < 0.99:
				image_view.modulate.a = 1.0
			image_view.visible = true
		else:
			image_view.visible = false
	else:
		image_view.visible = false
	var portrait_path := String(line.get("portrait", ""))
	var portrait_texture: Texture2D = null
	if portrait_path != "" and ResourceLoader.exists(portrait_path):
		portrait_texture = load(portrait_path) as Texture2D
	if portrait_texture != null:
		portrait_view.texture = portrait_texture
		portrait_view.visible = true
		portrait_fallback.visible = false
	else:
		portrait_view.texture = null
		portrait_view.visible = false
		portrait_fallback.visible = true
		portrait_fallback.text = "旁" if speaker_name == "旁白" else (speaker_name.substr(0, 1) if speaker_name != "" else "史")
	speaker.text = speaker_name
	text.text = String(line.get("text", ""))
	progress.text = "%d / %d" % [index + 1, lines.size()]


func _input(event: InputEvent) -> void:
	if not _cutscene_skip.is_valid():
		return
	var skip_pressed: bool = event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE
	if event is InputEventJoypadButton and event.pressed and event.button_index in [JOY_BUTTON_B, JOY_BUTTON_START]:
		skip_pressed = true
	if skip_pressed:
		_cutscene_skip.call()
		_cutscene_skip = Callable()
		get_viewport().set_input_as_handled()


func is_info_open() -> bool:
	return info_open


func _elapsed_text() -> String:
	var seconds := int(floor(float(battle.battle_time)))
	@warning_ignore("integer_division")
	return "%d:%02d" % [seconds / 60, seconds % 60]


func _mode_button_text(mode_title: String) -> String:
	if Platform.is_handheld():
		return mode_title
	return mode_title + ("模式" if Platform.prefers_touch_controls() else "模式  Tab")


func _endless_round_text() -> String:
	var beaten := int(battle.endless_bosses)
	if is_instance_valid(battle.boss) and bool(battle.boss.alive):
		return "已击退 %d 轮 · 第%d轮交战中" % [beaten, beaten + 1]
	return "已击退 %d 轮 · 第%d轮还有 %d 秒" % [beaten, beaten + 1, ceili(float(battle.endless_boss_timer))]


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
	# 暂停会把 GameClock 切到 MODAL_PAUSE；模式必须在暂停前读取。
	var strategy_before_pause := GameClock.is_strategy()
	GameClock.set_modal_pause(true)
	var info := Control.new()
	add_child(info)
	UIKit.full_rect(info)
	var remain := maxf(0.0, float(battle.battle_duration) - float(battle.battle_time))
	var subtitle := String(battle.chapter.get("name", ""))
	var handheld := Platform.is_handheld()
	var content := UIKit.modal_frame(
		info, "战况", subtitle, 740.0 if handheld else 980.0
	)

	var objective := String(battle.chapter.get("objective", ""))
	if objective != "":
		var obj_style := UIKit.style(Color(0.62, 0.16, 0.11, 0.14), UIKit.COL_RED, 0, 2, 16, 10)
		obj_style.border_width_left = 3
		var obj := PanelContainer.new()
		obj.add_theme_stylebox_override("panel", obj_style)
		content.add_child(obj)
		var obj_box := UIKit.vbox(2)
		obj.add_child(obj_box)
		obj_box.add_child(UIKit.label("本局目标", 12, Color(0.92, 0.52, 0.42)))
		var objective_label := UIKit.label(objective, 16, UIKit.COL_TEXT)
		objective_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		obj_box.add_child(objective_label)

	# 关键数字
	var stats: Container = UIKit.hbox(14)
	if handheld:
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 8)
		grid.add_theme_constant_override("v_separation", 8)
		stats = grid
	content.add_child(stats)
	var ratio: float = battle.defense.hp_ratio()
	stats.add_child(_info_tile("%d%%" % int(round(ratio * 100.0)), "城防  %d / %d" % [int(round(battle.defense.hp)), int(round(battle.defense.max_hp))], _wall_color(ratio).lightened(0.2)))
	if battle.is_endless():
		stats.add_child(_info_tile(_elapsed_text(), "已坚守", UIKit.COL_GOLD))
	else:
		stats.add_child(_info_tile("%d 秒" % int(ceil(remain)), "决战剩余", UIKit.COL_GOLD))
	stats.add_child(_info_tile("%d" % int(battle.kills), "击杀", UIKit.COL_TEXT))
	stats.add_child(_info_tile("%d/%d : %d" % [battle.alive_ally_count(), battle.allies.size(), battle.enemies.size()], "友军存活/总数 : 敌军", UIKit.COL_TEXT))
	stats.add_child(_info_tile("战略" if strategy_before_pause else "英雄", "×0.25" if strategy_before_pause else "×1.0", UIKit.COL_BLUE if strategy_before_pause else UIKit.COL_GOLD))
	if battle.is_endless():
		content.add_child(UIKit.label(_endless_round_text(), 14, UIKit.COL_GOLD))

	var cols: BoxContainer = UIKit.vbox(10) if handheld else UIKit.hbox(20)
	content.add_child(cols)

	# 左：构筑倍率
	var left := UIKit.vbox(8)
	if not handheld:
		left.custom_minimum_size = Vector2(400, 0)
	cols.add_child(left)
	left.add_child(UIKit.section("军阵战力"))
	var last_stand: float = battle.last_stand_damage_multiplier()
	var mods := [
		["主将伤害", (1.0 + Run.modifier("hero_damage")) * last_stand],
		["友军伤害", (1.0 + Run.modifier("ally_damage")) * last_stand],
		["友军生命", 1.0 + Run.modifier("ally_hp")],
		["箭塔伤害", 1.0 + Run.modifier("tower_damage")],
		["产业产出", 1.0 + Run.modifier("economy_yield")],
	]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 4)
	left.add_child(grid)
	for m: Array in mods:
		grid.add_child(UIKit.label(String(m[0]), 15, UIKit.COL_MUTED))
		var v := float(m[1])
		grid.add_child(UIKit.label("×%.2f" % v, 16, UIKit.COL_GOLD if v > 1.001 else UIKit.COL_TEXT))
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
		var tags := HFlowContainer.new()
		tags.add_theme_constant_override("h_separation", 6)
		tags.add_theme_constant_override("v_separation", 6)
		left.add_child(tags)
		for e: String in extra:
			tags.add_child(UIKit.chip(e, UIKit.COL_JADE, 12))

	# 右：本局强化
	var right := UIKit.vbox(6)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right)
	right.add_child(UIKit.section("已习战法  %d" % Run.taken_upgrades.size()))
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 140 if handheld else 190)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	var list := UIKit.vbox(4)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	if Run.taken_upgrades.is_empty():
		list.add_child(UIKit.label("暂未习得战法。宗祠议事与阵前斩敌皆可领悟新法。", 14, UIKit.COL_MUTED))
	else:
		for entry: Variant in Run.taken_upgrades:
			if entry is Dictionary:
				var row := UIKit.hbox(8)
				list.add_child(row)
				var prep := String(entry.get("phase", "")) == "prep"
				row.add_child(UIKit.chip("战前" if prep else "战中", UIKit.COL_BLUE if prep else Color(0.92, 0.56, 0.36), 11))
				row.add_child(UIKit.label(String(entry.get("name", "")), 15, UIKit.COL_PAPER))
				var d := UIKit.label(String(entry.get("desc", "")), 13, UIKit.COL_MUTED)
				d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				row.add_child(d)

	# 按键
	var keys := UIKit.hbox(14)
	content.add_child(keys)
	var key_pairs: Array = [["WASD", "移动"], ["左键", "攻击"], ["Shift", "短按闪避 / 长按疾跑"], ["E", "技能"], ["Tab", "战略模式"], ["Esc", "继续"]]
	if handheld:
		key_pairs = [["左摇杆", "移动"], ["A", "攻击"], ["X", "技能"], ["Y", "火油"], ["LB", "格挡"], ["RB/RT", "闪避 / 疾跑"], ["Back", "战略模式"], ["Start", "战况"]]
	elif Platform.is_mobile():
		key_pairs = [["左摇杆", "移动"], ["攻击", "按住攻击 / 蓄力"], ["技能", "武器技能"], ["闪避", "闪避"], ["火油", "火油"], ["战略", "模式切换"]]
	for pair: Array in key_pairs:
		var k := UIKit.hbox(5)
		k.add_child(UIKit.key_cap(String(pair[0]), 12))
		k.add_child(UIKit.label(String(pair[1]), 13, UIKit.COL_MUTED))
		keys.add_child(k)

	var buttons := UIKit.hbox(10)
	content.add_child(buttons)
	abandon_button = UIKit.ghost_button("放弃本局", _confirm_abandon, 0, 16)
	abandon_button.add_theme_color_override("font_color", Color(0.86, 0.52, 0.44))
	buttons.add_child(abandon_button)
	buttons.add_child(UIKit.hspacer())
	buttons.add_child(UIKit.button("设置", func() -> void: SettingsPanel.open(self), 120))
	var resume := UIKit.primary_button("继续作战", close_info, 200, 18)
	buttons.add_child(resume)
	resume.grab_focus.call_deferred()
	info_overlay = info


func _info_tile(value: String, caption: String, color: Color) -> PanelContainer:
	var handheld := Platform.is_handheld()
	var p := UIKit.styled_panel(Color(0.093, 0.085, 0.071, 0.92), Color(0.361, 0.328, 0.276, 0.8), 1, 4, 14 if handheld else 14, 6 if handheld else 10)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := UIKit.vbox(2)
	p.add_child(box)
	box.add_child(UIKit.label(value, 20 if handheld else 26, color))
	box.add_child(UIKit.label(caption, 10 if handheld else 12, UIKit.COL_MUTED))
	return p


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
	var panel_ref: WeakRef = weakref(panel)
	var timer := get_tree().create_timer(7.0)
	timer.timeout.connect(func() -> void:
		var alive: Node = panel_ref.get_ref() as Node
		if alive != null and is_instance_valid(alive):
			alive.queue_free()
	)


func show_toast(text: String) -> void:
	if toast_label == null:
		return
	toast_label.text = text
	toast_label.visible = true
	toast_panel.visible = true
	toast_left = 2.6


func flash_danger(text: String, seconds: float = 2.2) -> void:
	if danger_hint == null:
		return
	danger_hint.text = "⚠ " + text
	danger_hint.visible = true
	danger_left = maxf(danger_left, seconds)
	if danger_edge != null:
		danger_edge.pulse(seconds)


func _process(delta: float) -> void:
	if danger_left > 0.0:
		danger_left -= delta
		if danger_left <= 0.0 and danger_hint != null:
			danger_hint.visible = false


func show_upgrade(cards: Array, callback: Callable, reroll_callback: Callable = Callable(), reroll_text: String = "", can_afford: bool = true) -> void:
	_upgrade_callback = callback
	_reroll_callback = reroll_callback
	reroll_button.visible = reroll_callback.is_valid()
	reroll_button.text = reroll_text
	reroll_button.disabled = not can_afford
	for child: Node in card_box.get_children():
		card_box.remove_child(child)
		child.queue_free()
	for child: Node in overlay.get_children():
		if child is UIKit.NumberKeys:
			overlay.remove_child(child)
			child.queue_free()
	var pick_buttons: Array = []
	var first_button: Button = null
	for card: Variant in cards:
		if card is Dictionary:
			var card_control := _make_card(card)
			card_box.add_child(card_control)
			pick_buttons.append(card_control.get_meta("pick_button", null))
			if first_button == null:
				first_button = card_control.get_meta("pick_button", null)
	UIKit.attach_number_keys(overlay, pick_buttons)
	overlay.visible = true
	move_child(overlay, get_child_count() - 1)
	if first_button != null:
		_focus_visible_choice.call_deferred(first_button)


func _focus_visible_choice(button: Button) -> void:
	if is_instance_valid(button) and button.is_visible_in_tree():
		button.grab_focus()


func hide_upgrade() -> void:
	overlay.visible = false


func _make_card(card: Dictionary) -> Control:
	var index := card_box.get_child_count()
	return UIKit.upgrade_card(card, func() -> void:
		if _upgrade_callback.is_valid():
			_upgrade_callback.call(card)
	, index)


func show_end_notice(victory: bool, reason: String) -> void:
	end_label.text = ("守城成功 · " if victory else "城防失守 · ") + reason
	end_label.add_theme_color_override("font_color", UIKit.COL_GOLD if victory else Color(0.95, 0.36, 0.28))
	end_label.visible = true
	var end_style := end_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if end_style != null:
		end_style.border_color = UIKit.COL_GOLD if victory else UIKit.COL_RED
	end_panel.visible = true
	UIKit.pop_in(end_panel, 0.0, 0.5)


func _toggle_strategy() -> void:
	if battle == null or bool(battle.upgrade_open) or info_open:
		return
	GameClock.set_strategy(not GameClock.is_strategy())


func toggle_strategy() -> void:
	_toggle_strategy()


func _use_rolling_logs() -> void:
	if battle == null or info_open or bool(battle.upgrade_open):
		return
	battle.use_rolling_logs()


func _use_fire_barrel() -> void:
	if battle == null or info_open or bool(battle.upgrade_open):
		return
	battle.use_fire_barrel()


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


## 城防危急时的屏幕边缘红晕（纯绘制，不拦截鼠标）。
class DangerEdge extends Control:
	var intensity: float = 0.0
	var manual_left: float = 0.0
	var _t: float = 0.0

	func pulse(seconds: float) -> void:
		manual_left = maxf(manual_left, seconds)
		queue_redraw()

	func _process(delta: float) -> void:
		_t += delta
		manual_left = maxf(0.0, manual_left - delta)
		queue_redraw()

	func _draw() -> void:
		var level := maxf(intensity, 0.85 if manual_left > 0.0 else 0.0)
		if level <= 0.01:
			return
		var w := size.x
		var h := size.y
		var d := 110.0
		var a := level * (0.26 + 0.12 * sin(_t * 5.0))
		var red := Color(0.78, 0.07, 0.04, a)
		var clear := Color(0.78, 0.07, 0.04, 0.0)
		draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, d), Vector2(0, d)]), PackedColorArray([red, red, clear, clear]))
		draw_polygon(PackedVector2Array([Vector2(0, h - d), Vector2(w, h - d), Vector2(w, h), Vector2(0, h)]), PackedColorArray([clear, clear, red, red]))
		draw_polygon(PackedVector2Array([Vector2(0, 0), Vector2(d, 0), Vector2(d, h), Vector2(0, h)]), PackedColorArray([red, clear, clear, red]))
		draw_polygon(PackedVector2Array([Vector2(w - d, 0), Vector2(w, 0), Vector2(w, h), Vector2(w - d, h)]), PackedColorArray([clear, red, red, clear]))


## 技能格：方形图标 + 右上键帽 + 自上而下的冷却遮罩（最大冷却时长自动记录）。
class AbilityTile extends Control:
	var glyph: String = ""
	var icon: Texture2D = null
	var key: String = ""
	var cd: float = 0.0
	var cd_max: float = 0.01

	func set_cd(value: float) -> void:
		if value > cd + 0.05:
			cd_max = maxf(cd_max, value)
		cd = maxf(0.0, value)
		if cd <= 0.01:
			cd_max = 0.01
		queue_redraw()

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var is_ready := cd <= 0.01
		draw_rect(r, Color(0.148, 0.135, 0.113, 0.98))
		draw_rect(Rect2(Vector2(0, 0), Vector2(size.x, size.y * 0.5)), Color(1, 1, 1, 0.04))
		var gc := Color(1.0, 0.95, 0.85) if is_ready else Color(0.738, 0.671, 0.564)
		if icon != null:
			var isz := minf(size.x, size.y) * 0.62
			draw_texture_rect(icon, Rect2((size - Vector2(isz, isz)) * 0.5 - Vector2(0, 4), Vector2(isz, isz)), false, Color.WHITE if is_ready else Color(0.6, 0.6, 0.6))
		else:
			var f := UIKit.title_font()
			var fs := UIKit.fs(30)
			var tw := f.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(f, Vector2((size.x - tw) * 0.5, size.y * 0.5 + fs * 0.30), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, gc)
		if not is_ready:
			var frac := clampf(cd / maxf(cd_max, 0.01), 0.0, 1.0)
			draw_rect(Rect2(Vector2.ZERO, Vector2(size.x, size.y * frac)), Color(0.021, 0.019, 0.016, 0.62))
		var border := UIKit.COL_GOLD if is_ready else UIKit.COL_LINE
		draw_rect(r, border, false, 2.0 if is_ready else 1.0)
		var kf := UIKit.font()
		var kfs := UIKit.fs(11)
		var kw := kf.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, kfs).x + 8.0
		var kr := Rect2(Vector2(size.x - kw - 2.0, 2.0), Vector2(kw, 15.0))
		draw_rect(kr, Color(0.048, 0.043, 0.036, 0.95))
		draw_rect(kr, Color(0.90, 0.75, 0.45, 0.8), false, 1.0)
		draw_string(kf, Vector2(kr.position.x + 4.0, kr.position.y + 12.0), key, HORIZONTAL_ALIGNMENT_LEFT, -1, kfs, UIKit.COL_GOLD)
