extends SceneTree


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("A graphical renderer is required for flight evidence.")
		quit(1)
		return
	var game = load("res://scenes/network_game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	game.set_physics_process(false)
	game.participants.assign([10])
	game.start_round()
	var actor: NetworkOperator = game.actors[10]
	actor.position = Vector2.ZERO
	actor.altitude = 85.0
	actor.facing = Vector2.UP
	actor.velocity = Vector2(90.0, 0.0)
	actor.deployment_state = "freefall"
	var view = game.modern_view
	var camera: Camera3D = view.camera
	var height := actor.altitude * NetworkOperator.DEPLOYMENT_METERS_PER_UNIT
	var suffix := "antes" if OS.get_cmdline_user_args().has("--before") else "despues"
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--capture-suffix="):
			suffix = argument.trim_prefix("--capture-suffix=").validate_filename()
	game.status.hide()
	game.profile_button.hide()
	game.cosmetic_store_button.hide()
	game.graphics_label.hide()
	game.graphics_selector.hide()
	for step in 5:
		view.sync_from_game(game, 1.0 / 30.0)
		await process_frame
	view.zone_instance.hide()
	view.zone_barrier.hide()
	view.tracer_instance.hide()
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.position = Vector3(2.6, height + 1.4, 3.5)
	camera.look_at(Vector3(0, height + 0.9, 0))
	await RenderingServer.frame_post_draw
	if not await capture("salida-dropship-" + suffix):
		return
	for step in 25:
		view.sync_from_game(game, 1.0 / 30.0)
		await process_frame
	view.zone_instance.hide()
	view.zone_barrier.hide()
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.position = Vector3(4.3, height + 1.75, 1.6)
	camera.look_at(Vector3(0, height + 0.9, 0))
	await RenderingServer.frame_post_draw
	if not await capture("caida-libre-" + suffix):
		return
	actor.deployment_state = "parachute"
	for step in 6:
		view.sync_from_game(game, 1.0 / 30.0)
		await process_frame
	view.zone_instance.hide()
	view.zone_barrier.hide()
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.position = Vector3(4.0, height + 2.0, 6.5)
	camera.look_at(Vector3(0, height + 1.5, 0))
	await RenderingServer.frame_post_draw
	if not await capture("paracaidas-apertura-" + suffix):
		return
	for step in 36:
		view.sync_from_game(game, 1.0 / 30.0)
		await process_frame
	view.zone_instance.hide()
	view.zone_barrier.hide()
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.position = Vector3(4.0, height + 2.0, 6.5)
	camera.look_at(Vector3(0, height + 1.7, 0))
	await RenderingServer.frame_post_draw
	if not await capture("paracaidas-descenso-" + suffix):
		return
	if OS.get_cmdline_user_args().has("--capture-flight-camera"):
		view._update_shoulder_camera(10, 1.0 / 30.0)
		await RenderingServer.frame_post_draw
		if not await capture("camara-descenso-" + suffix):
			return
	game.queue_free()
	await process_frame
	print("PASS: induced flight and parachute captures (%s)" % suffix)
	quit(0)


func capture(name: String) -> bool:
	var error := root.get_texture().get_image().save_png("res://docs/capturas/" + name + ".png")
	if error != OK:
		push_error("Could not save %s: %s" % [name, error])
		quit(1)
		return false
	return true
