extends Node
## Owns the optional local dedicated process started by the public play action.

const PORT := 19090
const LEASE_PREFIX := "user://local-match-"
const HEARTBEAT_INTERVAL := 1.0
const LEASE_TIMEOUT := 9

var child_pid := -1
var lease := ""
var heartbeat_left := 0.0
var lan_relay: Node


func _ready() -> void:
	set_process(false)


func ensure_server() -> Dictionary:
	if OS.has_feature("web") or "--web-client" in OS.get_cmdline_user_args():
		return {"ready": true, "managed": false}
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--connect=") or argument.begins_with("--secure-room="):
			return {"ready": true, "managed": false}
	if child_pid > 0 and OS.is_process_running(child_pid) and FileAccess.file_exists(lease + ".ready"):
		return {"ready": true, "managed": true}
	_remove_lease()
	var probe := PacketPeerUDP.new()
	var result := probe.bind(PORT, "127.0.0.1")
	probe.close()
	if result == ERR_ALREADY_IN_USE or result == ERR_CANT_CREATE:
		return {"ready": true, "managed": false}
	if result != OK:
		return {"ready": false, "error": error_string(result)}

	lease = "%s%d-%d" % [LEASE_PREFIX, OS.get_process_id(), Time.get_ticks_usec()]
	if not _refresh_lease():
		_remove_lease()
		return {"ready": false, "error": "No se pudo escribir la sesión local."}
	var arguments := PackedStringArray(["--headless"])
	if OS.has_feature("editor"):
		arguments.append_array(["--path", ProjectSettings.globalize_path("res://")])
	arguments.append_array(["--", "--server", "--match-lease=" + lease])
	for argument: String in OS.get_cmdline_user_args():
		if argument.begins_with("--profile-db=") or argument.begins_with("--pending-rewards-dir="):
			arguments.append(argument)
	child_pid = OS.create_instance(arguments)
	if child_pid <= 0:
		_remove_lease()
		return {"ready": false, "error": "No se pudo iniciar el servidor local."}
	set_process(true)
	var deadline := Time.get_ticks_msec() + 5500
	while Time.get_ticks_msec() < deadline and OS.is_process_running(child_pid):
		if FileAccess.file_exists(lease + ".ready"):
			return {"ready": true, "managed": true}
		await get_tree().create_timer(0.10).timeout
	_remove_lease()
	set_process(false)
	return {"ready": false, "error": "El servidor local no respondió."}


func start_lan(address: String) -> Error:
	stop_lan()
	var relay := preload("res://scripts/private_room_relay.gd").new()
	var error := relay.start_lan(address, PORT)
	if error != OK:
		relay.free()
		return error
	lan_relay = relay
	add_child(relay)
	return OK


func stop_lan() -> void:
	if is_instance_valid(lan_relay):
		lan_relay.free()
	lan_relay = null


func _refresh_lease() -> bool:
	var file := FileAccess.open(lease, FileAccess.WRITE)
	if file == null:
		return false
	file.store_string("DEADZONE")
	file.close()
	return true


func _process(delta: float) -> void:
	heartbeat_left -= delta
	if heartbeat_left <= 0.0:
		heartbeat_left = HEARTBEAT_INTERVAL
		_refresh_lease()


func _remove_lease() -> void:
	if not lease.is_empty():
		DirAccess.remove_absolute(ProjectSettings.globalize_path(lease + ".ready"))
		DirAccess.remove_absolute(ProjectSettings.globalize_path(lease))
	lease = ""


func _exit_tree() -> void:
	_remove_lease()
