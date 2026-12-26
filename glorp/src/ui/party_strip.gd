class_name PartyStrip
extends Control
## Compañeros de la sala durante la partida: nombre, nivel y vida con el color de cada plaza.

const ROW: Vector2 = Vector2(104.0, 19.0)
const FONT_SIZE: int = 8
const DOWN: Color = Color("#FF6B73")

var _shown: Array[Dictionary] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(ROW.x, ROW.y * 3.0)
	size = custom_minimum_size


func _process(_delta: float) -> void:
	var now: Array[Dictionary] = []
	for m: Dictionary in Net.members():
		if not m["is_me"]:
			now.append({"name": m["name"], "level": m["level"], "hp": snappedf(m["hp"], 0.01), "down": m["down"], "color": Net.member_color(m["id"])})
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
		draw_rect(Rect2(0.0, y, ROW.x, ROW.y - 2.0), Color(0.03, 0.03, 0.06, 0.72))
		draw_rect(Rect2(0.0, y, 2.0, ROW.y - 2.0), m["color"])
		_text(font, Vector2(5.0, y + 9.0), _clip(font, m["name"], ROW.x - side_w - 12.0), Color("#F2EAD8") if not m["down"] else Color("#A9A3B5"))
		_text(font, Vector2(ROW.x - side_w - 3.0, y + 9.0), side, DOWN if m["down"] else Color("#A9A3B5"))
		draw_rect(Rect2(5.0, y + 12.0, ROW.x - 8.0, 3.0), Color(0.12, 0.11, 0.16))
		draw_rect(Rect2(5.0, y + 12.0, roundf((ROW.x - 8.0) * clampf(m["hp"], 0.0, 1.0)), 3.0), m["color"])


func _text(font: Font, at: Vector2, text: String, color: Color) -> void:
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, 2, Color(0.02, 0.02, 0.04, 0.9))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE, color)


func _clip(font: Font, text: String, width: float) -> String:
	if font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x <= width:
		return text
	while text.length() > 1 and font.get_string_size(text + "…", HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x > width:
		text = text.left(-1)
	return text + "…"
