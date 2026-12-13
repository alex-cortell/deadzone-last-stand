extends SceneTree

const NetworkGame = preload("res://scripts/network_game.gd")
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
	for id in range(10, 26):
		game.participants.append(id)
	game.start_round()
	await physics_frame
	await physics_frame
	var space: PhysicsDirectSpaceState2D = game.get_world_2d().direct_space_state
	var shape := CircleShape2D.new()
	shape.radius = 13.0
	var query := PhysicsShapeQueryParameters2D.new()
	query.shape = shape
	query.collision_mask = 1
	for spawn: Vector2 in NetworkGame.SPAWNS:
		query.transform = Transform2D(0.0, spawn)
		check(space.intersect_shape(query).is_empty(), "Spawn intersects district cover: %s" % spawn)
		check(spawn.length() < game.zone_radius, "Spawn starts outside the safe zone: %s" % spawn)
	for position: Vector2 in game.loot.values():
		query.transform = Transform2D(0.0, position)
		check(space.intersect_shape(query).is_empty(), "Loot intersects district cover: %s" % position)
	for actor: NetworkOperator in game.actors.values():
		actor.inventory["pistol"] = {"ammo": 12, "reserve": 48}
		actor.set_cosmetics({
			"outfit": "hazard_control_outfit", "helmet": "ghost_signal_helmet",
			"mask": "signal_filter_mask", "backpack": "relay_backpack",
			"gloves": "reinforced_gloves", "boots": "breach_boots",
			"weapon_skin": "cold_receiver_skin", "parachute": "ghost_signal_parachute",
			"contrail": "static_contrail", "gesture": "bastion_salute",
			"celebration": "last_signal_celebration", "banner": "bastion_banner",
			"emblem": "echo_emblem", "title": "relay_title"
		})
	game.eliminated.assign(range(10, 25))
	var chunks: Array[Dictionary] = game.snapshot_chunks(game.make_snapshot())
	check(chunks.size() > 9, "Cosmetic loadouts should split oversized player batches")
	for chunk in chunks:
		check(var_to_bytes(chunk).size() <= 1100, "Snapshot chunk exceeds the payload budget")
	game.match_results[10] = {
		"placement": 1, "winner": true, "killed_by": 0,
		"stats": {
			"kills": 3, "damage": 475.0, "shots": 18, "hits": 9,
			"survival": 145.0, "blackout_events": 1,
			"weapon_stats": {"rifle": {"shots": 14, "hits": 7, "kills": 2}}
		},
		"finalized": true, "rewards_pending": false,
		"xp_earned": 390, "scrap_earned": 55, "session_xp": 2450, "session_scrap": 310,
		"level": 5, "level_progress": 450, "next_level_xp": 500,
		"weapon": "rifle", "players_remaining": 1,
		"previous": {
			"matches_played": 12, "wins": 3, "eliminations": 24,
			"total_damage": 4800.0, "accuracy": 42, "average_survival": 91.0,
			"average_placement": 4.5
		},
		"new_achievements": [
			{"id": "first_win", "name": "First Win", "description": "Win a match"},
			{"id": "ten_eliminations", "name": "Ten Eliminations", "description": "Get ten eliminations"}
		],
		"cosmetics_unlocked": [], "level_up": true
	}
	var personalized_chunks: Array[Dictionary] = game.snapshot_chunks(game.make_snapshot())
	var result_chunk := {"result": game.make_player_result(10)}
	check(var_to_bytes(result_chunk).size() <= 1100, "Personalized result exceeds the payload budget")
	check(
		result_chunk.result.new_achievements[0].size() == 1
		and result_chunk.result.new_achievements[0].has("id"),
		"Result payload retained unused achievement fields"
	)
	check(result_chunk.result.previous.keys().size() == 2, "Result payload retained unused historical fields")
	personalized_chunks.append(result_chunk)
	check(
		personalized_chunks.size() == chunks.size() + 1,
		"Personalized results should use a separate bounded snapshot chunk"
	)
	for chunk in personalized_chunks:
		check(var_to_bytes(chunk).size() <= 1100, "Personalized snapshot chunk exceeds the payload budget")
	var personalized_snapshot := {}
	for index in range(personalized_chunks.size() - 1, -1, -1):
		var result: Dictionary = game.collect_snapshot_chunk(0, index, personalized_chunks.size(), personalized_chunks[index])
		if not result.is_empty():
			personalized_snapshot = result
	check(personalized_snapshot.get("result", {}).get("stats", {}).has("shots"), "Personalized result chunk should reassemble with the player snapshot")
	check(game.collect_snapshot_chunk(1, 0, chunks.size(), chunks[0]).is_empty(), "An incomplete snapshot must not be applied")
	check(game.collect_snapshot_chunk(1, 2, chunks.size(), chunks[2]).is_empty(), "A missing chunk must prevent assembly")
	var rebuilt := {}
	for index in range(chunks.size() - 1, -1, -1):
		var result: Dictionary = game.collect_snapshot_chunk(2, index, chunks.size(), chunks[index])
		if not result.is_empty():
			rebuilt = result
	check(rebuilt.get("players", {}).size() == 16, "Complete newer snapshot must assemble all players")
	check(game.collect_snapshot_chunk(1, 1, chunks.size(), chunks[1]).is_empty(), "Older chunks must not overwrite a newer snapshot")

	for path: Array in [
		[Vector2(-840, -340), Vector2(-840, -170)],
		[Vector2(-480, -340), Vector2(-480, -170)],
		[Vector2(540, -320), Vector2(540, -130)],
		[Vector2(-710, 300), Vector2(-710, 130)],
		[Vector2(510, 300), Vector2(510, 150)],
		[Vector2(610, 600), Vector2(610, 800)],
	]:
		var ray := PhysicsRayQueryParameters2D.create(path[0], path[1], 1)
		check(space.intersect_ray(ray).is_empty(), "District entrance is obstructed: %s" % [path])
		query.transform = Transform2D(0.0, path[0])
		query.motion = path[1] - path[0]
		check(space.cast_motion(query)[0] >= 0.99, "Operator cannot fit through entrance: %s" % [path])
	query.motion = Vector2.ZERO
	var wall := PhysicsRayQueryParameters2D.create(Vector2(-950, -340), Vector2(-950, -170), 1)
	check(not space.intersect_ray(wall).is_empty(), "Factory wall should block shots")
	game.queue_free()
	await process_frame
	if failures.is_empty():
		print("PASS: district spawns, loot, entrances and wall collision")
		quit(0)
	else:
		quit(1)
