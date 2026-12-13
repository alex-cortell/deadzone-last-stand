extends SceneTree

var game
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
		await create_timer(0.05).timeout
	return false


func run_test() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--profile-scope="):
			profile_scope = arg.trim_prefix("--profile-scope=")
	game = load("res://scenes/network_game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	if not await wait_until(func():
		return game.connected and game.profile_authenticated and game.latest_snapshot.get("count", 0) == 1
	, 10.0):
		fail("client did not reach lobby")
		return
	game.request_toggle_bots.rpc_id(1)
	if not await wait_until(func(): return game.latest_snapshot.get("fill_bots", false), 3.0):
		fail("could not enable bots")
		return
	game.request_start.rpc_id(1)
	if not await wait_until(func(): return game.latest_snapshot.get("blackout", false) and game.latest_snapshot.get("blackout_door", false), 8.0):
		fail("client did not receive blackout and locked door")
		return
	if not game.arena.blackout_active or not game.arena.door_locked:
		fail("client map did not apply blackout state")
		return
	var sequence := 0
	var deadline := Time.get_ticks_msec() + 3000
	while game.latest_snapshot.get("blackout", true) and Time.get_ticks_msec() < deadline:
		sequence += 1
		game.submit_input.rpc_id(1, sequence, Vector2.ZERO, Vector2.RIGHT, false, false, 0, true)
		await create_timer(0.1).timeout
	if game.latest_snapshot.get("blackout", true) or game.arena.door_locked:
		fail("generator interaction did not restore the door on the client")
		return
	if not profile_scope.is_empty():
		var identity_path := ProjectSettings.globalize_path("user://player_identity_%s.cfg" % profile_scope)
		if FileAccess.file_exists(identity_path):
			DirAccess.remove_absolute(identity_path)
	game.queue_free()
	await process_frame
	await process_frame
	print("PASS: blackout state and generator interaction over ENet")
	quit(0)
