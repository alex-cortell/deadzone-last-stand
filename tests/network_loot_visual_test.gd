extends SceneTree


func _initialize() -> void:
	call_deferred("capture_loot_scene")


func capture_loot_scene() -> void:
	var game = load("res://scenes/network_game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	await process_frame
	await process_frame
	game.phase = "playing"
	game.server_mode = false
	game.camera.position = Vector2(-650, -250)
	game.loot.clear()
	game.loot_rarity.clear()
	game.loot_kind.clear()
	game.loot_data.clear()
	game.loot_amount.clear()
	game.loot_visual_code.clear()
	var visual_containers := [
		["standard_chest", Vector2(-850, -550), false],
		["military_chest", Vector2(-650, -550), false],
		["legendary_chest", Vector2(-450, -550), false],
		["experimental_chest", Vector2(-850, -350), true],
		["blackout_chest", Vector2(-650, -350), false],
		["ammo_crate", Vector2(-450, -350), false],
		["medical_crate", Vector2(-850, -150), false],
		["equipment_crate", Vector2(-650, -150), false],
		["abandoned_pack", Vector2(-450, -150), false],
		["safe", Vector2(-850, 50), false],
		["airdrop", Vector2(-650, 50), false]
	]
	game.container_visuals.clear()
	for index in visual_containers.size():
		var visual: Array = visual_containers[index]
		game.container_visuals[index] = {
			"type": visual[0], "position": visual[1], "opened": visual[2]
		}
		game.container_open_progress[index] = 0.0
	game.container_open_progress[3] = 0.75
	var loot_positions := [
		Vector2(-800, -500), Vector2(-600, -500), Vector2(-400, -500),
		Vector2(-800, -300), Vector2(-600, -300), Vector2(-400, -300),
		Vector2(-800, -100), Vector2(-600, -100)
	]
	var loot_codes := [2, 3, 4, 5, 6, 7, 8, 9]
	var rarities := ["common", "uncommon", "rare", "epic", "legendary", "experimental", "rare", "uncommon"]
	for index in loot_positions.size():
		game.loot[index] = loot_positions[index]
		game.loot_visual_code[index] = loot_codes[index]
		game.loot_rarity[index] = rarities[index]
		game.loot_kind[index] = "ammo" if loot_codes[index] in [4, 5] else "sidearm"
		game.loot_amount[index] = 2 if loot_codes[index] in [7, 9] else 24
	game.queue_redraw()
	for _frame in 8:
		await process_frame
	var texture: ViewportTexture = root.get_texture()
	var image: Image = texture.get_image() if texture != null else null
	if image == null or image.get_width() != 1280 or image.get_height() != 720:
		push_error("Loot scene did not render at the expected resolution.")
		quit(1)
		return
	var output_path := ProjectSettings.globalize_path("res://docs/capturas/loot-inventory-prototype.png")
	var error := image.save_png(output_path)
	if error != OK:
		push_error("Could not save loot scene capture: %s" % error_string(error))
		quit(1)
		return
	print("Loot scene screenshot: %s" % output_path)
	var backpack: Array[Dictionary] = []
	backpack.resize(NetworkOperator.BACKPACK_CAPACITY)
	for index in backpack.size():
		backpack[index] = {}
	backpack[0] = {
		"id": "reinforced_grip", "kind": "attachment", "amount": 1,
		"rarity": "rare", "stats": {"damage": 0, "rate": 1.05}
	}
	game.inventory_overlay.open_with_state({
		"quick_slots": ["rifle", "pistol", "medkit", "armor_plate", "smoke_grenade"],
		"backpack": backpack,
		"consumables": {"medkit": 2, "armor_plate": 1, "smoke_grenade": 1},
		"weapons": {
			"rifle": {"ammo": 24, "reserve": 48, "rarity": "rare"},
			"pistol": {"ammo": 12, "reserve": 24, "rarity": "common"}
		},
		"weapon_specs": NetworkOperator.WEAPONS,
		"ammo_by_category": {"rifle": 48, "pistol": 24},
		"health": 72, "armor": 50, "backpack_capacity": 8
	})
	for _frame in 3:
		await process_frame
	var inventory_image: Image = root.get_texture().get_image()
	var inventory_path := ProjectSettings.globalize_path("res://docs/capturas/inventory-overlay-prototype.png")
	var inventory_error := inventory_image.save_png(inventory_path)
	if inventory_error != OK:
		push_error("Could not save inventory capture: %s" % error_string(inventory_error))
		quit(1)
		return
	print("Inventory screenshot: %s" % inventory_path)
	game.queue_free()
	await process_frame
	print("PASS: rendered volumetric container and loot showcase")
	quit(0)
