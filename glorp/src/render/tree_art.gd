class_name TreeArt
extends RefCounted
## Árboles: los viejos del Páramo de Esporas (prop_tree) y los mangles de la Ciénaga (prop_mangrove).
## Cada variante es una silueta distinta, no el mismo dibujo retocado. Ver PropSculpt y PropVariants.

const BARK: Array = [Color("#17131d"), Color("#2a2028"), Color("#433234"), Color("#634a43"), Color("#8a6a58"), Color("#b59678")]
const ASHEN: Array = [Color("#16151f"), Color("#292832"), Color("#413f48"), Color("#605c60"), Color("#8a857f"), Color("#b9b3a3")]
const CHAR: Array = [Color("#0d0b12"), Color("#1a161e"), Color("#2a2328"), Color("#40343a"), Color("#5e4d4c")]
const TEAL: Array = [Color("#0b1a24"), Color("#11303a"), Color("#1b4a4b"), Color("#2c6a5c"), Color("#4d9070"), Color("#8cc08a")]
const OLIVE: Array = [Color("#11191d"), Color("#1c3029"), Color("#304a2f"), Color("#4d6a38"), Color("#788f48"), Color("#b0b86a")]
const RUST: Array = [Color("#1a131e"), Color("#322028"), Color("#4e2f2c"), Color("#6f4433"), Color("#946240"), Color("#bd9160")]
const MIST: Array = [Color("#111a2a"), Color("#1d3043"), Color("#2f4c5e"), Color("#4a6d78"), Color("#76998f"), Color("#b3ccae")]
const MOSS: Array = [Color("#16291f"), Color("#21402c"), Color("#345a36"), Color("#527a42"), Color("#7f9c56")]
const SPORE: Color = Color("#7feedb")
const SPORE_D: Color = Color("#2f9c98")
const AMBER: Color = Color("#ffb347")
const AMBER_D: Color = Color("#b0561e")

const TREES: Array[Dictionary] = [
	{"size": Vector2i(76, 82), "foot": 7.0, "shadow": Vector2(3.9, 2.0)}, # 0 roble ancho
	{"size": Vector2i(70, 86), "foot": 7.0, "shadow": Vector2(3.2, 1.8)}, # 1 partido por un rayo
	{"size": Vector2i(76, 74), "foot": 7.0, "shadow": Vector2(3.6, 1.8)}, # 2 inclinado
	{"size": Vector2i(68, 88), "foot": 7.0, "shadow": Vector2(3.0, 1.7)}, # 3 medio muerto
	{"size": Vector2i(74, 84), "foot": 7.0, "shadow": Vector2(3.7, 1.9)}, # 4 gemelo
	{"size": Vector2i(100, 108), "foot": 9.0, "shadow": Vector2(5.2, 2.6)}, # 5 colosal
	{"size": Vector2i(58, 94), "foot": 7.0, "shadow": Vector2(2.9, 1.7)}, # 6 alto por pisos
	{"size": Vector2i(58, 70), "foot": 6.0, "shadow": Vector2(2.4, 1.5), "sway": false}, # 7 seco
	{"size": Vector2i(46, 52), "foot": 5.0, "shadow": Vector2(2.3, 1.4)}, # 8 menor, rechoncho
	{"size": Vector2i(44, 50), "foot": 5.0, "shadow": Vector2(2.1, 1.3)}, # 9 menor, ladeado
	{"size": Vector2i(38, 56), "foot": 5.0, "shadow": Vector2(1.9, 1.3)}, # 10 menor, estrecho
	{"size": Vector2i(34, 28), "foot": 5.0, "shadow": Vector2(1.9, 1.2), "sway": false}, # 11 tocón
]


const MANGROVES: Array[Dictionary] = [
	{"size": Vector2i(70, 74), "foot": 6.0, "shadow": Vector2(3.6, 1.9)}, # 0 ancho sobre zancos
	{"size": Vector2i(62, 80), "foot": 6.0, "shadow": Vector2(3.0, 1.7)}, # 1 alto y ladeado
	{"size": Vector2i(74, 66), "foot": 6.0, "shadow": Vector2(3.8, 1.9)}, # 2 dos copas sobre un puente de raíz
	{"size": Vector2i(46, 48), "foot": 5.0, "shadow": Vector2(2.4, 1.4)}, # 3 joven
]
const WETBARK: Array = [Color("#14131a"), Color("#262324"), Color("#40372f"), Color("#5e4f3c"), Color("#85704e"), Color("#b0986a")]
const BOG: Array = [Color("#0c1a1e"), Color("#143028"), Color("#22492f"), Color("#3a6a38"), Color("#628f42"), Color("#a4bf5c")]


static func register_variants() -> void:
	PropVariants.register("prop_tree", TREES.size(), _tree, {
		"flip": false, "tone": 0.07, "tall": true, "sway": true, "low": 11, "each": TREES,
		"weights": [1.0, 0.9, 1.0, 0.9, 0.8, 0.22, 1.0, 0.5, 0.45, 0.45, 0.45, 0.12],
		"zones": {"hub": [8, 9, 10]},
	})
	PropVariants.register("prop_mangrove", MANGROVES.size(), _mangrove, {
		"flip": false, "tone": 0.06, "tall": true, "sway": true, "frames": 4, "sheet": true, "low": 3, "each": MANGROVES,
	})


static func _tree(variant: int, _frame: int) -> Image:
	var size: Vector2i = TREES[variant]["size"]
	var s := PropSculpt.new(size.x, size.y, 9001 + variant * 77)
	match variant:
		0: return _oak(s)
		1: return _struck(s)
		2: return _leaning(s)
		3: return _half_dead(s)
		4: return _twin(s)
		5: return _colossus(s)
		6: return _tiers(s)
		7: return _bare(s)
		8: return _squat(s)
		9: return _bent(s)
		10: return _narrow(s)
	return _stump(s)


## Raíces que agarran el suelo alrededor de (cx, y): `spread` a cada lado.
static func _roots(s: PropSculpt, cx: float, y: float, spread: float, thick: float, bark: int, amount: int = 5) -> void:
	for i: int in range(amount):
		var u: float = float(i) / float(amount - 1) * 2.0 - 1.0
		var side: float = absf(u)
		var reach: float = u * spread * s.rng.randf_range(0.80, 1.12)
		var drop: float = 4.4 - side * 5.6 + s.rng.randf_range(-0.6, 0.8)
		var start := Vector2(cx + u * thick * 0.62, y - thick * lerpf(1.0, 1.7, side))
		s.limb(start, Vector2(cx + reach * 0.52, y - thick * 0.25 * side), Vector2(cx + reach, y + drop), thick * 0.56, 0.9, bark, 11.0 - side * 6.0, 0.25)
		# Horquilla: la raíz se abre antes de hundirse
		if side > 0.3 and thick > 4.5:
			var fork := Vector2(cx + reach * 0.62, y - thick * 0.05 + drop * 0.4)
			s.limb(fork, fork + Vector2(u * 3.0, 1.5), fork + Vector2(u * spread * 0.22, 4.0 - side), thick * 0.24, 0.6, bark, 9.0 - side * 6.0)


## Esporas frías prendidas en la sombra de la copa: pocas y con su halo.
static func _spores(s: PropSculpt, at: Array[Vector2i], warm: bool = false) -> Array:
	var out: Array = []
	for p: Vector2i in at:
		if s.has(p.x, p.y):
			out.append([p.x, p.y, AMBER if warm else SPORE])
			for d: Vector2i in [Vector2i.LEFT, Vector2i.DOWN]:
				if s.has(p.x + d.x, p.y + d.y):
					out.append([p.x + d.x, p.y + d.y, AMBER_D if warm else SPORE_D])
	return out


## Repisa de hongos en el tronco.
static func _shelf(s: PropSculpt, x: int, y: int, wide: int, m: int) -> void:
	for i: int in range(wide):
		s.put(x + i, y, m, 0.92, 600.0)
		if i > 0 and i < wide - 1:
			s.put(x + i, y + 1, m, 0.30, 600.0)


static func _oak(s: PropSculpt) -> Image:
	var bark: int = s.material(BARK)
	var leaf: int = s.material(TEAL)
	var moss: int = s.material(MOSS)
	_roots(s, 37.0, 73.0, 21.0, 7.0, bark, 6)
	s.limb(Vector2(37, 66.2), Vector2(33, 58), Vector2(38, 42), 8.2, 5.8, bark, 4.0, 0.16)
	s.limb(Vector2(38, 48), Vector2(28, 40), Vector2(13, 33), 4.4, 2.0, bark, 3.0, 0.2)
	s.limb(Vector2(39, 42.6), Vector2(50, 42), Vector2(63, 31), 4.6, 2.0, bark, 2.0, -0.2)
	s.limb(Vector2(38, 44), Vector2(38, 34), Vector2(42, 20), 4.6, 2.0, bark, 2.0, 0.2)
	s.limb(Vector2(22, 38), Vector2(17, 40), Vector2(12, 45), 1.8, 0.8, bark, 3.0)
	s.leaves(37, 17, 22, 12, leaf, 5.6, 20.0, 0.03)
	s.leaves(16, 28, 10.5, 8.5, leaf, 5.0, 24.0)
	s.leaves(60, 27, 10, 8.5, leaf, 5.0, 24.0, -0.06)
	s.leaves(38, 31, 13, 5.5, leaf, 4.6, 28.0, -0.04)
	s.shade_under(leaf, bark, 16)
	s.knot(35.5, 59.0, 2.2, 3.2, bark)
	s.moss(bark, moss, Rect2i(14, 60, 48, 22), 0.55)
	for i: int in range(5):
		s.strand([9, 20, 30, 55, 66][i], [36, 36, 36, 35, 34][i], [7, 9, 5, 8, 6][i], moss)
	_shelf(s, 40, 55, 5, moss)
	_shelf(s, 41, 60, 4, moss)
	return s.paint(_spores(s, [Vector2i(24, 33), Vector2i(47, 35), Vector2i(66, 31)]))


static func _struck(s: PropSculpt) -> Image:
	var bark: int = s.material(BARK)
	var burnt: int = s.material(CHAR)
	var leaf: int = s.material(OLIVE)
	var moss: int = s.material(MOSS)
	_roots(s, 34.0, 77.0, 20.0, 6.6, bark, 5)
	# Mitad viva, vencida a la izquierda; mitad quemada, en astillas
	s.limb(Vector2(32, 71.5), Vector2(29, 60), Vector2(21, 40), 6.8, 4.4, bark, 5.0, 0.14)
	s.limb(Vector2(37, 72.5), Vector2(40, 58), Vector2(47, 34), 5.8, 3.4, burnt, 4.0, -0.12)
	s.limb(Vector2(47, 36), Vector2(49, 26), Vector2(51, 9), 3.2, 0.5, burnt, 4.0)
	s.limb(Vector2(46, 40), Vector2(45, 30), Vector2(43, 19), 2.2, 0.4, burnt, 3.0)
	s.limb(Vector2(46, 42), Vector2(56, 38), Vector2(64, 25), 2.6, 0.5, burnt, 3.0)
	s.limb(Vector2(57, 35), Vector2(62, 36), Vector2(67, 33), 1.2, 0.4, burnt, 3.0)
	s.limb(Vector2(22, 44), Vector2(14, 38), Vector2(8, 34), 2.6, 1.0, bark, 4.0)
	s.limb(Vector2(22, 42), Vector2(24, 32), Vector2(28, 24), 3.0, 1.2, bark, 4.0)
	s.leaves(21, 24, 13.5, 11, leaf, 5.4, 20.0, 0.02)
	s.leaves(12, 34, 6.5, 6, leaf, 4.4, 24.0)
	s.leaves(29, 35, 6.5, 5, leaf, 4.2, 25.0, -0.06)
	s.shade_under(leaf, bark, 14)
	# La grieta por la que entró el rayo, aún caliente
	var glints: Array = []
	var x: int = 36
	for y: int in range(45, 76):
		x += [0, 0, 1, -1, 0, -1, 1][(y * 5) % 7]
		s.put(x, y, burnt, 0.0, 600.0)
		s.put(x + 1, y, burnt, 0.0, 600.0)
		if y % 6 < 3 and y > 52:
			glints.append([x, y, AMBER if y % 6 == 1 else AMBER_D])
	s.moss(bark, moss, Rect2i(8, 62, 30, 24), 0.6)
	s.strand(7, 40, 8, moss)
	s.strand(24, 39, 7, moss)
	return s.paint(glints)


static func _leaning(s: PropSculpt) -> Image:
	var bark: int = s.material(ASHEN)
	var leaf: int = s.material(MIST)
	var moss: int = s.material(MOSS)
	_roots(s, 20.0, 65.0, 16.0, 6.4, bark, 5)
	s.limb(Vector2(20, 59), Vector2(22, 46), Vector2(45, 33), 7.4, 4.4, bark, 4.0, 0.18)
	s.limb(Vector2(44, 34), Vector2(56, 28), Vector2(67, 28), 4.0, 1.6, bark, 3.0, 0.2)
	s.limb(Vector2(38, 37), Vector2(40, 26), Vector2(36, 15), 3.4, 1.4, bark, 3.0)
	s.limb(Vector2(27, 45), Vector2(18, 38), Vector2(10, 37), 2.6, 0.6, bark, 3.0)
	s.limb(Vector2(15, 38), Vector2(11, 34), Vector2(9, 29), 1.2, 0.4, bark, 3.0)
	# La rama que se apoya en el suelo
	s.limb(Vector2(50, 32), Vector2(58, 44), Vector2(60, 66), 2.8, 1.8, bark, 2.0, 0.2)
	s.leaves(42, 15, 19, 10, leaf, 5.4, 20.0, 0.03)
	s.leaves(60, 23, 9.5, 8, leaf, 4.8, 24.0, -0.02)
	s.leaves(29, 23, 8, 5.5, leaf, 4.4, 24.0)
	s.leaves(50, 28, 9, 4.5, leaf, 4.2, 27.0, -0.08)
	s.shade_under(leaf, bark, 14)
	s.knot(24.0, 50.0, 2.6, 2.4, bark)
	s.moss(bark, moss, Rect2i(4, 34, 64, 40), 0.62, 2)
	for i: int in range(5):
		s.strand([33, 44, 52, 66, 70][i], [36, 35, 34, 32, 30][i], [10, 13, 9, 11, 7][i], moss)
	return s.paint(_spores(s, [Vector2i(37, 27), Vector2i(56, 31), Vector2i(27, 28)]))


static func _half_dead(s: PropSculpt) -> Image:
	var bark: int = s.material(ASHEN)
	var leaf: int = s.material(RUST)
	var moss: int = s.material(MOSS)
	_roots(s, 34.0, 79.0, 19.0, 6.6, bark, 6)
	s.limb(Vector2(34, 73), Vector2(38, 60), Vector2(32, 38), 7.4, 4.8, bark, 4.0, -0.15)
	s.limb(Vector2(33, 42), Vector2(26, 30), Vector2(20, 18), 3.8, 1.6, bark, 3.0, 0.2)
	s.limb(Vector2(34, 46), Vector2(22, 44), Vector2(11, 34), 3.0, 1.2, bark, 3.0)
	# Lado muerto: garras contra el cielo
	s.limb(Vector2(33, 41), Vector2(41, 28), Vector2(39, 6), 3.8, 0.5, bark, 4.0, 0.2)
	s.limb(Vector2(39, 26), Vector2(47, 22), Vector2(52, 10), 1.8, 0.4, bark, 3.0)
	s.limb(Vector2(36, 50), Vector2(50, 44), Vector2(60, 28), 3.2, 0.5, bark, 4.0)
	s.limb(Vector2(54, 38), Vector2(61, 39), Vector2(65, 35), 1.5, 0.4, bark, 3.0)
	s.limb(Vector2(50, 43), Vector2(50, 36), Vector2(47, 31), 1.4, 0.4, bark, 3.0)
	s.limb(Vector2(37, 14), Vector2(33, 10), Vector2(33, 4), 1.1, 0.4, bark, 3.0)
	s.leaves(18, 16, 11, 8, leaf, 4.8, 20.0, 0.02)
	s.leaves(13, 30, 7, 6, leaf, 4.4, 24.0)
	s.leaves(24, 29, 6, 4, leaf, 3.8, 25.0, -0.05)
	s.shade_under(leaf, bark, 12)
	s.knot(35.5, 57.0, 2.6, 4.0, bark)
	s.knot(38.0, 68.0, 1.4, 1.8, bark)
	s.moss(bark, moss, Rect2i(8, 64, 50, 24), 0.4)
	_shelf(s, 25, 62, 5, leaf)
	_shelf(s, 26, 67, 4, leaf)
	s.strand(56, 42, 9, moss)
	return s.paint(_spores(s, [Vector2i(35, 57), Vector2i(16, 24)], true))


static func _twin(s: PropSculpt) -> Image:
	var bark: int = s.material(BARK)
	var leaf: int = s.material(OLIVE)
	var other: int = s.material(TEAL)
	var moss: int = s.material(MOSS)
	_roots(s, 36.0, 75.0, 23.0, 6.6, bark, 7)
	# Dos troncos que se enroscan y se separan
	s.limb(Vector2(28, 70.5), Vector2(48, 58), Vector2(25, 36), 5.8, 3.8, bark, 3.0, 0.2)
	s.limb(Vector2(44, 70.5), Vector2(24, 58), Vector2(50, 34), 5.8, 3.8, bark, 5.0, -0.2)
	s.limb(Vector2(26, 38), Vector2(20, 28), Vector2(12, 24), 3.4, 1.2, bark, 3.0)
	s.limb(Vector2(49, 36), Vector2(56, 28), Vector2(62, 22), 3.4, 1.2, bark, 3.0)
	s.limb(Vector2(27, 38), Vector2(30, 28), Vector2(30, 18), 2.8, 1.2, bark, 3.0)
	s.leaves(22, 18, 14.5, 11.5, leaf, 5.2, 20.0, 0.03)
	s.leaves(52, 17, 14.5, 12, other, 5.2, 21.0)
	s.leaves(13, 29, 6.5, 5.5, leaf, 4.4, 24.0)
	s.leaves(61, 29, 7, 5.5, other, 4.4, 24.0, -0.08)
	s.leaves(37, 28, 8, 4.5, other, 4.2, 25.0, -0.10)
	s.shade_under(leaf, bark, 15)
	s.shade_under(other, bark, 15)
	s.knot(27.0, 45.0, 1.6, 2.2, bark)
	s.moss(bark, moss, Rect2i(8, 60, 58, 24), 0.55)
	for i: int in range(4):
		s.strand([8, 30, 45, 66][i], [34, 33, 33, 34][i], [9, 7, 9, 8][i], moss)
	return s.paint(_spores(s, [Vector2i(36, 32), Vector2i(58, 30), Vector2i(37, 59)]))


static func _colossus(s: PropSculpt) -> Image:
	var bark: int = s.material(BARK)
	var leaf: int = s.material(TEAL)
	var moss: int = s.material(MOSS)
	_roots(s, 50.0, 96.0, 35.0, 11.0, bark, 8)
	s.limb(Vector2(50, 84.7), Vector2(45, 74), Vector2(51, 50), 14, 9.4, bark, 5.0, 0.12)
	s.limb(Vector2(48, 60), Vector2(32, 52), Vector2(15, 44), 6.4, 2.6, bark, 4.0, 0.2)
	s.limb(Vector2(54, 58), Vector2(70, 52), Vector2(86, 41), 6.6, 2.6, bark, 4.0, -0.2)
	s.limb(Vector2(49, 54), Vector2(42, 40), Vector2(34, 26), 6.0, 2.2, bark, 3.0, 0.2)
	s.limb(Vector2(53, 52), Vector2(60, 38), Vector2(64, 24), 6.0, 2.2, bark, 3.0, -0.2)
	s.limb(Vector2(28, 51), Vector2(22, 56), Vector2(15, 64), 2.2, 0.6, bark, 4.0)
	s.limb(Vector2(72, 51), Vector2(80, 54), Vector2(87, 63), 2.2, 0.6, bark, 4.0)
	s.leaves(50, 20, 30, 15, leaf, 6.2, 20.0, 0.04)
	s.leaves(20, 37, 12.5, 10, leaf, 5.6, 24.0)
	s.leaves(80, 35, 12.5, 10, leaf, 5.6, 24.0, -0.07)
	s.leaves(40, 39, 10, 5.5, leaf, 5.0, 28.0, -0.03)
	s.leaves(62, 39, 10, 5.5, leaf, 5.0, 28.0, -0.09)
	s.shade_under(leaf, bark, 22, 0.40)
	# Hueco en el pie, con algo encendido dentro
	s.knot(49.0, 81.0, 5.0, 8.0, bark)
	s.knot(55.0, 64.0, 2.2, 3.0, bark)
	s.moss(bark, moss, Rect2i(8, 46, 84, 62), 0.55, 3)
	for i: int in range(8):
		s.strand([8, 16, 26, 38, 60, 72, 82, 92][i], [47, 48, 45, 46, 46, 45, 46, 44][i], [12, 9, 14, 7, 8, 13, 10, 9][i], moss)
	_shelf(s, 57, 74, 7, moss)
	_shelf(s, 58, 79, 5, moss)
	_shelf(s, 38, 69, 5, moss)
	return s.paint(_spores(s, [Vector2i(49, 82), Vector2i(47, 85), Vector2i(51, 78), Vector2i(28, 45), Vector2i(70, 44), Vector2i(90, 41)]))


static func _tiers(s: PropSculpt) -> Image:
	var bark: int = s.material(BARK)
	var leaf: int = s.material(MIST)
	var moss: int = s.material(MOSS)
	_roots(s, 29.0, 85.0, 16.0, 5.4, bark, 5)
	s.limb(Vector2(29, 80.1), Vector2(24, 60), Vector2(30, 36), 6.2, 3.8, bark, 4.0, 0.16)
	s.limb(Vector2(30, 38), Vector2(33, 24), Vector2(27, 9), 3.8, 1.0, bark, 4.0, 0.2)
	# Pisos planos peinados por el viento
	var floors: Array = [[25, 9, 10, 4.5, 1], [38, 21, 12, 5.0, 1], [15, 30, 11, 5.0, -1], [42, 41, 11, 4.6, 1], [14, 50, 8.5, 3.8, -1]]
	for f: Array in floors:
		s.limb(Vector2(29, float(f[1]) + 9.0), Vector2(29 + 5 * int(f[4]), float(f[1]) + 6.0), Vector2(f[0], float(f[1]) + 2.0), 2.4, 1.0, bark, 4.0)
	for f: Array in floors:
		s.leaves(f[0], f[1], f[2], f[3], leaf, 4.4, 20.0 + float(f[1]) * 0.1, 0.02)
	s.shade_under(leaf, bark, 11)
	s.knot(27.0, 66.0, 1.8, 2.8, bark)
	s.moss(bark, moss, Rect2i(8, 70, 44, 24), 0.55)
	for i: int in range(5):
		s.strand([8, 19, 35, 49, 11][i], [35, 35, 46, 45, 54][i], [7, 9, 6, 9, 6][i], moss)
	return s.paint(_spores(s, [Vector2i(44, 26), Vector2i(17, 35), Vector2i(38, 46)]))


static func _bare(s: PropSculpt) -> Image:
	var bark: int = s.material(ASHEN)
	var moss: int = s.material(MOSS)
	_roots(s, 28.0, 62.0, 17.0, 6.0, bark, 6)
	s.limb(Vector2(28, 56.7), Vector2(24, 48), Vector2(30, 34), 6.6, 4.2, bark, 4.0, 0.2)
	s.limb(Vector2(30, 36), Vector2(34, 22), Vector2(28, 4), 3.8, 0.5, bark, 4.0, 0.2)
	s.limb(Vector2(29, 38), Vector2(18, 32), Vector2(11, 14), 3.2, 0.5, bark, 3.0)
	s.limb(Vector2(16, 27), Vector2(9, 27), Vector2(4, 21), 1.6, 0.4, bark, 3.0)
	s.limb(Vector2(31, 38), Vector2(43, 34), Vector2(49, 14), 3.2, 0.5, bark, 3.0)
	s.limb(Vector2(45, 28), Vector2(51, 28), Vector2(55, 22), 1.6, 0.4, bark, 3.0)
	s.limb(Vector2(32, 20), Vector2(37, 16), Vector2(39, 7), 1.4, 0.4, bark, 3.0)
	s.limb(Vector2(14, 21), Vector2(18, 15), Vector2(18, 8), 1.2, 0.4, bark, 3.0)
	s.knot(27.0, 47.0, 2.4, 3.4, bark)
	s.moss(bark, moss, Rect2i(6, 30, 48, 40), 0.42)
	for i: int in range(4):
		s.strand([20, 24, 40, 47][i], [36, 38, 37, 29][i], [9, 6, 10, 8][i], moss)
	return s.paint(_spores(s, [Vector2i(27, 47), Vector2i(26, 49)]))


static func _squat(s: PropSculpt) -> Image:
	var bark: int = s.material(BARK)
	var leaf: int = s.material(TEAL)
	var moss: int = s.material(MOSS)
	_roots(s, 23.0, 46.0, 13.0, 4.8, bark, 5)
	s.limb(Vector2(23, 41.9), Vector2(20, 38), Vector2(24, 27), 5.4, 3.8, bark, 4.0, 0.2)
	s.limb(Vector2(23, 32), Vector2(16, 27), Vector2(10, 23), 2.6, 1.0, bark, 3.0)
	s.limb(Vector2(24, 31), Vector2(32, 27), Vector2(37, 21), 2.6, 1.0, bark, 3.0)
	s.leaves(23, 11, 13, 7.5, leaf, 4.4, 20.0, 0.04)
	s.leaves(11, 19, 6, 5, leaf, 3.8, 24.0)
	s.leaves(35, 18, 6, 5, leaf, 3.8, 24.0, -0.06)
	s.shade_under(leaf, bark, 11)
	s.knot(22.5, 38.0, 1.4, 2.0, bark)
	s.moss(bark, moss, Rect2i(8, 38, 32, 14), 0.5)
	s.strand(7, 24, 5, moss)
	s.strand(33, 23, 6, moss)
	return s.paint(_spores(s, [Vector2i(27, 19)]))


static func _bent(s: PropSculpt) -> Image:
	var bark: int = s.material(ASHEN)
	var leaf: int = s.material(OLIVE)
	var moss: int = s.material(MOSS)
	_roots(s, 15.0, 44.0, 10.0, 4.2, bark, 5)
	s.limb(Vector2(15, 40.4), Vector2(11, 31), Vector2(26, 23), 4.8, 3.0, bark, 4.0, 0.2)
	s.limb(Vector2(25, 24), Vector2(32, 20), Vector2(37, 19), 2.6, 1.0, bark, 3.0)
	s.limb(Vector2(18, 28), Vector2(16, 20), Vector2(18, 13), 2.2, 1.0, bark, 3.0)
	s.leaves(23, 10, 11, 6.5, leaf, 4.2, 20.0, 0.04)
	s.leaves(33, 16, 6, 5, leaf, 3.8, 24.0, -0.03)
	s.leaves(13, 16, 5, 4, leaf, 3.4, 24.0)
	s.shade_under(leaf, bark, 10)
	s.moss(bark, moss, Rect2i(4, 28, 28, 20), 0.6)
	s.strand(31, 21, 8, moss)
	s.strand(36, 20, 6, moss)
	return s.paint(_spores(s, [Vector2i(26, 17)]))


static func _narrow(s: PropSculpt) -> Image:
	var bark: int = s.material(BARK)
	var leaf: int = s.material(MIST)
	var moss: int = s.material(MOSS)
	_roots(s, 19.0, 50.0, 10.0, 4.0, bark, 5)
	s.limb(Vector2(19, 46.6), Vector2(22, 38), Vector2(18, 24), 4.6, 3.0, bark, 4.0, 0.2)
	s.limb(Vector2(18, 26), Vector2(16, 16), Vector2(19, 8), 2.8, 1.0, bark, 4.0)
	s.limb(Vector2(20, 34), Vector2(26, 31), Vector2(30, 26), 1.8, 0.8, bark, 3.0)
	s.leaves(19, 9, 8, 6, leaf, 4.0, 20.0, 0.04)
	s.leaves(10, 19, 6, 4.5, leaf, 3.6, 22.0)
	s.leaves(28, 22, 6, 4.5, leaf, 3.6, 24.0, -0.04)
	s.shade_under(leaf, bark, 10)
	s.knot(20.0, 40.0, 1.3, 1.8, bark)
	s.moss(bark, moss, Rect2i(6, 42, 28, 14), 0.5)
	s.strand(8, 23, 6, moss)
	s.strand(31, 26, 7, moss)
	return s.paint(_spores(s, [Vector2i(20, 15)]))


static func _stump(s: PropSculpt) -> Image:
	var bark: int = s.material(ASHEN)
	var wood: int = s.material([Color("#3a2a28"), Color("#5c4236"), Color("#83604a"), Color("#ac8762")])
	var moss: int = s.material(MOSS)
	_roots(s, 17.0, 21.0, 13.0, 5.6, bark, 6)
	s.limb(Vector2(17, 14.8), Vector2(17, 16), Vector2(18, 11), 7.6, 6.8, bark, 4.0, 0.2)
	# Corte astillado con sus anillos
	for y: int in range(5, 12):
		for x: int in range(9, 27):
			var d: float = Vector2((float(x) - 17.5) / 7.2, (float(y) - 8.0) / 3.2).length()
			if d <= 1.0:
				s.put(x, y, wood, 0.9 if int(d * 6.0) % 2 == 0 else 0.4, 500.0)
	for p: Array in [[11, 4, 4], [14, 2, 5], [24, 4, 4]]:
		for i: int in range(int(p[2])):
			s.put(p[0], int(p[1]) + i, bark, 0.8, 600.0)
			s.put(int(p[0]) + 1, int(p[1]) + i + 1, bark, 0.4, 600.0)
	s.moss(bark, moss, Rect2i(2, 12, 30, 14), 0.7)
	_shelf(s, 20, 15, 5, moss)
	return s.paint(_spores(s, [Vector2i(17, 8)]))


# --- Ciénaga Voltaica ------------------------------------------------------------------------

## Zanco: sale del tronco, hace codo y cae al agua.
static func _stilt(s: PropSculpt, from: Vector2, foot: Vector2, thick: float, m: int, z: float) -> void:
	var knee := Vector2(lerpf(from.x, foot.x, 0.72), from.y + (foot.y - from.y) * 0.18)
	s.limb(from, knee, foot, thick, thick * 0.55, m, z, 0.2)


static func _mangrove(variant: int) -> Array[Image]:
	var size: Vector2i = MANGROVES[variant]["size"]
	var s := PropSculpt.new(size.x, size.y, 5003 + variant * 91)
	var bark: int = s.material(WETBARK)
	var leaf: int = s.material(BOG)
	var moss: int = s.material(MOSS)
	var hangs: Array[Vector3i] = [] # x, y, largo
	var veins: Array[Vector2i] = [] # savia cargada en el tronco
	match variant:
		0:
			for f: Array in [[8, 66, 3.0], [18, 69, 5.0], [29, 70, 6.0], [42, 70, 6.5], [54, 68, 5.0], [63, 65, 3.0]]:
				_stilt(s, Vector2(35 + signf(float(f[0]) - 35.0) * 3.0, 46), Vector2(f[0], f[1]), 2.5, bark, f[2])
			s.limb(Vector2(35, 49), Vector2(31, 38), Vector2(36, 26), 6.0, 4.2, bark, 8.0, 0.2)
			s.limb(Vector2(35, 34), Vector2(24, 28), Vector2(13, 25), 3.2, 1.3, bark, 7.0)
			s.limb(Vector2(37, 33), Vector2(48, 28), Vector2(58, 23), 3.2, 1.3, bark, 7.0)
			s.leaves(35, 13, 19, 8.5, leaf, 5.0, 20.0, 0.03)
			s.leaves(14, 21, 8, 6.5, leaf, 4.4, 24.0)
			s.leaves(57, 20, 8, 6.5, leaf, 4.4, 24.0, -0.06)
			hangs = [Vector3i(8, 27, 11), Vector3i(17, 28, 8), Vector3i(27, 25, 13), Vector3i(45, 25, 10), Vector3i(53, 27, 14), Vector3i(62, 26, 9)]
			veins = [Vector2i(33, 35), Vector2i(34, 39), Vector2i(32, 43), Vector2i(35, 46)]
		1:
			for f: Array in [[8, 73, 3.0], [16, 75, 5.0], [26, 76, 6.0], [37, 75, 5.0], [47, 72, 3.0]]:
				_stilt(s, Vector2(26 + signf(float(f[0]) - 26.0) * 2.5, 54), Vector2(f[0], f[1]), 2.3, bark, f[2])
			s.limb(Vector2(26, 57), Vector2(19, 40), Vector2(36, 25), 5.2, 3.4, bark, 8.0, 0.2)
			s.limb(Vector2(27, 36), Vector2(17, 32), Vector2(11, 28), 2.6, 1.1, bark, 7.0)
			s.limb(Vector2(35, 27), Vector2(44, 24), Vector2(50, 25), 2.8, 1.1, bark, 7.0)
			s.leaves(37, 13, 14, 8.5, leaf, 4.8, 20.0, 0.03)
			s.leaves(49, 24, 7, 5.5, leaf, 4.2, 24.0, -0.05)
			s.leaves(13, 25, 7, 5.5, leaf, 4.2, 24.0)
			hangs = [Vector3i(8, 30, 9), Vector3i(18, 30, 13), Vector3i(33, 24, 9), Vector3i(45, 30, 14), Vector3i(53, 29, 10)]
			veins = [Vector2i(25, 40), Vector2i(23, 45), Vector2i(25, 50), Vector2i(24, 54)]
		2:
			for f: Array in [[7, 59, 3.0], [16, 61, 5.0], [27, 62, 6.0], [46, 62, 6.0], [58, 61, 5.0], [67, 58, 3.0]]:
				_stilt(s, Vector2(21.0 if int(f[0]) < 36 else 53.0, 43), Vector2(f[0], f[1]), 2.2, bark, f[2])
			s.limb(Vector2(20, 45), Vector2(17, 34), Vector2(23, 22), 4.6, 3.0, bark, 8.0, 0.2)
			s.limb(Vector2(53, 45), Vector2(58, 34), Vector2(51, 24), 4.6, 3.0, bark, 8.0, -0.2)
			s.limb(Vector2(20, 42), Vector2(37, 34), Vector2(53, 42), 2.8, 2.8, bark, 7.0, 0.2)
			s.leaves(22, 14, 13.5, 8, leaf, 4.8, 20.0, 0.03)
			s.leaves(52, 17, 13.5, 7.5, leaf, 4.8, 21.0, -0.02)
			hangs = [Vector3i(11, 22, 9), Vector3i(29, 23, 12), Vector3i(37, 38, 8), Vector3i(43, 25, 9), Vector3i(62, 25, 12)]
			veins = [Vector2i(20, 33), Vector2i(19, 38), Vector2i(55, 34), Vector2i(54, 39)]
		_:
			for f: Array in [[6, 41, 3.0], [15, 44, 5.0], [27, 44, 5.0], [38, 41, 3.0]]:
				_stilt(s, Vector2(22, 31), Vector2(f[0], f[1]), 1.8, bark, f[2])
			s.limb(Vector2(22, 33), Vector2(19, 26), Vector2(23, 17), 3.6, 2.4, bark, 8.0, 0.2)
			s.leaves(22, 10, 12, 6.5, leaf, 4.2, 20.0, 0.03)
			s.leaves(34, 16, 5, 4, leaf, 3.6, 24.0, -0.05)
			hangs = [Vector3i(13, 14, 9), Vector3i(18, 15, 8), Vector3i(36, 18, 8)]
			veins = [Vector2i(21, 25), Vector2i(20, 29)]
	s.shade_under(leaf, bark, 13)
	s.moss(bark, moss, Rect2i(0, size.y * 5 / 9, size.x, size.y / 3), 0.45)
	for c: Vector3i in hangs:
		s.strand(c.x, c.y, c.z, moss)
	var base: Image = s.paint()
	var out: Array[Image] = []
	for f: int in range(4):
		var img: Image = base.duplicate() as Image
		for i: int in range(hangs.size()):
			# Bayas voltaicas en la punta del musgo: se encienden por turnos
			var hot: bool = (i + f) % 4 == 0
			PixelBrush.px(img, hangs[i].x, hangs[i].y + hangs[i].z, BiomeArt.VOLT_L if hot else BiomeArt.VOLT_D)
			PixelBrush.px(img, hangs[i].x, hangs[i].y + hangs[i].z - 1, BiomeArt.VOLT if hot else Color("#3d5226"))
		for i: int in range(veins.size()):
			var lit: bool = i == f
			for d: int in range(3):
				PixelBrush.px(img, veins[i].x + d - 1, veins[i].y - d % 2, BiomeArt.VOLT if lit else BiomeArt.VOLT_D)
		out.append(img)
	return out
