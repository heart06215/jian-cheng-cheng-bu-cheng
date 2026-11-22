extends Control
## 局外科技树：真正的分支树界面（节点 + 前置连线 + 可滚动画布）。

const BRANCHES := [
	{"id": "economy", "name": "经济", "color": Color(0.62, 0.74, 0.46), "base": 30.0},
	{"id": "defense", "name": "城防", "color": Color(0.55, 0.65, 0.78), "base": 230.0},
	{"id": "military", "name": "军事", "color": Color(0.82, 0.60, 0.40), "base": 430.0},
	{"id": "hero", "name": "英雄", "color": Color(0.85, 0.70, 0.36), "base": 630.0},
	{"id": "weapon", "name": "兵器", "color": Color(0.86, 0.48, 0.35), "base": 850.0},
]
const NODE_W := 260.0
const NODE_H := 142.0
const ROW_GAP := 22.0
const COL_GAP := 72.0
const FIRST_X := 360.0

var points_label: Label
var tree_box: Control
var scroll: ScrollContainer
var toast_label: Label
var toast_left: float = 0.0


func _ready() -> void:
	UIKit.apply(self)
	AudioManager.play_music("prep")
	_build()


func _build() -> void:
	UIKit.background(self, UIKit.COL_BG)
	UIKit.frame(self, 16)
	var margin := UIKit.margin(40)
	add_child(margin)
	UIKit.full_rect(margin)
	var root := UIKit.vbox(10)
	margin.add_child(root)

	var header := UIKit.hbox(16)
	root.add_child(header)
	header.add_child(UIKit.title("局外科技 · 树", 38))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(gap)
	points_label = UIKit.label("", 20, UIKit.COL_GOLD)
	header.add_child(points_label)
	header.add_child(UIKit.button("返回主菜单", func() -> void: Flow.to_menu(), 140))

	root.add_child(UIKit.label(
		"沿墨线从根节点向前置节点推进。科技永久生效；红色未解锁、绿色已解锁。",
		15,
		UIKit.COL_MUTED
	))

	scroll = ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	root.add_child(scroll)
	tree_box = Control.new()
	tree_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tree_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(tree_box)

	toast_label = UIKit.label("", 16, UIKit.COL_GOLD)
	root.add_child(toast_label)
	_refresh()


func _node_depth(node: Dictionary, cache: Dictionary) -> int:
	var tech_id := String(node.get("id", ""))
	if cache.has(tech_id):
		return int(cache[tech_id])
	var depth := 0
	for requirement: Variant in node.get("requires", []):
		var parent: Dictionary = Content.tech(String(requirement))
		if not parent.is_empty():
			depth = maxi(depth, _node_depth(parent, cache) + 1)
	cache[tech_id] = depth
	return depth


func _refresh() -> void:
	points_label.text = "可用发展点数：%d" % Meta.growth_points
	for child: Node in tree_box.get_children():
		child.queue_free()

	var graph := TechGraph.new()
	graph.custom_minimum_size = Vector2(1500, 1420)
	graph.size = graph.custom_minimum_size
	tree_box.add_child(graph)

	var cache: Dictionary = {}
	var centers: Dictionary = {}
	var edges: Array = []
	var max_x := 1280.0
	var max_y := 1200.0

	# 中央根节点 + 五个分支标签
	var root_panel := UIKit.paper_panel(UIKit.COL_BRONZE)
	root_panel.position = Vector2(20, 720)
	root_panel.custom_minimum_size = Vector2(170, 92)
	root_panel.size = root_panel.custom_minimum_size
	var root_box := UIKit.vbox(2)
	root_panel.add_child(root_box)
	root_box.add_child(UIKit.label("永昌堡", 22, UIKit.COL_RED))
	root_box.add_child(UIKit.label("科技树", 14, UIKit.COL_INK))
	graph.add_child(root_panel)
	var root_center := root_panel.position + Vector2(85, 46)

	for branch: Dictionary in BRANCHES:
		var branch_id := String(branch["id"])
		var base_y := float(branch["base"])
		var branch_label := UIKit.label(String(branch["name"]), 22, branch["color"])
		branch_label.position = Vector2(205, base_y + 8)
		branch_label.custom_minimum_size = Vector2(130, 32)
		graph.add_child(branch_label)
		var branch_center := Vector2(270, base_y + 24)
		edges.append({"from": root_center, "to": Vector2(205, base_y + 24), "color": branch["color"], "width": 3.0})

		var nodes: Array = []
		for entry: Variant in Content.list_of("tech"):
			if entry is Dictionary and String(entry.get("branch", "")) == branch_id:
				nodes.append(entry)
		nodes.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
			var da := _node_depth(a, cache)
			var db := _node_depth(b, cache)
			if da == db:
				return String(a.get("id", "")) < String(b.get("id", ""))
			return da < db
		)
		var by_depth: Dictionary = {}
		for node: Dictionary in nodes:
			var depth := _node_depth(node, cache)
			if not by_depth.has(depth):
				by_depth[depth] = []
			by_depth[depth].append(node)
		for depth: int in by_depth.keys():
			for row: int in (by_depth[depth] as Array).size():
				var node: Dictionary = by_depth[depth][row]
				var card := _make_node(node)
				card.position = Vector2(FIRST_X + depth * (NODE_W + COL_GAP), base_y + row * (NODE_H + ROW_GAP))
				card.custom_minimum_size = Vector2(NODE_W, NODE_H)
				card.size = card.custom_minimum_size
				graph.add_child(card)
				centers[String(node.get("id", ""))] = card.position + Vector2(NODE_W * 0.5, NODE_H * 0.5)
				max_x = maxf(max_x, card.position.x + NODE_W)
				max_y = maxf(max_y, card.position.y + NODE_H)
				var requirements: Array = node.get("requires", [])
				if requirements.is_empty():
					edges.append({"from": branch_center, "to": card.position + Vector2(0, NODE_H * 0.5), "color": branch["color"], "width": 3.0})
				else:
					for requirement: Variant in requirements:
						var parent_id := String(requirement)
						if centers.has(parent_id):
							var unlocked := Meta.has_tech(parent_id)
							edges.append({
								"from": centers[parent_id],
								"to": card.position + Vector2(0, NODE_H * 0.5),
								"color": Color(0.36, 0.58, 0.34) if unlocked else branch["color"].darkened(0.15),
								"width": 3.0,
							})
				# 防止一列多节点时连线互相覆盖：节点进入后可被前置节点正确引用。

	graph.custom_minimum_size = Vector2(max_x + 80, max_y + 90)
	tree_box.custom_minimum_size = graph.custom_minimum_size
	graph.set_edges(edges)
	graph.queue_redraw()


func _make_node(node: Dictionary) -> Control:
	var tech_id := String(node.get("id", ""))
	var unlocked := Meta.has_tech(tech_id)
	var can_unlock := true
	for requirement: Variant in node.get("requires", []):
		if not Meta.unlocked_tech.has(String(requirement)):
			can_unlock = false
	var cost := int(node.get("cost", 0))

	var card := UIKit.paper_panel(UIKit.COL_BRONZE)
	card.mouse_filter = Control.MOUSE_FILTER_STOP
	var box := UIKit.vbox(3)
	card.add_child(box)
	box.add_child(UIKit.label(String(node.get("name", tech_id)), 17, UIKit.COL_RED if unlocked else UIKit.COL_INK))
	var desc := UIKit.label(String(node.get("desc", "")), 13, UIKit.COL_INK)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(desc)
	if unlocked:
		box.add_child(UIKit.label("已解锁", 13, Color(0.22, 0.42, 0.22)))
	elif not can_unlock:
		var names: Array[String] = []
		for requirement: Variant in node.get("requires", []):
			names.append(String(Content.tech(String(requirement)).get("name", requirement)))
		box.add_child(UIKit.label("前置：" + "、".join(names), 12, Color(0.38, 0.32, 0.22)))
	else:
		var button := UIKit.button(
			("解锁（%d 点）" % cost) if Meta.growth_points >= cost else ("点数不足（需 %d）" % cost),
			func() -> void: _unlock(tech_id),
			0
		)
		button.disabled = Meta.growth_points < cost
		box.add_child(button)
	return card


func _unlock(tech_id: String) -> void:
	if Meta.unlock_tech(tech_id):
		toast_label.text = "已解锁：%s" % String(Content.tech(tech_id).get("name", tech_id))
		AudioManager.play_sfx("upgrade", -8.0)
		toast_left = 2.0
		_refresh()
	else:
		toast_label.text = "无法解锁：点数不足或前置未满足"
		toast_left = 2.0


func _process(delta: float) -> void:
	if toast_left > 0.0:
		toast_left -= delta
		toast_label.visible = toast_left > 0.0
