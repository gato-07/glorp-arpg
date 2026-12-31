class_name TradePanel
extends PanelContainer
## Ventana de trato: lo que ofrece cada uno a la izquierda y tu inventario a la derecha. No decide
## nada: pinta y mueve `Net.trade.party`. Cerrarla cancela el trato.

const CELL: float = 34.0
const GAP: float = 2.0
const OFFER_COLS: int = 5
const DRAG_START: float = 3.0
const CHANGED := Color("#FF9A3D")
const OK_COLOR := Color("#7CE88C")
const BAD := Color("#FF6B73")

enum Zone { BAG, MINE, THEIRS }

## Lo pone el HUD
var tooltip_ref: ItemTooltip = null
## Las pruebas ponen otro.
var party: TradeParty = null

var _title: Label
var _purse_label: Label
var _sides: Array[Dictionary] = [] # 0 = lo mío, 1 = lo suyo
var _bag: Array[Dictionary] = []
var _bag_pane: Control
var _shard_edit: LineEdit
var _warn: Label
var _accept: Button
var _cancel: Button
var _layer: InventoryPanel._DragLayer

var _press: Vector2i = Vector2i(-1, 0)
var _press_at := Vector2.ZERO
var _press_shift: bool = false
var _dragging: bool = false
## Oferta del otro la última vez que se pintó, para resaltar lo que cambia.
var _known: Array = []
var _known_shards: int = 0
var _fresh: Dictionary = {}
var _fresh_shards: bool = false
var _lost_something: bool = false
var _their_items: Array[ItemInstance] = []
var _time: float = 0.0


func _init() -> void:
	visible = false


func _ready() -> void:
	if party == null:
		party = Net.trade.party
	FolkPanelKit.frame(self, UiTheme.BRASS_BORDER, 11, 7)
	UiTheme.attach_corner_rivets(self)
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 3)
	add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	root.add_child(header)
	_title = UiTheme.make_title("Trato")
	header.add_child(_title)
	header.add_child(_gem())
	_purse_label = _label("0", 10, Color("#D8FFFA"))
	header.add_child(_purse_label)
	var close_btn: Button = UiTheme.make_close_button()
	close_btn.pressed.connect(close_panel)
	header.add_child(close_btn)
	root.add_child(FolkPanelKit.rule())

	var body := HBoxContainer.new()
	body.add_theme_constant_override("separation", 7)
	root.add_child(body)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 4)
	body.add_child(left)
	var theirs: Dictionary = _build_side(left, Zone.THEIRS)
	_sides = [_build_side(left, Zone.MINE), theirs]

	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 4)
	body.add_child(right)
	_bag_pane = _pane(right, _grid_size(Inventory.COLS, Inventory.ROWS))
	for i: int in range(Inventory.CAPACITY):
		_bag.append(_build_cell(_bag_pane, Zone.BAG, i, Inventory.COLS))
	_warn = _label("", 8, BAD)
	_warn.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_warn.custom_minimum_size = Vector2(0.0, 22.0)
	_warn.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_warn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	right.add_child(_warn)
	var buttons := HBoxContainer.new()
	buttons.add_theme_constant_override("separation", 6)
	right.add_child(buttons)
	_accept = Button.new()
	_accept.custom_minimum_size = Vector2(0.0, 20.0)
	_accept.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_accept.add_theme_font_size_override("font_size", 10)
	UiTheme.style_button(_accept, UiTheme.BRASS_BRIGHT, true, 6, 1)
	_accept.pressed.connect(_on_accept)
	buttons.add_child(_accept)
	_cancel = Button.new()
	_cancel.text = "Cancelar"
	_cancel.custom_minimum_size = Vector2(80.0, 20.0)
	_cancel.add_theme_font_size_override("font_size", 10)
	UiTheme.style_button(_cancel, Color("#B04654"), false, 6, 1)
	_cancel.pressed.connect(close_panel)
	buttons.add_child(_cancel)

	_layer = InventoryPanel._DragLayer.new()
	add_child(_layer)
	party.changed.connect(refresh)
	party.closed.connect(_on_party_closed)
	visibility_changed.connect(_cancel_drag)


func _exit_tree() -> void:
	if party != null and party.changed.is_connected(refresh):
		party.changed.disconnect(refresh)
		party.closed.disconnect(_on_party_closed)


# --- Montaje ------------------------------------------------------------------------

func _label(text: String, font_size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl


func _gem() -> TextureRect:
	var gem := TextureRect.new()
	gem.texture = UiArt.glyph("gem", Color("#2fd4c8"), Color("#e2fffb"))
	gem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	gem.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return gem


static func _grid_size(cols: int, rows: int) -> Vector2:
	return Vector2(float(cols), float(rows)) * (CELL + GAP) - Vector2(GAP, GAP)


func _pane(parent: Control, inner: Vector2) -> Control:
	var pane := PanelContainer.new()
	pane.add_theme_stylebox_override("panel", UiTheme.make_sub_panel(Color(0.55, 0.44, 0.24, 0.78), Color(0.060, 0.072, 0.108, 0.94), 4, 4))
	parent.add_child(pane)
	var canvas := Control.new()
	canvas.custom_minimum_size = inner
	pane.add_child(canvas)
	return canvas


func _build_side(parent: Control, zone: int) -> Dictionary:
	var pane := PanelContainer.new()
	parent.add_child(pane)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 3)
	pane.add_child(box)
	var top := HBoxContainer.new()
	box.add_child(top)
	var who: Label = _label("", 9, UiTheme.BRASS_BRIGHT)
	who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	who.clip_text = true
	top.add_child(who)
	var status: Label = _label("", 8, UiTheme.TEXT_MUTED)
	top.add_child(status)
	var grid := Control.new()
	grid.custom_minimum_size = _grid_size(OFFER_COLS, TradeArbiter.MAX_ITEMS / OFFER_COLS)
	box.add_child(grid)
	var cells: Array[Dictionary] = []
	for i: int in range(TradeArbiter.MAX_ITEMS):
		cells.append(_build_cell(grid, zone, i, OFFER_COLS))
	var money := HBoxContainer.new()
	money.custom_minimum_size = Vector2(0.0, 16.0)
	money.add_theme_constant_override("separation", 3)
	box.add_child(money)
	money.add_child(_gem())
	var amount: Label = null
	if zone == Zone.MINE:
		_shard_edit = LineEdit.new()
		_shard_edit.max_length = 9
		_shard_edit.text = "0"
		_shard_edit.custom_minimum_size = Vector2(58.0, 15.0)
		_shard_edit.add_theme_font_size_override("font_size", 9)
		_shard_edit.add_theme_stylebox_override("normal", UiTheme.make_field(false, 5, 0))
		_shard_edit.add_theme_stylebox_override("focus", UiTheme.make_field(true, 5, 0))
		_shard_edit.tooltip_text = "Esquirlas que ofreces"
		_shard_edit.text_submitted.connect(func(_t: String) -> void: _shard_edit.release_focus())
		_shard_edit.text_changed.connect(_on_shards_typed)
		_shard_edit.focus_exited.connect(func() -> void: refresh())
		money.add_child(_shard_edit)
		for step: int in [0, 10, 100]:
			var b := Button.new()
			b.text = "Nada" if step == 0 else "+%d" % step
			b.custom_minimum_size = Vector2(30.0, 15.0)
			b.add_theme_font_size_override("font_size", 8)
			UiTheme.skin_button(b, UiTheme.ButtonLevel.QUIET, UiTheme.BRASS_BORDER, 3, 0)
			b.pressed.connect(_on_shard_step.bind(step))
			money.add_child(b)
	else:
		amount = _label("0", 10, Color("#D8FFFA"))
		money.add_child(amount)
	return {"pane": pane, "who": who, "status": status, "grid": grid, "cells": cells, "amount": amount}


func _build_cell(parent: Control, zone: int, idx: int, cols: int) -> Dictionary:
	var panel := Panel.new()
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	parent.add_child(panel)
	panel.position = Vector2(float(idx % cols), float(idx / cols)) * (CELL + GAP)
	panel.size = Vector2(CELL, CELL)
	var icon := TextureRect.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	panel.add_child(icon)
	icon.position = Vector2.ONE
	icon.size = Vector2(32.0, 32.0)
	var count: Label = _label("", 9, UiTheme.TEXT_PARCHMENT)
	count.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
	count.add_theme_constant_override("outline_size", 3)
	panel.add_child(count)
	count.position = Vector2(2.0, 20.0)
	count.size = Vector2(30.0, 13.0)
	panel.gui_input.connect(_cell_input.bind(Vector2i(zone, idx), panel))
	panel.mouse_entered.connect(_show_tip.bind(Vector2i(zone, idx)))
	panel.mouse_exited.connect(_hide_tip)
	return {"panel": panel, "icon": icon, "count": count, "tag": InventoryPanel.make_level_tag(panel), "mark": ItemVerdict.make_mark(panel)}


# --- Abrir y cerrar -----------------------------------------------------------------

func open_panel() -> void:
	if not party.is_busy():
		return
	_known = []
	_known_shards = 0
	_fresh = {}
	_fresh_shards = false
	_lost_something = false
	_their_items = []
	_shard_edit.text = "0"
	visible = true
	refresh()


func close_panel() -> void:
	if not visible:
		return
	visible = false
	_hide_tip()
	_shard_edit.release_focus()
	party.cancel()


func _on_party_closed(_done: bool, _code: String) -> void:
	if visible:
		visible = false
		_hide_tip()
		_shard_edit.release_focus()


# --- Pintar -------------------------------------------------------------------------

func refresh() -> void:
	if not visible or not party.is_busy():
		return
	if _dragging and _item_at(_press) == null:
		_cancel_drag()
	_notice_changes()
	_title.text = "Trato con %s" % party.partner_name
	_purse_label.text = str(GameState.shards - (party.my_shards if party.state == TradeParty.State.OPEN else 0))
	_paint_side(0, "Tu oferta", party.my_ok)
	_paint_side(1, "Oferta de %s" % party.partner_name, party.their_ok)
	for i: int in range(TradeArbiter.MAX_ITEMS):
		var mine: Dictionary = party.stakes[i] if i < party.stakes.size() else {}
		_paint_cell(_sides[0]["cells"][i], mine.get("item") as ItemInstance, int(mine.get("qty", 0)))
		var got: ItemInstance = _their_items[i] if i < _their_items.size() else null
		_paint_cell(_sides[1]["cells"][i], got, got.quantity if got != null else 0, true)
	for i: int in range(Inventory.CAPACITY):
		var it: ItemInstance = GameState.inventory.get_item(i)
		var left: int = it.quantity - party.offered(it) if it != null else 0
		_paint_cell(_bag[i], it, left, true)
		if it != null and (left <= 0 or TradeItem.why_not(it) != ""):
			(_bag[i]["icon"] as TextureRect).modulate = Color(0.45, 0.45, 0.52, 0.42)
	(_sides[1]["amount"] as Label).text = str(party.their_shards)
	if not _shard_edit.has_focus():
		_shard_edit.text = str(party.my_shards)
	_shard_edit.editable = party.state == TradeParty.State.OPEN
	_paint_footer()
	_pulse()


# Compara la oferta del otro con la última pintada: lo nuevo parpadea hasta que se puede aceptar.
func _notice_changes() -> void:
	if party.their_items == _known and party.their_shards == _known_shards:
		return
	var before: Array = _known.duplicate()
	_fresh = {}
	for i: int in range(party.their_items.size()):
		var at: int = before.find(party.their_items[i])
		if at >= 0:
			before.remove_at(at)
		else:
			_fresh[i] = true
	_lost_something = not before.is_empty() or party.their_shards < _known_shards
	_fresh_shards = party.their_shards != _known_shards
	_known = party.their_items.duplicate(true)
	_known_shards = party.their_shards
	_their_items.assign(_known.map(func(d: Dictionary) -> ItemInstance: return TradeItem.build(d)))
	SoundManager.play_sfx("ui_click", 0.05, -8.0)


func _paint_side(side: int, title: String, ok: bool) -> void:
	var s: Dictionary = _sides[side]
	(s["who"] as Label).text = title
	var status: Label = s["status"]
	status.text = "Ha aceptado" if ok and side == 1 else ("Has aceptado" if ok else "Decidiendo…")
	status.add_theme_color_override("font_color", OK_COLOR if ok else UiTheme.TEXT_MUTED)
	(s["pane"] as PanelContainer).add_theme_stylebox_override("panel", UiTheme.make_sub_panel(
		OK_COLOR if ok else Color(0.55, 0.44, 0.24, 0.78), Color(0.050, 0.100, 0.084, 0.94) if ok else Color(0.060, 0.072, 0.108, 0.94), 5, 4))


func _paint_cell(c: Dictionary, item: ItemInstance, qty: int, check_level: bool = false) -> void:
	var icon: TextureRect = c["icon"]
	icon.texture = PixelArtFactory.get_instance_icon(item) if item != null else null
	InventoryPanel.mark_level(icon, c["tag"], item if check_level else null)
	(c["mark"] as TextureRect).visible = check_level and ItemVerdict.of(item).kind == ItemVerdict.Kind.BETTER
	(c["count"] as Label).text = str(qty) if item != null and item.is_stackable() and qty > 1 else ""
	var border := Color(0.28, 0.29, 0.36, 0.78)
	var bg := Color(0.042, 0.050, 0.078, 0.95)
	if item != null:
		border = Color("#8b90a3") if item.rarity == GameEnums.ItemRarity.COMMON else GameEnums.rarity_color(item.rarity)
		bg = Color(0.075, 0.088, 0.132, 0.96)
	(c["panel"] as Panel).add_theme_stylebox_override("panel", UiTheme.make_slot_style(border, bg))


func _paint_footer() -> void:
	var lines: PackedStringArray = []
	if party.state == TradeParty.State.OPEN and not party.room:
		lines.append("No te cabe todo: haz sitio o pide menos")
	for it: ItemInstance in _their_items:
		if it.level_block(GameState.level) != "":
			lines.append("%s pide nivel %d: puedes guardarla, no empuñarla" % [it.display_name, it.required_level()])
			break
	if lines.is_empty() and party.hold > 0.0 and (_lost_something or not _fresh.is_empty() or _fresh_shards):
		lines.append("%s ha cambiado su oferta: revísala" % party.partner_name)
	var plain: bool = lines.is_empty()
	_warn.text = "Clic: ofrecer o retirar · Mayús: media pila · Derecho: una unidad" if plain else "\n".join(lines.slice(0, 2))
	_warn.add_theme_color_override("font_color", UiTheme.TEXT_MUTED if plain else BAD)
	_paint_accept()
	_cancel.disabled = party.state != TradeParty.State.OPEN


func _paint_accept() -> void:
	var text: String = "Aceptar"
	if party.state == TradeParty.State.SEALED or party.my_ok and party.their_ok:
		text = "Cerrando el trato…"
	elif party.my_ok:
		text = "Aceptado · pulsa para retirar"
	elif party.is_empty():
		text = "Nadie ofrece nada"
	elif party.hold > 0.0:
		text = "Revisa el trato… %.1f" % party.hold
	_accept.text = text
	_accept.disabled = party.state != TradeParty.State.OPEN or not (party.my_ok or party.can_accept())


func _process(delta: float) -> void:
	if not visible:
		return
	_time += delta
	_paint_accept()
	if not _fresh.is_empty() or _fresh_shards or _lost_something:
		if party.hold <= 0.0:
			_fresh = {}
			_fresh_shards = false
			_lost_something = false
			refresh()
		_pulse()


func _pulse() -> void:
	var k: float = 0.55 + 0.45 * sin(_time * 9.0)
	for i: int in range(TradeArbiter.MAX_ITEMS):
		(_sides[1]["cells"][i]["panel"] as Panel).self_modulate = Color.WHITE.lerp(CHANGED * 1.6, k) if _fresh.has(i) else Color.WHITE
	(_sides[1]["amount"] as Label).add_theme_color_override("font_color", Color("#D8FFFA").lerp(CHANGED, k) if _fresh_shards else Color("#D8FFFA"))
	(_sides[1]["who"] as Label).add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT.lerp(CHANGED, k) if _lost_something else UiTheme.BRASS_BRIGHT)


# --- Ratón --------------------------------------------------------------------------

func _item_at(at: Vector2i) -> ItemInstance:
	match at.x:
		Zone.BAG:
			return GameState.inventory.get_item(at.y)
		Zone.MINE:
			return party.stakes[at.y]["item"] as ItemInstance if at.y < party.stakes.size() else null
		Zone.THEIRS:
			return _their_items[at.y] if at.y < _their_items.size() else null
	return null


func _cell_input(event: InputEvent, at: Vector2i, ctrl: Control) -> void:
	if not event is InputEventMouse:
		return
	var where: Vector2 = ctrl.get_global_transform_with_canvas() * (event as InputEventMouse).position
	if event is InputEventMouseMotion:
		if _press.x >= 0 and not ((event as InputEventMouseMotion).button_mask & MOUSE_BUTTON_MASK_LEFT):
			_cancel_drag()
		elif _press.x >= 0 and not _dragging and where.distance_to(_press_at) >= DRAG_START:
			_start_drag()
		if _dragging:
			_drag_to(where)
		elif tooltip_ref != null:
			tooltip_ref.update_position(where)
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null:
		return
	ctrl.accept_event()
	if mb.button_index == MOUSE_BUTTON_RIGHT and mb.pressed:
		if _press.x >= 0:
			_cancel_drag()
		elif at.x != Zone.THEIRS and _item_at(at) != null:
			_move(at, 1)
	elif mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
		_shard_edit.release_focus()
		if at.x != Zone.THEIRS and _item_at(at) != null:
			_press = at
			_press_at = where
			_press_shift = mb.shift_pressed
	elif mb.button_index == MOUSE_BUTTON_LEFT and _press.x >= 0:
		var from: Vector2i = _press
		var drag: bool = _dragging
		var qty: int = _amount(from)
		_cancel_drag()
		if not drag or _target(from).get_global_rect().has_point(where):
			_move(from, qty)


# Con Mayús, la mitad de lo que haya; si no, todo.
func _amount(at: Vector2i) -> int:
	if not _press_shift:
		return -1
	var it: ItemInstance = _item_at(at)
	var have: int = int(party.stakes[at.y]["qty"]) if at.x == Zone.MINE else it.quantity - party.offered(it)
	return maxi(1, have / 2)


func _target(from: Vector2i) -> Control:
	return _bag_pane.get_parent() as Control if from.x == Zone.MINE else _sides[0]["pane"] as Control


func _move(from: Vector2i, qty: int) -> void:
	if from.x == Zone.MINE:
		party.withdraw(from.y, qty)
		SoundManager.play_sfx("ui_click", 0.06, -10.0)
	else:
		var why: String = party.offer(GameState.inventory.get_item(from.y), qty)
		if why != "":
			SoundManager.play_sfx("shop_deny", 0.0, -6.0)
			EventBus.toast_message.emit(why, UiTheme.BRASS_BRIGHT)
		else:
			SoundManager.play_sfx("ui_click", 0.06, -8.0)
	_show_tip(from)


func _start_drag() -> void:
	var it: ItemInstance = _item_at(_press)
	if it == null or party.state != TradeParty.State.OPEN:
		_cancel_drag()
		return
	_dragging = true
	_hide_tip()
	_layer.icon = PixelArtFactory.get_instance_icon(it)
	var qty: int = _amount(_press)
	_layer.qty = qty if qty > 0 else (int(party.stakes[_press.y]["qty"]) if _press.x == Zone.MINE else it.quantity - party.offered(it))
	_layer.source = Rect2()
	_layer.visible = true


func _drag_to(where: Vector2) -> void:
	var zone: Rect2 = _target(_press).get_global_rect()
	_layer.at = where
	_layer.hover = zone if zone.has_point(where) else Rect2()
	_layer.hover_ok = true
	_layer.queue_redraw()


func _cancel_drag() -> void:
	_press = Vector2i(-1, 0)
	_dragging = false
	if _layer != null:
		_layer.visible = false
		_layer.icon = null


# Esc cancela primero el arrastre.
func _input(event: InputEvent) -> void:
	if _dragging and event.is_action_pressed("pause"):
		_cancel_drag()
		get_viewport().set_input_as_handled()


func _show_tip(at: Vector2i) -> void:
	if tooltip_ref == null or _dragging or not visible:
		return
	var it: ItemInstance = _item_at(at)
	if it != null:
		tooltip_ref.show_item(it, get_global_mouse_position())
	else:
		tooltip_ref.hide_tooltip()


func _hide_tip() -> void:
	if tooltip_ref != null:
		tooltip_ref.hide_tooltip()


# --- Botones ------------------------------------------------------------------------

func _on_accept() -> void:
	SoundManager.play_sfx("ui_click")
	party.set_accepted(not party.my_ok)


func _on_shard_step(step: int) -> void:
	SoundManager.play_sfx("ui_click")
	_shard_edit.release_focus()
	party.set_shards(party.my_shards + step if step > 0 else 0)


func _on_shards_typed(text: String) -> void:
	var digits: String = ""
	for c: String in text:
		if c >= "0" and c <= "9":
			digits += c
	var amount: int = mini(int(digits), GameState.shards)
	var shown: String = str(amount) if digits != "" else ""
	if shown != text:
		_shard_edit.text = shown
		_shard_edit.caret_column = shown.length()
	party.set_shards(amount)


## Aviso de que alguien propone un trato: no tapa la pelea ni la detiene, y caduca solo.
class Notice:
	extends PanelContainer

	const SIZE := Vector2(252.0, 34.0)
	var _who: Label
	var _shown_for: int = -1
	var _bar: float = -1.0

	func _init() -> void:
		visible = false
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		z_index = 94
		custom_minimum_size = SIZE
		position = Vector2(roundf((640.0 - SIZE.x) * 0.5), 262.0)
		add_theme_stylebox_override("panel", UiTheme.make_sub_panel(UiTheme.BRASS_BRIGHT, Color(0.044, 0.052, 0.084, 0.94), 6, 4))
		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 5)
		add_child(row)
		_who = Label.new()
		_who.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_who.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_who.clip_text = true
		_who.add_theme_font_size_override("font_size", 8)
		_who.add_theme_color_override("font_color", UiTheme.TEXT_PARCHMENT)
		row.add_child(_who)
		for yes: bool in [true, false]:
			var b := Button.new()
			b.text = "Aceptar" if yes else "No"
			b.custom_minimum_size = Vector2(44.0 if yes else 26.0, 17.0)
			b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			b.add_theme_font_size_override("font_size", 8)
			UiTheme.skin_button(b, UiTheme.ButtonLevel.NORMAL if yes else UiTheme.ButtonLevel.QUIET, UiTheme.BRASS_BRIGHT if yes else Color("#D2505F"), 4, 0)
			b.pressed.connect(func() -> void:
				SoundManager.play_sfx("ui_click")
				Net.trade.answer(yes))
			row.add_child(b)

	func _process(_delta: float) -> void:
		var peer: int = Net.trade.asker
		visible = peer != 0
		if peer != _shown_for:
			_shown_for = peer
			_who.text = "%s quiere comerciar" % Net.member_name(peer) if peer != 0 else ""
		var bar: float = _bar_width()
		if visible and bar != _bar:
			_bar = bar
			queue_redraw()

	func _bar_width() -> float:
		return roundf((size.x - 2.0) * clampf(Net.trade.ask_left / TradeArbiter.ASK_LIFE, 0.0, 1.0))

	# Lo que le queda, en una raya al pie.
	func _draw() -> void:
		draw_rect(Rect2(1.0, size.y - 3.0, _bar_width(), 2.0), UiTheme.BRASS_BRIGHT)
