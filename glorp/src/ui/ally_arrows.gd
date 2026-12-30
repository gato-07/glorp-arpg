class_name AllyArrows
extends Control
## Flechas pegadas al borde hacia los compañeros de la zona que quedan fuera de la pantalla: color,
## nombre corto y distancia. Usan la vista real (cámara, zoom y movimientos incluidos), no pisan el
## HUD ni se pisan entre sí. Quien está en otra zona o cargando no tiene RemotePlayer: no sale.

## Histéresis en píxeles de pantalla: aparece cuando el cuerpo ya no se ve y se va cuando vuelve a verse.
const SHOW_AT: float = 9.0
const HIDE_AT: float = -5.0
const FADE_IN: float = 6.0
const FADE_OUT: float = 5.0
## Margen al borde y tamaño de la flecha.
const EDGE: float = 10.0
const ART: int = 17
const TURNS: int = 32
const FONT_SIZE: int = 7
const NAME_WIDTH: float = 46.0
## Cuánto puede apartarse del borde para dejar libre el HUD.
const MAX_BACK: float = 132.0
const STEP: float = 4.0
const METER: float = 16.0
const DOWN := Color("#FF5560")

static var _art: Dictionary = {}

var hud: HUD = null

## peer -> {"on", "alpha", "at", "goal", "dir", "name", "color", "down", "meters", "text_size"}
var _marks: Dictionary = {}
var _time: float = 0.0
var _drawn: bool = false


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	EventBus.zone_changed.connect(func(_id: String, _n: String) -> void: _marks.clear())


## Las que se ven ahora, para pruebas: peer -> {"at", "dir", "down", ...}
func shown() -> Dictionary:
	var out: Dictionary = {}
	for id: int in _marks:
		if _marks[id]["on"]:
			out[id] = _marks[id]
	return out


## Lo que se sale el punto de la pantalla; negativo si está dentro.
static func overshoot(at: Vector2, screen: Vector2) -> float:
	return maxf(maxf(-at.x, at.x - screen.x), maxf(-at.y, at.y - screen.y))


func _process(delta: float) -> void:
	_time += delta
	var hidden: bool = not Net.is_online() or hud != null and (hud.is_modal_open() or hud.minimap_overlay.visible and hud.minimap_overlay.is_large())
	var me: Node2D = get_tree().get_first_node_in_group("player") as Node2D
	var seen: Dictionary = {}
	if not hidden and me != null:
		_track(me, seen)
	for id: int in _marks.keys():
		var m: Dictionary = _marks[id]
		if not seen.has(id):
			m["on"] = false
		m["alpha"] = move_toward(m["alpha"], 1.0 if m["on"] else 0.0, delta * (FADE_IN if m["on"] else FADE_OUT))
		m["at"] = (m["at"] as Vector2).lerp(m["goal"], 1.0 - exp(-13.0 * delta))
		if not m["on"] and float(m["alpha"]) <= 0.0:
			_marks.erase(id)
	if not _marks.is_empty() or _drawn:
		queue_redraw()


func _track(me: Node2D, seen: Dictionary) -> void:
	var xf: Transform2D = get_viewport().get_canvas_transform()
	var screen: Vector2 = get_viewport_rect().size
	var from: Vector2 = (xf * (me.global_position + Vector2(0.0, -9.0))).clamp(Vector2(40.0, 40.0), screen - Vector2(40.0, 40.0))
	var taken: Array[Rect2] = []
	for r: RemotePlayer in Net.remotes():
		var at: Vector2 = xf * (r.global_position + Vector2(0.0, -9.0 - r.lift))
		var known: bool = _marks.has(r.peer_id)
		var on: bool = overshoot(at, screen) > (HIDE_AT if known and _marks[r.peer_id]["on"] else SHOW_AT)
		if not on:
			continue
		seen[r.peer_id] = true
		if taken.is_empty() and hud != null:
			taken = hud.busy_rects()
		var font: Font = get_theme_default_font()
		var m: Dictionary = _marks.get(r.peer_id, {"alpha": 0.0})
		m["on"] = true
		m["dir"] = (at - from).normalized()
		m["down"] = r.is_down()
		m["color"] = Net.member_color(r.peer_id)
		m["name"] = _short(font, Net.member_name(r.peer_id))
		m["meters"] = meters(me.global_position.distance_to(r.global_position))
		m["text_size"] = Vector2(ceilf(maxf(_width(font, m["name"]), _width(font, _note(m)))), 16.0)
		m["goal"] = _find_spot(from, m["dir"], m["text_size"], screen, taken)
		if not known:
			m["at"] = m["goal"]
		_marks[r.peer_id] = m
		taken.append_array(_parts(m["goal"], m["dir"], m["text_size"], screen))


## Metros redondeados: de cinco en cinco a partir de veinte, para que la cifra no baile.
static func meters(pixels: float) -> int:
	var d: float = pixels / METER
	return maxi(1, roundi(d)) if d < 20.0 else roundi(d / 5.0) * 5


# Desde el borde hacia el jugador hasta dar con un hueco; si no lo hay en línea, un poco a los lados.
func _find_spot(from: Vector2, dir: Vector2, text: Vector2, screen: Vector2, taken: Array[Rect2]) -> Vector2:
	var area := Rect2(Vector2(EDGE, EDGE), screen - Vector2(EDGE, EDGE) * 2.0)
	var reach: float = 1.0e6
	if absf(dir.x) > 0.001:
		reach = minf(reach, ((area.end.x if dir.x > 0.0 else area.position.x) - from.x) / dir.x)
	if absf(dir.y) > 0.001:
		reach = minf(reach, ((area.end.y if dir.y > 0.0 else area.position.y) - from.y) / dir.y)
	var edge: Vector2 = from + dir * reach
	for side: float in [0.0, 28.0, -28.0, 56.0, -56.0]:
		var back: float = 0.0
		while back <= minf(MAX_BACK, reach - 30.0):
			var p: Vector2 = (edge - dir * back + dir.orthogonal() * side).clamp(area.position, area.end)
			if _is_free(_parts(p, dir, text, screen), taken):
				return p
			back += STEP
	return edge


static func _is_free(parts: Array[Rect2], taken: Array[Rect2]) -> bool:
	for a: Rect2 in parts:
		for b: Rect2 in taken:
			if a.intersects(b):
				return false
	return true


## Flecha y texto; el texto va del lado de dentro.
static func _parts(at: Vector2, dir: Vector2, text: Vector2, screen: Vector2) -> Array[Rect2]:
	var gap: Vector2 = text * 0.5 + Vector2(9.0, 8.0)
	var k: float = minf(gap.x / maxf(absf(dir.x), 0.001), gap.y / maxf(absf(dir.y), 0.001))
	var corner: Vector2 = (at - dir * k - text * 0.5).clamp(Vector2(2.0, 2.0), screen - text - Vector2(2.0, 2.0))
	return [Rect2(at - Vector2(9.0, 9.0), Vector2(18.0, 18.0)), Rect2(corner, text)]


static func _note(m: Dictionary) -> String:
	return "¡Caído!" if m["down"] else "%d m" % int(m["meters"])


func _width(font: Font, text: String) -> float:
	return font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, FONT_SIZE).x


func _short(font: Font, text: String) -> String:
	if _width(font, text) <= NAME_WIDTH:
		return text
	while text.length() > 1 and _width(font, text + "…") > NAME_WIDTH:
		text = text.left(-1)
	return text + "…"


func _draw() -> void:
	_drawn = not _marks.is_empty()
	var font: Font = get_theme_default_font()
	var screen: Vector2 = get_viewport_rect().size
	for id: int in _marks:
		var m: Dictionary = _marks[id]
		var a: float = m["alpha"]
		var dir: Vector2 = m["dir"]
		var at: Vector2 = (m["at"] as Vector2).round()
		var beat: float = 0.5 + 0.5 * sin(_time * 7.0)
		var tint: Color = m["color"]
		if m["down"]:
			tint = Color.WHITE
			draw_texture(_plate(), at - Vector2(10.0, 10.0), Color(DOWN, a * (0.6 + 0.4 * beat)))
		var tex: Texture2D = arrow(posmod(roundi(dir.angle() / TAU * float(TURNS)), TURNS))
		draw_texture(tex, at - Vector2.ONE * floorf(float(ART) * 0.5), Color(tint, a))
		var box: Rect2 = _parts(at, dir, m["text_size"], screen)[1]
		var x: float = roundf(box.position.x)
		var y: float = roundf(box.position.y)
		_text(font, Vector2(x, y + 7.0), box.size.x, m["name"], Color(m["color"], a))
		_text(font, Vector2(x, y + 15.0), box.size.x, _note(m), Color(DOWN if m["down"] else UiTheme.TEXT_PARCHMENT, a))


func _text(font: Font, at: Vector2, width: float, text: String, color: Color) -> void:
	draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, FONT_SIZE, 3, Color(0.02, 0.02, 0.04, 0.9 * color.a))
	draw_string(font, at, text, HORIZONTAL_ALIGNMENT_CENTER, width, FONT_SIZE, color)


# --- Dibujo -------------------------------------------------------------------------------

## Punta de flecha en gris para teñirla: una textura por orientación, así nunca se gira a medias.
static func arrow(turn: int) -> Texture2D:
	if not _art.has(turn):
		var axis: Vector2 = Vector2.RIGHT.rotated(TAU * float(turn) / float(TURNS))
		var shape: PackedVector2Array = []
		for p: Vector2 in [Vector2(7.2, 0.0), Vector2(-5.2, 5.8), Vector2(-2.2, 0.0), Vector2(-5.2, -5.8)]:
			shape.append(p.x * axis + p.y * axis.orthogonal())
		_art[turn] = _stamp(ART, func(p: Vector2) -> float:
			if not Geometry2D.is_point_in_polygon(p, shape):
				return 0.0
			return 1.0 if axis.orthogonal().dot(p) * (1.0 if axis.x >= 0.0 else -1.0) > 0.0 else 0.72)
	return _art[turn]


# Disco dentado detrás de la flecha de un caído.
static func _plate() -> Texture2D:
	if not _art.has("plate"):
		_art["plate"] = _stamp(21, func(p: Vector2) -> float: return 1.0 if p.length() < 9.2 else 0.0)
	return _art["plate"]


## Imagen de lado impar con contorno oscuro de un píxel. `shade` da el brillo en cada punto (0 = nada).
static func _stamp(side: int, shade: Callable) -> Texture2D:
	var img: Image = Image.create_empty(side, side, false, Image.FORMAT_RGBA8)
	var mid: float = float(side / 2)
	var lit: Array[Vector2i] = []
	for y: int in range(side):
		for x: int in range(side):
			var v: float = shade.call(Vector2(float(x) - mid, float(y) - mid))
			if v > 0.0:
				img.set_pixel(x, y, Color(v, v, v))
				lit.append(Vector2i(x, y))
	for c: Vector2i in lit:
		for off: Vector2i in [Vector2i.UP, Vector2i.DOWN, Vector2i.LEFT, Vector2i.RIGHT]:
			var q: Vector2i = c + off
			if q.x >= 0 and q.y >= 0 and q.x < side and q.y < side and img.get_pixelv(q).a <= 0.0:
				img.set_pixelv(q, Color(0.03, 0.02, 0.05, 0.95))
	return ImageTexture.create_from_image(img)
