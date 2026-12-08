extends Control

func _ready() -> void:
	GameState.reset_game()
	SceneManager.load_scene("res://scenes/start_menu/start_menu.tscn")
