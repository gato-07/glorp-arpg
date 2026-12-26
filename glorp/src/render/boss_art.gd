class_name BossArt
extends RefCounted
## Dibujo de la Matriarca, el Coloso, el Serafín y el Arconte. Cada función pinta un cuadro a
## partir de una postura de BossMotion. Claves comunes: t (fase 0..1), move, lean, hurt, eyes
## (2 = dolor), sleep (0..1 dormido), sink (0..1 agachado), rise (px en el aire), charge (0..1
## energía), burst (0..1 descarga), limp (0..1 se desploma) y p2 (aspecto de fase 2).
## r / l son el desplazamiento de cada mano desde su hombro y ra el ángulo del arma.

const B := preload("res://src/render/pixel_brush.gd")

static var _chitin: Array[Color] = [Color("#241b24"), Color("#45313d"), Color("#6e4e5c"), Color("#9a7484")]
static var _stalk: Array[Color] = [Color("#7a5548"), Color("#b58c76"), Color("#dec0a4"), Color("#f6e4cc")]
static var _cap: Array[Color] = [Color("#5c1125"), Color("#ab2236"), Color("#dd4636"), Color("#ff8a5c")]
static var _cap2: Array[Color] = [Color("#3c0d4a"), Color("#8a1c78"), Color("#cf3a9c"), Color("#ff8ad0")]
static var _iron: Array[Color] = [Color("#241e21"), Color("#42383a"), Color("#6e5f61"), Color("#988688")]
static var _ice: Array[Color] = [Color("#1e3d59"), Color("#3a79a8"), Color("#74c6f2"), Color("#d4f4ff")]
static var _ice2: Array[Color] = [Color("#2a2560"), Color("#5a54b4"), Color("#a49cf4"), Color("#efe8ff")]
static var _silver: Array[Color] = [Color("#5a7086"), Color("#9ab4c6"), Color("#d9eefc"), Color("#ffffff")]
static var _obsidian: Array[Color] = [Color("#241836"), Color("#393152"), Color("#5a4c80"), Color("#8a7ab8")]


static func _f(p: Dictionary, k: String, def: float = 0.0) -> float:
	return float(p.get(k, def))


static func _v(p: Dictionary, k: String, def: Vector2) -> Vector2:
	return p.get(k, def) as Vector2


# Extremo de un segmento de longitud dada, ángulo en radianes (0 = derecha, positivo = abajo).
static func _at(from: Vector2, angle: float, length: float) -> Vector2:
	return from + Vector2(cos(angle), sin(angle)) * length


## Matriarca Fúngica. Lienzo 76x58. rear: patas delanteras en alto; dash: embestida;
## spin: giro del sombrero; gape: fauces; sac: hinchazón de los sacos.
static func matriarch(p: Dictionary) -> Image:
	var img: Image = B.canvas(76, 58)
	var p2: bool = p.has("p2")
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var charge: float = _f(p, "charge")
	var burst: float = _f(p, "burst")
	var hurt: float = _f(p, "hurt")
	var sleep: float = _f(p, "sleep")
	var sink: float = _f(p, "sink") + sleep * 0.9 + _f(p, "limp") * 1.2
	var rise: float = _f(p, "rise")
	var rear: float = _f(p, "rear")
	var dash: float = _f(p, "dash")
	var spin: float = _f(p, "spin")
	var limp: float = _f(p, "limp")
	var amber := Color("#ff5cc0") if p2 else Color("#f59929")
	var amber_b := Color("#ffc2ee") if p2 else Color("#ffde66")
	var lime := Color("#8ef257")
	var lime_b := Color("#e3ffbd")
	var hot: bool = charge + burst > 0.5
	var cap: Array[Color] = _cap2 if p2 else _cap
	var wave: float = sin(t * TAU) * (1.0 - limp)
	var ox: float = 37.5
	var cx: float = ox + _f(p, "lean") + dash * 6.0
	var g: float = 56.0
	var dy: float = 12.0 + sink * 7.0 - rise + absf(wave) * move + hurt - rear * 3.0

	# Patas de araña con la rodilla en alto (tres pares en fase 2)
	for i: int in range(3 if p2 else 2):
		for side: int in [-1, 1]:
			var fs: float = float(side)
			var ph: float = t + (0.5 if (i + (1 if side > 0 else 0)) % 2 == 0 else 0.0)
			var up: float = maxf(0.0, sin(ph * TAU)) * 4.0 * move + rise * 0.7
			var front: float = 1.0 if i == 0 else 0.0
			var spread_x: float = lerpf(23.0 - float(i) * 8.0, 11.0 - float(i) * 2.0, maxf(sleep * 0.8, limp * 0.7))
			var root := Vector2(cx + fs * 5.0, 33.0 + dy)
			var foot := Vector2(ox + fs * spread_x + cos(ph * TAU) * 2.6 * move, g - 3.0 + float(i) * 1.6 - up)
			foot += Vector2(fs * rear * 3.0 * front, -rear * 25.0 * front)
			foot.x += dash * (10.0 if side > 0 else -5.0)
			foot.y -= dash * (7.0 if side > 0 and i == 0 else 0.0) + limp * 5.0 * float(2 - i) * 0.5
			var knee := Vector2(ox + fs * (19.0 - float(i) * 5.0 - sleep * 5.0) + (cx - ox) * 0.6, 27.0 + float(i) * 5.0 + dy * 0.75 + 3.0 - up * 0.6 - rear * 13.0 * front + limp * 2.0)
			knee.y += wave * 0.7 if move <= 0.0 else 0.0
			B.line(img, root, knee, _chitin[1], 3)
			B.line(img, root + Vector2(0.0, -1.0), knee + Vector2(0.0, -1.0), _chitin[2])
			B.line(img, knee, foot, _chitin[1], 2)
			B.line(img, knee, foot, _chitin[2])
			B.rect(img, roundi(knee.x) - 1, roundi(knee.y) - 1, 3, 3, amber if hot or p2 else _chitin[3])
			B.px(img, roundi(foot.x), roundi(foot.y), amber)

	# Tallo
	B.blob(img, cx - dash * 3.0, 31.0 + dy, 7.8 + dash, 9.0 - sink * 2.0, _stalk)
	B.blob(img, cx - dash * 3.0, 36.5 + dy, 7.6, 2.8, _chitin)
	for i: int in range(4):
		B.px(img, roundi(cx - 5.0 - dash * 3.0 + float(i) * 3.4), roundi(36.0 + dy), amber)

	# Sacos de esporas laterales
	var sac: float = _f(p, "sac")
	for side: int in [-1, 1]:
		var r: float = maxf(1.6, 3.3 + sin(t * TAU + float(side)) * 0.5 + sac * 3.2 - burst * 1.4 - limp * 1.5)
		var at := Vector2(cx + float(side) * (11.5 + sac * 1.5), 29.5 + dy)
		B.disc(img, at.x, at.y, r, r * 0.95, _chitin[0])
		var goo: Array[Color] = [Color("#3f8a34"), lime, lime_b, Color.WHITE]
		if sac >= 0.6 or p2:
			goo = [amber, amber_b, lime_b, Color.WHITE]
		B.blob(img, at.x, at.y - 0.4, r - 0.8, r - 0.9, goo)

	# Rostro: ojos rasgados y fauces verticales
	var ex: int = roundi(cx + dash * 3.0)
	var ey: int = roundi(27.0 + dy)
	for side: int in [-1, 1]:
		var x: int = ex + side * 3 + (1 if side < 0 else 0)
		if sleep > 0.5 or limp > 0.8:
			B.rect(img, x - 1, ey + 1, 3, 1, _chitin[0])
		elif int(p.get("eyes", 0)) == 2:
			B.line(img, Vector2(x - 1, ey), Vector2(x + 1, ey + 2), cap[0])
			B.line(img, Vector2(x - 1, ey + 2), Vector2(x + 1, ey), cap[0])
		else:
			B.rect(img, x - 2, ey - 1, 4, 4, _chitin[0])
			B.rect(img, x - 1, ey, 2, 2, lime_b if hot else amber_b)
			B.px(img, x - 1 if side < 0 else x, ey - 1, _chitin[0])
			B.px(img, x if side < 0 else x - 1, ey + 2, amber_b)
	var gape: int = 2 + roundi(_f(p, "gape") * 5.0 + hurt * 2.0)
	if sleep < 0.5:
		B.rect(img, ex - 3, ey + 4, 6, gape, Color("#3a0a18"))
		for k: int in range(gape):
			if k % 2 == 0:
				B.px(img, ex - 3, ey + 4 + k, Color("#fff0d0"))
				B.px(img, ex + 2, ey + 4 + k, Color("#fff0d0"))
		B.px(img, ex - 1, ey + 4, Color("#fff0d0"))
		B.px(img, ex + 1, ey + 4, Color("#fff0d0"))

	# Sombrero real: láminas encendidas, cúpula, moteado y corona de púas
	var cy: float = 16.0 + dy * 1.12 - 1.4 - wave * 0.8 * (1.0 - move) - burst * 2.0 + sleep * 3.0 + limp * 2.0
	var puff: float = charge * 2.0 - burst * 1.2 - sleep * 1.0 + limp * 1.6
	var flat: float = 7.4 - puff * 0.5 + burst * 0.8 - limp * 1.8
	var cap_x: float = cx - move * 0.6 - dash * 7.0 + sin(spin * TAU) * 0.8
	B.blob(img, cap_x, cy + 5.4, 15.2 + puff, 4.2, cap, -0.35)
	if sleep < 0.5:
		B.disc(img, cap_x, cy + 5.8, 13.2 + puff, 3.0, amber_b if hot else amber)
	for i: int in range(-4, 5):
		B.line(img, Vector2(cap_x + float(i) * 3.0, cy + 4.0), Vector2(cap_x + float(i) * 2.4, cy + 8.0), cap[0])
	B.blob(img, cap_x, cy, 16.6 + puff, flat, cap)
	for s: Vector3 in [Vector3(-8.0, -0.6, 2.4), Vector3(7.4, -1.4, 2.6), Vector3(-0.6, -3.6, 2.2), Vector3(-12.6, 2.8, 1.5), Vector3(12.6, 2.6, 1.5), Vector3(1.6, 2.6, 1.6), Vector3(-4.2, 3.6, 1.0)]:
		var spot: Array[Color] = [Color("#7a1c70") if p2 else Color("#b8601c"), amber, amber_b, lime_b]
		# Con spin las motas recorren la cúpula: el sombrero gira de verdad
		var u: float = s.x
		var size: float = s.z
		if spin > 0.0:
			var a: float = asin(clampf(s.x / 15.0, -1.0, 1.0)) + spin * TAU
			if cos(a) < -0.1:
				continue
			u = sin(a) * 15.0
			size *= 0.45 + 0.55 * absf(cos(a))
		B.blob(img, cap_x + u, cy + s.y, size, s.z * 0.8, spot, 0.5 if hot else 0.1)
	if p2:
		# La cúpula se ha rajado en unas segundas fauces con un ojo dentro
		var open: float = 1.6 + charge * 1.6 + burst * 1.4 + 0.5 * absf(wave)
		B.disc(img, cap_x + 1.0, cy - 0.6, 7.6, open + 0.8, Color("#22061f"))
		B.disc(img, cap_x + 1.0, cy - 0.6, 1.9, minf(1.9, open), lime if limp < 0.5 else cap[1])
		B.px(img, roundi(cap_x + 1.0), roundi(cy - 0.6), Color("#22061f"))
		for i: int in range(-3, 4):
			B.px(img, roundi(cap_x + 1.0 + float(i) * 2.0), roundi(cy - 0.8 - open), Color("#fff0d0"))
			B.px(img, roundi(cap_x + float(i) * 2.0), roundi(cy - 0.2 + open), Color("#fff0d0"))
	for i: int in range(-3 if p2 else -2, 4 if p2 else 3):
		var base := Vector2(cap_x + float(i) * 2.6, cy - 6.2 + absf(float(i)) * 0.5)
		var spike: float = (-6.0 if p2 else -3.6) - charge * 1.6
		B.line(img, base, base + Vector2(float(i) * (1.0 if p2 else 0.6) - move * 0.6 - dash * 3.0, spike + absf(float(i)) * 0.7), amber_b if i % 2 == 0 else amber)
	B.outline(img)

	if sleep < 0.5:
		for i: int in range(4 + roundi(charge * 6.0 + burst * 14.0)):
			var a: float = float(i) * 2.4 + t * TAU * 0.5 + spin * TAU
			var r: float = 15.0 + fposmod(float(i) * 3.7 + t * 9.0, 7.0) + burst * 6.0
			B.px(img, roundi(cap_x + cos(a) * r), roundi(cy - 2.0 + sin(a) * r * 0.62), lime if i % 2 == 0 else amber_b)
	if dash > 0.5:
		for i: int in range(5):
			var y: float = 30.0 + float(i) * 5.0
			B.line(img, Vector2(2.0 + float(i % 3) * 4.0, y), Vector2(9.0 + float(i % 2) * 5.0, y), amber_b if i % 2 == 0 else amber)
	return img


## Coloso de Escoria. Lienzo 88x68. tuck: piernas recogidas en el aire; slam: chispas al golpear.
static func colossus(p: Dictionary) -> Image:
	var img: Image = B.canvas(88, 68)
	var p2: bool = p.has("p2")
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var charge: float = _f(p, "charge")
	var burst: float = _f(p, "burst")
	var hurt: float = _f(p, "hurt")
	var sleep: float = _f(p, "sleep")
	var limp: float = _f(p, "limp")
	var sink: float = _f(p, "sink") + sleep * 0.9 + limp * 1.1
	var rise: float = _f(p, "rise")
	var tuck: float = _f(p, "tuck")
	var slam: float = _f(p, "slam")
	var cold: bool = sleep > 0.5 or limp > 0.85
	var magma_d := Color("#8f1e0d") if not cold else Color("#2c1512")
	var magma := Color("#eb5414") if not cold else Color("#4e2018")
	var magma_b := Color("#ffad29") if not cold else Color("#7a2f1a")
	var core := Color("#fff4a3") if not cold else Color("#a8481e")
	if p2 and not cold:
		magma_d = Color("#c22a0c")
		magma = Color("#ff7a1c")
		magma_b = Color("#ffd24a")
		core = Color("#ffffff")
	var brass := Color("#c08a30")
	var brass_b := Color("#f2c252")
	var wave: float = sin(t * TAU) * (1.0 - limp)
	var ox: float = 42.0
	var cx: float = ox + _f(p, "lean") + wave * 1.2 * move
	var dy: float = 14.0 + wave * 0.7 * (1.0 - move) + absf(cos(t * TAU)) * 1.6 * move + sink * 8.0 - rise + hurt
	var g: int = 66
	var heat: Color = magma_b if charge + burst > 0.5 else magma

	# Piernas de pilar
	for side: int in [-1, 1]:
		var ph: float = t + (0.5 if side > 0 else 0.0)
		var up: int = roundi(maxf(0.0, sin(ph * TAU)) * 3.0 * move + rise * 0.8 + tuck * 5.0)
		var fx: int = roundi(ox + float(side) * (6.0 + sink * 3.0 + slam * 2.0) + cos(ph * TAU) * 2.0 * move)
		var hip: int = mini(g - 7 - up, roundi(38.0 + dy))
		B.rect(img, fx - 4, hip, 8, g - 2 - up - hip, _iron[0])
		B.rect(img, fx - 3, hip, 5, g - 3 - up - hip, _iron[1])
		B.rect(img, fx - 3, hip, 2, g - 4 - up - hip, _iron[2])
		B.rect(img, fx - 2, hip + 4, 4, 2, heat)
		if p2:
			B.line(img, Vector2(fx + 1, hip + 1), Vector2(fx - 2, g - 5 - up), magma)
		B.rect(img, fx - 5, g - 3 - up, 10, 3, _iron[1])
		B.rect(img, fx - 5, g - 3 - up, 9, 1, _iron[3])

	# Brazo izquierdo: por detrás del torso en reposo, por delante cuando lanza
	var sl := Vector2(cx - 12.0, 24.0 + dy)
	var fist: Vector2 = sl + _v(p, "l", Vector2(-3.0 - wave * move * 2.0, 10.0 + wave * 0.8)) + Vector2(-3.0, -5.0) * hurt
	fist.y = minf(fist.y, float(g) - 5.0)
	var fr: float = 4.0 + (1.0 if p2 else 0.0) + _f(p, "fist") * 1.6
	var forward: bool = fist.x > cx - 6.0
	var molten: Array[Color] = [_iron[0], magma if p2 or _f(p, "fist") > 0.4 else _iron[2], heat, core]
	if not forward:
		_fist(img, sl, fist, fr, magma_d if p2 else _iron[0], magma if p2 else _iron[1], molten)

	# Torso con horno
	B.blob(img, cx, 30.0 + dy, 13.0, 11.0, _iron)
	if p2:
		for c: Array in [[-10, -4, -6, 3], [-6, 3, -9, 8], [9, -6, 6, 0], [6, 0, 10, 6], [4, 8, 8, 10]]:
			B.line(img, Vector2(cx + float(c[0]), 30.0 + dy + float(c[1])), Vector2(cx + float(c[2]), 30.0 + dy + float(c[3])), magma_b)
	B.rect(img, roundi(cx) - 10, roundi(37.0 + dy), 20, 3, Color("#8c5c1c"))
	B.rect(img, roundi(cx) - 10, roundi(37.0 + dy), 19, 1, brass_b)
	B.rect(img, roundi(cx) - 3, roundi(39.0 + dy), 6, 5, _iron[0])
	B.rect(img, roundi(cx) - 2, roundi(40.0 + dy), 4, 3, heat)
	var r: float = 5.0 + wave * 0.5 + charge * 1.6 + burst * 1.0 + (1.4 if p2 else 0.0)
	B.disc(img, cx, 30.0 + dy, r + 1.0, r, _iron[0])
	B.disc(img, cx, 30.0 + dy, r, r * 0.86, magma_d)
	B.disc(img, cx, 30.4 + dy, r - 1.2, r * 0.66, magma)
	B.disc(img, cx, 31.0 + dy, r - 2.4, r * 0.44, magma_b)
	B.disc(img, cx, 31.4 + dy, 1.4 + charge, 1.0 + charge, core)
	if not p2:
		for gx: int in [-3, 0, 3]:
			B.line(img, Vector2(cx + float(gx), 30.0 + dy - r + 1.0), Vector2(cx + float(gx), 30.0 + dy + r - 1.0), _iron[0])
	else:
		# La rejilla ha reventado: quedan dos barrotes doblados
		B.line(img, Vector2(cx - 4.0, 30.0 + dy - r + 1.0), Vector2(cx - 6.0, 29.0 + dy), _iron[0], 2)
		B.line(img, Vector2(cx + 4.0, 30.0 + dy + r - 2.0), Vector2(cx + 7.0, 32.0 + dy), _iron[0], 2)

	if forward:
		_fist(img, sl, fist, fr, magma_d if p2 else _iron[0], magma if p2 else _iron[1], molten)

	# Hombreras con grietas y púas
	for side: int in [-1, 1]:
		var sx: float = cx + float(side) * 13.0
		var sy: float = 23.0 + dy
		if p2 and side < 0:
			for k: int in range(3):
				var lick: float = fposmod(t * 2.0 + float(k) * 0.33, 1.0)
				B.disc(img, sx - 2.0 + float(k) * 2.4, sy - 2.0 - lick * 6.0, 2.2 - lick * 1.4, 2.6 - lick * 1.4, [core, magma_b, magma][mini(2, int(lick * 3.0))])
			B.blob(img, sx, sy, 4.6, 3.8, [magma_d, magma, magma_b, core])
			continue
		for k: int in range(2):
			var q := Vector2(sx + float(side) * (1.0 + float(k) * 3.0), sy - 3.0 + float(k))
			B.line(img, q, q + Vector2(float(side) * 2.4, -4.0 + float(k)), brass_b if k == 0 else brass, 2 if k == 0 else 1)
		B.blob(img, sx, sy, 6.4, 5.2, _iron)
		B.line(img, Vector2(sx - 3.0, sy), Vector2(sx, sy + 2.0), heat)
		B.line(img, Vector2(sx, sy + 2.0), Vector2(sx + 3.0, sy + 1.0), heat)

	# Yelmo con cuernos (llamas en fase 2)
	var hx: float = cx + 0.5 + _f(p, "head") - hurt * 2.0
	var hy: float = 17.0 + dy + (1.0 if move > 0.0 and cos(t * TAU * 2.0) > 0.0 else 0.0) + sink * 1.5 + sleep * 3.0 + limp * 3.0
	for side: int in [-1, 1]:
		var h0 := Vector2(hx + float(side) * 5.5, hy - 2.0)
		var h1: Vector2 = h0 + Vector2(float(side) * 4.0, -2.0)
		B.line(img, h0, h1, Color("#8c5c1c"), 3)
		var tip: Vector2 = h1 + Vector2(float(side) * 1.4, -5.0 - (4.0 + wave if p2 else 0.0))
		B.line(img, h1, tip, magma if p2 else brass, 2)
		B.px(img, roundi(tip.x), roundi(tip.y - 1.0), core)
	B.blob(img, hx, hy, 7.0, 6.6, _iron)
	if p2 and not cold:
		for k: int in range(-2, 3):
			var lick: float = 3.0 + 3.0 * absf(sin(t * TAU + float(k) * 1.7)) + charge * 3.0
			B.line(img, Vector2(hx + float(k) * 2.0, hy - 5.0), Vector2(hx + float(k) * 2.0 - move * 2.0, hy - 5.0 - lick), magma_b if k % 2 == 0 else magma, 2)
	B.rect(img, roundi(hx) - 5, roundi(hy) + 4, 11, 2, _iron[0])
	B.rect(img, roundi(hx) - 5, roundi(hy) - 1, 11, 3, Color("#1a0c0a"))
	if cold:
		B.rect(img, roundi(hx) - 3, roundi(hy), 2, 1, magma_d)
		B.rect(img, roundi(hx) + 2, roundi(hy), 2, 1, magma_d)
	elif int(p.get("eyes", 0)) == 2:
		B.rect(img, roundi(hx) - 3, roundi(hy), 2, 1, magma)
		B.rect(img, roundi(hx) + 2, roundi(hy) - 1, 2, 1, magma)
	else:
		for side: int in [-2, 3]:
			B.rect(img, roundi(hx) + side - 1, roundi(hy) - 1 + (1 if charge <= 0.0 else 0), 3, 1 if charge <= 0.0 else 2, magma_b)
			B.px(img, roundi(hx) + side, roundi(hy), core)
	for vx: int in [-3, -1, 1, 3]:
		B.px(img, roundi(hx) + vx, roundi(hy) + 4, heat)

	# Brazo derecho y martillo de forja
	var sr := Vector2(cx + 13.0, 24.0 + dy)
	var hand: Vector2 = sr + _v(p, "r", Vector2(4.0 + wave * move * 2.0, 10.0 - wave * 0.8)) + Vector2(3.0, -4.0) * hurt
	var ang: float = _f(p, "ra", 1.45 + wave * 0.06)
	hand.y = minf(hand.y, float(g) - 6.0)
	B.line(img, sr, hand, _iron[0], 5)
	B.line(img, sr + Vector2(0.0, -1.0), hand, _iron[1], 3)
	var neck: Vector2 = _at(hand, ang, 10.0)
	if neck.y > float(g) - 4.0:
		neck.y = float(g) - 4.0
	B.line(img, _at(hand, ang + PI, 5.0), neck, Color("#8c5c1c"), 2)
	B.line(img, _at(hand, ang + PI, 5.0), neck, brass_b)
	var across: Vector2 = Vector2(cos(ang + PI * 0.5), sin(ang + PI * 0.5)) * 4.4
	B.line(img, neck - across, neck + across, _iron[0], 8)
	B.line(img, neck - across, neck + across, _iron[2], 6)
	B.line(img, neck - across, neck + across, magma, 3)
	B.line(img, neck - across * 0.6, neck + across * 0.6, core if charge + burst > 0.4 or p2 else magma_b, 2 if p2 else 1)
	B.rect(img, roundi(hand.x) - 3, roundi(hand.y) - 3, 6, 6, _iron[1])
	B.rect(img, roundi(hand.x) - 3, roundi(hand.y) - 3, 5, 1, _iron[3])
	img.fill_rect(Rect2i(0, g, 88, 2), Color.TRANSPARENT)
	B.outline(img)

	# Ascuas por los respiraderos
	if not cold:
		for i: int in range(4 + roundi((charge + burst) * 8.0) + (4 if p2 else 0)):
			var a: float = fposmod(t + float(i) * 0.37, 1.0)
			var ex: float = hx + sin(float(i) * 2.3) * (6.0 + float(i % 3) * 4.0) + sin(a * 6.0 + float(i)) * 1.5
			B.px(img, roundi(ex), roundi(hy - 5.0 - a * 11.0), [core, magma_b, magma][mini(2, int(a * 3.0))])
	if slam > 0.1:
		for i: int in range(11):
			var d: float = float(i) / 10.0
			B.line(img, Vector2(neck.x - 9.0 + d * 18.0, 64.0), Vector2(neck.x - 15.0 + d * 30.0, 62.0 - sin(d * PI) * 12.0 * slam - float(i % 2) * 3.0), magma_b if i % 2 == 0 else core)
	return img


static func _fist(img: Image, from: Vector2, to: Vector2, r: float, dark: Color, mid: Color, c: Array[Color]) -> void:
	B.line(img, from, to, dark, 5)
	B.line(img, from + Vector2(0.0, -1.0), to, mid, 3)
	B.disc(img, to.x, to.y, r + 0.6, r, c[0])
	B.disc(img, to.x - 0.5, to.y - 0.6, r - 0.6, r - 1.0, c[1])
	B.rect(img, roundi(to.x) - 3, roundi(to.y), 7, 2, c[2])
	B.rect(img, roundi(to.x) - 1, roundi(to.y), 2, 1, c[3])


## Serafín Criogénico. Lienzo 92x66. flap: batir de alas; spread: alas abiertas de par en par;
## fold: se envuelve en ellas; aura: halo encendido.
static func seraph(p: Dictionary) -> Image:
	var img: Image = B.canvas(92, 66)
	var p2: bool = p.has("p2")
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var charge: float = _f(p, "charge")
	var burst: float = _f(p, "burst")
	var hurt: float = _f(p, "hurt")
	var limp: float = _f(p, "limp")
	var sleep: float = _f(p, "sleep")
	var fold: float = maxf(_f(p, "fold"), sleep * 0.9)
	var spread: float = _f(p, "spread")
	var ice: Array[Color] = _ice2 if p2 else _ice
	var cyan := Color("#ff8cf0") if p2 else Color("#54f0ff")
	var white := Color("#f0fcff")
	var beat: float = sin(t * TAU) * (1.0 - limp) * (1.0 - fold)
	var cx: float = 45.5 + _f(p, "lean") + move * 1.0
	var dy: float = 11.0 - beat * 1.6 + _f(p, "sink") * 6.0 - _f(p, "rise") + sleep * 6.0 + limp * 9.0
	var sway: float = cos(t * TAU) * 1.4 * (1.0 - fold) - move * 4.0 - _f(p, "drag") * 5.0 + hurt * 3.0

	# Pares de alas: el brazo del ala bate y las plumas de cristal lo siguen con retraso.
	# En fase 2 brota un tercer par, corto y afilado.
	for pass_i: int in range(3 if p2 else 2):
		var pair: int = (2 if p2 else 1) - pass_i
		for side: int in [-1, 1]:
			var fs: float = float(side)
			var flap: float = sin(t * TAU - float(pair) * 0.8) * (1.0 - spread * 0.8) + _f(p, "flap") + spread * 1.3 - hurt - limp * 2.4
			var late: float = sin(t * TAU - float(pair) * 0.8 - 0.9) * (1.0 - spread * 0.8) + _f(p, "late")
			var size: float = [1.0, 0.72, 0.56][pair]
			var root := Vector2(cx + fs * 3.0, 21.5 + float(pair) * (5.0 if pair < 2 else 1.0) + dy)
			var wrist: Vector2 = root + Vector2(fs * (9.5 + spread * 2.0) * size, (-6.5 - flap * 3.0) * size + float(pair % 2) * 3.0 - (7.0 if pair == 2 else 0.0))
			var tip: Vector2 = wrist + Vector2(fs * (11.0 + spread * 3.0) * size, (-0.5 - late * 4.0 - spread * 4.0) * size)
			# Plegadas: las alas se cierran sobre el cuerpo como un capullo
			wrist = wrist.lerp(root + Vector2(fs * 5.0, 2.0 + float(pair) * 3.0), fold)
			tip = tip.lerp(root + Vector2(-fs * 2.0, 15.0 + float(pair) * 4.0), fold)
			for k: int in range(10, -1, -1):
				var s: float = float(k) / 10.0
				var base: Vector2 = root.lerp(wrist, s * 2.0) if s < 0.5 else wrist.lerp(tip, s * 2.0 - 1.0)
				var a: float = lerpf(1.45, 0.30 - spread * 0.35, s) - late * 0.22
				a = lerpf(a, 1.5, maxf(fold, limp * 0.7))
				var length: float = (6.0 + sin(s * PI) * (6.0 + spread * 2.0) + s * 2.5) * size
				if p2 and k % 3 == 0:
					length += 3.5
				var end: Vector2 = base + Vector2(cos(a) * fs, sin(a)) * length
				B.line(img, base, end, (ice[1] if k % 2 == 0 else ice[2].darkened(0.18)).darkened(0.12 if pair == 0 else 0.28), 2)
				B.px(img, roundi(end.x), roundi(end.y), ice[2] if charge + burst < 0.5 else ice[3])
				if k % 2 == 1:
					B.line(img, base + Vector2(0.0, 1.0), base.lerp(end, 0.6), ice[0])
			B.line(img, root, wrist, ice[3], 2)
			B.line(img, wrist, tip, ice[3], 2 if pair == 0 else 1)
			B.rect(img, roundi(wrist.x) - 1, roundi(wrist.y) - 1, 2, 2, white)

	# Halo; en fase 2 está partido en tres esquirlas que giran
	var halo := Vector2(cx, 13.0 + dy - charge * 1.0)
	var aura: float = charge + _f(p, "aura")
	if sleep < 0.5 and limp < 0.6:
		for i: int in range(26):
			if p2 and i % 9 >= 6:
				continue
			var a: float = float(i) * TAU / 26.0 + t * TAU / (3.0 if p2 else 11.0)
			var rr: float = 1.0 + aura * 0.18 + (0.22 if p2 else 0.0)
			var c: Color = white if i % 2 == 0 or aura > 0.5 else cyan
			B.px(img, roundi(halo.x + cos(a) * 8.0 * rr), roundi(halo.y + sin(a) * 5.4 * rr), c)
			if p2 and i % 9 == 2:
				B.line(img, halo + Vector2(cos(a) * 9.0, sin(a) * 6.4), halo + Vector2(cos(a) * 14.0, sin(a) * 10.0), cyan)

	# Vestidura y esquirlas inferiores
	for i: int in range(20):
		var v: float = float(i) / 19.0
		var mid: float = cx + sway * v * v
		var half: float = 3.8 + sin(v * PI * 0.8) * 2.6 - v * 3.6
		var y: int = roundi(25.0 + dy) + i
		if y >= 65:
			break
		for x: int in range(roundi(mid - half), roundi(mid + half)):
			var u: float = (float(x) + 0.5 - mid) / maxf(1.0, half)
			B.px(img, x, y, ice[0] if u > 0.55 else (_silver[2] if absf(u) < 0.22 else (ice[2] if u < -0.45 else ice[1])))
	for i: int in range(6 if p2 else 4):
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var tier: float = float(i / 2)
		var top := Vector2(cx + side * (5.5 + tier * 2.4) + sway * 0.4, 32.0 + dy + tier * 2.0 + sin(t * TAU + float(i) * 1.6) * 1.2)
		var low: Vector2 = top + Vector2(side * 1.2 + sway * 0.3, 7.0 - tier)
		B.line(img, top, low, ice[2], 2)
		B.line(img, top, low, white)

	# Peto y núcleo
	B.blob(img, cx, 23.5 + dy, 6.4, 4.6, _silver)
	var core_r: float = 1.8 + charge * 1.2 + burst * 0.6
	B.disc(img, cx, 25.0 + dy, core_r + 0.8, core_r + 0.8, ice[0])
	B.disc(img, cx, 25.0 + dy, core_r, core_r, cyan if limp < 0.8 else ice[0])
	B.rect(img, roundi(cx) - 1, roundi(24.4 + dy), 2, 1, Color.WHITE)
	# Cabeza y cresta
	var hd := Vector2(cx + 0.5 - hurt * 1.5 + _f(p, "head"), 14.5 + dy + sleep * 3.0 + limp * 3.0)
	B.line(img, hd + Vector2(0.0, -4.0), hd + Vector2(-0.6 - move, -11.0 - (2.0 if p2 else 0.0)), cyan, 2)
	for side: int in [-1, 1]:
		B.line(img, hd + Vector2(3.0 * side, -3.0), hd + Vector2(5.0 * side - move, -8.0), ice[2])
		if p2:
			B.line(img, hd + Vector2(4.0 * side, -1.0), hd + Vector2(8.0 * side - move, -5.0), ice[3])
	B.blob(img, hd.x, hd.y, 4.2, 4.8, _silver)
	B.rect(img, roundi(hd.x) - 3, roundi(hd.y) - 1, 7, 2, ice[0])
	if p2:
		# Media máscara rota: asoma un ojo de luz
		B.rect(img, roundi(hd.x), roundi(hd.y) - 3, 4, 6, Color("#1a1440"))
		B.line(img, hd + Vector2(0.0, -4.0), hd + Vector2(1.0, 3.0), ice[3])
	if sleep > 0.5 or limp > 0.8:
		B.rect(img, roundi(hd.x) - 2, roundi(hd.y), 5, 1, ice[1])
	elif int(p.get("eyes", 0)) == 2:
		B.rect(img, roundi(hd.x) - 2, roundi(hd.y), 2, 1, cyan)
		B.rect(img, roundi(hd.x) + 2, roundi(hd.y) - 1, 1, 1, cyan)
	else:
		B.rect(img, roundi(hd.x) - 2, roundi(hd.y) - 1, 2, 1 + roundi(charge), white)
		B.rect(img, roundi(hd.x) + 1, roundi(hd.y) - 1, 2, 2 if p2 else 1 + roundi(charge), cyan if p2 else white)

	# Brazos y lanza de escarcha
	var sr := Vector2(cx + 5.0, 23.0 + dy)
	var hand: Vector2 = sr + _v(p, "r", Vector2(2.0, 5.0))
	var ang: float = _f(p, "ra", -0.82 + beat * 0.04)
	var sl := Vector2(cx - 5.0, 23.0 + dy)
	if fold < 0.6:
		B.line(img, sl, sl + _v(p, "l", Vector2(-2.0, 6.0)) + Vector2(0.0, -4.0) * hurt, _silver[1], 2)
		B.line(img, sr, hand, _silver[1], 2)
		var head: Vector2 = _at(hand, ang, 14.0)
		B.line(img, _at(hand, ang + PI, 11.0), head, ice[1], 2)
		B.line(img, _at(hand, ang + PI, 11.0), head, _silver[2])
		var n := Vector2(-sin(ang), cos(ang))
		var blade: float = 7.0 + charge * 2.0 + (2.0 if p2 else 0.0)
		for w: int in [2, 1]:
			B.line(img, head + n * float(w), _at(head, ang, blade), cyan if w == 2 else white)
			B.line(img, head - n * float(w), _at(head, ang, blade), ice[2] if w == 2 else white)
		B.line(img, head - n * 3.0, head + n * 3.0, _silver[3])
		B.rect(img, roundi(hand.x) - 1, roundi(hand.y) - 1, 3, 3, _silver[2])
	B.outline(img)

	if fold > 0.5 and _f(p, "sleep") < 0.5:
		for i: int in range(10):
			var a: float = float(i) * TAU / 10.0 + t * TAU
			B.px(img, roundi(cx + cos(a) * 15.0 * (1.4 - fold)), roundi(28.0 + dy + sin(a) * 22.0 * (1.4 - fold)), white)
	for i: int in range(0 if sleep > 0.5 else 3 + roundi(charge * 6.0 + burst * 8.0)):
		var a: float = float(i) * 2.1 + t * TAU
		var r: float = 14.0 + float(i % 4) * 3.0 + burst * 5.0
		var q := Vector2i(roundi(cx + cos(a) * r), roundi(24.0 + dy + sin(a) * r * 0.8))
		B.px(img, q.x, q.y, white)
		if i % 3 == 0:
			for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				B.px(img, q.x + d.x, q.y + d.y, Color(cyan, 0.8))
	return img


## Arconte Crono-Viscoso. Lienzo 84x66. r / l: guanteletes flotantes (desde su sitio en reposo);
## core: tamaño del reloj; claw: estela del zarpazo; spin: velocidad de las agujas.
static func archon(p: Dictionary) -> Image:
	var img: Image = B.canvas(84, 66)
	var p2: bool = p.has("p2")
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var charge: float = _f(p, "charge")
	var burst: float = _f(p, "burst")
	var hurt: float = _f(p, "hurt")
	var sleep: float = _f(p, "sleep")
	var limp: float = _f(p, "limp")
	var void_c := Color("#e0367a") if p2 else Color("#8f3de6")
	var void_b := Color("#ff9ac8") if p2 else Color("#cc8cff")
	var gold_d := Color("#a8741e")
	var gold := Color("#ffdc6b")
	var cyan_d := Color("#169fb5")
	var cyan := Color("#4ef2ff")
	var white := Color("#e3ffff")
	if sleep > 0.5 or limp > 0.85:
		cyan = Color("#2a5a68")
		cyan_d = Color("#1c3a48")
	var wave: float = sin(t * TAU) * (1.0 - limp)
	var cx: float = 41.5 + _f(p, "lean") + move * 1.0
	var dy: float = 14.0 + wave * 1.4 * (1.0 - sleep) + _f(p, "sink") * 6.0 - _f(p, "rise") + sleep * 6.0 + limp * 9.0
	var sway: float = cos(t * TAU) * 1.4 - move * 4.0 + hurt * 3.0 - _f(p, "drag") * 5.0

	if p2 and limp < 0.6:
		# El reloj se le ha salido del pecho: gran esfera partida a la espalda
		var big := Vector2(cx, 22.0 + dy)
		for i: int in range(48):
			if i % 12 >= 10:
				continue
			var a: float = float(i) * TAU / 48.0 + t * TAU / 4.0
			B.rect(img, roundi(big.x + cos(a) * 19.0), roundi(big.y + sin(a) * 17.0), 2 if i % 4 == 0 else 1, 2 if i % 4 == 0 else 1, gold if i % 4 == 0 else void_c)

	# Manto y zarcillos viscosos que serpentean (más largos y sueltos en fase 2)
	var lanes: int = 9 if p2 else 7
	for i: int in range(lanes):
		var u: float = float(i) - float(lanes - 1) * 0.5
		var root := Vector2(cx + u * 2.5, 33.0 + dy)
		var prev: Vector2 = root
		var length: int = 11 - int(absf(u) * 1.5) + (3 if p2 else 0)
		for k: int in range(1, length + 1):
			var v: float = float(k) / float(length)
			var q := Vector2(root.x + sway * v * v + sin(t * TAU + float(k) * 0.55 + u) * (2.4 if p2 else 1.5) * v + u * burst * 1.4 * v, minf(64.0, root.y + float(k)))
			B.line(img, prev, q, _obsidian[1 if (i & 1) == 0 else 0], 2 if v < 0.65 else 1)
			prev = q
		B.px(img, roundi(prev.x), roundi(prev.y), cyan if (i & 1) == 0 else void_b)
	B.blob(img, cx + sway * 0.15, 31.0 + dy, 10.0, 8.0, _obsidian)
	B.line(img, Vector2(cx - 7.0, 28.0 + dy), Vector2(cx - 2.0, 37.0 + dy), gold_d)
	B.line(img, Vector2(cx + 7.0, 28.0 + dy), Vector2(cx + 2.0, 37.0 + dy), gold_d)

	# Torso y hombros
	B.blob(img, cx, 21.5 + dy, 12.6, 5.4, _obsidian, 0.12)
	for side: int in [-1, 1]:
		var fs: float = float(side)
		B.line(img, Vector2(cx + fs * 11.0, 20.0 + dy), Vector2(cx + fs * 5.0, 24.0 + dy), gold)
		for k: int in range(3 if p2 else 1):
			var base := Vector2(cx + fs * (10.0 - float(k) * 2.4), 18.0 + dy)
			var tip: Vector2 = base + Vector2(fs * 3.0, -4.0 - charge * 1.5 - (3.0 if p2 else 0.0) + float(k))
			B.line(img, base, tip, _obsidian[2], 2)
			B.px(img, roundi(tip.x), roundi(tip.y - 1.0), void_b)
	B.rect(img, roundi(cx) - 6, roundi(21.0 + dy), 12, 11, _obsidian[0])
	B.rect(img, roundi(cx) - 5, roundi(21.0 + dy), 10, 1, gold)
	B.rect(img, roundi(cx) - 5, roundi(31.0 + dy), 10, 1, gold_d)

	# Núcleo-reloj: esfera con agujas que giran
	var r: float = 4.4 + wave * 0.4 + _f(p, "core") * 3.4 + (0.8 if p2 else 0.0)
	var core := Vector2(cx, 26.0 + dy)
	B.disc(img, core.x, core.y, r + 0.8, r + 0.8, void_b if charge + burst > 0.5 else void_c)
	B.disc(img, core.x, core.y, r - 0.4, r - 0.4, cyan_d)
	B.disc(img, core.x, core.y, r - 1.8, r - 1.8, cyan)
	var spin: float = t * TAU + _f(p, "spin") * TAU
	if sleep < 0.5:
		B.line(img, core - Vector2(0.5, 0.5), _at(core - Vector2(0.5, 0.5), spin, r - 1.6), white)
	B.line(img, core - Vector2(0.5, 0.5), _at(core - Vector2(0.5, 0.5), spin * 2.0 + 2.0, r - 2.4), _obsidian[0])

	# Cabeza, visor y corona levitante
	var hd := Vector2(cx + 0.5 - hurt * 1.5 + _f(p, "head"), 14.5 + dy + sleep * 4.0 + limp * 4.0)
	for i: int in range(-7, 8):
		var a: float = float(i) * 0.22 - PI * 0.5
		B.px(img, roundi(hd.x + cos(a) * 8.0), roundi(hd.y - 0.5 + sin(a) * 6.4), cyan if (i & 1) == 0 or charge > 0.5 else gold_d)
	B.blob(img, hd.x, hd.y, 4.6, 5.0, _obsidian, 0.25)
	B.rect(img, roundi(hd.x) - 4, roundi(hd.y) - 1, 8, 3, Color("#120a20"))
	if sleep > 0.5 or limp > 0.85:
		B.rect(img, roundi(hd.x) - 3, roundi(hd.y), 6, 1, cyan_d)
	elif int(p.get("eyes", 0)) == 2:
		B.line(img, hd + Vector2(-3.0, -1.0), hd + Vector2(-1.0, 1.0), void_b)
		B.line(img, hd + Vector2(3.0, -1.0), hd + Vector2(1.0, 1.0), void_b)
	else:
		var hot: Color = white if charge + burst > 0.4 else cyan
		B.rect(img, roundi(hd.x) - 3, roundi(hd.y) - 1, 2, 1, hot)
		B.rect(img, roundi(hd.x) + 1, roundi(hd.y) - 1, 2, 1, hot)
		B.rect(img, roundi(hd.x) - 2, roundi(hd.y), 1, 1, void_b)
		B.rect(img, roundi(hd.x) + 1, roundi(hd.y), 1, 1, void_b)
	# La corona cae sobre la frente al dormir y salta con cada golpe
	var crown: float = hd.y - 7.0 + (cos(t * TAU) * 0.9 - charge * 2.0 - hurt * 2.5) * (1.0 - sleep) + sleep * 3.0 - _f(p, "lift") * 4.0
	B.line(img, Vector2(hd.x - 5.0, crown + 1.0), Vector2(hd.x + 4.0, crown + 1.0), gold_d)
	for i: int in range(5):
		var u: float = float(i) - 2.0
		var foot := Vector2(hd.x - 0.5 + u * (2.3 + (0.9 if p2 else 0.0)), crown + absf(u) * 0.3)
		B.line(img, foot, foot + Vector2(u * 0.8, -4.0 - (3.0 if p2 else 0.0) + absf(u) * 0.6), [void_b, cyan, gold, cyan, void_b][i], 2 if i == 2 else 1)

	# Guanteletes flotantes, unidos por un hilo de energía. En fase 2 son cuatro.
	for pair: int in range(1 if p2 else 0, -1, -1):
		for side: int in [-1, 1]:
			var fside: float = float(side)
			var at := Vector2(cx + fside * 17.0, 27.0 + 14.0 + (dy - 14.0) * 0.6 + sin(t * TAU + fside * 1.3) * 1.8 * (1.0 - sleep) + sleep * 7.0 + limp * 14.0)
			var off: Vector2 = _v(p, "r" if side > 0 else "l", Vector2.ZERO)
			at += off + Vector2(fside * 3.0, -3.0) * hurt
			if pair == 1:
				at = Vector2(cx + fside * 22.0, 14.0 + dy) + off * 0.45 + Vector2(0.0, cos(t * TAU + fside) * 2.0 + limp * 20.0)
			at.y = minf(at.y, 60.0)
			var curl: float = _f(p, "grip")
			B.line(img, Vector2(cx + fside * 10.0, 23.0 + dy), at, cyan_d if charge + burst < 0.4 else cyan)
			var down: float = -1.0 if off.y < -10.0 else 1.0
			for f: int in range(3):
				var knuckle: Vector2 = at + Vector2(float(f - 1) * 2.0, 3.0 * down)
				B.line(img, knuckle, knuckle + Vector2(float(f - 1) * (0.8 + charge) + curl * 2.0 * fside, (4.0 - curl * 2.0) * down), cyan if f == 1 else void_b)
			B.blob(img, at.x, at.y, 3.6 if pair == 0 else 2.8, 4.4 if pair == 0 else 3.4, _obsidian, 0.2)
			B.rect(img, roundi(at.x) - 3, roundi(at.y) - 3, 6, 1, gold)
			B.px(img, roundi(at.x) - 1, roundi(at.y), void_b)
	B.outline(img)

	var claw: float = _f(p, "claw")
	if claw > 0.1:
		# Estela del zarpazo
		for k: int in range(3):
			var c: Color = [white, cyan, void_b][k]
			for i: int in range(16):
				var a: float = lerpf(-1.6, lerpf(-1.2, 0.7, claw), float(i) / 15.0)
				B.rect(img, roundi(cx + 6.0 + cos(a) * (22.0 - float(k) * 3.0)), roundi(26.0 + dy + sin(a) * (19.0 - float(k) * 3.0)), 2 if i > 7 else 1, 1, c)
	if sleep < 0.5:
		for i: int in range(4 + roundi(charge * 9.0 + burst * 6.0)):
			var a: float = float(i) * 1.9 - t * TAU
			var d: float = lerpf(24.0, 9.0, fposmod(t * 2.0 + float(i) * 0.31, 1.0)) if charge > 0.0 else 17.0 + float(i % 3) * 2.0 + burst * 8.0
			B.px(img, roundi(core.x + cos(a) * d), roundi(core.y + sin(a) * d * 0.75), cyan if i % 2 == 0 else void_b)
	return img
