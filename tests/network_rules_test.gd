extends SceneTree

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("run_test")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)


func run_test() -> void:
	var game = load("res://scenes/network_game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.server_mode = true
	game._peer_connected(30)
	check(game.owner_id == 0, "Opening a transport connection must not assign the host")
	game.participants.assign([10, 30, 20])
	game.profile_id_by_peer[10] = "host"
	game.profile_id_by_peer[20] = "replacement"
	game.owner_id = 10
	check(game.can_start_round(), "An unauthenticated connection must not block two authenticated players")
	game._peer_disconnected(10)
	check(game.owner_id == 20, "Host succession must skip unauthenticated peers")
	check(not game.can_start_round(), "An unauthenticated connection must not count towards the minimum")
	game.participants.assign([10, 20])
	game.profile_id_by_peer[10] = "host"
	game.owner_id = 10
	game.phase = "countdown"
	game.countdown_remaining = 2.0
	game._peer_disconnected(20)
	check(game.phase == "lobby" and game.countdown_remaining == 0.0, "Countdown must cancel when too few players remain")
	game.profile_id_by_peer.clear()
	game.participants.append(20)
	game.start_round()
	for actor: NetworkOperator in game.actors.values():
		actor.deployment_state = "landed"
		actor.altitude = 0.0
		actor.collision_layer = 2
	game.phase = "playing"
	var initial_loot: int = game.loot.size()
	game.actors[10].position = game.loot[0]
	game.loot_rarity[0] = "legendary"
	game.actors[20].position = Vector2(-100, 0)
	game.pick_up_weapon(game.actors[20])
	check(not game.actors[20].inventory.has("pistol") and game.loot.size() == initial_loot, "Distant loot must not be collectible")
	game.pick_up_weapon(game.actors[10])
	check(game.actors[10].inventory.has("pistol") and game.loot.size() == initial_loot - 1, "Nearby loot should be consumed once")
	check(game.actors[10].inventory.pistol.rarity == "legendary", "Weapon rarity should be stored in its inventory item")
	game.actors[20].position = game.actors[10].position
	game.pick_up_weapon(game.actors[20])
	check(not game.actors[20].inventory.has("pistol"), "Consumed loot must not be duplicated")
	game.actors[10].position = game.loot[1]
	game.loot_rarity[1] = "experimental"
	game.loot_kind[1] = "ammo"
	game.pick_up_weapon(game.actors[10])
	check(game.actors[10].reserve == 80, "Experimental ammunition should grant its server-validated amount")
	check(not game.loot.has(1), "Collected ammunition should be removed from the shared loot state")
	game.actors[10].position = Vector2(300, 0)
	game.actors[20].position = Vector2.ZERO
	await physics_frame
	game.round_time = game.ROUND_DURATION
	game.simulate_round(0.5)
	check(is_equal_approx(game.zone_radius, 100.0), "Zone should shrink to its minimum radius")
	check(is_equal_approx(game.actors[10].health, 96.0), "Outside player should take zone damage")
	check(is_equal_approx(game.actors[20].health, 100.0), "Inside player should not take zone damage")
	game.simulate_round(12.0)
	check(game.phase == "finished" and game.winner_id == 20, "Zone elimination should end the match")
	check(game.eliminated == [10], "Zone elimination should enter the ranking")
	var snapshot: Dictionary = game.make_snapshot()
	check(not snapshot.players[10].alive and snapshot.players[20].alive, "Snapshot should reflect zone elimination")
	# Leaving a match with several bots alive resets it without finalizing rewards.
	game.participants.assign([20])
	game.owner_id = 20
	game.profile_id_by_peer[20] = "solo-bots"
	game.profile_peer_by_id["solo-bots"] = 20
	game.fill_bots = true
	game.start_round()
	game.phase = "playing"
	check(game.bot_ids.size() > 1, "The regression needs surviving bots when the last player leaves")
	game._peer_disconnected(20)
	check(game.phase == "lobby", "An empty room must return to the lobby")
	check(not game.profile_peer_by_id.has("solo-bots"), "Leaving a bot match must free the profile for a new connection")
	check(not game.profile_id_by_peer.has(20), "Reset must discard the disconnected peer's profile data")
	game.queue_free()
	await process_frame
	if failures.is_empty():
		print("PASS: shrinking zone and authoritative zone damage")
		quit(0)
	else:
		quit(1)
