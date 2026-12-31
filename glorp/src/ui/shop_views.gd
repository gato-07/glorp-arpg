class_name ShopViews
extends RefCounted
## Constructores de celdas, tarjetas y líneas de detalle para ShopPanel.

const BUY_CELL := Vector2(52.0, 46.0)
const SELL_CELL := Vector2(40.0, 29.0)
const BUYBACK_CARD := Vector2(165.0, 36.0)
## Tres por pantalla: llenan justo el alto de la lista.
const BIZARRE_CARD := Vector2(334.0, 57.0)

const DETAIL_WIDTH: float = 202.0

const COL_LEVEL_RED := Color("#FF6B78")
const COL_GOOD := Color("#8CE8C4")
const COL_WARN := Color("#FFAD66")


static func make_label(text: String, font_size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl


static func make_outlined_badge(text: String, font_size: int, color: Color) -> Label:
	var lbl := make_label(text, font_size, color)
	lbl.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.04, 0.96))
	lbl.add_theme_constant_override("outline_size", 2)
	return lbl


## Flechita verde si le mejora.
static func add_mark(cell: Control, item: ItemInstance) -> void:
	if ItemVerdict.of(item).kind == ItemVerdict.Kind.BETTER:
		ItemVerdict.make_mark(cell).visible = true


static func make_buy_cell(
	offer: MerchantStock.Offer,
	selected: bool,
	on_input: Callable,
	on_hover: Callable,
	on_exit: Callable
) -> Panel:
	var item: ItemInstance = offer.item
	var blocked: bool = item != null and item.level_block(GameState.level) != ""
	var affordable: bool = GameState.shards >= offer.price
	var rarity_col: Color = GameEnums.rarity_color(item.rarity) if item != null else UiTheme.BRASS_BORDER
	var border: Color = rarity_col
	if blocked and not offer.sold:
		border = COL_LEVEL_RED
	elif offer.bargain and not offer.sold and not selected:
		border = UiTheme.BRASS_BRIGHT
	elif not selected:
		border = Color(rarity_col, 0.45)

	var bg: Color = Color(0.14, 0.12, 0.20, 0.98) if selected else Color(0.055, 0.060, 0.098, 0.95)
	if blocked and not offer.sold:
		bg = bg.lerp(Color(0.28, 0.06, 0.08, 0.96), 0.35)
	elif offer.bargain and not offer.sold:
		bg = bg.lerp(Color(0.20, 0.15, 0.05, 0.96), 0.28)

	var cell := Panel.new()
	cell.custom_minimum_size = BUY_CELL
	cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	cell.add_theme_stylebox_override("panel", UiTheme.make_slot_style(border, bg, 2 if selected else 1))
	cell.gui_input.connect(on_input)
	cell.mouse_entered.connect(on_hover)
	cell.mouse_exited.connect(on_exit)

	if item != null:
		var icon := TextureRect.new()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.texture = PixelArtFactory.get_instance_icon(item)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(10.0, 2.0)
		icon.size = Vector2(32.0, 32.0)
		icon.modulate = Color(0.4, 0.4, 0.45, 0.45) if offer.sold else Color.WHITE
		cell.add_child(icon)

	if not offer.sold:
		add_mark(cell, item)
	if offer.bargain and not offer.sold:
		var tag := make_outlined_badge("-35%", 7, UiTheme.AETHER_GOLD)
		tag.position = Vector2(2.0, 0.0)
		cell.add_child(tag)
	elif offer.unlimited:
		var inf := make_outlined_badge("∞", 8, UiTheme.TESLA_CYAN)
		inf.position = Vector2(3.0, -1.0)
		cell.add_child(inf)

	if blocked and not offer.sold:
		var req := make_outlined_badge("N%d" % item.required_level(), 7, COL_LEVEL_RED)
		req.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		req.clip_text = true
		req.position = Vector2(26.0, 0.0)
		req.size = Vector2(24.0, 10.0)
		cell.add_child(req)

	var price_col: Color = UiTheme.TEXT_MUTED if offer.sold else (
		UiTheme.AETHER_GOLD if (offer.bargain and affordable) else (UiTheme.TESLA_CYAN if affordable else COL_LEVEL_RED))
	var price := make_label("Vendido" if offer.sold else "◆%d" % offer.price, 8, price_col)
	price.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	price.clip_text = true
	price.position = Vector2(0.0, 34.0)
	price.size = Vector2(BUY_CELL.x, 11.0)
	cell.add_child(price)
	return cell


static func make_sell_cell(
	slot_idx: int,
	item: ItemInstance,
	selected: bool,
	on_input: Callable,
	on_hover: Callable,
	on_exit: Callable
) -> Panel:
	var is_belt: bool = slot_idx < 4
	var blocked: bool = item != null and item.level_block(GameState.level) != ""
	var price: int = MerchantStock.sell_price(item) if item != null else 0
	var border: Color = Color("#2c6f73") if is_belt else Color(0.26, 0.28, 0.36, 0.72)
	var bg := Color(0.044, 0.050, 0.082, 0.94)
	if item != null:
		var rcol: Color = GameEnums.rarity_color(item.rarity)
		border = COL_LEVEL_RED if blocked else (rcol if selected else Color(rcol, 0.55))
		bg = Color(0.082, 0.092, 0.140, 0.96)
		if item.rarity != GameEnums.ItemRarity.COMMON:
			bg = bg.lerp(rcol, 0.10)
		if blocked:
			bg = bg.lerp(Color(0.28, 0.06, 0.08, 0.96), 0.30)
	if selected:
		border = UiTheme.BRASS_BRIGHT
		bg = bg.lightened(0.12)

	var cell := Panel.new()
	cell.custom_minimum_size = SELL_CELL
	cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if item != null else Control.CURSOR_ARROW
	cell.add_theme_stylebox_override("panel", UiTheme.make_slot_style(border, bg, 2 if selected else 1))
	cell.gui_input.connect(on_input)
	cell.mouse_entered.connect(on_hover)
	cell.mouse_exited.connect(on_exit)

	if is_belt:
		var btag := make_outlined_badge(str(slot_idx + 1), 7, Color(0.26, 0.96, 0.90, 0.85))
		btag.position = Vector2(2.0, -1.0)
		cell.add_child(btag)

	if item != null:
		var icon := TextureRect.new()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.texture = PixelArtFactory.get_instance_icon(item)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(12.0, 2.0)
		icon.size = Vector2(16.0, 16.0)
		icon.modulate = Color(0.6, 0.6, 0.65, 0.65) if price <= 0 else Color.WHITE
		cell.add_child(icon)

		if item.quantity > 1:
			var qty := make_outlined_badge(str(item.quantity), 7, UiTheme.TEXT_PARCHMENT)
			qty.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			qty.position = Vector2(19.0, -1.0)
			qty.size = Vector2(19.0, 10.0)
			cell.add_child(qty)
		elif blocked:
			var req := make_outlined_badge("N%d" % item.required_level(), 7, COL_LEVEL_RED)
			req.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			req.clip_text = true
			req.position = Vector2(17.0, -1.0)
			req.size = Vector2(21.0, 10.0)
			cell.add_child(req)

		add_mark(cell, item)
		var pcol: Color = UiTheme.AETHER_GOLD if price > 0 else UiTheme.TEXT_MUTED
		var plbl := make_label("◆%d" % price if price > 0 else "—", 8, pcol)
		plbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		plbl.clip_text = true
		plbl.position = Vector2(0.0, 17.0)
		plbl.size = Vector2(SELL_CELL.x, 11.0)
		cell.add_child(plbl)
	return cell


static func make_buyback_card(
	entry: MerchantStock.BuybackEntry,
	selected: bool,
	on_input: Callable,
	on_hover: Callable,
	on_exit: Callable
) -> Panel:
	var item: ItemInstance = entry.item
	var blocked: bool = item != null and item.level_block(GameState.level) != ""
	var affordable: bool = GameState.shards >= entry.price
	var rcol: Color = GameEnums.rarity_color(item.rarity) if item != null else UiTheme.BRASS_BORDER
	var border: Color = UiTheme.BRASS_BRIGHT if selected else (COL_LEVEL_RED if blocked else Color(rcol, 0.55))
	var bg: Color = Color(0.13, 0.12, 0.19, 0.98) if selected else Color(0.055, 0.062, 0.098, 0.95)

	var card := Panel.new()
	card.custom_minimum_size = BUYBACK_CARD
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.add_theme_stylebox_override("panel", UiTheme.make_slot_style(border, bg, 2 if selected else 1))
	card.gui_input.connect(on_input)
	card.mouse_entered.connect(on_hover)
	card.mouse_exited.connect(on_exit)

	if item != null:
		var icon := TextureRect.new()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.texture = PixelArtFactory.get_instance_icon(item)
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(6.0, 10.0)
		icon.size = Vector2(16.0, 16.0)
		card.add_child(icon)

		add_mark(card, item)
		var title_txt: String = item.display_name + (" ×%d" % item.quantity if item.quantity > 1 else "")
		var name_lbl := make_label(title_txt, 8, rcol)
		name_lbl.clip_text = true
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		name_lbl.position = Vector2(26.0, 4.0)
		name_lbl.size = Vector2(129.0, 13.0)
		card.add_child(name_lbl)

		var sub_txt: String = "Nv.%d requerida" % item.required_level() if blocked else GameEnums.rarity_name(item.rarity)
		var sub_lbl := make_label(sub_txt, 7, COL_LEVEL_RED if blocked else UiTheme.TEXT_MUTED)
		sub_lbl.clip_text = true
		sub_lbl.position = Vector2(26.0, 19.0)
		sub_lbl.size = Vector2(82.0, 12.0)
		card.add_child(sub_lbl)

		var price_lbl := make_label("◆%d" % entry.price, 8, UiTheme.TESLA_CYAN if affordable else COL_LEVEL_RED)
		price_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		price_lbl.position = Vector2(110.0, 18.0)
		price_lbl.size = Vector2(49.0, 13.0)
		card.add_child(price_lbl)
	return card


static func make_bizarre_card(
	offer: BizarreMarket.Offer,
	selected: bool,
	on_input: Callable,
	on_hover: Callable,
	on_exit: Callable
) -> Panel:
	var blocked: bool = offer.item != null and offer.item.level_block(GameState.level) != ""
	var accent: Color = _bizarre_accent(offer)
	var border: Color = UiTheme.BRASS_BRIGHT if selected else (COL_LEVEL_RED if (blocked and not offer.sold) else Color(accent, 0.58))
	var bg: Color = Color(0.13, 0.09, 0.20, 0.98) if selected else Color(0.058, 0.048, 0.098, 0.96)
	if offer.sold:
		bg = Color(0.045, 0.045, 0.065, 0.85)
		border = Color(0.28, 0.26, 0.34, 0.6)

	var card := Panel.new()
	card.custom_minimum_size = BIZARRE_CARD
	card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	card.add_theme_stylebox_override("panel", UiTheme.make_slot_style(border, bg, 2 if selected else 1))
	card.gui_input.connect(on_input)
	card.mouse_entered.connect(on_hover)
	card.mouse_exited.connect(on_exit)

	var icon := TextureRect.new()
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	icon.texture = _bizarre_icon(offer)
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	icon.position = Vector2(9.0, 12.0)
	icon.size = Vector2(32.0, 32.0)
	icon.modulate = Color(0.42, 0.42, 0.48, 0.5) if offer.sold else Color.WHITE
	card.add_child(icon)

	if not offer.sold:
		add_mark(card, offer.item)
	var name_col: Color = UiTheme.TEXT_MUTED if offer.sold else (
		GameEnums.rarity_color(offer.item.rarity) if offer.item != null else accent)
	var name_lbl := make_label(offer.title, 10, name_col)
	name_lbl.clip_text = true
	name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	name_lbl.position = Vector2(50.0, 5.0)
	name_lbl.size = Vector2(196.0, 15.0)
	card.add_child(name_lbl)

	var tag_txt: String = offer.tag
	if blocked and not offer.sold:
		tag_txt += " · Nv.%d" % offer.item.required_level()
	var tag_lbl := make_label(tag_txt, 8, COL_LEVEL_RED if (blocked and not offer.sold) else Color(accent, 0.86))
	tag_lbl.clip_text = true
	tag_lbl.position = Vector2(50.0, 21.0)
	tag_lbl.size = Vector2(174.0, 13.0)
	card.add_child(tag_lbl)

	var blurb_lbl := make_label(offer.blurb, 8, UiTheme.TEXT_MUTED)
	blurb_lbl.clip_text = true
	blurb_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	blurb_lbl.position = Vector2(50.0, 36.0)
	blurb_lbl.size = Vector2(276.0, 13.0)
	card.add_child(blurb_lbl)

	var cost_txt: String = _bizarre_cost_badge(offer)
	var cost_col: Color = UiTheme.TEXT_MUTED if offer.sold else _bizarre_cost_color(offer)
	var cost_lbl := make_label(cost_txt, 10, cost_col)
	cost_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	cost_lbl.clip_text = true
	cost_lbl.position = Vector2(248.0, 5.0)
	cost_lbl.size = Vector2(78.0, 15.0)
	card.add_child(cost_lbl)

	# Debajo del precio: lo que falta, o lo que pide además de Esquirlas
	var short: int = offer.price - GameState.shards
	var extra: String = "" if offer.sold else ("Faltan %d" % short if short > 0 else ("y 1 Raro" if offer.is_barter() else ""))
	if extra != "":
		var extra_lbl := make_label(extra, 8, COL_LEVEL_RED if short > 0 else COL_WARN)
		extra_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		extra_lbl.position = Vector2(226.0, 21.0)
		extra_lbl.size = Vector2(100.0, 13.0)
		card.add_child(extra_lbl)
	return card


static func _bizarre_accent(offer: BizarreMarket.Offer) -> Color:
	match offer.kind:
		BizarreMarket.Kind.EXCLUSIVE:
			return Color("#FF9B42")
		BizarreMarket.Kind.MYSTERY_BOX:
			return UiTheme.VOID_VIOLET
		BizarreMarket.Kind.PACT:
			return Color("#E8749A")
		BizarreMarket.Kind.REFORGE:
			return UiTheme.TESLA_CYAN
		BizarreMarket.Kind.CURSED_BARGAIN:
			return UiTheme.BRASS_BRIGHT
	return UiTheme.VOID_VIOLET


static func _bizarre_icon(offer: BizarreMarket.Offer) -> Texture2D:
	if offer.item != null:
		return PixelArtFactory.get_instance_icon(offer.item)
	if offer.kind == BizarreMarket.Kind.MYSTERY_BOX:
		var base: ItemData = ItemDatabase.get_item_data(offer.box_base_id)
		if base != null:
			return PixelArtFactory.get_item_icon(base.icon_id)
	if offer.kind == BizarreMarket.Kind.REFORGE:
		return PixelArtFactory.get_item_icon("fate_dice")
	return PixelArtFactory.get_item_icon("skull_candle")


static func _bizarre_cost_badge(offer: BizarreMarket.Offer) -> String:
	if offer.sold:
		return "Agotado"
	if offer.kind == BizarreMarket.Kind.PACT and not offer.is_barter():
		return "-25% Vida"
	return "◆ %d" % offer.price


static func _bizarre_cost_color(offer: BizarreMarket.Offer) -> Color:
	if offer.kind == BizarreMarket.Kind.PACT and not offer.is_barter():
		return COL_WARN
	return UiTheme.TESLA_CYAN if GameState.shards >= offer.price else COL_LEVEL_RED


## Ficha resumida, sin el nombre (ya está encima); con Alt, entera y con la comparación.
static func append_item_card(box: VBoxContainer, item: ItemInstance) -> void:
	if item == null or item.base_data == null:
		return
	var card := ItemCard.new()
	card.show_name = false
	card.width = DETAIL_WIDTH
	box.add_child(card)
	card.show_item(item)


## Todas las cifras de la pieza: la reforja necesita ver lo que se pierde.
static func append_item_lines(box: VBoxContainer, item: ItemInstance) -> void:
	for line: String in item.get_tooltip_lines():
		var col: Color = UiTheme.TEXT_PARCHMENT
		if line.begins_with("+"):
			col = COL_GOOD
		elif line.begins_with("-"):
			col = COL_LEVEL_RED
		elif line.begins_with("★"):
			col = UiTheme.BRASS_BRIGHT
		elif line == item.base_data.description:
			col = UiTheme.TEXT_MUTED
		var lbl := make_label(line, 8, col)
		lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(lbl)
