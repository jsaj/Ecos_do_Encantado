extends Node

const XP_MULTIPLIER := 1.1
const LEVEL_UP_HP_BONUS := 10
const MAX_NANQUIM_CHARGES := 4

var player := _new_player()
var nanquim_charges := MAX_NANQUIM_CHARGES
var attributes := {"force": 10, "dexterity": 10, "intellect": 10, "vigor": 10, "luck": 10, "spirit": 10}
var inventory: Array[String] = []
var linked_prints: Dictionary = {}
var party: Array[String] = []
var current_region := ""
var current_quest := ""
var flags: Dictionary = {}
var choices_made: Array[String] = []
var karma := 0
var time := {"day": 1, "hour": 8, "minute": 0, "season": "primavera"}
var reputation := {"aldeia_das_aguas": 0, "curupiras": 0, "bandeirantes_fantasmas": 0}
var in_combat := false
var current_enemy := ""
var turn_count := 0

func _new_player() -> Dictionary:
	return {"name": "Aventureiro", "hp": 100, "max_hp": 100, "energy": 20, "max_energy": 20, "gold": 25, "level": 1, "xp": 0, "xp_next_level": 100}

func reset_game() -> void:
	player = _new_player()
	nanquim_charges = MAX_NANQUIM_CHARGES
	attributes = {"force": 10, "dexterity": 10, "intellect": 10, "vigor": 10, "luck": 10, "spirit": 10}
	inventory.clear()
	linked_prints.clear()
	party.clear()
	current_region = ""
	current_quest = ""
	flags.clear()
	choices_made.clear()
	karma = 0
	time = {"day": 1, "hour": 8, "minute": 0, "season": "primavera"}
	reputation = {"aldeia_das_aguas": 0, "curupiras": 0, "bandeirantes_fantasmas": 0}
	in_combat = false
	current_enemy = ""
	turn_count = 0

func get_nanquim_charges() -> int:
	return clampi(nanquim_charges, 0, MAX_NANQUIM_CHARGES)

func set_nanquim_charges(value: int) -> void:
	nanquim_charges = clampi(value, 0, MAX_NANQUIM_CHARGES)

func spend_nanquim_charges(amount: int = 1) -> bool:
	if amount < 0 or get_nanquim_charges() < amount:
		return false
	nanquim_charges -= amount
	return true

func set_flag(key: String, value: bool = true) -> void:
	flags[key] = value

func get_flag(key: String) -> bool:
	return flags.get(key, false)

func add_gold(amount: int) -> void:
	player.gold += amount

func spend_gold(amount: int) -> bool:
	if amount < 0 or player.gold < amount:
		return false
	player.gold -= amount
	return true

func add_xp(amount: int) -> void:
	player.xp += amount
	while player.xp >= player.xp_next_level:
		player.xp -= player.xp_next_level
		player.level += 1
		player.xp_next_level = maxi(1, roundi(player.xp_next_level * XP_MULTIPLIER))
		player.max_hp += LEVEL_UP_HP_BONUS
		player.hp = player.max_hp

func advance_time(minutes: int) -> void:
	var total_minutes: int = time.minute + minutes
	time.minute = posmod(total_minutes, 60)
	var total_hours: int = time.hour + floori(float(total_minutes) / 60.0)
	time.hour = posmod(total_hours, 24)
	time.day += floori(float(total_hours) / 24.0)
