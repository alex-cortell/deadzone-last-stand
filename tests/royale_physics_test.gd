extends SceneTree

const PHYSICS := preload("res://scripts/royale_physics.gd")
var failures := 0


func _initialize() -> void:
	run.call_deferred()


func expect(condition: bool, message: String) -> void:
	if not condition:
		failures += 1
		push_error(message)


func run() -> void:
	var world := PHYSICS.new()
	root.add_child(world)
	var actor := NetworkOperator.new()
	var target := NetworkOperator.new()
	root.add_child(actor)
	root.add_child(target)
	actor.position = Vector2(600, 0)
	target.position = Vector2(700, 0)
	actor.facing = Vector2.RIGHT
	actor.deployment_state = "landed"
	target.deployment_state = "landed"
	world.prepare(actor)
	world.prepare(target)
	await physics_frame
	expect(world.trace(actor).target == target, "A horizontal shot should hit an operator at torso height")
	actor.aim_pitch = 0.6
	expect(world.trace(actor).target == null, "A shot above the hitbox should miss")
	actor.aim_pitch = 0.0
	target.ground_height = 4.0
	world.prepare(target)
	await physics_frame
	expect(world.trace(actor).target == null, "Ground-level shots should pass beneath an elevated operator")
	var max_height := 0.0
	for frame in 65:
		await physics_frame
		world.step(actor, frame >= 2 and frame <= 4, 1.0 / 60.0)
		max_height = maxf(max_height, actor.ground_height)
	expect(max_height > 0.5 and actor.ground_height < 0.05, "Gravity must bring a jumping operator back to the floor")
	actor.position = Vector2(600, 0)
	actor.ground_height = 0.0
	actor.velocity = Vector2(120, 0)
	world.prepare(actor)
	await physics_frame
	world.step(actor, false, 1.0 / 60.0)
	expect(actor.velocity.x > 0.0 and actor.velocity.x < 120.0, "Ground movement should accelerate instead of snapping to full speed")
	for frame in 30:
		await physics_frame
		actor.velocity = Vector2(120, 0)
		world.step(actor, false, 1.0 / 60.0)
	var speed_before_braking := actor.velocity.x
	expect(speed_before_braking > 110.0 and speed_before_braking <= 120.0, "Ground movement should approach its requested speed")
	actor.velocity = Vector2.ZERO
	await physics_frame
	world.step(actor, false, 1.0 / 60.0)
	expect(actor.velocity.x >= 0.0 and actor.velocity.x < speed_before_braking, "Releasing movement should apply physical deceleration")
	for frame in 20:
		await physics_frame
		actor.velocity = Vector2.ZERO
		world.step(actor, false, 1.0 / 60.0)
	expect(actor.velocity.length() < 0.5, "Ground friction should settle the operator after releasing movement")
	actor.position = PHYSICS.ground_point(Vector3(2.0, 0.0, 4.9))
	actor.velocity = Vector2(0, 120)
	for frame in 112:
		await physics_frame
		actor.velocity = Vector2(0, 120)
		world.step(actor, false, 1.0 / 60.0)
	expect(actor.ground_height > 0.3, "The loading ramp must raise the authoritative operator")
	actor.ground_height = 0.0
	actor.velocity = Vector2.ZERO
	actor.position = Vector2(835, 75)
	target.position = Vector2(1100, 75)
	target.ground_height = 0.0
	world.prepare(actor)
	world.prepare(target)
	await physics_frame
	expect(world.trace(actor).target == null, "A low barricade must stop a ground-level shot")
	actor.ground_height = 0.75
	world.prepare(actor)
	await physics_frame
	expect(world.trace(actor).target == target, "An elevated shot may pass over a low barricade")
	actor.ground_height = 0.0
	actor.position = Vector2(-840, -177)
	actor.facing = Vector2.UP
	target.position = Vector2(-840, -330)
	target.ground_height = 0.0
	world.prepare(actor)
	world.prepare(target)
	world.set_door_locked(true)
	expect(not PHYSICS.can_reach(Vector2(-840, -225), 0.0, Vector2(-840, -268), true), "An interaction must not cross the locked door")
	expect(PHYSICS.can_reach(Vector2(-840, -225), 0.0, Vector2(-840, -268), false), "The same interaction path must reopen after BLACKOUT")
	await physics_frame
	expect(world.trace(actor).target == null, "A locked BLACKOUT door must block a shot")
	world.set_door_locked(false)
	await physics_frame
	expect(world.trace(actor).target == target, "The same path must reopen after BLACKOUT")
	var debris := preload("res://scripts/impact_debris.gd").new()
	root.add_child(debris)
	for burst in 12:
		debris.scatter(Vector3(0, 0.75, 0), Vector3.UP)
	expect(debris.fragments == debris.MAX_FRAGMENTS, "Impact fragments must respect the local body budget")
	var chip := debris.get_child(1) as RigidBody3D
	chip.linear_velocity = Vector3.DOWN
	chip.angular_velocity = Vector3.ZERO
	for frame in 44:
		await physics_frame
	expect(chip.position.y >= 0.01 and chip.position.y <= 0.18, "Rigid debris should fall and collide with the district floor")
	await create_timer(debris.LIFETIME).timeout
	expect(debris.fragments == 0, "Expired fragments should release their local body slots")
	debris.queue_free()
	world.queue_free()
	actor.queue_free()
	target.queue_free()
	await process_frame
	if failures == 0:
		print("PASS: royale 3D hitboxes, pitch, jump, gravity and BLACKOUT collision")
	quit(0 if failures == 0 else 1)
