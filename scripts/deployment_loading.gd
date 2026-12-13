extends Control
## Briefing shown for the server's pre-flight countdown.

const FONT := preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
const INK := Color("f0eddd")
const MUTED := Color("aabdb6")
const AMBER := Color("ffbf70")
const GRID := Color("34504b")

var remaining := 0.0
var progress := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	resized.connect(queue_redraw)
	hide()


func update_countdown(active: bool, seconds: float, duration: float) -> void:
	visible = active
	if active:
		remaining = seconds
		progress = clampf(1.0 - seconds / duration, 0.0, 1.0)
		queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("101917"))
	var scale_factor := minf(size.x / 1280.0, size.y / 720.0)
	if scale_factor <= 0.0:
		return
	var origin := (size - Vector2(1280, 720) * scale_factor) * 0.5
	draw_set_transform(origin, 0.0, Vector2.ONE * scale_factor)
	draw_polygon(PackedVector2Array([Vector2.ZERO, Vector2(1280, 0),
		Vector2(1280, 720), Vector2(0, 720)]),
		PackedColorArray([Color("111916"), Color("233833"), Color("13221f"), Color("101917")]))

	draw_rect(Rect2(54, 53, 6, 18), AMBER)
	_write(Vector2(71, 69), "DEADZONE / LAST STAND", 21, INK)
	_write(Vector2(1072, 69), "BATTLE ROYALE 3D", 21, MUTED)
	draw_line(Vector2(54, 91), Vector2(1226, 91), GRID)

	_write(Vector2(54, 218), "DROPSHIP-09  /  PREPARANDO DESPLIEGUE", 22, AMBER)
	_write(Vector2(50, 312), "IRON DISTRICT", 92, INK)
	draw_line(Vector2(54, 345), Vector2(510, 345), GRID)
	_key_hint(Vector2(54, 378), "ESPACIO", "Saltar del avión")
	_key_hint(Vector2(54, 425), "F", "Abrir el paracaídas en caída libre")

	_write(Vector2(54, 590), "EMBARQUE EN %02d S" % ceili(remaining), 24, AMBER)
	draw_rect(Rect2(54, 611, 1172, 6), GRID)
	draw_rect(Rect2(54, 611, 1172 * progress, 6), AMBER)
	_write(Vector2(54, 648), "ESC  VOLVER A THE BASTION", 18, MUTED)
	_draw_district(Rect2(650, 144, 576, 405))


func _draw_district(frame: Rect2) -> void:
	draw_rect(frame, Color("152723"))
	draw_rect(frame, GRID, false)
	for x in range(1, 12):
		var grid_x := frame.position.x + frame.size.x * x / 12.0
		draw_line(Vector2(grid_x, frame.position.y), Vector2(grid_x, frame.end.y), GRID.darkened(0.38))
	for y in range(1, 9):
		var grid_y := frame.position.y + frame.size.y * y / 9.0
		draw_line(Vector2(frame.position.x, grid_y), Vector2(frame.end.x, grid_y), GRID.darkened(0.38))

	draw_rect(_project(frame, Rect2(-1200, -108, 2400, 216)), Color("2a3d37"))
	draw_dashed_line(Vector2(frame.position.x, frame.get_center().y),
		Vector2(frame.end.x, frame.get_center().y), Color("607269"), 1.0, 8.0)
	for region: Dictionary in IronDistrict.REGIONS:
		var footprint := _project(frame, region.rect)
		draw_rect(footprint, Color("29423b"))
		draw_rect(footprint, Color("627a6f"), false)
	for wall: Rect2 in IronDistrict.WALLS:
		draw_rect(_project(frame, wall), Color("6b8579"))
	for cover: Rect2 in IronDistrict.COVER:
		draw_rect(_project(frame, cover), Color("526c62"))

	for region: Dictionary in IronDistrict.REGIONS:
		var center := _project(frame, region.rect).get_center()
		var label: String = region.name.get_slice(" /", 0)
		label = label.replace("FABRICA", "FÁBRICA").replace("SUBESTACION", "SUBESTACIÓN").replace("ALMACEN", "ALMACÉN")
		var label_width := FONT.get_string_size(label, HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x
		draw_rect(Rect2(center.x - label_width * 0.5 - 8, center.y - 13, label_width + 16, 25), Color("132522"))
		_write(center + Vector2(-label_width * 0.5, 6), label, 17, INK)

	for corner in [frame.position, frame.end]:
		var inward := 1.0 if corner == frame.position else -1.0
		draw_line(corner, corner + Vector2(24, 0) * inward, AMBER, 2.0)
		draw_line(corner, corner + Vector2(0, 24) * inward, AMBER, 2.0)
	_write(frame.position + Vector2(14, -12), "MAPA DEL SECTOR", 18, MUTED)
	_write(Vector2(frame.end.x - 16, frame.position.y - 12), "N", 18, AMBER)


func _project(frame: Rect2, world_rect: Rect2) -> Rect2:
	var factor := frame.size / IronDistrict.BOUNDS.size
	return Rect2(frame.position + (world_rect.position - IronDistrict.BOUNDS.position) * factor,
		world_rect.size * factor)


func _key_hint(at: Vector2, key: String, description: String) -> void:
	var badge := Rect2(at, Vector2(82, 31))
	draw_rect(badge, Color("21332e"))
	draw_rect(badge, GRID, false)
	var width := FONT.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
	_write(at + Vector2((badge.size.x - width) * 0.5, 22), key, 19, INK)
	_write(at + Vector2(97, 23), description, 23, MUTED)


func _write(at: Vector2, value: String, font_size: int, color: Color) -> void:
	draw_string(FONT, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, color)
