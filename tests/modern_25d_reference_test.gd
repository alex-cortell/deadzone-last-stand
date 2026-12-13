extends SceneTree

const MATERIAL_LIBRARY := preload("res://scripts/world_material_library.gd")


func _initialize() -> void:
	call_deferred("_capture_reference")


func _capture_reference() -> void:
	var reference_scene := load("res://scenes/modern_25d_reference.tscn") as PackedScene
	var scene := reference_scene.instantiate()
	root.add_child(scene)
	current_scene = scene
	var game: Node2D = scene.get_node("NetworkGame")
	game.set_physics_process(false)
	for _frame in 6:
		await process_frame
	if game.modern_view == null or game.phase != "playing" or game.actors.size() != 8:
		push_error("The 2.5D reference did not start its authoritative combat fixture.")
		quit(1)
		return
	var viewport_container := game.find_child("TACTICAL_3D_VIEW", true, false) as SubViewportContainer
	if viewport_container == null:
		push_error("The 3D viewport container is missing.")
		quit(1)
		return
	var subviewport := viewport_container.get_child(0) as SubViewport
	if subviewport.get_world_2d() == root.get_world_2d():
		push_error("The tactical viewport must isolate its 2D world from the HUD.")
		quit(1)
		return
	print("VIEWPORT_LAYOUT: %s" % JSON.stringify({
		"root_size": root.get_visible_rect().size,
		"container_rect": viewport_container.get_global_rect(),
		"subviewport_size": subviewport.size,
		"subviewport_world_2d": subviewport.get_world_2d().get_instance_id(),
		"root_world_2d": root.get_world_2d().get_instance_id(),
		"camera_viewport": game.modern_view.get_viewport().get_visible_rect().size
	}))
	var storage_cart: Node = game.modern_view.find_child("INDUSTRIAL_STORAGE_CART", true, false)
	var ammo_box: Node = game.modern_view.find_child("AMMO_BOX", true, false)
	var factory_modules: Array[Node] = game.modern_view.find_children(
		"FACTORY_FACADE_MODULE_*", "MeshInstance3D", true, false
	)
	var factory_glazing: Array[Node] = game.modern_view.find_children(
		"FACTORY_FACADE_MODULE_*_GLAZING_*", "MeshInstance3D", true, false
	)
	var factory_pbr := game.modern_view.factory_material as StandardMaterial3D
	if storage_cart == null or storage_cart.get_child_count() == 0 \
			or ammo_box == null or ammo_box.get_child_count() == 0 \
			or factory_pbr == null or factory_pbr.albedo_texture == null \
			or not factory_pbr.normal_enabled or factory_pbr.normal_texture == null \
			or factory_pbr.roughness_texture == null or factory_pbr.metallic_texture == null \
			or factory_pbr.ao_texture == null or factory_glazing.is_empty() \
			or game.modern_view.wall_occluders.is_empty() \
			or factory_modules.size() < 30:
		push_error("The reference scene is missing PBR factory materials, glazing or modules.")
		quit(1)
		return
	for material_id: String in [
		"brick", "doors", "garage", "trim", "windows", "storage_cart", "ammo_box", "concrete_floor"
	]:
		var material := MATERIAL_LIBRARY.create_material(material_id)
		if material.albedo_texture == null or material.normal_texture == null \
				or material.roughness_texture == null or material.metallic_texture == null \
				or material.ao_texture == null:
			push_error("Incomplete reusable PBR material: %s" % material_id)
			quit(1)
			return
	var glass := MATERIAL_LIBRARY.create_material("windows", Color.WHITE, true)
	if glass.transparency != BaseMaterial3D.TRANSPARENCY_ALPHA:
		push_error("The glass material must use alpha blending.")
		quit(1)
		return
	for preset: String in Modern25DView.QUALITY_LEVELS:
		await _measure_preset(game, preset)
	game.modern_view.set_graphics_quality("medium")
	game.set_physics_process(false)
	game.tracers.clear()
	for _frame in 45:
		await process_frame
	game.set_process(false)
	game.status.hide()
	game.graphics_label.hide()
	game.graphics_selector.hide()
	game.profile_button.hide()
	game.cosmetic_store_button.hide()
	game.modern_view.zone_instance.visible = false
	game.modern_view.tracer_instance.visible = false
	await process_frame
	var texture: ViewportTexture = root.get_texture()
	var image: Image = texture.get_image() if texture != null else null
	if image == null or image.get_width() != 1280 or image.get_height() != 720:
		push_error("The 2.5D reference did not render at 1280x720.")
		quit(1)
		return
	var suffix := RenderingServer.get_current_rendering_method()
	var output := ProjectSettings.globalize_path("res://docs/capturas/engine-reference-" + suffix + ".png")
	var error := image.save_png(output)
	if error != OK:
		push_error("Could not save 2.5D reference capture: %s" % error_string(error))
		quit(1)
		return
	var fixture := game.modern_view.find_child("FACTORY_CAGED_SCONCE", true, false) as MeshInstance3D
	if fixture == null:
		push_error("Missing imported industrial sconce.")
		quit(1)
		return
	var crane := game.modern_view.find_child("FACTORY_CRANE", true, false) as Node3D
	if crane == null or crane.find_child("overhead_crane_winch", true, false) == null:
		push_error("Missing imported factory crane and winch.")
		quit(1)
		return
	var camera := game.modern_view.camera as Camera3D
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.position = crane.position + Vector3(1.0, -2.45, 3.8)
	camera.look_at(crane.position + Vector3(0, -0.75, 0))
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png("res://docs/capturas/premium-fabrica-grua.png") != OK:
		push_error("Could not save the factory crane evidence.")
		quit(1)
		return
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.position = fixture.position + Vector3(1.3, 0.1, 2.2)
	camera.look_at(fixture.position + Vector3(0, -0.3, 0))
	await RenderingServer.frame_post_draw
	var fixture_output := "res://docs/capturas/engine-sconce-" + suffix + ".png"
	if root.get_texture().get_image().save_png(fixture_output) != OK:
		push_error("Could not save the factory sconce evidence.")
		quit(1)
		return
	game.blackout_active = true
	game.modern_view._sync_combat_effects()
	await RenderingServer.frame_post_draw
	var blackout_output := "res://docs/capturas/engine-sconce-blackout-" + suffix + ".png"
	if root.get_texture().get_image().save_png(blackout_output) != OK:
		push_error("Could not save the factory lighting in BLACKOUT.")
		quit(1)
		return
	var generator := game.modern_view.find_child("BLACKOUT_PORTABLE_GENERATOR", true, false) as Node3D
	if generator == null:
		push_error("Missing imported generator at the BLACKOUT objective.")
		quit(1)
		return
	camera.position = generator.position + Vector3(0.52, 1.12, -1.7)
	camera.look_at(generator.position + Vector3(0.0, 0.3, 0.0))
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png("res://docs/capturas/live-generator-reference.png") != OK:
		push_error("Could not save the generator closeup.")
		quit(1)
		return
	var shooter: NetworkOperator = game.actors[1]
	var vehicle_center := IronDistrict.UTILITY_VEHICLE.get_center()
	shooter.position = vehicle_center - Vector2(165.0, 0.0)
	shooter.facing = Vector2.RIGHT
	game.royale_world.prepare(shooter)
	await physics_frame
	var shot: Dictionary = game.royale_world.trace(shooter)
	if shot.impact != "metal":
		push_error("The reference shot did not hit the vehicle's metal collision volume.")
		quit(1)
		return
	game.modern_view.sync_from_game(game, 0.12)
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	var destination: Vector3 = shot.to
	camera.position = destination + Vector3(-3.3, 1.45, -2.35)
	camera.look_at(destination)
	game.show_shot(shooter.position, Vector2(destination.x, destination.z) / 0.025,
		shot.from.y, destination.y, 1, shot.impact, shot.normal)
	game.modern_view._sync_combat_effects()
	# Hold the transient flash for the evidence frame while shader variants warm up.
	var flash_effect: Node3D = game.modern_view.shot_effects[0]
	flash_effect.set_process(false)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if root.get_texture().get_image().save_png("res://docs/capturas/live-metal-impact.png") != OK:
		push_error("Could not save the validated metal impact closeup.")
		quit(1)
		return
	print("2.5D reference screenshot: %s" % output)
	print("PASS: live 3D presentation, modular factory, authoritative fixture, combatants and bots")
	scene.queue_free()
	await process_frame
	quit(0)


func _measure_preset(game: Node2D, preset: String) -> void:
	game.modern_view.set_graphics_quality(preset)
	for _frame in 30:
		await RenderingServer.frame_post_draw
	var frame_times_ms: Array[float] = []
	var previous_usec := Time.get_ticks_usec()
	for _frame in 120:
		await RenderingServer.frame_post_draw
		var current_usec := Time.get_ticks_usec()
		frame_times_ms.append(float(current_usec - previous_usec) / 1000.0)
		previous_usec = current_usec
	frame_times_ms.sort()
	var median_ms := frame_times_ms[frame_times_ms.size() / 2]
	var p99_ms := frame_times_ms[roundi(float(frame_times_ms.size() - 1) * 0.99)]
	print("BENCHMARK 1280x720 %s p50=%.2fms p99=%.2fms" % [preset, median_ms, p99_ms])
