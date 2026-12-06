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
	var handheld := Platform.is_handheld()
	var content := UIKit.modal_frame(self, "设置", "偏好会自动保存", 640.0, func() -> void: queue_free(), true)

	content.add_child(UIKit.section("声音"))
	content.add_child(_slider_row("音乐", Meta.music_volume, func(value: float) -> void: AudioManager.set_music_volume(value)))
	content.add_child(_slider_row("音效", Meta.sfx_volume, func(value: float) -> void:
		AudioManager.set_sfx_volume(value)
	))

	content.add_child(UIKit.spacer(2))
	content.add_child(UIKit.section("画面"))
	if handheld:
		content.add_child(UIKit.label("Dora 掌机：640×480 横屏 + 实体手柄；分辨率与窗口选项仅桌面生效。", 12, UIKit.COL_MUTED))
	elif Platform.is_mobile():
		content.add_child(UIKit.label("手机端自动横屏并适配安全区；分辨率与窗口选项仅桌面生效。", 12, UIKit.COL_MUTED))
	var quality_keys := ["low", "medium", "high"]
	var quality := OptionButton.new()
	quality.add_item("低画质（帧率优先）", 0)
	quality.add_item("中画质（平衡）", 1)
	quality.add_item("高画质（光影全开）", 2)
	quality.selected = maxi(0, quality_keys.find(Meta.quality))
	quality.item_selected.connect(func(index: int) -> void:
		Meta.quality = quality_keys[index]
		Meta.quality_explicit = true
		Meta.save_meta()
	)
	content.add_child(_field_row("画质档", "首次启动自动识别；手动选择后固定", quality))

	var detect := UIKit.button("重新检测硬件（推荐：%s）" % Platform.quality_label(Platform.detect_quality_tier()), func() -> void:
		var tier := Platform.detect_quality_tier()
		Meta.quality = tier
		Meta.quality_explicit = false
		Meta.save_meta()
		quality.selected = maxi(0, quality_keys.find(tier))
	, 0)
	detect.custom_minimum_size = Vector2(300, 36)
	content.add_child(_field_row("自动检测", "按 CPU / 内存 / GPU / 屏幕重新选择", detect))

	var display_checks: Dictionary = {}
	var resolution := OptionButton.new()
	var modes: Array = Meta.RESOLUTION_MODES.duplicate()
	if not modes.has(Meta.resolution):
		modes.append(Meta.resolution)
	for mode: String in modes:
		resolution.add_item(mode)
	resolution.selected = maxi(0, modes.find(Meta.resolution))
	resolution.item_selected.connect(func(index: int) -> void:
		Meta.resolution = String(modes[index])
		Meta.fullscreen = false
		Meta.borderless = false
		Meta.save_meta()
		_sync_display_checks(display_checks)
		Meta.apply_window_mode()
	)
	var resolution_row := _field_row("窗口分辨率", "选择后切到窗口模式，按所选尺寸显示", resolution)
	resolution_row.visible = not (Platform.is_mobile() or handheld)
	content.add_child(resolution_row)

	var ui_scale := OptionButton.new()
	var scales := [1.0, 1.15, 1.3]
	for value: float in scales:
		ui_scale.add_item("%d%%" % int(round(value * 100.0)))
	ui_scale.selected = clampi(scales.find(Meta.ui_scale), 0, scales.size() - 1)
	ui_scale.item_selected.connect(func(index: int) -> void:
		Meta.ui_scale = scales[index]
		Meta.save_meta()
		if get_window() != null:
			get_window().content_scale_factor = Meta.ui_scale
	)
	var ui_scale_row := _field_row("界面缩放", "放大文字与控件", ui_scale)
	ui_scale_row.visible = not handheld
	content.add_child(ui_scale_row)

	var fullscreen := CheckButton.new()
	display_checks["fullscreen"] = fullscreen
	fullscreen.button_pressed = Meta.fullscreen
	fullscreen.toggled.connect(func(pressed: bool) -> void:
		Meta.fullscreen = pressed
		if pressed:
			Meta.borderless = false
		Meta.save_meta()
		_sync_display_checks(display_checks)
		Meta.apply_window_mode()
	)
	var fullscreen_row := _field_row("全屏显示", "按显示器原生分辨率铺满", fullscreen)
	fullscreen_row.visible = not (Platform.is_mobile() or handheld)
	content.add_child(fullscreen_row)

	var borderless := CheckButton.new()
	display_checks["borderless"] = borderless
	borderless.button_pressed = Meta.borderless
	borderless.toggled.connect(func(pressed: bool) -> void:
		Meta.borderless = pressed
		if pressed:
			Meta.fullscreen = false
		Meta.save_meta()
		_sync_display_checks(display_checks)
		Meta.apply_window_mode()
	)
	var borderless_row := _field_row("无边框窗口", "铺满屏幕，避免鼠标移出窗口", borderless)
	borderless_row.visible = not (Platform.is_mobile() or handheld)
	content.add_child(borderless_row)

	content.add_child(UIKit.spacer(2))
	content.add_child(UIKit.section("体验"))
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

	var colorblind := CheckButton.new()
	colorblind.button_pressed = Meta.colorblind_mode
	colorblind.toggled.connect(func(pressed: bool) -> void:
		Meta.colorblind_mode = pressed
		Meta.save_meta()
	)
	content.add_child(_field_row("色盲友好", "我方改为蓝、敌方改为橙", colorblind))

	var cheat := CheckButton.new()
	cheat.button_pressed = Meta.cheat_mode
	cheat.toggled.connect(func(pressed: bool) -> void:
		Meta.cheat_mode = pressed
		Meta.save_meta()
	)
	content.add_child(_field_row("演武模式", "无限粮材金与功勋，畅快试阵（不计入最佳战绩）", cheat))

	content.add_child(UIKit.spacer(2))
	content.add_child(UIKit.section("键位（外接键盘）" if Platform.is_mobile() else "键位"))
	var keys := [KEY_W, KEY_A, KEY_S, KEY_D, KEY_UP, KEY_LEFT, KEY_DOWN, KEY_RIGHT,
		KEY_E, KEY_R, KEY_Q, KEY_F, KEY_SHIFT, KEY_SPACE, KEY_TAB, KEY_1, KEY_2]
	var bindings := [
		["move_forward", "前进"], ["move_back", "后退"],
		["move_left", "左移"], ["move_right", "右移"],
		["sprint", "疾跑 / 闪避"], ["skill", "武器技能"],
		["secondary", "副技能"], ["block", "盾刀格挡"], ["toggle_strategy", "战略模式"],
	]
	for entry: Array in bindings:
		var action := String(entry[0])
		var option := OptionButton.new()
		for keycode: int in keys:
			option.add_item(OS.get_keycode_string(keycode))
		var current := int(Meta.keybinds.get(action, InputAdapter.ACTIONS[action][0]))
		option.selected = maxi(0, keys.find(current))
		option.item_selected.connect(func(index: int) -> void:
			Meta.keybinds[action] = keys[index]
			Meta.save_meta()
			InputAdapter.reload_bindings()
		)
		content.add_child(_field_row(String(entry[1]), "", option))

	content.add_child(UIKit.spacer(6))
	var foot := UIKit.hbox(10)
	content.add_child(foot)
	foot.add_child(UIKit.label("Esc 关闭", 13, UIKit.COL_FAINT))
	foot.add_child(UIKit.hspacer())
	var close := UIKit.primary_button("完成", func() -> void: queue_free(), 160, 18)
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
	return UIKit.frame_panel(Color(0.123, 0.112, 0.094, 0.85), Color(0.096, 0.087, 0.073, 0.85), UIKit.COL_LINE_SOFT, 16, 8, false)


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


func _sync_display_checks(checks: Dictionary) -> void:
	var fullscreen := checks.get("fullscreen") as CheckButton
	if fullscreen != null:
		fullscreen.set_pressed_no_signal(Meta.fullscreen)
	var borderless := checks.get("borderless") as CheckButton
	if borderless != null:
		borderless.set_pressed_no_signal(Meta.borderless)
