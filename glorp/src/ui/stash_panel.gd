class_name StashPanel
extends PanelContainer
## Alijo del Bastión junto a la bolsa. Como en el inventario, el modelo no cambia hasta que se suelta:
## arrastrar, elegir una casilla o cambiar de pestaña a medias no puede perder nada. Aquí no se tira
## nada al suelo. Una posición es Vector2i(caja, casilla), ver Stash.

const CELL: float = 34.0
const GAP: float = 2.0
const DRAG_START: float = 3.0
const MARKS_BUDGET_USEC: int = 2000
## Al alejarse del cofre más de esto, se cierra.
const REACH: float = 72.0
const TAB: int = -5
const NAMES: Array[String] = ["I", "II", "III"]
const ACCENT := Color("#3FD68A")
const EMPTY_BORDER := Color(0.28, 0.29, 0.36, 0.78)
const PAD_MOVES: Dictionary = {
	JOY_BUTTON_DPAD_UP: Vector2i.UP, JOY_BUTTON_DPAD_DOWN: Vector2i.DOWN,
	JOY_BUTTON_DPAD_LEFT: Vector2i.LEFT, JOY_BUTTON_DPAD_RIGHT: Vector2i.RIGHT,
}
const KEY_MOVES: Dictionary = {
	KEY_UP: Vector2i.UP, KEY_DOWN: Vector2i.DOWN, KEY_LEFT: Vector2i.LEFT, KEY_RIGHT: Vector2i.RIGHT,
}

## Lo pone el HUD
var tooltip_ref: ItemTooltip = null
## Cofre desde el que se abrió; sin él (pruebas) no se mira la distancia.
var chest: Node2D = null
var tab: int = 0

var _title: Label
var _total: Label
var _bag_count: Label
var _tab_btns: Array[Button] = []
var _cells: Dictionary = {} # 0 = alijo, 1 = bolsa -> Array[Dictionary]
var _layer: InventoryPanel._DragLayer

var _press: Vector2i = Stash.NOWHERE
var _press_at := Vector2.ZERO
var _press_shift: bool = false
var _dragging: bool = false
var _drag_item: ItemInstance = null
var _drag_qty: int = -1
## Casilla elegida con clic, Intro o A: la siguiente pulsación coloca.
var _picked: Vector2i = Stash.NOWHERE
var _picked_item: ItemInstance = null
## Cursor de teclado y mando: x 0..15 (8 y más es la bolsa). Oculto hasta que se usa.
var _cursor := Vector2i(-1, 0)
var _stick_free: Dictionary = {}
var _marks_left: int = 0


func _init() -> void:
	visible = false


func _ready() -> void:
	FolkPanelKit.frame(self, ACCENT, 9, 7)
	UiTheme.attach_corner_rivets(self)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 3)
	add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 7)
	root.add_child(header)
	_title = UiTheme.make_title("Alijo")
	header.add_child(_title)
	_total = _label("", 9, UiTheme.TEXT_MUTED)
	header.add_child(_total)
	var close_btn: Button = UiTheme.make_close_button()
	close_btn.pressed.connect(close_panel)
	header.add_child(close_btn)
	root.add_child(FolkPanelKit.rule(ACCENT))

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 6)
	root.add_child(body)
	for side: int in range(2):
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", 3)
		body.add_child(col)
		var bar := HBoxContainer.new()
		bar.custom_minimum_size = Vector2(0.0, 18.0)
		bar.add_theme_constant_override("separation", 3)
		col.add_child(bar)
		if side == 0:
			for i: int in range(Stash.TABS):
				var b: Button = _button("", select_tab.bind(i))
				b.custom_minimum_size.x = 62.0
				_tab_btns.append(b)
				bar.add_child(b)
			var gap := Control.new()
			gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bar.add_child(gap)
		else:
			_bag_count = _label("", 9, UiTheme.BRASS_BRIGHT)
			_bag_count.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			bar.add_child(_bag_count)
		var sort_btn: Button = _button("Ordenar", _on_sort.bind(side))
		UiTheme.skin_button(sort_btn, UiTheme.ButtonLevel.NORMAL, UiTheme.BRASS_BORDER, 7, 0)
		bar.add_child(sort_btn)
		var pane := PanelContainer.new()
		pane.add_theme_stylebox_override("panel", UiTheme.make_sub_panel(
			Color(ACCENT.darkened(0.35), 0.8) if side == 0 else Color(0.55, 0.44, 0.24, 0.78), Color(0.060, 0.072, 0.108, 0.94), 4, 4))
		col.add_child(pane)
		var canvas := Control.new()
		canvas.custom_minimum_size = Vector2(float(Inventory.COLS), float(Inventory.ROWS)) * (CELL + GAP) - Vector2(GAP, GAP)
		pane.add_child(canvas)
		var made: Array[Dictionary] = []
		for i: int in range(Inventory.CAPACITY):
			made.append(_build_cell(canvas, side, i))
		_cells[side] = made

	var hint: Label = _label("Arrastra para mover · Clic derecho o Mayús+clic: al otro lado · Mayús y arrastrar: media pila", 8, UiTheme.TEXT_MUTED)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	root.add_child(hint)
	_layer = InventoryPanel._DragLayer.new()
	add_child(_layer)

	EventBus.inventory_changed.connect(refresh)
	EventBus.equipment_changed.connect(refresh)
	EventBus.skill_tree_changed.connect(refresh)
	visibility_changed.connect(_cancel)


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_EXIT_TREE:
		_cancel()


# --- Montaje ------------------------------------------------------------------------

func _label(text: String, font_size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl


func _button(text: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.focus_mode = Control.FOCUS_NONE # las flechas son del cursor de casillas
	b.custom_minimum_size = Vector2(0.0, 18.0)
	b.add_theme_font_size_override("font_size", 9)
	b.pressed.connect(action)
	return b


func _build_cell(parent: Control, side: int, idx: int) -> Dictionary:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(panel)
	panel.position = Vector2(float(idx % Inventory.COLS), float(idx / Inventory.COLS)) * (CELL + GAP)
	panel.size = Vector2(CELL, CELL)
	var icon := TextureRect.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	panel.add_child(icon)
	icon.position = Vector2.ONE
	icon.size = Vector2(32.0, 32.0)
	if side == 1 and idx < 4: # el cinturón
		var key: Label = _label(str(idx + 1), 8, Color(0.26, 0.96, 0.90, 0.85))
		key.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
		key.add_theme_constant_override("outline_size", 2)
		panel.add_child(key)
		key.position = Vector2(3.0, 0.0)
	var count: Label = _label("", 9, UiTheme.TEXT_PARCHMENT)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
	count.add_theme_constant_override("outline_size", 3)
	panel.add_child(count)
	count.position = Vector2(2.0, 20.0)
	count.size = Vector2(30.0, 13.0)
	panel.gui_input.connect(_cell_input.bind(side, idx, panel))
	panel.mouse_entered.connect(_show_tip.bind(side, idx))
	panel.mouse_exited.connect(_hide_tip)
	return {"panel": panel, "icon": icon, "count": count, "tag": InventoryPanel.make_level_tag(panel), "mark": ItemVerdict.make_mark(panel)}


# --- Abrir y cerrar -----------------------------------------------------------------

func open_panel() -> void:
	_cursor = Vector2i(-1, 0)
	visible = true
	refresh()
	EventBus.stash_toggled.emit(true)


func close_panel() -> void:
	if not visible:
		return
	_cancel()
	_hide_tip()
	visible = false
	chest = null
	EventBus.stash_toggled.emit(false)


func select_tab(which: int) -> void:
	var to: int = posmod(which, Stash.TABS)
	if to == tab:
		return
	_cancel_drag() # lo elegido con clic sigue elegido: así se lleva a otra pestaña
	tab = to
	_hide_tip()
	SoundManager.play_sfx("ui_click", 0.06, -10.0)
	refresh()


# --- Pintar -------------------------------------------------------------------------

func _at(side: int, idx: int) -> Vector2i:
	return Vector2i(Stash.BAG if side == 1 else tab, idx)


func _item(at: Vector2i) -> ItemInstance:
	return GameState.stash.item_at(GameState.inventory, at)


func refresh() -> void:
	if _press != Stash.NOWHERE and _item(_press) != _drag_item:
		_cancel_drag()
	if _picked != Stash.NOWHERE and _item(_picked) != _picked_item:
		_unpick()
	if not visible:
		return
	_title.text = "Alijo" if GameState.character_name == "" else "Alijo de %s" % GameState.character_name
	var cap: int = Inventory.CAPACITY
	_total.text = "En total %d/%d" % [GameState.stash.count(), cap * Stash.TABS]
	_bag_count.text = "Inventario · %d/%d" % [cap - GameState.inventory.count_free_slots(), cap]
	for i: int in range(Stash.TABS):
		_tab_btns[i].text = "%s · %d/%d" % [NAMES[i], cap - GameState.stash.tabs[i].count_free_slots(), cap]
		UiTheme.skin_tab(_tab_btns[i], i == tab, ACCENT, 5, 0)
	for side: int in range(2):
		for i: int in range(cap):
			_paint(side, i)
	_marks_left = cap * 2


func _paint(side: int, idx: int) -> void:
	var c: Dictionary = _cells[side][idx]
	var it: ItemInstance = _item(_at(side, idx))
	var icon: TextureRect = c["icon"]
	icon.texture = PixelArtFactory.get_instance_icon(it) if it != null else null
	InventoryPanel.mark_level(icon, c["tag"], it)
	(c["count"] as Label).text = str(it.quantity) if it != null and it.quantity > 1 else ""
	var border: Color = Color("#2c6f73") if side == 1 and idx < 4 else EMPTY_BORDER
	var bg := Color(0.042, 0.050, 0.078, 0.95)
	if it != null:
		border = Color("#8b90a3") if it.rarity == GameEnums.ItemRarity.COMMON else GameEnums.rarity_color(it.rarity)
		bg = Color(0.075, 0.088, 0.132, 0.96)
		if it.rarity != GameEnums.ItemRarity.COMMON:
			bg = bg.lerp(GameEnums.rarity_color(it.rarity), 0.10)
	var lit: bool = false
	if _cursor == Vector2i(idx % Inventory.COLS + side * Inventory.COLS, idx / Inventory.COLS):
		border = UiTheme.TESLA_CYAN
		lit = true
	if _picked == _at(side, idx):
		border = UiTheme.BRASS_BRIGHT
		lit = true
	(c["panel"] as Panel).add_theme_stylebox_override("panel", UiTheme.make_slot_style(border, bg, 2 if lit else 1))


func _process(_delta: float) -> void:
	if not visible:
		return
	if chest != null:
		var hero: Node2D = get_tree().get_first_node_in_group("player") as Node2D
		if not is_instance_valid(chest) or chest.is_queued_for_deletion() or hero != null and hero.global_position.distance_to(chest.global_position) > REACH:
			close_panel()
			return
	if _marks_left <= 0:
		return
	# Juzgar 80 piezas cuesta: se reparte en varios fotogramas
	ItemVerdict.sync()
	var until: int = Time.get_ticks_usec() + MARKS_BUDGET_USEC
	while _marks_left > 0 and Time.get_ticks_usec() < until:
		_marks_left -= 1
		var side: int = _marks_left / Inventory.CAPACITY
		var idx: int = _marks_left % Inventory.CAPACITY
		(_cells[side][idx]["mark"] as TextureRect).visible = ItemVerdict.of(_item(_at(side, idx)), true).kind == ItemVerdict.Kind.BETTER


# --- Ratón --------------------------------------------------------------------------

func is_dragging() -> bool:
	return _dragging


func _cell_input(event: InputEvent, side: int, idx: int, ctrl: Control) -> void:
	if not event is InputEventMouse:
		return
	var where: Vector2 = ctrl.get_global_transform_with_canvas() * (event as InputEventMouse).position
	if event is InputEventMouseMotion:
		if _press != Stash.NOWHERE and not ((event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT):
			_cancel_drag() # la suelta se perdió fuera de la ventana
		elif _press != Stash.NOWHERE and not _dragging and where.distance_to(_press_at) >= DRAG_START:
			_start_drag()
		if _dragging:
			_drag_to(where)
		elif tooltip_ref != null and tooltip_ref.visible:
			tooltip_ref.update_position(where)
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null:
		return
	ctrl.accept_event()
	var at: Vector2i = _at(side, idx)
	if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
		_cursor = Vector2i(-1, 0)
		_press = at
		_press_at = where
		_press_shift = mb.shift_pressed
		_drag_item = _item(at)
		_drag_qty = _drag_item.quantity / 2 if _drag_item != null and mb.shift_pressed and _drag_item.quantity > 1 else -1
	elif mb.button_index == MOUSE_BUTTON_LEFT and _dragging:
		_drop(where)
	elif mb.button_index == MOUSE_BUTTON_LEFT and _press != Stash.NOWHERE:
		var send: bool = _press_shift
		_cancel_drag()
		if send:
			_send(at)
		else:
			_pick_or_place(at)
		_show_tip(side, idx)
	elif mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
		if _press != Stash.NOWHERE or _picked != Stash.NOWHERE:
			_cancel()
			return
		_send(at)
		_show_tip(side, idx)
	elif mb.button_index == MOUSE_BUTTON_MIDDLE and mb.pressed and _press == Stash.NOWHERE:
		_split(at)


func _start_drag() -> void:
	if _drag_item == null:
		_press = Stash.NOWHERE
		return
	_unpick()
	_dragging = true
	_hide_tip()
	SoundManager.play_sfx("ui_click", 0.08, -14.0)
	_layer.icon = PixelArtFactory.get_instance_icon(_drag_item)
	_layer.qty = _drag_qty if _drag_qty > 0 else _drag_item.quantity
	_layer.source = _panel_of(_press).get_global_rect()
	_layer.dim_source = 0.72 if _drag_qty < 0 else 0.30
	_layer.visible = true


func _drag_to(where: Vector2) -> void:
	var to: Vector2i = _target(where)
	_layer.at = where
	_layer.hover = Rect2()
	if to.x == TAB:
		_layer.hover = _tab_btns[to.y].get_global_rect()
		_layer.hover_ok = to.y != _press.x and Stash.refuses(_drag_item) == ""
	elif to != Stash.NOWHERE and to != _press:
		_layer.hover = _panel_of(to).get_global_rect()
		_layer.hover_ok = GameState.stash.why_not(GameState.inventory, _press, to, _drag_qty) == ""
	_layer.queue_redraw()


func _drop(where: Vector2) -> void:
	var to: Vector2i = _target(where)
	var from: Vector2i = _press
	var qty: int = _drag_qty
	var still_there: bool = _item(from) == _drag_item
	_cancel_drag()
	if not still_there or to == Stash.NOWHERE or to == from:
		return
	if to.x == TAB:
		if to.y != from.x:
			_report(GameState.stash.send(GameState.inventory, from, to.y, qty))
	else:
		_report(GameState.stash.move(GameState.inventory, from, to, qty))


func _target(where: Vector2) -> Vector2i:
	for i: int in range(_tab_btns.size()):
		if _tab_btns[i].get_global_rect().has_point(where):
			return Vector2i(TAB, i)
	for side: int in range(2):
		for i: int in range(Inventory.CAPACITY):
			if (_cells[side][i]["panel"] as Panel).get_global_rect().grow(GAP * 0.5).has_point(where):
				return _at(side, i)
	return Stash.NOWHERE


func _panel_of(at: Vector2i) -> Panel:
	return _cells[1 if at.x == Stash.BAG else 0][at.y]["panel"] as Panel


func _cancel_drag() -> void:
	_press = Stash.NOWHERE
	_dragging = false
	_drag_item = null
	_drag_qty = -1
	if _layer != null:
		_layer.visible = false
		_layer.icon = null


func _unpick() -> void:
	var old: Vector2i = _picked
	_picked = Stash.NOWHERE
	_picked_item = null
	if visible and (old.x == Stash.BAG or old.x == tab):
		_paint(1 if old.x == Stash.BAG else 0, old.y)


## Suelta lo que hubiera a medias. El modelo no se ha tocado.
func _cancel() -> void:
	_cancel_drag()
	if _picked != Stash.NOWHERE:
		_unpick()


# --- Acciones -----------------------------------------------------------------------

# "" = se hizo. `inventory_changed` repinta y además programa el guardado de la partida.
func _report(why: String) -> void:
	if why != "":
		SoundManager.play_sfx("shop_deny", 0.0, -8.0)
		EventBus.toast_message.emit(why, UiTheme.BRASS_BRIGHT)
		return
	SoundManager.play_sfx("ui_click", 0.06, -10.0)
	EventBus.inventory_changed.emit()


func _send(from: Vector2i) -> void:
	if _item(from) != null:
		_report(GameState.stash.send(GameState.inventory, from, tab if from.x == Stash.BAG else Stash.BAG))


func _pick_or_place(at: Vector2i) -> void:
	if _picked != Stash.NOWHERE:
		var from: Vector2i = _picked
		_unpick()
		if from != at:
			_report(GameState.stash.move(GameState.inventory, from, at))
	elif _item(at) != null:
		_picked = at
		_picked_item = _item(at)
		_paint(1 if at.x == Stash.BAG else 0, at.y)


func _split(at: Vector2i) -> void:
	var it: ItemInstance = _item(at)
	var free: int = GameState.stash.box(GameState.inventory, at.x).find_free_slot()
	if it != null and it.quantity > 1 and free >= 0:
		_report(GameState.stash.move(GameState.inventory, at, Vector2i(at.x, free), it.quantity / 2))


func _on_sort(side: int) -> void:
	_cancel()
	_report(GameState.stash.sort(GameState.inventory, Stash.BAG if side == 1 else tab))


# --- Teclado y mando ----------------------------------------------------------------

func _input(event: InputEvent) -> void:
	if not visible or ChatBox.is_busy():
		return
	var used: bool = false
	if event.is_action_pressed("pause") and (_dragging or _picked != Stash.NOWHERE):
		_cancel() # Esc suelta primero lo que haya en la mano
		used = true
	elif event is InputEventKey and event.is_pressed():
		used = _on_key(event as InputEventKey)
	elif event is InputEventJoypadButton and event.is_pressed():
		used = _on_pad((event as InputEventJoypadButton).button_index)
	elif event is InputEventJoypadMotion:
		used = _on_stick(event as InputEventJoypadMotion)
	if used and is_inside_tree():
		get_viewport().set_input_as_handled()


func _on_key(key: InputEventKey) -> bool:
	if key.ctrl_pressed or key.alt_pressed or key.meta_pressed:
		return false
	if KEY_MOVES.has(key.keycode):
		_move_cursor(KEY_MOVES[key.keycode] as Vector2i)
		return true
	if not (key.keycode in [KEY_1, KEY_2, KEY_3, KEY_ENTER, KEY_KP_ENTER, KEY_SPACE, KEY_R, KEY_E]):
		return false
	if key.echo:
		return true
	match key.keycode:
		KEY_1, KEY_2, KEY_3:
			select_tab(key.keycode - KEY_1)
		KEY_ENTER, KEY_KP_ENTER:
			_use_cursor(false)
		KEY_SPACE:
			_use_cursor(true)
		KEY_R:
			_on_sort(_cursor_side())
		KEY_E:
			close_panel()
	return true


func _on_pad(button: JoyButton) -> bool:
	if PAD_MOVES.has(button):
		_move_cursor(PAD_MOVES[button] as Vector2i)
		return true
	match button:
		JOY_BUTTON_A:
			_use_cursor(false)
		JOY_BUTTON_X:
			_use_cursor(true)
		JOY_BUTTON_Y:
			_on_sort(_cursor_side())
		JOY_BUTTON_B:
			if _picked != Stash.NOWHERE:
				_unpick()
			else:
				close_panel()
		JOY_BUTTON_LEFT_SHOULDER:
			select_tab(tab - 1)
		JOY_BUTTON_RIGHT_SHOULDER:
			select_tab(tab + 1)
		_:
			return false
	return true


## Un paso por cada empujón de la palanca; hay que soltarla para dar otro.
func _on_stick(motion: InputEventJoypadMotion) -> bool:
	if not (motion.axis in [JOY_AXIS_LEFT_X, JOY_AXIS_LEFT_Y]):
		return false
	if absf(motion.axis_value) < 0.3:
		_stick_free[motion.axis] = true
	elif absf(motion.axis_value) > 0.65 and bool(_stick_free.get(motion.axis, true)):
		_stick_free[motion.axis] = false
		var step: int = 1 if motion.axis_value > 0.0 else -1
		_move_cursor(Vector2i(step, 0) if motion.axis == JOY_AXIS_LEFT_X else Vector2i(0, step))
	return true


func _cursor_side() -> int:
	return 1 if _cursor.x >= Inventory.COLS else 0


func _cursor_idx() -> int:
	return _cursor.y * Inventory.COLS + _cursor.x % Inventory.COLS


func _move_cursor(by: Vector2i) -> void:
	if _dragging:
		return
	var old: Vector2i = _cursor
	_cursor = Vector2i.ZERO if old.x < 0 else Vector2i(clampi(old.x + by.x, 0, Inventory.COLS * 2 - 1), clampi(old.y + by.y, 0, Inventory.ROWS - 1))
	if old.x >= 0:
		_paint(1 if old.x >= Inventory.COLS else 0, old.y * Inventory.COLS + old.x % Inventory.COLS)
	_paint(_cursor_side(), _cursor_idx())
	_tip_at_cursor()


func _use_cursor(send: bool) -> void:
	if _dragging:
		return
	if _cursor.x < 0:
		_move_cursor(Vector2i.ZERO)
		return
	var at: Vector2i = _at(_cursor_side(), _cursor_idx())
	if send:
		_cancel()
		_send(at)
	else:
		_pick_or_place(at)
	_tip_at_cursor()


func _tip_at_cursor() -> void:
	_show_tip(_cursor_side(), _cursor_idx(), (_cells[_cursor_side()][_cursor_idx()]["panel"] as Panel).get_global_rect().end)


# --- Ficha --------------------------------------------------------------------------

func _show_tip(side: int, idx: int, where: Vector2 = Vector2.INF) -> void:
	if tooltip_ref == null or _dragging or not visible:
		return
	var it: ItemInstance = _item(_at(side, idx))
	if it != null:
		tooltip_ref.show_item(it, where if where.is_finite() else get_global_mouse_position())
	else:
		tooltip_ref.hide_tooltip()


func _hide_tip() -> void:
	if tooltip_ref != null:
		tooltip_ref.hide_tooltip()
