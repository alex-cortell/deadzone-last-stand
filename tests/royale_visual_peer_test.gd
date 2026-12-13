extends SceneTree

var game
var own_data: Dictionary:
	get:
		return game.snapshots.get(game.multiplayer.get_unique_id(), {})


func _initialize() -> void:
	run.call_deferred()


func wait_for(predicate: Callable, seconds: float) -> bool:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < deadline:
		if predicate.call():
			return true
		await create_timer(0.06).timeout
	return false


func capture(name: String) -> bool:
	await RenderingServer.frame_post_draw
	var directory := OS.get_environment("DEADZONE_CAPTURE_DIR")
	if directory.is_empty():
		directory = "res://docs/capturas"
	return root.get_texture().get_image().save_png(directory.path_join(name + ".png")) == OK


func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("A graphical renderer is required for the Battle Royale evidence.")
		quit(1)
		return
	change_scene_to_file("res://scenes/network_game.tscn")
	await process_frame
	await process_frame
	game = current_scene
	game.set_physics_process(false)
	if not await wait_for(func(): return game.profile_authenticated and game.owner_id == game.multiplayer.get_unique_id(), 12):
		fail("The graphical client could not authenticate as host.")
		return
	game.request_toggle_bots.rpc_id(1)
	if not await wait_for(func(): return bool(game.latest_snapshot.get("fill_bots", false)), 3):
		fail("The server did not enable bots.")
		return
	game.request_start.rpc_id(1)
	if not await wait_for(func(): return own_data.get("deployment_state") == "aboard", 8):
		fail("DROPSHIP-09 deployment did not begin.")
		return
	await create_timer(0.35).timeout
	if not await capture("royale-3d-despliegue"):
		fail("Could not save the deployment capture.")
		return
	var operator: Node3D = game.modern_view.actor_nodes.get(game.multiplayer.get_unique_id())
	if operator == null or operator.get_node_or_null("IMPORTED_OPERATOR") == null:
		fail("The deployed player did not use the imported field rig.")
		return
	game.request_jump.rpc_id(1)
	if not await wait_for(func(): return own_data.get("deployment_state") == "freefall", 5):
		fail("The network jump did not enter freefall.")
		return
	await create_timer(0.85).timeout
	if not await capture("premium-caida-libre"):
		fail("Could not save freefall evidence.")
		return
	game.request_parachute.rpc_id(1)
	if not await wait_for(func(): return own_data.get("deployment_state") == "parachute", 5):
		fail("The network parachute did not open.")
		return
	# Keep the fixture away from the bots' first landing sectors so live combat
	# cannot end the player's reload and jump checks before they are exercised.
	var drop_position: Vector2 = own_data.position
	var away := Vector2(signf(drop_position.x), signf(drop_position.y)).normalized()
	var landing_deadline := Time.get_ticks_msec() + 25000
	var flight_sequence := 1
	while own_data.get("deployment_state") == "parachute" and Time.get_ticks_msec() < landing_deadline:
		game.submit_input.rpc_id(1, flight_sequence, away, away, false, false, 0, false)
		if flight_sequence == 10 and not await capture("royale-3d-paracaidas"):
			fail("Could not save the parachute capture.")
			return
		flight_sequence += 1
		await create_timer(0.10).timeout
	if own_data.get("deployment_state") != "landed" or flight_sequence <= 10:
		fail("The local participant did not complete the parachute descent.")
		return
	if not await capture("premium-aterrizaje"):
		fail("Could not save landing evidence.")
		return
	if not await wait_for(func(): return game.phase == "playing", 25):
		fail("The participants did not land.")
		return
	var heading := _clear_camera_heading(own_data.position)
	game.modern_view.orbit_yaw = atan2(-heading.x, -heading.y)
	game.submit_input.rpc_id(1, 190, Vector2.ZERO, heading, false, false, 0, false)
	await create_timer(0.2).timeout
	if not await capture("royale-3d-partida"):
		fail("Could not save the shoulder-camera capture.")
		return
	if game.royale_hud == null or not game.royale_hud.visible or int(game.royale_hud.own.get("ammo", -1)) != int(own_data.ammo):
		fail("The combat HUD did not receive the local player's authoritative ammunition.")
		return
	game.royale_hud.toggle_map()
	await process_frame
	var map_hud: Control = game.royale_hud
	var map_click := InputEventMouseButton.new()
	map_click.button_index = MOUSE_BUTTON_LEFT
	map_click.pressed = true
	map_click.position = Vector2(640, 360)
	map_hud._gui_input(map_click)
	if not game._blocks_combat_input() or map_hud.marker == null or not await capture("royale-mapa-tactico"):
		fail("The tactical map did not block combat controls or render.")
		return
	game.royale_hud.toggle_map()
	game._open_inventory_overlay()
	await process_frame
	if not game.inventory_overlay.visible or not await capture("royale-inventario"):
		fail("The live authoritative inventory did not render.")
		return
	game._close_inventory_overlay()
	game.set_process(false)
	var camera: Camera3D = game.modern_view.camera
	var gameplay_transform := camera.transform
	camera.position = Vector3(12.0, 3.2, -3.1)
	camera.look_at(Vector3(7.5, 0.9, 2.8))
	var captured_prop := await capture("royale-asfalto-camioneta")
	camera.transform = gameplay_transform
	game.set_process(true)
	if not captured_prop:
		fail("The vehicle and road material capture could not be saved.")
		return
	var generator := game.modern_view.find_child("BLACKOUT_PORTABLE_GENERATOR", true, false) as Node3D
	if generator == null:
		fail("The licensed BLACKOUT generator did not load.")
		return
	game.set_process(false)
	camera.position = generator.position + Vector3(1.7, 1.15, 2.6)
	camera.look_at(generator.position + Vector3(0, 0.53, 0))
	var generator_capture := await capture("live-blackout-generator")
	camera.transform = gameplay_transform
	game.set_process(true)
	if not generator_capture:
		fail("The generator capture failed.")
		return
	var sample_times := PackedFloat64Array()
	await RenderingServer.frame_post_draw
	var previous_frame := Time.get_ticks_usec()
	for frame in 90:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		sample_times.append(float(now - previous_frame) / 1000.0)
		previous_frame = now
	sample_times.sort()
	print("Visual frame sample: %d frames, p50 %.2f ms, p95 %.2f ms, scene draws %d at %s" % [
		sample_times.size(), sample_times[45], sample_times[85],
		int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), root.size
	])
	var before := int(own_data.get("ammo", 0))
	game.submit_input.rpc_id(1, 200, Vector2.ZERO, heading, true, false, 0, false)
	if not await wait_for(func(): return int(own_data.get("ammo", 0)) < before, 3):
		fail("The server did not validate the graphical client's shot.")
		return
	if not await wait_for(func(): return not game.modern_view.shot_effects.is_empty(), 2):
		fail("The validated shot did not create its visual effects pool.")
		return
	if not await capture("live-weapon-feedback"):
		fail("The validated shot capture failed.")
		return
	game.submit_input.rpc_id(1, 201, Vector2.ZERO, heading, false, true, 0, false)
	if not await wait_for(func(): return int(own_data.get("reload_ms", 0)) > 250, 3):
		fail("The server did not replicate reload timing.")
		return
	var depleted := int(own_data.ammo)
	await create_timer(0.25).timeout
	if own_data.get("reloading", false) and int(own_data.ammo) != depleted:
		fail("A pending reload updated ammunition early.")
		return
	if not await capture("animation-recarga-enet"):
		fail("A pending reload updated ammunition early or the reload capture failed.")
		return
	if not await wait_for(func(): return int(own_data.get("ammo", 0)) > depleted and not own_data.get("reloading", true), 4):
		fail("Reload did not replenish ammunition (phase=%s, alive=%s, ammo=%s, reserve=%s, reload_ms=%s)." % [
			game.phase, own_data.get("alive"), own_data.get("ammo"),
			own_data.get("reserve"), own_data.get("reload_ms")
		])
		return
	game.submit_input.rpc_id(1, 202, heading, heading, false, false, 0, false)
	await create_timer(0.28).timeout
	game.submit_input.rpc_id(1, 203, Vector2.ZERO, heading, false, false, 0, false, true)
	if not await wait_for(func(): return float(own_data.get("ground_height", 0.0)) > 0.15 and int(own_data.get("air", 0)) == 1, 3):
		fail("The server jump height did not replicate.")
		return
	await create_timer(0.10).timeout
	if not await capture("animation-salto-enet"):
		fail("The replicated jump capture failed.")
		return
	if "--complete" in OS.get_cmdline_user_args():
		if not await wait_for(func():
			return game.phase == "finished" and bool(game.result_data.get("finalized", false)) and not bool(game.result_data.get("rewards_pending", true))
		, 230):
			fail("The real-time round did not finalize persisted rewards.")
			return
		await create_timer(0.65).timeout
		if not await capture("royale-3d-resultado"):
			fail("Could not save the finalized result capture.")
			return
		print("PASS: full graphical round at normal speed with finalized rewards")
	print("PASS: live Battle Royale, 3D client captures, airborne state and authoritative reload")
	if "--showcase" in OS.get_cmdline_user_args():
		await _record_exploration()
	game.queue_free()
	await process_frame
	quit(0)


func _record_exploration() -> void:
	var deadline := Time.get_ticks_msec() + 12000
	var sequence := 240
	var direction := _clear_camera_heading(own_data.position)
	var last_turn := Time.get_ticks_msec()
	while Time.get_ticks_msec() < deadline and game.phase == "playing" and own_data.get("alive", false):
		var focal: Vector3 = game.modern_view.map_point(own_data.position, 1.0)
		var ahead := focal + Vector3(direction.x, 0.0, direction.y) * 2.4
		var reached: Vector3 = game.modern_view._clip_segment(focal, ahead, 0.3)
		if focal.distance_to(reached) < 1.6 and Time.get_ticks_msec() > last_turn + 500:
			direction = _clear_camera_heading(own_data.position)
			last_turn = Time.get_ticks_msec()
		game.modern_view.orbit_yaw = lerp_angle(game.modern_view.orbit_yaw, atan2(-direction.x, -direction.y), 0.28)
		game.submit_input.rpc_id(1, sequence, direction, direction, false, false, 0, false)
		sequence += 1
		await create_timer(0.12).timeout
	if game.phase == "playing" and own_data.get("alive", false):
		game.submit_input.rpc_id(1, sequence, Vector2.ZERO, direction, false, false, 0, false)


func _clear_camera_heading(world_position: Vector2) -> Vector2:
	var preferred := -world_position.normalized()
	if preferred.length_squared() < 0.001:
		preferred = Vector2.UP
	var focal: Vector3 = game.modern_view.map_point(world_position, 1.32)
	var best_heading := preferred
	var best_clearance := 0.0
	for step in 16:
		var candidate := preferred.rotated(TAU * step / 16.0)
		var rear := Vector3(-candidate.x, 0.12, -candidate.y) * 3.4
		var point: Vector3 = game.modern_view._clip_segment(focal, focal + rear, 0.18)
		var ahead := focal + Vector3(candidate.x, 0.0, candidate.y) * 7.0
		var forward_point: Vector3 = game.modern_view._clip_segment(focal, ahead, 0.07)
		var clearance := focal.distance_to(point) + focal.distance_to(forward_point) * 0.45
		if clearance > best_clearance + 0.05:
			best_clearance = clearance
			best_heading = candidate
	return best_heading


func fail(message: String) -> void:
	push_error(message)
	if is_instance_valid(game):
		game.queue_free()
		await process_frame
	quit(1)
