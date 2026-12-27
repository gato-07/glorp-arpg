class_name ZoneMarsh
extends RefCounted
## Ciénaga Voltaica: marisma extensa y abierta entrelazada con grandes lagunas cargadas (GAP)
## sobre las que cruzan disparos, en diagonal del suroeste al noreste.

const POOL: Array[String] = ["volt_leech", "volt_leech", "spore_crawler", "coil_drone"]
const DEEP: Array[String] = ["volt_leech", "volt_leech", "coil_drone", "void_acolyte"]
const GATE: Array[String] = ["prop_rod", "prop_volt_bulb", "prop_reeds"]
const CAVE_FRAME: Array[String] = ["prop_dynamo", "prop_rod", "prop_mangrove"]


static func build(seed_value: int) -> ZoneData:
	var b: ZoneBuilder = ZoneBuilder.new({
		"id": "volt_marsh", "name": "Ciénaga Voltaica", "subtitle": "Pantano Cargado · %s" % ZoneRegistry.level_text("volt_marsh"),
		"type": GameEnums.ZoneType.VOLT_MARSH, "boss": "boss_eel", "salt": 0x7E11,
	}, seed_value, 166, 128)

	# Recorrido diagonal suroeste -> noreste con variación por semilla
	var arrival: Vector2i = Vector2i(22 + b.rng.randi_range(-2, 3), 104 + b.rng.randi_range(-5, 4))
	var entry_gate: Vector2i = Vector2i(13, arrival.y)
	var waypoint_pos: Vector2i = Vector2i(78 + b.rng.randi_range(-9, 9), 66 + b.rng.randi_range(-9, 9))
	var lair: Vector2i = Vector2i(126 + b.rng.randi_range(-4, 4), 30 + b.rng.randi_range(-4, 4))
	var exit_spawn: Vector2i = Vector2i(150, lair.y + 1)
	var exit_gate: Vector2i = Vector2i(155, lair.y - 1)

	# Hitos en las alas noroeste y sureste
	var dynamo_nw: Vector2i = Vector2i(38 + b.rng.randi_range(-6, 7), 30 + b.rng.randi_range(-5, 6))
	var dynamo_se: Vector2i = Vector2i(122 + b.rng.randi_range(-7, 6), 98 + b.rng.randi_range(-6, 5))
	var ridge_n: Vector2i = Vector2i(82 + b.rng.randi_range(-7, 7), 24 + b.rng.randi_range(-3, 5))
	var ridge_s: Vector2i = Vector2i(74 + b.rng.randi_range(-7, 7), 104 + b.rng.randi_range(-4, 4))

	# Boca de caverna fuera de la diagonal SW->NE: extremo noroeste o sureste
	var cave_nw: bool = b.rng.randf() < 0.5
	var cave_pos: Vector2i = (
		Vector2i(20 + b.rng.randi_range(0, 7), 18 + b.rng.randi_range(0, 8))
		if cave_nw
		else Vector2i(144 - b.rng.randi_range(0, 7), 108 - b.rng.randi_range(0, 8))
	)

	# Cuenca inundada de agua y gran marisma abierta interior con costa muy irregular
	_basin(b)
	b.organic_field(10.5, 9.5, ZoneBuilder.FLOOR, 5.5)
	b.clearing(arrival, 12.0, 10.0, ZoneBuilder.FLOOR, 0.12)
	b.clearing(entry_gate, 7.0, 6.0, ZoneBuilder.FLOOR, 0.08)
	b.clearing(exit_spawn, 8.5, 7.5, ZoneBuilder.FLOOR, 0.08)
	b.clearing(exit_gate, 7.0, 6.0, ZoneBuilder.FLOOR, 0.06)

	var avoid: Array[Vector2i] = [
		entry_gate, arrival, waypoint_pos, lair, exit_spawn, exit_gate, cave_pos,
		dynamo_nw, dynamo_se, ridge_n, ridge_s,
	]

	# Entrantes de agua desde la costa exterior para silueta de marisma real
	for _bay: int in range(6):
		var edge: int = b.rng.randi_range(0, 3)
		var bp: Vector2i
		match edge:
			0: bp = Vector2i(b.rng.randi_range(28, 138), b.rng.randi_range(8, 15))
			1: bp = Vector2i(b.rng.randi_range(28, 138), b.rng.randi_range(113, 120))
			2: bp = Vector2i(b.rng.randi_range(8, 15), b.rng.randi_range(24, 104))
			_: bp = Vector2i(b.rng.randi_range(151, 158), b.rng.randi_range(24, 104))
		if b.obstacle(bp, b.rng.randf_range(8.5, 13.0), b.rng.randf_range(6.5, 10.0), ZoneBuilder.GAP, avoid, 6.0, 0.18):
			avoid.append(bp)

	# Grandes lagunas cargadas dentro de la marisma (agua sobre la que se dispara)
	var placed_lag: int = 0
	for _i: int in range(36):
		var pos: Vector2i = Vector2i(b.rng.randi_range(24, 144), b.rng.randi_range(18, 110))
		var rx: float = b.rng.randf_range(7.0, 11.5)
		var ry: float = b.rng.randf_range(5.5, 8.8)
		if b.obstacle(pos, rx, ry, ZoneBuilder.GAP, avoid, 5.2, 0.18):
			avoid.append(pos)
			placed_lag += 1
			if placed_lag >= 12:
				break

	# Dos peñas de manglar sólido para variar cobertura
	for m: Vector2i in [
		Vector2i(36 + b.rng.randi_range(-5, 5), 80 + b.rng.randi_range(-4, 4)),
		Vector2i(126 + b.rng.randi_range(-5, 5), 58 + b.rng.randi_range(-4, 4)),
	]:
		if b.obstacle(m, 4.8, 4.0, ZoneBuilder.WALL, avoid, 6.0, 0.14):
			avoid.append(m)

	# Santuario central y Guarida de la Anguila Madre (antes de la calzada para enlazar sin cortes)
	b.clearing(waypoint_pos, 10.5, 9.5, ZoneBuilder.FLOOR, 0.08)
	b.clearing(lair, 17.0, 15.5, ZoneBuilder.FLOOR, 0.05)

	# Una calzada principal de barro en diagonal (SW -> Waypoint -> NE); el resto, tierra de marisma abierta
	b.wide_trail(arrival, waypoint_pos, 2, 4, 0.14)
	b.wide_trail(waypoint_pos, lair, 2, 4, 0.12)
	b.wide_trail(lair, exit_spawn, 2, 3, 0.0)
	# Franjas anchas de tierra firme (sin telaraña) asegurando >= 3 rutas separadas entre las lagunas
	b.open_lane(arrival, Vector2i(26, 72), 4, 0.12)
	b.open_lane(Vector2i(26, 72), dynamo_nw, 4, 0.12)
	b.open_lane(dynamo_nw, ridge_n, 4, 0.12)
	b.open_lane(ridge_n, lair + Vector2i(-12, -4), 4, 0.10)
	b.open_lane(arrival, ridge_s, 4, 0.12)
	b.open_lane(ridge_s, dynamo_se, 4, 0.12)
	b.open_lane(dynamo_se, Vector2i(142, 62), 4, 0.12)
	b.open_lane(Vector2i(142, 62), lair + Vector2i(8, 12), 4, 0.10)
	b.open_lane(dynamo_nw, waypoint_pos, 3, 0.12)
	b.open_lane(ridge_s, waypoint_pos, 3, 0.12)
	b.open_lane(ridge_n, waypoint_pos, 3, 0.12)
	b.open_lane(dynamo_se, waypoint_pos, 3, 0.12)
	b.open_lane(cave_pos, dynamo_nw if cave_nw else dynamo_se, 3, 0.10)

	# Santuario de la dinamo central (punto de control)
	b.octagon(waypoint_pos, 4, 4, 2, ZoneBuilder.PATH)
	b.runes(waypoint_pos, [Vector2i.ZERO, Vector2i(-3, 0), Vector2i(3, 0), Vector2i(0, -3), Vector2i(0, 3), Vector2i(-2, -2), Vector2i(2, -2), Vector2i(-2, 2), Vector2i(2, 2)])

	# Guarida: aro de placas cargadas
	b.ring(lair, 9.6, 10.5, ZoneBuilder.ACCENT, true)
	b.ring(lair, 3.0, 3.8, ZoneBuilder.ACCENT, true)
	for i: int in range(6):
		var dir: Vector2 = Vector2.from_angle(TAU * float(i) / 6.0)
		b.rail(lair + Vector2i(dir * 5.0), lair + Vector2i(dir * 8.0))

	b.smooth_specks()

	b.spawn("default", arrival)
	b.spawn("from_glacier", arrival)
	b.spawn("from_clockwork", exit_spawn)
	b.waypoint(waypoint_pos)
	b.cave_site(cave_pos, CAVE_FRAME)
	b.boss(lair + Vector2i(3, -1), Rect2i(lair.x - 17, lair.y - 16, 35, 33))
	b.portal(entry_gate, "crystal_glacier", "from_marsh", "Páramo Cristalino", GATE)
	b.portal(exit_gate, "bone_clockwork", "from_marsh", "Osario Mecánico", GATE)

	# Hitos reconocibles
	b.prop(waypoint_pos + Vector2i(0, -7), "prop_dynamo")
	b.corners(waypoint_pos, 5, 5, "prop_rod")
	b.prop_ring(lair, 12.5, 10, "prop_rod", PI / 10.0)
	b.prop(dynamo_nw + Vector2i(0, -4), "prop_dynamo")
	b.corners(dynamo_nw, 5, 4, "prop_rod")
	b.prop(dynamo_se + Vector2i(0, -4), "prop_dynamo")
	b.corners(dynamo_se, 5, 4, "prop_rod")
	b.prop(ridge_n + Vector2i(0, -3), "prop_dynamo")
	b.prop(ridge_s + Vector2i(0, 3), "prop_dynamo")

	# 7 cofres (+1) en cabos, dinamos y manglares alejados
	for ch: Vector2i in [
		dynamo_nw + Vector2i(-4, 2),
		dynamo_se + Vector2i(4, -2),
		ridge_n + Vector2i(0, -5),
		ridge_s + Vector2i(0, 5),
		Vector2i(18 + b.rng.randi_range(-2, 4), 46 + b.rng.randi_range(-5, 5)),
		Vector2i(146 + b.rng.randi_range(-4, 2), 80 + b.rng.randi_range(-5, 5)),
		Vector2i(142, 104) if cave_nw else Vector2i(22, 24),
	]:
		b.chest(ch)

	# 33 packs (7 de campeón), densidad creciente hacia el noreste
	var pack_specs: Array[Array] = [
		[Vector2i(42, 92), POOL, false],
		[Vector2i(30, 78), POOL, false],
		[Vector2i(46, 110), POOL, false],
		[Vector2i(22, 56), POOL, false],
		[Vector2i(38, 52), POOL, false],
		[Vector2i(58, 84), POOL, false],
		[ridge_s + Vector2i(-4, 1), POOL, false],
		[ridge_s + Vector2i(8, -2), POOL, true],
		[dynamo_nw + Vector2i(2, 2), POOL, true],
		[Vector2i(34, 20), POOL, false],
		[Vector2i(58, 24), POOL, false],
		[Vector2i(60, 58), POOL, false],
		[waypoint_pos + Vector2i(-14, -10), POOL, false],
		[waypoint_pos + Vector2i(14, 10), POOL, false],
		[Vector2i(76, 46), DEEP, false],
		[Vector2i(84, 86), DEEP, false],
		[cave_pos + Vector2i(14 if cave_nw else -14, 14 if cave_nw else -14), DEEP, true],
		[ridge_n + Vector2i(-2, 3), DEEP, true],
		[ridge_n + Vector2i(10, -2), DEEP, false],
		[Vector2i(94, 48), DEEP, false],
		[Vector2i(96, 106), DEEP, false],
		[dynamo_se + Vector2i(-4, 1), DEEP, true],
		[dynamo_se + Vector2i(6, -4), DEEP, false],
		[Vector2i(110, 78), DEEP, false],
		[Vector2i(112, 46), DEEP, false],
		[Vector2i(124, 68), DEEP, false],
		[Vector2i(132, 84), DEEP, false],
		[Vector2i(140, 94), DEEP, true],
		[Vector2i(146, 72), DEEP, false],
		[Vector2i(144, 52), DEEP, true],
		[Vector2i(102, 20), DEEP, false],
		[Vector2i(118, 110), DEEP, false],
		[Vector2i(136, 58), DEEP, false],
	]
	for spec: Array in pack_specs:
		var jitter: Vector2i = Vector2i(b.rng.randi_range(-3, 3), b.rng.randi_range(-2, 2))
		var pool: Array[String] = []
		pool.assign(spec[1] as Array)
		b.safe_wild_pack((spec[0] as Vector2i) + jitter, pool, bool(spec[2]), 14.5)

	b.seal(arrival, ZoneBuilder.PATH, ZoneBuilder.GAP)

	# ~25 charcos voltaicos proporcionales, siempre en tierra abierta (5x5 pisable)
	var placed_haz: int = 0
	for _try: int in range(300):
		if placed_haz >= 25:
			break
		var tx: int = b.rng.randi_range(14, b.z.width - 15)
		var ty: int = b.rng.randi_range(14, b.z.height - 15)
		if b.z.get_tile(tx, ty) == ZoneBuilder.FLOOR and b.safe_hazard(Vector2i(tx, ty), "volt", 14.5):
			placed_haz += 1

	b.scatter(0.032, 2, func(t: Vector2i) -> String:
		if (t - lair).length_squared() < 220:
			return ""
		var r: float = b.rng.randf()
		return "prop_reeds" if r < 0.48 else ("prop_volt_bulb" if r < 0.72 else ("prop_mangrove" if r < 0.90 else "prop_rod")))
	b.scatter(0.015, 2, func(_t: Vector2i) -> String: return "prop_lily", ZoneBuilder.GAP)
	return b.z


## Agua por todas partes y una orilla de manglar irregular alrededor.
static func _basin(b: ZoneBuilder) -> void:
	var p1: float = b.rng.randf() * TAU
	var p2: float = b.rng.randf() * TAU
	var w: int = b.z.width
	var h: int = b.z.height
	var tiles: PackedInt32Array = b.z.tiles
	for y: int in range(ZoneBuilder.EDGE, h - ZoneBuilder.EDGE):
		var row: int = y * w
		var ey: int = mini(y, h - 1 - y)
		for x: int in range(ZoneBuilder.EDGE, w - ZoneBuilder.EDGE):
			var ex: int = mini(x, w - 1 - x)
			var edge: int = mini(ex, ey)
			if edge >= 6:
				tiles[row + x] = ZoneBuilder.GAP
				continue
			var along: float = float(x + y) if edge == ex else float(x - y)
			var depth: float = 3.8 + 1.1 * sin(along * 0.19 + p1) + 0.7 * sin(along * 0.43 + p2)
			if float(edge) > depth:
				tiles[row + x] = ZoneBuilder.GAP
