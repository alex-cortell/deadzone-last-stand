extends Node2D

const PlayerScript = preload("res://scripts/player.gd")
const BotScript = preload("res://scripts/bot.gd")
const PLAYER_DAMAGE := 34.0
const BOT_DAMAGE := 9.0
const SHOT_RANGE := 650.0
const HUD_FONT = preload("res://assets/fonts/BarlowCondensed-Regular.ttf")
const GUNSHOT_SOUND = preload("res://assets/audio/gunfire_sfx.wav")
const RELOAD_SOUND = preload("res://assets/audio/assaultriflereload1.wav")

var player: PlayerOperator
var bots: Array[TrainingBot] = []
var tracers: Array[Dictionary] = []
var status: Label
var instructions: Label
var finished := false
var result_text := ""
var hit_marker_time := 0.0


func _ready() -> void:
	build_arena()
	build_hud()
	spawn_operators()


func build_arena() -> void:
	var arena := TrainingArena.new()
	arena.show_behind_parent = true
	add_child(arena)


func spawn_operators() -> void:
	player = PlayerScript.new()
	player.position = Vector2(-680, 0)
	add_child(player)
	player.shot.connect(_on_player_shot)
	player.reload_started.connect(_on_reload_started)
	player.defeated.connect(_on_defeated)
	for spawn in [Vector2(350, -300), Vector2(540, 100), Vector2(170, 390)]:
		var bot: TrainingBot = BotScript.new()
		bot.position = spawn
		bot.target = player
		add_child(bot)
		bot.shot.connect(_on_bot_shot)
		bot.defeated.connect(_on_defeated)
		bots.append(bot)


func build_hud() -> void:
	var canvas := CanvasLayer.new()
	add_child(canvas)
	status = Label.new()
	status.position = Vector2(28, 24)
	status.add_theme_font_override("font", HUD_FONT)
	status.add_theme_font_size_override("font_size", 22)
	status.add_theme_color_override("font_color", Color("e1e2cf"))
	canvas.add_child(status)
	instructions = Label.new()
	instructions.position = Vector2(28, 650)
	instructions.add_theme_font_override("font", HUD_FONT)
	instructions.add_theme_font_size_override("font_size", 19)
	instructions.add_theme_color_override("font_color", Color("b4bda9"))
	instructions.text = "WASD mover   |   RATON disparar   |   SHIFT sprint   |   R recargar   |   ESC menu"
	canvas.add_child(instructions)


func _process(delta: float) -> void:
	hit_marker_time = maxf(hit_marker_time - delta, 0.0)
	for i in range(tracers.size() - 1, -1, -1):
		tracers[i].time -= delta
		if tracers[i].time <= 0.0:
			tracers.remove_at(i)
	var remaining := 0
	for bot in bots:
		if bot.alive:
			remaining += 1
	status.text = "DEADZONE  /  CAMPO DE ENTRENAMIENTO\nSALUD %03d   |   MUNICION %02d / %02d   |   RESISTENCIA %03d\nBOTS RESTANTES %d%s" % [
		int(player.health), player.ammo, player.reserve, int(player.stamina), remaining,
		"\n" + result_text + "  -  ENTER PARA REINICIAR" if finished else ("\nRECARGANDO" if player.reload_remaining > 0.0 else ("\nIMPACTO" if hit_marker_time > 0.0 else ""))
	]
	queue_redraw()


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if finished and event.keycode == KEY_ENTER:
			get_tree().reload_current_scene()
		elif event.keycode == KEY_ESCAPE:
			get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _on_player_shot(origin: Vector2, direction: Vector2) -> void:
	play_sound(GUNSHOT_SOUND, origin)
	resolve_shot(origin, direction, 1 | 2, PLAYER_DAMAGE, Color("f6d79a"))


func _on_bot_shot(origin: Vector2, direction: Vector2) -> void:
	if not finished:
		play_sound(GUNSHOT_SOUND, origin)
		resolve_shot(origin, direction, 1 | 4, BOT_DAMAGE, Color("e48d62"))


func _on_reload_started(origin: Vector2) -> void:
	play_sound(RELOAD_SOUND, origin)


func play_sound(stream: AudioStream, origin: Vector2) -> void:
	var sound := AudioStreamPlayer2D.new()
	sound.stream = stream
	sound.volume_db = -12.0
	sound.max_distance = 850.0
	add_child(sound)
	sound.global_position = origin
	sound.finished.connect(sound.queue_free)
	sound.play()


func resolve_shot(origin: Vector2, direction: Vector2, mask: int, damage: float, color: Color) -> void:
	var end := origin + direction.normalized() * SHOT_RANGE
	var query := PhysicsRayQueryParameters2D.create(origin, end, mask)
	var hit := get_world_2d().direct_space_state.intersect_ray(query)
	if not hit.is_empty():
		end = hit.position
		if hit.collider is Combatant:
			hit.collider.take_damage(damage)
			if hit.collider is TrainingBot:
				hit_marker_time = 0.2
	tracers.append({"from": origin, "to": end, "time": 0.12, "color": color, "hit": not hit.is_empty()})


func _on_defeated(combatant: Combatant) -> void:
	if combatant == player:
		finished = true
		result_text = "OPERADOR ELIMINADO"
		return
	for bot in bots:
		if bot.alive:
			return
	finished = true
	result_text = "CAMPO ASEGURADO"
	player.controls_enabled = false


func _draw() -> void:
	for tracer in tracers:
		var alpha: float = clampf(tracer.time / 0.12, 0.0, 1.0)
		var color: Color = tracer.color
		color.a = alpha
		draw_line(tracer.from, tracer.to, color, 2.0)
		var direction: Vector2 = (tracer.to - tracer.from).normalized()
		var side := direction.orthogonal()
		draw_line(tracer.from - side * 4.0, tracer.from + side * 4.0, color, 2.0)
		if tracer.hit:
			draw_line(tracer.to - direction * 7.0 - side * 4.0, tracer.to, color, 2.0)
			draw_line(tracer.to - direction * 7.0 + side * 4.0, tracer.to, color, 2.0)
