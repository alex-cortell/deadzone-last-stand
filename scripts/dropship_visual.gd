extends Node3D
## Shared exterior for the Bastion hangar and the deployment flyover.

const MODEL := preload("res://assets/quaternius/flight/Spaceship_FinnTheFrog.gltf")
const LIVERY := preload("res://assets/quaternius/flight/dropship_09_livery.png")


func _ready() -> void:
	var model := MODEL.instantiate() as Node3D
	model.rotation.y = PI
	var hull := model.find_child("Spaceship_FinnTheFrog", true, false) as MeshInstance3D
	if hull != null:
		var paint := hull.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
		paint.albedo_texture = LIVERY
		paint.metallic = 0.32
		paint.roughness = 0.56
		hull.set_surface_override_material(0, paint)
	add_child(model)


func bank_in_flight(route_time: float) -> void:
	rotation.x = deg_to_rad(-2.0 + sin(route_time * 0.8) * 2.5)
	rotation.z = deg_to_rad(sin(route_time * 0.92) * 6.0)
