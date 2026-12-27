class_name NpcArt
extends RefCounted
## Pixel art del lobby: NPCs, mobiliario del bazar y del patio de armas.
## PixelArtFactory delega aquí los ids listados en SPRITES.

const SPRITES: Array[String] = [
	"npc_merchant", "npc_trainer",
	"prop_stall", "prop_crates", "prop_barrel", "prop_lamp", "prop_banner_bazaar",
	"prop_orrery", "prop_dummy", "prop_weapon_rack", "prop_anvil", "prop_banner_yard",
	"decal_rug", "decal_ring",
]
const FRAMES: Dictionary = {"prop_lamp": 4, "prop_orrery": 6}

## Animaciones de los NPC y fotogramas de cada una. "special" es un gesto que se reproduce una vez.
const NPC_ANIMS: Dictionary = {"idle": 16, "talk": 8, "special": 14}
const PORTRAIT_SIZE: int = 72
const BAYER: Array[int] = [0, 8, 2, 10, 12, 4, 14, 6, 3, 11, 1, 9, 15, 7, 13, 5]

const COAT: Array[Color] = [Color("#171521"), Color("#2a2433"), Color("#403547"), Color("#5a4a58"), Color("#7c6a70")]
const LINING: Array[Color] = [Color("#3b0f1f"), Color("#651b2d"), Color("#8f2a3a")]
const SCARF: Array[Color] = [Color("#2f1a52"), Color("#4a2a78"), Color("#6d3fa8"), Color("#9a66da")]
const MANTLE: Array[Color] = [Color("#0c1f20"), Color("#143734"), Color("#1f5548"), Color("#2f7a60"), Color("#58a883")]
const SILVER: Array[Color] = [Color("#3c4654"), Color("#6b7889"), Color("#a3b1bf"), Color("#dfe9ee")]
const SKIN: Array[Color] = [Color("#6e4d5c"), Color("#a67a7c"), Color("#d5ab9c"), Color("#f2d6c0"), Color("#fff0dd")]
const AMBER: Color = Color("#ffb84a")
const EMERALD: Color = Color("#4fe39a")

const INK: Color = Color("#14121d")
const BRASS_D: Color = Color("#6b4a1b")
const BRASS: Color = Color("#c2923a")
const BRASS_L: Color = Color("#f4d069")
const IRON_D: Color = Color("#2b303c")
const IRON: Color = Color("#4f5868")
const IRON_L: Color = Color("#8d99aa")
const WOOD_D: Color = Color("#3d2618")
const WOOD: Color = Color("#6b4428")
const WOOD_L: Color = Color("#966339")
const CYAN: Color = Color("#4af0e2")
const CYAN_D: Color = Color("#1d7e88")
const CREAM: Color = Color("#ecdfc0")
const CREAM_D: Color = Color("#b9a582")
const RED: Color = Color("#a32b3c")
const RED_D: Color = Color("#651b2d")
const VIOLET: Color = Color("#8a4fd0")
const VIOLET_D: Color = Color("#4a2a78")


static func has_sprite(sprite_id: String) -> bool:
	return SPRITES.has(sprite_id)


static func build_sprite(sprite_id: String) -> Image:
	return _draw(sprite_id, 0)


static func build_animation(sprite_id: String, anim_name: String) -> Array[Image]:
	var out: Array[Image] = []
	if sprite_id.begins_with("npc_"):
		var anim: String = anim_name if NPC_ANIMS.has(anim_name) else "idle"
		for i: int in range(int(NPC_ANIMS[anim])):
			out.append(_merchant(anim, i) if sprite_id == "npc_merchant" else _trainer(anim, i))
		return out
	for i: int in range(int(FRAMES.get(sprite_id, 1))):
		out.append(_draw(sprite_id, i))
	return out


static func _draw(sprite_id: String, f: int) -> Image:
	match sprite_id:
		"npc_merchant":
			return _merchant("idle", f)
		"npc_trainer":
			return _trainer("idle", f)
		"prop_stall":
			return _stall()
		"prop_crates":
			return _crates()
		"prop_barrel":
			return _barrel()
		"prop_lamp":
			return _lamp(f)
		"prop_banner_bazaar":
			return _banner(VIOLET, VIOLET_D, false)
		"prop_banner_yard":
			return _banner(RED, RED_D, true)
		"prop_orrery":
			return _orrery(f)
		"prop_dummy":
			return _dummy()
		"prop_weapon_rack":
			return _weapon_rack()
		"prop_anvil":
			return _anvil()
		"decal_rug":
			return _rug()
		"decal_ring":
			return _ring()
	return _img(16, 16)


# --- Primitivas -------------------------------------------------------------

static func _img(w: int, h: int) -> Image:
	return Image.create_empty(w, h, false, Image.FORMAT_RGBA8)


static func _p(img: Image, x: int, y: int, c: Color) -> void:
	PixelArtFactory._px(img, x, y, c)


static func _r(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	PixelArtFactory._rect(img, x, y, w, h, c)


static func _e(img: Image, cx: float, cy: float, rx: float, ry: float, c: Color) -> void:
	PixelArtFactory._ellipse(img, cx, cy, rx, ry, c)


static func _l(img: Image, x0: int, y0: int, x1: int, y1: int, c: Color) -> void:
	PixelArtFactory._line(img, x0, y0, x1, y1, c)


static func _done(img: Image) -> Image:
	PixelArtFactory._outline(img, INK)
	return img


# --- NPCs -------------------------------------------------------------------

static func _tone(ramp: Array[Color], t: float, x: int, y: int) -> Color:
	var v: float = clampf(t, 0.0, 0.999) * float(ramp.size())
	var i: int = int(v)
	if v - float(i) > (float(BAYER[(y & 3) * 4 + (x & 3)]) + 0.5) / 16.0:
		i += 1
	return ramp[mini(i, ramp.size() - 1)]


## Volumen elíptico iluminado desde arriba a la izquierda, con tramado.
static func _ball(img: Image, cx: float, cy: float, rx: float, ry: float, ramp: Array[Color], gain: float = 1.0) -> void:
	for y: int in range(maxi(0, int(cy - ry)), mini(img.get_height(), int(cy + ry) + 2)):
		for x: int in range(maxi(0, int(cx - rx)), mini(img.get_width(), int(cx + rx) + 2)):
			var u: float = (float(x) - cx) / rx
			var v: float = (float(y) - cy) / ry
			var d: float = u * u + v * v
			if d <= 1.0:
				var light: float = 0.42 - u * 0.30 - v * 0.42 + sqrt(1.0 - d) * 0.22
				img.set_pixel(x, y, _tone(ramp, light * gain, x, y))


## Tela que cae: de (y0, media0) a (y1, media1) con pliegues verticales.
static func _cloth(img: Image, cx: float, y0: int, y1: int, half0: float, half1: float, ramp: Array[Color], folds: float, sway: float = 0.0) -> void:
	for y: int in range(y0, y1):
		var t: float = float(y - y0) / float(maxi(1, y1 - y0 - 1))
		var half: float = lerpf(half0, half1, pow(t, 0.8))
		var c: float = cx + sway * t
		for x: int in range(int(round(c - half)), int(round(c + half)) + 1):
			var u: float = (float(x) - c) / maxf(1.0, half)
			var light: float = 0.50 - u * 0.30 + 0.20 * sin(u * folds + 0.6) * (0.4 + t) - 0.12 * t
			_p(img, x, y, _tone(ramp, light, x, y))


## Bibb Tresbolsas: encapuchado y embozado, tres ojos de ámbar y un abrigo que es una tienda entera.
static func _merchant(anim: String, f: int) -> Image:
	var img: Image = _img(52, 48)
	var n: int = int(NPC_ANIMS[anim])
	var ph: float = TAU * float(f) / float(n)
	var breath: int = int(round(0.5 - 0.5 * cos(ph)))
	var open: float = 0.0
	var look: int = 0
	var blink: bool = false
	var hand: int = 0
	match anim:
		"idle":
			look = [0, 0, 0, 0, 0, 1, 1, 1, 1, 0, 0, -1, -1, -1, 0, 0][f]
			blink = f == 4 or f == 10
			hand = 1 if f in [6, 7, 8] else 0
		"talk":
			breath = [0, 1, 1, 0, 0, 1, 0, 0][f]
			hand = [0, 1, 2, 2, 1, 0, 1, 1][f]
			blink = f == 6
		"special":
			open = [0.0, 0.0, 0.35, 0.8, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.7, 0.3, 0.0][f]
			breath = 1 if f < 2 else 0
			blink = f == 1
	var y: int = 3 + breath
	var cx: float = 29.0

	# Mochila: tres bolsas, alfombra enrollada, y Socio en su frasco
	_ball(img, 15.0, float(y + 24), 10.0, 11.5, [WOOD_D.darkened(0.3), WOOD_D, WOOD, Color("#8a5c36"), WOOD_L])
	_ball(img, 8.5, float(y + 31), 5.5, 6.0, [VIOLET_D.darkened(0.3), VIOLET_D, Color("#69409e")])
	_ball(img, 19.0, float(y + 33), 5.0, 5.0, [RED_D.darkened(0.2), RED_D, RED])
	_l(img, 6, y + 20, 24, y + 24, WOOD_D)
	_r(img, 12, y + 21, 3, 4, BRASS)
	_p(img, 13, y + 22, BRASS_L)
	_r(img, 6, y + 11, 17, 4, RED_D)
	_r(img, 6, y + 11, 17, 2, RED)
	for sx: int in [8, 19]:
		_r(img, sx, y + 11, 1, 4, BRASS_L)
	_r(img, 10, y + 3, 7, 8, Color("#1f5a4c"))
	_r(img, 10, y + 3, 1, 7, Color("#9fe8d0"))
	var hop: int = 1 if (f / 3) % 2 == 1 else 0
	_r(img, 11, y + 6 - hop, 5, 5 + hop, Color("#62e08a"))
	_r(img, 12, y + 6 - hop, 2, 1, Color("#c9ffd8"))
	_p(img, 12 + maxi(0, look), y + 8 - hop, INK)
	_p(img, 14 + maxi(0, look), y + 8 - hop, INK)
	_r(img, 10, y + 2, 7, 1, WOOD_L)
	# Farol colgado de una pértiga
	_l(img, 20, y + 11, 5, y + 1, WOOD_L)
	var lx: int = 3 + int(round(sin(ph)))
	_p(img, 4, y + 2, BRASS)
	_r(img, lx, y + 3, 4, 5, BRASS_D)
	_r(img, lx + 1, y + 4, 2, 3, Color("#ffe6a6") if f % 4 < 2 else AMBER)
	_r(img, lx, y + 3, 4, 1, BRASS_L)

	# Botas
	_r(img, 24, 43, 5, 3, WOOD_D)
	_r(img, 31, 43, 5, 3, WOOD_D)
	_r(img, 24, 43, 5, 1, WOOD)
	_r(img, 31, 43, 5, 1, WOOD)

	if open > 0.0:
		# Solapas abiertas: el forro es el escaparate
		var span: int = int(round(12.0 * open))
		_cloth(img, cx, y + 19, 44, 5.0, 6.0, [Color("#1b2b33"), Color("#27414a"), Color("#3b626a")], 5.0)
		for side: int in [-1, 1]:
			for k: int in range(span + 1):
				var xx: int = int(cx) + side * (5 + k)
				var top: int = y + 17 + k / 4
				var bottom: int = 43 - k / 3
				_r(img, xx, top, 1, bottom - top, LINING[1] if (k / 3) % 2 == 0 else LINING[2])
				_p(img, xx, bottom, BRASS)
			var edge: int = int(cx) + side * (5 + span)
			_r(img, edge, y + 18 + span / 4, 1, 24 - span / 2 - breath, COAT[3])
			_r(img, edge + side, y + 19 + span / 4, 1, 22 - span / 2, COAT[1])
			_r(img, edge - (0 if side > 0 else 1), y + 19 + span / 4, 2, 3, Color("#c479a8"))
		if open >= 0.8:
			var gleam: int = f % 4
			# Frascos, puñal, anillos y un engranaje colgados del forro
			_ware_flask(img, 36, y + 22, Color("#ff5a6e"))
			_ware_flask(img, 40, y + 23, CYAN)
			_ware_flask(img, 18, y + 22, Color("#62e08a"))
			_r(img, 22, y + 21, 1, 6, IRON_L)
			_r(img, 21, y + 27, 3, 1, BRASS_L)
			_r(img, 22, y + 28, 1, 2, WOOD_L)
			_r(img, 37, y + 31, 3, 3, BRASS_L)
			_p(img, 38, y + 32, INK)
			_r(img, 20, y + 33, 3, 1, BRASS_L)
			_p(img, 21, y + 32, VIOLET)
			_p(img, [37, 22, 41, 19][gleam], [y + 21, y + 22, y + 24, y + 23][gleam], Color.WHITE)
	else:
		# Abrigo cerrado, cruzado, con parches y botones desparejados
		_cloth(img, cx + 0.5, y + 17, 45, 6.5, 9.5, COAT, 9.0, 0.6 * sin(ph))
		_l(img, 31, y + 19, 28, 43, COAT[0])
		_l(img, 32, y + 19, 29, 43, COAT[3])
		for k: int in range(4):
			_p(img, 33 - k / 2, y + 23 + k * 5, [BRASS_L, CYAN, CREAM, BRASS_L][k])
		_r(img, 22, y + 33, 4, 4, VIOLET_D)
		_p(img, 21, y + 34, CREAM_D)
		_p(img, 26, y + 36, CREAM_D)
		_r(img, 34, y + 30, 4, 1, COAT[0])
		_p(img, 35, y + 29, Color("#ff5a6e"))
		_p(img, 36, y + 28, CREAM)
		# Mano con guante que asoma y cuenta monedas
		var hy: int = y + 27 - hand * 2
		_l(img, 36, y + 23, 40, hy + 2, COAT[2])
		_l(img, 36, y + 24, 40, hy + 3, COAT[1])
		_l(img, 36, y + 25, 39, hy + 4, COAT[0])
		_r(img, 40, hy, 3, 3, Color("#c479a8"))
		_p(img, 43, hy, Color("#eba6cc"))
		_p(img, 43, hy + 2, Color("#c479a8"))
		var toss: int = 0 if hand == 0 else (3 if hand == 1 else 5)
		_r(img, 41, hy - 2 - toss, 2, 2, BRASS_L)
		_p(img, 42, hy - 1 - toss, BRASS)

	# Hombros y embozo
	_ball(img, cx, float(y + 19), 8.5, 4.0, COAT)
	# Capucha con pico caído hacia atrás
	_ball(img, cx, float(y + 11), 7.8, 8.5, COAT, 1.08)
	_ball(img, cx - 5.5, float(y + 6), 4.0, 3.5, COAT)
	_ball(img, cx + 1.5, float(y + 12), 5.4, 5.8, [Color("#07060c"), Color("#0c0a14")])
	for k: int in range(13):
		var a: float = -2.5 + 2.7 * float(k) / 12.0
		_p(img, int(round(cx + 1.5 + cos(a) * 5.8)), int(round(float(y + 12) + sin(a) * 6.2)), COAT[4] if k < 8 else COAT[3])
	var ex: int = 30 + look
	if blink:
		_r(img, ex - 2, y + 11, 2, 1, AMBER.darkened(0.55))
		_r(img, ex + 2, y + 11, 2, 1, AMBER.darkened(0.55))
	else:
		_r(img, ex - 2, y + 10, 2, 2, AMBER)
		_r(img, ex + 2, y + 10, 2, 2, AMBER)
		_p(img, ex - 1, y + 10, Color("#fff6d8"))
		_p(img, ex + 3, y + 10, Color("#fff6d8"))
	_p(img, ex + 1, y + 8, Color("#ff7a4a") if not blink else Color("#5b2a1c"))
	# Bufanda: se agita al hablar
	var puff: int = 1 if anim == "talk" and f % 2 == 1 else 0
	for row: int in range(5 + puff):
		_r(img, 25 + (1 if row == 0 else 0), y + 14 + row, 11 - (2 if row == 0 else 0), 1, SCARF[[2, 3, 2, 1, 0, 0][row]])
	_l(img, 26, y + 17, 33, y + 15, SCARF[1])
	_cloth(img, 24.0, y + 18, y + 27, 1.5, 2.0, SCARF, 4.0, 1.5 * sin(ph + 0.8))
	return _done(img)


static func _ware_flask(img: Image, x: int, y: int, c: Color) -> void:
	_p(img, x + 1, y, CREAM)
	_p(img, x + 1, y + 1, CREAM_D)
	_r(img, x, y + 2, 3, 4, c)
	_p(img, x, y + 2, c.lightened(0.6))
	_r(img, x, y + 5, 3, 1, c.darkened(0.4))


## Orvelia: manto verde ribeteado en plata, cabello ceniza, ojos esmeralda y una vela que no se apaga.
static func _trainer(anim: String, f: int) -> Image:
	var img: Image = _img(46, 50)
	var n: int = int(NPC_ANIMS[anim])
	var ph: float = TAU * float(f) / float(n)
	var breath: int = int(round(0.5 - 0.5 * cos(ph)))
	var blink: bool = false
	var raised: float = 0.0
	var mouth: bool = false
	match anim:
		"idle":
			blink = f in [6, 7]
		"talk":
			mouth = f in [1, 2, 4, 6]
			blink = f == 5
			raised = 0.15 + 0.10 * sin(ph)
		"special":
			raised = [0.0, 0.2, 0.55, 0.85, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 0.8, 0.5, 0.2, 0.0][f]
			blink = f >= 2 and f <= 9
	var y: int = 4 + breath
	var cx: float = 22.0
	var sway: float = 0.9 * sin(ph)

	# Halo tenue de seis manos cerradas: sólo al bendecir
	if raised > 0.5:
		for k: int in range(7):
			var a: float = PI + PI * float(k) / 6.0
			var hx: int = int(round(cx + cos(a) * 18.0))
			var hy: int = int(round(float(y + 17) + sin(a) * 17.0))
			var lit: bool = (f + k) % 3 != 0
			_r(img, hx, hy, 2, 2, EMERALD if lit else MANTLE[3])
			if lit:
				_p(img, hx, hy - 1, Color("#d8ffe6"))

	# Vestido y manto
	_cloth(img, cx, y + 17, 47, 4.0, 7.0, [SILVER[0], Color("#8d8f8a"), Color("#c9c6b4"), CREAM], 6.0, sway * 0.4)
	for row: int in range(y + 17, 47):
		var t: float = float(row - y - 17) / float(30 - breath)
		var gap: float = 1.4 + 2.6 * t
		var outer: float = 6.2 + 6.0 * pow(t, 0.85)
		for side: int in [-1, 1]:
			for x: int in range(int(round(gap)), int(round(outer)) + 1):
				var u: float = float(x) / outer
				var light: float = (0.62 if side < 0 else 0.36) - 0.16 * t + 0.22 * sin(u * 8.0 + float(side)) * (0.3 + t)
				_p(img, int(round(cx + sway * t)) + side * x, row, _tone(MANTLE, light, x, row))
			_p(img, int(round(cx + sway * t)) + side * int(round(gap)), row, SILVER[2] if row % 4 != 0 else SILVER[3])
		if row >= 45:
			_r(img, int(round(cx + sway * t - outer)), row, int(outer - gap), 1, SILVER[1 if row == 46 else 2])
			_r(img, int(round(cx + sway * t + gap)) + 1, row, int(outer - gap), 1, SILVER[0 if row == 46 else 1])
	# Bordado de siete puntos, uno por mano
	for k: int in range(7):
		_p(img, int(cx) - 9 + k * 3, 43 - (1 if k % 2 == 0 else 0), EMERALD if k == 6 else SILVER[1])

	# Esclavina de plumas y broche
	_ball(img, cx, float(y + 18), 8.6, 4.4, MANTLE, 0.85)
	for k: int in range(8):
		var px: int = int(cx) - 8 + k * 2 + (1 if k >= 4 else 0)
		_r(img, px, y + 20 + (1 if k in [1, 2, 5, 6] else 0), 1, 2, SILVER[2 if k < 4 else 1])
	_r(img, 21, y + 18, 3, 3, SILVER[3])
	_p(img, 22, y + 19, EMERALD)

	# Capucha, cabello y rostro
	_ball(img, cx, float(y + 9), 7.4, 9.2, MANTLE, 0.88)
	_ball(img, cx + 0.5, float(y + 10), 5.2, 6.8, [MANTLE[0]])
	_ball(img, cx + 0.5, float(y + 11), 4.0, 5.2, [SKIN[1], SKIN[2], SKIN[3], SKIN[4]], 1.25)
	for side: int in [-1, 1]:
		for k: int in range(9):
			var hx: int = int(cx) + side * (4 if k < 6 else 5) + (1 if side > 0 else 0)
			_p(img, hx, y + 7 + k, SILVER[3 if side < 0 else 2])
		_p(img, int(cx) + side * 3 + (1 if side > 0 else 0), y + 6, SILVER[3])
	_r(img, 20, y + 5, 6, 1, SILVER[2])
	_p(img, 22, y + 6, EMERALD)
	_p(img, 23, y + 6, EMERALD)
	for ex: int in [20, 24]:
		if blink:
			_r(img, ex, y + 11, 2, 1, SKIN[1])
		else:
			_r(img, ex, y + 10, 2, 1, SKIN[0])
			_p(img, ex, y + 11, EMERALD.darkened(0.25))
			_p(img, ex + 1, y + 11, EMERALD)
	_r(img, 22, y + 14, 2, 1, Color("#9c4a55"))
	if mouth:
		_r(img, 22, y + 15, 2, 1, Color("#5a2430"))
	for k: int in range(11):
		var a: float = -PI + PI * float(k) / 10.0
		_p(img, int(round(cx + 0.5 + cos(a) * 5.6)), int(round(float(y + 9) + sin(a) * 7.4)), SILVER[2])

	# Vela en la mano izquierda
	var flick: int = [0, 1, 0, 2, 1, 0, 1, 2][f % 8]
	_l(img, 14, y + 22, 9, y + 27, MANTLE[3])
	_l(img, 14, y + 23, 9, y + 28, MANTLE[2])
	_l(img, 14, y + 24, 10, y + 29, MANTLE[1])
	_r(img, 7, y + 26, 3, 3, SKIN[3])
	_r(img, 6, y + 25, 5, 1, SILVER[2])
	_r(img, 7, y + 20, 3, 5, CREAM)
	_r(img, 9, y + 20, 1, 5, CREAM_D)
	_p(img, 8, y + 19, WOOD_D)
	_r(img, 7, y + 16, 3, 3, Color("#ff9d3b"))
	_p(img, 8, y + 15 - (1 if flick == 2 else 0), Color("#ffd27a"))
	_r(img, 8, y + 16 + (1 if flick == 1 else 0), 1, 2, Color("#fffbe6"))

	# Mano derecha: reposa o se alza, encendida
	var rx: int = 31 + int(round(3.0 * raised))
	var ry: int = y + 27 - int(round(19.0 * raised))
	_l(img, 29, y + 21, rx, ry + 3, MANTLE[2])
	_l(img, 29, y + 22, rx, ry + 4, MANTLE[1])
	_l(img, 30, y + 23, rx + 1, ry + 4, MANTLE[1])
	_r(img, rx - 1, ry + 2, 4, 1, SILVER[2])
	_r(img, rx, ry - 1, 3, 3, SKIN[3])
	_p(img, rx + 3, ry, SKIN[2])
	if raised > 0.4:
		_p(img, rx, ry - 2, SKIN[3])
		_p(img, rx + 2, ry - 2, SKIN[3])
		var g: int = 1 if f % 2 == 0 else 0
		_r(img, rx, ry - 6 - g, 3, 3, EMERALD)
		_p(img, rx + 1, ry - 5 - g, Color.WHITE)
		_p(img, rx + 1, ry - 7 - g, Color("#d8ffe6"))
	return _done(img)


# --- Retratos -----------------------------------------------------------------

## Busto de 72x72 para el cuadro de diálogo. f avanza a ~8 fps; talking abre la boca o agita el embozo.
static func build_portrait(npc_id: String, f: int, talking: bool) -> Image:
	if npc_id == "cook":
		return MoragaArt.build_portrait(f, talking)
	if npc_id == "juan":
		return JuanArt.build_portrait(f, talking)
	return _portrait_trainer(f, talking) if npc_id == "trainer" else _portrait_merchant(f, talking)


static func get_portrait(npc_id: String, f: int, talking: bool) -> Texture2D:
	var key: String = "portrait:%s:%d:%s" % [npc_id, f % 24, talking]
	if not PixelArtFactory._cache.has(key):
		PixelArtFactory._cache[key] = ImageTexture.create_from_image(build_portrait(npc_id, f % 24, talking))
	return PixelArtFactory._cache[key] as Texture2D


static func _backdrop(img: Image, glow: Vector2, radius: float, ramp: Array[Color]) -> void:
	for y: int in range(PORTRAIT_SIZE):
		for x: int in range(PORTRAIT_SIZE):
			var d: float = Vector2(float(x), float(y)).distance_to(glow) / radius
			img.set_pixel(x, y, _tone(ramp, 0.95 * (1.0 - d), x, y))


static func _portrait_merchant(f: int, talking: bool) -> Image:
	var img: Image = _img(PORTRAIT_SIZE, PORTRAIT_SIZE)
	var ph: float = TAU * float(f) / 24.0
	var b: int = int(round(0.5 - 0.5 * cos(ph)))
	if talking:
		b = [0, 1, 1, 0, 1, 0][f % 6]
	var glow: float = 46.0 + 2.0 * sin(ph * 3.0)
	_backdrop(img, Vector2(10.0, 14.0), glow, [Color("#120e1c"), Color("#1c1428"), Color("#33202c"), Color("#5a3428"), Color("#8f5a2c")])
	# Farol
	_l(img, 10, 0, 10, 5, BRASS_D)
	_r(img, 5, 5, 11, 2, BRASS)
	_r(img, 6, 7, 9, 10, BRASS_D)
	_r(img, 7, 8, 7, 8, AMBER)
	_ball(img, 10.0, 12.0, 2.4, 3.4, [Color("#ffe6a6"), Color("#fffbe6")])
	_r(img, 5, 17, 11, 1, BRASS_L)
	# Socio, asomado sobre el hombro en su frasco
	var hop: int = int(round(absf(sin(ph * 2.0)) * 2.0))
	_r(img, 56, 25, 15, 19, Color("#123a34"))
	_r(img, 57, 25, 13, 18, Color("#1f5a4c"))
	_r(img, 58, 25, 1, 15, Color("#9fe8d0"))
	_ball(img, 63.5, float(37 - hop), 5.0, 5.5, [Color("#2f9a62"), Color("#62e08a"), Color("#b8ffcf")])
	_r(img, 61, 35 - hop, 1, 2, INK)
	_r(img, 65, 35 - hop, 1, 2, INK)
	_r(img, 62, 39 - hop, 3, 1, INK)
	_r(img, 58, 21, 11, 4, WOOD_L)
	_r(img, 58, 24, 11, 1, WOOD_D)
	_r(img, 68, 28, 1, 8, Color("#58a893"))

	# Hombros del abrigo, correas y forro
	_ball(img, 36.0, float(72 + b), 34.0, 24.0, COAT, 0.72)
	_ball(img, 14.0, float(66 + b), 13.0, 12.0, COAT, 0.78)
	_ball(img, 58.0, float(66 + b), 13.0, 12.0, COAT, 0.62)
	for k: int in range(18):
		_r(img, 27 - k / 3, 54 + b + k, 4, 1, LINING[1] if k % 5 != 0 else LINING[2])
		_r(img, 42 + k / 3, 54 + b + k, 4, 1, LINING[0] if k % 5 != 0 else LINING[1])
	_ware_flask(img, 24, 62 + b, Color("#ff5a6e"))
	_ware_flask(img, 46, 62 + b, CYAN)
	_l(img, 6, 58 + b, 20, 71, WOOD)
	_l(img, 7, 58 + b, 21, 71, WOOD_L)
	_r(img, 11, 62 + b, 4, 4, BRASS)
	_p(img, 12, 63 + b, BRASS_L)

	# Capucha: volumen, pico caído, hueco
	_ball(img, 23.0, float(13 + b), 11.0, 9.0, COAT, 0.72)
	_ball(img, 35.0, float(29 + b), 21.0, 25.0, COAT, 0.80)
	_ball(img, 37.5, float(32 + b), 15.0, 18.5, [Color("#050409"), Color("#0a0812"), Color("#120e1c")], 0.9)
	for k: int in range(60):
		var a: float = -3.3 + 3.6 * float(k) / 59.0
		var p := Vector2(37.5 + cos(a) * 15.6, 32.0 + float(b) + sin(a) * 19.2)
		_r(img, int(p.x), int(p.y), 2, 2, COAT[4] if k < 34 else COAT[3])
		if k % 6 == 0:
			_p(img, int(p.x), int(p.y), CREAM_D)
	# Arrugas de la tela
	_l(img, 17, 25 + b, 20, 40 + b, COAT[1])
	_l(img, 24, 10 + b, 19, 20 + b, COAT[1])
	_l(img, 30, 7 + b, 41, 9 + b, COAT[1])
	_r(img, 20, 42 + b, 5, 4, VIOLET_D)
	_p(img, 19, 43 + b, CREAM_D)
	_p(img, 25, 45 + b, CREAM_D)

	# Ceño y tres ojos de ámbar
	var blink: bool = f in [9, 10]
	var look: int = 0
	if not talking:
		look = 1 if f in [3, 4, 5, 6, 7] else (-1 if f in [14, 15, 16, 17] else 0)
	for side: int in [0, 1]:
		var ex: int = (29 if side == 0 else 42) + look
		var ey: int = 29 + b
		_ball(img, float(ex) + 2.5, float(ey) + 2.0, 6.0, 4.6, [Color("#1c0f12"), Color("#3a1d14")], 1.2)
		if blink:
			_r(img, ex, ey + 2, 6, 1, AMBER.darkened(0.5))
			continue
		_r(img, ex + 1, ey, 4, 5, AMBER)
		_r(img, ex, ey + 1, 6, 3, AMBER)
		_r(img, ex + 1, ey + 1, 4, 3, Color("#ffe08a"))
		_r(img, ex + 2 + maxi(0, look), ey + 1, 1, 3, Color("#7a2a10"))
		_p(img, ex + 1, ey + 1, Color("#fffbe6"))
		# Párpado: socarrón
		_l(img, ex - 1, ey + (-1 if side == 0 else 1), ex + 6, ey + (1 if side == 0 else -1), Color("#120e1c"))
	_ball(img, 38.0 + float(look), float(20 + b), 3.4, 2.6, [Color("#2a1214"), Color("#4a1c18")], 1.3)
	_r(img, 37 + look, 19 + b, 3, 2 if f not in [18, 19] else 1, Color("#ff7a4a"))
	_p(img, 37 + look, 19 + b, Color("#ffd9b0"))

	# Embozo a rayas
	var puff: int = [0, 1, 2, 1][f % 4] if talking else 0
	for row: int in range(18 + puff):
		var t: float = float(row) / 17.0
		var half: float = 14.0 + 2.5 * sin(t * PI) + (1.0 if puff == 2 and row > 5 and row < 12 else 0.0)
		for x: int in range(int(37.0 - half), int(38.0 + half) + 1):
			var u: float = (float(x) - 37.5) / half
			var top: int = 38 + b + int(round(2.5 * u * u * -1.0 + 1.5))
			var light: float = 0.62 - u * 0.28 - t * 0.40 + 0.16 * sin(t * 15.0 + u * 2.2)
			_p(img, x, top + row, _tone(SCARF, light, x, row))
	for k: int in range(7):
		_p(img, 27 + k * 3, 47 + b + (k % 2), CREAM_D)
	_l(img, 37, 39 + b, 38, 44 + b, SCARF[0])
	# Moneda entre los dedos
	if talking or f >= 12:
		var lift: int = [0, 1, 2, 1][(f / 2) % 4] if talking else 0
		_ball(img, 61.0, float(62 - lift), 5.0, 6.0, [Color("#7d3f6c"), Color("#c479a8"), Color("#eba6cc")])
		_r(img, 56, 55 - lift, 3, 7, Color("#c479a8"))
		_r(img, 63, 54 - lift, 3, 7, Color("#a55c8c"))
		_ball(img, 60.5, float(52 - lift), 3.8, 3.8, [BRASS_D, BRASS, BRASS_L, Color("#fff6c8")], 1.15)
		_p(img, 60, 52 - lift, BRASS_D)
	return img


static func _portrait_trainer(f: int, talking: bool) -> Image:
	var img: Image = _img(PORTRAIT_SIZE, PORTRAIT_SIZE)
	var ph: float = TAU * float(f) / 24.0
	var b: int = int(round(0.5 - 0.5 * cos(ph)))
	_backdrop(img, Vector2(12.0, 44.0), 58.0 + 2.0 * sin(ph * 4.0), [Color("#0a1218"), Color("#0f1d22"), Color("#16302e"), Color("#2b4a3a"), Color("#6f6a3c")])
	# Lluvia lejana
	for k: int in range(9):
		var rx: int = (k * 17 + 5) % 72
		var ry: int = (k * 29 + f * 3) % 72
		_r(img, rx, ry, 1, 3, Color("#2d4f54"))

	# Cabello suelto por detrás y hombros
	_ball(img, 37.0, float(73 + b), 33.0, 21.0, MANTLE, 0.72)
	for k: int in range(13):
		var fx: int = 9 + k * 5
		var fy: int = 60 + b - int(8.0 * sin(PI * float(k + 1) / 14.0)) + 4
		_ball(img, float(fx), float(fy), 3.6, 6.0, MANTLE, 0.85 if k < 6 else 0.6)
		_l(img, fx, fy - 4, fx, fy + 4, SILVER[1 if k < 7 else 0])

	# Capucha
	_ball(img, 37.0, float(29 + b), 23.0, 27.0, MANTLE, 0.80)
	_l(img, 20, 14 + b, 15, 32 + b, MANTLE[1])
	_l(img, 26, 8 + b, 19, 20 + b, MANTLE[2])
	_l(img, 55, 18 + b, 58, 36 + b, MANTLE[0])
	_ball(img, 37.5, float(33 + b), 17.0, 22.0, [MANTLE[0], MANTLE[0].lightened(0.04)])
	# Melena ceniza
	_ball(img, 37.5, float(33 + b), 15.0, 20.0, SILVER, 1.0)
	_cloth(img, 25.0, 38 + b, 62 + b, 3.5, 4.5, SILVER, 7.0, -1.0 + 0.6 * sin(ph))
	_cloth(img, 50.0, 38 + b, 60 + b, 3.0, 4.0, SILVER, 7.0, 1.0 + 0.6 * sin(ph))

	# Cuello y rostro
	_r(img, 33, 48 + b, 9, 9, SKIN[1])
	_r(img, 33, 52 + b, 9, 5, SKIN[2])
	_ball(img, 37.5, float(33 + b), 11.0, 13.5, [SKIN[1], SKIN[2], SKIN[3], SKIN[3], SKIN[4]], 1.22)
	_ball(img, 37.5, float(41 + b), 7.6, 8.2, [SKIN[2], SKIN[3], SKIN[3]], 1.25)
	# Dos cortinas de pelo con raya en medio
	for x: int in range(-14, 15):
		var t: float = absf(float(x)) / 14.0
		var top: int = 17 + b + int(3.0 * t)
		var bottom: int = 23 + b + int(17.0 * pow(t, 2.2))
		for yy: int in range(top, bottom + 1):
			var light: float = 0.86 - 0.34 * float(yy - top) / float(maxi(1, bottom - top)) + 0.16 * sin(float(x) * 1.9) - (0.18 if x > 3 else 0.0)
			_p(img, 37 + x, yy, _tone(SILVER, light, 0, 1) if x != 0 else SILVER[1])
	# Tiara con esmeralda
	for k: int in range(-11, 12):
		_p(img, 37 + k, 24 + b - (k * k) / 40 + 2, SILVER[3] if k % 3 == 0 else SILVER[2])
	_r(img, 36, 25 + b, 3, 4, EMERALD)
	_p(img, 36, 25 + b, Color("#e2fff0"))
	_p(img, 38, 28 + b, MANTLE[3])

	# Ojos entornados
	var blink: bool = f in [8, 9, 20]
	for side: int in [0, 1]:
		var ex: int = 28 if side == 0 else 41
		var ey: int = 34 + b
		_l(img, ex + 1, ey - (4 if side == 0 else 5), ex + 5, ey - (5 if side == 0 else 4), SILVER[1])
		if blink:
			_r(img, ex, ey + 1, 6, 1, SKIN[0])
			_p(img, ex + (0 if side == 0 else 5), ey + 2, SKIN[0])
			continue
		_r(img, ex, ey - 2, 7, 1, Color("#3a2230"))
		_r(img, ex, ey - 1, 7, 1, SKIN[1])
		_r(img, ex + 1, ey, 5, 2, Color("#f4f7ee"))
		_r(img, ex + 2, ey - 1, 3, 3, EMERALD.darkened(0.30))
		_r(img, ex + 2, ey, 3, 2, EMERALD)
		_p(img, ex + 3, ey, Color("#0c2b22"))
		_p(img, ex + 2, ey - 1, Color.WHITE)
		_r(img, ex + 1, ey + 2, 5, 1, SKIN[2])
	_r(img, 39, 40 + b, 1, 1, SKIN[2])
	_r(img, 37, 41 + b, 3, 1, SKIN[1])
	var open: int = [0, 1, 2, 1, 0, 2][f % 6] if talking else 0
	_r(img, 35, 45 + b, 6, 1, Color("#a8505c"))
	_r(img, 36, 44 + b, 1, 1, Color("#c9707a"))
	_r(img, 39, 44 + b, 1, 1, Color("#c9707a"))
	if open > 0:
		_r(img, 36, 46 + b, 4, open, Color("#4a1a28"))
	_r(img, 36, 46 + b + open, 4, 1, Color("#d07f84"))

	# Ribete de plata de la capucha
	for k: int in range(64):
		var a: float = -3.75 + 4.36 * float(k) / 63.0
		var p := Vector2(37.5 + cos(a) * 17.4, 33.0 + float(b) + sin(a) * 22.4)
		if p.y < 60.0:
			_r(img, int(p.x), int(p.y), 2, 2, SILVER[3 if k < 36 else 2] if k % 5 != 0 else EMERALD.darkened(0.2))
	# Broche
	_ball(img, 37.5, float(61 + b), 5.0, 5.0, SILVER, 1.1)
	_ball(img, 37.5, float(61 + b), 2.8, 2.8, [MANTLE[3], EMERALD, Color("#d8ffe6")], 1.1)

	# Vela
	var flick: int = [0, 1, 0, -1, 0, 1, 1, 0][f % 8]
	_r(img, 6, 56, 9, 16, CREAM)
	_r(img, 12, 56, 3, 16, CREAM_D)
	_r(img, 6, 55, 9, 1, Color("#fffbe6"))
	_r(img, 7, 57, 2, 6, Color("#fffbe6"))
	_r(img, 10, 52, 1, 4, WOOD_D)
	_ball(img, 10.0 + 0.4 * float(flick), 47.0, 3.4, 5.6, [Color("#ff9d3b"), Color("#ffb84a")], 1.0)
	_ball(img, 10.0, 49.0, 2.0, 3.4, [Color("#ffe6a6"), Color("#fffbe6")], 1.2)
	_r(img, 10 + flick, 40, 1, 3, Color("#ffb84a"))
	return img


# --- Bazar ------------------------------------------------------------------

static func _stall() -> Image:
	var img: Image = _img(68, 52)
	# Postes
	_r(img, 5, 12, 3, 36, WOOD)
	_r(img, 60, 12, 3, 36, WOOD)
	_r(img, 5, 12, 1, 36, WOOD_L)
	_r(img, 60, 12, 1, 36, WOOD_L)
	# Trastienda con estantes
	_r(img, 8, 16, 52, 18, Color("#241a26"))
	_r(img, 8, 25, 52, 1, WOOD)
	var goods: Array[Color] = [Color("#62e08a"), VIOLET, BRASS_L, CYAN, RED, CREAM, Color("#62e08a"), BRASS]
	for i: int in range(8):
		var gx: int = 11 + i * 6
		var gh: int = 3 + (i * 5) % 3
		_r(img, gx, 25 - gh, 3, gh, goods[i])
		_p(img, gx, 25 - gh, goods[i].lightened(0.5))
	# Mostrador
	_r(img, 3, 33, 62, 3, WOOD_L)
	_r(img, 3, 36, 62, 13, WOOD)
	for i: int in range(7):
		_r(img, 3 + i * 9, 36, 1, 13, WOOD_D)
	_r(img, 3, 47, 62, 2, WOOD_D)
	_r(img, 28, 39, 11, 7, BRASS_D)
	_r(img, 29, 40, 9, 5, BRASS)
	_r(img, 33, 41, 1, 3, INK)
	# Mercancía: balanza, cráneo, engranaje y poción
	_r(img, 12, 26, 1, 7, BRASS)
	_r(img, 8, 26, 9, 1, BRASS_L)
	_r(img, 7, 29, 3, 1, BRASS)
	_r(img, 15, 28, 3, 1, BRASS)
	_e(img, 24.0, 30.0, 3.0, 2.8, CREAM)
	_r(img, 23, 32, 3, 1, CREAM_D)
	_p(img, 23, 30, INK)
	_p(img, 25, 30, INK)
	_e(img, 43.0, 30.0, 3.0, 3.0, IRON_L)
	_p(img, 43, 30, INK)
	_e(img, 52.0, 31.0, 2.6, 2.2, RED)
	_r(img, 51, 27, 2, 2, CREAM)
	# Toldo a rayas con faldón festoneado
	for x: int in range(2, 66):
		var stripe: bool = ((x - 2) / 8) % 2 == 0
		var c: Color = VIOLET if stripe else CREAM
		var d: Color = VIOLET_D if stripe else CREAM_D
		var top: int = 6 - int(3.0 * sin(PI * float(x - 2) / 63.0))
		_r(img, x, top, 1, 15 - top, c)
		_r(img, x, 12, 1, 1, d)
		var lx: int = (x - 2) % 8
		_r(img, x, 15, 1, 3 if lx > 0 and lx < 7 else 1, d)
	_r(img, 2, 14, 64, 1, BRASS)
	_r(img, 33, 1, 3, 3, BRASS_L)
	return _done(img)


static func _crates() -> Image:
	var img: Image = _img(28, 28)
	_crate(img, 1, 13, 14)
	_crate(img, 14, 15, 12)
	_crate(img, 6, 2, 12)
	_r(img, 17, 12, 5, 3, Color("#62e08a"))
	_p(img, 18, 12, INK)
	_p(img, 20, 12, INK)
	return _done(img)


static func _crate(img: Image, x: int, y: int, s: int) -> void:
	_r(img, x, y, s, s, WOOD)
	_r(img, x, y, s, 3, WOOD_L)
	_l(img, x + 1, y + s - 2, x + s - 2, y + 4, WOOD_D)
	_r(img, x, y + 3, s, 1, WOOD_D)
	_r(img, x, y + s - 1, s, 1, WOOD_D)
	_r(img, x + s - 1, y, 1, s, WOOD_D)
	_p(img, x + 1, y + 1, BRASS_L)
	_p(img, x + s - 2, y + 1, BRASS_L)


static func _barrel() -> Image:
	var img: Image = _img(16, 20)
	_e(img, 7.5, 10.0, 6.4, 8.6, WOOD)
	_r(img, 5, 3, 2, 15, WOOD_L)
	_r(img, 10, 3, 1, 15, WOOD_D)
	_r(img, 2, 6, 12, 1, IRON_L)
	_r(img, 2, 14, 12, 1, IRON)
	_e(img, 7.5, 3.5, 5.0, 2.0, Color("#2b1c14"))
	_e(img, 7.5, 3.5, 3.6, 1.2, Color("#3fae8e"))
	return _done(img)


static func _lamp(f: int) -> Image:
	var img: Image = _img(16, 40)
	_r(img, 7, 14, 2, 22, IRON)
	_r(img, 7, 14, 1, 22, IRON_L)
	_r(img, 5, 35, 6, 2, IRON_D)
	_r(img, 4, 37, 8, 1, IRON)
	_r(img, 6, 22, 4, 1, BRASS)
	_r(img, 4, 13, 8, 1, BRASS)
	_r(img, 4, 5, 8, 8, BRASS_D)
	var lit: Color = Color("#ffd27a") if f % 2 == 0 else Color("#ffe6a6")
	_r(img, 5, 6, 6, 7, lit)
	_r(img, 7, 7 + f % 2, 2, 4, Color("#fffbe6"))
	_r(img, 3, 4, 10, 1, BRASS)
	_r(img, 5, 2, 6, 2, BRASS_D)
	_r(img, 7, 1, 2, 1, BRASS_L)
	return _done(img)


static func _banner(main: Color, dark: Color, fist: bool) -> Image:
	var img: Image = _img(22, 40)
	_r(img, 10, 3, 2, 34, WOOD)
	_r(img, 7, 37, 8, 1, IRON)
	_r(img, 3, 4, 16, 1, BRASS)
	_r(img, 10, 1, 2, 2, BRASS_L)
	_r(img, 4, 5, 14, 20, main)
	_r(img, 15, 5, 3, 20, dark)
	for i: int in range(7):
		_r(img, 4 + i, 25, 1, 6 - i, main if i < 6 else dark)
		_r(img, 17 - i, 25, 1, 6 - i, dark)
	_r(img, 4, 7, 14, 1, BRASS)
	if fist:
		_r(img, 8, 12, 6, 5, CREAM)
		_r(img, 9, 17, 4, 4, CREAM_D)
		_r(img, 10, 12, 1, 3, dark)
		_r(img, 12, 12, 1, 3, dark)
	else:
		_l(img, 11, 11, 7, 16, CYAN)
		_l(img, 7, 16, 11, 21, CYAN)
		_l(img, 11, 21, 15, 16, CYAN)
		_l(img, 15, 16, 11, 11, CYAN)
		_r(img, 10, 15, 3, 3, BRASS_L)
	return _done(img)


static func _rug() -> Image:
	var img: Image = _img(112, 64)
	_r(img, 2, 2, 108, 60, VIOLET_D.darkened(0.25))
	_r(img, 4, 4, 104, 56, BRASS_D)
	_r(img, 6, 6, 100, 52, Color("#3c2350"))
	for x: int in range(8, 104, 6):
		_r(img, x, 9, 3, 1, VIOLET)
		_r(img, x, 54, 3, 1, VIOLET)
	for r: int in [24, 18, 10]:
		var c: Color = {24: BRASS_D, 18: Color("#5b2f63"), 10: Color("#2c6b70")}[r]
		for dy: int in range(-r, r + 1):
			var w: int = int(float(r - absi(dy)) * 1.6)
			_r(img, 56 - w, 32 + dy, w * 2 + 1, 1, c)
	for x: int in range(2, 110, 3):
		_p(img, x, 1, CREAM_D)
		_p(img, x, 62, CREAM_D)
	# Desgaste
	for i: int in range(140):
		var h: int = PixelArtFactory._hash2(i, 7, 311)
		_p(img, 6 + h % 100, 6 + (h / 101) % 52, Color("#2a1938"))
	return img


# --- Patio de armas ----------------------------------------------------------

static func _ring() -> Image:
	var img: Image = _img(144, 104)
	var sand: Color = Color("#6d5a40")
	_e(img, 72.0, 52.0, 71.0, 51.0, Color("#2a2320"))
	_e(img, 72.0, 52.0, 69.0, 49.0, BRASS_D)
	_e(img, 72.0, 52.0, 67.0, 47.0, Color("#4e4232"))
	_e(img, 72.0, 51.0, 65.0, 45.0, sand)
	for i: int in range(900):
		var h: int = PixelArtFactory._hash2(i, 3, 911)
		var x: int = h % 144
		var y: int = (h / 145) % 104
		var dx: float = (float(x) - 72.0) / 63.0
		var dy: float = (float(y) - 52.0) / 43.0
		if dx * dx + dy * dy < 1.0:
			_p(img, x, y, sand.lightened(0.10) if i % 2 == 0 else sand.darkened(0.16))
	# Siete marcas: una por atributo
	var marks: Array[Color] = [Color("#e0d8c8"), Color("#9ce8b4"), Color("#ff7a85"), Color("#74c7ff"), Color("#fff3a8"), Color("#b46bff"), Color("#42f5e6")]
	for k: int in range(7):
		var a: float = -PI * 0.5 + TAU * float(k) / 7.0
		var mx: int = 72 + int(round(cos(a) * 54.0))
		var my: int = 52 + int(round(sin(a) * 37.0))
		_r(img, mx - 3, my - 2, 7, 5, sand.darkened(0.45))
		_r(img, mx - 1, my - 1, 3, 3, marks[k].darkened(0.15))
	return img


static func _orrery(f: int) -> Image:
	var img: Image = _img(38, 46)
	# Pedestal
	_r(img, 9, 40, 20, 4, IRON)
	_r(img, 9, 40, 20, 1, IRON_L)
	_r(img, 12, 36, 14, 4, IRON_D)
	_r(img, 12, 36, 14, 1, BRASS)
	_r(img, 17, 30, 4, 6, BRASS_D)
	_r(img, 17, 30, 1, 6, BRASS_L)
	# Aros: el interior gira cambiando su anchura aparente
	var c := Vector2(18.5, 17.0)
	for i: int in range(96):
		var a: float = TAU * float(i) / 96.0
		_p(img, int(round(c.x + cos(a) * 15.0)), int(round(c.y + sin(a) * 15.0)), BRASS_L if i % 12 < 2 else BRASS)
	var w: float = 13.0 * cos(PI * float(f) / 6.0)
	for i: int in range(72):
		var a: float = TAU * float(i) / 72.0
		_p(img, int(round(c.x + cos(a) * w)), int(round(c.y + sin(a) * 12.0)), IRON_L)
		_p(img, int(round(c.x + cos(a) * 12.0)), int(round(c.y + sin(a) * 4.0)), BRASS_D)
	_e(img, c.x, c.y, 3.4, 3.4, CYAN_D)
	_e(img, c.x, c.y, 2.3, 2.3, CYAN)
	_p(img, 18, 16, Color.WHITE)
	var pa: float = TAU * float(f) / 6.0
	_r(img, int(c.x + cos(pa) * 12.0) - 1, int(c.y + sin(pa) * 4.0) - 1, 3, 3, RED)
	_r(img, int(c.x - cos(pa) * 12.0) - 1, int(c.y - sin(pa) * 4.0) - 1, 2, 2, Color("#fff3a8"))
	return _done(img)


static func _dummy() -> Image:
	var img: Image = _img(26, 34)
	_r(img, 12, 20, 3, 11, WOOD)
	_r(img, 7, 30, 12, 2, WOOD_D)
	_r(img, 2, 13, 22, 3, WOOD)
	_r(img, 2, 13, 22, 1, WOOD_L)
	_e(img, 13.0, 17.0, 5.6, 6.6, Color("#b08d52"))
	_e(img, 12.0, 15.0, 3.0, 3.6, Color("#cdaa69"))
	_r(img, 8, 20, 11, 1, WOOD_D)
	_e(img, 13.0, 16.5, 3.0, 3.0, RED)
	_e(img, 13.0, 16.5, 1.5, 1.5, CREAM)
	# Cabeza: yelmo abollado con un ojo de bobina
	_e(img, 13.0, 6.5, 4.6, 4.8, IRON)
	_r(img, 9, 3, 3, 4, IRON_L)
	_r(img, 9, 7, 9, 2, INK)
	_p(img, 14, 7, CYAN)
	_p(img, 15, 7, CYAN_D)
	_l(img, 17, 11, 21, 6, IRON_L)
	return _done(img)


static func _weapon_rack() -> Image:
	var img: Image = _img(38, 32)
	_r(img, 2, 10, 2, 20, WOOD)
	_r(img, 34, 10, 2, 20, WOOD)
	_r(img, 2, 14, 34, 2, WOOD_L)
	_r(img, 2, 25, 34, 2, WOOD)
	# Espada, hacha, lanza y maza
	_r(img, 7, 3, 2, 17, IRON_L)
	_r(img, 5, 20, 6, 1, BRASS)
	_r(img, 7, 21, 2, 5, WOOD_D)
	_r(img, 15, 5, 1, 22, WOOD_L)
	_e(img, 17.0, 8.0, 3.2, 3.6, IRON)
	_r(img, 19, 5, 1, 7, IRON_L)
	_r(img, 24, 4, 1, 23, WOOD_L)
	_r(img, 23, 2, 3, 4, CYAN)
	_p(img, 24, 1, Color.WHITE)
	_r(img, 30, 9, 1, 18, WOOD_L)
	_e(img, 30.0, 7.0, 3.0, 3.0, BRASS)
	_p(img, 30, 3, BRASS_L)
	_p(img, 34, 7, BRASS_L)
	return _done(img)


static func _anvil() -> Image:
	var img: Image = _img(24, 20)
	_r(img, 6, 13, 12, 5, WOOD)
	_r(img, 6, 13, 12, 1, WOOD_L)
	_r(img, 9, 9, 6, 4, IRON_D)
	_r(img, 4, 5, 15, 4, IRON)
	_r(img, 1, 5, 4, 2, IRON)
	_r(img, 1, 4, 18, 1, IRON_L)
	_r(img, 8, 2, 8, 2, Color("#ff9d3b"))
	_r(img, 10, 2, 3, 1, Color("#fff1a8"))
	return _done(img)
