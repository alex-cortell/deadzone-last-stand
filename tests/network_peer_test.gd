extends SceneTree

var game
var role := ""
var profile_scope := ""
var next_sequence := 0


func _initialize() -> void:
	call_deferred("run_test")


func fail(message: String) -> void:
	push_error("%s: %s" % [role, message])
	quit(1)


func wait_until(predicate: Callable, seconds: float) -> bool:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < deadline:
		if predicate.call():
			return true
		await create_timer(0.05).timeout
	return false


func send_input(movement: Vector2, shooting: bool, reloading: bool, slot: int, pickup: bool, jump := false, parachute := false) -> void:
	next_sequence += 1
	var aim := Vector2.RIGHT
	for id in game.snapshots:
		if id != game.multiplayer.get_unique_id() and game.snapshots[id].alive:
			aim = (game.snapshots[id].position - own_data().position).normalized()
			break
	game.submit_input.rpc_id(1, next_sequence, movement, aim, shooting, reloading, slot, pickup, jump, parachute)


func drive(seconds: float, movement: Vector2, shooting: bool, reloading: bool, slot := 0, pickup := false) -> void:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < deadline:
		send_input(movement, shooting, reloading, slot, pickup)
		await create_timer(0.06).timeout


func own_data() -> Dictionary:
	return game.snapshots.get(game.multiplayer.get_unique_id(), {})


func wait_for_landing(seconds: float) -> bool:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000)
	while Time.get_ticks_msec() < deadline:
		if game.phase == "playing":
			return true
		if game.phase == "deployment":
			game.request_jump.rpc_id(1)
		send_input(Vector2.ZERO, false, false, 0, false)
		await create_timer(0.06).timeout
	return game.phase == "playing"


func run_test() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--role="):
			role = arg.trim_prefix("--role=")
		elif arg.begins_with("--profile-scope="):
			profile_scope = arg.trim_prefix("--profile-scope=")
	if role != "attacker" and role != "target":
		fail("invalid test role")
		return
	game = load("res://scenes/network_game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	if not await wait_until(func():
		return game.connected and game.profile_authenticated and game.latest_snapshot.get("count", 0) == 2 and game.room_roster.size() == 2
	, 10.0):
		fail("two clients did not reach the lobby")
		return

	if role == "target":
		game.request_start.rpc_id(1)
		await create_timer(0.3).timeout
		if game.phase != "lobby":
			fail("non-owner started the round")
			return
	else:
		await create_timer(0.8).timeout
		game.request_start.rpc_id(1)
	if not await wait_for_landing(15.0) or own_data().is_empty():
		fail("deployment did not complete: phase=%s state=%s route=%0.2f" % [
			game.phase, own_data().get("deployment_state", "missing"), game.dropship_elapsed
		])
		return

	if role == "attacker":
		if game.owner_id != game.multiplayer.get_unique_id():
			fail("first client did not own the lobby")
			return
		await drive(0.07, Vector2.ZERO, true, false)
		if not await wait_until(func(): return own_data().get("ammo", 24) < 24, 2.0):
			fail("rifle shot did not consume ammunition")
			return
		var start_position: Vector2 = own_data().position
		var direction_to_center := Vector2(-signf(start_position.x), -signf(start_position.y)).normalized()
		if direction_to_center == Vector2.ZERO:
			direction_to_center = Vector2.RIGHT
		await drive(0.4, direction_to_center, false, false)
		if not await wait_until(func(): return not own_data().is_empty() and own_data().position.distance_to(start_position) > 20.0, 2.0):
			fail("server did not simulate movement")
			return
		await drive(0.3, Vector2(1000, 0), false, false)
		await create_timer(0.8).timeout
		var before: Vector2 = own_data().position
		await create_timer(0.3).timeout
		if before.distance_to(own_data().position) > 1.0:
			fail("invalid or stale movement was applied")
			return
		await drive(0.07, Vector2.ZERO, true, false)
		if not await wait_until(func(): return own_data().get("ammo", 24) < 24, 2.0):
			fail("server did not consume ammo")
			return
		await drive(1.7, Vector2.ZERO, false, true)
		if not await wait_until(func(): return own_data().get("ammo", 0) == 24 and own_data().get("reserve", 96) < 96, 2.0):
			fail("server did not reload")
			return
		await drive(1.0, Vector2.ZERO, true, false)
		if not await wait_until(func(): return game.phase == "finished", 3.0):
			fail("elimination did not end the round")
			return
		if game.winner_id != game.multiplayer.get_unique_id() or game.eliminated.size() != 1:
			fail("winner or elimination order incorrect")
			return
		var result: Dictionary = game.result_data
		if not result.get("finalized", false) or not result.get("winner", false):
			fail("server did not finalize the winner result")
			return
		var stats: Dictionary = result.get("stats", {})
		if int(stats.get("shots", 0)) < 1 or int(stats.get("hits", 0)) > int(stats.get("shots", 0)):
			fail("server-authoritative shot and hit statistics are invalid")
			return
		var expected_accuracy := int(round(float(stats.hits) * 100.0 / float(stats.shots)))
		if game.result_overlay.accuracy_value.text != "%d%%" % expected_accuracy:
			fail("result presentation does not match server shot accuracy")
			return
		if int(result.get("placement", 0)) != 1 or int(result.get("xp_earned", 0)) < 100:
			fail("winner placement or server-calculated XP missing")
			return
		if int(result.get("scrap_earned", 0)) < 10 or int(result.get("session_xp", 0)) < 100:
			fail("server-calculated currency or session progress missing")
			return
		if not game.result_overlay.visible or not game.result_overlay.rematch_button.visible:
			fail("winner result presentation or rematch action missing")
			return
		if not await wait_until(func(): return int(game.profile_data.get("scrap", 0)) >= 40, 4.0):
			fail("server did not update the authenticated wallet after the first match")
			return
		var scrap_before_purchase := int(game.profile_data.scrap)
		game._open_cosmetic_store("store")
		game.cosmetic_store_overlay._select_item("relay_title")
		if game.cosmetic_store_overlay.buy_button.disabled:
			fail("server-funded balance did not enable the cosmetic purchase")
			return
		game.cosmetic_store_overlay.buy_button.pressed.emit()
		if not await wait_until(func():
			return game.profile_data.get("cosmetics_owned", []).has("relay_title")
		, 3.0):
			fail("authoritative cosmetic purchase was not synchronized to the client")
			return
		if int(game.profile_data.scrap) != scrap_before_purchase - 20:
			fail("cosmetic purchase did not charge the catalog price exactly once")
			return
		game.request_cosmetic_purchase.rpc_id(1, "relay_title")
		if not await wait_until(func():
			return game.cosmetic_store_overlay.status_label.text.contains("Ya posees")
		, 3.0):
			fail("duplicate purchase did not return its idempotent server response")
			return
		if int(game.profile_data.scrap) != scrap_before_purchase - 20:
			fail("duplicate purchase charged SCRAP more than once")
			return
		game._open_cosmetic_store("locker")
		game.cosmetic_store_overlay._select_item("relay_title")
		game.cosmetic_store_overlay.equip_button.pressed.emit()
		if not await wait_until(func():
			return game.profile_data.get("cosmetics_equipped", {}).get("title", "") == "relay_title"
		, 3.0):
			fail("server-validated cosmetic equip did not reach the client profile")
			return
		await create_timer(1.0).timeout
		game.result_overlay.rematch_button.pressed.emit()
		if not await wait_for_landing(15.0):
			fail("rematch deployment did not complete")
			return
		if not await wait_until(func(): return game.phase == "finished", 6.0):
			fail("opponent disconnect did not end the round")
			return
		if game.winner_id != game.multiplayer.get_unique_id():
			fail("disconnect winner incorrect")
			return
		if game.result_overlay.operator_actor.shown_loadout.get("title", "") != "relay_title":
			fail("equipped cosmetic did not reach the result operator after reconnecting to a new round")
			return
	else:
		if not await wait_until(func(): return game.phase == "finished", 10.0):
			fail("target did not observe round completion")
			return
		if own_data().get("alive", true) or own_data().get("health", 100.0) != 0.0:
			fail("target did not observe authoritative elimination")
			return
		if game.winner_id == game.multiplayer.get_unique_id() or not game.eliminated.has(game.multiplayer.get_unique_id()):
			fail("target did not observe correct result")
			return
		var result: Dictionary = game.result_data
		if not result.get("finalized", false) or int(result.get("placement", 0)) < 2:
			fail("server did not finalize the defeated player's placement")
			return
		if int(result.get("xp_earned", 0)) < 100 or int(result.get("scrap_earned", 0)) < 10:
			fail("defeat result did not receive server-calculated session rewards")
			return
		if not game.result_overlay.visible or game.result_overlay.menu_button.text != "VOLVER AL MENU":
			fail("defeat result presentation or lobby action missing")
			return
		if not await wait_for_landing(15.0) or not own_data().get("alive", false):
			fail("target did not observe rematch reset")
			return
		await create_timer(0.8).timeout
	await create_timer(2.2).timeout
	if role == "attacker" and not profile_scope.is_empty():
		var identity_path := ProjectSettings.globalize_path("user://player_identity_%s.cfg" % profile_scope)
		if FileAccess.file_exists(identity_path):
			DirAccess.remove_absolute(identity_path)
	game.queue_free()
	await process_frame
	print("PASS: network %s" % role)
	quit(0)
