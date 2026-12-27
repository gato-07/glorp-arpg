class_name UpdatePanel
extends PanelContainer
## Panel modal de actualizaciones: consulta, descarga, progreso e instalación.

signal closed()

const PANEL_WIDTH: float = 368.0
const MAX_HEIGHT: float = 246.0
const INNER_WIDTH: float = 340.0
const SCREEN_SIZE: Vector2 = Vector2(640.0, 360.0)
const ERROR_COLOR: Color = Color("#FF8A94")

var updater_ref: Node = null:
	set(value):
		if updater_ref == value:
			return
		_unbind_updater()
		updater_ref = value
		if is_node_ready():
			_bind_updater(_updater())
			if visible:
				refresh()

var _bound_updater: Node = null
var _close_btn: Button
var _headline_lbl: Label
var _meta_lbl: Label
var _notes_frame: PanelContainer
var _notes_rtl: RichTextLabel
var _progress_box: VBoxContainer
var _progress_bar: ProgressBar
var _progress_lbl: Label
var _message_lbl: Label
var _hint_lbl: Label
var _actions_row: HBoxContainer
var _bottom_divider: ColorRect
var _auto_check_box: CheckBox
var _primary_btn: Button = null
var _last_state: int = -1
var _last_can_install: bool = false
var _last_has_update: bool = false


func _ready() -> void:
	visible = false
	custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
	add_theme_stylebox_override("panel", UiTheme.make_ornate_panel(UiTheme.BRASS_BORDER, UiTheme.PANEL_BG, 14, 9))
	UiTheme.attach_corner_rivets(self)

	var root := VBoxContainer.new()
	root.custom_minimum_size = Vector2(INNER_WIDTH, 0.0)
	root.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_theme_constant_override("separation", 4)
	add_child(root)

	var header := HBoxContainer.new()
	header.add_theme_constant_override("separation", 6)
	root.add_child(header)
	header.add_child(UiTheme.make_title("Actualizaciones"))
	_close_btn = UiTheme.make_close_button()
	_close_btn.pressed.connect(func() -> void:
		if not can_close():
			return
		SoundManager.play_sfx("ui_click")
		close_panel()
	)
	header.add_child(_close_btn)
	root.add_child(UiTheme.make_divider())

	_headline_lbl = _make_single_label(11, UiTheme.TEXT_PARCHMENT)
	root.add_child(_headline_lbl)

	_meta_lbl = _make_single_label(9, UiTheme.TEXT_MUTED)
	root.add_child(_meta_lbl)

	_notes_frame = PanelContainer.new()
	_notes_frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_notes_frame.add_theme_stylebox_override("panel", UiTheme.make_sub_panel(UiTheme.BRASS_BORDER, Color(0.032, 0.038, 0.062, 0.96), 6, 4))
	root.add_child(_notes_frame)

	_notes_rtl = RichTextLabel.new()
	_notes_rtl.bbcode_enabled = false
	_notes_rtl.fit_content = false
	_notes_rtl.scroll_active = true
	_notes_rtl.scroll_following = false
	_notes_rtl.selection_enabled = false
	_notes_rtl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_notes_rtl.focus_mode = Control.FOCUS_NONE
	_notes_rtl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_notes_rtl.custom_minimum_size = Vector2(0.0, 82.0)
	_notes_rtl.add_theme_font_size_override("normal_font_size", 9)
	_notes_rtl.add_theme_color_override("default_color", UiTheme.TEXT_PARCHMENT)
	_style_scrollbar(_notes_rtl.get_v_scroll_bar())
	_notes_frame.add_child(_notes_rtl)

	_progress_box = VBoxContainer.new()
	_progress_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress_box.add_theme_constant_override("separation", 4)
	root.add_child(_progress_box)

	_progress_bar = ProgressBar.new()
	_progress_bar.min_value = 0.0
	_progress_bar.max_value = 100.0
	_progress_bar.show_percentage = false
	_progress_bar.custom_minimum_size = Vector2(0.0, 12.0)
	_progress_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_progress_bar.add_theme_stylebox_override("background", UiTheme.make_bar_style(Color(0.06, 0.07, 0.11, 0.96), UiTheme.BRASS_DARK))
	_progress_bar.add_theme_stylebox_override("fill", UiTheme.make_bar_style(UiTheme.TESLA_CYAN.darkened(0.14), Color(0.0, 0.0, 0.0, 0.0)))
	_progress_box.add_child(_progress_bar)

	_progress_lbl = _make_single_label(9, UiTheme.BRASS_BRIGHT)
	_progress_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_progress_box.add_child(_progress_lbl)

	_message_lbl = _make_wrapped_label(10, UiTheme.TEXT_PARCHMENT)
	root.add_child(_message_lbl)

	_hint_lbl = _make_wrapped_label(8, UiTheme.TEXT_MUTED)
	root.add_child(_hint_lbl)

	_actions_row = HBoxContainer.new()
	_actions_row.alignment = BoxContainer.ALIGNMENT_CENTER
	_actions_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_actions_row.add_theme_constant_override("separation", 8)
	root.add_child(_actions_row)

	_bottom_divider = UiTheme.make_divider(Color(0.72, 0.57, 0.27, 0.28))
	root.add_child(_bottom_divider)

	_auto_check_box = _make_checkbox("Buscar al iniciar el juego")
	_auto_check_box.toggled.connect(_on_auto_check_toggled)
	root.add_child(_auto_check_box)

	_bind_updater(_updater())
	refresh()


func _exit_tree() -> void:
	_unbind_updater()


func can_close() -> bool:
	var u: Node = _updater()
	if u == null:
		return true
	return int(u.get("state")) != Updater.State.INSTALLING


func open_panel() -> void:
	_bind_updater(_updater())
	_last_state = -1
	visible = true
	refresh()
	_focus_primary()
	_focus_primary.call_deferred()


func close_panel() -> void:
	if not visible or not can_close():
		return
	var vp: Viewport = get_viewport()
	if vp != null:
		var owner: Control = vp.gui_get_focus_owner()
		if owner != null and is_ancestor_of(owner):
			owner.release_focus()
	visible = false
	closed.emit()


func refresh() -> void:
	var u: Node = _updater()
	if _bound_updater != u:
		_unbind_updater()
		_bind_updater(u)
	var st: int = int(u.get("state")) if u != null else Updater.State.IDLE
	var cur: String = str(u.call("current_version")) if u != null else ""
	var info: Dictionary = u.call("latest") as Dictionary if u != null else {}
	var has_upd: bool = bool(u.call("has_update")) if u != null else false
	var can_inst: bool = bool(u.call("can_install")) if u != null else false
	var prog: float = clampf(float(u.call("progress")), 0.0, 1.0) if u != null else 0.0
	var err: String = str(u.call("error_text")).strip_edges() if u != null else ""
	var auto_on: bool = bool(u.call("auto_check")) if u != null else true

	var layout_changed: bool = (st != _last_state) or (can_inst != _last_can_install) or (has_upd != _last_has_update)
	var prev_state: int = _last_state
	_last_state = st
	_last_can_install = can_inst
	_last_has_update = has_upd

	var installing: bool = st == Updater.State.INSTALLING
	_close_btn.visible = not installing
	_close_btn.disabled = installing
	_bottom_divider.visible = not installing
	_auto_check_box.visible = not installing
	_auto_check_box.set_pressed_no_signal(auto_on)

	_headline_lbl.visible = false
	_meta_lbl.visible = false
	_notes_frame.visible = false
	_progress_box.visible = false
	_message_lbl.visible = false
	_hint_lbl.visible = false

	match st:
		Updater.State.IDLE:
			_set_headline("Versión %s" % cur, UiTheme.TEXT_PARCHMENT)
			if layout_changed:
				_set_actions([_action("Buscar actualizaciones", true, func() -> void: _call_updater("check", [true]))])
		Updater.State.UP_TO_DATE:
			_set_headline("Tienes la última versión (%s)" % cur, UiTheme.TEXT_PARCHMENT)
			if layout_changed:
				_set_actions([_action("Buscar actualizaciones", true, func() -> void: _call_updater("check", [true]))])
		Updater.State.CHECKING:
			_set_headline("Buscando actualizaciones…", UiTheme.TESLA_CYAN)
			if layout_changed:
				_set_actions([])
		Updater.State.AVAILABLE:
			var ver: String = str(info.get("version", "")).strip_edges()
			_set_headline("Versión %s disponible" % ver, UiTheme.BRASS_BRIGHT)
			_meta_lbl.text = _build_meta_line(cur, info)
			_meta_lbl.visible = true
			var notes_text: String = _clean_markdown(str(info.get("notes", "")))
			_notes_rtl.text = notes_text if notes_text != "" else "Sin notas de cambios."
			_notes_rtl.custom_minimum_size = Vector2(0.0, 84.0 if can_inst else 68.0)
			if prev_state != Updater.State.AVAILABLE:
				_notes_rtl.scroll_to_line(0)
			_notes_frame.visible = true
			if not can_inst:
				_hint_lbl.text = "En esta copia hay que descargarla e instalarla a mano."
				_hint_lbl.visible = true
			if layout_changed:
				if can_inst:
					_set_actions([
						_action("Actualizar", true, func() -> void: _call_updater("download")),
						_action("Ahora no", false, close_panel),
					])
				else:
					_set_actions([
						_action("Abrir página de descarga", true, func() -> void: _call_updater("open_page")),
						_action("Ahora no", false, close_panel),
					])
		Updater.State.DOWNLOADING:
			var pct: int = int(roundf(prog * 100.0))
			_set_headline("Descargando actualización…" if prog < 1.0 else "Comprobando la descarga…", UiTheme.TESLA_CYAN)
			_progress_bar.value = prog * 100.0
			_progress_lbl.text = _format_download_progress(pct, prog, int(info.get("size", 0)))
			_progress_box.visible = true
			if layout_changed:
				_set_actions([_action("Cancelar", false, func() -> void: _call_updater("cancel"))])
		Updater.State.READY:
			_set_headline("Actualización lista", UiTheme.BRASS_BRIGHT)
			_message_lbl.text = "Lista para instalar. El juego se cerrará y se abrirá actualizado."
			_message_lbl.add_theme_color_override("font_color", UiTheme.TEXT_PARCHMENT)
			_message_lbl.visible = true
			if layout_changed:
				_set_actions([
					_action("Instalar y reiniciar", true, func() -> void: _call_updater("install")),
					_action("Más tarde", false, close_panel),
				])
		Updater.State.INSTALLING:
			_set_headline("Instalando…", UiTheme.TESLA_CYAN)
			if layout_changed:
				_set_actions([])
		Updater.State.FAILED:
			var shown_err: String = err if err != "" else "No se pudo completar la actualización."
			if shown_err.length() > 220:
				shown_err = shown_err.left(219) + "…"
			_message_lbl.text = shown_err
			_message_lbl.add_theme_color_override("font_color", ERROR_COLOR)
			_message_lbl.visible = true
			if layout_changed:
				if has_upd:
					_set_actions([
						_action("Reintentar", true, func() -> void: _call_updater("download")),
						_action("Abrir página de descarga", false, func() -> void: _call_updater("open_page")),
					])
				else:
					_set_actions([
						_action("Reintentar", true, func() -> void: _call_updater("check", [true])),
					])

	if layout_changed:
		_wire_focus()
		if visible:
			_focus_primary()

	_fit_and_center()


static func clean_markdown(raw: String) -> String:
	return _clean_markdown(raw)


static func _clean_markdown(raw: String) -> String:
	var norm: String = raw.replace("\r\n", "\n").replace("\r", "\n")
	var out: PackedStringArray = PackedStringArray()
	for line_raw: String in norm.split("\n"):
		var line: String = line_raw.replace("**", "").replace("`", "")
		var trimmed: String = line.lstrip(" \t")
		var indent_len: int = line.length() - trimmed.length()
		var indent: String = line.left(indent_len)
		if trimmed.begins_with("#"):
			line = indent + trimmed.lstrip("#").lstrip(" \t")
		elif trimmed.begins_with("- "):
			line = indent + "• " + trimmed.substr(2)
		out.append(line)
	return "\n".join(out).strip_edges()


func _updater() -> Node:
	return updater_ref if updater_ref != null else Updater


func _bind_updater(u: Node) -> void:
	_bound_updater = u
	if u == null:
		return
	if u.has_signal("changed") and not u.is_connected("changed", _on_updater_changed):
		u.connect("changed", _on_updater_changed)


func _unbind_updater() -> void:
	if _bound_updater == null or not is_instance_valid(_bound_updater):
		_bound_updater = null
		return
	if _bound_updater.has_signal("changed") and _bound_updater.is_connected("changed", _on_updater_changed):
		_bound_updater.disconnect("changed", _on_updater_changed)
	_bound_updater = null


func _on_updater_changed() -> void:
	if not visible:
		return
	refresh()


func _on_auto_check_toggled(on: bool) -> void:
	SoundManager.play_sfx("ui_click")
	_call_updater("set_auto_check", [on])


func _call_updater(method: String, args: Array = []) -> void:
	var u: Node = _updater()
	if u == null or not u.has_method(method):
		return
	u.callv(method, args)


func _set_headline(text: String, col: Color) -> void:
	_headline_lbl.text = text
	_headline_lbl.add_theme_color_override("font_color", col)
	_headline_lbl.visible = true


func _action(label: String, primary: bool, cb: Callable) -> Dictionary:
	return {"label": label, "primary": primary, "cb": cb}


func _set_actions(specs: Array[Dictionary]) -> void:
	for child: Node in _actions_row.get_children():
		_actions_row.remove_child(child)
		child.free()
	_primary_btn = null
	_actions_row.visible = not specs.is_empty()
	for spec: Dictionary in specs:
		var is_primary: bool = bool(spec["primary"])
		var btn: Button = TitleScreen.make_button(str(spec["label"]), is_primary, spec["cb"] as Callable, 0.0, 10)
		btn.custom_minimum_size = Vector2(maxf(86.0, btn.get_combined_minimum_size().x + 12.0), 22.0 if is_primary else 20.0)
		_actions_row.add_child(btn)
		if _primary_btn == null or is_primary:
			if _primary_btn == null:
				_primary_btn = btn
			elif is_primary:
				_primary_btn = btn


func _wire_focus() -> void:
	var ring: Array[Control] = []
	for child: Node in _actions_row.get_children():
		if child is Button:
			ring.append(child as Control)
	if _auto_check_box.visible:
		ring.append(_auto_check_box)
	if ring.is_empty():
		return
	for i: int in range(ring.size()):
		var cur: Control = ring[i]
		var nxt: Control = ring[(i + 1) % ring.size()]
		var prv: Control = ring[(i - 1 + ring.size()) % ring.size()]
		cur.focus_next = cur.get_path_to(nxt)
		cur.focus_previous = cur.get_path_to(prv)
		cur.focus_neighbor_right = cur.get_path_to(nxt)
		cur.focus_neighbor_left = cur.get_path_to(prv)
		cur.focus_neighbor_bottom = cur.get_path_to(_auto_check_box if _auto_check_box.visible and cur != _auto_check_box else cur)
		if cur == _auto_check_box:
			var top_target: Control = _primary_btn if _primary_btn != null else cur
			cur.focus_neighbor_top = cur.get_path_to(top_target)
		else:
			cur.focus_neighbor_top = cur.get_path_to(cur)


func _focus_primary() -> void:
	if not visible:
		return
	if _primary_btn != null and is_instance_valid(_primary_btn) and _primary_btn.is_visible_in_tree():
		_primary_btn.grab_focus()
	elif _auto_check_box.is_visible_in_tree():
		_auto_check_box.grab_focus()


func _fit_and_center() -> void:
	reset_size()
	var want: Vector2 = get_combined_minimum_size()
	size = Vector2(maxf(PANEL_WIDTH, want.x), minf(MAX_HEIGHT, want.y))
	position = ((SCREEN_SIZE - size) * 0.5).round()


func _build_meta_line(cur: String, info: Dictionary) -> String:
	var parts: PackedStringArray = PackedStringArray()
	parts.append("Tienes la %s" % cur)
	var sz: int = int(info.get("size", 0))
	if sz > 0:
		parts.append(_format_mb(sz))
	var dt: String = str(info.get("date", "")).strip_edges()
	if dt != "":
		parts.append(dt)
	return " · ".join(parts)


static func _format_mb(bytes: int) -> String:
	var mb: float = maxf(0.1, float(maxi(0, bytes)) / 1048576.0)
	return "%.1f MB" % mb


static func _format_download_progress(pct: int, prog: float, total_bytes: int) -> String:
	if total_bytes > 0:
		var total_mb: float = maxf(0.1, float(total_bytes) / 1048576.0)
		var done_mb: float = clampf(float(total_bytes) * prog / 1048576.0, 0.0, total_mb)
		return "%d %% · %.1f / %.1f MB" % [pct, done_mb, total_mb]
	return "%d %%" % pct


func _make_single_label(font_size: int, col: Color) -> Label:
	var lbl := Label.new()
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.clip_text = true
	lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", col)
	return lbl


func _make_wrapped_label(font_size: int, col: Color) -> Label:
	var lbl := Label.new()
	lbl.custom_minimum_size = Vector2(INNER_WIDTH, 0.0)
	lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.max_lines_visible = 4
	lbl.add_theme_font_size_override("font_size", font_size)
	lbl.add_theme_color_override("font_color", col)
	return lbl


func _make_checkbox(text: String) -> CheckBox:
	var cb := CheckBox.new()
	cb.text = text
	cb.focus_mode = Control.FOCUS_ALL
	cb.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	cb.add_theme_font_size_override("font_size", 9)
	cb.add_theme_color_override("font_color", UiTheme.TEXT_MUTED)
	cb.add_theme_color_override("font_hover_color", UiTheme.TEXT_PARCHMENT)
	cb.add_theme_color_override("font_pressed_color", UiTheme.TEXT_PARCHMENT)
	cb.add_theme_color_override("font_hover_pressed_color", Color("#FFFFFF"))
	cb.add_theme_color_override("font_focus_color", UiTheme.BRASS_BRIGHT)
	cb.add_theme_constant_override("h_separation", 6)
	var empty := StyleBoxEmpty.new()
	for st_name: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		cb.add_theme_stylebox_override(st_name, empty)
	var focus_sb: StyleBoxFlat = UiTheme.make_slot_style(UiTheme.TESLA_CYAN, Color.TRANSPARENT, 1)
	focus_sb.draw_center = false
	focus_sb.set_corner_radius_all(0)
	cb.add_theme_stylebox_override("focus", focus_sb)
	cb.add_theme_icon_override("unchecked", _make_check_icon(false))
	cb.add_theme_icon_override("checked", _make_check_icon(true))
	return cb


static func _make_check_icon(checked: bool) -> Texture2D:
	var im: Image = UiArt.blank(11, 11)
	UiArt.rect(im, 0, 0, 11, 11, UiTheme.BRASS_BORDER if checked else UiTheme.BRASS_DARK)
	UiArt.rect(im, 1, 1, 9, 9, Color("#0b0d14"))
	if checked:
		for pt: Vector2i in [
			Vector2i(2, 5), Vector2i(3, 6), Vector2i(4, 7),
			Vector2i(5, 6), Vector2i(6, 5), Vector2i(7, 4), Vector2i(8, 3),
			Vector2i(3, 5), Vector2i(4, 6), Vector2i(5, 5), Vector2i(6, 4), Vector2i(7, 3),
		]:
			UiArt.px(im, pt.x, pt.y, UiTheme.TESLA_CYAN)
	return ImageTexture.create_from_image(im)


static func _style_scrollbar(sb: VScrollBar) -> void:
	if sb == null:
		return
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.05, 0.06, 0.09, 0.85)
	track.content_margin_left = 3.0
	track.content_margin_right = 3.0
	var grabber := StyleBoxFlat.new()
	grabber.bg_color = UiTheme.BRASS_DARK
	grabber.border_color = UiTheme.BRASS_BORDER
	grabber.set_border_width_all(1)
	var grabber_hi := grabber.duplicate() as StyleBoxFlat
	grabber_hi.bg_color = UiTheme.BRASS_BORDER
	sb.add_theme_stylebox_override("scroll", track)
	sb.add_theme_stylebox_override("grabber", grabber)
	sb.add_theme_stylebox_override("grabber_highlight", grabber_hi)
	sb.add_theme_stylebox_override("grabber_pressed", grabber_hi)
