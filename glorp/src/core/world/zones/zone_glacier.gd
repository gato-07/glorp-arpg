class_name ZoneGlacier
extends RefCounted
## Páramo Cristalino: altiplanicie helada abierta con grietas profundas, monolitos de hielo
## y plazas octogonales cristalinas, cruzada por la avenida de fisuras hacia el trono del Serafín.

const POOL: Array[String] = ["spore_crawler", "void_acolyte", "coil_drone"]
const HIGH: Array[String] = ["void_acolyte", "coil_drone", "coil_drone"]
const GATE: Array[String] = ["prop_arch", "prop_ice_spire", "prop_crystal"]
const CAVE_FRAME: Array[String] = ["prop_obelisk", "prop_ice_spire", "prop_crystal"]


static func build(seed_value: int) -> ZoneData:
	var b: ZoneBuilder = ZoneBuilder.new({
		"id": "crystal_glacier", "name": "Páramo Cristalino", "subtitle": "Glaciar sin Descongelar · %s" % ZoneRegistry.level_text("crystal_glacier"),
		"type": GameEnums.ZoneType.CRYSTAL_GLACIER, "boss": "boss_seraph", "salt": 0xC1A5,
	}, seed_value, 176, 132)

	var cy_arr: int = 66 + b.rng.randi_range(-8, 8)
	var cy_boss: int = 66 + b.rng.randi_range(-7, 7)
	var entry_gate: Vector2i = Vector2i(10, cy_arr)
	var arrival: Vector2i = Vector2i(18, cy_arr)
	var rotunda: Vector2i = Vector2i(78 + b.rng.randi_range(-9, 9), 66 + b.rng.randi_range(-11, 11))
	var throne: Vector2i = Vector2i(136, cy_boss)
	var exit_spawn: Vector2i = Vector2i(160, cy_boss)
	var exit_gate: Vector2i = Vector2i(166, cy_boss)

	var cloister_n: Vector2i = Vector2i(58 + b.rng.randi_range(-8, 8), 28 + b.rng.randi_range(-4, 5))
	var cloister_s: Vector2i = Vector2i(58 + b.rng.randi_range(-8, 8), 104 + b.rng.randi_range(-5, 4))
	var hall_n: Vector2i = Vector2i(104 + b.rng.randi_range(-8, 8), 28 + b.rng.randi_range(-4, 5))
	var hall_s: Vector2i = Vector2i(104 + b.rng.randi_range(-8, 8), 104 + b.rng.randi_range(-5, 4))
	var chapel_nw: Vector2i = Vector2i(26 + b.rng.randi_range(-3, 5), 26 + b.rng.randi_range(-4, 4))
	var chapel_sw: Vector2i = Vector2i(26 + b.rng.randi_range(-3, 5), 106 + b.rng.randi_range(-4, 4))

	# Boca de caverna en una quebrada glacial del flanco norte o sur
	var cave_side: int = -1 if b.rng.randf() < 0.5 else 1
	var cave_pos: Vector2i = Vector2i(
		b.rng.randi_range(76, 124),
		17 + b.rng.randi_range(0, 5) if cave_side < 0 else 115 - b.rng.randi_range(0, 5)
	)
	if cave_side < 0:
		hall_n.y = maxi(hall_n.y, 36)
	else:
		hall_s.y = mini(hall_s.y, 96)

	# Altiplanicie glacial abierta con borde de acantilado orgánico y espolones
	b.organic_field(10.0, 9.5, ZoneBuilder.FLOOR, 5.5)
	b.clearing(arrival, 12.0, 11.0, ZoneBuilder.FLOOR, 0.06)
	b.clearing(entry_gate, 7.0, 6.0, ZoneBuilder.FLOOR, 0.05)
	b.clearing(exit_spawn, 9.0, 8.0, ZoneBuilder.FLOOR, 0.06)
	b.clearing(exit_gate, 7.0, 6.0, ZoneBuilder.FLOOR, 0.05)

	var avoid: Array[Vector2i] = [
		entry_gate, arrival, rotunda, throne, exit_spawn, exit_gate, cave_pos,
		cloister_n, cloister_s, hall_n, hall_s, chapel_nw, chapel_sw,
	]

	# Espolones de acantilado helado desde el borde
	for _h: int in range(6):
		var edge: int = b.rng.randi_range(0, 3)
		var hp: Vector2i
		match edge:
			0: hp = Vector2i(b.rng.randi_range(28, 148), b.rng.randi_range(8, 14))
			1: hp = Vector2i(b.rng.randi_range(28, 148), b.rng.randi_range(118, 124))
			2: hp = Vector2i(b.rng.randi_range(8, 14), b.rng.randi_range(22, 110))
			_: hp = Vector2i(b.rng.randi_range(162, 168), b.rng.randi_range(22, 110))
		if b.obstacle(hp, b.rng.randf_range(7.5, 11.5), b.rng.randf_range(6.0, 9.0), ZoneBuilder.WALL, avoid, 6.5, 0.16):
			avoid.append(hp)

	# Grietas glaciales (GAP) y crestas de hielo (WALL) repartidas por toda la meseta
	var placed_obs: int = 0
	for i: int in range(34):
		var pos: Vector2i = Vector2i(b.rng.randi_range(26, 152), b.rng.randi_range(18, 114))
		var is_crevasse: bool = i % 2 == 0
		var rx: float = b.rng.randf_range(6.5, 10.5) if is_crevasse else b.rng.randf_range(5.0, 8.0)
		var ry: float = b.rng.randf_range(4.2, 6.8) if is_crevasse else b.rng.randf_range(4.0, 6.2)
		var kind: int = ZoneBuilder.GAP if is_crevasse else ZoneBuilder.WALL
		if b.obstacle(pos, rx, ry, kind, avoid, 5.8, 0.14):
			avoid.append(pos)
			placed_obs += 1
			if placed_obs >= 16:
				break

	# Plazas octogonales de cristal (identidad del bioma)
	_plaza(b, rotunda, 13, 13, 8)
	_plaza(b, throne, 17, 17, 11)
	_plaza(b, hall_n, 10, 8, 4)
	_plaza(b, hall_s, 10, 8, 4)
	_plaza(b, chapel_nw, 7, 7, 4)
	_plaza(b, chapel_sw, 7, 7, 4)

	# Claustros abiertos alrededor de una grieta con pasarela ancha (7 casillas)
	for p: Vector2i in [cloister_n, cloister_s]:
		_plaza(b, p, 13, 10, 4)
		b.octagon(p, 5, 4, 2, ZoneBuilder.GAP)
		b.rect(Rect2i(p.x - 3, p.y - 6, 7, 13), ZoneBuilder.PATH)

	# Avenida central pintada + eje transversal a los claustros; el resto, campo nevado abierto
	b.wide_trail(arrival, rotunda, 2, 4, 0.08)
	b.wide_trail(rotunda, throne, 2, 4, 0.08)
	b.wide_trail(throne, exit_spawn, 2, 3, 0.0)
	b.wide_trail(cloister_n, rotunda, 1, 3, 0.08)
	b.wide_trail(cloister_s, rotunda, 1, 3, 0.08)
	# Franjas de nieve abierta (>= 3 rutas anchas sin telaraña)
	b.open_lane(arrival, chapel_nw, 4, 0.12)
	b.open_lane(chapel_nw, cloister_n, 4, 0.12)
	b.open_lane(cloister_n, hall_n, 4, 0.12)
	b.open_lane(hall_n, throne + Vector2i(0, -13), 4, 0.10)
	b.open_lane(arrival, chapel_sw, 4, 0.12)
	b.open_lane(chapel_sw, cloister_s, 4, 0.12)
	b.open_lane(cloister_s, hall_s, 4, 0.12)
	b.open_lane(hall_s, throne + Vector2i(0, 13), 4, 0.10)
	b.open_lane(hall_n, rotunda, 3, 0.10)
	b.open_lane(hall_s, rotunda, 3, 0.10)
	b.open_lane(cave_pos, hall_n if cave_side < 0 else hall_s, 3, 0.10)
	b.open_lane(cave_pos, cloister_n if cave_side < 0 else cloister_s, 3, 0.10)

	_fissures(b, arrival, rotunda, throne, cloister_n, cloister_s)
	b.smooth_specks()

	b.spawn("default", arrival)
	b.spawn("from_foundry", arrival)
	b.spawn("from_marsh", exit_spawn)
	b.spawn("from_boss", exit_spawn)
	b.waypoint(rotunda)
	b.cave_site(cave_pos, CAVE_FRAME)
	b.boss(throne + Vector2i(2, 0), Rect2i(throne.x - 17, throne.y - 17, 35, 35))
	b.portal(entry_gate, "ashen_foundry", "from_glacier", "Forja Cenicienta", GATE)
	b.portal(exit_gate, "volt_marsh", "from_glacier", "Ciénaga Voltaica", GATE)

	_props(b, rotunda, throne, [cloister_n, cloister_s], [hall_n, hall_s], [chapel_nw, chapel_sw])

	# 7 cofres (+1) en capillas, claustros y espolones helados
	for ch: Vector2i in [
		chapel_nw + Vector2i(-3, -3),
		chapel_sw + Vector2i(-3, 3),
		cloister_n + Vector2i(0, -6),
		cloister_s + Vector2i(0, 6),
		hall_n + Vector2i(4, -4),
		hall_s + Vector2i(4, 4),
		Vector2i(152 + b.rng.randi_range(-4, 4), 24 + b.rng.randi_range(-3, 4) if cave_side > 0 else 108 + b.rng.randi_range(-4, 3)),
	]:
		b.chest(ch)

	# 34 packs (8 de campeón), densidad creciente hacia el trono
	var pack_specs: Array[Array] = [
		[Vector2i(40, cy_arr), POOL, false],
		[chapel_nw + Vector2i(2, 2), POOL, false],
		[chapel_sw + Vector2i(2, -2), POOL, false],
		[Vector2i(36, 46), POOL, false],
		[Vector2i(36, 86), POOL, false],
		[Vector2i(52, 66), POOL, false],
		[cloister_n + Vector2i(-8, 0), POOL, false],
		[cloister_n + Vector2i(8, 2), POOL, true],
		[cloister_s + Vector2i(-8, 0), POOL, false],
		[cloister_s + Vector2i(8, -2), POOL, true],
		[Vector2i(62, 42), POOL, false],
		[Vector2i(62, 90), POOL, false],
		[Vector2i(78, 44), POOL, false],
		[Vector2i(78, 88), POOL, false],
		[rotunda + Vector2i(16, -6), POOL, false],
		[rotunda + Vector2i(16, 6), HIGH, false],
		[Vector2i(94, 66), HIGH, true],
		[hall_n + Vector2i(-6, 1), POOL, false],
		[hall_n + Vector2i(5, -2), HIGH, true],
		[hall_s + Vector2i(-6, -1), POOL, false],
		[hall_s + Vector2i(5, 2), HIGH, true],
		[cave_pos + Vector2i(0, 16 if cave_side < 0 else -16), HIGH, true],
		[Vector2i(108, 52), HIGH, false],
		[Vector2i(108, 80), HIGH, false],
		[Vector2i(118, 38), HIGH, false],
		[Vector2i(118, 94), HIGH, false],
		[Vector2i(124, 22), HIGH, false],
		[Vector2i(124, 110), HIGH, false],
		[Vector2i(140, 26), HIGH, true],
		[Vector2i(140, 106), HIGH, false],
		[Vector2i(152, 34), HIGH, false],
		[Vector2i(152, 98), HIGH, true],
		[Vector2i(158, 24), HIGH, false],
		[Vector2i(158, 108), HIGH, false],
	]
	for spec: Array in pack_specs:
		var jitter: Vector2i = Vector2i(b.rng.randi_range(-3, 3), b.rng.randi_range(-2, 2))
		var pool: Array[String] = []
		pool.assign(spec[1] as Array)
		b.safe_wild_pack((spec[0] as Vector2i) + jitter, pool, bool(spec[2]), 14.5)

	b.seal(arrival)
	b.scatter(0.011, 2, func(t: Vector2i) -> String:
		if (t - throne).length_squared() < 320:
			return ""
		var r: float = b.rng.randf()
		return "prop_ice_spire" if r < 0.4 else ("prop_crystal" if r < 0.75 else ("prop_obelisk" if r < 0.9 else "prop_pillar")))
	return b.z


static func _plaza(b: ZoneBuilder, c: Vector2i, rx: int, ry: int, cut: int) -> void:
	b.octagon(c, rx, ry, cut, ZoneBuilder.FLOOR)
	b.octagon(c, rx - 2, ry - 2, maxi(1, cut - 1), ZoneBuilder.PATH)


static func _fissures(b: ZoneBuilder, arrival: Vector2i, rotunda: Vector2i, throne: Vector2i, cloister_n: Vector2i, cloister_s: Vector2i) -> void:
	b.rail(arrival + Vector2i(8, 0), rotunda - Vector2i(8, 0), 2)
	b.rail(rotunda + Vector2i(8, 0), throne - Vector2i(14, 0), 2)
	b.rail(cloister_n + Vector2i(0, 10), rotunda - Vector2i(0, 8), 2)
	b.rail(rotunda + Vector2i(0, 8), cloister_s - Vector2i(0, 10), 2)
	for c: Vector2i in [rotunda, throne]:
		for d: Vector2i in ZoneBuilder.DIAGONALS:
			b.rail(c + d * 3, c + d * 8, 2)
	b.ring(rotunda, 5.6, 6.5, ZoneBuilder.ACCENT, true)
	b.ring(throne, 3.5, 4.4, ZoneBuilder.ACCENT, true)
	b.ring(throne, 11.6, 12.4, ZoneBuilder.ACCENT, true)


static func _props(b: ZoneBuilder, rotunda: Vector2i, throne: Vector2i, cloisters: Array[Vector2i], halls: Array[Vector2i], chapels: Array[Vector2i]) -> void:
	b.prop(rotunda + Vector2i(0, -11), "prop_arch")
	b.corners(rotunda, 8, 8, "prop_ice_spire")
	b.corners(rotunda, 11, 4, "prop_obelisk")
	b.prop(throne + Vector2i(-15, -4), "prop_pylon")
	b.prop(throne + Vector2i(-15, 4), "prop_pylon")
	b.prop_ring(throne, 14.5, 12, "prop_ice_spire", PI / 12.0)
	b.corners(throne, 8, 14, "prop_pylon")
	for c: Vector2i in cloisters:
		b.corners(c, 11, 8, "prop_ice_spire")
		b.corners(c, 6, 9, "prop_pillar")
		b.prop(c + Vector2i(0, -9), "prop_arch")
	for c: Vector2i in halls:
		b.corners(c, 9, 6, "prop_ice_spire")
		b.corners(c, 5, 7, "prop_pylon")
		b.prop(c + Vector2i(0, -7), "prop_arch")
	for c: Vector2i in chapels:
		b.corners(c, 5, 5, "prop_crystal")
		b.prop(c + Vector2i(0, -6), "prop_ice_spire")
