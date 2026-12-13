extends SceneTree


func _initialize() -> void:
	run.call_deferred()


func run() -> void:
	var game = load("res://scenes/network_game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_process(false)
	game.set_physics_process(false)
	var view = game.modern_view
	var compressor := view.find_child("COMPRESSOR_MODEL", true, false) as Node3D
	if compressor == null or compressor.find_children("*", "MeshInstance3D", true, false).is_empty():
		fail("The factory compressor model should be imported into the scene.")
		return
	var pipe_groups := 0
	var barrels := 0
	for child: Node in view.get_children():
		pipe_groups += int(str(child.name).begins_with("FACTORY_PIPE_RACK"))
		barrels += int(str(child.name).begins_with("LOADING_BAY_BARREL"))
	if pipe_groups != 3 or barrels != 6:
		fail("The factory should include imported pipework and loading-bay drums.")
		return
	var count := 0
	var transforms: Array[Array] = view._foliage_transforms()
	for group in view.foliage.size():
		var patch: MultiMeshInstance3D = view.foliage[group]
		if patch.multimesh.mesh is SphereMesh or patch.multimesh.instance_count == 0:
			fail("Vegetation must use nonempty imported meshes.")
			return
		if patch.multimesh.instance_count != transforms[group].size():
			fail("Vegetation instance count should match the placement plan.")
			return
		for transform: Transform3D in transforms[group]:
			var position := transform.origin
			if absf(position.z) < 3.2 or not view._foliage_position_clear(Vector2(position.x, position.z) / view.MAP_SCALE):
				fail("Vegetation should not occupy the road, structures or collision volumes: %s" % position)
				return
			count += 1
	if view.foliage.size() != 3 or count < 30:
		fail("The roadside should contain all three vegetation groups.")
		return
	view.set_graphics_quality("low")
	for patch: MultiMeshInstance3D in view.foliage:
		if patch.multimesh.visible_instance_count >= patch.multimesh.instance_count:
			fail("Low quality should reduce vegetation instances.")
			return
	view.set_graphics_quality("ultra")
	for patch: MultiMeshInstance3D in view.foliage:
		if patch.multimesh.visible_instance_count != patch.multimesh.instance_count:
			fail("Ultra quality should show all vegetation instances.")
			return
	game.queue_free()
	await process_frame
	print("PASS: %d vegetation instances clear of the road and district structures" % count)
	quit(0)


func fail(message: String) -> void:
	push_error(message)
	quit(1)
