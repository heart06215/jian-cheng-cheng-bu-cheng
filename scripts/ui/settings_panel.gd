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
		AudioManager.play_sfx("ui_click", -2.0)
	)
	box.add_child(sfx)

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
