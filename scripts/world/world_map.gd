extends Control

signal action_requested(action_id: String)

@export var background_texture: Texture2D
@export var main_character_texture: Texture2D
@export var main_character_name := "Luana"

var reliquary_opening := false

@onready var background: TextureRect = $Background
@onready var main_portrait: TextureRect = $Portraits/Main/PortraitImage
@onready var main_placeholder: Label = $Portraits/Main/Placeholder
@onready var main_name_label: Label = $Portraits/Main/Name
@onready var conversation_portrait: TextureRect = $Portraits/Conversation/PortraitImage
@onready var conversation_placeholder: Label = $Portraits/Conversation/Placeholder
@onready var conversation_name_label: Label = $Portraits/Conversation/Name
@onready var speaker_label: Label = $Dialogue/Speaker
@onready var dialogue_label: Label = $Dialogue/Text
@onready var pause_overlay: Control = $PauseOverlay
@onready var menu_button: UIFeedback = $MenuButton/Icon

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if background_texture:
		background.texture = background_texture
	if main_character_texture:
		main_portrait.texture = main_character_texture
	main_name_label.text = main_character_name
	main_placeholder.visible = main_portrait.texture == null
	conversation_placeholder.visible = conversation_portrait.texture == null
	# O botao de config abre a xilogravura (independente da conexao da cena).
	menu_button.clicked.connect(_on_menu_button_pressed)

func _unhandled_key_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		_open_reliquary()
		get_viewport().set_input_as_handled()

func set_scene_background(texture: Texture2D) -> void:
	background_texture = texture
	background.texture = texture

func set_main_character(texture: Texture2D, character_name: String, fade_duration: float = 0.2) -> void:
	await _transition_portrait(main_portrait, main_placeholder, main_name_label, texture, character_name, fade_duration)

func set_conversation_character(texture: Texture2D, character_name: String, fade_duration: float = 0.2) -> void:
	await _transition_portrait(conversation_portrait, conversation_placeholder, conversation_name_label, texture, character_name, fade_duration)

func _transition_portrait(image: TextureRect, placeholder: Label, name_label: Label, texture: Texture2D, character_name: String, fade_duration: float) -> void:
	var half_duration := maxf(fade_duration, 0.0) * 0.5
	var fade_out := create_tween().set_parallel(true)
	fade_out.tween_property(image, "modulate:a", 0.0, half_duration)
	fade_out.tween_property(placeholder, "modulate:a", 0.0, half_duration)
	await fade_out.finished
	image.texture = texture
	name_label.text = character_name
	placeholder.visible = texture == null
	image.modulate.a = 0.0
	placeholder.modulate.a = 0.0
	var fade_in := create_tween().set_parallel(true)
	fade_in.tween_property(image, "modulate:a", 1.0, half_duration)
	if placeholder.visible:
		fade_in.tween_property(placeholder, "modulate:a", 1.0, half_duration)
	await fade_in.finished

func set_dialogue(speaker: String, text: String) -> void:
	speaker_label.text = speaker
	dialogue_label.text = text

func _on_menu_button_pressed() -> void:
	# Aguarda o giro do icone terminar antes de trocar de cena.
	await menu_button.wait_for_spin()
	_open_reliquary()

# Abre a xilogravura tanto pelo botao de config quanto pela tecla ESC.
func _open_reliquary() -> void:
	if reliquary_opening:
		return
	reliquary_opening = true
	get_tree().paused = false
	SceneManager.load_scene("res://scenes/reliquary/xilogravure_reliquary.tscn")

func _toggle_pause_menu() -> void:
	pause_overlay.visible = not pause_overlay.visible
	get_tree().paused = pause_overlay.visible

func _on_resume_pressed() -> void:
	pause_overlay.visible = false
	get_tree().paused = false

func _on_return_to_title_pressed() -> void:
	get_tree().paused = false
	SceneManager.load_scene("res://scenes/start_menu/start_menu.tscn")

func _on_action_pressed(action_id: String, action_label: String) -> void:
	action_requested.emit(action_id)
	set_dialogue("Luana", action_label)

func _on_items_pressed() -> void:
	_on_action_pressed("items", "Os itens encontrados durante a jornada aparecerão aqui.")

func _on_inventory_pressed() -> void:
	_on_action_pressed("inventory", "O inventário da equipe aparecerá aqui.")

func _on_look_pressed() -> void:
	_on_action_pressed("look", "Luana observa os arredores com atenção.")

func _on_navigate_pressed() -> void:
	_on_action_pressed("navigate", "Escolha um caminho para continuar a jornada.")
