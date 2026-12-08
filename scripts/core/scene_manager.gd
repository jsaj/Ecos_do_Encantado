extends Node

signal scene_changed(path: String)
signal scene_loading_started(path: String)
signal scene_loading_finished(path: String)

var _is_changing := false

func load_scene(path: String) -> void:
	if not ResourceLoader.exists(path):
		push_error("Cena não encontrada: %s" % path)
		return
	if _is_changing:
		push_warning("Troca de cena já em andamento, requisição ignorada: %s" % path)
		return
	_is_changing = true
	scene_loading_started.emit(path)
	# `change_scene_to_file()` remove a cena atual na hora. Se for chamado durante o
	# _ready() (ou em qualquer momento em que a árvore esteja adicionando/removendo
	# filhos), o engine bloqueia o remove_child(). Adiamos para o próximo frame livre.
	_change_scene.call_deferred(path)

func _change_scene(path: String) -> void:
	var tree := get_tree()
	if tree == null:
		_is_changing = false
		return
	var error := tree.change_scene_to_file(path)
	if error != OK:
		push_error("Não foi possível carregar %s (erro %d)." % [path, error])
		_is_changing = false
		return
	scene_changed.emit(path)
	# A nova cena entra na árvore no próximo frame; liberamos a trava e
	# sinalizamos a conclusão só depois que ela estiver pronta.
	tree.process_frame.connect(_on_scene_ready.bind(path), CONNECT_ONE_SHOT)

func _on_scene_ready(path: String) -> void:
	_is_changing = false
	scene_loading_finished.emit(path)

func get_current_scene() -> Node:
	return get_tree().current_scene

func reload_current_scene() -> void:
	var current := get_tree().current_scene
	if current == null:
		return
	var path: String = current.scene_file_path
	if not path.is_empty():
		load_scene(path)
