class_name FoeKit
extends RefCounted
## Piezas que comparten los enemigos de las Dunas, la Colmena y el Archivo.

const B := preload("res://src/render/pixel_brush.gd")


static func f(p: Dictionary, k: String, def: float = 0.0) -> float:
	return float(p.get(k, def))


## Pata de dos tramos; el pie es el extremo y lleva su punta clara.
static func leg(img: Image, root: Vector2, foot: Vector2, bend: float, c: Color, tip: Color, thick: int = 1) -> void:
	var knee := Vector2(lerpf(root.x, foot.x, 0.6), minf(root.y, foot.y) - bend)
	B.line(img, root, knee, c, thick)
	B.line(img, knee, foot, c, thick)
	B.px(img, roundi(foot.x), roundi(foot.y), tip)


## Pareja de ojos de 2x2 según la postura: abiertos, cerrados o de dolor.
static func eyes(img: Image, x: int, y: int, gap: int, mode: int, glow: Color, lid: Color, angry: bool) -> void:
	for i: int in range(2):
		var ex: int = x + i * gap
		match mode:
			1:
				B.rect(img, ex, y + 1, 2, 1, lid)
			2:
				B.px(img, ex, y, B.INK)
				B.px(img, ex + 1, y + 1, B.INK)
				B.px(img, ex + 1 - i, y, glow)
			_:
				B.rect(img, ex, y, 2, 2, Color.WHITE if angry else glow)
				B.px(img, ex + 1, y + 1, B.INK)
				if angry:
					B.px(img, ex + (1 if i == 0 else 0), y - 1, B.INK)


## Motas que suben y se apagan alrededor de un punto; encajan al repetirse la animación.
static func motes(img: Image, at: Vector2, t: float, count: int, spread: float, rise: float, a: Color, b: Color) -> void:
	for i: int in range(count):
		var v: float = fposmod(t + float(i) * 0.381, 1.0)
		B.px(img, roundi(at.x + sin(float(i) * 2.4) * spread * (0.5 + v)), roundi(at.y - v * rise), a if v < 0.5 else b)


## Tres estrellitas girando: aturdido, momento de pegarle.
static func dizzy(img: Image, at: Vector2, t: float, c: Color) -> void:
	for i: int in range(3):
		var a: float = t * TAU + float(i) * TAU / 3.0
		B.rect(img, roundi(at.x + cos(a) * 8.0), roundi(at.y + sin(a) * 2.4), 2, 1, c)


## Polígono relleno y convexo, con un solo color.
static func poly(img: Image, pts: PackedVector2Array, c: Color) -> void:
	var y0: float = INF
	var y1: float = -INF
	for q: Vector2 in pts:
		y0 = minf(y0, q.y)
		y1 = maxf(y1, q.y)
	for y: int in range(floori(y0), ceili(y1) + 1):
		var row: float = float(y) + 0.5
		var a: float = INF
		var b: float = -INF
		for i: int in range(pts.size()):
			var p: Vector2 = pts[i]
			var q: Vector2 = pts[(i + 1) % pts.size()]
			if (p.y <= row) != (q.y <= row):
				var x: float = p.x + (row - p.y) / (q.y - p.y) * (q.x - p.x)
				a = minf(a, x)
				b = maxf(b, x)
		if b >= a:
			B.rect(img, roundi(a), y, maxi(1, roundi(b) - roundi(a)), 1, c)
