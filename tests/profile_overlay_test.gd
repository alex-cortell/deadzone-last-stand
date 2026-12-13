extends SceneTree

const PROFILE_OVERLAY_SCRIPT := preload("res://scripts/profile_overlay.gd")

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("run_test")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)


func run_test() -> void:
	var overlay = PROFILE_OVERLAY_SCRIPT.new()
	root.add_child(overlay)
	await process_frame
	overlay.refresh_profile({
		"player_id": "12345678-1234-4234-8234-123456789abc",
		"username": "FIELD_OPERATIVE", "level": 2, "xp": 750,
		"level_progress": 250, "next_level_xp": 500, "scrap": 45,
		"wins": 1, "eliminations": 3, "matches_played": 4,
		"total_damage": 620.0, "accuracy": 42, "survival_seconds": 720.0,
		"average_placement": 2.5,
		"achievements": [{"id": "first_win"}],
		"challenges": {
			"eliminations_25": {"progress": 3, "target": 25},
			"survive_600_seconds": {"progress": 600, "target": 600}
		},
		"weapon_mastery": {"rifle": {"xp": 52}, "pistol": {"xp": 10}},
		"cosmetics_equipped": {"outfit": "standard_outfit", "parachute": "standard_parachute"},
		"settings": {"master": 0.8, "camera_shake": false},
		"history": [{
			"placement": 1, "kills": 3, "damage": 220.0, "xp_earned": 372,
			"completed_at": "2026-03-01 10:00:00"
		}]
	})
	check(overlay.identity.text.contains("FIELD_OPERATIVE"), "Profile identity was not displayed")
	check(overlay.level.text == "NIVEL 02" and overlay.xp_text.text == "250 / 500 XP", "Persistent level progress was not rendered")
	check(overlay.stat_text.text.contains("VICTORIAS        001") and overlay.stat_text.text.contains("DAÑO ACUMULADO   000620"), "Lifetime statistics were not rendered")
	check(overlay.achievement_text.text.contains("ULTIMA SENAL"), "Persistent achievements were not rendered")
	check(overlay.challenge_text.text.contains("03 / 25") and overlay.mastery_text.text.contains("RIFLE 52 XP"), "Challenges or weapon mastery were not rendered")
	check(overlay.history_rows[0].text.contains("PUESTO 01") and overlay.cosmetics_text.text.contains("STANDARD OUTFIT"), "Match history or equipped cosmetics were not rendered")
	overlay.queue_free()
	await process_frame
	if failures.is_empty():
		print("PASS: persistent profile, progress, history, challenges and loadout presentation")
		quit(0)
	else:
		quit(1)
