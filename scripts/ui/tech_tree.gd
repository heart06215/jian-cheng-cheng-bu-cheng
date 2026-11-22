extends Control
## 局外科技树：用发展点数解锁永久效果；四个分支、带前置依赖。

const BRANCHES := [
	{"id": "economy", "name": "经济", "color": Color(0.62, 0.74, 0.46)},
	{"id": "defense", "name": "城防", "color": Color(0.55, 0.65, 0.78)},
	{"id": "military", "name": "军事", "color": Color(0.82, 0.60, 0.40)},
	{"id": "hero", "name": "英雄", "color": Color(0.85, 0.70, 0.36)},
	{"id": "weapon", "name": "兵器", "color": Color(0.86, 0.48, 0.35)},
]

var points_label: Label
var tree_box: HBoxContainer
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
	header.add_child(UIKit.title("局外科技", 38))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(gap)
	points_label = UIKit.label("", 20, UIKit.COL_GOLD)
	header.add_child(points_label)
	header.add_child(UIKit.button("返回主菜单", func() -> void: Flow.to_menu(), 140))

	root.add_child(UIKit.label(
		"发展点数来自每局战绩。科技为永久效果，下局开始生效；城砖自愈是唯一解锁城墙被动回血的途径。",
		15,
		UIKit.COL_MUTED
	))

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_child(scroll)
	tree_box = UIKit.hbox(14)
	tree_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(tree_box)

	toast_label = UIKit.label("", 16, UIKit.COL_GOLD)
	root.add_child(toast_label)
	_refresh()


func _refresh() -> void:
	points_label.text = "可用发展点数：%d" % Meta.growth_points
	for child: Node in tree_box.get_children():
		child.queue_free()
	for branch: Dictionary in BRANCHES:
		tree_box.add_child(_make_branch(branch))


func _make_branch(branch: Dictionary) -> Control:
	var panel := UIKit.panel(UIKit.COL_PANEL_LIGHT)
	panel.custom_minimum_size = Vector2(370, 0)
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var box := UIKit.vbox(8)
	panel.add_child(box)
	box.add_child(UIKit.label(String(branch["name"]), 24, branch["color"]))
	box.add_child(UIKit.hsep())
	for entry: Variant in Content.list_of("tech"):
		if entry is Dictionary and String(entry.get("branch", "")) == String(branch["id"]):
			box.add_child(_make_node(entry))
	return panel


func _make_node(node: Dictionary) -> Control:
	var tech_id := String(node.get("id", ""))
	var unlocked := Meta.has_tech(tech_id)
	var can_unlock := true
	for requirement: Variant in node.get("requires", []):
		if not Meta.unlocked_tech.has(String(requirement)):
			can_unlock = false
	var cost := int(node.get("cost", 0))

	var card := UIKit.paper_panel(UIKit.COL_BRONZE)
	var box := UIKit.vbox(4)
	card.add_child(box)
	box.add_child(UIKit.label(String(node.get("name", tech_id)), 18, UIKit.COL_RED if unlocked else UIKit.COL_INK))
	var desc := UIKit.label(String(node.get("desc", "")), 14, UIKit.COL_INK)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(desc)

	if unlocked:
		box.add_child(UIKit.label("已解锁", 14, Color(0.22, 0.42, 0.22)))
	elif not can_unlock:
		var names: Array[String] = []
		for requirement: Variant in node.get("requires", []):
			names.append(String(Content.tech(String(requirement)).get("name", requirement)))
		box.add_child(UIKit.label("前置：" + "、".join(names), 13, Color(0.38, 0.32, 0.22)))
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
		AudioManager.play_sfx("upgrade", -3.0)
		toast_left = 2.0
		_refresh()
	else:
		toast_label.text = "无法解锁：点数不足或前置未满足"
		toast_left = 2.0


func _process(delta: float) -> void:
	if toast_left > 0.0:
		toast_left -= delta
		toast_label.visible = toast_left > 0.0
