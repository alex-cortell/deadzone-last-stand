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
	game = load("res://scenes/network_game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	if not await wait_until(func():
		return game.connected and game.profile_authenticated and game.latest_snapshot.get("count", 0) == 1
	, 12.0):
		fail("client could not load recovered profile")
		return
	var marker_path := ProjectSettings.globalize_path("user://profile_recovery_match_id.txt")
	if not FileAccess.file_exists(marker_path):
		fail("recovery fixture marker was not found")
		return
	var match_id := FileAccess.get_file_as_string(marker_path).strip_edges()
	var profile: Dictionary = game.profile_data
	if int(profile.get("matches_played", 0)) != 1 or int(profile.get("xp", 0)) != 100:
		fail("server did not commit the journaled reward exactly once")
		return
	if int(profile.get("scrap", 0)) != 10 or profile.get("history", []).is_empty():
		fail("recovered reward or match history is missing")
		return
	if str(profile.history[0].get("match_id", "")) != match_id:
		fail("recovered match ID does not match the durable journal")
		return
	var journal_path := ProjectSettings.globalize_path("user://pending_match_rewards").path_join("%s.json" % match_id)
	if FileAccess.file_exists(journal_path):
		fail("server did not remove the recovered journal")
		return
	var scope := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--profile-scope="):
			scope = arg.trim_prefix("--profile-scope=")
	if not scope.is_empty():
		var identity_path := ProjectSettings.globalize_path("user://player_identity_%s.cfg" % scope)
		if FileAccess.file_exists(identity_path):
			DirAccess.remove_absolute(identity_path)
	DirAccess.remove_absolute(marker_path)
	game.multiplayer.multiplayer_peer.disconnect_peer(1)
	print("PASS: pending reward journal recovered once after server restart")
	quit(0)
