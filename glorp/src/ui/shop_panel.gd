class_name ShopPanel
extends PanelContainer
## Tienda de Bibb Tresbolsas con tres pestañas: Comprar, Vender (con recompra y lote) y
## Mercado bizarro. Funciona con ratón y teclado en 640x360.

signal closed()

enum Tab {
	BUY,
	SELL,
	BIZARRE,
}

const PANEL_SIZE := Vector2(586.0, 268.0)
const LEFT_WIDTH: float = 334.0
const CONTENT_HEIGHT: float = 177.0
const BUY_COLS: int = 6
const SELL_COLS: int = 8
const BUYBACK_COLS: int = 2

## Lo inyecta el HUD para mostrar la ficha flotante al pasar el ratón.
var tooltip_ref: ItemTooltip = null

var _tab: int = Tab.BUY
var _sell_sub_buyback: bool = false
var _buy_cursor: int = 0
var _buy_order: Array[int] = []
var _sell_slot: int = 0
var _sell_qty: int = 1
var _buyback_idx: int = 0
var _bizarre_idx: int = 0
var _rare_pick_idx: int = 0

var _confirm_sell_slot: int = -1
var _confirm_bulk: bool = false
var _refreshing: bool = false

var _tab_btns: Array[Button] = []
var _shards_label: Label
var _left_content: Control
var _speech: NpcSpeechStrip

var _detail_name: Label
var _warning_label: Label
var _detail_scroll: ScrollContainer
var _detail_lines: VBoxContainer
var _selector_bar: HBoxContainer
var _status_label: Label
var _action_btn: Button


func _ready() -> void:
	visible = false
	custom_minimum_size = PANEL_SIZE
	size = PANEL_SIZE
	FolkPanelKit.frame(self, NpcSpeechStrip.accent(NpcDialogue.MERCHANT), 8, 6)
	UiTheme.attach_corner_rivets(self, UiTheme.BRASS_BRIGHT, UiTheme.VOID_VIOLET)
	_build()
	EventBus.merchant_stock_changed.connect(_refresh_if_visible)
	EventBus.inventory_changed.connect(_refresh_if_visible)
	EventBus.equipment_changed.connect(_refresh_if_visible)
	EventBus.shards_changed.connect(_on_shards_changed)
	EventBus.player_level_changed.connect(_on_level_changed)


func open_panel() -> void:
	GameState.merchant.refresh_if_needed()
	GameState.bizarre_market.refresh_if_needed()
	_tab = Tab.BUY
	_sell_sub_buyback = false
	_buy_cursor = 0
	_sell_slot = _first_occupied_slot()
	_sell_qty = 1
	_buyback_idx = 0
	_bizarre_idx = 0
	_rare_pick_idx = 0
	_clear_confirmations()
	_reset_status()
	visible = true
	size = PANEL_SIZE
	var vp_w: float = get_viewport_rect().size.x
	if vp_w <= 0.0:
		vp_w = 640.0
	position = Vector2(roundf((vp_w - PANEL_SIZE.x) * 0.5), 24.0)
	refresh()
	_speech.say(NpcDialogue.pick(NpcDialogue.MERCHANT, "open"))


func close_panel() -> void:
	if not visible:
		return
	_clear_confirmations()
	_hide_tooltip()
	visible = false
	_speech.hush()
	closed.emit()


func set_tab(tab_idx: int) -> void:
	var next: int = clampi(tab_idx, Tab.BUY, Tab.BIZARRE)
	if next == _tab and visible:
		return
	_tab = next
	_clear_confirmations()
	_hide_tooltip()
	if _tab == Tab.SELL and GameState.inventory.get_item(_sell_slot) == null:
		_sell_slot = _first_occupied_slot()
	_sync_sell_qty()
	_reset_status()
	refresh()
	if _tab == Tab.BIZARRE:
		_speech.say(NpcDialogue.pick(NpcDialogue.MERCHANT, "market_open" if BizarreMarket.is_unlocked() else "market_locked"))


func current_tab() -> int:
	return _tab


func _refresh_if_visible() -> void:
	if visible:
		refresh()


func _on_shards_changed(_shards: int) -> void:
	_refresh_if_visible()


func _on_level_changed(_level: int, _xp: int, _xp_to_next: int, _points: int) -> void:
	_refresh_if_visible()


func _clear_confirmations() -> void:
	_confirm_sell_slot = -1
	_confirm_bulk = false


func _first_occupied_slot() -> int:
	for i: int in range(Inventory.CAPACITY):
		if GameState.inventory.get_item(i) != null:
			return i
	return 0


func _sync_sell_qty() -> void:
	var it: ItemInstance = GameState.inventory.get_item(_sell_slot)
	if it == null or not it.is_stackable():
		_sell_qty = 1
	else:
		_sell_qty = clampi(_sell_qty, 1, it.quantity)


func _build() -> void:
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 4)
	add_child(root)

	var header := HBoxContainer.new()
	header.custom_minimum_size = Vector2(0.0, 22.0)
	header.add_theme_constant_override("separation", 6)
	root.add_child(header)

	var title := ShopViews.make_label("Bibb Tresbolsas", 11, UiTheme.BRASS_BRIGHT)
	title.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(title)

	var tab_box := HBoxContainer.new()
	tab_box.add_theme_constant_override("separation", 3)
	header.add_child(tab_box)
	var tab_specs: Array[Array] = [
		[Tab.BUY, "Comprar"],
		[Tab.SELL, "Vender"],
		[Tab.BIZARRE, "Mercado bizarro"],
	]
	for spec: Array in tab_specs:
		var btn := Button.new()
		btn.text = str(spec[1])
		btn.add_theme_font_size_override("font_size", 9)
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn.pressed.connect(_on_tab_pressed.bind(int(spec[0])))
		tab_box.add_child(btn)
		_tab_btns.append(btn)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(spacer)

	var gem := TextureRect.new()
	gem.texture = UiArt.glyph("gem", Color("#2fd4c8"), Color("#e2fffb"))
	gem.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	gem.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	gem.mouse_filter = Control.MOUSE_FILTER_IGNORE
	header.add_child(gem)

	_shards_label = ShopViews.make_label("0 Esquirlas", 10, UiTheme.TESLA_CYAN)
	_shards_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_shards_label)

	var close_btn: Button = UiTheme.make_close_button()
	close_btn.pressed.connect(close_panel)
	header.add_child(close_btn)

	root.add_child(FolkPanelKit.rule(NpcSpeechStrip.accent(NpcDialogue.MERCHANT)))

	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	root.add_child(body)

	var left := VBoxContainer.new()
	left.custom_minimum_size = Vector2(LEFT_WIDTH, 0.0)
	left.add_theme_constant_override("separation", 4)
	body.add_child(left)

	_left_content = VBoxContainer.new()
	_left_content.custom_minimum_size = Vector2(LEFT_WIDTH, CONTENT_HEIGHT)
	_left_content.size_flags_vertical = Control.SIZE_EXPAND_FILL
	left.add_child(_left_content)

	_speech = NpcSpeechStrip.new(NpcDialogue.MERCHANT)
	_speech.custom_minimum_size = Vector2(LEFT_WIDTH, NpcSpeechStrip.HEIGHT)
	left.add_child(_speech)

	body.add_child(UiTheme.make_divider(Color(0.72, 0.57, 0.27, 0.30), true))

	var right := VBoxContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.size_flags_vertical = Control.SIZE_EXPAND_FILL
	right.add_theme_constant_override("separation", 3)
	body.add_child(right)

	_detail_name = ShopViews.make_label("", 10, UiTheme.TEXT_PARCHMENT)
	_detail_name.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_name.max_lines_visible = 2
	_detail_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	right.add_child(_detail_name)

	_warning_label = ShopViews.make_label("", 8, ShopViews.COL_LEVEL_RED)
	_warning_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_warning_label.visible = false
	right.add_child(_warning_label)

	_detail_scroll = ScrollContainer.new()
	_detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	# Hueco fijo para la barra: si al salir estrecha el texto y le añade una línea, aparece y desaparece
	# sin fin y el juego se cuelga.
	_detail_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_RESERVE
	FolkPanelKit.style_scroll(_detail_scroll)
	right.add_child(_detail_scroll)

	var detail_pad := MarginContainer.new()
	detail_pad.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_pad.add_theme_constant_override("margin_right", 6)
	_detail_scroll.add_child(detail_pad)

	_detail_lines = VBoxContainer.new()
	_detail_lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_lines.add_theme_constant_override("separation", 1)
	detail_pad.add_child(_detail_lines)

	_selector_bar = HBoxContainer.new()
	_selector_bar.add_theme_constant_override("separation", 3)
	_selector_bar.visible = false
	right.add_child(_selector_bar)

	_status_label = ShopViews.make_label("", 8, UiTheme.TEXT_MUTED)
	_status_label.clip_text = true
	_status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	right.add_child(_status_label)

	_action_btn = Button.new()
	_action_btn.custom_minimum_size = Vector2(0.0, 24.0)
	_action_btn.add_theme_font_size_override("font_size", 10)
	FolkPanelKit.skin(_action_btn, UiTheme.ButtonLevel.IMPORTANT, UiTheme.BRASS_BRIGHT, 6, 2)
	_action_btn.pressed.connect(_on_action_pressed)
	right.add_child(_action_btn)


func _on_tab_pressed(tab_idx: int) -> void:
	SoundManager.play_sfx("ui_click")
	set_tab(tab_idx)


## Poner al día las ofertas avisa por EventBus, que vuelve a llamar aquí: esa vuelta se ignora.
func refresh() -> void:
	if _refreshing:
		return
	_refreshing = true
	GameState.merchant.refresh_if_needed()
	GameState.bizarre_market.refresh_if_needed()
	_rebuild()
	_refreshing = false


func _rebuild() -> void:
	_shards_label.text = "%d Esquirlas" % GameState.shards
	_style_tabs()
	_clear_children(_left_content)
	_clear_children(_detail_lines)
	_clear_children(_selector_bar)
	_selector_bar.visible = false
	_warning_label.visible = false
	_detail_scroll.scroll_vertical = 0

	match _tab:
		Tab.BUY:
			_refresh_buy_tab()
		Tab.SELL:
			_refresh_sell_tab()
		Tab.BIZARRE:
			_refresh_bizarre_tab()


func _style_tabs() -> void:
	var unlocked: bool = BizarreMarket.is_unlocked()
	for i: int in range(_tab_btns.size()):
		var active: bool = i == _tab
		var accent: Color = UiTheme.VOID_VIOLET if i == Tab.BIZARRE else UiTheme.BRASS_BRIGHT
		UiTheme.skin_tab(_tab_btns[i], active, accent, 7, 2)
		if i == Tab.BIZARRE:
			_tab_btns[i].text = _market_tab_text() if unlocked else "M. bizarro (Cerrado)"


func _market_tab_text() -> String:
	return "Mercado bizarro · %s" % BizarreMarket.clock(GameState.bizarre_market.seconds_left())


## El reloj del mercado corre con la tienda abierta; al agotarse entra la tanda nueva a la vista.
func _process(_delta: float) -> void:
	if not visible or not BizarreMarket.is_unlocked():
		return
	if GameState.bizarre_market.seconds_left() <= 0.0:
		_clear_confirmations()
		if _tab == Tab.BIZARRE:
			_hide_tooltip()
			_bizarre_idx = 0
			_rare_pick_idx = 0
		refresh()
		if _tab == Tab.BIZARRE:
			_set_status("Bibb acaba de cambiar las ofertas", UiTheme.TEXT_MUTED)
	var text: String = _market_tab_text()
	if _tab_btns[Tab.BIZARRE].text != text:
		_tab_btns[Tab.BIZARRE].text = text


# ---------------------------------------------------------------- Pestaña Comprar

func _refresh_buy_tab() -> void:
	var offers: Array[MerchantStock.Offer] = GameState.merchant.get_offers()
	_buy_order.clear()
	var gear_indices: Array[int] = []
	var cons_indices: Array[int] = []
	for i: int in range(offers.size()):
		if offers[i].item != null and offers[i].item.is_consumable():
			cons_indices.append(i)
		else:
			gear_indices.append(i)
	_buy_order.append_array(gear_indices)
	_buy_order.append_array(cons_indices)
	_buy_cursor = clampi(_buy_cursor, 0, maxi(0, _buy_order.size() - 1))

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(LEFT_WIDTH, CONTENT_HEIGHT)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	FolkPanelKit.style_scroll(scroll)
	_left_content.add_child(scroll)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 3)
	scroll.add_child(vbox)

	var cursor_pos: int = 0
	if not gear_indices.is_empty():
		vbox.add_child(ShopViews.make_label("Equipo (%d)" % gear_indices.size(), 8, UiTheme.BRASS_BRIGHT))
		var g_grid := GridContainer.new()
		g_grid.columns = BUY_COLS
		g_grid.add_theme_constant_override("h_separation", 4)
		g_grid.add_theme_constant_override("v_separation", 3)
		vbox.add_child(g_grid)
		for idx: int in gear_indices:
			var cpos: int = cursor_pos
			g_grid.add_child(ShopViews.make_buy_cell(
				offers[idx], cpos == _buy_cursor,
				_on_buy_cell_input.bind(cpos),
				_show_item_tooltip.bind(offers[idx].item),
				_hide_tooltip
			))
			cursor_pos += 1

	if not cons_indices.is_empty():
		vbox.add_child(ShopViews.make_label("Consumibles y bombas (%d)" % cons_indices.size(), 8, UiTheme.TESLA_CYAN))
		var c_grid := GridContainer.new()
		c_grid.columns = BUY_COLS
		c_grid.add_theme_constant_override("h_separation", 4)
		c_grid.add_theme_constant_override("v_separation", 3)
		vbox.add_child(c_grid)
		for idx: int in cons_indices:
			var cpos: int = cursor_pos
			c_grid.add_child(ShopViews.make_buy_cell(
				offers[idx], cpos == _buy_cursor,
				_on_buy_cell_input.bind(cpos),
				_show_item_tooltip.bind(offers[idx].item),
				_hide_tooltip
			))
			cursor_pos += 1

	_refresh_buy_detail(offers)


func _refresh_buy_detail(offers: Array[MerchantStock.Offer]) -> void:
	FolkPanelKit.skin(_action_btn, UiTheme.ButtonLevel.IMPORTANT, UiTheme.BRASS_BRIGHT, 6, 2)
	if _buy_order.is_empty():
		_detail_name.text = "Sin mercancía"
		_action_btn.disabled = true
		_action_btn.text = "Sin ofertas"
		return
	var offer: MerchantStock.Offer = offers[_buy_order[_buy_cursor]]
	var item: ItemInstance = offer.item
	_detail_name.text = item.display_name
	_detail_name.add_theme_color_override("font_color", GameEnums.rarity_color(item.rarity))

	var block_msg: String = item.level_block(GameState.level)
	if block_msg != "":
		_warning_label.text = block_msg
		_warning_label.add_theme_color_override("font_color", ShopViews.COL_LEVEL_RED)
		_warning_label.visible = true

	if offer.bargain:
		var b_lbl := ShopViews.make_label("★ GANGA DE HOY · Antes ◆ %d (-35%%)" % offer.original_price, 8, UiTheme.AETHER_GOLD)
		b_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_detail_lines.add_child(b_lbl)

	ShopViews.append_item_card(_detail_lines, item)

	_action_btn.disabled = offer.sold
	_action_btn.text = "Vendido" if offer.sold else "Comprar  ◆ %d%s" % [offer.price, _missing(offer.price)]


## " · Faltan N" si no llega; el botón sigue vivo para que Bibb conteste.
static func _missing(price: int) -> String:
	return " · Faltan %d" % (price - GameState.shards) if GameState.shards < price else ""


func _on_buy_cell_input(event: InputEvent, cursor_pos: int) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if cursor_pos == _buy_cursor and mb.double_click:
		_on_action_pressed()
		return
	if cursor_pos != _buy_cursor:
		SoundManager.play_sfx("ui_click")
		_reset_status()
	_buy_cursor = cursor_pos
	refresh.call_deferred()


# ---------------------------------------------------------------- Pestaña Vender

func _refresh_sell_tab() -> void:
	var bb_list: Array[MerchantStock.BuybackEntry] = GameState.merchant.get_buyback()
	var preview: Dictionary = GameState.merchant.bulk_sell_preview()
	var bulk_count: int = int(preview["count"])
	var bulk_total: int = int(preview["total"])
	if bulk_count <= 0:
		_confirm_bulk = false

	var bar := HBoxContainer.new()
	bar.custom_minimum_size = Vector2(LEFT_WIDTH, 18.0)
	bar.add_theme_constant_override("separation", 3)
	_left_content.add_child(bar)

	var bag_btn := Button.new()
	bag_btn.text = "Mochila"
	bag_btn.add_theme_font_size_override("font_size", 8)
	UiTheme.skin_tab(bag_btn, not _sell_sub_buyback, UiTheme.BRASS_BRIGHT, 6, 1)
	bag_btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click")
		_sell_sub_buyback = false
		_clear_confirmations()
		_reset_status()
		refresh.call_deferred()
	)
	bar.add_child(bag_btn)

	var bb_btn := Button.new()
	bb_btn.text = "Recompra (%d/%d)" % [bb_list.size(), MerchantStock.BUYBACK_LIMIT]
	bb_btn.add_theme_font_size_override("font_size", 8)
	UiTheme.skin_tab(bb_btn, _sell_sub_buyback, UiTheme.TESLA_CYAN, 6, 1)
	bb_btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click")
		_sell_sub_buyback = true
		_clear_confirmations()
		_reset_status()
		refresh.call_deferred()
	)
	bar.add_child(bb_btn)

	var sp := Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(sp)

	if not _sell_sub_buyback:
		var bulk_btn := Button.new()
		bulk_btn.add_theme_font_size_override("font_size", 8)
		bulk_btn.disabled = bulk_count <= 0
		if _confirm_bulk:
			bulk_btn.text = "Confirmar: %d (+◆%d)" % [bulk_count, bulk_total]
			UiTheme.skin_button(bulk_btn, UiTheme.ButtonLevel.NORMAL, Color("#E65C6C"), 6, 1)
		else:
			bulk_btn.text = "Vender com./mág."
			UiTheme.skin_button(bulk_btn, UiTheme.ButtonLevel.NORMAL, UiTheme.BRASS_BORDER, 6, 1)
		bulk_btn.tooltip_text = "Vende comunes y mágicos fuera del cinturón (0-3). Sin tocar consumibles, raros, únicos ni encargos."
		bulk_btn.pressed.connect(_on_bulk_sell_pressed)
		bar.add_child(bulk_btn)
		if _confirm_bulk:
			var cancel_btn := Button.new()
			cancel_btn.text = "No"
			cancel_btn.add_theme_font_size_override("font_size", 8)
			UiTheme.skin_button(cancel_btn, UiTheme.ButtonLevel.QUIET, UiTheme.TEXT_MUTED, 5, 1)
			cancel_btn.pressed.connect(func() -> void:
				_confirm_bulk = false
				_reset_status()
				refresh.call_deferred()
			)
			bar.add_child(cancel_btn)

	if _sell_sub_buyback:
		_build_buyback_view(bb_list)
		_refresh_buyback_detail(bb_list)
	else:
		_build_sell_grid()
		_refresh_sell_detail()


func _build_sell_grid() -> void:
	_sell_slot = clampi(_sell_slot, 0, Inventory.CAPACITY - 1)
	_sync_sell_qty()
	var grid := GridContainer.new()
	grid.columns = SELL_COLS
	grid.add_theme_constant_override("h_separation", 2)
	grid.add_theme_constant_override("v_separation", 2)
	_left_content.add_child(grid)
	for i: int in range(Inventory.CAPACITY):
		var it: ItemInstance = GameState.inventory.get_item(i)
		grid.add_child(ShopViews.make_sell_cell(
			i, it, i == _sell_slot,
			_on_sell_cell_input.bind(i),
			_show_item_tooltip.bind(it),
			_hide_tooltip
		))


func _build_buyback_view(bb_list: Array[MerchantStock.BuybackEntry]) -> void:
	if bb_list.is_empty():
		var empty_box := CenterContainer.new()
		empty_box.custom_minimum_size = Vector2(LEFT_WIDTH, CONTENT_HEIGHT - 22.0)
		var lbl := ShopViews.make_label(
			"No has vendido nada en esta expedición.\nTus últimas 8 ventas se pueden recuperar\nal mismo precio hasta que salgas de expedición.",
			8, UiTheme.TEXT_MUTED
		)
		lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.custom_minimum_size = Vector2(280.0, 0.0)
		empty_box.add_child(lbl)
		_left_content.add_child(empty_box)
		return
	_buyback_idx = clampi(_buyback_idx, 0, bb_list.size() - 1)
	var grid := GridContainer.new()
	grid.columns = BUYBACK_COLS
	grid.add_theme_constant_override("h_separation", 4)
	grid.add_theme_constant_override("v_separation", 3)
	_left_content.add_child(grid)
	for i: int in range(bb_list.size()):
		grid.add_child(ShopViews.make_buyback_card(
			bb_list[i], i == _buyback_idx,
			_on_buyback_card_input.bind(i),
			_show_item_tooltip.bind(bb_list[i].item),
			_hide_tooltip
		))


func _refresh_sell_detail() -> void:
	FolkPanelKit.skin(_action_btn, UiTheme.ButtonLevel.IMPORTANT, UiTheme.BRASS_BRIGHT, 6, 2)
	var item: ItemInstance = GameState.inventory.get_item(_sell_slot)
	if item == null:
		_detail_name.text = "Ranura vacía"
		_detail_name.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
		_detail_lines.add_child(ShopViews.make_label("Elige un objeto de tu mochila para venderlo.", 8, UiTheme.TEXT_MUTED))
		_action_btn.disabled = true
		_action_btn.text = "Nada que vender"
		return

	_sync_sell_qty()
	_detail_name.text = item.display_name
	_detail_name.add_theme_color_override("font_color", GameEnums.rarity_color(item.rarity))

	var unit: int = MerchantStock.sell_unit_price(item)
	var block_msg: String = item.level_block(GameState.level)
	if _confirm_sell_slot == _sell_slot:
		_warning_label.text = "Es %s: pulsa otra vez para confirmar la venta." % GameEnums.rarity_name(item.rarity)
		_warning_label.add_theme_color_override("font_color", ShopViews.COL_WARN)
		_warning_label.visible = true
	elif block_msg != "":
		_warning_label.text = block_msg
		_warning_label.add_theme_color_override("font_color", ShopViews.COL_LEVEL_RED)
		_warning_label.visible = true

	if _sell_slot < 4:
		var belt_note := ShopViews.make_label("Cinturón [%d]: protegido de venta múltiple." % (_sell_slot + 1), 8, UiTheme.TESLA_CYAN)
		_detail_lines.add_child(belt_note)

	ShopViews.append_item_card(_detail_lines, item)

	if unit <= 0:
		_action_btn.disabled = false
		_action_btn.text = "Bibb no lo compra (0 ◆)"
		FolkPanelKit.skin(_action_btn, UiTheme.ButtonLevel.NORMAL, UiTheme.TEXT_MUTED, 6, 2)
		return

	if item.is_stackable() and item.quantity > 1:
		_build_qty_selector(item.quantity)

	var total: int = unit * _sell_qty
	_action_btn.disabled = false
	if _confirm_sell_slot == _sell_slot:
		FolkPanelKit.skin(_action_btn, UiTheme.ButtonLevel.IMPORTANT, Color("#E65C6C"), 6, 2)
		_action_btn.text = "¿Confirmar venta? +◆ %d" % total
	elif item.is_stackable() and item.quantity > 1:
		_action_btn.text = "Vender %d  +◆ %d" % [_sell_qty, total]
	else:
		_action_btn.text = "Vender  +◆ %d" % total


func _build_qty_selector(max_qty: int) -> void:
	_selector_bar.visible = true
	var minus := Button.new()
	minus.text = "-"
	minus.custom_minimum_size = Vector2(20.0, 18.0)
	minus.add_theme_font_size_override("font_size", 9)
	UiTheme.skin_button(minus, UiTheme.ButtonLevel.QUIET, UiTheme.BRASS_BORDER, 2, 0)
	minus.disabled = _sell_qty <= 1
	minus.pressed.connect(func() -> void:
		_sell_qty = maxi(1, _sell_qty - 1)
		SoundManager.play_sfx("ui_click")
		refresh.call_deferred()
	)
	_selector_bar.add_child(minus)

	var qty_lbl := ShopViews.make_label("Cant: %d/%d" % [_sell_qty, max_qty], 8, UiTheme.TEXT_PARCHMENT)
	qty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	qty_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_selector_bar.add_child(qty_lbl)

	var plus := Button.new()
	plus.text = "+"
	plus.custom_minimum_size = Vector2(20.0, 18.0)
	plus.add_theme_font_size_override("font_size", 9)
	UiTheme.skin_button(plus, UiTheme.ButtonLevel.QUIET, UiTheme.BRASS_BORDER, 2, 0)
	plus.disabled = _sell_qty >= max_qty
	plus.pressed.connect(func() -> void:
		_sell_qty = mini(max_qty, _sell_qty + 1)
		SoundManager.play_sfx("ui_click")
		refresh.call_deferred()
	)
	_selector_bar.add_child(plus)

	var all_btn := Button.new()
	all_btn.text = "Todo"
	all_btn.add_theme_font_size_override("font_size", 8)
	UiTheme.skin_button(all_btn, UiTheme.ButtonLevel.QUIET, UiTheme.TESLA_CYAN, 4, 0)
	all_btn.disabled = _sell_qty == max_qty
	all_btn.pressed.connect(func() -> void:
		_sell_qty = max_qty
		SoundManager.play_sfx("ui_click")
		refresh.call_deferred()
	)
	_selector_bar.add_child(all_btn)


func _refresh_buyback_detail(bb_list: Array[MerchantStock.BuybackEntry]) -> void:
	FolkPanelKit.skin(_action_btn, UiTheme.ButtonLevel.IMPORTANT, UiTheme.TESLA_CYAN, 6, 2)
	if bb_list.is_empty():
		_detail_name.text = "Recompra vacía"
		_detail_name.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
		_action_btn.disabled = true
		_action_btn.text = "Sin recompras"
		return
	var entry: MerchantStock.BuybackEntry = bb_list[_buyback_idx]
	var item: ItemInstance = entry.item
	_detail_name.text = item.display_name
	_detail_name.add_theme_color_override("font_color", GameEnums.rarity_color(item.rarity))
	var block_msg: String = item.level_block(GameState.level)
	if block_msg != "":
		_warning_label.text = block_msg
		_warning_label.add_theme_color_override("font_color", ShopViews.COL_LEVEL_RED)
		_warning_label.visible = true
	ShopViews.append_item_card(_detail_lines, item)
	_action_btn.disabled = false
	_action_btn.text = "Recomprar  ◆ %d" % entry.price


func _on_sell_cell_input(event: InputEvent, slot_idx: int) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if slot_idx == _sell_slot and mb.double_click:
		_on_action_pressed()
		return
	if slot_idx != _sell_slot:
		SoundManager.play_sfx("ui_click")
		_sell_slot = slot_idx
		_sell_qty = 1
		_clear_confirmations()
		_reset_status()
	refresh.call_deferred()


func _on_buyback_card_input(event: InputEvent, idx: int) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if idx == _buyback_idx and mb.double_click:
		_on_action_pressed()
		return
	if idx != _buyback_idx:
		SoundManager.play_sfx("ui_click")
		_buyback_idx = idx
		_reset_status()
	refresh.call_deferred()


func _on_bulk_sell_pressed() -> void:
	var preview: Dictionary = GameState.merchant.bulk_sell_preview()
	var count: int = int(preview["count"])
	var total: int = int(preview["total"])
	if count <= 0:
		_confirm_bulk = false
		_set_status("No hay comunes ni mágicos que vender", UiTheme.TEXT_MUTED)
		return
	if not _confirm_bulk:
		_confirm_bulk = true
		_confirm_sell_slot = -1
		SoundManager.play_sfx("ui_click")
		_set_status("¿Vender %d comunes/mágicos por ◆ %d? Pulsa Confirmar." % [count, total], ShopViews.COL_WARN)
		refresh.call_deferred()
		return
	_confirm_bulk = false
	var res: Dictionary = GameState.merchant.sell_bulk_common_magic()
	var ok: bool = bool(res["ok"])
	SoundManager.play_sfx("shop_buy" if ok else "shop_deny")
	_speech.say(NpcDialogue.sell_reaction(ok, true, false))
	_set_status(str(res["message"]), ShopViews.COL_GOOD if ok else ShopViews.COL_LEVEL_RED)
	refresh.call_deferred()


# ---------------------------------------------------------------- Pestaña Mercado bizarro

func _refresh_bizarre_tab() -> void:
	if not BizarreMarket.is_unlocked():
		_build_bizarre_locked()
		return
	var offers: Array[BizarreMarket.Offer] = GameState.bizarre_market.get_offers()
	_bizarre_idx = clampi(_bizarre_idx, 0, maxi(0, offers.size() - 1))

	var list := VBoxContainer.new()
	list.custom_minimum_size = Vector2(LEFT_WIDTH, CONTENT_HEIGHT)
	list.add_theme_constant_override("separation", 3)
	_left_content.add_child(list)
	for i: int in range(offers.size()):
		list.add_child(ShopViews.make_bizarre_card(
			offers[i], i == _bizarre_idx,
			_on_bizarre_card_input.bind(i),
			_show_item_tooltip.bind(offers[i].item),
			_hide_tooltip
		))
	_refresh_bizarre_detail(offers)


func _build_bizarre_locked() -> void:
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(LEFT_WIDTH, CONTENT_HEIGHT)
	box.add_theme_stylebox_override("panel", UiTheme.make_sub_panel(UiTheme.VOID_VIOLET, Color(0.068, 0.046, 0.115, 0.95), 14, 12))
	_left_content.add_child(box)

	var col := VBoxContainer.new()
	col.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_theme_constant_override("separation", 6)
	box.add_child(col)

	var head := ShopViews.make_label("TRAMPILLA CERRADA", 12, UiTheme.VOID_VIOLET)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(head)

	var sign_lbl := ShopViews.make_label(
		"«Derecho de admisión: solo clientela con al menos\nun jefe en el expediente. El de detrás de la cortina\nno atiende a principiantes ni acepta quejas.»\n— Bibb Tresbolsas (y Socio, desde el frasco)",
		8, UiTheme.TEXT_PARCHMENT
	)
	sign_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sign_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(sign_lbl)

	var hint := ShopViews.make_label("Derrota a tu primer jefe para abrir el Mercado bizarro.", 9, UiTheme.BRASS_BRIGHT)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	col.add_child(hint)

	_detail_name.text = "Mercado bizarro"
	_detail_name.add_theme_color_override("font_color", UiTheme.VOID_VIOLET)
	var desc := ShopViews.make_label(
		"Trastienda con tres ofertas que cambian cada 30 min:\n• Objetos exclusivos que no salen en botín\n• Cajas sorpresa con rareza oculta\n• Pactos: se paga con vida o con un Raro\n• Reforja de objetos Raros\n• Saldos sospechosos con pega clara",
		8, UiTheme.TEXT_MUTED
	)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_lines.add_child(desc)
	FolkPanelKit.skin(_action_btn, UiTheme.ButtonLevel.NORMAL, UiTheme.VOID_VIOLET, 6, 2)
	_action_btn.disabled = true
	_action_btn.text = "Cerrado (derrota 1 jefe)"


func _refresh_bizarre_detail(offers: Array[BizarreMarket.Offer]) -> void:
	FolkPanelKit.skin(_action_btn, UiTheme.ButtonLevel.IMPORTANT, UiTheme.VOID_VIOLET, 6, 2)
	if offers.is_empty():
		_detail_name.text = "Sin ofertas bizarras"
		_action_btn.disabled = true
		_action_btn.text = "Vacío"
		return

	var offer: BizarreMarket.Offer = offers[_bizarre_idx]
	_detail_name.text = offer.title
	_detail_name.add_theme_color_override("font_color",
		GameEnums.rarity_color(offer.item.rarity) if offer.item != null else UiTheme.VOID_VIOLET)

	var warnings: PackedStringArray = []
	if offer.item != null and offer.item.level_block(GameState.level) != "":
		warnings.append(offer.item.level_block(GameState.level))
	if offer.warning_text != "":
		warnings.append(offer.warning_text)
	if not warnings.is_empty():
		_warning_label.text = "\n".join(warnings)
		_warning_label.add_theme_color_override("font_color",
			ShopViews.COL_LEVEL_RED if offer.kind == BizarreMarket.Kind.CURSED_BARGAIN or (offer.item != null and offer.item.level_block(GameState.level) != "") else ShopViews.COL_WARN)
		_warning_label.visible = true

	if offer.condition_text != "":
		var cond := ShopViews.make_label(offer.condition_text, 8, UiTheme.TEXT_PARCHMENT)
		cond.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cond.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_detail_lines.add_child(cond)

	var needs_rare: bool = offer.needs_rare() and not offer.sold
	var rare_slots: Array[int] = BizarreMarket.rare_slots_for(offer)
	if needs_rare:
		_build_rare_selector(rare_slots)

	if offer.item != null:
		_detail_lines.add_child(UiTheme.make_divider(Color(0.70, 0.42, 1.0, 0.32)))
		ShopViews.append_item_card(_detail_lines, offer.item)
	elif offer.kind == BizarreMarket.Kind.MYSTERY_BOX:
		var base: ItemData = ItemDatabase.get_item_data(offer.box_base_id)
		if base != null:
			_detail_lines.add_child(UiTheme.make_divider(Color(0.70, 0.42, 1.0, 0.32)))
			var info: String = "Base: %s (%s)" % [base.display_name, GameEnums.slot_name(base.equip_slot)]
			if base.base_max_damage > 0.0:
				var hit: Vector2 = ItemScaling.damage_range(base, GameState.level)
				info += "\nDaño base: %d-%d · Vel. %.2f" % [int(hit.x), int(hit.y), base.base_attack_speed]
			elif base.base_armor > 0.0:
				info += "\nArmadura base: %d" % int(ItemScaling.armor(base, GameState.level))
			var blbl := ShopViews.make_label(info, 8, UiTheme.ARCANE_BLUE)
			blbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_detail_lines.add_child(blbl)
	elif offer.kind == BizarreMarket.Kind.REFORGE and needs_rare and not rare_slots.is_empty():
		var chosen: ItemInstance = GameState.inventory.get_item(rare_slots[_rare_pick_idx])
		if chosen != null:
			_detail_lines.add_child(UiTheme.make_divider(Color(0.26, 0.96, 0.90, 0.35)))
			var h := ShopViews.make_label("Afijos actuales de %s:" % chosen.display_name, 8, GameEnums.rarity_color(chosen.rarity))
			h.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_detail_lines.add_child(h)
			ShopViews.append_item_lines(_detail_lines, chosen)

	_action_btn.disabled = offer.sold or (needs_rare and rare_slots.is_empty())
	if offer.sold:
		_action_btn.text = "Agotado"
	elif needs_rare and rare_slots.is_empty():
		_action_btn.text = "Necesitas 1 Raro de nivel %d o más" % BizarreMarket.barter_min_level() if offer.is_barter() else "Necesitas 1 Raro en mochila"
	else:
		var missing: String = _missing(offer.price)
		match offer.kind:
			BizarreMarket.Kind.EXCLUSIVE:
				_action_btn.text = "Comprar  ◆ %d%s" % [offer.price, missing]
			BizarreMarket.Kind.MYSTERY_BOX:
				_action_btn.text = "Abrir caja  ◆ %d%s" % [offer.price, missing]
			BizarreMarket.Kind.PACT:
				_action_btn.text = "Firmar pacto (-25% Vida)" if offer.pact_mode == "hp" else "Entregar Raro y ◆ %d%s" % [offer.price, missing]
			BizarreMarket.Kind.REFORGE:
				_action_btn.text = "Reforjar  ◆ %d%s" % [offer.price, missing]
			BizarreMarket.Kind.CURSED_BARGAIN:
				_action_btn.text = "Aceptar pega  ◆ %d%s" % [offer.price, missing]


func _build_rare_selector(rare_slots: Array[int]) -> void:
	_selector_bar.visible = true
	if rare_slots.is_empty():
		var none := ShopViews.make_label("Ningún Raro de la mochila sirve", 8, ShopViews.COL_WARN)
		none.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		none.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_selector_bar.add_child(none)
		return
	_rare_pick_idx = clampi(_rare_pick_idx, 0, rare_slots.size() - 1)
	var chosen: ItemInstance = GameState.inventory.get_item(rare_slots[_rare_pick_idx])

	var prev := Button.new()
	prev.text = "◄"
	prev.custom_minimum_size = Vector2(20.0, 18.0)
	prev.add_theme_font_size_override("font_size", 8)
	UiTheme.skin_button(prev, UiTheme.ButtonLevel.QUIET, UiTheme.BRASS_BORDER, 2, 0)
	prev.disabled = rare_slots.size() <= 1
	prev.pressed.connect(func() -> void:
		_rare_pick_idx = posmod(_rare_pick_idx - 1, rare_slots.size())
		SoundManager.play_sfx("ui_click")
		refresh.call_deferred()
	)
	_selector_bar.add_child(prev)

	var lbl := ShopViews.make_label("%d/%d %s" % [_rare_pick_idx + 1, rare_slots.size(), chosen.display_name], 8, GameEnums.rarity_color(chosen.rarity))
	lbl.clip_text = true
	lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_selector_bar.add_child(lbl)

	var nxt := Button.new()
	nxt.text = "►"
	nxt.custom_minimum_size = Vector2(20.0, 18.0)
	nxt.add_theme_font_size_override("font_size", 8)
	UiTheme.skin_button(nxt, UiTheme.ButtonLevel.QUIET, UiTheme.BRASS_BORDER, 2, 0)
	nxt.disabled = rare_slots.size() <= 1
	nxt.pressed.connect(func() -> void:
		_rare_pick_idx = posmod(_rare_pick_idx + 1, rare_slots.size())
		SoundManager.play_sfx("ui_click")
		refresh.call_deferred()
	)
	_selector_bar.add_child(nxt)


func _on_bizarre_card_input(event: InputEvent, idx: int) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if idx != _bizarre_idx:
		SoundManager.play_sfx("ui_click")
		_bizarre_idx = idx
		_rare_pick_idx = 0
		_reset_status()
	refresh.call_deferred()


# ---------------------------------------------------------------- Acción principal

func _on_action_pressed() -> void:
	match _tab:
		Tab.BUY:
			_do_buy()
		Tab.SELL:
			if _sell_sub_buyback:
				_do_buyback()
			else:
				_do_sell()
		Tab.BIZARRE:
			_do_bizarre_buy()


func _do_buy() -> void:
	var offers: Array[MerchantStock.Offer] = GameState.merchant.offers # sin renovar: buy() avisa si cambiaron
	if _buy_cursor < 0 or _buy_cursor >= _buy_order.size():
		return
	var real_idx: int = _buy_order[_buy_cursor]
	var offer: MerchantStock.Offer = offers[real_idx]
	var res: Dictionary = GameState.merchant.buy(real_idx)
	var ok: bool = bool(res["ok"])
	SoundManager.play_sfx("shop_buy" if ok else "shop_deny")
	_speech.say(NpcDialogue.shop_reaction(ok, offer))
	_set_status(str(res["message"]), ShopViews.COL_GOOD if ok else ShopViews.COL_LEVEL_RED)


func _do_sell() -> void:
	var item: ItemInstance = GameState.inventory.get_item(_sell_slot)
	if item == null:
		return
	if MerchantStock.sell_unit_price(item) <= 0:
		SoundManager.play_sfx("shop_deny")
		_speech.say(NpcDialogue.sell_reaction(false, false, true))
		_set_status("Bibb no quiere ese objeto", ShopViews.COL_LEVEL_RED)
		return
	if item.rarity >= GameEnums.ItemRarity.RARE and _confirm_sell_slot != _sell_slot:
		_confirm_sell_slot = _sell_slot
		_confirm_bulk = false
		SoundManager.play_sfx("ui_click")
		_set_status("Es %s: pulsa otra vez para confirmar" % GameEnums.rarity_name(item.rarity), ShopViews.COL_WARN)
		refresh.call_deferred()
		return
	_confirm_sell_slot = -1
	var res: Dictionary = GameState.merchant.sell(_sell_slot, _sell_qty)
	var ok: bool = bool(res["ok"])
	SoundManager.play_sfx("shop_buy" if ok else "shop_deny")
	_speech.say(NpcDialogue.sell_reaction(ok, false, bool(res.get("unwanted", false))))
	_set_status(str(res["message"]), ShopViews.COL_GOOD if ok else ShopViews.COL_LEVEL_RED)
	_sync_sell_qty()


func _do_buyback() -> void:
	var res: Dictionary = GameState.merchant.buyback_item(_buyback_idx)
	var ok: bool = bool(res["ok"])
	SoundManager.play_sfx("shop_buy" if ok else "shop_deny")
	_speech.say(NpcDialogue.buyback_reaction(ok, bool(res.get("poor", false))))
	_set_status(str(res["message"]), ShopViews.COL_GOOD if ok else ShopViews.COL_LEVEL_RED)


func _do_bizarre_buy() -> void:
	if not BizarreMarket.is_unlocked():
		SoundManager.play_sfx("shop_deny")
		_speech.say(NpcDialogue.market_reaction(false, true))
		return
	var offers: Array[BizarreMarket.Offer] = GameState.bizarre_market.offers
	if _bizarre_idx < 0 or _bizarre_idx >= offers.size():
		return
	var offer: BizarreMarket.Offer = offers[_bizarre_idx]
	var target_slot: int = -1
	var rares: Array[int] = BizarreMarket.rare_slots_for(offer)
	if not rares.is_empty():
		target_slot = rares[clampi(_rare_pick_idx, 0, rares.size() - 1)]
	var res: Dictionary = GameState.bizarre_market.buy(_bizarre_idx, target_slot)
	var ok: bool = bool(res["ok"])
	SoundManager.play_sfx("emerald_chime" if ok else "shop_deny")
	_speech.say(NpcDialogue.market_reaction(ok, bool(res.get("locked", false)), bool(res.get("poor", false)), offer.sold and not ok))
	_set_status(str(res["message"]), ShopViews.COL_GOOD if ok else ShopViews.COL_LEVEL_RED)


# ---------------------------------------------------------------- Teclado y ayudas

func _input(event: InputEvent) -> void:
	if not visible:
		return
	var key: InputEventKey = event as InputEventKey
	if key == null or not key.pressed or key.echo:
		return
	match key.keycode:
		KEY_1:
			set_tab(Tab.BUY)
			get_viewport().set_input_as_handled()
		KEY_2:
			set_tab(Tab.SELL)
			get_viewport().set_input_as_handled()
		KEY_3:
			set_tab(Tab.BIZARRE)
			get_viewport().set_input_as_handled()
		KEY_TAB:
			var step: int = -1 if key.shift_pressed else 1
			set_tab(posmod(_tab + step, 3))
			get_viewport().set_input_as_handled()
		KEY_LEFT, KEY_A:
			_move_cursor(-1, 0)
			get_viewport().set_input_as_handled()
		KEY_RIGHT, KEY_D:
			_move_cursor(1, 0)
			get_viewport().set_input_as_handled()
		KEY_UP, KEY_W:
			_move_cursor(0, -1)
			get_viewport().set_input_as_handled()
		KEY_DOWN, KEY_S:
			_move_cursor(0, 1)
			get_viewport().set_input_as_handled()
		KEY_ENTER, KEY_KP_ENTER, KEY_SPACE:
			if not _action_btn.disabled:
				_on_action_pressed()
			get_viewport().set_input_as_handled()
		KEY_Q:
			_step_aux(-1)
			get_viewport().set_input_as_handled()
		KEY_E:
			_step_aux(1)
			get_viewport().set_input_as_handled()
		KEY_R:
			if _tab == Tab.SELL:
				_sell_sub_buyback = not _sell_sub_buyback
				_clear_confirmations()
				SoundManager.play_sfx("ui_click")
				refresh()
				get_viewport().set_input_as_handled()


func _move_cursor(dx: int, dy: int) -> void:
	var changed: bool = false
	match _tab:
		Tab.BUY:
			if not _buy_order.is_empty():
				var next: int = clampi(_buy_cursor + dx + dy * BUY_COLS, 0, _buy_order.size() - 1)
				changed = next != _buy_cursor
				_buy_cursor = next
		Tab.SELL:
			if _sell_sub_buyback:
				var count: int = GameState.merchant.get_buyback().size()
				if count > 0:
					var next: int = clampi(_buyback_idx + dx + dy * BUYBACK_COLS, 0, count - 1)
					changed = next != _buyback_idx
					_buyback_idx = next
			else:
				var next: int = clampi(_sell_slot + dx + dy * SELL_COLS, 0, Inventory.CAPACITY - 1)
				changed = next != _sell_slot
				_sell_slot = next
				_sell_qty = 1
		Tab.BIZARRE:
			if BizarreMarket.is_unlocked():
				var count: int = GameState.bizarre_market.get_offers().size()
				if count > 0:
					var next: int = clampi(_bizarre_idx + dy + dx, 0, count - 1)
					changed = next != _bizarre_idx
					_bizarre_idx = next
					if changed:
						_rare_pick_idx = 0
	if changed:
		SoundManager.play_sfx("ui_click")
		_clear_confirmations()
		_reset_status()
		refresh()


func _step_aux(delta: int) -> void:
	if _tab == Tab.SELL and not _sell_sub_buyback:
		var it: ItemInstance = GameState.inventory.get_item(_sell_slot)
		if it != null and it.is_stackable() and it.quantity > 1:
			_sell_qty = clampi(_sell_qty + delta, 1, it.quantity)
			SoundManager.play_sfx("ui_click")
			refresh()
	elif _tab == Tab.BIZARRE and BizarreMarket.is_unlocked():
		var offers: Array[BizarreMarket.Offer] = GameState.bizarre_market.get_offers()
		var rares: Array[int] = BizarreMarket.rare_slots_for(offers[clampi(_bizarre_idx, 0, offers.size() - 1)])
		if rares.size() > 1:
			_rare_pick_idx = posmod(_rare_pick_idx + delta, rares.size())
			SoundManager.play_sfx("ui_click")
			refresh()


func _reset_status() -> void:
	match _tab:
		Tab.BUY:
			_set_status("Renueva al subir nivel, caer un jefe o salir de expedición", UiTheme.TEXT_MUTED)
		Tab.SELL:
			_set_status("Raros/únicos piden confirmación · Recompra hasta salir", UiTheme.TEXT_MUTED)
		Tab.BIZARRE:
			_set_status("Cambian cada %d min de juego · Suben con tu nivel" % int(BizarreMarket.RESTOCK / 60.0), UiTheme.TEXT_MUTED)


func _set_status(text: String, color: Color) -> void:
	_status_label.text = text
	_status_label.add_theme_color_override("font_color", color)


func _show_item_tooltip(item: ItemInstance) -> void:
	if tooltip_ref == null or item == null or not visible:
		return
	tooltip_ref.show_item(item, get_global_mouse_position())


func _hide_tooltip() -> void:
	if tooltip_ref != null:
		tooltip_ref.hide_tooltip()


static func _clear_children(node: Node) -> void:
	for child: Node in node.get_children():
		node.remove_child(child)
		child.queue_free()
