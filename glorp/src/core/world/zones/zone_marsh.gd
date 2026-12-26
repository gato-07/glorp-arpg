class_name ZoneMarsh
extends RefCounted
## Ciénaga Voltaica: islas irregulares sobre agua que no se pisa, unidas por pasarelas estrechas.
## El recorrido va en diagonal, de la esquina suroeste a la noreste.

const POOL: Array[String] = ["volt_leech", "volt_leech", "spore_crawler", "coil_drone"]
const DEEP: Array[String] = ["volt_leech", "volt_leech", "coil_drone", "void_acolyte"]
const GATE: Array[String] = ["prop_rod", "prop_volt_bulb", "prop_reeds"]

## Isla: [centro x, centro y, radio x, radio y]
const ISLES: Array[Array] = [
	[17, 88, 11.0, 9.0], # 0 llegada
	[38, 73, 9.0, 7.5],
	[31, 50, 9.5, 8.0],
	[14, 34, 8.0, 7.5],
	[33, 17, 10.0, 8.0], # 4
	[58, 29, 10.0, 8.0],
	[59, 55, 12.0, 10.0], # 6 punto de control
	[54, 91, 11.0, 7.5],
	[80, 95, 9.5, 6.5], # 8
	[85, 72, 10.5, 8.5],
	[108, 90, 11.0, 8.0], # 10
	[128, 71, 8.5, 9.0],
	[106, 58, 9.0, 7.0], # 12
	[83, 45, 8.5, 7.0],
	[80, 14, 10.0, 7.0], # 14
	[127, 49, 7.0, 6.0],
]
const WALKWAYS: Array[Vector2i] = [
	Vector2i(0, 1), Vector2i(1, 2), Vector2i(1, 7), Vector2i(2, 3), Vector2i(3, 4), Vector2i(4, 5), Vector2i(2, 6),
	Vector2i(5, 6), Vector2i(7, 8), Vector2i(8, 9), Vector2i(6, 9), Vector2i(6, 13), Vector2i(5, 14), Vector2i(9, 12),
	Vector2i(8, 10), Vector2i(10, 11), Vector2i(11, 15), Vector2i(15, 12), Vector2i(12, 13),
]


static func build(seed_value: int) -> ZoneData:
	var b: ZoneBuilder = ZoneBuilder.new({
		"id": "volt_marsh", "name": "Ciénaga Voltaica", "subtitle": "Pantano Cargado · %s" % ZoneBuilder.level_range("volt_marsh"),
		"type": GameEnums.ZoneType.VOLT_MARSH, "boss": "boss_eel", "salt": 0x7E11,
	}, seed_value, 140, 108)
	var lair: Vector2i = Vector2i(108, 26)
	_basin(b)

	var c: Array[Vector2i] = []
	for i: int in range(ISLES.size()):
		var s: Array = ISLES[i]
		var fixed: bool = i == 0 or i == 6
		c.append(Vector2i(int(s[0]), int(s[1])) + (Vector2i.ZERO if fixed else Vector2i(b.rng.randi_range(-2, 2), b.rng.randi_range(-2, 2))))
	# Islotes con cofre, colgados de una sola pasarela
	var islets: Array[Vector2i] = [Vector2i(9, 62), Vector2i(57, 9), Vector2i(133, 94), Vector2i(30, 99), Vector2i(71, 77)]
	var hosts: Array[int] = [2, 4, 10, 7, 6]

	for i: int in range(c.size()):
		b.clearing(c[i], float(ISLES[i][2]), float(ISLES[i][3]), ZoneBuilder.FLOOR, 0.17)
	for p: Vector2i in islets:
		b.clearing(p, 4.2, 3.4)
	b.clearing(lair, 17.0, 15.5, ZoneBuilder.FLOOR, 0.05)
	b.clearing(Vector2i(130, 25), 7.0, 7.0, ZoneBuilder.FLOOR, 0.08)

	for e: Vector2i in WALKWAYS:
		_walkway(b, c[e.x], c[e.y])
	for i: int in range(islets.size()):
		_walkway(b, c[hosts[i]], islets[i])
	_walkway(b, c[14], lair)
	_walkway(b, c[13], lair)
	_walkway(b, c[15], lair + Vector2i(8, 6))
	b.corridor([Vector2i(lair.x + 10, 26), Vector2i(130, 26)], 2, ZoneBuilder.PATH)

	# Charcas dentro de las islas grandes: obligan a rodear
	for i: int in [4, 5, 7, 9, 10, 11]:
		b.octagon(c[i] + Vector2i(b.rng.randi_range(-2, 2), b.rng.randi_range(-1, 1)), 2, 1, 0, ZoneBuilder.GAP)

	# Guarida: aro de placas cargadas
	b.ring(lair, 9.6, 10.5, ZoneBuilder.ACCENT, true)
	b.ring(lair, 3.0, 3.8, ZoneBuilder.ACCENT, true)
	for i: int in range(6):
		var dir: Vector2 = Vector2.from_angle(TAU * float(i) / 6.0)
		b.rail(lair + Vector2i(dir * 5.0), lair + Vector2i(dir * 8.0))
	b.octagon(c[6], 4, 4, 2, ZoneBuilder.PATH)
	b.runes(c[6], [Vector2i.ZERO, Vector2i(-3, 0), Vector2i(3, 0), Vector2i(0, -3), Vector2i(0, 3), Vector2i(-2, -2), Vector2i(2, -2), Vector2i(-2, 2), Vector2i(2, 2)])

	b.spawn("default", Vector2i(20, 87))
	b.spawn("from_glacier", Vector2i(20, 87))
	b.spawn("from_clockwork", Vector2i(128, 27))
	b.waypoint(c[6])
	b.boss(lair + Vector2i(3, -1), Rect2i(lair.x - 17, lair.y - 16, 35, 33))
	b.portal(Vector2i(13, 88), "crystal_glacier", "from_marsh", "Páramo Cristalino", GATE)
	b.portal(Vector2i(132, 24), "bone_clockwork", "from_marsh", "Osario Mecánico", GATE)

	b.prop(c[6] + Vector2i(0, -7), "prop_dynamo")
	b.corners(c[6], 5, 5, "prop_rod")
	b.prop_ring(lair, 12.5, 10, "prop_rod", PI / 10.0)
	b.prop(c[9] + Vector2i(3, -4), "prop_dynamo")
	b.prop(c[4] + Vector2i(-3, -4), "prop_dynamo")
	for i: int in [1, 2, 3, 5, 7, 8, 10, 11, 12, 14]:
		b.prop(c[i] + Vector2i(b.rng.randi_range(-5, 5), -4), "prop_mangrove", 2)
		b.prop(c[i] + Vector2i(b.rng.randi_range(-6, 6), 4), "prop_mangrove", 2)

	for i: int in range(1, c.size()):
		if i == 6:
			continue
		var pool: Array[String] = POOL if c[i].x < 70 else DEEP
		b.wild_pack(c[i] + Vector2i(-3, 1), pool, i in [4, 8, 12, 14])
		if i in [2, 4, 5, 7, 9, 10, 11, 14]:
			b.wild_pack(c[i] + Vector2i(5, -2), pool)
	b.wild_pack(islets[1], DEEP, true)
	b.wild_pack(islets[2], DEEP, true)
	b.wild_pack(islets[4], POOL)
	b.wild_pack(c[6] + Vector2i(9, 4), POOL)

	for i: int in range(islets.size()):
		b.chest(islets[i] + Vector2i(0, -1))
	b.chest(c[3] + Vector2i(-4, 2))

	b.seal(Vector2i(20, 87), ZoneBuilder.PATH, ZoneBuilder.GAP)
	# Charcos que descargan: siempre en tierra, nunca en una pasarela
	for i: int in range(1, c.size()):
		if i != 6:
			for _k: int in range(3):
				_puddle(b, c[i])
	b.scatter(0.075, 1, func(t: Vector2i) -> String:
		if (t - lair).length_squared() < 196:
			return ""
		var r: float = b.rng.randf()
		return "prop_reeds" if r < 0.5 else ("prop_volt_bulb" if r < 0.72 else ("prop_mangrove" if r < 0.90 else "prop_rod")))
	b.scatter(0.018, 2, func(_t: Vector2i) -> String: return "prop_lily", ZoneBuilder.GAP)
	return b.z


## Agua por todas partes y una orilla de manglar irregular alrededor.
static func _basin(b: ZoneBuilder) -> void:
	var p1: float = b.rng.randf() * TAU
	var p2: float = b.rng.randf() * TAU
	for y: int in range(b.z.height):
		for x: int in range(b.z.width):
			var edge: int = mini(mini(x, y), mini(b.z.width - 1 - x, b.z.height - 1 - y))
			var along: float = float(x + y) if edge == x or edge == b.z.width - 1 - x else float(x - y)
			var depth: float = 3.6 + 1.1 * sin(along * 0.21 + p1) + 0.7 * sin(along * 0.47 + p2)
			if float(edge) > depth:
				b.put(x, y, ZoneBuilder.GAP)


static func _walkway(b: ZoneBuilder, from: Vector2i, to: Vector2i) -> void:
	for p: Vector2i in b.curve(from, to, 0.13):
		for dy: int in range(-1, 2):
			for dx: int in range(-1, 2):
				if not b.z.is_walkable(p.x + dx, p.y + dy):
					b.put(p.x + dx, p.y + dy, ZoneBuilder.PATH)


static func _puddle(b: ZoneBuilder, c: Vector2i) -> void:
	var t: Vector2i = c + Vector2i(b.rng.randi_range(-6, 6), b.rng.randi_range(-4, 4))
	if b.z.get_tile(t.x, t.y) == ZoneBuilder.FLOOR:
		b.hazard(t, "volt")
