extends RefCounted
class_name DistrictBotBrain

const CELL_SIZE := 30.0
const DECISION_INTERVAL := 0.35
const DETECTION_RANGE := 470.0
const PHYSICS := preload("res://scripts/royale_physics.gd")
const BODY_CLEARANCE := 18.0
const REPOSITION_INTERVAL := 1.15
const TARGET_SWITCH_DISTANCE := 65.0
const RESOURCE_RETRY_DELAY := 6.0
const PROFILES := [
	{"name": "agresivo", "fight": 1.0, "loot": 0.3, "noise": 1.0},
	{"name": "defensivo", "fight": 0.2, "loot": 0.6, "noise": 0.2},
	{"name": "explorador", "fight": 0.4, "loot": 1.0, "noise": 0.65},
	{"name": "superviviente", "fight": 0.1, "loot": 0.7, "noise": 0.25},
	{"name": "equilibrado", "fight": 0.58, "loot": 0.63, "noise": 0.65},
	{"name": "competitivo", "fight": 0.77, "loot": 0.8, "noise": 0.75},
	{"name": "prudente", "fight": 0.36, "loot": 0.85, "noise": 0.45},
]
const WAYPOINTS := [
	Vector2(-700, -380), Vector2(650, -390), Vector2(-700, 430),
	Vector2(580, 470), Vector2(-100, 0), Vector2(100, -500),
	Vector2(-100, 510), Vector2(700, 100), Vector2(-700, -100)
]

var grid := AStarGrid2D.new()
var rng := RandomNumberGenerator.new()
var brains: Dictionary = {}
var sounds: Array[Dictionary] = []
var hearing_sequence := 0
var door_locked := false
var obstacles: Array[AABB] = []
var difficulty := 2
var decision_counts: Dictionary = {}
var resource_counts := {"items": 0, "containers": 0, "rejected": 0}
var unjustified_ground_jump_count := 0


func _init() -> void:
	rng.randomize()
	obstacles = PHYSICS.obstacle_bounds(false)
	grid.region = Rect2i(0, 0, 80, 60)
	grid.cell_size = Vector2.ONE * CELL_SIZE
	grid.offset = IronDistrict.BOUNDS.position + Vector2.ONE * CELL_SIZE * 0.5
	grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	grid.update()
	for obstacle: AABB in obstacles:
		_mark_footprint(obstacle, true)


func _mark_footprint(obstacle: AABB, solid: bool) -> void:
	var start := PHYSICS.ground_point(obstacle.position)
	var end := PHYSICS.ground_point(obstacle.end)
	var area := Rect2(start, end - start).grow(BODY_CLEARANCE)
	var low := Vector2i(((area.position - grid.offset) / CELL_SIZE).ceil())
	var high := Vector2i(((area.end - grid.offset) / CELL_SIZE).floor())
	for x in range(maxi(low.x, 0), mini(high.x + 1, grid.region.end.x)):
		for y in range(maxi(low.y, 0), mini(high.y + 1, grid.region.end.y)):
			grid.set_point_solid(Vector2i(x, y), solid)


func add_bot(id: int) -> void:
	brains[id] = {"timer": rng.randf_range(0.0, DECISION_INTERVAL), "target": Vector2.ZERO,
		"enemy": 0, "path": PackedVector2Array(), "profile": PROFILES[posmod(-id - 1, PROFILES.size())],
		"intent": "explore", "reason": "No urgent threat; patrol.", "memory": Vector2.ZERO, "memory_time": 0.0,
		"heard": 0, "last_position": Vector2.INF, "blocked": 0.0, "burst": 0.0, "pause": 0.0,
		"waypoint_history": [], "has_route_target": false, "aim_error": 0.0,
		"resource": {}, "resource_retry_at": {},
		"reposition_at": 0.0, "strafe_side": -1.0 if id % 2 == 0 else 1.0}


func hear(position: Vector2, source: int, distance: float, when: float) -> void:
	hearing_sequence += 1
	sounds.append({"position": position, "source": source, "range": distance, "time": when, "sequence": hearing_sequence})
	if sounds.size() > 40:
		sounds.pop_front()


func set_door_locked(locked: bool) -> void:
	if door_locked == locked:
		return
	door_locked = locked
	obstacles = PHYSICS.obstacle_bounds(locked)
	_mark_footprint(PHYSICS.rect_bounds(IronDistrict.BLACKOUT_DOOR, 4.0), locked)
	if not locked:
		for obstacle: AABB in obstacles:
			_mark_footprint(obstacle, true)
	for brain: Dictionary in brains.values():
		brain.path = PackedVector2Array()
		brain.timer = 0.0


func update_input(game: Node2D, id: int, delta: float) -> void:
	var actor: NetworkOperator = game.actors[id]
	var state: Dictionary = game.inputs[id]
	var brain: Dictionary = brains[id]
	brain.timer -= delta
	brain.memory_time = maxf(0.0, float(brain.memory_time) - delta)
	brain.pause = maxf(0.0, float(brain.pause) - delta)
	if brain.timer <= 0.0:
		brain.timer = DECISION_INTERVAL + rng.randf_range(0.0, 0.16) + (2 - difficulty) * 0.045
		var had_resource: bool = brain.intent == "loot" and not brain.resource.is_empty()
		_update_blockage(actor, brain)
		if had_resource and brain.intent == "recover":
			reject_resource(id, game.round_time)
		choose_action(game, actor, brain, id)
		var error := 0.42 if difficulty == 0 else lerpf(0.30, 0.07, float(difficulty) / 4.0)
		brain.aim_error = rng.randf_range(-error, error)
		var intent: String = brain.intent
		decision_counts[intent] = int(decision_counts.get(intent, 0)) + 1
	state.move = Vector2.ZERO
	state.shoot = false
	state.jump = false
	state.reload = actor.ammo <= (2 if brain.enemy != 0 else 8) and actor.reserve > 0
	var slot := _choose_slot(actor, brain.enemy != 0) + 1
	state.slot = 0 if slot == int(state.get("last_applied_slot", 0)) else slot
	state.resource = brain.resource if brain.intent == "loot" else {}
	var interaction_distance := 42.0
	if not state.resource.is_empty():
		interaction_distance = NetworkOperator.CONTAINER_RANGE if state.resource.container else NetworkOperator.PICKUP_RANGE
	state.pickup = brain.intent in ["loot", "restore"] and actor.position.distance_to(brain.target) <= interaction_distance and not state.pickup_latched
	state.auto_pickup = brain.enemy == 0 and brain.intent != "loot"
	state.time = Time.get_ticks_msec()
	var enemy: NetworkOperator = game.actors.get(brain.enemy)
	var fighting: bool = brain.intent in ["fight", "retreat"] and enemy != null and enemy.alive
	if fighting and can_see(game, actor, enemy):
		var offset := enemy.position - actor.position
		state.aim = offset.normalized().rotated(float(brain.aim_error))
		state.aim_pitch = atan2(enemy.ground_height - actor.ground_height, maxf(1.0, offset.length()) * 0.025)
		if brain.pause <= 0.0:
			brain.burst += delta
			state.shoot = true
			var burst_duration := 0.18 + float(brain.profile.fight) * 0.14 if difficulty == 0 else 0.34 + float(brain.profile.fight) * 0.34
			if brain.burst >= burst_duration:
				brain.burst = 0.0
				brain.pause = rng.randf_range(0.72, 1.18) if difficulty == 0 else rng.randf_range(0.18, 0.47)
	else:
		state.aim_pitch = 0.0
	if _follow_path(actor, brain, state) and not fighting:
		state.aim = state.move


func _follow_path(actor: NetworkOperator, brain: Dictionary, state: Dictionary) -> bool:
	var path: PackedVector2Array = brain.path
	while not path.is_empty() and actor.position.distance_to(path[0]) < 10.0:
		path.remove_at(0)
	if not path.is_empty():
		var offset := path[0] - actor.position
		state.move = offset.normalized() * clampf(offset.length() / 26.0, 0.38, 1.0)
	brain.path = path
	return state.move != Vector2.ZERO


func _update_blockage(actor: NetworkOperator, brain: Dictionary) -> void:
	var previous: Vector2 = brain.last_position
	var needs_route: bool = not brain.path.is_empty()
	if brain.has_route_target and actor.position.distance_to(brain.target) > 31.0:
		needs_route = true
	if needs_route and previous.distance_to(actor.position) < 6.0:
		brain.blocked += DECISION_INTERVAL
	else:
		brain.blocked = 0.0
	brain.last_position = actor.position
	if brain.blocked > 0.72:
		brain.path = PackedVector2Array()
		brain.blocked = 0.0
		brain.intent = "recover"
		brain.reason = "Path made no progress; selecting a recovery route."


func _choose_slot(actor: NetworkOperator, threatened: bool) -> int:
	if actor.ammo + actor.reserve == 0:
		for weapon: String in actor.inventory:
			var stash: Dictionary = actor.inventory[weapon]
			var slot := actor.quick_slots.find(weapon)
			if weapon != actor.weapon and slot >= 0 and int(stash.ammo) + int(stash.reserve) > 0:
				return slot
	if actor.health < (58.0 if threatened else 82.0) and actor.consumables.medkit > 0:
		return actor.quick_slots.find("medkit")
	if actor.armor <= 75 and actor.consumables.armor_plate > 0:
		return actor.quick_slots.find("armor_plate")
	return -1


func choose_action(game: Node2D, actor: NetworkOperator, brain: Dictionary, id: int = 0) -> void:
	var previous_enemy: int = brain.enemy
	brain.enemy = 0
	if actor.position.length() > maxf(game.zone_radius - 55.0, 60.0):
		_route(actor, brain, Vector2.ZERO, "zone", "Outside the safe zone; return to safety.")
		return
	if brain.intent == "recover_route" and not brain.path.is_empty():
		return
	if brain.intent == "recover" and _recover_route(game, actor, brain):
		return
	var profile: Dictionary = brain.profile
	var vision_range := DETECTION_RANGE * lerpf(0.82, 1.10, float(difficulty) / 4.0)
	var nearest := INF
	for other_id in game.actors:
		var other: NetworkOperator = game.actors[other_id]
		if other == actor or not other.alive:
			continue
		var distance := actor.position.distance_to(other.position)
		var heading := (other.position - actor.position).normalized()
		var score := distance - (TARGET_SWITCH_DISTANCE if other_id == previous_enemy else 0.0)
		if distance < vision_range and score < nearest and (distance < 48.0 or actor.facing.dot(heading) > 0.31) and can_see(game, actor, other):
			nearest = score
			brain.enemy = other_id
	if brain.enemy != 0:
		var opponent: NetworkOperator = game.actors[brain.enemy]
		brain.memory = opponent.position
		brain.memory_time = 1.3 + float(profile.fight) * 2.0
		if previous_enemy != brain.enemy:
			brain.pause = 1.05 if difficulty == 0 else lerpf(0.54, 0.20, float(difficulty) / 4.0)
			brain.burst = 0.0
		var retreat_limit := 77.0 - float(profile.fight) * 40.0 + (10.0 if brain.intent == "retreat" else 0.0)
		var retreat := actor.health + actor.armor * 0.35 < retreat_limit or actor.ammo + actor.reserve == 0
		var intent := "retreat" if retreat else "fight"
		if previous_enemy == brain.enemy and brain.intent == intent and game.round_time < float(brain.reposition_at):
			return
		brain.reposition_at = game.round_time + REPOSITION_INTERVAL
		var offset := actor.position - opponent.position
		var away := offset.normalized()
		if retreat:
			var fallback := actor.position + away.rotated(float(brain.strafe_side) * 0.34) * 230.0
			_route(
				actor, brain, _cover_position(game, actor, opponent.position, fallback), "retreat",
				"Visible enemy; low health or ammunition requires a retreat."
			)
		else:
			var travel := away.orthogonal() * float(brain.strafe_side) * 64.0
			brain.strafe_side = -float(brain.strafe_side)
			if offset.length() > 215.0:
				travel -= away * 95.0
			elif offset.length() < 100.0:
				travel += away * 80.0
			_route(actor, brain, actor.position + travel, "fight", "Enemy currently visible; reposition for combat.")
		return
	if game.blackout_active and float(profile.loot) > 0.7 and actor.position.distance_to(IronDistrict.GENERATOR) < 640.0:
		if IronDistrict.GENERATOR.length() < game.zone_radius - 50.0:
			_route(actor, brain, IronDistrict.GENERATOR, "restore", "BLACKOUT active; restore the generator.")
			return
	if _seek_loot(game, actor, brain, float(profile.loot)):
		return
	for sound: Dictionary in sounds:
		if sound.sequence <= brain.heard or sound.source == id or game.round_time - float(sound.time) > 1.65:
			continue
		var distance := actor.position.distance_to(sound.position)
		var audible_range := float(sound.range) * (1.0 if clear_sound_path(actor, sound.position) else 0.44)
		if distance <= audible_range:
			brain.heard = sound.sequence
			if float(profile.noise) >= 0.5:
				brain.memory = Vector2(sound.position) + Vector2.from_angle(rng.randf_range(0.0, TAU)) * 42.0
				brain.memory_time = 1.9
	if brain.memory_time > 0.0 and actor.position.distance_to(brain.memory) > 32.0:
		_route(actor, brain, brain.memory, "investigate", "Investigating a remembered sound or last-seen position.")
		return
	if brain.path.is_empty() or brain.intent != "explore":
		var target := _choose_exploration_target(game, actor, brain)
		_route(actor, brain, target, "explore", "Patrol a safe waypoint not visited recently.")


func _recover_route(game: Node2D, actor: NetworkOperator, brain: Dictionary) -> bool:
	var failed_target: Vector2 = brain.target
	var away := actor.position.direction_to(failed_target) * -1.0
	if away.is_zero_approx():
		away = -actor.facing
	for angle in [0.0, PI / 3.0, -PI / 3.0, PI * 0.5, -PI * 0.5]:
		var target := actor.position + away.rotated(angle) * 90.0
		if not IronDistrict.BOUNDS.grow(-BODY_CLEARANCE).has_point(target) or target.length() >= game.zone_radius:
			continue
		set_destination(actor.position, target, brain)
		if brain.path.size() >= 2:
			brain.intent = "recover_route"
			brain.reason = "Previous route stalled; following a reachable detour."
			return true
	brain.target = failed_target
	brain.path = PackedVector2Array()
	return false


func _choose_exploration_target(game: Node2D, actor: NetworkOperator, brain: Dictionary) -> Vector2:
	var history: Array = brain.waypoint_history
	var safe_limit := maxf(game.zone_radius - 80.0, 80.0)
	var chosen_index := -1
	var best_score := INF
	for index in WAYPOINTS.size():
		var waypoint: Vector2 = WAYPOINTS[index]
		if waypoint.length() > safe_limit or history.has(index):
			continue
		var score := actor.position.distance_to(waypoint) + rng.randf_range(0.0, 45.0)
		if brain.profile.name in ["defensivo", "superviviente"]:
			score += maxf(0.0, waypoint.length() - safe_limit + 180.0) * 0.6
		if score < best_score:
			best_score = score
			chosen_index = index
	if chosen_index < 0:
		history.clear()
		for index in WAYPOINTS.size():
			var waypoint: Vector2 = WAYPOINTS[index]
			if waypoint.length() > safe_limit:
				continue
			var score := actor.position.distance_to(waypoint) + rng.randf_range(0.0, 45.0)
			if score < best_score:
				best_score = score
				chosen_index = index
	if chosen_index < 0:
		return Vector2.ZERO
	history.append(chosen_index)
	if history.size() > 2:
		history.pop_front()
	return WAYPOINTS[chosen_index]


func _cover_position(game: Node2D, actor: NetworkOperator, danger: Vector2, fallback: Vector2) -> Vector2:
	var chosen := fallback
	var nearest := 275.0
	for cover: Rect2 in IronDistrict.COVER:
		var center := cover.get_center()
		var away := (center - danger).normalized()
		var point := center + away * (absf(away.x) * cover.size.x * 0.5 + absf(away.y) * cover.size.y * 0.5 + 32.0)
		var distance := actor.position.distance_to(point)
		if distance < nearest and point.length() < game.zone_radius - 55.0:
			nearest = distance
			chosen = point
	return chosen


func _seek_loot(game: Node2D, actor: NetworkOperator, brain: Dictionary, interest: float) -> bool:
	var candidates: Array[Dictionary] = []
	for item_id in game.loot:
		var item: Dictionary = game.loot_data.get(item_id, {})
		var kind := str(item.get("kind", ""))
		var item_name := str(item.get("id", ""))
		var useful := false
		if kind == "ammo":
			var category := str(item.get("category", actor.weapon))
			if actor.inventory.has(category) and NetworkOperator.WEAPONS.has(category):
				var reserve := actor.reserve if category == actor.weapon else int(actor.ammo_by_category.get(category, 0))
				useful = reserve < int(NetworkOperator.WEAPONS[category].reserve)
		elif kind == "weapon":
			useful = not actor.inventory.has(item_name) and actor.quick_slots.has("")
		elif item_name in ["armor_plate", "medkit"]:
			var capacity := 5 if item_name == "medkit" else 6
			var has_space := actor.quick_slots.has(item_name) or actor.quick_slots.has("")
			if not has_space:
				for entry: Dictionary in actor.backpack:
					if entry.is_empty() or entry.get("id") == item_name:
						has_space = true
						break
			useful = int(actor.consumables[item_name]) < capacity and has_space
		if useful:
			candidates.append({"id": item_id, "container": false, "position": game.loot[item_id]})
	for container_id in game.containers:
		var data: Dictionary = game.containers[container_id]
		if not data.opened:
			candidates.append({"id": container_id, "container": true, "position": data.position})

	var retry_at: Dictionary = brain.resource_retry_at
	for key in retry_at.keys():
		if float(retry_at[key]) <= game.round_time:
			retry_at.erase(key)
	var best := lerpf(105.0, 315.0, interest)
	var selected: Dictionary = {}
	var selected_path := PackedVector2Array()
	for candidate: Dictionary in candidates:
		var point: Vector2 = candidate.position
		var distance := actor.position.distance_to(point)
		if retry_at.has(_resource_key(candidate)):
			continue
		if distance >= best or point.length() >= game.zone_radius - 35.0:
			continue
		if not PHYSICS.can_reach(actor.position, actor.ground_height, point, door_locked):
			continue
		var reach := NetworkOperator.CONTAINER_RANGE if candidate.container else NetworkOperator.PICKUP_RANGE
		var path := PackedVector2Array()
		if distance > reach:
			var pursuing: bool = brain.intent == "loot" and candidate == brain.resource and not brain.path.is_empty()
			path = brain.path if pursuing else _path_between(actor.position, point)
			if not _route_reaches_resource(path, point, reach):
				continue
		best = distance
		selected = candidate
		selected_path = path
	if selected.is_empty():
		return false
	brain.resource = selected
	brain.target = selected.position
	brain.path = selected_path
	brain.intent = "loot"
	brain.reason = _default_reason("loot")
	brain.has_route_target = not selected_path.is_empty()
	return true


func complete_resource(id: int) -> void:
	var brain: Dictionary = brains[id]
	var category := "containers" if brain.resource.container else "items"
	resource_counts[category] += 1
	brain.resource = {}
	brain.path = PackedVector2Array()
	brain.has_route_target = false
	brain.timer = 0.0


func reject_resource(id: int, now: float) -> void:
	var brain: Dictionary = brains[id]
	brain.resource_retry_at[_resource_key(brain.resource)] = now + RESOURCE_RETRY_DELAY
	brain.timer = 0.0


func _resource_key(resource: Dictionary) -> Vector2i:
	return Vector2i(int(resource.id), int(resource.container))


func _route_reaches_resource(path: PackedVector2Array, target: Vector2, reach: float) -> bool:
	if path.is_empty():
		return false
	var end := path[path.size() - 1]
	# The steering controller can advance past its last waypoint within 10 units.
	return end.distance_to(target) <= reach - 10.0 and PHYSICS.can_reach(end, 0.0, target, door_locked)


func _route(
	actor: NetworkOperator, brain: Dictionary, target: Vector2, intent: String,
	reason: String = ""
) -> void:
	if brain.path.is_empty() or Vector2(brain.target).distance_to(target) > 36.0 or brain.intent != intent:
		set_destination(actor.position, target, brain)
	brain.intent = intent
	brain.reason = reason if not reason.is_empty() else _default_reason(intent)
	brain.has_route_target = true


func debug_state(id: int) -> Dictionary:
	if not OS.is_debug_build() or not brains.has(id):
		return {}
	var brain: Dictionary = brains[id]
	return {
		"intent": brain.intent, "reason": brain.reason, "target": brain.target,
		"path": brain.path.duplicate(), "enemy": brain.enemy,
		"last_known_position": brain.memory, "memory_time": brain.memory_time,
		"blocked_time": brain.blocked, "profile": brain.profile.name,
		"recent_waypoints": brain.waypoint_history.duplicate(),
		"resource": brain.resource.duplicate(), "resource_retry_at": brain.resource_retry_at.duplicate()
	}


func _default_reason(intent: String) -> String:
	match intent:
		"zone":
			return "Move inside the safe zone."
		"fight":
			return "Reposition against a visible enemy."
		"retreat":
			return "Break contact and seek cover."
		"restore":
			return "Move to the generator during BLACKOUT."
		"loot":
			return "Move to a nearby useful resource."
		"investigate":
			return "Investigate a recent sound or last-seen position."
		_:
			return "Patrol a waypoint."


func can_see(game: Node2D, actor: NetworkOperator, other: NetworkOperator) -> bool:
	var start := Vector3(actor.position.x * 0.025, actor.ground_height + 1.10, actor.position.y * 0.025)
	var end := Vector3(other.position.x * 0.025, other.ground_height + 1.10, other.position.y * 0.025)
	for obstacle: AABB in obstacles:
		if obstacle.intersects_segment(start, end) != null:
			return false
	var haze: Variant = game.get("smoke_clouds")
	if haze is Array:
		for cloud: Dictionary in haze:
			var center: Vector2 = cloud.position
			var closest := Geometry2D.get_closest_point_to_segment(center, actor.position, other.position)
			if closest.distance_squared_to(center) < 70.0 * 70.0:
				return false
	return true


func clear_sound_path(actor: NetworkOperator, point: Vector2) -> bool:
	var start := PHYSICS.map_point(actor.position, actor.ground_height + 1.1)
	var end := PHYSICS.map_point(point, 0.9)
	for obstacle: AABB in obstacles:
		if obstacle.intersects_segment(start, end) != null:
			return false
	return true


func set_destination(from: Vector2, target: Vector2, brain: Dictionary) -> void:
	brain.target = target
	brain.path = _path_between(from, target)


func _path_between(from: Vector2, target: Vector2) -> PackedVector2Array:
	var start := nearest_open_cell(from)
	var end := nearest_open_cell(target)
	if start == Vector2i(-1, -1) or end == Vector2i(-1, -1):
		return PackedVector2Array()
	return grid.get_point_path(start, end)


func nearest_open_cell(point: Vector2) -> Vector2i:
	var local := (point - IronDistrict.BOUNDS.position) / CELL_SIZE
	var center := Vector2i(floori(local.x), floori(local.y))
	for radius in range(4):
		for x in range(-radius, radius + 1):
			for y in range(-radius, radius + 1):
				var id := center + Vector2i(x, y)
				if grid.region.has_point(id) and not grid.is_point_solid(id):
					return id
	return Vector2i(-1, -1)
