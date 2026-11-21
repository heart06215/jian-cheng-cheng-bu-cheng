extends Control
## 主菜单。


func _ready() -> void:
	UIKit.apply(self)
	AudioManager.play_music("prep")
	_build()


func _build() -> void:
	UIKit.background(self, UIKit.COL_BG)
	UIKit.frame(self, 26)
	_add_vignette()
	_add_gate_art()

	var margin := UIKit.margin(64)
	add_child(margin)
	UIKit.full_rect(margin)
	var root := UIKit.vbox(10)
	margin.add_child(root)

	root.add_child(UIKit.spacer(60))
	var title_row := UIKit.hbox(18)
	title_row.add_child(UIKit.title("永 昌 堡", 84, UIKit.COL_GOLD))
	title_row.add_child(UIKit.seal("永昌", 52))
	root.add_child(title_row)
	root.add_child(UIKit.label("守城 Roguelite · 历史背景下的模拟守城", 24, UIKit.COL_MUTED))
	root.add_child(UIKit.spacer(6))

	var desc := UIKit.label(
		"筑堡、屯田、募兵，然后在同一片战场上自由切换“战略”与“英雄”两种模式，\n"
		+ "守住共享城防耐久，迎战不断增强的海寇与随机主将。",
		18,
		UIKit.COL_TEXT
	)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(760, 0)
	root.add_child(desc)

	root.add_child(UIKit.spacer(26))
	var buttons := UIKit.vbox(10)
	buttons.custom_minimum_size = Vector2(300, 0)
	buttons.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	root.add_child(buttons)
	buttons.add_child(UIKit.button("开始游戏", _on_start, 300))
	buttons.add_child(UIKit.button("局外科技", func() -> void: Flow.to_tech_tree(), 300))
	buttons.add_child(UIKit.button("史实与虚构图鉴", _on_codex, 300))
	buttons.add_child(UIKit.button("操作说明", _on_help, 300))
	buttons.add_child(UIKit.button("设置", _on_settings, 300))
	buttons.add_child(UIKit.button("退出", _on_quit, 300))

	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(fill)

	var footer := UIKit.hbox(24)
	root.add_child(footer)
	footer.add_child(UIKit.label(_meta_text(), 16, UIKit.COL_MUTED))
	var footer_gap := Control.new()
	footer_gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(footer_gap)
	footer.add_child(UIKit.label("v0.1.0 · 灰盒垂直切片", 15, Color(0.45, 0.48, 0.52)))


func _add_vignette() -> void:
	var accent := ColorRect.new()
	accent.color = Color(0.85, 0.70, 0.36, 0.10)
	accent.mouse_filter = Control.MOUSE_FILTER_IGNORE
	accent.custom_minimum_size = Vector2(0, 4)
	accent.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	accent.offset_top = 118
	accent.offset_bottom = 122
	add_child(accent)


func _add_gate_art() -> void:
	var art := Control.new()
	art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(art)
	art.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	art.offset_left = -740
	art.offset_right = -30
	art.offset_top = -400
	art.offset_bottom = -24

	var stone := Color(0.52, 0.49, 0.43, 0.55)
	var dark_stone := Color(0.34, 0.32, 0.28, 0.65)
	var wood := Color(0.20, 0.14, 0.10, 0.85)
	var banner := Color(0.62, 0.20, 0.17, 0.85)
	var gold := Color(0.85, 0.70, 0.36, 0.5)

	# 城墙与城垛
	_box(art, 0, 210, 710, 160, stone)
	for i in 7:
		_box(art, 12 + i * 100, 172, 58, 40, stone)
	# 城门洞与门楼
	_box(art, 262, 250, 190, 120, dark_stone)
	_box(art, 278, 262, 158, 96, wood)
	_box(art, 250, 238, 214, 16, dark_stone)
	_box(art, 238, 204, 238, 26, dark_stone)
	_box(art, 258, 178, 198, 26, stone)
	# 布旗
	for x: int in [150, 500]:
		_box(art, x, 226, 38, 112, banner)
		_box(art, x, 226, 38, 12, gold)
	# 城门金边
	_box(art, 262, 242, 190, 6, gold)


func _box(parent: Control, x: int, y: int, width: int, height: int, color_value: Color) -> void:
	var rect := ColorRect.new()
	rect.color = color_value
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.position = Vector2(x, y)
	rect.size = Vector2(width, height)
	parent.add_child(rect)


func _meta_text() -> String:
	return "局外发展点数 %d ｜ 最佳评分 %d%% ｜ 出战 %d 场 / 胜 %d 场" % [
		Meta.growth_points,
		int(round(Meta.best_score * 100.0)),
		Meta.battles_played,
		Meta.victories,
	]


func _on_start() -> void:
	Flow.to_chapter_select()


func _on_codex() -> void:
	CodexPanel.open(self)


func _on_settings() -> void:
	SettingsPanel.open(self)


func _on_help() -> void:
	var overlay := Control.new()
	add_child(overlay)
	UIKit.full_rect(overlay)
	UIKit.background(overlay, Color(0, 0, 0, 0.72))

	var center := CenterContainer.new()
	overlay.add_child(center)
	UIKit.full_rect(center)
	var panel := UIKit.panel()
	center.add_child(panel)
	var box := UIKit.vbox(10)
	panel.add_child(box)
	box.add_child(UIKit.label("操作说明（Windows 键鼠）", 24, UIKit.COL_GOLD))
	var text := UIKit.label(
		"WASD 移动　　鼠标指向决定攻击朝向　　左键攻击\n"
		+ "Space 闪避　　E 释放武器技能　　Tab 切换战略 / 英雄模式\n\n"
		+ "战略模式：全局时间 25%，镜头拉高，英雄由最低限度 AI 接管，\n"
		+ "可以同时处理经营、修复城防与塔型改造。\n"
		+ "英雄死亡不会直接失败：可花资源快速复活，或等待免费复活。",
		18
	)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(640, 0)
	box.add_child(text)
	var close := UIKit.button("知道了", func() -> void: overlay.queue_free(), 200)
	box.add_child(close)


func _on_quit() -> void:
	get_tree().quit()
