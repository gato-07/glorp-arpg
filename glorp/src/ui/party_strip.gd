class_name PartyStrip
extends Control
## Compañeros de la sala durante la partida: nombre, nivel y vida con el color de cada plaza.

const ROW: Vector2 = Vector2(104.0, 19.0)
const FONT_SIZE: int = 8
const DOWN: Color = Color("#FF6B73")
## Botón «Comerciar» a la derecha de cada fila.
const TRADE: Vector2 = Vector2(13.0, 13.0)

var _shown: Array[Dictionary] = []
var _row_box: StyleBox
var _trade_box: StyleBox


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(ROW.x + 3.0 + TRADE.x, ROW.y * 3.0)
	size = custom_minimum_size
	_row_box = UiTheme.make_glass(UiTheme.BRASS_DARK, 0.84)
	_trade_box = UiTheme.make_glass(UiTheme.BRASS_BORDER, 0.92)


## Lo que ocupan de verdad las filas.
func used_rect() -> Rect2:
	return Rect2(position, Vector2(size.x, ROW.y * float(mini(3, _shown.size())))) if visible else Rect2()


func _trade_rect(row: int) -> Rect2:
	return Rect2(Vector2(ROW.x + 3.0, ROW.y * float(row) + 2.0), TRADE)


func _row_at(point: Vector2) -> int:
	for i: int in range(mini(3, _shown.size())):
		if _trade_rect(i).has_point(point):
			return i
	return -1


# Solo los botones paran el ratón: el resto de la tira no debe tapar un golpe.
func _has_point(point: Vector2) -> bool:
	return _row_at(point) >= 0


func _get_tooltip(at: Vector2) -> String:
	var row: int = _row_at(at)
	return "Comerciar con %s" % _shown[row]["name"] if row >= 0 else ""


func _gui_input(event: InputEvent) -> void:
	var mb: InputEventMouseButton = event as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	var row: int = _row_at(mb.position)
	if row >= 0:
		accept_event()
		SoundManager.play_sfx("ui_click")
		EventBus.trade_requested.emit(int(_shown[row]["id"]))


func _process(_delta: float) -> void:
	var now: Array[Dictionary] = []
	for m: Dictionary in Net.members():
		if not m["is_me"]:
			now.append({"id": m["id"], "name": m["name"], "level": m["level"], "hp": snappedf(m["hp"], 0.01), "down": m["down"], "color": Net.member_color(m["id"])})
	if now != _shown:
		_shown = now
		queue_redraw()


func _draw() -> void:
	var font: Font = get_theme_default_font()
	for i: int in range(mini(3, _shown.size())):
		var m: Dictionary = _shown[i]
		var y: float = ROW.y * float(i)
		var side: String = "Caído" if m["down"] else "Nv. %d" % int(m["level"])
		var side_w: float = font.get_string_size(side, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x
		draw_style_box(_row_box, Rect2(0.0, y, ROW.x, ROW.y - 2.0))
		draw_rect(Rect2(1.0, y + 1.0, 2.0, ROW.y - 4.0), m["color"])
		_text(font, Vector2(5.0, y + 9.0), _clip(font, m["name"], ROW.x - side_w - 12.0), Color("#F2EAD8") if not m["down"] else Color("#A9A3B5"))
		_text(font, Vector2(ROW.x - side_w - 3.0, y + 9.0), side, DOWN if m["down"] else Color("#A9A3B5"))
		draw_rect(Rect2(5.0, y + 12.0, ROW.x - 8.0, 3.0), Color(0.12, 0.11, 0.16))
		_draw_trade(_trade_rect(i), Color("#F0CA74") if not m["down"] else Color("#5C5A66"))
		draw_rect(Rect2(5.0, y + 12.0, roundf((ROW.x - 8.0) * clampf(m["hp"], 0.0, 1.0)), 3.0), m["color"])


# Dos flechas que se cruzan.
func _draw_trade(r: Rect2, color: Color) -> void:
	draw_style_box(_trade_box, r)
	for k: int in range(2):
		var y: float = r.position.y + (4.0 if k == 0 else 8.0)
		draw_rect(Rect2(r.position.x + 3.0, y, 7.0, 1.0), color)
		var tip: float = r.position.x + (8.0 if k == 0 else 4.0)
		draw_rect(Rect2(tip, y - 1.0, 1.0, 3.0), color)


func _text(font: Font, at: Vector2, text: String, color: Color) -> void:
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, 2, Color(0.02, 0.02, 0.04, 0.9))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, color)


func _clip(font: Font, text: String, width: float) -> String:
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x <= width:
		return text
	while text.length() > 1 and font.get_string_size(text + "…", HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x > width:
		text = text.left(-1)
	return text + "…"
