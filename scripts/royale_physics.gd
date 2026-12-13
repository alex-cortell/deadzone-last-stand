extends Node3D
## Server collision world. Map-space coordinates remain available to rules such as loot and the zone.

const SCALE := 0.025
const WORLD_LAYER := 1
const OPERATOR_LAYER := 2
const GROUND_ACCELERATION := 22.0
const GROUND_DECELERATION := 30.0
const AIR_CONTROL_ACCELERATION := 16.0
const LOADING_RAMP_POSITION := Vector3(2.0, 0.28, 7.5)
const LOADING_RAMP_SIZE := Vector3(2.6, 0.16, 4.4)
const LOADING_RAMP_ANGLE := -0.164
const LOADING_DECK_POSITION := Vector3(2.0, 0.35, 10.85)
const LOADING_DECK_SIZE := Vector3(2.6, 0.70, 2.4)

var bodies: Dictionary = {}
var door: StaticBody3D


func _ready() -> void:
	var bounds := IronDistrict.BOUNDS
	_add_box(AABB(
		Vector3(bounds.position.x * SCALE, -0.5, bounds.position.y * SCALE),
		Vector3(bounds.size.x * SCALE, 0.5, bounds.size.y * SCALE)
	))
	var bounds_list := obstacle_bounds(false)
	for index in bounds_list.size():
		var material := "metal" if index >= IronDistrict.WALLS.size() + IronDistrict.COVER.size() else "concrete"
		_add_box(bounds_list[index]).set_meta("impact_surface", material)
	var ramp := _add_box(AABB(LOADING_RAMP_POSITION - LOADING_RAMP_SIZE * 0.5, LOADING_RAMP_SIZE))
	ramp.rotation.x = LOADING_RAMP_ANGLE
	ramp.set_meta("impact_surface", "metal")
	door = _add_box(rect_bounds(IronDistrict.BLACKOUT_DOOR, 4.0))
	door.set_meta("impact_surface", "metal")
	set_door_locked(false)


static func map_point(point: Vector2, height: float = 0.0) -> Vector3:
	return Vector3(point.x * SCALE, height, point.y * SCALE)


static func ground_point(point: Vector3) -> Vector2:
	return Vector2(point.x, point.z) / SCALE


static func wall_height(rect: Rect2) -> float:
	if rect.position.x < -300.0 and rect.position.y < -200.0:
		return 6.0
	return 3.4 if rect.position.x > 200.0 and rect.position.y > 200.0 else 4.5


static func cover_height(rect: Rect2) -> float:
	return 1.09 + fmod(absf(rect.position.x + rect.position.y), 3.0) * 0.18


static func rect_bounds(rect: Rect2, height: float) -> AABB:
	return AABB(map_point(rect.position), Vector3(rect.size.x * SCALE, height, rect.size.y * SCALE))


static func obstacle_bounds(locked: bool) -> Array[AABB]:
	var obstacles: Array[AABB] = []
	for rect: Rect2 in IronDistrict.WALLS:
		obstacles.append(rect_bounds(rect, wall_height(rect)))
	for rect: Rect2 in IronDistrict.COVER:
		obstacles.append(rect_bounds(rect, cover_height(rect)))
	obstacles.append(rect_bounds(IronDistrict.UTILITY_VEHICLE, 1.75))
	obstacles.append(AABB(LOADING_DECK_POSITION - LOADING_DECK_SIZE * 0.5, LOADING_DECK_SIZE))
	if locked:
		obstacles.append(rect_bounds(IronDistrict.BLACKOUT_DOOR, 4.0))
	return obstacles


static func can_reach(from: Vector2, height: float, target: Vector2, locked: bool) -> bool:
	var start := map_point(from, height + 0.70)
	var end := map_point(target, 0.40)
	for obstacle: AABB in obstacle_bounds(locked):
		if obstacle.intersects_segment(start, end) != null:
			return false
	return true


static func loot_position(requested: Vector2, source: Vector2, locked: bool) -> Vector2:
	var play_area := IronDistrict.BOUNDS.grow(-14.0)
	var desired := requested.clamp(play_area.position, play_area.end)
	var origin := source if source.is_finite() else desired
	var blocked: Array[Rect2] = []
	for obstacle in obstacle_bounds(locked):
		var lower := ground_point(obstacle.position)
		blocked.append(Rect2(lower, ground_point(obstacle.end) - lower).grow(11.0))
	# Try the intended point first, then sample nearby points on the same side of walls.
	for center: Vector2 in [desired, origin]:
		for radius in [0.0, 18.0, 36.0, 60.0, 90.0]:
			for direction in (1 if radius == 0.0 else 8):
				var point := center + Vector2.from_angle(direction * TAU / 8.0) * float(radius)
				if not play_area.has_point(point):
					continue
				var clear := true
				for footprint in blocked:
					if footprint.has_point(point):
						clear = false
						break
				if clear and (not source.is_finite() or can_reach(origin, 0.0, point, locked)):
					return point
	# Existing sources are grounded operators or authored containers. Keeping the
	# position by the source avoids teleporting inventory across an obstruction.
	return origin.clamp(play_area.position, play_area.end)


func _add_box(bounds: AABB) -> StaticBody3D:
	var body := StaticBody3D.new()
	body.position = bounds.get_center()
	var collision := CollisionShape3D.new()
	var shape := BoxShape3D.new()
	shape.size = bounds.size
	collision.shape = shape
	body.add_child(collision)
	add_child(body)
	return body


func set_door_locked(locked: bool) -> void:
	door.collision_layer = WORLD_LAYER if locked else 0


func prepare(actor: NetworkOperator) -> CharacterBody3D:
	var key := actor.get_instance_id()
	var body: CharacterBody3D = bodies.get(key)
	if body == null:
		body = CharacterBody3D.new()
		body.collision_mask = WORLD_LAYER
		body.floor_snap_length = 0.16
		body.floor_constant_speed = true
		var collision := CollisionShape3D.new()
		var shape := CapsuleShape3D.new()
		shape.radius = 13.0 * SCALE
		shape.height = 1.8
		collision.shape = shape
		collision.position.y = shape.height * 0.5
		body.add_child(collision)
		body.set_meta("operator", actor)
		add_child(body)
		bodies[key] = body
	var position := map_point(actor.position, actor.ground_height)
	if body.position.distance_squared_to(position) > 0.000001:
		body.position = position
		body.force_update_transform()
	body.collision_layer = OPERATOR_LAYER if actor.alive and actor.deployment_state == "landed" else 0
	return body


func step(actor: NetworkOperator, wants_jump: bool, delta: float) -> void:
	var body := prepare(actor)
	var desired_horizontal := actor.velocity * SCALE
	var current_horizontal := Vector2(body.velocity.x, body.velocity.z)
	var on_floor := body.is_on_floor()
	var acceleration := GROUND_ACCELERATION if on_floor else AIR_CONTROL_ACCELERATION
	if on_floor and desired_horizontal.is_zero_approx():
		acceleration = GROUND_DECELERATION
	current_horizontal = current_horizontal.move_toward(desired_horizontal, acceleration * delta)
	body.velocity.x = current_horizontal.x
	body.velocity.z = current_horizontal.y
	if on_floor:
		body.velocity.y = 4.4 if wants_jump else 0.0
	else:
		body.velocity.y -= 13.0 * delta
	body.move_and_slide()
	actor.position = ground_point(body.position)
	actor.ground_height = maxf(0.0, body.position.y)
	actor.velocity = Vector2(body.velocity.x, body.velocity.z) / SCALE
	actor.visual_air = 0 if body.is_on_floor() else (1 if body.velocity.y > 0.0 else -1)


func remove_operator(actor: NetworkOperator) -> void:
	var key := actor.get_instance_id()
	var body: CharacterBody3D = bodies.get(key)
	if body != null:
		body.collision_layer = 0
		body.queue_free()
		bodies.erase(key)


func trace(actor: NetworkOperator) -> Dictionary:
	var body := prepare(actor)
	var muzzle := body.position + Vector3.UP * 0.99
	var direction := Vector3(actor.facing.x, tan(actor.aim_pitch), actor.facing.y).normalized()
	var end := muzzle + direction * (650.0 * SCALE)
	var query := PhysicsRayQueryParameters3D.create(muzzle, end, WORLD_LAYER | OPERATOR_LAYER)
	query.exclude = [body.get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var target: NetworkOperator
	var impact := ""
	var normal := Vector3.ZERO
	if not hit.is_empty():
		end = hit.position
		target = hit.collider.get_meta("operator", null) as NetworkOperator if hit.collider.has_meta("operator") else null
		impact = str(hit.collider.get_meta("impact_surface", "ground")) if target == null else ("shield" if target.armor > 0 else "operator")
		normal = hit.normal
	return {"from": muzzle, "to": end, "target": target, "impact": impact, "normal": normal}
