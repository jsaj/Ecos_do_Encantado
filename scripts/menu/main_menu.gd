extends Control

const MENU_SLIDE_DURATION := 0.8
const FADE_DURATION := 0.55

@onready var content: VBoxContainer = $Content
@onready var book_animation: AnimatedSprite2D = $BookAnimation
@onready var fade_overlay: ColorRect = $FadeOverlay

var transition_started := false

func _ready() -> void:
	fade_overlay.color.a = 0.0

func _on_new_game_pressed() -> void:
	if transition_started:
		return
	transition_started = true
	_set_menu_buttons_disabled(true)
	var menu_tween := create_tween()
	menu_tween.tween_property(content, "offset_left", -540.0, MENU_SLIDE_DURATION).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	menu_tween.parallel().tween_property(content, "offset_right", 180.0, MENU_SLIDE_DURATION).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	book_animation.play("open")
	await book_animation.animation_finished
	var fade_tween := create_tween()
	fade_tween.tween_property(fade_overlay, "color:a", 1.0, FADE_DURATION)
	await fade_tween.finished
	GameManager.start_new_game()

func _set_menu_buttons_disabled(disabled: bool) -> void:
	$Content/NewGame.disabled = disabled
	$Content/Continue.disabled = disabled
	$Content/Quit.disabled = disabled

func _on_continue_pressed() -> void:
	# Continuação será ativada quando o sistema de salvamento estiver pronto.
	pass

func _on_quit_pressed() -> void:
	GameManager.quit_game()
