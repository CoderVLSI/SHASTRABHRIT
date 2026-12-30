class_name GazeModifier
extends SkeletonModifier3D
## Turns the neck and head toward a point, as far as a neck goes; the eyes do the rest.

const SIDE := 1.0
const TILT := 0.42

## What is looked at, in world space; INF for nothing.
var point := Vector3.INF
## The part of the turn left for the eyes, -1 to 1 each way.
var rest := Vector2.ZERO

var _neck := -1
var _head := -1
var _turn := Vector2.ZERO


func _process_modification_with_delta(delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	if _head < 0:
		_neck = skeleton.find_bone("Neck")
		_head = skeleton.find_bone("Head")
		if _head < 0:
			active = false
			return
	var wanted := Vector2.ZERO
	var over := Vector2.ZERO
	if point != Vector3.INF:
		# In the frame of the shoulders, which already lean and turn with the pose.
		var chest := skeleton.global_transform * skeleton.get_bone_global_pose(skeleton.get_bone_parent(_neck))
		var eyes := skeleton.global_transform * skeleton.get_bone_global_pose(_head).origin
		var to := chest.basis.orthonormalized().inverse() * (point - eyes)
		var angles := Vector2(atan2(to.x, to.z), atan2(to.y, Vector2(to.x, to.z).length()))
		# Nobody looks behind their own back.
		if absf(angles.x) < 2.1:
			wanted = Vector2(clampf(angles.x * 0.85, -SIDE, SIDE), clampf(angles.y * 0.8, -TILT, TILT))
			over = angles - wanted
	_turn = _turn.lerp(wanted, 1.0 - exp(-4.5 * delta))
	rest = rest.lerp(Vector2(clampf(over.x * 2.2, -0.9, 0.9), clampf(over.y * 2.0, -0.8, 0.8)), 1.0 - exp(-9.0 * delta))
	if _turn.length_squared() < 0.00001:
		return
	var half := Quaternion.from_euler(Vector3(-_turn.y * 0.5, _turn.x * 0.5, 0))
	for bone in [_neck, _head]:
		if bone >= 0:
			skeleton.set_bone_pose_rotation(bone, half * skeleton.get_bone_pose_rotation(bone))
