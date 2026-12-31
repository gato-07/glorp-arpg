class_name TitleIntro
extends Control
## Presentación: logotipo a tamaño grande y la placa «Pulsa un botón para continuar» colgada de él.

signal finished()

const TEXT: String = "Pulsa un botón para continuar"
const LOGO_CELL: float = 3.0
const LOGO_POS: Vector2 = Vector2(62.0, 10.0)
const PLATE: Vector2i = Vector2i(292, 40)
const PLATE_POS: Vector2 = Vector2(174.0, 238.0)
const LEAVE_TIME: float = 0.30
const MAX_BITS: int = 34

var logo: GlorpLogo
## 0..1 de la entrada; la portada lo anima
var arrive: float = 0.0

var _label: Label
var _hang: Control
var _bits_layer: Control
var _bits: Array[Dictionary] = []
var _t: float = 0.0
var _leaving: float = -1.0
var _to: Vector2 = Vector2.ZERO
var _done: bool = false


## Teclas, clics y botones de mando al pulsarse. Ni mover el ratón, ni la rueda, ni soltar.
static func is_start(event: InputEvent) -> bool:
	if event is InputEventKey:
		return event.is_pressed() and not event.is_echo()
	if event is InputEventMouseButton:
		return event.is_pressed() and (event as InputEventMouseButton).button_index not in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_LEFT, MOUSE_BUTTON_WHEEL_RIGHT]
	return (event is InputEventJoypadButton or event is InputEventScreenTouch) and event.is_pressed()


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


func _ready() -> void:
	_hang = Control.new()
	_hang.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hang.size = Vector2(PLATE)
	_hang.position = PLATE_POS
	_hang.draw.connect(_draw_plate)
	add_child(_hang)
	_label = Label.new()
	_label.text = TEXT
	_label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_label.size = Vector2(PLATE)
	_label.add_theme_font_size_override("font_size", 14)
	_label.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.95))
	_hang.add_child(_label)
	logo = GlorpLogo.new()
	logo.cell = LOGO_CELL
	add_child(logo)
	_bits_layer = Control.new()
	_bits_layer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bits_layer.draw.connect(_draw_bits)
	add_child(_bits_layer)
	_pose()


## Rompe las cadenas y lleva el logotipo a `to`, donde lo espera el del menú.
func leave(to: Vector2) -> void:
	if _leaving >= 0.0:
		return
	_to = to
	_leaving = 0.0
	for i: int in range(MAX_BITS):
		var from := PLATE_POS + Vector2(randf() * float(PLATE.x), randf_range(4.0, float(PLATE.y)))
		_bits.append({"p": from, "v": Vector2((from.x - 320.0) * 0.9 + randf_range(-40.0, 40.0), randf_range(-190.0, -40.0)), "goo": i % 4 != 0, "s": 2.0 if i % 3 != 0 else 4.0})


func _process(delta: float) -> void:
	_t += delta
	if _leaving >= 0.0:
		_leaving += delta
		for b: Dictionary in _bits:
			b["v"] = (b["v"] as Vector2) + Vector2(0.0, 620.0 * delta)
			b["p"] = (b["p"] as Vector2) + (b["v"] as Vector2) * delta
		_bits_layer.queue_redraw()
		if _leaving >= LEAVE_TIME and not _done:
			_done = true
			finished.emit()
	_pose()


# Latido doble, como un corazón: golpe, golpe, silencio.
func _beat() -> float:
	var u: float = fposmod(_t, 1.5)
	return maxf(exp(-pow((u - 0.12) * 11.0, 2.0)), 0.7 * exp(-pow((u - 0.42) * 10.0, 2.0)))


func _pose() -> void:
	var moving: bool = CameraDirector.is_enabled()
	var beat: float = _beat()
	var ease_in: float = 1.0 - pow(1.0 - clampf(arrive, 0.0, 1.0), 3.0)
	var bob: float = roundf(sin(_t * 0.8) * 1.4) * 2.0
	if _leaving < 0.0:
		logo.position = (LOGO_POS + Vector2(0.0, bob - (0.0 if not moving else (1.0 - ease_in) * 70.0))).round()
		logo.modulate.a = clampf(arrive * 2.0, 0.0, 1.0)
		var late: float = clampf(arrive * 2.0 - 1.0, 0.0, 1.0)
		var fall: float = 1.0 - pow(1.0 - late, 3.0)
		_hang.position = (PLATE_POS + Vector2(roundf(sin(_t * 1.1) * 1.2), (roundf(beat) - (1.0 - fall) * 130.0) if moving else roundf(beat))).round()
		_hang.modulate.a = late
	else:
		var u: float = clampf(_leaving / LEAVE_TIME, 0.0, 1.0)
		if moving:
			var s: float = u * u * (3.0 - 2.0 * u)
			logo.cell = lerpf(LOGO_CELL, GlorpLogo.CELL, s)
			logo.position = logo.position.lerp(_to, s).round() if u < 1.0 else _to
			_hang.position.y = roundf(PLATE_POS.y + 5.0 + u * u * 130.0)
		else:
			logo.modulate.a = 1.0 - u
			_hang.modulate.a = 1.0 - u
	_label.add_theme_color_override("font_color", Color("#b9a36a").lerp(Color("#fffbe0"), clampf(0.25 + beat * 0.9, 0.0, 1.0)))
	_hang.queue_redraw()


func _draw_plate() -> void:
	var beat: float = _beat()
	var s := Vector2(PLATE)
	if _leaving < 0.0:
		TitleHatch.draw_chains(_hang, Rect2(Vector2(14.0, 6.0), Vector2(s.x - 28.0, 1.0)), -96.0)
	for i: int in range(3):
		var g: float = float(i) * 3.0 + 2.0
		_hang.draw_rect(Rect2(Vector2.ZERO, s).grow(g), Color(0.26, 0.96, 0.62, (0.05 + 0.10 * beat) * (1.0 - float(i) * 0.28)))
	_hang.draw_texture(MenuFrameArt.plate(PLATE, 1), Vector2.ZERO)
	# Dos gotas que se turnan en el borde
	var at: PackedInt32Array = MenuFrameArt.drip_points(PLATE, 1)
	for i: int in range(mini(3, at.size())):
		var f: float = fposmod(_t * 0.55 + float(i) * 0.41, 1.0) * 14.0
		if f < 6.0:
			_hang.draw_texture(MenuFrameArt.drip(int(f)), Vector2(float(at[i]) - 4.0, s.y - 1.0))


func _draw_bits() -> void:
	for b: Dictionary in _bits:
		var s: float = float(b["s"])
		_bits_layer.draw_rect(Rect2(((b["p"] as Vector2) * 0.5).floor() * 2.0, Vector2(s, s)), Color("#3fd68a") if bool(b["goo"]) else UiTheme.BRASS_BRIGHT)
