extends SceneTree

var failures: Array[String] = []


class TacticalFixture extends Node2D:
	var actors := {}
	var inputs := {}
	var loot := {}
	var loot_data := {}
	var containers := {}
	var zone_radius := 1500.0
	var blackout_active := false
	var round_time := 32.0


func _initialize() -> void:
	call_deferred("run_test")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)


func run_test() -> void:
	var arena := IronDistrict.new()
	root.add_child(arena)
	var bot := NetworkOperator.new()
	var target := NetworkOperator.new()
	root.add_child(bot)
	root.add_child(target)
	bot.setup_body(2)
	target.setup_body(2)
	bot.position = Vector2(-950, -340)
	target.position = Vector2(-950, -170)
	await physics_frame
	await physics_frame
	var brain := DistrictBotBrain.new()
	check(not brain.can_see(arena, bot, target), "Bot vision must be blocked by a wall")
	bot.position = Vector2(-840, -340)
	target.position = Vector2(-840, -170)
	await physics_frame
	await physics_frame
	check(brain.can_see(arena, bot, target), "Bot should see a target through an open entrance")
	var physics := preload("res://scripts/royale_physics.gd")
	var deck := physics.ground_point(physics.LOADING_DECK_POSITION)
	var deck_cell := Vector2i(((deck - IronDistrict.BOUNDS.position) / brain.CELL_SIZE).floor())
	check(brain.grid.is_point_solid(deck_cell), "The path grid must account for the 3D loading deck")
	var route := {"target": Vector2.ZERO, "path": PackedVector2Array()}
	brain.set_destination(Vector2(-700, 430), Vector2(0, 0), route)
	check(not route.path.is_empty(), "Bot should find a route from the warehouse to the road")
	brain.set_door_locked(true)
	brain.set_destination(Vector2(-840, -340), Vector2(-840, -170), route)
	check(not route.path.is_empty(), "Bot should reroute around the locked blackout door")
	for point: Vector2 in route.path:
		check(not IronDistrict.BLACKOUT_DOOR.grow(18.0).has_point(point), "Bot path should avoid the locked door")
	brain.set_door_locked(false)
	var stalled_brain := {
		"path": PackedVector2Array(), "intent": "loot",
		"target": bot.position + Vector2(200.0, 0.0), "has_route_target": true,
		"last_position": bot.position, "blocked": 0.0
	}
	var stalled_input := {"move": Vector2.ZERO}
	check(not brain._follow_path(bot, stalled_brain, stalled_input), "A bot without a route must not walk directly through an obstacle")
	for index in 3:
		brain._update_blockage(bot, stalled_brain)
	check(stalled_brain.intent == "recover", "A bot with no route should transition to recovery instead of pushing forward")
	var game := TacticalFixture.new()
	root.add_child(game)
	brain.add_bot(-1)
	brain.add_bot(-3)
	var aggressive: Dictionary = brain.brains[-1]
	var explorer: Dictionary = brain.brains[-3]
	check(aggressive.profile.name != explorer.profile.name, "Roster must include distinct behavior profiles")
	game.actors[-1] = bot
	var bot_input := {
		"jump": true, "move": Vector2.ZERO, "shoot": false, "reload": false,
		"pickup": false, "pickup_latched": false, "auto_pickup": false,
		"slot": 0, "last_applied_slot": 0, "time": Time.get_ticks_msec()
	}
	game.inputs[-1] = bot_input
	aggressive.timer = 1.0
	brain.update_input(game, -1, 0.016)
	check(not bot_input.jump, "Deployment jump must be cleared when bot decisions take control")
	brain.update_input(game, -1, 0.016)
	check(not bot_input.jump, "A landed bot must not retain a repeated jump input")
	bot.position = Vector2(-820, 0)
	bot.facing = Vector2.RIGHT
	target.position = Vector2(-1100, 0)
	game.actors = {-1: bot, 2: target}
	brain.choose_action(game, bot, aggressive, -1)
	check(aggressive.enemy == 0, "A target outside the visual cone must remain unidentified")
	brain.hear(target.position, 2, 650.0, game.round_time)
	brain.choose_action(game, bot, aggressive, -1)
	check(aggressive.intent == "investigate" and aggressive.enemy == 0, "An audible shot must create an investigation without revealing the shooter")
	check(str(aggressive.reason).contains("sound"), "Sound investigation should retain an explainable decision reason")
	game.zone_radius = 350.0
	brain.choose_action(game, bot, aggressive, -1)
	check(aggressive.intent == "zone", "Zone survival must override investigation")
	check(str(aggressive.reason).contains("safe zone"), "The current action should explain its safe-zone priority")
	var debug_state := brain.debug_state(-1)
	check(debug_state.get("intent") == "zone" and debug_state.has("path"), "Developer diagnostics should expose bot intent and navigation")
	game.zone_radius = 1500.0
	game.actors.erase(2)
	game.blackout_active = true
	brain.choose_action(game, bot, explorer, -3)
	check(explorer.intent == "restore", "An explorer should seek the reachable BLACKOUT objective")
	game.blackout_active = false
	game.containers[0] = {"opened": false, "position": Vector2(-710, 0)}
	brain.choose_action(game, bot, explorer, -3)
	check(explorer.intent == "loot", "A resource-seeking bot should choose a visible chest")
	check(explorer.resource.id == 0 and explorer.resource.container, "The bot must identify the resource selected for interaction")
	brain.reject_resource(-3, game.round_time)
	check(not brain._seek_loot(game, bot, explorer, 1.0), "A failed resource should be skipped during its retry delay")
	game.containers[1] = {"opened": false, "position": Vector2(-720, 0)}
	check(brain._seek_loot(game, bot, explorer, 1.0) and explorer.resource.id == 1, "The bot should choose another reachable resource after a failure")
	brain.reject_resource(-3, game.round_time)
	check(not brain._seek_loot(game, bot, explorer, 1.0), "Two rejected resources must not cause alternating retries")
	game.round_time += brain.RESOURCE_RETRY_DELAY
	check(brain._seek_loot(game, bot, explorer, 1.0), "A previously blocked resource can be reconsidered after the delay")
	brain.complete_resource(-3)
	check(explorer.resource.is_empty() and explorer.path.is_empty() and is_zero_approx(explorer.timer),
		"A successful pickup must clear its target and schedule a new decision immediately")
	game.containers.clear()
	game.zone_radius = 1500.0
	var waypoint_history: Array[Vector2] = []
	for index in 4:
		var waypoint := brain._choose_exploration_target(game, bot, explorer)
		check(waypoint.length() < game.zone_radius - 80.0, "Exploration targets must remain inside the safe zone")
		if not waypoint_history.is_empty():
			check(waypoint != waypoint_history.back(), "Exploration must not immediately repeat a waypoint")
		if waypoint_history.size() > 1:
			check(waypoint != waypoint_history[waypoint_history.size() - 2], "Exploration must avoid the two most recent waypoints")
		waypoint_history.append(waypoint)
	game.zone_radius = 100.0
	explorer.waypoint_history.clear()
	check(
		brain._choose_exploration_target(game, bot, explorer) == Vector2.ZERO,
		"Exploration should fall back to the safe-zone center when all waypoints are outside"
	)
	bot.quick_slots[1] = "medkit"
	bot.consumables.medkit = 1
	bot.health = 35.0
	check(brain._choose_slot(bot, true) == 1, "An injured bot should select a stocked medkit")
	bot.health = 100.0
	bot.quick_slots[2] = "armor_plate"
	bot.consumables.armor_plate = 1
	check(brain._choose_slot(bot, false) == 2, "A bot without armor should select a stocked plate")
	bot.consumables.armor_plate = 3
	bot_input.last_applied_slot = 3
	aggressive.timer = 1.0
	brain.update_input(game, -1, 0.016)
	check(bot_input.slot == 0, "A repeated consumable use must release the quick-slot input")
	bot_input.last_applied_slot = 0
	brain.update_input(game, -1, 0.016)
	check(bot_input.slot == 3, "A bot should be able to apply another armor plate")
	bot.ammo = 0
	bot.reserve = 0
	bot.inventory["pistol"] = {"ammo": 8, "reserve": 0}
	bot.quick_slots[3] = "pistol"
	bot.health = 35.0
	check(brain._choose_slot(bot, true) == 3, "An empty weapon should be swapped before consuming supplies")
	bot.health = 100.0
	bot.ammo = 24
	bot.reserve = int(NetworkOperator.WEAPONS.rifle.reserve)
	bot.consumables.medkit = 5
	bot.consumables.armor_plate = 6
	game.zone_radius = 1500.0
	game.loot = {1: bot.position + Vector2(30, 0), 2: bot.position + Vector2(35, 0)}
	game.loot_data = {
		1: {"id": "rifle_ammo", "kind": "ammo", "category": "rifle"},
		2: {"id": "medkit", "kind": "consumable"}
	}
	check(not brain._seek_loot(game, bot, aggressive, 1.0), "Bots should not pursue ammunition or supplies already at capacity")
	game.loot.clear()
	game.loot_data.clear()
	game.actors[2] = target
	target.position = bot.position + Vector2(100, 0)
	aggressive.enemy = 2
	aggressive.intent = "retreat"
	aggressive.pause = 0.0
	aggressive.timer = 1.0
	brain.update_input(game, -1, 0.016)
	check(bot_input.shoot, "A retreating bot should return fire when it has a clear shot")
	var first_aim: Vector2 = bot_input.aim
	brain.update_input(game, -1, 0.016)
	check(Vector2(bot_input.aim).is_equal_approx(first_aim), "A stationary target must not cause per-tick aim jitter")
	bot.health = 100.0
	bot.facing = Vector2.RIGHT
	brain.choose_action(game, bot, aggressive, -1)
	var planned: Vector2 = aggressive.target
	check(aggressive.intent == "fight", "A healthy bot with ammunition should commit to the engagement")
	target.position += Vector2(30, 0)
	game.round_time += 0.4
	brain.choose_action(game, bot, aggressive, -1)
	check(Vector2(aggressive.target).is_equal_approx(planned), "A visible opponent moving slightly should not reverse the committed combat route")
	brain.difficulty = 0
	aggressive.enemy = 0
	brain.choose_action(game, bot, aggressive, -1)
	check(aggressive.enemy == 2 and float(aggressive.pause) >= 1.0, "Easy bots should give a player about one second before their first shot")
	aggressive.timer = 3.0
	brain.update_input(game, -1, 0.7)
	check(not bot_input.shoot, "Easy bots should hold their fire during the initial reaction window")
	brain.update_input(game, -1, 0.4)
	check(bot_input.shoot and float(aggressive.pause) >= 0.72, "Easy bots should fire a short burst and then pause")
	brain.update_input(game, -1, 0.5)
	check(not bot_input.shoot, "Easy bots should give players time to move between bursts")
	game.queue_free()
	bot.queue_free()
	target.queue_free()
	arena.queue_free()
	await process_frame
	if failures.is_empty():
		print("PASS: bot vision, audible investigation, routing, profiles, zone, loot and recovery")
		quit(0)
	else:
		quit(1)
