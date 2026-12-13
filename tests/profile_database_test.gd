extends SceneTree

const ProfileDatabaseScript = preload("res://scripts/profile_database.gd")
const PlayerIdentityScript = preload("res://scripts/player_identity.gd")

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("run_test")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)


func run_test() -> void:
	var database_path := ProjectSettings.globalize_path("user://profile_database_test.sqlite3")
	for suffix in ["", ".bak", ".backup-tmp", "-wal", "-shm"]:
		var path: String = database_path + suffix
		if FileAccess.file_exists(path):
			var remove_error := DirAccess.remove_absolute(path)
			check(remove_error == OK, "Could not clear previous test database file: %s" % suffix)
	var store = ProfileDatabaseScript.new()
	check(store.open(database_path), "SQLite profile store did not open: %s" % store.last_error)
	if failures.is_empty():
		check(store.db.query("PRAGMA user_version;") and int(store.db.query_result[0].user_version) == ProfileDatabaseScript.SCHEMA_VERSION, "SQLite migrations did not initialize")
		var id_a: String = PlayerIdentityScript.generate_uuid()
		var id_b: String = PlayerIdentityScript.generate_uuid()
		var token_a: String = PlayerIdentityScript.generate_token()
		var token_b: String = PlayerIdentityScript.generate_token()
		var profile_a: Dictionary = store.create_profile(id_a, "OPERATOR_A", PlayerIdentityScript.hash_token(token_a))
		var profile_b: Dictionary = store.create_profile(id_b, "OPERATOR_B", PlayerIdentityScript.hash_token(token_b))
		check(profile_a.get("ok", false) and profile_b.get("ok", false), "Separate player profiles were not created")
		check(profile_a.profile.get("player_id", "") != profile_b.profile.get("player_id", ""), "New players received the same persistent identity")
		var match_id: String = PlayerIdentityScript.generate_uuid()
		var entries: Array = [
			{
				"player_id": id_a, "placement": 1, "winner": true,
				"stats": {"kills": 1, "damage": 10.0, "shots": 2, "hits": 1, "survival": 30.0, "blackout_events": 1},
				"weapon_stats": {
					"rifle": {"shots": 2, "hits": 1, "kills": 1, "damage": 10.0},
					"pistol": {"shots": 0, "hits": 0, "kills": 0, "damage": 0.0}
				}
			},
			{
				"player_id": id_b, "placement": 2, "winner": false,
				"stats": {"kills": 0, "damage": 0.0, "shots": 1, "hits": 0, "survival": 20.0, "blackout_events": 0},
				"weapon_stats": {
					"rifle": {"shots": 1, "hits": 0, "kills": 0, "damage": 0.0},
					"pistol": {"shots": 0, "hits": 0, "kills": 0, "damage": 0.0}
				}
			}
		]
		var payout: Dictionary = store.record_match(match_id, 2, entries)
		check(payout.get("ok", false) and not payout.get("duplicate", true), "First match payout was not committed")
		if payout.get("ok", false):
			check(int(payout.rewards[0].reward.xp_earned) == 351, "Winner XP was not computed from server match stats")
			check(int(payout.rewards[0].reward.scrap_earned) == 45, "Winner SCRAP was not computed from server match stats")
		var duplicate: Dictionary = store.record_match(match_id, 2, entries)
		check(duplicate.get("ok", false) and duplicate.get("duplicate", false), "Duplicate match payout was not recognized")
		var title_purchase: Dictionary = store.purchase_cosmetic(
			id_a, PlayerIdentityScript.hash_token(token_a), "relay_title"
		)
		check(
			title_purchase.get("ok", false) and not title_purchase.get("duplicate", true)
			and int(title_purchase.get("scrap_paid", 0)) == 20,
			"Server-priced cosmetic purchase was not committed"
		)
		var duplicate_purchase: Dictionary = store.purchase_cosmetic(
			id_a, PlayerIdentityScript.hash_token(token_a), "relay_title"
		)
		check(
			duplicate_purchase.get("ok", false) and duplicate_purchase.get("duplicate", false),
			"Repeated cosmetic purchase was not idempotent"
		)
		var insufficient_purchase: Dictionary = store.purchase_cosmetic(
			id_a, PlayerIdentityScript.hash_token(token_a), "hazard_control_outfit"
		)
		check(
			not insufficient_purchase.get("ok", false)
			and insufficient_purchase.get("error", "").contains("SCRAP insuficiente"),
			"Purchase accepted a cosmetic without enough SCRAP"
		)
		var equip_result: Dictionary = store.equip_cosmetic(
			id_a, PlayerIdentityScript.hash_token(token_a), "relay_title"
		)
		check(
			equip_result.get("ok", false)
			and equip_result.profile.cosmetics_equipped.get("title", "") == "relay_title",
			"Owned title could not be equipped"
		)
		var favorite_result: Dictionary = store.set_cosmetic_favorite(
			id_a, PlayerIdentityScript.hash_token(token_a), "relay_title", true
		)
		check(
			favorite_result.get("ok", false)
			and favorite_result.profile.cosmetic_favorites.has("relay_title"),
			"Owned cosmetic could not be favorited"
		)
		var save_loadout_result: Dictionary = store.save_cosmetic_loadout(
			id_a, PlayerIdentityScript.hash_token(token_a), "RELAY SET",
			{"outfit": "standard_outfit", "title": "relay_title"}
		)
		check(save_loadout_result.get("ok", false), "Owned cosmetics could not be saved as a loadout")
		var equip_loadout_result: Dictionary = store.equip_cosmetic_loadout(
			id_a, PlayerIdentityScript.hash_token(token_a), "RELAY SET"
		)
		check(
			equip_loadout_result.get("ok", false)
			and equip_loadout_result.profile.cosmetics_equipped.get("title", "") == "relay_title",
			"Saved loadout could not be applied"
		)
		var persisted: Dictionary = store.load_profile(id_a)
		check(persisted.get("ok", false), "Profile was not readable after reward application")
		if persisted.get("ok", false):
			check(int(persisted.profile.matches_played) == 1, "Duplicate delivery incremented matches played")
			check(int(persisted.profile.xp) == 351 and int(persisted.profile.scrap) == 25, "Duplicate match or cosmetic purchase changed wallet totals incorrectly")
			check(persisted.profile.cosmetics_owned.has("relay_title"), "Purchased cosmetic was not added to ownership")
			check(persisted.profile.cosmetics_equipped.get("title", "") == "relay_title", "Equipped cosmetic was not persisted")
			check(persisted.profile.cosmetic_favorites.has("relay_title"), "Cosmetic favorite was not persisted")
			check(persisted.profile.cosmetic_loadouts.size() == 2, "Saved cosmetic loadout was not persisted")
			check(int(persisted.profile.wins) == 1 and int(persisted.profile.eliminations) == 1, "Lifetime combat stats were not persisted")
			check(int(persisted.profile.accuracy) == 50 and persisted.profile.history.size() == 1, "Accuracy or match history was not persisted")
			var first_win_unlocked := false
			for achievement: Dictionary in persisted.profile.achievements:
				if achievement.get("id", "") == "first_win":
					first_win_unlocked = true
			check(first_win_unlocked, "Win achievement was not unlocked")
			check(int(persisted.profile.weapon_mastery.rifle.xp) == 52, "Rifle mastery was not accumulated")
		store.close()

		var reopened = ProfileDatabaseScript.new()
		check(reopened.open(database_path), "Database did not recover after close/reopen")
		var after_restart: Dictionary = reopened.authenticate_profile(id_a, PlayerIdentityScript.hash_token(token_a))
		check(after_restart.get("ok", false), "Stored player credential did not authenticate after restart")
		if after_restart.get("ok", false):
			check(int(after_restart.profile.matches_played) == 1 and after_restart.profile.history.size() == 1, "Profile/history did not survive a database restart")
			check(
				int(after_restart.profile.scrap) == 25
				and after_restart.profile.cosmetics_owned.has("relay_title")
				and after_restart.profile.cosmetics_equipped.get("title", "") == "relay_title",
				"Cosmetic purchase and equipment did not survive a database restart"
			)
		check(FileAccess.file_exists(database_path + ".bak"), "A local SQLite backup was not created")
		var renamed: Dictionary = reopened.rename_profile(id_a, PlayerIdentityScript.hash_token(token_a), "OPERATOR_RENAMED")
		check(renamed.get("ok", false) and renamed.profile.username == "OPERATOR_RENAMED", "Authenticated username update failed")
		var backup = ProfileDatabaseScript.new()
		check(backup.open(database_path + ".bak"), "Latest pre-change database backup could not be opened")
		if backup.db != null:
			var backed_up_profile: Dictionary = backup.load_profile(id_a)
			check(
				backed_up_profile.get("ok", false) and backed_up_profile.profile.username == "OPERATOR_A",
				"Profile backup did not preserve the state before the authenticated rename"
			)
			backup.close()
		check(not reopened.authenticate_profile(id_a, PlayerIdentityScript.hash_token("wrong-token")).get("ok", false), "Invalid profile token was accepted")
		reopened.close()
	for suffix in ["", ".bak", ".backup-tmp", "-wal", "-shm"]:
		var path: String = database_path + suffix
		if FileAccess.file_exists(path):
			DirAccess.remove_absolute(path)
	if failures.is_empty():
		print("PASS: SQLite migrations, profile separation, idempotent rewards, history, mastery and restart recovery")
		quit(0)
	else:
		quit(1)
