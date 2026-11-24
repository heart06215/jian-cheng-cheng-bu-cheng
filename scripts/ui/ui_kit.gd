class_name UIKit
extends RefCounted
## 统一 UI 工具：中文字体、深色主题、常用控件构造。
## 所有界面用代码构建，减少手写 .tscn 的格式风险。
## 视觉方向（2026-11-23 重设计，参考《帝国时代 4》现代简洁的 UI 气质，不使用其任何素材）：
## 深海军蓝扁平面板 + 细冷色描边 + 克制的金色强调；标题用宋体衬线并加字距；
## 主行动按钮是“王旗蓝”；金色只给标题、选中态、关键数字。纸面（vellum）只留给史料/纪事。
const COL_BG := Color(0.035, 0.050, 0.075)
const COL_PANEL := Color(0.055, 0.080, 0.120, 0.94)
const COL_PANEL_LIGHT := Color(0.085, 0.115, 0.165, 0.96)
const COL_TEXT := Color(0.93, 0.94, 0.95)
const COL_MUTED := Color(0.62, 0.68, 0.76)
const COL_GOLD := Color(0.90, 0.75, 0.45)
const COL_BRONZE := Color(0.55, 0.46, 0.30)
const COL_RED := Color(0.86, 0.30, 0.26)
const COL_GREEN := Color(0.46, 0.76, 0.44)
const COL_BLUE := Color(0.36, 0.62, 0.95)
const COL_PAPER := Color(0.90, 0.86, 0.77)
const COL_INK := Color(0.12, 0.11, 0.10)
const COL_CINNABAR := Color(0.70, 0.20, 0.16)
const COL_JADE := Color(0.40, 0.80, 0.68)
const COL_EMBER := Color(0.98, 0.62, 0.26)
const COL_LACQUER := Color(0.045, 0.065, 0.100, 0.97)
const COL_FAINT := Color(0.42, 0.48, 0.56)
## 新 token
const COL_LINE := Color(0.30, 0.40, 0.54, 0.90)
const COL_LINE_SOFT := Color(0.24, 0.32, 0.44, 0.60)
const COL_GOLD_BRIGHT := Color(1.0, 0.88, 0.60)
const COL_ROYAL := Color(0.16, 0.38, 0.70)
const COL_ROYAL_DEEP := Color(0.08, 0.20, 0.42)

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
			"Source Han Serif SC", "Noto Serif CJK SC", "Noto Serif SC",
			"STZhongsong", "STSong", "SimSun", "Songti SC",
			"Microsoft YaHei UI", "Microsoft YaHei",
		])
		var fv := FontVariation.new()
		fv.base_font = sf
		fv.spacing_glyph = 2
		fv.variation_embolden = 0.45
		_title_font = fv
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

		t.set_stylebox("panel", "PanelContainer", frame_style(COL_PANEL_LIGHT, COL_PANEL, COL_LINE, 14, 12, false))

		var btn_normal := frame_style(Color(0.13, 0.17, 0.23), Color(0.085, 0.115, 0.160), COL_LINE, 14, 7, false)
		btn_normal.top_line = Color(1, 1, 1, 0.06)
		t.set_stylebox("normal", "Button", btn_normal)
		var btn_hover := frame_style(Color(0.17, 0.23, 0.31), Color(0.11, 0.15, 0.21), COL_GOLD, 14, 7, false)
		btn_hover.top_line = Color(1, 1, 1, 0.10)
		t.set_stylebox("hover", "Button", btn_hover)
		var btn_pressed := frame_style(Color(0.06, 0.085, 0.12), Color(0.10, 0.135, 0.19), COL_GOLD, 14, 7, false)
		t.set_stylebox("pressed", "Button", btn_pressed)
		t.set_stylebox("hover_pressed", "Button", btn_pressed)
		t.set_stylebox("disabled", "Button", frame_style(Color(0.07, 0.085, 0.11), Color(0.06, 0.075, 0.10), Color(0.20, 0.25, 0.32, 0.8), 14, 7, false))
		t.set_stylebox("focus", "Button", style(Color(0, 0, 0, 0), Color(0.90, 0.75, 0.45, 0.55), 1, 1, 14, 7, false))
		t.set_color("font_color", "Button", COL_TEXT)
		t.set_color("font_hover_color", "Button", COL_GOLD_BRIGHT)
		t.set_color("font_pressed_color", "Button", COL_GOLD)
		t.set_color("font_hover_pressed_color", "Button", COL_GOLD)
		t.set_color("font_focus_color", "Button", COL_TEXT)
		t.set_color("font_disabled_color", "Button", Color(0.40, 0.45, 0.52))

		t.set_stylebox("background", "ProgressBar", style(Color(0.03, 0.045, 0.07, 0.92), Color(0.22, 0.30, 0.42, 0.9), 1, 1, 0, 0))
		t.set_stylebox("fill", "ProgressBar", style(COL_GOLD, Color(0, 0, 0, 0), 0, 1, 0, 0))

		t.set_stylebox("normal", "LineEdit", style(Color(0.03, 0.045, 0.07, 0.9), COL_LINE, 1, 1, 10, 6))
		t.set_stylebox("focus", "LineEdit", style(Color(0, 0, 0, 0), COL_GOLD, 1, 1, 10, 6, false))
		t.set_color("font_color", "LineEdit", COL_TEXT)
		t.set_color("font_placeholder_color", "LineEdit", Color(0.45, 0.51, 0.59))

		t.set_stylebox("slider", "HSlider", style(Color(0.03, 0.045, 0.07, 0.95), Color(0.22, 0.30, 0.42, 0.9), 1, 1, 0, 3))
		t.set_stylebox("grabber_area", "HSlider", style(COL_ROYAL, Color(0, 0, 0, 0), 0, 1, 0, 3))
		t.set_stylebox("grabber_area_highlight", "HSlider", style(COL_BLUE, Color(0, 0, 0, 0), 0, 1, 0, 3))

		t.set_stylebox("normal", "OptionButton", frame_style(Color(0.13, 0.17, 0.23), Color(0.085, 0.115, 0.160), COL_LINE, 12, 6, false))
		t.set_stylebox("hover", "OptionButton", frame_style(Color(0.17, 0.23, 0.31), Color(0.11, 0.15, 0.21), COL_GOLD, 12, 6, false))
		t.set_stylebox("pressed", "OptionButton", frame_style(Color(0.06, 0.085, 0.12), Color(0.10, 0.135, 0.19), COL_GOLD, 12, 6, false))
		t.set_stylebox("focus", "OptionButton", style(Color(0, 0, 0, 0), Color(0.90, 0.75, 0.45, 0.55), 1, 1, 12, 6, false))
		t.set_color("font_color", "OptionButton", COL_TEXT)
		t.set_color("font_hover_color", "OptionButton", COL_GOLD_BRIGHT)
		t.set_stylebox("panel", "PopupMenu", style(Color(0.05, 0.07, 0.105, 0.98), COL_LINE, 1, 1, 6, 6))
		t.set_stylebox("hover", "PopupMenu", style(Color(0.36, 0.62, 0.95, 0.20), Color(0, 0, 0, 0), 0, 1, 8, 4))
		t.set_color("font_color", "PopupMenu", COL_TEXT)
		t.set_color("font_hover_color", "PopupMenu", COL_GOLD_BRIGHT)

		var empty := StyleBoxEmpty.new()
		var check_hover := style(Color(0.36, 0.62, 0.95, 0.08), Color(0, 0, 0, 0), 0, 1, 4, 4)
		t.set_stylebox("normal", "CheckButton", empty)
		t.set_stylebox("hover", "CheckButton", check_hover)
		t.set_stylebox("pressed", "CheckButton", empty)
		t.set_stylebox("hover_pressed", "CheckButton", check_hover)
		t.set_stylebox("focus", "CheckButton", empty)
		t.set_color("font_color", "CheckButton", COL_TEXT)
		t.set_color("font_hover_color", "CheckButton", COL_GOLD_BRIGHT)
		t.set_color("font_pressed_color", "CheckButton", COL_TEXT)
		t.set_color("font_hover_pressed_color", "CheckButton", COL_GOLD_BRIGHT)

		t.set_stylebox("scroll", "VScrollBar", style(Color(0.03, 0.045, 0.07, 0.6), Color(0, 0, 0, 0), 0, 1, 4, 0))
		t.set_stylebox("grabber", "VScrollBar", style(Color(0.30, 0.40, 0.54, 0.80), Color(0, 0, 0, 0), 0, 1, 0, 0))
		t.set_stylebox("grabber_highlight", "VScrollBar", style(Color(0.36, 0.62, 0.95, 0.90), Color(0, 0, 0, 0), 0, 1, 0, 0))
		t.set_stylebox("grabber_pressed", "VScrollBar", style(COL_GOLD, Color(0, 0, 0, 0), 0, 1, 0, 0))

		t.set_stylebox("panel", "TooltipPanel", frame_style(Color(0.07, 0.10, 0.15, 0.98), Color(0.045, 0.065, 0.10, 0.98), COL_GOLD, 10, 6, false))
		t.set_color("font_color", "TooltipLabel", COL_TEXT)

		t.set_color("font_color", "Label", COL_TEXT)
		_theme = t
	return _theme


## 面板样式（自绘 StyleBox）：竖向渐变底 + 1px 描边 + 顶部高光线 + 可选内描边 / 角标 / 顶色条 / 外发光。
static func frame_style(top: Color, bottom: Color, border: Color = COL_LINE, pad_x: int = 14, pad_y: int = 10, corners: bool = true) -> AoeFrame:
	var f := AoeFrame.new()
	f.bg_a = top
	f.bg_b = bottom
	f.border = border
	f.corners = corners
	f.corner_color = COL_GOLD
	f.content_margin_left = pad_x
	f.content_margin_right = pad_x
	f.content_margin_top = pad_y
	f.content_margin_bottom = pad_y
	return f


static func frame_panel(top: Color = COL_PANEL_LIGHT, bottom: Color = COL_PANEL, border: Color = COL_LINE, pad_x: int = 14, pad_y: int = 10, corners: bool = false) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", frame_style(top, bottom, border, pad_x, pad_y, corners))
	return p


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


## 主行动按钮：王旗蓝渐变 + 金色描边 + 角标。每个页面只放一个，告诉玩家“下一步点这里”。
static func primary_button(text: String, on_pressed: Callable = Callable(), min_width: float = 0.0, font_size: int = 20) -> Button:
	var b := button(text, on_pressed, min_width)
	var normal := frame_style(COL_ROYAL, COL_ROYAL_DEEP, Color(0.90, 0.75, 0.45, 0.95), 22, 10, true)
	normal.top_line = Color(1, 1, 1, 0.22)
	normal.inner = Color(0.60, 0.78, 1.0, 0.22)
	var hover := frame_style(Color(0.22, 0.48, 0.84), Color(0.11, 0.27, 0.54), COL_GOLD_BRIGHT, 22, 10, true)
	hover.top_line = Color(1, 1, 1, 0.30)
	hover.inner = Color(0.70, 0.85, 1.0, 0.30)
	hover.glow = Color(0.36, 0.62, 0.95, 0.35)
	var pressed := frame_style(COL_ROYAL_DEEP, COL_ROYAL, COL_GOLD, 22, 10, true)
	var disabled := frame_style(Color(0.09, 0.11, 0.14), Color(0.07, 0.085, 0.11), Color(0.25, 0.30, 0.38, 0.8), 22, 10, false)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("focus", style(Color(0, 0, 0, 0), Color(1.0, 0.88, 0.60, 0.7), 1, 1, 22, 10, false))
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_color_override("font_color", Color(0.98, 0.98, 1.0))
	b.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	b.add_theme_color_override("font_pressed_color", COL_GOLD_BRIGHT)
	b.add_theme_color_override("font_focus_color", Color(0.98, 0.98, 1.0))
	b.add_theme_color_override("font_disabled_color", Color(0.45, 0.50, 0.57))
	b.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.12, 0.8))
	b.add_theme_constant_override("outline_size", 3)
	b.add_theme_font_override("font", title_font())
	b.add_theme_font_size_override("font_size", font_size)
	press_feedback(b)
	return b


## 按下回弹：按下缩到 96%，松开弹回。只改 scale，不影响容器布局。
static func press_feedback(b: Control) -> void:
	b.resized.connect(func() -> void: b.pivot_offset = b.size * 0.5)
	if b is BaseButton:
		(b as BaseButton).button_down.connect(func() -> void: b.scale = Vector2(0.96, 0.96))
		(b as BaseButton).button_up.connect(func() -> void:
			if not is_instance_valid(b) or not b.is_inside_tree():
				return
			var tw := b.create_tween()
			tw.tween_property(b, "scale", Vector2(1.03, 1.03), 0.06)
			tw.tween_property(b, "scale", Vector2.ONE, 0.10)
		)


## 次级菜单项：无底色；悬停时出现自左向右渐隐的蓝色光带 + 左侧金色标记（帝国时代式菜单项）。
static func ghost_button(text: String, on_pressed: Callable = Callable(), min_width: float = 0.0, font_size: int = 19) -> Button:
	var b := button(text, on_pressed, min_width)
	var normal := StyleBoxEmpty.new()
	normal.content_margin_left = 18
	normal.content_margin_right = 18
	normal.content_margin_top = 7
	normal.content_margin_bottom = 7
	var hover := frame_style(Color(0.36, 0.62, 0.95, 0.26), Color(0.36, 0.62, 0.95, 0.0), Color(0, 0, 0, 0), 18, 7, false)
	hover.horizontal = true
	hover.top_line = Color(0, 0, 0, 0)
	hover.left_bar = COL_GOLD
	var pressed: AoeFrame = hover.duplicate()
	pressed.bg_a = Color(0.36, 0.62, 0.95, 0.38)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("disabled", normal)
	b.add_theme_color_override("font_color", Color(0.80, 0.85, 0.91))
	b.add_theme_color_override("font_hover_color", COL_GOLD_BRIGHT)
	b.add_theme_color_override("font_focus_color", COL_GOLD_BRIGHT)
	b.add_theme_color_override("font_pressed_color", COL_GOLD)
	b.add_theme_font_size_override("font_size", font_size)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	return b


static func style(bg: Color, border: Color = Color(0, 0, 0, 0), border_width: int = 0, radius: int = 1, pad_x: int = 14, pad_y: int = 10, draw_center: bool = true) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.draw_center = draw_center
	s.border_color = border
	s.set_border_width_all(border_width)
	# 统一为硬朗的直角/小圆角：调用方传入的大圆角一律收敛到 2px。
	s.set_corner_radius_all(mini(radius, 2))
	s.content_margin_left = pad_x
	s.content_margin_right = pad_x
	s.content_margin_top = pad_y
	s.content_margin_bottom = pad_y
	return s


static func styled_panel(bg: Color, border: Color = Color(0, 0, 0, 0), border_width: int = 0, radius: int = 3, pad_x: int = 14, pad_y: int = 10) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", style(bg, border, border_width, radius, pad_x, pad_y))
	return p


## 小标签/徽记：用于“教程关”“史实事件”等短信息，代替整句红字。
static func chip(text: String, color: Color = COL_GOLD, size: int = 14) -> PanelContainer:
	var p := styled_panel(Color(color.r, color.g, color.b, 0.13), Color(color.r, color.g, color.b, 0.55), 1, 10, 10, 2)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_child(label(text, size, color.lightened(0.18)))
	return p


## 键帽：E / Shift / Tab 等按键提示。
static func key_cap(key: String, size: int = 13) -> PanelContainer:
	var p := styled_panel(Color(0.20, 0.16, 0.11, 0.95), Color(0.72, 0.57, 0.32, 0.9), 1, 3, 6, 1)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := label(key, size, COL_GOLD)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(l)
	return p


## 大数字 + 小说明，用于结算、章节卡。
static func stat_block(value: String, caption: String, value_color: Color = COL_TEXT, value_size: int = 28) -> VBoxContainer:
	var box := vbox(0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var v := label(value, value_size, value_color)
	box.add_child(v)
	box.add_child(label(caption, 13, COL_MUTED))
	box.set_meta("value_label", v)
	return box


## 装饰分隔线（中间或左侧一枚菱形）。
static func ornament(width: float = 320.0, color: Color = Color(0.62, 0.48, 0.27, 0.85), left_diamond: bool = false) -> Control:
	var o := Ornament.new()
	o.color = color
	o.left_diamond = left_diamond
	o.custom_minimum_size = Vector2(width, 12)
	o.mouse_filter = Control.MOUSE_FILTER_IGNORE
	o.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	return o


## 进入动画：淡入。QA 截图模式下跳过，保证截图稳定。
static func pop_in(node: CanvasItem, delay: float = 0.0, duration: float = 0.38) -> void:
	if node == null or Meta.qa_mode:
		return
	node.modulate.a = 0.0
	var tw := node.create_tween()
	if delay > 0.0:
		tw.tween_interval(delay)
	tw.tween_property(node, "modulate:a", 1.0, duration).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)


## 史料 / 纪事专用的“羊皮纸”面板：浅色纸面 + 深色描边 + 内线 + 金角标。其他内容不要用纸面。
static func paper_panel(border_color: Color = COL_BRONZE) -> PanelContainer:
	var p := PanelContainer.new()
	var f := frame_style(Color(0.93, 0.89, 0.80), Color(0.85, 0.80, 0.69), Color(0.30, 0.26, 0.20, 0.95), 18, 14, true)
	f.inner = Color(border_color.r, border_color.g, border_color.b, 0.55)
	f.top_line = Color(1, 1, 1, 0.25)
	f.corner_color = Color(0.62, 0.48, 0.24)
	p.add_theme_stylebox_override("panel", f)
	return p


static func rarity_color(rarity: String) -> Color:
	match rarity:
		"epic":
			return COL_RED
		"rare":
			return Color(0.30, 0.45, 0.55)
		_:
			return Color(0.45, 0.38, 0.26)


## 徽记（原“印章”）：盾形纹章，王旗蓝底 + 金边 + 衬线字。保留旧接口名。
static func seal(text: String, size: int = 46) -> Control:
	var c := Crest.new()
	c.text = text
	c.custom_minimum_size = Vector2(size, size * 1.15)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func frame(parent: Control, inset: int = 18) -> void:
	var color := Color(0.90, 0.75, 0.45, 0.45)
	var length := 36.0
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
	return frame_panel(Color(color.r + 0.03, color.g + 0.035, color.b + 0.045, color.a), color, COL_LINE, 14, 12, false)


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
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func hspacer() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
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


## 资源字形与颜色：在 HUD 上用单字徽记代替长句。
static func res_glyph(key: String) -> String:
	match key:
		"food":
			return "粮"
		"materials":
			return "材"
		"gold":
			return "金"
		_:
			return key


static func res_color(key: String) -> Color:
	match key:
		"food":
			return Color(0.80, 0.86, 0.52)
		"materials":
			return Color(0.82, 0.62, 0.42)
		"gold":
			return Color(0.98, 0.80, 0.38)
		_:
			return COL_TEXT


## 资源徽记：[粮] 1205，返回容器；数值 Label 存在 meta "value_label"。
static func res_badge(key: String, value_size: int = 18) -> HBoxContainer:
	var row := hbox(6)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var c := res_color(key)
	var glyph := styled_panel(Color(c.r, c.g, c.b, 0.16), Color(c.r, c.g, c.b, 0.7), 1, 3, 5, 0)
	glyph.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	glyph.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var g := title(res_glyph(key), 15, c)
	glyph.add_child(g)
	row.add_child(glyph)
	var v := label("0", value_size, COL_TEXT)
	row.add_child(v)
	row.set_meta("value_label", v)
	return row

# ---------------------------------------------------------------- 弹层与卡片（统一样式）

## 统一弹层外壳：暗幕 + 居中面板（金色顶线 + 角标 + 外阴影）+ 衬线标题。返回内容容器（VBox）。
## host 为全屏 Control（通常就是弹层自身）；close_cb 有效时右上角出现 ✕，并支持 Esc。
static func modal_frame(host: Control, title_text: String, subtitle: String = "", width: float = 720.0, close_cb: Callable = Callable(), accent: Color = COL_GOLD) -> VBoxContainer:
	host.mouse_filter = Control.MOUSE_FILTER_STOP
	var dim := ColorRect.new()
	dim.color = Color(0.01, 0.02, 0.04, 0.80)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	host.add_child(dim)
	full_rect(dim)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(center)
	full_rect(center)
	var panel_style := frame_style(Color(0.075, 0.105, 0.155, 0.98), Color(0.040, 0.058, 0.090, 0.98), COL_LINE, 30, 24, true)
	panel_style.top_accent = accent
	panel_style.top_accent_h = 2.0
	panel_style.inner = Color(1, 1, 1, 0.04)
	panel_style.glow = Color(0, 0, 0, 0.45)
	var panel_node := PanelContainer.new()
	panel_node.add_theme_stylebox_override("panel", panel_style)
	panel_node.custom_minimum_size = Vector2(width, 0)
	center.add_child(panel_node)
	var outer := vbox(10)
	panel_node.add_child(outer)
	var head := hbox(12)
	outer.add_child(head)
	var head_text := vbox(2)
	head.add_child(head_text)
	head_text.add_child(title(title_text, 32, accent))
	if subtitle != "":
		var sub := label(subtitle, 14, COL_MUTED)
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub.custom_minimum_size = Vector2(width - 140.0, 0)
		head_text.add_child(sub)
	head.add_child(hspacer())
	if close_cb.is_valid():
		var close := ghost_button("✕", close_cb, 0, 20)
		close.alignment = HORIZONTAL_ALIGNMENT_CENTER
		close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		close.tooltip_text = "关闭（Esc）"
		head.add_child(close)
		var esc := EscCatcher.new()
		esc.callback = close_cb
		host.add_child(esc)
	outer.add_child(ornament(width - 60.0, Color(accent.r, accent.g, accent.b, 0.55), true))
	var content := vbox(12)
	outer.add_child(content)
	pop_in(panel_node, 0.0, 0.25)
	return content


## 小节标题：用于设置、战况等长面板的分组。
static func section(text: String, color: Color = COL_GOLD) -> HBoxContainer:
	var row := hbox(10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bar_rect := ColorRect.new()
	bar_rect.color = color
	bar_rect.custom_minimum_size = Vector2(3, 18)
	bar_rect.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(bar_rect)
	row.add_child(label(text, 16, color))
	return row


## 稀有度卡框颜色（深色底上用的版本，比纸面版更亮）。
static func rarity_glow(rarity: String) -> Color:
	match rarity:
		"epic":
			return Color(0.95, 0.38, 0.28)
		"rare":
			return Color(0.48, 0.70, 0.88)
		_:
			return Color(0.74, 0.62, 0.42)


## 统一的强化 / 议事卡：战中三选一、战前整军议事共用。
## 深色卡面 + 稀有度顶色条 + 圆形徽章 + 衬线卡名；on_pick 无参数；meta "pick_button" 为选择按钮。
static func upgrade_card(card: Dictionary, on_pick: Callable, index: int = 0) -> PanelContainer:
	var rarity := String(card.get("rarity", "common"))
	var rc := rarity_glow(rarity)
	var normal := frame_style(Color(0.085, 0.115, 0.165, 0.98), Color(0.045, 0.065, 0.10, 0.98), COL_LINE, 20, 18, false)
	normal.top_accent = rc
	normal.top_accent_h = 4.0
	var hover := frame_style(Color(0.11, 0.15, 0.21, 0.99), Color(0.06, 0.085, 0.13, 0.99), rc, 20, 18, true)
	hover.top_accent = rc
	hover.top_accent_h = 4.0
	hover.corner_color = rc
	hover.glow = Color(rc.r, rc.g, rc.b, 0.28)
	var panel_node := PanelContainer.new()
	panel_node.add_theme_stylebox_override("panel", normal)
	panel_node.custom_minimum_size = Vector2(290, 330)
	panel_node.mouse_filter = Control.MOUSE_FILTER_PASS
	panel_node.mouse_entered.connect(func() -> void: panel_node.add_theme_stylebox_override("panel", hover))
	panel_node.mouse_exited.connect(func() -> void: panel_node.add_theme_stylebox_override("panel", normal))
	var box := vbox(10)
	panel_node.add_child(box)
	var top := hbox(6)
	box.add_child(top)
	top.add_child(chip(String(card.get("category", "战法")), Color(0.70, 0.76, 0.84), 12))
	top.add_child(hspacer())
	top.add_child(chip(rarity_name(rarity), rc, 12))
	box.add_child(spacer(4))
	var emblem := CardEmblem.new()
	emblem.color = rc
	emblem.glyph = String(card.get("name", "?")).substr(0, 1)
	emblem.custom_minimum_size = Vector2(0, 80)
	emblem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(emblem)
	var name_label := title(String(card.get("name", "")), 26, COL_TEXT)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_ARBITRARY
	box.add_child(name_label)
	var orn := ornament(200.0, Color(rc.r, rc.g, rc.b, 0.55))
	orn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(orn)
	var desc := label(String(card.get("desc", "")), 15, Color(0.80, 0.85, 0.91))
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.custom_minimum_size = Vector2(250, 64)
	box.add_child(desc)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(fill)
	var hotkey := "%d" % (index + 1)
	var pick := primary_button("择 之", on_pick, 0, 19)
	pick.custom_minimum_size = Vector2(0, 46)
	pick.focus_mode = Control.FOCUS_ALL
	pick.tooltip_text = "快捷键 " + hotkey
	pick.mouse_entered.connect(func() -> void: panel_node.add_theme_stylebox_override("panel", hover))
	box.add_child(pick)
	var key_hint := label("按 %s 选择" % hotkey, 12, COL_FAINT)
	key_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(key_hint)
	panel_node.set_meta("pick_button", pick)
	pop_in(panel_node, 0.06 + index * 0.08, 0.3)
	return panel_node


## 数字键 1/2/3 选卡。挂在三选一容器里即可。
static func attach_number_keys(host: Node, buttons: Array) -> void:
	var k := NumberKeys.new()
	k.buttons = buttons
	host.add_child(k)


class EscCatcher extends Node:
	var callback: Callable

	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventKey:
			var key := event as InputEventKey
			if key.pressed and not key.echo and key.keycode == KEY_ESCAPE and callback.is_valid():
				get_viewport().set_input_as_handled()
				callback.call()


class NumberKeys extends Node:
	var buttons: Array = []

	func _unhandled_input(event: InputEvent) -> void:
		if not (event is InputEventKey):
			return
		var key := event as InputEventKey
		if not key.pressed or key.echo:
			return
		var index := -1
		if key.keycode >= KEY_1 and key.keycode <= KEY_9:
			index = key.keycode - KEY_1
		elif key.keycode >= KEY_KP_1 and key.keycode <= KEY_KP_9:
			index = key.keycode - KEY_KP_1
		if index < 0 or index >= buttons.size():
			return
		var b: Variant = buttons[index]
		if b is Button and is_instance_valid(b) and (b as Button).is_visible_in_tree() and not (b as Button).disabled:
			get_viewport().set_input_as_handled()
			(b as Button).pressed.emit()


## 卡面徽章：双圈金属环 + 衬线首字（UI 图形，不受体素规则约束）。
class CardEmblem extends Control:
	var color: Color = Color(0.74, 0.62, 0.42)
	var glyph: String = ""

	func _draw() -> void:
		var c := Vector2(size.x * 0.5, size.y * 0.5)
		var r := minf(size.y * 0.47, 38.0)
		draw_circle(c, r, Color(0.03, 0.045, 0.07, 0.95))
		draw_circle(c, r - 4.0, Color(color.r, color.g, color.b, 0.16))
		draw_arc(c, r, 0.0, TAU, 48, Color(color.r, color.g, color.b, 0.95), 2.0, true)
		draw_arc(c, r - 6.0, 0.0, TAU, 48, Color(color.r, color.g, color.b, 0.40), 1.0, true)
		for k in 4:
			var ang := k * PI * 0.5 - PI * 0.5
			var p := c + Vector2(cos(ang), sin(ang)) * r
			draw_colored_polygon(PackedVector2Array([p + Vector2(0, -4), p + Vector2(4, 0), p + Vector2(0, 4), p + Vector2(-4, 0)]), color)
		var f := UIKit.title_font()
		var fs := 32
		var tw := f.get_string_size(glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, c + Vector2(-tw * 0.5, fs * 0.36), glyph, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.95, 0.85))


class Ornament extends Control:
	var color: Color = Color(0.90, 0.75, 0.45, 0.8)
	var left_diamond: bool = false

	func _draw() -> void:
		var w := size.x
		var cy := size.y * 0.5
		var mid := 8.0 if left_diamond else w * 0.5
		var lc := Color(0.36, 0.46, 0.60, 0.75)
		var lc0 := Color(lc.r, lc.g, lc.b, 0.0)
		if not left_diamond:
			draw_polyline_colors(PackedVector2Array([Vector2(0, cy), Vector2(mid - 12, cy)]), PackedColorArray([lc0, lc]), 1.0)
		draw_polyline_colors(PackedVector2Array([Vector2(mid + 12, cy), Vector2(w, cy)]), PackedColorArray([lc, lc0]), 1.0)
		draw_colored_polygon(PackedVector2Array([
			Vector2(mid, cy - 5), Vector2(mid + 5, cy), Vector2(mid, cy + 5), Vector2(mid - 5, cy),
		]), color)
		draw_line(Vector2(mid - 10, cy), Vector2(mid - 7, cy), color, 1.0)
		draw_line(Vector2(mid + 7, cy), Vector2(mid + 10, cy), color, 1.0)


## 盾形纹章（替代原“朱砂印”）。
class Crest extends Control:
	var text: String = ""

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var pts := PackedVector2Array([
			Vector2(0, 0), Vector2(w, 0), Vector2(w, h * 0.62), Vector2(w * 0.5, h), Vector2(0, h * 0.62),
		])
		draw_colored_polygon(pts, UIKit.COL_ROYAL_DEEP)
		var inner_pts := PackedVector2Array([
			Vector2(3, 3), Vector2(w - 3, 3), Vector2(w - 3, h * 0.60), Vector2(w * 0.5, h - 4), Vector2(3, h * 0.60),
		])
		draw_colored_polygon(inner_pts, UIKit.COL_ROYAL)
		var outline := pts.duplicate()
		outline.append(pts[0])
		draw_polyline(outline, UIKit.COL_GOLD, 2.0, true)
		draw_line(Vector2(0, 0), Vector2(w, 0), UIKit.COL_GOLD_BRIGHT, 3.0)
		var f := UIKit.title_font()
		var chars := text.length()
		var fs := int(w * (0.40 if chars <= 1 else 0.32))
		if chars <= 2:
			var tw := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
			draw_string(f, Vector2((w - tw) * 0.5, h * 0.42 + fs * 0.36), text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.95, 0.85))
		else:
			for row in 2:
				var part := text.substr(0, 2) if row == 0 else text.substr(2)
				var tw2 := f.get_string_size(part, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
				draw_string(f, Vector2((w - tw2) * 0.5, h * 0.30 + row * fs * 1.05 + fs * 0.36), part, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(1.0, 0.95, 0.85))


## 自绘面板 StyleBox：所有字段 @export，保证 duplicate() 能完整复制。
class AoeFrame extends StyleBox:
	@export var bg_a: Color = Color(0.085, 0.115, 0.165)
	@export var bg_b: Color = Color(0.055, 0.080, 0.120)
	@export var horizontal: bool = false
	@export var border: Color = Color(0.30, 0.40, 0.54, 0.9)
	@export var inner: Color = Color(0, 0, 0, 0)
	@export var top_line: Color = Color(1, 1, 1, 0.05)
	@export var top_accent: Color = Color(0, 0, 0, 0)
	@export var top_accent_h: float = 0.0
	@export var left_bar: Color = Color(0, 0, 0, 0)
	@export var corners: bool = true
	@export var corner_color: Color = Color(0.90, 0.75, 0.45)
	@export var glow: Color = Color(0, 0, 0, 0)

	func _draw(ci: RID, rect: Rect2) -> void:
		if glow.a > 0.0:
			for i in 3:
				var g := rect.grow(3.0 + i * 4.0)
				RenderingServer.canvas_item_add_rect(ci, g, Color(glow.r, glow.g, glow.b, glow.a * (0.30 - i * 0.08)))
		var p := rect.position
		var s := rect.size
		if bg_a.a > 0.0 or bg_b.a > 0.0:
			var quad := PackedVector2Array([p, p + Vector2(s.x, 0), p + s, p + Vector2(0, s.y)])
			var cols := PackedColorArray([bg_a, bg_b, bg_b, bg_a]) if horizontal else PackedColorArray([bg_a, bg_a, bg_b, bg_b])
			RenderingServer.canvas_item_add_polygon(ci, quad, cols)
		if top_line.a > 0.0:
			RenderingServer.canvas_item_add_rect(ci, Rect2(p + Vector2(1, 1), Vector2(maxf(0.0, s.x - 2.0), 1)), top_line)
		if inner.a > 0.0:
			_outline(ci, rect.grow(-3.0), inner)
		if border.a > 0.0:
			_outline(ci, rect, border)
		if top_accent.a > 0.0 and top_accent_h > 0.0:
			RenderingServer.canvas_item_add_rect(ci, Rect2(p, Vector2(s.x, top_accent_h)), top_accent)
		if left_bar.a > 0.0:
			RenderingServer.canvas_item_add_rect(ci, Rect2(p, Vector2(3, s.y)), left_bar)
		if corners and s.x > 24.0 and s.y > 24.0:
			var ln := 9.0
			var x0 := p.x
			var y0 := p.y
			var x1 := p.x + s.x
			var y1 := p.y + s.y
			for r: Rect2 in [
				Rect2(x0, y0, ln, 2), Rect2(x0, y0, 2, ln),
				Rect2(x1 - ln, y0, ln, 2), Rect2(x1 - 2, y0, 2, ln),
				Rect2(x0, y1 - 2, ln, 2), Rect2(x0, y1 - ln, 2, ln),
				Rect2(x1 - ln, y1 - 2, ln, 2), Rect2(x1 - 2, y1 - ln, 2, ln),
			]:
				RenderingServer.canvas_item_add_rect(ci, r, corner_color)

	func _outline(ci: RID, r: Rect2, c: Color) -> void:
		RenderingServer.canvas_item_add_rect(ci, Rect2(r.position, Vector2(r.size.x, 1)), c)
		RenderingServer.canvas_item_add_rect(ci, Rect2(r.position + Vector2(0, r.size.y - 1), Vector2(r.size.x, 1)), c)
		RenderingServer.canvas_item_add_rect(ci, Rect2(r.position, Vector2(1, r.size.y)), c)
		RenderingServer.canvas_item_add_rect(ci, Rect2(r.position + Vector2(r.size.x - 1, 0), Vector2(1, r.size.y)), c)
