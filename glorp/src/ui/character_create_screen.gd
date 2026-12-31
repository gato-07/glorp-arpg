class_name CharacterCreateScreen
extends Control
## Creación de personaje. Las opciones de aspecto salen de HeroArt: añadir una allí basta.

signal back_requested()
signal created(id: String)

const NAME_A: Array[String] = ["Glor", "Bib", "Mor", "Vex", "Ul", "Quin", "Tor", "Ez", "Nim", "Ror", "Yss", "Fan", "Dra", "Pel", "Ox"]
const NAME_B: Array[String] = ["pio", "ula", "dred", "ina", "gorn", "eth", "obo", "wick", "ax", "ena", "ulf", "is", "ombra", "ez", "ana"]

const STORY_LABEL: String = "Historia de origen · Opcional"

var appearance: Dictionary = {}
var weapon_id: String = ""
var origin_story: String = ""
var _story_btn: Button
var _movers: Array[Array] = []

var _name_edit: LineEdit
var _name_error: Label
var _view: HeroView
var _rows: Array[_OptionRow] = []
var _anim_btns: Dictionary = {}
var _weapon_btns: Dictionary = {}
var _weapon_name: Label
var _weapon_text: Label


## Fila de una opción: flechas con el nombre del valor o muestras de color. Se maneja con clic,
## rueda o, enfocada, con izquierda y derecha.
class _OptionRow:
	extends Control

	signal changed(id: String, value: int)

	const LABEL_W: float = 62.0

	var id: String = ""
	var value: int = 0:
		set(v):
			value = v
			queue_redraw()
	var _count: int = 0
	var _swatches: bool = false
	var _hover: bool = false

	func _init(option_id: String) -> void:
		id = option_id
		_count = maxi(1, HeroArt.option_count(id))
		_swatches = HeroArt.option_swatch(id, 0).a > 0.0
		focus_mode = Control.FOCUS_ALL
		custom_minimum_size = Vector2(196.0, 18.0)
		mouse_entered.connect(func() -> void: _hover = true; queue_redraw())
		mouse_exited.connect(func() -> void: _hover = false; queue_redraw())
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _cell_rect(i: int) -> Rect2:
		var w: float = minf(14.0, floorf((size.x - LABEL_W - 2.0) / float(_count)))
		return Rect2(LABEL_W + float(i) * w, 3.0, w - 2.0, size.y - 6.0)

	func _step(d: int) -> void:
		_choose(posmod(value + d, _count))

	func _choose(v: int) -> void:
		if v != value:
			value = v
			SoundManager.play_sfx("ui_click", 0.08, -12.0)
			changed.emit(id, v)

	func _gui_input(event: InputEvent) -> void:
		if event.is_action_pressed("ui_left", true) or event.is_action_pressed("ui_right", true):
			_step(1 if event.is_action_pressed("ui_right", true) else -1)
			accept_event()
			return
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb == null or not mb.pressed:
			return
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP or mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_step(1 if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1)
			accept_event()
		elif mb.button_index == MOUSE_BUTTON_LEFT and mb.position.x >= LABEL_W:
			if not _swatches:
				_step(-1 if mb.position.x < LABEL_W + (size.x - LABEL_W) * 0.5 else 1)
				return
			for i: int in range(_count):
				if _cell_rect(i).grow(1.0).has_point(mb.position):
					_choose(i)

	func _draw() -> void:
		var font: Font = get_theme_default_font()
		var focused: bool = has_focus()
		if focused or _hover:
			draw_rect(Rect2(Vector2.ZERO, size), Color(UiTheme.BRASS_BRIGHT, 0.10 if focused else 0.05))
		if focused:
			draw_rect(Rect2(0.0, 2.0, 2.0, size.y - 4.0), UiTheme.TESLA_CYAN)
		draw_string(font, Vector2(6.0, 13.0), HeroArt.option_label(id), HORIZONTAL_ALIGNMENT_LEFT, LABEL_W - 6.0, 9, UiTheme.TEXT_PARCHMENT if focused else UiTheme.TEXT_MUTED)
		if _swatches:
			for i: int in range(_count):
				var r: Rect2 = _cell_rect(i)
				if i == value:
					draw_rect(r.grow(2.0), Color("#0c0a12"))
					draw_rect(r.grow(1.0), Color("#fff6cf"))
				else:
					draw_rect(r.grow(1.0), Color("#0c0a12"))
				var col: Color = HeroArt.option_swatch(id, i)
				draw_rect(r, col)
				draw_rect(Rect2(r.position, Vector2(r.size.x, 2.0)), col.lightened(0.25))
			return
		var box := Rect2(LABEL_W, 1.0, size.x - LABEL_W - 2.0, size.y - 2.0)
		draw_rect(box, Color(0.045, 0.040, 0.075, 0.92))
		draw_rect(box.grow(-0.5), Color(UiTheme.BRASS_BORDER, 0.75 if focused or _hover else 0.35), false, 1.0)
		draw_string(font, Vector2(box.position.x + 12.0, 13.0), HeroArt.option_value_name(id, value), HORIZONTAL_ALIGNMENT_CENTER, box.size.x - 24.0, 9, UiTheme.TEXT_PARCHMENT)
		var arrow: Color = UiTheme.BRASS_BRIGHT if focused or _hover else UiTheme.BRASS_BORDER
		for k: int in range(4):
			draw_rect(Rect2(box.position.x + 4.0 + float(k), size.y * 0.5 - 1.0 - float(k), 1.0, 2.0 + float(k) * 2.0), arrow)
			draw_rect(Rect2(box.end.x - 5.0 - float(k), size.y * 0.5 - 1.0 - float(k), 1.0, 2.0 + float(k) * 2.0), arrow)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var heading: Control = TitleScreen.make_heading("Nuevo personaje")
	add_child(heading)
	_movers.append([heading, Vector2(0.0, -70.0)])
	_build_preview()
	_build_form()

	var bottom := HBoxContainer.new()
	bottom.alignment = BoxContainer.ALIGNMENT_CENTER
	bottom.position = Vector2(100.0, 320.0)
	bottom.custom_minimum_size = Vector2(440.0, 26.0)
	bottom.add_theme_constant_override("separation", 12)
	add_child(bottom)
	_movers.append([bottom, Vector2(0.0, 60.0)])
	bottom.add_child(TitleScreen.make_button("Volver", false, back_requested.emit, 100.0, 0, "ui_back"))
	_story_btn = TitleScreen.make_button(STORY_LABEL, false, _open_story, 176.0, 0, "ui_open")
	_story_btn.add_theme_font_size_override("font_size", 9)
	bottom.add_child(_story_btn)
	bottom.add_child(TitleScreen.make_button("Comenzar", true, _submit, 140.0, 0, "none"))
	var story_editor := OriginStoryPanel.new()
	story_editor.name = "OriginStoryPanel"
	add_child(story_editor)
	story_editor.saved.connect(func(story: String) -> void:
		origin_story = story
		_story_btn.text = "Historia de origen ✓" if story.strip_edges() != "" else STORY_LABEL
		_story_btn.grab_focus())
	story_editor.cancelled.connect(_story_btn.grab_focus)


## Piezas que la portada hace entrar, con su dirección.
func movers() -> Array[Array]:
	return _movers


func _panel(r: Rect2) -> Panel:
	var p := Panel.new()
	p.add_theme_stylebox_override("panel", UiTheme.make_ornate_panel(UiTheme.BRASS_BORDER, Color(0.047, 0.040, 0.078, 0.92)))
	p.position = r.position
	p.size = r.size
	add_child(p)
	_movers.append([p, Vector2(-120.0 if r.position.x < 100.0 else 120.0, 0.0)])
	UiTheme.attach_corner_rivets(p)
	return p


func _build_preview() -> void:
	var p: Panel = _panel(Rect2(22.0, 58.0, 158.0, 254.0))
	_view = HeroView.new()
	_view.position = Vector2(7.0, 14.0)
	_view.size = Vector2(144.0, 170.0)
	p.add_child(_view)
	var anims := HBoxContainer.new()
	anims.position = Vector2(8.0, 196.0)
	anims.custom_minimum_size = Vector2(142.0, 20.0)
	anims.add_theme_constant_override("separation", 4)
	p.add_child(anims)
	for a: Array in [["idle", "Quieto"], ["walk", "Andar"], ["attack", "Atacar"]]:
		var b: Button = TitleScreen.make_button(a[1], false, _set_anim.bind(a[0]), 0.0, 9)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		anims.add_child(b)
		_anim_btns[a[0]] = b
	var tools := HBoxContainer.new()
	tools.position = Vector2(8.0, 222.0)
	tools.custom_minimum_size = Vector2(142.0, 20.0)
	tools.add_theme_constant_override("separation", 4)
	p.add_child(tools)
	for t: Array in [["Girar", func() -> void: _view.flip = not _view.flip], ["Aleatorio", _randomize_look]]:
		var b: Button = TitleScreen.make_button(t[0], false, t[1], 0.0, 9)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tools.add_child(b)


func _caption(parent: Control, text: String, pos: Vector2) -> Label:
	var l := Label.new()
	l.text = text
	l.position = pos
	l.add_theme_font_size_override("font_size", 10)
	l.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT)
	parent.add_child(l)
	return l


func _build_form() -> void:
	var p: Panel = _panel(Rect2(190.0, 58.0, 428.0, 254.0))
	_caption(p, "Nombre", Vector2(14.0, 11.0))
	_name_edit = LineEdit.new()
	_name_edit.position = Vector2(76.0, 7.0)
	_name_edit.max_length = SaveManager.NAME_MAX
	_name_edit.select_all_on_focus = true
	_name_edit.add_theme_font_size_override("font_size", 11)
	_name_edit.add_theme_color_override("font_color", UiTheme.TEXT_PARCHMENT)
	_name_edit.add_theme_color_override("caret_color", UiTheme.TESLA_CYAN)
	for s: Array in [["normal", UiTheme.BRASS_BORDER], ["focus", UiTheme.TESLA_CYAN]]:
		var sb: StyleBoxFlat = UiTheme.make_slot_style(s[1], Color("#0b0812"))
		sb.set_corner_radius_all(0)
		sb.content_margin_left = 6.0
		sb.content_margin_top = 0.0
		sb.content_margin_bottom = 0.0
		_name_edit.add_theme_stylebox_override(s[0], sb)
	_name_edit.text_changed.connect(func(_t: String) -> void: _show_error(""))
	_name_edit.text_submitted.connect(func(_t: String) -> void: _submit())
	p.add_child(_name_edit)
	_name_edit.size = Vector2(150.0, 20.0)
	var dice: Button = TitleScreen.make_button("Otro", false, _random_name, 38.0, 9)
	dice.position = Vector2(231.0, 9.0)
	p.add_child(dice)
	dice.size = Vector2(38.0, 20.0)
	_name_error = _caption(p, "", Vector2(275.0, 12.0))
	_name_error.add_theme_font_size_override("font_size", 8)
	_name_error.add_theme_color_override("font_color", Color("#ff94a0"))

	var div: ColorRect = UiTheme.make_divider()
	div.position = Vector2(12.0, 37.0)
	div.size = Vector2(404.0, 1.0)
	p.add_child(div)

	var ids: Array[String] = HeroArt.get_option_ids()
	var per_col: int = int(ceil(float(ids.size()) / 2.0))
	var step: float = minf(23.0, 118.0 / float(maxi(1, per_col)))
	for i: int in range(ids.size()):
		var row := _OptionRow.new(ids[i])
		row.position = Vector2(12.0 + float(i / per_col) * 206.0, 42.0 + float(i % per_col) * step)
		row.size = Vector2(198.0, 18.0)
		row.changed.connect(_on_option_changed)
		p.add_child(row)
		_rows.append(row)

	var div2: ColorRect = UiTheme.make_divider()
	div2.position = Vector2(12.0, 162.0)
	div2.size = Vector2(404.0, 1.0)
	p.add_child(div2)
	_caption(p, "Arma inicial", Vector2(14.0, 166.0))
	var weapons := HBoxContainer.new()
	weapons.position = Vector2(14.0, 184.0)
	weapons.add_theme_constant_override("separation", 5)
	p.add_child(weapons)
	for id: String in SaveManager.START_WEAPONS:
		var data: ItemData = ItemDatabase.get_item_data(id)
		if data == null:
			continue
		var b: Button = TitleScreen.make_button("", false, _set_weapon.bind(id), 32.0)
		b.custom_minimum_size = Vector2(32.0, 32.0)
		b.tooltip_text = ""
		var icon := TextureRect.new()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.texture = PixelArtFactory.get_item_icon(data.icon_id)
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(4.0, 4.0)
		icon.size = Vector2(24.0, 24.0)
		b.add_child(icon)
		b.mouse_entered.connect(_describe_weapon.bind(id))
		b.focus_entered.connect(_describe_weapon.bind(id))
		b.mouse_exited.connect(func() -> void: _describe_weapon(weapon_id))
		b.focus_exited.connect(func() -> void: _describe_weapon(weapon_id))
		weapons.add_child(b)
		_weapon_btns[id] = b
	_weapon_name = _caption(p, "", Vector2(242.0, 180.0))
	_weapon_text = _caption(p, "", Vector2(242.0, 195.0))
	_weapon_text.add_theme_font_size_override("font_size", 9)
	_weapon_text.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	_weapon_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_weapon_text.custom_minimum_size = Vector2(174.0, 0.0)
	_weapon_text.size = Vector2(174.0, 48.0)


## Botón de volver del mando con la historia abierta: cierra el editor, no la pantalla.
func handle_back() -> bool:
	var story: OriginStoryPanel = get_node("OriginStoryPanel") as OriginStoryPanel
	if not story.visible:
		return false
	story.close()
	_story_btn.grab_focus()
	return true


func open() -> void:
	appearance = HeroArt.default_appearance()
	_randomize_look()
	_random_name()
	_view.flip = false
	_set_anim("idle")
	_set_weapon(_weapon_btns.keys()[0])
	_name_edit.grab_focus.call_deferred()


func _rng() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.randomize()
	return rng


func _random_name() -> void:
	_name_edit.text = NAME_A.pick_random() + NAME_B.pick_random()
	_show_error("")


func _randomize_look() -> void:
	appearance = GameState.sanitize_appearance(HeroArt.random_appearance(_rng()))
	for r: _OptionRow in _rows:
		r.value = int(appearance.get(r.id, 0))
	_view.appearance = appearance


func _on_option_changed(id: String, value: int) -> void:
	appearance = appearance.duplicate()
	appearance[id] = value
	_view.appearance = appearance


func _mark(btns: Dictionary, chosen: String) -> void:
	for key: String in btns:
		var on: bool = key == chosen
		var b: Button = btns[key]
		TitleScreen.style_choice(b, on)


func _set_anim(a: String) -> void:
	_view.anim = a
	_mark(_anim_btns, a)


func _set_weapon(id: String) -> void:
	weapon_id = id
	_mark(_weapon_btns, id)
	_describe_weapon(id)


func _describe_weapon(id: String) -> void:
	var data: ItemData = ItemDatabase.get_item_data(id)
	if data == null:
		return
	_weapon_name.text = data.display_name
	var hands: String = "A dos manos" if data.handedness == GameEnums.WeaponHandedness.TWO_HAND else "A una mano, con broquel"
	_weapon_text.text = "%s. Daño %d-%d.\n%s" % [hands, int(data.base_min_damage), int(data.base_max_damage), data.description]


func _show_error(text: String) -> void:
	_name_error.text = text


func _submit() -> void:
	var problem: String = SaveManager.name_problem(_name_edit.text)
	if problem != "":
		_show_error(problem)
		SoundManager.play_sfx("shop_deny", 0.0, -8.0)
		_name_edit.grab_focus()
		return
	var id: String = SaveManager.create_character(_name_edit.text, appearance, weapon_id, origin_story)
	if id == "":
		_show_error("No se pudo guardar en el disco")
		return
	SoundManager.play_sfx("ui_play", 0.02, -5.0)
	created.emit(id)


func _open_story() -> void:
	(get_node("OriginStoryPanel") as OriginStoryPanel).open(origin_story)
