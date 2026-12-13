extends SceneTree

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	if DisplayServer.get_name() == "headless":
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
	var preset := OS.get_environment("DZ_RENDER_PRESET")
	view.set_graphics_quality("ultra" if preset.is_empty() else preset)
	for control in [game.status, game.profile_button, game.cosmetic_store_button, game.graphics_label, game.graphics_selector]:
		control.hide()
	await RenderingServer.frame_post_draw
	var load_ms := float(Time.get_ticks_usec() - started) / 1000.0
	for i in 90:
		view.sync_from_game(game, 1.0 / 120.0)
		await RenderingServer.frame_post_draw
	var samples := PackedFloat64Array()
	var update_total := 0.0
	var last := Time.get_ticks_usec()
	for frame in 1000:
		if frame % 6 == 0:
			game.zone_radius -= 0.6
		if frame % 90 == 0:
			game.show_shot(Vector2(-820, -620), Vector2(-725, -480))
		elif frame % 90 == 12 and not game.tracers.is_empty():
			game.tracers.clear()
			if game.get("tracer_revision") != null:
				game.tracer_revision += 1
		var mark := Time.get_ticks_usec()
		view.sync_from_game(game, 1.0 / 120.0)
		update_total += (Time.get_ticks_usec() - mark) / 1000.0
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		samples.append(float(now - last) / 1000.0)
		last = now
	samples.sort()
	var total := 0.0
	var slow := 0.0
	for index in samples.size():
		total += samples[index]
		if index >= 990:
			slow += samples[index]
	print("RENDER avg_fps=%.2f low1=%.2f low01=%.2f avg_frame_ms=%.4f update_ms=%.4f scene_ms=%.2f draws=%d vram=%d" % [
		1000000.0 / total, 10000.0 / slow, 1000.0 / samples[999], total / 1000.0, update_total / 1000.0,
		load_ms, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)])
	var destination := OS.get_environment("DZ_RENDER_CAPTURE")
	if not destination.is_empty():
		root.get_texture().get_image().save_png(destination)
	game.queue_free()
	await process_frame
	print("PASS: fixed render workload")
	quit()
