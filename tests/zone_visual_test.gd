extends SceneTree


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	if DisplayServer.get_name() == "headless":
		push_error("A graphical renderer is required for zone evidence.")
		quit(1)
		return
	var game = load("res://scenes/network_game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	game.set_physics_process(false)
	game.participants.assign([10, 20])
	game.start_round()
	game.phase = "playing"
	game.zone_radius = 500.0
	game.modern_view.sync_from_game(game, 0.0)
	game.modern_view.camera.position = Vector3(17.0, 2.5, 0.0)
	game.modern_view.camera.look_at(Vector3(0.0, 2.0, 0.0))
	game.status.hide()
	game.profile_button.hide()
	game.cosmetic_store_button.hide()
	game.graphics_label.hide()
	game.graphics_selector.hide()
	game.royale_hud.set_match_state(
		{"phase": "playing", "zone": 500.0, "zone_seconds": 90, "players": {}},
		{"position": Vector2(680, 0), "alive": true, "health": 100}, 0.0, "", 0.0
	)
	await create_timer(0.5).timeout
	await RenderingServer.frame_post_draw
	var error := root.get_texture().get_image().save_png("res://docs/capturas/zona-roja-remodelada.png")
	game.queue_free()
	await process_frame
	if error != OK:
		push_error("Could not save zone evidence: %s" % error)
		quit(1)
		return
	print("PASS: induced zone boundary capture")
	quit(0)
