extends SceneTree
## godot --headless --path . -s tests/test_world.gd
## Builds every environment and checks the floor, the wall, the clear centre, the story's marks and that nothing leaks.

const WEATHERS: Array[String] = ["clear", "dust", "rain", "storm", "mist"]
const MAX_TRIANGLES := 300000
const MAX_BUILD_MS := 1000

var failures := 0
var builder: EnvironmentBuilder


func _initialize() -> void:
	_run.call_deferred()


func _check(ok: bool, what: String) -> void:
	if not ok:
		failures += 1
		printerr("FAIL ", what)


func _run() -> void:
	builder = EnvironmentBuilder.new()
	root.add_child(builder)
	var contract := FileAccess.get_file_as_string("res://docs/CONTRACT.md")
	var listed := contract.get_slice("Environments: ", 1).get_slice("\nTimes:", 0).replace("\n", " ").split(" ", false)
	_check(listed.size() > 0, "contract lists environments")
	for id in listed:
		_check(id in WorldSets.IDS, "contract environment %s is built" % id)
	var marks := _story_marks()
	var times: Array = WorldLight.TIMES.keys()
	for i in WorldSets.IDS.size():
		var id := WorldSets.IDS[i]
		var began := Time.get_ticks_msec()
		builder.build(id, times[i % 4], WEATHERS[i % 5])
		var took := Time.get_ticks_msec() - began
		await _settle()
		_check(took < MAX_BUILD_MS, "%s builds in %d ms" % [id, took])
		_check(builder.environment == id, "%s is not replaced by a fallback" % id)
		_check(builder.get_child_count() == 1, "%s leaves one world standing" % id)
		_physics(id)
		for mark: Array in marks.get(id, []):
			_check(_free_at(mark[1], 0.45), "%s: %s at %s is clear" % [id, mark[0], mark[1]])
		if builder.replacement_scene_path(id) == "":
			var count := _triangles(builder)
			_check(count > 3000 and count < MAX_TRIANGLES, "%s has %d triangles" % [id, count])
			print("%-17s %4d ms  %6d triangles" % [id, took, count])
	builder.build("city", "day", "clear")
	await _settle()
	_check(not _free_at(Vector2.ZERO, 34.0), "the clearance probe does find solid props")
	await _every_light()
	await _no_leak()
	_check(builder.replacement_scene_path("no_such_place") == "", "no replacement for an unknown place")
	builder.build("no_such_place", "noon", "snow")
	_check(builder.environment == EnvironmentBuilder.DEFAULT, "unknown names fall back")
	builder.free()
	await process_frame
	print("test_world: %s" % ("ok" if failures == 0 else "%d failed" % failures))
	quit(0 if failures == 0 else 1)


func _settle() -> void:
	await process_frame
	await physics_frame
	await physics_frame


func _space() -> PhysicsDirectSpaceState3D:
	return builder.get_world_3d().direct_space_state


func _physics(id: String) -> void:
	for k in 60:
		var a := k * 2.39996
		var r := 34.9 * sqrt((k + 0.5) / 60.0)
		var p := Vector3(cos(a) * r, 0, sin(a) * r)
		var down := PhysicsRayQueryParameters3D.create(p + Vector3.UP * 0.5, p + Vector3.DOWN * 3.0, 1)
		down.hit_from_inside = false
		var hit := _space().intersect_ray(down)
		# A mark inside a prop starts the ray in that prop; the floor below must still be there.
		_check(not hit.is_empty() and hit["position"].y > -0.01 and hit["position"].y < 0.5, "%s floor at %s" % [id, p])
	for k in 24:
		var a := TAU * k / 24.0
		var out := Vector3(cos(a), 0, sin(a))
		var ray := PhysicsRayQueryParameters3D.create(out * 36.5 + Vector3.UP * 12.0, out * 45.0 + Vector3.UP * 12.0, 1)
		var hit := _space().intersect_ray(ray)
		_check(not hit.is_empty(), "%s wall at %d degrees" % [id, rad_to_deg(a)])
	_check(_free_at(Vector2.ZERO, 11.9), "%s keeps the centre clear" % id)


func _free_at(p: Vector2, radius: float) -> bool:
	var shape := CylinderShape3D.new()
	shape.radius = radius
	shape.height = 6.0
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	query.collision_mask = 1
	query.transform = Transform3D(Basis.IDENTITY, Vector3(p.x, 3.1, p.y))
	return _space().intersect_shape(query, 4).is_empty()


## Where the story stands or sends anyone, by the environment in force at that beat.
func _story_marks() -> Dictionary:
	var out: Dictionary = {}
	for file in DirAccess.get_files_at("res://data/kandas"):
		if not file.ends_with(".json"):
			continue
		var kanda: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://data/kandas/" + file))
		if not kanda is Dictionary:
			continue
		for scene: Dictionary in kanda["scenes"]:
			var place: String = scene["environment"]
			for member: Dictionary in scene["cast"]:
				_mark(out, place, scene["id"] + " " + member["id"], member["at"])
			for beat: Dictionary in scene["beats"]:
				if beat["type"] == "set":
					place = beat.get("environment", place)
				elif beat.has("to"):
					_mark(out, place, scene["id"] + " to", beat["to"])
				elif beat["type"] == "enter":
					_mark(out, place, scene["id"] + " " + beat["actor"]["id"], beat["actor"]["at"])
	return out


func _mark(out: Dictionary, place: String, what: String, at: Array) -> void:
	if not out.has(place):
		out[place] = []
	out[place].append([what, Vector2(at[0], at[1])])


func _triangles(node: Node) -> int:
	var total := 0
	if node is MultiMeshInstance3D:
		var mm := (node as MultiMeshInstance3D).multimesh
		total += _mesh_triangles(mm.mesh) * mm.instance_count
	elif node is MeshInstance3D:
		total += _mesh_triangles((node as MeshInstance3D).mesh)
	for child in node.get_children():
		total += _triangles(child)
	return total


func _mesh_triangles(mesh: Mesh) -> int:
	var total := 0
	for s in mesh.get_surface_count():
		if mesh is ArrayMesh:
			var am := mesh as ArrayMesh
			total += (am.surface_get_array_index_len(s) if am.surface_get_array_index_len(s) > 0 else am.surface_get_array_len(s)) / 3
		else:
			total += (mesh.surface_get_arrays(s)[Mesh.ARRAY_INDEX] as PackedInt32Array).size() / 3
	return total


func _every_light() -> void:
	for t: String in WorldLight.TIMES:
		for w in WEATHERS:
			builder.build("sky_chariot" if w == "mist" else "seashore", t, w)
			await process_frame
			var skies := builder.find_children("*", "WorldEnvironment", true, false)
			var suns := builder.find_children("*", "DirectionalLight3D", true, false)
			_check(skies.size() == 1 and suns.size() == 1, "%s %s has one sky and one sun" % [t, w])


func _no_leak() -> void:
	builder.build("ashram", "day", "clear")
	await _settle()
	var nodes := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var inside := _signature()
	for i in 6:
		builder.build(["city", "ashram", "cave", "ashram"][i % 4], "night", "rain")
	builder.build("ashram", "day", "clear")
	await _settle()
	await process_frame
	_check(Performance.get_monitor(Performance.OBJECT_NODE_COUNT) == nodes, "rebuilding keeps the node count (%d, was %d)" % [Performance.get_monitor(Performance.OBJECT_NODE_COUNT), nodes])
	_check(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) == 0, "no orphan nodes")
	_check(_signature() == inside, "the same place is built the same way twice")


func _signature() -> int:
	var parts: Array = []
	for node in builder.find_children("*", "MultiMeshInstance3D", true, false):
		var mm := (node as MultiMeshInstance3D).multimesh
		parts.append([String(node.name), mm.instance_count, mm.get_instance_transform(mm.instance_count - 1).origin])
	return hash(parts)
