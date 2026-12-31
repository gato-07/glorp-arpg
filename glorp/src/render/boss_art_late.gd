class_name BossArtLate
extends RefCounted
## Dibujo del Escorpión de Vidrio, la Reina de Ámbar y el Bibliotecario sin Fondo, con sus piezas
## sueltas (disparos y trozos de muro). Mismas claves de postura que BossArt; todos miran a la derecha.

const B := preload("res://src/render/pixel_brush.gd")

## Piezas que se piden por PixelArtFactory.
const PIECES: Array[String] = ["proj_glass", "proj_sting", "proj_page", "boss_wall_glass", "boss_wall_shelf"]

static var _glass: Array[Color] = [Color("#0c4458"), Color("#1c8a96"), Color("#4fdccf"), Color("#d6fff4")]
static var _glass2: Array[Color] = [Color("#4a1440"), Color("#a62a64"), Color("#ff6f74"), Color("#ffe6b8")]
static var _far: Array[Color] = [Color("#0a3044"), Color("#146474"), Color("#2fa6a6"), Color("#7fe6d8")]
static var _far2: Array[Color] = [Color("#341030"), Color("#741f4c"), Color("#c24a5c"), Color("#ffab90")]
static var _sand: Array[Color] = [Color("#8a4a58"), Color("#c98a86"), Color("#efc0a2"), Color("#ffe6c8")]
static var _amber: Array[Color] = [Color("#7a3208"), Color("#c8700e"), Color("#f6a81e"), Color("#ffe88a")]
static var _amber2: Array[Color] = [Color("#6a1010"), Color("#b8300e"), Color("#ff6a1a"), Color("#ffd04a")]
static var _chitin: Array[Color] = [Color("#22121c"), Color("#4a2620"), Color("#7e4426"), Color("#c0783a")]
static var _wax: Array[Color] = [Color("#a87a3a"), Color("#dcb05c"), Color("#f6dc92"), Color("#fff8d8")]
static var _wood: Array[Color] = [Color("#2c1620"), Color("#54301f"), Color("#855028"), Color("#c08444")]
static var _paper: Array[Color] = [Color("#a08a6a"), Color("#d8c69a"), Color("#f4e8c6"), Color("#fffdf0")]
static var _cloth: Array[Color] = [Color("#141230"), Color("#242450"), Color("#3a3f7c"), Color("#6470b4")]
static var _brass: Array[Color] = [Color("#5e3a1e"), Color("#a06a2a"), Color("#dca646"), Color("#ffe69a")]
const SPINES: Array[Color] = [Color("#a03a3a"), Color("#3a6a8a"), Color("#c89a3a"), Color("#4a7a4a"), Color("#7a4a8a"), Color("#d0b890"), Color("#2f4a7c")]


static func _f(p: Dictionary, k: String, def: float = 0.0) -> float:
	return float(p.get(k, def))


static func _v(p: Dictionary, k: String) -> Vector2:
	return p.get(k, Vector2.ZERO) as Vector2


static func _at(from: Vector2, angle: float, length: float) -> Vector2:
	return from + Vector2(cos(angle), sin(angle)) * length


static func _poly(img: Image, pts: Array[Vector2], c: Color) -> void:
	var lo := Vector2.INF
	var hi := -Vector2.INF
	for q: Vector2 in pts:
		lo = lo.min(q)
		hi = hi.max(q)
	var shape := PackedVector2Array(pts)
	for y: int in range(floori(lo.y), ceili(hi.y) + 1):
		for x: int in range(floori(lo.x), ceili(hi.x) + 1):
			if Geometry2D.is_point_in_polygon(Vector2(float(x) + 0.5, float(y) + 0.5), shape):
				B.px(img, x, y, c)


# Mezcla con lo que ya hay: alas y vidrio dejan ver lo de detrás.
static func _veil(img: Image, x: int, y: int, c: Color, a: float) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	var under: Color = img.get_pixel(x, y)
	img.set_pixel(x, y, Color(c, 1.0) if under.a < 0.1 else under.lerp(c, a))


# --- Escorpión de Vidrio ------------------------------------------------------------

## Lienzo 126x92, suelo en y=86. tip: desplaza el aguijón; cl / cr: pinza cercana y lejana; pinch:
## cuánto abre las pinzas; sub: 0..1 enterrado.
static func scorpion(p: Dictionary) -> Image:
	var img: Image = B.canvas(126, 92)
	var p2: bool = p.has("p2")
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var charge: float = _f(p, "charge")
	var burst: float = _f(p, "burst")
	var hurt: float = _f(p, "hurt")
	var sleep: float = _f(p, "sleep")
	var limp: float = _f(p, "limp")
	var off: bool = sleep > 0.5 or limp > 0.85
	var sub: float = maxf(_f(p, "sub"), sleep * 0.72)
	var skin: Array[Color] = _glass2 if p2 else _glass
	var back: Array[Color] = _far2 if p2 else _far
	var glow := Color("#7ffcec") if p2 else Color("#ff7aa0")
	var glow_b := Color("#f0fffb") if p2 else Color("#fff0dc")
	if off:
		glow = skin[1]
		glow_b = skin[2]
	var g: float = 86.0
	var breath: float = sin(t * TAU) * (1.0 - limp)
	var cx: float = 54.0 + _f(p, "lean")
	var dy: float = 12.0 + sub * 46.0 + _f(p, "sink") * 5.0 + limp * 9.0 + hurt * 2.0 + breath * 0.7
	var body := Vector2(cx, 51.0 + dy)

	_legs(img, 1, body, back, p, g, sub)

	# Pinza lejana, por detrás del cuerpo
	var pinch: float = _f(p, "pinch", 0.2) + breath * 0.05
	var far_hand: Vector2 = Vector2(cx + 38.0, 46.0 + dy) + _v(p, "cr") + Vector2(2.0, 14.0) * limp
	_claw(img, body + Vector2(18.0, -4.0), far_hand, pinch, back, glow, 0.86)

	# Cola: siete cuentas que suben por detrás y se curvan sobre la cabeza
	var tip: Vector2 = Vector2(cx + 17.0 + breath * 1.5, 13.0 + dy) + _v(p, "tip") + Vector2(-34.0, 34.0) * limp + Vector2(-20.0, 8.0) * sleep
	var root := Vector2(cx - 24.0, 52.0 + dy)
	var c1 := Vector2(cx - 50.0, 38.0 + dy + _v(p, "tip").y * 0.3)
	var c2: Vector2 = Vector2(cx - 26.0, 1.0 + dy) + _v(p, "tip") * Vector2(0.45, 0.55) + Vector2(-14.0, 38.0) * limp
	var prev: Vector2 = root
	for k: int in range(1, 9):
		var v: float = float(k) / 8.0
		var q: Vector2 = root.bezier_interpolate(c1, c2, tip, v) + Vector2(sin(t * TAU + float(k) * 0.8), 0.0) * (1.0 - limp) * 0.7
		var r: float = lerpf(7.6, 4.4, v)
		B.line(img, prev, q, skin[0], 4)
		B.blob(img, q.x, q.y, r, r * 0.94, skin, 0.05)
		# Faceta y burbuja de luz atrapada
		B.line(img, q + Vector2(-r * 0.5, r * 0.1), q + Vector2(r * 0.1, -r * 0.6), skin[3])
		if k % 2 == 0:
			B.px(img, roundi(q.x + 1.0), roundi(q.y + 1.0), glow if charge > float(k) * 0.1 or p2 else skin[2])
		if p2 and k < 8:
			var n: Vector2 = (q - prev).normalized().orthogonal()
			B.line(img, q + n * r, q + n * (r + 5.0), glow, 2)
		prev = q
	# Bulbo y aguijón
	var fwd: Vector2 = (Vector2(cx + 44.0, 44.0 + dy) - tip).normalized()
	B.blob(img, tip.x, tip.y, 6.4, 5.8, skin, 0.12)
	var heat: float = clampf(charge + burst, 0.0, 1.0)
	B.disc(img, tip.x, tip.y, 2.0 + heat * 2.4, 2.0 + heat * 2.2, glow)
	B.disc(img, tip.x - 0.5, tip.y - 0.5, 1.0 + heat * 1.2, 1.0 + heat, glow_b)
	var barb: Vector2 = tip + fwd * 15.0
	var bn: Vector2 = fwd.orthogonal()
	_poly(img, [tip + fwd * 3.0 + bn * 3.6, barb, tip + fwd * 3.0 - bn * 3.6] as Array[Vector2], skin[2])
	B.line(img, tip + fwd * 3.0 + bn * 2.0, barb, skin[3])
	B.line(img, barb - fwd * 3.0, barb, glow_b)

	# Abdomen en placas, de atrás adelante
	for k: int in range(6):
		var v: float = float(k) / 5.0
		var q := Vector2(cx - 25.0 + v * 40.0, body.y - sin(v * PI) * 3.0)
		var r := Vector2(9.0 + sin(v * PI) * 3.0, 8.0 + sin(v * PI) * 4.0)
		B.blob(img, q.x, q.y, r.x, r.y, skin, 0.02)
		# Arena rosada dentro del vidrio
		B.disc(img, q.x + 1.0, q.y + r.y * 0.45, r.x * 0.55, r.y * 0.26, _sand[1] if not p2 else Color("#ffb04a"))
		B.line(img, q + Vector2(-r.x * 0.2, -r.y * 0.86), q + Vector2(-r.x * 0.75, r.y * 0.2), skin[0])
		B.line(img, q + Vector2(0.0, -r.y * 0.72), q + Vector2(r.x * 0.4, -r.y * 0.5), skin[3])
		# Cresta de cristales
		var spike: float = 4.0 + sin(v * PI) * 3.0 + (6.0 if p2 else 0.0) + charge * 2.0
		var top: Vector2 = q + Vector2(-1.0, -r.y * 0.8)
		_poly(img, [top + Vector2(-3.0, 1.0), top + Vector2(-3.0, -spike), top + Vector2(3.0, 1.0)] as Array[Vector2], skin[2])
		B.line(img, top + Vector2(-3.0, 0.0), top + Vector2(-3.0, -spike), skin[3])
	if p2 or limp > 0.2:
		# Grietas por las que asoma lo fundido
		B.line(img, body + Vector2(-20.0, -4.0), body + Vector2(-10.0, 2.0), glow)
		B.line(img, body + Vector2(-10.0, 2.0), body + Vector2(-2.0, -6.0), glow)
		B.line(img, body + Vector2(-2.0, -6.0), body + Vector2(8.0, 1.0), glow)

	_legs(img, 0, body, skin, p, g, sub)

	# Cabeza: escudo facetado con una hilera de ojos
	var hd: Vector2 = body + Vector2(21.0, -1.0 + _f(p, "head") * 0.3)
	B.blob(img, hd.x, hd.y, 11.0, 9.4, skin, 0.10)
	_poly(img, [hd + Vector2(-6.0, -7.0), hd + Vector2(4.0, -9.0), hd + Vector2(8.0, -2.0), hd + Vector2(-2.0, -1.0)] as Array[Vector2], skin[3])
	B.line(img, hd + Vector2(-6.0, 3.0), hd + Vector2(9.0, 4.0), skin[0])
	for i: int in range(4):
		var eye: Vector2 = hd + Vector2(-1.0 + float(i) * 3.0, 0.5 - absf(float(i) - 1.5) * 0.6)
		if int(p.get("eyes", 0)) == 2:
			B.line(img, eye + Vector2(-1.0, -1.0), eye + Vector2(1.0, 1.0), glow_b)
		else:
			B.rect(img, roundi(eye.x) - 1, roundi(eye.y), 2, 1 if off else 2 + roundi(charge), Color("#1a0a18") if off else glow)
			if not off:
				B.px(img, roundi(eye.x) - 1, roundi(eye.y), glow_b)
	for s: int in range(2):
		var fang: Vector2 = hd + Vector2(7.0 + float(s) * 3.0, 6.0)
		B.line(img, fang, fang + Vector2(1.0, 5.0 + burst * 2.0), skin[3], 2)

	# Pinza cercana
	var hand: Vector2 = Vector2(cx + 41.0, 57.0 + dy) + _v(p, "cl") + Vector2(-2.0, 10.0) * limp + Vector2(3.0, -4.0) * hurt
	_claw(img, body + Vector2(14.0, 3.0), hand, pinch, skin, glow, 1.0)

	# Lo enterrado no se ve; queda un montón de arena removida
	if sub > 0.02:
		img.fill_rect(Rect2i(0, roundi(g) - 1, 126, 93 - roundi(g)), Color.TRANSPARENT)
		B.outline(img)
		_mound(img, Vector2(cx, g - 1.0), 20.0 + sub * 18.0, t, sub)
	else:
		img.fill_rect(Rect2i(0, 91, 126, 1), Color.TRANSPARENT)
		B.outline(img)
	if not off:
		for i: int in range(3 + roundi(charge * 9.0 + burst * 8.0)):
			var a: float = float(i) * 2.4 + t * TAU
			var r: float = (15.0 - 8.0 * fposmod(t * 2.0 + float(i) * 0.3, 1.0)) if charge > 0.3 else 9.0 + burst * 12.0 + float(i % 3) * 3.0
			B.px(img, roundi(tip.x + cos(a) * r), roundi(tip.y + sin(a) * r), glow_b if i % 2 == 0 else glow)
		if heat > 0.7:
			for k: int in range(4):
				var a: float = TAU * float(k) / 4.0 + 0.4
				B.line(img, _at(tip, a, 8.0), _at(tip, a, 12.0 + 3.0 * heat), glow_b)
	return img


# Cuatro patas por lado, abiertas: rodilla en alto y punta clavada lejos del cuerpo.
static func _legs(img: Image, side: int, body: Vector2, pal: Array[Color], p: Dictionary, g: float, sub: float) -> void:
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var limp: float = _f(p, "limp")
	for i: int in range(4):
		var ph: float = t + float(i) * 0.25 + float(side) * 0.5
		var up: float = maxf(0.0, sin(ph * TAU)) * 6.0 * move
		var k: float = float(i) - 1.5
		var root := Vector2(body.x - 2.0 + k * 9.0 + float(side) * 3.0, body.y + 5.0 - float(side) * 8.0)
		var knee := Vector2(root.x + k * 7.0 + signf(k) * 3.0, root.y - 3.0 - float(side) * 5.0 - up * 0.7 + limp * 9.0 + _f(p, "sink") * -2.0)
		var foot := Vector2(knee.x + k * 3.5 + signf(k) * 2.0 + cos(ph * TAU) * 4.0 * move, g - 1.0 - float(side) * 6.0 - up + sub * 40.0)
		B.line(img, root, knee, pal[1], 4)
		B.line(img, root + Vector2(0.0, -1.0), knee + Vector2(0.0, -1.0), pal[3] if side == 0 else pal[2])
		B.line(img, knee, foot, pal[1], 3)
		B.line(img, knee, foot, pal[2])
		B.line(img, foot + Vector2(0.0, -4.0), foot, pal[3])
		B.disc(img, knee.x, knee.y, 2.4, 2.4, pal[2])
		B.px(img, roundi(knee.x) - 1, roundi(knee.y) - 1, pal[3])


static func _claw(img: Image, from: Vector2, hand: Vector2, pinch: float, pal: Array[Color], glow: Color, size: float) -> void:
	var elbow: Vector2 = (from + hand) * 0.5 + Vector2(-2.0, 7.0)
	B.line(img, from, elbow, pal[1], 4)
	B.line(img, elbow, hand, pal[1], 4)
	B.line(img, from + Vector2(0.0, -1.0), elbow + Vector2(0.0, -1.0), pal[2])
	B.line(img, elbow + Vector2(0.0, -1.0), hand + Vector2(0.0, -1.0), pal[3])
	B.blob(img, elbow.x, elbow.y, 3.4, 3.4, pal)
	var aim: float = clampf((hand - elbow).angle(), -1.2, 0.5) * 0.6
	var palm: Vector2 = _at(hand, aim, 4.0 * size)
	B.blob(img, palm.x, palm.y, 8.4 * size, 7.0 * size, pal, 0.08)
	B.line(img, palm + Vector2(-4.0, -3.0) * size, palm + Vector2(2.0, -5.0) * size, pal[3])
	for s: float in [-1.0, 1.0]:
		# Dos hojas curvas de vidrio
		var a: float = aim + s * (0.18 + pinch * 0.55)
		var base: Vector2 = _at(palm, aim + s * 0.9, 5.0 * size)
		var mid: Vector2 = _at(base, a + s * 0.25, 8.0 * size)
		var end: Vector2 = _at(mid, a - s * 0.55, 8.5 * size)
		var n: Vector2 = Vector2.from_angle(a).orthogonal() * 3.0 * size
		_poly(img, [base - n, mid - n * 0.9, end, mid + n * 0.6, base + n] as Array[Vector2], pal[2] if s < 0.0 else pal[1])
		B.line(img, base - n * s, mid - n * 0.8 * s, pal[3])
		B.line(img, mid, end, pal[3])
		B.px(img, roundi(end.x), roundi(end.y), glow)


static func _mound(img: Image, at: Vector2, r: float, t: float, amount: float) -> void:
	for x: int in range(roundi(at.x - r), roundi(at.x + r) + 1):
		var u: float = (float(x) - at.x) / r
		var h: int = roundi((1.0 - u * u) * (4.0 + 6.0 * amount) + sin(float(x) * 0.9 + t * TAU) * 1.2)
		for k: int in range(h):
			var c: Color = _sand[3] if k == h - 1 else (_sand[2] if k > h / 2 else _sand[1])
			B.px(img, x, roundi(at.y) + 3 - k, c)
		if h > 1:
			B.px(img, x, roundi(at.y) + 4, _sand[0])
	for i: int in range(9):
		# Granos que saltan
		var v: float = fposmod(t * 2.0 + float(i) * 0.37, 1.0)
		B.px(img, roundi(at.x + sin(float(i) * 2.1) * r), roundi(at.y - 4.0 - sin(v * PI) * 12.0 * amount), _sand[3] if i % 2 == 0 else _sand[2])


# --- Reina de Ámbar -----------------------------------------------------------------

## Lienzo 130x110, suelo en y=104 (vuela por encima). r / ra: mano y ángulo del cucharón; wing: -1 alas
## atrás, 1 abiertas; gas: giro del abdomen; sting: aguijón fuera; arms: brazos en alto; tilt: tumbada.
static func queen(p: Dictionary) -> Image:
	var img: Image = B.canvas(130, 110)
	var p2: bool = p.has("p2")
	var t: float = _f(p, "t")
	var charge: float = _f(p, "charge")
	var burst: float = _f(p, "burst")
	var hurt: float = _f(p, "hurt")
	var sleep: float = _f(p, "sleep")
	var limp: float = _f(p, "limp")
	var move: float = _f(p, "move")
	var off: bool = sleep > 0.5 or limp > 0.85
	var amber: Array[Color] = _amber2 if p2 else _amber
	var glow := Color("#ff7a2a") if p2 else Color("#ffd04a")
	var glow_b := Color("#fff2b8")
	var tilt: float = _f(p, "tilt") + move * 0.14
	var bob: float = sin(t * TAU) * 1.6 * (1.0 - limp) * (1.0 - sleep)
	var cx: float = 58.0 + _f(p, "lean")
	var dy: float = 24.0 + bob - _f(p, "rise") + _f(p, "sink") * 5.0 + sleep * 13.0 + limp * 20.0 + hurt * 2.0
	var chest := Vector2(cx + tilt * 5.0, 40.0 + dy + tilt * 3.0)

	# Alas: dos pares, por detrás de todo
	var flap: float = sin(t * TAU * 3.0) * (0.0 if off else 1.0)
	var wing: float = _f(p, "wing") - (0.9 if off else 0.0)
	for i: int in range(4):
		var rear: bool = i % 2 == 1
		var other: float = 1.0 if i >= 2 else 0.0
		var a: float = -PI * 0.5 - 0.62 - (0.62 if rear else 0.0) * (1.0 + 0.6 * minf(0.0, wing)) + wing * 0.34 + other * 0.52 - 0.18 + flap * (0.16 if not rear else -0.13) - tilt * 0.12
		_wing(img, chest + Vector2(-5.0 + other * 4.0, -5.0), a, (39.0 if not rear else 29.0) * (0.9 if other > 0.0 else 1.0), 10.5 if not rear else 8.0, p2, off)

	# Abdomen: un farol de ámbar enorme con cosas dentro
	var ga: float = 2.45 - _f(p, "gas") * 1.0 + sin(t * TAU + 1.0) * 0.05 + tilt * 0.55 - limp * 0.3
	var waist: Vector2 = chest + Vector2(-8.0, 6.0)
	var gc: Vector2 = _at(waist, ga, 22.0)
	gc.y = minf(gc.y, 88.0)
	var gd: Vector2 = (gc - waist).normalized()
	B.line(img, waist, waist + gd * 6.0, _chitin[1], 5)
	for k: int in range(7):
		var v: float = float(k) / 6.0
		var q: Vector2 = waist + gd * (6.0 + v * 33.0)
		var r: float = 6.0 + sin(clampf(v * 1.1 + 0.12, 0.0, 1.0) * PI) * 12.5
		B.blob(img, q.x, q.y, r, r * 0.96, amber, 0.06)
	for k: int in range(5):
		# Anillos de quitina
		var v: float = (float(k) + 0.6) / 5.4
		var q: Vector2 = waist + gd * (6.0 + v * 33.0)
		var r: float = 6.0 + sin(clampf(v * 1.1 + 0.12, 0.0, 1.0) * PI) * 12.0
		var n: Vector2 = gd.orthogonal()
		for s: int in range(-7, 8):
			var u: float = float(s) / 7.0
			var at: Vector2 = q + n * u * r + gd * (1.0 - u * u) * 4.0
			B.rect(img, roundi(at.x), roundi(at.y), 2, 2, _chitin[1] if absf(u) < 0.75 else _chitin[0])
	_relics(img, waist + gd * 21.0, gd, p2, off)
	if p2:
		for c: Array in [[Vector2(-9, -6), Vector2(-2, 2)], [Vector2(-2, 2), Vector2(-6, 10)], [Vector2(-2, 2), Vector2(8, 5)]]:
			B.line(img, gc + (c[0] as Vector2), gc + (c[1] as Vector2), glow_b)
	var sting: float = 4.0 + _f(p, "sting") * 8.0 + (3.0 if p2 else 0.0)
	var end: Vector2 = waist + gd * 43.0
	_poly(img, [end - gd * 4.0 + gd.orthogonal() * 3.0, end + gd * sting, end - gd * 4.0 - gd.orthogonal() * 3.0] as Array[Vector2], _chitin[1])
	B.line(img, end - gd * 3.0, end + gd * sting, _wax[3])

	# Miel que gotea del abdomen
	for i: int in range(3 + (2 if p2 else 0)):
		var u: float = fposmod(t + float(i) * 0.37, 1.0)
		var from := Vector2(gc.x - 9.0 + float(i) * 6.0, gc.y + 12.0)
		if not off and from.y + u * 12.0 < 106.0:
			B.rect(img, roundi(from.x), roundi(from.y), 1, roundi(u * 9.0) + 1, amber[2])
			B.rect(img, roundi(from.x) - 1, roundi(from.y + u * 11.0), 3, 2, amber[3])

	# Patas traseras recogidas
	for i: int in range(2):
		var hip: Vector2 = chest + Vector2(-4.0 + float(i) * 5.0, 8.0)
		var knee: Vector2 = hip + Vector2(5.0 - tilt * 9.0 + limp * 4.0, 8.0 + bob * 0.4 - float(i) * 2.0)
		B.line(img, hip, knee, _chitin[1], 2)
		B.line(img, knee, knee + Vector2(-4.0 - tilt * 6.0, 9.0 - tilt * 5.0), _chitin[2])

	# Brazos menores
	var arms: float = _f(p, "arms")
	for i: int in range(2):
		var sh: Vector2 = chest + Vector2(5.0 - float(i) * 9.0, -1.0 + float(i))
		var out: Vector2 = Vector2(11.0 - float(i) * 20.0, 8.0) + Vector2(3.0 - float(i) * 8.0, -19.0) * maxf(0.0, arms) + Vector2(-2.0 + float(i) * 10.0, 3.0) * maxf(0.0, -arms) + Vector2(0.0, 5.0) * limp
		var hand: Vector2 = sh + out + Vector2(sin(t * TAU + float(i)) * 1.0, 0.0)
		var el: Vector2 = (sh + hand) * 0.5 + Vector2(3.0 - float(i) * 6.0, 4.0)
		B.line(img, sh, el, _chitin[1], 3)
		B.line(img, el, hand, _chitin[2], 2)
		B.line(img, hand, hand + Vector2(2.0 - float(i) * 4.0, -3.0), _chitin[3])

	# Tórax con gola de pelusa
	B.blob(img, chest.x, chest.y, 9.6, 10.4, _chitin)
	B.disc(img, chest.x + 1.0, chest.y + 3.0, 4.0, 4.4, amber[1])
	B.disc(img, chest.x, chest.y + 2.0, 2.6, 3.0, glow if not off else amber[1])
	for i: int in range(11):
		var a: float = PI + float(i) * PI / 10.0
		var root: Vector2 = chest + Vector2(cos(a) * 8.0, -4.0 + sin(a) * 4.0)
		B.line(img, root, root + Vector2(cos(a) * 4.0, 1.0 + absf(cos(a)) * 3.0), _wax[2] if i % 2 == 0 else _wax[1], 2)

	# Cabeza en triángulo, ojos compuestos y corona de panal
	var hd: Vector2 = chest + Vector2(8.0 + tilt * 9.0, -15.0 + tilt * 5.0 + sleep * 6.0 + limp * 7.0) + Vector2(-2.0, 1.0) * hurt
	B.line(img, chest + Vector2(2.0, -8.0), hd, _chitin[1], 4)
	_poly(img, [hd + Vector2(-9.0, -5.0), hd + Vector2(9.0, -6.0), hd + Vector2(5.0, 9.0), hd + Vector2(0.0, 9.0)] as Array[Vector2], _chitin[2])
	B.blob(img, hd.x, hd.y - 2.0, 8.6, 6.4, _chitin, 0.12)
	for s: int in range(2):
		var eye: Vector2 = hd + Vector2(-4.0 + float(s) * 9.0, -1.0)
		var er := Vector2(3.6, 5.0) if s == 1 else Vector2(3.0, 4.4)
		if int(p.get("eyes", 0)) == 2:
			B.line(img, eye + Vector2(-2.0, -2.0), eye + Vector2(2.0, 2.0), glow_b, 2)
			B.line(img, eye + Vector2(-2.0, 2.0), eye + Vector2(2.0, -2.0), glow_b)
		elif off:
			B.line(img, eye + Vector2(-3.0, 0.0), eye + Vector2(3.0, 1.0), _chitin[0], 2)
		else:
			B.disc(img, eye.x, eye.y, er.x, er.y, Color("#2a0a14"))
			B.disc(img, eye.x, eye.y, er.x - 0.8, er.y - 0.8, glow)
			B.rect(img, roundi(eye.x) - 2, roundi(eye.y) - 3, 2, 2, Color.WHITE)
			B.px(img, roundi(eye.x) + 1, roundi(eye.y) + 1, amber[0])
			B.px(img, roundi(eye.x) - 1, roundi(eye.y) + 2, amber[0])
	for s: float in [-1.0, 1.0]:
		# Mandíbulas y antenas
		var jaw: Vector2 = hd + Vector2(2.5 + s * 2.0, 8.0)
		B.line(img, jaw, jaw + Vector2(s * (1.0 + (charge + burst) * 2.5), 5.0), _wax[2], 2)
		var root: Vector2 = hd + Vector2(2.0 + s * 3.0, -7.0)
		var mid: Vector2 = root + Vector2(s * 6.0 + 2.0 - tilt * 6.0, -9.0 + sin(t * TAU + s) * 1.0 + limp * 8.0)
		var top: Vector2 = mid + Vector2(5.0 - tilt * 12.0 + s * 2.0, -4.0 + limp * 6.0)
		B.line(img, root, mid, _chitin[1])
		B.line(img, mid, top, _chitin[2])
		B.rect(img, roundi(top.x) - 1, roundi(top.y) - 1, 3, 2, glow if not off else _chitin[2])
	var points: int = 5
	for i: int in range(points):
		var u: float = float(i) - 2.0
		var base: Vector2 = hd + Vector2(u * 3.8 - 0.5, -7.5 + absf(u) * 0.7)
		var tall: float = 11.0 - absf(u) * 2.0 + (4.0 if p2 else 0.0) + charge * 1.5
		var fill: Array[Color] = amber if p2 else _wax
		_poly(img, [base + Vector2(-2.4, 1.0), base + Vector2(u * 0.9, -tall), base + Vector2(2.4, 1.0)] as Array[Vector2], fill[2])
		B.line(img, base + Vector2(-1.6, 0.0), base + Vector2(u * 0.9, -tall), fill[3])
		B.line(img, base + Vector2(1.8, 0.0), base + Vector2(u * 0.9 + 0.6, -tall + 2.0), _brass[1])
	B.line(img, hd + Vector2(-9.0, -6.0), hd + Vector2(9.0, -7.0), _brass[2], 2)

	# Cucharón de miel a modo de cetro
	var sh: Vector2 = chest + Vector2(8.0, -4.0)
	var hand: Vector2 = sh + Vector2(13.0, 4.0 + bob * 0.4) + _v(p, "r") + Vector2(-3.0, 9.0) * limp + Vector2(4.0, -5.0) * hurt
	_dipper(img, hand, _f(p, "ra", -1.1) + limp * 1.4, amber, glow, maxf(_f(p, "drip"), 0.35 if not off else 0.0), t)
	var el: Vector2 = (sh + hand) * 0.5 + Vector2(1.0, 5.0)
	B.line(img, sh, el, _chitin[1], 3)
	B.line(img, el, hand, _chitin[2], 3)
	B.disc(img, hand.x, hand.y, 2.6, 2.6, _chitin[3])
	B.rect(img, 0, 109, 130, 1, Color.TRANSPARENT)
	B.outline(img)
	if not off:
		for i: int in range(3 + roundi(charge * 7.0 + burst * 9.0)):
			var a: float = float(i) * 2.2 + t * TAU
			var r: float = 17.0 + float(i % 4) * 4.0 + burst * 9.0
			B.px(img, roundi(gc.x + cos(a) * r), roundi(gc.y + sin(a) * r * 0.9), glow_b if i % 2 == 0 else glow)
	return img


# Hoja translúcida con nervios; en fase 2, desgarrada y encendida.
static func _wing(img: Image, from: Vector2, a: float, length: float, width: float, p2: bool, off: bool) -> void:
	var d := Vector2.from_angle(a)
	var n: Vector2 = d.orthogonal()
	var base := Color("#ffc890") if p2 else Color("#d8c08a")
	var edge := Color("#ff8a3a") if p2 else Color("#fff0c0")
	for y: int in range(floori(from.y - length - 2.0), ceili(from.y + length + 2.0)):
		for x: int in range(floori(from.x - length - 2.0), ceili(from.x + length + 2.0)):
			var rel := Vector2(float(x) + 0.5, float(y) + 0.5) - from
			var u: float = rel.dot(d) / length
			if u <= 0.0 or u >= 1.0:
				continue
			var w: float = width * pow(sin(pow(u, 0.75) * PI), 0.7)
			var v: float = rel.dot(n) / maxf(0.01, w)
			if absf(v) > 1.0:
				continue
			if p2 and u > 0.55 and sin(u * 34.0 + v * 6.0) > 0.86:
				continue
			var rib: bool = absf(v) > 1.0 - 1.3 / maxf(1.4, w) or absf(v - 0.35 * sin(u * 3.0)) < 0.09 or absf(v + 0.45 * u) < 0.08
			_veil(img, x, y, edge if rib else base, 0.9 if rib else (0.45 if not off else 0.3))


# Lo que quedó atrapado: una llave, una tuerca y un tenedor.
static func _relics(img: Image, at: Vector2, d: Vector2, p2: bool, off: bool) -> void:
	var c := Color("#5a2408") if not p2 else Color("#3a0808")
	var hi := Color("#fff2b8") if not off else Color("#c8700e")
	var k: Vector2 = at + Vector2(-5.0, -4.0)
	B.disc(img, k.x, k.y, 2.4, 2.4, c)
	B.px(img, roundi(k.x) - 1, roundi(k.y) - 1, hi)
	B.line(img, k, k + Vector2(6.0, 4.0), c)
	B.px(img, roundi(k.x) + 5, roundi(k.y) + 5, c)
	var f: Vector2 = at + d * 9.0 + Vector2(2.0, 0.0)
	B.line(img, f, f + Vector2(3.0, -7.0), c)
	for i: int in range(3):
		B.line(img, f + Vector2(2.0 + float(i), -7.0), f + Vector2(2.6 + float(i), -10.0), c)


static func _dipper(img: Image, hand: Vector2, ang: float, amber: Array[Color], glow: Color, drip: float, t: float) -> void:
	var tail: Vector2 = _at(hand, ang + PI, 12.0)
	var neck: Vector2 = _at(hand, ang, 13.0)
	B.line(img, tail, neck, _wood[1], 3)
	B.line(img, tail, neck, _wood[3])
	B.disc(img, tail.x, tail.y, 2.4, 2.4, _brass[2])
	var n: Vector2 = Vector2.from_angle(ang).orthogonal()
	for k: int in range(5):
		# Cabeza torneada: discos alternos
		var q: Vector2 = _at(neck, ang, 1.0 + float(k) * 3.0)
		var w: float = 3.0 + sin((float(k) + 0.8) / 5.6 * PI) * 3.6
		B.line(img, q - n * w, q + n * w, _wood[3] if k % 2 == 0 else amber[2], 2)
		B.px(img, roundi((q - n * w).x), roundi((q - n * w).y), _wax[3])
	if drip > 0.3:
		var head: Vector2 = _at(neck, ang, 7.0)
		B.blob(img, head.x, head.y + 1.0, 4.6 + drip, 4.0 + drip, amber, 0.1)
		B.px(img, roundi(head.x) - 2, roundi(head.y) - 2, Color.WHITE)
		var fall: float = 3.0 + drip * 5.0 + sin(t * TAU) * 1.5
		B.line(img, head + Vector2(1.0, 4.0), head + Vector2(1.0, 4.0 + fall), amber[2])
		B.rect(img, roundi(head.x), roundi(head.y + 4.0 + fall), 3, 2, glow)


# --- Bibliotecario sin Fondo --------------------------------------------------------

## Lienzo 124x98, suelo en y=93. Una estantería a cuestas sobre dos escaleras de mano. r / ra: mano de
## la pluma; l: la del sello; neck: cabeza de farol; open: libro del pecho; fly: libros sueltos.
static func librarian(p: Dictionary) -> Image:
	var img: Image = B.canvas(124, 98)
	var p2: bool = p.has("p2")
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var charge: float = _f(p, "charge")
	var burst: float = _f(p, "burst")
	var hurt: float = _f(p, "hurt")
	var sleep: float = _f(p, "sleep")
	var limp: float = _f(p, "limp")
	var off: bool = sleep > 0.5 or limp > 0.85
	var glow := Color("#8a7aff") if p2 else Color("#ffc860")
	var glow_b := Color("#e6e0ff") if p2 else Color("#fff6d0")
	if off:
		glow = Color("#4a4058")
		glow_b = Color("#8a8098")
	var g: float = 93.0
	var breath: float = sin(t * TAU) * (1.0 - limp)
	var ox: float = 46.0 + _f(p, "lean") * 0.6
	var dy: float = 6.0 + breath * 0.8 + _f(p, "sink") * 6.0 + sleep * 12.0 + limp * 17.0 + hurt * 2.0 + absf(sin(t * TAU)) * -2.0 * move
	var skew: float = _f(p, "lean") * 0.9 - 1.5 - limp * 6.0 - move * sin(t * TAU) * 1.5

	# Patas: dos escaleras de mano
	for side: int in [1, 0]:
		var ph: float = t + float(side) * 0.5
		var up: float = maxf(0.0, sin(ph * TAU)) * 6.0 * move
		var hip := Vector2(ox - 11.0 + float(side) * 22.0, 60.0 + dy)
		var foot := Vector2(46.0 - 13.0 + float(side) * 27.0 + cos(ph * TAU) * 5.0 * move + (float(side) - 0.5) * limp * 16.0, g - 1.0 - float(side) * 3.0 - up)
		var pal: int = 0 if side == 1 else 1
		for s: float in [-4.0, 4.0]:
			B.line(img, hip + Vector2(s, 0.0), foot + Vector2(s * 1.15, 0.0), _wood[pal + 1], 2)
			B.line(img, hip + Vector2(s - 1.0, 0.0), foot + Vector2(s * 1.15 - 1.0, 0.0), _wood[pal + 2])
			B.disc(img, foot.x + s * 1.15, foot.y, 2.0, 1.8, _brass[2 - side])
		for k: int in range(1, 5):
			var q: Vector2 = hip.lerp(foot, float(k) / 5.0)
			B.line(img, q + Vector2(-4.0, 0.0), q + Vector2(4.0, 0.0), _wood[pal + 2])

	# Brazo de la pluma (lejano)
	var chest := Vector2(ox + 17.0, 42.0 + dy)
	var sr: Vector2 = chest + Vector2(2.0, -9.0)
	var hr: Vector2 = sr + Vector2(20.0, 12.0 + breath) + _v(p, "r") + Vector2(-4.0, 12.0) * limp + Vector2(4.0, -5.0) * hurt
	_sleeve(img, sr, hr, Vector2(4.0, 6.0))
	_quill(img, hr, _f(p, "ra", -1.2) + limp * 0.9, glow if charge > 0.4 or p2 else _cloth[0], p2)

	# La estantería a cuestas
	var w: int = 44
	var top: float = 13.0 + dy
	var base: float = 63.0 + dy
	for y: int in range(roundi(top), roundi(base) + 1):
		var v: float = (float(y) - top) / (base - top)
		var x0: int = roundi(ox - 29.0 + skew * (1.0 - v))
		B.rect(img, x0, y, w, 1, _wood[0])
		B.rect(img, x0, y, 3, 1, _wood[2])
		B.px(img, x0, y, _wood[3])
		B.rect(img, x0 + w - 3, y, 3, 1, _wood[1])
	for row: int in range(4):
		var y1: float = top + 5.0 + float(row) * 11.6
		var v: float = (y1 - top) / (base - top)
		var x0: int = roundi(ox - 26.0 + skew * (1.0 - v))
		var x: int = 0
		var i: int = 0
		while x < w - 9:
			var n: int = (row * 7 + i * 5 + 3) % 11
			var bw: int = 2 + n % 3
			var bh: int = 7 + n % 3
			if p2:
				# Vacía: solo queda el fondo, que no lo hay
				if (i + row) % 4 == 0:
					B.px(img, x0 + x + 1, roundi(y1) + 3 + int(fposmod(t * 8.0 + float(n), 6.0)), glow if n % 2 == 0 else glow_b)
			elif not (_f(p, "fly") > 0.3 and (i + row) % 3 == 0):
				var c: Color = SPINES[(row * 3 + i) % SPINES.size()]
				B.rect(img, x0 + x, roundi(y1) + 9 - bh, bw, bh, c)
				B.rect(img, x0 + x, roundi(y1) + 9 - bh, 1, bh, c.lightened(0.3))
				B.px(img, x0 + x + bw / 2, roundi(y1) + 11 - bh, _brass[3])
			x += bw + (1 if n % 4 == 0 else 0)
			i += 1
		B.rect(img, x0 - 1, roundi(y1) + 9, w - 4, 2, _wood[2])
		B.rect(img, x0 - 1, roundi(y1) + 9, w - 4, 1, _wood[3])
	# Frontón y pilas de libros encima
	var fx: float = ox - 7.0 + skew
	_poly(img, [Vector2(fx - 25.0, top + 2.0), Vector2(fx, top - 7.0), Vector2(fx + 25.0, top + 2.0)] as Array[Vector2], _wood[1])
	B.line(img, Vector2(fx - 25.0, top + 1.0), Vector2(fx, top - 7.0), _wood[3], 2)
	B.line(img, Vector2(fx, top - 7.0), Vector2(fx + 25.0, top + 1.0), _wood[2], 2)
	B.disc(img, fx, top - 1.0, 2.6, 2.6, _brass[2])
	B.px(img, roundi(fx) - 1, roundi(top) - 2, _brass[3])
	if not p2:
		for i: int in range(3):
			B.rect(img, roundi(fx - 21.0 + float(i)), roundi(top - 3.0 - float(i) * 3.0), 9, 3, SPINES[(i * 2 + 1) % 7])
			B.rect(img, roundi(fx - 21.0 + float(i)), roundi(top - 3.0 - float(i) * 3.0), 9, 1, SPINES[(i * 2 + 1) % 7].lightened(0.3))
	# Correas
	B.line(img, Vector2(ox + 12.0, 24.0 + dy), chest + Vector2(-2.0, 12.0), _brass[1], 2)

	# Túnica y pecho
	B.blob(img, chest.x - 2.0, chest.y + 1.0, 11.0, 14.0, _cloth)
	for i: int in range(5):
		var a := Vector2(chest.x - 9.0 + float(i) * 4.0, chest.y + 9.0)
		var b: Vector2 = a + Vector2(-1.5 * move + sin(t * TAU + float(i)) * 1.0, 12.0 - absf(float(i) - 2.0) * 2.0 + limp * 2.0)
		B.line(img, a, b, _cloth[1 if i % 2 == 0 else 0], 4)
		B.px(img, roundi(b.x), roundi(b.y) + 1, glow if p2 else _cloth[3])

	# Cuello largo y encorvado, con gola de papel
	var hd: Vector2 = chest + Vector2(15.0, -25.0 + breath * 0.8) + _v(p, "neck") + Vector2(3.0, 21.0) * limp + Vector2(-3.0, 2.0) * hurt + Vector2(_f(p, "head"), 0.0)
	var nb: Vector2 = chest + Vector2(-1.0, -10.0)
	var prev: Vector2 = nb
	for k: int in range(1, 11):
		var q: Vector2 = nb.bezier_interpolate(nb + Vector2(-5.0, -17.0), hd + Vector2(-15.0, -4.0), hd + Vector2(-4.0, 1.0), float(k) / 10.0)
		B.line(img, prev, q, _cloth[1], 4)
		B.line(img, prev + Vector2(0.0, -1.0), q + Vector2(0.0, -1.0), _cloth[2])
		if k % 3 == 1:
			B.px(img, roundi(q.x), roundi(q.y) + 1, _brass[2])
		prev = q
	for i: int in range(7):
		var a: float = PI + float(i) * PI / 6.0
		B.line(img, nb + Vector2(0.0, 2.0), nb + Vector2(cos(a) * 9.0, 3.0 + sin(a) * 4.0), _paper[2 if i % 2 == 0 else 1], 2)

	# El libro del pecho: cerrado, una rendija; abierto, un pozo
	_book(img, chest + Vector2(6.0, 4.0), clampf(_f(p, "open") + 0.35 + (0.25 if p2 else 0.0), 0.0, 1.9), glow, glow_b, t, off)

	# Cabeza: farolillo con antiparras
	B.line(img, hd + Vector2(0.0, -8.0), hd + Vector2(0.0, -12.0), _brass[1], 2)
	B.disc(img, hd.x, hd.y - 12.0, 2.6, 2.0, _brass[2])
	_poly(img, [hd + Vector2(-8.0, -5.0), hd + Vector2(0.0, -11.0), hd + Vector2(8.0, -5.0)] as Array[Vector2], _brass[1])
	B.line(img, hd + Vector2(-8.0, -5.0), hd + Vector2(0.0, -11.0), _brass[3])
	B.rect(img, roundi(hd.x) - 6, roundi(hd.y) - 5, 13, 12, Color("#1a1430"))
	B.disc(img, hd.x + 0.5, hd.y + 1.0, 5.6, 5.4, glow.darkened(0.25))
	B.disc(img, hd.x + 0.5, hd.y + 1.5 + breath * 0.4, 3.8, 4.2, glow)
	B.disc(img, hd.x + 0.5, hd.y + 2.5, 2.0 + charge, 2.6 + charge, glow_b)
	for s: int in [-6, 6]:
		B.rect(img, roundi(hd.x) + s, roundi(hd.y) - 5, 1, 12, _brass[2])
	B.rect(img, roundi(hd.x) - 7, roundi(hd.y) + 7, 15, 2, _brass[2])
	B.rect(img, roundi(hd.x) - 7, roundi(hd.y) + 7, 15, 1, _brass[3])
	for s: int in range(2):
		var e: Vector2 = hd + Vector2(-2.5 + float(s) * 6.5, 0.0)
		if int(p.get("eyes", 0)) == 2:
			B.line(img, e + Vector2(-2.0, -2.0), e + Vector2(2.0, 2.0), Color("#14102a"), 2)
			B.line(img, e + Vector2(-2.0, 2.0), e + Vector2(2.0, -2.0), Color("#14102a"))
			continue
		B.disc(img, e.x + 0.5, e.y + 0.5, 3.6, 3.6, Color("#14102a"))
		B.disc(img, e.x + 0.5, e.y + 0.5, 2.6, 2.6, _paper[3] if not off else _paper[0])
		if off:
			B.rect(img, roundi(e.x) - 2, roundi(e.y), 5, 1, Color("#14102a"))
		else:
			B.rect(img, roundi(e.x) + 1, roundi(e.y), 2, 2 + roundi(charge * 0.6), Color("#14102a"))
	B.line(img, hd + Vector2(0.0, 0.0), hd + Vector2(2.0, 0.0), _brass[3])
	if p2:
		# El cristal se raja y la llama se sale
		B.line(img, hd + Vector2(-6.0, -4.0), hd + Vector2(-1.0, 6.0), Color("#14102a"))
		for i: int in range(4):
			var u: float = fposmod(t * 2.0 + float(i) * 0.27, 1.0)
			B.rect(img, roundi(hd.x - 5.0 + float(i) * 3.4), roundi(hd.y - 11.0 - u * 7.0), 2, 3, glow if i % 2 == 0 else glow_b)

	# Brazo del sello (cercano)
	var sl: Vector2 = chest + Vector2(-7.0, -4.0)
	var hl: Vector2 = sl + Vector2(-2.0, 17.0 - breath) + _v(p, "l") + Vector2(0.0, 7.0) * limp + Vector2(-4.0, -5.0) * hurt
	_sleeve(img, sl, hl, Vector2(-4.0, 3.0))
	_stamp(img, hl, 0.7 + 0.5 * _f(p, "stamp"), glow if p2 or charge > 0.5 else Color("#c03a3a"))
	img.fill_rect(Rect2i(0, 96, 124, 2), Color.TRANSPARENT)
	B.outline(img)

	# Libros sueltos que orbitan
	var fly: float = maxf(_f(p, "fly"), 0.45 if p2 and not off else 0.0)
	if fly > 0.05 and limp < 0.6:
		for i: int in range(6):
			var a: float = TAU * float(i) / 6.0 + t * TAU / 6.0
			var q := Vector2(ox + 2.0 + cos(a) * (30.0 + 16.0 * fly), 34.0 + dy + sin(a) * (16.0 + 8.0 * fly))
			if sin(a) < -0.2 and absf(cos(a)) < 0.5:
				continue
			_loose_book(img, q, SPINES[i % 7], fposmod(t * 3.0 + float(i) * 0.3, 1.0))
	var stroke: float = _f(p, "stroke")
	if stroke > 0.05:
		for k: int in range(3):
			for i: int in range(24):
				var v: float = float(i) / 23.0
				if v > stroke * 1.2:
					break
				var q: Vector2 = Vector2(ox - 6.0, 16.0 + dy).bezier_interpolate(Vector2(ox + 40.0, 0.0 + dy), Vector2(ox + 62.0, 22.0 + dy), Vector2(ox + 50.0, 76.0), v)
				B.rect(img, roundi(q.x) - k, roundi(q.y) + k, 3 - k, 2, [Color("#0b1030"), Color("#6f8cff"), Color.WHITE][k])
	return img


static func _sleeve(img: Image, from: Vector2, to: Vector2, bend: Vector2) -> void:
	var el: Vector2 = (from + to) * 0.5 + bend
	B.line(img, from, el, _cloth[1], 5)
	B.line(img, el, to, _cloth[2], 4)
	B.line(img, from + Vector2(-1.0, -1.0), el + Vector2(-1.0, -1.0), _cloth[2])
	B.line(img, el + Vector2(0.0, -1.0), to + Vector2(0.0, -1.0), _cloth[3])
	B.disc(img, to.x, to.y, 3.4, 3.0, _paper[2])
	for i: int in range(3):
		B.line(img, to, to + Vector2(-2.0 + float(i) * 2.0, 4.0), _paper[1])


static func _quill(img: Image, hand: Vector2, ang: float, ink: Color, p2: bool) -> void:
	var d := Vector2.from_angle(ang)
	var n: Vector2 = d.orthogonal()
	var nib: Vector2 = hand - d * 9.0
	B.line(img, nib, hand + d * 26.0, _paper[1], 2)
	for k: int in range(13):
		# Barbas a los dos lados, más anchas en medio
		var q: Vector2 = hand + d * (5.0 + float(k) * 1.8)
		var w: float = 2.0 + sin(float(k) / 12.0 * PI) * 4.6
		if p2 and k % 4 == 2:
			continue
		B.line(img, q, q - n * w - d * 2.0, _paper[3] if k % 2 == 0 else _paper[2], 2)
		B.line(img, q, q + n * w * 0.8 - d * 2.0, _paper[2] if k % 2 == 0 else _paper[1])
	B.line(img, nib - d * 3.0, nib + d * 2.0, _brass[2], 2)
	B.px(img, roundi((nib - d * 4.0).x), roundi((nib - d * 4.0).y), ink)


static func _stamp(img: Image, hand: Vector2, size: float, ink: Color) -> void:
	B.line(img, hand + Vector2(0.0, -4.0), hand + Vector2(0.0, 5.0 * size), _wood[2], 3)
	B.disc(img, hand.x, hand.y - 5.0, 3.0 * size, 2.6 * size, _wood[3])
	var w: int = roundi(13.0 * size)
	var y: int = roundi(hand.y + 5.0 * size)
	B.rect(img, roundi(hand.x) - w / 2, y, w, 4, _wood[1])
	B.rect(img, roundi(hand.x) - w / 2, y, w, 1, _wood[3])
	B.rect(img, roundi(hand.x) - w / 2 + 1, y + 4, w - 2, 2, ink)


static func _book(img: Image, at: Vector2, open: float, glow: Color, glow_b: Color, t: float, off: bool) -> void:
	var w: float = 3.0 + open * 6.5
	var h: float = 9.0 + open * 1.6
	for s: float in [-1.0, 1.0]:
		var o: Vector2 = Vector2(s * w, -open * 1.8)
		_poly(img, [at + Vector2(0.0, -h), at + o + Vector2(s * 2.0, -h - 1.0), at + o + Vector2(s * 2.0, h - 1.0), at + Vector2(0.0, h + 1.0)] as Array[Vector2], _brass[0])
		_poly(img, [at + Vector2(0.0, -h + 1.0), at + o + Vector2(0.0, -h), at + o + Vector2(0.0, h - 2.0), at + Vector2(0.0, h)] as Array[Vector2], _paper[2] if s < 0.0 else _paper[3])
		for k: int in range(4):
			var y: float = -h + 3.5 + float(k) * h * 0.42
			B.line(img, at + Vector2(s * w * 0.45, y - open * 0.8), at + Vector2(s * w * 0.88, y - open * 1.5), _paper[0])
	if open > 0.3:
		# El hueco: negro, con chispas que caen hacia dentro
		B.disc(img, at.x, at.y, open * 4.4, h * 0.8, Color("#07060f"))
		if not off:
			for i: int in range(3 + int(open * 4.0)):
				var u: float = 1.0 - fposmod(t * 2.0 + float(i) * 0.29, 1.0)
				var a: float = float(i) * 2.4 + u * 3.0
				B.px(img, roundi(at.x + cos(a) * open * 4.2 * u), roundi(at.y + sin(a) * h * 0.72 * u), glow_b if i % 2 == 0 else glow)


static func _loose_book(img: Image, at: Vector2, c: Color, u: float) -> void:
	var lift: float = absf(u * 2.0 - 1.0) * 4.0
	for s: float in [-1.0, 1.0]:
		B.line(img, at, at + Vector2(s * 5.0, -lift), B.INK, 4)
		B.line(img, at, at + Vector2(s * 4.0, -lift), c, 3)
		B.line(img, at + Vector2(0.0, -1.0), at + Vector2(s * 4.0, -lift - 1.0), _paper[3])


# --- Piezas ---------------------------------------------------------------------------

static func piece(id: String) -> Array[Image]:
	var out: Array[Image] = []
	match id:
		"proj_glass":
			for i: int in range(2):
				var img: Image = B.canvas(18, 11)
				_poly(img, [Vector2(1, 5.5), Vector2(6, 1.5), Vector2(17, 5.5), Vector2(6, 9.5)] as Array[Vector2], _glass[2])
				_poly(img, [Vector2(1, 5.5), Vector2(6, 1.5), Vector2(17, 5.5)] as Array[Vector2], _glass[3])
				B.line(img, Vector2(3, 6), Vector2(14, 6), Color.WHITE if i == 0 else _glass[1])
				B.outline(img, Color("#0a2a3a"))
				out.append(img)
		"proj_sting":
			for i: int in range(2):
				# Una avispilla que es casi todo aguijón
				var img: Image = B.canvas(20, 13)
				B.line(img, Vector2(6, 5), Vector2(3, 1 + i * 2), _wax[3], 2)
				B.line(img, Vector2(6, 7), Vector2(3, 11 - i * 2), _wax[3], 2)
				B.blob(img, 7.0, 6.5, 4.4, 3.4, _amber, 0.1)
				B.rect(img, 6, 4, 1, 5, _chitin[0])
				B.rect(img, 9, 4, 1, 5, _chitin[0])
				_poly(img, [Vector2(10, 4), Vector2(19, 6.5), Vector2(10, 9)] as Array[Vector2], _wax[3])
				B.outline(img)
				out.append(img)
		"proj_page":
			for i: int in range(6):
				# Hoja que voltea: se estrecha y se dobla
				var a: float = TAU * float(i) / 6.0
				var img: Image = B.canvas(17, 17)
				var w: float = 2.0 + 4.5 * absf(cos(a * 0.5 + 0.3))
				var bend: float = sin(a) * 2.5
				_poly(img, [Vector2(8.5 - w, 3.0 + bend), Vector2(8.5 + w, 3.0 - bend), Vector2(8.5 + w, 13.0 - bend), Vector2(8.5 - w, 13.0 + bend)] as Array[Vector2], _paper[3] if i % 3 != 0 else _paper[2])
				for k: int in range(3):
					B.line(img, Vector2(9.5 - w, 5.0 + float(k) * 2.6 + bend * 0.7), Vector2(7.5 + w, 5.0 + float(k) * 2.6 - bend * 0.7), Color("#4a5aa8"))
				B.outline(img, Color("#241a34"))
				out.append(img)
		"boss_wall_glass":
			for i: int in range(5):
				# Haz de cristales: uno alto y dos menores
				var img: Image = B.canvas(20, 38)
				var tall: float = [30.0, 23.0, 34.0, 26.0, 20.0][i]
				var lean: float = [-1.5, 2.0, 0.5, -2.5, 1.5][i]
				for c: Vector3 in [Vector3(5.5, tall * 0.55, -3.0), Vector3(14.5, tall * 0.62, 3.0), Vector3(10.0, tall, lean)]:
					var foot := Vector2(c.x, 36.0)
					var top := Vector2(c.x + c.z, 36.0 - c.y)
					var half: float = 4.4 if c.y == tall else 3.2
					_poly(img, [foot + Vector2(-half, 0.0), top + Vector2(-half * 0.7, 5.0), top, foot + Vector2(0.0, 0.0)] as Array[Vector2], _glass[3])
					_poly(img, [foot, top, top + Vector2(half * 0.8, 6.0), foot + Vector2(half, 0.0)] as Array[Vector2], _glass[1])
					_poly(img, [foot + Vector2(-half * 0.4, 0.0), top + Vector2(-half * 0.2, 4.0), top + Vector2(half * 0.2, 5.0), foot + Vector2(half * 0.4, 0.0)] as Array[Vector2], _glass[2])
				for x: int in range(3, 17):
					B.rect(img, x, 35 - (x * 7 + i) % 2, 1, 3, _sand[2] if x % 3 != 0 else _sand[1])
				B.outline(img, Color("#0a2a3a"))
				out.append(img)
		"boss_wall_shelf":
			for i: int in range(4):
				var img: Image = B.canvas(20, 40)
				B.rect(img, 1, 3, 18, 35, _wood[0])
				B.rect(img, 1, 3, 2, 35, _wood[2])
				B.rect(img, 17, 3, 2, 35, _wood[1])
				B.rect(img, 0, 1, 20, 3, _wood[2])
				B.rect(img, 0, 1, 20, 1, _wood[3])
				for row: int in range(3):
					var y: int = 5 + row * 11
					var x: int = 3
					var k: int = 0
					while x < 16:
						var n: int = (i * 13 + row * 5 + k * 7) % 9
						var bw: int = mini(2 + n % 2, 17 - x)
						var bh: int = 6 + n % 4
						if n != 4:
							var c: Color = SPINES[(i + row * 2 + k) % SPINES.size()]
							B.rect(img, x, y + 9 - bh, bw, bh, c)
							B.rect(img, x, y + 9 - bh, 1, bh, c.lightened(0.28))
						x += bw
						k += 1
					B.rect(img, 1, y + 9, 18, 2, _wood[2])
					B.rect(img, 1, y + 9, 18, 1, _wood[3])
				B.outline(img)
				out.append(img)
	return out
