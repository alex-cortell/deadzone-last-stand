extends SceneTree

var failures: Array[String] = []
var bot_shots := 0


func _initialize() -> void:
	call_deferred("run_tests")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)


func run_tests() -> void:
	var scene = load("res://scenes/training_ground.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	var player: PlayerOperator = scene.player
	var bot: TrainingBot = scene.bots[0]
	player.set_physics_process(false)
	for enemy in scene.bots:
		enemy.set_physics_process(false)
	player.position = Vector2(-200, 0)
	bot.position = Vector2(0, 0)
	player.facing = Vector2.RIGHT
	await physics_frame
	await physics_frame

	check(player.fire(), "A ready player should be able to fire")
	check(sound_count(scene) == 1, "A successful shot should start a positional sound")
	check(player.ammo == 23, "A shot should consume exactly one round")
	check(is_equal_approx(bot.health, 66.0), "An unobstructed shot should damage a bot")
	check(scene.hit_marker_time > 0.0, "A bot hit should show confirmation")
	check(not player.fire(), "Fire rate must prevent an immediate second shot")
	check(player.ammo == 23, "Blocked shots must not consume ammunition")
	check(sound_count(scene) == 1, "A blocked shot must not start another sound")

	player.ammo = 2
	player.reserve = 3
	player.start_reload()
	check(player.reload_remaining > 0.0, "Reload should start")
	check(sound_count(scene) == 2, "Starting a reload should start its sound")
	player.start_reload()
	check(sound_count(scene) == 2, "A repeated reload request must not start another sound")
	await create_timer(2.3).timeout
	check(sound_count(scene) == 0, "Finished sounds should release their nodes")
	check(not player.fire(), "Firing during reload must be blocked")
	player.controls_enabled = false
	player._physics_process(PlayerOperator.RELOAD_TIME + 0.01)
	check(player.ammo == 5 and player.reserve == 0, "Reload must transfer only available reserve ammunition")
	player.controls_enabled = true
	player.velocity = Vector2.ZERO
	player.stamina = player.MAX_STAMINA
	player.advance_movement(Vector2.RIGHT, false, 0.05)
	check(player.velocity.x > 0.0 and player.velocity.x < player.WALK_SPEED, "Movement should accelerate rather than jump to full speed")
	player.advance_movement(Vector2.ZERO, false, 1.0)
	check(player.velocity == Vector2.ZERO, "Releasing movement should stop the player")
	player.stamina = 0.0
	player.sprint_exhausted = true
	player.advance_movement(Vector2.RIGHT, true, 0.1)
	check(player.sprint_exhausted and player.velocity.length() <= player.WALK_SPEED, "Exhausted sprint should recover before restarting")
	player.advance_movement(Vector2.ZERO, false, 1.0)
	player.advance_movement(Vector2.RIGHT, true, 0.2)
	check(not player.sprint_exhausted and player.velocity.length() > player.WALK_SPEED, "Sprint should resume after recovery")

	player.position = Vector2(-550, -230)
	bot.position = Vector2(-200, -230)
	scene.hit_marker_time = 0.0
	await physics_frame
	await physics_frame
	scene.resolve_shot(player.position, Vector2.RIGHT, 1 | 2, 34.0, Color.WHITE)
	check(is_equal_approx(bot.health, 66.0), "Cover must block shots")
	check(scene.hit_marker_time == 0.0, "A wall impact must not confirm an enemy hit")
	check(not bot.has_line_of_sight(), "Cover must block bot vision")
	bot.shot.connect(count_bot_shot)
	bot.fire_cooldown = 0.0
	bot._physics_process(0.01)
	check(bot_shots == 0, "Bots must not fire through cover")
	player.position = Vector2(-200, 0)
	bot.position = Vector2(0, 0)
	await physics_frame
	await physics_frame
	check(bot.has_line_of_sight(), "A bot should see an exposed player")
	bot._physics_process(0.01)
	check(bot_shots == 1, "A bot should fire at a visible player in range")

	for enemy in scene.bots:
		enemy.take_damage(1000.0)
	check(scene.finished and scene.result_text == "CAMPO ASEGURADO", "Defeating every bot should end the match in victory")
	check(not player.fire(), "Shooting after victory must be disabled")
	scene.queue_free()
	await process_frame

	scene = load("res://scenes/training_ground.tscn").instantiate()
	root.add_child(scene)
	current_scene = scene
	player = scene.player
	player.take_damage(1000.0)
	check(scene.finished and scene.result_text == "OPERADOR ELIMINADO", "Player defeat should end the match")
	check(not player.fire(), "A defeated player must not fire")
	scene.queue_free()
	await process_frame
	await create_timer(0.2).timeout

	if failures.is_empty():
		print("PASS: training ground combat, reload, cover, vision and match outcomes")
		quit(0)
	else:
		print("FAIL: %d checks" % failures.size())
		quit(1)


func count_bot_shot(_origin: Vector2, _direction: Vector2) -> void:
	bot_shots += 1


func sound_count(scene: Node) -> int:
	var count := 0
	for child in scene.get_children():
		if child is AudioStreamPlayer2D:
			count += 1
	return count
