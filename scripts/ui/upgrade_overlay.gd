class_name UpgradeOverlay
extends Control
## 通用三选一强化浮层：立即暂停并等待选择（战前整军议事也复用）。

static func open(parent: Control, title: String, cards: Array, on_pick: Callable) -> UpgradeOverlay:
	var overlay := UpgradeOverlay.new()
	parent.add_child(overlay)
	UIKit.full_rect(overlay)
	overlay._build(title, cards, on_pick)
	return overlay


func _build(title: String, cards: Array, on_pick: Callable) -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.74)
	add_child(dim)
	UIKit.full_rect(dim)

	var center := CenterContainer.new()
	add_child(center)
	UIKit.full_rect(center)
	var panel := UIKit.panel(UIKit.COL_PANEL_LIGHT)
	center.add_child(panel)
	var box := UIKit.vbox(10)
	panel.add_child(box)
	box.add_child(UIKit.label(title, 26, UIKit.COL_GOLD))

	var row := UIKit.hbox(12)
	box.add_child(row)
	var first_button: Button = null
	for card: Variant in cards:
		if card is Dictionary:
			var card_control := _make_card(card, on_pick)
			row.add_child(card_control)
			if first_button == null:
				first_button = card_control.get_meta("pick_button", null)
	if first_button != null:
		first_button.grab_focus.call_deferred()


func _make_card(card: Dictionary, on_pick: Callable) -> Control:
	var panel := UIKit.panel(UIKit.COL_PANEL)
	panel.custom_minimum_size = Vector2(250, 180)
	var box := UIKit.vbox(6)
	panel.add_child(box)
	box.add_child(UIKit.label(String(card.get("name", "")), 20, UIKit.COL_GOLD))
	var desc := UIKit.label(String(card.get("desc", "")), 15)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.custom_minimum_size = Vector2(220, 56)
	box.add_child(desc)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(fill)
	var pick := UIKit.button("选择", func() -> void:
		if on_pick.is_valid():
			on_pick.call(card)
		queue_free()
	)
	pick.focus_mode = Control.FOCUS_ALL
	panel.set_meta("pick_button", pick)
	box.add_child(pick)
	return panel
