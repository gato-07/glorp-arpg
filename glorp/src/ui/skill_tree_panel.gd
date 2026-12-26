class_name SkillTreePanel
extends PanelContainer

signal closed()

const PANEL_WIDTH: float = 508.0
const PANEL_HEIGHT: float = 270.0
## El árbol crece de izquierda a derecha: tier = columna en pantalla, col = fila.
const NODE_SIZE: float = 30.0
const GRAPH_WIDTH: float = 284.0
const GRAPH_HEIGHT: float = 176.0
const SLOT_LABELS: Array[String] = ["RMB", "Q", "R"]

var _trees: Array[SkillTreeDefinition] = []
var _selected_tree_id: String = ""
var _selected_node_id: String = ""
var _anim_time: float = 0.0

var _points_badge_panel: PanelContainer
var _points_label: Label
var _tabs_row: HFlowContainer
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
var _detail_desc: Label
var _detail_stats_box: VBoxContainer
var _detail_req_label: Label
var _invest_btn: Button
var _assign_container: VBoxContainer
var _assign_buttons: Array[Button] = []


class _SkillGraphCanvas:
	extends Control

	var tree_def: SkillTreeDefinition = null
	var node_positions: Dictionary = {}
	var anim_time: float = 0.0
	var node_half: float = NODE_SIZE * 0.5

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = true

	func _draw() -> void:
		if tree_def == null or GameState.skill_tree == null:
			return
		var st: SkillTreeState = GameState.skill_tree
		var pulse: float = 0.5 + 0.5 * sin(anim_time * 3.8)
		var half := Vector2(node_half, node_half)

		for node: SkillNodeDefinition in tree_def.nodes:
			if node == null or not node_positions.has(node.id):
				continue
			var dst: Vector2 = (node_positions[node.id] as Vector2) + half
			for req_id: String in node.required_nodes:
				if not node_positions.has(req_id):
					continue
				var src: Vector2 = (node_positions[req_id] as Vector2) + half
				var line_col := Color(0.24, 0.27, 0.35, 1.0)
				if st.get_rank(node.id) > 0 and st.get_rank(req_id) > 0:
					line_col = tree_def.theme_color
				elif st.get_rank(req_id) > 0:
					line_col = Color(0.24, 0.27, 0.35).lerp(tree_def.theme_color, 0.55)
				draw_line(src, dst, Color(0.0, 0.0, 0.0, 0.55), 4.0)
				draw_line(src, dst, line_col, 2.0)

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
	refresh()


func _exit_tree() -> void:
	if EventBus.skill_tree_changed.is_connected(refresh):
		EventBus.skill_tree_changed.disconnect(refresh)
	if EventBus.skill_slots_changed.is_connected(refresh):
		EventBus.skill_slots_changed.disconnect(refresh)


func _process(delta: float) -> void:
	if not visible:
		return
	_anim_time += delta
	if _graph_canvas != null:
		_graph_canvas.anim_time = _anim_time
		_graph_canvas.queue_redraw()


func _connect_signals() -> void:
	if not EventBus.skill_tree_changed.is_connected(refresh):
		EventBus.skill_tree_changed.connect(refresh)
	if not EventBus.skill_slots_changed.is_connected(refresh):
		EventBus.skill_slots_changed.connect(refresh)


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
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT)
	title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	title.add_theme_constant_override("shadow_offset_x", 1)
	title.add_theme_constant_override("shadow_offset_y", 1)
	header.add_child(title)

	_points_badge_panel = PanelContainer.new()
	_points_badge_panel.add_theme_stylebox_override(
		"panel",
		UiTheme.make_sub_panel(UiTheme.BRASS_BRIGHT, Color(0.11, 0.09, 0.05, 0.96), 6, 2)
	)
	header.add_child(_points_badge_panel)

	_points_label = Label.new()
	_points_label.text = "Puntos: 0"
	_points_label.add_theme_font_size_override("font_size", 9)
	_points_label.add_theme_color_override("font_color", UiTheme.AETHER_GOLD)
	_points_badge_panel.add_child(_points_label)

	var close_btn := UiTheme.make_close_button()
	close_btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click")
		visible = false
		closed.emit()
	)
	header.add_child(close_btn)

	# Dynamic Tree Tabs Row (wraps cleanly for 6+ trees)
	_tabs_row = HFlowContainer.new()
	_tabs_row.alignment = FlowContainer.ALIGNMENT_CENTER
	_tabs_row.add_theme_constant_override("h_separation", 3)
	_tabs_row.add_theme_constant_override("v_separation", 3)
	root.add_child(_tabs_row)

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

	_detail_desc = Label.new()
	_detail_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_desc.custom_minimum_size = Vector2(160.0, 0.0)
	_detail_desc.add_theme_font_size_override("font_size", 8)
	_detail_desc.add_theme_color_override("font_color", UiTheme.TEXT_PARCHMENT)
	dvbox.add_child(_detail_desc)

	_detail_stats_box = VBoxContainer.new()
	_detail_stats_box.add_theme_constant_override("separation", 1)
	dvbox.add_child(_detail_stats_box)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	dvbox.add_child(spacer)

	_detail_req_label = Label.new()
	_detail_req_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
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

	_assign_container = VBoxContainer.new()
	_assign_container.visible = false
	_assign_container.add_theme_constant_override("separation", 2)
	dvbox.add_child(_assign_container)

	var assign_lbl := Label.new()
	assign_lbl.text = "Asignar a tecla"
	assign_lbl.add_theme_font_size_override("font_size", 7)
	assign_lbl.add_theme_color_override("font_color", UiTheme.TESLA_CYAN)
	_assign_container.add_child(assign_lbl)

	var assign_row := HBoxContainer.new()
	assign_row.add_theme_constant_override("separation", 4)
	_assign_container.add_child(assign_row)

	_assign_buttons.clear()
	for sidx: int in range(SLOT_LABELS.size()):
		var abtn := Button.new()
		abtn.text = SLOT_LABELS[sidx]
		abtn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		abtn.custom_minimum_size = Vector2(0.0, 18.0)
		abtn.add_theme_font_size_override("font_size", 8)
		UiTheme.style_button(abtn, UiTheme.TESLA_CYAN, false, 3, 1)
		abtn.pressed.connect(_on_assign_slot_pressed.bind(sidx))
		assign_row.add_child(abtn)
		_assign_buttons.append(abtn)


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
	_rebuild_graph()
	_refresh_detail_card()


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
		btn.custom_minimum_size = Vector2(77.0, 22.0)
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
		child.queue_free()
	_node_widgets.clear()

	var tree: SkillTreeDefinition = SkillTreeDatabase.get_tree(_selected_tree_id)
	_graph_canvas.tree_def = tree
	_graph_canvas.node_positions.clear()
	if tree == null:
		_graph_canvas.queue_redraw()
		return

	var max_tier: int = 2
	var max_col: int = 2
	for n in tree.nodes:
		if n != null:
			max_tier = maxi(max_tier, n.tier)
			max_col = maxi(max_col, n.col)

	var pad_x: float = 18.0
	var pad_y: float = 10.0
	var usable_w: float = maxf(NODE_SIZE, GRAPH_WIDTH - pad_x * 2.0 - NODE_SIZE)
	var usable_h: float = maxf(NODE_SIZE, GRAPH_HEIGHT - pad_y * 2.0 - NODE_SIZE)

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

		var col_t: float = 0.5 if max_col <= 0 else float(node.col) / float(max_col)
		var tier_t: float = 0.5 if max_tier <= 0 else float(node.tier) / float(max_tier)
		var nx: float = roundf(pad_x + usable_w * tier_t)
		var ny: float = roundf(pad_y + usable_h * col_t)
		var npos := Vector2(nx, ny)
		_graph_canvas.node_positions[node.id] = npos

		var cur_rank: int = st.get_rank(node.id) if st != null else 0
		var is_sel: bool = (node.id == _selected_node_id)
		var can_res: Dictionary = st.can_invest(node.id) if st != null else {"ok": false}
		var can_inv: bool = bool(can_res.get("ok", false))
		var eq_slot: int = st.get_equipped_slot_for(node.id) if st != null else -1

		var border_col: Color = Color(0.32, 0.36, 0.46, 0.85)
		var bg_col: Color = Color(0.05, 0.058, 0.09, 0.96)
		var border_w: int = 1
		if cur_rank >= node.max_rank:
			border_col = UiTheme.BRASS_BRIGHT
			bg_col = Color(0.13, 0.11, 0.07, 0.98)
			border_w = 2
		elif cur_rank > 0:
			border_col = tree.theme_color
			bg_col = Color(0.09, 0.11, 0.16, 0.98)
			border_w = 2
		elif can_inv:
			border_col = tree.accent_color
			bg_col = Color(0.075, 0.092, 0.14, 0.96)
			border_w = 1
		elif node.is_active:
			border_col = Color(UiTheme.BRASS_BORDER.r, UiTheme.BRASS_BORDER.g, UiTheme.BRASS_BORDER.b, 0.62)

		if is_sel:
			border_col = Color("#FFFFFF")
			border_w = 2

		var cell := Panel.new()
		cell.position = npos
		cell.size = Vector2(NODE_SIZE, NODE_SIZE)
		cell.mouse_filter = Control.MOUSE_FILTER_STOP
		# Cuadrado = activa, redondo = pasiva.
		cell.add_theme_stylebox_override("panel", _flat_box(border_col, bg_col, border_w, 2 if node.is_active else int(NODE_SIZE * 0.5)))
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
		if node.is_active and eq_slot >= 0 and eq_slot < SLOT_LABELS.size():
			var eq_bg := PanelContainer.new()
			eq_bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
			eq_bg.position = Vector2(-6.0, -6.0)
			eq_bg.add_theme_stylebox_override(
				"panel",
				UiTheme.make_slot_style(UiTheme.BRASS_BRIGHT, Color(0.08, 0.09, 0.14, 0.98), 1)
			)
			var eq_lbl := Label.new()
			eq_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
			eq_lbl.text = SLOT_LABELS[eq_slot]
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
		cell.gui_input.connect(func(ev: InputEvent) -> void:
			if ev is InputEventMouseButton:
				var mb: InputEventMouseButton = ev as InputEventMouseButton
				if mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
					SoundManager.play_sfx("ui_click")
					_selected_node_id = nid
					_rebuild_graph()
					_refresh_detail_card()
					cell.accept_event()
		)
		_node_widgets[node.id] = cell

	if not selected_in_tree and not tree.nodes.is_empty() and tree.nodes[0] != null:
		_selected_node_id = tree.nodes[0].id

	_graph_canvas.queue_redraw()


func _refresh_detail_card() -> void:
	for child in _detail_pips_row.get_children():
		child.queue_free()
	for child in _detail_stats_box.get_children():
		child.queue_free()

	var node: SkillNodeDefinition = SkillTreeDatabase.get_node(_selected_node_id)
	var st: SkillTreeState = GameState.skill_tree
	if node == null or st == null:
		_detail_icon.texture = PixelArtFactory.get_skill_icon("skill_empty")
		_detail_name.text = "Selecciona un nodo"
		_detail_kind_label.text = ""
		_detail_dmg_label.text = ""
		_detail_rank_label.text = ""
		_detail_desc.text = "Elige una habilidad o pasiva del grimorio."
		_detail_req_label.text = ""
		_invest_btn.disabled = true
		_assign_container.visible = false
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

	if node.is_active:
		var mana_lbl := Label.new()
		mana_lbl.text = "%d maná  ·  %.1fs de espera" % [int(round(node.mana_cost)), node.cooldown]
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

	var show_assign: bool = (node.is_active and cur_rank > 0)
	_assign_container.visible = show_assign
	if show_assign:
		var equipped_slot: int = st.get_equipped_slot_for(node.id)
		for sidx: int in range(_assign_buttons.size()):
			var abtn: Button = _assign_buttons[sidx]
			var is_here: bool = (sidx == equipped_slot)
			UiTheme.style_button(abtn, UiTheme.BRASS_BRIGHT if is_here else UiTheme.TESLA_CYAN, is_here, 3, 1)
			abtn.text = SLOT_LABELS[sidx]


func _on_invest_pressed() -> void:
	if _selected_node_id == "":
		return
	var node: SkillNodeDefinition = SkillTreeDatabase.get_node(_selected_node_id)
	var res: Dictionary = GameState.invest_skill_point(_selected_node_id)
	if bool(res.get("ok", false)):
		var bound_slot: int = int(res.get("auto_bound_slot", -1))
		var new_rank: int = GameState.get_skill_rank(_selected_node_id)
		var nname: String = node.display_name if node != null else _selected_node_id
		if bound_slot >= 0 and bound_slot < SLOT_LABELS.size():
			EventBus.toast_message.emit(
				"¡%s aprendida! Asignada a [%s]" % [nname, SLOT_LABELS[bound_slot]],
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


func _on_assign_slot_pressed(slot_idx: int) -> void:
	if _selected_node_id == "":
		return
	SoundManager.play_sfx("ui_click")
	var ok: bool = GameState.equip_active_skill(_selected_node_id, slot_idx)
	if ok and slot_idx >= 0 and slot_idx < SLOT_LABELS.size():
		var node: SkillNodeDefinition = SkillTreeDatabase.get_node(_selected_node_id)
		var nname: String = node.display_name if node != null else _selected_node_id
		EventBus.toast_message.emit(
			"%s asignada a [%s]" % [nname, SLOT_LABELS[slot_idx]],
			UiTheme.TESLA_CYAN
		)
	refresh()
