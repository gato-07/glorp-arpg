class_name ScreenFade
extends CanvasLayer
## Fundido a negro que sobrevive al cambio de escena.

static var _busy: bool = false

var _rect: ColorRect


static func change_scene(tree: SceneTree, path: String, out_time: float = 0.35, in_time: float = 0.5) -> void:
	if _busy:
		return
	_busy = true
	var fade := ScreenFade.new()
	tree.root.add_child(fade)
	fade._run(tree, path, out_time, in_time)


static func is_busy() -> bool:
	return _busy


func _init() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_rect = ColorRect.new()
	_rect.color = Color("#05040a")
	_rect.modulate.a = 0.0
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)


# Mientras dura, ni teclas ni clics llegan a la pantalla que se va.
func _input(event: InputEvent) -> void:
	if _rect.mouse_filter == Control.MOUSE_FILTER_STOP and not event is InputEventMouseMotion:
		get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	_busy = false


func _run(tree: SceneTree, path: String, out_time: float, in_time: float) -> void:
	var tw: Tween = create_tween()
	tw.tween_property(_rect, "modulate:a", 1.0, out_time)
	await tw.finished
	tree.paused = false
	tree.change_scene_to_file(path)
	# La escena nueva monta su zona en el primer fotograma: se destapa cuando ya está dibujada
	for i: int in range(3):
		await tree.process_frame
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_busy = false
	tw = create_tween()
	tw.tween_property(_rect, "modulate:a", 0.0, in_time)
	await tw.finished
	queue_free()
