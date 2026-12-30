class_name WorldSets
extends RefCounted
## One function per environment id. Each places its props and returns how the place should be lit.
## Landmarks stand toward -Z, the way a scene normally opens. Sources are listed in docs/ENVIRONMENTS.md.

const IDS: Array[String] = [
	"ashram", "palace_hall", "palace_chamber", "city", "forest", "forest_dark", "river", "lakeside", "mountain", "cave",
	"seashore", "ocean_sky", "causeway", "sky_chariot", "sacrifice_ground", "cremation_ground", "nandigrama",
	"lanka_city", "lanka_hall", "ashoka_grove", "battlefield"]

const P := WorldMesh.Pattern
const FLOWERING: Array[String] = ["tree_karnikara:0", "tree_kimshuka:0", "tree_kadamba:0", "tree_champaka:0", "tree_ashoka:0"]
const GREEN: Array[String] = ["tree_mango:0", "tree_mango:1", "tree_sala:0", "tree_sala:1"]
const FAR_GREEN: Array[String] = ["far_mango:0", "far_sala:0", "far_mango:1"]
const FAR_MIXED: Array[String] = ["far_mango:0", "far_sala:0", "far_karnikara:0", "far_kimshuka:0", "far_kadamba:0"]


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


static func _green_soil(s: WorldStage) -> void:
	_soil(s, Color(0.36, 0.48, 0.17), Color(0.48, 0.52, 0.21), Color(0.68, 0.54, 0.34))


static func _meadow(s: WorldStage, amount: int, dry := false) -> void:
	var kinds: Array[String] = ["grass:0", "grass:1"]
	if dry:
		kinds = ["grass:2", "grass:3"]
	s.scatter(kinds, int(amount * 1.5), 2.5, 52.0, 0.0, Vector2(0.7, 1.35), 0.12, false)
	if not dry:
		s.scatter(["flowers:0", "flowers:1", "flowers:2", "flowers:3"], amount / 8, 6.0, 40.0, 0.0, Vector2(0.9, 1.5), 0.05, false)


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
	_soil(s, Color(0.38, 0.50, 0.18), Color(0.50, 0.53, 0.22), Color(0.74, 0.58, 0.38), {"clearing": 19.0})
	s.build_ground()
	s.ridge(210.0, 14.0, 46.0, Color(0.38, 0.46, 0.34))
	s.place("altar", Vector3(-5.2, 0, -14.6))
	s.light(Vector3(-5.2, 1.8, -14.6), Color(1.0, 0.58, 0.22), 2.4, 12.0)
	s.place("hut_long", Vector3(-14.5, 0, -22.0), 0.45)
	s.place("hut_round", Vector3(11.5, 0, -22.5), -0.4)
	s.place("hut_round:1", Vector3(-22.5, 0, -6.0), 1.25)
	s.place("hut_long:1", Vector3(23.0, 0, -5.0), -1.3)
	s.place("hut_round:2", Vector3(20.0, 0, 18.0), PI + 0.9)
	s.place("bark_line", Vector3(-17.5, 0, -14.5), 0.7)
	s.place("firewood", Vector3(5.4, 0, -21.5), 0.3)
	s.place("firewood", Vector3(-4.6, 0, -20.0), 1.2)
	for i in 5:
		var a := PI * (0.12 + 0.19 * i)
		s.place("mat", Vector3(-5.2 + cos(a) * 2.6, 0.0, -14.6 - sin(a) * 2.2), a, 1.0)
	for p: Vector3 in [Vector3(-3.6, 0, -14.2), Vector3(-6.8, 0, -14.2), Vector3(8.6, 0, -19.4), Vector3(-7.2, 0, -18.9)]:
		s.place("pot", p)
	for p: Vector3 in [Vector3(-15.8, 0, -25.5), Vector3(16.8, 0, -26.0), Vector3(-27.0, 0, -10.0), Vector3(27.5, 0, 0.0), Vector3(-24.5, 0, 14.0)]:
		s.place("plantain", p, p.x)
		s.place("plantain:1", p + Vector3(1.7, 0, 0.8), p.z, 0.85)
	_woods(s, ["tree_mango:0", "tree_sala:0", "tree_champaka:0", "tree_kadamba:0", "tree_mango:1"], FAR_MIXED, 15, 90)
	s.scatter(["shrub:0", "shrub:2", "fern", "shrub:1"], 42, 16.0, 46.0, 2.4, Vector2(0.8, 1.3), 0.08, false)
	_meadow(s, 1500)
	return {"fireflies": true, "smoke": Vector3(-5.2, 1.4, -14.6), "petals": Color(0.99, 0.92, 0.72)}


static func _forest(s: WorldStage) -> Dictionary:
	s.hills = 18.0
	s.vista_half = 4.0
	_green_soil(s)
	s.build_ground()
	s.ridge(190.0, 22.0, 62.0, Color(0.36, 0.45, 0.33))
	s.place("tree_kimshuka:0", Vector3(-9.0, 0, -18.5), 0.4)
	s.place("tree_karnikara:0", Vector3(10.0, 0, -17.0), 1.4)
	s.place("bamboo", Vector3(17.5, 0, -11.0))
	s.place("bamboo:1", Vector3(-18.5, 0, -8.0), 2.0)
	var mix: Array[String] = FLOWERING.duplicate()
	mix.append_array(GREEN)
	mix.append("palm:0")
	mix.append("bamboo:1")
	_woods(s, mix, FAR_MIXED, 26, 130)
	s.scatter(["rock:0", "rock:1", "boulder:0"], 9, 15.0, 44.0, 4.0, Vector2(0.6, 1.1))
	s.scatter(["shrub:0", "shrub:1", "shrub:2", "shrub:3", "fern", "fern"], 90, 14.0, 52.0, 1.9, Vector2(0.8, 1.5), 0.08, false)
	_meadow(s, 1900)
	return {"fireflies": true, "petals": Color(1.0, 0.74, 0.42)}


static func _forest_dark(s: WorldStage) -> Dictionary:
	s.hills = 10.0
	s.vista_half = 0.0
	_soil(s, Color(0.17, 0.22, 0.12), Color(0.26, 0.23, 0.15), Color(0.34, 0.28, 0.20))
	s.build_ground()
	for p: Vector3 in [Vector3(-8.0, 0, -15.5), Vector3(7.0, 0, -18.0), Vector3(-15.0, 0, -7.0), Vector3(16.0, 0, -9.0)]:
		s.place("tree_gloom:%d" % (int(p.x) & 1), p, p.x, 1.1)
	s.place("creeper", Vector3(-0.5, 0, -16.8), 0.17, 1.35)
	s.place("creeper:1", Vector3(-12.0, 0, -11.0), 0.95, 1.1)
	s.place("creeper", Vector3(15.5, 0, -16.0), -0.5, 1.2)
	s.place("dead_tree", Vector3(12.5, 0, -14.0), 1.0, 1.2)
	s.place("dead_tree:1", Vector3(-19.0, 0, -17.0), 2.0, 1.3)
	s.scatter(["tree_gloom:0", "tree_gloom:1", "tree_gloom:2", "dead_tree:0"], 30, 16.0, 37.0, 4.6, Vector2(0.85, 1.25))
	s.scatter(["tree_gloom:0", "tree_gloom:1"], 42, 40.0, 62.0, 4.6, Vector2(1.0, 1.4))
	s.scatter(["far_gloom:0", "far_gloom:1"], 110, 60.0, 115.0, 4.0, Vector2(1.1, 1.6))
	s.scatter(["boulder:0", "boulder:1", "rock:0", "rock:1"], 14, 15.0, 42.0, 3.0, Vector2(0.6, 1.1), 0.1)
	s.scatter(["fern:0", "fern:1", "shrub:0"], 110, 9.0, 46.0, 1.6, Vector2(0.9, 1.7), 0.1, false)
	s.scatter(["grass:0", "grass:2"], 900, 6.0, 45.0, 0.0, Vector2(0.9, 1.9), 0.15, false)
	return {"fireflies": true, "shade": 0.8, "night_lift": 2.5, "fog": 0.008, "tone": Color(0.62, 0.78, 0.68), "mist": 0.5, "wind": 0.25}


static func _river(s: WorldStage) -> Dictionary:
	s.hills = 12.0
	s.shore_dist = 23.0
	s.river_width = 62.0
	_soil(s, Color(0.38, 0.49, 0.18), Color(0.56, 0.52, 0.27), Color(0.80, 0.69, 0.48), {"clearing": 20.0})
	s.build_ground()
	s.ridge(230.0, 14.0, 48.0, Color(0.40, 0.48, 0.38))
	s.water({"flow": Vector2(0.9, 0.0), "surf": 0.12, "shallow": Color(0.30, 0.62, 0.55), "deep": Color(0.05, 0.28, 0.36)})
	s.place("boat", Vector3(8.5, 0.0, -26.5), 1.25)
	s.place("boat:1", Vector3(-24.0, 0.0, -25.0), 0.2)
	_river_life(s, 15)
	s.scatter(["tree_mango:0", "tree_kadamba:0", "tree_sala:0", "palm:0", "palm:1", "bamboo"], 22, 17.0, 36.0, 5.5)
	s.scatter(["tree_mango:0", "tree_kadamba:0", "tree_sala:1", "tree_karnikara:0"], 26, 40.0, 64.0, 6.0)
	s.scatter(FAR_MIXED, 150, 62.0, 160.0, 3.5, Vector2(1.1, 1.7))
	s.scatter(["rock:0", "rock:1"], 10, 14.0, 36.0, 3.0, Vector2(0.5, 1.0))
	s.scatter(["shrub:0", "shrub:2", "fern"], 40, 15.0, 44.0, 2.2, Vector2(0.8, 1.3), 0.08, false)
	_meadow(s, 1300)
	return {"fireflies": true}


static func _river_life(s: WorldStage, reeds: int) -> void:
	for i in reeds:
		var x := s.rng.randf_range(13.0, 46.0) * (1.0 if i % 2 == 0 else -1.0)
		s.place("reeds:%d" % (i % 2), Vector3(x, 0, -s.shore_dist - s.rng.randf_range(-0.8, 1.4)), s.rng.randf() * TAU, s.rng.randf_range(0.8, 1.3))
	for i in 7:
		s.place("swan", Vector3(s.rng.randf_range(-22.0, 18.0), 0.02, -s.shore_dist - s.rng.randf_range(9.0, 17.0)), s.rng.randf() * TAU, 1.25)


static func _lakeside(s: WorldStage) -> Dictionary:
	s.hills = 26.0
	s.shore_dist = 19.0
	s.river_width = 110.0
	_soil(s, Color(0.34, 0.50, 0.19), Color(0.46, 0.55, 0.22), Color(0.70, 0.60, 0.40), {"clearing": 12.0})
	s.build_ground()
	s.ridge(200.0, 30.0, 92.0, Color(0.42, 0.44, 0.40))
	s.water({"flow": Vector2(0.10, 0.04), "surf": 0.05, "ripple": 0.55, "shallow": Color(0.26, 0.58, 0.55), "deep": Color(0.04, 0.27, 0.42)})
	_river_life(s, 12)
	for i in 90:
		var x := s.rng.randf_range(-46.0, 46.0)
		var d := pow(s.rng.randf(), 1.6) * 24.0 + 3.2
		if absf(x) < 4.0 and d < 11.0:
			continue
		s.place("lotus:%d" % (i % 3), Vector3(x, 0.08, -s.shore_dist - d), s.rng.randf() * TAU, s.rng.randf_range(1.0, 1.7))
	s.scatter(["tree_kimshuka:0", "tree_karnikara:0", "tree_kadamba:0", "tree_champaka:0", "tree_ashoka:0", "tree_mango:0"], 24, 17.0, 36.0, 5.2)
	s.scatter(["tree_kimshuka:0", "tree_karnikara:0", "tree_kadamba:0", "tree_sala:0"], 26, 40.0, 66.0, 6.0)
	s.scatter(FAR_MIXED, 150, 66.0, 170.0, 3.5, Vector2(1.1, 1.7))
	s.scatter(["shrub:1", "shrub:3", "shrub:0", "fern"], 46, 14.0, 42.0, 2.0, Vector2(0.8, 1.3), 0.08, false)
	_meadow(s, 1500)
	return {"fireflies": true, "petals": Color(1.0, 0.70, 0.78)}


static func _mountain(s: WorldStage) -> Dictionary:
	s.hills = 32.0
	_soil(s, Color(0.52, 0.47, 0.37), Color(0.44, 0.48, 0.25), Color(0.64, 0.54, 0.42), {"clearing": 16.0})
	s.build_ground()
	s.ridge(150.0, 40.0, 120.0, Color(0.50, 0.44, 0.40))
	s.ridge(270.0, 90.0, 230.0, Color(0.56, 0.56, 0.62))
	var cliff := Vector3(-3.0, 0, -50.0)
	for i in 9:
		var x := (i - 4) * 5.2
		s.place("crag:%d" % (i % 3), cliff + Vector3(x, -1.0, -5.0 - absf(x) * 0.12), i * 1.3, 2.9 - absf(i - 4.0) * 0.2)
	s.particles("Waterfall", 620, {"tint": Color(0.92, 0.97, 1.0, 0.55), "box": Vector3(4.2, 23.0, 1.2), "velocity": Vector3(0, -15.0, 0), "size": Vector2(0.55, 2.8), "streak": true, "spread": 0.75}, cliff + Vector3(0, -0.5, 1.6))
	s.particles("Spray", 60, {"tint": Color(0.95, 0.98, 1.0, 0.16), "box": Vector3(9.0, 4.0, 5.0), "velocity": Vector3(0, 0.6, 0), "size": Vector2(3.0, 3.0), "swirl": 0.5, "grow": 1.0}, cliff + Vector3(0, -0.5, 3.5))
	for p: Vector3 in [Vector3(-14.5, 0, -14.0), Vector3(17.0, 0, -10.0), Vector3(-24.0, 0, 6.0), Vector3(12.0, 0, -24.0)]:
		s.place("boulder:%d" % (int(absf(p.x)) % 2), p, p.x, 1.05, Color(1.0, 0.86, 0.78))
	s.scatter(["boulder:0", "boulder:1", "rock:0", "rock:1", "rock:2"], 26, 15.0, 50.0, 3.6, Vector2(0.6, 1.2), 0.12)
	s.scatter(["crag:0", "crag:1", "crag:2"], 16, 43.0, 80.0, 6.0, Vector2(1.2, 2.4), 0.12)
	s.scatter(["pine:0", "pine:1", "pine:2", "tree_sala:0"], 13, 20.0, 37.0, 5.5)
	s.scatter(["pine:0", "pine:1", "pine:2"], 60, 40.0, 95.0, 5.0, Vector2(0.9, 1.5))
	s.scatter(["shrub:0", "shrub:2", "fern"], 36, 14.0, 44.0, 2.4, Vector2(0.7, 1.2), 0.1, false)
	s.scatter(["grass:2", "grass:0"], 1000, 6.0, 50.0, 0.0, Vector2(0.8, 1.6), 0.12, false)
	return {"wind": 0.55, "fog": 0.0016}


static func _seashore(s: WorldStage) -> Dictionary:
	s.hills = 9.0
	s.shore_dist = 20.0
	_soil(s, Color(0.88, 0.77, 0.56), Color(0.82, 0.70, 0.48), Color(0.93, 0.84, 0.66), {"style": 3, "clearing": 30.0})
	s.build_ground()
	s.ridge(230.0, 30.0, 105.0, Color(0.42, 0.47, 0.42), Vector2(0.15, -1.0).normalized(), 0.25)
	s.water({"flow": Vector2(0.1, 0.5), "surf": 0.75, "swell": 1.1, "shallow": Color(0.28, 0.70, 0.66), "deep": Color(0.03, 0.24, 0.42)})
	s.scatter(["palm:0", "palm:1", "palm:2"], 20, 18.0, 37.0, 4.6)
	s.scatter(["palm:0", "palm:1", "palm:2", "tree_mango:0"], 46, 40.0, 70.0, 4.8, Vector2(0.95, 1.3))
	s.scatter(FAR_GREEN, 110, 62.0, 170.0, 3.6, Vector2(1.0, 1.6))
	for p: Vector3 in [Vector3(-24.0, 0, -21.0), Vector3(-29.0, 0, -17.0), Vector3(27.0, 0, -22.0), Vector3(-34.0, -0.3, -27.0), Vector3(36.0, -0.5, -31.0)]:
		s.place("boulder:%d" % (int(absf(p.x)) % 2), p, p.z, 1.0, Color(0.82, 0.78, 0.76))
	s.scatter(["rock:0", "rock:1"], 8, 14.0, 34.0, 3.0, Vector2(0.4, 0.8))
	s.scatter(["shells:0", "shells:1"], 70, 4.0, 32.0, 0.8, Vector2(0.9, 1.7), 0.05, false)
	s.scatter(["grass:2", "grass:3"], 320, 20.0, 50.0, 0.0, Vector2(1.0, 2.0), 0.1, false)
	s.scatter(["shrub:0", "fern"], 24, 24.0, 50.0, 2.4, Vector2(0.8, 1.3), 0.08, false)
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
	for i in 7:
		var a := TAU * i / 7.0
		var r := 0.0 if i == 0 else 17.0
		s.place("crag:%d" % (i % 3), Vector3(-34.0 + cos(a) * r, drop - 4.0, -118.0 + sin(a) * r), a, 13.5 if i == 0 else 7.5, Color(1.65, 1.18, 0.5), false)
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
	s.water({"flow": Vector2(0.2, 0.6), "surf": 0.55, "swell": 1.2, "shallow": Color(0.12, 0.52, 0.58), "deep": Color(0.02, 0.18, 0.36)})
	# The roadway: trunks laid across it, with slabs wedged between, sunk level so feet walk clean.
	for i in 210:
		var z := 48.0 - i * 1.1
		if i % 4 != 3:
			s.place("laid_trunk:%d" % (i % 4), Vector3(s.rng.randf_range(-7.5, 7.5), 0, z), s.rng.randf_range(-0.10, 0.10) + PI * float(i % 2), s.rng.randf_range(0.92, 1.08), Color.WHITE.lerp(Color(0.82, 0.72, 0.62), s.rng.randf()))
		for k in 3:
			s.place("laid_slab:%d" % ((i + k) % 4), Vector3(s.rng.randf_range(-13.5, 13.5), 0, z + s.rng.randf_range(-0.7, 0.7)), s.rng.randf() * TAU, s.rng.randf_range(0.8, 1.5), Color.WHITE.lerp(Color(0.78, 0.74, 0.70), s.rng.randf()))
	for side: float in [-1.0, 1.0]:
		for i in 72:
			var z := 62.0 - i * 4.0
			var x := side * (15.6 + s.rng.randf_range(-1.0, 1.4))
			s.place("nest_of_rocks:%d" % (i % 3), Vector3(x, -0.3, z), s.rng.randf() * TAU, s.rng.randf_range(0.7, 1.15), Color.WHITE.lerp(Color(0.86, 0.78, 0.72), s.rng.randf()))
			if i % 3 == 0:
				s.place("felled_tree:%d" % (i % 2), Vector3(side * (15.0 + s.rng.randf() * 1.5), 0.1, z + 1.5), s.rng.randf_range(-0.7, 0.7) + (0.0 if side > 0.0 else PI), s.rng.randf_range(0.9, 1.25))
			if i % 8 == 2:
				s.place("boulder:%d" % (i % 2), Vector3(side * (18.5 + s.rng.randf() * 3.0), -0.9, z), s.rng.randf() * TAU, 1.0)
	for p: Vector3 in [Vector3(-12.6, 0, -15.0), Vector3(12.8, 0, 14.0)]:
		s.place("logs:%d" % (int(absf(p.x)) % 2), p, 1.4)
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
		s.place("balustrade", out * 36.4, atan2(out.x, out.z), 1.0)
		if i % 5 == 0:
			s.place("flagpole:2", out * 35.4, a, 0.95)
	s.place("vimana_house:1", Vector3(0, 0, -28.0), 0.0, 1.0)
	s.place("vimana_house:0", Vector3(-15.5, 0, -25.0), 0.5, 0.85)
	s.place("vimana_house:0", Vector3(15.5, 0, -25.0), -0.5, 0.85)
	s.place("vimana_house:0", Vector3(-28.0, 0, -9.0), 1.2, 0.85)
	s.place("vimana_house:0", Vector3(28.0, 0, -9.0), -1.2, 0.85)
	for side: float in [-1.0, 1.0]:
		for i in 4:
			s.place("lampstand", Vector3(side * (8.0 + i * 1.6), 0, -19.5 + i * 2.4))
		s.place("mat:1", Vector3(side * 5.0, 0, -18.5))
		s.place("mat:1", Vector3(side * 13.6, 0, -2.0))
		s.place("pot:1", Vector3(side * 5.5, 0, -22.5), 0.0, 1.3)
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
	_soil(s, Color(0.44, 0.50, 0.21), Color(0.60, 0.54, 0.29), Color(0.80, 0.64, 0.43), {"clearing": 34.0})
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
	s.place("shed", Vector3(25.0, 0, -8.0), -1.35, 1.0)
	s.place("shed", Vector3(-24.0, 0, 15.0), 2.1, 1.0)
	for side: float in [-1.0, 1.0]:
		for i in 4:
			s.place("mat", Vector3(side * (4.0 + i * 1.9), 0, -13.4), 0.0, 1.0)
			s.place("pot:%d" % (i % 2), Vector3(side * (10.2 + i * 0.75), 0, -15.4), i, 1.1)
		s.place("flagpole:0", Vector3(side * 19.0, 0, -28.0), 0.0, 1.05)
		s.place("flagpole:1", Vector3(side * 15.5, 0, 10.0), 0.0, 0.9)
		s.place("firewood", Vector3(side * 12.6, 0, -18.5), side)
		s.place("torana:2", Vector3(side * 40.0, 0, 3.0), side * PI * 0.5, 0.9)
		s.place("altar", Vector3(side * 17.0, 0, -14.0), 0.0, 0.8)
	for i in 4:
		s.place("bunting:%d" % (i % 2), Vector3((i - 1.5) * 9.4, 0.6, -32.5), 0.0, 1.15)
	s.scatter(["tree_mango:0", "tree_mango:1", "tree_kadamba:0"], 7, 24.0, 37.0, 7.0)
	s.scatter(["tree_mango:0", "tree_sala:0", "tree_kadamba:0"], 26, 42.0, 70.0, 6.0)
	s.scatter(FAR_GREEN, 110, 66.0, 160.0, 3.8, Vector2(1.1, 1.7))
	s.scatter(["grass:2", "grass:0"], 800, 20.0, 52.0, 0.0, Vector2(0.8, 1.4), 0.1, false)
	return {"smoke": Vector3(0, 2.4, -19.0), "embers": Vector3(0, 1.0, -19.0)}


static func _cremation_ground(s: WorldStage) -> Dictionary:
	s.hills = 7.0
	s.shore_dist = 28.0
	s.river_width = 60.0
	_soil(s, Color(0.46, 0.45, 0.32), Color(0.56, 0.50, 0.38), Color(0.66, 0.59, 0.49), {"clearing": 22.0})
	s.build_ground()
	s.ridge(230.0, 14.0, 42.0, Color(0.44, 0.46, 0.44))
	s.water({"flow": Vector2(0.5, 0.0), "surf": 0.08, "shallow": Color(0.36, 0.52, 0.50), "deep": Color(0.10, 0.24, 0.32)})
	s.place("pyre", Vector3(0, 0, -17.0))
	s.box(Transform3D(Basis.IDENTITY, Vector3(0, 0, -17.0)), Vector3(4.4, 1.8, 2.8))
	for i in 6:
		s.place("fire", Vector3(-1.7 + (i % 3) * 1.7, 0.25, -15.75 if i < 3 else -18.25), 0.0, 0.8 + 0.12 * (i % 3))
	s.light(Vector3(0, 2.4, -15.0), Color(1.0, 0.5, 0.18), 3.2, 16.0)
	s.place("logs", Vector3(-8.0, 0, -18.5), 0.4)
	s.place("firewood", Vector3(5.6, 0, -18.6), 0.9)
	s.place("firewood", Vector3(6.6, 0, -17.2), -0.3)
	for side: float in [-1.0, 1.0]:
		s.place("lampstand", Vector3(side * 4.2, 0, -14.6))
		s.place("flagpole:2", Vector3(side * 9.0, 0, -21.5), 0.0, 0.7)
		for i in 3:
			s.place("pot", Vector3(side * (3.4 + i * 0.7), 0, -19.6), i)
			s.place("mat", Vector3(side * (13.5 + i * 1.5), 0, -9.0 + i * 2.5), 0.4)
	s.place("dead_tree", Vector3(-18.0, 0, -15.0), 0.6, 1.25)
	s.place("tree_mango:1", Vector3(19.0, 0, -13.0), 1.0, 1.1)
	s.scatter(["rock:0", "rock:1"], 14, 15.0, 36.0, 3.0, Vector2(0.4, 0.9))
	_river_life(s, 14)
	s.scatter(["dead_tree:0", "dead_tree:1", "tree_mango:0", "tree_gloom:0"], 13, 20.0, 37.0, 6.0)
	s.scatter(["tree_mango:0", "tree_gloom:0", "tree_sala:0"], 26, 41.0, 70.0, 6.0)
	s.scatter(FAR_GREEN, 110, 66.0, 160.0, 3.8, Vector2(1.1, 1.7))
	_meadow(s, 900, true)
	return {"smoke": Vector3(0, 2.0, -17.0), "embers": Vector3(0, 1.0, -17.0), "saturation": 0.86}


static func _nandigrama(s: WorldStage) -> Dictionary:
	s.hills = 6.0
	s.vista_half = 7.0
	_soil(s, Color(0.45, 0.51, 0.20), Color(0.66, 0.58, 0.28), Color(0.76, 0.58, 0.38), {"clearing": 26.0})
	s.build_ground()
	s.ridge(260.0, 8.0, 26.0, Color(0.44, 0.50, 0.40))
	# Rama's sandals enthroned beneath the white umbrella (Ayodhya 115).
	s.place("throne:2", Vector3(0, 0, -18.0), 0.0, 1.0)
	s.box(Transform3D(Basis.IDENTITY, Vector3(0, 0, -18.4)), Vector3(8.4, 0.7, 5.6))
	s.place("shed", Vector3(0, 0, -27.0), 0.0, 1.25)
	for side: float in [-1.0, 1.0]:
		s.place("lampstand", Vector3(side * 3.4, 0, -13.9))
		s.light(Vector3(side * 3.4, 2.3, -13.9), Color(1.0, 0.62, 0.26), 1.6, 9.0)
		s.place("flagpole:0", Vector3(side * 6.8, 0, -17.0), 0.0, 0.9)
		s.place("pot:1", Vector3(side * 2.4, 0, -14.0))
		for i in 3:
			s.place("mat", Vector3(side * (3.0 + i * 1.6), 0, -12.6))
	s.place("hut_long", Vector3(-17.5, 0, -14.0), 0.85)
	s.place("hut_round", Vector3(18.5, 0, -13.0), -0.95)
	s.place("hut_round:1", Vector3(-25.0, 0, 3.0), 1.5)
	s.place("hut_long:1", Vector3(25.0, 0, 5.0), -1.6)
	s.place("hut_round:2", Vector3(-19.0, 0, 19.0), 2.4)
	s.place("hut_round:1", Vector3(17.0, 0, 22.0), PI + 0.7)
	for i in 14:
		var a := s.rng.randf_range(0.1, 0.9) * TAU
		var p := Vector3(cos(a), 0, sin(a)) * s.rng.randf_range(41.0, 60.0)
		p.y = s.height(p.x, p.z)
		s.place("hut_%s:%d" % [["round", "long"][i % 2], i % 3], p, WorldStage.inward(p))
	for p: Vector3 in [Vector3(-13.5, 0, -19.5), Vector3(13.6, 0, -18.5), Vector3(28.0, 0, -8.0), Vector3(-29.0, 0, -6.0)]:
		s.place("plantain", p, p.x)
	s.place("bark_line", Vector3(-20.5, 0, -6.0), 1.2)
	s.place("firewood", Vector3(15.0, 0, -9.5), 0.4)
	s.scatter(["tree_mango:0", "tree_mango:1", "tree_champaka:0"], 10, 20.0, 37.0, 6.5)
	s.scatter(["tree_mango:0", "tree_sala:0"], 24, 42.0, 70.0, 6.5)
	s.scatter(FAR_GREEN, 100, 66.0, 160.0, 3.8, Vector2(1.1, 1.7))
	s.scatter(["shrub:2", "shrub:0"], 24, 16.0, 40.0, 2.4, Vector2(0.8, 1.2), 0.08, false)
	_meadow(s, 1100)
	return {"fireflies": true}


# --- cities -------------------------------------------------------------------------------------

static func _city(s: WorldStage) -> Dictionary:
	s.hills = 3.0
	s.vista_half = 11.0
	_soil(s, Color(0.72, 0.58, 0.40), Color(0.66, 0.52, 0.35), Color(0.80, 0.70, 0.56), {"style": 1, "road_half": 11.0, "line_color": Color(0.62, 0.22, 0.13)})
	s.build_ground()
	s.ridge(280.0, 10.0, 30.0, Color(0.42, 0.50, 0.40))
	s.place("torana:0", Vector3(0, 0, -39.5), 0.0, 1.35)
	for i in 5:
		var z := -30.0 + i * 13.5
		for side: float in [-1.0, 1.0]:
			var p := Vector3(side * (27.0 if absf(z) < 22.0 else 23.5), 0, z)
			s.place("house:%d" % ((i * 2 + int(side > 0.0)) % 4), p, -side * PI * 0.5, 0.95)
	for i in 34:
		var a := TAU * i / 34.0
		var p := Vector3(cos(a), 0, sin(a)) * (47.0 + 8.0 * (i % 2))
		if absf(p.x) < 15.0:
			continue
		s.place("house:%d" % (i % 8), p, WorldStage.inward(p), 1.0 + 0.1 * (i % 3))
	for i in 5:
		for side: float in [-1.0, 1.0]:
			s.place("house:%d" % ((i + 3) % 8), Vector3(side * 19.0, 0, -52.0 - i * 12.0), -side * PI * 0.5)
	# The palace closes the highway.
	s.place("mansion:2", Vector3(0, 0, -128.0), 0.0, 3.2)
	s.place("mansion:0", Vector3(-31.0, 0, -122.0), 0.0, 2.2)
	s.place("mansion:0", Vector3(31.0, 0, -122.0), 0.0, 2.2)
	_row(s, "citywall", Vector3(-95.0, 0, 86.0), Vector3(95.0, 0, 86.0), 20, PI)
	for side: float in [-1.0, 1.0]:
		_row(s, "citywall", Vector3(side * 96.0, 0, -85.0), Vector3(side * 96.0, 0, 85.0), 18, -side * PI * 0.5)
		s.place("stall:0", Vector3(side * 15.6, 0, -20.0), -side * PI * 0.5)
		s.place("stall:1", Vector3(side * 15.6, 0, -13.0), -side * PI * 0.5)
		s.place("stall:2", Vector3(side * 15.6, 0, 12.0), -side * PI * 0.5)
		for i in 5:
			s.place("flagpole:%d" % (i % 3), Vector3(side * 12.6, 0, -31.0 + i * 15.0 + 1.5), 0.0, 0.95)
			s.place("pot:1", Vector3(side * 12.4, 0, -26.0 + i * 13.0), i, 1.4)
		for z: float in [-7.0, 5.0, 25.0]:
			s.place("tree_mango:%d" % (int(z) & 1), Vector3(side * 18.0, 0, z), z, 0.8)
	for z: float in [-31.0, -20.0, 20.0]:
		s.place("bunting:0", Vector3(0, 1.4, z), 0.0, 1.55, Color.WHITE, false)
	s.scatter(["tree_mango:0", "tree_mango:1", "palm:0", "tree_ashoka:0"], 30, 40.0, 92.0, 6.5)
	s.scatter(FAR_GREEN, 80, 105.0, 190.0, 4.0, Vector2(1.1, 1.7))
	return {"petals": Color(1.0, 0.72, 0.30)}


static func _lanka_city(s: WorldStage) -> Dictionary:
	s.hills = 4.0
	s.vista_half = 11.0
	_soil(s, Color(0.40, 0.44, 0.22), Color(0.48, 0.44, 0.27), Color(0.86, 0.84, 0.80), {"style": 1, "road_half": 11.0, "line_color": Color(0.93, 0.66, 0.2)})
	s.build_ground()
	s.ridge(300.0, 40.0, 110.0, Color(0.36, 0.42, 0.36), Vector2(0, -1), 0.8)
	_trikuta(s, Vector3(0, 0, -150.0), 1.35, 13)
	s.place("torana:1", Vector3(0, 0, -39.5), 0.0, 1.4)
	for side: float in [-1.0, 1.0]:
		for i in 4:
			var z := -29.0 + i * 18.0
			s.place("mansion:%d" % ((i + int(side > 0.0)) % 3), Vector3(side * 27.5 if absf(z) < 18.0 else side * 23.5, 0, z), -side * PI * 0.5, 0.95)
			s.place("lampstand", Vector3(side * 13.0, 0, -29.0 + i * 12.0), 0.0, 1.4)
			s.place("flagpole:%d" % (1 if i % 2 == 0 else 2), Vector3(side * 12.8, 0, -23.0 + i * 12.0), 0.0, 1.0)
		_row(s, "rampart", Vector3(side * 14.5, 0, -43.0), Vector3(side * 74.5, 0, -43.0), 7, 0.0)
		s.place("bastion", Vector3(side * 11.6, 0, -43.0), 0.0, 1.0)
		s.place("bastion", Vector3(side * 45.0, 0, -43.0), 0.0, 1.05)
		s.light(Vector3(side * 13.0, 3.2, -17.0), Color(1.0, 0.64, 0.28), 2.0, 12.0)
		s.light(Vector3(side * 13.0, 3.2, 7.0), Color(1.0, 0.64, 0.28), 2.0, 12.0)
		_row(s, "balustrade:1", Vector3(side * 12.0, 0, -36.0), Vector3(side * 12.0, 0, -31.0), 2, PI * 0.5)
	for i in 26:
		var a := PI * (0.02 + 0.96 * i / 25.0)
		var p := Vector3(cos(a), 0, sin(a)) * (48.0 + 9.0 * (i % 2))
		if absf(p.x) < 14.0:
			continue
		s.place("tower:%d" % (i % 3), p, WorldStage.inward(p), 1.05)
	s.pool(Vector3(-19.0, 0, 3.0), 3.6)
	s.place("pool_rim", Vector3(-19.0, 0, 3.0), 0.0, 3.6)
	for i in 5:
		s.place("lotus:%d" % (i % 3), Vector3(-19.0 + cos(i * 1.3) * 2.0, 0.07, 3.0 + sin(i * 1.3) * 2.0), i, 0.9)
	s.scatter(["tree_karnikara:0", "palm:0", "palm:1", "tree_ashoka:0"], 12, 17.0, 36.0, 5.5, Vector2(0.75, 0.95))
	s.scatter(["tree_karnikara:0", "palm:1", "tree_ashoka:0"], 22, 46.0, 80.0, 6.0)
	return {"petals": Color(1.0, 0.8, 0.45), "fog": 0.0016}


static func _ashoka_grove(s: WorldStage) -> Dictionary:
	s.hills = 8.0
	_soil(s, Color(0.36, 0.48, 0.17), Color(0.55, 0.50, 0.20), Color(0.76, 0.60, 0.36), {"clearing": 15.0})
	s.build_ground()
	s.ridge(210.0, 26.0, 70.0, Color(0.36, 0.44, 0.34))
	s.place("chaitya", Vector3(-17.0, 0, -70.0), 0.22, 1.0)
	var trunk := Vector3(8.5, 0, -17.5)
	s.place("tree_shimshapa", trunk, 0.6, 1.05)
	s.place("terrace_ring", trunk)
	s.cylinder(Transform3D(Basis.IDENTITY, trunk), 2.7, 0.7)
	s.cylinder(Transform3D(Basis.IDENTITY, trunk), 3.6, 0.35)
	s.reserve(trunk, 5.0)
	s.reserve(Vector3(-9.0, 0, -28.0), 6.0)
	s.reserve(Vector3(-12.0, 0, -42.0), 8.0)
	var pond := Vector3(-19.5, 0, -7.0)
	s.pool(pond, 5.0)
	s.place("pool_rim", pond, 0.0, 5.0)
	s.reserve(pond, 6.0)
	for i in 9:
		s.place("lotus:%d" % (i % 3), pond + Vector3(cos(i * 2.4) * (1.0 + i * 0.36), 0.07, sin(i * 2.4) * (1.0 + i * 0.36)), i, 1.0)
	s.place("swan", pond + Vector3(1.2, 0.02, 0.6), 0.8)
	for p: Vector3 in [Vector3(-2.0, 0, -23.0), Vector3(19.0, 0, -5.0)]:
		s.place("lampstand", p, 0.0, 1.2)
	s.light(Vector3(-2.0, 2.8, -23.0), Color(1.0, 0.64, 0.28), 1.8, 11.0)
	s.place("balustrade:2", Vector3(-12.5, 0, -14.5), 0.7, 0.8)
	s.place("balustrade:2", Vector3(-23.5, 0, -14.0), -0.5, 0.8)
	var kinds: Array[String] = ["tree_ashoka:0", "tree_ashoka:1", "tree_ashoka:0", "tree_ashokagold:0", "tree_champaka:0"]
	s.scatter(kinds, 27, 16.0, 37.0, 5.0, Vector2(0.8, 1.05), 0.08)
	s.scatter(kinds, 46, 40.0, 66.0, 5.4, Vector2(0.9, 1.2), 0.08)
	s.scatter(["far_ashoka:0", "far_ashokagold:0", "far_mango:0"], 130, 62.0, 140.0, 3.6, Vector2(1.1, 1.6))
	s.scatter(["shrub:1", "shrub:2", "shrub:0"], 50, 14.0, 42.0, 2.0, Vector2(0.8, 1.2), 0.08, false)
	_meadow(s, 1500)
	return {"fireflies": true, "petals": Color(1.0, 0.42, 0.14)}


static func _battlefield(s: WorldStage) -> Dictionary:
	s.hills = 5.0
	s.vista_half = 16.0
	_soil(s, Color(0.52, 0.42, 0.28), Color(0.44, 0.42, 0.24), Color(0.62, 0.46, 0.32), {"clearing": 26.0})
	s.build_ground()
	s.ridge(270.0, 26.0, 80.0, Color(0.42, 0.42, 0.38), Vector2(0, -1), 0.75)
	_row(s, "rampart", Vector3(-15.8, 0.6, -84.0), Vector3(-125.8, 0.6, -84.0), 12, 0.0, 1.45)
	_row(s, "rampart", Vector3(15.8, 0.6, -84.0), Vector3(125.8, 0.6, -84.0), 12, 0.0, 1.45)
	s.place("torana:1", Vector3(0, 0.6, -82.0), 0.0, 1.9)
	for x: float in [-11.8, 11.8, -52.0, 52.0, -96.0, 96.0]:
		s.place("bastion", Vector3(x, 0.4, -84.0), 0.0, 1.5)
	_trikuta(s, Vector3(0, 0, -215.0), 1.5, 14)
	for p: Vector3 in [Vector3(-14.5, 0, -14.0), Vector3(19.0, 0, -17.0), Vector3(-25.0, 0, 8.0), Vector3(23.0, 0, 16.0), Vector3(4.0, 0, -29.0)]:
		s.place("chariot_wreck", p, p.x * 0.7, 1.05)
	s.scatter(["chariot_wreck"], 9, 42.0, 72.0, 8.0)
	s.scatter(["arrows:0", "arrows:1", "arrows:2"], 70, 7.0, 46.0, 1.4, Vector2(0.9, 1.2), 0.05, false)
	s.scatter(["shield:0"], 26, 7.0, 42.0, 2.0, Vector2(0.9, 1.1), 0.05, false)
	s.scatter(["boulder:0", "boulder:1", "rock:0", "rock:1"], 20, 15.0, 60.0, 3.6, Vector2(0.5, 0.95), 0.1)
	s.scatter(["felled_tree:0", "felled_tree:1"], 9, 17.0, 60.0, 5.0)
	s.scatter(["dead_tree:0", "dead_tree:1"], 10, 24.0, 66.0, 6.0)
	s.scatter(["flagpole:3", "flagpole:0"], 12, 18.0, 58.0, 5.0, Vector2(0.55, 0.8))
	s.scatter(FAR_GREEN, 60, 70.0, 150.0, 4.5, Vector2(1.0, 1.5))
	for p: Vector3 in [Vector3(-24.0, 0, -24.0), Vector3(29.0, 0, -8.0)]:
		s.place("firewood", p)
		s.place("fire", p + Vector3(0, 0.15, 0), 0.0, 1.1)
		s.light(p + Vector3(0, 1.6, 0), Color(1.0, 0.5, 0.18), 2.4, 12.0)
	_meadow(s, 800, true)
	return {"smoke": Vector3(-24.0, 1.0, -24.0), "embers": Vector3(-24.0, 0.5, -24.0), "night_lift": 1.8, "fog": 0.0026, "tone": Color(1.0, 0.92, 0.84), "haze": true}


# --- interiors ----------------------------------------------------------------------------------

## Outer walls and ceiling of a great room. Bays alternate painted wall and open, curtained doorway.
static func _shell(s: WorldStage, wall: Color, dado: Color, beam: Color, roof_height: float, rich: float, drape: int) -> void:
	var m := WorldMesh.new()
	var bays := 20
	var r := 39.4
	var width := 2.0 * (r + 0.7) * tan(PI / bays)
	var trim := WorldProps.GOLD
	for i in bays:
		var a := TAU * (i + 0.5) / bays
		var out := Vector3(cos(a), 0, sin(a))
		var yaw := atan2(-out.x, -out.z)
		m.at(out * r, yaw)
		var open := i % 2 == 0
		if open:
			var half := (width - 5.4) * 0.5
			for side: float in [-1.0, 1.0]:
				m.paint(wall, P.PLASTER)
				m.box(Vector3(side * (2.7 + half * 0.5), 0, 0), Vector3(half, roof_height, 1.0))
				m.paint(trim, P.PLAIN, 1.0)
				m.box(Vector3(side * 2.85, 0, 0.35), Vector3(0.4, 6.4, 0.6))
			m.paint(wall, P.PLASTER)
			m.box(Vector3(0, 6.4, 0), Vector3(5.4, roof_height - 6.4, 1.0))
			m.paint(trim, P.PLAIN, 1.0)
			m.box(Vector3(0, 6.3, 0.35), Vector3(6.1, 0.4, 0.62))
		else:
			m.paint(wall, P.PLASTER)
			m.box(Vector3.ZERO, Vector3(width, roof_height, 1.0))
			m.paint(dado.lightened(0.1), P.PLAIN, rich * 0.3)
			m.box(Vector3(0, 2.1, 0.32), Vector3(width * 0.62, 4.2, 0.45))
			m.paint(trim, P.PLAIN, 1.0)
			m.box(Vector3(0, 2.0, 0.36), Vector3(width * 0.66, 0.16, 0.5))
			m.box(Vector3(0, 6.3, 0.36), Vector3(width * 0.66, 0.16, 0.5))
			m.xf = m.xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, 4.2, 0.56))
			m.lathe(Vector3.ZERO, PackedVector2Array([Vector2(1.15, 0), Vector2(1.15, 0.08), Vector2(0.9, 0.12), Vector2(0.8, 0.06), Vector2(0.35, 0.06), Vector2(0.3, 0.14), Vector2(0, 0.16)]), 20)
			m.at(out * r, yaw)
		m.paint(dado, P.PLAIN, rich * 0.3)
		for side: float in [-1.0, 1.0]:
			if open:
				m.box(Vector3(side * (width * 0.25 + 1.45), 0, 0.3), Vector3(width * 0.5 - 2.9, 1.4, 0.5))
			elif side > 0.0:
				m.box(Vector3(0, 0, 0.3), Vector3(width, 1.4, 0.5))
		m.paint(trim, P.PLAIN, 1.0)
		m.box(Vector3(0, roof_height - 0.7, 0.34), Vector3(width, 0.3, 0.5))
		if open:
			s.place("curtain:%d" % drape, out * (r - 0.55), yaw, 1.05)
	m.at(Vector3.ZERO)
	# Ceiling of beams and panels.
	m.paint(beam.lightened(0.25), P.WOOD, 0.0, 0.3)
	for i in bays:
		var a0 := TAU * i / bays
		var a1 := TAU * (i + 1) / bays
		m.tri(Vector3(0, roof_height, 0), Vector3(cos(a0), 0, sin(a0)) * 41.0 + Vector3.UP * roof_height, Vector3(cos(a1), 0, sin(a1)) * 41.0 + Vector3.UP * roof_height, Vector3.DOWN, Vector3.DOWN, Vector3.DOWN)
	for i in 17:
		var o := (i - 8) * 4.7
		var reach := sqrt(maxf(0.0, 39.0 * 39.0 - o * o))
		m.paint(beam.lightened(0.1), P.WOOD, 0.0, 0.25)
		m.box(Vector3(0, roof_height - 0.42, o), Vector3(reach * 2.0, 0.42, 0.42))
		m.box(Vector3(o, roof_height - 0.36, 0), Vector3(0.34, 0.34, reach * 2.0))
		m.paint(trim, P.PLAIN, 1.0)
		m.box(Vector3(0, roof_height - 0.5, o), Vector3(reach * 2.0, 0.09, 0.24))
	var made := ArrayMesh.new()
	m.commit(made, s.props.solid)
	var node := s.mesh_node("Shell", made)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


static func _pillars(s: WorldStage, keys: Array[String], h: float, tone: Color) -> void:
	var m := WorldMesh.new()
	for x: float in [-26.0, -15.0, 15.0, 26.0]:
		var reach := sqrt(37.0 * 37.0 - x * x)
		var n := int(reach * 2.0 / 7.6)
		for i in n:
			var z := (i - (n - 1) * 0.5) * 7.6
			s.place(keys[(i + int(absf(x))) % keys.size()], Vector3(x, 0, z), 0.0)
		m.paint(tone, P.WOOD)
		m.box(Vector3(x, h, 0), Vector3(1.0, 0.75, reach * 2.0))
		m.paint(WorldProps.GOLD, P.PLAIN, 1.0)
		m.box(Vector3(x, h + 0.1, 0), Vector3(1.06, 0.14, reach * 2.0))
	var made := ArrayMesh.new()
	m.commit(made, s.props.solid)
	s.mesh_node("Beams", made).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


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
	s.scatter(["tree_ashoka:0", "tree_mango:0", "palm:0"], 30, 46.0, 62.0, 5.0)
	s.scatter(FAR_MIXED, 60, 62.0, 110.0, 4.0, Vector2(1.0, 1.5))


static func _palace_hall(s: WorldStage) -> Dictionary:
	s.hills = 3.0
	_soil(s, Color(0.80, 0.68, 0.52), Color(0.60, 0.24, 0.16), Color(0.4, 0.5, 0.2), {"style": 2, "line_color": Color(0.93, 0.70, 0.28), "shine": 0.55})
	s.build_ground(170.0)
	_shell(s, Color(0.93, 0.82, 0.62), Color(0.60, 0.17, 0.11), Color(0.44, 0.25, 0.13), 10.4, 0.0, 0)
	_pillars(s, ["pillar_wood"], 9.0, Color(0.46, 0.18, 0.11))
	_runner(s, Color(0.82, 0.20, 0.16), 2.2, -23.6, -10.0)
	s.place("throne:0", Vector3(0, 0, -27.5), 0.0, 1.25)
	s.box(Transform3D(Basis.IDENTITY, Vector3(0, 0, -28.0)), Vector3(10.4, 0.9, 7.0))
	for side: float in [-1.0, 1.0]:
		s.place("curtain:1", Vector3(side * 7.8, 0, -33.6), side * -0.15, 1.35, Color.WHITE, false)
		for i in 3:
			s.place("lampstand", Vector3(side * 8.2, 0, -25.0 + i * 5.6), 0.0, 1.25)
			s.place("mat:1", Vector3(side * 12.4, 0, -20.0 + i * 2.4), 0.0, 1.0)
		s.light(Vector3(side * 8.2, 3.4, -21.0), Color(1.0, 0.68, 0.32), 2.4, 17.0)
		s.light(Vector3(side * 20.0, 4.5, 8.0), Color(1.0, 0.74, 0.42), 2.0, 22.0)
		s.place("pot:1", Vector3(side * 5.9, 0, -22.4), 0.0, 1.5)
		for z: float in [-7.0, 0.8, 8.4]:
			s.place("bunting:0", Vector3(side * 15.0, 1.9, z + 0.0), PI * 0.5, 0.95, Color.WHITE, false)
	_outside(s)
	return {"indoor": true, "motes": true, "wind": 0.18}


static func _palace_chamber(s: WorldStage) -> Dictionary:
	s.hills = 3.0
	_soil(s, Color(0.86, 0.78, 0.66), Color(0.12, 0.40, 0.40), Color(0.4, 0.5, 0.2), {"style": 2, "line_color": Color(0.93, 0.70, 0.28), "shine": 0.6})
	s.build_ground(170.0)
	_shell(s, Color(0.90, 0.68, 0.50), Color(0.10, 0.38, 0.38), Color(0.40, 0.23, 0.13), 7.4, 0.0, 3)
	var n := 16
	var ring := WorldMesh.new()
	for i in n:
		var a := TAU * (i + 0.5) / n
		var p := Vector3(cos(a), 0, sin(a)) * 21.0
		s.place("pillar_stone", p, -a)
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
			s.place("lattice", q, yaw, 1.05, Color.WHITE, false)
			s.box(Transform3D(Basis(Vector3.UP, yaw), q), Vector3(4.3, 3.4, 0.3))
	var made := ArrayMesh.new()
	ring.commit(made, s.props.solid)
	s.mesh_node("Beams", made).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	s.place("couch", Vector3(0, 0, -16.6), 0.0, 1.25)
	_runner(s, Color(0.22, 0.56, 0.56), 2.6, -14.8, -9.9)
	s.place("chest", Vector3(-6.4, 0, -17.6), 0.3, 1.1)
	s.place("chest", Vector3(14.6, 0, -11.0), -0.9, 1.1)
	for side: float in [-1.0, 1.0]:
		s.place("lampstand", Vector3(side * 3.6, 0, -17.2), 0.0, 1.05)
		s.place("lampstand", Vector3(side * 16.8, 0, 3.0), 0.0, 1.05)
		s.light(Vector3(side * 3.8, 2.8, -15.8), Color(1.0, 0.66, 0.32), 1.9, 12.0)
		s.light(Vector3(side * 15.0, 3.0, 3.0), Color(1.0, 0.70, 0.38), 2.2, 18.0)
		s.place("mat:1", Vector3(side * 5.6, 0, -13.2), 0.2 * side)
		s.place("mat:1", Vector3(side * 13.8, 0, -5.0), 0.2)
		s.place("pot:1", Vector3(side * 8.6, 0, -16.4), 0.0, 1.35)
	_outside(s)
	return {"indoor": true, "motes": true, "wind": 0.14}


static func _lanka_hall(s: WorldStage) -> Dictionary:
	s.hills = 3.0
	_soil(s, Color(0.44, 0.12, 0.22), Color(0.62, 0.80, 0.84), Color(0.4, 0.5, 0.2), {"style": 2, "line_color": Color(0.95, 0.68, 0.22), "shine": 0.95})
	s.build_ground(170.0)
	_shell(s, Color(0.46, 0.14, 0.22), Color(0.10, 0.36, 0.40), Color(0.34, 0.12, 0.12), 12.6, 1.0, 2)
	_pillars(s, ["pillar_gold", "pillar_crystal"], 11.0, Color(0.36, 0.10, 0.16))
	_runner(s, Color(0.70, 0.16, 0.32), 2.4, -23.0, -10.0)
	s.place("throne:1", Vector3(0, 0, -27.5), 0.0, 1.5)
	s.box(Transform3D(Basis.IDENTITY, Vector3(0, 0, -28.2)), Vector3(12.4, 1.1, 8.4))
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
			var off := absf(angle_difference(a, -PI * 0.5)) / (0.62 + n * 0.25)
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
		s.place("rock:%d" % (i % 3), pond + Vector3(cos(a), -0.05, sin(a)) * 5.9, a, 0.55, Color(0.8, 0.74, 0.68), false)
	for p: Vector3 in [Vector3(14.0, 0, -8.5), Vector3(15.0, 0, 11.0), Vector3(-14.5, 0, 13.0)]:
		s.reserve(p, 3.0)
		s.place("firewood", p, p.x)
		s.place("fire", p + Vector3(0, 0.2, 0), 0.0, 0.95)
		s.light(p + Vector3(0, 2.2, 0), Color(1.0, 0.56, 0.24), 3.6, 21.0)
	s.scatter(["stalagmite:0", "stalagmite:1", "stalagmite:2"], 20, 16.0, 36.0, 3.6, Vector2(0.8, 1.6))
	s.scatter(["boulder:0", "boulder:1", "rock:0", "rock:1"], 18, 18.0, 37.0, 3.2, Vector2(0.6, 1.1), 0.08)
	s.scatter(["fern:0", "fern:1"], 22, 22.0, 38.0, 1.8, Vector2(0.7, 1.1), 0.1, false)
	s.light(Vector3(0, 9.0, -30.0), Color(0.75, 0.88, 1.0), 4.5, 34.0)
	s.scatter(["tree_mango:0", "tree_kadamba:0", "tree_sala:0"], 26, 46.0, 66.0, 5.0)
	s.scatter(FAR_GREEN, 60, 64.0, 120.0, 4.0, Vector2(1.0, 1.5))
	return {"indoor": true, "motes": true, "cave": true, "wind": 0.15, "embers": Vector3(14.0, 0.5, -8.5)}
