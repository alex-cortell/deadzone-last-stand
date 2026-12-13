extends SceneTree

var game


func _initialize() -> void:
	call_deferred("run_test")


func fail(message: String) -> void:
	push_error(message)
	quit(1)


func wait_until(predicate: Callable, seconds: float) -> bool:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < deadline:
		if predicate.call():
			return true
		await create_timer(0.1).timeout
	return false


func run_test() -> void:
	var minimum_matches := 1
	var profile_scope := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--minimum-matches="):
			minimum_matches = int(arg.trim_prefix("--minimum-matches="))
		elif arg.begins_with("--profile-scope="):
			profile_scope = arg.trim_prefix("--profile-scope=")
	game = load("res://scenes/network_game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	if not await wait_until(func():
		return game.connected and game.profile_authenticated and game.latest_snapshot.get("count", 0) == 1
	, 12.0):
		fail("client could not authenticate the saved profile after server restart")
		return
	if int(game.profile_data.get("matches_played", 0)) < minimum_matches:
		fail("match history did not survive the server and client restart")
		return
	if int(game.profile_data.get("xp", 0)) < 100 or int(game.profile_data.get("scrap", 0)) < 10:
		fail("persisted XP and SCRAP were not loaded after reconnect")
		return
	if game.profile_data.get("history", []).is_empty():
		fail("persisted match history is empty after reconnect")
		return
	if not profile_scope.is_empty():
		var identity_path := ProjectSettings.globalize_path("user://player_identity_%s.cfg" % profile_scope)
		if FileAccess.file_exists(identity_path):
			DirAccess.remove_absolute(identity_path)
	game.multiplayer.multiplayer_peer.disconnect_peer(1)
	game.queue_free()
	await process_frame
	print("PASS: profile, rewards and history persisted across client and server restart")
	quit(0)
