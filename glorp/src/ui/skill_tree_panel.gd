class_name SkillTreePanel
extends PanelContainer

signal closed()

const PANEL_WIDTH: float = 612.0
const PANEL_HEIGHT: float = 268.0
## El árbol crece de izquierda a derecha: tier = columna en pantalla, col = fila.
const NODE_SIZE: float = 30.0
const GRAPH_WIDTH: float = 342.0
const GRAPH_HEIGHT: float = 168.0
## Rejilla fija: añadir o quitar nodos nunca mueve a los demás.
const TIERS: int = 5
const COLS: int = 3
const GRAPH_PAD := Vector2(18.0, 10.0)
## La ficha tiene sitio fijo para cada parte; solo se adapta el texto de dentro.
const DETAIL_TEXT_WIDTH: float = 214.0
const EQUIP_SLOT_SIZE: float = 28.0
## Con la barra extra encendida caben los doce huecos, algo más pequeños, en el sitio de la ayuda.
const EQUIP_SLOT_SMALL: float = 26.0

var _trees: Array[SkillTreeDefinition] = []
var _selected_tree_id: String = ""
var _selected_node_id: String = ""
var _anim_time: float = 0.0

var _points_badge_panel: PanelContainer
var _points_label: Label
var _tabs_row: HBoxContainer
var _graph_canvas: _SkillGraphCanvas
var _node_widgets: Dictionary = {}

# Detail card controls
var _detail_icon: TextureRect
var _detail_icon_frame: Panel
var _detail_name: Label
var _detail_kind_label: Label
var _detail_dmg_label: Label
var _detail_rank_label: Label
var _detail_pips_row: HBoxContainer
var _detail_scroll: ScrollContainer
var _detail_desc: Label
var _detail_mastery: Label
var _detail_stats_box: VBoxContainer
var _detail_req_label: Label
var _invest_btn: Button
var _hover_node_id: String = ""

# Barra de equipamiento: siempre visible, un hueco por tecla
var _slot_cells: Array[Panel] = []
var _slot_icons: Array[TextureRect] = []
var _slot_keys: Array[Label] = []
var _extra_gap: Control
var _slot_hint: Label
var _drop_hover: int = -1

# Reinicio de habilidades y confirmación dentro del propio panel
var _respec_btn: Button
var _respec_status_lbl: Label
var _confirm_scrim: ColorRect
var _confirm_body: Label
var _confirm_cost: Label
var _confirm_yes_btn: Button
var _confirm_no_btn: Button
var _respec_poll: float = 0.0


class _SkillGraphCanvas:
	extends Control

	var tree_def: SkillTreeDefinition = null
	var node_positions: Dictionary = {}
	var anim_time: float = 0.0
	var node_half: float = NODE_SIZE * 0.5

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_PASS

	func _draw() -> void:
		if tree_def == null or GameState.skill_tree == null:
			return
		var st: SkillTreeState = GameState.skill_tree
		var pulse: float = 0.5 + 0.5 * sin(anim_time * 3.8)
		var half := Vector2(node_half, node_half)

		var taken: Dictionary = {}
		for node: SkillNodeDefinition in tree_def.nodes:
			if node != null:
				taken[Vector2i(node.tier, node.col)] = true

		# Conexiones en codo; las apagadas primero para que no tapen a las encendidas.
		for lit: int in range(3):
			for node: SkillNodeDefinition in tree_def.nodes:
				if node == null or not node_positions.has(node.id):
					continue
				for req_id: String in node.required_nodes:
					var req: SkillNodeDefinition = SkillTreeDatabase.get_node(req_id)
					if req == null or not node_positions.has(req_id):
						continue
					var level: int = 0
					if st.get_rank(req_id) > 0:
						level = 2 if st.get_rank(node.id) > 0 else 1
					if level != lit:
						continue
					var pts: PackedVector2Array = SkillTreePanel.route(Vector2i(req.tier, req.col), Vector2i(node.tier, node.col), taken)
					var col: Color = [Color(0.27, 0.30, 0.39), Color(0.27, 0.30, 0.39).lerp(tree_def.theme_color, 0.5), tree_def.theme_color][level]
					draw_polyline(pts, Color(0.0, 0.0, 0.0, 0.55), 4.0)
					draw_polyline(pts, col, 2.0)
					var tip: Vector2 = pts[-1]
					var ahead: Vector2 = (tip - pts[-2]).normalized()
					draw_colored_polygon(PackedVector2Array([tip - ahead * 5.0 + ahead.orthogonal() * 3.0, tip, tip - ahead * 5.0 - ahead.orthogonal() * 3.0]), col)

		# Halo pulsante en lo que se puede mejorar ahora mismo.
		for node: SkillNodeDefinition in tree_def.nodes:
			if node == null or not node_positions.has(node.id):
				continue
			if not bool(st.can_invest(node.id).get("ok", false)):
				continue
			var halo := Color(tree_def.accent_color, 0.25 + 0.45 * pulse)
			var pos: Vector2 = node_positions[node.id] as Vector2
			if node.is_active:
				draw_rect(Rect2(pos - Vector2(3.0, 3.0), half * 2.0 + Vector2(6.0, 6.0)), halo, false, 1.0)
			else:
				draw_arc(pos + half, node_half + 3.0, 0.0, TAU, 28, halo, 1.0)


## Esquina superior izquierda de una celda (tier = columna en pantalla, col = fila).
static func cell_pos(tier: int, col: int) -> Vector2:
	var room := Vector2(GRAPH_WIDTH, GRAPH_HEIGHT) - GRAPH_PAD * 2.0 - Vector2(NODE_SIZE, NODE_SIZE)
	return (GRAPH_PAD + room * Vector2(float(tier) / float(TIERS - 1), float(col) / float(COLS - 1))).round()


## Camino de la conexión entre dos celdas (x = tier, y = col) sin pasar por encima de otros nodos.
static func route(from: Vector2i, to: Vector2i, taken: Dictionary) -> PackedVector2Array:
	var half := Vector2(NODE_SIZE, NODE_SIZE) * 0.5
	var a: Vector2 = cell_pos(from.x, from.y) + half
	var b: Vector2 = cell_pos(to.x, to.y) + half
	var lane: float = float(from.y - 1) * 5.0 # cada fila baja por su carril: no se confunden
	var gutter: float = (cell_pos(1, 0).x - cell_pos(0, 0).x) * 0.5
	if from.x == to.x:
		var down: float = signf(b.y - a.y)
		if absi(from.y - to.y) <= 1 or not taken.has(Vector2i(from.x, 1)):
			# Por debajo de un nodo están los puntos de rango: la línea empieza o acaba tras ellos.
			var below: float = half.y + 8.0
			return [a + Vector2(0.0, below if down > 0.0 else -half.y), b - Vector2(0.0, half.y if down > 0.0 else -below)]
		var aside: float = -1.0 if from.x == TIERS - 1 else 1.0
		var x: float = roundf(a.x + aside * (half.x + 9.0))
		return [a + Vector2(aside * half.x, 0.0), Vector2(x, a.y), Vector2(x, b.y), b + Vector2(aside * half.x, 0.0)]
	var dir: float = signf(b.x - a.x)
	var out: Vector2 = a + Vector2(dir * half.x, 0.0)
	var enter: Vector2 = b - Vector2(dir * half.x, 0.0)
	var first: float = roundf(a.x + dir * gutter + lane)
	var last: float = roundf(b.x - dir * gutter + lane)
	var row_free := func(row: int) -> bool:
		for t: int in range(mini(from.x, to.x) + 1, maxi(from.x, to.x)):
			if taken.has(Vector2i(t, row)):
				return false
		return true
	if bool(row_free.call(from.y)):
		return [out, enter] if from.y == to.y else [out, Vector2(last, a.y), Vector2(last, b.y), enter]
	if bool(row_free.call(to.y)):
		return [out, Vector2(first, a.y), Vector2(first, b.y), enter]
	# Los nodos de en medio tapan las dos filas: se va por el pasillo que hay entre ellas.
	var side: float = signf(b.y - a.y) if from.y != to.y else (-1.0 if from.y == COLS - 1 else 1.0)
	var hall: float = roundf(a.y + side * (cell_pos(0, 1).y - cell_pos(0, 0).y) * 0.5)
	# Encima quedan los puntos de rango del nodo de arriba
	hall += 3.0
	return [out, Vector2(first, a.y), Vector2(first, hall), Vector2(last, hall), Vector2(last, b.y), enter]


func _ready() -> void:
	visible = false
	custom_minimum_size = Vector2(PANEL_WIDTH, PANEL_HEIGHT)
	add_theme_stylebox_override(
		"panel",
		UiTheme.make_ornate_panel(UiTheme.BRASS_BORDER, Color(0.048, 0.056, 0.088, 0.97), 8, 6)
	)
	UiTheme.attach_corner_rivets(self, UiTheme.BRASS_BRIGHT, UiTheme.TESLA_CYAN)

	_trees = SkillTreeDatabase.get_all_trees()
	if not _trees.is_empty():
		_selected_tree_id = _trees[0].id
		if not _trees[0].nodes.is_empty() and _trees[0].nodes[0] != null:
			_selected_node_id = _trees[0].nodes[0].id

	_build_ui()
	_connect_signals()
	visibility_changed.connect(_on_visibility_changed)
	refresh()


func _exit_tree() -> void:
	if EventBus.skill_tree_changed.is_connected(refresh):
		EventBus.skill_tree_changed.disconnect(refresh)
	if EventBus.skill_slots_changed.is_connected(refresh):
		EventBus.skill_slots_changed.disconnect(refresh)
	if EventBus.skill_keys_changed.is_connected(refresh):
		EventBus.skill_keys_changed.disconnect(refresh)
	if EventBus.shards_changed.is_connected(_on_shards_changed):
		EventBus.shards_changed.disconnect(_on_shards_changed)
	if EventBus.player_level_changed.is_connected(_on_level_changed):
		EventBus.player_level_changed.disconnect(_on_level_changed)


func _process(delta: float) -> void:
	if not visible:
		return
	_anim_time += delta
	if _graph_canvas != null:
		_graph_canvas.anim_time = _anim_time
		_graph_canvas.queue_redraw()
	_respec_poll -= delta
	if _respec_poll <= 0.0:
		_respec_poll = 0.25
		_refresh_respec_state()


func _input(event: InputEvent) -> void:
	if visible and _confirm_scrim != null and _confirm_scrim.visible and event.is_action_pressed("pause"):
		SoundManager.play_sfx("ui_click")
		_hide_respec_confirm()
		get_viewport().set_input_as_handled()


func _connect_signals() -> void:
	if not EventBus.skill_tree_changed.is_connected(refresh):
		EventBus.skill_tree_changed.connect(refresh)
	if not EventBus.skill_slots_changed.is_connected(refresh):
		EventBus.skill_slots_changed.connect(refresh)
	if not EventBus.skill_keys_changed.is_connected(refresh):
		EventBus.skill_keys_changed.connect(refresh)
	if not EventBus.shards_changed.is_connected(_on_shards_changed):
		EventBus.shards_changed.connect(_on_shards_changed)
	if not EventBus.player_level_changed.is_connected(_on_level_changed):
		EventBus.player_level_changed.connect(_on_level_changed)


func _on_shards_changed(_shards: int) -> void:
	if visible:
		_refresh_respec_state()


func _on_level_changed(_lvl: int, _xp: int, _next: int, _pts: int) -> void:
	if visible:
		_refresh_respec_state()


func _on_visibility_changed() -> void:
	if not visible:
		_hide_respec_confirm()
	else:
		_respec_poll = 0.0
		_refresh_respec_state()


func _build_ui() -> void:
	var root := VBoxContainer.new()
	root.add_theme_constant_override("separation", 4)
	add_child(root)

	# Header
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	root.add_child(header)

	var title := Label.new()
	title.text = "HABILIDADES"
	title.add_theme_font_size_override("font_size", 11)
	title.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT)
	title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	title.add_theme_constant_override("shadow_offset_x", 1)
	title.add_theme_constant_override("shadow_offset_y", 1)
	header.add_child(title)

	_tabs_row = HBoxContainer.new()
	_tabs_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_tabs_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_tabs_row.add_theme_constant_override("separation", 3)
	header.add_child(_tabs_row)

	var close_btn := UiTheme.make_close_button()
	close_btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click")
		visible = false
		closed.emit()
	)
	header.add_child(close_btn)

	root.add_child(UiTheme.make_divider(Color(0.72, 0.57, 0.27, 0.48)))

	# Body split: Graph Canvas (left) + Detail Card (right)
	var body := HBoxContainer.new()
	body.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_theme_constant_override("separation", 8)
	root.add_child(body)

	# Left/Center Graph Frame
	var graph_frame := PanelContainer.new()
	graph_frame.custom_minimum_size = Vector2(GRAPH_WIDTH + 8.0, GRAPH_HEIGHT + 8.0)
	graph_frame.add_theme_stylebox_override(
		"panel",
		UiTheme.make_sub_panel(Color(0.55, 0.44, 0.24, 0.78), Color(0.036, 0.044, 0.072, 0.96), 4, 3)
	)
	body.add_child(graph_frame)

	_graph_canvas = _SkillGraphCanvas.new()
	_graph_canvas.custom_minimum_size = Vector2(GRAPH_WIDTH, GRAPH_HEIGHT)
	_graph_canvas.size = Vector2(GRAPH_WIDTH, GRAPH_HEIGHT)
	_graph_canvas.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_graph_canvas.set_drag_forwarding(Callable(), _can_drop_on_graph, _drop_on_graph)
	graph_frame.add_child(_graph_canvas)

	# Right Detail Card
	var detail_frame := PanelContainer.new()
	detail_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail_frame.add_theme_stylebox_override(
		"panel",
		UiTheme.make_sub_panel(Color(0.52, 0.42, 0.24, 0.80), Color(0.062, 0.072, 0.108, 0.94), 6, 5)
	)
	body.add_child(detail_frame)

	var dvbox := VBoxContainer.new()
	dvbox.add_theme_constant_override("separation", 4)
	detail_frame.add_child(dvbox)

	var dhead := HBoxContainer.new()
	dhead.add_theme_constant_override("separation", 6)
	dvbox.add_child(dhead)

	_detail_icon_frame = Panel.new()
	_detail_icon_frame.custom_minimum_size = Vector2(28.0, 28.0)
	_detail_icon_frame.add_theme_stylebox_override(
		"panel",
		UiTheme.make_slot_style(UiTheme.BRASS_BORDER, Color(0.04, 0.05, 0.08, 0.95), 1)
	)
	dhead.add_child(_detail_icon_frame)

	_detail_icon = TextureRect.new()
	_detail_icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_detail_icon.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_detail_icon.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_detail_icon.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_detail_icon.offset_left = 2.0
	_detail_icon.offset_top = 2.0
	_detail_icon.offset_right = -2.0
	_detail_icon.offset_bottom = -2.0
	_detail_icon_frame.add_child(_detail_icon)

	var dtitle_col := VBoxContainer.new()
	dtitle_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	dtitle_col.add_theme_constant_override("separation", 0)
	dhead.add_child(dtitle_col)

	_detail_name = Label.new()
	_detail_name.text = "Selecciona un nodo"
	_detail_name.add_theme_font_size_override("font_size", 10)
	_detail_name.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT)
	_detail_name.clip_text = true
	_detail_name.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_detail_name.custom_minimum_size = Vector2(0.0, 15.0)
	dtitle_col.add_child(_detail_name)

	var tag_row := HBoxContainer.new()
	tag_row.add_theme_constant_override("separation", 5)
	dtitle_col.add_child(tag_row)

	_detail_kind_label = Label.new()
	_detail_kind_label.text = ""
	_detail_kind_label.add_theme_font_size_override("font_size", 7)
	_detail_kind_label.add_theme_color_override("font_color", UiTheme.TEXT_PARCHMENT)
	tag_row.add_child(_detail_kind_label)

	_detail_dmg_label = Label.new()
	_detail_dmg_label.text = ""
	_detail_dmg_label.add_theme_font_size_override("font_size", 7)
	tag_row.add_child(_detail_dmg_label)

	# Rank row with pips
	var rank_row := HBoxContainer.new()
	rank_row.add_theme_constant_override("separation", 5)
	rank_row.custom_minimum_size = Vector2(0.0, 12.0)
	dvbox.add_child(rank_row)

	_detail_rank_label = Label.new()
	_detail_rank_label.text = ""
	_detail_rank_label.add_theme_font_size_override("font_size", 8)
	_detail_rank_label.add_theme_color_override("font_color", UiTheme.TEXT_PARCHMENT)
	rank_row.add_child(_detail_rank_label)

	_detail_pips_row = HBoxContainer.new()
	_detail_pips_row.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_detail_pips_row.add_theme_constant_override("separation", 2)
	rank_row.add_child(_detail_pips_row)

	dvbox.add_child(UiTheme.make_divider(Color(0.62, 0.50, 0.28, 0.36)))

	_detail_scroll = ScrollContainer.new()
	_detail_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_detail_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	dvbox.add_child(_detail_scroll)
	_detail_scroll.resized.connect(_fit_detail_text)
	var text_box := VBoxContainer.new()
	text_box.custom_minimum_size = Vector2(DETAIL_TEXT_WIDTH, 0.0)
	text_box.add_theme_constant_override("separation", 4)
	_detail_scroll.add_child(text_box)

	_detail_desc = _wrapped_label(UiTheme.TEXT_PARCHMENT)
	text_box.add_child(_detail_desc)
	_detail_mastery = _wrapped_label(UiTheme.AETHER_GOLD)
	text_box.add_child(_detail_mastery)

	_detail_stats_box = VBoxContainer.new()
	_detail_stats_box.add_theme_constant_override("separation", 1)
	text_box.add_child(_detail_stats_box)

	_detail_req_label = Label.new()
	_detail_req_label.custom_minimum_size = Vector2(0.0, 11.0)
	_detail_req_label.clip_text = true
	_detail_req_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_detail_req_label.add_theme_font_size_override("font_size", 7)
	_detail_req_label.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	dvbox.add_child(_detail_req_label)

	_invest_btn = Button.new()
	_invest_btn.text = "MEJORAR"
	_invest_btn.custom_minimum_size = Vector2(0.0, 21.0)
	_invest_btn.add_theme_font_size_override("font_size", 9)
	UiTheme.style_button(_invest_btn, UiTheme.BRASS_BRIGHT, true, 6, 2)
	_invest_btn.pressed.connect(_on_invest_pressed)
	dvbox.add_child(_invest_btn)

	_build_equip_bar(root)
	_build_respec_confirm()


func _build_equip_bar(root: VBoxContainer) -> void:
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 4)
	root.add_child(bar)

	_points_badge_panel = PanelContainer.new()
	_points_badge_panel.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bar.add_child(_points_badge_panel)
	_points_label = Label.new()
	_points_label.custom_minimum_size = Vector2(54.0, 0.0)
	_points_label.clip_text = true
	_points_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_points_label.add_theme_font_size_override("font_size", 9)
	_points_badge_panel.add_child(_points_label)

	var gap := Control.new()
	gap.custom_minimum_size = Vector2(6.0, 0.0)
	bar.add_child(gap)

	for i: int in range(SkillTreeState.ACTIVE_SLOT_COUNT):
		if i == SkillTreeState.MAIN_SLOT_COUNT:
			_extra_gap = Control.new()
			_extra_gap.custom_minimum_size = Vector2(2.0, 0.0)
			bar.add_child(_extra_gap)
		var cell := Panel.new()
		cell.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		cell.custom_minimum_size = Vector2(EQUIP_SLOT_SIZE, EQUIP_SLOT_SIZE)
		cell.mouse_filter = Control.MOUSE_FILTER_STOP
		cell.set_drag_forwarding(_drag_from_slot.bind(i, cell), _can_drop_on_slot.bind(i), _drop_on_slot.bind(i))
		cell.gui_input.connect(_on_slot_input.bind(i))
		cell.mouse_entered.connect(func() -> void: _set_hover(GameState.skill_tree.get_equipped_skill_id(i)))
		cell.mouse_exited.connect(func() -> void:
			_drop_hover = -1
			_set_hover("")
			_refresh_slots()
		)
		bar.add_child(cell)

		var ico := _make_icon()
		ico.offset_left = 7.0
		ico.offset_top = 10.0
		ico.offset_right = -5.0
		ico.offset_bottom = -2.0
		cell.add_child(ico)

		var key := Label.new()
		key.mouse_filter = Control.MOUSE_FILTER_IGNORE
		key.position = Vector2(2.0, -2.0)
		key.add_theme_font_size_override("font_size", 7)
		key.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT)
		key.add_theme_color_override("font_outline_color", Color(0.03, 0.03, 0.05))
		key.add_theme_constant_override("outline_size", 3)
		cell.add_child(key)
		_slot_cells.append(cell)
		_slot_keys.append(key)
		_slot_icons.append(ico)

	_slot_hint = Label.new()
	_slot_hint.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slot_hint.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_slot_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_slot_hint.clip_text = true
	_slot_hint.add_theme_font_size_override("font_size", 7)
	_slot_hint.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	bar.add_child(_slot_hint)

	var respec_col := VBoxContainer.new()
	respec_col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	respec_col.add_theme_constant_override("separation", 1)
	bar.add_child(respec_col)

	_respec_btn = Button.new()
	_respec_btn.name = "RespecSkillsButton"
	_respec_btn.text = "Reiniciar"
	_respec_btn.custom_minimum_size = Vector2(124.0, 18.0)
	_respec_btn.clip_text = true
	_respec_btn.add_theme_font_size_override("font_size", 8)
	UiTheme.style_button(_respec_btn, UiTheme.TESLA_CYAN, false, 6, 1)
	_respec_btn.pressed.connect(_on_respec_pressed)
	respec_col.add_child(_respec_btn)

	_respec_status_lbl = Label.new()
	_respec_status_lbl.custom_minimum_size = Vector2(124.0, 9.0)
	_respec_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_respec_status_lbl.clip_text = true
	_respec_status_lbl.add_theme_font_size_override("font_size", 7)
	_respec_status_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	respec_col.add_child(_respec_status_lbl)


func _build_respec_confirm() -> void:
	_confirm_scrim = ColorRect.new()
	_confirm_scrim.name = "RespecConfirmOverlay"
	_confirm_scrim.visible = false
	_confirm_scrim.z_index = 1
	_confirm_scrim.color = Color(0.015, 0.018, 0.032, 0.78)
	_confirm_scrim.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_confirm_scrim)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_confirm_scrim.add_child(center)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(292.0, 0.0)
	card.add_theme_stylebox_override(
		"panel",
		UiTheme.make_ornate_panel(UiTheme.TESLA_CYAN, Color(0.052, 0.062, 0.098, 0.99), 12, 9)
	)
	center.add_child(card)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 6)
	card.add_child(vbox)

	var heading := Label.new()
	heading.text = "Reiniciar habilidades"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 11)
	heading.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT)
	vbox.add_child(heading)

	vbox.add_child(UiTheme.make_divider(Color(0.26, 0.96, 0.90, 0.40)))

	_confirm_body = Label.new()
	_confirm_body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm_body.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_confirm_body.custom_minimum_size = Vector2(260.0, 0.0)
	_confirm_body.add_theme_font_size_override("font_size", 8)
	_confirm_body.add_theme_color_override("font_color", UiTheme.TEXT_PARCHMENT)
	vbox.add_child(_confirm_body)

	_confirm_cost = Label.new()
	_confirm_cost.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_confirm_cost.add_theme_font_size_override("font_size", 9)
	_confirm_cost.add_theme_color_override("font_color", UiTheme.TESLA_CYAN)
	vbox.add_child(_confirm_cost)

	var btns := HBoxContainer.new()
	btns.alignment = BoxContainer.ALIGNMENT_CENTER
	btns.add_theme_constant_override("separation", 8)
	vbox.add_child(btns)

	_confirm_yes_btn = Button.new()
	_confirm_yes_btn.name = "RespecSkillsConfirmButton"
	_confirm_yes_btn.text = "Confirmar"
	_confirm_yes_btn.custom_minimum_size = Vector2(92.0, 21.0)
	_confirm_yes_btn.add_theme_font_size_override("font_size", 9)
	UiTheme.style_button(_confirm_yes_btn, UiTheme.TESLA_CYAN, true, 6, 2)
	_confirm_yes_btn.pressed.connect(_on_confirm_respec_pressed)
	btns.add_child(_confirm_yes_btn)

	_confirm_no_btn = Button.new()
	_confirm_no_btn.name = "RespecSkillsCancelButton"
	_confirm_no_btn.text = "Cancelar"
	_confirm_no_btn.custom_minimum_size = Vector2(82.0, 21.0)
	_confirm_no_btn.add_theme_font_size_override("font_size", 9)
	UiTheme.style_button(_confirm_no_btn, UiTheme.BRASS_BORDER, false, 6, 2)
	_confirm_no_btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click")
		_hide_respec_confirm()
	)
	btns.add_child(_confirm_no_btn)


static func _wrapped_label(color: Color) -> Label:
	var lbl := Label.new()
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.custom_minimum_size = Vector2(DETAIL_TEXT_WIDTH, 0.0)
	lbl.add_theme_font_size_override("font_size", 8)
	lbl.add_theme_color_override("font_color", color)
	return lbl


static func _make_icon() -> TextureRect:
	var ico := TextureRect.new()
	ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ico.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	ico.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return ico


# --- Equipar: arrastrar, clic y clic derecho -------------------------------------

## Habilidad activa y aprendida: la única que se puede equipar.
func _is_equippable(id: String) -> bool:
	var node: SkillNodeDefinition = SkillTreeDatabase.get_node(id)
	return node != null and node.is_active and GameState.get_skill_rank(id) > 0


func _drag_payload(id: String, from_slot: int, source: Control) -> Variant:
	if not _is_equippable(id):
		return null
	var holder := Control.new()
	var ico := TextureRect.new()
	ico.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	ico.texture = PixelArtFactory.get_skill_icon(SkillTreeDatabase.get_node(id).icon_id)
	ico.position = Vector2(-10.0, -10.0)
	ico.size = Vector2(20.0, 20.0)
	holder.add_child(ico)
	source.set_drag_preview(holder)
	return {"skill": id, "from_slot": from_slot}


func _drag_from_node(_at: Vector2, id: String, source: Control) -> Variant:
	return _drag_payload(id, -1, source)


func _drag_from_slot(_at: Vector2, slot_idx: int, source: Control) -> Variant:
	return _drag_payload(GameState.skill_tree.get_equipped_skill_id(slot_idx), slot_idx, source)


func _can_drop_on_slot(_at: Vector2, data: Variant, slot_idx: int) -> bool:
	var ok: bool = data is Dictionary and (data as Dictionary).has("skill")
	if ok and _drop_hover != slot_idx:
		_drop_hover = slot_idx
		_refresh_slots()
	return ok


func _drop_on_slot(_at: Vector2, data: Variant, slot_idx: int) -> void:
	_drop_hover = -1
	_equip(str((data as Dictionary)["skill"]), slot_idx)


## Soltar una habilidad equipada sobre el árbol la quita de la barra.
func _can_drop_on_graph(_at: Vector2, data: Variant) -> bool:
	return data is Dictionary and int((data as Dictionary).get("from_slot", -1)) >= 0


func _drop_on_graph(_at: Vector2, data: Variant) -> void:
	_equip("", int((data as Dictionary)["from_slot"]))


func _on_slot_input(event: InputEvent, slot_idx: int) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null:
		return
	if mb.pressed and mb.button_index == MOUSE_BUTTON_RIGHT:
		if GameState.skill_tree.get_equipped_skill_id(slot_idx) != "":
			_equip("", slot_idx)
	elif not mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		# Al soltar, no al pulsar: así el mismo botón sirve para arrastrar.
		if not Rect2(Vector2.ZERO, _slot_cells[slot_idx].size).has_point(mb.position):
			return
		if _is_equippable(_selected_node_id):
			_equip(_selected_node_id, slot_idx)


func _equip(id: String, slot_idx: int) -> void:
	SoundManager.play_sfx("ui_click")
	GameState.equip_active_skill(id, slot_idx)
	refresh()


func _refresh_slots() -> void:
	var st: SkillTreeState = GameState.skill_tree
	var can_place: bool = _is_equippable(_selected_node_id)
	var wide: bool = SkillKeys.extra_enabled()
	var hint: String = "Clic en un hueco para colocarla\nClic derecho para quitar" if can_place else "Arrastra aquí tus habilidades\nClic derecho para quitar"
	_extra_gap.visible = wide
	for i: int in range(_slot_cells.size()):
		_slot_cells[i].visible = i < SkillKeys.slot_count()
		_slot_cells[i].custom_minimum_size = Vector2.ONE * (EQUIP_SLOT_SMALL if wide else EQUIP_SLOT_SIZE)
		_slot_cells[i].tooltip_text = hint if wide else ""
		_slot_keys[i].text = SkillKeys.label(i)
		var id: String = st.get_equipped_skill_id(i)
		var node: SkillNodeDefinition = SkillTreeDatabase.get_node(id) if id != "" else null
		var border: Color = Color(0.40, 0.44, 0.55, 0.9)
		if node != null:
			border = SkillTreeDatabase.get_tree(node.tree_id).theme_color
		if _drop_hover == i:
			border = Color.WHITE
		elif node != null and id == _selected_node_id:
			border = UiTheme.BRASS_BRIGHT
		var bright: bool = _drop_hover == i or (node != null and id == _selected_node_id)
		_slot_cells[i].add_theme_stylebox_override("panel", _flat_box(border, Color(0.05, 0.058, 0.09, 0.98), 2 if bright else 1, 2))
		_slot_icons[i].texture = PixelArtFactory.get_skill_icon(node.icon_id) if node != null else null
	_slot_hint.text = "" if wide else hint


func _set_hover(id: String) -> void:
	if _hover_node_id == id:
		return
	_hover_node_id = id
	_refresh_detail_card()


func _select(id: String) -> void:
	SoundManager.play_sfx("ui_click")
	_selected_node_id = id
	for nid: String in _node_widgets:
		_style_node(nid)
	_refresh_detail_card()
	_refresh_slots()


func refresh() -> void:
	_trees = SkillTreeDatabase.get_all_trees()
	if _selected_tree_id == "" and not _trees.is_empty():
		_selected_tree_id = _trees[0].id

	var unspent: int = GameState.skill_tree.unspent_skill_points if GameState.skill_tree != null else 0
	_points_label.text = "Puntos: %d" % unspent
	if unspent > 0:
		_points_badge_panel.add_theme_stylebox_override(
			"panel",
			UiTheme.make_sub_panel(UiTheme.AETHER_GOLD, Color(0.14, 0.11, 0.05, 0.96), 6, 2)
		)
		_points_label.add_theme_color_override("font_color", UiTheme.AETHER_GOLD)
	else:
		_points_badge_panel.add_theme_stylebox_override(
			"panel",
			UiTheme.make_sub_panel(Color(0.32, 0.34, 0.42, 0.72), Color(0.06, 0.07, 0.10, 0.92), 6, 2)
		)
		_points_label.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)

	_rebuild_tabs()
	_hover_node_id = ""
	_rebuild_graph()
	_refresh_detail_card()
	_refresh_slots()
	_refresh_respec_state()


func _refresh_respec_state() -> void:
	if _respec_btn == null:
		return
	var info: Dictionary = GameState.can_respec_skills()
	var ok: bool = bool(info["ok"])
	var spent: int = int(info["spent"])
	var cost: int = int(info["cost"])
	var reason: String = str(info["reason"])
	if spent <= 0:
		_respec_btn.text = "Reiniciar"
		_respec_status_lbl.text = "Sin puntos gastados"
		_respec_status_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	else:
		_respec_btn.text = "Reiniciar · Gratis" if cost == 0 else "Reiniciar · %d Esq." % cost
		if not ok:
			var short_reason: String = reason
			if reason.begins_with("Bloqueado:"):
				short_reason = "Enemigos cerca"
			elif reason.contains("jefe"):
				short_reason = "En combate (jefe)"
			elif reason.contains("combate") or reason.contains("caído"):
				short_reason = "En combate"
			_respec_status_lbl.text = short_reason
			_respec_status_lbl.add_theme_color_override("font_color", Color("#FF94A0"))
		elif cost == 0:
			_respec_status_lbl.text = "1.er reinicio gratis"
			_respec_status_lbl.add_theme_color_override("font_color", UiTheme.AETHER_GOLD)
		else:
			_respec_status_lbl.text = "Tienes %d Esq." % GameState.shards
			_respec_status_lbl.add_theme_color_override("font_color", Color("#9BE8C8"))
	_respec_btn.disabled = not ok
	_respec_btn.tooltip_text = reason if not ok else ("Recupera %d %s" % [spent, "punto" if spent == 1 else "puntos"])
	if _confirm_scrim != null and _confirm_scrim.visible and not ok:
		_hide_respec_confirm()


func _on_respec_pressed() -> void:
	var info: Dictionary = GameState.can_respec_skills()
	if not bool(info["ok"]):
		SoundManager.play_sfx("shop_deny")
		EventBus.toast_message.emit(str(info["reason"]), Color("#FF8A94"))
		_refresh_respec_state()
		return
	SoundManager.play_sfx("ui_click")
	var spent: int = int(info["spent"])
	var cost: int = int(info["cost"])
	var pts_txt: String = "1 punto de habilidad" if spent == 1 else "%d puntos de habilidad" % spent
	_confirm_body.text = "Recuperarás %s.\nSe vaciarán las ranuras activas y efectos en curso." % pts_txt
	if cost == 0:
		_confirm_cost.text = "Coste: Gratis (primer reinicio hasta nv. %d)" % GameState.RESPEC_FREE_MAX_LEVEL
		_confirm_cost.add_theme_color_override("font_color", Color("#7CFF9E"))
	else:
		_confirm_cost.text = "Coste: %d Esquirlas (tienes %d)" % [cost, GameState.shards]
		_confirm_cost.add_theme_color_override("font_color", UiTheme.TESLA_CYAN)
	_confirm_scrim.visible = true


func _hide_respec_confirm() -> void:
	if _confirm_scrim != null:
		_confirm_scrim.visible = false


func _on_confirm_respec_pressed() -> void:
	var res: Dictionary = GameState.respec_skills()
	_hide_respec_confirm()
	if bool(res["ok"]):
		SoundManager.play_sfx("emerald_chime")
		var refunded: int = int(res["refunded"])
		var msg: String = "Habilidades reiniciadas (+%d %s)" % [refunded, "punto" if refunded == 1 else "puntos"]
		EventBus.toast_message.emit(msg, UiTheme.TESLA_CYAN)
	else:
		SoundManager.play_sfx("shop_deny")
		EventBus.toast_message.emit(str(res["reason"]), Color("#FF8A94"))
	refresh()


static func _flat_box(border: Color, bg: Color, width: int, radius: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(width)
	sb.set_corner_radius_all(radius)
	sb.anti_aliasing = false
	return sb


func _rebuild_tabs() -> void:
	for child in _tabs_row.get_children():
		_tabs_row.remove_child(child)
		child.queue_free()

	var st: SkillTreeState = GameState.skill_tree
	for tree in _trees:
		if tree == null:
			continue
		var tid: String = tree.id
		var is_sel: bool = (tid == _selected_tree_id)
		var spent: int = st.get_tree_points(tid) if st != null else 0
		var accent: Color = tree.theme_color if is_sel else Color(tree.theme_color.r * 0.65, tree.theme_color.g * 0.65, tree.theme_color.b * 0.65, 0.62)

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(72.0, 20.0)
		var bg: Color = Color(0.12, 0.13, 0.19, 0.98) if is_sel else Color(0.058, 0.066, 0.098, 0.90)
		var sb_norm := _flat_box(accent, bg, 2 if is_sel else 1, 2)
		var sb_hov := _flat_box(tree.theme_color.lightened(0.18), bg.lightened(0.12), 2 if is_sel else 1, 2)
		btn.focus_mode = Control.FOCUS_NONE
		btn.add_theme_stylebox_override("normal", sb_norm)
		btn.add_theme_stylebox_override("hover", sb_hov)
		btn.add_theme_stylebox_override("pressed", sb_hov)

		var inner := HBoxContainer.new()
		inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
		inner.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		inner.offset_left = 2.0
		inner.offset_right = -2.0
		inner.alignment = BoxContainer.ALIGNMENT_CENTER
		inner.add_theme_constant_override("separation", 2)
		btn.add_child(inner)

		var ico := TextureRect.new()
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ico.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ico.custom_minimum_size = Vector2(12.0, 12.0)
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.texture = PixelArtFactory.get_skill_icon(tree.icon_id)
		inner.add_child(ico)

		var lbl := Label.new()
		lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		lbl.text = "%s %d" % [tree.display_name, spent] if spent > 0 else tree.display_name
		lbl.add_theme_font_size_override("font_size", 8)
		lbl.add_theme_color_override("font_color", tree.theme_color if is_sel else UiTheme.TEXT_PARCHMENT)
		inner.add_child(lbl)

		btn.pressed.connect(func() -> void:
			if _selected_tree_id != tid:
				SoundManager.play_sfx("ui_click")
			_selected_tree_id = tid
			var tdef: SkillTreeDefinition = SkillTreeDatabase.get_tree(tid)
			if tdef != null and not tdef.nodes.is_empty() and tdef.nodes[0] != null:
				_selected_node_id = tdef.nodes[0].id
			refresh()
		)
		_tabs_row.add_child(btn)


func _rebuild_graph() -> void:
	for child in _graph_canvas.get_children():
		_graph_canvas.remove_child(child)
		child.queue_free()
	_node_widgets.clear()

	var tree: SkillTreeDefinition = SkillTreeDatabase.get_tree(_selected_tree_id)
	_graph_canvas.tree_def = tree
	_graph_canvas.node_positions.clear()
	if tree == null:
		_graph_canvas.queue_redraw()
		return

	var st: SkillTreeState = GameState.skill_tree
	var selected_in_tree: bool = false
	for n in tree.nodes:
		if n != null and n.id == _selected_node_id:
			selected_in_tree = true
			break
	if not selected_in_tree and not tree.nodes.is_empty() and tree.nodes[0] != null:
		_selected_node_id = tree.nodes[0].id

	for node in tree.nodes:
		if node == null:
			continue

		var npos: Vector2 = cell_pos(node.tier, node.col)
		_graph_canvas.node_positions[node.id] = npos

		var cur_rank: int = st.get_rank(node.id) if st != null else 0
		var can_inv: bool = st != null and bool(st.can_invest(node.id).get("ok", false))
		var eq_slot: int = st.get_equipped_slot_for(node.id) if st != null else -1

		var cell := Panel.new()
		cell.position = npos
		cell.size = Vector2(NODE_SIZE, NODE_SIZE)
		cell.mouse_filter = Control.MOUSE_FILTER_STOP
		_node_widgets[node.id] = cell
		_style_node(node.id)
		_graph_canvas.add_child(cell)

		var ico := TextureRect.new()
		ico.mouse_filter = Control.MOUSE_FILTER_IGNORE
		ico.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		ico.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		ico.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		ico.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		ico.offset_left = 7.0
		ico.offset_top = 7.0
		ico.offset_right = -7.0
		ico.offset_bottom = -7.0
		ico.texture = PixelArtFactory.get_skill_icon(node.icon_id)
		if cur_rank <= 0 and not can_inv:
			ico.modulate = Color(0.55, 0.58, 0.68, 0.72)
		elif cur_rank <= 0:
			ico.modulate = Color(0.86, 0.90, 0.96, 0.92)
		else:
			ico.modulate = Color(1.0, 1.0, 1.0, 1.0)
		cell.add_child(ico)

		# Equipped hotkey badge top-left
		if node.is_active and eq_slot >= 0:
			var eq_bg := PanelContainer.new()
			eq_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			eq_bg.position = Vector2(-6.0, -6.0)
			eq_bg.add_theme_stylebox_override(
				"panel",
				UiTheme.make_slot_style(UiTheme.BRASS_BRIGHT, Color(0.08, 0.09, 0.14, 0.98), 1)
			)
			var eq_lbl := Label.new()
			eq_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			eq_lbl.text = SkillKeys.label(eq_slot)
			eq_lbl.add_theme_font_size_override("font_size", 7)
			eq_lbl.add_theme_color_override("font_color", UiTheme.TESLA_CYAN)
			eq_bg.add_child(eq_lbl)
			cell.add_child(eq_bg)

		# Rangos: un punto por nivel, bajo el nodo
		var pip_w: float = 5.0
		var pips_w: float = float(node.max_rank) * (pip_w + 2.0) - 2.0
		for i: int in range(node.max_rank):
			var pip := ColorRect.new()
			pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
			pip.position = Vector2(roundf((NODE_SIZE - pips_w) * 0.5) + float(i) * (pip_w + 2.0), NODE_SIZE + 4.0)
			pip.size = Vector2(pip_w, 2.0)
			pip.color = UiTheme.AETHER_GOLD if i < cur_rank else Color(0.26, 0.29, 0.38)
			cell.add_child(pip)

		var nid: String = node.id
		# La selección no reconstruye el árbol: el nodo pulsado puede ser el origen de un arrastre.
		cell.gui_input.connect(func(ev: InputEvent) -> void:
			var mb: InputEventMouseButton = ev as InputEventMouseButton
			if mb == null or not mb.pressed:
				return
			if mb.button_index == MOUSE_BUTTON_LEFT:
				_select(nid)
			elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN or mb.button_index == MOUSE_BUTTON_WHEEL_UP:
				_detail_scroll.scroll_vertical += 12 if mb.button_index == MOUSE_BUTTON_WHEEL_DOWN else -12
		)
		cell.mouse_entered.connect(_set_hover.bind(nid))
		cell.mouse_exited.connect(_set_hover.bind(""))
		cell.set_drag_forwarding(_drag_from_node.bind(nid, cell), _can_drop_on_graph, _drop_on_graph)

	if not selected_in_tree and not tree.nodes.is_empty() and tree.nodes[0] != null:
		_selected_node_id = tree.nodes[0].id

	_graph_canvas.queue_redraw()


## Cuadrado = activa, redondo = pasiva. Dorado = rango máximo; color del árbol = aprendida.
func _style_node(id: String) -> void:
	var node: SkillNodeDefinition = SkillTreeDatabase.get_node(id)
	var tree: SkillTreeDefinition = SkillTreeDatabase.get_tree(node.tree_id)
	var rank: int = GameState.get_skill_rank(id)
	var border := Color(0.32, 0.36, 0.46, 0.85)
	var bg := Color(0.05, 0.058, 0.09)
	var width: int = 1
	if rank >= node.max_rank:
		border = UiTheme.BRASS_BRIGHT
		bg = Color(0.13, 0.11, 0.07)
		width = 2
	elif rank > 0:
		border = tree.theme_color
		bg = Color(0.09, 0.11, 0.16)
		width = 2
	elif bool(GameState.skill_tree.can_invest(id).get("ok", false)):
		border = tree.accent_color
		bg = Color(0.075, 0.092, 0.14)
	elif node.is_active:
		border = Color(UiTheme.BRASS_BORDER, 0.62)
	if id == _selected_node_id:
		border = Color.WHITE
		width = 2
	(_node_widgets[id] as Panel).add_theme_stylebox_override("panel", _flat_box(border, bg, width, 2 if node.is_active else int(NODE_SIZE * 0.5)))


## Letra 8 y, si no cabe, 7. Lo que aún sobre se lee con la rueda.
func _fit_detail_text() -> void:
	_detail_scroll.scroll_vertical = 0
	var labels: Array[Node] = [_detail_desc, _detail_mastery]
	labels.append_array(_detail_stats_box.get_children())
	for font_size: int in [8, 7]:
		var need: float = -4.0
		for lbl: Label in labels:
			if not lbl.visible or lbl.text == "":
				continue
			lbl.add_theme_font_size_override("font_size", font_size)
			need += lbl.get_theme_font("font").get_multiline_string_size(lbl.text, HORIZONTAL_ALIGNMENT_LEFT, DETAIL_TEXT_WIDTH, font_size).y + 4.0
		if need <= _detail_scroll.size.y:
			break
	var wide: float = _detail_name.get_theme_font("font").get_string_size(_detail_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, 10).x
	_detail_name.add_theme_font_size_override("font_size", 10 if wide <= _detail_name.size.x else 8)


func _refresh_detail_card() -> void:
	for child in _detail_pips_row.get_children():
		_detail_pips_row.remove_child(child)
		child.queue_free()
	for child in _detail_stats_box.get_children():
		_detail_stats_box.remove_child(child)
		child.queue_free()

	var node: SkillNodeDefinition = SkillTreeDatabase.get_node(_hover_node_id if _hover_node_id != "" else _selected_node_id)
	var st: SkillTreeState = GameState.skill_tree
	if node == null or st == null:
		_detail_icon.texture = PixelArtFactory.get_skill_icon("skill_empty")
		_detail_name.text = "Selecciona un nodo"
		_detail_kind_label.text = ""
		_detail_dmg_label.text = ""
		_detail_rank_label.text = ""
		_detail_desc.text = "Elige una habilidad o pasiva del grimorio."
		_detail_mastery.visible = false
		_detail_req_label.text = ""
		_invest_btn.disabled = true
		_fit_detail_text()
		return

	var tree: SkillTreeDefinition = SkillTreeDatabase.get_tree(node.tree_id)
	var tcol: Color = tree.theme_color if tree != null else UiTheme.BRASS_BRIGHT
	var dt_col: Color = GameEnums.damage_type_color(node.damage_type)
	var cur_rank: int = st.get_rank(node.id)

	_detail_icon.texture = PixelArtFactory.get_skill_icon(node.icon_id)
	_detail_icon_frame.add_theme_stylebox_override(
		"panel",
		UiTheme.make_slot_style(tcol if cur_rank > 0 else UiTheme.BRASS_BORDER, Color(0.04, 0.05, 0.08, 0.96), 2 if node.is_active else 1)
	)
	_detail_name.text = node.display_name
	_detail_name.add_theme_color_override("font_color", tcol)
	_detail_kind_label.text = "Activa" if node.is_active else "Pasiva"
	_detail_kind_label.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT if node.is_active else UiTheme.TESLA_CYAN)
	_detail_dmg_label.text = "· %s" % GameEnums.damage_type_name(node.damage_type)
	_detail_dmg_label.add_theme_color_override("font_color", dt_col)

	_detail_rank_label.text = "Rango %d/%d" % [cur_rank, node.max_rank]
	for p_i: int in range(node.max_rank):
		var pip := ColorRect.new()
		pip.custom_minimum_size = Vector2(7.0, 5.0)
		pip.color = UiTheme.AETHER_GOLD if p_i < cur_rank else Color(0.20, 0.22, 0.30, 0.85)
		_detail_pips_row.add_child(pip)

	_detail_desc.text = node.description
	_detail_mastery.visible = node.mastery_text != ""
	_detail_mastery.text = "★ Maestría: %s" % node.mastery_text
	_detail_mastery.add_theme_color_override("font_color", UiTheme.AETHER_GOLD if cur_rank >= node.max_rank else Color(0.55, 0.52, 0.45))

	if node.is_active:
		var mana_lbl := Label.new()
		mana_lbl.text = "%d maná  ·  %.1fs de espera" % [roundi(SkillTuning.paid_cost(node.mana_cost, GameState.get_tag_rank("mana_efficiency"))), node.cooldown]
		mana_lbl.add_theme_font_size_override("font_size", 8)
		mana_lbl.add_theme_color_override("font_color", UiTheme.ARCANE_BLUE)
		_detail_stats_box.add_child(mana_lbl)

	else:
		if node.passive_bonuses_per_rank != null:
			var blines: Array[String] = node.passive_bonuses_per_rank.get_summary_lines()
			for bl: String in blines:
				var slbl := Label.new()
				slbl.text = "%s / rango" % bl
				slbl.add_theme_font_size_override("font_size", 8)
				slbl.add_theme_color_override("font_color", Color("#9BE8C8"))
				_detail_stats_box.add_child(slbl)

	var can_res: Dictionary = st.can_invest(node.id)
	var can_inv: bool = bool(can_res.get("ok", false))
	var reason: String = String(can_res.get("reason", ""))
	if can_inv:
		_detail_req_label.text = ""
		_detail_req_label.add_theme_color_override("font_color", Color("#88F0C4"))
	elif cur_rank >= node.max_rank:
		_detail_req_label.text = ""
		_detail_req_label.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT)
	else:
		_detail_req_label.text = reason
		_detail_req_label.add_theme_color_override("font_color", Color("#E8929A"))

	_invest_btn.disabled = not can_inv
	_invest_btn.text = "RANGO MÁXIMO" if cur_rank >= node.max_rank else "MEJORAR"
	_fit_detail_text()


func _on_invest_pressed() -> void:
	if _selected_node_id == "":
		return
	var node: SkillNodeDefinition = SkillTreeDatabase.get_node(_selected_node_id)
	var res: Dictionary = GameState.invest_skill_point(_selected_node_id)
	if bool(res.get("ok", false)):
		var bound_slot: int = int(res.get("auto_bound_slot", -1))
		var new_rank: int = GameState.get_skill_rank(_selected_node_id)
		var nname: String = node.display_name if node != null else _selected_node_id
		if bound_slot >= 0:
			EventBus.toast_message.emit(
				"¡%s aprendida! Asignada a %s" % [nname, SkillKeys.place_name(bound_slot)],
				UiTheme.AETHER_GOLD
			)
		else:
			EventBus.toast_message.emit(
				"¡%s (Rango %d)!" % [nname, new_rank],
				UiTheme.TESLA_CYAN
			)
	else:
		var rsn: String = String(res.get("reason", "No disponible"))
		EventBus.toast_message.emit(rsn, Color("#FF8A94"))
	refresh()
