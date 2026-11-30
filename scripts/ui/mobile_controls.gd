class_name MobileControls
extends Control
## 移动端战斗浮层：左下虚拟摇杆 + 右下攻击/技能/闪避/火油/格挡/疾跑/战略。
## 只在 Android/iOS 或 --mobile 启动时由 BattleRoot 创建；桌面键鼠流程不变。

var battle: Node = null
var hero: HeroUnit = null
var joystick: TouchStick = null
var attack_button: Button = null
var skill_button: Button = null
var dash_button: Button = null
var secondary_button: Button = null
var block_button: Button = null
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
	set_process(true)


func _build() -> void:
	joystick = TouchStick.new()
	joystick.name = "MoveStick"
	add_child(joystick)
	joystick.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	joystick.offset_left = 28
	joystick.offset_top = -210
	joystick.offset_right = 188
	joystick.offset_bottom = -50
	joystick.changed.connect(_on_move)

	attack_button = _make_round_button("攻击", 112, UIKit.COL_RED, 22)
	_place_bottom_right(attack_button, 112, 28, 210)
	attack_button.button_down.connect(func() -> void:
		if hero != null:
			hero.set_touch_attack(true)
	)
	attack_button.button_up.connect(func() -> void:
		if hero != null:
			hero.set_touch_attack(false)
	)

	skill_button = _make_round_button("技能", 84, UIKit.COL_GOLD, 16)
	_place_bottom_right(skill_button, 84, 150, 210)
	skill_button.pressed.connect(func() -> void:
		if hero != null:
			hero.try_skill()
	)

	secondary_button = _make_round_button("火油", 84, UIKit.COL_EMBER, 15)
	_place_bottom_right(secondary_button, 84, 244, 210)
	secondary_button.pressed.connect(func() -> void:
		if hero != null:
			hero.try_secondary()
	)

	dash_button = _make_round_button("闪避", 84, UIKit.COL_JADE, 16)
	_place_bottom_right(dash_button, 84, 150, 304)
	dash_button.pressed.connect(func() -> void:
		if hero != null:
			hero.try_dash()
	)

	sprint_button = _make_round_button("疾跑", 84, UIKit.COL_BLUE, 16)
	_place_bottom_right(sprint_button, 84, 244, 304)
	sprint_button.toggle_mode = true
	sprint_button.toggled.connect(func(pressed: bool) -> void:
		if hero != null:
			hero.set_touch_sprint(pressed)
	)

	block_button = _make_round_button("格挡", 76, UIKit.COL_BRONZE, 15)
	_place_bottom_right(block_button, 76, 28, 332)
	block_button.button_down.connect(func() -> void:
		if hero != null:
			hero.set_touch_block(true)
	)
	block_button.button_up.connect(func() -> void:
		if hero != null:
			hero.set_touch_block(false)
	)

	strategy_button = _make_round_button("战略", 76, UIKit.COL_LINE, 15)
	_place_bottom_right(strategy_button, 76, 28, 420)
	strategy_button.pressed.connect(func() -> void:
		if battle != null and battle.has_method("toggle_strategy"):
			battle.toggle_strategy()
	)


func _on_move(value: Vector2) -> void:
	if hero != null:
		hero.set_touch_move(value)


func _place_bottom_right(control: Control, side: float, right: float, bottom: float) -> void:
	control.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	control.offset_left = -right - side
	control.offset_top = -bottom - side
	control.offset_right = -right
	control.offset_bottom = -bottom


func _make_round_button(text: String, side: float, accent: Color, font_size: int) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(side, side)
	button.size = Vector2(side, side)
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color(0.96, 0.90, 0.76))
	button.add_theme_color_override("font_hover_color", Color(1.0, 0.95, 0.82))
	button.add_theme_color_override("font_pressed_color", Color(1.0, 0.90, 0.62))
	button.add_theme_color_override("font_disabled_color", Color(0.48, 0.46, 0.42))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color(0.075, 0.068, 0.056, 0.82)
	normal.border_color = Color(accent.r, accent.g, accent.b, 0.85)
	normal.set_border_width_all(2)
	normal.set_corner_radius_all(int(side * 0.5))
	normal.content_margin_left = 2
	normal.content_margin_right = 2
	normal.content_margin_top = 2
	normal.content_margin_bottom = 2
	var pressed_style: StyleBoxFlat = normal.duplicate()
	pressed_style.bg_color = Color(accent.r, accent.g, accent.b, 0.34)
	pressed_style.border_color = Color(accent.r, accent.g, accent.b, 1.0)
	var disabled_style: StyleBoxFlat = normal.duplicate()
	disabled_style.bg_color = Color(0.05, 0.048, 0.042, 0.55)
	disabled_style.border_color = Color(0.35, 0.33, 0.30, 0.45)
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
	attack_button.disabled = hero.dead
	block_button.disabled = hero.dead or hero.weapon_id != "sword"
	skill_button.disabled = hero.dead or hero.skill_cd > 0.0
	secondary_button.disabled = hero.dead or not hero.has_secondary() or hero.secondary_cd > 0.0
	dash_button.disabled = hero.dead or GameClock.game_seconds < hero.dash_cd_until
	sprint_button.disabled = hero.dead
	if sprint_button.button_pressed != hero.touch_sprint:
		sprint_button.set_pressed_no_signal(hero.touch_sprint)
	skill_button.text = "技能\n%.0f" % ceil(hero.skill_cd) if hero.skill_cd > 0.0 else "技能"
	secondary_button.text = "火油\n%.0f" % ceil(hero.secondary_cd) if hero.secondary_cd > 0.0 else "火油"
	dash_button.text = "闪避\n%.0f" % ceil(maxf(0.0, hero.dash_cd_until - GameClock.game_seconds)) if GameClock.game_seconds < hero.dash_cd_until else "闪避"
	strategy_button.text = "战略\n返回" if GameClock.is_strategy() else "战略"


class TouchStick extends Control:
	signal changed(value: Vector2)

	var active: bool = false
	var touch_index: int = -1
	var value: Vector2 = Vector2.ZERO
	var knob: Vector2 = Vector2.ZERO
	var radius: float = 64.0

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP
		focus_mode = Control.FOCUS_NONE
		queue_redraw()

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventScreenTouch:
			var touch := event as InputEventScreenTouch
			if touch.pressed and not active:
				active = true
				touch_index = touch.index
				_update(touch.position)
			elif not touch.pressed and touch.index == touch_index:
				_release()
		elif event is InputEventScreenDrag:
			var drag := event as InputEventScreenDrag
			if active and drag.index == touch_index:
				_update(drag.position)
		elif event is InputEventMouseButton:
			var mb := event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					active = true
					_update(mb.position)
				else:
					_release()
		elif event is InputEventMouseMotion and active:
			_update((event as InputEventMouseMotion).position)

	func _input(event: InputEvent) -> void:
		# 手指滑出摇杆区域时仍要收到松开事件，避免摇杆卡住。
		if event is InputEventScreenTouch:
			var touch := event as InputEventScreenTouch
			if not touch.pressed and active and touch.index == touch_index:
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
		draw_circle(center, radius + 8.0, Color(0.0, 0.0, 0.0, 0.24))
		draw_circle(center, radius, Color(0.10, 0.095, 0.078, 0.58))
		draw_arc(center, radius, 0.0, TAU, 48, Color(0.78, 0.64, 0.36, 0.60), 2.0)
		draw_circle(center + knob, 24.0, Color(0.95, 0.82, 0.45, 0.78))
		draw_arc(center + knob, 24.0, 0.0, TAU, 32, Color(1.0, 0.92, 0.68, 0.9), 2.0)
