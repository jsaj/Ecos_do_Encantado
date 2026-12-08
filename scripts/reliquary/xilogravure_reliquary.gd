extends Control

signal preparation_confirmed(linked_prints: Dictionary)

const TALENT_INFO := [
	{"name": "GOLPE DE CAJADO", "description": "+1 Nanguim por acerto. Um golpe firme que aproveita o impulso do cajado."},
	{"name": "ESQUIVA FLUIDA", "description": "+1 Nanguim por esquiva. Um passo leve evita o ataque e mantém o ritmo."},
	{"name": "POSTURA DE GUARDA", "description": "+1 Nanguim por bloqueio. A postura firme reduz o impacto dos ataques."},
	{"name": "ARRANQUE RÁPIDO", "description": "+1 Nanguim ao se mover. Um avanço rápido reposiciona a personagem."},
]
const NANQUIM_TEXTURES: Array[Texture2D] = [
	preload("res://assets/art/ui/nanquim/nanquim_0.png"),
	preload("res://assets/art/ui/nanquim/nanquim_1.png"),
	preload("res://assets/art/ui/nanquim/nanquim_2.png"),
	preload("res://assets/art/ui/nanquim/nanquim_3.png"),
	preload("res://assets/art/ui/nanquim/nanquim_4.png"),
]

@onready var saci_card: TextureButton = $LeftPage/Collection/Cards/Saci
@onready var collection_cards: Array[TextureButton] = [
	$LeftPage/Collection/Cards/Saci,
	$LeftPage/Collection/Cards/Cuca,
	$LeftPage/Collection/Cards/Boitata,
	$LeftPage/Collection/Cards/Yara,
]
@onready var nanquim_image: TextureRect = $LeftPage/CharacterInfo/NanquimImage
@onready var nanquim_label: Label = $LeftPage/CharacterInfo/NanguimLabel
@onready var capacity_label: Label = $LeftPage/CharacterInfo/CapacityLabel
@onready var matrix_pairs: Array[Dictionary] = [
	{"talent": $RightPage/Matrix/Rows/T1/TalentTile, "print": $RightPage/Matrix/Rows/T1/X1, "line": $RightPage/Matrix/Rows/T1/Connector/Line},
	{"talent": $RightPage/Matrix/Rows/T2/TalentTile, "print": $RightPage/Matrix/Rows/T2/X2, "line": $RightPage/Matrix/Rows/T2/Connector/Line},
	{"talent": $RightPage/Matrix/Rows/T3/TalentTile, "print": $RightPage/Matrix/Rows/T3/X3, "line": $RightPage/Matrix/Rows/T3/Connector/Line},
	{"talent": $RightPage/Matrix/Rows/T4/TalentTile, "print": $RightPage/Matrix/Rows/T4/X4, "line": $RightPage/Matrix/Rows/T4/Connector/Line},
]

var linked_prints: Dictionary = {}
var selected_talent := 0
var pending_relic: Dictionary = {}
var cursor_print: TextureRect

func _ready() -> void:
	linked_prints = GameState.linked_prints.duplicate(true)
	_on_talent_selected(0)
	for pair in matrix_pairs:
		for tile in [pair["talent"], pair["print"]]:
			tile.connect("relic_dropped", _on_relic_dropped)
			tile.connect("selected", _on_matrix_tile_selected)
	for card in collection_cards:
		card.connect("selected", _on_collection_card_selected)
	_refresh_nanquim_ui()
	_refresh_linked_prints()

func _process(_delta: float) -> void:
	if is_instance_valid(cursor_print):
		cursor_print.global_position = get_global_mouse_position() + Vector2(12, 12)

func _on_collection_card_selected(relic_id: String, display_name: String, description: String) -> void:
	for card in collection_cards:
		if card.get("relic_id") != relic_id:
			continue
		if not card.get("can_drag") or card.get("print_icon") == null:
			return
		pending_relic = {
			"relic_id": relic_id,
			"display_name": display_name,
			"description": description,
			"icon": card.get("print_icon"),
		}
		_show_cursor_print(card.get("print_icon"))
		return

func _show_cursor_print(texture: Texture2D) -> void:
	if is_instance_valid(cursor_print):
		cursor_print.queue_free()
	cursor_print = TextureRect.new()
	cursor_print.texture = texture
	cursor_print.custom_minimum_size = Vector2(96, 104)
	cursor_print.size = cursor_print.custom_minimum_size
	cursor_print.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	cursor_print.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cursor_print.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cursor_print.z_index = 100
	add_child(cursor_print)

func _clear_pending_relic() -> void:
	pending_relic.clear()
	if is_instance_valid(cursor_print):
		cursor_print.queue_free()
	cursor_print = null

func _on_relic_dropped(slot_id: String, relic_data: Dictionary) -> void:
	var slot_index := _slot_index(slot_id)
	if slot_index < 0:
		return
	var canonical_id := "x%d" % (slot_index + 1)
	var previous: Dictionary = linked_prints.get(canonical_id, {})
	if previous.get("relic_id") == relic_data.get("relic_id"):
		return
	var proposed := linked_prints.duplicate(true)
	proposed[canonical_id] = relic_data
	var required_charges := _count_linked_prints(proposed)
	if required_charges > GameState.MAX_NANQUIM_CHARGES:
		return
	linked_prints = proposed
	_refresh_linked_prints()
	_refresh_nanquim_ui()
	_clear_pending_relic()

func _count_linked_prints(prints: Dictionary) -> int:
	return prints.size()

func _refresh_linked_prints() -> void:
	for index in range(matrix_pairs.size()):
		var pair: Dictionary = matrix_pairs[index]
		var relic_data: Dictionary = linked_prints.get("x%d" % (index + 1), {})
		if relic_data.is_empty():
			pair["talent"].call("clear_relic")
			pair["print"].call("clear_relic")
			pair["line"].visible = false
		else:
			pair["talent"].call("set_relic", relic_data, false)
			pair["print"].call("set_relic", relic_data, true)
			pair["line"].visible = true
	var saci_uses_left := maxi(0, GameState.MAX_NANQUIM_CHARGES - _count_linked_prints(linked_prints))
	saci_card.call("set_uses_left", saci_uses_left)

func _available_nanquim_charges() -> int:
	var enabled_prints := 0
	for card in collection_cards:
		if card.get("can_drag") and card.get("print_icon") != null:
			enabled_prints += 1
	return clampi(GameState.MAX_NANQUIM_CHARGES - enabled_prints, 0, GameState.MAX_NANQUIM_CHARGES)

func _refresh_nanquim_ui() -> void:
	var charges := _available_nanquim_charges()
	var texture_index := clampi(charges, 0, NANQUIM_TEXTURES.size() - 1)
	nanquim_image.texture = NANQUIM_TEXTURES[texture_index]
	nanquim_image.visible = true
	nanquim_label.text = "NANQUIM"
	capacity_label.text = "%d / %d" % [charges, GameState.MAX_NANQUIM_CHARGES]

func _slot_index(slot_id: String) -> int:
	if slot_id.length() < 2 or not slot_id.begins_with("x"):
		return -1
	var index := int(slot_id.substr(1)) - 1
	return index if index >= 0 and index < matrix_pairs.size() else -1

func _on_matrix_tile_selected(slot_id: String) -> void:
	var index := _slot_index(slot_id)
	if index >= 0:
		if not pending_relic.is_empty():
			_on_relic_dropped(slot_id, pending_relic.duplicate(true))
			_clear_pending_relic()
		_on_talent_selected(index)

func _on_talent_selected(index: int) -> void:
	if index < 0 or index >= TALENT_INFO.size():
		return
	selected_talent = index

func _on_clear_pressed() -> void:
	linked_prints.clear()
	_refresh_linked_prints()
	_on_talent_selected(selected_talent)

func _on_back_pressed() -> void:
	SceneManager.load_scene("res://scenes/world/world_map.tscn")

func _on_confirm_pressed() -> void:
	GameState.linked_prints = linked_prints.duplicate(true)
	GameState.set_flag("relic_preparation_confirmed", true)
	preparation_confirmed.emit(linked_prints.duplicate(true))
	SceneManager.load_scene("res://scenes/world/world_map.tscn")
