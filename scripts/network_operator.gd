extends Combatant
class_name NetworkOperator

const PICKUP_RANGE := 40.0
const CONTAINER_RANGE := 56.0
const DEPLOYMENT_ALTITUDE := 120.0
const DEPLOYMENT_METERS_PER_UNIT := 0.19

const WEAPONS := {
	"rifle": {"capacity": 24, "reserve": 96, "damage": 34.0, "interval": 0.13, "reload": 1.35},
	"pistol": {"capacity": 12, "reserve": 48, "damage": 25.0, "interval": 0.3, "reload": 1.0}
}
const QUICK_SLOT_COUNT := 5
const BACKPACK_CAPACITY := 8

var weapon := "rifle"
var inventory := {"rifle": {"ammo": 24, "reserve": 48, "rarity": "common"}}
var quick_slots: Array[String] = ["rifle", "", "", "", ""]
var backpack: Array[Dictionary] = []
var consumables := {"medkit": 0, "armor_plate": 0, "smoke_grenade": 0}
var ammo_by_category := {"rifle": 48, "pistol": 0}
var armor := 0
var dropped_inventory := false
var auto_pickup_timer := 0.0
var ammo := PlayerOperator.MAGAZINE_SIZE
var reserve := 48
var cooldown := 0.0
var reload_remaining := 0.0
var bot_number := 0
var deployment_state := "landed"
var altitude := 0.0
var deployment_velocity := Vector2.ZERO
var descent_speed := 0.0
var ground_height := 0.0
var visual_air := 0
var aim_pitch := 0.0
var seat_offset := Vector2.ZERO
var eliminated_by := 0
var cosmetics_equipped: Dictionary = {}
var gesture_remaining := 0.0
var active_gesture := ""


func _init() -> void:
	backpack.resize(BACKPACK_CAPACITY)
	for index in BACKPACK_CAPACITY:
		backpack[index] = {}


func switch_weapon(next_weapon: String) -> void:
	if next_weapon == weapon or not inventory.has(next_weapon):
		return
	ammo_by_category[weapon] = reserve
	var current: Dictionary = inventory[weapon].duplicate(true)
	current["ammo"] = ammo
	current["reserve"] = reserve
	inventory[weapon] = current
	weapon = next_weapon
	ammo = inventory[weapon].ammo
	reserve = inventory[weapon].reserve
	ammo_by_category[weapon] = reserve
	reload_remaining = 0.0


func inventory_snapshot() -> Dictionary:
	var result := inventory.duplicate(true)
	result[weapon] = {"ammo": ammo, "reserve": reserve}
	return result


func inventory_state_snapshot() -> Dictionary:
	var weapons := inventory_snapshot()
	return {
		"quick_slots": quick_slots.duplicate(),
		"backpack": backpack.duplicate(true),
		"consumables": consumables.duplicate(true),
		"ammo_by_category": ammo_by_category.duplicate(true),
		"weapons": weapons,
		"weapon_specs": WEAPONS.duplicate(true),
		"weapon": weapon,
		"health": int(health),
		"armor": armor,
		"backpack_capacity": BACKPACK_CAPACITY
	}


func set_cosmetics(equipped: Dictionary) -> void:
	if cosmetics_equipped == equipped:
		return
	cosmetics_equipped = equipped.duplicate(true)
	queue_redraw()


func play_gesture(gesture_id: String) -> void:
	active_gesture = gesture_id
	gesture_remaining = 1.2
	queue_redraw()


func update_visual(delta: float) -> void:
	super.update_visual(delta)
	gesture_remaining = maxf(0.0, gesture_remaining - delta)


func _draw() -> void:
	if deployment_state == "aboard":
		return
	var height_scale := lerpf(1.0, 0.72, clampf(altitude / 120.0, 0.0, 1.0))
	if altitude > 0.0:
		draw_circle(Vector2.ZERO, 12.0, Color(0.02, 0.03, 0.03, 0.36))
		if deployment_state == "parachute":
			var canopy_color := Color("ded9c6")
			if str(cosmetics_equipped.get("parachute", "")) == "ghost_signal_parachute":
				canopy_color = Color("425b57")
			draw_line(Vector2(-8, -altitude * 0.18), Vector2(-3, -altitude * 0.18 + 12), Color("ded9c6"), 1.5)
			draw_line(Vector2(8, -altitude * 0.18), Vector2(3, -altitude * 0.18 + 12), Color("ded9c6"), 1.5)
			draw_arc(Vector2(0, -altitude * 0.18), 18.0, PI, TAU, 20, canopy_color, 3.0)
			if canopy_color != Color("ded9c6"):
				draw_line(
					Vector2(-12, -altitude * 0.18 - 2), Vector2(12, -altitude * 0.18 - 2),
					Color("78baa9"), 1.0
				)
		elif deployment_state == "freefall" and str(cosmetics_equipped.get("contrail", "")) == "static_contrail":
			var trail_color := Color(0.47, 0.73, 0.66, 0.52)
			for index in range(3):
				var offset := float(index) * 5.0
				draw_line(Vector2(-5.0 - offset, 6.0 + offset), Vector2(-11.0 - offset, 18.0 + offset), trail_color, 1.4)
				draw_line(Vector2(5.0 + offset, 6.0 + offset), Vector2(11.0 + offset, 18.0 + offset), trail_color, 1.4)
	draw_set_transform(Vector2(0, -altitude * 0.18), 0.0, Vector2.ONE * height_scale)
	var outfit_color := Color("6f8069")
	match str(cosmetics_equipped.get("outfit", "standard_outfit")):
		"ghost_signal_outfit":
			outfit_color = Color("263632")
		"iron_recon_outfit":
			outfit_color = Color("59665b")
		"hazard_control_outfit":
			outfit_color = Color("66563b")
	draw_operator(outfit_color if alive else Color("353c38"), cosmetics_equipped)
	if gesture_remaining > 0.0 and alive:
		var salute_color := Color("78baa9") if active_gesture == "bastion_salute" else Color("e0a54b")
		draw_line(Vector2(4, -5), Vector2(2, -17), salute_color, 3.0)
		draw_line(Vector2(2, -17), Vector2(8, -21), salute_color, 2.0)
	if bot_number > 0:
		draw_string(preload("res://assets/fonts/BarlowCondensed-Regular.ttf"), Vector2(-18, -23), "BOT %d" % bot_number, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("e5e8d9"))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
