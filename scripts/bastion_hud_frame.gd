extends Control


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	resized.connect(queue_redraw)


func _draw() -> void:
	var bounds := get_viewport_rect().size
	var dark := Color(0.032, 0.045, 0.041, 0.92)
	var line := Color(0.78, 0.68, 0.50, 0.32)
	draw_rect(Rect2(0, 0, bounds.x, 86), dark)
	draw_line(Vector2(36, 86), Vector2(bounds.x - 36, 86), line)
	draw_colored_polygon(PackedVector2Array([
		Vector2(0, 112), Vector2(246, 112), Vector2(213, 383), Vector2(0, 383)
	]), Color(0.032, 0.045, 0.041, 0.78))
	draw_colored_polygon(PackedVector2Array([
		Vector2(948, 112), Vector2(bounds.x, 112), Vector2(bounds.x, bounds.y - 99), Vector2(928, bounds.y - 99)
	]), Color(0.032, 0.045, 0.041, 0.89))
	draw_line(Vector2(948, 112), Vector2(928, bounds.y - 99), line)
	draw_rect(Rect2(0, bounds.y - 98, bounds.x, 98), dark)
	draw_line(Vector2(36, bounds.y - 98), Vector2(bounds.x - 36, bounds.y - 98), line)
