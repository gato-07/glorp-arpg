class_name MealArt
extends RefCounted
## Iconos de la cocina de Moraga: 17 ingredientes (24×24) y 18 platos servidos (32×32).
## Siluetas claras con luz arriba-izquierda y contorno INK para que los platos también se lean a 16×16.

const ING_SIZE: int = 24
const DISH_SIZE: int = 32
const INK: Color = Color("#14121d")

const INGREDIENT_IDS: Array[String] = [
	"ing_meat", "ing_mushroom", "ing_root", "ing_herb", "ing_fish",
	"ing_egg", "ing_chili", "ing_salt", "ing_onion", "ing_noodles",
	"ing_cheese", "ing_honey", "ing_eel", "ing_glorp",
	"ing_beans", "ing_sunflower", "ing_teriyaki",
]
const DISH_IDS: Array[String] = [
	"dish_stew", "dish_soup", "dish_skewer", "dish_pie", "dish_omelette",
	"dish_steak", "dish_broth", "dish_mourning", "dish_ramen", "dish_fondue",
	"dish_glazed", "dish_eel", "dish_feast", "dish_house",
	"dish_beans", "dish_potage", "dish_sunflower", "dish_scramble",
]

# Rampas compartidas (sombra, medio, luz, brillo)
const MEAT: Array[Color] = [Color("#541724"), Color("#992938"), Color("#d45258"), Color("#f5a69c")]
const ROAST: Array[Color] = [Color("#421c12"), Color("#7d3820"), Color("#b85d35"), Color("#e89b5c")]
const BONE: Array[Color] = [Color("#8c7c66"), Color("#cfc1a5"), Color("#efe6cf"), Color("#fffdf5")]
const HERB: Array[Color] = [Color("#1c4a2b"), Color("#398544"), Color("#6bc45e"), Color("#c3f29b")]
const ROOT: Array[Color] = [Color("#522652"), Color("#8f427d"), Color("#c973a6"), Color("#f2c8d8")]
const TURNIP: Array[Color] = [Color("#8a745c"), Color("#c9b393"), Color("#ebe0c5"), Color("#fffaf0")]
const FISH: Array[Color] = [Color("#1a425c"), Color("#2c7494"), Color("#56b3c7"), Color("#b8f0f5")]
const EGG: Array[Color] = [Color("#8c745c"), Color("#ccba9b"), Color("#f2e8d0"), Color("#ffffff")]
const YOLK: Array[Color] = [Color("#a34e14"), Color("#e88c1e"), Color("#ffc940"), Color("#fff5ad")]
const CHILI: Array[Color] = [Color("#631018"), Color("#bf2224"), Color("#f04d30"), Color("#ffa866")]
const MOON: Array[Color] = [Color("#465d82"), Color("#84a7cf"), Color("#c7e2f7"), Color("#f5fbff")]
const ONION: Array[Color] = [Color("#361547"), Color("#69297d"), Color("#9c4cb0"), Color("#dda3e8")]
const COPPER: Array[Color] = [Color("#612918"), Color("#b0522b"), Color("#e38546"), Color("#ffd094")]
const VOLT: Array[Color] = [Color("#126b7a"), Color("#29c4d9"), Color("#78f7ff"), Color("#ebffff")]
const CHEESE: Array[Color] = [Color("#8c4d14"), Color("#d98b1e"), Color("#fad044"), Color("#fff5a8")]
const HONEY: Array[Color] = [Color("#7a370e"), Color("#c76916"), Color("#f5a627"), Color("#ffe885")]
const EEL: Array[Color] = [Color("#1b2238"), Color("#334469"), Color("#5875a3"), Color("#9cc0e8")]
const GLORP: Array[Color] = [Color("#146342"), Color("#2bc472"), Color("#70f5a3"), Color("#dcffea")]
const CRUST: Array[Color] = [Color("#6e3b18"), Color("#b36a2c"), Color("#e3a04b"), Color("#f7d588")]
const CERAMIC: Array[Color] = [Color("#767e8f"), Color("#aeb6c7"), Color("#dde3ed"), Color("#ffffff")]
const BOWL_DARK: Array[Color] = [Color("#1d202b"), Color("#33384a"), Color("#525a73"), Color("#808aa6")]
const BOWL_RED: Array[Color] = [Color("#47131d"), Color("#82222f"), Color("#b83944"), Color("#e37676")]
const WOOD: Array[Color] = [Color("#3d2516"), Color("#6e4527"), Color("#9e683b"), Color("#cca066")]
const STEEL: Array[Color] = [Color("#3c4554"), Color("#6f7d91"), Color("#a8b7c9"), Color("#e6f0f7")]
const BRASS: Array[Color] = [Color("#6b4a1b"), Color("#bd8c33"), Color("#f0c859"), Color("#fff4b3")]
const SAUCE: Array[Color] = [Color("#2b100c"), Color("#5e2412"), Color("#9c4518"), Color("#f2a24a")]
const KELP: Array[Color] = [Color("#0f3b33"), Color("#1d6650"), Color("#349470"), Color("#7fd6a2")]
const STEAM: Color = Color("#e3edf5")


static func has_icon(id: String) -> bool:
	return INGREDIENT_IDS.has(id) or DISH_IDS.has(id)


static func build_icon(id: String) -> Image:
	if INGREDIENT_IDS.has(id):
		return _build_ingredient(id)
	if DISH_IDS.has(id):
		return _build_dish(id)
	# Id desconocido: devuelve un icono neutro seguro sin fallar.
	var s: int = ING_SIZE if id.begins_with("ing_") else DISH_SIZE
	var img: Image = PixelBrush.canvas(s, s)
	var c: float = float(s) * 0.5
	PixelBrush.blob(img, c, c + 1.0, float(s) * 0.34, float(s) * 0.24, CERAMIC)
	PixelBrush.outline(img, INK)
	return img


# --- Helpers de dibujo -------------------------------------------------------

static func _p(img: Image, x: int, y: int, c: Color) -> void:
	PixelBrush.px(img, x, y, c)


static func _r(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	PixelBrush.rect(img, x, y, w, h, c)


static func _l(img: Image, x0: int, y0: int, x1: int, y1: int, c: Color, thick: int = 1) -> void:
	PixelBrush.line(img, Vector2(float(x0), float(y0)), Vector2(float(x1), float(y1)), c, thick)


static func _blend(img: Image, x: int, y: int, c: Color) -> void:
	if x < 0 or y < 0 or x >= img.get_width() or y >= img.get_height():
		return
	var dst: Color = img.get_pixel(x, y)
	if dst.a <= 0.01:
		img.set_pixel(x, y, c)
	else:
		var a: float = c.a + dst.a * (1.0 - c.a)
		var rgb: Color = dst.lerp(c, c.a)
		img.set_pixel(x, y, Color(rgb.r, rgb.g, rgb.b, a))


static func _done(img: Image) -> Image:
	PixelBrush.outline(img, INK)
	return img


## Plato cerámico redondo en 3/4 (32×32).
static func _plate(img: Image, cy: float, ramp: Array[Color] = CERAMIC, rim: Color = Color.TRANSPARENT) -> void:
	PixelBrush.disc(img, 15.5, cy + 2.0, 13.0, 6.8, ramp[0])
	PixelBrush.disc(img, 15.5, cy + 0.6, 13.4, 7.0, ramp[2])
	PixelBrush.disc(img, 15.5, cy, 12.6, 6.2, ramp[3])
	PixelBrush.disc(img, 15.5, cy + 0.5, 10.6, 4.9, ramp[1])
	PixelBrush.disc(img, 15.5, cy + 0.8, 9.6, 4.3, ramp[2])
	if rim.a > 0.0:
		for i: int in range(48):
			var a: float = TAU * float(i) / 48.0
			_p(img, roundi(15.5 + cos(a) * 11.8), roundi(cy + 0.3 + sin(a) * 5.6), rim)


## Cuenco hondo en 3/4 (32×32) con caldo interior opcional.
static func _bowl(img: Image, cy: float, ramp: Array[Color], broth: Array[Color], trim: Color = Color.TRANSPARENT) -> void:
	# Pie y panza del cuenco
	PixelBrush.disc(img, 15.5, cy + 7.5, 6.8, 2.4, ramp[0])
	PixelBrush.blob(img, 15.5, cy + 2.5, 12.4, 7.4, ramp, -0.05)
	# Borde superior del cuenco
	PixelBrush.disc(img, 15.5, cy - 1.5, 12.4, 5.2, ramp[2])
	PixelBrush.disc(img, 15.5, cy - 1.0, 11.4, 4.4, ramp[0])
	if trim.a > 0.0:
		for x: int in range(6, 26):
			var u: float = (float(x) - 15.5) / 12.0
			var yy: int = roundi(cy + 3.2 + 2.4 * sqrt(maxf(0.0, 1.0 - u * u)))
			_p(img, x, yy, trim)
	# Superficie líquida dentro del cuenco
	if not broth.is_empty():
		PixelBrush.disc(img, 15.5, cy - 0.6, 10.2, 3.8, broth[1])
		PixelBrush.disc(img, 14.5, cy - 1.0, 8.6, 2.8, broth[2])
		_r(img, 10, roundi(cy) - 2, 4, 1, broth[3])


## Tabla de madera en 3/4 (32×32) para asados y brochetas.
static func _board(img: Image, cy: float) -> void:
	# Mango derecho de la tabla
	_r(img, 25, roundi(cy) - 2, 4, 4, WOOD[1])
	_r(img, 25, roundi(cy) - 2, 4, 1, WOOD[2])
	_p(img, 27, roundi(cy) - 1, INK)
	# Cuerpo rectangular redondeado en 3/4
	_r(img, 3, roundi(cy) - 3, 23, 10, WOOD[0])
	_r(img, 3, roundi(cy) - 5, 23, 10, WOOD[1])
	_r(img, 4, roundi(cy) - 4, 21, 8, WOOD[2])
	_r(img, 4, roundi(cy) - 4, 21, 1, WOOD[3])
	_r(img, 5, roundi(cy), 19, 1, WOOD[1])


static func _steam_wisps(img: Image, pts: Array[Vector2i], tint: Color = STEAM) -> void:
	for pt: Vector2i in pts:
		_blend(img, pt.x, pt.y, Color(tint, 0.78))
		_blend(img, pt.x + 1, pt.y - 1, Color(tint, 0.62))
		_blend(img, pt.x, pt.y - 2, Color(tint, 0.45))


# --- 17 Ingredientes (24×24) -------------------------------------------------

static func _build_ingredient(id: String) -> Image:
	match id:
		"ing_meat":
			return _ing_meat()
		"ing_mushroom":
			return _ing_mushroom()
		"ing_root":
			return _ing_root()
		"ing_herb":
			return _ing_herb()
		"ing_fish":
			return _ing_fish()
		"ing_egg":
			return _ing_egg()
		"ing_chili":
			return _ing_chili()
		"ing_salt":
			return _ing_salt()
		"ing_onion":
			return _ing_onion()
		"ing_noodles":
			return _ing_noodles()
		"ing_cheese":
			return _ing_cheese()
		"ing_honey":
			return _ing_honey()
		"ing_eel":
			return _ing_eel()
		"ing_glorp":
			return _ing_glorp()
		"ing_beans":
			return _ing_beans()
		"ing_sunflower":
			return _ing_sunflower()
		"ing_teriyaki":
			return _ing_teriyaki()
	return _ing_meat()


## Carne de Algo: chuletón/pernil misterioso con hueso y vetas.
static func _ing_meat() -> Image:
	var img: Image = PixelBrush.canvas(ING_SIZE, ING_SIZE)
	# Hueso saliendo arriba-derecha y abajo-izquierda
	_l(img, 5, 18, 18, 6, BONE[1], 3)
	_l(img, 5, 17, 17, 6, BONE[2], 2)
	PixelBrush.blob(img, 18.5, 5.5, 2.4, 2.0, BONE)
	PixelBrush.blob(img, 19.5, 7.2, 2.0, 1.8, BONE)
	PixelBrush.blob(img, 4.5, 18.5, 2.2, 2.0, BONE)
	# Masa carnosa gruesa
	PixelBrush.blob(img, 11.5, 12.5, 7.6, 5.8, MEAT, 0.05)
	PixelBrush.blob(img, 10.0, 11.0, 5.4, 4.2, MEAT, 0.12)
	# Vetas de grasa y corte central
	_l(img, 8, 10, 13, 14, BONE[2], 1)
	_l(img, 10, 9, 15, 12, MEAT[3], 1)
	_r(img, 11, 12, 2, 2, BONE[3])
	_p(img, 12, 13, BONE[1])
	return _done(img)


## Seta con Párpado: sombrero moteado con un ojo entornado bien visible.
static func _ing_mushroom() -> Image:
	var img: Image = PixelBrush.canvas(ING_SIZE, ING_SIZE)
	# Tallo carnoso
	PixelBrush.blob(img, 12.0, 17.5, 4.2, 4.6, TURNIP, 0.05)
	_r(img, 10, 14, 4, 2, TURNIP[0])
	# Sombrero grande y ancho
	PixelBrush.blob(img, 12.0, 10.0, 9.2, 6.2, ROOT, 0.08)
	_r(img, 4, 13, 16, 2, ROOT[0])
	# Motas claras en los extremos del sombrero
	_r(img, 5, 8, 2, 2, TURNIP[2])
	_r(img, 17, 8, 2, 2, TURNIP[2])
	_p(img, 12, 5, TURNIP[2])
	# Ojo con párpado pesado en el frente del sombrero
	_r(img, 8, 9, 8, 4, INK)
	_r(img, 9, 10, 6, 3, Color("#f7f4e8"))
	_r(img, 11, 10, 3, 3, Color("#c96b28"))
	_r(img, 12, 10, 1, 3, INK)
	_p(img, 11, 10, Color.WHITE)
	# Párpado superior grueso (a medio cerrar)
	_r(img, 8, 8, 8, 2, ROOT[2])
	_r(img, 8, 10, 8, 1, ROOT[0])
	_p(img, 9, 8, ROOT[3])
	return _done(img)


## Nabo Testarudo: raíz maciza morado-crema con penacho verde y ceño rocoso.
static func _ing_root() -> Image:
	var img: Image = PixelBrush.canvas(ING_SIZE, ING_SIZE)
	# Hojas verdes tiesas arriba
	_l(img, 12, 7, 7, 3, HERB[2], 2)
	_l(img, 12, 7, 12, 3, HERB[3], 2)
	_l(img, 12, 7, 16, 3, HERB[1], 2)
	# Bulbo corpulento: mitad superior morada, mitad inferior crema dura
	PixelBrush.blob(img, 12.0, 13.5, 7.0, 6.2, TURNIP, 0.04)
	for y: int in range(7, 13):
		for x: int in range(5, 19):
			if img.get_pixel(x, y).a > 0.0:
				var u: float = (float(x) - 12.0) / 7.0
				var idx: int = 3 if (u < -0.3 and y < 10) else (2 if u < 0.1 else (1 if u < 0.55 else 0))
				_p(img, x, y, ROOT[idx])
	# Punta de raíz firme abajo
	_l(img, 12, 19, 12, 20, TURNIP[1], 2)
	_p(img, 12, 21, TURNIP[0])
	# Pliegues testarudos en el bulbo (duro como piedra)
	_l(img, 8, 11, 11, 12, ROOT[0], 1)
	_l(img, 16, 11, 13, 12, ROOT[0], 1)
	_r(img, 9, 14, 6, 1, TURNIP[0])
	_p(img, 10, 16, TURNIP[0])
	_p(img, 15, 15, TURNIP[0])
	return _done(img)


## Hierba que Susurra: rama aromática con pequeños soplos luminosos.
static func _ing_herb() -> Image:
	var img: Image = PixelBrush.canvas(ING_SIZE, ING_SIZE)
	# Tallo curvo
	_l(img, 6, 20, 16, 5, HERB[0], 2)
	_l(img, 6, 19, 15, 5, HERB[1], 1)
	# Hojas lanceoladas en pares
	PixelBrush.blob(img, 8.0, 14.5, 3.6, 2.2, HERB, 0.10)
	PixelBrush.blob(img, 14.5, 15.5, 3.8, 2.2, HERB, 0.02)
	PixelBrush.blob(img, 9.5, 9.5, 3.8, 2.4, HERB, 0.18)
	PixelBrush.blob(img, 16.0, 10.5, 3.4, 2.2, HERB, 0.08)
	PixelBrush.blob(img, 14.5, 5.5, 3.2, 2.4, HERB, 0.25)
	_done(img)
	# Susurros tenues flotando alrededor (tras contorno)
	for pt: Vector2i in [Vector2i(5, 7), Vector2i(19, 5), Vector2i(18, 16)]:
		_blend(img, pt.x, pt.y, Color(VOLT[3], 0.85))
		_blend(img, pt.x + 1, pt.y, Color(VOLT[2], 0.50))
	return img


## Pez de Charco Alto: pescado con dos patitas cortas porque corrió.
static func _ing_fish() -> Image:
	var img: Image = PixelBrush.canvas(ING_SIZE, ING_SIZE)
	# Dos patitas firmes debajo del vientre (rasgo clave del texto)
	_l(img, 9, 15, 8, 20, FISH[0], 2)
	_r(img, 6, 20, 4, 2, FISH[1])
	_l(img, 14, 15, 15, 20, FISH[0], 2)
	_r(img, 13, 20, 4, 2, FISH[1])
	# Aleta dorsal y cola
	_r(img, 9, 5, 6, 3, FISH[2])
	_r(img, 10, 4, 4, 2, FISH[3])
	_l(img, 17, 11, 20, 7, FISH[1], 2)
	_l(img, 17, 12, 20, 16, FISH[0], 2)
	_r(img, 18, 9, 2, 5, FISH[2])
	# Cuerpo regordete
	PixelBrush.blob(img, 11.0, 11.5, 7.2, 4.6, FISH, 0.08)
	# Vientre claro y escamas
	_r(img, 7, 13, 8, 2, FISH[3])
	_p(img, 11, 11, FISH[0])
	_p(img, 13, 10, FISH[0])
	_p(img, 13, 12, FISH[0])
	# Ojo avispado
	_r(img, 6, 9, 3, 3, Color.WHITE)
	_p(img, 6, 10, INK)
	_p(img, 7, 9, FISH[3])
	return _done(img)


## Huevo Cuadrado: cubo isométrico 3/4 de cáscara cremosa apilable.
static func _ing_egg() -> Image:
	var img: Image = PixelBrush.canvas(ING_SIZE, ING_SIZE)
	# Cara superior en rombo limpio
	for dy: int in range(0, 7):
		var half: int = 2 + dy if dy <= 3 else 8 - dy
		var y: int = 4 + dy
		_r(img, 12 - half, y, half * 2, 1, EGG[3] if dy <= 4 else EGG[2])
	# Cara frontal izquierda (luz cálida)
	for dy: int in range(0, 10):
		for dx: int in range(0, 7):
			var x: int = 5 + dx
			var y: int = 8 + dy + (dx / 2)
			_p(img, x, y, EGG[2] if dy < 7 else EGG[1])
	# Cara frontal derecha (sombra suave)
	for dy: int in range(0, 10):
		for dx: int in range(0, 7):
			var x: int = 12 + dx
			var y: int = 11 + dy - (dx / 2)
			_p(img, x, y, EGG[1] if dx < 4 else EGG[0])
	_l(img, 12, 10, 12, 20, EGG[0], 1)
	_l(img, 6, 8, 12, 10, EGG[3], 1)
	_l(img, 12, 10, 18, 8, EGG[2], 1)
	_p(img, 8, 13, EGG[0])
	_p(img, 9, 16, EGG[0])
	_p(img, 15, 14, EGG[0])
	_p(img, 11, 6, EGG[1])
	return _done(img)


## Guindilla Iracunda: chile rojo arqueado con ceño furioso y chispas.
static func _ing_chili() -> Image:
	var img: Image = PixelBrush.canvas(ING_SIZE, ING_SIZE)
	_l(img, 6, 5, 9, 7, HERB[1], 2)
	_p(img, 5, 4, HERB[2])
	_r(img, 7, 6, 4, 2, HERB[2])
	for i: int in range(14):
		var t: float = float(i) / 13.0
		var cx: float = 8.5 + 10.5 * t
		var cy: float = 9.0 + 9.5 * sin(t * 2.1) - 1.5 * t
		var rad: float = lerpf(4.2, 1.3, pow(t, 1.1))
		PixelBrush.blob(img, cx, cy, rad, rad, CHILI, 0.14 - 0.12 * t)
	# Ceño iracundo bien marcado y ojos brillantes de rabia
	_l(img, 7, 9, 10, 11, INK, 1)
	_l(img, 13, 9, 11, 11, INK, 1)
	_p(img, 9, 12, YOLK[3])
	_p(img, 12, 12, YOLK[3])
	_done(img)
	_blend(img, 19, 8, Color(YOLK[2], 0.90))
	_blend(img, 20, 6, Color(CHILI[2], 0.85))
	_blend(img, 17, 5, Color(YOLK[3], 0.80))
	return img


## Sal de Luna: cristales plateados luminosos con media luna brillante en lo alto.
static func _ing_salt() -> Image:
	var img: Image = PixelBrush.canvas(ING_SIZE, ING_SIZE)
	# Montón base de sal cristalina
	PixelBrush.blob(img, 12.0, 18.0, 8.2, 3.2, MOON, -0.05)
	# Media luna luminosa de sal cristalizada
	PixelBrush.blob(img, 12.0, 10.5, 6.2, 6.2, MOON, 0.14)
	PixelBrush.disc(img, 15.0, 9.2, 4.6, 4.8, Color.TRANSPARENT)
	# Cristales laterales a los pies
	_r(img, 5, 13, 3, 5, MOON[2])
	_p(img, 6, 12, MOON[3])
	_r(img, 16, 14, 3, 4, MOON[1])
	_p(img, 17, 13, MOON[2])
	_done(img)
	_blend(img, 16, 6, Color(MOON[3], 0.92))
	_blend(img, 19, 9, Color(MOON[3], 0.82))
	return img


## Cebolla Rencorosa: bulbo morado con capas marcadas y una lágrima vengativa.
static func _ing_onion() -> Image:
	var img: Image = PixelBrush.canvas(ING_SIZE, ING_SIZE)
	_l(img, 12, 7, 12, 3, ONION[2], 2)
	_p(img, 12, 2, ONION[3])
	_p(img, 10, 4, ONION[1])
	_p(img, 14, 4, ONION[1])
	PixelBrush.blob(img, 11.5, 14.0, 7.4, 6.4, ONION, 0.08)
	_l(img, 8, 9, 7, 19, ONION[0], 1)
	_l(img, 11, 8, 11, 20, ONION[3], 1)
	_l(img, 14, 9, 15, 19, ONION[0], 1)
	_p(img, 9, 21, BONE[1])
	_p(img, 11, 21, BONE[2])
	_p(img, 13, 21, BONE[1])
	# Lágrima azul brillante bien recortada
	_p(img, 18, 12, VOLT[2])
	_r(img, 17, 13, 3, 3, VOLT[2])
	_p(img, 17, 13, VOLT[3])
	_p(img, 18, 15, VOLT[1])
	return _done(img)


## Fideos de Cobre: madeja densa y brillante de fideos metálicos con chispas eléctricas.
static func _ing_noodles() -> Image:
	var img: Image = PixelBrush.canvas(ING_SIZE, ING_SIZE)
	# Cuerpo compacto de la madeja para que tenga silueta clara
	PixelBrush.blob(img, 12.0, 12.5, 7.6, 6.8, COPPER, -0.08)
	# Hebras onduladas brillantes encima
	for row: int in range(5):
		var base_y: int = 7 + row * 3
		for x: int in range(5, 19):
			var wave: int = roundi(sin(float(x) * 0.85 + float(row) * 1.4) * 1.0)
			var y: int = base_y + wave
			if img.get_pixel(x, y).a > 0.0:
				_p(img, x, y, COPPER[3] if (x < 14 and row < 3) else COPPER[2])
				_p(img, x, y + 1, COPPER[0])
	# Dos cabos de alambre saliendo abajo
	_l(img, 6, 18, 4, 21, COPPER[2], 1)
	_l(img, 17, 18, 19, 21, COPPER[1], 1)
	_done(img)
	for pt: Vector2i in [Vector2i(4, 6), Vector2i(19, 5), Vector2i(20, 15)]:
		_blend(img, pt.x, pt.y, Color(VOLT[2], 0.92))
		_blend(img, pt.x + 1, pt.y - 1, Color(VOLT[3], 0.78))
	return img


## Queso con Historial: cuña curada con ojos oscuros y sello rojo de expediente.
static func _ing_cheese() -> Image:
	var img: Image = PixelBrush.canvas(ING_SIZE, ING_SIZE)
	# Cara superior triangular de la cuña
	for x: int in range(4, 20):
		var t: float = float(x - 4) / 15.0
		var y0: int = roundi(lerpf(11.0, 5.0, t))
		var y1: int = roundi(lerpf(12.0, 12.0, t))
		_r(img, x, y0, 1, maxi(1, y1 - y0 + 1), CHEESE[3] if t < 0.65 else CHEESE[2])
	# Cara frontal vertical
	for x: int in range(4, 20):
		var h: int = roundi(lerpf(6.0, 9.0, float(x - 4) / 15.0))
		_r(img, x, 12, 1, h, CHEESE[1] if x > 14 else CHEESE[2])
		# Corteza curada abajo y en el canto derecho
		_p(img, x, 12 + h - 1, CHEESE[0])
	_r(img, 18, 6, 2, 14, CHEESE[0])
	# Agujeros de queso curado
	_r(img, 8, 14, 2, 2, CHEESE[0])
	_r(img, 13, 13, 3, 3, CHEESE[0])
	_p(img, 13, 13, HONEY[0])
	_r(img, 12, 8, 2, 2, CHEESE[1])
	# Sello de lacre rojo ("consta en su expediente")
	_r(img, 16, 15, 3, 3, CHILI[1])
	_p(img, 16, 15, CHILI[2])
	return _done(img)


## Miel Sin Prisa: tarro cerámico clásico rebosando una gota espesa que tarda en caer.
static func _ing_honey() -> Image:
	var img: Image = PixelBrush.canvas(ING_SIZE, ING_SIZE)
	# Tarro panzudo de cerámica crema con asa lateral
	_r(img, 3, 9, 3, 5, CERAMIC[1])
	_p(img, 4, 10, Color.TRANSPARENT)
	_p(img, 4, 11, Color.TRANSPARENT)
	PixelBrush.blob(img, 10.5, 11.5, 5.8, 5.2, CERAMIC, 0.06)
	_r(img, 6, 4, 9, 3, CERAMIC[2])
	_r(img, 7, 4, 7, 1, CERAMIC[3])
	_r(img, 6, 15, 9, 2, CERAMIC[0])
	# Miel dorada rebosando por la boca y cayendo despacio en una gota pesada
	_r(img, 7, 5, 8, 3, HONEY[2])
	_r(img, 8, 5, 5, 2, HONEY[3])
	_r(img, 13, 7, 3, 7, HONEY[2])
	_r(img, 13, 7, 1, 7, HONEY[3])
	_r(img, 14, 14, 2, 2, HONEY[1])
	PixelBrush.blob(img, 15.0, 18.5, 3.0, 3.2, HONEY, 0.18)
	_p(img, 14, 17, HONEY[3])
	return _done(img)


## Anguila en Conserva: lata metálica abierta con llave, anguila brillante y vibración.
static func _ing_eel() -> Image:
	var img: Image = PixelBrush.canvas(ING_SIZE, ING_SIZE)
	# Lata rectangular redondeada de conservas (parece lata, no cuenco)
	_r(img, 4, 11, 15, 9, STEEL[1])
	_r(img, 4, 11, 4, 9, STEEL[2])
	_r(img, 16, 11, 3, 9, STEEL[0])
	_r(img, 5, 19, 13, 1, STEEL[0])
	_r(img, 4, 10, 15, 2, STEEL[3])
	# Interior oscuro con anguila eléctrica asomando
	_r(img, 5, 11, 12, 4, EEL[0])
	_r(img, 6, 11, 10, 2, EEL[2])
	_r(img, 7, 12, 7, 2, EEL[1])
	_p(img, 7, 11, VOLT[3])
	_p(img, 11, 11, EEL[3])
	_p(img, 14, 12, VOLT[2])
	# Tapa metálica enrollada con llave de latón arriba a la derecha
	_r(img, 15, 5, 5, 6, STEEL[2])
	_r(img, 15, 5, 5, 2, STEEL[3])
	_r(img, 16, 8, 3, 1, STEEL[0])
	_r(img, 19, 7, 2, 3, BRASS[2])
	_done(img)
	# Rayas de vibración a los lados de la lata
	_l(img, 2, 11, 2, 17, VOLT[2], 1)
	_l(img, 21, 12, 21, 18, VOLT[2], 1)
	return img


## Bolita de Glorp: esfera verde gelatinosa sujeta con pinzas metálicas.
static func _ing_glorp() -> Image:
	var img: Image = PixelBrush.canvas(ING_SIZE, ING_SIZE)
	# Pinzas de cocina con dos brazos claros sujetando la bolita desde arriba-derecha
	_l(img, 20, 3, 13, 9, STEEL[3], 2)
	_l(img, 20, 3, 15, 14, STEEL[1], 2)
	_p(img, 20, 3, STEEL[3])
	# Bolita de glorp verde brillante y traslúcida
	PixelBrush.blob(img, 10.0, 14.5, 6.2, 6.0, GLORP, 0.16)
	_r(img, 7, 11, 2, 2, GLORP[3])
	_p(img, 11, 16, GLORP[2])
	_p(img, 12, 13, GLORP[0])
	_done(img)
	_blend(img, 3, 10, Color(GLORP[2], 0.58))
	_blend(img, 16, 19, Color(GLORP[2], 0.52))
	return img


## Poroto suelto que brilla: cuerpo arriñonado verde con su punto de luz.
static func _bean(img: Image, x: int, y: int, flip: bool = false) -> void:
	_r(img, x, y + 1, 5, 3, GLORP[1])
	_r(img, x + 1, y, 3, 4, GLORP[1])
	_r(img, x + 1, y, 3, 2, GLORP[2])
	_p(img, x + (3 if flip else 1), y, GLORP[3])
	_p(img, x + (3 if flip else 1), y + 1, GLORP[3])
	_r(img, x + 1, y + 4, 3, 1, GLORP[0])
	_p(img, x + (0 if flip else 4), y + 3, GLORP[0])


# Halo de los porotos: solo sobre lo vacío, para no ensuciar el contorno.
static func _glow(img: Image, pts: Array[Vector2i]) -> void:
	for pt: Vector2i in pts:
		_blend(img, pt.x, pt.y, Color(GLORP[2], 0.85))
		_blend(img, pt.x, pt.y - 1, Color(GLORP[3], 0.50))


## Poroto Costero: vaina de alga abierta con tres porotos luminosos y una hoja de mata.
static func _ing_beans() -> Image:
	var img: Image = PixelBrush.canvas(ING_SIZE, ING_SIZE)
	_l(img, 5, 8, 8, 3, KELP[1], 2)
	_l(img, 8, 3, 13, 4, KELP[2], 2)
	for i: int in range(15):
		var t: float = float(i) / 14.0
		var r: float = 2.0 + 2.6 * sin(t * PI)
		PixelBrush.blob(img, 4.5 + 14.5 * t, 9.0 + 8.0 * t + 1.5 * sin(t * PI), r, r, KELP, 0.05)
	_l(img, 6, 10, 18, 17, KELP[0], 3)
	_bean(img, 5, 8)
	_bean(img, 10, 11)
	_bean(img, 15, 14)
	_done(img)
	_glow(img, [Vector2i(17, 7), Vector2i(20, 10), Vector2i(4, 17)])
	return img


## Flor de Girasol: corona de pétalos dorados, disco de semillas en rejilla y tallo con hoja.
static func _sunflower_head(img: Image, cx: float, cy: float, r: float, squash: float, petal: Array[Color], seeds: Array[Color]) -> void:
	for ring: int in range(2):
		for i: int in range(12):
			var a: float = TAU * (float(i) + 0.5 * float(ring)) / 12.0
			var far: float = r if ring == 0 else r * 0.80
			var from := Vector2(cx + cos(a) * r * 0.4, cy + sin(a) * r * 0.4 * squash)
			var to := Vector2(cx + cos(a) * far, cy + sin(a) * far * squash)
			var tone: int = ring + (1 if cos(a) + sin(a) < 0.2 else 0)
			PixelBrush.line(img, from.round(), to.round(), petal[tone], 2)
	var core: float = r * 0.46
	PixelBrush.disc(img, cx, cy, core + 0.8, (core + 0.8) * squash, petal[0])
	PixelBrush.disc(img, cx, cy, core, core * squash, seeds[1])
	for y: int in range(floori(cy - core), ceili(cy + core) + 1):
		for x: int in range(floori(cx - core), ceili(cx + core) + 1):
			var d := Vector2((float(x) - cx) / core, (float(y) - cy) / (core * squash))
			if d.length() < 0.85 and (x + y) % 2 == 0:
				_p(img, x, y, seeds[3] if d.x + d.y < -0.3 else seeds[0])


static func _ing_sunflower() -> Image:
	var img: Image = PixelBrush.canvas(ING_SIZE, ING_SIZE)
	_l(img, 12, 13, 11, 20, HERB[1], 2)
	PixelBrush.blob(img, 16.0, 19.0, 3.4, 1.9, HERB, 0.10)
	PixelBrush.blob(img, 7.5, 19.5, 2.8, 1.6, HERB, 0.05)
	_sunflower_head(img, 11.5, 9.5, 7.0, 0.94, YOLK, WOOD)
	return _done(img)


## Salsa Glorp Teriyaki: frasco panzudo de salsa oscura con reflejo ámbar y vetas de glorp.
static func _ing_teriyaki() -> Image:
	var img: Image = PixelBrush.canvas(ING_SIZE, ING_SIZE)
	_r(img, 9, 2, 6, 3, WOOD[2])
	_r(img, 9, 2, 6, 1, WOOD[3])
	_r(img, 10, 5, 4, 4, SAUCE[2])
	_p(img, 10, 5, CERAMIC[3])
	PixelBrush.blob(img, 11.5, 14.5, 6.6, 6.4, SAUCE, 0.02)
	_l(img, 7, 11, 7, 16, SAUCE[3], 1)
	_p(img, 8, 10, YOLK[3])
	# Etiqueta clara con una gota verde
	_r(img, 9, 13, 7, 5, BONE[2])
	_r(img, 9, 17, 7, 1, BONE[1])
	_p(img, 12, 13, GLORP[1])
	_r(img, 11, 14, 3, 2, GLORP[1])
	_p(img, 11, 14, GLORP[2])
	_p(img, 15, 10, GLORP[2])
	_p(img, 14, 19, GLORP[1])
	# Goterón que se escapa del tapón
	_r(img, 14, 5, 2, 4, SAUCE[2])
	_p(img, 14, 5, SAUCE[3])
	_done(img)
	_blend(img, 19, 6, Color(GLORP[2], 0.85))
	_blend(img, 20, 4, Color(GLORP[3], 0.60))
	return img


# --- 18 Platos servidos (32×32, legibles también a 16×16) --------------------

static func _build_dish(id: String) -> Image:
	match id:
		"dish_stew":
			return _dish_stew()
		"dish_soup":
			return _dish_soup()
		"dish_skewer":
			return _dish_skewer()
		"dish_pie":
			return _dish_pie()
		"dish_omelette":
			return _dish_omelette()
		"dish_steak":
			return _dish_steak()
		"dish_broth":
			return _dish_broth()
		"dish_mourning":
			return _dish_mourning()
		"dish_ramen":
			return _dish_ramen()
		"dish_fondue":
			return _dish_fondue()
		"dish_glazed":
			return _dish_glazed()
		"dish_eel":
			return _dish_eel()
		"dish_feast":
			return _dish_feast()
		"dish_beans":
			return _dish_beans()
		"dish_potage":
			return _dish_potage()
		"dish_sunflower":
			return _dish_sunflower()
		"dish_scramble":
			return _dish_scramble()
		"dish_house":
			return _dish_house()
	return _dish_house()


## Guiso Reglamentario: cuenco rebosante con carne y seta con párpado.
static func _dish_stew() -> Image:
	var img: Image = PixelBrush.canvas(DISH_SIZE, DISH_SIZE)
	_bowl(img, 19.0, WOOD, ROAST, BRASS[1])
	# Trozos de carne asada
	PixelBrush.blob(img, 11.0, 16.5, 3.6, 2.4, MEAT, 0.05)
	PixelBrush.blob(img, 19.5, 17.5, 3.2, 2.2, ROAST, 0.12)
	# Seta con párpado asomando arriba en el centro
	PixelBrush.blob(img, 16.0, 13.5, 4.4, 2.8, ROOT, 0.10)
	_r(img, 14, 13, 4, 2, Color("#f7f4e8"))
	_p(img, 16, 13, INK)
	_r(img, 14, 12, 4, 1, ROOT[0])
	_done(img)
	_steam_wisps(img, [Vector2i(11, 8), Vector2i(20, 9)])
	return img


## Sopa sin Preguntas: cuenco claro con caldo verde de hierbas y dados de nabo.
static func _dish_soup() -> Image:
	var img: Image = PixelBrush.canvas(DISH_SIZE, DISH_SIZE)
	_bowl(img, 19.0, CERAMIC, HERB, HERB[1])
	# Cubos de nabo flotando
	_r(img, 10, 16, 4, 3, TURNIP[2])
	_r(img, 10, 16, 4, 1, ROOT[2])
	_r(img, 18, 17, 4, 3, TURNIP[3])
	_r(img, 18, 17, 4, 1, ROOT[1])
	# Hojitas frescas encima
	_r(img, 14, 15, 3, 2, HERB[3])
	_p(img, 16, 14, HERB[2])
	_done(img)
	_steam_wisps(img, [Vector2i(13, 9), Vector2i(19, 8)])
	return img


## Brocheta de Tres Testigos: tabla con pincho diagonal y tres piezas (carne, nabo, hierba).
static func _dish_skewer() -> Image:
	var img: Image = PixelBrush.canvas(DISH_SIZE, DISH_SIZE)
	_board(img, 20.0)
	# Pincho metálico largo en diagonal
	_l(img, 4, 22, 27, 7, STEEL[2], 2)
	_l(img, 4, 21, 27, 6, STEEL[3], 1)
	# Testigo 1: carne a la brasa (abajo-izquierda)
	PixelBrush.blob(img, 10.0, 18.0, 3.6, 3.2, ROAST, 0.08)
	_l(img, 8, 17, 11, 20, ROAST[0], 1)
	# Testigo 2: nabo morado-crema (centro)
	PixelBrush.blob(img, 16.0, 14.5, 3.5, 3.2, TURNIP, 0.12)
	_r(img, 14, 12, 4, 2, ROOT[2])
	# Testigo 3: manojo de hierbas tostadas (arriba-derecha)
	PixelBrush.blob(img, 21.5, 11.0, 3.4, 3.0, HERB, 0.14)
	_done(img)
	_steam_wisps(img, [Vector2i(13, 7), Vector2i(21, 5)])
	return img


## Empanada de Charco: empanada dorada con una cola de pez asomando por un lado.
static func _dish_pie() -> Image:
	var img: Image = PixelBrush.canvas(DISH_SIZE, DISH_SIZE)
	_plate(img, 20.5, CERAMIC)
	# Cola de pez escapando por la derecha antes de comérsela
	_l(img, 21, 15, 27, 11, FISH[2], 2)
	_l(img, 21, 16, 27, 19, FISH[1], 2)
	_r(img, 24, 13, 3, 5, FISH[3])
	# Masa dorada horneada con borde repulgado
	PixelBrush.blob(img, 14.5, 16.5, 9.5, 6.2, CRUST, 0.10)
	for i: int in range(6):
		_r(img, 7 + i * 3, 20, 2, 2, CRUST[1])
		_p(img, 7 + i * 3, 19, CRUST[3])
	# Cortes de vapor y seta asomando
	_l(img, 11, 13, 13, 16, CRUST[0], 1)
	_l(img, 15, 13, 17, 16, CRUST[0], 1)
	_r(img, 8, 14, 2, 2, ROOT[2])
	return _done(img)


## Tortilla de Ángulos Rectos: cuatro esquinas marcadas a 90° sobre plato redondo.
static func _dish_omelette() -> Image:
	var img: Image = PixelBrush.canvas(DISH_SIZE, DISH_SIZE)
	_plate(img, 21.0, CERAMIC, BRASS[1])
	# Tortilla estrictamente rectangular con cuatro esquinas vivas (bloque 3/4)
	_r(img, 7, 12, 18, 10, YOLK[0])
	_r(img, 7, 9, 18, 10, YOLK[1])
	_r(img, 8, 10, 16, 8, YOLK[2])
	_r(img, 8, 10, 16, 2, YOLK[3])
	_r(img, 8, 10, 2, 8, YOLK[3])
	# Esquinas realzadas para que se lean incluso a 16×16
	for pt: Vector2i in [Vector2i(7, 9), Vector2i(24, 9), Vector2i(7, 18), Vector2i(24, 18)]:
		_p(img, pt.x, pt.y, YOLK[3])
	# Tropezones de seta y nabo en la superficie plana
	_r(img, 11, 13, 2, 2, ROOT[1])
	_r(img, 18, 12, 2, 2, TURNIP[2])
	_r(img, 15, 15, 2, 2, ROOT[2])
	_r(img, 20, 15, 2, 1, HERB[2])
	return _done(img)


## Filete con Antecedentes: gran filete a la parrilla sobre tabla con guindillas ardientes.
static func _dish_steak() -> Image:
	var img: Image = PixelBrush.canvas(DISH_SIZE, DISH_SIZE)
	_board(img, 20.5)
	# Filete grueso sellado a fuego vivo
	PixelBrush.blob(img, 14.0, 16.5, 9.2, 5.6, ROAST, 0.04)
	PixelBrush.blob(img, 13.0, 15.0, 8.2, 4.4, MEAT, 0.06)
	# Rejilla de parrilla tostada
	for k: int in range(3):
		_l(img, 8 + k * 4, 13, 12 + k * 4, 17, ROAST[0], 1)
		_l(img, 11 + k * 4, 13, 8 + k * 4, 17, ROAST[0], 1)
	# Hueso lateral
	_r(img, 18, 14, 3, 2, BONE[3])
	# Dos guindillas rojas ardientes al borde
	_l(img, 18, 20, 24, 18, CHILI[2], 2)
	_p(img, 17, 20, HERB[2])
	_l(img, 6, 19, 10, 21, CHILI[1], 2)
	_done(img)
	_blend(img, 23, 13, Color(YOLK[2], 0.90))
	_blend(img, 25, 11, Color(CHILI[2], 0.85))
	return img


## Caldo de Luna: cuenco azul oscuro con caldo plateado y media luna bien visible.
static func _dish_broth() -> Image:
	var img: Image = PixelBrush.canvas(DISH_SIZE, DISH_SIZE)
	_bowl(img, 19.0, BOWL_DARK, MOON, MOON[2])
	# Media luna luminosa marcada sobre la superficie del caldo
	PixelBrush.disc(img, 14.5, 17.5, 4.4, 2.6, MOON[3])
	PixelBrush.disc(img, 16.5, 16.8, 3.4, 2.0, MOON[1])
	# Lomo de pez y ramita de hierba
	PixelBrush.blob(img, 20.5, 17.5, 3.0, 1.8, FISH, 0.14)
	_r(img, 9, 17, 3, 2, HERB[2])
	_done(img)
	_steam_wisps(img, [Vector2i(14, 9), Vector2i(19, 8)], MOON[3])
	return img


## Estofado de Luto: cuenco negro con guiso morado oscuro, aros de cebolla y guindilla.
static func _dish_mourning() -> Image:
	var img: Image = PixelBrush.canvas(DISH_SIZE, DISH_SIZE)
	_bowl(img, 19.0, BOWL_DARK, ONION, ONION[2])
	# Aros concéntricos de cebolla morada
	PixelBrush.disc(img, 13.0, 17.0, 3.6, 2.0, ONION[3])
	PixelBrush.disc(img, 13.0, 17.0, 2.0, 1.0, ONION[0])
	# Rodajas de guindilla roja viva contrastando en el caldo oscuro
	_r(img, 18, 16, 3, 2, CHILI[2])
	_p(img, 19, 16, YOLK[2])
	_r(img, 15, 19, 3, 2, CHILI[1])
	_r(img, 10, 18, 2, 1, HERB[1])
	_done(img)
	_steam_wisps(img, [Vector2i(15, 8)], Color("#cbb8db"))
	return img


## Ramen de Alto Voltaje: cuenco rojo, palillos, fideos de cobre, huevo cuadrado y chispas.
static func _dish_ramen() -> Image:
	var img: Image = PixelBrush.canvas(DISH_SIZE, DISH_SIZE)
	_bowl(img, 20.0, BOWL_RED, COPPER, BRASS[2])
	# Montículo ondulado de fideos de cobre
	for row: int in range(3):
		for x: int in range(8, 23):
			var w: int = roundi(sin(float(x) * 0.9 + float(row)) * 1.0)
			_p(img, x, 16 + row * 2 + w, COPPER[3] if row == 0 else COPPER[2])
	# Medio huevo cuadrado coronando el ramen
	_r(img, 9, 13, 6, 5, EGG[3])
	_r(img, 9, 17, 6, 1, EGG[1])
	_r(img, 11, 14, 3, 3, YOLK[2])
	_p(img, 11, 14, YOLK[3])
	# Chorro de guindilla roja
	_r(img, 17, 17, 4, 2, CHILI[2])
	# Palillos largos apoyados en diagonal
	_l(img, 14, 14, 28, 6, WOOD[3], 1)
	_l(img, 16, 16, 29, 9, WOOD[2], 1)
	_done(img)
	# Chispas eléctricas de alto voltaje
	for pt: Vector2i in [Vector2i(6, 9), Vector2i(23, 13), Vector2i(13, 7)]:
		_blend(img, pt.x, pt.y, Color(VOLT[2], 0.92))
		_blend(img, pt.x + 1, pt.y - 1, Color(VOLT[3], 0.85))
	return img


## Fundido Judicial: olla de fondue sobre llamita visible con queso desbordante y carne ensartada.
static func _dish_fondue() -> Image:
	var img: Image = PixelBrush.canvas(DISH_SIZE, DISH_SIZE)
	# Trípode y llama viva bien visible bajo la olla
	_r(img, 9, 24, 2, 5, STEEL[0])
	_r(img, 20, 24, 2, 5, STEEL[0])
	_r(img, 12, 25, 7, 4, CHILI[2])
	_r(img, 13, 24, 5, 4, YOLK[2])
	_r(img, 14, 25, 3, 2, YOLK[3])
	# Olla de hierro con mango lateral elevada sobre la llama
	_r(img, 23, 16, 6, 3, WOOD[1])
	_r(img, 23, 16, 6, 1, WOOD[2])
	_bowl(img, 17.0, BOWL_DARK, CHEESE)
	# Queso fundido chorreando por el borde
	_r(img, 9, 16, 3, 6, CHEESE[2])
	_p(img, 9, 21, CHEESE[3])
	_r(img, 18, 17, 2, 5, CHEESE[2])
	_p(img, 12, 15, CHILI[2])
	_p(img, 17, 14, CHILI[2])
	# Tenedor largo levantando un taco de carne bañado en queso
	_l(img, 14, 11, 24, 3, STEEL[2], 1)
	_p(img, 24, 3, WOOD[2])
	PixelBrush.blob(img, 14.0, 11.5, 3.4, 2.6, ROAST, 0.10)
	_r(img, 12, 13, 4, 2, CHEESE[3])
	return _done(img)


## Pescado Glaseado con Calma: pez entero dorado en miel brillante sobre fuente con sal lunar.
static func _dish_glazed() -> Image:
	var img: Image = PixelBrush.canvas(DISH_SIZE, DISH_SIZE)
	_plate(img, 21.0, CERAMIC, MOON[1])
	# Cola y aleta dorsal bien definidas
	_l(img, 21, 15, 27, 10, HONEY[1], 2)
	_l(img, 21, 16, 27, 20, HONEY[0], 2)
	_r(img, 13, 10, 5, 3, HONEY[2])
	PixelBrush.blob(img, 14.0, 16.0, 8.6, 4.6, FISH, 0.02)
	# Baño espeso y brillante de miel ambarina cayendo hacia el plato
	PixelBrush.blob(img, 13.5, 15.0, 7.6, 3.6, HONEY, 0.18)
	_r(img, 11, 18, 2, 4, HONEY[2])
	_r(img, 17, 18, 2, 3, HONEY[2])
	# Ojo del pez y cristales de sal de luna
	_r(img, 8, 14, 2, 2, Color.WHITE)
	_p(img, 8, 15, INK)
	_p(img, 12, 13, MOON[3])
	_p(img, 16, 12, MOON[3])
	_p(img, 20, 14, MOON[3])
	return _done(img)


## Anguila a la Viuda: anguila serpenteante en S sobre nido de fideos de cobre y cebolla morada.
static func _dish_eel() -> Image:
	var img: Image = PixelBrush.canvas(DISH_SIZE, DISH_SIZE)
	_plate(img, 21.0, BOWL_DARK, ONION[2])
	# Cama de fideos de cobre
	PixelBrush.disc(img, 15.5, 18.5, 9.5, 4.2, COPPER[1])
	for x: int in range(8, 24, 2):
		_p(img, x, 17 + (x % 2), COPPER[3])
		_p(img, x + 1, 19 - (x % 2), COPPER[2])
	# Anguila brillante en forma de S con cabeza alzada a la izquierda
	for i: int in range(16):
		var t: float = float(i) / 15.0
		var ex: float = 8.0 + 16.0 * t
		var ey: float = 13.0 + 3.2 * sin(t * TAU * 0.85) + 2.0 * t
		var er: float = 2.6 if i < 3 else lerpf(2.5, 1.3, t)
		PixelBrush.blob(img, ex, ey, er, er, EEL, 0.14)
	# Ojo eléctrico y aros morados de cebolla
	_p(img, 7, 12, VOLT[3])
	_r(img, 18, 19, 4, 2, ONION[3])
	_r(img, 9, 19, 4, 2, ONION[2])
	_done(img)
	_blend(img, 6, 8, Color(VOLT[2], 0.92))
	_blend(img, 15, 9, Color(VOLT[3], 0.88))
	_blend(img, 24, 12, Color(ONION[3], 0.85))
	return img


## Banquete Viscoso: gran fuente dorada con pernil asado, queso fundido y corona brillante de glorp.
static func _dish_feast() -> Image:
	var img: Image = PixelBrush.canvas(DISH_SIZE, DISH_SIZE)
	# Fuente regia con borde de latón
	_plate(img, 21.0, BRASS, BRASS[3])
	# Gran pernil asado con huesos en los extremos
	_l(img, 4, 15, 9, 16, BONE[2], 3)
	_r(img, 3, 14, 3, 3, BONE[3])
	_l(img, 22, 16, 27, 15, BONE[2], 3)
	_r(img, 26, 14, 3, 3, BONE[3])
	PixelBrush.blob(img, 15.5, 16.5, 9.0, 5.2, ROAST, 0.08)
	PixelBrush.blob(img, 14.0, 15.5, 6.2, 3.6, MEAT, 0.05)
	# Ribetes de queso dorado fundido sobre la carne
	_r(img, 9, 18, 13, 2, CHEESE[2])
	_r(img, 10, 19, 3, 3, CHEESE[3])
	_r(img, 18, 18, 3, 3, CHEESE[3])
	# Glaseado y esfera viscosa de glorp coronando el banquete
	PixelBrush.blob(img, 15.5, 10.0, 5.2, 4.0, GLORP, 0.22)
	_r(img, 13, 8, 2, 2, GLORP[3])
	_r(img, 12, 13, 2, 4, GLORP[2])
	_r(img, 18, 12, 2, 4, GLORP[1])
	_done(img)
	_blend(img, 9, 7, Color(GLORP[3], 0.88))
	_blend(img, 22, 8, Color(GLORP[2], 0.82))
	return img


## Porotos de mar: cuenco oscuro colmado de porotos que brillan verde, con mata de alga asomando.
static func _dish_beans() -> Image:
	var img: Image = PixelBrush.canvas(DISH_SIZE, DISH_SIZE)
	_l(img, 22, 14, 26, 6, KELP[1], 2)
	_l(img, 26, 6, 24, 3, KELP[2], 2)
	_l(img, 20, 13, 21, 5, KELP[2], 2)
	_bowl(img, 20.0, BOWL_DARK, KELP, GLORP[1])
	for pt: Vector2i in [Vector2i(13, 11), Vector2i(8, 14), Vector2i(18, 13), Vector2i(13, 15), Vector2i(20, 17), Vector2i(8, 18), Vector2i(15, 19)]:
		_bean(img, pt.x, pt.y, pt.x > 14)
	_done(img)
	_glow(img, [Vector2i(5, 11), Vector2i(10, 8), Vector2i(16, 7), Vector2i(28, 13)])
	return img


## Potaje de Marea Baja: cuenco claro con caldo que se retira, nabo y dos porotos en la orilla.
static func _dish_potage() -> Image:
	var img: Image = PixelBrush.canvas(DISH_SIZE, DISH_SIZE)
	_bowl(img, 19.0, CERAMIC, TURNIP, FISH[1])
	PixelBrush.disc(img, 18.5, 18.0, 6.6, 2.8, FISH[2])
	_r(img, 15, 17, 6, 1, FISH[3])
	_r(img, 7, 14, 5, 4, TURNIP[3])
	_r(img, 7, 14, 5, 2, ROOT[2])
	_r(img, 7, 17, 5, 1, TURNIP[1])
	_bean(img, 13, 13)
	_bean(img, 19, 15, true)
	_done(img)
	_steam_wisps(img, [Vector2i(10, 8), Vector2i(21, 9)])
	return img


## Girasol Empanizado Frito: flor entera con rebozado dorado y salsa oscura brillante que chorrea al plato.
static func _dish_sunflower() -> Image:
	var img: Image = PixelBrush.canvas(DISH_SIZE, DISH_SIZE)
	_plate(img, 21.5, CERAMIC, BRASS[1])
	# Charco de salsa sobre el plato
	PixelBrush.disc(img, 15.5, 21.5, 10.0, 4.0, SAUCE[1])
	_r(img, 7, 22, 3, 1, SAUCE[3])
	# Pétalos rebozados en punta, separados para que se cuenten, con el canto tostado debajo
	for low: int in [2, 0]:
		for i: int in range(10):
			var dir := Vector2(cos(TAU * (float(i) + 0.5) / 10.0), sin(TAU * (float(i) + 0.5) / 10.0) * 0.74)
			for k: int in range(9):
				var at: Vector2 = Vector2(15.5, 13.5 + float(low)) + dir * (4.5 + float(k) * 0.95)
				var wide: float = [1.6, 1.9, 2.1, 2.1, 2.0, 1.7, 1.3, 0.9, 0.6][k]
				if low > 0:
					PixelBrush.disc(img, at.x, at.y, wide, wide * 0.85, CRUST[0])
				else:
					PixelBrush.disc(img, at.x, at.y, wide, wide * 0.85, YOLK[1] if dir.x + dir.y > 0.35 else YOLK[2])
			if low == 0:
				var vein: Vector2 = Vector2(15.5, 13.5) + dir * 9.0
				_p(img, roundi(vein.x), roundi(vein.y), YOLK[3])
	# Corazón de semillas, oscuro y bien redondo
	PixelBrush.disc(img, 15.5, 13.5, 5.6, 4.1, CRUST[0])
	PixelBrush.disc(img, 15.5, 13.0, 4.8, 3.4, WOOD[1])
	for y: int in range(9, 17):
		for x: int in range(10, 22):
			if (x + y) % 2 == 0 and Vector2((float(x) - 15.5) / 4.6, (float(y) - 13.0) / 3.1).length() < 1.0:
				_p(img, x, y, WOOD[0])
	# Salsa glorp teriyaki: un chorro por encima que baja en tres goterones, con brillo y puntos de glorp
	_l(img, 9, 11, 14, 14, SAUCE[2], 2)
	_l(img, 14, 14, 21, 11, SAUCE[2], 2)
	_r(img, 9, 12, 2, 6, SAUCE[2])
	_r(img, 15, 14, 3, 8, SAUCE[2])
	_r(img, 21, 12, 2, 7, SAUCE[2])
	_r(img, 10, 13, 1, 5, SAUCE[1])
	_r(img, 17, 15, 1, 7, SAUCE[1])
	_r(img, 22, 13, 1, 6, SAUCE[1])
	for pt: Vector2i in [Vector2i(9, 12), Vector2i(11, 12), Vector2i(15, 15), Vector2i(15, 16), Vector2i(19, 12), Vector2i(21, 13)]:
		_p(img, pt.x, pt.y, YOLK[3])
	for pt: Vector2i in [Vector2i(16, 20), Vector2i(13, 13), Vector2i(21, 17)]:
		_p(img, pt.x, pt.y, GLORP[2])
	_done(img)
	_steam_wisps(img, [Vector2i(11, 4), Vector2i(20, 4)])
	return img


## Revuelto de Girasol: huevo cuajado en montones, pétalos sueltos y semillas.
static func _dish_scramble() -> Image:
	var img: Image = PixelBrush.canvas(DISH_SIZE, DISH_SIZE)
	_plate(img, 20.5, BOWL_DARK, BRASS[2])
	PixelBrush.blob(img, 11.0, 17.5, 5.2, 3.8, YOLK, 0.10)
	PixelBrush.blob(img, 20.0, 17.5, 5.0, 3.8, YOLK, 0.04)
	PixelBrush.blob(img, 15.5, 14.5, 5.6, 4.0, YOLK, 0.18)
	_r(img, 9, 18, 3, 2, EGG[3])
	_r(img, 18, 13, 3, 2, EGG[3])
	_r(img, 20, 18, 2, 2, EGG[2])
	for pt: Vector2i in [Vector2i(12, 13), Vector2i(15, 17), Vector2i(17, 16), Vector2i(8, 16), Vector2i(22, 16)]:
		_r(img, pt.x, pt.y, 1, 2, WOOD[0])
	# Tres pétalos clavados arriba
	_l(img, 14, 11, 11, 6, YOLK[1], 2)
	_l(img, 16, 11, 16, 5, YOLK[2], 2)
	_l(img, 18, 11, 21, 7, YOLK[1], 2)
	_done(img)
	_steam_wisps(img, [Vector2i(8, 10), Vector2i(24, 10)])
	return img


## Plato de la Casa: plato blanco sencillo con guiso casero humeante.
static func _dish_house() -> Image:
	var img: Image = PixelBrush.canvas(DISH_SIZE, DISH_SIZE)
	_plate(img, 20.5, CERAMIC)
	# Salsa dorada base y montículo de comida casera
	PixelBrush.disc(img, 15.5, 19.0, 8.6, 3.6, CRUST[1])
	PixelBrush.blob(img, 15.5, 16.5, 7.2, 4.4, ROAST, 0.10)
	PixelBrush.blob(img, 13.0, 16.0, 3.8, 2.6, TURNIP, 0.06)
	# Guarnición verde sobria
	_r(img, 15, 13, 3, 2, HERB[2])
	_p(img, 16, 12, HERB[3])
	_done(img)
	_steam_wisps(img, [Vector2i(15, 8)])
	return img
