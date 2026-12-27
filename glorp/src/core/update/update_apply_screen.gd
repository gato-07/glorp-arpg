class_name UpdateApplyScreen
extends CanvasLayer
## Pantalla de la copia temporal mientras sustituye los archivos del juego.

const WAIT: float = 30.0

var _thread: Thread
var _dest: String = ""
var _base: String = ""
var _title: Label
var _text: Label
var _bar: ProgressBar
var _button: Button


## Este arranque es el de una copia temporal que viene a instalarse.
static func wanted() -> bool:
	return OS.get_cmdline_user_args().has(UpdateInstaller.APPLY_ARG)


func _ready() -> void:
	layer = 128
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build()
	var args: PackedStringArray = OS.get_cmdline_user_args()
	var at: int = args.find(UpdateInstaller.APPLY_ARG)
	if at < 0:
		return
	AudioServer.set_bus_mute(0, true)
	# Cerrar a mitad de copia dejaría la instalación a medias
	get_tree().auto_accept_quit = false
	if at + 2 >= args.size():
		fail("Faltan datos para instalar la actualización.")
		return
	_dest = args[at + 1]
	_base = args[at + 2]
	_thread = Thread.new()
	if _thread.start(UpdateInstaller.apply.bind(UpdateInstaller.install_dir(), _dest, _base, WAIT, _on_progress)) != OK:
		_thread = null
		fail("No se pudo empezar la instalación.")


func _process(_delta: float) -> void:
	if not wanted():
		return
	# Directo al bus: SoundManager guardaría el silencio en los ajustes del jugador
	AudioServer.set_bus_mute(0, true)
	# La portada carga igualmente debajo; fuera, para que no responda al teclado ni al mando
	if get_tree().current_scene != null:
		get_tree().unload_current_scene()
	if _thread != null and not _thread.is_alive():
		var problem: String = str(_thread.wait_to_finish())
		_thread = null
		if problem == "":
			_open(["--", UpdateInstaller.DONE_ARG])
		else:
			fail(problem)


func _input(event: InputEvent) -> void:
	if _button.visible and event.is_action_pressed("ui_accept"):
		_button.pressed.emit()
	if not (event is InputEventMouse):
		get_viewport().set_input_as_handled()


func _exit_tree() -> void:
	if _thread != null:
		_thread.wait_to_finish()


## Enseña el motivo y ofrece volver al juego que ya había.
func fail(reason: String) -> void:
	get_tree().auto_accept_quit = true
	_title.text = "No se pudo instalar la actualización"
	_text.text = reason
	_bar.visible = false
	_button.visible = true
	if _dest != "" and UpdateInstaller._target_problem(_dest, _base) == "":
		_text.text += "\nTu juego sigue como estaba."
		_button.text = "Abrir el juego anterior"
		_button.pressed.connect(_open.bind(PackedStringArray()), CONNECT_ONE_SHOT)
	else:
		_close_only()


func _close_only() -> void:
	_button.text = "Cerrar"
	_button.visible = true
	_button.pressed.connect(get_tree().quit)


func _open(args: PackedStringArray) -> void:
	if OS.create_process(UpdateInstaller.exe_path(_dest, _base), args) > 0:
		get_tree().quit()
		return
	get_tree().auto_accept_quit = true
	_title.text = "Actualización instalada" if not args.is_empty() else "No se pudo abrir el juego"
	_text.text = "Ábrelo tú desde su carpeta:\n%s" % _dest
	_bar.visible = false
	_close_only()


# Llega desde el hilo de la copia.
func _on_progress(ratio: float) -> void:
	_bar.set_deferred("value", ratio)


func _build() -> void:
	var back := ColorRect.new()
	back.color = UiTheme.BG_OBSIDIAN
	back.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(back)
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	back.add_child(center)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.make_ornate_panel(UiTheme.BRASS_BORDER, UiTheme.PANEL_BG, 20, 16))
	center.add_child(panel)
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(320.0, 0.0)
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)

	_title = UiTheme.make_title("Instalando la actualización…")
	_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(_title)
	_text = Label.new()
	_text.text = "El juego se abrirá solo al terminar. No apagues el equipo."
	_text.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_text.add_theme_font_size_override("font_size", 10)
	_text.add_theme_color_override("font_color", UiTheme.TEXT_PARCHMENT)
	box.add_child(_text)
	_bar = ProgressBar.new()
	_bar.max_value = 1.0
	_bar.step = 0.001
	_bar.show_percentage = false
	_bar.custom_minimum_size = Vector2(0.0, 8.0)
	_bar.add_theme_stylebox_override("background", UiTheme.make_bar_style(UiTheme.IRON_DARK))
	_bar.add_theme_stylebox_override("fill", UiTheme.make_bar_style(UiTheme.BRASS_BORDER, Color.TRANSPARENT))
	box.add_child(_bar)
	_button = Button.new()
	_button.visible = false
	_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_button.add_theme_font_size_override("font_size", 11)
	UiTheme.style_button(_button, UiTheme.BRASS_BORDER, true, 12, 4)
	box.add_child(_button)
	UiTheme.attach_corner_rivets(panel)
