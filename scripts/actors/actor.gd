class_name Actor
extends CharacterBody3D
## A character: model, collision, procedural animation, weapons in hand and health.
## +Z is forward. Movement is given as `drive`; the legs follow the real speed.

## One-shots emit when they end; held poses when they are reached; walk and run after one stride.
signal anim_done(anim: String)
signal arrived
signal damaged(amount: float)
signal died

const DIR := "res://assets/characters/"
const GRAVITY := 22.0
## Actions that need the whole body even while the actor is moving.
const FULL_BODY: Array[String] = ["fall", "kneel", "sit", "grieve", "leap", "dodge", "bow_down", "bound", "roar", "embrace"]
## Both hands are wanted, so whatever they hold is put away.
const EMPTY_HANDED: Array[String] = ["pray", "embrace", "bow_down", "grieve", "sit"]
const LOCOMOTION: Array[String] = ["idle", "walk", "run"]

var id := ""
var display_name := ""
var hp := 100.0
var max_hp := 100.0
var weapon := ""
## Seconds left in which blows do nothing.
var invulnerable := 0.0
## Wanted ground velocity in world space.
var drive := Vector3.ZERO
## Extra velocity from blows and winds; it fades by itself.
var shove := Vector3.ZERO
## Direction to face; zero leaves the heading alone.
var facing := Vector3.ZERO
var turn_speed := 11.0
## Height and body radius in metres, after scaling.
var height := 1.9
var radius := 0.35
var skeleton: Skeleton3D
## 0 to 1, how far the bow is drawn.
var draw := 0.0

var _visual: Node3D
var _mesh: MeshInstance3D
var _poses: PoseLibrary
var _creature := false
var _lower: AnimationPlayer
var _upper: AnimationPlayer
var _aim: AimModifier
var _action := ""
var _action_speed := 1.0
var _action_left := 0.0
var _reported := true
var _loop := ""
var _lower_clip := ""
var _upper_clip := ""
var _sockets := {}
var _held: Array[Node3D] = []
## True while both hands bear something from assets/props.
var _bearing := false
var _bow_mesh: MeshInstance3D
var _nocked: Node3D
var _nocked_kind := ""
var _walk_goal := Vector3.INF
var _walk_speed := 0.0
var _walk_time := 0.0
var _flash := 0.0

static var _tints := {}
static var _flash_material: StandardMaterial3D


static func create(spec: Dictionary) -> Actor:
	var actor := Actor.new()
	actor._setup(spec)
	return actor


func _setup(spec: Dictionary) -> void:
	id = str(spec.get("id", spec.get("model", "")))
	display_name = str(spec.get("name", id.capitalize()))
	name = id if id != "" else "Actor"
	var model := str(spec.get("model", "Rama"))
	if not ResourceLoader.exists(DIR + model + ".glb"):
		push_error("No character model: " + model)
		model = "Rama"
	var factor := float(spec.get("scale", 1.0))
	_visual = (load(DIR + model + ".glb") as PackedScene).instantiate()
	_visual.scale = Vector3.ONE * factor
	add_child(_visual)
	skeleton = _visual.get_node("Skeleton3D")
	_mesh = skeleton.get_child(0)
	var box := _mesh.get_aabb()
	height = box.end.y * factor
	var imported: AnimationPlayer = _visual.get_node("AnimationPlayer")
	_creature = skeleton.find_bone("Hips") < 0
	if _creature:
		radius = clampf(height * 0.23, 0.1, 0.9)
		_lower = _player(CreatureLibrary.for_model(model, skeleton, imported))
	else:
		_poses = PoseLibrary.for_model(model, skeleton, imported)
		radius = 0.33 * _poses.size * factor
		_lower = _player(_poses.lower)
		_upper = _player(_poses.upper)
		_aim = AimModifier.new()
		_aim.active = false
		skeleton.add_child(_aim)
	_visual.remove_child(imported)
	imported.free()

	collision_layer = 2
	collision_mask = 1
	var capsule := CapsuleShape3D.new()
	capsule.radius = radius
	capsule.height = maxf(height * 0.96, radius * 2.0)
	var shape := CollisionShape3D.new()
	shape.shape = capsule
	shape.position.y = capsule.height * 0.5
	add_child(shape)

	if spec.has("tint"):
		_tint(Color.from_string(str(spec["tint"]), Color.WHITE))
	if spec.has("at"):
		position = Vector3(float(spec["at"][0]), 0, float(spec["at"][1]))
	rotation.y = deg_to_rad(float(spec.get("face", 0.0)))
	equip(str(spec["weapon"]) if spec.get("weapon") != null else "")
	_bear(spec.get("carry", []))
	_animate()


func _player(library: AnimationLibrary) -> AnimationPlayer:
	var player := AnimationPlayer.new()
	player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_PHYSICS
	player.add_animation_library("", library)
	_visual.add_child(player)
	return player


## Dark tints are lifted so that vertex colours still read.
func _tint(tint: Color) -> void:
	var peak := maxf(0.05, maxf(tint.r, maxf(tint.g, tint.b)))
	var lifted := tint.lerp(Color(tint.r / peak, tint.g / peak, tint.b / peak), 0.65)
	for surface in _mesh.mesh.get_surface_count():
		var source := _mesh.mesh.surface_get_material(surface) as BaseMaterial3D
		var key := "%d/%s" % [source.get_instance_id(), lifted.to_html()]
		if not _tints.has(key):
			var copy := source.duplicate() as BaseMaterial3D
			copy.albedo_color = source.albedo_color * lifted
			_tints[key] = copy
		_mesh.set_surface_override_material(surface, _tints[key])


# --- Animation ---------------------------------------------------------------

func play(anim: String) -> void:
	strike(anim, 1.0)


## Like play(), at another speed. Returns the seconds until the blow lands or the clip ends.
func strike(anim: String, speed: float) -> float:
	# The fallen, the kneeling and the seated can speak without getting up.
	if anim == "speak" and _action in PoseLibrary.HOLDS and _action != "bow_draw":
		return 0.0
	if anim in LOCOMOTION:
		_loop = "" if anim == "idle" else anim
		_action = ""
		_action_left = 1.0
		_reported = anim == "idle"
		if _reported:
			anim_done.emit.call_deferred(anim)
		_animate()
		return 0.0
	if not PoseLibrary.names().has(anim):
		push_warning("Unknown animation: " + anim)
		return 0.0
	_loop = ""
	_action = anim
	_action_speed = speed
	_reported = false
	_lower_clip = ""
	_upper_clip = ""
	var length: float = _lower.get_animation(CreatureLibrary.clip_for(anim)).length if _creature else _poses.length(anim)
	_action_left = length / speed
	if anim != "bow_draw":
		nock("")
		if anim == "bow_shoot":
			_set_draw(0.0)
	_show_held(not anim in EMPTY_HANDED)
	_animate()
	return float(PoseLibrary.IMPACT.get(anim, length)) / speed


func is_acting(anim: String) -> bool:
	return _action == anim


func _process_action(delta: float) -> void:
	if _loop != "" and not _reported:
		_action_left -= delta
		if _action_left <= 0.0:
			_reported = true
			anim_done.emit(_loop)
	if _action == "":
		return
	_action_left -= delta
	if _action_left > 0.0 or _reported:
		return
	var ended := _action
	if ended in PoseLibrary.HOLDS or ended == "bound":
		_reported = true
	else:
		_action = ""
		_show_held(true)
	anim_done.emit(ended)


func _animate() -> void:
	var ground := Vector2(velocity.x, velocity.z)
	var pace := ground.length()
	# Being pushed is not walking.
	if drive.length_squared() < 0.04 and _walk_goal == Vector3.INF:
		pace = 0.0
	var gait := _loop
	var along := 1.0
	if pace > 0.25:
		var forward := ground.dot(Vector2(global_basis.z.x, global_basis.z.z))
		if absf(forward) < pace * 0.5:
			gait = "strafe"
			along = 1.0 if ground.dot(Vector2(global_basis.x.x, global_basis.x.z)) > 0.0 else -1.0
		else:
			gait = "run" if pace > 3.1 * _stride() else "walk"
			along = signf(forward)
	elif gait == "":
		gait = "idle"
	elif gait == "walk":
		pace = 1.4 * _stride()
	else:
		pace = 4.8 * _stride()
	if _creature:
		var clip := CreatureLibrary.clip_for(_action if _action != "" else gait)
		_start(_lower, clip, true)
		_lower.speed_scale = _action_speed if _action != "" else 1.0
		return
	var carried := gait
	if WeaponRack.is_bow(weapon):
		carried += "_bow"
	elif weapon != "" and weapon != "fists":
		carried += "_armed"
	if gait == "strafe" and weapon in ["", "fists"]:
		carried = "strafe"
	var moving := gait != "idle"
	var legs := _action if _action != "" and (not moving or _action in FULL_BODY) else carried
	var arms := _action if _action != "" else carried
	if _bearing:
		arms = "carry"
	_start(_lower, legs, true)
	_start(_upper, arms, false)
	var tempo := 1.0
	if gait == "run":
		tempo = clampf(pace / (4.8 * _stride()), 0.6, 1.7)
	elif gait == "walk":
		tempo = clampf(pace / (1.4 * _stride()), 0.5, 2.2)
	elif gait == "strafe":
		tempo = clampf(pace / (2.2 * _stride()), 0.6, 1.8)
	_lower.speed_scale = _action_speed if legs == _action else tempo * along
	_upper.speed_scale = _action_speed if arms == _action else tempo * along


func _stride() -> float:
	return 1.0 if _creature else maxf(0.5, _poses.size * _visual.scale.x)


func _start(player: AnimationPlayer, clip: String, is_lower: bool) -> void:
	if clip == (_lower_clip if is_lower else _upper_clip):
		return
	var again := player.current_animation == clip
	player.play(clip, 0.0 if player.current_animation == "" else (0.09 if clip in ["hit", "dodge", "bow_shoot"] else 0.16))
	if again:
		player.seek(0.0, true)
	if is_lower:
		_lower_clip = clip
	else:
		_upper_clip = clip
		# Keep arms and legs in step when the arms come back from an action.
		if clip == _lower.current_animation and _action == "":
			player.seek(_lower.current_animation_position)


## Radians up or down for a drawn bow.
func set_aim_pitch(pitch: float) -> void:
	if _aim:
		_aim.pitch = pitch


# --- Weapons -----------------------------------------------------------------

func equip(to: String) -> void:
	if to == weapon and not _held.is_empty():
		return
	for thing in _held:
		thing.queue_free()
	_held.clear()
	_bow_mesh = null
	_nocked = null
	_nocked_kind = ""
	weapon = to
	if _creature:
		return
	_close_hand("L", to != "" and (WeaponRack.is_bow(to) or to == "fists"))
	_close_hand("R", to != "" and not WeaponRack.is_bow(to))
	var thing := WeaponRack.model(to)
	if thing:
		var side := "L" if WeaponRack.is_bow(to) else "R"
		thing.transform = _grip_transform(side)
		_socket("Grip." + side).add_child(thing)
		_held.append(thing)
		if side == "L":
			_bow_mesh = thing.get_child(0) as MeshInstance3D
			_add_quiver()
	_set_draw(0.0)
	_lower_clip = ""
	_upper_clip = ""


## A vessel or a child held before the chest in both hands; two go side by side.
func _bear(things: Array) -> void:
	_bearing = not things.is_empty() and not _creature
	if not _bearing:
		return
	for i in things.size():
		var thing := (load("res://assets/props/%s.glb" % things[i]) as PackedScene).instantiate() as Node3D
		var bounds := (thing.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).get_aabb()
		var aside := (i - (things.size() - 1) * 0.5) * bounds.size.x
		thing.position = (PoseLibrary.CARRY + Vector3(aside, -0.03 - bounds.position.y, 0)) * _poses.size
		thing.scale = Vector3.ONE * _poses.size
		_socket("Chest").add_child(thing)


func _add_quiver() -> void:
	var quiver := WeaponRack.model("quiver")
	# Opening up and toward the right shoulder.
	quiver.transform = Transform3D(Basis.from_euler(Vector3(deg_to_rad(8), 0, deg_to_rad(24))).scaled(Vector3.ONE * _poses.size),
		Vector3(-0.02, 0.02, -0.1) * _poses.size)
	for i in 3:
		var shaft := WeaponRack.model("arrow")
		shaft.rotation = Vector3(PI, i * 1.3, 0.05 * (i - 1))
		shaft.position = Vector3(0.025 * (i - 1), 0.5 + 0.015 * i, 0.02 * (i % 2))
		quiver.add_child(shaft)
	_socket("BackSocket").add_child(quiver)
	_held.append(quiver)


func _socket(bone: String) -> BoneAttachment3D:
	if not _sockets.has(bone):
		var socket := BoneAttachment3D.new()
		socket.bone_name = bone
		skeleton.add_child(socket)
		_sockets[bone] = socket
	return _sockets[bone]


## A closed hand holds a handle along the knuckles. Weapons point +Y to the index finger's side
## and -X (the way a bow shoots) along the forearm.
func _grip_transform(side: String) -> Transform3D:
	var knuckles := _rest("Index1." + side) - _rest("Little1." + side)
	var forearm := (_rest("Hand." + side) - _rest("Forearm." + side)).normalized()
	var y := (knuckles - forearm * knuckles.dot(forearm)).normalized()
	var basis := Basis(-forearm, y, (-forearm).cross(y))
	return Transform3D(basis.scaled(Vector3.ONE * _poses.size), Vector3.ZERO)


func _rest(bone: String) -> Vector3:
	return skeleton.get_bone_global_rest(skeleton.find_bone(bone)).origin


func _close_hand(side: String, closed: bool) -> void:
	for bone: int in _poses.fist:
		if skeleton.get_bone_name(bone).ends_with(side):
			skeleton.set_bone_pose_rotation(bone, _poses.fist[bone] if closed else Quaternion.IDENTITY)


func _show_held(on: bool) -> void:
	for thing in _held:
		thing.visible = on
	if weapon != "" and not _creature:
		_close_hand("L", on and (WeaponRack.is_bow(weapon) or weapon == "fists"))
		_close_hand("R", on and not WeaponRack.is_bow(weapon))


## Puts an arrow or astra on the string; an empty name takes it away.
func nock(kind: String) -> void:
	if _bow_mesh == null or kind == _nocked_kind:
		return
	if _nocked:
		_nocked.queue_free()
		_nocked = null
	_nocked_kind = kind
	if kind != "":
		_nocked = WeaponRack.model(kind)
		_nocked.rotation.z = PI * 0.5
		_bow_mesh.add_child(_nocked)
	_set_draw(draw)


func _set_draw(to: float) -> void:
	draw = to
	if _bow_mesh == null:
		return
	_bow_mesh.set_blend_shape_value(0, to)
	if _nocked:
		var string: Vector2 = WeaponRack.STRING[weapon]
		_nocked.position.x = string.x + string.y * to


## Where missiles leave from.
func muzzle() -> Vector3:
	if not _creature and _sockets.has("Grip.L") and WeaponRack.is_bow(weapon):
		return (_sockets["Grip.L"] as Node3D).global_position
	return global_position + Vector3(0, height * 0.75, 0) + global_basis.z * radius


func chest() -> Vector3:
	return global_position + Vector3(0, height * 0.62, 0)


# --- Movement ----------------------------------------------------------------

func walk_to(p: Vector3, speed := 3.0) -> void:
	_walk_goal = Vector3(p.x, global_position.y, p.z)
	_walk_speed = speed
	_walk_time = global_position.distance_to(_walk_goal) / maxf(0.1, speed) + 2.5
	_action = ""
	_loop = ""
	_show_held(true)


func stop() -> void:
	drive = Vector3.ZERO
	_walk_goal = Vector3.INF


func cancel_walk() -> void:
	_walk_goal = Vector3.INF


func face_point(p: Vector3) -> void:
	var to := p - global_position
	to.y = 0.0
	if to.length_squared() > 0.0001:
		facing = to.normalized()


func turn_now() -> void:
	if facing != Vector3.ZERO:
		rotation.y = atan2(facing.x, facing.z)


func _physics_process(delta: float) -> void:
	invulnerable = maxf(0.0, invulnerable - delta)
	if _flash > 0.0:
		_flash -= delta
		if _flash <= 0.0:
			_mesh.material_overlay = null
	var wanted := drive
	if _walk_goal != Vector3.INF:
		var to := _walk_goal - global_position
		to.y = 0.0
		_walk_time -= delta
		if to.length() < maxf(0.12, _walk_speed * delta * 1.5) or _walk_time < 0.0:
			_walk_goal = Vector3.INF
			arrived.emit()
			wanted = Vector3.ZERO
		else:
			wanted = to.normalized() * _walk_speed
			facing = wanted.normalized()
	if facing != Vector3.ZERO:
		rotation.y = lerp_angle(rotation.y, atan2(facing.x, facing.z), 1.0 - exp(-turn_speed * delta))
	velocity.x = move_toward(velocity.x, wanted.x + shove.x, 60.0 * delta)
	velocity.z = move_toward(velocity.z, wanted.z + shove.z, 60.0 * delta)
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	shove = shove.move_toward(Vector3.ZERO, (6.0 + shove.length() * 2.5) * delta)
	if velocity.length_squared() > 0.0001 or not is_on_floor():
		move_and_slide()
	if global_position.y < -3.0:
		global_position.y = 0.0
		velocity.y = 0.0
	_process_action(delta)
	if _action == "bow_draw" and draw < 1.0:
		_set_draw(minf(1.0, draw + delta * _action_speed / 0.45))
	elif _action != "bow_draw" and draw > 0.0:
		_set_draw(0.0)
		nock("")
	_animate()


# --- Health ------------------------------------------------------------------

func take_damage(amount: float, _from: Node) -> void:
	if hp <= 0.0 or invulnerable > 0.0 or amount <= 0.0:
		return
	hp = maxf(0.0, hp - amount)
	_flash_white()
	damaged.emit(amount)
	if hp <= 0.0:
		died.emit()


func _flash_white() -> void:
	if _flash_material == null:
		_flash_material = StandardMaterial3D.new()
		_flash_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_flash_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_flash_material.albedo_color = Color(1, 0.96, 0.85, 0.35)
	_mesh.material_overlay = _flash_material
	_flash = 0.09


func set_model_visible(on: bool) -> void:
	_visual.visible = on


func is_model_visible() -> bool:
	return _visual.visible
