class_name ZoneRails
extends RefCounted
## Vías Anegadas: una estación de maniobras bajo el agua. Cuatro terraplenes con raíles de lado a
## lado, andenes donde se ensanchan y pasarelas que saltan de una vía a otra.

const WET: Array[String] = ["volt_leech", "volt_leech", "coil_drone", "bone_sentinel"]
const DRY: Array[String] = ["bone_sentinel", "coil_drone", "void_acolyte", "volt_leech"]
const GATE: Array[String] = ["prop_dead_signal", "prop_skull_lantern", "prop_rail_buffer"]
const W: int = 140
const H: int = 100
const TRACKS: Array[int] = [17, 39, 61, 83]


static func build(seed_value: int) -> ZoneData:
	var b: ZoneBuilder = ZoneBuilder.new({
		"id": "drowned_rails", "name": "Vías Anegadas", "subtitle": "Estación Hundida · %s" % ZoneRegistry.level_text("drowned_rails"),
		"type": GameEnums.ZoneType.DROWNED_RAILS, "boss": "", "salt": 0xD2A1,
	}, seed_value, W, H)
	b.rect(Rect2i(4, 4, W - 8, H - 8), ZoneBuilder.GAP)
	var west := Vector2i(16, TRACKS[2])
	var east := Vector2i(123, TRACKS[1])

	# Andenes: tres por vía, desplazados para que ninguna quede igual que la de al lado
	var docks: Array[Array] = []
	for k: int in range(4):
		var row: Array[Vector2i] = []
		for i: int in range(3):
			row.append(Vector2i(38 + i * 30 + (8 if k % 2 == 1 else -4) + b.rng.randi_range(-4, 4), TRACKS[k]))
		docks.append(row)
	for k: int in range(4):
		var from: int = 14 if k == 2 else 20 + b.rng.randi_range(0, 6)
		var to: int = 126 if k == 1 else 118 - b.rng.randi_range(0, 6)
		b.rect(Rect2i(from, TRACKS[k] - 2, to - from, 5), ZoneBuilder.FLOOR)
		for i: int in range(3):
			var half := Vector2i(b.rng.randi_range(7, 9), b.rng.randi_range(5, 6))
			b.octagon(docks[k][i], half.x, half.y, 3, ZoneBuilder.FLOOR)
		b.rect(Rect2i(from, TRACKS[k] - 1, to - from, 3), ZoneBuilder.PATH)
	b.octagon(west, 9, 8, 4, ZoneBuilder.FLOOR)
	b.octagon(east, 9, 8, 4, ZoneBuilder.FLOOR)

	# Pasarelas entre vías: dos o tres por hueco, y las dos cabeceras siempre
	for k: int in range(3):
		var at: Array[int] = [27 + b.rng.randi_range(0, 4), 62 + b.rng.randi_range(-6, 6), 109 + b.rng.randi_range(-4, 0)]
		for x: int in at:
			b.corridor([Vector2i(x, TRACKS[k]), Vector2i(x, TRACKS[k + 1])], 1, ZoneBuilder.PATH, 0)

	# Vagones varados que obligan a rodear, y cortes de vía salvados por el andén
	for k: int in range(4):
		for _i: int in range(2):
			var x: int = b.rng.randi_range(30, 108)
			if docks[k].any(func(d: Vector2i) -> bool: return absi(d.x - x) < 6):
				b.rect(Rect2i(x - 2, TRACKS[k], 5, 1), ZoneBuilder.WALL)

	# Islotes con cofre, colgados de una pasarela
	var islets: Array[Vector2i] = [Vector2i(50, 7), Vector2i(98, 7), Vector2i(44, 93), Vector2i(92, 93)]
	for i: int in range(4):
		b.octagon(islets[i], 5, 2, 1, ZoneBuilder.FLOOR)
		b.corridor([islets[i], Vector2i(islets[i].x, TRACKS[0 if i < 2 else 3])], 1, ZoneBuilder.PATH, 0)

	for k: int in range(4):
		for s: int in [-1, 1]:
			b.rail(Vector2i(14, TRACKS[k] + s), Vector2i(126, TRACKS[k] + s), 3)

	var stop: Vector2i = docks[2][1]
	var lair: Vector2i = docks[1][2]
	b.octagon(stop, 9, 6, 3, ZoneBuilder.FLOOR)
	b.octagon(stop, 4, 3, 1, ZoneBuilder.PATH)
	b.octagon(lair, 11, 8, 4, ZoneBuilder.FLOOR)
	b.ring(lair, 5.6, 6.5, ZoneBuilder.ACCENT, true)

	b.spawn("default", west)
	b.spawn(ZoneLinks.tag_from("volt_marsh"), west)
	b.spawn(ZoneLinks.tag_from("bone_clockwork"), east)
	b.waypoint(stop)
	b.portal(Vector2i(10, TRACKS[2]), "volt_marsh", "", "", GATE)
	b.portal(Vector2i(129, TRACKS[1]), "bone_clockwork", "", "", GATE)
	b.z.guardian_tile = lair
	b.must_reach(lair)
	b.reserve(lair, 3)

	b.prop(stop + Vector2i(0, -5), "prop_dynamo")
	b.corners(stop, 6, 4, "prop_skull_lantern")
	b.prop_ring(lair, 7.6, 8, "prop_dead_signal", PI / 8.0)
	# Vagones que nunca salieron, arrimados a la vía
	for k: int in range(4):
		for _i: int in range(3):
			b.prop(Vector2i(b.rng.randi_range(26, 112), TRACKS[k] + (2 if b.rng.randf() < 0.5 else -2)), "prop_rail_cart", 2)
	for k: int in range(4):
		for i: int in range(3):
			var d: Vector2i = docks[k][i]
			if d == stop or d == lair:
				continue
			b.corners(d, 5, 4, ["prop_dead_signal", "prop_skull_lantern", "prop_twisted_rail", "prop_sunken_gear"][(k + i) % 4])
			b.prop(d + Vector2i(b.rng.randi_range(-3, 3), 2), "decal_rail_ties")

	for k: int in range(4):
		for i: int in range(3):
			var d: Vector2i = docks[k][i]
			if d == stop or d == lair:
				continue
			var pool: Array[String] = WET if (k + i) % 2 == 0 else DRY
			b.wild_pack(d + Vector2i(-3, b.rng.randi_range(-2, 2)), pool, i == 1)
			if i != 1:
				b.wild_pack(d + Vector2i(5, b.rng.randi_range(-2, 2)), pool)
	b.wild_pack(islets[1], DRY, true)
	b.wild_pack(islets[2], WET)
	b.wild_pack(Vector2i(108, TRACKS[3]), DRY)

	for i: int in range(4):
		b.chest(islets[i] + Vector2i(3, 0))

	b.seal(west, ZoneBuilder.PATH, ZoneBuilder.GAP)
	for k: int in range(4):
		for i: int in range(3):
			var t: Vector2i = docks[k][i] + Vector2i(b.rng.randi_range(-6, 6), 4 if b.rng.randf() < 0.5 else -4)
			if b.z.get_tile(t.x, t.y) == ZoneBuilder.FLOOR:
				b.hazard(t, "volt" if t.x < 70 else "steam")
	b.scatter(0.05, 1, func(t: Vector2i) -> String:
		if (t - lair).length_squared() < 81:
			return ""
		var roll: float = b.rng.randf()
		return "prop_reeds" if roll < 0.35 else ("prop_twisted_rail" if roll < 0.55 else ("prop_bone_pile" if roll < 0.8 else "prop_sunken_gear")))
	b.scatter(0.012, 2, func(_t: Vector2i) -> String: return "prop_lily", ZoneBuilder.GAP)
	return b.z
