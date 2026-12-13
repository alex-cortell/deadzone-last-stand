extends SceneTree

var failures: Array[String] = []
var menu


func _initialize() -> void:
	call_deferred("run_test")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)


func run_test() -> void:
	var error := change_scene_to_file("res://scenes/main_menu.tscn")
	if error != OK:
		push_error("Could not load Bastion lobby scene: %s" % error_string(error))
		quit(1)
		return
	await process_frame
	await process_frame
	menu = current_scene
	var initial_style: String = menu.selected_style
	var initial_weapon: String = menu.selected_weapon
	var initial_mask: bool = menu.mask_enabled
	check(menu.stage != null, "3D Bastion stage was not created")
	if menu.stage == null:
		quit(1)
		return
	check(menu.stage.camera.current, "Cinematic 3D camera is not active")
	check(menu.stage.operator_root != null and menu.stage.operator_weapon != null, "Full operator or selected weapon is missing")
	check(
		menu.stage.operator_helmet.visible == menu.helmet_enabled
		and menu.stage.operator_mask.visible == menu.mask_enabled
		and menu.stage.operator_backpack.visible == menu.backpack_enabled,
		"Operator loadout does not match local preview settings"
	)
	check(menu.stage.find_children("*", "MeshInstance3D", true, false).size() > 200, "Hangar does not contain enough 3D environment geometry")
	check(menu.stage.find_children("*", "GPUParticles3D", true, false).size() >= 3, "Ambient smoke and dust particles are missing")
	check(menu.section_buttons.size() == 10, "Primary and secondary navigation is incomplete")
	menu._select_section("JUGAR", false)
	await process_frame
	var play_actions: Array[Button] = menu.section_action_buttons
	check(play_actions.size() == 1 and play_actions[0].text == "BATTLE ROYALE 3D", "Play must expose only Battle Royale 3D")
	for action: Button in play_actions:
		print("Lobby action: %s / rect=%s / visible=%s / disabled=%s / modulate=%s" % [
			action.text, action.get_global_rect(), action.is_visible_in_tree(), action.disabled, action.modulate
		])

	menu._select_section("TAQUILLA", false)
	menu._set_style("recon_preview")
	check(menu.stage.loadout_style == "iron_recon", "Locker preview did not update the operator")
	menu._toggle_equipment("mask")
	check(menu.stage.operator_mask.visible != initial_mask, "Locker accessory toggle did not immediately update the operator")
	var persisted_preview := ConfigFile.new()
	var load_error: Error = persisted_preview.load("user://bastion_preview.cfg")
	check(load_error == OK, "Locker preview settings were not persisted")
	if load_error == OK:
		check(
			bool(persisted_preview.get_value("preview", "mask", initial_mask)) != initial_mask,
			"Accessory preference was not saved to the local preview file"
		)
	menu._toggle_equipment("mask")
	menu._select_section("ARSENAL", false)
	menu._set_weapon("pistol")
	check(menu.stage.selected_weapon == "pistol", "Arsenal selection did not update the operator weapon")
	if DisplayServer.get_name() != "headless":
		await create_timer(0.65).timeout
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://docs/capturas/bastion-arsenal-importado.png") == OK, "Could not capture the pistol")
		menu._set_weapon("rifle")
		await create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://docs/capturas/bastion-arsenal-rifle.png") == OK, "Could not capture the rifle")
	menu._set_weapon(initial_weapon)
	menu._set_style(initial_style)
	menu._select_section("CONFIGURACIÓN", false)
	menu._toggle_motion()
	check(not menu.stage.is_processing(), "Camera motion setting did not disable cinematic movement")
	menu._toggle_motion()
	check(menu.stage.is_processing(), "Camera motion setting did not restore cinematic movement")
	menu._select_section("JUGAR", false)
	await process_frame

	for frame in range(90):
		await process_frame
		await create_timer(0.016).timeout
	if DisplayServer.get_name() == "headless":
		print("SKIP: lobby screenshot capture is unavailable on the headless renderer")
	else:
		var viewport_texture := root.get_texture()
		var image: Image = viewport_texture.get_image() if viewport_texture != null else null
		if image == null:
			check(false, "Lobby viewport did not produce a screenshot texture")
			quit(1)
			return
		check(image.get_width() >= 1280 and image.get_height() >= 720, "Lobby screenshot has unexpected dimensions")
		var output_path := ProjectSettings.globalize_path("res://docs/capturas/the-bastion-lobby.png")
		var save_error := image.save_png(output_path)
		check(save_error == OK, "Could not save rendered lobby screenshot: %s" % error_string(save_error))
		if save_error == OK:
			var variance := _sample_image_variance(image)
			check(variance > 0.006, "Rendered lobby screenshot appears blank or uniformly dark")
			print("Bastion lobby screenshot: %s (sample variance %.3f)" % [output_path, variance])
	menu.queue_free()
	await process_frame
	if failures.is_empty():
		print("PASS: Bastion 3D stage, operator loadout, section navigation and rendered capture")
		quit(0)
	else:
		quit(1)


func _sample_image_variance(image: Image) -> float:
	var samples := PackedFloat32Array()
	for y in range(0, image.get_height(), 24):
		for x in range(0, image.get_width(), 24):
			var color := image.get_pixel(x, y)
			samples.append((color.r + color.g + color.b) / 3.0)
	if samples.is_empty():
		return 0.0
	var mean := 0.0
	for value in samples:
		mean += value
	mean /= float(samples.size())
	var variance := 0.0
	for value in samples:
		variance += pow(value - mean, 2.0)
	return variance / float(samples.size())
