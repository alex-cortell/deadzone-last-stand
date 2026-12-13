extends CharacterBody2D
class_name Combatant

signal defeated(combatant: Combatant)

@export var max_health: float = 100.0
var health: float = 100.0
var facing: Vector2 = Vector2.RIGHT
var alive: bool = true
var hit_flash: float = 0.0
var stride_phase: float = 0.0


func setup_body(layer: int) -> void:
	collision_layer = layer
	collision_mask = 1
	motion_mode = CharacterBody2D.MOTION_MODE_FLOATING
	var collider := CollisionShape2D.new()
	var shape := CircleShape2D.new()
	shape.radius = 13.0
	collider.shape = shape
	add_child(collider)
	health = max_health


func take_damage(amount: float) -> void:
	if not alive or amount <= 0.0:
		return
	health = maxf(health - amount, 0.0)
	hit_flash = 0.14
	if health <= 0.0:
		alive = false
		velocity = Vector2.ZERO
		collision_layer = 0
		defeated.emit(self)
	queue_redraw()


func update_visual(delta: float) -> void:
	hit_flash = maxf(0.0, hit_flash - delta)
	if alive:
		stride_phase += velocity.length() * delta * 0.035
	queue_redraw()


func draw_operator(uniform: Color, cosmetics: Dictionary = {}) -> void:
	var forward := facing.normalized()
	if forward == Vector2.ZERO:
		forward = Vector2.RIGHT
	var side := forward.orthogonal()
	var gait := sin(stride_phase) * minf(velocity.length() / 120.0, 1.0) * 4.0 if alive else 0.0
	var dark := Color("202a28")
	var outfit_id := str(cosmetics.get("outfit", "standard_outfit"))
	var trim := Color("8fd0bf") if outfit_id == "ghost_signal_outfit" else Color("829078")
	if outfit_id == "hazard_control_outfit":
		trim = Color("e0a54b")
	if hit_flash > 0.0:
		trim = Color("f0eee3")
	var cloth := Color("d9d3bb") if hit_flash > 0.0 else uniform
	match outfit_id:
		"ghost_signal_outfit":
			cloth = Color("263632")
		"iron_recon_outfit":
			cloth = Color("59665b")
		"hazard_control_outfit":
			cloth = Color("66563b")
	var boots := Color("171c1a") if str(cosmetics.get("boots", "standard_boots")) == "standard_boots" else Color("786548")
	var gloves := Color("171c1a") if str(cosmetics.get("gloves", "standard_gloves")) == "standard_gloves" else Color("78867a")
	var shadow := PackedVector2Array([
		Vector2(-16, 5), Vector2(8, 2), Vector2(18, 12), Vector2(-7, 16)
	])
	draw_colored_polygon(shadow, Color(0, 0, 0, 0.35))
	for sign_value: float in [-1.0, 1.0]:
		var hip := -forward * 5.0 + side * 6.0 * sign_value
		var foot := -forward * (14.0 + gait * sign_value) + side * 8.0 * sign_value
		draw_line(hip, foot, dark, 7.0)
		draw_line(foot, foot - forward * 4.0, boots, 6.0)
	var pack := PackedVector2Array([
		-forward * 4.0 - side * 10.0, -forward * 4.0 + side * 10.0,
		-forward * 15.0 + side * 8.0, -forward * 15.0 - side * 8.0
	])
	var backpack_id := str(cosmetics.get("backpack", "standard_backpack"))
	draw_colored_polygon(pack, Color("43524a") if backpack_id == "relay_backpack" else dark)
	if backpack_id == "relay_backpack":
		draw_line(-forward * 12.0 - side * 8.0, -forward * 15.0 - side * 8.0, trim, 2.0)
	draw_line(-forward * 12.0 - side * 6.0, -forward * 12.0 + side * 6.0, trim.darkened(0.35), 2.0)
	var body := PackedVector2Array([
		forward * 11.0 - side * 9.0, forward * 8.0 + side * 10.0,
		-forward * 10.0 + side * 9.0, -forward * 13.0 - side * 8.0
	])
	draw_colored_polygon(body, cloth)
	draw_line(-forward * 8.0 - side * 6.0, forward * 7.0 + side * 5.0, dark, 2.0)
	draw_line(-side * 7.0 - forward * 4.0, side * 7.0 - forward * 4.0, dark, 3.0)
	draw_line(forward * 3.0 - side * 8.0, forward * 15.0 - side * 4.0, cloth.darkened(0.2), 5.0)
	draw_line(forward * 1.0 + side * 8.0, forward * 13.0 + side * 3.0, cloth.darkened(0.2), 5.0)
	draw_line(forward * 4.0, forward * 25.0, Color("161c1c"), 5.0)
	var weapon_tint := Color("89928a")
	if str(cosmetics.get("weapon_skin", "")) == "cold_receiver_skin":
		weapon_tint = Color("78baa9")
	draw_line(forward * 12.0, forward * 22.0, weapon_tint, 2.0)
	draw_circle(forward * 4.0, 6.5, dark)
	var helmet_id := str(cosmetics.get("helmet", "standard_helmet"))
	draw_circle(forward * 4.0, 5.0, Color("34443f") if helmet_id == "ghost_signal_helmet" else trim)
	draw_line(forward * 6.0 - side * 3.5, forward * 6.0 + side * 3.5, dark, 2.0)
	var mask_id := str(cosmetics.get("mask", "standard_mask"))
	if mask_id == "signal_filter_mask":
		draw_circle(forward * 1.0 - side * 3.0, 2.0, Color("78baa9"))
		draw_circle(forward * 1.0 + side * 3.0, 2.0, Color("78baa9"))
	draw_circle(forward * 9.0 - side * 6.0, 2.2, gloves)
	draw_circle(forward * 9.0 + side * 6.0, 2.2, gloves)
	if str(cosmetics.get("emblem", "")) == "echo_emblem":
		draw_circle(-forward * 4.0, 2.5, Color("78baa9"))
	if str(cosmetics.get("title", "")) == "relay_title":
		draw_line(-forward * 8.0 - side * 4.0, -forward * 8.0 + side * 4.0, Color("78baa9"), 1.5)
