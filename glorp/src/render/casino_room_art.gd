class_name CasinoRoomArt
extends RefCounted
## Decorado del salón de juego de Bibb: alfombra, letrero, mesas, barra, jaula del cajero y trastos.
## BiomeArt delega aquí los ids de FRAMES. Luz de arriba a la izquierda.

const FRAMES: Dictionary = {
	"decal_casino_rug": 1, "prop_casino_sign": 8, "prop_casino_bar": 4, "prop_casino_cage": 4, "prop_casino_lamp": 4,
	"prop_casino_drape": 1, "prop_casino_dice": 1, "prop_casino_chips": 1, "prop_casino_rope": 1, "prop_casino_stool": 1,
	"blackjack_table": 4, "roulette_table": 8,
}
const FPS: Dictionary = {
	"prop_casino_sign": 4.0, "prop_casino_bar": 2.0, "prop_casino_cage": 2.0, "prop_casino_lamp": 4.0,
}

const INK := Color("#0f0b14")
const RED: Array[Color] = [Color("#2c0c1a"), Color("#541426"), Color("#862236"), Color("#b83a48"), Color("#e8786c")]
const FELT: Array[Color] = [Color("#0c2a26"), Color("#124238"), Color("#1a5e4c"), Color("#2a8064"), Color("#58b08a")]
const WOOD: Array[Color] = [Color("#23120e"), Color("#442417"), Color("#6c3d22"), Color("#985e33"), Color("#c98d50")]
const BRASS: Array[Color] = [Color("#4a2f12"), Color("#85591f"), Color("#c0903a"), Color("#edc866"), Color("#fff2bf")]
const VIOLET: Array[Color] = [Color("#23133f"), Color("#3c2166"), Color("#603796"), Color("#8f5fd0"), Color("#c9a4ff")]
const IRON: Array[Color] = [Color("#12141d"), Color("#262c3d"), Color("#434c64"), Color("#6f7b96"), Color("#aab6cc")]
const GOO: Array[Color] = [Color("#0f4a37"), Color("#1b8f6b"), Color("#3fd68a"), Color("#c4ffd9")]
const CREAM := Color("#eadfc4")
const CYAN := Color("#42f5e6")
const LETTERS: Dictionary = {
	"B": ["1111.", "1...1", "1...1", "1111.", "1...1", "1...1", "1111."],
	"I": ["111", ".1.", ".1.", ".1.", ".1.", ".1.", "111"],
}


static func has_sprite(id: String) -> bool:
	return FRAMES.has(id)


static func draw(id: String, f: int) -> Image:
	match id:
		"decal_casino_rug": return _rug()
		"prop_casino_sign": return _sign(f)
		"prop_casino_bar": return _bar(f)
		"prop_casino_cage": return _cage(f)
		"prop_casino_lamp": return _lamp(f)
		"prop_casino_drape": return _drape()
		"prop_casino_dice": return _dice()
		"prop_casino_chips": return _chips()
		"prop_casino_rope": return _rope()
		"prop_casino_stool": return _stool()
		"blackjack_table": return _blackjack(f)
	return _roulette(f)


static func _r(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	PixelBrush.rect(img, x, y, w, h, c)


static func _p(img: Image, x: int, y: int, c: Color) -> void:
	PixelBrush.px(img, x, y, c)


# Elipse maciza por filas
static func _oval(img: Image, cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	for y: int in range(int(floor(cy - ry)), int(ceil(cy + ry)) + 1):
		var k: float = 1.0 - pow((float(y) - cy) / ry, 2.0)
		if k > 0.0:
			var hw: float = rx * sqrt(k)
			_r(img, int(round(cx - hw)), y, int(round(hw * 2.0)), 1, c)


# Alfombra que ocupa el salón: rombos, greca y desgaste donde más se pisa
static func _rug() -> Image:
	var w: int = 248
	var h: int = 206
	var img: Image = PixelBrush.canvas(w, h)
	for y: int in range(h):
		for x: int in range(w):
			var edge: int = mini(mini(x, y), mini(w - 1 - x, h - 1 - y))
			var c: Color = RED[1]
			if edge == 0:
				c = INK
			elif edge < 3:
				c = BRASS[1] if (x + y) % 4 != 0 else BRASS[2]
			elif edge < 10:
				c = VIOLET[0]
				if edge == 6 and (x + y) % 8 < 4:
					c = BRASS[1]
				elif (edge == 5 or edge == 7) and (x + y) % 8 == 1:
					c = BRASS[0]
			elif edge == 10:
				c = BRASS[1]
			else:
				var u: int = posmod(x - w / 2, 32)
				var v: int = posmod(y - h / 2, 32)
				var d: int = absi(u - 16) + absi(v - 16)
				var e: int = mini(u, 32 - u) + mini(v, 32 - v)
				if d == 15 or d == 16:
					c = RED[0]
				elif d == 11:
					c = RED[2]
				elif d < 3:
					c = BRASS[1]
				elif d < 5:
					c = RED[0]
				elif e < 4:
					c = VIOLET[1]
				elif e == 5:
					c = RED[2]
				# trama del tejido
				if (x + y * 2) % 5 == 0:
					c = c.darkened(0.10)
			var wear: float = sin(float(x) * 0.043) * sin(float(y) * 0.057 + 1.3)
			img.set_pixel(x, y, c.darkened(0.06 + 0.10 * maxf(0.0, wear)))
	# Quemaduras de puro y una mancha de glorp que nadie limpia
	for q: Vector2i in [Vector2i(58, 44), Vector2i(171, 160), Vector2i(204, 71)]:
		_r(img, q.x, q.y, 3, 2, INK)
		_p(img, q.x + 1, q.y, RED[0])
	_oval(img, 36.0, 176.0, 11.0, 5.0, GOO[0])
	_oval(img, 35.0, 175.0, 8.0, 3.0, GOO[1])
	_r(img, 30, 173, 5, 1, GOO[2])
	_oval(img, 51.0, 181.0, 3.0, 1.6, GOO[0])
	return img


# Letrero de neón colgado del muro
static func _sign(f: int) -> Image:
	var img: Image = PixelBrush.canvas(84, 38)
	for x: int in [16, 66]:
		for y: int in range(0, 6, 2):
			_p(img, x, y, IRON[3])
	_r(img, 4, 5, 76, 27, IRON[1])
	_r(img, 4, 5, 76, 1, IRON[3])
	_r(img, 4, 31, 76, 1, IRON[0])
	_r(img, 7, 8, 70, 21, VIOLET[0])
	# Bombillas en marcha
	for i: int in range(19):
		var on: bool = (i + f) % 4 < 2
		_r(img, 6 + i * 4, 6, 2, 1, BRASS[4] if on else BRASS[1])
		_r(img, 6 + (18 - i) * 4, 30, 2, 1, BRASS[4] if on else BRASS[1])
	# El tubo de una letra falla de vez en cuando
	var x0: int = 24
	for i: int in range(4):
		var ch: String = "BIBB"[i]
		var lit: bool = not (i == 2 and f == 5)
		var rows: Array = LETTERS[ch]
		for ry: int in range(7):
			for rx: int in range(str(rows[ry]).length()):
				if str(rows[ry])[rx] == "1":
					_r(img, x0 + rx * 2 - (1 if ch == "I" else 0), 11 + ry * 2, 2, 2, (Color("#ffd0ea") if ry < 3 else Color("#ff6fb8")) if lit else Color("#5a2748"))
		x0 += 8 if ch == "I" else 12
	# Dado y ficha a los lados
	_r(img, 10, 13, 11, 11, CREAM)
	_r(img, 10, 23, 11, 1, CREAM.darkened(0.3))
	for q: Vector2i in [Vector2i(12, 15), Vector2i(17, 15), Vector2i(12, 20), Vector2i(17, 20), Vector2i(14, 17)]:
		_r(img, q.x, q.y, 2, 2, RED[2])
	_oval(img, 72.0, 18.0, 5.0, 5.0, RED[3])
	for k: int in range(8):
		var a: float = TAU * float(k) / 8.0
		_p(img, int(round(72.0 + cos(a) * 4.0)), int(round(18.0 + sin(a) * 4.0)), CREAM)
	_oval(img, 72.0, 18.0, 2.2, 2.2, BRASS[3])
	# Glorp que rebosa por abajo
	_r(img, 50, 31, 9, 2, GOO[1])
	_r(img, 52, 33, 3, 2, GOO[1])
	_r(img, 51, 31, 4, 1, GOO[2])
	PixelBrush.outline(img, INK)
	return img


# Barra con botellero
static func _bar(f: int) -> Image:
	var img: Image = PixelBrush.canvas(72, 58)
	_r(img, 5, 3, 62, 34, WOOD[1])
	_r(img, 5, 3, 62, 2, WOOD[3])
	_r(img, 8, 7, 56, 28, WOOD[0])
	for sx: int in [5, 34, 64]:
		_r(img, sx, 3, 3, 34, WOOD[2])
		_r(img, sx, 3, 1, 34, WOOD[4])
	var tints: Array[Color] = [Color("#3fd68a"), Color("#c23a4a"), Color("#e0a83c"), Color("#5a86d8"), Color("#9a66da"), Color("#d8d0b8")]
	for shelf: int in range(2):
		var y: int = 19 + shelf * 14
		_r(img, 8, y, 56, 2, WOOD[3])
		_r(img, 8, y + 1, 56, 1, WOOD[1])
		for i: int in range(10):
			var x: int = 9 + i * 5 + (4 if i >= 5 else 0)
			var pick: int = (i * 7 + shelf * 5) % 11
			if pick == 3 or x > 60:
				continue
			var c: Color = tints[pick % 6]
			var tall: int = 6 + pick % 4
			_r(img, x, y - tall + 2, 4, tall - 2, c.darkened(0.35))
			_r(img, x, y - tall + 2, 1, tall - 2, c)
			_r(img, x + 1, y - tall, 2, 2, c.darkened(0.2))
			_p(img, x + 1, y - tall - 1, WOOD[4])
			_r(img, x + 1, y - 3, 2, 1, CREAM)
	# Un frasco que respira
	_r(img, 30, 27 + (f / 2) % 2, 3, 2, GOO[3])
	# Mostrador
	_r(img, 1, 38, 70, 5, WOOD[3])
	_r(img, 1, 38, 70, 1, WOOD[4])
	_r(img, 1, 42, 70, 1, BRASS[2])
	_r(img, 3, 43, 66, 12, WOOD[1])
	for x: int in range(5, 66, 12):
		_r(img, x, 45, 10, 8, WOOD[2])
		_r(img, x + 1, 46, 8, 6, WOOD[1])
		_p(img, x + 4, 48, BRASS[3])
	_r(img, 3, 55, 66, 1, WOOD[0])
	# Vasos, trapo y un grifo de latón
	for x: int in [12, 18]:
		_r(img, x, 34, 3, 4, Color("#a8d8d8"))
		_r(img, x, 36, 3, 2, Color("#e0a83c"))
	_r(img, 40, 28, 3, 10, BRASS[2])
	_r(img, 40, 28, 1, 10, BRASS[4])
	_r(img, 36, 30, 5, 2, BRASS[3])
	if f == 1:
		_p(img, 36, 33, GOO[2])
	elif f == 2:
		_p(img, 36, 35, GOO[2])
	_r(img, 52, 37, 9, 2, CREAM.darkened(0.2))
	_r(img, 57, 39, 4, 4, CREAM.darkened(0.3))
	PixelBrush.outline(img, INK)
	return img


# Jaula del cajero: rejas, lámpara y montones de esquirlas
static func _cage(f: int) -> Image:
	var img: Image = PixelBrush.canvas(48, 54)
	_r(img, 4, 8, 40, 26, VIOLET[0])
	_r(img, 4, 8, 40, 3, Color("#160b28"))
	for i: int in range(3):
		var x: int = 9 + i * 11
		for k: int in range(4 - i % 2):
			_r(img, x, 31 - k * 2, 8, 2, BRASS[2] if k % 2 == 0 else BRASS[3])
			_p(img, x + 1, 31 - k * 2, BRASS[4])
	_r(img, 22, 11, 4, 3, BRASS[2])
	_r(img, 21, 14, 6, 4, BRASS[4] if f != 2 else BRASS[3])
	for x: int in range(7, 44, 5):
		_r(img, x, 7, 1, 27, IRON[3])
		_p(img, x, 10, IRON[4])
	_r(img, 4, 20, 40, 1, IRON[2])
	_r(img, 16, 25, 16, 9, Color("#0d0818"))
	_r(img, 16, 25, 16, 1, BRASS[2])
	_p(img, 21 + (1 if f == 1 else 0), 29, Color("#ffb347"))
	_p(img, 26 + (1 if f == 1 else 0), 29, Color("#ffb347"))
	# Tejadillo
	_r(img, 2, 3, 44, 5, BRASS[1])
	_r(img, 2, 3, 44, 1, BRASS[3])
	for x: int in range(5, 44, 6):
		_r(img, x, 5, 2, 2, BRASS[3])
	# Mostrador
	_r(img, 1, 34, 46, 4, WOOD[3])
	_r(img, 1, 34, 46, 1, WOOD[4])
	_r(img, 3, 38, 42, 13, WOOD[1])
	_r(img, 7, 40, 34, 9, WOOD[2])
	_r(img, 8, 41, 32, 7, RED[1])
	_oval(img, 24.0, 44.5, 4.5, 3.2, BRASS[2])
	_oval(img, 24.0, 44.5, 2.0, 1.4, INK)
	_r(img, 3, 50, 42, 1, WOOD[0])
	PixelBrush.outline(img, INK)
	return img


static func _lamp(f: int) -> Image:
	var img: Image = PixelBrush.canvas(24, 50)
	_oval(img, 12.0, 46.0, 7.0, 2.2, BRASS[0])
	_oval(img, 12.0, 45.0, 6.0, 1.8, BRASS[2])
	_r(img, 11, 18, 2, 27, BRASS[1])
	_r(img, 11, 18, 1, 27, BRASS[3])
	_oval(img, 12.0, 31.0, 2.6, 2.6, BRASS[2])
	_p(img, 11, 30, BRASS[4])
	for y: int in range(4, 18):
		var hw: int = 4 + (y - 4) * 6 / 13
		for x: int in range(-hw, hw + 1):
			var c: Color = RED[3] if absi(x + 1) < hw / 2 else RED[2]
			if (x + 20) % 4 == 0:
				c = RED[1]
			if y > 12 and absi(x) < 4:
				c = c.lerp(BRASS[4], 0.45 if f % 2 == 0 else 0.38)
			_p(img, 12 + x, y, c)
	_r(img, 8, 3, 9, 1, BRASS[3])
	for x: int in range(3, 22, 2):
		_p(img, x, 18, BRASS[3])
		_p(img, x, 19 + (1 if (x / 2 + f) % 4 == 0 else 0), BRASS[2])
	PixelBrush.outline(img, INK)
	return img


static func _drape() -> Image:
	var img: Image = PixelBrush.canvas(30, 46)
	_r(img, 1, 2, 28, 2, BRASS[2])
	_r(img, 1, 2, 28, 1, BRASS[4])
	for x: int in range(3, 27):
		var fold: float = 0.5 + 0.5 * sin(float(x) * 1.05)
		var c: Color = RED[clampi(int(fold * 3.4), 0, 3)]
		var bottom: int = 42 - int(round(fold * 2.0))
		_r(img, x, 4, 1, bottom - 4, c)
		_p(img, x, bottom - 1, BRASS[2])
	_r(img, 3, 25, 24, 2, BRASS[2])
	_r(img, 3, 25, 24, 1, BRASS[3])
	_oval(img, 15.0, 27.0, 2.6, 3.0, BRASS[3])
	PixelBrush.outline(img, INK)
	return img


static func _die(img: Image, x: int, y: int, s: int, body: Color, dots: Color, face: int) -> void:
	var skew: int = s / 3
	for k: int in range(skew):
		_r(img, x + k, y - k, s, 1, body.lightened(0.25))
		_r(img, x + s + k, y - k, 1, s, body.darkened(0.45))
	_r(img, x, y, s, s, body)
	_r(img, x, y, s, 1, body.lightened(0.4))
	_r(img, x, y, 1, s, body.lightened(0.2))
	_r(img, x, y + s - 1, s, 1, body.darkened(0.3))
	var a: int = x + s / 4 - 1
	var b: int = x + s - s / 4 - 1
	var t: int = y + s / 4 - 1
	var d: int = y + s - s / 4 - 1
	var spots: Array[Vector2i] = [Vector2i(a, t), Vector2i(b, d)]
	if face >= 4:
		spots.append_array([Vector2i(b, t), Vector2i(a, d)] as Array[Vector2i])
	if face % 2 == 1:
		spots.append(Vector2i((a + b) / 2, (t + d) / 2))
	for q: Vector2i in spots:
		_r(img, q.x, q.y, 2, 2, dots)


# Dados enormes, mordidos por alguien
static func _dice() -> Image:
	var img: Image = PixelBrush.canvas(42, 42)
	_die(img, 3, 22, 16, CREAM, RED[2], 5)
	_die(img, 21, 24, 14, RED[3], CREAM, 4)
	_die(img, 11, 8, 13, VIOLET[3], BRASS[4], 3)
	_r(img, 3, 35, 4, 3, Color(0, 0, 0, 0))
	_r(img, 6, 36, 2, 2, CREAM.darkened(0.3))
	PixelBrush.outline(img, INK)
	return img


static func _chips() -> Image:
	var img: Image = PixelBrush.canvas(30, 26)
	var cols: Array[Color] = [RED[3], FELT[3], VIOLET[3], BRASS[2]]
	var piles: Array[Vector3i] = [Vector3i(9, 18, 6), Vector3i(20, 17, 5), Vector3i(14, 22, 3)]
	for i: int in range(piles.size()):
		var q: Vector3i = piles[i]
		for k: int in range(q.z):
			var c: Color = cols[(i + k * 2 + k / 2) % 4]
			var y: int = q.y - k * 2
			_oval(img, float(q.x), float(y) + 1.0, 5.5, 2.2, c.darkened(0.4))
			_oval(img, float(q.x), float(y), 5.5, 2.2, c)
			_p(img, q.x - 4, y + 1, CREAM)
			_p(img, q.x, y + 2, CREAM)
			_p(img, q.x + 4, y + 1, CREAM)
		_oval(img, float(q.x), float(q.y - q.z * 2 + 2), 2.4, 0.9, CREAM)
	PixelBrush.outline(img, INK)
	return img


static func _rope() -> Image:
	var img: Image = PixelBrush.canvas(44, 26)
	for x: int in [5, 37]:
		_oval(img, float(x), 22.0, 4.5, 1.7, BRASS[1])
		_r(img, x - 1, 6, 2, 16, BRASS[2])
		_r(img, x - 1, 6, 1, 16, BRASS[4])
		_oval(img, float(x), 5.0, 2.2, 2.2, BRASS[3])
	for x: int in range(7, 36):
		var t: float = float(x - 7) / 28.0
		var y: int = 8 + int(round(sin(t * PI) * 6.0))
		_r(img, x, y, 1, 2, RED[3] if x % 3 != 0 else RED[2])
		_p(img, x, y + 2, RED[1])
	PixelBrush.outline(img, INK)
	return img


static func _stool() -> Image:
	var img: Image = PixelBrush.canvas(18, 20)
	for x: int in [5, 12]:
		_r(img, x, 9, 1, 8, IRON[3])
	_r(img, 8, 9, 2, 9, IRON[2])
	_r(img, 5, 14, 8, 1, BRASS[2])
	_oval(img, 9.0, 8.0, 6.5, 2.6, RED[1])
	_oval(img, 9.0, 6.5, 6.5, 2.6, RED[3])
	_oval(img, 7.5, 5.8, 3.0, 1.0, RED[4])
	PixelBrush.outline(img, INK)
	return img


# Mesa de blackjack: media luna de tapete. El lado recto (arriba) es de Bibb.
static func _blackjack(f: int) -> Image:
	var img: Image = PixelBrush.canvas(82, 46)
	# Patas y faldón
	for x: int in [14, 38, 62]:
		_r(img, x, 34, 6, 10, WOOD[1])
		_r(img, x, 34, 2, 10, WOOD[3])
	for step: int in range(6):
		_half(img, 41.0, 6.0 + float(5 - step), 38.0, 29.0, WOOD[0] if step == 0 else WOOD[1])
	_half(img, 41.0, 5.0, 38.0, 29.0, WOOD[3])
	_half(img, 41.0, 5.0, 36.5, 27.6, BRASS[2])
	_half(img, 41.0, 5.0, 35.5, 26.8, FELT[1])
	_half(img, 41.0, 5.0, 33.0, 24.8, FELT[2])
	_r(img, 3, 4, 76, 2, WOOD[4])
	_r(img, 3, 6, 76, 1, WOOD[1])
	# Arco impreso y sitios
	for k: int in range(41):
		var a: float = PI * (0.08 + 0.84 * float(k) / 40.0)
		_p(img, int(round(41.0 + cos(a) * 21.0)), int(round(6.0 + sin(a) * 12.0)), BRASS[3] if k % 2 == 0 else FELT[3])
	for q: Vector2i in [Vector2i(15, 14), Vector2i(26, 22), Vector2i(40, 25), Vector2i(54, 22), Vector2i(64, 14)]:
		_r(img, q.x, q.y, 5, 1, FELT[4])
		_r(img, q.x, q.y + 4, 5, 1, FELT[3])
		_p(img, q.x, q.y + 2, FELT[4])
		_p(img, q.x + 4, q.y + 2, FELT[4])
	# Cartas de Bibb, zapato y fichas
	for i: int in range(2):
		_r(img, 35 + i * 7, 8, 5, 7, CREAM if i == 0 else VIOLET[2])
		_r(img, 35 + i * 7, 14, 5, 1, CREAM.darkened(0.3))
	_r(img, 36, 9, 1, 2, RED[3])
	_p(img, 44, 11, VIOLET[4])
	_r(img, 60, 6, 10, 6, IRON[1])
	_r(img, 60, 6, 10, 1, IRON[3])
	_r(img, 58, 9, 3, 3, CREAM)
	for i: int in range(3):
		_r(img, 14 + i * 5, 8, 4, 3, [RED[3], BRASS[3], VIOLET[3]][i])
		_r(img, 14 + i * 5, 7, 4, 1, CREAM)
	for i: int in range(2):
		_r(img, 27 + i * 5, 24, 5, 7, CREAM)
		_r(img, 28 + i * 5, 25, 1, 2, INK if i == 0 else RED[3])
	_oval(img, 47.0, 29.0, 2.6, 1.5, RED[3])
	_p(img, 47, 28, CREAM)
	# Destello que recorre el latón
	_r(img, [10, 24, 50, 70][f], [21, 29, 31, 22][f], 2, 1, BRASS[4])
	PixelBrush.outline(img, INK)
	return img


# Media elipse hacia abajo
static func _half(img: Image, cx: float, top: float, rx: float, ry: float, c: Color) -> void:
	for y: int in range(int(ry) + 1):
		var hw: float = rx * sqrt(maxf(0.0, 1.0 - pow(float(y) / ry, 2.0)))
		_r(img, int(round(cx - hw)), int(top) + y, int(round(hw * 2.0)), 1, c)


# Mesa de ruleta: la rueda gira despacio a la izquierda y el tapete ocupa el resto
static func _roulette(f: int) -> Image:
	var img: Image = PixelBrush.canvas(96, 50)
	for x: int in [8, 44, 82]:
		_r(img, x, 38, 7, 10, WOOD[1])
		_r(img, x, 38, 2, 10, WOOD[3])
	_r(img, 3, 12, 90, 30, WOOD[0])
	_r(img, 3, 12, 90, 27, WOOD[1])
	_r(img, 3, 10, 90, 25, WOOD[3])
	_r(img, 3, 10, 90, 1, WOOD[4])
	_r(img, 5, 12, 86, 21, BRASS[2])
	_r(img, 6, 13, 84, 19, FELT[2])
	_r(img, 6, 13, 84, 1, FELT[0])
	for x: int in range(8, 90, 14):
		_r(img, x, 37, 8, 1, BRASS[1])
	# Casillas
	_r(img, 41, 15, 4, 11, FELT[4])
	_r(img, 42, 16, 2, 9, GOO[1])
	for col: int in range(12):
		for row: int in range(3):
			_r(img, 46 + col * 3 + col / 4, 15 + row * 4, 2, 3, RED[3] if (col + row) % 2 == 0 else INK)
	for i: int in range(3):
		_r(img, 46 + i * 13, 28, 11, 2, FELT[4])
		_r(img, 47 + i * 13, 28, 9, 1, FELT[3])
	for q: Vector3i in [Vector3i(56, 18, 0), Vector3i(70, 22, 1), Vector3i(80, 27, 2)]:
		_r(img, q.x, q.y, 4, 2, [BRASS[3], VIOLET[3], CREAM][q.z])
		_r(img, q.x, q.y + 2, 4, 1, BRASS[0])
	# Rueda en su cuenco
	_oval(img, 23.0, 21.0, 17.5, 13.0, WOOD[0])
	_oval(img, 23.0, 19.0, 17.5, 13.0, WOOD[3])
	_oval(img, 23.0, 19.0, 16.0, 11.6, BRASS[2])
	_oval(img, 23.0, 19.5, 15.0, 10.6, WOOD[1])
	for y: int in range(8, 32):
		for x: int in range(8, 39):
			var v := Vector2((float(x) - 23.0) / 13.0, (float(y) - 19.5) / 9.0)
			var d: float = v.length()
			if d > 1.0:
				continue
			var turn: float = fposmod(v.angle() / TAU - float(f) / 8.0 * 0.25, 1.0)
			var seg: int = int(turn * 24.0)
			var c: Color = WOOD[2]
			if d > 0.62:
				c = GOO[1] if seg % 12 == 0 else (RED[3] if seg % 2 == 0 else INK)
			elif d > 0.54:
				c = BRASS[3]
			elif seg % 6 == 0:
				c = BRASS[2]
			_p(img, x, y, c)
	_oval(img, 23.0, 18.5, 3.0, 2.4, BRASS[3])
	_r(img, 22, 13, 2, 5, BRASS[3])
	_p(img, 22, 13, BRASS[4])
	_p(img, 23, 12, CYAN)
	var ball: float = -TAU * float(f) / 8.0 + 0.6
	_r(img, int(round(23.0 + cos(ball) * 14.0)), int(round(19.0 + sin(ball) * 10.0)), 2, 2, Color.WHITE)
	PixelBrush.outline(img, INK)
	return img
