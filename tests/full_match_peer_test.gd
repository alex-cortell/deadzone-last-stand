extends SceneTree

const MATCHES_TO_PLAY := 2
const RALLY_POINT := Vector2.ZERO
const GENERATOR := Vector2(-850.0, -340.0)

var game
var expected_players := 0
var client_index := 0
var profile_scope := ""
var next_sequence := 0
var test_navigator: DistrictBotBrain
var profile_matches_before := 0
var input_commands := 0
var input_payload_bytes := 0
var last_network_sample_msec := 0
var rtt_samples: Array[float] = []
var packet_loss_samples: Array[float] = []
var saw_aboard := false
var saw_freefall := false
var saw_parachute := false
var saw_blackout := false
var opened_container_count := 0
var collected_item_count := 0
var weapon_pickup_count := 0
var shots_reported := 0
var minimum_zone_radius := 1500.0


func _initialize() -> void:
	call_deferred("run_test")


func fail(message: String) -> void:
	push_error("FULL_MATCH_FAIL[%d]: %s" % [client_index, message])
	quit(1)


func wait_until(predicate: Callable, seconds: float) -> bool:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < deadline:
		if predicate.call():
			return true
		await create_timer(0.05).timeout
	return predicate.call()


func own_data() -> Dictionary:
	return game.snapshots.get(game.multiplayer.get_unique_id(), {})


func peer_slot() -> int:
	var peer_ids: Array = game.snapshots.keys()
	peer_ids.sort()
	return maxi(0, peer_ids.find(game.multiplayer.get_unique_id()))


func combat_controller_id() -> int:
	var owner_data: Dictionary = game.snapshots.get(game.owner_id, {})
	if bool(owner_data.get("alive", false)):
		return int(game.owner_id)
	var alive_ids: Array[int] = []
	for peer_id in game.snapshots:
		if bool(game.snapshots[peer_id].get("alive", false)):
			alive_ids.append(int(peer_id))
	alive_ids.sort()
	return alive_ids[0] if not alive_ids.is_empty() else 0


func ring_position() -> Vector2:
	var slot := peer_slot()
	var angle := TAU * float(slot) / float(expected_players)
	return RALLY_POINT + Vector2.from_angle(angle) * 180.0


func send_input(
	movement: Vector2 = Vector2.ZERO,
	aim: Vector2 = Vector2.RIGHT,
	shooting: bool = false,
	reloading: bool = false,
	pickup: bool = false,
	auto_pickup: bool = false
) -> void:
	next_sequence += 1
	if aim.length_squared() < 0.25:
		aim = Vector2.RIGHT
	var payload := [
		next_sequence, movement, aim.normalized(), shooting, reloading, 0,
		pickup, false, false, auto_pickup
	]
	input_commands += 1
	input_payload_bytes += var_to_bytes(payload).size()
	game.submit_input.rpc_id(
		1, next_sequence, movement, aim.normalized(), shooting, reloading, 0,
		pickup, false, false, auto_pickup
	)
	_sample_network()
	_sample_world_state()


func _sample_network() -> void:
	var now := Time.get_ticks_msec()
	if now - last_network_sample_msec < 250:
		return
	last_network_sample_msec = now
	var enet := game.multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if enet == null:
		return
	var server_peer := enet.get_peer(1)
	if server_peer == null or server_peer.get_state() != ENetPacketPeer.STATE_CONNECTED:
		return
	rtt_samples.append(float(server_peer.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)))
	packet_loss_samples.append(float(server_peer.get_statistic(ENetPacketPeer.PEER_PACKET_LOSS)))


func _sample_world_state() -> void:
	if not game.latest_snapshot.is_empty():
		minimum_zone_radius = minf(minimum_zone_radius, float(game.latest_snapshot.get("zone", 1500.0)))
		saw_blackout = saw_blackout or bool(game.latest_snapshot.get("blackout", false))
	var own := own_data()
	if own.is_empty():
		return
	var deployment_state := str(own.get("deployment_state", ""))
	saw_aboard = saw_aboard or deployment_state == "aboard"
	saw_freefall = saw_freefall or deployment_state == "freefall"
	saw_parachute = saw_parachute or deployment_state == "parachute"


func drive_deployment(seconds: float) -> bool:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000.0)
	var jump_requested := false
	var parachute_requested := false
	while Time.get_ticks_msec() < deadline and game.phase == "deployment":
		var own := own_data()
		var state := str(own.get("deployment_state", ""))
		if state == "aboard" and not jump_requested:
			game.request_jump.rpc_id(1)
			jump_requested = true
		elif state == "freefall" and not parachute_requested:
			game.request_parachute.rpc_id(1)
			parachute_requested = true
		var movement := Vector2.ZERO
		if state in ["freefall", "parachute"]:
			var position: Vector2 = own.get("position", Vector2.ZERO)
			movement = (RALLY_POINT - position).limit_length(1.0)
		send_input(movement, Vector2.RIGHT)
		await create_timer(0.06).timeout
	_sample_world_state()
	return game.phase == "playing"


func nearest_unopened_container() -> Dictionary:
	var own := own_data()
	if own.is_empty():
		return {}
	var best: Dictionary = {}
	var best_distance := INF
	for container_id in game.container_visuals:
		var container: Dictionary = game.container_visuals[container_id]
		if bool(container.get("opened", false)):
			continue
		var distance: float = own.position.distance_to(container.position)
		if distance < best_distance:
			best_distance = distance
			best = {"id": int(container_id), "position": container.position, "distance": distance}
	return best


func loot_stage(seconds: float) -> void:
	var container := nearest_unopened_container()
	var saw_open := false
	var last_inventory := str(own_data().get("inventory_state", {}))
	var inventory_before: Dictionary = own_data().get("inventory_state", {})
	var weapons_before: Dictionary = inventory_before.get("weapons", {})
	var had_pistol := weapons_before.has("pistol")
	var pulse := false
	if not container.is_empty():
		await move_to(container.position, seconds, 48.0, true)
		var interaction_deadline := Time.get_ticks_msec() + 1500
		while Time.get_ticks_msec() < interaction_deadline and game.phase == "playing":
			var own := own_data()
			if own.is_empty():
				return
			var current: Dictionary = game.container_visuals.get(int(container.id), {})
			if bool(current.get("opened", false)):
				saw_open = true
				break
			pulse = not pulse
			send_input(Vector2.ZERO, Vector2.RIGHT, false, false, pulse, true)
			await create_timer(0.06).timeout
		if saw_open:
			opened_container_count += 1
	var nearest_item := nearest_world_item("weapon")
	if nearest_item.is_empty():
		nearest_item = nearest_world_item()
	if not nearest_item.is_empty():
		var before_items: int = game.loot.size()
		await move_to(nearest_item.position, maxf(seconds, 3.0), 18.0, true)
		var inventory_after: Dictionary = own_data().get("inventory_state", {})
		var weapons_after: Dictionary = inventory_after.get("weapons", {})
		if not had_pistol and weapons_after.has("pistol"):
			weapon_pickup_count += 1
		if game.loot.size() < before_items or str(inventory_after) != last_inventory:
			collected_item_count += 1


func nearest_world_item(kind: String = "") -> Dictionary:
	var own := own_data()
	var best: Dictionary = {}
	var best_distance := INF
	for item_id in game.loot:
		if not kind.is_empty() and str(game.loot_data.get(item_id, {}).get("kind", "")) != kind:
			continue
		var position: Vector2 = game.loot[item_id]
		var distance: float = own.position.distance_to(position)
		if distance < best_distance:
			best_distance = distance
			best = {"id": int(item_id), "position": position}
	return best


func move_to(target: Vector2, seconds: float, stop_distance: float, auto_pickup := false) -> bool:
	var deadline := Time.get_ticks_msec() + int(seconds * 1000.0)
	var own_start := own_data()
	var start_position: Vector2 = own_start.get("position", target)
	var start_cell := test_navigator.nearest_open_cell(start_position)
	var target_cell := test_navigator.nearest_open_cell(target)
	var path := test_navigator.grid.get_point_path(start_cell, target_cell)
	var path_index := 0
	while Time.get_ticks_msec() < deadline and game.phase == "playing":
		var own := own_data()
		if own.is_empty():
			return false
		var offset: Vector2 = target - own.position
		if offset.length() <= stop_distance:
			send_input(Vector2.ZERO, Vector2.RIGHT, false, false, false, auto_pickup)
			return true
		while path_index < path.size() and own.position.distance_to(path[path_index]) <= 24.0:
			path_index += 1
		var waypoint: Vector2 = path[path_index] if path_index < path.size() else target
		var direction: Vector2 = waypoint - own.position
		send_input(direction.normalized(), Vector2.RIGHT, false, false, false, auto_pickup)
		await create_timer(0.06).timeout
	return own_data().get("position", Vector2.ZERO).distance_to(target) <= stop_distance


func run_objectives() -> void:
	var own_id: int = game.multiplayer.get_unique_id()
	var host: bool = own_id == game.owner_id
	if host:
		await move_to(GENERATOR, 9.0, 34.0)
	else:
		await move_to(RALLY_POINT, 8.0, 70.0, true)
	var deadline := Time.get_ticks_msec() + 12000
	var blackout_seen_at := -1
	var interaction_pulse := false
	while Time.get_ticks_msec() < deadline and game.phase == "playing":
		var own := own_data()
		if own.is_empty():
			return
		var blackout := bool(game.latest_snapshot.get("blackout", false))
		var target := RALLY_POINT
		var pickup := false
		if host and blackout:
			if blackout_seen_at < 0:
				blackout_seen_at = Time.get_ticks_msec()
			target = GENERATOR
			if Time.get_ticks_msec() - blackout_seen_at >= 800 and own.position.distance_to(GENERATOR) <= 42.0:
				interaction_pulse = not interaction_pulse
				pickup = interaction_pulse
		elif host:
			target = GENERATOR
		var offset: Vector2 = target - own.position
		var movement := offset.normalized() if offset.length() > 34.0 else Vector2.ZERO
		send_input(movement, Vector2.RIGHT, false, false, pickup, true)
		if host and blackout_seen_at >= 0 and not blackout:
			break
		if not host and saw_blackout:
			break
		await create_timer(0.06).timeout


func await_rally(seconds: float) -> bool:
	return await move_to(ring_position(), seconds, 32.0)


func eliminate_remaining_players() -> bool:
	var controller_id := combat_controller_id()
	if game.multiplayer.get_unique_id() != controller_id:
		var deadline := Time.get_ticks_msec() + 300000
		while Time.get_ticks_msec() < deadline and game.phase == "playing":
			send_input()
			await create_timer(0.06).timeout
		var match_finished: bool = game.phase == "finished"
		if not match_finished:
			print("FULL_MATCH_WAIT_TIMEOUT[%d]: %s" % [client_index, JSON.stringify({
				"phase": game.phase,
				"snapshot_phase": game.latest_snapshot.get("phase", ""),
				"snapshot_frame": game.completed_snapshot_sequence,
				"owner": game.owner_id,
				"self": game.multiplayer.get_unique_id()
			})])
		return match_finished
	var player_ids: Array = game.snapshots.keys()
	player_ids.sort()
	for target_id in player_ids:
		if target_id == game.multiplayer.get_unique_id():
			continue
		var target_deadline := Time.get_ticks_msec() + 9000
		while Time.get_ticks_msec() < target_deadline and game.phase == "playing":
			var target: Dictionary = game.snapshots.get(target_id, {})
			if target.is_empty() or not bool(target.get("alive", false)):
				break
			var own := own_data()
			var offset: Vector2 = target.position - own.position
			var movement := offset.normalized() if offset.length() > 600.0 else Vector2.ZERO
			var ammo := int(own.get("ammo", 0))
			var reserve := int(own.get("reserve", 0))
			send_input(
				movement, offset.normalized(),
				ammo > 0, ammo <= 0 and reserve > 0
			)
			await create_timer(0.06).timeout
		if game.phase != "playing":
			break
		var remaining: Dictionary = game.snapshots.get(target_id, {})
		if not remaining.is_empty() and bool(remaining.get("alive", false)):
			return false
	return game.phase == "finished"


func match_results_ready(round_number: int) -> bool:
	return (
		game.phase == "finished"
		and bool(game.result_data.get("finalized", false))
		and not bool(game.result_data.get("rewards_pending", true))
		and int(game.profile_data.get("matches_played", 0)) >= profile_matches_before + round_number
	)


func verify_match(round_number: int) -> bool:
	if not await wait_until(Callable(self, "match_results_ready").bind(round_number), 30.0):
		return false
	var result: Dictionary = game.result_data
	if int(result.get("placement", 0)) < 1 or int(result.get("xp_earned", -1)) < 0 or int(result.get("scrap_earned", -1)) < 0:
		return false
	if game.eliminated.size() != expected_players - 1 or game.winner_id == 0:
		return false
	var is_winner: bool = game.winner_id == game.multiplayer.get_unique_id()
	if bool(result.get("winner", false)) != is_winner or (int(result.placement) == 1) != is_winner:
		return false
	shots_reported += int(result.get("stats", {}).get("shots", 0))
	if game.profile_data.get("history", []).size() < profile_matches_before + round_number:
		return false
	var test_match_id := str(game.latest_snapshot.get("test_match_id", ""))
	if test_match_id.is_empty():
		return false
	game.full_match_test_ack_result.rpc_id(1, test_match_id)
	return true


func run_one_match(round_number: int) -> bool:
	if game.multiplayer.get_unique_id() == game.owner_id:
		if not await wait_until(func(): return game.phase in ["lobby", "finished"], 15.0):
			return false
		await create_timer(0.6).timeout
		game.request_start.rpc_id(1)
	if not await wait_until(func(): return game.phase in ["deployment", "playing"], 15.0):
		return false
	if not await drive_deployment(30.0):
		return false
	if game.snapshots.size() != expected_players:
		return false
	if bool(own_data().get("alive", false)):
		await loot_stage(4.0)
		if game.phase != "playing":
			return await verify_match(round_number)
		await run_objectives()
		if game.phase != "playing":
			return await verify_match(round_number)
		if bool(own_data().get("alive", false)):
			await await_rally(14.0)
			if game.phase == "finished":
				return await verify_match(round_number)
			if game.multiplayer.get_unique_id() == combat_controller_id():
				await create_timer(1.0).timeout
	if not await eliminate_remaining_players():
		return false
	return await verify_match(round_number)


func lobby_ready() -> bool:
	return game.connected and game.profile_authenticated \
		and int(game.latest_snapshot.get("count", 0)) == expected_players \
		and game.room_roster.size() == expected_players


func all_match_results_acked() -> bool:
	return int(game.latest_snapshot.get("test_result_ack_count", 0)) >= expected_players


func network_metrics() -> Dictionary:
	var rtt_sum := 0.0
	var rtt_max := 0.0
	for sample in rtt_samples:
		rtt_sum += sample
		rtt_max = maxf(rtt_max, sample)
	var loss: float = packet_loss_samples.back() if not packet_loss_samples.is_empty() else -1.0
	var loss_percent := -1.0
	if loss >= 0.0:
		loss_percent = loss * 100.0 / float(ENetPacketPeer.PACKET_LOSS_SCALE)
	return {
		"rtt_avg_ms": rtt_sum / float(rtt_samples.size()) if not rtt_samples.is_empty() else -1.0,
		"rtt_max_ms": rtt_max,
		"enet_reliable_packet_loss_percent": loss_percent,
		"input_commands": input_commands,
		"input_payload_bytes_estimate": input_payload_bytes,
		"snapshot_frames_received": game.completed_snapshot_sequence,
		"opened_containers_observed": opened_container_count,
		"inventory_changes_observed": collected_item_count,
		"weapon_pickups": weapon_pickup_count,
		"shots_reported": shots_reported,
		"manual_jump_seen": saw_aboard and saw_freefall,
		"manual_parachute_seen": saw_parachute,
		"blackout_seen": saw_blackout,
		"minimum_zone_radius": minimum_zone_radius
	}


func run_test() -> void:
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--players="):
			expected_players = int(arg.trim_prefix("--players="))
		elif arg.begins_with("--client-index="):
			client_index = int(arg.trim_prefix("--client-index="))
		elif arg.begins_with("--profile-scope="):
			profile_scope = arg.trim_prefix("--profile-scope=")
	if expected_players < 2 or expected_players > 16 or client_index < 1 or profile_scope.is_empty():
		fail("invalid full-match test arguments")
		return
	game = load("res://scenes/network_game.tscn").instantiate()
	test_navigator = DistrictBotBrain.new()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	if not await wait_until(Callable(self, "lobby_ready"), 45.0):
		fail("authenticated lobby did not contain every real client")
		return
	profile_matches_before = int(game.profile_data.get("matches_played", 0))
	if game.multiplayer.get_unique_id() != game.owner_id:
		game.request_start.rpc_id(1)
		await create_timer(0.35).timeout
		if game.phase != "lobby":
			fail("a non-owner was able to start the match")
			return
	for round_number in range(1, MATCHES_TO_PLAY + 1):
		if not await run_one_match(round_number):
			fail("match %d did not complete and persist valid results (phase=%s)" % [round_number, game.phase])
			return
		if round_number < MATCHES_TO_PLAY:
			if game.multiplayer.get_unique_id() == game.owner_id:
				if not await wait_until(Callable(self, "all_match_results_acked"), 20.0):
					fail("not every client acknowledged its persisted match result")
					return
	var history: Array = game.profile_data.get("history", [])
	var match_ids: Array[String] = []
	for index in range(profile_matches_before, mini(history.size(), profile_matches_before + MATCHES_TO_PLAY)):
		match_ids.append(str(history[index].get("match_id", "")))
	if match_ids.size() < MATCHES_TO_PLAY or match_ids[0] == match_ids[1]:
		fail("rewards or match-history identifiers were duplicated")
		return
	_sample_network()
	print("FULL_MATCH_CLIENT_METRICS[%d]: %s" % [client_index, JSON.stringify(network_metrics())])
	game.multiplayer.multiplayer_peer.disconnect_peer(1)
	game.queue_free()
	await process_frame
	print("PASS: complete matches x%d for client %d/%d" % [MATCHES_TO_PLAY, client_index, expected_players])
	quit(0)
