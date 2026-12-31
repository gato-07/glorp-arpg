class_name FoeArchive
extends RefCounted
## Habitantes del Archivo sin Fondo: papel, cuero y tinta. Posturas como en MinionArt; el tomo suma shut
## (cerrado, de 0 a 1), sub (hecho charco) y open (en blanco, vulnerable).

const B := preload("res://src/render/pixel_brush.gd")
const K := preload("res://src/render/foes/foe_kit.gd")

const SPRITES: Dictionary = {
	"ink_tome_archive": Vector2i(46, 40), "void_acolyte_archive": Vector2i(38, 42),
	"coil_drone_archive": Vector2i(34, 42), "volt_leech_archive": Vector2i(44, 36),
}
const NAMES: Dictionary = {
	"ink_tome_archive": "Tomo de Tinta", "void_acolyte_archive": "Escriba Plegado",
	"coil_drone_archive": "Farolillo de Tinta", "volt_leech_archive": "Lombriz de Biblioteca",
}
const RAISE: Dictionary = {"void_acolyte_archive": 8.0, "coil_drone_archive": 9.0}
const SHOTS: Dictionary = {"proj_folio": Vector2i(12, 12), "proj_ink": Vector2i(14, 9)}
const STYLE: Dictionary = {
	"tone": Color("#7fa8ff"), "tell": Color("#a9c4ff"), "charge": Color(1.1, 1.4, 2.1),
	"champion": Color(0.92, 1.00, 1.16), "guardian": Color(1.08, 0.98, 0.88),
	"shots": {"proj_void": "proj_folio", "proj_tech": "proj_ink"},
}

static var _paper: Array[Color] = [Color("#8c7a66"), Color("#cfbe9c"), Color("#f0e5c8"), Color("#fffdf0")]
static var _ink: Array[Color] = [Color("#0d1430"), Color("#1d2c5c"), Color("#38549a"), Color("#86acf0")]
static var _cover: Array[Color] = [Color("#3c1422"), Color("#702638"), Color("#a8404c"), Color("#dc8074")]
static var _pink: Array[Color] = [Color("#a8606c"), Color("#eaa49a"), Color("#ffd2bc"), Color("#fff4e4")]
static var _brass: Array[Color] = [Color("#6a4820"), Color("#b2822e"), Color("#e8bc55"), Color("#fff0b0")]
static var _flame: Array[Color] = [Color("#2a50c0"), Color("#5a90ff"), Color("#a8ccff"), Color("#ffffff")]


static func draw(id: String, p: Dictionary) -> Image:
	match id:
		"proj_folio":
			return _page_shot()
		"proj_ink":
			return _ink_shot()
		"ink_tome_archive":
			return _tome(p)
		"void_acolyte_archive":
			return _scribe(p)
		"coil_drone_archive":
			return _lantern(p)
	return _worm(p)


static func _page_shot() -> Image:
	var img: Image = B.canvas(12, 12)
	K.poly(img, PackedVector2Array([Vector2(1, 3), Vector2(8, 1), Vector2(11, 8), Vector2(4, 11)]), _paper[3])
	for i: int in range(3):
		B.line(img, Vector2(3.0 + float(i) * 0.8, 4.0 + float(i) * 2.0), Vector2(7.0 + float(i) * 0.8, 3.0 + float(i) * 2.0), _ink[2])
	B.outline(img, _ink[1])
	return img


static func _ink_shot() -> Image:
	var img: Image = B.canvas(14, 9)
	B.line(img, Vector2(1, 4), Vector2(6, 4), _flame[1])
	B.blob(img, 9.0, 4.5, 3.8, 3.2, _flame)
	B.rect(img, 2, 2, 2, 1, _flame[1])
	B.rect(img, 1, 6, 2, 1, _flame[0])
	B.outline(img, _ink[0])
	return img


static func _puddle(img: Image, at: Vector2, rx: float, ry: float, t: float) -> void:
	B.disc(img, at.x, at.y, rx, ry, _ink[0])
	B.disc(img, at.x - 1.0, at.y - 0.4, rx * 0.8, ry * 0.6, _ink[1])
	for i: int in range(4):
		var a: float = float(i) * 1.7 + t * TAU
		B.px(img, roundi(at.x + cos(a) * rx * 0.6), roundi(at.y + sin(a) * ry * 0.5), _ink[3])


## Libro con dientes. Cerrado y con las hebillas puestas resiste; abierto escupe hojas; se mueve por
## el suelo hecho charco.
static func _tome(p: Dictionary) -> Image:
	var img: Image = B.canvas(46, 40)
	var t: float = K.f(p, "t")
	var move: float = K.f(p, "move")
	var wind: float = K.f(p, "wind")
	var strike: float = K.f(p, "strike")
	var hurt: float = K.f(p, "hurt")
	var shut: float = K.f(p, "shut")
	var block: float = K.f(p, "block")
	var dead: bool = K.f(p, "dying") > 0.0
	var g: float = 38.0
	if K.f(p, "sub") > 0.5:
		# Charco que corre, con el lomo asomando
		_puddle(img, Vector2(22.0 + sin(t * TAU) * 0.8, g - 4.0), 15.0 + sin(t * TAU * 2.0) * 1.2, 4.0, t)
		for i: int in range(3):
			var v: float = fposmod(t + float(i) * 0.33, 1.0)
			B.disc(img, 8.0 - v * 5.0, g - 4.0 + float(i - 1) * 1.6, 2.4 * (1.0 - v) + 0.6, 1.2, _ink[1])
		B.rect(img, 19, roundi(g) - 9 - roundi(absf(sin(t * TAU))), 11, 5, _cover[1])
		B.rect(img, 19, roundi(g) - 9 - roundi(absf(sin(t * TAU))), 11, 1, _cover[3])
		B.rect(img, 22, roundi(g) - 9 - roundi(absf(sin(t * TAU))), 2, 5, _brass[2])
		B.outline(img, B.INK)
		return img
	if K.f(p, "open") > 0.5:
		return _tome_open(img, p)

	_puddle(img, Vector2(21.0, g - 2.0), 13.0 + sin(t * TAU) * 0.8, 2.4, t)
	var hop: float = absf(sin(t * TAU)) * 3.0 * move + strike * 2.0
	var cx: float = 21.0 + K.f(p, "lean") - wind * 2.0 + strike * 3.0
	var gape: float = clampf(1.0 - shut, 0.0, 1.0) * (0.35 + wind * 0.45 + strike * 0.65)
	var base: float = g - 3.0 - hop
	var tall: float = 27.0 - wind * 2.0 + strike * 1.5 - hurt * 2.0 + sin(t * TAU) * 0.6 * (1.0 - move)
	var shear: float = sin(t * TAU) * 1.4 * move - wind * 2.0 + strike * 4.0 - hurt * 3.0
	# Tapa trasera, taco de hojas y tapa delantera que se abre como una mandíbula
	var spine_x: float = cx - 9.0
	var back := PackedVector2Array([Vector2(spine_x, base), Vector2(spine_x + shear, base - tall), Vector2(cx + 10.0 + shear, base - tall - gape * 3.0), Vector2(cx + 10.0, base)])
	K.poly(img, back, _cover[0])
	K.poly(img, PackedVector2Array([Vector2(spine_x + 2.0, base - 2.0), Vector2(spine_x + 2.0 + shear, base - tall + 2.0), Vector2(cx + 8.0 + shear, base - tall + 1.0 - gape * 2.0), Vector2(cx + 8.0, base - 2.0)]), _paper[2])
	for i: int in range(4):
		B.line(img, Vector2(cx + 1.0 + float(i) * 2.0, base - 3.0), Vector2(cx + 1.0 + float(i) * 2.0 + shear, base - tall + 2.0), _paper[1 if i % 2 == 0 else 3])
	if gape > 0.1:
		# Boca negra entre hojas, con dientes de papel y la lengua de cinta
		var m := Vector2(cx + 3.0 + shear * 0.5, base - tall * 0.42)
		B.disc(img, m.x, m.y, 7.0, 3.0 + gape * 6.0, _ink[0])
		for i: int in range(4):
			B.px(img, roundi(m.x - 4.0 + float(i) * 3.0), roundi(m.y - 2.0 - gape * 5.0), _paper[3])
			B.rect(img, roundi(m.x - 4.0 + float(i) * 3.0), roundi(m.y - 3.0 - gape * 5.0), 2, 2, _paper[3])
			B.rect(img, roundi(m.x - 4.0 + float(i) * 3.0), roundi(m.y + 1.0 + gape * 4.0), 2, 2, _paper[3])
		B.line(img, m + Vector2(0.0, 2.0), m + Vector2(8.0, 4.0 + sin(t * TAU) * 1.0), _cover[2], 2)
	# Tapa delantera: abatida hacia la izquierda según lo abierto
	var swing: float = lerpf(19.0, 5.0, clampf(gape * 1.3, 0.0, 1.0))
	var lift: float = gape * 5.0
	var front := PackedVector2Array([Vector2(spine_x, base), Vector2(spine_x + shear, base - tall), Vector2(spine_x + swing + shear, base - tall + lift), Vector2(spine_x + swing, base + 1.0 - lift * 0.3)])
	K.poly(img, front, _cover[1])
	K.poly(img, PackedVector2Array([front[0], front[1], front[1].lerp(front[2], 0.18), front[0].lerp(front[3], 0.18)]), _cover[2])
	B.line(img, front[1], front[2], _cover[3])
	for v: float in [0.16, 0.84]:
		B.line(img, front[0].lerp(front[1], v), front[0].lerp(front[1], v) + Vector2(3.0, 0.0), _brass[2], 2)
	for q: Vector2 in [front[2], front[3]]:
		B.rect(img, roundi(q.x) - 3, roundi(q.y) - (0 if q == front[2] else 3), 3, 3, _brass[2])
	# Ojo en la cubierta: es la cara mientras está cerrado
	var e: Vector2 = (front[0] + front[1] + front[2] + front[3]) * 0.25 + Vector2(1.0, -2.0)
	var ew: float = lerpf(5.4, 1.6, clampf(gape * 1.4, 0.0, 1.0))
	B.disc(img, e.x, e.y, ew + 1.0, 4.6, _brass[1])
	match int(p.get("eyes", 0)):
		1:
			B.disc(img, e.x, e.y, ew, 3.6, _cover[1])
			B.rect(img, roundi(e.x - ew), roundi(e.y), roundi(ew * 2.0), 1, _cover[0])
		2:
			B.disc(img, e.x, e.y, ew, 3.6, _paper[2])
			B.line(img, e + Vector2(-2.0, -2.0), e + Vector2(2.0, 1.0), _ink[1])
			B.line(img, e + Vector2(-2.0, 1.0), e + Vector2(2.0, -2.0), _ink[1])
		_:
			B.disc(img, e.x, e.y, ew, 3.6, _paper[3])
			B.disc(img, e.x + 1.0 + move * 0.6, e.y, minf(ew, 2.2), 2.6, _ink[2] if not dead else _paper[0])
			B.rect(img, roundi(e.x) + 1, roundi(e.y) - 1, 1, 2, _ink[0])
			B.px(img, roundi(e.x) - 1, roundi(e.y) - 2, Color.WHITE)
	if shut > 0.8:
		# Correas con hebilla: cerrado de verdad
		for v: float in [0.30, 0.76]:
			var a: Vector2 = front[0].lerp(front[1], v)
			var b: Vector2 = Vector2(cx + 10.0, base).lerp(Vector2(cx + 10.0 + shear, base - tall), v)
			B.line(img, Vector2(lerpf(a.x, b.x, 0.72), b.y), b, _cover[0], 2)
			B.rect(img, roundi(lerpf(a.x, b.x, 0.86)) - 1, roundi(b.y) - 1, 3, 4, _brass[3 if block > 0.0 else 2])
	B.outline(img)
	if block > 0.4:
		for q: Vector2 in [Vector2(1.0, -0.7), Vector2(1.3, 0.0), Vector2(0.9, 0.8)]:
			B.line(img, Vector2(cx, base - 14.0) + q * 13.0, Vector2(cx, base - 14.0) + q * 16.0, _brass[3])
	if wind > 0.4:
		for i: int in range(5):
			var a: float = float(i) * TAU / 5.0 + t * 8.0
			B.rect(img, roundi(cx + 5.0 + cos(a) * (15.0 - wind * 6.0)), roundi(base - 13.0 + sin(a) * (13.0 - wind * 5.0)), 2, 2, _paper[3] if i % 2 == 0 else _ink[3])
	elif strike > 0.2:
		for i: int in range(4):
			var far: float = 8.0 + (1.0 - strike) * 8.0
			var q := Vector2(cx + 6.0 + far, base - 22.0 + float(i) * 5.0)
			K.poly(img, PackedVector2Array([q, q + Vector2(4.0, -1.0), q + Vector2(5.0, 2.0), q + Vector2(1.0, 3.0)]), _paper[3])
	return img


# Tirado boca arriba, abierto de par en par y con las hojas en blanco.
static func _tome_open(img: Image, p: Dictionary) -> Image:
	var t: float = K.f(p, "t")
	var dead: bool = K.f(p, "dying") > 0.0
	var cx: float = 22.0 + K.f(p, "lean") * 0.6
	_puddle(img, Vector2(cx, 35.0), 19.0, 3.0, t)
	for side: float in [-1.0, 1.0]:
		K.poly(img, PackedVector2Array([Vector2(cx, 34.0), Vector2(cx, 25.0), Vector2(cx + side * 19.0, 20.0), Vector2(cx + side * 19.0, 31.0)]), _cover[1 if side < 0.0 else 0])
		K.poly(img, PackedVector2Array([Vector2(cx, 32.0), Vector2(cx, 21.0), Vector2(cx + side * 9.0, 16.0), Vector2(cx + side * 17.0, 18.0), Vector2(cx + side * 17.0, 29.0), Vector2(cx + side * 9.0, 27.0)]), _paper[3 if side < 0.0 else 2])
		for i: int in range(3):
			B.line(img, Vector2(cx + side * 1.0, 33.0 - float(i)), Vector2(cx + side * 17.0, 30.0 - float(i)), _paper[0 if i == 1 else 1])
	B.line(img, Vector2(cx, 21.0), Vector2(cx, 33.0), _paper[0])
	# Una hoja suelta que no se decide
	if not dead:
		var a: float = -PI * 0.5 + sin(t * TAU) * 0.7
		var way := Vector2.from_angle(a)
		K.poly(img, PackedVector2Array([Vector2(cx - 1.0, 21.0), Vector2(cx - 1.0, 21.0) + way * 13.0, Vector2(cx + 2.0, 24.0) + way * 13.0, Vector2(cx + 2.0, 26.0)]), _paper[2])
	# Cara mareada en la página izquierda, y el corazón de tinta al descubierto
	for ox: float in [-12.0, -6.0]:
		for d: float in [0.0, 1.0, 2.0]:
			var a: float = d * 2.2 + t * TAU
			B.px(img, roundi(cx + ox + cos(a) * (0.6 + d * 0.7)), roundi(22.0 + sin(a) * (0.6 + d * 0.7)), _ink[1])
	B.rect(img, roundi(cx) - 11, 26, 5, 1, _ink[1])
	var beat: float = 2.6 + absf(sin(t * TAU)) * 1.2
	B.disc(img, cx + 9.0, 23.0, beat, beat * 0.8, _ink[2] if not dead else _paper[0])
	B.px(img, roundi(cx + 8.0), 22, _ink[3])
	B.outline(img)
	if not dead:
		K.dizzy(img, Vector2(cx - 8.0, 9.0), t, _brass[3])
	return img


## Figura de papel doblado: cucurucho altísimo, túnica de pliegues y una pluma que le dobla en tamaño.
static func _scribe(p: Dictionary) -> Image:
	var img: Image = B.canvas(38, 42)
	var t: float = K.f(p, "t")
	var move: float = K.f(p, "move")
	var wind: float = K.f(p, "wind")
	var strike: float = K.f(p, "strike")
	var hurt: float = K.f(p, "hurt")
	var dead: bool = K.f(p, "dying") > 0.0
	var wave: float = sin(t * TAU)
	var lean: float = K.f(p, "lean") + move * 1.5 - wind * 1.2 + strike * 2.0
	var cx: float = 17.0
	var g: float = 39.0 + wave * 0.9 - strike * 1.5 + wind
	var sway: float = -move * 2.8 + cos(t * TAU) + hurt * 2.6 - strike * 2.6
	var sh := Vector2(cx + lean, g - 16.0)
	# Túnica en acordeón: pliegues rectos, bajo en zigzag manchado de tinta
	for x: int in range(-9, 10):
		var u: float = float(x) / 9.0
		var fold: int = posmod(x + 9, 4)
		var top: float = sh.y + absf(u) * 2.0
		var bottom: float = g - 1.0 - absf(float(fold) - 1.5) * 1.4
		var n: int = roundi(bottom - top)
		for i: int in range(n):
			var v: float = float(i) / maxf(1.0, float(n - 1))
			var at_x: float = lerpf(sh.x + u * 4.4, cx + sway + u * 9.4, v)
			var c: Color = _paper[[3, 2, 1, 0][fold] if u < 0.55 else [2, 1, 1, 0][fold]]
			var soak: float = 0.74 + 0.10 * sin(float(x) * 1.3 + t * TAU)
			if v > soak:
				c = _ink[1 if fold > 1 else 2]
			B.px(img, roundi(at_x), roundi(top) + i, c)
			B.px(img, roundi(at_x + 0.5), roundi(top) + i, c)
	# Renglones escritos en el pecho
	for i: int in range(3):
		B.rect(img, roundi(lerpf(sh.x, cx + sway, float(i) * 0.12)) - 2, roundi(sh.y) + 4 + i * 2, 5 - i, 1, _ink[2])
	# Brazos: mangas de papel enrollado
	var hl: Vector2 = (sh + Vector2(-6.0, 7.0 + wave * 0.6)).lerp(sh + Vector2(-5.0, 0.0), wind).lerp(sh + Vector2(4.0, 3.0), strike) + Vector2(-3.0, -4.0) * hurt
	var hr: Vector2 = (sh + Vector2(9.0, 5.0 - wave * 0.6)).lerp(sh + Vector2(7.0, -5.0), wind).lerp(sh + Vector2(13.0, 1.0), strike) + Vector2(2.0, -4.0) * hurt
	for a: Array in [[sh + Vector2(-4.0, 1.0), hl, 2], [sh + Vector2(4.0, 1.0), hr, 1]]:
		var to: Vector2 = a[1]
		B.line(img, a[0] as Vector2, to, _paper[int(a[2])], 3)
		B.rect(img, roundi(to.x) - 1, roundi(to.y) - 1, 3, 3, _ink[1])
	# Pluma enorme
	var pd: Vector2 = Vector2.from_angle(lerpf(lerpf(-1.35 + wave * 0.05, -2.3, wind), -0.5, strike))
	var nib: Vector2 = hr - pd * 6.0
	var top_f: Vector2 = hr + pd * 13.0
	for i: int in range(11):
		var v: float = float(i) / 10.0
		var q: Vector2 = hr + pd * (2.0 + v * 12.0)
		var w: float = sin(v * PI * 0.9 + 0.2) * 3.0
		B.line(img, q, q + (pd.orthogonal() - pd * 0.6) * w, _ink[2 if i % 3 != 0 else 3])
		B.line(img, q, q - (pd.orthogonal() + pd * 0.6) * w, _ink[2 if i % 3 != 1 else 1])
	B.line(img, nib, top_f, _paper[3])
	B.line(img, nib, nib + pd * 2.0, _brass[2])
	# Cara: un hueco de tinta bajo el cucurucho
	var hd := Vector2(sh.x + 0.5 - hurt, sh.y - 4.0 + hurt * 0.8)
	B.blob(img, hd.x, hd.y, 5.0, 4.6, _paper)
	B.disc(img, hd.x + 1.0, hd.y + 0.6, 3.6, 3.2, _ink[0])
	var tip: Vector2 = hd + Vector2(-3.0 + sway * 0.6 - wind, -18.0 + hurt * 3.0 + (6.0 if dead else 0.0))
	K.poly(img, PackedVector2Array([hd + Vector2(-7.0, -1.0), tip, hd + Vector2(7.0, -2.0)]), _paper[1])
	K.poly(img, PackedVector2Array([hd + Vector2(-7.0, -1.0), tip, hd + Vector2(1.0, -1.6)]), _paper[3])
	B.line(img, hd + Vector2(-7.0, -1.0), hd + Vector2(7.0, -2.0), _paper[0])
	B.line(img, hd + Vector2(-3.0, -5.0), hd + Vector2(2.0, -6.0), _ink[2])
	B.line(img, hd + Vector2(-3.0, -8.0), hd + Vector2(0.0, -9.0), _ink[2])
	var ex: int = roundi(hd.x) - 1
	var ey: int = roundi(hd.y)
	match int(p.get("eyes", 0)):
		1:
			B.rect(img, ex, ey + 1, 4, 1, _ink[2])
		2:
			B.px(img, ex, ey, _flame[2])
			B.px(img, ex + 3, ey + 1, _flame[2])
		_:
			for ox: int in [0, 3]:
				B.rect(img, ex + ox, ey, 1, 2, _flame[2] if wind + strike < 0.5 else Color.WHITE)
	B.outline(img)
	if dead:
		return img
	var orb: Vector2 = nib
	if wind > 0.0:
		# Una hoja se escribe sola en el aire
		var q: Vector2 = sh + Vector2(11.0, -9.0)
		var s: float = 1.0 + wind * 3.4
		K.poly(img, PackedVector2Array([q + Vector2(-s, -s), q + Vector2(s, -s * 0.8), q + Vector2(s * 0.9, s), q + Vector2(-s * 0.9, s * 1.1)]), _paper[3])
		for i: int in range(roundi(wind * 3.0)):
			B.rect(img, roundi(q.x - s * 0.6), roundi(q.y - s * 0.5) + i * 2, roundi(s * 1.2), 1, _ink[2])
	elif strike > 0.1:
		for i: int in range(6):
			B.rect(img, roundi(orb.x + 6.0 + float(i) * 1.5 * (1.4 - strike)), roundi(orb.y - 4.0 + float((i * 5) % 9)), 2 if i % 2 == 0 else 1, 1, _ink[3])
	else:
		B.px(img, roundi(orb.x), roundi(orb.y + 1.0 + fposmod(t, 1.0) * 5.0), _ink[2])
	return img


## Farol de papel plegado que flota, con fuego azul dentro y dos hojas por alas.
static func _lantern(p: Dictionary) -> Image:
	var img: Image = B.canvas(34, 42)
	var t: float = K.f(p, "t")
	var move: float = K.f(p, "move")
	var wind: float = K.f(p, "wind")
	var strike: float = K.f(p, "strike")
	var hurt: float = K.f(p, "hurt")
	var dead: bool = K.f(p, "dying") > 0.0
	var c := Vector2(16.5 + K.f(p, "lean") - wind * 1.5 - strike * 2.0, 20.0 + sin(t * TAU) * 1.2 + (8.0 if dead else 0.0))
	var squash: float = wind * 2.0 - strike * 2.4 + hurt * 1.5 + sin(t * TAU) * 0.4
	var tilt: float = move * 1.6 + wind * 0.8 - strike * 1.5 - hurt * 2.0
	# Alas de papel
	var flap: float = sin(t * TAU * 2.0)
	for side: float in [-1.0, 1.0]:
		var root: Vector2 = c + Vector2(side * 7.0, -3.0)
		var end: Vector2 = root + Vector2(side * 7.0, -4.0 - flap * 4.0 if not dead else 5.0)
		K.poly(img, PackedVector2Array([root + Vector2(0.0, -2.0), end + Vector2(0.0, -2.0), end + Vector2(-side * 1.0, 4.0), root + Vector2(0.0, 4.0)]), _paper[2 if side < 0.0 else 1])
		B.line(img, root + Vector2(side, 0.0), end + Vector2(-side, 0.0), _ink[2])
	# Asa, tapa y culo de latón
	B.line(img, c + Vector2(-2.0 + tilt, -15.0 + squash), c + Vector2(2.0 + tilt, -15.0 + squash), _brass[2])
	B.line(img, c + Vector2(-2.0 + tilt, -14.0 + squash), c + Vector2(-2.0 + tilt * 0.8, -11.0 + squash), _brass[1])
	B.line(img, c + Vector2(2.0 + tilt, -14.0 + squash), c + Vector2(2.0 + tilt * 0.8, -11.0 + squash), _brass[1])
	# Cuerpo de fuelle: anillos anchos y estrechos
	var rows: int = roundi(19.0 - squash * 1.6)
	for i: int in range(rows):
		var v: float = float(i) / float(rows - 1)
		var half: float = 4.6 + sin(v * PI) * 5.0 + squash * 0.4 - (1.0 if i % 4 == 3 else 0.0)
		var mid: float = c.x + tilt * (0.6 - v)
		var y: int = roundi(c.y - float(rows) * 0.5) + i
		for x: int in range(roundi(mid - half), roundi(mid + half) + 1):
			var u: float = (float(x) - mid) / half
			var k: int = 0 if i % 4 == 3 else (3 if u < -0.3 else (2 if u < 0.45 else 1))
			var col: Color = _paper[k]
			if not dead and absf(u) < 0.62 and i % 4 != 3:
				col = col.lerp(_flame[2], 0.35 + wind * 0.3) # la llama se transparenta
			B.px(img, x, y, col)
	var cap_y: int = roundi(c.y - float(rows) * 0.5)
	B.rect(img, roundi(c.x + tilt * 0.6) - 5, cap_y - 2, 11, 3, _brass[1])
	B.rect(img, roundi(c.x + tilt * 0.6) - 5, cap_y - 2, 8, 1, _brass[3])
	var foot_y: int = cap_y + rows
	B.rect(img, roundi(c.x - tilt * 0.4) - 4, foot_y - 1, 9, 2, _brass[1])
	B.rect(img, roundi(c.x - tilt * 0.4) - 4, foot_y - 1, 5, 1, _brass[2])
	# Borla con un tintero de péndulo
	var swing: float = -move * 2.2 + cos(t * TAU) * 1.2 + strike * 2.5 + hurt * 2.0
	var knot := Vector2(c.x - tilt * 0.4, float(foot_y) + 1.0)
	B.line(img, knot, knot + Vector2(swing * 0.6, 4.0), _cover[2])
	B.rect(img, roundi(knot.x + swing * 0.6) - 1, roundi(knot.y) + 4, 3, 4, _cover[2])
	B.rect(img, roundi(knot.x + swing * 0.6) - 1, roundi(knot.y) + 7, 3, 1, _cover[3])
	# Cara recortada en el papel
	var fx: int = roundi(c.x + 1.0 + tilt * 0.2)
	var fy: int = roundi(c.y) - 3
	match int(p.get("eyes", 0)):
		1:
			B.rect(img, fx - 4, fy + 1, 3, 1, _ink[1])
			B.rect(img, fx + 2, fy + 1, 3, 1, _ink[1])
		2:
			for ox: int in [-4, 2]:
				B.line(img, Vector2(fx + ox, fy), Vector2(fx + ox + 2, fy + 2), _ink[0])
				B.line(img, Vector2(fx + ox, fy + 2), Vector2(fx + ox + 2, fy), _ink[0])
		_:
			K.poly(img, PackedVector2Array([Vector2(fx - 5, fy + 3), Vector2(fx - 4, fy - 1), Vector2(fx - 1, fy + 3)]), _ink[0])
			K.poly(img, PackedVector2Array([Vector2(fx + 2, fy + 3), Vector2(fx + 5, fy - 1), Vector2(fx + 6, fy + 3)]), _ink[0])
			B.px(img, fx - 3, fy + 1, _flame[3] if wind + strike > 0.4 else _flame[1])
			B.px(img, fx + 4, fy + 1, _flame[3] if wind + strike > 0.4 else _flame[1])
	var grin: int = 1 + roundi(wind * 2.0 + strike * 3.0)
	B.rect(img, fx - 3, fy + 6, 7, grin, _ink[0])
	for ox: int in [-2, 1]:
		B.px(img, fx + ox, fy + 6, _paper[3])
	B.outline(img)
	if dead:
		return img
	if wind > 0.0:
		for i: int in range(6):
			var a: float = float(i) * TAU / 6.0 + t * 8.0
			B.rect(img, roundi(c.x + cos(a) * (15.0 - wind * 5.0)), roundi(c.y + sin(a) * (14.0 - wind * 4.0)), 2, 2, _flame[2])
	elif strike > 0.1:
		var m := Vector2(c.x + 10.0, c.y + 3.0)
		for d: Vector2 in [Vector2(1.0, 0.0), Vector2(0.8, 0.5), Vector2(0.8, -0.5)]:
			B.line(img, m, m + d * (1.0 + strike * 5.0), _flame[2])
	else:
		K.motes(img, Vector2(c.x, float(cap_y) - 2.0), t, 3, 3.0, 6.0, _flame[2], _flame[1])
	return img


## Lombriz blanda con gafas y un marcapáginas por cola. Nada bajo la tinta y salta a morder.
static func _worm(p: Dictionary) -> Image:
	var img: Image = B.canvas(44, 36)
	var t: float = K.f(p, "t")
	var move: float = K.f(p, "move")
	var wind: float = K.f(p, "wind")
	var strike: float = K.f(p, "strike")
	var hurt: float = K.f(p, "hurt")
	var flop: float = K.f(p, "flop")
	var rise: float = K.f(p, "rise")
	var arc: float = K.f(p, "arc")
	var dead: bool = K.f(p, "dying") > 0.0
	var wl: float = 32.0
	if K.f(p, "sub") > 0.5:
		# Un bulto de tinta que corre bajo el suelo, con las gafas fuera
		for k: int in range(8):
			var v: float = float(k) / 7.0
			B.disc(img, 33.0 - v * 25.0, wl - 3.0 + sin(t * TAU - v * 5.0) * 1.6, 4.0 - v * 2.2, 2.4 - v * 1.2, Color(_ink[1], 0.62))
		for i: int in range(5 + roundi(move * 3.0)):
			if (i + int(t * 8.0)) % 3 != 0:
				B.px(img, roundi(30.0 - float(i) * 3.0), roundi(wl - 6.0 + sin(float(i) + t * TAU)), _ink[3])
		var y: int = roundi(wl - 7.0 + sin(t * TAU) * 0.8)
		for ox: int in [30, 35]:
			B.rect(img, ox, y, 4, 4, _brass[2])
			B.rect(img, ox + 1, y + 1, 2, 2, _flame[2])
		B.px(img, 34, y + 1, _brass[2])
		return img
	var spine: Array[Vector2] = []
	for k: int in range(11):
		var v: float = float(k) / 10.0
		var up := Vector2(14.0 + v * 9.0 + sin(v * 5.0 + t * TAU) * 1.6 - wind * 4.0 * v, wl - 1.0 - v * (17.0 + wind * 3.0) + hurt * 3.0 * v)
		var fly := Vector2(8.0 + v * 26.0, wl - rise - 6.0 + (v - 0.5) * arc * 12.0 - sin(v * PI) * 3.0)
		var flat := Vector2(7.0 + v * 26.0, wl - 3.0 - absf(sin(v * 6.0 + t * TAU)) * 1.8)
		spine.append(up.lerp(fly, clampf(rise / 6.0, 0.0, 1.0)).lerp(flat, flop))
	# Cinta roja por cola
	var tail: Vector2 = spine[0]
	if rise > 1.0 or flop > 0.5:
		B.line(img, tail, tail + Vector2(-6.0, 1.0 + sin(t * TAU)), _cover[2], 3)
		B.rect(img, roundi(tail.x) - 8, roundi(tail.y) - 1, 2, 1, _cover[2])
		B.rect(img, roundi(tail.x) - 8, roundi(tail.y) + 2, 2, 1, _cover[2])
	for k: int in range(11):
		var v: float = float(k) / 10.0
		var r: float = 2.6 + sin(v * PI * 0.72) * 2.4 + (0.6 if k % 2 == 0 else 0.0)
		# A franjas: papel y la tinta que se ha comido
		B.blob(img, spine[k].x, spine[k].y, r, r * (0.78 if flop > 0.5 else 1.0), _pink if k % 3 != 1 else _ink, 0.10)
	# Cabeza con gafas y boca redonda
	var hd: Vector2 = spine[10] + Vector2(1.0, -1.0)
	var face: Vector2 = Vector2(0.9, -0.1 + arc * 0.4)
	B.blob(img, hd.x, hd.y, 5.8, 5.4, _pink, 0.14)
	var m: Vector2 = hd + face * 4.0 + Vector2(0.0, 2.6)
	var mr: float = 1.6 + wind * 1.0 + strike * 1.8 + hurt * 0.6
	B.disc(img, m.x, m.y, mr + 0.6, mr, _cover[1])
	B.disc(img, m.x, m.y, mr - 0.4, mr - 0.8, _ink[0])
	for i: int in range(4):
		var a: float = float(i) * TAU / 4.0 + 0.7
		B.px(img, roundi(m.x - 0.5 + cos(a) * mr), roundi(m.y - 0.5 + sin(a) * (mr - 0.4)), _paper[3])
	for i: int in range(2):
		var e := Vector2(roundf(hd.x) - 2.0 + float(i) * 5.0, roundf(hd.y) - 3.0 + (1.0 if hurt > 0.5 and i == 1 else 0.0))
		B.rect(img, int(e.x) - 1, int(e.y) - 1, 4, 4, _brass[2] if not dead else _brass[1])
		B.rect(img, int(e.x), int(e.y), 2, 2, _flame[3] if wind + strike > 0.4 else _flame[2])
		if int(p.get("eyes", 0)) == 1:
			B.rect(img, int(e.x), int(e.y), 2, 2, _paper[1])
		elif int(p.get("eyes", 0)) == 2 or dead:
			B.line(img, e, e + Vector2(1.0, 1.0), _ink[0])
		else:
			B.px(img, int(e.x) + 1, int(e.y) + 1, _ink[0])
	var grounded: bool = rise < 1.0 and flop < 0.5
	if grounded:
		img.fill_rect(Rect2i(0, roundi(wl), 44, 4), Color.TRANSPARENT)
	B.outline(img)
	if grounded and not dead:
		for i: int in range(22):
			if (i + int(t * 8.0)) % 5 != 0:
				var a: float = float(i) * TAU / 22.0
				B.px(img, roundi(15.0 + cos(a) * 10.0), roundi(wl + sin(a) * 2.4), _ink[2 if i % 2 == 0 else 1])
	if (wind + strike > 0.3) and not dead:
		for i: int in range(5):
			var q: Vector2 = spine[(i * 3 + int(t * 9.0)) % 11]
			var a: float = float(i) * 1.7 + t * 9.0
			B.rect(img, roundi(q.x + cos(a) * 8.0), roundi(q.y + sin(a) * 7.0), 2, 2 if i % 2 == 0 else 1, _ink[3 if i % 2 == 0 else 2])
	return img
