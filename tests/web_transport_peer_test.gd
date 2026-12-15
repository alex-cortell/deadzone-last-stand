extends SceneTree


func _initialize() -> void:
	call_deferred("_run")


func _wait_for(predicate: Callable, seconds: float) -> bool:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < deadline:
		if predicate.call():
			return true
		await create_timer(0.05).timeout
	return false


func _run() -> void:
	var game: Node = load("res://scenes/network_game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	if not await _wait_for(func(): return game.profile_authenticated and game.room_roster.size() == 2, 20.0):
		push_error("No llegaron dos jugadores por WSS: " + game.connection_message)
		quit(1)
		return
	var initial_peer: int = game.multiplayer.get_unique_id()
	var username: String = game.profile_data.username
	if game.connection_index != 1 or not game.multiplayer.multiplayer_peer is WebSocketMultiplayerPeer:
		push_error("ENet no cambió a WSS")
		quit(1)
		return
	print("PASS: WSS fallback and two authenticated players")
	if not await _wait_for(func():
		return game.profile_authenticated and game.room_roster.size() == 2 and game.multiplayer.get_unique_id() != initial_peer
	, 30.0) or game.profile_data.username != username:
		push_error("No se recuperó la sala con el mismo perfil: " + game.connection_message)
		quit(1)
		return
	print("PASS: WSS reconnect preserved profile and roster")
	if not await _wait_for(func(): return game.owner_id != 0, 5.0):
		push_error("No llegó el estado autoritativo de la sala")
		quit(1)
		return
	if game.owner_id == game.multiplayer.get_unique_id():
		game.request_start.rpc_id(1)
	if not await _wait_for(func(): return game.phase == "deployment", 12.0):
		push_error("No llegó el despliegue por WSS")
		quit(1)
		return
	game.request_jump.rpc_id(1)
	if not await _wait_for(func():
		return game.phase == "playing" and game.snapshots.size() == 2
	, 20.0):
		push_error("No llegó el estado de ambos operadores por WSS")
		quit(1)
		return
	print("PASS: WSS authoritative deployment and player snapshots")
	await create_timer(1.0).timeout
	quit()
