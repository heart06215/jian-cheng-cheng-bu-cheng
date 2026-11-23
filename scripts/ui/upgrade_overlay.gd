class_name UpgradeOverlay
extends Control
## 通用三选一强化浮层：立即暂停并等待选择（战前整军议事也复用）。
## 卡片与战中强化共用 UIKit.upgrade_card；数字键 1/2/3 可直接选择。

static func open(parent: Control, title: String, cards: Array, on_pick: Callable) -> UpgradeOverlay:
	var overlay := UpgradeOverlay.new()
	parent.add_child(overlay)
	UIKit.full_rect(overlay)
	UIKit.apply(overlay)
	overlay._build(title, cards, on_pick)
	return overlay


func _build(title: String, cards: Array, on_pick: Callable) -> void:
	var content := UIKit.modal_frame(self, title, "三张之中择其一，效果持续整局。", 1000.0)
	var row := UIKit.hbox(18)
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	content.add_child(row)
	var buttons: Array = []
	var index := 0
	for card: Variant in cards:
		if card is Dictionary:
			var data: Dictionary = card
			var card_control := UIKit.upgrade_card(data, func() -> void:
				if on_pick.is_valid():
					on_pick.call(data)
				queue_free()
			, index)
			row.add_child(card_control)
			buttons.append(card_control.get_meta("pick_button", null))
			index += 1
	UIKit.attach_number_keys(self, buttons)
	if not buttons.is_empty() and buttons[0] is Button:
		(buttons[0] as Button).grab_focus.call_deferred()
