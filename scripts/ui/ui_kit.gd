class_name UIKit
extends RefCounted
## 统一 UI 工具：中文字体、深色主题、常用控件构造。
## 所有界面用代码构建，减少手写 .tscn 的格式风险。
## 视觉方向（2026-11-26 去“AI 味”）：颜色取自体素 16 色板——暖炭面板、古铜描边、布米文字、漆红主按钮、金色只给数字与选中；
## 蓝色只用于“我方”阵营标识。装饰分三级：每屏只有一个重框（弹窗、指挥栏、主菜单木牌）带角饰，其余面板只有细铜边，按钮无角片。
## 有 Sol 的贴图（assets/ui/skin/*.png）与图标（assets/ui/icons/**）就自动替换程序绘制，见 docs/handoff/astra_voxel_assets.md §13。
const COL_BG := Color(0.075, 0.066, 0.055)
const COL_PANEL := Color(0.118, 0.106, 0.090, 0.95)
const COL_PANEL_LIGHT := Color(0.165, 0.145, 0.122, 0.96)
const COL_TEXT := Color(0.90, 0.86, 0.76)
const COL_MUTED := Color(0.68, 0.63, 0.54)
const COL_GOLD := Color(0.79, 0.64, 0.32)
const COL_BRONZE := Color(0.48, 0.36, 0.21)
const COL_RED := Color(0.74, 0.27, 0.21)
const COL_GREEN := Color(0.52, 0.66, 0.36)
const COL_BLUE := Color(0.42, 0.60, 0.80)
const COL_PAPER := Color(0.90, 0.86, 0.77)
const COL_INK := Color(0.12, 0.11, 0.10)
const COL_CINNABAR := Color(0.70, 0.20, 0.16)
const COL_JADE := Color(0.46, 0.68, 0.56)
const COL_EMBER := Color(0.98, 0.62, 0.26)
const COL_LACQUER := Color(0.10, 0.085, 0.07, 0.97)
const COL_FAINT := Color(0.50, 0.46, 0.40)
const CARD_TAGS := {
	"hunt": "斩将", "control": "拒敌", "formation": "鸳鸯阵",
	"arsenal": "神机营", "valor": "孤胆", "bastion": "坚城", "blast": "爆破",
}
## 新 token
const COL_LINE := Color(0.48, 0.36, 0.21, 0.95)
const COL_LINE_SOFT := Color(0.36, 0.28, 0.18, 0.60)
const COL_GOLD_BRIGHT := Color(0.94, 0.82, 0.52)
const COL_ROYAL := Color(0.62, 0.23, 0.18)
const COL_ROYAL_DEEP := Color(0.40, 0.13, 0.10)

const FONT_PATH := "res://assets/fonts/NotoSansCJKsc-Regular.otf"
## 标题衬线体与风味楷体：DeepSeek 下载后放入 assets/fonts/，存在即启用；否则用系统宋体/楷体。
const SERIF_PATHS := ["res://assets/fonts/NotoSerifCJKsc-Bold.otf", "res://assets/fonts/SourceHanSerifSC-Bold.otf", "res://assets/fonts/NotoSerifSC-Bold.otf"]
const FLAVOR_PATHS := ["res://assets/fonts/LXGWWenKai-Medium.ttf", "res://assets/fonts/LXGWWenKai-Regular.ttf"]
## Sol 贴图的九宫格边距（px），与 Sol 文档 §13.2 一致。
const SKIN_MARGINS := {
	"panel_heavy": 28, "panel_plain": 14, "card_common": 26, "card_rare": 26, "card_epic": 26,
	"button_red": 14, "button_red_hover": 14, "button_red_pressed": 14, "button_dark": 12, "button_dark_hover": 12,
}
## 卡牌类别 → 图标文件名（assets/ui/icons/cards/<key>.png）。
const CARD_ICON_KEYS := {
	"塔防": "tower", "军阵": "formation", "弓术": "archery", "火器": "firearm", "经济": "economy", "刀术": "blade",
	"枪术": "spear", "城防": "bastion", "生存": "survival", "近战": "melee", "辅助": "support", "破韧": "break",
	"战技": "technique", "苗刀": "miaodao", "元素": "element", "灼烧": "burn", "雷法": "thunder",
}

static var _font: Font
static var _title_font: Font
static var _flavor_font: Font
static var _skins: Dictionary = {}
static var _theme: Theme


## 统一使用 SIL OFL 授权的 Noto Sans CJK SC（思源黑体同源）。
## 字体文件与许可证在 assets/fonts/；不再依赖 Windows 系统字体。
## 掌机（Dora）12.5% 字号放大；其他平台 1.0，排版完全不变。
static func font_scale() -> float:
	if Platform == null:
		return 1.0
	return Platform.ui_font_scale()


## 所有正文/标题字号统一走这里，掌机上自动放大；全局再放大两号。
static func fs(size: int) -> int:
	return maxi(8, int(round(float(size) * font_scale())) + 2)


static func font() -> Font:
	if _font == null:
		if ResourceLoader.exists(FONT_PATH):
			_font = load(FONT_PATH)
		else:
			var sf := SystemFont.new()
			sf.font_names = PackedStringArray([
				"Noto Sans CJK SC", "Microsoft YaHei UI", "Microsoft YaHei", "Arial",
			])
			_font = sf
	return _font


static func _first_existing(paths: Array) -> String:
	for p: String in paths:
		if ResourceLoader.exists(p):
			return p
	return ""


## 标题字体：衬线粗体（思源宋体）。没有字体文件时用系统宋体并加粗。不加字距。
static func title_font() -> Font:
	if _title_font == null:
		var fv := FontVariation.new()
		var path := _first_existing(SERIF_PATHS)
		if path != "":
			fv.base_font = load(path)
		else:
			var sf := SystemFont.new()
			sf.font_names = PackedStringArray(["Noto Serif CJK SC", "Source Han Serif SC", "Noto Serif SC", "SimSun", "NSimSun"])
			sf.font_weight = 700
			fv.base_font = sf
			fv.variation_embolden = 0.45
		_title_font = fv
	return _title_font


## 风味字体：剧情台词、史料风味文字（霞鹜文楷）。没有字体文件时用系统楷体。
static func flavor_font() -> Font:
	if _flavor_font == null:
		var path := _first_existing(FLAVOR_PATHS)
		if path != "":
			_flavor_font = load(path)
		else:
			var sf := SystemFont.new()
			sf.font_names = PackedStringArray(["LXGW WenKai", "KaiTi", "STKaiti"])
			_flavor_font = sf
	return _flavor_font


## Sol 的九宫格贴图：assets/ui/skin/<name>.png 存在时返回 StyleBoxTexture，否则返回 null。
static func skin(name: String) -> StyleBox:
	if _skins.has(name):
		return _skins[name]
	var path := "res://assets/ui/skin/%s.png" % name
	var sb: StyleBox = null
	if ResourceLoader.exists(path):
		var t := StyleBoxTexture.new()
		t.texture = load(path) as Texture2D
		var m := float(SKIN_MARGINS.get(name, 16))
		t.texture_margin_left = m
		t.texture_margin_right = m
		t.texture_margin_top = m
		t.texture_margin_bottom = m
		sb = t
	_skins[name] = sb
	return sb


## 有贴图用贴图（沿用 fallback 的内容边距），没有就用程序绘制的 fallback。
static func skin_or(name: String, fallback: StyleBox) -> StyleBox:
	var s := skin(name)
	if s == null:
		return fallback
	var d: StyleBox = s.duplicate()
	for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
		d.set_content_margin(side, fallback.get_content_margin(side))
	return d


## 图标文件存在就返回贴图。
static func icon_texture(path: String) -> Texture2D:
	if path != "" and ResourceLoader.exists(path):
		return load(path) as Texture2D
	return null


static func title(text: String, size: int = 44, color: Color = COL_GOLD) -> Label:
	var l := label(text, size, color)
	l.add_theme_font_override("font", title_font())
	return l


static func theme() -> Theme:
	if _theme == null:
		var t := Theme.new()
		t.default_font = font()
		t.default_font_size = fs(17)

		t.set_stylebox("panel", "PanelContainer", skin_or("panel_plain", frame_style(COL_PANEL_LIGHT, COL_PANEL, COL_LINE, 14, 12, false)))

		var btn_normal := frame_style(Color(0.181, 0.165, 0.138), Color(0.122, 0.111, 0.093), COL_LINE, 14, 7, false)
		btn_normal.top_line = Color(1, 1, 1, 0.06)
		btn_normal.gloss = 0.05
		t.set_stylebox("normal", "Button", skin_or("button_dark", btn_normal))
		var btn_hover := frame_style(Color(0.243, 0.221, 0.186), Color(0.159, 0.145, 0.122), COL_GOLD, 14, 7, false)
		btn_hover.top_line = Color(1, 1, 1, 0.10)
		btn_hover.gloss = 0.08
		t.set_stylebox("hover", "Button", skin_or("button_dark_hover", btn_hover))
		var btn_pressed := frame_style(Color(0.09, 0.082, 0.068), Color(0.144, 0.131, 0.11), COL_GOLD, 14, 7, false)
		t.set_stylebox("pressed", "Button", btn_pressed)
		t.set_stylebox("hover_pressed", "Button", btn_pressed)
		t.set_stylebox("disabled", "Button", frame_style(Color(0.092, 0.083, 0.07), Color(0.081, 0.073, 0.062), Color(0.267, 0.243, 0.204, 0.8), 14, 7, false))
		t.set_stylebox("focus", "Button", style(Color(0, 0, 0, 0), Color(0.90, 0.75, 0.45, 0.55), 1, 1, 14, 7, false))
		t.set_color("font_color", "Button", COL_TEXT)
		t.set_color("font_hover_color", "Button", COL_GOLD_BRIGHT)
		t.set_color("font_pressed_color", "Button", COL_GOLD)
		t.set_color("font_hover_pressed_color", "Button", COL_GOLD)
		t.set_color("font_focus_color", "Button", COL_TEXT)
		t.set_color("font_disabled_color", "Button", Color(0.487, 0.443, 0.372))

		t.set_stylebox("background", "ProgressBar", style(Color(0.048, 0.043, 0.036, 0.92), Color(0.319, 0.29, 0.243, 0.9), 1, 1, 0, 0))
		t.set_stylebox("fill", "ProgressBar", style(COL_GOLD, Color(0, 0, 0, 0), 0, 1, 0, 0))

		t.set_stylebox("normal", "LineEdit", style(Color(0.048, 0.043, 0.036, 0.9), COL_LINE, 1, 1, 10, 6))
		t.set_stylebox("focus", "LineEdit", style(Color(0, 0, 0, 0), COL_GOLD, 1, 1, 10, 6, false))
		t.set_color("font_color", "LineEdit", COL_TEXT)
		t.set_color("font_placeholder_color", "LineEdit", Color(0.551, 0.501, 0.421))

		t.set_stylebox("slider", "HSlider", style(Color(0.048, 0.043, 0.036, 0.95), Color(0.319, 0.29, 0.243, 0.9), 1, 1, 0, 3))
		t.set_stylebox("grabber_area", "HSlider", style(COL_ROYAL, Color(0, 0, 0, 0), 0, 1, 0, 3))
		t.set_stylebox("grabber_area_highlight", "HSlider", style(COL_GOLD, Color(0, 0, 0, 0), 0, 1, 0, 3))

		t.set_stylebox("normal", "OptionButton", frame_style(Color(0.181, 0.165, 0.138), Color(0.122, 0.111, 0.093), COL_LINE, 12, 6, false))
		t.set_stylebox("hover", "OptionButton", frame_style(Color(0.243, 0.221, 0.186), Color(0.159, 0.145, 0.122), COL_GOLD, 12, 6, false))
		t.set_stylebox("pressed", "OptionButton", frame_style(Color(0.09, 0.082, 0.068), Color(0.144, 0.131, 0.11), COL_GOLD, 12, 6, false))
		t.set_stylebox("focus", "OptionButton", style(Color(0, 0, 0, 0), Color(0.90, 0.75, 0.45, 0.55), 1, 1, 12, 6, false))
		t.set_color("font_color", "OptionButton", COL_TEXT)
		t.set_color("font_hover_color", "OptionButton", COL_GOLD_BRIGHT)
		t.set_stylebox("panel", "PopupMenu", style(Color(0.075, 0.068, 0.057, 0.98), COL_LINE, 1, 1, 6, 6))
		t.set_stylebox("hover", "PopupMenu", style(Color(0.79, 0.64, 0.32, 0.18), Color(0, 0, 0, 0), 0, 1, 8, 4))
		t.set_color("font_color", "PopupMenu", COL_TEXT)
		t.set_color("font_hover_color", "PopupMenu", COL_GOLD_BRIGHT)

		var empty := StyleBoxEmpty.new()
		var check_hover := style(Color(0.79, 0.64, 0.32, 0.08), Color(0, 0, 0, 0), 0, 1, 4, 4)
		t.set_stylebox("normal", "CheckButton", empty)
		t.set_stylebox("hover", "CheckButton", check_hover)
		t.set_stylebox("pressed", "CheckButton", empty)
		t.set_stylebox("hover_pressed", "CheckButton", check_hover)
		t.set_stylebox("focus", "CheckButton", empty)
		t.set_color("font_color", "CheckButton", COL_TEXT)
		t.set_color("font_hover_color", "CheckButton", COL_GOLD_BRIGHT)
		t.set_color("font_pressed_color", "CheckButton", COL_TEXT)
		t.set_color("font_hover_pressed_color", "CheckButton", COL_GOLD_BRIGHT)

		t.set_stylebox("scroll", "VScrollBar", style(Color(0.048, 0.043, 0.036, 0.6), Color(0, 0, 0, 0), 0, 1, 4, 0))
		t.set_stylebox("grabber", "VScrollBar", style(Color(0.425, 0.386, 0.324, 0.80), Color(0, 0, 0, 0), 0, 1, 0, 0))
		t.set_stylebox("grabber_highlight", "VScrollBar", style(Color(0.70, 0.54, 0.30, 0.90), Color(0, 0, 0, 0), 0, 1, 0, 0))
		t.set_stylebox("grabber_pressed", "VScrollBar", style(COL_GOLD, Color(0, 0, 0, 0), 0, 1, 0, 0))

		t.set_stylebox("panel", "TooltipPanel", frame_style(Color(0.106, 0.097, 0.081, 0.98), Color(0.069, 0.063, 0.053, 0.98), COL_GOLD, 10, 6, false))
		t.set_color("font_color", "TooltipLabel", COL_TEXT)

		t.set_color("font_color", "Label", COL_TEXT)
		_theme = t
	return _theme


## 面板样式（自绘 StyleBox）：竖向渐变底 + 1px 描边 + 顶部高光线 + 可选内描边 / 角标 / 顶色条 / 外发光。
static func frame_style(top: Color, bottom: Color, border: Color = COL_LINE, pad_x: int = 14, pad_y: int = 10, corners: bool = true) -> AoeFrame:
	var f := AoeFrame.new()
	f.brushed = false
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
	# 移动端把全屏根控件收进安全区；弹窗/卡片等局部面板不动。
	if Platform != null and Platform.is_mobile():
		var tree := root.get_tree()
		if tree != null and (root == tree.current_scene or root.get_parent() is CanvasLayer):
			Platform.apply_safe_area(root)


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
	l.add_theme_font_size_override("font_size", fs(size))
	l.add_theme_color_override("font_color", color)
	return l


static func rich(text: String, size: int = 17, color: Color = COL_TEXT) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.text = text
	r.add_theme_font_size_override("normal_font_size", fs(size))
	r.add_theme_color_override("default_color", color)
	return r


static func button(text: String, on_pressed: Callable = Callable(), min_width: float = 0.0, decorated: bool = true) -> Button:
	var b := Button.new()
	b.text = text
	if min_width > 0.0:
		b.custom_minimum_size = Vector2(min_width, 0)
	if on_pressed.is_valid():
		b.pressed.connect(on_pressed)
	b.pressed.connect(func() -> void: AudioManager.play_sfx("ui_click", -20.0))
	if decorated:
		_decorate_button(b)
	return b


## 统一的按钮表面：顶部高光、底部内阴影、细金内框；覆盖在木漆贴图之上，不拦截鼠标。
static func _decorate_button(b: Button) -> void:
	var gloss := ButtonGloss.new()
	gloss.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(gloss)
	full_rect(gloss)
	b.mouse_entered.connect(func() -> void:
		gloss.hovered = true
		gloss.queue_redraw()
	)
	b.mouse_exited.connect(func() -> void:
		gloss.hovered = false
		gloss.queue_redraw()
	)
	b.button_down.connect(func() -> void:
		gloss.pressed = true
		gloss.queue_redraw()
	)
	b.button_up.connect(func() -> void:
		gloss.pressed = false
		gloss.queue_redraw()
	)
	b.resized.connect(func() -> void: gloss.queue_redraw())


## 主行动按钮：王旗蓝渐变 + 金色描边 + 角标。每个页面只放一个，告诉玩家“下一步点这里”。
static func primary_button(text: String, on_pressed: Callable = Callable(), min_width: float = 0.0, font_size: int = 20) -> Button:
	var b := button(text, on_pressed, min_width)
	# 漆红主按钮：古铜描边、上半部微光，无角片、无外发光。
	var normal := frame_style(COL_ROYAL, COL_ROYAL_DEEP, Color(0.74, 0.56, 0.30, 0.95), 22, 10, false)
	normal.top_line = Color(1.0, 0.85, 0.70, 0.20)
	normal.gloss = 0.07
	var hover := frame_style(Color(0.72, 0.29, 0.22), Color(0.48, 0.17, 0.12), COL_GOLD_BRIGHT, 22, 10, false)
	hover.top_line = Color(1.0, 0.88, 0.74, 0.28)
	hover.gloss = 0.10
	var pressed := frame_style(COL_ROYAL_DEEP, COL_ROYAL, COL_GOLD, 22, 10, false)
	pressed.depth = 0.35
	var disabled := frame_style(Color(0.16, 0.14, 0.12), Color(0.11, 0.10, 0.085), Color(0.34, 0.30, 0.25, 0.8), 22, 10, false)
	b.add_theme_stylebox_override("normal", skin_or("button_red", normal))
	b.add_theme_stylebox_override("hover", skin_or("button_red_hover", hover))
	b.add_theme_stylebox_override("pressed", skin_or("button_red_pressed", pressed))
	b.add_theme_stylebox_override("hover_pressed", skin_or("button_red_pressed", pressed))
	b.add_theme_stylebox_override("focus", style(Color(0, 0, 0, 0), Color(0.94, 0.82, 0.52, 0.7), 1, 1, 22, 10, false))
	b.add_theme_stylebox_override("disabled", disabled)
	b.add_theme_color_override("font_color", Color(0.97, 0.93, 0.84))
	b.add_theme_color_override("font_hover_color", Color(1.0, 0.97, 0.90))
	b.add_theme_color_override("font_pressed_color", COL_GOLD_BRIGHT)
	b.add_theme_color_override("font_focus_color", Color(0.97, 0.93, 0.84))
	b.add_theme_color_override("font_disabled_color", Color(0.50, 0.46, 0.40))
	b.add_theme_color_override("font_outline_color", Color(0.18, 0.05, 0.03, 0.85))
	b.add_theme_constant_override("outline_size", 3)
	b.add_theme_font_override("font", title_font())
	b.add_theme_font_size_override("font_size", fs(font_size))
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
	var b := button(text, on_pressed, min_width, false)
	var normal := StyleBoxEmpty.new()
	normal.content_margin_left = 18
	normal.content_margin_right = 18
	normal.content_margin_top = 7
	normal.content_margin_bottom = 7
	var hover := frame_style(Color(0.79, 0.64, 0.32, 0.20), Color(0.79, 0.64, 0.32, 0.0), Color(0, 0, 0, 0), 18, 7, false)
	hover.horizontal = true
	hover.top_line = Color(0, 0, 0, 0)
	hover.left_bar = COL_GOLD
	var pressed: AoeFrame = hover.duplicate()
	pressed.bg_a = Color(0.79, 0.64, 0.32, 0.32)
	b.add_theme_stylebox_override("normal", normal)
	b.add_theme_stylebox_override("hover", hover)
	b.add_theme_stylebox_override("pressed", pressed)
	b.add_theme_stylebox_override("hover_pressed", pressed)
	b.add_theme_stylebox_override("focus", hover)
	b.add_theme_stylebox_override("disabled", normal)
	b.add_theme_color_override("font_color", Color(0.926, 0.842, 0.707))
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
	var f := frame_style(Color(0.139, 0.127, 0.106, 0.92), Color(0.086, 0.079, 0.066, 0.92), Color(color.r, color.g, color.b, 0.40), 10, 2, false)
	f.bevel = false
	f.left_bar = color
	f.content_margin_left = 11
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", f)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.add_child(label(text, size, color.lightened(0.18)))
	return p


## 键帽：E / Shift / Tab 等按键提示（立体键帽：上亮下暗 + 底部厚边）。
static func key_cap(key: String, size: int = 13) -> PanelContainer:
	var f := frame_style(Color(0.359, 0.327, 0.274), Color(0.174, 0.159, 0.133), Color(0.72, 0.655, 0.55, 0.95), 6, 1, false)
	f.gloss = 0.10
	f.depth = 0.0
	f.content_margin_bottom = 3
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", f)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := label(key, size, Color(0.96, 0.95, 0.90))
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_y", 1)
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
	var f := frame_style(Color(0.93, 0.89, 0.80), Color(0.85, 0.80, 0.69), Color(0.30, 0.26, 0.20, 0.95), 18, 14, false)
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
			return Color(0.458, 0.417, 0.35)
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
	row.add_child(res_icon(key, value_size + 8))
	var v := label("0", value_size, COL_TEXT)
	v.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	v.add_theme_constant_override("shadow_offset_y", 1)
	row.add_child(v)
	row.set_meta("value_label", v)
	return row


## 资源 / 兵力图标（food / materials / gold / troops）。
static func res_icon(key: String, px: int = 26) -> Control:
	var icon := ResIcon.new()
	icon.key = key
	icon.custom_minimum_size = Vector2(px, px)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return icon


## 单字 → 图标键；认不出的返回空串。
static func glyph_icon_key(glyph: String) -> String:
	match glyph:
		"粮":
			return "food"
		"材":
			return "materials"
		"金":
			return "gold"
		"兵":
			return "troops"
		_:
			return ""


## 图标方砖：金属包边方块 + 图标（或单字）。用于卷宗、卡牌、技能格。
static func icon_tile(glyph: String, color: Color, px: int = 52, icon_path: String = "") -> PanelContainer:
	var f := frame_style(Color(color.r * 0.40, color.g * 0.36, color.b * 0.30, 0.95), Color(0.06, 0.05, 0.04, 0.95), Color(0.56, 0.44, 0.26, 0.95), 4, 4, false)
	f.gloss = 0.05
	var tile := PanelContainer.new()
	tile.add_theme_stylebox_override("panel", f)
	tile.custom_minimum_size = Vector2(px, px)
	tile.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tile.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	tile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tex := icon_texture(icon_path)
	var k := glyph_icon_key(glyph)
	if tex != null:
		var tr := TextureRect.new()
		tr.texture = tex
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.custom_minimum_size = Vector2(px * 0.8, px * 0.8)
		tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tile.add_child(tr)
	elif k != "":
		tile.add_child(res_icon(k, int(px * 0.72)))
	else:
		var l := title(glyph, int(px * 0.50), color.lightened(0.30))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
		l.add_theme_constant_override("shadow_offset_y", 2)
		tile.add_child(l)
	return tile


## 科技 / 状态小标记：已解锁（金勾）、可解锁（青环）、未满足（灰锁），程序绘制，不用字符。
static func state_mark(state: String, px: int = 16) -> Control:
	var m := StateMark.new()
	m.state = state
	m.custom_minimum_size = Vector2(px, px)
	m.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return m


## 卡牌徽记文字：取类别首字（去掉书名号等标点），不再取卡名首字。
static func card_glyph(card: Dictionary) -> String:
	var cat := String(card.get("category", ""))
	var src := cat if cat != "" else String(card.get("name", "战"))
	for ch in ["《", "》", "「", "」", "·", "（", "）", " "]:
		src = src.replace(ch, "")
	return src.substr(0, 1) if src != "" else "战"


# ---------------------------------------------------------------- 弹层与卡片（统一样式）

## 统一弹层外壳：暗幕 + 居中面板（金色顶线 + 角标 + 外阴影）+ 衬线标题。返回内容容器（VBox）。
## host 为全屏 Control（通常就是弹层自身）；close_cb 有效时右上角出现 ✕，并支持 Esc。
static func modal_frame(host: Control, title_text: String, subtitle: String = "", width: float = 720.0, close_cb: Callable = Callable(), scrollable: bool = false, accent: Color = COL_GOLD) -> VBoxContainer:
	host.mouse_filter = Control.MOUSE_FILTER_STOP
	var compact_ui := Platform != null and (Platform.is_mobile() or Platform.is_handheld())
	# 掌机/手机：弹窗宽度不超过屏幕，避免 720/980 宽的固定面板被裁掉。
	if compact_ui:
		var view_w := host.get_viewport_rect().size.x
		if view_w > 0.0:
			width = minf(width, view_w - 32.0)
	var dim := ColorRect.new()
	dim.color = Color(0.021, 0.019, 0.016, 0.78)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	host.add_child(dim)
	full_rect(dim)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	host.add_child(center)
	full_rect(center)
	var panel_style := frame_style(Color(0.150, 0.132, 0.110, 0.99), Color(0.085, 0.075, 0.062, 0.99), Color(0.56, 0.42, 0.24, 0.95), 0, 0, true)
	panel_style.heavy = true
	panel_style.shadow = 10.0
	panel_style.inner = Color(accent.r, accent.g, accent.b, 0.16)
	var panel_node := PanelContainer.new()
	panel_node.add_theme_stylebox_override("panel", skin_or("panel_heavy", panel_style))
	panel_node.custom_minimum_size = Vector2(width, 0)
	center.add_child(panel_node)
	var outer := vbox(0)
	panel_node.add_child(outer)
	# 标题横幅：更深的渐变条 + 底部金线（中间亮、两端渐隐）
	var head_style := frame_style(Color(0.20, 0.17, 0.135, 1.0), Color(0.12, 0.105, 0.085, 1.0), Color(0, 0, 0, 0), 30, 14, false)
	head_style.bevel = false
	head_style.brushed = false
	head_style.top_line = Color(1, 1, 1, 0.07)
	head_style.bottom_line = Color(accent.r, accent.g, accent.b, 0.85)
	var head_panel := PanelContainer.new()
	head_panel.add_theme_stylebox_override("panel", head_style)
	outer.add_child(head_panel)
	var head := hbox(12)
	head_panel.add_child(head)
	var head_text := vbox(2)
	head.add_child(head_text)
	var t := title(title_text, 30, accent)
	t.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	t.add_theme_constant_override("shadow_offset_y", 2)
	head_text.add_child(t)
	if subtitle != "":
		var sub := label(subtitle, 14, COL_MUTED)
		sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		sub.custom_minimum_size = Vector2(width - 140.0, 0)
		head_text.add_child(sub)
	head.add_child(hspacer())
	if close_cb.is_valid():
		var close := ghost_button("✕", close_cb, 0, 20)
		close.alignment = HORIZONTAL_ALIGNMENT_CENTER
		close.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		close.tooltip_text = "关闭（Esc）"
		head.add_child(close)
		var esc := EscCatcher.new()
		esc.callback = close_cb
		host.add_child(esc)
	var body := MarginContainer.new()
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["margin_left", "margin_right"]:
		body.add_theme_constant_override(side, 30)
	body.add_theme_constant_override("margin_top", 20)
	body.add_theme_constant_override("margin_bottom", 24)
	outer.add_child(body)
	var content := vbox(12)
	if compact_ui:
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var view_height := host.get_viewport_rect().size.y
		var reserve := 200.0 if Platform != null and Platform.is_handheld() else 160.0
		var scroll_height := minf(560.0, view_height - reserve) if view_height > 240.0 else 420.0
		scroll.custom_minimum_size = Vector2(0, scroll_height)
		body.add_child(scroll)
		content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(content)
	elif scrollable:
		# 桌面端长面板（如设置）：限制正文高度并滚动，避免面板超出屏幕上下边缘。
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
		scroll.follow_focus = false
		var view_height := host.get_viewport_rect().size.y
		var scroll_height := maxf(240.0, view_height - 220.0)
		scroll.custom_minimum_size = Vector2(0, scroll_height)
		body.add_child(scroll)
		content.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		scroll.add_child(content)
	else:
		body.add_child(content)
	pop_in(panel_node, 0.0, 0.25)
	return content


## 小节标题：用于设置、战况等长面板的分组。
static func section(text: String, color: Color = COL_GOLD) -> HBoxContainer:
	var row := hbox(10)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := title(text, 17, color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.7))
	l.add_theme_constant_override("shadow_offset_y", 1)
	row.add_child(l)
	var line := ornament(260.0, Color(color.r, color.g, color.b, 0.0), true)
	line.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(line)
	return row


## 稀有度卡框颜色（深色底上用的版本，比纸面版更亮）。
static func rarity_glow(rarity: String) -> Color:
	match rarity:
		"epic":
			return Color(0.95, 0.38, 0.28)
		"rare":
			return Color(0.72, 0.655, 0.55)
		_:
			return Color(0.74, 0.62, 0.42)


## 统一的强化 / 议事卡：战中三选一、战前整军议事共用。
## 深色卡面 + 稀有度顶色条 + 圆形徽章 + 衬线卡名；on_pick 无参数；meta "pick_button" 为选择按钮。
static func upgrade_card(card: Dictionary, on_pick: Callable, index: int = 0) -> PanelContainer:
	var rarity := String(card.get("rarity", "common"))
	var rc := rarity_glow(rarity)
	var parchment := skin("card_" + rarity) != null
	# L2 面板：细边 + 稀有度顶条，无角片（角饰只留给外层弹窗）。
	var normal := frame_style(Color(0.165, 0.145, 0.120, 0.99), Color(0.095, 0.083, 0.068, 0.99), Color(rc.r, rc.g, rc.b, 0.60), 18, 16, false)
	normal.shadow = 6.0
	normal.top_accent = rc
	normal.top_accent_h = 3.0
	var hover: AoeFrame = normal.duplicate()
	hover.bg_a = Color(0.20, 0.175, 0.145, 0.99)
	hover.border = rc
	hover.glow = Color(rc.r, rc.g, rc.b, 0.22)
	var normal_sb := skin_or("card_" + rarity, normal)
	var hover_sb: StyleBox = normal_sb
	if parchment:
		hover_sb = normal_sb.duplicate()
		(hover_sb as StyleBoxTexture).modulate_color = Color(1.06, 1.04, 1.0)
	else:
		hover_sb = hover
	var ink := Color(0.16, 0.12, 0.08) if parchment else COL_TEXT
	var ink_soft := Color(0.28, 0.22, 0.16) if parchment else Color(0.84, 0.80, 0.71)
	var handheld := Platform != null and Platform.is_handheld()
	var panel_node := PanelContainer.new()
	panel_node.add_theme_stylebox_override("panel", normal_sb)
	panel_node.custom_minimum_size = Vector2(212, 292) if handheld else Vector2(300, 360)
	panel_node.mouse_filter = Control.MOUSE_FILTER_PASS
	panel_node.mouse_entered.connect(func() -> void: panel_node.add_theme_stylebox_override("panel", hover_sb))
	panel_node.mouse_exited.connect(func() -> void: panel_node.add_theme_stylebox_override("panel", normal_sb))
	var box := vbox(6 if handheld else 10)
	panel_node.add_child(box)
	var hotkey := "%d" % (index + 1)
	var top := hbox(6)
	box.add_child(top)
	top.add_child(key_cap(hotkey, 13))
	top.add_child(hspacer())
	var rl := label(rarity_name(rarity), 13, rc.darkened(0.35) if parchment else rc.lightened(0.15))
	rl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(rl)
	var cat_name := String(card.get("category", ""))
	var icon_key := String(CARD_ICON_KEYS.get(cat_name, "default"))
	var icon_path := "res://assets/ui/icons/cards/%s.png" % icon_key
	if not ResourceLoader.exists(icon_path):
		icon_path = "res://assets/ui/icons/cards/default.png"
	box.add_child(icon_tile(card_glyph(card), rc, 62 if handheld else 84, icon_path))
	var card_name := String(card.get("name", ""))
	var name_size := 26 if card_name.length() <= 6 else (22 if card_name.length() <= 9 else 19)
	if handheld:
		name_size = 21 if card_name.length() <= 6 else (18 if card_name.length() <= 9 else 16)
	var name_label := title(card_name, name_size, ink)
	name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	name_label.max_lines_visible = 2
	if not parchment:
		name_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
		name_label.add_theme_constant_override("shadow_offset_y", 2)
	box.add_child(name_label)
	var cat := label(cat_name if cat_name != "" else "战法", 13, ink_soft if parchment else COL_FAINT)
	cat.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(cat)
	var tag_names: Array[String] = []
	for tag: Variant in card.get("tags", []):
		var tag_text := String(CARD_TAGS.get(String(tag), ""))
		if tag_text != "" and not tag_names.has(tag_text):
			tag_names.append(tag_text)
	if not tag_names.is_empty():
		var progress: Array[String] = []
		var will_link := false
		for tag: Variant in card.get("tags", []):
			var tag_id := String(tag)
			var tag_text := String(CARD_TAGS.get(tag_id, ""))
			if tag_text == "":
				continue
			var next_count := int(Run.card_tag_counts().get(tag_id, 0)) + 1
			progress.append("%s %d/4" % [tag_text, mini(next_count, 4)])
			if next_count >= 2:
				will_link = true
		if not progress.is_empty():
			var tag_label := label("　".join(progress), 12, COL_GOLD if will_link else (ink_soft.darkened(0.08) if parchment else COL_MUTED))
			tag_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			box.add_child(tag_label)
	var desc := label(String(card.get("desc", "")), 13 if handheld else 15, ink_soft)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.max_lines_visible = 5 if handheld else 4
	desc.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	desc.custom_minimum_size = Vector2(180 if handheld else 260, 68 if handheld else 76)
	box.add_child(desc)
	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(fill)
	var pick := primary_button("选择", on_pick, 0, 17 if handheld else 19)
	pick.custom_minimum_size = Vector2(0, 38 if handheld else 44)
	pick.focus_mode = Control.FOCUS_ALL
	pick.tooltip_text = "快捷键 " + hotkey
	pick.mouse_entered.connect(func() -> void: panel_node.add_theme_stylebox_override("panel", hover_sb))
	box.add_child(pick)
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
		var pressed := event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo and (event as InputEventKey).keycode == KEY_ESCAPE
		if event is InputEventJoypadButton and (event as InputEventJoypadButton).pressed and (event as InputEventJoypadButton).button_index == JOY_BUTTON_B:
			pressed = true
		if pressed and callback.is_valid():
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
		draw_circle(c, r, Color(0.048, 0.043, 0.036, 0.95))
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
		var lc := Color(0.491, 0.446, 0.375, 0.75)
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


## 自绘面板 StyleBox（帝国时代式金属包边）：外阴影 → 渐变底 → 拉丝纹理 → 内阴影 → 斜角包边（上亮下暗 + 外黑线）→ 内金线 → 角片。
## 所有字段 @export，保证 duplicate() 完整复制。
class AoeFrame extends StyleBox:
	@export var bg_a: Color = Color(0.123, 0.112, 0.094)
	@export var bg_b: Color = Color(0.085, 0.077, 0.065)
	@export var horizontal: bool = false
	@export var border: Color = Color(0.425, 0.386, 0.324, 0.9)
	@export var inner: Color = Color(0, 0, 0, 0)
	@export var top_line: Color = Color(1, 1, 1, 0.05)
	@export var bottom_line: Color = Color(0, 0, 0, 0)
	@export var top_accent: Color = Color(0, 0, 0, 0)
	@export var top_accent_h: float = 0.0
	@export var left_bar: Color = Color(0, 0, 0, 0)
	@export var corners: bool = true
	@export var heavy: bool = false
	@export var corner_color: Color = Color(0.90, 0.75, 0.45)
	@export var glow: Color = Color(0, 0, 0, 0)
	@export var bevel: bool = true
	@export var brushed: bool = false
	@export var gloss: float = 0.0
	@export var shadow: float = 0.0
	@export var depth: float = 0.22

	func _draw(ci: RID, rect: Rect2) -> void:
		var p := rect.position
		var s := rect.size
		if shadow > 0.0:
			for i in 3:
				var g := rect.grow(1.0 + i * 3.0)
				RenderingServer.canvas_item_add_rect(ci, Rect2(g.position + Vector2(0, shadow), g.size), Color(0, 0, 0, 0.20 - i * 0.055))
		if glow.a > 0.0:
			for i in 3:
				var gg := rect.grow(3.0 + i * 4.0)
				RenderingServer.canvas_item_add_rect(ci, gg, Color(glow.r, glow.g, glow.b, glow.a * (0.30 - i * 0.08)))
		if bg_a.a > 0.0 or bg_b.a > 0.0:
			var quad := PackedVector2Array([p, p + Vector2(s.x, 0), p + s, p + Vector2(0, s.y)])
			var cols := PackedColorArray([bg_a, bg_b, bg_b, bg_a]) if horizontal else PackedColorArray([bg_a, bg_a, bg_b, bg_b])
			RenderingServer.canvas_item_add_polygon(ci, quad, cols)
		if brushed and s.y > 30.0 and s.x > 30.0:
			var y := p.y + 3.0
			while y < p.y + s.y - 3.0:
				RenderingServer.canvas_item_add_rect(ci, Rect2(p.x + 3.0, y, s.x - 6.0, 1.0), Color(1, 1, 1, 0.016))
				y += 3.0
			var sheen_h := minf(s.y * 0.35, 90.0)
			RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([p, p + Vector2(s.x, 0), p + Vector2(s.x, sheen_h), p + Vector2(0, sheen_h)]),
				PackedColorArray([Color(1, 1, 1, 0.045), Color(1, 1, 1, 0.045), Color(1, 1, 1, 0.0), Color(1, 1, 1, 0.0)]))
		if gloss > 0.0 and s.y > 8.0:
			var gh := s.y * 0.48
			RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([p + Vector2(1, 1), p + Vector2(s.x - 1, 1), p + Vector2(s.x - 1, gh), p + Vector2(1, gh)]),
				PackedColorArray([Color(1, 1, 1, gloss), Color(1, 1, 1, gloss), Color(1, 1, 1, gloss * 0.25), Color(1, 1, 1, gloss * 0.25)]))
		if bevel and depth > 0.0 and s.x > 16.0 and s.y > 16.0:
			var d := minf(6.0, s.y * 0.2)
			var dk := Color(0, 0, 0, depth)
			var z := Color(0, 0, 0, 0)
			_grad(ci, Rect2(p, Vector2(s.x, d)), dk, z, false)
			_grad(ci, Rect2(p + Vector2(0, s.y - d), Vector2(s.x, d)), z, Color(0, 0, 0, depth * 0.8), false)
			_grad(ci, Rect2(p, Vector2(d, s.y)), Color(0, 0, 0, depth * 0.7), z, true)
			_grad(ci, Rect2(p + Vector2(s.x - d, 0), Vector2(d, s.y)), z, Color(0, 0, 0, depth * 0.7), true)
		if top_line.a > 0.0:
			RenderingServer.canvas_item_add_rect(ci, Rect2(p + Vector2(2, 2), Vector2(maxf(0.0, s.x - 4.0), 1)), top_line)
		if inner.a > 0.0:
			_outline(ci, rect.grow(-4.0), inner)
		if border.a > 0.0:
			if bevel:
				_outline(ci, rect.grow(1.0), Color(0, 0, 0, 0.55 * border.a))
				var hi := border.lightened(0.28)
				var lo := border.darkened(0.38)
				RenderingServer.canvas_item_add_rect(ci, Rect2(p, Vector2(s.x, 2)), hi)
				RenderingServer.canvas_item_add_rect(ci, Rect2(p, Vector2(2, s.y)), hi)
				RenderingServer.canvas_item_add_rect(ci, Rect2(p + Vector2(0, s.y - 2), Vector2(s.x, 2)), lo)
				RenderingServer.canvas_item_add_rect(ci, Rect2(p + Vector2(s.x - 2, 0), Vector2(2, s.y)), lo)
				RenderingServer.canvas_item_add_rect(ci, Rect2(p + Vector2(2, 2), Vector2(s.x - 4, 1)), Color(border.r, border.g, border.b, border.a * 0.55))
				RenderingServer.canvas_item_add_rect(ci, Rect2(p + Vector2(2, s.y - 3), Vector2(s.x - 4, 1)), Color(0, 0, 0, 0.35))
			else:
				_outline(ci, rect, border)
		if bottom_line.a > 0.0:
			RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([p + Vector2(0, s.y - 2), p + Vector2(s.x, s.y - 2), p + Vector2(s.x, s.y), p + Vector2(0, s.y)]),
				PackedColorArray([Color(bottom_line.r, bottom_line.g, bottom_line.b, 0.0), Color(bottom_line.r, bottom_line.g, bottom_line.b, 0.0), bottom_line, bottom_line]))
			var mid := p.x + s.x * 0.5
			RenderingServer.canvas_item_add_polygon(ci, PackedVector2Array([Vector2(p.x + s.x * 0.08, p.y + s.y - 1), Vector2(mid, p.y + s.y - 1), Vector2(p.x + s.x * 0.92, p.y + s.y - 1), Vector2(p.x + s.x * 0.92, p.y + s.y), Vector2(mid, p.y + s.y), Vector2(p.x + s.x * 0.08, p.y + s.y)]),
				PackedColorArray([Color(bottom_line.r, bottom_line.g, bottom_line.b, 0.0), bottom_line.lightened(0.3), Color(bottom_line.r, bottom_line.g, bottom_line.b, 0.0), Color(bottom_line.r, bottom_line.g, bottom_line.b, 0.0), bottom_line.lightened(0.3), Color(bottom_line.r, bottom_line.g, bottom_line.b, 0.0)]))
		if top_accent.a > 0.0 and top_accent_h > 0.0:
			RenderingServer.canvas_item_add_rect(ci, Rect2(p, Vector2(s.x, top_accent_h)), top_accent)
			RenderingServer.canvas_item_add_rect(ci, Rect2(p + Vector2(0, top_accent_h), Vector2(s.x, 1)), Color(0, 0, 0, 0.45))
		if left_bar.a > 0.0:
			RenderingServer.canvas_item_add_rect(ci, Rect2(p, Vector2(3, s.y)), left_bar)
		if corners and heavy and s.x > 40.0 and s.y > 40.0:
			for c: Vector2 in [p, p + Vector2(s.x, 0), p + Vector2(0, s.y), p + s]:
				var sx := 1.0 if c.x <= p.x + 0.5 else -1.0
				var sy := 1.0 if c.y <= p.y + 0.5 else -1.0
				_corner(ci, c, sx, sy)

	func _corner(ci: RID, c: Vector2, sx: float, sy: float) -> void:
		var arm := 14.0
		var t := 2.0
		var cc := corner_color
		# 双层 L 形金属角条：外深线 + 主体亮线 + 内高光，古建铜包角的感觉。
		var outer_x := Vector2(c.x if sx > 0 else c.x - arm - 2.0, c.y if sy > 0 else c.y - t - 2.0)
		var outer_y := Vector2(c.x if sx > 0 else c.x - t - 2.0, c.y if sy > 0 else c.y - arm - 2.0)
		RenderingServer.canvas_item_add_rect(ci, Rect2(outer_x, Vector2(arm + 2.0, t + 2.0)), Color(0, 0, 0, 0.55))
		RenderingServer.canvas_item_add_rect(ci, Rect2(outer_y, Vector2(t + 2.0, arm + 2.0)), Color(0, 0, 0, 0.55))
		var lx := Vector2(c.x if sx > 0 else c.x - arm, c.y if sy > 0 else c.y - t)
		var ly := Vector2(c.x if sx > 0 else c.x - t, c.y if sy > 0 else c.y - arm)
		RenderingServer.canvas_item_add_rect(ci, Rect2(lx, Vector2(arm, t)), cc)
		RenderingServer.canvas_item_add_rect(ci, Rect2(ly, Vector2(t, arm)), cc)
		RenderingServer.canvas_item_add_rect(ci, Rect2(lx + Vector2(0, 1), Vector2(arm - 2.0, 1)), cc.lightened(0.35))
		RenderingServer.canvas_item_add_rect(ci, Rect2(ly + Vector2(1, 0), Vector2(1, arm - 2.0)), cc.lightened(0.35))
		# 方形角片：黑边、铜面、上左高光、中心铆钉。
		var pl := Rect2(Vector2(c.x - 3.0 if sx > 0 else c.x - 7.0, c.y - 3.0 if sy > 0 else c.y - 7.0), Vector2(10, 10))
		RenderingServer.canvas_item_add_rect(ci, pl.grow(2.0), Color(0, 0, 0, 0.72))
		RenderingServer.canvas_item_add_rect(ci, pl, cc.darkened(0.42))
		RenderingServer.canvas_item_add_rect(ci, Rect2(pl.position + Vector2(1, 1), Vector2(8, 1)), cc.lightened(0.30))
		RenderingServer.canvas_item_add_rect(ci, Rect2(pl.position + Vector2(1, 1), Vector2(1, 8)), cc.lightened(0.30))
		RenderingServer.canvas_item_add_rect(ci, Rect2(pl.position + Vector2(1, 8), Vector2(8, 1)), cc.darkened(0.55))
		RenderingServer.canvas_item_add_rect(ci, Rect2(pl.position + Vector2(8, 1), Vector2(1, 8)), cc.darkened(0.55))
		var rivet := Rect2(pl.position + Vector2(4, 4), Vector2(2, 2))
		RenderingServer.canvas_item_add_rect(ci, rivet.grow(1.0), Color(0, 0, 0, 0.75))
		RenderingServer.canvas_item_add_rect(ci, rivet, cc.lightened(0.50))
		RenderingServer.canvas_item_add_rect(ci, Rect2(rivet.position, Vector2(1, 1)), Color(1, 1, 1, 0.55))

	func _grad(ci: RID, r: Rect2, a: Color, b: Color, horiz: bool) -> void:
		var q := PackedVector2Array([r.position, r.position + Vector2(r.size.x, 0), r.position + r.size, r.position + Vector2(0, r.size.y)])
		var cols := PackedColorArray([a, b, b, a]) if horiz else PackedColorArray([a, a, b, b])
		RenderingServer.canvas_item_add_polygon(ci, q, cols)

	func _outline(ci: RID, r: Rect2, c: Color) -> void:
		RenderingServer.canvas_item_add_rect(ci, Rect2(r.position, Vector2(r.size.x, 1)), c)
		RenderingServer.canvas_item_add_rect(ci, Rect2(r.position + Vector2(0, r.size.y - 1), Vector2(r.size.x, 1)), c)
		RenderingServer.canvas_item_add_rect(ci, Rect2(r.position, Vector2(1, r.size.y)), c)
		RenderingServer.canvas_item_add_rect(ci, Rect2(r.position + Vector2(r.size.x - 1, 0), Vector2(1, r.size.y)), c)


## 资源 / 兵力图标：优先读 res://assets/ui/icons/<key>.png（Sol 渲染），没有就用代码画的矢量图标。
class ResIcon extends Control:
	var key: String = ""
	var _tex: Texture2D = null

	func _ready() -> void:
		var path := "res://assets/ui/icons/%s.png" % key
		if ResourceLoader.exists(path):
			_tex = load(path) as Texture2D
		queue_redraw()

	func _pt(o: Vector2, s: float, x: float, y: float) -> Vector2:
		return o + Vector2(s * x, s * y)

	func _poly(o: Vector2, s: float, pts: Array, col: Color, ink: Color) -> void:
		var arr := PackedVector2Array()
		for v: Vector2 in pts:
			arr.append(_pt(o, s, v.x, v.y))
		draw_colored_polygon(arr, col)
		var loop := arr.duplicate()
		loop.append(arr[0])
		draw_polyline(loop, ink, maxf(1.0, s * 0.05), true)

	func _draw() -> void:
		var s := minf(size.x, size.y)
		var o := (size - Vector2(s, s)) * 0.5
		if _tex != null:
			draw_texture_rect(_tex, Rect2(o, Vector2(s, s)), false)
			return
		var ink := Color(0.05, 0.04, 0.03, 0.95)
		match key:
			"food":
				_poly(o, s, [Vector2(0.30, 0.32), Vector2(0.70, 0.32), Vector2(0.88, 0.64), Vector2(0.80, 0.92), Vector2(0.20, 0.92), Vector2(0.12, 0.64)], Color(0.82, 0.67, 0.40), ink)
				draw_colored_polygon(PackedVector2Array([_pt(o, s, 0.52, 0.34), _pt(o, s, 0.69, 0.34), _pt(o, s, 0.85, 0.64), _pt(o, s, 0.78, 0.90), _pt(o, s, 0.52, 0.90)]), Color(0.62, 0.48, 0.27, 0.9))
				draw_rect(Rect2(_pt(o, s, 0.30, 0.26), Vector2(s * 0.40, s * 0.08)), Color(0.42, 0.29, 0.16))
				for k in 3:
					draw_circle(_pt(o, s, 0.36 + k * 0.14, 0.18), s * 0.075, Color(0.97, 0.85, 0.42))
					draw_arc(_pt(o, s, 0.36 + k * 0.14, 0.18), s * 0.075, 0.0, TAU, 12, ink, 1.0, true)
			"materials":
				for c: Vector2 in [Vector2(0.30, 0.68), Vector2(0.70, 0.68), Vector2(0.50, 0.36)]:
					var cp := _pt(o, s, c.x, c.y)
					draw_circle(cp, s * 0.20, Color(0.46, 0.30, 0.17))
					draw_circle(cp, s * 0.16, Color(0.86, 0.66, 0.40))
					draw_arc(cp, s * 0.09, 0.0, TAU, 16, Color(0.58, 0.39, 0.21), maxf(1.0, s * 0.03), true)
					draw_circle(cp, s * 0.025, Color(0.50, 0.33, 0.18))
					draw_arc(cp, s * 0.20, 0.0, TAU, 20, ink, maxf(1.0, s * 0.05), true)
			"gold":
				_poly(o, s, [Vector2(0.04, 0.40), Vector2(0.26, 0.52), Vector2(0.74, 0.52), Vector2(0.96, 0.40), Vector2(0.82, 0.82), Vector2(0.18, 0.82)], Color(0.96, 0.74, 0.26), ink)
				var dome := _pt(o, s, 0.50, 0.50)
				draw_circle(dome, s * 0.19, Color(1.0, 0.86, 0.44))
				draw_arc(dome, s * 0.19, PI, TAU, 16, ink, maxf(1.0, s * 0.05), true)
				draw_circle(_pt(o, s, 0.44, 0.44), s * 0.05, Color(1.0, 0.97, 0.80))
				draw_rect(Rect2(_pt(o, s, 0.22, 0.62), Vector2(s * 0.56, s * 0.05)), Color(0.72, 0.52, 0.16))
			"troops":
				var pts: Array = []
				for k in 9:
					var ang := PI + PI * k / 8.0
					pts.append(Vector2(0.5 + cos(ang) * 0.32, 0.66 + sin(ang) * 0.36))
				_poly(o, s, pts, Color(0.782, 0.711, 0.597), ink)
				draw_colored_polygon(PackedVector2Array([_pt(o, s, 0.5, 0.30), _pt(o, s, 0.82, 0.66), _pt(o, s, 0.5, 0.66)]), Color(0.562, 0.511, 0.429, 0.85))
				_poly(o, s, [Vector2(0.08, 0.64), Vector2(0.92, 0.64), Vector2(0.86, 0.76), Vector2(0.14, 0.76)], Color(0.489, 0.444, 0.373), ink)
				draw_rect(Rect2(_pt(o, s, 0.46, 0.18), Vector2(s * 0.08, s * 0.14)), Color(0.90, 0.75, 0.45))
				_poly(o, s, [Vector2(0.50, 0.04), Vector2(0.62, 0.20), Vector2(0.38, 0.20)], Color(0.80, 0.22, 0.18), ink)
			_:
				draw_circle(o + Vector2(s, s) * 0.5, s * 0.3, Color(0.7, 0.7, 0.7))


## 状态小标记（程序绘制）。
class StateMark extends Control:
	var state: String = "locked"

	func _draw() -> void:
		var s := minf(size.x, size.y)
		var o := (size - Vector2(s, s)) * 0.5
		match state:
			"unlocked":
				draw_polyline(PackedVector2Array([o + Vector2(s * 0.15, s * 0.52), o + Vector2(s * 0.42, s * 0.78), o + Vector2(s * 0.88, s * 0.22)]), UIKit.COL_GOLD, maxf(2.0, s * 0.16), true)
			"available":
				draw_arc(o + Vector2(s, s) * 0.5, s * 0.36, 0.0, TAU, 20, UIKit.COL_JADE, maxf(1.5, s * 0.12), true)
				draw_circle(o + Vector2(s, s) * 0.5, s * 0.14, UIKit.COL_JADE)
			_:
				var c := Color(0.52, 0.49, 0.44)
				draw_arc(o + Vector2(s * 0.5, s * 0.42), s * 0.22, PI, TAU, 12, c, maxf(1.5, s * 0.11), true)
				draw_line(o + Vector2(s * 0.28, s * 0.42), o + Vector2(s * 0.28, s * 0.50), c, maxf(1.5, s * 0.11))
				draw_line(o + Vector2(s * 0.72, s * 0.42), o + Vector2(s * 0.72, s * 0.50), c, maxf(1.5, s * 0.11))
				draw_rect(Rect2(o + Vector2(s * 0.18, s * 0.48), Vector2(s * 0.64, s * 0.42)), c)



## 按钮表面的微高光/内阴影：木漆贴图之上再叠一层薄薄的立体感，不改变布局。
class ButtonGloss extends Control:
	var hovered: bool = false
	var pressed: bool = false

	func _draw() -> void:
		if size.x < 16.0 or size.y < 12.0:
			return
		var lift := 0.22 if hovered else 0.14
		if pressed:
			lift *= 0.45
		var w := size.x - 4.0
		draw_rect(Rect2(2, 2, w, 1), Color(1, 1, 1, lift), true)
		draw_rect(Rect2(2, size.y - 4, w, 2), Color(0, 0, 0, 0.34 if not pressed else 0.46), true)
		draw_rect(Rect2(2, 3, w, maxf(1.0, size.y * 0.16)), Color(1, 1, 1, lift * 0.32), true)
		draw_rect(Rect2(2, 2, w, size.y - 4), Color(0.86, 0.70, 0.40, 0.28 if hovered else 0.15), false, 1.0)
		var tick := 5.0
		var gold := Color(0.90, 0.76, 0.46, 0.65 if hovered else 0.38)
		for corner: Vector2 in [Vector2(4, 4), Vector2(size.x - 4, 4), Vector2(4, size.y - 4), Vector2(size.x - 4, size.y - 4)]:
			var dx := 1.0 if corner.x < size.x * 0.5 else -1.0
			var dy := 1.0 if corner.y < size.y * 0.5 else -1.0
			draw_line(corner, corner + Vector2(dx * tick, 0), gold, 1.0)
			draw_line(corner, corner + Vector2(0, dy * tick), gold, 1.0)
