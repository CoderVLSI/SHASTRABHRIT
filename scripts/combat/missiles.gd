class_name Missiles
extends Node3D
## Pooled projectiles: arrows, astras, spears, rocks and trees. They fly for real and are tested
## against upright bodies along the whole step, so fast ones do not pass through.

signal hit(missile: Missile, fighter: Fighter)
signal landed(missile: Missile, at: Vector3)
signal shot_down(missile: Missile, by: Missile)

const LIMIT := 42.0
const TRAILS := {"arrow": Color(1, 1, 1, 0.16), "agneya": Color(1, 0.45, 0.1, 0.5), "varuna": Color(0.3, 0.6, 1, 0.5),
	"vayavya": Color(0.8, 0.95, 1, 0.35), "naga": Color(0.4, 0.9, 0.35, 0.45), "brahma": Color(1, 0.9, 0.5, 0.65),
	"manava": Color(1, 0.95, 0.8, 0.45), "aindra": Color(1, 0.65, 0.2, 0.6)}


class Missile:
	var node: Node3D
	## The model shown, and the weapon it counts as.
	var model := ""
	var weapon := ""
	var team := 0
	var from_player := false
	var owner: Fighter
	var velocity := Vector3.ZERO
	var gravity := 0.0
	var damage := 0.0
	var radius := 0.12
	var life := 0.0
	var pierce := false
	var struck: Array[Fighter] = []
	## Followed while alive, turning at `turn` radians per second.
	var homing: Fighter
	var turn := 0.0
	## Rocks, trees and serpents can be shot out of the air.
	var fragile := false
	## Falls to a marked spot and only matters where it lands.
	var falling := false
	var spin := Vector3.ZERO
	var stuck := 0.0


var fighters: Array[Fighter] = []
var active: Array[Missile] = []
var _free := {}
var _ray := PhysicsRayQueryParameters3D.new()

static var _rock: Mesh
static var _tree: Array[Mesh] = []
static var _trail_mesh: CylinderMesh
static var _trail_materials := {}


func _init() -> void:
	name = "Missiles"
	_ray.collision_mask = 1


func launch(model: String, weapon: String, from: Vector3, velocity: Vector3) -> Missile:
	var missile: Missile
	var pool: Array = _free.get_or_add(model, [])
	if pool.is_empty():
		missile = Missile.new()
		missile.model = model
		missile.node = _model(model)
		add_child(missile.node)
	else:
		missile = pool.pop_back()
	missile.weapon = weapon
	missile.team = 0
	missile.velocity = velocity
	missile.gravity = 0.0
	missile.radius = 0.12
	missile.life = 5.0
	missile.pierce = false
	missile.struck.clear()
	missile.homing = null
	missile.turn = 0.0
	missile.fragile = false
	missile.falling = false
	missile.from_player = false
	missile.owner = null
	missile.spin = Vector3.ZERO
	missile.stuck = 0.0
	missile.node.visible = true
	missile.node.scale = Vector3.ONE
	missile.node.global_position = from
	_point(missile)
	active.append(missile)
	return missile


func _point(missile: Missile) -> void:
	if missile.spin == Vector3.ZERO and missile.velocity.length_squared() > 0.01:
		var direction := missile.velocity.normalized()
		var turn := Quaternion(Vector3.UP, direction) if direction.y > -0.999 else Quaternion(Vector3.RIGHT, PI)
		missile.node.global_basis = Basis(turn)


func _physics_process(delta: float) -> void:
	for i in range(active.size() - 1, -1, -1):
		if i >= active.size():
			continue
		var missile := active[i]
		if missile.stuck > 0.0:
			missile.stuck -= delta
			if missile.stuck <= 0.0:
				_retire(missile)
			continue
		missile.life -= delta
		if missile.life <= 0.0:
			_retire(missile)
			continue
		_step(missile, delta)


func _step(missile: Missile, delta: float) -> void:
	var from := missile.node.global_position
	if missile.homing and not missile.homing.out:
		var pace := missile.velocity.length()
		var wanted := (missile.homing.actor.chest() - from).normalized()
		var now := missile.velocity / pace
		var angle := now.angle_to(wanted)
		if angle > 0.001:
			now = now.slerp(wanted, minf(1.0, missile.turn * delta / angle)) if angle < 3.1 else now.rotated(Vector3.UP, missile.turn * delta)
		missile.velocity = now * pace
	missile.velocity.y -= missile.gravity * delta
	var to := from + missile.velocity * delta

	if missile.team == 0 and _meet_others(missile, from, to):
		return
	if not missile.falling:
		var best: Fighter = null
		var best_t := 2.0
		for fighter in fighters:
			if fighter.team == missile.team or fighter.out or fighter.actor == null or missile.struck.has(fighter):
				continue
			var t := _crossing(from, to, fighter.actor, missile.radius)
			if t < best_t:
				best_t = t
				best = fighter
		# Scenery stops an arrow, but not one that a body has already stopped.
		_ray.from = from
		_ray.to = to
		var wall := get_world_3d().direct_space_state.intersect_ray(_ray)
		if not wall.is_empty() and (best == null or from.distance_to(wall["position"]) < from.distance_to(from.lerp(to, best_t))):
			_land(missile, wall["position"])
			return
		if best:
			missile.node.global_position = from.lerp(to, best_t)
			missile.struck.append(best)
			hit.emit(missile, best)
			if not missile.pierce:
				_retire(missile)
				return
	if to.y <= 0.0:
		_land(missile, from.lerp(to, clampf(from.y / maxf(0.001, from.y - to.y), 0.0, 1.0)))
		return
	if Vector2(to.x, to.z).length() > LIMIT:
		_retire(missile)
		return
	missile.node.global_position = to
	if missile.spin != Vector3.ZERO:
		missile.node.rotation += missile.spin * delta
	else:
		_point(missile)


## Where along the step (0 to 1) the missile meets an upright body, or 2 for a miss.
func _crossing(from: Vector3, to: Vector3, actor: Actor, margin: float) -> float:
	var base := actor.global_position
	var step := Vector2(to.x - from.x, to.z - from.z)
	var toward := Vector2(base.x - from.x, base.z - from.z)
	var t := clampf(toward.dot(step) / maxf(0.000001, step.length_squared()), 0.0, 1.0)
	if (toward - step * t).length() > actor.radius + margin:
		return 2.0
	var y := lerpf(from.y, to.y, t)
	return t if y > base.y - 0.1 and y < base.y + actor.height + margin else 2.0


func _meet_others(missile: Missile, from: Vector3, to: Vector3) -> bool:
	for other in active:
		if not other.fragile or other.team == missile.team or other.stuck > 0.0:
			continue
		var place := other.node.global_position
		var t := clampf((place - from).dot(to - from) / maxf(0.000001, from.distance_squared_to(to)), 0.0, 1.0)
		if from.lerp(to, t).distance_to(place) < other.radius + missile.radius + 0.25:
			shot_down.emit(other, missile)
			_retire(other)
			if not missile.pierce:
				_retire(missile)
				return true
			return false
	return false


func _land(missile: Missile, at: Vector3) -> void:
	missile.node.global_position = at
	landed.emit(missile, at)
	if missile.model in ["arrow", "spear"] and missile.life > 0.0:
		missile.stuck = 4.0
		missile.fragile = false
	else:
		_retire(missile)


func _retire(missile: Missile) -> void:
	missile.stuck = 0.0
	missile.life = 0.0
	missile.owner = null
	missile.homing = null
	missile.struck.clear()
	missile.node.visible = false
	active.erase(missile)
	var pool: Array = _free[missile.model]
	if not pool.has(missile):
		pool.append(missile)


## Wind scatters whatever the enemy has in the air.
func scatter(at: Vector3, radius: float) -> void:
	for i in range(active.size() - 1, -1, -1):
		var missile := active[i]
		if missile.team == 1 and missile.node.global_position.distance_to(at) < radius:
			_retire(missile)


func clear() -> void:
	for i in range(active.size() - 1, -1, -1):
		_retire(active[i])


# --- Models ------------------------------------------------------------------

func _model(model: String) -> Node3D:
	var node: Node3D
	match model:
		"rock":
			node = _mesh_node(_rock_mesh())
		"tree":
			node = Node3D.new()
			for mesh in _tree_meshes():
				node.add_child(_mesh_node(mesh))
			node.get_child(1).position.y = 1.5
			node.get_child(2).position.y = 2.4
		_:
			node = WeaponRack.model(model)
	if TRAILS.has(model):
		node.add_child(_trail(model))
	return node


static func _mesh_node(mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	return node


static func _trail(model: String) -> MeshInstance3D:
	if _trail_mesh == null:
		_trail_mesh = CylinderMesh.new()
		_trail_mesh.top_radius = 0.035
		_trail_mesh.bottom_radius = 0.0
		_trail_mesh.height = 1.6
		_trail_mesh.radial_segments = 6
		_trail_mesh.rings = 1
	if not _trail_materials.has(model):
		var material := StandardMaterial3D.new()
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color = TRAILS[model]
		_trail_materials[model] = material
	var trail := _mesh_node(_trail_mesh)
	trail.material_override = _trail_materials[model]
	trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	trail.position.y = -0.7
	return trail


static func _plain(color: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = 0.95
	return material


static func _rock_mesh() -> Mesh:
	if _rock == null:
		var sphere := SphereMesh.new()
		sphere.radius = 0.55
		sphere.height = 0.95
		sphere.radial_segments = 8
		sphere.rings = 5
		var tool := SurfaceTool.new()
		var random := RandomNumberGenerator.new()
		random.seed = 7
		var arrays := sphere.get_mesh_arrays()
		var points: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
		# Seam vertices share a place, so the bump comes from the place and not from the order.
		for i in points.size():
			random.seed = hash(points[i].snapped(Vector3.ONE * 0.01))
			points[i] *= random.randf_range(0.8, 1.12)
		tool.begin(Mesh.PRIMITIVE_TRIANGLES)
		tool.set_smooth_group(-1)
		for index: int in arrays[Mesh.ARRAY_INDEX]:
			tool.add_vertex(points[index])
		tool.generate_normals()
		tool.set_material(_plain(Color(0.42, 0.38, 0.34)))
		_rock = tool.commit()
	return _rock


static func _tree_meshes() -> Array[Mesh]:
	if _tree.is_empty():
		var trunk := CylinderMesh.new()
		trunk.top_radius = 0.13
		trunk.bottom_radius = 0.26
		trunk.height = 3.4
		trunk.radial_segments = 8
		trunk.material = _plain(Color(0.32, 0.21, 0.13))
		_tree.append(trunk)
		for radius: float in [1.05, 0.75]:
			var crown := SphereMesh.new()
			crown.radius = radius
			crown.height = radius * 1.7
			crown.radial_segments = 9
			crown.rings = 5
			crown.material = _plain(Color(0.16, 0.34, 0.13))
			_tree.append(crown)
	return _tree
