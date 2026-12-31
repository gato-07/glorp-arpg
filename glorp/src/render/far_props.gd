class_name FarProps
extends RefCounted
## Decorado de las tres últimas zonas: vidrio y ruinas (Dunas), cera, miel y ámbar (Colmena), libros y
## tinta (Archivo). BiomeArt los pide por id; aquí solo se dibujan.

const FRAMES: Dictionary = {
	# Dunas de Vidrio
	"prop_fulgurite": 6, "prop_glass_shard": 6, "prop_dune_column": 1, "prop_buried_arch": 1, "prop_dune_statue": 1,
	"prop_dry_bush": 4, "prop_glass_lamp": 6, "decal_glass_crack": 1, "hazard_glass": 5,
	# Colmena de Ámbar
	"prop_wax_pillar": 6, "prop_honey_pot": 6, "prop_amber_block": 6, "prop_comb_arch": 1, "prop_larva_cell": 6,
	"prop_wax_candles": 4, "decal_honey": 1, "hazard_honey": 5,
	# Archivo sin Fondo
	"prop_book_tower": 1, "prop_ladder_shelf": 1, "prop_paper_lantern": 6, "prop_ink_well": 6, "prop_lectern": 4,
	"prop_scroll_heap": 1, "decal_ink": 1, "hazard_ink": 5,
}
const FPS: Dictionary = {
	"prop_fulgurite": 4.0, "prop_glass_shard": 3.0, "prop_dry_bush": 2.5, "prop_glass_lamp": 5.0,
	"prop_wax_pillar": 3.0, "prop_honey_pot": 3.5, "prop_amber_block": 3.0, "prop_larva_cell": 3.5, "prop_wax_candles": 6.0,
	"prop_paper_lantern": 3.0, "prop_ink_well": 3.5, "prop_lectern": 2.0,
}

const SAND: Color = Color("#a07c72")
const STONE: Color = Color("#ab8c7c")
const GLASS: Color = Color("#2fa8a4")
const GLASS_L: Color = Color("#7cf0e4")
const GLASS_W: Color = Color("#e0fff8")
const GLASS_D: Color = Color("#15525e")
const WAX: Color = Color("#c8923a")
const WAX_D: Color = Color("#7c4e1c")
const HONEY: Color = Color("#ee8e10")
const HONEY_L: Color = Color("#ffd66a")
const HONEY_D: Color = Color("#8a4206")
const PAPER: Color = Color("#d8caa4")
const PAPER_L: Color = Color("#f6ecd0")
const INK: Color = Color("#1c2248")
const INK_L: Color = Color("#5468c0")
const WOOD: Color = Color("#6a4836")
const BRASS: Color = Color("#c09448")
const COVERS: Array[Color] = [Color("#8c3a44"), Color("#3c5890"), Color("#4a7258"), Color("#a87c38"), Color("#6a4a7c")]


static func draw(id: String, f: int) -> Image:
	match id:
		"prop_fulgurite": return _fulgurite(f)
		"prop_glass_shard": return _shards(f)
		"prop_dune_column": return _column()
		"prop_buried_arch": return _buried_arch()
		"prop_dune_statue": return _statue()
		"prop_dry_bush": return _bush(f)
		"prop_glass_lamp": return _glass_lamp(f)
		"decal_glass_crack": return _glass_crack()
		"hazard_glass": return _hazard_glass(f)
		"prop_wax_pillar": return _wax_pillar(f)
		"prop_honey_pot": return _honey_pot(f)
		"prop_amber_block": return _amber(f)
		"prop_comb_arch": return _comb_arch()
		"prop_larva_cell": return _larva(f)
		"prop_wax_candles": return _candles(f)
		"decal_honey": return _spill(HONEY_D, HONEY, HONEY_L)
		"hazard_honey": return _hazard_honey(f)
		"prop_book_tower": return _book_tower()
		"prop_ladder_shelf": return _ladder_shelf()
		"prop_paper_lantern": return _lantern(f)
		"prop_ink_well": return _ink_well(f)
		"prop_lectern": return _lectern(f)
		"prop_scroll_heap": return _scrolls()
		"decal_ink": return _spill(Color("#12162e"), INK, INK_L)
	return _hazard_ink(f)


static func _pulse(f: int, count: int) -> float:
	return 0.5 - 0.5 * cos(TAU * float(f) / float(count))


## Montón de arena al pie de lo que está medio enterrado.
static func _drift(img: Image, cx: float, cy: float, rx: float, ry: float) -> void:
	var s: Array[Color] = PixelBrush.ramp(SAND, 0.7)
	PixelBrush.blob(img, cx, cy, rx, ry, s)
	PixelBrush.blob(img, cx - rx * 0.3, cy - ry * 0.5, rx * 0.5, ry * 0.55, s, 0.25)


# --- Dunas de Vidrio -----------------------------------------------------------------------

## Una aguja de vidrio: cara clara, cara oscura y un filo que brilla.
static func _spike(img: Image, foot: Vector2, tip: Vector2, w: float, shine: float) -> void:
	var n: int = maxi(1, ceili(absf(foot.y - tip.y)))
	for i: int in range(n + 1):
		var t: float = float(i) / float(n)
		var c: Vector2 = tip.lerp(foot, t)
		var half: int = maxi(0, roundi(w * (0.25 + 0.75 * t)))
		PixelBrush.rect(img, roundi(c.x) - half, roundi(c.y), half + 1, 1, GLASS_L if t < 0.5 else GLASS)
		PixelBrush.rect(img, roundi(c.x) + 1, roundi(c.y), half, 1, GLASS if t < 0.4 else GLASS_D)
		if absf(t - shine) < 0.10:
			PixelBrush.px(img, roundi(c.x) - half, roundi(c.y), GLASS_W)
			PixelBrush.px(img, roundi(c.x), roundi(c.y), GLASS_W)
	PixelBrush.px(img, roundi(tip.x), roundi(tip.y), GLASS_W)


## Rayo hecho piedra: un tronco quebrado con ramas, clavado en la arena.
static func _fulgurite(f: int) -> Image:
	var img: Image = PixelBrush.canvas(32, 42)
	var run: float = float(f) / 5.0
	var trunk: Array[Vector2] = [Vector2(15, 37), Vector2(18, 28), Vector2(13, 20), Vector2(17, 11), Vector2(15, 3)]
	for branch: Array in [[Vector2(18, 28), Vector2(25, 21), Vector2(27, 14)], [Vector2(13, 20), Vector2(6, 15), Vector2(5, 8)], [Vector2(17, 11), Vector2(22, 6), Vector2(23, 3)]]:
		PixelBrush.line(img, branch[0], branch[1], GLASS, 2)
		PixelBrush.line(img, branch[1], branch[2], GLASS_L, 1)
	for i: int in range(4):
		var thick: int = [5, 4, 3, 2][i]
		PixelBrush.line(img, trunk[i], trunk[i + 1], GLASS_D, thick)
		PixelBrush.line(img, trunk[i] + Vector2(-1, 0), trunk[i + 1] + Vector2(-1 if i < 3 else 0, 0), GLASS, maxi(1, thick - 2))
		PixelBrush.line(img, trunk[i] + Vector2(-1, 0), trunk[i + 1] + Vector2(-1 if i < 3 else 0, 0), GLASS_L)
	# La luz sube por dentro
	var at: float = run * 4.0
	var k: int = mini(3, int(at))
	var spot: Vector2 = trunk[k].lerp(trunk[k + 1], at - float(k))
	PixelBrush.disc(img, spot.x, spot.y, 2.2, 2.6, GLASS_W)
	_drift(img, 15.0, 38.0, 9.0, 3.0)
	PixelBrush.outline(img)
	return img


static func _shards(f: int) -> Image:
	var img: Image = PixelBrush.canvas(30, 26)
	var s: float = float(f) / 5.0
	_spike(img, Vector2(20, 22), Vector2(26, 8), 2.6, fposmod(s + 0.5, 1.0))
	_spike(img, Vector2(9, 22), Vector2(4, 10), 2.4, fposmod(s + 0.25, 1.0))
	_spike(img, Vector2(14, 23), Vector2(15, 3), 3.4, s)
	_drift(img, 14.5, 22.5, 12.0, 2.6)
	PixelBrush.outline(img)
	return img


## Fuste acanalado, roto en diagonal y vencido.
static func _column() -> Image:
	var img: Image = PixelBrush.canvas(26, 44)
	var r: Array[Color] = PixelBrush.ramp(STONE)
	for y: int in range(7, 38):
		var x: int = 7 + (37 - y) / 9
		var skip: int = maxi(0, (11 - y) * 2)
		for dx: int in range(12):
			if dx < skip:
				continue
			var c: Color = r[2] if dx < 3 else (r[1] if dx < 8 else r[0])
			if dx % 3 == 2:
				c = c.darkened(0.22)
			PixelBrush.px(img, x + dx, y, c)
		if y == 19 or y == 29:
			PixelBrush.rect(img, x, y, 12, 1, r[0].darkened(0.25))
			PixelBrush.rect(img, x, y + 1, 12, 1, r[2])
	PixelBrush.line(img, Vector2(12, 21), Vector2(16, 27), r[0].darkened(0.3))
	PixelBrush.rect(img, 8, 33, 13, 3, r[1])
	PixelBrush.rect(img, 8, 33, 13, 1, r[3])
	_drift(img, 13.0, 38.5, 12.0, 4.0)
	PixelBrush.outline(img)
	return img


static func _buried_arch() -> Image:
	var img: Image = PixelBrush.canvas(56, 46)
	var r: Array[Color] = PixelBrush.ramp(STONE)
	# Dovelas de medio punto; la clave se cayó y la sujeta un tapón de vidrio
	for i: int in range(11):
		var a: float = PI + PI * (float(i) + 0.5) / 11.0
		var c := Vector2(28.0 + cos(a) * 19.0, 27.0 + sin(a) * 19.0)
		if i == 5:
			_spike(img, c + Vector2(0, 6), c + Vector2(0, -5), 3.0, 0.4)
			continue
		PixelBrush.blob(img, c.x, c.y, 4.6, 4.6, r, 0.1 if i < 6 else -0.15)
		PixelBrush.px(img, roundi(c.x), roundi(c.y) + 3, r[0].darkened(0.3))
	for s: int in [0, 1]:
		var x: int = 5 + s * 38
		PixelBrush.rect(img, x, 26, 8, 14, r[1])
		PixelBrush.rect(img, x, 26, 2, 14, r[2])
		PixelBrush.rect(img, x + 6, 26, 2, 14, r[0])
		PixelBrush.rect(img, x - 1, 24, 10, 3, r[2])
		PixelBrush.rect(img, x, 33, 8, 1, r[0])
	_drift(img, 9.0, 40.5, 9.0, 3.6)
	_drift(img, 45.0, 40.0, 10.0, 4.6)
	PixelBrush.outline(img)
	return img


## Cabeza colosal enterrada hasta la nariz. Mira con paciencia.
static func _statue() -> Image:
	var img: Image = PixelBrush.canvas(36, 34)
	var r: Array[Color] = PixelBrush.ramp(STONE)
	PixelBrush.blob(img, 18.0, 17.0, 13.0, 14.0, r)
	PixelBrush.rect(img, 5, 9, 26, 4, r[0])
	PixelBrush.rect(img, 5, 9, 26, 1, r[3])
	for x: int in range(6, 31, 4):
		PixelBrush.rect(img, x, 10, 1, 3, r[1])
	for x: int in [10, 21]:
		PixelBrush.rect(img, x, 16, 6, 2, r[0].darkened(0.35))
		PixelBrush.rect(img, x, 15, 6, 1, r[2])
		PixelBrush.px(img, x + 3, 16, GLASS_L)
	PixelBrush.rect(img, 16, 17, 4, 7, r[2])
	PixelBrush.rect(img, 19, 17, 2, 7, r[0])
	PixelBrush.line(img, Vector2(26, 5), Vector2(23, 13), r[0].darkened(0.3))
	_drift(img, 17.5, 27.5, 16.5, 4.8)
	PixelBrush.outline(img)
	return img


static func _bush(f: int) -> Image:
	var img: Image = PixelBrush.canvas(26, 20)
	var r: Array[Color] = PixelBrush.ramp(Color("#8a6a48"))
	var sway: float = [0.0, 1.0, 0.0, -1.0][f]
	for i: int in range(9):
		var a: float = PI + PI * (float(i) + 0.5) / 9.0
		var tip := Vector2(13.0 + cos(a) * 10.5 + sway * 0.8, 17.0 + sin(a) * (11.0 + float(i * 5 % 4)))
		var mid := Vector2(13.0 + cos(a) * 5.0, 16.0 + sin(a) * 6.0)
		PixelBrush.line(img, Vector2(13, 17), mid, r[0])
		PixelBrush.line(img, mid, tip, r[1 + i % 2])
		PixelBrush.line(img, mid, tip + Vector2(3 if i < 5 else -3, 3), r[1])
		PixelBrush.px(img, roundi(tip.x), roundi(tip.y), r[3])
	PixelBrush.outline(img, Color("#3a2830"))
	return img


## Farol de vidrio soplado por un rayo: globo turquesa sobre un pie de hierro.
static func _glass_lamp(f: int) -> Image:
	var img: Image = PixelBrush.canvas(18, 36)
	var iron: Array[Color] = PixelBrush.ramp(Color("#6e5a5c"))
	var g: float = _pulse(f, 6)
	PixelBrush.rect(img, 8, 14, 2, 18, iron[1])
	PixelBrush.rect(img, 8, 14, 1, 18, iron[2])
	PixelBrush.rect(img, 4, 31, 10, 3, iron[0])
	PixelBrush.rect(img, 4, 31, 10, 1, iron[2])
	PixelBrush.rect(img, 5, 14, 8, 2, iron[2])
	PixelBrush.blob(img, 9.0, 8.5, 5.5, 6.0, PixelBrush.ramp(GLASS.lerp(GLASS_L, 0.35 + g * 0.4)), 0.15)
	PixelBrush.disc(img, 9.0, 9.0, 2.0 + g * 0.6, 2.6 + g * 0.6, GLASS_W)
	PixelBrush.rect(img, 7, 1, 4, 2, iron[1])
	PixelBrush.outline(img)
	return img


static func _glass_crack() -> Image:
	var img: Image = PixelBrush.canvas(46, 34)
	var c := Vector2(23, 17)
	for i: int in range(7):
		var a: float = TAU * float(i) / 7.0 + 0.4
		var mid: Vector2 = c + Vector2(cos(a) * 9.0, sin(a) * 6.0)
		var tip: Vector2 = c + Vector2(cos(a + 0.35) * 20.0, sin(a + 0.35) * 14.0)
		PixelBrush.line(img, c, mid, Color(GLASS, 0.75), 2)
		PixelBrush.line(img, mid, tip, Color(GLASS_D, 0.70))
		PixelBrush.px(img, roundi(mid.x), roundi(mid.y), Color(GLASS_L, 0.85))
	PixelBrush.disc(img, c.x, c.y, 4.0, 2.6, Color(GLASS, 0.85))
	PixelBrush.disc(img, c.x - 1.0, c.y - 0.5, 2.0, 1.2, Color(GLASS_L, 0.9))
	return img


## Peligros: cinco fotogramas (reposo, dos de aviso y dos de descarga), como los de BiomeArt.
static func _hazard_glass(f: int) -> Image:
	var img: Image = PixelBrush.canvas(40, 40)
	PixelBrush.disc(img, 20.0, 27.0, 15.0, 8.5, Color("#5c4048"))
	PixelBrush.disc(img, 20.0, 27.0, 14.0, 7.5, [Color("#1d5a62"), Color("#2a8488"), Color("#4cc4bc"), GLASS_L, GLASS][f])
	for i: int in range(6):
		var a: float = TAU * float(i) / 6.0 + 0.3
		PixelBrush.line(img, Vector2(20, 27), Vector2(20.0 + cos(a) * 12.0, 27.0 + sin(a) * 6.0), GLASS_L if f > 0 else GLASS)
	if f == 1 or f == 2:
		for i: int in range(14):
			if (i + f) % 2 == 0:
				var a: float = TAU * float(i) / 14.0
				PixelBrush.rect(img, roundi(20.0 + cos(a) * 14.0) - 1, roundi(27.0 + sin(a) * 7.5), 3, 2, GLASS_W)
	elif f >= 3:
		var up: float = 1.0 if f == 3 else 0.75
		for s: Array in [[8, 28, 4, 14], [32, 28, 36, 13], [14, 31, 12, 9], [27, 31, 29, 8], [20, 32, 20, 2]]:
			_spike(img, Vector2(s[0], s[1]), Vector2(s[2], lerpf(float(s[1]), float(s[3]), up)), 3.0, 0.3)
	return img


# --- Colmena de Ámbar ----------------------------------------------------------------------

## Columna de cera con chorretones; una gota baja por el lado.
static func _wax_pillar(f: int) -> Image:
	var img: Image = PixelBrush.canvas(26, 42)
	var r: Array[Color] = PixelBrush.ramp(WAX)
	PixelBrush.blob(img, 13.0, 36.0, 11.0, 4.5, r)
	for y: int in range(5, 37):
		var half: int = 6 + (1 if y % 9 < 3 else 0) + (2 if y > 32 else 0)
		for x: int in range(-half, half + 1):
			var k: int = 2 if x < -half / 3 else (1 if x < half / 2 else 0)
			PixelBrush.px(img, 13 + x, y, r[k])
	PixelBrush.blob(img, 13.0, 6.0, 7.5, 3.4, r, 0.35)
	for d: Vector3i in [Vector3i(8, 8, 11), Vector3i(12, 9, 6), Vector3i(17, 8, 15), Vector3i(20, 9, 7)]:
		PixelBrush.rect(img, d.x, d.y, 2, d.z, r[3] if d.x < 14 else r[2])
		PixelBrush.rect(img, d.x + 1, d.y + d.z - 1, 1, 2, r[0])
	var y1: int = 12 + f * 4
	PixelBrush.rect(img, 14, 9, 1, y1 - 9, HONEY)
	PixelBrush.disc(img, 14.5, float(y1), 1.5, 2.0, HONEY_L)
	PixelBrush.outline(img)
	return img


static func _honey_pot(f: int) -> Image:
	var img: Image = PixelBrush.canvas(24, 26)
	var r: Array[Color] = PixelBrush.ramp(Color("#9a5a2c"))
	PixelBrush.blob(img, 12.0, 16.0, 9.0, 8.0, r)
	PixelBrush.rect(img, 6, 6, 12, 3, r[2])
	PixelBrush.rect(img, 6, 8, 12, 1, r[0])
	PixelBrush.disc(img, 12.0, 6.0, 5.0, 1.8, HONEY)
	PixelBrush.rect(img, 9, 5, 4, 1, HONEY_L)
	# Rebosa por delante, y la gota no acaba de caer
	var long: int = [7, 8, 9, 10, 10, 8][f]
	PixelBrush.rect(img, 9, 7, 3, long, HONEY)
	PixelBrush.rect(img, 9, 7, 1, long, HONEY_L)
	PixelBrush.disc(img, 10.5, 7.0 + float(long), 2.0, 2.0, HONEY)
	PixelBrush.rect(img, 14, 7, 2, 4, HONEY)
	for x: int in range(5, 20, 3):
		PixelBrush.px(img, x, 19, r[3])
	PixelBrush.outline(img)
	return img


## Bloque de ámbar con algo dentro: un engranaje, una llave y quien vino a buscarla.
static func _amber(f: int) -> Image:
	var img: Image = PixelBrush.canvas(30, 34)
	var g: float = _pulse(f, 6)
	var body: Color = Color("#c8700c").lerp(Color("#e08a18"), g)
	var pts: Array[Vector2i] = [Vector2i(9, 3), Vector2i(20, 2), Vector2i(26, 11), Vector2i(25, 26), Vector2i(17, 31), Vector2i(5, 28), Vector2i(3, 13)]
	for y: int in range(2, 32):
		var x0: float = 99.0
		var x1: float = -1.0
		for i: int in range(pts.size()):
			var a := Vector2(pts[i])
			var b := Vector2(pts[(i + 1) % pts.size()])
			if (float(y) >= minf(a.y, b.y)) and (float(y) <= maxf(a.y, b.y)) and a.y != b.y:
				var x: float = lerpf(a.x, b.x, (float(y) - a.y) / (b.y - a.y))
				x0 = minf(x0, x)
				x1 = maxf(x1, x)
		for x: int in range(roundi(x0), roundi(x1) + 1):
			var u: float = float(x) - x0
			PixelBrush.px(img, x, y, HONEY_D if x1 - float(x) < 4.0 or y > 27 else (HONEY_L.lerp(body, 0.45) if u < 3.0 or y < 5 else body))
	# Lo de dentro, en silueta
	var dark: Color = HONEY_D.darkened(0.35)
	PixelBrush.disc(img, 11.0, 19.0, 4.0, 4.0, dark)
	PixelBrush.disc(img, 11.0, 19.0, 1.6, 1.6, body)
	for i: int in range(6):
		var a: float = TAU * float(i) / 6.0
		PixelBrush.rect(img, roundi(11.0 + cos(a) * 4.6) - 1, roundi(19.0 + sin(a) * 4.6) - 1, 2, 2, dark)
	PixelBrush.blob(img, 18.5, 12.0, 2.6, 2.6, [dark, dark, dark, dark])
	PixelBrush.line(img, Vector2(18, 14), Vector2(19, 22), dark, 2)
	PixelBrush.line(img, Vector2(18, 16), Vector2(14, 12), dark)
	PixelBrush.line(img, Vector2(19, 16), Vector2(22, 20), dark)
	# Facetas y burbujas
	PixelBrush.line(img, Vector2(9, 3), Vector2(7, 14), HONEY_L)
	PixelBrush.line(img, Vector2(7, 14), Vector2(5, 28), HONEY_L.lerp(body, 0.5))
	for p: Vector2i in [Vector2i(15, 7), Vector2i(21, 25), Vector2i(9, 11)]:
		PixelBrush.rect(img, p.x, p.y - f % 3, 1, 1, HONEY_L)
	PixelBrush.outline(img)
	return img


static func _hexagon(img: Image, cx: int, cy: int, r: int, c: Color) -> void:
	for dx: int in range(-r, r + 1):
		var tall: int = roundi(float(r) * 1.12 - absf(float(dx)) * 0.56)
		PixelBrush.rect(img, cx + dx, cy - tall, 1, tall * 2 + 1, c)


## Portal de panal: celdillas apiladas a los lados y colgando arriba.
static func _comb_arch() -> Image:
	var img: Image = PixelBrush.canvas(58, 50)
	var r: Array[Color] = PixelBrush.ramp(WAX)
	var i: int = 0
	for c: Vector2i in [Vector2i(7, 41), Vector2i(12, 32), Vector2i(7, 23), Vector2i(12, 14), Vector2i(22, 9), Vector2i(36, 9), Vector2i(46, 14), Vector2i(51, 23), Vector2i(46, 32), Vector2i(51, 41), Vector2i(29, 5)]:
		_hexagon(img, c.x, c.y, 6, r[2] if c.x < 30 else r[1])
		_hexagon(img, c.x, c.y + 1, 4, HONEY_D if i % 3 != 0 else HONEY)
		if i % 3 == 0:
			PixelBrush.rect(img, c.x - 2, c.y - 2, 2, 2, HONEY_L)
		elif i % 3 == 1:
			PixelBrush.rect(img, c.x - 3, c.y - 2, 6, 2, WAX_D.darkened(0.4))
		i += 1
	for d: Vector3i in [Vector3i(20, 15, 6), Vector3i(28, 11, 9), Vector3i(36, 15, 5)]:
		PixelBrush.rect(img, d.x, d.y, 2, d.z, HONEY)
		PixelBrush.px(img, d.x, d.y + d.z, HONEY_L)
	PixelBrush.outline(img)
	return img


## Celdilla de cría: la larva respira y a veces mira.
static func _larva(f: int) -> Image:
	var img: Image = PixelBrush.canvas(24, 26)
	var r: Array[Color] = PixelBrush.ramp(WAX)
	var g: float = _pulse(f, 6)
	_hexagon(img, 12, 13, 10, r[1])
	_hexagon(img, 11, 12, 9, r[2])
	_hexagon(img, 12, 13, 7, HONEY_D.darkened(0.3))
	var grub: Array[Color] = PixelBrush.ramp(Color("#e8cfa0"))
	for i: int in range(4):
		PixelBrush.blob(img, 12.0 + float(i - 1) * 1.2, 18.0 - float(i) * 2.8, 4.6 - float(i) * 0.4 + g * 0.5, 2.6, grub, 0.1)
	PixelBrush.rect(img, 12, 9, 1, 2 if f != 3 else 1, PixelBrush.INK)
	PixelBrush.rect(img, 15, 9, 1, 2 if f != 3 else 1, PixelBrush.INK)
	PixelBrush.rect(img, 5, 9, 1, 6, r[3])
	PixelBrush.outline(img)
	return img


static func _candles(f: int) -> Image:
	var img: Image = PixelBrush.canvas(26, 32)
	var r: Array[Color] = PixelBrush.ramp(Color("#d8b070"))
	PixelBrush.blob(img, 13.0, 27.5, 11.0, 3.0, r)
	var i: int = 0
	for c: Vector3i in [Vector3i(4, 16, 4), Vector3i(16, 13, 5), Vector3i(10, 9, 5)]:
		PixelBrush.rect(img, c.x, c.y, c.z, 27 - c.y, r[1])
		PixelBrush.rect(img, c.x, c.y, 2, 27 - c.y, r[2])
		PixelBrush.rect(img, c.x, c.y, c.z, 1, r[3])
		PixelBrush.rect(img, c.x + c.z - 2, c.y, 1, 4 + i * 2, r[3])
		var tall: int = 4 + (f + i) % 3
		var x: int = c.x + c.z / 2
		PixelBrush.rect(img, x - 1, c.y - tall, 2, tall, HONEY)
		PixelBrush.rect(img, x - 1, c.y - tall + 2, 1, tall - 2, Color("#fff0b0"))
		PixelBrush.px(img, x - (f + i) % 2, c.y - tall - 1, HONEY_L)
		i += 1
	PixelBrush.outline(img)
	return img


## Charco plano, para el suelo.
static func _spill(dark: Color, mid: Color, light: Color) -> Image:
	var img: Image = PixelBrush.canvas(36, 22)
	for b: Array in [[16.0, 11.0, 13.0, 7.0], [26.0, 14.0, 8.0, 4.5], [7.0, 15.0, 5.0, 3.0]]:
		PixelBrush.disc(img, b[0], b[1], b[2], b[3], Color(dark, 0.85))
	for b: Array in [[16.0, 11.0, 11.5, 5.6], [26.0, 14.0, 6.6, 3.2], [7.0, 15.0, 3.6, 1.8]]:
		PixelBrush.disc(img, b[0], b[1], b[2], b[3], Color(mid, 0.80))
	PixelBrush.rect(img, 10, 8, 7, 1, Color(light, 0.9))
	PixelBrush.rect(img, 8, 9, 3, 1, Color(light, 0.9))
	PixelBrush.rect(img, 24, 13, 3, 1, Color(light, 0.8))
	return img


static func _hazard_honey(f: int) -> Image:
	return _geyser(f, HONEY_D, HONEY, HONEY_L, Color("#fff4c0"))


## Géiser espeso: burbujea, se hincha y revienta.
static func _geyser(f: int, dark: Color, mid: Color, light: Color, top: Color) -> Image:
	var img: Image = PixelBrush.canvas(40, 40)
	PixelBrush.disc(img, 20.0, 27.0, 15.5, 9.0, dark.darkened(0.3))
	PixelBrush.disc(img, 20.0, 27.0, 14.0, 7.6, [dark, dark.lerp(mid, 0.5), mid, mid, mid][f])
	PixelBrush.rect(img, 11, 23, 7, 1, light)
	if f == 0:
		PixelBrush.disc(img, 25.0, 28.0, 2.0, 1.6, mid)
		return img
	if f <= 2:
		for i: int in range(14):
			if (i + f) % 2 == 0:
				var a: float = TAU * float(i) / 14.0
				PixelBrush.rect(img, roundi(20.0 + cos(a) * 14.0) - 1, roundi(27.0 + sin(a) * 7.8), 3, 2, light if f == 1 else top)
		PixelBrush.blob(img, 20.0, 26.0 - float(f), 3.0 + 2.0 * float(f), 2.0 + 1.6 * float(f), PixelBrush.ramp(mid.lerp(light, 0.3)))
		return img
	for i: int in range(6):
		var y: float = 27.0 - float(i) * (4.2 if f == 3 else 3.4)
		PixelBrush.disc(img, 20.0, y, 6.0 - float(i) * 0.7 + (1.5 if i == 5 else 0.0), 3.2, mid if i % 2 == 0 else light)
	for i: int in range(8):
		var a: float = PI + PI * (float(i) + 0.5) / 8.0
		var far: float = 9.0 + float(f - 3) * 5.0
		PixelBrush.disc(img, 20.0 + cos(a) * far * 1.2, 16.0 + sin(a) * far * 0.8 + float(f - 3) * 5.0, 1.8, 1.8, light if i % 2 == 0 else top)
	return img


# --- Archivo sin Fondo ---------------------------------------------------------------------

static func _book(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	PixelBrush.rect(img, x, y, w, h, c)
	PixelBrush.rect(img, x, y, w, 1, c.lightened(0.28))
	PixelBrush.rect(img, x, y + h - 1, w, 1, c.darkened(0.4))
	PixelBrush.rect(img, x + w - 3, y + 1, 3, h - 2, PAPER)
	PixelBrush.rect(img, x + 3, y + 1, 1, h - 2, BRASS)


## Torre de tomos en equilibrio, con uno abierto arriba.
static func _book_tower() -> Image:
	var img: Image = PixelBrush.canvas(28, 46)
	var y: int = 39
	for i: int in range(8):
		var h: int = 4 if i % 3 != 1 else 5
		var w: int = [22, 20, 19, 20, 17, 18, 15, 16][i]
		y -= h if i > 0 else 0
		_book(img, 14 - w / 2 + [0, 1, -1, 2, 0, -2, 1, 0][i], y, w, h, COVERS[(i * 3 + 1) % COVERS.size()])
	PixelBrush.line(img, Vector2(6, y - 3), Vector2(13, y - 1), PAPER_L, 2)
	PixelBrush.line(img, Vector2(21, y - 3), Vector2(14, y - 1), PAPER, 2)
	PixelBrush.line(img, Vector2(13, y - 2), Vector2(13, y), PAPER.darkened(0.35))
	PixelBrush.rect(img, 22, 30, 1, 6, Color("#c03a48"))
	PixelBrush.outline(img)
	return img


## Estantería alta con su escalera de mano.
static func _ladder_shelf() -> Image:
	var img: Image = PixelBrush.canvas(56, 56)
	var r: Array[Color] = PixelBrush.ramp(WOOD)
	PixelBrush.rect(img, 5, 5, 46, 47, r[1])
	PixelBrush.rect(img, 3, 3, 50, 4, r[2])
	PixelBrush.rect(img, 3, 3, 50, 1, r[3])
	PixelBrush.rect(img, 48, 7, 3, 45, r[0])
	for row: int in range(4):
		var y: int = 9 + row * 11
		PixelBrush.rect(img, 8, y, 40, 9, Color("#1c1216"))
		var x: int = 8
		var i: int = row * 5
		while x < 46:
			var w: int = 2 + (i * 7 + row) % 3
			var h: int = 6 + (i * 5) % 3
			if (i * 3 + row) % 11 == 4: # hueco de un libro prestado
				x += 4
				i += 1
				continue
			var c: Color = COVERS[(i * 2 + row) % COVERS.size()] if i % 6 != 2 else PAPER.darkened(0.12)
			PixelBrush.rect(img, x, y + 9 - h, mini(w, 48 - x), h, c)
			PixelBrush.rect(img, x, y + 9 - h, 1, h, c.lightened(0.22))
			PixelBrush.rect(img, x, y + 11 - h, mini(w, 48 - x), 1, BRASS if i % 2 == 0 else c.darkened(0.25))
			x += w
			i += 1
		PixelBrush.rect(img, 6, y + 9, 43, 2, r[2])
	for s: int in [0, 7]:
		PixelBrush.line(img, Vector2(33 + s, 8), Vector2(38 + s, 53), BRASS, 2)
	for i: int in range(8):
		var x: int = 34 + i * 5 / 8
		PixelBrush.rect(img, x, 11 + i * 5, 8, 1, Color("#e8c882"))
	PixelBrush.outline(img)
	return img


## Farolillo de papel colgado de un gancho.
static func _lantern(f: int) -> Image:
	var img: Image = PixelBrush.canvas(22, 40)
	var r: Array[Color] = PixelBrush.ramp(WOOD)
	var g: float = _pulse(f, 6)
	var sway: int = [0, 0, 1, 1, 1, 0][f]
	PixelBrush.rect(img, 3, 5, 2, 31, r[1])
	PixelBrush.rect(img, 3, 5, 1, 31, r[2])
	PixelBrush.rect(img, 3, 4, 12, 2, r[2])
	PixelBrush.rect(img, 1, 35, 8, 3, r[0])
	PixelBrush.rect(img, 1, 35, 8, 1, r[2])
	PixelBrush.rect(img, 13 + sway, 6, 1, 3, r[0])
	var glow: Array[Color] = PixelBrush.ramp(Color("#f0b860").lerp(Color("#ffd890"), g))
	PixelBrush.blob(img, 13.5 + float(sway), 16.0, 6.0, 7.0, glow, 0.3)
	for y: int in [12, 15, 18, 21]:
		PixelBrush.rect(img, 9 + sway, y, 9, 1, Color("#c07a34"))
	PixelBrush.disc(img, 13.5 + float(sway), 16.5, 2.0, 2.6, Color("#fff8dc"))
	PixelBrush.rect(img, 11 + sway, 8, 5, 2, INK)
	PixelBrush.rect(img, 11 + sway, 22, 5, 2, INK)
	PixelBrush.line(img, Vector2(13 + sway, 24), Vector2(13, 28), Color("#c03a48"))
	PixelBrush.outline(img)
	return img


## Tintero tamaño barreño: la pluma escribe sola en el aire y no se entiende la letra.
static func _ink_well(f: int) -> Image:
	var img: Image = PixelBrush.canvas(28, 34)
	var r: Array[Color] = PixelBrush.ramp(Color("#4a5478"))
	PixelBrush.blob(img, 13.0, 24.0, 11.0, 7.5, r)
	PixelBrush.rect(img, 6, 14, 14, 4, r[1])
	PixelBrush.rect(img, 6, 14, 14, 1, r[3])
	PixelBrush.disc(img, 13.0, 14.5, 6.0, 2.0, INK)
	PixelBrush.rect(img, 9, 14, 4, 1, INK_L)
	PixelBrush.rect(img, 5, 17, 2, [5, 6, 7, 8, 8, 6][f], INK)
	PixelBrush.rect(img, 17, 17, 3, 5, INK)
	PixelBrush.px(img, 18, 18, INK_L)
	# Pluma
	var lift: int = [0, 1, 2, 2, 1, 0][f]
	PixelBrush.line(img, Vector2(14, 13 - lift), Vector2(22, 2), PAPER, 3)
	PixelBrush.line(img, Vector2(13, 13 - lift), Vector2(23, 1), PAPER_L)
	PixelBrush.line(img, Vector2(17, 11 - lift), Vector2(23, 4), PAPER.darkened(0.3))
	PixelBrush.outline(img)
	return img


static func _lectern(f: int) -> Image:
	var img: Image = PixelBrush.canvas(26, 34)
	var r: Array[Color] = PixelBrush.ramp(WOOD)
	PixelBrush.rect(img, 11, 15, 4, 15, r[1])
	PixelBrush.rect(img, 11, 15, 1, 15, r[2])
	PixelBrush.rect(img, 6, 29, 14, 3, r[0])
	PixelBrush.rect(img, 6, 29, 14, 1, r[2])
	for i: int in range(5):
		PixelBrush.rect(img, 3 + i / 2, 14 - i, 20 - i, 1, r[1] if i > 0 else r[0])
	PixelBrush.line(img, Vector2(4, 11), Vector2(12, 8), PAPER_L, 4)
	PixelBrush.line(img, Vector2(21, 11), Vector2(14, 8), PAPER, 4)
	PixelBrush.line(img, Vector2(13, 7), Vector2(13, 11), PAPER.darkened(0.4))
	for i: int in range(3):
		PixelBrush.rect(img, 5 + i * 2, 11 - i, 3, 1, INK_L)
		PixelBrush.rect(img, 16 + i, 9 + i, 3, 1, INK_L)
	# Una hoja que no termina de pasar
	var x: int = [18, 15, 12, 9][f]
	PixelBrush.line(img, Vector2(13, 7), Vector2(x, 2 if f == 1 or f == 2 else 5), PAPER_L, 2)
	PixelBrush.outline(img)
	return img


static func _scrolls() -> Image:
	var img: Image = PixelBrush.canvas(32, 24)
	var r: Array[Color] = PixelBrush.ramp(PAPER, 0.8)
	for s: Array in [[4, 19, 22], [11, 19, 18], [2, 14, 17], [12, 13, 15], [7, 8, 14]]:
		var x: int = s[0]
		var y: int = s[1]
		var w: int = s[2]
		PixelBrush.rect(img, x, y - 2, w, 5, r[1])
		PixelBrush.rect(img, x, y - 2, w, 1, r[3])
		PixelBrush.rect(img, x, y + 2, w, 1, r[0])
		PixelBrush.disc(img, float(x) + 0.5, float(y) + 0.5, 2.0, 2.6, r[2])
		PixelBrush.px(img, x, y, INK)
		PixelBrush.rect(img, x + w / 2, y - 2, 2, 5, Color("#a83844"))
	PixelBrush.outline(img)
	return img


static func _hazard_ink(f: int) -> Image:
	return _geyser(f, Color("#10142c"), INK, INK_L, Color("#c8d4ff"))


# --- Bocas de caverna ----------------------------------------------------------------------

## Lo que cada bioma cuelga del arco común de BiomeArt.
static func mouth(img: Image, biome: String, f: int) -> void:
	var pulse: bool = f >= 2
	match biome:
		"glass_dunes":
			_spike(img, Vector2(5, 30), Vector2(2, 12), 2.6, 0.3 if pulse else 0.7)
			_spike(img, Vector2(31, 30), Vector2(34, 10), 2.6, 0.7 if pulse else 0.3)
			_spike(img, Vector2(18, 13), Vector2(18, 1), 2.8, 0.2 if pulse else 0.8)
			PixelBrush.line(img, Vector2(9, 16), Vector2(13, 12), GLASS_L)
			PixelBrush.line(img, Vector2(27, 16), Vector2(23, 12), GLASS)
		"amber_hive":
			for c: Vector2i in [Vector2i(6, 24), Vector2i(8, 14), Vector2i(18, 8), Vector2i(28, 14), Vector2i(30, 24)]:
				_hexagon(img, c.x, c.y, 4, WAX if c.x < 20 else WAX_D)
				_hexagon(img, c.x, c.y, 2, HONEY_L if pulse == (c.x < 18) else HONEY)
			PixelBrush.rect(img, 14, 12, 2, 5 + f, HONEY)
			PixelBrush.rect(img, 22, 12, 1, 7 - f, HONEY)
		"endless_archive":
			for i: int in range(5):
				for s: int in [0, 1]:
					var c: Color = COVERS[(i * 2 + s) % COVERS.size()]
					PixelBrush.rect(img, 3 + s * 24 + i % 2, 26 - i * 4, 6, 4, c)
					PixelBrush.rect(img, 3 + s * 24 + i % 2, 26 - i * 4, 6, 1, c.lightened(0.3))
			PixelBrush.rect(img, 4, 6, 28, 4, WOOD)
			PixelBrush.rect(img, 4, 6, 28, 1, BRASS)
			PixelBrush.disc(img, 18.0, 12.5, 2.4, 3.0, Color("#ffd890") if pulse else Color("#f0b860"))
