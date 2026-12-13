extends SceneTree

var issues: Array[String] = []


func _initialize() -> void:
	call_deferred("_run")


func _check(condition: bool, message: String) -> void:
	if not condition:
		issues.append(message)
		push_error(message)


func _run() -> void:
	if change_scene_to_file("res://scenes/third_person_range.tscn") != OK:
		quit(1)
		return
	for frame in 18:
		await physics_frame
	var field := current_scene
	_check(field.player.is_on_floor(), "3D character should settle on the floor")
	_check(field.arm.shape is SphereShape3D, "Third-person camera should have a collision probe")
	if DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		var screenshot := root.get_texture().get_image()
		_check(screenshot.save_png("res://docs/capturas/campo-3d.png") == OK, "Could not capture the 3D range")
	var camera_block := BoxMesh.new()
	camera_block.size = Vector3(1.0, 1.0, 0.4)
	var blocker_position: Vector3 = field.arm.to_global(Vector3(0, 0, 1.3))
	var blocker: StaticBody3D = field._add_solid(camera_block, blocker_position, null, field.GEOMETRY_LAYER)
	for frame in 4:
		await physics_frame
	_check(field.arm.get_hit_length() < field.arm.spring_length - 0.4, "A wall behind the camera should shorten the arm")
	blocker.queue_free()
	await physics_frame
	var solid: StaticBody3D = field.target_health.keys()[0]
	var origin := solid.global_position + Vector3(0, 0, 1)
	for shot in 3:
		field._fire(origin, Vector3.FORWARD)
	_check(field.hits == 1 and field.target_health.size() == 2, "Three rifle hits should disable one target")
	_check(field.ammo == 21, "Shots should consume magazine ammunition")
	field.overhead = true
	field._update_view()
	_check(field.arm.spring_length > 10.0 and not field.crosshair.visible, "Overhead view should change camera framing and aiming UI")
	if DisplayServer.get_name() != "headless":
		for frame in 4:
			await physics_frame
		await RenderingServer.frame_post_draw
		var screenshot := root.get_texture().get_image()
		_check(screenshot.save_png("res://docs/capturas/campo-3d-cenital.png") == OK, "Could not capture the overhead view")
	var escape := InputEventKey.new()
	escape.physical_keycode = KEY_ESCAPE
	escape.pressed = true
	field._unhandled_input(escape)
	await process_frame
	await process_frame
	_check(current_scene != null and current_scene.scene_file_path == "res://scenes/main_menu.tscn", "Escape should return to THE BASTION")
	if issues.is_empty():
		print("PASS: 3D body and floor, collision camera, rifle damage, overhead view, lobby return")
	quit(0 if issues.is_empty() else 1)
