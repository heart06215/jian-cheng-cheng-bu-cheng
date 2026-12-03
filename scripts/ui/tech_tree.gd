extends Control
## 局外科技：左侧五个分支页签（带进度），中间只展示当前分支的节点路径，右侧是选中节点的详情与解锁。
## 节点三态：已解锁（鎏金 + ✓）/ 可解锁（亮边呼吸）/ 未满足前置（暗色 + 锁）。
## 前置连线：已打通为实线箭头，未打通为虚线。单击选中，双击直接解锁。

const BRANCHES := [
	{"id": "economy", "name": "经济", "desc": "起始资源、产业产出与可用储量", "color": Color(0.62, 0.80, 0.46)},
	{"id": "defense", "name": "城防", "desc": "城防耐久、修复费用与自愈", "color": Color(0.751, 0.682, 0.573)},
	{"id": "military", "name": "军事", "desc": "友军伤害、生命、攻速与兵力上限", "color": Color(0.90, 0.58, 0.40)},
	{"id": "hero", "name": "英雄", "desc": "主将伤害、移速、击杀回复与技能", "color": Color(0.92, 0.74, 0.36)},
	{"id": "weapon", "name": "兵器", "desc": "四种主武器各自的专精路线", "color": Color(0.92, 0.46, 0.36)},
]
const TIERS := ["壹", "贰", "叁", "肆", "伍", "陆"]
const CANVAS_W := 850.0
const CANVAS_H := 760.0
const COL_GAP := 40.0
const HEADER_H := 76.0

var points_label: Label
var tree_box: Control
var tab_box: BoxContainer
var detail_box: VBoxContainer
var toast_panel: PanelContainer
var toast_label: Label
var toast_left: float = 0.0
var current_branch: String = "economy"
var selected_id: String = ""
var _pulse: Array = []
var _time: float = 0.0


func _ready() -> void:
	UIKit.apply(self)
	AudioManager.play_music("menu")
	_build()


# ---------------------------------------------------------------- 数据

func _branch(branch_id: String) -> Dictionary:
	for b: Dictionary in BRANCHES:
		if String(b["id"]) == branch_id:
			return b
	return BRANCHES[0]


func _branch_nodes(branch_id: String) -> Array:
	var out: Array = []
	for entry: Variant in Content.list_of("tech"):
		if entry is Dictionary and String(entry.get("branch", "")) == branch_id:
			out.append(entry)
	return out


## 把一个分支拆成若干条链（每个无前置的根节点一条），按 JSON 顺序。
func _chains(branch_id: String) -> Array:
	var nodes := _branch_nodes(branch_id)
	var chains: Array = []
	var used: Dictionary = {}
	for node: Dictionary in nodes:
		if not (node.get("requires", []) as Array).is_empty():
			continue
		var chain: Array = [node]
		used[String(node.get("id", ""))] = true
		var current: Dictionary = node
		var guard := 0
		while guard < 16:
			guard += 1
			var next := _child_of(String(current.get("id", "")), nodes)
			if next.is_empty() or used.has(String(next.get("id", ""))):
				break
			chain.append(next)
			used[String(next.get("id", ""))] = true
			current = next
		chains.append(chain)
	# 兜底：没被链收录的节点单独成行，保证不丢节点。
	for node: Dictionary in nodes:
		if not used.has(String(node.get("id", ""))):
			chains.append([node])
	return chains


func _child_of(tech_id: String, nodes: Array) -> Dictionary:
	for node: Dictionary in nodes:
		for requirement: Variant in node.get("requires", []):
			if String(requirement) == tech_id:
				return node
	return {}


func _state(node: Dictionary) -> String:
	var tech_id := String(node.get("id", ""))
	if Meta.has_tech(tech_id):
		return "unlocked"
	for requirement: Variant in node.get("requires", []):
		if not Meta.unlocked_tech.has(String(requirement)):
			return "locked"
	return "available"


func _affordable(node: Dictionary) -> bool:
	return Meta.cheat_mode or Meta.growth_points >= int(node.get("cost", 0))


func _depth(node: Dictionary) -> int:
	var depth := 0
	var current := node
	var guard := 0
	while guard < 16 and not (current.get("requires", []) as Array).is_empty():
		guard += 1
		current = Content.tech(String((current.get("requires", []) as Array)[0]))
		if current.is_empty():
			break
		depth += 1
	return depth


func _default_selection(branch_id: String) -> String:
	var flat: Array = []
	for chain: Array in _chains(branch_id):
		flat.append_array(chain)
	if flat.is_empty():
		return ""
	for node: Dictionary in flat:
		if _state(node) == "available":
			return String(node.get("id", ""))
	for node: Dictionary in flat:
		if _state(node) == "locked":
			return String(node.get("id", ""))
	return String((flat.back() as Dictionary).get("id", ""))


func _pick_start_branch() -> String:
	for b: Dictionary in BRANCHES:
		for node: Dictionary in _branch_nodes(String(b["id"])):
			if _state(node) == "available" and _affordable(node):
				return String(b["id"])
	return String(BRANCHES[0]["id"])


# ---------------------------------------------------------------- 构建

func _build() -> void:
	var handheld := Platform.is_handheld()
	UIKit.background(self, UIKit.COL_BG)
	var backdrop := TechBackdrop.new()
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	UIKit.full_rect(backdrop)
	UIKit.frame(self, 16)

	var margin := UIKit.margin(14 if handheld else 40)
	add_child(margin)
	UIKit.full_rect(margin)
	var root := UIKit.vbox(6 if handheld else 12)
	margin.add_child(root)

	var header := UIKit.hbox(16)
	root.add_child(header)
	var head_text := UIKit.vbox(2)
	header.add_child(head_text)
	head_text.add_child(UIKit.title("永昌武库", 26 if handheld else 40, UIKit.COL_GOLD))
	if not handheld:
		head_text.add_child(UIKit.label("以每战所获功勋，永久研习兵法、加固城防，惠及日后每一场守城之战。", 14, UIKit.COL_MUTED))
	header.add_child(UIKit.hspacer())
	var points := UIKit.styled_panel(Color(0.85, 0.68, 0.35, 0.10), Color(0.85, 0.68, 0.35, 0.7), 1, 4, 18, 6)
	points.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(points)
	var points_row := UIKit.hbox(10)
	points.add_child(points_row)
	var cap := UIKit.label("可用功勋", 11 if handheld else 14, UIKit.COL_MUTED)
	cap.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	points_row.add_child(cap)
	points_label = UIKit.label("", 20 if handheld else 30, UIKit.COL_GOLD)
	points_row.add_child(points_label)
	if Flow.pending_next_chapter != "":
		var next_id := Flow.pending_next_chapter
		var next_name := String(Content.chapter(next_id).get("name", next_id))
		var cont := UIKit.primary_button("继续下一关：%s" % next_name, func() -> void: Flow.start_chapter(next_id), 0, 16)
		cont.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		header.add_child(cont)
	var back := UIKit.ghost_button("‹ 返回主菜单", func() -> void: Flow.to_menu(), 0, 17)
	back.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(back)

	var legend := UIKit.hbox(10)
	legend.visible = false  # 图例改由节点上的状态标记直接表达
	root.add_child(legend)
	legend.add_child(UIKit.chip("✓ 已解锁", UIKit.COL_GOLD, 13))
	legend.add_child(UIKit.chip("● 可解锁", UIKit.COL_JADE, 13))
	legend.add_child(UIKit.chip("未满足前置", Color(0.575, 0.584, 0.594), 13))
	var legend_note := UIKit.label("单击节点查看详情，双击直接研习；武备永久生效，出征自动生效。", 13, UIKit.COL_FAINT)
	legend_note.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	legend.add_child(legend_note)

	var body: BoxContainer = UIKit.vbox(6) if handheld else UIKit.hbox(20)
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(body)

	tab_box = UIKit.hbox(4) if handheld else UIKit.vbox(8)
	if not handheld:
		tab_box.custom_minimum_size = Vector2(230, 0)
	body.add_child(tab_box)

	var canvas_panel := UIKit.styled_panel(Color(0.046, 0.042, 0.035, 0.92), Color(0.472, 0.429, 0.36, 0.55), 1, 4, 0, 0)
	canvas_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	canvas_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(canvas_panel)
	if handheld:
		var canvas_scroll := ScrollContainer.new()
		canvas_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		canvas_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		canvas_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		canvas_panel.add_child(canvas_scroll)
		tree_box = VBoxContainer.new()
		tree_box.add_theme_constant_override("separation", 6)
		tree_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		canvas_scroll.add_child(tree_box)
	else:
		# 军事/英雄分支节点多、字号放大后画布可能高于可视区，桌面也允许滚动，避免文字被裁。
		var canvas_scroll := ScrollContainer.new()
		canvas_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		canvas_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		canvas_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		canvas_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		canvas_panel.add_child(canvas_scroll)
		var canvas_center := CenterContainer.new()
		canvas_center.custom_minimum_size = Vector2(CANVAS_W, CANVAS_H)
		canvas_scroll.add_child(canvas_center)
		tree_box = Control.new()
		tree_box.custom_minimum_size = Vector2(CANVAS_W, CANVAS_H)
		canvas_center.add_child(tree_box)

	var detail_panel := UIKit.styled_panel(UIKit.COL_LACQUER, Color(0.516, 0.469, 0.394, 0.7), 1, 4, 12 if handheld else 24, 8 if handheld else 20)
	if handheld:
		detail_panel.custom_minimum_size = Vector2(0, 196)
		body.add_child(detail_panel)
		var detail_scroll := ScrollContainer.new()
		detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		detail_panel.add_child(detail_scroll)
		detail_box = UIKit.vbox(4)
		detail_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		detail_scroll.add_child(detail_box)
	else:
		detail_panel.custom_minimum_size = Vector2(380, 0)
		detail_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
		body.add_child(detail_panel)
		detail_box = UIKit.vbox(10)
		detail_panel.add_child(detail_box)

	toast_panel = UIKit.styled_panel(Color(0.081, 0.074, 0.062, 0.94), UIKit.COL_GOLD, 1, 16, 22, 8)
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	toast_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	toast_panel.offset_top = -92
	toast_panel.offset_bottom = -50
	toast_panel.visible = false
	add_child(toast_panel)
	toast_label = UIKit.label("", 17, UIKit.COL_GOLD)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_panel.add_child(toast_label)

	current_branch = _pick_start_branch()
	selected_id = _default_selection(current_branch)
	_refresh()
	UIKit.pop_in(body, 0.05, 0.45)


func _refresh() -> void:
	points_label.text = "∞" if Meta.cheat_mode else "%d" % Meta.growth_points
	_build_tabs()
	_build_canvas()
	_build_detail()


func _ignore_mouse(node: Node) -> void:
	for child: Node in node.get_children():
		if child is Control:
			(child as Control).mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ignore_mouse(child)


func _clear(node: Node) -> void:
	for child: Node in node.get_children():
		node.remove_child(child)
		child.queue_free()


# ---------------------------------------------------------------- 分支页签

func _build_tabs() -> void:
	_clear(tab_box)
	var handheld := Platform.is_handheld()
	if not handheld:
		tab_box.add_child(UIKit.label("分支", 13, UIKit.COL_FAINT))
	for branch: Dictionary in BRANCHES:
		tab_box.add_child(_make_tab(branch))
	var total := 0
	var done := 0
	for entry: Variant in Content.list_of("tech"):
		if entry is Dictionary:
			total += 1
			if Meta.has_tech(String(entry.get("id", ""))):
				done += 1
	if handheld:
		tab_box.add_child(UIKit.hspacer())
		tab_box.add_child(UIKit.label("%d/%d" % [done, total], 11, UIKit.COL_MUTED))
		return
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	tab_box.add_child(fill)
	tab_box.add_child(UIKit.label("总进度  %d / %d" % [done, total], 14, UIKit.COL_MUTED))
	var bar := UIKit.bar(UIKit.COL_GOLD, 6.0)
	bar.max_value = maxf(1.0, float(total))
	bar.value = float(done)
	tab_box.add_child(bar)


func _make_tab(branch: Dictionary) -> Button:
	var branch_id := String(branch["id"])
	var c: Color = branch["color"]
	var active := branch_id == current_branch
	var nodes := _branch_nodes(branch_id)
	var done := 0
	var has_ready := false
	for node: Dictionary in nodes:
		var st := _state(node)
		if st == "unlocked":
			done += 1
		elif st == "available" and _affordable(node):
			has_ready = true

	var handheld := Platform.is_handheld()
	var b := Button.new()
	b.custom_minimum_size = Vector2(132, 38) if handheld else Vector2(230, 74)
	b.focus_mode = Control.FOCUS_NONE
	var normal := UIKit.style(
		Color(c.r, c.g, c.b, 0.15) if active else Color(0.069, 0.062, 0.052, 0.92),
		Color(c.r, c.g, c.b, 0.95 if active else 0.30), 1, 4, 0, 0
	)
	normal.border_width_left = 4
	var hover: StyleBoxFlat = normal.duplicate()
	hover.bg_color = Color(c.r, c.g, c.b, 0.20 if active else 0.09)
	hover.border_color = Color(c.r, c.g, c.b, 0.85)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", hover)
	b.add_theme_stylebox_override("focus", normal)
	b.pressed.connect(func() -> void:
		if current_branch == branch_id:
			return
		AudioManager.play_sfx("ui_click", -20.0)
		current_branch = branch_id
		selected_id = _default_selection(branch_id)
		_refresh.call_deferred()
	)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 8 if handheld else 18)
	m.add_theme_constant_override("margin_right", 8 if handheld else 14)
	m.add_theme_constant_override("margin_top", 3 if handheld else 10)
	m.add_theme_constant_override("margin_bottom", 3 if handheld else 10)
	b.add_child(m)
	UIKit.full_rect(m)
	var v := UIKit.vbox(6)
	m.add_child(v)
	var row := UIKit.hbox(8)
	v.add_child(row)
	row.add_child(UIKit.title(String(branch["name"]), 15 if handheld else 24, c if active else c.darkened(0.2)))
	row.add_child(UIKit.hspacer())
	if has_ready and not handheld:
		row.add_child(UIKit.chip("可解锁", UIKit.COL_JADE, 11))
	var count := UIKit.label("%d/%d" % [done, nodes.size()], 11 if handheld else 14, UIKit.COL_TEXT if active else UIKit.COL_MUTED)
	count.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(count)
	var bar := UIKit.bar(c, 5.0)
	bar.max_value = maxf(1.0, float(nodes.size()))
	bar.value = float(done)
	v.add_child(bar)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ignore_mouse(m)
	return b


# ---------------------------------------------------------------- 节点画布

func _build_canvas() -> void:
	_clear(tree_box)
	_pulse.clear()
	if Platform.is_handheld():
		_build_handheld_list()
		return
	var graph := TechGraph.new()
	graph.custom_minimum_size = Vector2(CANVAS_W, CANVAS_H)
	graph.size = graph.custom_minimum_size
	graph.mouse_filter = Control.MOUSE_FILTER_PASS
	tree_box.add_child(graph)

	var branch := _branch(current_branch)
	var c: Color = branch["color"]

	var head := UIKit.hbox(12)
	head.position = Vector2(26, 18)
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	graph.add_child(head)
	head.add_child(UIKit.title(String(branch["name"]), 28, c))
	var desc := UIKit.label(String(branch.get("desc", "")), 14, UIKit.COL_MUTED)
	desc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(desc)

	var chains := _chains(current_branch)
	if chains.is_empty():
		var empty := UIKit.label("该分支暂无科技。", 16, UIKit.COL_MUTED)
		empty.position = Vector2(26, HEADER_H + 20)
		graph.add_child(empty)
		return
	var rows := chains.size()
	var cols := 1
	for chain: Array in chains:
		cols = maxi(cols, chain.size())
	var multi := rows > 1
	var node_w := 230.0 if multi else 240.0
	var node_h := 140.0 if multi else 180.0
	var row_gap := 18.0 if multi else 22.0
	var label_w := 70.0 if multi else 0.0
	var total_w := label_w + cols * node_w + (cols - 1) * COL_GAP
	var total_h := rows * node_h + (rows - 1) * row_gap
	var x0 := (CANVAS_W - total_w) * 0.5 + label_w
	var y0 := HEADER_H + maxf(30.0, (CANVAS_H - HEADER_H - total_h) * 0.5)

	# 阶位表头
	for col in cols:
		var tier_cost := ""
		for chain: Array in chains:
			if col < chain.size():
				tier_cost = "%d 点" % int((chain[col] as Dictionary).get("cost", 0))
				break
		var tier := UIKit.label("第%s阶  ·  %s" % [String(TIERS[mini(col, TIERS.size() - 1)]), tier_cost], 13, UIKit.COL_FAINT)
		tier.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		tier.position = Vector2(x0 + col * (node_w + COL_GAP), y0 - 28)
		tier.size = Vector2(node_w, 20)
		graph.add_child(tier)

	var edges: Array = []
	for r in rows:
		var chain: Array = chains[r]
		var y := y0 + r * (node_h + row_gap)
		if multi:
			var first_name := String((chain[0] as Dictionary).get("name", ""))
			var row_name := first_name.split("·")[0] if first_name.contains("·") else ""
			if row_name != "":
				var rl := UIKit.title(row_name, 22, c.lightened(0.1))
				rl.position = Vector2(x0 - label_w, y + node_h * 0.5 - 16)
				rl.size = Vector2(label_w - 12, 32)
				graph.add_child(rl)
		for i in chain.size():
			var node: Dictionary = chain[i]
			var pos := Vector2(x0 + i * (node_w + COL_GAP), y)
			var card := _make_node(node, Vector2(node_w, node_h), c, multi)
			card.position = pos
			card.size = Vector2(node_w, node_h)
			graph.add_child(card)
			if i > 0:
				var parent_id := String((chain[i - 1] as Dictionary).get("id", ""))
				var open := Meta.has_tech(parent_id)
				edges.append({
					"from": pos - Vector2(COL_GAP, -node_h * 0.5),
					"to": pos + Vector2(-4, node_h * 0.5),
					"color": c if open else Color(0.405, 0.368, 0.309, 0.75),
					"width": 3.0 if open else 2.0,
					"dashed": not open,
					"arrow": true,
				})
	graph.set_edges(edges)


## 掌机：不用 850×600 连线画布，改为单列节点列表（可滚动、可用方向键聚焦）。
func _build_handheld_list() -> void:
	var branch := _branch(current_branch)
	var c: Color = branch["color"]
	var head := UIKit.hbox(8)
	tree_box.add_child(head)
	head.add_child(UIKit.title(String(branch["name"]), 16, c))
	var desc := UIKit.label(String(branch.get("desc", "")), 11, UIKit.COL_MUTED)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(desc)
	var chains := _chains(current_branch)
	if chains.is_empty():
		tree_box.add_child(UIKit.label("该分支暂无科技。", 14, UIKit.COL_MUTED))
		return
	for chain: Array in chains:
		var row_name := ""
		var first_name := String((chain[0] as Dictionary).get("name", ""))
		if first_name.contains("·"):
			row_name = first_name.split("·")[0]
		if row_name != "":
			tree_box.add_child(UIKit.label(row_name, 11, c.lightened(0.2)))
		for entry: Variant in chain:
			if not (entry is Dictionary):
				continue
			var card := _make_node(entry, Vector2(700, 66), c, true)
			card.custom_minimum_size = Vector2(0, 56)
			card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			tree_box.add_child(card)


func _make_node(node: Dictionary, node_size: Vector2, c: Color, compact: bool) -> Button:
	var tech_id := String(node.get("id", ""))
	var state := _state(node)
	var selected := tech_id == selected_id
	var cost := int(node.get("cost", 0))

	var bg: Color
	var border: Color
	var name_color: Color
	var desc_color: Color
	match state:
		"unlocked":
			bg = Color(0.194, 0.176, 0.148, 0.96)
			border = UIKit.COL_GOLD
			name_color = Color(1.0, 0.88, 0.60)
			desc_color = Color(0.90, 0.84, 0.72)
		"available":
			bg = Color(0.093, 0.085, 0.071, 0.97)
			border = c
			name_color = UIKit.COL_PAPER
			desc_color = Color(0.879, 0.799, 0.671)
		_:
			bg = Color(0.055, 0.05, 0.042, 0.92)
			border = Color(0.32, 0.28, 0.22, 0.7)
			name_color = Color(0.517, 0.524, 0.532)
			desc_color = Color(0.426, 0.432, 0.439)
	# 武库节点用带铜角/铆钉的框体，和全局古风边框一致；文字超出时省略，不再压到下一行。
	var st := UIKit.frame_style(bg, bg.darkened(0.25), border, 14, 10, false)
	st.corner_color = UIKit.COL_GOLD if state != "locked" else Color(0.58, 0.50, 0.34)
	st.depth = 0.10
	st.brushed = false
	if selected:
		st.shadow = 6.0
		st.border = UIKit.COL_GOLD_BRIGHT
		st.inner = Color(0.94, 0.82, 0.52, 0.35)
	var hover: StyleBox = st.duplicate(true)
	hover.set("bg_a", bg.lightened(0.06))
	hover.set("bg_b", bg.lightened(0.03))

	var card := Button.new()
	card.clip_contents = true
	card.focus_mode = Control.FOCUS_NONE
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.add_theme_stylebox_override("normal", st)
	card.add_theme_stylebox_override("hover", hover)
	card.add_theme_stylebox_override("pressed", hover)
	card.add_theme_stylebox_override("focus", st)
	card.tooltip_text = String(node.get("desc", ""))
	card.pressed.connect(func() -> void:
		if selected_id != tech_id:
			AudioManager.play_sfx("ui_click", -22.0)
			selected_id = tech_id
			_refresh.call_deferred()
	)
	card.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and (event as InputEventMouseButton).double_click and (event as InputEventMouseButton).button_index == MOUSE_BUTTON_LEFT:
			_unlock(tech_id)
	)

	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", 14)
	m.add_theme_constant_override("margin_right", 12)
	m.add_theme_constant_override("margin_top", 10)
	m.add_theme_constant_override("margin_bottom", 10)
	card.add_child(m)
	UIKit.full_rect(m)
	var box := UIKit.vbox(4 if compact else 8)
	m.add_child(box)
	var row := UIKit.hbox(8)
	box.add_child(row)
	row.add_child(UIKit.state_mark(state, 15))
	var full_name := String(node.get("name", tech_id))
	# 节点卡空间有限：书名/长名前缀放到右侧详情，卡片只显示短名；避免截成“《齐”。
	var shown_name := full_name.split("·")[1].strip_edges() if full_name.contains("·") else full_name
	var name_label := UIKit.title(shown_name, 19 if compact else 20, name_color)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_label.clip_text = true
	name_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(name_label)
	var cost_text := "已得" if state == "unlocked" else "%d 点" % cost
	var cost_color: Color = UIKit.COL_GOLD if (state == "unlocked" or (state == "available" and _affordable(node))) else Color(0.503, 0.506, 0.513)
	var cost_label := UIKit.label(cost_text, 13, cost_color)
	cost_label.custom_minimum_size = Vector2(44, 0)
	cost_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cost_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(cost_label)
	var desc_text := String(node.get("desc", ""))
	var tiny_row := Platform.is_handheld() and node_size.y <= 80.0
	if tiny_row and desc_text.length() > 16:
		desc_text = desc_text.substr(0, 16) + "…"
	var desc := UIKit.label(desc_text, 12 if compact else 15, desc_color)
	if compact and not tiny_row:
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		desc.custom_minimum_size = Vector2(node_size.x - 28, 62)
		desc.max_lines_visible = 3
		desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		desc.clip_text = false
	elif compact:
		desc.autowrap_mode = TextServer.AUTOWRAP_OFF
		desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		desc.custom_minimum_size = Vector2(node_size.x - 28, 18)
		desc.max_lines_visible = 1
		desc.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		desc.clip_text = true
	else:
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.text_overrun_behavior = TextServer.OVERRUN_NO_TRIMMING
		desc.max_lines_visible = 3
		desc.custom_minimum_size = Vector2(node_size.x - 28, 58)
		desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		desc.clip_text = false
	# 掌机列表行更矮：说明文字放右侧详情，不在行内挤一行半。
	desc.visible = not (Platform.is_handheld() and compact and node_size.y <= 80.0)
	box.add_child(desc)
	if not compact and state == "available":
		var fill := Control.new()
		fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
		box.add_child(fill)
		box.add_child(UIKit.label("双击解锁" if _affordable(node) else "点数不足", 12, UIKit.COL_JADE if _affordable(node) else UIKit.COL_FAINT))
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ignore_mouse(m)

	if state == "available":
		_pulse.append({"style": st, "hover": hover, "color": c, "selected": selected})
	return card


# ---------------------------------------------------------------- 详情

func _build_detail() -> void:
	_clear(detail_box)
	var handheld := Platform.is_handheld()
	var node: Dictionary = Content.tech(selected_id)
	if node.is_empty():
		detail_box.add_child(UIKit.label("选择一个节点查看详情。", 16, UIKit.COL_MUTED))
		return
	var branch := _branch(String(node.get("branch", current_branch)))
	var c: Color = branch["color"]
	var state := _state(node)
	var cost := int(node.get("cost", 0))
	var depth := _depth(node)

	detail_box.add_child(UIKit.label("%s  ·  第%s阶" % [String(branch["name"]), String(TIERS[mini(depth, TIERS.size() - 1)])], 14, c))
	var name_label := UIKit.title(String(node.get("name", selected_id)), 22 if handheld else 36, UIKit.COL_PAPER)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.custom_minimum_size = Vector2(0 if handheld else 330, 0)
	detail_box.add_child(name_label)
	match state:
		"unlocked":
			detail_box.add_child(UIKit.chip("已解锁", UIKit.COL_GOLD, 13))
		"available":
			detail_box.add_child(UIKit.chip("● 可解锁", UIKit.COL_JADE, 13))
		_:
			detail_box.add_child(UIKit.chip("未满足前置", Color(0.575, 0.584, 0.594), 13))
	detail_box.add_child(UIKit.ornament(640.0 if handheld else 330.0, Color(c.r, c.g, c.b, 0.55), true))

	var desc := UIKit.label(String(node.get("desc", "")), 13 if handheld else 18, UIKit.COL_TEXT)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(0 if handheld else 330, 0)
	detail_box.add_child(desc)
	detail_box.add_child(UIKit.spacer(6))

	detail_box.add_child(UIKit.label("前置", 13, UIKit.COL_FAINT))
	var requirements: Array = node.get("requires", [])
	if requirements.is_empty():
		detail_box.add_child(UIKit.label("无 · 分支起点", 15, UIKit.COL_MUTED))
	else:
		for requirement: Variant in requirements:
			var req_id := String(requirement)
			var ok := Meta.unlocked_tech.has(req_id)
			var req_row := UIKit.hbox(8)
			detail_box.add_child(req_row)
			req_row.add_child(UIKit.title("✓" if ok else "✗", 15, UIKit.COL_JADE if ok else Color(0.90, 0.46, 0.38)))
			var req_name := UIKit.label(String(Content.tech(req_id).get("name", req_id)), 15, UIKit.COL_TEXT if ok else Color(0.90, 0.62, 0.54))
			req_row.add_child(req_name)
			if not ok:
				var go := UIKit.ghost_button("查看 ›", func() -> void:
					selected_id = req_id
					_refresh.call_deferred()
				, 0, 13)
				req_row.add_child(go)
	var next := _child_of(selected_id, _branch_nodes(String(node.get("branch", current_branch))))
	if not next.is_empty():
		detail_box.add_child(UIKit.spacer(2))
		detail_box.add_child(UIKit.label("后续", 13, UIKit.COL_FAINT))
		detail_box.add_child(UIKit.label("解锁后开放「%s」" % String(next.get("name", "")), 15, UIKit.COL_MUTED))

	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	detail_box.add_child(fill)

	if state != "unlocked":
		var stats := UIKit.hbox(34)
		detail_box.add_child(stats)
		stats.add_child(UIKit.stat_block("%d" % cost, "所需功勋", UIKit.COL_GOLD, 20 if handheld else 30))
		var hold_color: Color = UIKit.COL_TEXT if Meta.growth_points >= cost else Color(0.92, 0.52, 0.42)
		stats.add_child(UIKit.stat_block("%d" % Meta.growth_points, "当前持有", hold_color, 20 if handheld else 30))

	var button_text := "研习"
	var enabled := false
	match state:
		"unlocked":
			button_text = "已研习"
		"locked":
			button_text = "需先研习前置"
		_:
			if Meta.growth_points >= cost:
				enabled = true
			else:
				button_text = "功勋不足（还差 %d）" % (cost - Meta.growth_points)
	var unlock := UIKit.primary_button(button_text, func() -> void: _unlock(selected_id), 0, 15 if handheld else 20)
	unlock.custom_minimum_size = Vector2(0, 40 if handheld else 54)
	unlock.disabled = not enabled
	detail_box.add_child(unlock)
	if state == "available" and not enabled:
		detail_box.add_child(UIKit.label("功勋源于战后论功行赏：杀敌占七成，守城占三成，大捷另有嘉奖。", 12, UIKit.COL_FAINT))


# ---------------------------------------------------------------- 交互

func _unlock(tech_id: String) -> void:
	var node: Dictionary = Content.tech(tech_id)
	if Meta.unlock_tech(tech_id):
		_toast("已解锁：%s" % String(node.get("name", tech_id)))
		AudioManager.play_sfx("upgrade", -8.0)
		var next := _child_of(tech_id, _branch_nodes(String(node.get("branch", current_branch))))
		selected_id = String(next.get("id", "")) if not next.is_empty() else tech_id
		_refresh.call_deferred()
	elif not node.is_empty() and Meta.has_tech(tech_id):
		_toast("「%s」已经解锁" % String(node.get("name", tech_id)))
	else:
		_toast("无法解锁：点数不足或前置未满足")


func _toast(text: String) -> void:
	toast_label.text = text
	toast_panel.visible = true
	toast_left = 2.0


func _process(delta: float) -> void:
	_time += delta
	if toast_left > 0.0:
		toast_left -= delta
		toast_panel.visible = toast_left > 0.0
	var wave := 0.55 + 0.45 * (0.5 + 0.5 * sin(_time * 3.2))
	for p: Dictionary in _pulse:
		if bool(p["selected"]):
			continue
		var c: Color = p["color"]
		var col := Color(c.r, c.g, c.b, wave)
		for key: String in ["style", "hover"]:
			var sb: StyleBox = p[key]
			if sb is StyleBoxFlat:
				(sb as StyleBoxFlat).border_color = col
			else:
				sb.set("border", col)


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_ESCAPE:
			Flow.to_menu()
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B:
		Flow.to_menu()


class TechBackdrop extends Control:
	func _draw() -> void:
		var w := size.x
		var h := size.y
		var c := Vector2(w * 0.5, h * 1.05)
		for i in 8:
			draw_circle(c, 160.0 + i * 90.0, Color(0.32, 0.52, 0.82, 0.018))
