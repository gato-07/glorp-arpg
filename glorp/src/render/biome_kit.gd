class_name BiomeKit
extends RefCounted
## Primitivas de volumen para los props de bioma (biome_art_*.gd). Luz siempre de arriba a la izquierda.
## Una rampa es [sombra, medio, luz, brillo], como en PixelBrush.

const LIGHT: Vector2 = Vector2(-0.6, -0.8)


## Trazo curvo (Bézier cuadrática a-c-b) que se afina de w0 a w1, con cara iluminada hacia la luz.
static func blade(img: Image, a: Vector2, c: Vector2, b: Vector2, w0: float, w1: float, r: Array[Color]) -> void:
	var n: int = maxi(2, ceili((a.distance_to(c) + c.distance_to(b)) * 1.6))
	for i: int in range(n + 1):
		var t: float = float(i) / float(n)
		var p: Vector2 = a.lerp(c, t).lerp(c.lerp(b, t), t)
		var tg: Vector2 = (c - a).lerp(b - c, t)
		if tg.length_squared() < 0.0001:
			tg = b - a
		var nrm: Vector2 = Vector2(-tg.y, tg.x).normalized()
		if nrm.dot(LIGHT) < 0.0:
			nrm = -nrm
		var hw: float = lerpf(w0, w1, t) * 0.5
		if hw < 0.75:
			PixelBrush.px(img, floori(p.x), floori(p.y), r[1])
			continue
		var k: float = -hw
		while k <= hw + 0.01:
			var q: Vector2 = p + nrm * k
			var s: float = k / hw
			var col: Color = r[3] if s > 0.7 and hw >= 1.5 else (r[2] if s > 0.15 else (r[1] if s > -0.55 else r[0]))
			PixelBrush.px(img, floori(q.x), floori(q.y), col)
			k += 0.5


## Trazo recto que se afina (tallos, agujas, cuernos).
static func taper(img: Image, foot: Vector2, tip: Vector2, w_foot: float, w_tip: float, r: Array[Color]) -> void:
	blade(img, foot, foot.lerp(tip, 0.5), tip, w_foot, w_tip, r)


## Triángulo relleno de un color.
static func tri(img: Image, a: Vector2, b: Vector2, c: Vector2, col: Color) -> void:
	var x0: int = floori(minf(a.x, minf(b.x, c.x)))
	var x1: int = ceili(maxf(a.x, maxf(b.x, c.x)))
	var y0: int = floori(minf(a.y, minf(b.y, c.y)))
	var y1: int = ceili(maxf(a.y, maxf(b.y, c.y)))
	var area: float = (b - a).cross(c - a)
	if absf(area) < 0.01:
		return
	for y: int in range(y0, y1 + 1):
		for x: int in range(x0, x1 + 1):
			var p: Vector2 = Vector2(float(x) + 0.5, float(y) + 0.5)
			var w0: float = (b - p).cross(c - p) / area
			var w1: float = (c - p).cross(a - p) / area
			if w0 >= -0.02 and w1 >= -0.02 and 1.0 - w0 - w1 >= -0.02:
				PixelBrush.px(img, x, y, col)


## Polígono relleno (par-impar), de un color.
static func poly(img: Image, pts: PackedVector2Array, col: Color) -> void:
	var y0: float = 1e9
	var y1: float = -1e9
	for p: Vector2 in pts:
		y0 = minf(y0, p.y)
		y1 = maxf(y1, p.y)
	for y: int in range(floori(y0), ceili(y1) + 1):
		var fy: float = float(y) + 0.5
		var xs: Array[float] = []
		for i: int in range(pts.size()):
			var a: Vector2 = pts[i]
			var b: Vector2 = pts[(i + 1) % pts.size()]
			if (a.y <= fy and b.y > fy) or (b.y <= fy and a.y > fy):
				xs.append(a.x + (fy - a.y) / (b.y - a.y) * (b.x - a.x))
		xs.sort()
		for i: int in range(0, xs.size() - 1, 2):
			var xa: int = roundi(xs[i])
			var xb: int = roundi(xs[i + 1])
			if xb > xa:
				PixelBrush.rect(img, xa, y, xb - xa, 1, col)


## Cristal o roca facetada: punta, pie izquierdo, pie derecho y la arista (fracción del pie) que separa
## la cara iluminada de la sombreada.
static func facet(img: Image, tip: Vector2, foot_l: Vector2, foot_r: Vector2, ridge: float, r: Array[Color]) -> void:
	var m: Vector2 = foot_l.lerp(foot_r, ridge)
	tri(img, tip, foot_l, m, r[2])
	tri(img, tip, m, foot_r, r[0] if ridge < 0.5 else r[1])
	PixelBrush.line(img, tip, m, r[1])
	PixelBrush.line(img, tip, tip.lerp(foot_l, 0.6), r[3])


## Columna vertical con volumen: filo claro, cuerpo, sombra a la derecha.
static func cyl(img: Image, x: int, y: int, w: int, h: int, r: Array[Color]) -> void:
	PixelBrush.rect(img, x, y, w, h, r[1])
	PixelBrush.rect(img, x, y, maxi(1, w / 4), h, r[2])
	PixelBrush.rect(img, x + maxi(1, w / 4), y, 1, h, r[3] if w >= 6 else r[2])
	PixelBrush.rect(img, x + w - maxi(1, w / 3), y, maxi(1, w / 3), h, r[0])


## Banda horizontal (aro, cinta) sobre una columna: borde claro arriba, oscuro abajo.
static func band(img: Image, x: int, y: int, w: int, r: Array[Color]) -> void:
	PixelBrush.rect(img, x, y, w, 2, r[1])
	PixelBrush.rect(img, x, y, w, 1, r[2])
	PixelBrush.rect(img, x + w - maxi(1, w / 3), y, maxi(1, w / 3), 2, r[0])


## Pila de puntos de un color (motas, remaches, chispas) a partir de una lista fija.
static func dots(img: Image, pts: Array, col: Color) -> void:
	for p: Variant in pts:
		var v: Vector2 = p as Vector2 if p is Vector2 else Vector2(p as Vector2i)
		PixelBrush.px(img, roundi(v.x), roundi(v.y), col)


## Arco eléctrico quebrado y estable (sin azar): de a a b con `kinks` quiebros.
static func arc(img: Image, a: Vector2, b: Vector2, seed_val: int, c: Color, kinks: int = 4) -> void:
	var prev: Vector2 = a
	for i: int in range(1, kinks + 1):
		var t: float = float(i) / float(kinks)
		var p: Vector2 = a.lerp(b, t)
		if i < kinks:
			var side: Vector2 = Vector2(-(b - a).y, (b - a).x).normalized()
			p += side * float((seed_val * 7 + i * 5) % 5 - 2)
		PixelBrush.line(img, prev, p, c)
		prev = p


## Contorno con tinta y además oscurece en 1 px las zonas de la base (contacto con el suelo).
static func finish(img: Image, ink: Color = PixelBrush.INK) -> void:
	PixelBrush.outline(img, ink)
