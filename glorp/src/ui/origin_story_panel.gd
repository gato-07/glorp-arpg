class_name OriginStoryPanel
extends Control
## Editor modal reutilizable para la historia personal del protagonista.

signal saved(story: String)
signal cancelled()

const PROMPTS: Array[String] = [
	"¿Qué hacías antes de que todo oliera a glorp?",
	"¿Qué objeto absurdo guardas como si fuera un tesoro?",
	"¿Qué trabajo dejaste a medias por una razón muy pegajosa?",
	"¿Quién te enseñó algo que quizá era completamente falso?",
	"¿Qué promesa te hiciste en una fila demasiado larga?",
]

var _edit: TextEdit
var _counter: Label
var _prompt_index: int = -1
var _last_text: String = ""


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	z_index = 50 # por encima de los adornos de los marcos de debajo
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_to_group("origin_story_editor")
	var shade := ColorRect.new()
	shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	shade.color = Color(0.01, 0.015, 0.03, 0.82)
	shade.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(shade)
	var panel := PanelContainer.new()
	panel.set_anchors_preset(Control.PRESET_CENTER)
	panel.position = Vector2(-220.0, -143.0)
	panel.size = Vector2(440.0, 286.0)
	FolkPanelKit.frame(panel, UiTheme.BRASS_BORDER, 13, 10)
	UiTheme.attach_corner_rivets(panel, UiTheme.BRASS_BRIGHT, UiTheme.TESLA_CYAN)
	add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	panel.add_child(box)
	var title := UiTheme.make_title("Historia de origen", 13)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	box.add_child(FolkPanelKit.rule(UiTheme.TESLA_CYAN))
	var help := Label.new()
	help.text = "Escribe lo que recuerdes. El pasado del protagonista es tuyo."
	help.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	help.add_theme_font_size_override("font_size", 8)
	help.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	box.add_child(help)
	_edit = TextEdit.new()
	_edit.custom_minimum_size = Vector2(410.0, 174.0)
	_edit.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_edit.wrap_mode = TextEdit.LINE_WRAPPING_BOUNDARY
	_edit.placeholder_text = "Tu historia puede empezar aquí…"
	_edit.add_theme_font_size_override("font_size", 9)
	_edit.add_theme_color_override("font_color", UiTheme.TEXT_PARCHMENT)
	_edit.add_theme_color_override("caret_color", UiTheme.TESLA_CYAN)
	_edit.add_theme_stylebox_override("normal", UiTheme.make_field(false, 7, 5))
	_edit.add_theme_stylebox_override("focus", UiTheme.make_flat_slot(UiTheme.TESLA_CYAN, Color.TRANSPARENT))
	_edit.tab_input_mode = false # Tab pasa a los botones
	_edit.text_changed.connect(_on_text_changed)
	box.add_child(_edit)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)
	box.add_child(row)
	var prompt := TitleScreen.make_button("Pregunta", false, _rotate_prompt, 72.0, 8)
	row.add_child(prompt)
	var prompt_label := Label.new()
	prompt_label.name = "PromptLabel"
	prompt_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prompt_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	prompt_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	prompt_label.add_theme_font_size_override("font_size", 8)
	prompt_label.add_theme_color_override("font_color", UiTheme.AETHER_GOLD)
	row.add_child(prompt_label)
	_counter = Label.new()
	_counter.add_theme_font_size_override("font_size", 8)
	_counter.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	row.add_child(_counter)
	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 8)
	box.add_child(buttons)
	var cancel: Button = TitleScreen.make_button("Cancelar", false, _cancel, 86.0, 9)
	var save: Button = TitleScreen.make_button("Guardar", true, _save, 104.0, 10)
	save.custom_minimum_size.y = 24.0
	UiTheme.skin_button(save, UiTheme.ButtonLevel.IMPORTANT, UiTheme.BRASS_BRIGHT, 6, 2)
	save.focus_mode = Control.FOCUS_ALL
	buttons.add_child(cancel)
	buttons.add_child(save)
	# Con teclado, el foco da la vuelta dentro del editor y no se escapa a la pantalla de debajo.
	var ring: Array[Control] = [_edit, save, cancel, prompt]
	for i: int in range(ring.size()):
		var next: Control = ring[(i + 1) % ring.size()]
		ring[i].focus_next = ring[i].get_path_to(next)
		next.focus_previous = next.get_path_to(ring[i])
	for b: Control in [save, cancel, prompt]:
		b.focus_neighbor_top = b.get_path_to(_edit)
		b.focus_neighbor_bottom = b.get_path_to(b)
	save.focus_neighbor_right = save.get_path_to(save)
	cancel.focus_neighbor_left = cancel.get_path_to(prompt)
	prompt.focus_neighbor_right = prompt.get_path_to(cancel)
	prompt.focus_neighbor_left = prompt.get_path_to(prompt)
	_update_counter()


func open(story: String = "") -> void:
	_edit.text = SaveManager.clean_story(story)
	_last_text = _edit.text
	_update_counter()
	_edit.set_caret_line(_edit.get_line_count() - 1)
	_edit.set_caret_column(_edit.get_line(_edit.get_line_count() - 1).length())
	visible = true
	_edit.grab_focus.call_deferred()


func close() -> void:
	visible = false


func _input(event: InputEvent) -> void:
	if visible and event.is_action_pressed("pause"):
		_cancel()
		get_viewport().set_input_as_handled()


## Si no cabe todo, se recorta lo recién escrito o pegado; lo que ya había no se toca.
func _on_text_changed() -> void:
	var now: String = _edit.text
	var clean: String = SaveManager.clean_story(now)
	if clean != now:
		var tail: int = 0
		while tail < mini(now.length(), _last_text.length()) and now[now.length() - 1 - tail] == _last_text[_last_text.length() - 1 - tail]:
			tail += 1
		var caret: int = _caret_offset()
		tail = mini(tail, now.length() - caret)
		var after: String = now.right(tail) if tail > 0 else ""
		var before: String = SaveManager.clean_story(now.left(now.length() - tail)).left(SaveManager.STORY_MAX - after.length())
		clean = SaveManager.clean_story(before + after)
		_edit.text = clean
		_edit.set_caret_line(before.count("\n"))
		_edit.set_caret_column(before.length() - (before.rfind("\n") + 1))
	_last_text = clean
	_update_counter()


func _caret_offset() -> int:
	var n: int = _edit.get_caret_column()
	for i: int in range(_edit.get_caret_line()):
		n += _edit.get_line(i).length() + 1
	return n


func _update_counter() -> void:
	if _counter != null:
		_counter.text = "%d/%d" % [_edit.text.length(), SaveManager.STORY_MAX]


func _rotate_prompt() -> void:
	_prompt_index = (_prompt_index + 1) % PROMPTS.size()
	(_counter.get_parent().get_node("PromptLabel") as Label).text = PROMPTS[_prompt_index]


func _save() -> void:
	saved.emit(SaveManager.clean_story(_edit.text))
	close()


func _cancel() -> void:
	cancelled.emit()
	close()
