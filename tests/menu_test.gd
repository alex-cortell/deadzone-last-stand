extends SceneTree


func _initialize() -> void:
	call_deferred("run_test")


func press_button(label: String) -> bool:
	for node in current_scene.find_children("*", "Button", true, false):
		if node.text == label:
			node.pressed.emit()
			return true
	return false


func fail(message: String) -> void:
	push_error(message)
	quit(1)


func run_test() -> void:
	var launch_scene := str(ProjectSettings.get_setting("application/run/main_scene"))
	if change_scene_to_file(launch_scene) != OK:
		fail("Configured launch scene could not load")
		return
	var loading_shown := false
	var deadline := Time.get_ticks_msec() + 10000
	while Time.get_ticks_msec() < deadline:
		await process_frame
		if current_scene == null:
			continue
		if current_scene.scene_file_path == "res://scenes/main_menu.tscn":
			break
		var progress := current_scene.get_node_or_null("%Progress") as ProgressBar
		loading_shown = loading_shown or (progress != null and progress.visible)
	if current_scene == null or current_scene.scene_file_path != "res://scenes/main_menu.tscn":
		fail("Startup did not reach THE BASTION")
		return
	if not loading_shown:
		fail("Startup did not display a loading phase")
		return
	if current_scene.active_section != "JUGAR" or current_scene.multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		fail("Lobby did not open on JUGAR in offline mode")
		return
	var play_actions: Array[Button] = current_scene.section_action_buttons
	if play_actions.size() != 1 or play_actions[0].text != "BATTLE ROYALE 3D":
		fail("The play menu must expose only Battle Royale 3D")
		return
	current_scene._select_section("OPERACIONES", false)
	if not current_scene.section_action_buttons.is_empty():
		fail("Operations must not expose legacy mode shortcuts")
		return
	current_scene._select_section("JUGAR", false)
	if not press_button("BATTLE ROYALE 3D"):
		fail("Battle Royale 3D button missing")
		return
	var started := false
	var briefing_shown := false
	deadline = Time.get_ticks_msec() + 18000
	while Time.get_ticks_msec() < deadline:
		await create_timer(0.06).timeout
		if current_scene != null and current_scene.scene_file_path == "res://scenes/network_game.tscn":
			var briefing: Control = current_scene.deployment_loading
			if not briefing_shown and briefing.visible:
				briefing_shown = true
				var capture_path := OS.get_environment("DEADZONE_BRIEFING_CAPTURE")
				if not capture_path.is_empty() and DisplayServer.get_name() != "headless":
					await RenderingServer.frame_post_draw
					if root.get_texture().get_image().save_png(capture_path) != OK:
						fail("Could not save the deployment briefing capture")
						return
			if current_scene.profile_authenticated and current_scene.phase == "deployment":
				started = true
				break
	if not started:
		fail("The public action did not authenticate and reach deployment automatically")
		return
	if not briefing_shown or current_scene.deployment_loading.visible:
		fail("The deployment briefing must appear during countdown and clear before flight")
		return
	if current_scene.modern_view == null or not current_scene.latest_snapshot.fill_bots:
		fail("The managed session must use 3D and enable server bots")
		return
	var escape := InputEventKey.new()
	escape.keycode = KEY_ESCAPE
	escape.pressed = true
	current_scene._unhandled_key_input(escape)
	await process_frame
	await process_frame
	if current_scene == null or current_scene.scene_file_path != "res://scenes/main_menu.tscn":
		fail("Escape did not return to THE BASTION")
		return
	print("PASS: THE BASTION, single 3D action, authenticated local deployment and return")
	quit(0)
