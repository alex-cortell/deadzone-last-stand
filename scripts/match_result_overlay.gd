extends Control
class_name MatchResultOverlay

signal action_requested(action: String)

const DISPLAY_FONT := preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
const BODY_FONT := preload("res://assets/fonts/BarlowCondensed-Regular.ttf")
const OPERATOR_SCRIPT := preload("res://scripts/imported_field_operator.gd")

var result: Dictionary = {}
var accent := Color("d7a977")
var elapsed := 0.0
var title: Label
var subtitle: Label
var rank: Label
var killer: Label
var kills_value: Label
var damage_value: Label
var survival_value: Label
var accuracy_value: Label
var blackout_value: Label
var xp_value: Label
var scrap_value: Label
var level_value: Label
var progress_value: Label
var pending_value: Label
var spectate_button: Button
var rematch_button: Button
var menu_button: Button
var status_hint: Label
var operator_container: SubViewportContainer
var operator_viewport: SubViewport
var operator_actor: OPERATOR_SCRIPT
var sting_player: AudioStreamPlayer


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	set_process(false)
	_build_layout()


func _exit_tree() -> void:
	if sting_player != null:
		sting_player.stop()
		sting_player.stream = null


func _build_layout() -> void:
	title = _label("", Vector2(64, 82), 72, DISPLAY_FONT, Color("f0eee3"))
	title.size = Vector2(670, 145)
	subtitle = _label("", Vector2(69, 248), 23, BODY_FONT, Color("c2c7ba"))
	subtitle.size = Vector2(650, 34)
	rank = _label("", Vector2(835, 54), 94, DISPLAY_FONT, Color("f0eee3"))
	rank.size = Vector2(330, 100)
	rank.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	killer = _label("", Vector2(70, 277), 19, BODY_FONT, Color("d0c4aa"))
	killer.size = Vector2(670, 30)

	_add_metric("ELIMINACIONES", kills_value, Vector2(72, 312))
	_add_metric("DAÑO", damage_value, Vector2(360, 312))
	_add_metric("SUPERVIVENCIA", survival_value, Vector2(72, 390))
	_add_metric("PRECISIÓN", accuracy_value, Vector2(360, 390))
	_add_metric("PROTOCOLO BLACKOUT", blackout_value, Vector2(72, 468))
	xp_value = _label("", Vector2(72, 540), 22, DISPLAY_FONT, Color("f0eee3"))
	scrap_value = _label("", Vector2(360, 540), 22, DISPLAY_FONT, Color("f0eee3"))
	level_value = _label("", Vector2(72, 574), 17, BODY_FONT, Color("d4b68b"))
	progress_value = _label("", Vector2(360, 574), 17, BODY_FONT, Color("d4b68b"))
	pending_value = _label("", Vector2(72, 608), 15, BODY_FONT, Color("8e9b91"))
	pending_value.size = Vector2(670, 24)

	operator_container = SubViewportContainer.new()
	operator_container.position = Vector2(790, 155)
	operator_container.size = Vector2(430, 420)
	operator_container.stretch = true
	operator_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(operator_container)
	operator_viewport = SubViewport.new()
	operator_viewport.size = Vector2i(640, 720)
	operator_viewport.transparent_bg = true
	operator_viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	operator_container.add_child(operator_viewport)
	var stage := Node3D.new()
	operator_viewport.own_world_3d = true
	operator_viewport.add_child(stage)
	operator_actor = OPERATOR_SCRIPT.new()
	stage.add_child(operator_actor)
	var portrait_camera := Camera3D.new()
	portrait_camera.position = Vector3(0, 1.14, 3.25)
	portrait_camera.fov = 46.0
	stage.add_child(portrait_camera)
	portrait_camera.look_at(Vector3(0, 0.9, 0))
	var portrait_environment := WorldEnvironment.new()
	var environment := Environment.new()
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("a8b8b0")
	environment.ambient_light_energy = 0.53
	portrait_environment.environment = environment
	stage.add_child(portrait_environment)
	var key := DirectionalLight3D.new()
	key.rotation_degrees = Vector3(-23, -25, 0)
	key.light_color = Color("ebd8b8")
	key.light_energy = 1.7
	stage.add_child(key)

	status_hint = _label("", Vector2(800, 574), 18, BODY_FONT, Color("c2c7ba"))
	status_hint.size = Vector2(390, 40)
	status_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	menu_button = _button("VOLVER AL MENU", "menu", Vector2(70, 654), Vector2(230, 46))
	spectate_button = _button("SEGUIR PARTIDA  /  TAB CAMBIA OBJETIVO", "spectate", Vector2(318, 654), Vector2(350, 46))
	rematch_button = _button("NUEVA OPERACION", "rematch", Vector2(680, 654), Vector2(230, 46))
	sting_player = AudioStreamPlayer.new()
	add_child(sting_player)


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


func _add_metric(caption: String, value: Label, position: Vector2) -> void:
	var label := _label(caption, position, 15, BODY_FONT, Color("9ba79c"))
	label.size = Vector2(245, 22)
	value = _label("--", position + Vector2(0, 20), 32, DISPLAY_FONT, Color("f0eee3"))
	value.size = Vector2(245, 42)
	match caption:
		"ELIMINACIONES": kills_value = value
		"DAÑO": damage_value = value
		"SUPERVIVENCIA": survival_value = value
		"PRECISIÓN": accuracy_value = value
		"PROTOCOLO BLACKOUT": blackout_value = value


func _button(text: String, action: String, position: Vector2, size: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.position = position
	button.size = size
	button.add_theme_font_override("font", DISPLAY_FONT)
	button.add_theme_font_size_override("font_size", 18)
	button.add_theme_color_override("font_color", Color("e6e5d9"))
	button.add_theme_color_override("font_hover_color", Color("fff5df"))
	for style_name in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color("2a3330") if style_name != "hover" else Color("39433a")
		style.border_color = accent
		style.border_width_left = 3
		style.content_margin_left = 13
		button.add_theme_stylebox_override(style_name, style)
	button.pressed.connect(action_requested.emit.bind(action))
	add_child(button)
	return button


func present(new_result: Dictionary, can_spectate: bool, can_rematch: bool) -> void:
	result = new_result.duplicate(true)
	var finalized := bool(result.get("finalized", false))
	var won := bool(result.get("winner", false))
	accent = Color("d7a977") if won else Color("c86f57")
	var player_stats: Dictionary = result.get("stats", {})
	var elimination_count := int(player_stats.get("kills", 0))
	var damage := int(round(float(player_stats.get("damage", 0.0))))
	var shots := int(player_stats.get("shots", 0))
	var hits := int(player_stats.get("hits", 0))
	var accuracy := int(round(float(hits) * 100.0 / float(shots))) if shots > 0 else 0
	var survival := int(float(player_stats.get("survival", 0.0)))
	var minute := survival / 60
	var second := survival % 60
	title.text = "LA ÚLTIMA\nSEÑAL ES TUYA." if won else ("TRANSMISIÓN\nCORTADA" if not finalized else "LA SEÑAL\nSE APAGÓ.")
	subtitle.text = "EL DISTRITO ES TUYO. LA SEÑAL, TAMBIÉN." if won else "CAÍSTE. EL DISTRITO SIGUE ABIERTO."
	rank.text = "01" if int(result.get("placement", 0)) == 1 else "#%02d" % int(result.get("placement", 0))
	killer.text = _elimination_line(finalized)
	kills_value.text = "%02d" % elimination_count
	damage_value.text = "%04d" % damage
	survival_value.text = "%02d:%02d" % [minute, second]
	accuracy_value.text = "%d%%" % accuracy
	blackout_value.text = "%02d  EVENTOS SUPERADOS" % int(player_stats.get("blackout_events", 0))
	xp_value.text = "XP  +%d" % int(result.get("xp_earned", 0)) if finalized else "XP  --"
	scrap_value.text = "SCRAP  +%d" % int(result.get("scrap_earned", 0)) if finalized else "SCRAP  --"
	level_value.text = "NIVEL DE PERFIL  %02d" % int(result.get("level", 1))
	progress_value.text = "%d / %d XP" % [
		int(result.get("level_progress", 0)), int(result.get("next_level_xp", 500))
	]
	var reward_status := "RECOMPENSAS PENDIENTES DE CONFIRMACION" if bool(result.get("rewards_pending", false)) else "XP Y SCRAP REGISTRADOS EN EL PERFIL" if finalized else "RESULTADO PROVISIONAL / PARTIDA EN CURSO"
	pending_value.text = "%s  |  COFRES / CONTRATOS / COSMETICOS: PENDIENTES" % reward_status
	spectate_button.visible = can_spectate
	rematch_button.visible = can_rematch
	var unlocked: Array = result.get("new_achievements", [])
	if not unlocked.is_empty():
		status_hint.text = "INSIGNIA DESBLOQUEADA  /  %s" % str(unlocked[0].get("id", "OPERADOR")).replace("_", " ").to_upper()
	else:
		var previous: Dictionary = result.get("previous", {})
		if int(previous.get("matches_played", 0)) > 0:
			var average_kills := float(previous.get("eliminations", 0)) / float(previous.get("matches_played", 1))
			status_hint.text = "RITMO  /  %d ELIM.  /  MEDIA HISTORICA %.1f" % [elimination_count, average_kills]
		else:
			status_hint.text = "OPERADOR DE CAMPO  /  %s" % str(result.get("weapon", "RIFLE")).to_upper()
	operator_actor.apply_loadout(result.get("cosmetics_equipped", {}))
	operator_actor.show_preview(str(result.get("weapon", "rifle")))
	operator_actor.animation.play("Wave" if won else "Idle_Gun", 0.25)

	visible = true
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(true)
	modulate.a = 0.0
	var intro := create_tween()
	intro.set_parallel(true)
	intro.tween_property(self, "modulate:a", 1.0, 0.55).from(0.0)
	intro.tween_property(operator_container, "position:x", 790.0, 0.6).from(830.0)
	_play_sting(won)
	queue_redraw()


func _elimination_line(finalized: bool) -> String:
	if bool(result.get("winner", false)):
		return "SUPERVIVIENTE FINAL  /  CLASIFICACIÓN 01"
	var killer_id := int(result.get("killed_by", 0))
	var killer_name := str(result.get("killer_name", "ZONA / SENAL PERDIDA")) if killer_id != 0 else "ZONA / SENAL PERDIDA"
	if not finalized:
		return "ELIMINADO POR %s  /  PUESTO %02d  /  RESTAN %02d" % [
			killer_name, int(result.get("placement", 0)), int(result.get("players_remaining", 0))
		]
	return "ELIMINADO POR %s  /  PUESTO %02d  /  RESTAN %02d" % [
		killer_name, int(result.get("placement", 0)), int(result.get("players_remaining", 0))
	]


func _play_sting(won: bool) -> void:
	sting_player.stop()
	const SAMPLE_RATE := 22050
	var frequencies := PackedFloat32Array([220.0, 277.0, 330.0, 440.0, 554.0] if won else [392.0, 311.0, 247.0, 185.0])
	var note_length := 0.42
	if OS.has_feature("web"):
		var browser_frequencies: Array[float] = []
		for frequency in frequencies:
			browser_frequencies.append(frequency)
		preload("res://scripts/browser_audio.gd").tone(
			"result_" + ("won" if won else "lost"), browser_frequencies, note_length, -8.0
		)
		return
	var sample_count := int(ceil(float(frequencies.size()) * note_length * SAMPLE_RATE))
	var samples := PackedByteArray()
	samples.resize(sample_count * 2)
	for index in sample_count:
		var time := float(index) / SAMPLE_RATE
		var note := mini(floori(time / note_length), frequencies.size() - 1)
		var local_time := fmod(time, note_length)
		var envelope := minf(local_time / 0.025, 1.0) * clampf((note_length - local_time) / 0.09, 0.0, 1.0)
		var frequency: float = frequencies[note]
		var tone := sin(TAU * frequency * time) * 0.72 + sin(TAU * frequency * 2.01 * time) * 0.18
		samples.encode_s16(index * 2, int(clampf(tone * envelope * 0.22, -1.0, 1.0) * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = SAMPLE_RATE
	stream.data = samples
	sting_player.stream = stream
	sting_player.play()


func _process(delta: float) -> void:
	if not visible:
		return
	elapsed += delta
	operator_actor.rotation.y = 0.24 + 0.10 * sin(elapsed * 0.88)
	if not operator_actor.animation.is_playing():
		operator_actor.animation.play("Idle_Gun", 0.25)
	queue_redraw()


func _draw() -> void:
	var size := get_viewport_rect().size
	draw_rect(Rect2(Vector2.ZERO, size), Color("101715"))
	draw_colored_polygon(PackedVector2Array([
		Vector2(size.x * 0.60, 0), Vector2(size.x, 0), size,
		Vector2(size.x * 0.76, size.y)
	]), Color("1b2420"))
	draw_line(Vector2(size.x * 0.60, 0), Vector2(size.x * 0.76, size.y), accent, 2.0)
	draw_line(Vector2(62, 54), Vector2(size.x - 62, 54), Color(0.77, 0.77, 0.68, 0.34), 1.0)
	draw_line(Vector2(62, size.y - 78), Vector2(size.x - 62, size.y - 78), Color(0.77, 0.77, 0.68, 0.24), 1.0)
	for index in range(10):
		var y := 100.0 + index * 47.0
		draw_line(Vector2(size.x * 0.78, y), Vector2(size.x * 0.97, y - 70), Color(accent.r, accent.g, accent.b, 0.045), 1.0)
	var sweep := fmod(elapsed * 150.0, size.y + 100.0) - 50.0
	draw_line(Vector2(size.x * 0.60, sweep), Vector2(size.x, sweep - 90.0), Color(accent.r, accent.g, accent.b, 0.12), 7.0)
