class_name ZoneHive
extends RefCounted
## Colmena de Ámbar: un panal de celdas hexagonales que se sube de abajo arriba. Unas guardan miel
## espesa (no se pisa, sí se dispara por encima), otras cría y otras ámbar; arriba, la de la Reina.

const POOL: Array[String] = ["amber_wasp", "amber_wasp", "spore_crawler", "void_acolyte"]
const WAX: Array[String] = ["bone_sentinel", "amber_wasp", "amber_wasp", "spore_crawler"]
const GATE: Array[String] = ["prop_comb_arch", "prop_wax_candles", "prop_wax_pillar"]
const CAVE_FRAME: Array[String] = ["prop_amber_block", "prop_wax_candles", "prop_honey_pot"]
const W: int = 140
const H: int = 148
const ROWS: int = 7
const STEP := Vector2(21.0, 18.0)
## Vértice de una celda; la pared es lo que queda entre celdas.
const REACH: float = 10.4
const THRONE := Vector2i(70, 34)


static func build(seed_value: int) -> ZoneData:
	var b: ZoneBuilder = ZoneBuilder.new({
		"id": "amber_hive", "name": "Colmena de Ámbar", "subtitle": "Celdas de alquiler · %s" % ZoneRegistry.level_text("amber_hive"),
		"type": GameEnums.ZoneType.AMBER_HIVE, "boss": "boss_queen", "salt": 0x72B6,
	}, seed_value, W, H)
	var side: int = -1 if b.rng.randf() < 0.5 else 1 # la salida, a un lado o al otro

	var cells: Array[Vector2i] = []
	for r: int in range(ROWS):
		var n: int = 6 if r % 2 == 0 else 5
		for i: int in range(n):
			var c := Vector2i(roundi(69.5 + (float(i) - float(n - 1) * 0.5) * STEP.x), roundi(20.0 + float(r) * STEP.y))
			if Vector2(c - THRONE).length() >= 27.0:
				cells.append(c)
	var home: int = _near(cells, Vector2i(59 if b.rng.randf() < 0.5 else 80, 128))
	var out_cell: int = _near(cells, Vector2i(70 + side * 52, 20))
	var climb: Array[int] = [] # celdas de las subidas: ahí no se cava ningún foso
	var links: Dictionary = _links(b, cells, home, out_cell, climb)

	for c: Vector2i in cells:
		_hex(b, c, REACH, ZoneBuilder.FLOOR)
	_hex(b, THRONE, 20.0, ZoneBuilder.FLOOR)
	for l: Vector2i in links:
		var a: Vector2i = cells[l.x]
		var z: Vector2i = THRONE if l.y < 0 else cells[l.y]
		if int(links[l]) >= 4:
			b.trail(a, z, 1, 0.0)
		for p: Vector2i in b.curve(a, z, 0.0):
			b.brush(p, int(links[l]), ZoneBuilder.FLOOR, true)

	# Qué guarda cada celda. Por las de paso ancho no se pone nada en medio
	var wide: Dictionary = {}
	for l: Vector2i in links:
		if int(links[l]) >= 4:
			wide[l.x] = true
			wide[l.y] = true
	var side_cells: Array[int] = []
	for i: int in range(cells.size()):
		if not wide.has(i) and i != out_cell and i != home:
			side_cells.append(i)
	var use: Dictionary = {}
	var kinds: Array[String] = ["honey", "brood", "honey", "amber", "store"]
	for k: int in range(side_cells.size()):
		var kind: String = kinds[(k + seed_value) % kinds.size()]
		use[side_cells[k]] = "brood" if kind == "honey" and climb.has(side_cells[k]) else kind
	# La boca: en una celda de los flancos, lejos de la llegada y del trono
	var mouths: Array[int] = side_cells.filter(func(i: int) -> bool: return cells[i].y >= 60 and cells[i].y <= 116 and Vector2(cells[i] - cells[home]).length() > 30.0)
	var cave_cell: int = mouths[b.rng.randi_range(0, mouths.size() - 1)] if not mouths.is_empty() else side_cells[0]
	use[cave_cell] = "mouth"
	for i: int in use:
		_furnish_floor(b, cells[i], str(use[i]))

	# El trono: anillo de ámbar y cuatro charcos de miel en las esquinas
	_hex(b, THRONE, 13.0, ZoneBuilder.PATH)
	b.ring(THRONE, 13.4, 14.6, ZoneBuilder.ACCENT, true)
	for s: int in [-1, 1]:
		b.octagon(THRONE + Vector2i(s * 13, -8), 2, 2, 1, ZoneBuilder.GAP)
		b.octagon(THRONE + Vector2i(s * 13, 8), 2, 2, 1, ZoneBuilder.GAP)
	b.smooth_specks()

	var arrival: Vector2i = cells[home] + Vector2i(0, -1)
	var entry_gate: Vector2i = cells[home] + Vector2i(0, 7)
	var exit_gate: Vector2i = cells[out_cell] + Vector2i(side * 5, 0)
	var exit_spawn: Vector2i = cells[out_cell] + Vector2i(-side * 2, 0)
	var stop: Vector2i = cells[_near(cells, Vector2i(70, 92))]
	b.spawn("default", arrival)
	b.spawn(ZoneLinks.tag_from("glass_dunes"), arrival)
	b.spawn(ZoneLinks.tag_from("endless_archive"), exit_spawn)
	b.waypoint(stop)
	b.cave_site(cells[cave_cell] + Vector2i(b.rng.randi_range(-2, 2), b.rng.randi_range(-2, 1)), CAVE_FRAME)
	b.boss(THRONE + Vector2i(0, -2), Rect2i(THRONE.x - 18, THRONE.y - 19, 37, 39))
	b.portal(entry_gate, "glass_dunes", "", "", GATE)
	b.portal(exit_gate, "endless_archive", "", "", GATE)

	b.corners(stop, 6, 4, "prop_wax_candles")
	b.prop_ring(THRONE, 16.4, 10, "prop_wax_pillar", PI / 10.0)
	b.corners(THRONE, 10, 13, "prop_wax_candles")
	b.prop(THRONE + Vector2i(0, -17), "prop_comb_arch", 2)
	for i: int in range(cells.size()):
		_dress(b, cells[i], str(use.get(i, "")), i == home or i == out_cell)

	# Cofres: primero en las celdas sin salida de los flancos
	var rooms: Array[int] = side_cells.duplicate()
	rooms.erase(cave_cell)
	for k: int in range(rooms.size() - 1, 0, -1):
		var j: int = b.rng.randi_range(0, k)
		var tmp: int = rooms[k]
		rooms[k] = rooms[j]
		rooms[j] = tmp
	for k: int in range(7):
		b.chest(cells[rooms[k % rooms.size()]] + Vector2i(0 if k < rooms.size() else 5, -6))

	# Un grupo por celda, y dos en las más anchas de arriba
	var champs: int = 0
	var order: Array[int] = []
	order.assign(range(cells.size()))
	for i: int in order:
		if i == home or i == out_cell:
			continue
		var pool: Array[String] = WAX if ["amber", "store"].has(str(use.get(i, ""))) else POOL
		var champion: bool = champs < 8 and (i % 4 == 1 or i == cave_cell)
		if b.safe_wild_pack(cells[i] + Vector2i(b.rng.randi_range(-4, 4), 5), pool, champion) and champion:
			champs += 1
	for i: int in range(cells.size()):
		if b.z.enemy_packs.size() >= 32:
			break
		if i != home and i != out_cell and cells[i].y < 100 and not use.has(i):
			b.safe_wild_pack(cells[i] + Vector2i(b.rng.randi_range(-5, 5), -5), POOL, false)

	for i: int in use:
		if use[i] == "honey":
			for _k: int in range(3):
				b.safe_hazard(cells[i] + Vector2i(b.rng.randi_range(-7, 7), b.rng.randi_range(-7, 7)), "honey")
	for _k: int in range(60):
		if b.z.hazards.size() >= 14:
			break
		b.safe_hazard(cells[b.rng.randi_range(0, cells.size() - 1)] + Vector2i(b.rng.randi_range(-6, 6), b.rng.randi_range(-6, 6)), "honey")

	b.seal(arrival)
	b.scatter(0.012, 2, func(t: Vector2i) -> String:
		if (t - THRONE).length_squared() < 400:
			return ""
		var r: float = b.rng.randf()
		return "prop_wax_pillar" if r < 0.34 else ("prop_honey_pot" if r < 0.62 else ("prop_amber_block" if r < 0.78 else "prop_larva_cell")))
	return b.z


static func _hex(b: ZoneBuilder, c: Vector2i, r: float, val: int) -> void:
	var half: int = floori(r * 0.866)
	for dx: int in range(-half, half + 1):
		var tall: int = floori(r - float(absi(dx)) * 0.577)
		for dy: int in range(-tall, tall + 1):
			b.put(c.x + dx, c.y + dy, val)


static func _near(cells: Array[Vector2i], to: Vector2i) -> int:
	var best: int = 0
	for i: int in range(cells.size()):
		if (cells[i] - to).length_squared() < (cells[best] - to).length_squared():
			best = i
	return best


## Pasos entre celdas: {(i, j): medio ancho}, con j = -1 para el trono. Tres subidas aseguradas (dos
## flancos y centro) y el resto al azar.
static func _links(b: ZoneBuilder, cells: Array[Vector2i], home: int, out_cell: int, climb: Array[int]) -> Dictionary:
	var out: Dictionary = {}
	for i: int in range(cells.size()):
		for j: int in range(i + 1, cells.size()):
			if Vector2(cells[i] - cells[j]).length() < 23.0 and (i == home or j == home or b.rng.randf() < 0.42):
				out[Vector2i(i, j)] = 3
	for goal: Vector2i in [Vector2i(14, 38), Vector2i(70, 74), Vector2i(126, 38)]:
		# Los flancos empiezan por la celda de al lado: así las tres subidas no comparten tramo
		var at: int = home
		if goal.x != 70:
			var beside: int = _near(cells, cells[home] + Vector2i(21 if goal.x > 70 else -21, 0))
			out[Vector2i(mini(home, beside), maxi(home, beside))] = 3
			at = beside
			climb.append(at)
		for _k: int in range(16):
			var next: int = -1
			for j: int in range(cells.size()):
				if j != at and Vector2(cells[at] - cells[j]).length() < 23.0 and (next < 0 or (cells[j] - goal).length_squared() < (cells[next] - goal).length_squared()):
					next = j
			if next < 0 or (cells[next] - goal).length_squared() >= (cells[at] - goal).length_squared():
				break
			var way := Vector2i(mini(at, next), maxi(at, next))
			out[way] = maxi(int(out.get(way, 3)), 4 if goal.x == 70 else 3)
			at = next
			climb.append(at)
		out[Vector2i(at, -1)] = 4
	# Las que rozan el trono dan a él
	for i: int in range(cells.size()):
		if Vector2(cells[i] - THRONE).length() < 36.0 and not out.has(Vector2i(i, -1)) and b.rng.randf() < 0.5:
			out[Vector2i(i, -1)] = 3
	var by: int = _near(cells, (cells[out_cell] + THRONE) / 2 + Vector2i(0, 6))
	out[Vector2i(mini(by, out_cell), maxi(by, out_cell))] = 4
	out[Vector2i(by, -1)] = 4
	return out


static func _furnish_floor(b: ZoneBuilder, c: Vector2i, kind: String) -> void:
	match kind:
		"honey":
			_hex(b, c, 3.6, ZoneBuilder.GAP)
			b.ring(c, 4.0, 4.9, ZoneBuilder.ACCENT, true)
		"brood":
			for s: Vector2i in [Vector2i(-5, -3), Vector2i(5, -3), Vector2i(0, 4)]:
				b.runes(c + s, [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)])
		"amber":
			_hex(b, c, 6.5, ZoneBuilder.PATH)
			b.runes(c, [Vector2i.ZERO, Vector2i(-2, 0), Vector2i(2, 0), Vector2i(-1, -2), Vector2i(1, -2), Vector2i(-1, 2), Vector2i(1, 2)])
		"store":
			_hex(b, c, 7.5, ZoneBuilder.PATH)


static func _dress(b: ZoneBuilder, c: Vector2i, kind: String, calm: bool) -> void:
	match kind:
		"honey":
			b.prop_ring(c, 6.6, 4, "prop_honey_pot", b.rng.randf() * TAU)
		"brood":
			b.prop_ring(c, 6.6, 7, "prop_larva_cell", b.rng.randf() * TAU)
		"amber":
			b.prop(c + Vector2i(0, -5), "prop_amber_block", 2)
			b.corners(c, 5, 4, "prop_amber_block")
		"store":
			for x: int in range(-6, 7, 4):
				b.prop(c + Vector2i(x, -6 + absi(x) / 3), "prop_honey_pot")
				b.prop(c + Vector2i(x, 3), "prop_wax_pillar")
		"mouth":
			pass
		_:
			if not calm:
				b.prop(c + Vector2i(-6, -5), "prop_wax_candles")
				b.prop(c + Vector2i(6, 4), "prop_wax_pillar" if b.rng.randf() < 0.6 else "prop_wax_candles")
	b.prop(c + Vector2i(b.rng.randi_range(-5, 5), b.rng.randi_range(-3, 6)), "decal_honey")
