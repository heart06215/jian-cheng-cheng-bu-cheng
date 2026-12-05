extends Control
## 章节选择：三章战役和一章无尽守城。
## 史实/虚构边界仍然标注在卡片上（徽记 + 可展开注记），只是不再和玩法说明抢同一行。

const NUMERALS := ["壹", "贰", "叁", "肆", "伍", "陆"]


func _ready() -> void:
	UIKit.apply(self)
	AudioManager.play_music("menu")
	_build()


func _build() -> void:
	var handheld := Platform.is_handheld()
	var short_screen := get_viewport_rect().size.y <= 920.0
	UIKit.background(self, UIKit.COL_BG)
	var glow := ChapterBackdrop.new()
	glow.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(glow)
	UIKit.full_rect(glow)
	UIKit.frame(self, 10 if handheld else 18)
	var margin := UIKit.margin(20 if handheld else (30 if short_screen else 52))
	add_child(margin)
	UIKit.full_rect(margin)
	var root := UIKit.vbox(10)
	margin.add_child(root)

	var header := UIKit.hbox(16)
	root.add_child(header)
	var head_text := UIKit.vbox(4)
	head_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(head_text)
	head_text.add_child(UIKit.title("征战纪略", 30 if handheld else (34 if short_screen else 42), UIKit.COL_GOLD))
	var intro_text := "战役逐章解锁 · 无尽守城可直接挑战" if handheld else "前三章战役逐章解锁，演武模式可自由选关；无尽守城可直接挑战。"
	var intro := UIKit.label(intro_text, 11 if handheld else (13 if short_screen else 15), UIKit.COL_MUTED)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if not handheld:
		head_text.add_child(intro)
	if Meta.cheat_mode:
		var cheat_chip := UIKit.chip("演武模式 · 全章开放", UIKit.COL_GOLD, 13)
		cheat_chip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		header.add_child(cheat_chip)
	var back := UIKit.ghost_button("‹ 返回主菜单", func() -> void: Flow.to_menu(), 0, 17)
	back.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	header.add_child(back)

	if handheld:
		root.add_child(intro)
	root.add_child(UIKit.ornament(maxf(240.0, get_viewport_rect().size.x - (40.0 if handheld else 104.0)), Color(0.536, 0.487, 0.409, 0.45)))
	root.add_child(UIKit.spacer(2 if handheld else 6))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.follow_focus = true
	# 触屏轻点会被 ScrollContainer 当成微小拖动吃掉“进入备战”的松开事件；
	# 给 12px 死区，让手指轻点仍按按钮处理，真正拖动才滚动。
	scroll.scroll_deadzone = 12
	root.add_child(scroll)
	var list := GridContainer.new()
	list.columns = 1 if handheld else (4 if get_viewport_rect().size.x >= 1480.0 else 2)
	list.add_theme_constant_override("h_separation", 16)
	list.add_theme_constant_override("v_separation", 10)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)

	var index := 0
	var first_action: Button = null
	var entries := Content.list_of("chapters").duplicate()
	var endless := Content.endless()
	if not endless.is_empty():
		entries.append(endless)
	for entry: Variant in entries:
		if entry is Dictionary:
			var card := _make_card(entry, index)
			list.add_child(card)
			UIKit.pop_in(card, 0.08 + index * 0.09)
			var action := card.find_child("StartButton", true, false) as Button
			if first_action == null and action != null and not action.disabled:
				first_action = action
			index += 1
	# 掌机/手柄：进入选关后直接把焦点放在首个可出征按钮，A 键即可确认。
	if first_action != null and Platform.is_gamepad_mode():
		first_action.grab_focus.call_deferred()


func _make_card(chapter: Dictionary, index: int) -> Control:
	var handheld := Platform.is_handheld()
	var chapter_id := String(chapter.get("id", ""))
	var endless := bool(chapter.get("endless", false))
	var locked := not Flow.can_start_chapter(chapter_id)
	var tutorial := bool(chapter.get("tutorial", false))
	var window_size: Vector2 = get_viewport_rect().size
	var compact: bool = Platform.is_handheld() or window_size.y <= 920.0 or (window_size.y > 0.0 and window_size.x / window_size.y >= 2.0)
	var accent: Color = UIKit.COL_JADE if tutorial else UIKit.COL_GOLD
	if locked:
		accent = Color(0.60, 0.56, 0.50)

	var normal_style := UIKit.style(Color(0.078, 0.071, 0.06, 0.97), Color(0.384, 0.349, 0.294, 0.85), 1, 4, 20, 14)
	normal_style.border_width_top = 3
	normal_style.border_color = Color(0.384, 0.349, 0.294, 0.85)
	var hover_style: StyleBoxFlat = normal_style.duplicate()
	hover_style.bg_color = Color(0.101, 0.092, 0.077, 0.98)
	hover_style.border_color = Color(accent.r, accent.g, accent.b, 0.95)
	hover_style.shadow_color = Color(accent.r, accent.g, accent.b, 0.18)
	hover_style.shadow_size = 14

	var card := PanelContainer.new()
	card.name = "Chapter_" + chapter_id
	card.add_theme_stylebox_override("panel", normal_style)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	card.mouse_entered.connect(func() -> void: card.add_theme_stylebox_override("panel", hover_style))
	card.mouse_exited.connect(func() -> void: card.add_theme_stylebox_override("panel", normal_style))

	var box := UIKit.vbox(4 if handheld else (6 if compact else 10))
	card.add_child(box)

	var banner_path := "res://assets/ui/chapters/%s.png" % ("ch03" if endless else chapter_id)
	if ResourceLoader.exists(banner_path):
		var banner := TextureRect.new()
		banner.texture = load(banner_path) as Texture2D
		banner.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		banner.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		banner.custom_minimum_size = Vector2(0, 40.0 if handheld else (48.0 if compact else clampf(get_viewport_rect().size.y * 0.12, 84.0, 132.0)))
		banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		if locked:
			banner.modulate = Color(0.68, 0.68, 0.72, 0.78)
		elif endless:
			banner.modulate = Color(0.78, 0.65, 0.62)
		box.add_child(banner)

	# 章序 + 年代；无尽守城不是历史章节，不标“第四章”。
	var head := UIKit.hbox(14)
	box.add_child(head)
	if endless:
		head.add_child(UIKit.chip("无尽模式", accent, 13))
	else:
		var numeral := UIKit.title("第" + String(NUMERALS[mini(index, NUMERALS.size() - 1)]) + "章", 20 if compact else 22, Color(accent.r, accent.g, accent.b, 0.95))
		head.add_child(numeral)
	head.add_child(UIKit.hspacer())
	if tutorial:
		head.add_child(UIKit.chip("序章 · 初阵", UIKit.COL_JADE, 13))
	elif locked:
		head.add_child(UIKit.chip("未解锁", Color(0.60, 0.56, 0.50), 13))

	var name_label := UIKit.title(String(chapter.get("name", "未命名章节")), 22 if handheld else (26 if compact else 32), UIKit.COL_PAPER)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.max_lines_visible = 1
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(name_label)
	var era := String(chapter.get("era", ""))
	if era.contains("·"):
		era = era.split("·")[0].strip_edges()
	if not handheld:
		box.add_child(UIKit.label(era, 13 if compact else 14, Color(0.74, 0.62, 0.44)))

	# 史实边界徽记
	var tags := HFlowContainer.new()
	tags.add_theme_constant_override("h_separation", 6)
	tags.add_theme_constant_override("v_separation", 6)
	box.add_child(tags)
	var history_status := String(chapter.get("history_status", ""))
	if history_status != "":
		for part: String in history_status.split("；"):
			var short := part.split("（")[0].strip_edges()
			if short != "":
				var is_history := short.begins_with("史实")
				tags.add_child(UIKit.chip(short, Color(0.86, 0.40, 0.32) if is_history else Color(0.685, 0.622, 0.523), 13))
	elif bool(chapter.get("is_fictional", true)):
		tags.add_child(UIKit.chip("烽火守城", Color(0.685, 0.622, 0.523), 13))

	if not compact:
		box.add_child(UIKit.ornament(240.0, Color(0.536, 0.487, 0.409, 0.6), true))

	var desc := UIKit.label(String(chapter.get("desc", "")), 15, Color(0.901, 0.819, 0.688))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(300, 0)
	desc.max_lines_visible = 1 if handheld or window_size.x < 1480.0 else (2 if compact else 3)
	desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	box.add_child(desc)

	# 目标：本局最该记住的一句话
	var objective_text := String(chapter.get("objective", ""))
	if objective_text != "":
		var obj_style := UIKit.style(Color(0.62, 0.16, 0.11, 0.14), UIKit.COL_RED, 0, 2, 10 if compact else 14, 6 if compact else 10)
		obj_style.border_width_left = 3
		var obj := PanelContainer.new()
		obj.add_theme_stylebox_override("panel", obj_style)
		box.add_child(obj)
		var obj_box := UIKit.vbox(2)
		obj.add_child(obj_box)
		obj_box.add_child(UIKit.label("本局目标", 12, Color(0.92, 0.52, 0.42)))
		var obj_label := UIKit.label(objective_text, 14 if compact else 15, UIKit.COL_TEXT)
		obj_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		obj_label.custom_minimum_size = Vector2(280, 0)
		obj_label.max_lines_visible = 1 if handheld else 2
		obj_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		obj_box.add_child(obj_label)

	# 关键数字
	var stats := UIKit.hbox(12 if compact else 18)
	box.add_child(stats)
	var value_size := 20 if compact else 24
	if endless:
		var params: Dictionary = chapter.get("endless_params", {})
		stats.add_child(UIKit.stat_block("不限时", "坚守时长", UIKit.COL_TEXT, value_size))
		stats.add_child(UIKit.stat_block("%.0f 秒" % float(params.get("boss_first", 60.0)), "首轮敌将", UIKit.COL_GOLD, value_size))
	else:
		stats.add_child(UIKit.stat_block("%.0f 秒" % float(chapter.get("battle_seconds", 240.0)), "决战时长", UIKit.COL_TEXT, value_size))
		var threshold := int(chapter.get("boss_kill_threshold", 260))
		var deadline := float(chapter.get("boss_deadline", 165.0))
		if threshold >= 9999:
			stats.add_child(UIKit.stat_block("护族撤离", "王沛、王德断后", UIKit.COL_JADE, value_size))
		else:
			stats.add_child(UIKit.stat_block("%d 斩" % threshold, "敌将现身", UIKit.COL_TEXT, value_size))
		if deadline < 9999.0:
			stats.add_child(UIKit.stat_block("%.0f 秒" % deadline, "最晚现身", UIKit.COL_TEXT, value_size))

	# 史料注记（默认收起；短屏/手机不构建，避免卡片过高与未挂树节点泄漏）
	if not compact:
		var notes := UIKit.vbox(4)
		notes.visible = false
		var season_note := String(chapter.get("season_note", ""))
		if season_note != "":
			var n := UIKit.label(season_note, 13, Color(0.652, 0.593, 0.498))
			n.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			n.custom_minimum_size = Vector2(280, 0)
			notes.add_child(n)
		if String(chapter.get("source", "")) != "":
			var source := UIKit.label("出处：" + String(chapter.get("source", "")), 12, Color(0.544, 0.494, 0.415))
			source.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			source.custom_minimum_size = Vector2(280, 0)
			notes.add_child(source)
		if notes.get_child_count() > 0:
			var toggle := UIKit.ghost_button("▸ 史料注记", Callable(), 0, 14)
			toggle.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			toggle.pressed.connect(func() -> void:
				notes.visible = not notes.visible
				toggle.text = ("▾ 史料注记" if notes.visible else "▸ 史料注记")
			)
			box.add_child(toggle)
			box.add_child(notes)

	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(fill)

	# 出征
	var lock_reason := ""
	if locked:
		var prev_id := Meta.chapter_previous(chapter_id)
		lock_reason = "尚未解锁"
		if prev_id != "":
			lock_reason = "通关「%s」后解锁" % String(Content.chapter(prev_id).get("name", prev_id))
	var action := UIKit.hbox(10)
	box.add_child(action)
	var start_btn := UIKit.primary_button("尚未解锁" if locked else "进入备战", Callable(), 0, 17 if handheld else 19)
	start_btn.custom_minimum_size = Vector2(0, 38 if handheld else 44)
	start_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start_btn.name = "StartButton"
	start_btn.disabled = locked
	if not locked:
		start_btn.pressed.connect(func() -> void: Flow.start_chapter(chapter_id))
		start_btn.tooltip_text = "备战不限时；物资有限，开战后不可再募新兵"
	else:
		start_btn.tooltip_text = lock_reason
	action.add_child(start_btn)
	# 已解锁/未解锁都保留同一行底部提示，方便扫视同一排卡片。
	var bottom_hint := lock_reason if locked else "备战不限时；开战后不可再募新兵"
	var hint_label := UIKit.label(bottom_hint, 12, Color(0.62, 0.58, 0.52))
	hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(hint_label)
	return card


class ChapterBackdrop extends Control:
	func _draw() -> void:
		var w := size.x
		var h := size.y
		var top := Color(0.029, 0.026, 0.022, 0.0)
		var deep_blue := Color(0.108, 0.099, 0.083, 0.38)
		draw_polygon(
			PackedVector2Array([Vector2(0, h * 0.45), Vector2(w, h * 0.45), Vector2(w, h), Vector2(0, h)]),
			PackedColorArray([top, top, deep_blue, deep_blue])
		)
