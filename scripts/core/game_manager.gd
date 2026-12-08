extends Node

signal game_started
signal game_paused
signal game_resumed
signal game_ended

func start_new_game() -> void:
	GameState.reset_game()
	game_started.emit()
	SceneManager.load_scene("res://scenes/world/world_map.tscn")

func pause_game() -> void:
	get_tree().paused = true
	game_paused.emit()

func resume_game() -> void:
	get_tree().paused = false
	game_resumed.emit()

func quit_game() -> void:
	game_ended.emit()
	get_tree().quit()
