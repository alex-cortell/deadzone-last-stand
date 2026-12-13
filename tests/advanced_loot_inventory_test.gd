extends SceneTree

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("run_test")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)


func run_test() -> void:
	var game = load("res://scenes/network_game.tscn").instantiate()
	root.add_child(game)
	current_scene = game
	game.set_physics_process(false)
	game.server_mode = true
	game.participants.assign([10, 20])
	game.start_round()
	game.phase = "playing"
	var actor: NetworkOperator = game.actors[10]
	var other: NetworkOperator = game.actors[20]
	var physics := preload("res://scripts/royale_physics.gd")
	var obstacles := physics.obstacle_bounds(true)
	for placed: Dictionary in game.containers.values():
		var point := Vector2(placed.position)
		var approach := point + Vector2.DOWN * 42.0
		for obstacle: AABB in obstacles:
			var footprint := Rect2(Vector2(obstacle.position.x, obstacle.position.z),
				Vector2(obstacle.size.x, obstacle.size.z)).grow(0.55)
			check(not footprint.has_point(point * physics.SCALE), "A container must clear walls and cover")
			check(not footprint.has_point(approach * physics.SCALE), "A player needs room to stand in front of the container")
		check(physics.can_reach(approach, 0.0, point, true),
			"Every container needs a reachable approach in front")
	var container: Dictionary = game.containers[0]
	actor.position = container.position
	other.position = container.position
	var initial_loot_count: int = game.loot.size()
	check(game.open_nearby_container(actor), "A nearby closed container should open.")
	var opened_loot_count: int = game.loot.size()
	check(opened_loot_count > initial_loot_count, "Opening a container should generate server-side contents.")
	check(not game.open_nearby_container(other), "A second simultaneous interaction must not reopen an opened container.")
	check(game.loot.size() == opened_loot_count, "Concurrent container requests must not duplicate contents.")
	check(game.containers[0].opened and game.containers[0].loot_generated, "The server should persist the container's opened state.")

	var opened_item := -1
	for item_id in game.loot:
		if int(game.loot_data.get(item_id, {}).get("source_container", -1)) == 0:
			opened_item = int(item_id)
			break
	check(opened_item >= 0, "Generated loot must retain the authoritative source chest ID.")
	var packed: PackedInt32Array = game.pack_loot_metadata()
	var packed_source := -1
	for offset in range(0, packed.size(), 4):
		if packed[offset] == opened_item:
			packed_source = (packed[offset + 2] >> game.LOOT_TYPE_BITS) - 1
			break
	check(packed_source == 0, "Chest provenance must fit in the existing loot entry.")
	game.container_visuals[0] = game.containers[0].duplicate()
	game.container_open_progress[0] = 0.2
	game.modern_view._sync_containers()
	game.modern_view._sync_loot()
	check(not game.modern_view.loot_nodes.has(opened_item), "Loot visuals must wait for the chest release cue.")
	game.container_open_progress[0] = 0.9
	game.modern_view._sync_containers()
	game.modern_view._sync_loot()
	check(game.modern_view.loot_nodes.has(opened_item), "Loot visuals must appear after the chest release cue.")

	var source := Vector2(-980, -220)
	var legal := physics.loot_position(Vector2(-980, -279), source, false)
	check(legal.y > -236.0 and physics.can_reach(source, 0.0, legal, false),
		"Discarding next to a factory wall should keep loot reachable from the source side.")
	var edge := physics.loot_position(Vector2(1300, 1000), Vector2.INF, false)
	check(IronDistrict.BOUNDS.grow(-13.0).has_point(edge), "An out-of-bounds loot position must be moved inside the district.")
	game.loot.clear()
	game.loot_data.clear()
	game.loot_rarity.clear()
	game.loot_kind.clear()
	actor.position = Vector2(700, 0)
	other.position = Vector2(700, 0)
	var shared_id: int = game.spawn_world_item(actor.position, {
		"id": "laser_sight", "kind": "attachment", "amount": 1, "rarity": "rare",
		"stats": {"damage": 0, "rate": 1.05}
	})
	check(game.pick_up_weapon(actor), "A valid ground item should be collected.")
	check(not game.loot.has(shared_id) and actor.backpack[0].id == "laser_sight", "Collected loot should transfer into the server inventory exactly once.")
	check(not game.pick_up_weapon(other), "A second player must not collect the same consumed item.")
	check(game._store_loot_item(other, {"id": "pistol_ammo", "kind": "ammo", "category": "pistol", "amount": 12}, "common"), "Ammo for an unowned weapon should be storable.")
	check(not other.inventory.has("pistol") and other.ammo_by_category.pistol == 12, "Unowned-weapon ammunition must not create a ghost weapon.")
	check(game._store_loot_item(other, {"id": "pistol", "kind": "weapon", "ammo": 12, "reserve": 24}, "rare"), "A weapon should be collectible after its ammunition.")
	check(other.inventory.has("pistol") and other.inventory.pistol.reserve == 24, "Acquiring a weapon should preserve its previously collected category reserve.")

	var near := int(game.spawn_world_item(actor.position, {"id": "pistol", "kind": "weapon"}))
	var useful := int(game.spawn_world_item(actor.position + Vector2(25, 0), {
		"id": "rifle_ammo", "kind": "ammo", "category": "rifle", "amount": 8
	}))
	actor.reserve = 0
	check(game.pick_up_weapon(actor, false, useful), "An interaction targeting useful ammo should collect it even with closer loot.")
	check(game.loot.has(near) and not game.loot.has(useful) and actor.reserve == 8,
		"Targeted pickup must consume only the chosen item.")
	check(not game.pick_up_weapon(actor, false, useful) and game.loot.has(near),
		"An expired target must never fall back to another item.")
	game._remove_world_loot(near)

	actor.backpack[1] = {"id": "rifle_ammo", "kind": "ammo", "amount": 5, "rarity": "common"}
	check(game._split_backpack_stack(actor, NetworkOperator.QUICK_SLOT_COUNT + 1, 2), "A stack should split into an empty backpack slot.")
	check(actor.backpack[1].amount == 3 and actor.backpack[2].amount == 2, "Split quantities should conserve the original stack.")
	check(game._swap_inventory_slots(actor, 5, 6), "Backpack items should swap positions.")
	check(actor.backpack[0].id == "rifle_ammo" and actor.backpack[1].id == "laser_sight" and actor.backpack[2].amount == 2, "Backpack swaps should preserve item identities and split quantities.")
	check(game._drop_inventory_slot(actor, 6), "A backpack item should be droppable.")
	check(actor.backpack[1].is_empty() and game.loot.size() == 1, "Dropping should move the item back into the shared world without copying it.")

	actor.backpack.fill({})
	for index in NetworkOperator.BACKPACK_CAPACITY:
		actor.backpack[index] = {"id": "gear_%d" % index, "kind": "attachment", "amount": 1}
	var blocked_id: int = game.spawn_world_item(actor.position, {
		"id": "optic", "kind": "attachment", "amount": 1, "rarity": "uncommon"
	})
	check(not game.pick_up_weapon(actor) and game.loot.has(blocked_id), "A full backpack must reject pickup without consuming the world item.")
	actor.backpack.fill({})

	check(game._store_loot_item(actor, {"id": "armor_plate", "kind": "armor", "amount": 2}, "rare"), "Armor plates should enter a quick slot.")
	var armor_slot: int = actor.quick_slots.find("armor_plate")
	check(armor_slot >= 0 and actor.consumables.armor_plate == 2, "Armor plate quantity should remain available for use.")
	check(game.use_quick_slot(actor, armor_slot) and actor.armor == 25, "Using an armor plate should restore armor authoritatively.")
	check(actor.consumables.armor_plate == 1, "Using a plate should consume exactly one item.")
	check(game._swap_inventory_slots(actor, armor_slot, 4), "Quick slots should be reorderable.")
	check(actor.quick_slots[4] == "armor_plate", "Quick-slot swaps should update the selected item.")
	actor.backpack[0] = {"id": "medkit", "kind": "consumable", "amount": 2, "rarity": "common"}
	check(game._swap_inventory_slots(actor, 5, 1), "A consumable should move from the backpack into an empty quick slot.")
	check(actor.quick_slots[1] == "medkit" and actor.backpack[0].is_empty(), "Moving a consumable to a quick slot should transfer, not copy, its stack.")
	check(game._swap_inventory_slots(actor, 1, 5), "A quick-slot consumable should move back into an empty backpack slot.")
	check(actor.backpack[0].id == "medkit" and actor.consumables.medkit == 0, "Moving the stack back should remove it from quick-use state.")
	check(game._store_loot_item(actor, {"id": "smoke_grenade", "kind": "consumable", "amount": 1}, "common"), "Tactical equipment should enter the quick inventory.")
	var smoke_slot: int = actor.quick_slots.find("smoke_grenade")
	check(game.use_quick_slot(actor, smoke_slot), "A smoke grenade should deploy from its quick slot.")
	check(game.smoke_clouds.size() == 1 and game.pack_smoke_metadata().size() == 3, "Smoke deployment should create synchronized, time-limited cover.")

	actor.position = Vector2(600, 0)
	other.position = Vector2(700, 0)
	actor.collision_layer = 2
	other.collision_layer = 2
	actor.deployment_state = "landed"
	other.deployment_state = "landed"
	other.armor = 25
	game.royale_world.prepare(actor)
	game.royale_world.prepare(other)
	await physics_frame
	game.server_fire(actor, 10)
	check(
		other.armor == 0 and is_equal_approx(other.health, 91.0),
		"Armor should absorb damage before health (armor=%d health=%.1f)." % [other.armor, other.health]
	)

	var inventory_before_death: int = game.loot.size()
	game.record_elimination(20, 10)
	var drops_after_death: int = game.loot.size()
	check(other.dropped_inventory and drops_after_death > inventory_before_death, "Elimination should drop the defeated operator's equipment.")
	game.record_elimination(20, 10)
	check(game.loot.size() == drops_after_death, "Repeated elimination handling must not duplicate a player's drops.")

	for index in range(24):
		game.spawn_world_item(Vector2(650 + index, 100), {
			"id": "attachment_%d" % index, "kind": "attachment", "amount": 1, "rarity": "common"
		})
	var chunks: Array[Dictionary] = game.snapshot_chunks(game.make_snapshot())
	for chunk: Dictionary in chunks:
		check(var_to_bytes(chunk).size() <= game.MAX_SNAPSHOT_CHUNK_BYTES, "Loot or player snapshot exceeded the MTU payload budget.")
	var header: Dictionary = chunks[0]
	check(header.containers_meta.size() == game.containers.size() * 5, "All container states should be included in the world snapshot.")
	check(header.smoke_meta.size() == 3, "Active smoke cover should serialize compactly.")
	for slot in actor.backpack.size():
		actor.backpack[slot] = {
			"id": "attachment_%d" % slot, "kind": "attachment", "amount": slot + 1,
			"rarity": "experimental", "stats": {"damage": 1.0, "rate": 1.05}
		}
	var private_chunks: Array[Dictionary] = game.inventory_snapshot_chunks(actor)
	check(private_chunks.size() > 1, "A filled attachment backpack must be fragmented.")
	for chunk: Dictionary in private_chunks:
		check(var_to_bytes(chunk).size() <= game.MAX_SNAPSHOT_CHUNK_BYTES, "Private inventory fragment exceeded the MTU payload budget.")
	chunks.append_array(private_chunks)
	chunks.append({"result": {}})
	var reassembled := {}
	for index in range(chunks.size() - 1, -1, -1):
		var completed: Dictionary = game.collect_snapshot_chunk(1, index, chunks.size(), chunks[index])
		if not completed.is_empty():
			reassembled = completed
	check(reassembled.get("loot", {}).size() == game.loot.size(), "Loot fragments should reassemble without losing world items.")
	check(reassembled.get("loot_meta", PackedInt32Array()).size() == game.loot.size() * 4, "Loot metadata should retain each item's type, rarity, and quantity.")
	var private_state: Dictionary = reassembled.get("inventory_state", {})
	check(private_state.get("quick_slots", []).size() == NetworkOperator.QUICK_SLOT_COUNT, "The authenticated player's inventory should sync as a personalized fragment.")
	check(private_state.get("backpack", []) == actor.backpack, "All private backpack entries should reassemble in slot order.")
	check(private_state.get("weapon_specs", {}) == NetworkOperator.WEAPONS, "The UI should recover weapon specs locally.")

	# Validate the rendered payload independently from the authoritative pickup coordinates.
	game.loot.clear()
	game.modern_view._sync_loot()
	var drop_point := Vector2(-810, 10)
	var dropped: int = game.spawn_world_item(drop_point, {"id": "rifle", "kind": "weapon"})
	for index in 18:
		game.spawn_world_item(drop_point + Vector2(30 + index, 0), {"id": "medkit", "kind": "consumable"})
	game.modern_view._sync_loot()
	var visual: Node3D = game.modern_view.loot_nodes[dropped]
	var payload := visual.get_node("LootDrop") as RigidBody3D
	check(game.modern_view.falling_loot.size() == game.modern_view.MAX_FALLING_LOOT,
		"The visual simulation must cap active loot bodies.")
	await create_timer(1.85).timeout
	check(payload.freeze and absf(payload.position.y) <= 0.06 and game.modern_view.falling_loot.is_empty(),
		"Visual loot should collide with the floor, rest, and release its active body slot.")
	check(physics.ground_point(payload.global_position).is_equal_approx(game.loot[dropped]),
		"The visual drop must remain aligned with the authoritative pickup position.")

	game.blackout_door_locked = true
	for container_id in game.containers:
		var placed: Dictionary = game.containers[container_id]
		if not placed.opened:
			actor.position = Vector2(placed.position) + Vector2.DOWN * 42.0
			check(game.open_nearby_container(actor, container_id),
				"Every placed container should open from its approach during BLACKOUT.")

	game.queue_free()
	await process_frame
	if failures.is_empty():
		print("PASS: containers, authoritative inventory, drops, and loot snapshot fragments")
		quit(0)
	else:
		quit(1)
