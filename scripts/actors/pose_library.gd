class_name PoseLibrary
extends RefCounted
## Builds animation clips in code for the shared humanoid rig and bakes them to Animation resources.
## Every bone rests with identity rotation, so directions here are plain model axes: +Z forward, +Y up.
## Limb vectors are written as (outward, up, forward) and mirrored for the right side.
## Each clip is split in two: "lower" (hips, legs, tail) and "upper" (the rest), so that the body
## can shoot or strike while the legs walk.

const RATE := 24.0
const LOOPS: Array[String] = ["idle", "idle_bow", "idle_armed", "walk", "walk_bow", "walk_armed",
	"run", "run_bow", "run_armed", "strafe", "strafe_bow", "strafe_armed", "bound", "carry"]
## Poses that stay until something else is played.
const HOLDS: Array[String] = ["bow_draw", "fall", "sleep", "kneel", "sit", "pray", "grieve"]
## Where both hands meet beneath a carried thing, from the chest joint, on Rama.
const CARRY := Vector3(0, -0.02, 0.3)
## The moment inside a one-shot when the blow lands or the missile leaves.
const IMPACT := {"mace_swing": 0.42, "slash": 0.3, "punch": 0.2, "punch_l": 0.2, "throw": 0.62, "bow_shoot": 0.02}

const LOWER_BONES: Array[String] = ["Hips", "Thigh.L", "Shin.L", "Foot.L", "Thigh.R", "Shin.R", "Foot.R"]
const UPPER_BONES: Array[String] = ["Spine", "Chest", "Neck", "Head",
	"UpperArm.L", "Forearm.L", "Hand.L", "UpperArm.R", "Forearm.R", "Hand.R"]
const FINGERS: Array[String] = ["Index", "Middle", "Ring", "Little", "Thumb"]

## Bones that may touch the ground, with their clearance on Rama.
const CONTACTS := {"Foot.L": 0.118, "Foot.R": 0.118, "Toes.L": 0.041, "Toes.R": 0.041, "Shin.L": 0.075,
	"Shin.R": 0.075, "Hips": 0.15, "Chest": 0.17, "Head": 0.12, "Hand.L": 0.05, "Hand.R": 0.05}

static var _cache := {}

## Size of this rig relative to Rama.
var size := 1.0
var lower := AnimationLibrary.new()
var upper := AnimationLibrary.new()
## Bone index to rotation for a closed hand.
var fist := {}

var _names: Array[String] = []
var _index := {}
var _parent: PackedInt32Array = []
var _offset: PackedVector3Array = []
var _rest: PackedVector3Array = []
var _tail: Array[int] = []
var _contact_bones: PackedInt32Array = []
var _contact_clear: PackedFloat32Array = []


static func for_model(model: String, skeleton: Skeleton3D, imported: AnimationPlayer) -> PoseLibrary:
	if not _cache.has(model):
		var library := PoseLibrary.new()
		library._read(skeleton, imported)
		# All at once: adding to a library that a player is blending from crashes Godot 4.6.
		for clip: String in _clips():
			library._bake(clip)
		_cache[model] = library
	return _cache[model]


static func names() -> Array:
	return _clips().keys()


func length(clip: String) -> float:
	return lower.get_animation(clip).length


func _read(skeleton: Skeleton3D, imported: AnimationPlayer) -> void:
	for i in skeleton.get_bone_count():
		var bone := skeleton.get_bone_name(i)
		_names.append(bone)
		_index[bone] = i
		_parent.append(skeleton.get_bone_parent(i))
		_offset.append(skeleton.get_bone_rest(i).origin)
		_rest.append(skeleton.get_bone_global_rest(i).origin)
		if bone.begins_with("Tail"):
			_tail.append(i)
	size = _at("Hips").y / 0.87
	for bone: String in CONTACTS:
		if not _index.has(bone):
			continue
		_contact_bones.append(_index[bone])
		var on_sole := bone.begins_with("Foot") or bone.begins_with("Toes")
		_contact_clear.append(_at(bone).y if on_sole else float(CONTACTS[bone]) * size)
	if imported and imported.has_animation("Grip"):
		var grip := imported.get_animation("Grip")
		for track in grip.get_track_count():
			var bone := String(grip.track_get_path(track).get_concatenated_subnames())
			if grip.track_get_type(track) == Animation.TYPE_ROTATION_3D and _is_finger(bone):
				fist[_index[bone]] = grip.rotation_track_interpolate(track, grip.length * 0.5)


static func _is_finger(bone: String) -> bool:
	for finger in FINGERS:
		if bone.begins_with(finger):
			return true
	return false


# --- Solving -----------------------------------------------------------------

static func _euler(degrees: Vector3) -> Quaternion:
	return Quaternion.from_euler(degrees * (PI / 180.0))


static func _arc(from: Vector3, to: Vector3) -> Quaternion:
	return Quaternion(from.normalized(), to.normalized())


## The rotation that takes axes (a, b) to (c, d); b and d are made square to a and c.
static func _match(a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> Quaternion:
	return (_frame(c, d) * _frame(a, b).inverse()).get_rotation_quaternion()


static func _frame(a: Vector3, b: Vector3) -> Basis:
	var x := a.normalized()
	var y := (b - x * b.dot(x)).normalized()
	return Basis(x, y, x.cross(y))


func _at(bone: String) -> Vector3:
	return _rest[_index[bone]]


## Turns a pose description into one parent-relative rotation per bone.
func _solve(pose: Dictionary) -> Array[Quaternion]:
	var local: Array[Quaternion] = []
	local.resize(_names.size())
	local.fill(Quaternion.IDENTITY)
	var hips := _euler(pose.get("root", Vector3.ZERO)) * _euler(pose.get("hips", Vector3.ZERO))
	local[_index["Hips"]] = hips
	for bone: String in ["Spine", "Chest", "Neck", "Head"]:
		local[_index[bone]] = _euler(pose.get(bone.to_lower(), Vector3.ZERO))
	var chest := hips * local[_index["Spine"]] * local[_index["Chest"]]
	# Arm vectors are read in the chest's frame, or in the model's when "world" is set.
	var frame := Quaternion.IDENTITY if pose.get("world", false) else chest
	var bow_hand := Vector3.ZERO
	var bow_back := Vector3.ZERO
	for side: String in ["L", "R"]:
		var mirror := Vector3(1.0 if side == "L" else -1.0, 1, 1)
		var arm: Dictionary = pose.get("arm_l" if side == "L" else "arm_r", STAND_ARM)
		var shoulder := _at("UpperArm." + side)
		var rest_upper := _at("Forearm." + side) - shoulder
		var rest_fore := _at("Hand." + side) - _at("Forearm." + side)
		var upper_dir: Vector3
		var fore_dir: Vector3
		if arm.has("reach") or arm.has("string"):
			# The end of the chain is the grip, placed relative to the chest joint.
			var from := chest * (shoulder - _at("Chest"))
			var target: Vector3
			if arm.has("string"):
				target = bow_hand + bow_back * (0.174 + 0.53 * float(arm["string"])) * size
			else:
				target = frame * (Vector3(arm["reach"]) * mirror * size)
			var l1 := rest_upper.length()
			var l2 := (_at("Grip." + side) - _at("Forearm." + side)).length()
			var to := target - from
			var distance := clampf(to.length(), absf(l1 - l2) + 0.01, (l1 + l2) * 0.995)
			to = to.normalized()
			var along := (l1 * l1 - l2 * l2 + distance * distance) / (2.0 * distance)
			var pole := frame * (Vector3(arm.get("pole", Vector3(1, -1, 0))) * mirror)
			pole = (pole - to * pole.dot(to)).normalized()
			upper_dir = to * along + pole * sqrt(maxf(0.0, l1 * l1 - along * along))
			fore_dir = to * distance - upper_dir
		else:
			upper_dir = frame * (Vector3(arm["upper"]) * mirror)
			fore_dir = frame * (Vector3(arm["fore"]) * mirror)
		var g_upper := chest * _arc(rest_upper, chest.inverse() * upper_dir)
		var g_fore := _arc(g_upper * rest_fore, fore_dir) * g_upper
		var g_hand := g_fore
		if arm.has("index"):
			var rest_index := _at("Index1." + side) - _at("Little1." + side)
			var fingers := fore_dir
			if arm.has("fingers"):
				fingers = frame * (Vector3(arm["fingers"]) * mirror)
			g_hand = _match(rest_fore, rest_index, fingers, frame * (Vector3(arm["index"]) * mirror))
			# Half the wrist's roll goes to the forearm, or the cuff twists like a sweet wrapper.
			var axis := fore_dir.normalized()
			var twist := g_hand * g_fore.inverse()
			var angle := 2.0 * atan2(Vector3(twist.x, twist.y, twist.z).dot(axis), twist.w)
			g_fore = Quaternion(axis, wrapf(angle, -PI, PI) * 0.5) * g_fore
		if side == "L":
			bow_hand = chest * (shoulder - _at("Chest")) + upper_dir.normalized() * rest_upper.length() \
				+ fore_dir.normalized() * rest_fore.length() + g_hand * (_at("Grip.L") - _at("Hand.L"))
			bow_back = -fore_dir.normalized()
		local[_index["UpperArm." + side]] = chest.inverse() * g_upper
		local[_index["Forearm." + side]] = g_upper.inverse() * g_fore
		local[_index["Hand." + side]] = g_fore.inverse() * g_hand
	# Surasa stands on serpent coils.
	if not _index.has("Thigh.L"):
		return local
	var ground := hips if pose.get("legs_follow", false) else Quaternion.IDENTITY
	for side: String in ["L", "R"]:
		var mirror := Vector3(1.0 if side == "L" else -1.0, 1, 1)
		var leg: Array = pose.get("leg_l" if side == "L" else "leg_r", STAND_LEG)
		var rest_thigh := _at("Shin." + side) - _at("Thigh." + side)
		var rest_shin := _at("Foot." + side) - _at("Shin." + side)
		var g_thigh := ground * _arc(rest_thigh, Vector3(leg[0]) * mirror)
		var g_shin := _arc(g_thigh * rest_shin, ground * (Vector3(leg[1]) * mirror)) * g_thigh
		# A number is the foot's pitch against the ground (positive points the toes down); null follows the shin.
		var g_foot := g_shin
		if leg[2] != null:
			g_foot = ground * _euler(Vector3(float(leg[2]), 0, 0))
		local[_index["Thigh." + side]] = hips.inverse() * g_thigh
		local[_index["Shin." + side]] = g_thigh.inverse() * g_shin
		local[_index["Foot." + side]] = g_shin.inverse() * g_foot
	return local


## How far the hips must move so that the lowest contact rests on the ground.
func _ground(local: Array[Quaternion]) -> float:
	if not _index.has("Thigh.L") and local[_index["Hips"]].get_angle() < PI / 4.0:
		return 0.0
	var rotations: Array[Quaternion] = []
	rotations.resize(local.size())
	var places := PackedVector3Array()
	places.resize(local.size())
	for i in local.size():
		var up := _parent[i]
		if up < 0:
			rotations[i] = local[i]
			places[i] = _offset[i]
		else:
			rotations[i] = rotations[up] * local[i]
			places[i] = places[up] + rotations[up] * _offset[i]
	var lowest := INF
	for i in _contact_bones.size():
		lowest = minf(lowest, places[_contact_bones[i]].y - _contact_clear[i])
	return -lowest


func _bake(clip: String) -> void:
	var source: Dictionary = _clips()[clip]
	var duration: float = source["length"]
	var looped := LOOPS.has(clip)
	var animations: Array[Animation] = [Animation.new(), Animation.new()]
	for animation in animations:
		animation.length = duration
		animation.loop_mode = Animation.LOOP_LINEAR if looped else Animation.LOOP_NONE
	var tracks := {}
	for part in 2:
		for bone: String in (LOWER_BONES if part == 0 else UPPER_BONES):
			if not _index.has(bone):
				continue
			var track := animations[part].add_track(Animation.TYPE_ROTATION_3D)
			animations[part].track_set_path(track, NodePath("Skeleton3D:" + bone))
			tracks[_index[bone]] = track
	for bone in _tail:
		var track := animations[0].add_track(Animation.TYPE_ROTATION_3D)
		animations[0].track_set_path(track, NodePath("Skeleton3D:" + _names[bone]))
		tracks[bone] = track
	var height := animations[0].add_track(Animation.TYPE_POSITION_3D)
	animations[0].track_set_path(height, ^"Skeleton3D:Hips")

	var keys: Array = source["keys"]
	var solved: Array = []
	for key: Array in keys:
		solved.append(_solve(key[1]))
	var steps := maxi(2, ceili(duration * (8.0 if clip.begins_with("idle") else RATE)))
	var segment := 0
	for step in steps + 1:
		var time := duration * step / steps
		while segment < keys.size() - 2 and time > float(keys[segment + 1][0]):
			segment += 1
		var a: Array = keys[segment]
		var b: Array = keys[segment + 1]
		var weight := clampf((time - float(a[0])) / maxf(0.001, float(b[0]) - float(a[0])), 0.0, 1.0)
		if not source.get("even", false):
			weight = smoothstep(0.0, 1.0, weight)
		var pose_a: Array[Quaternion] = solved[segment]
		var pose_b: Array[Quaternion] = solved[segment + 1]
		var pose: Array[Quaternion] = []
		pose.resize(_names.size())
		for i in pose.size():
			pose[i] = pose_a[i] if pose_a[i].is_equal_approx(pose_b[i]) else pose_a[i].slerp(pose_b[i], weight)
		for i in _tail.size():
			pose[_tail[i]] = _euler(Vector3(0, sin(TAU * time / duration + i * 0.5) * 2.5 if looped else 0.0, 0))
		for bone: int in tracks:
			var part := 1 if UPPER_BONES.has(_names[bone]) else 0
			animations[part].rotation_track_insert_key(tracks[bone], time, pose[bone])
		var lift := lerpf(float(a[1].get("lift", 0.0)), float(b[1].get("lift", 0.0)), weight) * size
		animations[0].position_track_insert_key(height, time, _offset[_index["Hips"]] + Vector3(0, _ground(pose) + lift, 0))
	lower.add_animation(clip, animations[0])
	upper.add_animation(clip, animations[1])


# --- Poses -------------------------------------------------------------------

const STAND_ARM := {"upper": Vector3(0.33, -1, -0.02), "fore": Vector3(0.2, -1, 0.28)}
const STAND_LEG := [Vector3(0.12, -1, 0.07), Vector3(0.1, -1, -0.13), 0.0]

static var _table := {}


static func _with(base: Dictionary, changes: Dictionary) -> Dictionary:
	return base.merged(changes, true)


static func _mirrored(pose: Dictionary) -> Dictionary:
	var out := pose.duplicate()
	for pair: Array in [["arm_l", "arm_r"], ["leg_l", "leg_r"]]:
		out.erase(pair[0])
		out.erase(pair[1])
		if pose.has(pair[1]):
			out[pair[0]] = pose[pair[1]]
		if pose.has(pair[0]):
			out[pair[1]] = pose[pair[0]]
	for bone: String in ["root", "hips", "spine", "chest", "neck", "head"]:
		if out.has(bone):
			out[bone] = Vector3(out[bone]) * Vector3(1, -1, -1)
	return out


## One leg of a stride. `swing` and `bend` in degrees; `side` turns the stride sideways.
static func _stride(phase: float, swing: float, bend: float, base_bend: float, side: float) -> Array:
	var hip := deg_to_rad(swing) * sin(phase) + deg_to_rad(base_bend) * 0.5
	var knee := deg_to_rad(base_bend + bend * maxf(0.0, cos(phase)))
	var shin := hip - knee
	if side != 0.0:
		var across := side * sin(deg_to_rad(swing) * sin(phase))
		return [Vector3(0.12 + across, -1, sin(knee * 0.5)), Vector3(0.1 + across, -1, -sin(knee * 0.7)), 0.0]
	return [Vector3(0.08, -cos(hip), sin(hip)), Vector3(0.06, -cos(shin), sin(shin)), clampf(rad_to_deg(-shin) * 0.6, -12.0, 50.0)]


static func _gait(duration: float, swing: float, bend: float, base_bend: float, lean: float, elbow: float,
		arm_swing: float, flight: float, sideways := false) -> Dictionary:
	var keys: Array = []
	const COUNT := 12
	for i in COUNT + 1:
		var phase := TAU * i / COUNT
		var arms: Array[Dictionary] = []
		for opposite: float in [-1.0, 1.0]:
			var angle := deg_to_rad(arm_swing) * sin(phase) * opposite
			var fore := angle + deg_to_rad(elbow)
			arms.append({"upper": Vector3(0.3, -cos(angle), sin(angle)), "fore": Vector3(0.12, -cos(fore), sin(fore))})
		var turn := sin(phase) * swing * 0.18
		keys.append([duration * i / COUNT, {
			"hips": Vector3(lean * 0.4, -turn, 0), "spine": Vector3(lean * 0.6, turn, 0), "chest": Vector3(0, turn, 0),
			"head": Vector3(-lean * 0.7, -turn, 0), "arm_l": arms[0], "arm_r": arms[1],
			"leg_l": _stride(phase, swing, bend, base_bend, 1.0 if sideways else 0.0),
			"leg_r": _stride(phase + PI, swing, bend, base_bend, -1.0 if sideways else 0.0),
			"lift": flight * absf(cos(phase))}])
	return {"length": duration, "keys": keys, "even": true}


static func _clips() -> Dictionary:
	if not _table.is_empty():
		return _table
	var stand := {}
	var eased := {"upper": Vector3(0.36, -1, -0.02), "fore": Vector3(0.22, -1, 0.3)}
	var breath := {"chest": Vector3(-2, 0, 0), "head": Vector3(1.5, 0, 0), "arm_l": eased, "arm_r": eased}
	_table["idle"] = {"length": 3.6, "keys": [[0.0, stand], [1.8, breath], [3.6, stand]]}

	var hold_bow := {"arm_l": {"upper": Vector3(0.45, -1, 0.05), "fore": Vector3(0.25, -0.55, 0.8), "index": Vector3(0, 1, 0.3)}}
	_table["idle_bow"] = {"length": 3.6, "keys": [[0.0, hold_bow], [1.8, _with(breath, hold_bow)], [3.6, hold_bow]]}
	var hold_mace := {"arm_r": {"upper": Vector3(0.45, -1, -0.1), "fore": Vector3(0.3, -0.4, 0.85), "index": Vector3(0.25, 1, 0.1)}}
	_table["idle_armed"] = {"length": 3.6, "keys": [[0.0, hold_mace], [1.8, _with(breath, hold_mace)], [3.6, hold_mace]]}

	_table["walk"] = _gait(0.95, 24, 48, 8, 2, 14, 22, 0.0)
	_table["run"] = _gait(0.62, 42, 88, 22, 14, 78, 42, 0.05)
	_table["strafe"] = _gait(0.7, 20, 45, 14, 4, 40, 8, 0.0, true)

	# The hand that holds a weapon keeps it steady while the legs move.
	for gait: String in ["walk", "run", "strafe"]:
		for grip: Array in [["_bow", hold_bow], ["_armed", hold_mace]]:
			var carried: Dictionary = (_table[gait] as Dictionary).duplicate()
			var keys: Array = []
			for key: Array in carried["keys"]:
				keys.append([key[0], _with(key[1], grip[1])])
			carried["keys"] = keys
			_table[gait + String(grip[0])] = carried

	# The left shoulder leads and the head stays on the mark.
	var archer := {"world": true, "spine": Vector3(0, -32, 0), "chest": Vector3(0, -36, 0), "neck": Vector3(0, 28, 0),
		"head": Vector3(0, 36, 0),
		"arm_l": {"upper": Vector3(-0.08, 0.02, 1), "fore": Vector3(-0.16, 0.02, 1), "index": Vector3(0, 1, 0)},
		"leg_l": [Vector3(0.1, -1, 0.34), Vector3(0.05, -1, 0.02), 0.0],
		"leg_r": [Vector3(0.25, -1, -0.2), Vector3(0.15, -1, -0.38), 0.0]}
	var nock := _with(archer, {"arm_r": {"string": 0.0, "pole": Vector3(1, -0.4, -0.6)}})
	var full := _with(archer, {"arm_r": {"string": 1.0, "pole": Vector3(1, 0.1, -1)}})
	var loosed := _with(archer, {"arm_r": {"upper": Vector3(0.75, 0.05, -0.75), "fore": Vector3(0.6, 0.35, -0.1)}})
	_table["bow_draw"] = {"length": 0.45, "keys": [[0.0, nock], [0.45, full]]}
	_table["bow_shoot"] = {"length": 0.5, "keys": [[0.0, full], [0.1, loosed], [0.3, loosed], [0.5, archer]]}

	var lunge_l := {"leg_l": [Vector3(0.12, -1, 0.75), Vector3(0.08, -1, -0.12), 0.0],
		"leg_r": [Vector3(0.18, -1, -0.35), Vector3(0.12, -0.8, -0.65), 28.0]}
	var brace := {"leg_l": [Vector3(0.2, -1, 0.25), Vector3(0.12, -1, -0.15), 0.0],
		"leg_r": [Vector3(0.22, -1, -0.05), Vector3(0.14, -1, -0.32), 0.0]}
	var guard_l := {"upper": Vector3(0.4, -0.9, 0.35), "fore": Vector3(-0.1, 0.25, 1)}
	_table["mace_swing"] = {"length": 0.9, "keys": [
		[0.0, _with(brace, hold_mace)],
		[0.28, _with(brace, {"spine": Vector3(-8, -18, 0), "chest": Vector3(-8, -20, 0), "head": Vector3(8, 34, 0), "arm_l": guard_l,
			"arm_r": {"upper": Vector3(0.7, 0.75, -0.25), "fore": Vector3(0.0, 0.9, -0.5), "index": Vector3(-0.3, 0.2, -1)}})],
		[0.42, _with(lunge_l, {"hips": Vector3(8, 0, 0), "spine": Vector3(14, 16, 0), "chest": Vector3(10, 18, 0), "head": Vector3(-14, -28, 0),
			"arm_l": {"upper": Vector3(0.5, -0.8, -0.3), "fore": Vector3(0.3, -0.6, 0.6)},
			"arm_r": {"upper": Vector3(0.05, 0.05, 1), "fore": Vector3(-0.25, -0.35, 1), "index": Vector3(-0.1, 0.8, 1)}})],
		[0.58, _with(lunge_l, {"hips": Vector3(12, 0, 0), "spine": Vector3(20, 20, 0), "chest": Vector3(12, 20, 0), "head": Vector3(-20, -30, 0),
			"arm_l": {"upper": Vector3(0.5, -0.8, -0.4), "fore": Vector3(0.3, -0.7, 0.5)},
			"arm_r": {"upper": Vector3(-0.15, -0.65, 0.8), "fore": Vector3(-0.45, -0.8, 0.4), "index": Vector3(-0.4, 0.1, 0.9)}})],
		[0.9, _with(brace, hold_mace)]]}
	_table["slash"] = {"length": 0.7, "keys": [
		[0.0, _with(brace, hold_mace)],
		[0.18, _with(brace, {"spine": Vector3(0, -22, 0), "chest": Vector3(0, -24, 0), "head": Vector3(0, 40, 0), "arm_l": guard_l,
			"arm_r": {"upper": Vector3(1, 0.1, -0.25), "fore": Vector3(0.6, 0.6, -0.5), "index": Vector3(0.4, 0.8, -0.6)}})],
		[0.3, _with(lunge_l, {"spine": Vector3(8, 10, 0), "chest": Vector3(4, 12, 0), "head": Vector3(-6, -18, 0),
			"arm_l": {"upper": Vector3(0.6, -0.8, -0.2), "fore": Vector3(0.4, -0.4, 0.6)},
			"arm_r": {"upper": Vector3(0.35, -0.15, 1), "fore": Vector3(-0.3, 0.05, 0.6), "index": Vector3(0.6, 0.15, 1)}})],
		[0.42, _with(lunge_l, {"spine": Vector3(8, 26, 0), "chest": Vector3(4, 28, 0), "head": Vector3(-6, -46, 0),
			"arm_l": {"upper": Vector3(0.6, -0.8, -0.4), "fore": Vector3(0.4, -0.5, 0.5)},
			"arm_r": {"upper": Vector3(-0.5, -0.35, 0.8), "fore": Vector3(-1, -0.15, 0.1), "index": Vector3(-0.3, -0.1, 1)}})],
		[0.7, _with(brace, hold_mace)]]}

	var fists_up := {"upper": Vector3(0.4, -0.8, 0.35), "fore": Vector3(-0.25, 0.6, 0.8), "index": Vector3(-0.8, 0.4, 0)}
	var boxer := _with(brace, {"arm_l": fists_up, "arm_r": fists_up})
	var jab := _with(lunge_l, {"spine": Vector3(8, 16, 0), "chest": Vector3(0, 22, 0), "head": Vector3(-6, -32, 0), "arm_l": fists_up,
		"arm_r": {"upper": Vector3(-0.05, 0.05, 1), "fore": Vector3(-0.2, 0.05, 1), "index": Vector3(-1, 0.1, 0)}})
	var cock := _with(brace, {"spine": Vector3(0, -14, 0), "chest": Vector3(0, -18, 0), "head": Vector3(0, 28, 0), "arm_l": fists_up,
		"arm_r": {"upper": Vector3(0.5, -0.6, -0.8), "fore": Vector3(-0.05, 0.1, 1), "index": Vector3(-0.8, 0.4, 0)}})
	_table["punch"] = {"length": 0.5, "keys": [[0.0, boxer], [0.1, cock], [0.2, jab], [0.28, jab], [0.5, boxer]]}
	_table["punch_l"] = {"length": 0.5, "keys": [[0.0, boxer], [0.1, _mirrored(cock)], [0.2, _mirrored(jab)],
		[0.28, _mirrored(jab)], [0.5, boxer]]}

	_table["throw"] = {"length": 1.1, "keys": [
		[0.0, brace],
		[0.42, _with(brace, {"spine": Vector3(-10, -20, 0), "chest": Vector3(-10, -22, 0), "head": Vector3(10, 38, 0), "world": true,
			"arm_l": {"upper": Vector3(0.1, 0.2, 1), "fore": Vector3(0, 0.25, 1)},
			"arm_r": {"upper": Vector3(0.55, 0.45, -0.7), "fore": Vector3(0.1, 1, -0.4)}})],
		[0.62, _with(lunge_l, {"hips": Vector3(8, 0, 0), "spine": Vector3(14, 14, 0), "chest": Vector3(12, 18, 0), "head": Vector3(-16, -28, 0),
			"arm_l": {"upper": Vector3(0.6, -0.8, -0.3), "fore": Vector3(0.3, -0.5, 0.6)},
			"arm_r": {"upper": Vector3(0.05, 0.45, 1), "fore": Vector3(-0.1, 0.35, 1)}})],
		[0.78, _with(lunge_l, {"hips": Vector3(10, 0, 0), "spine": Vector3(20, 18, 0), "chest": Vector3(12, 18, 0), "head": Vector3(-20, -28, 0),
			"arm_l": {"upper": Vector3(0.6, -0.8, -0.3), "fore": Vector3(0.3, -0.5, 0.6)},
			"arm_r": {"upper": Vector3(-0.15, -0.6, 0.9), "fore": Vector3(-0.4, -0.7, 0.6)}})],
		[1.1, brace]]}

	_table["hit"] = {"length": 0.42, "keys": [[0.0, stand], [0.1, _with(brace, {"spine": Vector3(-14, 12, 0), "chest": Vector3(-12, 10, 4),
		"head": Vector3(12, -8, 0), "arm_l": {"upper": Vector3(0.7, -0.7, 0.3), "fore": Vector3(0.1, -0.2, 1)},
		"arm_r": {"upper": Vector3(0.7, -0.7, 0.1), "fore": Vector3(0.2, -0.3, 1)}})], [0.42, stand]]}

	var flung := {"upper": Vector3(0.8, -0.5, 0.3), "fore": Vector3(0.5, -0.3, 0.8)}
	var buckle := {"hips": Vector3(-12, 0, 0), "spine": Vector3(-10, 0, 0), "head": Vector3(16, 0, 0), "arm_l": flung, "arm_r": flung,
		"leg_l": [Vector3(0.15, -0.75, 0.75), Vector3(0.08, -0.7, -0.75), 25.0],
		"leg_r": [Vector3(0.2, -0.8, 0.65), Vector3(0.1, -0.6, -0.8), 30.0]}
	var lying := {"root": Vector3(-88, 0, 0), "legs_follow": true, "head": Vector3(6, 22, 0),
		"arm_l": {"upper": Vector3(0.75, -0.7, -0.12), "fore": Vector3(0.45, -1, 0.05)},
		"arm_r": {"upper": Vector3(1, -0.35, -0.12), "fore": Vector3(0.7, -0.3, 0.12)},
		"leg_l": [Vector3(0.16, -1, 0.05), Vector3(0.12, -1, -0.03), null],
		"leg_r": [Vector3(0.3, -1, 0.28), Vector3(0.1, -1, -0.3), null]}
	# On the back with a hand on the breast: asleep, or laid out in death.
	var settled := {"root": Vector3(-88, 0, 0), "legs_follow": true, "head": Vector3(4, 16, 0),
		"arm_l": {"upper": Vector3(0.45, -1, -0.12), "fore": Vector3(0.12, -1, 0.06)},
		"arm_r": {"reach": Vector3(-0.02, -0.12, 0.2), "pole": Vector3(1, -0.6, -0.1)},
		"leg_l": [Vector3(0.07, -1, 0.0), Vector3(0.05, -1, -0.02), null],
		"leg_r": [Vector3(0.1, -1, 0.05), Vector3(0.05, -1, -0.08), null]}
	_table["sleep"] = {"length": 1.6, "keys": [[0.0, stand], [0.6, buckle], [1.4, settled], [1.6, settled]]}
	_table["fall"] = {"length": 1.15, "keys": [[0.0, stand], [0.4, buckle], [0.95, lying], [1.15, lying]]}

	var folded := {"reach": Vector3(0.0, 0.06, 0.3), "pole": Vector3(1, -0.9, 0), "fingers": Vector3(-0.05, 1, 0.25), "index": Vector3(0, -0.25, 1)}
	var pray := {"arm_l": folded, "arm_r": folded, "head": Vector3(10, 0, 0), "chest": Vector3(3, 0, 0)}
	_table["pray"] = {"length": 0.7, "keys": [[0.0, stand], [0.6, pray], [0.7, pray]]}
	var bent_leg := [Vector3(0.12, -1, -0.1), Vector3(0.1, -1, -0.16), 0.0]
	var bowing := _with(pray, {"hips": Vector3(34, 0, 0), "spine": Vector3(16, 0, 0), "chest": Vector3(10, 0, 0),
		"head": Vector3(14, 0, 0), "leg_l": bent_leg, "leg_r": bent_leg})
	_table["bow_down"] = {"length": 2.2, "keys": [[0.0, stand], [0.4, pray], [0.95, bowing], [1.5, bowing], [2.2, stand]]}

	var one_knee := {"hips": Vector3(4, 0, 0), "spine": Vector3(8, 0, 0), "head": Vector3(12, 0, 0),
		"arm_l": {"upper": Vector3(0.25, -0.85, 0.5), "fore": Vector3(-0.1, -0.35, 1)},
		"arm_r": {"upper": Vector3(0.4, -1, 0.1), "fore": Vector3(0.1, -0.9, 0.5)},
		"leg_l": [Vector3(0.16, 0.12, 1), Vector3(0.03, -1, 0.0), 0.0],
		"leg_r": [Vector3(0.12, -1, 0.02), Vector3(0.03, -0.18, -1), 65.0]}
	_table["kneel"] = {"length": 0.75, "keys": [[0.0, stand], [0.65, one_knee], [0.75, one_knee]]}

	var rest_hand := {"upper": Vector3(0.45, -0.9, 0.35), "fore": Vector3(0.25, -0.45, 0.9)}
	var seated := {"spine": Vector3(4, 0, 0), "head": Vector3(-2, 0, 0), "arm_l": rest_hand, "arm_r": rest_hand,
		"leg_l": [Vector3(0.85, 0.06, 0.62), Vector3(-1, -0.16, 0.12), null],
		"leg_r": [Vector3(0.85, 0.06, 0.55), Vector3(-1, -0.16, -0.18), null]}
	_table["sit"] = {"length": 0.9, "keys": [[0.0, stand], [0.4, _with(one_knee, {"head": Vector3.ZERO})], [0.8, seated], [0.9, seated]]}

	var to_face := {"reach": Vector3(0.06, 0.4, 0.26), "pole": Vector3(0.7, -1, 0.3), "fingers": Vector3(-0.2, 1, -0.1), "index": Vector3(-1, 0, 0.2)}
	var heel := [Vector3(0.2, -0.38, 1), Vector3(0.0, -0.1, -1), 80.0]
	var on_heels := {"hips": Vector3(14, 0, 0), "spine": Vector3(18, 0, 0), "chest": Vector3(12, 0, 0), "neck": Vector3(8, 0, 0),
		"head": Vector3(16, 0, 0), "arm_l": to_face, "arm_r": to_face, "leg_l": heel, "leg_r": heel}
	_table["grieve"] = {"length": 1.1, "keys": [[0.0, stand], [0.45, one_knee], [1.0, on_heels], [1.1, on_heels]]}

	var open_hand := {"upper": Vector3(0.35, -0.85, 0.35), "fore": Vector3(0.35, 0.45, 1)}
	var open_wide := {"upper": Vector3(0.5, -0.8, 0.4), "fore": Vector3(0.7, 0.2, 1)}
	var half_raised := {"upper": Vector3(0.35, -1, 0.15), "fore": Vector3(0.25, -0.5, 0.8)}
	_table["speak"] = {"length": 2.6, "keys": [[0.0, stand], [0.5, {"arm_r": open_hand, "head": Vector3(3, 4, 0), "chest": Vector3(0, 4, 0)}],
		[1.0, {"arm_r": open_wide, "head": Vector3(-2, -4, 0), "arm_l": half_raised}],
		[1.5, {"arm_r": open_hand, "head": Vector3(5, 3, 0), "arm_l": half_raised}],
		[2.0, {"arm_r": open_wide}], [2.6, stand]]}
	# Other ways to stand and speak, one for each temper.
	var easy := {"upper": Vector3(0.3, -1, 0.1), "fore": Vector3(0.15, -0.75, 0.6)}
	var give := {"upper": Vector3(0.32, -0.8, 0.45), "fore": Vector3(0.12, 0.12, 1), "index": Vector3(1, 0.15, 0)}
	var ask := {"upper": Vector3(0.22, -0.6, 0.7), "fore": Vector3(-0.05, 0.3, 1), "index": Vector3(1, 0.3, 0)}
	var heart := {"reach": Vector3(0.0, 0.05, 0.2), "pole": Vector3(1, -0.7, 0), "fingers": Vector3(-1, 0.35, 0), "index": Vector3(0, 1, 0.1)}
	var point := {"upper": Vector3(0.25, -0.35, 0.9), "fore": Vector3(0.0, 0.12, 1)}
	var raised := {"upper": Vector3(0.6, -0.35, 0.6), "fore": Vector3(0.1, 1, 0.45)}
	_table["speak_both"] = {"length": 3.0, "keys": [[0.0, stand], [0.6, {"arm_l": give, "arm_r": give, "head": Vector3(-3, 0, 0)}],
		[1.2, {"arm_l": open_wide, "arm_r": open_wide, "head": Vector3(2, 4, 0), "chest": Vector3(-3, 0, 0)}],
		[1.9, {"arm_l": give, "arm_r": give, "head": Vector3(3, -4, 0)}], [2.4, {"arm_l": easy, "arm_r": give}], [3.0, stand]]}
	_table["speak_heart"] = {"length": 3.4, "keys": [[0.0, stand], [0.7, {"arm_r": heart, "head": Vector3(12, 0, 3), "chest": Vector3(5, 0, 0)}],
		[1.6, {"arm_r": heart, "head": Vector3(5, -5, -2), "chest": Vector3(3, 0, 0), "arm_l": easy}],
		[2.5, {"arm_r": give, "head": Vector3(9, 3, 3), "chest": Vector3(5, 0, 0)}], [3.4, stand]]}
	_table["speak_point"] = {"length": 2.8, "keys": [[0.0, stand], [0.35, {"arm_r": raised, "head": Vector3(-3, 0, 0), "chest": Vector3(-4, -6, 0)}],
		[0.7, {"arm_r": point, "head": Vector3(4, 0, 0), "chest": Vector3(6, 8, 0), "spine": Vector3(5, 0, 0)}],
		[1.4, {"arm_r": point, "head": Vector3(6, 0, 3), "chest": Vector3(4, 8, 0), "spine": Vector3(4, 0, 0)}],
		[1.8, {"arm_r": raised, "head": Vector3(-2, 0, 0)}], [2.1, {"arm_r": point, "chest": Vector3(6, 8, 0), "spine": Vector3(4, 0, 0)}], [2.8, stand]]}
	_table["speak_plead"] = {"length": 3.2, "keys": [[0.0, stand], [0.6, {"arm_l": ask, "arm_r": ask, "spine": Vector3(8, 0, 0), "head": Vector3(-7, 0, 4)}],
		[1.3, {"arm_l": folded, "arm_r": folded, "spine": Vector3(8, 0, 0), "head": Vector3(-4, 0, 0)}],
		[2.2, {"arm_l": ask, "arm_r": ask, "spine": Vector3(10, 0, 0), "head": Vector3(-8, 0, -4)}], [3.2, stand]]}
	# With a bow the left hand is taken; with any other weapon the right.
	for way: String in ["speak", "speak_both", "speak_heart", "speak_point", "speak_plead"]:
		var clip: Dictionary = _table[way]
		var archers: Array = []
		var armed: Array = []
		for key: Array in clip["keys"]:
			archers.append([key[0], _with(key[1], hold_bow)])
			armed.append([key[0], _with(_mirrored(key[1]), hold_mace)])
		_table[way + "_bow"] = {"length": clip["length"], "keys": archers}
		_table[way + "_armed"] = {"length": clip["length"], "keys": armed}

	var under := {"reach": CARRY + Vector3(0.1, 0, 0), "pole": Vector3(1, -0.8, -0.2), "fingers": Vector3(-0.5, 0.1, 1), "index": Vector3(1, 0, 0.5)}
	var bearing := {"arm_l": under, "arm_r": under, "head": Vector3(8, 0, 0)}
	_table["carry"] = {"length": 3.6, "keys": [[0.0, bearing], [1.8, _with(bearing, {"chest": Vector3(-1.5, 0, 0)})], [3.6, bearing]]}

	var arm_back := {"upper": Vector3(0.4, -0.8, -0.7), "fore": Vector3(0.2, -1, -0.2)}
	var squat := [Vector3(0.25, -0.5, 0.85), Vector3(0.06, -0.75, -0.7), 0.0]
	var crouch := {"hips": Vector3(24, 0, 0), "spine": Vector3(14, 0, 0), "head": Vector3(-26, 0, 0),
		"arm_l": arm_back, "arm_r": arm_back, "leg_l": squat, "leg_r": squat}
	var soar := {"hips": Vector3(10, 0, 0), "spine": Vector3(-8, 0, 0), "head": Vector3(-8, 0, 0), "lift": 1.5,
		"arm_l": {"upper": Vector3(0.4, 1, 0.5), "fore": Vector3(0.1, 1, 0.5)}, "arm_r": {"upper": Vector3(0.5, 0.8, 0.5), "fore": Vector3(0.1, 1, 0.6)},
		"leg_l": [Vector3(0.15, -0.6, 0.8), Vector3(0.08, -0.8, -0.6), 35.0], "leg_r": [Vector3(0.12, -1, -0.35), Vector3(0.08, -0.7, -0.75), 55.0]}
	_table["leap"] = {"length": 1.3, "keys": [[0.0, stand], [0.32, crouch], [0.45, _with(soar, {"lift": 0.35})], [0.72, soar], [1.0, crouch], [1.3, stand]]}
	_table["dodge"] = {"length": 0.42, "keys": [[0.0, crouch], [0.14, _with(crouch, {"hips": Vector3(38, 0, 0), "lift": 0.05,
		"leg_r": [Vector3(0.2, -0.8, -0.3), Vector3(0.1, -0.5, -0.9), 50.0]})], [0.42, crouch]]}

	var around := {"reach": Vector3(-0.06, 0.12, 0.42), "pole": Vector3(1, -0.15, 0)}
	var held := {"arm_l": around, "arm_r": _with(around, {"reach": Vector3(-0.08, 0.24, 0.4)}), "head": Vector3(12, 14, 0), "spine": Vector3(6, 0, 0)}
	_table["embrace"] = {"length": 3.4, "keys": [[0.0, stand], [0.45, {"arm_l": open_wide, "arm_r": open_wide}], [0.95, held], [2.8, held], [3.4, stand]]}

	var flex := {"upper": Vector3(0.85, -0.45, -0.25), "fore": Vector3(0.35, 0.3, 0.9)}
	var bellow := _with(brace, {"spine": Vector3(-14, 0, 0), "chest": Vector3(-14, 0, 0), "head": Vector3(-14, 0, 0), "arm_l": flex, "arm_r": flex})
	_table["roar"] = {"length": 1.5, "keys": [[0.0, stand], [0.25, _with(crouch, {"arm_l": flex, "arm_r": flex})], [0.55, bellow], [1.1, bellow], [1.5, stand]]}

	var pinned := {"upper": Vector3(0.12, -1, 0.1), "fore": Vector3(-0.15, -1, 0.35)}
	var strain := _with(brace, {"arm_l": pinned, "arm_r": pinned, "spine": Vector3(10, 0, 8), "chest": Vector3(4, 10, 0)})
	_table["bound"] = {"length": 0.8, "keys": [[0.0, strain], [0.4, _with(strain, {"spine": Vector3(2, 0, -8), "chest": Vector3(-6, -10, 0)})], [0.8, strain]]}
	return _table
