class_name PanelTrim
extends Control
## Adornos quietos de un panel: esquineros, cimera y uno o dos pegotes de glorp en el borde de arriba.
## Sitio y forma salen del nombre del panel: siempre los mismos. Los pegotes buscan un hueco sin texto ni botones.

const SMALL: Vector2 = Vector2(90.0, 60.0)
const CREST_FROM: float = 180.0
const SECOND_GOO_FROM: float = 420.0
const GOO: Array[String] = ["goo_a", "goo_b", "goo_c"]
const SPOTS: Array[float] = [0.17, 0.72, 0.31, 0.84, 0.39, 0.62, 0.24, 0.78]
const SETTLE_FRAMES: int = 3
const CORNER_OFF: Vector2 = Vector2(-7.0, -7.0)
const CREST_Y: float = -8.0

var id: String = ""
## Sin cimera ni pegotes (descripciones flotantes y paneles de juego)
var plain: bool = false
var goo: Array[Dictionary] = []
var _settle: int = 0


static func attach(parent: Control, panel_id: String = "") -> PanelTrim:
	var trim := PanelTrim.new()
	trim.id = panel_id if panel_id != "" else name_of(parent)
	trim.plain = parent is ItemTooltip or parent is MinimapOverlay
	parent.add_child(trim)
	if not parent is Container:
		trim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return trim


static func name_of(node: Node) -> String:
	var script: Script = node.get_script() as Script
	if script != null and script.get_global_name() != &"":
		return String(script.get_global_name())
	var up: Node = node.get_parent()
	return name_of(up) if up != null and up.get_script() != null else "panel"


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 2


func _ready() -> void:
	set_process(false)
	var p: Control = get_parent() as Control
	p.resized.connect(_queue_layout)
	p.visibility_changed.connect(_queue_layout)
	_queue_layout()


func _queue_layout() -> void:
	# Se pregunta al panel: a este nodo le llega más tarde que ya se ve
	if (get_parent() as Control).is_visible_in_tree():
		queue_redraw()
		_settle = SETTLE_FRAMES
		set_process(true)


# Solo corre al abrir o cambiar de tamaño: los contenedores tardan un par de cuadros en colocar lo suyo.
func _process(_delta: float) -> void:
	_settle -= 1
	if _settle > 0:
		return
	set_process(false)
	goo = _find_goo(get_parent() as Control)
	queue_redraw()


# --- Pegotes ------------------------------------------------------------------------------

func _find_goo(p: Control) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if plain or p.size.x < CREST_FROM:
		return out
	var seed_val: int = absi(hash(id))
	var want: int = 2 if p.size.x >= SECOND_GOO_FROM else 1
	var busy: Array[Rect2] = []
	_collect(p, Rect2(Vector2.ZERO, Vector2(p.size.x, 24.0)), p.get_global_rect().position, busy)
	busy.append(Rect2(p.size.x * 0.5 - 34.0, -10.0, 68.0, 30.0)) # la cimera
	for i: int in range(SPOTS.size()):
		if out.size() >= want:
			break
		var kind: String = GOO[(seed_val + out.size()) % GOO.size()]
		var tex_size: Vector2 = PanelFrameArt.ornament(kind).get_size()
		var x: float = roundf(p.size.x * SPOTS[(seed_val / 7 + i) % SPOTS.size()] - tex_size.x * 0.5)
		var r := Rect2(Vector2(x, 0.0), tex_size)
		if x < 22.0 or r.end.x > p.size.x - 22.0:
			continue
		if busy.any(func(b: Rect2) -> bool: return b.grow(3.0).intersects(r)):
			continue
		out.append({"id": kind, "at": r.position})
		busy.append(r.grow(40.0))
	return out


# Lo que de verdad se ve dentro de la franja de arriba: letras, botones y casillas.
static func _collect(node: Node, band: Rect2, origin: Vector2, out: Array[Rect2]) -> void:
	for child: Node in node.get_children():
		var c: Control = child as Control
		if c == null or c is PanelTrim or not c.visible or c.top_level:
			continue
		var r := Rect2(c.get_global_rect().position - origin, c.size)
		if not r.intersects(band):
			continue
		if c is Label:
			out.append(_text_rect(c as Label, r))
		elif c is BaseButton or c is Range or c is LineEdit or c is TextureRect or (c is Panel) or (c.get_child_count() == 0 and c.get_script() != null):
			out.append(r)
		else:
			_collect(c, band, origin, out)


static func _text_rect(l: Label, r: Rect2) -> Rect2:
	var w: float = minf(r.size.x, l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1.0, l.get_theme_font_size("font_size")).x)
	var free: float = r.size.x - w
	match l.horizontal_alignment:
		HORIZONTAL_ALIGNMENT_CENTER:
			r.position.x += free * 0.5
		HORIZONTAL_ALIGNMENT_RIGHT:
			r.position.x += free
	return Rect2(r.position, Vector2(w, r.size.y))


# --- Dibujo -------------------------------------------------------------------------------

func _draw() -> void:
	var p: Control = get_parent() as Control
	# En un contenedor este nodo ocupa solo el hueco del contenido: se vuelve a la esquina del panel
	var tl: Vector2 = -position.round()
	var s: Vector2 = p.size.round()
	if s.x < SMALL.x or s.y < SMALL.y:
		return
	var corner: Texture2D = PanelFrameArt.ornament("corner")
	for k: Vector2 in [Vector2(0.0, 0.0), Vector2(1.0, 0.0), Vector2(0.0, 1.0), Vector2(1.0, 1.0)]:
		draw_set_transform(tl + s * k, 0.0, Vector2.ONE - k * 2.0)
		draw_texture(corner, CORNER_OFF)
	draw_set_transform(Vector2.ZERO)
	for g: Dictionary in goo:
		draw_texture(PanelFrameArt.ornament(str(g["id"])), tl + (g["at"] as Vector2) - Vector2(0.0, 1.0))
	if not plain and s.x >= CREST_FROM:
		var crest: Texture2D = PanelFrameArt.ornament("crest")
		draw_texture(crest, tl + Vector2(floorf((s.x - crest.get_size().x) * 0.5), CREST_Y))
