extends Node3D
class_name ParachuteVisual

const CELLS := 12
const STANDARD := Color("ded9c6")
const SIGNAL := Color("425b57")
const SIGNAL_TRIM := Color("78baa9")
const OPENING_DURATION := 1.15

const FABRIC := preload("res://scripts/parachute_fabric.gdshader")

var cloth: Array[ShaderMaterial] = []
var current_id := ""
var descent_time := 0.0
var steering_load := 0.0


func update_descent(steering: float, delta: float) -> void:
	descent_time += delta
	var lift := smoothstep(0.0, 0.38, descent_time)
	var opening := smoothstep(0.13, OPENING_DURATION, descent_time)
	var snap := sin(PI * clampf((descent_time - 0.27) / 0.65, 0.0, 1.0))
	steering_load = lerpf(steering_load, clampf(steering, -1.0, 1.0), 1.0 - exp(-delta * 3.5))
	var bank := steering_load * 0.19 + sin(descent_time * 2.8) * 0.032
	rotation.x = lerpf(rotation.x, cos(descent_time * 2.1) * 0.08 * opening - snap * 0.19, 1.0 - exp(-delta * 5.0))
	for material in cloth:
		material.set_shader_parameter("flight_time", descent_time)
		material.set_shader_parameter("tension_wave", opening * (0.075 + absf(steering_load) * 0.09) + snap * 0.16)
	rotation.z = lerpf(rotation.z, bank * opening, 1.0 - exp(-delta * 9.0))
	scale = Vector3(lerpf(0.18, 1.0, opening), lerpf(0.31, 1.0, lift), lerpf(0.22, 1.0, opening))
	var anchor := Vector3(0.0, 1.4, 0.0)
	position = anchor - (transform.basis * anchor)


func reset_descent() -> void:
	descent_time = 0.0
	steering_load = 0.0
	rotation = Vector3.ZERO
	scale = Vector3.ONE
	position = Vector3.ZERO


func _ready() -> void:
	for index in 2:
		var material := ShaderMaterial.new()
		material.shader = FABRIC
		cloth.append(material)
	_build_canopy()
	_build_lines()
	set_cosmetic("standard_parachute")


func set_cosmetic(item_id: String) -> void:
	if current_id == item_id or cloth.is_empty():
		return
	current_id = item_id
	var signal_style := item_id == "ghost_signal_parachute"
	cloth[0].set_shader_parameter("fabric_color", SIGNAL if signal_style else STANDARD)
	cloth[1].set_shader_parameter("fabric_color", SIGNAL_TRIM if signal_style else STANDARD.darkened(0.23))


func _build_canopy() -> void:
	for stripe in 2:
		var surface := SurfaceTool.new()
		surface.begin(Mesh.PRIMITIVE_TRIANGLES)
		for cell in CELLS:
			var accent := cell in [1, CELLS - 2]
			if accent != (stripe == 1):
				continue
			var left := float(cell) / CELLS * 2.0 - 1.0
			var right := float(cell + 1) / CELLS * 2.0 - 1.0
			for rib in 4:
				var front := float(rib) / 4.0
				var back := float(rib + 1) / 4.0
				var a := _fabric_point(left, front)
				var b := _fabric_point(right, front)
				var c := _fabric_point(left, back)
				var d := _fabric_point(right, back)
				var points := [
					Vector2(left, front), Vector2(right, front), Vector2(left, back),
					Vector2(right, front), Vector2(right, back), Vector2(left, back)
				]
				var vertices := [a, b, c, b, d, c]
				for index in vertices.size():
					surface.set_uv(Vector2((points[index].x + 1.0) * 0.5, points[index].y))
					surface.add_vertex(vertices[index])
		surface.generate_normals()
		var shell := MeshInstance3D.new()
		shell.mesh = surface.commit()
		shell.material_override = cloth[stripe]
		add_child(shell)


func _fabric_point(span: float, chord: float) -> Vector3:
	return Vector3(
		span * 1.95,
		2.88 + 0.40 * (1.0 - span * span) + sin(chord * PI) * 0.27,
		(chord - 0.5) * 1.28 + absf(span) * 0.25
	)


func _build_lines() -> void:
	var material := StandardMaterial3D.new()
	material.albedo_color = Color("a6ada2")
	for side: float in [-1.0, 1.0]:
		var harness := Vector3(side * 0.22, 1.40, 0)
		for attachment: Vector2 in [Vector2(0.82, 0.12), Vector2(0.96, 0.50), Vector2(0.82, 0.88)]:
			var endpoint := _fabric_point(side * attachment.x, attachment.y)
			var line := MeshInstance3D.new()
			var cable := CylinderMesh.new()
			cable.top_radius = 0.012
			cable.bottom_radius = 0.012
			cable.radial_segments = 5
			cable.height = harness.distance_to(endpoint)
			line.mesh = cable
			line.material_override = material
			line.position = (harness + endpoint) * 0.5
			line.quaternion = Quaternion(Vector3.UP, (endpoint - harness).normalized())
			add_child(line)
