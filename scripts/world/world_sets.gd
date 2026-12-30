class_name WorldSets
extends RefCounted
## One function per environment id. Each places its props and returns how the place should be lit.
## Landmarks stand toward -Z, the way a scene normally opens. Sources are listed in docs/ENVIRONMENTS.md.

const IDS: Array[String] = [
	"ashram", "palace_hall", "palace_chamber", "city", "forest", "forest_dark", "river", "lakeside", "mountain", "cave",
	"seashore", "ocean_sky", "causeway", "sky_chariot", "sacrifice_ground", "cremation_ground", "nandigrama",
	"lanka_city", "lanka_hall", "ashoka_grove", "battlefield"]

const P := WorldMesh.Pattern
const FLOWERING: Array[String] = ["@flowering_tree:yellow", "@flowering_tree", "@flowering_tree:pink", "@flowering_tree:white", "@ashoka_tree"]
const GREEN: Array[String] = ["@fruit_tree", "@fruit_tree", "@slender_tree", "@slender_tree"]
const FAR_GREEN: Array[String] = ["@fruit_tree_far", "@slender_tree_far", "@fruit_tree_far"]
const FAR_MIXED: Array[String] = ["@fruit_tree_far", "@slender_tree_far", "@flowering_tree_far:yellow", "@flowering_tree_far", "@flowering_tree_far:pink"]


static func compose(environment: String, s: WorldStage) -> Dictionary:
	match environment:
		"ashram": return _ashram(s)
		"palace_hall": return _palace_hall(s)
		"palace_chamber": return _palace_chamber(s)
		"city": return _city(s)
		"forest_dark": return _forest_dark(s)
		"river": return _river(s)
		"lakeside": return _lakeside(s)
		"mountain": return _mountain(s)
		"cave": return _cave(s)
		"seashore": return _seashore(s)
		"ocean_sky": return _ocean_sky(s)
		"causeway": return _causeway(s)
		"sky_chariot": return _sky_chariot(s)
		"sacrifice_ground": return _sacrifice_ground(s)
		"cremation_ground": return _cremation_ground(s)
		"nandigrama": return _nandigrama(s)
		"lanka_city": return _lanka_city(s)
		"lanka_hall": return _lanka_hall(s)
		"ashoka_grove": return _ashoka_grove(s)
		"battlefield": return _battlefield(s)
	return _forest(s)


# --- shared pieces ------------------------------------------------------------------------------

static func _soil(s: WorldStage, a: Color, b: Color, c: Color, more: Dictionary = {}) -> void:
	s.ground.set_shader_parameter("color_a", a)
	s.ground.set_shader_parameter("color_b", b)
	s.ground.set_shader_parameter("color_c", c)
	s.ground.set_shader_parameter("shore_dir", s.shore_dir)
	s.ground.set_shader_parameter("shore_dist", s.shore_dist if s.shore_dist < INF else 1000.0)
	for k: String in more:
		s.ground.set_shader_parameter(k, more[k])


static func _green_soil(s: WorldStage, more: Dictionary = {}) -> void:
	var all: Dictionary = {"path": 2.6, "clearing": 7.0}
	all.merge(more, true)
	_soil(s, Color(0.42, 0.60, 0.18), Color(0.54, 0.66, 0.22), Color(0.88, 0.69, 0.48), all)


static func _meadow(s: WorldStage, amount: int, dry := false) -> void:
	if dry:
		s.scatter(["grass:2", "grass:3"], amount, 2.5, 52.0, 0.0, Vector2(0.7, 1.35), 0.12, false)
		s.scatter(["@grass_clump:rose"], amount / 6, 8.0, 40.0, 0.0, Vector2(0.7, 1.1), 0.1, false)
		return
	s.scatter(["@grass_clump"], amount / 2, 5.0, 40.0, 0.0, Vector2(0.55, 1.15), 0.1, false)
	s.scatter(["@grass_clump"], amount / 9, 2.5, 12.0, 0.0, Vector2(0.4, 0.7), 0.1, false)
	s.scatter(["flowers:0", "flowers:1", "flowers:2", "flowers:3"], amount / 9, 6.0, 40.0, 0.0, Vector2(0.9, 1.5), 0.05, false)


static func _woods(s: WorldStage, near_kinds: Array[String], far_kinds: Array[String], near_count: int, far_count: int) -> void:
	s.scatter(near_kinds, near_count, 17.0, 36.0, 5.5, Vector2(0.85, 1.15))
	s.scatter(near_kinds, near_count, 40.0, 62.0, 6.0, Vector2(0.95, 1.35))
	s.scatter(far_kinds, far_count, 62.0, 150.0, 4.0, Vector2(1.1, 1.8), 0.1)


## Row of props across the view, following a line from a to b.
static func _row(s: WorldStage, key: String, a: Vector3, b: Vector3, count: int, yaw: float, size := 1.0) -> void:
	for i in count:
		s.place(key, a.lerp(b, float(i) / maxf(1.0, count - 1)), yaw, size)


# --- hermitage, forest, water -------------------------------------------------------------------

static func _ashram(s: WorldStage) -> Dictionary:
	s.hills = 14.0
	s.vista_half = 6.0
	_green_soil(s, {"clearing": 9.0})
	s.build_ground()
	s.peaks(190.0, 1.5, 9)
	s.place("altar", Vector3(-5.2, 0, -14.6))
	s.light(Vector3(-5.2, 1.8, -14.6), Color(1.0, 0.70, 0.42), 2.4, 12.0)
	s.place("@chitrakuta_shelter", Vector3(-15.0, 0, -22.5), 0.45, 1.15)
	s.place("@leaf_hut", Vector3(11.8, 0, -22.5), -0.4)
	s.place("@shabari_hut", Vector3(-23.0, 0, -6.0), 1.25)
	s.place("@agastya_hermitage", Vector3(24.5, 0, -5.5), -1.3)
	s.place("@leaf_hut", Vector3(20.0, 0, 19.0), PI + 0.9)
	s.place("@hermitage_pavilion", Vector3(-19.5, 0, 19.0), PI - 0.8)
	s.place("bark_line", Vector3(-19.0, 0, -14.0), 0.7)
	s.place("@hearth", Vector3(6.6, 0, -20.0), 0.0, 1.3)
	s.place("@firewood", Vector3(4.9, 0, -21.3), 0.3)
	s.place("@firewood", Vector3(-9.2, 0, -19.6), 1.2)
	s.place("@sleeping_mat", Vector3(-10.6, 0.01, -17.6), 1.1)
	s.place("@sleeping_mat", Vector3(8.6, 0.01, -17.6), 0.3)
	for i in 5:
		var a := PI * (0.12 + 0.19 * i)
		s.place("mat", Vector3(-5.2 + cos(a) * 2.6, 0.0, -14.6 - sin(a) * 2.2), a, 1.0)
	for p: Vector3 in [Vector3(-3.6, 0, -14.2), Vector3(-6.8, 0, -14.2), Vector3(8.0, 0, -20.2), Vector3(-11.4, 0, -19.2), Vector3(-11.0, 0, -19.9)]:
		s.place("@water_pot", p)
	s.place("@basket", Vector3(9.0, 0, -19.4), 0.4)
	for p: Vector3 in [Vector3(-13.0, 0, -28.5), Vector3(17.5, 0, -26.5), Vector3(-28.0, 0, -11.5), Vector3(28.5, 0, 3.0), Vector3(-26.0, 0, 13.0)]:
		s.place("plantain", p, p.x)
		s.place("plantain:1", p + Vector3(1.7, 0, 0.8), p.z, 0.85)
	_row(s, "@fence", Vector3(18.0, 0, -18.0), Vector3(22.4, 0, -14.4), 3, -0.7)
	_woods(s, ["@fruit_tree", "@slender_tree", "@flowering_tree:white", "@shade_tree", "@flowering_tree"], FAR_MIXED, 15, 90)
	s.scatter(["@shrub", "@fern", "@flower_hedge", "@boulder", "@mossy_rock"], 46, 16.0, 46.0, 2.4, Vector2(0.7, 1.15), 0.08, false)
	_meadow(s, 1300)
	return {"fireflies": true, "smoke": Vector3(-5.2, 1.4, -14.6), "petals": Color(0.99, 0.92, 0.72)}


static func _forest(s: WorldStage) -> Dictionary:
	s.hills = 18.0
	s.vista_half = 4.0
	_green_soil(s)
	s.build_ground()
	s.peaks(200.0, 1.9, 9)
	s.place("@flowering_tree", Vector3(-15.5, 0, -21.0), 0.4)
	s.place("@banyan", Vector3(12.5, 0, -23.0), 1.4)
	s.place("@bamboo", Vector3(18.5, 0, -11.0))
	s.place("@bamboo", Vector3(20.0, 0, -13.2), 1.0, 0.9)
	s.place("@bamboo", Vector3(-19.5, 0, -8.0), 2.0)
	var mix: Array[String] = ["@shade_tree", "@slender_tree", "@fruit_tree", "@shade_tree", "@slender_tree", "@flowering_tree", "@flowering_tree:yellow", "@flowering_tree:pink", "@bamboo"]
	_woods(s, mix, FAR_MIXED, 24, 130)
	s.scatter(["@boulder", "@mossy_rock", "@mossy_rock", "@fallen_log", "@tree_stump"], 16, 14.0, 42.0, 4.0, Vector2(0.6, 1.1))
	s.scatter(["@shrub", "@flower_hedge", "@shrub", "@fern", "@fern"], 90, 14.0, 52.0, 1.9, Vector2(0.75, 1.3), 0.08, false)
	_meadow(s, 1700)
	return {"fireflies": true, "petals": Color(1.0, 0.74, 0.42)}


static func _forest_dark(s: WorldStage) -> Dictionary:
	s.hills = 10.0
	s.vista_half = 0.0
	_soil(s, Color(0.24, 0.33, 0.15), Color(0.33, 0.32, 0.18), Color(0.44, 0.35, 0.24))
	s.build_ground()
	for p: Vector3 in [Vector3(-9.5, 0, -17.5), Vector3(9.5, 0, -21.0), Vector3(-19.0, 0, -4.0), Vector3(18.5, 0, -8.0)]:
		s.place("@banyan:deep", p, p.x, 1.05)
	for v: Array in [[Vector3(-0.5, 7.2, -18.8), 0.17, 2.6], [Vector3(-15.0, 6.8, -11.5), 0.95, 2.4], [Vector3(15.5, 6.8, -14.5), -0.8, 2.4]]:
		s.place("@hanging_vines", v[0], v[1], v[2], Color.WHITE, false)
	s.place("dead_tree", Vector3(14.0, 0, -13.0), 1.0, 1.2)
	s.place("dead_tree:1", Vector3(-21.0, 0, -19.0), 2.0, 1.3)
	s.scatter(["@banyan:deep", "@shade_tree:deep", "@slender_tree:deep", "@shade_tree:deep", "dead_tree:0"], 27, 16.0, 37.0, 5.0, Vector2(0.95, 1.3))
	s.scatter(["@shade_tree:deep", "@slender_tree:deep", "@banyan:deep"], 40, 40.0, 62.0, 4.8, Vector2(1.1, 1.5))
	s.scatter(["@shade_tree_far:deep", "@slender_tree_far:deep"], 130, 60.0, 115.0, 3.8, Vector2(1.2, 1.8))
	s.scatter(["@boulder:dark", "@mossy_rock", "@mossy_rock", "@fallen_log", "@tree_stump"], 20, 14.0, 42.0, 3.0, Vector2(0.7, 1.2), 0.1)
	s.scatter(["@fern", "@fern", "@shrub"], 100, 9.0, 46.0, 1.6, Vector2(0.8, 1.4), 0.1, false)
	s.scatter(["@grass_clump:deep"], 480, 6.0, 42.0, 0.0, Vector2(0.7, 1.3), 0.15, false)
	return {"fireflies": true, "shade": 0.80, "night_lift": 1.7, "fog": 0.007, "tone": Color(0.80, 0.94, 0.88), "mist": 0.5, "wind": 0.25}


static func _river(s: WorldStage) -> Dictionary:
	s.hills = 12.0
	s.shore_dist = 23.0
	s.river_width = 62.0
	_green_soil(s, {"clearing": 9.0})
	s.build_ground()
	s.peaks(230.0, 1.6, 9)
	s.water({"flow": Vector2(0.9, 0.0), "surf": 0.12, "shallow": Color(0.30, 0.62, 0.55), "deep": Color(0.05, 0.28, 0.36)})
	s.place("@river_boat", Vector3(9.5, -0.25, -27.0), 1.25, 1.0, Color.WHITE, false)
	s.place("@river_boat", Vector3(-26.5, -0.25, -26.5), 1.9, 1.0, Color.WHITE, false)
	s.place("@landing_steps", Vector3(-15.0, -1.45, -23.6), PI, 1.0, Color.WHITE, false)
	s.reserve(Vector3(-15.0, 0, -21.5), 5.0)
	_river_life(s, 15)
	s.scatter(["@fruit_tree", "@flowering_tree:pink", "@slender_tree", "@palm", "@shade_tree", "@bamboo"], 20, 17.0, 36.0, 5.5)
	s.scatter(["@fruit_tree", "@flowering_tree:pink", "@slender_tree", "@flowering_tree:yellow"], 26, 40.0, 64.0, 6.0)
	s.scatter(FAR_MIXED, 150, 62.0, 160.0, 3.5, Vector2(1.1, 1.7))
	s.scatter(["@boulder"], 10, 14.0, 36.0, 3.0, Vector2(0.5, 1.0))
	s.scatter(["@shrub", "@shrub", "@fern"], 40, 15.0, 44.0, 2.2, Vector2(0.8, 1.3), 0.08, false)
	_meadow(s, 1300)
	return {"fireflies": true}


static func _river_life(s: WorldStage, reeds: int) -> void:
	for i in reeds:
		var x := s.rng.randf_range(13.0, 46.0) * (1.0 if i % 2 == 0 else -1.0)
		s.place("@reed_bed", Vector3(x, 0, -s.shore_dist - s.rng.randf_range(-0.8, 1.4)), s.rng.randf() * TAU, s.rng.randf_range(0.8, 1.3))
	for i in 7:
		s.place("swan", Vector3(s.rng.randf_range(-22.0, 18.0), 0.02, -s.shore_dist - s.rng.randf_range(9.0, 17.0)), s.rng.randf() * TAU, 1.25)


static func _lakeside(s: WorldStage) -> Dictionary:
	s.hills = 26.0
	s.shore_dist = 19.0
	s.river_width = 110.0
	_green_soil(s)
	s.build_ground()
	s.peaks(200.0, 3.2, 8)
	s.water({"flow": Vector2(0.10, 0.04), "surf": 0.05, "ripple": 0.55, "shallow": Color(0.26, 0.58, 0.55), "deep": Color(0.04, 0.27, 0.42)})
	_river_life(s, 12)
	for i in 90:
		var x := s.rng.randf_range(-46.0, 46.0)
		var d := pow(s.rng.randf(), 1.6) * 24.0 + 3.2
		if absf(x) < 4.0 and d < 11.0:
			continue
		if i % 5 == 0:
			s.place("@lotus_cluster", Vector3(x, 0.06, -s.shore_dist - d), s.rng.randf() * TAU, s.rng.randf_range(0.9, 1.5))
		else:
			s.place("lotus:%d" % (i % 3), Vector3(x, 0.08, -s.shore_dist - d), s.rng.randf() * TAU, s.rng.randf_range(1.0, 1.7))
	s.scatter(["@flowering_tree", "@flowering_tree:yellow", "@flowering_tree:pink", "@flowering_tree:white", "@ashoka_tree", "@fruit_tree"], 24, 17.0, 36.0, 5.2)
	s.scatter(["@flowering_tree", "@flowering_tree:yellow", "@flowering_tree:pink", "@slender_tree"], 26, 40.0, 66.0, 6.0)
	s.scatter(FAR_MIXED, 150, 66.0, 170.0, 3.5, Vector2(1.1, 1.7))
	s.scatter(["@flower_hedge", "@flower_hedge", "@shrub", "@fern"], 46, 14.0, 42.0, 2.0, Vector2(0.8, 1.3), 0.08, false)
	_meadow(s, 1500)
	return {"fireflies": true, "petals": Color(1.0, 0.70, 0.78)}


static func _mountain(s: WorldStage) -> Dictionary:
	s.hills = 32.0
	_soil(s, Color(0.40, 0.52, 0.21), Color(0.50, 0.52, 0.27), Color(0.80, 0.64, 0.46), {"clearing": 8.0, "path": 2.4})
	s.build_ground()
	s.peaks(150.0, 3.4, 9)
	s.peaks(265.0, 8.5, 8)
	# Cliffs with a fall between them, and a cave mouth in the rock (Kishkindha 27).
	s.place("@waterfall", Vector3(-3.0, 0.7, -43.5), 0.0, 2.5, Color.WHITE, false)
	s.particles("Spray", 60, {"tint": Color(0.95, 0.98, 1.0, 0.16), "box": Vector3(9.0, 4.0, 5.0), "velocity": Vector3(0, 0.6, 0), "size": Vector2(3.0, 3.0), "swirl": 0.5, "grow": 1.0}, Vector3(-3.0, 0.5, -38.0))
	for i in 8:
		var x := (i - 3.5) * 13.0
		if absf(x + 3.0) < 11.0:
			continue
		s.place("@cliff_face", Vector3(x, -0.8, -49.0 + absf(x) * 0.20), -x * 0.012, 1.7 + 0.25 * (i % 3), Color.WHITE, false)
	for i in 6:
		s.place("@cliff_face", Vector3((i - 2.5) * 19.0, 6.0, -63.0 + absf(i - 2.5) * 2.0), 0.1 * (i - 2.5), 2.6, Color.WHITE, false)
	s.place("@cave_entrance", Vector3(20.5, 0.2, -31.0), -0.62, 1.4, Color.WHITE, false)
	s.reserve(Vector3(20.5, 0, -31.0), 7.0)
	for p: Vector3 in [Vector3(-14.5, 0, -15.0), Vector3(17.5, 0, -11.5), Vector3(-24.0, 0, 6.0), Vector3(11.5, 0, -25.5)]:
		s.place(["@boulder:rose", "@mossy_rock"][int(absf(p.x)) % 2], p, p.x, 1.5)
	s.vista_half = 8.0
	s.scatter(["@boulder", "@mossy_rock", "@boulder:rose", "@boulder:dark"], 24, 15.0, 50.0, 3.6, Vector2(0.6, 1.3), 0.12)
	s.scatter(["@boulder", "@boulder:dark"], 12, 43.0, 80.0, 6.0, Vector2(2.0, 4.2), 0.12)
	s.scatter(["@slender_tree", "@shade_tree", "@flowering_tree:yellow", "@slender_tree"], 15, 19.0, 37.0, 5.5)
	s.scatter(["@slender_tree", "@shade_tree", "@flowering_tree"], 24, 40.0, 64.0, 5.5, Vector2(0.9, 1.4))
	s.scatter(FAR_MIXED, 80, 62.0, 125.0, 4.5, Vector2(1.0, 1.6))
	s.scatter(["@shrub", "@flower_hedge", "@fern"], 44, 14.0, 44.0, 2.4, Vector2(0.7, 1.2), 0.1, false)
	_meadow(s, 1000)
	return {"wind": 0.55, "fog": 0.0016}


static func _seashore(s: WorldStage) -> Dictionary:
	s.hills = 9.0
	s.shore_dist = 20.0
	_soil(s, Color(0.88, 0.77, 0.56), Color(0.82, 0.70, 0.48), Color(0.93, 0.84, 0.66), {"style": 3, "clearing": 30.0})
	s.build_ground()
	s.ridge(230.0, 30.0, 105.0, Color(0.42, 0.47, 0.42), Vector2(0.15, -1.0).normalized(), 0.25)
	s.water({"flow": Vector2(0.1, 0.5), "surf": 0.75, "swell": 1.1, "shallow": Color(0.28, 0.70, 0.66), "deep": Color(0.03, 0.24, 0.42)})
	s.scatter(["@palm"], 20, 18.0, 37.0, 4.6)
	s.scatter(["@palm", "@palm", "@palm", "@fruit_tree"], 46, 40.0, 70.0, 4.8, Vector2(0.95, 1.3))
	s.scatter(FAR_GREEN, 110, 62.0, 170.0, 3.6, Vector2(1.0, 1.6))
	for p: Vector3 in [Vector3(-24.0, 0, -21.0), Vector3(-29.0, 0, -17.0), Vector3(27.0, 0, -22.0), Vector3(-34.0, -0.3, -27.0), Vector3(36.0, -0.5, -31.0)]:
		s.place(["@boulder", "@mossy_rock"][int(absf(p.x)) % 2], p, p.z, 1.0, Color(0.82, 0.78, 0.76))
	s.scatter(["@boulder"], 8, 14.0, 34.0, 3.0, Vector2(0.4, 0.8))
	s.scatter(["@bridge_stone", "@fallen_log"], 7, 16.0, 36.0, 3.0, Vector2(0.8, 1.2))
	s.scatter(["shells:0", "shells:1"], 70, 4.0, 32.0, 0.8, Vector2(0.9, 1.7), 0.05, false)
	s.scatter(["grass:2", "grass:3"], 320, 20.0, 50.0, 0.0, Vector2(1.0, 2.0), 0.1, false)
	s.scatter(["@shrub", "@fern"], 24, 24.0, 50.0, 2.4, Vector2(0.8, 1.3), 0.08, false)
	return {"wind": 0.6, "fog": 0.0018}


# --- sea and sky --------------------------------------------------------------------------------

static func _trikuta(s: WorldStage, at: Vector3, size: float, crowd: int) -> void:
	s.place("terraces", at, 0.0, size, Color.WHITE, false)
	for tier in 3:
		var r := (56.0 - tier * 19.0) * size
		var y := at.y + (9.2 + tier * 13.0) * size
		var count := int(crowd * (1.0 - tier * 0.28))
		for i in count:
			var a := PI * (0.04 + 0.92 * (i + 0.5) / count)
			var out := Vector3(cos(a), 0, sin(a))
			s.place("tower:%d" % ((i + tier) % 3), at + out * r + Vector3.UP * (y - at.y), atan2(out.x, out.z), size * (1.0 + 0.14 * tier), Color.WHITE, false)
		# Golden wall along each terrace edge.
		var wall_r := (61.0 - tier * 19.0) * size
		var walls := int(PI * wall_r / (10.0 * size)) + 1
		for i in walls:
			var a := PI * (i + 0.5) / walls
			var out := Vector3(cos(a), 0, sin(a))
			s.place("rampart:1", at + out * wall_r + Vector3.UP * (y - at.y - 0.3 * size), atan2(out.x, out.z), size * 0.98, Color.WHITE, false)
	s.place("chaitya", at + Vector3(0, 35.0 * size, 0), 0.0, size * 0.85, Color.WHITE, false)


static func _ocean_sky(s: WorldStage) -> Dictionary:
	var drop := -70.0
	s.shore_dist = -4000.0
	s.water({"flow": Vector2(0.4, 1.2), "surf": 0.0, "swell": 2.0, "ripple": 1.6, "shallow": Color(0.05, 0.34, 0.48), "deep": Color(0.03, 0.24, 0.42)}, drop, 900.0)
	# Mainaka, the golden mountain that rises from the sea to offer rest (Sundara 1).
	s.place("@mainaka_peak", Vector3(-34.0, drop - 1.0, -118.0), 0.6, 5.6, Color.WHITE, false)
	_trikuta(s, Vector3(70.0, drop + 2.0, -330.0), 0.9, 12)
	for i in 34:
		var a := s.rng.randf() * TAU
		var r := s.rng.randf_range(75.0, 210.0)
		s.place("puff:%d" % (i % 3), Vector3(cos(a) * r, s.rng.randf_range(-42.0, 34.0), sin(a) * r), s.rng.randf() * TAU, s.rng.randf_range(1.2, 3.4), Color.WHITE, false)
	return {"deck": 0.6, "drift": 9.0, "fog": 0.0014, "aloft": true, "no_ground": true}


static func _causeway(s: WorldStage) -> Dictionary:
	s.hills = 0.0
	s.shore_dir = Vector2(1.0, 0.0)
	s.strip = 14.5
	_soil(s, Color(0.47, 0.40, 0.31), Color(0.40, 0.34, 0.26), Color(0.52, 0.44, 0.33), {"style": 0, "clearing": 6.0})
	s.build_ground(420.0)
	(s.root.get_node("Ground") as Node3D).position.y = -0.12
	# Nala's span of fitted rock, its deck level with the floor.
	for i in 12:
		s.place("@bridge_span", Vector3(0, -7.99 + 0.012 * (i % 2), 48.0 - i * 28.0), PI * float(i % 2), 5.0, Color.WHITE, false)
	s.water({"flow": Vector2(0.2, 0.6), "surf": 0.55, "swell": 1.2, "shallow": Color(0.12, 0.52, 0.58), "deep": Color(0.02, 0.18, 0.36)})
	# The roadway: trunks laid across it, with slabs wedged between, sunk level so feet walk clean.
	for i in 90:
		var z := 48.0 - i * 2.6
		if i % 3 != 2:
			s.place("laid_trunk:%d" % (i % 4), Vector3(s.rng.randf_range(-7.5, 7.5), 0, z), s.rng.randf_range(-0.10, 0.10) + PI * float(i % 2), s.rng.randf_range(0.92, 1.08), Color.WHITE.lerp(Color(0.82, 0.72, 0.62), s.rng.randf()))
		for k in 1:
			s.place("laid_slab:%d" % ((i + k) % 4), Vector3(s.rng.randf_range(-13.5, 13.5), 0, z + s.rng.randf_range(-0.7, 0.7)), s.rng.randf() * TAU, s.rng.randf_range(0.8, 1.5), Color.WHITE.lerp(Color(0.78, 0.74, 0.70), s.rng.randf()))
	for side: float in [-1.0, 1.0]:
		for i in 72:
			var z := 62.0 - i * 4.0
			var x := side * (15.6 + s.rng.randf_range(-1.0, 1.4))
			s.place(["@boulder", "@boulder:rose", "@boulder:dark"][i % 3], Vector3(x, -0.5, z), s.rng.randf() * TAU, s.rng.randf_range(0.8, 1.4))
			if i % 4 == 0:
				s.place("@fallen_log", Vector3(side * (15.0 + s.rng.randf() * 1.5), 0.1, z + 1.5), s.rng.randf_range(-0.7, 0.7) + (0.0 if side > 0.0 else PI), s.rng.randf_range(1.2, 1.9))
			if i % 3 == 2:
				s.place(["@boulder", "@mossy_rock"][i % 2], Vector3(side * (18.5 + s.rng.randf() * 3.0), -0.9, z), s.rng.randf() * TAU, 1.0)
	for p: Vector3 in [Vector3(-12.6, 0, -15.0), Vector3(12.8, 0, 14.0)]:
		s.place("@fallen_log", p, 1.4)
	_trikuta(s, Vector3(0, -14.0, -330.0), 1.0, 14)
	return {"wind": 0.6, "fog": 0.0014}


static func _sky_chariot(s: WorldStage) -> Dictionary:
	_soil(s, Color(0.86, 0.92, 0.93), Color(0.12, 0.44, 0.50), Color(0.9, 0.9, 0.9), {"style": 4, "line_color": Color(0.93, 0.66, 0.2), "shine": 0.8})
	s.build_ground(40.0, true)
	var hull := WorldMesh.new()
	hull.paint(WorldProps.GOLD, P.PLAIN, 1.0)
	hull.lathe(Vector3.ZERO, PackedVector2Array([Vector2(0, -15), Vector2(12, -13.5), Vector2(25, -8.5), Vector2(34, -3.4), Vector2(37.2, -0.7), Vector2(37.8, -0.05), Vector2(36.9, 0.02)]), 48)
	for i in 24:
		var a := TAU * i / 24.0
		var dir := Vector3(cos(a), 0, sin(a))
		var side := Vector3(-sin(a), 0, cos(a)) * 5.2
		hull.paint([WorldProps.CORAL, WorldProps.WHITE][i % 2], P.PLAIN, 0.1)
		var n := (dir - Vector3.UP * 0.5).normalized()
		hull.tri(dir * 37.4 + Vector3(0, -4.4, 0) - side, dir * 37.4 + Vector3(0, -4.4, 0) + side, dir * 40.6 + Vector3(0, -0.6, 0), n, n, n)
		hull.tri(dir * 37.3 + Vector3(0, -4.4, 0) - side, dir * 37.3 + Vector3(0, -4.4, 0) + side, dir * 40.5 + Vector3(0, -0.6, 0), -n, -n, -n)
	var made := ArrayMesh.new()
	hull.commit(made, s.props.solid)
	s.mesh_node("Hull", made)
	for i in 45:
		var a := TAU * i / 45.0
		var out := Vector3(cos(a), 0, sin(a))
		s.place("@courtyard_wall", out * 36.4, atan2(out.x, out.z), 1.2, Color.WHITE, false)
		if i % 5 == 0:
			s.place("flagpole:2", out * 35.4, a, 0.95)
	s.place("vimana_house:1", Vector3(0, 0, -28.0), 0.0, 1.0)
	s.place("vimana_house:0", Vector3(-15.5, 0, -25.0), 0.5, 0.85)
	s.place("vimana_house:0", Vector3(15.5, 0, -25.0), -0.5, 0.85)
	s.place("@grove_pavilion", Vector3(-27.5, 0, -8.0), 1.2)
	s.place("@grove_pavilion", Vector3(27.5, 0, -8.0), -1.2)
	for side: float in [-1.0, 1.0]:
		for i in 4:
			s.place("lampstand", Vector3(side * (8.0 + i * 1.6), 0, -19.5 + i * 2.4))
		s.place("mat:1", Vector3(side * 5.0, 0, -18.5))
		s.place("mat:1", Vector3(side * 13.6, 0, -2.0))
		s.place("@ritual_vessel", Vector3(side * 5.5, 0, -22.5), 0.0, 1.3)
	s.shore_dist = -4000.0
	s.water({"flow": Vector2(0.4, 1.0), "surf": 0.0, "swell": 1.0, "ripple": 1.4, "shallow": Color(0.06, 0.36, 0.48), "deep": Color(0.05, 0.28, 0.44)}, -95.0, 900.0)
	for i in 46:
		var a := s.rng.randf() * TAU
		var r := s.rng.randf_range(70.0, 200.0)
		s.place("puff:%d" % (i % 3), Vector3(cos(a) * r, s.rng.randf_range(-48.0, 16.0), sin(a) * r), s.rng.randf() * TAU, s.rng.randf_range(1.4, 3.8), Color.WHITE, false)
	return {"drift": 14.0, "fog": 0.0012, "aloft": true, "wind": 0.8}


# --- rites and villages -------------------------------------------------------------------------

static func _sacrifice_ground(s: WorldStage) -> Dictionary:
	s.hills = 8.0
	s.shore_dist = 46.0
	s.river_width = 50.0
	_green_soil(s, {"clearing": 26.0, "path": 0.0})
	s.build_ground()
	s.ridge(230.0, 12.0, 40.0, Color(0.42, 0.48, 0.38))
	s.water({"flow": Vector2(0.8, 0.0), "surf": 0.1})
	s.place("eagle_altar", Vector3(0, 0, -19.0), 0.0, 1.1)
	s.box(Transform3D(Basis.IDENTITY, Vector3(0, 0, -19.0)), Vector3(15.6, 0.85, 4.4))
	s.light(Vector3(0, 3.0, -18.5), Color(1.0, 0.56, 0.2), 4.0, 18.0)
	# Twenty-one posts.
	for i in 21:
		s.place("yupa:%d" % (i % 3), Vector3((i - 10) * 1.62, 0, -29.5))
	s.place("shed", Vector3(-25.0, 0, -8.0), 1.35, 1.0)
	s.place("@wedding_mandapa", Vector3(26.0, 0, -8.0), -1.35, 1.1)
	s.place("@hermitage_pavilion", Vector3(-24.0, 0, 16.0), 2.1, 1.1)
	for side: float in [-1.0, 1.0]:
		for i in 4:
			s.place("mat", Vector3(side * (4.0 + i * 1.9), 0, -13.4), 0.0, 1.0)
			s.place(["@water_pot", "@ritual_vessel"][i % 2], Vector3(side * (10.2 + i * 0.75), 0, -15.4), i, 1.1)
		s.place("flagpole:0", Vector3(side * 19.0, 0, -28.0), 0.0, 1.05)
		s.place("flagpole:1", Vector3(side * 15.5, 0, 10.0), 0.0, 0.9)
		s.place("@firewood", Vector3(side * 12.6, 0, -18.5), side)
		s.place("torana:2", Vector3(side * 40.0, 0, 3.0), side * PI * 0.5, 0.9)
		s.place("@fire_altar", Vector3(side * 17.0, 0, -14.0), 0.0, 1.5)
		s.place("@banner", Vector3(side * 11.5, 0, -24.5), 0.0, 1.6)
	for i in 4:
		s.place("bunting:%d" % (i % 2), Vector3((i - 1.5) * 9.4, 0.6, -32.5), 0.0, 1.15)
	s.scatter(["@fruit_tree", "@shade_tree", "@flowering_tree:pink"], 7, 24.0, 37.0, 7.0)
	s.scatter(["@fruit_tree", "@slender_tree", "@flowering_tree:pink"], 26, 42.0, 70.0, 6.0)
	s.scatter(FAR_GREEN, 110, 66.0, 160.0, 3.8, Vector2(1.1, 1.7))
	s.scatter(["@grass_clump"], 420, 18.0, 42.0, 0.0, Vector2(0.6, 1.1), 0.1, false)
	s.scatter(["@shrub", "@flower_hedge"], 20, 24.0, 44.0, 3.0, Vector2(0.8, 1.2), 0.1, false)
	return {"smoke": Vector3(0, 2.4, -19.0), "embers": Vector3(0, 1.0, -19.0)}


static func _cremation_ground(s: WorldStage) -> Dictionary:
	s.hills = 7.0
	s.shore_dist = 28.0
	s.river_width = 60.0
	_soil(s, Color(0.50, 0.53, 0.30), Color(0.60, 0.56, 0.38), Color(0.78, 0.67, 0.53), {"clearing": 22.0})
	s.build_ground()
	s.ridge(230.0, 14.0, 42.0, Color(0.44, 0.46, 0.44))
	s.water({"flow": Vector2(0.5, 0.0), "surf": 0.08, "shallow": Color(0.36, 0.52, 0.50), "deep": Color(0.10, 0.24, 0.32)})
	s.place("pyre", Vector3(0, 0, -17.0))
	s.box(Transform3D(Basis.IDENTITY, Vector3(0, 0, -17.0)), Vector3(4.4, 1.8, 2.8))
	for i in 6:
		s.place("fire", Vector3(-1.7 + (i % 3) * 1.7, 0.25, -15.75 if i < 3 else -18.25), 0.0, 0.8 + 0.12 * (i % 3))
	s.light(Vector3(0, 2.4, -15.0), Color(1.0, 0.5, 0.18), 3.2, 16.0)
	s.place("@fallen_log", Vector3(-8.0, 0, -18.5), 0.4)
	s.place("@firewood", Vector3(5.6, 0, -18.6), 0.9)
	s.place("@firewood", Vector3(6.6, 0, -17.2), -0.3)
	for side: float in [-1.0, 1.0]:
		s.place("lampstand", Vector3(side * 4.2, 0, -14.6))
		s.place("flagpole:2", Vector3(side * 9.0, 0, -21.5), 0.0, 0.7)
		for i in 3:
			s.place("@water_pot", Vector3(side * (3.4 + i * 0.7), 0, -19.6), i)
			s.place("mat", Vector3(side * (13.5 + i * 1.5), 0, -9.0 + i * 2.5), 0.4)
	s.place("dead_tree", Vector3(-18.0, 0, -15.0), 0.6, 1.25)
	s.place("@fruit_tree", Vector3(19.0, 0, -13.0), 1.0, 1.1)
	s.scatter(["@boulder"], 14, 15.0, 36.0, 3.0, Vector2(0.4, 0.9))
	_river_life(s, 14)
	s.scatter(["dead_tree:0", "dead_tree:1", "@fruit_tree", "@banyan:deep"], 13, 20.0, 37.0, 6.0)
	s.scatter(["@fruit_tree", "@banyan:deep", "@slender_tree"], 26, 41.0, 70.0, 6.0)
	s.scatter(FAR_GREEN, 110, 66.0, 160.0, 3.8, Vector2(1.1, 1.7))
	_meadow(s, 900, true)
	return {"smoke": Vector3(0, 2.0, -17.0), "embers": Vector3(0, 1.0, -17.0), "saturation": 0.86}


static func _nandigrama(s: WorldStage) -> Dictionary:
	s.hills = 6.0
	s.vista_half = 7.0
	_green_soil(s, {"clearing": 12.0, "path": 3.4})
	s.build_ground()
	s.ridge(260.0, 8.0, 26.0, Color(0.44, 0.50, 0.40))
	# The pavilion where Bharata kept Rama's sandals (Ayodhya 115). The sandals themselves come with the scene.
	s.place("@nandigrama_pavilion", Vector3(0, 0, -20.5), 0.0, 1.35)
	for side: float in [-1.0, 1.0]:
		s.place("lampstand", Vector3(side * 3.4, 0, -13.9))
		s.light(Vector3(side * 3.4, 2.3, -13.9), Color(1.0, 0.62, 0.26), 1.6, 9.0)
		s.place("flagpole:0", Vector3(side * 6.8, 0, -17.0), 0.0, 0.9)
		s.place("@ritual_vessel", Vector3(side * 2.4, 0, -14.0))
		for i in 3:
			s.place("mat", Vector3(side * (3.0 + i * 1.6), 0, -12.6))
	s.place("@leaf_hut", Vector3(-17.5, 0, -14.5), 0.85)
	s.place("@shabari_hut", Vector3(18.5, 0, -13.5), -0.95)
	s.place("@shabari_hut", Vector3(-25.0, 0, 3.0), 1.5)
	s.place("@chitrakuta_shelter", Vector3(25.0, 0, 5.0), -1.6)
	s.place("@leaf_hut", Vector3(-19.0, 0, 19.0), 2.4)
	s.place("@shabari_hut", Vector3(17.0, 0, 22.0), PI + 0.7)
	for i in 14:
		var a := s.rng.randf_range(0.1, 0.9) * TAU
		var p := Vector3(cos(a), 0, sin(a)) * s.rng.randf_range(41.0, 60.0)
		p.y = s.height(p.x, p.z)
		s.place(["@leaf_hut", "@shabari_hut"][i % 2], p, WorldStage.inward(p))
	for p: Vector3 in [Vector3(-13.5, 0, -19.5), Vector3(13.6, 0, -18.5), Vector3(28.0, 0, -8.0), Vector3(-29.0, 0, -6.0)]:
		s.place("plantain", p, p.x)
	s.place("bark_line", Vector3(-22.5, 0, -5.5), 1.2)
	s.place("@well", Vector3(-15.5, 0, 8.5), 0.6)
	s.place("@wooden_cart", Vector3(18.0, 0, 13.0), 2.4)
	_row(s, "@fence", Vector3(13.0, 0, -22.5), Vector3(22.0, 0, -22.5), 4, 0.0, 1.2)
	_row(s, "@fence", Vector3(-22.0, 0, -22.5), Vector3(-13.0, 0, -22.5), 4, 0.0, 1.2)
	s.place("@firewood", Vector3(15.0, 0, -9.5), 0.4)
	s.scatter(["@fruit_tree", "@fruit_tree", "@flowering_tree:white"], 10, 20.0, 37.0, 6.5)
	s.scatter(["@fruit_tree", "@slender_tree"], 24, 42.0, 70.0, 6.5)
	s.scatter(FAR_GREEN, 100, 66.0, 160.0, 3.8, Vector2(1.1, 1.7))
	s.scatter(["@shrub"], 24, 16.0, 40.0, 2.4, Vector2(0.8, 1.2), 0.08, false)
	_meadow(s, 1100)
	return {"fireflies": true}


# --- cities -------------------------------------------------------------------------------------

static func _city(s: WorldStage) -> Dictionary:
	s.hills = 3.0
	s.vista_half = 11.0
	_soil(s, Color(0.80, 0.66, 0.47), Color(0.74, 0.60, 0.42), Color(0.86, 0.77, 0.62), {"style": 1, "road_half": 11.0, "line_color": Color(0.70, 0.30, 0.18)})
	s.build_ground()
	s.ridge(280.0, 10.0, 30.0, Color(0.46, 0.56, 0.42))
	# The palace closes the highway; the city gate stands at the other end.
	s.place("@ayodhya_palace", Vector3(0, 0, -62.0), 0.0, 2.3, Color.WHITE, false)
	s.place("@ayodhya_gate", Vector3(0, 0, 48.0), PI, 1.5, Color.WHITE, false)
	for i in 5:
		var z := -29.0 + i * 13.0
		for side: float in [-1.0, 1.0]:
			var p := Vector3(side * (26.0 if absf(z) < 22.0 else 21.5), 0, z)
			_town_house(s, p, -side * PI * 0.5, 1.1, i * 2 + int(side > 0.0), true)
	for i in 34:
		var a := TAU * i / 34.0
		var p := Vector3(cos(a), 0, sin(a)) * (47.0 + 9.0 * (i % 2))
		if absf(p.x) < 21.0:
			continue
		_town_house(s, p, WorldStage.inward(p), 1.2, i, false)
	for i in 5:
		for side: float in [-1.0, 1.0]:
			_town_house(s, Vector3(side * 29.0, 0, -52.0 - i * 12.0), -side * PI * 0.5, 1.4, i + 3, false)
	_row(s, "citywall", Vector3(-95.0, 0, 86.0), Vector3(95.0, 0, 86.0), 20, PI)
	for side: float in [-1.0, 1.0]:
		_row(s, "citywall", Vector3(side * 96.0, 0, -85.0), Vector3(side * 96.0, 0, 85.0), 18, -side * PI * 0.5)
		for z: float in [-21.5, -14.5, 11.5]:
			_market(s, Vector3(side * 15.4, 0, z), -side * PI * 0.5, int(z))
		for i in 5:
			s.place(["@banner", "flagpole:0"][i % 2], Vector3(side * 12.4, 0, -31.0 + i * 15.0 + 1.5), -side * PI * 0.5 if i % 2 == 0 else 0.0, 1.7 if i % 2 == 0 else 0.95)
			s.place("@ritual_vessel", Vector3(side * 12.3, 0, -26.0 + i * 13.0), i, 1.2)
		for z: float in [-7.0, 5.0, 26.0]:
			s.place("@fruit_tree", Vector3(side * 17.0, 0, z), z, 0.72)
	s.place("@well", Vector3(-18.5, 0, 0.0), PI * 0.5, 1.1)
	s.place("@wooden_cart", Vector3(17.6, 0, 1.0), 2.6)
	s.place("@wooden_cart", Vector3(-15.0, 0, 18.5), 0.5)
	s.scatter(["@fruit_tree", "@palm", "@ashoka_tree", "@shade_tree"], 22, 40.0, 92.0, 6.5)
	s.scatter(FAR_GREEN, 80, 105.0, 190.0, 4.0, Vector2(1.1, 1.7))
	return {"petals": Color(1.0, 0.72, 0.30)}


## A town house put together from the wall, door, window, balcony and roof models. Faces +Z.
static func _town_house(s: WorldStage, at: Vector3, yaw: float, size: float, kind: int, fine: bool) -> void:
	var frame := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at)
	var floors := 2 + kind % 2
	var tint: Color = [Color.WHITE, Color(1.0, 0.90, 0.80), Color(1.0, 0.95, 0.84), Color(0.98, 0.84, 0.72)][kind % 4]
	var put := func(key: String, p: Vector3, turn: float, grow := Vector3.ONE) -> void:
		s.put(key, frame * Transform3D(Basis(Vector3.UP, turn).scaled_local(grow), p), tint, false)
	for f in floors:
		var y := f * 3.0
		for side: float in [-1.0, 1.0]:
			put.call("@plaster_wall", Vector3(side * 3.0, y, 1.5), side * PI * 0.5)
			put.call("@plaster_wall", Vector3(side * 3.0, y, -1.5), side * PI * 0.5)
			put.call("@plaster_wall", Vector3(side * 1.5, y, -3.0), PI)
			put.call("@plaster_wall", Vector3(side * 1.5, y, 3.0), 0.0)
			if fine and f > 0:
				put.call("@window_lattice", Vector3(side * 1.5, y + 0.55, 3.14), 0.0, Vector3(0.8, 0.9, 0.8))
	if fine:
		put.call("@door_frame", Vector3(0, 0, 3.2), 0.0, Vector3(1.0, 0.95, 1.0))
		put.call("@balcony", Vector3(0, 2.95, 4.0), 0.0, Vector3(1.35, 0.8, 0.95))
	put.call("@tiled_roof", Vector3(0, floors * 3.0, 0), 0.0 if kind % 3 else PI * 0.5, Vector3(1.6, 1.3, 1.7) if kind % 3 else Vector3(1.6, 1.3, 1.75))
	if at.length() < WorldStage.PLAY_RADIUS + 5.0:
		s.box(frame, Vector3(6.4, floors * 3.0, 6.6))


static func _market(s: WorldStage, at: Vector3, yaw: float, kind: int) -> void:
	var turn := Basis(Vector3.UP, yaw)
	s.place("@market_awning", at, yaw)
	s.place("@market_table", at + turn * Vector3(-0.9, 0, 0.2), yaw)
	s.place("@market_table", at + turn * Vector3(0.9, 0, 0.2), yaw)
	s.place("@fruit_tray", at + turn * Vector3(-1.1, 0.9, 0.2), yaw, 1.3)
	s.place("@fruit_tray", at + turn * Vector3(1.1, 0.9, 0.2), yaw + 1.0, 1.3)
	s.place("@basket", at + turn * Vector3(0.45, 0.9, 0.2), yaw, 0.7)
	for i in 3:
		s.place(["@rice_sack", "@basket", "@water_pot"][absi(kind + i) % 3], at + turn * Vector3(-1.5 + i * 1.5, 0, -1.0), yaw + i, 1.2)


static func _lanka_wall(s: WorldStage, from: Vector3, to: Vector3, count: int, size: float) -> void:
	_row(s, "@lanka_rampart:gilt", from, to, count, 0.0, size)


## White many-storeyed mansion of Lanka with a gold dome (Sundara 2 has white mansions within a golden wall).
static func _lanka_mansion(s: WorldStage, at: Vector3, yaw: float, size: float, kind: int, fine: bool) -> void:
	var frame := Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), at)
	var floors := 2 + kind % 2
	for f in floors:
		var w := 1.0 - f * 0.12
		for side: float in [-1.0, 1.0]:
			for q in 4:
				var a := q * PI * 0.5
				var out := Basis(Vector3.UP, a)
				var p := out * (Vector3(side * 1.5, 0, 3.0) * w) + Vector3(0, f * 3.0, 0)
				s.put("@plaster_wall", frame * Transform3D(out.scaled_local(Vector3(w, 1, 1)), p), Color(1.0, 0.98, 0.95), false)
		if fine:
			s.put("@balcony", frame * Transform3D(Basis.from_scale(Vector3(1.35 * w, 0.8, 0.8)), Vector3(0, f * 3.0 + 2.95, 3.0 * w + 0.6)), Color.WHITE, false)
			s.put("@window_lattice", frame * Transform3D(Basis.from_scale(Vector3(0.8, 0.9, 0.8)), Vector3(1.4 * w, f * 3.0 + 0.55, 3.0 * w + 0.14)), Color.WHITE, false)
			s.put("@window_lattice", frame * Transform3D(Basis.from_scale(Vector3(0.8, 0.9, 0.8)), Vector3(-1.4 * w, f * 3.0 + 0.55, 3.0 * w + 0.14)), Color.WHITE, false)
	s.put("@palace_dome", frame * Transform3D(Basis.from_scale(Vector3(0.62, 0.62, 0.62)), Vector3(0, floors * 3.0, 0)), Color.WHITE, false)
	if at.length() < WorldStage.PLAY_RADIUS + 5.0:
		s.box(frame, Vector3(6.6, floors * 3.0, 6.8))


static func _lanka_city(s: WorldStage) -> Dictionary:
	s.hills = 4.0
	s.vista_half = 11.0
	_soil(s, Color(0.42, 0.52, 0.22), Color(0.52, 0.52, 0.28), Color(0.90, 0.88, 0.83), {"style": 1, "road_half": 11.0, "line_color": Color(0.93, 0.66, 0.2)})
	s.build_ground()
	s.ridge(300.0, 40.0, 110.0, Color(0.40, 0.48, 0.38), Vector2(0, -1), 0.8)
	_trikuta(s, Vector3(0, 0, -150.0), 1.35, 13)
	s.place("@lanka_gate:gilt", Vector3(0, 0, -42.0), 0.0, 1.4, Color.WHITE, false)
	for side: float in [-1.0, 1.0]:
		for i in 4:
			var z := -28.0 + i * 17.5
			_lanka_mansion(s, Vector3(side * 26.0 if absf(z) < 18.0 else side * 21.5, 0, z), -side * PI * 0.5, 1.12, i + int(side > 0.0), true)
			s.place("lampstand", Vector3(side * 13.0, 0, -29.0 + i * 12.0), 0.0, 1.4)
			s.place("flagpole:%d" % (1 if i % 2 == 0 else 2), Vector3(side * 12.8, 0, -23.0 + i * 12.0), 0.0, 1.0)
		_lanka_wall(s, Vector3(side * 15.5, 0, -43.0), Vector3(side * 73.0, 0, -43.0), 8, 1.4)
		s.place("@lanka_tower:gilt", Vector3(side * 45.0, 0, -42.6), 0.0, 1.35, Color.WHITE, false)
		s.place("@lanka_tower:gilt", Vector3(side * 78.0, 0, -42.6), 0.0, 1.35, Color.WHITE, false)
		s.light(Vector3(side * 13.0, 3.2, -17.0), Color(1.0, 0.76, 0.48), 2.0, 12.0)
		s.light(Vector3(side * 13.0, 3.2, 7.0), Color(1.0, 0.76, 0.48), 2.0, 12.0)
	for i in 22:
		var a := PI * (0.02 + 0.96 * i / 21.0)
		var p := Vector3(cos(a), 0, sin(a)) * (48.0 + 9.0 * (i % 2))
		if absf(p.x) < 14.0:
			continue
		_lanka_mansion(s, p, WorldStage.inward(p), 1.35, i, false)
	s.place("@garden_pond", Vector3(-19.0, 0.25, 1.0), 0.0, 0.8)
	s.reserve(Vector3(-19.0, 0, 1.0), 4.0)
	s.scatter(["@flowering_tree:yellow", "@palm", "@palm", "@ashoka_tree"], 11, 17.0, 36.0, 5.5, Vector2(0.75, 0.95))
	s.scatter(["@flowering_tree:yellow", "@palm", "@ashoka_tree"], 18, 46.0, 80.0, 6.0)
	return {"petals": Color(1.0, 0.8, 0.45), "fog": 0.0016}


static func _ashoka_grove(s: WorldStage) -> Dictionary:
	s.hills = 8.0
	_green_soil(s)
	s.build_ground()
	s.peaks(210.0, 1.9, 9)
	s.place("chaitya", Vector3(-17.0, 0, -70.0), 0.22, 1.0)
	# The tall shimshapa on its platform, where Sita sits (Sundara 14 and 15).
	var trunk := Vector3(8.5, 0, -17.5)
	s.place("@shimshapa_tree", trunk + Vector3.UP * 0.55, 0.6, 1.5)
	s.place("terrace_ring", trunk)
	s.cylinder(Transform3D(Basis.IDENTITY, trunk), 2.7, 0.7)
	s.cylinder(Transform3D(Basis.IDENTITY, trunk), 3.6, 0.35)
	s.reserve(trunk, 7.0)
	s.reserve(Vector3(-9.0, 0, -28.0), 6.0)
	s.reserve(Vector3(-12.0, 0, -42.0), 8.0)
	var pond := Vector3(-19.5, 0.3, -7.0)
	s.place("@garden_pond", pond, 0.0, 1.15)
	s.reserve(pond, 6.0)
	s.place("swan", pond + Vector3(1.2, 0.1, 0.6), 0.8)
	s.place("@grove_pavilion", Vector3(-20.5, 0, -24.5), 0.65, 1.05)
	s.reserve(Vector3(-20.5, 0, -24.5), 5.5)
	for i in 5:
		s.place("@garden_wall", Vector3(25.5 + (i % 2) * 0.2, 0, -17.0 + i * 5.7), -PI * 0.5, 1.05)
	for i in 4:
		s.place("@garden_wall", Vector3(-31.0, 0, 3.0 + i * 5.7), PI * 0.5, 1.05)
	for p: Vector3 in [Vector3(-2.0, 0, -23.0), Vector3(19.0, 0, -6.0)]:
		s.place("lampstand", p, 0.0, 1.2)
	s.light(Vector3(-2.0, 2.8, -23.0), Color(1.0, 0.76, 0.48), 1.8, 11.0)
	var kinds: Array[String] = ["@ashoka_tree", "@ashoka_tree", "@ashoka_tree:yellow", "@flowering_tree:white", "@fruit_tree"]
	s.scatter(kinds, 23, 16.0, 37.0, 5.4, Vector2(0.85, 1.1), 0.08)
	s.scatter(kinds, 36, 40.0, 66.0, 5.6, Vector2(0.95, 1.25), 0.08)
	s.scatter(["@ashoka_tree_far", "@ashoka_tree_far:yellow", "@fruit_tree_far"], 120, 62.0, 140.0, 3.6, Vector2(1.1, 1.6))
	s.scatter(["@flower_hedge", "@flower_hedge", "@shrub"], 46, 14.0, 42.0, 2.2, Vector2(0.8, 1.2), 0.08, false)
	_meadow(s, 1300)
	return {"fireflies": true, "petals": Color(1.0, 0.42, 0.14)}


static func _battlefield(s: WorldStage) -> Dictionary:
	s.hills = 5.0
	s.vista_half = 16.0
	_soil(s, Color(0.62, 0.50, 0.33), Color(0.52, 0.50, 0.28), Color(0.74, 0.56, 0.39), {"clearing": 26.0})
	s.build_ground()
	s.ridge(270.0, 26.0, 80.0, Color(0.46, 0.46, 0.40), Vector2(0, -1), 0.75)
	_lanka_wall(s, Vector3(-19.0, 0.4, -74.0), Vector3(-117.0, 0.4, -74.0), 10, 1.8)
	_lanka_wall(s, Vector3(19.0, 0.4, -74.0), Vector3(29.8, 0.4, -74.0), 2, 1.8)
	s.place("@wall_breach:gilt", Vector3(43.5, 0.4, -74.0), 0.0, 1.8, Color.WHITE, false)
	_lanka_wall(s, Vector3(57.0, 0.4, -74.0), Vector3(111.0, 0.4, -74.0), 6, 1.8)
	s.place("@lanka_gate:gilt", Vector3(0, 0.3, -72.5), 0.0, 1.8, Color.WHITE, false)
	for x: float in [-60.0, 30.0, 62.0, -100.0, 100.0]:
		s.place("@lanka_tower:gilt", Vector3(x, 0.2, -73.5), 0.0, 1.7, Color.WHITE, false)
	_trikuta(s, Vector3(0, 0, -215.0), 1.5, 14)
	for p: Vector3 in [Vector3(-28.0, 0, -9.0), Vector3(25.0, 0, 18.0), Vector3(4.6, 0, -29.0)]:
		s.place("chariot_wreck", p, p.x * 0.7, 1.05)
		s.place("@broken_wheel", p + Vector3(2.6, 0.12, 1.4), p.x, 1.8, Color.WHITE, false)
	s.place("@crater", Vector3(24.0, -0.55, -14.0), 0.0, 0.72)
	s.reserve(Vector3(24.0, 0, -14.0), 6.0)
	s.place("@crater", Vector3(-26.0, -0.55, 6.0), 1.0, 0.66)
	s.reserve(Vector3(-26.0, 0, 6.0), 6.0)
	for p: Vector3 in [Vector3(-17.0, 0, -29.5), Vector3(12.5, 0, -25.5), Vector3(41.0, 0, -66.0), Vector3(49.0, 0, -64.0)]:
		s.place("@wall_rubble", p, p.x, 1.0 if p.z > -40.0 else 2.2)
	for p: Vector3 in [Vector3(-27.0, 0, -32.0), Vector3(-24.0, 0, -66.0), Vector3(30.0, 0, -64.0)]:
		s.place("@siege_ladder", p, 0.3, 1.2 if p.z > -40.0 else 2.0)
	# The vanara lines, on the side away from the city.
	for v: Array in [[Vector3(-13.0, 0, 29.0), 2.8], [Vector3(2.0, 0, 32.0), PI], [Vector3(-26.0, 0, 22.0), 2.2], [Vector3(26.0, 0, 27.0), -2.4]]:
		s.place("@camp_shelter", v[0], v[1], 0.95)
	s.place("@war_drum", Vector3(-6.5, 0, 26.5), 0.4, 1.3)
	s.place("@war_drum", Vector3(-4.9, 0, 27.0), -0.2, 1.3)
	s.scatter(["chariot_wreck"], 7, 42.0, 66.0, 8.0)
	s.scatter(["arrows:0", "arrows:1", "arrows:2"], 70, 7.0, 46.0, 1.4, Vector2(0.9, 1.2), 0.05, false)
	s.scatter(["shield:0"], 26, 7.0, 42.0, 2.0, Vector2(0.9, 1.1), 0.05, false)
	s.scatter(["@boulder", "@boulder:rose", "@boulder:dark"], 22, 15.0, 60.0, 3.6, Vector2(0.4, 0.9), 0.1)
	s.scatter(["@fallen_log", "@tree_stump"], 12, 16.0, 60.0, 5.0)
	s.scatter(["dead_tree:0", "dead_tree:1"], 9, 24.0, 62.0, 6.0)
	s.scatter(["flagpole:3", "flagpole:0"], 12, 18.0, 58.0, 5.0, Vector2(0.55, 0.8))
	s.scatter(FAR_GREEN, 50, 76.0, 150.0, 4.5, Vector2(1.0, 1.5))
	for p: Vector3 in [Vector3(-24.0, 0, -24.0), Vector3(30.0, 0, -4.0)]:
		s.place("@firewood", p)
		s.place("fire", p + Vector3(0, 0.15, 0), 0.0, 1.1)
		s.light(p + Vector3(0, 1.6, 0), Color(1.0, 0.66, 0.36), 2.4, 12.0)
	_meadow(s, 800, true)
	return {"smoke": Vector3(-24.0, 1.0, -24.0), "embers": Vector3(-24.0, 0.5, -24.0), "night_lift": 1.3, "fog": 0.0024, "tone": Color(1.0, 0.96, 0.92), "haze": true}


# --- interiors ----------------------------------------------------------------------------------

## Outer walls and ceiling of a great room: wall and doorway models around a circle, under a beamed roof.
static func _shell(s: WorldStage, doors: String, look: String, beam: Color, roof_height: float, drape: int) -> void:
	var r := 39.2
	var size := roof_height / 3.0
	var bays := int(TAU * (r + 0.4) / (3.0 * size))
	bays += bays % 2
	var wide := 2.0 * (r + 0.4) * tan(PI / bays) / (3.0 * size)
	for i in bays:
		var a := TAU * (i + 0.5) / bays + PI * 0.5
		var out := Vector3(cos(a), 0, sin(a))
		var yaw := atan2(-out.x, -out.z)
		var turn := Basis(Vector3.UP, yaw)
		if i % 2 == 1:
			s.put("@plaster_wall" + look, Transform3D(turn.scaled_local(Vector3(wide, 1.0, 1.0) * size), out * r), Color.WHITE, false)
			s.put("@window_lattice", Transform3D(turn.scaled_local(Vector3(0.92, 0.82, 0.7) * size), out * (r - 0.62) + Vector3.UP * size * 0.72), Color.WHITE, false)
		else:
			# A doorway: two half-widths of wall, a painted head above, and the carved frame.
			for side: float in [-1.0, 1.0]:
				s.put("@plaster_wall" + look, Transform3D(turn.scaled_local(Vector3(wide * 0.17, 1.0, 1.0) * size), out * r + turn * Vector3(side * wide * size * 1.25, 0, 0)), Color.WHITE, false)
			var tall := 0.98 if doors == "@door_frame" else 0.55
			s.put(doors, Transform3D(turn.scaled_local(Vector3(wide * (0.86 if doors == "@door_frame" else 0.5), tall, 0.8) * size), out * (r - 0.1)), Color.WHITE, false)
			if doors == "@door_frame":
				s.place("curtain:%d" % drape, out * (r - 0.55), yaw, minf(1.05, size * 0.36))
	var m := WorldMesh.new()
	var trim := WorldProps.GOLD
	m.paint(beam.lightened(0.3), P.WOOD, 0.0, 0.3)
	for i in 24:
		var a0 := TAU * i / 24.0
		var a1 := TAU * (i + 1) / 24.0
		m.tri(Vector3(0, roof_height, 0), Vector3(cos(a0), 0, sin(a0)) * 42.0 + Vector3.UP * roof_height, Vector3(cos(a1), 0, sin(a1)) * 42.0 + Vector3.UP * roof_height, Vector3.DOWN, Vector3.DOWN, Vector3.DOWN)
	for i in 17:
		var o := (i - 8) * 4.7
		var reach := sqrt(maxf(0.0, 39.0 * 39.0 - o * o))
		m.paint(beam.lightened(0.16), P.WOOD, 0.0, 0.25)
		m.box(Vector3(0, roof_height - 0.42, o), Vector3(reach * 2.0, 0.42, 0.42))
		m.box(Vector3(o, roof_height - 0.36, 0), Vector3(0.34, 0.34, reach * 2.0))
		m.paint(trim, P.PLAIN, 1.0)
		m.box(Vector3(0, roof_height - 0.5, o), Vector3(reach * 2.0, 0.09, 0.24))
	var made := ArrayMesh.new()
	m.commit(made, s.props.solid)
	var node := s.mesh_node("Shell", made)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Four rows of columns with a beam over each; carved arches join the inner rows.
static func _pillars(s: WorldStage, keys: Array[String], h: float, tone: Color) -> void:
	var m := WorldMesh.new()
	for x: float in [-26.0, -15.0, 15.0, 26.0]:
		var reach := sqrt(37.0 * 37.0 - x * x)
		var n := int(reach * 2.0 / 7.6)
		for i in n:
			var z := (i - (n - 1) * 0.5) * 7.6
			var key := keys[(i + int(absf(x))) % keys.size()]
			s.place(key, Vector3(x, 0, z), 0.0, h / 3.0 if key == "@column" else 1.0)
			if absf(x) < 16.0 and i < n - 1:
				s.place("@carved_arch", Vector3(x, h - 3.0, z + 3.8), PI * 0.5, 2.12, Color.WHITE, false)
		m.paint(tone, P.WOOD)
		m.box(Vector3(x, h, 0), Vector3(1.0, 0.75, reach * 2.0))
		m.paint(WorldProps.GOLD, P.PLAIN, 1.0)
		m.box(Vector3(x, h + 0.1, 0), Vector3(1.06, 0.14, reach * 2.0))
	var made := ArrayMesh.new()
	m.commit(made, s.props.solid)
	s.mesh_node("Beams", made).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Raised seat of honour, with steps, a throne and a royal umbrella.
static func _dais(s: WorldStage, at: Vector3, stone: Color, cloth: Color, size: float) -> void:
	var m := WorldMesh.new()
	for i in 3:
		var w := 10.4 - i * 1.7
		m.paint(stone, P.PLAIN)
		m.box(Vector3(0, i * 0.3, -i * 0.55), Vector3(w, 0.3, 7.2 - i * 1.1))
		m.paint(WorldProps.GOLD, P.PLAIN, 1.0)
		m.box(Vector3(0, i * 0.3 + 0.21, -i * 0.55), Vector3(w + 0.06, 0.07, 7.26 - i * 1.1))
		m.paint(cloth, P.PLAIN)
		m.box(Vector3(0, i * 0.3 + 0.29, -i * 0.55), Vector3(2.6, 0.035, 7.32 - i * 1.1))
	var made := ArrayMesh.new()
	m.commit(made, s.props.solid)
	s.mesh_node("Dais", made).transform = Transform3D(Basis.from_scale(Vector3.ONE * size), at)
	s.box(Transform3D(Basis.IDENTITY, at), Vector3(10.4, 0.9, 7.2) * size)
	s.place("@throne", at + Vector3(0, 0.9, -1.4) * size, 0.0, 1.45 * size)
	s.place("@parasol", at + Vector3(0, 3.2, -1.9) * size, 0.0, 2.2 * size, Color.WHITE, false)


static func _runner(s: WorldStage, tone: Color, half: float, from: float, to: float) -> void:
	var m := WorldMesh.new()
	m.paint(WorldProps.GOLD, P.PLAIN, 0.4)
	m.box(Vector3(0, 0, (from + to) * 0.5), Vector3(half * 2.0 + 0.5, 0.02, to - from), 1.0, false)
	m.paint(tone, P.PLAIN)
	m.box(Vector3(0, 0, (from + to) * 0.5), Vector3(half * 2.0, 0.035, to - from + 0.1), 1.0, false)
	m.paint(WorldProps.GOLD, P.PLAIN, 0.4)
	var n := int((to - from) / 2.0)
	for i in n:
		m.box(Vector3(0, 0, from + 1.0 + i * 2.0), Vector3(0.62, 0.045, 0.62), 1.0, false)
	var made := ArrayMesh.new()
	m.commit(made, s.props.solid)
	s.mesh_node("Carpet", made).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _outside(s: WorldStage) -> void:
	s.scatter(["@ashoka_tree", "@fruit_tree", "@palm"], 30, 46.0, 62.0, 5.0)
	s.scatter(FAR_MIXED, 60, 62.0, 110.0, 4.0, Vector2(1.0, 1.5))


static func _palace_hall(s: WorldStage) -> Dictionary:
	s.hills = 3.0
	_soil(s, Color(0.80, 0.68, 0.52), Color(0.60, 0.24, 0.16), Color(0.4, 0.5, 0.2), {"style": 2, "line_color": Color(0.93, 0.70, 0.28), "shine": 0.55})
	s.build_ground(170.0)
	_shell(s, "@door_frame", "", Color(0.44, 0.25, 0.13), 10.4, 0)
	_pillars(s, ["@column"], 9.0, Color(0.56, 0.22, 0.14))
	_runner(s, Color(0.82, 0.20, 0.16), 2.2, -23.6, -10.0)
	_dais(s, Vector3(0, 0, -27.5), Color(0.96, 0.90, 0.78), Color(0.80, 0.18, 0.16), 1.0)
	for side: float in [-1.0, 1.0]:
		s.place("curtain:1", Vector3(side * 7.8, 0, -33.6), side * -0.15, 1.35, Color.WHITE, false)
		for i in 3:
			s.place("lampstand", Vector3(side * 8.2, 0, -25.0 + i * 5.6), 0.0, 1.25)
			s.place("mat:1", Vector3(side * 12.4, 0, -20.0 + i * 2.4), 0.0, 1.0)
		s.light(Vector3(side * 8.2, 3.4, -21.0), Color(1.0, 0.68, 0.32), 2.4, 17.0)
		s.light(Vector3(side * 20.0, 4.5, 8.0), Color(1.0, 0.74, 0.42), 2.0, 22.0)
		s.place("@ritual_vessel", Vector3(side * 5.9, 0, -22.4), 0.0, 1.5)
		for z: float in [-7.0, 0.8, 8.4]:
			s.place("bunting:0", Vector3(side * 15.0, 1.9, z + 0.0), PI * 0.5, 0.95, Color.WHITE, false)
	_outside(s)
	return {"indoor": true, "motes": true, "wind": 0.18}


static func _palace_chamber(s: WorldStage) -> Dictionary:
	s.hills = 3.0
	_soil(s, Color(0.86, 0.78, 0.66), Color(0.12, 0.40, 0.40), Color(0.4, 0.5, 0.2), {"style": 2, "line_color": Color(0.93, 0.70, 0.28), "shine": 0.6})
	s.build_ground(170.0)
	_shell(s, "@door_frame", ":rose", Color(0.40, 0.23, 0.13), 7.4, 3)
	var n := 16
	var ring := WorldMesh.new()
	for i in n:
		var a := TAU * (i + 0.5) / n
		var p := Vector3(cos(a), 0, sin(a)) * 21.0
		s.place("@column", p, -a, 6.4 / 3.0)
		var b := TAU * float(i) / n
		var q := Vector3(cos(b), 0, sin(b)) * 20.6
		var yaw := WorldStage.inward(q)
		ring.at(q, yaw)
		ring.paint(Color(0.50, 0.17, 0.12), P.WOOD)
		ring.box(Vector3(0, 6.4, 0), Vector3(8.5, 0.6, 0.6))
		ring.paint(WorldProps.GOLD, P.PLAIN, 1.0)
		ring.box(Vector3(0, 6.45, 0), Vector3(8.5, 0.12, 0.68))
		if i % 2 == 0:
			s.place("curtain:%d" % [0, 1, 2, 1][(i / 2) % 4], q, yaw, 1.06, Color.WHITE, false)
		elif i != 12:
			s.place("@window_lattice", q, yaw, 1.75)
		s.place("@carved_arch", q + Vector3.UP * 3.75, yaw, 2.05, Color.WHITE, false)
	var made := ArrayMesh.new()
	ring.commit(made, s.props.solid)
	s.mesh_node("Beams", made).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.place("@royal_chamber/Couch", Vector3(0, 0, -16.8), 0.0, 1.6)
	_runner(s, Color(0.22, 0.56, 0.56), 2.6, -14.8, -9.9)
	s.place("@chest", Vector3(-6.4, 0, -17.6), 0.3, 1.5)
	s.place("@chest", Vector3(14.6, 0, -11.0), -0.9, 1.5)
	for side: float in [-1.0, 1.0]:
		s.place("lampstand", Vector3(side * 3.6, 0, -17.2), 0.0, 1.05)
		s.place("lampstand", Vector3(side * 16.8, 0, 3.0), 0.0, 1.05)
		s.light(Vector3(side * 3.8, 2.8, -15.8), Color(1.0, 0.66, 0.32), 1.9, 12.0)
		s.light(Vector3(side * 15.0, 3.0, 3.0), Color(1.0, 0.70, 0.38), 2.2, 18.0)
		s.place("mat:1", Vector3(side * 5.6, 0, -13.2), 0.2 * side)
		s.place("mat:1", Vector3(side * 13.8, 0, -5.0), 0.2)
		s.place("@ritual_vessel", Vector3(side * 8.6, 0, -16.4), 0.0, 1.35)
	_outside(s)
	return {"indoor": true, "motes": true, "wind": 0.14}


static func _lanka_hall(s: WorldStage) -> Dictionary:
	s.hills = 3.0
	_soil(s, Color(0.44, 0.12, 0.22), Color(0.62, 0.80, 0.84), Color(0.4, 0.5, 0.2), {"style": 2, "line_color": Color(0.95, 0.68, 0.22), "shine": 0.95})
	s.build_ground(170.0)
	_shell(s, "@lanka_doorway:gilt", ":wine", Color(0.40, 0.16, 0.14), 12.6, 2)
	_pillars(s, ["pillar_gold", "pillar_crystal"], 11.0, Color(0.46, 0.14, 0.20))
	_runner(s, Color(0.78, 0.18, 0.32), 2.4, -23.0, -10.0)
	_dais(s, Vector3(0, 0, -27.5), Color(0.78, 0.88, 0.90), Color(0.72, 0.14, 0.26), 1.2)
	for side: float in [-1.0, 1.0]:
		s.place("curtain:2", Vector3(side * 9.0, 0, -33.4), side * -0.15, 1.7, Color.WHITE, false)
		for i in 4:
			s.place("lampstand", Vector3(side * 8.8, 0, -26.0 + i * 4.6), 0.0, 1.5)
		for i in 3:
			s.place("lampstand", Vector3(side * 20.5, 0, -12.0 + i * 12.0), 0.0, 1.5)
			s.place("mat:1", Vector3(side * 12.6, 0, -21.0 + i * 2.6), 0.0, 1.1)
		s.place("balustrade:2", Vector3(side * 21.0, 0, -22.0), side * 0.6, 0.9)
		s.light(Vector3(side * 8.8, 4.0, -20.0), Color(1.0, 0.62, 0.28), 3.4, 20.0)
		s.light(Vector3(side * 20.5, 4.6, 4.0), Color(1.0, 0.60, 0.34), 3.0, 24.0)
	_outside(s)
	return {"indoor": true, "motes": true, "wind": 0.18, "tone": Color(1.0, 0.86, 0.84)}


static func _cave(s: WorldStage) -> Dictionary:
	s.hills = 14.0
	s.shore_dist = INF
	_soil(s, Color(0.42, 0.36, 0.30), Color(0.35, 0.31, 0.27), Color(0.52, 0.44, 0.35), {"clearing": 18.0})
	s.build_ground(200.0)
	# Rock dome, open toward -Z where the light and the forest come in.
	var m := WorldMesh.new()
	m.paint(Color(0.50, 0.42, 0.35), P.ROCK)
	var rows := 20
	var cols := 84
	var grid: Array[PackedVector3Array] = []
	for i in rows + 1:
		var lat := PI * 0.5 * float(i) / rows
		var row := PackedVector3Array()
		for k in cols:
			var a := TAU * k / cols
			var dir := Vector3(cos(lat) * cos(a), sin(lat), cos(lat) * sin(a))
			var n := s.noise.get_noise_3dv(dir * 75.0) + 0.45 * s.noise.get_noise_3dv(dir * 260.0)
			# Lifts the rock into a rough arch over the mouth.
			# One width per column, or rows that disagree leave a slit of sky.
			var side := Vector3(cos(a), 0.0, sin(a))
			var rough := s.noise.get_noise_3dv(side * 75.0) + 0.45 * s.noise.get_noise_3dv(side * 260.0)
			var off := absf(angle_difference(a, -PI * 0.5)) / (0.62 + rough * 0.25)
			var arch := 11.0 * sqrt(maxf(0.0, 1.0 - off * off))
			var y := dir.y * 21.0 * (1.0 + n * 0.22) - (0.8 if i == 0 else 0.0)
			y = lerpf(arch, 22.0, clampf(y / 21.0, 0.0, 1.0)) if arch > 0.0 else y
			var out := 41.0 * maxf(1.0 + n * 0.14, 0.985)
			row.append(Vector3(dir.x * out, y, dir.z * out))
		row.append(row[0])
		grid.append(row)
	for i in rows:
		for k in cols:
			var p := [grid[i][k], grid[i][k + 1], grid[i + 1][k + 1], grid[i + 1][k]]
			for t: Array in [[p[0], p[1], p[2]], [p[0], p[2], p[3]]]:
				var n: Vector3 = (t[1] - t[0]).cross(t[2] - t[0])
				if n.length_squared() < 0.00001:
					continue
				n = n.normalized()
				if n.dot(t[0] - Vector3(0, 6, 0)) > 0.0:
					n = -n
				m.tri(t[0], t[1], t[2], n, n, n)
	var made := ArrayMesh.new()
	m.commit(made, s.props.solid)
	s.mesh_node("Dome", made).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for side: float in [-1.0, 1.0]:
		s.place("crag:0", Vector3(side * 19.0, -0.5, -36.5), side, 1.7, Color(0.82, 0.74, 0.66))
		s.place("crag:1", Vector3(side * 25.0, -0.5, -32.0), side * 2.0, 1.5, Color(0.80, 0.72, 0.64))
	for i in 26:
		var a := s.rng.randf() * TAU
		var r := s.rng.randf_range(6.0, 33.0)
		var y := 20.5 * sqrt(1.0 - pow(r / 41.0, 2.0)) + 0.6
		s.place("stalactite:%d" % (i % 3), Vector3(cos(a) * r, y, sin(a) * r), a, s.rng.randf_range(0.9, 1.5), Color.WHITE, false)
	s.vista_half = 9.0
	var pond := Vector3(-19.0, 0, -9.0)
	s.pool(pond, 5.6, {"shallow": Color(0.12, 0.42, 0.44), "deep": Color(0.03, 0.18, 0.24), "sky_tint": Color(0.35, 0.5, 0.55)})
	s.reserve(pond, 6.4)
	for i in 17:
		var a := TAU * i / 17.0
		s.place("@boulder:dark", pond + Vector3(cos(a), -0.05, sin(a)) * 5.9, a, 0.55, Color(0.8, 0.74, 0.68), false)
	for p: Vector3 in [Vector3(14.0, 0, -8.5), Vector3(15.0, 0, 11.0), Vector3(-14.5, 0, 13.0)]:
		s.reserve(p, 3.0)
		s.place("@firewood", p, p.x)
		s.place("fire", p + Vector3(0, 0.2, 0), 0.0, 0.95)
		s.light(p + Vector3(0, 2.2, 0), Color(1.0, 0.56, 0.24), 3.6, 21.0)
	s.scatter(["stalagmite:0", "stalagmite:1", "stalagmite:2"], 20, 16.0, 36.0, 3.6, Vector2(0.8, 1.6))
	s.scatter(["@boulder", "@mossy_rock", "@boulder", "@boulder"], 18, 18.0, 37.0, 3.2, Vector2(0.6, 1.1), 0.08)
	s.scatter(["@fern"], 22, 22.0, 38.0, 1.8, Vector2(0.7, 1.1), 0.1, false)
	for i in 20:
		var a := TAU * (i + 0.5) / 20.0
		if absf(angle_difference(a, -PI * 0.5)) < 0.62:
			continue
		var out := Vector3(cos(a), 0, sin(a))
		s.place("@cliff_face:cave", out * 38.6 + Vector3.DOWN * 0.4, WorldStage.inward(out), 1.15 + 0.15 * (i % 3), Color(0.86, 0.80, 0.76), false)
	for v: Array in [[Vector3(-8.0, 8.8, -33.0), 0.1], [Vector3(6.0, 9.6, -33.5), -0.1]]:
		s.place("@hanging_vines", v[0], v[1], 2.6, Color.WHITE, false)
	s.light(Vector3(0, 9.0, -30.0), Color(0.75, 0.88, 1.0), 4.5, 34.0)
	s.scatter(["@fruit_tree", "@flowering_tree:pink", "@slender_tree"], 26, 46.0, 66.0, 5.0)
	s.scatter(FAR_GREEN, 60, 64.0, 120.0, 4.0, Vector2(1.0, 1.5))
	return {"indoor": true, "motes": true, "cave": true, "wind": 0.15, "embers": Vector3(14.0, 0.5, -8.5)}
