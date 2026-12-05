class_name MobileControls
extends Control
## 移动端战斗浮层：左下虚拟摇杆 + 右下攻击/技能/闪避/火油/格挡/疾跑/战略。
## 只在 Android/iOS 或 --mobile 启动时由 BattleRoot 创建；桌面键鼠流程不变。

var battle: Node = null
var hero: HeroUnit = null
var joystick: TouchStick = null
var attack_button: HoldButton = null
var skill_button: Button = null
var dash_button: Button = null
var secondary_button: Button = null
var block_button: HoldButton = null
var sprint_button: Button = null
var strategy_button: Button = null


func setup(battle_root: Node) -> void:
	battle = battle_root
	hero = battle.hero_unit if battle != null else null
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UIKit.full_rect(self)
	z_index = 30
	Platform.apply_safe_area(self)
	_build()
	if hero != null:
		hero.enable_mobile_controls()
	GameClock.mode_changed.connect(_on_mode_changed)
	visibility_changed.connect(_on_visibility_changed)
	set_process(true)


func _build() -> void:
	joystick = TouchStick.new()
	joystick.name = "MoveStick"
	add_child(joystick)
	joystick.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.offset_left = 26
	joystick.offset_top = -360
	joystick.offset_right = 226
	joystick.offset_bottom = -160
	joystick.radius = 80.0
	joystick.changed.connect(_on_move)

	attack_button = HoldButton.new()
	attack_button.can_start = _can_begin_hold
	_make_round_button("攻", 116, Color(0.95, 0.45, 0.34), 32, attack_button)
	_place_bottom_right(attack_button, 116, 28, 30)
	attack_button.hold_changed.connect(func(pressed: bool, canceled: bool) -> void:
		if is_instance_valid(hero):
			if canceled:
				hero.cancel_touch_attack()
			else:
				hero.set_touch_attack(pressed)
	)

	skill_button = _make_round_button("技", 86, Color(0.55, 0.78, 0.95), 24)
	_place_bottom_right(skill_button, 86, 158, 30)
	skill_button.pressed.connect(func() -> void:
		if hero != null:
			hero.try_skill()
	)

	dash_button = _make_round_button("闪", 74, Color(0.68, 0.78, 0.62), 22)
	_place_bottom_right(dash_button, 74, 250, 30)
	dash_button.pressed.connect(func() -> void:
		if hero != null:
			hero.try_dash()
	)

	secondary_button = _make_round_button("火", 74, Color(0.95, 0.62, 0.32), 22)
	_place_bottom_right(secondary_button, 74, 164, 128)
	secondary_button.pressed.connect(func() -> void:
		if hero != null:
			hero.try_secondary()
	)

	block_button = HoldButton.new()
	block_button.can_start = _can_begin_hold
	_make_round_button("盾", 64, Color(0.78, 0.68, 0.48), 20, block_button)
	_place_bottom_right(block_button, 64, 254, 118)
	block_button.hold_changed.connect(func(pressed: bool, _canceled: bool) -> void:
		if is_instance_valid(hero):
			hero.set_touch_block(pressed)
	)

	sprint_button = _make_round_button("跑", 64, Color(0.62, 0.72, 0.86), 20)
	_place_bottom_right(sprint_button, 64, 28, 158)
	sprint_button.toggle_mode = true
	sprint_button.toggled.connect(func(pressed: bool) -> void:
		if hero != null:
			hero.set_touch_sprint(pressed)
	)

	strategy_button = _make_round_button("战", 64, Color(0.74, 0.70, 0.62), 20)
	_place_bottom_right(strategy_button, 64, 24, 238)
	strategy_button.pressed.connect(func() -> void:
		if battle != null and battle.has_method("toggle_strategy"):
			battle.toggle_strategy()
	)


func _on_move(value: Vector2) -> void:
	if hero == null:
		return
	# 触屏 Y 向下为正，而 InputAdapter 约定“上 = +Y”；先翻转 Y 再喂给英雄。
	var v := Vector2(value.x, -value.y)
	var length := v.length()
	if length <= 0.12:
		hero.set_touch_move(Vector2.ZERO)
		return
	# 12% 死区 + 1.35 次幂响应曲线：轻推更细，推到边缘仍是全速。
	var magnitude := clampf((length - 0.12) / 0.88, 0.0, 1.0)
	hero.set_touch_move(v.normalized() * pow(magnitude, 1.35))


func _place_bottom_right(control: Control, side: float, right: float, bottom: float) -> void:
	control.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	control.offset_left = -right - side
	control.offset_top = -bottom - side
	control.offset_right = -right
	control.offset_bottom = -bottom


func _make_round_button(text: String, side: float, accent: Color, font_size: int, button: Button = null) -> Button:
	if button == null:
		button = Button.new()
	button.text = text
	button.set_meta("glyph", text)
	button.custom_minimum_size = Vector2(side, side)
	button.size = Vector2(side, side)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", UIKit.fs(font_size))
	button.add_theme_color_override("font_color", Color(0.96, 0.98, 1.0, 0.96))
	button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	button.add_theme_color_override("font_pressed_color", Color(1.0, 0.96, 0.86))
	button.add_theme_color_override("font_disabled_color", Color(0.55, 0.56, 0.58, 0.62))
	button.add_theme_color_override("font_outline_color", Color(0.02, 0.025, 0.035, 0.85))
	button.add_theme_constant_override("outline_size", 4)
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.035, 0.040, 0.055, 0.48)
	normal.border_color = Color(0.88, 0.92, 1.0, 0.58)
	normal.set_border_width_all(1)
	normal.set_corner_radius_all(int(side * 0.5))
	normal.shadow_color = Color(0.0, 0.0, 0.0, 0.32)
	normal.shadow_size = 7
	normal.content_margin_left = 2
	normal.content_margin_right = 2
	normal.content_margin_top = 2
	normal.content_margin_bottom = 2
	var pressed_style: StyleBoxFlat = normal.duplicate()
	pressed_style.bg_color = Color(accent.r, accent.g, accent.b, 0.32)
	pressed_style.border_color = Color(1.0, 1.0, 1.0, 0.92)
	var disabled_style: StyleBoxFlat = normal.duplicate()
	disabled_style.bg_color = Color(0.03, 0.034, 0.045, 0.26)
	disabled_style.border_color = Color(0.65, 0.68, 0.72, 0.22)
	disabled_style.shadow_size = 0
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", normal)
	button.add_theme_stylebox_override("pressed", pressed_style)
	button.add_theme_stylebox_override("disabled", disabled_style)
	add_child(button)
	return button


func _process(_delta: float) -> void:
	if battle == null or hero == null:
		return
	var hidden := bool(battle.ended) or bool(battle.upgrade_open)
	if battle.hud != null:
		hidden = hidden or bool(battle.hud.info_open)
	if battle.has_method("can_accept_combat_input") and not battle.can_accept_combat_input():
		hidden = true
	visible = not hidden
	if not visible:
		return
	var manual_unavailable := hero.dead or hero.auto_mode
	joystick.visible = not hero.auto_mode
	attack_button.disabled = manual_unavailable
	block_button.disabled = manual_unavailable or hero.weapon_id != "sword"
	if attack_button.disabled:
		attack_button.cancel()
	if block_button.disabled:
		block_button.cancel()
	skill_button.disabled = hero.dead or hero.skill_cd > 0.0
	secondary_button.disabled = hero.dead or not hero.has_secondary() or hero.secondary_cd > 0.0
	dash_button.disabled = hero.dead or GameClock.game_seconds < hero.dash_cd_until
	sprint_button.disabled = manual_unavailable
	if sprint_button.button_pressed != hero.touch_sprint:
		sprint_button.set_pressed_no_signal(hero.touch_sprint)
	_set_glyph(attack_button)
	_set_glyph(skill_button, hero.skill_cd)
	_set_glyph(secondary_button, hero.secondary_cd)
	_set_glyph(dash_button, maxf(0.0, hero.dash_cd_until - GameClock.game_seconds))
	_set_glyph(sprint_button)
	_set_glyph(block_button)
	strategy_button.text = "回" if GameClock.is_strategy() else "战"


func _on_mode_changed(_mode: int, _time_scale: float) -> void:
	_cancel_held_controls()


func _can_begin_hold() -> bool:
	return is_instance_valid(hero) and not hero.dead and not hero.auto_mode and is_instance_valid(battle) and battle.can_accept_combat_input()


func _on_visibility_changed() -> void:
	if not is_visible_in_tree():
		_cancel_held_controls()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_cancel_held_controls()


func _cancel_held_controls() -> void:
	if is_instance_valid(attack_button):
		attack_button.cancel()
	if is_instance_valid(block_button):
		block_button.cancel()
	if is_instance_valid(joystick) and joystick.active:
		joystick._release()
	if is_instance_valid(hero):
		hero.cancel_touch_attack()
		hero.set_touch_block(false)


func _set_glyph(button: Button, cooldown: float = -1.0) -> void:
	var glyph := String(button.get_meta("glyph", button.text))
	if cooldown > 0.01:
		button.text = "%s\n%d" % [glyph, int(ceil(cooldown))]
	else:
		button.text = glyph


class HoldButton extends Button:
	signal hold_changed(pressed: bool, canceled: bool)

	const NO_POINTER := -1
	const MOUSE_POINTER := -2
	var pointer := NO_POINTER
	var can_start: Callable

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		toggle_mode = true

	func _input(event: InputEvent) -> void:
		# Touch and mouse emulation must never acquire the same held button twice.
		if event is InputEventScreenTouch:
			if event.canceled or not event.pressed:
				if pointer == event.index:
					_release(event.canceled or not _contains(event.position))
					get_viewport().set_input_as_handled()
			elif _try_press(event.index, event.position):
				get_viewport().set_input_as_handled()
		elif event is InputEventScreenDrag and pointer == event.index:
			if not _contains(event.position):
				_release(true)
			get_viewport().set_input_as_handled()
		elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.device != InputEvent.DEVICE_ID_EMULATION:
			if event.pressed and _try_press(MOUSE_POINTER, event.position):
				get_viewport().set_input_as_handled()
			elif not event.pressed and pointer == MOUSE_POINTER:
				_release(not _contains(event.position))
				get_viewport().set_input_as_handled()
		elif event is InputEventMouseMotion and pointer == MOUSE_POINTER and not _contains(event.position):
			_release(true)

	func _contains(viewport_position: Vector2) -> bool:
		var local := get_global_transform_with_canvas().affine_inverse() * viewport_position
		return Rect2(Vector2.ZERO, size).has_point(local)

	func _try_press(index: int, position_in_viewport: Vector2) -> bool:
		if pointer != NO_POINTER or not is_visible_in_tree() or disabled or not _contains(position_in_viewport):
			return false
		if can_start.is_valid() and not can_start.call():
			return false
		pointer = index
		set_pressed_no_signal(true)
		hold_changed.emit(true, false)
		return true

	func cancel() -> void:
		if pointer != NO_POINTER:
			_release(true)

	func _release(canceled: bool) -> void:
		pointer = NO_POINTER
		set_pressed_no_signal(false)
		hold_changed.emit(false, canceled)


class TouchStick extends Control:
	signal changed(value: Vector2)

	var active: bool = false
	var touch_index: int = -1
	var value: Vector2 = Vector2.ZERO
	var knob: Vector2 = Vector2.ZERO
	var radius: float = 72.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_mode = Control.FOCUS_NONE
		# 手指滑出摇杆区域后松开时，_gui_input 收不到事件，必须靠 _input 兜底归零。
		set_process_input(true)
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			var touch := event as InputEventScreenTouch
			if touch.pressed and not touch.canceled and not active:
				active = true
				touch_index = touch.index
				_update(touch.position)
			elif (not touch.pressed or touch.canceled) and touch.index == touch_index:
				_release()
		elif event is InputEventScreenDrag:
			var drag := event as InputEventScreenDrag
			if active and drag.index == touch_index:
				_update(drag.position)
		elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed and not active:
					active = true
					_update(mb.position)
				elif not mb.pressed and touch_index == -1:
					_release()
		elif event is InputEventMouseMotion and active and touch_index == -1 and event.device != InputEvent.DEVICE_ID_EMULATION:
			_update((event as InputEventMouseMotion).position)

	func _input(event: InputEvent) -> void:
		# 手指/鼠标滑出摇杆区域时仍要收到松开事件，避免摇杆卡住。
		if event is InputEventScreenTouch:
			var touch := event as InputEventScreenTouch
			if (not touch.pressed or touch.canceled) and active and touch.index == touch_index:
				_release()
		elif event is InputEventMouseButton and event.device != InputEvent.DEVICE_ID_EMULATION:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT and not mb.pressed and active and touch_index == -1:
				_release()

	func _update(local_position: Vector2) -> void:
		var center := size * 0.5
		var offset := local_position - center
		if offset.length() > radius:
			offset = offset.normalized() * radius
		knob = offset
		value = offset / radius
		changed.emit(value)
		queue_redraw()

	func _release() -> void:
		active = false
		touch_index = -1
		knob = Vector2.ZERO
		value = Vector2.ZERO
		changed.emit(value)
		queue_redraw()

	func _draw() -> void:
		var center := size * 0.5
		var ring_alpha := 0.62 if active else 0.34
		draw_circle(center, radius + 6.0, Color(0.75, 0.84, 1.0, 0.035))
		draw_arc(center, radius, 0.0, TAU, 64, Color(0.88, 0.94, 1.0, ring_alpha), 2.0)
		# 四向刻度，模仿移动端摇杆的方向提示。
		for angle: float in [0.0, PI * 0.5, PI, PI * 1.5]:
			var dir := Vector2(cos(angle), sin(angle))
			draw_line(center + dir * (radius - 15.0), center + dir * (radius - 4.0), Color(0.90, 0.95, 1.0, ring_alpha * 0.9), 2.0)
		draw_circle(center + knob, 30.0, Color(0.72, 0.82, 1.0, 0.20))
		draw_circle(center + knob, 24.0, Color(0.88, 0.93, 1.0, 0.42))
		draw_arc(center + knob, 24.0, 0.0, TAU, 40, Color(1.0, 1.0, 1.0, 0.82), 2.0)
