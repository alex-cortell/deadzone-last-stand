extends RefCounted
class_name ProfileDatabase

const SCHEMA_VERSION := 4
const COSMETIC_CATALOG_SCRIPT := preload("res://scripts/cosmetic_catalog.gd")
const PROFILE_COLUMNS := "player_id, username, level, xp, scrap, wins, eliminations, matches_played, total_damage, total_shots, total_hits, survival_seconds, total_placement, cosmetics_owned_json, cosmetics_equipped_json, cosmetic_favorites_json, cosmetic_loadouts_json, settings_json, achievements_json, challenges_json, weapon_mastery_json"

var db: Variant
var database_path := ""
var last_error := ""


func open(path: String) -> bool:
	if db != null:
		return _fail("La base de perfiles ya esta abierta.")
	database_path = path
	var directory := database_path.get_base_dir()
	if not directory.is_empty():
		var error := DirAccess.make_dir_recursive_absolute(directory)
		if error != OK and error != ERR_ALREADY_EXISTS:
			return _fail("No se pudo crear el directorio SQLite: %s" % error_string(error))
	if not ClassDB.class_exists("SQLite"):
		return _fail("SQLite requiere una build nativa del servidor.")
	db = ClassDB.instantiate("SQLite")
	db.path = database_path
	db.foreign_keys = true
	db.verbosity_level = 0
	if not db.open_db():
		var message: String = db.error_message
		db = null
		return _fail("No se pudo abrir SQLite: %s" % message)
	if not _migrate():
		close()
		return false
	return true


func close() -> void:
	if db == null:
		return
	if not db.close_db():
		push_error("No se pudo cerrar SQLite: %s" % db.error_message)
	db = null


func _migrate() -> bool:
	if not _run("PRAGMA user_version;"):
		return false
	var version := int(db.query_result[0].get("user_version", 0))
	if version > SCHEMA_VERSION:
		return _fail("La base de perfiles usa una version mas nueva (%d)." % version)
	if version > 0 and version < SCHEMA_VERSION and not _create_backup():
		return false
	while version < SCHEMA_VERSION:
		if not _run("BEGIN IMMEDIATE;"):
			return false
		var succeeded := _apply_migration(version + 1)
		if succeeded:
			succeeded = _run("INSERT INTO schema_migrations(version, applied_at) VALUES(?, ?);", [
				version + 1, _timestamp()
			])
		if succeeded:
			succeeded = _run("PRAGMA user_version = %d;" % (version + 1))
		if not succeeded:
			_rollback()
			return false
		if not _run("COMMIT;"):
			_rollback()
			return false
		version += 1
	return true


func _apply_migration(version: int) -> bool:
	match version:
		1:
			for statement in [
				"CREATE TABLE schema_migrations(version INTEGER PRIMARY KEY, applied_at TEXT NOT NULL);",
				"CREATE TABLE profiles(player_id TEXT PRIMARY KEY, token_hash TEXT NOT NULL, username TEXT NOT NULL, xp INTEGER NOT NULL DEFAULT 0 CHECK(xp >= 0), scrap INTEGER NOT NULL DEFAULT 0 CHECK(scrap >= 0), wins INTEGER NOT NULL DEFAULT 0 CHECK(wins >= 0), eliminations INTEGER NOT NULL DEFAULT 0 CHECK(eliminations >= 0), matches_played INTEGER NOT NULL DEFAULT 0 CHECK(matches_played >= 0), total_damage REAL NOT NULL DEFAULT 0 CHECK(total_damage >= 0), total_shots INTEGER NOT NULL DEFAULT 0 CHECK(total_shots >= 0), total_hits INTEGER NOT NULL DEFAULT 0 CHECK(total_hits >= 0), survival_seconds REAL NOT NULL DEFAULT 0 CHECK(survival_seconds >= 0), total_placement INTEGER NOT NULL DEFAULT 0 CHECK(total_placement >= 0), created_at TEXT NOT NULL, updated_at TEXT NOT NULL);",
				"CREATE TABLE profile_operations(operation_id TEXT PRIMARY KEY, player_id TEXT NOT NULL, operation_type TEXT NOT NULL, match_id TEXT NOT NULL DEFAULT '', payload_json TEXT NOT NULL, created_at TEXT NOT NULL, FOREIGN KEY(player_id) REFERENCES profiles(player_id));"
			]:
				if not _run(statement):
					return false
		2:
			for statement in [
				"ALTER TABLE profiles ADD COLUMN level INTEGER NOT NULL DEFAULT 1 CHECK(level >= 1);",
				"ALTER TABLE profiles ADD COLUMN cosmetics_owned_json TEXT NOT NULL DEFAULT '[]';",
				"ALTER TABLE profiles ADD COLUMN cosmetics_equipped_json TEXT NOT NULL DEFAULT '{}';",
				"ALTER TABLE profiles ADD COLUMN settings_json TEXT NOT NULL DEFAULT '{}';",
				"ALTER TABLE profiles ADD COLUMN achievements_json TEXT NOT NULL DEFAULT '[]';",
				"ALTER TABLE profiles ADD COLUMN challenges_json TEXT NOT NULL DEFAULT '{}';",
				"ALTER TABLE profiles ADD COLUMN weapon_mastery_json TEXT NOT NULL DEFAULT '{}';",
				"CREATE TABLE match_records(match_id TEXT PRIMARY KEY, roster_size INTEGER NOT NULL, winner_profile_id TEXT NOT NULL DEFAULT '', completed_at TEXT NOT NULL);",
				"CREATE TABLE reward_ledger(match_id TEXT NOT NULL, player_id TEXT NOT NULL, operation_id TEXT NOT NULL UNIQUE, xp_earned INTEGER NOT NULL CHECK(xp_earned >= 0), scrap_earned INTEGER NOT NULL CHECK(scrap_earned >= 0), applied_at TEXT NOT NULL, PRIMARY KEY(match_id, player_id), FOREIGN KEY(match_id) REFERENCES match_records(match_id), FOREIGN KEY(player_id) REFERENCES profiles(player_id));",
				"CREATE TABLE match_history(match_id TEXT NOT NULL, player_id TEXT NOT NULL, placement INTEGER NOT NULL CHECK(placement >= 1), winner INTEGER NOT NULL CHECK(winner IN (0, 1)), kills INTEGER NOT NULL CHECK(kills >= 0), damage REAL NOT NULL CHECK(damage >= 0), shots INTEGER NOT NULL CHECK(shots >= 0), hits INTEGER NOT NULL CHECK(hits >= 0 AND hits <= shots), survival_seconds REAL NOT NULL CHECK(survival_seconds >= 0), blackout_events INTEGER NOT NULL CHECK(blackout_events >= 0), weapon_stats_json TEXT NOT NULL, xp_earned INTEGER NOT NULL, scrap_earned INTEGER NOT NULL, completed_at TEXT NOT NULL, PRIMARY KEY(match_id, player_id), FOREIGN KEY(match_id) REFERENCES match_records(match_id), FOREIGN KEY(player_id) REFERENCES profiles(player_id));"
			]:
				if not _run(statement):
					return false
		3:
			for statement in [
				"CREATE INDEX idx_match_history_player_date ON match_history(player_id, completed_at DESC);",
				"CREATE INDEX idx_reward_ledger_player_date ON reward_ledger(player_id, applied_at DESC);",
				"CREATE INDEX idx_profile_operations_player_date ON profile_operations(player_id, created_at DESC);"
			]:
				if not _run(statement):
					return false
		4:
			for statement in [
				"ALTER TABLE profiles ADD COLUMN cosmetic_favorites_json TEXT NOT NULL DEFAULT '[]';",
				"ALTER TABLE profiles ADD COLUMN cosmetic_loadouts_json TEXT NOT NULL DEFAULT '[]';",
				"CREATE TABLE cosmetic_purchases(purchase_id TEXT PRIMARY KEY, player_id TEXT NOT NULL, cosmetic_id TEXT NOT NULL, scrap_paid INTEGER NOT NULL CHECK(scrap_paid > 0), purchased_at TEXT NOT NULL, UNIQUE(player_id, cosmetic_id), FOREIGN KEY(player_id) REFERENCES profiles(player_id));",
				"CREATE INDEX idx_cosmetic_purchases_player_date ON cosmetic_purchases(player_id, purchased_at DESC);"
			]:
				if not _run(statement):
					return false
		_:
			return _fail("No existe la migracion SQLite %d." % version)
	return true


func create_profile(player_id: String, username: String, token_hash: String) -> Dictionary:
	var clean_name := validate_username(username)
	if not PlayerIdentity.is_valid_uuid(player_id) or clean_name.is_empty() or not _valid_token_hash(token_hash):
		return _error_result("Los datos de alta del perfil no son validos.")
	if not _create_backup() or not _run("BEGIN IMMEDIATE;"):
		return _error_result(last_error)
	var now := _timestamp()
	var starter_owned := JSON.stringify(COSMETIC_CATALOG_SCRIPT.starter_items())
	var starter_equipped := JSON.stringify(COSMETIC_CATALOG_SCRIPT.DEFAULT_EQUIPPED)
	var starter_loadout := JSON.stringify([{"name": "FIELD STANDARD", "slots": COSMETIC_CATALOG_SCRIPT.DEFAULT_EQUIPPED}])
	var default_settings := JSON.stringify({
		"master": 1.0, "music": 0.7, "effects": 0.8, "ui": 0.8, "camera_shake": true
	})
	var default_challenges := JSON.stringify(_new_challenges())
	var default_mastery := JSON.stringify({"rifle": {"xp": 0, "kills": 0}, "pistol": {"xp": 0, "kills": 0}})
	var inserted := _run(
		"INSERT INTO profiles(player_id, token_hash, username, created_at, updated_at, cosmetics_owned_json, cosmetics_equipped_json, cosmetic_loadouts_json, settings_json, challenges_json, weapon_mastery_json) VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);",
		[player_id, token_hash, clean_name, now, now, starter_owned, starter_equipped, starter_loadout, default_settings, default_challenges, default_mastery]
	)
	if inserted:
		inserted = _log_operation(player_id, "PROFILE_CREATED", "", {"username": clean_name})
	if not inserted:
		_rollback()
		return _error_result(last_error)
	if not _run("COMMIT;"):
		_rollback()
		return _error_result(last_error)
	return load_profile(player_id)


func authenticate_profile(player_id: String, token_hash: String, recreate_missing := false) -> Dictionary:
	if not PlayerIdentity.is_valid_uuid(player_id) or not _valid_token_hash(token_hash):
		return _reject("Credenciales de perfil no validas.")
	if not _run("SELECT %s FROM profiles WHERE player_id = ? AND token_hash = ?;" % PROFILE_COLUMNS, [player_id, token_hash]):
		return _error_result(last_error)
	if not db.query_result.is_empty():
		return _profile_from_row(db.query_result[0])
	if recreate_missing:
		# A temporary database can disappear between deployments. Never replace
		# a profile that already exists with a different token.
		if not _run("SELECT 1 FROM profiles WHERE player_id = ?;", [player_id]):
			return _error_result(last_error)
		if db.query_result.is_empty():
			return create_profile(player_id, "Operador-%s" % player_id.substr(0, 4).to_upper(), token_hash)
	return _reject("Identidad o token no reconocidos por este servidor.")


func load_profile(player_id: String) -> Dictionary:
	if not _run("SELECT %s FROM profiles WHERE player_id = ?;" % PROFILE_COLUMNS, [player_id]):
		return _error_result(last_error)
	if db.query_result.is_empty():
		return _error_result("El perfil solicitado no existe.")
	return _profile_from_row(db.query_result[0])


func rename_profile(player_id: String, token_hash: String, username: String) -> Dictionary:
	var clean_name := validate_username(username)
	if clean_name.is_empty():
		return _error_result("El nombre debe tener entre 3 y 20 caracteres permitidos.")
	var auth := authenticate_profile(player_id, token_hash)
	if not auth.get("ok", false):
		return auth
	if not _create_backup() or not _run("BEGIN IMMEDIATE;"):
		return _error_result(last_error)
	var changed := _run("UPDATE profiles SET username = ?, updated_at = ? WHERE player_id = ?;", [
		clean_name, _timestamp(), player_id
	])
	if changed:
		changed = _log_operation(player_id, "USERNAME_CHANGED", "", {"username": clean_name})
	if not changed:
		_rollback()
		return _error_result(last_error)
	if not _run("COMMIT;"):
		_rollback()
		return _error_result(last_error)
	return load_profile(player_id)


func purchase_cosmetic(player_id: String, token_hash: String, cosmetic_id: String) -> Dictionary:
	var item: Dictionary = COSMETIC_CATALOG_SCRIPT.find_item(cosmetic_id)
	if item.is_empty() or int(item.get("price", 0)) <= 0:
		return _reject("Ese cosmetico no se puede adquirir.")
	var authenticated := authenticate_profile(player_id, token_hash)
	if not authenticated.get("ok", false):
		return authenticated
	if not _create_backup() or not _run("BEGIN IMMEDIATE;"):
		return _error_result(last_error)
	if not _run(
		"SELECT scrap, cosmetics_owned_json FROM profiles WHERE player_id = ? AND token_hash = ?;",
		[player_id, token_hash]
	):
		_rollback()
		return _error_result(last_error)
	if db.query_result.is_empty():
		_rollback()
		return _reject("La sesion del perfil ya no es valida.")
	var row: Dictionary = db.query_result[0]
	var owned: Array = _decode_json(str(row.cosmetics_owned_json), TYPE_ARRAY, "cosmetics")
	if last_error.begins_with("JSON"):
		_rollback()
		return _error_result(last_error)
	if owned.has(cosmetic_id):
		_rollback()
		var existing := load_profile(player_id)
		if not existing.get("ok", false):
			return existing
		return {"ok": true, "duplicate": true, "profile": existing.profile, "item": item}
	var price := int(item.price)
	var current_scrap := int(row.scrap)
	if current_scrap < price:
		_rollback()
		return _reject("SCRAP insuficiente: hacen falta %d y tienes %d." % [price, current_scrap])
	owned.append(cosmetic_id)
	var now := _timestamp()
	var purchase_id := PlayerIdentity.generate_uuid()
	if not _run(
		"UPDATE profiles SET scrap = ?, cosmetics_owned_json = ?, updated_at = ? WHERE player_id = ? AND token_hash = ? AND scrap >= ?;",
		[current_scrap - price, JSON.stringify(owned), now, player_id, token_hash, price]
	):
		_rollback()
		return _error_result(last_error)
	if not _run(
		"INSERT INTO cosmetic_purchases(purchase_id, player_id, cosmetic_id, scrap_paid, purchased_at) VALUES(?, ?, ?, ?, ?);",
		[purchase_id, player_id, cosmetic_id, price, now]
	):
		_rollback()
		return _error_result(last_error)
	if not _log_operation(player_id, "COSMETIC_PURCHASED", "", {
		"cosmetic_id": cosmetic_id, "scrap_paid": price, "purchase_id": purchase_id
	}):
		_rollback()
		return _error_result(last_error)
	if not _run("COMMIT;"):
		_rollback()
		return _error_result(last_error)
	var refreshed := load_profile(player_id)
	if not refreshed.get("ok", false):
		return refreshed
	return {
		"ok": true, "duplicate": false, "profile": refreshed.profile,
		"item": item, "scrap_paid": price, "purchase_id": purchase_id
	}


func equip_cosmetic(player_id: String, token_hash: String, cosmetic_id: String) -> Dictionary:
	var item: Dictionary = COSMETIC_CATALOG_SCRIPT.find_item(cosmetic_id)
	if item.is_empty():
		return _reject("El cosmetico solicitado no existe.")
	var authenticated := authenticate_profile(player_id, token_hash)
	if not authenticated.get("ok", false):
		return authenticated
	if not _create_backup() or not _run("BEGIN IMMEDIATE;"):
		return _error_result(last_error)
	var profile_result := _load_cosmetic_state(player_id, token_hash)
	if not profile_result.get("ok", false):
		_rollback()
		return profile_result
	var owned: Array = profile_result.owned
	if not owned.has(cosmetic_id):
		_rollback()
		return _reject("Solo puedes equipar cosmeticos que ya posees.")
	var equipped: Dictionary = profile_result.equipped
	equipped[str(item.slot)] = cosmetic_id
	if not _run(
		"UPDATE profiles SET cosmetics_equipped_json = ?, updated_at = ? WHERE player_id = ? AND token_hash = ?;",
		[JSON.stringify(equipped), _timestamp(), player_id, token_hash]
	):
		_rollback()
		return _error_result(last_error)
	if not _log_operation(player_id, "COSMETIC_EQUIPPED", "", {
		"cosmetic_id": cosmetic_id, "slot": str(item.slot)
	}):
		_rollback()
		return _error_result(last_error)
	if not _run("COMMIT;"):
		_rollback()
		return _error_result(last_error)
	var refreshed := load_profile(player_id)
	if not refreshed.get("ok", false):
		return refreshed
	return {"ok": true, "profile": refreshed.profile, "item": item}


func set_cosmetic_favorite(
	player_id: String, token_hash: String, cosmetic_id: String, favorite: bool
) -> Dictionary:
	var item: Dictionary = COSMETIC_CATALOG_SCRIPT.find_item(cosmetic_id)
	if item.is_empty():
		return _reject("El cosmetico solicitado no existe.")
	var authenticated := authenticate_profile(player_id, token_hash)
	if not authenticated.get("ok", false):
		return authenticated
	if not _create_backup() or not _run("BEGIN IMMEDIATE;"):
		return _error_result(last_error)
	if not _run(
		"SELECT cosmetics_owned_json, cosmetic_favorites_json FROM profiles WHERE player_id = ? AND token_hash = ?;",
		[player_id, token_hash]
	):
		_rollback()
		return _error_result(last_error)
	if db.query_result.is_empty():
		_rollback()
		return _reject("La sesion del perfil ya no es valida.")
	var row: Dictionary = db.query_result[0]
	var owned: Array = _decode_json(str(row.cosmetics_owned_json), TYPE_ARRAY, "cosmetics")
	var favorites: Array = _decode_json(str(row.cosmetic_favorites_json), TYPE_ARRAY, "cosmetic favorites")
	if last_error.begins_with("JSON"):
		_rollback()
		return _error_result(last_error)
	if not owned.has(cosmetic_id):
		_rollback()
		return _reject("Solo puedes marcar como favorito un cosmetico que posees.")
	if favorite and not favorites.has(cosmetic_id):
		favorites.append(cosmetic_id)
	elif not favorite:
		favorites.erase(cosmetic_id)
	if not _run(
		"UPDATE profiles SET cosmetic_favorites_json = ?, updated_at = ? WHERE player_id = ? AND token_hash = ?;",
		[JSON.stringify(favorites), _timestamp(), player_id, token_hash]
	):
		_rollback()
		return _error_result(last_error)
	if not _log_operation(player_id, "COSMETIC_FAVORITE_CHANGED", "", {
		"cosmetic_id": cosmetic_id, "favorite": favorite
	}):
		_rollback()
		return _error_result(last_error)
	if not _run("COMMIT;"):
		_rollback()
		return _error_result(last_error)
	var refreshed := load_profile(player_id)
	if not refreshed.get("ok", false):
		return refreshed
	return {"ok": true, "profile": refreshed.profile}


func save_cosmetic_loadout(
	player_id: String, token_hash: String, loadout_name: String, requested_slots: Dictionary
) -> Dictionary:
	var clean_name := loadout_name.strip_edges()
	var name_regex := RegEx.new()
	if clean_name.length() < 3 or clean_name.length() > 24 or name_regex.compile("^[A-Za-z0-9 _-]+$") != OK or name_regex.search(clean_name) == null:
		return _reject("El nombre del conjunto debe tener entre 3 y 24 caracteres permitidos.")
	var authenticated := authenticate_profile(player_id, token_hash)
	if not authenticated.get("ok", false):
		return authenticated
	if not _create_backup() or not _run("BEGIN IMMEDIATE;"):
		return _error_result(last_error)
	var profile_result := _load_cosmetic_state(player_id, token_hash)
	if not profile_result.get("ok", false):
		_rollback()
		return profile_result
	var validation := _validate_cosmetic_slots(requested_slots, profile_result.owned)
	if not validation.ok:
		_rollback()
		return _reject(str(validation.error))
	var loadouts: Array = profile_result.loadouts
	var replaced := false
	for index in loadouts.size():
		if str(loadouts[index].get("name", "")).to_lower() == clean_name.to_lower():
			loadouts[index] = {"name": clean_name, "slots": validation.slots}
			replaced = true
			break
	if not replaced:
		if loadouts.size() >= 5:
			_rollback()
			return _reject("Ya tienes cinco conjuntos guardados.")
		loadouts.append({"name": clean_name, "slots": validation.slots})
	if not _run(
		"UPDATE profiles SET cosmetic_loadouts_json = ?, updated_at = ? WHERE player_id = ? AND token_hash = ?;",
		[JSON.stringify(loadouts), _timestamp(), player_id, token_hash]
	):
		_rollback()
		return _error_result(last_error)
	if not _log_operation(player_id, "COSMETIC_LOADOUT_SAVED", "", {"name": clean_name}):
		_rollback()
		return _error_result(last_error)
	if not _run("COMMIT;"):
		_rollback()
		return _error_result(last_error)
	var refreshed := load_profile(player_id)
	if not refreshed.get("ok", false):
		return refreshed
	return {"ok": true, "profile": refreshed.profile}


func equip_cosmetic_loadout(player_id: String, token_hash: String, loadout_name: String) -> Dictionary:
	var authenticated := authenticate_profile(player_id, token_hash)
	if not authenticated.get("ok", false):
		return authenticated
	if not _create_backup() or not _run("BEGIN IMMEDIATE;"):
		return _error_result(last_error)
	var profile_result := _load_cosmetic_state(player_id, token_hash)
	if not profile_result.get("ok", false):
		_rollback()
		return profile_result
	var selected: Dictionary = {}
	for item: Dictionary in profile_result.loadouts:
		if str(item.get("name", "")).to_lower() == loadout_name.strip_edges().to_lower():
			selected = item
			break
	if selected.is_empty():
		_rollback()
		return _reject("No existe ese conjunto guardado.")
	var validation := _validate_cosmetic_slots(selected.get("slots", {}), profile_result.owned)
	if not validation.ok:
		_rollback()
		return _reject(str(validation.error))
	if not _run(
		"UPDATE profiles SET cosmetics_equipped_json = ?, updated_at = ? WHERE player_id = ? AND token_hash = ?;",
		[JSON.stringify(validation.slots), _timestamp(), player_id, token_hash]
	):
		_rollback()
		return _error_result(last_error)
	if not _log_operation(player_id, "COSMETIC_LOADOUT_EQUIPPED", "", {"name": str(selected.name)}):
		_rollback()
		return _error_result(last_error)
	if not _run("COMMIT;"):
		_rollback()
		return _error_result(last_error)
	var refreshed := load_profile(player_id)
	if not refreshed.get("ok", false):
		return refreshed
	return {"ok": true, "profile": refreshed.profile}


func _load_cosmetic_state(player_id: String, token_hash: String) -> Dictionary:
	if not _run(
		"SELECT cosmetics_owned_json, cosmetics_equipped_json, cosmetic_favorites_json, cosmetic_loadouts_json FROM profiles WHERE player_id = ? AND token_hash = ?;",
		[player_id, token_hash]
	):
		return _error_result(last_error)
	if db.query_result.is_empty():
		return _reject("La sesion del perfil ya no es valida.")
	var row: Dictionary = db.query_result[0]
	var owned: Array = _decode_json(str(row.cosmetics_owned_json), TYPE_ARRAY, "cosmetics")
	var equipped: Dictionary = _decode_json(str(row.cosmetics_equipped_json), TYPE_DICTIONARY, "equipped cosmetics")
	var favorites: Array = _decode_json(str(row.cosmetic_favorites_json), TYPE_ARRAY, "cosmetic favorites")
	var loadouts: Array = _decode_json(str(row.cosmetic_loadouts_json), TYPE_ARRAY, "cosmetic loadouts")
	if last_error.begins_with("JSON"):
		return _error_result(last_error)
	return {
		"ok": true, "owned": owned, "equipped": equipped,
		"favorites": favorites, "loadouts": loadouts
	}


func _validate_cosmetic_slots(slots: Variant, owned: Array) -> Dictionary:
	if not slots is Dictionary:
		return {"ok": false, "error": "El conjunto no tiene un formato valido."}
	var merged: Dictionary = COSMETIC_CATALOG_SCRIPT.DEFAULT_EQUIPPED.duplicate(true)
	for slot_variant in slots:
		var slot := str(slot_variant)
		var cosmetic_id := str(slots[slot_variant])
		if not merged.has(slot):
			return {"ok": false, "error": "El conjunto contiene una categoria desconocida."}
		var item: Dictionary = COSMETIC_CATALOG_SCRIPT.find_item(cosmetic_id)
		if cosmetic_id == str(merged[slot]):
			continue
		if item.is_empty() or str(item.slot) != slot or not owned.has(cosmetic_id):
			return {"ok": false, "error": "El conjunto incluye equipo no poseido o incompatible."}
		merged[slot] = cosmetic_id
	return {"ok": true, "slots": merged}


func record_match(match_id: String, roster_size: int, entries: Array) -> Dictionary:
	if not PlayerIdentity.is_valid_uuid(match_id):
		return _error_result("El identificador de partida no es un UUID valido.")
	var validation := _validate_match_entries(roster_size, entries)
	if not validation.ok:
		return _error_result(validation.error)
	if not _run("SELECT match_id FROM match_records WHERE match_id = ?;", [match_id]):
		return _error_result(last_error)
	if not db.query_result.is_empty():
		return _load_recorded_match(match_id, entries, true)
	if not _create_backup() or not _run("BEGIN IMMEDIATE;"):
		return _error_result(last_error)
	if not _run("SELECT match_id FROM match_records WHERE match_id = ?;", [match_id]):
		_rollback()
		return _error_result(last_error)
	if not db.query_result.is_empty():
		_rollback()
		return _load_recorded_match(match_id, entries, true)
	var winner_profile_id := ""
	for entry: Dictionary in entries:
		if bool(entry.winner):
			winner_profile_id = str(entry.player_id)
	if not _run("INSERT INTO match_records(match_id, roster_size, winner_profile_id, completed_at) VALUES(?, ?, ?, ?);", [
		match_id, roster_size, winner_profile_id, _timestamp()
	]):
		_rollback()
		return _error_result(last_error)
	var rewards: Array[Dictionary] = []
	for entry: Dictionary in entries:
		var reward := _apply_player_match(match_id, entry)
		if not reward.ok:
			_rollback()
			return reward
		rewards.append(reward)
	if not _run("COMMIT;"):
		_rollback()
		return _error_result(last_error)
	return {"ok": true, "duplicate": false, "rewards": rewards}


func _apply_player_match(match_id: String, entry: Dictionary) -> Dictionary:
	var player_id := str(entry.player_id)
	if not _run("SELECT %s, token_hash FROM profiles WHERE player_id = ?;" % PROFILE_COLUMNS, [player_id]):
		return _error_result(last_error)
	if db.query_result.is_empty():
		return _error_result("No existe el perfil de un participante autenticado.")
	var row: Dictionary = db.query_result[0]
	var previous := _previous_performance(player_id)
	if not previous.ok:
		return previous
	var stats: Dictionary = entry.stats
	var kills := int(stats.kills)
	var damage := float(stats.damage)
	var shots := int(stats.shots)
	var hits := int(stats.hits)
	var survival := float(stats.survival)
	var blackout_events := int(stats.blackout_events)
	var won := bool(entry.winner)
	var xp_earned := 100 + kills * 50 + int(damage / 10.0) + (200 if won else 0)
	var scrap_earned := 10 + kills * 5 + (30 if won else 0)
	var now := _timestamp()
	var total_xp := int(row.xp) + xp_earned
	var total_scrap := int(row.scrap) + scrap_earned
	var total_matches := int(row.matches_played) + 1
	var total_wins := int(row.wins) + int(won)
	var total_kills := int(row.eliminations) + kills
	var total_damage := float(row.total_damage) + damage
	var total_shots := int(row.total_shots) + shots
	var total_hits := int(row.total_hits) + hits
	var total_survival := float(row.survival_seconds) + survival
	var total_placement := int(row.total_placement) + int(entry.placement)
	var mastery: Dictionary = _decode_json(str(row.weapon_mastery_json), TYPE_DICTIONARY, "weapon mastery")
	if mastery.is_empty() and not str(row.weapon_mastery_json) in ["{}", ""]:
		return _error_result(last_error)
	var weapon_updates: Dictionary = entry.get("weapon_stats", {})
	for weapon_name in ["rifle", "pistol"]:
		var weapon: Dictionary = weapon_updates.get(weapon_name, {})
		var current: Dictionary = mastery.get(weapon_name, {"xp": 0, "kills": 0})
		current.xp = int(current.get("xp", 0)) + int(weapon.get("shots", 0)) + int(weapon.get("kills", 0)) * 50
		current.kills = int(current.get("kills", 0)) + int(weapon.get("kills", 0))
		mastery[weapon_name] = current
	var achievements: Array = _decode_json(str(row.achievements_json), TYPE_ARRAY, "achievements")
	if achievements.is_empty() and str(row.achievements_json) not in ["[]", ""]:
		return _error_result(last_error)
	var new_achievements := _update_achievements(achievements, total_matches, total_wins, total_kills)
	var challenges: Dictionary = _decode_json(str(row.challenges_json), TYPE_DICTIONARY, "challenges")
	if challenges.is_empty() and str(row.challenges_json) not in ["{}", ""]:
		return _error_result(last_error)
	challenges = _update_challenges(challenges, total_kills, total_survival)
	var level := floori(float(total_xp) / 500.0) + 1
	var old_level := int(row.level)
	var cosmetics_unlocked: Array[String] = []
	var history_entry := {
		"match_id": match_id, "placement": int(entry.placement), "winner": won,
		"kills": kills, "damage": damage, "shots": shots, "hits": hits,
		"accuracy": _percentage(hits, shots), "survival_seconds": survival,
		"blackout_events": blackout_events, "xp_earned": xp_earned,
		"scrap_earned": scrap_earned, "weapon_stats": weapon_updates, "completed_at": now
	}
	if not _run("INSERT INTO match_history(match_id, player_id, placement, winner, kills, damage, shots, hits, survival_seconds, blackout_events, weapon_stats_json, xp_earned, scrap_earned, completed_at) VALUES(?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?);", [
		match_id, player_id, int(entry.placement), int(won), kills, damage, shots, hits,
		survival, blackout_events, JSON.stringify(weapon_updates), xp_earned, scrap_earned, now
	]):
		return _error_result(last_error)
	if not _run("INSERT INTO reward_ledger(match_id, player_id, operation_id, xp_earned, scrap_earned, applied_at) VALUES(?, ?, ?, ?, ?, ?);", [
		match_id, player_id, PlayerIdentity.generate_uuid(), xp_earned, scrap_earned, now
	]):
		return _error_result(last_error)
	if not _run("UPDATE profiles SET username = ?, level = ?, xp = ?, scrap = ?, wins = ?, eliminations = ?, matches_played = ?, total_damage = ?, total_shots = ?, total_hits = ?, survival_seconds = ?, total_placement = ?, achievements_json = ?, challenges_json = ?, weapon_mastery_json = ?, updated_at = ? WHERE player_id = ?;", [
		str(row.username), level, total_xp, total_scrap, total_wins, total_kills, total_matches,
		total_damage, total_shots, total_hits, total_survival, total_placement,
		JSON.stringify(new_achievements), JSON.stringify(challenges), JSON.stringify(mastery), now, player_id
	]):
		return _error_result(last_error)
	if not _log_operation(player_id, "MATCH_REWARD_APPLIED", match_id, {
		"xp": xp_earned, "scrap": scrap_earned, "placement": int(entry.placement)
	}):
		return _error_result(last_error)
	var current_profile := load_profile(player_id)
	if not current_profile.get("ok", false):
		return current_profile
	var result := {
		"player_id": player_id, "match_id": match_id, "placement": int(entry.placement),
		"winner": won, "kills": kills, "damage": damage, "shots": shots, "hits": hits,
		"survival": survival, "blackout_events": blackout_events,
		"xp_earned": xp_earned, "scrap_earned": scrap_earned,
		"previous": previous.summary, "profile": current_profile.profile,
		"new_achievements": new_achievements.slice(achievements.size()),
		"cosmetics_unlocked": cosmetics_unlocked, "level_up": level > old_level,
		"weapon_stats": weapon_updates, "history_entry": history_entry
	}
	return {"ok": true, "reward": result}


func _validate_match_entries(roster_size: int, entries: Array) -> Dictionary:
	if roster_size < 1 or roster_size > 16 or entries.is_empty() or entries.size() > roster_size:
		return {"ok": false, "error": "El roster de la partida no es valido."}
	var seen: Dictionary = {}
	var winner_count := 0
	for entry in entries:
		if not entry is Dictionary:
			return {"ok": false, "error": "Un resultado de jugador no es un diccionario."}
		var player_id := str(entry.get("player_id", ""))
		var placement := int(entry.get("placement", 0))
		var stats: Dictionary = entry.get("stats", {})
		if not PlayerIdentity.is_valid_uuid(player_id) or seen.has(player_id):
			return {"ok": false, "error": "Identidad de participante duplicada o invalida."}
		seen[player_id] = true
		if placement < 1 or placement > roster_size or stats.is_empty():
			return {"ok": false, "error": "Puesto o estadisticas incompletos."}
		var kills := int(stats.get("kills", -1))
		var damage := float(stats.get("damage", -1.0))
		var shots := int(stats.get("shots", -1))
		var hits := int(stats.get("hits", -1))
		var survival := float(stats.get("survival", -1.0))
		var blackout_events := int(stats.get("blackout_events", -1))
		if kills < 0 or kills >= roster_size or shots < 0 or shots > 20000 or hits < 0 or hits > shots:
			return {"ok": false, "error": "Disparos, impactos o eliminaciones fuera de rango."}
		if not is_finite(damage) or damage < 0.0 or damage > float(hits) * 100.0:
			return {"ok": false, "error": "El dano de partida no coincide con los impactos."}
		if not is_finite(survival) or survival < 0.0 or survival > 180.5 or blackout_events < 0 or blackout_events > 1:
			return {"ok": false, "error": "Supervivencia o eventos BLACKOUT fuera de rango."}
		if bool(entry.get("winner", false)):
			winner_count += 1
			if placement != 1:
				return {"ok": false, "error": "El ganador debe tener la primera posicion."}
		if not _valid_weapon_stats(entry.get("weapon_stats", {}), shots, hits, kills, damage):
			return {"ok": false, "error": "La maestria de armas no coincide con las estadisticas."}
	if winner_count > 1:
		return {"ok": false, "error": "La partida tiene mas de un ganador humano."}
	return {"ok": true}


func _valid_weapon_stats(weapons: Variant, shots: int, hits: int, kills: int, damage: float) -> bool:
	if not weapons is Dictionary:
		return false
	var sum_shots := 0
	var sum_hits := 0
	var sum_kills := 0
	var sum_damage := 0.0
	for name in weapons:
		if name not in ["rifle", "pistol"] or not weapons[name] is Dictionary:
			return false
		var stat: Dictionary = weapons[name]
		var weapon_shots := int(stat.get("shots", -1))
		var weapon_hits := int(stat.get("hits", -1))
		var weapon_kills := int(stat.get("kills", -1))
		var weapon_damage := float(stat.get("damage", -1.0))
		if weapon_shots < 0 or weapon_hits < 0 or weapon_hits > weapon_shots or weapon_kills < 0:
			return false
		if not is_finite(weapon_damage) or weapon_damage < 0.0 or weapon_damage > float(weapon_hits) * 100.0:
			return false
		sum_shots += weapon_shots
		sum_hits += weapon_hits
		sum_kills += weapon_kills
		sum_damage += weapon_damage
	return sum_shots == shots and sum_hits == hits and sum_kills == kills and is_equal_approx(sum_damage, damage)


func _load_recorded_match(match_id: String, entries: Array, duplicate: bool) -> Dictionary:
	var rewards: Array[Dictionary] = []
	for entry: Dictionary in entries:
		var player_id := str(entry.get("player_id", ""))
		if not _run("SELECT xp_earned, scrap_earned FROM reward_ledger WHERE match_id = ? AND player_id = ?;", [match_id, player_id]):
			return _error_result(last_error)
		if db.query_result.is_empty():
			return _error_result("Registro parcial de recompensas; requiere revision.")
		var ledger: Dictionary = db.query_result[0]
		var profile := load_profile(player_id)
		if not profile.get("ok", false):
			return profile
		rewards.append({
			"player_id": player_id, "match_id": match_id,
			"xp_earned": int(ledger.xp_earned), "scrap_earned": int(ledger.scrap_earned),
			"profile": profile.profile
		})
	return {"ok": true, "duplicate": duplicate, "rewards": rewards}


func _previous_performance(player_id: String) -> Dictionary:
	if not _run("SELECT matches_played, wins, eliminations, total_damage, total_shots, total_hits, survival_seconds, total_placement FROM profiles WHERE player_id = ?;", [player_id]):
		return _error_result(last_error)
	if db.query_result.is_empty():
		return _error_result("Perfil no encontrado al calcular el rendimiento anterior.")
	var row: Dictionary = db.query_result[0]
	var matches := int(row.matches_played)
	return {
		"ok": true,
		"summary": {
			"matches_played": matches, "wins": int(row.wins),
			"eliminations": int(row.eliminations), "total_damage": float(row.total_damage),
			"accuracy": _percentage(int(row.total_hits), int(row.total_shots)),
			"average_survival": float(row.survival_seconds) / float(matches) if matches > 0 else 0.0,
			"average_placement": float(row.total_placement) / float(matches) if matches > 0 else 0.0
		}
	}


func _profile_from_row(row: Dictionary) -> Dictionary:
	last_error = ""
	var owned: Array = _decode_json(str(row.get("cosmetics_owned_json", "[]")), TYPE_ARRAY, "cosmetics")
	var stored_equipped: Dictionary = _decode_json(str(row.get("cosmetics_equipped_json", "{}")), TYPE_DICTIONARY, "equipped cosmetics")
	var equipped: Dictionary = COSMETIC_CATALOG_SCRIPT.DEFAULT_EQUIPPED.duplicate(true)
	equipped.merge(stored_equipped, true)
	var favorites: Array = _decode_json(str(row.get("cosmetic_favorites_json", "[]")), TYPE_ARRAY, "cosmetic favorites")
	var loadouts: Array = _decode_json(str(row.get("cosmetic_loadouts_json", "[]")), TYPE_ARRAY, "cosmetic loadouts")
	var settings: Dictionary = _decode_json(str(row.get("settings_json", "{}")), TYPE_DICTIONARY, "settings")
	var achievements: Array = _decode_json(str(row.get("achievements_json", "[]")), TYPE_ARRAY, "achievements")
	var challenges: Dictionary = _decode_json(str(row.get("challenges_json", "{}")), TYPE_DICTIONARY, "challenges")
	var mastery: Dictionary = _decode_json(str(row.get("weapon_mastery_json", "{}")), TYPE_DICTIONARY, "weapon mastery")
	if last_error.begins_with("JSON"):
		return _error_result(last_error)
	var history := _load_history(str(row.player_id))
	if not history.ok:
		return history
	return {
		"ok": true,
		"profile": {
			"player_id": str(row.player_id), "username": str(row.username),
			"level": int(row.level), "xp": int(row.xp), "scrap": int(row.scrap),
			"level_progress": int(row.xp) % 500, "next_level_xp": 500,
			"wins": int(row.wins), "eliminations": int(row.eliminations),
			"matches_played": int(row.matches_played), "total_damage": float(row.total_damage),
			"total_shots": int(row.total_shots), "total_hits": int(row.total_hits),
			"accuracy": _percentage(int(row.total_hits), int(row.total_shots)),
			"survival_seconds": float(row.survival_seconds),
			"average_placement": float(row.total_placement) / float(int(row.matches_played)) if int(row.matches_played) > 0 else 0.0,
			"cosmetics_owned": owned, "cosmetics_equipped": equipped,
			"cosmetic_favorites": favorites, "cosmetic_loadouts": loadouts,
			"settings": settings, "achievements": achievements, "challenges": challenges,
			"weapon_mastery": mastery, "history": history.entries,
			"created_at": str(row.get("created_at", "")), "updated_at": str(row.get("updated_at", ""))
		}
	}


func _load_history(player_id: String) -> Dictionary:
	if not _run("SELECT match_id, placement, winner, kills, damage, shots, hits, survival_seconds, blackout_events, weapon_stats_json, xp_earned, scrap_earned, completed_at FROM match_history WHERE player_id = ? ORDER BY completed_at DESC LIMIT 10;", [player_id]):
		return _error_result(last_error)
	var history: Array[Dictionary] = []
	for row: Dictionary in db.query_result:
		var weapons: Dictionary = _decode_json(str(row.weapon_stats_json), TYPE_DICTIONARY, "match weapon stats")
		if weapons.is_empty() and str(row.weapon_stats_json) not in ["{}", ""]:
			return _error_result(last_error)
		history.append({
			"match_id": str(row.match_id), "placement": int(row.placement), "winner": int(row.winner) == 1,
			"kills": int(row.kills), "damage": float(row.damage), "shots": int(row.shots),
			"hits": int(row.hits), "accuracy": _percentage(int(row.hits), int(row.shots)),
			"survival_seconds": float(row.survival_seconds), "blackout_events": int(row.blackout_events),
			"weapon_stats": weapons, "xp_earned": int(row.xp_earned),
			"scrap_earned": int(row.scrap_earned), "completed_at": str(row.completed_at)
		})
	return {"ok": true, "entries": history}


func _decode_json(value: String, expected_type: int, label: String) -> Variant:
	var parsed: Variant = JSON.parse_string(value)
	if parsed == null or typeof(parsed) != expected_type:
		last_error = "JSON invalido en el campo persistente %s." % label
		push_error(last_error)
		return [] if expected_type == TYPE_ARRAY else {}
	return parsed


func _update_achievements(existing: Array, matches: int, wins: int, kills: int) -> Array:
	var result: Array = existing.duplicate(true)
	var unlocked: Dictionary = {}
	for item in result:
		if item is Dictionary:
			unlocked[str(item.get("id", ""))] = true
	var candidates := [
		{"id": "first_match", "condition": matches >= 1},
		{"id": "first_elimination", "condition": kills >= 1},
		{"id": "first_win", "condition": wins >= 1},
		{"id": "veteran_10", "condition": matches >= 10}
	]
	for achievement: Dictionary in candidates:
		if achievement.condition and not unlocked.has(achievement.id):
			result.append({"id": achievement.id, "unlocked_at": _timestamp()})
	return result


func _update_challenges(challenges: Dictionary, total_kills: int, total_survival: float) -> Dictionary:
	var updated := challenges.duplicate(true)
	updated["eliminations_25"] = {
		"progress": mini(total_kills, 25), "target": 25, "complete": total_kills >= 25
	}
	updated["survive_600_seconds"] = {
		"progress": mini(int(total_survival), 600), "target": 600, "complete": total_survival >= 600.0
	}
	return updated


func _new_challenges() -> Dictionary:
	return {
		"eliminations_25": {"progress": 0, "target": 25, "complete": false},
		"survive_600_seconds": {"progress": 0, "target": 600, "complete": false}
	}


func _log_operation(player_id: String, operation_type: String, match_id: String, payload: Dictionary) -> bool:
	return _run("INSERT INTO profile_operations(operation_id, player_id, operation_type, match_id, payload_json, created_at) VALUES(?, ?, ?, ?, ?, ?);", [
		PlayerIdentity.generate_uuid(), player_id, operation_type, match_id, JSON.stringify(payload), _timestamp()
	])


func _create_backup() -> bool:
	if db == null or not FileAccess.file_exists(database_path):
		return true
	var temporary := database_path + ".backup-tmp"
	var backup := database_path + ".bak"
	if FileAccess.file_exists(temporary):
		var remove_error := DirAccess.remove_absolute(temporary)
		if remove_error != OK:
			return _fail("No se pudo limpiar la copia temporal: %s" % error_string(remove_error))
	var escaped_path := temporary.replace("'", "''")
	if not _run("VACUUM INTO '%s';" % escaped_path):
		return false
	if FileAccess.file_exists(backup):
		var backup_remove_error := DirAccess.remove_absolute(backup)
		if backup_remove_error != OK:
			DirAccess.remove_absolute(temporary)
			return _fail("No se pudo rotar la copia SQLite: %s" % error_string(backup_remove_error))
	var rename_error := DirAccess.rename_absolute(temporary, backup)
	if rename_error != OK:
		DirAccess.remove_absolute(temporary)
		return _fail("No se pudo guardar la copia SQLite: %s" % error_string(rename_error))
	return true


func _run(statement: String, bindings: Array = []) -> bool:
	if db == null:
		return _fail("SQLite no esta abierta.")
	var success: bool = db.query_with_bindings(statement, bindings) if not bindings.is_empty() else db.query(statement)
	if not success:
		return _fail("SQLite: %s" % db.error_message)
	return true


func _rollback() -> void:
	if db != null and not db.query("ROLLBACK;"):
		push_error("No se pudo revertir la transaccion SQLite: %s" % db.error_message)


func _percentage(hits: int, shots: int) -> int:
	return int(round(float(hits) * 100.0 / float(shots))) if shots > 0 else 0


func _timestamp() -> String:
	return Time.get_datetime_string_from_system(true)


func _valid_token_hash(token_hash: String) -> bool:
	var regex := RegEx.new()
	return regex.compile("^[0-9a-f]{64}$") == OK and regex.search(token_hash) != null


func validate_username(value: String) -> String:
	var clean := value.strip_edges()
	var regex := RegEx.new()
	if clean.length() < 3 or clean.length() > 20 or regex.compile("^[A-Za-z0-9 _-]+$") != OK:
		return ""
	return clean if regex.search(clean) != null else ""


func _error_result(message: String) -> Dictionary:
	last_error = message
	push_error(message)
	return {"ok": false, "error": message}


func _reject(message: String) -> Dictionary:
	last_error = message
	push_warning(message)
	return {"ok": false, "error": message}


func _fail(message: String) -> bool:
	last_error = message
	push_error(message)
	return false
