class_name PixelBrush
extends RefCounted
## Primitivas de dibujo para HeroArt y CreatureArt. Una "rampa" es [sombra, medio, luz, brillo].

const INK: Color = Color("#14121d")


static func canvas(w: int, h: int) -> Image:
	return Image.create_empty(w, h, false, Image.FORMAT_RGBA8)


static func ramp(mid: Color, depth: float = 1.0) -> Array[Color]:
	# La sombra vira a violeta y la luz a crema: evita el gris sucio de solo oscurecer.
	return [
		mid.darkened(0.42 * depth).lerp(Color("#2a1b4a"), 0.16),
		mid,
		mid.lightened(0.26 * depth).lerp(Color("#fff2c8"), 0.08),
		mid.lightened(0.55 * depth).lerp(Color("#fffbe8"), 0.20),
	]


static func px(img: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < img.get_width() and y < img.get_height():
		img.set_pixel(x, y, c)


static func rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	if w > 0 and h > 0:
		img.fill_rect(Rect2i(x, y, w, h), c)


static func line(img: Image, a: Vector2, b: Vector2, c: Color, thick: int = 1) -> void:
	var d: Vector2 = b - a
	var n: int = maxi(1, int(ceilf(maxf(absf(d.x), absf(d.y)))))
	var o: int = (thick - 1) / 2
	for i: int in range(n + 1):
		var p: Vector2 = a + d * (float(i) / float(n))
		rect(img, roundi(p.x) - o, roundi(p.y) - o, thick, thick, c)


## Elipse volumétrica iluminada desde arriba a la izquierda.
static func blob(img: Image, cx: float, cy: float, rx: float, ry: float, r: Array[Color], light: float = 0.0) -> void:
	if rx <= 0.0 or ry <= 0.0:
		return
	var y0: int = maxi(0, floori(cy - ry))
	var y1: int = mini(img.get_height() - 1, ceili(cy + ry))
	for y: int in range(y0, y1 + 1):
		var v: float = (float(y) + 0.5 - cy) / ry
		if absf(v) >= 1.0:
			continue
		var half: float = rx * sqrt(1.0 - v * v)
		var x0: int = maxi(0, ceili(cx - half - 0.5))
		var x1: int = mini(img.get_width() - 1, floori(cx + half - 0.5))
		for x: int in range(x0, x1 + 1):
			var u: float = (float(x) + 0.5 - cx) / rx
			var s: float = -0.62 * v - 0.42 * u - 0.55 * (u * u + v * v) + light
			var k: int = 3 if s > 0.44 else (2 if s > 0.10 else (1 if s > -0.50 else 0))
			img.set_pixel(x, y, r[k])


static func disc(img: Image, cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	blob(img, cx, cy, rx, ry, [c, c, c, c])


static func outline(img: Image, ink: Color = INK) -> void:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var d: PackedByteArray = img.get_data()
	var stride: int = w * 4
	for y: int in range(h):
		var i: int = y * stride + 3
		for x: int in range(w):
			if d[i] < 26:
				if (x > 0 and d[i - 4] > 127) or (x < w - 1 and d[i + 4] > 127) or (y > 0 and d[i - stride] > 127) or (y < h - 1 and d[i + stride] > 127):
					img.set_pixel(x, y, ink)
			i += 4


## Copia desplazada, para sacudidas de un frame.
static func shifted(img: Image, dx: int, dy: int) -> Image:
	var out: Image = canvas(img.get_width(), img.get_height())
	out.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(dx, dy))
	return out


## Aplasta la imagen contra el suelo conservando la fila base.
static func squashed(img: Image, sx: float, sy: float, base_margin: int = 1) -> Image:
	var w: int = img.get_width()
	var h: int = img.get_height()
	var out: Image = canvas(w, h)
	var ground: int = h - base_margin
	for y: int in range(h):
		var src_y: int = ground - ceili(float(ground - y) / sy)
		if src_y < 0 or src_y >= h:
			continue
		for x: int in range(w):
			var src_x: int = floori((float(x) + 0.5 - float(w) * 0.5) / sx + float(w) * 0.5)
			if src_x >= 0 and src_x < w:
				var c: Color = img.get_pixel(src_x, src_y)
				if c.a > 0.0:
					out.set_pixel(x, y, c)
	return out


## Borra una fracción de píxeles con un patrón estable (desintegración).
static func dissolve(img: Image, amount: float, seed_val: int = 7) -> void:
	for y: int in range(img.get_height()):
		for x: int in range(img.get_width()):
			var n: int = (x / 2) * 374761393 + (y / 2) * 668265263 + seed_val * 1442695041
			n = (n ^ (n >> 13)) * 1274126177
			if float(absi(n ^ (n >> 16)) % 1000) / 1000.0 < amount:
				img.set_pixel(x, y, Color.TRANSPARENT)
