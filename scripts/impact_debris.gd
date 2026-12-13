extends Node3D
## Short-lived client physics. This layer never participates in authoritative traces.

const PHYSICS := preload("res://scripts/royale_physics.gd")
const DEBRIS_WORLD_LAYER := 1 << 8
const MAX_FRAGMENTS := 24
const LIFETIME := 1.65

var fragments := 0
var chip_meshes: Array[PrismMesh] = []
var chip_shapes: Array[ConvexPolygonShape3D] = []
var chip_material := StandardMaterial3D.new()
var friction := PhysicsMaterial.new()


func _ready() -> void:
	var sizes := [Vector3(0.083, 0.049, 0.056), Vector3(0.056, 0.069, 0.042), Vector3(0.048, 0.033, 0.077)]
	for index in sizes.size():
		var mesh := PrismMesh.new()
		mesh.size = sizes[index]
		mesh.left_to_right = 0.18 + 0.31 * index
		chip_meshes.append(mesh)
		chip_shapes.append(mesh.create_convex_shape())
	chip_material.albedo_color = Color("918473")
	chip_material.roughness = 0.96
	friction.friction = 0.68
	friction.bounce = 0.23
	var surfaces := StaticBody3D.new()
	surfaces.collision_layer = DEBRIS_WORLD_LAYER
	surfaces.collision_mask = 0
	add_child(surfaces)
	var bounds := IronDistrict.BOUNDS
	_add_surface(surfaces, PHYSICS.map_point(bounds.get_center(), -0.25),
		Vector3(bounds.size.x * PHYSICS.SCALE, 0.5, bounds.size.y * PHYSICS.SCALE))
	for obstacle: AABB in PHYSICS.obstacle_bounds(false):
		_add_surface(surfaces, obstacle.get_center(), obstacle.size)
	_add_surface(surfaces, PHYSICS.LOADING_RAMP_POSITION, PHYSICS.LOADING_RAMP_SIZE, PHYSICS.LOADING_RAMP_ANGLE)


func scatter(point: Vector3, normal: Vector3) -> void:
	if normal.length_squared() < 0.5:
		return
	var outward := normal.normalized()
	for index in mini(3, MAX_FRAGMENTS - fragments):
		var body := RigidBody3D.new()
		body.mass = 0.055
		body.collision_layer = 0
		body.collision_mask = DEBRIS_WORLD_LAYER
		body.continuous_cd = true
		body.physics_material_override = friction
		body.position = point + outward * (0.09 + 0.02 * index)
		var collision := CollisionShape3D.new()
		collision.shape = chip_shapes[index]
		body.add_child(collision)
		var mesh := MeshInstance3D.new()
		mesh.mesh = chip_meshes[index]
		mesh.material_override = chip_material
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		body.add_child(mesh)
		add_child(body)
		fragments += 1
		var variation := Vector3(randf_range(-0.65, 0.65), randf_range(0.5, 1.3), randf_range(-0.65, 0.65))
		body.linear_velocity = outward * randf_range(1.0, 3.2) + variation
		body.angular_velocity = Vector3(randf_range(-14.0, 14.0), randf_range(-14.0, 14.0), randf_range(-14.0, 14.0))
		var lifetime := Timer.new()
		lifetime.one_shot = true
		lifetime.wait_time = LIFETIME
		lifetime.autostart = true
		body.add_child(lifetime)
		lifetime.timeout.connect(_remove_fragment.bind(body))


func _remove_fragment(body: RigidBody3D) -> void:
	fragments -= 1
	body.queue_free()


func _add_surface(parent: StaticBody3D, center: Vector3, size: Vector3, pitch := 0.0) -> void:
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = size
	collision.shape = shape
	collision.position = center
	collision.rotation.x = pitch
	parent.add_child(collision)
