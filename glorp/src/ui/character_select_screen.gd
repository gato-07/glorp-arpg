class_name CharacterSelectScreen
extends Control
## Elegir, crear o borrar personaje. Teclado: flechas, Intro (jugar), Supr (borrar), Esc.

signal back_requested()
signal create_requested()
signal play_requested(id: String)

const CARD: Vector2 = Vector2(124.0, 208.0)

var selected_id: String = ""
var characters: Array[Dictionary] = []
var cards: Array[Button] = []

var _row: HBoxContainer
var _scroll: ScrollContainer
var _play_btn: Button
var _delete_btn: Button
var _heading: Control
var _bottom: HBoxContainer
var _pressed_id: String = "" # tarjeta que recibió el último clic suelto
var _confirm: Control
var _confirm_text: Label
var _confirm_info: Label
var _confirm_yes: Button
var _confirm_no: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_heading = TitleScreen.make_heading("Personajes")
	add_child(_heading)

	_scroll = ScrollContainer.new()
	_scroll.position = Vector2(20.0, 60.0)
	_scroll.size = Vector2(600.0, CARD.y + 20.0)
	_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_scroll.follow_focus = true
	add_child(_scroll)
	var bar: HScrollBar = _scroll.get_h_scroll_bar()
	bar.add_theme_stylebox_override("scroll", UiTheme.make_slot_style(UiTheme.BRASS_DARK, Color("#0a0810")))
	for s: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var g: StyleBoxFlat = UiTheme.make_slot_style(UiTheme.BRASS_BRIGHT, UiTheme.BRASS_BORDER)
		g.content_margin_top = 3.0
		g.content_margin_bottom = 3.0
		bar.add_theme_stylebox_override(s, g)

	var pad := MarginContainer.new()
	pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pad.add_theme_constant_override("margin_top", 6)
	pad.add_theme_constant_override("margin_left", 4)
	pad.add_theme_constant_override("margin_right", 4)
	_scroll.add_child(pad)
	_row = HBoxContainer.new()
	_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_row.add_theme_constant_override("separation", 14)
	pad.add_child(_row)

	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.position = Vector2(120.0, 306.0)
	bottom.custom_minimum_size = Vector2(400.0, 28.0)
	bottom.add_theme_constant_override("separation", 12)
	add_child(bottom)
	_bottom = bottom
	bottom.add_child(TitleScreen.make_button("Volver", false, back_requested.emit, 100.0, 0, "ui_back"))
	_play_btn = TitleScreen.make_button("Jugar", true, _play_selected, 140.0, 0, "none")
	bottom.add_child(_play_btn)
	_delete_btn = TitleScreen.make_button("Borrar", false, _ask_delete, 100.0, 0, "ui_open")
	_delete_btn.add_theme_color_override("font_color", Color("#e89aa4"))
	bottom.add_child(_delete_btn)
	_build_confirm()


## Piezas que la portada hace entrar, con su dirección.
func movers() -> Array[Array]:
	return [[_heading, Vector2(0.0, -70.0)], [_scroll, Vector2(200.0, 0.0)], [_bottom, Vector2(0.0, 70.0)]]


func open() -> void:
	_close_confirm()
	_pressed_id = ""
	characters = SaveManager.list_characters()
	var keep: String = selected_id
	selected_id = ""
	for c: Node in _row.get_children():
		_row.remove_child(c)
		c.queue_free()
	cards.clear()
	for info: Dictionary in characters:
		var card: Button = _make_card(info)
		cards.append(card)
		_row.add_child(card)
		if selected_id == "" or str(info["id"]) == keep:
			selected_id = str(info["id"])
	_row.add_child(_make_new_card())
	_refresh()
	_focus_selected.call_deferred()


func _focus_selected() -> void:
	var target: Control = _card_of(selected_id)
	if target == null:
		target = _row.get_child(_row.get_child_count() - 1) as Control
	if is_visible_in_tree() and not _confirm.visible:
		target.grab_focus()


## Esc: cierra la confirmación si está abierta. Devuelve false si no había nada que cerrar.
func handle_back() -> bool:
	if _confirm.visible:
		_close_confirm()
		return true
	return false


func _unhandled_key_input(event: InputEvent) -> void:
	var k: InputEventKey = event as InputEventKey
	if is_visible_in_tree() and k.pressed and k.keycode == KEY_DELETE and not _confirm.visible and not _delete_btn.disabled:
		_ask_delete()
		get_viewport().set_input_as_handled()


func _info(id: String) -> Dictionary:
	for c: Dictionary in characters:
		if str(c["id"]) == id:
			return c
	return {}


func _card_of(id: String) -> Button:
	for c: Button in cards:
		if c.get_meta("id") == id:
			return c
	return null


func _select(id: String) -> void:
	if selected_id != id:
		selected_id = id
		_refresh()


func _refresh() -> void:
	var info: Dictionary = _info(selected_id)
	_play_btn.disabled = info.is_empty() or bool(info["corrupt"])
	_delete_btn.disabled = info.is_empty()
	for c: Button in cards:
		var on: bool = c.get_meta("id") == selected_id
		_style_card(c, on)
		var view: HeroView = c.get_node_or_null("View") as HeroView
		if view != null:
			view.active = on


func _play_selected() -> void:
	var info: Dictionary = _info(selected_id)
	if not info.is_empty() and not bool(info["corrupt"]):
		play_requested.emit(selected_id)


static func _style_card(card: Button, on: bool) -> void:
	var edge: Color = UiTheme.BRASS_BRIGHT if on else Color("#5a4a34")
	var bg: Color = Color(0.105, 0.075, 0.135, 0.94) if on else Color(0.05, 0.045, 0.085, 0.88)
	for s: String in ["normal", "hover", "pressed", "focus"]:
		var sb: StyleBoxFlat = UiTheme.make_slot_style(edge, bg, 1)
		sb.set_corner_radius_all(0)
		sb.shadow_color = Color(UiTheme.BRASS_BRIGHT, 0.22) if on else Color(0.02, 0.015, 0.04, 0.8)
		sb.shadow_size = 3 if on else 2
		if s == "focus":
			sb.draw_center = false
		elif s == "hover" and not on:
			sb.border_color = UiTheme.BRASS_BORDER
			sb.bg_color = Color(0.08, 0.06, 0.12, 0.92)
		card.add_theme_stylebox_override(s, sb)


func _base_card() -> Button:
	var b := Button.new()
	b.custom_minimum_size = CARD
	b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	b.focus_mode = Control.FOCUS_ALL
	b.clip_contents = false
	_style_card(b, false)
	return b


func _make_card(info: Dictionary) -> Button:
	var b: Button = _base_card()
	var id: String = str(info["id"])
	var corrupt: bool = bool(info["corrupt"])
	b.set_meta("id", id)
	b.focus_entered.connect(_select.bind(id))
	b.focus_entered.connect(TitleButton.tick)
	b.pressed.connect(func() -> void: SoundManager.play_sfx("ui_press"))
	b.gui_input.connect(func(e: InputEvent) -> void:
		var mb: InputEventMouseButton = e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			# El doble clic vale si los dos fueron aquí: uno dado en el menú no lanza la partida
			if mb.double_click and _pressed_id == id:
				_play_selected()
			_pressed_id = id
		elif e.is_action_pressed("ui_accept"):
			b.accept_event()
			_play_selected()
	)
	if corrupt:
		_line(b, 60.0, "?", 40, Color("#6b3a88"))
		_line(b, 128.0, "Ilegible", 13, Color("#e89aa4"))
		_line(b, 150.0, "El archivo está dañado", 8, UiTheme.TEXT_MUTED)
		_line(b, 162.0, "o es de otra versión", 8, UiTheme.TEXT_MUTED)
		return b
	var view := HeroView.new()
	view.name = "View"
	view.position = Vector2(8.0, 8.0)
	view.size = Vector2(CARD.x - 16.0, 114.0)
	view.appearance = info["appearance"]
	b.add_child(view)
	_line(b, 126.0, str(info["name"]), 13, UiTheme.TEXT_PARCHMENT)
	_line(b, 145.0, "Nivel %d" % int(info["level"]), 11, UiTheme.BRASS_BRIGHT)
	_line(b, 164.0, ZoneRegistry.short_name(str(info["zone"])), 9, UiTheme.TEXT_MUTED)
	var bosses: int = int(info["bosses"])
	_line(b, 178.0, "%d jefe%s · %s" % [bosses, "" if bosses == 1 else "s", SaveManager.format_time(float(info["play_time"]))], 9, UiTheme.TEXT_MUTED)
	return b


static func _line(parent: Control, y: float, text: String, font: int, col: Color) -> void:
	var l := Label.new()
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.text = text
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.add_theme_font_size_override("font_size", font)
	l.add_theme_color_override("font_color", col)
	l.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
	l.position = Vector2(4.0, y)
	l.size = Vector2(CARD.x - 8.0, 0.0)
	parent.add_child(l)


func _make_new_card() -> Button:
	var b: Button = _base_card()
	b.name = "NewCard"
	b.set_meta("id", "")
	b.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_press")
		create_requested.emit()
	)
	b.focus_entered.connect(func() -> void:
		_style_card(b, true)
		TitleButton.tick()
	)
	b.focus_exited.connect(func() -> void: _style_card(b, false))
	var sign := Control.new()
	sign.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sign.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	sign.position = Vector2(CARD.x * 0.5, 74.0)
	sign.draw.connect(func() -> void:
		var ms: Vector2 = UiArt.medallion().get_size() * 2.0
		sign.draw_texture_rect(UiArt.medallion(), Rect2(-ms * 0.5, ms), false)
		for r: Rect2 in [Rect2(-10.0, -2.0, 20.0, 4.0), Rect2(-2.0, -10.0, 4.0, 20.0)]:
			sign.draw_rect(r.grow(1.0), Color("#0c0a12"))
		for r: Rect2 in [Rect2(-10.0, -2.0, 20.0, 4.0), Rect2(-2.0, -10.0, 4.0, 20.0)]:
			sign.draw_rect(r, UiTheme.BRASS_BRIGHT)
	)
	b.add_child(sign)
	_line(b, 126.0, "Nuevo", 13, UiTheme.BRASS_BRIGHT)
	_line(b, 145.0, "personaje", 11, UiTheme.TEXT_PARCHMENT)
	return b


# --- Borrar ---

func _build_confirm() -> void:
	_confirm = ColorRect.new()
	(_confirm as ColorRect).color = Color(0.015, 0.012, 0.034, 0.80)
	_confirm.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirm.visible = false
	add_child(_confirm)
	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", UiTheme.make_ornate_panel(Color("#b04654"), UiTheme.PANEL_BG, 18, 14))
	UiTheme.attach_corner_rivets(panel)
	panel.position = Vector2(180.0, 118.0)
	panel.custom_minimum_size = Vector2(280.0, 0.0)
	_confirm.add_child(panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	panel.add_child(box)
	_confirm_text = Label.new()
	_confirm_info = Label.new()
	for l: Label in [_confirm_text, _confirm_info]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.add_theme_font_size_override("font_size", 13 if l == _confirm_text else 9)
		l.add_theme_color_override("font_color", UiTheme.TEXT_PARCHMENT if l == _confirm_text else UiTheme.TEXT_MUTED)
		box.add_child(l)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 12)
	box.add_child(row)
	_confirm_no = TitleScreen.make_button("Conservar", true, _close_confirm, 104.0, 0, "ui_back")
	row.add_child(_confirm_no)
	_confirm_yes = TitleScreen.make_button("Borrar", false, _delete_selected, 104.0)
	_confirm_yes.add_theme_color_override("font_color", Color("#ff94a0"))
	row.add_child(_confirm_yes)


func _ask_delete() -> void:
	var info: Dictionary = _info(selected_id)
	if info.is_empty():
		return
	_confirm_text.text = "¿Borrar el archivo ilegible?" if bool(info["corrupt"]) else "¿Borrar a %s?" % info["name"]
	_confirm_info.text = "No se puede deshacer." if bool(info["corrupt"]) else "Nivel %d, %s de juego. No se puede deshacer." % [int(info["level"]), SaveManager.format_time(float(info["play_time"]))]
	_confirm.visible = true
	_confirm_no.grab_focus()
	# Un doble clic en «Borrar» no debe atravesar la confirmación
	_confirm_yes.disabled = true
	get_tree().create_timer(0.7).timeout.connect(func() -> void:
		if is_instance_valid(_confirm_yes):
			_confirm_yes.disabled = false
	)


func _close_confirm() -> void:
	if _confirm.visible:
		_confirm.visible = false
		var c: Button = _card_of(selected_id)
		if c != null:
			c.grab_focus()


func _delete_selected() -> void:
	SaveManager.delete_character(selected_id)
	selected_id = ""
	open()
