class_name TitleWipe
extends Control
## Telón entre pantallas de la portada: glorp que cae y destapa, o compuertas con engranaje.
## `cover` va de 0 (nada) a 1 (tapado). Se puede invertir en cualquier punto sin saltos.

enum Style { GOO, GATE }

const SHADER: Shader = preload("res://src/ui/title_wipe.gdshader")
const CELL: float = 2.0
const LEAF := Vector2i(160, 180)
const GEAR: int = 60
const GEAR_FRAMES: int = 6

static var _tex: Dictionary = {}

var cover: float = 0.0:
	set(v):
		cover = clampf(v, 0.0, 1.0)
		if cover >= 1.0:
			_falling = true
		elif cover <= 0.0:
			_falling = false
		_sync()

var style: int = Style.GOO
var _falling: bool = false
var _goo: ColorRect
var _mat: ShaderMaterial
var _t: float = 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 30
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_goo = ColorRect.new()
	_goo.material = _mat
	_goo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_goo.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_goo)
	visible = false


## Elige el telón de la próxima transición. A medias se queda el que ya está puesto.
func arm(next: int) -> void:
	if cover <= 0.0:
		style = next
		_mat.set_shader_parameter("seed", float(randi() % 97))
	_mat.set_shader_parameter("still", 0.0 if CameraDirector.is_enabled() else 1.0)
	_sync()


func _sync() -> void:
	visible = cover > 0.0
	# Sin movimiento de cámara no hay compuertas: el glorp cuaja en el sitio
	var goo: bool = style == Style.GOO or not CameraDirector.is_enabled()
	_goo.visible = goo
	if goo:
		_mat.set_shader_parameter("k", cover)
		_mat.set_shader_parameter("falling", 1.0 if _falling else 0.0)
	queue_redraw()


func _process(delta: float) -> void:
	if visible:
		_t += delta
		_mat.set_shader_parameter("clock", _t)


func _draw() -> void:
	if not _goo.visible and cover > 0.0:
		draw_leaves(self, Rect2(Vector2.ZERO, Vector2(LEAF.x * 2, LEAF.y) * CELL), cover, cover * 2.2)


## Dos hojas que se juntan en el centro de `r`, recortadas a él. `shut`: 0 abiertas, 1 cerradas.
static func draw_leaves(on: CanvasItem, r: Rect2, shut: float, turn: float) -> void:
	var half: float = floorf(r.size.x * 0.5 / CELL)
	var rows: float = minf(float(LEAF.y), ceilf(r.size.y / CELL))
	var see: float = roundf(half * clampf(shut, 0.0, 1.0))
	if see <= 0.0:
		return
	var top: float = floorf((float(LEAF.y) - rows) * 0.5)
	var leaf: Texture2D = leaf_texture()
	var h: float = minf(r.size.y, rows * CELL)
	on.draw_texture_rect_region(leaf, Rect2(r.position, Vector2(see * CELL, h)), Rect2(float(LEAF.x) - see, top, see, h / CELL))
	on.draw_texture_rect_region(leaf, Rect2(r.position + Vector2(r.size.x - see * CELL, 0.0), Vector2(see * CELL, h)), Rect2(float(LEAF.x), top, see, h / CELL))
	# El engranaje de cierre se parte: cada hoja se lleva su mitad
	var g: Texture2D = gear_texture(int(turn * float(GEAR_FRAMES) * 2.0))
	var gh: float = float(GEAR) * 0.5
	var w: float = minf(gh, see)
	var y: float = r.position.y + floorf((h - float(GEAR) * CELL) * 0.5)
	on.draw_texture_rect_region(g, Rect2(r.position.x + (see - w) * CELL, y, w * CELL, float(GEAR) * CELL), Rect2(gh - w, 0.0, w, float(GEAR)))
	on.draw_texture_rect_region(g, Rect2(r.end.x - see * CELL, y, w * CELL, float(GEAR) * CELL), Rect2(gh, 0.0, w, float(GEAR)))


static func leaf_texture() -> Texture2D:
	if not _tex.has("leaf"):
		_tex["leaf"] = ImageTexture.create_from_image(_build_leaves())
	return _tex["leaf"]


static func gear_texture(i: int) -> Texture2D:
	var key: String = "gear%d" % posmod(i, GEAR_FRAMES)
	if not _tex.has(key):
		_tex[key] = ImageTexture.create_from_image(_build_gear(float(posmod(i, GEAR_FRAMES)) / float(GEAR_FRAMES)))
	return _tex[key]


# Las dos hojas juntas: planchas remachadas, conducto Tesla y glorp rezumando por arriba
static func _build_leaves() -> Image:
	var w: int = LEAF.x * 2
	var h: int = LEAF.y
	var im: Image = UiArt.blank(w, h)
	var iron: Array[Color] = [Color("#0d0f17"), Color("#171b27"), Color("#202636"), Color("#2d3549"), Color("#46516a")]
	im.fill(iron[1])
	var rng := RandomNumberGenerator.new()
	rng.seed = 2711
	for row: int in range(5):
		var y: int = row * 36
		var x: int = -(row % 2) * 27
		while x < w:
			UiArt.rect(im, x, y, 54, 36, iron[1 + rng.randi() % 2])
			UiArt.rect(im, x, y, 54, 1, iron[3])
			UiArt.rect(im, x, y, 1, 36, iron[2])
			UiArt.rect(im, x, y + 35, 54, 1, iron[0])
			UiArt.rect(im, x + 53, y, 1, 36, iron[0])
			for c: Vector2i in [Vector2i(3, 3), Vector2i(49, 3), Vector2i(3, 31), Vector2i(49, 31)]:
				UiArt.rect(im, x + c.x, y + c.y, 2, 2, iron[4])
				UiArt.px(im, x + c.x + 1, y + c.y + 1, iron[0])
			for s: int in range(5):
				var p := Vector2i(x + rng.randi_range(6, 40), y + rng.randi_range(8, 30))
				UiArt.rect(im, p.x, p.y, rng.randi_range(3, 10), 1, iron[0] if s % 2 == 0 else iron[3])
			x += 54
	# Vigas de latón horizontales
	for y: int in [40, 134]:
		UiArt.rect(im, 0, y - 1, w, 8, UiArt.INK)
		UiArt.rect(im, 0, y, w, 6, UiArt.BRASS[1])
		UiArt.rect(im, 0, y, w, 1, UiArt.BRASS[3])
		UiArt.rect(im, 0, y + 1, w, 1, UiArt.BRASS[2])
		UiArt.rect(im, 0, y + 5, w, 1, UiArt.BRASS[0])
		for x: int in range(9, w, 22):
			UiArt.rivet(im, x, y + 2)
	# Conducto de vidrio con glorp a media altura
	UiArt.rect(im, 0, 85, w, 10, UiArt.INK)
	UiArt.rect(im, 0, 86, w, 8, Color("#0a2c36"))
	UiArt.rect(im, 0, 88, w, 5, Color("#1b8f6b"))
	UiArt.rect(im, 0, 88, w, 1, Color("#7df5b4"))
	for x: int in range(5, w, 13):
		UiArt.rect(im, x, 90 + x % 3 - 1, 2, 2, Color("#3fd68a"))
	for x: int in range(16, w, 40):
		UiArt.rect(im, x, 84, 6, 12, UiArt.INK)
		UiArt.rect(im, x + 1, 85, 4, 10, UiArt.BRASS[2])
		UiArt.rect(im, x + 1, 85, 1, 10, UiArt.BRASS[4])
	# Junta central
	for side: int in [-1, 1]:
		var x: int = LEAF.x + (0 if side > 0 else -7)
		UiArt.rect(im, x, 0, 7, h, UiArt.BRASS[1])
		UiArt.rect(im, x + (6 if side > 0 else 0), 0, 1, h, UiArt.INK)
		UiArt.rect(im, x + (0 if side > 0 else 6), 0, 1, h, UiArt.INK)
		UiArt.rect(im, x + (1 if side > 0 else 1), 0, 1, h, UiArt.BRASS[3])
		for y: int in range(6, h, 14):
			UiArt.rivet(im, x + 3, y)
	# Glorp que rezuma
	for x: int in range(w):
		var fx: float = float(x)
		var n: int = int(5.0 + sin(fx * 0.11) * 3.0 + sin(fx * 0.031 + 1.0) * 4.0)
		var u: float = fposmod(fx, 17.0) / 8.5 - 1.0
		n += int(float((x / 17 * 37) % 26) * sqrt(maxf(0.0, 1.0 - u * u * 2.6)))
		for y: int in range(n):
			UiArt.px(im, x, y, Color("#1b8f6b") if y > n - 4 else Color("#3fd68a"))
		UiArt.px(im, x, n, UiArt.INK)
		if u < -0.1 and u > -0.35 and n > 14:
			UiArt.rect(im, x, 4, 1, n - 9, Color("#c4ffd9"))
	return im


static func _build_gear(phase: float) -> Image:
	var im: Image = UiArt.blank(GEAR, GEAR)
	var c := Vector2(float(GEAR), float(GEAR)) * 0.5
	var turn: float = phase * TAU / 10.0
	for y: int in range(GEAR):
		for x: int in range(GEAR):
			var o: Vector2 = Vector2(float(x) + 0.5, float(y) + 0.5) - c
			var d: float = o.length()
			var a: float = fposmod((o.angle() + turn) / TAU * 10.0, 1.0)
			var edge: float = 28.0 if a < 0.5 else 23.0
			if d > edge:
				continue
			var shade: float = 0.5 + 0.42 * o.normalized().dot(UiArt.LIGHT) * (1.0 if d > 19.0 else -1.0)
			var col: Color = UiArt.BRASS[clampi(int(shade * 5.0), 0, 4)]
			if d > edge - 1.2:
				col = UiArt.INK
			elif d < 16.0:
				var spoke: float = absf(fposmod((o.angle() + turn) / TAU * 5.0, 1.0) - 0.5) * d
				col = UiArt.BRASS[1] if spoke < 1.6 else UiArt.INK
				if d < 9.0:
					col = Color("#1b8f6b") if d > 7.6 else Color("#3fd68a")
					if d < 3.2:
						col = UiArt.INK
					elif o.dot(UiArt.LIGHT) > 5.0:
						col = Color("#c4ffd9")
			im.set_pixel(x, y, col)
	return im
