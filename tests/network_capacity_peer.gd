extends SceneTree

var game
var expected := 0
var profile_scope := ""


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
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--players="):
			expected = int(arg.trim_prefix("--players="))
		elif arg.begins_with("--profile-scope="):
			profile_scope = arg.trim_prefix("--profile-scope=")
	if expected < 2 or expected > 16:
		fail("invalid client count")
		return
	game = load("res://scenes/network_game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	if not await wait_until(func():
		return game.connected and game.profile_authenticated and game.latest_snapshot.get("count", 0) == expected
	, 40.0):
		fail("not all clients reached the lobby")
		return
	if game.owner_id == game.multiplayer.get_unique_id():
		await create_timer(1.0).timeout
		game.request_start.rpc_id(1)
	var sequence := 0
	var deadline := Time.get_ticks_msec() + 20000
	while Time.get_ticks_msec() < deadline and game.phase != "playing":
		sequence += 1
		if game.phase == "deployment":
			game.request_jump.rpc_id(1)
		game.submit_input.rpc_id(1, sequence, Vector2.ZERO, Vector2.RIGHT, false, false, 0, false)
		await create_timer(0.06).timeout
	if game.phase != "playing" or game.snapshots.size() != expected:
		fail("deployment did not finish with all participants")
		return
	for player: Dictionary in game.snapshots.values():
		if player.bot != 0:
			fail("capacity test unexpectedly received a bot")
			return
	await create_timer(6.0).timeout
	game.multiplayer.multiplayer_peer.disconnect_peer(1)
	await create_timer(0.5).timeout
	if not profile_scope.is_empty():
		var identity_path := ProjectSettings.globalize_path("user://player_identity_%s.cfg" % profile_scope)
		if FileAccess.file_exists(identity_path):
			DirAccess.remove_absolute(identity_path)
	print("PASS: capacity client %d" % expected)
	quit(0)
