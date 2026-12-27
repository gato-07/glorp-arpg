class_name UiArt
extends RefCounted

# Arte pixel del HUD y los marcos, dibujado por código a 1 px de diseño (640x360).
# Lenguaje: hierro forjado + latón victoriano, hueso y tentáculos, vidrio y conductos Tesla.

const INK: Color = Color("#0c0a12")
const BRASS: Array[Color] = [Color("#3d2712"), Color("#75511f"), Color("#b98a3b"), Color("#eac46b"), Color("#fff2bf")]
const IRON: Array[Color] = [Color("#12141d"), Color("#212635"), Color("#363e53"), Color("#596580"), Color("#93a0b8")]
const BONE: Array[Color] = [Color("#4b3f36"), Color("#83735c"), Color("#b9a988"), Color("#e4d8b8"), Color("#fffbe6")]
const FLESH: Array[Color] = [Color("#241331"), Color("#432358"), Color("#6b3a88"), Color("#9a5cbd"), Color("#d6a0ee")]
const TESLA: Array[Color] = [Color("#0a2c36"), Color("#0f5e68"), Color("#1fa8a6"), Color("#42f5e6"), Color("#e2fffb")]
const LIGHT: Vector2 = Vector2(-0.55, -0.83)

# Consola inferior (coordenadas locales de la textura)
const CONSOLE_SIZE: Vector2i = Vector2i(490, 58)
const ORB_L: Vector2 = Vector2(56.0, 31.0)
const ORB_R: Vector2 = Vector2(434.0, 31.0)
const XP_RECT: Rect2 = Rect2(86.0, 48.0, 318.0, 4.0)
const BOSS_SIZE: Vector2i = Vector2i(300, 36)
const BOSS_BAR_RECT: Rect2 = Rect2(32.0, 17.0, 236.0, 7.0)

static var _cache: Dictionary = {}


static func blank(w: int, h: int) -> Image:
	return Image.create(w, h, false, Image.FORMAT_RGBA8)


static func px(im: Image, x: int, y: int, c: Color) -> void:
	if x >= 0 and y >= 0 and x < im.get_width() and y < im.get_height():
		im.set_pixel(x, y, c)


static func rect(im: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	im.fill_rect(Rect2i(x, y, w, h), c)


static func _tone(ramp: Array[Color], t: float) -> Color:
	return ramp[clampi(int(floor(t * float(ramp.size()))), 0, ramp.size() - 1)]


# Tubo curvo con volumen: el sombreado depende del desplazamiento respecto al eje.
static func stroke(im: Image, pts: PackedVector2Array, w0: float, w1: float, ramp: Array[Color]) -> void:
	var best: Dictionary = {}
	var n: int = pts.size()
	for i: int in range(n - 1):
		var a: Vector2 = pts[i]
		var b: Vector2 = pts[i + 1]
		var steps: int = maxi(1, int(ceil(a.distance_to(b) * 2.0)))
		for s: int in range(steps + 1):
			var k: float = float(s) / float(steps)
			var c: Vector2 = a.lerp(b, k)
			var r: float = maxf(0.55, lerpf(w0, w1, (float(i) + k) / float(n - 1)) * 0.5)
			for y: int in range(int(floor(c.y - r)), int(ceil(c.y + r)) + 1):
				for x: int in range(int(floor(c.x - r)), int(ceil(c.x + r)) + 1):
					var o: Vector2 = Vector2(float(x) + 0.5, float(y) + 0.5) - c
					var d: float = o.length() / r
					if d > 1.0:
						continue
					var key := Vector2i(x, y)
					if not best.has(key) or d < float((best[key] as Vector2).x):
						best[key] = Vector2(d, 0.52 + 0.46 * o.dot(LIGHT) / r)
	for key: Vector2i in best:
		px(im, key.x, key.y, _tone(ramp, (best[key] as Vector2).y))


static func spiral(center: Vector2, r0: float, r1: float, a0: float, turns: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var steps: int = maxi(12, int(absf(turns) * 26.0))
	for i: int in range(steps + 1):
		var t: float = float(i) / float(steps)
		pts.append(center + Vector2.from_angle(a0 + t * turns * TAU) * lerpf(r0, r1, sqrt(t)))
	return pts


static func bezier(a: Vector2, b: Vector2, c: Vector2, d: Vector2, steps: int = 18) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for i: int in range(steps + 1):
		pts.append(a.bezier_interpolate(b, c, d, float(i) / float(steps)))
	return pts


# Aro biselado; con dientes > 0 se vuelve engranaje.
static func ring(im: Image, c: Vector2, r_in: float, r_out: float, ramp: Array[Color], teeth: int = 0, tooth: float = 2.0) -> void:
	var lim: float = r_out + (tooth if teeth > 0 else 0.0)
	for y: int in range(int(c.y - lim) - 1, int(c.y + lim) + 2):
		for x: int in range(int(c.x - lim) - 1, int(c.x + lim) + 2):
			var o: Vector2 = Vector2(float(x) + 0.5, float(y) + 0.5) - c
			var d: float = o.length()
			var edge: float = r_out
			if teeth > 0 and fposmod(o.angle() / TAU * float(teeth), 1.0) < 0.5:
				edge += tooth
			if d < r_in or d > edge:
				continue
			var mid: float = (r_in + r_out) * 0.5
			var side: float = 1.0 if d > mid else -0.75
			px(im, x, y, _tone(ramp, 0.5 + 0.44 * side * o.normalized().dot(LIGHT)))


static func disc(im: Image, c: Vector2, r: float, col: Color) -> void:
	for y: int in range(int(c.y - r) - 1, int(c.y + r) + 2):
		for x: int in range(int(c.x - r) - 1, int(c.x + r) + 2):
			if Vector2(float(x) + 0.5, float(y) + 0.5).distance_to(c) <= r:
				px(im, x, y, col)


static func outline(im: Image, col: Color = INK) -> void:
	var src: Image = im.duplicate() as Image
	var w: int = im.get_width()
	var h: int = im.get_height()
	for y: int in range(h):
		for x: int in range(w):
			if src.get_pixel(x, y).a > 0.5:
				continue
			for o: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				var nx: int = x + o.x
				var ny: int = y + o.y
				if nx >= 0 and ny >= 0 and nx < w and ny < h and src.get_pixel(nx, ny).a > 0.5:
					im.set_pixel(x, y, col)
					break


# Refleja la mitad izquierda sobre la derecha.
static func mirror_h(im: Image) -> void:
	var w: int = im.get_width()
	for y: int in range(im.get_height()):
		for x: int in range(w / 2):
			im.set_pixel(w - 1 - x, y, im.get_pixel(x, y))


static func rivet(im: Image, x: int, y: int) -> void:
	rect(im, x, y, 2, 2, BRASS[2])
	px(im, x, y, BRASS[4])
	px(im, x + 1, y + 1, BRASS[1])


static func _cached(key: String, build: Callable) -> Texture2D:
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(build.call() as Image)
	return _cache[key] as Texture2D


static func console() -> Texture2D:
	return _cached("console", _build_console)


static func console_claws() -> Texture2D:
	return _cached("claws", _build_claws)


static func boss_frame() -> Texture2D:
	return _cached("boss", _build_boss)


static func corner() -> Texture2D:
	return _cached("corner", _build_corner)


static func crest() -> Texture2D:
	return _cached("crest", _build_crest)


static func medallion() -> Texture2D:
	return _cached("medal", _build_medallion)


static func knob() -> Texture2D:
	return _cached("knob", _build_knob)


static func flourish() -> Texture2D:
	return _cached("flourish", _build_flourish)


static func _scrollwork(im: Image, anchor: Vector2, dir: float) -> void:
	# Voluta victoriana de hierro con hoja de latón, saliendo del orbe hacia afuera.
	stroke(im, bezier(anchor + Vector2(0.0, 12.0), anchor + Vector2(dir * 14.0, 15.0), anchor + Vector2(dir * 26.0, 8.0), anchor + Vector2(dir * 20.0, 0.0)), 3.4, 2.4, IRON)
	stroke(im, spiral(anchor + Vector2(dir * 15.5, 0.5), 5.0, 1.0, 0.0 if dir > 0.0 else PI, -1.35 * dir), 2.4, 1.4, BRASS)
	stroke(im, bezier(anchor + Vector2(dir * 2.0, 14.0), anchor + Vector2(dir * 14.0, 21.0), anchor + Vector2(dir * 24.0, 22.0), anchor + Vector2(dir * 29.0, 16.0)), 2.6, 1.0, BRASS)
	stroke(im, bezier(anchor + Vector2(dir * 0.0, -7.0), anchor + Vector2(dir * 7.0, -11.0), anchor + Vector2(dir * 10.0, -16.0), anchor + Vector2(dir * 6.0, -20.0)), 2.4, 1.0, BRASS)


static func _build_console() -> Image:
	var w: int = CONSOLE_SIZE.x
	var im: Image = blank(w, CONSOLE_SIZE.y)

	_scrollwork(im, Vector2(31.0, 31.0), -1.0)
	_scrollwork(im, Vector2(float(w) - 31.0, 31.0), 1.0)

	# Placa de hierro
	rect(im, 76, 14, w - 152, 41, IRON[0])
	rect(im, 76, 14, w - 152, 1, IRON[3])
	rect(im, 76, 15, w - 152, 1, BRASS[3])
	rect(im, 76, 16, w - 152, 1, BRASS[1])
	rect(im, 76, 54, w - 152, 1, BRASS[1])
	rect(im, 76, 53, w - 152, 1, BRASS[2])
	for x: int in range(80, w - 80):
		for y: int in range(18, 46):
			if (x + y) % 6 == 0 or (x - y + 600) % 6 == 0:
				px(im, x, y, IRON[1])

	# Tubo de vidrio de experiencia
	var tx: int = int(XP_RECT.position.x)
	var tw: int = int(XP_RECT.size.x)
	rect(im, tx - 2, 46, tw + 4, 7, IRON[1])
	rect(im, tx - 2, 46, tw + 4, 1, IRON[3])
	rect(im, tx, 48, tw, 4, Color("#070a10"))

	# Crestería: roleos sobre el borde superior a cada lado del ojo
	for side: float in [-1.0, 1.0]:
		var cx: float = float(w) * 0.5
		stroke(im, bezier(Vector2(cx + side * 14.0, 11.0), Vector2(cx + side * 26.0, 4.0), Vector2(cx + side * 38.0, 14.0), Vector2(cx + side * 54.0, 13.0)), 2.8, 1.2, BRASS)
		stroke(im, spiral(Vector2(cx + side * 27.0, 7.5), 3.6, 0.8, PI * 0.5, -1.2 * side), 1.8, 1.2, BRASS)
		stroke(im, bezier(Vector2(cx + side * 58.0, 13.0), Vector2(cx + side * 70.0, 6.0), Vector2(cx + side * 80.0, 5.0), Vector2(cx + side * 92.0, 13.0)), 2.2, 1.6, IRON)
		stroke(im, spiral(Vector2(cx + side * 75.0, 11.0), 3.0, 0.8, PI, 1.0 * side), 1.6, 1.0, IRON)
		stroke(im, bezier(Vector2(cx + side * 96.0, 13.0), Vector2(cx + side * 108.0, 5.0), Vector2(cx + side * 122.0, 13.0), Vector2(cx + side * 140.0, 13.0)), 2.4, 1.2, BRASS)
		stroke(im, spiral(Vector2(cx + side * 109.0, 9.5), 3.0, 0.8, PI * 0.5, -1.2 * side), 1.6, 1.0, BRASS)

	# Cartucho del ojo central
	ring(im, Vector2(float(w) * 0.5, 11.0), 6.0, 9.0, BRASS)
	disc(im, Vector2(float(w) * 0.5, 11.0), 6.2, Color("#0a0810"))
	stroke(im, PackedVector2Array([Vector2(float(w) * 0.5, 2.5), Vector2(float(w) * 0.5, 0.5)]), 3.0, 1.0, BRASS)

	# Orbe de vida: garras de hueso y tentáculo
	disc(im, ORB_L, 24.0, Color("#07060b"))
	ring(im, ORB_L, 21.5, 26.0, BRASS)
	# Orbe de maná: engranaje y conductos
	disc(im, ORB_R, 24.0, Color("#07060b"))
	ring(im, ORB_R, 21.5, 24.5, BRASS, 22, 2.0)
	outline(im)

	var deco: Image = blank(w, CONSOLE_SIZE.y)
	stroke(deco, bezier(Vector2(92.0, 57.0), Vector2(70.0, 64.0), Vector2(28.0, 58.0), Vector2(30.0, 30.0), 28), 5.6, 3.6, FLESH)
	stroke(deco, bezier(Vector2(30.0, 30.0), Vector2(31.0, 18.0), Vector2(38.0, 14.0), Vector2(37.0, 7.0), 18), 3.6, 1.4, FLESH)
	for s: Vector2i in [Vector2i(36, 47), Vector2i(41, 51), Vector2i(48, 54), Vector2i(33, 41), Vector2i(32, 34)]:
		px(deco, s.x, s.y, FLESH[4])
		px(deco, s.x + 1, s.y, FLESH[0])
	# Conductos que abrazan el orbe de maná y entran en la placa
	stroke(deco, bezier(Vector2(402.0, 55.0), Vector2(416.0, 60.0), Vector2(442.0, 61.0), Vector2(454.0, 50.0), 20), 3.6, 3.6, TESLA)
	stroke(deco, bezier(Vector2(454.0, 50.0), Vector2(462.0, 44.0), Vector2(464.0, 30.0), Vector2(460.0, 22.0), 14), 3.6, 2.6, TESLA)
	for clampp: Vector2 in [Vector2(416.0, 56.0), Vector2(454.0, 50.0), Vector2(461.0, 33.0)]:
		ring(deco, clampp, 0.0, 3.2, BRASS)
	outline(deco)
	im.blend_rect(deco, Rect2i(Vector2i.ZERO, CONSOLE_SIZE), Vector2i.ZERO)

	for x: int in [84, w - 86]:
		rivet(im, x, 18)
	return im


static func _build_claws() -> Image:
	var deco: Image = blank(CONSOLE_SIZE.x, CONSOLE_SIZE.y)
	for ang: float in [-1.15, -0.62, -0.10]:
		var dirv := Vector2.from_angle(ang)
		var side_v: Vector2 = dirv.orthogonal()
		stroke(deco, bezier(ORB_L + dirv * 27.5, ORB_L + dirv * 25.0 + side_v * 2.0, ORB_L + dirv * 21.0 + side_v * 1.5, ORB_L + dirv * 17.0, 10), 4.4, 1.2, BONE)
	outline(deco)
	return deco


static func _build_boss() -> Image:
	var im: Image = blank(BOSS_SIZE.x, BOSS_SIZE.y)
	var c: float = float(BOSS_SIZE.x) * 0.5
	# Travesaño
	rect(im, 24, 14, 130, 13, IRON[1])
	rect(im, 24, 14, 130, 1, BRASS[3])
	rect(im, 24, 15, 130, 1, BRASS[1])
	rect(im, 24, 26, 130, 1, BRASS[1])
	rect(im, 31, 16, 120, 9, Color("#08060a"))
	# Colmillos
	for i: int in range(5):
		var fx: float = c - 7.0 - float(i) * 13.0
		stroke(im, PackedVector2Array([Vector2(fx, 27.0), Vector2(fx - 0.5, 33.5 - float(i) * 1.0)]), 4.0, 1.0, BONE)
	# Remate: engranaje con gema y volutas
	stroke(im, bezier(Vector2(16.0, 14.0), Vector2(8.0, 10.0), Vector2(6.0, 3.0), Vector2(13.0, 2.0)), 3.2, 1.2, BONE)
	stroke(im, spiral(Vector2(6.0, 25.0), 4.6, 0.8, -PI * 0.3, 1.4), 2.2, 1.2, BRASS)
	stroke(im, bezier(Vector2(8.0, 30.0), Vector2(20.0, 33.0), Vector2(30.0, 28.0), Vector2(46.0, 30.0)), 2.4, 1.0, BRASS)
	ring(im, Vector2(22.0, 20.0), 5.0, 8.0, BRASS, 10, 2.0)
	disc(im, Vector2(22.0, 20.0), 5.0, Color("#5c0f20"))
	disc(im, Vector2(21.5, 19.5), 3.2, Color("#c93444"))
	px(im, 20, 18, Color("#ffd0d0"))
	outline(im)
	mirror_h(im)
	return im


static func _build_corner() -> Image:
	# La esquina del panel coincide con (7,7).
	var im: Image = blank(34, 34)
	stroke(im, bezier(Vector2(33.0, 7.5), Vector2(24.0, 7.5), Vector2(18.0, 3.0), Vector2(11.0, 6.5)), 1.2, 2.6, BRASS)
	stroke(im, bezier(Vector2(7.5, 33.0), Vector2(7.5, 24.0), Vector2(3.0, 18.0), Vector2(6.5, 11.0)), 1.2, 2.6, BRASS)
	ring(im, Vector2(7.5, 7.5), 2.6, 5.4, BRASS)
	disc(im, Vector2(7.5, 7.5), 2.6, TESLA[0])
	outline(im)
	return im


static func _build_crest() -> Image:
	var im: Image = blank(60, 15)
	stroke(im, bezier(Vector2(23.0, 9.0), Vector2(16.0, 1.0), Vector2(9.0, 10.0), Vector2(1.5, 8.5)), 2.6, 1.0, BRASS)
	stroke(im, spiral(Vector2(17.0, 9.0), 2.8, 0.6, -PI * 0.5, -1.1), 1.4, 1.0, BRASS)
	ring(im, Vector2(30.0, 7.5), 4.4, 6.4, BRASS)
	disc(im, Vector2(30.0, 7.5), 4.4, Color("#0a0810"))
	outline(im)
	mirror_h(im)
	# Ojo
	for x: int in range(26, 34):
		for y: int in range(6, 9):
			if (y == 7) or (x > 26 and x < 33):
				px(im, x, y, BONE[3])
	rect(im, 29, 5, 2, 5, TESLA[3])
	rect(im, 29, 6, 2, 3, INK)
	return im


static func _build_medallion() -> Image:
	var im: Image = blank(30, 30)
	ring(im, Vector2(15.0, 15.0), 9.0, 11.5, BRASS, 12, 2.0)
	disc(im, Vector2(15.0, 15.0), 9.2, IRON[0])
	ring(im, Vector2(15.0, 15.0), 8.0, 9.0, IRON)
	outline(im)
	return im


static func _build_knob() -> Image:
	var im: Image = blank(15, 15)
	ring(im, Vector2(7.5, 7.5), 2.6, 5.0, BRASS, 8, 1.2)
	disc(im, Vector2(7.5, 7.5), 2.8, TESLA[2])
	px(im, 6, 6, TESLA[4])
	outline(im)
	return im


static func _build_flourish() -> Image:
	var im: Image = blank(200, 13)
	stroke(im, bezier(Vector2(94.0, 6.0), Vector2(80.0, -2.0), Vector2(70.0, 12.0), Vector2(54.0, 6.5)), 2.6, 1.6, BRASS)
	stroke(im, PackedVector2Array([Vector2(54.0, 6.5), Vector2(8.0, 6.5)]), 1.4, 1.0, BRASS)
	stroke(im, spiral(Vector2(74.0, 5.5), 3.2, 0.7, 0.0, 1.2), 1.4, 1.0, BRASS)
	stroke(im, PackedVector2Array([Vector2(96.0, 6.5), Vector2(100.0, 6.5)]), 7.0, 7.0, TESLA)
	outline(im)
	mirror_h(im)
	return im


const GLYPHS: Dictionary = {
	"bag": [
		"....####....",
		"...#....#...",
		"..########..",
		".#o######o#.",
		".##o####o##.",
		"###oooooo###",
		"#####++#####",
		"####+..+####",
		"#####++#####",
		"############",
		".##########.",
		"..########..",
	],
	"stats": [
		".....##.....",
		"...######...",
		"..########..",
		"..##o##o##..",
		"..#+o##o+#..",
		"..########..",
		"...##oo##...",
		"..oo####oo..",
		".####++####.",
		"#####++#####",
		"####+##+####",
		"###########.",
	],
	"tree": [
		"....####....",
		"....#++#....",
		"....#++#....",
		"....####....",
		"..o..oo..o..",
		"..oooooooo..",
		"..o......o..",
		"####....####",
		"#++#....#++#",
		"#++#....#++#",
		"####....####",
		"............",
	],
	"map": [
		"##........##",
		"####....####",
		"##o######o##",
		"##o#++##o###",
		"##o#++##o###",
		"##o##oo#o###",
		"##o####oo###",
		"##o###o#o###",
		"##o##o##o###",
		"##o######o##",
		"####....####",
		"##........##",
	],
	"portal": [
		"....++++....",
		"...+####+...",
		"..+##oo##+..",
		"..+#o++o#+..",
		"..+#o+#o#+..",
		"..+#o#+o#+..",
		"..+#o++o#+..",
		"..+##oo##+..",
		"...+####+...",
		"....++++....",
		"..########..",
		".oooooooooo.",
	],
	"menu": [
		"....####....",
		".##.####.##.",
		".##########.",
		"..###oo###..",
		"###o....o###",
		"###o....o###",
		"###o....o###",
		"###o....o###",
		"..###oo###..",
		".##########.",
		".##.####.##.",
		"....####....",
	],
	"gem": [
		"....##....",
		"...#++#...",
		"..#++##o..",
		".#++###oo.",
		".#+####oo.",
		"..#####o..",
		"...###o...",
		"....#o....",
	],
}


static func glyph(id: String, light: Color = Color("#eac46b"), accent: Color = Color("#42f5e6")) -> Texture2D:
	var key: String = "g:%s:%s:%s" % [id, light.to_html(), accent.to_html()]
	return _cached(key, func() -> Image:
		var rows: Array = GLYPHS[id]
		var im: Image = blank(String(rows[0]).length() + 2, rows.size() + 2)
		for y: int in range(rows.size()):
			var row: String = rows[y]
			for x: int in range(row.length()):
				match row[x]:
					"#":
						px(im, x + 1, y + 1, light if y < rows.size() / 2 else light.darkened(0.22))
					"o":
						px(im, x + 1, y + 1, light.darkened(0.58))
					"+":
						px(im, x + 1, y + 1, accent)
		outline(im)
		return im
	)


# Silueta plana de un icono de objeto (para ranuras vacías).
static func silhouette(icon_id: String, col: Color = Color("#4a5470")) -> Texture2D:
	return _cached("sil:" + icon_id, func() -> Image:
		var im: Image = (PixelArtFactory.get_item_icon(icon_id).get_image().duplicate()) as Image
		for y: int in range(im.get_height()):
			for x: int in range(im.get_width()):
				if im.get_pixel(x, y).a > 0.3:
					im.set_pixel(x, y, col)
		return im
	)
