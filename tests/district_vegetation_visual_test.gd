extends SceneTree


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("A graphical renderer is required for district evidence.")
		quit(1)
		return
	var scene = load("res://scenes/modern_25d_reference.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	var game = scene.get_node("NetworkGame")
	game.set_process(false)
	game.set_physics_process(false)
	for actor: Node3D in game.modern_view.actor_nodes.values():
		actor.hide()
	game.status.hide()
	game.graphics_label.hide()
	game.graphics_selector.hide()
	game.profile_button.hide()
	game.cosmetic_store_button.hide()
	game.modern_view.zone_instance.hide()
	game.modern_view.zone_barrier.hide()
	game.modern_view.tracer_instance.hide()
	var camera: Camera3D = game.modern_view.camera
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.position = Vector3(12.0, 2.4, 0.0)
	camera.look_at(Vector3(-12.0, 0.5, -2.0))
	await create_timer(0.7).timeout
	await RenderingServer.frame_post_draw
	var before := OS.get_cmdline_user_args().has("--before") or OS.get_cmdline_user_args().has("--machine-before")
	var suffix := "antes" if before else "despues"
	var error := OK
	if not OS.get_cmdline_user_args().has("--machine-before"):
		error = root.get_texture().get_image().save_png("res://docs/capturas/distrito-vegetacion-%s.png" % suffix)
	var frame_times: Array[float] = []
	var previous := Time.get_ticks_usec()
	for frame in 90:
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		frame_times.append(float(now - previous) / 1000.0)
		previous = now
	frame_times.sort()
	print("District sample: 90 frames, p50 %.2f ms, p95 %.2f ms, draws %d" % [
		frame_times[45], frame_times[85], int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME))
	])
	camera.position = Vector3(-17.2, 1.8, -6.8)
	camera.look_at(Vector3(-20.0, 0.9, -10.0))
	await RenderingServer.frame_post_draw
	var machine_error := root.get_texture().get_image().save_png("res://docs/capturas/distrito-maquinaria-%s.png" % suffix)
	camera.position = Vector3(-17.5, 2.8, -15.1)
	camera.look_at(Vector3(-18.5, 1.8, -18.0))
	await RenderingServer.frame_post_draw
	var pipes_error := root.get_texture().get_image().save_png("res://docs/capturas/distrito-tuberias-%s.png" % suffix)
	scene.queue_free()
	await process_frame
	if error != OK or machine_error != OK or pipes_error != OK:
		push_error("Could not save district evidence: %s, %s, %s" % [error, machine_error, pipes_error])
		quit(1)
		return
	print("PASS: induced district vegetation capture (%s)" % suffix)
	quit(0)
