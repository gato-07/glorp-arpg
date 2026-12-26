class_name ZoneDungeon
extends RefCounted
## Catedral de la Bobina Oscura: nártex, dos naves con raíles, coro central entre fosos, seis capillas,
## crucero, sacristías y el altar octogonal.

const POOL: Array[String] = ["void_acolyte", "void_acolyte", "coil_drone"]
const TECH: Array[String] = ["coil_drone", "coil_drone", "void_acolyte", "spore_crawler"]
const GATE: Array[String] = ["prop_arch", "prop_brazier", "prop_pylon"]


static func build(seed_value: int) -> ZoneData:
	var b: ZoneBuilder = ZoneBuilder.new({
		"id": "dungeon_boss", "name": "Catedral de la Bobina Oscura", "subtitle": "Altar del Arconte · Jefe Final",
		"type": GameEnums.ZoneType.DUNGEON_BOSS, "boss": "boss_archon", "salt": 0xD0B5,
	}, seed_value, 128, 100)
	var cy: int = 50
	var altar: Vector2i = Vector2i(104, cy)
	var naves: Array[int] = [32, 68]
	var chapel_x: Array[int] = [32, 52, 72]

	b.corridor([Vector2i(20, cy), Vector2i(92, cy)], 2, ZoneBuilder.PATH, 1)
	# Nártex y capilla del punto de control
	_room(b, Rect2i(4, 38, 19, 25))
	_room(b, Rect2i(5, 20, 14, 12))
	b.corridor([Vector2i(12, 28), Vector2i(12, 42)], 2, ZoneBuilder.PATH, 1)
	_room(b, Rect2i(5, 69, 14, 12))
	b.corridor([Vector2i(12, 58), Vector2i(12, 72)], 2, ZoneBuilder.PATH, 1)

	for ny: int in naves:
		_room(b, Rect2i(24, ny - 6, 56, 13))
	b.corridor([Vector2i(16, 26), Vector2i(26, 30)], 1, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(16, 75), Vector2i(26, 70)], 1, ZoneBuilder.PATH, 1)

	# Coro: relicario entre dos fosos, con pasos a ambas naves
	_room(b, Rect2i(36, 41, 34, 19))
	b.rect(Rect2i(39, 44, 9, 4), ZoneBuilder.GAP)
	b.rect(Rect2i(39, 53, 9, 4), ZoneBuilder.GAP)
	b.rect(Rect2i(58, 44, 9, 4), ZoneBuilder.GAP)
	b.rect(Rect2i(58, 53, 9, 4), ZoneBuilder.GAP)
	b.corridor([Vector2i(53, 34), Vector2i(53, 66)], 2, ZoneBuilder.PATH, 1)

	# Crucero
	_room(b, Rect2i(76, 22, 13, 57))
	# Capillas laterales y sacristías
	for x: int in chapel_x:
		_room(b, Rect2i(x - 7, 7, 15, 13))
		b.corridor([Vector2i(x, 16), Vector2i(x, 29)], 1, ZoneBuilder.PATH, 1)
		_room(b, Rect2i(x - 7, 81, 15, 13))
		b.corridor([Vector2i(x, 71), Vector2i(x, 84)], 1, ZoneBuilder.PATH, 1)
	# Paso entre capillas: camino alternativo a las naves
	b.corridor([Vector2i(38, 13), Vector2i(66, 13)], 1, ZoneBuilder.PATH, 0)
	b.corridor([Vector2i(38, 87), Vector2i(66, 87)], 1, ZoneBuilder.PATH, 0)
	for s: Rect2i in [Rect2i(97, 9, 16, 14), Rect2i(97, 78, 16, 14)]:
		_room(b, s)
	b.corridor([Vector2i(82, 26), Vector2i(82, 16), Vector2i(99, 16)], 1, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(82, 74), Vector2i(82, 84), Vector2i(99, 84)], 1, ZoneBuilder.PATH, 1)

	# Altar del Arconte
	b.octagon(altar, 18, 18, 11, ZoneBuilder.FLOOR)
	b.octagon(altar, 15, 15, 9, ZoneBuilder.PATH)
	for d: Vector2i in ZoneBuilder.DIAGONALS:
		b.octagon(altar + d * 9, 2, 2, 1, ZoneBuilder.GAP)

	_rails(b, naves, chapel_x, altar)

	b.spawn("default", Vector2i(16, cy))
	b.spawn("from_clockwork", Vector2i(16, cy))
	b.spawn("from_glacier", Vector2i(16, cy))
	b.waypoint(Vector2i(12, 25))
	b.boss(altar + Vector2i(3, 0), Rect2i(altar.x - 18, altar.y - 18, 37, 37))
	b.portal(Vector2i(8, cy), "bone_clockwork", "from_boss", "Osario Mecánico", GATE)

	_props(b, naves, chapel_x, altar)

	for i: int in range(2):
		var ny: int = naves[i]
		b.wild_pack(Vector2i(33 + i * 4, ny + 2), POOL)
		b.wild_pack(Vector2i(52 - i * 4, ny - 3), TECH, i == 0)
		b.wild_pack(Vector2i(69, ny + 1), TECH, i == 1)
	b.wild_pack(Vector2i(43, cy), POOL)
	b.wild_pack(Vector2i(63, cy), TECH, true)
	b.wild_pack(Vector2i(82, 42), TECH)
	b.wild_pack(Vector2i(82, 60), POOL)
	for i: int in range(3):
		b.wild_pack(Vector2i(chapel_x[i], 12), POOL if i < 2 else TECH, i == 2)
		b.wild_pack(Vector2i(chapel_x[i], 88), TECH if i < 2 else POOL, i == 0)
	b.wild_pack(Vector2i(104, 15), TECH, true)

	b.chest(Vector2i(53, 43))
	b.chest(Vector2i(32, 9))
	b.chest(Vector2i(72, 91))
	b.chest(Vector2i(108, 12))
	b.chest(Vector2i(108, 88))
	b.chest(Vector2i(12, 77))

	b.seal(Vector2i(16, cy))
	b.scatter(0.035, 1, func(t: Vector2i) -> String:
		if (t - altar).length_squared() < 400:
			return ""
		var r: float = b.rng.randf()
		return "prop_pillar" if r < 0.4 else ("prop_crystal" if r < 0.65 else ("prop_brazier" if r < 0.85 else "prop_pylon")))
	return b.z


static func _room(b: ZoneBuilder, r: Rect2i) -> void:
	b.rect(r, ZoneBuilder.FLOOR)
	b.rect(r.grow(-2), ZoneBuilder.PATH)


static func _rails(b: ZoneBuilder, naves: Array[int], chapel_x: Array[int], altar: Vector2i) -> void:
	for ny: int in naves:
		for s: int in [-1, 1]:
			b.rail(Vector2i(26, ny + s * 3), Vector2i(77, ny + s * 3))
		# Traviesas: marcan los accesos a cada capilla
		for x: int in chapel_x:
			b.rail(Vector2i(x - 2, ny - 3), Vector2i(x - 2, ny + 3))
			b.rail(Vector2i(x + 2, ny - 3), Vector2i(x + 2, ny + 3))
	b.rail(Vector2i(24, altar.y), Vector2i(90, altar.y), 1)
	b.rail(Vector2i(82, 26), Vector2i(82, 74), 1)
	b.rail(altar + Vector2i(-13, 0), altar + Vector2i(13, 0))
	b.rail(altar + Vector2i(0, -13), altar + Vector2i(0, 13))
	b.tint_frame(Rect2i(altar.x - 5, altar.y - 5, 11, 11), ZoneBuilder.ACCENT)
	b.ring(altar, 11.6, 12.4, ZoneBuilder.ACCENT, true)
	b.tint_frame(Rect2i(50, 47, 7, 7), ZoneBuilder.ACCENT)


static func _props(b: ZoneBuilder, naves: Array[int], chapel_x: Array[int], altar: Vector2i) -> void:
	for ny: int in naves:
		for x: int in range(27, 80, 6):
			b.prop(Vector2i(x, ny - 6), "prop_pillar" if x % 12 == 3 else "prop_brazier")
			b.prop(Vector2i(x, ny + 6), "prop_brazier" if x % 12 == 3 else "prop_pillar")
	for x: int in chapel_x:
		for y: int in [13, 87]:
			b.corners(Vector2i(x, y), 6, 5, "prop_crystal")
			b.corners(Vector2i(x, y), 3, 5, "prop_brazier")
		b.prop(Vector2i(x, 82), "prop_arch")
	b.corners(Vector2i(53, 50), 7, 8, "prop_pylon")
	b.corners(Vector2i(53, 50), 15, 8, "prop_obelisk")
	b.corners(Vector2i(12, 26), 5, 4, "prop_brazier")
	b.corners(Vector2i(12, 75), 5, 4, "prop_brazier")
	b.corners(Vector2i(13, 50), 8, 10, "prop_obelisk")
	for y: int in range(26, 78, 8):
		b.prop(Vector2i(76, y), "prop_pylon")
		b.prop(Vector2i(88, y), "prop_pylon")
	for c: Vector2i in [Vector2i(104, 15), Vector2i(104, 85)]:
		b.corners(c, 6, 5, "prop_pylon")
	b.prop(altar + Vector2i(0, -17), "prop_arch")
	b.prop_ring(altar, 16.0, 12, "prop_pylon", PI / 12.0)
	b.corners(altar, 7, 16, "prop_brazier")
	b.corners(altar, 16, 7, "prop_crystal")
