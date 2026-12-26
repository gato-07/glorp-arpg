class_name ShopPanel
extends PanelContainer
## Tienda del mercader: ofertas a la izquierda, ficha y compra a la derecha.

signal closed()

const PANEL_SIZE: Vector2 = Vector2(456.0, 252.0)
const COLUMNS: int = 4
const CELL: Vector2 = Vector2(48.0, 72.0)

var _selected: int = 0
var _shards_label: Label
var _grid: GridContainer
var _detail_name: Label
var _detail_scroll: ScrollContainer
var _detail_lines: VBoxContainer
var _compare_label: Label
var _status_label: Label
var _buy_btn: Button
var _speech: NpcSpeechStrip


func _ready() -> void:
	visible = false
	custom_minimum_size = PANEL_SIZE
	size = PANEL_SIZE
	add_theme_stylebox_override("panel", UiTheme.make_ornate_panel(UiTheme.BRASS_BORDER, Color(0.050, 0.046, 0.082, 0.97), 10, 8))
	UiTheme.attach_corner_rivets(self, UiTheme.BRASS_BRIGHT, UiTheme.VOID_VIOLET)
	_build()
	EventBus.merchant_stock_changed.connect(_refresh_if_visible)
	EventBus.equipment_changed.connect(_refresh_if_visible)
	EventBus.shards_changed.connect(_on_shards_changed)


func open_panel() -> void:
	GameState.merchant.refresh_if_needed()
	_selected = 0
	_reset_status()
	visible = true
	size = PANEL_SIZE
	position = Vector2(roundf((get_viewport_rect().size.x - PANEL_SIZE.x) * 0.5), 36.0)
	refresh()
	_speech.say(NpcDialogue.pick(NpcDialogue.MERCHANT, "open"))


func close_panel() -> void:
	if not visible:
		return
	visible = false
	_speech.hush()
	closed.emit()


func _refresh_if_visible() -> void:
	if visible:
		refresh()


func _on_shards_changed(_shards: int) -> void:
	_refresh_if_visible()


func _label(text: String, font_size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl


func _build() -> void:
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 6)
	add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 8)
	root.add_child(header)
	var title := _label("Bibb Tresbolsas", 13, UiTheme.BRASS_BRIGHT)
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	header.add_child(title)
	_shards_label = _label("", 10, UiTheme.TESLA_CYAN)
	_shards_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_shards_label)
	var close_btn: Button = UiTheme.make_close_button()
	close_btn.pressed.connect(close_panel)
	header.add_child(close_btn)
	root.add_child(UiTheme.make_divider())

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 12)
	root.add_child(body)

	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	body.add_child(left)
	_grid = GridContainer.new()
	_grid.columns = COLUMNS
	_grid.add_theme_constant_override("h_separation", 6)
	_grid.add_theme_constant_override("v_separation", 6)
	left.add_child(_grid)
	_speech = NpcSpeechStrip.new(NpcDialogue.MERCHANT)
	left.add_child(_speech)

	body.add_child(UiTheme.make_divider(Color(0.72, 0.57, 0.27, 0.30), true))

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 4)
	body.add_child(right)
	_detail_name = _label("", 10, UiTheme.TEXT_PARCHMENT)
	_detail_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_name.max_lines_visible = 2
	_detail_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	right.add_child(_detail_name)
	_detail_scroll = ScrollContainer.new()
	_detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(_detail_scroll)
	_detail_lines = VBoxContainer.new()
	_detail_lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_lines.add_theme_constant_override("separation", 0)
	_detail_scroll.add_child(_detail_lines)
	_compare_label = _label("", 8, UiTheme.ARCANE_BLUE)
	_compare_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	right.add_child(_compare_label)
	_status_label = _label("", 8, UiTheme.TEXT_MUTED)
	_status_label.clip_text = true
	right.add_child(_status_label)
	_buy_btn = Button.new()
	_buy_btn.custom_minimum_size = Vector2(0.0, 24.0)
	_buy_btn.add_theme_font_size_override("font_size", 10)
	UiTheme.style_button(_buy_btn, UiTheme.BRASS_BRIGHT, true, 6, 2)
	_buy_btn.pressed.connect(_on_buy_pressed)
	right.add_child(_buy_btn)


func refresh() -> void:
	var offers: Array[MerchantStock.Offer] = GameState.merchant.get_offers()
	_selected = clampi(_selected, 0, maxi(0, offers.size() - 1))
	_shards_label.text = "◆ %d Esquirlas" % GameState.shards
	for child: Node in _grid.get_children():
		_grid.remove_child(child)
		child.queue_free()
	for i: int in range(offers.size()):
		_grid.add_child(_make_cell(offers[i], i))
	_refresh_detail(offers)


func _make_cell(offer: MerchantStock.Offer, index: int) -> Panel:
	var selected: bool = index == _selected
	var affordable: bool = GameState.shards >= offer.price
	var rarity_col: Color = GameEnums.rarity_color(offer.item.rarity)
	var cell := Panel.new()
	cell.custom_minimum_size = CELL
	cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cell.add_theme_stylebox_override("panel", UiTheme.make_slot_style(
		rarity_col if selected else Color(rarity_col, 0.38),
		Color(0.12, 0.11, 0.17, 0.98) if selected else Color(0.05, 0.055, 0.09, 0.95),
		2 if selected else 1
	))
	cell.gui_input.connect(_on_cell_input.bind(index))

	var icon := TextureRect.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture = PixelArtFactory.get_instance_icon(offer.item)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.position = Vector2(8.0, 12.0)
	icon.size = Vector2(32.0, 32.0)
	icon.modulate = Color(0.4, 0.4, 0.45, 0.5) if offer.sold else Color.WHITE
	cell.add_child(icon)

	var price_col: Color = UiTheme.TEXT_MUTED if offer.sold else (UiTheme.TESLA_CYAN if affordable else Color("#E8808C"))
	var price := _label("Vendido" if offer.sold else "◆ %d" % offer.price, 8, price_col)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	price.clip_text = true
	price.position = Vector2(0.0, 53.0)
	price.size = Vector2(CELL.x, 12.0)
	cell.add_child(price)
	return cell


func _on_cell_input(event: InputEvent, index: int) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if index == _selected and mb.double_click:
		_on_buy_pressed()
		return
	if index != _selected:
		SoundManager.play_sfx("ui_click")
		_reset_status()
	_selected = index
	# Diferido: refresh() destruye la celda que está emitiendo este evento.
	refresh.call_deferred()


func _refresh_detail(offers: Array[MerchantStock.Offer]) -> void:
	for child: Node in _detail_lines.get_children():
		_detail_lines.remove_child(child)
		child.queue_free()
	_detail_scroll.scroll_vertical = 0
	if offers.is_empty():
		_detail_name.text = "Sin mercancía"
		_compare_label.text = ""
		_buy_btn.disabled = true
		return
	var offer: MerchantStock.Offer = offers[_selected]
	var item: ItemInstance = offer.item
	_detail_name.text = item.display_name
	_detail_name.add_theme_color_override("font_color", GameEnums.rarity_color(item.rarity))
	for line: String in item.get_tooltip_lines():
		if line.begins_with("Cantidad"):
			continue
		var col: Color = UiTheme.TEXT_PARCHMENT
		if line.begins_with("+"):
			col = Color("#8CE8C4")
		elif line.begins_with("-"):
			col = Color("#E8808C")
		elif line.begins_with("★"):
			col = UiTheme.BRASS_BRIGHT
		elif line == item.base_data.description:
			col = UiTheme.TEXT_MUTED
		var lbl := _label(line, 8, col)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_detail_lines.add_child(lbl)
	_compare_label.text = _compare_text(item)
	_compare_label.visible = _compare_label.text != ""
	_buy_btn.disabled = offer.sold
	_buy_btn.text = "Vendido" if offer.sold else "Comprar  ◆ %d" % offer.price


func _compare_text(item: ItemInstance) -> String:
	if not item.is_equippable():
		return ""
	var slot: int = GameState.equipment.get_default_slot_for(item)
	var worn: ItemInstance = GameState.equipment.get_item(slot)
	if worn == null or worn.base_data == null:
		return "%s: ranura libre" % GameEnums.slot_name(slot)
	var text: String = "Llevas: %s" % worn.display_name
	if item.base_data.base_max_damage > 0.0 and worn.base_data.base_max_damage > 0.0:
		text += "\nDaño base: %s → %s" % [_damage_range(worn.base_data), _damage_range(item.base_data)]
	elif item.base_data.base_armor > 0.0 or worn.base_data.base_armor > 0.0:
		text += "\nArmadura: %d → %d" % [int(round(worn.base_data.base_armor)), int(round(item.base_data.base_armor))]
	return text


func _damage_range(data: ItemData) -> String:
	return "%d-%d" % [int(round(data.base_min_damage)), int(round(data.base_max_damage))]


func _reset_status() -> void:
	_status_label.text = "Renueva al subir de nivel o caer un jefe"
	_status_label.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)


func _on_buy_pressed() -> void:
	var offers: Array[MerchantStock.Offer] = GameState.merchant.get_offers()
	if _selected >= offers.size():
		return
	var offer: MerchantStock.Offer = offers[_selected]
	var res: Dictionary = GameState.merchant.buy(_selected)
	var ok: bool = bool(res["ok"])
	SoundManager.play_sfx("shop_buy" if ok else "shop_deny")
	_speech.say(NpcDialogue.shop_reaction(ok, offer))
	_status_label.text = str(res["message"])
	_status_label.add_theme_color_override("font_color", Color("#8CE8C4") if ok else Color("#FF8A94"))
