extends Node2D
class_name SmokeCloudLayer

var clouds: Array[Dictionary] = []


func set_clouds(value: Array[Dictionary]) -> void:
	clouds = value.duplicate(true)
	queue_redraw()


func _draw() -> void:
	for cloud: Dictionary in clouds:
		var remaining := clampf(float(cloud.get("remaining", 0.0)) / 5.0, 0.0, 1.0)
		var center: Vector2 = cloud.get("position", Vector2.ZERO)
		var alpha := 0.55 * remaining
		for index in 7:
			var angle := TAU * float(index) / 7.0
			var offset := Vector2(cos(angle), sin(angle)) * (20.0 + index * 2.5)
			var puff := center + offset
			draw_colored_polygon(PackedVector2Array([
				puff + Vector2(-17, -4), puff + Vector2(-11, -16),
				puff + Vector2(6, -19), puff + Vector2(18, -7),
				puff + Vector2(15, 9), puff + Vector2(1, 17),
				puff + Vector2(-13, 12)
			]), Color(0.58, 0.62, 0.57, alpha))
		draw_colored_polygon(PackedVector2Array([
			center + Vector2(-28, 4), center + Vector2(-20, -17),
			center + Vector2(-2, -24), center + Vector2(21, -17),
			center + Vector2(30, 2), center + Vector2(20, 20),
			center + Vector2(-5, 25), center + Vector2(-23, 16)
		]), Color(0.5, 0.55, 0.5, alpha * 0.85))
