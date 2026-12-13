extends RefCounted
class_name WorldMaterialLibrary

const MATERIAL_SETS := {
	"factory_wall": {"root": "res://assets/polyhaven/factory_wall/factory_wall"},
	"concrete_floor": {
		"root": "res://assets/polyhaven/concrete_floor/concrete_floor",
		"albedo": "res://assets/iron_district/concrete_floor_diff_1k.jpg",
	},
	"asphalt": {
		"root": "res://assets/polyhaven/asphalt_01/asphalt_01",
	},
	"brick": {
		"root": "res://assets/polyhaven/modular_factory_facade/textures/modular_factory_facade_brick",
	},
	"doors": {
		"root": "res://assets/polyhaven/modular_factory_facade/textures/modular_factory_facade_doors",
	},
	"garage": {
		"root": "res://assets/polyhaven/modular_factory_facade/textures/modular_factory_facade_garage",
	},
	"trim": {
		"root": "res://assets/polyhaven/modular_factory_facade/textures/modular_factory_facade_trim_01",
	},
	"windows": {
		"root": "res://assets/polyhaven/modular_factory_facade/textures/modular_factory_facade_windows",
	},
	"storage_cart": {
		"root": "res://assets/polyhaven/industrial_storage_cart/textures/industrial_storage_cart",
	},
	"ammo_box": {
		"root": "res://assets/polyhaven/ammo_box/textures/ammo_box",
	},
}


static func create_material(
	material_id: String, tint: Color = Color.WHITE, is_glass: bool = false
) -> StandardMaterial3D:
	assert(MATERIAL_SETS.has(material_id), "Unknown world material: %s" % material_id)
	var texture_root: String = MATERIAL_SETS[material_id].root
	var suffix := "_1k.jpg"
	var albedo_path: String = MATERIAL_SETS[material_id].get("albedo", "%s_diff%s" % [texture_root, suffix])
	var albedo := load(albedo_path) as Texture2D
	var normal := load("%s_nor_gl%s" % [texture_root, suffix]) as Texture2D
	var arm := load("%s_arm%s" % [texture_root, suffix]) as Texture2D
	assert(albedo != null and normal != null and arm != null, "Incomplete PBR texture set: %s" % material_id)

	var material := StandardMaterial3D.new()
	material.albedo_color = tint
	material.albedo_texture = albedo
	material.normal_enabled = true
	material.normal_texture = normal
	material.normal_scale = 0.82
	material.roughness = 1.0
	material.roughness_texture = arm
	material.roughness_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_GREEN
	material.metallic = 1.0
	material.metallic_texture = arm
	material.metallic_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_BLUE
	material.ao_enabled = true
	material.ao_texture = arm
	material.ao_texture_channel = BaseMaterial3D.TEXTURE_CHANNEL_RED
	material.ao_light_affect = 0.55
	material.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if is_glass:
		material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		material.albedo_color.a = 0.48
		material.roughness = 0.22
		material.metallic = 0.08
	return material
