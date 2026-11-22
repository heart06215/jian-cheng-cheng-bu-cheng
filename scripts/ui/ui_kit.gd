class_name UIKit
extends RefCounted
## 统一 UI 工具：中文字体、深色主题、常用控件构造。
## 所有界面用代码构建，减少手写 .tscn 的格式风险。

const COL_BG := Color("120f0b")
const COL_PANEL := Color(0.075, 0.065, 0.052, 0.96)
const COL_PANEL_LIGHT := Color(0.13, 0.11, 0.085, 0.97)
const COL_TEXT := Color(0.93, 0.89, 0.80)
const COL_MUTED := Color(0.70, 0.64, 0.53)
const COL_GOLD := Color(0.85, 0.68, 0.35)
const COL_BRONZE := Color(0.55, 0.42, 0.24)
const COL_RED := Color(0.73, 0.22, 0.17)
const COL_GREEN := Color(0.45, 0.62, 0.40)
const COL_BLUE := Color(0.48, 0.60, 0.68)
const COL_PAPER := Color(0.88, 0.83, 0.70)
const COL_INK := Color(0.17, 0.13, 0.09)

static var _font: Font
static var _title_font: Font
static var _theme: Theme


static func font() -> Font:
	if _font == null:
		var sf := SystemFont.new()
		sf.font_names = PackedStringArray([
			"Microsoft YaHei UI", "Microsoft YaHei", "SimSun",
			"Songti SC", "Noto Serif CJK SC", "Arial",
		])
		_font = sf
	return _font


static func title_font() -> Font:
	if _title_font == null:
		var sf := SystemFont.new()
		sf.font_names = PackedStringArray([
			"STKaiti", "KaiTi", "Kaiti SC", "SimSun", "Songti SC",
			"Microsoft YaHei UI", "Microsoft YaHei",
		])
		_title_font = sf
	return _title_font


static func title(text: String, size: int = 44, color: Color = COL_GOLD) -> Label:
	var l := label(text, size, color)
	l.add_theme_font_override("font", title_font())
	return l


static func theme() -> Theme:
	if _theme == null:
		var t := Theme.new()
		t.default_font = font()
		t.default_font_size = 17

		var panel_style := StyleBoxFlat.new()
		panel_style.bg_color = COL_PANEL
		panel_style.set_corner_radius_all(3)
		panel_style.set_border_width_all(1)
		panel_style.border_color = Color(0.55, 0.42, 0.24, 0.85)
		panel_style.content_margin_left = 14
		panel_style.content_margin_right = 14
		panel_style.content_margin_top = 12
		panel_style.content_margin_bottom = 12
		t.set_stylebox("panel", "PanelContainer", panel_style)

		var btn_normal := StyleBoxFlat.new()
		btn_normal.bg_color = Color(0.16, 0.13, 0.09)
		btn_normal.set_corner_radius_all(3)
		btn_normal.set_border_width_all(1)
		btn_normal.border_color = Color(0.50, 0.38, 0.22)
		btn_normal.content_margin_left = 14
		btn_normal.content_margin_right = 14
		btn_normal.content_margin_top = 7
		btn_normal.content_margin_bottom = 7
		t.set_stylebox("normal", "Button", btn_normal)

		var btn_hover: StyleBoxFlat = btn_normal.duplicate()
		btn_hover.bg_color = Color(0.28, 0.19, 0.12)
		btn_hover.border_color = Color(0.88, 0.70, 0.34, 0.95)
		t.set_stylebox("hover", "Button", btn_hover)

		var btn_pressed: StyleBoxFlat = btn_normal.duplicate()
		btn_pressed.bg_color = Color(0.10, 0.08, 0.06)
		t.set_stylebox("pressed", "Button", btn_pressed)

		var btn_disabled: StyleBoxFlat = btn_normal.duplicate()
		btn_disabled.bg_color = Color(0.09, 0.10, 0.12)
		btn_disabled.border_color = Color(0.18, 0.20, 0.24)
		t.set_stylebox("disabled", "Button", btn_disabled)

		t.set_color("font_color", "Button", COL_TEXT)
		t.set_color("font_hover_color", "Button", COL_GOLD)
		t.set_color("font_pressed_color", "Button", COL_GOLD)
		t.set_color("font_disabled_color", "Button", Color(0.40, 0.43, 0.47))

		var bar_bg := StyleBoxFlat.new()
		bar_bg.bg_color = Color(0.10, 0.08, 0.06)
		bar_bg.set_corner_radius_all(3)
		t.set_stylebox("background", "ProgressBar", bar_bg)
		var bar_fill := StyleBoxFlat.new()
		bar_fill.bg_color = COL_GOLD
		bar_fill.set_corner_radius_all(3)
		t.set_stylebox("fill", "ProgressBar", bar_fill)

		t.set_color("font_color", "Label", COL_TEXT)
		_theme = t
	return _theme


static func apply(root: Control) -> void:
	root.theme = theme()


static func full_rect(control: Control) -> void:
	control.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


static func background(parent: Control, color: Color = COL_BG) -> ColorRect:
	var bg := ColorRect.new()
	bg.color = color
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(bg)
	full_rect(bg)
	return bg


static func margin(all: int = 20) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_left", all)
	m.add_theme_constant_override("margin_right", all)
	m.add_theme_constant_override("margin_top", all)
	m.add_theme_constant_override("margin_bottom", all)
	return m


static func vbox(separation: int = 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", separation)
	return v


static func hbox(separation: int = 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", separation)
	return h


static func label(text: String, size: int = 17, color: Color = COL_TEXT) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l


static func rich(text: String, size: int = 17, color: Color = COL_TEXT) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.text = text
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_color_override("default_color", color)
	return r


static func button(text: String, on_pressed: Callable = Callable(), min_width: float = 0.0) -> Button:
	var b := Button.new()
	b.text = text
	if min_width > 0.0:
		b.custom_minimum_size = Vector2(min_width, 0)
	if on_pressed.is_valid():
		b.pressed.connect(on_pressed)
	b.pressed.connect(func() -> void: AudioManager.play_sfx("ui_click", -20.0))
	return b


static func paper_panel(border_color: Color = COL_RED) -> PanelContainer:
	var p := PanelContainer.new()
	var style := StyleBoxFlat.new()
	style.bg_color = COL_PAPER
	style.set_corner_radius_all(2)
	style.set_border_width_all(2)
	style.border_color = border_color
	style.content_margin_left = 14
	style.content_margin_right = 14
	style.content_margin_top = 12
	style.content_margin_bottom = 12
	p.add_theme_stylebox_override("panel", style)
	return p


static func rarity_color(rarity: String) -> Color:
	match rarity:
		"epic":
			return COL_RED
		"rare":
			return Color(0.30, 0.45, 0.55)
		_:
			return Color(0.45, 0.38, 0.26)


static func seal(text: String, size: int = 46) -> Control:
	var holder := Control.new()
	holder.custom_minimum_size = Vector2(size, size)
	var bg := ColorRect.new()
	bg.color = Color(0.63, 0.14, 0.11, 0.92)
	bg.size = Vector2(size, size)
	holder.add_child(bg)
	var label := label(text, int(size * 0.42), Color(0.96, 0.90, 0.78))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.size = Vector2(size, size)
	holder.add_child(label)
	return holder


static func frame(parent: Control, inset: int = 18) -> void:
	var color := Color(0.55, 0.42, 0.24, 0.55)
	var length := 48.0
	var thickness := 2.0
	_frame_line(parent, Control.PRESET_TOP_LEFT, inset, inset, inset + length, inset + thickness, color)
	_frame_line(parent, Control.PRESET_TOP_LEFT, inset, inset, inset + thickness, inset + length, color)
	_frame_line(parent, Control.PRESET_TOP_RIGHT, -inset - length, inset, -inset, inset + thickness, color)
	_frame_line(parent, Control.PRESET_TOP_RIGHT, -inset - thickness, inset, -inset, inset + length, color)
	_frame_line(parent, Control.PRESET_BOTTOM_LEFT, inset, -inset - thickness, inset + length, -inset, color)
	_frame_line(parent, Control.PRESET_BOTTOM_LEFT, inset, -inset - length, inset + thickness, -inset, color)
	_frame_line(parent, Control.PRESET_BOTTOM_RIGHT, -inset - length, -inset - thickness, -inset, -inset, color)
	_frame_line(parent, Control.PRESET_BOTTOM_RIGHT, -inset - thickness, -inset - length, -inset, -inset, color)


static func _frame_line(parent: Control, preset: int, left: float, top: float, right: float, bottom: float, color: Color) -> void:
	var rect := ColorRect.new()
	rect.color = color
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(rect)
	rect.set_anchors_preset(preset)
	rect.offset_left = left
	rect.offset_top = top
	rect.offset_right = right
	rect.offset_bottom = bottom


static func rarity_name(rarity: String) -> String:
	match rarity:
		"epic":
			return "史诗"
		"rare":
			return "稀有"
		_:
			return "寻常"


static func panel(color: Color = COL_PANEL) -> PanelContainer:
	var p := PanelContainer.new()
	var style: StyleBoxFlat = theme().get_stylebox("panel", "PanelContainer").duplicate()
	style.bg_color = color
	p.add_theme_stylebox_override("panel", style)
	return p


static func bar(fill_color: Color, height: float = 18.0, width: float = 0.0) -> ProgressBar:
	var b := ProgressBar.new()
	b.show_percentage = false
	b.custom_minimum_size = Vector2(width, height)
	b.max_value = 100.0
	b.value = 100.0
	var fill := StyleBoxFlat.new()
	fill.bg_color = fill_color
	fill.set_corner_radius_all(3)
	b.add_theme_stylebox_override("fill", fill)
	return b


static func spacer(height: float = 8.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, height)
	return c


static func hsep() -> HSeparator:
	return HSeparator.new()


static func format_resources(stock: Dictionary, reserves: Dictionary) -> String:
	return "食物 %d（余 %d）   建材 %d（余 %d）   黄金 %d（余 %d）" % [
		int(floor(float(stock.get("food", 0.0)))),
		int(floor(float(reserves.get("food", 0.0)))),
		int(floor(float(stock.get("materials", 0.0)))),
		int(floor(float(reserves.get("materials", 0.0)))),
		int(floor(float(stock.get("gold", 0.0)))),
		int(floor(float(reserves.get("gold", 0.0)))),
	]


static func cost_text(cost: Dictionary) -> String:
	var parts: Array[String] = []
	for key: String in ["food", "materials", "gold"]:
		if cost.has(key):
			parts.append("%s %d" % [Economy.RES_NAMES.get(key, key), int(cost[key])])
	return "、".join(parts) if parts.size() > 0 else "免费"
