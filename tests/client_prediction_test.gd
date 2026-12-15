extends SceneTree


func _initialize() -> void:
	call_deferred("run_test")


func run_test() -> void:
	var game = load("res://scenes/network_game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.server_mode = false
	game.connected = true
	game.profile_authenticated = true
	game.phase = "playing"
	game.status = Label.new()
	game.add_child(game.status)
	game.last_snapshot_received = Time.get_ticks_msec()
	var local_id: int = game.multiplayer.get_unique_id()
	var actor := NetworkOperator.new()
	actor.position = Vector2.ZERO
	actor.alive = true
	actor.deployment_state = "landed"
	game.add_child(actor)
	game.actors[local_id] = actor
	game.snapshots[local_id] = {
		"position": Vector2.ZERO, "alive": true, "health": 100.0,
		"armor": 0, "weapon": "rifle", "deployment_state": "landed",
		"facing": Vector2.RIGHT, "bot": 0, "ammo": 24, "reserve": 96,
		"reloading": false, "inventory": {}
	}
	game.local_prediction_movement = Vector2.RIGHT
	game.local_prediction_velocity = Vector2.ZERO
	game.local_prediction_aim = Vector2.RIGHT
	game.local_prediction_active = true
	game._process(0.1)
	if actor.position.x <= 0.0:
		push_error("Local movement did not respond before the next authoritative snapshot.")
		quit(1)
		return
	if actor.position.x >= PlayerOperator.WALK_SPEED * 0.1:
		push_error("Local prediction skipped server acceleration.")
		quit(1)
		return
	game.receive_snapshot({
		"phase": "playing", "owner": 1, "count": 1, "winner": 0,
		"eliminated": [], "zone": 750.0,
		"players": {
			local_id: {
				"position": Vector2.ZERO, "alive": true, "health": 100.0,
				"armor": 0, "weapon": "rifle", "deployment_state": "landed",
				"facing": Vector2.RIGHT, "bot": 0, "ammo": 24, "reserve": 96,
				"reloading": false, "inventory": {}
			}
		},
		"loot": {}, "loot_meta": PackedInt32Array(),
		"containers_meta": PackedInt32Array(), "smoke_meta": PackedInt32Array(),
		"fill_bots": false, "blackout": false, "blackout_door": false,
		"countdown": 0.0, "dropship_from": Vector2.ZERO,
		"dropship_to": Vector2.ZERO, "dropship_position": Vector2.ZERO,
		"dropship_elapsed": 0.0
	})
	if actor.position.x >= 20.0:
		push_error("Authoritative snapshot did not correct the predicted position.")
		quit(1)
		return
	print("PASS: immediate local prediction with authoritative correction")
	game.queue_free()
	await process_frame
	quit()
