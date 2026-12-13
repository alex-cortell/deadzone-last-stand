extends SceneTree

var failures: Array[String] = []


func _initialize() -> void:
	call_deferred("run_test")


func check(condition: bool, message: String) -> void:
	if not condition:
		failures.append(message)
		push_error(message)


func run_test() -> void:
	var overlay := MatchResultOverlay.new()
	root.add_child(overlay)
	await process_frame
	var actions: Array[String] = []
	overlay.action_requested.connect(func(action: String): actions.append(action))
	overlay.present({
		"winner": true, "placement": 1, "finalized": true, "weapon": "rifle",
		"stats": {
			"kills": 3, "damage": 220.0, "shots": 20, "hits": 10,
			"survival": 145.0, "blackout_events": 1
		},
		"xp_earned": 372, "scrap_earned": 55, "session_xp": 372,
		"session_scrap": 55, "level": 1, "level_progress": 372,
		"next_level_xp": 500, "players_remaining": 1
	}, false, true)
	await process_frame
	check(overlay.visible, "Final result presentation should become visible")
	check(overlay.rank.text == "01" and overlay.title.text.contains("SEÑAL ES TUYA"), "Victory should use the original DEADZONE presentation")
	check(overlay.kills_value.text == "03" and overlay.damage_value.text == "0220", "Combat metrics should be displayed")
	check(overlay.accuracy_value.text == "50%" and overlay.survival_value.text == "02:25", "Accuracy and survival time should be calculated")
	check(overlay.xp_value.text == "XP  +372" and overlay.scrap_value.text == "SCRAP  +55", "Server-validated session rewards should be displayed")
	check(overlay.sting_player.stream is AudioStreamWAV and not (overlay.sting_player.stream as AudioStreamWAV).data.is_empty(), "An original result audio cue should be generated")
	check(overlay.pending_value.text.contains("PENDIENTES"), "Unavailable cosmetics and objectives must not be presented as earned")
	if DisplayServer.get_name() != "headless" and "--capture" in OS.get_cmdline_user_args():
		await create_timer(0.7).timeout
		await RenderingServer.frame_post_draw
		check(root.get_texture().get_image().save_png("res://docs/capturas/live-operador-resultados.png") == OK, "Could not capture the shared result operator")
	overlay.rematch_button.pressed.emit()
	check(actions == ["rematch"], "The rematch action should be wired")

	overlay.present({
		"winner": false, "placement": 7, "finalized": false, "killed_by": 42,
		"killer_name": "ID 42", "players_remaining": 4,
		"stats": {"kills": 1, "damage": 55.0, "shots": 4, "hits": 2, "survival": 60.0}
	}, true, false)
	check(overlay.spectate_button.visible and not overlay.rematch_button.visible, "In-progress elimination should offer spectating, not a premature rematch")
	check(overlay.killer.text.contains("ID 42") and overlay.killer.text.contains("RESTAN 04"), "Elimination details and remaining players should be shown")
	overlay.spectate_button.pressed.emit()
	check(actions == ["rematch", "spectate"], "The spectator action should be wired")
	await create_timer(2.0).timeout
	overlay.queue_free()
	await process_frame
	if failures.is_empty():
		print("PASS: original results, stats, session rewards, audio cue and spectator actions")
		quit(0)
	else:
		quit(1)
