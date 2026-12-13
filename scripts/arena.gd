extends Node2D
class_name TrainingArena

const CONCRETE := preload("res://assets/iron_district/concrete_floor_diff_1k.jpg")
const YARD_LAYOUT := preload("res://assets/iron_district/yard_layout.svg")
const BOUNDS := Rect2(-900, -600, 1800, 1200)
const OBSTACLES := [
	Rect2(-900, -600, 1800, 24), Rect2(-900, 576, 1800, 24),
	Rect2(-900, -600, 24, 1200), Rect2(876, -600, 24, 1200),
	Rect2(-480, -250, 210, 35), Rect2(-480, -250, 35, 155),
	Rect2(220, -410, 250, 38), Rect2(432, -410, 38, 180),
	Rect2(-100, 145, 210, 34), Rect2(-100, 145, 34, 130),
	Rect2(440, 235, 180, 34), Rect2(-650, 310, 150, 34),
	Rect2(65, -175, 70, 55), Rect2(-300, 330, 75, 55)
]


func _ready() -> void:
	for rect: Rect2 in OBSTACLES:
		var body := StaticBody2D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		body.position = rect.get_center()
		var collider := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		collider.shape = shape
		body.add_child(collider)
		add_child(body)


func _draw() -> void:
	draw_texture_rect(CONCRETE, BOUNDS, false, Color("56615a"))
	draw_texture_rect(YARD_LAYOUT, BOUNDS, false)
	for rect: Rect2 in OBSTACLES:
		draw_rect(Rect2(rect.position + Vector2(7, 9), rect.size), Color(0, 0, 0, 0.3))
		draw_rect(rect, Color("4a5650"))
		draw_rect(rect.grow(-5.0), Color("35403b"))
		draw_line(rect.position + Vector2(4, 4), Vector2(rect.end.x - 4, rect.position.y + 4), Color("728076"), 2.0)
