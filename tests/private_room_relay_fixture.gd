extends SceneTree

const RELAY := preload("res://scripts/private_room_relay.gd")


func _initialize() -> void:
	var relay := RELAY.new()
	if relay.start_private("127.0.0.1", PackedStringArray(["100.64.0.2"]), 19090) != ERR_INVALID_PARAMETER:
		relay.free()
		push_error("Private relay accepted a non-tailnet bind.")
		quit(1)
		return
	var permitted := not "--deny-local" in OS.get_cmdline_user_args()
	var invitees := PackedStringArray(["127.0.0.1" if permitted else "127.0.0.2"])
	if relay.listen("127.0.0.1", invitees, 19091, 19090) != OK:
		relay.free()
		push_error("Could not start relay on test loopback port.")
		quit(1)
		return
	root.add_child.call_deferred(relay)
	print("Private room relay test listening")
