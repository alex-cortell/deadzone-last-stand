extends SceneTree

const OPERATOR_VISUAL := preload("res://scripts/imported_field_operator.gd")
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func run() -> void:
	var actor := NetworkOperator.new()
	var visual := OPERATOR_VISUAL.new()
	root.add_child(actor)
	root.add_child(visual)
	await process_frame
	visual.update_pose(actor, 0.1)
	expect(visual.animation.assigned_animation == "Idle_Gun" and visual.rifle.visible, "Default armed idle must use the imported rifle rig")
	actor.velocity = Vector2(70.0, 0.0)
	actor.facing = Vector2.RIGHT
	visual.update_pose(actor, 1.0)
	expect(visual.animation.assigned_animation == "Walk_Gun", "Walk clip must follow authoritative speed")
	actor.velocity = Vector2(-130.0, 0.0)
	visual.update_pose(actor, 1.0)
	expect(visual.animation.assigned_animation == "Run_Gun" and visual.animation.speed_scale < 0.0, "Backward motion must reverse the cycle")
	actor.cosmetics_equipped["backpack"] = "relay_backpack"
	for frame in 8:
		visual.update_pose(actor, 1.0 / 60.0)
	var pack: MeshInstance3D = visual.equipment.backpack
	var rest: Vector3 = pack.get_meta("base_rotation")
	actor.visual_air = 1
	visual.update_pose(actor, 0.1)
	expect(visual.animation.assigned_animation == "Jump", "A replicated upward velocity must start the jump")
	actor.visual_air = 0
	visual.update_pose(actor, 0.1)
	expect(visual.animation.assigned_animation == "Jump_Land", "Returning to the floor must trigger the landing clip")
	expect(absf(pack.rotation.x - rest.x) > 0.012 and absf(pack.rotation.x - rest.x) <= 0.131,
		"The backpack should react to landing within its angular limit.")
	actor.deployment_state = "freefall"
	actor.velocity = Vector2(0.0, 150.0)
	visual.update_pose(actor, 1.0)
	expect(visual.pose.freefall > 0.99 and visual.pose.parachute < 0.01, "Freefall should blend into its own skeletal pose")
	expect(absf(visual.pose.flight_steering) > 0.9, "Flight posture should respond to lateral movement")
	actor.deployment_state = "parachute"
	visual.update_pose(actor, 1.0)
	expect(visual.animation.assigned_animation == "Jump_Idle" and not visual.rifle.visible, "Parachuting hides the weapon and overrides ground clips")
	expect(visual.pose.parachute > 0.99 and visual.pose.freefall < 0.01, "Parachuting should transition away from the freefall pose")
	actor.deployment_state = "landed"
	visual.update_pose(actor, 1.0)
	expect(visual.pose.parachute < 0.01 and absf(visual.pose.flight_steering) < 0.01, "Landing should release the flight pose")
	actor.weapon = "pistol"
	visual.update_pose(actor, 0.06)
	expect(visual.rifle.visible and not visual.pistol.visible, "A weapon swap must lower the old prop before the mesh changes")
	visual.update_pose(actor, 0.08)
	expect(visual.pistol.visible and not visual.rifle.visible, "The selected weapon must appear after the cosmetic transition")
	actor.reload_remaining = 0.50
	expect(visual.update_pose(actor, 0.08) and visual.pose.lowering > 0.0, "Reload begins a cosmetic cue and layers a lowering pose")
	expect(not visual.update_pose(actor, 0.08), "Reload cue must not restart on each frame")
	visual.visual_shot()
	actor.reload_remaining = 0.0
	visual.update_pose(actor, 0.01)
	expect(visual.pose.recoil > 0.0, "Server shot cue must produce visual recoil")
	actor.velocity = Vector2.ZERO
	actor.hit_flash = 0.1
	visual.update_pose(actor, 0.5)
	expect(visual.animation.assigned_animation == "HitReact", "A stationary ground hit should play the authored reaction")
	actor.hit_flash = 0.0
	actor.play_gesture("bastion_salute")
	visual.update_pose(actor, 0.05)
	expect(visual.animation.assigned_animation == "Wave", "A replicated gesture should play the imported greeting")
	actor.alive = false
	visual.update_pose(actor, 0.01)
	expect(visual.animation.assigned_animation == "Death" and visual.pose.recoil == 0.0, "Death must override pending visual actions")
	visual.free()
	actor.free()
	if failures == 0:
		print("PASS: native operator clips, replicated motion states and presentation-only combat poses")
	quit(0 if failures == 0 else 1)
