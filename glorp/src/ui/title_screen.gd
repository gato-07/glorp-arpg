class_name TitleScreen
extends Control
## Presentación, menú y, sobre el mismo fondo vivo, las pantallas de selección y creación de personaje.

const WORLD_SCENE_PATH: String = "res://src/world/world_root.tscn"
const COVER_TIME: float = 0.24
const REVEAL_TIME: float = 0.32
const MENU_LOGO: Vector2 = Vector2(18.0, 18.0)
const MENU_RIGHT: float = 608.0 # borde derecho de los botones; ahí empieza la tubería
const MENU_BUTTON: Vector2 = Vector2(182.0, 27.0)
const MENU_PRIMARY: Vector2 = Vector2(204.0, 34.0)
const MENU_GAP: int = 7
## La primera pulsación usa el primero: se preparan en este orden
const SOUNDS: Array[String] = ["ui_start", "ui_hover", "ui_press", "ui_open", "ui_back", "ui_goo", "ui_gate", "ui_play"]
const PAD_BUTTONS: Dictionary[StringName, JoyButton] = {&"ui_accept": JOY_BUTTON_A, &"ui_cancel": JOY_BUTTON_B}

## La presentación solo sale al arrancar el juego; al volver del mundo se va directo al menú.
static var intro_seen: bool = false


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
var _logo_y: float = MENU_LOGO.y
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
## La pantalla que se ve; mientras el telón se cierra aún es la anterior a `_current`.
var _shown: Control
var _wipe: TitleWipe
var _hatch: TitleHatch
var _intro: TitleIntro
var _intro_leaving: bool = false
var _modal: Control
var _controls_close: Button
var _controls_grid: GridContainer
## Entrada escalonada de la pantalla visible: 0 fuera, 1 en su sitio
var _enter: float = 1.0:
	set(v):
		_enter = v
		_pose_screen(_shown, v)
## Opción del menú que recupera el foco al volver
var _menu_pick: String = ""
var _menu_buttons: Array[TitleButton] = []
var _rail: TitleRail
var _menu_slide: Tween
var _chores: Array[Callable] = []
var _pad_events: Dictionary[StringName, InputEvent] = {}


## Godot 4.8 mueve el foco con el mando, pero no trae botón de aceptar ni de volver.
## Solo valen mientras existe la portada: en la partida no cambia nada.
func _enter_tree() -> void:
	for action: StringName in PAD_BUTTONS:
		var ev := InputEventJoypadButton.new()
		ev.device = -1
		ev.button_index = PAD_BUTTONS[action]
		if not InputMap.action_has_event(action, ev):
			InputMap.action_add_event(action, ev)
			_pad_events[action] = ev


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	SoundManager.warm(SOUNDS)
	PropVariants.prepare()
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
	_current = _menu
	_shown = _menu
	if intro_seen:
		_show_just_updated_banner()
		_play_opening()
	else:
		_start_intro()
	MusicManager.play_theme("title")
	_warm_up()


func _exit_tree() -> void:
	_unbind_updater()
	for action: StringName in _pad_events:
		InputMap.action_erase_event(action, _pad_events[action])
	_pad_events.clear()


func _process(delta: float) -> void:
	_t += delta
	if not _chores.is_empty():
		var chore: Callable = _chores.pop_front()
		if chore.is_valid():
			chore.call()
	# El logotipo flota de celda en celda, sin difuminarse
	_logo.position.y = _logo_y + roundf(sin(_t * 0.8) * 1.4) * GlorpLogo.CELL
	if _version_badge != null and is_instance_valid(_version_badge) and _version_badge.highlight:
		_version_badge.pulse = 0.5 + 0.5 * sin(_t * 2.8)


func _input(event: InputEvent) -> void:
	TitleButton.note_input(event)
	if _intro == null or _intro_leaving or ScreenFade.is_busy():
		return
	if event.is_action_pressed("toggle_mute"):
		SoundManager.toggle_mute()
		get_viewport().set_input_as_handled()
	elif TitleIntro.is_start(event):
		# Se consume aquí: ningún botón del menú llega a ver esta pulsación
		get_viewport().set_input_as_handled()
		_leave_intro()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("toggle_mute"):
		SoundManager.toggle_mute()
		if _settings_panel.visible:
			_settings_panel.refresh()
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		if ScreenFade.is_busy() or _intro != null and not _intro_leaving:
			return
		if _modal_backdrop.visible:
			if _update_panel != null and _update_panel.visible and not _update_panel.can_close():
				get_viewport().set_input_as_handled()
				return
			SoundManager.play_sfx("ui_back")
			_close_modals()
		elif _current == create_screen:
			SoundManager.play_sfx("ui_back")
			if not create_screen.handle_back():
				show_select()
		elif _current == select_screen:
			SoundManager.play_sfx("ui_back")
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
	_logo.position = MENU_LOGO
	_menu.add_child(_logo)

	var rows: Array[Array] = []
	if not last.is_empty():
		rows.append(["Continuar", true, "", _play.bind(str(last["id"]))])
	rows.append(["Jugar", last.is_empty(), "ui_play", show_select])
	rows.append(["Ajustes", false, "ui_open", func() -> void: _open_modal(_settings_panel)])
	rows.append(["Controles", false, "ui_open", func() -> void: _open_modal(_controls_panel)])
	rows.append(["Salir", false, "ui_back", func() -> void: get_tree().quit()])
	var tall: float = MENU_PRIMARY.y + float(rows.size() - 1) * (MENU_BUTTON.y + float(MENU_GAP))
	var list := VBoxContainer.new()
	list.position = Vector2(MENU_RIGHT - MENU_PRIMARY.x, floorf(226.0 - tall * 0.5))
	list.custom_minimum_size = Vector2(MENU_PRIMARY.x, tall)
	list.add_theme_constant_override("separation", MENU_GAP)
	_rail = TitleRail.new()
	_rail.position = Vector2(MENU_RIGHT - 18.0, 0.0)
	_menu.add_child(list)

	_menu_buttons.clear()
	var y: float = list.position.y
	for i: int in range(rows.size()):
		var row: Array = rows[i]
		var s: Vector2 = MENU_PRIMARY if bool(row[1]) else MENU_BUTTON
		var b: TitleButton = _menu_item(str(row[0]), bool(row[1]), str(row[2]), row[3] as Callable, s, i)
		list.add_child(b)
		_menu_buttons.append(b)
		_rail.joints.append(int(y + s.y * 0.5))
		y += s.y + float(MENU_GAP)
	_menu.add_child(_rail)
	_menu.move_child(_rail, list.get_index())
	_version_badge = _VersionBadge.new()
	_version_badge.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_open")
		_open_modal(_update_panel)
	)
	_menu.add_child(_version_badge)
	_wire_menu_focus(list)
	_refresh_update_badge()
	_refresh_hero(last)
	_focus_menu.call_deferred()


func _focus_menu() -> void:
	if _current != _menu or _intro != null and not _intro_leaving or _modal_backdrop.visible:
		return
	var pick: TitleButton = _menu_buttons[0]
	for b: TitleButton in _menu_buttons:
		if b.text == _menu_pick:
			pick = b
	pick.grab_focus()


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


func _menu_item(text: String, primary: bool, sfx: String, callback: Callable, min_size: Vector2, variant: int) -> TitleButton:
	var b := TitleButton.new(text, primary, min_size, variant)
	b.pointer = true
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.pressed.connect(func() -> void:
		if ScreenFade.is_busy():
			return
		_menu_pick = text
		if sfx != "":
			SoundManager.play_sfx(sfx)
		callback.call()
	)
	return b


## Botón de las pantallas de inicio; a diferencia de los del juego, se maneja también con teclado.
## Los de texto normal y 90 px o más llevan el marco forjado; los pequeños, el liso.
## `sfx`: sonido al pulsar; "" usa el de siempre según el marco y "none" lo deja mudo.
static func make_button(text: String, primary: bool, callback: Callable, width: float = 0.0, font: int = 0, sfx: String = "") -> Button:
	var btn: Button
	var framed: bool = font == 0 and width >= 90.0
	if framed:
		btn = TitleButton.new(text, primary, Vector2(width, 30.0 if primary else 25.0), text.hash() % 7)
	else:
		btn = Button.new()
		btn.text = text
		btn.custom_minimum_size = Vector2(width, 26.0 if primary else 21.0)
		if font > 0:
			btn.custom_minimum_size.y = 19.0
		btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		btn.add_theme_font_size_override("font_size", font if font > 0 else (14 if primary else 11))
		UiTheme.style_button(btn, UiTheme.BRASS_BRIGHT if primary else UiTheme.BRASS_BORDER, primary, 4, 1)
		btn.focus_mode = Control.FOCUS_ALL
		btn.add_theme_stylebox_override("focus", _focus_ring())
		btn.add_theme_color_override("font_focus_color", Color("#fffdf0"))
	var sound: String = sfx if sfx != "" else ("ui_press" if framed else "ui_click")
	btn.pressed.connect(func() -> void:
		if sound != "none":
			SoundManager.play_sfx(sound)
		callback.call()
	)
	return btn


static func _focus_ring() -> StyleBoxFlat:
	var ring: StyleBoxFlat = UiTheme.make_slot_style(UiTheme.TESLA_CYAN, Color.TRANSPARENT, 1)
	ring.draw_center = false
	ring.set_corner_radius_all(0)
	return ring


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


# Trabajo para los ratos muertos, a pieza por fotograma: telón, engranajes, marcos y héroes listos antes de la primera transición.
func _warm_up() -> void:
	_chores = [TitleWipe.leaf_texture]
	for i: int in range(TitleWipe.GEAR_FRAMES):
		_chores.append(TitleWipe.gear_texture.bind(i))
	for s: Control in [select_screen, create_screen]:
		for n: Node in s.find_children("*", "Button", true, false):
			if n is TitleButton:
				_chores.append((n as TitleButton).warm)
	for info: Dictionary in SaveManager.list_characters():
		if not bool(info["corrupt"]):
			_chores.append(PixelArtFactory.get_hero_frames.bind(info["appearance"], "idle"))


func _veil(time: float) -> void:
	var veil := ColorRect.new()
	veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	veil.color = Color("#05040a")
	veil.z_index = 40
	veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(veil)
	var tw: Tween = create_tween()
	tw.tween_property(veil, "modulate:a", 0.0, time)
	tw.tween_callback(veil.queue_free)


# Al volver del mundo: directo al menú, con los botones entrando.
func _play_opening() -> void:
	backdrop.focus = _pan_of(_menu)
	backdrop.snap()
	_veil(0.5)
	_enter = 0.0
	_swap = create_tween()
	_swap.tween_property(self, "_enter", 1.0, 0.5)


# --- Presentación ---

func _start_intro() -> void:
	_menu.visible = false
	_set_live(_menu, false, false)
	_intro = TitleIntro.new()
	_intro.finished.connect(_end_intro)
	add_child(_intro)
	move_child(_intro, _menu.get_index() + 1)
	backdrop.focus = Vector2.ZERO
	backdrop.crane = -56.0 if CameraDirector.is_enabled() else 0.0
	backdrop.snap()
	_veil(0.9)
	# La cámara baja del cielo al pueblo mientras cae el logotipo
	_swap = create_tween().set_parallel()
	_swap.tween_property(backdrop, "crane", -7.0, 1.3).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_swap.tween_property(_intro, "arrive", 1.0, 1.2).set_delay(0.25)


func _leave_intro() -> void:
	_intro_leaving = true
	intro_seen = true
	SoundManager.play_sfx("ui_start", 0.02, -4.0)
	backdrop.excite()
	_intro.leave(MENU_LOGO)
	_go(_menu, 0.0, TitleWipe.Style.GOO)
	_logo.modulate.a = 0.0
	_focus_menu()
	_show_just_updated_banner()


func _end_intro() -> void:
	if _intro == null:
		return
	_intro.queue_free()
	_intro = null
	_intro_leaving = false
	_t = 0.0 # el del menú arranca donde el otro se ha posado
	_logo.modulate.a = 1.0


# --- Navegación ---

func show_menu() -> void:
	var seen: bool = _shown == _menu
	var old: Control = _menu
	_build_menu()
	move_child(_menu, old.get_index())
	_menu.visible = seen
	if seen:
		_shown = _menu
	old.get_parent().remove_child(old)
	old.queue_free()
	_go(_menu, 0.0, TitleWipe.Style.GOO)


func show_select() -> void:
	var from_create: bool = _current == create_screen
	select_screen.visible = true
	select_screen.open()
	_go(select_screen, 0.55, TitleWipe.Style.GATE if from_create else TitleWipe.Style.GOO)


func show_create() -> void:
	create_screen.visible = true
	create_screen.open()
	_go(create_screen, 0.75, TitleWipe.Style.GATE)


# Encuadre de cada pantalla, en celdas
func _pan_of(screen: Control) -> Vector2:
	if not CameraDirector.is_enabled():
		return Vector2.ZERO
	if screen == select_screen:
		return Vector2(22.0, -5.0)
	if screen == create_screen:
		return Vector2(-24.0, 3.0)
	return Vector2(6.0, -2.0)


## Único camino entre pantallas. La de destino recibe el teclado desde ya; el ratón, cuando se ve.
## Si se interrumpe, el telón sigue desde donde estaba y solo quedan la visible y la nueva.
func _go(target: Control, dim: float, style: int) -> void:
	if _intro != null and target != _menu:
		_end_intro()
	_current = target
	backdrop.focus = _pan_of(target)
	backdrop.crane = 0.0
	backdrop.dim = dim
	if _swap != null and _swap.is_valid():
		_swap.kill()
	for s: Control in [_menu, select_screen, create_screen]:
		_set_live(s, s == target, s == target and s == _shown)
		if s != target and s != _shown:
			s.visible = false
	target.visible = true
	_swap = create_tween()
	if _intro != null:
		_enter = 0.0
		_set_live(target, true, true)
		_swap.tween_property(self, "_enter", 1.0, 0.45).set_delay(0.12)
		return
	_wipe.arm(style)
	if _shown != target:
		target.modulate.a = 0.0
		_swap.tween_property(_wipe, "cover", 1.0, COVER_TIME * (1.0 - _wipe.cover)).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN)
		SoundManager.play_sfx("ui_goo" if style == TitleWipe.Style.GOO else "ui_gate", 0.05, -13.0)
	_swap.tween_callback(_uncover)
	_swap.tween_property(_wipe, "cover", 0.0, REVEAL_TIME).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_swap.parallel().tween_property(self, "_enter", 1.0, REVEAL_TIME)


# Con el telón cerrado (o a la vuelta de un arrepentimiento) se cambia lo que hay detrás.
func _uncover() -> void:
	if _shown != _current:
		if is_instance_valid(_shown):
			_enter = 1.0
			_shown.visible = false
		_shown = _current
		_enter = 0.0
	_shown.modulate.a = 1.0
	_set_live(_shown, true, true)


# Una pantalla que se va no oye nada; una que llega oye el teclado antes que el ratón.
func _set_live(screen: Control, keys: bool, pointer: bool) -> void:
	screen.focus_behavior_recursive = Control.FOCUS_BEHAVIOR_INHERITED if keys else Control.FOCUS_BEHAVIOR_DISABLED
	screen.mouse_behavior_recursive = Control.MOUSE_BEHAVIOR_INHERITED if pointer else Control.MOUSE_BEHAVIOR_DISABLED


func _pose_screen(screen: Control, v: float) -> void:
	if not is_instance_valid(screen):
		return
	var movers: Array[Array] = []
	if screen == _menu:
		for b: TitleButton in _menu_buttons:
			movers.append([b, Vector2(250.0, 0.0)])
		movers.append([_rail, Vector2(60.0, 0.0)])
		movers.append([_version_badge, Vector2(0.0, 40.0)])
	elif screen.has_method("movers"):
		movers = screen.call("movers")
	var slides: bool = CameraDirector.is_enabled()
	var n: float = float(maxi(1, movers.size() - 1))
	for i: int in range(movers.size()):
		var c: Control = movers[i][0]
		var u: float = clampf(v * 1.55 - 0.55 * float(i) / n, 0.0, 1.0)
		var off: Vector2 = ((movers[i][1] as Vector2) * pow(1.0 - u, 3.0)).round() if slides else Vector2.ZERO
		if c is TitleButton and (c as TitleButton).pointer:
			(c as TitleButton).slide = off
		c.offset_transform_enabled = off != Vector2.ZERO
		c.offset_transform_position = off
		c.modulate.a = 1.0 if slides and screen == _menu else minf(1.0, u * (2.2 if slides else 1.0))


func _play(id: String) -> void:
	if ScreenFade.is_busy():
		return
	if SaveManager.load_character(id):
		SoundManager.play_sfx("ui_play", 0.02, -5.0)
		_enter_world()
	else:
		show_select()


func _enter_world() -> void:
	ScreenFade.change_scene(get_tree(), WORLD_SCENE_PATH)


func _build_modals() -> void:
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.visible = false
	_modal_backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.color = Color(0.015, 0.018, 0.034, 0.66)
	_modal_backdrop.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_modal_backdrop.draw.connect(func() -> void:
		if _modal != null and _modal.modulate.a >= 1.0:
			TitleHatch.draw_chains(_modal_backdrop, _modal.get_rect())
	)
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
	_controls_close = UiTheme.make_close_button()
	_controls_close.focus_mode = Control.FOCUS_ALL
	_controls_close.add_theme_stylebox_override("focus", _focus_ring())
	_controls_close.pressed.connect(func() -> void:
		SoundManager.play_sfx("ui_back")
		_close_modals()
	)
	hdr.add_child(_controls_close)
	vbox.add_child(UiTheme.make_divider())

	_controls_grid = GridContainer.new()
	_controls_grid.columns = 4
	_controls_grid.add_theme_constant_override("h_separation", 12)
	_controls_grid.add_theme_constant_override("v_separation", 4)
	vbox.add_child(_controls_grid)

	_hatch = TitleHatch.new()
	_hatch.delivered.connect(_modal_backdrop.queue_redraw)
	add_child(_hatch)
	_wipe = TitleWipe.new()
	add_child(_wipe)


# Se rehace al abrir: las teclas de habilidad son las que el jugador tenga puestas.
func _fill_controls() -> void:
	for c: Node in _controls_grid.get_children():
		_controls_grid.remove_child(c)
		c.queue_free()
	var entries: Array[Array] = [
		["WASD / Flechas", "Moverse"],
		["I", "Inventario"],
		["Clic izq. / J", "Arma 1"],
		["C", "Estadísticas"],
		["Mayús / Espacio", "Impulso"],
		["T", "Habilidades"],
		["Clic der. / K", "Arma 2 o habilidad 1"],
		["Tab", "Mapa"],
		[SkillKeys.summary(0, 3), "Habilidades 1 a 3"],
		["Alt", "Ver botín"],
		[SkillKeys.summary(3, 3), "Habilidades 4 a 6"],
		["1 – 4", "Cinturón"],
	]
	if SkillKeys.extra_enabled():
		entries.append_array([[SkillKeys.summary(6, 3), "Extra 1 a 3"], ["L", "Encargos"], [SkillKeys.summary(9, 3), "Extra 4 a 6"], ["Esc", "Cerrar / Pausa"], ["E", "Interactuar"]])
	else:
		entries.append_array([["E", "Interactuar"], ["Esc", "Cerrar / Pausa"], ["L", "Encargos"]])
	entries.append_array([["B", "Portal al Bastión"], ["M", "Silenciar"], ["Enter", "Chat de la sala"]])
	for pair: Array in entries:
		for i: int in range(2):
			var lbl := Label.new()
			lbl.text = String(pair[i])
			lbl.custom_minimum_size = Vector2(78.0, 0.0)
			lbl.add_theme_font_size_override("font_size", 9)
			lbl.add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT if i == 0 else UiTheme.TEXT_PARCHMENT)
			_controls_grid.add_child(lbl)


func _open_modal(panel: Control) -> void:
	if ScreenFade.is_busy():
		return
	_close_modals()
	if _modal != null: # el de actualización, instalando, no se deja cerrar
		return
	_menu_focus = get_viewport().gui_get_focus_owner()
	if _menu_focus != null:
		_menu_focus.release_focus()
	_set_live(_menu, false, false)
	_modal = panel
	_modal_backdrop.visible = true
	if panel == _settings_panel:
		_settings_panel.open_panel()
	elif panel == _update_panel:
		_update_panel.open_panel()
	else:
		_fill_controls()
		panel.visible = true
	panel.reset_size()
	panel.position = ((Vector2(640.0, 360.0) - panel.get_combined_minimum_size()) * 0.5).round()
	_hatch.deliver(panel, Rect2(panel.position, panel.get_combined_minimum_size()))
	_slide_menu(false)
	if panel == _controls_panel:
		_controls_close.grab_focus()


# Con un panel abierto los botones se recogen hacia la tubería; no toca el telón ni a `_swap`.
func _slide_menu(back: bool) -> void:
	if _menu_slide != null and _menu_slide.is_valid():
		_menu_slide.kill()
	var to: float = 1.0 if back else 0.0
	_menu_slide = create_tween()
	_menu_slide.tween_method(func(a: float) -> void: _menu.modulate.a = a, _menu.modulate.a, to, 0.18)


func _close_modals() -> void:
	if _update_panel != null and _update_panel.visible and not _update_panel.can_close():
		return
	var was_open: bool = _modal_backdrop.visible
	var rect: Rect2 = _modal.get_rect() if _modal != null else Rect2()
	_modal = null
	_modal_backdrop.visible = false
	_controls_panel.visible = false
	_settings_panel.close_panel()
	if _update_panel != null:
		_update_panel.close_panel()
	if not was_open:
		return
	_hatch.take_away(rect)
	_set_live(_menu, true, true)
	_slide_menu(true)
	if is_instance_valid(_menu_focus) and _menu_focus.is_visible_in_tree():
		_menu_focus.grab_focus()
