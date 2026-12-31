class_name DialogFrameArt
extends RefCounted
## Viñeta de diálogo: placa forjada de la portada, retrato encastrado y filete del color de quien habla.
## Se compone una vez por personaje y tamaño; el panel solo la estampa.

const PLATE_VARIANT: int = 3
## Grosor del marco del retrato
const FRAME: int = 5

static var _cache: Dictionary = {}


static func box(size: Vector2i, npc_id: String, accent: Color, tint: Color, portrait: Rect2i, rule: Rect2i) -> Texture2D:
	var key: String = "%s:%d:%d" % [npc_id, size.x, size.y]
	if _cache.has(key):
		return _cache[key] as Texture2D
	var im: Image = MenuFrameArt.plate(size, PLATE_VARIANT).get_image()
	im.convert(Image.FORMAT_RGBA8)
	_veil(im, Rect2i(8, 8, size.x - 16, size.y - 16), tint)
	_inlay(im, Rect2i(7, 7, size.x - 14, size.y - 14), accent)
	_portrait_frame(im, portrait, accent)
	_rule(im, rule, accent)
	var tex: Texture2D = ImageTexture.create_from_image(im)
	_cache[key] = tex
	return tex


## Prepara la placa común, que es lo que tarda.
static func warm(size: Vector2i) -> void:
	MenuFrameArt.plate(size, PLATE_VARIANT)


# Fondo teñido del tono de su puesto
static func _veil(im: Image, r: Rect2i, tint: Color) -> void:
	var veil: Image = Image.create_empty(r.size.x, r.size.y, false, Image.FORMAT_RGBA8)
	veil.fill(Color(tint.r, tint.g, tint.b, 0.62))
	im.blend_rect(veil, Rect2i(Vector2i.ZERO, r.size), r.position)


# Filete interior partido en las esquinas, con una muesca en cada una
static func _inlay(im: Image, r: Rect2i, accent: Color) -> void:
	var col: Color = accent.darkened(0.55)
	im.fill_rect(Rect2i(r.position.x + 7, r.position.y, r.size.x - 14, 1), col)
	im.fill_rect(Rect2i(r.position.x + 7, r.end.y - 1, r.size.x - 14, 1), col)
	im.fill_rect(Rect2i(r.position.x, r.position.y + 7, 1, r.size.y - 14), col)
	im.fill_rect(Rect2i(r.end.x - 1, r.position.y + 7, 1, r.size.y - 14), col)
	for k: int in range(4):
		var right: bool = k % 2 == 1
		var low: bool = k >= 2
		for i: int in range(4):
			var x: int = r.position.x + 3 + i
			var y: int = r.position.y + 6 - i
			im.set_pixel(r.end.x - 1 - (x - r.position.x) if right else x, r.end.y - 1 - (y - r.position.y) if low else y, col)


# Latón macizo alrededor del retrato, cantoneras y una gema arriba del color del personaje
static func _portrait_frame(im: Image, r: Rect2i, accent: Color) -> void:
	var b: Array[Color] = MenuFrameArt.BRASS
	var rings: Array[Color] = [MenuFrameArt.INK, b[2], b[1], b[0], MenuFrameArt.INK]
	for i: int in range(FRAME):
		im.fill_rect(r.grow(FRAME - i), rings[i])
	# Luz de arriba a la izquierda
	im.fill_rect(Rect2i(r.position - Vector2i(4, 4), Vector2i(r.size.x + 8, 1)), b[3])
	im.fill_rect(Rect2i(r.position - Vector2i(4, 4), Vector2i(1, r.size.y + 8)), b[3])
	for k: int in range(4):
		var at := Vector2i(r.end.x if k % 2 == 1 else r.position.x - 6, r.end.y if k >= 2 else r.position.y - 6)
		im.fill_rect(Rect2i(at, Vector2i(6, 6)), MenuFrameArt.INK)
		im.fill_rect(Rect2i(at + Vector2i.ONE, Vector2i(4, 4)), b[1])
		im.fill_rect(Rect2i(at + Vector2i.ONE, Vector2i(3, 3)), b[3])
		im.fill_rect(Rect2i(at + Vector2i(2, 2), Vector2i(2, 2)), accent)
		im.set_pixel(at.x + 2, at.y + 2, Color.WHITE)
	var mid: int = r.position.x + r.size.x / 2
	for low: bool in [false, true]:
		var y: int = r.end.y + 2 if low else r.position.y - 3
		for i: int in range(5):
			var h: int = 2 - absi(i - 2)
			im.fill_rect(Rect2i(mid - 3 + i, y - h - 1, 1, h * 2 + 3), MenuFrameArt.INK)
		for i: int in range(3):
			var h: int = 1 - absi(i - 1)
			im.fill_rect(Rect2i(mid - 2 + i, y - h, 1, h * 2 + 1), accent if i > 0 else accent.lightened(0.45))


# Raya bajo el nombre: rombo de latón y filete que se deshace
static func _rule(im: Image, r: Rect2i, accent: Color) -> void:
	var y: int = r.position.y
	for i: int in range(5):
		var h: int = 2 - absi(i - 2)
		im.fill_rect(Rect2i(r.position.x + i, y - h, 1, h * 2 + 1), MenuFrameArt.BRASS[3] if h > 0 else MenuFrameArt.BRASS[2])
	im.set_pixel(r.position.x + 2, y, accent)
	for x: int in range(7, r.size.x):
		var t: float = float(x) / float(r.size.x)
		if t < 0.6 or (x % 2 == 0 and t < 0.8) or x % 4 == 0:
			im.set_pixel(r.position.x + x, y, accent.darkened(0.35))
