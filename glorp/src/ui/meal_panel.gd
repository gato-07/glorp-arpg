class_name MealPanel
extends PanelContainer
## La carta de Moraga: despensa por nivel, mesa de mezcla en vivo y platos de la carta.
## Emite `ordered(dish)` al pedir y `closed()` al salir sin pedir.

signal ordered(dish: Dictionary)
signal closed()

const PANEL_SIZE: Vector2 = Vector2(548.0, 266.0)
const PANTRY_COLS: int = 6
const PANTRY_CELL: Vector2 = Vector2(28.0, 28.0)
const SLOT_SIZE: Vector2 = Vector2(32.0, 32.0)
const LEFT_WIDTH: float = 186.0
const MID_WIDTH: float = 180.0
const RIGHT_WIDTH: float = 152.0

const SUB_BG: Color = Color(0.058, 0.064, 0.062, 0.94)
const CELL_BG: Color = Color(0.055, 0.062, 0.064, 0.95)
const CELL_BG_PICKED: Color = Color(0.118, 0.140, 0.106, 0.98)
const CELL_BG_LOCKED: Color = Color(0.042, 0.046, 0.054, 0.92)
const FOCUS_COLOR: Color = UiTheme.TESLA_CYAN
const BONUS_COLOR: Color = Color("#8CE8C4")
const WARN_COLOR: Color = Color("#FFD982")
const PRICE_COLOR: Color = Color("#7FE8F0")
const POOR_COLOR: Color = Color("#FF8A94")

enum FocusZone { PANTRY, SLOTS, ACTIONS, RECIPES }
enum InspectKind { NONE, INGREDIENT, RECIPE }

static var _silhouette_cache: Dictionary = {}

var _picked: Array[String] = []
var _focus_zone: int = FocusZone.PANTRY
var _focus_idx: int = 0
var _hover_kind: int = InspectKind.NONE
var _hover_idx: int = -1

# Cabecera y despensa
var _level_label: Label
var _purse_label: Label
var _pantry_cells: Array[Dictionary] = []
var _info_name: Label
var _info_tag: Label
var _info_text: Label
var _info_bonuses: Label
var _speech: NpcSpeechStrip

# Mesa de mezcla y vista previa
var _mix_count_lbl: Label
var _slot_cells: Array[Dictionary] = []
var _dish_icon: TextureRect
var _dish_name_lbl: Label
var _dish_meta_lbl: Label
var _price_lbl: Label
var _dish_text_lbl: Label
var _bonus_scroll: ScrollContainer
var _bonus_grid: GridContainer
var _replace_bar: PanelContainer
var _replace_lbl: Label
var _clear_btn: Button
var _order_btn: Button

# Platos de la carta
var _recipe_count_lbl: Label
var _recipe_scroll: ScrollContainer
var _recipe_rows: Array[Dictionary] = []


func _ready() -> void:
	visible = false
	custom_minimum_size = PANEL_SIZE
	size = PANEL_SIZE
	var accent: Color = NpcSpeechStrip.accent(NpcDialogue.COOK)
	FolkPanelKit.frame(self, accent, 8, 6)
	UiTheme.attach_corner_rivets(self, UiTheme.BRASS_BRIGHT, accent)
	_build()
	if not EventBus.player_level_changed.is_connected(_on_level_changed):
		EventBus.player_level_changed.connect(_on_level_changed)
	if not EventBus.shards_changed.is_connected(_on_shards_changed):
		EventBus.shards_changed.connect(_on_shards_changed)
	refresh()


func _exit_tree() -> void:
	if EventBus.player_level_changed.is_connected(_on_level_changed):
		EventBus.player_level_changed.disconnect(_on_level_changed)
	if EventBus.shards_changed.is_connected(_on_shards_changed):
		EventBus.shards_changed.disconnect(_on_shards_changed)


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and is_node_ready():
		if visible:
			_on_became_visible()
		elif _speech != null:
			_speech.hush()


func open_panel() -> void:
	if visible:
		_on_became_visible()
	else:
		visible = true


func close_panel() -> void:
	if not visible:
		return
	visible = false
	_speech.hush()
	closed.emit()


func _on_became_visible() -> void:
	_picked.clear()
	_focus_zone = FocusZone.PANTRY
	_focus_idx = 0
	_hover_kind = InspectKind.NONE
	_hover_idx = -1
	size = PANEL_SIZE
	if _recipe_scroll != null:
		_recipe_scroll.scroll_vertical = 0
	refresh()
	var moment: String = "full" if _active_meal_name() != "" else "open"
	_speech.say(NpcDialogue.pick(NpcDialogue.COOK, moment))


func _on_level_changed(_lvl: int, _xp: int, _next: int, _pts: int) -> void:
	if not visible:
		return
	# Conserva los ingredientes elegidos que siguen siendo válidos para el nivel actual.
	var valid: Array[String] = []
	for id: String in _picked:
		if MealCatalog.is_unlocked(id, GameState.level):
			valid.append(id)
	_picked = valid
	refresh()


func _on_shards_changed(_shards: int) -> void:
	if visible:
		refresh()


func get_picked() -> Array[String]:
	return _picked.duplicate()


# --- Construcción de la interfaz --------------------------------------------

func _label(text: String, font_size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.text = text
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl


func _build() -> void:
	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 4)
	add_child(root)

	# Cabecera
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	root.add_child(header)
	header.add_child(UiTheme.make_title("La carta de Moraga", 12))
	_level_label = _label("", 8, NpcSpeechStrip.accent(NpcDialogue.COOK))
	_level_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	header.add_child(_level_label)
	var purse := HBoxContainer.new()
	purse.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	purse.alignment = BoxContainer.ALIGNMENT_END
	purse.add_theme_constant_override("separation", 3)
	header.add_child(purse)
	var purse_icon := TextureRect.new()
	purse_icon.texture = PixelArtFactory.get_item_icon("shard")
	purse_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	purse_icon.custom_minimum_size = Vector2(12.0, 12.0)
	purse_icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	purse_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	purse_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	purse.add_child(purse_icon)
	_purse_label = _label("", 9, PRICE_COLOR)
	_purse_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	purse.add_child(_purse_label)
	var close_btn: Button = UiTheme.make_close_button()
	close_btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click")
		close_panel()
	)
	header.add_child(close_btn)
	root.add_child(FolkPanelKit.rule(NpcSpeechStrip.accent(NpcDialogue.COOK)))

	# Cuerpo en tres columnas: Despensa | Mezcla + Vista previa | Platos de la carta
	var body := HBoxContainer.new()
	body.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 3)
	root.add_child(body)

	_build_pantry_column(body)
	body.add_child(UiTheme.make_divider(Color(0.72, 0.57, 0.27, 0.30), true))
	_build_mix_column(body)
	body.add_child(UiTheme.make_divider(Color(0.72, 0.57, 0.27, 0.30), true))
	_build_recipes_column(body)


func _build_pantry_column(parent: HBoxContainer) -> void:
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(LEFT_WIDTH, 0.0)
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 3)
	parent.add_child(col)

	var hdr := HBoxContainer.new()
	col.add_child(hdr)
	var cap := _label("Despensa", 9, NpcSpeechStrip.accent(NpcDialogue.COOK))
	cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(cap)
	hdr.add_child(_label("WASD · E · Esc", 7, UiTheme.TEXT_MUTED))

	var grid := GridContainer.new()
	grid.columns = PANTRY_COLS
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	col.add_child(grid)

	for i: int in range(MealCatalog.INGREDIENTS.size()):
		var ing: Dictionary = MealCatalog.INGREDIENTS[i]
		var cell := Panel.new()
		cell.custom_minimum_size = PANTRY_CELL
		cell.clip_contents = true
		cell.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		cell.gui_input.connect(_on_pantry_input.bind(i))
		cell.mouse_entered.connect(_on_hover_enter.bind(InspectKind.INGREDIENT, i))
		cell.mouse_exited.connect(_on_hover_exit.bind(InspectKind.INGREDIENT, i))

		var icon := TextureRect.new()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(2.0, 2.0)
		icon.size = Vector2(24.0, 24.0)
		cell.add_child(icon)

		var badge_bg := ColorRect.new()
		badge_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		badge_bg.color = Color(0.05, 0.07, 0.06, 0.88)
		badge_bg.position = Vector2(16.0, 1.0)
		badge_bg.size = Vector2(11.0, 10.0)
		badge_bg.visible = false
		cell.add_child(badge_bg)

		var badge_lbl := _label("", 7, BONUS_COLOR)
		badge_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		badge_lbl.position = Vector2(16.0, 0.0)
		badge_lbl.size = Vector2(11.0, 11.0)
		badge_lbl.visible = false
		cell.add_child(badge_lbl)

		var lock_bg := ColorRect.new()
		lock_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lock_bg.color = Color(0.03, 0.04, 0.06, 0.84)
		lock_bg.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		lock_bg.offset_left = 1.0
		lock_bg.offset_right = -1.0
		lock_bg.offset_top = -11.0
		lock_bg.offset_bottom = -1.0
		lock_bg.visible = false
		cell.add_child(lock_bg)

		var lock_lbl := _label("Nv.%d" % int(ing["level"]), 7, Color("#C0C8DA"))
		lock_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lock_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		lock_lbl.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
		lock_lbl.offset_left = 1.0
		lock_lbl.offset_right = -1.0
		lock_lbl.offset_top = -12.0
		lock_lbl.offset_bottom = -1.0
		lock_lbl.visible = false
		cell.add_child(lock_lbl)

		grid.add_child(cell)
		_pantry_cells.append({
			"id": str(ing["id"]),
			"panel": cell,
			"icon": icon,
			"badge_bg": badge_bg,
			"badge_lbl": badge_lbl,
			"lock_bg": lock_bg,
			"lock_lbl": lock_lbl,
		})

	# Ficha al apuntar o enfocar un ingrediente (o plato)
	var info_card := PanelContainer.new()
	info_card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_card.clip_contents = true
	info_card.add_theme_stylebox_override("panel", UiTheme.make_sub_panel(UiTheme.BRASS_BORDER, SUB_BG, 5, 3))
	col.add_child(info_card)

	var info_wrap := Control.new()
	info_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_wrap.clip_contents = true
	info_card.add_child(info_wrap)

	var info_box := VBoxContainer.new()
	info_box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	info_box.add_theme_constant_override("separation", 1)
	info_wrap.add_child(info_box)

	var info_top := HBoxContainer.new()
	info_top.add_theme_constant_override("separation", 4)
	info_box.add_child(info_top)

	_info_name = _label("", 8, UiTheme.BRASS_BRIGHT)
	_info_name.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_info_name.clip_text = true
	_info_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	info_top.add_child(_info_name)

	_info_tag = _label("", 7, UiTheme.TEXT_MUTED)
	info_top.add_child(_info_tag)

	_info_text = _label("", 7, UiTheme.TEXT_MUTED)
	_info_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_text.add_theme_constant_override("line_spacing", -1)
	info_box.add_child(_info_text)

	_info_bonuses = _label("", 7, BONUS_COLOR)
	_info_bonuses.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_info_bonuses.add_theme_constant_override("line_spacing", -1)
	_info_bonuses.size_flags_vertical = Control.SIZE_EXPAND_FILL
	info_box.add_child(_info_bonuses)

	_speech = NpcSpeechStrip.new(NpcDialogue.COOK)
	_speech.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(_speech)


func _build_mix_column(parent: HBoxContainer) -> void:
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(MID_WIDTH, 0.0)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 4)
	parent.add_child(col)

	var hdr := HBoxContainer.new()
	col.add_child(hdr)
	var cap := _label("Mesa de mezcla", 9, UiTheme.BRASS_BRIGHT)
	cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(cap)
	_mix_count_lbl = _label("0/3", 8, UiTheme.TEXT_MUTED)
	hdr.add_child(_mix_count_lbl)

	# 3 huecos de mezcla
	var slots_row := HBoxContainer.new()
	slots_row.alignment = BoxContainer.ALIGNMENT_CENTER
	slots_row.add_theme_constant_override("separation", 5)
	col.add_child(slots_row)

	for i: int in range(MealCatalog.MAX_PICK):
		if i > 0:
			var plus := _label("+", 9, UiTheme.TEXT_MUTED)
			plus.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			slots_row.add_child(plus)
		var slot := Panel.new()
		slot.custom_minimum_size = SLOT_SIZE
		slot.clip_contents = true
		slot.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		slot.gui_input.connect(_on_slot_input.bind(i))

		var icon := TextureRect.new()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		icon.position = Vector2(4.0, 4.0)
		icon.size = Vector2(24.0, 24.0)
		slot.add_child(icon)

		var empty_lbl := _label("·", 10, Color(0.42, 0.46, 0.54, 0.7))
		empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		empty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		empty_lbl.size = SLOT_SIZE
		slot.add_child(empty_lbl)

		slots_row.add_child(slot)
		_slot_cells.append({"panel": slot, "icon": icon, "empty": empty_lbl})

	# Vista previa en vivo del plato
	var preview := PanelContainer.new()
	preview.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	preview.size_flags_vertical = Control.SIZE_EXPAND_FILL
	preview.clip_contents = true
	preview.add_theme_stylebox_override("panel", UiTheme.make_sub_panel(UiTheme.BRASS_BORDER, SUB_BG, 6, 4))
	col.add_child(preview)

	var prev_box := VBoxContainer.new()
	prev_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	prev_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	prev_box.add_theme_constant_override("separation", 3)
	preview.add_child(prev_box)

	var dish_top := HBoxContainer.new()
	dish_top.add_theme_constant_override("separation", 6)
	prev_box.add_child(dish_top)

	var dish_well := PanelContainer.new()
	dish_well.custom_minimum_size = Vector2(36.0, 36.0)
	dish_well.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dish_well.add_theme_stylebox_override("panel", FolkPanelKit.row_box(UiTheme.BRASS_DARK, Color(0.036, 0.040, 0.044), false, 2, 2))
	dish_top.add_child(dish_well)

	_dish_icon = TextureRect.new()
	_dish_icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_dish_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_dish_icon.custom_minimum_size = Vector2(32.0, 32.0)
	_dish_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_dish_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	dish_well.add_child(_dish_icon)

	var dish_head := VBoxContainer.new()
	dish_head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dish_head.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dish_head.add_theme_constant_override("separation", 1)
	dish_top.add_child(dish_head)

	_dish_name_lbl = _label("", 9, UiTheme.BRASS_BRIGHT)
	_dish_name_lbl.custom_minimum_size = Vector2(116.0, 0.0)
	_dish_name_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dish_name_lbl.add_theme_constant_override("line_spacing", -1)
	dish_head.add_child(_dish_name_lbl)

	_dish_meta_lbl = _label("", 7, NpcSpeechStrip.accent(NpcDialogue.COOK))
	_dish_meta_lbl.clip_text = true
	dish_head.add_child(_dish_meta_lbl)

	_price_lbl = _label("", 8, PRICE_COLOR)
	_price_lbl.clip_text = true
	dish_head.add_child(_price_lbl)

	_dish_text_lbl = _label("", 7, UiTheme.TEXT_MUTED)
	_dish_text_lbl.custom_minimum_size = Vector2(160.0, 0.0)
	_dish_text_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_dish_text_lbl.add_theme_constant_override("line_spacing", -1)
	prev_box.add_child(_dish_text_lbl)

	prev_box.add_child(UiTheme.make_divider(Color(0.72, 0.57, 0.27, 0.28)))

	_bonus_scroll = ScrollContainer.new()
	_bonus_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bonus_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_bonus_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_bonus_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	FolkPanelKit.style_scroll(_bonus_scroll)
	prev_box.add_child(_bonus_scroll)

	_bonus_grid = GridContainer.new()
	_bonus_grid.columns = 1
	_bonus_grid.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bonus_grid.add_theme_constant_override("h_separation", 4)
	_bonus_grid.add_theme_constant_override("v_separation", 0)
	_bonus_scroll.add_child(_bonus_grid)

	# Aviso si ya existe una comida activa
	_replace_bar = PanelContainer.new()
	_replace_bar.visible = false
	_replace_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_replace_bar.add_theme_stylebox_override("panel", UiTheme.make_sub_panel(WARN_COLOR, Color(0.18, 0.13, 0.05, 0.92), 5, 1))
	col.add_child(_replace_bar)

	_replace_lbl = _label("", 7, WARN_COLOR)
	_replace_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_replace_lbl.clip_text = true
	_replace_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_replace_bar.add_child(_replace_lbl)

	# Botones Vaciar y Pedir
	var btn_row := HBoxContainer.new()
	btn_row.add_theme_constant_override("separation", 5)
	col.add_child(btn_row)

	_clear_btn = Button.new()
	_clear_btn.text = "Vaciar"
	_clear_btn.custom_minimum_size = Vector2(54.0, 22.0)
	_clear_btn.add_theme_font_size_override("font_size", 9)
	_clear_btn.pressed.connect(clear_selection)
	btn_row.add_child(_clear_btn)

	_order_btn = Button.new()
	_order_btn.text = "Pedir"
	_order_btn.custom_minimum_size = Vector2(0.0, 22.0)
	_order_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_order_btn.add_theme_font_size_override("font_size", 10)
	_order_btn.pressed.connect(_on_order_pressed)
	btn_row.add_child(_order_btn)


func _build_recipes_column(parent: HBoxContainer) -> void:
	var col := VBoxContainer.new()
	col.custom_minimum_size = Vector2(RIGHT_WIDTH, 0.0)
	col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	col.add_theme_constant_override("separation", 3)
	parent.add_child(col)

	var hdr := HBoxContainer.new()
	col.add_child(hdr)
	var cap := _label("Platos de la carta", 9, UiTheme.BRASS_BRIGHT)
	cap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(cap)
	_recipe_count_lbl = _label("", 7, UiTheme.TEXT_MUTED)
	hdr.add_child(_recipe_count_lbl)

	_recipe_scroll = ScrollContainer.new()
	_recipe_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_recipe_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_recipe_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_recipe_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	FolkPanelKit.style_scroll(_recipe_scroll)
	col.add_child(_recipe_scroll)

	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 3)
	_recipe_scroll.add_child(list)

	for i: int in range(MealCatalog.RECIPES.size()):
		var recipe: Dictionary = MealCatalog.RECIPES[i]
		var card := PanelContainer.new()
		card.custom_minimum_size = Vector2(0.0, 25.0)
		card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		card.clip_contents = true
		card.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		card.gui_input.connect(_on_recipe_input.bind(i))
		card.mouse_entered.connect(_on_hover_enter.bind(InspectKind.RECIPE, i))
		card.mouse_exited.connect(_on_hover_exit.bind(InspectKind.RECIPE, i))

		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_theme_constant_override("separation", 4)
		card.add_child(row)

		var icon := TextureRect.new()
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		icon.custom_minimum_size = Vector2(18.0, 18.0)
		icon.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		row.add_child(icon)

		var text_col := VBoxContainer.new()
		text_col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		text_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		text_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		text_col.add_theme_constant_override("separation", 0)
		row.add_child(text_col)

		var name_lbl := _label(str(recipe["name"]), 8, UiTheme.TEXT_PARCHMENT)
		name_lbl.clip_text = true
		name_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		text_col.add_child(name_lbl)

		var sub_lbl := _label("", 7, UiTheme.TEXT_MUTED)
		sub_lbl.clip_text = true
		sub_lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		text_col.add_child(sub_lbl)

		list.add_child(card)
		_recipe_rows.append({
			"id": str(recipe["id"]),
			"panel": card,
			"icon": icon,
			"name": name_lbl,
			"sub": sub_lbl,
		})


# --- Actualización visual ---------------------------------------------------

func refresh() -> void:
	if not is_node_ready():
		return
	var lvl: int = GameState.level
	var unlocked_ing: int = 0
	for ing: Dictionary in MealCatalog.INGREDIENTS:
		if MealCatalog.is_unlocked(str(ing["id"]), lvl):
			unlocked_ing += 1
	_level_label.text = "Nv. %d · %d/%d" % [lvl, unlocked_ing, MealCatalog.INGREDIENTS.size()]
	_purse_label.text = str(GameState.shards)
	_refresh_pantry(lvl)
	_refresh_slots()
	_refresh_preview(lvl)
	_refresh_recipes(lvl)
	_refresh_actions()
	_refresh_inspector(lvl)


func _refresh_pantry(lvl: int) -> void:
	var accent: Color = NpcSpeechStrip.accent(NpcDialogue.COOK)
	for i: int in range(_pantry_cells.size()):
		var cell: Dictionary = _pantry_cells[i]
		var id: String = str(cell["id"])
		var unlocked: bool = MealCatalog.is_unlocked(id, lvl)
		var pick_pos: int = _picked.find(id)
		var picked: bool = pick_pos >= 0
		var focused: bool = (_focus_zone == FocusZone.PANTRY and _focus_idx == i)

		var tex: Texture2D = PixelArtFactory.get_item_icon(id)
		(cell["icon"] as TextureRect).texture = tex if unlocked else _get_silhouette(id, tex)

		var border: Color = FOCUS_COLOR if focused else (BONUS_COLOR if picked else (Color(accent, 0.50) if unlocked else Color(0.24, 0.27, 0.34, 0.72)))
		var bg: Color = CELL_BG_PICKED if picked else (CELL_BG if unlocked else CELL_BG_LOCKED)
		if focused:
			bg = bg.lightened(0.08)
		(cell["panel"] as Panel).add_theme_stylebox_override("panel", UiTheme.make_slot_style(border, bg, 2 if (focused or picked) else 1))

		(cell["badge_bg"] as ColorRect).visible = picked
		var badge_lbl: Label = cell["badge_lbl"] as Label
		badge_lbl.visible = picked
		if picked:
			badge_lbl.text = str(pick_pos + 1)

		(cell["lock_bg"] as ColorRect).visible = not unlocked
		(cell["lock_lbl"] as Label).visible = not unlocked


func _refresh_slots() -> void:
	_mix_count_lbl.text = "%d/%d" % [_picked.size(), MealCatalog.MAX_PICK]
	for i: int in range(_slot_cells.size()):
		var cell: Dictionary = _slot_cells[i]
		var has_ing: bool = i < _picked.size()
		var focused: bool = (_focus_zone == FocusZone.SLOTS and _focus_idx == i)
		var icon: TextureRect = cell["icon"] as TextureRect
		var empty_lbl: Label = cell["empty"] as Label
		if has_ing:
			icon.texture = PixelArtFactory.get_item_icon(_picked[i])
			icon.visible = true
			empty_lbl.visible = false
		else:
			icon.texture = null
			icon.visible = false
			empty_lbl.visible = true

		var border: Color = FOCUS_COLOR if focused else (UiTheme.BRASS_BRIGHT if has_ing else Color(0.32, 0.34, 0.38, 0.72))
		var bg: Color = Color(0.09, 0.10, 0.09, 0.96) if has_ing else Color(0.04, 0.045, 0.052, 0.92)
		if focused:
			bg = bg.lightened(0.08)
		(cell["panel"] as Panel).add_theme_stylebox_override("panel", UiTheme.make_slot_style(border, bg, 2 if focused else 1))


func _refresh_preview(lvl: int) -> void:
	for child: Node in _bonus_grid.get_children():
		_bonus_grid.remove_child(child)
		child.queue_free()
	_bonus_scroll.scroll_vertical = 0

	var duration_min: int = int(round(MealCatalog.DURATION / 60.0))
	var dish: Dictionary = MealCatalog.cook(_picked, lvl) if not _picked.is_empty() else {}
	if dish.is_empty():
		_dish_icon.texture = _get_silhouette(MealCatalog.HOUSE_DISH, PixelArtFactory.get_item_icon(MealCatalog.HOUSE_DISH))
		_dish_name_lbl.text = "Sin plato todavía"
		_dish_name_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
		_dish_meta_lbl.text = "Duración: %d min · Nv. %d" % [duration_min, lvl]
		_price_lbl.text = ""
		_dish_text_lbl.text = "Elige de 1 a 3 ingredientes o selecciona un plato de la carta."
		_bonus_grid.columns = 1
		var hint := _label("Sin bonos activos en la mesa.", 7, UiTheme.TEXT_MUTED)
		hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_bonus_grid.add_child(hint)
	else:
		var is_recipe: bool = bool(dish["is_recipe"])
		_dish_icon.texture = PixelArtFactory.get_item_icon(str(dish["id"]))
		_dish_name_lbl.text = str(dish["name"])
		_dish_name_lbl.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT if is_recipe else NpcSpeechStrip.accent(NpcDialogue.COOK))
		_dish_meta_lbl.text = "%s · %d min · Nv. %d" % ["Plato de la carta" if is_recipe else "Plato de la casa", duration_min, lvl]
		_dish_text_lbl.text = str(dish["text"])
		var why: String = MealCatalog.why_not_pay(int(dish["price"]))
		_price_lbl.text = _shards_text(int(dish["price"])) if why == "" else "%s · %s" % [_shards_text(int(dish["price"])), why.to_lower().trim_suffix(" esquirlas").trim_suffix(" esquirla")]
		_price_lbl.add_theme_color_override("font_color", PRICE_COLOR if why == "" else POOR_COLOR)

		var lines: Array[String] = (dish["bonuses"] as StatBlock).get_summary_lines()
		# Dos columnas con muchos bonos o con un texto largo encima: así se ve entero sin desplazar.
		_bonus_grid.columns = 2 if lines.size() > (2 if str(dish["text"]).length() > 80 else 5) else 1
		for line: String in lines:
			var lbl := _label(line, 7, BONUS_COLOR)
			lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			lbl.clip_text = true
			lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
			_bonus_grid.add_child(lbl)

	var active_meal: String = _active_meal_name()
	_replace_bar.visible = active_meal != ""
	if active_meal != "":
		_replace_lbl.text = "Sustituye a: %s" % active_meal
		_replace_bar.tooltip_text = "Ya tienes «%s» activo. Pedir otro plato lo sustituye." % active_meal


func _refresh_recipes(lvl: int) -> void:
	var current_recipe: Dictionary = MealCatalog.find_recipe(_picked)
	var current_id: String = str(current_recipe.get("id", ""))
	var avail_count: int = 0

	for i: int in range(_recipe_rows.size()):
		var row: Dictionary = _recipe_rows[i]
		var recipe: Dictionary = MealCatalog.RECIPES[i]
		var rid: String = str(recipe["id"])
		var need: int = MealCatalog.recipe_level(recipe)
		var unlocked: bool = lvl >= need
		if unlocked:
			avail_count += 1
		var active: bool = unlocked and rid == current_id
		var focused: bool = (_focus_zone == FocusZone.RECIPES and _focus_idx == i)

		var tex: Texture2D = PixelArtFactory.get_item_icon(rid)
		(row["icon"] as TextureRect).texture = tex if unlocked else _get_silhouette(rid, tex)

		var name_lbl: Label = row["name"] as Label
		var sub_lbl: Label = row["sub"] as Label
		name_lbl.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT if active else (UiTheme.TEXT_PARCHMENT if unlocked else UiTheme.TEXT_MUTED))

		if unlocked:
			var price: int = MealCatalog.price_of(recipe["uses"], lvl)
			var xp_part: float = MealCatalog.xp_of(recipe)
			sub_lbl.text = _shards_text(price) + (" · +%d%% XP" % roundi(xp_part * 100.0) if xp_part > 0.0 else "")
			sub_lbl.add_theme_color_override("font_color", PRICE_COLOR if MealCatalog.why_not_pay(price) == "" else POOR_COLOR)
		else:
			sub_lbl.text = "Falta Nv. %d" % need
			sub_lbl.add_theme_color_override("font_color", Color("#8790A4"))

		var border: Color = FOCUS_COLOR if focused else (BONUS_COLOR if active else (Color(UiTheme.BRASS_BORDER, 0.58) if unlocked else Color(0.24, 0.27, 0.34, 0.68)))
		var bg: Color = CELL_BG_PICKED if active else (CELL_BG if unlocked else CELL_BG_LOCKED)
		if focused:
			bg = bg.lightened(0.08)
		(row["panel"] as PanelContainer).add_theme_stylebox_override("panel", FolkPanelKit.row_box(border, bg, focused or active, 5, 2))

	_recipe_count_lbl.text = "%d/%d" % [avail_count, MealCatalog.RECIPES.size()]


func _refresh_actions() -> void:
	var valid: bool = not _picked.is_empty() and MealCatalog.why_not(_picked, GameState.level) == ""
	var price: int = MealCatalog.price_of(_picked, GameState.level) if valid else 0
	var why: String = MealCatalog.why_not_pay(price) if valid else ""
	var can_order: bool = valid and why == ""
	_order_btn.text = "Pedir" if not valid else (why if why != "" else "Pedir · %d Esq." % price)
	_clear_btn.disabled = _picked.is_empty()
	_order_btn.disabled = not can_order

	var clear_focus: bool = (_focus_zone == FocusZone.ACTIONS and _focus_idx == 0)
	var order_focus: bool = (_focus_zone == FocusZone.ACTIONS and _focus_idx == 1)
	_style_action_button(_clear_btn, UiTheme.BRASS_BORDER, false, clear_focus)
	_style_action_button(_order_btn, UiTheme.BRASS_BRIGHT, true, order_focus)


# Con el teclado encima, el botón se queda con su marco encendido y un aro Tesla
func _style_action_button(btn: Button, accent: Color, is_primary: bool, focused: bool) -> void:
	UiTheme.skin_button(btn, UiTheme.ButtonLevel.IMPORTANT if is_primary else UiTheme.ButtonLevel.NORMAL, FOCUS_COLOR if focused else accent, 6, 2)
	var ring: Control = btn.get_node_or_null("FocusRing") as Control
	if ring == null:
		ring = Panel.new()
		ring.name = "FocusRing"
		ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ring.add_theme_stylebox_override("panel", UiTheme.make_flat_slot(FOCUS_COLOR, Color.TRANSPARENT))
		btn.add_child(ring)
	ring.visible = focused


func _refresh_inspector(lvl: int) -> void:
	var kind: int = _hover_kind
	var idx: int = _hover_idx
	if kind == InspectKind.NONE:
		if _focus_zone == FocusZone.PANTRY:
			kind = InspectKind.INGREDIENT
			idx = _focus_idx
		elif _focus_zone == FocusZone.RECIPES:
			kind = InspectKind.RECIPE
			idx = _focus_idx
		elif _focus_zone == FocusZone.SLOTS and _focus_idx < _picked.size():
			kind = InspectKind.INGREDIENT
			idx = _ingredient_index(_picked[_focus_idx])

	if kind == InspectKind.INGREDIENT and idx >= 0 and idx < MealCatalog.INGREDIENTS.size():
		var ing: Dictionary = MealCatalog.INGREDIENTS[idx]
		var id: String = str(ing["id"])
		var unlocked: bool = MealCatalog.is_unlocked(id, lvl)
		_info_name.text = str(ing["name"])
		_info_name.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT if unlocked else UiTheme.TEXT_MUTED)
		if not unlocked:
			_info_tag.text = "Nv. %d" % int(ing["level"])
			_info_tag.add_theme_color_override("font_color", WARN_COLOR)
		elif _picked.has(id):
			_info_tag.text = "En mesa · %d Esq." % MealCatalog.ingredient_price(ing, lvl)
			_info_tag.add_theme_color_override("font_color", BONUS_COLOR)
		else:
			_info_tag.text = "%d Esq." % MealCatalog.ingredient_price(ing, lvl)
			_info_tag.add_theme_color_override("font_color", PRICE_COLOR)
		_info_text.text = str(ing["text"])
		var lines: Array[String] = MealCatalog.bonuses_of(ing, lvl).get_summary_lines()
		_info_bonuses.text = " · ".join(lines)
		_info_bonuses.add_theme_color_override("font_color", BONUS_COLOR if unlocked else Color("#7A9E90"))
		return

	if kind == InspectKind.RECIPE and idx >= 0 and idx < MealCatalog.RECIPES.size():
		var recipe: Dictionary = MealCatalog.RECIPES[idx]
		var need: int = MealCatalog.recipe_level(recipe)
		var unlocked: bool = lvl >= need
		_info_name.text = str(recipe["name"])
		_info_name.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT if unlocked else UiTheme.TEXT_MUTED)
		if unlocked:
			_info_tag.text = "%d Esq." % MealCatalog.price_of(recipe["uses"], lvl)
			_info_tag.add_theme_color_override("font_color", PRICE_COLOR if MealCatalog.why_not_pay(MealCatalog.price_of(recipe["uses"], lvl)) == "" else POOR_COLOR)
			_info_text.text = str(recipe["text"])
			var ing_names: PackedStringArray = []
			for iid: String in recipe["uses"]:
				ing_names.append(str(MealCatalog.get_ingredient(iid).get("name", iid)))
			_info_bonuses.text = "Usa: %s" % " + ".join(ing_names)
			_info_bonuses.add_theme_color_override("font_color", BONUS_COLOR)
		else:
			# No revelar los ingredientes que el jugador aún no tiene desbloqueados.
			_info_tag.text = "Nv. %d" % need
			_info_tag.add_theme_color_override("font_color", WARN_COLOR)
			_info_text.text = "Plato bloqueado hasta el nivel %d." % need
			_info_bonuses.text = "Ingredientes reservados."
			_info_bonuses.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
		return

	_info_name.text = "Despensa de Moraga"
	_info_name.add_theme_color_override("font_color", NpcSpeechStrip.accent(NpcDialogue.COOK))
	_info_tag.text = ""
	_info_text.text = "Apunta a un ingrediente para ver su efecto."
	_info_bonuses.text = "Combina hasta %d ingredientes distintos." % MealCatalog.MAX_PICK
	_info_bonuses.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)


# --- Acciones de cocina -----------------------------------------------------

func toggle_ingredient(id: String) -> bool:
	var lvl: int = GameState.level
	if not MealCatalog.is_unlocked(id, lvl):
		SoundManager.play_sfx("shop_deny")
		_speech.say(NpcDialogue.pick(NpcDialogue.COOK, "locked"))
		return false
	var pos: int = _picked.find(id)
	if pos >= 0:
		_picked.remove_at(pos)
		SoundManager.play_sfx("ui_click")
		refresh()
		return true
	if _picked.size() >= MealCatalog.MAX_PICK:
		SoundManager.play_sfx("shop_deny")
		return false
	_picked.append(id)
	SoundManager.play_sfx("ui_click")
	refresh()
	_comment_current_dish()
	return true


func select_recipe(recipe_id: String) -> bool:
	var recipe: Dictionary = MealCatalog.get_recipe(recipe_id)
	if recipe.is_empty():
		return false
	if GameState.level < MealCatalog.recipe_level(recipe):
		SoundManager.play_sfx("shop_deny")
		_speech.say(NpcDialogue.pick(NpcDialogue.COOK, "locked"))
		return false
	_picked.clear()
	for id: String in recipe["uses"]:
		_picked.append(id)
	SoundManager.play_sfx("ui_click")
	refresh()
	for row: Dictionary in _recipe_rows:
		if str(row["id"]) == recipe_id:
			_recipe_scroll.ensure_control_visible.call_deferred(row["panel"] as Control)
			break
	_comment_current_dish()
	return true


func clear_selection() -> void:
	if _picked.is_empty():
		return
	_picked.clear()
	SoundManager.play_sfx("ui_click")
	refresh()


func _comment_current_dish() -> void:
	var dish: Dictionary = MealCatalog.cook(_picked, GameState.level)
	if dish.is_empty():
		return
	var moment: String = "order" if bool(dish["is_recipe"]) else "order_house"
	_speech.say(NpcDialogue.pick(NpcDialogue.COOK, moment))


func _on_order_pressed() -> void:
	if not visible:
		return
	var dish: Dictionary = MealCatalog.cook(_picked, GameState.level)
	if dish.is_empty():
		SoundManager.play_sfx("shop_deny")
		return
	if MealCatalog.why_not_pay(int(dish["price"])) != "":
		SoundManager.play_sfx("shop_deny")
		_speech.say(NpcDialogue.pick(NpcDialogue.COOK, "poor"))
		return
	SoundManager.play_sfx("ui_click")
	visible = false
	_speech.hush()
	ordered.emit(dish)


# --- Entrada de ratón -------------------------------------------------------

func _on_pantry_input(event: InputEvent, index: int) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	_focus_zone = FocusZone.PANTRY
	_focus_idx = index
	toggle_ingredient(str(_pantry_cells[index]["id"]))


func _on_slot_input(event: InputEvent, index: int) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	_focus_zone = FocusZone.SLOTS
	_focus_idx = index
	if index < _picked.size():
		_picked.remove_at(index)
		SoundManager.play_sfx("ui_click")
	refresh()


func _on_recipe_input(event: InputEvent, index: int) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	_focus_zone = FocusZone.RECIPES
	_focus_idx = index
	select_recipe(str(_recipe_rows[index]["id"]))


func _on_hover_enter(kind: int, index: int) -> void:
	_hover_kind = kind
	_hover_idx = index
	_refresh_inspector(GameState.level)


func _on_hover_exit(kind: int, index: int) -> void:
	if _hover_kind == kind and _hover_idx == index:
		_hover_kind = InspectKind.NONE
		_hover_idx = -1
		_refresh_inspector(GameState.level)


# --- Entrada de teclado -----------------------------------------------------

# En _input para impedir que cualquier tecla llegue al juego (salvo silenciar).
func _input(event: InputEvent) -> void:
	if not visible or get_tree().paused:
		return
	if not (event is InputEventKey or event is InputEventAction):
		return
	if event.is_action("toggle_mute"):
		return
	if event is InputEventKey:
		var k: InputEventKey = event as InputEventKey
		var kcode: Key = k.physical_keycode if k.physical_keycode != KEY_NONE else k.keycode
		if kcode == KEY_M:
			return

	get_viewport().set_input_as_handled()

	var pressed: bool = event.is_pressed()
	if not pressed:
		return
	var echo: bool = event is InputEventKey and (event as InputEventKey).echo

	if event.is_action_pressed("pause"):
		if not echo:
			SoundManager.play_sfx("ui_click")
			close_panel()
		return

	var code: Key = KEY_NONE
	if event is InputEventKey:
		var key_ev: InputEventKey = event as InputEventKey
		code = key_ev.physical_keycode if key_ev.physical_keycode != KEY_NONE else key_ev.keycode

	if code == KEY_ESCAPE:
		if not echo:
			SoundManager.play_sfx("ui_click")
			close_panel()
		return

	if code in [KEY_E, KEY_SPACE, KEY_ENTER, KEY_KP_ENTER] or event.is_action_pressed("interact") or event.is_action_pressed("ui_accept"):
		if not echo:
			_activate_focused()
		return

	if code in [KEY_LEFT, KEY_A] or event.is_action_pressed("move_left") or event.is_action_pressed("ui_left"):
		_move_focus(Vector2i(-1, 0))
	elif code in [KEY_RIGHT, KEY_D] or event.is_action_pressed("move_right") or event.is_action_pressed("ui_right"):
		_move_focus(Vector2i(1, 0))
	elif code in [KEY_UP, KEY_W] or event.is_action_pressed("move_up") or event.is_action_pressed("ui_up"):
		_move_focus(Vector2i(0, -1))
	elif code in [KEY_DOWN, KEY_S] or event.is_action_pressed("move_down") or event.is_action_pressed("ui_down"):
		_move_focus(Vector2i(0, 1))


func _move_focus(dir: Vector2i) -> void:
	_hover_kind = InspectKind.NONE
	_hover_idx = -1
	var count_ing: int = MealCatalog.INGREDIENTS.size()
	var count_rec: int = MealCatalog.RECIPES.size()

	match _focus_zone:
		FocusZone.PANTRY:
			var col: int = _focus_idx % PANTRY_COLS
			var row: int = _focus_idx / PANTRY_COLS
			if dir.x > 0:
				var next_idx: int = _focus_idx + 1
				if col == PANTRY_COLS - 1 or next_idx >= count_ing:
					if row >= 2:
						_focus_zone = FocusZone.ACTIONS
						_focus_idx = 0 if not _clear_btn.disabled else 1
					else:
						_focus_zone = FocusZone.SLOTS
						_focus_idx = 0
				else:
					_focus_idx = next_idx
			elif dir.x < 0:
				if col > 0:
					_focus_idx -= 1
			elif dir.y != 0:
				var target: int = _focus_idx + dir.y * PANTRY_COLS
				if target >= 0 and target < count_ing:
					_focus_idx = target
				elif dir.y > 0 and row < (count_ing - 1) / PANTRY_COLS:
					# La última fila puede quedar corta: bajar desde su hueco cae al último ingrediente.
					_focus_idx = count_ing - 1

		FocusZone.SLOTS:
			if dir.x > 0:
				if _focus_idx < MealCatalog.MAX_PICK - 1:
					_focus_idx += 1
				else:
					_focus_zone = FocusZone.RECIPES
					_focus_idx = clampi(_focus_idx, 0, count_rec - 1)
			elif dir.x < 0:
				if _focus_idx > 0:
					_focus_idx -= 1
				else:
					_focus_zone = FocusZone.PANTRY
					_focus_idx = PANTRY_COLS - 1
			elif dir.y > 0:
				_focus_zone = FocusZone.ACTIONS
				_focus_idx = 0 if _focus_idx == 0 else 1

		FocusZone.ACTIONS:
			if dir.x > 0:
				if _focus_idx == 0:
					_focus_idx = 1
				else:
					_focus_zone = FocusZone.RECIPES
					_focus_idx = 0
			elif dir.x < 0:
				if _focus_idx == 1:
					_focus_idx = 0
				else:
					_focus_zone = FocusZone.PANTRY
					_focus_idx = count_ing - 1
			elif dir.y < 0:
				_focus_zone = FocusZone.SLOTS
				_focus_idx = 0 if _focus_idx == 0 else MealCatalog.MAX_PICK - 1

		FocusZone.RECIPES:
			if dir.y != 0:
				_focus_idx = clampi(_focus_idx + dir.y, 0, count_rec - 1)
			elif dir.x < 0:
				if _focus_idx <= 3:
					_focus_zone = FocusZone.SLOTS
					_focus_idx = MealCatalog.MAX_PICK - 1
				else:
					_focus_zone = FocusZone.ACTIONS
					_focus_idx = 1

	refresh()
	if _focus_zone == FocusZone.RECIPES and _focus_idx < _recipe_rows.size():
		_recipe_scroll.ensure_control_visible(_recipe_rows[_focus_idx]["panel"] as Control)


func _activate_focused() -> void:
	match _focus_zone:
		FocusZone.PANTRY:
			if _focus_idx >= 0 and _focus_idx < _pantry_cells.size():
				toggle_ingredient(str(_pantry_cells[_focus_idx]["id"]))
		FocusZone.SLOTS:
			if _focus_idx >= 0 and _focus_idx < _picked.size():
				_picked.remove_at(_focus_idx)
				SoundManager.play_sfx("ui_click")
				refresh()
		FocusZone.ACTIONS:
			if _focus_idx == 0:
				clear_selection()
			else:
				_on_order_pressed()
		FocusZone.RECIPES:
			if _focus_idx >= 0 and _focus_idx < _recipe_rows.size():
				select_recipe(str(_recipe_rows[_focus_idx]["id"]))


# --- Utilidades -------------------------------------------------------------

static func _shards_text(price: int) -> String:
	return "1 Esquirla" if price == 1 else "%d Esquirlas" % price


static func _active_meal_name() -> String:
	for b: Dictionary in GameState.buffs.get_active():
		if str(b.get("id", "")) == MealCatalog.BUFF_ID:
			return str(b.get("name", ""))
	return ""


static func _ingredient_index(id: String) -> int:
	for i: int in range(MealCatalog.INGREDIENTS.size()):
		if str(MealCatalog.INGREDIENTS[i]["id"]) == id:
			return i
	return -1


static func _get_silhouette(cache_key: String, tex: Texture2D) -> Texture2D:
	if tex == null:
		return null
	if _silhouette_cache.has(cache_key):
		return _silhouette_cache[cache_key] as Texture2D
	var src: Image = tex.get_image()
	if src == null:
		return null
	var w: int = src.get_width()
	var h: int = src.get_height()
	var dst: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var fill_col := Color("#161a24")
	var rim_col := Color("#333d54")
	for y: int in range(h):
		for x: int in range(w):
			if src.get_pixel(x, y).a <= 0.12:
				continue
			var edge: bool = (
				x == 0 or y == 0 or x == w - 1 or y == h - 1
				or src.get_pixel(x - 1, y).a <= 0.12
				or src.get_pixel(x + 1, y).a <= 0.12
				or src.get_pixel(x, y - 1).a <= 0.12
				or src.get_pixel(x, y + 1).a <= 0.12
			)
			dst.set_pixel(x, y, rim_col if edge else fill_col)
	var out_tex: ImageTexture = ImageTexture.create_from_image(dst)
	_silhouette_cache[cache_key] = out_tex
	return out_tex
