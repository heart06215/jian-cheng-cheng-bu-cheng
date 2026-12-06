extends Node3D
## 决战场：共享城防、英雄、友军、敌潮、Boss、塔位、强化与结算都在这里统一调度。

const ARENA_X := 44.2
const ARENA_Z_MIN := -18.0
const ARENA_Z_MAX := 59.8
## 全局屏幕震动倍率：所有 add_shake 统一大幅降低，避免持续战斗晃屏。
const SHAKE_SCALE := 0.18
const GATE_SPAWN := Vector3(0.0, 0.0, -17.0)
const HERO_SPAWN := Vector3(0.0, 0.0, -10.0)
## 普通倭兵模型约 1.8 m；Boss 统一归一到 1.5 倍身高（2.7 m）。
const BOSS_TARGET_HEIGHT := 2.7
const VFX_EXPLOSION := "res://assets/glb/vfx/vfx_explosion.glb"
const VFX_REVIVE := "res://assets/glb/vfx/vfx_revive.glb"
const VFX_SHIELD_BLOCK := "res://assets/glb/vfx/vfx_shield_block.glb"
const VFX_BLAST_SCORCH := "res://assets/glb/vfx/vfx_blast_scorch.glb"
const VFX_MUZZLE_SMOKE := "res://assets/glb/vfx/vfx_muzzle_smoke.glb"
const VFX_GUN_HIT := "res://assets/glb/vfx/vfx_gun_hit.glb"
const VFX_UPGRADE := "res://assets/glb/vfx/vfx_upgrade.glb"
const VFX_SLASH := "res://assets/glb/vfx/vfx_slash.glb"
const VFX_SLASH_SPIN := "res://assets/glb/vfx/vfx_slash_spin.glb"
const VFX_SPEAR_THRUST := "res://assets/glb/vfx/vfx_spear_thrust.glb"
const VFX_FIVE_THUNDER := "res://assets/glb/vfx/vfx_five_thunder.glb"
const VFX_MIAODAO_SLASH := "res://assets/glb/vfx/vfx_miaodao_slash.glb"
const VFX_DASH_AFTERIMAGE := "res://assets/glb/vfx/vfx_dash_afterimage.glb"
const VFX_HIT_SPARK := "res://assets/glb/vfx/vfx_hit_spark.glb"
const VFX_BOSS_POISON := "res://assets/glb/vfx/vfx_boss_poison.glb"
const VFX_BOSS_CANNON := "res://assets/glb/vfx/vfx_boss_cannon.glb"
const VFX_BOSS_SLAM := "res://assets/glb/vfx/vfx_boss_slam.glb"
const VFX_BOSS_BREAK := "res://assets/glb/vfx/vfx_boss_break.glb"
const VFX_BOSS_TELEGRAPH_POISON := "res://assets/glb/vfx/vfx_boss_telegraph_poison.glb"
const VFX_BOSS_TELEGRAPH_CANNON := "res://assets/glb/vfx/vfx_boss_telegraph_cannon.glb"
const VFX_BOSS_TELEGRAPH_SLAM := "res://assets/glb/vfx/vfx_boss_telegraph_slam.glb"
const VFX_BOSS_TELEGRAPH_VOLLEY := "res://assets/glb/vfx/vfx_boss_telegraph_volley.glb"
const VFX_BOSS_TELEGRAPH_CHARGE := "res://assets/glb/vfx/vfx_boss_telegraph_charge.glb"
const VFX_LAST_STAND := "res://assets/glb/vfx/vfx_last_stand.glb"
const VFX_SKYFIRE := "res://assets/glb/vfx/vfx_skyfire.glb"
const VFX_SOUL_TIDE := "res://assets/glb/vfx/vfx_soul_tide.glb"
const VFX_ROLLING_LOGS := "res://assets/glb/vfx/vfx_rolling_logs.glb"
const VFX_FIRE_BARREL := "res://assets/glb/vfx/vfx_fire_barrel.glb"
const VFX_BOUNCE_HIT := "res://assets/glb/vfx/vfx_bounce_hit.glb"
const VFX_ENEMY_TELEGRAPH_MELEE := "res://assets/glb/vfx/vfx_enemy_telegraph_melee.glb"
const VFX_ENEMY_TELEGRAPH_RANGED := "res://assets/glb/vfx/vfx_enemy_telegraph_ranged.glb"
const VFX_SKILL_WHIRLWIND := "res://assets/glb/vfx/vfx_skill_whirlwind.glb"
const VFX_SKILL_SPEAR_DASH := "res://assets/glb/vfx/vfx_skill_spear_dash.glb"
const VFX_SKILL_ARROW_RAIN := "res://assets/glb/vfx/vfx_skill_arrow_rain.glb"
const VFX_SKILL_THUNDER_CRASH := "res://assets/glb/vfx/vfx_skill_thunder_crash.glb"
const VFX_SKILL_FIVE_THUNDER := "res://assets/glb/vfx/vfx_skill_five_thunder.glb"

var chapter: Dictionary = {}
var battle_duration: float = 240.0
var battle_time: float = 0.0
var boss_kill_threshold: int = 260
var boss_deadline: float = 160.0
var kill_reference: int = 300
var enemy_alive_cap: int = 150
var opening_enemies: int = 8

var defense: DefenseService
var fort: FortBuilder
var hero_unit: HeroUnit
var camera: Camera3D
var hud: BattleHUD
var mobile_controls: Control = null
var wave_director: WaveDirector
var boss_director: BossDirector
var boss: BossUnit = null

var allies: Array[CombatUnit] = []
var enemies: Array[CombatUnit] = []
## 普通敌军对象池：按 enemy_id 复用模型，避免反复实例化 GLB 造成卡顿尖峰。
var _enemy_pool: Dictionary = {}
var towers: Array[TowerSlot] = []
var projectiles: Array[Node] = []

var kills: int = 0
var enemies_spawned: int = 0
var upgrades_taken: int = 0
var damage_stats: Dictionary = {"hero": 0.0, "ally": 0.0, "tower": 0.0, "other": 0.0}
var hero_aggro_until: float = -1.0
var upgrade_open: bool = false
var ended: bool = false
var boss_name: String = ""
## 本局敌将是否真的登场过（结算页只在登场后显示主将名）。
var boss_fought: bool = false

var allies_root: Node3D
var enemies_root: Node3D
var projectiles_root: Node3D
var camera_layer: CanvasLayer
var _look_point: Vector3 = Vector3(0, 0, -6)
var _smoke: bool = false
var _smoke_elapsed: float = 0.0
var _wall_broken_end: bool = false
var _boss_killed_end: bool = false
var _timeout_end: bool = false
var _scripted_defeat_end: bool = false
var _opening_cutscene_played: bool = false
var _last_stand_done: bool = false
var _flank_event_done: bool = false
var _last_stand_active: bool = false
var _last_clock_mode: int = GameClock.Mode.HERO
var _ally_deaths: int = 0
var _soul_tide_ready: bool = false
var _enemy_hp_mult: float = 1.0
var rolling_log_uses: int = 2
var fire_barrel_uses: int = 2
var ally_order: String = ""
var ally_order_until: float = -1.0
var ally_order_cd: float = 0.0
const ALLY_ORDER_SECONDS := 8.0
const ALLY_ORDER_COOLDOWN := 18.0
var _end_resolved: bool = false
const ROLLING_LOG_COST := {"materials": 80}
const FIRE_BARREL_COST := {"gold": 35, "materials": 35}
var hero_deaths: int = 0
var input_lock_until_ms: int = 0
var endless_boss_timer: float = 0.0
var endless_bosses: int = 0
var _endless_boss_roster: Array = []
var charge_warning: Node3D = null
var shake_amount: float = 0.0
var _wall_shake_cd: float = 0.0
var vfx_budget: int = 10
var critical_vfx_budget: int = 4
var pending_aoe: Array = []
var far_horde: FarHorde = null
var support_heal_tick: float = 0.0
var support_ring_tick: float = 0.0
var _frm_medic_tick: float = 0.0
var _ars_key_tick: float = 0.0
var _bas_logs_tick: float = 0.0
var _ctl_key_tick: float = 0.0
var _bas_key_threshold: float = 0.8
var _val_key_kills: int = 0
var _blast_chain_depth: int = 0
var shown_milestones: Array[int] = []
var rng := RandomNumberGenerator.new()
var projectile_limit: int = 220
var _projectile_cleanup: float = 0.0
var _hud_refresh_cd: float = 0.0
var unit_rings: MultiMeshInstance3D
var unit_rings_mm: MultiMesh
var unit_shadows: MultiMeshInstance3D
var unit_shadows_mm: MultiMesh
var _unit_rings_cd: float = 0.0
var unit_hp_bg: MultiMeshInstance3D
var unit_hp_fill_ally: MultiMeshInstance3D
var unit_hp_fill_enemy: MultiMeshInstance3D
var unit_hp_bg_mm: MultiMesh
var unit_hp_fill_ally_mm: MultiMesh
var unit_hp_fill_enemy_mm: MultiMesh
var _unit_bars_cd: float = 0.0
const UNIT_RING_MAX := 512
const UNIT_SHADOW_MAX := 512
const UNIT_BAR_MAX := 512
const UNIT_BAR_WIDTH := 0.24
const UNIT_BAR_HEIGHT := 0.020
const UNIT_BAR_FILL_WIDTH := 0.21
const UNIT_BAR_FILL_HEIGHT := 0.013
var _queued_upgrade_picks: int = 0
var _offered_upgrade_ids: Array[String] = []
## 首战操作提示：等开场三连抽结束后再弹，避免和过场/选卡叠在一起。
var _controls_hint_pending: bool = false
var _opening_cards_started: bool = false
var _mid_cards_started: bool = false
var _upgrade_offer_index: int = 0
var _resolution_queued: bool = false
var _last_hitstop_ms: int = 0
var reroll_count: int = 0
var _occlusion_timer: float = 0.0
var _occlusion_roots: Array[Node3D] = []
var _fx_box_mesh: BoxMesh
var _fx_sphere_mesh: SphereMesh
var _fx_arc_cache: Dictionary = {}
var _effect_scene_cache: Dictionary = {}
var damage_number_budget: int = 12
var _damage_label_limit: int = 48
var _damage_labels: Array[Label3D] = []
var _damage_label_cursor: int = 0
const DAMAGE_LABEL_POOL := 48
var waves_enabled: bool = true
const SEPARATION_CELL := 2.4
var _sep_cells: Dictionary = {}
var _sep_grid_timer: float = 0.0
var _env: Environment = null
var _sun: DirectionalLight3D = null
var _rain: CPUParticles3D = null
var _quality_tier: String = "high"
var _quality_low: bool = false
var _quality_medium: bool = false
var _ram_warn_cd: float = 0.0
var _base_fog_density: float = 0.0022
var _base_fog_color: Color = Color(0.10, 0.14, 0.18)
var _base_ambient: float = 1.05


func _ready() -> void:
	_ensure_run_ready()
	_smoke = "--smoke" in OS.get_cmdline_args() or "--smoke" in OS.get_cmdline_user_args()
	if _smoke or "--qa" in OS.get_cmdline_args():
		Meta.qa_mode = true
	var wall_test := "--walltest" in OS.get_cmdline_args()
	if wall_test:
		Run.roster.clear()
	if "--fullarmy" in OS.get_cmdline_args():
		for unit_id: String in Run.roster.keys():
			Run.roster[unit_id]["count"] = 0
		Run.roster["spear"] = {"count": 18, "route": "horde"}
		Run.roster["archer"] = {"count": 18, "route": "elite"}
	if _smoke:
		if "--long" in OS.get_cmdline_args():
			Engine.time_scale = 6.0
		else:
			battle_duration = 50.0
			boss_deadline = 12.0
			boss_kill_threshold = 400
			Engine.time_scale = 2.0
	_quality_tier = Meta.quality if Platform.QUALITY_TIERS.has(Meta.quality) else Platform.detect_quality_tier()
	_quality_low = _quality_tier == "low"
	_quality_medium = _quality_tier == "medium"
	if Platform.is_mobile():
		# 手机/掌机同屏上限：低 20、中 32、高保持章节原值。单位是 CPU/动画的主要成本。
		var mobile_cap := 20 if _quality_low else (32 if _quality_medium else enemy_alive_cap)
		enemy_alive_cap = mini(enemy_alive_cap, mobile_cap)
		projectile_limit = mini(projectile_limit, 64 if _quality_low else (96 if _quality_medium else projectile_limit))
	_damage_label_limit = 16 if _quality_low else (28 if _quality_medium else DAMAGE_LABEL_POOL)
	_setup_environment()
	_setup_world()
	_setup_far_horde()
	_setup_roots()
	_setup_defense()
	_setup_camera()
	_setup_hero()
	_setup_allies()
	_setup_towers()
	_setup_hud()
	if hud != null:
		hud.refresh()
	_preload_telegraph_assets()
	wave_director = WaveDirector.new()
	wave_director.setup(Run.seed_value)
	boss_director = BossDirector.new()
	boss_director.setup(Run.seed_value, String(chapter.get("boss_id", "")))
	boss_name = String(boss_director.boss_cfg.get("name", ""))
	if Run.is_endless():
		boss_director.spawned = true
		_setup_endless_bosses()
	rng.seed = hash(str(Run.seed_value) + "|battle")
	AudioManager.play_battle_music(Run.chapter_id)
	GameClock.reset()
	GameClock.mode_changed.connect(_on_clock_mode_changed)
	GameClock.set_strategy(false)
	if not _smoke and not Meta.qa_mode and not Meta.has_flag("tutorial_controls"):
		_controls_hint_pending = true
		# 没有开场连抽的章节（ch02/ch03/无尽）立即提示；ch01 等三连抽结束再提示。
		if int(chapter.get("opening_card_batch", 0)) <= 0:
			_show_controls_hint()
	if _smoke:
		hero_unit.auto_mode = true
	if wall_test:
		hero_unit.revive_wait = 100000.0
		hero_unit.receive_damage(999999.0)
	print("[战斗] 开始 seed=%d 章节=%s 友军=%d 塔=%d" % [Run.seed_value, Run.chapter_id, allies.size(), towers.size()])
	if not Run.is_endless():
		_play_opening_cutscene.call_deferred()


func _exit_tree() -> void:
	Input.set_mouse_mode(Input.MOUSE_MODE_VISIBLE)
	if GameClock.is_modal_paused():
		GameClock.set_modal_pause(false)


func _ensure_run_ready() -> void:
	chapter = Run.chapter
	if chapter.is_empty():
		chapter = Content.list_of("chapters")[0]
		Run.start(chapter)
		for unit_id: String in ["spear", "archer"]:
			Run.roster[unit_id] = {"count": 8, "route": "horde"}
		Economy.setup(chapter, Meta.growth_bonus(), Meta.start_bonus())
	battle_duration = float(chapter.get("battle_seconds", 240.0))
	boss_kill_threshold = int(chapter.get("boss_kill_threshold", 260))
	boss_deadline = float(chapter.get("boss_deadline", 160.0))
	kill_reference = int(chapter.get("kill_reference", 300))
	opening_enemies = maxi(0, int(chapter.get("opening_enemies", 8)))
	enemy_alive_cap = int(chapter.get("enemy_alive_cap", Content.balance.get("enemy_alive_cap", 150)))
	projectile_limit = int(Content.balance_value("battle.projectile_limit", 220))
	damage_stats = {"hero": 0.0, "ally": 0.0, "tower": 0.0, "other": 0.0}


func is_endless() -> bool:
	return Run.is_endless()


func endless_params() -> Dictionary:
	return chapter.get("endless_params", {})


func _endless_pressure_scale() -> float:
	var params := endless_params()
	var ramp := maxf(1.0, float(params.get("pressure_ramp_seconds", 600.0)))
	return 1.0 + minf(battle_time, ramp) / 60.0 * float(params.get("scale_growth_per_minute", 0.08)) \
		+ maxf(0.0, battle_time - ramp) / 60.0 * float(params.get("late_scale_growth_per_minute", 0.04))


## 战场边界：所有单位共用同一组坐标，避免英雄/友军/敌军各自硬编码。
func arena_clamp_point(point: Vector3) -> Vector3:
	return Vector3(
		clampf(point.x, -ARENA_X, ARENA_X),
		point.y,
		clampf(point.z, ARENA_Z_MIN, ARENA_Z_MAX)
	)


func clamp_unit_to_arena(unit: CombatUnit) -> void:
	if unit == null or not is_instance_valid(unit):
		return
	var current := unit.global_position
	var clamped := arena_clamp_point(current)
	if not clamped.is_equal_approx(current):
		unit.global_position = clamped
		unit.velocity = Vector3.ZERO
		unit.knockback_velocity = Vector3.ZERO


func has_line_of_sight(from_point: Vector3, to_point: Vector3) -> bool:
	var space := get_world_3d().direct_space_state
	if space == null:
		return true
	var query := PhysicsRayQueryParameters3D.create(
		from_point + Vector3(0, 1.0, 0),
		to_point + Vector3(0, 1.0, 0),
		1
	)
	query.collide_with_areas = false
	query.collide_with_bodies = true
	return space.intersect_ray(query).is_empty()


func alive_ally_count() -> int:
	var count := 0
	for ally: CombatUnit in allies:
		if is_instance_valid(ally) and ally.alive and not ally.is_dead:
			count += 1
	return count


func ally_revive_point() -> Vector3:
	return GATE_SPAWN + Vector3(rng.randf_range(-3.0, 3.0), 0.0, rng.randf_range(-1.0, 1.5))


func _setup_environment() -> void:
	var preset: Dictionary = LightingPreset.for_time(Run.time_of_day)
	var world_env := WorldEnvironment.new()
	var env := Environment.new()
	var sky_material := ProceduralSkyMaterial.new()
	sky_material.sky_top_color = preset.sky_top
	sky_material.sky_horizon_color = preset.sky_horizon
	sky_material.sky_curve = 0.10
	sky_material.ground_bottom_color = preset.ground_bottom
	sky_material.ground_horizon_color = preset.ground_horizon
	sky_material.sun_angle_max = 18.0
	var sky := Sky.new()
	sky.sky_material = sky_material
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	LightingPreset.apply_ambient(env, preset, _quality_low)
	env.tonemap_mode = Environment.TONE_MAPPER_ACES
	env.tonemap_exposure = preset.exposure
	env.ssao_enabled = _quality_tier == "high"
	env.ssao_radius = 2.2
	env.ssao_intensity = 1.6
	env.ssao_power = 1.4
	env.fog_enabled = true
	env.fog_light_color = preset.fog_color
	env.fog_density = preset.fog_density
	env.adjustment_enabled = true
	env.adjustment_saturation = preset.saturation
	env.adjustment_contrast = preset.contrast
	env.glow_enabled = not _quality_low
	env.glow_intensity = preset.glow_intensity
	env.glow_strength = 0.85
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = preset.glow_threshold
	if _quality_tier != "high" or Platform.is_mobile():
		get_viewport().msaa_3d = Viewport.MSAA_DISABLED
	else:
		get_viewport().msaa_3d = Viewport.MSAA_2X
	world_env.environment = env
	add_child(world_env)

	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = preset.sun_rotation
	sun.light_color = preset.sun_color
	sun.light_energy = preset.sun_energy
	# 方向光阴影只在最高档开启；中档用辉光和远景维持观感。
	sun.shadow_enabled = _quality_tier == "high"
	sun.directional_shadow_max_distance = 60.0 if Platform.is_mobile() else 100.0
	add_child(sun)
	_sun = sun
	var cool_fill := DirectionalLight3D.new()
	cool_fill.rotation_degrees = Vector3(-55.0, 35.0, 0.0)
	cool_fill.light_color = preset.fill_color
	cool_fill.light_energy = preset.fill_energy
	cool_fill.shadow_enabled = false
	add_child(cool_fill)
	# 暖色环境填充，避免夜景只剩蓝色；真正的暖光来自城内灯笼/窗灯。
	var warm_fill := OmniLight3D.new()
	warm_fill.position = Vector3(0, 8, -40)
	warm_fill.omni_range = 10.0
	warm_fill.light_energy = 0.0
	warm_fill.light_color = Color(1.0, 0.58, 0.28)
	warm_fill.shadow_enabled = false
	add_child(warm_fill)
	_setup_weather(env)
	_env = env
	_base_fog_density = env.fog_density
	_base_fog_color = env.fog_light_color
	_base_ambient = env.ambient_light_energy


func _rain_amount() -> int:
	if Platform.is_mobile():
		return 120 if _quality_low else (140 if _quality_medium else 160)
	return 120 if _quality_low else (240 if _quality_medium else 360)


func _setup_world() -> void:
	fort = FortBuilder.new()
	fort.name = "Fort"
	add_child(fort)
	fort.build()
	var fort_ref: WeakRef = weakref(fort)
	get_tree().create_timer(0.7).timeout.connect(func() -> void:
		var fort_node: Node = fort_ref.get_ref() as Node
		if fort_node != null and is_instance_valid(fort_node) and fort_node.has_method("open_gate"):
			fort_node.open_gate()
	)


func _setup_weather(env: Environment) -> void:
	var weather := String(chapter.get("weather", "clear"))
	if weather == "rain":
		var rain := CPUParticles3D.new()
		rain.amount = _rain_amount()
		rain.lifetime = 1.6
		rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		rain.emission_box_extents = Vector3(45.0, 2.0, 45.0)
		rain.position = Vector3(0, 22, 5)
		rain.direction = Vector3(0, -1, 0)
		rain.spread = 2.0
		rain.gravity = Vector3(0, -38, 0)
		rain.initial_velocity_min = 0.0
		rain.initial_velocity_max = 0.0
		rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var drop := BoxMesh.new()
		drop.size = Vector3(0.025, 0.5, 0.025)
		var drop_material := StandardMaterial3D.new()
		drop_material.albedo_color = Color(0.62, 0.72, 0.82, 0.45)
		drop_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		drop_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		drop.material = drop_material
		rain.mesh = drop
		add_child(rain)
		_rain = rain
		env.fog_density = 0.0045
		env.fog_light_color = Color(0.52, 0.58, 0.64)
	elif weather == "wind":
		env.fog_density = 0.005
		env.ambient_light_energy = maxf(0.55, env.ambient_light_energy * 0.85)
		env.fog_light_color = Color(0.5, 0.53, 0.56)


func _setup_far_horde() -> void:
	far_horde = FarHorde.new()
	far_horde.name = "FarHorde"
	add_child(far_horde)
	far_horde.setup(320, Run.seed_value)
	# 远景人群只占 1 个 MultiMesh draw call，三档都保留，避免低画质地平线突然变空。
	far_horde.visible = true


func _setup_roots() -> void:
	allies_root = Node3D.new()
	allies_root.name = "Allies"
	add_child(allies_root)
	enemies_root = Node3D.new()
	enemies_root.name = "Enemies"
	add_child(enemies_root)
	projectiles_root = Node3D.new()
	projectiles_root.name = "Projectiles"
	add_child(projectiles_root)
	_setup_unit_rings()
	_setup_unit_shadows()
	_setup_unit_bars()


func _setup_unit_rings() -> void:
	var ring_mesh := CylinderMesh.new()
	ring_mesh.top_radius = 1.0
	ring_mesh.bottom_radius = 1.0
	ring_mesh.height = 0.018
	ring_mesh.radial_segments = 20
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(1.0, 1.0, 1.0, 0.56)
	material.vertex_color_use_as_albedo = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	unit_rings = MultiMeshInstance3D.new()
	unit_rings.name = "UnitRings"
	unit_rings.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	unit_rings.material_override = material
	unit_rings.custom_aabb = AABB(Vector3(-80, -10, -80), Vector3(160, 40, 160))
	unit_rings_mm = MultiMesh.new()
	unit_rings_mm.transform_format = MultiMesh.TRANSFORM_3D
	unit_rings_mm.use_colors = true
	unit_rings_mm.mesh = ring_mesh
	unit_rings_mm.instance_count = UNIT_RING_MAX
	unit_rings_mm.visible_instance_count = 0
	unit_rings.multimesh = unit_rings_mm
	add_child(unit_rings)


## 低/中画质不开实时阴影，用一个 MultiMesh 接触阴影保住“脚踩地面”的观感。
func _setup_unit_shadows() -> void:
	if _quality_tier == "high":
		return
	var shadow_mesh := CylinderMesh.new()
	shadow_mesh.top_radius = 1.0
	shadow_mesh.bottom_radius = 1.0
	shadow_mesh.height = 0.012
	shadow_mesh.radial_segments = 12
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = Color(0.02, 0.015, 0.01, 0.30)
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	unit_shadows = MultiMeshInstance3D.new()
	unit_shadows.name = "UnitContactShadows"
	unit_shadows.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	unit_shadows.material_override = material
	unit_shadows.custom_aabb = AABB(Vector3(-80, -10, -80), Vector3(160, 40, 160))
	unit_shadows_mm = MultiMesh.new()
	unit_shadows_mm.transform_format = MultiMesh.TRANSFORM_3D
	unit_shadows_mm.mesh = shadow_mesh
	unit_shadows_mm.instance_count = UNIT_SHADOW_MAX
	unit_shadows_mm.visible_instance_count = 0
	unit_shadows.multimesh = unit_shadows_mm
	add_child(unit_shadows)


func _update_unit_rings() -> void:
	if unit_rings_mm == null:
		return
	var index := 0
	var shadow_index := 0
	var strategy_scale := 1.35 if GameClock.is_strategy() else 1.0
	for unit: CombatUnit in allies:
		if is_instance_valid(unit):
			index = _write_unit_ring(index, unit, strategy_scale)
			shadow_index = _write_unit_shadow(shadow_index, unit)
	for unit: CombatUnit in enemies:
		if is_instance_valid(unit):
			index = _write_unit_ring(index, unit, strategy_scale)
			shadow_index = _write_unit_shadow(shadow_index, unit)
	if hero_unit != null:
		index = _write_unit_ring(index, hero_unit, strategy_scale)
		shadow_index = _write_unit_shadow(shadow_index, hero_unit)
	unit_rings_mm.visible_instance_count = index
	if unit_shadows_mm != null:
		unit_shadows_mm.visible_instance_count = shadow_index


func _write_unit_ring(index: int, unit: Object, strategy_scale: float) -> int:
	if index >= UNIT_RING_MAX:
		return index
	if unit == null or not is_instance_valid(unit):
		return index
	var combat := unit as CombatUnit
	if combat == null or combat.is_dead or not combat.alive:
		return index
	var radius := maxf(0.05, combat.body_radius * 0.75 * strategy_scale)
	var basis := Basis().scaled(Vector3(radius, 1.0, radius))
	unit_rings_mm.set_instance_transform(index, Transform3D(basis, combat.global_position + Vector3(0, 0.055, 0)))
	unit_rings_mm.set_instance_color(index, combat.faction_color())
	return index + 1


func _write_unit_shadow(index: int, unit: Object) -> int:
	if unit_shadows_mm == null or index >= UNIT_SHADOW_MAX:
		return index
	if unit == null or not is_instance_valid(unit):
		return index
	var combat := unit as CombatUnit
	if combat == null or combat.is_dead or not combat.alive:
		return index
	var radius := maxf(0.08, combat.body_radius * 1.15)
	var basis := Basis().scaled(Vector3(radius, 1.0, radius * 0.82))
	unit_shadows_mm.set_instance_transform(index, Transform3D(basis, combat.global_position + Vector3(0, 0.026, 0)))
	return index + 1


func _setup_unit_bars() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(1.0, 1.0)
	var bg_material := StandardMaterial3D.new()
	bg_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	bg_material.albedo_color = Color(0.03, 0.025, 0.02, 0.82)
	bg_material.no_depth_test = true
	bg_material.cull_mode = BaseMaterial3D.CULL_DISABLED
	unit_hp_bg = MultiMeshInstance3D.new()
	unit_hp_bg.name = "UnitHealthBarsBg"
	unit_hp_bg.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	unit_hp_bg.material_override = bg_material
	unit_hp_bg.custom_aabb = AABB(Vector3(-80, -10, -80), Vector3(160, 40, 160))
	unit_hp_bg_mm = MultiMesh.new()
	unit_hp_bg_mm.transform_format = MultiMesh.TRANSFORM_3D
	unit_hp_bg_mm.mesh = quad
	unit_hp_bg_mm.instance_count = UNIT_BAR_MAX
	unit_hp_bg_mm.visible_instance_count = 0
	unit_hp_bg.multimesh = unit_hp_bg_mm
	add_child(unit_hp_bg)

	unit_hp_fill_ally = _make_unit_hp_fill("UnitHealthBarsAlly", quad, Color(0.34, 0.63, 0.96, 1.0))
	unit_hp_fill_ally_mm = unit_hp_fill_ally.multimesh
	unit_hp_fill_enemy = _make_unit_hp_fill("UnitHealthBarsEnemy", quad, Color(0.92, 0.28, 0.20, 1.0))
	unit_hp_fill_enemy_mm = unit_hp_fill_enemy.multimesh


func _make_unit_hp_fill(node_name: String, quad: QuadMesh, color: Color) -> MultiMeshInstance3D:
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.albedo_color = color
	material.no_depth_test = true
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var instance := MultiMeshInstance3D.new()
	instance.name = node_name
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	instance.material_override = material
	instance.custom_aabb = AABB(Vector3(-80, -10, -80), Vector3(160, 40, 160))
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = quad
	mm.instance_count = UNIT_BAR_MAX
	mm.visible_instance_count = 0
	instance.multimesh = mm
	add_child(instance)
	return instance


func _update_unit_health_bars() -> void:
	if unit_hp_bg_mm == null or unit_hp_fill_ally_mm == null or unit_hp_fill_enemy_mm == null:
		return
	# 弹窗/暂停时隐藏世界血条，避免透过半透明面板与顶栏重叠。
	if upgrade_open or GameClock.is_modal_paused():
		unit_hp_bg_mm.visible_instance_count = 0
		unit_hp_fill_ally_mm.visible_instance_count = 0
		unit_hp_fill_enemy_mm.visible_instance_count = 0
		return
	var bg_index := 0
	var ally_index := 0
	var enemy_index := 0
	var camera_basis := Basis.IDENTITY
	if camera != null:
		camera_basis = camera.global_transform.basis.orthonormalized()
	for unit: CombatUnit in allies:
		if unit != null and is_instance_valid(unit) and unit.should_show_health_bar() and _bar_visible_on_screen(unit) and bg_index < UNIT_BAR_MAX:
			_write_unit_health_bar(unit, camera_basis, bg_index, ally_index, unit_hp_fill_ally_mm)
			bg_index += 1
			ally_index += 1
	for unit: CombatUnit in enemies:
		if unit != null and is_instance_valid(unit) and unit.should_show_health_bar() and _bar_visible_on_screen(unit) and bg_index < UNIT_BAR_MAX:
			_write_unit_health_bar(unit, camera_basis, bg_index, enemy_index, unit_hp_fill_enemy_mm)
			bg_index += 1
			enemy_index += 1
	if hero_unit != null and hero_unit.should_show_health_bar() and _bar_visible_on_screen(hero_unit) and bg_index < UNIT_BAR_MAX:
		_write_unit_health_bar(hero_unit, camera_basis, bg_index, ally_index, unit_hp_fill_ally_mm)
		bg_index += 1
		ally_index += 1
	unit_hp_bg_mm.visible_instance_count = bg_index
	unit_hp_fill_ally_mm.visible_instance_count = ally_index
	unit_hp_fill_enemy_mm.visible_instance_count = enemy_index


func _bar_visible_on_screen(unit: CombatUnit) -> bool:
	if camera == null:
		return true
	var point := unit.global_position + Vector3(0, 2.02, 0)
	if camera.is_position_behind(point):
		return false
	var screen := camera.unproject_position(point)
	var view := get_viewport().get_visible_rect().size
	var top := 82.0 if Platform.is_handheld() else 118.0
	var bottom := 118.0 if Platform.is_handheld() else 154.0
	return screen.y >= top and screen.y <= view.y - bottom


func _write_unit_health_bar(unit: CombatUnit, camera_basis: Basis, bg_index: int, fill_index: int, fill_mm: MultiMesh) -> void:
	var ratio := clampf(unit.hp / maxf(1.0, unit.max_hp), 0.001, 1.0)
	var origin := unit.global_position + Vector3(0, 2.02, 0)
	var right := camera_basis.x.normalized()
	var up := camera_basis.y.normalized()
	var back := camera_basis.z.normalized()
	# 显式构造正交基，避免 Basis.scaled 在旋转基上造成血条被拧成竖条。
	var bg_basis := Basis(right * UNIT_BAR_WIDTH, up * UNIT_BAR_HEIGHT, back)
	unit_hp_bg_mm.set_instance_transform(bg_index, Transform3D(bg_basis, origin))
	var fill_origin := origin + right * (-UNIT_BAR_WIDTH * 0.5 * (1.0 - ratio))
	var fill_basis := Basis(right * (UNIT_BAR_FILL_WIDTH * ratio), up * UNIT_BAR_FILL_HEIGHT, back)
	fill_mm.set_instance_transform(fill_index, Transform3D(fill_basis, fill_origin))


func wall_max_hp_value() -> float:
	return Run.wall_max_hp_for(chapter)


func _setup_defense() -> void:
	var wall_cfg: Dictionary = Content.balance.get("wall", {})
	defense = DefenseService.new()
	var wall_max := wall_max_hp_value()
	defense.setup(wall_max, float(wall_cfg.get("repair_ratio", 0.25)), wall_cfg.get("repair_cost", {"materials": 140, "gold": 45}))
	defense.set_spend_callback(Economy.try_spend)
	defense.repair_ratio_bonus = Run.modifier("repair_ratio")
	defense.repair_discount = Run.modifier("repair_discount")
	if Run.regen_unlocked:
		defense.set_regen(float(wall_cfg.get("regen_per_sec", 2.2)))
	defense.broke.connect(_on_wall_broken)
	defense.hp_changed.connect(_on_wall_hp_changed)


func _setup_camera() -> void:
	camera = Camera3D.new()
	camera.fov = 48.0
	camera.near = 0.1
	camera.far = 320.0
	camera.current = true
	add_child(camera)
	camera.global_position = Vector3(0, 19, -30)
	_look_point = Vector3(0, 2, 0)
	camera.look_at(_look_point, Vector3.UP)


func _setup_hero() -> void:
	hero_unit = HeroUnit.new()
	hero_unit.battlefield = self
	hero_unit.setup_hero(Run.hero_weapon)
	hero_unit.camera = camera
	hero_unit.home_anchor = Vector3(0, 0, 4)
	hero_unit.position = HERO_SPAWN
	hero_unit.rotation.y = 0.0
	hero_unit.aim_dir = Vector3(0, 0, 1)
	hero_unit.ai_tick_interval = 0.0
	hero_unit.hp_changed.connect(_on_hero_hp_changed)
	hero_unit.died.connect(_on_hero_died)
	add_child(hero_unit)


func _setup_allies() -> void:
	var melee_rows: Array[String] = []
	var ranged_rows: Array[String] = []
	var order: Array[String] = []
	for unit_id: String in Run.roster.keys():
		if Run.count_of(unit_id) <= 0:
			continue
		var unit_cfg: Dictionary = Content.unit(unit_id)
		if String(unit_cfg.get("role", "melee")) == "ranged":
			ranged_rows.append(unit_id)
		else:
			melee_rows.append(unit_id)
		order.append(unit_id)

	var slot_index := 0
	for unit_id: String in order:
		var is_ranged := ranged_rows.has(unit_id)
		var count := Run.count_of(unit_id)
		for i in count:
			var row := slot_index / 10
			var col := slot_index % 10
			var base_z := -9.0 if is_ranged else -2.0
			var anchor := Vector3((col - 4.5) * 1.75, 0, maxf(base_z - row * 1.7, -17.4))
			_spawn_ally(unit_id, anchor)
			slot_index += 1


func _ally_attack_speed() -> float:
	return 1.0 + float(Run.grants.get("ally_haste", 0.0)) + Run.modifier("ally_haste") + Run.modifier("army_haste")


func _ally_ranged_damage_bonus() -> float:
	return Run.modifier("ally_ranged_damage") + Run.modifier("ars_key_damage")


func _spawn_ally(unit_id: String, anchor: Vector3) -> void:
	var unit_cfg: Dictionary = Content.unit(unit_id)
	var route := Run.route_of(unit_id)
	var route_cfg: Dictionary = Content.balance.get("routes", {}).get(route, {})
	var route_hp := float(route_cfg.get("hp_mult", 1.0))
	var route_dmg := float(route_cfg.get("damage_mult", 1.0))
	var tier := Run.tier_of(unit_id)
	var tier_cfg := Run.tier_cfg(unit_id)
	var tier_hp := float(tier_cfg.get("hp_mult", 1.0))
	var tier_dmg := float(tier_cfg.get("damage_mult", 1.0))
	var tier_visual := float(tier_cfg.get("visual_scale", 1.0))
	# base_* 只含兵种基础值 × 路线/档次倍率；局内强化只乘一次，避免刷新时重复叠乘
	var base_hp := float(unit_cfg.get("hp", 50.0)) * route_hp * tier_hp
	var base_damage := float(unit_cfg.get("damage", 8.0)) * route_dmg * tier_dmg
	var ranged := bool(unit_cfg.get("ranged", false))
	var stats := {
		"name": String(unit_cfg.get("name", unit_id)),
		"hp": base_hp * (1.0 + Run.modifier("ally_hp")),
		"damage": base_damage * (1.0 + Run.modifier("ally_damage") + (_ally_ranged_damage_bonus() if ranged else 0.0)),
		"range": float(unit_cfg.get("range", 2.0)),
		"interval": float(unit_cfg.get("interval", 1.0)),
		"speed": float(unit_cfg.get("speed", 3.0)),
		"projectile_speed": float(unit_cfg.get("projectile_speed", 26.0)),
		"ranged": ranged,
		"color": String(unit_cfg.get("color", "#c8c8a0")),
		"scale": 1.0,
		"radius": 0.45 * tier_visual,
		"model_path": String(unit_cfg.get("model_paths", {}).get(tier, unit_cfg.get("model_path", ""))),
	}
	var ally := AllyUnit.new()
	ally.battlefield = self
	ally.prefer_low_model = Platform.is_mobile() and _quality_low
	ally.configure(stats, CombatUnit.Team.ALLY)
	ally.unit_id = unit_id
	ally.route = route
	ally.tier = tier
	ally.base_hp = base_hp
	ally.base_damage = base_damage
	ally.revive_wait = float(Content.balance_value("battle.ally_revive_wait", 14.0))
	ally.anchor = anchor
	ally.combat_offset = Vector3(rng.randf_range(-1.6, 1.6), 0, rng.randf_range(-1.6, 1.6))
	ally.attack_speed_mult = _ally_attack_speed()
	ally.ai_tick_interval = 0.05 if Platform.is_mobile() else 0.0
	if ally.visual != null:
		# 档次体型固定：民兵/士兵/精英按 10% 阶梯放大，不再随机抖动。
		ally.visual.scale = Vector3.ONE * tier_visual
		ally.base_visual_scale = ally.visual.scale
	ally.position = GATE_SPAWN + Vector3(rng.randf_range(-3.5, 3.5), 0, rng.randf_range(-1.0, 1.5))
	allies_root.add_child(ally)
	allies.append(ally)


func spawn_reinforcements(amount: int) -> void:
	if ended or amount <= 0:
		return
	var ids: Array[String] = ["spear", "sword", "archer", "gunner"]
	var spawned: Array[String] = []
	for i in amount:
		if allies.size() >= Run.capacity() + 6:
			break
		var pick := ids[rng.randi_range(0, ids.size() - 1)]
		var anchor := GATE_SPAWN + Vector3(rng.randf_range(-3.0, 3.0), 0.0, rng.randf_range(-1.0, 1.5))
		_spawn_ally(pick, anchor)
		if allies.is_empty():
			continue
		var ally: AllyUnit = allies[allies.size() - 1] as AllyUnit
		ally.global_position = arena_clamp_point(anchor)
		ally.invuln_until = GameClock.game_seconds + 1.5
		spawn_revive_effect(ally.global_position)
		spawned.append(String(Content.unit(pick).get("name", pick)))
	if hud != null and not spawned.is_empty():
		hud.show_toast("义兵来援：" + "、".join(spawned))


func _setup_towers() -> void:
	for i in fort.tower_positions.size():
		var slot := TowerSlot.new()
		slot.name = "Tower%d" % i
		slot.setup(self, i, Run.tower_attack(i), Run.tower_defense(i))
		slot.position = fort.tower_positions[i]
		add_child(slot)
		towers.append(slot)


func _setup_hud() -> void:
	camera_layer = CanvasLayer.new()
	camera_layer.layer = 2
	add_child(camera_layer)
	hud = BattleHUD.new()
	hud.battle = self
	camera_layer.add_child(hud)
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	Platform.apply_safe_area(hud)
	if Platform.prefers_touch_controls():
		mobile_controls = load("res://scripts/ui/mobile_controls.gd").new()
		camera_layer.add_child(mobile_controls)
		mobile_controls.setup(self)
	elif Platform.is_handheld():
		# Dora 掌机：实体手柄 + 自动瞄准，不铺虚拟摇杆（640×480 屏太小）。
		if hero_unit != null:
			hero_unit.enable_handheld_aim()


func toggle_strategy() -> void:
	if hud != null:
		hud.toggle_strategy()


func _preload_telegraph_assets() -> void:
	for path: String in [
		VFX_ENEMY_TELEGRAPH_MELEE,
		VFX_ENEMY_TELEGRAPH_RANGED,
		VFX_BOSS_TELEGRAPH_POISON,
		VFX_BOSS_TELEGRAPH_CANNON,
		VFX_BOSS_TELEGRAPH_SLAM,
		VFX_BOSS_TELEGRAPH_VOLLEY,
		VFX_BOSS_TELEGRAPH_CHARGE,
	]:
		if ResourceLoader.exists(path):
			_effect_scene_cache[path] = load(path)


## 调试包每 2 秒输出帧率与绘制量，方便移动端性能回归；发行包不输出。
var _perf_log_timer: float = 0.0

func _process(delta: float) -> void:
	_update_cursor()
	if ended:
		return
	_perf_log_timer += delta
	if _perf_log_timer >= 2.0:
		_perf_log_timer = 0.0
		if OS.is_debug_build():
			print("[性能] fps=%d process=%.1fms physics=%.1fms nodes=%d draws=%d prims=%d quality=%s reduced=%s" % [
				Engine.get_frames_per_second(),
				float(Performance.get_monitor(Performance.TIME_PROCESS)) * 1000.0,
				float(Performance.get_monitor(Performance.TIME_PHYSICS_PROCESS)) * 1000.0,
				int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)),
				int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
				int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)),
				Meta.quality,
				str(Meta.reduced_vfx),
			])
	vfx_budget = 8 if _quality_low else (9 if _quality_medium else 10)
	critical_vfx_budget = 4
	damage_number_budget = 4 if _quality_low else (6 if _quality_medium else 12)
	_wall_shake_cd = maxf(0.0, _wall_shake_cd - delta)
	_sep_grid_timer -= delta
	if _sep_grid_timer <= 0.0:
		_sep_grid_timer = 0.18 if _quality_low else (0.15 if _quality_medium else 0.12)
		_rebuild_separation_grid()
	_unit_rings_cd -= delta
	if _unit_rings_cd <= 0.0:
		# 光圈跟随英雄移动必须接近逐帧；血条仍保持较低频率，避免 UI 合批压力。
		_unit_rings_cd = 0.033 if _quality_low else (0.025 if _quality_medium else 0.016)
		_update_unit_rings()
	_unit_bars_cd -= delta
	if _unit_bars_cd <= 0.0:
		_unit_bars_cd = 0.075 if _quality_low else (0.06 if _quality_medium else 0.05)
		_update_unit_health_bars()
	var d := GameClock.game_delta(delta)
	if Run.tick_temp_mods(GameClock.game_seconds):
		_refresh_from_modifiers()
	_tick_card_timers(d)
	_projectile_cleanup -= delta
	if _projectile_cleanup <= 0.0:
		_projectile_cleanup = 0.5
		_prune_projectiles()
	_tick_pending_aoe(d)
	_update_camera(delta)
	_update_occlusion(delta)
	if _smoke:
		_smoke_elapsed += delta
		if _smoke_elapsed > 5.0:
			_smoke_elapsed = 0.0
			print("[冒烟] t=%.0f 击杀=%d 敌数=%d 友军=%d 弹体=%d 城防=%.0f/%.0f boss=%s" % [
				battle_time, kills, enemies.size(), allies.size(), projectiles.size(), defense.hp, defense.max_hp,
				"有" if boss != null and is_instance_valid(boss) else "无"
			])
	if d <= 0.0:
		return
	battle_time += d
	ally_order_cd = maxf(0.0, ally_order_cd - d)
	if ally_order_until >= 0.0 and GameClock.game_seconds >= ally_order_until:
		ally_order = ""
		ally_order_until = -1.0
	_update_last_stand_event()
	if GameClock.is_modal_paused():
		return
	_update_chapter_events()
	_maybe_start_mid_cards()
	_update_ram_warning(d)
	_update_narrative_milestones()
	_apply_support_auras(d)
	Economy.production_tick(d)
	defense.tick(d)
	_update_construction_state()
	if waves_enabled:
		wave_director.tick(d, self)
	if Run.is_endless():
		_tick_endless_boss(d)
	else:
		boss_director.tick(d, self)
	hero_unit.tick_revive(d)
	for ally: CombatUnit in allies:
		if ally is AllyUnit:
			(ally as AllyUnit).tick_revive(d)
	fort.set_damage_ratio(defense.hp_ratio())
	# HUD 数字/按钮不需要 60–144 Hz 重排；12–15 Hz 足够，能显著减少 300 人时的 UI 更新开销。
	_hud_refresh_cd -= delta
	if _hud_refresh_cd <= 0.0:
		_hud_refresh_cd = 0.08
		if hud != null:
			hud.refresh()
	var scripted_at := float(chapter.get("scripted_defeat_at", 0.0))
	if scripted_at > 0.0 and battle_time >= scripted_at and not _scripted_defeat_end:
		_scripted_defeat_end = true
		if _opening_cutscene_played:
			_queue_resolution()
		else:
			_play_scripted_cutscene()
	elif not Run.is_endless() and battle_time >= battle_duration and not _timeout_end:
		_timeout_end = true
		_queue_resolution()


## 战略模式友军号令：固守 / 突击 / 回防。只改变友军目标选择与移动，不加隐藏数值。
func use_ally_order(order: String) -> bool:
	if ended or not GameClock.is_strategy():
		if hud != null:
			hud.show_toast("号令只能在战略模式下达")
		return false
	if ally_order_cd > 0.0:
		if hud != null:
			hud.show_toast("号令冷却中：%d 秒" % int(ceil(ally_order_cd)))
		return false
	if order not in ["hold", "assault", "retreat"]:
		return false
	ally_order = order
	ally_order_until = GameClock.game_seconds + ALLY_ORDER_SECONDS
	ally_order_cd = ALLY_ORDER_COOLDOWN
	var label: String = {"hold": "固守", "assault": "突击", "retreat": "回防"}.get(order, order)
	var color: Color = {"hold": Color(0.45, 0.72, 0.95), "assault": Color(0.95, 0.56, 0.32), "retreat": Color(0.62, 0.82, 0.52)}.get(order, UIKit.COL_GOLD)
	spawn_aoe_effect(Vector3(0, 0, -12), 5.0, color)
	if hud != null:
		hud.show_toast("友军号令：" + String(label))
	return true


## 战法自动选点：在指定纵深带内找敌人最密集的落点；没有目标时返回 ZERO。
func _best_tactic_point(radius: float, z_min: float, z_max: float) -> Vector3:
	var snapshot: Array[CombatUnit] = enemies.duplicate()
	var best := Vector3.ZERO
	var best_score := 0
	var best_wall_dist := INF
	for unit: CombatUnit in snapshot:
		if not is_instance_valid(unit) or not unit.alive:
			continue
		var p := unit.global_position
		if p.z < z_min or p.z > z_max:
			continue
		var score := 0
		for other: CombatUnit in snapshot:
			if not is_instance_valid(other) or not other.alive:
				continue
			var q := other.global_position
			if Vector2(p.x - q.x, p.z - q.z).length() <= radius:
				score += 1
		var wall_dist := absf(p.z - FortBuilder.WALL_Z)
		if score > best_score or (score == best_score and wall_dist < best_wall_dist):
			best_score = score
			best_wall_dist = wall_dist
			best = Vector3(p.x, 0.0, p.z)
	return best


func use_rolling_logs() -> bool:
	if ended or rolling_log_uses <= 0:
		if hud != null:
			hud.show_toast("城头滚木已用尽")
		return false
	if not Economy.try_spend(ROLLING_LOG_COST):
		if hud != null:
			hud.show_toast("建材不足：需要 " + UIKit.cost_text(ROLLING_LOG_COST))
		return false
	rolling_log_uses -= 1
	# 落点必须在英雄镜头内：城墙正下方（WALL_Z+5）在 16:9 画面底边之外，
	# 玩家只听到提示却看不到滚木。把杀伤区前移到城门前 10 m，仍覆盖墙根敌群。
	var point := Vector3(0, 0, FortBuilder.WALL_Z + 10.0)
	# 战略视角下优先砸向墙前最密集的敌群，而不是固定空地。
	var cluster := _best_tactic_point(9.0, FortBuilder.WALL_Z - 2.0, FortBuilder.WALL_Z + 30.0)
	if cluster != Vector3.ZERO:
		point = cluster
	aoe_damage(CombatUnit.Team.ALLY, point, 210.0, 9.0, self)
	for unit: CombatUnit in enemies.duplicate():
		if is_instance_valid(unit) and unit.alive and unit.global_position.distance_to(point) <= 10.0:
			unit.apply_knockback(Vector3(0, 0, -1), 1.1)
	spawn_aoe_effect(point, 9.0, Color(0.72, 0.52, 0.25))
	# 落点取伤害中心（城门前 5 m），不要生成在城墙背后、被城门与镜头挡掉。
	spawn_rolling_logs(point)
	add_shake(0.2)
	if hud != null:
		hud.show_toast("城头滚木轰然压下，敌阵人仰马翻！")
	return true


func use_fire_barrel() -> bool:
	if ended or fire_barrel_uses <= 0:
		if hud != null:
			hud.show_toast("火油桶已用尽")
		return false
	if not Economy.try_spend(FIRE_BARREL_COST):
		if hud != null:
			hud.show_toast("黄金/建材不足：需要 " + UIKit.cost_text(FIRE_BARREL_COST))
		return false
	fire_barrel_uses -= 1
	var point := hero_unit.aim_point if hero_unit != null else Vector3(0, 0, -8)
	if GameClock.is_strategy():
		# 战略视角没有稳定的英雄瞄准点：直接砸向战场内敌人最密集处。
		var cluster := _best_tactic_point(5.0, FortBuilder.WALL_Z - 2.0, 60.0)
		if cluster != Vector3.ZERO:
			point = cluster
		elif hero_unit == null or point.distance_to(hero_unit.global_position) > 18.0:
			point = Vector3(0, 0, -9)
	elif hero_unit == null or point.distance_to(hero_unit.global_position) > 18.0:
		point = Vector3(0, 0, -9)
	# 先把火油桶抛出去，命中点再引爆；视觉与伤害落点一致。
	_throw_fire_barrel(point, 5.0)
	if hud != null:
		hud.show_toast("火油桶凌空炸裂，城门前化作一片火海！")
	return true


func _throw_fire_barrel(point: Vector3, radius: float) -> void:
	var start := Vector3(0, 0, -12)
	if hero_unit != null and is_instance_valid(hero_unit):
		start = hero_unit.global_position + Vector3(0, 1.35, 0)
	var barrel := _spawn_barrel_visual(start)
	var flight := 0.22
	var tween := create_tween()
	tween.tween_method(func(t: float) -> void:
		if is_instance_valid(barrel):
			barrel.global_position = start.lerp(point, t) + Vector3(0.0, sin(t * PI) * 2.8, 0.0)
			barrel.rotation.y += 0.35
	, 0.0, 1.0, flight)
	tween.tween_callback(func() -> void:
		if is_instance_valid(barrel):
			barrel.queue_free()
		if not ended:
			_detonate_fire_barrel(point, radius)
	)


func _spawn_barrel_visual(pos: Vector3) -> Node3D:
	var barrel := Node3D.new()
	barrel.name = "FireBarrelThrow"
	barrel.position = pos
	add_child(barrel)
	var visual: Node3D = null
	var path := "res://assets/glb/props/proj_firepot.glb"
	if ResourceLoader.exists(path):
		var packed: Resource = load(path)
		if packed is PackedScene:
			visual = (packed as PackedScene).instantiate() as Node3D
	if visual == null:
		visual = MeshInstance3D.new()
		var mesh := CylinderMesh.new()
		mesh.top_radius = 0.32
		mesh.bottom_radius = 0.36
		mesh.height = 0.62
		mesh.radial_segments = 8
		(visual as MeshInstance3D).mesh = mesh
		(visual as MeshInstance3D).material_override = _fx_material(Color(0.34, 0.22, 0.12), 1.0, false)
	else:
		VoxelModel.apply_vertex_colors(visual)
		visual.scale = Vector3.ONE * 1.35
	barrel.add_child(visual)
	# 桶身火光，夜间飞行途中也能看见。
	var glow := MeshInstance3D.new()
	glow.mesh = _fx_sphere()
	glow.material_override = _fx_material(Color(1.0, 0.50, 0.12), 0.34, true)
	glow.scale = Vector3.ONE * 0.45
	glow.position = Vector3(0, 0.15, 0)
	glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	barrel.add_child(glow)
	return barrel


func _detonate_fire_barrel(point: Vector3, radius: float) -> void:
	explosion_damage(CombatUnit.Team.ALLY, point, 150.0, radius, self)
	radius = explosion_radius(CombatUnit.Team.ALLY, radius)
	for unit: CombatUnit in enemies.duplicate():
		if is_instance_valid(unit) and unit.alive and unit.global_position.distance_to(point) <= radius:
			unit.apply_burn(8.0, 4.0)
	# 火油桶用自己的橙色火球做主体，不再叠白色爆炸 GLB，避免夜里爆成一团白。
	spawn_aoe_effect(point, radius, Color(1.0, 0.42, 0.12), false)
	spawn_fire_barrel(point + Vector3(0, 0.15, 0), radius)
	spawn_scorch_effect(point, radius, true)
	add_shake(0.24)


## 章节专属事件：ch02 的水门侧袭。只触发一次，强度按当前战斗进度成长。
func _update_ram_warning(d: float) -> void:
	_ram_warn_cd = maxf(0.0, _ram_warn_cd - d)
	if _ram_warn_cd > 0.0 or hud == null:
		return
	for unit: CombatUnit in enemies:
		if not is_instance_valid(unit) or not unit.alive:
			continue
		if String(unit.get("enemy_id")) == "ram" and unit.global_position.z <= -6.0:
			hud.flash_danger("攻城槌逼近城门", 2.0)
			_ram_warn_cd = 4.0
			return


func _update_chapter_events() -> void:
	var at := float(chapter.get("flank_event_at", 0.0))
	if at <= 0.0 or _flank_event_done or battle_time < at:
		return
	_flank_event_done = true
	var count := maxi(1, int(chapter.get("flank_event_count", 6)))
	var progress := clampf(battle_time / maxf(battle_duration, 1.0), 0.0, 1.0)
	for i in count:
		var side := -1.0 if i % 2 == 0 else 1.0
		var offset := float(i / 2) * 2.0
		# 一次性的侧袭波有自己的名额，常规敌潮仍受画质档上限约束。
		spawn_enemy_at("raider", Vector3(side * (24.0 + offset), 0.0, -13.0), progress, count)
	if hud != null:
		hud.show_toast(String(chapter.get("flank_event_text", "水门告急！")))
		hud.flash_danger("水门侧袭", 3.0)


func _update_last_stand_event() -> void:
	if _last_stand_done or Run.chapter_id != "ch03":
		return
	var at := float(chapter.get("last_stand_at", 0.0))
	if at <= 0.0 or battle_time < at:
		return
	_last_stand_done = true
	if _smoke or Meta.qa_mode or hud == null:
		_activate_last_stand()
		return
	GameClock.set_modal_pause(true)
	var title := String(chapter.get("last_stand_title", "粮尽孤守 · 背水一战"))
	var body := String(chapter.get("last_stand_text", "贼寇劫走城外余粮，守军唯有背水死战。"))
	hud.show_cutscene([{"speaker": title, "text": body}], func() -> void:
		if ended:
			return
		_activate_last_stand()
		GameClock.set_modal_pause(false)
	)


func _activate_last_stand() -> void:
	if _last_stand_active:
		return
	_last_stand_active = true
	var stand_point := hero_unit.global_position if hero_unit != null and is_instance_valid(hero_unit) else Vector3(0, 0, -10)
	spawn_last_stand(stand_point)
	_enemy_hp_mult = 1.3
	for unit: CombatUnit in enemies:
		if is_instance_valid(unit) and unit.alive:
			unit.max_hp *= _enemy_hp_mult
			unit.hp *= _enemy_hp_mult
	if hud != null:
		hud.show_toast("背水一战：主将与友军伤害 +35% ｜ 敌军生命上限 +30%")
		hud.flash_danger("背水一战", 3.0)


func last_stand_damage_multiplier() -> float:
	return 1.35 if _last_stand_active else 1.0


## 英雄模式把鼠标藏起来，只保留准星式朝向；战略模式/暂停/菜单/卡牌/HUD 悬停时恢复系统指针。
func _update_cursor() -> void:
	if mobile_controls != null:
		return
	var show_cursor := ended or GameClock.is_strategy() or GameClock.is_modal_paused() or upgrade_open
	if hud != null and (hud.is_info_open() or hud.has_hint_open() or hud._cutscene_skip.is_valid()):
		show_cursor = true
	if not show_cursor and is_inside_tree():
		var hovered := get_viewport().gui_get_hovered_control()
		if hovered != null and hovered != hud:
			show_cursor = true
	# 英雄模式隐藏指针但把鼠标锁在窗口内；否则指针移出窗口后瞄准方向会失效。
	var want := Input.MOUSE_MODE_VISIBLE if show_cursor else Input.MOUSE_MODE_CONFINED_HIDDEN
	if Input.get_mouse_mode() != want:
		Input.set_mouse_mode(want)


## 相机与主将之间的城墙/塔身虚化：只改透明度，不改碰撞、不隐藏标签。
func _update_occlusion(delta: float) -> void:
	_occlusion_timer -= delta
	if _occlusion_timer > 0.0:
		return
	_occlusion_timer = 0.08
	_refresh_occlusion_roots()
	if hero_unit == null or camera == null or hero_unit.dead or GameClock.is_strategy():
		for root: Node3D in _occlusion_roots:
			_set_occlusion_root_alpha(root, 0.0)
		return
	var from := camera.global_position
	var targets := [
		hero_unit.global_position + Vector3(0, 1.05, 0),
		hero_unit.global_position + Vector3(0, 1.75, 0),
	]
	for root: Node3D in _occlusion_roots:
		if not is_instance_valid(root):
			continue
		var box := _occlusion_aabb(root)
		if not box.has_volume():
			continue
		var blocked := false
		for target: Vector3 in targets:
			if _segment_hits_aabb(from, target, box.grow(0.18)):
				blocked = true
				break
		_set_occlusion_root_alpha(root, 0.55 if blocked else 0.0)


func _refresh_occlusion_roots() -> void:
	_occlusion_roots.clear()
	if fort != null and is_instance_valid(fort):
		for node: Node3D in fort.occlusion_nodes:
			if node != null and is_instance_valid(node):
				_occlusion_roots.append(node)
	for slot: TowerSlot in towers:
		if slot != null and is_instance_valid(slot) and slot.visible and slot.body != null:
			_occlusion_roots.append(slot.body)


func _occlusion_aabb(root: Node3D) -> AABB:
	var result := AABB()
	var has_point := false
	for child: Node in root.find_children("*", "GeometryInstance3D", true, false):
		var geometry := child as GeometryInstance3D
		if geometry == null or not geometry.is_visible_in_tree():
			continue
		var source_mesh: Mesh = null
		if geometry is MeshInstance3D:
			source_mesh = (geometry as MeshInstance3D).mesh
		elif geometry is MultiMeshInstance3D:
			var multi := geometry as MultiMeshInstance3D
			if multi.multimesh != null:
				source_mesh = multi.multimesh.mesh
		if source_mesh == null:
			continue
		var local := source_mesh.get_aabb()
		for corner in 8:
			var point := geometry.global_transform * local.get_endpoint(corner)
			if not has_point:
				result = AABB(point, Vector3.ZERO)
				has_point = true
			else:
				result = result.expand(point)
	return result


func _segment_hits_aabb(from: Vector3, to: Vector3, box: AABB) -> bool:
	var steps := 18
	for i in steps + 1:
		var point := from.lerp(to, float(i) / float(steps))
		if box.has_point(point):
			return true
	return false


func _set_occlusion_root_alpha(root: Node3D, alpha: float) -> void:
	if root == null or not is_instance_valid(root):
		return
	for child: Node in root.find_children("*", "GeometryInstance3D", true, false):
		var geometry := child as GeometryInstance3D
		if geometry != null:
			geometry.transparency = alpha


func _update_camera(delta: float) -> void:
	if camera == null or hero_unit == null:
		return
	var target_pos: Vector3
	var look: Vector3
	if GameClock.is_strategy():
		# 等距/斜俯视，接近参考图的体素沙盘感；英雄模式仍为跟随透视。
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = 80.0
		target_pos = Vector3(32, 36, -54)
		look = Vector3(0, 0, 10)
	else:
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = 48.0
		var focus: Vector3 = hero_unit.global_position
		if hero_unit.dead:
			focus = Vector3(0, 0, -10)
		var aim_offset := Vector3.ZERO
		if not hero_unit.dead and not hero_unit.auto_mode and hero_unit.aim_dir.length() > 0.1:
			aim_offset = hero_unit.aim_dir * 2.2
		target_pos = focus + Vector3(0, 17, -15) + aim_offset * 0.55
		look = focus + Vector3(0, 2.0, 3.5) + aim_offset
	var weight := 1.0 - exp(-7.0 * delta)
	camera.global_position = camera.global_position.lerp(target_pos, weight)
	_look_point = _look_point.lerp(look, weight)
	if camera.global_position.distance_to(_look_point) > 0.5:
		camera.look_at(_look_point, Vector3.UP)
	if shake_amount > 0.005:
		var shake := Vector3(
			randf_range(-1.0, 1.0), randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)
		) * shake_amount
		camera.global_position += shake
		shake_amount = lerpf(shake_amount, 0.0, 1.0 - exp(-7.0 * delta))
	_update_gate_marker()


func _update_gate_marker() -> void:
	if hud == null or camera == null or hero_unit == null:
		return
	var gate_pos := Vector3(0, 4, FortBuilder.WALL_Z)
	var viewport := get_viewport()
	if viewport == null:
		return
	var rect := viewport.get_visible_rect()
	var behind := camera.is_position_behind(gate_pos)
	var screen := camera.unproject_position(gate_pos)
	var in_view := not behind and rect.has_point(screen)
	if in_view:
		hud.set_gate_marker("", false)
		return
	var text := "▼ 城门在身后"
	if not behind:
		if screen.y >= rect.size.y:
			text = "▼ 城门在下方"
		elif screen.y < 0.0:
			text = "▲ 城门在上方"
		elif screen.x < 0.0:
			text = "◀ 城门"
		elif screen.x > rect.size.x:
			text = "城门 ▶"
	hud.set_gate_marker(text, true)


func consume_soul_tide() -> bool:
	if not _soul_tide_ready:
		return false
	_soul_tide_ready = false
	_ally_deaths = 0
	return true


func soul_tide_strike(origin: Vector3, facing: float) -> void:
	if Run.grants.has("soul_tide"):
		aoe_damage(CombatUnit.Team.ALLY, origin, 240.0, 12.0, hero_unit)
		spawn_aoe_effect(origin, 12.0, Color(1.0, 0.42, 0.18))
		spawn_soul_tide(origin, facing)
		spawn_slash(origin, facing, 8.0, Color(1.0, 0.45, 0.20), 10, 360.0)
		add_shake(0.3)
		if hud != null:
			hud.show_toast("英魂怒潮：全屏烈焰震荡！")


func spawn_soul_echo(point: Vector3, facing: float) -> void:
	if hero_unit == null or not is_instance_valid(hero_unit):
		return
	var echo: Node3D = load("res://scripts/battle/soul_echo.gd").new()
	echo.setup(self, hero_unit)
	echo.position = point + Vector3(sin(facing + PI), 0, cos(facing + PI)) * 0.8
	echo.rotation.y = facing
	add_child(echo)


func find_bounce_target(point: Vector3, max_dist: float, exclude: Array) -> CombatUnit:
	var best: CombatUnit = null
	var best_dist := max_dist
	for unit: CombatUnit in enemies:
		if not is_instance_valid(unit) or not unit.alive or exclude.has(unit):
			continue
		var dist := point.distance_to(unit.global_position)
		if dist < best_dist:
			best_dist = dist
			best = unit
	return best


## 五雷正法：从瞄准点开始，沿最近敌人连续跳跃；无资产时用体素折线电弧兜底。
func chain_lightning(source: Node, start_point: Vector3, damage: float, chains: int) -> void:
	var used: Array = []
	var from := start_point
	var target: CombatUnit = find_nearest_enemy_to(start_point, 18.0)
	for i in maxi(1, chains):
		if target == null or not is_instance_valid(target) or not target.alive or used.has(target):
			break
		var to := target.global_position + Vector3(0, 1.0, 0)
		_spawn_lightning_arc(from, to)
		apply_damage(source, target, damage * (1.0 - 0.12 * float(i)))
		if Run.grants.has("thunder_chain_plus"):
			target.apply_slow(0.55, 1.5)
		if Run.grants.has("thunder_burst") and i > 0:
			aoe_damage(CombatUnit.Team.ALLY, target.global_position, damage * 0.35, 2.2, source, target)
		used.append(target)
		from = to
		target = find_nearest_enemy_to(from, 8.5, used)


func _spawn_lightning_arc(from: Vector3, to: Vector3) -> void:
	var distance := from.distance_to(to)
	if distance < 0.1:
		return
	if ResourceLoader.exists(VFX_FIVE_THUNDER):
		var node := _spawn_glb_vfx(VFX_FIVE_THUNDER, from, 1.0, "play", 0.35)
		if node != null:
			node.look_at(to, Vector3.UP)
			node.scale.z = distance / 4.0
			return
	var root := Node3D.new()
	root.position = from
	add_child(root)
	var direction := to - from
	var segments := 7
	var gold := _fx_material(Color(0.92, 0.78, 0.36), 0.85, false)
	var cyan := _fx_material(Color(0.34, 0.66, 0.82), 0.65, false)
	for i in segments:
		var t := (float(i) + 0.5) / float(segments)
		var p := direction * t
		p.x += sin(float(i) * 2.7) * 0.16
		p.y += cos(float(i) * 3.1) * 0.12
		var piece := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.07, 0.07, maxf(0.18, distance / float(segments) * 1.15))
		piece.mesh = box
		piece.material_override = gold if i % 2 == 0 else cyan
		piece.position = p
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(piece)
	var tween := create_tween()
	tween.tween_property(root, "scale", Vector3(0.2, 0.2, 0.2), 0.18)
	tween.tween_callback(root.queue_free)
	add_shake(0.06)


func _tick_card_timers(d: float) -> void:
	if d <= 0.0:
		return
	if Run.grants.has("frm_medic") and not allies.is_empty():
		_frm_medic_tick -= d
		if _frm_medic_tick <= 0.0:
			_frm_medic_tick = float(Run.grants.get("frm_medic_every", 6.0))
			var pct := float(Run.grants.get("frm_medic_pct", 0.16))
			for ally: CombatUnit in allies:
				if is_instance_valid(ally) and ally.alive:
					ally.heal(ally.max_hp * pct)
	if Run.grants.has("ars_key"):
		_ars_key_tick -= d
		if _ars_key_tick <= 0.0:
			_ars_key_tick = float(Run.grants.get("ars_key_every", 6.0))
			reset_tower_fire_cooldowns()
			for ally: CombatUnit in allies:
				if is_instance_valid(ally) and ally.alive and ally.is_ranged:
					ally.attack_cd = 0.0
			Run.add_temp_modifier("ars_key_damage", float(Run.grants.get("ars_key_pct", 1.0)), 1.0)
			_refresh_from_modifiers()
			if hud != null:
				hud.show_toast("万箭齐发：塔与远程齐射！")
	if Run.grants.has("bas_logs"):
		_bas_logs_tick -= d
		if _bas_logs_tick <= 0.0:
			_bas_logs_tick = float(Run.grants.get("bas_logs_every", 5.0))
			var depth := float(Run.grants.get("bas_logs_depth", 4.0))
			var targets := enemies_in_wall_zone(depth)
			if not targets.is_empty():
				var point: Vector3 = targets[0].global_position
				aoe_damage(CombatUnit.Team.ALLY, point, float(Run.grants.get("bas_logs_dmg", 60.0)), 3.2, self)
				spawn_rolling_logs(point)
				add_shake(0.08)
	if Run.grants.has("ctl_key"):
		_ctl_key_tick -= d
		if _ctl_key_tick <= 0.0:
			_ctl_key_tick = 0.45
			for unit: CombatUnit in enemies_in_wall_zone(float(Run.grants.get("ctl_key_depth", 8.0))):
				unit.apply_slow(float(Run.grants.get("ctl_key_slow", 0.52)), 0.7)


func enemies_in_wall_zone(depth: float) -> Array:
	var result: Array = []
	var wall_z := FortBuilder.WALL_Z + 1.2
	for unit: CombatUnit in enemies:
		if is_instance_valid(unit) and unit.alive and absf(unit.global_position.z - wall_z) <= depth:
			result.append(unit)
	return result


func _bas_key_shock() -> void:
	var depth := float(Run.grants.get("bas_key_depth", 10.0))
	var wall_z := FortBuilder.WALL_Z + 1.2
	var point := Vector3(0, 0, wall_z + depth * 0.5)
	aoe_damage(CombatUnit.Team.ALLY, point, float(Run.grants.get("bas_key_dmg", 120.0)), depth, self)
	for unit: CombatUnit in enemies_in_wall_zone(depth):
		var push := unit.global_position - Vector3(0, 0, wall_z)
		push.y = 0.0
		if push.length() > 0.05:
			unit.apply_knockback(push.normalized(), float(Run.grants.get("bas_key_push", 7.5)))
	spawn_aoe_effect(point, depth, Color(0.95, 0.72, 0.35))
	add_shake(0.16)
	if hud != null:
		hud.show_toast("以城为刃：城墙崩口放出冲击！")


func burn_wind_attack_speed() -> float:
	if not Run.grants.has("burn_wind"):
		return 1.0
	var count := 0
	for unit: CombatUnit in enemies:
		if is_instance_valid(unit) and unit.alive and unit.burn_stacks > 0:
			count += 1
	return 1.0 + minf(0.45, float(count) * 0.03)


func burn_detonate(target: CombatUnit) -> void:
	if target == null or not is_instance_valid(target) or not target.alive:
		return
	var point := target.global_position
	target.burn_stacks = 0
	target.burn_dps = 0.0
	target.burn_until = -1.0
	explosion_damage(CombatUnit.Team.ALLY, point, 120.0, 3.5, self)
	var blast_radius := explosion_radius(CombatUnit.Team.ALLY, 3.5)
	spawn_aoe_effect(point, blast_radius, Color(1.0, 0.42, 0.12))
	spawn_skyfire(point, blast_radius)
	if hud != null:
		hud.show_toast("天火焚城：灼烧层数引爆！")


## 天火焚城：火油罐命中带灼烧的敌人时，引爆最近目标的全部层数。
func firepot_ignite(team: int, point: Vector3, damage: float, radius: float, source: Node) -> void:
	var detonate_target: CombatUnit = null
	var best_distance := explosion_radius(team, radius)
	var pool: Array[CombatUnit] = enemies if team == CombatUnit.Team.ALLY else allies
	for unit: CombatUnit in pool:
		if not is_instance_valid(unit) or not unit.alive or unit.burn_stacks <= 0:
			continue
		var distance := point.distance_to(unit.global_position)
		if distance <= best_distance:
			best_distance = distance
			detonate_target = unit
	explosion_damage(team, point, damage, radius, source)
	if detonate_target != null and is_instance_valid(detonate_target) and detonate_target.alive:
		burn_detonate(detonate_target)


func pull_enemies(center: Vector3, radius: float, strength: float) -> void:
	for unit: CombatUnit in enemies.duplicate():
		if is_instance_valid(unit) and unit.alive and unit.global_position.distance_to(center) <= radius:
			var push := center - unit.global_position
			push.y = 0.0
			unit.apply_knockback(push, strength)


func control_burst(center: Vector3, radius: float, slow_factor: float, duration: float, push: float) -> void:
	for unit: CombatUnit in enemies.duplicate():
		if not is_instance_valid(unit) or not unit.alive:
			continue
		var offset := unit.global_position - center
		offset.y = 0.0
		if offset.length() > radius:
			continue
		unit.apply_slow(slow_factor, duration)
		if offset.length() > 0.05:
			unit.apply_knockback(offset.normalized(), push)
	spawn_aoe_effect(center, radius, Color(0.62, 0.82, 0.95))


func trigger_tower_volley() -> void:
	for slot: TowerSlot in towers:
		if is_instance_valid(slot):
			slot.force_fire(true)


func reset_tower_fire_cooldowns() -> void:
	for slot: TowerSlot in towers:
		if is_instance_valid(slot):
			slot.cooldown = 0.0


func trigger_army_volley() -> void:
	for ally: CombatUnit in allies:
		if is_instance_valid(ally) and ally.alive and ally.is_ranged:
			ally.attack_cd = 0.0
			ally.attack_if_ready()


func _update_construction_state() -> void:
	var constructing := false
	for slot: TowerSlot in towers:
		if slot.is_constructing():
			constructing = true
			break
	var mult := float(Content.balance_value("wall.construction_damage_mult", 1.5)) if constructing else 1.0
	defense.damage_multiplier = mult


func _on_clock_mode_changed(mode: int, _scale_value: float) -> void:
	if hero_unit != null:
		hero_unit.auto_mode = mode == GameClock.Mode.STRATEGY
		if mode == GameClock.Mode.HERO and _last_clock_mode == GameClock.Mode.STRATEGY and Run.grants.has("strategy_fury"):
			var fury_before := hero_unit.is_fury()
			var fury_cd_before := hero_unit.fury_cd_until
			hero_unit.apply_strategy_fury()
			if not fury_before and hero_unit.fury_cd_until > fury_cd_before:
				spawn_aoe_effect(hero_unit.global_position, 3.0, Color(1.0, 0.78, 0.35))
				add_shake(0.08)
				if hud != null:
					hud.show_toast("运筹决胜：破阵狂热 4 秒！")
	_last_clock_mode = mode
	if _env != null:
		if mode == GameClock.Mode.STRATEGY:
			_env.fog_density = _base_fog_density * 0.06
			_env.fog_light_color = Color(0.14, 0.20, 0.28)
			_env.ambient_light_energy = _base_ambient * 1.38
			_env.adjustment_saturation = 1.36
			_env.adjustment_contrast = 1.14
		else:
			_env.fog_density = _base_fog_density
			_env.fog_light_color = _base_fog_color
			_env.ambient_light_energy = _base_ambient
			_env.adjustment_saturation = 1.14
			_env.adjustment_contrast = 1.05


func _unhandled_input(event: InputEvent) -> void:
	if ended or upgrade_open:
		return
	if event.is_action_pressed("cancel") or event.is_action_pressed("pause"):
		hud.toggle_info_panel()
		return
	if hud.is_info_open():
		return
	if event.is_action_pressed("toggle_strategy"):
		GameClock.set_strategy(not GameClock.is_strategy())
		if GameClock.is_strategy() and not Meta.has_flag("tutorial_strategy"):
			Meta.set_flag("tutorial_strategy", true)
			hud.show_toast("战略模式：战局流速放缓至 1/4，主将自动迎敌，可修城或号令友军")
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_1:
				use_rolling_logs()
				return
			KEY_2:
				use_fire_barrel()
				return


# ---------------------------------------------------------------- 目标查询

func find_nearest_enemy(from_unit: Node3D, max_dist: float) -> CombatUnit:
	var best: CombatUnit = null
	var best_dist := max_dist
	for unit: CombatUnit in enemies:
		if not is_instance_valid(unit) or not unit.alive:
			continue
		var dist := from_unit.global_position.distance_to(unit.global_position)
		if dist < best_dist:
			best_dist = dist
			best = unit
	return best


func find_ally_target(from_unit: Node3D, max_dist: float) -> CombatUnit:
	var origin: Vector3 = from_unit.global_position
	var candidates: Array = []
	for unit: CombatUnit in allies:
		if not is_instance_valid(unit) or not unit.alive:
			continue
		var dist := origin.distance_to(unit.global_position)
		if dist <= max_dist:
			candidates.append({"unit": unit, "dist": dist})
	if candidates.is_empty():
		return null
	candidates.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["dist"] < b["dist"])
	var shortlist: Array = candidates.slice(0, mini(3, candidates.size()))
	var best: CombatUnit = null
	var best_load := 1 << 30
	for entry: Dictionary in shortlist:
		var ally: CombatUnit = entry["unit"]
		var load := 0
		for enemy: CombatUnit in enemies:
			if enemy.target == ally:
				load += 1
		if load < best_load:
			best_load = load
			best = ally
	return best


func find_nearest_ally(_from_unit: Node3D, max_dist: float) -> CombatUnit:
	var origin: Vector3 = _from_unit.global_position
	var best: CombatUnit = null
	var best_dist := max_dist
	for unit: CombatUnit in allies:
		if not is_instance_valid(unit) or not unit.alive:
			continue
		var dist := origin.distance_to(unit.global_position)
		if dist < best_dist:
			best_dist = dist
			best = unit
	return best


func find_nearest_enemy_to(point: Vector3, max_dist: float, exclude: Array = []) -> CombatUnit:
	var best: CombatUnit = null
	var best_dist := max_dist
	for unit: CombatUnit in enemies:
		if not is_instance_valid(unit) or not unit.alive or exclude.has(unit):
			continue
		var dist := point.distance_to(unit.global_position)
		if dist < best_dist:
			best_dist = dist
			best = unit
	return best


func count_enemies_near(point: Vector3, radius: float) -> int:
	var count := 0
	var radius_sq := radius * radius
	for unit: CombatUnit in enemies:
		if not is_instance_valid(unit) or not unit.alive:
			continue
		if point.distance_squared_to(unit.global_position) <= radius_sq:
			count += 1
	return count


func enemies_in_arc(origin: Vector3, reach: float, facing: float, arc_degrees: float) -> Array:
	var result: Array = []
	var half_arc := deg_to_rad(arc_degrees * 0.5)
	var forward := Vector3(sin(facing), 0, cos(facing))
	for unit: CombatUnit in enemies:
		if not is_instance_valid(unit) or not unit.alive:
			continue
		var offset: Vector3 = unit.global_position - origin
		offset.y = 0.0
		var dist := offset.length()
		# 近战弧范围与刀光/枪风的实际半径一致，不再额外加体型半径。
		if dist > reach or dist < 0.01:
			continue
		var angle := forward.angle_to(offset.normalized())
		if angle <= half_arc:
			result.append(unit)
	return result


func find_enemy_near_ray(origin: Vector3, direction: Vector3, max_dist: float, max_angle_deg: float) -> CombatUnit:
	var best: CombatUnit = null
	var best_dist := max_dist
	var max_angle := deg_to_rad(max_angle_deg)
	for unit: CombatUnit in enemies:
		if not is_instance_valid(unit) or not unit.alive:
			continue
		var offset: Vector3 = unit.global_position - origin
		offset.y = 0.0
		var dist := offset.length()
		if dist > max_dist or dist < 0.01:
			continue
		if direction.angle_to(offset.normalized()) <= max_angle and dist < best_dist:
			best_dist = dist
			best = unit
	return best


func _rebuild_separation_grid() -> void:
	_sep_cells.clear()
	for unit: CombatUnit in enemies:
		if is_instance_valid(unit) and not unit.is_dead:
			_add_to_separation_grid(unit)
	for unit: CombatUnit in allies:
		if is_instance_valid(unit) and not unit.is_dead:
			_add_to_separation_grid(unit)
	if hero_unit != null and is_instance_valid(hero_unit) and not hero_unit.is_dead:
		_add_to_separation_grid(hero_unit)


func _add_to_separation_grid(unit: CombatUnit) -> void:
	var key := Vector2i(
		floori(unit.global_position.x / SEPARATION_CELL),
		floori(unit.global_position.z / SEPARATION_CELL)
	)
	if not _sep_cells.has(key):
		_sep_cells[key] = []
	_sep_cells[key].append(unit)


func separation_for(unit: CombatUnit) -> Vector3:
	if _sep_cells.is_empty():
		_rebuild_separation_grid()
	var cell := Vector2i(
		floori(unit.global_position.x / SEPARATION_CELL),
		floori(unit.global_position.z / SEPARATION_CELL)
	)
	var push := Vector3.ZERO
	for dx: int in [-1, 0, 1]:
		for dz: int in [-1, 0, 1]:
			var bucket: Array = _sep_cells.get(cell + Vector2i(dx, dz), [])
			for other_value: Variant in bucket:
				if not is_instance_valid(other_value):
					continue
				if not (other_value is CombatUnit):
					continue
				var other: CombatUnit = other_value
				if other == unit or other.is_dead:
					continue
				# 英雄只与友军互相推挤；其他单位与同阵营 + 英雄推挤
				if other != hero_unit and other.team != unit.team:
					continue
				var offset := unit.global_position - other.global_position
				offset.y = 0.0
				var dist := offset.length()
				var padding := 0.35 if other == hero_unit and unit != hero_unit else 0.7
				var min_dist := unit.body_radius + other.body_radius + padding
				if dist < min_dist and dist > 0.001:
					push += offset.normalized() * (min_dist - dist) * 2.2
	if push.length() > 2.4:
		push = push.normalized() * 2.4
	return push


func apply_damage(source: Node, target: CombatUnit, amount: float, silent: bool = false, is_explosion: bool = false, minimum_lifesteal: float = 0.0) -> float:
	if ended or target == null or not is_instance_valid(target) or not target.alive:
		return 0.0
	if source == hero_unit:
		notify_hero_attack()
	var before := target.hp
	var adjusted_amount := amount
	if target is EnemyUnit and (source is HeroUnit or source is AllyUnit):
		var enemy_target := target as EnemyUnit
		enemy_target.provoked_until = GameClock.game_seconds + 3.0
		enemy_target.provoked_by = source as CombatUnit
	if source is HeroUnit or source is AllyUnit:
		adjusted_amount *= last_stand_damage_multiplier()
	if Run.grants.has("tower_sacrifice") and source != null and (source is HeroUnit or source is AllyUnit):
		adjusted_amount *= 1.45
	if source == hero_unit and Run.grants.has("opportunist"):
		var vulnerable := target.slow_until > GameClock.game_seconds or target.knockback_velocity.length() > 0.05
		if target is BossUnit and (target as BossUnit).is_broken():
			vulnerable = true
		if vulnerable:
			adjusted_amount *= 1.4
	if source == hero_unit and hero_unit != null and hero_unit.weapon_id == "spear" and Run.grants.has("spear_armor_pierce"):
		var armored := target is BossUnit
		if target is EnemyUnit and (target as EnemyUnit).siege:
			armored = true
		if armored:
			adjusted_amount *= 1.4
	if target is EnemyUnit:
		var enemy := target as EnemyUnit
		if target is BossUnit or enemy.enemy_id == "raider" or enemy.siege:
			adjusted_amount *= 1.0 + float(Run.grants.get("damage_vs_elite", 0.0)) + Run.modifier("damage_vs_elite")
		if target is BossUnit:
			adjusted_amount *= 1.0 + Run.modifier("boss_damage")
			if Run.grants.has("hunt_key") and target.hp_ratio() < float(Run.grants.get("hunt_key_threshold", 0.5)):
				adjusted_amount *= 1.0 + float(Run.grants.get("hunt_key_pct", 0.6))
		if target.slow_until > GameClock.game_seconds:
			adjusted_amount *= 1.0 + float(Run.grants.get("damage_vs_slowed", 0.0)) + Run.modifier("damage_vs_slowed_bond")
		if Run.grants.has("ctl_key") and absf(target.global_position.z - (FortBuilder.WALL_Z + 1.2)) <= float(Run.grants.get("ctl_key_depth", 8.0)):
			adjusted_amount *= 1.0 + float(Run.grants.get("ctl_key_pct", 0.3))
	if source == hero_unit and hero_unit != null and Run.grants.has("val_lastditch"):
		if hero_unit.hp_ratio() < float(Run.grants.get("val_lastditch_threshold", 0.5)):
			adjusted_amount *= 1.0 + float(Run.grants.get("val_lastditch", 0.4))
	if Run.grants.has("ars_steady") and defense.hp_ratio() >= float(Run.grants.get("ars_steady_threshold", 0.6)):
		if source is TowerSlot or (source is AllyUnit and (source as AllyUnit).is_ranged):
			adjusted_amount *= 1.0 + float(Run.grants.get("ars_steady", 0.2))
	target.receive_damage(adjusted_amount, source)
	var lost := before - target.hp
	if lost <= 0.001:
		return 0.0
	_record_damage(source, lost)
	if not silent:
		# 小兵近战不发声：只有英雄作为攻击者/受击者时才播放命中音。
		if source == hero_unit or target == hero_unit:
			var attacker := source as CombatUnit
			var hit_sound := "hit_ranged" if attacker != null and attacker.is_ranged else "hit_melee"
			AudioManager.play_sfx(hit_sound, -16.0)
		spawn_impact(target.global_position, Color(0.95, 0.85, 0.6) if target.team == CombatUnit.Team.ENEMY else Color(0.7, 0.85, 0.95))
		if source == hero_unit:
			spawn_damage_number(target.global_position, lost, Color(0.95, 0.82, 0.45))
		elif source is TowerSlot:
			spawn_damage_number(target.global_position, lost, Color(0.75, 0.86, 0.95))
		elif source == self:
			# 滚木/火油等战场战法：用暖橙色数字，战略视角下也能看清命中。
			spawn_damage_number(target.global_position, lost, Color(1.0, 0.66, 0.25))
		var gunner_shot := source is AllyUnit and String((source as AllyUnit).unit_id) == "gunner"
		var hero_firelance := source == hero_unit and hero_unit != null and hero_unit.weapon_id == "firelance"
		var tower_firelance := source is TowerSlot and String((source as TowerSlot).type_id) == "firelance_tower"
		if gunner_shot or hero_firelance or tower_firelance:
			spawn_damage_number(target.global_position, lost, Color(0.98, 0.86, 0.55))
			var push_dir := target.global_position - (source as Node3D).global_position
			push_dir.y = 0.0
			target.apply_knockback(push_dir, 0.3)
			if source is Node3D:
				spawn_gun_hit(target.global_position + Vector3(0, 0.85, 0), push_dir)
		if hero_firelance and not GameClock.is_strategy():
			add_shake(0.05)
			GameClock.hitstop(0.03)
		if source == hero_unit and source is CombatUnit and not (source as CombatUnit).is_ranged and not GameClock.is_strategy():
			var now := Time.get_ticks_msec()
			if now - _last_hitstop_ms > 120:
				_last_hitstop_ms = now
				GameClock.hitstop(0.04)
	if source == hero_unit and hero_unit != null and hero_unit.alive:
		var steal := maxf(float(Run.grants.get("lifesteal", 0.0)), minimum_lifesteal)
		if steal > 0.0:
			hero_unit.heal(lost * steal)
			spawn_damage_number(hero_unit.global_position, lost * steal, Color(0.55, 0.9, 0.55))
	if lost >= 12.0:
		add_shake(minf(0.12, lost * 0.004))
	if target.team == CombatUnit.Team.ALLY and source is EnemyUnit and Run.grants.has("thorns"):
		var attacker := source as EnemyUnit
		var thorns := float(Run.grants.get("thorns", 0.0))
		# 铁蒺藜只反伤近身肉搏，不反弹弓矢与火器。
		if thorns > 0.0 and attacker != null and not attacker.is_ranged:
			apply_damage(null, attacker, lost * thorns, true)
	if not target.alive:
		if source == hero_unit:
			if Run.grants.has("sword_harvest"):
				hero_unit.heal(4.0)
				if hero_unit.weapon_id == "sword" and not Run.grants.has("sword_harvest_next"):
					Run.grant("sword_harvest_next", true)
			var kill_heal := Run.modifier("hero_kill_heal")
			if kill_heal > 0.0:
				hero_unit.heal(kill_heal)
			if Run.grants.has("kill_cd"):
				hero_unit.reduce_cooldowns(0.4)
		if not (target is HeroUnit):
			_handle_kill(target, source, amount if is_explosion else 0.0)
		_queue_resolution()
	return lost


func apply_on_hit(target: CombatUnit, effects: Dictionary, source: Node) -> void:
	if target == null or not is_instance_valid(target) or not target.alive:
		return
	var allied_source := source_team(source) == CombatUnit.Team.ALLY
	if bool(effects.get("frost", false)):
		target.apply_slow(0.5 if allied_source and Run.grants.has("frost_fan") else 0.65, 2.5)
	if bool(effects.get("ctl_trip", false)):
		target.apply_slow(float(Run.grants.get("ctl_trip_slow", 0.44)), float(Run.grants.get("ctl_trip_dur", 3.0)))
	if bool(effects.get("burn", false)):
		var burn_dps := 3.0
		if allied_source and Run.grants.has("flame_pierce"):
			burn_dps = 4.5
		elif allied_source and Run.grants.has("firelance_burn") and source == hero_unit and hero_unit != null and hero_unit.weapon_id == "firelance":
			burn_dps = 4.0
		target.apply_burn(burn_dps, 4.0)
	if effects.has("knockback") and source is Node3D:
		var direction := target.global_position - (source as Node3D).global_position
		direction.y = 0.0
		target.apply_knockback(direction, float(effects["knockback"]))
	spawn_impact(target.global_position, Color(0.6, 0.85, 1.0) if effects.has("frost") else Color(1.0, 0.55, 0.2), 0.12)



func _record_damage(source: Node, amount: float) -> void:
	if amount <= 0.0:
		return
	var key := "other"
	if source == hero_unit:
		key = "hero"
	elif source is TowerSlot:
		key = "tower"
	elif source is AllyUnit:
		key = "ally"
	damage_stats[key] = float(damage_stats.get(key, 0.0)) + amount


func aoe_damage(team: int, point: Vector3, damage: float, radius: float, source: Node, exclude: CombatUnit = null) -> void:
	_damage_in_radius(team, point, damage, radius, source, exclude, false)


func explosion_radius(team: int, radius: float) -> float:
	return radius * (1.0 + Run.modifier("blast_radius")) if team == CombatUnit.Team.ALLY else radius


func explosion_damage(team: int, point: Vector3, damage: float, radius: float, source: Node, exclude: CombatUnit = null, damage_already_scaled: bool = false) -> void:
	var player_blast := team == CombatUnit.Team.ALLY
	if player_blast and not damage_already_scaled:
		damage *= 1.0 + float(Run.grants.get("blast_powder", 0.0)) + Run.modifier("blast_damage")
	_damage_in_radius(team, point, damage, explosion_radius(team, radius), source, exclude, player_blast)


func _damage_in_radius(team: int, point: Vector3, damage: float, radius: float, source: Node, exclude: CombatUnit, player_blast: bool) -> void:
	var pool: Array[CombatUnit] = enemies if team == CombatUnit.Team.ALLY else allies
	if team == CombatUnit.Team.ENEMY and hero_unit != null and hero_unit.alive and hero_unit != exclude:
		var hero_dist := point.distance_to(hero_unit.global_position)
		if hero_dist <= radius:
			apply_damage(source, hero_unit, damage)
	var knockback := Run.modifier("blast_knockback") if player_blast else 0.0
	var snapshot: Array[CombatUnit] = pool.duplicate()
	for unit: CombatUnit in snapshot:
		if not is_instance_valid(unit) or not unit.alive or unit == exclude:
			continue
		# 圆形预警与命中都用同一半径：圆心进入圈内才算命中，边界不额外放宽。
		if point.distance_to(unit.global_position) <= radius:
			apply_damage(source, unit, damage, false, player_blast)
			if knockback > 0.0 and unit.alive:
				var push := unit.global_position - point
				push.y = 0.0
				if push.length() > 0.05:
					unit.apply_knockback(push.normalized(), knockback)


## 直线冲锋的扫掠命中：到线段的最短距离进入半径即算命中。
func aoe_damage_segment(team: int, from: Vector3, to: Vector3, damage: float, radius: float, source: Node, exclude: CombatUnit = null, hit_once: Variant = null) -> void:
	var hit_log: Dictionary = hit_once if hit_once is Dictionary else {}
	var track_once := hit_once is Dictionary
	var pool: Array[CombatUnit] = enemies if team == CombatUnit.Team.ALLY else allies
	if team == CombatUnit.Team.ENEMY and hero_unit != null and hero_unit.alive:
		var hero_id := hero_unit.get_instance_id()
		if (not track_once or not hit_log.has(hero_id)) and _flat_distance_to_segment(hero_unit.global_position, from, to) <= radius:
			apply_damage(source, hero_unit, damage)
			if track_once:
				hit_log[hero_id] = true
	var snapshot: Array[CombatUnit] = pool.duplicate()
	for unit: CombatUnit in snapshot:
		if not is_instance_valid(unit) or not unit.alive or unit == exclude:
			continue
		var unit_id := unit.get_instance_id()
		if track_once and hit_log.has(unit_id):
			continue
		if _flat_distance_to_segment(unit.global_position, from, to) <= radius:
			apply_damage(source, unit, damage)
			if track_once:
				hit_log[unit_id] = true


func _closest_point_on_segment_xz(point: Vector3, from: Vector3, to: Vector3) -> Vector3:
	var p := Vector3(point.x, 0.0, point.z)
	var a := Vector3(from.x, 0.0, from.z)
	var b := Vector3(to.x, 0.0, to.z)
	var ab := b - a
	var length_sq := ab.length_squared()
	if length_sq <= 0.000001:
		return a
	var t := clampf((p - a).dot(ab) / length_sq, 0.0, 1.0)
	return a + ab * t


func _flat_distance_to_segment(point: Vector3, from: Vector3, to: Vector3) -> float:
	var p := Vector3(point.x, 0.0, point.z)
	return p.distance_to(_closest_point_on_segment_xz(point, from, to))


## 手机端远处单位不必走完整 CharacterBody3D 碰撞；直接积分位置，靠近后再恢复。
func should_use_simple_movement(unit: CombatUnit) -> bool:
	if not Platform.is_mobile() or hero_unit == null or not is_instance_valid(hero_unit):
		return false
	return unit.global_position.distance_squared_to(hero_unit.global_position) > 28.0 * 28.0


func wall_plane_z() -> float:
	return FortBuilder.WALL_Z + 1.2


func add_shake(amount: float) -> void:
	if not Meta.screen_shake or amount <= 0.0:
		return
	shake_amount = maxf(shake_amount, amount * SHAKE_SCALE)


func _boss_telegraph_path(kind: String) -> String:
	match kind:
		"poison":
			return VFX_BOSS_TELEGRAPH_POISON
		"cannon":
			return VFX_BOSS_TELEGRAPH_CANNON
		"slam":
			return VFX_BOSS_TELEGRAPH_SLAM
		"volley":
			return VFX_BOSS_TELEGRAPH_VOLLEY
		"charge":
			return VFX_BOSS_TELEGRAPH_CHARGE
	return ""


## Boss 预警属于必读信息：不受 reduced_vfx / 特效预算裁剪，确保范围始终可见。
func _spawn_boss_telegraph(kind: String, point: Vector3, radius: float) -> Node3D:
	var path := _boss_telegraph_path(kind)
	if path == "" or not ResourceLoader.exists(path):
		return null
	var packed: Resource = _effect_scene_cache.get(path)
	if packed == null:
		packed = load(path)
		_effect_scene_cache[path] = packed
	if not (packed is PackedScene):
		return null
	var node := (packed as PackedScene).instantiate() as Node3D
	if node == null:
		return null
	add_child(node)
	node.position = point + Vector3(0, 0.08, 0)
	node.scale = Vector3(radius, 1.0, radius)
	VoxelModel.apply_vertex_colors(node)
	return node


## 方形底图提供箭头，显示边缘按扫掠线段裁为圆头。
func _charge_warning_surface(origin: Vector3, dir: Vector3, radius: float, length: float, use_art: bool) -> ShaderMaterial:
	var surface := ShaderMaterial.new()
	surface.shader = preload("res://assets/glb/vfx/charge_warning.gdshader")
	surface.set_shader_parameter("start_xz", Vector2(origin.x, origin.z))
	surface.set_shader_parameter("direction_xz", Vector2(dir.x, dir.z))
	surface.set_shader_parameter("travel_length", length)
	surface.set_shader_parameter("radius", radius)
	surface.set_shader_parameter("use_art", use_art)
	return surface

func _spawn_charge_telegraph(origin: Vector3, dir: Vector3, radius: float, length: float) -> Node3D:
	if not ResourceLoader.exists(VFX_BOSS_TELEGRAPH_CHARGE):
		return null
	var packed: Resource = _effect_scene_cache.get(VFX_BOSS_TELEGRAPH_CHARGE)
	if packed == null:
		packed = load(VFX_BOSS_TELEGRAPH_CHARGE)
		_effect_scene_cache[VFX_BOSS_TELEGRAPH_CHARGE] = packed
	if not (packed is PackedScene):
		return null
	var node := (packed as PackedScene).instantiate() as Node3D
	if node == null:
		return null
	add_child(node)
	node.position = origin - dir * radius + Vector3(0, 0.08, 0)
	node.rotation.y = atan2(dir.x, dir.z)
	node.scale = Vector3(radius, 1.0, (length + radius * 2.0) / 4.0)
	var surface := _charge_warning_surface(origin, dir, radius, length, true)
	for part: Node in node.find_children("*", "MeshInstance3D", true, false):
		(part as MeshInstance3D).material_override = surface
	if node is MeshInstance3D:
		(node as MeshInstance3D).material_override = surface
	return node


func show_charge_warning(origin: Vector3, direction: Vector3, radius: float, length: float) -> void:
	clear_charge_warning()
	var dir := direction
	dir.y = 0.0
	if dir.length() < 0.01:
		dir = Vector3(0, 0, 1)
	dir = dir.normalized()
	var node := _spawn_charge_telegraph(origin, dir, radius, length)
	if node != null:
		charge_warning = node
		return
	node = MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = Vector3(radius * 2.0, 0.06, length + radius * 2.0)
	(node as MeshInstance3D).mesh = mesh
	(node as MeshInstance3D).material_override = _charge_warning_surface(origin, dir, radius, length, false)
	node.position = origin + dir * (length * 0.5)
	node.position.y = 0.08
	node.rotation.y = atan2(dir.x, dir.z)
	add_child(node)
	charge_warning = node


func clear_charge_warning() -> void:
	if charge_warning != null and is_instance_valid(charge_warning):
		charge_warning.queue_free()
	charge_warning = null


## 伤害数字使用固定池，避免密集战斗反复 new/queue_free Label3D 造成分配尖峰。
func _take_damage_label() -> Label3D:
	if _damage_labels.size() < _damage_label_limit:
		var created := Label3D.new()
		created.pixel_size = 0.012
		created.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		created.no_depth_test = true
		created.outline_size = 10
		created.outline_modulate = Color(0.08, 0.05, 0.03, 0.95)
		add_child(created)
		_damage_labels.append(created)
		return created
	var reused := _damage_labels[_damage_label_cursor]
	_damage_label_cursor = (_damage_label_cursor + 1) % _damage_labels.size()
	return reused


func spawn_damage_number(point: Vector3, amount: float, effect_color: Color) -> void:
	if Meta.reduced_vfx or damage_number_budget <= 0:
		return
	damage_number_budget -= 1
	var label := _take_damage_label()
	if label.has_meta("tween"):
		var old_tween: Variant = label.get_meta("tween")
		if old_tween is Tween and old_tween.is_valid():
			old_tween.kill()
	label.visible = true
	label.text = str(int(round(amount))) if amount >= 1.0 else "%.1f" % amount
	label.font_size = 56 if amount >= 20.0 else 44
	label.modulate = effect_color
	label.position = point + Vector3(randf_range(-0.35, 0.35), 1.7, randf_range(-0.35, 0.35))
	var number_scale := 1.9 if GameClock.is_strategy() else 1.0
	label.scale = Vector3.ONE * 0.72 * number_scale
	var tween := create_tween()
	label.set_meta("tween", tween)
	tween.tween_property(label, "position:y", label.position.y + 1.05, 0.7)
	tween.parallel().tween_property(label, "scale", Vector3.ONE * number_scale, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(label, "modulate:a", 0.0, 0.32).set_delay(0.34)
	tween.tween_callback(func() -> void:
		if is_instance_valid(label):
			label.visible = false
	)


func _fx_box() -> BoxMesh:
	if _fx_box_mesh == null:
		_fx_box_mesh = BoxMesh.new()
		_fx_box_mesh.size = Vector3.ONE
	return _fx_box_mesh


func _fx_sphere() -> SphereMesh:
	if _fx_sphere_mesh == null:
		_fx_sphere_mesh = SphereMesh.new()
		_fx_sphere_mesh.radius = 1.0
		_fx_sphere_mesh.height = 2.0
		_fx_sphere_mesh.radial_segments = 12
		_fx_sphere_mesh.rings = 6
	return _fx_sphere_mesh


func _fx_material(color: Color, alpha: float, additive: bool = true) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(color.r, color.g, color.b, alpha)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	if additive:
		material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		material.emission_enabled = true
		material.emission = color
		material.emission_energy_multiplier = 1.25
	return material


func _arc_mesh(reach: float, arc: float, inner_ratio: float, outer_ratio: float) -> ImmediateMesh:
	var key := "%.2f_%.2f_%.2f_%.2f" % [reach, arc, inner_ratio, outer_ratio]
	if _fx_arc_cache.has(key):
		return _fx_arc_cache[key]
	var mesh := ImmediateMesh.new()
	var segments := maxi(10, int(absf(arc) / 0.11))
	mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in segments + 1:
		var t := float(i) / float(segments)
		var angle := -arc * 0.5 + arc * t
		# 月牙形：起手厚、收尾薄，避免看起来像一圈光环
		var inner := inner_ratio + (outer_ratio - inner_ratio - 0.08) * t
		for ratio: float in [inner, outer_ratio]:
			var radius := reach * ratio
			mesh.surface_set_normal(Vector3.UP)
			mesh.surface_add_vertex(Vector3(sin(angle) * radius, 0.92, cos(angle) * radius))
	mesh.surface_end()
	_fx_arc_cache[key] = mesh
	return mesh


## 长枪/投矛的近战突刺。ART-008 资产到位前用一条细长的临时枪风，不再套用宽扇形刀光。
func spawn_spear_thrust(origin: Vector3, facing: float, reach: float) -> void:
	if ResourceLoader.exists(VFX_SPEAR_THRUST):
		var thrust_node := _spawn_glb_vfx(VFX_SPEAR_THRUST, origin, 1.0, "play", 0.3)
		if thrust_node != null:
			thrust_node.position = origin
			thrust_node.rotation.y = facing
			var thrust_scale := clampf(reach / 2.4, 0.65, 2.4)
			thrust_node.scale = Vector3(thrust_scale, thrust_scale, thrust_scale)
			return
	if Meta.reduced_vfx or vfx_budget <= 0:
		return
	vfx_budget -= 1
	var root := Node3D.new()
	root.position = origin
	root.rotation.y = facing
	add_child(root)
	var streak := MeshInstance3D.new()
	var streak_mesh := BoxMesh.new()
	streak_mesh.size = Vector3(0.10, 0.10, maxf(0.8, reach * 0.82))
	streak.mesh = streak_mesh
	var material := _fx_material(Color(0.82, 0.78, 0.64), 0.46, false)
	streak.material_override = material
	streak.position = Vector3(0, 1.05, maxf(0.55, reach * 0.42))
	root.add_child(streak)
	var tween := create_tween()
	tween.tween_property(streak, "scale", Vector3(0.15, 0.15, 0.25), 0.16)
	tween.parallel().tween_property(material, "albedo_color:a", 0.0, 0.16)
	tween.tween_callback(root.queue_free)


func spawn_unit_melee_effect(source: CombatUnit) -> void:
	if source == null or not is_instance_valid(source) or source.is_ranged:
		return
	if source is AllyUnit and String((source as AllyUnit).unit_id) == "spear":
		spawn_spear_thrust(source.global_position, source.rotation.y, source.attack_range)


func spawn_miaodao_slash(origin: Vector3, facing: float, reach: float) -> void:
	if ResourceLoader.exists(VFX_MIAODAO_SLASH):
		var node := _spawn_glb_vfx(VFX_MIAODAO_SLASH, origin, 1.0, "play", 0.32)
		if node != null:
			node.rotation.y = facing
			node.scale = Vector3.ONE * clampf(reach / 4.0, 0.8, 1.6)
			return
	spawn_slash(origin, facing, reach, Color(0.86, 0.78, 0.56), 7, 145.0)


func spawn_dash_afterimage(point: Vector3, direction: Vector3) -> void:
	if ResourceLoader.exists(VFX_DASH_AFTERIMAGE):
		var node := _spawn_glb_vfx(VFX_DASH_AFTERIMAGE, point, 1.0, "play", 0.28)
		if node != null:
			if direction.length() > 0.01:
				node.rotation.y = atan2(direction.x, direction.z)
			return
	var root := Node3D.new()
	root.position = point + Vector3(0, 0.55, 0)
	add_child(root)
	var mat := _fx_material(Color(0.32, 0.62, 0.70), 0.34, false)
	for i in 4:
		var ghost := MeshInstance3D.new()
		var box := BoxMesh.new()
		box.size = Vector3(0.46, 1.05, 0.28)
		ghost.mesh = box
		ghost.material_override = mat.duplicate() if mat != null else null
		ghost.position = -direction.normalized() * float(i) * 0.42 if direction.length() > 0.01 else Vector3(0, 0, -float(i) * 0.42)
		ghost.scale = Vector3.ONE * (1.0 - 0.16 * float(i))
		root.add_child(ghost)
	var tween := create_tween()
	tween.tween_property(root, "scale", Vector3(0.2, 0.2, 0.2), 0.22)
	tween.tween_callback(root.queue_free)


func spawn_boss_break(point: Vector3, radius: float = 3.2) -> void:
	_spawn_glb_vfx(VFX_BOSS_BREAK, point, clampf(radius / 4.0, 0.55, 1.4), "play", 0.5)


## 大戟破甲震阵：敌将破防时向周围杂兵爆发一圈冲击。
func boss_break_shock(point: Vector3, radius: float = 4.5, source: Node = null) -> void:
	aoe_damage(CombatUnit.Team.ALLY, point, 85.0, radius, source, boss)
	spawn_aoe_effect(point, radius, Color(1.0, 0.72, 0.30))
	add_shake(0.16)
	if hud != null:
		hud.show_toast("裂甲震荡：破防余威震伤周围杂兵！")


func spawn_last_stand(point: Vector3) -> void:
	_spawn_glb_vfx(VFX_LAST_STAND, point, 1.0, "play", 1.1, true)


func spawn_skyfire(point: Vector3, radius: float = 3.5) -> void:
	_spawn_glb_vfx(VFX_SKYFIRE, point, clampf(radius / 5.0, 0.5, 1.3), "play", 0.7)


func spawn_soul_tide(point: Vector3, facing: float) -> void:
	var node := _spawn_glb_vfx(VFX_SOUL_TIDE, point, 1.0, "play", 0.9)
	if node != null:
		node.rotation.y = facing


func spawn_rolling_logs(point: Vector3) -> void:
	# 原 GLB 是 24 m 长的一整排原木，俯视时只剩一排黑端面，玩家反馈“看不见/像黑箱子”；
	# 直接改用可读的程序化滚木（两端带浅色木茬），保证任何画质档都清楚。
	_spawn_log_roll_fx(point)


func spawn_fire_barrel(point: Vector3, radius: float = 5.0) -> void:
	_spawn_glb_vfx(VFX_FIRE_BARREL, point, clampf(radius / 5.0, 0.5, 1.3), "play", 0.6, true)
	_spawn_fire_barrel_fx(point, radius)


## 滚木表现：先从城头高度砸到城门前，再向前滚入敌阵；落点扬尘 + 震屏。
func _spawn_log_roll_fx(point: Vector3) -> void:
	var root := Node3D.new()
	root.name = "LogRollFX"
	root.position = point
	add_child(root)
	var wood_a := _fx_material(Color(0.54, 0.35, 0.17), 1.0, false)
	var wood_b := _fx_material(Color(0.40, 0.25, 0.12), 1.0, false)
	var cut := _fx_material(Color(0.78, 0.62, 0.36), 1.0, false)
	for i in 6:
		var x := -6.4 + i * 2.58
		var start_z := -3.0 + float(i % 3) * 0.28
		var holder := Node3D.new()
		holder.position = Vector3(x, 5.4 + float(i % 3) * 0.45, start_z)
		holder.rotation.y = randf_range(-0.08, 0.08)
		root.add_child(holder)
		var log := MeshInstance3D.new()
		var cyl := CylinderMesh.new()
		cyl.top_radius = 0.46
		cyl.bottom_radius = 0.50
		cyl.height = 4.0
		cyl.radial_segments = 8
		cyl.rings = 1
		log.mesh = cyl
		log.material_override = wood_a if i % 2 == 0 else wood_b
		log.rotation.z = PI * 0.5
		holder.add_child(log)
		# 两端的新鲜木茬：俯视时能把原木和“黑箱子”区分开。
		for side: float in [-1.0, 1.0]:
			var cap := MeshInstance3D.new()
			var cap_mesh := CylinderMesh.new()
			cap_mesh.top_radius = 0.44
			cap_mesh.bottom_radius = 0.44
			cap_mesh.height = 0.06
			cap_mesh.radial_segments = 8
			cap_mesh.rings = 1
			cap.mesh = cap_mesh
			cap.material_override = cut
			cap.position.y = side * 2.02
			log.add_child(cap)
		# 0.26s 自由落体 → 落地后继续向前滚。
		var tw := create_tween().set_parallel(true)
		tw.tween_property(holder, "position:y", 0.50, 0.26).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
		tw.tween_property(holder, "position:z", start_z + 1.8, 0.26)
		tw.tween_property(holder, "rotation:x", -5.0, 0.26)
		tw.chain().tween_property(holder, "position:z", 12.5 + randf_range(0.0, 2.0), 1.0).set_ease(Tween.EASE_IN)
		tw.parallel().tween_property(holder, "rotation:x", -22.0, 1.0)
		# 每根原木落地处的尘团。
		var dust := MeshInstance3D.new()
		dust.mesh = _fx_box()
		var dust_material := _fx_material(Color(0.56, 0.45, 0.30), 0.34, false)
		dust.material_override = dust_material
		dust.position = Vector3(x, 0.18, start_z + 1.8)
		dust.scale = Vector3(0.2, 0.1, 0.2)
		root.add_child(dust)
		var dust_tween := create_tween()
		dust_tween.tween_interval(0.22)
		dust_tween.tween_property(dust, "scale", Vector3(1.15, 0.6, 1.15), 0.36)
		dust_tween.parallel().tween_property(dust_material, "albedo_color:a", 0.0, 0.46)
		dust_tween.tween_callback(dust.queue_free)
	# 一排原木砸地的整体震屏与中心土雾：用多团不规则尘块，避免出现一条半透明长条。
	for k in 7:
		var clump := MeshInstance3D.new()
		clump.mesh = _fx_box()
		var clump_material := _fx_material(Color(0.58, 0.47, 0.32), 0.28, false)
		clump.material_override = clump_material
		clump.position = Vector3(-6.0 + k * 2.0 + randf_range(-0.4, 0.4), 0.18 + randf_range(0.0, 0.18), -1.0 + randf_range(-1.4, 1.4))
		clump.scale = Vector3(randf_range(0.8, 1.5), 0.22, randf_range(0.7, 1.3))
		root.add_child(clump)
		var clump_tween := create_tween()
		clump_tween.tween_interval(0.22)
		clump_tween.tween_property(clump, "scale", Vector3(randf_range(1.8, 2.8), 1.1, randf_range(1.6, 2.4)), 0.45)
		clump_tween.parallel().tween_property(clump, "position:y", 0.55, 0.45)
		clump_tween.parallel().tween_property(clump_material, "albedo_color:a", 0.0, 0.55)
		clump_tween.tween_callback(clump.queue_free)
	var self_ref: WeakRef = weakref(self)
	var impact := create_tween()
	impact.tween_interval(0.24)
	impact.tween_callback(func() -> void:
		var battle_node: Node = self_ref.get_ref() as Node
		if battle_node != null and is_instance_valid(battle_node):
			battle_node.add_shake(0.16)
	)
	var kill := create_tween()
	kill.tween_interval(1.55)
	kill.tween_callback(root.queue_free)


## 火油保底表现：无光照自发光的火球 + 火舌 + 火油罐。保证夜里/低特效下也能看见。
func _spawn_fire_barrel_fx(point: Vector3, radius: float) -> void:
	var root := Node3D.new()
	root.name = "FireBarrelFX"
	root.position = point
	add_child(root)
	# 体素火团：用几块自发光方块向外炸开，避免出现一个光滑的“发光蛋”。
	var fire_color := Color(1.0, 0.28, 0.035)
	for k in 8:
		var chunk := MeshInstance3D.new()
		chunk.mesh = _fx_box()
		var chunk_material := _fx_material(fire_color.lightened(float(k % 3) * 0.06), 0.60, true)
		chunk.material_override = chunk_material
		var angle := TAU * float(k) / 8.0
		var spread := randf_range(0.2, radius * 0.42)
		chunk.position = Vector3(cos(angle) * spread, 0.7 + randf_range(0.0, 0.5), sin(angle) * spread)
		chunk.scale = Vector3.ONE * randf_range(0.55, 0.95)
		root.add_child(chunk)
		var chunk_tween := create_tween()
		chunk_tween.tween_property(chunk, "scale", Vector3.ONE * randf_range(1.2, 1.9), 0.18).set_ease(Tween.EASE_OUT)
		chunk_tween.parallel().tween_property(chunk, "position", chunk.position + Vector3(cos(angle) * radius * 0.35, randf_range(0.4, 1.1), sin(angle) * radius * 0.35), 0.3)
		chunk_tween.parallel().tween_property(chunk_material, "albedo_color:a", 0.0, 0.36)
		chunk_tween.tween_callback(chunk.queue_free)
	for i in 10:
		var flame := MeshInstance3D.new()
		flame.mesh = _fx_box()
		var flame_material := _fx_material(Color(1.0, 0.42, 0.06) if i % 2 == 0 else Color(1.0, 0.66, 0.18), 0.72, true)
		flame.material_override = flame_material
		var angle := TAU * float(i) / 10.0
		var spread := randf_range(0.6, radius * 0.72)
		flame.position = Vector3(cos(angle) * spread, 0.25, sin(angle) * spread)
		flame.scale = Vector3(0.32, 0.75, 0.32)
		root.add_child(flame)
		var flame_tween := create_tween()
		flame_tween.tween_property(flame, "scale", Vector3(0.58, 2.1, 0.58), 0.3)
		flame_tween.parallel().tween_property(flame, "position:y", 1.25, 0.3)
		flame_tween.parallel().tween_property(flame_material, "albedo_color:a", 0.0, 0.36)
	# 浓烟：向上飘散的深色方块，白天也能读出爆点。
	for i in 5:
		var smoke := MeshInstance3D.new()
		smoke.mesh = _fx_box()
		var smoke_material := _fx_material(Color(0.16, 0.14, 0.12), 0.42, false)
		smoke.material_override = smoke_material
		smoke.position = Vector3(randf_range(-1.2, 1.2), 0.8 + randf_range(0.0, 0.6), randf_range(-1.2, 1.2))
		smoke.scale = Vector3.ONE * randf_range(0.35, 0.6)
		root.add_child(smoke)
		var smoke_tween := create_tween()
		smoke_tween.tween_property(smoke, "position:y", 2.6, 0.7)
		smoke_tween.parallel().tween_property(smoke, "scale", Vector3.ONE * 1.4, 0.7)
		smoke_tween.parallel().tween_property(smoke_material, "albedo_color:a", 0.0, 0.7)
	var kill := create_tween()
	kill.tween_interval(0.85)
	kill.tween_callback(root.queue_free)


func spawn_bounce_hit(point: Vector3) -> void:
	_spawn_glb_vfx(VFX_BOUNCE_HIT, point, 1.0, "play", 0.24)


## 英雄武器技能专属演出；Sol 资产未到位时用现有程序化刀光/冲击保底。
func spawn_hero_skill_vfx(weapon_id: String, point: Vector3, facing: float, radius: float, path_length: float = 9.0) -> void:
	var path := ""
	match weapon_id:
		"sword":
			path = VFX_SKILL_WHIRLWIND
		"spear":
			path = VFX_SKILL_SPEAR_DASH
		"bow":
			path = VFX_SKILL_ARROW_RAIN
		"firelance":
			path = VFX_SKILL_THUNDER_CRASH
		"miaodao":
			path = VFX_SKILL_FIVE_THUNDER
	if path != "" and ResourceLoader.exists(path):
		var use_path := path
		var lod1_path := path.get_basename() + "_lod1.glb"
		if Platform.is_mobile() and Meta.quality == "low" and ResourceLoader.exists(lod1_path):
			use_path = lod1_path
		var node := _spawn_glb_vfx(use_path, point + Vector3(0, 0.06, 0), 1.0, "play", 0.8, true)
		if node != null:
			node.rotation.y = facing
			# 破阵突刺/五雷的 GLB 原点在长度中点，向前推半长再播放。
			if weapon_id == "spear" or weapon_id == "miaodao":
				node.position += Vector3(sin(facing), 0.0, cos(facing)) * (path_length * 0.5)
				node.scale.z = maxf(0.01, path_length / 9.0)
			if weapon_id == "sword":
				node.scale = Vector3.ONE * clampf(radius / 5.5, 0.8, 1.4)
			elif weapon_id == "bow" or weapon_id == "firelance":
				node.scale = Vector3.ONE * clampf(radius / 5.0, 0.8, 1.3)
			return
	match weapon_id:
		"sword":
			spawn_slash(point, facing, maxf(3.0, radius * 0.9), Color(0.95, 0.78, 0.38), 9, 360.0)
		"spear":
			spawn_spear_thrust(point, facing, 6.0)
			spawn_dash_afterimage(point, Vector3(sin(facing), 0.0, cos(facing)))
		"bow":
			for i in 7:
				var angle := TAU * float(i) / 7.0
				var p := point + Vector3(sin(angle) * radius * 0.55, 0.7, cos(angle) * radius * 0.55)
				spawn_impact(p, Color(0.95, 0.82, 0.45), 0.12)
		"firelance":
			spawn_aoe_effect(point, radius, Color(1.0, 0.45, 0.16))
			spawn_scorch_effect(point, radius)
		"miaodao":
			spawn_aoe_effect(point, radius, Color(0.62, 0.82, 0.95))


func spawn_boss_vfx(kind: String, point: Vector3, radius: float = 4.0) -> void:
	var path := VFX_BOSS_POISON if kind == "poison" else (VFX_BOSS_CANNON if kind == "cannon" else VFX_BOSS_SLAM)
	if ResourceLoader.exists(path):
		var node := _spawn_glb_vfx(path, point, clampf(radius / 4.0, 0.8, 1.35), "play", 0.7)
		if node != null:
			return
	var color := Color(0.26, 0.34, 0.18) if kind == "poison" else (Color(0.72, 0.26, 0.16) if kind == "cannon" else Color(0.48, 0.44, 0.38))
	spawn_aoe_effect(point, radius, color)


func spawn_slash(origin: Vector3, facing: float, reach: float, effect_color: Color, count: int = 5, spread_deg: float = 90.0) -> void:
	# ART-007：Sol 交正式体素刀光后优先用资产；文件不存在时才用下面的临时扁片。
	var slash_path := VFX_SLASH_SPIN if spread_deg >= 300.0 else VFX_SLASH
	if ResourceLoader.exists(slash_path):
		var slash_node := _spawn_glb_vfx(slash_path, origin, 1.0, "play", 0.4)
		if slash_node != null:
			slash_node.position = origin
			if spread_deg < 300.0:
				slash_node.rotation = Vector3(-0.34, facing, 0.0)
			else:
				slash_node.rotation.y = facing
			var slash_scale := clampf(reach / 2.2, 0.7, 2.4)
			slash_node.scale = Vector3(slash_scale, slash_scale, slash_scale)
			return
	var holder := Node3D.new()
	add_child(holder)
	holder.position = origin + Vector3(0, 0.18, 0)
	if spread_deg < 300.0:
		holder.rotation = Vector3(-0.34, facing, 0.0)
	else:
		holder.rotation.y = facing
	var arc := deg_to_rad(spread_deg)
	var outer_material := _fx_material(Color(0.94, 0.2, 0.03), 0.58, false)
	var outer := MeshInstance3D.new()
	outer.mesh = _arc_mesh(reach, arc, 0.5, 1.0)
	outer.material_override = outer_material
	holder.add_child(outer)
	var inner: MeshInstance3D = null
	if not Meta.reduced_vfx:
		var inner_material := _fx_material(Color(1.0, 0.86, 0.5), 0.95)
		inner = MeshInstance3D.new()
		inner.mesh = _arc_mesh(reach, arc, 0.72, 0.89)
		inner.material_override = inner_material
		holder.add_child(inner)
	# 临时扇形也按 reach 收敛，最终半径与命中判定一致；不使用会超出判定的放大。
	holder.scale = Vector3(0.94, 1.0, 0.94)
	var tween := create_tween()
	tween.tween_property(holder, "scale", Vector3.ONE, 0.16)
	tween.parallel().tween_property(outer_material, "albedo_color:a", 0.0, 0.26)
	if inner != null:
		tween.parallel().tween_property(inner.material_override, "albedo_color:a", 0.0, 0.2)
	tween.tween_callback(holder.queue_free)


func spawn_impact(point: Vector3, effect_color: Color, size: float = 0.15) -> void:
	if vfx_budget <= 0:
		return
	if size >= 0.11 and _quality_tier != "low" and ResourceLoader.exists(VFX_HIT_SPARK):
		var spark := _spawn_glb_vfx(VFX_HIT_SPARK, point + Vector3(0, 0.55, 0), 1.0, "play", 0.22)
		if spark != null:
			return
	vfx_budget -= 1
	# 普通箭矢命中只留很小的尘土，不再叠出遮住单位的大白光斑。
	if size < 0.22:
		var dust := MeshInstance3D.new()
		dust.mesh = _fx_box()
		var dust_material := _fx_material(effect_color.darkened(0.25), 0.35, false)
		dust.material_override = dust_material
		dust.position = point + Vector3(0, 0.25, 0)
		dust.scale = Vector3.ONE * (0.035 + size * 0.12)
		add_child(dust)
		var t := create_tween()
		t.tween_property(dust, "position:y", dust.position.y + 0.25, 0.18)
		t.parallel().tween_property(dust, "scale", Vector3.ONE * 0.01, 0.18)
		t.tween_callback(dust.queue_free)
		return
	var strength := clampf(size / 0.15, 0.7, 2.2)
	var root := Node3D.new()
	root.position = point + Vector3(0, 0.05, 0)
	add_child(root)

	var ring := MeshInstance3D.new()
	var ring_mesh := TorusMesh.new()
	ring_mesh.inner_radius = (0.32 + 0.34 * strength) * 0.9
	ring_mesh.outer_radius = 0.32 + 0.34 * strength
	ring_mesh.rings = 6
	ring_mesh.ring_segments = 24
	ring.mesh = ring_mesh
	var ring_material := _fx_material(effect_color.darkened(0.18), 0.5, false)
	ring.material_override = ring_material
	ring.position.y = 0.03
	root.add_child(ring)
	var ring_tween := create_tween()
	ring_tween.tween_property(ring, "scale", Vector3(1.85, 1.0, 1.85), 0.22)
	ring_tween.parallel().tween_property(ring_material, "albedo_color:a", 0.0, 0.22)

	var core := MeshInstance3D.new()
	core.mesh = _fx_sphere()
	core.material_override = _fx_material(effect_color.darkened(0.12), 0.32, false)
	core.position = Vector3(0, 0.82, 0)
	core.scale = Vector3.ONE * (0.035 + 0.04 * strength)
	root.add_child(core)
	var core_material: StandardMaterial3D = core.material_override
	var core_tween := create_tween()
	core_tween.tween_property(core, "scale", Vector3.ONE * 0.015, 0.14)
	core_tween.parallel().tween_property(core_material, "albedo_color:a", 0.0, 0.14)

	var spark_count := 3 if Meta.reduced_vfx else 5
	var spark_material := _fx_material(effect_color.darkened(0.08), 0.62, false)
	for i in spark_count:
		var spark := MeshInstance3D.new()
		spark.mesh = _fx_box()
		spark.material_override = spark_material
		spark.position = Vector3(0, 0.78, 0)
		var direction := Vector3(randf_range(-1.0, 1.0), randf_range(0.2, 1.0), randf_range(-1.0, 1.0)).normalized()
		spark.scale = Vector3(0.025, 0.025, randf_range(0.16, 0.34))
		root.add_child(spark)
		spark.basis = Basis.looking_at(direction, Vector3.UP)
		var flight := direction * randf_range(0.5, 1.2) * strength
		var spark_tween := create_tween()
		spark_tween.tween_property(spark, "position", spark.position + flight, 0.28).set_ease(Tween.EASE_OUT)
		spark_tween.parallel().tween_property(spark, "scale", Vector3.ONE * 0.01, 0.28)

	if size >= 0.22:
		add_shake(minf(0.09, size * 0.32))
	var kill := create_tween()
	kill.tween_interval(0.4)
	kill.tween_callback(root.queue_free)


func spawn_muzzle_flash(point: Vector3, effect_color: Color, flare: float = 1.0) -> void:
	if vfx_budget <= 0:
		return
	vfx_budget -= 1
	var flash := MeshInstance3D.new()
	flash.mesh = _fx_sphere()
	var material := _fx_material(effect_color.darkened(0.12), 0.28, false)
	flash.material_override = material
	flash.position = point
	flash.scale = Vector3.ONE * 0.035 * flare
	add_child(flash)
	var tween := create_tween()
	tween.tween_property(flash, "scale", Vector3.ONE * 0.12 * flare, 0.07)
	tween.parallel().tween_property(material, "albedo_color:a", 0.0, 0.1)
	tween.tween_callback(flash.queue_free)


func _is_firearm_source(source: Node) -> bool:
	if source is HeroUnit:
		return String((source as HeroUnit).weapon_id) == "firelance"
	if source is AllyUnit:
		return String((source as AllyUnit).unit_id) == "gunner"
	if source is TowerSlot:
		return String((source as TowerSlot).type_id) == "firelance_tower"
	return false


## ART-005：火铳枪口烟与命中碎屑；方向对齐由接入方负责。
func spawn_gun_muzzle(point: Vector3, direction: Vector3, effect_scale: float = 1.0) -> void:
	var forward := direction.normalized()
	var node := _spawn_glb_vfx(VFX_MUZZLE_SMOKE, point, effect_scale, "play", 0.42)
	if node != null:
		if forward.length() > 0.01 and absf(forward.dot(Vector3.UP)) < 0.98:
			# GLB 局部 +Z 是枪口前方；look_at 让 -Z 朝向目标，因此传反方向。
			node.look_at(node.position - forward, Vector3.UP)
	else:
		spawn_muzzle_flash(point, Color(0.72, 0.58, 0.34), 0.35 * effect_scale)
	_spawn_gun_smoke_puffs(point, forward, effect_scale)


## 复用体素方块做 3 团不同大小的枪口烟，补足 GLB 单团烟在俯视角下不够醒目的问题。
func _spawn_gun_smoke_puffs(point: Vector3, forward: Vector3, effect_scale: float) -> void:
	var root := Node3D.new()
	root.position = point
	add_child(root)
	var material := _fx_material(Color(0.74, 0.73, 0.68), 0.38, false)
	for i in 4:
		var puff := MeshInstance3D.new()
		puff.mesh = _fx_box()
		puff.material_override = material
		puff.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var side := Vector3(cos(float(i) * 1.9), 0.35 + 0.22 * float(i), sin(float(i) * 1.9))
		puff.position = forward * (0.06 + 0.16 * float(i)) + side * 0.10 * effect_scale
		puff.scale = Vector3.ONE * (0.045 + 0.012 * float(i)) * effect_scale
		root.add_child(puff)
		var t := create_tween()
		t.tween_property(puff, "position", puff.position + forward * 0.30 * effect_scale + Vector3(0, 0.16, 0), 0.38)
		t.parallel().tween_property(puff, "scale", Vector3.ONE * 0.015, 0.42)
	var fade := create_tween()
	fade.tween_property(material, "albedo_color:a", 0.0, 0.42)
	var kill := create_tween()
	kill.tween_interval(0.46)
	kill.tween_callback(root.queue_free)


func spawn_gun_hit(point: Vector3, from_direction: Vector3) -> void:
	var node := _spawn_glb_vfx(VFX_GUN_HIT, point, 1.0, "play", 0.30)
	if node == null:
		return
	var incoming := from_direction.normalized()
	if incoming.length() > 0.01 and absf(incoming.dot(Vector3.UP)) < 0.98:
		node.look_at(node.position - incoming, Vector3.UP)


## ART-005：建筑升级。基准占地 4×4 m、木架高 3.4 m；可分别缩放 X/Z 与 Y。
func spawn_upgrade_effect(point: Vector3, footprint: float = 4.0, building_height: float = 3.4) -> void:
	var node := _spawn_glb_vfx(VFX_UPGRADE, point, 1.0, "play", 1.35)
	if node == null:
		return
	node.scale = Vector3(maxf(0.1, footprint / 4.0), maxf(0.1, building_height / 3.4), maxf(0.1, footprint / 4.0))


func spawn_wall_dust(point: Vector3) -> void:
	if vfx_budget <= 0:
		return
	vfx_budget -= 1
	var root := Node3D.new()
	root.position = point
	add_child(root)
	var material := _fx_material(Color(0.68, 0.62, 0.5), 0.75, false)
	for i in (2 if Meta.reduced_vfx else 6):
		var chunk := MeshInstance3D.new()
		chunk.mesh = _fx_box()
		chunk.material_override = material
		chunk.position = Vector3(randf_range(-0.3, 0.3), randf_range(-0.2, 0.4), 0)
		chunk.scale = Vector3.ONE * randf_range(0.07, 0.17)
		root.add_child(chunk)
		var tween := create_tween()
		tween.tween_property(chunk, "position", chunk.position + Vector3(randf_range(-0.8, 0.8), randf_range(0.2, 0.8), randf_range(-0.5, 0.5)), 0.42)
		tween.parallel().tween_property(chunk, "scale", Vector3.ONE * 0.01, 0.42)
	var kill := create_tween()
	kill.tween_interval(0.5)
	kill.tween_callback(root.queue_free)


func spawn_death_burst(point: Vector3, effect_color: Color, boss: bool = false) -> void:
	if vfx_budget <= 0:
		return
	vfx_budget -= 1
	var root := Node3D.new()
	root.position = point
	add_child(root)
	var count := 18 if boss else 7
	var material := _fx_material(effect_color.darkened(0.22), 0.92, false)
	material.emission_enabled = true
	material.emission = effect_color.darkened(0.1)
	material.emission_energy_multiplier = 0.12
	for i in count:
		var cube := MeshInstance3D.new()
		cube.mesh = _fx_box()
		cube.material_override = material
		cube.position = Vector3(randf_range(-0.4, 0.4), randf_range(0.2, 1.3), randf_range(-0.4, 0.4))
		cube.scale = Vector3.ONE * randf_range(0.08, 0.2)
		cube.basis = Basis.looking_at(Vector3(randf_range(-1, 1), randf_range(0.2, 1), randf_range(-1, 1)).normalized(), Vector3.UP)
		root.add_child(cube)
		var direction := Vector3(randf_range(-1, 1), randf_range(0.15, 1), randf_range(-1, 1)).normalized()
		var tween := create_tween()
		tween.tween_property(cube, "position", cube.position + direction * randf_range(0.7, 2.2), 0.5).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(cube, "rotation", Vector3(randf_range(-4, 4), randf_range(-4, 4), randf_range(-4, 4)), 0.5)
		tween.parallel().tween_property(cube, "scale", Vector3.ONE * 0.01, 0.5)
	if boss:
		add_shake(0.24)
		spawn_aoe_effect(point, 4.0, effect_color)
	var kill := create_tween()
	kill.tween_interval(0.65 if boss else 0.52)
	kill.tween_callback(root.queue_free)


func _spawn_glb_vfx(path: String, point: Vector3, effect_scale: float, anim_name: String = "play", fallback_life: float = 0.9, critical: bool = false) -> Node3D:
	# 主动技能和战法拥有独立预算，避免普通箭矢、命中尘雾挤掉反馈。
	if not ResourceLoader.exists(path):
		return null
	if critical and critical_vfx_budget <= 0:
		return null
	if not critical and (Meta.reduced_vfx or vfx_budget <= 0):
		return null
	var packed: Resource = _effect_scene_cache.get(path)
	if packed == null:
		packed = load(path)
		_effect_scene_cache[path] = packed
	if not (packed is PackedScene):
		return null
	var node := (packed as PackedScene).instantiate() as Node3D
	if node == null:
		return null
	if critical:
		critical_vfx_budget -= 1
	else:
		vfx_budget -= 1
	add_child(node)
	node.position = point
	node.scale = Vector3.ONE * effect_scale
	VoxelModel.apply_vertex_colors(node)
	var player := node.find_child("AnimationPlayer", true, false) as AnimationPlayer
	var life := fallback_life
	if player != null and player.has_animation(anim_name):
		player.play(anim_name)
		life = maxf(0.2, player.get_animation(anim_name).length + 0.08)
	if critical:
		var clock := ActiveEffectClock.new()
		clock.name = "ActiveEffectClock"
		clock.player = player
		clock.remaining = life
		node.add_child(clock)
	else:
		var cleanup := node.create_tween()
		cleanup.tween_interval(life)
		cleanup.tween_callback(node.queue_free)
	return node


class ActiveEffectClock extends Node:
	var player: AnimationPlayer
	var remaining: float

	func _ready() -> void:
		process_priority = -1
		if player != null:
			player.speed_scale = GameClock.time_scale()

	func _process(delta: float) -> void:
		var speed := GameClock.time_scale() if GameClock.running else 0.0
		if player != null:
			player.speed_scale = speed
		remaining -= delta * speed
		if remaining <= 0.0:
			get_parent().queue_free()


func spawn_revive_effect(point: Vector3) -> void:
	_spawn_glb_vfx(VFX_REVIVE, point, 1.0, "play", 0.8)


func spawn_shield_block(point: Vector3, facing: float) -> void:
	var node := _spawn_glb_vfx(VFX_SHIELD_BLOCK, point, 1.0, "play", 0.4)
	if node != null:
		node.rotation.y = facing


func spawn_scorch_effect(point: Vector3, radius: float, critical: bool = false) -> void:
	var life := 3.0 if _quality_low else (5.0 if _quality_medium else 8.0)
	_spawn_glb_vfx(
		VFX_BLAST_SCORCH,
		point + Vector3(0, 0.025, 0),
		clampf(radius / 3.2, 0.6, 1.45),
		"",
		life,
		critical,
	)


var _telegraph_material: StandardMaterial3D = null


## 敌方攻击范围提示：近战扇形按攻击距离缩放，远程直线只拉长 +Z。
## 只给镜头附近的交战单位显示，避免 300 人时每刀都新建节点。
func spawn_enemy_telegraph(source: CombatUnit) -> void:
	if source == null or not is_instance_valid(source) or source.target == null or not is_instance_valid(source.target):
		return
	if hero_unit != null and source.global_position.distance_to(hero_unit.global_position) > 28.0:
		return
	var delta := source.target.global_position - source.global_position
	delta.y = 0.0
	if delta.length() < 0.05:
		return
	if Platform.is_mobile() and _quality_low:
		_spawn_simple_enemy_telegraph(source, delta)
		return
	var path := VFX_ENEMY_TELEGRAPH_RANGED if source.is_ranged else VFX_ENEMY_TELEGRAPH_MELEE
	var node := _spawn_glb_vfx(path, source.global_position + Vector3(0, 0.02, 0), 1.0, "play", 0.9)
	if node == null:
		return
	node.rotation.y = atan2(delta.x, delta.z)
	if source.is_ranged:
		node.scale = Vector3(1.0, 1.0, clampf(source.attack_range, 2.0, 20.0))
	else:
		var r := clampf(source.attack_range, 0.8, 4.0)
		node.scale = Vector3(r, 1.0, r)
	if _telegraph_material == null:
		_telegraph_material = _fx_material(Color(0.92, 0.26, 0.16), 0.58, false)
		_telegraph_material.vertex_color_use_as_albedo = true
	for child: Node in node.find_children("*", "MeshInstance3D", true, false):
		(child as MeshInstance3D).material_override = _telegraph_material


## 低画质敌方攻击提示：单 Mesh 扁片，不再为每次挥刀实例化 GLB。
func _spawn_simple_enemy_telegraph(source: CombatUnit, delta: Vector3) -> void:
	var dir := delta.normalized()
	if _telegraph_material == null:
		_telegraph_material = _fx_material(Color(0.92, 0.26, 0.16), 0.48, false)
	var node := MeshInstance3D.new()
	node.mesh = _fx_box()
	node.material_override = _telegraph_material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if source.is_ranged:
		var length := clampf(source.attack_range, 2.0, 20.0)
		node.scale = Vector3(0.55, 0.02, length)
		node.position = source.global_position + dir * (length * 0.5) + Vector3(0, 0.035, 0)
	else:
		var radius := clampf(source.attack_range, 0.8, 4.0)
		node.scale = Vector3(radius * 2.0, 0.02, radius * 2.0)
		node.position = source.global_position + Vector3(0, 0.035, 0)
	node.rotation.y = atan2(dir.x, dir.z)
	add_child(node)
	var tween := create_tween()
	tween.tween_interval(0.16)
	tween.tween_callback(node.queue_free)


func spawn_aoe_effect(point: Vector3, radius: float, effect_color: Color, with_explosion_glb: bool = true) -> void:
	if with_explosion_glb and radius >= 2.0 and radius <= 6.5:
		_spawn_glb_vfx(VFX_EXPLOSION, point, clampf(radius / 3.2, 0.55, 1.55), "play", 0.7)
		spawn_scorch_effect(point, radius)
	var root := Node3D.new()
	root.position = point + Vector3(0, 0.08, 0)
	add_child(root)
	var ring := MeshInstance3D.new()
	var torus := TorusMesh.new()
	torus.inner_radius = radius * 0.86
	torus.outer_radius = radius
	torus.rings = 8
	torus.ring_segments = 36
	ring.mesh = torus
	var material := _fx_material(effect_color.darkened(0.3), 0.62, false)
	ring.material_override = material
	ring.position.y = 0.06
	root.add_child(ring)
	root.scale = Vector3(0.55, 1.0, 0.55)
	var tween := create_tween()
	tween.tween_property(root, "scale", Vector3(1.18, 1.0, 1.18), 0.42).set_ease(Tween.EASE_OUT)
	tween.parallel().tween_property(material, "albedo_color:a", 0.0, 0.46)
	var dust_count := 0 if _quality_low else (4 if _quality_medium else 8)
	if not Meta.reduced_vfx:
		for i in dust_count:
			var angle := TAU * float(i) / float(maxi(1, dust_count))
			var dust := MeshInstance3D.new()
			dust.mesh = _fx_box()
			dust.material_override = _fx_material(effect_color.darkened(0.15), 0.42, false)
			dust.position = Vector3(sin(angle) * radius * 0.55, 0.15, cos(angle) * radius * 0.55)
			dust.scale = Vector3.ONE * randf_range(0.1, 0.22)
			root.add_child(dust)
			var dust_tween := create_tween()
			dust_tween.tween_property(dust, "position", Vector3(sin(angle) * radius, 0.6, cos(angle) * radius), 0.38)
			dust_tween.parallel().tween_property(dust, "scale", Vector3.ONE * 0.01, 0.38)
	if radius >= 3.5:
		add_shake(0.12)
	var kill := create_tween()
	kill.tween_interval(0.55)
	kill.tween_callback(root.queue_free)


func _update_narrative_milestones() -> void:
	var narrative: Dictionary = Content.chapter_narrative(Run.chapter_id)
	var milestones: Array = narrative.get("milestones", [])
	for index in milestones.size():
		if shown_milestones.has(index):
			continue
		var milestone: Dictionary = milestones[index]
		if battle_time >= float(milestone.get("at", 0.0)):
			shown_milestones.append(index)
			if hud != null:
				hud.show_narrative(String(milestone.get("title", "")), String(milestone.get("text", "")))
			break

func _apply_support_auras(d: float) -> void:
	for ally: CombatUnit in allies:
		if is_instance_valid(ally):
			ally.aura_damage_bonus = 0.0
	if hero_unit == null or hero_unit.dead:
		return
	if Run.support_abilities.has("banner"):
		for ally: CombatUnit in allies:
			if is_instance_valid(ally) and ally.alive and ally.global_position.distance_to(hero_unit.global_position) <= 9.0:
				ally.aura_damage_bonus = 0.12
	if Run.support_abilities.has("heal"):
		support_heal_tick -= d
		if support_heal_tick <= 0.0:
			support_heal_tick = 0.5
			for ally: CombatUnit in allies:
				if is_instance_valid(ally) and ally.alive and ally.global_position.distance_to(hero_unit.global_position) <= 9.0:
					ally.heal(1.0)
			hero_unit.heal(1.0)
	if Run.support_abilities.has("banner") or Run.support_abilities.has("heal"):
		support_ring_tick -= d
		if support_ring_tick <= 0.0:
			support_ring_tick = 2.5
			var color_value := Color(0.95, 0.78, 0.35) if Run.support_abilities.has("banner") else Color(0.45, 0.85, 0.55)
			spawn_aoe_effect(hero_unit.global_position, 9.0, color_value)

func _warning_ring(point: Vector3, radius: float) -> MeshInstance3D:
	var ring := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = 0.06
	mesh.radial_segments = 32
	ring.mesh = mesh
	var material := StandardMaterial3D.new()
	material.albedo_color = Color(0.95, 0.25, 0.18, 0.28)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.no_depth_test = true
	ring.material_override = material
	ring.position = point + Vector3(0, 0.1, 0)
	add_child(ring)
	return ring

func delayed_aoe(point: Vector3, radius: float, damage: float, delay: float, team: int, source: Node, kind: String = "") -> void:
	var warning: Node3D = _spawn_boss_telegraph(kind, point, radius) if kind != "" else null
	if warning == null:
		warning = _warning_ring(point, radius)
	pending_aoe.append({
		"point": point,
		"radius": radius,
		"damage": damage,
		"time": delay,
		"team": team,
		"source": source,
		"node": warning,
	})

func _tick_pending_aoe(d: float) -> void:
	if pending_aoe.is_empty() or d <= 0.0:
		return
	var remaining: Array = []
	for entry: Dictionary in pending_aoe:
		entry["time"] = float(entry["time"]) - d
		if float(entry["time"]) <= 0.0:
			if entry.get("node") != null and is_instance_valid(entry["node"]):
				entry["node"].queue_free()
			aoe_damage(int(entry["team"]), entry["point"], float(entry["damage"]), float(entry["radius"]), entry["source"])
		else:
			remaining.append(entry)
	pending_aoe = remaining

func clear_pending_aoe(source: Node) -> void:
	var remaining: Array = []
	for entry: Dictionary in pending_aoe:
		if entry.get("source") == source:
			if entry.get("node") != null and is_instance_valid(entry["node"]):
				entry["node"].queue_free()
		else:
			remaining.append(entry)
	pending_aoe = remaining

func damage_wall(amount: float, source: Node = null) -> void:
	if ended:
		return
	if source is EnemyUnit:
		var attacker := source as EnemyUnit
		if attacker.siege and Run.grants.has("ram_wall_reduction"):
			amount *= 1.0 - float(Run.grants.get("ram_wall_reduction", 0.4))
		elif not attacker.siege and Run.grants.has("bas_solid"):
			amount *= 1.0 - float(Run.grants.get("bas_solid", 0.16))
	amount *= 1.0 - clampf(Run.modifier("wall_damage_reduction"), 0.0, 0.8)
	# 只有城墙真的吃到伤害时才允许轻微震动；连续敲击保持低频，不叠加。
	if amount > 0.0 and defense != null and defense.hp > 0.0 and not defense.broken and _wall_shake_cd <= 0.0:
		add_shake(minf(0.03, amount * 0.0012))
		_wall_shake_cd = 0.35
	spawn_wall_dust(Vector3(randf_range(-24.0, 24.0), randf_range(1.0, 3.5), FortBuilder.WALL_Z + 1.35))
	AudioManager.play_sfx("wall_hit", -18.0)
	defense.apply_damage(amount)
	if Run.grants.has("bas_key"):
		var step := clampf(float(Run.grants.get("bas_key_step", 0.2)), 0.05, 1.0)
		while defense.hp_ratio() <= _bas_key_threshold and _bas_key_threshold > 0.0:
			_bas_key_threshold -= step
			_bas_key_shock()
	if amount >= 20.0 and hud != null:
		hud.flash_danger("城防受重击", 1.2)
	if Run.grants.has("wall_reflect") and source is EnemyUnit and is_instance_valid(source):
		var mult := 2.0 if defense.hp_ratio() <= 0.6 else 1.0
		apply_damage(null, source, amount * 0.3 * mult, true)
		var push := (source as Node3D).global_position - Vector3(0, 0, FortBuilder.WALL_Z)
		push.y = 0.0
		(source as CombatUnit).apply_knockback(push, 0.6)


func notify_hero_attack() -> void:
	hero_aggro_until = GameClock.game_seconds + 4.0


## 是否还有任何己方单位（友军或未倒地的英雄）存活。
func has_living_defenders() -> bool:
	if hero_unit != null and is_instance_valid(hero_unit) and hero_unit.alive and not hero_unit.is_dead:
		return true
	for ally: CombatUnit in allies:
		if is_instance_valid(ally) and ally.alive and not ally.is_dead:
			return true
	return false


func _handle_kill(unit: CombatUnit, source: Node = null, explosion_amount: float = 0.0) -> void:
	if unit.team == CombatUnit.Team.ENEMY:
		kills += 1
		if source == hero_unit and hero_unit != null:
			if Run.grants.has("val_harvest"):
				hero_unit.heal(float(Run.grants.get("val_harvest", 0.0)))
			if Run.grants.has("val_key"):
				_val_key_kills += 1
				if _val_key_kills >= int(Run.grants.get("val_key_kills", 15)):
					_val_key_kills = 0
					hero_unit.skill_cd = 0.0
					Run.add_temp_modifier("hero_damage", float(Run.grants.get("val_key_pct", 1.0)), float(Run.grants.get("val_key_dur", 4.5)))
					spawn_aoe_effect(hero_unit.global_position, 3.0, Color(1.0, 0.78, 0.35))
					_refresh_from_modifiers()
		if Run.grants.has("hunt_spoils") and unit is EnemyUnit:
			var slain := unit as EnemyUnit
			if slain.enemy_id == "raider" or slain.siege:
				var heal_pct := float(Run.grants.get("hunt_spoils_pct", 0.2))
				for ally: CombatUnit in allies:
					if is_instance_valid(ally) and ally.alive:
						ally.heal(ally.max_hp * heal_pct)
		if explosion_amount <= 0.0 and source is AllyUnit and (source as AllyUnit).is_ranged and Run.grants.has("blast_gunfire"):
			if randf() < float(Run.grants.get("blast_gunfire", 0.4)):
				var gunfire_radius := float(Run.grants.get("blast_gunfire_radius", 2.6))
				explosion_damage(CombatUnit.Team.ALLY, unit.global_position, float(Run.grants.get("blast_gunfire_dmg", 30.0)), gunfire_radius, self)
				spawn_aoe_effect(unit.global_position, explosion_radius(CombatUnit.Team.ALLY, gunfire_radius), Color(1.0, 0.55, 0.2))
		if Run.grants.has("blast_key") and explosion_amount > 0.0 and _blast_chain_depth == 0:
			_blast_chain_depth = 1
			var chain_amount := explosion_amount * float(Run.grants.get("blast_key_pct", 1.0))
			var chain_radius := float(Run.grants.get("blast_key_radius", 3.2))
			explosion_damage(CombatUnit.Team.ALLY, unit.global_position, chain_amount, chain_radius, source, unit, true)
			spawn_aoe_effect(unit.global_position, explosion_radius(CombatUnit.Team.ALLY, chain_radius), Color(1.0, 0.45, 0.15))
			_blast_chain_depth = 0
		if Run.grants.has("burn_spread") and unit.burn_stacks > 0:
			for other: CombatUnit in enemies.duplicate():
				if is_instance_valid(other) and other.alive and other != unit and other.global_position.distance_to(unit.global_position) <= 3.0:
					other.apply_burn(3.0, 3.0)
		enemies.erase(unit)
		if unit is EnemyUnit and not (unit is BossUnit):
			var enemy_cfg: Dictionary = Content.enemy(unit.enemy_id)
			if bool(enemy_cfg.get("special", false)):
				Economy.add_loot(enemy_cfg.get("loot", {}))
		if unit is BossUnit and unit == boss:
			on_boss_killed(unit)
		spawn_death_burst(unit.global_position, Color(0.9, 0.5, 0.4), unit is BossUnit)
	else:
		if Run.grants.has("martyr_bomb"):
			var bomb_radius := float(Run.grants.get("blast_martyr_radius", 3.2))
			var bomb_damage := float(Run.grants.get("blast_martyr_dmg", 95.0)) if Run.grants.has("blast_martyr_dmg") else 95.0
			explosion_damage(CombatUnit.Team.ALLY, unit.global_position, bomb_damage, bomb_radius, self)
			spawn_aoe_effect(unit.global_position, explosion_radius(CombatUnit.Team.ALLY, bomb_radius), Color(1.0, 0.48, 0.18))
		if Run.grants.has("martyr_frenzy"):
			Run.add_modifier("ally_damage", 0.08)
			Run.add_modifier("army_haste", 0.08)
			Run.add_modifier("hero_damage", 0.08)
			_refresh_from_modifiers()
		_ally_deaths += 1
		if Run.grants.has("frm_grief"):
			Run.add_temp_modifier("ally_damage", float(Run.grants.get("frm_grief_pct", 0.3)), float(Run.grants.get("frm_grief_dur", 7.5)))
			_refresh_from_modifiers()
		if Run.grants.has("soul_tide") and _ally_deaths % 5 == 0 and hero_unit != null:
			_soul_tide_ready = true
			if hud != null:
				hud.show_toast("英魂怒潮：下一次攻击或技能将化作烈焰斩！")
		spawn_death_burst(unit.global_position, Color(0.62, 0.78, 0.92))
		# 友军不永久移除：AllyUnit.die() 已进入倒地计时，复活后继续留在 allies 数组。


func units_on_segment(team: int, from: Vector3, to: Vector3, radius: float, exclude: Dictionary) -> Array:
	var pool: Array[CombatUnit] = enemies if team == CombatUnit.Team.ALLY else allies
	var result: Array = []
	for unit: CombatUnit in pool:
		if not is_instance_valid(unit) or not unit.alive:
			continue
		if exclude.has(unit.get_instance_id()):
			continue
		var center := unit.global_position + Vector3(0, 0.9, 0)
		var closest := Geometry3D.get_closest_point_to_segment(center, from, to)
		var distance := center.distance_to(closest)
		if distance <= radius + unit.body_radius:
			result.append({"unit": unit, "distance": from.distance_to(closest), "point": closest})
	if team == CombatUnit.Team.ENEMY and hero_unit != null and hero_unit.alive and not exclude.has(hero_unit.get_instance_id()):
		var hero_center := hero_unit.global_position + Vector3(0, 0.9, 0)
		var hero_closest := Geometry3D.get_closest_point_to_segment(hero_center, from, to)
		if hero_center.distance_to(hero_closest) <= radius + hero_unit.body_radius:
			result.append({"unit": hero_unit, "distance": from.distance_to(hero_closest), "point": hero_closest})
	result.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		if absf(a["distance"] - b["distance"]) < 0.001:
			return a["unit"].get_instance_id() < b["unit"].get_instance_id()
		return a["distance"] < b["distance"]
	)
	return result


func projectile_muzzle(source: Node) -> Vector3:
	if source is TowerSlot:
		return (source as TowerSlot).projectile_muzzle()
	if source is Node3D:
		return (source as Node3D).global_position + Vector3(0, 1.2, 0)
	return Vector3.ZERO


func _prune_projectiles() -> void:
	var active: Array[Node] = []
	for projectile: Node in projectiles:
		if is_instance_valid(projectile) and not projectile.is_queued_for_deletion():
			active.append(projectile)
	projectiles = active


func spawn_projectile_ray(
	source: Node,
	origin: Vector3,
	direction: Vector3,
	damage: float,
	speed: float,
	max_distance: float,
	radius: float,
	penetration: int,
	aoe: float,
	color: Color,
	visual_size: float = 1.0,
	falloff_value: Array = [],
	heavy: bool = false,
	on_hit_effects: Dictionary = {},
	explosive_radius: float = 0.0,
	explosive_ratio: float = 0.0,
	model_override: String = "",
	bounce_count: int = -1
) -> Projectile:
	if projectiles.size() >= projectile_limit:
		_prune_projectiles()
		if projectiles.size() >= projectile_limit:
			return null
	var firearm := _is_firearm_source(source)
	if firearm:
		# 复用 ART-005 的枪口烟，放大并前移到枪管口外，避免被角色身体挡住。
		var muzzle_dir := direction.normalized()
		var muzzle_point := origin + muzzle_dir * (1.7 if source is TowerSlot else 0.9)
		spawn_gun_muzzle(muzzle_point, muzzle_dir, 1.55 if source is TowerSlot else 1.35)
		spawn_muzzle_flash(muzzle_point, Color(0.95, 0.66, 0.30), 0.9)
	elif source is TowerSlot and String((source as TowerSlot).type_id) == "cannon_tower":
		spawn_muzzle_flash(origin, color, 0.55)
	var node := Projectile.new()
	node.setup_ray(self, source, source_team(source), origin, direction, damage, speed, max_distance, radius, penetration, aoe, color, visual_size, falloff_value, heavy, on_hit_effects, explosive_radius, explosive_ratio, model_override)
	var allied_shot := source_team(source) == CombatUnit.Team.ALLY
	node.bounces_left = bounce_count if bounce_count >= 0 else (1 if allied_shot and Run.grants.has("bounce_shot") and aoe <= 0.0 else 0)
	projectiles_root.add_child(node)
	projectiles.append(node)
	return node


func lead_point(target: CombatUnit, origin: Vector3, speed: float) -> Vector3:
	var center := target.global_position + Vector3(0, 0.9, 0)
	var distance := origin.distance_to(center)
	var travel := distance / maxf(speed, 1.0)
	return center + target.velocity * travel


func spawn_projectile(source: Node, target: CombatUnit, damage: float, aoe: float, speed: float, color: Color) -> Projectile:
	if not is_instance_valid(target):
		return null
	var origin := projectile_muzzle(source)
	var max_distance := 44.0
	var radius := 0.36
	if source is CombatUnit:
		max_distance = (source as CombatUnit).attack_range + 3.0
		radius = (source as CombatUnit).projectile_radius
	var aim := lead_point(target, origin, speed) - origin
	return spawn_projectile_ray(
		source, origin, aim, damage, speed, max_distance, radius, 1, aoe, color
	)


func spawn_projectile_at(source: Node, point: Vector3, damage: float, aoe: float, speed: float, color: Color) -> Projectile:
	var origin := projectile_muzzle(source)
	var to_point := point - origin
	return spawn_projectile_ray(
		source, origin, to_point, damage, speed, maxf(to_point.length() + 2.0, 5.0), 0.32, 1, aoe, color
	)


func source_team(source: Node) -> int:
	if source is CombatUnit:
		return (source as CombatUnit).team
	return CombatUnit.Team.ALLY


# ---------------------------------------------------------------- 生成敌人

func recycle_enemy(unit: Node) -> void:
	var enemy := unit as EnemyUnit
	if enemy == null or not is_instance_valid(enemy):
		return
	enemies.erase(enemy)
	enemy.visible = false
	enemy.process_mode = Node.PROCESS_MODE_DISABLED
	enemy.collision_layer = 0
	enemy.collision_mask = 0
	enemy.global_position = Vector3(0, -100, 0)
	var bucket: Array = _enemy_pool.get(enemy.enemy_id, [])
	if bucket.size() >= 12:
		enemy.queue_free()
		return
	bucket.append(enemy)
	_enemy_pool[enemy.enemy_id] = bucket


func spawn_enemy_at(type_id: String, world_pos: Vector3, progress: float = 0.3, event_slots: int = 0) -> void:
	if ended:
		return
	world_pos = arena_clamp_point(world_pos)
	var normal_count := 0
	for existing: CombatUnit in enemies:
		if is_instance_valid(existing) and existing.alive and not (existing is BossUnit):
			normal_count += 1
	if normal_count >= enemy_alive_cap + event_slots:
		return
	var cfg: Dictionary = Content.enemy(type_id)
	if cfg.is_empty():
		return
	var scale := float(chapter.get("enemy_scale", 1.0))
	if Run.is_endless():
		scale *= _endless_pressure_scale()
	var hp_scale := scale * (1.0 + 0.5 * progress) * _enemy_hp_mult
	var stats := {
		"name": String(cfg.get("name", type_id)),
		"hp": float(cfg.get("hp", 14.0)) * hp_scale,
		"damage": float(cfg.get("damage", 5.0)) * scale * (1.0 + 0.22 * progress),
		"range": float(cfg.get("range", 1.8)),
		"interval": float(cfg.get("interval", 0.9)),
		"speed": float(cfg.get("speed", 2.2)),
		"ranged": bool(cfg.get("ranged", false)),
		"color": String(cfg.get("color", "#8a4a4a")),
		"scale": float(cfg.get("scale", 1.0)),
		"model_path": String(cfg.get("model_path", "")),
	}
	var ai_interval := 0.05 if Platform.is_mobile() else 0.0
	var enemy: EnemyUnit = null
	var bucket: Array = _enemy_pool.get(type_id, [])
	while not bucket.is_empty():
		var candidate: Variant = bucket.pop_back()
		if candidate is EnemyUnit and is_instance_valid(candidate):
			enemy = candidate
			break
	_enemy_pool[type_id] = bucket
	if enemy == null:
		enemy = EnemyUnit.new()
		enemy.battlefield = self
		enemy.prefer_low_model = Platform.is_mobile() and _quality_low
		enemy.configure(stats, CombatUnit.Team.ENEMY)
		# 精英（劫掠者）模型本身比普通倭兵高约 9.5%，接近 10%；不再叠加随机体型抖动。
		if enemy.visual != null:
			enemy.base_visual_scale = enemy.visual.scale
	else:
		enemy.reset_for_spawn(stats, world_pos, ai_interval)
	enemy.pool_recycle = true
	enemy.ai_tick_interval = ai_interval
	enemy.enemy_id = type_id
	enemy.siege = bool(cfg.get("siege", false))
	enemy.special = bool(cfg.get("special", false))
	enemy.loot = cfg.get("loot", {})
	# 所有普通敌军以城门为唯一目标；只有被英雄/友军贴脸或攻击后才短暂反击。
	enemy.wall_runner = true
	enemy.wall_point = fort.wall_attack_point(0.0)
	enemy.speed_mult = rng.randf_range(0.94, 1.06)
	enemy.combat_offset = Vector3(rng.randf_range(-2.0, 2.0), 0, rng.randf_range(-2.0, 2.0))
	if enemy.get_parent() == null:
		enemies_root.add_child(enemy)
	enemy.global_position = world_pos
	enemies.append(enemy)
	enemies_spawned += 1


func _boss_hp_factor() -> float:
	return 1.0 - clampf(Run.modifier("boss_max_hp_reduction"), 0.0, 0.6)


func spawn_boss(cfg: Dictionary) -> void:
	boss_fought = true
	var scale := float(chapter.get("enemy_scale", 1.0))
	var hp_scale := scale
	var damage_scale := scale
	var poise_scale := 1.0
	var skill_damage_scale := 1.0
	if Run.is_endless():
		var params := endless_params()
		var pressure := _endless_pressure_scale()
		hp_scale *= pressure * (1.0 + endless_bosses * float(params.get("boss_hp_per_round", 0.22)))
		damage_scale *= pressure * (1.0 + endless_bosses * float(params.get("boss_damage_per_round", 0.12)))
		poise_scale += endless_bosses * float(params.get("boss_poise_per_round", 0.10))
		skill_damage_scale = damage_scale
	var model_path := String(cfg.get("model_path", ""))
	if model_path != "" and not ResourceLoader.exists(model_path):
		model_path = String(cfg.get("fallback_model_path", model_path))
	var stats := {
		"name": String(cfg.get("name", "主将")),
		"hp": float(cfg.get("hp", 2000.0)) * hp_scale * _enemy_hp_mult * _boss_hp_factor(),
		"damage": float(cfg.get("damage", 30.0)) * damage_scale,
		"range": float(cfg.get("range", 3.0)),
		"interval": float(cfg.get("interval", 1.1)),
		"speed": float(cfg.get("speed", 3.2)),
		"color": String(cfg.get("color", "#7d1f1f")),
		"scale": 1.0,
		"radius": 0.9,
		"ranged": bool(cfg.get("ranged", false)),
		"projectile_speed": float(cfg.get("projectile_speed", 26.0)),
		"model_path": model_path,
	}
	boss = BossUnit.new()
	boss.battlefield = self
	boss.configure_boss(cfg, CombatUnit.Team.ENEMY, stats)
	boss.poise_max *= poise_scale
	boss.poise = boss.poise_max
	boss.skill_damage_scale = skill_damage_scale
	boss_name = boss.display_name
	# 用户要求：Boss 身高只到普通小兵的 1.5 倍；按模型实际高度归一，不再固定 300%。
	var boss_scale := BOSS_TARGET_HEIGHT / maxf(0.1, boss.visual_height())
	boss.scale_body(clampf(boss_scale, 0.35, 1.2))
	boss.set_collision_size(0.55, 2.4)
	boss.wall_point = fort.wall_attack_point(0.0)
	enemies_root.add_child(boss)
	boss.global_position = Vector3(0, 0, 34)
	enemies.append(boss)
	AudioManager.play_sfx("boss_enter", -8.0)
	AudioManager.play_music("boss")
	if Run.grants.has("hunt_rally"):
		var pct := float(Run.grants.get("hunt_rally_pct", 0.4))
		var dur := float(Run.grants.get("hunt_rally_dur", 12.0))
		Run.add_temp_modifier("hero_damage", pct, dur)
		Run.add_temp_modifier("ally_damage", pct, dur)
		Run.add_temp_modifier("tower_damage", pct, dur)
		_refresh_from_modifiers()
		if hud != null:
			hud.show_toast("迎敌：全军伤害提升 %d%%！" % int(pct * 100.0))
	if hud != null:
		var arrival := "第%d轮敌将" % (endless_bosses + 1) if Run.is_endless() else "敌将登场"
		hud.show_toast(arrival + " · " + boss_name)
		hud.flash_danger(arrival, 2.5)


# ---------------------------------------------------------------- 升级

func _taken_card_ids() -> Array[String]:
	var ids: Array[String] = []
	for entry: Variant in Run.taken_upgrades:
		if entry is Dictionary:
			ids.append(String(entry.get("id", "")))
	return ids


func _card_available(card: Dictionary) -> bool:
	var taken := _taken_card_ids()
	var card_id := String(card.get("id", ""))
	if taken.has(card_id):
		return false
	var tag_counts := Run.card_tag_counts()
	for tag: Variant in card.get("requires_tags", {}).keys():
		if int(tag_counts.get(String(tag), 0)) < int(card["requires_tags"][tag]):
			return false
	if card.has("requires_weapon") and String(card["requires_weapon"]) != Run.hero_weapon:
		return false
	if bool(card.get("requires_melee", false)):
		var weapon_type := String(Content.weapon(Run.hero_weapon).get("type", "melee"))
		if weapon_type != "melee":
			return false
	if Run.grants.has("tower_sacrifice") and (card.has("requires_tower") or bool(card.get("requires_tower_fire", false))):
		return false
	if card.has("requires_tower"):
		var needed := String(card["requires_tower"])
		var found := false
		for slot: TowerSlot in towers:
			if slot.type_id == needed and not slot.is_constructing():
				found = true
				break
		if not found:
			return false
	if card.has("requires_card") and not taken.has(String(card["requires_card"])):
		return false
	for conflict: Variant in card.get("conflicts_with", []):
		if taken.has(String(conflict)):
			return false
	if card.has("exclusive_group"):
		var group := String(card["exclusive_group"])
		var required := String(card.get("requires_card", ""))
		for taken_id: String in taken:
			var previous := Content.upgrade(taken_id)
			if String(previous.get("exclusive_group", "")) == group and taken_id != required:
				return false
	var support_id := String(card.get("support", ""))
	if support_id != "" and Run.support_abilities.has(support_id):
		return false
	return true


## 第 1 章短时体验：开场 3 连抽、半程 2 连抽；2/3 章不受影响。
func _maybe_start_opening_cards() -> void:
	if _opening_cards_started or ended:
		return
	var count := int(chapter.get("opening_card_batch", 0))
	if count <= 0:
		return
	_opening_cards_started = true
	_offer_upgrade_batch(count)


func _maybe_start_mid_cards() -> void:
	if _mid_cards_started or ended or upgrade_open:
		return
	var count := int(chapter.get("mid_card_batch", 0))
	if count <= 0:
		return
	var at := battle_duration * 0.5
	if battle_time < at:
		return
	_mid_cards_started = true
	_offer_upgrade_batch(count)


func _offer_upgrade_batch(count: int) -> void:
	if count <= 0 or ended:
		return
	if _smoke or Meta.qa_mode:
		for i in count:
			if ended:
				return
			_offer_upgrade()
		return
	_queued_upgrade_picks += count
	if not upgrade_open:
		_offer_upgrade()
		if not upgrade_open:
			_queued_upgrade_picks = 0


func _cards_with_tags(pool: Array, tags: Array) -> Array:
	var result: Array = []
	for entry: Variant in pool:
		if not (entry is Dictionary):
			continue
		for tag: Variant in entry.get("tags", []):
			if tags.has(String(tag)):
				result.append(entry)
				break
	return result


func _rarity_weight(card: Dictionary) -> float:
	match String(card.get("rarity", "common")):
		"epic":
			return 8.0
		"rare":
			return 32.0
		_:
			return 60.0


func _weighted_pick(pool: Array, rng: RandomNumberGenerator) -> Dictionary:
	if pool.is_empty():
		return {}
	var total := 0.0
	for entry: Variant in pool:
		if entry is Dictionary:
			total += _rarity_weight(entry)
	if total <= 0.0:
		return pool[0] as Dictionary
	var roll := rng.randf() * total
	for entry: Variant in pool:
		if not (entry is Dictionary):
			continue
		roll -= _rarity_weight(entry)
		if roll <= 0.0:
			return entry as Dictionary
	return pool[pool.size() - 1] as Dictionary


func _available_combat_upgrades() -> Array:
	var cards: Array = []
	for card: Dictionary in Content.upgrades_for_phase("combat"):
		if _card_available(card):
			cards.append(card)
	return cards


func _offer_upgrade(reroll: bool = false) -> void:
	if ended or upgrade_open:
		return
	var pool := _available_combat_upgrades()
	if pool.is_empty():
		return
	_dismiss_controls_hint()
	# 连抽 3 张时击杀数不变；必须把每次 offer 的序号混入种子，否则同一批会重复同一组三选一。
	var rng := Run.rng_tag("upgrade_%d_%d_%d" % [kills, reroll_count, _upgrade_offer_index])
	_upgrade_offer_index += 1
	var picks: Array = []
	var remaining := pool.duplicate()
	if reroll:
		remaining = pool.filter(func(card: Dictionary) -> bool: return not _offered_upgrade_ids.has(String(card["id"])))
	var specialization: Array = []
	for entry: Variant in remaining:
		if entry is Dictionary and (entry.has("requires_weapon") or entry.has("requires_tower")):
			specialization.append(entry)
	if not specialization.is_empty() and rng.randf() < 0.8:
		var spec_index := rng.randi_range(0, specialization.size() - 1)
		picks.append(specialization[spec_index])
		remaining.erase(specialization[spec_index])
	var tag_counts := Run.card_tag_counts()
	var owned_tags: Array = []
	for tag: Variant in tag_counts.keys():
		if int(tag_counts[tag]) > 0:
			owned_tags.append(String(tag))
	owned_tags.sort_custom(func(a: String, b: String) -> bool: return int(tag_counts.get(a, 0)) > int(tag_counts.get(b, 0)))
	# 槽 1 主线：优先已持有的前两个流派。
	if picks.size() < 1 and not owned_tags.is_empty() and rng.randf() < 0.7:
		var focused := _cards_with_tags(remaining, owned_tags.slice(0, 2))
		if not focused.is_empty():
			var slot1_card := _weighted_pick(focused, rng)
			picks.append(slot1_card)
			remaining.erase(slot1_card)
	# 槽 2 自由：按稀有度随机。
	if picks.size() < 2 and not remaining.is_empty():
		var slot2_card := _weighted_pick(remaining, rng)
		picks.append(slot2_card)
		remaining.erase(slot2_card)
	# 槽 3 新方向：优先尚未持有的流派。
	if picks.size() < 3 and not remaining.is_empty():
		var fresh: Array = []
		var fresh_seen: Dictionary = {}
		for entry: Variant in remaining:
			if entry is Dictionary:
				var entry_id := String(entry.get("id", ""))
				if fresh_seen.has(entry_id):
					continue
				for tag: Variant in entry.get("tags", []):
					if int(tag_counts.get(String(tag), 0)) == 0:
						fresh.append(entry)
						fresh_seen[entry_id] = true
						break
		var slot3_card := _weighted_pick(fresh, rng) if not fresh.is_empty() else _weighted_pick(remaining, rng)
		picks.append(slot3_card)
		remaining.erase(slot3_card)
	while picks.size() < 3 and not remaining.is_empty():
		var extra_card := _weighted_pick(remaining, rng)
		picks.append(extra_card)
		remaining.erase(extra_card)
	if reroll and picks.size() < 3:
		remaining = pool.filter(func(card: Dictionary) -> bool: return _offered_upgrade_ids.has(String(card["id"])))
		while picks.size() < 3 and not remaining.is_empty():
			var previous_card := _weighted_pick(remaining, rng)
			picks.append(previous_card)
			remaining.erase(previous_card)
	upgrade_open = true
	if _smoke:
		apply_upgrade(picks[0])
		hud.show_toast("冒烟模式自动选择：" + String(picks[0].get("name", "")))
		upgrade_open = false
		return
	GameClock.set_modal_pause(true)
	_offered_upgrade_ids.clear()
	for card: Dictionary in picks:
		_offered_upgrade_ids.append(String(card["id"]))
	var reroll_cost: Dictionary = Content.balance_value("battle.reroll_cost", {"gold": 40})
	var can_change := pool.size() > picks.size()
	var reroll_label := "换一批（" + UIKit.cost_text(reroll_cost) + "）" if can_change else "暂无其他可用战法"
	hud.show_upgrade(picks, _on_upgrade_picked, _reroll_upgrade, reroll_label, can_change and Economy.can_afford(reroll_cost))


func _reroll_upgrade() -> void:
	if not upgrade_open:
		return
	if not _available_combat_upgrades().any(func(card: Dictionary) -> bool: return not _offered_upgrade_ids.has(String(card["id"]))):
		return
	var cost: Dictionary = Content.balance_value("battle.reroll_cost", {"gold": 40})
	if not Economy.try_spend(cost):
		if hud != null:
			hud.show_toast("换一批失败：黄金不足")
		return
	reroll_count += 1
	hud.hide_upgrade()
	upgrade_open = false
	_offer_upgrade(true)


func _dismiss_controls_hint() -> void:
	if hud != null and is_instance_valid(hud) and hud.has_hint_open():
		hud.close_hint_panel()
	Meta.set_flag("tutorial_controls", true)


func _show_controls_hint() -> void:
	if not _controls_hint_pending or hud == null:
		return
	_controls_hint_pending = false
	var hint_text := ""
	if Platform.is_handheld():
		hint_text = "左摇杆移动 ｜ A 攻击 ｜ X 技能 ｜ Y 火油 ｜ LB 格挡 ｜ RB 闪避 ｜ RT 疾跑 ｜ Back 战略 ｜ Start 战况
"
	elif Platform.is_mobile():
		hint_text = "左摇杆移动 ｜ 右下按钮：攻击 / 技能 / 闪避 / 火油 / 格挡 / 疾跑
"
	else:
		hint_text = "WASD 移动 ｜ 鼠标瞄准 ｜ 左键攻击 ｜ Shift 短按闪避 / 长按疾跑 ｜ E 技能 ｜ Tab 切换战略模式
"
	hint_text += "守住下方城门，直到城防归零。" if Run.is_endless() else "守住下方城门：击败敌将，或坚持到决战计时结束。"
	hud.show_hint_panel(
		hint_text,
		"知道了",
		func() -> void: Meta.set_flag("tutorial_controls", true)
	)
	# 8 秒后自动收起，避免玩家不理它时和半程选卡叠在一起。
	get_tree().create_timer(8.0).timeout.connect(_dismiss_controls_hint)


func _on_upgrade_picked(card: Dictionary) -> void:
	apply_upgrade(card)
	hud.show_toast("已获得：" + String(card.get("name", "")) + " · " + String(card.get("desc", "")))
	AudioManager.play_sfx("upgrade", -9.0)
	hud.hide_upgrade()
	upgrade_open = false
	# 队列数包含“当前这张”；先把当前消费掉，再决定是否弹下一张，避免 3 连抽变成 4 张。
	if _queued_upgrade_picks > 0 and not ended:
		_queued_upgrade_picks -= 1
	if _queued_upgrade_picks > 0 and not ended:
		_offer_upgrade()
		if upgrade_open:
			return
		# 卡池已抽空：清空队列并恢复时钟，不能把玩家卡在暂停。
		_queued_upgrade_picks = 0
	input_lock_until_ms = Time.get_ticks_msec() + 300
	GameClock.set_modal_pause(false)
	if _controls_hint_pending:
		_show_controls_hint()
	if _boss_killed_end and not ended:
		_queue_resolution.call_deferred()


func apply_upgrade(card: Dictionary) -> void:
	var boss_hp_factor := _boss_hp_factor()
	var effects: Dictionary = card.get("effects", {})
	for key: String in effects.keys():
		Run.add_modifier(key, float(effects[key]))
	upgrades_taken += 1
	var support_id := String(card.get("support", ""))
	if support_id != "" and not Run.support_abilities.has(support_id):
		Run.support_abilities.append(support_id)
	var grants: Dictionary = card.get("grants", {})
	for key: String in grants.keys():
		Run.grant(key, grants[key])
	if grants.has("reinforce"):
		spawn_reinforcements(int(grants["reinforce"]))
	if Run.grants.has("frm_key") or Run.grants.has("frm_rise"):
		for ally: CombatUnit in allies:
			if ally is AllyUnit:
				(ally as AllyUnit).accelerate_revive()
	var special: Dictionary = card.get("special", {})
	if special.has("hero_bow_tier"):
		Run.hero_bow_tier = int(special["hero_bow_tier"])
	if special.has("tower_bow_tier"):
		Run.tower_bow_tier = int(special["tower_bow_tier"])
	Run.taken_upgrades.append({
		"phase": "combat",
		"id": String(card.get("id", "")),
		"name": String(card.get("name", "")),
		"desc": String(card.get("desc", "")),
	})
	Run.refresh_bonds()
	if is_instance_valid(boss) and boss.alive:
		var hp_scale := _boss_hp_factor() / boss_hp_factor
		boss.max_hp *= hp_scale
		boss.hp *= hp_scale
	_check_evolutions()
	_refresh_from_modifiers()
	if hero_unit != null:
		spawn_aoe_effect(hero_unit.global_position, 2.4, Color(0.95, 0.78, 0.35))
		add_shake(0.08)


func _check_evolutions() -> void:
	var taken := _taken_card_ids()
	for entry: Variant in Content.list_of("evolutions"):
		if not (entry is Dictionary):
			continue
		var evolution: Dictionary = entry
		var evolution_id := String(evolution.get("id", ""))
		if Run.grants.has(evolution_id):
			continue
		var complete := true
		for requirement: Variant in evolution.get("requires", []):
			if not taken.has(String(requirement)):
				complete = false
				break
		if not complete:
			continue
		Run.grant(evolution_id, true)
		Run.taken_upgrades.append({
			"phase": "evolution",
			"id": evolution_id,
			"name": String(evolution.get("name", evolution_id)),
			"desc": String(evolution.get("desc", "")),
		})
		if hud != null:
			hud.show_toast("共鸣：" + String(evolution.get("name", "")))
		if hero_unit != null:
			spawn_aoe_effect(hero_unit.global_position, 3.0, Color(0.45, 0.8, 1.0))


func _refresh_from_modifiers() -> void:
	if hero_unit != null:
		hero_unit.refresh_modifiers()
	for ally: CombatUnit in allies:
		if not is_instance_valid(ally):
			continue
		var hp_ratio_value := ally.hp_ratio()
		ally.attack_damage = ally.base_damage * (1.0 + Run.modifier("ally_damage") + (_ally_ranged_damage_bonus() if ally.is_ranged else 0.0))
		ally.max_hp = ally.base_hp * (1.0 + Run.modifier("ally_hp"))
		if ally.alive:
			ally.hp = maxf(1.0, ally.max_hp * hp_ratio_value)
		ally.attack_speed_mult = _ally_attack_speed()
	if hero_unit != null:
		hero_unit.damage_reduction = float(Run.grants.get("hero_armor", 0.0))
	if defense != null:
		defense.repair_ratio_bonus = Run.modifier("repair_ratio")
		defense.repair_discount = Run.modifier("repair_discount")
		var new_max := wall_max_hp_value()
		if not is_equal_approx(new_max, defense.max_hp):
			# 上限提升要兑现成当前耐久：补足新增差额，而不是只按比例缩放。
			var delta := new_max - defense.max_hp
			if delta > 0.0 and not defense.broken:
				defense.hp = minf(new_max, defense.hp + delta)
			else:
				defense.hp = clampf(defense.hp, 0.0, new_max)
			defense.max_hp = new_max
			defense.hp_changed.emit(defense.hp, defense.max_hp)


# ---------------------------------------------------------------- 城防与英雄事件

func _on_wall_hp_changed(_hp: float, _max_hp: float) -> void:
	if fort != null:
		fort.set_damage_ratio(defense.hp_ratio())
	for slot: TowerSlot in towers:
		if is_instance_valid(slot):
			slot.on_wall_hit()


func _on_wall_broken() -> void:
	if _wall_broken_end:
		return
	_wall_broken_end = true
	_queue_resolution()


## 每章开场过场：ch01 是营寨战前，ch02/ch03 是围城开场；只播一次。
func _play_opening_cutscene() -> void:
	if _opening_cutscene_played or _smoke or Meta.qa_mode or hud == null or ended:
		return
	var cutscene: Array = Content.chapter_narrative(Run.chapter_id).get("cutscene", [])
	if cutscene.is_empty():
		_maybe_start_opening_cards()
		return
	_opening_cutscene_played = true
	var cutscene_track := "cutscene_" + Run.chapter_id
	if AudioManager.MUSIC_PATHS.has(cutscene_track):
		AudioManager.play_music(cutscene_track)
	GameClock.set_modal_pause(true)
	hud.show_cutscene(cutscene, func() -> void:
		if ended:
			return
		if hero_unit != null and is_instance_valid(hero_unit):
			hero_unit.reset_default_facing()
		AudioManager.play_battle_music(Run.chapter_id)
		GameClock.set_modal_pause(false)
		_maybe_start_opening_cards()
	)


func _play_scripted_cutscene() -> void:
	_opening_cutscene_played = true
	if _smoke or Meta.qa_mode or hud == null:
		_queue_resolution()
		return
	var cutscene: Array = Content.chapter_narrative(Run.chapter_id).get("cutscene", [])
	if cutscene.is_empty():
		_queue_resolution()
		return
	GameClock.set_modal_pause(true)
	hud.show_cutscene(cutscene, func() -> void:
		if ended:
			return
		if hero_unit != null and is_instance_valid(hero_unit):
			hero_unit.reset_default_facing()
		GameClock.set_modal_pause(false)
		_queue_resolution()
	)


func _end_decision() -> String:
	if _end_resolved or ended:
		return ""
	if _scripted_defeat_end:
		return "scripted"
	if _wall_broken_end:
		return "wall"
	if _boss_killed_end:
		return "boss"
	if _timeout_end:
		return "timeout"
	return ""


func _queue_resolution() -> void:
	if _resolution_queued:
		return
	_resolution_queued = true
	_resolve_frame.call_deferred()


func _resolve_frame() -> void:
	_resolution_queued = false
	if ended:
		return
	if _end_decision() != "":
		_resolve_end()


func _resolve_end() -> void:
	var decision := _end_decision()
	if decision == "":
		return
	_end_resolved = true
	match decision:
		"scripted":
			end_battle(false, String(chapter.get("scripted_defeat_reason", "主将力战殉国")))
		"wall":
			end_battle(false, "城防耐久归零")
		"boss":
			end_battle(true, "斩将：击破敌将「%s」" % boss_name)
		_:
			if bool(chapter.get("boss_kill_no_end", false)):
				end_battle(true, "坚守：护送族人顺利撤离")
			else:
				end_battle(true, "坚守：守住城防直至敌军退潮")


func try_repair_wall() -> bool:
	if ended or upgrade_open or GameClock.is_modal_paused():
		return false
	return defense.repair()


func abandon_battle() -> void:
	if ended:
		return
	ended = true
	_end_resolved = true
	GameClock.set_modal_pause(false)
	GameClock.stop()
	Flow.to_chapter_select()


func can_accept_combat_input() -> bool:
	if ended or upgrade_open or GameClock.is_modal_paused():
		return false
	if Time.get_ticks_msec() < input_lock_until_ms:
		return false
	# 触控战斗按钮走自身指针捕获，不受触屏模拟鼠标的 GUI 悬停影响。
	if mobile_controls != null:
		return hud == null or (not hud.is_info_open() and not hud._cutscene_skip.is_valid())
	var viewport := get_viewport()
	if viewport == null:
		return true
	return viewport.gui_get_hovered_control() == null


func _on_hero_hp_changed(_hp: float, _max_hp: float) -> void:
	pass


func _on_hero_died() -> void:
	hero_deaths += 1
	add_shake(0.3)
	if hud != null:
		hud.show_toast("主将重伤退场：可耗费粮金急召归阵，或静待伤愈")


func fast_revive_cost() -> Dictionary:
	return Content.balance_value("battle.hero_revive_fast_cost", {"food": 45, "gold": 20})


func fast_revive() -> bool:
	if ended or upgrade_open or GameClock.is_modal_paused():
		return false
	if not hero_unit.dead:
		return false
	if not Economy.try_spend(fast_revive_cost()):
		return false
	hero_unit.revive_full()
	return true


func request_tower_conversion(index: int, type_id: String) -> bool:
	if ended or upgrade_open or GameClock.is_modal_paused():
		return false
	if index < 0 or index >= towers.size():
		return false
	return towers[index].request_conversion(type_id)


func on_construction_started() -> void:
	if hud != null:
		hud.show_toast("炮塔改建动工：施工期间暂且停火，城防承压加重")


func on_construction_finished() -> void:
	if hud != null:
		hud.show_toast("改造完成")


func _setup_endless_bosses() -> void:
	endless_boss_timer = float(endless_params().get("boss_first", 60.0))
	endless_bosses = 0
	_endless_boss_roster = Content.list_of("bosses").duplicate()
	var order_rng := Run.rng_tag("endless_boss_rotation")
	for index in range(_endless_boss_roster.size() - 1, 0, -1):
		var pick := order_rng.randi_range(0, index)
		var entry: Variant = _endless_boss_roster[index]
		_endless_boss_roster[index] = _endless_boss_roster[pick]
		_endless_boss_roster[pick] = entry


func _tick_endless_boss(d: float) -> void:
	if d <= 0.0 or ended or defense.broken or _endless_boss_roster.is_empty():
		return
	if is_instance_valid(boss) and boss.alive:
		return
	endless_boss_timer = maxf(0.0, endless_boss_timer - d)
	if endless_boss_timer > 0.0:
		return
	spawn_boss(_endless_boss_roster[endless_bosses % _endless_boss_roster.size()])


func on_boss_killed(unit: Node) -> void:
	if ended or _boss_killed_end:
		return
	if Run.is_endless() and unit != boss:
		return
	clear_pending_aoe(unit)
	clear_charge_warning()
	boss = null
	print("[战斗] 主将击杀，剩余敌人=%d" % enemies.size())
	if Run.is_endless():
		endless_bosses += 1
		var params := endless_params()
		endless_boss_timer = maxf(float(params.get("boss_min_interval", 18.0)),
			float(params.get("boss_interval", 45.0)) - (endless_bosses - 1) * float(params.get("boss_interval_step", 4.0)))
		if hud != null:
			hud.show_toast("已击退第%d轮敌将，下一轮 %d 秒后来袭" % [endless_bosses, ceili(endless_boss_timer)])
		AudioManager.play_battle_music("endless")
		return
	# 第 1 章是撤离关：击退柳龙光只减轻压力，不提前结束。
	if bool(chapter.get("boss_kill_no_end", false)):
		if hud != null:
			hud.show_toast("击退柳龙光！继续护送最后一批族人撤离！")
		AudioManager.play_sfx("boss_enter", -10.0)
		AudioManager.play_battle_music(Run.chapter_id)
		return
	_boss_killed_end = true
	if _smoke or Meta.qa_mode:
		_offer_upgrade()
		if not upgrade_open:
			_queue_resolution()
		return
	_offer_upgrade()
	if not upgrade_open:
		_queue_resolution()


## 每关结束给下一关的补给；不是随时间增长。失败也给，但少于胜利。
func _battle_supply(victory: bool) -> Dictionary:
	var ratio := clampf(float(kills) / maxf(1.0, float(kill_reference)), 0.0, 1.0)
	var mult := 1.35 if victory else 0.8
	return {
		"food": int(round((70.0 + 110.0 * ratio) * mult)),
		"materials": int(round((50.0 + 90.0 * ratio) * mult)),
		"gold": int(round((24.0 + 46.0 * ratio) * mult)),
	}


func end_battle(victory: bool, reason: String) -> void:
	if ended:
		return
	ended = true
	_end_resolved = true
	GameClock.set_modal_pause(false)
	GameClock.stop()
	var is_escort := String(Run.chapter_id) == "ch01" and not Run.is_endless()
	var survival_ratio := clampf(battle_time / maxf(1.0, battle_duration), 0.0, 1.0)
	var score := 0.0
	var score_mode := "standard"
	var score_weights := {
		"kill": float(Content.balance.get("score", {}).get("kill_weight", 0.7)),
		"wall": float(Content.balance.get("score", {}).get("wall_weight", 0.3)),
	}
	if is_escort:
		score = ScoringService.escort_score(kills, kill_reference, defense.hp, defense.max_hp, survival_ratio)
		score_mode = "escort"
		score_weights = {
			"survive": float(Content.balance.get("score", {}).get("escort_survive_weight", 0.35)),
			"wall": float(Content.balance.get("score", {}).get("escort_wall_weight", 0.45)),
			"kill": float(Content.balance.get("score", {}).get("escort_kill_weight", 0.20)),
		}
	else:
		score = ScoringService.base_score(kills, kill_reference, defense.hp, defense.max_hp)
	var base_growth := ScoringService.growth_points(score, victory)
	var remaining_stock := {
		"food": int(floor(Economy.amount("food"))),
		"materials": int(floor(Economy.amount("materials"))),
		"gold": int(floor(Economy.amount("gold"))),
	}
	var merit_from_resources := ScoringService.resource_merit(remaining_stock, victory)
	var growth := base_growth + merit_from_resources
	if Run.is_endless():
		var params: Dictionary = endless_params()
		var endless_raw := float(params.get("merit_base", 10.0))
		endless_raw += (battle_time / 60.0) * float(params.get("merit_per_minute", 4.0))
		endless_raw += float(endless_bosses) * float(params.get("merit_per_boss", 3.0))
		endless_raw += float(merit_from_resources) * float(params.get("resource_merit_ratio", 0.5))
		growth = mini(int(params.get("merit_cap", 60)), maxi(0, int(round(endless_raw))))
		base_growth = growth
	var supply := _battle_supply(victory) if not Run.is_endless() else {}
	var damage_total := 0.0
	for value: Variant in damage_stats.values():
		damage_total += float(value)
	var damage_shares: Dictionary = {}
	for key: String in damage_stats.keys():
		damage_shares[key] = (float(damage_stats[key]) / damage_total) if damage_total > 0.0 else 0.0
	var result := {
		"victory": victory,
		"reason": reason,
		"kills": kills,
		"wall_hp": defense.hp,
		"wall_max_hp": defense.max_hp,
		"wall_ratio": defense.hp_ratio(),
		"base_score": score,
		"score_mode": score_mode,
		"score_weights": score_weights,
		"survival_ratio": survival_ratio,
		"base_growth": base_growth,
		"growth_points": growth,
		"merit_from_resources": merit_from_resources,
		"remaining_stock": remaining_stock,
		"supply": supply,
		"elapsed": battle_time,
		"narrative": String(Content.chapter_narrative(Run.chapter_id).get("victory" if victory else "defeat", "")),
		"boss_name": boss_name if boss_fought else "",
		"chapter_id": Run.chapter_id,
		"seed": Run.seed_value,
		"kill_reference": kill_reference,
		"hero_deaths": hero_deaths,
		"damage_stats": damage_stats.duplicate(),
		"damage_total": damage_total,
		"damage_shares": damage_shares,
		"is_endless": Run.is_endless(),
		"endless_time": battle_time,
		"endless_bosses": endless_bosses,
	}
	AudioManager.stop_music()
	AudioManager.play_sting("victory" if victory else "defeat")
	if hud != null:
		hud.show_end_notice(victory, reason)
	await get_tree().create_timer(1.4).timeout
	if is_inside_tree() and not Meta.qa_mode:
		Flow.finish_battle(result)
