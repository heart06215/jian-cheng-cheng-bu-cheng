extends Control
## 主菜单：夜色中的永昌堡城门。左侧是“开一局”的入口，右侧是会呼吸的城门剪影。
## 城门画面完全由代码绘制（无外部素材），灯笼闪烁、旗帜飘动、火星上升。


func _ready() -> void:
	UIKit.apply(self)
	AudioManager.play_music("menu")
	_build()


func _build() -> void:
	var handheld := Platform.is_handheld()
	UIKit.background(self, UIKit.COL_BG)
	# 首页背景：有 Sol 渲染的 menu_backdrop.png 就用图，否则用代码绘制的城门夜景
	var bg_path := "res://assets/ui/menu_backdrop_1080.png"
	if not ResourceLoader.exists(bg_path):
		bg_path = "res://assets/ui/menu_backdrop.png"
	if ResourceLoader.exists(bg_path):
		var pic := TextureRect.new()
		pic.texture = load(bg_path) as Texture2D
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(pic)
		UIKit.full_rect(pic)
	else:
		var art := MenuBackdrop.new()
		art.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(art)
		UIKit.full_rect(art)
	# 左侧竖向黑漆木牌（本屏唯一的重框）：菜单都在牌上，背景图保持明亮。有 Sol 的 panel_heavy 贴图就用贴图。
	var board_style := UIKit.frame_style(Color(0.105, 0.090, 0.074, 0.93), Color(0.060, 0.052, 0.043, 0.95), Color(0.56, 0.42, 0.24, 0.95), 0, 0, true)
	board_style.heavy = true
	board_style.shadow = 12.0
	board_style.inner = Color(0.79, 0.64, 0.32, 0.18)
	var board := PanelContainer.new()
	board.add_theme_stylebox_override("panel", UIKit.skin_or("panel_heavy", board_style))
	board.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(board)
	board.anchor_left = 0.0
	board.anchor_right = 0.0
	board.anchor_top = 0.0
	board.anchor_bottom = 1.0
	board.offset_left = 20 if handheld else 64
	board.offset_right = board.offset_left + (400 if handheld else 470)
	board.offset_top = 0
	board.offset_bottom = -12 if handheld else -48

	var margin := UIKit.margin(24 if handheld else 44)
	board.add_child(margin)
	var root := UIKit.vbox(10)
	margin.add_child(root)


	root.add_child(UIKit.spacer(14 if handheld else 48))
	var kicker := UIKit.label("嘉靖三十八年　温州永嘉", 13 if handheld else 16, Color(0.74, 0.68, 0.56))
	root.add_child(kicker)

	var title_row := UIKit.hbox(22)
	root.add_child(title_row)
	var title_label := UIKit.title("建城成不成", 44 if handheld else 70, Color(0.93, 0.78, 0.44))
	title_label.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	title_label.add_theme_constant_override("shadow_offset_x", 0)
	title_label.add_theme_constant_override("shadow_offset_y", 5)
	title_label.add_theme_constant_override("shadow_outline_size", 12)
	title_label.add_theme_color_override("font_outline_color", Color(0.20, 0.12, 0.04, 0.9))
	title_label.add_theme_constant_override("outline_size", 4)
	title_row.add_child(title_label)

	var subtitle := UIKit.title("抗倭守城", 20 if handheld else 26, Color(0.88, 0.84, 0.74))
	subtitle.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	subtitle.add_theme_constant_override("shadow_offset_y", 2)
	root.add_child(subtitle)

	root.add_child(UIKit.spacer(10 if handheld else 46))
	var start := UIKit.primary_button("开始游戏", _on_start, 320 if handheld else 380, 19 if handheld else 24)
	start.custom_minimum_size = Vector2(320 if handheld else 380, 42 if handheld else 60)
	start.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	root.add_child(start)
	root.add_child(UIKit.spacer(10))

	var menu := UIKit.vbox(2)
	menu.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	menu.custom_minimum_size = Vector2(320 if handheld else 380, 0)
	root.add_child(menu)
	var entries := [
		["无尽守城", func() -> void: Flow.start_endless()],
		["永昌武库", func() -> void: Flow.to_tech_tree()],
		["永昌志", _on_codex],
		["操作指南", _on_help],
		["设置", _on_settings],
		["退出", _on_quit],
	]
	var index := 0
	for entry: Array in entries:
		var b := UIKit.button(String(entry[0]), entry[1], 320 if handheld else 380)
		b.custom_minimum_size = Vector2(320 if handheld else 380, 34 if handheld else 44)
		b.add_theme_font_override("font", UIKit.title_font())
		b.add_theme_font_size_override("font_size", UIKit.fs(17 if handheld else 19))
		UIKit.press_feedback(b)
		menu.add_child(b)
		UIKit.pop_in(b, 0.35 + index * 0.06)
		index += 1

	var fill := Control.new()
	fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
	fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(fill)

	var footer := UIKit.hbox(10)
	footer.visible = not handheld
	root.add_child(footer)
	var stats := UIKit.label("功勋 %d　　最高战绩 %d%%　　出战 %d　胜 %d" % [Meta.growth_points, int(round(Meta.best_score * 100.0)), Meta.battles_played, Meta.victories], 11 if handheld else 13, Color(0.70, 0.65, 0.55))
	stats.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.8))
	stats.add_theme_constant_override("shadow_offset_y", 1)
	footer.add_child(stats)
	footer.add_child(UIKit.hspacer())
	footer.add_child(UIKit.label("v0.3.6", 11 if handheld else 13, Color(0.56, 0.52, 0.45)))

	UIKit.pop_in(kicker, 0.0)
	UIKit.pop_in(title_row, 0.05, 0.6)
	UIKit.pop_in(subtitle, 0.18)
	UIKit.pop_in(start, 0.30)
	start.grab_focus.call_deferred()


func _meta_text() -> String:
	return "可用功勋 %d ｜ 最高战绩 %d%% ｜ 出战 %d 场 / 胜 %d 场" % [
		Meta.growth_points,
		int(round(Meta.best_score * 100.0)),
		Meta.battles_played,
		Meta.victories,
	]


func _on_start() -> void:
	Flow.to_chapter_select()


func _on_codex() -> void:
	CodexPanel.open(self)


func _on_settings() -> void:
	SettingsPanel.open(self)


func _on_help() -> void:
	var handheld := Platform.is_handheld()
	var overlay := Control.new()
	add_child(overlay)
	UIKit.full_rect(overlay)
	UIKit.background(overlay, Color(0, 0, 0, 0.72))

	var center := CenterContainer.new()
	overlay.add_child(center)
	UIKit.full_rect(center)
	var panel := UIKit.styled_panel(UIKit.COL_LACQUER, Color(0.70, 0.53, 0.28, 0.9), 1, 4, 18 if handheld else 32, 12 if handheld else 26)
	center.add_child(panel)
	var box := UIKit.vbox(6 if handheld else 12)
	panel.add_child(box)
	box.add_child(UIKit.title("操作指南", 22 if handheld else 34, UIKit.COL_GOLD))
	if not handheld:
		box.add_child(UIKit.ornament(560.0, Color(0.399, 0.499, 0.659, 0.7), true))

	var keys := [
		["W A S D", "移动"],
		["鼠标", "指向决定攻击朝向"],
		["左键", "攻击"],
		["Shift", "短按闪避 / 长按疾跑"],
		["E", "释放武器技能"],
		["Tab", "切换 战略 / 英雄 模式"],
		["Esc", "战况 / 暂停"],
	]
	if handheld:
		keys = [
			["左摇杆", "移动"],
			["A", "攻击 / 弓蓄力"],
			["X", "释放武器技能"],
			["Y", "投掷火油"],
			["LB", "盾刀格挡"],
			["RB / RT", "闪避 / 按住疾跑"],
			["Back", "切换 战略 / 英雄 模式"],
			["Start", "战况 / 暂停"],
		]
	elif Platform.is_mobile():
		keys = [
			["左摇杆", "移动"],
			["攻击", "按住攻击 / 弓蓄力"],
			["技能", "释放武器技能"],
			["闪避", "闪避 / 调整站位"],
			["火油", "投掷火油"],
			["格挡", "盾刀正面减伤"],
			["战略", "切换 战略 / 英雄 模式"],
		]
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 18)
	grid.add_theme_constant_override("v_separation", 8)
	box.add_child(grid)
	for pair: Array in keys:
		var cap := UIKit.key_cap(String(pair[0]), 12 if handheld else 15)
		cap.size_flags_horizontal = Control.SIZE_SHRINK_END
		grid.add_child(cap)
		grid.add_child(UIKit.label(String(pair[1]), 13 if handheld else 17))

	box.add_child(UIKit.spacer(4))
	var text := UIKit.label(
		"战略模式：战场时间放缓至 1/4，视角拉远，主将将自动迎敌周旋，\n"
		+ "让你从容修缮城防、改造箭塔。\n"
		+ "主将重伤退场不会导致败北：可耗费粮金急召归阵，或静待伤愈重返。",
		16,
		UIKit.COL_MUTED
	)
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(600 if not handheld else 560, 0)
	box.add_child(text)
	var close := UIKit.primary_button("知道了", func() -> void: overlay.queue_free(), 200, 18)
	close.size_flags_horizontal = Control.SIZE_SHRINK_END
	box.add_child(close)
	close.grab_focus.call_deferred()


func _on_quit() -> void:
	get_tree().quit()


## 背景：夜空、月、远山、雾、城墙与门楼剪影、灯笼、旗帜、火星。
class MenuBackdrop extends Control:
	var t: float = 0.0

	func _process(delta: float) -> void:
		t += delta
		queue_redraw()

	func _draw() -> void:
		var w := size.x
		var h := size.y
		if w <= 1.0 or h <= 1.0:
			return
		# 天空渐变（左上冷、右下暖）
		draw_polygon(
			PackedVector2Array([Vector2(0, 0), Vector2(w, 0), Vector2(w, h), Vector2(0, h)]),
			PackedColorArray([Color(0.040, 0.045, 0.055), Color(0.065, 0.068, 0.080), Color(0.17, 0.10, 0.055), Color(0.085, 0.060, 0.045)])
		)
		# 月与月晕
		var moon := Vector2(w * 0.80, h * 0.21)
		for i in 7:
			draw_circle(moon, 54.0 + i * 24.0, Color(0.95, 0.85, 0.62, 0.028))
		draw_circle(moon, 44.0, Color(0.92, 0.86, 0.71))
		draw_circle(moon + Vector2(-12, -8), 9.0, Color(0.85, 0.78, 0.63))
		draw_circle(moon + Vector2(14, 10), 6.0, Color(0.86, 0.79, 0.64))
		# 远山 / 近山
		_ridge(h * 0.60, 46.0, 0.0040, 0.0110, 1.3, Color(0.095, 0.095, 0.105))
		_ridge(h * 0.67, 30.0, 0.0062, 0.0170, 2.1, Color(0.070, 0.064, 0.064))
		# 雾带
		var mist := Color(0.55, 0.48, 0.40, 0.0)
		var mist_mid := Color(0.55, 0.48, 0.40, 0.16)
		_vgrad(h * 0.60, h * 0.67, mist, mist_mid)
		_vgrad(h * 0.67, h * 0.76, mist_mid, mist)

		var ground_y := h * 0.82
		var wall_top := h * 0.70
		var wall_left := w * 0.44
		var stone := Color(0.14, 0.112, 0.090)
		var stone_dark := Color(0.105, 0.085, 0.068)
		var gold := Color(0.90, 0.70, 0.36, 0.55)
		var gx := w * 0.73

		# 城墙与垛口
		draw_rect(Rect2(wall_left, wall_top, w - wall_left, ground_y - wall_top), stone)
		var x := wall_left
		while x < w:
			draw_rect(Rect2(x, wall_top - 16.0, 22.0, 16.0), stone)
			x += 38.0
		for k in 5:
			var yy := wall_top + 16.0 + k * 18.0
			draw_line(Vector2(wall_left, yy), Vector2(w, yy), Color(0, 0, 0, 0.18), 1.0)

		# 门台
		var platform_top := h * 0.625
		draw_rect(Rect2(gx - 150.0, platform_top, 300.0, ground_y - platform_top), Color(0.155, 0.125, 0.098))
		draw_line(Vector2(gx - 150.0, platform_top), Vector2(gx + 150.0, platform_top), Color(0.30, 0.24, 0.16, 0.8), 2.0)
		# 门洞 + 暖光
		var flick := 0.85 + 0.15 * sin(t * 5.3) * sin(t * 2.1 + 0.7)
		var arch_top := h * 0.705
		draw_rect(Rect2(gx - 46.0, arch_top, 92.0, ground_y - arch_top), Color(0.035, 0.026, 0.020))
		draw_circle(Vector2(gx, arch_top), 46.0, Color(0.035, 0.026, 0.020))
		draw_rect(Rect2(gx - 34.0, arch_top + 8.0, 68.0, ground_y - arch_top - 8.0), Color(0.98, 0.56, 0.20, 0.10 * flick))
		draw_line(Vector2(gx, arch_top - 46.0), Vector2(gx, ground_y), Color(0.25, 0.16, 0.09, 0.6), 2.0)

		# 门楼下层
		var body_top := h * 0.545
		draw_rect(Rect2(gx - 112.0, body_top, 224.0, platform_top - body_top), Color(0.115, 0.088, 0.070))
		for c in 5:
			var cx := gx - 100.0 + c * 50.0
			draw_line(Vector2(cx, body_top), Vector2(cx, platform_top), Color(0.32, 0.22, 0.12, 0.8), 2.0)
		for c in 4:
			var wx := gx - 92.0 + c * 50.0
			draw_rect(Rect2(wx, body_top + 14.0, 34.0, 22.0), Color(1.0, 0.62, 0.26, 0.42 + 0.12 * flick))
		# 下层檐
		_roof(gx, body_top + 6.0, 178.0, 148.0, 40.0, gold)
		# 门楼上层
		var upper_top := h * 0.468
		draw_rect(Rect2(gx - 78.0, upper_top, 156.0, body_top - upper_top - 24.0), Color(0.115, 0.088, 0.070))
		for c in 3:
			var ux := gx - 64.0 + c * 46.0
			draw_rect(Rect2(ux, upper_top + 8.0, 36.0, 16.0), Color(1.0, 0.64, 0.28, 0.36 + 0.10 * flick))
		_roof(gx, upper_top + 4.0, 130.0, 104.0, 42.0, gold)
		# 匾额
		draw_rect(Rect2(gx - 30.0, body_top - 18.0, 60.0, 16.0), Color(0.40, 0.10, 0.07))
		draw_rect(Rect2(gx - 30.0, body_top - 18.0, 60.0, 16.0), gold, false, 1.0)

		# 灯笼
		for side: float in [-1.0, 1.0]:
			var lp := Vector2(gx + side * 128.0, platform_top + 18.0)
			var f := 0.82 + 0.18 * sin(t * 6.1 + side * 1.7)
			for g in 6:
				draw_circle(lp, 46.0 - g * 7.0, Color(1.0, 0.55, 0.20, 0.035 * f))
			draw_line(lp + Vector2(0, -20), lp + Vector2(0, -8), Color(0.2, 0.14, 0.08), 2.0)
			draw_rect(Rect2(lp.x - 8.0, lp.y - 9.0, 16.0, 20.0), Color(0.78, 0.20, 0.12))
			draw_rect(Rect2(lp.x - 5.0, lp.y - 6.0, 10.0, 14.0), Color(1.0, 0.70, 0.35, 0.65 * f))

		# 旗帜
		for pole_x: float in [gx - 250.0, gx + 236.0, gx + 400.0]:
			_banner(pole_x, wall_top - 16.0)

		# 地面与门前光池
		draw_rect(Rect2(0, ground_y, w, h - ground_y), Color(0.055, 0.042, 0.034))
		draw_set_transform(Vector2(gx, ground_y + 6.0), 0.0, Vector2(3.2, 0.5))
		for g in 5:
			draw_circle(Vector2.ZERO, 70.0 - g * 12.0, Color(1.0, 0.58, 0.24, 0.035 * flick))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

		# 火星
		for i in 28:
			var speed := 16.0 + float(i % 5) * 7.0
			var px := w * 0.42 + fmod(float(i) * 137.3 + sin(t * 0.6 + i) * 18.0, w * 0.58)
			var travel := fmod(t * speed + float(i) * 53.0, h * 0.62)
			var py := ground_y - travel
			var a := clampf(1.0 - travel / (h * 0.62), 0.0, 1.0) * 0.55
			draw_circle(Vector2(px, py), 1.4 + float(i % 3) * 0.5, Color(1.0, 0.66, 0.30, a))

		# 帝国时代式左侧菜单立柱：深蓝半透明 + 右缘金线与冷色细线，保证文字可读
		var col_w := w * 0.40
		var navy := Color(0.030, 0.045, 0.075, 0.84)
		var navy0 := Color(0.030, 0.045, 0.075, 0.0)
		draw_rect(Rect2(0, 0, col_w, h), navy)
		draw_polygon(
			PackedVector2Array([Vector2(col_w, 0), Vector2(col_w + 180.0, 0), Vector2(col_w + 180.0, h), Vector2(col_w, h)]),
			PackedColorArray([Color(0.030, 0.045, 0.075, 0.45), navy0, navy0, Color(0.030, 0.045, 0.075, 0.45)])
		)
		draw_line(Vector2(col_w, 0), Vector2(col_w, h), Color(0.90, 0.75, 0.45, 0.55), 1.0)
		draw_line(Vector2(col_w + 4.0, 0), Vector2(col_w + 4.0, h), Color(0.36, 0.46, 0.60, 0.35), 1.0)

	func _ridge(base: float, amp: float, f1: float, f2: float, phase: float, color: Color) -> void:
		var w := size.x
		var h := size.y
		var pts := PackedVector2Array()
		pts.append(Vector2(0, h))
		var x := 0.0
		while x <= w + 40.0:
			var y := base - (sin(x * f1 + phase) * amp + sin(x * f2 + phase * 2.0) * amp * 0.45 + amp * 0.6)
			pts.append(Vector2(x, y))
			x += 36.0
		pts.append(Vector2(w + 40.0, h))
		draw_colored_polygon(pts, color)

	func _vgrad(y0: float, y1: float, c0: Color, c1: Color) -> void:
		var w := size.x
		draw_polygon(
			PackedVector2Array([Vector2(0, y0), Vector2(w, y0), Vector2(w, y1), Vector2(0, y1)]),
			PackedColorArray([c0, c0, c1, c1])
		)

	## 歇山顶剪影：两端起翘，底边描金。
	func _roof(cx: float, eave_y: float, tip: float, half: float, height: float, gold: Color) -> void:
		var roof := Color(0.055, 0.045, 0.040)
		var pts := PackedVector2Array([
			Vector2(cx - tip, eave_y - 12.0),
			Vector2(cx - half, eave_y),
			Vector2(cx + half, eave_y),
			Vector2(cx + tip, eave_y - 12.0),
			Vector2(cx + half * 0.62, eave_y - height),
			Vector2(cx - half * 0.62, eave_y - height),
		])
		draw_colored_polygon(pts, roof)
		draw_polyline(PackedVector2Array([
			Vector2(cx - tip, eave_y - 12.0), Vector2(cx - half, eave_y),
			Vector2(cx + half, eave_y), Vector2(cx + tip, eave_y - 12.0),
		]), gold, 2.0)
		var ridge_y := eave_y - height
		draw_line(Vector2(cx - half * 0.62, ridge_y), Vector2(cx + half * 0.62, ridge_y), gold, 2.0)
		for side: float in [-1.0, 1.0]:
			var rx := cx + side * half * 0.62
			draw_colored_polygon(PackedVector2Array([
				Vector2(rx, ridge_y), Vector2(rx + side * 10.0, ridge_y - 10.0), Vector2(rx - side * 2.0, ridge_y - 4.0),
			]), gold)

	func _banner(pole_x: float, base_y: float) -> void:
		var top := base_y - 120.0
		draw_line(Vector2(pole_x, base_y), Vector2(pole_x, top - 6.0), Color(0.22, 0.16, 0.10), 3.0)
		var upper := PackedVector2Array()
		var lower := PackedVector2Array()
		for j in 6:
			var fx := pole_x + 2.0 + j * 13.0
			var wave := sin(t * 2.3 + pole_x * 0.01 + j * 0.85) * 3.2 * (float(j) / 5.0)
			upper.append(Vector2(fx, top + wave))
			lower.append(Vector2(fx, top + 56.0 + wave * 1.3 - float(j) * 1.2))
		var pts := PackedVector2Array()
		for p in upper:
			pts.append(p)
		for k in range(lower.size() - 1, -1, -1):
			pts.append(lower[k])
		draw_colored_polygon(pts, Color(0.60, 0.15, 0.10, 0.92))
		draw_polyline(upper, Color(0.92, 0.70, 0.36, 0.6), 1.5)
