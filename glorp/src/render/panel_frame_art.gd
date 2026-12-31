class_name PanelFrameArt
extends RefCounted
## Marcos de los paneles del juego: hierro forjado, latón gastado, algún cacharro Tesla y manchas de glorp.
## Hermano de MenuFrameArt (usa sus paletas y su bisel), pero en cajas de nueve trozos: las esquinas no se
## estiran y sirven para cualquier tamaño. Las texturas se hacen una vez; cada llamada da su propia caja.

enum State { NORMAL, HOVER, PRESSED, DISABLED }

const CACHE_MAX: int = 320
const VARIANTS: int = 4
## Lo que ocupa el marco grande hacia fuera y hacia dentro del panel.
const PANEL_OUT: int = 4
const PANEL_IN: int = 2
const PANEL_MARGIN: int = 10
const PANEL_TILE: int = 48
# Tramo central de los botones: se repite sin costura.
const TILE: int = 22
const WARM: Array[Color] = [Color("#130d0c"), Color("#1d1413"), Color("#2a1c16"), Color("#3a2719")]
const RUST: Array[Color] = [Color("#3a1c14"), Color("#6e3a20"), Color("#8f5128")]

# Esquinero: el vértice del panel cae en (7, 7) y la pieza asoma 5 px. # latón, o tachón de hierro.
const CORNER: PackedStringArray = [
	"..................",
	"..................",
	"..................",
	"...ooooo..#####...",
	"...ooooo########..",
	"...ooooo#########.",
	"...ooooo####..###.",
	"...ooooo###....##.",
	"....######...###..",
	"....#####.........",
	"...#####..##......",
	"...####..#..#.....",
	"...###...#..#.....",
	"...###....##......",
	"...###..#.........",
	"...#######........",
	"....#####.........",
	"..................",
]
# Mitad izquierda del ala de la cimera (la otra es su reflejo).
const WING: PackedStringArray = [
	"........................",
	"...............######...",
	"..............##....##..",
	".............##..##..##.",
	"....########.##.###..##.",
	"..##########..####..####",
	".########################",
	"..#######################",
	"....###############.####",
	".........######......###",
	"...........##...........",
]
# Cuánto cuelga cada columna de los pegotes.
const GOO_A: PackedInt32Array = [1, 2, 2, 3, 3, 4, 8, 9, 9, 8, 4, 3, 2, 2, 3, 5, 6, 5, 3, 2, 2, 1]
const GOO_B: PackedInt32Array = [1, 2, 2, 3, 5, 6, 5, 3, 3, 3, 4, 5, 11, 12, 12, 11, 5, 4, 3, 3, 2, 2, 3, 7, 8, 7, 3, 3, 2, 2, 2, 1]
const GOO_C: PackedInt32Array = [1, 2, 2, 3, 3, 4, 8, 9, 8, 4, 3, 2, 2, 2, 3, 4, 5, 5, 4, 3, 3, 4, 5, 12, 13, 13, 12, 5, 4, 3, 3, 3, 6, 7, 6, 3, 2, 2, 2, 1]

static var _boxes: Dictionary = {}
static var _ornaments: Dictionary = {}


## Botón. `compact` = de 13 a 19 px de alto; sin él, de 20 a 34. `variant` 0..3 cambia herrajes y manchas.
static func button_box(state: int = State.NORMAL, variant: int = 0, primary: bool = false, compact: bool = false) -> StyleBox:
	var st: int = clampi(state, State.NORMAL, State.DISABLED)
	var v: int = posmod(variant, VARIANTS)
	var key: Array = ["btn", st, v, primary, compact]
	if not _boxes.has(key):
		if compact:
			_keep(key, _box(_compact_button(st, v, primary), Vector2i(6, 6), Vector2i(5, 1), true, false))
		else:
			_keep(key, _box(_full_button(st, v, primary), Vector2i(10, 9), Vector2i(7, 3), true, false))
	return _copy(key)


## Pestaña: la elegida se une al panel de debajo.
static func tab_box(state: int = State.NORMAL, selected: bool = false) -> StyleBox:
	var st: int = clampi(state, State.NORMAL, State.DISABLED)
	var key: Array = ["tab", st, selected]
	if not _boxes.has(key):
		_keep(key, _box(_tab(st, selected), Vector2i(6, 6), Vector2i(5, 1), false, false))
	return _copy(key)


## Marco grande con fondo opaco (0.97). Lo que sobresale va en expand_margin (máx. 6 px): no come sitio.
static func panel_box(accent: Color = Color("#b98a3b")) -> StyleBox:
	var key: Array = ["panel", accent.to_rgba32()]
	if not _boxes.has(key):
		var sb: StyleBoxTexture = _box(_panel(_opaque(accent)), Vector2i(PANEL_MARGIN, PANEL_MARGIN), Vector2i(8, 6), true, true)
		sb.set_expand_margin_all(PANEL_OUT)
		_keep(key, sb)
	return _copy(key)


## Recuadro interior, discreto.
static func sub_box(accent: Color = Color("#75511f")) -> StyleBox:
	var key: Array = ["sub", accent.to_rgba32()]
	if not _boxes.has(key):
		_keep(key, _box(_sub(_opaque(accent)), Vector2i(5, 5), Vector2i(6, 5), false, false))
	return _copy(key)


## Casilla de objeto o habilidad.
static func slot_box(border: Color = Color("#363e53"), lit: bool = false) -> StyleBox:
	var key: Array = ["slot", border.to_rgba32(), lit]
	if not _boxes.has(key):
		_keep(key, _box(_slot(_opaque(border), lit), Vector2i(4, 4), Vector2i(2, 2), false, false))
	return _copy(key)


## Campo de texto o visor.
static func field_box(focused: bool = false) -> StyleBox:
	var key: Array = ["field", focused]
	if not _boxes.has(key):
		_keep(key, _box(_field(focused), Vector2i(4, 4), Vector2i(5, 1), false, false))
	return _copy(key)


## Cartelito flotante (rótulos, avisos, descripciones).
static func tooltip_box(accent: Color = Color("#b98a3b")) -> StyleBox:
	var key: Array = ["tip", accent.to_rgba32()]
	if not _boxes.has(key):
		var sb: StyleBoxTexture = _box(_tooltip(_opaque(accent)), Vector2i(5, 5), Vector2i(8, 6), false, false)
		sb.set_expand_margin_all(1)
		_keep(key, sb)
	return _copy(key)


## Adorno suelto que se dibuja encima de un panel. ids: crest, corner, goo_a, goo_b, goo_c, tesla, divider, rivet.
## `corner` mira arriba a la izquierda (se voltea para las demás); goo_* cuelga del borde superior del lienzo.
static func ornament(id: String) -> Texture2D:
	if _ornaments.has(id):
		return _ornaments[id] as Texture2D
	var c: MenuFrameArt._Ctx
	match id:
		"crest":
			c = _crest()
		"goo_a":
			c = _goo(GOO_A)
		"goo_b":
			c = _goo(GOO_B)
		"goo_c":
			c = _goo(GOO_C)
		"tesla":
			c = _tesla()
		"divider":
			c = _divider()
		"rivet":
			c = _rivet()
		"corner":
			c = _corner()
		_:
			push_warning("PanelFrameArt: adorno desconocido «%s»" % id)
			return ornament("rivet")
	var tex: ImageTexture = ImageTexture.create_from_image(c.im)
	_ornaments[id] = tex
	return tex


# --- Montaje -----------------------------------------------------------------

static func _box(im: Image, margin: Vector2i, pad: Vector2i, tile_h: bool, tile_v: bool) -> StyleBoxTexture:
	var sb := StyleBoxTexture.new()
	sb.texture = ImageTexture.create_from_image(im)
	sb.texture_margin_left = margin.x
	sb.texture_margin_right = margin.x
	sb.texture_margin_top = margin.y
	sb.texture_margin_bottom = margin.y
	sb.content_margin_left = pad.x
	sb.content_margin_right = pad.x
	sb.content_margin_top = pad.y
	sb.content_margin_bottom = pad.y
	sb.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE if tile_h else StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	sb.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE if tile_v else StyleBoxTexture.AXIS_STRETCH_MODE_STRETCH
	return sb


static func _keep(key: Array, sb: StyleBoxTexture) -> void:
	if _boxes.size() >= CACHE_MAX:
		_boxes.clear()
	_boxes[key] = sb


# Caja propia de quien la pide; la textura es la misma.
static func _copy(key: Array) -> StyleBox:
	return (_boxes[key] as StyleBoxTexture).duplicate() as StyleBox


static func _opaque(col: Color) -> Color:
	return Color(col, 1.0)


# Lienzo con las paletas del estado, listo para los pinceles de MenuFrameArt.
static func _canvas(w: int, h: int, state: int = State.NORMAL, primary: bool = false) -> MenuFrameArt._Ctx:
	var c: MenuFrameArt._Ctx = MenuFrameArt._setup(Vector2i(w, h), state, primary, false)
	c.guard = Rect2i()
	return c


# Aro de 1 px: luz arriba y a la izquierda, sombra abajo y a la derecha.
static func _ring(im: Image, r: Rect2i, light: Color, dark: Color) -> void:
	im.fill_rect(Rect2i(r.position.x, r.end.y - 1, r.size.x, 1), dark)
	im.fill_rect(Rect2i(r.end.x - 1, r.position.y, 1, r.size.y), dark)
	im.fill_rect(Rect2i(r.position.x, r.position.y, r.size.x - 1, 1), light)
	im.fill_rect(Rect2i(r.position.x, r.position.y, 1, r.size.y - 1), light)


# Las cuatro esquinas de un aro, a la vez.
static func _corners(im: Image, r: Rect2i, col: Color) -> void:
	im.set_pixel(r.position.x, r.position.y, col)
	im.set_pixel(r.end.x - 1, r.position.y, col)
	im.set_pixel(r.position.x, r.end.y - 1, col)
	im.set_pixel(r.end.x - 1, r.end.y - 1, col)


static func _mask(rows: PackedStringArray, mark: String, at: Vector2i = Vector2i.ZERO) -> Dictionary:
	var out: Dictionary = {}
	for y: int in range(rows.size()):
		for x: int in range(rows[y].length()):
			if rows[y][x] == mark:
				out[at + Vector2i(x, y)] = true
	return out


# --- Botones -----------------------------------------------------------------

static func _fill_color(c: MenuFrameArt._Ctx, primary: bool) -> Color:
	var src: Array[Color] = WARM if primary else MenuFrameArt.NIGHT.slice(1)
	if c.dis:
		return MenuFrameArt._dull(src[1])
	if c.pressed:
		return src[0]
	return src[3] if c.lit else src[2]


static func _full_button(state: int, variant: int, primary: bool) -> Image:
	var w: int = 20 + TILE
	var h: int = 22
	var c: MenuFrameArt._Ctx = _canvas(w, h, state, primary)
	var im: Image = c.im
	var r := Rect2i(0, 1 if c.pressed else 0, w, h - 1)
	if not c.pressed:
		im.fill_rect(Rect2i(1, h - 1, w - 2, 1), Color(0.0, 0.0, 0.0, 0.6))
	var fill: Color = _fill_color(c, primary)
	im.fill_rect(r, fill)
	var rim: Array[Color] = c.trim if c.lit and not primary else c.band
	_ring(im, r, c.ink, c.ink)
	_ring(im, r.grow(-1), rim[4] if c.lit and not c.pressed and primary else rim[3], rim[1])
	_ring(im, r.grow(-2), rim[2], c.band[1])
	_ring(im, r.grow(-3), c.ink, fill.darkened(0.35))
	if c.lit:
		_ring(im, r.grow(-3), c.tesla[2] if c.pressed else c.tesla[3], c.tesla[1] if c.pressed else c.tesla[2])
	# Martillazos del tramo central
	for x: int in [13, 24]:
		im.set_pixel(x, r.position.y + 2, rim[1])
		im.set_pixel(x + 1, r.position.y + 2, rim[3])
		im.set_pixel(x + 4, r.end.y - 3, rim[2])
	_corners(im, r, Color.TRANSPARENT)
	c.top = r.position.y
	c.bot = r.end.y - 1
	for k: int in range(4):
		_full_fitting(c, k % 2 == 1, k >= 2, variant)
	match variant:
		1:
			_specks(c, [Vector2i(1, 7), Vector2i(2, 8), Vector2i(w - 3, 14), Vector2i(w - 2, 13)])
		2:
			_blob(c, Vector2i(w - 9, c.top), PackedInt32Array([3, 4, 4, 7, 7, 4, 2]))
		3:
			MenuFrameArt._lens(c, 4, c.top + 1, false, c.lit)
	return im


# Cantonera de 9x8 como mucho; cada variante lleva la suya.
static func _full_fitting(c: MenuFrameArt._Ctx, right: bool, low: bool, variant: int) -> void:
	var rows: PackedStringArray
	match variant:
		1:
			rows = ["######", "#####.", "##....", "##....", "#....."]
		3:
			rows = ["########", "########", "##......", "##......"]
		_:
			rows = ["#######", "######.", "####...", "##.....", "##.....", "#......"]
	var mask: Dictionary = {}
	for p: Vector2i in _mask(rows, "#", Vector2i(1, 1)):
		mask[Vector2i(c.w - 1 - p.x if right else p.x, c.bot - p.y if low else c.top + p.y)] = true
	MenuFrameArt._solid(c, mask, c.strap)
	var x: int = c.w - 3 if right else 2
	var y: int = c.bot - 2 if low else c.top + 2
	c.im.set_pixel(x, y, c.strap[4])


static func _compact_button(state: int, variant: int, primary: bool) -> Image:
	var w: int = 12 + TILE
	var h: int = 14
	var c: MenuFrameArt._Ctx = _canvas(w, 18, state, primary)
	c.h = h
	c.im = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var im: Image = c.im
	var r := Rect2i(0, 1 if c.pressed else 0, w, h - 1)
	if not c.pressed:
		im.fill_rect(Rect2i(1, h - 1, w - 2, 1), Color(0.0, 0.0, 0.0, 0.6))
	var fill: Color = _fill_color(c, primary)
	im.fill_rect(r, fill)
	var rim: Array[Color] = c.trim if c.lit and not primary else c.band
	_ring(im, r, c.ink, c.ink)
	_ring(im, r.grow(-1), rim[4] if c.lit and not c.pressed and primary else rim[3], rim[2])
	if c.lit:
		_ring(im, r.grow(-2), c.tesla[1] if c.pressed else c.tesla[2], c.tesla[1])
	else:
		im.fill_rect(Rect2i(2, r.position.y + 2, w - 4, 1), fill.darkened(0.4))
	_corners(im, r, Color.TRANSPARENT)
	c.top = r.position.y
	c.bot = r.end.y - 1
	for k: int in range(4):
		var right: bool = k % 2 == 1
		var low: bool = k >= 2
		var cells: Array[Vector2i] = [Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2), Vector2i(3, 1), Vector2i(1, 3), Vector2i(2, 2)]
		var tones: Array[int] = [4, 3, 3, 2, 2, 1]
		if variant == 1:
			cells = [Vector2i(1, 1), Vector2i(2, 1), Vector2i(1, 2)]
		for i: int in range(cells.size()):
			var p: Vector2i = cells[i]
			im.set_pixel(w - 1 - p.x if right else p.x, c.bot - p.y if low else c.top + p.y, c.strap[tones[i]])
	match variant:
		1:
			_specks(c, [Vector2i(1, c.top + 4), Vector2i(w - 5, c.bot - 1), Vector2i(w - 4, c.bot - 1)])
		2:
			_blob(c, Vector2i(w - 5, c.top), PackedInt32Array([2, 4, 4, 2]))
		3:
			im.set_pixel(1, c.top + 4, c.tesla[3] if c.lit else c.tesla[2])
	return im


# Óxido: alterna tostado y pardo.
static func _specks(c: MenuFrameArt._Ctx, at: Array) -> void:
	var ramp: Array[Color] = MenuFrameArt._ramp(RUST, c.dis)
	for i: int in range(at.size()):
		var p: Vector2i = at[i]
		MenuFrameArt._put(c, p.x, p.y, ramp[2 - i % 2])


# Pegote que cuelga desde `at`; cada columna con su largo.
static func _blob(c: MenuFrameArt._Ctx, at: Vector2i, depths: PackedInt32Array) -> void:
	var mask: Dictionary = {}
	for i: int in range(depths.size()):
		for y: int in range(depths[i]):
			mask[at + Vector2i(i, y)] = true
	MenuFrameArt._goo_fill(c, mask)


static func _tab(state: int, selected: bool) -> Image:
	var c: MenuFrameArt._Ctx = _canvas(64, 18, state)
	var w: int = 16
	var h: int = 16
	var im: Image = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	var over: bool = state == State.HOVER
	var fill: Color = MenuFrameArt.NIGHT[1]
	if selected:
		fill = Color("#241d2b") if over else Color("#1f1926")
	elif over:
		fill = MenuFrameArt.NIGHT[4]
	elif state == State.PRESSED:
		fill = MenuFrameArt.NIGHT[0]
	elif c.dis:
		fill = MenuFrameArt._dull(fill)
	var top: int = 0 if selected else 1
	var r := Rect2i(0, top, w, h - top)
	var rim: Array[Color] = c.trim if selected or over else c.iron
	im.fill_rect(r, fill)
	_ring(im, r, c.ink, c.ink)
	_ring(im, r.grow(-1), rim[3] if selected else rim[2], rim[1])
	if selected:
		im.fill_rect(Rect2i(2, 2, w - 4, 1), rim[2])
		# Abierta por abajo: los costados siguen y el fondo se apaga hasta el del panel
		for i: int in range(4):
			im.fill_rect(Rect2i(2, h - 4 + i, w - 4, 1), fill.lerp(MenuFrameArt.NIGHT[1], float(i + 1) / 4.0))
		im.fill_rect(Rect2i(0, h - 1, 2, 1), rim[1])
		im.fill_rect(Rect2i(w - 2, h - 1, 2, 1), rim[1])
	elif over:
		im.fill_rect(Rect2i(2, top + 2, w - 4, 1), c.tesla[2])
	# Hombros recortados con un remache
	for x: int in [0, w - 1]:
		im.set_pixel(x, top, Color.TRANSPARENT)
	for x: int in [1, w - 2]:
		im.set_pixel(x, top + 1, c.ink)
	for x: int in [2, w - 3]:
		im.set_pixel(x, top + 2, rim[4] if selected or over else rim[3])
	return im


# --- Cajas -------------------------------------------------------------------

static func _panel(accent: Color) -> Image:
	var n: int = PANEL_MARGIN * 2 + PANEL_TILE
	var im: Image = Image.create_empty(n, n, false, Image.FORMAT_RGBA8)
	var iron: Array[Color] = MenuFrameArt.IRON
	var night: Array[Color] = MenuFrameArt.NIGHT
	var ink: Color = MenuFrameArt.INK
	var r := Rect2i(0, 0, n, n)
	im.fill(Color(night[1], 0.97))
	# Rombos muy tenues; el paso (16) cabe justo en el tramo que se repite
	var faint := Color(night[1].lerp(night[2], 0.75), 0.97)
	for y: int in range(PANEL_MARGIN, n - PANEL_MARGIN):
		for k: int in [posmod(y * 2, 16), posmod(-y * 2, 16)]:
			for x: int in range(PANEL_MARGIN + k, n - PANEL_MARGIN, 16):
				im.set_pixel(x, y, faint)
	_ring(im, r, ink, ink)
	_ring(im, r.grow(-1), iron[4].lerp(iron[3], 0.45), iron[2])
	_ring(im, r.grow(-2), iron[2], iron[2].lerp(iron[1], 0.5))
	_ring(im, r.grow(-3), iron[1], iron[1].lerp(iron[0], 0.5))
	_ring(im, r.grow(-4), accent, accent.darkened(0.35))
	_ring(im, r.grow(-5), ink, ink)
	_ring(im, r.grow(-6), Color(night[0], 0.97), Color(night[1], 0.97))
	# Golpes de fragua, óxido y un remache por tramo, en los cuatro costados
	for m: Vector2i in [Vector2i(15, 2), Vector2i(26, 2), Vector2i(47, 2), Vector2i(53, 3)]:
		for side: int in range(4):
			var a: Vector2i = _side(m, side, n)
			var b: Vector2i = _side(m + Vector2i(1, 0), side, n)
			im.set_pixel(a.x, a.y, iron[1])
			im.set_pixel(b.x, b.y, iron[3])
	for m: Vector2i in [Vector2i(20, 1), Vector2i(21, 1), Vector2i(21, 2), Vector2i(42, 3)]:
		for side: int in [0, 3]:
			var a: Vector2i = _side(m, side, n)
			im.set_pixel(a.x, a.y, RUST[1])
	for side: int in range(4):
		for i: int in range(4):
			var p: Vector2i = _side(Vector2i(33 + i % 2, 2 + i / 2), side, n)
			im.set_pixel(p.x, p.y, MenuFrameArt.BRASS[[3, 2, 2, 0][i]])
	_corners(im, r, Color.TRANSPARENT)
	return im


# Pasa un punto (a lo largo, hacia dentro) al costado pedido: arriba, izquierda, abajo, derecha.
static func _side(p: Vector2i, side: int, n: int) -> Vector2i:
	match side:
		0:
			return p
		1:
			return Vector2i(p.y, p.x)
		2:
			return Vector2i(p.x, n - 1 - p.y)
	return Vector2i(n - 1 - p.y, p.x)


static func _sub(accent: Color) -> Image:
	var im: Image = Image.create_empty(14, 14, false, Image.FORMAT_RGBA8)
	var r := Rect2i(0, 0, 14, 14)
	im.fill(Color("#13111f"))
	var line: Color = MenuFrameArt.IRON[1].lerp(accent, 0.6)
	_ring(im, r, line, line.darkened(0.25))
	_ring(im, r.grow(-1), MenuFrameArt.NIGHT[0], MenuFrameArt.NIGHT[1])
	_corners(im, r, Color.TRANSPARENT)
	_corners(im, r.grow(-1), accent.lightened(0.15))
	return im


static func _slot(border: Color, lit: bool) -> Image:
	var im: Image = Image.create_empty(12, 12, false, Image.FORMAT_RGBA8)
	var r := Rect2i(0, 0, 12, 12)
	im.fill(MenuFrameArt.INK)
	if lit:
		im.fill(MenuFrameArt.INK.lerp(border, 0.14))
		_ring(im, r, border.lightened(0.35), border.lightened(0.15))
		_ring(im, r.grow(-1), border, border.darkened(0.2))
	else:
		_ring(im, r, border, border.darkened(0.12))
		_ring(im, r.grow(-1), Color("#050409"), MenuFrameArt.INK.lerp(border, 0.22))
	_corners(im, r, border.darkened(0.55))
	_corners(im, r.grow(-1), border.lightened(0.3) if lit else border.darkened(0.2))
	return im


static func _field(focused: bool) -> Image:
	var im: Image = Image.create_empty(12, 12, false, Image.FORMAT_RGBA8)
	var r := Rect2i(0, 0, 12, 12)
	im.fill(MenuFrameArt.NIGHT[0])
	# Hundido: la luz queda en el canto de abajo
	if focused:
		_ring(im, r, MenuFrameArt.TESLA[2], MenuFrameArt.TESLA[3])
		_ring(im, r.grow(-1), MenuFrameArt.TESLA[0], MenuFrameArt.TESLA[0])
	else:
		_ring(im, r, MenuFrameArt.IRON[2], MenuFrameArt.IRON[3])
		_ring(im, r.grow(-1), Color("#030206"), MenuFrameArt.INK)
	_corners(im, r, MenuFrameArt.BRASS[2])
	return im


static func _tooltip(accent: Color) -> Image:
	var im: Image = Image.create_empty(14, 14, false, Image.FORMAT_RGBA8)
	var r := Rect2i(0, 0, 14, 14)
	im.fill(Color(MenuFrameArt.INK, 0.97))
	_ring(im, r, MenuFrameArt.INK, MenuFrameArt.INK)
	_ring(im, r.grow(-1), accent, accent.darkened(0.3))
	_ring(im, r.grow(-2), MenuFrameArt.NIGHT[0], MenuFrameArt.NIGHT[1])
	_corners(im, r, Color.TRANSPARENT)
	_corners(im, r.grow(-1), MenuFrameArt.INK)
	_corners(im, r.grow(-2), accent.lightened(0.25))
	return im


# --- Adornos -----------------------------------------------------------------

# Lienzo de adorno: transparente y del tamaño justo.
static func _sheet(w: int, h: int) -> MenuFrameArt._Ctx:
	var c: MenuFrameArt._Ctx = _canvas(64, 18)
	c.w = w
	c.h = h
	c.im = Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	return c


static func _corner() -> MenuFrameArt._Ctx:
	var c: MenuFrameArt._Ctx = _sheet(18, 18)
	MenuFrameArt._solid(c, _mask(CORNER, "#"), c.trim)
	MenuFrameArt._solid(c, _mask(CORNER, "o"), c.iron)
	MenuFrameArt._rivet(c, 5, 5)
	return c


static func _crest() -> MenuFrameArt._Ctx:
	var c: MenuFrameArt._Ctx = _sheet(64, 16)
	var wing: Dictionary = {}
	for p: Vector2i in _mask(WING, "#", Vector2i(1, 1)):
		wing[p] = true
		wing[Vector2i(63 - p.x, p.y)] = true
	MenuFrameArt._solid(c, wing, c.trim)
	# Engranaje con un ojo dentro
	var gear: Dictionary = {}
	for y: int in range(1, 15):
		for x: int in range(24, 40):
			var v := Vector2(float(x) - 31.5, float(y) - 7.5)
			var tooth: bool = mini(absi(roundi(absf(v.x) - 0.5)), absi(roundi(absf(v.y) - 0.5))) <= 1 or absf(absf(v.x) - absf(v.y)) <= 1.0
			if v.length() < (7.4 if tooth else 5.8):
				gear[Vector2i(x, y)] = true
	MenuFrameArt._solid(c, gear, c.iron)
	var eye: Dictionary = {}
	for y: int in range(4, 12):
		var half: int = [2, 3, 4, 4, 4, 4, 3, 2][y - 4]
		for x: int in range(32 - half, 32 + half):
			eye[Vector2i(x, y)] = true
	MenuFrameArt._solid(c, eye, c.flesh)
	for y: int in range(6, 10):
		var half: int = 2 if y == 6 or y == 9 else 3
		for x: int in range(32 - half, 32 + half):
			c.im.set_pixel(x, y, c.bone[4] if y < 8 else c.bone[3])
	c.im.fill_rect(Rect2i(30, 6, 4, 4), c.tesla[2])
	c.im.fill_rect(Rect2i(31, 6, 2, 4), c.ink)
	c.im.set_pixel(30, 6, c.tesla[4])
	return c


static func _goo(depths: PackedInt32Array) -> MenuFrameArt._Ctx:
	var deepest: int = 0
	for d: int in depths:
		deepest = maxi(deepest, d)
	var c: MenuFrameArt._Ctx = _sheet(depths.size() + 2, deepest + 1)
	_blob(c, Vector2i(1, 0), depths)
	# Un brillo húmedo en cada gota
	for i: int in range(1, depths.size() - 1):
		if depths[i] >= 5 and depths[i] >= depths[i - 1] and depths[i] > depths[i + 1]:
			MenuFrameArt._put(c, i, depths[i] - 3, c.goo[4])
			MenuFrameArt._put(c, i, depths[i] - 4, Color("#f2fff7"))
	return c


static func _tesla() -> MenuFrameArt._Ctx:
	var c: MenuFrameArt._Ctx = _sheet(12, 18)
	var base: Dictionary = {}
	for x: int in range(1, 11):
		base[Vector2i(x, 15)] = true
		base[Vector2i(x, 16)] = true
	for x: int in range(3, 9):
		base[Vector2i(x, 14)] = true
	MenuFrameArt._solid(c, base, c.iron)
	var ball: Dictionary = {}
	for p: Vector2i in _mask(["..####..", ".######.", ".######.", "..####.."], "#", Vector2i(2, 1)):
		ball[p] = true
	MenuFrameArt._solid(c, ball, c.trim)
	for y: int in range(6, 14):
		var wide: bool = y % 2 == 0
		var x0: int = 3 if wide else 4
		var x1: int = 8 if wide else 7
		for x: int in range(x0 - 1, x1 + 2):
			c.im.set_pixel(x, y, c.ink)
		for x: int in range(x0, x1 + 1):
			c.im.set_pixel(x, y, c.copper[(4 if x == x0 else (1 if x == x1 else 3)) if wide else 1])
	c.im.fill_rect(Rect2i(5, 2, 2, 2), c.tesla[3])
	c.im.set_pixel(5, 2, c.tesla[4])
	return c


static func _divider() -> MenuFrameArt._Ctx:
	var c: MenuFrameArt._Ctx = _sheet(80, 7)
	c.im.fill_rect(Rect2i(4, 4, 72, 1), c.ink)
	for x: int in range(4, 76):
		var d: int = mini(x - 4, 75 - x)
		c.im.set_pixel(x, 3, c.trim[1 if d < 10 else (2 if d < 24 else 3)])
	for x: int in [2, 24, 53, 75]:
		c.im.fill_rect(Rect2i(x, 2, 3, 3), c.trim[1])
		c.im.set_pixel(x + 1, 3, c.trim[3])
		c.im.fill_rect(Rect2i(x, 2, 2, 1), c.trim[2])
	var gem: Dictionary = {}
	for y: int in range(1, 6):
		var half: int = 5 - absi(y - 3) * 2
		for x: int in range(40 - half, 40 + half):
			gem[Vector2i(x, y)] = true
	MenuFrameArt._solid(c, gem, c.trim)
	MenuFrameArt._lens(c, 39, 2, false, true)
	c.im.set_pixel(39, 4, c.trim[1])
	c.im.set_pixel(40, 4, c.trim[1])
	return c


static func _rivet() -> MenuFrameArt._Ctx:
	var c: MenuFrameArt._Ctx = _sheet(5, 5)
	var mask: Dictionary = {}
	for y: int in range(1, 4):
		for x: int in range(1, 4):
			mask[Vector2i(x, y)] = true
	MenuFrameArt._solid(c, mask, c.trim)
	return c
