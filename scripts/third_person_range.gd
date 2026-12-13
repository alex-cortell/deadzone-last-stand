extends Node3D

const LOBBY := "res://scenes/main_menu.tscn"
const FONT := preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
const FACTORY := Rect2(-1060, -760, 700, 524)
const UNITS_PER_METER := 26.0
const GEOMETRY_LAYER := 1
const TARGET_LAYER := 2
const RIFLE: Dictionary = NetworkOperator.WEAPONS.rifle
const SPAWN := Vector3(4.0, 0.06, 8.0)
const WALK_SPEED := 4.7
const MOUSE_SENSITIVITY := 0.0025

var player: CharacterBody3D
var pivot: Node3D
var shoulder: Node3D
var arm: SpringArm3D
var camera: Camera3D
const FIELD_OPERATOR := preload("res://scripts/imported_field_operator.gd")
var operator_view: FIELD_OPERATOR
var visual_actor: NetworkOperator
var status: Label
var crosshair: Label
var target_health: Dictionary = {}
var yaw := 0.32
var pitch := -0.08
var overhead := false
var mouse_scale := 1.0
var shoulder_side := 1.0
var camera_distance := 3.45
var hit_flash := 0.0
var firing_audio: AudioStreamPlayer3D
var ammo := int(RIFLE.capacity)
var reserve := int(RIFLE.reserve)
var cooldown := 0.0
var reload_time := 0.0
var hits := 0


func _ready() -> void:
	var preferences := ConfigFile.new()
	if preferences.load("user://bastion_preview.cfg") == OK:
		mouse_scale = clampf(float(preferences.get_value("camera", "mouse_scale", 1.0)), 0.5, 2.0)
	_build_factory()
	_build_player()
	_build_hud()
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_update_view()


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _build_factory() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("7d9291")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("c2d0c7")
	environment.ambient_light_energy = 0.45
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.environment = environment
	add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-46, -26, 0)
	sun.light_energy = 1.05
	sun.shadow_enabled = true
	add_child(sun)

	var floor_material := StandardMaterial3D.new()
	floor_material.albedo_texture = IronDistrict.CONCRETE
	floor_material.albedo_color = Color("7e8980")
	floor_material.uv1_scale = Vector3(4, 4, 1)
	floor_material.roughness = 0.91
	var floor := BoxMesh.new()
	floor.size = Vector3(42, 0.4, 34)
	_add_solid(floor, Vector3.ZERO + Vector3(0, -0.20, 0), floor_material, GEOMETRY_LAYER)

	var brick := WorldMaterialLibrary.create_material("brick", Color("ada48e"))
	brick.uv1_triplanar = true
	brick.uv1_world_triplanar = true
	brick.uv1_scale = Vector3.ONE * 0.47
	for rect: Rect2 in IronDistrict.WALLS:
		var clipped := rect.intersection(FACTORY)
		if clipped.has_area():
			_add_factory_block(clipped, 3.2, brick)
	var steel := WorldMaterialLibrary.create_material("trim", Color("80948a"))
	for rect: Rect2 in IronDistrict.COVER:
		var clipped := rect.intersection(FACTORY)
		if clipped.has_area():
			_add_factory_block(clipped, 1.15, steel)
	var ramp := BoxMesh.new()
	ramp.size = Vector3(3.1, 0.26, 4.0)
	var incline := _add_solid(ramp, Vector3(6, 0.48, 5), steel, GEOMETRY_LAYER)
	incline.rotation.x = 0.21
	var platform := BoxMesh.new()
	platform.size = Vector3(3.1, 0.85, 3.0)
	_add_solid(platform, Vector3(6, 0.425, 1.7), steel, GEOMETRY_LAYER)
	for edge in [Vector3(-21, 0, 0), Vector3(21, 0, 0), Vector3(0, 0, 17), Vector3(0, 0, -17)]:
		var barrier := BoxMesh.new()
		barrier.size = Vector3(0.35, 0.55, 34) if absf(edge.x) > 0 else Vector3(42, 0.55, 0.35)
		_add_solid(barrier, edge + Vector3.UP * 0.275, steel, GEOMETRY_LAYER)
	var target_material := StandardMaterial3D.new()
	target_material.albedo_color = Color("ba653d")
	for location in [Vector3(1.0, 1.2, 1.2), Vector3(4.3, 1.2, -3.4), Vector3(7.5, 2.0, -2.0)]:
		var target := BoxMesh.new()
		target.size = Vector3(0.72, 0.8, 0.24)
		var body := _add_solid(target, location, target_material, TARGET_LAYER)
		target_health[body] = 100.0


func _add_factory_block(rect: Rect2, height: float, material: Material) -> void:
	var planar := (rect.get_center() - FACTORY.get_center()) / UNITS_PER_METER
	var mesh := BoxMesh.new()
	mesh.size = Vector3(rect.size.x / UNITS_PER_METER, height, rect.size.y / UNITS_PER_METER)
	_add_solid(mesh, Vector3(planar.x, height * 0.5, planar.y), material, GEOMETRY_LAYER)


func _add_solid(mesh: BoxMesh, location: Vector3, material: Material, layer: int) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = location
	body.collision_layer = layer
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = mesh.size
	collision.shape = shape
	body.add_child(collision)
	var visual := MeshInstance3D.new()
	visual.mesh = mesh
	visual.material_override = material
	body.add_child(visual)
	add_child(body)
	return body


func _build_player() -> void:
	player = CharacterBody3D.new()
	player.position = SPAWN
	player.collision_layer = 0
	player.collision_mask = GEOMETRY_LAYER | TARGET_LAYER
	player.floor_snap_length = 0.25
	var hitbox := CollisionShape3D.new()
	var capsule := CapsuleShape3D.new()
	capsule.radius = 0.36
	capsule.height = 1.9
	hitbox.shape = capsule
	hitbox.position.y = 0.95
	player.add_child(hitbox)
	add_child(player)
	operator_view = FIELD_OPERATOR.new()
	player.add_child(operator_view)
	visual_actor = NetworkOperator.new()
	add_child(visual_actor)
	visual_actor.hide()
	visual_actor.set_cosmetics(preload("res://scripts/cosmetic_catalog.gd").DEFAULT_EQUIPPED)
	var identity_scope := PlayerIdentity.scope_from_args(OS.get_cmdline_user_args())
	if not identity_scope.is_empty():
		var credentials := PlayerIdentity.load_credentials(identity_scope)
		if credentials.get("registered", false):
			var profile := PlayerIdentity.load_cosmetic_cache(identity_scope, str(credentials.player_id))
			if profile.get("available", false):
				visual_actor.set_cosmetics(profile.cosmetics_equipped)
	firing_audio = AudioStreamPlayer3D.new()
	firing_audio.stream = preload("res://assets/audio/gunfire_sfx.wav")
	firing_audio.volume_db = -13.0
	firing_audio.max_polyphony = 3
	if AudioServer.get_bus_index("SFX") >= 0:
		firing_audio.bus = "SFX"
	player.add_child(firing_audio)

	pivot = Node3D.new()
	player.add_child(pivot)
	pivot.position.y = 1.42
	shoulder = Node3D.new()
	pivot.add_child(shoulder)
	arm = SpringArm3D.new()
	var probe := SphereShape3D.new()
	probe.radius = 0.16
	arm.shape = probe
	arm.margin = 0.08
	arm.collision_mask = GEOMETRY_LAYER
	shoulder.add_child(arm)
	camera = Camera3D.new()
	camera.current = true
	camera.fov = 69
	arm.add_child(camera)


func _build_hud() -> void:
	var hud := CanvasLayer.new()
	add_child(hud)
	status = Label.new()
	status.add_theme_font_override("font", FONT)
	status.add_theme_font_size_override("font_size", 22)
	status.add_theme_constant_override("outline_size", 7)
	status.position = Vector2(32, 24)
	hud.add_child(status)
	crosshair = Label.new()
	crosshair.text = "+"
	crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	crosshair.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	crosshair.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	crosshair.add_theme_constant_override("outline_size", 6)
	crosshair.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.add_child(crosshair)


func _update_view() -> void:
	pivot.rotation = Vector3.ZERO if overhead else Vector3(pitch, yaw, 0)
	shoulder.position.x = 0.0 if overhead else 0.72 * shoulder_side
	arm.rotation.x = -1.24 if overhead else 0.0
	arm.spring_length = 13.0 if overhead else camera_distance
	crosshair.visible = not overhead
	_update_hud()


func _update_hud() -> void:
	var view := "CENITAL" if overhead else "TERCERA PERSONA"
	var objective := "%d/3 BLANCOS" % hits if hits < 3 else "TODOS LOS BLANCOS ABATIDOS"
	var ammunition := "RECARGANDO" if reload_time > 0 else "%02d / %02d" % [ammo, reserve]
	status.text = "IRON DISTRICT / CAMPO 3D  ·  %s\n%s  ·  %s\nWASD mover   ESPACIO saltar   RATÓN apuntar   CLIC disparar\nR recargar   V vista   Q hombro   RUEDA zoom   T reiniciar   ESC volver" % [
		view, objective, ammunition
	]


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not overhead:
		yaw -= event.relative.x * MOUSE_SENSITIVITY * mouse_scale
		pitch = clampf(pitch - event.relative.y * MOUSE_SENSITIVITY * mouse_scale, -0.90, 0.62)
		pivot.rotation = Vector3(pitch, yaw, 0)
	if event is InputEventMouseButton and event.pressed and not overhead:
		if event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var change := -0.3 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.3
			camera_distance = clampf(camera_distance + change, 2.6, 5.2)
			_update_view()
	if not event is InputEventKey or not event.pressed or event.echo:
		return
	match event.physical_keycode:
		KEY_ESCAPE:
			get_tree().change_scene_to_file(LOBBY)
		KEY_V:
			overhead = not overhead
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if overhead else Input.MOUSE_MODE_CAPTURED
			_update_view()
		KEY_Q:
			shoulder_side *= -1.0
			_update_view()
		KEY_R:
			if reload_time == 0 and reserve > 0 and ammo < int(RIFLE.capacity):
				reload_time = float(RIFLE.reload)
				_update_hud()
		KEY_T:
			get_tree().reload_current_scene()


func _physics_process(delta: float) -> void:
	hit_flash = maxf(hit_flash - delta, 0.0)
	crosshair.modulate = Color("efab73") if hit_flash > 0 else Color.WHITE
	var planar := Vector2(
		float(Input.is_physical_key_pressed(KEY_D)) - float(Input.is_physical_key_pressed(KEY_A)),
		float(Input.is_physical_key_pressed(KEY_S)) - float(Input.is_physical_key_pressed(KEY_W))
	).limit_length()
	var direction := Vector3(planar.x, 0, planar.y).rotated(Vector3.UP, 0.0 if overhead else yaw)
	player.velocity.x = direction.x * WALK_SPEED
	player.velocity.z = direction.z * WALK_SPEED
	if player.is_on_floor():
		player.velocity.y = 4.7 if Input.is_physical_key_pressed(KEY_SPACE) else 0.0
	else:
		player.velocity.y -= 12.0 * delta
	player.move_and_slide()
	if player.position.y < -8.0:
		player.position = SPAWN
		player.velocity = Vector3.ZERO
	var cursor := get_viewport().get_mouse_position() if overhead else get_viewport().get_visible_rect().get_center()
	var origin := camera.project_ray_origin(cursor)
	var ray := camera.project_ray_normal(cursor)
	var muzzle := player.global_position + Vector3.UP * 1.32
	var target_point := _trace_aim(origin, ray)
	var aim := target_point - muzzle
	if Vector2(aim.x, aim.z).length_squared() > 0.001:
		operator_view.rotation.y = atan2(aim.x, aim.z)
	cooldown = maxf(cooldown - delta, 0.0)
	if reload_time > 0.0:
		reload_time = maxf(reload_time - delta, 0.0)
		if reload_time == 0.0:
			var loaded := mini(int(RIFLE.capacity) - ammo, reserve)
			ammo += loaded
			reserve -= loaded
			_update_hud()
	elif Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT) and cooldown == 0.0 and ammo > 0:
		_fire(muzzle, aim.normalized())

	visual_actor.facing = Vector2(aim.x, aim.z).normalized()
	visual_actor.velocity = Vector2(player.velocity.x, player.velocity.z) * 40.0
	visual_actor.visual_air = 0 if player.is_on_floor() else (1 if player.velocity.y > 0 else -1)
	visual_actor.reload_remaining = reload_time
	visual_actor.aim_pitch = atan2(aim.y, Vector2(aim.x, aim.z).length())
	operator_view.update_pose(visual_actor, delta)


func _trace_aim(origin: Vector3, direction: Vector3) -> Vector3:
	var end := origin + direction * 70.0
	var query := PhysicsRayQueryParameters3D.create(origin, end, GEOMETRY_LAYER | TARGET_LAYER)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	return hit.get("position", end)


func _fire(origin: Vector3, direction: Vector3) -> void:
	ammo -= 1
	operator_view.visual_shot()
	firing_audio.play()
	cooldown = float(RIFLE.interval)
	var query := PhysicsRayQueryParameters3D.create(origin, origin + direction * 65.0, GEOMETRY_LAYER | TARGET_LAYER)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var target: Object = hit.get("collider")
	if target_health.has(target):
		hit_flash = 0.16
		target_health[target] = float(target_health[target]) - float(RIFLE.damage)
		if target_health[target] <= 0.0:
			target_health.erase(target)
			target.queue_free()
			hits += 1
	_update_hud()
