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
	UIKit.background(self, Color("0d1016"))
	var result: Dictionary = Flow.results
	var victory := bool(result.get("victory", false))

	var margin := UIKit.margin(64)
	add_child(margin)
	UIKit.full_rect(margin)
	var root := UIKit.vbox(12)
	margin.add_child(root)

	root.add_child(UIKit.spacer(28))
	root.add_child(UIKit.label("守 城 成 功" if victory else "城 防 失 守", 52, UIKit.COL_GOLD if victory else UIKit.COL_RED))
	root.add_child(UIKit.label(String(result.get("reason", "")), 20, UIKit.COL_MUTED))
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

	root.add_child(UIKit.spacer(12))
	root.add_child(UIKit.label(
		"累计发展点数 %d ｜ 最佳评分 %d%%" % [Meta.growth_points, int(round(Meta.best_score * 100.0))],
		17,
		UIKit.COL_MUTED
	))
	root.add_child(UIKit.spacer(16))

	var buttons := UIKit.hbox(12)
	root.add_child(buttons)
	buttons.add_child(UIKit.button("再战一章", func() -> void: Flow.to_chapter_select(), 200))
	buttons.add_child(UIKit.button("返回主菜单", func() -> void: Flow.to_menu(), 200))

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
