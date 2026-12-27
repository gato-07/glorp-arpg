class_name ItemTooltip
extends PanelContainer

const TOO_HIGH := ItemCard.TOO_HIGH
const COMPARE_WIDTH: float = 104.0

var _card: ItemCard
var _compare_line: ColorRect
var _compare_box: VBoxContainer
var _current_item: ItemInstance = null
var _last_screen_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 100
	top_level = true
	# El texto con saltos de línea tarda un cuadro en fijar su altura.
	resized.connect(func() -> void: _clamp_to_viewport(_last_screen_pos))

	_apply_border_color(GameEnums.rarity_color(GameEnums.ItemRarity.COMMON))

	var columns := HBoxContainer.new()
	columns.mouse_filter = Control.MOUSE_FILTER_IGNORE
	columns.add_theme_constant_override("separation", 6)
	add_child(columns)
	_card = ItemCard.new()
	_card.stacked = false
	_card.rebuilt.connect(_on_card_rebuilt)
	columns.add_child(_card)
	_compare_line = UiTheme.make_divider(Color(0.72, 0.57, 0.27, 0.45), true)
	columns.add_child(_compare_line)
	_compare_box = VBoxContainer.new()
	_compare_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_compare_box.add_theme_constant_override("separation", 1)
	columns.add_child(_compare_box)

	UiTheme.attach_corner_rivets(self)


func show_item(item: ItemInstance, screen_pos: Vector2) -> void:
	if item == null:
		hide_tooltip()
		return

	_current_item = item
	_last_screen_pos = screen_pos

	_apply_border_color(GameEnums.rarity_color(item.rarity))
	_card.show_item(item)
	visible = true
	reset_size()
	_clamp_to_viewport(screen_pos)
	call_deferred("_clamp_deferred")


## Aviso corto con el mismo marco (por ejemplo, el nombre de una ranura vacía).
func show_text(title: String, body: String, screen_pos: Vector2) -> void:
	_current_item = null
	_last_screen_pos = screen_pos
	_apply_border_color(UiTheme.BRASS_BORDER)
	_card.show_item(null)
	_add_line(_card, title, UiTheme.BRASS_BRIGHT, 11)
	_clear(_compare_box)
	_compare_box.visible = false
	_compare_line.visible = false
	_add_line(_card, body, UiTheme.TEXT_MUTED, 9)
	visible = true
	reset_size()
	_clamp_to_viewport(screen_pos)
	_clamp_deferred.call_deferred()


func _clear(box: VBoxContainer) -> void:
	for child: Node in box.get_children():
		box.remove_child(child)
		child.queue_free()


func _add_line(box: VBoxContainer, text: String, color: Color, font_size: int) -> void:
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = text
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	box.add_child(lbl)


# Al pulsar o soltar Alt la ficha cambia de tamaño: se rehace la columna de al lado y se recoloca.
func _on_card_rebuilt() -> void:
	_clear(_compare_box)
	var v: ItemVerdict = ItemVerdict.of(_card.item)
	_compare_box.visible = _card.detailed and not v.rivals.is_empty()
	_compare_line.visible = _compare_box.visible
	if _compare_box.visible:
		ItemCard.fill_comparison(_compare_box, _card.item, v, COMPARE_WIDTH)
	if visible:
		_clamp_deferred.call_deferred()


func update_position(screen_pos: Vector2) -> void:
	if not visible:
		return
	_last_screen_pos = screen_pos
	_clamp_to_viewport(screen_pos)


func hide_tooltip() -> void:
	visible = false
	_current_item = null


func _clamp_deferred() -> void:
	if visible:
		reset_size()
		_clamp_to_viewport(_last_screen_pos)


func _clamp_to_viewport(screen_pos: Vector2) -> void:
	var vp_size := Vector2(640.0, 360.0)
	var vp: Viewport = get_viewport()
	if vp != null:
		var rect_size: Vector2 = vp.get_visible_rect().size
		if rect_size.x > 0.0 and rect_size.y > 0.0:
			vp_size = rect_size

	var min_sz: Vector2 = get_combined_minimum_size()
	var panel_sz := Vector2(maxf(size.x, min_sz.x), maxf(size.y, min_sz.y))

	var margin: float = 4.0
	var target_x: float = screen_pos.x + 10.0
	var target_y: float = screen_pos.y + 8.0

	if target_x + panel_sz.x > vp_size.x - margin:
		target_x = screen_pos.x - panel_sz.x - 8.0
	if target_y + panel_sz.y > vp_size.y - margin:
		target_y = screen_pos.y - panel_sz.y - 6.0

	target_x = clampf(target_x, margin, maxf(margin, vp_size.x - panel_sz.x - margin))
	target_y = clampf(target_y, margin, maxf(margin, vp_size.y - panel_sz.y - margin))

	global_position = Vector2(roundf(target_x), roundf(target_y))


func _apply_border_color(border_col: Color) -> void:
	var sb := UiTheme.make_ornate_panel(border_col, UiTheme.PANEL_BG, 8, 6)
	add_theme_stylebox_override("panel", sb)
