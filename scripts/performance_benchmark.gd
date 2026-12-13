extends Node
## Offline reference scene with fixed spawns and camera. Never starts an ENet session.

const SETTINGS := preload("res://scripts/performance_settings.gd")
const SAMPLES := 180

var previous_fps: int
var previous_vsync: DisplayServer.VSyncMode
var display_overridden := false
var output: Label


func _ready() -> void:
	if DisplayServer.get_name() == "headless":
		get_tree().change_scene_to_file.call_deferred("res://scenes/main_menu.tscn")
		return
	previous_fps = Engine.max_fps
	previous_vsync = DisplayServer.window_get_vsync_mode()
	display_overridden = true
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_run.call_deferred()


func _exit_tree() -> void:
	_restore_display()


func _restore_display() -> void:
	if not display_overridden:
		return
	display_overridden = false
	Engine.max_fps = previous_fps
	DisplayServer.window_set_vsync_mode(previous_vsync)


func _run() -> void:
	var scene := load("res://scenes/network_game.tscn") as PackedScene
	var game := scene.instantiate() as Node2D
	game.set_meta("reference_mode", true)
	add_child(game)
	game.set_process(false)
	game.set_physics_process(false)
	for control in [game.status, game.profile_button, game.cosmetic_store_button, game.graphics_label, game.graphics_selector]:
		control.hide()
	var view: Node3D = game.modern_view
	var layer := CanvasLayer.new()
	layer.layer = 8
	add_child(layer)
	var panel := PanelContainer.new()
	panel.position = Vector2(26, 34)
	panel.custom_minimum_size = Vector2(480, 0)
	var background := StyleBoxFlat.new()
	background.bg_color = Color("101917e8")
	background.border_color = Color("506e63")
	background.set_border_width_all(1)
	background.content_margin_top = 18
	background.content_margin_bottom = 18
	background.content_margin_left = 22
	background.content_margin_right = 22
	panel.add_theme_stylebox_override("panel", background)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(panel)
	output = Label.new()
	output.add_theme_font_override("font", preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf"))
	output.add_theme_font_size_override("font_size", 22)
	panel.add_child(output)
	var title := "PRUEBA GRÁFICA · IRON DISTRICT\nFPS medios  /  1 % bajo\n\n"
	var report := ""
	output.text = "PREPARANDO ESCENA DE PRUEBA"
	for frame in 75:
		view.sync_from_game(game, 1.0 / 60.0)
		await RenderingServer.frame_post_draw

	for index in SETTINGS.QUALITY_LEVELS.size():
		var profile_name: String = SETTINGS.QUALITY_NAMES[index]
		output.text = title + report + "Midiendo %s…\n\nESC  VOLVER" % profile_name
		view.set_graphics_quality(SETTINGS.QUALITY_LEVELS[index])
		for frame in 25:
			await RenderingServer.frame_post_draw
		var samples := PackedFloat64Array()
		var start := Time.get_ticks_usec()
		var previous := start
		for frame in SAMPLES:
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			samples.append(float(now - previous))
			previous = now
		samples.sort()
		var total := float(previous - start)
		var tail := maxi(1, ceili(SAMPLES * 0.01))
		var tail_us := 0.0
		for frame in range(SAMPLES - tail, SAMPLES):
			tail_us += samples[frame]
		report += "%s   %.0f  /  %.0f\n" % [
			profile_name, 1000000.0 * SAMPLES / maxf(total, 1.0),
			1000000.0 * tail / maxf(tail_us, 1.0)
		]
	output.text = title + report + "\nCámara fija · %d fotogramas por perfil\nESC  VOLVER A THE BASTION" % SAMPLES
	_restore_display()
