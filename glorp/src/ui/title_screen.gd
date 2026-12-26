class_name TitleScreen
extends Control
## Portada y, sobre el mismo fondo vivo, las pantallas de selección y creación de personaje.

const WORLD_SCENE_PATH: String = "res://src/world/world_root.tscn"

var backdrop: TitleBackdrop
var select_screen: CharacterSelectScreen
var create_screen: CharacterCreateScreen

var _menu: Control
var _logo: GlorpLogo
var _logo_y: float = 26.0
var _current: Control
var _controls_panel: PanelContainer
var _settings_panel: SettingsPanel
var _modal_backdrop: ColorRect
var _menu_focus: Control
var _t: float = 0.0
var _swap: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	SaveManager.release_current()

	backdrop = TitleBackdrop.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	_build_menu()
	select_screen = CharacterSelectScreen.new()
	select_screen.back_requested.connect(show_menu)
	select_screen.create_requested.connect(show_create)
	select_screen.play_requested.connect(_play)
	create_screen = CharacterCreateScreen.new()
	create_screen.back_requested.connect(show_select)
	create_screen.created.connect(func(_id: String) -> void: _enter_world())
	for s: Control in [select_screen, create_screen]:
		s.visible = false
		add_child(s)

	_build_modals()
	_current = _menu
	_play_intro()
	MusicManager.play_theme("title")


func _process(delta: float) -> void:
	_t += delta
	# El logotipo flota de celda en celda, sin difuminarse
	_logo.position.y = _logo_y + roundf(sin(_t * 0.8) * 1.6) * GlorpLogo.CELL


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_mute"):
		SoundManager.toggle_mute()
		if _settings_panel.visible:
			_settings_panel.refresh()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause"):
		if _modal_backdrop.visible:
			SoundManager.play_sfx("ui_click")
			_close_modals()
		elif _current == create_screen:
			show_select()
		elif _current == select_screen:
			if not select_screen.handle_back():
				show_menu()
		else:
			return
		get_viewport().set_input_as_handled()


func _build_menu() -> void:
	var last: Dictionary = SaveManager.last_character()
	_menu = Control.new()
	_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_menu)

	_logo = GlorpLogo.new()
	_logo.position = Vector2((640.0 - _logo.size.x) * 0.5, _logo_y)
	_menu.add_child(_logo)

	var list := VBoxContainer.new()
	list.position = Vector2(248.0, 186.0 if not last.is_empty() else 204.0)
	list.custom_minimum_size = Vector2(144.0, 0.0)
	list.add_theme_constant_override("separation", 5)
	_menu.add_child(list)

	if not last.is_empty():
		list.add_child(_menu_item("Continuar", true, _play.bind(str(last["id"]))))
	list.add_child(_menu_item("Jugar", last.is_empty(), show_select))
	list.add_child(_menu_item("Ajustes", false, func() -> void: _open_modal(_settings_panel)))
	list.add_child(_menu_item("Controles", false, func() -> void: _open_modal(_controls_panel)))
	list.add_child(_menu_item("Salir", false, func() -> void: get_tree().quit()))
	_refresh_hero(last)
	(list.get_child(0) as Control).grab_focus.call_deferred()


func _refresh_hero(last: Dictionary) -> void:
	backdrop.hero_frames = PixelArtFactory.get_hero_frames(last.get("appearance", HeroArt.default_appearance()) as Dictionary, "idle")


# Botón del menú con un ojo a cada lado cuando está señalado.
func _menu_item(text: String, primary: bool, callback: Callable) -> Button:
	var b: Button = make_button(text, primary, callback, 144.0)
	b.mouse_entered.connect(b.grab_focus)
	var marks := Control.new()
	marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	marks.visible = false
	marks.draw.connect(func() -> void:
		for side: float in [-1.0, 1.0]:
			var c := Vector2(-15.0 if side < 0.0 else marks.size.x + 15.0, floorf(marks.size.y * 0.5))
			for i: int in range(9):
				var hh: float = roundf(4.0 - absf(float(i) - 4.0) * 0.9)
				marks.draw_rect(Rect2(c.x - 4.0 + float(i), c.y - hh - 1.0, 1.0, hh * 2.0 + 2.0), Color("#6b3a88"))
				marks.draw_rect(Rect2(c.x - 4.0 + float(i), c.y - hh, 1.0, hh * 2.0), Color("#e4d8b8"))
			marks.draw_rect(Rect2(c.x - 1.0, c.y - 3.0, 3.0, 6.0), UiTheme.TESLA_CYAN)
			marks.draw_rect(Rect2(c.x, c.y - 2.0, 1.0, 4.0), Color("#0c0a12"))
	)
	b.add_child(marks)
	b.focus_entered.connect(marks.show)
	b.focus_exited.connect(marks.hide)
	return b


## Botón de las pantallas de inicio; a diferencia de los del juego, se maneja también con teclado.
static func make_button(text: String, primary: bool, callback: Callable, width: float = 0.0, font: int = 0) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(width, 26.0 if primary else 21.0)
	if font > 0:
		btn.custom_minimum_size.y = 19.0
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_size_override("font_size", font if font > 0 else (14 if primary else 11))
	UiTheme.style_button(btn, UiTheme.BRASS_BRIGHT if primary else UiTheme.BRASS_BORDER, primary, 4, 1)
	btn.focus_mode = Control.FOCUS_ALL
	var ring: StyleBoxFlat = UiTheme.make_slot_style(UiTheme.TESLA_CYAN, Color.TRANSPARENT, 1)
	ring.draw_center = false
	ring.set_corner_radius_all(0)
	btn.add_theme_stylebox_override("focus", ring)
	btn.add_theme_color_override("font_focus_color", Color("#fffdf0"))
	btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click")
		callback.call()
	)
	return btn


## Marca un botón de un grupo de opciones como elegido.
static func style_choice(btn: Button, on: bool) -> void:
	var focus: StyleBox = btn.get_theme_stylebox("focus")
	UiTheme.style_button(btn, UiTheme.BRASS_BRIGHT if on else UiTheme.BRASS_BORDER, on, 4, 1)
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_stylebox_override("focus", focus)


static func make_heading(text: String) -> Control:
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.position = Vector2(0.0, 14.0)
	var lbl: Label = UiTheme.make_title(text, 22)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.position = Vector2(120.0, 0.0)
	lbl.size = Vector2(400.0, 30.0)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	box.add_child(lbl)
	var tex: Texture2D = UiArt.flourish()
	var orn := TextureRect.new()
	orn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	orn.texture = tex
	orn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	orn.position = Vector2(320.0 - float(tex.get_width()) * 0.5, 30.0).floor()
	box.add_child(orn)
	return box


func _play_intro() -> void:
	var veil := ColorRect.new()
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.color = Color("#05040a")
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(veil)
	_logo_y = 14.0
	var tw: Tween = create_tween()
	tw.tween_property(veil, "modulate:a", 0.0, 0.9)
	tw.parallel().tween_property(self, "_logo_y", 26.0, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(veil.queue_free)


# --- Navegación ---

func show_menu() -> void:
	_menu.queue_free()
	_build_menu()
	move_child(_menu, backdrop.get_index() + 1)
	_go(_menu, Vector2.ZERO, 0.0)


func show_select() -> void:
	select_screen.visible = true
	select_screen.open()
	_go(select_screen, Vector2(5.0, -2.0), 0.55)


func show_create() -> void:
	create_screen.visible = true
	create_screen.open()
	_go(create_screen, Vector2(-6.0, 3.0), 0.75)


func _go(target: Control, pan: Vector2, dim: float) -> void:
	var from: Control = _current if is_instance_valid(_current) and _current != target and not _current.is_queued_for_deletion() else null
	_current = target
	backdrop.focus = pan
	backdrop.dim = dim
	if _swap != null and _swap.is_valid():
		_swap.kill()
	# Solo la pantalla de destino queda activa; una transición interrumpida no deja restos
	for s: Control in [_menu, select_screen, create_screen]:
		if s != target and s != from:
			s.visible = false
	target.visible = true
	target.modulate.a = 0.0
	_swap = create_tween()
	if from != null:
		_swap.tween_property(from, "modulate:a", 0.0, 0.14)
		_swap.tween_callback(from.hide)
	_swap.tween_property(target, "modulate:a", 1.0, 0.22)


func _play(id: String) -> void:
	if ScreenFade.is_busy():
		return
	if SaveManager.load_character(id):
		_enter_world()
	else:
		show_select()


func _enter_world() -> void:
	ScreenFade.change_scene(get_tree(), WORLD_SCENE_PATH)


func _build_modals() -> void:
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.visible = false
	_modal_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.color = Color(0.015, 0.018, 0.034, 0.78)
	add_child(_modal_backdrop)

	_settings_panel = SettingsPanel.new()
	_settings_panel.closed.connect(_close_modals)
	add_child(_settings_panel)

	_controls_panel = PanelContainer.new()
	_controls_panel.visible = false
	_controls_panel.add_theme_stylebox_override("panel", UiTheme.make_ornate_panel(UiTheme.BRASS_BORDER, UiTheme.PANEL_BG, 14, 10))
	UiTheme.attach_corner_rivets(_controls_panel)
	add_child(_controls_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 7)
	_controls_panel.add_child(vbox)

	var hdr := HBoxContainer.new()
	vbox.add_child(hdr)
	hdr.add_child(UiTheme.make_title("Controles"))
	var close_btn := UiTheme.make_close_button()
	close_btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click")
		_close_modals()
	)
	hdr.add_child(close_btn)
	vbox.add_child(UiTheme.make_divider())

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 4)
	vbox.add_child(grid)

	var entries: Array[Array] = [
		["WASD / Flechas", "Moverse"],
		["I", "Inventario"],
		["Clic izq. / J", "Atacar"],
		["C", "Estadísticas"],
		["Mayús / Espacio", "Impulso"],
		["T", "Habilidades"],
		["Clic der. / K", "Habilidad 1"],
		["Tab", "Mapa"],
		["Q", "Habilidad 2"],
		["Alt", "Ver botín"],
		["R", "Habilidad 3"],
		["1 – 4", "Cinturón"],
		["F / G / V", "Habilidades 4 a 6"],
		["E", "Interactuar"],
		["Esc", "Cerrar / Pausa"],
		["M", "Silenciar"],
	]
	for pair: Array in entries:
		for i: int in range(2):
			var lbl := Label.new()
			lbl.text = String(pair[i])
			lbl.custom_minimum_size = Vector2(78.0, 0.0)
			lbl.add_theme_font_size_override("font_size", 9)
			lbl.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT if i == 0 else UiTheme.TEXT_PARCHMENT)
			grid.add_child(lbl)


func _open_modal(panel: Control) -> void:
	_close_modals()
	_menu_focus = get_viewport().gui_get_focus_owner()
	if _menu_focus != null:
		_menu_focus.release_focus()
	_modal_backdrop.visible = true
	if panel == _settings_panel:
		_settings_panel.open_panel()
	else:
		panel.visible = true
	panel.reset_size()
	panel.position = ((Vector2(640.0, 360.0) - panel.get_combined_minimum_size()) * 0.5).round()


func _close_modals() -> void:
	var was_open: bool = _modal_backdrop.visible
	_modal_backdrop.visible = false
	_controls_panel.visible = false
	_settings_panel.close_panel()
	if was_open and _menu_focus != null and _menu_focus.is_visible_in_tree():
		_menu_focus.grab_focus()
