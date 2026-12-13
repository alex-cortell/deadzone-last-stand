extends Combatant
class_name TrainingBot

signal shot(origin: Vector2, direction: Vector2)

const SPEED := 105.0
const DETECTION_RANGE := 470.0
const ATTACK_RANGE := 340.0

var target: PlayerOperator
var fire_cooldown := 0.9
var wander_time := 0.0
var wander_direction := Vector2.ZERO
var rng := RandomNumberGenerator.new()


func _ready() -> void:
	setup_body(2)
	rng.randomize()


func _physics_process(delta: float) -> void:
	update_visual(delta)
	if not alive or not is_instance_valid(target) or not target.alive:
		return
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	var offset := target.global_position - global_position
	var sees_target := offset.length() < DETECTION_RANGE and has_line_of_sight()
	if sees_target:
		facing = offset.normalized()
		velocity = facing * SPEED if offset.length() > ATTACK_RANGE * 0.75 else Vector2.ZERO
		if offset.length() < ATTACK_RANGE and fire_cooldown <= 0.0:
			var inaccurate_aim := facing.rotated(rng.randf_range(-0.12, 0.12))
			shot.emit(global_position + facing * 18.0, inaccurate_aim)
			fire_cooldown = rng.randf_range(0.65, 1.0)
	else:
		wander_time -= delta
		if wander_time <= 0.0:
			wander_time = rng.randf_range(1.0, 2.5)
			wander_direction = Vector2.RIGHT.rotated(rng.randf_range(0.0, TAU))
		velocity = wander_direction * SPEED * 0.4
		facing = wander_direction
	move_and_slide()


func has_line_of_sight() -> bool:
	var query := PhysicsRayQueryParameters2D.create(global_position, target.global_position, 1 | 4)
	query.exclude = [get_rid()]
	var result := get_world_2d().direct_space_state.intersect_ray(query)
	return not result.is_empty() and result.collider == target


func _draw() -> void:
	draw_operator(Color("9a6d55") if alive else Color("49403b"))
