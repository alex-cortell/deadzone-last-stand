extends SkeletonModifier3D
## Presentation-only layer over the source skeleton. The imported clips own full-body locomotion.

var aim_pitch := 0.0
var recoil := 0.0
var weapon_hand_recoil := 0.0
var lowering := 0.0
var freefall := 0.0
var parachute := 0.0
var flight_steering := 0.0
var flight_phase := 0.0


func _process_modification_with_delta(delta: float) -> void:
	flight_phase = fposmod(flight_phase + delta * 8.0, TAU * 2.0) if freefall + parachute > 0.005 else 0.0
	var flutter := sin(flight_phase) * freefall
	var canopy_swing := sin(flight_phase * 0.5) * parachute
	var skeleton := get_skeleton()
	_rotate_bone(skeleton, "Torso", Vector3.RIGHT, aim_pitch + recoil * 0.48 - lowering * 0.10)
	_rotate_bone(skeleton, "UpperArm.L", Vector3.RIGHT, -lowering * 0.34 + weapon_hand_recoil)
	_rotate_bone(skeleton, "UpperArm.R", Vector3.RIGHT, -lowering * 0.25 + weapon_hand_recoil)
	_rotate_bone(skeleton, "UpperArm.L", Vector3.FORWARD, -(freefall * 0.75 + parachute * 1.35))
	_rotate_bone(skeleton, "UpperArm.R", Vector3.FORWARD, freefall * 0.75 + parachute * 1.35)
	_rotate_bone(skeleton, "LowerArm.L", Vector3.RIGHT, freefall * 0.25 - parachute * 0.4 + flutter * 0.10 + canopy_swing * 0.045)
	_rotate_bone(skeleton, "LowerArm.R", Vector3.RIGHT, freefall * 0.25 - parachute * 0.4 - flutter * 0.10 - canopy_swing * 0.045)
	_rotate_bone(skeleton, "UpperLeg.L", Vector3.FORWARD, freefall * 0.25 + flight_steering * 0.10)
	_rotate_bone(skeleton, "UpperLeg.R", Vector3.FORWARD, -freefall * 0.25 + flight_steering * 0.10)
	_rotate_bone(skeleton, "LowerLeg.L", Vector3.RIGHT, freefall * 0.30 + parachute * 0.12 + flutter * 0.16)
	_rotate_bone(skeleton, "LowerLeg.R", Vector3.RIGHT, freefall * 0.30 + parachute * 0.12 - flutter * 0.16)


func _rotate_bone(skeleton: Skeleton3D, bone_name: String, axis: Vector3, angle: float) -> void:
	var index := skeleton.find_bone(bone_name)
	if index < 0 or absf(angle) < 0.0001:
		return
	var current := skeleton.get_bone_pose_rotation(index)
	var bone_basis := skeleton.get_bone_global_pose(index).basis.orthonormalized()
	skeleton.set_bone_pose_rotation(index, current * Quaternion(bone_basis.inverse() * axis, angle))
