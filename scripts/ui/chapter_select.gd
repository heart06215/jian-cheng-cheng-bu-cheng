extends Control
## 章节选择：三章均开放；章节卡片标注史实事件与游戏化战斗边界。

func _ready() -> void:
	UIKit.apply(self)
	AudioManager.play_music("prep")
	_build()


func _build() -> void:
	UIKit.background(self, UIKit.COL_BG)
	UIKit.frame(self, 18)
	var margin := UIKit.margin(48)
	add_child(margin)
	UIKit.full_rect(margin)
	var root := UIKit.vbox(12)
	margin.add_child(root)

	var header := UIKit.hbox(16)
	root.add_child(header)
	header.add_child(UIKit.title("选择历史章节", 34, UIKit.COL_GOLD))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(gap)
	header.add_child(UIKit.button("返回主菜单", func() -> void: Flow.to_menu(), 130))

	root.add_child(UIKit.label(
		"章节锚定史料事件，固定历史背景与核心目标，随机化资源储量、敌人组合与主将；具体战斗为游戏化模拟，章节卡片标注史实/虚构边界。",
		16,
		UIKit.COL_MUTED
	))
	root.add_child(UIKit.spacer(6))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)
	var list := UIKit.vbox(12)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)

	for entry: Variant in Content.list_of("chapters"):
		if entry is Dictionary:
			list.add_child(_make_card(entry))


func _make_card(chapter: Dictionary) -> Control:
	var card := UIKit.paper_panel(UIKit.COL_BRONZE)
	var row := UIKit.hbox(24)
	card.add_child(row)

	var info := UIKit.vbox(6)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(info)

	var title_row := UIKit.hbox(12)
	info.add_child(title_row)
	title_row.add_child(UIKit.label(String(chapter.get("name", "未命名章节")), 24, UIKit.COL_INK))
	title_row.add_child(UIKit.label(String(chapter.get("era", "")), 16, Color(0.44, 0.30, 0.13)))
	var history_status := String(chapter.get("history_status", ""))
	if bool(chapter.get("tutorial", false)):
		title_row.add_child(UIKit.label("教程关 · 史实结局", 13, UIKit.COL_RED))
	if history_status != "":
		title_row.add_child(UIKit.label(history_status, 13, UIKit.COL_RED))
	elif bool(chapter.get("is_fictional", true)):
		title_row.add_child(UIKit.label("虚构模拟", 14, UIKit.COL_RED))

	var desc := UIKit.label(String(chapter.get("desc", "")), 17, UIKit.COL_INK)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(820, 0)
	info.add_child(desc)

	if String(chapter.get("objective", "")) != "":
		var objective := UIKit.label("目标：" + String(chapter.get("objective", "")), 16, Color(0.18, 0.28, 0.34))
		objective.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		objective.custom_minimum_size = Vector2(820, 0)
		info.add_child(objective)
	info.add_child(UIKit.label(String(chapter.get("season_note", "")), 14, Color(0.38, 0.32, 0.22)))
	if String(chapter.get("source", "")) != "":
		var source := UIKit.label("出处：" + String(chapter.get("source", "")), 12, Color(0.32, 0.28, 0.20))
		source.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		source.custom_minimum_size = Vector2(820, 0)
		info.add_child(source)
	info.add_child(UIKit.label(
		"决战时长 %.0f 秒（游戏时间）　击杀死线 %d　主将保底 %.0f 秒" % [
			float(chapter.get("battle_seconds", 240.0)),
			int(chapter.get("boss_kill_threshold", 260)),
			float(chapter.get("boss_deadline", 165.0)),
		],
		14,
		Color(0.38, 0.32, 0.22)
	))

	var side := UIKit.vbox(8)
	side.custom_minimum_size = Vector2(220, 0)
	row.add_child(side)

	var locked := bool(chapter.get("locked", false))
	var seed_edit := LineEdit.new()
	seed_edit.placeholder_text = "战局编号（可留空）"
	seed_edit.custom_minimum_size = Vector2(200, 0)
	seed_edit.editable = not locked
	side.add_child(seed_edit)

	var chapter_id := String(chapter.get("id", ""))
	var start_btn := UIKit.button("未开放" if locked else "进入备战", Callable(), 200)
	start_btn.disabled = locked
	if not locked:
		start_btn.pressed.connect(func() -> void:
			var seed_value := 0
			var text := seed_edit.text.strip_edges()
			if text.is_valid_int():
				seed_value = int(text)
			Flow.start_chapter(chapter_id, seed_value)
		)
	side.add_child(start_btn)
	side.add_child(UIKit.label("无限时经营，资源总量有限", 13, Color(0.38, 0.32, 0.22)))
	return card
