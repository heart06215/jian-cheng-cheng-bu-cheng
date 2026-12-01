extends Control
## 结算界面：击杀 70% + 城防 30%，胜利额外奖励。
## 先给情绪（胜/败大字 + 评分），再给收获（发展点），最后才是明细与下一局动机。

var _score_label: Label
var _growth_label: Label
var _merit_label: Label


func _ready() -> void:
	UIKit.apply(self)
	AudioManager.play_music("results")
	print("[结算] victory=%s kills=%d score=%.2f growth=%d" % [
		str(Flow.results.get("victory", false)),
		int(Flow.results.get("kills", 0)),
		float(Flow.results.get("base_score", 0.0)),
		int(Flow.results.get("growth_points", 0)),
	])
	_build()


func _build() -> void:
	var result: Dictionary = Flow.results
	var victory := bool(result.get("victory", false))
	var reason := String(result.get("reason", ""))
	var title := "城防失守"
	var seal_text := "城破"
	var endless := bool(result.get("is_endless", false))
	if endless:
		title = "无尽城破"
		seal_text = "无尽"
	elif reason.begins_with("斩将"):
		title = "斩将成功"
		seal_text = "大捷"
	elif reason.contains("护送"):
		title = "护撤成功"
		seal_text = "撤离"
	elif reason.begins_with("坚守"):
		title = "守城成功"
		seal_text = "城存"
	var accent: Color = UIKit.COL_GOLD if victory else Color(0.86, 0.30, 0.22)
	var chapter_id := String(result.get("chapter_id", ""))
	if endless:
		chapter_id = "endless"

	UIKit.background(self, UIKit.COL_BG)
	var art_id := "victory" if victory else "defeat"
	if victory and chapter_id == "ch01":
		art_id = "ch01_sacrifice"
	var art_path := "res://assets/ui/results/%s.png" % art_id
	if ResourceLoader.exists(art_path):
		var art := TextureRect.new()
		art.texture = load(art_path) as Texture2D
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(art)
		UIKit.full_rect(art)
		var shade := ResultShade.new()
		shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(shade)
		UIKit.full_rect(shade)
	else:
		var backdrop := ResultBackdrop.new()
		backdrop.victory = victory
		backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(backdrop)
		UIKit.full_rect(backdrop)
	UIKit.frame(self, 10 if Platform.is_handheld() else 20)

	var handheld := Platform.is_handheld()
	var margin := UIKit.margin(16 if handheld else 68)
	add_child(margin)
	UIKit.full_rect(margin)
	var root: BoxContainer
	if handheld:
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		var sheet := UIKit.styled_panel(Color(0.055, 0.050, 0.043, 0.94), Color(0.42, 0.37, 0.30, 0.72), 1, 4, 12, 8)
		margin.add_child(sheet)
		sheet.add_child(scroll)
		root = UIKit.vbox(14)
		root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(root)
	else:
		root = UIKit.hbox(56)
		margin.add_child(root)

	# ---------- 左：情绪与收获 ----------
	var left := UIKit.vbox(8 if handheld else 10)
	if not handheld:
		left.custom_minimum_size = Vector2(600, 0)
	root.add_child(left)
	left.add_child(UIKit.spacer(6 if handheld else 18))
	var chapter_name := ""
	if endless:
		chapter_name = "无尽守城"
	elif chapter_id != "":
		chapter_name = String(Content.chapter(chapter_id).get("name", ""))
	left.add_child(UIKit.label(("战报 · " + chapter_name) if chapter_name != "" else "战报", 16, UIKit.COL_MUTED))

	var title_row := UIKit.hbox(20)
	left.add_child(title_row)
	var title_label := UIKit.title(title, 44 if handheld else 78, accent)
	title_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
	title_label.add_theme_constant_override("shadow_offset_y", 4)
	title_row.add_child(title_label)
	var seal_box := UIKit.vbox(0)
	seal_box.add_child(UIKit.spacer(8 if handheld else 18))
	seal_box.add_child(UIKit.seal(seal_text, 40 if handheld else 60))
	title_row.add_child(seal_box)

	left.add_child(UIKit.label(reason, 14 if handheld else 20, Color(0.901, 0.819, 0.688)))
	left.add_child(UIKit.ornament(320.0 if handheld else 460.0, Color(accent.r, accent.g, accent.b, 0.7), true))
	left.add_child(UIKit.spacer(2 if handheld else 8))

	# 评分大字
	var score := int(round(float(result.get("base_score", 0.0)) * 100.0))
	var score_row := UIKit.hbox(14)
	left.add_child(score_row)
	_score_label = UIKit.label(str(score), 64 if handheld else 112, UIKit.COL_PAPER)
	score_row.add_child(_score_label)
	var score_side := UIKit.vbox(2)
	score_side.add_child(UIKit.spacer(12 if handheld else 34))
	score_side.add_child(UIKit.label("%", 24 if handheld else 40, UIKit.COL_PAPER))
	score_side.add_child(UIKit.label("本局评分", 12 if handheld else 15, UIKit.COL_MUTED))
	var note := "击杀 70% · 城防 30%"
	if String(result.get("score_mode", "")) == "escort":
		var weights: Dictionary = result.get("score_weights", {})
		note = "护撤 %d%% · 城防 %d%% · 击杀 %d%%" % [
			int(round(float(weights.get("survive", 0.35)) * 100.0)),
			int(round(float(weights.get("wall", 0.45)) * 100.0)),
			int(round(float(weights.get("kill", 0.20)) * 100.0)),
		]
	score_side.add_child(UIKit.label(note, 13, UIKit.COL_FAINT))
	score_row.add_child(score_side)

	# 收获
	var growth := int(result.get("growth_points", 0))
	var gain := UIKit.styled_panel(Color(0.85, 0.68, 0.35, 0.10), Color(0.85, 0.68, 0.35, 0.65), 1, 4, 20, 14)
	gain.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	left.add_child(gain)
	var gain_row := UIKit.hbox(16)
	gain.add_child(gain_row)
	_growth_label = UIKit.label("+%d" % growth, 30 if handheld else 40, UIKit.COL_GOLD)
	gain_row.add_child(_growth_label)
	var gain_text := UIKit.vbox(2)
	gain_row.add_child(gain_text)
	gain_text.add_child(UIKit.spacer(4))
	gain_text.add_child(UIKit.label("获颁功勋", 13 if handheld else 17, UIKit.COL_TEXT))
	var bonus := int(Content.balance_value("score.victory_bonus", 25))
	gain_text.add_child(UIKit.label(
		("含大捷嘉奖 +%d" % bonus) if victory else "虽败犹荣，仍按战绩授勋",
		13, UIKit.COL_MUTED
	))
	var merit_gain := int(result.get("merit_from_resources", 0))
	if merit_gain > 0:
		var merit_row := UIKit.hbox(4)
		gain_text.add_child(merit_row)
		merit_row.add_child(UIKit.label("余资折算", 12, UIKit.COL_MUTED))
		_merit_label = UIKit.label("+0", 13, UIKit.COL_JADE)
		merit_row.add_child(_merit_label)
		var stock: Dictionary = result.get("remaining_stock", {})
		gain_text.add_child(UIKit.label(
			"粮 %d ｜ 材 %d ｜ 金 %d" % [
				int(stock.get("food", 0)),
				int(stock.get("materials", 0)),
				int(stock.get("gold", 0)),
			],
			11, UIKit.COL_FAINT
		))
	var chapter_bonus := int(result.get("chapter_clear_bonus", 0))
	if chapter_bonus > 0:
		gain_text.add_child(UIKit.label("章节首通 +%d" % chapter_bonus, 13, UIKit.COL_GOLD_BRIGHT))
	if not handheld:
		left.add_child(UIKit.label(
			"累计功勋 %d ｜ 最高战绩 %d%%" % [Meta.growth_points, int(round(Meta.best_score * 100.0))],
			15, UIKit.COL_MUTED
		))
	if Meta.cheat_mode:
		left.add_child(UIKit.label("演武模式 · 本局不计入最佳战绩", 13, Color(0.92, 0.68, 0.38)))

	var supply: Dictionary = result.get("supply", {})
	if not supply.is_empty():
		var supply_panel := UIKit.styled_panel(Color(0.494, 0.449, 0.377, 0.12), Color(0.696, 0.632, 0.531, 0.55), 1, 4, 18, 10)
		supply_panel.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		left.add_child(supply_panel)
		var supply_box := UIKit.vbox(2)
		supply_panel.add_child(supply_box)
		supply_box.add_child(UIKit.label("本关缴获 · 下一局开局补给", 14, UIKit.COL_JADE))
		supply_box.add_child(UIKit.label(
			"食物 +%d ｜ 建材 +%d ｜ 黄金 +%d" % [
				int(supply.get("food", 0)),
				int(supply.get("materials", 0)),
				int(supply.get("gold", 0)),
			],
			17, UIKit.COL_TEXT
		))

	var left_fill := Control.new()
	left_fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(left_fill)

	var buttons := UIKit.hbox(12)
	left.add_child(buttons)
	var next_id := Meta.next_chapter_after(chapter_id)
	var can_tech := false
	for node: Variant in Content.list_of("tech"):
		if not (node is Dictionary):
			continue
		var tech_id := String(node.get("id", ""))
		if Meta.has_tech(tech_id) or Meta.growth_points < int(node.get("cost", 0)):
			continue
		var ok := true
		for req: Variant in node.get("requires", []):
			if not Meta.has_tech(String(req)):
				ok = false
				break
		if ok:
			can_tech = true
			break
	var focus_btn: Button
	if endless:
		focus_btn = UIKit.primary_button("再战无尽", func() -> void: Flow.start_endless(), 220, 20)
	elif next_id != "":
		var next_chapter := Content.chapter(next_id)
		focus_btn = UIKit.primary_button("下一关：%s" % String(next_chapter.get("name", next_id)), func() -> void: Flow.start_chapter(next_id), 240, 19)
	else:
		focus_btn = UIKit.primary_button("再战一章", func() -> void: Flow.to_chapter_select(), 220, 20)
	focus_btn.custom_minimum_size = Vector2(240, 52)
	buttons.add_child(focus_btn)
	var tech_action := func() -> void:
		if next_id != "":
			Flow.pending_next_chapter = next_id
		Flow.to_tech_tree()
	var tech_btn := UIKit.button(("永昌武库 · 可升级" if can_tech else "永昌武库"), tech_action, 0)
	tech_btn.custom_minimum_size = Vector2(170, 52)
	if can_tech:
		tech_btn.add_theme_color_override("font_color", UIKit.COL_GOLD_BRIGHT)
	buttons.add_child(tech_btn)
	var menu_btn := UIKit.ghost_button("返回主菜单", func() -> void: Flow.to_menu(), 0, 18)
	menu_btn.custom_minimum_size = Vector2(0, 52)
	buttons.add_child(menu_btn)
	if not handheld:
		left.add_child(UIKit.label(
			"功勋可用于永昌武库，提升后续战局的初始物资",
			13, Color(0.446, 0.452, 0.46)
		))

	# ---------- 右：战况明细 ----------
	var right := UIKit.vbox(10 if handheld else 14)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(right)
	right.add_child(UIKit.spacer(4 if handheld else 26))
	right.add_child(UIKit.label("战况", 13 if handheld else 15, UIKit.COL_GOLD))

	var tiles := GridContainer.new()
	tiles.columns = 2
	tiles.add_theme_constant_override("h_separation", 14)
	tiles.add_theme_constant_override("v_separation", 14)
	right.add_child(tiles)

	var wall_ratio := float(result.get("wall_ratio", 0.0))
	tiles.add_child(_tile("%d" % int(result.get("kills", 0)), "击杀", UIKit.COL_TEXT))
	var wall_tile := _tile("%d%%" % int(round(wall_ratio * 100.0)), "剩余城防  %d / %d" % [
		int(round(float(result.get("wall_hp", 0.0)))),
		int(round(float(result.get("wall_max_hp", 0.0)))),
	], _wall_color(wall_ratio))
	var wall_bar := UIKit.bar(_wall_color(wall_ratio), 6.0)
	wall_bar.value = clampf(wall_ratio * 100.0, 0.0, 100.0)
	wall_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	(wall_tile.get_child(0) as VBoxContainer).add_child(wall_bar)
	tiles.add_child(wall_tile)
	tiles.add_child(_tile("%.0f 秒" % float(result.get("elapsed", 0.0)), "坚守时长", UIKit.COL_TEXT))
	var deaths := int(result.get("hero_deaths", 0))
	tiles.add_child(_tile("%d" % deaths, "英雄倒地", UIKit.COL_TEXT if deaths == 0 else Color(0.90, 0.56, 0.42)))
	if endless:
		tiles.add_child(_tile("%d" % int(result.get("endless_bosses", 0)), "击退敌将", UIKit.COL_GOLD))

	if result.has("damage_stats"):
		var stats: Dictionary = result.get("damage_stats", {})
		var total := maxf(1.0, float(result.get("damage_total", 0.0)))
		var panel := UIKit.styled_panel(Color(0.093, 0.085, 0.071, 0.92), Color(0.361, 0.328, 0.276, 0.7), 1, 4, 18, 12)
		right.add_child(panel)
		var box := UIKit.vbox(6)
		panel.add_child(box)
		box.add_child(UIKit.label("伤害构成", 15, UIKit.COL_GOLD))
		var rows := [
			["hero", "英雄", UIKit.COL_GOLD],
			["ally", "友军", UIKit.COL_BLUE],
			["tower", "防御塔", UIKit.COL_JADE],
		]
		for entry: Array in rows:
			var key := String(entry[0])
			var label_text := String(entry[1])
			var color: Color = entry[2]
			var value := float(stats.get(key, 0.0))
			var share := value / total
			var row := UIKit.hbox(8)
			box.add_child(row)
			var name_label := UIKit.label(label_text, 14, color)
			name_label.custom_minimum_size = Vector2(74, 0)
			row.add_child(name_label)
			var value_label := UIKit.label("%d" % int(round(value)), 15, UIKit.COL_TEXT)
			value_label.custom_minimum_size = Vector2(78, 0)
			row.add_child(value_label)
			var pct_label := UIKit.label("%d%%" % int(round(share * 100.0)), 13, UIKit.COL_MUTED)
			pct_label.custom_minimum_size = Vector2(44, 0)
			row.add_child(pct_label)
			var bar := UIKit.bar(color, 5.0)
			bar.value = clampf(share * 100.0, 0.0, 100.0)
			bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
			row.add_child(bar)
		if float(stats.get("other", 0.0)) > 0.0:
			var other_share := float(stats.get("other", 0.0)) / total
			box.add_child(UIKit.label("其他/环境  %d  ·  %d%%" % [int(round(float(stats.get("other", 0.0)))), int(round(other_share * 100.0))], 12, UIKit.COL_FAINT))

	if result.has("boss_name") and String(result.get("boss_name", "")) != "":
		var boss := UIKit.styled_panel(Color(0.62, 0.16, 0.11, 0.12), Color(0.62, 0.16, 0.11, 0.6), 1, 4, 18, 12)
		right.add_child(boss)
		var boss_row := UIKit.hbox(12)
		boss.add_child(boss_row)
		boss_row.add_child(UIKit.label("本局主将", 14, Color(0.92, 0.52, 0.42)))
		boss_row.add_child(UIKit.title(String(result.get("boss_name", "")), 22, UIKit.COL_PAPER))

	var narrative_text := String(result.get("narrative", ""))
	if narrative_text != "":
		var narrative_panel := UIKit.paper_panel(UIKit.COL_BRONZE)
		right.add_child(narrative_panel)
		var narrative_box := UIKit.vbox(4)
		narrative_panel.add_child(narrative_box)
		narrative_box.add_child(UIKit.title("战局纪事", 20, UIKit.COL_RED))
		var narrative_label := UIKit.label(narrative_text, 15, UIKit.COL_INK)
		narrative_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		narrative_box.add_child(narrative_label)

	var advice_style := UIKit.style(Color(0.093, 0.085, 0.071, 0.95), UIKit.COL_GOLD, 0, 3, 18, 14)
	advice_style.border_width_left = 3
	var advice_panel := PanelContainer.new()
	advice_panel.add_theme_stylebox_override("panel", advice_style)
	right.add_child(advice_panel)
	var advice_box := UIKit.vbox(4)
	advice_panel.add_child(advice_box)
	advice_box.add_child(UIKit.label("幕僚复盘 · 再战筹谋", 14, UIKit.COL_GOLD))
	var advice_label := UIKit.label(_advice(result), 16)
	advice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	advice_box.add_child(advice_label)

	# 动效
	UIKit.pop_in(title_row, 0.0, 0.7)
	UIKit.pop_in(score_row, 0.35)
	UIKit.pop_in(gain, 0.75)
	UIKit.pop_in(right, 0.5, 0.5)
	if not Meta.qa_mode:
		_count_up(_score_label, score, 0.35, 1.1, "%d")
		_count_up(_growth_label, growth, 0.85, 0.9, "+%d")
		if _merit_label != null:
			_count_up(_merit_label, merit_gain, 0.95, 0.55, "+%d")
		AudioManager.play_sfx("ui_click", -14.0)
	focus_btn.grab_focus.call_deferred()


func _tile(value: String, caption: String, color: Color) -> PanelContainer:
	var p := UIKit.styled_panel(Color(0.093, 0.085, 0.071, 0.92), Color(0.361, 0.328, 0.276, 0.8), 1, 4, 18, 14)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := UIKit.vbox(4)
	p.add_child(box)
	box.add_child(UIKit.label(value, 34, color))
	box.add_child(UIKit.label(caption, 14, UIKit.COL_MUTED))
	return p


func _wall_color(ratio: float) -> Color:
	if ratio >= 0.6:
		return UIKit.COL_JADE
	if ratio >= 0.3:
		return Color(0.92, 0.70, 0.36)
	return Color(0.88, 0.34, 0.26)


func _count_up(target: Label, final_value: int, delay: float, duration: float, fmt: String) -> void:
	target.text = fmt % 0
	var tw := create_tween()
	tw.tween_interval(delay)
	# 用 WeakRef 避免玩家在数字滚动期间点“下一关/武库”时，lambda 捕获已释放的 Label。
	var ref: WeakRef = weakref(target)
	tw.tween_method(func(v: float) -> void:
		var label: Label = ref.get_ref() as Label
		if label != null:
			label.text = fmt % int(round(v))
	, 0.0, float(final_value), duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


func _add_row(parent: VBoxContainer, title: String, value: String) -> void:
	var row := UIKit.hbox(12)
	parent.add_child(row)
	var left := UIKit.label(title, 17, UIKit.COL_MUTED)
	left.custom_minimum_size = Vector2(430, 0)
	row.add_child(left)
	row.add_child(UIKit.label(value, 18, UIKit.COL_TEXT))


func _advice(result: Dictionary) -> String:
	if bool(result.get("is_endless", false)):
		return "无尽模式：优先保证前排不断线、维修材料留到城防过半；敌将归来前把技能和塔火留好。"
	var victory := bool(result.get("victory", false))
	var wall_ratio := float(result.get("wall_ratio", 0.0))
	var kills := int(result.get("kills", 0))
	var kill_reference := maxi(1, int(result.get("kill_reference", 300)))
	if not victory:
		return "城防归零：下一局优先保证一队近战顶在前排，并把建材留给维修；资源紧张时少换塔、多补兵。"
	if wall_ratio < 0.35:
		return "城防吃紧：下一局可多带刀盾兵、提前选择“修城良法”，并优先升级火炮塔清理攻城单位。"
	if String(result.get("chapter_id", "")) == "ch01":
		return "护撤成功：下一局可尝试多清敌拿额外功勋；若求稳，继续把建材留给城门。"
	if kills < int(kill_reference * 0.55):
		return "击杀偏少：试试精兵远程 + 火铳塔，把火力集中在敌军进入塔射程的入口。"
	return "守得很稳：可以尝试更激进的开局筹措，用功勋强化永昌武库，稳步壮大后再战强敌。"


class ResultShade extends Control:
	func _draw() -> void:
		var w := size.x
		var h := size.y
		var steps := 96
		for i in steps:
			var t := float(i) / float(steps)
			var alpha := lerpf(0.78, 0.0, t)
			var x := w * 0.72 * t
			draw_rect(Rect2(x, 0, w * 0.72 / float(steps), h), Color(0.035, 0.032, 0.026, alpha))
		draw_rect(Rect2(0, h * 0.80, w, h * 0.20), Color(0.035, 0.032, 0.026, 0.30))


class ResultBackdrop extends Control:
	var victory: bool = true

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var glow := Color(0.95, 0.68, 0.30) if victory else Color(0.80, 0.20, 0.14)
		var c := Vector2(w * 0.24, h * 0.30)
		for i in 9:
			draw_circle(c, 120.0 + i * 70.0, Color(glow.r, glow.g, glow.b, 0.010))
		# 右侧淡淡的巨字水印：深蓝底上只留一点冷光，不再铺暖棕。
		var f := UIKit.title_font()
		var mark := "胜" if victory else "败"
		draw_string(f, Vector2(w * 0.70, h * 0.92), mark, HORIZONTAL_ALIGNMENT_LEFT, -1, 520, Color(0.42, 0.62, 0.86, 0.035))
		# 底部深蓝雾
		var clear := Color(0.062, 0.057, 0.048, 0.0)
		var low := Color(0.062, 0.057, 0.048, 0.32)
		draw_polygon(
			PackedVector2Array([Vector2(0, h * 0.6), Vector2(w, h * 0.6), Vector2(w, h), Vector2(0, h)]),
			PackedColorArray([clear, clear, low, low])
		)
