class_name SlotMachineArt
extends RefCounted
## Pixel art de la tragaperras de Bibb: el mueble del bazar, el frontal del panel y los símbolos.

const SPRITES: Array[String] = ["slot_machine"]
const FRAMES: int = 12
const SYMBOL: int = 24
## Frontal del panel. Las ventanas y el visor los rellena SlotMachinePanel encima.
const FRONT := Vector2i(244, 186)
const WINDOW := Vector2i(54, 84)
const WINDOWS: Array[Vector2i] = [Vector2i(20, 38), Vector2i(82, 38), Vector2i(144, 38)]
const DISPLAY := Rect2i(20, 130, 178, 18)
const MARQUEE := Rect2i(30, 8, 158, 17)
const LEVER := Vector2i(219, 92)

const INK := Color("#14121d")
const VIOLET: Array[Color] = [Color("#2f1a52"), Color("#4a2a78"), Color("#6d3fa8"), Color("#9a66da")]
const BRASS: Array[Color] = [Color("#6b4a1b"), Color("#c2923a"), Color("#f4d069"), Color("#fff3b8")]
const WOOD: Array[Color] = [Color("#3d2618"), Color("#6b4428"), Color("#966339")]
const CREAM := Color("#ecdfc0")
const PAPER := Color("#d9cba8")
const RED: Array[Color] = [Color("#651b2d"), Color("#c23a4a"), Color("#ff8a8a")]
const BULBS: Array[Color] = [Color("#ffe58a"), Color("#8a5a2a")]

static var _cache: Dictionary = {}


static func has_sprite(id: String) -> bool:
	return SPRITES.has(id)


static func build_animation(_id: String, _anim: String = "idle") -> Array[Image]:
	var out: Array[Image] = []
	for f: int in range(FRAMES):
		out.append(_machine(f))
	return out


## `sym`: uno de SlotMachine.ART. Aquí no se nombra a SlotMachine: las pruebas cargan el arte antes
## que los autoloads, y esa clase usa GameState.
static func symbol(sym: String) -> Texture2D:
	var key: String = "sym:" + sym
	if not _cache.has(key):
		_cache[key] = ImageTexture.create_from_image(_symbol(sym))
	return _cache[key] as Texture2D


static func front() -> Texture2D:
	if not _cache.has("front"):
		_cache["front"] = ImageTexture.create_from_image(_front())
	return _cache["front"] as Texture2D


# --- Mueble del bazar (32x48, con la palanca a la derecha) ---------------------------

static func _machine(f: int) -> Image:
	var img: Image = PixelBrush.canvas(32, 48)
	# Toldillo a rayas, como el del puesto
	for x: int in range(3, 25):
		var c: Color = VIOLET[2] if ((x - 3) / 4) % 2 == 0 else CREAM
		PixelBrush.rect(img, x, 7, 1, 5, c)
		PixelBrush.px(img, x, 11, c.darkened(0.3))
	PixelBrush.rect(img, 3, 6, 22, 1, BRASS[2])
	# Bolsa del remate
	PixelBrush.blob(img, 14.0, 4.0, 3.6, 3.0, PixelBrush.ramp(VIOLET[2]))
	PixelBrush.rect(img, 13, 0, 2, 1, BRASS[2])
	# Cuerpo
	PixelBrush.rect(img, 4, 12, 20, 28, VIOLET[1])
	PixelBrush.rect(img, 4, 12, 2, 28, VIOLET[2])
	PixelBrush.rect(img, 22, 12, 2, 28, VIOLET[0])
	# Bombillas que corren por el marco
	for i: int in range(6):
		PixelBrush.rect(img, 5 + i * 3, 13, 2, 1, BULBS[0] if (i + f / 2) % 3 == 0 else BULBS[1])
	# Rodillos: quietos casi siempre, con un tirón de vez en cuando
	PixelBrush.rect(img, 6, 15, 16, 10, BRASS[1])
	PixelBrush.rect(img, 6, 24, 16, 1, BRASS[0])
	var tints: Array[Color] = [Color("#62e08a"), Color("#a3b1bf"), Color("#9a66da"), Color("#4af0e2")]
	for r: int in range(3):
		var x: int = 7 + r * 5
		PixelBrush.rect(img, x, 16, 4, 8, CREAM)
		PixelBrush.rect(img, x, 16, 4, 1, PAPER)
		PixelBrush.rect(img, x, 23, 4, 1, PAPER)
		var slip: int = (f - 8) if f >= 8 and r == 1 else 0
		PixelBrush.rect(img, x + 1, 18 + slip % 3, 2, 3, tints[(r + (1 if f >= 10 and r == 1 else 0)) % 4])
	# Visor, ranura y bandeja
	PixelBrush.rect(img, 7, 27, 14, 3, INK)
	PixelBrush.rect(img, 8, 28, 3 + (f % 6) * 2, 1, Color("#4af0e2"))
	PixelBrush.rect(img, 18, 32, 2, 3, INK)
	PixelBrush.px(img, 18, 33, BRASS[2] if f % 6 < 3 else BRASS[0])
	PixelBrush.rect(img, 7, 33, 9, 5, BRASS[0])
	PixelBrush.rect(img, 8, 34, 7, 3, INK)
	PixelBrush.px(img, 10, 36, BRASS[2])
	PixelBrush.px(img, 11, 36, BRASS[1])
	# Peana de madera
	PixelBrush.rect(img, 3, 40, 22, 5, WOOD[1])
	PixelBrush.rect(img, 3, 40, 22, 1, WOOD[2])
	PixelBrush.rect(img, 3, 44, 22, 1, WOOD[0])
	# Palanca
	PixelBrush.rect(img, 25, 25, 2, 4, BRASS[1])
	PixelBrush.rect(img, 27, 16, 1, 11, Color("#8d99aa"))
	PixelBrush.blob(img, 27.5, 14.5, 2.6, 2.6, [RED[0], RED[1], RED[1], RED[2]])
	PixelBrush.outline(img, INK)
	return img


# --- Frontal del panel ---------------------------------------------------------------

static func _front() -> Image:
	var img: Image = PixelBrush.canvas(FRONT.x, FRONT.y)
	var wide: int = 218 # el mueble; a la derecha queda la palanca
	# Toldillo a rayas con flecos
	for x: int in range(4, wide - 4):
		var stripe: Color = VIOLET[2] if ((x - 4) / 15) % 2 == 0 else CREAM
		PixelBrush.rect(img, x, 3, 1, 25, stripe)
		PixelBrush.rect(img, x, 3, 1, 2, stripe.lightened(0.2))
		var drop: int = 2 if (x - 4) % 15 > 2 and (x - 4) % 15 < 12 else 0
		PixelBrush.rect(img, x, 28, 1, 1 + drop, stripe.darkened(0.25))
	# Cuerpo
	PixelBrush.rect(img, 8, 31, wide - 16, 143, VIOLET[1])
	PixelBrush.rect(img, 8, 31, 3, 143, VIOLET[2])
	PixelBrush.rect(img, wide - 11, 31, 3, 143, VIOLET[0])
	for y: int in range(36, 172, 8): # remaches
		PixelBrush.rect(img, 13, y, 2, 2, BRASS[1])
		PixelBrush.rect(img, wide - 15, y, 2, 2, BRASS[0])
	# Rótulo
	_frame(img, MARQUEE.grow(3), BRASS)
	PixelBrush.rect(img, MARQUEE.position.x, MARQUEE.position.y, MARQUEE.size.x, MARQUEE.size.y, INK)
	# Ventanas
	for w: Vector2i in WINDOWS:
		_frame(img, Rect2i(w, WINDOW).grow(3), BRASS)
		PixelBrush.rect(img, w.x, w.y, WINDOW.x, WINDOW.y, CREAM)
	# Visor y bandeja
	_frame(img, DISPLAY.grow(2), BRASS)
	PixelBrush.rect(img, DISPLAY.position.x, DISPLAY.position.y, DISPLAY.size.x, DISPLAY.size.y, Color("#07131a"))
	_frame(img, Rect2i(56, 154, 106, 18), [WOOD[0], BRASS[0], BRASS[1], BRASS[2]])
	PixelBrush.rect(img, 59, 157, 100, 12, INK)
	PixelBrush.rect(img, 59, 166, 100, 3, Color("#2a2433"))
	# Peana
	PixelBrush.rect(img, 4, 174, wide - 8, 10, WOOD[1])
	PixelBrush.rect(img, 4, 174, wide - 8, 2, WOOD[2])
	PixelBrush.rect(img, 4, 182, wide - 8, 2, WOOD[0])
	for x: int in range(30, wide - 8, 40):
		PixelBrush.rect(img, x, 176, 1, 6, WOOD[0])
	# Eje de la palanca
	PixelBrush.rect(img, wide - 4, LEVER.y - 7, 14, 14, BRASS[0])
	PixelBrush.rect(img, wide - 4, LEVER.y - 6, 13, 5, BRASS[1])
	PixelBrush.rect(img, wide - 4, LEVER.y - 6, 13, 1, BRASS[2])
	PixelBrush.outline(img, INK)
	return img


static func _frame(img: Image, r: Rect2i, tones: Array[Color]) -> void:
	PixelBrush.rect(img, r.position.x, r.position.y, r.size.x, r.size.y, tones[1])
	PixelBrush.rect(img, r.position.x, r.position.y, r.size.x, 1, tones[2])
	PixelBrush.rect(img, r.position.x, r.position.y, 1, r.size.y, tones[2])
	PixelBrush.rect(img, r.position.x, r.end.y - 1, r.size.x, 1, tones[0])
	PixelBrush.rect(img, r.end.x - 1, r.position.y, 1, r.size.y, tones[0])


# --- Símbolos (24x24) ----------------------------------------------------------------

static func _symbol(sym: String) -> Image:
	var img: Image = PixelBrush.canvas(SYMBOL, SYMBOL)
	match sym:
		"flask":
			PixelBrush.blob(img, 12.0, 15.0, 7.0, 6.6, PixelBrush.ramp(Color("#3fbf6a")))
			PixelBrush.disc(img, 12.0, 10.4, 5.0, 1.4, Color("#a8f7bd"))
			PixelBrush.rect(img, 10, 4, 4, 6, Color("#bfe6dc"))
			PixelBrush.rect(img, 10, 4, 1, 6, Color("#f2fffb"))
			PixelBrush.rect(img, 9, 2, 6, 2, WOOD[2])
			PixelBrush.rect(img, 8, 13, 2, 3, Color("#e6ffee"))
			PixelBrush.rect(img, 13, 16, 2, 2, Color("#d8ffe2"))
		"screw":
			var iron: Array[Color] = [Color("#4f5868"), Color("#8d99aa"), Color("#c4d0dc"), Color("#f4fbff")]
			PixelBrush.rect(img, 10, 9, 5, 11, iron[1])
			PixelBrush.rect(img, 10, 9, 1, 11, iron[3])
			PixelBrush.rect(img, 14, 9, 1, 11, iron[0])
			for y: int in range(10, 20, 3):
				PixelBrush.line(img, Vector2(9, y + 1), Vector2(15, y), iron[0])
				PixelBrush.line(img, Vector2(9, y), Vector2(15, y - 1), iron[2])
			PixelBrush.rect(img, 11, 20, 3, 2, iron[0])
			PixelBrush.blob(img, 12.5, 6.0, 7.0, 3.8, iron)
			PixelBrush.rect(img, 9, 5, 7, 2, iron[0])
		"tooth":
			var bone: Array[Color] = [Color("#a8895e"), Color("#e2cfa4"), Color("#f7ecd0"), Color("#ffffff")]
			PixelBrush.blob(img, 12.0, 9.0, 7.6, 6.2, bone)
			PixelBrush.rect(img, 6, 11, 4, 8, bone[1])
			PixelBrush.rect(img, 7, 19, 2, 2, bone[1])
			PixelBrush.rect(img, 14, 11, 4, 8, bone[0])
			PixelBrush.rect(img, 15, 19, 2, 2, bone[0])
			PixelBrush.rect(img, 6, 11, 1, 7, bone[2])
			PixelBrush.rect(img, 10, 4, 4, 2, bone[0])
			PixelBrush.rect(img, 14, 8, 2, 3, Color("#6b4428")) # caries
		"eye":
			PixelBrush.blob(img, 12.0, 12.0, 9.4, 8.4, [Color("#c9a4b4"), Color("#f1e4e4"), Color("#ffffff"), Color("#ffffff")])
			PixelBrush.disc(img, 13.0, 12.0, 4.8, 4.8, Color("#5a2f94"))
			PixelBrush.disc(img, 13.0, 12.5, 3.6, 3.6, Color("#a865f0"))
			PixelBrush.disc(img, 13.0, 12.0, 2.0, 2.8, INK)
			PixelBrush.rect(img, 10, 9, 2, 2, Color("#ffffff"))
			PixelBrush.line(img, Vector2(4, 9), Vector2(7, 11), RED[1])
			PixelBrush.line(img, Vector2(4, 15), Vector2(7, 14), RED[1])
		"shard":
			# El mismo rombo tallado que marca el saldo
			for y: int in range(2, 22):
				var half: int = (y if y < 10 else (21 - y)) * 8 / 10 if y < 10 else (22 - y) * 8 / 12
				for x: int in range(12 - half, 12 + half + 1):
					var left: bool = x < 12
					var c: Color = Color("#8ff5dc") if left and y < 10 else (Color("#3fc9ac") if left else (Color("#5fe0c4") if y < 10 else Color("#1f8574")))
					PixelBrush.px(img, x, y, c)
			PixelBrush.line(img, Vector2(12, 3), Vector2(12, 20), Color("#d8fff4"))
			PixelBrush.rect(img, 8, 8, 2, 2, Color("#ffffff"))
		"bag":
			PixelBrush.blob(img, 12.0, 15.0, 9.0, 7.2, VIOLET)
			PixelBrush.rect(img, 9, 4, 6, 4, VIOLET[2])
			PixelBrush.rect(img, 7, 2, 3, 3, VIOLET[3])
			PixelBrush.rect(img, 11, 1, 3, 4, VIOLET[3])
			PixelBrush.rect(img, 15, 2, 3, 3, VIOLET[2])
			PixelBrush.rect(img, 7, 7, 10, 2, BRASS[2])
			PixelBrush.rect(img, 7, 8, 10, 1, BRASS[1])
			# Estrella dorada
			PixelBrush.rect(img, 11, 11, 2, 9, BRASS[2])
			PixelBrush.rect(img, 7, 14, 10, 2, BRASS[2])
			PixelBrush.rect(img, 9, 12, 6, 6, BRASS[2])
			PixelBrush.rect(img, 11, 14, 2, 2, BRASS[3])
		_: # Polilla: lo que sale de un bolsillo vacío
			var dust: Array[Color] = [Color("#5a4d48"), Color("#8c7b70"), Color("#b3a08e"), Color("#d3c3ae")]
			PixelBrush.blob(img, 7.0, 10.0, 5.6, 5.0, dust)
			PixelBrush.blob(img, 17.0, 10.0, 5.6, 5.0, dust, -0.2)
			PixelBrush.blob(img, 8.0, 16.0, 3.8, 3.6, dust, -0.2)
			PixelBrush.blob(img, 16.0, 16.0, 3.8, 3.6, dust, -0.3)
			PixelBrush.rect(img, 6, 9, 2, 2, dust[0])
			PixelBrush.rect(img, 16, 9, 2, 2, dust[0])
			PixelBrush.rect(img, 11, 7, 2, 12, Color("#3a302e"))
			PixelBrush.line(img, Vector2(11, 6), Vector2(8, 3), dust[0])
			PixelBrush.line(img, Vector2(12, 6), Vector2(15, 3), dust[0])
	PixelBrush.outline(img, INK)
	return img
