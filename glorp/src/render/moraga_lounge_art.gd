class_name MoragaLoungeArt
extends RefCounted
## Moraga recostado en una rodaja de limón con un vasito en la pata: adorno del panel de la
## tragaperras. La cara es la de su retrato (MoragaArt.draw_face), y por eso nunca sonríe.

const SIZE := Vector2i(112, 104)
## Se dibuja en un lienzo más alto y se recorta el aire de arriba.
const AIR: int = 8
## Cuadros, cuadros por segundo y si se repite. Las que no, acaban como empieza "calm".
const ANIMS: Dictionary = {
	"calm": {"frames": 24, "fps": 6.0, "loop": true},
	"watch": {"frames": 12, "fps": 9.0, "loop": true}, # sigue los rodillos
	"sip": {"frames": 18, "fps": 8.0, "loop": false},
	"yawn": {"frames": 16, "fps": 8.0, "loop": false},
	"wash": {"frames": 22, "fps": 9.0, "loop": false},
	"toast": {"frames": 18, "fps": 9.0, "loop": false}, # premio
	"cheer": {"frames": 16, "fps": 11.0, "loop": true}, # premio de los grandes
	"shake": {"frames": 16, "fps": 9.0, "loop": false}, # nada
	"empty": {"frames": 20, "fps": 9.0, "loop": false}, # no te llega para tirar
}

const HEAD := Vector2i(66, 37)
const LEMON := Vector2(56.0, 95.0)
const HAND := Vector2(64.0, 77.0)
const RIND: Array[Color] = [Color("#7a6a12"), Color("#b8a21e"), Color("#e0cc3a"), Color("#f7ec84")]
const PULP: Array[Color] = [Color("#a8981f"), Color("#cfc03a"), Color("#e6da62"), Color("#f5eea0")]
const PITH := Color("#f8f3cf")
const DRINK: Array[Color] = [Color("#c98a1e"), Color("#f0c040"), Color("#ffe48a")]

static var _cache: Dictionary = {}


static func frame(anim: String, f: int) -> Texture2D:
	var id: String = anim if ANIMS.has(anim) else "calm"
	var key: String = "%s:%d" % [id, posmod(f, int(ANIMS[id]["frames"]))]
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(build(id, f))
	return _cache[key] as Texture2D


## Sube de 0 a 1 entre los cuadros a y b, se queda y baja entre c y d.
static func _hold(f: float, a: float, b: float, c: float, d: float) -> float:
	return smoothstep(a, b, f) * (1.0 - smoothstep(c, d, f))


## Postura de un cuadro. head y hand son desplazamientos; tilt, el giro del vaso en radianes.
static func pose(anim: String, f: int) -> Dictionary:
	var n: int = int(ANIMS[anim]["frames"])
	var fr: int = posmod(f, n)
	var t: float = float(fr)
	var ph: float = TAU * t / float(n)
	var o: Dictionary = {
		"breath": roundi(0.5 - 0.5 * cos(ph)), "head": Vector2.ZERO, "hand": HAND, "elbow": Vector2(88, 77), "tilt": 0.0, "level": 1.0,
		"blink": false, "look": 0, "open": 0, "ear": 0, "tail": 3.0 * sin(ph), "wash": 0.0, "rub": 0.0, "spark": -1, "fizz": fr,
	}
	match anim:
		"calm":
			o["blink"] = fr in [10, 11, 20]
			o["look"] = 1 if fr in [4, 5, 6, 7] else 0
			o["ear"] = -1 if fr in [16, 17] else 0
		"watch":
			o["breath"] = 0
			o["head"] = Vector2(-2.0 + roundf(cos(ph)), 1.0)
			o["look"] = -1
			o["ear"] = -1 if fr in [5, 6] else 0
			o["tail"] = 4.0 * sin(ph * 2.0)
		"sip":
			var up: float = _hold(t, 0.0, 5.0, 12.0, 17.0)
			o["breath"] = 0
			o["hand"] = HAND.lerp(Vector2(72, 57), up)
			o["elbow"] = Vector2(88, 77).lerp(Vector2(91, 72), up)
			o["tilt"] = -0.95 * _hold(t, 4.0, 7.0, 10.0, 13.0)
			o["head"] = Vector2(0.0, -2.0 * _hold(t, 5.0, 7.0, 10.0, 12.0))
			o["blink"] = fr >= 6 and fr <= 11
			o["level"] = 1.0 - 0.6 * smoothstep(6.0, 10.0, t) * (1.0 - smoothstep(13.0, 17.0, t))
			o["look"] = 0
		"yawn":
			var wide: float = _hold(t, 1.0, 5.0, 10.0, 14.0)
			o["breath"] = roundi(wide)
			o["open"] = roundi(6.0 * wide)
			o["blink"] = wide > 0.35
			o["head"] = Vector2(0.0, -2.0 * wide)
			o["ear"] = -1 if wide > 0.6 else 0
			o["tail"] = -5.0 * wide
		"wash":
			o["breath"] = 0
			o["wash"] = _hold(t, 0.0, 4.0, 17.0, 21.0)
			o["rub"] = sin(t * TAU / 5.0) * float(o["wash"])
			o["blink"] = fr >= 5 and fr <= 17
			o["head"] = Vector2(roundf(-1.5 * float(o["wash"])), roundf(1.0 + float(o["rub"])) if float(o["wash"]) > 0.5 else 0.0)
		"toast":
			var up: float = _hold(t, 0.0, 4.0, 13.0, 17.0)
			o["breath"] = 0
			o["hand"] = HAND.lerp(Vector2(97, 49), up) + Vector2(0.0, -2.0 if fr in [6, 7] else 0.0)
			o["elbow"] = Vector2(88, 77).lerp(Vector2(98, 66), up)
			o["tilt"] = 0.16 * up
			o["look"] = 1 if up > 0.5 else 0
			o["spark"] = fr - 5 if fr >= 5 and fr <= 11 else -1
			o["blink"] = fr in [12, 13]
		"cheer":
			var hop: float = absf(sin(ph * 2.0))
			o["breath"] = -roundi(hop)
			o["head"] = Vector2(roundf(1.5 * sin(ph)), -roundf(hop))
			o["hand"] = Vector2(97.0 + 2.0 * sin(ph), 48.0 - 4.0 * hop)
			o["elbow"] = Vector2(98, 66)
			o["tilt"] = 0.35 * sin(ph)
			o["look"] = -1 if fr < n / 2 else 1
			o["tail"] = 5.0 * sin(ph * 2.0)
			o["spark"] = fr % 8
		"shake":
			var amount: float = _hold(t, 0.0, 3.0, 12.0, 15.0)
			o["breath"] = 0
			o["head"] = Vector2(roundf(3.0 * sin(t * TAU / 6.0) * amount), roundf(amount))
			o["blink"] = fr >= 2 and fr <= 13
			o["ear"] = -1 if amount > 0.5 else 0
		"empty": # vuelca el vaso: no queda nada
			var up: float = _hold(t, 0.0, 5.0, 15.0, 19.0)
			o["breath"] = 0
			o["hand"] = HAND.lerp(Vector2(95, 50), up)
			o["elbow"] = Vector2(88, 77).lerp(Vector2(97, 68), up)
			o["look"] = 1 if up > 0.5 else 0
			o["tilt"] = -PI * _hold(t, 2.0, 7.0, 14.0, 18.0)
			o["level"] = 1.0 - smoothstep(1.0, 4.0, t) * (1.0 - smoothstep(17.0, 19.0, t))
			o["blink"] = fr in [11, 12]
			o["spark"] = -1
			o["drop"] = fr - 8 if fr >= 8 and fr <= 13 else -1
	return o


static func build(anim: String, f: int) -> Image:
	var o: Dictionary = pose(anim, f)
	var b: int = int(o["breath"])
	var img: Image = PixelBrush.canvas(SIZE.x, SIZE.y + AIR)
	_lemon(img)

	# Cola: sale por detrás de la cadera y se enrosca a la derecha
	var sway: float = float(o["tail"])
	_tube(img, _curve([Vector2(70, 91), Vector2(92, 97), Vector2(103, 88), Vector2(99.0 + sway, 70.0 + absf(sway) * 0.4)]), 4.6, 3.4, MoragaArt.PATCH, 3.6)
	# Pata trasera del fondo, estirada
	_tube(img, [Vector2(48, 88), Vector2(32, 84), Vector2(17, 92)], 6.0, 4.4, MoragaArt.FUR_SOFT)
	_foot(img, Vector2(13, 92))
	# Brazo en el que se apoya, salvo si lo usa para lavarse
	var wash: float = float(o["wash"])
	if wash <= 0.0:
		_prop_arm(img, b, 0.0, 0.0)

	_torso(img, b)

	# Pata de delante, con la rodilla doblada
	_tube(img, [Vector2(62, 91), Vector2(46, 85), Vector2(33, 99)], 7.0, 4.6, MoragaArt.FUR)
	_foot(img, Vector2(28, 101))

	var hand: Vector2 = ((o["hand"] as Vector2) + Vector2(0, b)).round()
	_head(img, o)
	if wash > 0.0:
		_prop_arm(img, b, wash, float(o["rub"]))

	# Brazo del vaso
	var arm: Array[Vector2] = [Vector2(83, 62 + b), (o["elbow"] as Vector2) + Vector2(0, b), hand + Vector2(4, 1)]
	if anim == "empty": # boca abajo cuelga de la pata, por delante del brazo
		_tube(img, arm, 5.4, 4.2, MoragaArt.FUR)
		_glass(img, hand + Vector2(-2, -7).lerp(Vector2(-1, 9), clampf(-float(o["tilt"]) / PI, 0.0, 1.0)).round(), float(o["tilt"]), float(o["level"]), 0)
	else:
		_glass(img, hand + Vector2(-2, -7), float(o["tilt"]), float(o["level"]), int(o["fizz"]))
		_tube(img, arm, 5.4, 4.2, MoragaArt.FUR)
	_paw(img, hand + Vector2(1, 1))
	PixelBrush.outline(img, MoragaArt.INK)
	_sparks(img, hand + Vector2(-2, -18), int(o["spark"]))
	var drop: int = int(o.get("drop", -1))
	if drop >= 0:
		PixelBrush.rect(img, int(hand.x) - 2, mini(int(hand.y) + 18 + drop * 4, 92), 2, 3 if drop < 5 else 1, DRINK[1])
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


static func _prop_arm(img: Image, b: int, wash: float, rub: float) -> void:
	var elbow: Vector2 = Vector2(38, 72).lerp(Vector2(39, 66), wash)
	var paw: Vector2 = Vector2(29, 90).lerp(Vector2(50.0 + rub * 1.5, 47.0 + rub * 4.0), wash)
	_tube(img, [Vector2(54, 60 + b), elbow, paw.lerp(elbow, 0.1)], 5.2, 4.2, MoragaArt.FUR_SOFT if wash <= 0.0 else MoragaArt.FUR)
	_paw(img, paw.round())


## Destello en cruz que se abre junto al vaso.
static func _sparks(img: Image, at: Vector2, step: int) -> void:
	if step < 0:
		return
	for k: int in range(3):
		var age: int = step - k
		if age < 0 or age > 4:
			continue
		var p: Vector2i = Vector2i(at + [Vector2(-9, 3), Vector2(8, -1), Vector2(-1, -5)][k])
		var arm: int = [0, 1, 2, 1, 0][age]
		PixelBrush.rect(img, p.x - arm, p.y, arm * 2 + 1, 1, DRINK[2])
		PixelBrush.rect(img, p.x, p.y - arm, 1, arm * 2 + 1, DRINK[2])
		PixelBrush.px(img, p.x, p.y, Color.WHITE)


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
static func _head(img: Image, o: Dictionary) -> void:
	var b: int = int(o["breath"])
	var at: Vector2i = HEAD + Vector2i((o["head"] as Vector2).round()) + Vector2i(0, b)
	# Pañuelo, antes de la barbilla
	MoragaArt._ball(img, 68.0, float(55 + b), 13.0, 5.0, MoragaArt.NECKERCHIEF, 1.05)
	MoragaArt._l(img, 66, 58 + b, 61, 65 + b, MoragaArt.NECKERCHIEF[1])
	MoragaArt._l(img, 67, 58 + b, 62, 66 + b, MoragaArt.NECKERCHIEF[2])
	MoragaArt._l(img, 69, 58 + b, 71, 66 + b, MoragaArt.NECKERCHIEF[1])
	var layer: Image = PixelBrush.canvas(72, 72)
	MoragaArt.draw_face(layer, 36, 35, bool(o["blink"]), int(o["look"]), int(o["open"]), int(o["ear"]), false)
	PixelBrush.outline(layer, MoragaArt.INK)
	for y: int in range(72):
		var lean: int = roundi(float(35 - y) * 0.16)
		for x: int in range(72):
			var c: Color = layer.get_pixel(x, y)
			if c.a > 0.0:
				PixelBrush.px(img, at.x + x - 36 + lean, at.y + y - 35, c)


## El vaso, centrado en `at` y girado `tilt`. Lo que queda dentro sigue horizontal.
static func _glass(img: Image, at: Vector2, tilt: float, level: float, fizz: int) -> void:
	for y: int in range(-10, 11):
		for x: int in range(-10, 11):
			var q: Vector2 = Vector2(x, y).rotated(-tilt)
			var gx: int = roundi(q.x)
			var gy: int = roundi(q.y)
			if absi(gx) > 6 or absi(gy) > 7:
				continue
			var c: Color = Color("#cfe6ea")
			if absi(gx) == 6 or absi(gy) == 7:
				c = MoragaArt.INK
			elif gx == -5:
				c = Color.WHITE
			elif absi(gx) <= 4 and gy <= 5 and y >= roundi(5.0 - 9.0 * level) and level > 0.05:
				c = DRINK[2] if y == roundi(5.0 - 9.0 * level) else (DRINK[0] if gx >= 3 else DRINK[1])
				if x == (fizz / 6) % 3 - 1 and y == 3 - (fizz / 3) % 5:
					c = DRINK[2]
			PixelBrush.px(img, int(at.x) + x, int(at.y) + y, c)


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
