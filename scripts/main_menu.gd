extends Control

const BATTLE_ROYALE := "res://scenes/network_game.tscn"
const PERFORMANCE_SETTINGS := preload("res://scripts/performance_settings.gd")
var launching_match := false

const FONT_REGULAR := preload("res://assets/fonts/BarlowCondensed-Regular.ttf")
const FONT_DISPLAY := preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
const STAGE_SCRIPT := preload("res://scripts/bastion_lobby_stage.gd")
const HUD_FRAME_SCRIPT := preload("res://scripts/bastion_hud_frame.gd")
const PLAYER_IDENTITY_SCRIPT := preload("res://scripts/player_identity.gd")
const COSMETIC_CATALOG_SCRIPT := preload("res://scripts/cosmetic_catalog.gd")
const BROWSER_AUDIO := preload("res://scripts/browser_audio.gd")

const PRIMARY_SECTIONS := [
	"JUGAR", "TAQUILLA", "TIENDA", "ARSENAL", "OPERACIONES", "MISIONES", "CLASIFICACIÓN", "PERFIL"
]
const SECONDARY_SECTIONS := ["AMIGOS", "CONFIGURACIÓN"]
const SECTIONS := PRIMARY_SECTIONS + SECONDARY_SECTIONS

var stage
var section_content: Control
var overlay_root: Control
var section_buttons: Dictionary = {}
var section_action_buttons: Array[Button] = []
var section_title: Label
var section_kicker: Label
var section_description: Label
var active_section := "JUGAR"
var selected_style := "field"
var selected_weapon := "rifle"
var helmet_enabled := true
var mask_enabled := true
var backpack_enabled := true
var motion_enabled := true
var audio_bus_indices: Dictionary = {}
var settings_config := ConfigFile.new()
var preview_status: Label
var credentials: Dictionary
var cached_profile: Dictionary
const ROOM_RELAY := preload("res://scripts/private_room_relay.gd")


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_load_local_preview()
	var scope := PLAYER_IDENTITY_SCRIPT.scope_from_args(OS.get_cmdline_user_args())
	if not scope.is_empty():
		credentials = PLAYER_IDENTITY_SCRIPT.load_credentials(scope)
		if credentials.get("registered", false):
			cached_profile = PLAYER_IDENTITY_SCRIPT.load_cosmetic_cache(scope, str(credentials.player_id))
	_create_audio_buses()
	if DisplayServer.get_name() != "headless":
		var audio := preload("res://scripts/match_audio.gd")
		if BROWSER_AUDIO.is_available():
			BROWSER_AUDIO.play("bastion_theme.wav", -10.0, true)
		else:
			var music := audio.make_player(self, "Music", -10.0)
			music.stream = audio.loop_stream(preload("res://assets/audio/bastion_theme.wav"))
			music.play()
	_build_3d_stage()
	_build_overlay()
	_select_section("JUGAR", false)


func _build_3d_stage() -> void:
	var local_web := PERFORMANCE_SETTINGS.browser_lan()
	var quality := PERFORMANCE_SETTINGS.quality(PERFORMANCE_SETTINGS.read(), local_web)
	var lightweight := quality == "extreme" or (OS.has_feature("web") and quality == "low")
	var render_on_demand := local_web and quality == "medium"
	var viewport_container := SubViewportContainer.new()
	viewport_container.name = "BASTION_3D_VIEW"
	viewport_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport_container.stretch = true
	viewport_container.stretch_shrink = 2 if lightweight else 1
	add_child(viewport_container)
	move_child(viewport_container, 0)
	var viewport := SubViewport.new()
	viewport.name = "BASTION_RENDER_TARGET"
	viewport.size = Vector2i(1280, 720)
	viewport.render_target_update_mode = (
		SubViewport.UPDATE_ONCE if lightweight
		else SubViewport.UPDATE_WHEN_VISIBLE if render_on_demand
		else SubViewport.UPDATE_ALWAYS
	)
	viewport.handle_input_locally = false
	viewport_container.add_child(viewport)
	stage = STAGE_SCRIPT.new()
	stage.name = "THE_BASTION"
	stage.lightweight_preview = lightweight
	stage.render_on_demand = render_on_demand
	viewport.add_child(stage)
	stage.set_cinematic_motion(motion_enabled)
	stage.set_loadout(selected_style, selected_weapon, helmet_enabled, mask_enabled, backpack_enabled)
	if cached_profile.get("available", false):
		stage.apply_cosmetic_loadout(cached_profile.cosmetics_equipped)
	elif cached_profile.has("error"):
		push_warning(str(cached_profile.error))
	var hud_frame = HUD_FRAME_SCRIPT.new()
	hud_frame.name = "HUD_FRAME"
	add_child(hud_frame)


func _build_overlay() -> void:
	var overlay := Control.new()
	overlay.name = "COMMAND_DECK_UI"
	overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(overlay)
	overlay_root = overlay

	var brand := _label("DEADZONE", Vector2(36, 16), 32, FONT_DISPLAY, Color("f0eee3"))
	brand.size = Vector2(160, 37)
	_label("LAST STAND", Vector2(38, 51), 13, FONT_REGULAR, Color("c2c7ba"))
	var nav_x := 202.0
	for section: String in PRIMARY_SECTIONS:
		var width := 160.0 if section == "OPERACIONES" else 104.0
		_add_navigation(section, Vector2(nav_x, 26), width)
		nav_x += width + 4.0
	for index in SECONDARY_SECTIONS.size():
		_add_navigation(SECONDARY_SECTIONS[index], Vector2(36 + index * 116, 638), 110)
	var quit_button := _action_button("SALIR", func(): get_tree().quit(), false, 84, 36)
	quit_button.position = Vector2(1156, 638)
	overlay.add_child(quit_button)

	var identity := str(credentials.get("username", "")).strip_edges()
	if identity.is_empty():
		identity = "OPERADOR" if credentials.get("registered", false) else "SIN PERFIL"
	var local_status := "PERFIL LOCAL"
	if not credentials.get("registered", false):
		local_status = "SE CREA AL CONECTAR"
	var identity_label := _label(identity, Vector2(38, 139), 29, FONT_DISPLAY, Color("f0eee3"))
	identity_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	identity_label.size.x = 178
	_label(local_status, Vector2(38, 176), 15, FONT_REGULAR, Color("c2c7ba"))
	if cached_profile.has("level") and cached_profile.has("xp") and cached_profile.has("scrap"):
		_label("NIVEL %02d    ·    %d XP" % [cached_profile.level, cached_profile.xp], Vector2(38, 211), 19, FONT_DISPLAY, Color("d7a977"))
		_label("%d SCRAP" % cached_profile.scrap, Vector2(38, 241), 23, FONT_DISPLAY, Color("f0eee3"))
		_label("Última sincronización local", Vector2(38, 273), 14, FONT_REGULAR, Color("aeb8aa"))
	_label("SESIÓN SIN CONEXIÓN", Vector2(38, 322), 15, FONT_DISPLAY, Color("c2c7ba"))

	section_kicker = _label("THE BASTION", Vector2(970, 130), 15, FONT_REGULAR, Color("d7a977"))
	section_title = _label("", Vector2(970, 154), 31, FONT_DISPLAY, Color("e9e7da"))
	section_title.size = Vector2(270, 42)
	section_description = _label("", Vector2(970, 208), 17, FONT_REGULAR, Color("c1c8bb"))
	section_description.size = Vector2(265, 70)
	section_description.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	preview_status = _label("", Vector2(970, 570), 14, FONT_REGULAR, Color("c8a772"))
	preview_status.size = Vector2(270, 52)
	preview_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	section_content = Control.new()
	section_content.position = Vector2(966, 280)
	section_content.size = Vector2(290, 280)
	section_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	overlay.add_child(section_content)


func _add_navigation(section: String, position: Vector2, width: float) -> void:
	var button := _nav_button(section, section)
	button.position = position
	button.size = Vector2(width, 38)
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.pressed.connect(_activate_navigation.bind(section))
	overlay_root.add_child(button)
	section_buttons[section] = button


func _label(text: String, position: Vector2, font_size: int, font: Font, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = position
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func _nav_button(text: String, section: String) -> Button:
	var button := Button.new()
	button.text = text
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_override("font", FONT_DISPLAY)
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", Color("d1d6ca"))
	button.add_theme_color_override("font_hover_color", Color("fff3db"))
	button.add_theme_color_override("font_pressed_color", Color("fff3db"))
	button.add_theme_color_override("font_focus_color", Color("fff3db"))
	button.add_theme_color_override("font_disabled_color", Color("777f77"))
	button.add_theme_constant_override("h_separation", 13)
	button.set_meta("section", section)
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.09, 0.12, 0.105, 0.82) if state == "hover" else Color(0.0, 0.0, 0.0, 0.0)
		style.border_width_left = 0
		style.content_margin_left = 12
		style.content_margin_right = 9
		style.content_margin_top = 8
		style.content_margin_bottom = 7
		button.add_theme_stylebox_override(state, style)
	return button


func _action_button(
	text: String, callback: Callable, primary: bool = false, width: float = 270.0, height: float = 45.0
) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = Vector2(width, height)
	button.size = Vector2(width, height)
	button.alignment = HORIZONTAL_ALIGNMENT_LEFT
	button.add_theme_font_override("font", FONT_DISPLAY)
	button.add_theme_font_size_override("font_size", 17 if height >= 40.0 else 15)
	button.add_theme_color_override("font_color", Color("e7e5d8"))
	button.add_theme_color_override("font_hover_color", Color("fff2d5"))
	button.add_theme_color_override("font_disabled_color", Color("858d84"))
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.15, 0.19, 0.16, 0.96) if primary else Color(0.075, 0.095, 0.085, 0.88)
		if state == "hover":
			style.bg_color = Color("3b4940")
		if state == "disabled":
			style.bg_color = Color(0.055, 0.067, 0.06, 0.68)
		style.border_color = Color("d7a977") if primary else Color(0.68, 0.72, 0.64, 0.36)
		style.border_width_left = 3 if primary else 1
		style.border_width_top = 1
		style.border_width_bottom = 1
		style.content_margin_left = 13
		style.content_margin_right = 8
		style.content_margin_top = 7
		style.content_margin_bottom = 7
		button.add_theme_stylebox_override(state, style)
	button.pressed.connect(callback)
	return button


func _activate_navigation(section: String) -> void:
	_select_section(section, section != "JUGAR")
	if section == "JUGAR":
		_play_battle_royale()


func _select_section(section: String, animate: bool = true) -> void:
	if not SECTIONS.has(section):
		return
	active_section = section
	for name: Variant in section_buttons:
		var button: Button = section_buttons[name]
		var selected: bool = str(name) == section
		button.add_theme_color_override("font_color", Color("f0d7b2") if selected else Color("d1d6ca"))
		var style := button.get_theme_stylebox("normal").duplicate() as StyleBoxFlat
		style.bg_color = Color(0.12, 0.15, 0.13, 0.92) if selected else Color(0.0, 0.0, 0.0, 0.0)
		style.border_width_bottom = 2 if selected else 0
		style.border_color = Color("d7a977")
		button.add_theme_stylebox_override("normal", style)
	section_title.text = section
	section_title.add_theme_font_size_override("font_size", 27 if section.length() < 15 else 23)
	if stage != null:
		if section == "JUGAR":
			_restore_equipped_preview()
		stage.set_section(section)
	_render_section(section, animate)
	queue_redraw()


func _render_section(section: String, animate: bool) -> void:
	for child in section_content.get_children():
		section_content.remove_child(child)
		child.queue_free()
	for button in section_action_buttons:
		if is_instance_valid(button) and button.get_parent() == overlay_root:
			overlay_root.remove_child(button)
			button.queue_free()
	section_action_buttons.clear()
	section_description.text = ""
	preview_status.text = ""
	match section:
		"JUGAR":
			_render_play()
		"TAQUILLA":
			_render_locker()
		"TIENDA":
			_render_store()
		"ARSENAL":
			_render_arsenal()
		"OPERACIONES":
			_render_operations()
		"MISIONES":
			_render_pending("MISIONES", "El tablón de contratos aún no está disponible.", "")
		"PERFIL":
			_render_profile()
		"CLASIFICACIÓN":
			_render_pending(
				"REGISTRO GLOBAL / NO DISPONIBLE",
				"Esta build local no conecta a un servicio de clasificación online.",
				"CLASIFICACIONES ONLINE PENDIENTES"
			)
		"AMIGOS":
			_render_pending(
				"RED DE CONTACTOS / INACTIVA",
				"No hay presencia social ni invitaciones entre dispositivos en la versión local.",
				"PLATAFORMA SOCIAL PENDIENTE"
			)
		"CONFIGURACIÓN":
			_render_settings()
	if animate:
		section_content.modulate.a = 0.0
		var tween := create_tween()
		tween.tween_property(section_content, "modulate:a", 1.0, 0.28)


func _is_pages_build() -> bool:
	return OS.has_feature("web") and bool(JavaScriptBridge.eval(
		"window.location.hostname.endsWith('.github.io')"
	))


func _render_play() -> void:
	section_description.text = "IRON DISTRICT / TERCERA PERSONA"
	preview_status.text = "Sala multijugador desde el navegador." if OS.has_feature("web") else "Partida individual local con bots."
	if _is_pages_build():
		section_description.text = "IRON DISTRICT / VISTA TÁCTICA"
		preview_status.text = "Partida individual contra bots. Juega con teclado y ratón."
	_add_content_button("BATTLE ROYALE 3D", _play_battle_royale, true, 52)
	if not OS.has_feature("web"):
		_add_content_button("CREAR SALA LAN", _show_lan_dialog.bind(true), false, 44)
		_add_content_button("UNIRSE POR IP LOCAL", _show_lan_dialog.bind(false), false, 44)


func _render_locker() -> void:
	section_description.text = "TAQUILLA DE CAMPO  /  EQUIPO VINCULADO AL PERFIL"
	preview_status.text = "EL SERVIDOR CONFIRMA PROPIEDAD, FAVORITOS, CONJUNTOS Y EQUIPAMIENTO."
	_add_content_label("ARMARIO PERSONAL", Color("d7a977"), 14, 0)
	_add_content_label("Atuendo, casco, mascara, mochila,", Color("c1c8bb"), 16, 29)
	_add_content_label("guantes, botas, arma y despliegue.", Color("c1c8bb"), 16, 53)
	_add_content_label("Las compras y cambios se guardan en", Color("aeb8aa"), 14, 92)
	_add_content_label("el perfil persistente del servidor local.", Color("aeb8aa"), 14, 113)
	_add_content_button(
		"ABRIR TAQUILLA SINCRONIZADA",
		Callable(self, "_open_cosmetic_session").bind("locker"), true, 48
	)
	_add_content_label("GESTOS, BANNERS Y CONJUNTOS", Color("d7a977"), 14, 187)
	_add_content_label("Favoritos y hasta cinco conjuntos", Color("c1c8bb"), 15, 215)
	_add_content_label("guardados se administran en sala.", Color("c1c8bb"), 15, 239)


func _render_store() -> void:
	section_description.text = "CATALOGO BASTION  /  SOLO SCRAP GANADO JUGANDO"
	preview_status.text = "SIN DINERO REAL NI CAJAS. EL SERVIDOR VERIFICA PRECIOS, SALDO Y PROPIEDAD."
	_add_content_label("GHOST SIGNAL", Color("f0eee3"), 26, 0)
	for cosmetic_id in ["ghost_signal_outfit", "iron_recon_outfit", "hazard_control_outfit"]:
		var item: Dictionary = COSMETIC_CATALOG_SCRIPT.find_item(cosmetic_id)
		_add_content_button(
			"VISTA  /  %s" % str(item.get("name", cosmetic_id)),
			Callable(self, "_preview_cosmetic").bind(cosmetic_id), false, 34
		)
	_add_content_button(
		"ABRIR TIENDA SCRAP / SERVIDOR",
		Callable(self, "_open_cosmetic_session").bind("store"), true, 42
	)


func _preview_cosmetic(cosmetic_id: String) -> void:
	var item: Dictionary = COSMETIC_CATALOG_SCRIPT.find_item(cosmetic_id)
	if item.is_empty():
		push_error("No se pudo encontrar el articulo de previsualizacion: %s" % cosmetic_id)
		return
	stage.preview_cosmetic(item)
	preview_status.text = "VISTA DE ESTUDIO  /  SIN PROPIEDAD NI CAMBIOS DE PERFIL"


func _open_cosmetic_session(tab: String) -> void:
	get_tree().set_meta("cosmetic_store_tab", tab)
	var error := get_tree().change_scene_to_file("res://scenes/network_game.tscn")
	if error != OK:
		get_tree().remove_meta("cosmetic_store_tab")
		push_error("No se pudo abrir la sala de tienda: %s" % error_string(error))


func _render_arsenal() -> void:
	section_description.text = "PUESTO DE ARMAS  /  INSPECCIÓN 3D"
	preview_status.text = "ARRASTRA PARA GIRAR EL MODELO. RUEDA PARA ACERCAR."
	_add_content_button("RIFLE DE ASALTO  /  5.56", Callable(self, "_set_weapon").bind("rifle"), selected_weapon == "rifle", 43)
	_add_content_button("PISTOLA  /  9 MM", Callable(self, "_set_weapon").bind("pistol"), selected_weapon == "pistol", 43)


func _input(event: InputEvent) -> void:
	if active_section != "ARSENAL" or stage == null:
		return
	var bounds := get_viewport_rect()
	var point := get_viewport().get_mouse_position()
	if not Rect2(bounds.size * Vector2(0.23, 0.18), bounds.size * Vector2(0.49, 0.65)).has_point(point):
		return
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		stage.rotate_operator(wrapf(stage.preview_rotation + event.relative.x * 0.015, -PI, PI))
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		var step := -0.25 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.25
		stage.adjust_preview_zoom(clampf(stage.preview_zoom + step, -1.6, 1.4))
		get_viewport().set_input_as_handled()


func _render_operations() -> void:
	section_description.text = "TABLERO TÁCTICO  /  ÚLTIMA SEÑAL"
	preview_status.text = "UNA SOLA SALA DE PRUEBA LOCAL. SIN SERVICIO DE EMPAREJAMIENTO."
	_add_content_label("OPERACIÓN DISPONIBLE", Color("d7a977"), 14, 0)
	_add_content_label("IRON DISTRICT", Color("f0eee3"), 29, 22)
	_add_content_label("DESPLIEGUE  /  DROPSHIP-09", Color("c1c8bb"), 15, 61)
	_add_content_label("PROTOCOLO  /  BLACKOUT", Color("c1c8bb"), 15, 85)
	_add_content_label("MISIONES Y CONTRATOS  /  PENDIENTES", Color("c28f69"), 13, 224)


func _render_profile() -> void:
	section_description.text = "ARCHIVO DE CAMPO  /  IDENTIDAD LOCAL"
	if credentials.get("registered", false):
		_add_content_label("OPERADOR REGISTRADO", Color("d7a977"), 14, 0)
		_add_content_label(str(credentials.get("username", "OPERADOR")), Color("f0eee3"), 26, 22)
		_add_content_label("ID  /  %s" % str(credentials.get("player_id", "")).substr(0, 12).to_upper(), Color("aeb8aa"), 13, 62)
		_add_content_label("NIVEL, HISTORIAL Y ESTADÍSTICAS", Color("c1c8bb"), 14, 105)
		_add_content_label("SE SINCRONIZAN EN LA SALA DE PARTIDA.", Color("c1c8bb"), 14, 127)
	else:
		_add_content_label("SIN IDENTIDAD REGISTRADA", Color("d7a977"), 17, 0)
		_add_content_label("El perfil se crea en el servidor al entrar en la sala local.", Color("c1c8bb"), 15, 32)
	preview_status.text = "PERFIL LOCAL DE PRUEBA  /  NO ES UNA CUENTA ONLINE"
	_add_content_button("SINCRONIZAR PERFIL EN SALA", Callable(self, "open_scene").bind("res://scenes/network_game.tscn"), true, 48)


func _render_settings() -> void:
	section_description.text = "PREFERENCIAS DE ESTA INSTALACIÓN"
	_add_slider_setting("VOLUMEN GENERAL", "Master", Vector2(0, 0))
	_add_slider_setting("MÚSICA", "Music", Vector2(0, 45))
	_add_slider_setting("EFECTOS", "SFX", Vector2(0, 90))
	_add_content_label("SENSIBILIDAD DE CÁMARA", Color("c1c8bb"), 13, 135, 160)
	var sensitivity := HSlider.new()
	sensitivity.position = Vector2(159, 137)
	sensitivity.size = Vector2(110, 25)
	sensitivity.min_value = 0.5
	sensitivity.max_value = 2.0
	sensitivity.step = 0.05
	sensitivity.set_value_no_signal(float(settings_config.get_value("camera", "mouse_scale", 1.0)))
	sensitivity.value_changed.connect(func(value: float):
		settings_config.set_value("camera", "mouse_scale", value)
		_save_preview()
	)
	section_content.add_child(sensitivity)
	_add_content_button(
		"MOVIMIENTO DE CÁMARA  /  %s" % _on_off(motion_enabled),
		_toggle_motion, motion_enabled, 39
	)

	_add_content_button("GRÁFICOS Y RENDIMIENTO", _open_performance_panel, true, 42)


func _open_performance_panel() -> void:
	var panel := get_node_or_null("PerformancePanel") as Window
	if panel == null:
		panel = preload("res://scripts/performance_panel.gd").new()
		panel.name = "PerformancePanel"
		add_child(panel)
	panel.popup_centered(Vector2i(700, 635))


func _render_pending(title: String, description: String, status_text: String) -> void:
	section_description.text = description
	preview_status.text = status_text
	_add_content_label(title, Color("d7a977"), 16, 0)


func _add_content_label(
	text: String, color: Color, font_size: int, y: float, width: float = 280.0
) -> Label:
	var label := Label.new()
	label.text = text
	label.position = Vector2(0.0, y)
	label.size = Vector2(width, 31.0)
	label.add_theme_font_override("font", FONT_DISPLAY if font_size >= 19 else FONT_REGULAR)
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	section_content.add_child(label)
	return label


func _add_content_button(
	text: String, callback: Callable, primary: bool, height: float, width: float = 270.0
) -> Button:
	var button := _action_button(text, callback, primary, width, height)
	var y := 0.0
	for child in section_content.get_children():
		if child is Control:
			y = maxf(y, child.position.y + child.size.y)
	for existing in section_action_buttons:
		y = maxf(y, existing.position.y - section_content.position.y + existing.size.y)
	button.position = section_content.position + Vector2(0.0, y + 5.0)
	overlay_root.add_child(button)
	section_action_buttons.append(button)
	return button


func _set_style(style: String) -> void:
	selected_style = style
	_apply_loadout()
	settings_config.set_value("preview", "style", selected_style)
	_save_preview()
	_select_section("TAQUILLA", false)
	if style != "field":
		preview_status.text = "VISTA PREVIA LOCAL. ESTE ATUENDO NO ESTÁ DESBLOQUEADO NI GUARDADO EN EL PERFIL."
	else:
		preview_status.text = "ATUENDO INICIAL  /  VISTA DE EQUIPO STANDARD."


func _set_weapon(weapon_name: String) -> void:
	selected_weapon = weapon_name
	_apply_loadout()
	settings_config.set_value("preview", "weapon", selected_weapon)
	_save_preview()
	_select_section("ARSENAL", false)


func _toggle_equipment(piece: String) -> void:
	match piece:
		"helmet":
			helmet_enabled = not helmet_enabled
		"mask":
			mask_enabled = not mask_enabled
		"backpack":
			backpack_enabled = not backpack_enabled
	_apply_loadout()
	settings_config.set_value("preview", "helmet", helmet_enabled)
	settings_config.set_value("preview", "mask", mask_enabled)
	settings_config.set_value("preview", "backpack", backpack_enabled)
	_save_preview()
	_select_section("TAQUILLA", false)


func _apply_loadout() -> void:
	if stage != null:
		stage.set_loadout(selected_style, selected_weapon, helmet_enabled, mask_enabled, backpack_enabled)


func _on_off(value: bool) -> String:
	return "ACTIVO" if value else "OCULTO"


func _toggle_motion() -> void:
	motion_enabled = not motion_enabled
	if stage != null:
		stage.set_cinematic_motion(motion_enabled)
	settings_config.set_value("motion", "cinematic_camera", motion_enabled)
	_save_preview()
	_select_section("CONFIGURACIÓN", false)


func _create_audio_buses() -> void:
	for bus_name in ["Music", "SFX"]:
		var index := AudioServer.get_bus_index(bus_name)
		if index == -1:
			AudioServer.add_bus()
			index = AudioServer.bus_count - 1
			AudioServer.set_bus_name(index, bus_name)
			AudioServer.set_bus_send(index, "Master")
		audio_bus_indices[bus_name] = index
		var stored := float(settings_config.get_value("audio", bus_name.to_lower(), 0.72))
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(stored, 0.001)))
		AudioServer.set_bus_mute(index, stored <= 0.001)
	var master_value := float(settings_config.get_value("audio", "master", 0.82))
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(master_value, 0.001)))
	AudioServer.set_bus_mute(0, master_value <= 0.001)


func _add_slider_setting(label_text: String, bus_name: String, position: Vector2) -> void:
	var label := _add_content_label(label_text, Color("c1c8bb"), 13, position.y, 160)
	label.position.x = position.x
	var slider := HSlider.new()
	slider.position = Vector2(position.x + 159.0, position.y + 2.0)
	slider.size = Vector2(110.0, 25.0)
	slider.min_value = 0.0
	slider.max_value = 1.0
	slider.step = 0.01
	var bus_index := int(audio_bus_indices.get(bus_name, 0))
	var key := "master" if bus_name == "Master" else bus_name.to_lower()
	slider.value = float(settings_config.get_value("audio", key, 0.82 if bus_name == "Master" else 0.72))
	slider.value_changed.connect(_set_audio_level.bind(bus_name, bus_index, key))
	section_content.add_child(slider)


func _set_audio_level(value: float, bus_name: String, bus_index: int, key: String) -> void:
	AudioServer.set_bus_volume_db(bus_index, linear_to_db(maxf(value, 0.001)))
	AudioServer.set_bus_mute(bus_index, value <= 0.001)
	settings_config.set_value("audio", key, value)
	var save_error := settings_config.save("user://bastion_preview.cfg")
	if save_error != OK:
		push_error("No se pudieron guardar los ajustes de audio: %s" % error_string(save_error))


func _load_local_preview() -> void:
	var load_error := settings_config.load("user://bastion_preview.cfg")
	if load_error != OK and load_error != ERR_FILE_NOT_FOUND:
		push_warning("No se pudo leer la vista previa local: %s" % error_string(load_error))
	selected_style = str(settings_config.get_value("preview", "style", "field"))
	if selected_style not in ["field", "recon_preview", "hazard_preview"]:
		selected_style = "field"
	selected_weapon = str(settings_config.get_value("preview", "weapon", "rifle"))
	if selected_weapon not in ["rifle", "pistol"]:
		selected_weapon = "rifle"
	helmet_enabled = bool(settings_config.get_value("preview", "helmet", true))
	mask_enabled = bool(settings_config.get_value("preview", "mask", true))
	backpack_enabled = bool(settings_config.get_value("preview", "backpack", true))
	motion_enabled = bool(settings_config.get_value("motion", "cinematic_camera", true))


func _save_preview() -> void:
	var save_error := settings_config.save("user://bastion_preview.cfg")
	if save_error != OK:
		push_error("No se pudo guardar la vista previa del equipo: %s" % error_string(save_error))


func _show_lan_dialog(host: bool) -> void:
	if launching_match:
		return
	var dialog := ConfirmationDialog.new()
	dialog.title = "Crear sala LAN" if host else "Unirse a una sala LAN"
	dialog.ok_button_text = "Crear sala" if host else "Conectar"
	var layout := VBoxContainer.new()
	var instructions := Label.new()
	instructions.text = "Elige la IP que compartirás con tus amigos." if host else "Escribe la IP local del anfitrión."
	layout.add_child(instructions)
	var addresses := OptionButton.new()
	var entry := LineEdit.new()
	if host:
		for address in IP.get_local_addresses():
			if ROOM_RELAY.is_lan_ipv4(address):
				addresses.add_item(address)
		layout.add_child(addresses)
		if addresses.item_count == 0:
			instructions.text = "No se encontró una dirección IPv4 de red local."
			dialog.get_ok_button().disabled = true
	else:
		entry.placeholder_text = "192.168.1.20"
		entry.max_length = 15
		layout.add_child(entry)
	dialog.add_child(layout)
	add_child(dialog)
	dialog.confirmed.connect(func():
		var address := addresses.get_item_text(addresses.selected) if host else entry.text.strip_edges()
		dialog.queue_free()
		_open_lan_room(address, host)
	)
	dialog.canceled.connect(dialog.queue_free)
	dialog.popup_centered(Vector2i(430, 145))
	if not host:
		entry.grab_focus()
	else:
		entry.free()
	if not host:
		addresses.free()


func _open_lan_room(address: String, host: bool) -> void:
	if launching_match:
		return
	if not ROOM_RELAY.is_lan_ipv4(address):
		preview_status.text = "Escribe una dirección IPv4 privada válida."
		return
	if host:
		launching_match = true
		preview_status.text = "ABRIENDO LA SALA LAN..."
		var session: Dictionary = await LocalMatchSession.ensure_server()
		if not is_inside_tree():
			return
		launching_match = false
		if not session.ready or not session.managed:
			preview_status.text = str(session.get("error", "El puerto local está ocupado por otro servidor."))
			return
		var error := LocalMatchSession.start_lan(address)
		if error != OK:
			preview_status.text = "No se pudo abrir la sala LAN: %s" % error_string(error)
			return
	get_tree().set_meta("lan_match", {"address": address, "host": host})
	open_scene(BATTLE_ROYALE)


func _play_battle_royale() -> void:
	if _is_pages_build():
		get_tree().set_meta("pages_solo_match", true)
		open_scene(BATTLE_ROYALE)
		return
	if launching_match:
		return
	launching_match = true
	section_action_buttons[0].disabled = true
	preview_status.text = "ABRIENDO LA SALA LOCAL..."
	var session: Dictionary = await LocalMatchSession.ensure_server()
	if not is_inside_tree():
		return
	launching_match = false
	if not session.ready:
		if active_section == "JUGAR":
			preview_status.text = str(session.error)
			section_action_buttons[0].disabled = false
		return
	get_tree().set_meta("auto_start_local_match", bool(session.managed))
	open_scene(BATTLE_ROYALE)


func open_scene(path: String) -> void:
	BROWSER_AUDIO.stop("bastion_theme.wav")
	var error := get_tree().change_scene_to_file(path)
	if error != OK:
		push_error("No se pudo abrir %s: %s" % [path, error_string(error)])


func _restore_equipped_preview() -> void:
	stage.set_loadout(selected_style, selected_weapon, helmet_enabled, mask_enabled, backpack_enabled)
	if cached_profile.get("available", false):
		stage.apply_cosmetic_loadout(cached_profile.cosmetics_equipped)


func _unhandled_key_input(event: InputEvent) -> void:
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	if event.keycode == KEY_ESCAPE:
		_select_section("JUGAR")
	elif event.keycode in [KEY_UP, KEY_LEFT, KEY_DOWN, KEY_RIGHT]:
		var current_index := SECTIONS.find(active_section)
		var step := -1 if event.keycode in [KEY_UP, KEY_LEFT] else 1
		_select_section(SECTIONS[posmod(current_index + step, SECTIONS.size())])
	elif event.keycode == KEY_ENTER and not section_action_buttons.is_empty():
		if not section_action_buttons[0].disabled:
			section_action_buttons[0].pressed.emit()

