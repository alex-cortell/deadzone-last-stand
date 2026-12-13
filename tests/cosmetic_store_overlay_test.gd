extends SceneTree

const STORE_SCRIPT := preload("res://scripts/cosmetic_store_overlay.gd")

var failures: Array[String] = []
var overlay
var requested_purchase := ""
var requested_equip := ""
var requested_favorite := ""
var requested_loadout := ""
var requested_apply := ""
var closed := false


func _initialize() -> void:
	call_deferred("run_test")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)


func run_test() -> void:
	overlay = STORE_SCRIPT.new()
	root.add_child(overlay)
	for control: Button in [
		overlay.buy_button, overlay.equip_button, overlay.favorite_button,
		overlay.save_loadout_button, overlay.apply_loadout_button,
	]:
		check(control.is_inside_tree(), "Shop action is missing from the interface: " + control.text)
	check(overlay.loadout_selector.is_inside_tree(), "Saved loadout selector is missing from the shop")
	await process_frame
	await process_frame
	overlay.purchase_requested.connect(func(item_id: String): requested_purchase = item_id)
	overlay.equip_requested.connect(func(item_id: String): requested_equip = item_id)
	overlay.favorite_requested.connect(func(item_id: String, _favorite: bool): requested_favorite = item_id)
	overlay.save_loadout_requested.connect(func(name: String, _slots: Dictionary): requested_loadout = name)
	overlay.apply_loadout_requested.connect(func(name: String): requested_apply = name)
	overlay.close_requested.connect(func(): closed = true)
	var profile := {
		"player_id": "12345678-1234-4234-8234-123456789abc", "scrap": 150,
		"cosmetics_owned": ["standard_outfit", "standard_parachute", "standard_gloves", "standard_boots", "relay_title"],
		"cosmetics_equipped": {
			"outfit": "standard_outfit", "helmet": "standard_helmet", "mask": "standard_mask",
			"backpack": "standard_backpack", "gloves": "standard_gloves", "boots": "standard_boots",
			"weapon_skin": "standard_weapon", "parachute": "standard_parachute",
			"contrail": "standard_contrail", "gesture": "standard_gesture",
			"celebration": "standard_celebration", "banner": "standard_banner",
			"emblem": "standard_emblem", "title": "standard_title"
		},
		"cosmetic_favorites": [], "cosmetic_loadouts": [{"name": "FIELD STANDARD", "slots": {}}]
	}
	overlay.open_tab("store", profile)
	check(overlay.visible and overlay.selected_id == "ghost_signal_outfit", "Store tab did not open on its featured item")
	check(not overlay.buy_button.disabled, "Affordable owned-currency item was not actionable")
	overlay.buy_button.pressed.emit()
	check(requested_purchase == "ghost_signal_outfit", "Store purchase button did not emit the selected item ID")
	check(overlay.preview_stage.loadout_style == "ghost_signal", "3D preview did not apply the selected collection look")
	if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://docs/capturas/live-tienda.png") == OK, "Could not capture the shared store operator")
	overlay._select_item("relay_backpack")
	var backpack: MeshInstance3D = overlay.preview_stage.field_operator.equipment.backpack
	var base_scale: Vector3 = backpack.get_meta("base_scale")
	check(backpack.is_visible_in_tree() and backpack.scale.length() > base_scale.length(), "Shared backpack preview did not apply the selected model variation")
	overlay._select_item("ghost_signal_parachute")
	check(overlay.preview_stage.parachute_preview.visible and overlay.preview_stage.parachute_preview.current_id == "ghost_signal_parachute", "The selected parachute was not shown")
	check(overlay.preview_stage.equipped_cosmetics.get("parachute") == "standard_parachute", "Preview changed equipped parachute without a server action")
	if "--capture" in OS.get_cmdline_user_args() and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var screenshot := root.get_texture().get_image()
		check(screenshot.save_png("res://docs/capturas/taquilla-paracaidas.png") == OK, "Could not capture the 3D canopy preview")
	overlay._on_category_selected(1)
	await process_frame
	check(overlay.item_list.get_child_count() == 4, "Category filter did not restrict the catalog to outfits")
	overlay.open_tab("locker", profile)
	await process_frame
	check(overlay.selected_id == "standard_outfit" and overlay.equip_button.disabled, "Locker did not show the owned equipped outfit")
	overlay._on_ownership_selected(3)
	await process_frame
	check(
		overlay.item_list.get_child_count() == 1
		and overlay.item_list.get_child(0) is Label
		and overlay.item_list.get_child(0).text == "NO HAY ARTICULOS EN ESTE FILTRO.",
		"Favorites filter did not show an empty state"
	)
	overlay._select_item("standard_outfit")
	overlay.favorite_button.pressed.emit()
	check(requested_favorite == "standard_outfit", "Favorite action did not emit the owned item")
	overlay._select_item("ghost_signal_outfit")
	check(overlay.equip_button.disabled, "Locker allowed equipping a cosmetic not owned by the profile")
	overlay._select_item("relay_title")
	check(not overlay.equip_button.disabled, "Locker did not offer to equip a separately owned item")
	overlay.equip_button.pressed.emit()
	check(requested_equip == "relay_title", "Locker equip button did not emit its cosmetic ID")
	overlay.loadout_name.text = "TEST SET"
	overlay.save_loadout_button.pressed.emit()
	check(requested_loadout == "TEST SET", "Saved loadout action did not emit its name")
	overlay.loadout_selector.select(0)
	overlay.apply_loadout_button.pressed.emit()
	check(requested_apply == "FIELD STANDARD", "Saved loadout selection did not emit its name")
	overlay._rotate_preview()
	overlay._adjust_zoom(-1.0)
	check(is_equal_approx(overlay.preview_stage.preview_rotation, PI / 3.0), "3D operator rotation control failed")
	check(is_equal_approx(overlay.preview_stage.camera.position.z, overlay.preview_stage.camera_home.z - 1.0), "3D preview zoom control failed")
	var close_button: Button
	for control in overlay.get_children():
		if control is Button and control.text == "CERRAR  /  ESC":
			close_button = control
			break
	check(close_button != null, "Close button is missing from the shop")
	if close_button != null:
		close_button.pressed.emit()
	check(closed, "Store close action was not connected")
	overlay.queue_free()
	await process_frame
	if failures.is_empty():
		print("PASS: store catalog, category/ownership filters, 3D preview and locker actions")
		quit(0)
	else:
		quit(1)
