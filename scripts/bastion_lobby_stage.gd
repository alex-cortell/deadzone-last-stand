extends Node3D
class_name BastionLobbyStage

const FieldOperator := preload("res://scripts/imported_field_operator.gd")
var field_operator: FieldOperator
var field_animator: AnimationPlayer
var next_idle_change := 6.0
var arsenal_preview: Node3D
var field_preview_eligible := true

const CONCRETE_TEXTURE := preload("res://assets/iron_district/concrete_floor_diff_1k.jpg")
const METAL_TEXTURE := preload("res://assets/iron_district/metal_plate_diff_1k.jpg")
const FONT_REGULAR := preload("res://assets/fonts/BarlowCondensed-Regular.ttf")
const PARACHUTE_SCRIPT := preload("res://scripts/parachute_visual.gd")
const COSMETIC_CATALOG_SCRIPT := preload("res://scripts/cosmetic_catalog.gd")

var operator_only := false
var camera: Camera3D
var operator_root: Node3D
var operator_torso: Node3D
var operator_head: Node3D
var operator_left_arm: Node3D
var operator_right_arm: Node3D
var operator_weapon: Node3D
var operator_helmet: Node3D
var operator_mask: Node3D
var operator_backpack: Node3D
var operator_banner: Label3D
var parachute_preview: Node3D
var showing_parachute := false
var operator_style_parts: Dictionary = {}
var emergency_lights: Array[OmniLight3D] = []
var section_offsets: Dictionary = {
	"JUGAR": Vector3.ZERO,
	"TAQUILLA": Vector3(0.7, 0.15, 0.25),
	"TIENDA": Vector3(-0.45, 0.2, 0.35),
	"ARSENAL": Vector3(0.5, 0.0, 0.15),
	"OPERACIONES": Vector3(-0.35, 0.1, 0.25),
	"PERFIL": Vector3(0.25, 0.1, 0.2),
	"CLASIFICACIÓN": Vector3(-0.2, 0.15, 0.3),
	"AMIGOS": Vector3(0.35, 0.0, 0.3),
	"CONFIGURACIÓN": Vector3(-0.3, 0.15, 0.35)
}
var camera_home := Vector3(1.5, 2.30, 7.55)
var camera_target_home := Vector3(1.5, 1.35, 0.8)
var target_camera_position := Vector3.ZERO
var target_camera_look := Vector3.ZERO
var elapsed := 0.0
var loadout_style := "field"
var selected_weapon := "rifle"
var inspection_phase := 0.0
var active_section := "JUGAR"

var mat_concrete: StandardMaterial3D
var mat_dark_concrete: StandardMaterial3D
var mat_steel: StandardMaterial3D
var mat_steel_dark: StandardMaterial3D
var mat_steel_light: StandardMaterial3D
var mat_olive: StandardMaterial3D
var mat_cloth: StandardMaterial3D
var mat_rubber: StandardMaterial3D
var mat_armor: StandardMaterial3D
var mat_amber: StandardMaterial3D
var mat_red_emissive: StandardMaterial3D
var mat_cyan_emissive: StandardMaterial3D
var mat_screen: StandardMaterial3D
var mat_warning: StandardMaterial3D
var mat_skin: StandardMaterial3D
var operator_cloth_material: StandardMaterial3D
var operator_armor_material: StandardMaterial3D
var operator_olive_material: StandardMaterial3D
var operator_glove_material: StandardMaterial3D
var operator_boot_material: StandardMaterial3D
var operator_weapon_material: StandardMaterial3D
var camera_tween: Tween
var camera_look_current := Vector3.ZERO
var lightweight_preview := false
var render_on_demand := false
var preview_rotation := 0.0
var preview_zoom := 0.0
var next_render_at := 0.0
var equipped_cosmetics: Dictionary = COSMETIC_CATALOG_SCRIPT.DEFAULT_EQUIPPED.duplicate(true)


func _ready() -> void:
	_build_materials()
	if operator_only:
		_build_operator()
		operator_root.position = Vector3.ZERO
		return
	_build_world()
	_build_hangar()
	_build_dropship()
	_build_ambient_equipment()
	_add_hangar_prop(preload("res://assets/polyhaven/industrial_storage_cart/industrial_storage_cart_1k.gltf"), Vector3(-2.2, 0, 0.6), 0.46)
	_add_hangar_prop(preload("res://assets/polyhaven/ammo_box/ammo_box_1k.gltf"), Vector3(3.45, 0.13, 1.6), -0.38)
	_build_operator()
	_set_camera_for_section("JUGAR", false)


func _add_hangar_prop(scene: PackedScene, location: Vector3, yaw: float) -> void:
	var prop := scene.instantiate() as Node3D
	add_child(prop)
	prop.position = location
	prop.rotation.y = yaw


func _build_materials() -> void:
	mat_concrete = _material(Color("59625b"), 0.94, 0.0)
	mat_concrete.albedo_texture = CONCRETE_TEXTURE
	mat_concrete.uv1_scale = Vector3(7.0, 7.0, 1.0)
	mat_concrete.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	mat_dark_concrete = _material(Color("252c2a"), 0.94, 0.0)
	mat_steel = _material(Color("394441"), 0.74, 0.58)
	mat_steel.albedo_texture = METAL_TEXTURE
	mat_steel.uv1_scale = Vector3(1.7, 1.7, 1.0)
	mat_steel_dark = _material(Color("202927"), 0.8, 0.68)
	mat_steel_light = _material(Color("65736d"), 0.48, 0.72)
	mat_olive = _material(Color("68735d"), 0.89, 0.0)
	mat_cloth = _material(Color("333b35"), 0.98, 0.0)
	mat_rubber = _material(Color("171c1a"), 0.95, 0.0)
	mat_armor = _material(Color("46544b"), 0.67, 0.36)
	mat_amber = _material(Color("bf8653"), 0.7, 0.38)
	mat_red_emissive = _emissive_material(Color("c84537"), 3.4)
	mat_cyan_emissive = _emissive_material(Color("78baa9"), 1.6)
	mat_screen = _emissive_material(Color("74a899"), 0.8)
	mat_warning = _emissive_material(Color("e0a54b"), 2.0)
	mat_skin = _material(Color("9d8068"), 0.91, 0.0)


func _material(color: Color, roughness: float, metallic: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = color
	material.roughness = roughness
	material.metallic = metallic
	return material


func _emissive_material(color: Color, energy: float) -> StandardMaterial3D:
	var material := _material(color, 0.35, 0.12)
	material.emission_enabled = true
	material.emission = color
	material.emission_energy_multiplier = energy
	return material


func _build_world() -> void:
	var world := WorldEnvironment.new()
	var environment := Environment.new()
	environment.background_mode = Environment.BG_COLOR
	environment.background_color = Color("101715")
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = Color("718078")
	environment.ambient_light_energy = 0.62
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_BG
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.glow_enabled = true
	environment.glow_intensity = 0.24
	environment.glow_bloom = 0.12
	environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT
	if lightweight_preview:
		environment.glow_enabled = false
		environment.fog_enabled = false
	else:
		environment.fog_enabled = true
	environment.fog_light_color = Color("89928a")
	environment.fog_density = 0.0014
	environment.fog_sky_affect = 0.0
	world.environment = environment
	add_child(world)

	var key := DirectionalLight3D.new()
	key.name = "HangarKeyLight"
	key.rotation_degrees = Vector3(-47.0, -26.0, 0.0)
	key.light_color = Color("c6d0bf")
	key.light_energy = 1.45
	key.shadow_enabled = not lightweight_preview
	key.directional_shadow_max_distance = 36.0
	key.directional_shadow_fade_start = 0.76
	key.shadow_bias = 0.06
	key.shadow_normal_bias = 1.5
	add_child(key)
	var hero_spot := SpotLight3D.new()
	hero_spot.name = "OperatorKeyLight"
	hero_spot.position = Vector3(1.0, 6.0, 5.3)
	hero_spot.light_color = Color("e2d4b8")
	hero_spot.light_energy = 5.0
	hero_spot.spot_range = 15.0
	hero_spot.spot_angle = 52.0
	hero_spot.spot_attenuation = 1.25
	hero_spot.shadow_enabled = not lightweight_preview
	hero_spot.shadow_bias = 0.08
	add_child(hero_spot)
	hero_spot.look_at(Vector3(1.5, 1.1, 0.8), Vector3.UP)
	var ship_spot := SpotLight3D.new()
	ship_spot.name = "DropshipFillLight"
	ship_spot.position = Vector3(-5.0, 7.3, -6.3)
	ship_spot.light_color = Color("9bb9b4")
	ship_spot.light_energy = 4.0
	ship_spot.spot_range = 20.0
	ship_spot.spot_angle = 72.0
	ship_spot.spot_attenuation = 1.3
	add_child(ship_spot)
	ship_spot.look_at(Vector3(-1.5, 1.6, -14.1), Vector3.UP)

	camera = Camera3D.new()
	camera.name = "CinematicCamera"
	camera.fov = 34.0
	camera.near = 0.08
	camera.far = 90.0
	add_child(camera)


func _build_hangar() -> void:
	_box(self, "HangarFloor", Vector3(38.0, 0.32, 48.0), Vector3(0.0, -0.18, -4.0), mat_concrete)
	_box(self, "RearBulkhead", Vector3(38.0, 11.0, 0.55), Vector3(0.0, 5.35, -22.0), mat_steel_dark)
	_box(self, "RearShadowBay", Vector3(15.0, 7.0, 0.18), Vector3(0.0, 4.1, -21.67), mat_dark_concrete)
	_box(self, "LeftHangarWall", Vector3(0.45, 10.0, 46.0), Vector3(-18.1, 4.85, -4.0), mat_steel)
	_box(self, "RightHangarWall", Vector3(0.45, 10.0, 46.0), Vector3(18.1, 4.85, -4.0), mat_steel_dark)
	_box(self, "RoofDeck", Vector3(38.0, 0.38, 45.0), Vector3(0.0, 10.1, -4.0), mat_steel_dark)
	_box(self, "GantryFront", Vector3(37.0, 0.6, 0.65), Vector3(0.0, 8.7, 12.0), mat_steel)
	_box(self, "GantryRear", Vector3(37.0, 0.6, 0.65), Vector3(0.0, 8.7, -16.8), mat_steel)
	for x: float in [-16.4, -11.2, -5.6, 0.0, 5.6, 11.2, 16.4]:
		_box(self, "RoofPurlin", Vector3(0.16, 0.2, 40.0), Vector3(x, 9.86, -4.0), mat_steel_light)
	for z: float in [-17.0, -11.0, -5.0, 1.0, 7.0, 13.0]:
		_box(self, "RoofRib", Vector3(36.0, 0.17, 0.17), Vector3(0.0, 9.48, z), mat_steel)
		_add_cylinder_between(self, Vector3(-17.7, 9.4, z), Vector3(0.0, 10.05, z), 0.085, mat_steel_light)
		_add_cylinder_between(self, Vector3(0.0, 10.05, z), Vector3(17.7, 9.4, z), 0.085, mat_steel_light)
	for x: float in [-17.3, 17.3]:
		for z: float in [-17.0, -8.0, 1.0, 10.0]:
			_box(self, "WallRib", Vector3(0.26, 9.2, 0.42), Vector3(x, 4.65, z), mat_steel_light)
			_box(self, "ColumnFoot", Vector3(0.62, 0.62, 0.86), Vector3(x, 0.34, z), mat_steel_dark)
	for x: float in [-13.0, -8.0, 8.0, 13.0]:
		_box(self, "FloorMarking", Vector3(0.1, 0.012, 28.0), Vector3(x, 0.0, -3.0), mat_warning)
	_box(self, "ApronLine", Vector3(26.0, 0.015, 0.13), Vector3(0.0, 0.0, 5.6), mat_warning)
	for index in range(7):
		var z := -18.5 + float(index) * 4.1
		_box(self, "BulkheadPanel", Vector3(4.5, 5.5, 0.12), Vector3(-14.6, 4.0, z), mat_steel)
		_box(self, "BulkheadPanel", Vector3(4.5, 5.5, 0.12), Vector3(14.6, 4.0, z), mat_steel)

	_add_work_light(Vector3(-8.5, 9.1, 4.0), Color("e2d6ae"), 2.3, 8.0)
	_add_work_light(Vector3(8.5, 9.1, 4.0), Color("c1d5ca"), 2.1, 8.0)
	_add_work_light(Vector3(-5.0, 8.8, -9.0), Color("a9c5bb"), 2.6, 11.0)
	_add_work_light(Vector3(5.0, 8.8, -12.0), Color("d0c09b"), 2.4, 10.0)
	_add_emergency_light(Vector3(-17.1, 7.3, 7.0))
	_add_emergency_light(Vector3(17.1, 7.3, -9.5))
	_add_emergency_light(Vector3(-17.1, 7.3, -16.5))


func _add_work_light(position: Vector3, color: Color, energy: float, range_value: float) -> void:
	var fixture := _box(
		self, "IndustrialStripLight", Vector3(1.9, 0.12, 0.38),
		position, mat_cyan_emissive if color.g > color.r else mat_warning
	)
	fixture.rotation_degrees.x = 8.0
	var light := OmniLight3D.new()
	light.position = position + Vector3(0.0, -0.18, 0.0)
	light.light_color = color
	light.light_energy = energy
	light.omni_range = range_value
	light.omni_attenuation = 1.6
	add_child(light)


func _add_emergency_light(position: Vector3) -> void:
	_box(self, "EmergencyBeacon", Vector3(0.48, 0.24, 0.58), position, mat_red_emissive)
	var glow := OmniLight3D.new()
	glow.position = position + Vector3(0.0, -0.2, 0.0)
	glow.light_color = Color("c84537")
	glow.light_energy = 0.7
	glow.omni_range = 5.8
	glow.omni_attenuation = 2.0
	add_child(glow)
	emergency_lights.append(glow)


func _build_dropship() -> void:
	var ship := preload("res://scripts/dropship_visual.gd").new()
	ship.name = "DROPSHIP_09"
	ship.position = Vector3(-1.5, 1.15, -13.6)
	ship.rotation_degrees.y = 161.0
	add_child(ship)


func _build_ambient_equipment() -> void:
	_build_container(Vector3(-8.2, 0.0, -16.8), Vector3(4.5, 3.0, 5.2), "SUPPLY / 04", Color("566351"))
	_build_container(Vector3(9.0, 0.0, -16.5), Vector3(4.7, 3.0, 5.5), "FIELD / 12", Color("505e57"))
	_build_container(Vector3(-12.2, 0.0, -19.0), Vector3(5.7, 3.1, 3.5), "BASTION / 01", Color("4a5650"))
	_build_tool_bench(Vector3(-2.8, 0.0, 2.8))
	_build_machine(Vector3(7.4, 0.0, -9.0))
	_build_weapon_rack(Vector3(7.2, 0.0, -14.0))
	_build_console(Vector3(-6.0, 0.0, -7.5))
	_build_console(Vector3(6.0, 0.0, -7.5))
	_build_barrels(Vector3(-4.4, 0.0, 5.5))
	_build_crates(Vector3(-2.2, 0.0, -0.9))
	_build_cable_runs()
	_build_smoke(Vector3(-6.8, 0.0, -7.1))
	_build_smoke(Vector3(7.2, 0.0, -11.0))
	_build_floor_haze(Vector3(0.0, 0.12, -6.0))


func _build_container(position: Vector3, size: Vector3, label_text: String, color: Color) -> void:
	var parent := Node3D.new()
	parent.position = position
	add_child(parent)
	var base_material := _material(color, 0.78, 0.48)
	base_material.albedo_texture = METAL_TEXTURE
	base_material.uv1_scale = Vector3(2.0, 1.0, 1.0)
	_box(parent, "CargoContainer", size, Vector3(0.0, size.y * 0.5, 0.0), base_material)
	for side: float in [-1.0, 1.0]:
		var x: float = side * (size.x * 0.5 - 0.16)
		_box(parent, "CornerPost", Vector3(0.17, size.y + 0.14, size.z + 0.12), Vector3(x, size.y * 0.5, 0.0), mat_steel_light)
	for index in range(13):
		var z := -size.z * 0.47 + size.z * 0.94 * float(index) / 12.0
		_box(parent, "Corrugation", Vector3(size.x * 0.9, 0.065, 0.1), Vector3(0.0, size.y * 0.52, z), mat_steel_dark)
	_box(parent, "ContainerMark", Vector3(0.07, 0.66, 1.78), Vector3(size.x * 0.5 + 0.06, size.y * 0.56, 0.0), mat_warning)
	var stencil := Label3D.new()
	stencil.text = label_text
	stencil.font = FONT_REGULAR
	stencil.font_size = 38
	stencil.pixel_size = 0.003
	stencil.position = Vector3(size.x * 0.5 + 0.08, size.y * 0.68, 0.0)
	stencil.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	stencil.modulate = Color("d6d1b9")
	stencil.shaded = false
	parent.add_child(stencil)
	for x: float in [-size.x * 0.28, size.x * 0.28]:
		_box(parent, "ContainerLatch", Vector3(0.16, 0.42, 0.22), Vector3(x, size.y * 0.48, size.z * 0.5 + 0.1), mat_amber)


func _build_tool_bench(position: Vector3) -> void:
	var bench := Node3D.new()
	bench.position = position
	add_child(bench)
	_box(bench, "Worktop", Vector3(3.6, 0.18, 1.1), Vector3(0.0, 1.16, 0.0), mat_steel_light)
	for x: float in [-1.52, 1.52]:
		for z: float in [-0.39, 0.39]:
			_box(bench, "BenchLeg", Vector3(0.13, 1.08, 0.13), Vector3(x, 0.55, z), mat_steel_dark)
	_box(bench, "ToolCase", Vector3(1.18, 0.58, 0.82), Vector3(-0.78, 1.52, -0.02), mat_olive)
	_box(bench, "CaseHandle", Vector3(0.4, 0.06, 0.12), Vector3(-0.78, 1.85, 0.42), mat_steel_light)
	_box(bench, "InstrumentScreen", Vector3(0.86, 0.5, 0.07), Vector3(0.73, 1.53, -0.24), mat_screen)
	_box(bench, "InstrumentKeyboard", Vector3(0.9, 0.08, 0.48), Vector3(0.73, 1.27, 0.0), mat_steel_dark)
	for index in range(5):
		_box(bench, "Tool", Vector3(0.08, 0.035, 0.7), Vector3(-1.35 + index * 0.22, 1.29, 0.1), mat_warning if index == 2 else mat_steel_dark)


func _build_machine(position: Vector3) -> void:
	var machine := Node3D.new()
	machine.position = position
	add_child(machine)
	_box(machine, "GeneratorHousing", Vector3(2.55, 2.3, 3.2), Vector3(0.0, 1.15, 0.0), mat_steel_dark)
	for index in range(8):
		var x := -0.82 + float(index) * 0.235
		_box(machine, "CoolingFin", Vector3(0.09, 1.42, 2.68), Vector3(x, 1.25, 0.0), mat_steel_light)
	_box(machine, "GeneratorControl", Vector3(0.72, 0.75, 0.11), Vector3(1.34, 1.53, 0.2), mat_screen)
	_box(machine, "HazardStripe", Vector3(2.65, 0.12, 0.13), Vector3(0.0, 0.45, 1.65), mat_warning)
	_cylinder(machine, "CoolingFanHub", 0.42, 0.24, Vector3(-0.4, 1.2, 1.65), mat_steel_light)
	for index in range(4):
		var spoke := _box(machine, "CoolingFanBlade", Vector3(0.12, 0.66, 0.08), Vector3(-0.4, 1.2, 1.79), mat_steel_dark)
		spoke.rotation_degrees.z = float(index) * 45.0


func _build_weapon_rack(position: Vector3) -> void:
	var rack := Node3D.new()
	rack.position = position
	add_child(rack)
	_box(rack, "RackBack", Vector3(1.8, 2.5, 0.15), Vector3(0.0, 1.25, -0.18), mat_steel_dark)
	for y: float in [0.35, 1.2, 2.12]:
		_box(rack, "RackShelf", Vector3(2.05, 0.12, 0.55), Vector3(0.0, y, 0.0), mat_steel_light)
	for index in range(3):
		var replica := _make_lobby_weapon(rack, "RackWeapon", "rifle")
		replica.position = Vector3(-0.5 + float(index) * 0.48, 1.65, 0.24)
		replica.rotation_degrees.y = -7.0 + float(index) * 7.0
		replica.scale = Vector3.ONE * 0.52
	_box(rack, "RackStatus", Vector3(0.5, 0.2, 0.05), Vector3(0.0, 2.42, 0.16), mat_cyan_emissive)


func _build_console(position: Vector3) -> void:
	var console := Node3D.new()
	console.position = position
	console.rotation_degrees.y = 90.0 if position.x < 0.0 else -90.0
	add_child(console)
	_box(console, "ConsoleBase", Vector3(1.8, 1.28, 0.95), Vector3(0.0, 0.64, 0.0), mat_steel_dark)
	_box(console, "ConsoleLip", Vector3(1.88, 0.11, 1.0), Vector3(0.0, 1.3, 0.0), mat_steel_light)
	_box(console, "ConsoleDisplay", Vector3(1.38, 0.68, 0.075), Vector3(0.0, 1.73, -0.08), mat_screen)
	_box(console, "ConsoleSideLight", Vector3(0.1, 0.14, 0.08), Vector3(0.72, 1.22, 0.12), mat_warning)
	for index in range(4):
		_box(console, "ConsoleKey", Vector3(0.2, 0.055, 0.12), Vector3(-0.42 + index * 0.28, 1.42, 0.29), mat_steel_light)


func _build_barrels(position: Vector3) -> void:
	for index in range(3):
		var x := position.x + (index % 2) * 0.85
		var z := position.z - float(index / 2) * 1.05
		_cylinder(self, "FuelDrum", 0.45, 1.18, Vector3(x, 0.59, z), mat_steel)
		for y: float in [0.24, 0.82]:
			_cylinder(self, "DrumRim", 0.47, 0.07, Vector3(x, y, z), mat_steel_light)


func _build_crates(position: Vector3) -> void:
	for index in range(3):
		var offset := Vector3(float(index % 2) * 0.92, float(index / 2) * 0.82, float(index % 2) * -0.42)
		_box(self, "FieldCrate", Vector3(0.92, 0.78, 0.92), position + offset + Vector3(0.0, 0.39, 0.0), mat_olive)
		_box(self, "CrateBand", Vector3(0.96, 0.11, 0.98), position + offset + Vector3(0.0, 0.45, 0.0), mat_steel_light)
		_box(self, "CrateSeal", Vector3(0.12, 0.15, 0.12), position + offset + Vector3(0.42, 0.68, 0.42), mat_warning)


func _build_cable_runs() -> void:
	for y: float in [7.6, 8.05]:
		_add_cylinder_between(self, Vector3(-16.0, y, -20.0), Vector3(16.0, y, -20.0), 0.075, mat_steel_dark)
	for z: float in [-15.0, -10.0, -5.0, 0.0, 5.0, 10.0]:
		_add_cylinder_between(self, Vector3(-15.7, 7.6, z), Vector3(15.7, 7.6, z), 0.055, mat_steel_light)
	_box(self, "OverheadConduit", Vector3(0.28, 0.28, 42.0), Vector3(-8.9, 8.3, -4.0), mat_steel_dark)
	_box(self, "OverheadConduit", Vector3(0.28, 0.28, 42.0), Vector3(9.2, 8.3, -4.0), mat_steel_dark)


func _build_smoke(position: Vector3) -> void:
	if lightweight_preview:
		return
	var particles := GPUParticles3D.new()
	particles.name = "SteamLeak"
	particles.position = position + Vector3(0.0, 0.4, 0.0)
	particles.amount = 28
	particles.lifetime = 5.0
	particles.emitting = true
	particles.visibility_aabb = AABB(Vector3(-2.2, -0.5, -2.2), Vector3(4.4, 6.5, 4.4))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(0.28, 0.12, 0.28)
	process.direction = Vector3(0.0, 1.0, 0.0)
	process.spread = 27.0
	process.initial_velocity_min = 0.1
	process.initial_velocity_max = 0.6
	process.gravity = Vector3(0.0, 0.11, 0.0)
	process.scale_min = 0.82
	process.scale_max = 1.55
	process.color = Color(0.63, 0.68, 0.64, 0.62)
	particles.process_material = process
	var puff := QuadMesh.new()
	puff.size = Vector2(1.15, 1.15)
	puff.material = _haze_material(0.17)
	particles.draw_pass_1 = puff
	add_child(particles)


func _build_floor_haze(position: Vector3) -> void:
	if lightweight_preview:
		return
	var particles := GPUParticles3D.new()
	particles.name = "FloorDust"
	particles.position = position
	particles.amount = 18
	particles.lifetime = 8.0
	particles.emitting = true
	particles.visibility_aabb = AABB(Vector3(-10.0, -0.2, -5.0), Vector3(20.0, 2.5, 10.0))
	var process := ParticleProcessMaterial.new()
	process.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	process.emission_box_extents = Vector3(8.0, 0.12, 3.0)
	process.direction = Vector3(1.0, 0.1, 0.0)
	process.spread = 18.0
	process.initial_velocity_min = 0.02
	process.initial_velocity_max = 0.12
	process.gravity = Vector3.ZERO
	process.scale_min = 0.12
	process.scale_max = 0.35
	process.color = Color(0.73, 0.7, 0.62, 0.48)
	particles.process_material = process
	var mote := QuadMesh.new()
	mote.size = Vector2(0.7, 0.7)
	mote.material = _haze_material(0.075)
	particles.draw_pass_1 = mote
	add_child(particles)


func _haze_material(alpha: float) -> StandardMaterial3D:
	var image := Image.create(32, 32, false, Image.FORMAT_RGBA8)
	for y in range(32):
		for x in range(32):
			var radius := Vector2(float(x) - 15.5, float(y) - 15.5).length() / 15.5
			var opacity := (1.0 - smoothstep(0.12, 1.0, radius)) * alpha
			image.set_pixel(x, y, Color(0.66, 0.71, 0.68, opacity))
	var material := StandardMaterial3D.new()
	material.albedo_texture = ImageTexture.create_from_image(image)
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	material.depth_draw_mode = BaseMaterial3D.DEPTH_DRAW_DISABLED
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return material


func _build_operator() -> void:
	operator_cloth_material = mat_cloth.duplicate() as StandardMaterial3D
	operator_armor_material = mat_armor.duplicate() as StandardMaterial3D
	operator_olive_material = mat_olive.duplicate() as StandardMaterial3D
	operator_glove_material = mat_rubber.duplicate() as StandardMaterial3D
	operator_boot_material = mat_rubber.duplicate() as StandardMaterial3D
	operator_weapon_material = mat_steel_dark.duplicate() as StandardMaterial3D
	operator_root = Node3D.new()
	operator_root.name = "Operator_Echo"
	operator_root.position = Vector3(1.5, 0.0, 0.8)
	add_child(operator_root)

	_box(operator_root, "BootLeft", Vector3(0.25, 0.17, 0.43), Vector3(-0.2, 0.12, 0.08), operator_boot_material)
	_box(operator_root, "BootRight", Vector3(0.25, 0.17, 0.43), Vector3(0.2, 0.12, 0.08), operator_boot_material)
	_capsule(operator_root, "LeftTrouser", 0.155, 0.83, Vector3(-0.2, 0.55, 0.0), operator_cloth_material)
	_capsule(operator_root, "RightTrouser", 0.155, 0.83, Vector3(0.2, 0.55, 0.0), operator_cloth_material)
	_box(operator_root, "LeftKneeGuard", Vector3(0.22, 0.23, 0.11), Vector3(-0.2, 0.55, 0.17), operator_armor_material)
	_box(operator_root, "RightKneeGuard", Vector3(0.22, 0.23, 0.11), Vector3(0.2, 0.55, 0.17), operator_armor_material)
	_box(operator_root, "UtilityBelt", Vector3(0.65, 0.18, 0.39), Vector3(0.0, 0.99, 0.0), mat_rubber)
	_capsule(operator_root, "Pelvis", 0.29, 0.46, Vector3(0.0, 1.03, 0.0), operator_olive_material)

	operator_torso = Node3D.new()
	operator_torso.name = "BreathingTorso"
	operator_torso.position.y = 1.31
	operator_root.add_child(operator_torso)
	_capsule(operator_torso, "UniformTorso", 0.32, 0.86, Vector3(0.0, 0.0, 0.0), operator_olive_material)
	_box(operator_torso, "PlateCarrier", Vector3(0.57, 0.64, 0.2), Vector3(0.0, 0.0, 0.25), operator_armor_material)
	_box(operator_torso, "CeramicChestPlate", Vector3(0.41, 0.38, 0.08), Vector3(0.0, 0.09, 0.37), mat_steel_dark)
	_box(operator_torso, "ChestRigTopSeam", Vector3(0.52, 0.065, 0.05), Vector3(0.0, 0.25, 0.38), mat_amber)
	for x: float in [-0.21, 0.0, 0.21]:
		_box(operator_torso, "MagazinePouch", Vector3(0.15, 0.2, 0.14), Vector3(x, -0.2, 0.38), operator_cloth_material)
		_box(operator_torso, "PouchFlap", Vector3(0.13, 0.055, 0.05), Vector3(x, -0.13, 0.47), mat_steel_light)
	_box(operator_torso, "ShoulderPatch", Vector3(0.19, 0.15, 0.07), Vector3(-0.3, 0.26, 0.13), mat_amber)
	_box(operator_torso, "Radio", Vector3(0.16, 0.28, 0.14), Vector3(0.34, 0.15, -0.1), mat_steel_dark)
	_box(operator_torso, "RadioAntenna", Vector3(0.035, 0.32, 0.035), Vector3(0.35, 0.42, -0.12), mat_steel_light)

	operator_backpack = Node3D.new()
	operator_backpack.name = "FieldPack"
	operator_backpack.position = Vector3(0.0, 0.04, -0.35)
	operator_torso.add_child(operator_backpack)
	_box(operator_backpack, "PackMain", Vector3(0.54, 0.64, 0.3), Vector3(0.0, 0.04, 0.0), operator_cloth_material)
	_box(operator_backpack, "PackTop", Vector3(0.42, 0.22, 0.34), Vector3(0.0, 0.38, 0.0), mat_olive)
	_box(operator_backpack, "PackPocket", Vector3(0.37, 0.26, 0.08), Vector3(0.0, -0.08, -0.18), mat_armor)
	_box(operator_backpack, "PackStrapLeft", Vector3(0.08, 0.68, 0.11), Vector3(-0.22, 0.04, 0.14), mat_amber)
	_box(operator_backpack, "PackStrapRight", Vector3(0.08, 0.68, 0.11), Vector3(0.22, 0.04, 0.14), mat_amber)
	for x: float in [-0.18, 0.18]:
			_box(operator_backpack, "PackSidePouch", Vector3(0.15, 0.3, 0.25), Vector3(x, -0.06, -0.03), operator_olive_material)

	operator_head = Node3D.new()
	operator_head.name = "HelmetAndMask"
	operator_head.position = Vector3(0.0, 0.58, 0.04)
	operator_torso.add_child(operator_head)
	_capsule(operator_head, "Head", 0.2, 0.45, Vector3(0.0, 0.0, 0.0), mat_skin)
	operator_helmet = Node3D.new()
	operator_helmet.name = "CombatHelmet"
	operator_helmet.position.y = 0.13
	operator_head.add_child(operator_helmet)
	var helmet := _sphere(operator_helmet, "HelmetShell", 0.245, Vector3(0.0, 0.065, -0.005), mat_olive)
	helmet.scale = Vector3(1.0, 0.72, 1.0)
	_box(operator_helmet, "HelmetRim", Vector3(0.45, 0.07, 0.4), Vector3(0.0, -0.045, 0.02), mat_steel_dark)
	_box(operator_helmet, "HelmetNVGMount", Vector3(0.11, 0.09, 0.09), Vector3(0.0, 0.0, 0.26), mat_steel_light)
	_box(operator_helmet, "HelmetSideRailLeft", Vector3(0.07, 0.12, 0.2), Vector3(-0.22, -0.02, 0.0), mat_steel_dark)
	_box(operator_helmet, "HelmetSideRailRight", Vector3(0.07, 0.12, 0.2), Vector3(0.22, -0.02, 0.0), mat_steel_dark)
	operator_mask = Node3D.new()
	operator_mask.name = "Respirator"
	operator_mask.position = Vector3(0.0, -0.11, 0.19)
	operator_head.add_child(operator_mask)
	_box(operator_mask, "LowerFaceMask", Vector3(0.31, 0.19, 0.12), Vector3(0.0, 0.0, 0.0), mat_rubber)
	_cylinder(operator_mask, "FilterLeft", 0.072, 0.065, Vector3(-0.12, -0.025, 0.075), mat_steel_light, Vector3(90.0, 0.0, 0.0))
	_cylinder(operator_mask, "FilterRight", 0.072, 0.065, Vector3(0.12, -0.025, 0.075), mat_steel_light, Vector3(90.0, 0.0, 0.0))
	_box(operator_head, "EyeShield", Vector3(0.38, 0.09, 0.06), Vector3(0.0, 0.035, 0.19), mat_steel_dark)
	_box(operator_head, "VisorLens", Vector3(0.31, 0.045, 0.025), Vector3(0.0, 0.039, 0.226), mat_cyan_emissive)
	_box(operator_head, "HeadsetMic", Vector3(0.035, 0.28, 0.04), Vector3(-0.2, -0.12, 0.12), mat_steel_light)

	operator_left_arm = Node3D.new()
	operator_left_arm.name = "LeftArmPose"
	operator_left_arm.position = Vector3(-0.36, 0.24, 0.0)
	operator_torso.add_child(operator_left_arm)
	_capsule(operator_left_arm, "UpperSleeve", 0.14, 0.56, Vector3(0.0, -0.22, 0.08), operator_olive_material, Vector3(0.0, 0.0, -31.0))
	_capsule(operator_left_arm, "Forearm", 0.125, 0.43, Vector3(0.12, -0.42, 0.23), operator_olive_material, Vector3(0.0, 0.0, -18.0))
	_capsule(operator_left_arm, "Glove", 0.105, 0.24, Vector3(0.16, -0.6, 0.31), mat_rubber, Vector3(0.0, 0.0, -18.0))
	_box(operator_left_arm, "ElbowPad", Vector3(0.19, 0.2, 0.12), Vector3(0.02, -0.28, 0.2), operator_armor_material)

	operator_right_arm = Node3D.new()
	operator_right_arm.name = "RightArmPose"
	operator_right_arm.position = Vector3(0.36, 0.24, 0.0)
	operator_torso.add_child(operator_right_arm)
	_capsule(operator_right_arm, "UpperSleeve", 0.14, 0.56, Vector3(0.0, -0.22, 0.08), operator_olive_material, Vector3(0.0, 0.0, 31.0))
	_capsule(operator_right_arm, "Forearm", 0.125, 0.43, Vector3(-0.1, -0.4, 0.23), operator_olive_material, Vector3(0.0, 0.0, 18.0))
	_capsule(operator_right_arm, "Glove", 0.105, 0.24, Vector3(-0.13, -0.58, 0.31), mat_rubber, Vector3(0.0, 0.0, 18.0))
	_box(operator_right_arm, "ElbowPad", Vector3(0.19, 0.2, 0.12), Vector3(-0.02, -0.28, 0.2), operator_armor_material)
	operator_weapon = _make_lobby_weapon(operator_torso, "SelectedWeapon", selected_weapon)
	operator_weapon.position = Vector3(0.24, -0.03, 0.49)
	operator_weapon.rotation.y = PI * 0.5
	operator_banner = Label3D.new()
	operator_banner.name = "OperatorPatch"
	operator_banner.text = "BASTION"
	operator_banner.font = FONT_REGULAR
	operator_banner.font_size = 24
	operator_banner.pixel_size = 0.003
	operator_banner.position = Vector3(-0.3, 0.2, 0.19)
	operator_banner.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	operator_banner.modulate = Color("d7a977")
	operator_banner.shaded = false
	operator_torso.add_child(operator_banner)
	_build_operator_style_parts()

	if not operator_only:
		field_operator = FieldOperator.new()
		field_operator.name = "FieldOperator"
		field_operator.scale = Vector3.ONE * 1.18
		operator_root.add_child(field_operator)
		field_animator = field_operator.animation
		field_animator.get_animation("Idle").loop_mode = Animation.LOOP_LINEAR
		field_animator.animation_finished.connect(_on_field_clip_finished)
		field_animator.play("Idle_Gun")
	_set_equipment("field", "rifle", true, true, true)


func _build_operator_style_parts() -> void:
	var ghost := Node3D.new()
	ghost.name = "GhostSignalRelayRig"
	operator_backpack.add_child(ghost)
	_box(ghost, "RelayHousing", Vector3(0.35, 0.32, 0.16), Vector3(0.0, 0.15, -0.19), mat_steel_dark)
	_box(ghost, "RelayIndicator", Vector3(0.1, 0.07, 0.04), Vector3(0.0, 0.2, -0.285), mat_cyan_emissive)
	_add_cylinder_between(ghost, Vector3(0.19, 0.12, -0.18), Vector3(0.3, 0.65, -0.18), 0.022, mat_steel_light)
	_box(ghost, "SignalShroud", Vector3(0.72, 0.25, 0.07), Vector3(0.0, -0.27, -0.12), operator_cloth_material)
	ghost.visible = false
	operator_style_parts["ghost_signal"] = ghost

	var recon := Node3D.new()
	recon.name = "IronReconLoadBearingRig"
	operator_torso.add_child(recon)
	for x: float in [-0.38, 0.38]:
		_box(recon, "SideUtilityPanel", Vector3(0.13, 0.42, 0.2), Vector3(x, -0.08, 0.05), operator_olive_material)
		_box(recon, "PanelLatch", Vector3(0.14, 0.05, 0.06), Vector3(x, 0.08, 0.17), mat_steel_light)
	_add_cylinder_between(recon, Vector3(-0.29, 0.23, -0.1), Vector3(0.31, 0.23, -0.1), 0.035, mat_amber)
	recon.visible = false
	operator_style_parts["iron_recon"] = recon

	var hazard := Node3D.new()
	hazard.name = "HazardControlContainmentShell"
	operator_torso.add_child(hazard)
	_box(hazard, "ContainmentCollar", Vector3(0.69, 0.16, 0.25), Vector3(0.0, 0.39, 0.0), mat_amber)
	_box(hazard, "ChestWarningBand", Vector3(0.61, 0.08, 0.055), Vector3(0.0, -0.24, 0.38), mat_warning)
	for x: float in [-0.34, 0.34]:
		_box(hazard, "ShoulderSeal", Vector3(0.13, 0.24, 0.2), Vector3(x, 0.23, 0.07), mat_warning)
	hazard.visible = false
	operator_style_parts["hazard_control"] = hazard


func _make_lobby_weapon(parent: Node3D, node_name: String, weapon_name: String) -> Node3D:
	var weapon := Node3D.new()
	weapon.name = node_name
	parent.add_child(weapon)
	var model := FieldOperator.weapon_model(weapon_name)
	model.scale = Vector3.ONE * 0.80
	weapon.add_child(model)
	return weapon


func _set_equipment(style: String, weapon_name: String, helmet: bool, mask: bool, backpack: bool) -> void:
	loadout_style = style
	selected_weapon = weapon_name if weapon_name in ["rifle", "pistol"] else "rifle"
	if operator_helmet != null:
		operator_helmet.visible = helmet
	if operator_mask != null:
		operator_mask.visible = mask
	if operator_backpack != null:
		operator_backpack.visible = backpack
	if operator_weapon != null:
		operator_weapon.queue_free()
		operator_weapon = _make_lobby_weapon(operator_torso, "SelectedWeapon", selected_weapon)
		operator_weapon.position = Vector3(0.24, -0.03, 0.49)
		operator_weapon.rotation.y = PI * 0.5
	_apply_weapon_cosmetic()
	var cloth_color := Color("333b35")
	var plate_color := Color("46544b")
	match style:
		"recon_preview", "iron_recon":
			style = "iron_recon"
			cloth_color = Color("4c5350")
			plate_color = Color("34443f")
		"hazard_preview", "hazard_control":
			style = "hazard_control"
			cloth_color = Color("555042")
			plate_color = Color("725a3f")
		"ghost_signal":
			cloth_color = Color("25332f")
			plate_color = Color("354640")
	operator_olive_material.albedo_color = Color("68735d") if style == "field" else cloth_color
	operator_armor_material.albedo_color = plate_color
	operator_cloth_material.albedo_color = cloth_color
	operator_glove_material.albedo_color = Color("171c1a") if style == "field" else plate_color.darkened(0.35)
	operator_boot_material.albedo_color = Color("171c1a") if style != "hazard_control" else Color("b88650")
	for variant_name in operator_style_parts:
		operator_style_parts[variant_name].visible = variant_name == style
	loadout_style = style

	field_preview_eligible = true
	if field_operator != null:
		var preview_loadout := {"outfit": style + "_outfit"}
		for slot: String in ["helmet", "mask", "backpack"]:
			if {"helmet": helmet, "mask": mask, "backpack": backpack}[slot]:
				preview_loadout[slot] = "standard_" + slot
		field_operator.apply_loadout(preview_loadout)
		field_operator.show_preview(selected_weapon)
	_show_field_operator(field_preview_eligible and active_section != "ARSENAL")


func _show_field_operator(enabled: bool) -> void:
	if field_operator == null:
		return
	var show_arsenal := active_section == "ARSENAL"
	if show_arsenal and arsenal_preview != null and arsenal_preview.get_meta("weapon_id", "") != selected_weapon:
		operator_root.remove_child(arsenal_preview)
		arsenal_preview.queue_free()
		arsenal_preview = null
	for part: Node3D in operator_root.get_children():
		if part == arsenal_preview:
			part.visible = show_arsenal
		elif part != parachute_preview:
			part.visible = not show_arsenal and ((part == field_operator) == enabled)
	if show_arsenal and arsenal_preview == null:
		_create_arsenal_preview()


func _create_arsenal_preview() -> void:
	arsenal_preview = _make_lobby_weapon(operator_root, "ArsenalPreview", selected_weapon)
	arsenal_preview.set_meta("weapon_id", selected_weapon)
	arsenal_preview.position = Vector3(-0.52, 1.37, 0.28)
	arsenal_preview.rotation_degrees = Vector3(0.0, 67.0, -5.0)
	arsenal_preview.scale = Vector3.ONE * (1.63 if selected_weapon == "rifle" else 2.25)


func set_loadout(style: String, weapon_name: String, helmet: bool, mask: bool, backpack: bool) -> void:
	_set_equipment(style, weapon_name, helmet, mask, backpack)
	_request_render()


func apply_cosmetic_loadout(equipped: Dictionary, preview_item: Dictionary = {}) -> void:
	equipped_cosmetics = COSMETIC_CATALOG_SCRIPT.DEFAULT_EQUIPPED.duplicate(true)
	equipped_cosmetics.merge(equipped, true)
	var displayed := equipped_cosmetics.duplicate(true)
	var preview_slot := str(preview_item.get("slot", ""))
	if not preview_slot.is_empty():
		displayed[preview_slot] = str(preview_item.id)
	var outfit: Dictionary = COSMETIC_CATALOG_SCRIPT.find_item(str(displayed.get("outfit", "standard_outfit")))
	var style := str(outfit.get("visual", "field"))
	var selected := preview_item
	if selected.is_empty():
		selected = COSMETIC_CATALOG_SCRIPT.find_item(str(equipped_cosmetics.get("outfit", "")))
	if str(selected.get("slot", "")) == "outfit":
		style = str(selected.get("visual", style))
	_set_equipment(
		style, selected_weapon,
		not str(displayed.get("helmet", "")).is_empty(),
		not str(displayed.get("mask", "")).is_empty(),
		not str(displayed.get("backpack", "")).is_empty()
	)
	var helmet_item := COSMETIC_CATALOG_SCRIPT.find_item(str(displayed.get("helmet", "")))
	var glove_item := COSMETIC_CATALOG_SCRIPT.find_item(str(displayed.get("gloves", "")))
	var boot_item := COSMETIC_CATALOG_SCRIPT.find_item(str(displayed.get("boots", "")))
	var weapon_item := COSMETIC_CATALOG_SCRIPT.find_item(str(displayed.get("weapon_skin", "")))
	var backpack_item := COSMETIC_CATALOG_SCRIPT.find_item(str(displayed.get("backpack", "")))
	if field_operator != null:
		field_operator.apply_loadout(displayed)
	field_preview_eligible = true
	_show_field_operator(field_preview_eligible and active_section != "ARSENAL")
	if preview_slot == "gesture" and field_operator != null and field_operator.visible:
		field_animator.play("Wave", 0.21)
	operator_glove_material.albedo_color = _cosmetic_color(glove_item, Color("171c1a"))
	operator_boot_material.albedo_color = _cosmetic_color(boot_item, Color("171c1a"))
	operator_weapon_material.albedo_color = _cosmetic_color(weapon_item, Color("202927"))
	operator_backpack.scale = Vector3.ONE * (1.12 if backpack_item.get("id") == "relay_backpack" else 1.0)
	operator_helmet.scale = Vector3.ONE * (0.94 if helmet_item.get("id") == "ghost_signal_helmet" else 1.0)
	operator_banner.text = _cosmetic_patch_text(selected)
	inspection_phase = 1.0 if preview_slot in ["gesture", "celebration"] else 0.0
	if preview_slot == "parachute":
		if parachute_preview == null:
			parachute_preview = PARACHUTE_SCRIPT.new()
			operator_root.add_child(parachute_preview)
		parachute_preview.set_cosmetic(str(preview_item.id))
	if parachute_preview != null:
		parachute_preview.visible = preview_slot == "parachute"
	var next_parachute_state := preview_slot == "parachute"
	if showing_parachute != next_parachute_state:
		showing_parachute = next_parachute_state
		_set_camera_for_section(active_section, false)
	_apply_weapon_cosmetic()
	_request_render()


func preview_cosmetic(item: Dictionary) -> void:
	apply_cosmetic_loadout(equipped_cosmetics, item)


func _cosmetic_color(item: Dictionary, fallback: Color) -> Color:
	if item.is_empty() or str(item.get("visual", "field")) == "field":
		return fallback
	if str(item.visual) == "iron_recon":
		return Color("64746b")
	return Color("354640")


func _cosmetic_patch_text(item: Dictionary) -> String:
	var slot := str(item.get("slot", ""))
	match slot:
		"banner":
			return "NORTH"
		"emblem":
			return "ECHO"
		"title":
			return "RELAY"
		_:
			return "BASTION"


func _apply_weapon_cosmetic() -> void:
	if operator_weapon == null:
		return
	for mesh: MeshInstance3D in operator_weapon.find_children("*", "MeshInstance3D", true, false):
		var source := mesh.mesh.surface_get_material(0) as StandardMaterial3D
		if source == null:
			continue
		var material := source.duplicate() as StandardMaterial3D
		material.albedo_color = operator_weapon_material.albedo_color.lerp(Color.WHITE, 0.65)
		mesh.set_surface_override_material(0, material)


func rotate_operator(rotation: float) -> void:
	preview_rotation = rotation
	if not is_processing() and operator_root != null:
		operator_root.rotation.y = rotation
	_request_render()


func adjust_preview_zoom(amount: float) -> void:
	preview_zoom = amount
	_set_camera_for_section(active_section, false)
	_request_render()


func set_section(section: String) -> void:
	if not section_offsets.has(section):
		return
	if active_section != section:
		preview_zoom = 0.0
		rotate_operator(0.0)
	active_section = section
	_show_field_operator(field_preview_eligible and section != "ARSENAL")
	_set_camera_for_section(section, is_processing())
	if section == "ARSENAL":
		inspection_phase = 1.0
	else:
		inspection_phase = 0.0
	_request_render()


func _set_camera_for_section(section: String, animate: bool) -> void:
	var offset: Vector3 = section_offsets.get(section, Vector3.ZERO)
	target_camera_position = camera_home + offset + Vector3(0, 0, preview_zoom)
	target_camera_look = camera_target_home + Vector3(offset.x * 0.35, offset.y * 0.3, -offset.z * 0.4)
	if showing_parachute:
		target_camera_position += Vector3(0, 0.32, 2.4)
		target_camera_look.y += 0.48
	if camera == null:
		return
	if camera_tween != null:
		camera_tween.kill()
	if not animate:
		camera.position = target_camera_position
		camera.look_at(target_camera_look, Vector3.UP)
		camera_look_current = target_camera_look
		return
	var start_look := camera_look_current
	camera_tween = create_tween().set_parallel(true)
	camera_tween.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	camera_tween.tween_property(camera, "position", target_camera_position, 1.15)
	camera_tween.tween_method(
		Callable(self, "_set_camera_look").bind(start_look, target_camera_look), 0.0, 1.0, 1.15
	)


func _set_camera_look(progress: float, from: Vector3, to: Vector3) -> void:
	camera_look_current = from.lerp(to, progress)
	camera.look_at(camera_look_current, Vector3.UP)


func _on_field_clip_finished(clip: StringName) -> void:
	if clip == &"Wave":
		field_animator.play("Idle_Gun", 0.23)
		next_idle_change = elapsed + 6.0


func set_cinematic_motion(enabled: bool) -> void:
	set_process(enabled and not lightweight_preview)
	if field_animator != null:
		field_animator.speed_scale = 1.0 if enabled and not lightweight_preview else 0.0
	_request_render()


func _request_render() -> void:
	if not lightweight_preview and not render_on_demand:
		return
	var viewport := get_viewport()
	if viewport is SubViewport:
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _process(delta: float) -> void:
	elapsed += delta
	if camera != null:
		var sway := sin(elapsed * 0.23) * 0.045
		camera.look_at(camera_look_current + Vector3(sway * 0.12, sin(elapsed * 0.2) * 0.018, 0.0), Vector3.UP)
	if operator_root != null:
		var imported_visible := field_operator != null and field_operator.visible
		if imported_visible:
			field_operator.update_preview_equipment(delta)
		elif operator_backpack != null and operator_backpack.visible:
			operator_backpack.rotation.x = sin(elapsed * 1.55) * 0.008
		operator_root.position.y = 0.0 if imported_visible else sin(elapsed * 1.55) * 0.012
		if imported_visible and elapsed >= next_idle_change and field_animator.assigned_animation != "Wave":
			var next_idle := "Idle" if field_animator.assigned_animation == "Idle_Gun" else "Idle_Gun"
			field_animator.play(next_idle, 0.45)
			next_idle_change = elapsed + 6.0
		operator_root.rotation.y = sin(elapsed * 0.34) * 0.035 + preview_rotation
		operator_torso.scale.y = 1.0 + sin(elapsed * 1.55) * 0.009
		operator_head.rotation.x = sin(elapsed * 0.52) * 0.018
		var inspection := 0.0
		if inspection_phase > 0.0:
			inspection = maxf(0.0, sin(elapsed * 0.7)) * 0.28
		operator_left_arm.rotation.z = -inspection * 0.5
		operator_right_arm.rotation.z = inspection * 0.55
		if operator_weapon != null:
			operator_weapon.rotation.z = -inspection * 0.18 + sin(elapsed * 0.8) * 0.018
	for index in emergency_lights.size():
		emergency_lights[index].light_energy = 0.32 + (0.25 + 0.55 * (0.5 + 0.5 * sin(elapsed * 2.8 + index * 2.1)))
	if render_on_demand and elapsed >= next_render_at:
		next_render_at = elapsed + 1.0 / 30.0
		_request_render()


func _box(
	parent: Node3D, node_name: String, size: Vector3, position: Vector3,
	material: Material, rotation_degrees: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.position = position
	instance.rotation_degrees = rotation_degrees
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(instance)
	return instance


func _sphere(parent: Node3D, node_name: String, radius: float, position: Vector3, material: Material) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := SphereMesh.new()
	mesh.radius = radius
	mesh.height = radius * 2.0
	mesh.radial_segments = 24
	mesh.rings = 12
	instance.mesh = mesh
	instance.position = position
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(instance)
	return instance


func _capsule(
	parent: Node3D, node_name: String, radius: float, height: float, position: Vector3,
	material: Material, rotation_degrees: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := CapsuleMesh.new()
	mesh.radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	mesh.rings = 8
	instance.mesh = mesh
	instance.position = position
	instance.rotation_degrees = rotation_degrees
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(instance)
	return instance


func _cylinder(
	parent: Node3D, node_name: String, radius: float, height: float, position: Vector3,
	material: Material, rotation_degrees: Vector3 = Vector3.ZERO
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 16
	instance.mesh = mesh
	instance.position = position
	instance.rotation_degrees = rotation_degrees
	instance.material_override = material
	instance.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(instance)
	return instance


func _add_cylinder_between(
	parent: Node3D, start: Vector3, finish: Vector3, radius: float, material: Material
) -> void:
	var direction := finish - start
	var pipe := MeshInstance3D.new()
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = direction.length()
	mesh.radial_segments = 10
	pipe.mesh = mesh
	pipe.position = start.lerp(finish, 0.5)
	pipe.basis = Basis(Quaternion(Vector3.UP, direction.normalized()))
	pipe.material_override = material
	pipe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	parent.add_child(pipe)
