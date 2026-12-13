extends Node2D


func _ready() -> void:
	var game_scene := load("res://scenes/network_game.tscn") as PackedScene
	var game := game_scene.instantiate()
	game.name = "NetworkGame"
	game.set_meta("reference_mode", true)
	add_child(game)
