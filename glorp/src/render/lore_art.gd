class_name LoreArt
extends RefCounted
## Pixel art procedural para las fichas de la categoría "Mundo" del códice.
## Lienzo 32x32 (área activa <= 28x28) para lectura nítida a 1x en ficha y 3x en detalle.

const SPRITES: Array[String] = [
	"lore_earth",
	"lore_asteroid",
	"lore_glorp",
	"lore_magic",
	"lore_censorship",
]
const FRAME_COUNT: int = 8
const SIZE: int = 32

const INK: Color = Color("#14121d")

# Planeta Tierra
const OCEAN_DD: Color = Color("#10254a")
const OCEAN_D: Color = Color("#1b437a")
const OCEAN: Color = Color("#2d6db3")
const OCEAN_L: Color = Color("#54a0df")
const OCEAN_HI: Color = Color("#8dd1f5")
const LAND_D: Color = Color("#204d34")
const LAND: Color = Color("#397d49")
const LAND_L: Color = Color("#65ab57")
const LAND_DRY: Color = Color("#b8a363")
const CLOUD: Color = Color("#e8f4fa")
const CLOUD_D: Color = Color("#b5cfe0")

# Asteroide y polvo
const ROCK_DD: Color = Color("#2a242c")
const ROCK_D: Color = Color("#4a4046")
const ROCK: Color = Color("#746769")
const ROCK_L: Color = Color("#a39490")
const ROCK_HI: Color = Color("#cfc2b8")

# Glorp viscoso
const GLORP_DD: Color = Color("#113d22")
const GLORP_D: Color = Color("#1e6e36")
const GLORP: Color = Color("#39b84e")
const GLORP_L: Color = Color("#74eb5e")
const GLORP_HI: Color = Color("#d8ff96")

# Vidrio y metal cotidiano
const GLASS_D: Color = Color("#4d758c")
const GLASS: Color = Color("#8cc4db")
const GLASS_L: Color = Color("#cceeff")
const GLASS_HI: Color = Color("#f4fcff")
const CORK_D: Color = Color("#694426")
const CORK: Color = Color("#9e6b3b")
const CORK_L: Color = Color("#cc9354")

const CHROME_DD: Color = Color("#282f3d")
const CHROME_D: Color = Color("#485469")
const CHROME: Color = Color("#7c8ba1")
const CHROME_L: Color = Color("#b8c7d9")
const CHROME_HI: Color = Color("#edf5ff")
const SLOT_DARK: Color = Color("#181a24")

# Energía arcana (magia = glorp reaccionando)
const ARC_CYAN: Color = Color("#42f5e6")
const ARC_VIOLET: Color = Color("#b46bff")
const ARC_GOLD: Color = Color("#fff3a8")
const ARC_WHITE: Color = Color("#ffffff")

# Documento tachado
const PAPER_DD: Color = Color("#786549")
const PAPER_D: Color = Color("#ab9674")
const PAPER: Color = Color("#d9c8a5")
const PAPER_L: Color = Color("#efe3c6")
const PAPER_HI: Color = Color("#fbf5e6")
const TEXT_INK: Color = Color("#635647")
const REDACT_D: Color = Color("#14121d")
const REDACT_L: Color = Color("#262236")
const STAMP_DD: Color = Color("#59121e")
const STAMP_D: Color = Color("#961e2e")
const STAMP: Color = Color("#cf3242")
const STAMP_L: Color = Color("#f56e75")


static func has_sprite(sprite_id: String) -> bool:
	return SPRITES.has(sprite_id)


static func build_animation(sprite_id: String, _anim_name: String = "idle") -> Array[Image]:
	var frames: Array[Image] = []
	for i: int in range(FRAME_COUNT):
		frames.append(_build_frame(sprite_id, i))
	return frames


static func _build_frame(sprite_id: String, f: int) -> Image:
	match sprite_id:
		"lore_earth":
			return _earth(f)
		"lore_asteroid":
			return _asteroid(f)
		"lore_glorp":
			return _glorp(f)
		"lore_magic":
			return _magic(f)
		"lore_censorship":
			return _censorship(f)
	return PixelBrush.canvas(SIZE, SIZE)


# --- 1. Planeta Tierra en 2711 ----------------------------------------------

static func _earth(f: int) -> Image:
	var img: Image = PixelBrush.canvas(SIZE, SIZE)
	var cx: float = 15.5
	var cy: float = 16.0
	var rad: float = 11.2
	var ph: float = TAU * float(f) / float(FRAME_COUNT)
	var pulse: float = 0.5 + 0.5 * sin(ph)
	var cloud_shift: int = f / 2

	# Esfera terrestre: océano + continentes + polos + niebla atmosférica
	for y: int in range(4, 29):
		for x: int in range(4, 28):
			var dx: float = (float(x) + 0.5 - cx) / rad
			var dy: float = (float(y) + 0.5 - cy) / rad
			var r2: float = dx * dx + dy * dy
			if r2 > 1.0:
				continue
			# Iluminación desde arriba-izquierda
			var light: float = -0.58 * dx - 0.52 * dy - 0.35 * r2
			var col: Color
			if light > 0.35:
				col = OCEAN_HI
			elif light > 0.08:
				col = OCEAN_L
			elif light > -0.25:
				col = OCEAN
			elif light > -0.55:
				col = OCEAN_D
			else:
				col = OCEAN_DD

			# Casquetes polares
			if dy < -0.78 or dy > 0.80:
				col = CLOUD if light > -0.15 else CLOUD_D
			elif _is_earth_land(x, y):
				if light > 0.14:
					col = LAND_L
				elif light > -0.22:
					col = LAND
				else:
					col = LAND_D
				# Franja árida sutil en el continente oriental
				if x >= 18 and x <= 21 and y >= 14 and y <= 16 and light > -0.15:
					col = LAND_DRY

			# Borde atmosférico teñido ligeramente por el glorp disperso
			if r2 > 0.78 and light > -0.20:
				col = col.lerp(GLORP_L if dx > 0.15 else OCEAN_HI, 0.36)
			_p(img, x, y, col)

	# Bandas de nubes desplazándose suavemente dentro del disco
	var clouds: Array[Vector3i] = [
		Vector3i(9 + (cloud_shift % 3), 11, 4),
		Vector3i(15 + ((cloud_shift + 1) % 3), 18, 5),
		Vector3i(11 + (cloud_shift % 2), 22, 3),
	]
	for cl: Vector3i in clouds:
		for k: int in range(cl.z):
			var px_x: int = cl.x + k
			var px_y: int = cl.y
			var dx: float = (float(px_x) + 0.5 - cx) / rad
			var dy: float = (float(px_y) + 0.5 - cy) / rad
			if dx * dx + dy * dy < 0.82:
				_p(img, px_x, px_y, CLOUD if dx < 0.25 else CLOUD_D)

	PixelBrush.outline(img, INK)

	# Halo atmosférico cian-verdoso sutil (más luminoso en el borde soleado) y destello orbital
	_blend_ring(img, cx - 0.5, cy - 0.5, rad + 1.1, 1.3, OCEAN_HI, 0.22 + 0.06 * pulse)
	_blend_ring(img, cx + 0.8, cy + 0.3, rad + 1.0, 1.2, GLORP_L, 0.20 + 0.08 * pulse)
	var sat_a: float = ph + 0.6
	var sx: int = roundi(cx + cos(sat_a) * 12.2)
	var sy: int = roundi(cy + sin(sat_a) * 5.2 - 5.5)
	if sy >= 3 and sy <= 28 and sx >= 3 and sx <= 28:
		var sat_d2: float = pow((float(sx) - cx) / rad, 2.0) + pow((float(sy) - cy) / rad, 2.0)
		if sat_d2 > 1.05 or sin(sat_a) > 0.0:
			_blend_px(img, sx, sy, Color(ARC_GOLD, 0.90))
			_blend_px(img, sx - 1, sy, Color(ARC_CYAN, 0.40))
	return img


static func _is_earth_land(x: int, y: int) -> bool:
	# Continente occidental (silueta orgánica: Norteamérica + istmo + Sudamérica)
	if y == 9 and x >= 9 and x <= 12:
		return true
	if y == 10 and x >= 8 and x <= 12:
		return true
	if y == 11 and x >= 8 and x <= 11:
		return true
	if y == 12 and x >= 9 and x <= 11:
		return true
	if y == 13 and x >= 10 and x <= 11:
		return true
	if y == 14 and x >= 10 and x <= 12:
		return true
	if y == 15 and x >= 10 and x <= 13:
		return true
	if y == 16 and x >= 11 and x <= 14:
		return true
	if y == 17 and x >= 11 and x <= 13:
		return true
	if y == 18 and x >= 11 and x <= 13:
		return true
	if y == 19 and x >= 11 and x <= 12:
		return true
	if y == 20 and x == 12:
		return true
	# Continente oriental (Eurasia + África curvadas)
	if y == 9 and x >= 17 and x <= 22:
		return true
	if y == 10 and x >= 16 and x <= 24:
		return true
	if y == 11 and x >= 17 and x <= 24:
		return true
	if y == 12 and x >= 18 and x <= 23:
		return true
	if y == 13 and x >= 17 and x <= 22:
		return true
	if y == 14 and x >= 17 and x <= 21:
		return true
	if y == 15 and x >= 18 and x <= 22:
		return true
	if y == 16 and x >= 18 and x <= 22:
		return true
	if y == 17 and x >= 19 and x <= 21:
		return true
	if y == 18 and x >= 19 and x <= 21:
		return true
	if y == 19 and x >= 19 and x <= 20:
		return true
	# Isla austral
	if (y == 21 and x >= 22 and x <= 24) or (y == 22 and x >= 22 and x <= 23):
		return true
	return false


# --- 2. El asteroide pasando junto a la Tierra ------------------------------

static func _asteroid(f: int) -> Image:
	var img: Image = PixelBrush.canvas(SIZE, SIZE)
	var ph: float = TAU * float(f) / float(FRAME_COUNT)
	var pulse: float = 0.5 + 0.5 * sin(ph)

	# Horizonte curvo de la Tierra abajo (el asteroide pasa tangente por encima, sin chocar)
	var ecx: float = 15.5
	var ecy: float = 38.5
	var erad: float = 19.5
	for y: int in range(19, 29):
		for x: int in range(3, 29):
			var dx: float = (float(x) + 0.5 - ecx) / erad
			var dy: float = (float(y) + 0.5 - ecy) / erad
			var r2: float = dx * dx + dy * dy
			if r2 > 1.0:
				continue
			var light: float = -0.35 * dx - 0.85 * dy
			var col: Color = OCEAN_HI if light > 0.82 else (OCEAN_L if light > 0.68 else (OCEAN if light > 0.52 else OCEAN_D))
			if (x >= 7 and x <= 13 and y >= 22 and y <= 27) or (x >= 19 and x <= 25 and y >= 23 and y <= 27):
				col = LAND_L if light > 0.68 else LAND
			if r2 > 0.88:
				col = col.lerp(GLORP_L if x < 20 else OCEAN_HI, 0.55)
			_p(img, x, y, col)

	# Asteroide irregular (forma rocosa alargada) pasando en trayectoria tangente hacia la derecha
	var ax: float = 22.5
	var ay: float = 9.0 + (0.0 if (f % 4) < 2 else -0.4)
	for y: int in range(4, 15):
		for x: int in range(17, 29):
			var dx: float = float(x) + 0.5 - ax
			var dy: float = float(y) + 0.5 - ay
			var ang: float = atan2(dy, dx)
			var rx: float = 4.6 + 0.55 * cos(ang * 2.0 + 0.5)
			var ry: float = 3.6 + 0.45 * sin(ang * 3.0 - 0.2)
			var d2: float = (dx * dx) / (rx * rx) + (dy * dy) / (ry * ry)
			if d2 > 1.0:
				continue
			var light: float = 0.50 * (dx / rx) - 0.55 * (dy / ry) - 0.25 * d2
			var col: Color = ROCK_HI if light > 0.34 else (ROCK_L if light > 0.08 else (ROCK if light > -0.26 else (ROCK_D if light > -0.56 else ROCK_DD)))
			_p(img, x, y, col)

	# Cráteres y vetas brillantes de glorp en el asteroide
	_r(img, 23, 7, 2, 2, ROCK_DD)
	_p(img, 24, 7, ROCK_D)
	_p(img, 21, 10, ROCK_DD)
	_p(img, 20, 9, GLORP_L if pulse > 0.4 else GLORP)
	_p(img, 19, 10, GLORP_HI if pulse > 0.6 else GLORP_L)
	_p(img, 22, 10, GLORP_L)

	PixelBrush.outline(img, INK)

	# Estela tangente de polvo particulado flotando POR ENCIMA del horizonte (no choca)
	_blend_glow(img, 14.0, 12.0, 9.5, 3.2, GLORP_L, 0.14 + 0.05 * pulse)
	for i: int in range(16):
		var t: float = float(i) / 15.0
		var tx: float = lerpf(18.0, 4.0, t)
		var ty: float = lerpf(9.5, 13.5, t) - sin(t * PI) * 1.4
		var col_dust: Color = GLORP_HI if t < 0.30 else (GLORP_L if t < 0.72 else ARC_CYAN)
		var alpha: float = (1.0 - t * 0.55) * 0.82
		_blend_px(img, roundi(tx), roundi(ty), Color(col_dust, alpha))
		if i % 2 == 0:
			_blend_px(img, roundi(tx), roundi(ty + 1.5 + t * 1.2), Color(GLORP, alpha * 0.62))
		if (i + f) % 3 == 0:
			var drift: float = -1.2 if (i % 2 == 0) else 2.2
			_blend_px(img, roundi(tx), roundi(ty + drift), Color(GLORP_HI, 0.78))

	# Partículas de polvo descendiendo suavemente hacia la atmósfera superior
	for m: int in range(5):
		var step: int = (f + m * 2) % 8
		var mx: int = 6 + m * 4
		var my: int = 13 + (m % 2) + (step / 2)
		if my <= 19:
			_blend_px(img, mx, my, Color(GLORP_HI if (step % 2 == 0) else ARC_CYAN, 0.85))

	# Halo atmosférico sobre la curva de la Tierra y estrellas de fondo
	_blend_ring(img, ecx, ecy, erad + 0.8, 1.6, ARC_CYAN, 0.20 + 0.06 * pulse)
	_blend_px(img, 5, 6, Color(CLOUD, 0.80 if (f % 4 != 0) else 0.35))
	_blend_px(img, 12, 5, Color(ARC_GOLD, 0.75 if ((f + 2) % 4 != 0) else 0.30))
	_blend_px(img, 27, 16, Color(CLOUD, 0.70))
	return img


# --- 3. Frasco y charco de glorp verde viscoso ------------------------------

static func _glorp(f: int) -> Image:
	var img: Image = PixelBrush.canvas(SIZE, SIZE)
	var ph: float = TAU * float(f) / float(FRAME_COUNT)
	var pulse: float = 0.5 + 0.5 * sin(ph)

	# Charco viscoso en la base (y = 21..28)
	PixelBrush.disc(img, 16.0, 25.2, 11.2, 3.2, GLORP_DD)
	PixelBrush.disc(img, 15.8, 24.7, 10.2, 2.7, GLORP_D)
	PixelBrush.disc(img, 15.5, 24.4, 8.6, 2.1, GLORP)
	PixelBrush.disc(img, 14.0, 24.0, 5.2, 1.3, GLORP_L)
	# Lóbulos del charco
	PixelBrush.disc(img, 7.5, 26.0, 2.5, 1.2, GLORP_D)
	PixelBrush.disc(img, 24.2, 25.8, 2.6, 1.2, GLORP)
	_p(img, 24, 25, GLORP_L)
	_r(img, 10, 24, 3, 1, GLORP_HI)
	_p(img, 21, 25, GLORP_HI if pulse > 0.5 else GLORP_L)

	# Cuerpo del frasco de laboratorio (vidrio redondeado)
	var fcx: float = 15.0
	var fcy: float = 18.0
	for y: int in range(11, 25):
		for x: int in range(8, 23):
			var dx: float = (float(x) + 0.5 - fcx) / 6.5
			var dy: float = (float(y) + 0.5 - fcy) / 6.2
			var d2: float = dx * dx + dy * dy
			if d2 > 1.0:
				continue
			var col: Color
			if y >= 15:
				# Glorp viscoso llenando el fondo del frasco
				var wave: float = sin(float(x) * 0.7 + ph) * 0.6
				if float(y) > 15.3 + wave:
					var sh: float = -0.5 * dx - 0.3 * dy
					col = GLORP_HI if sh > 0.32 else (GLORP_L if sh > 0.05 else (GLORP if sh > -0.30 else GLORP_D))
				else:
					col = GLASS if dx < 0.2 else GLASS_D
			else:
				col = GLASS_L if dx < -0.35 else (GLASS if dx < 0.25 else GLASS_D)
			# Borde de vidrio brillante
			if d2 > 0.74:
				col = col.lerp(GLASS_L if dx < 0.1 else GLASS_D, 0.55)
			_p(img, x, y, col)

	# Cuello del frasco y reborde superior
	_r(img, 12, 7, 6, 6, GLASS)
	_r(img, 12, 7, 2, 6, GLASS_L)
	_r(img, 16, 7, 2, 6, GLASS_D)
	# Reborde acampanado del cuello
	_r(img, 11, 6, 8, 2, GLASS_L)
	_r(img, 12, 6, 5, 1, GLASS_HI)
	_p(img, 18, 7, GLASS_D)
	# Tapón de corcho medio expulsado hacia la izquierda
	_r(img, 10, 4, 4, 2, CORK)
	_r(img, 10, 4, 3, 1, CORK_L)
	_p(img, 13, 5, CORK_D)

	# Glorp rebosando pegado al borde y resbalando por el cristal hacia el charco
	_r(img, 13, 6, 6, 2, GLORP_L)
	_r(img, 14, 6, 3, 1, GLORP_HI)
	_r(img, 16, 7, 3, 4, GLORP)
	_p(img, 17, 7, GLORP_L)
	_r(img, 17, 10, 2, 5, GLORP)
	_p(img, 17, 10, GLORP_L)
	_p(img, 18, 13, GLORP_D)
	# Gota gruesa resbalando por la barriga derecha del frasco
	var drop_y: int = 14 + ((f * 2) % 9)
	if drop_y < 23:
		_r(img, 19, drop_y, 2, 2, GLORP_L if drop_y < 19 else GLORP)
		_p(img, 19, drop_y, GLORP_HI)

	# Reflejo especular curvo del vidrio a la izquierda
	_r(img, 10, 15, 1, 4, GLASS_HI)
	_p(img, 11, 14, GLASS_HI)
	_p(img, 11, 20, GLASS_L)

	# Burbujas animadas dentro del frasco y en el charco
	var b1_y: int = 21 - (f % 5)
	_p(img, 13, b1_y, GLORP_HI)
	var b2_y: int = 22 - ((f + 3) % 5)
	_p(img, 16, b2_y, GLORP_HI)
	if f in [1, 2, 3]:
		_r(img, 7, 23, 2, 2, GLORP_L)
		_p(img, 7, 23, GLORP_HI)
	if f in [5, 6, 7]:
		_r(img, 23, 23, 2, 2, GLORP_L)
		_p(img, 23, 23, GLORP_HI)

	PixelBrush.outline(img, INK)
	_blend_glow(img, 15.5, 19.0, 9.0 + pulse, 7.0, GLORP_L, 0.14 + 0.06 * pulse)
	return img


# --- 4. La magia: objeto cotidiano infundido (tostadora arcana) -------------

static func _magic(f: int) -> Image:
	var img: Image = PixelBrush.canvas(SIZE, SIZE)
	var ph: float = TAU * float(f) / float(FRAME_COUNT)
	var pulse: float = 0.5 + 0.5 * sin(ph)

	# Patitas de goma debajo de la tostadora (y = 26..27)
	_r(img, 7, 26, 3, 2, CHROME_DD)
	_r(img, 21, 26, 3, 2, CHROME_DD)

	# Cuerpo cromado redondeado de la tostadora (x = 6..24, y = 13..26)
	_r(img, 6, 15, 19, 11, CHROME)
	_r(img, 7, 13, 17, 13, CHROME)
	# Bisel superior metálico y ranuras oscuras
	_r(img, 8, 13, 15, 2, CHROME_L)
	_r(img, 9, 13, 13, 1, CHROME_HI)
	_r(img, 9, 14, 13, 1, SLOT_DARK)
	# Brillo cromado vertical estilo retro (izquierda luminosa, derecha sombreada)
	_r(img, 7, 15, 3, 10, CHROME_L)
	_r(img, 8, 15, 1, 9, CHROME_HI)
	_r(img, 12, 16, 2, 9, CHROME_L)
	_r(img, 20, 15, 4, 10, CHROME_D)
	_r(img, 22, 16, 2, 9, CHROME_DD)
	_r(img, 7, 25, 17, 1, CHROME_DD)
	# Dial frontal y pequeña placa metálica
	_r(img, 9, 21, 3, 3, CHROME_DD)
	_p(img, 10, 22, ARC_CYAN if pulse > 0.45 else CHROME_L)
	_r(img, 14, 22, 4, 2, CHROME_D)
	_r(img, 14, 22, 3, 1, CHROME_L)

	# Palanca lateral derecha (x = 25..27)
	_r(img, 25, 17, 2, 5, CHROME_DD)
	var lever_y: int = 18 if (f % 4) < 2 else 19
	_r(img, 25, lever_y, 3, 2, CHROME_L)
	_p(img, 27, lever_y, ARC_GOLD)

	# Rebanada de pan asomando de la ranura + glorp verde reaccionando con ella
	var bob: int = 0 if (f % 4) < 2 else -1
	_r(img, 10, 9 + bob, 11, 5, CORK)
	_r(img, 11, 8 + bob, 9, 5, CORK_L)
	_r(img, 12, 9 + bob, 7, 4, PAPER)
	_r(img, 13, 9 + bob, 5, 2, PAPER_L)
	# Ranura oscura visible para que se lea "tostadora" al instante
	_r(img, 9, 14, 13, 1, SLOT_DARK)
	# Glorp verde impregnando el borde del pan y chorreando sobre el cromo
	_r(img, 10, 12 + bob, 10, 2, GLORP)
	_r(img, 11, 11 + bob, 6, 2, GLORP_L)
	_p(img, 12, 11 + bob, GLORP_HI)
	_r(img, 11, 14, 2, 4, GLORP_L)
	_p(img, 11, 17, GLORP)
	_r(img, 16, 14, 3, 5, GLORP)
	_r(img, 16, 14, 2, 3, GLORP_L)
	_p(img, 17, 19, GLORP_D)
	_r(img, 20, 14, 2, 3, GLORP_D)
	_p(img, 20, 14, GLORP)

	# Destello rúnico flotando sobre el pan infundido
	_r(img, 14, 4 + bob, 3, 3, ARC_VIOLET)
	_p(img, 15, 5 + bob, ARC_WHITE)
	_p(img, 15, 3 + bob, ARC_CYAN)
	_p(img, 13, 5 + bob, ARC_CYAN)
	_p(img, 17, 5 + bob, ARC_CYAN)

	PixelBrush.outline(img, INK)

	# Chispas y arcos arcanos (cian y violeta) chisporroteando alrededor
	_blend_glow(img, 15.5, 9.0, 9.0 + pulse, 5.5, ARC_CYAN, 0.22 + 0.08 * pulse)
	_blend_glow(img, 15.5, 6.5, 5.5, 4.0, ARC_VIOLET, 0.22)
	var sparks: Array[Vector2i] = [
		Vector2i(7 + (f % 3), 8 - (f % 2)),
		Vector2i(23 - (f % 3), 7 + ((f + 1) % 2)),
		Vector2i(5, 13 + (f % 3)),
		Vector2i(26, 12 + ((f + 2) % 3)),
		Vector2i(11 + ((f * 2) % 9), 4),
	]
	for idx: int in range(sparks.size()):
		var sp: Vector2i = sparks[idx]
		var col: Color = ARC_GOLD if idx == 4 else (ARC_CYAN if (idx + f) % 2 == 0 else ARC_VIOLET)
		_blend_px(img, sp.x, sp.y, Color(col, 0.95))
		_blend_px(img, sp.x + 1, sp.y, Color(col, 0.40))
	# Rayito lateral intermitente
	if f in [0, 2, 5]:
		_blend_px(img, 8, 11, Color(ARC_WHITE, 0.90))
		_blend_px(img, 7, 10, Color(ARC_CYAN, 0.85))
	if f in [1, 4, 6]:
		_blend_px(img, 22, 11, Color(ARC_WHITE, 0.90))
		_blend_px(img, 23, 10, Color(ARC_VIOLET, 0.85))
	return img


# --- 5. Guerras y censura: documento tachado --------------------------------

static func _censorship(f: int) -> Image:
	var img: Image = PixelBrush.canvas(SIZE, SIZE)
	var ph: float = TAU * float(f) / float(FRAME_COUNT)
	var pulse: float = 0.5 + 0.5 * sin(ph)

	# Segunda hoja asomando detrás (da volumen de expediente)
	_r(img, 5, 6, 18, 22, PAPER_DD)
	_r(img, 6, 7, 16, 20, PAPER_D)

	# Hoja principal de pergamino / expediente (x = 7..25, y = 4..26)
	_r(img, 7, 4, 15, 23, PAPER)
	_r(img, 22, 8, 4, 19, PAPER)
	# Luz superior izquierda y sombra inferior derecha
	_r(img, 7, 4, 14, 2, PAPER_L)
	_r(img, 7, 4, 2, 22, PAPER_L)
	_r(img, 8, 4, 10, 1, PAPER_HI)
	_r(img, 7, 25, 19, 2, PAPER_D)
	_r(img, 24, 9, 2, 18, PAPER_D)

	# Esquina doblada arriba a la derecha (x = 22..25, y = 4..7)
	_r(img, 22, 4, 1, 4, PAPER_D)
	_r(img, 22, 7, 4, 1, PAPER_D)
	_p(img, 23, 5, PAPER_L)
	_p(img, 23, 6, PAPER_HI)
	_p(img, 24, 6, PAPER_L)

	# Encabezado oficial y líneas de texto
	_r(img, 9, 6, 9, 1, TEXT_INK)
	_r(img, 9, 8, 11, 1, PAPER_D)

	# Líneas de texto mezcladas con gruesos tachones negros de censura
	_r(img, 9, 10, 4, 1, TEXT_INK)
	_r(img, 14, 10, 9, 2, REDACT_D)
	_r(img, 15, 10, 7, 1, REDACT_L)

	_r(img, 9, 13, 11, 2, REDACT_D)
	_r(img, 10, 13, 8, 1, REDACT_L)
	_r(img, 21, 13, 2, 1, TEXT_INK)

	_r(img, 9, 16, 6, 1, TEXT_INK)
	_r(img, 16, 16, 7, 1, TEXT_INK)

	_r(img, 9, 18, 10, 2, REDACT_D)
	_r(img, 10, 18, 8, 1, REDACT_L)

	_r(img, 9, 21, 5, 1, TEXT_INK)
	_r(img, 9, 23, 6, 2, REDACT_D)
	_r(img, 10, 23, 4, 1, REDACT_L)

	# Sello carmesí oficial abajo a la derecha (x = 17..24, y = 18..25)
	PixelBrush.disc(img, 20.5, 21.5, 3.6, 3.6, STAMP_DD)
	PixelBrush.disc(img, 20.5, 21.5, 3.0, 3.0, STAMP_D)
	PixelBrush.disc(img, 20.3, 21.3, 2.2, 2.2, STAMP)
	# Marca interior en cruz/barra del sello
	_r(img, 19, 21, 3, 1, STAMP_L if pulse > 0.45 else PAPER_HI)
	_p(img, 20, 20, STAMP_L)
	_p(img, 20, 22, STAMP_L)

	PixelBrush.outline(img, INK)

	# Destello tenue recorriendo el documento y mota de archivo
	var sweep_x: int = 10 + f * 2
	if sweep_x <= 22:
		_blend_px(img, sweep_x, 10, Color(PAPER_HI, 0.35))
		_blend_px(img, sweep_x - 1, 13, Color(PAPER_HI, 0.30))
	_blend_glow(img, 20.5, 21.5, 4.5, 4.5, STAMP_L, 0.14 + 0.08 * pulse)
	var dust_y: int = 12 - (f % 6)
	_blend_px(img, 25, dust_y, Color(ARC_GOLD, 0.65))
	return img


# --- Primitivas locales -----------------------------------------------------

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
				_blend_px(img, x, y, Color(col.r, col.g, col.b, (1.0 - d2) * strength))


static func _blend_ring(img: Image, cx: float, cy: float, radius: float, width: float, col: Color, strength: float) -> void:
	var outer: float = radius + width
	var y0: int = maxi(2, floori(cy - outer))
	var y1: int = mini(img.get_height() - 3, ceili(cy + outer))
	var x0: int = maxi(2, floori(cx - outer))
	var x1: int = mini(img.get_width() - 3, ceili(cx + outer))
	for y: int in range(y0, y1 + 1):
		var dy: float = float(y) + 0.5 - cy
		for x: int in range(x0, x1 + 1):
			var dx: float = float(x) + 0.5 - cx
			var dist: float = sqrt(dx * dx + dy * dy)
			var delta: float = absf(dist - radius)
			if delta < width:
				_blend_px(img, x, y, Color(col.r, col.g, col.b, (1.0 - delta / width) * strength))
