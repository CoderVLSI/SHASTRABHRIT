class_name AimModifier
extends SkeletonModifier3D
## Tilts the upper body so that a drawn bow follows a high or low mark.

## Radians; positive looks up.
var pitch := 0.0:
	set(value):
		pitch = value
		active = absf(value) > 0.01

var _spine := -1


func _process_modification_with_delta(_delta: float) -> void:
	var skeleton := get_skeleton()
	if skeleton == null:
		return
	if _spine < 0:
		_spine = skeleton.find_bone("Spine")
	skeleton.set_bone_pose_rotation(_spine, Quaternion(Vector3.RIGHT, -pitch) * skeleton.get_bone_pose_rotation(_spine))
