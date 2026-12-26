class_name InventoryPanel
extends PanelContainer

signal closed()

const INV_COLS: int = 8
const INV_ROWS: int = 5
const INV_COUNT: int = 40
const INV_CELL_SIZE: float = 28.0
const EQUIP_CELL_SIZE: float = 32.0

const PAPERDOLL_LAYOUT: Array[Dictionary] = [
	{"slot": GameEnums.EquipSlot.HEAD, "label": "Casco", "pos": Vector2(79.0, 0.0)},
	{"slot": GameEnums.EquipSlot.AMULET, "label": "Amul.", "pos": Vector2(146.0, 0.0)},
	{"slot": GameEnums.EquipSlot.MAIN_HAND, "label": "Princ.", "pos": Vector2(12.0, 38.0)},
	{"slot": GameEnums.EquipSlot.CHEST, "label": "Pech.", "pos": Vector2(79.0, 38.0)},
	{"slot": GameEnums.EquipSlot.OFF_HAND, "label": "Sec.", "pos": Vector2(146.0, 38.0)},
	{"slot": GameEnums.EquipSlot.HANDS, "label": "Guant.", "pos": Vector2(12.0, 76.0)},
	{"slot": GameEnums.EquipSlot.RELIC, "label": "Reliq.", "pos": Vector2(12.0, 0.0)},
	{"slot": GameEnums.EquipSlot.FEET, "label": "Botas", "pos": Vector2(79.0, 76.0)},
	{"slot": GameEnums.EquipSlot.RING_1, "label": "An.1", "pos": Vector2(12.0, 114.0)},
	{"slot": GameEnums.EquipSlot.RING_2, "label": "An.2", "pos": Vector2(146.0, 114.0)},
]

var tooltip_ref: ItemTooltip = null

var _shards_label: Label
var _selected_inv_index: int = -1

var _inv_panels: Array[Panel] = []
var _inv_icons: Array[TextureRect] = []
var _inv_counts: Array[Label] = []
var _inv_belt_tags: Array[Label] = []

var _equip_panels: Dictionary = {}
var _equip_icons: Dictionary = {}
var _equip_labels: Dictionary = {}
var _equip_blocked_overlays: Dictionary = {}


class _PaperdollLines:
	extends Control

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var line := Color(0.72, 0.57, 0.27, 0.30)
		var c := Vector2(95.0, 54.0)
		draw_arc(c, 60.0, 0.0, TAU, 48, Color(0.72, 0.57, 0.27, 0.12), 1.0)
		draw_line(Vector2(95.0, 32.0), Vector2(95.0, 114.0), line, 1.0)
		draw_line(Vector2(44.0, 54.0), Vector2(146.0, 54.0), line, 1.0)


func _ready() -> void:
	visible = false
	custom_minimum_size = Vector2(504.0, 0.0)
	add_theme_stylebox_override("panel", UiTheme.make_ornate_panel(UiTheme.BRASS_BORDER, UiTheme.PANEL_BG, 14, 10))
	UiTheme.attach_corner_rivets(self)

	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 5)
	add_child(root)

	# Header
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	root.add_child(header)

	header.add_child(UiTheme.make_title("Inventario"))

	var shard_gem := TextureRect.new()
	shard_gem.texture = UiArt.glyph("gem", Color("#2fd4c8"), Color("#e2fffb"))
	shard_gem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	shard_gem.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	header.add_child(shard_gem)

	_shards_label = Label.new()
	_shards_label.add_theme_font_size_override("font_size", 10)
	_shards_label.add_theme_color_override("font_color", Color("#D8FFFA"))
	header.add_child(_shards_label)

	var close_btn := UiTheme.make_close_button()
	close_btn.pressed.connect(close_panel)
	header.add_child(close_btn)

	root.add_child(UiTheme.make_divider(Color(0.72, 0.57, 0.27, 0.48)))

	# Dual pane body
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	root.add_child(body)

	# Left Pane: Equipment Paperdoll
	var equip_pane := PanelContainer.new()
	equip_pane.custom_minimum_size = Vector2(204.0, 0.0)
	equip_pane.add_theme_stylebox_override(
		"panel",
		UiTheme.make_sub_panel(Color(0.55, 0.44, 0.24, 0.78), Color(0.060, 0.072, 0.108, 0.94), 6, 5)
	)
	body.add_child(equip_pane)

	var equip_vbox := VBoxContainer.new()
	equip_vbox.add_theme_constant_override("separation", 3)
	equip_pane.add_child(equip_vbox)

	var doll_canvas := Control.new()
	doll_canvas.custom_minimum_size = Vector2(190.0, 146.0)
	equip_vbox.add_child(doll_canvas)

	var bg_lines := _PaperdollLines.new()
	bg_lines.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	doll_canvas.add_child(bg_lines)

	for entry_var in PAPERDOLL_LAYOUT:
		var entry: Dictionary = entry_var
		var slot_id: int = int(entry["slot"])
		var short_lbl: String = String(entry["label"])
		var slot_pos: Vector2 = entry["pos"] as Vector2
		_build_equip_slot(doll_canvas, slot_id, short_lbl, slot_pos)

	# Right Pane: Inventory 8x5 Grid
	var inv_pane := PanelContainer.new()
	inv_pane.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	inv_pane.add_theme_stylebox_override(
		"panel",
		UiTheme.make_sub_panel(Color(0.55, 0.44, 0.24, 0.78), Color(0.060, 0.072, 0.108, 0.94), 6, 5)
	)
	body.add_child(inv_pane)

	var inv_vbox := VBoxContainer.new()
	inv_vbox.add_theme_constant_override("separation", 4)
	inv_pane.add_child(inv_vbox)

	var grid_center := CenterContainer.new()
	grid_center.size_flags_vertical = Control.SIZE_EXPAND_FILL
	inv_vbox.add_child(grid_center)

	var grid := GridContainer.new()
	grid.columns = INV_COLS
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	grid_center.add_child(grid)

	for i: int in range(INV_COUNT):
		_build_inv_slot(grid, i)

	var footer := Label.new()
	footer.text = "Clic: mover    Clic derecho: equipar o usar"
	footer.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	footer.add_theme_font_size_override("font_size", 8)
	footer.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	root.add_child(footer)

	if not EventBus.inventory_changed.is_connected(refresh):
		EventBus.inventory_changed.connect(refresh)
	if not EventBus.equipment_changed.is_connected(refresh):
		EventBus.equipment_changed.connect(refresh)
	if not EventBus.shards_changed.is_connected(_on_shards_changed):
		EventBus.shards_changed.connect(_on_shards_changed)
	refresh()


func _exit_tree() -> void:
	if EventBus.inventory_changed.is_connected(refresh):
		EventBus.inventory_changed.disconnect(refresh)
	if EventBus.equipment_changed.is_connected(refresh):
		EventBus.equipment_changed.disconnect(refresh)
	if EventBus.shards_changed.is_connected(_on_shards_changed):
		EventBus.shards_changed.disconnect(_on_shards_changed)


func close_panel() -> void:
	_selected_inv_index = -1
	_hide_tooltip()
	visible = false
	closed.emit()


func refresh() -> void:
	var shards_val: int = GameState.shards
	_shards_label.text = str(shards_val)

	var offhand_blocked: bool = _is_offhand_blocked()

	# Refresh equipment slots
	for entry_var in PAPERDOLL_LAYOUT:
		var entry: Dictionary = entry_var
		var slot_id: int = int(entry["slot"])
		var panel: Panel = _equip_panels.get(slot_id, null) as Panel
		var icon_rect: TextureRect = _equip_icons.get(slot_id, null) as TextureRect
		var lbl: Label = _equip_labels.get(slot_id, null) as Label
		var block_overlay: ColorRect = _equip_blocked_overlays.get(slot_id, null) as ColorRect
		if panel == null:
			continue

		var item: ItemInstance = _get_equip_item(slot_id)
		var is_blocked_offhand: bool = (slot_id == GameEnums.EquipSlot.OFF_HAND and offhand_blocked)

		if is_blocked_offhand:
			panel.add_theme_stylebox_override(
				"panel",
				UiTheme.make_slot_style(Color(0.68, 0.46, 0.22, 0.85), Color(0.06, 0.05, 0.07, 0.88), 1)
			)
			icon_rect.texture = null
			icon_rect.visible = false
			lbl.text = "2 manos"
			lbl.add_theme_color_override("font_color", Color("#E8A64A"))
			lbl.visible = true
			block_overlay.visible = true
		elif item != null:
			var rcol: Color = _border_for(item)
			var border_w: int = 2 if _selected_inv_index >= 0 and _can_selected_fit_slot(slot_id) else 1
			panel.add_theme_stylebox_override(
				"panel",
				UiTheme.make_slot_style(rcol, Color(0.075, 0.088, 0.132, 0.96), border_w)
			)
			icon_rect.texture = _fetch_item_icon(item)
			icon_rect.visible = true
			lbl.visible = false
			block_overlay.visible = false
		else:
			var highlight_target: bool = (_selected_inv_index >= 0 and _can_selected_fit_slot(slot_id))
			var border_col: Color = UiTheme.BRASS_BRIGHT if highlight_target else Color(0.36, 0.34, 0.30, 0.78)
			panel.add_theme_stylebox_override(
				"panel",
				UiTheme.make_slot_style(border_col, Color(0.042, 0.050, 0.078, 0.95), 1)
			)
			icon_rect.texture = _slot_silhouette(slot_id)
			icon_rect.visible = true
			lbl.visible = false
			block_overlay.visible = false

	# Refresh inventory 40 slots
	for i: int in range(INV_COUNT):
		var panel: Panel = _inv_panels[i]
		var icon_rect: TextureRect = _inv_icons[i]
		var count_lbl: Label = _inv_counts[i]
		var belt_lbl: Label = _inv_belt_tags[i]
		var item: ItemInstance = _get_inv_item(i)
		var is_sel: bool = (i == _selected_inv_index)

		if item != null:
			var rcol: Color = _border_for(item)
			var bcol: Color = UiTheme.BRASS_BRIGHT if is_sel else rcol
			var bw: int = 2 if is_sel else 1
			panel.add_theme_stylebox_override(
				"panel",
				UiTheme.make_slot_style(bcol, Color(0.075, 0.088, 0.132, 0.96), bw)
			)
			icon_rect.texture = _fetch_item_icon(item)
			icon_rect.visible = true
			if item.quantity > 1:
				count_lbl.text = str(item.quantity)
				count_lbl.visible = true
			else:
				count_lbl.visible = false
		else:
			var empty_bcol: Color = UiTheme.BRASS_BRIGHT if is_sel else Color(0.28, 0.29, 0.36, 0.78)
			panel.add_theme_stylebox_override(
				"panel",
				UiTheme.make_slot_style(empty_bcol, Color(0.042, 0.050, 0.078, 0.95), 2 if is_sel else 1)
			)
			icon_rect.texture = null
			icon_rect.visible = false
			count_lbl.visible = false

		if belt_lbl != null:
			belt_lbl.visible = (i < 4)


func _border_for(item: ItemInstance) -> Color:
	return Color("#8b90a3") if item.rarity == GameEnums.ItemRarity.COMMON else GameEnums.rarity_color(item.rarity)


# Silueta del tipo de pieza que acepta la ranura vacía.
func _slot_silhouette(slot_id: int) -> Texture2D:
	var want: int = GameEnums.EquipSlot.RING_1 if slot_id == GameEnums.EquipSlot.RING_2 else slot_id
	for d: ItemData in ItemDatabase.get_equippable_pool():
		if d.equip_slot == want:
			return UiArt.silhouette(d.icon_id)
	return null


func _build_equip_slot(parent_ctrl: Control, slot_id: int, short_lbl: String, slot_pos: Vector2) -> void:
	var panel := Panel.new()
	panel.position = slot_pos
	panel.size = Vector2(EQUIP_CELL_SIZE, EQUIP_CELL_SIZE)
	panel.custom_minimum_size = Vector2(EQUIP_CELL_SIZE, EQUIP_CELL_SIZE)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override(
		"panel",
		UiTheme.make_slot_style(Color(0.36, 0.34, 0.30, 0.78), Color(0.042, 0.050, 0.078, 0.95), 1)
	)
	parent_ctrl.add_child(panel)

	var block_overlay := ColorRect.new()
	block_overlay.mouse_filter = Control.MOUSE_FILTER_IGNORE
	block_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	block_overlay.offset_left = 1.0
	block_overlay.offset_top = 1.0
	block_overlay.offset_right = -1.0
	block_overlay.offset_bottom = -1.0
	block_overlay.color = Color(0.08, 0.05, 0.02, 0.55)
	block_overlay.visible = false
	panel.add_child(block_overlay)

	var icon := TextureRect.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 3.0
	icon.offset_top = 3.0
	icon.offset_right = -3.0
	icon.offset_bottom = -3.0
	icon.visible = false
	panel.add_child(icon)

	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lbl.text = short_lbl
	lbl.add_theme_font_size_override("font_size", 8)
	lbl.add_theme_color_override("font_color", Color("#767F92"))
	panel.add_child(lbl)

	panel.gui_input.connect(_on_equip_slot_input.bind(slot_id))
	panel.mouse_entered.connect(_on_equip_slot_hover.bind(slot_id))
	panel.mouse_exited.connect(_hide_tooltip)

	_equip_panels[slot_id] = panel
	_equip_icons[slot_id] = icon
	_equip_labels[slot_id] = lbl
	_equip_blocked_overlays[slot_id] = block_overlay


func _build_inv_slot(grid: GridContainer, idx: int) -> void:
	var panel := Panel.new()
	panel.custom_minimum_size = Vector2(INV_CELL_SIZE, INV_CELL_SIZE)
	panel.size = Vector2(INV_CELL_SIZE, INV_CELL_SIZE)
	panel.mouse_filter = Control.MOUSE_FILTER_STOP
	panel.add_theme_stylebox_override(
		"panel",
		UiTheme.make_slot_style(Color(0.28, 0.29, 0.36, 0.78), Color(0.042, 0.050, 0.078, 0.95), 1)
	)
	grid.add_child(panel)

	var icon := TextureRect.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	icon.offset_left = 2.0
	icon.offset_top = 2.0
	icon.offset_right = -2.0
	icon.offset_bottom = -2.0
	icon.visible = false
	panel.add_child(icon)

	var belt_lbl: Label = null
	if idx < 4:
		belt_lbl = Label.new()
		belt_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		belt_lbl.position = Vector2(2.0, 0.0)
		belt_lbl.text = str(idx + 1)
		belt_lbl.add_theme_font_size_override("font_size", 7)
		belt_lbl.add_theme_color_override("font_color", Color(0.26, 0.96, 0.90, 0.72))
		panel.add_child(belt_lbl)

	var count_lbl := Label.new()
	count_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	count_lbl.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	count_lbl.offset_left = -20.0
	count_lbl.offset_top = -11.0
	count_lbl.offset_right = -2.0
	count_lbl.offset_bottom = -1.0
	count_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	count_lbl.add_theme_font_size_override("font_size", 8)
	count_lbl.add_theme_color_override("font_color", UiTheme.TEXT_PARCHMENT)
	count_lbl.add_theme_color_override("font_outline_color", Color(0.0, 0.0, 0.0, 0.95))
	count_lbl.add_theme_constant_override("outline_size", 2)
	count_lbl.visible = false
	panel.add_child(count_lbl)

	panel.gui_input.connect(_on_inv_slot_input.bind(idx))
	panel.mouse_entered.connect(_on_inv_slot_hover.bind(idx))
	panel.mouse_exited.connect(_hide_tooltip)

	_inv_panels.append(panel)
	_inv_icons.append(icon)
	_inv_counts.append(count_lbl)
	_inv_belt_tags.append(belt_lbl)


func _on_inv_slot_input(event: InputEvent, idx: int) -> void:
	if event is InputEventMouseMotion and tooltip_ref != null and tooltip_ref.visible:
		tooltip_ref.update_position(get_global_mouse_position())
		return

	if not (event is InputEventMouseButton):
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if not mb.pressed:
		return

	if mb.button_index == MOUSE_BUTTON_LEFT:
		var clicked_item: ItemInstance = _get_inv_item(idx)
		if _selected_inv_index == -1:
			if clicked_item != null:
				_selected_inv_index = idx
				refresh()
		elif _selected_inv_index == idx:
			_selected_inv_index = -1
			refresh()
		else:
			if GameState.inventory != null and GameState.inventory.has_method("swap_or_merge"):
				GameState.inventory.swap_or_merge(_selected_inv_index, idx)
			_selected_inv_index = -1
			EventBus.inventory_changed.emit()
			refresh()
			_on_inv_slot_hover(idx)
		accept_event()
	elif mb.button_index == MOUSE_BUTTON_RIGHT:
		_selected_inv_index = -1
		var item: ItemInstance = _get_inv_item(idx)
		if item != null:
			if item.is_consumable():
				if GameState.has_method("use_consumable_from_inventory"):
					GameState.use_consumable_from_inventory(idx)
			elif item.is_equippable():
				if GameState.has_method("equip_from_inventory"):
					var eq_res: Variant = GameState.equip_from_inventory(idx)
					if eq_res is Dictionary:
						var eq_dict: Dictionary = eq_res
						if not bool(eq_dict.get("ok", true)):
							var msg: String = String(eq_dict.get("message", "No se pudo equipar"))
							EventBus.toast_message.emit(msg, UiTheme.BRASS_BRIGHT)
		refresh()
		_on_inv_slot_hover(idx)
		accept_event()


func _on_equip_slot_input(event: InputEvent, slot_id: int) -> void:
	if event is InputEventMouseMotion and tooltip_ref != null and tooltip_ref.visible:
		tooltip_ref.update_position(get_global_mouse_position())
		return

	if not (event is InputEventMouseButton):
		return
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if not mb.pressed:
		return

	if mb.button_index == MOUSE_BUTTON_LEFT:
		if _selected_inv_index >= 0:
			var sel_idx: int = _selected_inv_index
			_selected_inv_index = -1
			if GameState.has_method("equip_from_inventory"):
				var eq_res: Variant = GameState.equip_from_inventory(sel_idx, slot_id)
				if eq_res is Dictionary:
					var eq_dict: Dictionary = eq_res
					if not bool(eq_dict.get("ok", true)):
						var msg: String = String(eq_dict.get("message", "No se pudo equipar"))
						EventBus.toast_message.emit(msg, UiTheme.BRASS_BRIGHT)
			if slot_id == GameEnums.EquipSlot.OFF_HAND and _is_offhand_blocked():
				EventBus.toast_message.emit("Mano sec. bloqueada por arma de 2 manos", UiTheme.BRASS_BRIGHT)
			refresh()
		elif mb.double_click:
			if _get_equip_item(slot_id) != null and GameState.has_method("unequip_to_inventory"):
				GameState.unequip_to_inventory(slot_id)
				_hide_tooltip()
				refresh()
		elif slot_id == GameEnums.EquipSlot.OFF_HAND and _is_offhand_blocked():
			EventBus.toast_message.emit("Mano sec. bloqueada por arma de 2 manos", UiTheme.BRASS_BRIGHT)
		accept_event()
	elif mb.button_index == MOUSE_BUTTON_RIGHT:
		_selected_inv_index = -1
		if _get_equip_item(slot_id) != null and GameState.has_method("unequip_to_inventory"):
			GameState.unequip_to_inventory(slot_id)
			_hide_tooltip()
			refresh()
		elif slot_id == GameEnums.EquipSlot.OFF_HAND and _is_offhand_blocked():
			EventBus.toast_message.emit("Mano sec. bloqueada por arma de 2 manos", UiTheme.BRASS_BRIGHT)
		accept_event()


func _on_inv_slot_hover(idx: int) -> void:
	if tooltip_ref == null:
		return
	var item: ItemInstance = _get_inv_item(idx)
	if item != null:
		tooltip_ref.show_item(item, get_global_mouse_position())
	else:
		tooltip_ref.hide_tooltip()


func _on_equip_slot_hover(slot_id: int) -> void:
	if tooltip_ref == null:
		return
	var item: ItemInstance = _get_equip_item(slot_id)
	if item != null:
		tooltip_ref.show_item(item, get_global_mouse_position())
	else:
		tooltip_ref.hide_tooltip()


func _hide_tooltip() -> void:
	if tooltip_ref != null:
		tooltip_ref.hide_tooltip()


func _on_shards_changed(_shards: int) -> void:
	refresh()


func _can_selected_fit_slot(slot_id: int) -> bool:
	if _selected_inv_index < 0:
		return false
	var item: ItemInstance = _get_inv_item(_selected_inv_index)
	if item == null or not item.is_equippable() or item.base_data == null:
		return false
	if item.base_data.equip_slot == slot_id:
		return true
	if (item.base_data.equip_slot == GameEnums.EquipSlot.RING_1 or item.base_data.equip_slot == GameEnums.EquipSlot.RING_2) and (slot_id == GameEnums.EquipSlot.RING_1 or slot_id == GameEnums.EquipSlot.RING_2):
		return true
	if item.base_data.category == GameEnums.ItemCategory.WEAPON and item.base_data.handedness == GameEnums.WeaponHandedness.ONE_HAND and (slot_id == GameEnums.EquipSlot.MAIN_HAND or slot_id == GameEnums.EquipSlot.OFF_HAND):
		return true
	return false


func _is_offhand_blocked() -> bool:
	if GameState.equipment == null:
		return false
	if GameState.equipment.has_method("is_offhand_blocked_by_two_hand"):
		return bool(GameState.equipment.is_offhand_blocked_by_two_hand())
	return false


func _get_inv_item(idx: int) -> ItemInstance:
	if GameState.inventory == null:
		return null
	if GameState.inventory.has_method("get_item"):
		return GameState.inventory.get_item(idx) as ItemInstance
	if "slots" in GameState.inventory and GameState.inventory.slots is Array:
		var arr: Array = GameState.inventory.slots
		if idx >= 0 and idx < arr.size():
			return arr[idx] as ItemInstance
	return null


func _get_equip_item(slot_id: int) -> ItemInstance:
	if GameState.equipment == null:
		return null
	if GameState.equipment.has_method("get_item"):
		return GameState.equipment.get_item(slot_id) as ItemInstance
	if "slots" in GameState.equipment and GameState.equipment.slots is Dictionary:
		var dict: Dictionary = GameState.equipment.slots
		var raw: Variant = dict.get(slot_id, null)
		return raw as ItemInstance
	return null


func _fetch_item_icon(item: ItemInstance) -> Texture2D:
	if item == null or item.base_data == null:
		return null
	return PixelArtFactory.get_item_icon(item.base_data.icon_id)
