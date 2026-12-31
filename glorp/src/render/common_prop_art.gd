class_name CommonPropArt
extends RefCounted
## Piezas que se repiten por todas las zonas: cristales, obeliscos, pilares, arcos, braseros, pilones,
## agujas de hielo, forjas, farolas, barriles, cajas y matojos. Cada una con varios cuerpos y averías.

const STONE: Array = [Color("#12141c"), Color("#242b34"), Color("#3a454e"), Color("#566570"), Color("#7c8d97"), Color("#adbdc2")]
const OBSIDIAN: Array = [Color("#0d0a15"), Color("#191327"), Color("#2a2140"), Color("#42355d"), Color("#655388"), Color("#9785ba")]
const BRASS: Array = [Color("#2c1a14"), Color("#573719"), Color("#8c6124"), Color("#be8e38"), Color("#e8c262"), Color("#fff0b4")]
const IRON: Array = [Color("#0f1118"), Color("#1d212b"), Color("#323946"), Color("#505a69"), Color("#7b8796"), Color("#b2bec9")]
const WOOD: Array = [Color("#1a1014"), Color("#32201b"), Color("#523525"), Color("#765032"), Color("#9c7245"), Color("#c49a62")]
const ICE: Array = [Color("#0d1c33"), Color("#173c61"), Color("#26699c"), Color("#42a2d2"), Color("#86def6"), Color("#ecfdff")]
const AETHER: Array = [Color("#140e2c"), Color("#2a1c58"), Color("#4c3292"), Color("#5668c4"), Color("#58c0e0"), Color("#d8fbff")]
const SNOW: Array = [Color("#22364e"), Color("#3c5a78"), Color("#6f93ae"), Color("#a9cbe0"), Color("#e4f6ff")]
const COAL: Array = [Color("#1c1012"), Color("#4c1a14"), Color("#98321a"), Color("#e06a24"), Color("#ffc052"), Color("#fff4c4")]
const TWIG: Array = [Color("#2a1c22"), Color("#4a3230"), Color("#6e4e3c"), Color("#957050"), Color("#bf9a6c"), Color("#e2c794")]
const CYAN: Color = Color("#45e8f4")
const CYAN_L: Color = Color("#dcffff")
const CYAN_D: Color = Color("#1a7f94")
const RUNE_V: Color = Color("#b97cf4")
const GOLD: Color = Color("#ffd274")
const GOLD_D: Color = Color("#a8762c")


static func register_variants() -> void:
	PropVariants.register("prop_crystal", 5, _crystal, {"flip": false, "tone": 0.03, "foot": 4.0, "shadow": Vector2(1.7, 1.0)})
	PropVariants.register("prop_obelisk", 5, _obelisk, {
		"flip": false, "tone": 0.04, "tall": true, "size": Vector2i(28, 50), "foot": 4.0, "low": 4, "shadow": Vector2(1.7, 1.1),
		"each": [{}, {}, {}, {}, {"size": Vector2i(28, 28)}],
	})
	PropVariants.register("prop_pillar", 5, _pillar, {
		"flip": false, "tone": 0.06, "tall": true, "size": Vector2i(28, 48), "foot": 4.0, "low": 3, "shadow": Vector2(1.7, 1.1),
		"each": [{}, {}, {"size": Vector2i(28, 40)}, {"size": Vector2i(34, 28), "shadow": Vector2(2.0, 1.1)}, {}],
	})
	PropVariants.register("prop_arch", 3, _arch, {
		"flip": false, "tone": 0.04, "foot": 5.0, "shadow": Vector2(3.4, 1.0), "light": Vector2(28, 16),
	})
	PropVariants.register("prop_brazier", 3, _brazier, {
		"flip": false, "tone": 0.0, "frames": 4, "sheet": true, "foot": 4.0, "shadow": Vector2(1.5, 1.0),
		"each": [
			{"light": Vector2(12, 7), "flame": [13, 18, 12, "fire", 12]},
			{"light": Vector2(12, 12), "flame": [15, 19, 17, "fire", 12]},
			{"light": Vector2(12, 5), "flame": [11, 16, 10, "fire", 12]},
		],
	})
	PropVariants.register("prop_pylon", 3, _pylon, {
		"flip": false, "tone": 0.03, "frames": 4, "sheet": true, "tall": true, "size": Vector2i(28, 50), "foot": 4.0, "shadow": Vector2(1.7, 1.1), "light": Vector2(14, 7),
	})
	PropVariants.register("prop_forge", 2, _forge, {
		"flip": false, "tone": 0.0, "frames": 4, "sheet": true, "tall": true, "size": Vector2i(44, 46), "foot": 4.0, "shadow": Vector2(2.7, 1.2), "light": Vector2(20, 30),
	})
	PropVariants.register("prop_ice_spire", 4, _ice_spire, {
		"flip": false, "tone": 0.03, "frames": 4, "sheet": true, "tall": true, "size": Vector2i(38, 56), "foot": 5.0, "low": 3, "shadow": Vector2(2.2, 1.2), "light": Vector2(19, 26),
		"each": [{}, {}, {}, {"size": Vector2i(38, 34), "light": Vector2(19, 18)}],
	})
	PropVariants.register("prop_lamp", 3, _lamp, {
		"flip": false, "tone": 0.0, "frames": 4, "sheet": true, "foot": 3.0, "shadow": Vector2(1.2, 0.9),
		"each": [{"light": Vector2(10, 11)}, {"light": Vector2(14, 13)}, {"light": Vector2(10, 11)}],
	})
	PropVariants.register("prop_barrel", 4, _barrel, {"flip": false, "tone": 0.06, "foot": 2.0})
	PropVariants.register("prop_crates", 4, _crates, {"flip": false, "tone": 0.06, "foot": 3.0})
	PropVariants.register("prop_dry_bush", 4, _bush, {"flip": true, "tone": 0.06, "frames": 4, "sheet": true, "foot": 3.0, "shadow": Vector2(1.7, 0.9)})


## La misma base con distintos puntos de luz en cada fotograma: `glints` = 4 listas de [x, y, Color].
static func _sheet(base: Image, glints: Array) -> Array[Image]:
	var out: Array[Image] = []
	for list: Array in glints:
		var img: Image = base.duplicate() as Image
		for g: Array in list:
			PixelBrush.px(img, int(g[0]), int(g[1]), g[2])
		out.append(img)
	return out


## Cascotes al pie.
static func _rubble(s: PropSculpt, x0: int, x1: int, y: int, m: int, amount: int) -> void:
	for i: int in range(amount):
		var x: int = s.rng.randi_range(x0, x1)
		var wide: int = s.rng.randi_range(2, 4)
		s.block(x, y - s.rng.randi_range(0, 2), wide, s.rng.randi_range(2, 3), m, 0.52, 30.0)


# --- Piedra ----------------------------------------------------------------------------------

static func _crystal(v: int, _f: int) -> Image:
	var s := PropSculpt.new(32, 36, 101 + v * 13)
	var rock: int = s.material(STONE)
	var gem: int = s.material(AETHER)
	# [pie x, pie y, punta x, punta y, medio ancho, profundidad]
	var sets: Array = [
		[[16, 30, 17, 3, 4.6, 12], [10, 31, 5, 14, 3.0, 14], [22, 31, 27, 12, 3.2, 13], [13, 32, 11, 21, 2.2, 16]],
		[[13, 30, 9, 5, 4.2, 12], [20, 30, 24, 9, 3.8, 13], [16, 32, 17, 19, 2.6, 16], [25, 32, 29, 22, 2.0, 14]],
		[[15, 30, 22, 4, 4.8, 12], [10, 31, 9, 15, 2.8, 14], [6, 32, 3, 23, 2.0, 15], [21, 32, 25, 20, 2.4, 16]],
		[[9, 31, 7, 13, 3.0, 13], [16, 31, 14, 9, 3.4, 12], [23, 31, 25, 11, 3.2, 12], [19, 32, 20, 22, 2.2, 16], [12, 32, 11, 24, 1.8, 16]],
		[[16, 30, 15, 13, 5.6, 12], [23, 31, 28, 17, 2.8, 14], [8, 31, 3, 19, 2.6, 14]],
	]
	s.limb(Vector2(6, 31), Vector2(16, 29), Vector2(26, 31), 3.0, 3.0, rock, 4.0, 0.3)
	for c: Array in sets[v]:
		s.prism(Vector2(c[0], c[1]), Vector2(c[2], c[3]), c[4], gem, c[5], 0.28)
	if v == 4: # partido: la punta cayó al lado
		s.bite(15.0, 13.0, 4.0)
		s.prism(Vector2(20, 32), Vector2(28, 30), 2.2, gem, 20.0, 0.4)
	_rubble(s, 4, 25, 32, rock, 4)
	return s.paint()


## Trazos de runa, uno por fila de 5 px: [dx, dy]...
const GLYPHS: Array = [
	[[0, 0], [1, 0], [2, 0], [1, 1], [1, 2], [0, 3], [2, 3]], [[0, 0], [0, 1], [1, 2], [2, 1], [2, 0], [1, 3]],
	[[1, 0], [0, 1], [2, 1], [1, 2], [1, 3]], [[0, 0], [2, 0], [0, 1], [1, 1], [2, 1], [2, 2], [2, 3]], [[1, 0], [1, 1], [0, 2], [2, 2], [0, 3], [2, 3]],
]


static func _runes(s: PropSculpt, x: int, y0: int, y1: int, salt: int) -> Array:
	var out: Array = []
	var row: int = 0
	var y: int = y0
	while y + 4 <= y1:
		var tone: Color = CYAN if (row + salt) % 3 != 1 else RUNE_V
		for g: Array in GLYPHS[(row * 2 + salt) % GLYPHS.size()]:
			var at := Vector2i(x + int(g[0]), y + int(g[1]))
			if s.has(at.x, at.y):
				out.append([at.x, at.y, tone if (row + salt) % 4 != 3 else CYAN_D])
		y += 6
		row += 1
	return out


static func _obelisk(v: int, _f: int) -> Image:
	var size := Vector2i(28, 28 if v == 4 else 50)
	var s := PropSculpt.new(size.x, size.y, 211 + v * 17)
	var rock: int = s.material(STONE)
	var dark: int = s.material(OBSIDIAN)
	var moss: int = s.material(TreeArt.MOSS)
	var floor_y: int = size.y - 6
	s.block(4, floor_y, 20, 4, rock, 0.42, 14.0)
	s.block(6, floor_y - 3, 16, 4, rock, 0.54, 13.0)
	var top: int = [5, 16, 7, 5, 9][v]
	var lean: float = [0.0, 0.0, 0.12, 0.0, 0.0][v]
	for y: int in range(top, floor_y - 2):
		var t: float = float(y - top) / 38.0
		var half: float = 4.0 + 3.6 * t
		if v != 1 and v != 4 and y - top < 5: # piramidón
			half = 0.8 + float(y - top) * 0.75
		var cx: float = 14.0 + lean * float(floor_y - y) + (2.0 if v == 3 and y < 20 else 0.0)
		if v == 3 and y >= 19 and y <= 21:
			continue # la mitad de arriba flota
		for x: int in range(roundi(cx - half), roundi(cx + half)):
			# Dos caras: la clara a la izquierda, la de sombra a la derecha
			var edge: float = cx + half * 0.42
			var lit: float = (0.62 if float(x) < edge else 0.26) + 0.12 * (PropSculpt.noise(x >> 1, y >> 1, v) - 0.5) - 0.10 * t
			if x == roundi(cx - half) or absf(float(x) - edge) < 0.6:
				lit += 0.20
			s.put(x, y, dark, lit, 10.0)
	if v == 1 or v == 4:
		for i: int in range(3):
			s.bite(9.0 + float(i) * 5.0, float(top) + float([0, 1, 3][i]), 2.6)
		s.block(20, floor_y - 1, 6, 5, dark, 0.6, 30.0)
		s.block(3, floor_y + 1, 4, 3, dark, 0.5, 30.0)
	s.crack(15, top + 9, 12, -0.1)
	s.crack(11, floor_y - 14, 10, 0.12)
	s.moss(rock, moss, Rect2i(3, floor_y - 5, 22, 10), 0.5)
	s.moss(dark, moss, Rect2i(3, top - 2, 22, 14), 0.25, 1)
	s.tidy(floor_y - 4)
	_rubble(s, 3, 22, floor_y + 3, rock, 2)
	return s.paint(_runes(s, 11 + roundi(lean * 22.0), top + (6 if v != 4 else 5), floor_y - 4, v))


static func _pillar(v: int, _f: int) -> Image:
	var size: Vector2i = [Vector2i(28, 48), Vector2i(28, 48), Vector2i(28, 40), Vector2i(34, 28), Vector2i(28, 48)][v]
	var s := PropSculpt.new(size.x, size.y, 307 + v * 19)
	var rock: int = s.material(STONE)
	var brass: int = s.material(BRASS)
	var moss: int = s.material(TreeArt.MOSS)
	var y1: int = size.y - 8
	var top: int = [9, 13, 10, 13, 9][v]
	s.block(4, y1 + 2, 20, 4, rock, 0.42, 14.0)
	s.block(6, y1 - 1, 16, 4, rock, 0.58, 13.0, 0.6)
	# Fuste acanalado, por tambores
	for y: int in range(top, y1):
		for x: int in range(8, 20):
			var u: float = (float(x) - 13.5) / 6.0
			var lit: float = 0.56 - 0.34 * u - 0.20 * u * u + 0.10 * (PropSculpt.noise(x, y >> 2, v) - 0.5)
			if (x - 8) % 3 == 2:
				lit -= 0.17
			var drum: int = (y - top) % 11
			if drum == 10:
				lit = 0.12
			elif drum == 0:
				lit += 0.12
			s.put(x, y, rock, lit, 10.0)
	if v == 0 or v == 4: # capitel entero
		s.block(6, 6, 16, 3, rock, 0.50, 14.0, 0.5)
		s.block(4, 2, 20, 4, rock, 0.62, 15.0)
		s.bite(23.0 if v == 0 else 4.0, 3.0, 2.8)
	else: # quebrado en diagonal
		for i: int in range(4):
			s.bite(9.0 + float(i) * 3.6, float(top) - 1.5 + float(i) * (1.8 if v != 2 else -0.9) + (3.0 if v == 2 else 0.0), 2.7)
	if v == 3: # tambor caído al lado
		s.limb(Vector2(24, 21), Vector2(27, 21), Vector2(30, 20), 4.0, 4.0, rock, 18.0)
	if v == 0 or v == 2 or v == 1:
		var clamp_y: int = top + (13 if v == 0 else 8)
		s.block(7, clamp_y, 14, 3, brass, 0.56, 16.0, 0.8)
		s.put(10, clamp_y + 1, brass, 0.95, 17.0)
		s.put(16, clamp_y + 1, brass, 0.70, 17.0)
	if v == 4: # hiedra en espiral
		for i: int in range(30):
			var a: float = float(i) * 0.42
			if sin(a) > -0.35:
				var at := Vector2i(roundi(13.5 - cos(a) * 6.0), y1 - 1 - i)
				s.put(at.x, at.y, moss, 0.62 - 0.2 * cos(a + 2.0), 20.0)
				s.put(at.x, at.y + 1, moss, 0.28, 20.0)
				if i % 4 == 0:
					s.put(at.x - 1, at.y - 1, moss, 0.86, 20.0)
	s.crack(12, top + 5, 14, 0.12)
	s.crack(16, y1 - 12, 9, -0.1)
	s.moss(rock, moss, Rect2i(3, y1 - 2, 28, 10), 0.55)
	s.moss(rock, moss, Rect2i(3, 0, 22, top + 6), 0.4, 1)
	s.tidy(y1 - 2)
	_rubble(s, 2, 22, y1 + 5, rock, [1, 3, 4, 2, 1][v])
	return s.paint()


static func _arch(v: int, _f: int) -> Image:
	var s := PropSculpt.new(56, 60, 401 + v * 23)
	var rock: int = s.material(STONE)
	var brass: int = s.material(BRASS)
	var moss: int = s.material(TreeArt.MOSS)
	var glints: Array = []
	# Dovelas del arco apuntado: dos arcos de círculo con el centro en la jamba contraria
	for y: int in range(3, 32):
		for x: int in range(3, 53):
			var right: bool = x > 27
			var c := Vector2(18.0 if right else 37.5, 32.0)
			var d := Vector2(x, y) - c
			var dist: float = d.length()
			if dist < 21.5 or dist > 32.0 or (v == 1 and right and y < 17 - (x - 30) / 5 and x > 30):
				continue
			var ang: float = absf(d.angle_to(Vector2.UP)) * 26.0
			var stone: int = int(ang / 5.6)
			var lit: float = 0.50 + 0.10 * (PropSculpt.noise(stone, 1 if right else 0, v) - 0.5) * 2.0 + 0.10 * (PropSculpt.noise(x >> 1, y >> 1, v) - 0.5)
			lit += 0.18 if dist > 30.4 and not right else (-0.10 if right else 0.0)
			lit += -0.24 if dist < 23.2 else 0.0
			if fposmod(ang, 5.6) < 0.9:
				lit = 0.12
			s.put(x, y, rock, lit, 10.0)
	for side: int in range(2):
		var x: int = 5 if side == 0 else 40
		for r: int in range(4):
			var skew: int = (r + v) % 2
			s.block(x + skew, 31 + r * 5, 10 + (1 - skew), 5, rock, (0.54 if side == 0 else 0.42) + 0.06 * float(r % 2), 11.0)
		s.block(x - 2, 50, 15, 5, rock, 0.44, 14.0)
		s.block(x - 1, 48, 13, 3, rock, 0.60, 13.0)
		# Conducto de latón que sube por la jamba
		if v != 2 or side == 0:
			for y: int in range(22, 49):
				s.put(x + 3, y, brass, 0.58, 20.0)
				s.put(x + 4, y, brass, 0.26, 20.0)
			for y: int in [31, 44]:
				s.block(x - 1, y, 13, 3, brass, 0.48, 21.0)
				s.put(x + 1, y + 1, brass, 0.95, 22.0)
				s.put(x + 9, y + 1, brass, 0.80, 22.0)
		for i: int in range(3):
			var lit: Color = CYAN if (i + side + v) % 3 != 0 else GOLD
			glints.append([x + 8, 33 + i * 5, lit])
			glints.append([x + 8, 34 + i * 5, CYAN_D if lit == CYAN else GOLD_D])
			glints.append([x + 9, 34 + i * 5, lit])
	if v != 1: # clave con su medallón
		s.block(24, 2, 9, 10, brass, 0.52, 24.0)
		s.block(26, 4, 5, 6, rock, 0.18, 25.0)
		for g: Array in [[28, 5], [27, 6], [29, 6], [28, 7], [28, 8]]:
			glints.append([g[0], g[1], CYAN if int(g[1]) != 6 else CYAN_L])
	else:
		_rubble(s, 40, 50, 55, rock, 3)
		s.block(44, 53, 7, 5, rock, 0.55, 40.0)
	if v == 2:
		s.bite(51.0, 34.0, 4.0)
		s.bite(5.0, 41.0, 3.0)
	for i: int in range(4):
		s.crack([10, 44, 16, 36][i], [33, 36, 14, 12][i], 9, 0.1)
	s.moss(rock, moss, Rect2i(0, 0, 56, 30), 0.45, 2)
	s.moss(rock, moss, Rect2i(0, 44, 56, 14), 0.5)
	for x: int in [15, 21, 34, 40]:
		if s.has(x, 20):
			s.strand(x, 21, 5 + x % 4, moss)
	return s.paint(glints)


# --- Hierro y fuego --------------------------------------------------------------------------

static func _brazier(v: int) -> Array[Image]:
	var s := PropSculpt.new(24, 32, 503 + v * 29)
	var iron: int = s.material(IRON)
	var brass: int = s.material(BRASS)
	var coal: int = s.material(COAL)
	var rock: int = s.material(STONE)
	var bowl: int = [11, 16, 9][v] # fila del borde
	if v == 1: # pebetero de piedra
		s.block(5, 26, 14, 4, rock, 0.42, 6.0)
		s.block(8, 20, 8, 7, rock, 0.56, 5.0, 0.7)
		s.crack(12, 20, 7)
	else:
		var foot_y: int = 29
		for leg: Array in [[7, 3], [12, 12], [17, 21]]:
			s.limb(Vector2(leg[0], bowl + 6), Vector2(float(leg[0]) * 0.8 + float(leg[1]) * 0.2, 22), Vector2(leg[1], foot_y), 1.3, 1.0, iron, 5.0 if leg[0] == 12 else 3.0)
			s.put(leg[1], foot_y, iron, 0.8, 30.0)
		s.block(6, 22, 12, 2, iron, 0.55, 8.0)
		if v == 2: # cadenas
			for i: int in range(8):
				s.put(3 + i / 4, bowl + 3 + i, iron, 0.8 if i % 2 == 0 else 0.3, 20.0)
				s.put(20 - i / 4, bowl + 3 + i, iron, 0.7 if i % 2 == 0 else 0.2, 20.0)
	# Cuenco
	for y: int in range(bowl, bowl + 8):
		var t: float = float(y - bowl) / 8.0
		var half: float = 9.4 * sqrt(1.0 - t * t)
		for x: int in range(roundi(12.0 - half), roundi(12.0 + half)):
			var u: float = (float(x) - 12.0) / 9.4
			s.put(x, y, rock if v == 1 else iron, 0.56 - 0.34 * u - 0.32 * t + 0.10 * (PropSculpt.noise(x, y, v) - 0.5), 12.0)
	s.block(2, bowl, 20, 2, brass, 0.56, 14.0, 0.7)
	for x: int in [4, 8, 12, 16, 20]:
		s.put(x, bowl + 3, brass, 0.85, 14.0)
	for i: int in range(11): # brasas
		var x: int = 6 + s.rng.randi_range(0, 11)
		s.block(x, bowl - 1 - i % 3, 2, 2, coal, 0.42 + 0.08 * float(i % 4), 13.0)
	var glints: Array = []
	for f: int in range(4):
		var list: Array = []
		for i: int in range(5):
			list.append([5 + (i * 5 + f * 3) % 14, bowl - 1 - (i + f) % 2, COAL[4 if (i + f) % 3 == 0 else 3]])
			if v != 1:
				list.append([6 + i * 3, bowl + 5, COAL[3 if (i + f) % 2 == 0 else 2]]) # rendijas del cuenco
		glints.append(list)
	return _sheet(s.paint(), glints)


static func _pylon(v: int) -> Array[Image]:
	var s := PropSculpt.new(28, 50, 601 + v * 31)
	var dark: int = s.material(OBSIDIAN)
	var brass: int = s.material(BRASS)
	var iron: int = s.material(IRON)
	s.block(4, 42, 20, 4, iron, 0.40, 14.0)
	s.block(6, 39, 16, 4, dark, 0.56, 13.0)
	for x: int in [6, 21]:
		s.put(x, 43, brass, 0.9, 30.0)
	for y: int in range(11, 40): # aguja de obsidiana con raíles
		var half: float = 2.4 + 3.0 * float(y - 11) / 28.0
		for x: int in range(roundi(14.0 - half), roundi(14.0 + half)):
			var u: float = (float(x) - 14.0) / half
			s.put(x, y, dark, 0.52 - 0.34 * u + 0.14 * (PropSculpt.noise(x, y >> 1, v) - 0.5), 8.0)
		s.put(roundi(14.0 - half) - 1, y, brass, 0.74 if y % 5 != 0 else 0.3, 9.0)
		s.put(roundi(14.0 + half), y, brass, 0.36, 9.0)
	var rings: Array[int] = [33, 25, 17]
	for i: int in range(3):
		if v == 1 and i == 1: # un anillo reventado, con los cables fuera
			s.limb(Vector2(18, 25), Vector2(23, 26), Vector2(23, 32), 0.6, 0.6, brass, 20.0)
			s.limb(Vector2(18, 27), Vector2(21, 30), Vector2(20, 35), 0.6, 0.6, iron, 20.0)
			continue
		var wide: int = 14 - i * 2
		s.block(14 - wide / 2, rings[i], wide, 4, brass, 0.58, 15.0, 0.9)
	if v == 2: # contrafuertes
		s.limb(Vector2(4, 42), Vector2(7, 32), Vector2(11, 27), 1.4, 1.0, iron, 6.0)
		s.limb(Vector2(24, 42), Vector2(21, 32), Vector2(17, 27), 1.4, 1.0, iron, 6.0)
	# Toro de la bobina y esfera de descarga
	for y: int in range(1, 14):
		for x: int in range(5, 23):
			var ring := Vector2((float(x) - 13.5) / 7.6, (float(y) - 10.0) / 3.0)
			if ring.length() <= 1.0:
				s.put(x, y, brass, 0.54 - 0.30 * ring.x - 0.42 * ring.y, 18.0)
			var ball := Vector2((float(x) - 13.5) / 3.7, (float(y) - 5.0) / 3.7)
			if ball.length() <= 1.0:
				s.put(x, y, iron, 0.56 - 0.34 * ball.x - 0.36 * ball.y, 24.0)
	var glints: Array = []
	for f: int in range(4):
		var list: Array = []
		for i: int in range(3):
			if v == 1 and i == 1:
				if f % 2 == 0:
					list.append_array([[20, 35, CYAN_L], [21, 36, CYAN], [19, 37, CYAN]])
				continue
			var lit: bool = f == i or (f == 3 and i == 2)
			var half: int = 6 - i
			for x: int in range(14 - half, 14 + half):
				list.append([x, rings[i] + 1, CYAN_L if lit and absi(x - 14) < 4 else (CYAN if lit or x % 2 == 0 else CYAN_D)])
		for p: Array in [[12, 4], [13, 4], [14, 4], [12, 3], [13, 3], [11, 5], [12, 5], [13, 5], [13, 6]]:
			list.append([p[0], p[1], CYAN_L if f == 3 or int(p[1]) == 4 else CYAN])
		var arc: Array = [[[5, 7], [4, 6], [4, 4], [3, 3]], [[23, 8], [24, 6], [23, 5], [25, 3]], [[9, 14], [7, 15], [8, 17], [6, 18]], [[17, 3], [19, 2], [20, 3], [22, 1]]][(f + v) % 4]
		for p: Array in arc:
			list.append([p[0], p[1], CYAN])
		glints.append(list)
	return _sheet(s.paint(), glints)


static func _forge(v: int) -> Array[Image]:
	var s := PropSculpt.new(44, 46, 701 + v * 37)
	var rock: int = s.material([Color("#141014"), Color("#28201f"), Color("#40332f"), Color("#5e4c44"), Color("#806a5c"), Color("#a8907c")])
	var iron: int = s.material(IRON)
	var brass: int = s.material(BRASS)
	# Hogar de sillares y campana de hierro
	s.block(3, 37, 34, 5, rock, 0.40, 12.0)
	for r: int in range(4):
		for i: int in range(5):
			s.block(4 + i * 6 + (r % 2) * 2, 19 + r * 5, 6, 5, rock, 0.46 + 0.10 * PropSculpt.noise(i, r, v), 10.0)
	for y: int in range(8, 20):
		var half: float = 6.0 + 10.0 * pow(float(y - 8) / 11.0, 1.4)
		for x: int in range(roundi(20.0 - half), roundi(20.0 + half)):
			var u: float = (float(x) - 20.0) / half
			s.put(x, y, iron, 0.56 - 0.32 * u + 0.10 * (PropSculpt.noise(x >> 1, y, v) - 0.5), 13.0)
	s.block(14, 1, 12, 8, iron, 0.46, 12.0, 0.8)
	s.block(13, 1, 14, 2, brass, 0.56, 14.0, 0.7)
	s.block(4, 18, 32, 2, brass, 0.54, 15.0, 0.5)
	for x: int in [7, 13, 20, 27, 33]:
		s.put(x, 15, brass, 0.9, 16.0)
	# Boca
	for y: int in range(22, 38):
		var half: float = 7.6 if y > 28 else 7.6 * sqrt(maxf(0.0, 1.0 - pow(float(29 - y) / 7.5, 2.0)))
		for x: int in range(roundi(20.0 - half), roundi(20.0 + half)):
			s.put(x, y, rock, 0.0, 20.0)
	if v == 0: # yunque en su tajo
		s.block(36, 34, 5, 8, rock, 0.36, 24.0)
		s.block(34, 30, 9, 3, iron, 0.68, 26.0)
		s.block(36, 33, 5, 2, iron, 0.36, 26.0)
	else: # fuelle y tubo
		s.limb(Vector2(39, 40), Vector2(41, 26), Vector2(35, 16), 1.8, 1.8, brass, 24.0, 0.8)
		s.block(35, 35, 8, 7, iron, 0.48, 26.0, 0.6)
	s.crack(9, 24, 12)
	s.crack(31, 21, 9)
	var glints: Array = []
	for f: int in range(4):
		var list: Array = []
		for y: int in range(23, 38):
			var half: float = 6.6 if y > 28 else 6.6 * sqrt(maxf(0.0, 1.0 - pow(float(29 - y) / 6.5, 2.0)))
			for x: int in range(roundi(20.0 - half), roundi(20.0 + half)):
				var heat: float = float(y - 23) / 14.0 * 1.15 - absf(float(x) - 19.5) * 0.055 + 0.34 * (PropSculpt.noise(x >> 1, (y + f * 3) >> 1, 7) - 0.5)
				list.append([x, y, COAL[clampi(int(heat * 6.0), 0, 5)]])
		for x: int in [15, 20, 24]: # rejas
			for y: int in range(25, 38):
				list.append([x, y, IRON[1]])
		for x: int in range(9, 32, 3): # calor por las juntas
			list.append([x + (f % 2), 38, COAL[2 + (x + f) % 2]])
		for i: int in range(3):
			list.append([15 + (i * 5 + f * 3) % 10, (i * 2 + f) % 3, COAL[3 + i % 2]])
		glints.append(list)
	return _sheet(s.paint(), glints)


static func _lamp(v: int) -> Array[Image]:
	var s := PropSculpt.new(22, 50, 811 + v * 41)
	var iron: int = s.material(IRON)
	var brass: int = s.material(BRASS)
	var hx: int = 14 if v == 1 else 10 # eje del farol
	s.block(5, 45, 11, 3, iron, 0.36, 10.0)
	s.block(7, 42, 7, 3, iron, 0.54, 11.0, 0.7)
	for y: int in range(4 if v == 1 else 17, 43): # fuste retorcido
		s.put(9, y, iron, 0.80 if y % 4 != 0 else 0.45, 8.0)
		s.put(10, y, iron, 0.50 if y % 4 != 1 else 0.70, 8.0)
		s.put(11, y, iron, 0.22, 8.0)
	s.block(8, 29, 5, 2, brass, 0.62, 12.0, 0.6)
	s.limb(Vector2(8, 41), Vector2(4, 40), Vector2(4, 44), 0.6, 0.6, iron, 9.0)
	s.limb(Vector2(12, 41), Vector2(17, 40), Vector2(16, 44), 0.6, 0.6, iron, 9.0)
	if v == 1: # brazo con el farol colgando
		s.limb(Vector2(10, 5), Vector2(14, 1), Vector2(18, 4), 0.7, 0.7, iron, 9.0)
		s.limb(Vector2(10, 12), Vector2(13, 9), Vector2(13, 4), 0.6, 0.6, iron, 7.0)
	else:
		s.limb(Vector2(9, 24), Vector2(4, 23), Vector2(5, 18), 0.6, 0.6, brass, 9.0)
		s.limb(Vector2(11, 24), Vector2(16, 23), Vector2(15, 18), 0.6, 0.6, brass, 9.0)
	var y0: int = 6 if v == 1 else 4
	# Farol: tejadillo, montantes y base
	for i: int in range(3):
		s.block(hx - 1 - i * 2, y0 + i, 3 + i * 4, 1, brass, 0.70 - 0.12 * float(i), 20.0)
	s.put(hx, y0 - 1, brass, 0.95, 20.0)
	for y: int in range(y0 + 3, y0 + 13):
		for x: int in range(hx - 4, hx + 5):
			s.put(x, y, brass, 0.70 if x == hx - 4 else (0.24 if x == hx + 4 else 0.9), 18.0)
	s.block(hx - 5, y0 + 13, 11, 2, brass, 0.52, 20.0)
	if v == 2: # abollado, con un cristal roto
		s.crack(10, 33, 6)
		s.block(6, 34, 3, 4, iron, 0.6, 14.0)
	var glints: Array = []
	for f: int in range(4):
		var list: Array = []
		for y: int in range(y0 + 3, y0 + 13):
			for x: int in range(hx - 3, hx + 4):
				var d: float = Vector2(float(x - hx) * 1.1, float(y - y0 - 9 - (f % 2))).length()
				var c: Color = Color("#fffbe2") if d < 1.9 else (Color("#ffe08e") if d < 3.6 else (Color("#f0a848") if d < 5.4 else Color("#a8642a")))
				if v == 2 and x > hx and y < y0 + 7 - (x - hx) / 2:
					c = Color("#2a1a18")
				list.append([x, y, c])
		for y: int in range(y0 + 3, y0 + 13): # cruceta
			list.append([hx + 2 if v != 2 else hx - 2, y, BRASS[1]])
		glints.append(list)
	return _sheet(s.paint(), glints)


# --- Hielo -----------------------------------------------------------------------------------

static func _ice_spire(v: int) -> Array[Image]:
	var size := Vector2i(38, 34 if v == 3 else 56)
	var s := PropSculpt.new(size.x, size.y, 907 + v * 43)
	var rock: int = s.material(STONE)
	var ice: int = s.material(ICE)
	var snow: int = s.material(SNOW)
	var y1: float = float(size.y) - 7.0
	var sets: Array = [
		[[19, 0, 21, 3, 6.4, 12], [11, 1, 5, 25, 4.0, 14], [28, 1, 33, 20, 4.2, 13], [15, 2, 13, 34, 2.6, 17], [24, 2, 26, 37, 2.4, 17]],
		[[15, 0, 9, 5, 5.6, 12], [24, 0, 29, 11, 5.2, 13], [19, 2, 20, 28, 3.4, 16], [8, 2, 4, 33, 2.6, 15], [31, 2, 35, 35, 2.4, 15]],
		[[21, 0, 28, 4, 6.2, 12], [12, 1, 10, 18, 4.6, 13], [6, 2, 3, 32, 2.8, 15], [27, 2, 33, 31, 3.0, 16], [17, 2, 17, 36, 2.4, 17]],
		[[19, 0, 20, 5, 5.8, 12], [10, 1, 5, 14, 3.4, 14], [28, 1, 33, 12, 3.6, 13], [15, 2, 13, 18, 2.2, 17]],
	]
	s.limb(Vector2(5, y1), Vector2(19, y1 - 2.0), Vector2(33, y1), 4.0, 4.0, rock, 2.0, 0.2)
	for c: Array in sets[v]:
		s.prism(Vector2(c[0], y1 + float(c[1])), Vector2(c[2], c[3]), c[4], ice, c[5], 0.34 if float(c[4]) > 5.0 else 0.42)
	s.moss(rock, snow, Rect2i(0, int(y1) - 6, 38, 12), 0.9, 2)
	for i: int in range(12): # nieve prendida al pie
		var x: int = s.rng.randi_range(4, 32)
		s.block(x, int(y1) + s.rng.randi_range(0, 2), s.rng.randi_range(2, 4), 2, snow, 0.72, 30.0, 0.0, 0.1)
	if v == 1:
		s.bite(29.0, 11.0, 3.4)
	var base: Image = s.paint()
	var glints: Array = []
	for f: int in range(4):
		var list: Array = []
		var band: int = int(y1) - 6 - f * (6 if v == 3 else 11)
		for x: int in range(size.x): # un destello que sube por las caras
			for k: int in range(2):
				var y: int = band - x / 3 + 6 + k
				if s.has(x, y) and base.get_pixel(x, y).b > 0.55 and PropSculpt.noise(x, k, v) > 0.35:
					list.append([x, y, ICE[5]])
		var tip: Array = sets[v][f % (sets[v] as Array).size()]
		for d: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			list.append([int(tip[2]) + d.x, int(tip[3]) + 1 + d.y, ICE[5] if d == Vector2i.ZERO else ICE[4]])
		glints.append(list)
	return _sheet(base, glints)


# --- Madera ----------------------------------------------------------------------------------

static func _stave_barrel(s: PropSculpt, cx: float, y0: int, tall: int, half: float, wood: int, iron: int, z: float) -> void:
	for y: int in range(y0, y0 + tall):
		var t: float = (float(y - y0) + 0.5) / float(tall) * 2.0 - 1.0
		var r: float = half * (1.0 - 0.18 * t * t)
		var hoop: bool = absf(absf(t) - 0.56) < 0.10
		for x: int in range(roundi(cx - r), roundi(cx + r)):
			var u: float = (float(x) + 0.5 - cx) / r
			var stave: int = floori((asin(clampf(u, -1.0, 1.0)) + 1.6) * 2.4)
			var lit: float = 0.54 - 0.32 * u - 0.16 * u * u + 0.16 * (PropSculpt.noise(stave, 0, int(cx)) - 0.5) + 0.08 * (PropSculpt.noise(x, y >> 2, 3) - 0.5)
			if fposmod((asin(clampf(u, -1.0, 1.0)) + 1.6) * 2.4, 1.0) < 0.22:
				lit -= 0.18
			s.put(x, y, iron if hoop else wood, lit + (0.06 if hoop else 0.0), z)
	for x: int in range(roundi(cx - half * 0.82), roundi(cx + half * 0.82)): # tapa
		for y: int in range(y0 - 1, y0 + 3):
			var d: float = Vector2((float(x) + 0.5 - cx) / (half * 0.84), (float(y) - float(y0) - 0.5) / 2.0).length()
			if d <= 1.0:
				s.put(x, y, wood, 0.86 if d > 0.72 else (0.40 if x % 3 != 0 else 0.24), z + 1.0)


static func _barrel(v: int, _f: int) -> Image:
	var s := PropSculpt.new(22, 26, 1009 + v * 47)
	var wood: int = s.material(WOOD)
	var iron: int = s.material(IRON)
	var glorp: int = s.material([Color("#0f3a34"), Color("#1c6a58"), Color("#36a884"), Color("#7ce6b4"), Color("#dcffe6")])
	_stave_barrel(s, 11.0, 4, 19, 8.0, wood, iron, 10.0)
	match v:
		0:
			s.block(14, 13, 3, 2, iron, 0.7, 20.0) # espita
			s.put(15, 15, iron, 0.3, 20.0)
		1: # abierto y lleno de glorp, que rebosa
			for x: int in range(5, 17):
				for y: int in range(3, 6):
					if Vector2((float(x) - 10.5) / 6.0, float(y) - 4.0).length() < 1.1:
						s.put(x, y, glorp, 0.55 + 0.05 * float((x * 3 + y) % 7) - 0.04 * float(y), 20.0)
			for d: Array in [[6, 9], [7, 6], [13, 12], [14, 8]]:
				for y: int in range(5, 5 + int(d[1])):
					s.put(d[0], y, glorp, 0.62 if y < 3 + int(d[1]) else 0.9, 20.0)
		2: # duelas rotas
			s.bite(16.0, 8.0, 3.2)
			for y: int in range(9, 16):
				s.put(13, y, wood, 0.05, 20.0)
				s.put(14, y, wood, 0.0, 20.0)
			s.limb(Vector2(18, 23), Vector2(19, 18), Vector2(20, 13), 0.9, 0.7, wood, 24.0)
		3: # precintado con cuerda
			for y: int in range(4, 22):
				s.put(9 + (y % 2), y, wood, 0.95 if y % 2 == 0 else 0.6, 20.0)
			s.block(8, 12, 5, 3, wood, 0.92, 22.0)
	s.crack(7, 8, 9)
	return s.paint()


static func _crate(s: PropSculpt, x: int, y: int, size: int, wood: int, iron: int, z: float, mode: int) -> void:
	s.block(x, y, size, 4, wood, 0.74, z)
	for i: int in range(size / 3 + 1): # tablas del frente
		var wide: int = mini(3, size - i * 3)
		if wide > 0:
			s.block(x + i * 3, y + 4, wide, size - 4, wood, 0.40 + 0.12 * PropSculpt.noise(i, y, mode), z)
	s.block(x, y + 4, size, 2, wood, 0.60, z + 1.0)
	s.block(x, y + size - 2, size, 2, wood, 0.50, z + 1.0)
	if mode % 2 == 0: # aspa
		for i: int in range(size - 8):
			s.put(x + 3 + i * (size - 6) / maxi(1, size - 8), y + size - 3 - i, wood, 0.74, z + 1.0)
			s.put(x + 4 + i * (size - 6) / maxi(1, size - 8), y + size - 3 - i, wood, 0.30, z + 1.0)
	for c: Array in [[0, 4], [size - 3, 4], [0, size - 3], [size - 3, size - 3]]: # cantoneras
		s.block(x + int(c[0]), y + int(c[1]), 3, 3, iron, 0.56, z + 2.0)


static func _crates(v: int, _f: int) -> Image:
	var s := PropSculpt.new(32, 34, 1103 + v * 53)
	var wood: int = s.material(WOOD)
	var iron: int = s.material(IRON)
	var cloth: int = s.material([Color("#1c2a2c"), Color("#2e4a46"), Color("#48705e"), Color("#74987a"), Color("#a8c49a")])
	match v:
		0:
			_crate(s, 7, 2, 14, wood, iron, 5.0, 1)
			_crate(s, 1, 14, 16, wood, iron, 10.0, 0)
			_crate(s, 17, 17, 13, wood, iron, 12.0, 1)
		1: # una abierta, con paja y chatarra
			_crate(s, 13, 6, 16, wood, iron, 5.0, 2)
			_crate(s, 2, 13, 17, wood, iron, 10.0, 1)
			s.block(4, 14, 13, 3, wood, 0.08, 14.0)
			for i: int in range(12):
				s.put(4 + s.rng.randi_range(0, 12), 12 + s.rng.randi_range(0, 3), wood, 0.95, 15.0)
			s.limb(Vector2(8, 15), Vector2(9, 11), Vector2(7, 7), 1.2, 1.0, iron, 16.0)
			s.block(21, 23, 8, 7, wood, 0.55, 12.0)
		2: # lona atada
			_crate(s, 3, 12, 18, wood, iron, 10.0, 2)
			_crate(s, 19, 18, 12, wood, iron, 12.0, 0)
			for x: int in range(2, 22):
				var fold: float = sin(float(x) * 0.9) * 0.16
				for y: int in range(8 + absi(x - 11) / 5, 17 + int(2.0 * sin(float(x) * 0.7))):
					s.put(x, y, cloth, 0.62 - 0.03 * float(y - 8) + fold, 20.0)
			for y: int in range(8, 28):
				s.put(11, y, wood, 0.9 if y % 2 == 0 else 0.5, 22.0)
		3: # reventada
			_crate(s, 11, 4, 13, wood, iron, 5.0, 2)
			_crate(s, 5, 14, 17, wood, iron, 10.0, 1)
			s.bite(20.0, 20.0, 3.6)
			for y: int in range(18, 25):
				for x: int in range(16, 21):
					if not s.has(x, y):
						s.put(x, y, wood, 0.0, 12.0)
			s.limb(Vector2(19, 31), Vector2(24, 29), Vector2(30, 30), 1.0, 0.9, wood, 24.0)
			s.limb(Vector2(22, 29), Vector2(25, 25), Vector2(28, 21), 0.9, 0.8, wood, 23.0)
	return s.paint()


# --- Matojos ---------------------------------------------------------------------------------

static func _bush(v: int) -> Array[Image]:
	var out: Array[Image] = []
	for f: int in range(4):
		var s := PropSculpt.new(34, 28, 1201 + v * 59)
		var twig: int = s.material(TWIG)
		var sway: float = [0.0, 1.0, 0.0, -1.0][f]
		var count: int = [9, 7, 11, 6][v]
		var wide: float = [13.0, 10.0, 14.0, 12.0][v]
		var tall: float = [17.0, 21.0, 12.0, 18.0][v]
		for i: int in range(count):
			var u: float = (float(i) + 0.5) / float(count) * 2.0 - 1.0
			var tip := Vector2(17.0 + u * wide * s.rng.randf_range(0.8, 1.0) + sway * 0.9, 24.0 - tall * sqrt(1.0 - 0.72 * u * u) * s.rng.randf_range(0.72, 1.0))
			var mid := Vector2(17.0 + u * wide * 0.72 + (3.0 if v == 3 else 0.0), 24.0 - tall * 0.34)
			var z: float = 6.0 - absf(u) * 4.0
			s.limb(Vector2(17.0 + u * 3.5, 24), mid, tip, 0.95, 0.4, twig, z)
			for k: int in range(3): # espinas
				var t: float = 0.45 + 0.2 * float(k)
				var at: Vector2 = Vector2(17.0 + u * 3.5, 24).lerp(mid, t).lerp(mid.lerp(tip, t), t)
				s.limb(at, at + Vector2(1.5, -1.0), at + Vector2(3.4 * (1.0 if (i + k) % 2 == 0 else -1.0) + sway * 0.5, -3.0), 0.5, 0.4, twig, z - 0.5)
		s.limb(Vector2(11, 25), Vector2(17, 24), Vector2(23, 25), 1.4, 1.2, twig, 2.0)
		out.append(s.paint([], Color("#2a1c24")))
	return out
