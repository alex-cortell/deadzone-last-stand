extends Control

const FONT := preload("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
const ROYALE_PHYSICS := preload("res://scripts/royale_physics.gd")
const INK := Color("eee9d9")
const MUTED := Color("a5b4aa")
const AMBER := Color("efbc73")
const TEAL := Color("8bddcf")
const PANE := Color(0.055, 0.083, 0.078, 0.92)
const ITEM_NAMES := {"rifle": "RIFLE", "pistol": "PISTOLA", "medkit": "BOTIQUÍN", "armor_plate": "PLACA", "smoke_grenade": "HUMO"}

var map_open := false
var covered := false
var north_up := true
var zoom := 1.0
var pan := Vector2.ZERO
var minimap_zoom := 1.0
var marker: Variant = null
var data: Dictionary
var own: Dictionary
var yaw := 0.0
var prompt := ""
var tactical_frame := Rect2()
var map_center := Vector2.ZERO
var shown_health := -1.0
var shown_armor := -1.0


func set_match_state(snapshot: Dictionary, player: Dictionary, heading: float, interaction: String, delta: float) -> void:
	data = snapshot
	own = player
	yaw = heading
	prompt = interaction
	visible = data.get("phase", "") in ["playing", "deployment"] and not own.is_empty()
	if not visible:
		map_open = false
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		marker = null
		pan = Vector2.ZERO
		shown_health = -1.0
		shown_armor = -1.0
	if visible:
		var health := float(own.get("health", 0.0))
		var armor := float(own.get("armor", 0.0))
		shown_health = health if shown_health < 0.0 else move_toward(shown_health, health, delta * 150.0)
		shown_armor = armor if shown_armor < 0.0 else move_toward(shown_armor, armor, delta * 150.0)
	zoom = clampf(zoom, 1.0, 3.0)
	queue_redraw()


func toggle_map() -> void:
	map_open = not map_open
	mouse_filter = Control.MOUSE_FILTER_STOP if map_open else Control.MOUSE_FILTER_IGNORE
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if not map_open:
		return
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_MIDDLE:
		var map_scale := tactical_frame.size.x / IronDistrict.BOUNDS.size.x * zoom
		var limit := IronDistrict.BOUNDS.size * (1.0 - 1.0 / zoom) * 0.5
		pan = (pan + event.relative / map_scale).clamp(-limit, limit)
		accept_event()
		queue_redraw()
		return
	if not event is InputEventMouseButton or not event.pressed or not tactical_frame.has_point(event.position):
		return
	match event.button_index:
		MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
			zoom = clampf(zoom + (0.25 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -0.25), 1.0, 3.0)
			var limit := IronDistrict.BOUNDS.size * (1.0 - 1.0 / zoom) * 0.5
			pan = pan.clamp(-limit, limit)
		MOUSE_BUTTON_LEFT:
			var map_scale := tactical_frame.size.x / IronDistrict.BOUNDS.size.x * zoom
			marker = IronDistrict.BOUNDS.get_center() + (event.position - map_center) / map_scale
		MOUSE_BUTTON_RIGHT:
			marker = null
	accept_event()
	queue_redraw()


func _write(at: Vector2, value: String, font_size: int, color: Color = INK) -> void:
	draw_string(FONT, at, value, HORIZONTAL_ALIGNMENT_LEFT, -1.0, font_size, color)


func _panel(rect: Rect2, color: Color = PANE) -> void:
	draw_rect(rect, color)
	draw_rect(rect, Color("435951"), false, 1.0)


static func distance_outside_zone(position: Vector2, radius: float) -> float:
	return maxf(0.0, position.length() - radius) * ROYALE_PHYSICS.SCALE


func _draw() -> void:
	if not visible or covered or own.is_empty():
		return
	var small := clampf(size.x * 0.20, 138.0, 230.0)
	var mini := Rect2(size.x - small - 24.0, 62.0, small, small * 0.75)
	var alive := 0
	for player: Dictionary in data.get("players", {}).values():
		alive += int(player.get("alive", false))
	var heading := wrapi(roundi(rad_to_deg(-yaw)), 0, 360)
	var direction: String = ["N", "NE", "E", "SE", "S", "SO", "O", "NO"][roundi(float(heading) / 45.0) % 8]
	var compass := Rect2(size.x * 0.5 - 55.0, 20.0, 110.0, 36.0)
	_panel(compass)
	_write(compass.position + Vector2(16.0, 25.0), "%s   %03d°" % [direction, heading], 20, TEAL)
	_draw_map(mini, false)
	_write(mini.position + Vector2(0, -12), "M  MAPA   N  NORTE   Z  ZOOM", 16, INK)
	var seconds := int(data.get("zone_seconds", 0))
	if data.get("phase") == "playing":
		if own.get("alive", false):
			_panel(Rect2(24, 20, 193, 36))
			_write(Vector2(36, 45), "%02d VIVOS   ·   %02d BAJAS" % [alive, int(own.get("kills", 0))], 18)
		_write(mini.end + Vector2(-small + 3, 25), "ZONA   %02d:%02d" % [floori(seconds / 60.0), seconds % 60], 17, AMBER)
		var position: Vector2 = own.get("position", Vector2.ZERO)
		var distance := distance_outside_zone(position, float(data.get("zone", 0.0)))
		if own.get("alive", false) and distance > 0.0:
			var warning := "FUERA DE ZONA  /  %d m HASTA SEGURIDAD" % ceili(distance)
			var text_size := FONT.get_string_size(warning, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 20)
			var warning_at := Vector2((size.x - text_size.x) * 0.5, 85.0)
			_panel(Rect2(warning_at - Vector2(12, 24), Vector2(text_size.x + 24, 34)), Color(0.22, 0.035, 0.03, 0.94))
			_write(warning_at, warning, 20, INK)
		if data.get("blackout", false):
			_write(mini.end + Vector2(-small + 3, 48), "BLACKOUT   /   FÁBRICA", 17, AMBER)
		if own.get("alive", false):
			_draw_equipment()
	if map_open:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.035, 0.032, 0.86))
		var map_width := minf(size.x - 100.0, (size.y - 156.0) * 4.0 / 3.0)
		var map_size := Vector2(map_width, map_width * 0.75)
		tactical_frame = Rect2((size - map_size) * 0.5, map_size)
		_draw_map(tactical_frame, true)
		_write(tactical_frame.position - Vector2(0, 15), "IRON DISTRICT   /   MAPA TÁCTICO", 25, INK)
		_write(Vector2(tactical_frame.position.x, tactical_frame.end.y + 30), "M / ESC  Cerrar     Rueda  Zoom     Botón central  Mover     Clic  Marcar     Clic derecho  Borrar", 17, INK)


func _draw_equipment() -> void:
	var position := Vector2(24, size.y - 101)
	_panel(Rect2(position, Vector2(220, 78)))
	_draw_meter(position + Vector2(12, 25), "SALUD", float(own.get("health", 0)), shown_health, TEAL)
	_draw_meter(position + Vector2(12, 55), "BLINDAJE", float(own.get("armor", 0)), shown_armor, Color("9bb9e7"))
	var gear := Vector2(size.x - 331.0, size.y - 122.0)
	var weapon := str(own.get("weapon", ""))
	_panel(Rect2(gear, Vector2(307, 41)))
	_write(gear + Vector2(11, 27), str(ITEM_NAMES.get(weapon, "SIN ARMA")), 19)
	var ammo := "%02d  /  %02d" % [int(own.get("ammo", 0)), int(own.get("reserve", 0))]
	if own.get("reloading", false):
		ammo = "RECARGA  " + ammo
	elif int(own.get("ammo", 0)) + int(own.get("reserve", 0)) == 0:
		ammo = "SIN MUNICIÓN"
	_write(gear + Vector2(110, 27), ammo, 21, AMBER)
	var inventory: Dictionary = own.get("inventory_state", {})
	var slots: Array = inventory.get("quick_slots", [])
	var consumables: Dictionary = inventory.get("consumables", {})
	var weapons: Dictionary = inventory.get("weapons", {})
	for index in 5:
		var id := str(slots[index]) if index < slots.size() else ""
		var cell := Rect2(gear + Vector2(index * 62, 47.0), Vector2(59, 52))
		var selected := not id.is_empty() and id == weapon
		_panel(cell, Color("285047") if selected else PANE)
		_write(cell.position + Vector2(6, 16), str(index + 1), 14, TEAL if selected else MUTED)
		if consumables.has(id):
			_write(cell.position + Vector2(34, 16), "×%d" % int(consumables[id]), 14, MUTED)
		var rarity: String = weapons.get(id, {}).get("rarity", "")
		var ranks := {"common": "C", "uncommon": "PC", "rare": "R", "epic": "É", "legendary": "L", "experimental": "X"}
		if not rarity.is_empty():
			_write(cell.position + Vector2(38, 16), str(ranks.get(rarity, "")), 14, AMBER)
		_write(cell.position + Vector2(6, 40), str(ITEM_NAMES.get(id, "—")), 15)
	var context := prompt.strip_edges()
	if not context.is_empty():
		var extent := FONT.get_string_size(context, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 21)
		var at := Vector2((size.x - extent.x) * 0.5, size.y * 0.65)
		_panel(Rect2(at - Vector2(12, 24), Vector2(extent.x + 24, 34)))
		_write(at, context, 21, AMBER)
	_write(Vector2(24, size.y - 111.0), IronDistrict.region_at(own.get("position", Vector2.ZERO)), 17, INK)


func _draw_meter(at: Vector2, label: String, value: float, bar_value: float, color: Color) -> void:
	_write(at, label, 15, MUTED)
	_write(at + Vector2(175, 0), "%03d" % int(value), 16, color)
	draw_rect(Rect2(at + Vector2(0, 5), Vector2(195, 4)), Color("293c37"))
	draw_rect(Rect2(at + Vector2(0, 5), Vector2(195.0 * clampf(bar_value / 100.0, 0.0, 1.0), 4)), color)


func _draw_map(frame: Rect2, tactical: bool) -> void:
	_panel(frame)
	var scale_factor := frame.size.x / IronDistrict.BOUNDS.size.x * (zoom if tactical else minimap_zoom)
	var rotation := 0.0 if tactical or north_up else yaw
	var player_position: Vector2 = own.get("position", Vector2.ZERO)
	var offset := pan if tactical else Vector2.ZERO
	if not tactical and minimap_zoom > 1.0:
		offset = -player_position.rotated(rotation)
	var origin := frame.get_center() + offset * scale_factor
	if tactical:
		map_center = origin
	var colors := [Color("423a31"), Color("34443c"), Color("35424b"), Color("483c40")]
	var index := 0
	for region: Dictionary in IronDistrict.REGIONS:
		_map_rect(frame, origin, scale_factor, rotation, region.rect, colors[index])
		index += 1
	_map_rect(frame, origin, scale_factor, rotation, Rect2(-1200, -108, 2400, 216), Color("324440"))
	for wall: Rect2 in IronDistrict.WALLS:
		_map_rect(frame, origin, scale_factor, rotation, wall, Color("81908a"))
	for cover: Rect2 in IronDistrict.COVER:
		_map_rect(frame, origin, scale_factor, rotation, cover, Color("64746b"))
	_map_rect(frame, origin, scale_factor, rotation, IronDistrict.UTILITY_VEHICLE, Color("64746b"))
	if tactical:
		for region: Dictionary in IronDistrict.REGIONS:
			var region_bounds: Rect2 = region.rect
			var label := origin + region_bounds.get_center() * scale_factor
			if frame.grow(-75).has_point(label):
				_write(label - Vector2(39, 0), str(region.name).get_slice(" /", 0), 16, INK)
	var radius := float(data.get("zone", 0.0)) * scale_factor
	var rim := frame.grow(-1.0)
	if radius > 0.0:
		for step in 96:
			var a := origin + Vector2.from_angle(TAU * step / 96.0) * radius
			var b := origin + Vector2.from_angle(TAU * (step + 1) / 96.0) * radius
			if rim.has_point(a) and rim.has_point(b):
				draw_line(a, b, AMBER, 2.0, true)
	if data.get("phase") == "deployment":
		var start: Vector2 = data.get("dropship_from", Vector2.ZERO)
		var finish: Vector2 = data.get("dropship_to", Vector2.ZERO)
		for step in 40:
			var a := origin + start.lerp(finish, float(step) / 40.0).rotated(rotation) * scale_factor
			var b := origin + start.lerp(finish, (float(step) + 0.5) / 40.0).rotated(rotation) * scale_factor
			if rim.has_point(a) and rim.has_point(b):
				draw_line(a, b, TEAL, 1.5, true)
	if data.get("blackout", false):
		var generator := origin + IronDistrict.GENERATOR.rotated(rotation) * scale_factor
		if frame.grow(-6).has_point(generator):
			draw_rect(Rect2(generator - Vector2(3, 3), Vector2(6, 6)), AMBER, false, 2.0)
	if marker is Vector2:
		var pin := origin + Vector2(marker).rotated(rotation) * scale_factor
		if frame.grow(-6).has_point(pin):
			draw_circle(pin, 4.0, AMBER, false, 2.0, true)
	var point := origin + player_position.rotated(rotation) * scale_factor
	if frame.grow(-9).has_point(point):
		if data.get("phase") == "playing" and player_position.length() > float(data.get("zone", 0.0)):
			var toward_safe := -player_position.normalized().rotated(rotation)
			draw_line(point, point + toward_safe * 22.0, INK, 2.5, true)
			draw_circle(point + toward_safe * 22.0, 3.0, INK)
		var movement: Vector2 = own.get("movement", Vector2.ZERO)
		if movement.length_squared() > 0.04:
			draw_line(point, point + movement.normalized().rotated(rotation) * 13.0, INK, 1.5, true)
		var forward := Vector2.UP.rotated(-yaw + rotation)
		var right := forward.orthogonal()
		draw_colored_polygon(PackedVector2Array([point + forward * 8, point - forward * 5 + right * 5, point - forward * 5 - right * 5]), TEAL)


func _map_rect(frame: Rect2, origin: Vector2, scale_factor: float, rotation: float, rect: Rect2, color: Color) -> void:
	if is_zero_approx(rotation):
		var clipped := frame.intersection(Rect2(origin + rect.position * scale_factor, rect.size * scale_factor))
		if clipped.has_area():
			draw_rect(clipped, color)
		return
	var polygon := PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])
	for i in polygon.size():
		polygon[i] = origin + polygon[i].rotated(rotation) * scale_factor
	var bounds := PackedVector2Array([frame.position, Vector2(frame.end.x, frame.position.y), frame.end, Vector2(frame.position.x, frame.end.y)])
	for clipped: PackedVector2Array in Geometry2D.intersect_polygons(polygon, bounds):
		if clipped.size() >= 3:
			draw_colored_polygon(clipped, color)
