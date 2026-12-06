class_name LightingPreset
extends RefCounted
## 单局随机时段的光照预设。战前城池与决战场共用 Run.time_of_day，保证同一局内一致。

static func apply_ambient(environment: Environment, preset: Dictionary, low_quality: bool) -> void:
	# 夜景若继续用天空作环境光，远离灯火的地面会接近纯黑；改用带亮度的冷色环境光。
	var ambient_color: Variant = preset.get("ambient_color", null)
	if ambient_color is Color:
		environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		environment.ambient_light_color = ambient_color
	else:
		environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_energy = preset.ambient
	if low_quality and RenderingServer.get_current_rendering_method() == "gl_compatibility":
		# 给兼容渲染低档的阴面保留随时段变化的基础补光。
		var horizon: Color = preset.sky_horizon
		environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		environment.ambient_light_color = horizon.lerp(Color(0.74, 0.78, 0.84), 0.55)
		environment.ambient_light_energy *= 0.85


static func for_time(time_id: String) -> Dictionary:
	match time_id:
		"day":
			return {
				"sky_top": Color(0.20, 0.43, 0.68),
				"sky_horizon": Color(0.70, 0.78, 0.84),
				"ground_bottom": Color(0.11, 0.14, 0.15),
				"ground_horizon": Color(0.32, 0.36, 0.36),
				"ambient": 1.08,
				"exposure": 1.02,
				"fog_color": Color(0.66, 0.73, 0.78),
				"fog_density": 0.0012,
				"sun_color": Color(1.0, 0.94, 0.82),
				"sun_energy": 1.28,
				"sun_rotation": Vector3(-55.0, -35.0, 0.0),
				"fill_color": Color(0.48, 0.60, 0.88),
				"fill_energy": 0.22,
				"glow_intensity": 0.22,
				"glow_threshold": 1.20,
				"saturation": 1.06,
				"contrast": 1.04,
			}
		"dusk":
			return {
				"sky_top": Color(0.12, 0.16, 0.28),
				"sky_horizon": Color(0.62, 0.38, 0.27),
				"ground_bottom": Color(0.05, 0.05, 0.06),
				"ground_horizon": Color(0.22, 0.17, 0.17),
				"ambient": 0.72,
				"exposure": 1.12,
				"fog_color": Color(0.34, 0.25, 0.27),
				"fog_density": 0.0024,
				"sun_color": Color(1.0, 0.68, 0.42),
				"sun_energy": 0.80,
				"sun_rotation": Vector3(-28.0, -65.0, 0.0),
				"fill_color": Color(0.42, 0.52, 0.82),
				"fill_energy": 0.35,
				"glow_intensity": 0.45,
				"glow_threshold": 1.10,
				"saturation": 1.08,
				"contrast": 1.04,
			}
		_:
			# 默认夜晚：保留此前战斗场的深蓝夜色 + 暖窗灯火。
			return {
				"sky_top": Color(0.035, 0.07, 0.12),
				"sky_horizon": Color(0.19, 0.29, 0.36),
				"ground_bottom": Color(0.012, 0.018, 0.022),
				"ground_horizon": Color(0.10, 0.12, 0.13),
				"ambient": 0.85,
				"ambient_color": Color(0.34, 0.41, 0.52),
				"exposure": 1.18,
				"fog_color": Color(0.045, 0.08, 0.13),
				"fog_density": 0.0030,
				"sun_color": Color(0.52, 0.62, 0.94),
				"sun_energy": 0.64,
				"sun_rotation": Vector3(-48.0, -32.0, 0.0),
				"fill_color": Color(0.30, 0.44, 0.78),
				"fill_energy": 0.28,
				"glow_intensity": 0.50,
				"glow_threshold": 1.10,
				"saturation": 1.12,
				"contrast": 1.06,
			}
