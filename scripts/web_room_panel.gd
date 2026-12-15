extends PanelContainer

signal start_requested
signal bots_requested
signal retry_requested
signal leave_requested

const FONT := preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")

var heading := Label.new()
var roster := ItemList.new()
var hint := Label.new()
var start := Button.new()
var bots := Button.new()
var invite := Button.new()
var invite_link := LineEdit.new()
var retry := Button.new()
var leave := Button.new()
var displayed_roster := PackedStringArray()
var lan_address := ""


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
	for control: Control in [heading, roster, hint, start, bots, invite, invite_link, retry, leave]:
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
	invite.text = "COPIAR IP LOCAL" if not lan_address.is_empty() else "COMPARTIR ENLACE"
	invite.custom_minimum_size.y = 36
	invite.pressed.connect(_share_invite)
	invite_link.editable = false
	invite_link.custom_minimum_size.y = 34
	invite_link.hide()
	retry.text = "REINTENTAR CONEXIÓN"
	retry.custom_minimum_size.y = 42
	retry.pressed.connect(func(): retry_requested.emit())
	leave.text = "VOLVER A THE BASTION"
	leave.custom_minimum_size.y = 36
	leave.pressed.connect(func(): leave_requested.emit())
	hide()


func update_room(players: PackedStringArray, capacity: int, is_host: bool, fill_bots: bool) -> void:
	roster.show()
	retry.hide()
	leave.show()
	invite.visible = OS.has_feature("web") or not lan_address.is_empty()
	if not lan_address.is_empty():
		invite_link.text = lan_address
		invite_link.visible = is_host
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


func update_connection(message: String, can_retry: bool) -> void:
	heading.text = "CONEXIÓN A LA SALA"
	hint.text = message
	roster.hide()
	start.hide()
	bots.hide()
	invite.hide()
	invite_link.hide()
	retry.visible = can_retry
	leave.show()


func _share_invite() -> void:
	var link := lan_address
	if link.is_empty() and OS.has_feature("web"):
		link = str(JavaScriptBridge.eval("window.location.origin + window.location.pathname"))
	if link.is_empty():
		return
	invite_link.text = link
	invite_link.show()
	invite_link.grab_focus()
	invite_link.select_all()
	DisplayServer.clipboard_set(link)
