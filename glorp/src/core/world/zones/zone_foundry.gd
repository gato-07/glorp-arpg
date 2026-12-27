class_name ZoneFoundry
extends RefCounted
## Forja Cenicienta: gran planta industrial abierta dividida por fosos de lava, canales de escoria
## y pilares de hierro en amplias naves, patios y pasarelas anchas hacia el crisol del Coloso.

const POOL: Array[String] = ["spore_crawler", "void_acolyte", "coil_drone"]
const HEAVY: Array[String] = ["void_acolyte", "coil_drone", "coil_drone"]
const GATE: Array[String] = ["prop_arch", "prop_brazier", "prop_pylon"]
const CAVE_FRAME: Array[String] = ["prop_forge", "prop_brazier", "prop_pylon"]


static func build(seed_value: int) -> ZoneData:
	var b: ZoneBuilder = ZoneBuilder.new({
		"id": "ashen_foundry", "name": "Forja Cenicienta", "subtitle": "Fundición Volcánica · %s" % ZoneRegistry.level_text("ashen_foundry"),
		"type": GameEnums.ZoneType.ASHEN_FOUNDRY, "boss": "boss_colossus", "salt": 0xF02A,
	}, seed_value, 172, 132)

	var cy_arr: int = 66 + b.rng.randi_range(-6, 6)
	var cy_boss: int = 66 + b.rng.randi_range(-5, 5)
	var entry_gate: Vector2i = Vector2i(10, cy_arr)
	var arrival: Vector2i = Vector2i(18, cy_arr)
	var plaza_c: Vector2i = Vector2i(74 + b.rng.randi_range(-6, 6), 66 + b.rng.randi_range(-6, 6))
	var crucible: Vector2i = Vector2i(132, cy_boss)
	var exit_spawn: Vector2i = Vector2i(156, cy_boss)
	var exit_gate: Vector2i = Vector2i(162, cy_boss)

	# Boca de caverna en una galería de fundición al norte o al sur, variando por semilla
	var cave_side: int = -1 if b.rng.randf() < 0.5 else 1
	var cave_pos: Vector2i = Vector2i(
		b.rng.randi_range(56, 114),
		17 if cave_side < 0 else 115
	)

	# Planta principal abierta: vestíbulo oeste, gran plaza central, naves norte y sur, patio de salida
	var gate_yard: Rect2i = Rect2i(6, cy_arr - 16, 26, 33)
	var central_bay: Rect2i = Rect2i(32, 38, 86, 56)
	var north_nave: Rect2i = Rect2i(20, 12, 126, 28)
	var south_nave: Rect2i = Rect2i(20, 92, 126, 28)
	var exit_yard: Rect2i = Rect2i(146, cy_boss - 14, 21, 29)
	var alcove_nw: Rect2i = Rect2i(8, 14, 18, 22)
	var alcove_sw: Rect2i = Rect2i(8, 96, 18, 22)
	var alcove_ne: Rect2i = Rect2i(144, 14, 21, 22)
	var alcove_se: Rect2i = Rect2i(144, 96, 21, 22)

	for r: Rect2i in [gate_yard, central_bay, north_nave, south_nave, exit_yard, alcove_nw, alcove_sw, alcove_ne, alcove_se]:
		_hall(b, r)

	# Pasos anchos (>= 7 casillas) entre naves, vestíbulos y patios
	b.corridor([Vector2i(22, cy_arr), Vector2i(36, cy_arr)], 4, ZoneBuilder.PATH, 2)
	b.corridor([Vector2i(114, cy_boss), Vector2i(130, cy_boss)], 4, ZoneBuilder.PATH, 2)
	b.corridor([Vector2i(144, cy_boss), Vector2i(152, cy_boss)], 3, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(22, 34), Vector2i(22, cy_arr - 10)], 3, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(22, cy_arr + 10), Vector2i(22, 98)], 3, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(132, 34), Vector2i(132, cy_boss - 14)], 3, ZoneBuilder.PATH, 1)
	b.corridor([Vector2i(132, cy_boss + 14), Vector2i(132, 98)], 3, ZoneBuilder.PATH, 1)

	# Obstáculos internos de la forja: canales de lava y pilares macizos que definen las 3 rutas
	# Fosos de lava separando el vestíbulo oeste de la plaza, con puente central de 9 casillas
	b.rect(Rect2i(33, 42, 12, 16), ZoneBuilder.GAP)
	b.rect(Rect2i(33, 74, 12, 16), ZoneBuilder.GAP)
	b.rect(Rect2i(32, cy_arr - 4, 16, 9), ZoneBuilder.PATH)

	# Fosos de lava entre la plaza y el crisol, con puente principal de 9 casillas
	b.rect(Rect2i(102, 42, 12, 16), ZoneBuilder.GAP)
	b.rect(Rect2i(102, 74, 12, 16), ZoneBuilder.GAP)
	b.rect(Rect2i(100, cy_boss - 4, 18, 9), ZoneBuilder.PATH)

	# Gran Plaza de Lingotes (con punto de control en la isla central y pasarelas de 7 casillas)
	_plaza(b, plaza_c)

	# Muros-contrafuerte y canales de lava en naves norte y sur (layout variable por semilla)
	var flip_naves: bool = b.rng.randf() < 0.5
	var shift_n: int = b.rng.randi_range(-6, 6)
	var shift_s: int = b.rng.randi_range(-6, 6)
	_furnace_bay(b, Vector2i(50 + shift_n, 26), flip_naves)
	_furnace_bay(b, Vector2i(96 + shift_n, 26), not flip_naves)
	_furnace_bay(b, Vector2i(50 + shift_s, 106), not flip_naves)
	_furnace_bay(b, Vector2i(96 + shift_s, 106), flip_naves)

	# Travesaños anchos norte-sur (7+ casillas) para enlazar las 3 rutas
	for bx: int in [plaza_c.x - 18, plaza_c.x, plaza_c.x + 18]:
		b.rect(Rect2i(bx - 3, 36, 7, 10), ZoneBuilder.PATH)
		b.rect(Rect2i(bx - 3, 86, 7, 10), ZoneBuilder.PATH)

	# Crisol de Escoria (mismo tamaño 33x33)
	_crucible(b, crucible)

	# Pasos de 7 casillas desde las naves hacia el crisol
	b.rect(Rect2i(crucible.x - 3, 36, 7, cy_boss - 46), ZoneBuilder.PATH)
	b.rect(Rect2i(crucible.x - 3, cy_boss + 11, 7, 96 - (cy_boss + 11)), ZoneBuilder.PATH)
	b.rect(Rect2i(144, cy_boss - 3, 10, 7), ZoneBuilder.PATH)

	# Bordes de ascua en los puentes principales
	for s: int in [-4, 4]:
		b.rail(Vector2i(33, cy_arr + s), Vector2i(46, cy_arr + s), 1)
		b.rail(Vector2i(102, cy_boss + s), Vector2i(114, cy_boss + s), 1)

	b.smooth_specks()

	b.spawn("default", arrival)
	b.spawn("from_overworld", arrival)
	b.spawn("from_glacier", exit_spawn)
	b.waypoint(plaza_c)
	b.cave_site(cave_pos, CAVE_FRAME)
	b.boss(crucible + Vector2i(3, 0), Rect2i(crucible.x - 16, crucible.y - 16, 33, 33))
	b.portal(entry_gate, "overworld", "from_foundry", "Páramo de Esporas", GATE)
	b.portal(exit_gate, "crystal_glacier", "from_foundry", "Páramo Cristalino", GATE)

	_props(b, crucible, plaza_c, [gate_yard, exit_yard], [alcove_nw, alcove_sw, alcove_ne, alcove_se])

	# 7 cofres (+1) en bóvedas, naves y flanco de la plaza
	var chest_spots: Array[Vector2i] = [
		Vector2i(12, 18),
		Vector2i(12, 112),
		Vector2i(158, 18),
		Vector2i(158, 112),
		Vector2i(74 + shift_n, 16 if cave_side > 0 else 32),
		Vector2i(74 + shift_s, 114 if cave_side < 0 else 98),
		plaza_c + Vector2i(0, -18 if b.rng.randf() < 0.5 else 18),
	]
	for ch: Vector2i in chest_spots:
		b.chest(ch)

	# 32 packs (8 de campeón), densidad creciente hacia el crisol
	var pack_specs: Array[Array] = [
		# Puentes y patios occidentales (lejos de la llegada >= 14.5)
		[Vector2i(39, cy_arr), POOL, false],
		[Vector2i(16, 24), POOL, false],
		[Vector2i(16, 108), POOL, true],
		[Vector2i(32, 24), POOL, false],
		[Vector2i(32, 108), POOL, false],
		# Plaza de Lingotes (anillo exterior)
		[plaza_c + Vector2i(-16, -14), POOL, false],
		[plaza_c + Vector2i(16, -14), POOL, true],
		[plaza_c + Vector2i(-16, 14), POOL, false],
		[plaza_c + Vector2i(16, 14), HEAVY, false],
		# Nave norte
		[Vector2i(50 + shift_n, 20), POOL, false],
		[Vector2i(66, 26), POOL, false],
		[Vector2i(82, 18), HEAVY, true],
		[Vector2i(98 + shift_n, 28), HEAVY, false],
		[Vector2i(116, 20), HEAVY, false],
		[Vector2i(130, 26), HEAVY, true],
		[Vector2i(152, 24), HEAVY, true],
		# Nave sur
		[Vector2i(50 + shift_s, 112), POOL, false],
		[Vector2i(66, 106), POOL, false],
		[Vector2i(82, 114), POOL, true],
		[Vector2i(98 + shift_s, 104), HEAVY, false],
		[Vector2i(116, 112), HEAVY, false],
		[Vector2i(130, 106), HEAVY, false],
		[Vector2i(152, 108), HEAVY, true],
		# Guardia de la boca de caverna
		[cave_pos + Vector2i(0, 8 if cave_side < 0 else -8), HEAVY, true],
		# Accesos al crisol y puentes orientales (más densos)
		[Vector2i(108, cy_boss), HEAVY, false],
		[Vector2i(94, 48), POOL, false],
		[Vector2i(94, 84), HEAVY, false],
		[Vector2i(118, 42), HEAVY, false],
		[Vector2i(118, 90), HEAVY, false],
		[Vector2i(134, 38), HEAVY, false],
		[Vector2i(134, 94), HEAVY, false],
		[Vector2i(144, 40), HEAVY, false],
	]
	for spec: Array in pack_specs:
		var jitter: Vector2i = Vector2i(b.rng.randi_range(-2, 2), b.rng.randi_range(-2, 2))
		var pool: Array[String] = []
		pool.assign(spec[1] as Array)
		b.safe_wild_pack((spec[0] as Vector2i) + jitter, pool, bool(spec[2]), 14.5)

	b.seal(arrival)
	b.scatter(0.024, 2, func(t: Vector2i) -> String:
		if (t - crucible).length_squared() < 320:
			return ""
		var r: float = b.rng.randf()
		return "prop_pillar" if r < 0.45 else ("prop_brazier" if r < 0.8 else "prop_pylon"))
	return b.z


static func _hall(b: ZoneBuilder, r: Rect2i) -> void:
	b.rect(r, ZoneBuilder.FLOOR)
	if r.size.x >= 14 and r.size.y >= 14:
		b.rect(r.grow(-3), ZoneBuilder.PATH)
	else:
		b.rect(r.grow(-2), ZoneBuilder.PATH)
	for d: Vector2i in ZoneBuilder.DIAGONALS:
		var corner: Vector2i = Vector2i(r.position.x if d.x < 0 else r.end.x - 1, r.position.y if d.y < 0 else r.end.y - 1)
		b.put(corner.x, corner.y, ZoneBuilder.WALL)


## Plaza de lingotes: foso de lava amplio con isla del punto de control y cuatro puentes de 7 casillas.
static func _plaza(b: ZoneBuilder, c: Vector2i) -> void:
	b.rect(Rect2i(c.x - 22, c.y - 20, 45, 41), ZoneBuilder.FLOOR)
	b.rect(Rect2i(c.x - 19, c.y - 17, 39, 35), ZoneBuilder.PATH)
	b.rect(Rect2i(c.x - 13, c.y - 11, 27, 23), ZoneBuilder.GAP)
	b.rect(Rect2i(c.x - 7, c.y - 6, 15, 13), ZoneBuilder.FLOOR)
	b.rect(Rect2i(c.x - 5, c.y - 4, 11, 9), ZoneBuilder.PATH)
	# Pasarelas de 7 casillas de ancho
	b.rect(Rect2i(c.x - 14, c.y - 3, 29, 7), ZoneBuilder.PATH)
	b.rect(Rect2i(c.x - 3, c.y - 12, 7, 25), ZoneBuilder.PATH)
	b.tint_frame(Rect2i(c.x - 5, c.y - 4, 11, 9), ZoneBuilder.ACCENT, 4)
	b.tint_frame(Rect2i(c.x - 18, c.y - 16, 37, 33), ZoneBuilder.ACCENT, 6)
	for d: Vector2i in ZoneBuilder.DIAGONALS:
		b.prop(c + Vector2i(d.x * 6, d.y * 5), "prop_forge")
		b.prop(c + Vector2i(d.x * 16, d.y * 12), "prop_pylon")


## Módulo interior de nave: o bien dos pilares de fundición o un crisol de lava central con paso ancho.
static func _furnace_bay(b: ZoneBuilder, c: Vector2i, lava_pit: bool) -> void:
	if lava_pit:
		b.octagon(c, 5, 4, 2, ZoneBuilder.GAP)
		b.tint_frame(Rect2i(c.x - 7, c.y - 6, 15, 13), ZoneBuilder.ACCENT, 3)
		b.corners(c, 7, 5, "prop_forge")
	else:
		for s: int in [-1, 1]:
			b.rect(Rect2i(c.x + s * 7 - 2, c.y - 2, 4, 5), ZoneBuilder.WALL)
			b.prop(c + Vector2i(s * 7, -5), "prop_brazier")
			b.prop(c + Vector2i(s * 7, 5), "prop_brazier")
		b.rail(c + Vector2i(-4, 0), c + Vector2i(4, 0), 1)


## Crisol de Escoria: arena octogonal con dos anillos de ascua y cuatro bocas (33x33 exacto).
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


static func _props(b: ZoneBuilder, crucible: Vector2i, plaza_c: Vector2i, yards: Array[Rect2i], alcoves: Array[Rect2i]) -> void:
	b.prop(crucible + Vector2i(0, -15), "prop_arch")
	b.corners(crucible, 12, 6, "prop_forge")
	b.corners(crucible, 6, 13, "prop_brazier")
	b.corners(crucible, 14, 3, "prop_pylon")
	b.prop(plaza_c + Vector2i(0, -6), "prop_arch")
	for r: Rect2i in yards:
		var c: Vector2i = r.position + r.size / 2
		b.corners(c, r.size.x / 2 - 2, r.size.y / 2 - 2, "prop_forge")
		b.corners(c, r.size.x / 2 - 6, r.size.y / 2 - 2, "prop_pylon")
	for r: Rect2i in alcoves:
		b.corners(r.position + r.size / 2, r.size.x / 2 - 2, r.size.y / 2 - 2, "prop_brazier")
	for x: int in [36, 44, 104, 112]:
		b.prop(Vector2i(x, 60), "prop_brazier")
		b.prop(Vector2i(x, 72), "prop_brazier")
