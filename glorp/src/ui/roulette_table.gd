class_name RouletteTable
extends Control
## Tapete de la ruleta: qué casilla hay bajo el ratón, el cursor de teclado y mando, y las fichas.
## No sabe de dinero: avisa al panel, que es quien pone y quita.

signal placed(id: String)
signal removed(id: String)
signal pointed(id: String)

## Hasta aquí del borde entre dos números cuenta como «entre los dos».
const EDGE: float = 5.0
const EVEN_IDS: Array[String] = ["low", "even", "red", "black", "odd", "high"]
const EVEN_TEXT: Array[String] = ["Falta 1-18", "Par", "Rojo", "Negro", "Impar", "Pasa 19-36"]
const DROP_TIME: float = 0.13
const SWEEP_WAIT: float = 0.55
const SWEEP_TIME: float = 0.45
const PILE: int = 5

## Fichas puestas: id -> lista de [ficha 0-3, Esquirlas].
var stacks: Dictionary = {}
## Casilla señalada, con ratón o con cursor.
var spot: String = ""

var _keys: bool = false # el cursor lo lleva el teclado o el mando
var _marks: Control
var _dropped: String = ""
var _drop_left: float = 0.0
## Último resultado: fichas que se retiran o se quedan brillando.
var _winner: int = -1
var _hits: Array = []
var _old: Dictionary = {}
var _since: float = 0.0
var _drawn: bool = false

static var _anchors: Dictionary = {}


func _init() -> void:
	custom_minimum_size = Vector2(RouletteArt.TABLE)
	size = custom_minimum_size
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_marks = Control.new()
	_marks.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marks.draw.connect(_draw_marks)
	add_child(_marks)
	mouse_exited.connect(func() -> void:
		if not _keys:
			_point(""))


# --- Casillas -------------------------------------------------------------------------

## Apuesta que hay en ese punto del tapete, o "" si ninguna.
static func spot_at(p: Vector2) -> String:
	var at := Vector2i(p.floor())
	if RouletteArt.COLUMNS.has_point(at):
		return "c%d" % (2 - (at.y - RouletteArt.COLUMNS.position.y) / RouletteArt.CELL.y)
	if RouletteArt.DOZENS.has_point(at):
		return "d%d" % ((at.x - RouletteArt.DOZENS.position.x) / 96)
	if RouletteArt.EVENS.has_point(at):
		return EVEN_IDS[(at.x - RouletteArt.EVENS.position.x) / 48]
	var g: Rect2i = RouletteArt.GRID
	if at.x < RouletteArt.ZERO.position.x or at.x >= g.end.x or at.y < g.position.y or at.y >= g.end.y + RouletteArt.LANE_H:
		return ""
	var x: float = p.x - float(g.position.x)
	var y: float = p.y - float(g.position.y)
	var line: int = roundi(x / float(RouletteArt.CELL.x))
	var by_line: bool = line >= 0 and line < Roulette.COLUMNS and absf(x - float(line * RouletteArt.CELL.x)) <= EDGE
	var lane: bool = y >= float(g.size.y) - 3.0
	if x < 0.0 and not by_line:
		return "0" if y < float(g.size.y) else ""
	var col: int = clampi(floori(x / float(RouletteArt.CELL.x)), 0, Roulette.COLUMNS - 1)
	var row: int = clampi(floori(y / float(RouletteArt.CELL.y)), 0, Roulette.ROWS - 1)
	if lane:
		if by_line:
			return "0-1-2-3" if line == 0 else _id(range(line * 3 - 2, line * 3 + 4))
		return _id(range(col * 3 + 1, col * 3 + 4))
	var cut: int = roundi(y / float(RouletteArt.CELL.y))
	var by_cut: bool = cut > 0 and cut < Roulette.ROWS and absf(y - float(cut * RouletteArt.CELL.y)) <= EDGE
	if by_line and line == 0:
		return ("0-2-3" if cut == 1 else "0-1-2") if by_cut else _id([0, Roulette.number_at(row, 0)])
	if by_line and by_cut:
		var low: int = Roulette.number_at(cut, line - 1)
		return _id([low, low + 1, low + 3, low + 4])
	if by_line:
		var left: int = Roulette.number_at(row, line - 1)
		return _id([left, left + 3])
	if by_cut:
		var under: int = Roulette.number_at(cut, col)
		return _id([under, under + 1])
	return str(Roulette.number_at(row, col))


static func _id(numbers: Array) -> String:
	return "-".join(numbers.map(func(n: int) -> String: return str(n)))


## Punto del tapete donde se apilan las fichas de cada apuesta.
static func anchors() -> Dictionary:
	if _anchors.is_empty():
		for id: String in Roulette.spots():
			_anchors[id] = _anchor(id)
	return _anchors


static func _anchor(id: String) -> Vector2:
	if Roulette.OUTSIDE_NAMES.has(id):
		# A la derecha de su casilla, para no tapar el rótulo
		var r: Rect2 = _outside_rect(id)
		return Vector2(r.end.x - minf(r.size.x * 0.5, 11.0), r.get_center().y)
	var numbers: Array[int] = Roulette.numbers_of(id)
	var lane_y: float = float(RouletteArt.GRID.end.y) + 3.0
	if numbers.size() > 1 and numbers[0] == 0:
		var border: float = float(RouletteArt.GRID.position.x)
		if numbers.size() == 4:
			return Vector2(border, lane_y)
		var y: float = 0.0
		for n: int in numbers.slice(1):
			y += Rect2(RouletteArt.cell_rect(n)).get_center().y
		return Vector2(border, y / float(numbers.size() - 1))
	var sum := Vector2.ZERO
	for n: int in numbers:
		sum += Rect2(RouletteArt.cell_rect(n)).get_center()
	var mid: Vector2 = sum / float(numbers.size())
	return Vector2(mid.x, lane_y) if numbers.size() in [3, 6] else mid


## Lleva el cursor a la casilla más cercana en esa dirección.
func move_cursor(dir: Vector2i) -> void:
	_keys = true
	if spot == "":
		_point("17")
		return
	var here: Vector2 = anchors()[spot]
	var best: String = spot
	var best_score: float = INF
	for id: String in anchors():
		var d: Vector2 = (anchors()[id] as Vector2) - here
		var along: float = d.dot(Vector2(dir))
		var aside: float = absf(d.dot(Vector2(dir.y, dir.x)))
		if along < 2.0 or aside > along * 2.6 + 0.5:
			continue
		var score: float = along + aside * 2.0
		if score < best_score:
			best_score = score
			best = id
	_point(best)


## El cursor lo lleva el teclado o el mando.
func is_keyboard() -> bool:
	return _keys


func _point(id: String) -> void:
	if id == spot:
		return
	spot = id
	_marks.queue_redraw()
	pointed.emit(id)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouse:
		var id: String = spot_at((event as InputEventMouse).position)
		if event is InputEventMouseMotion or (event as InputEventMouse).is_pressed():
			if _keys:
				_keys = false
				_marks.queue_redraw()
			_point(id)
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null or not mb.pressed or not (mb.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT]):
		return
	accept_event()
	if mb.button_index == MOUSE_BUTTON_LEFT:
		placed.emit(spot)
	else:
		removed.emit(spot)


# --- Fichas y resultado ----------------------------------------------------------------

func set_stacks(value: Dictionary, dropped: String = "") -> void:
	stacks = value
	_dropped = dropped
	_drop_left = DROP_TIME if dropped != "" else 0.0
	_marks.queue_redraw()


## Enseña el resultado: lo perdido se lo lleva la raqueta y lo acertado se queda brillando.
func show_result(number: int, hits: Array, old: Dictionary) -> void:
	_winner = number
	_hits = hits
	_old = old
	_since = 0.0
	_marks.queue_redraw()


func clear_result() -> void:
	if _winner == -1:
		return
	_winner = -1
	_hits = []
	_old = {}
	_marks.queue_redraw()


func tick(delta: float) -> void:
	if not _drawn and RouletteArt.is_ready():
		_drawn = true
		queue_redraw()
		_marks.queue_redraw()
	if _drop_left > 0.0:
		_drop_left = maxf(0.0, _drop_left - delta)
		_marks.queue_redraw()
	if _winner >= 0 or _keys:
		_since += delta
		_marks.queue_redraw()


func _draw() -> void:
	if not _drawn:
		return
	draw_texture(RouletteArt.texture("table"), Vector2.ZERO)
	for i: int in range(3):
		_text("%dª docena · 2:1" % (i + 1), "d%d" % i, 9)
		_text("2:1", "c%d" % i, 9)
	for i: int in range(EVEN_IDS.size()):
		_text(EVEN_TEXT[i], EVEN_IDS[i], 8)


func _text(text: String, id: String, font_size: int) -> void:
	var font: Font = get_theme_default_font()
	var at: Vector2 = _outside_rect(id).get_center()
	var wide: float = font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
	draw_string(font, (at + Vector2(-wide * 0.5, float(font_size) * 0.36)).round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Color("#fff0cc"))


## Zona del tapete que ocupa una apuesta de fuera.
static func _outside_rect(id: String) -> Rect2:
	if id.begins_with("d"):
		return Rect2(Vector2(RouletteArt.DOZENS.position) + Vector2(96.0 * float(id.substr(1).to_int()), 0.0), Vector2(96.0, 18.0))
	if id.begins_with("c"):
		return Rect2(Vector2(RouletteArt.COLUMNS.position) + Vector2(0.0, 26.0 * float(2 - id.substr(1).to_int())), Vector2(24.0, 26.0))
	return Rect2(Vector2(RouletteArt.EVENS.position) + Vector2(48.0 * float(EVEN_IDS.find(id)), 0.0), Vector2(48.0, 18.0))


func _draw_marks() -> void:
	if not _drawn:
		return
	if spot != "":
		for n: int in Roulette.numbers_of(spot):
			var r := Rect2(RouletteArt.cell_rect(n))
			_marks.draw_rect(r.grow(-1.0), Color(1.0, 0.93, 0.62, 0.30))
			_marks.draw_rect(r.grow(-0.5), Color("#fff3b8"), false, 1.0)
		if Roulette.OUTSIDE_NAMES.has(spot):
			_marks.draw_rect(_outside_rect(spot).grow(-0.5), Color("#fff3b8"), false, 1.0)
	if _winner >= 0:
		var r := Rect2(RouletteArt.cell_rect(_winner))
		if fposmod(_since, 0.5) < 0.32:
			_marks.draw_rect(r.grow(-1.0), Color(1.0, 0.85, 0.30, 0.42))
		_marks.draw_rect(r.grow(-1.0), Color("#ffd94a"), false, 2.0)
		_draw_old()
	for id: String in stacks:
		_draw_stack(id, stacks[id] as Array, Vector2(0.0, -8.0 * _drop_left / DROP_TIME) if id == _dropped else Vector2.ZERO, 1.0)
	if _winner >= 0:
		_draw_marker(_winner)
	if _keys and spot != "":
		_draw_cursor(anchors()[spot] as Vector2)


func _draw_old() -> void:
	var gone: float = clampf((_since - SWEEP_WAIT) / SWEEP_TIME, 0.0, 1.0)
	for id: String in _old:
		if _hits.has(id):
			var hop: float = absf(sin(_since * 5.0)) * 3.0 * clampf(1.6 - _since, 0.0, 1.0)
			_draw_stack(id, _old[id] as Array, Vector2(0.0, -hop), 1.0)
		elif gone < 1.0:
			_draw_stack(id, _old[id] as Array, Vector2(-70.0, -34.0) * gone * gone, 1.0 - gone)


func _draw_stack(id: String, stack: Array, shift: Vector2, alpha: float) -> void:
	if stack.is_empty():
		return
	var half: Vector2 = (Vector2(RouletteArt.CHIP) * 0.5).floor()
	var base: Vector2 = ((anchors()[id] as Vector2) + shift).round()
	var shown: int = mini(stack.size(), PILE)
	var tint := Color(1.0, 1.0, 1.0, alpha)
	for i: int in range(shown):
		var piece: Array = stack[stack.size() - shown + i]
		_marks.draw_texture(RouletteArt.chip(int(piece[0])), base - half - Vector2(0.0, 2.0 * float(i)), tint)
	var sum: int = 0
	for piece: Array in stack:
		sum += int(piece[1])
	var tex: Texture2D = RouletteArt.tag(short(sum))
	var top: Vector2 = base - Vector2(floorf(tex.get_width() * 0.5), 3.0 + 2.0 * float(shown - 1))
	_marks.draw_rect(Rect2(top - Vector2(1.0, 1.0), tex.get_size() + Vector2(2.0, 2.0)), Color(RouletteArt.INK, 0.88 * alpha))
	_marks.draw_texture(tex, top, Color(1.0, 0.96, 0.80, alpha))


## Cifra que cabe en una ficha: 9400 -> "9400", 12600 -> "12k".
static func short(amount: int) -> String:
	return str(amount) if amount < 10000 else "%dk" % (amount / 1000)


## Peón de vidrio con glorp que Bibb deja sobre el número que ha salido.
func _draw_marker(n: int) -> void:
	var at: Vector2 = Rect2(RouletteArt.cell_rect(n)).position + Vector2(17.0, 1.0)
	var fall: float = maxf(0.0, 1.0 - _since / 0.18) * 14.0
	at.y -= roundf(fall)
	_marks.draw_rect(Rect2(at + Vector2(-1.0, 0.0), Vector2(7.0, 9.0)), RouletteArt.INK)
	_marks.draw_rect(Rect2(at + Vector2(1.0, -1.0), Vector2(3.0, 11.0)), RouletteArt.INK)
	_marks.draw_rect(Rect2(at + Vector2(1.0, 0.0), Vector2(3.0, 5.0)), RouletteArt.GOO[2])
	_marks.draw_rect(Rect2(at + Vector2(0.0, 5.0), Vector2(5.0, 3.0)), RouletteArt.GOO[1])
	_marks.draw_rect(Rect2(at + Vector2(1.0, 1.0), Vector2(1.0, 2.0)), RouletteArt.GOO[3])


func _draw_cursor(at: Vector2) -> void:
	var reach: float = 10.0 if fposmod(_since, 0.7) < 0.35 else 9.0
	for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var p: Vector2 = (at + corner * Vector2(reach, reach - 1.0)).round()
		for ink: bool in [true, false]:
			var grow: float = 1.0 if ink else 0.0
			var c: Color = RouletteArt.INK if ink else RouletteArt.CYAN
			_marks.draw_rect(Rect2(p + Vector2(-4.0 if corner.x > 0.0 else 0.0, 0.0), Vector2(5.0, 1.0)).grow(grow), c)
			_marks.draw_rect(Rect2(p + Vector2(0.0, -4.0 if corner.y > 0.0 else 0.0), Vector2(1.0, 5.0)).grow(grow), c)
