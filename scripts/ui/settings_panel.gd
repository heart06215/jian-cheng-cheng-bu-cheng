class_name SettingsPanel
extends Control
## 基础设置：音乐/音效音量、全屏。写入局外存档。

static func open(parent: Control) -> SettingsPanel:
	var panel := SettingsPanel.new()
	parent.add_child(panel)
	UIKit.full_rect(panel)
	panel._build()
	return panel


func _build() -> void:
	UIKit.background(self, Color(0, 0, 0, 0.76))
	var center := CenterContainer.new()
	add_child(center)
	UIKit.full_rect(center)
	var panel := UIKit.panel(UIKit.COL_PANEL_LIGHT)
	panel.custom_minimum_size = Vector2(520, 0)
	center.add_child(panel)
	var box := UIKit.vbox(10)
	panel.add_child(box)
	box.add_child(UIKit.label("设置", 28, UIKit.COL_GOLD))

	box.add_child(UIKit.label("音乐音量", 15, UIKit.COL_MUTED))
	var music := HSlider.new()
	music.min_value = 0.0
	music.max_value = 1.0
	music.step = 0.05
	music.value = Meta.music_volume
	music.custom_minimum_size = Vector2(460, 0)
	music.value_changed.connect(func(value: float) -> void: AudioManager.set_music_volume(value))
	box.add_child(music)

	box.add_child(UIKit.label("音效音量", 15, UIKit.COL_MUTED))
	var sfx := HSlider.new()
	sfx.min_value = 0.0
	sfx.max_value = 1.0
	sfx.step = 0.05
	sfx.value = Meta.sfx_volume
	sfx.custom_minimum_size = Vector2(460, 0)
	sfx.value_changed.connect(func(value: float) -> void:
		AudioManager.set_sfx_volume(value)
	)
	box.add_child(sfx)

	box.add_child(UIKit.label("画质档（下局战场生效）", 15, UIKit.COL_MUTED))
	var quality := OptionButton.new()
	quality.add_item("高画质（阴影 + SSAO + 远景人群）", 0)
	quality.add_item("低画质（关阴影/SSAO/远景）", 1)
	quality.selected = 0 if Meta.quality == "high" else 1
	quality.item_selected.connect(func(index: int) -> void:
		Meta.quality = "high" if index == 0 else "low"
		Meta.save_meta()
	)
	box.add_child(quality)

	box.add_child(UIKit.label("窗口分辨率", 15, UIKit.COL_MUTED))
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
	box.add_child(resolution)

	var shake := CheckButton.new()
	shake.text = "镜头震动"
	shake.button_pressed = Meta.screen_shake
	shake.toggled.connect(func(pressed: bool) -> void:
		Meta.screen_shake = pressed
		Meta.save_meta()
	)
	box.add_child(shake)

	var reduced := CheckButton.new()
	reduced.text = "低特效（减少碎片/数字/刀光）"
	reduced.button_pressed = Meta.reduced_vfx
	reduced.toggled.connect(func(pressed: bool) -> void:
		Meta.reduced_vfx = pressed
		Meta.save_meta()
	)
	box.add_child(reduced)

	var pixel := CheckButton.new()
	pixel.text = "像素化 3D（硬边，战场生效）"
	pixel.button_pressed = Meta.pixel_3d
	pixel.toggled.connect(func(pressed: bool) -> void:
		Meta.pixel_3d = pressed
		Meta.save_meta()
	)
	box.add_child(pixel)

	var fullscreen := CheckButton.new()
	fullscreen.text = "全屏显示"
	fullscreen.button_pressed = Meta.fullscreen
	fullscreen.toggled.connect(func(pressed: bool) -> void: _set_fullscreen(pressed))
	box.add_child(fullscreen)

	box.add_child(UIKit.hsep())
	box.add_child(UIKit.button("关闭", func() -> void: queue_free(), 140))


func _set_fullscreen(pressed: bool) -> void:
	Meta.fullscreen = pressed
	Meta.save_meta()
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_mode(
		DisplayServer.WINDOW_MODE_FULLSCREEN if pressed else DisplayServer.WINDOW_MODE_WINDOWED
	)
