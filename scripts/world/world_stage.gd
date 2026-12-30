class_name WorldStage
extends RefCounted
## Collects what one environment places, then turns it into a few MultiMeshes and one static body.

const PLAY_RADIUS := 35.0
const CLEAR_RADIUS := 12.0
## Metres from the camera at which a tree changes to its light version.
const TREE_REACH := 32.0

var props: WorldProps
## Boxes round the leaves of the trees near the stage, for a camera to keep out of.
var canopies: Array[AABB] = []
## The mesh of each crown, and the way from the world into it.
var leaves: Array[Array] = []
## Low plants near the stage that a body can lie on, each as [MultiMeshInstance3D, index].
var soft: Array[Array] = []
var root: Node3D
var rng := RandomNumberGenerator.new()
var noise := FastNoiseLite.new()
var body := StaticBody3D.new()
var ground: ShaderMaterial
var cloud: ShaderMaterial

## Land beyond the play area: height of the hills and how the shore runs.
var hills := 6.0
var shore_dir := Vector2(0.0, -1.0)
var shore_dist := INF
## Distance from the near shore to the far bank; INF for open sea.
var river_width := INF
## Half-width of a strip of land with water on both sides, or 0.
var strip := 0.0
## Direction kept free of tall scatter so the landmark stays in sight.
var vista := Vector2(0.0, -1.0)
var vista_half := 0.0

## Marks beyond the clear radius where data/kandas stands or sends someone; scatter leaves them open.
const STORY_SPOTS: Array[Vector2] = [
	Vector2(0, 16), Vector2(0, -20), Vector2(2.5, 12.5), Vector2(5, 13), Vector2(-9, 9), Vector2(-7, 11), Vector2(8, 9), Vector2(4, 14),
	Vector2(0, 18), Vector2(3, 19), Vector2(11, 9), Vector2(16, 14), Vector2(-8, -24), Vector2(-8, -22), Vector2(6, -16), Vector2(10, 14),
	Vector2(0, -14), Vector2(14, 14), Vector2(10, 16), Vector2(16, 8), Vector2(14, 5), Vector2(12, 12), Vector2(9, -9), Vector2(19, -20),
	Vector2(-18, -19), Vector2(-18, -15), Vector2(17, -10), Vector2(16, 12), Vector2(2, 16), Vector2(2, 19), Vector2(9, 12), Vector2(10, 15), Vector2(-10, -14), Vector2(-3, -14)]

var _placed: Dictionary[String, Array] = {}
var _taken: Array[Vector3] = []


func _init(p: WorldProps, parent: Node3D, seed_text: String) -> void:
	props = p
	root = parent
	rng.seed = hash(seed_text)
	noise.seed = int(rng.seed) & 0xffff
	noise.frequency = 0.021
	noise.fractal_octaves = 4
	body.name = "Solids"
	body.collision_layer = 1
	body.collision_mask = 0
	root.add_child(body)


# --- placement ----------------------------------------------------------------------------------

func place(key: String, pos: Vector3, yaw := 0.0, size := 1.0, tint := Color.WHITE, solid := true) -> void:
	if key.begins_with("@"):
		size *= WorldModels.size(key)
	put(key, Transform3D(Basis(Vector3.UP, yaw).scaled(Vector3.ONE * size), pos), tint, solid)


func put(key: String, xf: Transform3D, tint := Color.WHITE, solid := true) -> void:
	if not _placed.has(key):
		_placed[key] = []
	_placed[key].append([xf, tint])
	_taken.append(Vector3(xf.origin.x, xf.origin.z, 1.2))
	if not solid or Vector2(xf.origin.x, xf.origin.z).length() > PLAY_RADIUS + 4.0:
		return
	var c: Variant = props.collider(key)
	if c is Vector2:
		cylinder(xf, c.x, c.y)
	elif c is Vector3:
		box(xf, c)


func cylinder(xf: Transform3D, radius: float, height: float) -> void:
	var s := xf.basis.get_scale()
	var shape := CylinderShape3D.new()
	shape.radius = radius * maxf(s.x, s.z)
	shape.height = height * s.y
	_solid(shape, Transform3D(xf.basis.orthonormalized(), xf.origin + Vector3.UP * shape.height * 0.5))


func box(xf: Transform3D, size: Vector3) -> void:
	var shape := BoxShape3D.new()
	shape.size = size * xf.basis.get_scale()
	_solid(shape, Transform3D(xf.basis.orthonormalized(), xf.origin + Vector3.UP * shape.size.y * 0.5))


func _solid(shape: Shape3D, xf: Transform3D) -> void:
	var id := body.create_shape_owner(body)
	body.shape_owner_set_transform(id, xf)
	body.shape_owner_add_shape(id, shape)


## Yaw that turns a prop at `pos` to face the origin.
static func inward(pos: Vector3) -> float:
	return atan2(-pos.x, -pos.z)


func reserve(pos: Vector3, radius: float) -> void:
	_taken.append(Vector3(pos.x, pos.z, radius))


func scatter(keys: Array[String], count: int, near: float, far: float, gap: float, sizes := Vector2(0.85, 1.2), tint_spread := 0.08, tall := true) -> void:
	for i in count:
		for attempt in 12:
			var a := rng.randf() * TAU
			var r := sqrt(rng.randf_range(near * near, far * far))
			var p := Vector2(cos(a) * r, sin(a) * r)
			if tall and vista_half > 0.0:
				var along := p.dot(vista)
				if along > 0.0 and absf(p.cross(vista)) < vista_half + along * 0.12:
					continue
			if in_water(p, 1.0):
				continue
			if gap > 0.0 and not _is_free(p, gap):
				continue
			var y := height(p.x, p.y) - (0.15 if r > 37.0 else 0.0)
			var s := rng.randf_range(sizes.x, sizes.y)
			var tone := 1.0 + rng.randf_range(-tint_spread, tint_spread)
			var tint := Color(tone + rng.randf_range(-0.04, 0.04), tone, tone + rng.randf_range(-0.04, 0.02))
			place(keys[rng.randi() % keys.size()], Vector3(p.x, y, p.y), rng.randf() * TAU, s, tint)
			if gap <= 0.0:
				_taken.pop_back()
			break


func _is_free(p: Vector2, gap: float) -> bool:
	for spot in STORY_SPOTS:
		if spot.distance_squared_to(p) < 9.0:
			return false
	for t in _taken:
		if Vector2(t.x, t.y).distance_squared_to(p) < pow(gap * 0.5 + t.z, 2.0):
			return false
	return true


# --- land ---------------------------------------------------------------------------------------

## Signed distance past the shoreline; positive is water.
func shore(p: Vector2) -> float:
	if strip > 0.0:
		return absf(p.dot(shore_dir)) - strip
	if shore_dist == INF:
		return -1000.0
	var d := p.dot(shore_dir) - shore_dist
	return minf(d, river_width - d)


func in_water(p: Vector2, margin := 0.0) -> bool:
	return shore(p) > -margin


func height(x: float, z: float) -> float:
	var r := Vector2(x, z).length()
	if r <= 37.0:
		return 0.0
	var t := smoothstep(37.0, 95.0, r)
	var n := noise.get_noise_2d(x, z) * 0.5 + 0.5
	var land := t * hills * (0.35 + n * 1.1) + smoothstep(37.0, 44.0, r) * (n - 0.3) * minf(hills * 0.12, 1.2)
	var d := shore(Vector2(x, z))
	if d > -30.0:
		land *= smoothstep(0.0, -30.0, d)
		land -= smoothstep(1.0, 16.0, d) * 5.0
	return land


func build_ground(reach := 340.0, hole := false) -> void:
	var rings: Array[float] = [0.0, 6.0, 12.0, 18.0, 24.0, 30.0, 35.0, 37.0, 39.0, 41.5, 44.0, 47.0, 51.0, 56.0, 62.0, 70.0, 80.0, 92.0, 108.0, 130.0, 160.0, 200.0, 260.0, reach]
	var sides := 80
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for r in rings:
		if hole and r > 38.0:
			break
		for i in sides:
			var a := TAU * i / sides
			var x := cos(a) * r
			var z := sin(a) * r
			var h := height(x, z)
			var e := maxf(1.0, r * 0.03)
			var n := Vector3(height(x - e, z) - height(x + e, z), 2.0 * e, height(x, z - e) - height(x, z + e)).normalized() if r > 36.0 else Vector3.UP
			st.set_normal(n)
			st.add_vertex(Vector3(x, h, z))
	var used := 8 if hole else rings.size()
	for k in used - 1:
		for i in sides:
			var j := (i + 1) % sides
			var a := k * sides + i
			var b := k * sides + j
			var c := (k + 1) * sides + j
			var d := (k + 1) * sides + i
			for v: int in [a, d, c, a, c, b]:
				st.add_index(v)
	var node := mesh_node("Ground", st.commit(), ground)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Ring of distant hills. Fog does most of the work of setting them back.
func ridge(radius: float, low: float, high: float, tone: Color, open_dir := Vector2.ZERO, open_cos := 2.0) -> void:
	var m := WorldMesh.new()
	m.paint(tone, WorldMesh.Pattern.ROCK)
	var steps := 96
	var tops: Array[Vector3] = []
	var mids: Array[Vector3] = []
	var feet: Array[Vector3] = []
	for i in steps:
		var a := TAU * i / steps
		var dir := Vector2(cos(a), sin(a))
		var n := noise.get_noise_2d(dir.x * radius * 0.9 + 900.0, dir.y * radius * 0.9) * 0.5 + 0.5
		var n2 := noise.get_noise_2d(dir.x * radius * 2.6, dir.y * radius * 2.6 + 400.0)
		var h := lerpf(low, high, clampf(n * 1.5 - 0.25, 0.0, 1.0)) * (1.0 + n2 * 0.45)
		if open_cos < 1.5:
			h *= smoothstep(open_cos, open_cos - 0.25, dir.dot(open_dir))
		tops.append(Vector3(dir.x * radius * 1.12, h - 3.0, dir.y * radius * 1.12))
		mids.append(Vector3(dir.x * radius * (1.03 + n2 * 0.05), h * 0.45 - 3.0, dir.y * radius * (1.03 + n2 * 0.05)))
		feet.append(Vector3(dir.x * radius * 0.86, -9.0, dir.y * radius * 0.86))
	for i in steps:
		var j := (i + 1) % steps
		for pair: Array in [[feet, mids], [mids, tops]]:
			var a: Vector3 = pair[0][i]
			var b: Vector3 = pair[0][j]
			var c: Vector3 = pair[1][j]
			var d: Vector3 = pair[1][i]
			var n := (b - a).cross(d - a).normalized()
			if n.y < 0.0:
				n = -n
			m.quad(a, b, c, d, n)
	var made := ArrayMesh.new()
	m.commit(made, props.solid)
	var node := mesh_node("Ridge", made)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Ring of mountains from the ridge model, set back by fog.
func peaks(radius: float, size: float, count: int, tint := Color.WHITE) -> void:
	for i in count:
		var a := TAU * (i + rng.randf() * 0.35) / count
		var p := Vector3(cos(a), 0, sin(a)) * radius * rng.randf_range(0.95, 1.12)
		var turn := Basis(Vector3.UP, inward(p) + (PI if i % 2 else 0.0)).scaled_local(Vector3(TAU * radius / count / 78.0, size * rng.randf_range(0.8, 1.2), size))
		put("@mountain_ridge", Transform3D(turn, p + Vector3.DOWN * 2.0), tint, false)


func water(params: Dictionary, y := 0.07, reach := 420.0) -> MeshInstance3D:
	var mat := WorldProps._material("world_water")
	mat.set_shader_parameter("shore_dir", shore_dir)
	mat.set_shader_parameter("shore_dist", shore_dist if shore_dist < INF else 0.0)
	mat.set_shader_parameter("mirrored", strip)
	for k: String in params:
		mat.set_shader_parameter(k, params[k])
	var plane := PlaneMesh.new()
	plane.size = Vector2(reach * 2.0, reach * 2.0)
	plane.subdivide_width = 70
	plane.subdivide_depth = 70
	var node := mesh_node("Water", plane, mat)
	node.position.y = y
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node


func pool(center: Vector3, radius: float, params: Dictionary = {}) -> void:
	var mat := WorldProps._material("world_water")
	mat.set_shader_parameter("pool_radius", radius)
	mat.set_shader_parameter("pool_center", Vector2(center.x, center.z))
	mat.set_shader_parameter("surf", 0.05)
	mat.set_shader_parameter("flow", Vector2(0.12, 0.05))
	for k: String in params:
		mat.set_shader_parameter(k, params[k])
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * (radius * 2.0 + 2.0)
	var node := mesh_node("Pool", plane, mat)
	node.position = Vector3(center.x, center.y + 0.06, center.z)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func mesh_node(label: String, mesh: Mesh, material: Material = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.name = label
	node.mesh = mesh
	node.material_override = material
	root.add_child(node, true)
	return node


func light(pos: Vector3, tone: Color, energy: float, reach: float) -> void:
	var l := OmniLight3D.new()
	l.name = "Lamp"
	l.position = pos
	l.light_color = tone
	l.light_energy = energy
	l.omni_range = reach
	l.omni_attenuation = 1.2
	l.light_specular = 0.3
	l.set_meta("energy", energy)
	root.add_child(l, true)


## Drifting quads in a box: rain, dust, sparks, petals, smoke.
func particles(label: String, count: int, params: Dictionary, origin := Vector3.ZERO) -> void:
	var mat := WorldProps._material("world_particles")
	for k: String in params:
		mat.set_shader_parameter(k, params[k])
	var quad := QuadMesh.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = quad
	mm.instance_count = count
	for i in count:
		mm.set_instance_transform(i, Transform3D.IDENTITY)
		mm.set_instance_custom_data(i, Color(rng.randf(), rng.randf(), rng.randf(), rng.randf()))
	var node := MultiMeshInstance3D.new()
	node.name = label
	node.multimesh = mm
	node.material_override = mat
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.position = origin
	var extent: Vector3 = params.get("box", Vector3(60, 14, 60))
	node.custom_aabb = AABB(Vector3(-extent.x, -2.0, -extent.z), Vector3(extent.x * 2.0, extent.y + 4.0, extent.z * 2.0))
	root.add_child(node, true)


## Turns everything placed into one MultiMesh per kind of prop.
func finish(shadow_reach := 95.0) -> void:
	for key in _placed:
		if key.begins_with("@"):
			_models(key, _placed[key])
			continue
		var near: Array = []
		var far: Array = []
		for item: Array in _placed[key]:
			var o: Vector3 = item[0].origin
			(near if Vector2(o.x, o.z).length() < shadow_reach else far).append(item)
		_multimesh(key, near, true)
		_multimesh(key, far, false)
	_placed.clear()


func _multimesh(key: String, items: Array, shadows: bool) -> void:
	if items.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = props.mesh(key)
	mm.instance_count = items.size()
	for i in items.size():
		mm.set_instance_transform(i, items[i][0])
		mm.set_instance_color(i, items[i][1])
	var node := MultiMeshInstance3D.new()
	node.name = key.replace(":", "_")
	node.multimesh = mm
	if key.begins_with("puff"):
		node.material_override = cloud
		shadows = false
		node.custom_aabb = AABB(Vector3(-400, -200, -400), Vector3(800, 400, 800)) # They drift in the shader.
	var soft := key.begins_with("grass") or key.begins_with("flowers") or key.begins_with("lotus") or key.begins_with("far_") or key.begins_with("fire")
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows and not soft else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	root.add_child(node, true)


## Trees stand alone so each can change to its light version with distance. Everything else is one MultiMesh per kind and,
## for scattered things, per eighth of the ground, so what is behind or far away costs little.
func _models(key: String, items: Array) -> void:
	var file := WorldModels.base(key)
	if not file in WorldModels.TREES:
		_batch(key, items)
		return
	var far := key.replace(file, file + "_far")
	var distant: Array = []
	for item: Array in items:
		var xf: Transform3D = item[0]
		if Vector2(xf.origin.x, xf.origin.z).length() < PLAY_RADIUS + 12.0:
			for piece: Array in props.models.pieces(key):
				leaves.append([piece[0], (xf * (piece[1] as Transform3D)).affine_inverse()])
				var crown: AABB = xf * ((piece[1] as Transform3D) * (piece[0] as Mesh).get_aabb())
				var trim := Vector3(crown.size.x * 0.1, 0, crown.size.z * 0.1)
				canopies.append(AABB(crown.position + trim + Vector3.UP * crown.size.y * 0.4, Vector3(crown.size.x * 0.8, crown.size.y * 0.6, crown.size.z * 0.8)))
		if Vector2(xf.origin.x, xf.origin.z).length() < TREE_REACH + PLAY_RADIUS - 8.0:
			# One box for both, as the distance is taken to its middle: otherwise neither or both would show.
			var bounds: AABB = props.models.pieces(key)[0][0].get_aabb()
			_tree(key, xf, 0.0, TREE_REACH, bounds)
			_tree(far, xf, TREE_REACH, 0.0, bounds)
		else:
			distant.append(item)
	_batch(far, distant)


func _batch(key: String, items: Array) -> void:
	var file := WorldModels.base(key)
	var reach: float = WorldModels.REACH.get(file, 0.0)
	var spread := reach > 0.0 or items.size() > 11 and WorldModels.SWAY.has(file.trim_suffix("_far"))
	var groups: Dictionary[int, Array] = {}
	for item: Array in items:
		var o: Vector3 = item[0].origin
		var sector := int((atan2(o.z, o.x) + PI) / TAU * 7.99) + (8 * int(Vector2(o.x, o.z).length() / 22.0) if reach > 0.0 else 0) if spread else 0
		if not groups.has(sector):
			groups[sector] = []
		groups[sector].append(item)
	for group: Array in groups.values():
		for piece: Array in props.models.pieces(key):
			var middle := Vector3.ZERO
			for item: Array in group:
				middle += (item[0] as Transform3D).origin / group.size()
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_colors = true
			mm.mesh = piece[0]
			mm.instance_count = group.size()
			for i in group.size():
				var xf: Transform3D = group[i][0] * (piece[1] as Transform3D)
				xf.origin -= middle
				mm.set_instance_transform(i, xf)
				mm.set_instance_color(i, group[i][1])
			var node := MultiMeshInstance3D.new()
			node.name = key.trim_prefix("@").replace(":", "_").replace("/", "_")
			node.multimesh = mm
			node.position = middle
			node.lod_bias = 0.6
			if reach > 0.0:
				node.visibility_range_end = reach
				node.visibility_range_end_margin = 3.0
			if middle.length() > 110.0 or file in ["grass_clump", "lotus_cluster", "mountain_ridge"] or file.ends_with("_far"):
				node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			root.add_child(node, true)
			if file in ["fern", "grass_clump", "shrub", "flower_hedge"]:
				for i in group.size():
					if (group[i][0] as Transform3D).origin.length() < PLAY_RADIUS:
						soft.append([node, i])


func _tree(key: String, xf: Transform3D, from: float, to: float, bounds: AABB) -> void:
	for piece: Array in props.models.pieces(key):
		var node := MeshInstance3D.new()
		node.name = key.trim_prefix("@").replace(":", "_")
		node.mesh = piece[0]
		node.transform = xf * (piece[1] as Transform3D)
		node.lod_bias = 0.6
		node.visibility_range_begin = from
		node.visibility_range_end = to
		node.custom_aabb = bounds
		if from > 0.0:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(node, true)
