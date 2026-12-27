class_name ZoneOverworld
extends RefCounted
## Páramo de Esporas: páramo abierto estilo Diablo con arboledas, lagunas fúngicas y ruinas sueltas
## dentro de la pradera, cruzado por la calzada imperial hacia el nido de la Matriarca.

const EARLY: Array[String] = ["spore_crawler", "spore_crawler", "void_acolyte"]
const MIXED: Array[String] = ["spore_crawler", "void_acolyte", "coil_drone"]
const RUINS: Array[String] = ["void_acolyte", "coil_drone", "coil_drone"]
const GATE: Array[String] = ["prop_arch", "prop_brazier", "prop_pylon"]
const CAVE_FRAME: Array[String] = ["prop_obelisk", "prop_brazier", "prop_pillar"]


static func build(seed_value: int) -> ZoneData:
	var b: ZoneBuilder = ZoneBuilder.new({
		"id": "overworld", "name": "Páramo de Esporas", "subtitle": "Zona Salvaje · %s" % ZoneRegistry.level_text("overworld"),
		"type": GameEnums.ZoneType.OVERWORLD, "boss": "boss_matriarch", "salt": 0x5A17,
	}, seed_value, 156, 118)

	var cy_arr: int = 59 + b.rng.randi_range(-10, 10)
	var cy_boss: int = 59 + b.rng.randi_range(-8, 8)
	var hub_gate: Vector2i = Vector2i(10, cy_arr)
	var arrival: Vector2i = Vector2i(18, cy_arr)
	var sanctum: Vector2i = Vector2i(74 + b.rng.randi_range(-10, 10), 59 + b.rng.randi_range(-12, 12))
	var nest: Vector2i = Vector2i(124, cy_boss)
	var exit_spawn: Vector2i = Vector2i(141, cy_boss)
	var forge_gate: Vector2i = Vector2i(146, cy_boss)

	# Boca de caverna en un rincón boscoso al norte o al sur, alejada de la llegada y la calzada
	var cave_side: int = -1 if b.rng.randf() < 0.5 else 1
	var cave_pos: Vector2i = Vector2i(
		b.rng.randi_range(54, 106),
		18 + b.rng.randi_range(0, 6) if cave_side < 0 else 100 - b.rng.randi_range(0, 6)
	)

	# Hitos del páramo: dos ruinas abiertas y dos círculos de piedras, muy variables por semilla
	var ruin_n: Vector2i = Vector2i(b.rng.randi_range(40, 66), b.rng.randi_range(24, 35))
	var ruin_s: Vector2i = Vector2i(b.rng.randi_range(78, 104), b.rng.randi_range(83, 94))
	var glen_n: Vector2i = Vector2i(b.rng.randi_range(86, 108), b.rng.randi_range(26, 37))
	var glen_s: Vector2i = Vector2i(b.rng.randi_range(38, 64), b.rng.randi_range(81, 92))
	if cave_side < 0:
		glen_n.y = maxi(glen_n.y, 34)
	else:
		ruin_s.y = mini(ruin_s.y, 84)

	# Gran pradera abierta con borde forestal orgánico y cabos naturales
	b.organic_field(10.0, 9.0, ZoneBuilder.FLOOR, 5.5)
	b.clearing(arrival, 12.0, 10.0, ZoneBuilder.FLOOR, 0.08)
	b.clearing(hub_gate, 7.0, 6.0, ZoneBuilder.FLOOR, 0.05)
	b.clearing(forge_gate, 7.0, 6.0, ZoneBuilder.FLOOR, 0.05)
	b.clearing(exit_spawn, 9.0, 7.5, ZoneBuilder.FLOOR, 0.06)

	var avoid: Array[Vector2i] = [
		hub_gate, arrival, sanctum, nest, exit_spawn, forge_gate, cave_pos,
		ruin_n, ruin_s, glen_n, glen_s,
	]

	# Salientes de bosque desde el perímetro para romper la silueta rectangular
	for _h: int in range(6):
		var edge: int = b.rng.randi_range(0, 3)
		var hp: Vector2i
		match edge:
			0: hp = Vector2i(b.rng.randi_range(24, 132), b.rng.randi_range(7, 13))
			1: hp = Vector2i(b.rng.randi_range(24, 132), b.rng.randi_range(105, 111))
			2: hp = Vector2i(b.rng.randi_range(7, 14), b.rng.randi_range(20, 98))
			_: hp = Vector2i(b.rng.randi_range(142, 149), b.rng.randi_range(20, 98))
		if b.obstacle(hp, b.rng.randf_range(7.0, 11.0), b.rng.randf_range(5.5, 8.5), ZoneBuilder.WALL, avoid, 6.5, 0.18):
			avoid.append(hp)

	# Obstáculos internos del páramo: lagunas de esporas (GAP) y arboledas/peñascos (WALL)
	var placed_obs: Array[Vector2i] = []
	for i: int in range(28):
		var ox: int = b.rng.randi_range(26, 134)
		var oy: int = b.rng.randi_range(18, 100)
		var op: Vector2i = Vector2i(ox, oy)
		var is_pond: bool = i % 3 == 0
		var rx: float = b.rng.randf_range(5.8, 9.2) if is_pond else b.rng.randf_range(4.8, 7.6)
		var ry: float = b.rng.randf_range(4.4, 6.8) if is_pond else b.rng.randf_range(3.8, 5.8)
		var kind: int = ZoneBuilder.GAP if is_pond else ZoneBuilder.WALL
		if b.obstacle(op, rx, ry, kind, avoid, 5.5, 0.16):
			avoid.append(op)
			placed_obs.append(op)
			if placed_obs.size() >= 13:
				break

	# Dos recintos de ruinas abiertas (muros rotos con brechas amplias, estilo Stony Field)
	b.ruin_compound(ruin_n, 8, 6, 3)
	b.ruin_compound(ruin_s, 8, 6, 3)

	# Santuario del punto de control y Nido de la Matriarca (antes de la calzada para que enlace sin cortes)
	b.clearing(sanctum, 10.0, 8.5, ZoneBuilder.FLOOR, 0.08)
	b.clearing(nest, 14.0, 14.0, ZoneBuilder.FLOOR, 0.05)
	b.ring(nest, 0.0, 8.5, ZoneBuilder.PATH)

	# Calzada imperial principal (único camino pintado principal) + una senda secundaria natural
	b.wide_trail(arrival, sanctum, 2, 4, 0.15)
	b.wide_trail(sanctum, nest, 2, 4, 0.14)
	b.wide_trail(nest, exit_spawn, 2, 3, 0.0)
	# Senda de tierra secundaria hacia las ruinas y la caverna (sin telaraña)
	var road_flank_a: Vector2i = ruin_n if cave_side < 0 else glen_s
	var road_flank_b: Vector2i = glen_n if cave_side < 0 else ruin_s
	b.wide_trail(sanctum, road_flank_a, 1, 4, 0.14)
	b.wide_trail(road_flank_a, cave_pos, 1, 3, 0.12)
	b.wide_trail(cave_pos, road_flank_b, 1, 3, 0.12)

	# Franjas de pradera abierta (sin pintar PATH) para asegurar >= 3 rutas anchas en todo el campo
	b.open_lane(arrival, ruin_n, 4, 0.14)
	b.open_lane(ruin_n, glen_n, 4, 0.14)
	b.open_lane(glen_n, nest + Vector2i(0, -10), 4, 0.12)
	b.open_lane(arrival, glen_s, 4, 0.14)
	b.open_lane(glen_s, ruin_s, 4, 0.14)
	b.open_lane(ruin_s, nest + Vector2i(0, 10), 4, 0.12)
	b.open_lane(glen_n, sanctum, 3, 0.12)
	b.open_lane(ruin_s, sanctum, 3, 0.12)
	b.open_lane(ruin_n, sanctum, 3, 0.12)
	b.open_lane(glen_s, sanctum, 3, 0.12)

	# Santuario del punto de control a mitad de camino
	b.octagon(sanctum, 5, 5, 2, ZoneBuilder.PATH)
	for dy: int in range(-3, 4):
		for dx: int in range(-3, 4):
			var m: int = absi(dx) + absi(dy)
			if m == 0 or m == 3 or (absi(dx) == 3 and absi(dy) == 3):
				b.tint(sanctum.x + dx, sanctum.y + dy, ZoneBuilder.ACCENT)

	# Círculos de esporas del nido
	b.ring(nest, 7.6, 8.5, ZoneBuilder.ACCENT, true)
	b.ring(nest, 2.0, 2.9, ZoneBuilder.ACCENT, true)
	for i: int in range(8):
		var ang: float = TAU * float(i) / 8.0 + PI / 8.0
		b.rail(nest + Vector2i(Vector2.from_angle(ang) * 10.0), nest + Vector2i(Vector2.from_angle(ang) * 12.0))

	b.smooth_specks()

	b.spawn("default", arrival)
	b.spawn("from_hub", arrival)
	b.spawn("from_foundry", exit_spawn)
	b.waypoint(sanctum)
	b.cave_site(cave_pos, CAVE_FRAME)
	b.boss(nest + Vector2i(3, 0), Rect2i(nest.x - 14, nest.y - 14, 29, 29))
	b.portal(hub_gate, "hub", "from_overworld", "Bastión de Petrichor", GATE)
	b.portal(forge_gate, "ashen_foundry", "from_overworld", "Forja Cenicienta", GATE)

	_landmarks(b, sanctum, nest, ruin_n, ruin_s, glen_n, glen_s)

	# 7 cofres (+1) en hitos y claros variados según la semilla
	for ch: Vector2i in [
		ruin_n + Vector2i(0, -2),
		ruin_s + Vector2i(0, 2),
		glen_n + Vector2i(2, -2),
		glen_s + Vector2i(-2, 2),
		Vector2i(b.rng.randi_range(20, 30), b.rng.randi_range(18, 28)),
		Vector2i(b.rng.randi_range(20, 30), b.rng.randi_range(90, 100)),
		Vector2i(b.rng.randi_range(130, 142), b.rng.randi_range(22, 34) if cave_side > 0 else b.rng.randi_range(84, 96)),
	]:
		b.chest(ch)

	# 28 packs (8 de campeón): densidad creciente hacia el este y guardia en hitos
	var pack_specs: Array[Array] = [
		[Vector2i(38, cy_arr - 4), EARLY, false],
		[Vector2i(35, 36), EARLY, false],
		[Vector2i(35, 82), EARLY, false],
		[Vector2i(24, 24), EARLY, false],
		[Vector2i(24, 94), EARLY, true],
		[ruin_n + Vector2i(0, 1), EARLY, true],
		[glen_s + Vector2i(1, 0), EARLY, false],
		[Vector2i(56, 48), EARLY, false],
		[Vector2i(56, 70), MIXED, false],
		[Vector2i(62, 26), MIXED, false],
		[Vector2i(62, 92), MIXED, false],
		[sanctum + Vector2i(-12, -14), MIXED, false],
		[sanctum + Vector2i(-12, 14), MIXED, false],
		[sanctum + Vector2i(14, 0), MIXED, true],
		[Vector2i(82, 42), MIXED, false],
		[Vector2i(82, 76), MIXED, false],
		[glen_n + Vector2i(-1, 1), MIXED, true],
		[ruin_s + Vector2i(-1, -1), RUINS, true],
		[cave_pos + Vector2i(0, 16 if cave_side < 0 else -16), MIXED, true],
		[Vector2i(98, 59), RUINS, false],
		[Vector2i(104, 34), RUINS, false],
		[Vector2i(104, 84), RUINS, false],
		[Vector2i(110, 22), RUINS, true],
		[Vector2i(110, 96), RUINS, false],
		[Vector2i(126, 26), RUINS, false],
		[Vector2i(126, 92), RUINS, false],
		[Vector2i(136, 30), RUINS, true],
		[Vector2i(136, 88), RUINS, false],
	]
	for spec: Array in pack_specs:
		var jitter: Vector2i = Vector2i(b.rng.randi_range(-3, 3), b.rng.randi_range(-2, 2))
		var pool: Array[String] = []
		pool.assign(spec[1] as Array)
		b.safe_wild_pack((spec[0] as Vector2i) + jitter, pool, bool(spec[2]), 14.5)

	b.seal(arrival)
	for spot: Vector2i in [ruin_n, ruin_s, glen_n, glen_s, sanctum]:
		b.speckle(spot, 7, 7)
	b.scatter(0.038, 2, func(t: Vector2i) -> String: return _flora(b, t, nest))
	return b.z


static func _landmarks(b: ZoneBuilder, sanctum: Vector2i, nest: Vector2i, ruin_n: Vector2i, ruin_s: Vector2i, glen_n: Vector2i, glen_s: Vector2i) -> void:
	b.prop(sanctum + Vector2i(0, -5), "prop_arch")
	b.corners(sanctum, 4, 4, "prop_brazier")
	b.corners(sanctum, 7, 3, "prop_pillar")
	b.prop(nest + Vector2i(0, -12), "prop_arch")
	b.prop(nest + Vector2i(-12, 0), "prop_brazier")
	b.prop_ring(nest, 11.0, 12, "prop_brazier", PI / 12.0)
	b.prop_ring(nest, 12.6, 8, "prop_crystal", PI / 8.0)

	b.prop(ruin_n + Vector2i(0, -4), "prop_arch")
	b.corners(ruin_n, 4, 3, "prop_pillar")
	b.prop(ruin_s + Vector2i(0, -4), "prop_arch")
	b.corners(ruin_s, 4, 3, "prop_brazier")
	b.prop(glen_n, "prop_obelisk")
	b.prop_ring(glen_n, 5.0, 6, "prop_obelisk")
	b.prop_ring(glen_s, 5.0, 7, "prop_crystal")
	b.prop_ring(Vector2i(36, 30), 4.5, 6, "prop_tree")
	b.prop_ring(Vector2i(112, 88), 4.5, 5, "prop_pylon")


static func _flora(b: ZoneBuilder, t: Vector2i, nest: Vector2i) -> String:
	if (t - nest).length_squared() < 220:
		return ""
	var r: float = b.rng.randf()
	if t.x > 100:
		return "prop_obelisk" if r < 0.25 else ("prop_pillar" if r < 0.5 else ("prop_tree" if r < 0.8 else "prop_crystal"))
	return "prop_tree" if r < 0.62 else ("prop_crystal" if r < 0.80 else ("prop_obelisk" if r < 0.90 else ("prop_pillar" if r < 0.96 else "prop_brazier")))
