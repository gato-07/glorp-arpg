class_name ZoneDunes
extends RefCounted
## Dunas de Vidrio: se cruza en diagonal, de abajo a la izquierda a arriba a la derecha. Dunas en media
## luna peinadas todas por el mismo viento, cráteres donde el rayo fundió la arena y un templo a medio
## tragar con su avenida de columnas.

const POOL: Array[String] = ["glass_scarab", "glass_scarab", "spore_crawler", "coil_drone"]
const RUINS: Array[String] = ["bone_sentinel", "bone_sentinel", "glass_scarab", "coil_drone"]
const CRATER: Array[String] = ["glass_scarab", "coil_drone", "bone_sentinel", "glass_scarab"]
const GATE: Array[String] = ["prop_buried_arch", "prop_glass_lamp", "prop_glass_shard"]
const CAVE_FRAME: Array[String] = ["prop_fulgurite", "prop_glass_lamp", "prop_glass_shard"]
const W: int = 172
const H: int = 124


static func build(seed_value: int) -> ZoneData:
	var b: ZoneBuilder = ZoneBuilder.new({
		"id": "glass_dunes", "name": "Dunas de Vidrio", "subtitle": "Donde cae el rayo · %s" % ZoneRegistry.level_text("glass_dunes"),
		"type": GameEnums.ZoneType.GLASS_DUNES, "boss": "boss_scorpion", "salt": 0x61A5,
	}, seed_value, W, H)

	var arrival := Vector2i(19, 100 + b.rng.randi_range(-5, 5))
	var entry_gate := Vector2i(10, arrival.y)
	var lair := Vector2i(134, 32 + b.rng.randi_range(-3, 6))
	var exit_spawn := Vector2i(157, lair.y)
	var exit_gate := Vector2i(164, lair.y)
	var oasis := Vector2i(76 + b.rng.randi_range(-7, 7), 66 + b.rng.randi_range(-6, 6))
	var temple := Vector2i(40 + b.rng.randi_range(-4, 5), 30 + b.rng.randi_range(-3, 4))
	var north := Vector2i(88 + b.rng.randi_range(-6, 6), 20 + b.rng.randi_range(-3, 3))
	var south := Vector2i(82 + b.rng.randi_range(-8, 8), 103 + b.rng.randi_range(-4, 3))
	var basin := Vector2i(136 + b.rng.randi_range(-6, 6), 90 + b.rng.randi_range(-6, 6))
	# La boca, en la hondonada del sureste o en el flanco del oeste
	var cave_pos: Vector2i = Vector2i(b.rng.randi_range(104, 114), b.rng.randi_range(96, 108)) if b.rng.randf() < 0.5 else Vector2i(b.rng.randi_range(18, 30), b.rng.randi_range(56, 66))

	b.organic_field(8.0, 8.0, ZoneBuilder.FLOOR, 5.0)
	b.clearing(arrival, 12.0, 10.0, ZoneBuilder.FLOOR, 0.06)
	b.clearing(entry_gate, 7.0, 6.0, ZoneBuilder.FLOOR, 0.05)
	b.clearing(exit_spawn, 8.0, 8.0, ZoneBuilder.FLOOR, 0.05)
	b.clearing(exit_gate, 6.0, 6.0, ZoneBuilder.FLOOR, 0.05)

	var keep: Array[Vector2i] = [arrival, entry_gate, lair, exit_spawn, exit_gate, oasis, temple, north, south, basin, cave_pos]
	_dunes(b, keep, lair)
	var craters: Array[Vector2i] = _craters(b, keep)

	b.clearing(oasis, 13.0, 11.0, ZoneBuilder.FLOOR, 0.06)
	b.clearing(cave_pos, 8.0, 7.0, ZoneBuilder.FLOOR, 0.05)
	b.wide_trail(arrival, oasis, 2, 4, 0.12)
	b.wide_trail(oasis, lair, 2, 4, 0.12)
	b.wide_trail(lair, exit_gate, 2, 4, 0.0)
	var steps: Vector2i = temple + Vector2i(0, 15) # se pasa por delante del templo, no a través
	for lane: Array in [[arrival, steps], [steps, temple], [steps, north], [north, lair], [arrival, south], [south, basin], [basin, lair + Vector2i(6, 12)], [steps, oasis], [oasis, south]]:
		b.open_lane(lane[0], lane[1], 4, 0.12)
	for d: Vector2i in [oasis, arrival if cave_pos.x < 60 else basin]:
		b.open_lane(cave_pos, d, 4, 0.10)

	_temple(b, temple)
	_avenue(b, temple, oasis)
	_glass_pit(b, oasis, 9)
	# El cráter mayor: arena fundida en anillos, con cuatro lenguas de vidrio
	b.octagon(lair, 18, 18, 10, ZoneBuilder.FLOOR)
	b.ring(lair, 14.4, 15.6, ZoneBuilder.ACCENT, true)
	b.ring(lair, 7.4, 13.6, ZoneBuilder.PATH, true)
	for d: Vector2i in ZoneBuilder.DIAGONALS:
		b.octagon(lair + d * 12, 2, 2, 1, ZoneBuilder.GAP)
	b.smooth_specks()

	b.spawn("default", arrival)
	b.spawn(ZoneLinks.tag_from("dungeon_boss"), arrival)
	b.spawn(ZoneLinks.tag_from("amber_hive"), exit_spawn)
	b.waypoint(oasis + Vector2i(0, 9))
	b.cave_site(cave_pos, CAVE_FRAME)
	b.boss(lair + Vector2i(2, 0), Rect2i(lair.x - 18, lair.y - 18, 37, 37))
	b.portal(entry_gate, "dungeon_boss", "", "", GATE)
	b.portal(exit_gate, "amber_hive", "", "", GATE)

	_props(b, oasis, temple, lair, craters)
	for ch: Vector2i in [
		temple + Vector2i(0, -3), north + Vector2i(0, -5), south + Vector2i(4, 5), basin + Vector2i(6, 6),
		Vector2i(b.rng.randi_range(14, 24), b.rng.randi_range(16, 26)),
		Vector2i(b.rng.randi_range(152, 162), b.rng.randi_range(96, 108)),
		Vector2i(b.rng.randi_range(106, 114), b.rng.randi_range(56, 74)),
	]:
		b.chest(ch)

	var specs: Array[Array] = [
		[Vector2i(40, 88), POOL, false], [Vector2i(44, 108), POOL, false], [Vector2i(58, 98), POOL, true], [Vector2i(28, 74), POOL, false],
		[Vector2i(46, 70), POOL, false], [Vector2i(58, 80), POOL, false],
		[temple + Vector2i(-6, 2), RUINS, false], [temple + Vector2i(6, 2), RUINS, true], [temple + Vector2i(16, 8), RUINS, false], [Vector2i(20, 40), RUINS, false],
		[Vector2i(62, 44), RUINS, false], [north + Vector2i(-10, 2), POOL, false], [north + Vector2i(8, 3), CRATER, true], [Vector2i(74, 34), POOL, false],
		[oasis + Vector2i(15, -8), CRATER, false], [oasis + Vector2i(14, 9), CRATER, false], [Vector2i(98, 48), CRATER, true], [Vector2i(108, 60), CRATER, false],
		[south + Vector2i(-10, 0), POOL, false], [south + Vector2i(9, -3), CRATER, true], [Vector2i(100, 84), POOL, false], [Vector2i(118, 78), CRATER, false],
		[basin + Vector2i(-8, 0), CRATER, true], [basin + Vector2i(8, -4), RUINS, false], [Vector2i(152, 76), CRATER, false], [Vector2i(150, 106), RUINS, false],
		[Vector2i(128, 62), CRATER, false], [Vector2i(144, 60), CRATER, true], [Vector2i(108, 32), CRATER, false], [Vector2i(108, 14), CRATER, false],
		[cave_pos + Vector2i(0, -16), CRATER, true], [Vector2i(124, 108), POOL, false],
	]
	_packs(b, specs)
	for c: Vector2i in craters:
		for _i: int in range(3):
			b.safe_hazard(c + Vector2i(b.rng.randi_range(-8, 8), b.rng.randi_range(-8, 8)), "glass")
	for _i: int in range(10):
		b.safe_hazard(Vector2i(b.rng.randi_range(40, 150), b.rng.randi_range(14, 110)), "glass")

	b.seal(arrival)
	b.scatter(0.013, 2, func(t: Vector2i) -> String:
		if (t - lair).length_squared() < 330:
			return ""
		var r: float = b.rng.randf()
		if (t - temple).length_squared() < 700 and r < 0.6:
			return "prop_dune_column" if r < 0.3 else ("prop_dune_statue" if r < 0.38 else "prop_dry_bush")
		return "prop_dry_bush" if r < 0.45 else ("prop_glass_shard" if r < 0.78 else ("prop_fulgurite" if r < 0.9 else "prop_dune_column")))
	return b.z


static func _packs(b: ZoneBuilder, specs: Array[Array]) -> void:
	for spec: Array in specs:
		var pool: Array[String] = []
		pool.assign(spec[1] as Array)
		b.safe_wild_pack((spec[0] as Vector2i) + Vector2i(b.rng.randi_range(-3, 3), b.rng.randi_range(-2, 2)), pool, bool(spec[2]))


## Medias lunas: un disco con otro disco restado a sotavento. Todas miran al mismo lado.
static func _dunes(b: ZoneBuilder, keep: Array[Vector2i], lair: Vector2i) -> void:
	var wind := Vector2.from_angle(b.rng.randf_range(-0.75, -0.35))
	var placed: int = 0
	for _i: int in range(170):
		var c := Vector2i(b.rng.randi_range(16, W - 16), b.rng.randi_range(12, H - 12))
		var r: float = b.rng.randf_range(7.0, 12.5)
		if Vector2(c - lair).length() < 20.0 + r or keep.any(func(k: Vector2i) -> bool: return Vector2(c - k).length() < r + 3.5):
			continue
		_crescent(b, Vector2(c), r, wind)
		keep.append(c)
		placed += 1
		if placed >= 20:
			return


static func _crescent(b: ZoneBuilder, c: Vector2, r: float, wind: Vector2) -> void:
	var bite: Vector2 = c + wind * r * 0.62
	for y: int in range(floori(c.y - r), ceili(c.y + r) + 1):
		for x: int in range(floori(c.x - r), ceili(c.x + r) + 1):
			var p := Vector2(x, y)
			if p.distance_squared_to(c) <= r * r and p.distance_squared_to(bite) > r * r * 0.92:
				b.put(x, y, ZoneBuilder.WALL)


static func _craters(b: ZoneBuilder, keep: Array[Vector2i]) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	for _i: int in range(70):
		var c := Vector2i(b.rng.randi_range(26, W - 26), b.rng.randi_range(18, H - 18))
		if keep.any(func(k: Vector2i) -> bool: return Vector2(c - k).length() < 13.0):
			continue
		b.clearing(c, 7.5, 6.8, ZoneBuilder.FLOOR, 0.08)
		_glass_pit(b, c, 7)
		keep.append(c)
		out.append(c)
		if out.size() >= 6:
			break
	return out


## Charco de vidrio aún blando con rayos de arena fundida alrededor.
static func _glass_pit(b: ZoneBuilder, c: Vector2i, reach: int) -> void:
	b.clearing(c, float(reach) * 0.46, float(reach) * 0.38, ZoneBuilder.GAP, 0.16)
	var turn: float = b.rng.randf() * TAU
	for i: int in range(7):
		var dir := Vector2.from_angle(turn + TAU * float(i) / 7.0 + b.rng.randf_range(-0.2, 0.2))
		var far: float = float(reach) * b.rng.randf_range(0.8, 1.35)
		b.rail(c + Vector2i((dir * float(reach) * 0.5).round()), c + Vector2i((dir * far).round()))


## Templo de muros gruesos con la esquina hundida y dos entradas anchas.
static func _temple(b: ZoneBuilder, c: Vector2i) -> void:
	b.rect(Rect2i(c.x - 13, c.y - 9, 27, 19), ZoneBuilder.FLOOR)
	b.rect(Rect2i(c.x - 12, c.y - 8, 25, 3), ZoneBuilder.WALL)
	for s: int in [-1, 1]:
		b.rect(Rect2i(c.x + s * 11 - 1, c.y - 8, 3, 6), ZoneBuilder.WALL)
		b.rect(Rect2i(c.x + s * 11 - 1, c.y + 5, 3, 4), ZoneBuilder.WALL)
		b.rect(Rect2i(c.x + (5 if s > 0 else -12), c.y + 7, 8, 2), ZoneBuilder.WALL)
	b.rect(Rect2i(c.x - 8, c.y - 4, 17, 10), ZoneBuilder.PATH)
	b.tint_frame(Rect2i(c.x - 5, c.y - 3, 11, 7), ZoneBuilder.ACCENT, 3)


## Avenida de columnas del templo al cráter del punto de control.
static func _avenue(b: ZoneBuilder, a: Vector2i, to: Vector2i) -> void:
	var dir: Vector2 = Vector2(to - a).normalized()
	var side: Vector2 = dir.orthogonal()
	var far: float = Vector2(to - a).length() - 14.0
	var at: float = 17.0
	while at < far:
		for s: int in [-1, 1]:
			if b.rng.randf() < 0.75:
				b.prop(Vector2i((Vector2(a) + dir * at + side * 5.0 * float(s)).round()), "prop_dune_column", 2)
		at += 6.0


static func _props(b: ZoneBuilder, oasis: Vector2i, temple: Vector2i, lair: Vector2i, craters: Array[Vector2i]) -> void:
	b.prop_ring(oasis, 10.0, 6, "prop_glass_lamp", PI / 6.0)
	b.prop_ring(oasis, 5.5, 5, "prop_fulgurite", 0.3)
	b.corners(temple, 7, 4, "prop_glass_lamp")
	b.prop(temple + Vector2i(-3, -4), "prop_dune_statue", 2)
	b.prop(temple + Vector2i(3, -4), "prop_dune_statue", 2)
	b.prop_ring(lair, 16.8, 12, "prop_fulgurite", PI / 12.0)
	b.corners(lair, 16, 6, "prop_glass_lamp")
	b.prop(lair + Vector2i(0, -17), "prop_buried_arch", 2)
	for c: Vector2i in craters:
		b.prop_ring(c, 6.0, 4, "prop_fulgurite", b.rng.randf() * TAU)
		b.prop(c + Vector2i(b.rng.randi_range(-5, 5), 6), "prop_glass_shard")
	for _i: int in range(14):
		b.prop(Vector2i(b.rng.randi_range(12, W - 12), b.rng.randi_range(12, H - 12)), "decal_glass_crack")
