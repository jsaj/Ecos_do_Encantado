extends Control

signal preparation_confirmed(linked_prints: Dictionary)

const TALENT_INFO := [
	{"name": "GOLPE DE CAJADO", "description": "+1 Nanguim por acerto. Um golpe firme que aproveita o impulso do cajado."},
	{"name": "ESQUIVA FLUIDA", "description": "+1 Nanguim por esquiva. Um passo leve evita o ataque e mantém o ritmo."},
	{"name": "POSTURA DE GUARDA", "description": "+1 Nanguim por bloqueio. A postura firme reduz o impacto dos ataques."},
	{"name": "ARRANQUE RÁPIDO", "description": "+1 Nanguim ao se mover. Um avanço rápido reposiciona a personagem."},
]

@onready var details_title: Label = $RightPage/Details/Title
@onready var details_text: Label = $RightPage/Details/Text
@onready var saci_card: TextureButton = $LeftPage/Collection/Cards/Saci
@onready var link_slots: Array = [
	$RightPage/Matrix/Rows/T1/X1,
	$RightPage/Matrix/Rows/T2/X2,
	$RightPage/Matrix/Rows/T3/X3,
	$RightPage/Matrix/Rows/T4/X4,
]

var linked_prints: Dictionary = {}
var selected_talent := 0

func _ready() -> void:
	_on_talent_selected(0)
	for slot in link_slots:
		slot.connect("relic_dropped", _on_relic_dropped)
	saci_card.connect("selected", _on_relic_selected)
	$LeftPage/Collection/Cards/Cuca.connect("selected", _on_relic_selected)
	$LeftPage/Collection/Cards/Boitata.connect("selected", _on_relic_selected)
	$LeftPage/Collection/Cards/Yara.connect("selected", _on_relic_selected)

func _on_relic_selected(_relic_id: String, display_name: String, description: String) -> void:
	details_title.text = display_name
	details_text.text = description

func _on_relic_dropped(slot_id: String, relic_data: Dictionary) -> void:
	var previous: Dictionary = linked_prints.get(slot_id, {})
	var active_uses := 0
	for assigned in linked_prints.values():
		if assigned.get("relic_id") == relic_data.get("relic_id"):
			active_uses += 1
	if previous.get("relic_id") == relic_data.get("relic_id"):
		return
	if active_uses >= 3:
		details_title.text = "MATRIZ ESGOTADA"
		details_text.text = "Esta xilogravura já está vinculada em todos os usos disponíveis."
		return
	linked_prints[slot_id] = relic_data
	var slot_index := _slot_index(slot_id)
	if slot_index >= 0:
		link_slots[slot_index].call("set_relic", relic_data)
	saci_card.call("set_uses_left", 3 - active_uses - 1)
	details_title.text = "%s VINCULADA" % str(relic_data.get("display_name", "MATRIZ")).to_upper()
	details_text.text = "A matriz foi conectada ao talento %s." % TALENT_INFO[slot_index]["name"] if slot_index >= 0 else "Matriz vinculada."

func _slot_index(slot_id: String) -> int:
	for index in range(4):
		if slot_id == "x%d" % (index + 1):
			return index
	return -1

func _on_talent_selected(index: int) -> void:
	if index < 0 or index >= TALENT_INFO.size():
		return
	selected_talent = index
	details_title.text = TALENT_INFO[index]["name"]
	details_text.text = TALENT_INFO[index]["description"]

func _on_talent_1_pressed() -> void:
	_on_talent_selected(0)

func _on_talent_2_pressed() -> void:
	_on_talent_selected(1)

func _on_talent_3_pressed() -> void:
	_on_talent_selected(2)

func _on_talent_4_pressed() -> void:
	_on_talent_selected(3)

func _on_clear_pressed() -> void:
	linked_prints.clear()
	for slot in link_slots:
		slot.call("clear_relic")
	saci_card.call("set_uses_left", 3)
	_on_talent_selected(selected_talent)

func _on_back_pressed() -> void:
	SceneManager.load_scene("res://scenes/world/world_map.tscn")

func _on_confirm_pressed() -> void:
	GameState.linked_prints = linked_prints.duplicate(true)
	GameState.set_flag("relic_preparation_confirmed", true)
	preparation_confirmed.emit(linked_prints.duplicate(true))
	SceneManager.load_scene("res://scenes/world/world_map.tscn")
