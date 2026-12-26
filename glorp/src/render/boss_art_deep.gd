class_name BossArtDeep
extends RefCounted
## Dibujo de la Anguila Madre y el Relojero de Hueso, con sus piezas sueltas (tramos del cuerpo
## y engranaje). Mismas claves de postura que BossArt.

const B := preload("res://src/render/pixel_brush.gd")

static var _skin: Array[Color] = [Color("#10203a"), Color("#1d4560"), Color("#2f7a86"), Color("#74cdb8")]
static var _skin2: Array[Color] = [Color("#1c1438"), Color("#38306e"), Color("#5a58a8"), Color("#a6a4ee")]
static var _belly: Array[Color] = [Color("#6a7a58"), Color("#a8b070"), Color("#d8d892"), Color("#f6f4c8")]
static var _bone: Array[Color] = [Color("#6e5a50"), Color("#b09a80"), Color("#e2d2ae"), Color("#fff6dc")]
static var _brass: Array[Color] = [Color("#5e3a1e"), Color("#a06a2a"), Color("#dca646"), Color("#ffe69a")]
static var _coat: Array[Color] = [Color("#1c1626"), Color("#33263e"), Color("#523a58"), Color("#7c5a7c")]


static func _f(p: Dictionary, k: String, def: float = 0.0) -> float:
	return float(p.get(k, def))


static func _v(p: Dictionary, k: String, def: Vector2) -> Vector2:
	return p.get(k, def) as Vector2


static func _at(from: Vector2, angle: float, length: float) -> Vector2:
	return from + Vector2(cos(angle), sin(angle)) * length


## Anguila Madre. Lienzo 96x70, línea de agua en y=64. head: desplaza la cabeza; jaw: boca;
## sub: 0..1 hundida; tail: 0..1 cola en alto, con tail_a su inclinación.
static func eel(p: Dictionary) -> Image:
	var img: Image = B.canvas(96, 70)
	var p2: bool = p.has("p2")
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var charge: float = _f(p, "charge")
	var burst: float = _f(p, "burst")
	var hurt: float = _f(p, "hurt")
	var sleep: float = _f(p, "sleep")
	var limp: float = _f(p, "limp")
	var jaw: float = _f(p, "jaw") + (0.25 if p2 else 0.0)
	var sub: float = _f(p, "sub") + sleep * 0.62
	var glow := Color("#ffe95a") if p2 else Color("#5cf2e0")
	var glow_b := Color("#ffffff") if p2 else Color("#d8fff6")
	if sleep > 0.5 or limp > 0.85:
		glow = Color("#2f7a86")
		glow_b = Color("#74cdb8")
	var skin: Array[Color] = _skin2 if p2 else _skin
	var lit: bool = charge + burst > 0.5
	var wl: float = 62.0
	var drop: float = sub * 52.0
	var wave: float = sin(t * TAU) * (1.0 - limp)
	var lean: float = _f(p, "lean")

	# Cola: un arco que asoma detrás, o la aleta en alto cuando va a barrer
	var tail: float = _f(p, "tail")
	var ta: float = _f(p, "tail_a", -1.9) + wave * 0.08
	var tb := Vector2((20.0 if tail <= 0.05 else 25.0) - move * 2.0, wl + drop * 0.5)
	if tail > 0.05:
		var prev: Vector2 = tb
		for k: int in range(1, 13):
			var v: float = float(k) / 12.0
			var a: float = lerpf(-1.4, ta, v) + sin(v * 3.0 + t * TAU) * 0.18
			var q: Vector2 = prev + Vector2(cos(a), sin(a)) * 3.6 * tail
			B.blob(img, q.x, q.y, lerpf(5.0, 2.0, v), lerpf(4.6, 1.8, v), skin)
			if k % 3 == 0:
				B.px(img, roundi(q.x), roundi(q.y), glow)
			prev = q
		for f: float in [-0.9, -0.3, 0.3, 0.9]:
			B.line(img, prev, _at(prev, ta + f, 7.0 * tail), skin[2], 2)
			B.px(img, roundi(_at(prev, ta + f, 7.5 * tail).x), roundi(_at(prev, ta + f, 7.5 * tail).y), glow_b)
	else:
		for k: int in range(9):
			var v: float = float(k) / 8.0
			var q := Vector2(9.0 + v * 21.0 - move * wave, wl - sin(v * PI) * (10.0 + wave * 1.2) + drop * 0.7 + limp * 6.0)
			B.blob(img, q.x, q.y, 4.6, 4.6, skin)
			if k > 0 and k < 8:
				B.line(img, q + Vector2(-0.6, -4.0), q + Vector2(-2.4, -7.6 - (2.0 if p2 else 0.0)), skin[3] if k % 2 == 0 else glow)

	# Cuello en S: sale del agua, se arquea y sostiene la cabeza
	var base := Vector2(44.0, wl + 4.0 + drop)
	var head: Vector2 = Vector2(62.0 + lean, 25.0 + wave * 1.6 + drop + hurt * 3.0) + _v(p, "head", Vector2.ZERO)
	head += Vector2(4.0, 26.0) * limp
	head += Vector2(-2.0, 6.0) * sleep
	var c1 := Vector2(26.0 - _f(p, "coil") * 8.0 + lean * 0.4, 50.0 + drop)
	var c2 := Vector2(38.0 + lean * 0.8 - _f(p, "coil") * 6.0 + _v(p, "head", Vector2.ZERO).x * 0.3, 10.0 + drop + _v(p, "head", Vector2.ZERO).y * 0.7 + limp * 34.0 + _f(p, "coil") * 6.0)
	var spine: Array[Vector2] = []
	for k: int in range(23):
		spine.append(base.bezier_interpolate(c1, c2, head, float(k) / 22.0) + Vector2(sin(t * TAU - float(k) * 0.42) * 1.3 * (1.0 - limp), 0.0))
	# Aleta dorsal por detrás del cuerpo
	for k: int in range(3, 22, 2):
		var dir: Vector2 = (spine[mini(22, k + 1)] - spine[k - 1]).normalized()
		var n := Vector2(dir.y, -dir.x)
		var fin: float = (7.0 + (4.0 if p2 else 0.0) + charge * 3.0) * (0.6 + 0.4 * sin(float(k) * 0.35))
		var root: Vector2 = spine[k] + n * 4.0
		B.line(img, root, root + (n * 1.0 - dir * 0.55) * fin, skin[2], 2)
		B.line(img, root, root + (n * 1.0 - dir * 0.55) * fin, glow if lit or p2 else skin[3])
	for k: int in range(23):
		var v: float = float(k) / 22.0
		var r: float = lerpf(8.6, 5.4, v) + (sin(v * PI * 3.0 + t * TAU) * 0.4)
		B.blob(img, spine[k].x, spine[k].y, r, r, skin, 0.06)
	for k: int in range(1, 21):
		var dir: Vector2 = (spine[k + 1] - spine[k - 1]).normalized()
		var n := Vector2(-dir.y, dir.x)
		var r: float = lerpf(8.6, 5.4, float(k) / 22.0)
		var at: Vector2 = spine[k] + n * r * 0.52
		B.rect(img, roundi(at.x) - 1, roundi(at.y) - 1, 3, 2, _belly[2] if k % 2 == 0 else _belly[1])
		if k % 3 == 1:
			# Órganos eléctricos en el flanco: se encienden en cadena
			var on: bool = lit or fposmod(t * 2.0 - float(k) / 21.0, 1.0) < 0.3
			var organ: Vector2 = spine[k] - n * r * 0.22
			B.rect(img, roundi(organ.x) - 1, roundi(organ.y) - 1, 3, 2, glow_b if on else glow.darkened(0.35))
		if p2 and k % 4 == 2:
			B.line(img, spine[k] - n * r * 0.7, spine[k] + n * r * 0.3 + dir * 2.0, glow)

	# Cabeza: cráneo ancho, hocico y mandíbula
	var tilt: float = _f(p, "tilt")
	var fwd: Vector2 = Vector2(cos(tilt), sin(tilt))
	var up := Vector2(fwd.y, -fwd.x)
	var open: float = jaw * 0.9 + burst * 0.2
	var low: Vector2 = Vector2(cos(tilt + open), sin(tilt + open))
	B.disc(img, head.x + fwd.x * 6.0, head.y + 3.0 + fwd.y * 6.0, 5.0, 3.0 + jaw * 2.5, Color("#3a0a24"))
	for k: int in range(7):
		var q: Vector2 = head + low * float(k) * 2.4 - up * 4.0
		B.disc(img, q.x, q.y, 3.4 - float(k) * 0.28, 2.6 - float(k) * 0.2, _belly[1] if k > 0 else skin[1])
		if k > 1 and k % 2 == 0 and jaw > 0.1:
			B.px(img, roundi(q.x), roundi(q.y - 3.0), Color("#fffbe0"))
	if p2:
		# La mandíbula se le abre en dos garfios
		B.line(img, head + low * 6.0 - up * 4.0, _at(head - up * 6.0, tilt + open + 0.5, 16.0), skin[2], 3)
		B.line(img, _at(head - up * 6.0, tilt + open + 0.5, 11.0), _at(head - up * 6.0, tilt + open + 0.1, 19.0), Color("#fffbe0"))
	B.blob(img, head.x, head.y - 1.0, 8.0, 6.6, skin, 0.1)
	for k: int in range(6):
		var q: Vector2 = head + fwd * (3.0 + float(k) * 2.4) + up * (0.5 - float(k) * 0.3)
		B.blob(img, q.x, q.y, 5.0 - float(k) * 0.42, 3.8 - float(k) * 0.35, skin, 0.15)
		if k > 1 and k % 2 == 1 and jaw > 0.1:
			B.line(img, q - up * 3.0, q - up * 5.4, Color("#fffbe0"))
	B.line(img, head + Vector2(-3.0, 4.0), head + fwd * 14.0 - up * 2.0, skin[0])
	# Cresta y barbas luminosas
	for i: int in range(3 if not p2 else 5):
		var a: float = tilt - 2.2 - float(i) * 0.36
		var tip: Vector2 = _at(head, a, 12.0 + float(i % 2) * 3.0 + (5.0 if p2 else 0.0) + charge * 2.0)
		B.line(img, _at(head, a, 5.0), tip, skin[3] if i % 2 == 0 else skin[2], 2)
		B.px(img, roundi(tip.x), roundi(tip.y), glow_b)
	for side: int in [0, 1]:
		var b0: Vector2 = head + fwd * (13.0 - float(side) * 3.0)
		var b1: Vector2 = b0 + Vector2(4.0 - move * 5.0 + wave * 1.5, 6.0 + float(side) * 2.0)
		B.line(img, b0, b1, skin[3])
		B.rect(img, roundi(b1.x), roundi(b1.y), 2, 2, glow_b if lit else glow)
	# Ojo
	var eye: Vector2 = head + fwd * 3.0 + up * 2.2
	var ex: int = roundi(eye.x)
	var ey: int = roundi(eye.y)
	if sleep > 0.5 or limp > 0.8:
		B.rect(img, ex - 2, ey, 5, 1, skin[0])
	elif int(p.get("eyes", 0)) == 2:
		B.line(img, Vector2(ex - 2, ey - 1), Vector2(ex + 1, ey + 1), glow_b)
		B.line(img, Vector2(ex - 2, ey + 1), Vector2(ex + 1, ey - 1), glow_b)
	else:
		B.disc(img, eye.x + 0.5, eye.y + 0.5, 2.7, 2.4, skin[0])
		B.disc(img, eye.x + 0.5, eye.y + 0.5, 1.9, 1.7, Color("#ffe95a") if not p2 else Color.WHITE)
		if not p2:
			B.rect(img, ex, ey - 1, 1, 3, Color("#10203a"))
		B.line(img, Vector2(ex - 3, ey - 3), Vector2(ex + 2, ey - 2), skin[0])

	# Todo lo que queda bajo la línea de agua desaparece
	for x: int in range(96):
		var edge: int = roundi(wl + 1.0 + 1.5 * sin(float(x) * 0.5 + t * TAU))
		img.fill_rect(Rect2i(x, edge, 1, 70 - edge), Color.TRANSPARENT)
	B.outline(img)
	_ripples(img, Vector2(43.0, wl + 1.0), 13.0, t, glow, glow_b, 1.0 - limp * 0.4)
	if tail <= 0.05 and sub < 0.6:
		_ripples(img, Vector2(19.0, wl + 1.0), 13.0, t + 0.4, glow, glow_b, 0.6)

	if lit:
		for i: int in range(5 + roundi(burst * 5.0)):
			var k: int = (i * 5 + int(t * 21.0)) % 21
			var q: Vector2 = spine[k]
			if q.y > wl - 2.0:
				continue
			var a: float = float(i) * 2.3 + t * 7.0
			var m: Vector2 = _at(q, a, 9.0)
			var e: Vector2 = _at(m, a + (0.9 if i % 2 == 0 else -0.9), 6.0 + burst * 5.0)
			B.line(img, _at(q, a, 5.0), m, glow_b)
			B.line(img, m, e, glow)
	return img


static func _ripples(img: Image, at: Vector2, radius: float, t: float, c: Color, hi: Color, amount: float) -> void:
	for ring: int in range(3):
		var r: float = radius * (0.75 + 0.28 * (float(ring) + fposmod(t, 1.0)))
		var n: int = int(r * 3.0)
		for i: int in range(n):
			if (i + ring * 3) % 7 >= int(5.0 * amount):
				continue
			var a: float = float(i) * TAU / float(n)
			B.px(img, roundi(at.x + cos(a) * r), roundi(at.y + sin(a) * r * 0.26), hi if ring == 0 and i % 3 == 0 else Color(c, 0.85 - 0.25 * float(ring)))


## Tramo de cuerpo que la sigue por el agua. size: 0 (junto a la cabeza) .. 1 (cola). Lienzo 24x22.
static func eel_segment(size: float, p2: bool, tail: bool) -> Image:
	var img: Image = B.canvas(24, 22)
	var skin: Array[Color] = _skin2 if p2 else _skin
	var glow := Color("#ffe95a") if p2 else Color("#5cf2e0")
	var r: float = lerpf(8.4, 4.2, size)
	var cy: float = 20.0 - r * 0.55
	for i: int in range(-1, 2):
		B.line(img, Vector2(12.0 + float(i) * r * 0.4, cy - r * 0.8), Vector2(11.0 + float(i) * r * 0.5, cy - r * 0.8 - 4.0 - (2.0 if p2 else 0.0)), glow if i == 0 else skin[3], 2 if i == 0 else 1)
	B.blob(img, 12.0, cy, r, r * 0.92, skin, 0.05)
	B.rect(img, 10, roundi(cy) - 1, 4, 2, glow)
	B.px(img, 11, roundi(cy) - 1, Color.WHITE)
	if tail:
		for f: float in [-2.4, -1.57, -0.74]:
			B.line(img, Vector2(12.0, cy - 1.0), _at(Vector2(12.0, cy - 1.0), f, 10.0), skin[3], 2)
	img.fill_rect(Rect2i(0, 20, 24, 2), Color.TRANSPARENT)
	B.outline(img)
	return img


## Engranaje dentado. Lienzo 20x20, para lanzar y para el Relojero.
static func gear_sprite() -> Image:
	var img: Image = B.canvas(20, 20)
	gear(img, Vector2(9.5, 9.5), 6.4, 0.0, 8)
	B.outline(img)
	return img


static func gear(img: Image, at: Vector2, r: float, spin: float, teeth: int, hot: bool = false) -> void:
	for i: int in range(teeth):
		var a: float = spin + TAU * float(i) / float(teeth)
		B.line(img, _at(at, a, r * 0.7), _at(at, a, r + 1.6), _brass[2] if i % 2 == 0 else _brass[1], 2 if r > 4.0 else 1)
	B.blob(img, at.x + 0.5, at.y + 0.5, r, r, _brass)
	B.disc(img, at.x + 0.5, at.y + 0.5, r * 0.55, r * 0.55, _brass[0])
	for i: int in range(3):
		B.line(img, at, _at(at, spin + TAU * float(i) / 3.0, r * 0.6), _brass[2])
	B.disc(img, at.x + 0.5, at.y + 0.5, maxf(1.0, r * 0.22), maxf(1.0, r * 0.22), Color("#ff7a3c") if hot else _brass[3])


## Relojero de Hueso. Lienzo 96x74. r / ra: mano y aguja; l: mano izquierda; gl: lleva engranaje;
## beat: péndulo (-1..1); hour / minute: agujas del pecho; open: costillar abierto.
static func bonewright(p: Dictionary) -> Image:
	var img: Image = B.canvas(96, 74)
	var p2: bool = p.has("p2")
	var t: float = _f(p, "t")
	var move: float = _f(p, "move")
	var charge: float = _f(p, "charge")
	var burst: float = _f(p, "burst")
	var hurt: float = _f(p, "hurt")
	var sleep: float = _f(p, "sleep")
	var limp: float = _f(p, "limp")
	var off: bool = sleep > 0.5 or limp > 0.85
	var glow := Color("#ff6a3c") if p2 else Color("#ffcf5a")
	var glow_b := Color("#ffe0b0") if p2 else Color("#fff6d0")
	if off:
		glow = Color("#6e4a2a")
		glow_b = Color("#a08058")
	var g: float = 72.0
	var ox: float = 45.0
	# Anda a saltitos de segundero: el cuerpo se queda clavado y salta
	var step: float = signf(sin(t * TAU)) * minf(1.0, absf(sin(t * TAU)) * 2.4)
	var cx: float = ox + _f(p, "lean") + step * 0.8 * move
	var dy: float = 14.0 + _f(p, "sink") * 8.0 - _f(p, "rise") + sleep * 6.0 + limp * 15.0 + hurt + absf(step) * -1.0 * move
	var beat: float = _f(p, "beat", step) * (1.0 - limp) * (0.0 if off else 1.0)

	# Agujas de repuesto a la espalda, abiertas como un abanico, en fase 2
	if p2 and not off:
		for i: int in range(4):
			var fs: float = -1.0 if i % 2 == 0 else 1.0
			var a: float = -PI * 0.5 + fs * (0.55 + float(i / 2) * 0.5 + charge * 0.12 + 0.05 * step)
			var from := Vector2(cx, 26.0 + dy)
			_needle(img, from, a, 25.0 - float(i / 2) * 4.0, glow, false)

	# Zancos de compás
	for side: int in [-1, 1]:
		var fs: float = float(side)
		var ph: float = t + (0.5 if side > 0 else 0.0)
		var up: float = maxf(0.0, sin(ph * TAU)) * 5.0 * move + _f(p, "rise") * 0.7
		var hip := Vector2(cx + fs * 3.0, 42.0 + dy)
		var foot := Vector2(ox + fs * (9.0 + _f(p, "sink") * 4.0 + limp * 5.0) + cos(ph * TAU) * 3.0 * move, g - 2.0 - up)
		var knee := Vector2((hip.x + foot.x) * 0.5 + fs * (3.0 + _f(p, "sink") * 4.0 + limp * 4.0), minf(g - 6.0, (hip.y + foot.y) * 0.5 - 1.0))
		B.line(img, hip, knee, _bone[1], 3)
		B.line(img, hip, knee, _bone[2])
		B.line(img, knee, foot, _bone[1], 2)
		B.disc(img, knee.x, knee.y, 2.4, 2.4, _brass[2])
		B.px(img, roundi(knee.x) - 1, roundi(knee.y) - 1, _brass[3])
		B.line(img, foot + Vector2(-3.0, 0.0), foot + Vector2(3.0, 0.0), _brass[1], 2)

	# Péndulo colgado de la pelvis
	var pend: Vector2 = _at(Vector2(cx, 40.0 + dy), PI * 0.5 - beat * 0.62, 17.0 - _f(p, "sink") * 5.0)
	pend.y = minf(pend.y, g - 6.0)
	B.line(img, Vector2(cx, 40.0 + dy), pend, _brass[1])
	B.disc(img, pend.x, pend.y, 4.4, 4.4, _brass[1])
	B.disc(img, pend.x - 0.4, pend.y - 0.4, 3.2, 3.2, glow if charge + burst > 0.4 else _brass[2])
	B.px(img, roundi(pend.x) - 1, roundi(pend.y) - 2, _brass[3])

	# Faldones de la levita (en fase 2 quedan jirones)
	for i: int in range(-3, 4):
		if p2 and i % 2 == 0:
			continue
		var u: float = float(i)
		var top := Vector2(cx + u * 2.2, 37.0 + dy)
		var low: Vector2 = top + Vector2(u * 1.6 - move * 3.0 - _f(p, "drag") * 6.0 + sin(t * TAU + u) * 0.9, 15.0 - absf(u) * 1.2)
		low.y = minf(low.y, g - 3.0)
		B.line(img, top, low, _coat[1 if absi(i) % 2 == 0 else 0], 3)
		B.px(img, roundi(low.x), roundi(low.y), _coat[3])

	# Columna, pelvis y levita
	B.blob(img, cx, 38.0 + dy, 6.4, 3.2, _bone)
	B.blob(img, cx, 28.0 + dy, 11.0, 10.4, _coat)
	B.line(img, Vector2(cx - 7.0, 21.0 + dy), Vector2(cx - 5.0, 37.0 + dy), _brass[1])
	B.line(img, Vector2(cx + 7.0, 21.0 + dy), Vector2(cx + 5.0, 37.0 + dy), _brass[1])

	# Costillar: dentro late una esfera de reloj
	var open: float = _f(p, "open") + (0.5 if p2 else 0.0)
	var face := Vector2(cx, 29.0 + dy)
	var fr: float = 6.4 + charge * 0.8 + (0.8 if p2 else 0.0)
	B.disc(img, face.x, face.y, fr + 1.6, fr + 1.6, Color("#120c18"))
	B.disc(img, face.x, face.y, fr + 0.4, fr + 0.4, _brass[2])
	B.disc(img, face.x, face.y, fr - 0.8, fr - 0.8, glow_b if charge + burst > 0.5 else (_bone[2] if not off else _bone[1]))
	for i: int in range(12):
		var a: float = TAU * float(i) / 12.0
		B.px(img, roundi(face.x - 0.5 + cos(a) * (fr - 1.6)), roundi(face.y - 0.5 + sin(a) * (fr - 1.6)), _coat[0] if i % 3 == 0 else _bone[1])
	var hub := Vector2(face.x - 0.5, face.y - 0.5)
	B.line(img, hub, _at(hub, _f(p, "minute", floorf(t * 8.0) / 8.0 * TAU) - PI * 0.5, fr - 1.6), Color("#a01c1c") if p2 else _coat[0])
	B.line(img, hub, _at(hub, _f(p, "hour", 0.8) - PI * 0.5, fr - 3.4), _coat[0], 2)
	if p2:
		B.line(img, face + Vector2(-5.0, -3.0), face + Vector2(1.0, 0.0), glow)
		B.line(img, face + Vector2(1.0, 0.0), face + Vector2(3.0, 5.0), glow)
	for i: int in range(3):
		var y: float = 22.0 + dy + float(i) * 5.0
		for side: int in [-1, 1]:
			var fs: float = float(side)
			var out := Vector2(cx + fs * (10.0 + open * 5.0), y + 1.0 - open * 2.0)
			B.line(img, Vector2(cx + fs * 7.0, y - 1.0), out, _bone[2], 2)
			B.line(img, out, Vector2(cx + fs * (6.4 + open * 7.0), y + 4.0 - open * 1.0), _bone[1], 2)

	# Hombros de engranaje, que giran con el compás
	for side: int in [-1, 1]:
		gear(img, Vector2(cx + float(side) * 12.0, 20.0 + dy), 4.4, (_f(p, "spin") + t) * TAU / 4.0 * float(side), 7, charge > 0.5)

	# Brazo izquierdo
	var sl := Vector2(cx - 12.0, 20.0 + dy)
	var hl: Vector2 = sl + _v(p, "l", Vector2(-4.0, 17.0 + step)) + Vector2(-4.0, -5.0) * hurt
	hl.y = minf(hl.y, g - 4.0)
	_arm(img, sl, hl, -1.0)
	if _f(p, "gl") > 0.3:
		gear(img, hl + Vector2(-1.0, -5.0), 5.0 * _f(p, "gl"), t * TAU * 2.0, 8, charge > 0.5)

	# Cráneo con lupa de relojero y media corona dentada
	var hd := Vector2(cx + 1.0 - hurt * 2.0 + _f(p, "head"), 11.0 + dy + sleep * 5.0 + limp * 3.0 + _f(p, "nod") * 3.0)
	for i: int in range(5):
		var a: float = -PI * 0.5 + (float(i) - 2.0) * 0.42
		B.line(img, _at(hd, a, 5.0), _at(hd, a, 9.6 + (3.0 if p2 else 0.0)), _brass[2] if i % 2 == 0 else _brass[1], 2)
		if p2 and not off:
			B.px(img, roundi(_at(hd, a, 14.0).x), roundi(_at(hd, a, 14.0).y - fposmod(t * 4.0 + float(i), 3.0)), glow)
	B.line(img, Vector2(cx, 20.0 + dy), hd + Vector2(-0.5, 4.0), _bone[1], 3)
	var jaw: float = _f(p, "jaw") + hurt * 0.5 + limp * 0.6
	B.rect(img, roundi(hd.x) - 2, roundi(hd.y + 4.0 + jaw * 3.0), 6, 3, _bone[1])
	B.rect(img, roundi(hd.x) - 2, roundi(hd.y + 4.0), 6, 1 + roundi(jaw * 3.0), Color("#1a0f16"))
	for i: int in range(3):
		B.px(img, roundi(hd.x) - 2 + i * 2, roundi(hd.y + 4.0 + jaw * 3.0), _bone[3])
	B.blob(img, hd.x, hd.y, 6.0, 5.6, _bone, 0.12)
	B.rect(img, roundi(hd.x) - 3, roundi(hd.y) + 3, 7, 2, _bone[2])
	B.disc(img, hd.x - 1.8, hd.y + 0.6, 1.9, 2.0, Color("#1a0f16"))
	B.disc(img, hd.x + 3.0, hd.y + 0.4, 3.0, 3.0, _brass[1])
	B.disc(img, hd.x + 3.0, hd.y + 0.4, 2.1, 2.1, Color("#1a0f16"))
	if int(p.get("eyes", 0)) == 2:
		B.line(img, hd + Vector2(-3.0, -1.0), hd + Vector2(-1.0, 1.0), glow)
		B.line(img, hd + Vector2(2.0, -1.0), hd + Vector2(4.0, 1.0), glow)
	else:
		B.rect(img, roundi(hd.x) - 2, roundi(hd.y), 1, 1 + roundi(charge), glow)
		B.rect(img, roundi(hd.x) + 2, roundi(hd.y) - 1, 2, 2, glow if not off else _bone[0])
		if not off:
			B.px(img, roundi(hd.x) + 2, roundi(hd.y) - 1, Color.WHITE)
	if p2:
		B.line(img, hd + Vector2(-4.0, -4.0), hd + Vector2(-1.0, -1.0), _bone[0])

	# Brazo derecho con la gran aguja
	var sr := Vector2(cx + 12.0, 20.0 + dy)
	var hr: Vector2 = sr + _v(p, "r", Vector2(6.0, 15.0 - step)) + Vector2(4.0, -5.0) * hurt
	hr.y = minf(hr.y, g - 4.0)
	_needle(img, hr, _f(p, "ra", -1.32), 26.0, glow, true)
	_arm(img, sr, hr, 1.0)
	B.rect(img, 0, 73, 96, 1, Color.TRANSPARENT)
	B.outline(img)

	var sweep: float = _f(p, "sweep")
	if sweep > 0.05:
		for k: int in range(3):
			for i: int in range(20):
				var a: float = lerpf(-2.0, lerpf(-1.6, 0.5, sweep), float(i) / 19.0)
				B.rect(img, roundi(sr.x + cos(a) * (28.0 - float(k) * 4.0)), roundi(sr.y + 6.0 + sin(a) * (24.0 - float(k) * 4.0)), 2 if i > 9 else 1, 1, [Color.WHITE, glow_b, glow][k])
	if not off:
		for i: int in range(3 + roundi(charge * 8.0 + burst * 9.0)):
			var a: float = float(i) * 2.2 + t * TAU * 0.5
			var r: float = 15.0 + float(i % 4) * 3.5 + burst * 7.0
			B.px(img, roundi(face.x + cos(a) * r), roundi(face.y + sin(a) * r * 0.85), glow_b if i % 2 == 0 else glow)
	return img


static func _arm(img: Image, from: Vector2, to: Vector2, side: float) -> void:
	var elbow: Vector2 = (from + to) * 0.5 + Vector2(side * 4.0, 1.5)
	B.line(img, from, elbow, _coat[2], 3)
	B.line(img, elbow, to, _bone[1], 2)
	B.line(img, elbow, to, _bone[2])
	B.disc(img, elbow.x, elbow.y, 2.0, 2.0, _brass[2])
	B.rect(img, roundi(to.x) - 2, roundi(to.y) - 1, 4, 3, _bone[2])
	B.px(img, roundi(to.x) - 2, roundi(to.y) + 2, _bone[1])
	B.px(img, roundi(to.x) + 1, roundi(to.y) + 2, _bone[1])


# Aguja de reloj: vástago, ojo calado y punta de lanza.
static func _needle(img: Image, hand: Vector2, ang: float, length: float, glow: Color, held: bool) -> void:
	var tail: Vector2 = _at(hand, ang + PI, 7.0 if held else 0.0)
	var eye: Vector2 = _at(hand, ang, length * 0.62)
	var tip: Vector2 = _at(hand, ang, length)
	var n := Vector2(-sin(ang), cos(ang))
	B.line(img, tail, eye, _brass[0], 3 if held else 2)
	B.line(img, tail, eye, _brass[2])
	B.disc(img, eye.x, eye.y, 3.6, 3.6, _brass[1])
	B.disc(img, eye.x, eye.y, 1.7, 1.7, glow)
	for w: float in [2.0, 1.0, 0.0]:
		B.line(img, _at(eye, ang, 2.0) + n * w, tip, _brass[1] if w > 1.0 else _brass[2])
		B.line(img, _at(eye, ang, 2.0) - n * w, tip, _brass[2] if w > 0.0 else _brass[3])
	if held:
		B.disc(img, tail.x, tail.y, 2.2, 2.2, _brass[2])
