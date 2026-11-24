class_name SettingsPanel
extends Control
## 设置：声音 / 画面 / 体验三组。写入局外存档。功能与原版一致，只重做呈现。

static func open(parent: Control) -> SettingsPanel:
	var panel := SettingsPanel.new()
	parent.add_child(panel)
	UIKit.full_rect(panel)
	UIKit.apply(panel)
	panel._build()
	return panel


func _build() -> void:
	var content := UIKit.modal_frame(self, "设 置", "永昌堡 · 偏好会自动保存", 640.0, func() -> void: queue_free())

	content.add_child(UIKit.section("声 音"))
	content.add_child(_slider_row("音乐", Meta.music_volume, func(value: float) -> void: AudioManager.set_music_volume(value)))
	content.add_child(_slider_row("音效", Meta.sfx_volume, func(value: float) -> void:
		AudioManager.set_sfx_volume(value)
	))

	content.add_child(UIKit.spacer(2))
	content.add_child(UIKit.section("画 面"))
	var quality := OptionButton.new()
	quality.add_item("高画质（阴影 + SSAO + 远景人群）", 0)
	quality.add_item("低画质（关阴影/SSAO/远景）", 1)
	quality.selected = 0 if Meta.quality == "high" else 1
	quality.item_selected.connect(func(index: int) -> void:
		Meta.quality = "high" if index == 0 else "low"
		Meta.save_meta()
	)
	content.add_child(_field_row("画质档", "下局战场生效", quality))

	var resolution := OptionButton.new()
	var modes := ["1280x720", "1600x900", "1920x1080"]
	for mode: String in modes:
		resolution.add_item(mode)
	resolution.selected = maxi(0, modes.find(Meta.resolution))
	resolution.item_selected.connect(func(index: int) -> void:
		Meta.resolution = modes[index]
		Meta.save_meta()
		var parts := Meta.resolution.split("x")
		if parts.size() == 2 and DisplayServer.get_name() != "headless":
			DisplayServer.window_set_size(Vector2i(int(parts[0]), int(parts[1])))
	)
	content.add_child(_field_row("窗口分辨率", "", resolution))

	var fullscreen := CheckButton.new()
	fullscreen.button_pressed = Meta.fullscreen
	fullscreen.toggled.connect(func(pressed: bool) -> void: _set_fullscreen(pressed))
	content.add_child(_field_row("全屏显示", "", fullscreen))

	content.add_child(UIKit.spacer(2))
	content.add_child(UIKit.section("体 验"))
	var shake := CheckButton.new()
	shake.button_pressed = Meta.screen_shake
	shake.toggled.connect(func(pressed: bool) -> void:
		Meta.screen_shake = pressed
		Meta.save_meta()
	)
	content.add_child(_field_row("镜头震动", "受击与爆炸时的画面晃动", shake))

	var reduced := CheckButton.new()
	reduced.button_pressed = Meta.reduced_vfx
	reduced.toggled.connect(func(pressed: bool) -> void:
		Meta.reduced_vfx = pressed
		Meta.save_meta()
	)
	content.add_child(_field_row("低特效", "减少碎片、伤害数字与刀光", reduced))

	var cheat := CheckButton.new()
	cheat.button_pressed = Meta.cheat_mode
	cheat.toggled.connect(func(pressed: bool) -> void:
		Meta.cheat_mode = pressed
		Meta.save_meta()
	)
	content.add_child(_field_row("作弊模式", "无限资源与科技点；本局不计入最佳评分", cheat))

	content.add_child(UIKit.spacer(6))
	var foot := UIKit.hbox(10)
	content.add_child(foot)
	foot.add_child(UIKit.label("Esc 关闭", 13, UIKit.COL_FAINT))
	foot.add_child(UIKit.hspacer())
	var close := UIKit.primary_button("完 成", func() -> void: queue_free(), 160, 18)
	foot.add_child(close)
	close.grab_focus.call_deferred()


func _row_label(title: String, hint: String) -> VBoxContainer:
	var col := UIKit.vbox(0)
	col.custom_minimum_size = Vector2(200, 0)
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	col.add_child(UIKit.label(title, 17, UIKit.COL_TEXT))
	if hint != "":
		col.add_child(UIKit.label(hint, 12, UIKit.COL_FAINT))
	return col


func _row_panel() -> PanelContainer:
	return UIKit.frame_panel(Color(0.085, 0.115, 0.165, 0.85), Color(0.065, 0.090, 0.130, 0.85), UIKit.COL_LINE_SOFT, 16, 8, false)


func _field_row(title: String, hint: String, control: Control) -> PanelContainer:
	var p := _row_panel()
	var row := UIKit.hbox(12)
	p.add_child(row)
	row.add_child(_row_label(title, hint))
	row.add_child(UIKit.hspacer())
	control.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if control is OptionButton:
		control.custom_minimum_size = Vector2(300, 36)
	row.add_child(control)
	return p


func _slider_row(title: String, value: float, on_change: Callable) -> PanelContainer:
	var p := _row_panel()
	var row := UIKit.hbox(12)
	p.add_child(row)
	row.add_child(_row_label(title, ""))
	var slider := HSlider.new()
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.05
	slider.value = value
	slider.custom_minimum_size = Vector2(280, 24)
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(slider)
	var pct := UIKit.label("%d%%" % int(round(value * 100.0)), 16, UIKit.COL_GOLD)
	pct.custom_minimum_size = Vector2(52, 0)
	pct.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(pct)
	slider.value_changed.connect(func(v: float) -> void:
		pct.text = "%d%%" % int(round(v * 100.0))
		on_change.call(v)
	)
	return p


func _set_fullscreen(pressed: bool) -> void:
	Meta.fullscreen = pressed
	Meta.save_meta()
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if pressed else DisplayServer.WINDOW_MODE_WINDOWED
	)
