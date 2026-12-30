class_name ChatBubble
extends Node2D
## Bocadillo sobre la cabeza de quien habla en el chat: el jugador local o un RemotePlayer. Uno por
## cabeza; el siguiente mensaje sustituye al anterior.

const FONT_SIZE: int = 7
const LINE: float = 9.0
const WIDTH: float = 104.0
const MAX_LINES: int = 3
const HEAD: float = 31.0
const FADE: float = 0.25
const PAPER := Color(0.05, 0.05, 0.085, 0.92)

var _lines: PackedStringArray = []
var _color: Color = Color.WHITE
var _box: Vector2 = Vector2.ZERO
var _left: float = 0.0
var _age: float = 0.0
## Cuánto se aparta el cuadro de la cabeza para no salirse de la pantalla.
var _nudge: Vector2 = Vector2.ZERO


static func over(actor: Node2D, text: String, color: Color) -> ChatBubble:
	var b: ChatBubble = actor.get_node_or_null("ChatBubble") as ChatBubble
	if b == null:
		b = ChatBubble.new()
		b.name = "ChatBubble"
		actor.add_child(b)
	b.show_text(text, color)
	return b


func _init() -> void:
	z_index = 45
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func show_text(text: String, color: Color) -> void:
	var font: Font = ThemeDB.fallback_font
	_lines = ChatBox.split_lines(font, FONT_SIZE, text, WIDTH, WIDTH)
	if _lines.size() > MAX_LINES:
		_lines = _lines.slice(0, MAX_LINES)
		_lines[MAX_LINES - 1] = _lines[MAX_LINES - 1].left(-1).strip_edges() + "…"
	var w: float = 8.0
	for l: String in _lines:
		w = maxf(w, font.get_string_size(l, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x)
	_box = Vector2(ceilf(w) + 8.0, LINE * float(_lines.size()) + 5.0)
	_color = color
	_left = 2.6 + 0.045 * float(text.length())
	_age = 0.0
	_place()
	queue_redraw()


func _process(delta: float) -> void:
	_age += delta
	_left -= delta
	if _left <= 0.0:
		queue_free()
		return
	modulate.a = minf(clampf(_age / 0.1, 0.0, 1.0), clampf(_left / FADE, 0.0, 1.0))
	_place()


func _place() -> void:
	var actor: Node2D = get_parent() as Node2D
	if actor == null or not is_inside_tree():
		return
	var up: Variant = actor.get("lift") if actor is RemotePlayer else actor.get("_lift")
	position = Vector2(0.0, -HEAD - (float(up) if up is float else 0.0))
	# Quien habla junto al borde de la pantalla: el cuadro se queda dentro.
	var xf: Transform2D = get_viewport().get_canvas_transform()
	var screen: Rect2 = get_viewport_rect()
	var was: Vector2 = _nudge
	_nudge = Vector2.ZERO
	if screen.has_point(xf * actor.global_position):
		var at: Vector2 = (xf * global_position) / xf.get_scale()
		var room: Vector2 = screen.size / xf.get_scale()
		var half: float = minf(_box.x * 0.5 + 3.0, room.x * 0.5)
		_nudge = Vector2(clampf(at.x, half, room.x - half) - at.x, maxf(0.0, _box.y + 7.0 - at.y)).round()
	if _nudge != was:
		queue_redraw()


func _draw() -> void:
	var r := Rect2((Vector2(-_box.x * 0.5, -_box.y - 4.0) + _nudge).round(), _box)
	# Marco de un píxel con las esquinas comidas
	draw_rect(r.grow_individual(-1.0, 0.0, -1.0, 0.0), _color)
	draw_rect(r.grow_individual(0.0, -1.0, 0.0, -1.0), _color)
	draw_rect(r.grow(-1.0), Color(PAPER, 1.0))
	if _nudge.y <= 0.0:
		var x: float = clampf(-1.0, r.position.x + 3.0, r.end.x - 7.0)
		for i: int in range(3): # el pico
			draw_rect(Rect2(x + float(i) - 1.0, r.end.y - 1.0 + float(i), 6.0 - float(i) * 2.0, 1.0), _color)
			if i < 2:
				draw_rect(Rect2(x + float(i), r.end.y - 1.0 + float(i), 4.0 - float(i) * 2.0, 1.0), Color(PAPER, 1.0))
	var font: Font = ThemeDB.fallback_font
	for i: int in range(_lines.size()):
		draw_string(font, r.position + Vector2(4.0, 9.0 + LINE * float(i)), _lines[i], HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, UiTheme.TEXT_PARCHMENT)
