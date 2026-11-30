extends Node
## 平台适配：移动端识别、安全区、触摸输入开关。
## 桌面端默认不改变原有键鼠流程；Android/iOS 或 --mobile 启动时启用触摸 UI。

## 测试/桌面调试用：强制按手机端运行。
var force_mobile: bool = false


func is_mobile() -> bool:
	if force_mobile:
		return true
	if OS.has_feature("mobile"):
		return true
	if DisplayServer.get_name() in ["android", "ios"]:
		return true
	return "--mobile" in OS.get_cmdline_args() or "--mobile" in OS.get_cmdline_user_args()


func is_touchscreen() -> bool:
	if is_mobile():
		return true
	return DisplayServer.is_touchscreen_available()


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
	return 1.15 if is_mobile() else 1.0
