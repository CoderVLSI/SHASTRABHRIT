class_name PlayerController
extends Node
## Third-person control of one actor: movement, dodge, and an orbit camera that
## moves over the right shoulder while aiming. The fight listens to its signals.

signal attack_pressed
signal attack_released
signal weapon_cycled

const JOG := 4.4
const SPRINT := 6.8
const AIM_WALK := 2.2
const DODGE_SPEED := 9.5
const DODGE_TIME := 0.4
const DODGE_INVULNERABLE := 0.32
const DODGE_COOLDOWN := 0.75
const MOUSE_SPEED := 0.0022
const STICK_SPEED := 2.7
const FOV := 62.0
const AIM_FOV := 46.0
const EDGE := 34.5

var camera: Camera3D
var enabled := false:
	set(value):
		enabled = value
		_bump(actor, value)
		if not is_inside_tree():
			return
		if value:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			camera.make_current()
		else:
			if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
			aiming = false
			if is_instance_valid(actor):
				actor.drive = Vector3.ZERO
var actor: Actor
var aiming := false
var dodging := 0.0

## Set by the fight: 0 roots the player, 1 is free movement.
var move_scale := 1.0
## Set by the fight while striking or drawing; zero lets the player face where they walk.
var face_override := Vector3.ZERO

## Set by the fight: how far to stand back so that a giant foe fits the view.
var scope := 1.0

## An automatic player steers through these instead of the input actions.
var bot := false
var bot_move := Vector3.ZERO
var bot_aim := Vector3.ZERO

var _yaw := 0.0
var _pitch := -0.18
var _zoom := 0.0
var _scope := 1.0
var _dodge_direction := Vector3.ZERO
var _dodge_wait := 0.0
var _pivot := Vector3.ZERO
var _reach := 4.0
var _ray := PhysicsRayQueryParameters3D.new()


func _init() -> void:
	camera = Camera3D.new()
	camera.top_level = true
	camera.fov = FOV
	camera.near = 0.08
	add_child(camera)


func attach(to: Actor) -> void:
	if is_instance_valid(actor) and actor != to:
		actor.drive = Vector3.ZERO
		_bump(actor, false)
	actor = to
	_bump(actor, enabled)
	release()
	snap_behind()


## Whoever is played bumps into chariots and altars; in the story's own hands an actor goes where it is sent.
func _bump(who: Variant, on: bool) -> void:
	if is_instance_valid(who):
		(who as Actor).set_collision_mask_value(3, on)


## Clears everything a fight may have set.
func release() -> void:
	scope = 1.0
	move_scale = 1.0
	face_override = Vector3.ZERO
	bot = false
	bot_move = Vector3.ZERO
	dodging = 0.0
	if is_instance_valid(actor):
		actor.set_aim_pitch(0.0)


func snap_behind() -> void:
	if not is_instance_valid(actor):
		return
	_yaw = actor.rotation.y + PI
	_pitch = -0.18
	_zoom = 0.0
	_pivot = _wanted_pivot()
	_reach = _wanted_reach()
	if camera.is_inside_tree():
		_place_camera(0.0)


## Horizontal direction the camera looks along.
func look_direction() -> Vector3:
	return Vector3(-sin(_yaw), 0, -cos(_yaw))


## Turns the camera toward a point; used when a fight begins.
func look_toward(point: Vector3) -> void:
	var to := point - actor.global_position
	_yaw = atan2(-to.x, -to.z)


## The world point under the crosshair.
func aim_point() -> Vector3:
	if bot:
		return bot_aim
	var forward := -camera.global_basis.z
	# Start level with the player, or a pillar behind them would catch the ray.
	var from := camera.global_position + forward * maxf(0.0, (actor.chest() - camera.global_position).dot(forward) + 0.5)
	_ray.from = from
	_ray.to = from + forward * 90.0
	_ray.collision_mask = 3
	_ray.exclude = [actor.get_rid()]
	var hit := actor.get_world_3d().direct_space_state.intersect_ray(_ray)
	return hit["position"] if not hit.is_empty() else _ray.to


func dodge(direction: Vector3) -> bool:
	if _dodge_wait > 0.0 or move_scale <= 0.0:
		return false
	if direction.length_squared() < 0.01:
		direction = -actor.global_basis.z
	_dodge_direction = direction.normalized()
	dodging = DODGE_TIME
	_dodge_wait = DODGE_COOLDOWN
	actor.invulnerable = maxf(actor.invulnerable, DODGE_INVULNERABLE)
	actor.play("dodge")
	return true


func _unhandled_input(event: InputEvent) -> void:
	if not enabled or bot:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := (event as InputEventMouseMotion).relative * MOUSE_SPEED * (0.6 if aiming else 1.0)
		_yaw -= motion.x
		_pitch = clampf(_pitch - motion.y, -1.1, 0.9)
	elif event.is_action_pressed("attack"):
		attack_pressed.emit()
	elif event.is_action_released("attack"):
		attack_released.emit()
	elif event.is_action_pressed("next_weapon"):
		weapon_cycled.emit()


func _physics_process(delta: float) -> void:
	if not is_instance_valid(actor):
		return
	_dodge_wait = maxf(0.0, _dodge_wait - delta)
	if not enabled or actor.hp <= 0.0:
		return
	var wish := Vector3.ZERO
	var fast := false
	if bot:
		wish = bot_move
	else:
		aiming = Input.is_action_pressed("aim")
		fast = Input.is_action_pressed("sprint")
		var stick := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
		var forward := look_direction()
		wish = forward * -stick.y + Vector3(-forward.z, 0, forward.x) * stick.x
		if Input.is_action_just_pressed("dodge"):
			dodge(wish)
	if dodging > 0.0:
		dodging -= delta
		actor.drive = _dodge_direction * DODGE_SPEED * clampf(dodging / DODGE_TIME + 0.35, 0.0, 1.0)
		actor.facing = _dodge_direction
	else:
		var pace := AIM_WALK if aiming else (SPRINT if fast else JOG)
		actor.drive = wish * pace * move_scale
		if wish.length_squared() > 0.02:
			actor.cancel_walk()
		if face_override != Vector3.ZERO:
			actor.facing = face_override
		elif aiming:
			actor.facing = look_direction()
		elif actor.drive.length_squared() > 0.05:
			actor.facing = actor.drive.normalized()
	_keep_inside()


func _keep_inside() -> void:
	var at := Vector2(actor.global_position.x, actor.global_position.z)
	if at.length() > EDGE:
		at = at.normalized() * EDGE
		actor.global_position.x = at.x
		actor.global_position.z = at.y


func _process(delta: float) -> void:
	if not is_instance_valid(actor) or not camera.current:
		return
	if enabled and not bot:
		var look := Vector2(Input.get_joy_axis(0, JOY_AXIS_RIGHT_X), Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y))
		if look.length() > 0.18:
			look *= look.length() * STICK_SPEED * delta * (0.5 if aiming else 1.0)
			_yaw -= look.x
			_pitch = clampf(_pitch - look.y * 0.7, -1.1, 0.9)
	elif enabled and face_override != Vector3.ZERO:
		_yaw = lerp_angle(_yaw, atan2(-face_override.x, -face_override.z), 1.0 - exp(-3.0 * delta))
	_place_camera(delta)


func _wanted_pivot() -> Vector3:
	return actor.global_position + Vector3(0, actor.height * 0.84, 0)


func _wanted_reach() -> float:
	return lerpf(4.3, 2.1, _zoom) * lerpf(_scope, 1.0, _zoom * 0.5) * maxf(1.0, actor.height / 2.0)


func _place_camera(delta: float) -> void:
	_zoom = move_toward(_zoom, 1.0 if aiming else 0.0, delta * 6.0)
	_pivot = _wanted_pivot() if delta == 0.0 else _pivot.lerp(_wanted_pivot(), 1.0 - exp(-18.0 * delta))
	_scope = lerpf(_scope, scope, 1.0 - exp(-2.0 * delta))
	var basis := Basis.from_euler(Vector3(_pitch, _yaw, 0))
	var anchor := _pivot + basis.x * lerpf(0.35, 0.62, _zoom) * maxf(1.0, actor.height / 2.0)
	var reach := _wanted_reach()
	_ray.from = _pivot
	_ray.to = anchor + basis.z * (reach + 0.3)
	_ray.collision_mask = 1
	var hit := actor.get_world_3d().direct_space_state.intersect_ray(_ray) if actor.is_inside_tree() else {}
	if not hit.is_empty():
		reach = clampf(_pivot.distance_to(hit["position"]) - 0.3, 0.4, reach)
	# Come in at once, go out gently.
	_reach = reach if reach < _reach or delta == 0.0 else lerpf(_reach, reach, 1.0 - exp(-6.0 * delta))
	var place := anchor + basis.z * _reach
	place.y = maxf(place.y, 0.2)
	camera.global_transform = Transform3D(basis, place)
	camera.fov = lerpf(FOV, AIM_FOV, _zoom)


func _exit_tree() -> void:
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
