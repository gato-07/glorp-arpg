class_name ItemTooltip
extends PanelContainer

const MAX_TOOLTIP_WIDTH: float = 176.0

var _title_label: Label
var _separator: ColorRect
var _lines_box: VBoxContainer
var _current_item: ItemInstance = null
var _last_screen_pos: Vector2 = Vector2.ZERO


func _ready() -> void:
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	z_index = 100
	top_level = true

	_apply_border_color(GameEnums.rarity_color(GameEnums.ItemRarity.COMMON))

	var root_box := VBoxContainer.new()
	root_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root_box.add_theme_constant_override("separation", 2)
	add_child(root_box)

	_title_label = Label.new()
	_title_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_title_label.add_theme_font_size_override("font_size", 11)
	_title_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.92))
	_title_label.add_theme_constant_override("shadow_offset_x", 1)
	_title_label.add_theme_constant_override("shadow_offset_y", 1)
	_title_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_title_label.custom_minimum_size = Vector2(118.0, 0.0)
	root_box.add_child(_title_label)

	_separator = UiTheme.make_divider(Color(0.72, 0.57, 0.27, 0.65))
	root_box.add_child(_separator)

	_lines_box = VBoxContainer.new()
	_lines_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lines_box.add_theme_constant_override("separation", 1)
	root_box.add_child(_lines_box)
	UiTheme.attach_corner_rivets(self)


func show_item(item: ItemInstance, screen_pos: Vector2) -> void:
	if item == null:
		hide_tooltip()
		return

	_current_item = item
	_last_screen_pos = screen_pos

	var rarity_col: Color = GameEnums.rarity_color(item.rarity)
	_apply_border_color(rarity_col)

	var item_name: String = item.display_name
	if item_name == "" and item.base_data != null:
		item_name = item.base_data.display_name
	if item_name == "":
		item_name = "Objeto"

	_title_label.text = item_name
	_title_label.add_theme_color_override("font_color", rarity_col)
	_separator.color = Color(rarity_col.r, rarity_col.g, rarity_col.b, 0.60)

	for child in _lines_box.get_children():
		child.queue_free()

	var desc_text: String = ""
	if item.base_data != null:
		desc_text = item.base_data.description

	var lines: Array[String] = item.get_tooltip_lines()
	for i: int in range(lines.size()):
		var line_text: String = lines[i]
		var lbl := Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.text = line_text
		lbl.add_theme_font_size_override("font_size", 9)
		lbl.add_theme_color_override("font_color", _pick_line_color(line_text, desc_text, i == lines.size() - 1))
		lbl.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.8))
		lbl.add_theme_constant_override("shadow_offset_x", 1)
		lbl.add_theme_constant_override("shadow_offset_y", 1)
		if line_text.length() > 26:
			lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			lbl.custom_minimum_size = Vector2(MAX_TOOLTIP_WIDTH - 14.0, 0.0)
		_lines_box.add_child(lbl)

	visible = true
	reset_size()
	_clamp_to_viewport(screen_pos)
	call_deferred("_clamp_deferred")


func update_position(screen_pos: Vector2) -> void:
	if not visible:
		return
	_last_screen_pos = screen_pos
	_clamp_to_viewport(screen_pos)


func hide_tooltip() -> void:
	visible = false
	_current_item = null


func _clamp_deferred() -> void:
	if visible and _current_item != null:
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
	if panel_sz.x > MAX_TOOLTIP_WIDTH + 10.0:
		panel_sz.x = MAX_TOOLTIP_WIDTH + 10.0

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


func _pick_line_color(line_text: String, desc_text: String, is_last: bool) -> Color:
	if is_last and desc_text != "" and line_text == desc_text:
		return UiTheme.TEXT_MUTED
	if line_text.begins_with("★"):
		return UiTheme.BRASS_BRIGHT
	if line_text.find("Magia Blanca") != -1:
		return UiTheme.AETHER_GOLD
	if line_text.find("Magia Oscura") != -1:
		return UiTheme.VOID_VIOLET
	if line_text.find("Tech Bizarra") != -1:
		return UiTheme.TESLA_CYAN
	if line_text.begins_with("+"):
		return Color("#8CE8C4")
	if line_text.begins_with("Restaura"):
		return Color("#7CE88C")
	if line_text.begins_with("Daño base") or line_text.begins_with("Armadura base"):
		return UiTheme.TEXT_PARCHMENT
	if line_text.begins_with("Cantidad"):
		return UiTheme.BRASS_BRIGHT
	return Color("#C6CEDC")


func _apply_border_color(border_col: Color) -> void:
	var sb := UiTheme.make_ornate_panel(border_col, UiTheme.PANEL_BG, 8, 6)
	add_theme_stylebox_override("panel", sb)
