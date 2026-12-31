class_name KeybindPanel
extends Control
## «Teclas de habilidades»: los doce huecos y su tecla (SkillKeys). Lo abre SettingsPanel, tanto en la
## portada como en la pausa, y cubre la pantalla entera mientras está abierto.

signal closed()

const HINT: String = "Pulsa una casilla para cambiarla · Supr la deja sin tecla"
const HINT_SHIFT: String = "Con Mayús en una combinación, el Impulso de Mayús sale un instante después"
const WAITING: String = "Pulsa una tecla…"
const OK_COLOR: Color = Color("#9BE8C8")
const BAD_COLOR: Color = Color("#FF94A0")

var key_buttons: Array[Button] = []
var restore_button: Button

var _names: Array[Label] = []
var _icons: Array[TextureRect] = []
var _extra_title: Label
var _message: Label
var _close_btn: Button
var _card: PanelContainer
## Hueco que espera tecla, o -1.
var _waiting: int = -1


func _init() -> void:
	visible = false
	top_level = true # el contenedor de Ajustes no lo coloca
	z_index = 5
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	position = Vector2.ZERO
	size = get_viewport_rect().size
	var dim := ColorRect.new()
	dim.color = Color(0.015, 0.018, 0.034, 0.80)
	dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	_card = PanelContainer.new()
	_card.add_theme_stylebox_override("panel", UiTheme.make_ornate_panel(UiTheme.BRASS_BORDER, Color(UiTheme.PANEL_BG, 1.0), 14, 10))
	UiTheme.attach_corner_rivets(_card, UiTheme.BRASS_BRIGHT, UiTheme.TESLA_CYAN, "KeybindPanel")
	center.add_child(_card)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_card.add_child(box)
	var header := HBoxContainer.new()
	box.add_child(header)
	header.add_child(UiTheme.make_title("Teclas de habilidades"))
	_close_btn = UiTheme.make_close_button()
	_close_btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click")
		close_panel())
	header.add_child(_close_btn)
	box.add_child(UiTheme.make_divider())

	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 18)
	box.add_child(columns)
	for first: int in [0, SkillKeys.MAIN]:
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 3)
		columns.add_child(col)
		var title: Label = _label(9, UiTheme.BRASS_BRIGHT)
		title.text = "Barra principal"
		col.add_child(title)
		if first > 0:
			_extra_title = title
		for i: int in range(first, first + SkillKeys.MAIN):
			col.add_child(_row(i))

	_message = _label(8, UiTheme.TEXT_MUTED)
	_message.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_message.custom_minimum_size = Vector2(0.0, 12.0)
	_message.clip_text = true
	box.add_child(_message)

	restore_button = Button.new()
	restore_button.text = "Restaurar"
	restore_button.custom_minimum_size = Vector2(110.0, 21.0)
	restore_button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	restore_button.add_theme_font_size_override("font_size", 10)
	style(restore_button, UiTheme.TESLA_CYAN, false, 6, 2)
	restore_button.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click")
		_waiting = -1
		SkillKeys.restore_defaults()
		refresh()
		_say("Teclas de fábrica", OK_COLOR))
	box.add_child(restore_button)
	_link_focus()


func _row(i: int) -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 5)
	var icon := TextureRect.new()
	icon.custom_minimum_size = Vector2(16.0, 16.0)
	icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	row.add_child(icon)
	_icons.append(icon)
	var lbl: Label = _label(9, UiTheme.TEXT_PARCHMENT)
	lbl.custom_minimum_size = Vector2(112.0, 0.0)
	lbl.clip_text = true
	lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	row.add_child(lbl)
	_names.append(lbl)
	var btn := Button.new()
	btn.custom_minimum_size = Vector2(96.0, 20.0)
	btn.clip_text = true
	btn.add_theme_font_size_override("font_size", 9)
	btn.pressed.connect(_wait_for.bind(i))
	row.add_child(btn)
	key_buttons.append(btn)
	return row


static func _label(font_size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl


## Botón del tema que además se puede recorrer con el teclado.
static func style(btn: Button, accent: Color, primary: bool, pad_h: int, pad_v: int) -> void:
	UiTheme.style_button(btn, accent, primary, pad_h, pad_v)
	_ring(btn)


## Lo mismo para una opción que se elige o se enciende.
static func style_choice(btn: Button, on: bool) -> void:
	UiTheme.skin_tab(btn, on, UiTheme.BRASS_BORDER, 4, 2)
	_ring(btn)


static func _ring(btn: Button) -> void:
	btn.focus_mode = Control.FOCUS_ALL
	var ring := StyleBoxFlat.new()
	ring.draw_center = false
	ring.border_color = UiTheme.TESLA_CYAN
	ring.set_border_width_all(1)
	ring.set_expand_margin_all(1.0)
	ring.anti_aliasing = false
	btn.add_theme_stylebox_override("focus", ring)


# Las flechas recorren la rejilla y llegan a «Restaurar».
func _link_focus() -> void:
	for i: int in range(SkillKeys.SLOTS):
		var btn: Button = key_buttons[i]
		var side: Button = key_buttons[(i + SkillKeys.MAIN) % SkillKeys.SLOTS]
		btn.focus_neighbor_left = btn.get_path_to(side)
		btn.focus_neighbor_right = btn.get_path_to(side)
		if i % SkillKeys.MAIN == SkillKeys.MAIN - 1:
			btn.focus_neighbor_bottom = btn.get_path_to(restore_button)
	restore_button.focus_neighbor_top = restore_button.get_path_to(key_buttons[SkillKeys.MAIN - 1])


func open_panel() -> void:
	_waiting = -1
	visible = true
	refresh()
	key_buttons[0].grab_focus(true)


func close_panel() -> void:
	if not visible:
		return
	_waiting = -1
	visible = false
	closed.emit()


func is_waiting() -> bool:
	return _waiting >= 0


func refresh() -> void:
	var playing: bool = get_tree().get_first_node_in_group("player") != null
	var extra: bool = SkillKeys.extra_enabled()
	_extra_title.text = "Barra extra" if extra else "Barra extra (apagada en Ajustes)"
	for i: int in range(SkillKeys.SLOTS):
		# En crudo: también se ve lo que guarda la barra apagada
		var id: String = GameState.skill_tree.equipped_active_slots[i] if playing else ""
		var node: SkillNodeDefinition = SkillTreeDatabase.get_node(id) if id != "" else null
		_names[i].text = node.display_name if node != null else SkillKeys.slot_name(i)
		_icons[i].texture = PixelArtFactory.get_skill_icon(node.icon_id if node != null else "skill_empty")
		var dim: float = 1.0 if extra or i < SkillKeys.MAIN else 0.55
		_names[i].modulate.a = dim
		_icons[i].modulate.a = dim
		_style_key(i)
	_say(HINT_SHIFT if SkillKeys.uses_shift() else HINT, UiTheme.TEXT_MUTED)


func _style_key(i: int) -> void:
	var on: bool = i == _waiting
	key_buttons[i].text = WAITING if on else SkillKeys.long_label(i)
	style_choice(key_buttons[i], on)


func _say(text: String, color: Color) -> void:
	_message.text = text
	_message.add_theme_color_override("font_color", color)


# --- Esperar una tecla --------------------------------------------------------------------

func _wait_for(slot: int) -> void:
	SoundManager.play_sfx("ui_click")
	_stop_waiting()
	_waiting = slot
	_style_key(slot)
	key_buttons[slot].grab_focus(true)
	_say("%s: pulsa una tecla o un botón del ratón · Esc cancela · Supr la quita" % SkillKeys.slot_name(slot), UiTheme.TEXT_PARCHMENT)


func _stop_waiting() -> void:
	var slot: int = _waiting
	_waiting = -1
	if slot >= 0:
		_style_key(slot)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and _waiting >= 0:
		_stop_waiting()
		refresh()


# Antes que nadie: mientras se espera tecla, ninguna llega a la interfaz ni al juego.
func _input(event: InputEvent) -> void:
	if not is_visible_in_tree():
		return
	if _waiting < 0:
		if event.is_action_pressed("pause"):
			get_viewport().set_input_as_handled()
			SoundManager.play_sfx("ui_click")
			close_panel()
		elif event is InputEventKey and SkillKeys.read(event).y == KEY_DELETE:
			var slot: int = key_buttons.find(get_viewport().gui_get_focus_owner())
			if slot >= 0:
				get_viewport().set_input_as_handled()
				_clear(slot)
		return
	if event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if not mb.pressed:
			return
		if mb.button_index == MOUSE_BUTTON_LEFT: # deja de esperar y el clic sigue su camino
			_stop_waiting()
			refresh()
			return
	elif not (event is InputEventKey or event.is_action_type()):
		return
	get_viewport().set_input_as_handled()
	if event.is_action_pressed("pause"):
		SoundManager.play_sfx("ui_click")
		_stop_waiting()
		refresh()
		return
	if event is InputEventKey:
		var k: InputEventKey = event as InputEventKey
		var code: Key = k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
		if code in SkillKeys.MODIFIER_KEYS:
			_show_held(k, code)
			return
	var key: Vector3i = SkillKeys.read(event)
	if key == SkillKeys.NONE:
		return
	if key.x == SkillKeys.KIND_KEY and key.y == KEY_DELETE:
		_clear(_waiting)
		return
	var res: Dictionary = SkillKeys.assign(_waiting, key)
	if not bool(res["ok"]):
		SoundManager.play_sfx("shop_deny")
		_say("%s. Prueba con otra." % res["text"], BAD_COLOR)
		return
	SoundManager.play_sfx("ui_click")
	_waiting = -1
	refresh()
	_say(str(res["text"]), OK_COLOR)


# Un modificador solo no es una tecla: se enseña y se espera la otra.
func _show_held(k: InputEventKey, code: Key) -> void:
	var mods: int = (SkillKeys.SHIFT if k.shift_pressed else 0) | (SkillKeys.CTRL if k.ctrl_pressed else 0) | (SkillKeys.ALT if k.alt_pressed else 0)
	var own: int = {KEY_SHIFT: SkillKeys.SHIFT, KEY_CTRL: SkillKeys.CTRL, KEY_ALT: SkillKeys.ALT}.get(code, 0)
	mods = mods | own if k.pressed else mods & ~own
	key_buttons[_waiting].text = SkillKeys.mods_name(mods) + "…" if mods != 0 else WAITING


func _clear(slot: int) -> void:
	SoundManager.play_sfx("ui_click")
	_waiting = -1
	SkillKeys.clear(slot)
	refresh()
	_say("%s se queda sin tecla" % SkillKeys.slot_name(slot), OK_COLOR)
