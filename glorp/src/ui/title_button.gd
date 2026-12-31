class_name TitleButton
extends Button
## Botón de las pantallas de inicio con marco forjado: se hunde al pulsar, suelta chispas y gotea.
## El ratón y el foco solo suenan si hubo una entrada de verdad, nunca porque el menú se mueva solo.

const INPUT_WINDOW_MS: int = 90
const TICK_GAP_MS: int = 55
const DRIP_FPS: float = 9.0
const MAX_BITS: int = 9
const GOO: Array[Color] = [Color("#1b8f6b"), Color("#3fd68a"), Color("#c4ffd9")]

static var _nav_ms: int = -100000
static var _tick_ms: int = -100000

var variant: int = 0
var primary: bool = false
## Con ojo indicador y empujón lateral (columna del menú)
var pointer: bool = false
## Desplazamiento de la entrada del menú; se suma al empujón del foco
var slide: Vector2 = Vector2.ZERO

var _fx: Control
var _t: float = 0.0
var _flash: float = 0.0
var _nudge: float = 0.0
var _drip_t: float = 0.0
var _drip_x: int = 0
var _bits: Array[Dictionary] = []
var _framed: Vector2i = Vector2i.ZERO


## La portada avisa aquí de cada entrada: solo cuentan mover el ratón y navegar.
static func note_input(event: InputEvent) -> void:
	var moved: bool = event is InputEventMouseMotion and (event as InputEventMouseMotion).relative != Vector2.ZERO
	if not moved and not event is InputEventMouse:
		for a: StringName in [&"ui_up", &"ui_down", &"ui_left", &"ui_right", &"ui_focus_next", &"ui_focus_prev"]:
			moved = moved or event.is_action_pressed(a, true)
	if moved:
		_nav_ms = Time.get_ticks_msec()


static func user_is_navigating() -> bool:
	return Time.get_ticks_msec() - _nav_ms <= INPUT_WINDOW_MS


## Roce del foco o del ratón. Devuelve si ha sonado.
static func tick() -> bool:
	var now: int = Time.get_ticks_msec()
	if not user_is_navigating() or now - _tick_ms < TICK_GAP_MS:
		return false
	_tick_ms = now
	SoundManager.play_sfx("ui_hover", 0.10, -17.0)
	return true


func _init(label: String = "", is_primary: bool = false, min_size: Vector2 = Vector2(120.0, 26.0), art_variant: int = 0) -> void:
	text = label
	primary = is_primary
	variant = art_variant
	custom_minimum_size = min_size
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	focus_mode = Control.FOCUS_ALL
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	add_theme_font_size_override("font_size", 15 if is_primary else 12)
	add_theme_color_override("font_color", UiTheme.BRASS_BRIGHT if is_primary else UiTheme.TEXT_PARCHMENT)
	add_theme_color_override("font_hover_color", Color("#fffdf0"))
	add_theme_color_override("font_focus_color", Color("#fffdf0"))
	add_theme_color_override("font_hover_pressed_color", Color("#a6ffd0"))
	add_theme_color_override("font_pressed_color", Color("#a6ffd0"))
	add_theme_color_override("font_disabled_color", Color("#6d7180"))
	add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.9))
	add_theme_constant_override("shadow_offset_x", 1)
	add_theme_constant_override("shadow_offset_y", 1)
	add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	_fx = Control.new()
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx.draw.connect(_draw_fx)
	add_child(_fx)
	_drip_t = -randf_range(1.0, 7.0)


func _ready() -> void:
	resized.connect(_reframe)
	mouse_entered.connect(_on_hover)
	focus_entered.connect(_on_focus)
	focus_exited.connect(_reframe.bind(true))
	button_down.connect(_burst)
	_reframe()


func _on_hover() -> void:
	if disabled or not user_is_navigating():
		return
	tick()
	if not has_focus():
		grab_focus()


func _on_focus() -> void:
	_reframe(true)
	tick()


# Un marco por estado, a su tamaño exacto. Con foco, el reposo usa el marco encendido.
func _reframe(force: bool = false) -> void:
	var s := Vector2i(size.round())
	if s.x < 16 or s.y < 12 or (s == _framed and not force):
		return
	_framed = s
	var inner: Rect2i = MenuFrameArt.text_rect(s, primary)
	# El texto se centra en el hueco sin que su altura de línea agrande el botón
	var mid: float = float(inner.position.y) + float(inner.size.y) * 0.5
	var half: float = minf(mid, float(s.y) - mid) - 1.0
	var rest: int = MenuFrameArt.State.HOVER if has_focus() else MenuFrameArt.State.NORMAL
	for row: Array in [["normal", rest, 0], ["hover", MenuFrameArt.State.HOVER, 0], ["pressed", MenuFrameArt.State.PRESSED, 1], ["hover_pressed", MenuFrameArt.State.PRESSED, 1], ["disabled", MenuFrameArt.State.DISABLED, 0]]:
		var sb := StyleBoxTexture.new()
		sb.texture = MenuFrameArt.frame(s, int(row[1]), variant, primary)
		sb.content_margin_left = float(inner.position.x)
		sb.content_margin_right = float(s.x - inner.end.x)
		sb.content_margin_top = mid - half + float(row[2])
		sb.content_margin_bottom = float(s.y) - mid - half - float(row[2])
		add_theme_stylebox_override(str(row[0]), sb)


## Pinta ya los marcos, aunque el botón aún no se vea.
func warm() -> void:
	var s := Vector2i(custom_minimum_size.max(size).round())
	for state: int in [MenuFrameArt.State.NORMAL, MenuFrameArt.State.HOVER, MenuFrameArt.State.PRESSED, MenuFrameArt.State.DISABLED]:
		MenuFrameArt.frame(s, state, variant, primary)


func _burst() -> void:
	_flash = 1.0
	for i: int in range(6):
		if _bits.size() >= MAX_BITS:
			break
		_bits.append({"p": Vector2(randf_range(0.15, 0.85) * size.x, size.y - 2.0), "v": Vector2(randf_range(-38.0, 38.0), randf_range(-62.0, -18.0)), "life": randf_range(0.30, 0.50), "goo": i % 3 != 0})


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	_flash = maxf(0.0, _flash - delta * 4.5)
	var lit: bool = has_focus() and not disabled
	if pointer:
		_nudge = move_toward(_nudge, 1.0 if lit else 0.0, delta * 9.0)
		var off := Vector2(-roundf(_nudge * 7.0), 0.0) + slide
		offset_transform_enabled = off != Vector2.ZERO
		offset_transform_position = off.round()
	for i: int in range(_bits.size() - 1, -1, -1):
		var b: Dictionary = _bits[i]
		b["life"] = float(b["life"]) - delta
		b["v"] = (b["v"] as Vector2) + Vector2(0.0, 260.0 * delta)
		b["p"] = (b["p"] as Vector2) + (b["v"] as Vector2) * delta
		if float(b["life"]) <= 0.0:
			_bits.remove_at(i)
	if not disabled:
		var before: float = _drip_t
		_drip_t += delta * (2.0 if lit and _drip_t < 0.0 else 1.0)
		if before < 0.0 and _drip_t >= 0.0:
			var at: PackedInt32Array = MenuFrameArt.drip_points(Vector2i(size.round()), variant)
			_drip_x = at[randi() % at.size()] if not at.is_empty() else -1
		elif _drip_t * DRIP_FPS >= 6.0:
			_drip_t = -randf_range(3.0, 8.0)
	_fx.queue_redraw()


func _draw_fx() -> void:
	if not disabled and _drip_t >= 0.0 and _drip_x >= 0:
		_fx.draw_texture(MenuFrameArt.drip(clampi(int(_drip_t * DRIP_FPS), 0, 5)), Vector2(float(_drip_x) - 4.0, size.y - 1.0).round())
	for b: Dictionary in _bits:
		var col: Color = GOO[1] if bool(b["goo"]) else UiTheme.TESLA_CYAN
		_fx.draw_rect(Rect2((b["p"] as Vector2).round(), Vector2(2.0, 2.0)), col)
	if _flash > 0.0:
		_fx.draw_rect(Rect2(3.0, 3.0, size.x - 6.0, size.y - 6.0), Color(0.55, 1.0, 0.80, 0.30 * _flash))
	if not has_focus() or disabled:
		return
	# Chispa de bobina que recorre el marco
	var w: float = size.x - 2.0
	var h: float = size.y - 2.0
	var loop: float = (w + h) * 2.0
	for k: int in range(7):
		var d: float = fposmod(_t * 150.0 - float(k) * 3.0, loop)
		var p := Vector2(1.0 + d, 0.0)
		if d > w + h + w:
			p = Vector2(0.0, 1.0 + loop - d)
		elif d > w + h:
			p = Vector2(1.0 + w - (d - w - h), size.y - 1.0)
		elif d > w:
			p = Vector2(size.x - 1.0, 1.0 + d - w)
		_fx.draw_rect(Rect2(p.round(), Vector2(2.0, 1.0) if k > 0 else Vector2(2.0, 2.0)), Color(UiTheme.TESLA_CYAN.lerp(Color.WHITE, 0.7 if k < 2 else 0.0), 1.0 - float(k) * 0.13))
	if pointer:
		_draw_eye(Vector2(-14.0, floorf(size.y * 0.5)))


# Ojo de glorp que señala la opción
func _draw_eye(c: Vector2) -> void:
	var blink: bool = fposmod(_t, 3.1) < 0.12
	for i: int in range(11):
		var hh: float = 1.0 if blink else roundf(5.0 - absf(float(i) - 5.0) * 0.85)
		_fx.draw_rect(Rect2(c.x - 5.0 + float(i), c.y - hh - 1.0, 1.0, hh * 2.0 + 2.0), GOO[0])
		if not blink:
			_fx.draw_rect(Rect2(c.x - 5.0 + float(i), c.y - hh, 1.0, hh * 2.0), Color("#e4d8b8"))
	if blink:
		return
	var look: float = 1.0 + roundf(sin(_t * 2.2) * 0.6)
	_fx.draw_rect(Rect2(c.x - 1.0 + look, c.y - 3.0, 4.0, 6.0), GOO[1])
	_fx.draw_rect(Rect2(c.x + 0.0 + look, c.y - 3.0, 2.0, 6.0), Color("#0c0a12"))
	_fx.draw_rect(Rect2(c.x - 1.0 + look, c.y - 3.0, 1.0, 1.0), Color.WHITE)
