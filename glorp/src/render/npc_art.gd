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
const FRAMES: Dictionary = {"npc_merchant": 6, "npc_trainer": 6, "prop_lamp": 4, "prop_orrery": 6}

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


static func build_animation(sprite_id: String, _anim_name: String) -> Array[Image]:
	var out: Array[Image] = []
	for i: int in range(int(FRAMES.get(sprite_id, 1))):
		out.append(_draw(sprite_id, i))
	return out


static func _draw(sprite_id: String, f: int) -> Image:
	match sprite_id:
		"npc_merchant":
			return _merchant(f)
		"npc_trainer":
			return _trainer(f)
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

## Bibb Tresbolsas: escafandra de latón con tres ojos, chistera y una mochila que le dobla el tamaño.
static func _merchant(f: int) -> Image:
	var img: Image = _img(38, 38)
	var bob: int = [0, 0, 1, 1, 1, 0][f]
	var sway: int = [0, 1, 1, 0, -1, -1][f]
	var y: int = 2 + bob

	# Mochila con remiendos, frascos y alfombra enrollada
	_e(img, 11.0, float(y + 20), 9.0, 10.5, WOOD_D)
	_e(img, 11.0, float(y + 19), 8.0, 9.5, Color("#7a5230"))
	_e(img, 9.0, float(y + 16), 4.5, 5.0, Color("#946a3f"))
	_r(img, 5, y + 22, 5, 5, VIOLET_D)
	_r(img, 6, y + 23, 3, 3, VIOLET)
	_l(img, 3, y + 19, 18, y + 21, WOOD_D)
	_r(img, 10, y + 19, 3, 3, BRASS)
	_r(img, 3, y + 8, 13, 4, RED_D)
	_r(img, 3, y + 8, 13, 2, RED)
	_r(img, 5, y + 8, 1, 4, BRASS_L)
	_r(img, 13, y + 8, 1, 4, BRASS_L)
	# Frasco con un glorp vivo
	_r(img, 7, y + 2, 5, 6, Color("#2d6b58"))
	_r(img, 7, y + 4 + (f / 3) % 2, 5, 3, Color("#62e08a"))
	_p(img, 9, y + 5, INK)
	_r(img, 7, y + 1, 5, 1, WOOD_L)

	# Pértiga con farol
	_l(img, 15, y + 9, 5, y - 2, WOOD_L)
	_l(img, 5, y - 2, 2, y, WOOD_L)
	_p(img, 2 + mini(0, sway), y + 1, BRASS)
	_r(img, 1 + maxi(-1, mini(0, sway)), y + 2, 3, 4, BRASS_L if f % 2 == 0 else Color("#ffb64a"))

	# Túnica remendada
	_e(img, 24.0, float(y + 25), 7.5, 9.0, Color("#1d4a4d"))
	_r(img, 17, y + 25, 15, 9 - bob, Color("#1d4a4d"))
	_r(img, 19, y + 18, 9, 15 - bob, Color("#2b6a69"))
	_r(img, 23, y + 19, 2, 14 - bob, Color("#1d4a4d"))
	for bx: int in [0, 1, 2]:
		_p(img, 22, y + 21 + bx * 4, BRASS_L)
	_r(img, 17, 34, 15, 1, BRASS_D)
	_r(img, 18, y + 27, 13, 2, WOOD_D)
	_r(img, 27, y + 27, 3, 4, WOOD_L)
	# Botas
	_r(img, 19, 35, 4, 2, WOOD_D)
	_r(img, 26, 35, 4, 2, WOOD_D)

	# Tentáculos: uno sostiene una esquirla flotante, el otro cuenta monedas
	var skin: Color = Color("#c479a8")
	var skin_l: Color = Color("#eba6cc")
	_l(img, 29, y + 20, 33, y + 22, skin)
	_l(img, 29, y + 21, 33, y + 23, skin)
	_l(img, 33, y + 22, 34, y + 19, skin_l)
	_l(img, 34, y + 22, 35, y + 19, skin)
	var sy: int = y + 12 - (1 if f in [2, 3] else 0)
	_p(img, 34, sy, Color.WHITE)
	_r(img, 33, sy + 1, 3, 2, CYAN)
	_p(img, 34, sy + 3, CYAN_D)
	_l(img, 19, y + 21, 17, y + 24, skin)
	_l(img, 20, y + 21, 18, y + 25, skin_l)

	# Escafandra
	_r(img, 19, y + 16, 11, 3, BRASS_D)
	_r(img, 20, y + 16, 9, 1, BRASS_L)
	_e(img, 24.5, float(y + 10), 6.6, 6.4, BRASS)
	_e(img, 23.0, float(y + 8), 3.6, 3.2, BRASS_L)
	_e(img, 26.0, float(y + 10), 4.6, 4.4, BRASS_D)
	_e(img, 26.0, float(y + 10), 3.7, 3.6, Color("#0d2430"))
	var blink: bool = f == 4
	var look: int = 1 if f in [1, 2] else 0
	for eye: Vector2i in [Vector2i(24, 9), Vector2i(27, 8), Vector2i(26, 12)]:
		if blink:
			_p(img, eye.x + look, y + eye.y, CYAN_D)
		else:
			_p(img, eye.x + look, y + eye.y, Color("#d8fff6"))
			_p(img, eye.x + look, y + eye.y + 1, CYAN)
	_r(img, 18, y + 10, 1, 3, BRASS_L)

	# Chistera torcida
	_r(img, 18, y + 4, 13, 1, Color("#2a2438"))
	_r(img, 21, y - 2, 8, 6, Color("#383049"))
	_r(img, 21, y - 2, 2, 6, Color("#4c4263"))
	_r(img, 21, y + 2, 8, 1, VIOLET)
	_p(img, 27, y + 1, BRASS_L)
	return _done(img)


## Orvelia: máscara de latón sin rostro, astrolabio por aureola y guanteletes que flotan solos.
static func _trainer(f: int) -> Image:
	var img: Image = _img(38, 40)
	var bob: int = [0, 1, 1, 1, 0, 0][f]
	var y: int = 2 + bob
	var cx: int = 19

	# Aureola-astrolabio
	for i: int in range(40):
		var a: float = TAU * float(i) / 40.0
		var px: int = cx + int(round(cos(a) * 9.0))
		var py: int = y + 9 + int(round(sin(a) * 9.0))
		_p(img, px, py, BRASS_L if i % 10 == 0 else BRASS)
	for k: int in range(3):
		var a2: float = TAU * (float(k) / 3.0 + float(f) / 18.0)
		_r(img, cx + int(round(cos(a2) * 9.0)) - 1, y + 9 + int(round(sin(a2) * 9.0)) - 1, 2, 2, [CYAN, Color("#fff3a8"), VIOLET][k])

	# Túnica en campana
	for row: int in range(19):
		var half: int = 4 + int(float(row) * 0.27)
		var ry: int = y + 18 + row
		if ry > 37:
			break
		_r(img, cx - half, ry, half * 2 + 1, 1, RED_D)
		_r(img, cx - half + 1, ry, half, 1, RED)
		_r(img, cx - 1, ry, 3, 1, CREAM if row % 5 != 4 else BRASS)
	_r(img, cx - 9, 37, 19, 1, BRASS)
	# Hombreras y gorguera victoriana
	_e(img, float(cx - 6), float(y + 19), 3.2, 2.6, IRON)
	_e(img, float(cx + 6), float(y + 19), 3.2, 2.6, IRON)
	_r(img, cx - 8, y + 17, 3, 1, IRON_L)
	_r(img, cx + 5, y + 17, 3, 1, IRON_L)
	_r(img, cx - 4, y + 16, 9, 2, CREAM)
	for i: int in range(5):
		_p(img, cx - 4 + i * 2, y + 17, CREAM_D)
	# Cinturón con engranaje
	_r(img, cx - 5, y + 25, 11, 2, WOOD_D)
	_r(img, cx - 1, y + 24, 3, 4, BRASS_L)
	_p(img, cx, y + 25, CYAN)

	# Capucha y máscara lisa con una sola ranura de luz
	_e(img, float(cx), float(y + 9), 5.6, 7.0, RED_D)
	_e(img, float(cx), float(y + 10), 4.0, 5.6, BRASS)
	_r(img, cx - 3, y + 7, 2, 5, BRASS_L)
	_r(img, cx, y + 5, 1, 10, INK)
	var glow: Color = [CYAN, Color("#a8fff6"), Color.WHITE, Color("#a8fff6"), CYAN, CYAN_D][f]
	_r(img, cx, y + 7, 1, 6, glow)
	_p(img, cx - 2, y + 13, BRASS_D)
	_p(img, cx + 2, y + 13, BRASS_D)
	_r(img, cx - 1, y + 1, 3, 2, BRASS_L)

	# Guanteletes flotantes, en contrafase
	_gauntlet(img, 4, y + 19 + [0, 0, -1, -2, -1, 0][f], false)
	_gauntlet(img, 30, y + 17 + [-2, -1, 0, 0, 0, -1][f], true)
	return _done(img)


static func _gauntlet(img: Image, x: int, y: int, open_hand: bool) -> void:
	_r(img, x, y + 4, 5, 3, IRON)
	_r(img, x, y + 7, 5, 1, BRASS)
	_r(img, x, y + 1, 5, 3, IRON_L)
	if open_hand:
		_p(img, x, y, IRON_L)
		_p(img, x + 2, y - 1, IRON_L)
		_p(img, x + 2, y, IRON_L)
		_p(img, x + 4, y, IRON_L)
	else:
		_r(img, x + 1, y, 4, 1, IRON)
	_p(img, x + 2, y + 9, CYAN)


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
