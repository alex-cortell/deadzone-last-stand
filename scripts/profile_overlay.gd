extends Control
class_name ProfileOverlay

signal close_requested
signal username_requested(username: String)

const DISPLAY_FONT := preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
const BODY_FONT := preload("res://assets/fonts/BarlowCondensed-Regular.ttf")

var profile: Dictionary = {}
var previous_level := 0
var previous_progress := 0
var title: Label
var identity: Label
var level: Label
var xp_progress: ProgressBar
var xp_text: Label
var stat_text: Label
var achievement_text: Label
var challenge_text: Label
var mastery_text: Label
var cosmetics_text: Label
var settings_text: Label
var history_rows: Array[Label] = []
var username_input: LineEdit
var status_label: Label
var close_button: Button
var save_button: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_layout()


func _build_layout() -> void:
	title = _label("ARCHIVO DE CAMPO  /  PERFIL", Vector2(62, 38), 34, DISPLAY_FONT, Color("e9e7da"))
	identity = _label("AUTENTICANDO PERFIL...", Vector2(66, 78), 15, BODY_FONT, Color("9ba79c"))
	close_button = _button("CERRAR  /  ESC", Vector2(1050, 40), Vector2(168, 42))
	close_button.pressed.connect(close_requested.emit)

	_panel(Rect2(54, 132, 330, 228))
	_label("IDENTIDAD Y PROGRESO", Vector2(72, 145), 16, BODY_FONT, Color("d7a977"))
	username_input = LineEdit.new()
	username_input.position = Vector2(72, 174)
	username_input.size = Vector2(200, 36)
	username_input.max_length = 20
	username_input.placeholder_text = "NOMBRE DE OPERADOR"
	username_input.add_theme_font_override("font", BODY_FONT)
	username_input.add_theme_font_size_override("font_size", 18)
	add_child(username_input)
	save_button = _button("GUARDAR", Vector2(280, 174), Vector2(88, 36))
	save_button.pressed.connect(_submit_username)
	level = _label("NIVEL --", Vector2(72, 221), 31, DISPLAY_FONT, Color("f0eee3"))
	xp_progress = ProgressBar.new()
	xp_progress.position = Vector2(72, 260)
	xp_progress.size = Vector2(286, 15)
	xp_progress.max_value = 500
	xp_progress.show_percentage = false
	add_child(xp_progress)
	xp_text = _label("-- / 500 XP", Vector2(72, 281), 15, BODY_FONT, Color("bac4b7"))

	_panel(Rect2(54, 374, 330, 281))
	_label("REGISTRO DE SERVICIO", Vector2(72, 387), 16, BODY_FONT, Color("d7a977"))
	stat_text = _label("--", Vector2(72, 416), 17, BODY_FONT, Color("e0e3d8"))
	stat_text.size = Vector2(285, 226)

	_panel(Rect2(406, 132, 336, 244))
	_label("INSIGNIAS", Vector2(424, 145), 16, BODY_FONT, Color("d7a977"))
	achievement_text = _label("Sin insignias", Vector2(424, 176), 17, BODY_FONT, Color("e0e3d8"))
	achievement_text.size = Vector2(294, 180)

	_panel(Rect2(406, 390, 336, 265))
	_label("DESAFIOS ACTIVOS", Vector2(424, 403), 16, BODY_FONT, Color("d7a977"))
	challenge_text = _label("--", Vector2(424, 435), 17, BODY_FONT, Color("e0e3d8"))
	challenge_text.size = Vector2(294, 200)

	_panel(Rect2(764, 132, 462, 523))
	_label("ULTIMAS OPERACIONES", Vector2(782, 145), 16, BODY_FONT, Color("d7a977"))
	for index in range(7):
		var row := _label("--", Vector2(782, 180 + index * 49), 16, BODY_FONT, Color("e0e3d8"))
		row.size = Vector2(426, 43)
		history_rows.append(row)
	mastery_text = _label("MAESTRIA  /  RIFLE --  /  PISTOLA --", Vector2(782, 531), 16, BODY_FONT, Color("d4b68b"))
	mastery_text.size = Vector2(420, 34)
	cosmetics_text = _label("EQUIPAMIENTO  /  ATUENDO --  /  PARACAIDAS --", Vector2(782, 563), 15, BODY_FONT, Color("c2c7ba"))
	cosmetics_text.size = Vector2(420, 31)
	settings_text = _label("AJUSTES DE AUDIO Y CAMARA GUARDADOS EN EL PERFIL", Vector2(782, 594), 14, BODY_FONT, Color("9ba79c"))
	settings_text.size = Vector2(420, 28)
	status_label = _label("", Vector2(424, 622), 15, BODY_FONT, Color("c86f57"))
	status_label.size = Vector2(318, 24)


func refresh_profile(new_profile: Dictionary) -> void:
	var old_level := int(profile.get("level", 0))
	var old_progress := int(profile.get("level_progress", 0))
	profile = new_profile.duplicate(true)
	var current_level := int(profile.get("level", 1))
	var progress := int(profile.get("level_progress", 0))
	identity.text = "%s  /  ID %s" % [
		str(profile.get("username", "OPERADOR")),
		str(profile.get("player_id", "")).substr(0, 8).to_upper()
	]
	username_input.text = str(profile.get("username", ""))
	level.text = "NIVEL %02d" % current_level
	if old_level > 0 and current_level > old_level:
		xp_progress.value = xp_progress.max_value
		var level_up_tween := create_tween()
		level_up_tween.tween_property(xp_progress, "value", progress, 0.9).from(500.0)
		level_up_tween.parallel().tween_property(level, "scale", Vector2(1.15, 1.15), 0.18).from(Vector2.ONE)
		level_up_tween.tween_property(level, "scale", Vector2.ONE, 0.2)
	elif old_level == current_level and old_level > 0:
		var progress_tween := create_tween()
		progress_tween.tween_property(xp_progress, "value", progress, 0.7).from(float(old_progress))
	else:
		xp_progress.value = progress
	xp_text.text = "%d / %d XP" % [progress, int(profile.get("next_level_xp", 500))]
	stat_text.text = "VICTORIAS        %03d\nELIMINACIONES    %03d\nPARTIDAS         %03d\nDAÑO ACUMULADO   %06d\nPRECISION        %02d%%\nSUPERVIVENCIA    %s\nPUESTO MEDIO     %.1f" % [
		int(profile.get("wins", 0)), int(profile.get("eliminations", 0)),
		int(profile.get("matches_played", 0)), int(float(profile.get("total_damage", 0.0))),
		int(profile.get("accuracy", 0)), _format_duration(float(profile.get("survival_seconds", 0.0))),
		float(profile.get("average_placement", 0.0))
	]
	achievement_text.text = _achievement_names(profile.get("achievements", []))
	challenge_text.text = _challenge_lines(profile.get("challenges", {}))
	var mastery: Dictionary = profile.get("weapon_mastery", {})
	mastery_text.text = "MAESTRIA  /  RIFLE %d XP  /  PISTOLA %d XP" % [
		int(mastery.get("rifle", {}).get("xp", 0)), int(mastery.get("pistol", {}).get("xp", 0))
	]
	var equipped: Dictionary = profile.get("cosmetics_equipped", {})
	cosmetics_text.text = "EQUIPAMIENTO  /  %s  /  %s" % [
		str(equipped.get("outfit", "SIN ATUENDO")).replace("_", " ").to_upper(),
		str(equipped.get("parachute", "SIN PARACAIDAS")).replace("_", " ").to_upper()
	]
	var settings: Dictionary = profile.get("settings", {})
	settings_text.text = "AUDIO %d%%  /  CAMARA %s  /  SCRAP %d" % [
		int(float(settings.get("master", 1.0)) * 100.0),
		"ESTABLE" if not bool(settings.get("camera_shake", true)) else "TACTICA",
		int(profile.get("scrap", 0))
	]
	var history: Array = profile.get("history", [])
	for index in history_rows.size():
		if index >= history.size():
			history_rows[index].text = "--"
			continue
		var match: Dictionary = history[index]
		history_rows[index].text = "PUESTO %02d  /  %02d ELIM.  /  %04d DAÑO  /  +%d XP\n%s" % [
			int(match.get("placement", 0)), int(match.get("kills", 0)),
			int(float(match.get("damage", 0.0))), int(match.get("xp_earned", 0)),
			str(match.get("completed_at", ""))
		]
	previous_level = current_level
	previous_progress = progress


func set_status(message: String, is_error: bool = false) -> void:
	status_label.text = message
	status_label.add_theme_color_override("font_color", Color("c86f57") if is_error else Color("8ba873"))


func _submit_username() -> void:
	if username_input.text.strip_edges().is_empty():
		set_status("Escribe un nombre antes de guardar.", true)
		return
	username_requested.emit(username_input.text.strip_edges())


func _achievement_names(achievements: Array) -> String:
	if achievements.is_empty():
		return "Sin insignias desbloqueadas."
	var names := PackedStringArray()
	var labels := {
		"first_match": "PRIMERA OPERACION",
		"first_elimination": "PRIMERA ELIMINACION",
		"first_win": "ULTIMA SENAL",
		"veteran_10": "VETERANO / 10 PARTIDAS"
	}
	for achievement: Dictionary in achievements:
		names.append("◆  %s" % str(labels.get(str(achievement.get("id", "")), str(achievement.get("id", "")).to_upper())))
	return "\n".join(names)


func _challenge_lines(challenges: Dictionary) -> String:
	var lines := PackedStringArray()
	var eliminations: Dictionary = challenges.get("eliminations_25", {})
	var survival: Dictionary = challenges.get("survive_600_seconds", {})
	lines.append("ELIMINACIONES  %02d / %02d" % [
		int(eliminations.get("progress", 0)), int(eliminations.get("target", 25))
	])
	lines.append("SUPERVIVENCIA  %03d / %03d s" % [
		int(survival.get("progress", 0)), int(survival.get("target", 600))
	])
	lines.append("RECOMPENSAS DE DESAFIO: PENDIENTES")
	return "\n".join(lines)


func _format_duration(total_seconds: float) -> String:
	var seconds := int(total_seconds)
	return "%d h %02d m" % [seconds / 3600, (seconds / 60) % 60]


func _panel(rect: Rect2) -> void:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	var style := StyleBoxFlat.new()
	style.bg_color = Color("202925")
	style.border_color = Color("46544a")
	style.set_border_width_all(1)
	style.content_margin_left = 12
	style.content_margin_top = 12
	panel.add_theme_stylebox_override("panel", style)
	panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(panel)


func _label(text: String, position: Vector2, size: int, font: Font, color: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.position = position
	label.add_theme_font_override("font", font)
	label.add_theme_font_size_override("font_size", size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(label)
	return label


func _button(text: String, position: Vector2, size: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.position = position
	button.size = size
	button.add_theme_font_override("font", DISPLAY_FONT)
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color("e6e5d9"))
	var style := StyleBoxFlat.new()
	style.bg_color = Color("2a3330")
	style.border_color = Color("d7a977")
	style.set_border_width_all(1)
	button.add_theme_stylebox_override("normal", style)
	button.add_theme_stylebox_override("hover", style)
	button.add_theme_stylebox_override("pressed", style)
	add_child(button)
	return button


func _draw() -> void:
	var size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.035, 0.045, 0.04, 0.94))
	draw_line(Vector2(54, 112), Vector2(size.x - 54, 112), Color("d7a977"), 2.0)
