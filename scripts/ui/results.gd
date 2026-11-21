extends Control
## 结算界面：击杀 70% + 城防 30%，胜利额外奖励。


func _ready() -> void:
	UIKit.apply(self)
	print("[结算] victory=%s kills=%d score=%.2f growth=%d" % [
		str(Flow.results.get("victory", false)),
		int(Flow.results.get("kills", 0)),
		float(Flow.results.get("base_score", 0.0)),
		int(Flow.results.get("growth_points", 0)),
	])
	_build()


func _build() -> void:
	UIKit.background(self, UIKit.COL_BG)
	UIKit.frame(self, 20)
	var result: Dictionary = Flow.results
	var victory := bool(result.get("victory", false))
	var reason := String(result.get("reason", ""))
	var title := "城 防 失 守"
	if reason.begins_with("斩将"):
		title = "斩 将 成 功"
	elif reason.begins_with("坚守"):
		title = "守 城 成 功"

	var margin := UIKit.margin(64)
	add_child(margin)
	UIKit.full_rect(margin)
	var root := UIKit.vbox(12)
	margin.add_child(root)

	root.add_child(UIKit.spacer(28))
	root.add_child(UIKit.title(title, 54, UIKit.COL_GOLD if victory else UIKit.COL_RED))
	root.add_child(UIKit.label(reason, 20, UIKit.COL_MUTED))
	root.add_child(UIKit.label("本局种子 %s ｜ 章节 %s" % [
		str(result.get("seed", 0)),
		String(result.get("chapter_id", "")),
	], 14, UIKit.COL_MUTED))
	root.add_child(UIKit.spacer(18))

	var stats := UIKit.panel(UIKit.COL_PANEL_LIGHT)
	stats.custom_minimum_size = Vector2(720, 0)
	root.add_child(stats)
	var grid := UIKit.vbox(8)
	stats.add_child(grid)

	_add_row(grid, "击杀数", "%d" % int(result.get("kills", 0)))
	_add_row(grid, "剩余城防", "%d / %d（%d%%）" % [
		int(round(float(result.get("wall_hp", 0.0)))),
		int(round(float(result.get("wall_max_hp", 0.0)))),
		int(round(float(result.get("wall_ratio", 0.0)) * 100.0)),
	])
	_add_row(grid, "基础评分（击杀 70% / 城防 30%）", "%d%%" % int(round(float(result.get("base_score", 0.0)) * 100.0)))
	var bonus := int(Content.balance_value("score.victory_bonus", 25))
	_add_row(grid, "胜利额外加成", ("+%d 发展点" % bonus) if victory else "无（失败仍按战绩结算）")
	_add_row(grid, "获得永久发展点数", "%d" % int(result.get("growth_points", 0)))
	_add_row(grid, "出战时长（游戏时间）", "%.0f 秒" % float(result.get("elapsed", 0.0)))

	if result.has("boss_name"):
		_add_row(grid, "本局主将", String(result.get("boss_name", "")))
	_add_row(grid, "英雄倒地次数", "%d" % int(result.get("hero_deaths", 0)))

	root.add_child(UIKit.spacer(12))
	root.add_child(UIKit.label(
		"累计发展点数 %d ｜ 最佳评分 %d%%" % [Meta.growth_points, int(round(Meta.best_score * 100.0))],
		17,
		UIKit.COL_MUTED
	))
	root.add_child(UIKit.spacer(16))

	var narrative_text := String(result.get("narrative", ""))
	if narrative_text != "":
		var narrative_panel := UIKit.panel(UIKit.COL_PANEL)
		narrative_panel.custom_minimum_size = Vector2(720, 0)
		root.add_child(narrative_panel)
		var narrative_box := UIKit.vbox(4)
		narrative_panel.add_child(narrative_box)
		narrative_box.add_child(UIKit.label("战局纪事", 15, UIKit.COL_GOLD))
		var narrative_label := UIKit.label(narrative_text, 16)
		narrative_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		narrative_box.add_child(narrative_label)

	var advice := _advice(result)
	var advice_panel := UIKit.panel(UIKit.COL_PANEL)
	advice_panel.custom_minimum_size = Vector2(720, 0)
	root.add_child(advice_panel)
	var advice_box := UIKit.vbox(4)
	advice_panel.add_child(advice_box)
	advice_box.add_child(UIKit.label("下一局建议", 15, UIKit.COL_GOLD))
	var advice_label := UIKit.label(advice, 16)
	advice_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	advice_box.add_child(advice_label)

	var buttons := UIKit.hbox(12)
	root.add_child(buttons)
	var seed_value := int(result.get("seed", 0))
	var chapter_id := String(result.get("chapter_id", ""))
	if seed_value != 0 and chapter_id != "":
		buttons.add_child(UIKit.button("同种子重开", func() -> void: Flow.start_chapter(chapter_id, seed_value), 180))
	buttons.add_child(UIKit.button("再战一章", func() -> void: Flow.to_chapter_select(), 180))
	buttons.add_child(UIKit.button("返回主菜单", func() -> void: Flow.to_menu(), 180))

	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(fill)
	root.add_child(UIKit.label("永久成长当前为占位平衡：发展点数按比例提高起始资源与可用储量。", 14, Color(0.48, 0.5, 0.54)))


func _add_row(parent: VBoxContainer, title: String, value: String) -> void:
	var row := UIKit.hbox(12)
	parent.add_child(row)
	var left := UIKit.label(title, 17, UIKit.COL_MUTED)
	left.custom_minimum_size = Vector2(430, 0)
	row.add_child(left)
	row.add_child(UIKit.label(value, 18, UIKit.COL_TEXT))


func _advice(result: Dictionary) -> String:
	var victory := bool(result.get("victory", false))
	var wall_ratio := float(result.get("wall_ratio", 0.0))
	var kills := int(result.get("kills", 0))
	var kill_reference := maxi(1, int(result.get("kill_reference", 300)))
	if not victory:
		return "城防归零：下一局优先保证一队近战顶在前排，并把建材留给维修；资源紧张时少换塔、多补兵。"
	if wall_ratio < 0.35:
		return "城防吃紧：下一局可多带刀盾兵、提前选择“修城良法”，并优先升级火炮塔清理攻城单位。"
	if kills < int(kill_reference * 0.55):
		return "击杀偏少：试试精兵远程 + 火铳塔，把火力集中在敌军进入塔射程的入口。"
	return "守得很稳：可以尝试更激进的高经济开局，用局外发展点数滚雪球，再挑战更高难度章节。"
