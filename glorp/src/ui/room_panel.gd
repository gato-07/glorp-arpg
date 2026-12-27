class_name RoomPanel
extends PanelContainer
## Panel de sala cooperativa (crear, buscar en red local, unirse por código o gestionar la sala).
## Se adapta a Net.state sin pausar el juego; permite inyectar un doble de Net en pruebas.

signal closed()

const PANEL_SIZE: Vector2 = Vector2(548.0, 266.0)
const ROOM_ACCENT: Color = Color("#52F2C8")
const ROOM_ACCENT_SOFT: Color = Color("#A8FFF0")
const ERROR_COLOR: Color = Color("#FF94A0")
const WARN_COLOR: Color = Color("#F0C068")
const CODE_MAX_LEN: int = 128
const NAME_CLIP_MAX: int = 48
const REASON_MAX_LEN: int = 140
const COPY_CONFIRM_TIME: float = 2.0

var net_ref: Node = null

var _header_state_lbl: Label
var _close_btn: Button
var _error_bar: PanelContainer
var _error_label: Label

# Vistas según estado
var _offline_view: HBoxContainer
var _connecting_view: CenterContainer
var _in_room_view: VBoxContainer

# Vista OFFLINE
var _create_name_edit: LineEdit
var _create_btn: Button
var _lan_scroll: ScrollContainer
var _lan_list: VBoxContainer
var _lan_empty_lbl: Label
var _join_code_edit: LineEdit
var _paste_btn: Button
var _join_btn: Button

# Vista CONNECTING
var _connecting_title: Label
var _cancel_btn: Button

# Vista IN_ROOM (HOST / CLIENT)
var _room_name_lbl: Label
var _room_count_lbl: Label
var _slots_row: HBoxContainer
var _slot_cards: Array[Dictionary] = []
var _code_box: Control
var _code_label: Label
var _copy_btn: Button
var _net_dot: ColorRect
var _net_status_lbl: Label
var _privacy_lbl: Label
var _role_hint_lbl: Label
var _leave_btn: Button

var _discovering: bool = false
var _last_state: int = -1
var _copy_timer: float = 0.0
var _cached_code: String = ""
var _bound_net: Node = null


func _ready() -> void:
	visible = false
	custom_minimum_size = PANEL_SIZE
	size = PANEL_SIZE
	add_theme_stylebox_override("panel", UiTheme.make_ornate_panel(UiTheme.BRASS_BORDER, UiTheme.PANEL_BG, 12, 8))
	UiTheme.attach_corner_rivets(self, UiTheme.BRASS_BRIGHT, ROOM_ACCENT)

	var root := VBoxContainer.new()
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.size_flags_vertical = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 4)
	add_child(root)

	_build_header(root)
	root.add_child(UiTheme.make_divider())
	_build_error_bar(root)
	_build_offline_view(root)
	_build_connecting_view(root)
	_build_in_room_view(root)

	_bind_net(_net())
	refresh()


func _exit_tree() -> void:
	if _discovering:
		_discovering = false
		var n: Node = _net()
		if n != null and n.has_method("stop_discovery"):
			n.call("stop_discovery")
	_unbind_net()


func _process(delta: float) -> void:
	if _copy_timer > 0.0:
		_copy_timer = maxf(0.0, _copy_timer - delta)
		if _copy_timer <= 0.0 and _copy_btn != null:
			_copy_btn.text = "Copiar"
			_style_focus_btn(_copy_btn, ROOM_ACCENT, true, 6, 1)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause"):
		SoundManager.play_sfx("ui_click")
		close_panel()
		get_viewport().set_input_as_handled()


func _unhandled_input(event: InputEvent) -> void:
	if visible and is_typing() and event is InputEventKey:
		get_viewport().set_input_as_handled()


## Permite inyectar un doble de Net en pruebas unitarias sin tocar el autoload.
func set_net(n: Node) -> void:
	_unbind_net()
	net_ref = n
	if is_node_ready():
		_bind_net(_net())
		refresh()


func is_typing() -> bool:
	var vp: Viewport = get_viewport()
	if vp == null:
		return false
	var owner: Control = vp.gui_get_focus_owner()
	return owner == _create_name_edit or owner == _join_code_edit


func open_panel() -> void:
	_set_error("")
	_copy_timer = 0.0
	if _create_name_edit != null and _create_name_edit.text.strip_edges() == "":
		_create_name_edit.text = _default_room_name()
	visible = true
	if not _discovering:
		_discovering = true
		var n: Node = _net()
		if n != null and n.has_method("start_discovery"):
			n.call("start_discovery")
	_last_state = -1
	refresh()
	_grab_default_focus.call_deferred()


func close_panel() -> void:
	var was_visible: bool = visible
	visible = false
	if _discovering:
		_discovering = false
		var n: Node = _net()
		if n != null and n.has_method("stop_discovery"):
			n.call("stop_discovery")
	var vp: Viewport = get_viewport()
	if vp != null:
		var owner: Control = vp.gui_get_focus_owner()
		if owner != null and is_ancestor_of(owner):
			owner.release_focus()
	if was_visible:
		closed.emit()


func refresh() -> void:
	var n: Node = _net()
	var st: int = int(n.get("state")) if n != null else Net.State.OFFLINE
	var state_changed: bool = st != _last_state
	_last_state = st

	_offline_view.visible = (st == Net.State.OFFLINE)
	_connecting_view.visible = (st == Net.State.CONNECTING)
	_in_room_view.visible = (st == Net.State.HOST or st == Net.State.CLIENT)

	match st:
		Net.State.OFFLINE:
			_header_state_lbl.text = "Sin sala"
			_header_state_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
			if _create_name_edit.text.strip_edges() == "":
				_create_name_edit.text = _default_room_name()
			_refresh_lan_rooms()
		Net.State.CONNECTING:
			_header_state_lbl.text = "Conectando…"
			_header_state_lbl.add_theme_color_override("font_color", UiTheme.TESLA_CYAN)
			_connecting_title.text = "Conectando a la sala…"
		Net.State.HOST, Net.State.CLIENT:
			_header_state_lbl.text = "Anfitrión" if st == Net.State.HOST else "En sala"
			_header_state_lbl.add_theme_color_override("font_color", ROOM_ACCENT)
			_refresh_in_room()

	if state_changed and visible:
		_grab_default_focus.call_deferred()


func _net() -> Node:
	return net_ref if net_ref != null else Net


func _bind_net(n: Node) -> void:
	_bound_net = n
	if n == null:
		return
	if n.has_signal("session_changed") and not n.is_connected("session_changed", _on_session_changed):
		n.connect("session_changed", _on_session_changed)
	if n.has_signal("session_failed") and not n.is_connected("session_failed", _on_session_failed):
		n.connect("session_failed", _on_session_failed)
	if n.has_signal("lan_rooms_changed") and not n.is_connected("lan_rooms_changed", _on_lan_rooms_changed):
		n.connect("lan_rooms_changed", _on_lan_rooms_changed)


func _unbind_net() -> void:
	if _bound_net == null or not is_instance_valid(_bound_net):
		_bound_net = null
		return
	if _bound_net.has_signal("session_changed") and _bound_net.is_connected("session_changed", _on_session_changed):
		_bound_net.disconnect("session_changed", _on_session_changed)
	if _bound_net.has_signal("session_failed") and _bound_net.is_connected("session_failed", _on_session_failed):
		_bound_net.disconnect("session_failed", _on_session_failed)
	if _bound_net.has_signal("lan_rooms_changed") and _bound_net.is_connected("lan_rooms_changed", _on_lan_rooms_changed):
		_bound_net.disconnect("lan_rooms_changed", _on_lan_rooms_changed)
	_bound_net = null


func _on_session_changed() -> void:
	var n: Node = _net()
	var st: int = int(n.get("state")) if n != null else Net.State.OFFLINE
	if st == Net.State.HOST or st == Net.State.CLIENT:
		_set_error("")
	refresh()


func _on_session_failed(reason: String) -> void:
	var msg: String = _plain_text(reason, REASON_MAX_LEN)
	if msg == "":
		msg = "No se pudo completar la conexión."
	if visible:
		_set_error(msg)
		refresh()
	else:
		EventBus.toast_message.emit(msg, ERROR_COLOR)


func _on_lan_rooms_changed() -> void:
	if visible and _offline_view.visible:
		_refresh_lan_rooms()


# --- Construcción de la interfaz --------------------------------------------

func _build_header(parent: VBoxContainer) -> void:
	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	parent.add_child(header)

	header.add_child(UiTheme.make_title("Sala cooperativa", 12))

	_header_state_lbl = Label.new()
	_header_state_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_header_state_lbl.add_theme_font_size_override("font_size", 8)
	_header_state_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	header.add_child(_header_state_lbl)

	_close_btn = UiTheme.make_close_button()
	_enable_focus(_close_btn)
	_close_btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click")
		close_panel()
	)
	header.add_child(_close_btn)


func _build_error_bar(parent: VBoxContainer) -> void:
	_error_bar = PanelContainer.new()
	_error_bar.visible = false
	_error_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_error_bar.add_theme_stylebox_override("panel", UiTheme.make_sub_panel(ERROR_COLOR, Color(0.22, 0.06, 0.09, 0.92), 6, 2))
	parent.add_child(_error_bar)

	_error_label = _make_clipped_label(8, ERROR_COLOR)
	_error_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_error_bar.add_child(_error_label)


func _build_offline_view(parent: VBoxContainer) -> void:
	_offline_view = HBoxContainer.new()
	_offline_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_offline_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_offline_view.add_theme_constant_override("separation", 8)
	parent.add_child(_offline_view)

	# --- Zona CREAR (izquierda) ---
	var create_box_panel := PanelContainer.new()
	create_box_panel.custom_minimum_size = Vector2(194.0, 0.0)
	create_box_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	create_box_panel.add_theme_stylebox_override("panel", UiTheme.make_sub_panel(UiTheme.BRASS_BORDER, Color(0.062, 0.070, 0.106, 0.94), 8, 6))
	_offline_view.add_child(create_box_panel)

	var create_col := VBoxContainer.new()
	create_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	create_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	create_col.add_theme_constant_override("separation", 5)
	create_box_panel.add_child(create_col)

	var create_title := Label.new()
	create_title.text = "Crear sala"
	create_title.add_theme_font_size_override("font_size", 10)
	create_title.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT)
	create_col.add_child(create_title)
	create_col.add_child(UiTheme.make_divider())

	var create_desc := Label.new()
	create_desc.text = "Abre una partida cooperativa para hasta %d jugadores." % Net.MAX_PLAYERS
	create_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	create_desc.add_theme_font_size_override("font_size", 8)
	create_desc.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	create_col.add_child(create_desc)

	var name_lbl := Label.new()
	name_lbl.text = "Nombre de la sala"
	name_lbl.add_theme_font_size_override("font_size", 8)
	name_lbl.add_theme_color_override("font_color", UiTheme.TEXT_PARCHMENT)
	create_col.add_child(name_lbl)

	_create_name_edit = _make_line_edit(Net.ROOM_NAME_MAX, "Nombre de la sala")
	_create_name_edit.name = "CreateNameEdit"
	_create_name_edit.text_submitted.connect(func(_t: String) -> void: _on_create_pressed())
	create_col.add_child(_create_name_edit)

	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	create_col.add_child(spacer)

	_create_btn = _make_action_btn("Crear sala", UiTheme.BRASS_BRIGHT, true, 0.0, 24.0, 10, _on_create_pressed)
	_create_btn.name = "CreateRoomButton"
	_create_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	create_col.add_child(_create_btn)

	# --- Zona UNIRSE (derecha) ---
	var join_box_panel := PanelContainer.new()
	join_box_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_box_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	join_box_panel.add_theme_stylebox_override("panel", UiTheme.make_sub_panel(ROOM_ACCENT, Color(0.058, 0.068, 0.104, 0.94), 8, 6))
	_offline_view.add_child(join_box_panel)

	var join_col := VBoxContainer.new()
	join_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_col.size_flags_vertical = Control.SIZE_EXPAND_FILL
	join_col.add_theme_constant_override("separation", 4)
	join_box_panel.add_child(join_col)

	var join_hdr := HBoxContainer.new()
	join_col.add_child(join_hdr)
	var join_title := Label.new()
	join_title.text = "Unirse"
	join_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_title.add_theme_font_size_override("font_size", 10)
	join_title.add_theme_color_override("font_color", ROOM_ACCENT)
	join_hdr.add_child(join_title)
	var lan_tag := Label.new()
	lan_tag.text = "Red local"
	lan_tag.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	lan_tag.add_theme_font_size_override("font_size", 8)
	lan_tag.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	join_hdr.add_child(lan_tag)

	join_col.add_child(UiTheme.make_divider(Color(ROOM_ACCENT.r, ROOM_ACCENT.g, ROOM_ACCENT.b, 0.35)))

	_lan_scroll = ScrollContainer.new()
	_lan_scroll.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lan_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_lan_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	_lan_scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	join_col.add_child(_lan_scroll)

	_lan_list = VBoxContainer.new()
	_lan_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lan_list.add_theme_constant_override("separation", 3)
	_lan_scroll.add_child(_lan_list)

	_lan_empty_lbl = Label.new()
	_lan_empty_lbl.text = "Buscando salas en la red local…"
	_lan_empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lan_empty_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_lan_empty_lbl.custom_minimum_size = Vector2(0.0, 56.0)
	_lan_empty_lbl.add_theme_font_size_override("font_size", 8)
	_lan_empty_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	_lan_list.add_child(_lan_empty_lbl)

	join_col.add_child(UiTheme.make_divider())

	var code_lbl := Label.new()
	code_lbl.text = "Código o dirección"
	code_lbl.add_theme_font_size_override("font_size", 8)
	code_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	join_col.add_child(code_lbl)

	var join_row := HBoxContainer.new()
	join_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	join_row.add_theme_constant_override("separation", 4)
	join_col.add_child(join_row)

	_join_code_edit = _make_line_edit(CODE_MAX_LEN, "Código o IP:puerto")
	_join_code_edit.name = "JoinCodeEdit"
	_join_code_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_join_code_edit.text_submitted.connect(func(_t: String) -> void: _on_join_pressed())
	join_row.add_child(_join_code_edit)

	_paste_btn = _make_action_btn("Pegar", UiTheme.BRASS_BORDER, false, 44.0, 22.0, 8, _on_paste_pressed)
	_paste_btn.name = "PasteButton"
	join_row.add_child(_paste_btn)

	_join_btn = _make_action_btn("Unirse", ROOM_ACCENT, true, 52.0, 22.0, 9, _on_join_pressed)
	_join_btn.name = "JoinRoomButton"
	join_row.add_child(_join_btn)


func _build_connecting_view(parent: VBoxContainer) -> void:
	_connecting_view = CenterContainer.new()
	_connecting_view.visible = false
	_connecting_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_connecting_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	parent.add_child(_connecting_view)

	var card := PanelContainer.new()
	card.custom_minimum_size = Vector2(280.0, 110.0)
	card.add_theme_stylebox_override("panel", UiTheme.make_sub_panel(UiTheme.TESLA_CYAN, Color(0.060, 0.072, 0.110, 0.96), 14, 12))
	_connecting_view.add_child(card)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 8)
	card.add_child(box)

	_connecting_title = Label.new()
	_connecting_title.text = "Conectando a la sala…"
	_connecting_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_connecting_title.add_theme_font_size_override("font_size", 11)
	_connecting_title.add_theme_color_override("font_color", UiTheme.TESLA_CYAN)
	box.add_child(_connecting_title)

	var sub := Label.new()
	sub.text = "Esperando respuesta del anfitrión."
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	sub.add_theme_font_size_override("font_size", 8)
	sub.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	box.add_child(sub)

	var btn_wrap := HBoxContainer.new()
	btn_wrap.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(btn_wrap)

	_cancel_btn = _make_action_btn("Cancelar", ERROR_COLOR, false, 108.0, 24.0, 9, _on_leave_pressed)
	_cancel_btn.name = "CancelConnectButton"
	btn_wrap.add_child(_cancel_btn)


func _build_in_room_view(parent: VBoxContainer) -> void:
	_in_room_view = VBoxContainer.new()
	_in_room_view.visible = false
	_in_room_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_in_room_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_in_room_view.add_theme_constant_override("separation", 4)
	parent.add_child(_in_room_view)

	# Fila de nombre de la sala y ocupación
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 6)
	_in_room_view.add_child(top)

	_room_name_lbl = _make_clipped_label(10, UiTheme.TEXT_PARCHMENT)
	_room_name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top.add_child(_room_name_lbl)

	_room_count_lbl = Label.new()
	_room_count_lbl.add_theme_font_size_override("font_size", 9)
	_room_count_lbl.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT)
	top.add_child(_room_count_lbl)

	# 4 plazas de jugadores
	_slots_row = HBoxContainer.new()
	_slots_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_slots_row.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_slots_row.add_theme_constant_override("separation", 6)
	_in_room_view.add_child(_slots_row)

	for i: int in range(Net.MAX_PLAYERS):
		_slot_cards.append(_build_member_card(i))

	# Caja del código, botón Copiar, estado de internet y aviso de IP
	var code_panel := PanelContainer.new()
	code_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_panel.add_theme_stylebox_override("panel", UiTheme.make_sub_panel(UiTheme.BRASS_BORDER, Color(0.056, 0.066, 0.100, 0.94), 7, 4))
	_in_room_view.add_child(code_panel)

	var code_col := VBoxContainer.new()
	code_col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_col.add_theme_constant_override("separation", 2)
	code_panel.add_child(code_col)
	_code_box = code_panel

	var code_row := HBoxContainer.new()
	code_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_row.add_theme_constant_override("separation", 6)
	code_col.add_child(code_row)

	var code_cap := Label.new()
	code_cap.text = "Código:"
	code_cap.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	code_cap.add_theme_font_size_override("font_size", 8)
	code_cap.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	code_row.add_child(code_cap)

	var code_well := PanelContainer.new()
	code_well.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var well_sb: StyleBoxFlat = UiTheme.make_slot_style(UiTheme.BRASS_DARK, Color("#0a0811"), 1)
	well_sb.content_margin_left = 6.0
	well_sb.content_margin_right = 6.0
	well_sb.content_margin_top = 1.0
	well_sb.content_margin_bottom = 1.0
	code_well.add_theme_stylebox_override("panel", well_sb)
	code_row.add_child(code_well)

	_code_label = _make_clipped_label(11, UiTheme.BRASS_BRIGHT)
	_code_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_code_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_well.add_child(_code_label)

	_copy_btn = _make_action_btn("Copiar", ROOM_ACCENT, true, 64.0, 20.0, 9, _on_copy_pressed)
	_copy_btn.name = "CopyCodeButton"
	code_row.add_child(_copy_btn)

	var net_row := HBoxContainer.new()
	net_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	net_row.add_theme_constant_override("separation", 5)
	code_col.add_child(net_row)

	_net_dot = ColorRect.new()
	_net_dot.custom_minimum_size = Vector2(6.0, 6.0)
	_net_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_net_dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	net_row.add_child(_net_dot)

	_net_status_lbl = _make_clipped_label(8, UiTheme.TEXT_PARCHMENT)
	_net_status_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	net_row.add_child(_net_status_lbl)

	_privacy_lbl = _make_clipped_label(7, UiTheme.TEXT_MUTED)
	_privacy_lbl.text = "Quien entra con el código puede ver tu dirección IP: compártelo solo con amigos."
	_privacy_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	code_col.add_child(_privacy_lbl)

	# Pie de sala: rol y botón Salir / Cerrar sala
	var footer := HBoxContainer.new()
	footer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_theme_constant_override("separation", 6)
	_in_room_view.add_child(footer)

	_role_hint_lbl = _make_clipped_label(8, UiTheme.TEXT_MUTED)
	_role_hint_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_role_hint_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	footer.add_child(_role_hint_lbl)

	_leave_btn = _make_action_btn("Salir de la sala", ERROR_COLOR, false, 108.0, 21.0, 9, _on_leave_pressed)
	_leave_btn.name = "LeaveRoomButton"
	footer.add_child(_leave_btn)


func _build_member_card(idx: int) -> Dictionary:
	var panel := PanelContainer.new()
	panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	panel.clip_contents = true
	panel.add_theme_stylebox_override("panel", UiTheme.make_sub_panel(UiTheme.BRASS_DARK, Color(0.056, 0.064, 0.098, 0.94), 5, 4))
	_slots_row.add_child(panel)

	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 2)
	panel.add_child(box)

	var accent_bar := ColorRect.new()
	accent_bar.custom_minimum_size = Vector2(0.0, 2.0)
	accent_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(accent_bar)

	# Contenido cuando está ocupada
	var occupied := VBoxContainer.new()
	occupied.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	occupied.size_flags_vertical = Control.SIZE_EXPAND_FILL
	occupied.add_theme_constant_override("separation", 1)
	box.add_child(occupied)

	var top_bar := HBoxContainer.new()
	top_bar.add_theme_constant_override("separation", 3)
	occupied.add_child(top_bar)

	var dot := ColorRect.new()
	dot.custom_minimum_size = Vector2(6.0, 6.0)
	dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(dot)

	var crown := TextureRect.new()
	crown.texture = RoomArt.crown_icon()
	crown.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	crown.custom_minimum_size = Vector2(10.0, 8.0)
	crown.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	crown.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	crown.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(crown)

	var tag_lbl := _make_clipped_label(7, UiTheme.BRASS_BRIGHT)
	tag_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_bar.add_child(tag_lbl)

	var ping_lbl := Label.new()
	ping_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	ping_lbl.add_theme_font_size_override("font_size", 7)
	ping_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	top_bar.add_child(ping_lbl)

	var hero_wrap := CenterContainer.new()
	hero_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hero_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	occupied.add_child(hero_wrap)

	var hero := HeroView.new()
	hero.pedestal = false
	hero.custom_minimum_size = Vector2(36.0, 36.0)
	hero_wrap.add_child(hero)

	var name_lbl := _make_clipped_label(9, UiTheme.TEXT_PARCHMENT)
	name_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	occupied.add_child(name_lbl)

	var level_lbl := Label.new()
	level_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	level_lbl.add_theme_font_size_override("font_size", 7)
	level_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	occupied.add_child(level_lbl)

	var action_slot := CenterContainer.new()
	action_slot.custom_minimum_size = Vector2(0.0, 17.0)
	occupied.add_child(action_slot)

	var kick_btn := _make_action_btn("Expulsar", ERROR_COLOR, false, 48.0, 16.0, 7, func() -> void: _on_kick_slot(idx))
	kick_btn.name = "KickButton_%d" % idx
	var actions := HBoxContainer.new()
	actions.add_theme_constant_override("separation", 3)
	action_slot.add_child(actions)
	var trade_btn := _make_action_btn("Comerciar", UiTheme.BRASS_BORDER, false, 48.0, 16.0, 7, func() -> void: EventBus.trade_requested.emit(int(_slot_cards[idx].get("peer_id", -1))))
	trade_btn.name = "TradeButton_%d" % idx
	actions.add_child(trade_btn)
	actions.add_child(kick_btn)

	# Contenido cuando está libre
	var empty_wrap := CenterContainer.new()
	empty_wrap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	empty_wrap.size_flags_vertical = Control.SIZE_EXPAND_FILL
	empty_wrap.visible = false
	box.add_child(empty_wrap)

	var empty_lbl := Label.new()
	empty_lbl.text = "Libre"
	empty_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	empty_lbl.add_theme_font_size_override("font_size", 9)
	empty_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	empty_wrap.add_child(empty_lbl)

	return {
		"panel": panel,
		"accent": accent_bar,
		"occupied": occupied,
		"empty": empty_wrap,
		"dot": dot,
		"crown": crown,
		"tag": tag_lbl,
		"ping": ping_lbl,
		"hero": hero,
		"name": name_lbl,
		"level": level_lbl,
		"kick": kick_btn,
		"trade": trade_btn,
		"peer_id": -1,
	}


# --- Actualización de vistas ------------------------------------------------

func _refresh_lan_rooms() -> void:
	for child: Node in _lan_list.get_children():
		if child != _lan_empty_lbl:
			child.queue_free()

	var n: Node = _net()
	var rooms: Array = []
	if n != null and n.has_method("lan_rooms"):
		var raw: Variant = n.call("lan_rooms")
		if raw is Array:
			rooms = raw as Array

	_lan_empty_lbl.visible = rooms.is_empty()
	for r_var: Variant in rooms:
		if not (r_var is Dictionary):
			continue
		var r: Dictionary = r_var as Dictionary
		var r_name: String = _plain_text(r.get("name", ""), Net.ROOM_NAME_MAX)
		if r_name == "":
			r_name = "Sala sin nombre"
		var r_host: String = _plain_text(r.get("host", ""), NAME_CLIP_MAX)
		var addr: String = _plain_text(r.get("address", ""), CODE_MAX_LEN)
		var players: int = _safe_int(r.get("players", 0), 0, 99, 0)
		var max_p: int = _safe_int(r.get("max", Net.MAX_PLAYERS), 1, 99, Net.MAX_PLAYERS)
		var compat: bool = bool(r.get("compatible", false)) if r.get("compatible", false) is bool else false
		var is_full: bool = players >= max_p
		var can_join: bool = compat and not is_full and addr != ""

		var btn := Button.new()
		btn.custom_minimum_size = Vector2(0.0, 23.0)
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		btn.alignment = HORIZONTAL_ALIGNMENT_LEFT
		btn.disabled = not can_join
		if can_join:
			_style_focus_btn(btn, UiTheme.BRASS_BORDER, false, 4, 1)
			btn.pressed.connect(func() -> void:
				SoundManager.play_sfx("ui_click")
				_join_address(addr)
			)
		else:
			UiTheme.style_button(btn, Color(0.28, 0.30, 0.36, 0.65), false, 4, 1)
			btn.modulate = Color(0.72, 0.74, 0.80, 0.85)
			btn.tooltip_text = "Versión incompatible" if not compat else "La sala está llena"

		var row := HBoxContainer.new()
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		row.offset_left = 6.0
		row.offset_right = -10.0
		row.offset_top = 2.0
		row.offset_bottom = -2.0
		row.add_theme_constant_override("separation", 5)
		btn.add_child(row)

		var name_l := _make_clipped_label(9, UiTheme.TEXT_PARCHMENT if can_join else UiTheme.TEXT_MUTED)
		name_l.text = r_name
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(name_l)

		if r_host != "":
			var host_l := _make_clipped_label(7, UiTheme.TEXT_MUTED)
			host_l.text = r_host
			host_l.custom_minimum_size = Vector2(46.0, 0.0)
			host_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			row.add_child(host_l)

		var cnt_l := Label.new()
		cnt_l.text = "%d/%d" % [players, max_p]
		cnt_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		cnt_l.add_theme_font_size_override("font_size", 8)
		cnt_l.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT if can_join else UiTheme.TEXT_MUTED)
		row.add_child(cnt_l)

		var status_l := Label.new()
		status_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		status_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		status_l.custom_minimum_size = Vector2(56.0, 0.0)
		status_l.add_theme_font_size_override("font_size", 7)
		if not compat:
			status_l.text = "Incompatible"
			status_l.add_theme_color_override("font_color", ERROR_COLOR)
		elif is_full:
			status_l.text = "Llena"
			status_l.add_theme_color_override("font_color", WARN_COLOR)
		else:
			status_l.text = "Entrar"
			status_l.add_theme_color_override("font_color", ROOM_ACCENT)
		row.add_child(status_l)

		_lan_list.add_child(btn)


func _refresh_in_room() -> void:
	var n: Node = _net()
	var is_host: bool = n != null and bool(n.call("is_host"))
	var rname: String = _plain_text(n.call("room_name") if n != null else "", Net.ROOM_NAME_MAX)
	if rname == "":
		rname = "Sala cooperativa"
	_room_name_lbl.text = rname

	var members: Array = []
	if n != null and n.has_method("members"):
		var raw: Variant = n.call("members")
		if raw is Array:
			members = raw as Array
	var shown: int = mini(members.size(), Net.MAX_PLAYERS)
	_room_count_lbl.text = "%d/%d" % [shown, Net.MAX_PLAYERS]

	for i: int in range(Net.MAX_PLAYERS):
		var card: Dictionary = _slot_cards[i]
		var panel: PanelContainer = card["panel"] as PanelContainer
		var accent: ColorRect = card["accent"] as ColorRect
		var occ: VBoxContainer = card["occupied"] as VBoxContainer
		var empty: CenterContainer = card["empty"] as CenterContainer

		if i < shown and members[i] is Dictionary:
			var m: Dictionary = members[i] as Dictionary
			var pid: int = _safe_int(m.get("id", 0), -2147483647, 2147483647, 0)
			var m_name: String = _plain_text(m.get("name", ""), NAME_CLIP_MAX)
			if m_name == "":
				m_name = "Viajero"
			var lvl: int = _safe_int(m.get("level", 1), 1, 999, 1)
			var m_host: bool = m.get("is_host", false) is bool and bool(m.get("is_host", false))
			var m_me: bool = m.get("is_me", false) is bool and bool(m.get("is_me", false))
			var m_down: bool = m.get("down", false) is bool and bool(m.get("down", false))
			var ping: int = _safe_int(m.get("ping", -1), -1, 9999, -1)
			var col_var: Variant = n.call("member_color", pid) if n != null else ROOM_ACCENT
			var col: Color = col_var as Color if col_var is Color else ROOM_ACCENT

			card["peer_id"] = pid
			occ.visible = true
			empty.visible = false
			accent.color = col
			panel.add_theme_stylebox_override("panel", UiTheme.make_sub_panel(col, Color(0.064, 0.074, 0.112, 0.96), 5, 4))

			(card["dot"] as ColorRect).color = col
			(card["crown"] as TextureRect).visible = m_host
			var tag_lbl: Label = card["tag"] as Label
			if m_host:
				tag_lbl.text = "Anfitrión"
				tag_lbl.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT)
			elif m_me:
				tag_lbl.text = "Tú"
				tag_lbl.add_theme_color_override("font_color", col)
			elif m_down:
				tag_lbl.text = "Caído"
				tag_lbl.add_theme_color_override("font_color", ERROR_COLOR)
			else:
				tag_lbl.text = ""

			var ping_lbl: Label = card["ping"] as Label
			if ping < 0:
				ping_lbl.text = "-- ms"
				ping_lbl.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
			else:
				ping_lbl.text = "%d ms" % ping
				var pcol: Color = ROOM_ACCENT if ping < 80 else (WARN_COLOR if ping < 160 else ERROR_COLOR)
				ping_lbl.add_theme_color_override("font_color", pcol)

			var hero: HeroView = card["hero"] as HeroView
			hero.appearance = _safe_appearance(m.get("appearance", {}))
			hero.active = not m_down

			var name_lbl: Label = card["name"] as Label
			name_lbl.text = m_name
			name_lbl.add_theme_color_override("font_color", UiTheme.TEXT_PARCHMENT if not m_down else UiTheme.TEXT_MUTED)
			(card["level"] as Label).text = "Nv. %d" % lvl

			var kick_btn: Button = card["kick"] as Button
			kick_btn.visible = is_host and not m_host and not m_me
			(card["trade"] as Button).visible = not m_me
			(card["trade"] as Button).disabled = m_down
		else:
			card["peer_id"] = -1
			occ.visible = false
			empty.visible = true
			accent.color = Color(0.18, 0.21, 0.30, 0.65)
			panel.add_theme_stylebox_override("panel", UiTheme.make_sub_panel(Color(0.26, 0.30, 0.40, 0.60), Color(0.040, 0.046, 0.072, 0.85), 5, 4))

	# Código de sala: lo tiene y lo reparte el anfitrión
	_code_box.visible = is_host
	_cached_code = _plain_text(n.call("room_code") if n != null else "", CODE_MAX_LEN)
	if _cached_code == "":
		_code_label.text = "Preparando código…" if n.call("internet_status") == "checking" else "Sin red"
		_code_label.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
		_code_label.tooltip_text = ""
		_copy_btn.disabled = true
	else:
		_code_label.text = _cached_code
		_code_label.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT)
		_code_label.tooltip_text = _cached_code
		_copy_btn.disabled = false
		if _copy_timer <= 0.0:
			_copy_btn.text = "Copiar"

	# Estado de apertura a internet
	var net_st: String = _plain_text(n.call("internet_status") if n != null else "lan", 16)
	match net_st:
		"checking":
			_net_dot.color = WARN_COLOR
			_net_status_lbl.text = "Preparando la entrada por internet…"
			_net_status_lbl.add_theme_color_override("font_color", WARN_COLOR)
		"open":
			_net_dot.color = ROOM_ACCENT
			_net_status_lbl.text = "Listo para invitar por internet"
			_net_status_lbl.add_theme_color_override("font_color", ROOM_ACCENT_SOFT)
		"strict":
			_net_dot.color = WARN_COLOR
			_net_status_lbl.text = "Listo por internet. Tu router es estricto: si alguien no puede entrar, que cree la sala otra persona"
			_net_status_lbl.add_theme_color_override("font_color", WARN_COLOR)
		_:
			_net_dot.color = UiTheme.TESLA_CYAN
			_net_status_lbl.text = "Sin salida a internet: el código solo sirve en tu red local (puerto UDP %d)" % int(n.call("room_port"))
			_net_status_lbl.add_theme_color_override("font_color", UiTheme.TEXT_PARCHMENT)

	_role_hint_lbl.text = ("Anfitrión · %d/%d jugadores" if is_host else "Invitado · %d/%d jugadores") % [shown, Net.MAX_PLAYERS]
	_leave_btn.text = "Cerrar sala" if is_host else "Salir de la sala"


# --- Acciones de botones ----------------------------------------------------

func _on_create_pressed() -> void:
	_set_error("")
	var n: Node = _net()
	if n == null or not n.has_method("host_room"):
		return
	var rname: String = _plain_text(_create_name_edit.text, Net.ROOM_NAME_MAX).strip_edges()
	if rname == "":
		rname = _default_room_name()
		_create_name_edit.text = rname
	var err: Variant = n.call("host_room", rname)
	if err is String and (err as String).strip_edges() != "":
		_set_error(_plain_text(err, REASON_MAX_LEN))
	refresh()


func _on_paste_pressed() -> void:
	var clip: String = _plain_text(DisplayServer.clipboard_get(), CODE_MAX_LEN).strip_edges()
	if clip != "":
		_join_code_edit.text = clip
		_join_code_edit.caret_column = clip.length()


func _on_join_pressed() -> void:
	_join_address(_join_code_edit.text)


func _join_address(raw_addr: String) -> void:
	_set_error("")
	var addr: String = _plain_text(raw_addr, CODE_MAX_LEN).strip_edges()
	if addr == "":
		_set_error("Escribe o pega un código o dirección.")
		return
	var n: Node = _net()
	if n == null or not n.has_method("join_room"):
		return
	var err: Variant = n.call("join_room", addr)
	if err is String and (err as String).strip_edges() != "":
		_set_error(_plain_text(err, REASON_MAX_LEN))
	refresh()


func _on_copy_pressed() -> void:
	if _cached_code == "":
		return
	DisplayServer.clipboard_set(_cached_code)
	_copy_btn.text = "Copiado"
	_copy_timer = COPY_CONFIRM_TIME
	_style_focus_btn(_copy_btn, UiTheme.BRASS_BRIGHT, true, 6, 1)


func _on_kick_slot(idx: int) -> void:
	if idx < 0 or idx >= _slot_cards.size():
		return
	var pid: int = int(_slot_cards[idx].get("peer_id", -1))
	var n: Node = _net()
	if pid > 0 and n != null and n.has_method("kick"):
		n.call("kick", pid)


func _on_leave_pressed() -> void:
	_set_error("")
	var n: Node = _net()
	if n != null and n.has_method("leave_room"):
		n.call("leave_room")
	refresh()


# --- Ayudas de estilo, foco y saneamiento -----------------------------------

func _set_error(msg: String) -> void:
	var clean: String = _plain_text(msg, REASON_MAX_LEN).strip_edges()
	_error_label.text = clean
	_error_bar.visible = clean != ""


func _grab_default_focus() -> void:
	if not visible or not is_inside_tree():
		return
	if _offline_view.visible:
		_create_btn.grab_focus()
	elif _connecting_view.visible:
		_cancel_btn.grab_focus()
	elif _in_room_view.visible:
		if not _copy_btn.disabled:
			_copy_btn.grab_focus()
		else:
			_leave_btn.grab_focus()


func _default_room_name() -> String:
	var who: String = _plain_text(GameState.character_name, Net.ROOM_NAME_MAX).strip_edges()
	if who == "":
		who = "Viajero"
	return ("Sala de " + who).left(Net.ROOM_NAME_MAX)


func _make_clipped_label(font_size: int, color: Color) -> Label:
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.clip_text = true
	lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lbl.max_lines_visible = 1
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", color)
	return lbl


func _make_line_edit(max_len: int, placeholder: String) -> LineEdit:
	var le := LineEdit.new()
	le.max_length = max_len
	le.placeholder_text = placeholder
	le.custom_minimum_size = Vector2(0.0, 22.0)
	le.focus_mode = Control.FOCUS_ALL
	le.add_theme_font_size_override("font_size", 9)
	le.add_theme_color_override("font_color", UiTheme.TEXT_PARCHMENT)
	le.add_theme_color_override("font_placeholder_color", Color(0.55, 0.59, 0.68, 0.72))
	le.add_theme_color_override("caret_color", UiTheme.TESLA_CYAN)
	for pair: Array in [["normal", UiTheme.BRASS_BORDER], ["focus", UiTheme.TESLA_CYAN]]:
		var sb: StyleBoxFlat = UiTheme.make_slot_style(pair[1] as Color, Color("#0b0812"), 1)
		sb.set_corner_radius_all(0)
		sb.content_margin_left = 5.0
		sb.content_margin_right = 5.0
		sb.content_margin_top = 1.0
		sb.content_margin_bottom = 1.0
		le.add_theme_stylebox_override(str(pair[0]), sb)
	return le


func _make_action_btn(
	text: String,
	accent: Color,
	primary: bool,
	min_w: float,
	min_h: float,
	font_size: int,
	callback: Callable
) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(min_w, min_h)
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_size_override("font_size", font_size)
	_style_focus_btn(btn, accent, primary, 6, 1)
	btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click")
		callback.call()
	)
	return btn


func _style_focus_btn(btn: Button, accent: Color, primary: bool, pad_h: int, pad_v: int) -> void:
	UiTheme.style_button(btn, accent, primary, pad_h, pad_v)
	_enable_focus(btn)


func _enable_focus(btn: Button) -> void:
	btn.focus_mode = Control.FOCUS_ALL
	var ring: StyleBoxFlat = UiTheme.make_slot_style(UiTheme.TESLA_CYAN, Color.TRANSPARENT, 1)
	ring.draw_center = false
	ring.set_corner_radius_all(0)
	btn.add_theme_stylebox_override("focus", ring)
	btn.add_theme_color_override("font_focus_color", Color("#FFFDF0"))


## Sanea cadenas llegadas por red: elimina caracteres de control y recorta al máximo seguro.
static func _plain_text(raw: Variant, max_len: int) -> String:
	if not (raw is String):
		return ""
	var src: String = raw as String
	var out: String = ""
	for i: int in range(src.length()):
		var code: int = src.unicode_at(i)
		if code >= 32 and code != 127:
			out += src[i]
			if out.length() >= max_len:
				break
	return out


static func _safe_int(raw: Variant, min_v: int, max_v: int, fallback: int) -> int:
	if raw is int:
		return clampi(int(raw), min_v, max_v)
	if raw is float and is_finite(float(raw)):
		return clampi(int(round(float(raw))), min_v, max_v)
	return fallback


static func _safe_appearance(raw: Variant) -> Dictionary:
	var clean: Dictionary = {}
	if raw is Dictionary:
		var src: Dictionary = raw as Dictionary
		for id: String in HeroArt.get_option_ids():
			var v: Variant = src.get(id, 0)
			if v is int:
				clean[id] = int(v)
			elif v is float and is_finite(float(v)):
				clean[id] = int(v)
	return HeroArt.sanitize(clean)
