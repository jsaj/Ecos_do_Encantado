extends TextureRect

signal relic_dropped(slot_id: String, relic_data: Dictionary)
signal selected(slot_id: String)

@export var slot_id := "x1"
@export var badge_text := "X1"
@export var title_text := "VAZIO"
@export_multiline var subtitle_text := ""

@onready var icon_view: TextureRect = $InnerSquare/Icon
@onready var placeholder_view: Label = $Placeholder
@onready var name_view: Label = $Name
@onready var subtitle_view: Label = $Subtitle
@onready var badge_view: Label = $Badge/Label

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	badge_view.text = badge_text
	name_view.text = title_text
	subtitle_view.text = subtitle_text
	clear_relic()

func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT and event.pressed:
		selected.emit(slot_id)
		accept_event()

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return slot_id.begins_with("x") and data is Dictionary and data.has("relic_id") and data.has("icon")

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	relic_dropped.emit(slot_id, data)

func set_relic(relic_data: Dictionary, show_relic_name: bool = true) -> void:
	icon_view.texture = relic_data.get("icon")
	icon_view.visible = icon_view.texture != null
	if show_relic_name:
		name_view.text = relic_data.get("display_name", title_text)
	placeholder_view.visible = not icon_view.visible

func clear_relic() -> void:
	icon_view.texture = null
	icon_view.visible = false
	name_view.text = title_text
	subtitle_view.text = subtitle_text
	placeholder_view.visible = true
