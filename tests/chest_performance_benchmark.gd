extends SceneTree
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("The chest benchmark requires a graphical renderer.")
		quit(1)
		return
	var started := Time.get_ticks_usec()
	var game: Node2D = load("res://scenes/network_game.tscn").instantiate()
	game.set_meta("reference_mode", true)
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	game.set_physics_process(false)
	var view: Node3D = game.modern_view
	var location := Vector2(-810, 12)
	game.container_visuals = {0: {"type": "legendary_chest", "position": location, "opened": false}}
	game.loot.clear()
	view._sync_loot()
	view._sync_containers()
	var cam: Camera3D = view.camera
	cam.projection = Camera3D.PROJECTION_PERSPECTIVE
	cam.fov = 52.0
	var focal: Vector3 = view.map_point(location, 0.45)
	cam.position = focal + Vector3(1.7, 1.15, 2.7)
	cam.look_at(focal)
	for control in [game.status, game.profile_button, game.cosmetic_store_button, game.graphics_label, game.graphics_selector]:
		control.hide()
	await RenderingServer.frame_post_draw
	print("SCENE_MS ", float(Time.get_ticks_usec() - started) / 1000)
	var capture_path := OS.get_environment("DEADZONE_CHEST_CAPTURE")
	if not capture_path.is_empty() and root.get_texture().get_image().save_png(capture_path) != OK:
		push_error("Could not save the requested chest capture.")
		game.queue_free()
		await process_frame
		quit(1)
		return
	for i in 45:
		await RenderingServer.frame_post_draw
	var previous := Time.get_ticks_usec()
	var samples := PackedFloat64Array()
	for i in 160:
		view._sync_containers()
		view._sync_loot()
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		samples.append(float(now - previous) / 1000)
		previous = now
	samples.sort()
	print("BENCH frames ", samples.size(), " avg_ms ", _mean(samples), " p99_ms ", samples[158],
		" max_ms ", samples[159], " draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),
		" vertices ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),
		" video_bytes ", Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED))
	game.queue_free()
	await process_frame
	print("PASS: fixed camera chest benchmark")
	quit()

func _mean(samples: PackedFloat64Array) -> float:
	var total := 0.0
	for sample in samples:
		total += sample
	return total / samples.size()
