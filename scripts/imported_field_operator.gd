extends Node3D

const MATT := preload("res://assets/quaternius/field_kit/Characters_Matt.gltf")
const SAM := preload("res://assets/quaternius/field_kit/Characters_Sam.gltf")
const RIFLE := preload("res://assets/quaternius/field_kit/Rifle.gltf")
const PISTOL := preload("res://assets/quaternius/field_kit/Pistol.gltf")
const PROPS := ["Axe", "Guitar", "Knife", "Pistol", "Rifle", "Shotgun", "SMG", "Spear", "WoodenBat_Barbed", "WoodenBat_Saw"]

var use_sam := false
var animation: AnimationPlayer
var rifle: Node3D
var pistol: Node3D
var pose := preload("res://scripts/operator_pose_modifier.gd").new()
var displayed_weapon := ""
var swap_elapsed := 0.0
var recoil_left := 0.0
var was_reloading := false
var previous_flight := "landed"
var freefall_elapsed := 0.0
var previous_air := 0
var gesture_playing := false
var smooth_speed := 0.0
var pack_swing := Vector2.ZERO
var pack_rate := Vector2.ZERO
var previous_motion := Vector2.ZERO
var equipment_time := 0.0
var skin: StandardMaterial3D
var weapon_materials: Array[StandardMaterial3D] = []
var equipment := {}
var shown_loadout: Dictionary
var has_loadout := false
const OUTFIT_TINTS := {
	"ghost_signal_outfit": Color("718989"), "iron_recon_outfit": Color("a8b297"),
	"hazard_control_outfit": Color("ffce79")
}


func _ready() -> void:
	var model := (SAM if use_sam else MATT).instantiate() as Node3D
	model.scale = Vector3.ONE * 1.18
	add_child(model)
	animation = model.find_child("AnimationPlayer", true, false)
	var skeleton := model.find_children("*", "Skeleton3D", true, false)[0] as Skeleton3D
	skeleton.add_child(pose)
	var body := model.find_child("Sam" if use_sam else "Matt", true, false) as MeshInstance3D
	skin = _unique_material(body)
	for prop_name: String in PROPS:
		var prop := model.find_child(prop_name, true, false) as Node3D
		prop.hide()
		if prop_name == "Rifle":
			rifle = prop
		elif prop_name == "Pistol":
			pistol = prop
	weapon_materials = [_unique_material(rifle), _unique_material(pistol)]
	_equipment_piece("backpack", skeleton, "Torso", Vector3(0, 0.70, -0.33), Vector3(0.31, 0.33, 0.19))
	_equipment_piece("helmet", skeleton, "Head", Vector3(0, 1.28, 0.001), Vector3(0.37, 0.19, 0.36))
	_equipment_piece("mask", skeleton, "Head", Vector3(0, 0.98, 0.13), Vector3(0.23, 0.115, 0.10))
	apply_loadout({"outfit": "standard_outfit"})
	for clip: String in ["Idle_Gun", "Walk_Gun", "Run_Gun", "Jump_Idle"]:
		animation.get_animation(clip).loop_mode = Animation.LOOP_LINEAR


func _unique_material(mesh: MeshInstance3D) -> StandardMaterial3D:
	var material := mesh.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
	mesh.set_surface_override_material(0, material)
	return material


func _equipment_piece(slot: String, skeleton: Skeleton3D, bone: String, at: Vector3, dimensions: Vector3) -> void:
	var attachment := BoneAttachment3D.new()
	attachment.bone_name = bone
	skeleton.add_child(attachment)
	var item := MeshInstance3D.new()
	var shape := SphereMesh.new()
	shape.radius = 0.5
	shape.height = 1.0
	shape.is_hemisphere = slot == "helmet"
	shape.radial_segments = 12
	shape.rings = 6
	item.mesh = shape
	var accessory_transform := Transform3D(Basis.from_scale(dimensions), at)
	item.transform = skeleton.get_bone_global_rest(skeleton.find_bone(bone)).affine_inverse() * accessory_transform
	item.set_meta("base_scale", item.scale)
	item.set_meta("base_rotation", item.rotation)
	var material := StandardMaterial3D.new()
	material.roughness = 0.86
	item.material_override = material
	attachment.add_child(item)
	equipment[slot] = item


func apply_loadout(loadout: Dictionary) -> void:
	if has_loadout and shown_loadout == loadout:
		return
	shown_loadout = loadout.duplicate()
	has_loadout = true
	skin.albedo_color = OUTFIT_TINTS.get(str(loadout.get("outfit", "")), Color.WHITE)
	for slot: String in equipment:
		var cosmetic := str(loadout.get(slot, ""))
		var item: MeshInstance3D = equipment[slot]
		item.visible = not cosmetic.is_empty() and not cosmetic.begins_with("no_")
		var special := not cosmetic.begins_with("standard_")
		item.material_override.albedo_color = Color("416d69") if special else Color("303831")
		var base_scale: Vector3 = item.get_meta("base_scale")
		item.scale = base_scale * (1.16 if cosmetic == "relay_backpack" else 1.0)
		var attachment := item.get_parent() as BoneAttachment3D
		attachment.visible = item.visible
	for material: StandardMaterial3D in weapon_materials:
		material.albedo_color = Color("98c2ce") if loadout.get("weapon_skin") == "cold_receiver_skin" else Color.WHITE


func show_preview(weapon: String) -> void:
	rifle.visible = weapon == "rifle"
	pistol.visible = weapon == "pistol"
	if not animation.is_playing():
		animation.play("Idle_Gun", 0.18)


func update_pose(actor: NetworkOperator, delta: float) -> bool:
	apply_loadout(actor.cosmetics_equipped)
	var flight := actor.deployment_state
	var deployed := flight in ["freefall", "parachute"]
	var weapon := actor.weapon
	var just_landed := (previous_air != 0 and actor.visual_air == 0) or (previous_flight in ["freefall", "parachute"] and flight == "landed")
	var just_jumped := previous_air == 0 and actor.visual_air > 0
	if flight == "freefall":
		freefall_elapsed = freefall_elapsed + delta if previous_flight == flight else delta
		pose.freefall_extension = smoothstep(0.03, 0.44, freefall_elapsed)
	else:
		freefall_elapsed = 0.0
	previous_air = actor.visual_air
	previous_flight = flight
	smooth_speed = lerpf(smooth_speed, actor.velocity.length(), 1.0 - exp(-delta * 9.0))
	var reloading := actor.reload_remaining > 0.0 and actor.alive and not deployed
	var reload_started := reloading and not was_reloading
	was_reloading = reloading
	var local_motion := Vector2(actor.velocity.dot(actor.facing), actor.velocity.dot(actor.facing.orthogonal()))
	var acceleration := (local_motion - previous_motion) / maxf(delta, 0.016)
	previous_motion = local_motion
	var lean := Vector2(
		clampf(acceleration.x / 3900.0, -0.07, 0.07),
		clampf(-acceleration.y / 3900.0, -0.07, 0.07)
	)
	if deployed:
		lean += Vector2(-0.035 if flight == "freefall" else 0.025, clampf(local_motion.y / 1800.0, -0.07, 0.07))
	_update_pack_motion(lean if actor.alive else Vector2.ZERO, just_landed and actor.alive, delta)
	_update_weapon(weapon, deployed, delta)
	_update_combat_layer(actor, reloading, deployed, delta)

	if not actor.alive:
		_play("Death", 0.12)
	elif deployed:
		_play("Jump_Idle", 0.19)
	elif just_landed:
		_play("Jump_Land", 0.08)
	elif animation.assigned_animation == "Jump_Land" and smooth_speed > 17.0:
		_update_locomotion(actor)
	elif just_jumped:
		_play("Jump", 0.08)
	elif actor.hit_flash > 0.0 and actor.visual_air == 0 and smooth_speed < 32.0:
		_play("HitReact", 0.06)
	elif actor.gesture_remaining > 0.0 and smooth_speed < 14.0 and not gesture_playing:
		gesture_playing = true
		_play("Wave", 0.15)
	elif not _one_shot_active() or (animation.assigned_animation == "Wave" and smooth_speed >= 14.0):
		_update_locomotion(actor)
	if actor.gesture_remaining <= 0.0:
		gesture_playing = false
	return reload_started


func update_preview_equipment(delta: float) -> void:
	_update_pack_motion(Vector2.ZERO, false, delta)


func _update_pack_motion(target: Vector2, landed: bool, delta: float) -> void:
	var pack: MeshInstance3D = equipment.backpack
	if not pack.visible:
		pack_swing = Vector2.ZERO
		pack_rate = Vector2.ZERO
		return
	equipment_time += delta
	var drive := target + Vector2(sin(equipment_time * 2.2), cos(equipment_time * 1.65)) * 0.008
	if landed:
		pack_rate.x += 1.1
	# Closed form of a critically damped spring. A long render frame cannot
	# destabilize the pose or amplify an impulse.
	const RESPONSE := 9.0
	var offset := pack_swing - drive
	var transient := pack_rate + RESPONSE * offset
	var damping := exp(-RESPONSE * delta)
	pack_swing = drive + (offset + transient * delta) * damping
	pack_rate = (pack_rate - transient * RESPONSE * delta) * damping
	var rest: Vector3 = pack.get_meta("base_rotation")
	pack.rotation = rest + Vector3(clampf(pack_swing.x, -0.13, 0.13), 0.0, clampf(pack_swing.y, -0.12, 0.12))


func _update_weapon(weapon: String, deployed: bool, delta: float) -> void:
	if displayed_weapon.is_empty():
		displayed_weapon = weapon
	if displayed_weapon != weapon:
		swap_elapsed += delta
		if swap_elapsed >= 0.12:
			displayed_weapon = weapon
	else:
		swap_elapsed = move_toward(swap_elapsed, 0.0, delta)
	rifle.visible = displayed_weapon == "rifle" and not deployed
	pistol.visible = displayed_weapon == "pistol" and not deployed


func _update_combat_layer(actor: NetworkOperator, reloading: bool, deployed: bool, delta: float) -> void:
	var blend := 1.0 - exp(-delta * 18.0)
	var usable := actor.alive and not deployed
	var lower := sin(clampf(actor.reload_remaining / float(NetworkOperator.WEAPONS[actor.weapon].reload), 0.0, 1.0) * PI) if reloading else 0.0
	lower = maxf(lower, clampf(swap_elapsed / 0.12, 0.0, 1.0))
	recoil_left = move_toward(recoil_left, 0.0, delta * 9.0)
	pose.lowering = lerpf(pose.lowering, lower if usable else 0.0, blend)
	pose.aim_pitch = lerpf(pose.aim_pitch, -actor.aim_pitch * 0.59 if usable else 0.0, blend)
	pose.recoil = recoil_left * (0.17 if displayed_weapon == "rifle" else 0.24) if usable else 0.0
	pose.weapon_hand_recoil = pose.recoil * 0.32
	var flight_blend := 1.0 - exp(-delta * 5.0)
	pose.freefall_active = actor.alive and actor.deployment_state == "freefall"
	var fall_blend := 1.0 - exp(-delta * 16.0) if pose.freefall_active else flight_blend
	pose.freefall = lerpf(pose.freefall, 1.0 if pose.freefall_active else 0.0, fall_blend)
	pose.parachute = lerpf(pose.parachute, 1.0 if actor.alive and actor.deployment_state == "parachute" else 0.0, flight_blend)
	var steering := clampf(actor.velocity.dot(actor.facing.orthogonal()) / 150.0, -1.0, 1.0) if deployed and actor.alive else 0.0
	pose.flight_steering = lerpf(pose.flight_steering, steering, flight_blend)


func _update_locomotion(actor: NetworkOperator) -> void:
	if actor.visual_air != 0:
		_play("Jump_Idle", 0.11)
		return
	if smooth_speed < 9.0:
		_play("Idle_Gun", 0.22)
		return
	var running := smooth_speed > (86.0 if animation.assigned_animation == "Run_Gun" else 106.0)
	var backwards := actor.velocity.dot(actor.facing) < -smooth_speed * 0.46
	var rate := clampf(smooth_speed / (130.0 if running else 74.0), 0.55, 1.45)
	_play("Run_Gun" if running else "Walk_Gun", 0.19)
	animation.speed_scale = -rate if backwards else rate


func _one_shot_active() -> bool:
	return animation.is_playing() and animation.assigned_animation in ["HitReact", "Jump", "Jump_Land", "Wave"]


func _play(clip: String, transition: float) -> void:
	if animation.assigned_animation == clip:
		return
	animation.speed_scale = 1.0
	animation.play(clip, transition)


func visual_shot() -> void:
	recoil_left = 1.0


static func weapon_model(weapon: String) -> Node3D:
	return (PISTOL if weapon == "pistol" else RIFLE).instantiate() as Node3D
