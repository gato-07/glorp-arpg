class_name ZoneFoundry
extends RefCounted
## Forja Cenicienta: naves de hierro rectangulares, canales de lava que se bordean o se cruzan por
## puentes, alas norte y sur que rodean la plaza de lingotes y el crisol del jefe.

const POOL: Array[String] = ["spore_crawler", "void_acolyte", "coil_drone"]
const HEAVY: Array[String] = ["void_acolyte", "coil_drone", "coil_drone"]
const GATE: Array[String] = ["prop_arch", "prop_brazier", "prop_pylon"]


static func build(seed_value: int) -> ZoneData:
	var b: ZoneBuilder = ZoneBuilder.new({
		"id": "ashen_foundry", "name": "Forja Cenicienta", "subtitle": "Fundición Volcánica · %s" % ZoneBuilder.level_range("ashen_foundry"),
		"type": GameEnums.ZoneType.ASHEN_FOUNDRY, "boss": "boss_colossus", "salt": 0xF02A,
	}, seed_value, 144, 112)

	var gate_hall: Rect2i = Rect2i(5, 46, 20, 21)
	var pump: Rect2i = Rect2i(8, 20, 20, 17)
	var plaza: Rect2i = Rect2i(41, 38, 38, 37)
	var n1: Rect2i = Rect2i(36, 8, 24, 20)
	var n2: Rect2i = Rect2i(68, 6, 28, 23)
	var n3: Rect2i = Rect2i(103, 9, 22, 20)
	var vault_n: Rect2i = Rect2i(129, 12, 11, 13)
	var s1: Rect2i = Rect2i(16, 80, 25, 21)
	var s2: Rect2i = Rect2i(51, 83, 32, 22)
	var s3: Rect2i = Rect2i(93, 82, 24, 21)
	var vault_s: Rect2i = Rect2i(122, 85, 15, 15)
	var vault_w: Rect2i = Rect2i(4, 86, 9, 11)
	var crucible: Vector2i = Vector2i(108, 56)
	var exit_hall: Rect2i = Rect2i(125, 47, 14, 19)

	# Pasillos antes que las salas, para que las salas manden en los cruces
	b.corridor([Vector2i(22, 56), Vector2i(43, 56)], 3, ZoneBuilder.PATH, 2)
	b.corridor([Vector2i(77, 56), Vector2i(95, 56)], 3, ZoneBuilder.PATH, 2)
	b.corridor([Vector2i(120, 56), Vector2i(128, 56)], 3, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(17, 35), Vector2i(17, 48)], 2, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(26, 27), Vector2i(31, 27), Vector2i(31, 18), Vector2i(38, 18)], 2, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(58, 18), Vector2i(70, 18)], 2, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(94, 18), Vector2i(105, 18)], 2, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(123, 18), Vector2i(131, 18)], 1, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(49, 26), Vector2i(49, 40)], 2, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(72, 27), Vector2i(72, 40)], 2, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(87, 27), Vector2i(87, 53)], 1, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(110, 27), Vector2i(110, 42)], 2, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(19, 65), Vector2i(19, 82)], 2, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(11, 91), Vector2i(18, 91)], 1, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(39, 92), Vector2i(53, 92)], 2, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(81, 92), Vector2i(95, 92)], 2, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(115, 92), Vector2i(124, 92)], 1, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(56, 73), Vector2i(56, 85)], 2, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(79, 85), Vector2i(87, 78), Vector2i(87, 59)], 1, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(106, 70), Vector2i(106, 84)], 2, ZoneBuilder.PATH, 1)

	for r: Rect2i in [gate_hall, pump, plaza, n1, n2, n3, vault_n, s1, s2, s3, vault_s, vault_w, exit_hall]:
		_hall(b, r)
	_plaza(b, plaza)
	_crucible(b, crucible)
	_nave_details(b, n1, n2, n3, s1, s2, s3)

	# Bordes de lava viva en los puentes
	for y: int in [52, 60]:
		b.rail(Vector2i(26, y), Vector2i(40, y), 1)
		b.rail(Vector2i(80, y), Vector2i(92, y), 1)

	b.spawn("default", Vector2i(16, 56))
	b.spawn("from_overworld", Vector2i(16, 56))
	b.spawn("from_glacier", Vector2i(129, 56))
	b.waypoint(Vector2i(18, 28))
	b.boss(crucible + Vector2i(3, 0), Rect2i(crucible.x - 16, crucible.y - 16, 33, 33))
	b.portal(Vector2i(9, 56), "overworld", "from_foundry", "Páramo de Esporas", GATE)
	b.portal(Vector2i(134, 56), "crystal_glacier", "from_foundry", "Páramo Cristalino", GATE)

	_props(b, crucible, [gate_hall, pump, n1, n2, n3, s1, s2, s3, exit_hall], [vault_n, vault_s, vault_w])

	for p: Array in [
		[Vector2i(33, 56), POOL, false], [Vector2i(86, 56), HEAVY, false],
		[Vector2i(48, 45), POOL, false], [Vector2i(72, 45), POOL, false], [Vector2i(48, 68), POOL, true], [Vector2i(72, 68), HEAVY, false],
		[Vector2i(42, 18), POOL, false], [Vector2i(54, 13), POOL, false], [Vector2i(64, 18), POOL, false],
		[Vector2i(74, 12), POOL, true], [Vector2i(90, 12), HEAVY, false], [Vector2i(82, 25), POOL, false],
		[Vector2i(109, 14), HEAVY, false], [Vector2i(119, 23), HEAVY, true],
		[Vector2i(133, 15), HEAVY, true],
		[Vector2i(87, 40), HEAVY, false],
		[Vector2i(23, 86), POOL, false], [Vector2i(34, 96), POOL, false], [Vector2i(46, 92), POOL, false],
		[Vector2i(58, 90), POOL, false], [Vector2i(76, 98), HEAVY, true], [Vector2i(67, 100), POOL, false],
		[Vector2i(98, 88), HEAVY, false], [Vector2i(111, 97), HEAVY, false],
		[Vector2i(129, 89), HEAVY, true], [Vector2i(8, 89), POOL, true],
	]:
		var near: Vector2i = p[0] as Vector2i + Vector2i(b.rng.randi_range(-1, 1), b.rng.randi_range(-1, 1))
		var pool: Array[String] = []
		pool.assign(p[1] as Array)
		b.wild_pack(near, pool, bool(p[2]))

	b.chest(Vector2i(136, 21))
	b.chest(Vector2i(133, 96))
	b.chest(Vector2i(6, 94))
	b.chest(Vector2i(82, 9))
	b.chest(Vector2i(67, 95))
	b.chest(Vector2i(60, 56))

	b.seal(Vector2i(16, 56))
	b.scatter(0.035, 1, func(_t: Vector2i) -> String:
		var r: float = b.rng.randf()
		return "prop_pillar" if r < 0.45 else ("prop_brazier" if r < 0.8 else "prop_pylon"))
	return b.z


## Nave: zócalo de losa y rejilla central ribeteada.
static func _hall(b: ZoneBuilder, r: Rect2i) -> void:
	b.rect(r, ZoneBuilder.FLOOR)
	if r.size.x >= 14 and r.size.y >= 14:
		b.rect(r.grow(-3), ZoneBuilder.PATH)
	else:
		b.rect(r.grow(-2), ZoneBuilder.PATH)
	# Esquinas matadas con contrafuertes
	for d: Vector2i in ZoneBuilder.DIAGONALS:
		var corner: Vector2i = Vector2i(r.position.x if d.x < 0 else r.end.x - 1, r.position.y if d.y < 0 else r.end.y - 1)
		b.put(corner.x, corner.y, ZoneBuilder.WALL)


## Plaza de lingotes: foso de lava en U con una isla central alcanzable por cuatro pasarelas.
static func _plaza(b: ZoneBuilder, r: Rect2i) -> void:
	var c: Vector2i = r.position + r.size / 2
	b.rect(Rect2i(c.x - 11, c.y - 10, 23, 21), ZoneBuilder.GAP)
	b.rect(Rect2i(c.x - 6, c.y - 5, 13, 11), ZoneBuilder.FLOOR)
	b.rect(Rect2i(c.x - 4, c.y - 3, 9, 7), ZoneBuilder.PATH)
	b.rect(Rect2i(c.x - 11, c.y - 1, 23, 3), ZoneBuilder.PATH)
	b.rect(Rect2i(c.x - 1, c.y - 10, 3, 21), ZoneBuilder.PATH)
	b.tint_frame(Rect2i(c.x - 4, c.y - 3, 9, 7), ZoneBuilder.ACCENT, 4)
	b.tint_frame(r.grow(-4), ZoneBuilder.ACCENT, 5)
	for d: Vector2i in ZoneBuilder.DIAGONALS:
		var k: Vector2i = c + Vector2i(d.x * 15, d.y * 14)
		b.rect(Rect2i(k.x - 1, k.y - 1, 2, 2), ZoneBuilder.WALL)
		b.prop(c + Vector2i(d.x * 5, d.y * 4), "prop_forge")
		b.prop(c + Vector2i(d.x * 13, d.y * 8), "prop_pylon")


## Crisol de Escoria: arena octogonal con dos anillos de ascua y cuatro bocas.
static func _crucible(b: ZoneBuilder, c: Vector2i) -> void:
	b.octagon(c, 16, 16, 9, ZoneBuilder.FLOOR)
	b.octagon(c, 13, 13, 7, ZoneBuilder.PATH)
	for dy: int in range(-13, 14):
		for dx: int in range(-13, 14):
			var m: int = maxi(maxi(absi(dx), absi(dy)), (absi(dx) + absi(dy) + 6) * 13 / 19 - 3)
			if (m == 10 and (absi(dx) > 2 and absi(dy) > 2)) or (m == 5 and (dx + dy) % 3 != 0):
				b.tint(c.x + dx, c.y + dy, ZoneBuilder.ACCENT)
	for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		b.rail(c + d * 7, c + d * 9)
	for d: Vector2i in ZoneBuilder.DIAGONALS:
		var k: Vector2i = c + d * 10
		b.rect(Rect2i(k.x - (2 if d.x > 0 else 0), k.y - (1 if d.y > 0 else 0), 3, 2), ZoneBuilder.GAP)


static func _nave_details(b: ZoneBuilder, n1: Rect2i, n2: Rect2i, n3: Rect2i, s1: Rect2i, s2: Rect2i, s3: Rect2i) -> void:
	# N1 y S3: pilares de obra; N2 y S2: canales de lava paralelos; N3 y S1: horno central
	for r: Rect2i in [n1, s3]:
		var c: Vector2i = r.position + r.size / 2
		for d: Vector2i in ZoneBuilder.DIAGONALS:
			b.rect(Rect2i(c.x + d.x * 5 - 1, c.y + d.y * 4 - 1, 3, 2), ZoneBuilder.WALL)
		b.rail(Vector2i(r.position.x + 5, c.y), Vector2i(r.end.x - 6, c.y), 1)
	for r: Rect2i in [n2, s2]:
		var c: Vector2i = r.position + r.size / 2
		for s: int in [-1, 1]:
			b.rect(Rect2i(r.position.x + 5, c.y + s * 4 - 1, c.x - r.position.x - 7, 3), ZoneBuilder.GAP)
			b.rect(Rect2i(c.x + 3, c.y + s * 4 - 1, r.end.x - c.x - 8, 3), ZoneBuilder.GAP)
		b.rail(Vector2i(c.x, r.position.y + 4), Vector2i(c.x, r.end.y - 5), 2)
	for r: Rect2i in [n3, s1]:
		var c: Vector2i = r.position + r.size / 2
		b.octagon(c, 4, 3, 2, ZoneBuilder.GAP)
		b.tint_frame(Rect2i(c.x - 6, c.y - 5, 13, 11), ZoneBuilder.ACCENT, 3)


static func _props(b: ZoneBuilder, crucible: Vector2i, halls: Array[Rect2i], vaults: Array[Rect2i]) -> void:
	b.prop(crucible + Vector2i(0, -15), "prop_arch")
	b.corners(crucible, 12, 6, "prop_forge")
	b.corners(crucible, 6, 13, "prop_brazier")
	b.corners(crucible, 14, 3, "prop_pylon")
	for r: Rect2i in halls:
		var c: Vector2i = r.position + r.size / 2
		b.corners(c, r.size.x / 2 - 2, r.size.y / 2 - 2, "prop_forge" if r.size.x > 21 else "prop_brazier")
		b.corners(c, r.size.x / 2 - 6, r.size.y / 2 - 1, "prop_pylon" if r.size.x > 21 else "prop_pillar")
	for r: Rect2i in vaults:
		b.corners(r.position + r.size / 2, r.size.x / 2 - 1, r.size.y / 2 - 1, "prop_brazier")
	for x: int in [29, 36, 83, 90]:
		b.prop(Vector2i(x, 51), "prop_brazier")
		b.prop(Vector2i(x, 61), "prop_brazier")
