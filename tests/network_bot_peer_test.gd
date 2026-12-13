extends SceneTree

var game
var manual_parachute_seen := false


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


func jump_until_landed(seconds: float) -> bool:
	var sequence := 0
	var parachute_requested := false
	var deadline := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < deadline:
		var own: Dictionary = game.snapshots.get(game.multiplayer.get_unique_id(), {})
		if own.get("deployment_state", "") == "parachute":
			manual_parachute_seen = true
		if game.phase == "playing":
			return true
		sequence += 1
		if game.phase == "deployment":
			game.request_jump.rpc_id(1)
			if own.get("deployment_state", "") == "freefall" and not parachute_requested:
				game.request_parachute.rpc_id(1)
				parachute_requested = true
		game.submit_input.rpc_id(1, sequence, Vector2.ZERO, Vector2.RIGHT, false, false, 0, false)
		await create_timer(0.06).timeout
	var own: Dictionary = game.snapshots.get(game.multiplayer.get_unique_id(), {})
	if own.get("deployment_state", "") == "parachute":
		manual_parachute_seen = true
	return game.phase == "playing"


func run_test() -> void:
	# Open transport first and deliberately never request a game profile.
	var waiting_peer := ENetMultiplayerPeer.new()
	if waiting_peer.create_client("127.0.0.1", 19090) != OK:
		fail("pending transport client did not start")
		return
	if not await wait_until(func():
		waiting_peer.poll()
		return waiting_peer.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED
	, 5.0):
		fail("pending transport client did not connect")
		return
	change_scene_to_file("res://scenes/main_menu.tscn")
	await process_frame
	await process_frame
	var button: Button
	for node in current_scene.find_children("*", "Button", true, false):
		if node.text == "BATTLE ROYALE 3D":
			button = node
	if button == null:
		fail("battle royale menu button missing")
		return
	button.pressed.emit()
	if not await wait_until(func():
		return current_scene != null and current_scene.scene_file_path == "res://scenes/network_game.tscn"
	, 10.0):
		fail("battle royale button did not open the network scene")
		return
	game = current_scene
	game.set_physics_process(false)
	if not await wait_until(func():
		waiting_peer.poll()
		return game.connected and game.profile_authenticated and game.latest_snapshot.get("count", 0) == 2
	, 10.0):
		fail("client did not reach lobby")
		return
	if game.owner_id != game.multiplayer.get_unique_id():
		fail("an unauthenticated connection took host authority")
		return
	game.request_toggle_bots.rpc_id(1)
	if not await wait_until(func(): return game.latest_snapshot.get("fill_bots", false), 3.0):
		fail("host could not enable bots")
		return
	game.request_start.rpc_id(1)
	if not await wait_until(func(): return game.phase == "countdown" and game.latest_snapshot.get("countdown", 0.0) > 0.0, 3.0):
		fail("client did not receive the countdown")
		return
	if int(game.latest_snapshot.get("count", 0)) != 1:
		fail("the pending connection was not removed when the countdown began")
		return
	waiting_peer.close()
	print("PASS: pending transport cannot host or enter the match")
	if not await jump_until_landed(15.0) or game.snapshots.size() != 8:
		fail("deployment did not complete with one human and seven bots")
		return
	if not manual_parachute_seen:
		fail("client could not deploy the parachute manually over ENet")
		return
	for item_id in game.loot:
		if not game.loot_rarity.has(item_id) or game.loot_kind.get(item_id, "") not in ["ammo", "sidearm"]:
			fail("loot rarity or category was not synchronized")
			return
	if game.container_visuals.size() != 11:
		fail("server did not synchronize every container type")
		return
	var own_inventory: Dictionary = game.snapshots.get(game.multiplayer.get_unique_id(), {}).get("inventory_state", {})
	if own_inventory.get("quick_slots", []).size() != 5 or own_inventory.get("backpack", []).size() != 8:
		fail("personalized inventory did not arrive as a server snapshot fragment")
		return
	game.request_inventory_action.rpc_id(1, "swap", 0, 1, 0)
	if not await wait_until(func():
		var inventory: Dictionary = game.snapshots.get(game.multiplayer.get_unique_id(), {}).get("inventory_state", {})
		var quick_slots: Array = inventory.get("quick_slots", [])
		return quick_slots.size() == 5 and quick_slots[0] == "" and quick_slots[1] == "rifle"
	, 3.0):
		fail("server did not apply and synchronize a quick-slot inventory action")
		return
	game.request_inventory_action.rpc_id(1, "swap", 0, 1, 0)
	var initial := {}
	for id in game.snapshots:
		if id < 0:
			if game.snapshots[id].bot != -id:
				fail("bot identity was not synchronized")
				return
			initial[id] = game.snapshots[id].position
	if initial.size() != 7:
		fail("incorrect bot count")
		return
	if not await wait_until(func():
		for id in initial:
			if game.snapshots.has(id) and initial[id].distance_to(game.snapshots[id].position) > 30.0:
				return true
		return false, 6.0):
		fail("no bot moved")
		return
	if not await wait_until(func(): return game.phase == "finished", 220.0):
		fail("bot round did not finish")
		return
	if game.winner_id == 0 or game.eliminated.size() != 7:
		fail("bot round result is incomplete")
		return
	var result: Dictionary = game.result_data
	var stats: Dictionary = result.get("stats", {})
	if not result.get("finalized", false) or int(result.get("placement", 0)) < 1:
		fail("server did not finalize the player's placement")
		return
	if int(result.get("players_remaining", 0)) != 1:
		fail("final result has an invalid remaining-player count")
		return
	for stat_name in ["kills", "damage", "shots", "hits", "survival", "blackout_events"]:
		if not stats.has(stat_name):
			fail("server result is missing %s statistics" % stat_name)
			return
	if int(result.get("xp_earned", 0)) < 100 or int(result.get("scrap_earned", 0)) < 10:
		fail("server did not calculate session rewards")
		return
	if not game.result_overlay.visible or not game.result_overlay.rematch_button.visible:
		fail("completed match did not show the result and host rematch action")
		return
	if not game.result_overlay.pending_value.text.contains("PENDIENTES"):
		fail("unimplemented progression systems were not labeled pending")
		return
	game.result_overlay.rematch_button.pressed.emit()
	if not await jump_until_landed(15.0) or game.snapshots.size() != 8:
		fail("bot rematch deployment did not complete")
		return
	print("PASS: one client, seven server bots, complete round and rematch")
	quit(0)
