class_name ZoneOverworld
extends RefCounted
## Páramo de Esporas: claros orgánicos unidos por una calzada principal, sendas con bucles al norte
## y al sur, y rincones apartados con cofre.

const EARLY: Array[String] = ["spore_crawler", "spore_crawler", "void_acolyte"]
const MIXED: Array[String] = ["spore_crawler", "void_acolyte", "coil_drone"]
const RUINS: Array[String] = ["void_acolyte", "coil_drone", "coil_drone"]
const GATE: Array[String] = ["prop_arch", "prop_brazier", "prop_pylon"]


static func build(seed_value: int) -> ZoneData:
	var b: ZoneBuilder = ZoneBuilder.new({
		"id": "overworld", "name": "Páramo de Esporas", "subtitle": "Zona Salvaje · %s" % ZoneBuilder.level_range("overworld"),
		"type": GameEnums.ZoneType.OVERWORLD, "boss": "boss_matriarch", "salt": 0x5A17,
	}, seed_value, 132, 100)
	var arrival: Vector2i = Vector2i(16, 50)
	var sanctum: Vector2i = Vector2i(52, 50)
	var nest: Vector2i = Vector2i(98, 50)
	var hub_gate: Vector2i = Vector2i(9, 50)
	var forge_gate: Vector2i = Vector2i(122, 50)

	# Claros: 0-5 al norte, 6-11 al sur, de oeste a este
	var spots: Array[Vector2i] = [
		Vector2i(26, 28), Vector2i(43, 14), Vector2i(60, 29), Vector2i(77, 13), Vector2i(93, 25), Vector2i(113, 15),
		Vector2i(25, 72), Vector2i(41, 87), Vector2i(58, 71), Vector2i(77, 87), Vector2i(93, 76), Vector2i(113, 85),
	]
	var c: Array[Vector2i] = []
	for s: Vector2i in spots:
		c.append(s + Vector2i(b.rng.randi_range(-3, 3), b.rng.randi_range(-2, 2)))
	for i: int in range(c.size()):
		b.clearing(c[i], b.rng.randf_range(8.0, 10.5), b.rng.randf_range(6.0, 7.5))
	b.clearing(arrival, 11.0, 8.5)
	b.clearing(sanctum, 11.0, 9.0)
	var west_pocket: Vector2i = Vector2i(34, 50 + b.rng.randi_range(-2, 2))
	var east_pocket: Vector2i = Vector2i(74, 50 + b.rng.randi_range(-2, 2))
	b.clearing(west_pocket, 7.0, 5.5)
	b.clearing(east_pocket, 7.5, 6.0)

	# Rincones apartados: callejones con premio
	var nooks: Array[Vector2i] = [Vector2i(10, 15), Vector2i(10, 87), Vector2i(121, 32), Vector2i(121, 68)]
	for n: Vector2i in nooks:
		b.clearing(n, 5.5, 4.5)

	# Nido de la Matriarca
	b.clearing(nest, 14.0, 14.0, ZoneBuilder.FLOOR, 0.05)
	b.ring(nest, 0.0, 8.5, ZoneBuilder.PATH)

	# Sendas: dos arcos con travesaños que cierran bucles
	for e: Vector2i in [
		Vector2i(0, 1), Vector2i(1, 2), Vector2i(2, 3), Vector2i(3, 4), Vector2i(4, 5),
		Vector2i(6, 7), Vector2i(7, 8), Vector2i(8, 9), Vector2i(9, 10), Vector2i(10, 11),
		Vector2i(0, 2), Vector2i(6, 8),
	]:
		b.trail(c[e.x], c[e.y], 1, 0.2, true)
	b.trail(arrival, c[0], 1, 0.14, true)
	b.trail(arrival, c[6], 1, 0.14, true)
	b.trail(c[0], west_pocket, 1, 0.12, true)
	b.trail(c[8], sanctum, 1, 0.12, true)
	b.trail(c[2], sanctum, 1, 0.12, true)
	# Atajos hacia la calzada este y entradas laterales del nido
	b.trail(c[2], east_pocket, 1, 0.12, true)
	b.trail(c[8], east_pocket, 1, 0.12, true)
	b.trail(c[4], nest, 1, 0.08, true)
	b.trail(c[10], nest, 1, 0.08, true)
	b.trail(c[0], nooks[0], 1, 0.15, true)
	b.trail(c[6], nooks[1], 1, 0.15, true)
	b.trail(c[5], nooks[2], 1, 0.15, true)
	b.trail(c[11], nooks[3], 1, 0.15, true)

	# Calzada imperial
	b.trail(arrival, west_pocket, 2, 0.10, true)
	b.trail(west_pocket, sanctum, 2, 0.10, true)
	b.trail(sanctum, east_pocket, 2, 0.10, true)
	b.trail(east_pocket, nest, 2, 0.06, true)
	b.trail(nest, Vector2i(118, 50), 2, 0.0, true)
	b.clearing(Vector2i(120, 50), 8.0, 6.0, ZoneBuilder.FLOOR, 0.06)

	# Santuario en ruinas del punto de control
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

	b.spawn("default", arrival)
	b.spawn("from_hub", arrival)
	b.spawn("from_foundry", Vector2i(118, 50))
	b.waypoint(sanctum)
	b.boss(nest + Vector2i(3, 0), Rect2i(nest.x - 14, nest.y - 14, 29, 29))
	b.portal(hub_gate, "hub", "from_overworld", "Bastión de Petrichor", GATE)
	b.portal(forge_gate, "ashen_foundry", "from_overworld", "Forja Cenicienta", GATE)

	_landmarks(b, c, sanctum, nest)

	# Packs: uno o dos por claro, emboscadas en la calzada y guardias en los rincones
	for i: int in range(c.size()):
		var col: int = i % 6
		var pool: Array[String] = EARLY if col <= 1 else (MIXED if col <= 3 else RUINS)
		b.wild_pack(c[i] + Vector2i(b.rng.randi_range(-2, 2), b.rng.randi_range(-1, 1)), pool, col == 3 or i == 5 or i == 10)
		if col >= 2 and col != 4:
			b.wild_pack(c[i] + Vector2i(6 if col % 2 == 0 else -6, 3 if i < 6 else -3), pool)
	b.pack(west_pocket, ["spore_crawler", "spore_crawler", "void_acolyte"])
	b.pack(east_pocket, ["void_acolyte", "coil_drone", "coil_drone", "spore_crawler"], true)
	b.wild_pack(nooks[1] + Vector2i(3, 0), EARLY, true)
	b.wild_pack(nooks[2] + Vector2i(0, -3), RUINS, true)

	b.chest(nooks[0] + Vector2i(-2, -1))
	b.chest(nooks[1] + Vector2i(-2, 1))
	b.chest(nooks[2] + Vector2i(2, 1))
	b.chest(nooks[3] + Vector2i(2, -1))
	b.chest(c[3] + Vector2i(0, -4))
	b.chest(c[9] + Vector2i(0, 4))

	b.seal(arrival)
	for i: int in range(c.size()):
		b.speckle(c[i], 5, 5)
	b.scatter(0.10, 1, func(t: Vector2i) -> String: return _flora(b, t, nest))
	return b.z


static func _landmarks(b: ZoneBuilder, c: Array[Vector2i], sanctum: Vector2i, nest: Vector2i) -> void:
	b.prop(sanctum + Vector2i(0, -5), "prop_arch")
	b.corners(sanctum, 4, 4, "prop_brazier")
	b.corners(sanctum, 7, 3, "prop_pillar")
	b.prop(nest + Vector2i(0, -12), "prop_arch")
	b.prop(nest + Vector2i(-12, 0), "prop_brazier")
	b.prop_ring(nest, 11.0, 12, "prop_brazier", PI / 12.0)
	b.prop_ring(nest, 12.6, 8, "prop_crystal", PI / 8.0)
	# Cada claro grande se reconoce de lejos por su círculo
	b.prop(c[1], "prop_obelisk")
	b.prop_ring(c[1], 4.5, 7, "prop_tree")
	b.prop_ring(c[3], 4.5, 6, "prop_obelisk")
	b.prop_ring(c[7], 4.5, 7, "prop_crystal")
	b.prop_ring(c[9], 4.5, 6, "prop_pillar")
	b.prop(c[5] + Vector2i(0, -4), "prop_arch")
	b.prop(c[11] + Vector2i(0, -4), "prop_arch")
	b.corners(c[5], 4, 2, "prop_pylon")
	b.corners(c[11], 4, 2, "prop_pylon")
	b.prop(c[2] + Vector2i(0, -4), "prop_arch")
	b.corners(c[2], 3, 3, "prop_pillar")
	b.prop(c[8] + Vector2i(0, -4), "prop_arch")
	b.corners(c[8], 4, 3, "prop_brazier")


static func _flora(b: ZoneBuilder, t: Vector2i, nest: Vector2i) -> String:
	if (t - nest).length_squared() < 200:
		return ""
	var r: float = b.rng.randf()
	if t.x > 86:
		return "prop_obelisk" if r < 0.25 else ("prop_pillar" if r < 0.5 else ("prop_tree" if r < 0.8 else "prop_crystal"))
	return "prop_tree" if r < 0.62 else ("prop_crystal" if r < 0.80 else ("prop_obelisk" if r < 0.90 else ("prop_pillar" if r < 0.96 else "prop_brazier")))
