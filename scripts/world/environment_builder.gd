class_name EnvironmentBuilder
extends Node3D
## Builds a place of the story in code: land, props, sky, light, weather and the walls of the play area.

const DEFAULT := "forest"
const WALL_RADIUS := 38.0
const REPLACEMENT_DIR := "res://assets/environments/"

var environment := ""
var time := ""
var weather := ""

var _props: WorldProps
var canopies: Array[AABB] = []
var _leaves: Array[Array] = []
var _soft: Array[Array] = []
var _root: Node3D
var _sun: DirectionalLight3D
var _lamps: Array[OmniLight3D] = []
var _clock := 0.0
var _next_flash := 6.0
var _flash := 0.0


## One of the world's own models, such as "leaf_hut", for a scene that needs one more. "couch" is the
## bed of the palace chamber.
func piece_of(file: String) -> Node3D:
	var made := Node3D.new()
	if file == "flames":
		for i in 9:
			var fire := MeshInstance3D.new()
			fire.mesh = _props.mesh("fire")
			fire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			fire.extra_cull_margin = 2.0
			# Highest in the middle, licking lower at the edges.
			var out := absf(i - 4.0) / 4.0
			fire.position = Vector3((i - 4.0) * 0.17, 0, 0.3 * sin(i * 2.4))
			fire.scale = Vector3.ONE * (0.95 - 0.5 * out + 0.18 * sin(i * 3.7))
			made.add_child(fire)
		return made
	for piece: Array in _props.models.pieces("@royal_chamber/Couch" if file == "couch" else "@" + file):
		var node := MeshInstance3D.new()
		node.mesh = piece[0]
		node.transform = piece[1]
		made.add_child(node)
	return made


## Clears whatever stood before, then builds. Unknown names fall back rather than leave an empty world.
func build(p_environment: String, p_time: String, p_weather: String) -> void:
	environment = _known(p_environment, WorldSets.IDS, DEFAULT)
	time = _known(p_time, WorldLight.TIMES.keys(), "day")
	weather = _known(p_weather, ["clear", "dust", "rain", "storm", "mist"], "clear")
	clear()
	if _props == null:
		_props = WorldProps.new()
	var seed_text := "shastrabhrit/" + environment
	canopies = []
	_leaves = []
	_soft = []
	_root = Node3D.new()
	_root.name = "World"
	var stage := WorldStage.new(_props, _root, seed_text)
	stage.ground = WorldProps._material("world_ground")
	stage.cloud = WorldProps._material("world_cloud")
	var look: Dictionary = {}
	var own_light := false
	var model := replacement_scene_path(environment)
	var scene: Node = (load(model) as PackedScene).instantiate() if model != "" else null
	if scene != null:
		scene.name = "Model"
		_root.add_child(scene)
		own_light = not scene.find_children("*", "WorldEnvironment", true, false).is_empty()
	else:
		look = WorldSets.compose(environment, stage)
		if look.has("deck"):
			_cloud_deck(stage, look["deck"])
		stage.finish()
		canopies = stage.canopies
		_leaves = stage.leaves
		_soft = stage.soft
	_floor_and_wall(stage.body)
	_sun = null
	if not own_light:
		_sun = WorldLight.apply(_root, stage, look, time, weather, float(hash(seed_text) % 997) * 0.1)
	_lamps.clear()
	for child in _root.get_children():
		if child is OmniLight3D:
			_lamps.append(child)
	_flash = 0.0
	_next_flash = 5.0
	add_child(_root)


## Path of a hand-made model that takes the place of the procedural set, or "" when there is none.
## Its floor should be at y = 0; the floor collider, outer wall, sky and weather are still added here.
func replacement_scene_path(p_environment: String) -> String:
	for ending: String in [".glb", ".tscn"]:
		var path := REPLACEMENT_DIR + p_environment + ending
		if ResourceLoader.exists(path, "PackedScene"):
			return path
	return ""


## Presses flat the ferns and grass where someone falls, who would otherwise lie inside them.
func flatten(at: Vector3, radius: float) -> void:
	for plant in _soft:
		var node: MultiMeshInstance3D = plant[0]
		var xf := node.multimesh.get_instance_transform(plant[1])
		var spot := node.position + xf.origin
		if Vector2(spot.x - at.x, spot.z - at.z).length() < radius:
			_press(plant)


## Clears the bushes and ferns, but not the grass, from where someone stands.
func part(at: Vector3, radius: float) -> void:
	for plant in _soft:
		var node: MultiMeshInstance3D = plant[0]
		if node.name.begins_with("grass"):
			continue
		var xf := node.multimesh.get_instance_transform(plant[1])
		var spot := node.position + xf.origin
		# A great bush reaches further than a fern.
		var reach := radius + (xf.basis.x.length() if node.name.begins_with("shrub") else 0.3)
		if Vector2(spot.x - at.x, spot.z - at.z).length() < reach:
			_press(plant)


func _press(plant: Array) -> void:
	var mesh: MultiMesh = (plant[0] as MultiMeshInstance3D).multimesh
	var xf := mesh.get_instance_transform(plant[1])
	if xf.basis.y.length() > 0.1:
		mesh.set_instance_transform(plant[1], xf.scaled_local(Vector3(0.6, 0.02, 0.6)))


func clear() -> void:
	_lamps.clear()
	_sun = null
	if _root != null and is_instance_valid(_root):
		# Out of the tree at once, so two skies or two floors never overlap for a frame.
		remove_child(_root)
		_root.queue_free()
	_root = null


func _known(value: String, allowed: Array, fallback: String) -> String:
	if value in allowed:
		return value
	push_warning("EnvironmentBuilder: unknown '%s', using '%s'" % [value, fallback])
	return fallback


func _floor_and_wall(body: StaticBody3D) -> void:
	var slab := BoxShape3D.new()
	slab.size = Vector3(100.0, 4.0, 100.0)
	var id := body.create_shape_owner(body)
	body.shape_owner_set_transform(id, Transform3D(Basis.IDENTITY, Vector3(0, -2.0, 0)))
	body.shape_owner_add_shape(id, slab)
	var sides := 32
	var panel := BoxShape3D.new()
	panel.size = Vector3(2.0 * (WALL_RADIUS + 1.0) * tan(PI / sides) + 0.1, 60.0, 1.0)
	for i in sides:
		var a := TAU * i / sides
		var out := Vector3(cos(a), 0, sin(a))
		var wall := body.create_shape_owner(body)
		body.shape_owner_set_transform(wall, Transform3D(Basis(Vector3.UP, atan2(out.x, out.z)), out * (WALL_RADIUS + 0.5) + Vector3.UP * 26.0))
		body.shape_owner_add_shape(wall, panel)


func _cloud_deck(stage: WorldStage, opacity: float) -> void:
	var mat := WorldProps._material("world_cloud")
	mat.set_shader_parameter("deck", true)
	mat.set_shader_parameter("opacity", opacity)
	mat.set_shader_parameter("drift", 9.0)
	var plane := PlaneMesh.new()
	plane.size = Vector2(84.0, 84.0)
	for layer in 2:
		var node := stage.mesh_node("CloudFloor", plane, mat)
		node.position.y = -0.04 - 0.5 * layer
		node.rotation.y = 1.9 * layer
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func _process(delta: float) -> void:
	_clock += delta
	for i in _lamps.size():
		var lamp := _lamps[i]
		var base: float = lamp.get_meta("energy", 1.0)
		lamp.light_energy = base * (0.93 + 0.05 * sin(_clock * 7.3 + i * 2.1) + 0.04 * sin(_clock * 12.7 + i))
	if weather == "storm" and _sun != null:
		# One soft swell of light every several seconds; never a rapid strobe.
		if _clock > _next_flash:
			_flash = 1.0
			_next_flash = _clock + randf_range(7.0, 15.0)
		_flash = maxf(0.0, _flash - delta * 1.8)
		_sun.light_energy = float(_sun.get_meta("energy", 1.0)) + 1.0 * _flash * _flash


## Whether a branch or the leaves of a tree hide one point from another.
func leaf_between(from: Vector3, to: Vector3) -> bool:
	for i in canopies.size():
		if canopies[i].grow(0.6).intersects_segment(from, to) or canopies[i].has_point(from):
			var into: Transform3D = _leaves[i][1]
			if not (_leaves[i][0] as Mesh).generate_triangle_mesh().intersect_segment(into * from, into * to).is_empty():
				return true
	return false
