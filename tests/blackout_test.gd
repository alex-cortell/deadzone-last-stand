extends SceneTree

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("run_test")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)


func run_test() -> void:
	var game = load("res://scenes/network_game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.participants.assign([10, 20])
	game.start_round()
	for participant: NetworkOperator in game.actors.values():
		participant.deployment_state = "landed"
		participant.altitude = 0.0
		participant.collision_layer = 2
	game.phase = "playing"
	var actor: NetworkOperator = game.actors[10]
	actor.position = IronDistrict.BLACKOUT_DOOR.get_center()
	await physics_frame
	await physics_frame
	game.round_time = game.BLACKOUT_START - 1.0
	game.update_blackout(0.1)
	check(not game.blackout_active, "Blackout must not start early")
	game.round_time = game.BLACKOUT_START
	game.update_blackout(0.1)
	check(game.blackout_active and not game.blackout_door_locked, "Occupied door should remain open")
	actor.position = Vector2.ZERO
	await physics_frame
	game.update_blackout(0.1)
	await physics_frame
	var ray := PhysicsRayQueryParameters2D.create(Vector2(-840, -340), Vector2(-840, -170), 1)
	var space: PhysicsDirectSpaceState2D = game.get_world_2d().direct_space_state
	check(game.blackout_door_locked and not space.intersect_ray(ray).is_empty(), "Blackout door must block the route and shots")
	var snapshot: Dictionary = game.make_snapshot()
	check(snapshot.blackout and snapshot.blackout_door, "Snapshot must synchronize blackout and door state")
	game.restore_generator(actor)
	check(game.blackout_active, "Distant player must not restore the generator")
	actor.position = IronDistrict.GENERATOR
	game.restore_generator(actor)
	await physics_frame
	check(not game.blackout_active and not game.blackout_door_locked, "Nearby player should restore power")
	check(space.intersect_ray(ray).is_empty(), "Restored door must open the route")
	game.update_blackout(0.1)
	check(not game.blackout_active, "Restored event must not restart in the same round")
	game.blackout_active = true
	game.blackout_elapsed = game.BLACKOUT_DURATION
	game.update_blackout(0.1)
	check(not game.blackout_active, "Blackout should end after its timeout")
	game.start_round()
	check(not game.blackout_started and not game.blackout_active, "Rematch must reset blackout")
	game.queue_free()
	await process_frame
	if failures.is_empty():
		print("PASS: blackout timing, occupancy, collision, restoration and reset")
		quit(0)
	else:
		quit(1)
