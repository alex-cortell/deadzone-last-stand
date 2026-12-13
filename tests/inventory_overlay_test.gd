extends SceneTree

var failures: Array[String] = []
var actions: Array[Array] = []
var closed := false


func _initialize() -> void:
	call_deferred("run_test")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)


func run_test() -> void:
	var overlay: InventoryOverlay = load("res://scripts/inventory_overlay.gd").new()
	root.add_child(overlay)
	overlay.action_requested.connect(_record_action)
	overlay.close_requested.connect(func(): closed = true)
	var backpack: Array[Dictionary] = []
	backpack.resize(NetworkOperator.BACKPACK_CAPACITY)
	for index in backpack.size():
		backpack[index] = {}
	backpack[0] = {
		"id": "reinforced_grip", "kind": "attachment", "amount": 3,
		"rarity": "rare", "stats": {"damage": 0, "rate": 1.05}
	}
	overlay.open_with_state({
		"quick_slots": ["rifle", "pistol", "medkit", "", ""],
		"backpack": backpack, "consumables": {"medkit": 2},
		"weapons": {"rifle": {"ammo": 24, "reserve": 48}, "pistol": {"ammo": 12, "reserve": 24}},
		"ammo_by_category": {"rifle": 48, "pistol": 24},
		"health": 70, "armor": 25, "backpack_capacity": 8
	})
	check(overlay.visible, "Opening the inventory should reveal its focused overlay.")
	check(overlay.quick_buttons[0].text.contains("RIFLE") and overlay.quick_buttons[1].text.contains("PISTOL"), "Quick slots should expose weapon names and ammunition.")
	check(overlay.quick_buttons[2].text.contains("x2"), "Consumable quantity should be visible in its quick slot.")
	check(overlay.backpack_buttons[0].text.contains("REINFORCED GRIP") and overlay.backpack_buttons[0].focus_mode == Control.FOCUS_ALL, "Backpack items should be legible and controller-focusable.")
	check(overlay.summary.text.contains("MOCHILA 1/8"), "The limited backpack capacity should report occupied slots.")
	overlay._select_slot(5)
	check(overlay.comparison.text.contains("REINFORCED GRIP"), "Selecting a backpack item should show comparison data.")
	overlay.split_amount.value = 1
	overlay._split_selected()
	overlay._activate_slot(6)
	check(actions.size() == 2 and actions[0] == ["split", 5, -1, 1] and actions[1] == ["swap", 5, 6, 0], "Split and keyboard/controller slot selection should emit authoritative actions.")
	overlay._select_slot(5)
	overlay._drop_selected()
	check(actions.size() == 3 and actions[2][0] == "drop", "Discard should emit an explicit server action.")
	overlay._request_close()
	check(closed, "The combat return control should emit its close signal.")
	overlay.queue_free()
	await process_frame
	if failures.is_empty():
		print("PASS: inventory overlay, stack actions, comparison and focus navigation")
		quit(0)
	else:
		quit(1)


func _record_action(action: String, source: int, target: int, amount: int) -> void:
	actions.append([action, source, target, amount])
