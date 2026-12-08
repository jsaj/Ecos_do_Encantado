extends TextureRect

signal relic_dropped(slot_id: String, relic_data: Dictionary)

@export var slot_id := "x1"

@onready var icon_view: TextureRect = $Icon
@onready var placeholder_view: Label = $Placeholder
@onready var name_view: Label = $Name

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	clear_relic()

func _can_drop_data(_at_position: Vector2, data: Variant) -> bool:
	return data is Dictionary and data.has("relic_id") and data.has("icon")

func _drop_data(_at_position: Vector2, data: Variant) -> void:
	relic_dropped.emit(slot_id, data)

func set_relic(relic_data: Dictionary) -> void:
	icon_view.texture = relic_data.get("icon")
	icon_view.visible = icon_view.texture != null
	name_view.text = relic_data.get("display_name", "")
	placeholder_view.visible = not icon_view.visible

func clear_relic() -> void:
	icon_view.texture = null
	icon_view.visible = false
	name_view.text = ""
	placeholder_view.visible = true
