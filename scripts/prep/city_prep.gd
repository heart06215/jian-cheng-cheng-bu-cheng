extends Node3D
## 3D 城池备战：在永昌堡城内点击建筑经营，而不是在文字表格里操作。
## 只保留“升级建筑”，不加入建造/摆放；战斗前仍不限时。
## 呈现层：建筑头顶是“匾额”而不是调试光圈；悬停高亮 + 地面光环 + 建筑灯；
## 右侧是建筑卷宗面板；镜头可滚轮缩放、Q/E 或右键拖动环视（仅改变观看角度，不影响玩法）。

const SPEEDS := [1.0, 4.0, 8.0]
const MARKER_COLOR := Color(0.95, 0.72, 0.28)
const PIVOT := Vector3(0, 3, -35)
const CAM_DIST_MIN := 44.0
const CAM_DIST_MAX := 78.0
const CAM_YAW_RANGE := 0.9

const BUILDINGS := {
	"farm": {"glyph": "粮", "name": "农田/渔港", "role": "征收粮草 · 募兵与养军之本", "color": Color(0.62, 0.84, 0.46)},
	"logging": {"glyph": "材", "name": "伐木场", "role": "采运建材 · 筑墙与造塔之基", "color": Color(0.84, 0.62, 0.40)},
	"trade": {"glyph": "金", "name": "市集", "role": "筹措军饷 · 改建与急召之资", "color": Color(0.98, 0.80, 0.38)},
	"barracks": {"glyph": "兵", "name": "兵营", "role": "招募与操练 · 开战后不可补兵", "color": Color(0.92, 0.46, 0.36)},
	"armory": {"glyph": "铁", "name": "铁匠铺", "role": "主武器 · 本局择定不改", "color": Color(0.98, 0.58, 0.30)},
	"wall": {"glyph": "门", "name": "城门 / 城墙", "role": "城墙等级 · 土 → 木 → 石", "color": Color(0.87, 0.791, 0.665)},
	"city_hall": {"glyph": "祠", "name": "宗祠 / 主城", "role": "宗祠议事 · 择定战前战法", "color": Color(0.778, 0.708, 0.594)},
}
const TOWER_INFO := {"glyph": "塔", "role": "防御塔 · 塔身土/木/石 · 塔械弓箭/弩箭/大炮", "color": Color(0.773, 0.703, 0.59)}

var fort: FortBuilder
var camera: Camera3D
var ui_root: Control
var resource_label: Label
var rate_label: Label
var hint_label: Label
var context_panel: PanelContainer = null
var context_box: VBoxContainer
var context_scroll: ScrollContainer = null
var context_id: String = ""
var _context_scroll_y: int = 0
var tower_visuals: Dictionary = {}
var toast_panel: PanelContainer
var toast_label: Label
var toast_left: float = 0.0
var speed_mult: float = 4.0
var refresh_timer: float = 0.0
var prep_cards_taken: int = 0
var modal_open: bool = false
## 本局是否真正招过兵：新手教学按“实际招募”打勾，而不是按已有初始兵力。
var _recruited_this_run: bool = false
## 新手教学要求的最低招募数；5 人阵容在 ch01 会守不住（数值试玩验证）。
var _recruited_this_run_count: int = 0
const TUTORIAL_MIN_RECRUITS := 18
var markers: Array[Area3D] = []
var selected_id: String = ""
var hovered_id: String = ""
var marker_fx: Dictionary = {}
var muster_ground: Node3D = null
var muster_units: Array[Node3D] = []
var muster_signature: String = ""
var res_badges: Dictionary = {}
var rate_labels: Dictionary = {}
var troop_label: Label
var prep_button: Button
var start_button: Button
var speed_buttons: Array[Button] = []
var _time: float = 0.0
var guide_panel: PanelContainer = null
var guide_labels: Array[Label] = []
var guide_action_button: Button = null
var guide_hint_label: Label = null
var _confirming_start: bool = false

var cam_yaw: float = 0.0
var cam_yaw_target: float = 0.0
var cam_yaw_home: float = 0.0
var cam_pitch: float = 0.0
var cam_pitch_target: float = 0.0
var cam_pitch_home: float = 0.0
var cam_dist: float = 60.0
var cam_dist_target: float = 60.0
var pivot: Vector3 = PIVOT
var pivot_target: Vector3 = PIVOT


func _ready() -> void:
	if not Run.started:
		Flow.to_chapter_select.call_deferred()
		return
	AudioManager.play_music("prep")
	if not Meta.qa_mode:
		Economy.apply_auto_event()
	_setup_environment()
	_setup_city()
	_setup_camera()
	_setup_ui()
	_build_markers()
	_refresh()
	if not Meta.qa_mode and not Meta.has_flag("chapter_intro_" + Run.chapter_id):
		_show_intro(true)
	elif not Meta.qa_mode and not Run.weapon_picked:
		if bool(Run.chapter.get("tutorial", false)) and not Meta.has_flag("tutorial_prep_seen"):
			_show_tutorial_panel()
		else:
			_show_weapon_picker()


func _exit_tree() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


# ---------------------------------------------------------------- 场景与镜头

func _setup_environment() -> void:
	var preset: Dictionary = LightingPreset.for_time(Run.time_of_day)
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = preset.sky_top
	sky_material.sky_horizon_color = preset.sky_horizon
	sky_material.sky_curve = 0.12
	sky_material.ground_bottom_color = preset.ground_bottom
	sky_material.ground_horizon_color = preset.ground_horizon
	var sky := Sky.new()
	sky.sky_material = sky_material
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = preset.ambient
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = preset.exposure
	var low_quality := Meta.quality == "low"
	env.glow_enabled = not low_quality
	env.glow_intensity = preset.glow_intensity
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = preset.glow_threshold
	env.fog_enabled = true
	env.fog_light_color = preset.fog_color
	env.fog_density = preset.fog_density
	env.adjustment_enabled = true
	env.adjustment_saturation = preset.saturation
	env.adjustment_contrast = preset.contrast
	world_env.environment = env
	add_child(world_env)
	if Meta.quality == "high" and not Platform.is_mobile():
		get_viewport().msaa_3d = Viewport.MSAA_2X

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = preset.sun_rotation
	sun.light_color = preset.sun_color
	sun.light_energy = preset.sun_energy
	sun.shadow_enabled = Meta.quality == "high"
	add_child(sun)
	var fill := DirectionalLight3D.new()
	fill.rotation_degrees = Vector3(-30.0, 140.0, 0.0)
	fill.light_color = preset.fill_color
	fill.light_energy = preset.fill_energy
	fill.shadow_enabled = false
	add_child(fill)


func _setup_city() -> void:
	fort = FortBuilder.new()
	fort.name = "City"
	add_child(fort)
	fort.build()
	_build_muster_ground()


func _setup_camera() -> void:
	camera = Camera3D.new()
	camera.fov = 42.0
	camera.current = true
	add_child(camera)
	# 从河岸一侧正面看城：城门在上方、河在下方，城外只留一条边。
	var offset := Vector3(0, 29, -45)
	cam_dist = offset.length()
	cam_dist_target = cam_dist
	cam_pitch = asin(offset.y / cam_dist)
	cam_pitch_target = cam_pitch
	cam_pitch_home = cam_pitch
	cam_yaw = atan2(offset.x, offset.z)
	cam_yaw_target = cam_yaw
	cam_yaw_home = cam_yaw
	_apply_camera()
	# 轻微远景虚化，制造“沙盘”感；近处建筑保持清晰。
	var attrs := CameraAttributesPractical.new()
	attrs.dof_blur_far_enabled = true
	attrs.dof_blur_far_distance = 92.0
	attrs.dof_blur_far_transition = 40.0
	attrs.dof_blur_amount = 0.05
	camera.attributes = attrs


func _apply_camera() -> void:
	if camera == null:
		return
	var dir := Vector3(sin(cam_yaw) * cos(cam_pitch), sin(cam_pitch), cos(cam_yaw) * cos(cam_pitch))
	camera.position = pivot + dir * cam_dist
	camera.look_at(pivot, Vector3.UP)


# ---------------------------------------------------------------- UI

func _setup_ui() -> void:
	var handheld := Platform.is_handheld()
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	ui_root = Control.new()
	ui_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ui_root)
	UIKit.full_rect(ui_root)
	UIKit.apply(ui_root)

	# 顶栏：章节名 | 资源徽记 | 速度 | 功能 | 开始决战
	var top_style := UIKit.style(Color(0.05, 0.046, 0.038, 0.90), Color(0.516, 0.469, 0.394, 0.75), 0, 0, 10 if handheld else 22, 6 if handheld else 12)
	top_style.border_width_bottom = 1
	var top := PanelContainer.new()
	top.add_theme_stylebox_override("panel", top_style)
	top.mouse_filter = Control.MOUSE_FILTER_STOP
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_bottom = 66 if handheld else 88
	ui_root.add_child(top)
	var row := UIKit.hbox(10 if handheld else 18)
	top.add_child(row)

	var title_box := UIKit.vbox(0)
	row.add_child(title_box)
	title_box.add_child(UIKit.title(String(Run.chapter.get("name", "永昌堡")), 18 if handheld else 26, UIKit.COL_GOLD))
	if not handheld:
		title_box.add_child(UIKit.label("战前备守 · 从容筹备", 13, UIKit.COL_MUTED))

	if not handheld:
		row.add_child(_vline())

	var res_row := UIKit.hbox(10 if handheld else 22)
	res_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(res_row)
	for key: String in ["food", "materials", "gold"]:
		var col := UIKit.vbox(0)
		res_row.add_child(col)
		var badge := UIKit.res_badge(key, 15 if handheld else 20)
		col.add_child(badge)
		res_badges[key] = badge.get_meta("value_label")
		var rl := UIKit.label("", 11, UIKit.COL_MUTED)
		rl.visible = not handheld
		col.add_child(rl)
		rate_labels[key] = rl
	var troop_col := UIKit.vbox(0)
	res_row.add_child(troop_col)
	var troop_row := UIKit.hbox(6)
	troop_col.add_child(troop_row)
	troop_row.add_child(UIKit.res_icon("troops", 22 if handheld else 28))
	troop_label = UIKit.label("", 15 if handheld else 20)
	troop_row.add_child(troop_label)
	rate_label = UIKit.label("", 11, UIKit.COL_MUTED)
	rate_label.visible = not handheld
	troop_col.add_child(rate_label)
	resource_label = troop_label

	row.add_child(UIKit.hspacer())

	if not handheld:
		var claim_box := UIKit.vbox(2)
		claim_box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(claim_box)
		claim_box.add_child(UIKit.label("本局物资", 12, UIKit.COL_MUTED))
		claim_box.add_child(UIKit.label("各处产业可征收一次", 13, UIKit.COL_GOLD))
		row.add_child(_vline())
	prep_button = UIKit.ghost_button("整军议事", _open_prep_cards, 0, 13 if handheld else 16)
	prep_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(prep_button)
	start_button = UIKit.primary_button("开始决战  ›", _start_battle, 180, 16 if handheld else 20)
	start_button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	start_button.custom_minimum_size = Vector2(180 if handheld else 180, 42 if handheld else 50)
	if Platform.is_gamepad_mode():
		start_button.grab_focus.call_deferred()
	row.add_child(start_button)

	# 天灾减产徽标：常驻、不弹窗打断。
	if Economy.active_event_text != "":
		var badge := UIKit.styled_panel(Color(0.12, 0.07, 0.05, 0.92), Color(0.74, 0.27, 0.21, 0.8), 1, 4, 14, 6)
		badge.mouse_filter = Control.MOUSE_FILTER_PASS
		badge.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		badge.offset_left = 24
		badge.offset_top = 100
		badge.offset_right = 24
		badge.tooltip_text = Economy.active_event_detail
		ui_root.add_child(badge)
		badge.add_child(UIKit.label("⚠ " + Economy.active_event_text, 13, UIKit.COL_GOLD))

	# 第 1 章轻量引导：只在教程关出现，可按“下一步”直接跳到对应建筑。
	if bool(Run.chapter.get("tutorial", false)) and not Meta.qa_mode:
		guide_panel = UIKit.styled_panel(Color(0.06, 0.055, 0.045, 0.94), Color(0.62, 0.50, 0.28, 0.75), 1, 4, 14, 8)
		guide_panel.mouse_filter = Control.MOUSE_FILTER_PASS
		guide_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
		guide_panel.offset_left = 24
		guide_panel.offset_top = 142
		guide_panel.offset_right = 318
		guide_panel.offset_bottom = 360
		ui_root.add_child(guide_panel)
		var g := UIKit.vbox(4)
		guide_panel.add_child(g)
		g.add_child(UIKit.label("首战备守指引", 13, UIKit.COL_GOLD))
		for text: String in ["选定趁手兵器", "征收三处产业物资", "招募前排与弓铳", "加固城门或塔位", "开始决战"]:
			var line := UIKit.label("○ " + text, 12, UIKit.COL_MUTED)
			guide_labels.append(line)
			g.add_child(line)
		guide_hint_label = UIKit.label("", 12, Color(0.94, 0.84, 0.62))
		guide_hint_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		g.add_child(guide_hint_label)
		guide_action_button = UIKit.primary_button("下一步", _guide_next, 0, 14)
		guide_action_button.custom_minimum_size = Vector2(0, 36)
		guide_action_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(guide_action_button)

	# 左下角：次级入口
	var side_style := UIKit.style(Color(0.045, 0.041, 0.034, 0.72), Color(0.516, 0.469, 0.394, 0.35), 1, 4, 6, 6)
	var side := PanelContainer.new()
	side.add_theme_stylebox_override("panel", side_style)
	side.mouse_filter = Control.MOUSE_FILTER_STOP
	side.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	side.grow_vertical = Control.GROW_DIRECTION_BEGIN
	side.offset_left = 12 if handheld else 20
	side.offset_top = -54 if handheld else -64
	side.offset_bottom = -10 if handheld else -18
	ui_root.add_child(side)
	var side_row := UIKit.hbox(0)
	side.add_child(side_row)
	side_row.add_child(UIKit.ghost_button("战役纪事", _show_intro, 0, 12 if handheld else 15))
	if bool(Run.chapter.get("tutorial", false)):
		side_row.add_child(UIKit.ghost_button("首战指引", _show_tutorial_panel, 0, 12 if handheld else 15))
	side_row.add_child(UIKit.ghost_button("永昌志", func() -> void: CodexPanel.open(ui_root), 0, 12 if handheld else 15))
	side_row.add_child(UIKit.ghost_button("返回章节", func() -> void: Flow.to_chapter_select(), 0, 12 if handheld else 15))

	# 底部操作提示
	var hint_panel := UIKit.styled_panel(Color(0.045, 0.041, 0.034, 0.72), Color(0.516, 0.469, 0.394, 0.4), 1, 14, 16, 6)
	hint_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hint_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	hint_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	hint_panel.offset_top = -60
	hint_panel.offset_bottom = -18
	hint_panel.visible = not handheld
	ui_root.add_child(hint_panel)
	hint_label = UIKit.label("", 14, Color(0.90, 0.82, 0.66))
	hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint_panel.add_child(hint_label)
	_set_hint_default()

	toast_panel = UIKit.styled_panel(Color(0.081, 0.074, 0.062, 0.92), UIKit.COL_GOLD, 1, 16, 20, 8)
	toast_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	toast_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	toast_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
	toast_panel.offset_top = -112
	toast_panel.offset_bottom = -70
	toast_panel.visible = false
	ui_root.add_child(toast_panel)
	toast_label = UIKit.label("", 16, UIKit.COL_GOLD)
	toast_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_panel.add_child(toast_label)


func _vline() -> Control:
	var line := ColorRect.new()
	line.color = Color(0.516, 0.469, 0.394, 0.35)
	line.custom_minimum_size = Vector2(1, 46)
	line.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


func _set_hint_default() -> void:
	if hint_label != null:
		if guide_panel != null and bool(Run.chapter.get("tutorial", false)):
			hint_label.text = "按左侧指引逐项整备　　右键拖动环视　　滚轮缩放"
		else:
			hint_label.text = "右键拖动环视　　滚轮缩放　　F 复位"


# ---------------------------------------------------------------- 建筑标识

func _build_markers() -> void:
	# 2026-11-23 新布局：与 FortBuilder._build_city() 及 Astra 文档 §3.2.1 落位表一致。
	_add_marker("farm", Vector3(-22, 0, -45.5))
	_add_marker("logging", Vector3(24.5, 0, -45))
	_add_marker("trade", Vector3(15.5, 0, -38.5))
	_add_marker("barracks", Vector3(-20, 0, -26.5))
	_add_marker("armory", Vector3(17, 0, -26.5))
	_add_marker("wall", Vector3(0, 0, -19.2))
	_add_marker("city_hall", Vector3(0, 0, -42))
	for i in fort.tower_positions.size():
		_add_marker("tower_%d" % i, fort.tower_positions[i])
	_refresh_tower_visuals()


## 备战城池里也要显示已建塔的模型；它只做展示，不运行 TowerSlot 战斗逻辑。
func _refresh_tower_visuals() -> void:
	for index: int in tower_visuals.keys():
		var old: Variant = tower_visuals[index]
		if old != null and is_instance_valid(old):
			(old as Node).queue_free()
	tower_visuals.clear()
	if fort == null:
		return
	for index in Run.tower_slots.size():
		_refresh_tower_visual(index)


func _refresh_tower_visual(index: int) -> void:
	if tower_visuals.has(index):
		var old: Variant = tower_visuals[index]
		if old != null and is_instance_valid(old):
			(old as Node).queue_free()
		tower_visuals.erase(index)
	if fort == null or index < 0 or index >= fort.tower_positions.size() or not Run.tower_built(index):
		return
	var type_id := Run.tower_attack(index)
	var cfg: Dictionary = Content.tower(type_id)
	if cfg.is_empty():
		return
	var model_path := String(cfg.get("model_path", ""))
	var variant := model_path.get_basename() + "_" + Run.tower_defense(index) + ".glb"
	if ResourceLoader.exists(variant):
		model_path = variant
	if model_path == "" or not ResourceLoader.exists(model_path):
		return
	var model := VoxelModel.new()
	add_child(model)
	model.position = fort.tower_positions[index]
	var lod1_path := model_path.get_basename() + "_lod1.glb"
	if not ResourceLoader.exists(lod1_path):
		lod1_path = ""
	if not model.setup(model_path, lod1_path, Platform.is_mobile() and Meta.quality == "low"):
		model.queue_free()
		return
	tower_visuals[index] = model


func _info(prep_id: String) -> Dictionary:
	if prep_id.begins_with("tower_"):
		var info: Dictionary = TOWER_INFO.duplicate()
		info["name"] = "塔位 %d" % (int(prep_id.trim_prefix("tower_")) + 1)
		return info
	return BUILDINGS.get(prep_id, {"glyph": "·", "name": prep_id, "role": "", "color": MARKER_COLOR})


func _plaque_text(prep_id: String) -> String:
	var info := _info(prep_id)
	var text := String(info.get("name", prep_id))
	if prep_id in ["farm", "logging", "trade"]:
		text += "  Lv.%d" % int(Economy.levels.get(prep_id, 0))
		var resource_key := String(Content.industry(prep_id).get("resource", ""))
		if Economy.has_uncollected_resource(resource_key):
			text += "  · 可收"
		else:
			text += "  +%d" % int(round(Economy.collected_amount_for_resource(resource_key)))
	elif prep_id.begins_with("tower_"):
		var index := int(prep_id.trim_prefix("tower_"))
		if index >= 0 and index < Run.tower_slots.size():
			if Run.tower_built(index):
				text = "塔%d · %s·%s" % [
					index + 1,
					Run.tower_attack_label(Run.tower_attack(index)),
					Run.tower_defense_label(Run.tower_defense(index)),
				]
			else:
				text = "空塔基"
	return text


func _text_units(text: String) -> float:
	var units := 0.0
	for i in text.length():
		units += 0.56 if text.unicode_at(i) < 128 else 1.0
	return units


func _add_marker(prep_id: String, pos: Vector3) -> void:
	var info := _info(prep_id)
	var color: Color = info.get("color", MARKER_COLOR)
	var is_tower := prep_id.begins_with("tower_")

	var area := Area3D.new()
	area.position = pos
	area.collision_layer = 1
	area.collision_mask = 0
	area.set_meta("prep_id", prep_id)
	add_child(area)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(4.6, 5.0, 4.6)
	shape.shape = box
	shape.position.y = 2.4
	area.add_child(shape)

	# 地面光环：只在悬停/选中时明显。
	var ring := MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 2.0 if is_tower else 3.05
	ring_mesh.outer_radius = 2.25 if is_tower else 3.35
	ring_mesh.rings = 4
	ring_mesh.ring_segments = 48
	ring.mesh = ring_mesh
	var ring_mat := StandardMaterial3D.new()
	ring_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	ring_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ring_mat.albedo_color = Color(color.r, color.g, color.b, 0.0)
	ring.material_override = ring_mat
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position.y = 0.14
	area.add_child(ring)

	# 建筑灯：给每类建筑一个可辨识的色温（地标感），选中时增强。
	var light := OmniLight3D.new()
	light.light_color = color.lerp(Color(1.0, 0.72, 0.42), 0.35)
	light.light_energy = 0.55
	light.omni_range = 7.5
	light.shadow_enabled = false
	light.position = Vector3(0, 3.2, -1.2)
	area.add_child(light)

	# 匾额：深色底牌 + 文字，替代原来的光圈与小字。
	var text := _plaque_text(prep_id)
	var plaque_y := 4.2 if is_tower else 6.3
	var plaque := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(0.75 + _text_units(text) * 0.36, 0.78)
	plaque.mesh = quad
	var plaque_mat := StandardMaterial3D.new()
	plaque_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	plaque_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	plaque_mat.albedo_color = Color(0.034, 0.048, 0.075, 0.80)
	plaque_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	plaque_mat.no_depth_test = true
	plaque_mat.render_priority = 1
	plaque.material_override = plaque_mat
	plaque.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	plaque.position.y = plaque_y
	area.add_child(plaque)

	var stripe := MeshInstance3D.new()
	var stripe_quad := QuadMesh.new()
	stripe_quad.size = Vector2(quad.size.x, 0.07)
	stripe.mesh = stripe_quad
	var stripe_mat := StandardMaterial3D.new()
	stripe_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	stripe_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	stripe_mat.albedo_color = Color(color.r, color.g, color.b, 0.85)
	stripe_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	stripe_mat.no_depth_test = true
	stripe_mat.render_priority = 2
	stripe.material_override = stripe_mat
	stripe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stripe.position.y = plaque_y - 0.42
	area.add_child(stripe)

	var label := Label3D.new()
	label.text = text
	label.font = UIKit.font()
	label.font_size = 44 if Platform.is_handheld() else 36
	label.pixel_size = 0.0125 if Platform.is_handheld() else 0.0105
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.render_priority = 3
	label.outline_size = 0
	label.modulate = Color(0.96, 0.92, 0.84)
	label.position.y = plaque_y
	area.add_child(label)

	var outline := _make_hover_outline(prep_id, color)
	area.add_child(outline)

	markers.append(area)
	marker_fx[prep_id] = {
		"ring": ring, "ring_mat": ring_mat, "light": light, "plaque": plaque, "quad": quad,
		"plaque_mat": plaque_mat, "stripe_quad": stripe_quad, "stripe_mat": stripe_mat,
		"stripe_node": stripe, "label": label, "color": color, "base_width": quad.size.x, "plaque_y": plaque_y,
		"outline": outline, "outline_mat": outline.get_meta("outline_mat"),
	}


func _outline_size(prep_id: String) -> Vector3:
	if prep_id == "farm":
		return Vector3(13.0, 3.6, 8.0)
	if prep_id == "logging":
		return Vector3(9.0, 3.4, 6.5)
	if prep_id == "trade":
		return Vector3(10.5, 3.0, 6.5)
	if prep_id == "barracks":
		return Vector3(11.0, 4.6, 8.0)
	if prep_id == "armory":
		return Vector3(8.0, 4.2, 7.0)
	if prep_id == "wall":
		return Vector3(10.5, 7.2, 4.5)
	if prep_id.begins_with("tower_"):
		return Vector3(4.0, 7.0, 4.0)
	return Vector3(6.0, 3.0, 6.0)


func _make_hover_outline(prep_id: String, color: Color) -> Node3D:
	var root := Node3D.new()
	root.visible = false
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	material.albedo_color = Color(color.r, color.g, color.b, 0.0)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 0.9
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	root.set_meta("outline_mat", material)
	var dims := _outline_size(prep_id)
	var w := dims.x
	var h := dims.y
	var d := dims.z
	var t := 0.052
	# 12 条发光边：不遮挡建筑本体，只在悬停时勾出轮廓。
	var edges := [
		[Vector3(-w * 0.5, 0, -d * 0.5), Vector3(w, t, t)],
		[Vector3(w * 0.5, 0, -d * 0.5), Vector3(t, t, d)],
		[Vector3(-w * 0.5, 0, d * 0.5), Vector3(t, t, d)],
		[Vector3(w * 0.5, 0, d * 0.5), Vector3(w, t, t)],
		[Vector3(-w * 0.5, h, -d * 0.5), Vector3(w, t, t)],
		[Vector3(w * 0.5, h, -d * 0.5), Vector3(t, t, d)],
		[Vector3(-w * 0.5, h, d * 0.5), Vector3(t, t, d)],
		[Vector3(w * 0.5, h, d * 0.5), Vector3(w, t, t)],
	]
	for x: float in [-w * 0.5, w * 0.5]:
		for z: float in [-d * 0.5, d * 0.5]:
			edges.append([Vector3(x, h * 0.5, z), Vector3(t, h, t)])
	for edge: Array in edges:
		var mesh := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = edge[1]
		mesh.mesh = box
		mesh.position = edge[0]
		mesh.material_override = material
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mesh)
	return root


func _update_marker_fx(delta: float) -> void:
	for prep_id: String in marker_fx.keys():
		var fx: Dictionary = marker_fx[prep_id]
		var color: Color = fx["color"]
		var is_sel := prep_id == selected_id
		var is_hover := prep_id == hovered_id
		var target_alpha := 0.0
		if is_sel:
			target_alpha = 0.75 + 0.2 * sin(_time * 4.0)
		elif is_hover:
			target_alpha = 0.6
		var ring_mat: StandardMaterial3D = fx["ring_mat"]
		var a := lerpf(ring_mat.albedo_color.a, target_alpha, 1.0 - exp(-delta * 10.0))
		ring_mat.albedo_color = Color(color.r * 1.3, color.g * 1.3, color.b * 1.3, a)
		var ring: MeshInstance3D = fx["ring"]
		var s := 1.0 + (0.05 * sin(_time * 4.0) if is_sel else 0.0)
		ring.scale = Vector3(s, 1.0, s)
		var light: OmniLight3D = fx["light"]
		light.light_energy = lerpf(light.light_energy, 2.4 if is_sel else (1.5 if is_hover else 0.55), 1.0 - exp(-delta * 8.0))
		var plaque_mat: StandardMaterial3D = fx["plaque_mat"]
		if is_sel or is_hover:
			plaque_mat.albedo_color = Color(color.r * 0.28, color.g * 0.22, color.b * 0.16, 0.92)
		else:
			plaque_mat.albedo_color = Color(0.034, 0.048, 0.075, 0.80)
		# 建筑名称常态显示；悬停时才勾出建筑轮廓微光。
		var label: Label3D = fx["label"]
		var plaque: MeshInstance3D = fx["plaque"]
		var show_label := true
		label.visible = show_label
		plaque.visible = show_label
		var stripe_node: MeshInstance3D = fx.get("stripe_node")
		if stripe_node != null:
			stripe_node.visible = show_label
		var outline: Node3D = fx.get("outline")
		var outline_mat: StandardMaterial3D = fx.get("outline_mat")
		if outline != null and outline_mat != null:
			var outline_target := 0.76 if is_sel else (0.42 if is_hover else 0.0)
			var outline_alpha := lerpf(outline_mat.albedo_color.a, outline_target, 1.0 - exp(-delta * 14.0))
			outline_mat.albedo_color = Color(color.r, color.g, color.b, outline_alpha)
			outline_mat.emission_energy_multiplier = 0.9 if outline_alpha > 0.02 else 0.0
			outline.visible = outline_alpha > 0.01
		if not show_label:
			continue
		var dist := camera.global_position.distance_to(label.global_position)
		var label_scale := clampf(1.95 * dist / 60.0, 1.45, 3.4)
		label.pixel_size = 0.0105 * label_scale
		var base_width := float(fx.get("base_width", 1.0))
		var quad: QuadMesh = fx["quad"]
		quad.size = Vector2(base_width * label_scale, 0.78 * label_scale)
		var stripe_quad: QuadMesh = fx["stripe_quad"]
		stripe_quad.size = Vector2(quad.size.x, 0.07 * label_scale)
		label.modulate = Color(1.0, 0.95, 0.80) if (is_sel or is_hover) else Color(0.966, 0.879, 0.738)


func _refresh_plaques() -> void:
	for prep_id: String in marker_fx.keys():
		var fx: Dictionary = marker_fx[prep_id]
		var label: Label3D = fx["label"]
		var text := _plaque_text(prep_id)
		if label.text != text:
			label.text = text
			fx["base_width"] = 0.75 + _text_units(text) * 0.36
			var quad: QuadMesh = fx["quad"]
			quad.size = Vector2(float(fx["base_width"]), 0.78)
			var stripe_quad: QuadMesh = fx["stripe_quad"]
			stripe_quad.size = Vector2(quad.size.x, 0.07)


# ---------------------------------------------------------------- 输入

func _pick(screen_pos: Vector2) -> String:
	if camera == null:
		return ""
	var from := camera.project_ray_origin(screen_pos)
	var to := from + camera.project_ray_normal(screen_pos) * 260.0
	var query := PhysicsRayQueryParameters3D.create(from, to)
	query.collide_with_areas = true
	query.collide_with_bodies = false
	query.collision_mask = 1
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		var collider: Variant = hit.get("collider")
		if collider is Area3D and collider.has_meta("prep_id"):
			return String(collider.get_meta("prep_id"))
	# 兜底：点匾额/建筑轮廓附近也能选中，避免玩家点不到。
	var best_id := ""
	var best_distance := 78.0
	for area: Area3D in markers:
		if not is_instance_valid(area):
			continue
		var screen := camera.unproject_position(area.global_position + Vector3(0, 3.2, 0))
		if camera.is_position_behind(area.global_position + Vector3(0, 3.2, 0)):
			continue
		var distance := screen.distance_to(screen_pos)
		if distance < best_distance:
			best_distance = distance
			best_id = String(area.get_meta("prep_id", ""))
	return best_id


func _unhandled_input(event: InputEvent) -> void:
	if modal_open:
		return
	if event is InputEventScreenTouch and event.pressed:
		var touch := event as InputEventScreenTouch
		var picked_touch := _pick(touch.position)
		if picked_touch != "":
			AudioManager.play_sfx("ui_click", -18.0)
			if picked_touch.begins_with("tower_"):
				_focus_on(picked_touch)
			else:
				_reset_view()
				_open_context(picked_touch)
			get_viewport().set_input_as_handled()
		elif _context_open():
			_close_context()
		return
	if event is InputEventMouseMotion:
		var motion := event as InputEventMouseMotion
		if motion.button_mask & MOUSE_BUTTON_MASK_RIGHT:
			cam_yaw_target = clampf(cam_yaw_target - motion.relative.x * 0.006, cam_yaw_home - CAM_YAW_RANGE, cam_yaw_home + CAM_YAW_RANGE)
			return
		_set_hovered(_pick(motion.position))
		return
	if event is InputEventMouseButton and event.pressed:
		var mb := event as InputEventMouseButton
		match mb.button_index:
			MOUSE_BUTTON_WHEEL_UP:
				cam_dist_target = clampf(cam_dist_target - 3.5, CAM_DIST_MIN, CAM_DIST_MAX)
			MOUSE_BUTTON_WHEEL_DOWN:
				cam_dist_target = clampf(cam_dist_target + 3.5, CAM_DIST_MIN, CAM_DIST_MAX)
			MOUSE_BUTTON_RIGHT:
				if _context_open():
					_close_context()
			MOUSE_BUTTON_LEFT:
				var picked := _pick(mb.position)
				if picked != "" and mb.double_click:
					_focus_on(picked)
				elif picked != "":
					AudioManager.play_sfx("ui_click", -18.0)
					if picked.begins_with("tower_"):
						_focus_on(picked)
					else:
						_reset_view()
						_open_context(picked)
				elif _context_open():
					_close_context()
		return
	if event is InputEventKey:
		var key := event as InputEventKey
		if key.pressed and not key.echo and key.keycode == KEY_ESCAPE and _context_open():
			_close_context()
			get_viewport().set_input_as_handled()
		elif key.pressed and not key.echo and key.keycode == KEY_F:
			_reset_view()
	if event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_B and _context_open():
		_close_context()
		get_viewport().set_input_as_handled()


func _set_hovered(prep_id: String) -> void:
	if prep_id == hovered_id:
		return
	hovered_id = prep_id
	if prep_id == "":
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
		_set_hint_default()
	else:
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND)
		var info := _info(prep_id)
		hint_label.text = String(info.get("role", ""))


# ---------------------------------------------------------------- 卷宗面板

func _context_open() -> bool:
	return context_panel != null and is_instance_valid(context_panel)


func _open_context(prep_id: String) -> void:
	selected_id = prep_id
	# 同一建筑内点“招募/升级”只刷新内容，保留卷宗滚动位置；切换建筑才回顶部。
	if context_scroll != null and is_instance_valid(context_scroll) and context_id == prep_id:
		_context_scroll_y = context_scroll.scroll_vertical
	elif context_id != prep_id:
		_context_scroll_y = 0
	context_id = prep_id
	if _context_open():
		context_panel.queue_free()
	var info := _info(prep_id)
	var color: Color = info.get("color", MARKER_COLOR)

	var context_handheld := Platform.is_handheld()
	var panel_style := UIKit.style(Color(0.059, 0.053, 0.045, 0.95), Color(color.r, color.g, color.b, 0.75), 1, 4, 12 if context_handheld else 22, 10 if context_handheld else 18)
	panel_style.border_width_top = 3
	context_panel = PanelContainer.new()
	context_panel.add_theme_stylebox_override("panel", panel_style)
	context_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	if prep_id in ["farm", "logging", "trade"]:
		# 产能建筑：卷宗贴底横排，避免挡住城里被点击的建筑本体。
		context_panel.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
		context_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
		context_panel.grow_vertical = Control.GROW_DIRECTION_BEGIN
		var view_w := ui_root.get_viewport_rect().size.x if ui_root != null else 1280.0
		var panel_w := minf(1040.0, view_w - 96.0)
		context_panel.offset_left = -panel_w * 0.5
		context_panel.offset_right = panel_w * 0.5
		context_panel.offset_top = -22
		context_panel.offset_bottom = -22
		context_panel.custom_minimum_size = Vector2(panel_w, 0)
	else:
		context_panel.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
		context_panel.grow_horizontal = Control.GROW_DIRECTION_BEGIN
		context_panel.offset_left = -470 if not context_handheld else -460
		context_panel.offset_right = -20 if not context_handheld else -8
		context_panel.offset_top = 104 if not context_handheld else 72
		context_panel.offset_bottom = 104 if not context_handheld else 72
		context_panel.custom_minimum_size = Vector2(450, 0) if not context_handheld else Vector2(440, 0)
	ui_root.add_child(context_panel)
	context_box = UIKit.vbox(8)
	context_scroll = null
	# 桌面 1600×900 下兵营/武库/主城面板会超出屏幕底边；统一放进可滚动容器，
	# 高度取内容与上限的较小值，短面板不会被拉成大空洞。
	if prep_id not in ["farm", "logging", "trade"]:
		context_scroll = ScrollContainer.new()
		context_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		context_scroll.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		context_panel.add_child(context_scroll)
		context_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		context_scroll.add_child(context_box)
	else:
		context_panel.add_child(context_box)

	var head := UIKit.hbox(12)
	context_box.add_child(head)
	head.add_child(UIKit.icon_tile(String(info.get("glyph", "")), color, 56, "res://assets/ui/icons/buildings/%s.png" % prep_id))
	var head_text := UIKit.vbox(0)
	head.add_child(head_text)
	var title := String(info.get("name", prep_id))
	if prep_id.begins_with("tower_"):
		title = "防御塔位 %d" % (int(prep_id.trim_prefix("tower_")) + 1)
	head_text.add_child(UIKit.title(title, 28, UIKit.COL_PAPER))
	head_text.add_child(UIKit.label(String(info.get("role", "")), 13, Color(color.r, color.g, color.b, 0.9)))
	head.add_child(UIKit.hspacer())
	var close := UIKit.ghost_button("✕", _close_context, 0, 18)
	close.alignment = HORIZONTAL_ALIGNMENT_CENTER
	close.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	close.tooltip_text = "关闭（Esc / 右键）"
	head.add_child(close)
	context_box.add_child(UIKit.ornament(400.0, Color(color.r, color.g, color.b, 0.5), true))

	if prep_id in ["farm", "logging", "trade"]:
		_make_industry_context(prep_id)
	elif prep_id == "barracks":
		_make_barracks_context()
	elif prep_id == "armory":
		_make_armory_context()
	elif prep_id == "wall":
		_make_wall_context()
	elif prep_id == "city_hall":
		_make_city_hall_context()
	elif prep_id.begins_with("tower_"):
		_make_tower_context(int(prep_id.trim_prefix("tower_")))
	if context_scroll != null:
		var view_h := ui_root.get_viewport_rect().size.y if ui_root != null else 900.0
		var max_h := 380.0 if context_handheld else clampf(view_h - 190.0, 260.0, 618.0)
		var needed := context_box.get_combined_minimum_size().y + 8.0
		context_scroll.custom_minimum_size = Vector2(0, minf(maxf(needed, 120.0), max_h))
		var restore_y := _context_scroll_y
		context_scroll.call_deferred("set_scroll_vertical", restore_y)


func _close_context() -> void:
	if _context_open():
		context_panel.queue_free()
	context_panel = null
	context_scroll = null
	_context_scroll_y = 0
	context_id = ""
	selected_id = ""


func _note(text: String) -> Label:
	var l := UIKit.label(text, 13, UIKit.COL_MUTED)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(400, 0)
	return l


func _make_industry_context(industry_id: String) -> void:
	var industry := Content.industry(industry_id)
	var level := int(Economy.levels.get(industry_id, 0))
	var cost := Economy.industry_cost(industry_id)
	var res_key := String(industry.get("resource", ""))
	var is_collected := Economy.is_collected(industry_id)
	var is_policy := Economy.policy == industry_id

	var body := UIKit.hbox(26)
	context_box.add_child(body)
	var info_col := UIKit.vbox(5)
	info_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.add_child(info_col)
	var stats := UIKit.hbox(26)
	info_col.add_child(stats)
	stats.add_child(UIKit.stat_block("Lv.%d" % level, "当前等级", UIKit.COL_PAPER, 26))
	var output_text := "已收取" if is_collected else "本关一次"
	stats.add_child(UIKit.stat_block(output_text, "本关资源 · " + String(Economy.RES_NAMES.get(res_key, res_key)), UIKit.res_color(res_key), 26))
	stats.add_child(UIKit.stat_block("主攻" if is_policy else "—", "经营方案", UIKit.COL_JADE if is_policy else UIKit.COL_FAINT, 26))
	var desc := _note(String(industry.get("desc", "")))
	desc.custom_minimum_size = Vector2(0, 0)
	info_col.add_child(desc)
	info_col.add_child(UIKit.label("当前重点：%s ｜ 每处产业本局仅可征收一次" % String(Content.industry(Economy.policy).get("name", Economy.policy)), 13, UIKit.COL_BLUE))
	info_col.add_child(UIKit.label("Lv.1 基础产出 · Lv.2/Lv.3 逐级提高；聚落总等级 6 / 12 / 18 时全局产出 +8% / +16% / +24%。", 12, UIKit.COL_MUTED))

	var actions := UIKit.vbox(7)
	actions.custom_minimum_size = Vector2(330, 0)
	body.add_child(actions)
	var upgrade := UIKit.primary_button("升级  ·  %s" % UIKit.cost_text(cost), func() -> void:
		if Economy.upgrade_industry(industry_id):
			_rebuild_city()
			_open_context(industry_id)
			_toast("%s 升至 Lv.%d" % [String(industry.get("name", industry_id)), int(Economy.levels.get(industry_id, 0))])
			_celebrate(industry_id, "Lv.%d" % int(Economy.levels.get(industry_id, 0)))
		else:
			_toast_fail("资源不足或已达上限")
	, 0, 18)
	upgrade.disabled = not Economy.can_afford(cost)
	actions.add_child(upgrade)
	var policy := UIKit.button("✓ 当前主攻方案" if is_policy else "设为主攻方案", func() -> void:
		Economy.set_policy(industry_id)
		_apply_town_ui()
		_celebrate(industry_id, "主攻")
		_toast("一键方案：" + String(industry.get("name", industry_id)))
		_open_context(industry_id)
	, 0)
	policy.disabled = is_policy
	actions.add_child(policy)
	var amount := int(round(Economy.pending_collection_amount(industry_id)))
	var collect_text := "已收取本关资源"
	if amount <= 0:
		collect_text = "储量不足" if not is_collected else "本关已收齐"
	elif is_collected:
		collect_text = "补收升级差额  +%d %s" % [amount, String(Economy.RES_NAMES.get(res_key, res_key))]
	else:
		collect_text = "收取本关资源  +%d %s" % [amount, String(Economy.RES_NAMES.get(res_key, res_key))]
	var collect := UIKit.primary_button(collect_text, func() -> void: _collect_industry(industry_id), 0, 18)
	collect.disabled = amount <= 0
	actions.add_child(collect)


func _collect_industry(industry_id: String) -> void:
	var result := Economy.collect_industry(industry_id)
	if result.is_empty():
		_toast_fail("该建筑本关已收取，或储量不足")
		return
	var gained := int(round(float(result.get("gained", 0.0))))
	var key := String(result.get("resource", "materials"))
	_refresh()
	_open_context(industry_id)
	_celebrate(industry_id, "+%d" % gained)
	_toast("收取 %s：+%d" % [String(Economy.RES_NAMES.get(key, key)), gained])


func _build_muster_ground() -> void:
	muster_ground = Node3D.new()
	muster_ground.name = "MusterGround"
	muster_ground.position = Vector3(-24, 0, -33)
	add_child(muster_ground)
	var ground := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(12.0, 0.08, 7.0)
	ground.mesh = mesh
	ground.position.y = 0.04
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.30, 0.27, 0.21)
	mat.roughness = 0.95
	ground.material_override = mat
	muster_ground.add_child(ground)
	var frame := MeshInstance3D.new()
	var border_mesh := BoxMesh.new()
	border_mesh.size = Vector3(12.4, 0.03, 0.12)
	frame.mesh = border_mesh
	frame.position = Vector3(0, 0.09, -3.35)
	frame.material_override = _unlit_add(Color(0.78, 0.60, 0.30, 0.55))
	muster_ground.add_child(frame)
	var back := frame.duplicate() as MeshInstance3D
	back.position.z = 3.35
	muster_ground.add_child(back)
	var label := Label3D.new()
	label.text = "校场 · 点兵列阵"
	label.font_size = 34
	label.pixel_size = 0.008
	label.position = Vector3(0, 2.2, 3.7)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.modulate = Color(0.92, 0.80, 0.48)
	label.outline_size = 8
	label.outline_modulate = Color(0.06, 0.04, 0.02, 0.9)
	muster_ground.add_child(label)
	_refresh_muster(true)


func _refresh_muster(force: bool = false) -> void:
	if muster_ground == null:
		return
	var sig_parts: Array[String] = []
	for unit_id: String in ["spear", "sword", "archer", "gunner"]:
		sig_parts.append("%s:%d:%s:%d" % [unit_id, Run.count_of(unit_id), Run.tier_of(unit_id), Run.quality_level_of(unit_id)])
	var signature := "|".join(sig_parts)
	if not force and signature == muster_signature:
		return
	muster_signature = signature
	for node: Node3D in muster_units:
		if is_instance_valid(node):
			node.queue_free()
	muster_units.clear()
	var front: Array[String] = []
	var back: Array[String] = []
	for unit_id: String in ["spear", "sword", "archer", "gunner"]:
		var role := String(Content.unit(unit_id).get("role", "melee"))
		for i in Run.count_of(unit_id):
			if role == "ranged":
				back.append(unit_id)
			else:
				front.append(unit_id)
	var slots: Array[Dictionary] = []
	for row in 4:
		for col in 9:
			slots.append({"x": (col - 4) * 1.2, "z": (row - 1.5) * 1.45})
	var ordered: Array[String] = front + back
	for i in mini(ordered.size(), slots.size()):
		var unit_id: String = ordered[i]
		var cfg: Dictionary = Content.unit(unit_id)
		var path := String(cfg.get("model_paths", {}).get(Run.tier_of(unit_id), cfg.get("model_path", "")))
		var holder := Node3D.new()
		var slot: Dictionary = slots[i]
		holder.position = Vector3(float(slot["x"]), 0.04, float(slot["z"]))
		if path != "" and ResourceLoader.exists(path):
			var model := VoxelModel.new()
			holder.add_child(model)
			if model.setup(path, ""):
				model.scale = Vector3.ONE * 0.52
			else:
				model.queue_free()
		else:
			var box := MeshInstance3D.new()
			var box_mesh := BoxMesh.new()
			box_mesh.size = Vector3(0.45, 1.0, 0.45)
			box.mesh = box_mesh
			box.position.y = 0.5
			var box_mat := StandardMaterial3D.new()
			box_mat.albedo_color = Color(String(cfg.get("color", "#c8c8a0")))
			box_mat.roughness = 0.9
			box.material_override = box_mat
			holder.add_child(box)
		muster_ground.add_child(holder)
		muster_units.append(holder)


func _unit_preview(unit_id: String) -> String:
	var cfg: Dictionary = Content.unit(unit_id)
	var tier := Run.tier_cfg(unit_id)
	var route: Dictionary = Content.balance.get("routes", {}).get(Run.route_of(unit_id), {})
	var hp := float(cfg.get("hp", 0.0)) * float(route.get("hp_mult", 1.0)) * float(tier.get("hp_mult", 1.0)) * (1.0 + Run.modifier("ally_hp"))
	var dmg := float(cfg.get("damage", 0.0)) * float(route.get("damage_mult", 1.0)) * float(tier.get("damage_mult", 1.0)) * (1.0 + Run.modifier("ally_damage"))
	return "%s · 生命 %d · 攻击 %d · %s" % [String(cfg.get("name", unit_id)), int(round(hp)), int(round(dmg)), "远程" if bool(cfg.get("ranged", false)) else "近战"]


func _make_barracks_context() -> void:
	var head := UIKit.hbox(8)
	context_box.add_child(head)
	head.add_child(UIKit.label("兵力", 14, UIKit.COL_MUTED))
	var cap_bar := UIKit.bar(Color(0.92, 0.46, 0.36), 10.0, 250.0)
	cap_bar.max_value = maxf(1.0, float(Run.capacity()))
	cap_bar.value = float(Run.total_units())
	cap_bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	head.add_child(cap_bar)
	head.add_child(UIKit.label("%d / %d" % [Run.total_units(), Run.capacity()], 15))
	context_box.add_child(_note("开战后不能补兵；数量扩编提高上限，精训提高单兵品质。"))
	context_box.add_child(UIKit.label("质量 Lv.0 民兵 → Lv.1 士兵 → Lv.2 精英：攻防、体型与甲胄逐级提升。", 12, UIKit.COL_MUTED))
	var front_count := 0
	var back_count := 0
	for unit_id: String in ["spear", "sword", "archer", "gunner"]:
		var role := String(Content.unit(unit_id).get("role", "melee"))
		if role == "ranged":
			back_count += Run.count_of(unit_id)
		else:
			front_count += Run.count_of(unit_id)
	var formation := MusterBar.new()
	formation.custom_minimum_size = Vector2(0, 14)
	formation.front = front_count
	formation.back = back_count
	context_box.add_child(formation)
	var formation_text := "⚠ 尚无前排顶阵，敌军将直扑城门" if front_count == 0 else ("提示：增补弓铳可大幅加快清敌" if back_count == 0 else "✓ 阵型均衡 · 攻守兼备")
	context_box.add_child(UIKit.label(formation_text, 12, UIKit.COL_GOLD if front_count > 0 and back_count > 0 else UIKit.COL_RED))
	var preview := UIKit.label("悬停兵种卡查看当前属性", 12, UIKit.COL_MUTED)
	context_box.add_child(preview)
	for entry: Variant in Content.list_of("units"):
		if not (entry is Dictionary):
			continue
		var unit_id := String(entry.get("id", ""))
		var unit: Dictionary = entry
		var tier_name := String(Content.balance.get("tiers", {}).get(Run.tier_of(unit_id), {}).get("name", "民兵"))
		var tier_color := Color(0.61, 0.555, 0.466) if Run.tier_of(unit_id) == "militia" else (Color(0.46, 0.68, 0.96) if Run.tier_of(unit_id) == "soldier" else UIKit.COL_GOLD)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", UIKit.frame_style(Color(0.09, 0.082, 0.069, 0.95), Color(0.065, 0.059, 0.05, 0.95), tier_color, 12, 8, false))
		context_box.add_child(card)
		var box := UIKit.vbox(4)
		card.add_child(box)
		card.mouse_entered.connect(func() -> void: preview.text = _unit_preview(unit_id))
		card.mouse_exited.connect(func() -> void: preview.text = "悬停兵种卡查看当前属性")
		var top := UIKit.hbox(6)
		box.add_child(top)
		top.add_child(UIKit.icon_tile(String({"spear": "枪", "sword": "刀", "archer": "弓", "gunner": "铳"}.get(unit_id, "兵")), tier_color, 34, "res://assets/ui/icons/units/%s.png" % unit_id))
		var name_box := UIKit.vbox(0)
		top.add_child(name_box)
		name_box.add_child(UIKit.label(String(unit.get("name", unit_id)), 17, UIKit.COL_PAPER))
		name_box.add_child(UIKit.label("生命 %d · 攻击 %d · %s" % [int(round(float(unit.get("hp", 0)))), int(round(float(unit.get("damage", 0)))), "远程" if bool(unit.get("ranged", false)) else "近战"], 11, UIKit.COL_MUTED))
		top.add_child(UIKit.label("×%d" % Run.count_of(unit_id), 17, UIKit.COL_GOLD))
		var route_label: String = String({"horde": "人海", "elite": "精兵", "balanced": "均衡"}.get(Run.route_of(unit_id), "均衡"))
		var qual_name: String = "民兵" if Run.quality_level_of(unit_id) == 0 else ("士兵" if Run.quality_level_of(unit_id) == 1 else "精英")
		top.add_child(UIKit.hspacer())
		top.add_child(UIKit.chip("%s · %s" % [qual_name, route_label], Color(0.661, 0.666, 0.675), 12))
		var actions := UIKit.hbox(4)
		box.add_child(actions)
		var add1 := UIKit.button("+1", func() -> void: _recruit(unit_id, 1), 70)
		actions.add_child(add1)
		var add5 := UIKit.button("募 5", func() -> void: _recruit(unit_id, 5), 78)
		add5.tooltip_text = "一次招募 5 名；受兵力上限与资源限制"
		add5.disabled = Run.capacity() - Run.total_units() < 5
		actions.add_child(add5)
		var qty := UIKit.button("扩编 +2", func() -> void:
			if Run.upgrade_quantity(unit_id):
				_open_context("barracks")
				_refresh()
				_celebrate("barracks", "扩编")
			else:
				_toast_fail("资源/兵力上限不足")
		, 0)
		qty.disabled = Run.quantity_level_of(unit_id) >= 3
		qty.tooltip_text = "数量 Lv.%d" % Run.quantity_level_of(unit_id)
		actions.add_child(qty)
		var qual := UIKit.button("精训 → " + ("士兵" if Run.quality_level_of(unit_id) == 0 else "精英"), func() -> void:
			if Run.upgrade_quality(unit_id):
				_open_context("barracks")
				_refresh()
				_celebrate("barracks", "精训")
			else:
				_toast_fail("资源不足或已是精英")
		, 0)
		qual.disabled = Run.quality_level_of(unit_id) >= 2
		qual.tooltip_text = "质量 Lv.%d" % Run.quality_level_of(unit_id)
		actions.add_child(qual)
		var refund_row := UIKit.hbox(4)
		box.add_child(refund_row)
		var refundable := Run.refundable_count(unit_id)
		var undo1 := UIKit.ghost_button("撤回 1", func() -> void: _refund_recruit(unit_id, 1), 0, 12)
		undo1.disabled = refundable <= 0
		undo1.tooltip_text = "退回本局购买时支付的资源"
		refund_row.add_child(undo1)
		var undo_all := UIKit.ghost_button("全部撤回", func() -> void: _refund_recruit(unit_id, refundable), 0, 12)
		undo_all.disabled = refundable <= 0
		undo_all.tooltip_text = "撤回本局购买的全部该兵种"
		refund_row.add_child(undo_all)
		refund_row.add_child(UIKit.hspacer())
		refund_row.add_child(UIKit.label("可撤回 %d" % refundable, 11, UIKit.COL_MUTED))
		box.add_child(UIKit.label("单价 " + UIKit.cost_text(Run.unit_cost(unit_id)), 12, UIKit.COL_MUTED))


func _recruit(unit_id: String, amount: int) -> void:
	var space := Run.capacity() - Run.total_units()
	if amount > space:
		_toast_fail("兵力上限不足")
		return
	var per_unit := Run.unit_cost(unit_id)
	var cost := Run.total_cost_for(unit_id, Run.route_of(unit_id), amount)
	if not Economy.try_spend(cost):
		_toast_fail("资源不足：" + UIKit.cost_text(cost))
		return
	Run.roster[unit_id]["count"] = int(Run.roster[unit_id].get("count", 0)) + amount
	Run.record_recruit(unit_id, amount, per_unit)
	_recruited_this_run = true
	_recruited_this_run_count += amount
	_refresh()
	_open_context("barracks")
	_celebrate("barracks", "+%d" % amount, amount >= 5)


func _refund_recruit(unit_id: String, amount: int) -> void:
	var refund := Run.refund_recruit(unit_id, amount)
	if refund.is_empty():
		_toast_fail("没有可撤回的本局招募")
		return
	for key: String in refund.keys():
		Economy.add_resource(key, float(refund[key]))
	_toast("已撤回 " + String(Content.unit(unit_id).get("name", unit_id)) + "，返还 " + UIKit.cost_text(refund))
	_refresh()
	_open_context("barracks")


func _make_armory_context() -> void:
	context_box.add_child(_note("主武器本局锁定；选择后出城时生效。"))
	for entry: Variant in Content.list_of("weapons"):
		if not (entry is Dictionary):
			continue
		var weapon_id := String(entry.get("id", ""))
		var selected := Run.hero_weapon == weapon_id
		var card_style := UIKit.style(
			Color(0.98, 0.58, 0.30, 0.12) if selected else Color(0.09, 0.082, 0.069, 0.95),
			Color(0.98, 0.58, 0.30, 0.85) if selected else Color(0.361, 0.328, 0.276, 0.7),
			1, 3, 12, 8
		)
		var card := PanelContainer.new()
		card.add_theme_stylebox_override("panel", card_style)
		context_box.add_child(card)
		var box := UIKit.vbox(2)
		card.add_child(box)
		var top := UIKit.hbox(6)
		box.add_child(top)
		top.add_child(UIKit.label(String(entry.get("name", weapon_id)), 17, UIKit.COL_PAPER))
		top.add_child(UIKit.hspacer())
		var b := UIKit.button("已装备" if selected else "装备", func() -> void:
			Run.hero_weapon = weapon_id
			Run.weapon_picked = true
			_open_context("armory")
			_refresh()
			_celebrate("armory", String(entry.get("name", weapon_id)))
		, 84)
		b.disabled = selected
		top.add_child(b)
		var desc := UIKit.label(String(entry.get("desc", "")), 12, UIKit.COL_MUTED)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(380, 0)
		box.add_child(desc)


func _make_city_hall_context() -> void:
	var left := maxi(0, Run.prep_card_limit - prep_cards_taken)
	context_box.add_child(_note("每局开战前可在宗祠议事中择定战斗战法；此处只出战斗向卡牌，不再混入生产、库存与招募折扣。交锋后唯击退敌将方能再领悟新法。"))
	var b := UIKit.primary_button("择定战法（余 %d）" % left, _open_prep_cards, 0, 18)
	b.disabled = left <= 0 or modal_open
	context_box.add_child(b)
	context_box.add_child(UIKit.label("已选 %d / %d 张" % [prep_cards_taken, Run.prep_card_limit], 13, UIKit.COL_MUTED))


func _make_wall_context() -> void:
	context_box.add_child(_note("城墙等级：土 → 木 → 石，逐级付费升级；升级后立即刷新城池，并提高开战时的城防上限。"))
	context_box.add_child(_note("已建防御塔的建材升级也会加固共享城墙：木塔 +2%/座，石塔 +4%/座。"))
	var wood_bonus := int(round(Run.wall_hp_bonus("wood") * 100.0))
	var stone_bonus := int(round(Run.wall_hp_bonus("stone") * 100.0))
	context_box.add_child(UIKit.label("Lv.1 土墙：基础耐久｜Lv.2 木墙：结构加固 +%d%%｜Lv.3 石墙：高耐久石砌 +%d%%，跨关继承。" % [wood_bonus, stone_bonus], 12, UIKit.COL_MUTED))
	var names := {"earth": "一级·土墙", "wood": "二级·木墙", "stone": "三级·石墙"}
	var stats := UIKit.hbox(30)
	context_box.add_child(stats)
	stats.add_child(UIKit.stat_block("Lv.%d" % Run.wall_tier(), "当前城墙等级", UIKit.COL_PAPER, 28))
	var next := Run.wall_next_material()
	var next_cost := Run.wall_upgrade_cost()
	stats.add_child(UIKit.stat_block(
		("已满级" if next == "" else UIKit.cost_text(next_cost)),
		"升级费用",
		UIKit.COL_GOLD if next != "" else UIKit.COL_FAINT,
		28
	))
	var current_tier := Run.wall_tier()
	for material: String in Run.WALL_ORDER:
		var tier := int(Run.WALL_TIER.get(material, 1))
		var label: String = String(names[material])
		var b: Button
		if tier == current_tier:
			b = UIKit.button("当前：" + label, Callable(), 0)
			b.disabled = true
		elif tier == current_tier + 1:
			var bonus := int(round(Run.wall_hp_bonus(material) * 100.0))
			b = UIKit.primary_button("升级为 %s（耐久 +%d%%） · %s" % [label, bonus, UIKit.cost_text(next_cost)], _upgrade_wall, 0, 18)
			b.disabled = not Economy.can_afford(next_cost)
		elif tier < current_tier:
			b = UIKit.button("已完成：" + label, Callable(), 0)
			b.disabled = true
		else:
			b = UIKit.button("需先升级前一档：" + label, Callable(), 0)
			b.disabled = true
		context_box.add_child(b)


func _upgrade_wall() -> void:
	var next := Run.wall_next_material()
	if next == "":
		_toast_fail("城墙已到最高等级")
		return
	if not Run.upgrade_wall():
		_toast_fail("资源不足，无法升级城墙")
		return
	_rebuild_city()
	_open_context("wall")
	_celebrate("wall", String(Run.WALL_LABEL.get(next, "")))
	_toast("城墙升级为 " + String(Run.WALL_LABEL.get(next, "")))


func _rebuild_city() -> void:
	for area: Area3D in markers:
		if is_instance_valid(area):
			area.queue_free()
	markers.clear()
	marker_fx.clear()
	selected_id = ""
	hovered_id = ""
	if fort != null and is_instance_valid(fort):
		fort.queue_free()
	fort = FortBuilder.new()
	fort.name = "City"
	add_child(fort)
	fort.build()
	_build_markers()
	_refresh()


func _make_tower_context(index: int) -> void:
	if index < 0 or index >= Run.tower_slots.size():
		return
	if not Run.tower_built(index):
		context_box.add_child(_note("空塔基只能先建弓箭塔；之后攻击路线为 弓箭 → 弩箭 → 大炮，逐级升级。"))
		var spear_cfg := Content.tower("spear_tower")
		var spear_cost: Dictionary = spear_cfg.get("cost", {})
		var spear_button := UIKit.primary_button(
			"建造 " + String(spear_cfg.get("name", "弓箭塔")) + "  ·  " + UIKit.cost_text(spear_cost),
			func() -> void: _build_tower(index, "spear_tower"),
			0, 18
		)
		spear_button.disabled = not Economy.can_afford(spear_cost)
		context_box.add_child(spear_button)
		return
	context_box.add_child(_note("防御塔有两条独立路线：防御土→木→石，攻击弓箭→弩箭→大炮。低级升级只需要建材，石质防御和大炮才追加黄金。"))
	context_box.add_child(UIKit.label("攻击：1级弓箭塔单体点射｜2级弩箭塔高速高伤｜3级大炮塔范围溅射。防御：1级土基｜2级木构视野+6%｜3级石筑视野+12%。", 12, UIKit.COL_MUTED))
	context_box.add_child(UIKit.label("防御建材同时加固共享城墙：每座木塔 +2%、石塔 +4% 城防上限（当前全塔 +%d%%）。" % int(round(Run.tower_wall_hp_bonus() * 100.0)), 12, UIKit.COL_GOLD))
	var attack := Run.tower_attack(index)
	var defense := Run.tower_defense(index)
	var stats := UIKit.hbox(30)
	context_box.add_child(stats)
	stats.add_child(UIKit.stat_block(Run.tower_attack_label(attack), "攻击路线", UIKit.COL_GOLD, 28))
	stats.add_child(UIKit.stat_block(Run.tower_defense_label(defense), "防御路线", UIKit.COL_BLUE, 28))
	stats.add_child(UIKit.stat_block("塔位 %d" % (index + 1), "当前塔位", UIKit.COL_MUTED, 28))

	var next_attack := Run.tower_attack_next(index)
	if next_attack != "":
		var attack_cost := Run.tower_attack_upgrade_cost(index)
		var attack_button := UIKit.primary_button(
			"攻击升级 → " + Run.tower_attack_label(next_attack) + "  ·  " + UIKit.cost_text(attack_cost),
			func() -> void: _upgrade_tower_attack(index),
			0, 18
		)
		attack_button.disabled = not Economy.can_afford(attack_cost)
		context_box.add_child(attack_button)
	else:
		var max_attack := UIKit.button("攻击路线已到最高：大炮", Callable(), 0)
		max_attack.disabled = true
		context_box.add_child(max_attack)

	var next_defense := Run.tower_defense_next(index)
	if next_defense != "":
		var defense_cost := Run.tower_defense_upgrade_cost(index)
		var wall_bonus := 4 if next_defense == "stone" else 2
		var defense_button := UIKit.button(
			"防御升级 → %s（城墙 +%d%%） · %s" % [Run.tower_defense_label(next_defense), wall_bonus, UIKit.cost_text(defense_cost)],
			func() -> void: _upgrade_tower_defense(index),
			0
		)
		defense_button.disabled = not Economy.can_afford(defense_cost)
		context_box.add_child(defense_button)
	else:
		var max_defense := UIKit.button("防御路线已到最高：石", Callable(), 0)
		max_defense.disabled = true
		context_box.add_child(max_defense)
	context_box.add_child(UIKit.label("攻击决定伤害与射程；防御材质决定塔身材质与视野。", 12, UIKit.COL_MUTED))


func _build_tower(index: int, type_id: String) -> void:
	if not Run.build_tower(index, type_id):
		_toast_fail("建材不足或塔位已占用")
		return
	_refresh_tower_visual(index)
	_open_context("tower_%d" % index)
	_refresh()
	_celebrate("tower_%d" % index, "建造")
	_toast("已建造 " + Run.tower_attack_label(type_id) + "塔")


func _upgrade_tower_attack(index: int) -> void:
	if not Run.upgrade_tower_attack(index):
		_toast_fail("资源不足或攻击路线已满")
		return
	_refresh_tower_visual(index)
	_open_context("tower_%d" % index)
	_refresh()
	_celebrate("tower_%d" % index, Run.tower_attack_label(Run.tower_attack(index)))
	_toast("防御塔攻击升级为 " + Run.tower_attack_label(Run.tower_attack(index)))


func _upgrade_tower_defense(index: int) -> void:
	if not Run.upgrade_tower_defense(index):
		_toast_fail("资源不足或防御路线已满")
		return
	_refresh_tower_visual(index)
	_open_context("tower_%d" % index)
	_refresh()
	_celebrate("tower_%d" % index, Run.tower_defense_label(Run.tower_defense(index)))
	_toast("防御塔防御升级为 " + Run.tower_defense_label(Run.tower_defense(index)))


# ---------------------------------------------------------------- 流程

func _set_speed(mult: float) -> void:
	speed_mult = mult
	_toast("经营速度 ×%d" % int(mult))


## 点击“开始决战”前的软提示：只提醒还能点/还能收的建筑，不阻止出战。
## 没钱且产业都收完时，不再提醒需要花钱的兵营/城门/塔位。
func _start_warnings() -> Array[String]:
	var warnings: Array[String] = []
	var checks := [["farm", "food"], ["logging", "materials"], ["trade", "gold"]]
	for entry: Array in checks:
		var industry_id := String(entry[0])
		var resource_id := String(entry[1])
		if Economy.has_uncollected_resource(resource_id):
			warnings.append("「%s」还没收取本关物资" % String(BUILDINGS.get(industry_id, {}).get("name", industry_id)))
	if bool(Run.chapter.get("tutorial", false)) and Run.total_units() < TUTORIAL_MIN_RECRUITS and _can_afford_any_recruit():
		warnings.append("守军偏少：教学建议至少 %d 名（当前 %d）" % [TUTORIAL_MIN_RECRUITS, Run.total_units()])
	elif Run.total_units() <= 0 and _can_afford_any_recruit():
		warnings.append("兵营还没招募守军")
	if not (Run.tower_built(0) and Run.tower_built(1)) and _can_afford_fortify():
		warnings.append("塔位还没建满两座（推荐弓箭塔 + 弩箭塔）")
	return warnings


func _can_afford_any_recruit() -> bool:
	for unit_id: String in ["spear", "sword", "archer", "gunner"]:
		if Economy.can_afford(Run.unit_cost(unit_id)):
			return true
	return false


func _can_afford_fortify() -> bool:
	if Run.can_upgrade_wall():
		return true
	var tower_cfg: Dictionary = Content.tower("spear_tower")
	var base_cost: Dictionary = tower_cfg.get("cost", {})
	return Economy.can_afford(Run.tower_cost(base_cost))


func _start_battle() -> void:
	if not _confirming_start and not Meta.qa_mode:
		var warnings := _start_warnings()
		if not warnings.is_empty():
			_show_start_warning(warnings)
			return
	_confirming_start = false
	# 开局前每座产能建筑只能收一次；忘记点的在这里自动收齐，避免少资源。
	var remaining := Economy.collect_all()
	if not remaining.is_empty():
		_toast("已收齐本关未领取的产业资源")
	Flow.begin_battle()


func _show_start_warning(warnings: Array[String]) -> void:
	if modal_open:
		return
	modal_open = true
	var overlay := Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_root.add_child(overlay)
	UIKit.full_rect(overlay)
	var body := UIKit.modal_frame(
		overlay,
		"整备尚未完成",
		"以下建筑还可以点一下；也可以直接出战，不会拦住你。",
		560.0,
		func() -> void:
			modal_open = false
			overlay.queue_free()
	)
	var list := UIKit.vbox(4)
	body.add_child(list)
	for warning: String in warnings:
		var line := UIKit.label("· " + warning, 16, UIKit.COL_TEXT)
		line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		list.add_child(line)
	var row := UIKit.hbox(10)
	body.add_child(row)
	row.add_child(UIKit.hspacer())
	row.add_child(UIKit.ghost_button("返回整备", func() -> void:
		modal_open = false
		overlay.queue_free()
	, 0, 16))
	var go := UIKit.primary_button("仍要出战（跳过）", func() -> void:
		modal_open = false
		_confirming_start = true
		overlay.queue_free()
		_start_battle()
	, 190, 18)
	row.add_child(go)
	go.grab_focus.call_deferred()


func _process(delta: float) -> void:
	if not Run.started:
		return
	_time += delta
	Economy.production_tick(delta * speed_mult)
	refresh_timer -= delta
	if refresh_timer <= 0.0:
		refresh_timer = 0.28
		_refresh()
	if toast_left > 0.0:
		toast_left -= delta
		toast_panel.visible = toast_left > 0.0
	if not modal_open:
		var spin := 0.0
		if Input.is_key_pressed(KEY_Q):
			spin -= 1.0
		if Input.is_key_pressed(KEY_E):
			spin += 1.0
		if spin != 0.0:
			cam_yaw_target = clampf(cam_yaw_target + spin * delta * 1.1, cam_yaw_home - CAM_YAW_RANGE, cam_yaw_home + CAM_YAW_RANGE)
	var k := 1.0 - exp(-delta * 7.0)
	cam_yaw = lerpf(cam_yaw, cam_yaw_target, k)
	cam_pitch = lerpf(cam_pitch, cam_pitch_target, k)
	cam_dist = lerpf(cam_dist, cam_dist_target, k)
	pivot = pivot.lerp(pivot_target, k)
	_apply_camera()
	_update_marker_fx(delta)


func _refresh() -> void:
	if troop_label == null:
		return
	for key: String in ["food", "materials", "gold"]:
		var v: Label = res_badges.get(key)
		if v != null:
			v.text = "∞" if Meta.cheat_mode else "%.0f" % Economy.amount(key)
		var rl: Label = rate_labels.get(key)
		if rl != null:
			if Economy.has_uncollected_resource(key):
				rl.text = "待收取"
			else:
				rl.text = "+%d" % int(round(Economy.collected_amount_for_resource(key)))
	troop_label.text = "%d / %d" % [Run.total_units(), Run.capacity()]
	rate_label.text = "聚落 Lv.%d · 储量 %d%%" % [Economy.town_level, int(round(Economy.reserve_ratio() * 100.0))]
	_refresh_guide()
	if prep_button != null:
		var left := maxi(0, Run.prep_card_limit - prep_cards_taken)
		prep_button.text = "整军议事 · 余 %d" % left
		prep_button.disabled = left <= 0
	_refresh_plaques()
	_refresh_muster()


func _guide_states() -> Array[bool]:
	return [
		Run.weapon_picked or Run.hero_weapon != "sword",
		Economy.collected_count() >= 3,
		_recruited_this_run_count >= TUTORIAL_MIN_RECRUITS,
		Run.tower_built(0) and Run.tower_built(1),
		false,
	]


func _guide_next() -> void:
	var states := _guide_states()
	var index := states.find(false)
	if index < 0:
		_start_battle()
		return
	match index:
		0:
			_show_weapon_picker()
		1:
			var gained := Economy.collect_all()
			_toast("已收齐未领取的产业物资" if not gained.is_empty() else "产业物资还没到收取时机")
			_refresh()
		2:
			_focus_on("barracks")
			# 指引按钮直接把建筑卷宗打开，玩家不用再猜“要自己点哪”。
			_open_context("barracks")
		3:
			# 教学数值验证：15 人 + 两座廉价塔才能稳定守住；先引导建第二座塔，木墙作可选项。
			if not Run.tower_built(0):
				_focus_on("tower_0")
				_open_context("tower_0")
			elif not Run.tower_built(1):
				_focus_on("tower_1")
				_open_context("tower_1")
			else:
				_focus_on("wall")
				_open_context("wall")
		_:
			_start_battle()


func _refresh_guide() -> void:
	if guide_labels.is_empty():
		return
	var states := _guide_states()
	var texts := ["选定趁手兵器", "征收三处产业物资", "招募 18 名守军", "建满 2 座塔", "开始决战"]
	var next_index := states.find(false)
	for i in mini(states.size(), guide_labels.size()):
		var line := guide_labels[i]
		line.text = ("✔ " if states[i] else ("▶ " if i == next_index else "○ ")) + texts[i]
		line.add_theme_color_override("font_color", UIKit.COL_JADE if states[i] else (UIKit.COL_GOLD_BRIGHT if i == next_index else UIKit.COL_MUTED))
	if guide_hint_label != null:
		var hints := [
			"点左侧「去选武器」，在本局主武器里选一把。",
			"点左侧「一键收取」，收齐农田、伐木场、市集的物资。",
			"点左侧「去兵营」，招募 18 名守军（约 12 长枪 + 6 弓箭）；开战后无法补兵。",
			"点左侧「去城门/塔位」，先建满 2 座塔；有余力再升木墙。",
			"整备完成，点「开始决战」。",
		]
		guide_hint_label.text = hints[clampi(next_index, 0, hints.size() - 1)]
	if guide_action_button != null:
		var labels := ["去选武器", "一键收取", "去兵营", "去塔位", "开始决战"]
		guide_action_button.text = labels[clampi(next_index, 0, labels.size() - 1)]
		guide_action_button.disabled = false


func _apply_town_ui() -> void:
	_refresh()


func _toast(text: String) -> void:
	_toast_style(UIKit.COL_GOLD)
	toast_label.text = text
	toast_panel.visible = true
	toast_left = 2.2


func _toast_style(color: Color) -> void:
	var st := toast_panel.get_theme_stylebox("panel") as StyleBoxFlat
	if st != null:
		st.border_color = color
	toast_label.add_theme_color_override("font_color", color.lightened(0.1))


## 失败反馈：红色提示 + 卷宗面板左右轻晃。
func _toast_fail(text: String) -> void:
	_toast(text)
	_toast_style(Color(0.92, 0.38, 0.30))
	AudioManager.play_sfx("ui_click", -10.0)
	if _context_open() and not Meta.qa_mode:
		var x := context_panel.position.x
		var tw := context_panel.create_tween()
		for dx: float in [10.0, -8.0, 6.0, -3.0, 0.0]:
			tw.tween_property(context_panel, "position:x", x + dx, 0.045)


# ---------------------------------------------------------------- 点击反馈与聚焦

func _marker(prep_id: String) -> Area3D:
	for m: Area3D in markers:
		if is_instance_valid(m) and String(m.get_meta("prep_id", "")) == prep_id:
			return m
	return null


func _focus_on(prep_id: String) -> void:
	var area := _marker(prep_id)
	if area == null:
		return
	if prep_id.begins_with("tower_"):
		# 塔位贴城墙：把镜头转到城外正面，避免塔身被墙体挡住。
		pivot_target = area.position + Vector3(0, 3.2, 0)
		cam_yaw_target = 0.0
		cam_pitch_target = 0.34
		cam_dist_target = 38.0
	else:
		pivot_target = PIVOT.lerp(area.position + Vector3(0, 2, 0), 0.65)
		cam_dist_target = CAM_DIST_MIN + 4.0
		cam_yaw_target = cam_yaw_home
		cam_pitch_target = cam_pitch_home
	_open_context(prep_id)


func _reset_view() -> void:
	pivot_target = PIVOT
	cam_dist_target = 60.0
	cam_yaw_target = cam_yaw_home
	cam_pitch_target = cam_pitch_home


func _unlit_add(color: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.albedo_color = color
	return m


## 经营成功的反馈：光柱 + 地面冲击环 + 火星 + 上浮文字 + 匾额弹跳 + 建筑灯闪亮。
## 纯呈现层，不改任何数据；QA 模式下跳过。
func _celebrate(prep_id: String, text: String = "", big: bool = false) -> void:
	if Meta.qa_mode:
		return
	AudioManager.play_sfx("upgrade", -10.0)
	var area := _marker(prep_id)
	if area == null:
		return
	var color: Color = _info(prep_id).get("color", MARKER_COLOR)
	var is_tower := prep_id.begins_with("tower_")
	var fx_root := Node3D.new()
	fx_root.position = area.position
	add_child(fx_root)
	_spawn_upgrade_asset(fx_root, prep_id)

	var pillar := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.7
	cyl.bottom_radius = 1.3 if is_tower else 1.9
	cyl.height = 11.0
	cyl.radial_segments = 24
	cyl.cap_top = false
	cyl.cap_bottom = false
	pillar.mesh = cyl
	var pm := _unlit_add(Color(color.r, color.g, color.b, 0.5))
	pillar.material_override = pm
	pillar.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pillar.position.y = 5.5
	pillar.scale = Vector3(0.35, 0.15, 0.35)
	fx_root.add_child(pillar)

	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 1.0
	tm.outer_radius = 1.22
	tm.ring_segments = 48
	ring.mesh = tm
	var rm := _unlit_add(Color(color.r, color.g, color.b, 0.9))
	ring.material_override = rm
	ring.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ring.position.y = 0.2
	fx_root.add_child(ring)

	var sparks := CPUParticles3D.new()
	sparks.one_shot = true
	sparks.amount = (14 if Meta.reduced_vfx else 34) * (2 if big else 1)
	sparks.lifetime = 1.1
	sparks.explosiveness = 0.85
	sparks.direction = Vector3.UP
	sparks.spread = 32.0
	sparks.initial_velocity_min = 4.0
	sparks.initial_velocity_max = 9.5
	sparks.gravity = Vector3(0, -7.0, 0)
	sparks.scale_amount_min = 0.10
	sparks.scale_amount_max = 0.22
	var spark_mesh := SphereMesh.new()
	spark_mesh.radius = 0.5
	spark_mesh.height = 1.0
	spark_mesh.radial_segments = 6
	spark_mesh.rings = 3
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	sm.vertex_color_use_as_albedo = true
	spark_mesh.material = sm
	sparks.mesh = spark_mesh
	sparks.color = color.lightened(0.35)
	sparks.position.y = 1.6
	fx_root.add_child(sparks)
	sparks.emitting = true

	var plaque_y := 4.2 if is_tower else 6.3
	var float_label: Label3D = null
	if text != "":
		float_label = Label3D.new()
		float_label.text = text
		float_label.font = UIKit.title_font()
		float_label.font_size = 66 if big else 54
		float_label.pixel_size = 0.012
		float_label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		float_label.no_depth_test = true
		float_label.render_priority = 4
		float_label.outline_size = 12
		float_label.outline_modulate = Color(0.06, 0.03, 0.01, 0.95)
		float_label.modulate = Color(1.0, 0.90, 0.62)
		float_label.position.y = plaque_y + 0.9
		fx_root.add_child(float_label)

	var tw := fx_root.create_tween()
	tw.set_parallel(true)
	tw.tween_property(pillar, "scale", Vector3.ONE, 0.22).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)
	tw.tween_property(pm, "albedo_color:a", 0.0, 0.75).set_delay(0.18)
	tw.tween_property(ring, "scale", Vector3(4.2, 1.0, 4.2), 0.7).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
	tw.tween_property(rm, "albedo_color:a", 0.0, 0.7)
	if float_label != null:
		tw.tween_property(float_label, "position:y", plaque_y + 2.8, 1.25).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_CUBIC)
		tw.tween_property(float_label, "modulate:a", 0.0, 0.5).set_delay(0.8)
		tw.tween_property(float_label, "outline_modulate:a", 0.0, 0.5).set_delay(0.8)
	tw.chain().tween_interval(0.25)
	tw.chain().tween_callback(fx_root.queue_free)

	var fx: Dictionary = marker_fx.get(prep_id, {})
	if not fx.is_empty():
		var light: OmniLight3D = fx["light"]
		light.light_energy = 7.0
		for key: String in ["plaque", "label"]:
			var n: Node3D = fx[key]
			var bounce := n.create_tween()
			bounce.tween_property(n, "scale", Vector3(1.28, 1.28, 1.28), 0.09).set_ease(Tween.EASE_OUT)
			bounce.tween_property(n, "scale", Vector3.ONE, 0.28).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_BACK)


## ART-005：升级木架/金块/彩纸，挂在建筑脚底；按建筑占地缩放 X/Z，按高度缩放 Y。
func _spawn_upgrade_asset(parent: Node3D, prep_id: String) -> void:
	if Meta.reduced_vfx:
		return
	var path := "res://assets/glb/vfx/vfx_upgrade.glb"
	if not ResourceLoader.exists(path):
		return
	var packed := load(path)
	if not (packed is PackedScene):
		return
	var node := (packed as PackedScene).instantiate() as Node3D
	if node == null:
		return
	parent.add_child(node)
	var dims := _outline_size(prep_id)
	node.scale = Vector3(
		maxf(0.1, dims.x / 4.0),
		maxf(0.1, dims.y / 3.4),
		maxf(0.1, dims.z / 4.0)
	)
	VoxelModel.apply_vertex_colors(node)
	var player := node.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var life := 1.35
	if player != null and player.has_animation("play"):
		player.play("play")
		life = maxf(0.3, player.get_animation("play").length + 0.12)
	var cleanup := node.create_tween()
	cleanup.tween_interval(life)
	cleanup.tween_callback(node.queue_free)


func _open_prep_cards() -> void:
	if prep_cards_taken >= Run.prep_card_limit or modal_open:
		return
	var hero_ranged := String(Content.weapon(Run.hero_weapon).get("type", "melee")) == "ranged"
	var pool: Array = Content.prep_combat_cards(Run.hero_weapon, hero_ranged)
	if pool.is_empty():
		return
	var taken_ids: Array[String] = []
	for entry: Variant in Run.taken_upgrades:
		if entry is Dictionary:
			taken_ids.append(String(entry.get("id", "")))
	var available: Array = []
	for card: Variant in pool:
		if card is Dictionary and not taken_ids.has(String(card.get("id", ""))):
			available.append(card)
	pool = available
	if pool.is_empty():
		return
	var rng := Run.rng_tag("prep_%d" % prep_cards_taken)
	var picks: Array = []
	var remaining := pool.duplicate()
	while picks.size() < 3 and not remaining.is_empty():
		var index := rng.randi_range(0, remaining.size() - 1)
		picks.append(remaining[index])
		remaining.remove_at(index)
	_close_context()
	_set_hovered("")
	modal_open = true
	UpgradeOverlay.open(ui_root, "整军议事 · 三选一", picks, _apply_prep_card)


func _apply_prep_card(card: Dictionary) -> void:
	var effects: Dictionary = card.get("effects", {})
	for key: String in effects.keys():
		if key == "recruit_discount" or key == "tower_discount":
			Run.grant(key, float(effects[key]))
			continue
		Run.add_modifier(key, float(effects[key]))
		if key == "reserve_bonus":
			Economy.add_reserve_bonus(float(effects[key]))
	var grants: Dictionary = card.get("grants", {})
	for key: String in grants.keys():
		Run.grant(key, grants[key])
	var stock_gain: Dictionary = card.get("stock_gain", {})
	for key: String in stock_gain.keys():
		Economy.add_resource(key, float(stock_gain[key]))
	prep_cards_taken += 1
	Run.prep_cards_taken = prep_cards_taken
	Run.taken_upgrades.append({"phase": "prep", "id": String(card.get("id", "")), "name": String(card.get("name", "")), "desc": String(card.get("desc", ""))})
	Run.refresh_bonds()
	modal_open = false
	_refresh()


func _show_weapon_picker() -> void:
	if modal_open or Run.weapon_picked:
		return
	modal_open = true
	var overlay := Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_root.add_child(overlay)
	UIKit.full_rect(overlay)
	UIKit.background(overlay, Color(0.02, 0.018, 0.015, 0.86))
	var center := CenterContainer.new()
	overlay.add_child(center)
	UIKit.full_rect(center)
	var picker_handheld := Platform.is_handheld()
	var panel := UIKit.frame_panel(Color(0.105, 0.09, 0.074, 0.99), Color(0.06, 0.052, 0.043, 0.99), UIKit.COL_GOLD, 14 if picker_handheld else 28, 10 if picker_handheld else 22, true)
	panel.custom_minimum_size = Vector2(760, 0) if picker_handheld else Vector2(1050, 0)
	center.add_child(panel)
	var box := UIKit.vbox(12)
	panel.add_child(box)
	box.add_child(UIKit.title("择定主战兵器", 24 if picker_handheld else 34, UIKit.COL_GOLD))
	box.add_child(UIKit.label("选一把趁手的兵器；备战期间仍可在铁匠铺更换。", 12 if picker_handheld else 14, UIKit.COL_MUTED))
	var grid := GridContainer.new()
	grid.columns = 5
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(grid)
	var roles := {"sword": "稳守反击", "spear": "长距穿刺", "bow": "游走点杀", "firelance": "近距爆发", "miaodao": "阔面横扫"}
	var pick_focused := false
	for entry: Variant in Content.list_of("weapons"):
		if not (entry is Dictionary):
			continue
		var w: Dictionary = entry
		var wid := String(w.get("id", ""))
		var card := UIKit.styled_panel(Color(0.16, 0.14, 0.115, 0.98), Color(0.58, 0.45, 0.28, 0.65), 1, 4, 12, 10)
		card.custom_minimum_size = Vector2(128, 0) if picker_handheld else Vector2(190, 0)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		grid.add_child(card)
		var cb := UIKit.vbox(5)
		cb.size_flags_vertical = Control.SIZE_EXPAND_FILL
		card.add_child(cb)
		var name_row := UIKit.hbox(4)
		name_row.custom_minimum_size = Vector2(0, 28)
		cb.add_child(name_row)
		name_row.add_child(UIKit.title(String(w.get("name", wid)), 15 if picker_handheld else 21, UIKit.COL_GOLD))
		if wid in ["sword", "bow"]:
			name_row.add_child(UIKit.chip("新手推荐", UIKit.COL_JADE, 10))
		cb.add_child(UIKit.label(String(roles.get(wid, "主战")), 10 if picker_handheld else 12, UIKit.COL_JADE))
		cb.add_child(UIKit.label("伤害 %d · 间隔 %.2fs" % [int(w.get("damage", 0)), float(w.get("interval", 0.5))], 9 if picker_handheld else 11, UIKit.COL_MUTED))
		cb.add_child(UIKit.label("射程 %.1f · %s" % [float(w.get("range", 0)), "远程" if String(w.get("type", "")) == "ranged" else "近战"], 9 if picker_handheld else 11, UIKit.COL_MUTED))
		var skill: Dictionary = w.get("skill", {})
		cb.add_child(UIKit.label("E · " + String(skill.get("name", "技能")), 10 if picker_handheld else 12, UIKit.COL_GOLD))
		var desc := UIKit.label(String(w.get("desc", "")), 10 if picker_handheld else 11, UIKit.COL_MUTED)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		desc.custom_minimum_size = Vector2(104, 62) if picker_handheld else Vector2(160, 64)
		desc.size_flags_vertical = Control.SIZE_EXPAND_FILL
		cb.add_child(desc)
		var fill := Control.new()
		fill.custom_minimum_size = Vector2(0, 4)
		fill.size_flags_vertical = Control.SIZE_EXPAND_FILL
		fill.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cb.add_child(fill)
		var pick := UIKit.button("择定", func() -> void:
			Run.hero_weapon = wid
			Run.weapon_picked = true
			overlay.queue_free()
			modal_open = false
			_refresh()
			_toast("主战兵器：" + String(w.get("name", wid)))
		, 0)
		pick.custom_minimum_size = Vector2(0, 34)
		cb.add_child(pick)
		if Platform.is_gamepad_mode() and not pick_focused:
			pick_focused = true
			pick.grab_focus.call_deferred()
	var skip := UIKit.ghost_button("沿用盾刀", func() -> void:
		Run.hero_weapon = "sword"
		Run.weapon_picked = true
		overlay.queue_free()
		modal_open = false
		_refresh()
	, 0, 15)
	skip.size_flags_horizontal = Control.SIZE_SHRINK_END
	box.add_child(skip)


func _show_intro(mark_seen: bool = false) -> void:
	var narrative: Dictionary = Content.chapter_narrative(Run.chapter_id)
	if narrative.is_empty():
		return
	if mark_seen:
		Meta.set_flag("chapter_intro_" + Run.chapter_id, true)
	_close_context()
	_set_hovered("")
	modal_open = true
	var overlay := Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_root.add_child(overlay)
	UIKit.full_rect(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.74)
	overlay.add_child(dim)
	UIKit.full_rect(dim)
	var center := CenterContainer.new()
	overlay.add_child(center)
	UIKit.full_rect(center)
	var panel := UIKit.paper_panel(UIKit.COL_BRONZE)
	panel.custom_minimum_size = Vector2(700, 0) if Platform.is_handheld() else Vector2(720, 0) if Platform.is_handheld() else Vector2(780, 0)
	center.add_child(panel)
	var box := UIKit.vbox(12)
	panel.add_child(box)
	var wide_path := "res://assets/ui/chapters/%s_wide.png" % Run.chapter_id
	if ResourceLoader.exists(wide_path):
		var wide := TextureRect.new()
		wide.texture = load(wide_path) as Texture2D
		wide.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		wide.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		wide.custom_minimum_size = Vector2(0, 232)
		wide.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(wide)
	box.add_child(UIKit.label("战役纪事", 14, Color(0.50, 0.36, 0.20)))
	box.add_child(UIKit.title(String(narrative.get("title", "")), 34, UIKit.COL_RED))
	box.add_child(UIKit.ornament(720.0, Color(0.50, 0.36, 0.20, 0.6)))
	var intro := UIKit.label(String(narrative.get("intro", "")), 17, UIKit.COL_INK)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(intro)
	var disclaimer := UIKit.label(String(narrative.get("disclaimer", "")), 13, Color(0.50, 0.36, 0.20))
	disclaimer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(disclaimer)
	var go := UIKit.primary_button("整备出征", func() -> void:
		overlay.queue_free()
		modal_open = false
		_after_intro()
	, 220, 19)
	go.size_flags_horizontal = Control.SIZE_SHRINK_END
	box.add_child(go)
	go.grab_focus.call_deferred()


func _after_intro() -> void:
	if bool(Run.chapter.get("tutorial", false)) and not Meta.has_flag("tutorial_prep_seen"):
		_show_tutorial_panel()
	elif not Run.weapon_picked:
		_show_weapon_picker()


## 首战教程：一次性弹窗，把五步备战顺序讲清楚；之后左侧保留勾选清单。
func _show_tutorial_panel() -> void:
	if modal_open:
		return
	modal_open = true
	var overlay := Control.new()
	overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	ui_root.add_child(overlay)
	UIKit.full_rect(overlay)
	var dim := ColorRect.new()
	dim.color = Color(0.012, 0.016, 0.02, 0.84)
	overlay.add_child(dim)
	UIKit.full_rect(dim)
	var center := CenterContainer.new()
	overlay.add_child(center)
	UIKit.full_rect(center)
	var panel := UIKit.frame_panel(Color(0.075, 0.068, 0.057, 0.99), Color(0.045, 0.039, 0.032, 0.99), UIKit.COL_GOLD, 22, 20, true)
	panel.custom_minimum_size = Vector2(700, 0) if Platform.is_handheld() else Vector2(720, 0)
	center.add_child(panel)
	var box := UIKit.vbox(8)
	panel.add_child(box)
	box.add_child(UIKit.title("首战备守 · 跟着做", 34, UIKit.COL_GOLD))
	box.add_child(UIKit.label("不用背说明。按左侧指引逐项完成；游戏会带你找到对应建筑，做过的步骤会自动打勾。", 14, UIKit.COL_MUTED))
	box.add_child(UIKit.ornament(620.0, Color(0.72, 0.56, 0.30, 0.8), true))
	var steps := [
		["选武器", "去铁匠铺选一把本局主武器。第一次玩推荐盾刀，容错最高。"],
		["收物资 + 招兵", "一键收取三处产业，再去兵营招募 18 名守军（约 12 长枪 + 6 弓箭）。"],
		["加固防线", "建 2 座塔（推荐弓箭塔 + 弩箭塔），有余力再升木墙，然后开始决战。"],
	]
	for i in steps.size():
		var row := UIKit.hbox(12)
		box.add_child(row)
		row.add_child(UIKit.seal(str(i + 1), 34))
		var text_box := UIKit.vbox(1)
		text_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(text_box)
		var step_title := UIKit.label(String(steps[i][0]), 16, UIKit.COL_TEXT)
		text_box.add_child(step_title)
		var desc := UIKit.label(String(steps[i][1]), 13, UIKit.COL_MUTED)
		desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		text_box.add_child(desc)
	var row := UIKit.hbox(10)
	box.add_child(row)
	row.add_child(UIKit.ghost_button("跳过教学", func() -> void:
		Meta.set_flag("tutorial_prep_seen", true)
		overlay.queue_free()
		modal_open = false
		if not Run.weapon_picked:
			_show_weapon_picker()
	, 0, 16))
	row.add_child(UIKit.hspacer())
	var go := UIKit.primary_button("开始第一步", func() -> void:
		Meta.set_flag("tutorial_prep_seen", true)
		overlay.queue_free()
		modal_open = false
		_guide_next()
	, 220, 19)
	go.size_flags_horizontal = Control.SIZE_SHRINK_END
	row.add_child(go)
	go.grab_focus.call_deferred()


## 军阵双色条：前排近战 vs 后排远程。
class MusterBar extends Control:
	var front: int = 0
	var back: int = 0

	func _draw() -> void:
		var total := maxi(1, front + back)
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color(0.053, 0.048, 0.041, 0.95))
		var fw := r.size.x * float(front) / float(total)
		draw_rect(Rect2(r.position, Vector2(fw, r.size.y)), Color(0.78, 0.34, 0.24))
		draw_rect(Rect2(r.position + Vector2(fw, 0), Vector2(r.size.x - fw, r.size.y)), Color(0.34, 0.58, 0.86))
		draw_line(Vector2(0, r.size.y - 1), Vector2(r.size.x, r.size.y - 1), Color(0.675, 0.614, 0.516, 0.7), 1.0)
