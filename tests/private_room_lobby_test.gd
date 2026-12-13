extends SceneTree

var game
var watching := false


func _initialize() -> void:
	run.call_deferred()


func wait_for(predicate: Callable, seconds: float) -> bool:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < deadline:
		if predicate.call():
			return true
		await create_timer(0.05).timeout
	return false


func fail(message: String) -> void:
	push_error(message)
	quit(1)


func run() -> void:
	watching = "--watch-room" in OS.get_cmdline_user_args()
	game = load("res://scenes/network_game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	if not await wait_for(func(): return game.profile_authenticated, 10.0):
		fail("Room test could not authenticate.")
		return
	print("ROOM_TEST: authenticated")
	if not await wait_for(func():
		return game.room_roster.size() == 2 and game.status.text.contains(game.room_roster[0]) and game.status.text.contains(game.room_roster[1])
	, 12.0):
		fail("Both authenticated players did not appear in the lobby.")
		return
	if not watching:
		await create_timer(2.0).timeout
		game.multiplayer.multiplayer_peer.disconnect_peer(1)
		await create_timer(0.25).timeout
		print("PASS: invited client saw the roster and left the room")
		quit()
		return
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		if root.get_texture().get_image().save_png("res://docs/capturas/sala-privada.png") != OK:
			fail("Could not save room capture.")
			return
	if not await wait_for(func():
		return game.room_roster.size() == 1 and game.latest_snapshot.get("count") == 1
	, 12.0):
		fail("The lobby did not remove the disconnected guest.")
		return
	print("ROOM_TEST: guest left")
	if not await wait_for(func(): return not game.connected and not game.profile_authenticated, 40.0):
		fail("The client did not detect the server shutdown.")
		return
	if not game.room_roster.is_empty() or not game.connection_message.contains("Servidor desconectado"):
		fail("The client retained a stale roster or omitted the disconnect message.")
		return
	print("PASS: lobby removed the guest and recovered from server shutdown")
	quit()
