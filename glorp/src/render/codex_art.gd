class_name CodexArt
extends RefCounted
## Pixel art procedural del altar del códice: atril de piedra y latón con un grimorio abierto
## cuyas páginas se mueven bajo luz azulada (#8FB8FF). 32x40 px, 8 fotogramas.

const SPRITE_ID: String = "codex_altar"
const FRAME_COUNT: int = 8
const WIDTH: int = 32
const HEIGHT: int = 40

const INK: Color = Color("#14121d")
const STONE_DD: Color = Color("#1f2530")
const STONE_D: Color = Color("#343d4a")
const STONE: Color = Color("#515d6d")
const STONE_L: Color = Color("#768496")
const STONE_HI: Color = Color("#9aa8b8")

const BRASS_D: Color = Color("#6b4a1b")
const BRASS: Color = Color("#c2923a")
const BRASS_L: Color = Color("#f4d069")
const BRASS_HI: Color = Color("#fff4c4")

const COVER_D: Color = Color("#211630")
const COVER: Color = Color("#382552")
const COVER_L: Color = Color("#573c7a")

const PAGE_D: Color = Color("#9e8b6a")
const PAGE: Color = Color("#d9c8a4")
const PAGE_L: Color = Color("#f2e6ca")
const PAGE_HI: Color = Color("#fffaf0")
const SCRIPT: Color = Color("#5f5242")

const GLOW_D: Color = Color("#3c64b0")
const GLOW: Color = Color("#8FB8FF")
const GLOW_L: Color = Color("#c8e0ff")
const GLOW_HI: Color = Color("#eef6ff")


static func has_sprite(sprite_id: String) -> bool:
	return sprite_id == SPRITE_ID


static func build_animation(_sprite_id: String, _anim_name: String = "idle") -> Array[Image]:
	var frames: Array[Image] = []
	for i: int in range(FRAME_COUNT):
		frames.append(_build_frame(i))
	return frames


static func _build_frame(f: int) -> Image:
	var img: Image = PixelBrush.canvas(WIDTH, HEIGHT)
	var ph: float = TAU * float(f) / float(FRAME_COUNT)
	var pulse: float = 0.5 + 0.5 * sin(ph)

	# --- Pedestal escalonado de piedra (y = 32..38) ---
	_r(img, 5, 35, 22, 3, STONE_D)
	_r(img, 6, 34, 20, 1, STONE_L)
	_r(img, 6, 35, 19, 2, STONE)
	_r(img, 6, 37, 20, 1, STONE_DD)
	_r(img, 7, 32, 18, 2, STONE_D)
	_r(img, 8, 31, 16, 1, STONE_HI)
	_r(img, 8, 32, 15, 2, STONE)
	# Remaches de latón en la base
	_p(img, 6, 35, BRASS_L)
	_p(img, 25, 35, BRASS)
	_p(img, 8, 32, BRASS_L)
	_p(img, 23, 32, BRASS)

	# --- Columna acanalada con runa azulada (y = 21..31) ---
	_r(img, 10, 29, 12, 2, BRASS_D)
	_r(img, 10, 29, 12, 1, BRASS)
	_p(img, 11, 29, BRASS_L)
	_r(img, 11, 21, 10, 8, STONE)
	_r(img, 11, 21, 2, 8, STONE_L)
	_r(img, 19, 21, 2, 8, STONE_D)
	_r(img, 13, 22, 1, 7, STONE_D)
	_r(img, 18, 22, 1, 7, STONE_DD)
	# Hendidura rúnica central con brillo pulsante
	_r(img, 15, 23, 2, 5, STONE_DD)
	var rune_col: Color = GLOW_L if pulse > 0.65 else GLOW
	_r(img, 15, 24, 2, 3, rune_col)
	if pulse > 0.45:
		_p(img, 15, 24, GLOW_HI)
		_p(img, 16, 25, GLOW_HI)
	# Collarín superior de latón
	_r(img, 9, 20, 14, 2, BRASS_D)
	_r(img, 9, 20, 14, 1, BRASS_L)

	# --- Atril inclinado con volutas de latón (y = 14..20) ---
	_r(img, 5, 18, 22, 2, STONE_DD)
	_r(img, 6, 17, 20, 2, STONE_D)
	_r(img, 4, 16, 24, 2, BRASS_D)
	_r(img, 4, 16, 24, 1, BRASS)
	# Volutas laterales bajo el tablero
	_r(img, 5, 19, 3, 2, BRASS_D)
	_p(img, 6, 19, BRASS_L)
	_r(img, 24, 19, 3, 2, BRASS_D)
	_p(img, 25, 19, BRASS)

	# --- Grimorio abierto en perspectiva 3/4 (y = 9..17) ---
	# Cubierta de cuero oscuro con esquineros de latón
	_r(img, 4, 11, 24, 6, COVER_D)
	_r(img, 5, 10, 22, 6, COVER)
	_r(img, 5, 10, 10, 1, COVER_L)
	# Esquineros dorados del tomo
	_r(img, 4, 11, 2, 2, BRASS_L)
	_r(img, 26, 11, 2, 2, BRASS)
	_r(img, 4, 15, 2, 2, BRASS)
	_r(img, 26, 15, 2, 2, BRASS_D)
	# Canto de hojas apiladas en la parte inferior
	_r(img, 6, 15, 9, 2, PAGE_D)
	_r(img, 17, 15, 9, 2, PAGE_D)
	_r(img, 6, 15, 9, 1, PAGE)
	_r(img, 17, 15, 9, 1, PAGE)

	# Páginas abiertas: izquierda y derecha arqueadas hacia el lomo
	_r(img, 6, 10, 9, 5, PAGE_L)
	_r(img, 17, 10, 9, 5, PAGE)
	_r(img, 7, 9, 7, 1, PAGE_HI)
	_r(img, 18, 9, 7, 1, PAGE_L)
	# Sombra del pliegue central y reflejo azulado del lomo
	_r(img, 15, 10, 2, 6, PAGE_D)
	_r(img, 15, 11, 2, 4, GLOW_D if pulse < 0.5 else GLOW)
	_p(img, 15, 12, GLOW_L)

	# Líneas de escritura y glifo luminoso en las páginas
	_r(img, 8, 11, 5, 1, SCRIPT)
	_r(img, 8, 13, 4, 1, SCRIPT)
	_r(img, 19, 11, 4, 1, SCRIPT)
	_r(img, 19, 13, 3, 1, GLOW_D)
	_p(img, 20, 12, GLOW)

	# --- Animación de paso de página (8 fotogramas) ---
	match f:
		0:
			# Reposo: ligero brillo en el borde derecho
			_p(img, 24, 10, PAGE_HI)
		1:
			# Esquina derecha empieza a despegarse
			_r(img, 23, 9, 3, 2, PAGE_HI)
			_p(img, 24, 11, PAGE_D)
		2:
			# La hoja se levanta por el lado derecho
			_r(img, 20, 7, 4, 4, PAGE_L)
			_r(img, 21, 7, 3, 1, PAGE_HI)
			_r(img, 20, 11, 3, 2, PAGE_D)
		3:
			# Hoja casi vertical pasando por el centro-derecha
			_r(img, 17, 5, 3, 6, PAGE_HI)
			_r(img, 18, 6, 2, 5, PAGE_L)
			_r(img, 17, 11, 2, 2, GLOW_L)
		4:
			# Hoja en lo alto sobre el lomo, bañada en luz azulada
			_r(img, 15, 4, 2, 7, PAGE_HI)
			_r(img, 14, 6, 1, 5, GLOW_L)
			_p(img, 16, 5, GLOW_HI)
		5:
			# Hoja inclinándose hacia la página izquierda
			_r(img, 12, 6, 3, 5, PAGE_HI)
			_r(img, 11, 8, 2, 4, PAGE_L)
			_r(img, 14, 10, 2, 2, PAGE_D)
		6:
			# Hoja posándose sobre la izquierda
			_r(img, 8, 8, 6, 3, PAGE_HI)
			_r(img, 9, 11, 5, 1, PAGE_D)
		7:
			# Asentamiento con destello azulado en el lomo
			_r(img, 7, 9, 7, 1, PAGE_HI)
			_r(img, 15, 10, 2, 5, GLOW_L)
			_p(img, 15, 11, GLOW_HI)
			_p(img, 16, 12, GLOW_HI)

	# Contorno nítido solo alrededor de la estructura sólida
	PixelBrush.outline(img, INK)

	# --- Luz azulada (#8FB8FF) y motas ascendentes sobre el grimorio ---
	_blend_glow(img, 15.5, 11.0, 7.5 + pulse * 1.2, 4.5 + pulse * 0.8, GLOW, 0.22 + 0.10 * pulse)
	_blend_glow(img, 15.5, 25.0, 3.5, 3.5, GLOW, 0.16 + 0.08 * pulse)
	var mote_a_y: int = 8 - ((f + 1) % 7)
	var mote_a_x: int = 12 + int(round(sin(ph) * 2.0))
	var mote_b_y: int = 9 - ((f + 4) % 7)
	var mote_b_x: int = 19 + int(round(cos(ph) * 2.0))
	_blend_px(img, mote_a_x, mote_a_y, Color(GLOW_HI, 0.85))
	_blend_px(img, mote_a_x, mote_a_y + 1, Color(GLOW, 0.40))
	_blend_px(img, mote_b_x, mote_b_y, Color(GLOW_L, 0.80))
	_blend_px(img, mote_b_x, mote_b_y + 1, Color(GLOW, 0.35))
	if f in [3, 4, 5, 7]:
		_blend_px(img, 15, 3, Color(GLOW_HI, 0.75))
		_blend_px(img, 16, 3, Color(GLOW, 0.55))

	return img


static func _p(img: Image, x: int, y: int, c: Color) -> void:
	PixelBrush.px(img, x, y, c)


static func _r(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	PixelBrush.rect(img, x, y, w, h, c)


static func _blend_px(img: Image, x: int, y: int, c: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	var dst: Color = img.get_pixel(x, y)
	if dst.a <= 0.01:
		img.set_pixel(x, y, c)
	else:
		var out_a: float = c.a + dst.a * (1.0 - c.a)
		var out_rgb: Color = dst.lerp(c, c.a)
		img.set_pixel(x, y, Color(out_rgb.r, out_rgb.g, out_rgb.b, out_a))


static func _blend_glow(img: Image, cx: float, cy: float, rx: float, ry: float, col: Color, strength: float) -> void:
	var y0: int = maxi(0, floori(cy - ry))
	var y1: int = mini(img.get_height() - 1, ceili(cy + ry))
	var x0: int = maxi(0, floori(cx - rx))
	var x1: int = mini(img.get_width() - 1, ceili(cx + rx))
	for y: int in range(y0, y1 + 1):
		var dy: float = (float(y) - cy) / ry
		for x: int in range(x0, x1 + 1):
			var dx: float = (float(x) - cx) / rx
			var d2: float = dx * dx + dy * dy
			if d2 < 1.0:
				var a: float = (1.0 - d2) * strength
				_blend_px(img, x, y, Color(col.r, col.g, col.b, a))
