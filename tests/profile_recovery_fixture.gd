extends SceneTree

const PROFILE_DATABASE_SCRIPT := preload("res://scripts/profile_database.gd")
const PLAYER_IDENTITY_SCRIPT := preload("res://scripts/player_identity.gd")


func _initialize() -> void:
	call_deferred("run_fixture")


func fail(message: String) -> void:
	push_error(message)
	quit(1)


func run_fixture() -> void:
	var database_path := ""
	var scope := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--profile-db="):
			database_path = arg.trim_prefix("--profile-db=")
		elif arg.begins_with("--profile-scope="):
			scope = arg.trim_prefix("--profile-scope=")
	if database_path.is_empty() or scope.is_empty():
		fail("Missing isolated database path or profile scope")
		return
	var store = PROFILE_DATABASE_SCRIPT.new()
	if not store.open(database_path):
		fail("Could not prepare recovery fixture: %s" % store.last_error)
		return
	var player_id: String = PLAYER_IDENTITY_SCRIPT.generate_uuid()
	var token: String = PLAYER_IDENTITY_SCRIPT.generate_token()
	var profile: Dictionary = store.create_profile(
		player_id, "RECOVERY_TEST", PLAYER_IDENTITY_SCRIPT.hash_token(token)
	)
	if not profile.get("ok", false):
		store.close()
		fail("Could not create recovery profile: %s" % profile.get("error", "unknown error"))
		return
	var credential_error: Error = PLAYER_IDENTITY_SCRIPT.save_credentials(
		scope, player_id, token, "RECOVERY_TEST"
	)
	if credential_error != OK:
		store.close()
		fail("Could not save recovery client identity: %s" % error_string(credential_error))
		return
	var match_id: String = PLAYER_IDENTITY_SCRIPT.generate_uuid()
	var entries: Array[Dictionary] = [{
		"player_id": player_id, "placement": 1, "winner": false,
		"stats": {
			"kills": 0, "damage": 0.0, "shots": 0, "hits": 0,
			"survival": 1.0, "blackout_events": 0
		},
		"weapon_stats": {
			"rifle": {"shots": 0, "hits": 0, "kills": 0, "damage": 0.0},
			"pistol": {"shots": 0, "hits": 0, "kills": 0, "damage": 0.0}
		}
	}]
	var payload := {"match_id": match_id, "roster_size": 1, "entries": entries}
	var journal_dir := ProjectSettings.globalize_path("user://pending_match_rewards")
	var directory_error := DirAccess.make_dir_recursive_absolute(journal_dir)
	if directory_error != OK:
		store.close()
		fail("Could not create recovery journal directory: %s" % error_string(directory_error))
		return
	var journal_path := journal_dir.path_join("%s.json" % match_id)
	var file := FileAccess.open(journal_path, FileAccess.WRITE)
	if file == null:
		store.close()
		fail("Could not write recovery journal: %s" % error_string(FileAccess.get_open_error()))
		return
	file.store_string(JSON.stringify(payload))
	file.flush()
	file.close()
	var marker_path := ProjectSettings.globalize_path("user://profile_recovery_match_id.txt")
	var marker := FileAccess.open(marker_path, FileAccess.WRITE)
	if marker == null:
		store.close()
		fail("Could not write recovery test marker.")
		return
	marker.store_string(match_id)
	marker.close()
	store.close()
	print("PASS: staged durable reward journal for server-restart recovery")
	quit(0)
