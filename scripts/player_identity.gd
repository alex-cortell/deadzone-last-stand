extends RefCounted
class_name PlayerIdentity


static func scope_from_args(args: PackedStringArray) -> String:
	for arg in args:
		if arg.begins_with("--profile-scope="):
			var scope := arg.trim_prefix("--profile-scope=")
			if not _valid_scope(scope):
				push_error("El identificador de perfil local no es valido.")
				return ""
			return scope
	return "default"


static func load_credentials(scope: String) -> Dictionary:
	var config := ConfigFile.new()
	var path := _config_path(scope)
	var error := config.load(path)
	if error == ERR_FILE_NOT_FOUND:
		return {"registered": false}
	if error != OK:
		return {"error": "No se pudo leer la identidad local: %s" % error_string(error)}
	var player_id := str(config.get_value("profile", "player_id", ""))
	var token := str(config.get_value("profile", "token", ""))
	var username := str(config.get_value("profile", "username", ""))
	if player_id.is_empty() != token.is_empty():
		return {"error": "La identidad local esta incompleta; no se ha sobrescrito."}
	return {
		"registered": not player_id.is_empty(),
		"player_id": player_id,
		"token": token,
		"username": username
	}


static func save_credentials(scope: String, player_id: String, token: String, username: String) -> Error:
	if not _valid_scope(scope) or player_id.is_empty() or token.is_empty():
		return ERR_INVALID_PARAMETER
	var config := ConfigFile.new()
	config.set_value("profile", "player_id", player_id)
	config.set_value("profile", "token", token)
	config.set_value("profile", "username", username)
	return config.save(_config_path(scope))


static func save_cosmetic_cache(scope: String, player_id: String, profile: Dictionary) -> Error:
	if not _valid_scope(scope) or not is_valid_uuid(player_id):
		return ERR_INVALID_PARAMETER
	var equipped: Variant = profile.get("cosmetics_equipped", {})
	if not equipped is Dictionary or str(profile.get("player_id", "")) != player_id:
		return ERR_INVALID_DATA
	var config := ConfigFile.new()
	config.set_value("profile", "player_id", player_id)
	config.set_value("profile", "cosmetics_equipped", equipped)
	for key in ["level", "xp", "scrap"]:
		if profile.has(key):
			config.set_value("profile", key, int(profile[key]))
	return config.save(_cosmetic_cache_path(scope))


static func load_cosmetic_cache(scope: String, player_id: String) -> Dictionary:
	if not _valid_scope(scope) or not is_valid_uuid(player_id):
		return {"error": "El perfil local de cosmeticos no es valido."}
	var config := ConfigFile.new()
	var error := config.load(_cosmetic_cache_path(scope))
	if error == ERR_FILE_NOT_FOUND:
		return {"available": false}
	if error != OK:
		return {"error": "No se pudo leer el ultimo equipo sincronizado: %s" % error_string(error)}
	if str(config.get_value("profile", "player_id", "")) != player_id:
		return {"available": false}
	var equipped: Variant = config.get_value("profile", "cosmetics_equipped", {})
	if not equipped is Dictionary:
		return {"error": "El archivo de equipo sincronizado tiene un formato invalido."}
	var cached := {"available": true, "cosmetics_equipped": equipped}
	for key in ["level", "xp", "scrap"]:
		if config.has_section_key("profile", key):
			cached[key] = int(config.get_value("profile", key))
	return cached


static func hash_token(token: String) -> String:
	var context := HashingContext.new()
	if context.start(HashingContext.HASH_SHA256) != OK:
		push_error("No se pudo inicializar SHA-256 para el token del perfil.")
		return ""
	if context.update(token.to_utf8_buffer()) != OK:
		push_error("No se pudo calcular SHA-256 para el token del perfil.")
		return ""
	return context.finish().hex_encode()


static func generate_token() -> String:
	return Crypto.new().generate_random_bytes(32).hex_encode()


static func generate_uuid() -> String:
	var bytes := Crypto.new().generate_random_bytes(16)
	bytes[6] = (int(bytes[6]) & 0x0f) | 0x40
	bytes[8] = (int(bytes[8]) & 0x3f) | 0x80
	var hex := bytes.hex_encode()
	return "%s-%s-%s-%s-%s" % [
		hex.substr(0, 8), hex.substr(8, 4), hex.substr(12, 4),
		hex.substr(16, 4), hex.substr(20, 12)
	]


static func is_valid_uuid(value: String) -> bool:
	var regex := RegEx.new()
	if regex.compile("^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$") != OK:
		push_error("No se pudo compilar el validador de UUID.")
		return false
	return regex.search(value.to_lower()) != null


static func _valid_scope(scope: String) -> bool:
	var regex := RegEx.new()
	if regex.compile("^[a-zA-Z0-9_-]{1,32}$") != OK:
		push_error("No se pudo compilar el validador del perfil local.")
		return false
	return regex.search(scope) != null


static func _config_path(scope: String) -> String:
	if not _valid_scope(scope):
		push_error("No se puede construir una ruta para el perfil local.")
		return "user://invalid-profile.cfg"
	if scope == "default":
		return "user://player_identity.cfg"
	return "user://player_identity_%s.cfg" % scope


static func _cosmetic_cache_path(scope: String) -> String:
	if scope == "default":
		return "user://cosmetic_profile_cache.cfg"
	return "user://cosmetic_profile_cache_%s.cfg" % scope
