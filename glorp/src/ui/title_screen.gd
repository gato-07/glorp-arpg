class_name TitleScreen
extends Control
## Portada y, sobre el mismo fondo vivo, las pantallas de selección y creación de personaje.

const WORLD_SCENE_PATH: String = "res://src/world/world_root.tscn"


# Botón de versión / aviso de actualización en la esquina del menú (BaseButton propio para no alterar la lista de botones).
class _VersionBadge:
	extends BaseButton

	const MAX_WIDTH: float = 226.0
	const PAD_X: float = 8.0

	var text: String = "":
		set(value):
			if text == value:
				return
			text = value
			_update_layout()
	var highlight: bool = false:
		set(value):
			if highlight == value:
				return
			highlight = value
			_update_layout()
	var pulse: float = 0.0:
		set(value):
			pulse = value
			if highlight:
				queue_redraw()

	var _draw_text: String = ""

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		mouse_entered.connect(queue_redraw)
		mouse_exited.connect(queue_redraw)
		focus_entered.connect(queue_redraw)
		focus_exited.connect(queue_redraw)

	func _font_size() -> int:
		return 10 if highlight else 9

	func _update_layout() -> void:
		var font: Font = get_theme_default_font()
		var fs: int = _font_size()
		var dot_w: float = 8.0 if highlight else 0.0
		var max_text_w: float = MAX_WIDTH - PAD_X * 2.0 - dot_w
		_draw_text = _trim_text(font, text, fs, max_text_w)
		var tw: float = font.get_string_size(_draw_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x if font != null else float(_draw_text.length() * 6)
		var w: float = clampf(ceilf(tw + PAD_X * 2.0 + dot_w), 42.0, MAX_WIDTH)
		var h: float = 22.0 if highlight else 18.0
		custom_minimum_size = Vector2(w, h)
		size = Vector2(w, h)
		position = Vector2(630.0 - w, 352.0 - h).round()
		queue_redraw()

	static func _trim_text(font: Font, raw: String, fs: int, max_w: float) -> String:
		if font == null or raw == "" or font.get_string_size(raw, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x <= max_w:
			return raw
		var ell: String = "…"
		var n: int = raw.length()
		while n > 1 and font.get_string_size(raw.left(n) + ell, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x > max_w:
			n -= 1
		return raw.left(n) + ell

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		var hovered: bool = is_hovered()
		var focused: bool = has_focus()
		if highlight:
			var glow_a: float = 0.10 + 0.16 * pulse
			draw_rect(r, Color(UiTheme.TESLA_CYAN.r, UiTheme.TESLA_CYAN.g, UiTheme.TESLA_CYAN.b, glow_a))
			var inner := Rect2(Vector2(1.0, 1.0), size - Vector2(2.0, 2.0))
			var bg: Color = Color(0.085, 0.105, 0.155, 0.96) if hovered else Color(0.055, 0.068, 0.105, 0.95)
			bg = bg.lightened(0.06 * pulse)
			draw_rect(inner, bg)
			var border: Color = UiTheme.BRASS_BRIGHT.lerp(UiTheme.TESLA_CYAN, 0.30 + 0.45 * pulse)
			if hovered:
				border = border.lightened(0.18)
			draw_rect(inner, border, false, 1.0)
			var dot_y: float = floorf((size.y - 3.0) * 0.5)
			draw_rect(Rect2(PAD_X, dot_y, 3.0, 3.0), UiTheme.TESLA_CYAN.lerp(UiTheme.AETHER_GOLD, 0.35 * pulse))
		else:
			if hovered or focused:
				draw_rect(r, Color(0.055, 0.062, 0.095, 0.88))
				draw_rect(r, Color(UiTheme.BRASS_BORDER, 0.72), false, 1.0)
			else:
				draw_rect(r, Color(0.035, 0.040, 0.065, 0.52))
		if focused:
			draw_rect(r, UiTheme.TESLA_CYAN, false, 1.0)
		var font: Font = get_theme_default_font()
		if font == null:
			return
		var fs: int = _font_size()
		var ascent: float = font.get_ascent(fs)
		var line_h: float = font.get_height(fs)
		var tx: float = PAD_X + (8.0 if highlight else 0.0)
		var ty: float = floorf((size.y - line_h) * 0.5 + ascent)
		var col: Color
		if highlight:
			col = Color("#FFFDF0") if (hovered or focused) else UiTheme.AETHER_GOLD.lerp(Color("#FFFFFF"), 0.25 * pulse)
		else:
			col = UiTheme.TEXT_PARCHMENT if (hovered or focused) else Color(UiTheme.TEXT_MUTED, 0.86)
		draw_string(font, Vector2(tx + 1.0, ty + 1.0), _draw_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Color(0.0, 0.0, 0.0, 0.85))
		draw_string(font, Vector2(tx, ty), _draw_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, col)


var backdrop: TitleBackdrop
var select_screen: CharacterSelectScreen
var create_screen: CharacterCreateScreen
var updater_ref: Node = null:
	set(value):
		if updater_ref == value:
			return
		_unbind_updater()
		updater_ref = value
		if _update_panel != null:
			_update_panel.updater_ref = value
		if is_node_ready():
			_bind_updater()
			_refresh_update_badge()

var _menu: Control
var _logo: GlorpLogo
var _logo_y: float = 26.0
var _current: Control
var _controls_panel: PanelContainer
var _settings_panel: SettingsPanel
var _update_panel: UpdatePanel
var _version_badge: _VersionBadge
var _updated_banner: Control
var _bound_updater: Node = null
var _modal_backdrop: ColorRect
var _menu_focus: Control
var _t: float = 0.0
var _swap: Tween


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	SaveManager.release_current()

	backdrop = TitleBackdrop.new()
	backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(backdrop)

	_build_menu()
	select_screen = CharacterSelectScreen.new()
	select_screen.back_requested.connect(show_menu)
	select_screen.create_requested.connect(show_create)
	select_screen.play_requested.connect(_play)
	create_screen = CharacterCreateScreen.new()
	create_screen.back_requested.connect(show_select)
	create_screen.created.connect(func(_id: String) -> void: _enter_world())
	for s: Control in [select_screen, create_screen]:
		s.visible = false
		add_child(s)

	_build_modals()
	_bind_updater()
	_refresh_update_badge()
	_show_just_updated_banner()
	_current = _menu
	_play_intro()
	MusicManager.play_theme("title")


func _exit_tree() -> void:
	_unbind_updater()


func _process(delta: float) -> void:
	_t += delta
	# El logotipo flota de celda en celda, sin difuminarse
	_logo.position.y = _logo_y + roundf(sin(_t * 0.8) * 1.6) * GlorpLogo.CELL
	if _version_badge != null and is_instance_valid(_version_badge) and _version_badge.highlight:
		_version_badge.pulse = 0.5 + 0.5 * sin(_t * 2.8)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_mute"):
		SoundManager.toggle_mute()
		if _settings_panel.visible:
			_settings_panel.refresh()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause"):
		if _modal_backdrop.visible:
			if _update_panel != null and _update_panel.visible and not _update_panel.can_close():
				get_viewport().set_input_as_handled()
				return
			SoundManager.play_sfx("ui_click")
			_close_modals()
		elif _current == create_screen:
			show_select()
		elif _current == select_screen:
			if not select_screen.handle_back():
				show_menu()
		else:
			return
		get_viewport().set_input_as_handled()


func _build_menu() -> void:
	var last: Dictionary = SaveManager.last_character()
	_menu = Control.new()
	_menu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_menu.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_menu)

	_logo = GlorpLogo.new()
	_logo.position = Vector2((640.0 - _logo.size.x) * 0.5, _logo_y)
	_menu.add_child(_logo)

	var list := VBoxContainer.new()
	list.position = Vector2(248.0, 186.0 if not last.is_empty() else 204.0)
	list.custom_minimum_size = Vector2(144.0, 0.0)
	list.add_theme_constant_override("separation", 5)
	_menu.add_child(list)

	if not last.is_empty():
		list.add_child(_menu_item("Continuar", true, _play.bind(str(last["id"]))))
	list.add_child(_menu_item("Jugar", last.is_empty(), show_select))
	list.add_child(_menu_item("Ajustes", false, func() -> void: _open_modal(_settings_panel)))
	list.add_child(_menu_item("Controles", false, func() -> void: _open_modal(_controls_panel)))
	list.add_child(_menu_item("Salir", false, func() -> void: get_tree().quit()))
	_version_badge = _VersionBadge.new()
	_version_badge.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click")
		_open_modal(_update_panel)
	)
	_menu.add_child(_version_badge)
	_wire_menu_focus(list)
	_refresh_update_badge()
	_refresh_hero(last)
	(list.get_child(0) as Control).grab_focus.call_deferred()


func _wire_menu_focus(list: VBoxContainer) -> void:
	var count: int = list.get_child_count()
	if count == 0 or _version_badge == null:
		return
	var first_btn: Control = list.get_child(0) as Control
	var last_btn: Control = list.get_child(count - 1) as Control
	for i: int in range(count):
		var item: Control = list.get_child(i) as Control
		item.focus_neighbor_right = item.get_path_to(_version_badge)
		if i > 0:
			var prev_item: Control = list.get_child(i - 1) as Control
			item.focus_neighbor_top = item.get_path_to(prev_item)
			item.focus_previous = item.get_path_to(prev_item)
		if i < count - 1:
			var next_item: Control = list.get_child(i + 1) as Control
			item.focus_neighbor_bottom = item.get_path_to(next_item)
			item.focus_next = item.get_path_to(next_item)
	first_btn.focus_previous = first_btn.get_path_to(_version_badge)
	last_btn.focus_neighbor_bottom = last_btn.get_path_to(_version_badge)
	last_btn.focus_next = last_btn.get_path_to(_version_badge)
	_version_badge.focus_neighbor_top = _version_badge.get_path_to(last_btn)
	_version_badge.focus_neighbor_left = _version_badge.get_path_to(last_btn)
	_version_badge.focus_previous = _version_badge.get_path_to(last_btn)
	_version_badge.focus_next = _version_badge.get_path_to(first_btn)


func _updater() -> Node:
	return updater_ref if updater_ref != null else Updater


func _bind_updater() -> void:
	var u: Node = _updater()
	_bound_updater = u
	if u != null and u.has_signal("changed") and not u.is_connected("changed", _refresh_update_badge):
		u.connect("changed", _refresh_update_badge)


func _unbind_updater() -> void:
	if _bound_updater == null or not is_instance_valid(_bound_updater):
		_bound_updater = null
		return
	if _bound_updater.has_signal("changed") and _bound_updater.is_connected("changed", _refresh_update_badge):
		_bound_updater.disconnect("changed", _refresh_update_badge)
	_bound_updater = null


func _refresh_update_badge() -> void:
	if _version_badge == null or not is_instance_valid(_version_badge):
		return
	var u: Node = _updater()
	var cur: String = str(u.call("current_version")) if u != null else "0.0.0"
	var has_upd: bool = bool(u.call("has_update")) if u != null else false
	var st: int = int(u.get("state")) if u != null else Updater.State.IDLE
	if has_upd:
		_version_badge.highlight = true
		match st:
			Updater.State.DOWNLOADING:
				var pct: int = int(roundf(clampf(float(u.call("progress")), 0.0, 1.0) * 100.0))
				_version_badge.text = "Descargando… %d %%" % pct
			Updater.State.READY:
				_version_badge.text = "Actualización lista"
			_:
				var info: Dictionary = u.call("latest") as Dictionary
				var ver: String = str(info.get("version", "")).strip_edges()
				_version_badge.text = "¡Versión %s disponible!" % ver
	else:
		_version_badge.highlight = false
		_version_badge.text = cur if cur.begins_with("v") else "v" + cur


func _show_just_updated_banner() -> void:
	var u: Node = _updater()
	if u == null:
		return
	var ver: String = str(u.call("just_updated")).strip_edges()
	if ver == "":
		return
	var pill := PanelContainer.new()
	pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pill.z_index = 20
	pill.add_theme_stylebox_override("panel", UiTheme.make_sub_panel(UiTheme.TESLA_CYAN, Color(0.045, 0.060, 0.095, 0.94), 10, 4))
	var lbl := Label.new()
	lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl.text = "¡GLORP actualizado a la versión %s!" % ver
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.add_theme_font_size_override("font_size", 10)
	lbl.add_theme_color_override("font_color", UiTheme.AETHER_GOLD)
	pill.add_child(lbl)
	add_child(pill)
	pill.reset_size()
	var w: float = minf(560.0, pill.get_combined_minimum_size().x)
	if w >= 560.0:
		lbl.clip_text = true
		lbl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		pill.custom_minimum_size = Vector2(560.0, 0.0)
		pill.reset_size()
		w = 560.0
	pill.position = Vector2(roundf((640.0 - w) * 0.5), 8.0)
	_updated_banner = pill
	pill.modulate.a = 0.0
	var tw: Tween = create_tween()
	tw.tween_property(pill, "modulate:a", 1.0, 0.25)
	tw.tween_interval(3.4)
	tw.tween_property(pill, "modulate:a", 0.0, 0.9)
	tw.tween_callback(pill.queue_free)


func _refresh_hero(last: Dictionary) -> void:
	backdrop.hero_frames = PixelArtFactory.get_hero_frames(last.get("appearance", HeroArt.default_appearance()) as Dictionary, "idle")


# Botón del menú con un ojo a cada lado cuando está señalado.
func _menu_item(text: String, primary: bool, callback: Callable) -> Button:
	var b: Button = make_button(text, primary, callback, 144.0)
	b.mouse_entered.connect(b.grab_focus)
	var marks := Control.new()
	marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	marks.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	marks.visible = false
	marks.draw.connect(func() -> void:
		for side: float in [-1.0, 1.0]:
			var c := Vector2(-15.0 if side < 0.0 else marks.size.x + 15.0, floorf(marks.size.y * 0.5))
			for i: int in range(9):
				var hh: float = roundf(4.0 - absf(float(i) - 4.0) * 0.9)
				marks.draw_rect(Rect2(c.x - 4.0 + float(i), c.y - hh - 1.0, 1.0, hh * 2.0 + 2.0), Color("#6b3a88"))
				marks.draw_rect(Rect2(c.x - 4.0 + float(i), c.y - hh, 1.0, hh * 2.0), Color("#e4d8b8"))
			marks.draw_rect(Rect2(c.x - 1.0, c.y - 3.0, 3.0, 6.0), UiTheme.TESLA_CYAN)
			marks.draw_rect(Rect2(c.x, c.y - 2.0, 1.0, 4.0), Color("#0c0a12"))
	)
	b.add_child(marks)
	b.focus_entered.connect(marks.show)
	b.focus_exited.connect(marks.hide)
	return b


## Botón de las pantallas de inicio; a diferencia de los del juego, se maneja también con teclado.
static func make_button(text: String, primary: bool, callback: Callable, width: float = 0.0, font: int = 0) -> Button:
	var btn := Button.new()
	btn.text = text
	btn.custom_minimum_size = Vector2(width, 26.0 if primary else 21.0)
	if font > 0:
		btn.custom_minimum_size.y = 19.0
	btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	btn.add_theme_font_size_override("font_size", font if font > 0 else (14 if primary else 11))
	UiTheme.style_button(btn, UiTheme.BRASS_BRIGHT if primary else UiTheme.BRASS_BORDER, primary, 4, 1)
	btn.focus_mode = Control.FOCUS_ALL
	var ring: StyleBoxFlat = UiTheme.make_slot_style(UiTheme.TESLA_CYAN, Color.TRANSPARENT, 1)
	ring.draw_center = false
	ring.set_corner_radius_all(0)
	btn.add_theme_stylebox_override("focus", ring)
	btn.add_theme_color_override("font_focus_color", Color("#fffdf0"))
	btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click")
		callback.call()
	)
	return btn


## Marca un botón de un grupo de opciones como elegido.
static func style_choice(btn: Button, on: bool) -> void:
	var focus: StyleBox = btn.get_theme_stylebox("focus")
	UiTheme.style_button(btn, UiTheme.BRASS_BRIGHT if on else UiTheme.BRASS_BORDER, on, 4, 1)
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_stylebox_override("focus", focus)


static func make_heading(text: String) -> Control:
	var box := Control.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.position = Vector2(0.0, 14.0)
	var lbl: Label = UiTheme.make_title(text, 22)
	lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl.position = Vector2(120.0, 0.0)
	lbl.size = Vector2(400.0, 30.0)
	lbl.add_theme_constant_override("shadow_offset_y", 2)
	box.add_child(lbl)
	var tex: Texture2D = UiArt.flourish()
	var orn := TextureRect.new()
	orn.mouse_filter = Control.MOUSE_FILTER_IGNORE
	orn.texture = tex
	orn.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	orn.position = Vector2(320.0 - float(tex.get_width()) * 0.5, 30.0).floor()
	box.add_child(orn)
	return box


func _play_intro() -> void:
	var veil := ColorRect.new()
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.color = Color("#05040a")
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(veil)
	_logo_y = 14.0
	var tw: Tween = create_tween()
	tw.tween_property(veil, "modulate:a", 0.0, 0.9)
	tw.parallel().tween_property(self, "_logo_y", 26.0, 1.1).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_callback(veil.queue_free)


# --- Navegación ---

func show_menu() -> void:
	_menu.queue_free()
	_build_menu()
	move_child(_menu, backdrop.get_index() + 1)
	_go(_menu, Vector2.ZERO, 0.0)


func show_select() -> void:
	select_screen.visible = true
	select_screen.open()
	_go(select_screen, Vector2(5.0, -2.0), 0.55)


func show_create() -> void:
	create_screen.visible = true
	create_screen.open()
	_go(create_screen, Vector2(-6.0, 3.0), 0.75)


func _go(target: Control, pan: Vector2, dim: float) -> void:
	var from: Control = _current if is_instance_valid(_current) and _current != target and not _current.is_queued_for_deletion() else null
	_current = target
	backdrop.focus = pan
	backdrop.dim = dim
	if _swap != null and _swap.is_valid():
		_swap.kill()
	# Solo la pantalla de destino queda activa; una transición interrumpida no deja restos
	for s: Control in [_menu, select_screen, create_screen]:
		if s != target and s != from:
			s.visible = false
	target.visible = true
	target.modulate.a = 0.0
	_swap = create_tween()
	if from != null:
		_swap.tween_property(from, "modulate:a", 0.0, 0.14)
		_swap.tween_callback(from.hide)
	_swap.tween_property(target, "modulate:a", 1.0, 0.22)


func _play(id: String) -> void:
	if ScreenFade.is_busy():
		return
	if SaveManager.load_character(id):
		_enter_world()
	else:
		show_select()


func _enter_world() -> void:
	ScreenFade.change_scene(get_tree(), WORLD_SCENE_PATH)


func _build_modals() -> void:
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.visible = false
	_modal_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.color = Color(0.015, 0.018, 0.034, 0.78)
	add_child(_modal_backdrop)

	_settings_panel = SettingsPanel.new()
	_settings_panel.closed.connect(_close_modals)
	add_child(_settings_panel)

	_update_panel = UpdatePanel.new()
	_update_panel.updater_ref = updater_ref
	_update_panel.closed.connect(_close_modals)
	add_child(_update_panel)

	_controls_panel = PanelContainer.new()
	_controls_panel.visible = false
	_controls_panel.add_theme_stylebox_override("panel", UiTheme.make_ornate_panel(UiTheme.BRASS_BORDER, UiTheme.PANEL_BG, 14, 10))
	UiTheme.attach_corner_rivets(_controls_panel)
	add_child(_controls_panel)

	var vbox := VBoxContainer.new()
	vbox.add_theme_constant_override("separation", 7)
	_controls_panel.add_child(vbox)

	var hdr := HBoxContainer.new()
	vbox.add_child(hdr)
	hdr.add_child(UiTheme.make_title("Controles"))
	var close_btn := UiTheme.make_close_button()
	close_btn.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_click")
		_close_modals()
	)
	hdr.add_child(close_btn)
	vbox.add_child(UiTheme.make_divider())

	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 12)
	grid.add_theme_constant_override("v_separation", 4)
	vbox.add_child(grid)

	var entries: Array[Array] = [
		["WASD / Flechas", "Moverse"],
		["I", "Inventario"],
		["Clic izq. / J", "Arma 1"],
		["C", "Estadísticas"],
		["Mayús / Espacio", "Impulso"],
		["T", "Habilidades"],
		["Clic der. / K", "Arma 2 o habilidad 1"],
		["Tab", "Mapa"],
		["X / Q / R", "Habilidades 1 a 3"],
		["Alt", "Ver botín"],
		["F / G / V", "Habilidades 4 a 6"],
		["1 – 4", "Cinturón"],
		["E", "Interactuar"],
		["Esc", "Cerrar / Pausa"],
		["M", "Silenciar"],
		["B", "Portal al Bastión"],
		["Enter", "Chat de la sala"],
	]
	for pair: Array in entries:
		for i: int in range(2):
			var lbl := Label.new()
			lbl.text = String(pair[i])
			lbl.custom_minimum_size = Vector2(78.0, 0.0)
			lbl.add_theme_font_size_override("font_size", 9)
			lbl.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT if i == 0 else UiTheme.TEXT_PARCHMENT)
			grid.add_child(lbl)


func _open_modal(panel: Control) -> void:
	_close_modals()
	_menu_focus = get_viewport().gui_get_focus_owner()
	if _menu_focus != null:
		_menu_focus.release_focus()
	_modal_backdrop.visible = true
	if panel == _settings_panel:
		_settings_panel.open_panel()
	elif panel == _update_panel:
		_update_panel.open_panel()
	else:
		panel.visible = true
	panel.reset_size()
	panel.position = ((Vector2(640.0, 360.0) - panel.get_combined_minimum_size()) * 0.5).round()


func _close_modals() -> void:
	if _update_panel != null and _update_panel.visible and not _update_panel.can_close():
		return
	var was_open: bool = _modal_backdrop.visible
	_modal_backdrop.visible = false
	_controls_panel.visible = false
	_settings_panel.close_panel()
	if _update_panel != null:
		_update_panel.close_panel()
	if was_open and _menu_focus != null and _menu_focus.is_visible_in_tree():
		_menu_focus.grab_focus()
