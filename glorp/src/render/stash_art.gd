class_name StashArt
extends RefCounted
## Cofre del alijo del Bastión: arcón de hierro y latón en 3/4 con un visor de glorp por cerradura.
## Animaciones: "idle" (cerrado), "lid" (la tapa subiendo) y "open" (abierto del todo).

const SPRITE_ID: String = "stash_chest"
const SIZE := Vector2i(50, 50)
const LID_STEPS: int = 7
const IDLE_FRAMES: int = 6
const LEFT: int = 4
const WIDTH: int = 42
## Filas de la bisagra, del borde delantero y del suelo.
const HINGE: float = 22.0
const RIM: int = 31
const FLOOR: int = 47
const DEPTH: float = 18.0
const BULGE: float = 8.0
const MAX_ANGLE: float = 1.75

const INK := Color("#0f0b14")
const IRON: Array[Color] = [Color("#171a26"), Color("#2a3044"), Color("#434c64"), Color("#66718c"), Color("#9aa6be")]
const BRASS: Array[Color] = [Color("#4a2f12"), Color("#85591f"), Color("#c0903a"), Color("#edc866"), Color("#fff2bf")]
const GOO: Array[Color] = [Color("#0f4a37"), Color("#1b8f6b"), Color("#3fd68a"), Color("#c4ffd9")]
## Marca del minimapa.
const MARK: Array[String] = [".#####.", "#######", "#######", "###.###", "#######", "#######", "......."]

static var _mark: Texture2D = null


static func has_sprite(id: String) -> bool:
	return id == SPRITE_ID


static func build_animation(_id: String, anim: String = "idle") -> Array[Image]:
	var out: Array[Image] = []
	if anim == "lid":
		for i: int in range(LID_STEPS):
			out.append(_chest(float(i) / float(LID_STEPS - 1), 0))
	else:
		for f: int in range(IDLE_FRAMES):
			out.append(_chest(1.0 if anim == "open" else 0.0, f))
	return out


static func mark() -> Texture2D:
	if _mark == null:
		var img: Image = PixelBrush.canvas(9, 9)
		for y: int in range(7):
			for x: int in range(7):
				if MARK[y][x] == "#":
					img.set_pixel(x + 1, y + 1, BRASS[3] if y != 2 else BRASS[1])
		img.set_pixel(4, 4, GOO[2])
		PixelBrush.outline(img)
		_mark = ImageTexture.create_from_image(img)
	return _mark


static func _is_band(x: int) -> bool:
	return x < 3 or x >= WIDTH - 3 or x >= 10 and x < 14 or x >= WIDTH - 14 and x < WIDTH - 10


static func _tone(x: int, k: int) -> Color:
	var r: Array[Color] = BRASS if _is_band(x) else IRON
	# Los flancos caen hacia la sombra; la luz viene de arriba a la izquierda
	return r[clampi(k - (1 if x >= WIDTH - 5 else 0), 0, 4)]


static func _chest(open: float, f: int) -> Image:
	var img: Image = PixelBrush.canvas(SIZE.x, SIZE.y)
	_body(img, f)
	_lid(img, open, f)
	PixelBrush.outline(img, INK)
	return img


static func _body(img: Image, f: int) -> void:
	# Patas
	for x: int in [LEFT, LEFT + WIDTH - 7]:
		PixelBrush.rect(img, x, FLOOR - 2, 7, 3, BRASS[1])
		PixelBrush.rect(img, x, FLOOR - 2, 7, 1, BRASS[3])
		PixelBrush.rect(img, x + 3, FLOOR, 1, 1, INK)
	for y: int in range(RIM, FLOOR - 2):
		var v: int = y - RIM
		for x: int in range(WIDTH):
			var k: int = 2 if v < 9 else 1
			if _is_band(x):
				k = 3 if x in [0, 10, WIDTH - 14] else 2 if v < 10 else 1
			elif v == 7: # junta entre las dos planchas
				k = 0
			elif v == 8:
				k = 3
			img.set_pixel(LEFT + x, y, _tone(x, k))
	# Ceja de latón y zócalo
	PixelBrush.rect(img, LEFT, RIM, WIDTH, 1, BRASS[3])
	PixelBrush.rect(img, LEFT, RIM + 1, WIDTH, 1, BRASS[1])
	PixelBrush.rect(img, LEFT, FLOOR - 4, WIDTH, 2, IRON[0])
	# Remaches
	for x: int in [1, 11, WIDTH - 13, WIDTH - 2]:
		for y: int in [RIM + 4, RIM + 10]:
			PixelBrush.px(img, LEFT + x, y, BRASS[4])
			PixelBrush.px(img, LEFT + x + 1, y + 1, BRASS[0])
	# Glorp que se escapa por la junta de la derecha
	var drip: int = [0, 1, 2, 3, 2, 1][f]
	PixelBrush.rect(img, LEFT + 32, RIM + 1, 5, 2, GOO[1])
	PixelBrush.rect(img, LEFT + 33, RIM + 3, 2, 3 + drip, GOO[2])
	PixelBrush.px(img, LEFT + 33, RIM + 3, GOO[3])
	PixelBrush.rect(img, LEFT + 36, RIM + 3, 1, 2, GOO[1])
	# Visor redondo: el nivel del glorp sube y baja
	var c := Vector2(float(LEFT) + float(WIDTH) * 0.5, float(RIM) + 8.0)
	PixelBrush.disc(img, c.x, c.y, 7.0, 6.5, INK)
	PixelBrush.blob(img, c.x, c.y, 6.2, 5.8, [BRASS[1], BRASS[2], BRASS[3], BRASS[4]] as Array[Color])
	PixelBrush.disc(img, c.x, c.y, 4.2, 3.8, GOO[0])
	var level: int = [0, 0, 1, 1, 1, 0][f]
	for y: int in range(int(c.y) - level, int(c.y) + 4):
		for x: int in range(int(c.x) - 4, int(c.x) + 4):
			if img.get_pixel(x, y) == GOO[0]:
				img.set_pixel(x, y, GOO[2] if y == int(c.y) - level else GOO[1])
	PixelBrush.px(img, int(c.x) - 2 + f % 4, int(c.y) + 2 - f % 3, GOO[3])
	PixelBrush.rect(img, int(c.x) - 3, int(c.y) - 3, 2, 1, Color("#e9fff4"))


# La tapa es media caña que gira sobre la bisagra de atrás: cada punto de su perfil se proyecta en 3/4.
static func _lid(img: Image, open: float, f: int) -> void:
	var angle: float = MAX_ANGLE * open
	var front: float = HINGE + DEPTH * (0.5 * cos(angle) - sin(angle))
	if open > 0.0:
		_inside(img, open, f)
	# Por fuera: del fondo hacia el frente, así lo cercano tapa lo lejano
	var steps: int = 60
	for i: int in range(steps + 1):
		var u: float = float(i) / float(steps)
		var z: float = DEPTH * u
		var h: float = BULGE * sin(PI * u)
		var y: int = roundi(HINGE + 0.5 * (z * cos(angle) - h * sin(angle)) - (z * sin(angle) + h * cos(angle)))
		var inset: int = 1 if u > 0.12 and u < 0.7 else 0
		var k: int = 4 if u > 0.22 and u < 0.34 else 3 if u < 0.55 else 2 if u < 0.85 else 1
		for x: int in range(inset, WIDTH - inset):
			PixelBrush.px(img, LEFT + x, y, _tone(x, k))
			PixelBrush.px(img, LEFT + x, y + 1, _tone(x, maxi(0, k - 1)))
	# Por dentro: a partir de media vuelta se ve el forro
	if front < HINGE - 1.0:
		for y: int in range(roundi(front), int(HINGE)):
			var t: float = (float(y) - front) / maxf(1.0, HINGE - front)
			for x: int in range(WIDTH):
				var edge: bool = x < 2 or x >= WIDTH - 2 or y == roundi(front)
				var c: Color = BRASS[2 if x < WIDTH - 2 else 1] if edge else IRON[1].lerp(GOO[1], 0.08 + 0.42 * t * open)
				if not edge and (x == 12 or x == WIDTH - 13):
					c = BRASS[0]
				img.set_pixel(LEFT + x, y, c)
		PixelBrush.rect(img, LEFT, roundi(front), WIDTH, 1, BRASS[3])
	else:
		PixelBrush.rect(img, LEFT, roundi(front) - 2, WIDTH, 1, BRASS[3])
		PixelBrush.rect(img, LEFT, roundi(front) - 1, WIDTH, 1, BRASS[1])
		# Aldaba: cuelga del borde y se levanta con él
		var hx: int = LEFT + WIDTH / 2 - 3
		PixelBrush.rect(img, hx, roundi(front) - 4, 6, 6, BRASS[2])
		PixelBrush.rect(img, hx, roundi(front) - 4, 1, 6, BRASS[4])
		PixelBrush.rect(img, hx + 5, roundi(front) - 4, 1, 6, BRASS[0])


# La boca del cofre: oro, trastos y el resplandor del glorp.
static func _inside(img: Image, open: float, f: int) -> void:
	for y: int in range(int(HINGE), RIM):
		var t: float = (float(y) - HINGE) / (float(RIM) - HINGE)
		for x: int in range(WIDTH):
			img.set_pixel(LEFT + x, y, BRASS[1] if x < 1 or x >= WIDTH - 1 else GOO[0].lerp(GOO[1], open * (0.25 + 0.5 * t)))
	PixelBrush.rect(img, LEFT, int(HINGE), WIDTH, 1, INK)
	# Montones
	for heap: Vector3i in [Vector3i(9, 28, 6), Vector3i(20, 27, 8), Vector3i(33, 28, 6)] as Array[Vector3i]:
		for y: int in range(heap.y - 2, RIM):
			var half: int = heap.z - maxi(0, (heap.y + 1 - y) * 2)
			for x: int in range(heap.x - half, heap.x + half):
				img.set_pixel(LEFT + x, y, BRASS[[2, 3, 2, 1, 3][(x * 3 + y * 7) % 5]])
	PixelBrush.rect(img, LEFT + 27, 24, 2, 6, IRON[4]) # una empuñadura asoma
	PixelBrush.rect(img, LEFT + 25, 26, 6, 1, BRASS[3])
	PixelBrush.blob(img, float(LEFT) + 14.0, 27.0, 2.5, 2.5, [Color("#4a2a78"), Color("#6d3fa8"), Color("#9a66da"), Color("#e0c8ff")] as Array[Color])
	for i: int in range(3): # destellos que cambian de moneda
		PixelBrush.px(img, LEFT + 6 + (i * 13 + f * 5) % 30, 27 + (i + f) % 3, BRASS[4])
