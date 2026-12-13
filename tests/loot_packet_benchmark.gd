extends SceneTree
func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var game: Node2D = load("res://scenes/network_game.tscn").instantiate()
	var items := {}
	var packed := PackedInt32Array()
	for id in range(100, 220):
		items[id] = Vector2(id * 1.25, id * -0.75)
		packed.append_array(PackedInt32Array([id, id % 6, 4, 24]))
	var input := {"loot": items, "loot_meta": packed, "players": {}}
	var samples := PackedFloat64Array()
	var size_sum := 0
	for iteration in 420:
		var start := Time.get_ticks_usec()
		var result: Array[Dictionary] = game.snapshot_chunks(input)
		if iteration >= 20:
			samples.append(float(Time.get_ticks_usec() - start))
		var total := 0
		for chunk in result:
			var bytes := var_to_bytes(chunk).size()
			if bytes > game.MAX_SNAPSHOT_CHUNK_BYTES:
				push_error("Snapshot chunk exceeded MTU budget")
				game.free()
				quit(1)
				return
			total += bytes
		size_sum = total
	samples.sort()
	print("BENCH_SNAPSHOT p50_us=", samples[200], " p99_us=", samples[395], " bytes=", size_sum)
	game.free()
	quit()
