extends Control

const LOBBY := "res://scenes/main_menu.tscn"
const SERVER := "res://scenes/network_game.tscn"
const MINIMUM_SPLASH_MS := 650
const MINIMUM_LOADING_MS := 250

@onready var identity: Label = %Identity
@onready var status: Label = %Status
@onready var progress_bar: ProgressBar = %Progress

var started_at: int
var loading_started_at := -1


func _ready() -> void:
	if OS.has_feature("dedicated_server") or OS.get_cmdline_user_args().has("--server"):
		set_process(false)
		_start_server.call_deferred()
		return
	var settings := preload("res://scripts/performance_settings.gd")
	var display := settings.read()
	settings.apply_display(get_tree().root, display,
		display.has_section_key("display", "mode") or display.has_section_key("display", "resolution"))
	started_at = Time.get_ticks_msec()


func _process(_delta: float) -> void:
	var now := Time.get_ticks_msec()
	if now - started_at < MINIMUM_SPLASH_MS:
		return
	if loading_started_at < 0:
		loading_started_at = now
		identity.text = "THE BASTION"
		status.text = "CARGANDO BASE Y PERFIL LOCAL"
		progress_bar.show()
	if now - loading_started_at < MINIMUM_LOADING_MS:
		return
	set_process(false)
	var lobby := load(LOBBY) as PackedScene
	if lobby == null or get_tree().change_scene_to_packed(lobby) != OK:
		_show_failure()


func _start_server() -> void:
	if get_tree().change_scene_to_file(SERVER) != OK:
		push_error("No se pudo cargar la escena del servidor dedicado.")
		get_tree().quit(1)


func _show_failure() -> void:
	set_process(false)
	status.text = "NO SE PUDO CARGAR THE BASTION · ESC PARA SALIR"
	progress_bar.hide()
	push_error("No se pudo cargar la escena principal de THE BASTION.")


func _unhandled_key_input(event: InputEvent) -> void:
	if not is_processing() and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_tree().quit(1)
