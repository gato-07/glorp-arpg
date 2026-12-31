class_name CardArt
extends RefCounted
## Pixel art de la mesa de blackjack: baraja propia (ojo, tornillo, diente y frasco), dorso, fichas,
## zapato y tapete. Carta = 0..51: palo = carta / 13, valor = carta % 13 (0 = as, 10-12 = figuras).

const SIZE := Vector2i(34, 48)
const CHIP := Vector2i(22, 16)
## Lo que sube cada ficha de una pila.
const CHIP_STEP: int = 4
const TABLE := Vector2i(554, 234)
## Fila donde empieza la mesa: por encima, la pared y Bibb.
const EDGE: int = 72
const SHOE := Vector2i(50, 42)

const SUITS: Array[String] = ["eye", "screw", "tooth", "flask"]
const SUIT_NAMES: Array[String] = ["ojos", "tornillos", "dientes", "frascos"]
const TINTS: Array[Color] = [Color("#6b2fa8"), Color("#2c4c72"), Color("#b3263a"), Color("#17764f")]
const PAPER: Array[Color] = [Color("#b9a582"), Color("#e2d3ae"), Color("#f7eed8"), Color("#fffaf0")]
const CHIPS: Array[Color] = [Color("#8d99aa"), Color("#2f9a62"), Color("#c23a4a"), Color("#8a4fd0")]
const INK := Color("#14121d")
const BRASS: Array[Color] = [Color("#6b4a1b"), Color("#c2923a"), Color("#f4d069"), Color("#fff3b8")]
const WOOD: Array[Color] = [Color("#2c1a12"), Color("#4f301d"), Color("#6b4428"), Color("#966339")]
const FELT: Array[Color] = [Color("#0d3530"), Color("#124639"), Color("#175443"), Color("#1d6350")]

const RANKS: Array = [
	["..###..", ".#####.", "##...##", "##...##", "#######", "#######", "##...##", "##...##", "##...##"],
	[".#####.", "##...##", ".....##", "....##.", "...##..", "..##...", ".##....", "##.....", "#######"],
	[".#####.", "##...##", ".....##", ".....##", "..####.", ".....##", ".....##", "##...##", ".#####."],
	["....##.", "...###.", "..####.", ".##.##.", "##..##.", "#######", "....##.", "....##.", "....##."],
	["#######", "##.....", "##.....", "######.", ".....##", ".....##", ".....##", "##...##", ".#####."],
	["..####.", ".##....", "##.....", "######.", "##...##", "##...##", "##...##", "##...##", ".#####."],
	["#######", ".....##", "....##.", "....##.", "...##..", "...##..", "..##...", "..##...", "..##..."],
	[".#####.", "##...##", "##...##", "##...##", ".#####.", "##...##", "##...##", "##...##", ".#####."],
	[".#####.", "##...##", "##...##", "##...##", ".######", ".....##", ".....##", "....##.", ".####.."],
	[".#..###.", "##.##.##", ".#.##.##", ".#.##.##", ".#.##.##", ".#.##.##", ".#.##.##", ".#.##.##", "###.###."],
	["...####", "....##.", "....##.", "....##.", "....##.", "....##.", "##..##.", "##..##.", ".####.."],
	[".#####.", "##...##", "##...##", "##...##", "##...##", "##.####", "##..###", ".######", ".....##"],
	["##...##", "##..##.", "##.##..", "####...", "####...", "##.##..", "##..##.", "##...##", "##...##"],
]
const MINI: Array = [
	["..###..", ".##.##.", "##...##", "#..#..#", "##...##", ".##.##.", "..###.."],
	["#######", "#######", "..###..", "..####.", ".####..", "..###..", "...#..."],
	[".##.##.", "#######", "#######", ".#####.", ".##.##.", ".##.##.", ".#...#."],
	["..###..", "...#...", "..###..", ".#####.", "#######", "#######", ".#####."],
]

static var _cache: Dictionary = {}


static func _tex(key: String, build: Callable) -> Texture2D:
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(build.call() as Image)
	return _cache[key] as Texture2D


static func card(id: int) -> Texture2D:
	var c: int = posmod(id, 52)
	return _tex("card:%d" % c, build_card.bind(c))


static func back() -> Texture2D:
	return _tex("back", build_back)


static func chip(index: int) -> Texture2D:
	var i: int = clampi(index, 0, CHIPS.size() - 1)
	return _tex("chip:%d" % i, _chip.bind(i))


static func table() -> Texture2D:
	return _tex("table", _table)


static func shoe() -> Texture2D:
	return _tex("shoe", _shoe)


static func _glyph(img: Image, rows: Array, x: int, y: int, c: Color) -> void:
	for j: int in range(rows.size()):
		for i: int in range((rows[j] as String).length()):
			if rows[j][i] == "#":
				PixelBrush.px(img, x + i, y + j, c)


## Papel con las puntas romas y el canto en sombra.
static func _sheet(fill: Color) -> Image:
	var img: Image = PixelBrush.canvas(SIZE.x, SIZE.y)
	PixelBrush.rect(img, 1, 0, SIZE.x - 2, SIZE.y, INK)
	PixelBrush.rect(img, 0, 1, SIZE.x, SIZE.y - 2, INK)
	PixelBrush.rect(img, 1, 1, SIZE.x - 2, SIZE.y - 2, fill)
	return img


static func build_card(id: int) -> Image:
	var suit: int = id / 13
	var rank: int = id % 13
	var tint: Color = TINTS[suit]
	var img: Image = _sheet(PAPER[2])
	PixelBrush.rect(img, 1, 1, SIZE.x - 2, 1, PAPER[3])
	PixelBrush.rect(img, 1, 1, 1, SIZE.y - 2, PAPER[3])
	PixelBrush.rect(img, 2, SIZE.y - 2, SIZE.x - 3, 1, PAPER[0])
	PixelBrush.rect(img, SIZE.x - 2, 2, 1, SIZE.y - 3, PAPER[1])
	_glyph(img, RANKS[rank], 3, 4, tint)
	_glyph(img, MINI[suit], 3, 15, tint)
	if rank >= 10:
		_figure(img, rank, tint)
		return img
	var spot := Vector2i(8, 21)
	if rank == 0: # as: el palo sobre un sol de latón
		var hub := Vector2(spot) + Vector2(12.0, 12.0)
		for k: int in range(16):
			var way := Vector2.from_angle(TAU * float(k) / 16.0)
			PixelBrush.line(img, hub + way * 8.0, hub + way * (12.5 if k % 2 == 0 else 10.5), BRASS[1])
		PixelBrush.disc(img, hub.x, hub.y, 9.5, 9.5, BRASS[2])
		PixelBrush.disc(img, hub.x, hub.y, 8.5, 8.5, BRASS[3])
	else:
		PixelBrush.disc(img, float(spot.x) + 12.0, float(spot.y) + 12.0, 11.0, 11.0, PAPER[2].lerp(tint, 0.14))
	var pip: Image = SlotMachineArt._symbol(SUITS[suit])
	img.blend_rect(pip, Rect2i(0, 0, 24, 24), spot)
	return img


## Figuras: J, un glorp con galones; Q, una dama de manto; K, un embozado de tres ojos.
static func _figure(img: Image, rank: int, tint: Color) -> void:
	PixelBrush.rect(img, 12, 4, 19, 40, BRASS[0])
	PixelBrush.rect(img, 12, 4, 18, 39, BRASS[1])
	PixelBrush.rect(img, 13, 5, 17, 38, tint.darkened(0.55))
	for y: int in range(5, 43): # rombos de fondo
		for x: int in range(13, 30):
			if (x + y) % 6 == 0 or posmod(x - y, 6) == 0:
				img.set_pixel(x, y, tint.darkened(0.38))
	var lit: Color = tint.lightened(0.25)
	match rank:
		10:
			var goo: Array[Color] = [Color("#1b8f6b"), Color("#3fd68a"), Color("#62e08a"), Color("#c4ffd9")]
			PixelBrush.blob(img, 21.0, 29.0, 7.6, 9.0, goo)
			PixelBrush.rect(img, 14, 33, 15, 9, goo[1])
			PixelBrush.rect(img, 14, 40, 15, 3, goo[0])
			PixelBrush.rect(img, 17, 25, 3, 4, Color.WHITE)
			PixelBrush.rect(img, 23, 25, 3, 4, Color.WHITE)
			PixelBrush.rect(img, 18, 26, 2, 3, INK)
			PixelBrush.rect(img, 24, 26, 2, 3, INK)
			PixelBrush.rect(img, 19, 32, 5, 1, INK)
			PixelBrush.rect(img, 15, 15, 13, 3, tint) # gorra de plato
			PixelBrush.rect(img, 16, 12, 11, 3, lit)
			PixelBrush.rect(img, 14, 18, 15, 2, INK)
			PixelBrush.rect(img, 20, 13, 3, 4, BRASS[2])
			PixelBrush.rect(img, 15, 36, 4, 1, BRASS[2])
			PixelBrush.rect(img, 15, 38, 4, 1, BRASS[2])
		11:
			PixelBrush.blob(img, 21.0, 21.0, 8.0, 10.0, PixelBrush.ramp(Color("#a3b1bf"))) # melena
			PixelBrush.rect(img, 14, 22, 3, 14, Color("#6b7889"))
			PixelBrush.rect(img, 26, 22, 3, 14, Color("#6b7889"))
			PixelBrush.blob(img, 21.0, 21.5, 5.0, 6.5, [Color("#a67a7c"), Color("#d5ab9c"), Color("#f2d6c0"), Color("#fff0dd")])
			PixelBrush.rect(img, 17, 20, 3, 2, Color("#1f5548"))
			PixelBrush.rect(img, 23, 20, 3, 2, Color("#1f5548"))
			PixelBrush.px(img, 18, 20, Color("#4fe39a"))
			PixelBrush.px(img, 24, 20, Color("#4fe39a"))
			PixelBrush.rect(img, 20, 25, 3, 1, Color("#a32b3c"))
			for k: int in range(14): # manto
				PixelBrush.rect(img, 19 - k / 2 if k < 12 else 13, 29 + k, 5 + (k / 2) * 2 if k < 12 else 17, 1, tint if k % 4 != 3 else lit)
			PixelBrush.rect(img, 20, 30, 3, 3, BRASS[2])
			for x: int in [16, 20, 24]: # diadema
				PixelBrush.rect(img, x, 9, 2, 4, BRASS[2])
			PixelBrush.rect(img, 15, 12, 12, 2, BRASS[1])
			PixelBrush.px(img, 21, 10, lit)
		_:
			PixelBrush.blob(img, 21.0, 21.0, 8.4, 11.0, [Color("#2a2433"), Color("#403547"), Color("#5a4a58"), Color("#7c6a70")])
			PixelBrush.disc(img, 21.5, 23.0, 5.8, 7.0, Color("#07060c"))
			PixelBrush.rect(img, 18, 22, 3, 3, Color("#ffb84a"))
			PixelBrush.rect(img, 23, 22, 3, 3, Color("#ffb84a"))
			PixelBrush.px(img, 18, 22, Color("#fff6d8"))
			PixelBrush.px(img, 23, 22, Color("#fff6d8"))
			PixelBrush.rect(img, 21, 18, 2, 2, Color("#ff7a4a"))
			for k: int in range(15):
				PixelBrush.rect(img, 15 - mini(2, k / 4), 28 + k, 13 + mini(2, k / 4) * 2, 1, tint if k % 5 < 3 else lit)
			PixelBrush.rect(img, 15, 10, 13, 3, BRASS[1]) # corona
			for x: int in [15, 20, 25]:
				PixelBrush.rect(img, x, 6, 3, 5, BRASS[2])
				PixelBrush.px(img, x + 1, 7, Color("#ff5a6e"))
			PixelBrush.rect(img, 20, 34, 3, 3, BRASS[2])


static func build_back() -> Image:
	var img: Image = _sheet(PAPER[2])
	PixelBrush.rect(img, 3, 3, SIZE.x - 6, SIZE.y - 6, BRASS[1])
	PixelBrush.rect(img, 4, 4, SIZE.x - 8, SIZE.y - 8, Color("#3a1f63"))
	for y: int in range(4, SIZE.y - 4):
		for x: int in range(4, SIZE.x - 4):
			if (x + y) % 8 == 0 or posmod(x - y, 8) == 0:
				img.set_pixel(x, y, Color("#6d3fa8"))
	PixelBrush.disc(img, 17.0, 24.0, 10.5, 10.5, BRASS[0])
	PixelBrush.disc(img, 17.0, 24.0, 9.5, 9.5, Color("#241340"))
	# Tres ojos de ámbar en lo oscuro
	for at: Vector2i in [Vector2i(11, 23), Vector2i(19, 23)]:
		PixelBrush.rect(img, at.x, at.y, 4, 4, Color("#ffb84a"))
		PixelBrush.px(img, at.x, at.y, Color("#fff6d8"))
		PixelBrush.rect(img, at.x + 2, at.y + 1, 1, 2, INK)
	PixelBrush.rect(img, 16, 18, 2, 3, Color("#ff7a4a"))
	return img


## Ficha vista casi desde arriba: cara ovalada, canto a rayas.
static func _chip(i: int) -> Image:
	var img: Image = PixelBrush.canvas(CHIP.x, CHIP.y)
	var c: Color = CHIPS[i]
	var cream := Color("#ecdfc0")
	PixelBrush.disc(img, 10.5, 10.0, 10.0, 5.0, INK)
	PixelBrush.rect(img, 0, 5, 22, 5, INK)
	for y: int in range(3):
		PixelBrush.disc(img, 10.5, 9.0 - float(y), 9.0, 4.4, c.darkened(0.12))
	for x: int in [4, 10, 16]: # rayas del canto
		PixelBrush.rect(img, x, 9 if x != 10 else 11, 2, 3 if x != 10 else 2, cream.darkened(0.15))
	PixelBrush.disc(img, 10.5, 5.5, 10.0, 5.2, INK)
	PixelBrush.disc(img, 10.5, 5.5, 9.0, 4.4, c)
	for at: Vector2i in [Vector2i(9, 1), Vector2i(9, 9), Vector2i(2, 5), Vector2i(17, 5)]:
		PixelBrush.rect(img, at.x, at.y, 3, 1, cream)
	PixelBrush.disc(img, 10.5, 5.5, 5.4, 2.6, cream)
	PixelBrush.disc(img, 10.5, 5.5, 4.0, 1.8, c.lightened(0.25))
	PixelBrush.rect(img, 5, 2, 4, 1, c.lightened(0.5))
	return img


## Zapato: caja de madera con herrajes y las cartas asomando hacia Bibb.
static func _shoe() -> Image:
	var img: Image = PixelBrush.canvas(SHOE.x, SHOE.y)
	PixelBrush.rect(img, 12, 5, 36, 32, WOOD[1])
	PixelBrush.rect(img, 12, 5, 36, 9, WOOD[3]) # tapa
	PixelBrush.rect(img, 12, 5, 36, 1, Color("#c08a55"))
	PixelBrush.rect(img, 12, 13, 36, 1, WOOD[0])
	for y: int in [20, 28]:
		PixelBrush.rect(img, 13, y, 34, 1, WOOD[0])
	for x: int in [15, 42]:
		PixelBrush.rect(img, x, 5, 3, 32, BRASS[1])
		PixelBrush.rect(img, x, 5, 1, 32, BRASS[2])
	PixelBrush.disc(img, 30.0, 25.0, 6.0, 6.0, BRASS[1])
	PixelBrush.disc(img, 30.0, 25.0, 5.0, 5.0, Color("#241340"))
	PixelBrush.rect(img, 26, 24, 3, 3, Color("#ffb84a"))
	PixelBrush.rect(img, 31, 24, 3, 3, Color("#ffb84a"))
	PixelBrush.rect(img, 29, 21, 2, 2, Color("#ff7a4a"))
	for k: int in range(4): # cantos de las cartas
		PixelBrush.rect(img, 3 + k * 2, 11 + k, 9 - k, 24 - k * 2, PAPER[k % 2 + 1])
		PixelBrush.rect(img, 3 + k * 2, 11 + k, 1, 24 - k * 2, Color("#3a1f63"))
	PixelBrush.outline(img, INK)
	return img


## Óvalo impreso donde se ponen las fichas; se pinta aparte porque las cartas ocupan su sitio.
static func circle() -> Texture2D:
	return _tex("circle", _circle)


static func _circle() -> Image:
	var img: Image = PixelBrush.canvas(106, 48)
	for k: int in range(220):
		var a: float = TAU * float(k) / 220.0
		PixelBrush.px(img, 53 + int(roundf(cos(a) * 48.0)), 24 + int(roundf(sin(a) * 20.0)), Color("#4e7a58"))
		PixelBrush.px(img, 53 + int(roundf(cos(a) * 52.0)), 24 + int(roundf(sin(a) * 23.0)), Color("#6fae7e"))
	return img


## Medio ancho de la mesa en una fila, con el borde metido `inset` píxeles; -1 = fuera.
static func _half(y: int, inset: int) -> int:
	var low: int = TABLE.y - 1 - inset
	if y < EDGE + inset or y > low:
		return -1
	var r: float = 84.0 - float(inset)
	var half: float = 274.0 - float(inset)
	var t: float = float(y) - (float(TABLE.y - 1) - 84.0)
	return int(half - (r - sqrt(maxf(0.0, r * r - t * t)) if t > 0.0 else 0.0))


static func _table() -> Image:
	var img: Image = PixelBrush.canvas(TABLE.x, TABLE.y)
	var mid: int = TABLE.x / 2
	# Cortinas y moqueta
	for x: int in range(TABLE.x):
		var fold: float = 0.5 + 0.5 * sin(float(x) * 0.27 + 1.4 * sin(float(x) * 0.045))
		var near: float = clampf(1.0 - absf(float(x - mid)) / 240.0, 0.0, 1.0)
		PixelBrush.rect(img, x, 0, 1, EDGE, Color("#150b22").lerp(Color("#4a1f4f"), fold * (0.35 + 0.65 * near)))
		var scallop: int = 11 + int(5.0 * absf(sin(float(x) * PI / 46.0)))
		PixelBrush.rect(img, x, 0, 1, scallop, Color("#2f1239").lerp(Color("#6d2a5e"), fold * (0.4 + 0.6 * near)))
		PixelBrush.rect(img, x, scallop, 1, 2, BRASS[1] if x % 3 != 0 else BRASS[0])
	PixelBrush.rect(img, 0, EDGE, TABLE.x, TABLE.y - EDGE, Color("#1a0f22"))
	for y: int in range(EDGE, TABLE.y, 6):
		for x: int in range((y / 6 % 2) * 6, TABLE.x, 12):
			PixelBrush.rect(img, x, y, 2, 2, Color("#352048"))
	# Contorno, latón, madera con veta, latón, sombra y tapete
	var layers: Array = [[0, INK], [1, BRASS[2]], [2, BRASS[0]], [3, WOOD[2]], [10, BRASS[1]], [11, FELT[0].darkened(0.4)], [13, FELT[1]]]
	for l: Array in layers:
		for y: int in range(EDGE, TABLE.y):
			var h: int = _half(y, int(l[0]))
			if h > 0:
				var c: Color = l[1]
				PixelBrush.rect(img, mid - h, y, h * 2, 1, c)
				if int(l[0]) == 3:
					PixelBrush.rect(img, mid - h, y, h * 2, 1, [WOOD[2], WOOD[3], WOOD[2], WOOD[1]][(y / 2) % 4])
	# Tapete: más claro en el centro, con grano estable
	var n: int = 7
	for y: int in range(EDGE + 14, TABLE.y - 14):
		var h: int = _half(y, 14)
		for x: int in range(mid - h, mid + h):
			n = (n * 1103515245 + 12345) & 0x7fffffff
			var d: float = Vector2(float(x - mid) / 270.0, float(y - 150) / 95.0).length()
			var v: float = 1.0 - d + float((n >> 16) & 255) / 255.0 * 0.34
			if v > 0.72:
				img.set_pixel(x, y, FELT[2] if v < 1.02 else FELT[3])
			elif v < 0.16:
				img.set_pixel(x, y, FELT[0])
	# Impreso: cenefa
	var line := Color("#6fae7e")
	for y: int in range(EDGE + 19, TABLE.y - 19):
		var h: int = _half(y, 19)
		var next: int = maxi(1, h - _half(y + 1, 19)) if y < TABLE.y - 21 else h
		PixelBrush.rect(img, mid - h, y, mini(next, h), 1, line.darkened(0.35))
		PixelBrush.rect(img, mid + h - mini(next, h), y, mini(next, h), 1, line.darkened(0.35))
	# Remaches del canto
	for x: int in range(28, TABLE.x - 20, 34):
		PixelBrush.rect(img, x, EDGE + 5, 2, 2, BRASS[2])
		PixelBrush.rect(img, x, EDGE + 7, 2, 1, BRASS[0])
	return img
