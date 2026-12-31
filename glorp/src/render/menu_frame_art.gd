class_name MenuFrameArt
extends RefCounted

# Marcos de botón y placas del menú de inicio: hierro forjado con herrajes de latón,
# algún cacharro Tesla y pegotes de glorp. Pixel art a 1 px de diseño, sin suavizado.
# Luz desde arriba a la izquierda. Nada pisa text_rect(), ni la baba ni los cacharros.

enum State { NORMAL, HOVER, PRESSED, DISABLED }

const RECIPES: int = 6
const CACHE_MAX: int = 160
const DRIP_FRAMES: int = 6
const DRIP_SIZE: Vector2i = Vector2i(9, 16)
# La baba no se acerca a los extremos más que esto (vale para botones normales y principales).
const GOO_MARGIN: int = 17

const INK: Color = Color("#0c0a12")
const IRON: Array[Color] = [Color("#12141d"), Color("#212635"), Color("#363e53"), Color("#596580"), Color("#93a0b8")]
const BRASS: Array[Color] = [Color("#3d2712"), Color("#75511f"), Color("#b98a3b"), Color("#eac46b"), Color("#fff2bf")]
const GOLD: Array[Color] = [Color("#4a2c0c"), Color("#946116"), Color("#d39a2a"), Color("#f7cf5c"), Color("#fff6c4")]
const COPPER: Array[Color] = [Color("#2e120c"), Color("#6e2d16"), Color("#ad5426"), Color("#e08a4c"), Color("#ffc890")]
const TESLA: Array[Color] = [Color("#0a2c36"), Color("#0f5e68"), Color("#1fa8a6"), Color("#42f5e6"), Color("#e2fffb")]
const FLESH: Array[Color] = [Color("#241331"), Color("#432358"), Color("#6b3a88"), Color("#9a5cbd"), Color("#d6a0ee")]
const BONE: Array[Color] = [Color("#4b3f36"), Color("#83735c"), Color("#b9a988"), Color("#e4d8b8"), Color("#fffbe6")]
const GOO: Array[Color] = [Color("#0f4a37"), Color("#1b8f6b"), Color("#3fd68a"), Color("#7df5b4"), Color("#c4ffd9")]
const NIGHT: Array[Color] = [Color("#07060e"), Color("#0e0c1c"), Color("#131127"), Color("#17142e"), Color("#1c1836")]
const BAYER: PackedInt32Array = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]
const N4: Array[Vector2i] = [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]
const WHEEL: PackedStringArray = [".###.", "#.#.#", "#####", "#.#.#", ".###."]

# Baba por receta: centros (fracción del ancho) arriba; abajo (centro, gotas).
const TOP_GOO: Array = [[0.68], [0.56], [0.27], [0.43], [0.34], [0.23]]
const BOT_GOO: Array = [
	[Vector2(0.30, 1.0), Vector2(0.80, 1.0)],
	[Vector2(0.24, 1.0)],
	[Vector2(0.58, 2.0)],
	[Vector2(0.76, 1.0)],
	[Vector2(0.52, 2.0)],
	[Vector2(0.45, 1.0), Vector2(0.70, 1.0)],
]
# Anchos por fila de cada frame de la gota (centrados en x = 4).
const DRIP_ROWS: Array = [
	[3, 3, 5, 3],
	[3, 3, 3, 5, 5, 5, 3],
	[3, 3, 1, 1, 1, 3, 5, 5, 5, 5, 3],
	[3, 3, 1, 0, 0, 0, 0, 0, 3, 5, 5, 5, 3],
	[3, 1, 0, 0, 0, 0, 0, 0, 0, 0, 0, 3, 5, 5, 3],
	[3, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 3, 3],
]

static var _cache: Dictionary = {}


class _Ctx:
	var im: Image
	var w: int = 0
	var h: int = 0
	var top: int = 0
	var bot: int = 0
	var left: int = 0
	var right: int = 0
	var b: int = 3
	var cw: int = 0
	var oy: int = 0
	var lit: bool = false
	var pressed: bool = false
	var dis: bool = false
	var primary: bool = false
	var guard: Rect2i = Rect2i()
	var ink: Color = Color("#0c0a12")
	var band: Array[Color] = []
	var trim: Array[Color] = []
	var strap: Array[Color] = []
	var arrow: Array[Color] = []
	var collar: Array[Color] = []
	var iron: Array[Color] = []
	var goo: Array[Color] = []
	var night: Array[Color] = []
	var tesla: Array[Color] = []
	var copper: Array[Color] = []
	var flesh: Array[Color] = []
	var bone: Array[Color] = []


## Marco completo con fondo, del tamaño pedido exacto (de 90x20 a 220x34), cacheado. `variant` cambia remaches, cables y manchas para que no haya dos botones iguales.
static func frame(size: Vector2i, state: int = State.NORMAL, variant: int = 0, primary: bool = false) -> Texture2D:
	var s: Vector2i = _fit(size)
	var st: int = clampi(state, State.NORMAL, State.DISABLED)
	var key: String = "f%d_%d_%d_%d_%d" % [s.x, s.y, st, variant, int(primary)]
	if _cache.has(key):
		return _cache[key] as Texture2D
	var c: _Ctx = _setup(s, st, primary, false)
	_paint_frame(c, variant)
	return _store(key, c.im)


## Hueco interior donde cabe el texto sin tocar adornos.
static func text_rect(size: Vector2i, primary: bool = false) -> Rect2i:
	return _geometry(_fit(size), primary, false, 0).guard


## Placa grande para paneles y para el cartel «Pulsa un botón para continuar».
static func plate(size: Vector2i, variant: int = 0) -> Texture2D:
	var s: Vector2i = Vector2i(maxi(size.x, 48), maxi(size.y, 20))
	var key: String = "p%d_%d_%d" % [s.x, s.y, variant]
	if _cache.has(key):
		return _cache[key] as Texture2D
	var c: _Ctx = _setup(s, State.NORMAL, false, true)
	_paint_plate(c, variant)
	return _store(key, c.im)


## Gota de glorp que cuelga del borde inferior; frame 0..5 (se hincha, cae, desaparece). Lienzo 9x16, arriba al centro el punto de donde cuelga.
static func drip(frame_index: int) -> Texture2D:
	var f: int = posmod(frame_index, DRIP_FRAMES)
	var key: String = "d%d" % f
	if _cache.has(key):
		return _cache[key] as Texture2D
	var c: _Ctx = _Ctx.new()
	c.w = DRIP_SIZE.x
	c.h = DRIP_SIZE.y
	c.im = Image.create(c.w, c.h, false, Image.FORMAT_RGBA8)
	c.goo = _ramp(GOO, false)
	var rows: Array = DRIP_ROWS[f]
	var mask: Dictionary = {}
	for y: int in range(rows.size()):
		var half: int = int(rows[y]) / 2
		if int(rows[y]) <= 0:
			continue
		for x: int in range(4 - half, 4 + half + 1):
			mask[Vector2i(x, y)] = true
	_goo_fill(c, mask)
	if f == 5:
		# Lo que queda de la gota se desvanece
		for y: int in range(8, c.h):
			for x: int in range(c.w):
				var col: Color = c.im.get_pixel(x, y)
				if col.a > 0.0:
					c.im.set_pixel(x, y, Color(col, col.a * 0.45))
	return _store(key, c.im)


## Puntos (x) del borde inferior de ese marco donde hay glorp y puede colgar una gota.
static func drip_points(size: Vector2i, variant: int = 0) -> PackedInt32Array:
	var lay: Dictionary = _layout(_fit(size), variant)
	return lay["drips"] as PackedInt32Array


# --- Montaje -----------------------------------------------------------------

static func _fit(size: Vector2i) -> Vector2i:
	return Vector2i(maxi(size.x, 64), maxi(size.y, 18))


static func _store(key: String, im: Image) -> Texture2D:
	if _cache.size() >= CACHE_MAX:
		_cache.clear()
	var tex: ImageTexture = ImageTexture.create_from_image(im)
	_cache[key] = tex
	return tex


static func _geometry(s: Vector2i, primary: bool, is_plate: bool, oy: int) -> _Ctx:
	var c: _Ctx = _Ctx.new()
	c.w = s.x
	c.h = s.y
	c.primary = primary
	c.oy = oy
	if is_plate:
		c.b = 3 if c.h < 26 else (4 if c.h < 56 else 5)
		c.cw = 0
		c.left = 1
	else:
		c.b = 3 if c.h < 26 else 4
		c.cw = (9 if c.h < 26 else 10) + (3 if primary else 0)
		c.left = c.cw - 2
	c.right = c.w - 1 - c.left
	c.top = 1 + oy
	c.bot = c.h - 3 + oy
	c.guard = Rect2i(c.left + c.b + 1, c.top + c.b + 1, c.right - c.left - 2 * c.b - 1, c.bot - c.top - 2 * c.b - 1)
	return c


static func _setup(s: Vector2i, st: int, primary: bool, is_plate: bool) -> _Ctx:
	var c: _Ctx = _geometry(s, primary, is_plate, 1 if st == State.PRESSED else 0)
	c.im = Image.create(c.w, c.h, false, Image.FORMAT_RGBA8)
	c.pressed = st == State.PRESSED
	c.lit = st == State.HOVER or c.pressed
	c.dis = st == State.DISABLED
	var d: bool = c.dis
	c.iron = _ramp(IRON, d)
	c.band = _ramp(GOLD if primary else IRON, d)
	c.trim = _ramp(BRASS, d)
	c.strap = _ramp(IRON if primary else BRASS, d)
	c.arrow = _ramp(GOLD if primary else BRASS, d)
	c.collar = _ramp(BRASS if primary else IRON, d)
	c.goo = _ramp(GOO, d)
	c.night = _ramp(NIGHT, d)
	c.tesla = _ramp(TESLA, d)
	c.copper = _ramp(COPPER, d)
	c.flesh = _ramp(FLESH, d)
	c.bone = _ramp(BONE, d)
	return c


static func _ramp(src: Array[Color], dull: bool) -> Array[Color]:
	var out: Array[Color] = []
	for col: Color in src:
		out.append(_dull(col) if dull else col)
	return out


# Apagado: casi gris, un poco azulado y más oscuro.
static func _dull(col: Color) -> Color:
	var l: float = col.get_luminance()
	return Color(l * 0.90, l * 0.93, l * 1.06, col.a).lerp(col, 0.16).darkened(0.30)


# Receta, volteo y baba. No depende del estado ni de `primary`, así las gotas no saltan.
static func _layout(s: Vector2i, variant: int) -> Dictionary:
	var recipe: int = posmod(variant, RECIPES)
	var flip: bool = posmod(floori(float(variant) / float(RECIPES)), 2) == 1
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash("glorp:%d:%d" % [variant, s.x])
	var grow: int = 1 if s.x >= 150 else 0
	var tops: Array[Vector2i] = []
	for f: float in TOP_GOO[recipe]:
		var hw: int = rng.randi_range(4, 6) + grow + (1 if recipe == 4 else 0)
		var cx: int = clampi(roundi(f * float(s.x)) + rng.randi_range(-3, 3), GOO_MARGIN + hw, s.x - 1 - GOO_MARGIN - hw)
		if flip:
			cx = s.x - 1 - cx
		tops.append(Vector2i(cx - hw, cx + hw))
	var bots: Array[Vector2i] = []
	var drips: PackedInt32Array = PackedInt32Array()
	for g: Vector2 in BOT_GOO[recipe]:
		var hw: int = rng.randi_range(4, 6) + grow + (1 if g.y > 1.5 else 0)
		var cx: int = clampi(roundi(g.x * float(s.x)) + rng.randi_range(-3, 3), GOO_MARGIN + hw, s.x - 1 - GOO_MARGIN - hw)
		if flip:
			cx = s.x - 1 - cx
		bots.append(Vector2i(cx - hw, cx + hw))
		if g.y > 1.5:
			drips.append(cx - hw / 2)
			drips.append(cx + hw / 2 + 1)
		else:
			drips.append(cx + rng.randi_range(-1, 1))
	drips.sort()
	return {"recipe": recipe, "flip": flip, "tops": tops, "bots": bots, "drips": drips}


# --- Botón -------------------------------------------------------------------

static func _paint_frame(c: _Ctx, variant: int) -> void:
	var lay: Dictionary = _layout(Vector2i(c.w, c.h), variant)
	var recipe: int = lay["recipe"]
	var flip: bool = lay["flip"]
	_body(c)
	for side: int in range(4):
		_strap(c, side % 2 == 1, side >= 2)
	_cap(c, false)
	_cap(c, true)

	var s0: int = c.cw + _strap_len(c) + 1
	var s1: int = c.w - 1 - s0
	var tops: Array[Vector2i] = lay["tops"]
	var bots: Array[Vector2i] = lay["bots"]
	var pilot: int = 0  # 0 izquierda, 1 derecha, 2 en el filete
	var other: String = "rivet"
	var coil_w: int = 9 if c.b < 4 else 11
	match recipe:
		0:
			var xb: int = _gx(c, 0.40, 1, s0, s1, false)
			_cable(c, s0, xb, false, true, flip)
			other = "rivet"
		1:
			_coil(c, _gx(c, 0.30, coil_w, s0, s1, flip), false)
			_eye(c, _gx(c, 0.63, 5, s0, s1, flip), c.bot - 2, true)
			pilot = 1
		2:
			var vx: int = _gx(c, 0.74, 5, s0, s1, false)
			_cable(c, _gx(c, 0.44, 1, s0, s1, false), vx - 1, false, false, flip)
			_valve(c, _flip_x(c, vx, 5, flip), false)
			other = "eye"
		3:
			_coil(c, _gx(c, 0.80, coil_w, s0, s1, flip), false)
			_cable(c, _gx(c, 0.22, 1, s0, s1, false), _gx(c, 0.60, 1, s0, s1, false), true, false, flip)
			pilot = 1
		4:
			_valve(c, _gx(c, 0.80, 5, s0, s1, flip), true)
			_lamp(c, _gx(c, 0.64, 4, s0, s1, flip), false)
			pilot = 2
		5:
			var kx: int = _gx(c, 0.80, coil_w, s0, s1, false)
			_cable(c, _gx(c, 0.47, 1, s0, s1, false), kx - 1, false, true, flip)
			_coil(c, _flip_x(c, kx, coil_w, flip), false)
			_eye(c, _gx(c, 0.17, 5, s0, s1, flip), c.bot - 2, true)

	for t: Vector2i in tops:
		_goo_top(c, t.x, t.y, variant)
	var drips: PackedInt32Array = lay["drips"]
	for g: Vector2i in bots:
		var mine: PackedInt32Array = PackedInt32Array()
		for d: int in drips:
			if d >= g.x and d <= g.y:
				mine.append(d)
		_goo_bottom(c, g.x, g.y, mine)
	if recipe == 2 or recipe == 5:
		_goo_cap(c, (recipe == 5) != flip)
	if recipe == 4 and not tops.is_empty():
		# Un ojo que mira desde dentro del pegote
		_eye(c, (tops[0].x + tops[0].y) / 2 - 2, c.top, true)

	var pilot_right: bool = (pilot == 1) != flip
	if pilot == 2:
		_cap_extra(c, false, "rivet")
		_cap_extra(c, true, "rivet")
	else:
		_cap_extra(c, pilot_right, "pilot")
		_cap_extra(c, not pilot_right, other)


static func _strap_len(c: _Ctx) -> int:
	return (6 if c.h < 26 else 8) + (2 if c.primary else 0)


# X izquierda de un cacharro de ancho `width` puesto en la fracción `f` del ancho.
static func _gx(c: _Ctx, f: float, width: int, s0: int, s1: int, flip: bool) -> int:
	var x: int = clampi(roundi(f * float(c.w)) - width / 2, s0, maxi(s0, s1 - width + 1))
	return _flip_x(c, x, width, flip)


static func _flip_x(c: _Ctx, x: int, width: int, flip: bool) -> int:
	return c.w - x - width if flip else x


static func _mx(c: _Ctx, x: int, right: bool) -> int:
	return c.w - 1 - x if right else x


# --- Pintura base ------------------------------------------------------------

static func _body(c: _Ctx) -> void:
	var b: int = c.b
	_interior(c, c.left + b, c.top + b, c.right - b, c.bot - b)
	for y: int in range(c.top, c.bot + 1):
		var dt: int = y - c.top
		var db: int = c.bot - y
		if dt < b or db < b:
			for x: int in range(c.left, c.right + 1):
				_band_px(c, x, y, dt, db)
		else:
			for x: int in range(c.left, c.left + b):
				_band_px(c, x, y, dt, db)
			for x: int in range(c.right - b + 1, c.right + 1):
				_band_px(c, x, y, dt, db)


# Filete biselado: contorno, bisel exterior, plano y bisel interior (que mira al hueco).
static func _band_px(c: _Ctx, x: int, y: int, dt: int, db: int) -> void:
	var dl: int = x - c.left
	var dr: int = c.right - x
	var d: int = mini(mini(dt, db), mini(dl, dr))
	var side: int = 3  # 0 arriba, 1 izquierda, 2 abajo, 3 derecha
	if dt == d:
		side = 0
	elif dl == d and dl < db:
		side = 1
	elif db == d and db <= dr:
		side = 2
	var lit_side: bool = side <= 1
	var horizontal: bool = side == 0 or side == 2
	var col: Color
	if d == 0:
		col = c.ink
	elif d == 1:
		if c.lit:
			col = c.trim[3] if lit_side else c.trim[1]
		else:
			col = c.band[3] if lit_side else c.band[1]
	elif d == c.b - 1:
		col = c.band[1] if lit_side else c.band[3]
	else:
		col = c.band[2]
		# Martillazos: un par sombra/brillo cada tanto en los tramos largos
		if horizontal:
			var m: int = posmod(x + (5 if lit_side else 0) + d * 3, 11)
			if m == 0:
				col = c.band[1]
			elif m == 1:
				col = c.band[3]
	c.im.set_pixel(x, y, col)


# Fondo noche: degradado tramado, rombos muy tenues y sombra del marco arriba a la izquierda.
static func _interior(c: _Ctx, x0: int, y0: int, x1: int, y1: int) -> void:
	if x1 < x0 or y1 < y0:
		return
	var n: Array[Color] = c.night
	var base: Color = n[3] if c.lit else n[2]
	var deep: Color = n[2] if c.lit else n[1]
	var hi: Color = n[4] if c.lit else n[3]
	var iw: int = x1 - x0 + 1
	var ih: int = y1 - y0 + 1
	c.im.fill_rect(Rect2i(x0, y0, iw, ih), base)
	for y: int in range(y0, y1 + 1):
		var t: float = float(y - y0) / float(maxi(1, ih - 1))
		var thr: int = clampi(int((t - 0.40) / 0.60 * 13.0), 0, 13)
		var row: int = (y & 3) * 4
		var ry: int = (y - y0) * 2
		for x: int in range(x0, x1 + 1):
			var rx: int = x - x0 + 3
			var lat: bool = posmod(rx + ry, 16) == 0 or posmod(rx - ry, 16) == 0
			if BAYER[row + (x & 3)] < thr:
				c.im.set_pixel(x, y, base if lat else deep)
			elif lat:
				c.im.set_pixel(x, y, hi)
	# Sombra que arroja el marco
	c.im.fill_rect(Rect2i(x0, y0, iw, 1), n[0])
	c.im.fill_rect(Rect2i(x0, y0, 1, ih), n[0])
	if c.pressed:
		c.im.fill_rect(Rect2i(x0, y0 + 1, iw, 1), n[0])
		c.im.fill_rect(Rect2i(x0 + 1, y0 + 2, iw - 1, 1), n[1])
		c.im.fill_rect(Rect2i(x0 + 1, y0 + 1, 1, ih - 1), n[1])
	elif c.lit:
		# Resplandor cian pegado al marco
		var glow: Color = c.tesla[0].lerp(c.tesla[1], 0.35)
		var glow2: Color = n[3].lerp(c.tesla[0], 0.5)
		c.im.fill_rect(Rect2i(x0 + 1, y0 + 1, iw - 1, 1), glow)
		c.im.fill_rect(Rect2i(x0 + 1, y1, iw - 1, 1), glow)
		c.im.fill_rect(Rect2i(x0 + 1, y0 + 1, 1, ih - 1), glow)
		c.im.fill_rect(Rect2i(x1, y0 + 1, 1, ih - 1), glow)
		c.im.fill_rect(Rect2i(x0 + 2, y0 + 2, iw - 3, 1), glow2)
		c.im.fill_rect(Rect2i(x0 + 2, y1 - 1, iw - 3, 1), glow2)


static func _put(c: _Ctx, x: int, y: int, col: Color) -> void:
	if x < 0 or y < 0 or x >= c.w or y >= c.h:
		return
	if c.guard.has_point(Vector2i(x, y)):
		return
	c.im.set_pixel(x, y, col)


static func _outline(c: _Ctx, mask: Dictionary) -> void:
	for p: Vector2i in mask:
		for o: Vector2i in N4:
			var q: Vector2i = p + o
			if not mask.has(q):
				_put(c, q.x, q.y, c.ink)


# Pieza maciza con contorno y bisel según qué lados dan al aire.
static func _solid(c: _Ctx, mask: Dictionary, ramp: Array[Color]) -> void:
	_outline(c, mask)
	for p: Vector2i in mask:
		var up: bool = mask.has(p + Vector2i.UP)
		var lf: bool = mask.has(p + Vector2i.LEFT)
		var k: int = 2
		if not up and not lf:
			k = 4
		elif not up or not lf:
			k = 3
		elif not mask.has(p + Vector2i.DOWN) or not mask.has(p + Vector2i.RIGHT):
			k = 1
		_put(c, p.x, p.y, ramp[k])


# Celdas de un fleje: u a lo largo, v a lo ancho. Acaba en cintura, lóbulo y punta.
static func _spear_cells(length: int, thick: int) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for u: int in range(length):
		var r: int = length - 1 - u
		for v: int in range(thick):
			var edge: bool = v == 0 or v == thick - 1
			if edge and (r == 0 or r == 2):
				continue
			out.append(Vector2i(u, v))
	return out


# --- Herrajes ----------------------------------------------------------------

static func _strap(c: _Ctx, right: bool, low: bool) -> void:
	var start: int = c.cw - 1
	var mask: Dictionary = {}
	for cell: Vector2i in _spear_cells(_strap_len(c), c.b):
		var y: int = c.bot - cell.y if low else c.top + cell.y
		mask[Vector2i(_mx(c, start + cell.x, right), y)] = true
	_solid(c, mask, c.strap)
	var ry: int = c.bot - c.b / 2 if low else c.top + c.b / 2
	var rx: int = _mx(c, start + 3, right)
	_put(c, rx, ry, c.strap[4])
	_put(c, rx + (1 if not right else -1), ry, c.strap[1])


# Cabezal lateral: punta de lanza con pétalos (más grande en `primary`) y abrazadera.
static func _cap(c: _Ctx, right: bool) -> void:
	var cw: int = c.cw
	var yt: int = c.top - 1
	var yb: int = c.bot + 1
	var cy: float = (float(yt) + float(yb)) * 0.5
	var hh: float = (float(yb) - float(yt)) * 0.5 - 1.5
	var arrow: Dictionary = {}
	var collar: Dictionary = {}
	var reach: float = float(cw - 5)
	for y: int in range(yt, yb + 1):
		var x0: int = cw - 3
		var x1: int = cw - 1
		if y == yt or y == yb:
			x0 -= 1
			x1 += 1
		for x: int in range(x0, x1 + 1):
			collar[Vector2i(_mx(c, x, right), y)] = true
		var d: float = absf(float(y) - cy) / hh
		if d < 1.0:
			var xl: int = 1 + roundi((reach - 1.0) * pow(d, 0.8))
			for x: int in range(xl, cw - 3):
				arrow[Vector2i(_mx(c, x, right), y)] = true
	if c.primary:
		# Pétalos de flor de lis que se enroscan hacia fuera
		for k: int in range(2):
			var py: int = yt + 1 if k == 0 else yb - 1
			var sy: int = 1 if k == 0 else -1
			for x: int in range(cw - 7, cw - 3):
				arrow[Vector2i(_mx(c, x, right), py)] = true
			arrow[Vector2i(_mx(c, cw - 8, right), py + sy)] = true
			arrow[Vector2i(_mx(c, cw - 7, right), py + sy)] = true
	_solid(c, arrow, c.arrow)
	_solid(c, collar, c.collar)
	var mx: int = _mx(c, cw - 2, right)
	for ry: int in [yt + 2, yb - 3]:
		_put(c, mx, ry, c.trim[4])
		_put(c, mx, ry + 1, c.trim[1])


# Lo que lleva la punta de lanza en el centro: piloto, remache u ojo.
static func _cap_extra(c: _Ctx, right: bool, what: String) -> void:
	var cy: int = (c.top + c.bot) / 2
	var n: int = 3 if (c.primary and what != "rivet") else 2
	if what == "eye":
		n = 3
	var x0: int = 1 + maxi(0, (c.cw - 5 - n) / 2)
	var x: int = c.w - x0 - n if right else x0
	var y: int = cy - n / 2
	match what:
		"pilot":
			_lens(c, x, y, n == 3, c.lit)
		"eye":
			_eye(c, x, y, false)
		_:
			_put(c, x, y, c.arrow[4])
			_put(c, x + 1, y, c.arrow[2])
			_put(c, x, y + 1, c.arrow[1])
			_put(c, x + 1, y + 1, c.arrow[0])


# Piloto de vidrio. Encendido: brillo y un halo que tiñe el metal de alrededor.
static func _lens(c: _Ctx, x: int, y: int, big: bool, on: bool) -> void:
	var n: int = 3 if big else 2
	var t: Array[Color] = c.tesla
	var cols: Array[Color] = [t[2], t[1], t[0]]
	if c.dis:
		cols = [c.iron[3], c.iron[1], c.iron[0]]
	elif on:
		cols = [t[4], t[3], t[2]]
		for j: int in range(-1, n + 1):
			for i: int in range(-1, n + 1):
				if i >= 0 and j >= 0 and i < n and j < n:
					continue
				var px: int = x + i
				var py: int = y + j
				if px >= 0 and py >= 0 and px < c.w and py < c.h:
					var under: Color = c.im.get_pixel(px, py)
					if under.a > 0.5 and under != c.ink:
						_put(c, px, py, under.lerp(t[3], 0.45))
	for j: int in range(n):
		for i: int in range(n):
			var k: int = 1
			if i == 0 and j == 0:
				k = 0
			elif i + j >= n:
				k = 2
			_put(c, x + i, y + j, cols[k])


# Ojo diminuto: 5x3 con párpados, o 3x3 en la punta de lanza.
static func _eye(c: _Ctx, x: int, y: int, wide: bool) -> void:
	var ew: int = 5 if wide else 3
	var mask: Dictionary = {}
	for j: int in range(3):
		for i: int in range(ew):
			if wide and j != 1 and (i == 0 or i == ew - 1):
				continue
			mask[Vector2i(x + i, y + j)] = true
	_outline(c, mask)
	var f: Array[Color] = c.flesh
	for p: Vector2i in mask:
		var i: int = p.x - x
		var j: int = p.y - y
		var col: Color = f[3] if j == 0 else (f[1] if j == 2 else f[2])
		if j == 1 and (not wide or (i > 0 and i < ew - 1)):
			if c.dis:
				col = f[0]
			elif i == ew / 2:
				col = c.tesla[3] if c.lit else INK
			else:
				col = c.bone[4] if i < ew / 2 else c.bone[3]
		_put(c, p.x, p.y, col)


# --- Cacharros ---------------------------------------------------------------

# Bobina de cobre entre dos bridas; encendida, las espiras se ven cian y salta una chispa.
static func _coil(c: _Ctx, x: int, low: bool) -> void:
	var n: int = 9 if c.b < 4 else 11
	var ya: int = c.bot - c.b + 1 if low else c.top - 1
	var yb: int = ya + c.b
	var mask: Dictionary = {}
	for i: int in range(n):
		for y: int in range(ya, yb + 1):
			var flange: bool = i == 0 or i == n - 1
			if not flange and (y == ya or y == yb):
				continue
			mask[Vector2i(x + i, y)] = true
	_outline(c, mask)
	for p: Vector2i in mask:
		var i: int = p.x - x
		var col: Color
		if i == 0 or i == n - 1:
			col = c.iron[4] if p.y == ya else (c.iron[1] if p.y == yb else (c.iron[3] if i == 0 else c.iron[2]))
		else:
			var r: int = p.y - ya
			var base: int = 3 if r == 1 else (1 if r == c.b - 1 else 2)
			var odd: bool = posmod(p.x + p.y, 2) == 1
			col = c.copper[base - 1 if odd else base]
			if c.lit and odd:
				col = c.tesla[3] if r == 1 else c.tesla[2]
		_put(c, p.x, p.y, col)
	if c.lit:
		var sy: int = yb + 1 if low else ya
		_put(c, x - 1, sy, c.tesla[4])
		_put(c, x + n, sy + (1 if not low else -1), c.tesla[3])
		_put(c, x + n / 2, yb + 1 if low else ya - 1, c.tesla[4])


static func _valve(c: _Ctx, x: int, low: bool) -> void:
	var ya: int = c.bot - 3 if low else c.top - 1
	var mask: Dictionary = {}
	for j: int in range(WHEEL.size()):
		for i: int in range(WHEEL[j].length()):
			if WHEEL[j][i] == "#":
				mask[Vector2i(x + i, ya + j)] = true
	_solid(c, mask, c.trim)
	_put(c, x + 2, ya + 2, c.tesla[3] if c.lit else c.trim[4])


# Lámpara suelta en el filete: bisel de hierro con un piloto dentro.
static func _lamp(c: _Ctx, x: int, low: bool) -> void:
	var ya: int = c.bot - 2 if low else c.top - 1
	var mask: Dictionary = {}
	for j: int in range(4):
		for i: int in range(4):
			mask[Vector2i(x + i, ya + j)] = true
	_solid(c, mask, c.iron)
	_lens(c, x + 1, ya + 1, false, c.lit)


# Tubo que cuelga entre abrazaderas: de vidrio con fluido cian, o de carne.
static func _cable(c: _Ctx, xa0: int, xb0: int, low: bool, glass: bool, flip: bool) -> void:
	var xa: int = xa0
	var xb: int = xb0
	if flip:
		xa = c.w - 1 - xb0
		xb = c.w - 1 - xa0
	if xb - xa < 6:
		return
	var base: int = c.bot - 1 if low else c.top
	var clamps: Array[int] = [xa, xb]
	if xb - xa > 26:
		clamps.append((xa + xb) / 2)
	var ys: Dictionary = {}
	for x: int in range(xa, xb + 1):
		var dist: int = 99
		for k: int in clamps:
			dist = mini(dist, absi(x - k))
		ys[x] = base + (1 if dist >= 3 else 0)
	for x: int in range(xa, xb + 1):
		var y: int = ys[x]
		_put(c, x, y - 1, c.ink)
		_put(c, x, y + 2, c.ink)
	for e: int in [xa - 1, xb + 1]:
		var ye: int = base
		_put(c, e, ye, c.ink)
		_put(c, e, ye + 1, c.ink)
	for x: int in range(xa, xb + 1):
		var y: int = ys[x]
		var hi: Color
		var lo: Color
		if glass:
			hi = c.tesla[3] if c.lit else c.tesla[2]
			lo = c.tesla[1] if c.lit else c.tesla[0]
			if posmod(x - xa, 6) == 3:
				hi = c.tesla[4] if c.lit else c.tesla[3]
		else:
			hi = c.flesh[3]
			lo = c.flesh[1]
			if posmod(x - xa, 4) == 0:
				hi = c.flesh[2]
				lo = c.flesh[0]
			elif c.lit and posmod(x - xa, 4) == 2:
				hi = c.flesh[4]
		_put(c, x, y, hi)
		_put(c, x, y + 1, lo)
	for k: int in clamps:
		var y: int = ys[k]
		_put(c, k, y - 1, c.trim[4])
		_put(c, k, y, c.trim[3])
		_put(c, k, y + 1, c.trim[2])
		_put(c, k, y + 2, c.trim[1])


# --- Baba --------------------------------------------------------------------

# Rellena con el sombreado del logotipo: canto superior muy claro, izquierdo claro, bajos oscuros.
static func _goo_fill(c: _Ctx, mask: Dictionary) -> void:
	_outline(c, mask)
	var g: Array[Color] = c.goo
	for p: Vector2i in mask:
		var col: Color = g[2]
		if not mask.has(p + Vector2i.UP):
			col = g[4]
		elif not mask.has(p + Vector2i.LEFT):
			col = g[3]
		elif not mask.has(p + Vector2i.DOWN) or not mask.has(p + Vector2i.RIGHT):
			col = g[1]
		_put(c, p.x, p.y, col)


# Pegote encima del filete superior, abombado, con una lengüeta que asoma hacia dentro.
static func _goo_top(c: _Ctx, x0: int, x1: int, seed_val: int) -> void:
	var mask: Dictionary = {}
	var n: int = x1 - x0 + 1
	for x: int in range(x0, x1 + 1):
		var au: float = absf((float(x - x0) + 0.5) / float(n) * 2.0 - 1.0)
		var ya: int = c.top - 1 if au < 0.62 else c.top
		var yb: int = c.top + c.b - 1 - (1 if au > 0.76 else 0)
		for y: int in range(ya, yb + 1):
			mask[Vector2i(x, y)] = true
	var sx: int = x0 + 2 + posmod(seed_val * 5 + x0, maxi(1, n - 5))
	mask[Vector2i(sx, c.top + c.b)] = true
	mask[Vector2i(sx + 1, c.top + c.b)] = true
	_goo_fill(c, mask)
	# Brillo húmedo
	_put(c, x0 + 3, c.top, c.goo[4])
	_put(c, x0 + 4, c.top, Color("#f2fff7") if not c.dis else c.goo[4])


# Pegote que rebosa por el filete inferior y chorrea hasta el canto de la textura.
static func _goo_bottom(c: _Ctx, x0: int, x1: int, drips: PackedInt32Array) -> void:
	var mask: Dictionary = {}
	var n: int = x1 - x0 + 1
	for x: int in range(x0, x1 + 1):
		var au: float = absf((float(x - x0) + 0.5) / float(n) * 2.0 - 1.0)
		var ya: int = c.bot - c.b + 1 + (1 if au > 0.7 else 0)
		var yb: int = c.bot + 1 if au < 0.72 else c.bot
		for y: int in range(ya, yb + 1):
			mask[Vector2i(x, y)] = true
	for d: int in drips:
		for y: int in range(c.bot, c.h):
			for dx: int in range(-1, 2):
				mask[Vector2i(d + dx, y)] = true
	_goo_fill(c, mask)
	_put(c, x0 + 2, c.bot - c.b + 2, c.goo[4])


# Baba que se ha subido a un cabezal y le baja por la abrazadera.
static func _goo_cap(c: _Ctx, right: bool) -> void:
	var cw: int = c.cw
	var yt: int = c.top - 1
	var mask: Dictionary = {}
	var rows: Array[Vector2i] = [Vector2i(cw - 4, cw + 1), Vector2i(cw - 5, cw + 2), Vector2i(cw - 4, cw), Vector2i(cw - 3, cw - 1)]
	for j: int in range(rows.size()):
		for x: int in range(rows[j].x, rows[j].y + 1):
			mask[Vector2i(_mx(c, x, right), yt + j)] = true
	var run: int = maxi(3, (c.bot - c.top) / 3)
	for j: int in range(run):
		mask[Vector2i(_mx(c, cw - 3, right), yt + 4 + j)] = true
		mask[Vector2i(_mx(c, cw - 2, right), yt + 4 + j)] = true
	for x: int in range(cw - 4, cw):
		mask[Vector2i(_mx(c, x, right), yt + 4 + run)] = true
	_goo_fill(c, mask)


# --- Placa -------------------------------------------------------------------

static func _paint_plate(c: _Ctx, variant: int) -> void:
	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = hash("placa:%d:%d:%d" % [variant, c.w, c.h])
	var flip: bool = posmod(variant, 2) == 1
	var kind: int = posmod(variant / 2, 3)
	_body(c)
	var arm: int = clampi(mini(c.w, c.h) / 3, 7, 18)

	# Remaches del filete
	var ry: int = c.top + maxi(1, c.b - 3)
	var rb: int = c.bot - (ry - c.top) - 1
	var x: int = c.left + arm + 8
	while x < c.right - arm - 8:
		_rivet(c, x, ry)
		_rivet(c, x, rb)
		x += 22
	var y: int = c.top + arm + 8
	while y < c.bot - arm - 8:
		_rivet(c, c.left + maxi(1, c.b - 3), y)
		_rivet(c, c.right - maxi(1, c.b - 3) - 1, y)
		y += 22

	for k: int in range(4):
		_bracket(c, k % 2 == 1, k >= 2, arm)

	var s0: int = c.left + arm + 3
	var s1: int = c.right - arm - 3
	var coil_w: int = 9 if c.b < 4 else 11
	match kind:
		0:
			var kx: int = _gx(c, 0.62, coil_w, s0, s1, false)
			_cable(c, _gx(c, 0.30, 1, s0, s1, false), kx - 1, true, true, flip)
			_coil(c, _flip_x(c, kx, coil_w, flip), true)
			_lamp(c, _gx(c, 0.80, 4, s0, s1, flip), false)
		1:
			_coil(c, _gx(c, 0.26, coil_w, s0, s1, flip), false)
			_cable(c, _gx(c, 0.45, 1, s0, s1, false), _gx(c, 0.75, 1, s0, s1, false), true, false, flip)
			_eye(c, _gx(c, 0.70, 5, s0, s1, flip), c.top, true)
		_:
			_valve(c, _gx(c, 0.20, 5, s0, s1, flip), true)
			var lx: int = _gx(c, 0.80, 4, s0, s1, false)
			_cable(c, _gx(c, 0.55, 1, s0, s1, false), lx - 2, false, true, flip)
			_lamp(c, _flip_x(c, lx, 4, flip), false)

	# Baba: más pegotes cuanto más ancha
	var n_top: int = clampi(c.w / 110, 1, 3)
	for i: int in range(n_top):
		var hw: int = rng.randi_range(5, 8)
		var f: float = (float(i) + 0.5 + rng.randf_range(-0.2, 0.2)) / float(n_top)
		var cx: int = clampi(roundi(f * float(c.w)), c.left + arm + hw + 2, c.right - arm - hw - 2)
		_goo_top(c, cx - hw, cx + hw, variant + i)
	var n_bot: int = clampi(c.w / 130, 1, 3)
	for i: int in range(n_bot):
		var hw: int = rng.randi_range(5, 7)
		var f: float = (float(i) + 0.5 + rng.randf_range(-0.25, 0.25)) / float(n_bot)
		var cx: int = clampi(roundi(f * float(c.w)), c.left + arm + hw + 2, c.right - arm - hw - 2)
		_goo_bottom(c, cx - hw, cx + hw, PackedInt32Array([cx + rng.randi_range(-2, 2)]))


static func _rivet(c: _Ctx, x: int, y: int) -> void:
	_put(c, x, y, c.trim[4])
	_put(c, x + 1, y, c.trim[2])
	_put(c, x, y + 1, c.trim[2])
	_put(c, x + 1, y + 1, c.trim[0])


# Esquinero de latón: dos flejes acabados en lanza y un tachón en la esquina.
static func _bracket(c: _Ctx, right: bool, low: bool, arm: int) -> void:
	var t: int = c.b
	var vlen: int = mini(arm, (c.bot - c.top) / 2 - 2)
	var mask: Dictionary = {}
	for cell: Vector2i in _spear_cells(arm, t):
		mask[_corner_pt(c, c.left + cell.x, c.top + cell.y, right, low)] = true
	for cell: Vector2i in _spear_cells(vlen, t):
		mask[_corner_pt(c, c.left + cell.y, c.top + cell.x, right, low)] = true
	_solid(c, mask, c.trim)
	var boss: Dictionary = {}
	for j: int in range(t + 1):
		for i: int in range(t + 1):
			boss[_corner_pt(c, c.left + i, c.top + j, right, low)] = true
	_solid(c, boss, c.iron)
	var p: Vector2i = _corner_pt(c, c.left + t / 2, c.top + t / 2, right, low)
	var q: Vector2i = p - Vector2i(1 if right else 0, 1 if low else 0)
	_rivet(c, q.x, q.y)


static func _corner_pt(c: _Ctx, x: int, y: int, right: bool, low: bool) -> Vector2i:
	return Vector2i(c.w - 1 - x if right else x, c.top + c.bot - y if low else y)
