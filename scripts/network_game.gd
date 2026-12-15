extends Node2D

const ROYALE_PHYSICS := preload("res://scripts/royale_physics.gd")
var royale_world: Node3D
var crosshair: Label
var mouse_sensitivity := 0.0025

const PORT := 19090
const WEB_PORT := 19092
const LOOT_TYPE_BITS := 4
const LOOT_TYPE_MASK := (1 << LOOT_TYPE_BITS) - 1
const MAX_PLAYERS := 16
const MAX_SNAPSHOT_CHUNK_BYTES := 1100
const MAX_SNAPSHOT_CHUNKS := 64
const COSMETIC_SLOT_ORDER := [
	"outfit", "helmet", "mask", "backpack", "gloves", "boots", "weapon_skin",
	"parachute", "contrail", "gesture", "celebration", "banner", "emblem", "title"
]
const INPUT_INTERVAL := 0.05
const WEB_INPUT_INTERVAL := 1.0 / 30.0
const INPUT_TIMEOUT_MS := 500
const ROUND_DURATION := 180.0
const COUNTDOWN_DURATION := 3.0
const DROPSHIP_ROUTE_DURATION := 8.0
const FREEFALL_SPEED := 42.0
const FREEFALL_ENTRY_SPEED := 28.0
const FREEFALL_ACCELERATION := 100.0
const BOT_TURN_SPEED := 8.0
const PARACHUTE_SPEED := 18.0
const DEPLOYMENT_HORIZONTAL_SPEED := 200.0
const DEPLOYMENT_HORIZONTAL_ACCELERATION := 275.0
const PARACHUTE_BRAKING := 48.0
const PARACHUTE_GLIDE_SPEED := 200.0
const PARACHUTE_GLIDE_ACCELERATION := 165.0
const AUTO_PARACHUTE_ALTITUDE := 36.0
const RARITY_AMMO := {
	"common": 12, "uncommon": 16, "rare": 20, "epic": 24, "legendary": 28, "experimental": 32
}
const RARITY_ORDER := ["common", "uncommon", "rare", "epic", "legendary", "experimental"]
const CONTAINER_TYPES := [
	"standard_chest", "military_chest", "legendary_chest", "experimental_chest",
	"blackout_chest", "ammo_crate", "medical_crate", "equipment_crate",
	"abandoned_pack", "safe", "airdrop"
]
# Clear floor positions with room for an operator and the loot in front.
const CONTAINER_POSITIONS := [
	Vector2(-934, -470), Vector2(-585, -634), Vector2(-816, -432),
	Vector2(-500, -372), Vector2(575, -632), Vector2(728, -590),
	Vector2(528, -360), Vector2(-850, 330), Vector2(-610, 552),
	Vector2(410, 354), Vector2(850, 523)
]
const RARITY_LABELS := {
	"common": "COMUN", "uncommon": "POCO COMUN", "rare": "RARO",
	"epic": "EPICO", "legendary": "LEGENDARIO", "experimental": "EXPERIMENTAL"
}
const BLACKOUT_START := 30.0
const BLACKOUT_DURATION := 35.0
const PROFILE_DATABASE_SCRIPT := preload("res://scripts/profile_database.gd")
const PLAYER_IDENTITY_SCRIPT := preload("res://scripts/player_identity.gd")
const COSMETIC_CATALOG_SCRIPT := preload("res://scripts/cosmetic_catalog.gd")
const SMOKE_LAYER_SCRIPT := preload("res://scripts/smoke_cloud_layer.gd")
const PERFORMANCE_SETTINGS := preload("res://scripts/performance_settings.gd")
const REWARD_RETRY_INTERVAL := 3.0
const SPAWNS := [
	Vector2(-250, 0), Vector2(250, 0), Vector2(0, -350), Vector2(0, 350),
	Vector2(-600, -400), Vector2(600, -400), Vector2(-600, 450), Vector2(600, 450),
	Vector2(-700, -150), Vector2(700, -150), Vector2(-700, 150), Vector2(700, 150),
	Vector2(-200, -450), Vector2(200, -500), Vector2(-450, 470), Vector2(350, 470)
]

var server_mode := false
var connected := false
var participants: Array[int] = []
var actors: Dictionary = {}
var inputs: Dictionary = {}
var match_stats: Dictionary = {}
var placements: Dictionary = {}
var match_results: Dictionary = {}
var session_progress: Dictionary = {}
var round_roster_size := 0
var phase := "lobby"
var owner_id := 0
var winner_id := 0
var eliminated: Array[int] = []
var round_time := 0.0
var zone_radius := 750.0
var send_timer := 0.0
var sequence := 0
var status: Label
var web_room_panel: PanelContainer
var web_connection_failed := false
var performance_monitor: Label
const RoyaleHUD := preload("res://scripts/royale_hud.gd")
var royale_hud: RoyaleHUD
var camera: Camera2D
var snapshots: Dictionary = {}
var latest_snapshot: Dictionary = {}
var queued_web_snapshot: Dictionary = {}
var result_data: Dictionary = {}
var tracers: Array[Dictionary] = []
var tracer_revision := 0
var loot: Dictionary = {}
var loot_rarity: Dictionary = {}
var loot_kind: Dictionary = {}
var loot_data: Dictionary = {}
var loot_amount: Dictionary = {}
var loot_visual_code: Dictionary = {}
var containers: Dictionary = {}
var container_open_progress: Dictionary = {}
var container_visuals: Dictionary = {}
var next_loot_id := 100
var inventory_overlay
var smoke_layer: SmokeCloudLayer
var smoke_clouds: Array[Dictionary] = []
var auto_pickup_enabled := false
var proximity_beacon_timer := 0.0
var opening_container_ids: Array[int] = []
var connection_message := "Conectando..."
var arena: IronDistrict
var fill_bots := false
var bot_brain: DistrictBotBrain
var bot_ids: Array[int] = []
var snapshot_sequence := 0
var pending_snapshot_sequence := -1
var completed_snapshot_sequence := -1
var pending_snapshot_parts: Dictionary = {}
var pending_snapshot_total := 0
var blackout_started := false
var blackout_active := false
var blackout_elapsed := 0.0
var blackout_door_locked := false
var countdown_remaining := 0.0
var deployment_loading: Control
var previous_server_relay := true
var dropship_elapsed := 0.0
var dropship_from := Vector2(-1150, -420)
var dropship_to := Vector2(1150, 420)
var dropship_position := Vector2.ZERO
var round_rng := RandomNumberGenerator.new()
var result_overlay: Control
var elimination_overlay_dismissed := false
var result_overlay_state := ""
var spectator_target := 0
var profile_database
var profile_overlay
var profile_button: Button
var cosmetic_store_overlay
var cosmetic_store_button: Button
var cosmetic_initial_tab := ""
var profile_scope := "default"
var profile_authenticated := false
var ephemeral_profiles := false
var hosted_ready_path := ""
var profile_status_message := "AUTENTICANDO PERFIL..."
var profile_data: Dictionary = {}
var profile_id_by_peer: Dictionary = {}
var profile_peer_by_id: Dictionary = {}
var profile_token_hash_by_peer: Dictionary = {}
var profile_auth_attempts: Dictionary = {}
var profile_data_by_peer: Dictionary = {}
var current_match_id := ""
var pending_match_payload: Dictionary = {}
var pending_match_results: Dictionary = {}
var pending_reward_timer := 0.0
var pending_recovery_blocked := false
var modern_view: Node3D
var reference_mode := false
var pages_solo := false
var graphics_quality := "medium"
var graphics_selector: OptionButton
var graphics_label: Label
var full_match_test_mode := false
var full_match_test_time_scale := 1.0
var test_tick_count := 0
var test_tick_total_usec := 0
var test_tick_max_usec := 0
var test_snapshot_count := 0
var test_snapshot_chunk_count := 0
var test_snapshot_payload_bytes := 0
var test_snapshot_chunk_max_bytes := 0
var full_match_test_result_acks: Dictionary = {}
var pending_reward_directory_override := ""
var managed_match_lease := ""
var managed_lease_timer := 0.0
const PRIVATE_ROOM_RELAY := preload("res://scripts/private_room_relay.gd")
var room_roster := PackedStringArray()
var last_sent_room_roster := PackedStringArray()
var auto_start_local_match := false
var bot_difficulty := 0
var bot_fill_target := 8
var next_bot_audible_steps: Dictionary = {}


const RETRY_DELAYS := [1.0, 3.0, 7.0]
var connection_endpoints: Array[Dictionary] = []
var connection_index := 0
var connection_retry := 0
var connection_deadline := 0
var reconnect_at := 0
var connection_generation := 0
var last_snapshot_received := 0
var local_profile_scope := ""
var next_match_render_msec := 0
var next_web_quality_check_msec := 0
var web_render_scale_reduced := false
var local_prediction_movement := Vector2.ZERO
var local_prediction_velocity := Vector2.ZERO
var local_prediction_aim := Vector2.RIGHT
var local_prediction_active := false


var lan_match: Dictionary = {}


func _ready() -> void:
	round_rng.randomize()
	arena = IronDistrict.new()
	arena.show_behind_parent = true
	add_child(arena)
	var args := OS.get_cmdline_user_args()
	pages_solo = OS.has_feature("web") and bool(get_tree().get_meta("pages_solo_match", false))
	if pages_solo:
		get_tree().remove_meta("pages_solo_match")
	reference_mode = not OS.has_feature("dedicated_server") and (bool(get_meta("reference_mode", false)) or args.has("--reference") or pages_solo)
	server_mode = OS.has_feature("dedicated_server") or args.has("--server") or reference_mode
	full_match_test_mode = server_mode and args.has("--test-full-match")
	var bind_address := "127.0.0.1"
	var private_address := ""
	var private_requested := false
	var invitees := PackedStringArray()
	for arg in args:
		if arg.begins_with("--bind="):
			bind_address = arg.trim_prefix("--bind=")
		elif arg.begins_with("--private-room="):
			private_requested = true
			private_address = arg.trim_prefix("--private-room=")
		elif arg.begins_with("--allow-peer="):
			var invitee := arg.trim_prefix("--allow-peer=")
			if not invitees.has(invitee):
				invitees.append(invitee)
		elif arg.begins_with("--test-simulation-scale="):
			full_match_test_time_scale = clampf(float(arg.trim_prefix("--test-simulation-scale=")), 1.0, 8.0)
		elif arg.begins_with("--match-lease=") and server_mode:
			var supplied := arg.trim_prefix("--match-lease=")
			if supplied.begins_with(LocalMatchSession.LEASE_PREFIX) and supplied.get_file() == supplied.trim_prefix("user://"):
				managed_match_lease = supplied
		elif arg.begins_with("--bot-fill="):
			var count := arg.trim_prefix("--bot-fill=")
			if count.is_valid_int():
				bot_fill_target = clampi(int(count), 2, MAX_PLAYERS)
		elif arg.begins_with("--bot-difficulty="):
			var level := arg.trim_prefix("--bot-difficulty=")
			if level.is_valid_int():
				bot_difficulty = clampi(int(level), 0, 4)
		elif arg.begins_with("--pending-rewards-dir="):
			pending_reward_directory_override = arg.trim_prefix("--pending-rewards-dir=")
	if server_mode and bind_address != "127.0.0.1":
		push_error("El servidor experimental solo admite loopback (127.0.0.1).")
		get_tree().quit(2)
		return
	profile_scope = PLAYER_IDENTITY_SCRIPT.scope_from_args(args)
	if not server_mode and get_tree().has_meta("lan_match"):
		lan_match = get_tree().get_meta("lan_match")
		get_tree().remove_meta("lan_match")
	if get_tree().has_meta("auto_start_local_match"):
		auto_start_local_match = bool(get_tree().get_meta("auto_start_local_match"))
		get_tree().remove_meta("auto_start_local_match")
	if get_tree().has_meta("cosmetic_store_tab"):
		cosmetic_initial_tab = str(get_tree().get_meta("cosmetic_store_tab"))
		get_tree().remove_meta("cosmetic_store_tab")
	multiplayer.peer_connected.connect(_peer_connected)
	multiplayer.peer_disconnected.connect(_peer_disconnected)
	multiplayer.connected_to_server.connect(_connected_to_server)
	multiplayer.connection_failed.connect(_connection_failed)
	multiplayer.server_disconnected.connect(_server_disconnected)
	if reference_mode:
		build_hud()
		_start_reference_match()
		return
	var web_transport := OS.has_feature("web") or args.has("--web-server") or args.has("--web-client")
	if server_mode and OS.has_feature("web"):
		get_tree().quit(2)
		return
	var peer: MultiplayerPeer
	var error: Error
	if server_mode:
		ephemeral_profiles = web_transport and args.has("--ephemeral-profiles")
		if web_transport:
			hosted_ready_path = OS.get_environment("DEADZONE_READY_FILE")
		profile_database = PROFILE_DATABASE_SCRIPT.new()
		var database_path := ProjectSettings.globalize_path("user://profiles.sqlite3")
		for arg in args:
			if arg.begins_with("--profile-db="):
				database_path = arg.trim_prefix("--profile-db=")
		if not profile_database.open(database_path):
			push_error("No se pudo abrir la base persistente de perfiles: %s" % profile_database.last_error)
			get_tree().quit(1)
			return
		pending_recovery_blocked = not recover_pending_rewards()
		var scene_multiplayer: SceneMultiplayer = multiplayer
		previous_server_relay = scene_multiplayer.server_relay
		scene_multiplayer.server_relay = false
		if web_transport:
			var socket := WebSocketMultiplayerPeer.new()
			socket.handshake_timeout = 4.0
			error = socket.create_server(WEB_PORT, bind_address)
			peer = socket
		else:
			var enet := ENetMultiplayerPeer.new()
			enet.set_bind_ip(bind_address)
			error = enet.create_server(PORT, MAX_PLAYERS)
			peer = enet
	else:
		_configure_client_connection(args, web_transport)
		build_hud()
		_begin_connection()
		return
	if error != OK:
		push_error("No se pudo iniciar el transporte: %s" % error_string(error))
		get_tree().quit(1)
		return
	if server_mode and private_requested and not web_transport:
		var relay := PRIVATE_ROOM_RELAY.new()
		var relay_error := relay.start_private(private_address, invitees, PORT)
		if relay_error != OK:
			relay.free()
			peer.close()
			push_error("No se pudo abrir la sala privada. Comprueba la IP local y las IP invitadas de Tailscale: %s" % error_string(relay_error))
			get_tree().quit(2)
			return
		add_child(relay)
		print("Sala privada escuchando en %s:%d UDP para %d IP invitadas" % [private_address, relay.PUBLIC_PORT, invitees.size()])
	multiplayer.multiplayer_peer = peer
	if server_mode:
		if not managed_match_lease.is_empty():
			if not FileAccess.file_exists(managed_match_lease):
				get_tree().quit(1)
				return
			var ready_file := FileAccess.open(managed_match_lease + ".ready", FileAccess.WRITE)
			if ready_file == null:
				get_tree().quit(1)
				return
			ready_file.store_string("READY")
			ready_file.close()
			fill_bots = true
		if not hosted_ready_path.is_empty():
			var readiness := FileAccess.open(hosted_ready_path, FileAccess.WRITE)
			if readiness == null:
				push_error("No se pudo indicar que la sala está lista.")
				get_tree().quit(1)
				return
			readiness.close()
		if web_transport:
			print("Servidor web escuchando en 127.0.0.1:%d TCP" % WEB_PORT)
		else:
			print("Servidor experimental escuchando en %s:%d UDP" % [bind_address, PORT])
		if full_match_test_mode:
			print("FULL_MATCH_TEST_MODE scale=%.2f" % full_match_test_time_scale)


var match_audio: Node


var web_room_backdrop: TextureRect


func build_hud() -> void:
	if DisplayServer.get_name() != "headless":
		match_audio = preload("res://scripts/match_audio.gd").new()
		add_child(match_audio)
	camera = Camera2D.new()
	camera.limit_left = int(IronDistrict.BOUNDS.position.x)
	camera.limit_top = int(IronDistrict.BOUNDS.position.y)
	camera.limit_right = int(IronDistrict.BOUNDS.end.x)
	camera.limit_bottom = int(IronDistrict.BOUNDS.end.y)
	add_child(camera)
	var use_3d_view := auto_start_local_match or not OS.get_cmdline_user_args().has("--visual-2d")
	if use_3d_view:
		_build_modern_25d_view()
	var canvas := CanvasLayer.new()
	canvas.layer = 2
	add_child(canvas)
	smoke_layer = SMOKE_LAYER_SCRIPT.new()
	smoke_layer.z_index = 5
	add_child(smoke_layer)
	smoke_layer.visible = not use_3d_view
	if not pages_solo and (OS.has_feature("web") or "--web-client" in OS.get_cmdline_user_args() or (not connection_endpoints.is_empty() and connection_endpoints.back().has("url")) or not lan_match.is_empty()):
		web_room_backdrop = TextureRect.new()
		web_room_backdrop.texture = preload("res://assets/ui/multiplayer_lobby.jpg")
		web_room_backdrop.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		web_room_backdrop.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		web_room_backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
		web_room_backdrop.z_index = -1
		canvas.add_child(web_room_backdrop)
		web_room_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		web_room_panel = preload("res://scripts/web_room_panel.gd").new()
		if not lan_match.is_empty():
			web_room_panel.lan_address = str(lan_match.address)
		canvas.add_child(web_room_panel)
		web_room_panel.start_requested.connect(func(): request_start.rpc_id(1))
		web_room_panel.bots_requested.connect(func(): request_toggle_bots.rpc_id(1))
		web_room_panel.retry_requested.connect(_retry_web_room)
		web_room_panel.leave_requested.connect(_return_to_bastion)
	result_overlay = load("res://scripts/match_result_overlay.gd").new()
	canvas.add_child(result_overlay)
	result_overlay.action_requested.connect(_on_result_action)
	profile_overlay = load("res://scripts/profile_overlay.gd").new()
	canvas.add_child(profile_overlay)
	profile_overlay.close_requested.connect(_close_profile_overlay)
	profile_overlay.username_requested.connect(_request_profile_rename)
	cosmetic_store_overlay = load("res://scripts/cosmetic_store_overlay.gd").new()
	canvas.add_child(cosmetic_store_overlay)
	cosmetic_store_overlay.close_requested.connect(_close_cosmetic_store)
	cosmetic_store_overlay.purchase_requested.connect(_request_cosmetic_purchase)
	cosmetic_store_overlay.equip_requested.connect(_request_cosmetic_equip)
	cosmetic_store_overlay.favorite_requested.connect(_request_cosmetic_favorite)
	cosmetic_store_overlay.save_loadout_requested.connect(_request_cosmetic_loadout_save)
	cosmetic_store_overlay.apply_loadout_requested.connect(_request_cosmetic_loadout_apply)
	inventory_overlay = load("res://scripts/inventory_overlay.gd").new()
	canvas.add_child(inventory_overlay)
	inventory_overlay.action_requested.connect(_request_inventory_action)
	inventory_overlay.auto_pickup_changed.connect(_set_auto_pickup)
	inventory_overlay.close_requested.connect(_close_inventory_overlay)
	auto_pickup_enabled = inventory_overlay.auto_pickup_enabled
	cosmetic_store_button = Button.new()
	cosmetic_store_button.text = "TAQUILLA / SCRAP"
	cosmetic_store_button.position = Vector2(835, 20)
	cosmetic_store_button.size = Vector2(198, 42)
	cosmetic_store_button.add_theme_font_override("font", preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf"))
	cosmetic_store_button.add_theme_font_size_override("font_size", 18)
	cosmetic_store_button.add_theme_color_override("font_color", Color("e6e5d9"))
	cosmetic_store_button.disabled = true
	cosmetic_store_button.pressed.connect(_open_cosmetic_store.bind("store"))
	canvas.add_child(cosmetic_store_button)
	profile_button = Button.new()
	profile_button.text = "PERFIL  /  F2"
	profile_button.position = Vector2(1050, 20)
	profile_button.size = Vector2(190, 42)
	profile_button.add_theme_font_override("font", preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf"))
	profile_button.add_theme_font_size_override("font_size", 18)
	profile_button.add_theme_color_override("font_color", Color("e6e5d9"))
	profile_button.disabled = true
	profile_button.pressed.connect(_toggle_profile_overlay)
	canvas.add_child(profile_button)
	if modern_view != null:
		_build_graphics_selector(canvas)
	status = Label.new()
	status.position = Vector2(24, 20)
	status.add_theme_font_size_override("font_size", 20)
	status.add_theme_constant_override("outline_size", 5)
	status.add_theme_font_override("font", preload("res://assets/fonts/BarlowCondensed-Regular.ttf"))
	status.add_theme_color_override("font_color", Color("e1e2cf"))
	canvas.add_child(status)
	if modern_view != null and not reference_mode:
		crosshair = Label.new()
		crosshair.text = "+"
		crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
		crosshair.add_theme_constant_override("outline_size", 5)
		canvas.add_child(crosshair)
		crosshair.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		crosshair.hide()
		royale_hud = RoyaleHUD.new()
		royale_hud.name = "RoyaleHUD"
		royale_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
		canvas.add_child(royale_hud)
		royale_hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		royale_hud.hide()
		var preferences := ConfigFile.new()
		if preferences.load("user://bastion_preview.cfg") == OK:
			mouse_sensitivity *= clampf(float(preferences.get_value("camera", "mouse_scale", 1.0)), 0.5, 2.0)

	if not server_mode:
		if DisplayServer.get_name() != "headless":
			performance_monitor = load("res://scripts/performance_monitor.gd").new()
			canvas.add_child(performance_monitor)
		deployment_loading = preload("res://scripts/deployment_loading.gd").new()
		canvas.add_child(deployment_loading)


func _build_modern_25d_view() -> void:
	arena.visible = false
	var world_layer := CanvasLayer.new()
	world_layer.name = "TACTICAL_3D_LAYER"
	world_layer.layer = 1
	add_child(world_layer)
	var viewport_root := Control.new()
	viewport_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	world_layer.add_child(viewport_root)
	var viewport_container := SubViewportContainer.new()
	viewport_container.name = "TACTICAL_3D_VIEW"
	viewport_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	viewport_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	viewport_container.stretch = true
	viewport_container.stretch_shrink = 1
	viewport_root.add_child(viewport_container)
	var viewport := SubViewport.new()
	viewport.name = "TACTICAL_3D_RENDER_TARGET"
	viewport.size = Vector2i(1280, 720)
	viewport.msaa_3d = Viewport.MSAA_2X
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	viewport.handle_input_locally = false
	viewport.world_2d = World2D.new()
	viewport.own_world_3d = true
	viewport.audio_listener_enable_3d = true
	viewport_container.add_child(viewport)
	modern_view = load("res://scripts/modern_25d_view.gd").new()
	modern_view.name = "MODERN_25D_VIEW"
	viewport.add_child(modern_view)
	modern_view.configure(self, reference_mode)
	camera.enabled = false


func _build_graphics_selector(canvas: CanvasLayer) -> void:
	graphics_label = Label.new()
	graphics_label.text = "CALIDAD"
	graphics_label.position = Vector2(1050, 72)
	graphics_label.add_theme_font_override("font", preload("res://assets/fonts/BarlowCondensed-Regular.ttf"))
	graphics_label.add_theme_font_size_override("font_size", 12)
	graphics_label.add_theme_color_override("font_color", Color("d7a977"))
	canvas.add_child(graphics_label)
	graphics_selector = OptionButton.new()
	graphics_selector.position = Vector2(1050, 88)
	graphics_selector.size = Vector2(190, 32)
	graphics_selector.add_theme_font_override("font", preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf"))
	graphics_selector.add_theme_font_size_override("font_size", 16)
	for quality_name in PERFORMANCE_SETTINGS.QUALITY_NAMES:
		graphics_selector.add_item(quality_name)
	graphics_quality = _load_graphics_quality()
	graphics_selector.select(PERFORMANCE_SETTINGS.QUALITY_LEVELS.find(graphics_quality))
	graphics_selector.item_selected.connect(_on_graphics_quality_selected)
	canvas.add_child(graphics_selector)
	modern_view.set_graphics_quality(graphics_quality)


func _load_graphics_quality() -> String:
	var args := OS.get_cmdline_user_args()
	for arg in args:
		if arg.begins_with("--graphics-quality="):
			var command_quality := arg.trim_prefix("--graphics-quality=").to_lower()
			if command_quality in PERFORMANCE_SETTINGS.QUALITY_LEVELS:
				return command_quality
	return PERFORMANCE_SETTINGS.quality(PERFORMANCE_SETTINGS.read(), _uses_lan_graphics())


func _uses_lan_graphics() -> bool:
	return not lan_match.is_empty() or PERFORMANCE_SETTINGS.browser_lan()


func _on_graphics_quality_selected(index: int) -> void:
	if index < 0 or index >= PERFORMANCE_SETTINGS.QUALITY_LEVELS.size():
		return
	graphics_quality = PERFORMANCE_SETTINGS.QUALITY_LEVELS[index]
	modern_view.set_graphics_quality(graphics_quality)
	var config := PERFORMANCE_SETTINGS.read()
	config.set_value("graphics", "lan_quality" if _uses_lan_graphics() else "quality", graphics_quality)
	PERFORMANCE_SETTINGS.save(config)


func _start_reference_match() -> void:
	connection_message = "REFERENCE SCENE  //  WASD MOVER  ·  RATON APUNTAR  ·  CLICK DISPARAR"
	participants = [1]
	owner_id = 1
	fill_bots = true
	start_round()
	if pages_solo:
		return
	var reference_spawns := [
		Vector2(-820, -620), Vector2(-730, -610), Vector2(-900, -535),
		Vector2(-520, -300), Vector2(480, -350), Vector2(-500, 520),
		Vector2(550, 510), Vector2(920, 580)
	]
	for index in actors.size():
		var id := 1 if index == 0 else -index
		var actor: NetworkOperator = actors[id]
		actor.position = reference_spawns[index]
		actor.deployment_state = "landed"
		actor.altitude = 0.0
		actor.collision_layer = 2
		inputs[id].time = Time.get_ticks_msec()
	phase = "playing"
	round_time = 0.0
	if status != null:
		status.text = connection_message


func _peer_connected(id: int) -> void:
	if not server_mode:
		return
	if phase != "lobby" or participants.size() >= MAX_PLAYERS:
		multiplayer.multiplayer_peer.disconnect_peer(id)
		return
	participants.append(id)
	profile_auth_attempts[id] = 0
	print("Jugador conectado: %d (%d/%d)" % [id, participants.size(), MAX_PLAYERS])


func _peer_disconnected(id: int) -> void:
	if not server_mode or not participants.has(id):
		return
	participants.erase(id)
	inputs.erase(id)
	var preserve_profile_for_match := phase == "playing" and match_stats.has(id)
	if not preserve_profile_for_match:
		_release_profile_session(id)
	if actors.has(id):
		var actor: NetworkOperator = actors[id]
		if actor.alive and phase == "playing":
			record_elimination(id, 0)
		if royale_world != null:
			royale_world.remove_operator(actor)
		actor.queue_free()
		actors.erase(id)
	if owner_id == id:
		owner_id = 0
		for peer_id in participants:
			if profile_id_by_peer.has(peer_id):
				owner_id = peer_id
				break
	print("Jugador desconectado: %d" % id)
	if phase == "playing":
		check_round_end()
		if phase == "finished":
			_release_profile_session(id)
	elif phase == "countdown" and not can_start_round():
		reset_to_lobby()
	if participants.is_empty():
		reset_to_lobby()


func _configure_client_connection(args: PackedStringArray, web_transport: bool) -> void:
	var address := "127.0.0.1"
	var port := PORT
	var secure_url := ""
	var explicit_udp := false
	local_profile_scope = profile_scope
	for arg in args:
		if arg.begins_with("--connect="):
			address = arg.trim_prefix("--connect=")
			explicit_udp = true
		elif arg.begins_with("--connect-port="):
			var value := arg.trim_prefix("--connect-port=")
			port = value.to_int() if value.is_valid_int() else 0
			explicit_udp = true
		elif arg.begins_with("--secure-room="):
			secure_url = arg.trim_prefix("--secure-room=")
	if not lan_match.is_empty():
		var host: bool = lan_match.host
		connection_endpoints.append({
			"address": "127.0.0.1" if host else lan_match.address,
			"port": PORT if host else PRIVATE_ROOM_RELAY.LAN_PORT,
		})
		if not host:
			local_profile_scope = ("lan-" + (local_profile_scope + "|" + str(lan_match.address)).sha256_text()).substr(0, 32)
		return
	if OS.has_feature("web"):
		var url := str(JavaScriptBridge.eval("new URL('socket', window.location.href).href"))
		connection_endpoints.append({"url": "ws" + url.substr(4)})
	elif web_transport:
		connection_endpoints.append({"url": "ws://%s:%d" % [address, WEB_PORT]})
	else:
		connection_endpoints.append({"address": address, "port": port})
	# A native fallback is explicitly configured by the room operator.
	if not OS.has_feature("web") and not secure_url.is_empty():
		var pattern := RegEx.create_from_string("^wss://([A-Za-z0-9.-]+)(:[0-9]{1,5})?(/[A-Za-z0-9_-]{32,64}/socket)$")
		var match_url := pattern.search(secure_url)
		if match_url != null:
			var port_suffix := match_url.get_string(2)
			if port_suffix.is_empty() or port_suffix == ":443":
				port_suffix = ""
			elif not port_suffix.substr(1).to_int() in range(1, 65536):
				return
			connection_endpoints.append({
				"url": secure_url,
				"origin": "https://" + match_url.get_string(1) + port_suffix,
			})
			if not explicit_udp and not web_transport:
				connection_endpoints.pop_front()


func _begin_connection() -> void:
	connection_generation += 1
	reconnect_at = 0
	web_connection_failed = false
	var endpoint := connection_endpoints[connection_index]
	var peer: MultiplayerPeer
	var error: Error
	profile_scope = local_profile_scope
	if endpoint.has("url"):
		var socket := WebSocketMultiplayerPeer.new()
		socket.handshake_timeout = 8.0
		if endpoint.has("origin"):
			socket.handshake_headers = PackedStringArray(["Origin: " + endpoint.origin])
			# Never present a LAN profile token to a different authority.
			profile_scope = ("wss-" + (local_profile_scope + endpoint.origin).sha256_text()).substr(0, 32)
		error = socket.create_client(endpoint.url)
		peer = socket
		connection_message = "Conectando por WSS…" if endpoint.url.begins_with("wss:") else "Conectando por WebSocket…"
	else:
		var enet := ENetMultiplayerPeer.new()
		var port: int = endpoint.port
		error = enet.create_client(endpoint.address, port) if port > 0 and port <= 65535 and not endpoint.address.is_empty() else ERR_INVALID_PARAMETER
		peer = enet
		connection_message = "Conectando por ENet (UDP)…"
	if error != OK:
		peer.close()
		_handle_connection_loss("No se pudo iniciar el transporte (%s)." % error_string(error))
		return
	multiplayer.multiplayer_peer = peer
	connection_deadline = Time.get_ticks_msec() + (9000 if endpoint.has("url") else 4000)


func _poll_connection() -> void:
	var now := Time.get_ticks_msec()
	if profile_authenticated and now - last_snapshot_received > 12000:
		_handle_connection_loss("La sala dejó de enviar datos de partida.")
		return
	if reconnect_at > 0 and now >= reconnect_at:
		_begin_connection()
	elif connection_deadline > 0 and now >= connection_deadline:
		var reason := "El servidor no respondió al validar el perfil." if connected else "El transporte agotó el tiempo de espera."
		_handle_connection_loss(reason)


func _handle_connection_loss(reason: String) -> void:
	if connection_endpoints.is_empty() or reconnect_at > 0:
		return
	var was_connected := connected
	var peer := multiplayer.multiplayer_peer
	multiplayer.multiplayer_peer = null
	if peer != null:
		peer.close()
	connection_deadline = 0
	_reset_client_connection_state()
	connection_message = reason
	if not was_connected and connection_index + 1 < connection_endpoints.size():
		connection_index += 1
		reconnect_at = Time.get_ticks_msec() + 1
	elif connection_retry < RETRY_DELAYS.size():
		reconnect_at = Time.get_ticks_msec() + int(RETRY_DELAYS[connection_retry] * 1000)
		connection_retry += 1
		connection_message += " Reintentando (%d/%d)…" % [connection_retry, RETRY_DELAYS.size()]
	else:
		web_connection_failed = true
		_probe_gateway(connection_generation)
	push_warning(connection_message)


func _probe_gateway(generation: int) -> void:
	var endpoint := connection_endpoints[connection_index]
	if not endpoint.has("url") or not endpoint.url.ends_with("/socket"):
		return
	var probe := HTTPRequest.new()
	probe.timeout = 4.0
	add_child(probe)
	var url: String = ("http" + endpoint.url.substr(2)).trim_suffix("socket") + "health"
	var error := probe.request(url)
	if error != OK:
		probe.queue_free()
		return
	probe.request_completed.connect(func(result: int, code: int, _headers: PackedStringArray, body: PackedByteArray):
		probe.queue_free()
		if generation != connection_generation or connected:
			return
		if result == HTTPRequest.RESULT_SUCCESS and body.get_string_from_utf8() == "DEADZONE_READY" and code == 200:
			connection_message += " La web y el puerto de juego responden. No se completó la conexión WebSocket o el acceso a la sala."
		elif result == HTTPRequest.RESULT_SUCCESS and body.get_string_from_utf8() == "DEADZONE_UNAVAILABLE" and code == 503:
			connection_message += " La web está accesible, pero el servidor de partida está detenido."
		elif result == HTTPRequest.RESULT_CANT_RESOLVE:
			connection_message += " No se pudo resolver el nombre del servidor."
		elif result == HTTPRequest.RESULT_TLS_HANDSHAKE_ERROR:
			connection_message += " Falló la verificación TLS."
		else:
			connection_message += " No se pudo comprobar el servidor web desde esta red."
	)


func _connected_to_server() -> void:
	connected = true
	connection_deadline = Time.get_ticks_msec() + 8000
	connection_message = "Conectado; validando perfil..."
	profile_authenticated = false
	profile_status_message = "AUTENTICANDO PERFIL..."
	var credentials: Dictionary = PLAYER_IDENTITY_SCRIPT.load_credentials(profile_scope)
	if credentials.has("error"):
		connection_deadline = 0
		profile_status_message = str(credentials.error)
		connection_message = profile_status_message
		web_connection_failed = true
		push_warning(profile_status_message)
		return
	var player_id := str(credentials.get("player_id", ""))
	var token := str(credentials.get("token", ""))
	request_profile_auth.rpc_id(1, player_id, token)


func _connection_failed() -> void:
	_handle_connection_loss("No se pudo establecer la conexión de juego.")


func _server_disconnected() -> void:
	_handle_connection_loss("Se perdió la conexión con la sala.")


func _reset_client_connection_state() -> void:
	connected = false
	if performance_monitor != null:
		performance_monitor.rtt_ms = -1
	if deployment_loading != null:
		deployment_loading.hide()
	profile_authenticated = false
	room_roster.clear()
	if inventory_overlay != null:
		_close_inventory_overlay()
	for overlay: Control in [profile_overlay, cosmetic_store_overlay, result_overlay]:
		if overlay != null:
			overlay.hide()
	if royale_hud != null and royale_hud.map_open:
		royale_hud.toggle_map()
	phase = "lobby"
	snapshots.clear()
	latest_snapshot.clear()
	queued_web_snapshot.clear()
	pending_snapshot_parts.clear()
	pending_snapshot_sequence = -1
	completed_snapshot_sequence = -1
	spectator_target = 0
	for actor in actors.values():
		actor.queue_free()
	actors.clear()


func _retry_web_room() -> void:
	if multiplayer.multiplayer_peer != null:
		var peer := multiplayer.multiplayer_peer
		multiplayer.multiplayer_peer = null
		peer.close()
	_reset_client_connection_state()
	connection_index = 0
	connection_retry = 0
	_begin_connection()


func _return_to_bastion() -> void:
	var error := get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
	if error != OK:
		push_error("No se pudo volver al menu: %s" % error_string(error))


func _input(event: InputEvent) -> void:
	if crosshair == null or modern_view == null or not _combat_camera_active():
		return
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	var browser := OS.has_feature("web")
	if browser and not captured and event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif (captured or browser) and event is InputEventMouseMotion:
		modern_view.look_relative(event.relative * mouse_sensitivity)
	elif (captured or browser) and event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_Q:
		modern_view.swap_shoulder()


func _combat_camera_active() -> bool:
	return connected and phase in ["playing", "deployment"] and not _blocks_combat_input()


func _blocks_combat_input() -> bool:
	return (
		(inventory_overlay != null and inventory_overlay.visible)
		or (royale_hud != null and royale_hud.map_open)
		or (profile_overlay != null and profile_overlay.visible)
		or (cosmetic_store_overlay != null and cosmetic_store_overlay.visible)
		or (result_overlay != null and result_overlay.visible)
	)


func _unhandled_key_input(event: InputEvent) -> void:
	if performance_monitor != null and event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_F3:
		performance_monitor.toggle()
		return
	if reference_mode and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
			return
		if event.keycode == KEY_ENTER and phase == "finished":
			_start_reference_match()
			return
	if not server_mode and event is InputEventKey and event.pressed and not event.echo:
		if deployment_loading != null and deployment_loading.visible:
			if event.keycode == KEY_ESCAPE:
				get_tree().change_scene_to_file("res://scenes/main_menu.tscn")
			return
		if inventory_overlay != null and inventory_overlay.visible:
			if event.keycode in [KEY_ESCAPE, KEY_I, KEY_TAB]:
				_close_inventory_overlay()
			return
		if royale_hud != null and royale_hud.map_open:
			if event.keycode in [KEY_M, KEY_ESCAPE]:
				royale_hud.toggle_map()
				get_viewport().set_input_as_handled()
			return
		if royale_hud != null and royale_hud.visible and not _blocks_combat_input():
			if event.keycode == KEY_M:
				royale_hud.toggle_map()
				get_viewport().set_input_as_handled()
				return
			if event.keycode == KEY_N:
				royale_hud.north_up = not royale_hud.north_up
				return
			if event.keycode == KEY_Z:
				royale_hud.minimap_zoom = wrapf(royale_hud.minimap_zoom + 0.25, 1.0, 1.75)
				return
		if event.keycode == KEY_F2:
			_toggle_profile_overlay()
		elif connected and phase == "playing" and event.keycode == KEY_I:
			_open_inventory_overlay()
		elif connected and profile_authenticated and event.keycode == KEY_ENTER:
			request_start.rpc_id(1)
		elif connected and profile_authenticated and event.keycode == KEY_B:
			request_toggle_bots.rpc_id(1)
		elif connected and profile_authenticated and event.keycode == KEY_G and phase in ["deployment", "playing"]:
			request_cosmetic_gesture.rpc_id(1)
		elif connected and phase == "deployment" and event.keycode == KEY_SPACE:
			request_jump.rpc_id(1)
		elif connected and phase == "deployment" and event.keycode == KEY_F:
			request_parachute.rpc_id(1)
		elif connected and phase == "playing" and event.keycode == KEY_TAB:
			if snapshots.get(multiplayer.get_unique_id(), {}).get("alive", false):
				_open_inventory_overlay()
			else:
				cycle_spectator_target()
		elif event.keycode == KEY_ESCAPE:
			if cosmetic_store_overlay != null and cosmetic_store_overlay.visible:
				_close_cosmetic_store()
			elif profile_overlay != null and profile_overlay.visible:
				_close_profile_overlay()
			else:
				get_tree().change_scene_to_file("res://scenes/main_menu.tscn")


func _unhandled_input(event: InputEvent) -> void:
	if not event is InputEventMouseButton or not event.pressed or event.button_index not in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		return
	if server_mode or not connected or phase != "playing" or _blocks_combat_input():
		return
	var own: Dictionary = snapshots.get(multiplayer.get_unique_id(), {})
	if not own.get("alive", false):
		return
	var inventory: Dictionary = own.get("inventory_state", {})
	var slots: Array = inventory.get("quick_slots", [])
	var weapons: Dictionary = inventory.get("weapons", {})
	var current := slots.find(own.get("weapon", ""))
	var direction := 1 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -1
	for offset in range(1, slots.size()):
		var index := posmod(current + direction * offset, slots.size())
		if weapons.has(slots[index]):
			request_use_quick_slot.rpc_id(1, index)
			get_viewport().set_input_as_handled()
			return


func _open_inventory_overlay() -> void:
	if inventory_overlay == null or not snapshots.has(multiplayer.get_unique_id()):
		return
	var own: Dictionary = snapshots[multiplayer.get_unique_id()]
	if not own.get("alive", false):
		return
	inventory_overlay.open_with_state(own.get("inventory_state", {}))


func _close_inventory_overlay() -> void:
	if inventory_overlay != null:
		inventory_overlay.visible = false


func _set_auto_pickup(enabled: bool) -> void:
	auto_pickup_enabled = enabled


func _request_inventory_action(action: String, source_index: int, target_index: int, amount: int) -> void:
	if connected and phase == "playing" and inventory_overlay != null:
		request_inventory_action.rpc_id(1, action, source_index, target_index, amount)


func _refresh_inventory_overlay() -> void:
	if inventory_overlay == null or not inventory_overlay.visible or not snapshots.has(multiplayer.get_unique_id()):
		return
	var own: Dictionary = snapshots[multiplayer.get_unique_id()]
	inventory_overlay.update_inventory(own.get("inventory_state", {}))


func _exit_tree() -> void:
	if lan_match.get("host", false):
		LocalMatchSession.stop_lan()
	if crosshair != null:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_print_full_match_test_metrics()
	if multiplayer.multiplayer_peer is ENetMultiplayerPeer or multiplayer.multiplayer_peer is WebSocketMultiplayerPeer:
		multiplayer.multiplayer_peer.close()
		multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	if server_mode:
		var scene_multiplayer: SceneMultiplayer = multiplayer
		scene_multiplayer.server_relay = previous_server_relay
		if profile_database != null:
			profile_database.close()


func _toggle_profile_overlay() -> void:
	if not profile_authenticated or profile_overlay == null:
		return
	profile_overlay.visible = not profile_overlay.visible
	if profile_overlay.visible:
		profile_overlay.refresh_profile(profile_data)


func _close_profile_overlay() -> void:
	if profile_overlay != null:
		profile_overlay.visible = false


func _open_cosmetic_store(tab: String = "store") -> void:
	if not profile_authenticated or cosmetic_store_overlay == null:
		return
	profile_overlay.visible = false
	cosmetic_store_overlay.open_tab(tab, profile_data)


func _close_cosmetic_store() -> void:
	if cosmetic_store_overlay != null:
		cosmetic_store_overlay.visible = false


func _request_cosmetic_purchase(cosmetic_id: String) -> void:
	if connected and profile_authenticated and phase in ["lobby", "finished"]:
		request_cosmetic_purchase.rpc_id(1, cosmetic_id)


func _request_cosmetic_equip(cosmetic_id: String) -> void:
	if connected and profile_authenticated and phase in ["lobby", "finished"]:
		request_cosmetic_equip.rpc_id(1, cosmetic_id)


func _request_cosmetic_favorite(cosmetic_id: String, favorite: bool) -> void:
	if connected and profile_authenticated and phase in ["lobby", "finished"]:
		request_cosmetic_favorite.rpc_id(1, cosmetic_id, favorite)


func _request_cosmetic_loadout_save(loadout_name: String, slots: Dictionary) -> void:
	if connected and profile_authenticated and phase in ["lobby", "finished"]:
		request_cosmetic_loadout_save.rpc_id(1, loadout_name, slots)


func _request_cosmetic_loadout_apply(loadout_name: String) -> void:
	if connected and profile_authenticated and phase in ["lobby", "finished"]:
		request_cosmetic_loadout_apply.rpc_id(1, loadout_name)


func _request_profile_rename(username: String) -> void:
	if connected and profile_authenticated:
		request_profile_rename.rpc_id(1, username)


func _release_profile_session(peer_id: int) -> void:
	if profile_id_by_peer.has(peer_id):
		var player_id := str(profile_id_by_peer[peer_id])
		if profile_peer_by_id.get(player_id, 0) == peer_id:
			profile_peer_by_id.erase(player_id)
	profile_id_by_peer.erase(peer_id)
	profile_token_hash_by_peer.erase(peer_id)
	profile_data_by_peer.erase(peer_id)
	profile_auth_attempts.erase(peer_id)


func _release_disconnected_profiles() -> void:
	for peer_id: int in profile_id_by_peer.keys():
		if not participants.has(peer_id):
			_release_profile_session(peer_id)


@rpc("any_peer", "call_remote", "reliable")
func request_profile_auth(player_id: String, token: String) -> void:
	if not server_mode or phase != "lobby":
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if not participants.has(peer_id) or profile_id_by_peer.has(peer_id):
		return
	var attempts := int(profile_auth_attempts.get(peer_id, 0)) + 1
	profile_auth_attempts[peer_id] = attempts
	if attempts > 3 or token.length() > 128 or player_id.length() > 64:
		_send_profile_auth_failure(peer_id, "Demasiados intentos de autenticacion.")
		return
	var credentials_token := token
	var result: Dictionary
	if player_id.is_empty() and token.is_empty():
		credentials_token = PLAYER_IDENTITY_SCRIPT.generate_token()
		player_id = PLAYER_IDENTITY_SCRIPT.generate_uuid()
		var username := "Operador-%s" % player_id.substr(0, 4).to_upper()
		result = profile_database.create_profile(
			player_id, username, PLAYER_IDENTITY_SCRIPT.hash_token(credentials_token)
		)
	else:
		result = profile_database.authenticate_profile(
			player_id, PLAYER_IDENTITY_SCRIPT.hash_token(token),
			ephemeral_profiles and token.length() == 64 and token.is_valid_hex_number(false)
		)
	if not result.get("ok", false):
		_send_profile_auth_failure(peer_id, str(result.get("error", "No se pudo validar el perfil.")))
		return
	if profile_peer_by_id.has(player_id):
		_send_profile_auth_failure(peer_id, "Este perfil ya tiene una sesion activa.")
		return
	var profile: Dictionary = result.profile
	var token_hash := PLAYER_IDENTITY_SCRIPT.hash_token(credentials_token)
	profile_id_by_peer[peer_id] = player_id
	profile_peer_by_id[player_id] = peer_id
	profile_token_hash_by_peer[peer_id] = token_hash
	profile_data_by_peer[peer_id] = profile
	if owner_id == 0:
		owner_id = peer_id
	session_progress[peer_id] = {"total_xp": int(profile.xp), "scrap": int(profile.scrap)}
	receive_profile_auth.rpc_id(peer_id, true, "", player_id, credentials_token, profile)
	receive_room_roster.rpc_id(peer_id, _room_roster())
	print("Perfil autenticado para peer %d" % peer_id)


func _send_profile_auth_failure(peer_id: int, message: String) -> void:
	receive_profile_auth.rpc_id(peer_id, false, message, "", "", {})
	if int(profile_auth_attempts.get(peer_id, 0)) >= 3:
		multiplayer.multiplayer_peer.disconnect_peer(peer_id)


@rpc("authority", "call_remote", "reliable")
func receive_profile_auth(success: bool, message: String, player_id: String, token: String, profile: Dictionary) -> void:
	if server_mode:
		return
	connection_deadline = 0
	if not success:
		profile_authenticated = false
		profile_status_message = message
		connection_message = "Perfil no disponible: %s" % message
		web_connection_failed = true
		if profile_overlay != null:
			profile_overlay.set_status(message, true)
		return
	var save_error := PLAYER_IDENTITY_SCRIPT.save_credentials(
		profile_scope, player_id, token, str(profile.get("username", ""))
	)
	if save_error != OK:
		profile_status_message = "No se pudo guardar la credencial local: %s" % error_string(save_error)
		connection_message = profile_status_message
		push_error(profile_status_message)
		if multiplayer.multiplayer_peer is ENetMultiplayerPeer or multiplayer.multiplayer_peer is WebSocketMultiplayerPeer:
			multiplayer.multiplayer_peer.disconnect_peer(1)
		return
	profile_authenticated = true
	last_snapshot_received = Time.get_ticks_msec()
	connection_retry = 0
	profile_data = profile.duplicate(true)
	var cache_error := PLAYER_IDENTITY_SCRIPT.save_cosmetic_cache(profile_scope, player_id, profile_data)
	if cache_error != OK:
		push_warning("No se pudo guardar la vista previa local del equipo: %s" % error_string(cache_error))
	profile_status_message = "PERFIL PERSISTENTE / NIVEL %02d" % int(profile.get("level", 1))
	if profile_button != null:
		profile_button.disabled = false
		profile_button.text = "%s  /  NIVEL %02d" % [
			str(profile.get("username", "PERFIL")), int(profile.get("level", 1))
		]
	connection_message = "Conectado; perfil %s" % str(profile.get("username", ""))
	if profile_overlay != null:
		profile_overlay.refresh_profile(profile_data)
		profile_overlay.set_status("Datos sincronizados con el servidor.")
	if cosmetic_store_button != null:
		cosmetic_store_button.disabled = false
	if not cosmetic_initial_tab.is_empty():
		_open_cosmetic_store(cosmetic_initial_tab)
		cosmetic_initial_tab = ""


@rpc("authority", "call_remote", "reliable")
func receive_profile_update(profile: Dictionary) -> void:
	if server_mode or not profile_authenticated:
		return
	profile_data = profile.duplicate(true)
	var cache_error := PLAYER_IDENTITY_SCRIPT.save_cosmetic_cache(
		profile_scope, str(profile.get("player_id", "")), profile_data
	)
	if cache_error != OK:
		push_warning("No se pudo actualizar la vista previa local del equipo: %s" % error_string(cache_error))
	var credentials: Dictionary = PLAYER_IDENTITY_SCRIPT.load_credentials(profile_scope)
	if credentials.get("registered", false):
		var save_error := PLAYER_IDENTITY_SCRIPT.save_credentials(
			profile_scope, str(profile.player_id), str(credentials.token), str(profile.username)
		)
		if save_error != OK:
			push_error("No se pudo guardar el nombre local del perfil: %s" % error_string(save_error))
	if profile_overlay != null:
		profile_overlay.refresh_profile(profile_data)
	if cosmetic_store_overlay != null and cosmetic_store_overlay.visible:
		cosmetic_store_overlay.refresh_profile(profile_data)
	if status != null:
		profile_status_message = "PERFIL PERSISTENTE / NIVEL %02d" % int(profile.get("level", 1))
	if profile_button != null:
		profile_button.text = "%s  /  NIVEL %02d" % [
			str(profile.get("username", "PERFIL")), int(profile.get("level", 1))
		]


@rpc("any_peer", "call_remote", "reliable")
func request_profile_rename(username: String) -> void:
	if not server_mode:
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if not profile_id_by_peer.has(peer_id) or not profile_token_hash_by_peer.has(peer_id):
		return
	var result: Dictionary = profile_database.rename_profile(
		str(profile_id_by_peer[peer_id]), str(profile_token_hash_by_peer[peer_id]), username
	)
	if not result.get("ok", false):
		if active_peers().has(peer_id):
			receive_profile_update_error.rpc_id(peer_id, str(result.get("error", "No se pudo cambiar el nombre.")))
		return
	profile_data_by_peer[peer_id] = result.profile
	if active_peers().has(peer_id):
		receive_profile_update.rpc_id(peer_id, result.profile)


@rpc("authority", "call_remote", "reliable")
func receive_profile_update_error(message: String) -> void:
	if not server_mode and profile_overlay != null:
		profile_overlay.set_status(message, true)
	if not server_mode and cosmetic_store_overlay != null:
		cosmetic_store_overlay.set_status(message, true)


@rpc("any_peer", "call_remote", "reliable")
func request_cosmetic_purchase(cosmetic_id: String) -> void:
	if not server_mode:
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if not _cosmetic_request_allowed(peer_id):
		return
	var result: Dictionary = profile_database.purchase_cosmetic(
		str(profile_id_by_peer[peer_id]), str(profile_token_hash_by_peer[peer_id]), cosmetic_id
	)
	_finish_cosmetic_request(peer_id, result, "Cosmetico adquirido con SCRAP.", "No se pudo adquirir el cosmetico.")


@rpc("any_peer", "call_remote", "reliable")
func request_cosmetic_equip(cosmetic_id: String) -> void:
	if not server_mode:
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if not _cosmetic_request_allowed(peer_id):
		return
	var result: Dictionary = profile_database.equip_cosmetic(
		str(profile_id_by_peer[peer_id]), str(profile_token_hash_by_peer[peer_id]), cosmetic_id
	)
	_finish_cosmetic_request(peer_id, result, "Equipamiento actualizado.", "No se pudo equipar el cosmetico.")


@rpc("any_peer", "call_remote", "reliable")
func request_cosmetic_favorite(cosmetic_id: String, favorite: bool) -> void:
	if not server_mode:
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if not _cosmetic_request_allowed(peer_id):
		return
	var result: Dictionary = profile_database.set_cosmetic_favorite(
		str(profile_id_by_peer[peer_id]), str(profile_token_hash_by_peer[peer_id]), cosmetic_id, favorite
	)
	_finish_cosmetic_request(peer_id, result, "Favorito actualizado.", "No se pudo actualizar el favorito.")


@rpc("any_peer", "call_remote", "reliable")
func request_cosmetic_loadout_save(loadout_name: String, slots: Dictionary) -> void:
	if not server_mode:
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if not _cosmetic_request_allowed(peer_id):
		return
	var result: Dictionary = profile_database.save_cosmetic_loadout(
		str(profile_id_by_peer[peer_id]), str(profile_token_hash_by_peer[peer_id]), loadout_name, slots
	)
	_finish_cosmetic_request(peer_id, result, "Conjunto guardado.", "No se pudo guardar el conjunto.")


@rpc("any_peer", "call_remote", "reliable")
func request_cosmetic_loadout_apply(loadout_name: String) -> void:
	if not server_mode:
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if not _cosmetic_request_allowed(peer_id):
		return
	var result: Dictionary = profile_database.equip_cosmetic_loadout(
		str(profile_id_by_peer[peer_id]), str(profile_token_hash_by_peer[peer_id]), loadout_name
	)
	_finish_cosmetic_request(peer_id, result, "Conjunto equipado.", "No se pudo equipar el conjunto.")


@rpc("any_peer", "call_remote", "reliable")
func request_cosmetic_gesture() -> void:
	if not server_mode or phase not in ["deployment", "playing"]:
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if (
		not profile_id_by_peer.has(peer_id) or not participants.has(peer_id)
		or not actors.has(peer_id) or not profile_data_by_peer.has(peer_id)
	):
		return
	var profile: Dictionary = profile_data_by_peer.get(peer_id, {})
	var equipped: Dictionary = profile.get("cosmetics_equipped", {})
	var gesture_id := str(equipped.get("gesture", ""))
	var item: Dictionary = COSMETIC_CATALOG_SCRIPT.find_item(gesture_id)
	if item.is_empty() or str(item.get("slot", "")) != "gesture":
		return
	if not profile.get("cosmetics_owned", []).has(gesture_id):
		return
	for target_peer in active_peers():
		receive_cosmetic_gesture.rpc_id(target_peer, peer_id, gesture_id)


@rpc("authority", "call_remote", "reliable")
func receive_cosmetic_gesture(actor_id: int, gesture_id: String) -> void:
	if server_mode or not actors.has(actor_id):
		return
	if COSMETIC_CATALOG_SCRIPT.find_item(gesture_id).get("slot", "") != "gesture":
		return
	var actor: NetworkOperator = actors[actor_id]
	actor.play_gesture(gesture_id)


func _cosmetic_request_allowed(peer_id: int) -> bool:
	return (
		phase in ["lobby", "finished"]
		and profile_id_by_peer.has(peer_id)
		and profile_token_hash_by_peer.has(peer_id)
		and participants.has(peer_id)
		and profile_database != null
	)


func _finish_cosmetic_request(
	peer_id: int, result: Dictionary, success_message: String, failure_message: String
) -> void:
	if not active_peers().has(peer_id):
		return
	if not result.get("ok", false):
		receive_profile_update_error.rpc_id(
			peer_id, str(result.get("error", failure_message))
		)
		return
	var profile: Dictionary = result.get("profile", {})
	if profile.is_empty():
		receive_profile_update_error.rpc_id(peer_id, "El servidor no pudo recargar el perfil actualizado.")
		return
	profile_data_by_peer[peer_id] = profile
	session_progress[peer_id] = {"total_xp": int(profile.xp), "scrap": int(profile.scrap)}
	receive_profile_update.rpc_id(peer_id, profile)
	var message := success_message
	if bool(result.get("duplicate", false)):
		message = "Ya posees este articulo; no se ha cobrado otra vez."
	receive_cosmetic_transaction.rpc_id(peer_id, message)


@rpc("authority", "call_remote", "reliable")
func receive_cosmetic_transaction(message: String) -> void:
	if server_mode:
		return
	if cosmetic_store_overlay != null:
		cosmetic_store_overlay.set_status(message)


@rpc("any_peer", "call_remote", "reliable")
func request_toggle_bots() -> void:
	if server_mode and multiplayer.get_remote_sender_id() == owner_id and profile_id_by_peer.has(owner_id) and phase in ["lobby", "finished"]:
		fill_bots = not fill_bots


@rpc("any_peer", "call_remote", "reliable")
func request_start() -> void:
	if not server_mode or multiplayer.get_remote_sender_id() != owner_id or not profile_id_by_peer.has(owner_id):
		return
	if phase in ["lobby", "finished"] and can_start_round():
		countdown_remaining = COUNTDOWN_DURATION
		phase = "countdown"
		for peer_id in participants.duplicate():
			if not profile_id_by_peer.has(peer_id):
				multiplayer.multiplayer_peer.disconnect_peer(peer_id)
				_peer_disconnected(peer_id)


@rpc("any_peer", "call_remote", "reliable")
func full_match_test_ack_result(match_id: String) -> void:
	if not server_mode or not full_match_test_mode or phase != "finished":
		return
	var peer_id := multiplayer.get_remote_sender_id()
	if participants.has(peer_id) and match_id == current_match_id:
		full_match_test_result_acks[peer_id] = true


@rpc("any_peer", "call_remote", "reliable")
func request_jump() -> void:
	if not server_mode or phase != "deployment":
		return
	var id := multiplayer.get_remote_sender_id()
	if actors.has(id) and actors[id].deployment_state == "aboard":
		inputs[id].jump = true
		inputs[id].time = Time.get_ticks_msec()


@rpc("any_peer", "call_remote", "reliable")
func request_parachute() -> void:
	if not server_mode or phase != "deployment":
		return
	var id := multiplayer.get_remote_sender_id()
	if actors.has(id) and actors[id].deployment_state == "freefall":
		inputs[id].parachute = true
		inputs[id].time = Time.get_ticks_msec()


func can_start_round() -> bool:
	if pending_recovery_blocked or not pending_match_payload.is_empty():
		return false
	var authenticated_count := 0
	for peer_id in participants:
		if profile_id_by_peer.has(peer_id):
			authenticated_count += 1
	return authenticated_count >= (1 if fill_bots else 2)


func start_round() -> void:
	if royale_world == null:
		royale_world = ROYALE_PHYSICS.new()
		add_child(royale_world)
	clear_actors()
	bot_ids.clear()
	inputs.clear()
	match_stats.clear()
	placements.clear()
	match_results.clear()
	round_roster_size = 0
	elimination_overlay_dismissed = false
	result_overlay_state = ""
	eliminated.clear()
	winner_id = 0
	current_match_id = PLAYER_IDENTITY_SCRIPT.generate_uuid()
	full_match_test_result_acks.clear()
	round_time = 0.0
	countdown_remaining = 0.0
	dropship_elapsed = 0.0
	var routes := [
		[Vector2(-1150, -420), Vector2(1150, 420)],
		[Vector2(-1150, 420), Vector2(1150, -420)],
		[Vector2(-420, -850), Vector2(420, 850)],
		[Vector2(420, -850), Vector2(-420, 850)]
	]
	var route: Array = routes[round_rng.randi_range(0, routes.size() - 1)]
	dropship_from = route[0]
	dropship_to = route[1]
	dropship_position = dropship_from
	zone_radius = 1500.0
	blackout_started = false
	blackout_active = false
	blackout_elapsed = 0.0
	blackout_door_locked = false
	arena.set_blackout(false, false)
	if royale_world != null:
		royale_world.set_door_locked(false)
	loot = {
		0: Vector2(-250, -30), 1: Vector2(250, -30), 2: Vector2(0, -320), 3: Vector2(0, 320),
		4: Vector2(-800, -380), 5: Vector2(-550, -600), 6: Vector2(600, -350),
		7: Vector2(850, -510), 8: Vector2(-800, 450), 9: Vector2(-500, 350),
		10: Vector2(500, 470), 11: Vector2(820, 350)
	}
	loot_rarity.clear()
	loot_kind.clear()
	loot_data.clear()
	for item_id in loot:
		loot_rarity[item_id] = roll_loot_rarity()
		loot_kind[item_id] = "sidearm" if item_id % 4 == 0 else "ammo"
		loot_data[item_id] = {
			"id": "pistol" if item_id % 4 == 0 else "rifle_ammo",
			"kind": "weapon" if item_id % 4 == 0 else "ammo",
			"category": "rifle" if item_id % 4 != 0 else "",
			"amount": 1 if item_id % 4 == 0 else 0,
			"rarity": loot_rarity[item_id]
		}
	containers.clear()
	container_open_progress.clear()
	container_visuals.clear()
	smoke_clouds.clear()
	opening_container_ids.clear()
	next_loot_id = 100
	for index in CONTAINER_TYPES.size():
		containers[index] = {
			"type": CONTAINER_TYPES[index], "position": CONTAINER_POSITIONS[index],
			"opened": false, "loot_generated": false
		}
	for index in participants.size():
		create_operator(participants[index], index)
	if fill_bots:
		bot_brain = DistrictBotBrain.new()
		bot_brain.difficulty = bot_difficulty
		next_bot_audible_steps.clear()
		for index in range(participants.size(), maxi(bot_fill_target, participants.size())):
			var id := -(index - participants.size() + 1)
			bot_ids.append(id)
			create_operator(id, index)
			bot_brain.add_bot(id)
	else:
		bot_brain = null
	round_roster_size = actors.size()
	phase = "deployment"
	print("Despliegue iniciado: %d jugadores y %d bots" % [participants.size(), bot_ids.size()])


func create_operator(id: int, spawn_index: int) -> void:
	var actor := NetworkOperator.new()
	actor.position = dropship_position
	actor.deployment_state = "aboard"
	actor.altitude = NetworkOperator.DEPLOYMENT_ALTITUDE
	actor.seat_offset = Vector2((spawn_index % 4 - 1) * 16, (spawn_index / 4 - 1) * 16)
	add_child(actor)
	if modern_view != null:
		actor.hide()
	actor.setup_body(2)
	if profile_data_by_peer.has(id):
		actor.set_cosmetics(profile_data_by_peer[id].get("cosmetics_equipped", {}))
	actor.collision_layer = 0
	actor.collision_mask = 1 | 2
	actor.defeated.connect(_on_operator_defeated.bind(id))
	actors[id] = actor
	royale_world.prepare(actor)
	inputs[id] = {
		"move": Vector2.ZERO, "aim": Vector2.RIGHT, "shoot": false, "reload": false,
		"slot": 0, "pickup": false, "jump": false, "parachute": false,
		"sequence": -1, "time": 0, "pickup_latched": false,
		"last_applied_slot": 0, "auto_pickup": false
	}
	match_stats[id] = {
		"kills": 0, "damage": 0.0, "shots": 0, "hits": 0, "survival": 0.0,
		"blackout_events": 0, "eliminated_by": 0,
		"weapon_stats": {
			"rifle": {"shots": 0, "hits": 0, "kills": 0, "damage": 0.0},
			"pistol": {"shots": 0, "hits": 0, "kills": 0, "damage": 0.0}
		}
	}


func reset_to_lobby() -> void:
	_release_disconnected_profiles()
	clear_actors()
	inputs.clear()
	bot_ids.clear()
	bot_brain = null
	fill_bots = not managed_match_lease.is_empty()
	blackout_started = false
	blackout_active = false
	blackout_door_locked = false
	countdown_remaining = 0.0
	arena.set_blackout(false, false)
	if royale_world != null:
		royale_world.set_door_locked(false)
	eliminated.clear()
	loot.clear()
	loot_rarity.clear()
	loot_kind.clear()
	loot_data.clear()
	containers.clear()
	container_open_progress.clear()
	container_visuals.clear()
	smoke_clouds.clear()
	winner_id = 0
	phase = "lobby"


func clear_actors() -> void:
	for actor: NetworkOperator in actors.values():
		if royale_world != null:
			royale_world.remove_operator(actor)
		actor.queue_free()
	actors.clear()


@rpc("any_peer", "call_remote", "unreliable_ordered")
func submit_input(input_sequence: int, movement: Vector2, aim: Vector2, shoot: bool, reload: bool, slot: int, pickup: bool, jump: bool = false, parachute: bool = false, auto_pickup: bool = false, aim_pitch: float = 0.0) -> void:
	if not server_mode or phase not in ["deployment", "playing"]:
		return
	var id := multiplayer.get_remote_sender_id()
	if not inputs.has(id):
		return
	var state: Dictionary = inputs[id]
	var now := Time.get_ticks_msec()
	if input_sequence <= state.sequence or now - int(state.time) < 20:
		return
	if not movement.is_finite() or not aim.is_finite() or movement.length_squared() > 1.01 or aim.length_squared() < 0.25 or aim.length_squared() > 1.01 or slot < 0 or slot > NetworkOperator.QUICK_SLOT_COUNT:
		return
	if not is_finite(aim_pitch) or absf(aim_pitch) > 1.2:
		return
	state.aim_pitch = aim_pitch
	state.move = movement.limit_length(1.0)
	state.aim = aim.normalized()
	state.shoot = shoot
	state.reload = reload
	state.slot = slot
	state.pickup = pickup
	state.jump = jump
	state.parachute = parachute
	state.auto_pickup = auto_pickup
	state.sequence = input_sequence
	state.time = now


func _physics_process(delta: float) -> void:
	if not managed_match_lease.is_empty():
		managed_lease_timer -= delta
		if managed_lease_timer <= 0.0:
			managed_lease_timer = 0.75
			var modified := FileAccess.get_modified_time(managed_match_lease)
			if modified == 0 or Time.get_unix_time_from_system() - modified > LocalMatchSession.LEASE_TIMEOUT:
				get_tree().quit()
				return
	if server_mode:
		var tick_started_usec := Time.get_ticks_usec()
		if reference_mode:
			_update_local_reference_inputs()
		_process_pending_reward(delta)
		var simulation_delta := delta * full_match_test_time_scale if full_match_test_mode else delta
		if phase == "deployment":
			simulate_deployment(simulation_delta)
		elif phase == "playing":
			simulate_round(simulation_delta)
		elif phase == "countdown":
			countdown_remaining = maxf(0.0, countdown_remaining - simulation_delta)
			if countdown_remaining == 0.0:
				if can_start_round():
					start_round()
				else:
					phase = "lobby"
		send_timer += delta
		if pages_solo and send_timer >= INPUT_INTERVAL:
			send_timer = 0.0
			latest_snapshot = make_snapshot()
			snapshots = latest_snapshot.players
			connection_message = "WASD: MOVER  /  RATÓN: APUNTAR  /  CLIC: DISPARAR  /  E: INTERACTUAR  /  ESC: MENÚ"
			if phase == "deployment":
				connection_message = "ESPACIO: SALTAR  /  F: PARACAÍDAS  /  WASD: DIRIGIR"
			elif phase == "finished":
				connection_message = ("VICTORIA" if winner_id == 1 else "PARTIDA TERMINADA") + "  /  ENTER: REPETIR  /  ESC: MENÚ"
		elif not reference_mode and send_timer >= _server_snapshot_interval():
			send_timer = 0.0
			if not participants.is_empty():
				send_snapshot(make_snapshot())
		if full_match_test_mode:
			var tick_usec := Time.get_ticks_usec() - tick_started_usec
			test_tick_count += 1
			test_tick_total_usec += tick_usec
			test_tick_max_usec = maxi(test_tick_max_usec, tick_usec)
	elif connected:
		send_timer += delta
		if send_timer >= _client_input_interval():
			send_timer = 0.0
			send_controls()


func _client_input_interval() -> float:
	return WEB_INPUT_INTERVAL if multiplayer.multiplayer_peer is WebSocketMultiplayerPeer else INPUT_INTERVAL


func send_controls() -> void:
	if phase not in ["deployment", "playing"] or not snapshots.has(multiplayer.get_unique_id()):
		return
	var own: Dictionary = snapshots[multiplayer.get_unique_id()]
	if not own.alive:
		return
	var inventory_open := _blocks_combat_input()
	var movement := Vector2.ZERO
	if not inventory_open:
		movement = Vector2(
			float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
			float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
		).normalized()
	var aim := get_global_mouse_position() - Vector2(own.position)
	var pitch := 0.0
	if modern_view != null:
		movement = movement.rotated(-float(modern_view.orbit_yaw))
		var direction: Vector3 = modern_view.combat_aim(Vector2(own.position), float(own.get("ground_height", 0.0)))
		aim = Vector2(direction.x, direction.z)
		pitch = atan2(direction.y, aim.length())
	if aim.length_squared() < 0.0001:
		aim = Vector2.RIGHT
	local_prediction_movement = movement
	local_prediction_velocity = local_prediction_velocity.move_toward(
		movement * PlayerOperator.WALK_SPEED,
		(ROYALE_PHYSICS.GROUND_DECELERATION if movement.is_zero_approx() else ROYALE_PHYSICS.GROUND_ACCELERATION)
		/ ROYALE_PHYSICS.SCALE * _client_input_interval()
	)
	local_prediction_aim = aim.normalized()
	local_prediction_active = true
	sequence += 1
	var slot := 0
	for index in NetworkOperator.QUICK_SLOT_COUNT:
		if Input.is_key_pressed(KEY_1 + index):
			slot = index + 1
			break
	submit_input.rpc_id(
		1, sequence, movement, aim.normalized(),
		not inventory_open and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT),
		not inventory_open and Input.is_key_pressed(KEY_R), slot if not inventory_open else 0,
		not inventory_open and Input.is_key_pressed(KEY_E),
		phase == "playing" and not inventory_open and Input.is_key_pressed(KEY_SPACE), false,
		auto_pickup_enabled and not inventory_open, clampf(pitch, -1.2, 1.2)
	)


func _update_local_reference_inputs() -> void:
	if not reference_mode or not actors.has(1) or not inputs.has(1) or modern_view == null:
		return
	var state: Dictionary = inputs[1]
	var movement := Vector2(
		float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
		float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
	).limit_length(1.0)
	var actor: NetworkOperator = actors[1]
	var target: Vector2 = modern_view.screen_to_map(get_viewport().get_mouse_position())
	var aim := target - actor.position
	if aim.length_squared() < 1.0:
		aim = actor.facing
	state.move = movement
	state.aim = aim.normalized()
	state.shoot = Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	state.reload = Input.is_key_pressed(KEY_R)
	state.pickup = Input.is_key_pressed(KEY_E)
	state.jump = Input.is_key_pressed(KEY_SPACE)
	state.parachute = Input.is_key_pressed(KEY_F)
	state.time = Time.get_ticks_msec()
	state.slot = 0
	for index in 3:
		if Input.is_key_pressed(KEY_1 + index):
			state.slot = index + 1
			break


func simulate_deployment(delta: float) -> void:
	dropship_elapsed = minf(dropship_elapsed + delta, DROPSHIP_ROUTE_DURATION)
	var progress := dropship_elapsed / DROPSHIP_ROUTE_DURATION
	dropship_position = dropship_from.lerp(dropship_to, progress)
	var landed_count := 0
	for id in actors:
		var actor: NetworkOperator = actors[id]
		if not actor.alive:
			landed_count += 1
			continue
		var state: Dictionary = inputs[id]
		var fresh_input := Time.get_ticks_msec() - int(state.time) <= INPUT_TIMEOUT_MS
		if id < 0:
			var bot_target: Vector2 = DistrictBotBrain.WAYPOINTS[posmod(-id - 1, DistrictBotBrain.WAYPOINTS.size())]
			if actor.deployment_state == "aboard":
				state.time = Time.get_ticks_msec()
				state.jump = dropship_elapsed >= 0.7 + float(posmod(-id - 1, 8)) * 0.45
				state.move = (bot_target - actor.position).normalized()
			elif actor.deployment_state in ["freefall", "parachute"]:
				state.time = Time.get_ticks_msec()
				state.move = (bot_target - actor.position).normalized()
			fresh_input = true
		if actor.deployment_state == "aboard":
			actor.position = dropship_position
			if (fresh_input and state.jump) or dropship_elapsed >= DROPSHIP_ROUTE_DURATION:
				actor.deployment_state = "freefall"
				actor.position += actor.seat_offset
				actor.deployment_velocity = Vector2.ZERO
				actor.descent_speed = FREEFALL_ENTRY_SPEED
				state.jump = false
				actor.collision_layer = 0
				print("Jugador %d salta desde DROPSHIP-09" % id)
		elif actor.deployment_state in ["freefall", "parachute"]:
			var movement := Vector2(state.move) if fresh_input else Vector2.ZERO
			var under_canopy := actor.deployment_state == "parachute"
			var glide_speed := PARACHUTE_GLIDE_SPEED if under_canopy else DEPLOYMENT_HORIZONTAL_SPEED
			var glide_acceleration := PARACHUTE_GLIDE_ACCELERATION if under_canopy else DEPLOYMENT_HORIZONTAL_ACCELERATION
			actor.deployment_velocity = actor.deployment_velocity.move_toward(
				movement.limit_length(1.0) * glide_speed, glide_acceleration * delta
			)
			# The reference renderer uses the same motion that is inferred from snapshots on clients.
			actor.velocity = actor.deployment_velocity
			if actor.deployment_velocity.length_squared() > 100.0:
				actor.facing = Vector2.from_angle(rotate_toward(
					actor.facing.angle(), actor.deployment_velocity.angle(), (1.7 if under_canopy else 3.2) * delta
				))
			actor.position = (actor.position + actor.deployment_velocity * delta).clamp(
				IronDistrict.BOUNDS.position + Vector2(24, 24),
				IronDistrict.BOUNDS.end - Vector2(24, 24)
			)
			if actor.deployment_state == "parachute":
				actor.descent_speed = move_toward(actor.descent_speed, PARACHUTE_SPEED, PARACHUTE_BRAKING * delta)
			else:
				actor.descent_speed = move_toward(actor.descent_speed, FREEFALL_SPEED, FREEFALL_ACCELERATION * delta)
			actor.altitude = maxf(0.0, actor.altitude - actor.descent_speed * delta)
			if actor.deployment_state == "freefall" and ((fresh_input and state.parachute) or actor.altitude <= AUTO_PARACHUTE_ALTITUDE):
				actor.deployment_state = "parachute"
			if actor.altitude <= 0.0:
				actor.position = find_landing_position(actor.position)
				actor.deployment_state = "landed"
				actor.deployment_velocity = Vector2.ZERO
				actor.velocity = Vector2.ZERO
				actor.descent_speed = 0.0
				actor.collision_layer = 2
				if bot_brain != null:
					bot_brain.hear(actor.position, id, 230.0, round_time)
		if actor.deployment_state == "landed":
			landed_count += 1
			if id > 0:
				if fresh_input:
					actor.facing = state.aim
				actor.velocity = Vector2(state.move) * PlayerOperator.WALK_SPEED if fresh_input else Vector2.ZERO
				royale_world.step(actor, false, delta)
		actor.queue_redraw()
	if landed_count == actors.size():
		phase = "playing"
		round_time = 0.0
		print("Todos los participantes aterrizaron: comienza la partida")


func find_landing_position(target: Vector2) -> Vector2:
	var play_area := IronDistrict.BOUNDS.grow(-24.0)
	var desired := target.clamp(play_area.position, play_area.end)
	var blocked: Array[Rect2] = []
	for obstacle in ROYALE_PHYSICS.obstacle_bounds(blackout_door_locked):
		var origin := ROYALE_PHYSICS.ground_point(obstacle.position)
		blocked.append(Rect2(origin, ROYALE_PHYSICS.ground_point(obstacle.end) - origin).grow(18.0))
	var best := desired
	var nearest := INF
	for radius in range(0, 193, 24):
		for index in (1 if radius == 0 else 16):
			var candidate := desired + Vector2.from_angle(index * TAU / 16.0) * radius
			if not play_area.has_point(candidate):
				continue
			var clear := true
			for footprint in blocked:
				if footprint.has_point(candidate):
					clear = false
					break
			if clear and candidate.distance_squared_to(target) < nearest:
				best = candidate
				nearest = candidate.distance_squared_to(target)
		if nearest < INF:
			break
	return best


func simulate_round(delta: float) -> void:
	round_time += delta
	_update_smoke_clouds(delta)
	zone_radius = lerpf(1500.0, 100.0, minf(round_time / ROUND_DURATION, 1.0))
	update_blackout(delta)
	for actor: NetworkOperator in actors.values():
		royale_world.prepare(actor)
	for id in actors:
		if not actors.has(id):
			continue
		var actor: NetworkOperator = actors[id]
		if not actor.alive:
			continue
		match_stats[id].survival = reported_survival_seconds()
		var state: Dictionary = inputs[id]
		actor.auto_pickup_timer = maxf(0.0, actor.auto_pickup_timer - delta)
		if id < 0:
			bot_brain.update_input(self, id, delta)
		actor.cooldown = maxf(0.0, actor.cooldown - delta)
		if actor.reload_remaining > 0.0:
			actor.reload_remaining = maxf(0.0, actor.reload_remaining - delta)
			if actor.reload_remaining == 0.0:
				var loaded := mini(int(NetworkOperator.WEAPONS[actor.weapon].capacity) - actor.ammo, actor.reserve)
				actor.ammo += loaded
				actor.reserve -= loaded
				actor.ammo_by_category[actor.weapon] = actor.reserve
		var fresh_controls := Time.get_ticks_msec() - int(state.time) <= INPUT_TIMEOUT_MS
		if fresh_controls:
			if id < 0:
				actor.facing = Vector2.from_angle(rotate_toward(actor.facing.angle(), Vector2(state.aim).angle(), BOT_TURN_SPEED * delta))
			else:
				actor.facing = state.aim
			actor.aim_pitch = float(state.get("aim_pitch", 0.0))
			var movement_scale := full_match_test_time_scale if full_match_test_mode else 1.0
			actor.velocity = Vector2(state.move) * PlayerOperator.WALK_SPEED * movement_scale
			if state.pickup and not state.pickup_latched:
				var resource: Dictionary = state.get("resource", {}) if id < 0 else {}
				if resource.is_empty():
					if not open_nearby_container(actor):
						pick_up_weapon(actor)
					restore_generator(actor)
				else:
					var collected := open_nearby_container(actor, int(resource.id)) if resource.container else pick_up_weapon(actor, false, int(resource.id))
					if collected:
						bot_brain.complete_resource(id)
					else:
						bot_brain.resource_counts.rejected += 1
						bot_brain.reject_resource(id, round_time)
				state.pickup_latched = true
			elif not state.pickup:
				state.pickup_latched = false
			if state.auto_pickup and actor.auto_pickup_timer == 0.0:
				if pick_up_weapon(actor, true):
					actor.auto_pickup_timer = 0.25
			if state.slot > 0 and state.slot != state.last_applied_slot:
				use_quick_slot(actor, state.slot - 1)
				state.last_applied_slot = state.slot
			elif state.slot == 0:
				state.last_applied_slot = 0
			var weapon: Dictionary = NetworkOperator.WEAPONS[actor.weapon]
			if state.reload and actor.reload_remaining == 0.0 and actor.ammo < weapon.capacity and actor.reserve > 0:
				actor.reload_remaining = weapon.reload
			var aligned: bool = id >= 0 or actor.facing.dot(Vector2(state.aim)) >= 0.985
			if aligned and state.shoot and actor.cooldown == 0.0 and actor.reload_remaining == 0.0 and actor.ammo > 0:
				server_fire(actor, id)
		else:
			actor.velocity = Vector2.ZERO
		var wants_jump := fresh_controls and bool(state.jump)
		if id < 0 and wants_jump:
			bot_brain.unjustified_ground_jump_count += 1
			wants_jump = false
		royale_world.step(actor, wants_jump, delta)
		if bot_brain != null and actor.visual_air == 0 and actor.velocity.length_squared() > 3600.0:
			if round_time >= float(next_bot_audible_steps.get(id, 0.0)):
				next_bot_audible_steps[id] = round_time + 0.57
				bot_brain.hear(actor.position, id, 230.0, round_time)
		if actor.position.length() > zone_radius:
			actor.take_damage(8.0 * delta)
	check_round_end()


func update_blackout(delta: float) -> void:
	if not blackout_started and round_time >= BLACKOUT_START:
		blackout_started = true
		blackout_active = true
		blackout_elapsed = 0.0
		print("BLACKOUT: fabrica sin energia")
	elif blackout_active:
		blackout_elapsed += delta
		if blackout_elapsed >= BLACKOUT_DURATION:
			end_blackout()
			return
	if blackout_active and not blackout_door_locked:
		for actor: NetworkOperator in actors.values():
			if actor.alive and IronDistrict.BLACKOUT_DOOR.grow(14.0).has_point(actor.position):
				arena.set_blackout(true, false)
				return
		blackout_door_locked = true
		if bot_brain != null:
			bot_brain.set_door_locked(true)
	arena.set_blackout(blackout_active, blackout_door_locked)
	if royale_world != null:
		royale_world.set_door_locked(blackout_door_locked)


func restore_generator(actor: NetworkOperator) -> void:
	if blackout_active and actor.alive and actor.ground_height <= 0.85 and actor.position.distance_to(IronDistrict.GENERATOR) <= 45.0 and ROYALE_PHYSICS.can_reach(actor.position, actor.ground_height, IronDistrict.GENERATOR, blackout_door_locked):
		var id := actor_id_for(actor)
		if match_stats.has(id):
			match_stats[id].blackout_events += 1
		if bot_brain != null:
			bot_brain.hear(IronDistrict.GENERATOR, id, 410.0, round_time)
		print("BLACKOUT: energia restaurada")
		end_blackout()


func end_blackout() -> void:
	blackout_active = false
	blackout_door_locked = false
	if bot_brain != null:
		bot_brain.set_door_locked(false)
	arena.set_blackout(false, false)
	if royale_world != null:
		royale_world.set_door_locked(false)


func _on_operator_defeated(actor: Combatant, id: int) -> void:
	if royale_world != null:
		royale_world.remove_operator(actor as NetworkOperator)
	record_elimination(id, (actor as NetworkOperator).eliminated_by)


func record_elimination(id: int, killer_id: int) -> void:
	if eliminated.has(id):
		return
	eliminated.append(id)
	placements[id] = maxi(1, round_roster_size - eliminated.size() + 1)
	if actors.has(id):
		drop_actor_inventory(id, actors[id])
	if match_stats.has(id):
		match_stats[id].eliminated_by = killer_id
		match_stats[id].survival = reported_survival_seconds()


func reported_survival_seconds() -> float:
	return round_time / full_match_test_time_scale if full_match_test_mode else round_time


func actor_id_for(actor: NetworkOperator) -> int:
	for id in actors:
		if actors[id] == actor:
			return id
	return 0


func pick_up_weapon(actor: NetworkOperator, automatic: bool = false, resource_id := -1) -> bool:
	if actor.ground_height > 0.85:
		return false
	var nearest_id := -1
	var nearest_distance := 24.0 if automatic else NetworkOperator.PICKUP_RANGE
	for item_id in loot:
		if resource_id >= 0 and item_id != resource_id:
			continue
		var distance: float = actor.position.distance_to(loot[item_id])
		if distance <= nearest_distance and ROYALE_PHYSICS.can_reach(actor.position, actor.ground_height, loot[item_id], blackout_door_locked):
			nearest_id = int(item_id)
			nearest_distance = distance
	if nearest_id < 0:
		return false
	var item: Dictionary = loot_data.get(nearest_id, {})
	if item.has("source_container"):
		item = item.duplicate()
		item.erase("source_container")
	var rarity := str(loot_rarity.get(nearest_id, item.get("rarity", "common")))
	if not _store_loot_item(actor, item, rarity):
		return false
	_remove_world_loot(nearest_id)
	return true


func _store_loot_item(actor: NetworkOperator, item: Dictionary, rarity: String) -> bool:
	var item_id := str(item.get("id", ""))
	var kind := str(item.get("kind", ""))
	var amount := int(item.get("amount", 1))
	if amount <= 0 and kind == "ammo":
		amount = int(RARITY_AMMO.get(rarity, 12))
	else:
		amount = maxi(1, amount)
	if kind == "weapon":
		if not NetworkOperator.WEAPONS.has(item_id) or actor.inventory.has(item_id):
			return false
		var quick_index := _first_empty_quick_slot(actor)
		if quick_index < 0:
			return false
		var weapon_data: Dictionary = NetworkOperator.WEAPONS[item_id]
		var ammo_count := clampi(int(item.get("ammo", weapon_data.capacity)), 0, weapon_data.capacity)
		var reserve_count := clampi(
			maxi(int(item.get("reserve", RARITY_AMMO.get(rarity, 12))), int(actor.ammo_by_category.get(item_id, 0))),
			0, weapon_data.reserve
		)
		actor.inventory[item_id] = {"ammo": ammo_count, "reserve": reserve_count, "rarity": rarity}
		actor.quick_slots[quick_index] = item_id
		actor.ammo_by_category[item_id] = reserve_count
		return true
	if kind == "ammo":
		var category := str(item.get("category", actor.weapon))
		if not NetworkOperator.WEAPONS.has(category):
			return false
		var maximum_reserve := int(NetworkOperator.WEAPONS[category].reserve)
		var current_reserve := actor.reserve if category == actor.weapon else int(actor.ammo_by_category.get(category, 0))
		if current_reserve >= maximum_reserve:
			return false
		var new_reserve := mini(current_reserve + amount, maximum_reserve)
		if category == actor.weapon:
			actor.reserve = new_reserve
			actor.inventory[category] = {"ammo": actor.ammo, "reserve": actor.reserve, "rarity": rarity}
		else:
			if actor.inventory.has(category):
				var weapon_item: Dictionary = actor.inventory[category]
				weapon_item.reserve = new_reserve
				actor.inventory[category] = weapon_item
		actor.ammo_by_category[category] = new_reserve
		return true
	if kind == "armor":
		if item_id != "armor_plate":
			return false
		kind = "consumable"
	if kind == "consumable":
		if item_id not in actor.consumables:
			return false
		var capacity := 5 if item_id == "medkit" else 6
		var stored := mini(amount, capacity - int(actor.consumables[item_id]))
		if stored <= 0:
			return false
		var quick_index := actor.quick_slots.find(item_id)
		if quick_index >= 0:
			actor.consumables[item_id] += stored
		else:
			quick_index = _first_empty_quick_slot(actor)
			if quick_index >= 0:
				actor.consumables[item_id] += stored
				actor.quick_slots[quick_index] = item_id
			else:
				var backpack_item := item.duplicate(true)
				backpack_item["kind"] = "consumable"
				if not _store_backpack_item(actor, backpack_item, stored, rarity):
					return false
		return true
	if kind in ["attachment", "equipment"]:
		return _store_backpack_item(actor, item, amount, rarity)
	return false


func _store_backpack_item(actor: NetworkOperator, item: Dictionary, amount: int, rarity: String) -> bool:
	var item_id := str(item.get("id", ""))
	for entry: Dictionary in actor.backpack:
		if entry.get("id", "") == item_id and int(entry.get("amount", 0)) < 99:
			entry.amount = mini(99, int(entry.amount) + amount)
			return true
	var slot := _first_empty_backpack_slot(actor)
	if slot < 0:
		return false
	var stored := item.duplicate(true)
	stored.amount = mini(amount, 99)
	stored.rarity = rarity
	actor.backpack[slot] = stored
	return true


func _first_empty_quick_slot(actor: NetworkOperator) -> int:
	for index in actor.quick_slots.size():
		if str(actor.quick_slots[index]).is_empty():
			return index
	return -1


func _first_empty_backpack_slot(actor: NetworkOperator) -> int:
	for index in actor.backpack.size():
		if actor.backpack[index].is_empty():
			return index
	return -1


func _remove_world_loot(item_id: int) -> void:
	loot.erase(item_id)
	loot_rarity.erase(item_id)
	loot_kind.erase(item_id)
	loot_data.erase(item_id)


func open_nearby_container(actor: NetworkOperator, resource_id := -1) -> bool:
	if actor.ground_height > 0.85:
		return false
	var nearest_id := -1
	var nearest_distance := NetworkOperator.CONTAINER_RANGE
	for container_id in containers:
		if resource_id >= 0 and container_id != resource_id:
			continue
		var container: Dictionary = containers[container_id]
		if bool(container.opened):
			continue
		var distance: float = actor.position.distance_to(container.position)
		if distance <= nearest_distance and ROYALE_PHYSICS.can_reach(actor.position, actor.ground_height, container.position, blackout_door_locked):
			nearest_distance = distance
			nearest_id = int(container_id)
	if nearest_id < 0:
		return false
	var container: Dictionary = containers[nearest_id]
	if bool(container.opened):
		return false
	container.opened = true
	container.loot_generated = true
	containers[nearest_id] = container
	if bot_brain != null:
		bot_brain.hear(container.position, actor_id_for(actor), 180.0, round_time)
	var contents := roll_container_contents(str(container.type))
	for item: Dictionary in contents:
		item.source_container = nearest_id
		var spread := Vector2(round_rng.randf_range(-37.0, 37.0), round_rng.randf_range(31.0, 46.0))
		spawn_world_item(container.position + spread, item, container.position)
	if reference_mode:
		container_visuals[nearest_id] = container.duplicate()
		container_open_progress[nearest_id] = 0.0
	elif not server_mode and modern_view == null:
		_play_loot_sound(container.position, str(container.type), true)
	return true


func roll_container_contents(container_type: String) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	var rarity := roll_loot_rarity()
	match container_type:
		"ammo_crate":
			result.append({"id": "rifle_ammo", "kind": "ammo", "category": "rifle", "amount": round_rng.randi_range(24, 48), "rarity": rarity})
			result.append({"id": "pistol_ammo", "kind": "ammo", "category": "pistol", "amount": round_rng.randi_range(12, 24), "rarity": rarity})
		"medical_crate":
			result.append({"id": "medkit", "kind": "consumable", "amount": round_rng.randi_range(1, 2), "rarity": rarity})
			result.append({"id": "armor_plate", "kind": "armor", "amount": round_rng.randi_range(1, 2), "rarity": rarity})
		"equipment_crate":
			result.append({"id": "reinforced_grip", "kind": "attachment", "amount": 1, "rarity": rarity, "stats": {"damage": 0, "rate": 1.05}})
			result.append({"id": "smoke_grenade", "kind": "consumable", "amount": 1, "rarity": rarity})
		"abandoned_pack":
			result.append({"id": "armor_plate", "kind": "armor", "amount": 1, "rarity": rarity})
			result.append({"id": "rifle_ammo", "kind": "ammo", "category": "rifle", "amount": 18, "rarity": rarity})
		"safe":
			result.append({"id": "pistol", "kind": "weapon", "ammo": 12, "reserve": 30, "rarity": "rare"})
			result.append({"id": "pistol_ammo", "kind": "ammo", "category": "pistol", "amount": 24, "rarity": "rare"})
		"airdrop":
			result.append({"id": "rifle", "kind": "weapon", "ammo": 24, "reserve": 72, "rarity": "legendary"})
			result.append({"id": "armor_plate", "kind": "armor", "amount": 3, "rarity": "legendary"})
		_:
			if container_type in ["legendary_chest", "experimental_chest", "blackout_chest"]:
				rarity = "experimental" if container_type in ["experimental_chest", "blackout_chest"] else "legendary"
			result.append({"id": "pistol", "kind": "weapon", "ammo": 12, "reserve": RARITY_AMMO[rarity], "rarity": rarity})
			result.append({"id": "rifle_ammo", "kind": "ammo", "category": "rifle", "amount": RARITY_AMMO[rarity], "rarity": rarity})
			if round_rng.randf() < 0.65:
				result.append({"id": "medkit", "kind": "consumable", "amount": 1, "rarity": rarity})
	return result


func spawn_world_item(position: Vector2, item: Dictionary, source := Vector2.INF) -> int:
	var item_id := next_loot_id
	next_loot_id += 1
	var normalized := item.duplicate(true)
	normalized.rarity = str(normalized.get("rarity", "common"))
	normalized.amount = maxi(1, int(normalized.get("amount", 1)))
	loot[item_id] = ROYALE_PHYSICS.loot_position(position, source, blackout_door_locked)
	loot_data[item_id] = normalized
	loot_rarity[item_id] = normalized.rarity
	loot_kind[item_id] = "ammo" if normalized.get("kind", "") == "ammo" else "sidearm"
	return item_id


func use_quick_slot(actor: NetworkOperator, index: int) -> bool:
	if index < 0 or index >= actor.quick_slots.size():
		return false
	var item_id := str(actor.quick_slots[index])
	if item_id.is_empty():
		return false
	if NetworkOperator.WEAPONS.has(item_id):
		actor.switch_weapon(item_id)
		return true
	if item_id == "medkit" and int(actor.consumables.medkit) > 0 and actor.health < actor.max_health:
		actor.health = minf(actor.max_health, actor.health + 40.0)
		actor.consumables.medkit -= 1
	elif item_id == "armor_plate" and int(actor.consumables.armor_plate) > 0 and actor.armor < 100:
		actor.armor = mini(100, actor.armor + 25)
		actor.consumables.armor_plate -= 1
	elif item_id == "smoke_grenade" and int(actor.consumables.smoke_grenade) > 0:
		if smoke_clouds.size() >= 12:
			return false
		actor.consumables.smoke_grenade -= 1
		smoke_clouds.append({"position": actor.position, "remaining": 5.0})
	else:
		return false
	if int(actor.consumables[item_id]) <= 0:
		actor.quick_slots[index] = ""
	return true


@rpc("any_peer", "call_remote", "reliable")
func request_use_quick_slot(index: int) -> void:
	if not server_mode or phase != "playing":
		return
	var actor: NetworkOperator = actors.get(multiplayer.get_remote_sender_id())
	if actor == null or not actor.alive:
		return
	use_quick_slot(actor, index)


@rpc("any_peer", "call_remote", "reliable")
func request_inventory_action(action: String, source_index: int, target_index: int, amount: int) -> void:
	if not server_mode or phase != "playing":
		return
	var peer_id := multiplayer.get_remote_sender_id()
	var actor: NetworkOperator = actors.get(peer_id)
	if actor == null or not actor.alive:
		return
	var succeeded := false
	match action:
		"swap":
			succeeded = _swap_inventory_slots(actor, source_index, target_index)
		"drop":
			succeeded = _drop_inventory_slot(actor, source_index)
		"split":
			succeeded = _split_backpack_stack(actor, source_index, amount)
	if peer_id > 0:
		receive_inventory_action_result.rpc_id(
			peer_id, succeeded,
			"INVENTARIO ACTUALIZADO" if succeeded else "ACCION NO VALIDA O SIN ESPACIO"
		)


@rpc("authority", "call_remote", "reliable")
func receive_inventory_action_result(succeeded: bool, message: String) -> void:
	if not server_mode and inventory_overlay != null and inventory_overlay.visible:
		inventory_overlay.set_status(message)
		if not succeeded:
			_refresh_inventory_overlay()


func _swap_inventory_slots(actor: NetworkOperator, source: int, target: int) -> bool:
	if source == target or source < 0 or target < 0 or source >= NetworkOperator.QUICK_SLOT_COUNT + NetworkOperator.BACKPACK_CAPACITY or target >= NetworkOperator.QUICK_SLOT_COUNT + NetworkOperator.BACKPACK_CAPACITY:
		return false
	var source_is_quick := source < NetworkOperator.QUICK_SLOT_COUNT
	var target_is_quick := target < NetworkOperator.QUICK_SLOT_COUNT
	if source_is_quick and target_is_quick:
		var quick_value := actor.quick_slots[source]
		actor.quick_slots[source] = actor.quick_slots[target]
		actor.quick_slots[target] = quick_value
		return true
	if not source_is_quick and not target_is_quick:
		var source_bag := source - NetworkOperator.QUICK_SLOT_COUNT
		var target_bag := target - NetworkOperator.QUICK_SLOT_COUNT
		var bag_value: Dictionary = actor.backpack[source_bag]
		actor.backpack[source_bag] = actor.backpack[target_bag]
		actor.backpack[target_bag] = bag_value
		return true
	var quick_index := source if source_is_quick else target
	var backpack_index := target - NetworkOperator.QUICK_SLOT_COUNT if source_is_quick else source - NetworkOperator.QUICK_SLOT_COUNT
	if source_is_quick:
		var item_id := str(actor.quick_slots[quick_index])
		var item := _quick_slot_as_item(actor, item_id)
		var bag_item: Dictionary = actor.backpack[backpack_index]
		if item.is_empty():
			return false
		if NetworkOperator.WEAPONS.has(item_id) and actor.inventory.size() <= 1:
			return false
		if bag_item.is_empty():
			actor.backpack[backpack_index] = item
			actor.quick_slots[quick_index] = ""
			_remove_quick_item(actor, item_id)
			return true
		if str(bag_item.get("kind", "")) not in ["weapon", "consumable"]:
			return false
		var bag_item_id := str(bag_item.get("id", ""))
		if bag_item_id == item_id:
			return false
		if NetworkOperator.WEAPONS.has(bag_item_id) and actor.inventory.has(bag_item_id):
			return false
		actor.backpack[backpack_index] = item
		if NetworkOperator.WEAPONS.has(bag_item_id):
			actor.inventory[bag_item_id] = {
				"ammo": int(bag_item.get("ammo", 0)),
				"reserve": int(bag_item.get("reserve", 0)),
				"rarity": str(bag_item.get("rarity", "common"))
			}
			actor.ammo_by_category[bag_item_id] = int(bag_item.get("reserve", 0))
		else:
			actor.consumables[bag_item_id] = int(bag_item.get("amount", 0))
		actor.quick_slots[quick_index] = bag_item_id
		_remove_quick_item(actor, item_id)
		return true
	var item: Dictionary = actor.backpack[backpack_index]
	if item.is_empty() or str(item.get("kind", "")) not in ["weapon", "consumable"]:
		return false
	var item_id := str(item.get("id", ""))
	if (
		not actor.quick_slots[quick_index].is_empty()
		or actor.quick_slots.has(item_id)
		or (NetworkOperator.WEAPONS.has(item_id) and actor.inventory.has(item_id))
	):
		return false
	if NetworkOperator.WEAPONS.has(item_id):
		actor.inventory[item_id] = {"ammo": int(item.get("ammo", 0)), "reserve": int(item.get("reserve", 0)), "rarity": str(item.get("rarity", "common"))}
		actor.ammo_by_category[item_id] = int(item.get("reserve", 0))
	else:
		actor.consumables[item_id] = int(item.get("amount", 0))
	actor.quick_slots[quick_index] = item_id
	actor.backpack[backpack_index] = {}
	return true


func _quick_slot_as_item(actor: NetworkOperator, item_id: String) -> Dictionary:
	if NetworkOperator.WEAPONS.has(item_id) and actor.inventory.has(item_id):
		var weapon_item: Dictionary = actor.inventory[item_id].duplicate(true)
		if item_id == actor.weapon:
			weapon_item["ammo"] = actor.ammo
			weapon_item["reserve"] = actor.reserve
		weapon_item["id"] = item_id
		weapon_item["kind"] = "weapon"
		return weapon_item
	if item_id in actor.consumables and int(actor.consumables[item_id]) > 0:
		return {"id": item_id, "kind": "consumable", "amount": actor.consumables[item_id], "rarity": "common"}
	return {}


func _remove_quick_item(actor: NetworkOperator, item_id: String) -> void:
	if NetworkOperator.WEAPONS.has(item_id):
		if item_id == actor.weapon:
			for other_weapon in actor.inventory:
				if other_weapon != item_id:
					actor.switch_weapon(str(other_weapon))
					break
		actor.inventory.erase(item_id)
	elif item_id in actor.consumables:
		actor.consumables[item_id] = 0


func _split_backpack_stack(actor: NetworkOperator, slot: int, amount: int) -> bool:
	if slot < NetworkOperator.QUICK_SLOT_COUNT or slot >= NetworkOperator.QUICK_SLOT_COUNT + actor.backpack.size():
		return false
	var bag_index := slot - NetworkOperator.QUICK_SLOT_COUNT
	var item: Dictionary = actor.backpack[bag_index]
	var quantity := int(item.get("amount", 0))
	if item.is_empty() or amount < 1 or amount >= quantity:
		return false
	var empty_slot := _first_empty_backpack_slot(actor)
	if empty_slot < 0:
		return false
	var split_item := item.duplicate(true)
	split_item.amount = amount
	item.amount = quantity - amount
	actor.backpack[bag_index] = item
	actor.backpack[empty_slot] = split_item
	return true


func _drop_inventory_slot(actor: NetworkOperator, slot: int) -> bool:
	if slot < 0 or slot >= NetworkOperator.QUICK_SLOT_COUNT + actor.backpack.size():
		return false
	if slot < NetworkOperator.QUICK_SLOT_COUNT:
		var item_id := str(actor.quick_slots[slot])
		var item := _quick_slot_as_item(actor, item_id)
		if item.is_empty():
			return false
		if NetworkOperator.WEAPONS.has(item_id) and actor.inventory.size() <= 1:
			return false
		if NetworkOperator.WEAPONS.has(item_id) and item_id == actor.weapon:
			for other_weapon in actor.inventory:
				if other_weapon != item_id:
					actor.switch_weapon(str(other_weapon))
					break
		if NetworkOperator.WEAPONS.has(item_id):
			item["reserve"] = 0
		actor.quick_slots[slot] = ""
		_remove_quick_item(actor, item_id)
		spawn_world_item(actor.position + Vector2(18, 8), item, actor.position)
		return true
	var bag_index := slot - NetworkOperator.QUICK_SLOT_COUNT
	var item: Dictionary = actor.backpack[bag_index]
	if item.is_empty():
		return false
	spawn_world_item(actor.position + Vector2(18, 8), item, actor.position)
	actor.backpack[bag_index] = {}
	return true


func drop_actor_inventory(id: int, actor: NetworkOperator) -> void:
	if actor.dropped_inventory:
		return
	actor.dropped_inventory = true
	var offset := 0
	for weapon_id in actor.inventory.keys():
		var item: Dictionary = actor.inventory[weapon_id].duplicate(true)
		item["id"] = str(weapon_id)
		item["kind"] = "weapon"
		item["ammo"] = int(actor.ammo) if str(weapon_id) == actor.weapon else int(item.get("ammo", 0))
		item["reserve"] = 0
		item["rarity"] = str(item.get("rarity", "common"))
		_spawn_elimination_loot(actor, Vector2(offset * 10, 4), item)
		offset += 1
	for category in actor.ammo_by_category:
		var amount := int(actor.ammo_by_category[category])
		if amount > 0:
			_spawn_elimination_loot(actor, Vector2(offset * 10, 7), {
				"id": "%s_ammo" % category, "kind": "ammo", "category": category,
				"amount": amount, "rarity": "common"
			})
			offset += 1
	for item_id in actor.consumables:
		var amount := int(actor.consumables[item_id])
		if amount > 0:
			var kind := "armor" if item_id == "armor_plate" else "consumable"
			_spawn_elimination_loot(actor, Vector2(offset * 10, 10), {
				"id": item_id, "kind": kind, "amount": amount, "rarity": "common"
			})
			offset += 1
	for item: Dictionary in actor.backpack:
		if not item.is_empty():
			_spawn_elimination_loot(actor, Vector2(offset * 10, 12), item)
			offset += 1
	if actor.armor > 0:
		_spawn_elimination_loot(actor, Vector2(offset * 10, 14), {
			"id": "armor_plate", "kind": "armor", "amount": ceili(actor.armor / 25.0), "rarity": "common"
		})
	actor.inventory.clear()
	for index in actor.backpack.size():
		actor.backpack[index] = {}
	actor.consumables = {"medkit": 0, "armor_plate": 0, "smoke_grenade": 0}
	actor.ammo_by_category = {"rifle": 0, "pistol": 0}
	actor.armor = 0
	actor.quick_slots.fill("")


func _spawn_elimination_loot(actor: NetworkOperator, offset: Vector2, item: Dictionary) -> void:
	spawn_world_item(actor.position + offset, item, actor.position)


func _update_smoke_clouds(delta: float) -> void:
	for index in range(smoke_clouds.size() - 1, -1, -1):
		smoke_clouds[index].remaining = float(smoke_clouds[index].remaining) - delta
		if float(smoke_clouds[index].remaining) <= 0.0:
			smoke_clouds.remove_at(index)


func pack_smoke_metadata() -> PackedInt32Array:
	var metadata := PackedInt32Array()
	for cloud: Dictionary in smoke_clouds:
		var position: Vector2 = cloud.position
		metadata.append(roundi(position.x))
		metadata.append(roundi(position.y))
		metadata.append(roundi(float(cloud.remaining) * 10.0))
	return metadata


func roll_loot_rarity() -> String:
	var roll := round_rng.randf()
	if roll < 0.44:
		return "common"
	if roll < 0.70:
		return "uncommon"
	if roll < 0.86:
		return "rare"
	if roll < 0.94:
		return "epic"
	if roll < 0.985:
		return "legendary"
	return "experimental"


func rarity_color(rarity: String) -> Color:
	match rarity:
		"uncommon": return Color("7ea56b")
		"rare": return Color("6c9fc4")
		"epic": return Color("a184bb")
		"legendary": return Color("d7a977")
		"experimental": return Color("c85f4f")
		_: return Color("b4b8aa")


func server_fire(actor: NetworkOperator, source_id: int) -> void:
	match_stats[source_id].shots += 1
	var source_weapon_stats: Dictionary = match_stats[source_id].weapon_stats
	var weapon_name := str(actor.weapon)
	source_weapon_stats[weapon_name].shots += 1
	actor.ammo -= 1
	var weapon: Dictionary = NetworkOperator.WEAPONS[actor.weapon]
	actor.cooldown = weapon.interval
	if bot_brain != null:
		bot_brain.hear(actor.position, source_id, 740.0 if actor.weapon == "rifle" else 530.0, round_time)
	var trace: Dictionary = royale_world.trace(actor)
	var target: NetworkOperator = trace.target
	if target != null and target != actor and target.alive:
		match_stats[source_id].hits += 1
		var dealt_damage := minf(weapon.damage, target.health + target.armor)
		match_stats[source_id].damage += dealt_damage
		source_weapon_stats[weapon_name].hits += 1
		source_weapon_stats[weapon_name].damage += dealt_damage
		if weapon.damage >= target.health + target.armor:
			target.eliminated_by = source_id
			match_stats[source_id].kills += 1
			source_weapon_stats[weapon_name].kills += 1
		var absorbed := minf(target.armor, weapon.damage)
		target.armor -= int(absorbed)
		target.take_damage(weapon.damage - absorbed)
	if reference_mode:
		show_shot(ROYALE_PHYSICS.ground_point(trace.from), ROYALE_PHYSICS.ground_point(trace.to), trace.from.y, trace.to.y, source_id, trace.impact, trace.normal, weapon_name)
	else:
		for id in active_peers():
			show_shot.rpc_id(id, ROYALE_PHYSICS.ground_point(trace.from), ROYALE_PHYSICS.ground_point(trace.to), trace.from.y, trace.to.y, source_id, trace.impact, trace.normal, weapon_name)


func check_round_end() -> void:
	if phase == "finished":
		return
	var living: Array[int] = []
	for id in actors:
		if actors.has(id) and actors[id].alive:
			living.append(id)
	if living.size() <= 1:
		winner_id = living[0] if not living.is_empty() else 0
		finish_round()


func finish_round() -> void:
	if bot_brain != null and not reference_mode:
		print("BOT_DECISIONS: ", JSON.stringify(bot_brain.decision_counts))
		print("BOT_RESOURCES: ", JSON.stringify(bot_brain.resource_counts))
		print("BOT_UNJUSTIFIED_GROUND_JUMPS: ", bot_brain.unjustified_ground_jump_count)
	if phase == "finished":
		return
	if full_match_test_mode:
		var actor_state := {}
		for actor_id in actors:
			var actor: NetworkOperator = actors[actor_id]
			actor_state[actor_id] = {
				"alive": actor.alive, "health": actor.health,
				"position": [actor.position.x, actor.position.y]
			}
		print("FULL_MATCH_END_STATE: %s" % JSON.stringify({
			"match_id": current_match_id, "round_time": round_time,
			"zone_radius": zone_radius, "winner": winner_id,
			"eliminated": eliminated, "actors": actor_state
		}))
	if winner_id != 0:
		placements[winner_id] = 1
	var base_results: Dictionary = {}
	var payout_entries: Array[Dictionary] = []
	for id in match_stats:
		var player_stats: Dictionary = match_stats[id]
		if actors.has(id) and actors[id].alive:
			player_stats.survival = reported_survival_seconds()
		if not placements.has(id):
			placements[id] = maxi(1, round_roster_size - eliminated.size() + 1)
		var profile: Dictionary = profile_data_by_peer.get(id, {})
		var total_xp := int(profile.get("xp", 0))
		base_results[id] = {
			"placement": placements[id], "winner": id == winner_id and winner_id != 0,
			"killed_by": int(player_stats.eliminated_by), "stats": player_stats.duplicate(true),
			"finalized": true, "rewards_pending": profile_id_by_peer.has(id),
			"xp_earned": 0, "scrap_earned": 0,
			"session_xp": total_xp, "session_scrap": int(profile.get("scrap", 0)),
			"level": int(profile.get("level", 1)),
			"level_progress": int(profile.get("level_progress", 0)), "next_level_xp": 500,
			"weapon": str(actors[id].weapon) if actors.has(id) else "rifle",
			"players_remaining": living_player_count()
		}
		if id > 0 and profile_id_by_peer.has(id):
			payout_entries.append({
				"player_id": str(profile_id_by_peer[id]),
				"placement": int(placements[id]),
				"winner": id == winner_id and winner_id != 0,
				"stats": {
					"kills": int(player_stats.kills), "damage": float(player_stats.damage),
					"shots": int(player_stats.shots), "hits": int(player_stats.hits),
					"survival": float(player_stats.survival),
					"blackout_events": int(player_stats.blackout_events)
				},
				"weapon_stats": player_stats.weapon_stats.duplicate(true)
			})
	match_results = base_results.duplicate(true)
	phase = "finished"
	if not payout_entries.is_empty():
		pending_match_payload = {
			"match_id": current_match_id, "roster_size": round_roster_size,
			"entries": payout_entries
		}
		pending_match_results = base_results.duplicate(true)
		pending_reward_timer = 0.0
		if not _write_pending_reward(pending_match_payload):
			push_error("La recompensa no se entregara hasta guardar el diario durable de partida.")
		else:
			_commit_pending_reward()
	print("Partida terminada. Ganador: %d" % winner_id)
	if full_match_test_mode:
		_print_full_match_test_metrics()


func _print_full_match_test_metrics() -> void:
	if not full_match_test_mode or test_tick_count <= 0:
		return
	print("FULL_MATCH_SERVER_METRICS: %s" % JSON.stringify({
		"physics_ticks": test_tick_count,
		"server_tick_avg_ms": float(test_tick_total_usec) / float(test_tick_count) / 1000.0,
		"server_tick_max_ms": float(test_tick_max_usec) / 1000.0,
		"snapshot_batches": test_snapshot_count,
		"snapshot_chunks": test_snapshot_chunk_count,
		"snapshot_payload_bytes": test_snapshot_payload_bytes,
		"snapshot_chunk_max_bytes": test_snapshot_chunk_max_bytes
	}))


func _pending_reward_directory() -> String:
	if not pending_reward_directory_override.is_empty():
		return pending_reward_directory_override
	return ProjectSettings.globalize_path("user://pending_match_rewards")


func _pending_reward_path(match_id: String) -> String:
	if not PLAYER_IDENTITY_SCRIPT.is_valid_uuid(match_id):
		return ""
	return _pending_reward_directory().path_join("%s.json" % match_id)


func _write_pending_reward(payload: Dictionary) -> bool:
	var match_id := str(payload.get("match_id", ""))
	var final_path := _pending_reward_path(match_id)
	if final_path.is_empty():
		push_error("No se pudo crear el diario: UUID de partida invalido.")
		return false
	var directory_error := DirAccess.make_dir_recursive_absolute(_pending_reward_directory())
	if directory_error != OK:
		push_error("No se pudo crear el directorio de recompensas pendientes: %s" % error_string(directory_error))
		return false
	if FileAccess.file_exists(final_path):
		return true
	var temporary_path := final_path + ".tmp"
	var file := FileAccess.open(temporary_path, FileAccess.WRITE)
	if file == null:
		push_error("No se pudo abrir el diario durable de recompensas: %s" % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify(payload))
	file.flush()
	file.close()
	var rename_error := DirAccess.rename_absolute(temporary_path, final_path)
	if rename_error != OK:
		push_error("No se pudo confirmar el diario durable de recompensas: %s" % error_string(rename_error))
		if FileAccess.file_exists(temporary_path):
			DirAccess.remove_absolute(temporary_path)
		return false
	return true


func recover_pending_rewards() -> bool:
	var directory_path := _pending_reward_directory()
	var directory_error := DirAccess.make_dir_recursive_absolute(directory_path)
	if directory_error != OK:
		push_error("No se pudo abrir el diario de partidas: %s" % error_string(directory_error))
		return false
	var directory := DirAccess.open(directory_path)
	if directory == null:
		push_error("No se pudo leer el diario de partidas.")
		return false
	var recovered := true
	for filename in directory.get_files():
		if not filename.ends_with(".json"):
			continue
		var path := directory_path.path_join(filename)
		var parsed := JSON.new()
		if parsed.parse(FileAccess.get_file_as_string(path)) != OK or not parsed.data is Dictionary:
			push_error("El diario de recompensas %s esta corrupto; requiere revision." % filename)
			recovered = false
			continue
		var payload: Dictionary = parsed.data
		if not _valid_pending_payload(payload, filename):
			push_error("El diario de recompensas %s no tiene una forma valida." % filename)
			recovered = false
			continue
		var result: Dictionary = profile_database.record_match(
			str(payload.match_id), int(payload.roster_size), payload.entries
		)
		if not result.get("ok", false):
			push_error("No se pudo recuperar la partida %s: %s" % [filename, result.get("error", "error SQLite")])
			recovered = false
			continue
		var remove_error := DirAccess.remove_absolute(path)
		if remove_error != OK:
			push_error("Se guardo la partida pero no se pudo retirar su diario: %s" % error_string(remove_error))
			recovered = false
		else:
			print("Recompensa de partida recuperada: %s" % str(payload.match_id))
	return recovered


func _valid_pending_payload(payload: Dictionary, filename: String) -> bool:
	var match_id := str(payload.get("match_id", ""))
	return (
		PLAYER_IDENTITY_SCRIPT.is_valid_uuid(match_id)
		and filename == "%s.json" % match_id
		and int(payload.get("roster_size", 0)) >= 1
		and payload.get("entries", null) is Array
	)


func _commit_pending_reward() -> void:
	if pending_match_payload.is_empty() or profile_database == null:
		return
	var payload := pending_match_payload
	if not FileAccess.file_exists(_pending_reward_path(str(payload.match_id))):
		if not _write_pending_reward(payload):
			pending_reward_timer = REWARD_RETRY_INTERVAL
			return
	var result: Dictionary = profile_database.record_match(
		str(payload.match_id), int(payload.roster_size), payload.entries
	)
	if not result.get("ok", false):
		pending_reward_timer = REWARD_RETRY_INTERVAL
		push_error("Recompensa pendiente para %s: %s" % [
			str(payload.match_id), result.get("error", "error SQLite")
		])
		return
	var remove_error := DirAccess.remove_absolute(_pending_reward_path(str(payload.match_id)))
	if remove_error != OK:
		pending_reward_timer = REWARD_RETRY_INTERVAL
		push_error("La recompensa se guardo, pero el diario sigue pendiente: %s" % error_string(remove_error))
		return
	_apply_committed_rewards(result)
	pending_match_payload.clear()
	pending_match_results.clear()
	pending_reward_timer = 0.0


func _apply_committed_rewards(result: Dictionary) -> void:
	var rewards: Array = result.get("rewards", [])
	var connected_peers := active_peers()
	for item: Dictionary in rewards:
		var reward: Dictionary = item.get("reward", item)
		var player_id := str(reward.get("player_id", item.get("player_id", "")))
		var peer_id := int(profile_peer_by_id.get(player_id, 0))
		if peer_id == 0:
			continue
		var profile: Dictionary = reward.get("profile", {})
		if profile.is_empty():
			continue
		profile_data_by_peer[peer_id] = profile
		session_progress[peer_id] = {"total_xp": int(profile.xp), "scrap": int(profile.scrap)}
		if pending_match_results.has(peer_id):
			var player_result: Dictionary = pending_match_results[peer_id].duplicate(true)
			player_result.merge({
				"rewards_pending": false,
				"xp_earned": int(reward.get("xp_earned", 0)),
				"scrap_earned": int(reward.get("scrap_earned", 0)),
				"session_xp": int(profile.xp), "session_scrap": int(profile.scrap),
				"level": int(profile.level), "level_progress": int(profile.level_progress),
				"next_level_xp": int(profile.next_level_xp),
				"previous": reward.get("previous", {}),
				"new_achievements": reward.get("new_achievements", []),
				"cosmetics_unlocked": reward.get("cosmetics_unlocked", []),
				"level_up": bool(reward.get("level_up", false))
			}, true)
			match_results[peer_id] = player_result
		if connected_peers.has(peer_id):
			receive_profile_update.rpc_id(peer_id, profile)
	_release_disconnected_profiles()


func _process_pending_reward(delta: float) -> void:
	if not server_mode or pending_match_payload.is_empty():
		return
	pending_reward_timer = maxf(0.0, pending_reward_timer - delta)
	if pending_reward_timer == 0.0:
		_commit_pending_reward()


func make_snapshot() -> Dictionary:
	var players := {}
	for id in actors:
		var actor: NetworkOperator = actors[id]
		players[id] = {
			"position": actor.position, "facing": actor.facing, "health": actor.health,
			"ammo": actor.ammo, "reserve": actor.reserve, "alive": actor.alive,
			"reloading": actor.reload_remaining > 0.0, "weapon": actor.weapon,
			"inventory": actor.inventory_snapshot(), "bot": -int(id) if id < 0 else 0,
			"armor": actor.armor, "kills": int(match_stats.get(id, {}).get("kills", 0)),
			"cosmetics": _pack_cosmetics(actor.cosmetics_equipped),
			"deployment_state": actor.deployment_state, "altitude": actor.altitude,
			"ground_height": actor.ground_height, "pitch": actor.aim_pitch,
			"air": actor.visual_air, "reload_ms": clampi(roundi(actor.reload_remaining * 1000.0), 0, 2000)
		}
	var snapshot := {
		"phase": phase, "owner": owner_id, "count": participants.size(), "winner": winner_id,
		"eliminated": eliminated.duplicate(), "zone": zone_radius, "players": players,
		"zone_seconds": ceili(maxf(0.0, ROUND_DURATION - round_time)),
		"loot": loot.duplicate(), "loot_meta": pack_loot_metadata(),
		"containers_meta": pack_container_metadata(),
		"smoke_meta": pack_smoke_metadata(),
		"fill_bots": fill_bots, "blackout": blackout_active, "blackout_door": blackout_door_locked,
		"countdown": countdown_remaining, "dropship_from": dropship_from,
		"dropship_to": dropship_to, "dropship_position": dropship_position,
		"dropship_elapsed": dropship_elapsed
	}
	if full_match_test_mode:
		snapshot["test_match_id"] = current_match_id
		snapshot["test_result_ack_count"] = full_match_test_result_acks.size()
	return snapshot


func make_player_result(id: int) -> Dictionary:
	var result: Dictionary
	if match_results.has(id):
		result = match_results[id].duplicate(true)
	else:
		if not match_stats.has(id):
			return {}
		var player_stats: Dictionary = match_stats[id]
		var profile: Dictionary = profile_data_by_peer.get(id, {})
		result = {
			"placement": int(placements.get(id, 0)), "winner": false,
			"killed_by": int(player_stats.eliminated_by), "stats": player_stats.duplicate(true),
			"finalized": false, "xp_earned": 0, "scrap_earned": 0,
			"session_xp": int(profile.get("xp", 0)), "session_scrap": int(profile.get("scrap", 0)),
			"level": int(profile.get("level", 1)),
			"level_progress": int(profile.get("level_progress", 0)), "next_level_xp": 500,
			"weapon": str(actors[id].weapon) if actors.has(id) else "rifle",
			"players_remaining": living_player_count()
		}
	var public_stats: Dictionary = result.get("stats", {}).duplicate(true)
	public_stats.erase("weapon_stats")
	result["stats"] = public_stats
	var previous: Dictionary = result.get("previous", {})
	if not previous.is_empty():
		result["previous"] = {
			"matches_played": int(previous.get("matches_played", 0)),
			"eliminations": int(previous.get("eliminations", 0))
		}
	var achievements: Array = result.get("new_achievements", [])
	if not achievements.is_empty():
		result["new_achievements"] = [{"id": str(achievements[0].get("id", ""))}]
	result.erase("cosmetics_unlocked")
	return result


func _pack_cosmetics(equipped: Dictionary) -> PackedStringArray:
	var packed := PackedStringArray()
	for slot: String in COSMETIC_SLOT_ORDER:
		packed.append(str(equipped.get(slot, "")))
	return packed


func _unpack_cosmetics(packed: PackedStringArray) -> Dictionary:
	var equipped: Dictionary = {}
	for index in mini(packed.size(), COSMETIC_SLOT_ORDER.size()):
		equipped[COSMETIC_SLOT_ORDER[index]] = str(packed[index])
	return equipped


func living_player_count() -> int:
	var count := 0
	for actor: NetworkOperator in actors.values():
		if actor.alive:
			count += 1
	return count


func pack_loot_metadata() -> PackedInt32Array:
	var metadata := PackedInt32Array()
	var item_ids: Array = loot.keys()
	item_ids.sort()
	for item_id in item_ids:
		var item: Dictionary = loot_data.get(item_id, {})
		metadata.append(int(item_id))
		metadata.append(maxi(0, RARITY_ORDER.find(str(loot_rarity.get(item_id, "common")))))
		metadata.append(loot_type_code(item) | ((int(item.get("source_container", -1)) + 1) << LOOT_TYPE_BITS))
		metadata.append(clampi(int(item.get("amount", 1)), 0, 999))
	return metadata


func loot_type_code(item: Dictionary) -> int:
	match str(item.get("id", "")):
		"pistol": return 2
		"rifle": return 3
		"rifle_ammo": return 4
		"pistol_ammo": return 5
		"armor_plate": return 6
		"medkit": return 7
		"reinforced_grip": return 8
		"smoke_grenade": return 9
		_: return 10


func loot_item_name(type_code: int) -> String:
	match type_code:
		2: return "pistol"
		3: return "rifle"
		4: return "rifle_ammo"
		5: return "pistol_ammo"
		6: return "armor_plate"
		7: return "medkit"
		8: return "reinforced_grip"
		9: return "smoke_grenade"
		_: return "field_equipment"


func loot_item_kind(type_code: int) -> String:
	match type_code:
		2, 3: return "weapon"
		4, 5: return "ammo"
		6: return "armor"
		7, 9: return "consumable"
		_: return "attachment"


func pack_container_metadata() -> PackedInt32Array:
	var metadata := PackedInt32Array()
	var container_ids: Array = containers.keys()
	container_ids.sort()
	for container_id in container_ids:
		var container: Dictionary = containers[container_id]
		var position: Vector2 = container.position
		metadata.append(int(container_id))
		metadata.append(roundi(position.x))
		metadata.append(roundi(position.y))
		metadata.append(CONTAINER_TYPES.find(str(container.type)))
		metadata.append(int(container.opened))
	return metadata


func snapshot_chunks(snapshot: Dictionary) -> Array[Dictionary]:
	var chunks: Array[Dictionary] = []
	var header := snapshot.duplicate()
	header.players = {}
	header.loot = {}
	header.loot_meta = PackedInt32Array()
	chunks.append(header)
	var loot_batch: Dictionary = {}
	var loot_meta_batch := PackedInt32Array()
	var item_ids: Array = snapshot.loot.keys()
	item_ids.sort()
	# Item IDs are also encoded as int32 in the metadata. Their Variant width,
	# the Vector2 width and the four packed ints are fixed for every entry.
	var empty_bytes := var_to_bytes({"loot": {}, "loot_meta": PackedInt32Array()}).size()
	var item_bytes := var_to_bytes({"loot": {0: Vector2.ZERO}, "loot_meta": PackedInt32Array([0, 0, 0, 0])}).size() - empty_bytes
	var batch_capacity := maxi(1, floori(float(MAX_SNAPSHOT_CHUNK_BYTES - empty_bytes) / item_bytes))
	for item_index in item_ids.size():
		if loot_batch.size() == batch_capacity:
			chunks.append({"loot": loot_batch, "loot_meta": loot_meta_batch})
			loot_batch = {}
			loot_meta_batch = PackedInt32Array()
		var item_id := int(item_ids[item_index])
		loot_batch[item_id] = snapshot.loot[item_id]
		for offset in 4:
			loot_meta_batch.append(snapshot.loot_meta[item_index * 4 + offset])
	if not loot_batch.is_empty():
		chunks.append({"loot": loot_batch, "loot_meta": loot_meta_batch})
	var batch: Dictionary = {}
	for id in snapshot.players:
		var candidate: Dictionary = batch.duplicate()
		candidate[id] = snapshot.players[id]
		if not batch.is_empty() and var_to_bytes({"players": candidate}).size() > MAX_SNAPSHOT_CHUNK_BYTES:
			chunks.append({"players": batch})
			batch = {}
		batch[id] = snapshot.players[id]
		if var_to_bytes({"players": batch}).size() > MAX_SNAPSHOT_CHUNK_BYTES:
			push_error("La instantanea de un jugador supera el limite de paquete.")
			chunks.append({"players": batch})
			batch = {}
	if not batch.is_empty():
		chunks.append({"players": batch})
	if chunks.size() + 2 > MAX_SNAPSHOT_CHUNKS:
		push_error("La instantanea supera el maximo de fragmentos configurado.")
	return chunks


func inventory_snapshot_chunks(actor: NetworkOperator) -> Array[Dictionary]:
	var inventory_state := actor.inventory_state_snapshot()
	inventory_state.erase("weapon_specs")
	var parts: Array[Dictionary] = [{"inventory_state": inventory_state}]
	if var_to_bytes(parts[0]).size() <= MAX_SNAPSHOT_CHUNK_BYTES:
		return parts
	var full_backpack: Array = inventory_state.backpack
	inventory_state.backpack = []
	inventory_state.backpack.resize(full_backpack.size())
	inventory_state.backpack.fill({})
	var batch := {}
	for index in full_backpack.size():
		if full_backpack[index].is_empty():
			continue
		var candidate := batch.duplicate()
		candidate[index] = full_backpack[index]
		if not batch.is_empty() and var_to_bytes({"inventory_backpack_items": candidate}).size() > MAX_SNAPSHOT_CHUNK_BYTES:
			parts.append({"inventory_backpack_items": batch})
			batch = {index: full_backpack[index]}
		else:
			batch = candidate
	if not batch.is_empty():
		parts.append({"inventory_backpack_items": batch})
	return parts


func _room_roster() -> PackedStringArray:
	var roster := PackedStringArray()
	for id in participants:
		if profile_data_by_peer.has(id):
			var username := str(profile_data_by_peer[id].get("username", "OPERADOR"))
			roster.append(username + (" (ANFITRION)" if id == owner_id else ""))
	return roster


@rpc("authority", "call_remote", "reliable")
func receive_room_roster(roster: PackedStringArray) -> void:
	room_roster = roster


func _server_snapshot_interval() -> float:
	if not hosted_ready_path.is_empty() and phase in ["lobby", "finished"]:
		return 0.2
	if multiplayer.multiplayer_peer is WebSocketMultiplayerPeer:
		return 1.0 / 30.0
	return INPUT_INTERVAL


func send_snapshot(snapshot: Dictionary) -> void:
	if phase == "lobby":
		var roster := _room_roster()
		if roster != last_sent_room_roster:
			last_sent_room_roster = roster
			for id in active_peers():
				receive_room_roster.rpc_id(id, roster)
	snapshot_sequence += 1
	if full_match_test_mode:
		test_snapshot_count += 1
	var recipients := active_peers()
	var websocket := multiplayer.multiplayer_peer as WebSocketMultiplayerPeer
	if websocket != null and not full_match_test_mode:
		var needs_chunks: Array[int] = []
		for id in recipients:
			var socket := websocket.get_peer(id)
			if socket == null or socket.get_current_outbound_buffered_amount() > 32768:
				continue
			var payload := snapshot.duplicate()
			if actors.has(id):
				payload["inventory_state"] = actors[id].inventory_state_snapshot()
			payload["result"] = make_player_result(id)
			# TCP already handles segmentation. Keep the existing RPC format so
			# browsers that have not refreshed can still receive the update.
			if var_to_bytes(payload).size() <= 30000:
				receive_snapshot_chunk.rpc_id(id, snapshot_sequence, 0, 1, payload)
			else:
				needs_chunks.append(id)
		recipients = needs_chunks
	if recipients.is_empty():
		return
	var shared_chunks := snapshot_chunks(snapshot)
	var shared_sizes := _snapshot_sizes(shared_chunks)
	if shared_sizes.is_empty():
		return
	for id in recipients:
		var private_chunks: Array[Dictionary] = []
		if actors.has(id):
			private_chunks = inventory_snapshot_chunks(actors[id])
		private_chunks.append({"result": make_player_result(id)})
		var count := shared_chunks.size() + private_chunks.size()
		if count > MAX_SNAPSHOT_CHUNKS:
			push_error("La instantanea supera el maximo de fragmentos configurado.")
			continue
		var private_sizes := _snapshot_sizes(private_chunks)
		if private_sizes.is_empty():
			continue
		if full_match_test_mode:
			test_snapshot_chunk_count += count
			for payload_size in shared_sizes + private_sizes:
				test_snapshot_payload_bytes += payload_size
				test_snapshot_chunk_max_bytes = maxi(test_snapshot_chunk_max_bytes, payload_size)
		for index in shared_chunks.size():
			receive_snapshot_chunk.rpc_id(id, snapshot_sequence, index, count, shared_chunks[index])
		for index in private_chunks.size():
			receive_snapshot_chunk.rpc_id(id, snapshot_sequence, shared_chunks.size() + index, count, private_chunks[index])


func _snapshot_sizes(chunks: Array[Dictionary]) -> PackedInt32Array:
	var sizes := PackedInt32Array()
	for chunk in chunks:
		var size := var_to_bytes(chunk).size()
		if size > MAX_SNAPSHOT_CHUNK_BYTES:
			push_error("Fragmento de instantanea por encima del limite de paquete.")
			return PackedInt32Array()
		sizes.append(size)
	return sizes


func active_peers() -> Array[int]:
	var result: Array[int] = []
	var peer := multiplayer.multiplayer_peer
	for id in multiplayer.get_peers():
		if not participants.has(id):
			continue
		if peer is ENetMultiplayerPeer:
			var connection: ENetPacketPeer = peer.get_peer(id)
			if connection == null or connection.get_state() != ENetPacketPeer.STATE_CONNECTED or connection.get_channels() == 0:
				continue
		elif peer is WebSocketMultiplayerPeer:
			var connection: WebSocketPeer = peer.get_peer(id)
			if connection == null or connection.get_ready_state() != WebSocketPeer.STATE_OPEN:
				continue
		result.append(id)
	return result


@rpc("authority", "call_remote", "unreliable_ordered")
func receive_snapshot_chunk(frame: int, index: int, total: int, chunk: Dictionary) -> void:
	if server_mode:
		return
	var snapshot := collect_snapshot_chunk(frame, index, total, chunk)
	if not snapshot.is_empty():
		if OS.has_feature("web"):
			last_snapshot_received = Time.get_ticks_msec()
			queued_web_snapshot = snapshot
		else:
			receive_snapshot(snapshot)


func collect_snapshot_chunk(frame: int, index: int, total: int, chunk: Dictionary) -> Dictionary:
	if frame <= completed_snapshot_sequence or frame < pending_snapshot_sequence:
		return {}
	if total < 1 or total > MAX_SNAPSHOT_CHUNKS or index < 0 or index >= total:
		return {}
	if frame > pending_snapshot_sequence:
		pending_snapshot_sequence = frame
		pending_snapshot_parts.clear()
		pending_snapshot_total = total
	if total != pending_snapshot_total:
		return {}
	pending_snapshot_parts[index] = chunk
	if pending_snapshot_parts.size() != total or not pending_snapshot_parts.has(0):
		return {}
	var snapshot: Dictionary = pending_snapshot_parts[0]
	for part in range(1, total):
		var chunk_data: Dictionary = pending_snapshot_parts[part]
		if chunk_data.has("players"):
			snapshot.players.merge(chunk_data.players)
		if chunk_data.has("loot"):
			snapshot.loot.merge(chunk_data.loot)
			snapshot.loot_meta.append_array(chunk_data.get("loot_meta", PackedInt32Array()))
		if chunk_data.has("inventory_state"):
			snapshot["inventory_state"] = chunk_data.inventory_state
			snapshot.inventory_state["weapon_specs"] = NetworkOperator.WEAPONS
		if chunk_data.has("inventory_backpack_items") and snapshot.has("inventory_state"):
			var backpack: Array = snapshot.inventory_state.backpack
			for slot in chunk_data.inventory_backpack_items:
				if slot is int and slot >= 0 and slot < backpack.size():
					backpack[slot] = chunk_data.inventory_backpack_items[slot]
		if chunk_data.has("result"):
			snapshot["result"] = chunk_data.result
	completed_snapshot_sequence = frame
	pending_snapshot_parts.clear()
	return snapshot


func receive_snapshot(snapshot: Dictionary) -> void:
	if server_mode:
		return
	last_snapshot_received = Time.get_ticks_msec()
	latest_snapshot = snapshot
	phase = snapshot.phase
	if deployment_loading != null:
		deployment_loading.update_countdown(phase == "countdown", float(snapshot.countdown), COUNTDOWN_DURATION)
	owner_id = snapshot.owner
	if auto_start_local_match and profile_authenticated and phase == "lobby" and owner_id == multiplayer.get_unique_id():
		auto_start_local_match = false
		request_start.rpc_id(1)
	winner_id = snapshot.winner
	zone_radius = snapshot.zone
	dropship_from = snapshot.get("dropship_from", dropship_from)
	dropship_to = snapshot.get("dropship_to", dropship_to)
	dropship_position = snapshot.get("dropship_position", dropship_position)
	dropship_elapsed = snapshot.get("dropship_elapsed", dropship_elapsed)
	var previous_containers := container_visuals
	container_visuals = {}
	loot = snapshot.get("loot", {})
	loot_rarity.clear()
	loot_kind.clear()
	loot_data.clear()
	loot_amount.clear()
	loot_visual_code.clear()
	var loot_meta: PackedInt32Array = snapshot.get("loot_meta", PackedInt32Array())
	for metadata_index in range(0, loot_meta.size(), 4):
		if metadata_index + 3 >= loot_meta.size():
			continue
		var item_id := loot_meta[metadata_index]
		if not loot.has(item_id):
			continue
		var rarity_index := loot_meta[metadata_index + 1]
		if rarity_index < 0 or rarity_index >= RARITY_ORDER.size():
			continue
		var packed_kind := loot_meta[metadata_index + 2]
		var type_code := packed_kind & LOOT_TYPE_MASK
		var amount := loot_meta[metadata_index + 3]
		loot_rarity[item_id] = RARITY_ORDER[rarity_index]
		loot_kind[item_id] = "ammo" if type_code in [4, 5] else "sidearm"
		loot_amount[item_id] = amount
		loot_visual_code[item_id] = type_code
		loot_data[item_id] = {
			"id": loot_item_name(type_code), "kind": loot_item_kind(type_code),
			"amount": amount, "rarity": RARITY_ORDER[rarity_index],
			"source_container": (packed_kind >> LOOT_TYPE_BITS) - 1
		}
	container_visuals.clear()
	var container_meta: PackedInt32Array = snapshot.get("containers_meta", PackedInt32Array())
	for metadata_index in range(0, container_meta.size(), 5):
		if metadata_index + 4 >= container_meta.size():
			continue
		var container_id := container_meta[metadata_index]
		var type_index := container_meta[metadata_index + 3]
		if type_index < 0 or type_index >= CONTAINER_TYPES.size():
			continue
		var was_open := bool(previous_containers.get(container_id, {}).get("opened", false))
		var is_open := container_meta[metadata_index + 4] != 0
		container_visuals[container_id] = {
			"type": CONTAINER_TYPES[type_index],
			"position": Vector2(container_meta[metadata_index + 1], container_meta[metadata_index + 2]),
			"opened": is_open
		}
		if is_open and not was_open:
			container_open_progress[container_id] = 0.0
			if modern_view == null:
				_play_loot_sound(container_visuals[container_id].position, CONTAINER_TYPES[type_index], true)
		elif not is_open:
			container_open_progress[container_id] = 0.0
	var previous_players := snapshots
	snapshots = snapshot.players
	if snapshots.has(multiplayer.get_unique_id()) and snapshot.has("inventory_state"):
		snapshots[multiplayer.get_unique_id()]["inventory_state"] = snapshot.inventory_state
	if inventory_overlay != null and inventory_overlay.visible:
		var own_state: Dictionary = snapshots.get(multiplayer.get_unique_id(), {})
		if phase != "playing" or not own_state.get("alive", false):
			_close_inventory_overlay()
	result_data = snapshot.get("result", {})
	if not result_data.has("cosmetics_equipped"):
		result_data["cosmetics_equipped"] = profile_data.get("cosmetics_equipped", {})
	var killer_id := int(result_data.get("killed_by", 0))
	result_data["killer_name"] = participant_name(killer_id) if killer_id != 0 else "ZONA / SENAL PERDIDA"
	eliminated.assign(snapshot.eliminated)
	arena.set_blackout(snapshot.blackout, snapshot.blackout_door)
	for id in actors.keys():
		if not snapshots.has(id):
			actors[id].queue_free()
			actors.erase(id)
	for id in snapshots:
		var data: Dictionary = snapshots[id]
		if not actors.has(id):
			var actor := NetworkOperator.new()
			actor.position = data.position
			add_child(actor)
			if modern_view != null:
				actor.hide()
			actor.setup_body(2)
			actors[id] = actor
		var actor: NetworkOperator = actors[id]
		if id == multiplayer.get_unique_id() and local_prediction_active:
			actor.facing = local_prediction_aim
			actor.position = actor.position.lerp(data.position, 0.35)
		else:
			actor.facing = data.facing
		actor.ground_height = float(data.get("ground_height", 0.0))
		actor.aim_pitch = float(data.get("pitch", 0.0))
		var packed_cosmetics: Variant = data.get("cosmetics", {})
		if packed_cosmetics != previous_players.get(id, {}).get("cosmetics"):
			if packed_cosmetics is PackedStringArray:
				actor.set_cosmetics(_unpack_cosmetics(packed_cosmetics))
			else:
				actor.set_cosmetics(packed_cosmetics)
		var health := float(data.health)
		if actor.health > health or actor.armor > int(data.get("armor", 0)):
			actor.hit_flash = 0.16
		actor.health = health
		actor.weapon = str(data.weapon)
		actor.reload_remaining = float(data.get("reload_ms", 0)) * 0.001
		actor.visual_air = int(data.get("air", 0))
		actor.alive = data.alive
		actor.armor = int(data.get("armor", actor.armor))
		actor.bot_number = data.bot
		actor.deployment_state = data.get("deployment_state", "landed")
		actor.altitude = data.get("altitude", 0.0)
		actor.collision_layer = 2 if actor.deployment_state == "landed" else 0
		actor.queue_redraw()
	_refresh_inventory_overlay()
	smoke_clouds.clear()
	var smoke_meta: PackedInt32Array = snapshot.get("smoke_meta", PackedInt32Array())
	for metadata_index in range(0, smoke_meta.size(), 3):
		if metadata_index + 2 < smoke_meta.size() and smoke_meta[metadata_index + 2] > 0:
			smoke_clouds.append({
				"position": Vector2(smoke_meta[metadata_index], smoke_meta[metadata_index + 1]),
				"remaining": float(smoke_meta[metadata_index + 2]) / 10.0
			})
	if smoke_layer != null:
		smoke_layer.set_clouds(smoke_clouds)
	var own_id := multiplayer.get_unique_id()
	var ping := -1
	var peer := multiplayer.multiplayer_peer
	if peer is ENetMultiplayerPeer:
		var server_peer: ENetPacketPeer = peer.get_peer(1)
		if server_peer != null:
			ping = int(server_peer.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME))
	if performance_monitor != null:
		performance_monitor.rtt_ms = ping
	var text := "DEADZONE / SALA EXPERIMENTAL  %d/%d  |  %s  |  ESC menu\n" % [snapshot.count, MAX_PLAYERS, "RTT %d ms" % ping if ping >= 0 else "WEB"]
	if profile_authenticated:
		text += "%s  |  NIVEL %02d  |  %d SCRAP\n" % [
			str(profile_data.get("username", "OPERADOR")),
			int(profile_data.get("level", 1)), int(profile_data.get("scrap", 0))
		]
	else:
		text += "%s\n" % profile_status_message
	if phase == "lobby":
		if web_room_panel != null:
			web_room_panel.update_room(room_roster, MAX_PLAYERS, own_id == owner_id, snapshot.fill_bots)
		else:
			text += "BOTS: %s  |  " % ("ACTIVADOS" if snapshot.fill_bots else "DESACTIVADOS")
			text += "B: cambiar  |  ENTER: iniciar" if own_id == owner_id else "Esperando al anfitrion"
			for index in range(0, room_roster.size(), 4):
				text += "\n" + "  ·  ".join(room_roster.slice(index, index + 4))
	elif phase == "countdown":
		text += "DESPLIEGUE EN %d" % ceili(snapshot.countdown)
	elif phase == "deployment":
		var own: Dictionary = snapshots.get(own_id, {})
		var deployment_state := str(own.get("deployment_state", "aboard"))
		text += "DROPSHIP-09  |  RUTA %02d%%" % int(dropship_elapsed / DROPSHIP_ROUTE_DURATION * 100.0)
		match deployment_state:
			"aboard":
				text += "\nEN CABINA  |  ESPACIO: SALTAR  |  RUTA AUTOMATICA AL FINALIZAR"
			"freefall":
				text += "\nCAIDA LIBRE  |  WASD: DIRIGIR  |  F: ABRIR ANTES PARA PLANEAR MAS"
			"parachute":
				text += "\nPARACAIDAS ABIERTO  |  WASD: DIRIGIR  |  ALTITUD %02d m" % roundi(float(own.get("altitude", 0.0)) * NetworkOperator.DEPLOYMENT_METERS_PER_UNIT)
			"landed":
				text += "\nEN TIERRA  |  WASD: MOVERSE  |  COMBATE AL ATERRIZAR TODOS"
	elif phase == "playing":
		var own: Dictionary = snapshots.get(own_id, {})
		if not own.is_empty():
			var alive_count := 0
			for data: Dictionary in snapshots.values():
				if data.alive:
					alive_count += 1
			var held: Dictionary = own.get("inventory", {}).get(str(own.weapon), {})
			var rarity_label := str(RARITY_LABELS.get(str(held.get("rarity", "common")), "COMUN"))
			text += "SALUD %03d  /  BLINDAJE %03d  |  %s / %s %02d / %02d  |  ZONA %03d  |  VIVOS %d%s" % [
				int(own.health), int(own.get("armor", 0)), str(own.weapon).to_upper(), rarity_label,
				own.ammo, own.reserve, int(zone_radius), alive_count,
				"  RECARGANDO" if own.reloading else ""
			]
			text += "\n%s  |  WASD mover  |  RATÓN disparar  |  Q hombro  |  ESPACIO saltar  |  R recargar  |  E interactuar  |  I inventario  |  1-5" % IronDistrict.region_at(own.position)
			if own.alive:
				text += nearby_loot_text(own.position)
			if snapshot.blackout:
				text += "\nBLACKOUT / FABRICA: PUERTA BLOQUEADA" if snapshot.blackout_door else "\nBLACKOUT / FABRICA: PUERTA EN ESPERA"
				if own.position.distance_to(IronDistrict.GENERATOR) <= 45.0 and own.alive:
					text += "  |  E: RESTAURAR GENERADOR"
			if not own.alive:
				text += "\nELIMINADO / TAB: CAMBIAR OPERADOR"
				if spectator_target != 0:
					text += "  |  SIGUIENDO %s" % participant_name(spectator_target)
	else:
		text += ("VICTORIA" if own_id == winner_id else "DERROTA") if winner_id != 0 else "SIN GANADOR"
		var names: Array[String] = []
		for id in eliminated:
			names.append(participant_name(id))
		text += "\nGanador: %s  |  Eliminados: %s" % [participant_name(winner_id), ", ".join(names)]
		text += "\nB: bots %s  |  ENTER: nueva partida" % ("SI" if snapshot.fill_bots else "NO") if own_id == owner_id else "\nEsperando al anfitrion"
	status.text = text
	refresh_result_overlay()


func refresh_result_overlay() -> void:
	if result_overlay == null or not connected:
		return
	var own_id := multiplayer.get_unique_id()
	var own: Dictionary = snapshots.get(own_id, {})
	if own.is_empty():
		return
	if phase == "finished":
		if result_overlay_state != "finished":
			result_overlay_state = "finished"
			elimination_overlay_dismissed = false
			result_overlay.present(result_data, false, owner_id == own_id)
		return
	if phase == "playing" and not own.alive:
		if spectator_target == 0 or not snapshots.get(spectator_target, {}).get("alive", false):
			var killer_id := int(result_data.get("killed_by", 0))
			if killer_id != 0 and snapshots.get(killer_id, {}).get("alive", false):
				spectator_target = killer_id
			else:
				cycle_spectator_target()
		if not elimination_overlay_dismissed and result_overlay_state != "eliminated":
			result_overlay_state = "eliminated"
			result_overlay.present(result_data, true, false)
		elif elimination_overlay_dismissed:
			result_overlay.visible = false
		return
	result_overlay_state = ""
	elimination_overlay_dismissed = false
	result_overlay.visible = false


func _on_result_action(action: String) -> void:
	match action:
		"spectate":
			elimination_overlay_dismissed = true
			result_overlay.visible = false
			result_overlay_state = "eliminated"
		"rematch":
			if connected and phase == "finished" and owner_id == multiplayer.get_unique_id():
				request_start.rpc_id(1)
				result_overlay.visible = false
				result_overlay_state = ""
		"menu":
			_return_to_bastion()


func cycle_spectator_target() -> void:
	var living: Array[int] = []
	for id in snapshots:
		if snapshots[id].alive:
			living.append(id)
	living.sort()
	if living.is_empty():
		spectator_target = 0
		return
	var current_index := living.find(spectator_target)
	spectator_target = living[(current_index + 1) % living.size()]


func nearby_loot_text(position: Vector2, height: float = 0.0) -> String:
	var nearest_container := -1
	var nearest_container_distance := 56.0
	for container_id in container_visuals:
		var container: Dictionary = container_visuals[container_id]
		if bool(container.opened):
			continue
		var distance: float = position.distance_to(container.position)
		if distance <= nearest_container_distance and ROYALE_PHYSICS.can_reach(position, height, container.position, blackout_door_locked):
			nearest_container = int(container_id)
			nearest_container_distance = distance
	if nearest_container >= 0:
		var container_type := str(container_visuals[nearest_container].type)
		return "\nE: ABRIR  /  %s" % container_display_name(container_type)
	var nearest_id := -1
	var nearest_distance := 40.0
	for item_id in loot:
		var distance: float = position.distance_to(loot[item_id])
		if distance <= nearest_distance and ROYALE_PHYSICS.can_reach(position, height, loot[item_id], blackout_door_locked):
			nearest_id = item_id
			nearest_distance = distance
	if nearest_id == -1:
		return ""
	var rarity := str(loot_rarity.get(nearest_id, "common"))
	var item_name := loot_item_name(int(loot_visual_code.get(nearest_id, 10))).replace("_", " ").to_upper()
	var amount := int(loot_amount.get(nearest_id, 0))
	if loot_kind.get(nearest_id, "sidearm") == "ammo" and amount <= 0:
		amount = int(RARITY_AMMO[rarity])
	return "\nE: RECOGER  /  %s %s  x%d" % [
		str(RARITY_LABELS.get(rarity, "COMUN")), item_name, amount
	]


func container_display_name(container_type: String) -> String:
	var names := {
		"standard_chest": "COFRE ESTANDAR", "military_chest": "COFRE MILITAR",
		"legendary_chest": "COFRE LEGENDARIO", "experimental_chest": "COFRE EXPERIMENTAL",
		"blackout_chest": "BLACKOUT CACHE", "ammo_crate": "CAJA DE MUNICION",
		"medical_crate": "CAJA MEDICA", "equipment_crate": "CAJA DE EQUIPAMIENTO",
		"abandoned_pack": "MOCHILA ABANDONADA", "safe": "CAJA FUERTE",
		"airdrop": "SUMINISTRO AEREO"
	}
	return str(names.get(container_type, "CONTENEDOR"))


func participant_name(id: int) -> String:
	if id < 0:
		return "BOT %d" % -id
	if id == 0:
		return "NINGUNO"
	return str(id)


@rpc("authority", "call_remote", "unreliable")
func show_shot(origin: Vector2, end: Vector2, origin_y: float = 0.99, end_y: float = 0.99, source_id: int = 0, impact: String = "", normal: Vector3 = Vector3.ZERO, weapon: String = "rifle") -> void:
	tracer_revision += 1
	tracers.append({"from": origin, "to": end, "from_y": origin_y, "to_y": end_y, "time": 0.1})
	var actor: NetworkOperator = actors.get(source_id)
	if actor != null:
		actor.cooldown = float(NetworkOperator.WEAPONS[actor.weapon].interval)
	if modern_view != null:
		modern_view.play_shot_audio(origin, origin_y, weapon)
		modern_view.apply_shot_pose(source_id)
		modern_view.play_impact_effect(origin, origin_y, end, end_y, impact, normal, weapon)


func _process(delta: float) -> void:
	if (server_mode and not reference_mode) or status == null:
		return
	if not server_mode:
		_poll_connection()
		if not queued_web_snapshot.is_empty():
			var newest := queued_web_snapshot
			queued_web_snapshot = {}
			receive_snapshot(newest)
	for container_id in container_open_progress.keys():
		if bool(container_visuals.get(container_id, {}).get("opened", false)):
			container_open_progress[container_id] = minf(1.0, float(container_open_progress[container_id]) + delta * 2.4)
	if not connected or not profile_authenticated:
		status.text = connection_message
	if web_room_panel != null:
		var waiting_for_profile := not connected or not profile_authenticated
		if waiting_for_profile:
			web_room_panel.update_connection(connection_message, web_connection_failed)
		web_room_panel.visible = (waiting_for_profile or phase == "lobby") and not _blocks_combat_input()
		web_room_backdrop.visible = phase == "lobby"

	for id in actors:
		if reference_mode:
			actors[id].update_visual(delta)
			continue
		if snapshots.has(id):
			var actor: NetworkOperator = actors[id]
			actor.reload_remaining = maxf(0.0, actor.reload_remaining - delta)
			actor.cooldown = maxf(0.0, actor.cooldown - delta)
			if id == multiplayer.get_unique_id() and local_prediction_active and phase == "playing":
				var previous_position := actor.position
				local_prediction_velocity = local_prediction_velocity.move_toward(
					local_prediction_movement * PlayerOperator.WALK_SPEED,
					(ROYALE_PHYSICS.GROUND_DECELERATION if local_prediction_movement.is_zero_approx() else ROYALE_PHYSICS.GROUND_ACCELERATION)
					/ ROYALE_PHYSICS.SCALE * delta
				)
				actor.velocity = local_prediction_velocity
				actor.position += actor.velocity * delta
				actor.facing = local_prediction_aim
				actor.velocity = (actor.position - previous_position) / delta if delta > 0.0 else Vector2.ZERO
			else:
				var previous_position := actor.position
				actor.position = actor.position.lerp(snapshots[id].position, 1.0 - exp(-24.0 * delta))
				actor.velocity = (actor.position - previous_position) / delta if delta > 0.0 else Vector2.ZERO
			if modern_view == null:
				actor.update_visual(delta)
	var followed := 1 if reference_mode else (multiplayer.get_unique_id() if connected else 0)
	if match_audio != null:
		var audio_phase := phase if followed != 0 else "lobby"
		match_audio.update_match(delta, audio_phase, actors.get(followed))
	if snapshots.has(followed) and not snapshots[followed].alive:
		if spectator_target == 0 or not snapshots.get(spectator_target, {}).get("alive", false):
			cycle_spectator_target()
		followed = spectator_target
	if modern_view == null and actors.has(followed):
		camera.position = actors[followed].position
	if connected and phase == "playing" and snapshots.has(multiplayer.get_unique_id()):
		var own: Dictionary = snapshots[multiplayer.get_unique_id()]
		if own.get("alive", false):
			_update_container_beacons(delta, own.position)
	for index in range(tracers.size() - 1, -1, -1):
		tracers[index].time -= delta
		if tracers[index].time <= 0.0:
			tracers.remove_at(index)
			tracer_revision += 1
	if modern_view == null:
		queue_redraw()
	if royale_hud != null:
		var own: Dictionary = snapshots.get(followed, {}) if connected or pages_solo else {}
		var help_text := ""
		if phase == "playing" and own.get("alive", false) and float(own.get("ground_height", 0.0)) <= 0.85:
			var height := float(own.get("ground_height", 0.0))
			help_text = nearby_loot_text(own.position, height)
			if blackout_active and own.position.distance_to(IronDistrict.GENERATOR) <= 45.0 and ROYALE_PHYSICS.can_reach(own.position, height, IronDistrict.GENERATOR, blackout_door_locked):
				help_text = "E: RESTAURAR GENERADOR"
		var hud_player := own.duplicate()
		var local_actor: NetworkOperator = actors.get(followed)
		if local_actor != null and own.get("alive", false):
			hud_player["movement"] = local_actor.velocity
		royale_hud.covered = _blocks_combat_input() and not royale_hud.map_open
		royale_hud.set_match_state(latest_snapshot, hud_player, modern_view.orbit_yaw, help_text, delta)
		var showing_results := result_overlay != null and result_overlay.visible
		status.visible = not showing_results and (not royale_hud.visible or (
			not royale_hud.map_open and (phase == "deployment" or not own.get("alive", false) or pages_solo)
		))
	if web_room_panel != null and web_room_panel.visible and (not connected or not profile_authenticated):
		status.hide()
	if crosshair != null and DisplayServer.get_name() != "headless":
		var active := _combat_camera_active()
		crosshair.visible = active and phase == "playing" and bool(snapshots.get(followed, {}).get("alive", false))
		var hide_lobby_tools := connected and phase in ["playing", "deployment"]
		hide_lobby_tools = hide_lobby_tools or (result_overlay != null and result_overlay.visible)
		cosmetic_store_button.visible = not hide_lobby_tools
		profile_button.visible = not hide_lobby_tools
		graphics_selector.visible = not hide_lobby_tools
		graphics_label.visible = not hide_lobby_tools
		var mouse_mode := Input.MOUSE_MODE_CAPTURED if active else Input.MOUSE_MODE_VISIBLE
		if Input.mouse_mode != mouse_mode and (not OS.has_feature("web") or not active):
			Input.mouse_mode = mouse_mode
	if modern_view != null:
		var render_world := not OS.has_feature("web") or web_room_backdrop == null or not web_room_backdrop.visible
		var render_frame := true
		if OS.has_feature("web"):
			var now_msec := Time.get_ticks_msec()
			if now_msec >= next_web_quality_check_msec:
				next_web_quality_check_msec = now_msec + 2000
				var poor_pacing := bool(JavaScriptBridge.eval("window.deadzoneFramePacing?.isPoor() === true"))
				if poor_pacing != web_render_scale_reduced:
					web_render_scale_reduced = poor_pacing
					modern_view.set_graphics_quality(graphics_quality)
			var render_target := modern_view.get_viewport() as SubViewport
			var now := Time.get_ticks_msec()
			var update_mode := SubViewport.UPDATE_DISABLED
			var render_interval := 50 if web_render_scale_reduced else 33
			render_frame = render_world and now >= next_match_render_msec
			if render_frame:
				next_match_render_msec = now + render_interval
				update_mode = SubViewport.UPDATE_ONCE
			if render_target.render_target_update_mode != update_mode:
				render_target.render_target_update_mode = update_mode
		if render_world and render_frame:
			modern_view.sync_from_game(self, delta)


func _draw() -> void:
	if modern_view != null:
		return
	if not server_mode and phase == "deployment":
		draw_line(dropship_from, dropship_to, Color(0.83, 0.78, 0.62, 0.35), 2.0)
		draw_circle(dropship_from, 11.0, Color("c9975b"))
		draw_circle(dropship_to, 11.0, Color("c9975b"))
		var direction := (dropship_to - dropship_from).normalized()
		draw_set_transform(dropship_position, direction.angle(), Vector2.ONE)
		var hull := PackedVector2Array([
			Vector2(31, 0), Vector2(6, -8), Vector2(-20, -8),
			Vector2(-31, -4), Vector2(-25, 0), Vector2(-31, 4),
			Vector2(-20, 8), Vector2(6, 8)
		])
		draw_colored_polygon(hull, Color("a9aaa0"))
		draw_line(Vector2(-19, 0), Vector2(20, 0), Color("343d3a"), 3.0)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	if not server_mode and phase == "playing":
		draw_arc(Vector2.ZERO, zone_radius, 0.0, TAU, 96, Color("df7956"), 3.0)
		for container_id in container_visuals:
			draw_container_model(container_id, container_visuals[container_id])
		for item_id in loot:
			draw_loot_model(item_id, loot[item_id])
	for tracer in tracers:
		draw_line(tracer.from, tracer.to, Color("f6d79a"), 2.0)


func container_accent(container_type: String) -> Color:
	match container_type:
		"legendary_chest", "airdrop": return Color("d7a977")
		"experimental_chest", "blackout_chest": return Color("bd6b5c")
		"medical_crate": return Color("81a78b")
		"ammo_crate": return Color("b18b5f")
		"equipment_crate": return Color("8197a2")
		"safe": return Color("c5b88a")
		_: return Color("a6ab9c")


func draw_container_model(container_id: int, container: Dictionary) -> void:
	var position: Vector2 = container.position
	draw_set_transform(position, 0.0, Vector2(1.2, 1.2))
	position = Vector2.ZERO
	var container_type := str(container.type)
	var accent := container_accent(container_type)
	var width := 44.0
	var face_height := 15.0
	var lid_depth := 8.0
	match container_type:
		"abandoned_pack":
			width = 30.0
			face_height = 18.0
			lid_depth = 6.0
		"safe":
			width = 34.0
			face_height = 24.0
			lid_depth = 11.0
		"airdrop":
			width = 50.0
			face_height = 17.0
		"medical_crate":
			width = 38.0
		"equipment_crate":
			width = 48.0
	draw_rect(Rect2(position + Vector2(-width * 0.48, 7), Vector2(width * 0.96, 20)), Color(0.01, 0.015, 0.013, 0.38))
	var front := PackedVector2Array([
		position + Vector2(-width * 0.5, 0), position + Vector2(width * 0.5, 0),
		position + Vector2(width * 0.43, face_height), position + Vector2(-width * 0.43, face_height)
	])
	var side := PackedVector2Array([
		position + Vector2(width * 0.5, 0), position + Vector2(width * 0.63, -5),
		position + Vector2(width * 0.56, face_height - 5), position + Vector2(width * 0.43, face_height)
	])
	var lid_progress := float(container_open_progress.get(container_id, 0.0))
	var lid_raise := sin(lid_progress * PI * 0.5) * 16.0
	var lid := PackedVector2Array([
		position + Vector2(-width * 0.5, -lid_raise), position + Vector2(width * 0.5, -lid_raise),
		position + Vector2(width * 0.63, -lid_depth - lid_raise),
		position + Vector2(-width * 0.37, -lid_depth - lid_raise)
	])
	draw_colored_polygon(side, Color("1e2926"))
	draw_colored_polygon(front, Color("35433b"))
	draw_colored_polygon(lid, Color("4a5a50") if not container.opened else Color("313d37"))
	draw_polyline(PackedVector2Array([front[0], front[1], front[2], front[3], front[0]]), Color("18201d"), 1.3, true)
	draw_polyline(PackedVector2Array([lid[0], lid[1], lid[2], lid[3], lid[0]]), Color("18201d"), 1.2, true)
	draw_line(position + Vector2(-width * 0.34, -2), position + Vector2(width * 0.34, -2), accent, 2.0)
	draw_rect(Rect2(position + Vector2(-3, 1), Vector2(6, 8)), accent.darkened(0.35))
	draw_rect(Rect2(position + Vector2(-width * 0.4, face_height - 2), Vector2(width * 0.8, 2)), accent.darkened(0.2))
	match container_type:
		"military_chest":
			for x_sign in [-1.0, 1.0]:
				draw_rect(Rect2(position + Vector2(x_sign * width * 0.34 - 2, 1), Vector2(4, face_height - 3)), Color("727d70"))
		"ammo_crate":
			for index in 3:
				draw_rect(Rect2(position + Vector2(-9 + index * 8, 3), Vector2(3, 7)), Color("c29a62"))
		"medical_crate":
			draw_rect(Rect2(position + Vector2(-2, 2), Vector2(4, 10)), Color("e1e2d5"))
			draw_rect(Rect2(position + Vector2(-6, 5), Vector2(12, 4)), Color("bd6658"))
		"equipment_crate":
			draw_line(position + Vector2(-8, -8), position + Vector2(8, -8), Color("c7c9bd"), 2.0)
			draw_line(position + Vector2(-8, -8), position + Vector2(-8, -5), Color("c7c9bd"), 1.5)
			draw_line(position + Vector2(8, -8), position + Vector2(8, -5), Color("c7c9bd"), 1.5)
		"abandoned_pack":
			draw_line(position + Vector2(-width * 0.28, 4), position + Vector2(-width * 0.17, face_height - 1), Color("1b2521"), 3.0)
			draw_line(position + Vector2(width * 0.28, 4), position + Vector2(width * 0.17, face_height - 1), Color("1b2521"), 3.0)
		"safe":
			draw_rect(Rect2(position + Vector2(-10, 4), Vector2(20, 14)), Color("293430"))
			draw_line(position + Vector2(0, 7), position + Vector2(0, 15), accent, 2.0)
			draw_line(position + Vector2(-4, 11), position + Vector2(4, 11), accent, 2.0)
		"airdrop":
			draw_line(position + Vector2(-width * 0.35, -lid_depth), position + Vector2(-12, -38), accent.darkened(0.2), 1.0)
			draw_line(position + Vector2(width * 0.35, -lid_depth), position + Vector2(12, -38), accent.darkened(0.2), 1.0)
			draw_colored_polygon(PackedVector2Array([
				position + Vector2(-14, -38), position + Vector2(0, -47),
				position + Vector2(14, -38), position + Vector2(0, -33)
			]), Color(accent.r, accent.g, accent.b, 0.72))
		"experimental_chest", "blackout_chest":
			draw_line(position + Vector2(-6, 3), position + Vector2(0, 9), accent, 1.7)
			draw_line(position + Vector2(0, 9), position + Vector2(6, 3), accent, 1.7)
	if not container.opened and container_type in ["legendary_chest", "experimental_chest", "blackout_chest", "airdrop"]:
		draw_line(position + Vector2(-14, -17), position + Vector2(14, -17), Color(accent, 0.5 + 0.3 * sin(Time.get_ticks_msec() / 360.0)), 1.0)
	if container.opened and lid_progress < 1.0:
		var glow := Color(accent, (1.0 - lid_progress) * 0.42)
		for index in 5:
			var start := position + Vector2(-10 + index * 5, -3)
			var phase := Time.get_ticks_msec() / 170.0 + index * 1.7 + container_id
			var end := start + Vector2(sin(phase) * 4.0, -10.0 - lid_progress * 10.0)
			draw_line(start, end, glow, 1.4)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func draw_loot_model(item_id: int, position: Vector2) -> void:
	draw_set_transform(position, 0.0, Vector2(1.45, 1.45))
	position = Vector2.ZERO
	var rarity := str(loot_rarity.get(item_id, "common"))
	var accent := rarity_color(rarity)
	var code := int(loot_visual_code.get(item_id, 10))
	draw_colored_polygon(PackedVector2Array([
		position + Vector2(-9, 8), position + Vector2(7, 8),
		position + Vector2(10, 11), position + Vector2(-6, 11)
	]), Color(0.01, 0.015, 0.013, 0.35))
	match code:
		2, 3:
			draw_colored_polygon(PackedVector2Array([
				position + Vector2(-12, -3), position + Vector2(7, -3),
				position + Vector2(7, 1), position + Vector2(-12, 1)
			]), Color("333d38"))
			draw_colored_polygon(PackedVector2Array([
				position + Vector2(-3, 0), position + Vector2(2, 0),
				position + Vector2(1, 7), position + Vector2(-3, 7)
			]), Color("333d38"))
			draw_rect(Rect2(position + Vector2(5, -4), Vector2(9, 2)), accent)
			draw_line(position + Vector2(-10, -5), position + Vector2(4, -5), Color("d1d0c3"), 1.0)
		4, 5:
			draw_colored_polygon(PackedVector2Array([
				position + Vector2(-8, -6), position + Vector2(5, -6),
				position + Vector2(9, -2), position + Vector2(9, 7),
				position + Vector2(-8, 7)
			]), Color("3b4940"))
			draw_line(position + Vector2(-4, -3), position + Vector2(5, -3), accent, 1.5)
			draw_line(position + Vector2(-4, 1), position + Vector2(5, 1), Color("c6c7b9"), 1.0)
		6:
			draw_colored_polygon(PackedVector2Array([
				position + Vector2(0, -9), position + Vector2(8, -5),
				position + Vector2(7, 5), position + Vector2(0, 9),
				position + Vector2(-7, 5), position + Vector2(-8, -5)
			]), Color("53635b"))
			draw_line(position + Vector2(-4, -3), position + Vector2(4, 3), accent, 1.6)
			draw_line(position + Vector2(4, -3), position + Vector2(-4, 3), accent, 1.6)
		7:
			draw_colored_polygon(PackedVector2Array([
				position + Vector2(-8, -7), position + Vector2(7, -7),
				position + Vector2(8, 6), position + Vector2(-7, 6)
			]), Color("e0d9c6"))
			draw_rect(Rect2(position + Vector2(-2, -5), Vector2(4, 10)), Color("bd6658"))
			draw_rect(Rect2(position + Vector2(-5, -2), Vector2(10, 4)), Color("bd6658"))
		_:
			draw_colored_polygon(PackedVector2Array([
				position + Vector2(-8, -5), position + Vector2(6, -5),
				position + Vector2(9, 0), position + Vector2(6, 6),
				position + Vector2(-8, 6)
			]), Color("546056"))
			draw_rect(Rect2(position + Vector2(-6, -2), Vector2(12, 2)), accent)
			draw_line(position + Vector2(-8, -5), position + Vector2(6, -5), Color("d2d0c3"), 1.0)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _update_container_beacons(delta: float, position: Vector2) -> void:
	var nearby := false
	for container: Dictionary in container_visuals.values():
		if bool(container.opened):
			continue
		if str(container.type) not in ["legendary_chest", "experimental_chest", "blackout_chest", "airdrop"]:
			continue
		if position.distance_to(container.position) <= 230.0:
			nearby = true
			break
	if not nearby:
		proximity_beacon_timer = 0.0
		return
	proximity_beacon_timer -= delta
	if proximity_beacon_timer <= 0.0:
		proximity_beacon_timer = 3.0
		_play_loot_sound(position, "blackout_chest", false)


func _play_loot_sound(position: Vector2, container_type: String, opening: bool) -> void:
	var frequencies := {
		"standard_chest": 330.0, "military_chest": 250.0,
		"legendary_chest": 490.0, "experimental_chest": 620.0,
		"blackout_chest": 180.0, "ammo_crate": 270.0,
		"medical_crate": 370.0, "equipment_crate": 300.0,
		"abandoned_pack": 220.0, "safe": 410.0, "airdrop": 550.0
	}
	var rate := 22050
	var duration := 0.28 if opening else 0.12
	var frequency := float(frequencies.get(container_type, 280.0))
	if OS.has_feature("web"):
		var tones: Array[float] = [frequency]
		if opening:
			tones.append(frequency * 1.5)
		preload("res://scripts/browser_audio.gd").tone(
			"loot_" + container_type + ("_open" if opening else "_close"),
			tones, duration, -16.0, 0.025, 0.09
		)
		return
	var data := PackedByteArray()
	var frames := int(rate * duration)
	data.resize(frames * 2)
	for frame in frames:
		var t := float(frame) / rate
		var envelope := exp(-t * (7.0 if opening else 16.0))
		var sample := sin(TAU * frequency * t) * envelope * 0.34
		if opening:
			sample += sin(TAU * frequency * 1.5 * t) * envelope * 0.16
		data.encode_s16(frame * 2, int(sample * 32767.0))
	var stream := AudioStreamWAV.new()
	stream.format = AudioStreamWAV.FORMAT_16_BITS
	stream.mix_rate = rate
	stream.data = data
	var player := AudioStreamPlayer2D.new()
	player.stream = stream
	player.volume_db = -16.0
	player.max_distance = 520.0
	add_child(player)
	player.global_position = position
	player.finished.connect(player.queue_free)
	player.play()
