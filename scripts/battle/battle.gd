extends Control

signal action_selected(action_id: String)
signal battle_finished(victory: bool)

const DEFAULT_BACKGROUND: Texture2D = preload("res://assets/art/backgrounds/bg_boss_forest.jpg")
const DEFAULT_PLAYER_ART: Texture2D = preload("res://assets/art/characters/Persons/person_aninha.png")
const DEFAULT_ENEMY_ART: Texture2D = preload("res://assets/art/characters/Enemy/enemy_cuca.png")
const PORTRAIT_FRAME: Texture2D = preload("res://assets/art/ui/ui_moldura_char.png")
const WORLD_SCENE_PATH := "res://scenes/world/world_map.tscn"
const MAX_SKILLS := 5

# Projecao isometrica 2:1. ISO_ORIGIN e o ponto da tela correspondente ao
# centro da arena (mundo 0,0); as bases convertem mundo -> tela.
const ISO_ORIGIN := Vector2(960.0, 445.0)
const ISO_BASIS_X := Vector2(1.0, 0.5)
const ISO_BASIS_Y := Vector2(-1.0, 0.5)

# A arena e um retangulo no plano do chao; na tela ele aparece como losango.
const ARENA_WORLD := Rect2(-400.0, -270.0, 800.0, 540.0)

const PLAYER_MOVE_SPEED := 320.0
const PLAYER_BODY_SIZE := Vector2(80.0, 130.0)
const ENEMY_BODY_SIZE := Vector2(145.0, 122.0)
const ENEMY_BITE_RANGE := 150.0
const ENEMY_TAIL_RANGE := 215.0

# Memoria tatica da Cuca: comportamento antigo perde peso com o tempo.
const READ_MEMORY_SECONDS := 9.0
const MIN_POUNCE_LEAD := 0.06
const MAX_POUNCE_LEAD := 0.38

# Altura em que comeca a faixa de interface inferior (icones e habilidades).
const UI_TOP := 850.0

const SKILLS: Array[Dictionary] = [
	{"id": "staff_strike", "name": "Golpe de cajado", "damage": 16, "heal": 0, "range": 190.0, "description": "Um golpe direto contra a Cuca."},
	{"id": "root_trap", "name": "Laço de raízes", "damage": 13, "heal": 0, "range": 350.0, "description": "Prende a inimiga com raízes da mata."},
	{"id": "light_bolt", "name": "Disparo de luz", "damage": 22, "heal": 0, "range": 640.0, "description": "Um ataque forte que consome energia."},
	{"id": "healing_song", "name": "Canto de cura", "damage": 0, "heal": 18, "range": 0.0, "description": "Recupera parte da vida de Aninha."},
	{"id": "companion_call", "name": "Chamado aliado", "damage": 18, "heal": 0, "range": 430.0, "description": "O companheiro ataca junto."},
]

@export_group("Imagens da batalha")
@export var background_texture: Texture2D = DEFAULT_BACKGROUND
@export var player_texture: Texture2D = DEFAULT_PLAYER_ART
@export var companion_texture: Texture2D
@export var enemy_texture: Texture2D = DEFAULT_ENEMY_ART

@export_group("Personagens")
@export var player_name := "Aninha"
@export var companion_name := "Companheiro"
@export var enemy_name := "Cuca"
@export_range(1, 999, 1) var player_max_hp := 100
@export_range(1, 999, 1) var enemy_max_hp := 120

var player_hp := 100
var enemy_hp := 120
var _battle_is_over := false
var _enemy_phase_two := false
var _enemy_guarding := false
var _enemy_state := "pursuing"
var _enemy_state_timer := 0.0
var _enemy_attack_cooldown := 0.75
var _enemy_ai_timer := 0.0
var _enemy_attack_kind := ""
var _enemy_attack_target := Vector2.ZERO
var _enemy_rng := RandomNumberGenerator.new()

# Posicoes no plano do chao (mundo isometrico), nao na tela.
var _player_position := Vector2(-210.0, 60.0)
var _player_destination := Vector2(-210.0, 60.0)
var _enemy_position := Vector2(250.0, -90.0)

var _player_melee_streak := 0
# --- Memoria tatica da Cuca (aprende com o comportamento do jogador) ---
var _combat_time := 0.0
var _player_last_position := Vector2(-210.0, 60.0)
var _player_velocity := Vector2.ZERO
var _player_idle_time := 0.0
var _player_last_attack_time := -99.0
var _read_ranged := 0.0
var _read_melee := 0.0
var _read_heal := 0.0
var _read_movement := 0.0
var _read_circle_left := 0.0
var _read_circle_right := 0.0
var _heal_punish_timer := 0.0
var _pounce_lead := 0.14
var _boss_counter_ready := false
var _last_enemy_action := ""
var _action_cooldowns := {
	"pursue": 0.0,
	"bite": 0.0,
	"tail": 0.0,
	"pounce": 0.0,
	"guard": 0.0,
	"retreat": 0.0,
}
var _skill_buttons: Array[Button] = []
var _background_view: TextureRect
var _player_stage_image: Sprite2D
var _enemy_stage_image: Sprite2D
var _player_stage_placeholder: Control
var _enemy_stage_placeholder: Control
var _player_ground_marker: Panel
var _enemy_ground_marker: Panel
var _player_portrait: TextureRect
var _companion_portrait: TextureRect
var _player_portrait_placeholder: Label
var _companion_portrait_placeholder: Label
var _player_health_panel: Control
var _enemy_health_panel: Control
var _player_health_bar: ProgressBar
var _enemy_health_bar: ProgressBar
var _player_health_label: Label
var _enemy_health_label: Label
var _battle_message: Label
var _file_dialog: FileDialog

func _ready() -> void:
	if background_texture == null:
		background_texture = DEFAULT_BACKGROUND
	if player_texture == null:
		player_texture = DEFAULT_PLAYER_ART
	if enemy_texture == null:
		enemy_texture = DEFAULT_ENEMY_ART
	# O controle raiz nao pode consumir cliques: assim um clique na arena chega
	# em _unhandled_input e move a personagem.
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_enemy_rng.randomize()
	_player_last_position = _player_position
	player_hp = player_max_hp
	enemy_hp = enemy_max_hp
	GameState.in_combat = true
	GameState.current_enemy = enemy_name.to_lower()
	GameState.turn_count = 0
	_build_battle_screen()
	_sync_combatant_positions()
	_update_health_bars()

func _exit_tree() -> void:
	GameState.in_combat = false
	GameState.current_enemy = ""

# --- Conversao mundo <-> tela (isometrica 2:1) --------------------------------

func _world_to_screen(world: Vector2) -> Vector2:
	return ISO_ORIGIN + ISO_BASIS_X * world.x + ISO_BASIS_Y * world.y

func _screen_to_world(screen: Vector2) -> Vector2:
	var local := screen - ISO_ORIGIN
	# Inverso de: sx = wx - wy ; sy = (wx + wy) / 2
	return Vector2(local.y + local.x * 0.5, local.y - local.x * 0.5)

func _arena_screen_polygon() -> PackedVector2Array:
	return PackedVector2Array([
		_world_to_screen(Vector2(ARENA_WORLD.position.x, ARENA_WORLD.position.y)),
		_world_to_screen(Vector2(ARENA_WORLD.end.x, ARENA_WORLD.position.y)),
		_world_to_screen(Vector2(ARENA_WORLD.end.x, ARENA_WORLD.end.y)),
		_world_to_screen(Vector2(ARENA_WORLD.position.x, ARENA_WORLD.end.y)),
	])

# --- Entrada ------------------------------------------------------------------

func _unhandled_input(event: InputEvent) -> void:
	if _battle_is_over or not (event is InputEventMouseButton):
		return
	var mouse_event := event as InputEventMouseButton
	if mouse_event.button_index != MOUSE_BUTTON_LEFT or not mouse_event.pressed:
		return
	# Cliques na faixa de interface (icones/habilidades) nao movem a personagem.
	if mouse_event.position.y >= UI_TOP:
		return
	var world_target := _screen_to_world(mouse_event.position)
	_player_destination = _clamp_arena_position(world_target, 70.0, 70.0)
	_battle_message.text = "Aninha está caminhando para o ponto escolhido. Clique na arena para mudar a rota."
	get_viewport().set_input_as_handled()

func _process(delta: float) -> void:
	if _battle_is_over:
		return
	_combat_time += delta
	_handle_keyboard_movement(delta)
	_player_position = _player_position.move_toward(_player_destination, PLAYER_MOVE_SPEED * delta)
	_update_player_read(delta)
	_enemy_attack_cooldown = maxf(0.0, _enemy_attack_cooldown - delta)
	_enemy_ai_timer -= delta

	if _enemy_state == "telegraphing":
		_update_enemy_telegraph(delta)
	elif _enemy_state == "dashing":
		_update_enemy_dash(delta)
	elif _enemy_state == "retreating":
		_update_enemy_retreat(delta)
	elif _enemy_state == "guarding":
		_enemy_state_timer -= delta
		if _enemy_state_timer <= 0.0:
			_enemy_guarding = false
			_enemy_state = "pursuing"
			_enemy_attack_cooldown = 0.3
	elif _enemy_state == "recovering":
		_enemy_state_timer -= delta
		if _enemy_state_timer <= 0.0:
			if _boss_counter_ready:
				_boss_counter_ready = false
				_begin_enemy_attack("tail")
			else:
				_enemy_state = "pursuing"
	else:
		_update_enemy_decision(delta)

	_sync_combatant_positions()

# Setas/WASD movem na tela (cima, baixo, esquerda, direita) e a direcao e
# convertida para o plano isometrico antes de deslocar a personagem.
func _handle_keyboard_movement(delta: float) -> void:
	var direction := Vector2(
		Input.get_axis("ui_left", "ui_right"),
		Input.get_axis("ui_up", "ui_down")
	)
	if direction == Vector2.ZERO:
		return
	direction = direction.normalized()
	var world_direction := Vector2(
		direction.y + direction.x * 0.5,
		direction.y - direction.x * 0.5
	)
	_player_position = _clamp_arena_position(_player_position + world_direction * PLAYER_MOVE_SPEED * delta, 70.0, 70.0)
	_player_destination = _player_position

# --- Inteligencia da Cuca -----------------------------------------------------

func _update_player_read(delta: float) -> void:
	# A Cuca mede a velocidade real de Aninha e o quanto ela circula ao redor.
	var instant_velocity := (_player_position - _player_last_position) / maxf(delta, 0.0001)
	_player_velocity = _player_velocity.lerp(instant_velocity, minf(1.0, delta * 10.0))
	_player_last_position = _player_position

	if _player_velocity.length() < 26.0:
		_player_idle_time += delta
	else:
		_player_idle_time = 0.0
		var to_player := (_player_position - _enemy_position).normalized()
		var tangent := Vector2(-to_player.y, to_player.x)
		var side := signf(_player_velocity.dot(tangent))
		if side > 0.0:
			_read_circle_right += delta * 0.8
		elif side < 0.0:
			_read_circle_left += delta * 0.8
		_read_movement += delta

	# Esquecimento gradual: a Cuca valoriza o que Aninha fez nos ultimos segundos.
	var decay := delta / READ_MEMORY_SECONDS
	_read_ranged = maxf(0.0, _read_ranged - decay * 0.7)
	_read_melee = maxf(0.0, _read_melee - decay * 0.7)
	_read_heal = maxf(0.0, _read_heal - decay * 0.5)
	_read_movement = maxf(0.0, _read_movement - decay * 0.9)
	_read_circle_left = maxf(0.0, _read_circle_left - decay * 0.8)
	_read_circle_right = maxf(0.0, _read_circle_right - decay * 0.8)

	_heal_punish_timer = maxf(0.0, _heal_punish_timer - delta)
	for action in _action_cooldowns:
		_action_cooldowns[action] = maxf(0.0, _action_cooldowns[action] - delta)

func _ranged_preference() -> float:
	var total := _read_ranged + _read_melee
	if total < 0.25:
		return 0.35
	return clampf(_read_ranged / total, 0.0, 1.0)

func _melee_preference() -> float:
	return 1.0 - _ranged_preference()

func _mobility_read() -> float:
	return clampf(_read_movement / 2.4, 0.0, 1.0)

func _heal_read() -> float:
	return clampf(_read_heal / 2.0, 0.0, 1.0)

func _dodge_bias() -> float:
	var total := _read_circle_left + _read_circle_right
	if total < 0.15:
		return 0.0
	return clampf((_read_circle_right - _read_circle_left) / total, -1.0, 1.0)

func _predict_player_position(lead: float) -> Vector2:
	var predicted := _player_position + _player_velocity * lead
	# Se Aninha sempre esquiva para o mesmo lado, a Cuca corta essa rota.
	var side := _dodge_bias()
	if absf(side) > 0.25:
		var to_player := (_player_position - _enemy_position).normalized()
		var tangent := Vector2(-to_player.y, to_player.x)
		predicted += tangent * side * 26.0
	return _clamp_arena_position(predicted, 70.0, 70.0)

func _observe_player_skill(skill_id: String, skill_range: float) -> void:
	_player_last_attack_time = _combat_time
	if skill_id == "healing_song":
		_read_heal += 1.5
		_heal_punish_timer = 1.6
		# Curar e um convite: a Cuca encurta o intervalo e tenta punir.
		if _enemy_state != "telegraphing" and _enemy_state != "dashing" and _enemy_state != "guarding":
			_enemy_attack_cooldown = minf(_enemy_attack_cooldown, 0.12)
		return
	if skill_range >= 300.0:
		_read_ranged += 1.0
	else:
		_read_melee += 1.0
	if _player_position.distance_to(_enemy_position) > 340.0:
		_read_ranged += 0.5

func _update_enemy_decision(delta: float) -> void:
	var distance_to_player := _enemy_position.distance_to(_player_position)
	if _enemy_ai_timer > 0.0:
		_execute_pursuit(delta, distance_to_player)
		return
	_enemy_ai_timer = _enemy_rng.randf_range(0.2, 0.34)

	if _enemy_attack_cooldown > 0.0:
		_execute_pursuit(delta, distance_to_player)
		return

	var scores := _score_enemy_actions(distance_to_player)
	var action := _choose_weighted_action(scores)
	_execute_enemy_action(action, distance_to_player, delta)

func _score_enemy_actions(distance_to_player: float) -> Dictionary:
	var ranged := _ranged_preference()
	var melee := _melee_preference()
	var healer := _heal_read()
	var mobility := _mobility_read()

	var scores := {
		"pursue": 1.0 + ranged * 1.4,
		"bite": 0.0,
		"tail": 0.0,
		"pounce": 0.0,
		"guard": 0.0,
		"retreat": 0.0,
	}

	# Acoes liberadas pela distancia atual.
	if distance_to_player <= ENEMY_BITE_RANGE:
		scores["bite"] = 2.1 + melee * 0.7
	if distance_to_player <= ENEMY_TAIL_RANGE:
		scores["tail"] = 1.5 + melee * 1.3
	if distance_to_player <= 430.0:
		scores["pounce"] = 1.0 + ranged * 1.5 + mobility * 0.4

	# Punir o habito de cura.
	if _heal_punish_timer > 0.0:
		scores["pounce"] += 2.2 + healer * 0.8
		scores["pursue"] += 0.7

	# Se Aninha repete golpes corpo a corpo, a Cuca bloqueia e contra-ataca.
	if _player_melee_streak >= 2:
		scores["guard"] += 1.5 + melee * 1.5
		scores["tail"] += 0.7 + melee * 0.5
		scores["retreat"] += 0.6 * melee

	# Se Aninha fica longe atirando, a Cuca encurrala contra a borda.
	if distance_to_player > 380.0:
		scores["pursue"] += 1.1 * ranged
		scores["pounce"] += 0.5 * ranged
	var edge_distance := minf(
		minf(_player_position.x - ARENA_WORLD.position.x, ARENA_WORLD.end.x - _player_position.x),
		minf(_player_position.y - ARENA_WORLD.position.y, ARENA_WORLD.end.y - _player_position.y)
	)
	if edge_distance < 90.0:
		scores["pounce"] += 0.6
		scores["pursue"] += 0.4

	# Jogador parado ou sem atacar: pressionar.
	if _player_idle_time > 2.2:
		scores["pursue"] += 1.0
		scores["pounce"] += 0.4
	if _combat_time - _player_last_attack_time > 3.5:
		scores["pursue"] += 0.8
		scores["pounce"] += 0.3

	# Fase 2: mais agressiva.
	if _enemy_phase_two:
		scores["pounce"] += 0.6
		scores["bite"] += 0.3
		scores["tail"] += 0.3

	# Evitar repetir a mesma acao.
	match _last_enemy_action:
		"bite":
			scores["bite"] *= 0.5
		"tail":
			scores["tail"] *= 0.45
		"pounce":
			scores["pounce"] *= 0.55
		"guard":
			scores["guard"] *= 0.35
		"retreat":
			scores["retreat"] *= 0.5

	for action in scores:
		if _action_cooldowns[action] > 0.0:
			scores[action] = 0.0

	if scores.values().max() <= 0.0:
		scores["pursue"] = 1.0
	return scores

func _choose_weighted_action(scores: Dictionary) -> String:
	var best := "pursue"
	var best_score := -1.0
	var second := ""
	var second_score := -1.0
	for action in scores:
		var value: float = scores[action]
		if value > best_score:
			second = best
			second_score = best_score
			best = action
			best_score = value
		elif value > second_score:
			second = action
			second_score = value
	# Pequena variacao: as vezes escolhe a segunda melhor para nao ser previsivel.
	if second != "" and second_score > 0.0 and _enemy_rng.randf() < 0.2:
		return second
	return best

func _execute_enemy_action(action: String, distance_to_player: float, delta: float) -> void:
	match action:
		"bite", "tail", "pounce":
			_begin_enemy_attack(action)
		"guard":
			_begin_enemy_guard()
		"retreat":
			_begin_enemy_retreat()
		_:
			_enemy_state = "pursuing"
			_execute_pursuit(delta, distance_to_player)

func _execute_pursuit(delta: float, distance_to_player: float) -> void:
	if distance_to_player <= ENEMY_BITE_RANGE:
		return
	var ranged := _ranged_preference()
	var speed := 145.0 + ranged * 60.0
	if _enemy_phase_two:
		speed += 35.0
	var target := _player_position
	if ranged > 0.45:
		# Mira onde Aninha vai estar, nao onde ela esta, e fecha o cerco.
		target = _predict_player_position(0.2)
		var toward_center := (ARENA_WORLD.get_center() - _player_position).normalized()
		target += toward_center * 20.0
	var direction := (target - _enemy_position).normalized()
	if direction == Vector2.ZERO:
		return
	_enemy_position += direction * minf(speed * delta, distance_to_player - ENEMY_BITE_RANGE)
	_enemy_position = _clamp_arena_position(_enemy_position, 80.0, 80.0)

func _begin_enemy_attack(attack_kind: String) -> void:
	_enemy_attack_kind = attack_kind
	_enemy_state = "telegraphing"
	_enemy_guarding = false
	_last_enemy_action = attack_kind
	_action_cooldowns[attack_kind] = 2.8 if attack_kind == "tail" else 1.9
	match attack_kind:
		"bite":
			_enemy_attack_target = _predict_player_position(0.08)
			_enemy_state_timer = 0.42
			_battle_message.text = "A Cuca mede a distância e prepara uma mordida."
		"tail":
			_enemy_attack_target = _enemy_position
			_enemy_state_timer = 0.55
			_battle_message.text = "A Cuca gira a cauda para varrer a área. Saia do alcance!"
		"pounce":
			_enemy_attack_target = _predict_player_position(_pounce_lead)
			_enemy_state_timer = 0.36
			if _heal_punish_timer > 0.0:
				_battle_message.text = "A Cuca fareja a cura de Aninha e prepara uma punição!"
			elif _pounce_lead > 0.24:
				_battle_message.text = "A Cuca antecipa a esquiva de Aninha e salta para o lado que ela costuma ir!"
			else:
				_battle_message.text = "A Cuca mira o movimento de Aninha e salta!"

func _update_enemy_telegraph(delta: float) -> void:
	_enemy_state_timer -= delta
	if _enemy_attack_kind == "pounce":
		# Rastreia parcialmente a mira: esquivas muito cedo sao punidas.
		var tracked := _predict_player_position(_pounce_lead * 0.45)
		_enemy_attack_target = _enemy_attack_target.lerp(tracked, minf(1.0, delta * 2.8))
	if _enemy_state_timer > 0.0:
		return
	if _enemy_attack_kind == "pounce":
		_enemy_attack_target = _predict_player_position(_pounce_lead)
		_enemy_state = "dashing"
		_enemy_state_timer = 0.32
	else:
		_resolve_enemy_attack()

func _update_enemy_dash(delta: float) -> void:
	_enemy_state_timer -= delta
	var remaining := _enemy_position.distance_to(_enemy_attack_target)
	if remaining > 6.0:
		var direction := (_enemy_attack_target - _enemy_position).normalized()
		var dash_speed := 560.0 if _enemy_phase_two else 470.0
		_enemy_position += direction * minf(dash_speed * delta, remaining)
		_enemy_position = _clamp_arena_position(_enemy_position, 80.0, 80.0)
	if _enemy_state_timer <= 0.0 or _enemy_position.distance_to(_enemy_attack_target) <= 6.0:
		_resolve_enemy_attack()

func _resolve_enemy_attack() -> void:
	var distance_to_player := _enemy_position.distance_to(_player_position)
	var attack_range := ENEMY_BITE_RANGE
	var damage := 12
	match _enemy_attack_kind:
		"tail":
			attack_range = ENEMY_TAIL_RANGE
			damage = 18
		"pounce":
			attack_range = 195.0
			damage = 15
	if _enemy_phase_two:
		damage += 4
	if distance_to_player <= attack_range:
		player_hp = maxi(0, player_hp - damage)
		_battle_message.text = "A Cuca acerta %s e causa %d de dano." % [_enemy_attack_name(), damage]
		_pounce_lead = maxf(MIN_POUNCE_LEAD, _pounce_lead - 0.02)
		_update_health_bars()
		if player_hp == 0:
			_finish_battle(false, "Aninha foi derrotada. Tente outra estratégia.")
			return
	else:
		_battle_message.text = "Aninha esquivou do ataque da Cuca!"
		# A Cuca aprende com a esquiva: antecipa mais o movimento na proxima.
		_pounce_lead = minf(MAX_POUNCE_LEAD, _pounce_lead + 0.03)
		var attack_dir := (_player_position - _enemy_position).normalized()
		var tangent := Vector2(-attack_dir.y, attack_dir.x)
		var side := signf(_player_velocity.dot(tangent))
		if side > 0.0:
			_read_circle_right += 0.6
		elif side < 0.0:
			_read_circle_left += 0.6
	_enemy_state = "recovering"
	_enemy_state_timer = 0.5
	_enemy_attack_cooldown = 1.2 if _enemy_phase_two else 1.7

func _begin_enemy_guard() -> void:
	_enemy_guarding = true
	_enemy_state = "guarding"
	_enemy_state_timer = 1.0
	_action_cooldowns["guard"] = 4.0
	_last_enemy_action = "guard"
	_battle_message.text = "A Cuca se protege e observa o próximo golpe de Aninha."

func _begin_enemy_retreat() -> void:
	var direction_away := (_enemy_position - _player_position).normalized()
	if direction_away == Vector2.ZERO:
		direction_away = Vector2.RIGHT
	# Contra jogadores de corpo a corpo, recua enviesando para o lado contrario
	# ao movimento dele, criando espaco para o contra-ataque.
	if _melee_preference() > 0.5:
		var tangent := Vector2(-direction_away.y, direction_away.x)
		direction_away = (direction_away + tangent * _dodge_bias() * 0.4).normalized()
	var retreat_target := _clamp_arena_position(_enemy_position + direction_away * 210.0, 80.0, 80.0)
	_enemy_attack_target = retreat_target
	_enemy_state = "retreating"
	_enemy_state_timer = 0.75
	_action_cooldowns["retreat"] = 4.5
	_last_enemy_action = "retreat"
	_battle_message.text = "A Cuca recua mantendo Aninha sob observação."

func _update_enemy_retreat(delta: float) -> void:
	_enemy_state_timer -= delta
	_enemy_position = _enemy_position.move_toward(_enemy_attack_target, 280.0 * delta)
	if _enemy_state_timer <= 0.0 or _enemy_position.distance_to(_enemy_attack_target) < 8.0:
		_enemy_state = "recovering"
		_enemy_state_timer = 0.25
		_enemy_attack_cooldown = 0.4

func _enemy_attack_name() -> String:
	match _enemy_attack_kind:
		"tail":
			return "com a cauda"
		"pounce":
			return "com o salto"
		_:
			return "com uma mordida"

func _clamp_arena_position(position: Vector2, horizontal_margin: float, vertical_margin: float) -> Vector2:
	return Vector2(
		clampf(position.x, ARENA_WORLD.position.x + horizontal_margin, ARENA_WORLD.end.x - horizontal_margin),
		clampf(position.y, ARENA_WORLD.position.y + vertical_margin, ARENA_WORLD.end.y - vertical_margin)
	)

# --- Sincronizacao visual -----------------------------------------------------

func _sync_combatant_positions() -> void:
	var player_screen := _world_to_screen(_player_position)
	var enemy_screen := _world_to_screen(_enemy_position)

	_player_stage_image.position = player_screen - Vector2(0.0, PLAYER_BODY_SIZE.y * 0.5)
	_enemy_stage_image.position = enemy_screen - Vector2(0.0, ENEMY_BODY_SIZE.y * 0.5)
	_player_stage_placeholder.position = _player_stage_image.position - PLAYER_BODY_SIZE * 0.5
	_enemy_stage_placeholder.position = _enemy_stage_image.position - ENEMY_BODY_SIZE * 0.5

	_player_ground_marker.position = Vector2(
		player_screen.x - _player_ground_marker.size.x * 0.5,
		player_screen.y - _player_ground_marker.size.y * 0.5
	)
	_enemy_ground_marker.position = Vector2(
		enemy_screen.x - _enemy_ground_marker.size.x * 0.5,
		enemy_screen.y - _enemy_ground_marker.size.y * 0.5
	)

	# Profundidade isometrica: quem esta mais abaixo na tela fica na frente.
	_player_stage_image.z_index = 20 + int(player_screen.y)
	_enemy_stage_image.z_index = 20 + int(enemy_screen.y)
	_player_ground_marker.z_index = 10 + int(player_screen.y)
	_enemy_ground_marker.z_index = 10 + int(enemy_screen.y)

	# As barras de vida acompanham o personagem e ficam acima da cabeca.
	_position_health_panel(_player_health_panel, _player_position, PLAYER_BODY_SIZE)
	_position_health_panel(_enemy_health_panel, _enemy_position, ENEMY_BODY_SIZE)

func _position_health_panel(panel: Control, world_position: Vector2, body_size: Vector2) -> void:
	if not is_instance_valid(panel):
		return
	var screen_position := _world_to_screen(world_position)
	panel.position = Vector2(
		screen_position.x - panel.size.x * 0.5,
		screen_position.y - body_size.y - panel.size.y - 4.0
	)

# --- Construcao da tela -------------------------------------------------------

func _build_battle_screen() -> void:
	# Fundo exibido como no arquivo original: sem rotacao, espelhamento ou
	# corte. Se a proporcao da janela mudar, o quadro restante fica escuro.
	var backing := ColorRect.new()
	backing.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	backing.color = Color(0.05, 0.04, 0.03, 1.0)
	backing.mouse_filter = Control.MOUSE_FILTER_IGNORE
	backing.z_index = -110
	add_child(backing)

	_background_view = TextureRect.new()
	_background_view.name = "BattleBackground"
	_background_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_background_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_background_view.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_background_view.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_background_view.texture = background_texture
	_background_view.rotation = 0.0
	_background_view.scale = Vector2.ONE
	_background_view.flip_h = false
	_background_view.flip_v = false
	# z negativo para o chao isometrico (tambem negativo) desenhar por cima.
	_background_view.z_index = -100
	add_child(_background_view)

	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.08, 0.06, 0.04, 0.2)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shade.z_index = -90
	add_child(shade)

	_add_isometric_floor()

	_add_label(self, "CONFRONTO NA MATA", Rect2(650, 22, 620, 58), 38, Color(1.0, 0.88, 0.64), HORIZONTAL_ALIGNMENT_CENTER)
	_add_label(self, "CLIQUE NA ARENA OU USE AS SETAS PARA ANDAR  •  DESVIE DOS GOLPES E USE AS HABILIDADES NO ALCANCE CERTO", Rect2(400, 792, 1120, 30), 17, Color(1.0, 0.92, 0.76), HORIZONTAL_ALIGNMENT_CENTER)
	_add_button(self, "TROCAR FUNDO", Rect2(30, 28, 190, 54), 20, _on_change_background_pressed)
	_add_button(self, "VOLTAR", Rect2(1700, 28, 180, 54), 20, _on_return_pressed)

	_add_combatant_art(self, player_texture, false)
	_add_combatant_art(self, enemy_texture, true)

	# Barras de vida flutuantes: pequenas, acima de cada personagem.
	_add_floating_health_bar(self, player_name, Color(0.42, 0.7, 0.39), true)
	_add_floating_health_bar(self, enemy_name, Color(0.72, 0.25, 0.2), false)

	# Sem painel preto: cada icone/habilidade tem seu proprio container.
	_add_party_portrait(self, Rect2(24, 900, 92, 118), player_name, player_texture, true)
	_add_party_portrait(self, Rect2(128, 900, 92, 118), companion_name, companion_texture, false)

	_battle_message = _add_label(self, "Escolha uma habilidade para iniciar o confronto.", Rect2(520, 850, 880, 38), 19, Color(1.0, 0.9, 0.7), HORIZONTAL_ALIGNMENT_CENTER)
	_add_skill_bar()

	_file_dialog = FileDialog.new()
	_file_dialog.title = "Escolha a imagem de fundo"
	_file_dialog.file_mode = FileDialog.FILE_MODE_OPEN_FILE
	_file_dialog.access = FileDialog.ACCESS_FILESYSTEM
	_file_dialog.filters = PackedStringArray(["*.png ; PNG", "*.jpg, *.jpeg ; JPEG", "*.webp ; WebP"])
	_file_dialog.file_selected.connect(_on_background_file_selected)
	add_child(_file_dialog)

# Chao isometrico: losango translucido + grade, para deixar a perspectiva clara.
func _add_isometric_floor() -> void:
	var corners := _arena_screen_polygon()

	var floor_polygon := Polygon2D.new()
	floor_polygon.polygon = corners
	floor_polygon.color = Color(0.84, 0.73, 0.55, 0.16)
	floor_polygon.z_index = -20
	add_child(floor_polygon)

	var outline := Line2D.new()
	outline.points = corners + PackedVector2Array([corners[0]])
	outline.width = 3.0
	outline.default_color = Color(0.98, 0.86, 0.6, 0.55)
	outline.z_index = -18
	add_child(outline)

	var x := ARENA_WORLD.position.x
	while x <= ARENA_WORLD.end.x:
		_add_floor_line(
			_world_to_screen(Vector2(x, ARENA_WORLD.position.y)),
			_world_to_screen(Vector2(x, ARENA_WORLD.end.y))
		)
		x += 80.0
	var y := ARENA_WORLD.position.y
	while y <= ARENA_WORLD.end.y:
		_add_floor_line(
			_world_to_screen(Vector2(ARENA_WORLD.position.x, y)),
			_world_to_screen(Vector2(ARENA_WORLD.end.x, y))
		)
		y += 80.0

func _add_floor_line(from: Vector2, to: Vector2) -> void:
	var line := Line2D.new()
	line.points = PackedVector2Array([from, to])
	line.width = 1.0
	line.default_color = Color(0.95, 0.86, 0.68, 0.13)
	line.z_index = -19
	add_child(line)

func _add_combatant_art(parent: Control, texture: Texture2D, is_enemy: bool) -> void:
	var body_size := ENEMY_BODY_SIZE if is_enemy else PLAYER_BODY_SIZE
	var feet_world := _enemy_position if is_enemy else _player_position
	var feet_screen := _world_to_screen(feet_world)

	var marker := Panel.new()
	marker.size = Vector2(body_size.x * 0.55, 16.0)
	marker.position = Vector2(feet_screen.x - marker.size.x * 0.5, feet_screen.y - marker.size.y * 0.5)
	marker.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marker.add_theme_stylebox_override(
		"panel",
		_make_style(Color(0.13, 0.11, 0.08, 0.5), Color(0.6, 0.77, 0.43) if is_enemy else Color(0.88, 0.77, 0.55), 3, 12)
	)
	parent.add_child(marker)

	var image := Sprite2D.new()
	image.position = feet_screen - Vector2(0.0, body_size.y * 0.5)
	image.texture = texture
	_fit_sprite_to_bounds(image, body_size)
	parent.add_child(image)

	var placeholder := _add_panel(
		parent,
		Rect2(image.position - body_size * 0.5, body_size),
		Color(0.16, 0.2, 0.11, 0.92),
		Color(0.62, 0.53, 0.3),
		3,
		18
	)
	placeholder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	placeholder.visible = texture == null
	var character_name := enemy_name if is_enemy else player_name
	var placeholder_title := _add_label(placeholder, character_name.to_upper(), Rect2(8, 24, body_size.x - 16, 26), 15, Color(0.95, 0.85, 0.57), HORIZONTAL_ALIGNMENT_CENTER)
	placeholder_title.clip_text = true
	var placeholder_hint := _add_label(placeholder, "IMAGEM DO INIMIGO\nA DEFINIR" if is_enemy else "IMAGEM DO PERSONAGEM\nA DEFINIR", Rect2(10, 54, body_size.x - 20, 50), 11, Color(0.88, 0.83, 0.67), HORIZONTAL_ALIGNMENT_CENTER)
	placeholder_hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	if is_enemy:
		_enemy_stage_image = image
		_enemy_stage_placeholder = placeholder
		_enemy_ground_marker = marker
	else:
		_player_stage_image = image
		_player_stage_placeholder = placeholder
		_player_ground_marker = marker

func _add_floating_health_bar(parent: Control, character_name: String, fill_color: Color, is_player: bool) -> void:
	var holder := Control.new()
	holder.name = "PlayerHealthBar" if is_player else "EnemyHealthBar"
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	holder.size = Vector2(128.0, 35.0)
	holder.z_index = 2000
	parent.add_child(holder)

	var name_label := _add_label(holder, character_name, Rect2(0, 0, 128, 16), 12, Color(1.0, 0.93, 0.8), HORIZONTAL_ALIGNMENT_CENTER)
	name_label.add_theme_color_override("font_outline_color", Color(0.06, 0.04, 0.03, 1.0))
	name_label.add_theme_constant_override("outline_size", 4)

	var health_bar := ProgressBar.new()
	health_bar.position = Vector2(0, 17)
	health_bar.size = Vector2(128, 11)
	health_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	health_bar.show_percentage = false
	health_bar.max_value = player_max_hp if is_player else enemy_max_hp
	health_bar.add_theme_stylebox_override("background", _make_style(Color(0.12, 0.09, 0.07, 0.9), Color(0.55, 0.41, 0.26), 1, 5))
	health_bar.add_theme_stylebox_override("fill", _make_style(fill_color, fill_color.lightened(0.18), 1, 5))
	holder.add_child(health_bar)

	var value_label := _add_label(holder, "", Rect2(0, 15, 128, 16), 10, Color(1.0, 1.0, 1.0), HORIZONTAL_ALIGNMENT_CENTER)
	value_label.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.9))
	value_label.add_theme_constant_override("outline_size", 4)

	if is_player:
		_player_health_panel = holder
		_player_health_bar = health_bar
		_player_health_label = value_label
	else:
		_enemy_health_panel = holder
		_enemy_health_bar = health_bar
		_enemy_health_label = value_label

func _add_party_portrait(parent: Control, rect: Rect2, character_name: String, texture: Texture2D, is_player: bool) -> void:
	var frame := TextureRect.new()
	frame.position = rect.position
	frame.size = rect.size
	frame.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	frame.stretch_mode = TextureRect.STRETCH_SCALE
	frame.texture = PORTRAIT_FRAME
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(frame)

	var inset := 7.0
	var portrait := TextureRect.new()
	portrait.position = rect.position + Vector2(inset, inset)
	portrait.size = Vector2(rect.size.x - inset * 2.0, rect.size.y - 32.0)
	portrait.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	portrait.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	portrait.mouse_filter = Control.MOUSE_FILTER_IGNORE
	portrait.texture = texture
	parent.add_child(portrait)

	var placeholder := _add_label(parent, "IMAGEM", Rect2(portrait.position.x, portrait.position.y + portrait.size.y * 0.5 - 12.0, portrait.size.x, 24), 11, Color(0.35, 0.23, 0.15), HORIZONTAL_ALIGNMENT_CENTER)
	placeholder.visible = texture == null
	var name_label := _add_label(parent, character_name, Rect2(rect.position.x + 5, rect.position.y + rect.size.y - 24.0, rect.size.x - 10, 21), 12, Color(1.0, 0.9, 0.72), HORIZONTAL_ALIGNMENT_CENTER)
	name_label.clip_text = true
	if is_player:
		_player_portrait = portrait
		_player_portrait_placeholder = placeholder
	else:
		_companion_portrait = portrait
		_companion_portrait_placeholder = placeholder

func _add_skill_bar() -> void:
	var skill_width := 118.0
	var skill_height := 104.0
	var gap := 14.0
	var total_width := MAX_SKILLS * skill_width + (MAX_SKILLS - 1) * gap
	var start_x := (1920.0 - total_width) * 0.5
	for index in range(MAX_SKILLS):
		var skill: Dictionary = SKILLS[index]
		var button := Button.new()
		button.position = Vector2(start_x + index * (skill_width + gap), 908.0)
		button.size = Vector2(skill_width, skill_height)
		button.text = "%02d\n%s" % [index + 1, skill["name"].to_upper()]
		button.tooltip_text = skill["description"]
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.focus_mode = Control.FOCUS_NONE
		button.add_theme_font_size_override("font_size", 15)
		button.add_theme_color_override("font_color", Color(1.0, 0.92, 0.77))
		button.add_theme_stylebox_override("normal", _make_style(Color(0.36, 0.22, 0.13), Color(0.8, 0.61, 0.34), 3, 10))
		button.add_theme_stylebox_override("hover", _make_style(Color(0.48, 0.31, 0.18), Color(0.98, 0.77, 0.44), 3, 10))
		button.add_theme_stylebox_override("pressed", _make_style(Color(0.23, 0.17, 0.12), Color(0.98, 0.77, 0.44), 3, 10))
		button.pressed.connect(_on_skill_pressed.bind(index))
		add_child(button)
		_skill_buttons.append(button)

func _add_button(parent: Control, text: String, rect: Rect2, font_size: int, callback: Callable) -> Button:
	var button := Button.new()
	button.position = rect.position
	button.size = rect.size
	button.text = text
	# Sem foco: as setas controlam a personagem, nao a navegacao de botoes.
	button.focus_mode = Control.FOCUS_NONE
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color(1.0, 0.91, 0.73))
	button.add_theme_stylebox_override("normal", _make_style(Color(0.2, 0.15, 0.11, 0.92), Color(0.72, 0.55, 0.32), 2, 8))
	button.add_theme_stylebox_override("hover", _make_style(Color(0.35, 0.25, 0.16, 0.97), Color(0.96, 0.74, 0.42), 2, 8))
	button.pressed.connect(callback)
	parent.add_child(button)
	return button

func _add_label(parent: Control, text: String, rect: Rect2, font_size: int, color: Color, alignment: HorizontalAlignment) -> Label:
	var label := Label.new()
	label.position = rect.position
	label.size = rect.size
	label.text = text
	label.horizontal_alignment = alignment
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(label)
	return label

func _add_panel(parent: Control, rect: Rect2, fill: Color, border: Color, border_width: int, radius: int) -> Panel:
	var panel := Panel.new()
	panel.position = rect.position
	panel.size = rect.size
	panel.add_theme_stylebox_override("panel", _make_style(fill, border, border_width, radius))
	parent.add_child(panel)
	return panel

func _make_style(fill: Color, border: Color, border_width: int, radius: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.content_margin_left = 8.0
	style.content_margin_top = 6.0
	style.content_margin_right = 8.0
	style.content_margin_bottom = 6.0
	return style

func _update_health_bars() -> void:
	if not is_instance_valid(_player_health_bar):
		return
	_player_health_bar.max_value = player_max_hp
	_player_health_bar.value = player_hp
	_enemy_health_bar.max_value = enemy_max_hp
	_enemy_health_bar.value = enemy_hp
	_player_health_label.text = "%d/%d PV" % [player_hp, player_max_hp]
	_enemy_health_label.text = "%d/%d PV" % [enemy_hp, enemy_max_hp]

# --- Habilidades --------------------------------------------------------------

func _on_skill_pressed(index: int) -> void:
	if _battle_is_over or index < 0 or index >= SKILLS.size():
		return
	var skill: Dictionary = SKILLS[index]
	var skill_id: String = skill["id"]
	var skill_range: float = skill["range"]
	_observe_player_skill(skill_id, skill_range)
	if int(skill["damage"]) > 0 and _player_position.distance_to(_enemy_position) > skill_range:
		var approach_direction := (_player_position - _enemy_position).normalized()
		if approach_direction == Vector2.ZERO:
			approach_direction = Vector2.LEFT
		_player_destination = _clamp_arena_position(
			_enemy_position + approach_direction * maxf(45.0, skill_range - 35.0),
			70.0,
			70.0
		)
		_battle_message.text = "%s está fora de alcance. Aninha vai se aproximar." % skill["name"]
		return

	GameState.turn_count += 1
	action_selected.emit(skill_id)
	if skill_id == "staff_strike":
		_player_melee_streak += 1
	else:
		_player_melee_streak = 0
	var damage := int(skill["damage"])
	if _enemy_guarding and damage > 0:
		damage = maxi(1, floori(float(damage) * 0.5))
		_enemy_guarding = false
		_enemy_state = "recovering"
		_enemy_state_timer = 0.35
		_enemy_attack_cooldown = 0.5
		_boss_counter_ready = true
		_battle_message.text = "A Cuca bloqueia parte do golpe e se prepara para contra-atacar!"
	else:
		_battle_message.text = "%s!" % skill["name"]
	enemy_hp = maxi(0, enemy_hp - damage)
	player_hp = mini(player_max_hp, player_hp + int(skill["heal"]))
	if not _enemy_phase_two and enemy_hp <= enemy_max_hp / 2:
		_enemy_phase_two = true
		_battle_message.text = "Ferida, a Cuca fica furiosa e acelera os ataques!"
	if enemy_hp == 0:
		_finish_battle(true, "A Cuca foi vencida! A mata está em paz.")
		return
	_update_health_bars()

func _finish_battle(victory: bool, message: String) -> void:
	_battle_is_over = true
	GameState.in_combat = false
	GameState.current_enemy = ""
	_battle_message.text = message
	_update_health_bars()
	for button in _skill_buttons:
		button.disabled = true
	battle_finished.emit(victory)

func _on_change_background_pressed() -> void:
	_file_dialog.popup_centered(Vector2i(1000, 700))

func _on_background_file_selected(path: String) -> void:
	var image := Image.new()
	var error := image.load(path)
	if error != OK:
		push_error("Não foi possível carregar a imagem de fundo: %s (erro %d)." % [path, error])
		return
	background_texture = ImageTexture.create_from_image(image)
	_background_view.texture = background_texture

func set_battle_art(background: Texture2D, player: Texture2D, companion: Texture2D, enemy: Texture2D) -> void:
	background_texture = background
	player_texture = player
	companion_texture = companion
	enemy_texture = enemy
	if not is_node_ready():
		return
	_background_view.texture = background
	_update_stage_art(_player_stage_image, player)
	_update_stage_art(_enemy_stage_image, enemy)
	_player_portrait.texture = player
	_companion_portrait.texture = companion
	_player_portrait_placeholder.visible = player == null
	_companion_portrait_placeholder.visible = companion == null

func _update_stage_art(image: Sprite2D, texture: Texture2D) -> void:
	image.texture = texture
	var body_size := ENEMY_BODY_SIZE if image == _enemy_stage_image else PLAYER_BODY_SIZE
	_fit_sprite_to_bounds(image, body_size)
	if image == _enemy_stage_image:
		_enemy_stage_placeholder.visible = texture == null
	else:
		_player_stage_placeholder.visible = texture == null

func _fit_sprite_to_bounds(sprite: Sprite2D, body_size: Vector2) -> void:
	if sprite.texture == null:
		sprite.scale = Vector2.ONE
		return
	var texture_size := sprite.texture.get_size()
	var scale_factor := minf(body_size.x / texture_size.x, body_size.y / texture_size.y)
	sprite.scale = Vector2.ONE * scale_factor

func _on_return_pressed() -> void:
	SceneManager.load_scene(WORLD_SCENE_PATH)
