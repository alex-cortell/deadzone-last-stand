extends SkeletonModifier3D
## Presentation-only layer over the source skeleton. The imported clips own full-body locomotion.

var aim_pitch := 0.0
var recoil := 0.0
var weapon_hand_recoil := 0.0
var lowering := 0.0
var freefall := 0.0
var freefall_active := false
var freefall_extension := 0.0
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
	_rotate_bone(skeleton, "UpperArm.L", Vector3.FORWARD, -parachute * 1.35)
	_rotate_bone(skeleton, "UpperArm.R", Vector3.FORWARD, parachute * 1.35)
	_rotate_bone(skeleton, "LowerArm.L", Vector3.RIGHT, -parachute * 0.4 + canopy_swing * 0.045)
	_rotate_bone(skeleton, "LowerArm.R", Vector3.RIGHT, -parachute * 0.4 - canopy_swing * 0.045)
	_rotate_bone(skeleton, "LowerLeg.L", Vector3.RIGHT, parachute * 0.12)
	_rotate_bone(skeleton, "LowerLeg.R", Vector3.RIGHT, parachute * 0.12)
	if freefall > 0.005:
		_apply_freefall(skeleton, flutter)


func _apply_freefall(skeleton: Skeleton3D, flutter: float) -> void:
	# Positive Z is the model's chest side. Once the model pitches forward,
	# the shins bend back into the airflow and both forearms frame the head.
	var spread := freefall_extension
	var leg_weight := 1.0 if freefall_active else freefall
	var steer := flight_steering
	_rotate_bone(skeleton, "Torso", Vector3.RIGHT, -0.07 * spread * freefall)
	_rotate_bone(skeleton, "Head", Vector3.RIGHT, -0.32 * spread * freefall)
	_point_limb(skeleton, "UpperArm.L", Vector3(lerpf(0.65, 0.93, spread), lerpf(-0.54, 0.16, spread), 0.22 + steer * 0.15), freefall)
	_point_limb(skeleton, "UpperArm.R", Vector3(lerpf(-0.59, -0.93, spread), lerpf(-0.64, 0.16, spread), 0.22 - steer * 0.15), freefall)
	_point_limb(skeleton, "LowerArm.L", Vector3(0.24, lerpf(0.45, 0.87, spread), 0.37 + flutter * 0.08), freefall)
	_point_limb(skeleton, "LowerArm.R", Vector3(-0.24, lerpf(0.40, 0.87, spread), 0.37 - flutter * 0.08), freefall)
	_point_limb(skeleton, "UpperLeg.L", Vector3(lerpf(0.18, 0.28, spread), -0.91, lerpf(0.30, 0.04, spread)), leg_weight)
	_point_limb(skeleton, "UpperLeg.R", Vector3(lerpf(-0.18, -0.28, spread), -0.94, lerpf(-0.08, 0.04, spread)), leg_weight)
	_point_limb(skeleton, "LowerLeg.L", Vector3(0.07, lerpf(-0.80, -0.64, spread), lerpf(-0.56, -0.76, spread) + flutter * 0.06), leg_weight, true)
	_point_limb(skeleton, "LowerLeg.R", Vector3(-0.07, lerpf(-0.83, -0.64, spread), lerpf(-0.50, -0.76, spread) - flutter * 0.06), leg_weight, true)
	_follow_shin(skeleton, "Foot.L", "LowerLeg.L", leg_weight)
	_follow_shin(skeleton, "Foot.R", "LowerLeg.R", leg_weight)

func _follow_shin(skeleton: Skeleton3D, foot_name: String, shin_name: String, weight: float) -> void:
	# The imported feet sit under Root as separate IK targets. Their skin
	# weights still affect the boots, so carry them with the freefall shins.
	var foot := skeleton.find_bone(foot_name)
	var shin := skeleton.find_bone(shin_name)
	if foot < 0 or shin < 0:
		return
	var current := skeleton.get_bone_global_pose(foot)
	var offset := skeleton.get_bone_global_rest(shin).affine_inverse() * skeleton.get_bone_global_rest(foot)
	var target := skeleton.get_bone_global_pose(shin) * offset
	skeleton.set_bone_global_pose(foot, current.interpolate_with(target, weight))


func _point_limb(skeleton: Skeleton3D, bone_name: String, direction: Vector3, weight: float, stabilize_twist := false) -> void:
	var index := skeleton.find_bone(bone_name)
	if index < 0:
		return
	var current := skeleton.get_bone_pose_rotation(index)
	var basis := skeleton.get_bone_global_pose(index).basis.orthonormalized()
	if stabilize_twist:
		basis = skeleton.get_bone_global_rest(index).basis.orthonormalized()
	var swing := Quaternion(basis.y, direction.normalized())
	var parent := skeleton.get_bone_parent(index)
	var parent_basis := skeleton.get_bone_global_pose(parent).basis.orthonormalized()
	var target := (parent_basis.inverse() * Basis(swing) * basis).get_rotation_quaternion()
	skeleton.set_bone_pose_rotation(index, current.slerp(target, weight))


func _rotate_bone(skeleton: Skeleton3D, bone_name: String, axis: Vector3, angle: float) -> void:
	var index := skeleton.find_bone(bone_name)
	if index < 0 or absf(angle) < 0.0001:
		return
	var current := skeleton.get_bone_pose_rotation(index)
	var bone_basis := skeleton.get_bone_global_pose(index).basis.orthonormalized()
	skeleton.set_bone_pose_rotation(index, current * Quaternion(bone_basis.inverse() * axis, angle))
