class_name CodexPanel
extends Control
## 史实 / 虚构图鉴浮层。数据来自 content/historical_codex/codex.json。

static func open(parent: Control) -> CodexPanel:
	var panel := CodexPanel.new()
	parent.add_child(panel)
	UIKit.full_rect(panel)
	panel._build()
	return panel


func _build() -> void:
	UIKit.background(self, Color(0, 0, 0, 0.76))

	var margin := UIKit.margin(52)
	add_child(margin)
	UIKit.full_rect(margin)
	var root := UIKit.vbox(12)
	margin.add_child(root)

	var header := UIKit.hbox(12)
	root.add_child(header)
	header.add_child(UIKit.label("史实与虚构图鉴", 30, UIKit.COL_GOLD))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(gap)
	header.add_child(UIKit.button("关闭", func() -> void: queue_free(), 120))

	root.add_child(UIKit.label(
		"标注说明：史实条目需可核对来源；游戏机制、夸张数值与虚构情节统一标记为“虚构演绎”。",
		16,
		UIKit.COL_MUTED
	))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)
	var list := UIKit.vbox(10)
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)

	for entry: Variant in Content.list_of("codex"):
		if entry is Dictionary:
			list.add_child(_make_card(entry))


func _make_card(entry: Dictionary) -> Control:
	var card := UIKit.panel(UIKit.COL_PANEL_LIGHT)
	var box := UIKit.vbox(6)
	card.add_child(box)

	var top := UIKit.hbox(10)
	box.add_child(top)
	var is_fiction := bool(entry.get("is_fictional", false))
	var badge_color: Color = UIKit.COL_RED if is_fiction else UIKit.COL_BLUE
	top.add_child(UIKit.label("虚构演绎" if is_fiction else "史实线索", 15, badge_color))
	top.add_child(UIKit.label(String(entry.get("title", "")), 21, UIKit.COL_TEXT))

	var claim := UIKit.label(String(entry.get("claim", "")), 17)
	claim.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(claim)

	var source_parts: Array[String] = []
	var source_name := String(entry.get("source_name", ""))
	var source_url := String(entry.get("source_url", ""))
	if source_name != "":
		source_parts.append("来源：" + source_name)
	if source_url != "":
		source_parts.append(source_url)
	if not source_parts.is_empty():
		var source := UIKit.label("  ".join(source_parts), 14, UIKit.COL_MUTED)
		source.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
		box.add_child(source)

	var excerpt := String(entry.get("source_excerpt", ""))
	if excerpt != "":
		var ex := UIKit.label(excerpt, 15, Color(0.74, 0.76, 0.78))
		ex.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		box.add_child(ex)

	var confidence_map := {"high": "高", "medium": "中", "low": "低"}
	var confidence_raw := String(entry.get("confidence", "待核"))
	var meta_line := "可信度：%s" % String(confidence_map.get(confidence_raw, confidence_raw))
	if bool(entry.get("excerpt_is_paraphrase", false)):
		meta_line += "　（引文为转述，正式文案需逐字核对原文）"
	box.add_child(UIKit.label(meta_line, 14, UIKit.COL_MUTED))
	return card
