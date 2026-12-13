extends Node2D
class_name IronDistrict

const BOUNDS := Rect2(-1200, -900, 2400, 1800)
const CONCRETE := preload("res://assets/iron_district/concrete_floor_diff_1k.jpg")
const METAL := preload("res://assets/iron_district/metal_plate_diff_1k.jpg")
const LAYOUT := preload("res://assets/iron_district/district_layout.svg")
const FONT := preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
const BLACKOUT_DOOR := Rect2(-900, -260, 120, 24)
const GENERATOR := Vector2(-850, -340)
const UTILITY_VEHICLE := Rect2(255.0, 33.0, 90.0, 167.0)

# Openings are intentional: the same geometry blocks movement and gunfire on the server.
const WALLS := [
	Rect2(-1200, -900, 2400, 24), Rect2(-1200, 876, 2400, 24),
	Rect2(-1200, -900, 24, 1800), Rect2(1176, -900, 24, 1800),
	# Factory
	Rect2(-1060, -760, 700, 24), Rect2(-1060, -760, 24, 240),
	Rect2(-1060, -420, 24, 184), Rect2(-384, -760, 24, 190),
	Rect2(-384, -470, 24, 234), Rect2(-1060, -260, 160, 24),
	Rect2(-780, -260, 240, 24), Rect2(-420, -260, 60, 24),
	Rect2(-1060, -550, 210, 20), Rect2(-700, -550, 170, 20),
	# Substation
	Rect2(300, -760, 700, 24), Rect2(300, -760, 24, 170),
	Rect2(300, -490, 24, 280), Rect2(976, -760, 24, 215),
	Rect2(976, -445, 24, 235), Rect2(300, -234, 180, 24),
	Rect2(600, -234, 400, 24),
	# Warehouse
	Rect2(-980, 220, 210, 24), Rect2(-650, 220, 300, 24),
	Rect2(-980, 220, 24, 180), Rect2(-980, 500, 24, 210),
	Rect2(-374, 220, 24, 160), Rect2(-374, 480, 24, 230),
	Rect2(-980, 686, 260, 24), Rect2(-600, 686, 250, 24),
	# Offices
	Rect2(280, 240, 170, 24), Rect2(570, 240, 380, 24),
	Rect2(280, 240, 24, 170), Rect2(280, 510, 24, 200),
	Rect2(926, 240, 24, 210), Rect2(926, 550, 24, 160),
	Rect2(280, 686, 270, 24), Rect2(670, 686, 280, 24),
	Rect2(700, 400, 20, 170),
]

const COVER := [
	Rect2(-1110, -60, 140, 55), Rect2(890, 45, 150, 55),
	Rect2(-240, -760, 150, 55), Rect2(30, 620, 150, 55),
	Rect2(-990, -680, 120, 55), Rect2(-480, -680, 65, 75),
	Rect2(400, -680, 100, 65), Rect2(800, -680, 100, 65),
	Rect2(-900, 590, 120, 55), Rect2(-500, 600, 95, 55),
	Rect2(760, 590, 115, 55),
]

const NAVIGATION_OBSTACLES := WALLS + COVER + [UTILITY_VEHICLE]

const REGIONS := [
	{"name": "FABRICA / 01", "rect": Rect2(-1060, -760, 700, 524)},
	{"name": "SUBESTACION / 02", "rect": Rect2(300, -760, 700, 550)},
	{"name": "ALMACEN / 03", "rect": Rect2(-980, 220, 630, 490)},
	{"name": "OFICINAS / 04", "rect": Rect2(280, 240, 670, 470)},
]

var blackout_active := false
var door_locked := false
var door_collider: CollisionShape2D


func _ready() -> void:
	var body := StaticBody2D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	for rect: Rect2 in NAVIGATION_OBSTACLES:
		var collider := CollisionShape2D.new()
		var shape := RectangleShape2D.new()
		shape.size = rect.size
		collider.shape = shape
		collider.position = rect.get_center()
		body.add_child(collider)
	door_collider = CollisionShape2D.new()
	var door_shape := RectangleShape2D.new()
	door_shape.size = BLACKOUT_DOOR.size
	door_collider.shape = door_shape
	door_collider.position = BLACKOUT_DOOR.get_center()
	door_collider.disabled = true
	body.add_child(door_collider)


func set_blackout(active: bool, locked: bool) -> void:
	if blackout_active == active and door_locked == locked:
		return
	blackout_active = active
	door_locked = locked
	door_collider.set_deferred("disabled", not locked)
	queue_redraw()


static func region_at(point: Vector2) -> String:
	for region: Dictionary in REGIONS:
		if region.rect.has_point(point):
			return region.name
	return "VIAL INDUSTRIAL"


func _draw() -> void:
	draw_texture_rect(CONCRETE, BOUNDS, false, Color("56615a"))
	draw_texture_rect(LAYOUT, BOUNDS, false)
	if blackout_active:
		draw_rect(REGIONS[0].rect, Color(0.02, 0.02, 0.02, 0.48))
		draw_circle(GENERATOR, 36.0, Color(0.65, 0.14, 0.06, 0.2))
	draw_circle(GENERATOR, 11.0, Color("d77956") if blackout_active else Color("94a68c"))
	draw_arc(GENERATOR, 17.0, 0.0, TAU, 24, Color("e1d7bc"), 2.0)
	for region: Dictionary in REGIONS:
		var area: Rect2 = region.rect
		draw_string(FONT, area.position + Vector2(30, 55), region.name, HORIZONTAL_ALIGNMENT_LEFT, -1, 25, Color(0.82, 0.79, 0.64, 0.6))
	for rect: Rect2 in WALLS:
		draw_rect(Rect2(rect.position + Vector2(7, 9), rect.size), Color(0, 0, 0, 0.35))
		draw_rect(rect, Color("4a5650"))
		draw_rect(rect.grow(-4.0), Color("35403b"))
		draw_line(rect.position + Vector2(4, 4), Vector2(rect.end.x - 4, rect.position.y + 4), Color("728076"), 2.0)
	for rect: Rect2 in COVER:
		draw_rect(Rect2(rect.position + Vector2(6, 8), rect.size), Color(0, 0, 0, 0.35))
		draw_texture_rect(METAL, rect, false, Color("879489"))
		draw_rect(rect, Color("a3a99a"), false, 2.0)
	if door_locked:
		draw_rect(BLACKOUT_DOOR, Color("704a3b"))
		draw_rect(BLACKOUT_DOOR.grow(-4.0), Color("302b28"))
		draw_line(BLACKOUT_DOOR.position + Vector2(8, 6), Vector2(BLACKOUT_DOOR.end.x - 8, BLACKOUT_DOOR.position.y + 6), Color("dc936d"), 2.0)
