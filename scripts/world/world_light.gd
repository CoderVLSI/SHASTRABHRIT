class_name WorldLight
extends RefCounted
## Sky, sun or moon, fog, ambient light and glow for a time of day and a weather.

# top, horizon, light colour, light energy, light direction, ambient colour, ambient energy, cloud lit, cloud shade
const TIMES: Dictionary[String, Array] = {
	"dawn": [Color(0.30, 0.46, 0.74), Color(0.98, 0.70, 0.52), Color(1.0, 0.78, 0.58), 1.15, Vector3(0.78, 0.36, 0.42), Color(0.74, 0.68, 0.76), 0.50, Color(1.0, 0.82, 0.70), Color(0.62, 0.55, 0.68)],
	"day": [Color(0.13, 0.38, 0.78), Color(0.66, 0.83, 0.94), Color(1.0, 0.95, 0.85), 1.12, Vector3(0.45, 0.78, 0.50), Color(0.72, 0.81, 0.94), 0.46, Color(1.0, 0.99, 0.97), Color(0.70, 0.78, 0.88)],
	"dusk": [Color(0.22, 0.21, 0.48), Color(0.95, 0.58, 0.42), Color(1.0, 0.76, 0.55), 1.05, Vector3(-0.86, 0.30, 0.16), Color(0.62, 0.60, 0.80), 0.66, Color(1.0, 0.62, 0.42), Color(0.44, 0.30, 0.46)],
	"night": [Color(0.030, 0.055, 0.17), Color(0.12, 0.19, 0.37), Color(0.62, 0.74, 1.0), 0.52, Vector3(-0.42, 0.66, 0.40), Color(0.34, 0.44, 0.74), 0.62, Color(0.30, 0.38, 0.58), Color(0.10, 0.14, 0.27)],
}

const LAMPS: Dictionary[String, float] = {"dawn": 0.7, "day": 0.35, "dusk": 0.9, "night": 1.25}


## Keeps the brightness of a light but not all of its hue, so skin and cloth stay close to their own colours.
## Fog and sky keep the full hue and carry the mood.
static func gentle(c: Color, most: float) -> Color:
	var grey := c.get_luminance()
	var s := c.s
	return c if s <= most else Color(grey, grey, grey).lerp(c, most / s)


static func light_direction(time: String) -> Vector3:
	var d: Vector3 = TIMES[time][4]
	return d.normalized()


static func apply(root: Node3D, stage: WorldStage, look: Dictionary, time: String, weather: String, seed_value: float) -> DirectionalLight3D:
	var t: Array = TIMES[time]
	var top: Color = t[0]
	var horizon: Color = t[1]
	var tone: Color = t[2]
	var energy: float = t[3]
	var ambient: Color = t[5]
	var ambient_energy: float = t[6]
	var cloud_lit: Color = t[7]
	var cloud_shade: Color = t[8]
	var night := time == "night"
	var cover := 0.42
	var fog: float = look.get("fog", 0.0021)
	var halo := 0.32 if night else 0.55
	var dim := 0.32 if night else 1.0
	match weather:
		"dust":
			var sand := Color(0.80, 0.60, 0.38) * dim
			horizon = horizon.lerp(sand, 0.6)
			top = top.lerp(sand, 0.42)
			tone = tone.lerp(Color(1.0, 0.80, 0.55), 0.4)
			energy *= 0.82
			ambient = ambient.lerp(Color(0.86, 0.72, 0.56), 0.45)
			fog = fog * 1.6 + 0.0055
			cover = 0.2
		"rain":
			var grey := Color(0.48, 0.55, 0.63) * dim
			horizon = horizon.lerp(grey, 0.78)
			top = top.lerp(grey.darkened(0.3), 0.75)
			tone = tone.lerp(Color(0.80, 0.87, 0.96), 0.6)
			energy *= 0.45
			ambient_energy *= 1.12
			fog = fog * 1.3 + 0.0040
			cover = 0.86
			halo *= 0.15
			cloud_lit = cloud_lit.lerp(grey, 0.75)
			cloud_shade = cloud_shade.lerp(grey.darkened(0.35), 0.75)
		"storm":
			var slate := Color(0.30, 0.34, 0.43) * (0.55 if night else 1.0)
			horizon = horizon.lerp(slate.lightened(0.12), 0.80)
			top = top.lerp(slate.darkened(0.45), 0.85)
			tone = tone.lerp(Color(0.70, 0.78, 0.95), 0.7)
			energy *= 0.36
			ambient = ambient.lerp(Color(0.56, 0.64, 0.82), 0.5)
			ambient_energy *= 1.0
			fog = fog * 1.3 + 0.0046
			cover = 0.96
			halo *= 0.1
			cloud_lit = cloud_lit.lerp(slate.lightened(0.1), 0.85)
			cloud_shade = cloud_shade.lerp(slate.darkened(0.5), 0.85)
		"mist":
			var pale := Color(0.80, 0.85, 0.88) * dim
			horizon = horizon.lerp(pale, 0.66)
			top = top.lerp(pale, 0.42)
			energy *= 0.62
			ambient_energy *= 1.12
			fog = fog * 1.5 + 0.0105
			cover = 0.5
			halo *= 0.6
	if night and weather in ["rain", "storm"]:
		ambient_energy *= 1.35
	var tint: Color = look.get("tone", Color.WHITE)
	var shade: float = look.get("shade", 1.0)
	ambient *= tint
	horizon = horizon.lerp(horizon * tint, 0.8)
	energy *= shade
	if night or time == "dusk":
		# A fight has to stay legible in low light.
		var lift: float = look.get("night_lift", 1.0)
		energy *= lift if night else sqrt(lift)
		ambient_energy *= lift if night else sqrt(lift)
	var indoor: bool = look.get("indoor", false)
	if indoor:
		# Under a roof the lamps carry the scene and the sun only washes in.
		tone = tone.lerp(Color(1.0, 0.86, 0.66), 0.45)
		energy *= 0.5 if look.get("cave", false) else 0.62
		ambient = ambient.lerp(Color(0.92, 0.76, 0.60), 0.42)
		ambient_energy *= 1.25 if look.get("cave", false) else 1.1
		if night:
			ambient_energy *= 1.25
		fog = 0.0012 if weather != "mist" else 0.004
	var dir := light_direction(time)
	tone = gentle(tone, 0.24 if night else 0.20)
	ambient = gentle(ambient, 0.27 if night else 0.16)

	var sky_mat := WorldProps._material("world_sky")
	var disc: Color = Color(0.93, 0.95, 1.0) if night else tone.lightened(0.35)
	var params: Dictionary = {
		"top": top, "horizon": horizon, "below": horizon.lerp(top, 0.35).darkened(0.12), "disc_color": disc,
		"cloud_color": cloud_lit, "cloud_shade": cloud_shade, "disc_dir": dir, "disc_size": 0.034 if night else 0.042,
		"halo": halo, "cover": cover, "stars": (1.0 - clampf(cover - 0.4, 0.0, 0.6) * 1.6) if night else 0.0, "seed": seed_value,
	}
	for k: String in params:
		sky_mat.set_shader_parameter(k, params[k])
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_128

	var env := Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = ambient
	env.ambient_light_energy = ambient_energy
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_strength = 0.9
	env.glow_bloom = 0.02
	env.glow_hdr_threshold = 0.95
	env.fog_enabled = true
	env.fog_light_color = horizon
	env.fog_light_energy = 1.0
	env.fog_density = fog
	env.fog_sky_affect = 0.0
	env.fog_sun_scatter = 0.0 if night or weather in ["rain", "storm"] else 0.12
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.04 * float(look.get("saturation", 1.0))
	env.adjustment_contrast = 1.0
	if RenderingServer.get_current_rendering_method() == "forward_plus":
		env.ssao_enabled = true
		env.ssao_radius = 1.4
		env.ssao_intensity = 1.6
	var holder := WorldEnvironment.new()
	holder.name = "Sky"
	holder.environment = env
	root.add_child(holder)

	var sun := DirectionalLight3D.new()
	sun.name = "Moon" if night else "Sun"
	sun.light_color = tone
	sun.light_energy = energy
	sun.basis = Basis.looking_at(-dir, Vector3.UP)
	sun.light_specular = 0.22
	sun.shadow_enabled = true
	sun.shadow_blur = 1.4
	sun.shadow_opacity = 0.86
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 85.0
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_split_1 = 0.12
	sun.directional_shadow_split_2 = 0.27
	sun.directional_shadow_split_3 = 0.54
	sun.light_angular_distance = 0.6
	sun.set_meta("energy", energy)
	root.add_child(sun)

	var wet := 0.0 if indoor else (0.75 if weather == "rain" else (0.95 if weather == "storm" else 0.0))
	var gust := {"clear": 1.0, "dust": 1.7, "rain": 1.5, "storm": 2.8, "mist": 0.4}
	var props := stage.props
	props.solid.set_shader_parameter("lamp", LAMPS[time] * 0.9)
	props.solid.set_shader_parameter("wet", wet)
	props.solid.set_shader_parameter("ground_shade", 0.0 if look.get("no_ground", false) else 1.0)
	props.foliage.set_shader_parameter("wind", float(look.get("wind", 0.35)) * (gust[weather] if not indoor else 1.0))
	props.foliage.set_shader_parameter("wet", wet)
	props.flame.set_shader_parameter("strength", 0.85 if time == "day" else 1.0)
	props.models.weather({"wind": float(look.get("wind", 0.35)) * (gust[weather] if not indoor else 1.0), "wet": wet, "lamp": LAMPS[time]})
	stage.ground.set_shader_parameter("wet", wet)
	stage.cloud.set_shader_parameter("lit", cloud_lit)
	stage.cloud.set_shader_parameter("shade", cloud_shade.lerp(horizon, 0.3))
	stage.cloud.set_shader_parameter("sun_dir", dir)
	stage.cloud.set_shader_parameter("drift", float(look.get("drift", 1.5)))
	for child in root.get_children():
		if child is OmniLight3D:
			var lamp: OmniLight3D = child
			lamp.light_energy *= (0.8 + 0.3 * LAMPS[time]) if indoor else LAMPS[time]
			lamp.set_meta("energy", lamp.light_energy)
		elif child is MeshInstance3D and (child.name.begins_with("Water") or child.name.begins_with("Pool")):
			var mat := (child as MeshInstance3D).material_override as ShaderMaterial
			var level := {"dawn": 0.85, "day": 1.0, "dusk": 0.7, "night": 0.30}[time] as float
			if weather in ["rain", "storm"]:
				level *= 0.75
			for k: String in ["shallow", "deep"]:
				var c: Variant = mat.get_shader_parameter(k)
				var base: Color = c if c is Color else (Color(0.25, 0.60, 0.58) if k == "shallow" else Color(0.04, 0.20, 0.34))
				mat.set_shader_parameter(k, base.lerp(base * horizon, 0.35) * level)
			if not look.get("cave", false):
				mat.set_shader_parameter("sky_tint", horizon.lerp(top, 0.62))
			mat.set_shader_parameter("foam_color", Color(0.95, 0.97, 0.96).lerp(horizon, 0.25) * (0.5 if night else 1.0))
		elif child is MeshInstance3D and child.name.begins_with("CloudFloor"):
			var deck := (child as MeshInstance3D).material_override as ShaderMaterial
			for k: String in ["lit", "shade", "sun_dir"]:
				deck.set_shader_parameter(k, stage.cloud.get_shader_parameter(k))
		elif time == "night" and child is MultiMeshInstance3D and (child.name == "Spray"):
			# Unshaded, so it has to be told that it is dark.
			var fall := (child as MultiMeshInstance3D).material_override as ShaderMaterial
			fall.set_shader_parameter("glow", 0.32)
	_air(stage, look, time, weather, horizon)
	return sun


static func _air(s: WorldStage, look: Dictionary, time: String, weather: String, horizon: Color) -> void:
	var night := time == "night"
	var indoor: bool = look.get("indoor", false)
	var dim := 0.45 if night else 1.0
	if not indoor:
		match weather:
			"rain", "storm":
				var storm := weather == "storm"
				s.particles("Rain", 4200 if storm else 2800, {
					"tint": Color(0.78, 0.86, 0.96, 0.46) * Color(dim, dim, dim, 1.0), "box": Vector3(64, 20, 64),
					"velocity": Vector3(7.0, -27.0, 2.0) if storm else Vector3(1.4, -21.0, 0.4), "size": Vector2(0.02, 0.95 if storm else 0.7), "streak": true})
				s.particles("Splash", 260, {"tint": Color(0.85, 0.92, 1.0, 0.30) * Color(dim, dim, dim, 1.0), "box": Vector3(56, 0.35, 56), "velocity": Vector3(0, 0.7, 0), "size": Vector2(0.11, 0.05), "grow": 1.0})
			"dust":
				s.particles("Dust", 120, {"tint": Color(0.86, 0.68, 0.46, 0.13) * Color(dim, dim, dim, 1.0), "box": Vector3(80, 7, 80), "velocity": Vector3(4.5, 0.12, 1.0), "size": Vector2(8.0, 5.0), "swirl": 1.6})
				s.particles("Grit", 420, {"tint": Color(0.93, 0.78, 0.55, 0.6) * Color(dim, dim, dim, 1.0), "box": Vector3(60, 7, 60), "velocity": Vector3(6.5, 0.2, 1.4), "size": Vector2(0.045, 0.045), "swirl": 0.8})
			"mist":
				_mist(s, horizon, 0.16)
	if look.get("mist", 0.0) > 0.0 and weather in ["clear", "rain"]:
		_mist(s, horizon, 0.10)
	if look.get("haze", false) and weather == "clear":
		s.particles("Haze", 60, {"tint": horizon.lerp(Color(0.78, 0.66, 0.52), 0.6) * Color(dim, dim, dim, 0.09), "box": Vector3(90, 7, 90), "velocity": Vector3(1.2, 0.1, 0.3), "size": Vector2(10.0, 5.0), "swirl": 1.0})
	if look.get("fireflies", false) and (night or time == "dusk") and weather in ["clear", "mist"]:
		s.particles("Fireflies", 90 if night else 36, {"tint": Color(0.86, 1.0, 0.42, 0.95), "box": Vector3(60, 3.6, 60), "velocity": Vector3(0.12, 0.06, 0.05), "size": Vector2(0.085, 0.085), "swirl": 1.4, "twinkle": 1.0, "glow": 1.8}, Vector3(0, 0.3, 0))
	if look.has("petals") and weather in ["clear", "dust"]:
		var petal: Color = look["petals"]
		s.particles("Petals", 130, {"tint": Color(petal, 0.95) * Color(dim, dim, dim, 1.0), "box": Vector3(56, 9, 56), "velocity": Vector3(0.7, -0.55, 0.2), "size": Vector2(0.10, 0.06), "swirl": 0.7})
	if look.get("motes", false):
		s.particles("Motes", 220, {"tint": Color(1.0, 0.86, 0.58, 0.42), "box": Vector3(56, 7, 56), "velocity": Vector3(0.05, 0.04, 0.03), "size": Vector2(0.032, 0.032), "swirl": 0.6, "twinkle": 0.7})
	if look.has("smoke"):
		s.particles("Smoke", 34, {"tint": Color(0.62, 0.58, 0.55, 0.13) * Color(dim, dim, dim, 1.0), "box": Vector3(1.4, 11.0, 1.4), "velocity": Vector3(0.0, 1.3, 0), "size": Vector2(1.3, 1.3), "swirl": 0.22, "grow": 1.7, "spread": 2.6}, look["smoke"])
	if look.has("embers"):
		s.particles("Embers", 70, {"tint": Color(1.0, 0.55, 0.16, 1.0), "box": Vector3(3.4, 6.0, 2.6), "velocity": Vector3(0.0, 1.7, 0), "size": Vector2(0.05, 0.05), "swirl": 0.3, "twinkle": 0.6, "glow": 1.8, "spread": 1.8}, look["embers"])


static func _mist(s: WorldStage, horizon: Color, strength: float) -> void:
	s.particles("Mist", 110, {"tint": Color(horizon.lerp(Color(0.86, 0.90, 0.92) * maxf(horizon.v, 0.3), 0.4), strength), "box": Vector3(84, 3.6, 84), "velocity": Vector3(0.45, 0.02, 0.15), "size": Vector2(11.0, 4.6), "swirl": 1.0}, Vector3(0, -0.5, 0))
