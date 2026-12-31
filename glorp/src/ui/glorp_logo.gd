class_name GlorpLogo
extends Control

# Logotipo GLORP: letra gótica trazada con una pluma ancha simulada, bañada en baba.
const CELL: float = 2.0
const GW: int = 172
const GH: int = 72
const TOP: float = 14.0
const BASE: float = 52.0
const GLOW_PAD: int = 12

static var _tex: Texture2D = null
static var _glow: Texture2D = null
static var _shine: Texture2D = null
static var _tips: Array[Vector2] = []

## Tamaño de la celda: 2 en el menú, 3 en la presentación.
var cell: float = CELL:
	set(v):
		if cell == v:
			return
		cell = v
		custom_minimum_size = Vector2(float(GW), float(GH)) * cell
		size = custom_minimum_size
		_place_eye()

var _t: float = 0.0
var _eye: EyeWidget


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	custom_minimum_size = Vector2(float(GW), float(GH)) * cell
	size = custom_minimum_size


func _ready() -> void:
	if _tex == null:
		_build()
	_eye = EyeWidget.new()
	_eye.openness = 0.8
	_place_eye()
	add_child(_eye)


func _place_eye() -> void:
	if _eye == null:
		return
	_eye.radius = roundf(6.0 * cell)
	_eye.size = Vector2(_eye.radius, _eye.radius) * 2.0
	_eye.position = (Vector2(86.0, 33.5) * cell - _eye.size * 0.5).round()


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var full := Rect2(Vector2.ZERO, Vector2(float(GW), float(GH)) * cell)
	var pulse: float = 0.55 + 0.25 * sin(_t * 1.7)
	draw_texture_rect(_glow, full.grow(float(GLOW_PAD) * cell), false, Color(1.0, 1.0, 1.0, pulse))
	draw_texture_rect(_tex, full, false)
	_draw_shine()
	# Gotas que se desprenden de las puntas
	for i: int in range(_tips.size()):
		var ph: float = fposmod(_t * 0.42 + float(i) * 0.37, 1.0)
		var tip: Vector2 = _tips[i] * cell
		if ph < 0.55:
			var g: float = roundf(ph / 0.55 * 2.0) * cell
			draw_rect(Rect2(tip.x - 1.0, tip.y, 2.0 + cell, g), Color("#3fd68a"))
		else:
			var f: float = (ph - 0.55) / 0.45
			var y: float = floorf((tip.y + f * f * 46.0) / cell) * cell
			draw_rect(Rect2(tip.x - 1.0, y, CELL * 2.0, CELL * 2.0), Color(0.36, 0.95, 0.62, 1.0 - f))


# Cada pocos segundos un reflejo recorre el metal en diagonal; la baba no lo devuelve.
func _draw_shine() -> void:
	var x: float = floorf(fposmod(_t, 6.0) * 150.0) - 40.0
	if x > float(GW) + 40.0:
		return
	for y: int in range(GH):
		var left: float = x - floorf(float(y) * 0.5)
		for band: Vector2 in [Vector2(0.0, 7.0), Vector2(10.0, 2.0)]:
			var a: float = maxf(0.0, left + band.x)
			var b: float = minf(float(GW), left + band.x + band.y)
			if b > a:
				draw_texture_rect_region(_shine, Rect2(a * cell, float(y) * cell, (b - a) * cell, cell), Rect2(a, float(y), b - a, 1.0), Color(1.0, 1.0, 1.0, 0.62))


static func _nib(mask: Dictionary, pts: Array, length: float = 8.5) -> void:
	var nib := Vector2.from_angle(deg_to_rad(-42.0)) * length * 0.5
	for i: int in range(pts.size() - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var n: int = maxi(1, int(a.distance_to(b) * 2.5))
		for s: int in range(n + 1):
			var c: Vector2 = a.lerp(b, float(s) / float(n))
			for k: int in range(int(length * 2.5) + 1):
				var q: Vector2 = c + nib * (float(k) / (length * 2.5) * 2.0 - 1.0)
				mask[Vector2i(int(floor(q.x)), int(floor(q.y)))] = true
				mask[Vector2i(int(floor(q.x)), int(floor(q.y + 0.8)))] = true


static func _build() -> void:
	var m: Dictionary = {}
	var t: float = TOP
	var b: float = BASE
	# G
	_nib(m, [Vector2(31, t + 4), Vector2(24, t), Vector2(12, t + 5), Vector2(8, t + 11), Vector2(8, b - 9), Vector2(14, b - 3), Vector2(21, b), Vector2(30, b - 6), Vector2(30, t + 21), Vector2(22, t + 18)])
	_nib(m, [Vector2(17, t + 6), Vector2(17, b - 12)], 2.6)
	# L
	_nib(m, [Vector2(42, t - 4), Vector2(47, t + 1), Vector2(47, b - 7), Vector2(42, b - 1), Vector2(51, b - 2), Vector2(59, b + 1), Vector2(65, b - 6)])
	_nib(m, [Vector2(54, t + 1), Vector2(54, b - 8)], 2.4)
	# O
	_nib(m, [Vector2(86, t - 1), Vector2(74, t + 8), Vector2(74, b - 9), Vector2(86, b + 1), Vector2(98, b - 9), Vector2(98, t + 8), Vector2(86, t - 1)])
	# R
	_nib(m, [Vector2(107, t), Vector2(113, t + 4), Vector2(113, b - 4), Vector2(109, b + 1)])
	_nib(m, [Vector2(113, t + 5), Vector2(123, t - 1), Vector2(131, t + 6), Vector2(131, t + 13), Vector2(121, t + 20), Vector2(125, t + 24), Vector2(130, b - 5), Vector2(137, b)])
	# P
	_nib(m, [Vector2(142, t), Vector2(148, t + 4), Vector2(148, b + 4), Vector2(144, b + 9)])
	_nib(m, [Vector2(148, t + 5), Vector2(157, t - 1), Vector2(165, t + 6), Vector2(165, b - 17), Vector2(154, b - 9)])

	var im: Image = UiArt.blank(GW, GH)
	var metal: Array[Color] = [Color("#fff6cf"), Color("#f3d486"), Color("#d9a94f"), Color("#a8742f"), Color("#6f4520"), Color("#4b2c1c")]
	for p: Vector2i in m:
		var v: float = clampf((float(p.y) - TOP + 5.0) / (BASE - TOP + 12.0), 0.0, 0.999)
		var idx: float = v * 4.4 + 0.6
		if not m.has(p + Vector2i.UP) or not m.has(p + Vector2i.LEFT):
			idx -= 1.6
		elif not m.has(p + Vector2i.DOWN) or not m.has(p + Vector2i.RIGHT):
			idx += 1.5
		UiArt.px(im, p.x, p.y, metal[clampi(int(idx), 0, 5)])

	# Baba: cubre los bordes superiores y chorrea
	var goo: Dictionary = {}
	for x: int in range(GW):
		var y0: int = -1
		for y: int in range(GH):
			if m.has(Vector2i(x, y)):
				y0 = y
				break
		if y0 < 0 or y0 > int(TOP) + 14:
			continue
		var wave: float = sin(float(x) * 0.62) * 1.5 + sin(float(x) * 0.23 + 1.3) * 2.2
		var depth: int = int(maxf(2.0, 4.0 + wave))
		for k: int in range(-1, depth):
			goo[Vector2i(x, y0 + k)] = true
	_tips.clear()
	var drips: Array[Vector3i] = [Vector3i(9, 18, 13), Vector3i(24, 13, 17), Vector3i(47, 15, 24), Vector3i(76, 18, 12), Vector3i(97, 18, 17), Vector3i(113, 16, 19), Vector3i(129, 18, 9), Vector3i(149, 16, 26), Vector3i(165, 18, 13)]
	for d: Vector3i in drips:
		for k: int in range(d.z):
			var hw: int = 1 if k < d.z - 4 else 2
			if k == d.z - 1:
				hw = 1
			for dx: int in range(-hw, hw + 1):
				goo[Vector2i(d.x + dx, d.y + k)] = true
	# Goterones que cuelgan por debajo
	for d: Vector2i in [Vector2i(20, 6), Vector2i(58, 9), Vector2i(86, 7), Vector2i(134, 6)]:
		var by: int = 0
		for y: int in range(GH):
			if m.has(Vector2i(d.x, y)):
				by = y
		for k: int in range(-2, d.y):
			var hw2: int = 2 if k < 1 or k >= d.y - 3 else 1
			for dx: int in range(-hw2, hw2 + 1):
				if k == d.y - 1 and absi(dx) == hw2:
					continue
				goo[Vector2i(d.x + dx, by + k)] = true
		_tips.append(Vector2(float(d.x), float(by + d.y)))
	for p: Vector2i in goo:
		var col := Color("#3fd68a")
		if not goo.has(p + Vector2i.UP):
			col = Color("#c4ffd9")
		elif not goo.has(p + Vector2i.LEFT):
			col = Color("#7df5b4")
		elif not goo.has(p + Vector2i.DOWN) or not goo.has(p + Vector2i.RIGHT):
			col = Color("#1b8f6b")
		UiArt.px(im, p.x, p.y, col)
	UiArt.outline(im, Color("#0b0710"))
	UiArt.outline(im, Color("#0b0710"))
	_tex = ImageTexture.create_from_image(im)
	var metal_only: Image = UiArt.blank(GW, GH)
	for p: Vector2i in m:
		if not goo.has(p):
			UiArt.px(metal_only, p.x, p.y, Color("#fffbe6"))
	_shine = ImageTexture.create_from_image(metal_only)

	_glow = _build_glow(im)


# Halo suave: desenfoque de caja en dos pasadas, con margen para que no se corte.
static func _build_glow(im: Image) -> Texture2D:
	var w: int = GW + GLOW_PAD * 2
	var h: int = GH + GLOW_PAD * 2
	var a := PackedFloat32Array()
	a.resize(w * h)
	for y: int in range(GH):
		for x: int in range(GW):
			if im.get_pixel(x, y).a > 0.5:
				a[(y + GLOW_PAD) * w + x + GLOW_PAD] = 1.0
	for step: int in [1, w, 1, w]:
		var b := PackedFloat32Array()
		b.resize(w * h)
		for i: int in range(step * 4, w * h - step * 4):
			b[i] = (a[i - step * 4] + a[i - step * 3] + a[i - step * 2] + a[i - step] + a[i] + a[i + step] + a[i + step * 2] + a[i + step * 3] + a[i + step * 4]) / 9.0
		a = b
	var g: Image = Image.create(w, h, false, Image.FORMAT_RGBA8)
	for i: int in range(w * h):
		g.set_pixel(i % w, i / w, Color(0.18, 0.85, 0.66, a[i] * 0.55))
	return ImageTexture.create_from_image(g)
