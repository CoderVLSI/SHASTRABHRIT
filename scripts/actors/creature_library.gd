class_name CreatureLibrary
extends RefCounted
## Clips for birds and four-footed animals, whose rigs differ from the humanoid one.
## Every contract animation name maps to one of a few clips.

const MAP := {"walk": "move", "run": "move", "strafe": "move", "leap": "move", "bow_draw": "threat", "roar": "threat",
	"bow_shoot": "strike", "mace_swing": "strike", "slash": "strike", "punch": "strike", "punch_l": "strike", "throw": "strike",
	"dodge": "strike", "hit": "flinch", "fall": "fall", "sleep": "fall", "bow_down": "bow", "pray": "bow", "embrace": "bow",
	"kneel": "rest", "sit": "rest", "grieve": "grieve", "speak": "speak", "bound": "flinch", "idle": "idle"}

const BIRD_LEG := 0.675
const DEER_LEG := 0.7285

static var _cache := {}


static func clip_for(anim: String) -> String:
	return MAP.get(anim, "idle")


static func for_model(model: String, skeleton: Skeleton3D, imported: AnimationPlayer) -> AnimationLibrary:
	if not _cache.has(model):
		_cache[model] = _bird(skeleton, imported) if skeleton.find_bone("Breast") >= 0 else _deer(skeleton, imported)
	return _cache[model]


## The first of the named clips that the model has, or the one it does have.
static func _copy(imported: AnimationPlayer, clips: Array, looped: bool) -> Animation:
	var found := imported.get_animation_list()[0]
	for clip: String in clips:
		if imported.has_animation(clip):
			found = clip
			break
	var animation := imported.get_animation(found).duplicate(true) as Animation
	animation.loop_mode = Animation.LOOP_LINEAR if looped else Animation.LOOP_NONE
	return animation


## Adds bones the source clip leaves alone, so that no clip lets a limb jump back to rest.
static func _hold_rest(animation: Animation, skeleton: Skeleton3D, root_lift := 0.0) -> Animation:
	var keyed := {}
	for track in animation.get_track_count():
		keyed["%s/%d" % [animation.track_get_path(track).get_concatenated_subnames(), animation.track_get_type(track)]] = true
	for i in skeleton.get_bone_count():
		var bone := skeleton.get_bone_name(i)
		var path := NodePath("Skeleton3D:" + bone)
		if not keyed.has("%s/%d" % [bone, Animation.TYPE_ROTATION_3D]):
			animation.rotation_track_insert_key(_track(animation, path, Animation.TYPE_ROTATION_3D), 0.0, Quaternion.IDENTITY)
		if bone == "Root" and not keyed.has("%s/%d" % [bone, Animation.TYPE_POSITION_3D]):
			animation.position_track_insert_key(_track(animation, path, Animation.TYPE_POSITION_3D), 0.0, Vector3(0, root_lift, 0))
	return animation


static func _track(animation: Animation, path: NodePath, type: int) -> int:
	var track := animation.add_track(type)
	animation.track_set_path(track, path)
	return track


## Horses, cattle and elephants name their legs differently from the golden deer.
static func _named(skeleton: Skeleton3D, bone: String) -> String:
	if skeleton.find_bone(bone) >= 0:
		return bone
	return bone.replace("Front", "Fore").replace("Leg", "Upper").replace("Shin", "Lower")


## Leg length against the vultures' or the golden deer's, for which the offsets were written.
static func _size(skeleton: Skeleton3D) -> float:
	var bird := skeleton.find_bone("Breast") >= 0
	var bone := skeleton.find_bone("Leg.L" if bird else _named(skeleton, "HindLeg.L"))
	return skeleton.get_bone_global_rest(bone).origin.y / (BIRD_LEG if bird else DEER_LEG) if bone >= 0 else 1.0


## `keys` holds [time, {bone: degrees}, root offset].
static func _posed(skeleton: Skeleton3D, length: float, looped: bool, keys: Array) -> Animation:
	var animation := Animation.new()
	animation.length = length
	animation.loop_mode = Animation.LOOP_LINEAR if looped else Animation.LOOP_NONE
	var bones := {}
	for key: Array in keys:
		for bone: String in key[1]:
			if skeleton.find_bone(_named(skeleton, bone)) >= 0:
				bones[bone] = true
	for bone: String in bones:
		var track := _track(animation, NodePath("Skeleton3D:" + _named(skeleton, bone)), Animation.TYPE_ROTATION_3D)
		for key: Array in keys:
			var degrees: Vector3 = key[1].get(bone, Vector3.ZERO)
			animation.rotation_track_insert_key(track, key[0], Quaternion.from_euler(degrees * (PI / 180.0)))
	var root := _track(animation, ^"Skeleton3D:Root", Animation.TYPE_POSITION_3D)
	for key: Array in keys:
		animation.position_track_insert_key(root, key[0], (key[2] if key.size() > 2 else Vector3.ZERO) * _size(skeleton))
	return _hold_rest(animation, skeleton)


static func _both(pose: Dictionary, bone: String, degrees: Vector3) -> void:
	pose[bone + ".L"] = degrees
	pose[bone + ".R"] = degrees * Vector3(1, -1, -1)


static func _bird(skeleton: Skeleton3D, imported: AnimationPlayer) -> AnimationLibrary:
	var library := AnimationLibrary.new()
	library.add_animation("idle", _hold_rest(_copy(imported, ["Look"], true), skeleton))
	library.add_animation("speak", _hold_rest(_copy(imported, ["Look"], false), skeleton))
	library.add_animation("move", _hold_rest(_copy(imported, ["Wingbeat", "Display"], true), skeleton, 0.9 * _size(skeleton)))
	library.add_animation("threat", _hold_rest(_copy(imported, ["Wingbeat", "Display"], false), skeleton, 0.25 * _size(skeleton)))
	var back := {"Breast": Vector3(-25, 0, 0), "Neck": Vector3(-20, 0, 0)}
	_both(back, "Wing", Vector3(0, 25, 45))
	_both(back, "Leg", Vector3(-30, 0, 0))
	var stab := {"Breast": Vector3(35, 0, 0), "Neck": Vector3(30, 0, 0), "Head": Vector3(-30, 0, 0)}
	_both(stab, "Wing", Vector3(0, -30, -35))
	_both(stab, "Leg", Vector3(-70, 0, 0))
	library.add_animation("strike", _posed(skeleton, 0.7, false, [[0.0, {}], [0.2, back, Vector3(0, 0.7, -0.2)],
		[0.34, stab, Vector3(0, 0.5, 0.6)], [0.7, {}]]))
	var recoil := {"Breast": Vector3(-18, 10, 0), "Neck": Vector3(-15, 0, 0)}
	_both(recoil, "Wing", Vector3(0, 0, 25))
	library.add_animation("flinch", _posed(skeleton, 0.45, false, [[0.0, {}], [0.12, recoil], [0.45, {}]]))
	var low := {"Breast": Vector3(22, 0, 0), "Neck": Vector3(35, 0, 0), "Head": Vector3(15, 0, 0)}
	_both(low, "Leg", Vector3(-22, 0, 0))
	library.add_animation("bow", _posed(skeleton, 2.2, false, [[0.0, {}], [0.7, low], [1.5, low], [2.2, {}]]))
	var settled := {"Neck": Vector3(6, 0, 0)}
	_both(settled, "Leg", Vector3(-75, 0, 0))
	library.add_animation("rest", _posed(skeleton, 0.9, false, [[0.0, {}], [0.8, settled, Vector3(0, -0.42, 0)], [0.9, settled, Vector3(0, -0.42, 0)]]))
	var mourning := {"Neck": Vector3(45, 0, 0), "Head": Vector3(25, 0, 0)}
	_both(mourning, "Leg", Vector3(-75, 0, 0))
	library.add_animation("grieve", _posed(skeleton, 0.9, false, [[0.0, {}], [0.8, mourning, Vector3(0, -0.42, 0)], [0.9, mourning, Vector3(0, -0.42, 0)]]))
	# Struck down: breast on the ground, wings spread and slack.
	var down := {"Breast": Vector3(30, 0, 8), "Neck": Vector3(50, 12, 0), "Head": Vector3(-30, 10, 0), "Fan": Vector3(-20, 0, 0)}
	_both(down, "Leg", Vector3(60, 0, 0))
	down["Wing.L"] = Vector3(-10, 10, -62)
	down["Wing.R"] = Vector3(-10, -10, 46)
	down["Elbow.L"] = Vector3(0, 0, 38)
	down["Elbow.R"] = Vector3(0, 0, -30)
	var place := Vector3(0, -0.52, 0)
	library.add_animation("fall", _posed(skeleton, 1.1, false, [[0.0, {}], [0.3, recoil, Vector3(0, 0.1, 0)], [0.95, down, place], [1.1, down, place]]))
	return library


static func _deer(skeleton: Skeleton3D, imported: AnimationPlayer) -> AnimationLibrary:
	var library := AnimationLibrary.new()
	library.add_animation("idle", _hold_rest(_copy(imported, ["Listen", "Idle"], true), skeleton))
	library.add_animation("speak", _hold_rest(_copy(imported, ["Listen", "Idle"], false), skeleton))
	library.add_animation("bow", _hold_rest(_copy(imported, ["Bow", "Nod", "Salute"], false), skeleton))
	# A bounding run: the front and hind pairs work in turn.
	var keys: Array = []
	for i in 9:
		var phase := TAU * i / 8.0
		var pose := {"Chest": Vector3(-6.0 * sin(phase), 0, 0), "Neck": Vector3(14 + 6.0 * sin(phase), 0, 0), "Tail": Vector3(-30, 0, 0)}
		for side: Array in [["L", 0.0], ["R", 0.5]]:
			var front := sin(phase + side[1])
			var hind := sin(phase + 2.6 + side[1])
			pose["FrontLeg." + side[0]] = Vector3(-38.0 * front, 0, 0)
			pose["FrontShin." + side[0]] = Vector3(maxf(0.0, cos(phase + side[1])) * 70.0, 0, 0)
			pose["HindLeg." + side[0]] = Vector3(-38.0 * hind, 0, 0)
			pose["HindShin." + side[0]] = Vector3(maxf(0.0, cos(phase + 2.6 + side[1])) * 45.0, 0, 0)
		keys.append([0.5 * i / 8.0, pose, Vector3(0, 0.1 + 0.1 * sin(phase), 0)])
	library.add_animation("move", _posed(skeleton, 0.5, true, keys))
	var toss := {"Neck": Vector3(-22, 0, 0), "Head": Vector3(-10, 0, 0)}
	library.add_animation("threat", _posed(skeleton, 1.0, false, [[0.0, {}], [0.3, toss], [0.7, toss], [1.0, {}]]))
	var butt := {"Neck": Vector3(50, 0, 0), "Head": Vector3(20, 0, 0)}
	library.add_animation("strike", _posed(skeleton, 0.6, false, [[0.0, {}], [0.2, toss], [0.34, butt, Vector3(0, 0, 0.3)], [0.6, {}]]))
	library.add_animation("flinch", _posed(skeleton, 0.45, false, [[0.0, {}], [0.12, {"Neck": Vector3(-20, 18, 0), "Chest": Vector3(-6, 0, 0)}], [0.45, {}]]))
	var folded := {}
	for side: String in ["L", "R"]:
		folded["FrontLeg." + side] = Vector3(-75, 0, 0)
		folded["FrontShin." + side] = Vector3(150, 0, 0)
		folded["HindLeg." + side] = Vector3(-70, 0, 0)
		folded["HindShin." + side] = Vector3(135, 0, 0)
	var ground := Vector3(0, -0.5, 0)
	library.add_animation("rest", _posed(skeleton, 1.0, false, [[0.0, {}], [0.9, folded, ground], [1.0, folded, ground]]))
	var sad := folded.duplicate()
	sad["Neck"] = Vector3(40, 0, 0)
	library.add_animation("grieve", _posed(skeleton, 1.0, false, [[0.0, {}], [0.9, sad, ground], [1.0, sad, ground]]))
	var side_down := {"Root": Vector3(0, 0, 86), "Neck": Vector3(25, 0, 0), "FrontLeg.L": Vector3(-25, 0, 0), "FrontShin.L": Vector3(35, 0, 0),
		"HindLeg.R": Vector3(20, 0, 0)}
	var lie := Vector3(0.7, 0.16, 0)
	library.add_animation("fall", _posed(skeleton, 1.0, false, [[0.0, {}], [0.3, {"FrontLeg.L": Vector3(-30, 0, 0), "FrontLeg.R": Vector3(-20, 0, 0)}],
		[0.85, side_down, lie], [1.0, side_down, lie]]))
	return library
