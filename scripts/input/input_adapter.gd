extends Node
## 输入抽象层：Windows 键鼠动作集中注册，未来 Android 摇杆/按钮复用同一组动作名。

const ACTIONS := {
	"move_forward": [KEY_W, KEY_UP],
	"move_back": [KEY_S, KEY_DOWN],
	"move_left": [KEY_A, KEY_LEFT],
	"move_right": [KEY_D, KEY_RIGHT],
	"sprint": [KEY_SHIFT],
	"skill": [KEY_E],
	"secondary": [KEY_R],
	"block": [KEY_Q],
	"toggle_strategy": [KEY_TAB],
	"cancel": [KEY_ESCAPE],
	"dash": [KEY_SPACE],
	"pause": [KEY_ESCAPE],
}


func _ready() -> void:
	_register_actions()


func _register_actions() -> void:
	for action: String in ACTIONS.keys():
		if not InputMap.has_action(action):
			InputMap.add_action(action)
		# 允许设置页覆盖默认键位；重载时先清掉旧键盘事件，保留手柄事件。
		for event: InputEvent in InputMap.action_get_events(action).duplicate():
			if event is InputEventKey:
				InputMap.action_erase_event(action, event)
		var override := int(Meta.keybinds.get(action, 0))
		var keycodes: Array = [override] if override != 0 else ACTIONS[action]
		for keycode: int in keycodes:
			var event := InputEventKey.new()
			event.physical_keycode = keycode
			event.keycode = keycode
			InputMap.action_add_event(action, event)
	if not InputMap.has_action("attack"):
		InputMap.add_action("attack")
		var mouse := InputEventMouseButton.new()
		mouse.button_index = MOUSE_BUTTON_LEFT
		InputMap.action_add_event("attack", mouse)
	if not InputMap.has_action("block"):
		InputMap.add_action("block")
	# 右键改为和 Shift 一样闪避；格挡只保留 Q/手柄 LB，避免一键两义。
	for ev: InputEvent in InputMap.action_get_events("block").duplicate():
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
			InputMap.action_erase_event("block", ev)
	if not InputMap.has_action("dash"):
		InputMap.add_action("dash")
	var has_right_dash := false
	for ev: InputEvent in InputMap.action_get_events("dash"):
		if ev is InputEventMouseButton and (ev as InputEventMouseButton).button_index == MOUSE_BUTTON_RIGHT:
			has_right_dash = true
			break
	if not has_right_dash:
		var right_mouse := InputEventMouseButton.new()
		right_mouse.button_index = MOUSE_BUTTON_RIGHT
		InputMap.action_add_event("dash", right_mouse)
	# Dora 掌机 / 通用手柄：A 攻击、X 技能、Y 火油、LB 格挡、RB 闪避、RT 疾跑、Back 战略、Start 战况。
	_add_joy_button("attack", JOY_BUTTON_A)
	_add_joy_button("block", JOY_BUTTON_LEFT_SHOULDER)
	_add_joy_button("sprint", JOY_BUTTON_LEFT_STICK)
	_add_joy_button("skill", JOY_BUTTON_X)
	_add_joy_button("secondary", JOY_BUTTON_Y)
	_add_joy_button("toggle_strategy", JOY_BUTTON_BACK)
	_add_joy_button("dash", JOY_BUTTON_RIGHT_SHOULDER)
	_add_joy_button("pause", JOY_BUTTON_START)
	_add_joy_axis("sprint", JOY_AXIS_TRIGGER_RIGHT, 1.0)
	_add_joy_axis("move_left", JOY_AXIS_LEFT_X, -1.0)
	_add_joy_axis("move_right", JOY_AXIS_LEFT_X, 1.0)
	_add_joy_axis("move_forward", JOY_AXIS_LEFT_Y, -1.0)
	_add_joy_axis("move_back", JOY_AXIS_LEFT_Y, 1.0)
	_add_joy_button("move_left", JOY_BUTTON_DPAD_LEFT)
	_add_joy_button("move_right", JOY_BUTTON_DPAD_RIGHT)
	_add_joy_button("move_forward", JOY_BUTTON_DPAD_UP)
	_add_joy_button("move_back", JOY_BUTTON_DPAD_DOWN)


func reload_bindings() -> void:
	_register_actions()


func _add_joy_button(action: String, button: int) -> void:
	var event := InputEventJoypadButton.new()
	event.button_index = button
	event.pressed = true
	InputMap.action_add_event(action, event)


func _add_joy_axis(action: String, axis: int, value: float) -> void:
	var event := InputEventJoypadMotion.new()
	event.axis = axis
	event.axis_value = value
	InputMap.action_add_event(action, event)


func get_move_vector() -> Vector2:
	return Vector2(
		Input.get_axis("move_left", "move_right"),
		Input.get_axis("move_back", "move_forward")
	)


func attack_pressed() -> bool:
	return Input.is_action_just_pressed("attack")


func attack_held() -> bool:
	return Input.is_action_pressed("attack")


func attack_released() -> bool:
	return Input.is_action_just_released("attack")


func action_just_pressed(action: String) -> bool:
	return InputMap.has_action(action) and Input.is_action_just_pressed(action)


func action_pressed(action: String) -> bool:
	return InputMap.has_action(action) and Input.is_action_pressed(action)
