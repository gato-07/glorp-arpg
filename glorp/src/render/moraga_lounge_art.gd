class_name MoragaLoungeArt
extends RefCounted
## Moraga recostado en una rodaja de limón con un vasito en la pata: adorno del panel de la
## tragaperras. La cara es la de su retrato (MoragaArt.draw_face).

const SIZE := Vector2i(112, 102)
## Se dibuja en un lienzo más alto y se recorta el aire de arriba.
const AIR: int = 10
const FRAMES: int = 24
## calm: mira al frente; watch: mira los rodillos; toast: alza el vaso.
const MOODS: Array[String] = ["calm", "watch", "toast"]

const HEAD := Vector2i(66, 37)
const LEMON := Vector2(56.0, 95.0)
const RIND: Array[Color] = [Color("#7a6a12"), Color("#b8a21e"), Color("#e0cc3a"), Color("#f7ec84")]
const PULP: Array[Color] = [Color("#a8981f"), Color("#cfc03a"), Color("#e6da62"), Color("#f5eea0")]
const PITH := Color("#f8f3cf")
const DRINK: Array[Color] = [Color("#c98a1e"), Color("#f0c040"), Color("#ffe48a")]

static var _cache: Dictionary = {}


static func frame(mood: String, f: int) -> Texture2D:
	var key: String = "%s:%d" % [mood, posmod(f, FRAMES)]
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(build(mood, f))
	return _cache[key] as Texture2D


static func build(mood: String, f: int) -> Image:
	var fr: int = posmod(f, FRAMES)
	var ph: float = TAU * float(fr) / float(FRAMES)
	var b: int = roundi(0.5 - 0.5 * cos(ph)) # respira
	var toast: bool = mood == "toast"
	var img: Image = PixelBrush.canvas(SIZE.x, SIZE.y + AIR)
	_lemon(img)

	# Cola: sale por detrás de la cadera y se enrosca a la derecha
	var tip: float = 3.0 * sin(ph)
	_tube(img, _curve([Vector2(70, 91), Vector2(92, 97), Vector2(104, 88), Vector2(100.0 + tip, 70.0)]), 4.6, 3.4, MoragaArt.PATCH, 3.6)
	# Pata trasera del fondo, estirada
	_tube(img, [Vector2(48, 88), Vector2(32, 84), Vector2(17, 92)], 6.0, 4.4, MoragaArt.FUR_SOFT)
	_foot(img, Vector2(13, 92))
	# Brazo en el que se apoya
	_tube(img, [Vector2(54, 60 + b), Vector2(38, 72), Vector2(31, 88)], 5.2, 4.2, MoragaArt.FUR_SOFT)
	_paw(img, Vector2(29, 90))

	_torso(img, b)

	# Pata de delante, con la rodilla doblada
	_tube(img, [Vector2(62, 91), Vector2(46, 85), Vector2(33, 99)], 7.0, 4.6, MoragaArt.FUR)
	_foot(img, Vector2(28, 101))

	_head(img, fr, b, mood)

	# Brazo del vaso
	var up: int = -7 if toast else 0
	var hand := Vector2(64, 77 + b + up)
	_glass(img, hand + Vector2(-3, -5), fr)
	_tube(img, [Vector2(83, 62 + b), Vector2(88, 77 + b + up / 3), hand + Vector2(5, 1)], 5.4, 4.2, MoragaArt.FUR)
	_paw(img, hand + Vector2(1, 1))
	PixelBrush.outline(img, MoragaArt.INK)
	return img.get_region(Rect2i(Vector2i(0, AIR), SIZE))


# --- Piezas ---------------------------------------------------------------------------

static func _curve(p: Array[Vector2]) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i: int in range(13):
		out.append(p[0].bezier_interpolate(p[1], p[2], p[3], float(i) / 12.0))
	return out


## Miembro redondeado que sigue `path`, de grosor r0 a r1 y con su borde de tinta, para que se
## distinga del pelaje que tiene detrás. `rings` > 0 le pone el atigrado.
static func _tube(img: Image, path: Array[Vector2], r0: float, r1: float, ramp: Array[Color], rings: float = 0.0) -> void:
	var total: float = 0.0
	var box := Rect2(path[0], Vector2.ZERO)
	for i: int in range(1, path.size()):
		total += path[i - 1].distance_to(path[i])
		box = box.expand(path[i])
	var area: Rect2i = Rect2i(box.grow(maxf(r0, r1) + 2.0)).intersection(Rect2i(Vector2i.ZERO, img.get_size()))
	for y: int in range(area.position.y, area.end.y):
		for x: int in range(area.position.x, area.end.x):
			var p := Vector2(x, y)
			var best: float = 1.0e9
			var near := Vector2.ZERO
			var along: float = 0.0
			var walked: float = 0.0
			for i: int in range(1, path.size()):
				var q: Vector2 = Geometry2D.get_closest_point_to_segment(p, path[i - 1], path[i])
				var d: float = p.distance_to(q)
				if d < best:
					best = d
					near = q
					along = walked + path[i - 1].distance_to(q)
				walked += path[i - 1].distance_to(path[i])
			var r: float = lerpf(r0, r1, along / total)
			if best > r + 1.0:
				continue
			if best > r:
				img.set_pixel(x, y, MoragaArt.EYE_LID if rings == 0.0 else MoragaArt.INK)
				continue
			var n: Vector2 = (p - near) / r
			var light: float = 0.66 - n.x * 0.24 - n.y * 0.40
			var c: Color = MoragaArt._tone(ramp, light, x, y)
			if rings > 0.0 and fposmod(along + absf(n.x + n.y), rings * 2.0) < rings * 0.72:
				c = MoragaArt.PATCH_STRIPE
			img.set_pixel(x, y, c)


static func _paw(img: Image, at: Vector2) -> void:
	PixelBrush.disc(img, at.x, at.y, 6.2, 5.0, MoragaArt.EYE_LID)
	MoragaArt._ball(img, at.x, at.y, 5.2, 4.0, MoragaArt.FUR, 1.2)
	for i: int in [-2, 1]:
		PixelBrush.rect(img, int(at.x) + i, int(at.y) + 1, 1, 3, MoragaArt.FUR[0])


## Planta del pie hacia fuera, con sus almohadillas.
static func _foot(img: Image, at: Vector2) -> void:
	PixelBrush.disc(img, at.x, at.y, 7.0, 6.2, MoragaArt.EYE_LID)
	MoragaArt._ball(img, at.x, at.y, 6.0, 5.2, MoragaArt.FUR, 1.2)
	var x: int = int(at.x)
	var y: int = int(at.y)
	PixelBrush.rect(img, x - 2, y, 4, 3, MoragaArt.EAR_INNER[1])
	PixelBrush.rect(img, x - 1, y - 1, 2, 1, MoragaArt.EAR_INNER[1])
	for toe: Vector2i in [Vector2i(-4, -1), Vector2i(-2, -3), Vector2i(1, -3), Vector2i(3, -1)]:
		PixelBrush.rect(img, x + toe.x, y + toe.y, 1, 1, MoragaArt.EAR_INNER[1])


## Cuerpo echado hacia atrás: de la cadera, a la izquierda, al cuello, a la derecha.
static func _torso(img: Image, b: int) -> void:
	var hip := Vector2(58, 86)
	var neck := Vector2(69, 55 + b)
	var axis: Vector2 = (hip - neck).normalized()
	var side := Vector2(-axis.y, axis.x) # hacia la izquierda de la imagen al ser negativo
	var length: float = neck.distance_to(hip)
	for y: int in range(44, 106):
		for x: int in range(30, 96):
			var p := Vector2(x, y)
			var t: float = (p - neck).dot(axis) / length
			var s: float = -(p - neck).dot(side)
			var tt: float = clampf(t, 0.0, 1.0)
			var r: float = lerpf(15.0, 20.0, sqrt(tt))
			var over: float = (t - tt) * length
			var u: float = s / r
			var e: float = over / (12.0 if t > 1.0 else 8.0)
			var d: float = sqrt(u * u + e * e)
			if d > 1.0 + 1.0 / r:
				continue
			if d > 1.0:
				img.set_pixel(x, y, MoragaArt.INK)
				continue
			var light: float = 0.62 - u * 0.26 - (t - 0.5) * 0.22 + sqrt(1.0 - minf(1.0, d * d)) * 0.16
			var c: Color = MoragaArt._tone(MoragaArt.FUR, light, x, y)
			# Delantal: peto arriba y falda más ancha abajo
			var half: float = 0.60 if t < 0.52 else 0.86
			if t > 0.20 and absf(u) < half:
				c = MoragaArt._tone(MoragaArt.APRON, light - 0.30 + 0.07 * sin(u * 7.0), x, y)
				if t < 0.27 or absf(u) > half - 0.09:
					c = MoragaArt.APRON_TRIM[2 if u < 0.2 else 1]
				elif t > 0.52 and t < 0.57:
					c = MoragaArt.APRON_TRIM[1]
			elif t <= 0.20 and absf(absf(u) - 0.52) < 0.08:
				c = MoragaArt.APRON_TRIM[1]
			img.set_pixel(x, y, c)


## La cara va en su propia capa y se ladea fila a fila: así no se rompe ningún píxel.
static func _head(img: Image, fr: int, b: int, mood: String) -> void:
	# Pañuelo, antes de la barbilla
	MoragaArt._ball(img, 68.0, float(55 + b), 13.0, 5.0, MoragaArt.NECKERCHIEF, 1.05)
	MoragaArt._l(img, 66, 58 + b, 61, 65 + b, MoragaArt.NECKERCHIEF[1])
	MoragaArt._l(img, 67, 58 + b, 62, 66 + b, MoragaArt.NECKERCHIEF[2])
	MoragaArt._l(img, 69, 58 + b, 71, 66 + b, MoragaArt.NECKERCHIEF[1])
	var layer: Image = PixelBrush.canvas(72, 72)
	var look: int = -1 if mood == "watch" else (1 if fr in [4, 5, 6, 7] and mood == "calm" else 0)
	MoragaArt.draw_face(layer, 36, 35, fr in [10, 11, 20], look, 0, -1 if fr in [16, 17] else 0, false)
	PixelBrush.outline(layer, MoragaArt.INK)
	for y: int in range(72):
		var lean: int = roundi(float(35 - y) * 0.16)
		for x: int in range(72):
			var c: Color = layer.get_pixel(x, y)
			if c.a > 0.0:
				PixelBrush.px(img, HEAD.x + x - 36 + lean, HEAD.y + b + y - 35, c)


static func _glass(img: Image, at: Vector2, fr: int) -> void:
	var x: int = int(at.x)
	var y: int = int(at.y)
	PixelBrush.rect(img, x - 5, y - 9, 12, 15, MoragaArt.INK)
	PixelBrush.rect(img, x - 4, y - 8, 10, 13, Color("#cfe6ea"))
	PixelBrush.rect(img, x - 3, y - 5, 8, 9, DRINK[1])
	PixelBrush.rect(img, x + 3, y - 5, 2, 9, DRINK[0])
	PixelBrush.rect(img, x - 3, y - 5, 8, 1, DRINK[2])
	PixelBrush.rect(img, x - 3, y - 8, 1, 12, Color("#ffffff"))
	PixelBrush.rect(img, x - 1 + (fr / 6) % 3, y + 1 - (fr / 3) % 5, 1, 1, DRINK[2])


static func _lemon(img: Image) -> void:
	var rx: float = 54.0
	var ry: float = 13.0
	# Canto de la rodaja y, encima, la cara cortada
	for drop: int in range(3, -1, -1):
		PixelBrush.disc(img, LEMON.x, LEMON.y + float(drop), rx, ry, RIND[0] if drop > 1 else RIND[1])
	PixelBrush.disc(img, LEMON.x, LEMON.y - 0.5, rx - 1.0, ry - 0.8, RIND[2])
	PixelBrush.disc(img, LEMON.x, LEMON.y, rx - 3.0, ry - 1.8, PITH)
	for y: int in range(int(LEMON.y - ry), int(LEMON.y + ry) + 1):
		for x: int in range(2, SIZE.x - 2):
			var v := Vector2((float(x) - LEMON.x) / (rx - 5.0), (float(y) - LEMON.y) / (ry - 2.8))
			var d: float = v.length()
			if d > 1.0 or d < 0.10:
				continue
			var slice: float = fposmod(v.angle() / TAU * 10.0 + 0.25, 1.0)
			if minf(slice, 1.0 - slice) * d < 0.05:
				continue
			img.set_pixel(x, y, MoragaArt._tone(PULP, 0.80 - d * 0.32 - v.x * 0.14 + 0.10 * sin(slice * 19.0), x, y))
