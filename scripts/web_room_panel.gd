extends PanelContainer

signal start_requested
signal bots_requested

const FONT := preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")

var heading := Label.new()
var roster := ItemList.new()
var hint := Label.new()
var start := Button.new()
var bots := Button.new()
var displayed_roster := PackedStringArray()


func _ready() -> void:
	position = Vector2(24, 132)
	custom_minimum_size.x = 320
	var panel := StyleBoxFlat.new()
	panel.bg_color = Color("151d19")
	panel.border_color = Color("58665b")
	panel.set_border_width_all(1)
	for side in [SIDE_LEFT, SIDE_RIGHT, SIDE_TOP, SIDE_BOTTOM]:
		panel.set_content_margin(side, 14)
	add_theme_stylebox_override("panel", panel)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	add_child(layout)
	for control: Control in [heading, roster, hint, start, bots]:
		control.add_theme_font_override("font", FONT)
		control.add_theme_font_size_override("font_size", 22 if control == heading else 19)
		layout.add_child(control)
	roster.custom_minimum_size.y = 152
	roster.focus_mode = Control.FOCUS_NONE
	roster.mouse_default_cursor_shape = Control.CURSOR_ARROW
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_color_override("font_color", Color("d0c8b3"))

	start.text = "INICIAR PARTIDA"
	start.custom_minimum_size.y = 45
	start.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	var primary := StyleBoxFlat.new()
	primary.bg_color = Color("51402b")
	primary.border_color = Color("d7a977")
	primary.set_border_width_all(1)
	start.add_theme_stylebox_override("normal", primary)
	var hover := primary.duplicate() as StyleBoxFlat
	hover.bg_color = Color("6b5436")
	start.add_theme_stylebox_override("hover", hover)
	start.pressed.connect(func(): start_requested.emit())

	bots.custom_minimum_size.y = 36
	bots.pressed.connect(func(): bots_requested.emit())
	hide()


func update_room(players: PackedStringArray, capacity: int, is_host: bool, fill_bots: bool) -> void:
	heading.text = "JUGADORES CONECTADOS   %d/%d" % [players.size(), capacity]
	if players != displayed_roster:
		displayed_roster = players.duplicate()
		roster.clear()
		for player in players:
			roster.add_item(player.replace("(ANFITRION)", "(ANFITRIÓN)"), null, false)
	start.visible = is_host
	bots.visible = is_host
	bots.text = "DESACTIVAR BOTS" if fill_bots else "ACTIVAR BOTS"
	start.disabled = players.size() < (1 if fill_bots else 2)
	if not is_host:
		hint.text = "El anfitrión iniciará la partida."
	elif start.disabled:
		hint.text = "Espera a otro jugador o activa los bots."
	else:
		hint.text = "Inicia cuando estén todos."
