class_name ZoneDungeon
extends RefCounted
## Catedral de la Bobina Oscura: gran basílica cavernosa de naves columnadas abiertas, coro central
## entre fosos abisales, capillas con arcos anchos, crucero monumental y altar del Arconte.

const POOL: Array[String] = ["void_acolyte", "void_acolyte", "coil_drone", "bone_sentinel"]
const TECH: Array[String] = ["coil_drone", "coil_drone", "bone_sentinel", "void_acolyte", "spore_crawler"]
const GATE: Array[String] = ["prop_arch", "prop_brazier", "prop_pylon"]
const CAVE_FRAME: Array[String] = ["prop_arch", "prop_brazier", "prop_obelisk"]


static func build(seed_value: int) -> ZoneData:
	var b: ZoneBuilder = ZoneBuilder.new({
		"id": "dungeon_boss", "name": "Catedral de la Bobina Oscura", "subtitle": "Altar del Arconte · %s" % ZoneRegistry.level_text("dungeon_boss"),
		"type": GameEnums.ZoneType.DUNGEON_BOSS, "boss": "boss_archon", "salt": 0xD0B5,
	}, seed_value, 154, 118)

	var cy: int = 59
	var arrival: Vector2i = Vector2i(18, cy)
	var entry_gate: Vector2i = Vector2i(9, cy)
	var choir: Vector2i = Vector2i(64 + b.rng.randi_range(-4, 4), cy + b.rng.randi_range(-3, 3))
	var altar: Vector2i = Vector2i(124, cy)
	var naves: Array[int] = [32, 86]
	var chapel_x: Array[int] = [38, 62, 86]

	# Boca de caverna en un ábside subterráneo al norte o al sur, variando por semilla
	var cave_side: int = -1 if b.rng.randf() < 0.5 else 1
	var cave_chapel: int = b.rng.randi_range(0, 2)
	var cave_pos: Vector2i = Vector2i(chapel_x[cave_chapel] + b.rng.randi_range(-2, 2), 13 if cave_side < 0 else 105)

	# Gran cuerpo principal de la basílica: nártex, naves abiertas, coro y crucero amplio
	_room(b, Rect2i(5, 36, 22, 47)) # Nártex
	_room(b, Rect2i(24, 21, 78, 77)) # Gran salón basilical abierto (naves + coro + crucero)
	_room(b, Rect2i(6, 16, 18, 18)) # Capilla noroeste
	_room(b, Rect2i(6, 85, 18, 18)) # Capilla suroeste
	# Enlaces de 7+ casillas entre nártex y capillas occidentales
	b.corridor([Vector2i(15, 30), Vector2i(15, 42)], 3, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(15, 76), Vector2i(15, 89)], 3, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(20, 26), Vector2i(30, 30)], 3, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(20, 92), Vector2i(30, 88)], 3, ZoneBuilder.PATH, 1)

	# Capillas laterales abiertas con arcos de 9 casillas y galería exterior continua
	for x: int in chapel_x:
		_room(b, Rect2i(x - 8, 7, 17, 15))
		b.rect(Rect2i(x - 4, 18, 9, 8), ZoneBuilder.PATH)
		_room(b, Rect2i(x - 8, 96, 17, 15))
		b.rect(Rect2i(x - 4, 92, 9, 8), ZoneBuilder.PATH)
	b.corridor([Vector2i(36, 14), Vector2i(88, 14)], 2, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(36, 104), Vector2i(88, 104)], 2, ZoneBuilder.PATH, 1)

	# Sacristías amplias al norte y al sur del altar, abiertas al crucero y al altar
	for s: Rect2i in [Rect2i(104, 11, 28, 20), Rect2i(104, 87, 28, 20)]:
		_room(b, s)
	b.corridor([Vector2i(96, 26), Vector2i(108, 22)], 3, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(96, 92), Vector2i(108, 96)], 3, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(124, 28), Vector2i(124, 44)], 3, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(124, 74), Vector2i(124, 90)], 3, ZoneBuilder.PATH, 1)

	# Columnatas estructurales (pilares macizos con vanos de 9+ casillas) que dividen las tres naves
	var pier_shift: int = b.rng.randi_range(-2, 2)
	for px: int in [36 + pier_shift, 52 + pier_shift, 74 + pier_shift, 90 + pier_shift]:
		b.rect(Rect2i(px - 2, 41, 5, 5), ZoneBuilder.WALL)
		b.rect(Rect2i(px - 2, 72, 5, 5), ZoneBuilder.WALL)

	# Fosos abisales del coro: flanquean el punto de control dejando pasillos de 7+ casillas
	b.rect(Rect2i(choir.x - 16, choir.y - 10, 10, 5), ZoneBuilder.GAP)
	b.rect(Rect2i(choir.x - 16, choir.y + 6, 10, 5), ZoneBuilder.GAP)
	b.rect(Rect2i(choir.x + 7, choir.y - 10, 10, 5), ZoneBuilder.GAP)
	b.rect(Rect2i(choir.x + 7, choir.y + 6, 10, 5), ZoneBuilder.GAP)

	# Calzadas procesionales anchas (7+ casillas) en las tres rutas hacia el altar
	b.corridor([Vector2i(20, cy), Vector2i(108, cy)], 3, ZoneBuilder.PATH, 2)
	b.corridor([Vector2i(28, naves[0]), Vector2i(102, naves[0])], 3, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(28, naves[1]), Vector2i(102, naves[1])], 3, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(choir.x, 24), Vector2i(choir.x, 94)], 3, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(98, 22), Vector2i(98, 96)], 3, ZoneBuilder.PATH, 1)

	# Altar del Arconte (mismo tamaño exacto 37x37)
	b.octagon(altar, 18, 18, 11, ZoneBuilder.FLOOR)
	b.octagon(altar, 15, 15, 9, ZoneBuilder.PATH)
	for d: Vector2i in ZoneBuilder.DIAGONALS:
		b.octagon(altar + d * 9, 2, 2, 1, ZoneBuilder.GAP)

	# Puerta trasera, detrás del altar: de aquí se sigue el viaje
	var exit_gate: Vector2i = Vector2i(148, cy)
	b.corridor([Vector2i(139, cy), exit_gate], 3, ZoneBuilder.PATH, 0)

	_rails(b, naves, chapel_x, choir, altar)
	b.smooth_specks()

	b.spawn("default", arrival)
	b.spawn("from_clockwork", arrival)
	b.spawn("from_glacier", arrival)
	b.waypoint(choir)
	b.cave_site(cave_pos, CAVE_FRAME)
	b.boss(altar + Vector2i(3, 0), Rect2i(altar.x - 18, altar.y - 18, 37, 37))
	b.portal(entry_gate, "bone_clockwork", "from_boss", "Osario Mecánico", GATE)
	b.portal(exit_gate, "glass_dunes", "", "", GATE)

	_props(b, naves, chapel_x, choir, altar)

	# 7 cofres (+1) repartidos en capillas (evitando la de la caverna), sacristías y alas del coro
	var pick_same: int = (cave_chapel + 1 + b.rng.randi_range(0, 1)) % 3
	var pick_opp: int = b.rng.randi_range(0, 2)
	for ch: Vector2i in [
		Vector2i(12, 22),
		Vector2i(12, 95),
		Vector2i(chapel_x[pick_same], 10 if cave_side < 0 else 108),
		Vector2i(chapel_x[pick_opp], 108 if cave_side < 0 else 10),
		Vector2i(124, 16),
		Vector2i(124, 102),
		choir + Vector2i(0, -14 if b.rng.randf() < 0.5 else 14),
	]:
		b.chest(ch)

	# 22 packs (7 de campeón), densidad creciente hacia el crucero y las sacristías
	var pack_specs: Array[Array] = [
		# Naves norte y sur (lejos de la llegada >= 14.5)
		[Vector2i(36, naves[0]), POOL, false],
		[Vector2i(58, naves[0] - 2), TECH, true],
		[Vector2i(80, naves[0] + 2), TECH, false],
		[Vector2i(36, naves[1]), POOL, false],
		[Vector2i(58, naves[1] + 2), TECH, false],
		[Vector2i(80, naves[1] - 2), TECH, true],
		# Coro central
		[Vector2i(44, cy), POOL, false],
		[Vector2i(80, cy), TECH, true],
		# Capillas occidentales y laterales
		[Vector2i(15, 22), POOL, false],
		[Vector2i(15, 96), POOL, false],
		[Vector2i(chapel_x[0], 14), POOL, false],
		[Vector2i(chapel_x[1], 14), TECH, false],
		[Vector2i(chapel_x[2], 14), TECH, true],
		[Vector2i(chapel_x[0], 104), TECH, true],
		[Vector2i(chapel_x[1], 104), POOL, false],
		[Vector2i(chapel_x[2], 104), TECH, false],
		# Guardia de la boca de caverna
		[cave_pos + Vector2i(0, 9 if cave_side < 0 else -9), TECH, true],
		# Crucero y sacristías (alta densidad ante el Arconte)
		[Vector2i(98, 44), TECH, false],
		[Vector2i(98, 74), TECH, false],
		[Vector2i(98, cy), TECH, false],
		[Vector2i(116, 20), TECH, true],
		[Vector2i(116, 98), TECH, false],
	]
	for spec: Array in pack_specs:
		var jitter: Vector2i = Vector2i(b.rng.randi_range(-2, 2), b.rng.randi_range(-2, 2))
		var pool: Array[String] = []
		pool.assign(spec[1] as Array)
		b.safe_wild_pack((spec[0] as Vector2i) + jitter, pool, bool(spec[2]), 14.5)

	b.seal(arrival)
	b.scatter(0.011, 2, func(t: Vector2i) -> String:
		if (t - altar).length_squared() < 400:
			return ""
		var r: float = b.rng.randf()
		return "prop_pillar" if r < 0.4 else ("prop_crystal" if r < 0.65 else ("prop_brazier" if r < 0.85 else "prop_pylon")))
	return b.z


static func _room(b: ZoneBuilder, r: Rect2i) -> void:
	b.rect(r, ZoneBuilder.FLOOR)
	b.rect(r.grow(-2), ZoneBuilder.PATH)


static func _rails(b: ZoneBuilder, naves: Array[int], chapel_x: Array[int], choir: Vector2i, altar: Vector2i) -> void:
	for ny: int in naves:
		for s: int in [-1, 1]:
			b.rail(Vector2i(28, ny + s * 3), Vector2i(98, ny + s * 3))
		for x: int in chapel_x:
			b.rail(Vector2i(x - 2, ny - 3), Vector2i(x - 2, ny + 3))
			b.rail(Vector2i(x + 2, ny - 3), Vector2i(x + 2, ny + 3))
	b.rail(Vector2i(26, altar.y), Vector2i(106, altar.y), 1)
	b.rail(Vector2i(98, 26), Vector2i(98, 92), 1)
	b.rail(altar + Vector2i(-13, 0), altar + Vector2i(13, 0))
	b.rail(altar + Vector2i(0, -13), altar + Vector2i(0, 13))
	b.tint_frame(Rect2i(altar.x - 5, altar.y - 5, 11, 11), ZoneBuilder.ACCENT)
	b.ring(altar, 11.6, 12.4, ZoneBuilder.ACCENT, true)
	b.tint_frame(Rect2i(choir.x - 4, choir.y - 4, 9, 9), ZoneBuilder.ACCENT)


static func _props(b: ZoneBuilder, naves: Array[int], chapel_x: Array[int], choir: Vector2i, altar: Vector2i) -> void:
	for ny: int in naves:
		for x: int in range(30, 96, 8):
			b.prop(Vector2i(x, ny - 7), "prop_pillar" if x % 16 == 6 else "prop_brazier")
			b.prop(Vector2i(x, ny + 7), "prop_brazier" if x % 16 == 6 else "prop_pillar")
	for x: int in chapel_x:
		for y: int in [14, 104]:
			b.corners(Vector2i(x, y), 6, 5, "prop_crystal")
			b.corners(Vector2i(x, y), 3, 5, "prop_brazier")
		b.prop(Vector2i(x, 98), "prop_arch")
	b.corners(choir, 6, 6, "prop_pylon")
	b.corners(choir, 18, 7, "prop_obelisk")
	b.corners(Vector2i(15, 24), 5, 5, "prop_brazier")
	b.corners(Vector2i(15, 94), 5, 5, "prop_brazier")
	b.corners(Vector2i(14, 59), 7, 12, "prop_obelisk")
	for y: int in range(28, 92, 10):
		b.prop(Vector2i(92, y), "prop_pylon")
		b.prop(Vector2i(102, y), "prop_pylon")
	for c: Vector2i in [Vector2i(118, 20), Vector2i(118, 98)]:
		b.corners(c, 8, 6, "prop_pylon")
	b.prop(altar + Vector2i(0, -17), "prop_arch")
	b.prop_ring(altar, 16.0, 12, "prop_pylon", PI / 12.0)
	b.corners(altar, 7, 16, "prop_brazier")
	b.corners(altar, 16, 7, "prop_crystal")
