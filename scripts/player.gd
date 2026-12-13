extends Combatant
class_name PlayerOperator

signal shot(origin: Vector2, direction: Vector2)
signal reload_started(origin: Vector2)

const WALK_SPEED := 190.0
const SPRINT_SPEED := 275.0
const ACCELERATION := 1800.0
const DECELERATION := 2400.0
const MAX_STAMINA := 100.0
const SPRINT_RECOVERY := 20.0
const MAGAZINE_SIZE := 24
const FIRE_INTERVAL := 0.13
const RELOAD_TIME := 1.35

var stamina := MAX_STAMINA
var ammo := MAGAZINE_SIZE
var reserve := 96
var fire_cooldown := 0.0
var reload_remaining := 0.0
var controls_enabled := true
var sprint_exhausted := false


func _ready() -> void:
	setup_body(4)
	var camera := Camera2D.new()
	camera.position_smoothing_enabled = true
	camera.position_smoothing_speed = 8.0
	camera.limit_left = int(TrainingArena.BOUNDS.position.x)
	camera.limit_top = int(TrainingArena.BOUNDS.position.y)
	camera.limit_right = int(TrainingArena.BOUNDS.end.x)
	camera.limit_bottom = int(TrainingArena.BOUNDS.end.y)
	add_child(camera)


func _physics_process(delta: float) -> void:
	update_visual(delta)
	fire_cooldown = maxf(0.0, fire_cooldown - delta)
	if reload_remaining > 0.0:
		reload_remaining = maxf(0.0, reload_remaining - delta)
		if reload_remaining == 0.0:
			finish_reload()
	if not alive or not controls_enabled:
		return

	var direction := Vector2(
		float(Input.is_key_pressed(KEY_D)) - float(Input.is_key_pressed(KEY_A)),
		float(Input.is_key_pressed(KEY_S)) - float(Input.is_key_pressed(KEY_W))
	).normalized()
	advance_movement(direction, Input.is_key_pressed(KEY_SHIFT), delta)
	move_and_slide()
	var aim := get_global_mouse_position() - global_position
	if aim.length_squared() > 1.0:
		facing = aim.normalized()
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		fire()


func advance_movement(direction: Vector2, sprint_held: bool, delta: float) -> void:
	if sprint_exhausted and stamina >= SPRINT_RECOVERY:
		sprint_exhausted = false
	var sprinting := sprint_held and not sprint_exhausted and stamina > 0.0 and direction != Vector2.ZERO
	stamina = clampf(stamina + (-32.0 if sprinting else 22.0) * delta, 0.0, MAX_STAMINA)
	if stamina == 0.0:
		sprint_exhausted = true
	var target := direction * (SPRINT_SPEED if sprinting else WALK_SPEED)
	var rate := ACCELERATION if direction != Vector2.ZERO else DECELERATION
	velocity = velocity.move_toward(target, rate * delta)


func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_R:
		start_reload()


func fire() -> bool:
	if not alive or not controls_enabled or ammo <= 0 or fire_cooldown > 0.0 or reload_remaining > 0.0:
		return false
	ammo -= 1
	fire_cooldown = FIRE_INTERVAL
	shot.emit(global_position + facing * 18.0, facing)
	return true


func start_reload() -> void:
	if alive and controls_enabled and reload_remaining == 0.0 and ammo < MAGAZINE_SIZE and reserve > 0:
		reload_remaining = RELOAD_TIME
		reload_started.emit(global_position)


func finish_reload() -> void:
	if not alive:
		return
	var loaded := mini(MAGAZINE_SIZE - ammo, reserve)
	ammo += loaded
	reserve -= loaded


func _draw() -> void:
	draw_operator(Color("6f8069") if alive else Color("353c38"))
