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
	var player: NetworkOperator = game.actors[10]
	var waiting_player: NetworkOperator = game.actors[20]
	check(game.phase == "deployment", "A new round should enter the deployment phase")
	check(player.deployment_state == "aboard" and player.collision_layer == 0, "Players should start aboard the dropship")
	check(game.dropship_from != game.dropship_to, "The aircraft route should have a non-zero length")
	game.inputs[10].jump = true
	game.inputs[10].time = Time.get_ticks_msec()
	game.simulate_deployment(0.1)
	check(player.deployment_state == "freefall", "Jump input should leave the aircraft")
	check(waiting_player.deployment_state == "aboard", "One player's jump must not eject the others")
	check(not game.inputs[10].jump, "Leaving the aircraft should consume the jump input")
	var exit_speed := player.descent_speed
	game.simulate_deployment(0.05)
	check(player.descent_speed > exit_speed and player.descent_speed < game.FREEFALL_SPEED, "Freefall should accelerate before reaching terminal speed")
	game.inputs[10].move = Vector2.RIGHT
	game.inputs[10].jump = false
	game.inputs[10].parachute = true
	game.inputs[10].time = Time.get_ticks_msec()
	game.simulate_deployment(0.1)
	check(player.deployment_state == "parachute", "Manual parachute deployment should be accepted")
	check(player.deployment_velocity.x > 0.0 and player.deployment_velocity.x < game.DEPLOYMENT_HORIZONTAL_SPEED, "Air steering should accelerate rather than snap to full speed")
	game.simulate_deployment(0.3)
	var glide_before_releasing := player.deployment_velocity.x
	check(glide_before_releasing < game.PARACHUTE_GLIDE_SPEED, "A canopy should take time to reach glide speed")
	var speed_before_opening: float = player.descent_speed
	game.inputs[10].move = Vector2.ZERO
	game.simulate_deployment(0.1)
	check(player.deployment_velocity.x > 0.0, "Releasing steering should retain horizontal momentum")
	check(player.descent_speed < speed_before_opening and player.descent_speed > game.PARACHUTE_SPEED, "Opening the parachute should brake descent gradually")
	for index in 10:
		game.simulate_deployment(0.1)
	check(is_equal_approx(player.descent_speed, game.PARACHUTE_SPEED), "Parachute descent should settle at its terminal speed")
	player.cosmetics_equipped["parachute"] = "ghost_signal_parachute"
	game.modern_view.sync_from_game(game, 0.1)
	var barrier: MeshInstance3D = game.modern_view.zone_barrier
	check(barrier.visible, "The zone barrier should be visible during deployment")
	check(is_equal_approx(barrier.scale.x, game.zone_radius * game.modern_view.MAP_SCALE), "The barrier must use the authoritative zone radius")
	check((barrier.mesh as CylinderMesh).height > NetworkOperator.DEPLOYMENT_ALTITUDE * NetworkOperator.DEPLOYMENT_METERS_PER_UNIT, "The barrier should extend above deployment altitude")
	var rendered_operator: Node3D = game.modern_view.actor_nodes[10]
	check(rendered_operator.get_node_or_null("HEALTH_BAR") == null, "Combatants must not show overhead health bars")
	var view: Node3D = game.modern_view
	view._update_shoulder_camera(10, 0.1)
	var camera: Camera3D = view.camera
	check(camera.global_transform.basis.z.y > 0.15, "The descent camera should point down towards the landing area")
	check(game.PARACHUTE_GLIDE_SPEED >= 195.0, "Opening early should provide meaningful horizontal range")
	var canopy := rendered_operator.get_node_or_null("DeploymentCanopy")
	check(canopy != null and canopy.visible and canopy.current_id == "ghost_signal_parachute", "The 3D client should draw the equipped canopy during deployment")
	check(canopy.scale.x < 0.4, "The canopy should still be opening shortly after deployment")
	var shadow: MeshInstance3D = rendered_operator.get_meta("shadow")
	check(is_equal_approx(shadow.position.y + player.altitude * NetworkOperator.DEPLOYMENT_METERS_PER_UNIT, 0.012), "The airborne contact shadow should stay at ground level")
	canopy.update_descent(0.0, 1.2)
	check(is_equal_approx(canopy.scale.x, 1.0), "The canopy should reach its full width after opening")
	canopy.update_descent(1.0, 0.2)
	check(canopy.steering_load > 0.0 and canopy.steering_load < 1.0, "Canopy bank should lag behind a sudden steering change")
	check(float(canopy.cloth[0].get_shader_parameter("tension_wave")) > 0.075, "Steering should drive the fabric deformation")
	player.altitude = 0.1
	game.simulate_deployment(0.1)
	check(player.deployment_state == "landed" and player.collision_layer == 2, "Landing should restore the player collision layer")
	check(player.deployment_velocity == Vector2.ZERO and is_zero_approx(player.descent_speed), "Landing should clear deployment momentum")
	game.modern_view.sync_from_game(game, 0.1)
	check(canopy != null and not canopy.visible, "Landing should hide the canopy")
	check(is_zero_approx(canopy.descent_time) and is_equal_approx(shadow.position.y, 0.012), "Landing should reset the canopy and ground the shadow")
	player.position = Vector2(-190, 25)
	var landing_point := player.position
	var ammo_before := player.ammo
	game.inputs[10].move = Vector2.RIGHT
	game.inputs[10].aim = Vector2.RIGHT
	game.inputs[10].shoot = true
	for step in 12:
		game.inputs[10].time = Time.get_ticks_msec()
		game.simulate_deployment(1.0 / 60.0)
	check(game.phase == "deployment" and waiting_player.deployment_state == "aboard", "The other player should still be aboard")
	check(player.position.x > landing_point.x + 5.0, "A landed player should move before the others land")
	check(player.ammo == ammo_before, "Movement before combat must not allow early firing")
	game.inputs[10].shoot = false
	game.dropship_elapsed = game.DROPSHIP_ROUTE_DURATION - 0.01
	game.simulate_deployment(0.1)
	check(waiting_player.deployment_state == "freefall", "Players remaining aboard should be ejected at route end")
	waiting_player.altitude = game.AUTO_PARACHUTE_ALTITUDE + 0.1
	game.simulate_deployment(0.01)
	check(waiting_player.deployment_state == "parachute", "The safety parachute should open automatically")
	waiting_player.altitude = 0.1
	game.simulate_deployment(0.1)
	check(game.phase == "playing" and waiting_player.deployment_state == "landed", "The match should begin after all players land")
	game.zone_radius = 100.0
	game.modern_view.sync_from_game(game, 0.1)
	check(barrier.visible and is_equal_approx(barrier.scale.x, 100.0 * game.modern_view.MAP_SCALE), "The barrier should follow the shrinking zone")
	game.phase = "finished"
	game.modern_view.sync_from_game(game, 0.1)
	check(not barrier.visible, "The barrier should be hidden outside a round")
	check(is_zero_approx(game.RoyaleHUD.distance_outside_zone(Vector2(100, 0), 100.0)), "The zone boundary should not be reported as outside")
	check(is_zero_approx(game.RoyaleHUD.distance_outside_zone(Vector2.ZERO, 100.0)), "Players inside the zone should not have a safety distance")
	check(is_equal_approx(game.RoyaleHUD.distance_outside_zone(Vector2(300, 400), 100.0), 10.0), "Safety distance should use the authoritative radius and world scale")
	var snapshot: Dictionary = game.make_snapshot()
	check(snapshot.players[10].deployment_state == "landed", "Deployment state should be included in server snapshots")
	game.queue_free()
	await process_frame
	if failures.is_empty():
		print("PASS: voluntary dropship jump, parachute, landing and automatic ejection")
		quit(0)
	else:
		quit(1)
