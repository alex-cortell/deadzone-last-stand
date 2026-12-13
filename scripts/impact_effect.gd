extends Node3D
## Short local effects. Server hit and normal are the only inputs used to place the impact.

const PALETTE := {
	"concrete": Color("c2ae91"), "ground": Color("ada17e"), "metal": Color("ffc479"),
	"shield": Color("60c5ff"), "operator": Color("e1ca8c")
}

var flash: OmniLight3D
var dust: CPUParticles3D
var flare: MeshInstance3D
var glint: MeshInstance3D
var flash_time := 0.0


func _ready() -> void:
	flash = OmniLight3D.new()
	flash.light_color = Color("ffc087")
	flash.omni_range = 2.8
	flash.shadow_enabled = false
	flash.hide()
	add_child(flash)
	flare = MeshInstance3D.new()
	var halo := QuadMesh.new()
	halo.size = Vector2(0.35, 0.35)
	var light_material := _sprite_material()
	light_material.albedo_color = Color("ffc984")
	light_material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	halo.material = light_material
	flare.mesh = halo
	flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	flash.add_child(flare)
	glint = MeshInstance3D.new()
	var contact := QuadMesh.new()
	contact.size = Vector2(0.18, 0.18)
	contact.material = _sprite_material()
	contact.material.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	glint.mesh = contact
	glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	glint.hide()
	add_child(glint)
	dust = CPUParticles3D.new()
	dust.emitting = false
	dust.one_shot = true
	dust.amount = 10
	dust.explosiveness = 1.0
	dust.local_coords = false
	var chip := QuadMesh.new()
	chip.size = Vector2(0.064, 0.064)
	chip.material = _sprite_material()
	dust.mesh = chip
	add_child(dust)


func _sprite_material() -> StandardMaterial3D:
	var falloff := Gradient.new()
	falloff.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	falloff.colors = PackedColorArray([Color.WHITE, Color(1, 1, 1, 0.48), Color(1, 1, 1, 0)])
	var texture := GradientTexture2D.new()
	texture.width = 32
	texture.height = 32
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.gradient = falloff
	var material := StandardMaterial3D.new()
	material.albedo_texture = texture
	material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	material.vertex_color_use_as_albedo = true
	return material


func show_event(muzzle: Vector3, point: Vector3, normal: Vector3, surface: String, rifle: bool) -> void:
	flash.position = muzzle
	flash.light_energy = 1.55 if rifle else 0.92
	flare.scale = Vector3.ONE * (1.0 if rifle else 0.62)
	flash_time = 0.055
	flash.show()
	glint.hide()
	if not PALETTE.has(surface):
		return
	var spark := surface in ["metal", "shield"]
	glint.position = point + normal * 0.045
	glint.mesh.material.albedo_color = PALETTE[surface]
	glint.visible = spark
	dust.position = point + normal * 0.024
	dust.direction = normal if normal.length_squared() > 0.01 else Vector3.UP
	dust.color = PALETTE[surface]
	dust.spread = 32.0 if spark else 65.0
	dust.gravity = Vector3.DOWN * (7.2 if spark else 2.2)
	dust.lifetime = 0.24 if spark else 0.46
	dust.initial_velocity_min = 1.0 if spark else 0.32
	dust.initial_velocity_max = 4.2 if spark else 1.8
	dust.scale_amount_min = 0.42
	dust.scale_amount_max = 1.45 if spark else 2.35
	dust.restart()
	dust.emitting = true


func _process(delta: float) -> void:
	if flash.visible:
		flash_time -= delta
		if flash_time <= 0.0:
			flash.hide()
			glint.hide()
