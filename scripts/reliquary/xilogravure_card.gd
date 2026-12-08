extends TextureButton

signal selected(relic_id: String, display_name: String, description: String)

@export var relic_id := ""
@export var display_name := "Nova matriz"
@export_multiline var description := ""
@export var print_icon: Texture2D
@export var uses_left := 0
@export var can_drag := false

@onready var icon_view: TextureRect = $Icon
@onready var name_view: Label = $Name
@onready var uses_view: Label = $Uses
@onready var placeholder_view: Label = $Placeholder

func _ready() -> void:
	icon_view.texture = print_icon
	icon_view.visible = print_icon != null
	name_view.text = display_name
	placeholder_view.visible = print_icon == null
	_update_uses_label()
	pressed.connect(_on_pressed)

func set_uses_left(value: int) -> void:
	uses_left = maxi(value, 0)
	_update_uses_label()

func _update_uses_label() -> void:
	if is_node_ready():
		uses_view.text = "Usos: %d" % uses_left if can_drag else "Arte pendente"

func _on_pressed() -> void:
	selected.emit(relic_id, display_name, description)

func _get_drag_data(_at_position: Vector2) -> Variant:
	if not can_drag or uses_left <= 0 or print_icon == null:
		return null
	var preview := TextureRect.new()
	preview.texture = print_icon
	preview.custom_minimum_size = Vector2(96, 104)
	preview.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	preview.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	set_drag_preview(preview)
	return {
		"relic_id": relic_id,
		"display_name": display_name,
		"description": description,
		"icon": print_icon,
	}
