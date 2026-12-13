extends Control
class_name InventoryOverlay

signal action_requested(action: String, source_index: int, target_index: int, amount: int)
signal auto_pickup_changed(enabled: bool)

const FONT_REGULAR := preload("res://assets/fonts/BarlowCondensed-Regular.ttf")
const FONT_DISPLAY := preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
const QUICK_SLOT_COUNT := 5
const BACKPACK_CAPACITY := 8


class InventorySlotButton:
	extends Button

	signal drop_requested(source_index: int, target_index: int)

	var slot_index := -1


	func _get_drag_data(_at_position: Vector2) -> Variant:
		if text.contains("VACIO"):
			return null
		var preview := Label.new()
		preview.text = text
		preview.add_theme_font_override("font", preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf"))
		set_drag_preview(preview)
		return {"source_index": slot_index}


	func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
		return data is Dictionary and data.has("source_index") and int(data.source_index) != slot_index


	func _drop_data(_at_position: Vector2, data: Variant) -> void:
		drop_requested.emit(int(data.source_index), slot_index)


var inventory_state: Dictionary = {}
var selected_slot := -1
var quick_buttons: Array[InventorySlotButton] = []
var backpack_buttons: Array[InventorySlotButton] = []
var summary: Label
var comparison: Label
var status: Label
var split_amount: SpinBox
var split_button: Button
var drop_button: Button
var auto_pickup_button: CheckButton
var auto_pickup_enabled := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_load_auto_pickup()
	_build_layout()


func _build_layout() -> void:
	var shade := ColorRect.new()
	shade.color = Color(0.008, 0.014, 0.013, 0.72)
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(shade)

	var panel := Panel.new()
	panel.position = Vector2(188, 88)
	panel.size = Vector2(904, 544)
	var panel_style := StyleBoxFlat.new()
	panel_style.bg_color = Color("101715")
	panel_style.border_color = Color("788276")
	panel_style.set_border_width_all(1)
	panel.add_theme_stylebox_override("panel", panel_style)
	add_child(panel)

	_label("INVENTARIO DE CAMPO", Vector2(216, 104), 31, FONT_DISPLAY, Color("f0eee3"))
	_label("ESC  /  CERRAR     ARRASTRA PARA INTERCAMBIAR", Vector2(771, 113), 14, FONT_REGULAR, Color("b8c2b5"))
	summary = _label("", Vector2(220, 151), 17, FONT_REGULAR, Color("d7a977"))

	_label("ACCESO RAPIDO  /  1-5", Vector2(220, 190), 17, FONT_DISPLAY, Color("f0eee3"))
	for index in QUICK_SLOT_COUNT:
		var button := _make_slot(index, Vector2(220 + index * 132, 222), Vector2(124, 66))
		quick_buttons.append(button)

	_label("MOCHILA  /  8 ESPACIOS", Vector2(220, 314), 17, FONT_DISPLAY, Color("f0eee3"))
	for index in BACKPACK_CAPACITY:
		var column := index % 4
		var row := index / 4
		var button := _make_slot(
			QUICK_SLOT_COUNT + index,
			Vector2(220 + column * 156, 346 + row * 66),
			Vector2(144, 58)
		)
		button.add_theme_font_size_override("font_size", 14)
		backpack_buttons.append(button)

	_label("ESTADO DEL OPERADOR", Vector2(220, 505), 15, FONT_DISPLAY, Color("d7a977"))
	comparison = _label("", Vector2(220, 527), 15, FONT_REGULAR, Color("c2c7ba"))
	comparison.size = Vector2(590, 34)
	comparison.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	drop_button = _make_action_button("SOLTAR", Vector2(884, 224), Vector2(184, 42))
	drop_button.pressed.connect(_drop_selected)
	split_amount = SpinBox.new()
	split_amount.position = Vector2(884, 278)
	split_amount.size = Vector2(92, 34)
	split_amount.min_value = 1
	split_amount.max_value = 99
	split_amount.step = 1
	split_amount.add_theme_font_override("font", FONT_REGULAR)
	add_child(split_amount)
	split_button = _make_action_button("DIVIDIR", Vector2(980, 278), Vector2(88, 34))
	split_button.pressed.connect(_split_selected)
	auto_pickup_button = CheckButton.new()
	auto_pickup_button.text = "RECOGIDA AUTOMATICA"
	auto_pickup_button.position = Vector2(884, 330)
	auto_pickup_button.size = Vector2(190, 38)
	auto_pickup_button.add_theme_font_override("font", FONT_REGULAR)
	auto_pickup_button.add_theme_font_size_override("font_size", 15)
	auto_pickup_button.button_pressed = auto_pickup_enabled
	auto_pickup_button.toggled.connect(_set_auto_pickup)
	add_child(auto_pickup_button)
	status = _label("E abre contenedores; 1-5 usan accesos rápidos.", Vector2(884, 396), 15, FONT_REGULAR, Color("b8c2b5"))
	status.size = Vector2(190, 70)
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

	var close := _make_action_button("VOLVER AL COMBATE", Vector2(884, 549), Vector2(184, 42))
	close.pressed.connect(_request_close)


signal close_requested


func _request_close() -> void:
	close_requested.emit()


func _make_slot(index: int, position: Vector2, size: Vector2) -> InventorySlotButton:
	var button := InventorySlotButton.new()
	button.slot_index = index
	button.position = position
	button.size = size
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_override("font", FONT_DISPLAY)
	button.add_theme_font_size_override("font_size", 15)
	button.add_theme_color_override("font_color", Color("e6e5d9"))
	button.add_theme_color_override("font_hover_color", Color("fff5df"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("202a26")
	normal.border_color = Color("53625a")
	normal.set_border_width_all(1)
	var hover := normal.duplicate()
	hover.bg_color = Color("303b34")
	hover.border_color = Color("d7a977")
	button.add_theme_stylebox_override("normal", normal)
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	button.pressed.connect(_activate_slot.bind(index))
	button.drop_requested.connect(_request_swap)
	add_child(button)
	return button


func _make_action_button(text: String, position: Vector2, size: Vector2) -> Button:
	var button := Button.new()
	button.text = text
	button.position = position
	button.size = size
	button.focus_mode = Control.FOCUS_ALL
	button.add_theme_font_override("font", FONT_DISPLAY)
	button.add_theme_font_size_override("font_size", 17)
	button.add_theme_color_override("font_color", Color("e6e5d9"))
	var normal := StyleBoxFlat.new()
	normal.bg_color = Color("26312d")
	normal.border_color = Color("788276")
	normal.set_border_width_all(1)
	button.add_theme_stylebox_override("normal", normal)
	var hover := normal.duplicate()
	hover.bg_color = Color("39433a")
	hover.border_color = Color("d7a977")
	button.add_theme_stylebox_override("hover", hover)
	button.add_theme_stylebox_override("pressed", hover)
	add_child(button)
	return button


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


func open_with_state(state: Dictionary) -> void:
	visible = true
	update_inventory(state)
	if quick_buttons.size() > 0:
		quick_buttons[0].grab_focus()


func update_inventory(state: Dictionary) -> void:
	inventory_state = state.duplicate(true)
	var quick: Array = inventory_state.get("quick_slots", [])
	var bag: Array = inventory_state.get("backpack", [])
	var weapons: Dictionary = inventory_state.get("weapons", {})
	var consumables: Dictionary = inventory_state.get("consumables", {})
	for index in QUICK_SLOT_COUNT:
		var item_id := str(quick[index]) if index < quick.size() else ""
		var weapon_data: Dictionary = weapons.get(item_id, {})
		var ammo_text := ""
		if not weapon_data.is_empty():
			var rarity := str(weapon_data.get("rarity", "common")).to_upper()
			ammo_text = "  %s\n%02d / %02d" % [
				rarity, int(weapon_data.get("ammo", 0)), int(weapon_data.get("reserve", 0))
			]
		elif int(consumables.get(item_id, 0)) > 0:
			ammo_text = "\nx%d" % int(consumables[item_id])
		quick_buttons[index].text = (
			"%d  %s%s" % [index + 1, item_id.replace("_", " ").to_upper(), ammo_text]
			if not item_id.is_empty() else "%d  VACIO" % (index + 1)
		)
	for index in BACKPACK_CAPACITY:
		var entry: Dictionary = bag[index] if index < bag.size() else {}
		var item_id := str(entry.get("id", ""))
		var amount := int(entry.get("amount", 0))
		backpack_buttons[index].text = (
			"%02d  %s  x%d" % [index + 1, item_id.replace("_", " ").to_upper(), amount]
			if not item_id.is_empty() else "%02d  VACIO" % (index + 1)
		)
	summary.text = "SALUD %d   /   BLINDAJE %d   /   MUNICION R %d  ·  P %d   /   MOCHILA %d/%d" % [
		int(inventory_state.get("health", 0)), int(inventory_state.get("armor", 0)),
		int(inventory_state.get("ammo_by_category", {}).get("rifle", 0)),
		int(inventory_state.get("ammo_by_category", {}).get("pistol", 0)),
		_count_occupied_bag_slots(bag), int(inventory_state.get("backpack_capacity", BACKPACK_CAPACITY))
	]
	_refresh_selection()


func _count_occupied_bag_slots(bag: Array) -> int:
	var occupied := 0
	for item: Dictionary in bag:
		if not item.is_empty():
			occupied += 1
	return occupied


func set_status(message: String) -> void:
	status.text = message


func _select_slot(index: int) -> void:
	selected_slot = index
	_refresh_selection()


func _activate_slot(index: int) -> void:
	if selected_slot >= 0 and selected_slot != index:
		action_requested.emit("swap", selected_slot, index, 0)
		selected_slot = -1
		_refresh_selection()
		return
	_select_slot(index)


func _refresh_selection() -> void:
	if not is_instance_valid(split_button):
		return
	var bag: Array = inventory_state.get("backpack", [])
	var bag_index := selected_slot - QUICK_SLOT_COUNT
	var selected: Dictionary = bag[bag_index] if bag_index >= 0 and bag_index < bag.size() else {}
	split_button.disabled = selected.is_empty() or int(selected.get("amount", 0)) < 2
	split_amount.max_value = maxi(1, int(selected.get("amount", 1)) - 1)
	drop_button.disabled = selected_slot < 0
	if selected_slot < QUICK_SLOT_COUNT:
		var item_id := _quick_slot_name(selected_slot)
		var weapon_specs: Dictionary = inventory_state.get("weapon_specs", {})
		var weapon_spec: Dictionary = weapon_specs.get(item_id, {})
		if not weapon_spec.is_empty():
			comparison.text = "%s   /   DAÑO %.0f   /   CADENCIA %.1f/s   /   CARGADOR %d" % [
				item_id.to_upper(), float(weapon_spec.get("damage", 0.0)),
				1.0 / maxf(float(weapon_spec.get("interval", 1.0)), 0.01),
				int(weapon_spec.get("capacity", 0))
			]
		elif int(inventory_state.get("consumables", {}).get(item_id, 0)) > 0:
			comparison.text = "%s   /   DISPONIBLES %d" % [
				item_id.replace("_", " ").to_upper(),
				int(inventory_state.consumables[item_id])
			]
		else:
			comparison.text = "Acceso rapido vacio."
	else:
		comparison.text = _comparison_text(selected)


func _quick_slot_name(index: int) -> String:
	var quick: Array = inventory_state.get("quick_slots", [])
	return str(quick[index]) if index >= 0 and index < quick.size() else "VACIO"


func _comparison_text(item: Dictionary) -> String:
	if item.is_empty():
		return "Selecciona un objeto para comparar sus datos."
	var stats: Dictionary = item.get("stats", {})
	return "%s   /   RAREZA %s   /   DAÑO %s   /   CADENCIA %s" % [
		str(item.get("id", "OBJETO")).replace("_", " ").to_upper(),
		str(item.get("rarity", "common")).to_upper(),
		str(stats.get("damage", "--")), str(stats.get("rate", "--"))
	]


func _drop_selected() -> void:
	if selected_slot >= 0:
		action_requested.emit("drop", selected_slot, -1, 0)


func _split_selected() -> void:
	if selected_slot >= QUICK_SLOT_COUNT:
		action_requested.emit("split", selected_slot, -1, int(split_amount.value))


func _request_swap(source_index: int, target_index: int) -> void:
	action_requested.emit("swap", source_index, target_index, 0)


func _set_auto_pickup(enabled: bool) -> void:
	auto_pickup_enabled = enabled
	var config := ConfigFile.new()
	config.set_value("inventory", "auto_pickup", enabled)
	var error := config.save("user://inventory_settings.cfg")
	if error != OK:
		push_warning("No se pudo guardar la preferencia de recogida automatica: %s" % error_string(error))
	auto_pickup_changed.emit(enabled)


func _load_auto_pickup() -> void:
	var config := ConfigFile.new()
	var error := config.load("user://inventory_settings.cfg")
	if error != OK and error != ERR_FILE_NOT_FOUND:
		push_warning("No se pudo leer la preferencia de recogida automatica: %s" % error_string(error))
	auto_pickup_enabled = bool(config.get_value("inventory", "auto_pickup", false))
