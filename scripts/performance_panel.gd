extends Window

const SETTINGS := preload("res://scripts/performance_settings.gd")
const FONT := preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")

var config := ConfigFile.new()
var rows: VBoxContainer
var custom_rows: VBoxContainer
var profile: OptionButton


func _ready() -> void:
	title = "GRÁFICOS Y RENDIMIENTO"
	exclusive = true
	close_requested.connect(hide)
	var panel := PanelContainer.new()
	panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var style := StyleBoxFlat.new()
	style.bg_color = Color("111d1b")
	style.border_color = Color("466158")
	style.set_border_width_all(1)
	style.content_margin_left = 22
	style.content_margin_right = 22
	style.content_margin_top = 18
	style.content_margin_bottom = 18
	panel.add_theme_stylebox_override("panel", style)
	var theme_override := Theme.new()
	theme_override.default_font = FONT
	theme_override.default_font_size = 20
	panel.theme = theme_override
	add_child(panel)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	panel.add_child(scroll)
	rows = VBoxContainer.new()
	rows.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rows.add_theme_constant_override("separation", 8)
	scroll.add_child(rows)
	config = SETTINGS.read()
	var title_label := Label.new()
	title_label.text = title
	title_label.add_theme_color_override("font_color", Color("f6c382"))
	title_label.add_theme_font_size_override("font_size", 32)
	rows.add_child(title_label)

	profile = _choice(rows, "Perfil Battle Royale", SETTINGS.QUALITY_NAMES,
		SETTINGS.QUALITY_LEVELS.find(SETTINGS.quality(config)), _set_profile)
	_hint(rows, "Extremo reduce la resolución 3D y el coste de los efectos ambientales.")
	custom_rows = VBoxContainer.new()
	rows.add_child(custom_rows)
	custom_rows.visible = SETTINGS.quality(config) == "custom"
	_choice(custom_rows, "Escala 3D", ["100 %", "50 %", "33 %"], int(config.get_value("custom", "scale", 1)) - 1,
		func(index: int): _set_value(index + 1, "custom", "scale"))
	_choice(custom_rows, "Antialiasing", ["DESACTIVADO", "MSAA 2×", "MSAA 4×", "MSAA 8×"],
		int(config.get_value("custom", "msaa", 1)), _set_value.bind("custom", "msaa"))
	_toggle(custom_rows, "Sombras dinámicas", "custom", "shadows", true)
	_toggle(custom_rows, "Humo ambiental de fábrica", "custom", "smoke", true)
	_hint(custom_rows, "La escala y el MSAA afectan al coste de píxel. Las sombras y el humo añaden trabajo de render.")

	_choice(rows, "Modo de pantalla", ["VENTANA", "PANTALLA COMPLETA SIN BORDES", "PANTALLA COMPLETA EXCLUSIVA"],
		int(config.get_value("display", "mode", 0)), _set_value.bind("display", "mode"))
	_choice(rows, "Resolución de ventana", ["1280 × 720", "1600 × 900", "1920 × 1080", "2560 × 1440"],
		int(config.get_value("display", "resolution", 0)), _set_value.bind("display", "resolution"))
	_choice(rows, "Límite de FPS", ["SIN LÍMITE", "60", "100", "120", "144", "165", "240", "280"],
		int(config.get_value("display", "fps", 0)), _set_value.bind("display", "fps"))
	_toggle(rows, "VSync", "display", "vsync", true)
	_hint(rows, "VSync coordina la presentación con la pantalla. El límite reduce el trabajo por encima de la tasa seleccionada.")
	_toggle(rows, "Mostrar monitor de rendimiento", "display", "monitor", false)
	_hint(rows, "F3 activa o desactiva el monitor durante la partida.")
	var benchmark_button := Button.new()
	benchmark_button.text = "COMPARAR PERFILES EN IRON DISTRICT"
	benchmark_button.pressed.connect(func():
		hide()
		get_tree().change_scene_to_file("res://scenes/performance_benchmark.tscn")
	)
	rows.add_child(benchmark_button)
	var close_button := Button.new()
	close_button.text = "VOLVER A CONFIGURACIÓN"
	close_button.pressed.connect(hide)
	rows.add_child(close_button)
	hide()


func _unhandled_key_input(event: InputEvent) -> void:
	if visible and event is InputEventKey and event.pressed and event.keycode == KEY_ESCAPE:
		get_viewport().set_input_as_handled()
		hide()


func _hint(parent: Control, message: String) -> void:
	var hint := Label.new()
	hint.text = message
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color("a6b8af"))
	parent.add_child(hint)


func _choice(parent: Control, label: String, options: Array, selected: int, callback: Callable) -> OptionButton:
	var row := HBoxContainer.new()
	parent.add_child(row)
	var caption := Label.new()
	caption.text = label
	caption.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(caption)
	var option := OptionButton.new()
	option.custom_minimum_size.x = 265.0
	for name in options:
		option.add_item(name)
	option.select(clampi(selected, 0, options.size() - 1))
	option.item_selected.connect(callback)
	row.add_child(option)
	return option


func _toggle(parent: Control, label: String, section: String, key: String, default_value: bool) -> void:
	var control := CheckButton.new()
	control.text = label
	control.button_pressed = bool(config.get_value(section, key, default_value))
	control.toggled.connect(_set_value.bind(section, key))
	parent.add_child(control)


func _set_profile(index: int) -> void:
	_set_value(SETTINGS.QUALITY_LEVELS[index], "graphics", "quality")
	custom_rows.visible = SETTINGS.QUALITY_LEVELS[index] == "custom"


func _set_value(value: Variant, section: String, key: String) -> void:
	config.set_value(section, key, value)
	SETTINGS.save(config)
	if section == "display" and key != "monitor":
		SETTINGS.apply_display(get_tree().root, config, key in ["mode", "resolution"])
