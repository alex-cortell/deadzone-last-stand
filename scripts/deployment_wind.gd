extends MeshInstance3D

var wind := ShaderMaterial.new()
var travel := 0.0


func _ready() -> void:
	var stream := SurfaceTool.new()
	stream.begin(Mesh.PRIMITIVE_TRIANGLES)
	for index in 26:
		var ratio := float(index) / 26.0
		var angle := index * 2.39996
		var radial := Vector3(cos(angle), 0.0, sin(angle))
		var base := radial * (1.15 + fmod(index * 0.71, 2.1))
		var edge := radial.cross(Vector3.UP) * (0.018 + fmod(ratio * 0.22, 0.018))
		var tip := Vector3.UP * (0.35 + fmod(ratio * 9.0, 1.25))
		var corners := [base - edge, base + edge, base - edge + tip, base + edge + tip]
		for vertex in [0, 1, 2, 1, 3, 2]:
			stream.set_uv(Vector2(vertex % 2, 1.0 if vertex >= 2 else 0.0))
			stream.set_uv2(Vector2(ratio, 0))
			stream.add_vertex(corners[vertex])
	mesh = stream.commit()
	custom_aabb = AABB(Vector3(-4, -4, -4), Vector3(8, 10, 8))
	wind.shader = preload("res://scripts/deployment_wind.gdshader")
	material_override = wind
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


func update_flow(delta: float, intensity: float, glide: float) -> void:
	travel = fposmod(travel + delta * lerpf(1.85, 0.66, glide), 1.0)
	wind.set_shader_parameter("elapsed", travel)
	wind.set_shader_parameter("strength", intensity)
	wind.set_shader_parameter("glide", glide)
