class_name RouletteArt
extends RefCounted
## Pixel art de la mesa de ruleta: cuenco, rotor, torreta, bola, tapete y fichas. Lo grande se pinta
## una sola vez en otro hilo (`warm`); el rotor gira con `roulette_wheel.gdshader`, sin repintar nada.

const SHADER: Shader = preload("res://src/render/roulette_wheel.gdshader")

# --- Rueda: medidas en píxeles del juego, con el radio medido en horizontal ---
const BOWL := Vector2i(206, 150)
const CENTER := Vector2(103.0, 66.0)
const SQUASH: float = 0.62
const R_RIM: float = 102.0
const R_LIP: float = 96.0
## Por donde corre la bola.
const R_TRACK: float = 91.0
const R_ROTOR: float = 81.0
const R_NUMBERS: float = 70.5
const R_POCKET: float = 53.5
const R_CONE: float = 44.0
const ROTOR := Vector2(162.0, 102.0)
## Lo que se hunde el rotor respecto al borde del cuenco.
const SINK: float = 6.0
const DEFLECTORS: int = 8
const STEP: float = TAU / 37.0
const STRIP_POCKET: int = 16

# --- Tapete ---
const TABLE := Vector2i(342, 126)
const CELL := Vector2i(24, 26)
const ZERO := Rect2i(3, 3, 24, 78)
const GRID := Rect2i(27, 3, 288, 78)
const COLUMNS := Rect2i(315, 3, 24, 78)
## Franja bajo los números: ahí van las calles y las seisenas.
const LANE_H: int = 6
const DOZENS := Rect2i(27, 87, 288, 18)
const EVENS := Rect2i(27, 105, 288, 18)

const INK := Color("#14121d")
const BRASS: Array[Color] = [Color("#6b4a1b"), Color("#c2923a"), Color("#f4d069"), Color("#fff3b8")]
const WOOD: Array[Color] = [Color("#331a16"), Color("#5c3022"), Color("#86492c"), Color("#b06c3d")]
const IRON: Array[Color] = [Color("#232838"), Color("#3d4559"), Color("#66718a"), Color("#a3b0c4")]
const GOO: Array[Color] = [Color("#0e3a33"), Color("#1b8f6b"), Color("#3fd68a"), Color("#c4ffd9")]
const CYAN := Color("#42f5e6")
const FELT := Color("#12403c")
const LINE := Color("#c9b27a")
const POCKET: Dictionary = {"red": Color("#b3263c"), "black": Color("#211d30"), "zero": Color("#1f9a57")}
## Hueso, sangre, vacío y latón: una por ficha de Casino.chip.
const CHIPS: Array[Color] = [Color("#d9cdb0"), Color("#c23a4a"), Color("#7d4bc4"), Color("#d9a440")]
const CHIP := Vector2i(17, 13)

const GLYPHS: Dictionary = {
	"0": "111101101101111", "1": "010110010010111", "2": "111001111100111", "3": "111001011001111", "4": "101101111001001",
	"5": "111100111001111", "6": "111100111101111", "7": "111001010010010", "8": "111101111101111", "9": "111101111001111",
	"k": "100101110101101",
}
const BIG: Dictionary = {
	"0": "01110110111101111011110111101101110",
	"1": "00110011100011000110001100011001111",
	"2": "01110110110001100110011001100011111",
	"3": "11110000110001101110000110001111110",
	"4": "00011001110101111011111110001100011",
	"5": "11111110001111000011000111101101110",
	"6": "01110110001100011110110111101101110",
	"7": "11111000110011000110011000110001100",
	"8": "01110110111101101110110111101101110",
	"9": "01110110111101101111000110001101110",
}
const TAGS_MAX: int = 160

static var _textures: Dictionary = {}
static var _tags: Dictionary = {}
static var _made: Dictionary = {}
static var _lock: Mutex = Mutex.new()
static var _task: int = -1


## Pide las piezas grandes a otro hilo. Se puede llamar las veces que sea.
static func warm() -> void:
	if _task != -1 or _textures.has("bowl"):
		return
	_task = WorkerThreadPool.add_task(_bake, false, "Arte de la ruleta")


## Ya se puede dibujar sin esperar.
static func is_ready() -> bool:
	return _textures.has("bowl") or (_task != -1 and WorkerThreadPool.is_task_completed(_task))


## Espera al hilo: cerrar el juego con él en marcha lo haría caer.
static func finish() -> void:
	if _task != -1:
		WorkerThreadPool.wait_for_task_completion(_task)
		_task = -1


## "bowl", "strip", "table" o "turret".
static func texture(id: String) -> Texture2D:
	if not _textures.has(id):
		warm()
		finish()
		for key: String in _made:
			_textures[key] = ImageTexture.create_from_image(_made[key] as Image)
	return _textures[id] as Texture2D


## La imagen original, para las pruebas.
static func image(id: String) -> Image:
	texture(id)
	return _made[id] as Image


static func _bake() -> void:
	var out: Dictionary = {"bowl": _bowl(), "strip": _strip(), "table": _table(), "turret": _turret()}
	_lock.lock()
	_made = out
	_lock.unlock()


# --- Perspectiva ---------------------------------------------------------------------

## Cuánto baja en pantalla lo que está a ese radio: el cuenco se hunde hacia el rotor.
static func sink(r: float) -> float:
	return SINK * clampf((R_LIP - r) / (R_LIP - R_ROTOR), 0.0, 1.0)


## Punto de la rueda (ángulo de pantalla y radio) en píxeles del cuenco.
static func project(angle: float, r: float) -> Vector2:
	return CENTER + Vector2(cos(angle) * r, sin(angle) * r * SQUASH + sink(r))


# --- Piezas pequeñas -----------------------------------------------------------------

## Cifras blancas de 3x5 para teñir al dibujar.
static func tag(text: String) -> Texture2D:
	if not _tags.has(text):
		if _tags.size() >= TAGS_MAX:
			_tags.clear()
		var img: Image = PixelBrush.canvas(maxi(1, text.length() * 4 - 1), 5)
		for i: int in range(text.length()):
			_glyph(img, str(GLYPHS.get(text[i], "")), 3, i * 4, 0, Color.WHITE)
		_tags[text] = ImageTexture.create_from_image(img)
	return _tags[text] as Texture2D


static func _glyph(img: Image, bits: String, wide: int, x: int, y: int, c: Color) -> void:
	for i: int in range(bits.length()):
		if bits[i] == "1":
			PixelBrush.px(img, x + i % wide, y + i / wide, c)


static func _big(img: Image, text: String, cx: int, cy: int, c: Color) -> void:
	var x: int = cx - (text.length() * 6 - 1) / 2
	for i: int in range(text.length()):
		_glyph(img, str(BIG[text[i]]), 5, x + i * 6 + 1, cy - 2, c.darkened(0.75))
		_glyph(img, str(BIG[text[i]]), 5, x + i * 6, cy - 3, c)


## El número en grande, sobre su color.
static func plaque(n: int) -> Texture2D:
	var key: String = "plaque%d" % n
	if not _textures.has(key):
		var small: Image = PixelBrush.canvas(16, 16)
		var base: Color = POCKET[Roulette.color_of(n)]
		PixelBrush.rect(small, 0, 0, 16, 16, BRASS[1])
		PixelBrush.rect(small, 0, 0, 16, 1, BRASS[2])
		PixelBrush.rect(small, 0, 15, 16, 1, BRASS[0])
		PixelBrush.rect(small, 1, 1, 14, 14, base.darkened(0.35))
		PixelBrush.rect(small, 1, 2, 14, 13, base)
		PixelBrush.rect(small, 1, 2, 14, 1, base.lightened(0.18))
		_big(small, str(n), 8, 8, Color("#fff6dc"))
		small.resize(32, 32, Image.INTERPOLATE_NEAREST)
		_textures[key] = ImageTexture.create_from_image(small)
	return _textures[key] as Texture2D


static func chip(index: int) -> Texture2D:
	var i: int = clampi(index, 0, CHIPS.size() - 1)
	var key: String = "chip%d" % i
	if not _textures.has(key):
		var img: Image = PixelBrush.canvas(CHIP.x, CHIP.y)
		var r: Array[Color] = PixelBrush.ramp(CHIPS[i])
		PixelBrush.disc(img, 8.5, 7.5, 7.4, 4.4, r[0])
		PixelBrush.rect(img, 1, 6, 15, 2, r[0])
		PixelBrush.disc(img, 8.5, 5.5, 7.4, 4.4, r[1])
		# Muescas claras del canto y centro hundido
		for x: int in [2, 7, 8, 13]:
			PixelBrush.rect(img, x, 10 if x in [7, 8] else 8, 2 if x in [2, 13] else 1, 2, r[3])
			PixelBrush.rect(img, x, 1 if x in [7, 8] else 3, 2 if x in [2, 13] else 1, 1, r[3])
		PixelBrush.disc(img, 8.5, 5.5, 5.0, 2.8, r[2])
		PixelBrush.disc(img, 8.5, 5.8, 4.2, 2.2, r[1])
		PixelBrush.outline(img, INK)
		_textures[key] = ImageTexture.create_from_image(img)
	return _textures[key] as Texture2D


static func ball() -> Texture2D:
	if not _textures.has("ball"):
		var img: Image = PixelBrush.canvas(7, 7)
		PixelBrush.blob(img, 3.5, 3.5, 2.6, 2.6, [Color("#9a93b8"), Color("#e6e2ee"), Color("#ffffff"), Color("#ffffff")])
		PixelBrush.outline(img, INK)
		_textures["ball"] = ImageTexture.create_from_image(img)
	return _textures["ball"] as Texture2D


# --- Cuenco --------------------------------------------------------------------------

static func _bowl() -> Image:
	var img: Image = PixelBrush.canvas(BOWL.x, BOWL.y)
	var wall: int = 14
	# Costado del mueble: madera con un aro de latón
	for x: int in range(BOWL.x):
		var u: float = (float(x) + 0.5 - CENTER.x) / R_RIM
		if absf(u) >= 1.0:
			continue
		var y0: int = roundi(CENTER.y + sqrt(1.0 - u * u) * R_RIM * SQUASH)
		var tone: int = 2 if u < -0.35 else (1 if u < 0.55 else 0)
		for d: int in range(wall):
			var c: Color = WOOD[tone]
			if d >= 5 and d <= 7:
				c = BRASS[[2, 1, 0][d - 5]] if tone > 0 else BRASS[0]
			elif d < 2:
				c = WOOD[0]
			elif d >= wall - 2:
				c = WOOD[0].darkened(0.3)
			elif (x * 7 + d * 3) % 23 == 0:
				c = c.darkened(0.2)
			PixelBrush.px(img, x, y0 + d, c)
	# Remaches de hierro en el aro
	for i: int in range(9):
		var a: float = PI * (float(i) + 0.5) / 9.0
		var at := Vector2i(roundi(CENTER.x + cos(a) * R_RIM), roundi(CENTER.y + sin(a) * R_RIM * SQUASH) + 5)
		PixelBrush.rect(img, at.x - 1, at.y, 3, 3, IRON[1])
		PixelBrush.px(img, at.x - 1, at.y, IRON[3])
	# Cuenco visto desde arriba y de frente
	for y: int in range(BOWL.y):
		for x: int in range(BOWL.x):
			var dx: float = float(x) + 0.5 - CENTER.x
			var dy: float = float(y) + 0.5 - CENTER.y
			var r: float = Vector2(dx, dy / SQUASH).length()
			if r > R_RIM + 12.0:
				continue
			for k: int in range(3):
				r = Vector2(dx, (dy - sink(r)) / SQUASH).length()
			if r > R_RIM:
				continue
			var dir := Vector2(dx, dy / SQUASH).normalized()
			var lit: float = dir.dot(Vector2(-0.55, -0.835)) # 1 = hacia la lámpara
			img.set_pixel(x, y, _bowl_color(r, lit, atan2(dir.y, dir.x)))
	for i: int in range(DEFLECTORS):
		var at: Vector2 = project(TAU * (float(i) + 0.5) / float(DEFLECTORS), 86.5).round()
		var tall: bool = i % 2 == 0
		for d: int in range(-3, 4):
			var half: int = 3 - absi(d)
			if tall:
				PixelBrush.rect(img, int(at.x) - half / 2, int(at.y) + d, 1 + half / 2 * 2, 1, BRASS[2] if d < 0 else BRASS[0])
			else:
				PixelBrush.rect(img, int(at.x) + d, int(at.y) - half / 2, 1, 1 + half / 2 * 2, BRASS[2] if d < 0 else BRASS[0])
		PixelBrush.px(img, int(at.x), int(at.y), BRASS[3])
	_vial(img, 103, 131)
	_drips(img)
	PixelBrush.outline(img, INK)
	return img


static func _bowl_color(r: float, lit: float, angle: float) -> Color:
	if r > R_LIP + 2.0: # borde de madera, convexo
		var grain: float = 0.10 * sin(angle * 61.0 + r * 1.7)
		var k: float = lit * 0.75 + grain + (0.35 if r < R_RIM - 1.5 else -0.35)
		return WOOD[3] if k > 0.72 else (WOOD[2] if k > 0.05 else (WOOD[1] if k > -0.6 else WOOD[0]))
	if r > R_LIP:
		return BRASS[3] if lit > 0.72 else (BRASS[2] if lit > -0.1 else (BRASS[1] if lit > -0.7 else BRASS[0]))
	if r > R_ROTOR + 1.0: # la pared cóncava brilla en el lado contrario
		var k: float = -lit * 0.8 + (0.25 if absf(r - R_TRACK) < 1.0 else 0.0) - (0.45 if r > R_LIP - 2.0 else 0.0)
		return WOOD[2].lerp(BRASS[1], 0.25) if k > 0.72 else (WOOD[1].lightened(0.06) if k > 0.2 else (WOOD[1] if k > -0.35 else WOOD[0]))
	return INK


## Tubo de vidrio con un arco dentro: el toque Tesla del frontal.
static func _vial(img: Image, cx: int, y: int) -> void:
	PixelBrush.rect(img, cx - 15, y, 30, 8, BRASS[0])
	PixelBrush.rect(img, cx - 15, y, 30, 1, BRASS[2])
	PixelBrush.rect(img, cx - 12, y + 1, 24, 6, Color("#07131a"))
	PixelBrush.rect(img, cx - 12, y + 2, 24, 1, Color("#17404a"))
	var zig: Array[int] = [4, 3, 4, 5, 4, 3, 3, 4, 5, 5, 4, 3]
	for i: int in range(zig.size()):
		PixelBrush.rect(img, cx - 12 + i * 2, y + zig[i], 2, 1, CYAN)
	PixelBrush.rect(img, cx - 15, y + 1, 3, 6, BRASS[1])
	PixelBrush.rect(img, cx + 12, y + 1, 3, 6, BRASS[1])


## Glorp que rebosó por la izquierda y ya nadie limpia.
static func _drips(img: Image) -> void:
	for i: int in range(17):
		var x: int = 20 + i * 2
		var u: float = (float(x) + 1.0 - CENTER.x) / R_RIM
		var y: int = roundi(CENTER.y + sqrt(maxf(0.0, 1.0 - u * u)) * R_RIM * SQUASH) - 3
		var drop: int = [4, 6, 9, 14, 10, 6, 5, 8, 12, 16, 17, 12, 7, 5, 9, 7, 4][i]
		PixelBrush.rect(img, x, y, 2, drop, GOO[1])
		PixelBrush.rect(img, x, y, 2, 2, GOO[2])
		PixelBrush.rect(img, x, y + drop - 1, 2, 1, GOO[0])
		if drop > 11:
			PixelBrush.rect(img, x, y + drop - 5, 1, 3, GOO[3])


# --- Rotor desenrollado: x = ángulo, y = radio ----------------------------------------

static func _strip() -> Image:
	var wide: int = Roulette.POCKETS * STRIP_POCKET
	var img: Image = PixelBrush.canvas(wide, int(R_ROTOR))
	for x: int in range(wide):
		# El centro de la primera casilla queda en el ángulo cero
		var shifted: int = x + STRIP_POCKET / 2
		var local: int = shifted % STRIP_POCKET
		var base: Color = POCKET[Roulette.color_of(Roulette.WHEEL[(shifted / STRIP_POCKET) % Roulette.POCKETS])]
		var fin: bool = local == 0 or local == STRIP_POCKET - 1
		var gore: float = fposmod(float(x) / float(wide) * 8.0, 1.0)
		for r: int in range(int(R_ROTOR)):
			var c: Color
			if r >= 79:
				c = BRASS[1] if r == 79 else BRASS[2]
			elif r >= 62:
				c = BRASS[1] if fin else (base.lightened(0.10) if r > 76 else (base.darkened(0.18) if r < 64 else base))
			elif r >= 61:
				c = BRASS[2]
			elif r >= 46: # casillas: hundidas, con tabique de latón
				c = (BRASS[2] if local == 0 else BRASS[0]) if fin else base.darkened(0.62 if r > 57 else (0.48 if r > 50 else 0.34))
			elif r >= 44:
				c = BRASS[2] if r == 45 else BRASS[0]
			elif r < 13:
				c = BRASS[1] if r < 11 else BRASS[0]
			else:
				c = WOOD[2] if r % 9 != 0 else WOOD[1]
				if gore < 0.035 or gore > 0.965:
					c = BRASS[1]
				elif r == 40 or r == 41:
					c = BRASS[0]
			img.set_pixel(x, r, c)
	return img


## Torreta de latón del centro, con su punta de bobina.
static func _turret() -> Image:
	var img: Image = PixelBrush.canvas(26, 34)
	PixelBrush.blob(img, 13.0, 27.0, 11.5, 6.0, BRASS)
	PixelBrush.blob(img, 13.0, 24.0, 8.0, 4.4, BRASS)
	PixelBrush.rect(img, 10, 13, 6, 11, BRASS[1])
	PixelBrush.rect(img, 10, 13, 2, 11, BRASS[2])
	PixelBrush.rect(img, 15, 13, 1, 11, BRASS[0])
	for y: int in [14, 17, 20]:
		PixelBrush.rect(img, 9, y, 8, 1, IRON[2])
		PixelBrush.rect(img, 9, y + 1, 8, 1, IRON[0])
	PixelBrush.blob(img, 13.0, 9.0, 5.2, 4.6, BRASS)
	PixelBrush.rect(img, 12, 2, 2, 4, IRON[3])
	PixelBrush.rect(img, 11, 1, 4, 2, CYAN)
	PixelBrush.outline(img, INK)
	return img


# --- Tapete ---------------------------------------------------------------------------

static func cell_rect(n: int) -> Rect2i:
	if n == 0:
		return ZERO
	var col: int = (n - 1) / 3
	return Rect2i(GRID.position + Vector2i(col, 2 - (n - 1) % 3) * CELL, CELL)


static func _table() -> Image:
	var img: Image = PixelBrush.canvas(TABLE.x, TABLE.y)
	# Fieltro con pelusa
	for y: int in range(TABLE.y):
		for x: int in range(TABLE.x):
			var h: int = (x * 374761393 + y * 668265263) & 0x7fffffff
			h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
			img.set_pixel(x, y, FELT.lightened(0.05) if h % 11 == 0 else (FELT.darkened(0.12) if h % 7 == 0 else FELT))
	# Marco de madera y latón
	for side: Rect2i in [Rect2i(0, 0, TABLE.x, 3), Rect2i(0, TABLE.y - 3, TABLE.x, 3), Rect2i(0, 0, 3, TABLE.y), Rect2i(TABLE.x - 3, 0, 3, TABLE.y)]:
		img.fill_rect(side, WOOD[1])
	PixelBrush.rect(img, 0, 0, TABLE.x, 1, WOOD[3])
	PixelBrush.rect(img, 0, TABLE.y - 1, TABLE.x, 1, WOOD[0])
	for n: int in range(Roulette.POCKETS):
		var r: Rect2i = cell_rect(n)
		var base: Color = POCKET[Roulette.color_of(n)]
		_cell(img, r, base.lerp(FELT, 0.12))
		# El cero va arriba: así su ficha, en el centro, no lo tapa
		_big(img, str(n), r.get_center().x, r.get_center().y if n > 0 else r.position.y + 14, Color("#fff6dc"))
	for i: int in range(3):
		_cell(img, Rect2i(COLUMNS.position + Vector2i(0, i * CELL.y), CELL), FELT.darkened(0.15))
		_cell(img, Rect2i(DOZENS.position + Vector2i(i * 96, 0), Vector2i(96, 18)), FELT.darkened(0.15))
	for i: int in range(6):
		var r := Rect2i(EVENS.position + Vector2i(i * 48, 0), Vector2i(48, 18))
		_cell(img, r, FELT.darkened(0.15) if i not in [2, 3] else (POCKET["red" if i == 2 else "black"] as Color).lerp(FELT, 0.12))
	# Carril de las calles: puntos de latón donde caen las fichas
	for i: int in range(23):
		PixelBrush.rect(img, GRID.position.x + 11 + i * 12, GRID.end.y + 2, 2, 2, BRASS[1] if i % 2 == 0 else BRASS[0])
	for corner: Vector2i in [Vector2i(4, 84), Vector2i(4, 118), Vector2i(334, 84), Vector2i(334, 118)]:
		PixelBrush.rect(img, corner.x, corner.y, 4, 4, IRON[1])
		PixelBrush.rect(img, corner.x, corner.y, 2, 2, IRON[3])
	return img


static func _cell(img: Image, r: Rect2i, c: Color) -> void:
	PixelBrush.rect(img, r.position.x, r.position.y, r.size.x, r.size.y, LINE)
	var inner: Rect2i = r.grow(-1)
	PixelBrush.rect(img, inner.position.x, inner.position.y, inner.size.x, inner.size.y, c)
	PixelBrush.rect(img, inner.position.x, inner.position.y, inner.size.x, 1, c.lightened(0.14))
	PixelBrush.rect(img, inner.position.x, inner.end.y - 1, inner.size.x, 1, c.darkened(0.22))
