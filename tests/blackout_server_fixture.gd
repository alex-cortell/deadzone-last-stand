extends SceneTree


func _initialize() -> void:
	call_deferred("run_fixture")


func run_fixture() -> void:
	var game = load("res://scenes/network_game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	while game.phase not in ["deployment", "playing"]:
		await create_timer(0.05).timeout
	for actor: NetworkOperator in game.actors.values():
		actor.deployment_state = "landed"
		actor.altitude = 0.0
		actor.collision_layer = 2
	game.phase = "playing"
	for id in game.actors:
		if id > 0:
			game.actors[id].position = IronDistrict.GENERATOR
		else:
			game.actors[id].position = Vector2(700 + (-id * 25), 800)
	game.round_time = game.BLACKOUT_START
