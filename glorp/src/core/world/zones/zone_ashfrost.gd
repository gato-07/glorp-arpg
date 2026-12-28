class_name ZoneAshfrost
extends RefCounted
## Cumbre de los Refrigeradores: un puerto de montaña entre la forja y el glaciar, helado desde que el
## glorp alcanzó un contenedor de refrigeradores; asoman viejos y enterrados por todas partes. Tres sendas paralelas
## (cornisa, collado y garganta) que se cruzan por puentes sobre las grietas.

const LOW: Array[String] = ["spore_crawler", "spore_crawler", "coil_drone", "void_acolyte"]
const HIGH: Array[String] = ["void_acolyte", "coil_drone", "coil_drone", "spore_crawler"]
const GATE: Array[String] = ["prop_arch", "prop_frost_brazier", "prop_ice_spire"]
const W: int = 144
const H: int = 100
const COLS: Array[int] = [31, 53, 75, 97, 117]
const ROWS: Array[int] = [18, 50, 82]


static func build(seed_value: int) -> ZoneData:
	var b: ZoneBuilder = ZoneBuilder.new({
		"id": "ashfrost_pass", "name": "Cumbre de los Refrigeradores", "subtitle": "Puerto de Montaña · %s" % ZoneRegistry.level_text("ashfrost_pass"),
		"type": GameEnums.ZoneType.ASHFROST_PASS, "boss": "", "salt": 0xA5F0,
	}, seed_value, W, H)
	var west := Vector2i(15, 50)
	var east := Vector2i(129, 50)

	# c[fila][columna]: cornisa al norte, collado en medio, garganta al sur
	var c: Array[Array] = []
	for r: int in range(3):
		var row: Array[Vector2i] = []
		for x: int in COLS:
			row.append(Vector2i(x + b.rng.randi_range(-3, 3), ROWS[r] + b.rng.randi_range(-4, 4)))
		c.append(row)
	var camp: Vector2i = c[1][1]
	var lair: Vector2i = c[1][3]

	# Dos grietas que siguen la montaña; las sendas que las cruzan hacen de puente
	for y: int in [34, 66]:
		for p: Vector2i in b.curve(Vector2i(24, y + b.rng.randi_range(-3, 3)), Vector2i(122, y + b.rng.randi_range(-3, 3)), 0.07):
			b.brush(p, 2, ZoneBuilder.GAP)

	for r: int in range(3):
		for i: int in range(5):
			b.clearing(c[r][i], b.rng.randf_range(7.5, 9.5), b.rng.randf_range(5.5, 7.0), ZoneBuilder.FLOOR, 0.18)
	b.clearing(west, 10.0, 8.5)
	b.clearing(east, 10.0, 8.5)
	b.clearing(lair, 11.5, 9.5, ZoneBuilder.FLOOR, 0.07)

	# Sendas de lado a lado y los pasos que las unen
	for r: int in range(3):
		for i: int in range(4):
			b.trail(c[r][i], c[r][i + 1], 2 if r == 1 else 1, 0.18, true)
		b.trail(west, c[r][0], 2 if r == 1 else 1, 0.12, true)
		b.trail(c[r][4], east, 2 if r == 1 else 1, 0.12, true)
	var north: Array[int] = [0, 2, 4]
	var south: Array[int] = [1, 3]
	if b.rng.randf() < 0.5:
		north = [1, 3]
		south = [0, 2, 4]
	for i: int in north:
		b.trail(c[0][i], c[1][i], 1, 0.12)
	for i: int in south:
		b.trail(c[1][i], c[2][i], 1, 0.12)

	# Rincones con premio al final de un desvío
	var nooks: Array[Vector2i] = [Vector2i(64, 8), Vector2i(108, 7), Vector2i(42, 92), Vector2i(86, 92)]
	var hosts: Array[Vector2i] = [c[0][1], c[0][3], c[2][0], c[2][2]]
	for i: int in range(4):
		b.clearing(nooks[i], 4.6, 3.6)
		b.trail(hosts[i], nooks[i], 1, 0.15, true)

	b.octagon(camp, 4, 4, 2, ZoneBuilder.PATH)
	b.tint_frame(Rect2i(camp - Vector2i(3, 3), Vector2i(7, 7)), ZoneBuilder.ACCENT, 3)
	b.ring(lair, 5.6, 6.5, ZoneBuilder.ACCENT, true)

	b.spawn("default", west + Vector2i(2, 0))
	b.spawn(ZoneLinks.tag_from("ashen_foundry"), west + Vector2i(2, 0))
	b.spawn(ZoneLinks.tag_from("crystal_glacier"), east + Vector2i(-2, 0))
	b.waypoint(camp)
	b.portal(Vector2i(8, 50), "ashen_foundry", "", "", GATE)
	b.portal(Vector2i(135, 50), "crystal_glacier", "", "", GATE)
	b.z.guardian_tile = lair
	b.must_reach(lair)
	b.reserve(lair, 3)

	b.prop(camp + Vector2i(0, -5), "prop_arch")
	b.corners(camp, 5, 3, "prop_frost_brazier")
	b.prop_ring(lair, 8.0, 9, "prop_ice_spire", PI / 9.0)
	# El contenedor del accidente, detrás del guardián, y sus neveras cada vez más juntas alrededor
	if b.prop(lair + Vector2i(0, -5), "prop_fridge_container", 3):
		b.z.props[-1]["solid"] = Vector2(78.0, 14.0)
	b.prop(lair + Vector2i(-7, 5), "prop_fridge_heap", 2)
	b.prop(lair + Vector2i(7, 5), "prop_fridge_heap", 2)
	for i: int in [0, 2, 4]:
		b.prop(c[0][i] + Vector2i(-4, 3), "prop_fridge_heap", 2)
		b.prop(c[2][i] + Vector2i(4, 3), "prop_fridge_heap", 2)
	b.prop(c[0][2] + Vector2i(0, -4), "prop_frozen_chimney")
	b.prop(c[2][3] + Vector2i(0, -4), "prop_frozen_chimney")
	b.corners(c[0][4], 4, 3, "prop_frost_girder")
	b.corners(c[2][1], 4, 3, "prop_ash_cairn")
	for r: int in range(3):
		for i: int in range(5):
			b.prop(c[r][i] + Vector2i(b.rng.randi_range(-4, 4), b.rng.randi_range(-3, 3)), "decal_ash_drift")

	for r: int in [0, 2]:
		for i: int in range(5):
			var pool: Array[String] = LOW if i < 2 else HIGH
			b.wild_pack(c[r][i] + Vector2i(b.rng.randi_range(-2, 2), 1), pool, i == 3)
			if i % 2 == (0 if r == 0 else 1):
				b.wild_pack(c[r][i] + Vector2i(6, -2), pool)
	b.wild_pack(c[1][0] + Vector2i(3, 2), LOW)
	b.wild_pack(c[1][2] + Vector2i(-3, -1), HIGH, true)
	b.wild_pack(c[1][2] + Vector2i(5, 2), LOW)
	b.wild_pack(c[1][4] + Vector2i(-2, 1), HIGH)
	b.wild_pack(nooks[1] + Vector2i(-2, 1), HIGH, true)
	b.wild_pack(nooks[2] + Vector2i(2, 0), LOW)

	for i: int in range(4):
		b.chest(nooks[i] + Vector2i(0, -1))

	b.seal(west + Vector2i(2, 0))
	b.scatter(0.075, 1, func(t: Vector2i) -> String:
		if (t - lair).length_squared() < 64:
			return ""
		var roll: float = b.rng.randf()
		if b.rng.randf() < 0.30:
			return "prop_fridge" if roll < 0.5 else "prop_fridge_sunk"
		# De la ceniza al hielo según se avanza
		if b.rng.randf() * float(W) > float(t.x):
			return "prop_basalt_shard" if roll < 0.5 else ("prop_ash_cairn" if roll < 0.8 else "prop_frost_girder")
		return "prop_ice_spire" if roll < 0.45 else ("prop_ice_ember" if roll < 0.7 else "prop_basalt_shard"))
	return b.z
