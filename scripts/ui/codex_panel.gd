class_name CodexPanel
extends Control
## 史实 / 虚构图鉴浮层。数据来自 content/historical_codex/codex.json。
## 左侧条目目录（可按“史实线索 / 虚构演绎”筛选），右侧是羊皮纸卷宗：断言、引文、来源、可信度。

const COL_HISTORY := Color(0.45, 0.68, 0.95)
const COL_FICTION := Color(0.92, 0.48, 0.38)

var list_box: VBoxContainer
var detail_box: VBoxContainer
var filter_mode: String = "all"
var selected_index: int = 0
var entries: Array = []


static func open(parent: Control) -> CodexPanel:
	var panel := CodexPanel.new()
	parent.add_child(panel)
	UIKit.full_rect(panel)
	UIKit.apply(panel)
	panel._build()
	return panel


func _build() -> void:
	for entry: Variant in Content.list_of("codex"):
		if entry is Dictionary:
			entries.append(entry)
	var content := UIKit.modal_frame(
		self, "永昌志",
		"一方堡城，半部抗倭史；史料实录与传奇演义，皆录于此。",
		1240.0, func() -> void: queue_free()
	)

	var filters := UIKit.hbox(8)
	content.add_child(filters)
	var group := ButtonGroup.new()
	var history_count := 0
	for e: Dictionary in entries:
		if not bool(e.get("is_fictional", false)):
			history_count += 1
	for spec: Array in [["all", "全部 %d" % entries.size()], ["history", "史料实录 %d" % history_count], ["fiction", "传奇演绎 %d" % (entries.size() - history_count)]]:
		var mode := String(spec[0])
		var b := UIKit.button(String(spec[1]), func() -> void:
			filter_mode = mode
			selected_index = -1
			_rebuild_list()
		, 0)
		b.toggle_mode = true
		b.button_group = group
		b.button_pressed = mode == filter_mode
		b.add_theme_font_size_override("font_size", UIKit.fs(14))
		filters.add_child(b)

	var body := UIKit.hbox(18)
	body.custom_minimum_size = Vector2(0, 560)
	content.add_child(body)

	var list_scroll := ScrollContainer.new()
	list_scroll.custom_minimum_size = Vector2(400, 560)
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(list_scroll)
	list_box = UIKit.vbox(6)
	list_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_scroll.add_child(list_box)

	var detail_scroll := ScrollContainer.new()
	detail_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.custom_minimum_size = Vector2(0, 560)
	detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	body.add_child(detail_scroll)
	var paper := UIKit.paper_panel(UIKit.COL_BRONZE)
	paper.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_scroll.add_child(paper)
	detail_box = UIKit.vbox(10)
	paper.add_child(detail_box)

	_rebuild_list()


func _visible_entries() -> Array:
	var out: Array = []
	for i in entries.size():
		var e: Dictionary = entries[i]
		var fic := bool(e.get("is_fictional", false))
		if filter_mode == "all" or (filter_mode == "history" and not fic) or (filter_mode == "fiction" and fic):
			out.append(i)
	return out


func _rebuild_list() -> void:
	for child: Node in list_box.get_children():
		list_box.remove_child(child)
		child.queue_free()
	var visible_ids := _visible_entries()
	if visible_ids.is_empty():
		list_box.add_child(UIKit.label("暂无条目。", 15, UIKit.COL_MUTED))
		_show_detail(-1)
		return
	if not visible_ids.has(selected_index):
		selected_index = int(visible_ids[0])
	for i: int in visible_ids:
		list_box.add_child(_make_row(i))
	_show_detail(selected_index)


func _make_row(i: int) -> Button:
	var e: Dictionary = entries[i]
	var fic := bool(e.get("is_fictional", false))
	var c: Color = COL_FICTION if fic else COL_HISTORY
	var active := i == selected_index
	var normal := UIKit.frame_style(
		Color(c.r, c.g, c.b, 0.16) if active else Color(0.123, 0.112, 0.094, 0.92),
		Color(c.r, c.g, c.b, 0.04) if active else Color(0.085, 0.077, 0.065, 0.92),
		Color(c.r, c.g, c.b, 0.85) if active else UIKit.COL_LINE_SOFT, 0, 0, false
	)
	normal.left_bar = c
	var hover: UIKit.AoeFrame = normal.duplicate()
	hover.border = Color(c.r, c.g, c.b, 0.85)
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(380, 58)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("focus", normal)
	b.pressed.connect(func() -> void:
		AudioManager.play_sfx("ui_click", -22.0)
		selected_index = i
		_rebuild_list()
	)
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 16)
	m.add_theme_constant_override("margin_right", 10)
	m.add_theme_constant_override("margin_top", 6)
	m.add_theme_constant_override("margin_bottom", 6)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(m)
	UIKit.full_rect(m)
	var v := UIKit.vbox(0)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.add_child(v)
	var t := UIKit.label(String(e.get("title", "")), 16, UIKit.COL_TEXT if active else Color(0.926, 0.842, 0.707))
	t.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(t)
	var tag := UIKit.label("传奇演绎" if fic else "史料实录", 12, c)
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(tag)
	return b


func _show_detail(i: int) -> void:
	for child: Node in detail_box.get_children():
		detail_box.remove_child(child)
		child.queue_free()
	if i < 0 or i >= entries.size():
		detail_box.add_child(UIKit.label("选择左侧条目查看。", 16, UIKit.COL_INK))
		return
	var e: Dictionary = entries[i]
	var fic := bool(e.get("is_fictional", false))
	var tag_color := Color(0.62, 0.20, 0.14) if fic else Color(0.329, 0.3, 0.252)
	var ink_soft := Color(0.36, 0.30, 0.22)

	var head := UIKit.hbox(12)
	detail_box.add_child(head)
	var name_label := UIKit.title(String(e.get("title", "")), 30, UIKit.COL_INK)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(name_label)
	head.add_child(UIKit.seal("演义" if fic else "史实", 50))
	detail_box.add_child(UIKit.label("传奇演绎 · 堡城艺象" if fic else "史料实录 · 典籍有载", 13, tag_color))
	detail_box.add_child(UIKit.ornament(560.0, Color(0.55, 0.42, 0.22, 0.8), true))

	var art_path := "res://assets/ui/codex/%s.png" % String(e.get("id", ""))
	if ResourceLoader.exists(art_path):
		var art := TextureRect.new()
		art.texture = load(art_path) as Texture2D
		art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		art.custom_minimum_size = Vector2(0, 238)
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		detail_box.add_child(art)

	var claim := UIKit.label(String(e.get("claim", "")), 17, UIKit.COL_INK)
	claim.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	detail_box.add_child(claim)

	var excerpt := String(e.get("source_excerpt", ""))
	if excerpt != "":
		var q_style := UIKit.style(Color(0.50, 0.40, 0.25, 0.10), Color(0.50, 0.40, 0.25, 0.8), 0, 1, 16, 10)
		q_style.border_width_left = 3
		var q := PanelContainer.new()
		q.add_theme_stylebox_override("panel", q_style)
		detail_box.add_child(q)
		var qbox := UIKit.vbox(4)
		q.add_child(qbox)
		qbox.add_child(UIKit.label("典籍引文" + ("（据史料意译）" if bool(e.get("excerpt_is_paraphrase", false)) else ""), 12, ink_soft))
		var ex := UIKit.label(excerpt, 15, Color(0.22, 0.19, 0.15))
		ex.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		qbox.add_child(ex)

	var source_name := String(e.get("source_name", ""))
	var source_url := String(e.get("source_url", ""))
	if source_name != "" or source_url != "":
		detail_box.add_child(UIKit.label("文献出处", 12, ink_soft))
		if source_name != "":
			var sn := UIKit.label(source_name, 15, UIKit.COL_INK)
			sn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			detail_box.add_child(sn)
		if source_url != "":
			var su := UIKit.label(source_url, 13, Color(0.317, 0.288, 0.242))
			su.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			detail_box.add_child(su)

	var confidence_map := {"high": "高", "medium": "中", "low": "低"}
	var confidence_raw := String(e.get("confidence", "待核"))
	var conf_row := UIKit.hbox(8)
	detail_box.add_child(conf_row)
	conf_row.add_child(UIKit.label("史料印证", 13, ink_soft))
	var level := int({"high": 3, "medium": 2, "low": 1}.get(confidence_raw, 0))
	for k in 3:
		conf_row.add_child(UIKit.title("●" if k < level else "○", 14, Color(0.329, 0.3, 0.252) if k < level else Color(0.55, 0.48, 0.38)))
	conf_row.add_child(UIKit.label(String(confidence_map.get(confidence_raw, confidence_raw)), 14, UIKit.COL_INK))
