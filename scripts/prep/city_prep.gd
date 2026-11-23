extends Node3D
## 3D 城池备战：在永昌堡城内点击建筑经营，而不是在文字表格里操作。
## 只保留“升级建筑”，不加入建造/摆放；战斗前仍不限时。

const SPEEDS := [1.0, 4.0, 8.0]
const MARKER_COLOR := Color(0.95, 0.72, 0.28)

var fort: FortBuilder
var camera: Camera3D
var ui_root: Control
var resource_label: Label
var rate_label: Label
var hint_label: Label
var context_panel: PanelContainer
var context_box: VBoxContainer
var toast_label: Label
var toast_left: float = 0.0
var speed_mult: float = 4.0
var refresh_timer: float = 0.0
var prep_cards_taken: int = 0
var modal_open: bool = false
var markers: Array[Area3D] = []
var selected_id: String = ""


func _ready() -> void:
	if not Run.started:
		Flow.to_chapter_select.call_deferred()
		return
	AudioManager.play_music("prep")
	_setup_environment()
	_setup_city()
	_setup_camera()
	_setup_ui()
	_build_markers()
	_refresh()
	if not Meta.qa_mode and not Meta.has_flag("chapter_intro_" + Run.chapter_id):
		_show_intro(true)


func _setup_environment() -> void:
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = Color(0.035, 0.07, 0.12)
	sky_material.sky_horizon_color = Color(0.15, 0.23, 0.29)
	sky_material.sky_curve = 0.10
	sky_material.ground_bottom_color = Color(0.012, 0.018, 0.022)
	sky_material.ground_horizon_color = Color(0.07, 0.09, 0.10)
	var sky := Sky.new()
	sky.sky_material = sky_material
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_energy = 1.05
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = 1.2
	env.fog_enabled = true
	env.fog_light_color = Color(0.10, 0.14, 0.18)
	env.fog_density = 0.0022
	world_env.environment = env
	add_child(world_env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-48.0, -32.0, 0.0)
	sun.light_color = Color(0.70, 0.80, 1.0)
	sun.light_energy = 1.25
	sun.shadow_enabled = true
	add_child(sun)


func _setup_city() -> void:
	fort = FortBuilder.new()
	fort.name = "City"
	add_child(fort)
	fort.build()


func _setup_camera() -> void:
	camera = Camera3D.new()
	camera.fov = 42.0
	camera.current = true
	add_child(camera)
	camera.position = Vector3(34, 34, -68)
	camera.look_at(Vector3(0, 2, -29), Vector3.UP)


func _setup_ui() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 4
	add_child(layer)
	ui_root = Control.new()
	layer.add_child(ui_root)
	UIKit.full_rect(ui_root)
	UIKit.apply(ui_root)

	var top := UIKit.panel(UIKit.COL_PANEL)
	top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	top.offset_left = 18
	top.offset_right = -18
	top.offset_top = 14
	top.offset_bottom = 110
	ui_root.add_child(top)
	var row := UIKit.hbox(14)
	top.add_child(row)
	var title_box := UIKit.vbox(2)
	title_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(title_box)
	title_box.add_child(UIKit.label(String(Run.chapter.get("name", "永昌堡")) + " · 城池经营", 25, UIKit.COL_GOLD))
	title_box.add_child(UIKit.label("点击城内的农田/渔港、伐木场、市集、兵营、铁匠铺、城门与塔位进行经营。", 14, UIKit.COL_MUTED))
	resource_label = UIKit.label("", 17)
	title_box.add_child(resource_label)
	rate_label = UIKit.label("", 13, UIKit.COL_MUTED)
	title_box.add_child(rate_label)

	var speed_box := UIKit.vbox(2)
	row.add_child(speed_box)
	speed_box.add_child(UIKit.label("经营快进", 13, UIKit.COL_MUTED))
	var speed_row := UIKit.hbox(4)
	speed_box.add_child(speed_row)
	for mult: float in SPEEDS:
		var b := UIKit.button("×%d" % int(mult), func() -> void: _set_speed(mult), 54)
		speed_row.add_child(b)
	row.add_child(UIKit.button("整军议事", _open_prep_cards, 110))
	row.add_child(UIKit.button("章节纪事", _show_intro, 110))
	row.add_child(UIKit.button("图鉴", func() -> void: CodexPanel.open(ui_root), 90))
	row.add_child(UIKit.button("返回章节", func() -> void: Flow.to_chapter_select(), 110))
	var start := UIKit.button("开始决战", _start_battle, 170)
	start.add_theme_font_size_override("font_size", 18)
	row.add_child(start)

	context_panel = UIKit.panel(UIKit.COL_PANEL_LIGHT)
	context_panel.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	context_panel.offset_left = 18
	context_panel.offset_right = 520
	context_panel.offset_top = -390
	context_panel.offset_bottom = -18
	context_panel.visible = false
	ui_root.add_child(context_panel)
	var scroll := ScrollContainer.new()
	context_panel.add_child(scroll)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	context_box = UIKit.vbox(6)
	context_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(context_box)

	hint_label = UIKit.label("点击建筑进行经营；高亮环表示可交互。", 14, UIKit.COL_GOLD)
	hint_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	hint_label.offset_left = -430
	hint_label.offset_right = -20
	hint_label.offset_top = -52
	hint_label.offset_bottom = -16
	ui_root.add_child(hint_label)

	toast_label = UIKit.label("", 16, UIKit.COL_GOLD)
	toast_label.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	toast_label.offset_left = -240
	toast_label.offset_right = 240
	toast_label.offset_top = -44
	toast_label.offset_bottom = -12
	ui_root.add_child(toast_label)


func _build_markers() -> void:
	_add_marker("farm", Vector3(-23, 0, -27), "农田/渔港", Color(0.55, 0.78, 0.42))
	_add_marker("logging", Vector3(11, 0, -27.5), "伐木场", Color(0.72, 0.55, 0.34))
	_add_marker("trade", Vector3(23, 0, -28), "市集", Color(0.88, 0.70, 0.34))
	_add_marker("barracks", Vector3(-17, 0, -37), "兵营", Color(0.80, 0.42, 0.34))
	_add_marker("armory", Vector3(18, 0, -36), "铁匠铺", Color(0.88, 0.52, 0.30))
	_add_marker("wall", Vector3(0, 0, -19.2), "城门 / 城墙", Color(0.68, 0.72, 0.78))
	for i in fort.tower_positions.size():
		_add_marker("tower_%d" % i, fort.tower_positions[i], "塔位 %d" % (i + 1), Color(0.65, 0.58, 0.92))


func _add_marker(prep_id: String, pos: Vector3, text: String, color: Color) -> void:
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

	var ring := MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = 1.55
	ring_mesh.outer_radius = 1.85
	ring_mesh.rings = 6
	ring_mesh.ring_segments = 28
	ring.mesh = ring_mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = 1.4
	ring.material_override = material
	ring.position.y = 4.9
	area.add_child(ring)

	var label := Label3D.new()
	label.text = text
	label.font_size = 30
	label.pixel_size = 0.012
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.no_depth_test = true
	label.outline_size = 8
	label.outline_modulate = Color(0.04, 0.03, 0.02, 0.95)
	label.modulate = color.lightened(0.25)
	label.position.y = 4.6
	area.add_child(label)
	markers.append(area)


func _unhandled_input(event: InputEvent) -> void:
	if modal_open or context_panel.visible:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		if camera == null:
			return
		var from := camera.project_ray_origin(event.position)
		var to := from + camera.project_ray_normal(event.position) * 200.0
		var query := PhysicsRayQueryParameters3D.create(from, to)
		query.collide_with_areas = true
		query.collide_with_bodies = false
		query.collision_mask = 1
		var hit := get_world_3d().direct_space_state.intersect_ray(query)
		if not hit.is_empty():
			var collider: Variant = hit.get("collider")
			if collider is Area3D and collider.has_meta("prep_id"):
				_open_context(String(collider.get_meta("prep_id")))


func _open_context(prep_id: String) -> void:
	selected_id = prep_id
	modal_open = true
	context_panel.visible = true
	for child: Node in context_box.get_children():
		child.queue_free()
	var close_row := UIKit.hbox(6)
	context_box.add_child(close_row)
	var title := ""
	if prep_id.begins_with("tower_"):
		title = "防御塔位 %s" % prep_id.trim_prefix("tower_")
	else:
		title = {"farm": "农田/渔港", "logging": "伐木场", "trade": "市集", "barracks": "兵营", "armory": "铁匠铺", "wall": "城门 / 城墙"}.get(prep_id, prep_id)
	close_row.add_child(UIKit.label(title, 22, UIKit.COL_GOLD))
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	close_row.add_child(gap)
	close_row.add_child(UIKit.button("关闭", _close_context, 76))

	if prep_id in ["farm", "logging", "trade"]:
		_make_industry_context(prep_id)
	elif prep_id == "barracks":
		_make_barracks_context()
	elif prep_id == "armory":
		_make_armory_context()
	elif prep_id == "wall":
		_make_wall_context()
	elif prep_id.begins_with("tower_"):
		_make_tower_context(int(prep_id.trim_prefix("tower_")))


func _close_context() -> void:
	context_panel.visible = false
	modal_open = false
	selected_id = ""


func _make_industry_context(industry_id: String) -> void:
	var industry := Content.industry(industry_id)
	var level := int(Economy.levels.get(industry_id, 0))
	var cost := Economy.industry_cost(industry_id)
	context_box.add_child(UIKit.label("等级 %d ｜ 产出 %.2f/s ｜ 资源：%s" % [level, Economy.rate_for(industry_id), String(industry.get("resource", ""))], 15))
	context_box.add_child(UIKit.label(String(industry.get("desc", "")), 13, UIKit.COL_MUTED))
	var row := UIKit.hbox(6)
	context_box.add_child(row)
	var upgrade := UIKit.button("升级（%s）" % UIKit.cost_text(cost), func() -> void:
		if Economy.upgrade_industry(industry_id):
			_refresh()
			_open_context(industry_id)
		else:
			_toast("资源不足或已达上限")
	, 0)
	upgrade.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(upgrade)
	var policy := UIKit.button("设为主攻方案", func() -> void:
		Economy.set_policy(industry_id)
		_apply_town_ui()
		_toast("一键方案：" + String(industry.get("name", industry_id)))
	, 0)
	policy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(policy)
	context_box.add_child(UIKit.label("当前主攻：%s" % String(Content.industry(Economy.policy).get("name", Economy.policy)), 13, UIKit.COL_BLUE))


func _make_barracks_context() -> void:
	context_box.add_child(UIKit.label("已招募 %d / %d 人；开战后不能补兵。" % [Run.total_units(), Run.capacity()], 14, UIKit.COL_MUTED))
	for entry: Variant in Content.list_of("units"):
		if not (entry is Dictionary):
			continue
		var unit_id := String(entry.get("id", ""))
		var unit: Dictionary = entry
		var panel := UIKit.panel(UIKit.COL_PANEL)
		context_box.add_child(panel)
		var box := UIKit.vbox(3)
		panel.add_child(box)
		var top := UIKit.hbox(4)
		box.add_child(top)
		top.add_child(UIKit.label("%s ×%d" % [String(unit.get("name", unit_id)), Run.count_of(unit_id)], 15))
		var route_label: String = String({"horde": "人海", "elite": "精兵", "balanced": "均衡"}.get(Run.route_of(unit_id), "均衡"))
		top.add_child(UIKit.label("数量 Lv.%d ｜ 质量 Lv.%d ｜ %s" % [Run.quantity_level_of(unit_id), Run.quality_level_of(unit_id), route_label], 12, UIKit.COL_MUTED))
		var qty := UIKit.button("扩编 +2", func() -> void:
			if Run.upgrade_quantity(unit_id):
				_open_context("barracks")
				_refresh()
			else:
				_toast("资源/兵力上限不足")
		, 82)
		qty.disabled = Run.quantity_level_of(unit_id) >= 3
		top.add_child(qty)
		var qual_name: String = "民兵" if Run.quality_level_of(unit_id) == 0 else ("士兵" if Run.quality_level_of(unit_id) == 1 else "精英")
		var qual := UIKit.button("精训 → " + ("士兵" if Run.quality_level_of(unit_id) == 0 else "精英"), func() -> void:
			if Run.upgrade_quality(unit_id):
				_open_context("barracks")
				_refresh()
			else:
				_toast("资源不足或已是精英")
		, 102)
		qual.disabled = Run.quality_level_of(unit_id) >= 2
		top.add_child(qual)
		var add1 := UIKit.button("+1", func() -> void: _recruit(unit_id, 1), 48)
		top.add_child(add1)
		var add5 := UIKit.button("+5", func() -> void: _recruit(unit_id, 5), 48)
		top.add_child(add5)
		box.add_child(UIKit.label("单价 " + UIKit.cost_text(Run.unit_cost(unit_id)) + " ｜ 当前：" + qual_name, 12, UIKit.COL_MUTED))

func _recruit(unit_id: String, amount: int) -> void:
	var space := Run.capacity() - Run.total_units()
	if amount > space:
		_toast("兵力上限不足")
		return
	var cost := Run.total_cost_for(unit_id, Run.route_of(unit_id), amount)
	if not Economy.try_spend(cost):
		_toast("资源不足：" + UIKit.cost_text(cost))
		return
	Run.roster[unit_id]["count"] = int(Run.roster[unit_id].get("count", 0)) + amount
	_refresh()
	_open_context("barracks")


func _make_armory_context() -> void:
	context_box.add_child(UIKit.label("主武器本局锁定；选择后出城时生效。", 14, UIKit.COL_MUTED))
	for entry: Variant in Content.list_of("weapons"):
		if not (entry is Dictionary):
			continue
		var weapon_id := String(entry.get("id", ""))
		var selected := Run.hero_weapon == weapon_id
		var b := UIKit.button(("✓ " if selected else "") + String(entry.get("name", weapon_id)), func() -> void:
			Run.hero_weapon = weapon_id
			_open_context("armory")
			_refresh()
		, 0)
		b.disabled = selected
		context_box.add_child(b)
		context_box.add_child(UIKit.label(String(entry.get("desc", "")), 12, UIKit.COL_MUTED))


func _make_wall_context() -> void:
	context_box.add_child(UIKit.label("城墙材质（本局外观）：木 / 土 / 石。", 14, UIKit.COL_MUTED))
	for material: String in ["earth", "wood", "stone"]:
		var names := {"earth": "一级·土墙", "wood": "二级·木墙", "stone": "三级·石墙"}
		var b := UIKit.button(("✓ " if Run.wall_material == material else "") + names[material], func() -> void:
			Run.set_wall_material(material)
			_toast("城墙材质：" + names[material] + "（重新进入本场景生效）")
			_open_context("wall")
		, 0)
		b.disabled = Run.wall_material == material
		context_box.add_child(b)


func _make_tower_context(index: int) -> void:
	if index < 0 or index >= Run.tower_slots.size():
		return
	context_box.add_child(UIKit.label("战前改型立即生效；战中改造需付费施工。", 13, UIKit.COL_MUTED))
	for type_id: String in ["bow_tower", "cannon_tower", "firelance_tower"]:
		var selected := Run.tower_slots[index] == type_id
		var cost := Run.tower_cost(Content.tower(type_id).get("cost", {}))
		var b := UIKit.button(("✓ " if selected else "") + String(Content.tower(type_id).get("name", type_id)) + "  " + UIKit.cost_text(cost), func() -> void:
			if Run.tower_slots[index] == type_id:
				return
			if not Economy.try_spend(cost):
				_toast("资源不足")
				return
			Run.tower_slots[index] = type_id
			_open_context("tower_%d" % index)
			_refresh()
		, 0)
		b.disabled = selected
		context_box.add_child(b)


func _set_speed(mult: float) -> void:
	speed_mult = mult
	_toast("经营速度 ×%d" % int(mult))


func _start_battle() -> void:
	if Run.total_units() == 0:
		_toast("没有友军也可以开战，但风险很高")
	Flow.begin_battle()


func _process(delta: float) -> void:
	if not Run.started:
		return
	Economy.production_tick(delta * speed_mult)
	refresh_timer -= delta
	if refresh_timer <= 0.0:
		refresh_timer = 0.28
		_refresh()
	if toast_left > 0.0:
		toast_left -= delta
		toast_label.visible = toast_left > 0.0


func _refresh() -> void:
	if resource_label == null:
		return
	resource_label.text = "食物 %.0f ｜ 建材 %.0f ｜ 黄金 %.0f ｜ 兵力 %d/%d" % [
		Economy.amount("food"), Economy.amount("materials"), Economy.amount("gold"),
		Run.total_units(), Run.capacity(),
	]
	var rates := Economy.rates_by_resource()
	rate_label.text = "产出 食 %.1f/s  材 %.1f/s  金 %.1f/s ｜ 聚落 Lv.%d (+%d%%) ｜ 主攻：%s ｜ 剩余储量 %d%%" % [
		float(rates.get("food", 0.0)), float(rates.get("materials", 0.0)), float(rates.get("gold", 0.0)),
		Economy.town_level, int(round(Economy.town_bonus() * 100.0)),
		String(Content.industry(Economy.policy).get("name", Economy.policy)),
		int(round(Economy.reserve_ratio() * 100.0)),
	]
	if context_panel.visible and selected_id in ["farm", "logging", "trade"]:
		pass


func _apply_town_ui() -> void:
	_refresh()


func _toast(text: String) -> void:
	toast_label.text = text
	toast_label.visible = true
	toast_left = 2.2


func _open_prep_cards() -> void:
	if prep_cards_taken >= Run.prep_card_limit or modal_open:
		return
	var pool: Array = Content.upgrades_for_phase("prep")
	if pool.is_empty():
		return
	var rng := Run.rng_tag("prep_%d" % prep_cards_taken)
	var picks: Array = []
	var remaining := pool.duplicate()
	while picks.size() < 3 and not remaining.is_empty():
		var index := rng.randi_range(0, remaining.size() - 1)
		picks.append(remaining[index])
		remaining.remove_at(index)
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
	modal_open = false
	_refresh()


func _show_intro(mark_seen: bool = false) -> void:
	var narrative: Dictionary = Content.chapter_narrative(Run.chapter_id)
	if narrative.is_empty():
		return
	if mark_seen:
		Meta.set_flag("chapter_intro_" + Run.chapter_id, true)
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
	var panel := UIKit.panel(UIKit.COL_PANEL_LIGHT)
	panel.custom_minimum_size = Vector2(780, 0)
	center.add_child(panel)
	var box := UIKit.vbox(10)
	panel.add_child(box)
	box.add_child(UIKit.label("章节纪事 · " + String(narrative.get("title", "")), 26, UIKit.COL_GOLD))
	var intro := UIKit.label(String(narrative.get("intro", "")), 17)
	intro.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(intro)
	var disclaimer := UIKit.label(String(narrative.get("disclaimer", "")), 14, UIKit.COL_RED)
	disclaimer.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	box.add_child(disclaimer)
	box.add_child(UIKit.button("开始经营", func() -> void:
		overlay.queue_free()
		modal_open = false
	, 0))
