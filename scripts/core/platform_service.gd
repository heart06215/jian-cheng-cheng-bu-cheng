extends Node
## 平台适配：桌面 / 移动 / Dora 掌机（吉祥机）。
## 桌面端默认不改变原有键鼠流程；Android/iOS 或 --mobile 启动时启用触摸 UI。
## Dora 掌机（吉祥机 Auspice Gear）为 3.5 寸 640×480 横屏 + 实体手柄：
## --dora / --handheld 启动、Platform.force_handheld，或移动设备小屏（≤1024×768）自动识别。
## 掌机走 800×600 逻辑分辨率 + 1.15 倍字号，保证 640×480 屏幕上中文可读。

## 掌机逻辑分辨率（4:3，对应 640×480 物理屏的 0.8 倍缩放）。
const HANDHELD_BASE_SIZE := Vector2i(800, 600)
## 手机逻辑分辨率：低于桌面的 1600×900，减少 GPU 填充压力。
const MOBILE_BASE_SIZE := Vector2i(1280, 720)
## 掌机字号倍率（配合 800×600 逻辑分辨率，正文约 15-16 物理像素）。
const HANDHELD_FONT_SCALE := 1.15
## 自动识别掌机的屏幕上限：640×480 / 800×600 等小屏设备。
const HANDHELD_SCREEN_MAX := Vector2i(1024, 768)
## Android 设备型号关键字（OS.get_model_name）。
const HANDHELD_MODEL_HINTS := ["dora", "auspice", "jixiang", "吉祥"]

## 测试/桌面调试用：强制按手机端运行。
var force_mobile: bool = false
## 测试/桌面调试用：强制按 Dora 掌机运行（800×600 逻辑分辨率 + 手柄提示）。
var force_handheld: bool = false


func is_mobile() -> bool:
	if force_mobile:
		return true
	if OS.has_feature("mobile"):
		return true
	if DisplayServer.get_name() in ["android", "ios"]:
		return true
	return "--mobile" in OS.get_cmdline_args() or "--mobile" in OS.get_cmdline_user_args()


## Dora 掌机（吉祥机）：小屏 + 实体手柄。命中后使用 800×600 逻辑分辨率。
func is_handheld() -> bool:
	if force_handheld:
		return true
	if _has_flag("--dora") or _has_flag("--handheld"):
		return true
	var model := OS.get_model_name().to_lower()
	for hint: String in HANDHELD_MODEL_HINTS:
		if model.contains(hint):
			return true
	if not is_mobile():
		return false
	if DisplayServer.get_name() == "headless":
		return false
	var screen := DisplayServer.screen_get_size()
	return screen.x > 0 and screen.y > 0 \
		and screen.x <= HANDHELD_SCREEN_MAX.x and screen.y <= HANDHELD_SCREEN_MAX.y


## 掌机是否以手柄为主要输入（用于提示文案与自动瞄准）。
func is_gamepad_mode() -> bool:
	if is_handheld():
		return true
	return Input.get_connected_joypads().size() > 0


## 手机端专用触屏控件：掌机屏太小，默认隐藏虚拟摇杆，改用手柄。
func prefers_touch_controls() -> bool:
	return is_mobile() and not is_handheld()


func is_touchscreen() -> bool:
	if is_mobile():
		return true
	return DisplayServer.is_touchscreen_available()


## 掌机逻辑分辨率；桌面/手机保持工程默认 1600×900。
func base_viewport_size() -> Vector2i:
	if is_handheld():
		return HANDHELD_BASE_SIZE
	return Vector2i(
		int(ProjectSettings.get_setting("display/window/size/viewport_width", 1600)),
		int(ProjectSettings.get_setting("display/window/size/viewport_height", 900))
	)


## 掌机字号倍率；其他平台 1.0，不改变原有排版。
func ui_font_scale() -> float:
	return HANDHELD_FONT_SCALE if is_handheld() else 1.0


## 启动时应用显示配置：掌机覆盖逻辑分辨率（4:3），其余沿用 project.godot。
func apply_display_profile(window: Window) -> void:
	if window == null:
		return
	if is_handheld():
		window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		window.content_scale_size = HANDHELD_BASE_SIZE
		window.content_scale_factor = 1.0
	elif is_mobile():
		window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
		window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
		window.content_scale_size = MOBILE_BASE_SIZE
		window.content_scale_factor = 1.0


## 移动端默认流畅画质：先保证帧率，玩家可在设置里改自动/高画质。
func default_quality() -> String:
	return "low" if (is_mobile() or is_handheld()) else "high"


## 是否默认精简非关键特效；移动端先靠低画质档控帧，保留伤害数字等战斗反馈。
func prefers_reduced_vfx() -> bool:
	return false


## 返回当前屏幕安全区的四边内缩量（逻辑像素）。
func safe_insets(viewport_size: Vector2) -> Dictionary:
	if not is_mobile() or viewport_size.x <= 0.0 or viewport_size.y <= 0.0:
		return {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	var screen_size := DisplayServer.screen_get_size()
	var safe := DisplayServer.get_display_safe_area()
	if screen_size.x <= 0 or screen_size.y <= 0 or safe.size.x <= 0 or safe.size.y <= 0:
		return {"left": 0.0, "top": 0.0, "right": 0.0, "bottom": 0.0}
	var sx := viewport_size.x / float(screen_size.x)
	var sy := viewport_size.y / float(screen_size.y)
	return {
		"left": float(safe.position.x) * sx,
		"top": float(safe.position.y) * sy,
		"right": float(screen_size.x - safe.position.x - safe.size.x) * sx,
		"bottom": float(screen_size.y - safe.position.y - safe.size.y) * sy,
	}


## 把全屏根控件收进安全区；桌面端不处理。
func apply_safe_area(control: Control) -> void:
	if control == null or not is_mobile():
		return
	var viewport_size := control.get_viewport_rect().size
	var insets := safe_insets(viewport_size)
	control.offset_left = float(insets.left)
	control.offset_top = float(insets.top)
	control.offset_right = -float(insets.right)
	control.offset_bottom = -float(insets.bottom)


func mobile_ui_scale() -> float:
	return 1.0


func _has_flag(flag: String) -> bool:
	return flag in OS.get_cmdline_args() or flag in OS.get_cmdline_user_args()
