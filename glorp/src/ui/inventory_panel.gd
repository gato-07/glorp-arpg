class_name InventoryPanel
extends PanelContainer
## Inventario con arrastrar y soltar. El modelo no cambia hasta que se suelta: mientras se arrastra
## solo hay un dibujo siguiendo al cursor, así que cancelar nunca puede perder el objeto.

signal closed()

# Zonas de arrastre. GRID y EQUIP coinciden con ItemMover; el cinturón son las casillas 0..3.
const GRID: int = ItemMover.GRID
const EQUIP: int = ItemMover.EQUIP
const BELT: int = 2
const NOWHERE := Vector2i(-1, 0)
const GROUND := Vector2i(-2, 0)

const INV_COLS: int = Inventory.COLS
const INV_COUNT: int = Inventory.CAPACITY
const MARKS_BUDGET_USEC: int = 2000
const CELL: float = 36.0
const GAP: float = 2.0
const DRAG_START: float = 3.0
const DOLL_SIZE := Vector2(258.0, 188.0)

const PAPERDOLL_LAYOUT: Array[Dictionary] = [
	{"slot": GameEnums.EquipSlot.RELIC, "label": "Reliq.", "pos": Vector2(0.0, 0.0)},
	{"slot": GameEnums.EquipSlot.MAIN_HAND, "label": "Princ.", "pos": Vector2(0.0, 38.0)},
	{"slot": GameEnums.EquipSlot.HANDS, "label": "Guant.", "pos": Vector2(0.0, 76.0)},
	{"slot": GameEnums.EquipSlot.RING_1, "label": "Anillo", "pos": Vector2(0.0, 114.0)},
	{"slot": GameEnums.EquipSlot.BELT, "label": "Cint.", "pos": Vector2(0.0, 152.0)},
	{"slot": GameEnums.EquipSlot.HEAD, "label": "Casco", "pos": Vector2(38.0, 0.0)},
	{"slot": GameEnums.EquipSlot.AMULET, "label": "Amul.", "pos": Vector2(184.0, 0.0)},
	{"slot": GameEnums.EquipSlot.CLOAK, "label": "Capa", "pos": Vector2(222.0, 0.0)},
	{"slot": GameEnums.EquipSlot.OFF_HAND, "label": "Sec.", "pos": Vector2(222.0, 38.0)},
	{"slot": GameEnums.EquipSlot.CHEST, "label": "Pech.", "pos": Vector2(222.0, 76.0)},
	{"slot": GameEnums.EquipSlot.RING_2, "label": "Anillo", "pos": Vector2(222.0, 114.0)},
	{"slot": GameEnums.EquipSlot.FEET, "label": "Botas", "pos": Vector2(222.0, 152.0)},
]
const STATS: Array[Array] = [
	["hp", "Vida", Color("#FF7A85")], ["mana", "Maná", Color("#74C7FF")],
	["dmg", "Daño", Color("#E0D8C8")], ["armor", "Armadura", Color("#B9C2D6")],
	["crit", "Crítico", Color("#FFD94A")], ["aspeed", "V. ataque", Color("#9CE8B4")],
	["mspeed", "Paso", Color("#9CE8B4")], ["leech", "Robo v.", Color("#FF7A85")],
	["cdr", "Enfriam.", Color("#42F5E6")], ["proc", "Proc tech", Color("#42F5E6")],
]

## Los pone el HUD
var tooltip_ref: ItemTooltip = null
var belt_panels: Array[Panel] = []
var console_rect: Rect2 = Rect2()

var _title: Label
var _shards_label: Label
var _hint: Label
var _figure: _HeroFigure
var _stat_labels: Dictionary = {}
var _layer: _DragLayer

var _inv_panels: Array[Panel] = []
var _inv_icons: Array[TextureRect] = []
var _inv_counts: Array[Label] = []
## Casilla (Vector2i) -> etiqueta con el nivel que falta
var _level_tags: Dictionary = {}
## Flechita de «te mejora» de cada casilla de la rejilla
var _marks: Array[TextureRect] = []
var _marks_left: int = 0
var _equip_panels: Dictionary = {}
var _equip_icons: Dictionary = {}
var _equip_labels: Dictionary = {}

var _marked_level: int = -1
var _selected_inv_index: int = -1
var _press_src: Vector2i = NOWHERE
var _press_at: Vector2 = Vector2.ZERO
var _dragging: bool = false
var _drag_item: ItemInstance = null
var _drag_qty: int = -1
var _drag_from: Vector2i = NOWHERE


# Retrato animado bajo un arco con halo, sobre un pedestal.
class _HeroFigure:
	extends Control

	const SIZE := Vector2(106.0, 108.0)
	var frames: Array[Texture2D] = []
	var _t: float = 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	func _process(delta: float) -> void:
		if is_visible_in_tree():
			_t += delta
			queue_redraw()

	func _draw() -> void:
		var c := Vector2(SIZE.x * 0.5, 52.0)
		var brass := UiTheme.BRASS_BORDER
		for i: int in range(5):
			draw_circle(c, 48.0 - float(i) * 9.0, Color(0.26, 0.55, 0.62, 0.035 + 0.008 * sin(_t * 1.6)))
		draw_arc(c, 50.0, PI, TAU, 40, Color(brass, 0.55), 1.0)
		draw_arc(c, 46.0, PI, TAU, 40, Color(brass, 0.22), 1.0)
		for side: float in [-1.0, 1.0]:
			draw_line(c + Vector2(side * 50.0, 0.0), Vector2(c.x + side * 50.0, 100.0), Color(brass, 0.55), 1.0)
			draw_line(c + Vector2(side * 46.0, 0.0), Vector2(c.x + side * 46.0, 100.0), Color(brass, 0.22), 1.0)
		# Runas que giran despacio
		for i: int in range(8):
			var p: Vector2 = c + Vector2.from_angle(_t * 0.12 + float(i) * TAU / 8.0) * 40.0
			draw_rect(Rect2(p.round(), Vector2(2.0, 2.0)), Color(UiTheme.TESLA_CYAN, 0.16 + 0.12 * sin(_t * 2.0 + float(i))))
		# Pedestal
		draw_rect(Rect2(c.x - 34.0, 98.0, 68.0, 3.0), UiArt.IRON[3])
		draw_rect(Rect2(c.x - 34.0, 98.0, 68.0, 1.0), UiArt.BRASS[3])
		draw_rect(Rect2(c.x - 40.0, 101.0, 80.0, 6.0), UiArt.IRON[1])
		draw_rect(Rect2(c.x - 40.0, 106.0, 80.0, 1.0), UiArt.BRASS[1])
		draw_rect(Rect2(c.x - 2.0, 102.0, 4.0, 3.0), UiTheme.TESLA_CYAN.darkened(0.25))
		if frames.is_empty():
			return
		var tex: Texture2D = frames[int(_t * 5.0) % frames.size()]
		var used: Rect2i = _bounds()
		var k: float = floorf(minf(92.0 / float(used.size.y), 96.0 / float(used.size.x)))
		k = maxf(1.0, k)
		draw_set_transform(Vector2(c.x, 99.0), 0.0, Vector2(1.0, 0.3))
		draw_circle(Vector2.ZERO, 22.0, Color(0.0, 0.0, 0.0, 0.45))
		draw_set_transform(Vector2.ZERO)
		var at := Vector2(c.x - (float(used.position.x) + float(used.size.x) * 0.5) * k, 99.0 - float(used.end.y) * k)
		draw_texture_rect(tex, Rect2(at.round(), tex.get_size() * k), false)

	var _bounds_for: Texture2D = null
	var _bounds_rect: Rect2i = Rect2i(0, 0, 1, 1)

	# Unión de lo pintado en todos los cuadros: el encuadre no baila al respirar.
	func _bounds() -> Rect2i:
		if _bounds_for != frames[0]:
			_bounds_for = frames[0]
			_bounds_rect = frames[0].get_image().get_used_rect()
			for f: Texture2D in frames:
				_bounds_rect = _bounds_rect.merge(f.get_image().get_used_rect())
			if _bounds_rect.size.x <= 0 or _bounds_rect.size.y <= 0:
				_bounds_rect = Rect2i(0, 0, 1, 1)
		return _bounds_rect


# Capa por encima de todo: marcos de destino, sombra del origen y objeto en la mano.
class _DragLayer:
	extends Control

	const GOOD := Color("#7CE88C")
	const BAD := Color("#E65C6C")
	var icon: Texture2D = null
	var qty: int = 1
	var at: Vector2 = Vector2.ZERO
	var source: Rect2 = Rect2()
	var dim_source: float = 0.0
	var allowed: Array[Rect2] = []
	var denied: Array[Rect2] = []
	var hover: Rect2 = Rect2()
	var hover_ok: bool = false
	var to_ground: bool = false

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		top_level = true
		z_index = 98
		visible = false

	func _draw() -> void:
		draw_rect(source.grow(-1.0), Color(0.03, 0.03, 0.05, dim_source))
		for r: Rect2 in denied:
			draw_rect(r.grow(-1.0), Color(BAD, 0.16))
			draw_rect(r.grow(-0.5), Color(BAD, 0.55), false, 1.0)
		for r: Rect2 in allowed:
			draw_rect(r.grow(-1.0), Color(GOOD, 0.14))
			draw_rect(r.grow(-0.5), GOOD, false, 1.0)
		if hover.size.x > 0.0:
			var col: Color = GOOD if hover_ok else BAD
			draw_rect(hover.grow(-1.0), Color(col, 0.26))
			draw_rect(hover.grow(-1.0), col, false, 2.0)
		if icon == null:
			return
		var r := Rect2((at - Vector2(16.0, 18.0)).round(), Vector2(32.0, 32.0))
		draw_texture_rect(icon, Rect2(r.position + Vector2(2.0, 3.0), r.size), false, Color(0.0, 0.0, 0.0, 0.45))
		draw_texture_rect(icon, r, false)
		var font: Font = get_theme_default_font()
		if qty > 1:
			var p: Vector2 = r.position + Vector2(0.0, 32.0)
			draw_string_outline(font, p, str(qty), HORIZONTAL_ALIGNMENT_RIGHT, 32.0, 9, 3, Color("#0c0a12"))
			draw_string(font, p, str(qty), HORIZONTAL_ALIGNMENT_RIGHT, 32.0, 9, UiTheme.TEXT_PARCHMENT)
		if to_ground:
			var p: Vector2 = r.position + Vector2(-34.0, 43.0)
			draw_string_outline(font, p, "Tirar al suelo", HORIZONTAL_ALIGNMENT_CENTER, 100.0, 9, 3, Color("#0c0a12"))
			draw_string(font, p, "Tirar al suelo", HORIZONTAL_ALIGNMENT_CENTER, 100.0, 9, Color("#FFD0A0"))


func _ready() -> void:
	visible = false
	add_theme_stylebox_override("panel", UiTheme.make_ornate_panel(UiTheme.BRASS_BORDER, UiTheme.PANEL_BG, 12, 9))
	UiTheme.attach_corner_rivets(self)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 4)
	add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 7)
	root.add_child(header)
	_title = UiTheme.make_title("Inventario")
	header.add_child(_title)
	var gem := TextureRect.new()
	gem.texture = UiArt.glyph("gem", Color("#2fd4c8"), Color("#e2fffb"))
	gem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	gem.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	header.add_child(gem)
	_shards_label = _label("0", 10, Color("#D8FFFA"))
	header.add_child(_shards_label)
	var sort_btn := Button.new()
	sort_btn.text = "Ordenar"
	sort_btn.custom_minimum_size = Vector2(0.0, 18.0)
	sort_btn.add_theme_font_size_override("font_size", 9)
	sort_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	UiTheme.style_button(sort_btn, UiTheme.BRASS_BORDER, false, 7, 0)
	sort_btn.pressed.connect(_on_sort_pressed)
	header.add_child(sort_btn)
	var close_btn: Button = UiTheme.make_close_button()
	close_btn.pressed.connect(close_panel)
	header.add_child(close_btn)
	root.add_child(UiTheme.make_divider())

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 8)
	root.add_child(body)
	var doll: Control = _add_pane(body, DOLL_SIZE)
	_build_doll(doll)
	var rows: int = INV_COUNT / INV_COLS
	var grid: Control = _add_pane(body, Vector2(
		float(INV_COLS) * (CELL + GAP) - GAP, float(rows) * (CELL + GAP) - GAP
	))
	for i: int in range(INV_COUNT):
		_build_inv_slot(grid, i)

	_hint = _label("Arrastra para mover · Clic derecho: equipar o usar · Mayús: media pila · Suelta fuera: tirar", 8, UiTheme.TEXT_MUTED)
	_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(_hint)

	_layer = _DragLayer.new()
	add_child(_layer)

	EventBus.inventory_changed.connect(refresh)
	EventBus.equipment_changed.connect(refresh)
	EventBus.player_stats_changed.connect(_refresh_stats)
	EventBus.skill_tree_changed.connect(_refresh_marks)
	EventBus.shards_changed.connect(_on_shards_changed)
	EventBus.player_level_changed.connect(_on_level_changed)
	visibility_changed.connect(_on_visibility_changed)
	refresh()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_EXIT_TREE:
		cancel_drag()


# Esc cancela el arrastre antes de que el HUD cierre el panel.
func _input(event: InputEvent) -> void:
	if _dragging and event.is_action_pressed("pause"):
		cancel_drag()
		get_viewport().set_input_as_handled()


func _label(text: String, font_size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl


func _add_pane(parent: Control, inner: Vector2) -> Control:
	var pane := PanelContainer.new()
	pane.add_theme_stylebox_override("panel", UiTheme.make_sub_panel(Color(0.55, 0.44, 0.24, 0.78), Color(0.060, 0.072, 0.108, 0.94), 5, 5))
	parent.add_child(pane)
	var canvas := Control.new()
	canvas.custom_minimum_size = inner
	pane.add_child(canvas)
	return canvas


func _build_doll(doll: Control) -> void:
	_figure = _HeroFigure.new()
	doll.add_child(_figure)
	_figure.position = Vector2(76.0, 0.0)
	_figure.size = _HeroFigure.SIZE
	for entry: Dictionary in PAPERDOLL_LAYOUT:
		var slot_id: int = int(entry["slot"])
		var made: Array = _build_slot(doll, entry["pos"] as Vector2, EQUIP, slot_id)
		_equip_panels[slot_id] = made[0]
		_equip_icons[slot_id] = made[1]
		var lbl: Label = _label(str(entry["label"]), 8, Color("#767F92"))
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		(made[0] as Panel).add_child(lbl)
		lbl.position = Vector2.ZERO
		lbl.size = Vector2(CELL, CELL)
		_equip_labels[slot_id] = lbl

	# Resumen bajo el pedestal
	for i: int in range(STATS.size()):
		var at := Vector2(42.0 + float(i % 2) * 89.0, 114.0 + float(i / 2) * 15.0)
		var name_lbl: Label = _label(str(STATS[i][1]), 8, UiTheme.TEXT_MUTED)
		doll.add_child(name_lbl)
		name_lbl.position = at
		var value: Label = _label("-", 8, STATS[i][2] as Color)
		value.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		doll.add_child(value)
		value.position = at + Vector2(38.0, 0.0)
		value.size = Vector2(43.0, 12.0)
		_stat_labels[STATS[i][0]] = value


func _build_slot(parent: Control, pos: Vector2, kind: int, idx: int) -> Array:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(panel)
	panel.position = pos
	panel.size = Vector2(CELL, CELL)
	var icon := TextureRect.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	panel.add_child(icon)
	icon.position = Vector2(2.0, 2.0)
	icon.size = Vector2(32.0, 32.0)
	_level_tags[Vector2i(kind, idx)] = make_level_tag(panel)
	panel.gui_input.connect(slot_input.bind(kind, idx, panel))
	panel.mouse_entered.connect(_show_tooltip.bind(Vector2i(kind, idx)))
	panel.mouse_exited.connect(_hide_tooltip)
	return [panel, icon]


## Marca de las armas que piden más nivel del que tienes: icono enrojecido y el nivel en la esquina.
static func make_level_tag(panel: Control) -> Label:
	var tag := Label.new()
	tag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	tag.add_theme_font_size_override("font_size", 8)
	tag.add_theme_color_override("font_color", ItemTooltip.TOO_HIGH)
	tag.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
	tag.add_theme_constant_override("outline_size", 3)
	panel.add_child(tag)
	tag.position = Vector2(2.0, 0.0)
	tag.size = Vector2(panel.size.x - 4.0, 11.0)
	return tag


static func mark_level(icon: TextureRect, tag: Label, item: ItemInstance) -> void:
	var low: bool = item != null and item.level_block(GameState.level) != ""
	icon.modulate = Color(1.0, 0.50, 0.50) if low else Color.WHITE
	tag.text = "Nv%d" % item.required_level() if low else ""


func _build_inv_slot(grid: Control, idx: int) -> void:
	var pos := Vector2(float(idx % INV_COLS), float(idx / INV_COLS)) * (CELL + GAP)
	var made: Array = _build_slot(grid, pos, GRID, idx)
	var panel: Panel = made[0]
	if idx < 4:
		var tag: Label = _label(str(idx + 1), 8, Color(0.26, 0.96, 0.90, 0.85))
		tag.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
		tag.add_theme_constant_override("outline_size", 2)
		panel.add_child(tag)
		tag.position = Vector2(3.0, 0.0)
	var count: Label = _label("", 9, UiTheme.TEXT_PARCHMENT)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
	count.add_theme_constant_override("outline_size", 3)
	panel.add_child(count)
	count.position = Vector2(4.0, 22.0)
	count.size = Vector2(29.0, 13.0)
	_marks.append(ItemVerdict.make_mark(panel))
	_inv_panels.append(panel)
	_inv_icons.append(made[1])
	_inv_counts.append(count)


func close_panel() -> void:
	cancel_drag()
	_selected_inv_index = -1
	_hide_tooltip()
	visible = false
	closed.emit()


func _on_visibility_changed() -> void:
	if visible:
		refresh()
	else:
		cancel_drag()


func _on_sort_pressed() -> void:
	cancel_drag()
	_selected_inv_index = -1
	if not GameState.reserved.is_empty():
		_complain("No puedes ordenar con un trato abierto")
		return
	GameState.inventory.sort_items()
	SoundManager.play_sfx("ui_click")
	EventBus.inventory_changed.emit()


# También se emite con cada gota de experiencia: solo interesa el nivel.
func _on_level_changed(level: int, _xp: int, _next: int, _points: int) -> void:
	if level != _marked_level:
		_marked_level = level
		refresh()


func _on_shards_changed(shards: int) -> void:
	_shards_label.text = str(shards)


func refresh() -> void:
	# Si el objeto cambió de sitio por otra vía, el arrastre ya no es válido
	if _press_src != NOWHERE and _item(_press_src) != _drag_item:
		cancel_drag()
	if not visible:
		return
	_title.text = "Inventario" if GameState.character_name == "" else "Inventario de %s" % GameState.character_name
	_shards_label.text = str(GameState.shards)
	_figure.frames = PixelArtFactory.get_hero_frames(GameState.appearance, "idle")
	var blocked: bool = GameState.equipment.is_offhand_blocked_by_two_hand()
	var chosen: ItemInstance = GameState.inventory.get_item(_selected_inv_index)

	for slot_id: int in _equip_panels:
		var item: ItemInstance = GameState.equipment.get_item(slot_id)
		var icon: TextureRect = _equip_icons[slot_id]
		var lbl: Label = _equip_labels[slot_id]
		var fits: bool = chosen != null and GameState.equipment.can_equip_in_slot(chosen, slot_id)
		var is_off_blocked: bool = blocked and slot_id == GameEnums.EquipSlot.OFF_HAND
		mark_level(icon, _level_tags[Vector2i(EQUIP, slot_id)], null) # lo ya puesto no se discute
		if item != null:
			icon.texture = PixelArtFactory.get_instance_icon(item)
		elif is_off_blocked:
			# El arma a dos manos se asoma, atenuada, en la otra mano
			icon.texture = PixelArtFactory.get_instance_icon(GameState.equipment.get_item(GameEnums.EquipSlot.MAIN_HAND))
			icon.modulate = Color(0.55, 0.45, 0.40, 0.38)
		else:
			icon.texture = _slot_silhouette(slot_id)
		lbl.visible = item == null and not is_off_blocked and icon.texture == null
		var border: Color = Color(0.36, 0.34, 0.30, 0.78)
		if item != null:
			border = _border_for(item)
		elif is_off_blocked:
			border = Color(0.68, 0.46, 0.22, 0.85)
		_style_slot(_equip_panels[slot_id], item, UiTheme.BRASS_BRIGHT if fits else border, 2 if fits else 1)

	for i: int in range(INV_COUNT):
		var item: ItemInstance = GameState.inventory.get_item(i)
		var sel: bool = i == _selected_inv_index
		_inv_icons[i].texture = PixelArtFactory.get_instance_icon(item) if item != null else null
		mark_level(_inv_icons[i], _level_tags[Vector2i(GRID, i)], item)
		_inv_counts[i].text = str(item.quantity) if item != null and item.quantity > 1 else ""
		var border: Color = _border_for(item) if item != null else (Color("#2c6f73") if i < 4 else Color(0.28, 0.29, 0.36, 0.78))
		_style_slot(_inv_panels[i], item, UiTheme.BRASS_BRIGHT if sel else border, 2 if sel else 1)
	_refresh_stats()


# Tras cambiar de equipo hay que juzgar toda la bolsa: se reparte en varios fotogramas.
func _refresh_marks() -> void:
	_marks_left = INV_COUNT


func _process(_delta: float) -> void:
	if _marks_left <= 0 or not visible:
		return
	ItemVerdict.sync()
	var until: int = Time.get_ticks_usec() + MARKS_BUDGET_USEC
	while _marks_left > 0 and Time.get_ticks_usec() < until:
		_marks_left -= 1
		_marks[_marks_left].visible = ItemVerdict.of(GameState.inventory.get_item(_marks_left), true).kind == ItemVerdict.Kind.BETTER


func _style_slot(panel: Panel, item: ItemInstance, border: Color, width: int) -> void:
	var bg := Color(0.042, 0.050, 0.078, 0.95)
	if item != null:
		bg = Color(0.075, 0.088, 0.132, 0.96)
		if item.rarity != GameEnums.ItemRarity.COMMON:
			bg = bg.lerp(GameEnums.rarity_color(item.rarity), 0.10)
	panel.add_theme_stylebox_override("panel", UiTheme.make_slot_style(border, bg, width))


func _refresh_stats() -> void:
	var s: ComputedStats = GameState.computed_stats
	if s == null or not visible:
		return
	_refresh_marks()
	var v: Dictionary = {
		"hp": str(roundi(s.max_hp)), "mana": str(roundi(s.max_mana)),
		"dmg": "%d-%d" % [roundi(s.min_damage), roundi(s.max_damage)], "armor": str(roundi(s.armor)),
		"crit": "%.1f%%" % (s.crit_chance * 100.0), "aspeed": "%.2f" % s.attack_speed,
		"mspeed": str(roundi(s.move_speed)), "leech": "%.1f%%" % (s.life_leech * 100.0),
		"cdr": "%.1f%%" % (s.cooldown_reduction * 100.0), "proc": "%.1f%%" % (s.tech_proc_chance * 100.0),
	}
	for key: String in v:
		(_stat_labels[key] as Label).text = v[key]


func _border_for(item: ItemInstance) -> Color:
	return Color("#8b90a3") if item.rarity == GameEnums.ItemRarity.COMMON else GameEnums.rarity_color(item.rarity)


# Silueta del tipo de pieza que acepta la ranura vacía.
func _slot_silhouette(slot_id: int) -> Texture2D:
	var want: int = GameEnums.EquipSlot.RING_1 if slot_id == GameEnums.EquipSlot.RING_2 else slot_id
	for d: ItemData in ItemDatabase.get_equippable_pool():
		if d.equip_slot == want:
			return UiArt.silhouette(d.icon_id)
	return null


# ---------------------------------------------------------------- Ratón

func is_dragging() -> bool:
	return _dragging


## Entrada de cualquier casilla (rejilla, equipo o cinturón del HUD). El control que recibe la
## pulsación sigue recibiendo el movimiento y la suelta aunque el cursor salga de él.
func slot_input(event: InputEvent, kind: int, idx: int, ctrl: Control) -> void:
	if not (event is InputEventMouse):
		return
	var at: Vector2 = ctrl.get_global_transform_with_canvas() * (event as InputEventMouse).position
	var src := Vector2i(kind, idx)
	if event is InputEventMouseMotion:
		if _press_src != NOWHERE and not ((event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT):
			cancel_drag()  # la suelta se perdió fuera de la ventana
		elif _press_src != NOWHERE and not _dragging and at.distance_to(_press_at) >= DRAG_START:
			_start_drag()
		if _dragging:
			_update_drag(at)
		elif tooltip_ref != null and tooltip_ref.visible:
			tooltip_ref.update_position(at)
		return

	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null:
		return
	ctrl.accept_event()
	match mb.button_index:
		MOUSE_BUTTON_LEFT:
			if mb.pressed:
				if kind == EQUIP and mb.double_click:
					cancel_drag()
					_unequip(idx)
					return
				_press_src = src
				_press_at = at
				_drag_item = _item(src)
				_drag_qty = -1
				if _drag_item != null and mb.shift_pressed and _drag_item.quantity > 1:
					_drag_qty = _drag_item.quantity / 2
			elif _dragging:
				_drop(at)
			elif _press_src != NOWHERE:
				cancel_drag()
				_click(src)
		MOUSE_BUTTON_RIGHT:
			if not mb.pressed:
				return
			if _press_src != NOWHERE:
				cancel_drag()
				return
			_selected_inv_index = -1
			if kind == EQUIP:
				_unequip(idx)
			else:
				_use_or_equip(idx)
			refresh()
			_show_tooltip(src)
		MOUSE_BUTTON_MIDDLE:
			if mb.pressed and _press_src == NOWHERE and kind != EQUIP:
				_split_in_place(idx)


func _start_drag() -> void:
	if _drag_item == null:
		_press_src = NOWHERE
		return
	_dragging = true
	_drag_from = _core(_press_src)
	_selected_inv_index = -1
	refresh()
	_hide_tooltip()
	SoundManager.play_sfx("ui_click", 0.08, -14.0)

	_layer.icon = PixelArtFactory.get_instance_icon(_drag_item)
	_layer.qty = _drag_qty if _drag_qty > 0 else _drag_item.quantity
	_layer.source = _rect_of(_press_src)
	_layer.dim_source = 0.72 if _drag_qty < 0 else 0.30
	_layer.allowed.clear()
	_layer.denied.clear()
	if _drag_item.is_equippable():
		for slot_id: int in _equip_panels:
			var to := Vector2i(EQUIP, slot_id)
			if to == _drag_from:
				continue
			if _why_not(to) == "":
				_layer.allowed.append(_rect_of(to))
			else:
				_layer.denied.append(_rect_of(to))
	elif _drag_item.is_consumable():
		for i: int in range(belt_panels.size()):
			if _drag_from != Vector2i(GRID, i) and _why_not(Vector2i(BELT, i)) == "":
				_layer.allowed.append(_rect_of(Vector2i(BELT, i)))
	_layer.visible = true


func _update_drag(at: Vector2) -> void:
	var to: Vector2i = _target_at(at)
	_layer.at = at
	_layer.to_ground = to == GROUND
	_layer.hover = Rect2()
	if to.x >= 0 and _core(to) != _drag_from:
		_layer.hover = _rect_of(to)
		_layer.hover_ok = _why_not(to) == ""
	_layer.queue_redraw()


func _drop(at: Vector2) -> void:
	var to: Vector2i = _target_at(at)
	var from: Vector2i = _drag_from
	var qty: int = _drag_qty
	var still_there: bool = _item(from) == _drag_item
	var reason: String = _why_not(to) if to.x >= 0 else ""
	cancel_drag()
	if not still_there or to == NOWHERE or (to.x >= 0 and _core(to) == from):
		return
	if to == GROUND:
		_drop_to_ground(from, qty)
		return
	if reason != "":
		_complain(reason)
		return
	_apply(from, _core(to), qty)


## Suelta lo que se arrastra y lo deja donde estaba.
func cancel_drag() -> void:
	_press_src = NOWHERE
	_drag_item = null
	_drag_qty = -1
	_dragging = false
	if _layer != null:
		_layer.visible = false
		_layer.icon = null


func _core(at: Vector2i) -> Vector2i:
	return Vector2i(GRID, at.y) if at.x == BELT else at


func _item(at: Vector2i) -> ItemInstance:
	return ItemMover.item_at(GameState.inventory, GameState.equipment, _core(at))


func _why_not(to: Vector2i) -> String:
	if to.x == BELT and not _drag_item.is_consumable():
		return "Al cinturón solo van consumibles"
	return ItemMover.why_not(GameState.inventory, GameState.equipment, _drag_from, _core(to), _drag_qty)


func _rect_of(at: Vector2i) -> Rect2:
	var p: Panel = null
	match at.x:
		GRID:
			p = _inv_panels[at.y]
		EQUIP:
			p = _equip_panels[at.y]
		BELT:
			p = belt_panels[at.y]
	return p.get_global_rect()


func _target_at(at: Vector2) -> Vector2i:
	for i: int in range(belt_panels.size()):
		if belt_panels[i].get_global_rect().grow(1.0).has_point(at):
			return Vector2i(BELT, i)
	if not get_global_rect().has_point(at):
		return NOWHERE if console_rect.has_point(at) else GROUND
	for i: int in range(INV_COUNT):
		if _inv_panels[i].get_global_rect().grow(GAP * 0.5).has_point(at):
			return Vector2i(GRID, i)
	for slot_id: int in _equip_panels:
		if (_equip_panels[slot_id] as Panel).get_global_rect().grow(GAP * 0.5).has_point(at):
			return Vector2i(EQUIP, slot_id)
	return NOWHERE


# ---------------------------------------------------------------- Acciones

func _complain(text: String) -> void:
	EventBus.toast_message.emit(text, UiTheme.BRASS_BRIGHT)


func _notify_changes(equipment_too: bool) -> void:
	if equipment_too:
		GameState.recompute_stats(true)
		EventBus.equipment_changed.emit()
	EventBus.inventory_changed.emit()


# Lo ofrecido en un trato no se mueve hasta que acabe.
func _is_reserved(at: Vector2i) -> bool:
	if GameState.reserved_of(_item(at)) <= 0:
		return false
	_complain("Está ofrecido en el trato")
	return true


func _apply(from: Vector2i, to: Vector2i, qty: int) -> void:
	if _is_reserved(from) or _is_reserved(to):
		return
	var res: Dictionary = ItemMover.move(GameState.inventory, GameState.equipment, from, to, qty)
	if not bool(res["ok"]):
		_complain(str(res["message"]))
		return
	var touches_equip: bool = from.x == EQUIP or to.x == EQUIP
	SoundManager.play_sfx("equip" if touches_equip else "ui_click", 0.06, 0.0 if touches_equip else -10.0)
	_notify_changes(touches_equip)


func _drop_to_ground(from: Vector2i, qty: int) -> void:
	if _is_reserved(from):
		return
	var world: Node = get_tree().get_first_node_in_group("world_root")
	if world == null or not world.has_method("drop_item_near_player"):
		_complain("Aquí no se puede tirar nada")
		return
	var inv: Inventory = GameState.inventory
	var eq: Equipment = GameState.equipment
	var item: ItemInstance = ItemMover.take(inv, eq, from, qty)
	if item == null:
		return
	if not bool(world.call("drop_item_near_player", item)):
		ItemMover.give_back(inv, eq, from, item)
		_complain("Aquí no se puede tirar nada")
		return
	_notify_changes(from.x == EQUIP)


# Clic sin arrastre: el primero elige, el segundo coloca.
func _click(at: Vector2i) -> void:
	if at.x == BELT:
		_use_or_equip(at.y)
		return
	if _selected_inv_index >= 0:
		var from := Vector2i(GRID, _selected_inv_index)
		_selected_inv_index = -1
		if from != at:
			_apply(from, at, -1)
	elif at.x == GRID and _item(at) != null:
		_selected_inv_index = at.y
	refresh()
	_show_tooltip(at)


func _use_or_equip(idx: int) -> void:
	var item: ItemInstance = GameState.inventory.get_item(idx)
	if item == null:
		return
	if item.is_consumable():
		GameState.use_consumable_from_inventory(idx)
	elif item.is_equippable():
		var res: Dictionary = GameState.equip_from_inventory(idx)
		if not bool(res.get("ok", false)):
			_complain(str(res.get("message", "No se pudo equipar")))


func _unequip(slot_id: int) -> void:
	var worn: ItemInstance = GameState.equipment.get_item(slot_id)
	if worn == null:
		return
	if GameState.unequip_to_inventory(slot_id):
		# Armas de partidas antiguas: puestas se respetan, pero conviene avisar al quitarlas.
		if worn.level_block(GameState.level) != "":
			_complain("No podrás volver a empuñarla hasta el nivel %d" % worn.required_level())
		SoundManager.play_sfx("equip", 0.06, -4.0)
		_hide_tooltip()
	else:
		_complain("Inventario lleno")


func _split_in_place(idx: int) -> void:
	var item: ItemInstance = GameState.inventory.get_item(idx)
	var free_idx: int = GameState.inventory.find_free_slot()
	if item != null and item.quantity > 1 and free_idx >= 0:
		_apply(Vector2i(GRID, idx), Vector2i(GRID, free_idx), item.quantity / 2)


func _show_tooltip(at: Vector2i) -> void:
	if tooltip_ref == null or _dragging or not visible:
		return
	var item: ItemInstance = _item(at)
	var pos: Vector2 = get_global_mouse_position()
	if item != null:
		tooltip_ref.show_item(item, pos)
	elif at.x == EQUIP:
		var blocked: bool = at.y == GameEnums.EquipSlot.OFF_HAND and GameState.equipment.is_offhand_blocked_by_two_hand()
		tooltip_ref.show_text(GameEnums.slot_name(at.y), "Ocupada por el arma a dos manos" if blocked else "Ranura vacía", pos)
	else:
		tooltip_ref.hide_tooltip()


func _hide_tooltip() -> void:
	if tooltip_ref != null:
		tooltip_ref.hide_tooltip()
