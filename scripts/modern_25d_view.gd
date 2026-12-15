extends Node3D
class_name Modern25DView

const FieldOperator := preload("res://scripts/imported_field_operator.gd")

const ROYALE_PHYSICS := preload("res://scripts/royale_physics.gd")
const MAP_SCALE := ROYALE_PHYSICS.SCALE
const WORLD_EXTENTS := Vector2(30.0, 22.5)
const ACTOR_HEIGHT := 1.78
const PERFORMANCE_SETTINGS := preload("res://scripts/performance_settings.gd")
const BROWSER_AUDIO := preload("res://scripts/browser_audio.gd")
const QUALITY_NAMES := PERFORMANCE_SETTINGS.QUALITY_NAMES
const QUALITY_LEVELS := PERFORMANCE_SETTINGS.QUALITY_LEVELS
const FACTORY_FACADE_SCENE: PackedScene = preload("res://assets/polyhaven/modular_factory_facade/modular_factory_facade_1k.gltf")
const STORAGE_CART_SCENE: PackedScene = preload("res://assets/polyhaven/industrial_storage_cart/industrial_storage_cart_1k.gltf")
const AMMO_BOX_SCENE: PackedScene = preload("res://assets/polyhaven/ammo_box/ammo_box_1k.gltf")
const POWER_BOX_SCENE: PackedScene = preload("res://assets/polyhaven/power_box_01/power_box_01_1k.gltf")
const PORTABLE_GENERATOR_SCENE: PackedScene = preload("res://assets/polyhaven/portable_generator/portable_generator_1k.gltf")
const BARREL_SCENE: PackedScene = preload("res://assets/polyhaven/barrel_03/barrel_03_1k.gltf")
const INDUSTRIAL_PIPES_SCENE: PackedScene = preload("res://assets/polyhaven/modular_industrial_pipes_01/modular_industrial_pipes_01_1k.gltf")
const GRASS_SCENE: PackedScene = preload("res://assets/polyhaven/grass_medium_01/grass_medium_01_1k.gltf")
const SHRUB_SCENE: PackedScene = preload("res://assets/polyhaven/shrub_02/shrub_02_1k.gltf")
const INDUSTRIAL_SKY_HDRI: Texture2D = preload("res://assets/polyhaven/overcast_industrial_courtyard/overcast_industrial_courtyard_2k.hdr")
const GRASS_TEXTURE := preload("res://assets/polyhaven/grass_medium_01/textures/grass_medium_01_diff_alpha_1k.png")
const SHRUB_TEXTURE := preload("res://assets/polyhaven/shrub_02/textures/shrub_02_diff_alpha_1k.png")
const FACTORY_WALL_MODULE := "wall_standard_standard_01"
const FACTORY_WINDOW_MODULE := "wall_window_centered_large_01"
const FACTORY_GLASS_MODULE := "window_centered_large_01"
const FACTORY_CORNICE_MODULE := "cornice02_standard_standard_01"
const WORLD_MATERIAL_LIBRARY := preload("res://scripts/world_material_library.gd")

var game: Node
var camera: Camera3D
var environment: WorldEnvironment
var factory_sconce_material: StandardMaterial3D
var cladding_material: StandardMaterial3D
var key_light: DirectionalLight3D
var factory_lights: Array[OmniLight3D] = []
var factory_smoke: GPUParticles3D
var power_indicator: MeshInstance3D
var roadside_barrier_scene: PackedScene
var floor_material: StandardMaterial3D
var concrete_material: StandardMaterial3D
var factory_material: Material
var steel_material: StandardMaterial3D
var dark_steel_material: StandardMaterial3D
var glass_material: StandardMaterial3D
var wood_material: StandardMaterial3D
var cloth_material: StandardMaterial3D
var leather_material: StandardMaterial3D
var plastic_material: StandardMaterial3D
var mud_material: StandardMaterial3D
var grass_material: StandardMaterial3D
var water_material: StandardMaterial3D
var glow_amber_material: StandardMaterial3D
var glow_teal_material: StandardMaterial3D
var factory_module_meshes: Dictionary = {}
var actor_nodes: Dictionary = {}
var container_nodes: Dictionary = {}
var loot_nodes: Dictionary = {}
var falling_loot: Array[RigidBody3D] = []
const MAX_FALLING_LOOT := 16
var wall_occluders: Array[Dictionary] = []
var last_cutaway_eye := Vector3.INF
var last_cutaway_target := Vector3.INF
var last_tracer_revision := -1
var last_tracer_count := -1
var last_zone_radius := -1.0
var last_blackout_state := -1
var smoke_nodes: Array[MeshInstance3D] = []
var tracer_mesh: ImmediateMesh
var tracer_instance: MeshInstance3D
const RIFLE_AUDIO := preload("res://assets/audio/gunfire_sfx.wav")
const PISTOL_AUDIO := preload("res://assets/audio/pistol_shot.wav")
const IMPACT_AUDIO := {
	"metal": preload("res://assets/audio/impact_metal.wav"),
	"concrete": preload("res://assets/audio/impact_concrete.wav"),
}
var shot_audio: Array[AudioStreamPlayer3D] = []
var impact_audio: Array[AudioStreamPlayer3D] = []
var next_impact_audio := 0
var next_shot_audio := 0
var zone_mesh: TorusMesh
var zone_instance: MeshInstance3D
var zone_barrier: MeshInstance3D
var door: Node3D
var dropship: Node3D
var vehicle_nodes: Array[Node3D] = []
var foliage: Array[MultiMeshInstance3D] = []
var material_cache: Dictionary = {}
var elapsed := 0.0
var factory_module_instance_index := 0
var quality := "medium"
var local_demo := false
var orbit_yaw := 0.0
var orbit_pitch := -0.07
var shoulder_side := 1.0
var following := 0
var camera_obstacles: Array[AABB] = ROYALE_PHYSICS.obstacle_bounds(false)
var blackout_bounds := ROYALE_PHYSICS.rect_bounds(IronDistrict.BLACKOUT_DOOR, 4.0)
var camera_target := Vector3(-18.0, 0.0, -13.0)


func _ready() -> void:
	_build_materials()
	_build_environment()
	create_auxiliary_lights()
	roadside_barrier_scene = load("res://assets/polyhaven/concrete_road_barrier_02/concrete_road_barrier_02_1k.gltf")
	_build_map()
	_build_particles()
	_build_combat_props()
	_build_zone_and_tracers()
	create_camera()
	set_graphics_quality(quality)


func configure(game_node: Node, is_local_demo: bool = false) -> void:
	game = game_node
	local_demo = is_local_demo
	_sync_static_door()


var next_cutaway_update := 0.0


func set_graphics_quality(level: String) -> void:
	quality = level if level in QUALITY_LEVELS else "medium"
	var extreme := quality == "extreme"
	var custom := quality == "custom"
	var preset := 0 if extreme else (1 if custom else QUALITY_LEVELS.find(quality))
	var config := PERFORMANCE_SETTINGS.read() if custom else null
	var viewport := get_viewport()
	if viewport is SubViewport:
		var reduced_web := OS.has_feature("web") and not custom and preset <= 1
		var aa := int(config.get_value("custom", "msaa", 1)) if custom else (0 if reduced_web else preset)
		viewport.msaa_3d = PERFORMANCE_SETTINGS.MSAA[clampi(aa, 0, 3)]
		var container := viewport.get_parent() as SubViewportContainer
		if container != null:
			var divisor := int(config.get_value("custom", "scale", 1)) if custom else (3 if extreme else (2 if preset == 0 else 1))
			if reduced_web:
				divisor = maxi(divisor, 2)
			if OS.has_feature("web") and not custom and quality == "medium" and game.web_render_scale_reduced:
				divisor = 2
			container.stretch_shrink = clampi(divisor, 1, 3)
	if key_light != null:
		key_light.shadow_enabled = bool(config.get_value("custom", "shadows", true)) if custom else preset >= 1
		key_light.directional_shadow_max_distance = 55.0 if preset < 3 else 78.0
	if environment != null and RenderingServer.get_current_rendering_method() == "forward_plus":
		environment.environment.ssao_enabled = preset >= 2
		environment.environment.ssil_enabled = preset >= 3
	if factory_smoke != null:
		factory_smoke.emitting = bool(config.get_value("custom", "smoke", true)) if custom else preset >= 1
		factory_smoke.amount = [20, 42, 72, 96][preset]
	for light_index in factory_lights.size():
		factory_lights[light_index].visible = not extreme and preset >= light_index
	var foliage_density := 0.15 if extreme else [0.35, 0.65, 0.85, 1.0][preset] as float
	for patch in foliage:
		patch.multimesh.visible_instance_count = ceili(patch.multimesh.instance_count * foliage_density)
	for node: Node3D in loot_nodes.values():
		var lamp: OmniLight3D = node.get_meta("loot_light")
		lamp.visible = not extreme


func map_point(position: Vector2, height: float = 0.0) -> Vector3:
	return Vector3(position.x * MAP_SCALE, height, position.y * MAP_SCALE)


func screen_to_map(screen_position: Vector2) -> Vector2:
	if camera == null or not is_instance_valid(camera):
		return Vector2.ZERO
	var window_size := get_tree().root.get_visible_rect().size
	var subviewport_size := get_viewport().get_visible_rect().size
	var viewport_position := screen_position * subviewport_size / window_size
	var origin := camera.project_ray_origin(viewport_position)
	var direction := camera.project_ray_normal(viewport_position)
	if absf(direction.y) < 0.0001:
		return Vector2.ZERO
	var distance := -origin.y / direction.y
	if distance < 0.0:
		return Vector2.ZERO
	var hit := origin + direction * distance
	return Vector2(hit.x, hit.z) / MAP_SCALE


func sync_from_game(source: Node, delta: float) -> void:
	if not is_instance_valid(source):
		return
	game = source
	elapsed += delta
	_sync_actors(delta)
	_sync_containers()
	_sync_loot()
	_sync_smoke()
	_sync_combat_effects()
	_sync_dropship()
	_sync_door()
	_update_camera(delta)


func _build_materials() -> void:
	var color_noise := _make_noise_texture(false, 0.045)
	var normal_noise := _make_noise_texture(true, 0.09)
	floor_material = WORLD_MATERIAL_LIBRARY.create_material("concrete_floor", Color("777f7b"))
	floor_material.uv1_world_triplanar = true
	floor_material.uv1_triplanar = true
	floor_material.uv1_scale = Vector3.ONE * 0.36
	concrete_material = _material(Color("73776f"), 0.88, 0.04, color_noise, normal_noise)
	factory_material = _load_factory_material()
	cladding_material = WORLD_MATERIAL_LIBRARY.create_material("factory_wall", Color("9ba9a4"))
	cladding_material.uv1_world_triplanar = true
	cladding_material.uv1_triplanar = true
	cladding_material.uv1_scale = Vector3.ONE * 0.45
	steel_material = _material(Color("75817a"), 0.56, 0.46, color_noise, normal_noise)
	dark_steel_material = _material(Color("45504a"), 0.72, 0.32, color_noise, normal_noise)
	glass_material = _material(Color(0.18, 0.36, 0.37, 0.58), 0.18, 0.28)
	glass_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass_material.no_depth_test = false
	wood_material = _material(Color("71604a"), 0.93, 0.0, color_noise, normal_noise)
	cloth_material = _material(Color("465248"), 0.96, 0.0, color_noise, normal_noise)
	leather_material = _material(Color("282925"), 0.82, 0.0, color_noise, normal_noise)
	plastic_material = _material(Color("4a5650"), 0.64, 0.1, color_noise, normal_noise)
	mud_material = _material(Color("49463b"), 0.98, 0.0, color_noise, normal_noise)
	grass_material = _material(Color("424f3d"), 0.94, 0.0)
	water_material = _material(Color(0.12, 0.25, 0.26, 0.78), 0.14, 0.03)
	water_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow_amber_material = _glow_material(Color("e6a558"))
	glow_teal_material = _glow_material(Color("6db8a8"))
	material_cache = {
		"floor": floor_material, "concrete": concrete_material, "steel": steel_material,
		"dark_steel": dark_steel_material, "glass": glass_material, "wood": wood_material,
		"cloth": cloth_material, "leather": leather_material, "plastic": plastic_material,
		"mud": mud_material, "grass": grass_material, "water": water_material
	}


func _load_factory_material() -> Material:
	var facade := FACTORY_FACADE_SCENE.instantiate()
	for module_name in [
		FACTORY_WALL_MODULE, FACTORY_WINDOW_MODULE, FACTORY_GLASS_MODULE, FACTORY_CORNICE_MODULE
	]:
		var module := facade.find_child(module_name, true, false) as MeshInstance3D
		if module != null and module.mesh != null:
			var tinted_mesh := module.mesh.duplicate() as ArrayMesh
			if tinted_mesh != null:
				var material_ids: Array[String] = []
				match module_name:
					FACTORY_WALL_MODULE, FACTORY_WINDOW_MODULE:
						material_ids = ["brick"]
					FACTORY_GLASS_MODULE:
						material_ids = ["windows", "windows"]
					FACTORY_CORNICE_MODULE:
						material_ids = ["trim"]
				for surface_index in tinted_mesh.get_surface_count():
					var material_id: String = material_ids[mini(surface_index, material_ids.size() - 1)]
					var tint := Color("a5a59b") if material_id != "windows" else Color("87918e")
					var is_glass: bool = module_name == FACTORY_GLASS_MODULE and surface_index == 1
					tinted_mesh.surface_set_material(
						surface_index,
						WORLD_MATERIAL_LIBRARY.create_material(material_id, tint, is_glass)
					)
				factory_module_meshes[module_name] = tinted_mesh
	facade.free()
	assert(factory_module_meshes.size() == 4, "Poly Haven factory facade is missing required wall modules.")
	return WORLD_MATERIAL_LIBRARY.create_material("brick", Color("a5a59b"))


func _make_noise_texture(normal_map: bool, frequency: float) -> NoiseTexture2D:
	var noise := FastNoiseLite.new()
	noise.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	noise.frequency = frequency
	noise.fractal_octaves = 3
	noise.fractal_gain = 0.55
	var texture := NoiseTexture2D.new()
	texture.width = 256
	texture.height = 256
	texture.seamless = true
	texture.generate_mipmaps = true
	texture.noise = noise
	texture.as_normal_map = normal_map
	texture.bump_strength = 0.11 if normal_map else 0.0
	return texture


func _material(
	color: Color, roughness: float, metallic: float,
	albedo_texture: Texture2D = null, normal_texture: Texture2D = null
) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.roughness = roughness
	result.metallic = metallic
	result.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	if albedo_texture != null:
		result.albedo_texture = albedo_texture
	if normal_texture != null:
		result.normal_enabled = true
		result.normal_texture = normal_texture
		result.normal_scale = 0.16
	return result


func _glow_material(color: Color) -> StandardMaterial3D:
	var result := StandardMaterial3D.new()
	result.albedo_color = color
	result.emission_enabled = true
	result.emission = color
	result.emission_energy_multiplier = 1.6
	result.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return result


func _build_environment() -> void:
	environment = WorldEnvironment.new()
	var world := Environment.new()
	world.background_mode = Environment.BG_SKY
	var sky_material := PanoramaSkyMaterial.new()
	sky_material.panorama = INDUSTRIAL_SKY_HDRI
	sky_material.energy_multiplier = 0.72
	var sky := Sky.new()
	sky.sky_material = sky_material
	world.sky = sky
	world.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	world.ambient_light_energy = 0.58
	world.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	world.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	world.tonemap_exposure = 1.04
	world.glow_enabled = true
	world.glow_intensity = 0.22
	world.glow_strength = 0.55
	world.fog_enabled = true
	world.fog_light_color = Color("68736c")
	world.fog_density = 0.0012
	environment.environment = world
	add_child(environment)

	key_light = DirectionalLight3D.new()
	key_light.name = "OVERCAST_KEY"
	key_light.rotation_degrees = Vector3(-52.0, -28.0, 0.0)
	key_light.light_color = Color("d7d4be")
	key_light.light_energy = 1.12
	key_light.shadow_enabled = true
	key_light.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	key_light.directional_shadow_max_distance = 55.0
	key_light.shadow_bias = 0.035
	add_child(key_light)


func _build_map() -> void:
	_add_box(self, Vector3(0.0, -0.18, 0.0), Vector3(300.0, 0.32, 300.0), floor_material, "SECTOR_ZERO_GROUND")
	var asphalt := WorldMaterialLibrary.create_material("asphalt")
	asphalt.uv1_triplanar = true
	asphalt.uv1_world_triplanar = true
	asphalt.uv1_scale = Vector3.ONE * 0.42
	_add_box(self, Vector3(0.0, 0.006, 0.0), Vector3(60.0, 0.025, 5.4), asphalt, "SERVICE_ROAD")
	_add_box(self, Vector3(0.0, 0.024, -2.72), Vector3(60.0, 0.018, 0.08), glow_amber_material, "ROAD_EDGE_NORTH")
	_add_box(self, Vector3(0.0, 0.024, 2.72), Vector3(60.0, 0.018, 0.08), glow_amber_material, "ROAD_EDGE_SOUTH")
	for x in range(-28, 29, 4):
		_add_box(self, Vector3(float(x), 0.026, 0.0), Vector3(1.7, 0.02, 0.09), _material(Color("b2ad91"), 0.9, 0.0), "ROAD_DASH")
	_build_access_roads(asphalt)
	for rect: Rect2 in IronDistrict.WALLS:
		if rect.size.x >= 2000.0 or rect.size.y >= 1500.0:
			continue
		_build_wall(rect)
	for rect: Rect2 in IronDistrict.COVER:
		_build_cover(rect)
	_build_region_roofs()
	var ramp_material := WORLD_MATERIAL_LIBRARY.create_material("trim", Color("8c9487"))
	var ramp := _add_box(self, ROYALE_PHYSICS.LOADING_RAMP_POSITION,
		ROYALE_PHYSICS.LOADING_RAMP_SIZE, ramp_material, "LOADING_RAMP")
	ramp.rotation.x = ROYALE_PHYSICS.LOADING_RAMP_ANGLE
	_add_box(self, ROYALE_PHYSICS.LOADING_DECK_POSITION, ROYALE_PHYSICS.LOADING_DECK_SIZE,
		ramp_material, "LOADING_DECK")
	_build_factory_interior()
	_build_substation_interior()
	_build_warehouse_interior()
	_build_office_interior()
	_build_outdoor_dressing()
	_build_foliage()
	_build_blackout_door()
	_build_factory_sconces()
	_build_generator_station()


func _build_access_roads(asphalt: Material) -> void:
	var marking := _material(Color("c5b98b"), 0.86, 0.0)
	for road: Dictionary in [
		{"name": "FACTORY_ACCESS", "x": -21.0, "z": -3.4, "depth": 6.8},
		{"name": "SUBSTATION_ACCESS", "x": 13.5, "z": -3.1, "depth": 6.2},
		{"name": "WAREHOUSE_ACCESS", "x": -17.7, "z": 3.0, "depth": 6.0},
		{"name": "OFFICE_ACCESS", "x": 13.5, "z": 3.2, "depth": 6.4},
	]:
		_add_box(
			self, Vector3(road.x, 0.006, road.z), Vector3(3.2, 0.025, road.depth),
			asphalt, "%s_PAVEMENT" % road.name
		)
		for stripe in 3:
			_add_box(
				self,
				Vector3(road.x + (float(stripe) - 1.0) * 0.72, 0.022, road.z),
				Vector3(0.035, 0.012, road.depth - 0.3), marking,
				"%s_GUIDE_%02d" % [road.name, stripe + 1]
			)
		for bar in 3:
			_add_box(
				self,
				Vector3(road.x, 0.024, road.z + (float(bar) - 1.0) * 0.32),
				Vector3(2.7, 0.014, 0.12), marking,
				"%s_CROSSING_%02d" % [road.name, bar + 1]
			)
	for index in 5:
		var x := 10.1 + float(index) * 1.1
		_add_box(
			self, Vector3(x, 0.026, 3.05), Vector3(0.055, 0.014, 2.0),
			marking, "OFFICE_PARKING_BAY_%02d" % (index + 1)
		)
	_add_box(
		self, Vector3(13.45, 0.026, 4.12), Vector3(5.55, 0.014, 0.055),
		marking, "OFFICE_PARKING_STOP_LINE"
	)
	for x in [-23.8, -15.0, -10.2, 9.2, 21.8]:
		_add_box(
			self, Vector3(x, 0.013, -2.95), Vector3(0.055, 0.018, 0.6),
			dark_steel_material, "ROAD_DRAIN_CHANNEL"
		)
		for slot in 7:
			_add_box(
				self,
				Vector3(x + (float(slot) - 3.0) * 0.11, 0.027, -2.95),
				Vector3(0.035, 0.012, 0.48), steel_material,
				"ROAD_DRAIN_GRATE_%02d" % (slot + 1)
			)


func _build_region_roofs() -> void:
	for index in IronDistrict.REGIONS.size():
		var region: Dictionary = IronDistrict.REGIONS[index]
		var rect: Rect2 = region.rect
		var height := ROYALE_PHYSICS.wall_height(rect)
		var center := map_point(rect.get_center(), height + 0.11)
		var roof_size := Vector3(
			rect.size.x * MAP_SCALE + 0.72, 0.22, rect.size.y * MAP_SCALE + 0.72
		)
		var roof_name := "DISTRICT_ROOF_%02d" % (index + 1)
		var parts: Array[MeshInstance3D] = []
		var slab := _add_box(self, center, roof_size, dark_steel_material, roof_name)
		slab.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		parts.append(slab)
		var parapet_height := 0.28
		var parapet_y := height + 0.33
		var half_width := roof_size.x * 0.5
		var half_depth := roof_size.z * 0.5
		for side in [-1.0, 1.0]:
			parts.append(_add_box(
				self, Vector3(center.x, parapet_y, center.z + side * half_depth),
				Vector3(roof_size.x, parapet_height, 0.12), steel_material,
				"%s_PARAPET_Z_%s" % [roof_name, "N" if side < 0.0 else "S"]
			))
			parts.append(_add_box(
				self, Vector3(center.x + side * half_width, parapet_y, center.z),
				Vector3(0.12, parapet_height, roof_size.z), steel_material,
				"%s_PARAPET_X_%s" % [roof_name, "W" if side < 0.0 else "E"]
			))
		for seam in range(1, 4):
			var seam_x := center.x - half_width + float(seam) * roof_size.x / 4.0
			parts.append(_add_box(
				self, Vector3(seam_x, height + 0.235, center.z),
				Vector3(0.035, 0.025, roof_size.z - 0.36), steel_material,
				"%s_SEAM_%02d" % [roof_name, seam]
			))
		var vent_position := Vector3(center.x, height + 0.46, center.z)
		var vent := _add_box(
			self, vent_position, Vector3(1.35, 0.48, 0.92), steel_material,
			"%s_EXHAUST_HOUSING" % roof_name
		)
		parts.append(vent)
		parts.append(_add_box(
			self, vent_position + Vector3(0.0, 0.27, 0.0), Vector3(1.52, 0.08, 1.08),
			dark_steel_material, "%s_EXHAUST_CAP" % roof_name
		))
		for louver in 4:
			parts.append(_add_box(
				self,
				vent_position + Vector3(0.0, -0.12 + float(louver) * 0.075, 0.47),
				Vector3(1.08, 0.035, 0.035), dark_steel_material,
				"%s_EXHAUST_LOUVER_%02d" % [roof_name, louver + 1]
			))
		if index == 0:
			parts.append(_add_box(
				self, Vector3(center.x - 2.05, height + 0.85, center.z - 2.05),
				Vector3(0.52, 1.4, 0.52), dark_steel_material, "FACTORY_EXHAUST_STACK"
			))
			parts.append(_add_box(
				self, Vector3(center.x - 2.05, height + 1.58, center.z - 2.05),
				Vector3(0.9, 0.12, 0.9), steel_material, "FACTORY_EXHAUST_COWL"
			))
		var blocker := _add_box(self, center, roof_size, dark_steel_material, "%s_OCCLUDER" % roof_name)
		blocker.visible = false
		blocker.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		wall_occluders.append({"blocker": blocker, "parts": parts})


func _build_substation_interior() -> void:
	for index in 2:
		var x := 11.0 + float(index) * 8.0
		var z := -12.6
		var name := "SUBSTATION_TRANSFORMER_%02d" % (index + 1)
		_add_box(self, Vector3(x, 0.13, z), Vector3(3.6, 0.24, 2.8), dark_steel_material, "%s_BASE" % name)
		_add_box(self, Vector3(x, 1.0, z), Vector3(2.7, 1.5, 1.85), steel_material, "%s_TANK" % name)
		_add_box(self, Vector3(x, 1.82, z), Vector3(2.3, 0.16, 1.65), dark_steel_material, "%s_LID" % name)
		for side in [-1.0, 1.0]:
			for fin in 5:
				_add_box(
					self,
					Vector3(x + (float(fin) - 2.0) * 0.37, 1.0, z + side * 0.98),
					Vector3(0.075, 1.08, 0.11), dark_steel_material,
					"%s_RADIATOR_%s_%02d" % [name, "A" if side < 0.0 else "B", fin + 1]
				)
		for insulator in 3:
			var bushing := _add_cylinder(
				self, Vector3(x - 0.66 + float(insulator) * 0.66, 2.13, z - 0.27),
				0.11, 0.48, plastic_material, "%s_BUSHING_%02d" % [name, insulator + 1]
			)
			bushing.material_override = _material(Color("817c65"), 0.55, 0.12)
		_add_box(
			self, Vector3(x, 0.9, z + 0.94), Vector3(0.66, 0.3, 0.035),
			glow_amber_material, "%s_WARNING_LAMP" % name
		)
		for foot in [-1.0, 1.0]:
			var insulator_post := _add_cylinder(
				self, Vector3(x + foot * 1.7, 1.8, z - 2.25), 0.08, 3.4,
				dark_steel_material, "%s_BUS_POST_%s" % [name, "L" if foot < 0.0 else "R"]
			)
			insulator_post.material_override = dark_steel_material
	var bus := _add_cylinder(
		self, Vector3(15.0, 3.48, -15.0), 0.055, 8.0, steel_material,
		"SUBSTATION_HIGH_VOLTAGE_BUS"
	)
	bus.rotation.z = PI * 0.5
	for index in 4:
		_add_cylinder(
			self, Vector3(11.0 + float(index) * 2.7, 3.45, -14.8),
			0.045, 0.5, glow_amber_material, "SUBSTATION_INSULATOR_%02d" % (index + 1)
		)


func _build_warehouse_interior() -> void:
	for rack in 2:
		var x := -21.0 + float(rack) * 7.0
		var rack_name := "WAREHOUSE_RACK_%02d" % (rack + 1)
		for post in 4:
			var z := 7.0 + float(post) * 3.0
			_add_box(
				self, Vector3(x, 1.65, z), Vector3(0.12, 3.3, 0.12),
				dark_steel_material, "%s_POST_%02d" % [rack_name, post + 1]
			)
		for shelf in 2:
			var y := 0.62 + float(shelf) * 1.32
			_add_box(
				self, Vector3(x, y, 11.5), Vector3(0.18, 0.16, 10.1),
				steel_material, "%s_BEAM_%02d" % [rack_name, shelf + 1]
			)
			for bay in 3:
				var crate_x := x + (0.50 if rack == 0 else -0.50)
				var crate_z := 8.4 + float(bay) * 3.0
				var crate := _add_box(
					self, Vector3(crate_x, y + 0.28, crate_z), Vector3(0.82, 0.56, 1.0),
					wood_material, "%s_CARGO_%02d_%02d" % [rack_name, shelf + 1, bay + 1]
				)
				crate.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
			_add_box(
				self, Vector3(x, y - 0.17, 11.5), Vector3(1.85, 0.12, 10.1),
				dark_steel_material, "%s_SHELF_%02d" % [rack_name, shelf + 1]
			)
	for index in 3:
		_add_box(
			self, Vector3(-18.0 + float(index) * 2.4, 0.075, 17.0),
			Vector3(2.0, 0.15, 1.25), wood_material,
			"WAREHOUSE_LOADING_PALLET_%02d" % (index + 1)
		)


func _build_office_interior() -> void:
	for row in 2:
		var z := 9.0 + float(row) * 5.0
		for desk in 2:
			var x := 13.0 + float(desk) * 5.0
			var name := "OFFICE_WORKSTATION_%02d_%02d" % [row + 1, desk + 1]
			_add_box(self, Vector3(x, 0.76, z), Vector3(1.8, 0.12, 0.82), wood_material, "%s_DESK" % name)
			_add_box(self, Vector3(x, 1.15, z - 0.28), Vector3(1.15, 0.68, 0.06), dark_steel_material, "%s_MONITOR" % name)
			_add_box(self, Vector3(x, 1.17, z - 0.235), Vector3(1.02, 0.52, 0.025), glow_teal_material, "%s_SCREEN" % name)
			_add_box(self, Vector3(x, 0.38, z + 0.8), Vector3(0.62, 0.72, 0.62), dark_steel_material, "%s_CHAIR" % name)
	for cabinet in 3:
		_add_box(
			self, Vector3(21.3, 1.05, 8.0 + float(cabinet) * 3.2),
			Vector3(0.72, 2.1, 0.68), steel_material,
			"OFFICE_FILING_CABINET_%02d" % (cabinet + 1)
		)
		for drawer in 3:
			_add_box(
				self,
				Vector3(20.92, 0.42 + float(drawer) * 0.62, 8.0 + float(cabinet) * 3.2),
				Vector3(0.035, 0.06, 0.22), dark_steel_material,
				"OFFICE_DRAWER_HANDLE_%02d_%02d" % [cabinet + 1, drawer + 1]
			)
	_add_box(self, Vector3(14.5, 0.02, 18.0), Vector3(2.6, 0.045, 0.12), glow_amber_material, "OFFICE_ENTRY_STRIP")


func _build_generator_station() -> void:
	var generator_position := map_point(IronDistrict.GENERATOR)
	var generator := preload("res://assets/polyhaven/portable_generator/portable_generator_1k.gltf").instantiate() as Node3D
	generator.name = "BLACKOUT_PORTABLE_GENERATOR"
	generator.position = generator_position + Vector3(-1.04, 0.0, -0.5)
	generator.rotation.y = -0.55
	add_child(generator)
	_add_box(self, generator_position + Vector3.UP * 0.53, Vector3(0.13, 1.06, 0.16),
		dark_steel_material, "GENERATOR_PEDESTAL")
	_add_model(POWER_BOX_SCENE, self, generator_position + Vector3.UP * 1.23,
		Vector3.ONE * 1.45, 0.0, "BLACKOUT_POWER_BOX")
	power_indicator = _add_box(self, generator_position + Vector3(0.0, 1.66, 0.13),
		Vector3(0.14, 0.07, 0.06), glow_teal_material, "GENERATOR_STATUS")


func _build_wall(rect: Rect2) -> void:
	var width := maxf(rect.size.x * MAP_SCALE, 0.22)
	var depth := maxf(rect.size.y * MAP_SCALE, 0.22)
	var center := map_point(rect.get_center())
	var is_factory := rect.position.x < -300.0 and rect.position.y < -200.0
	var is_office := rect.position.x > 200.0 and rect.position.y > 200.0
	var height := 6.0 if is_factory else (3.4 if is_office else 4.5)
	var material := cladding_material if not is_factory else factory_material
	var wall_parts: Array[MeshInstance3D] = []
	var is_horizontal := width > depth
	var length := width if is_horizontal else depth
	var wall_body := _add_box(
		self, Vector3(center.x, height * 0.5, center.z), Vector3(width, height, depth),
		material, "WALL_OCCLUSION_PROXY"
	)
	wall_body.visible = false
	wall_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	if is_factory and length >= 2.4:
		var module_count := maxi(1, roundi(length / 3.0))
		var module_length := length / float(module_count)
		for module_index in module_count:
			var along := (float(module_index) + 0.5) * module_length - length * 0.5
			var module_position := center
			if is_horizontal:
				module_position.x += along
			else:
				module_position.z += along
			var module_rotation := 0.0 if is_horizontal else PI * 0.5
			var lower_module := _add_factory_module(
				FACTORY_WALL_MODULE, module_position, module_length, module_rotation,
				"LOWER"
			)
			var upper_name := FACTORY_WINDOW_MODULE if module_index % 2 == 1 else FACTORY_WALL_MODULE
			var upper_module := _add_factory_module(
				upper_name, module_position + Vector3(0.0, 3.0, 0.0), module_length,
				module_rotation, "UPPER"
			)
			wall_parts.append(lower_module)
			wall_parts.append(upper_module)
			if upper_name == FACTORY_WINDOW_MODULE:
				wall_parts.append(_add_factory_module(
					FACTORY_GLASS_MODULE, module_position + Vector3(0.0, 3.0, 0.0),
					module_length, module_rotation, "GLAZING"
				))
			var cornice := _add_factory_module(
				FACTORY_CORNICE_MODULE, module_position + Vector3(0.0, height, 0.0),
				module_length, module_rotation, "CORNICE"
			)
			wall_parts.append(cornice)
	else:
		wall_body.visible = true
		wall_body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		wall_parts.append(wall_body)
		wall_parts.append(_add_box(
			self, Vector3(center.x, 0.34, center.z), Vector3(width + 0.04, 0.23, depth + 0.04),
			dark_steel_material, "WALL_KICK"
		))
		var panel_count := clampi(roundi(length / 2.5), 1, 5)
		for panel_index in panel_count:
			var along := (float(panel_index) + 0.5) / float(panel_count) - 0.5
			var window_position := Vector3(center.x, height * 0.62, center.z)
			var window_size := Vector3(0.04, 0.72, 1.02)
			if is_horizontal:
				window_position.x += along * width
				window_position.z += depth * 0.5 + 0.025
				window_size = Vector3(minf(width / panel_count * 0.52, 1.05), 0.72, 0.045)
			else:
				window_position.z += along * depth
				window_position.x += width * 0.5 + 0.025
			wall_parts.append(_add_box(self, window_position, window_size, glass_material, "DUSTED_GLASS"))
	wall_occluders.append({"blocker": wall_body, "parts": wall_parts})


func _add_factory_module(
	module_name: String, position: Vector3, module_length: float, rotation_y: float, level: String
) -> MeshInstance3D:
	var mesh := factory_module_meshes.get(module_name) as Mesh
	assert(mesh != null, "Missing Poly Haven factory module: %s" % module_name)
	var instance := MeshInstance3D.new()
	factory_module_instance_index += 1
	instance.name = "FACTORY_FACADE_MODULE_%03d_%s_%s" % [
		factory_module_instance_index, level, module_name
	]
	instance.mesh = mesh
	instance.position = position
	if absf(rotation_y) < 0.001:
		instance.position.x += module_length * 0.5
	else:
		instance.position.z -= module_length * 0.5
	instance.rotation.y = rotation_y
	instance.scale = Vector3(module_length / 3.0, 1.0, 1.0)
	add_child(instance)
	return instance


func _build_cover(rect: Rect2) -> void:
	var center := map_point(rect.get_center())
	var width := rect.size.x * MAP_SCALE
	var depth := rect.size.y * MAP_SCALE
	var height := 1.0 + fmod(absf(rect.position.x + rect.position.y), 3.0) * 0.18
	if rect.size.x >= 140.0:
		# The mesh is fitted to the same padded volume that the server uses for cover.
		var fit := Vector3(width / 1.5654, (height + 0.09) / 1.112, depth / 0.4421)
		var offset := Vector3(-0.0065, 0.0028, 0.0330) * fit
		_add_model(roadside_barrier_scene, self, center + offset, fit, 0.0, "PBR_ROADSIDE_COVER")
		return
	_add_box(self, Vector3(center.x, height * 0.5, center.z), Vector3(width, height, depth), steel_material, "TACTICAL_COVER")
	_add_box(self, Vector3(center.x, height + 0.045, center.z), Vector3(width + 0.05, 0.09, depth + 0.05), dark_steel_material, "COVER_RIM")
	for side in [-1.0, 1.0]:
		_add_box(self, Vector3(center.x + side * width * 0.37, height * 0.5, center.z - depth * 0.5 - 0.03), Vector3(0.055, height * 0.68, 0.04), glow_amber_material, "COVER_MARKER")


func _build_factory_interior() -> void:
	for x in [-23.8, -15.0, -10.2]:
		for z in [-17.2, -11.5, -7.5]:
			_add_box(self, Vector3(x, 2.55, z), Vector3(0.28, 5.1, 0.28), dark_steel_material, "FACTORY_COLUMN")
			_add_box(self, Vector3(x, 4.9, z), Vector3(0.52, 0.18, 0.52), steel_material, "COLUMN_CAP")
	for z in [-18.8, -6.9]:
		_add_box(self, Vector3(-17.2, 5.25, z), Vector3(13.2, 0.28, 0.24), dark_steel_material, "OVERHEAD_GANTRY")
	_add_model(
		preload("res://assets/polyhaven/overhead_crane/overhead_crane_1k.gltf"),
		self, Vector3(-17.2, 5.35, -13.6), Vector3(0.90, 0.76, 1.30), 0.0, "FACTORY_CRANE"
	)
	_add_model(
		STORAGE_CART_SCENE, self, Vector3(-16.1, 0.0, -13.1), Vector3.ONE, -0.18,
		"INDUSTRIAL_STORAGE_CART"
	)
	_add_model(
		STORAGE_CART_SCENE, self, Vector3(-12.0, 0.0, -10.0), Vector3.ONE, 0.42,
		"INDUSTRIAL_STORAGE_CART"
	)
	var compressor := Node3D.new()
	compressor.name = "FACTORY_COMPRESSOR"
	compressor.position = Vector3(-20.0, 0.0, -10.0)
	compressor.rotation.y = PI * 0.5
	add_child(compressor)
	_add_model(
		preload("res://assets/polyhaven/old_military_compressor/old_military_compressor_1k.gltf"),
		compressor, Vector3(0.422, 0.0, 4.219) * 1.15, Vector3.ONE * 1.15, 0.0,
		"COMPRESSOR_MODEL"
	)
	for index in 3:
		_add_model(
			INDUSTRIAL_PIPES_SCENE, self,
			Vector3(-22.8 + index * 2.7, 2.2, -18.15),
			Vector3(2.2, 1.0, 1.0), PI * 0.5, "FACTORY_PIPE_RACK_%02d" % (index + 1)
		)
	_add_model(
		PORTABLE_GENERATOR_SCENE, self, Vector3(-12.2, 0.0, -15.0),
		Vector3.ONE * 1.15, -0.22, "FACTORY_BACKUP_GENERATOR"
	)
	_add_box(
		self, Vector3(-19.1, 0.16, -17.4), Vector3(1.0, 0.28, 0.48),
		concrete_material, "FACTORY_CONTROL_CABINET_PEDESTAL"
	)
	_add_model(
		POWER_BOX_SCENE, self, Vector3(-19.1, 0.56, -17.57),
		Vector3.ONE * 0.82, PI, "FACTORY_CONTROL_CABINET"
	)
	for index in 5:
		_add_box(self, Vector3(-17.2 + index * 0.5, 0.62, -8.3), Vector3(0.43, 1.15, 0.48), wood_material, "STACKED_PALLET")
		_add_box(self, Vector3(-17.2 + index * 0.5, 1.23, -8.3), Vector3(0.40, 0.07, 0.5), steel_material, "PALLET_BAND")


func _build_outdoor_dressing() -> void:
	for index in 8:
		var x := -27.0 + float(index) * 2.2
		_add_box(self, Vector3(x, 0.24, -4.4), Vector3(1.45, 0.48, 0.72), mud_material, "ROAD_DEBRIS")
		_add_box(self, Vector3(x + 0.12, 0.49, -4.38), Vector3(1.2, 0.025, 0.48), concrete_material, "DEBRIS_TOP")
	_add_box(self, Vector3(0.0, 0.02, 11.0), Vector3(8.0, 0.04, 3.3), water_material, "RAIN_PUDDLE")
	for index in 6:
		var x := 8.5 + float(index % 3) * 1.4
		var z := 8.0 + float(index / 3) * 1.2
		_add_model(
			BARREL_SCENE, self, Vector3(x, 0.04, z), Vector3.ONE * 0.90,
			float(index % 4) * PI * 0.5, "LOADING_BAY_BARREL_%02d" % (index + 1)
		)
	for index in 4:
		var x := -4.5 + float(index) * 2.8
		_add_box(self, Vector3(x, 2.0, 10.2), Vector3(0.34, 4.0, 0.34), dark_steel_material, "FENCE_POST")
	_add_box(self, Vector3(-0.3, 1.2, 10.2), Vector3(8.6, 0.13, 0.1), steel_material, "FENCE_RAIL")
	_add_box(self, Vector3(-0.3, 0.48, 10.2), Vector3(8.6, 0.13, 0.1), steel_material, "FENCE_RAIL")


func _build_foliage() -> void:
	var grass := GRASS_SCENE.instantiate()
	var shrub := SHRUB_SCENE.instantiate()
	var patches := _foliage_transforms()
	_add_foliage_patch(grass, "grass_medium_01_tall_a_LOD0", GRASS_TEXTURE, patches[0], "ROADSIDE_GRASS_A")
	_add_foliage_patch(grass, "grass_medium_01_mid_b_LOD0", GRASS_TEXTURE, patches[1], "ROADSIDE_GRASS_B")
	_add_foliage_patch(shrub, "shrub_02_b", SHRUB_TEXTURE, patches[2], "ROADSIDE_SHRUBS")
	grass.free()
	shrub.free()


func _foliage_transforms() -> Array[Array]:
	var patches: Array[Array] = [[], [], []]
	for step in 42:
		var index := int(step / 2) + (21 if step % 2 == 1 else 0)
		for side in [-1.0, 1.0]:
			var x := -28.7 + float(index) * 1.4
			var z: float = side * (3.45 + float((index * 7) % 8) * 0.19)
			for tuft in 3:
				var plant_position := Vector3(x + (tuft - 1) * 0.28, 0.015, z + side * (tuft % 2) * 0.28)
				if not _foliage_position_clear(Vector2(plant_position.x, plant_position.z) / MAP_SCALE):
					continue
				var variant := (index + tuft) % 2
				var plant_scale := 2.4 + float((index + tuft) % 4) * 0.3
				var angle: float = float(index * 17 + tuft * 5) * 0.37 + side
				patches[variant].append(Transform3D(Basis(Vector3.UP, angle).scaled(Vector3.ONE * plant_scale), plant_position))
			if index % 8 == 3 and _foliage_position_clear(Vector2(x, z) / MAP_SCALE):
				var shrub_scale := 0.38 + float(index % 3) * 0.05
				patches[2].append(Transform3D(Basis(Vector3.UP, float(index)).scaled(Vector3.ONE * shrub_scale), Vector3(x, 0.015, z)))
	return patches


func _foliage_position_clear(point: Vector2) -> bool:
	if not IronDistrict.BOUNDS.grow(-35.0).has_point(point):
		return false
	for region: Dictionary in IronDistrict.REGIONS:
		if region.rect.grow(35.0).has_point(point):
			return false
	for rect: Rect2 in IronDistrict.NAVIGATION_OBSTACLES:
		if rect.grow(35.0).has_point(point):
			return false
	return true


func _add_foliage_patch(source: Node, mesh_name: String, texture: Texture2D, transforms: Array, node_name: String) -> void:
	var original := source.find_child(mesh_name, true, false) as MeshInstance3D
	assert(original != null and original.mesh != null, "Missing vegetation mesh: %s" % mesh_name)
	var material := original.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
	material.albedo_texture = texture
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	material.alpha_scissor_threshold = 0.45
	material.cull_mode = BaseMaterial3D.CULL_DISABLED
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.mesh = original.mesh
	multi.instance_count = transforms.size()
	for index in transforms.size():
		multi.set_instance_transform(index, transforms[index])
	var patch := MultiMeshInstance3D.new()
	patch.name = node_name
	patch.multimesh = multi
	patch.material_override = material
	patch.visibility_range_end = 52.0
	add_child(patch)
	foliage.append(patch)


func _build_particles() -> void:
	factory_smoke = GPUParticles3D.new()
	factory_smoke.name = "FACTORY_EXHAUST"
	factory_smoke.position = Vector3(-19.8, 8.0, -14.5)
	factory_smoke.amount = 42
	factory_smoke.lifetime = 5.5
	factory_smoke.emitting = true
	factory_smoke.visibility_aabb = AABB(Vector3(-5.0, -1.0, -5.0), Vector3(10.0, 11.0, 10.0))
	var process := ParticleProcessMaterial.new()
	process.direction = Vector3(0.12, 1.0, 0.04)
	process.spread = 18.0
	process.initial_velocity_min = 0.3
	process.initial_velocity_max = 1.25
	process.gravity = Vector3(0.0, 0.04, 0.0)
	process.scale_min = 0.45
	process.scale_max = 1.25
	process.color = Color(0.27, 0.31, 0.3, 0.15)
	factory_smoke.process_material = process
	var smoke_mesh := SphereMesh.new()
	smoke_mesh.radius = 0.34
	smoke_mesh.height = 0.68
	smoke_mesh.radial_segments = 6
	smoke_mesh.rings = 3
	var smoke_material := _material(Color(0.37, 0.41, 0.39, 0.15), 1.0, 0.0)
	smoke_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	smoke_material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	smoke_mesh.material = smoke_material
	factory_smoke.draw_pass_1 = smoke_mesh
	add_child(factory_smoke)


func _build_combat_props() -> void:
	_build_vehicle(map_point(IronDistrict.UTILITY_VEHICLE.get_center()) + Vector3(0.0, 0.0, -0.10))
	_build_dropship_model()
	for index in 5:
		_build_world_crate(Vector3(-26.0 + index * 1.3, 0.0, -9.0 + (index % 2) * 0.85), index)


func _build_vehicle(position: Vector3) -> void:
	var vehicle := Node3D.new()
	vehicle.name = "DCS_UTILITY_VEHICLE"
	vehicle.position = position
	add_child(vehicle)
	var model := preload("res://assets/quaternius/field_kit/Vehicle_Pickup_Armored.gltf").instantiate() as Node3D
	model.scale = Vector3(0.85, 1.0, 0.76)
	vehicle.add_child(model)
	vehicle_nodes.append(vehicle)


func _build_dropship_model() -> void:
	dropship = preload("res://scripts/dropship_visual.gd").new()
	dropship.name = "DROPSHIP_09"
	dropship.hide()
	add_child(dropship)


func _build_world_crate(position: Vector3, variant: int) -> void:
	var crate := Node3D.new()
	crate.position = position
	crate.name = "WORLD_SUPPLY_CRATE"
	add_child(crate)
	var width := 0.92 if variant % 2 == 0 else 0.72
	_add_box(crate, Vector3(0.0, 0.42, 0.0), Vector3(width, 0.84, 0.78), wood_material if variant % 2 == 0 else steel_material, "CRATE_BODY")
	for edge in [-1.0, 1.0]:
		_add_box(crate, Vector3(edge * width * 0.39, 0.43, 0.405), Vector3(0.055, 0.82, 0.045), steel_material, "CRATE_STRAP")
	_add_box(crate, Vector3(0.0, 0.88, 0.0), Vector3(width + 0.08, 0.12, 0.86), dark_steel_material, "CRATE_LID")
	_add_box(crate, Vector3(0.0, 0.9, -0.445), Vector3(0.18, 0.08, 0.035), glow_amber_material, "CRATE_LATCH")
	if variant % 2 == 0:
		_add_model(
			AMMO_BOX_SCENE, crate, Vector3(0.0, 1.03, 0.0), Vector3(3.0, 3.0, 3.0),
			PI * 0.5, "AMMO_BOX"
		)


func _add_model(
	scene: PackedScene, parent: Node3D, position: Vector3, scale_value: Vector3,
	rotation_y: float, node_name: String
) -> Node3D:
	var instance := scene.instantiate() as Node3D
	if instance == null:
		push_error("3D asset did not instantiate as Node3D: %s" % node_name)
		return null
	instance.name = node_name
	instance.position = position
	instance.scale = scale_value
	instance.rotation.y = rotation_y
	parent.add_child(instance)
	return instance


func _build_factory_sconces() -> void:
	var model := preload("res://assets/polyhaven/industrial_caged_sconce/industrial_caged_sconce_1k.gltf").instantiate()
	var source := model.find_child("industrial_caged_sconce_c", true, false) as MeshInstance3D
	var fixture_mesh := source.mesh
	factory_sconce_material = fixture_mesh.surface_get_material(0).duplicate() as StandardMaterial3D
	factory_sconce_material.emission_enabled = true
	factory_sconce_material.emission_texture = preload("res://assets/polyhaven/industrial_caged_sconce/textures/industrial_caged_sconce_emissive_1k.jpg")
	factory_sconce_material.emission_operator = BaseMaterial3D.EMISSION_OP_MULTIPLY
	factory_sconce_material.emission = Color("e9cf9d")
	model.free()
	for x: float in [-23.0, -18.0, -13.0]:
		var fixture := MeshInstance3D.new()
		fixture.name = "FACTORY_CAGED_SCONCE"
		fixture.position = Vector3(x, 2.45, -18.38)
		fixture.mesh = fixture_mesh
		fixture.material_override = factory_sconce_material
		add_child(fixture)


func _build_blackout_door() -> void:
	door = Node3D.new()
	door.name = "BLACKOUT_SECURITY_DOOR"
	door.position = map_point(IronDistrict.BLACKOUT_DOOR.get_center())
	add_child(door)
	_add_box(door, Vector3(0.0, 1.3, 0.0), Vector3(2.6, 2.6, 0.28), dark_steel_material, "SLIDING_DOOR")
	_add_box(door, Vector3(0.0, 1.33, 0.17), Vector3(2.15, 2.2, 0.045), steel_material, "DOOR_PANEL")
	for x in [-0.72, 0.72]:
		_add_box(door, Vector3(x, 1.3, 0.205), Vector3(0.16, 1.85, 0.04), glow_amber_material, "DOOR_HAZARD_STRIPE")
	_add_box(door, Vector3(0.0, 2.75, 0.0), Vector3(2.9, 0.2, 0.48), dark_steel_material, "DOOR_FRAME")
	_add_box(door, Vector3(0.0, 2.9, 0.26), Vector3(0.7, 0.1, 0.06), glow_teal_material, "DOOR_STATUS")


func _build_zone_and_tracers() -> void:
	zone_mesh = TorusMesh.new()
	zone_mesh.inner_radius = 36.0
	zone_mesh.outer_radius = 36.12
	zone_mesh.rings = 4
	zone_mesh.ring_segments = 160
	var zone_material := _glow_material(Color("dc795b"))
	zone_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	zone_material.albedo_color.a = 0.72
	zone_mesh.material = zone_material
	zone_instance = MeshInstance3D.new()
	zone_instance.name = "SAFE_ZONE_BOUNDARY"
	zone_instance.mesh = zone_mesh
	zone_instance.position.y = 0.08
	add_child(zone_instance)
	var barrier_mesh := CylinderMesh.new()
	barrier_mesh.top_radius = 1.0
	barrier_mesh.bottom_radius = 1.0
	barrier_mesh.height = 32.0
	barrier_mesh.radial_segments = 160
	barrier_mesh.rings = 1
	barrier_mesh.cap_top = false
	barrier_mesh.cap_bottom = false
	var barrier_shader := Shader.new()
	barrier_shader.code = """
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

void fragment() {
	float bands = pow(0.5 + 0.5 * cos(UV.y * 100.0 - TIME * 0.7), 12.0);
	float vertical = 0.08 + 0.06 * bands + 0.08 * (1.0 - UV.y);
	ALBEDO = vec3(0.85, 0.035, 0.025);
	EMISSION = vec3(0.55, 0.015, 0.01);
	ALPHA = vertical;
}
"""
	var barrier_material := ShaderMaterial.new()
	barrier_material.shader = barrier_shader
	barrier_mesh.material = barrier_material
	zone_barrier = MeshInstance3D.new()
	zone_barrier.name = "DANGER_ZONE_BARRIER"
	zone_barrier.mesh = barrier_mesh
	zone_barrier.position.y = barrier_mesh.height * 0.5
	add_child(zone_barrier)
	tracer_mesh = ImmediateMesh.new()
	tracer_instance = MeshInstance3D.new()
	tracer_instance.name = "WEAPON_TRACERS"
	tracer_instance.mesh = tracer_mesh
	tracer_instance.material_override = _glow_material(Color("f6d79a"))
	add_child(tracer_instance)


var shot_effects: Array[Node3D] = []
var next_shot_effect := 0
var impact_debris: Node3D


func play_impact_effect(origin: Vector2, height: float, endpoint: Vector2, end_height: float, impact: String, normal: Vector3, weapon: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if shot_effects.is_empty():
		for index in 12:
			var effect := preload("res://scripts/impact_effect.gd").new()
			add_child(effect)
			shot_effects.append(effect)
	var muzzle := map_point(origin, height)
	var point := map_point(endpoint, end_height)
	if IMPACT_AUDIO.has(impact):
		if BROWSER_AUDIO.is_available():
			BROWSER_AUDIO.play(IMPACT_AUDIO[impact].resource_path.get_file(), -18.0, false, randf_range(0.89, 1.12))
		else:
			if impact_audio.is_empty():
				for index in 5:
					impact_audio.append(_make_spatial_voice(-18.0, 25.0))
			var voice := impact_audio[next_impact_audio]
			next_impact_audio = (next_impact_audio + 1) % impact_audio.size()
			voice.position = point
			voice.stream = IMPACT_AUDIO[impact]
			voice.pitch_scale = randf_range(0.89, 1.12)
			voice.play()
	muzzle += muzzle.direction_to(point) * minf(0.68, muzzle.distance_to(point) * 0.65)
	shot_effects[next_shot_effect].show_event(muzzle, point, normal, impact, weapon == "rifle")
	next_shot_effect = (next_shot_effect + 1) % shot_effects.size()
	if impact == "concrete" and quality != "extreme":
		_local_impact_physics().scatter(point, normal)


func _local_impact_physics() -> Node3D:
	if impact_debris == null:
		impact_debris = preload("res://scripts/impact_debris.gd").new()
		add_child(impact_debris)
	return impact_debris


func apply_shot_pose(source_id: int) -> void:
	var operator: Node3D = actor_nodes.get(source_id)
	if operator != null:
		var field := operator.get_node("IMPORTED_OPERATOR") as FieldOperator
		field.visual_shot()


func play_shot_audio(origin: Vector2, height: float, weapon: String = "rifle") -> void:
	if DisplayServer.get_name() == "headless":
		return
	var stream := RIFLE_AUDIO if weapon == "rifle" else PISTOL_AUDIO
	if BROWSER_AUDIO.is_available():
		BROWSER_AUDIO.play(stream.resource_path.get_file(), -10.0, false, randf_range(0.96, 1.04))
		return
	if shot_audio.is_empty():
		for index in 8:
			shot_audio.append(_make_spatial_voice(-10.0, 42.0))
	var player := shot_audio[next_shot_audio]
	next_shot_audio = (next_shot_audio + 1) % shot_audio.size()
	player.position = map_point(origin, height)
	player.stream = stream
	player.pitch_scale = randf_range(0.96, 1.04)
	player.play()


func _make_spatial_voice(volume: float, distance_limit: float) -> AudioStreamPlayer3D:
	var voice := AudioStreamPlayer3D.new()
	voice.volume_db = volume
	voice.max_distance = distance_limit
	voice.unit_size = 5.0
	if AudioServer.get_bus_index("SFX") >= 0:
		voice.bus = "SFX"
	add_child(voice)
	return voice


func _add_box(
	parent: Node3D, position: Vector3, size: Vector3, material: Material, node_name: String = "BOX"
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := BoxMesh.new()
	mesh.size = size
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position
	parent.add_child(instance)
	return instance


func _add_cylinder(
	parent: Node3D, position: Vector3, radius: float, height: float,
	material: Material, node_name: String = "CYLINDER"
) -> MeshInstance3D:
	var instance := MeshInstance3D.new()
	instance.name = node_name
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = height
	mesh.radial_segments = 12
	instance.mesh = mesh
	instance.material_override = material
	instance.position = position
	parent.add_child(instance)
	return instance


func _sync_actors(delta: float) -> void:
	if game == null:
		return
	for actor_id in game.actors:
		var actor: NetworkOperator = game.actors[actor_id]
		if not actor_nodes.has(actor_id):
			actor_nodes[actor_id] = _create_operator(actor_id)
		_update_operator(actor_nodes[actor_id], actor, delta)
	for actor_id in actor_nodes.keys():
		if not game.actors.has(actor_id):
			actor_nodes[actor_id].queue_free()
			actor_nodes.erase(actor_id)


func _create_operator(actor_id: int) -> Node3D:
	var operator := Node3D.new()
	operator.name = "OPERATOR_%s" % str(actor_id)
	add_child(operator)
	var field := FieldOperator.new()
	field.name = "IMPORTED_OPERATOR"
	field.rotation.y = PI
	field.use_sam = actor_id < 0 and actor_id % 2 == 0
	operator.add_child(field)
	var shadow := MeshInstance3D.new()
	var shadow_mesh := CylinderMesh.new()
	shadow_mesh.top_radius = 0.32
	shadow_mesh.bottom_radius = 0.42
	shadow_mesh.height = 0.015
	shadow_mesh.radial_segments = 16
	shadow.mesh = shadow_mesh
	var shadow_material := _material(Color(0.018, 0.023, 0.022, 0.56), 1.0, 0.0)
	shadow_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shadow.material_override = shadow_material
	shadow.position.y = 0.012
	shadow.name = "CONTACT_SHADOW"
	operator.add_child(shadow)
	operator.set_meta("shadow", shadow)
	return operator


func _update_operator(operator: Node3D, actor: NetworkOperator, delta: float) -> void:
	operator.position = map_point(actor.position, maxf(0.0, actor.altitude) * NetworkOperator.DEPLOYMENT_METERS_PER_UNIT + actor.ground_height)
	operator.rotation.y = atan2(-actor.facing.x, -actor.facing.y)
	operator.visible = actor.deployment_state != "aboard"
	var parachute := operator.get_node_or_null("DeploymentCanopy") as ParachuteVisual
	var deployed := actor.alive and actor.deployment_state == "parachute"
	if deployed and parachute == null:
		parachute = preload("res://scripts/parachute_visual.gd").new()
		parachute.name = "DeploymentCanopy"
		operator.add_child(parachute)
	if parachute != null:
		parachute.visible = deployed
		if deployed:
			parachute.set_cosmetic(str(actor.cosmetics_equipped.get("parachute", "standard_parachute")))
			parachute.update_descent(actor.velocity.dot(actor.facing.orthogonal()) / 150.0, delta)
		else:
			parachute.reset_descent()
	var field := operator.get_node("IMPORTED_OPERATOR") as FieldOperator
	var freefall := actor.deployment_state == "freefall"
	var flight_blend := 1.0 - exp(-delta * 9.0)
	var steering := clampf(actor.velocity.dot(actor.facing.orthogonal()) / 150.0, -1.0, 1.0)
	var flight_age := float(operator.get_meta("flight_age", 0.0))
	var stage := actor.deployment_state
	flight_age = flight_age + delta if operator.get_meta("flight_stage", "") == stage else delta
	operator.set_meta("flight_age", flight_age)
	operator.set_meta("flight_stage", stage)
	var stabilize := smoothstep(0.02, 0.42, flight_age)
	var opening_pull := sin(PI * clampf((flight_age - 0.12) / 0.50, 0.0, 1.0)) if deployed else 0.0
	var pitch := lerpf(0.54, 1.38, stabilize) + sin(flight_age * 5.0) * 0.024 if freefall else opening_pull * 0.24
	var roll := steering * (0.39 if freefall else 0.17) if freefall or deployed else 0.0
	if freefall:
		roll += lerpf(0.16, 0.0, stabilize) + sin(flight_age * 5.0) * 0.025
	field.rotation.x = lerpf(field.rotation.x, pitch, flight_blend)
	field.rotation.z = lerpf(field.rotation.z, roll, flight_blend)
	var body_center := Vector3(0, 0.84, 0)
	field.position = body_center - field.basis * body_center
	var wind := operator.get_node_or_null("DeploymentWind") as MeshInstance3D
	var show_wind := actor.alive and (freefall or deployed)
	if show_wind and OS.has_feature("web") and quality in ["low", "extreme"]:
		show_wind = game.connected and game.actors.get(game.multiplayer.get_unique_id()) == actor
	if show_wind and wind == null:
		wind = preload("res://scripts/deployment_wind.gd").new()
		wind.name = "DeploymentWind"
		operator.add_child(wind)
	if wind != null:
		wind.visible = show_wind
		if wind.visible:
			var glide := smoothstep(0.0, 0.85, flight_age) if deployed else 0.0
			wind.update_flow(delta, lerpf(0.65, 0.14, glide) * (stabilize if freefall else 1.0), glide)
	var reload_started := field.update_pose(actor, delta)
	if DisplayServer.get_name() != "headless":
		var reload_cue := operator.get_node_or_null("ReloadCue") as AudioStreamPlayer3D
		if reload_started and actor.weapon == "rifle":
			if BROWSER_AUDIO.is_available():
				BROWSER_AUDIO.play("assaultriflereload1.wav", -15.0)
			else:
				if reload_cue == null:
					reload_cue = AudioStreamPlayer3D.new()
					reload_cue.name = "ReloadCue"
					reload_cue.stream = preload("res://assets/audio/assaultriflereload1.wav")
					reload_cue.max_distance = 15.0
					reload_cue.volume_db = -15.0
					operator.add_child(reload_cue)
				reload_cue.play()
		elif (actor.reload_remaining <= 0.0 or actor.weapon != "rifle" or not actor.alive) and reload_cue != null:
			reload_cue.stop()
	var shadow: MeshInstance3D = operator.get_meta("shadow")
	shadow.position.y = 0.012 - maxf(0.0, actor.altitude) * NetworkOperator.DEPLOYMENT_METERS_PER_UNIT
	shadow.scale = Vector3(1.0 + actor.altitude * 0.008, 1.0, 0.74)


const CHEST_OPENING := preload("res://scripts/chest_opening.gd")
var chest_cues: Array[AudioStreamWAV] = []
var chest_hardware: Dictionary = {}


func _sync_containers() -> void:
	if game == null:
		return
	for container_id in game.container_visuals:
		var data: Dictionary = game.container_visuals[container_id]
		if not container_nodes.has(container_id):
			container_nodes[container_id] = _create_container(data)
		var crate: Node3D = container_nodes[container_id]
		var position := map_point(data.position)
		if not crate.position.is_equal_approx(position):
			crate.position = position
		var progress := float(game.container_open_progress.get(container_id, 0.0)) if data.opened else 0.0
		var opening: Node3D = crate.get_meta("opening")
		opening.present(progress, crate.get_meta("color"), chest_cues)
		for light: OmniLight3D in crate.get_meta("lights"):
			var energy := 0.0 if data.opened or quality == "extreme" else (0.32 + 0.16 * sin(elapsed * 3.1))
			if not is_equal_approx(light.light_energy, energy):
				light.light_energy = energy
	for container_id in container_nodes.keys():
		if not game.container_visuals.has(container_id):
			container_nodes[container_id].queue_free()
			container_nodes.erase(container_id)


func _create_container(data: Dictionary) -> Node3D:
	var container_type := str(data.get("type", "standard_chest"))
	var root := Node3D.new()
	root.name = "CONTAINER_%s" % container_type.to_upper()
	add_child(root)
	var dimensions := Vector3(1.22, 0.78, 0.84)
	var body_mat: Material = dark_steel_material
	var accent: Material = glow_amber_material
	match container_type:
		"abandoned_pack":
			dimensions = Vector3(0.72, 0.72, 0.55)
			body_mat = cloth_material
		"safe":
			dimensions = Vector3(1.05, 1.08, 0.86)
			body_mat = steel_material
		"airdrop":
			dimensions = Vector3(1.4, 0.88, 1.04)
		"medical_crate":
			dimensions = Vector3(1.0, 0.78, 0.75)
			accent = glow_teal_material
		"equipment_crate":
			dimensions = Vector3(1.35, 0.86, 0.9)
			body_mat = steel_material
		"military_chest", "ammo_crate":
			dimensions = Vector3(1.34, 0.68, 0.88)
			body_mat = _material(Color("43504a"), 0.72, 0.42)
		"legendary_chest":
			dimensions = Vector3(1.42, 0.88, 0.94)
			body_mat = steel_material
		"blackout_chest", "experimental_chest":
			dimensions = Vector3(1.18, 0.94, 0.96)
			body_mat = _material(Color("302d2c"), 0.44, 0.8)
			accent = _glow_material(Color("ef6957")) if container_type == "experimental_chest" else glow_teal_material
	var height := dimensions.y
	var width := dimensions.x
	var depth := dimensions.z
	var is_chest := container_type.ends_with("_chest")
	if is_chest and container_type == "standard_chest":
		body_mat = wood_material
	_add_box(root, Vector3(0, 0.13, 0), Vector3(width, 0.26, depth), body_mat, "REINFORCED_BASE")
	for side: float in [-1.0, 1.0]:
		_add_box(root, Vector3(side * (width * 0.5 - 0.07), height * 0.5, 0),
			Vector3(0.14, height, depth), body_mat, "SIDE_WALL")
		_add_box(root, Vector3(0, height * 0.5, side * (depth * 0.5 - 0.07)),
			Vector3(width - 0.27, height, 0.14), body_mat, "END_WALL")
		_add_box(root, Vector3(side * width * 0.26, height * 0.52, depth * 0.51),
			Vector3(0.12, height * 0.46, 0.045), steel_material, "FACE_RIB").cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var hinge := _add_cylinder(root, Vector3(side * width * 0.27, height, -depth * 0.5),
			0.065, 0.21, steel_material, "HINGE_PIN")
		hinge.rotation.z = PI * 0.5
	if container_type in ["legendary_chest", "experimental_chest", "blackout_chest", "airdrop"]:
		_add_box(root, Vector3(0, height * 0.69, depth * 0.515),
			Vector3(width * 0.66, 0.045, 0.045), accent, "POWER_INDICATOR")
	for side in [-1.0, 1.0]:
		_add_box(root, Vector3(side * dimensions.x * 0.39, dimensions.y * 0.5, dimensions.z * 0.51), Vector3(0.065, dimensions.y * 0.9, 0.05), steel_material, "CORNER_BRACE")
		_add_box(root, Vector3(side * dimensions.x * 0.52, dimensions.y * 0.5, 0.0), Vector3(0.08, dimensions.y + 0.06, dimensions.z + 0.1), dark_steel_material, "CORNER_GUARD")
	var lid := Node3D.new()
	lid.name = "HINGED_LID"
	lid.position = Vector3(0.0, dimensions.y, -dimensions.z * 0.5)
	root.add_child(lid)
	if is_chest:
		_add_rounded_chest_lid(lid, width, depth, body_mat)
		_add_box(root, Vector3(0, height - 0.035, depth * 0.50),
			Vector3(width * 0.94, 0.065, 0.055), accent, "CHEST_RIM")
	else:
		_add_box(lid, Vector3(0.0, 0.0, depth * 0.5), Vector3(width + 0.08, 0.15, depth + 0.12), steel_material, "LID")
	_add_box(lid, Vector3(0.0, -0.02, dimensions.z * 0.5 + 0.075), Vector3(0.5, 0.11, 0.035), accent, "LID_MARK")
	var latch := Node3D.new()
	latch.position = Vector3(0, dimensions.y * 0.70, dimensions.z * 0.53)
	root.add_child(latch)
	_add_box(latch, Vector3(0, -0.06, 0), Vector3(0.21, 0.17, 0.09), steel_material, "LATCH_HOUSING")
	_add_box(latch, Vector3(0, -0.105, 0.056), Vector3(0.08, 0.021, 0.021), accent, "LOCK_STATUS")
	_add_chest_hardware(latch, "ammo_box_latch", Vector3(0, -0.025, 0.061), 2.7, 0.0)
	_add_chest_hardware(lid, "ammo_box_handle", Vector3(0, 0.23 if is_chest else 0.10, depth * 0.52), 3.1, PI * 0.5)
	var lamps: Array[OmniLight3D] = []
	if container_type in ["legendary_chest", "experimental_chest", "blackout_chest", "airdrop"]:
		var beacon := OmniLight3D.new()
		beacon.position = Vector3(0.0, dimensions.y + 0.3, 0.0)
		beacon.light_color = Color("68c6ac") if container_type in ["experimental_chest", "blackout_chest"] else Color("e6a558")
		beacon.light_energy = 0.4
		beacon.omni_range = 2.5
		beacon.shadow_enabled = false
		root.add_child(beacon)
		lamps.append(beacon)
	_batch_chest_shell(root)
	_batch_chest_shell(lid)
	root.set_meta("lid", lid)
	root.set_meta("lights", lamps)
	var color: Color = (accent as StandardMaterial3D).albedo_color
	root.set_meta("color", color)
	var opening := CHEST_OPENING.new()
	root.add_child(opening)
	opening.configure(lid, latch, height, color, not lamps.is_empty())
	root.set_meta("opening", opening)
	if chest_cues.is_empty():
		chest_cues = [CHEST_OPENING.make_cue(false), CHEST_OPENING.make_cue(true)]
	return root


func _add_rounded_chest_lid(lid: Node3D, width: float, depth: float, material: Material) -> void:
	var barrel := _add_cylinder(lid, Vector3(0, -0.035, depth * 0.5), 0.5, width, material, "LID")
	barrel.rotation.z = PI * 0.5
	barrel.scale = Vector3(0.54, 1.0, depth + 0.06)
	for side in [-1.0, 1.0]:
		var band := _add_cylinder(lid, Vector3(side * width * 0.31, -0.035, depth * 0.5),
			0.5, 0.11, steel_material, "LID_BAND")
		band.rotation.z = PI * 0.5
		band.scale = Vector3(0.57, 1.0, depth + 0.09)


func _batch_chest_shell(parent: Node3D) -> void:
	var groups := {}
	for child in parent.get_children():
		var part := child as MeshInstance3D
		if part == null or part.material_override == null:
			continue
		var key := "%d:%d" % [part.material_override.get_instance_id(), part.cast_shadow]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(part)
	for parts: Array in groups.values():
		if parts.size() < 2:
			continue
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		var merged := MeshInstance3D.new()
		merged.name = "BatchedShell"
		merged.material_override = parts[0].material_override
		merged.cast_shadow = parts[0].cast_shadow
		for part: MeshInstance3D in parts:
			surface.append_from(part.mesh, 0, part.transform)
			parent.remove_child(part)
			part.queue_free()
		merged.mesh = surface.commit()
		parent.add_child(merged)


func _add_chest_hardware(parent: Node3D, part: String, at: Vector3, size: float, yaw: float) -> void:
	if chest_hardware.is_empty():
		var model := AMMO_BOX_SCENE.instantiate()
		for piece in ["ammo_box_latch", "ammo_box_handle"]:
			var imported := model.find_child(piece, true, false) as MeshInstance3D
			if imported != null:
				chest_hardware[piece] = imported.mesh
		model.free()
	if not chest_hardware.has(part):
		return
	var detail := MeshInstance3D.new()
	detail.name = part
	detail.mesh = chest_hardware[part]
	detail.position = at
	detail.scale = Vector3.ONE * size
	detail.rotation.y = yaw
	detail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(detail)


func _sync_loot() -> void:
	if game == null:
		return
	for item_id in game.loot:
		if not loot_nodes.has(item_id):
			var source := int(game.loot_data.get(item_id, {}).get("source_container", -1))
			if source >= 0 and game.container_visuals.get(source, {}).get("opened", false):
				var progress := float(game.container_open_progress.get(source, 1.0))
				var release := CHEST_OPENING.RELEASE_PROGRESS + float(int(item_id) % 4) * 0.045
				if progress < release:
					continue
			loot_nodes[item_id] = _create_loot(int(item_id))
		var node: Node3D = loot_nodes[item_id]
		var position := map_point(game.loot[item_id])
		if not node.position.is_equal_approx(position):
			node.position = position
	for item_id in loot_nodes.keys():
		if not game.loot.has(item_id):
			loot_nodes[item_id].queue_free()
			loot_nodes.erase(item_id)


func _create_loot(item_id: int) -> Node3D:
	var data: Dictionary = game.loot_data.get(item_id, {})
	var kind := str(data.get("id", "field_equipment"))
	var rarity := str(data.get("rarity", "common"))
	var root := Node3D.new()
	root.name = "WORLD_LOOT_%d" % item_id
	root.position = map_point(game.loot[item_id])
	root.rotation.y = fmod(float(item_id) * 0.8, TAU)
	add_child(root)
	var accent := _rarity_material(rarity)
	_add_cylinder(root, Vector3(0.0, 0.02, 0.0), 0.42, 0.035, _material(Color(0.02, 0.025, 0.02, 0.38), 1.0, 0.0), "LOOT_SHADOW")
	var payload := _loot_payload(item_id, kind, int(data.get("source_container", -1)) >= 0)
	root.add_child(payload)
	match kind:
		"rifle", "pistol":
			var model := FieldOperator.weapon_model(kind)
			model.position.y = 0.10
			model.scale = Vector3.ONE * 0.65
			payload.add_child(model)
		"rifle_ammo", "pistol_ammo":
			_add_box(payload, Vector3(0.0, 0.17, 0.0), Vector3(0.45, 0.32, 0.34), wood_material, "AMMO_BOX")
			_add_box(payload, Vector3(0.0, 0.34, 0.0), Vector3(0.48, 0.055, 0.36), accent, "AMMO_LID")
			for index in 3:
				_add_cylinder(payload, Vector3(-0.12 + index * 0.12, 0.39, 0.0), 0.035, 0.19, steel_material, "CARTRIDGE")
		"medkit":
			_add_box(payload, Vector3(0.0, 0.18, 0.0), Vector3(0.58, 0.3, 0.42), _material(Color("ded8c4"), 0.75, 0.0), "MEDICAL_CASE")
			_add_box(payload, Vector3(0.0, 0.35, 0.0), Vector3(0.62, 0.08, 0.46), steel_material, "MEDICAL_LID")
			_add_box(payload, Vector3(0.0, 0.41, 0.02), Vector3(0.11, 0.035, 0.11), glow_amber_material, "MEDICAL_MARK")
		"armor_plate":
			_add_box(payload, Vector3(0.0, 0.17, 0.0), Vector3(0.46, 0.34, 0.58), steel_material, "ARMOR_PLATE")
			_add_box(payload, Vector3(0.0, 0.35, -0.02), Vector3(0.38, 0.08, 0.39), accent, "PLATE_RIB")
		"smoke_grenade":
			_add_cylinder(payload, Vector3(0.0, 0.23, 0.0), 0.16, 0.48, dark_steel_material, "GRENADE_BODY")
			_add_cylinder(payload, Vector3(0.0, 0.48, 0.0), 0.11, 0.07, accent, "GRENADE_CAP")
		_:
			_add_box(payload, Vector3(0.0, 0.18, 0.0), Vector3(0.42, 0.34, 0.42), plastic_material, "EQUIPMENT")
			_add_box(payload, Vector3(0.0, 0.37, 0.0), Vector3(0.34, 0.07, 0.34), accent, "EQUIPMENT_MARK")
	var light := OmniLight3D.new()
	light.position.y = 0.65
	light.light_color = accent.albedo_color
	light.light_energy = 0.2
	light.omni_range = 1.2
	light.shadow_enabled = false
	light.visible = quality != "extreme"
	root.add_child(light)
	root.set_meta("loot_light", light)
	return root


func _loot_payload(item_id: int, kind: String, from_chest: bool) -> Node3D:
	if item_id < 100 or falling_loot.size() >= MAX_FALLING_LOOT:
		return Node3D.new()
	var surfaces := _local_impact_physics()
	var body := RigidBody3D.new()
	body.name = "LootDrop"
	body.position.y = 0.82 if from_chest else 0.55
	body.mass = 2.8 if kind == "rifle" else 0.75
	body.collision_layer = 0
	body.collision_mask = surfaces.DEBRIS_WORLD_LAYER
	body.axis_lock_linear_x = true
	body.axis_lock_linear_z = true
	body.lock_rotation = true
	body.continuous_cd = true
	body.linear_velocity = Vector3.UP * (1.9 if from_chest else 1.35)
	var material := PhysicsMaterial.new()
	material.bounce = 0.23
	body.physics_material_override = material
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = Vector3(0.20, 0.16, 0.18)
	collision.shape = shape
	collision.position.y = shape.size.y * 0.5
	body.add_child(collision)
	falling_loot.append(body)
	body.tree_exiting.connect(falling_loot.erase.bind(body))
	var settle := Timer.new()
	settle.one_shot = true
	settle.autostart = true
	settle.wait_time = 1.65
	body.add_child(settle)
	settle.timeout.connect(_settle_loot.bind(body))
	return body


func _settle_loot(body: RigidBody3D) -> void:
	body.freeze = true
	falling_loot.erase(body)


func _rarity_material(rarity: String) -> StandardMaterial3D:
	var colors := {
		"uncommon": Color("81aa72"), "rare": Color("6c9fc4"),
		"epic": Color("a184bb"), "legendary": Color("d7a977"),
		"experimental": Color("cb6855")
	}
	var color: Color = colors.get(rarity, Color("b4b8aa"))
	return _glow_material(color)


func _sync_smoke() -> void:
	if game == null:
		return
	while smoke_nodes.size() < game.smoke_clouds.size():
		var puff := MeshInstance3D.new()
		var mesh := SphereMesh.new()
		mesh.radius = 1.1
		mesh.height = 1.8
		mesh.radial_segments = 10
		mesh.rings = 5
		var material := _material(Color(0.26, 0.31, 0.29, 0.42), 1.0, 0.0)
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mesh.material = material
		puff.mesh = mesh
		add_child(puff)
		smoke_nodes.append(puff)
	for index in smoke_nodes.size():
		var enabled: bool = index < game.smoke_clouds.size()
		smoke_nodes[index].visible = enabled
		if enabled:
			var cloud: Dictionary = game.smoke_clouds[index]
			smoke_nodes[index].position = map_point(cloud.position, 1.2 + sin(elapsed + index) * 0.18)
			smoke_nodes[index].scale = Vector3(1.0, 0.78, 1.0) * (1.0 + sin(elapsed * 0.6 + index) * 0.08)


func _sync_combat_effects() -> void:
	if game == null:
		return
	var show_zone: bool = game.phase in ["deployment", "playing"]
	if zone_instance.visible != show_zone:
		zone_instance.visible = show_zone
	if zone_barrier.visible != show_zone:
		zone_barrier.visible = show_zone
	var radius := maxf(0.0, float(game.zone_radius) * MAP_SCALE)
	if not is_equal_approx(radius, last_zone_radius):
		last_zone_radius = radius
		zone_mesh.inner_radius = maxf(0.4, radius)
		zone_mesh.outer_radius = zone_mesh.inner_radius + 0.1
		zone_barrier.scale = Vector3(radius, 1.0, radius)
	if game.tracer_revision != last_tracer_revision or game.tracers.size() != last_tracer_count:
		last_tracer_revision = int(game.tracer_revision)
		last_tracer_count = game.tracers.size()
		tracer_mesh.clear_surfaces()
		if not game.tracers.is_empty():
			tracer_mesh.surface_begin(Mesh.PRIMITIVE_LINES)
			for tracer: Dictionary in game.tracers:
				var start := map_point(tracer.from, float(tracer.get("from_y", 1.0)))
				var finish := map_point(tracer.to, float(tracer.get("to_y", 1.0)))
				tracer_mesh.surface_add_vertex(start)
				tracer_mesh.surface_add_vertex(finish)
			tracer_mesh.surface_end()
	var blackout := bool(game.blackout_active)
	if last_blackout_state != int(blackout):
		last_blackout_state = int(blackout)
		if factory_sconce_material != null:
			factory_sconce_material.emission = Color("e08f56") if blackout else Color("e9cf9d")
			factory_sconce_material.emission_energy_multiplier = 1.2
		for index in factory_lights.size():
			factory_lights[index].light_energy = 0.2 if blackout else [2.4, 1.1, 0.85][index]
	if blackout and factory_sconce_material != null:
		factory_sconce_material.emission_energy_multiplier = 0.26 + 0.13 * sin(elapsed * 5.0)


func _sync_dropship() -> void:
	if game == null:
		return
	var visible_in_flight: bool = game.phase == "deployment"
	dropship.visible = visible_in_flight
	if visible_in_flight:
		dropship.position = map_point(game.dropship_position, NetworkOperator.DEPLOYMENT_ALTITUDE * NetworkOperator.DEPLOYMENT_METERS_PER_UNIT)
		var direction: Vector2 = game.dropship_to - game.dropship_from
		dropship.rotation.y = atan2(-direction.x, -direction.y)
		dropship.bank_in_flight(game.dropship_elapsed)


func _sync_static_door() -> void:
	if door == null or game == null:
		return
	door.visible = game.blackout_active or local_demo


func _sync_door() -> void:
	_sync_static_door()
	if power_indicator != null:
		power_indicator.material_override = glow_amber_material if game.blackout_active else glow_teal_material
	if door == null:
		return
	var target := -2.45 if game.blackout_door_locked else 0.0
	door.position.z = lerpf(door.position.z, map_point(IronDistrict.BLACKOUT_DOOR.get_center()).z + target, 0.12)


func _update_camera(delta: float) -> void:
	if camera == null or game == null:
		return
	var follow_id := 0
	if local_demo:
		follow_id = 1
	elif game.connected:
		follow_id = int(game.spectator_target) if game.spectator_target != 0 else game.multiplayer.get_unique_id()
	if not local_demo and (game.actors.has(follow_id) or (game.phase == "deployment" and game.connected)):
		_update_shoulder_camera(follow_id, delta)
		return
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	following = 0
	var target_position := Vector3(-18.0, 0.0, -13.0)
	if game.actors.has(follow_id):
		var actor: NetworkOperator = game.actors[follow_id]
		target_position = map_point(actor.position, 0.72)
		if actor.facing.length_squared() > 0.01:
			target_position += map_point(actor.facing.normalized() * 32.0)
	camera_target = camera_target.lerp(target_position, minf(delta * 4.5, 1.0))
	var camera_position := camera_target + Vector3(0.0, 25.0, 22.0)
	camera.position = camera.position.lerp(camera_position, minf(delta * 3.8, 1.0))
	camera.look_at(camera_target + Vector3(0.0, 0.55, 0.0), Vector3.UP)
	_update_wall_cutaways(camera_target + Vector3(0.0, 0.55, 0.0))


func look_relative(offset: Vector2) -> void:
	orbit_yaw = wrapf(orbit_yaw - offset.x, -PI, PI)
	orbit_pitch = clampf(orbit_pitch - offset.y, -1.05, 0.78)


func swap_shoulder() -> void:
	shoulder_side *= -1.0


func _forward() -> Vector3:
	return Vector3.FORWARD.rotated(Vector3.RIGHT, orbit_pitch).rotated(Vector3.UP, orbit_yaw)


func combat_aim(point: Vector2, height: float) -> Vector3:
	var direction := _forward()
	if camera.projection != Camera3D.PROJECTION_PERSPECTIVE:
		return direction
	var camera_origin := camera.position
	var far_point := camera_origin + direction * 34.0
	var sight := _clip_segment(camera_origin, far_point, 0.0)
	var muzzle := map_point(point, height + 0.99)
	var offset := sight - muzzle
	# A wall beside the lens must not reverse the shot towards the operator.
	return offset.normalized() if offset.dot(direction) > 0.55 else direction


func _update_shoulder_camera(follow_id: int, delta: float) -> void:
	var actor: NetworkOperator = game.actors.get(follow_id)
	var aboard: bool = game.phase == "deployment" and (actor == null or actor.deployment_state == "aboard")
	var airborne := actor != null and actor.deployment_state in ["freefall", "parachute"]
	var aerial_view := smoothstep(0.0, 27.0, actor.altitude) if airborne else 0.0
	var focal: Vector3 = dropship.position
	if actor != null and not aboard:
		var eye_height := lerpf(1.32, 2.45, aerial_view) if actor.deployment_state == "parachute" else 1.32
		focal = map_point(actor.position, actor.ground_height + actor.altitude * NetworkOperator.DEPLOYMENT_METERS_PER_UNIT + eye_height)
	if following != follow_id or camera.projection != Camera3D.PROJECTION_PERSPECTIVE or camera_target.distance_to(focal) > 5.0:
		camera_target = focal
	else:
		camera_target = camera_target.lerp(focal, 1.0 - exp(-delta * 21.0))
	following = follow_id
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	var aiming: bool = Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) and not game._blocks_combat_input()
	var target_fov := 58.0 if aiming else 72.0
	if airborne:
		var visual: Node3D = actor_nodes.get(follow_id)
		var stage_age := float(visual.get_meta("flight_age", 0.0)) if visual != null else 0.0
		if actor.deployment_state == "freefall":
			target_fov = lerpf(72.0, 84.0, smoothstep(0.05, 0.65, stage_age))
		else:
			target_fov = 73.0 + 10.0 * exp(-stage_age * 3.2)
	camera.fov = lerpf(camera.fov, target_fov, minf(delta * 12.0, 1.0))
	var direction := _forward()
	var side := Vector3.RIGHT.rotated(Vector3.UP, orbit_yaw)
	if aboard:
		var course: Vector2 = game.dropship_to - game.dropship_from
		var forward := map_point(course.normalized())
		direction = (forward + Vector3.DOWN * 0.46).normalized()
		side = direction.cross(Vector3.UP).normalized() * 10.0
	elif airborne:
		var downward_pitch := clampf(orbit_pitch - 0.55, -1.05, -0.36)
		var heading := Vector3.FORWARD.rotated(Vector3.RIGHT, downward_pitch).rotated(Vector3.UP, orbit_yaw)
		direction = direction.slerp(heading, aerial_view)
	var ground_distance := 2.40 if aiming else 3.40
	var distance := 15.0 if aboard else lerpf(ground_distance, 8.2, aerial_view)
	var shoulder_offset := side * (lerpf(0.65, 0.30, aerial_view) * shoulder_side)
	var arm := camera_target - direction * distance
	camera.position = _clip_segment(camera_target, arm + shoulder_offset, 0.13)
	if not aboard and camera.position.distance_to(camera_target) < 1.15:
		var alternate := _clip_segment(camera_target, arm - shoulder_offset, 0.13)
		if alternate.distance_squared_to(camera_target) > camera.position.distance_squared_to(camera_target):
			camera.position = alternate
		if camera.position.distance_to(camera_target) < 1.18 and actor_nodes.has(follow_id):
			actor_nodes[follow_id].hide()
	var look_target := camera.position + direction
	if aboard and camera.position.distance_squared_to(camera_target) > 0.01:
		look_target = camera_target
	elif airborne and aerial_view > 0.01 and camera.position.distance_squared_to(camera_target) > 0.01:
		var ahead := Vector3.FORWARD.rotated(Vector3.UP, orbit_yaw) * 2.9
		look_target = look_target.lerp(camera_target + ahead - Vector3.UP * 0.60, aerial_view)
	camera.look_at(look_target, Vector3.UP)
	for wall_group: Dictionary in wall_occluders:
		for part: MeshInstance3D in wall_group.parts:
			part.visible = true


func _clip_segment(start: Vector3, end: Vector3, padding: float) -> Vector3:
	var closest := end
	var distance := start.distance_squared_to(end)
	for bounds: AABB in camera_obstacles:
		var intersection: Variant = bounds.grow(padding).intersects_segment(start, end)
		if intersection != null and start.distance_squared_to(intersection) < distance:
			closest = intersection
			distance = start.distance_squared_to(closest)
	if game.blackout_door_locked:
		var door_hit: Variant = blackout_bounds.grow(padding).intersects_segment(start, end)
		if door_hit != null and start.distance_squared_to(door_hit) < distance:
			closest = door_hit
	return closest


func _update_wall_cutaways(target: Vector3) -> void:
	if OS.has_feature("web"):
		if elapsed < next_cutaway_update:
			return
		next_cutaway_update = elapsed + 1.0 / 30.0
	var eye := camera.global_position
	if eye == last_cutaway_eye and target == last_cutaway_target:
		return
	last_cutaway_eye = eye
	last_cutaway_target = target
	for wall_group: Dictionary in wall_occluders:
		if not wall_group.has("inverse"):
			var blocker: MeshInstance3D = wall_group.blocker
			wall_group.inverse = blocker.global_transform.affine_inverse()
			wall_group.bounds = blocker.get_aabb()
		var inverse: Transform3D = wall_group.inverse
		var bounds: AABB = wall_group.bounds
		var is_blocking := bounds.intersects_segment(inverse * eye, inverse * target) != null
		if wall_group.get("blocking", null) != is_blocking:
			wall_group.blocking = is_blocking
			for part: MeshInstance3D in wall_group.parts:
				part.visible = not is_blocking


func create_camera() -> Camera3D:
	camera = Camera3D.new()
	camera.name = "TACTICAL_ORTHOGRAPHIC_CAMERA"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.size = 22.5
	camera.far = 150.0
	camera.near = 0.08
	camera.current = true
	camera.position = Vector3(-18.0, 25.0, 9.0)
	add_child(camera)
	camera.look_at(Vector3(-18.0, 0.5, -13.0), Vector3.UP)
	return camera


func create_auxiliary_lights() -> void:
	for light_data: Dictionary in [
		{"position": Vector3(-19.0, 3.6, -13.0), "color": Color("d48c56"), "energy": 2.4, "range": 11.0},
		{"position": Vector3(-11.0, 3.0, -15.0), "color": Color("71998e"), "energy": 1.1, "range": 8.0},
		{"position": Vector3(-23.0, 3.2, -8.0), "color": Color("d2b37e"), "energy": 0.85, "range": 7.0}
	]:
		var light := OmniLight3D.new()
		light.position = light_data.position
		light.light_color = light_data.color
		light.light_energy = light_data.energy
		light.omni_range = light_data.range
		light.shadow_enabled = false
		add_child(light)
		factory_lights.append(light)
