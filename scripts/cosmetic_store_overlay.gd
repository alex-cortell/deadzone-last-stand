extends Control
class_name CosmeticStoreOverlay

signal close_requested
signal purchase_requested(cosmetic_id: String)
signal equip_requested(cosmetic_id: String)
signal favorite_requested(cosmetic_id: String, favorite: bool)
signal save_loadout_requested(loadout_name: String, slots: Dictionary)
signal apply_loadout_requested(loadout_name: String)

const FONT_REGULAR := preload("res://assets/fonts/BarlowCondensed-Regular.ttf")
const FONT_DISPLAY := preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
const CATALOG_SCRIPT := preload("res://scripts/cosmetic_catalog.gd")
const STAGE_SCRIPT := preload("res://scripts/bastion_lobby_stage.gd")
const CATEGORY_LABELS := {
	"all": "TODAS LAS CATEGORIAS", "outfit": "OPERADOR / ATUENDO",
	"helmet": "CASCO", "mask": "MASCARA", "backpack": "MOCHILA",
	"gloves": "GUANTES", "boots": "BOTAS", "weapon_skin": "ARMA",
	"parachute": "PARACAIDAS", "contrail": "ESTELA", "gesture": "GESTO",
	"celebration": "CELEBRACION", "banner": "BANNER", "emblem": "EMBLEMA",
	"title": "TITULO"
}
const FILTER_LABELS := ["TODO", "POSEIDOS", "NO POSEIDOS", "FAVORITOS"]

var profile: Dictionary = {}
var active_tab := "store"
var selected_id := ""
var selected_category := "all"
var selected_filter := "TODO"
var selected_item: Dictionary = {}
var item_list: VBoxContainer
var category_filter: OptionButton
var ownership_filter: OptionButton
var title_label: Label
var name_label: Label
var details_label: Label
var price_label: Label
var ownership_label: Label
var status_label: Label
var buy_button: Button
var equip_button: Button
var favorite_button: Button
var loadout_name: LineEdit
var loadout_selector: OptionButton
var save_loadout_button: Button
var apply_loadout_button: Button
var preview_stage
var preview_camera_distance := 0.0
var preview_rotation := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_build_layout()


func _build_layout() -> void:
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.018, 0.026, 0.024, 0.95)
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)

	title_label = _label("ARMERIA / SCRAP", Vector2(48, 28), 35, FONT_DISPLAY, Color("f0eee3"))
	_label("BASTION QUARTERMASTER   //   CONTENIDO COSMETICO", Vector2(52, 69), 14, FONT_REGULAR, Color("d7a977"))
	var close := _button("CERRAR  /  ESC", Vector2(1072, 34), Vector2(158, 42))
	close.pressed.connect(close_requested.emit)
	var store_tab := _button("TIENDA", Vector2(445, 27), Vector2(118, 42))
	store_tab.pressed.connect(_set_tab.bind("store"))
	var locker_tab := _button("TAQUILLA", Vector2(573, 27), Vector2(128, 42))
	locker_tab.pressed.connect(_set_tab.bind("locker"))
	status_label = _label("EL SERVIDOR VALIDA SCRAP, PROPIEDAD Y EQUIPAMIENTO.", Vector2(730, 40), 14, FONT_REGULAR, Color("b8c2b5"))
	status_label.size = Vector2(320, 28)

	_panel(Rect2(42, 112, 324, 550))
	category_filter = OptionButton.new()
	category_filter.position = Vector2(58, 130)
	category_filter.size = Vector2(292, 34)
	category_filter.add_theme_font_override("font", FONT_REGULAR)
	category_filter.add_theme_font_size_override("font_size", 16)
	category_filter.add_item("TODAS LAS CATEGORIAS", 0)
	var category_index := 1
	for category in CATEGORY_LABELS:
		if category == "all":
			continue
		category_filter.add_item(str(CATEGORY_LABELS[category]), category_index)
		category_filter.set_item_metadata(category_index, str(category))
		category_index += 1
	category_filter.item_selected.connect(_on_category_selected)
	add_child(category_filter)
	ownership_filter = OptionButton.new()
	ownership_filter.position = Vector2(58, 173)
	ownership_filter.size = Vector2(292, 34)
	ownership_filter.add_theme_font_override("font", FONT_REGULAR)
	ownership_filter.add_theme_font_size_override("font_size", 16)
	for index in FILTER_LABELS.size():
		ownership_filter.add_item(FILTER_LABELS[index], index)
	ownership_filter.item_selected.connect(_on_ownership_selected)
	add_child(ownership_filter)
	var list_scroll := ScrollContainer.new()
	list_scroll.position = Vector2(57, 220)
	list_scroll.size = Vector2(294, 424)
	list_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(list_scroll)
	item_list = VBoxContainer.new()
	item_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	item_list.add_theme_constant_override("separation", 4)
	list_scroll.add_child(item_list)

	var viewport_container := SubViewportContainer.new()
	viewport_container.position = Vector2(388, 112)
	viewport_container.size = Vector2(550, 550)
	viewport_container.stretch = true
	viewport_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(viewport_container)
	var viewport := SubViewport.new()
	viewport.size = Vector2i(640, 640)
	viewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	viewport_container.add_child(viewport)
	preview_stage = STAGE_SCRIPT.new()
	preview_stage.name = "CosmeticPreviewStage"
	viewport.add_child(preview_stage)

	var inspect := _button("GIRAR", Vector2(405, 612), Vector2(88, 34))
	inspect.pressed.connect(_rotate_preview)
	var zoom_out := _button("ZOOM -", Vector2(501, 612), Vector2(88, 34))
	zoom_out.pressed.connect(_adjust_zoom.bind(1.0))
	var zoom_in := _button("ZOOM +", Vector2(597, 612), Vector2(88, 34))
	zoom_in.pressed.connect(_adjust_zoom.bind(-1.0))
	var inspect_pose := _button("INSPECCION", Vector2(693, 612), Vector2(142, 34))
	inspect_pose.pressed.connect(_inspect_preview)

	_panel(Rect2(954, 112, 284, 560))
	name_label = _label("SELECCIONA UN ARTICULO", Vector2(974, 137), 25, FONT_DISPLAY, Color("f0eee3"))
	name_label.size = Vector2(245, 58)
	name_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details_label = _label("", Vector2(974, 204), 17, FONT_REGULAR, Color("c2c7ba"))
	details_label.size = Vector2(245, 125)
	details_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	price_label = _label("", Vector2(974, 340), 21, FONT_DISPLAY, Color("d7a977"))
	ownership_label = _label("", Vector2(974, 372), 15, FONT_REGULAR, Color("9bae9e"))
	buy_button = _button("ADQUIRIR", Vector2(972, 413), Vector2(245, 44))
	buy_button.pressed.connect(_request_purchase)
	equip_button = _button("EQUIPAR", Vector2(972, 465), Vector2(245, 44))
	equip_button.pressed.connect(_request_equip)
	favorite_button = _button("MARCAR FAVORITO", Vector2(972, 517), Vector2(245, 40))
	favorite_button.pressed.connect(_request_favorite)

	_label("CONJUNTO DE CAMPO", Vector2(974, 572), 14, FONT_REGULAR, Color("d7a977"))
	loadout_name = LineEdit.new()
	loadout_name.position = Vector2(972, 596)
	loadout_name.size = Vector2(135, 32)
	loadout_name.max_length = 24
	loadout_name.placeholder_text = "NOMBRE"
	loadout_name.add_theme_font_override("font", FONT_REGULAR)
	loadout_name.add_theme_font_size_override("font_size", 15)
	add_child(loadout_name)
	save_loadout_button = _button("GUARDAR", Vector2(1114, 596), Vector2(103, 32))
	save_loadout_button.pressed.connect(_save_loadout)
	loadout_selector = OptionButton.new()
	loadout_selector.position = Vector2(972, 634)
	loadout_selector.size = Vector2(135, 30)
	loadout_selector.add_theme_font_override("font", FONT_REGULAR)
	loadout_selector.add_theme_font_size_override("font_size", 14)
	add_child(loadout_selector)
	apply_loadout_button = _button("APLICAR", Vector2(1114, 634), Vector2(103, 30))
	apply_loadout_button.pressed.connect(_apply_loadout)


func open_tab(tab: String, current_profile: Dictionary) -> void:
	active_tab = "locker" if tab == "locker" else "store"
	profile = current_profile.duplicate(true)
	visible = true
	preview_stage.apply_cosmetic_loadout(profile.get("cosmetics_equipped", {}))
	status_label.text = "SCRAP DISPONIBLE  /  %d" % int(profile.get("scrap", 0))
	title_label.text = "TAQUILLA / OPERADOR" if active_tab == "locker" else "ARMERIA / SCRAP"
	if active_tab == "locker":
		ownership_filter.select(1)
		selected_filter = "POSEIDOS"
	else:
		ownership_filter.select(0)
		selected_filter = "TODO"
	selected_category = "all"
	category_filter.select(0)
	refresh_items()
	_refresh_loadouts()
	var equipped: Dictionary = profile.get("cosmetics_equipped", {})
	selected_id = (
		"ghost_signal_outfit" if active_tab == "store"
		else str(equipped.get("outfit", "standard_outfit"))
	)
	_refresh_selected()


func refresh_profile(current_profile: Dictionary) -> void:
	profile = current_profile.duplicate(true)
	status_label.text = "SCRAP DISPONIBLE  /  %d" % int(profile.get("scrap", 0))
	refresh_items()
	_refresh_loadouts()
	_refresh_selected()


func set_status(message: String, is_error: bool = false) -> void:
	status_label.text = message
	status_label.add_theme_color_override(
		"font_color", Color("d27b5e") if is_error else Color("b8c2b5")
	)


func _set_tab(tab: String) -> void:
	open_tab(tab, profile)


func _on_category_selected(index: int) -> void:
	selected_category = "all" if index == 0 else str(category_filter.get_item_metadata(index))
	refresh_items()


func _on_ownership_selected(index: int) -> void:
	selected_filter = FILTER_LABELS[index]
	refresh_items()


func refresh_items() -> void:
	for child in item_list.get_children():
		item_list.remove_child(child)
		child.queue_free()
	var owned: Array = profile.get("cosmetics_owned", [])
	var favorites: Array = profile.get("cosmetic_favorites", [])
	for item: Dictionary in CATALOG_SCRIPT.all_items():
		var is_owned: bool = owned.has(item.id)
		if selected_category != "all" and item.slot != selected_category:
			continue
		match selected_filter:
			"POSEIDOS":
				if not is_owned:
					continue
			"NO POSEIDOS":
				if is_owned:
					continue
			"FAVORITOS":
				if not favorites.has(item.id):
					continue
		var row := _button(
			"%s   /   %s" % [str(item.name), "EN ARCHIVO" if is_owned else "%d SCRAP" % int(item.price)],
			Vector2.ZERO, Vector2(282, 30), item_list
		)
		row.custom_minimum_size.y = 30.0
		row.alignment = HORIZONTAL_ALIGNMENT_LEFT
		row.add_theme_font_size_override("font_size", 15)
		row.pressed.connect(_select_item.bind(str(item.id)))
	if item_list.get_child_count() == 0:
		var empty := Label.new()
		empty.text = "NO HAY ARTICULOS EN ESTE FILTRO."
		empty.add_theme_font_override("font", FONT_REGULAR)
		empty.add_theme_font_size_override("font_size", 16)
		empty.add_theme_color_override("font_color", Color("aeb8aa"))
		empty.custom_minimum_size = Vector2(280, 46)
		item_list.add_child(empty)


func _select_item(cosmetic_id: String) -> void:
	selected_id = cosmetic_id
	_refresh_selected()


func _refresh_selected() -> void:
	selected_item = CATALOG_SCRIPT.find_item(selected_id)
	if selected_item.is_empty():
		return
	var owned: Array = profile.get("cosmetics_owned", [])
	var equipped: Dictionary = profile.get("cosmetics_equipped", {})
	var favorites: Array = profile.get("cosmetic_favorites", [])
	var item_owned: bool = owned.has(selected_id)
	var is_equipped: bool = str(equipped.get(str(selected_item.slot), "")) == selected_id
	name_label.text = str(selected_item.name)
	details_label.text = "%s  /  %s\n\n%s" % [
		str(selected_item.collection), str(selected_item.rarity).to_upper(),
		str(selected_item.description)
	]
	price_label.text = "PRECIO / %d SCRAP" % int(selected_item.price)
	ownership_label.text = "EN TU ARCHIVO" if item_owned else "NO ADQUIRIDO"
	buy_button.visible = active_tab == "store"
	buy_button.disabled = item_owned or int(selected_item.price) <= 0 or int(profile.get("scrap", 0)) < int(selected_item.price)
	equip_button.visible = active_tab == "locker"
	equip_button.disabled = not item_owned or is_equipped
	equip_button.text = "EQUIPADO" if is_equipped else "EQUIPAR"
	favorite_button.visible = item_owned
	favorite_button.text = "QUITAR FAVORITO" if favorites.has(selected_id) else "MARCAR FAVORITO"
	preview_stage.apply_cosmetic_loadout(
		profile.get("cosmetics_equipped", {}), selected_item
	)


func _request_purchase() -> void:
	if not selected_id.is_empty() and not buy_button.disabled:
		purchase_requested.emit(selected_id)


func _request_equip() -> void:
	if not selected_id.is_empty() and not equip_button.disabled:
		equip_requested.emit(selected_id)


func _request_favorite() -> void:
	if selected_id.is_empty() or not profile.get("cosmetics_owned", []).has(selected_id):
		return
	var favorite: bool = not profile.get("cosmetic_favorites", []).has(selected_id)
	favorite_requested.emit(selected_id, favorite)


func _save_loadout() -> void:
	var name := loadout_name.text.strip_edges()
	if name.length() < 3:
		set_status("ESCRIBE UN NOMBRE DE CONJUNTO (3-24 CARACTERES).", true)
		return
	save_loadout_requested.emit(name, profile.get("cosmetics_equipped", {}).duplicate(true))


func _refresh_loadouts() -> void:
	loadout_selector.clear()
	var loadouts: Array = profile.get("cosmetic_loadouts", [])
	for index in loadouts.size():
		loadout_selector.add_item(str(loadouts[index].get("name", "CONJUNTO %02d" % (index + 1))), index)
	if not loadouts.is_empty():
		loadout_selector.select(0)
	apply_loadout_button.disabled = loadouts.is_empty()


func _apply_loadout() -> void:
	if loadout_selector.item_count > 0 and loadout_selector.selected >= 0:
		apply_loadout_requested.emit(loadout_selector.get_item_text(loadout_selector.selected))


func _rotate_preview() -> void:
	preview_rotation += PI / 3.0
	preview_stage.rotate_operator(preview_rotation)


func _adjust_zoom(amount: float) -> void:
	preview_camera_distance = clampf(preview_camera_distance + amount, -6.0, 6.0)
	preview_stage.adjust_preview_zoom(preview_camera_distance)


func _inspect_preview() -> void:
	preview_stage.set_section("ARSENAL")


func _panel(rect: Rect2) -> void:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.045, 0.06, 0.054, 0.92)
	style.border_color = Color(0.47, 0.54, 0.47, 0.38)
	style.set_border_width_all(1)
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


func _button(text: String, position: Vector2, size: Vector2, parent: Control = null) -> Button:
	var button := Button.new()
	button.text = text
	button.position = position
	button.size = size
	button.add_theme_font_override("font", FONT_DISPLAY)
	button.add_theme_font_size_override("font_size", 16)
	button.add_theme_color_override("font_color", Color("e9e7da"))
	button.add_theme_color_override("font_hover_color", Color("fff3db"))
	button.add_theme_color_override("font_disabled_color", Color("80877e"))
	for state in ["normal", "hover", "pressed", "focus", "disabled"]:
		var style := StyleBoxFlat.new()
		style.bg_color = Color(0.13, 0.17, 0.145, 0.95) if state != "disabled" else Color(0.07, 0.08, 0.075, 0.75)
		if state == "hover":
			style.bg_color = Color("3b4940")
		style.border_color = Color("d7a977") if state == "normal" else Color(0.7, 0.73, 0.67, 0.35)
		style.set_border_width_all(1)
		style.content_margin_left = 9
		style.content_margin_right = 7
		button.add_theme_stylebox_override(state, style)
	var container := parent if parent != null else self
	container.add_child(button)
	return button
