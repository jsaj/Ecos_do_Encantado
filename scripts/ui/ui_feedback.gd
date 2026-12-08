extends Control
class_name UIFeedback

## Feedback visual reutilizável de interface.
##
## - Passar o mouse: o controle cresce levemente e clareia.
## - Clicar: o controle afunda na hora e volta com um pequeno "bounce".
## - Rotação (opcional): usada no ícone de menu, que gira no próprio eixo à direita.
##
## IMPORTANTE sobre posição: no Godot, `scale` e `rotation` são aplicados em torno
## do `pivot_offset`. Se este nó já tiver um `scale` definido no inspector (ex.: um
## ícone reduzido a 0.2), mover o pivot para o centro faz a escala passar a agir
## sobre o centro e o nó aparece deslocado do lugar definido no inspector.
## Para esses casos, coloque o botão dentro de um Control pai que carregar os
## anchors/scale do inspector e mantenha este script no filho, que já roda com
## `scale = 1` — assim a posição definida no inspector é preservada e a rotação
## continua girando em torno do centro do ícone.

signal clicked
signal spin_finished

@export_group("Hover")
@export_range(1.0, 1.6, 0.01) var hover_scale: float = 1.08
@export_range(0.0, 1.0, 0.01) var hover_brightness: float = 0.18
@export_range(0.01, 1.0, 0.01) var hover_duration: float = 0.14

@export_group("Clique")
@export_range(0.4, 1.0, 0.01) var press_scale: float = 0.9
@export_range(0.0, 1.0, 0.01) var press_dim: float = 0.85
@export_range(0.01, 1.0, 0.01) var press_duration: float = 0.07
@export_range(0.01, 1.0, 0.01) var release_duration: float = 0.28

@export_group("Rotação")
@export var spin_on_click := false
@export var spin_degrees: float = 360.0
@export_range(0.05, 2.0, 0.05) var spin_duration: float = 0.5

var _base_scale := Vector2.ONE
var _base_modulate := Color.WHITE
var _hovered := false
var _pressed := false
var _feedback_tween: Tween
var _spin_tween: Tween
var _spin_pending := false
var _button = null

func _ready() -> void:
	_base_scale = scale
	_base_modulate = modulate
	_center_pivot()
	resized.connect(_center_pivot)
	mouse_entered.connect(_on_mouse_entered)
	mouse_exited.connect(_on_mouse_exited)
	# O script pode ser anexado a botões (BaseButton) ou a controles comuns.
	if has_signal(&"button_down"):
		_button = self
		connect(&"button_down", _on_button_down)
		connect(&"button_up", _on_button_up)

# Mantém o eixo de rotação no centro do controle, mesmo quando o tamanho muda.
func _center_pivot() -> void:
	pivot_offset = size / 2.0

func _on_mouse_entered() -> void:
	_hovered = true
	_refresh()

func _on_mouse_exited() -> void:
	_hovered = false
	_refresh()

func _on_button_down() -> void:
	if _is_disabled():
		return
	_pressed = true
	_refresh()

func _on_button_up() -> void:
	if _is_disabled():
		return
	var was_pressed := _pressed
	_pressed = false
	_refresh()
	if was_pressed:
		# O giro precisa comecar ANTES do `clicked`: quem reage ao sinal
		# chama `wait_for_spin()`, que so volta se o giro ja estiver em curso.
		if spin_on_click:
			_spin()
		clicked.emit()
		if not spin_on_click:
			spin_finished.emit()

# Aguarda o fim do giro atual. Retorna na hora se o giro estiver desligado,
# e se um clique reiniciar o giro no meio do caminho, espera o novo terminar.
func wait_for_spin() -> void:
	while _spin_pending:
		await spin_finished

func _refresh() -> void:
	if _is_disabled():
		return
	if _feedback_tween != null and _feedback_tween.is_valid():
		_feedback_tween.kill()

	var target_scale := _base_scale
	var bright := 1.0
	var duration := release_duration
	var trans := Tween.TRANS_BACK

	if _pressed:
		target_scale = _base_scale * press_scale
		bright = press_dim
		duration = press_duration
		trans = Tween.TRANS_QUAD
	elif _hovered:
		target_scale = _base_scale * hover_scale
		bright = 1.0 + hover_brightness
		duration = hover_duration
		trans = Tween.TRANS_QUAD

	_feedback_tween = create_tween()
	_feedback_tween.set_parallel(true)
	_feedback_tween.set_trans(trans).set_ease(Tween.EASE_OUT)
	_feedback_tween.tween_property(self, "scale", target_scale, duration)
	_feedback_tween.tween_property(self, "modulate", _base_modulate * Color(bright, bright, bright, 1.0), duration)

# Gira no próprio eixo para a direita (ângulo positivo = horário na tela).
func _spin() -> void:
	if _spin_tween != null and _spin_tween.is_valid():
		_spin_tween.kill()
	_spin_pending = true
	_spin_tween = create_tween()
	_spin_tween.tween_property(self, "rotation", rotation + deg_to_rad(spin_degrees), spin_duration)\
		.set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_spin_tween.finished.connect(_on_spin_finished, CONNECT_ONE_SHOT)

func _on_spin_finished() -> void:
	_spin_pending = false
	spin_finished.emit()

func _is_disabled() -> bool:
	return _button != null and _button.disabled