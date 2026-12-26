class_name ZoneGlacier
extends RefCounted
## Páramo Cristalino: catedral de hielo en cruz. Avenidas con fisuras luminosas, claustros alrededor
## de grietas y capillas en los extremos.

const POOL: Array[String] = ["spore_crawler", "void_acolyte", "coil_drone"]
const HIGH: Array[String] = ["void_acolyte", "coil_drone", "coil_drone"]
const GATE: Array[String] = ["prop_arch", "prop_ice_spire", "prop_crystal"]


static func build(seed_value: int) -> ZoneData:
	var b: ZoneBuilder = ZoneBuilder.new({
		"id": "crystal_glacier", "name": "Páramo Cristalino", "subtitle": "Glaciar sin Descongelar · %s" % ZoneBuilder.level_range("crystal_glacier"),
		"type": GameEnums.ZoneType.CRYSTAL_GLACIER, "boss": "boss_seraph", "salt": 0xC1A5,
	}, seed_value, 148, 112)
	var cy: int = 56
	var rotunda: Vector2i = Vector2i(50, cy)
	var mid: Vector2i = Vector2i(82, cy)
	var throne: Vector2i = Vector2i(115, cy)
	var cloister_n: Vector2i = Vector2i(50, 19)
	var cloister_s: Vector2i = Vector2i(50, 93)
	var hall_n: Vector2i = Vector2i(84, 20)
	var hall_s: Vector2i = Vector2i(84, 92)
	var chapel_nw: Vector2i = Vector2i(17, 23)
	var chapel_sw: Vector2i = Vector2i(17, 90)
	var chapel_ne: Vector2i = Vector2i(118, 18)
	var chapel_se: Vector2i = Vector2i(118, 94)
	var tower_ne: Vector2i = Vector2i(138, 29)
	var tower_se: Vector2i = Vector2i(138, 83)

	# Avenidas
	b.corridor([Vector2i(20, cy), Vector2i(130, cy)], 3, ZoneBuilder.PATH, 2)
	b.corridor([Vector2i(50, 26), Vector2i(50, 86)], 2, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(82, 28), Vector2i(82, 84)], 2, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(115, 24), Vector2i(115, 88)], 2, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(17, 23), Vector2i(36, 23)], 1, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(17, 90), Vector2i(36, 90)], 1, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(17, 30), Vector2i(17, 48)], 1, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(17, 64), Vector2i(17, 84)], 1, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(62, 19), Vector2i(74, 19)], 2, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(62, 93), Vector2i(74, 93)], 2, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(94, 19), Vector2i(110, 19)], 2, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(94, 93), Vector2i(110, 93)], 2, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(124, 18), Vector2i(138, 18), Vector2i(138, 27)], 1, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(124, 94), Vector2i(138, 94), Vector2i(138, 85)], 1, ZoneBuilder.PATH, 1)

	_plaza(b, Vector2i(14, cy), 10, 11, 6)
	_plaza(b, rotunda, 14, 14, 9)
	_plaza(b, mid, 10, 12, 7)
	_plaza(b, throne, 17, 17, 11)
	_plaza(b, Vector2i(137, cy), 8, 10, 6)
	_plaza(b, hall_n, 13, 10, 5)
	_plaza(b, hall_s, 13, 10, 5)
	for p: Vector2i in [chapel_nw, chapel_sw]:
		_plaza(b, p, 9, 8, 5)
	for p: Vector2i in [chapel_ne, chapel_se]:
		_plaza(b, p, 10, 8, 5)
	for p: Vector2i in [tower_ne, tower_se]:
		_plaza(b, p, 5, 5, 3)

	# Claustros: galería alrededor de una grieta con un islote de hielo
	for p: Vector2i in [cloister_n, cloister_s]:
		_plaza(b, p, 16, 12, 4)
		b.octagon(p, 8, 5, 3, ZoneBuilder.GAP)
		b.octagon(p, 2, 1, 0, ZoneBuilder.FLOOR)
		b.rect(Rect2i(p.x - 1, p.y - 5, 3, 11), ZoneBuilder.PATH)
	# Grietas que estrechan las salas largas
	for p: Vector2i in [hall_n, hall_s]:
		for s: int in [-1, 1]:
			b.octagon(p + Vector2i(s * 6, 0), 2, 4, 2, ZoneBuilder.GAP)
	b.octagon(mid + Vector2i(-5, -6), 2, 2, 1, ZoneBuilder.WALL)
	b.octagon(mid + Vector2i(5, 6), 2, 2, 1, ZoneBuilder.WALL)

	_fissures(b, cy, rotunda, mid, throne)

	b.spawn("default", Vector2i(16, cy))
	b.spawn("from_foundry", Vector2i(16, cy))
	b.spawn("from_marsh", Vector2i(133, cy))
	b.spawn("from_boss", Vector2i(133, cy))
	b.waypoint(rotunda)
	b.boss(throne + Vector2i(2, 0), Rect2i(throne.x - 17, throne.y - 17, 35, 35))
	b.portal(Vector2i(9, cy), "ashen_foundry", "from_glacier", "Forja Cenicienta", GATE)
	b.portal(Vector2i(139, cy), "volt_marsh", "from_glacier", "Ciénaga Voltaica", GATE)

	_props(b, rotunda, mid, throne, [cloister_n, cloister_s], [hall_n, hall_s], [chapel_nw, chapel_sw, chapel_ne, chapel_se], [tower_ne, tower_se])

	for p: Array in [
		[Vector2i(30, cy), POOL, false], [Vector2i(68, cy), POOL, false], [Vector2i(94, cy), HIGH, false],
		[mid + Vector2i(4, -6), POOL, true], [mid + Vector2i(-4, 7), HIGH, false],
		[Vector2i(50, 36), POOL, false], [Vector2i(50, 76), POOL, false], [Vector2i(82, 36), HIGH, false], [Vector2i(82, 76), HIGH, false],
		[cloister_n + Vector2i(-12, -5), POOL, false], [cloister_n + Vector2i(12, -5), POOL, false], [cloister_n + Vector2i(8, 9), HIGH, true],
		[cloister_s + Vector2i(-12, 5), POOL, false], [cloister_s + Vector2i(12, 5), HIGH, false], [cloister_s + Vector2i(-8, -9), POOL, true],
		[hall_n + Vector2i(-10, 2), POOL, false], [hall_n + Vector2i(0, -5), HIGH, true], [hall_n + Vector2i(10, 2), HIGH, false],
		[hall_s + Vector2i(-10, -2), POOL, false], [hall_s + Vector2i(0, 5), HIGH, false], [hall_s + Vector2i(10, -2), HIGH, true],
		[chapel_nw + Vector2i(0, -2), POOL, false], [chapel_sw + Vector2i(0, 2), POOL, false],
		[chapel_ne + Vector2i(-3, 0), HIGH, false], [chapel_se + Vector2i(-3, 0), HIGH, false],
		[tower_ne + Vector2i(0, 1), HIGH, true], [tower_se + Vector2i(0, -1), HIGH, true],
	]:
		var pool: Array[String] = []
		pool.assign(p[1] as Array)
		b.wild_pack(p[0] as Vector2i + Vector2i(b.rng.randi_range(-1, 1), b.rng.randi_range(-1, 1)), pool, bool(p[2]))

	b.chest(chapel_nw + Vector2i(-5, -4))
	b.chest(chapel_sw + Vector2i(-5, 4))
	b.chest(tower_ne + Vector2i(0, 4))
	b.chest(tower_se + Vector2i(0, -4))
	b.chest(cloister_n + Vector2i(2, 0))
	b.chest(cloister_s + Vector2i(-2, 0))

	b.seal(Vector2i(16, cy))
	b.scatter(0.05, 1, func(_t: Vector2i) -> String:
		var r: float = b.rng.randf()
		return "prop_ice_spire" if r < 0.4 else ("prop_crystal" if r < 0.75 else ("prop_obelisk" if r < 0.9 else "prop_pillar")))
	return b.z


static func _plaza(b: ZoneBuilder, c: Vector2i, rx: int, ry: int, cut: int) -> void:
	b.octagon(c, rx, ry, cut, ZoneBuilder.FLOOR)
	b.octagon(c, rx - 2, ry - 2, maxi(1, cut - 1), ZoneBuilder.PATH)


static func _fissures(b: ZoneBuilder, cy: int, rotunda: Vector2i, mid: Vector2i, throne: Vector2i) -> void:
	b.rail(Vector2i(24, cy), Vector2i(128, cy))
	b.rail(Vector2i(50, 28), Vector2i(50, 84), 2)
	b.rail(Vector2i(82, 30), Vector2i(82, 82), 2)
	b.rail(Vector2i(115, 28), Vector2i(115, 84))
	for c: Vector2i in [rotunda, throne]:
		for d: Vector2i in ZoneBuilder.DIAGONALS:
			b.rail(c + d * 3, c + d * 8, 2)
	b.ring(rotunda, 5.6, 6.5, ZoneBuilder.ACCENT, true)
	b.ring(throne, 3.5, 4.4, ZoneBuilder.ACCENT, true)
	b.ring(throne, 11.6, 12.4, ZoneBuilder.ACCENT, true)
	b.tint_frame(Rect2i(mid.x - 4, mid.y - 4, 9, 9), ZoneBuilder.ACCENT, 2)


static func _props(b: ZoneBuilder, rotunda: Vector2i, mid: Vector2i, throne: Vector2i, cloisters: Array[Vector2i], halls: Array[Vector2i], chapels: Array[Vector2i], towers: Array[Vector2i]) -> void:
	b.prop(rotunda + Vector2i(0, -12), "prop_arch")
	b.corners(rotunda, 9, 9, "prop_ice_spire")
	b.corners(rotunda, 12, 4, "prop_obelisk")
	b.corners(mid, 8, 5, "prop_ice_spire")
	b.prop(throne + Vector2i(-15, -4), "prop_pylon")
	b.prop(throne + Vector2i(-15, 4), "prop_pylon")
	b.prop_ring(throne, 14.5, 12, "prop_ice_spire", PI / 12.0)
	b.corners(throne, 8, 14, "prop_pylon")
	for c: Vector2i in cloisters:
		b.corners(c, 14, 9, "prop_ice_spire")
		b.corners(c, 7, 10, "prop_pillar")
		b.corners(c, 14, 3, "prop_pillar")
		b.prop(c + Vector2i(0, -11), "prop_arch")
	for c: Vector2i in halls:
		b.corners(c, 11, 7, "prop_ice_spire")
		b.corners(c, 5, 9, "prop_pylon")
		b.prop(c + Vector2i(0, -9), "prop_arch")
	for c: Vector2i in chapels:
		b.corners(c, 6, 6, "prop_crystal")
		b.prop(c + Vector2i(0, -7), "prop_ice_spire")
		b.prop(c + Vector2i(0, 7), "prop_ice_spire")
	for c: Vector2i in towers:
		b.corners(c, 4, 2, "prop_crystal")
