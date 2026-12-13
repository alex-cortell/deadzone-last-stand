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
	var errors: Array[String] = []
	var world_environment := view.environment.environment as Environment
	if world_environment == null or world_environment.sky == null:
		errors.append("IRON DISTRICT requires its authored industrial sky environment")
	elif world_environment.ambient_light_source != Environment.AMBIENT_SOURCE_SKY:
		errors.append("IRON DISTRICT ambient lighting should be driven by the industrial sky")
	elif not world_environment.sky.sky_material is PanoramaSkyMaterial:
		errors.append("IRON DISTRICT should use its licensed industrial HDRI")
	for index in IronDistrict.REGIONS.size():
		var roof_name := "DISTRICT_ROOF_%02d" % (index + 1)
		var roof := view.get_node_or_null(roof_name) as MeshInstance3D
		if roof == null or roof.mesh == null:
			errors.append("Missing modeled roof for district region %d" % (index + 1))
	if view.find_child("CONTROL_PANEL", true, false) != null:
		errors.append("The flat cyan placeholder control panel is still present")
	for model_name in [
		"FACTORY_CONTROL_CABINET", "FACTORY_CRANE",
		"FACTORY_COMPRESSOR", "FACTORY_BACKUP_GENERATOR"
	]:
		var model: Node = view.find_child(model_name, true, false)
		if model == null or model.find_children("*", "MeshInstance3D", true, false).is_empty():
			errors.append("Missing imported industrial model: %s" % model_name)
	for detail_name in [
		"SUBSTATION_TRANSFORMER_01_TANK", "SUBSTATION_TRANSFORMER_02_TANK",
		"WAREHOUSE_RACK_01_POST_01", "WAREHOUSE_RACK_02_POST_01",
		"OFFICE_WORKSTATION_01_01_DESK", "OFFICE_WORKSTATION_01_02_DESK",
		"OFFICE_WORKSTATION_02_01_DESK", "OFFICE_WORKSTATION_02_02_DESK",
	]:
		if view.find_child(detail_name, true, false) == null:
			errors.append("Missing regional environment detail: %s" % detail_name)
	for road_name in [
		"FACTORY_ACCESS_PAVEMENT", "SUBSTATION_ACCESS_PAVEMENT",
		"WAREHOUSE_ACCESS_PAVEMENT", "OFFICE_ACCESS_PAVEMENT"
	]:
		if view.find_child(road_name, true, false) == null:
			errors.append("Missing surfaced POI route: %s" % road_name)
	if errors.is_empty():
		var factory_roof := view.get_node("DISTRICT_ROOF_01") as MeshInstance3D
		var interior_target := factory_roof.global_position + Vector3.DOWN * 5.0
		view.camera.global_position = interior_target + Vector3.UP * 11.0
		view._update_wall_cutaways(interior_target)
		if factory_roof.visible:
			errors.append("The factory roof should cut away between the camera and interior target")
		var exterior_target := interior_target + Vector3(0.0, 0.0, 12.0)
		view.camera.global_position = exterior_target + Vector3.UP
		view._update_wall_cutaways(exterior_target)
		if not factory_roof.visible:
			errors.append("The factory roof should remain visible from outside the building")
	game.queue_free()
	await process_frame
	if not errors.is_empty():
		for message in errors:
			push_error(message)
		quit(1)
		return
	print("PASS: IRON DISTRICT architecture, utility, and roof cutaways")
	quit(0)
