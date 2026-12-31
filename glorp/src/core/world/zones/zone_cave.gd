class_name ZoneCave
extends RefCounted
## Cavernas: un solo generador para todas. Reparte salas en una cuadrícula movida, las une en un árbol
## con algún atajo y pone al guardián en la más alejada de la entrada. Cada bioma cambia la forma de
## las salas, de las galerías y del suelo; el fondo (segunda planta) es más ancho y enrevesado.

## deep: lo que cambia en la segunda planta. size: casillas. grid: columnas y filas. shape: ver _room y _gallery. loops: atajos por galería.
const STYLES: Dictionary = {
	"overworld": {"type": GameEnums.ZoneType.OVERWORLD, "size": Vector2i(90, 62), "grid": Vector2i(5, 3), "shape": "warren", "loops": 0.25,
		"pool": ["spore_crawler", "spore_crawler", "void_acolyte"], "props": ["prop_cave_shroom", "prop_cave_roots", "prop_stalagmite"], "salt": 0x11C1},
	"ashen_foundry": {"type": GameEnums.ZoneType.ASHEN_FOUNDRY, "size": Vector2i(102, 62), "grid": Vector2i(5, 3), "shape": "mine", "loops": 0.35,
		"pool": ["coil_drone", "spore_crawler", "void_acolyte"], "props": ["prop_girders", "prop_brazier", "prop_giant_bolt", "prop_giant_nut", "prop_stalagmite"], "salt": 0x22C2},
	"crystal_glacier": {"type": GameEnums.ZoneType.CRYSTAL_GLACIER, "size": Vector2i(76, 90), "grid": Vector2i(3, 5), "shape": "rift", "loops": 0.15,
		"pool": ["void_acolyte", "coil_drone", "spore_crawler"], "props": ["prop_cave_crystal", "prop_ice_spire", "prop_stalagmite"], "salt": 0x33C3},
	"volt_marsh": {"type": GameEnums.ZoneType.VOLT_MARSH, "size": Vector2i(98, 66), "grid": Vector2i(5, 3), "shape": "sump", "loops": 0.45,
		"pool": ["volt_leech", "volt_leech", "coil_drone"], "props": ["prop_reeds", "prop_volt_bulb", "prop_cave_roots"], "salt": 0x44C4},
	"bone_clockwork": {"type": GameEnums.ZoneType.BONE_CLOCKWORK, "size": Vector2i(82, 80), "grid": Vector2i(4, 4), "shape": "wells", "loops": 0.30,
		"pool": ["bone_sentinel", "volt_leech", "coil_drone"], "props": ["prop_cave_bones", "prop_spine", "prop_stalagmite"], "salt": 0x55C5},
	"dungeon_boss": {"type": GameEnums.ZoneType.DUNGEON_BOSS, "size": Vector2i(80, 68), "grid": Vector2i(4, 3), "shape": "crypt", "loops": 0.20,
		"pool": ["void_acolyte", "bone_sentinel", "coil_drone"], "props": ["prop_pillar", "prop_cave_crystal", "prop_cave_bones"], "salt": 0x66C6},
	"glass_dunes": {"type": GameEnums.ZoneType.GLASS_DUNES, "size": Vector2i(104, 64), "grid": Vector2i(5, 3), "shape": "fulgurite", "loops": 0.30,
		"pool": ["glass_scarab", "glass_scarab", "spore_crawler", "coil_drone"], "props": ["prop_glass_shard", "prop_stalagmite", "prop_fulgurite"], "salt": 0x77C7,
		"deep": {"size": Vector2i(72, 92), "grid": Vector2i(3, 5), "shape": "molten", "pool": ["glass_scarab", "bone_sentinel", "coil_drone"], "props": ["prop_dune_column", "prop_glass_shard", "prop_fulgurite"]}},
	"amber_hive": {"type": GameEnums.ZoneType.AMBER_HIVE, "size": Vector2i(88, 78), "grid": Vector2i(4, 4), "shape": "cells", "loops": 0.40,
		"pool": ["amber_wasp", "amber_wasp", "spore_crawler", "void_acolyte"], "props": ["prop_larva_cell", "prop_wax_pillar", "prop_larva_cell"], "salt": 0x88C8,
		"deep": {"size": Vector2i(96, 72), "grid": Vector2i(5, 3), "shape": "vats", "pool": ["amber_wasp", "bone_sentinel", "void_acolyte"], "props": ["prop_honey_pot", "prop_wax_pillar", "prop_amber_block"]}},
	"endless_archive": {"type": GameEnums.ZoneType.ENDLESS_ARCHIVE, "size": Vector2i(92, 78), "grid": Vector2i(4, 4), "shape": "stacks", "loops": 0.35,
		"pool": ["ink_tome", "ink_tome", "volt_leech", "void_acolyte"], "props": ["prop_scroll_heap", "prop_book_tower", "prop_book_tower"], "salt": 0x99C9,
		"deep": {"size": Vector2i(76, 94), "grid": Vector2i(3, 5), "shape": "inkwells", "pool": ["ink_tome", "volt_leech", "volt_leech", "coil_drone"], "props": ["prop_ink_well", "prop_scroll_heap", "prop_ink_well"]}},
}


static func build(zone_id: String, seed_value: int) -> ZoneData:
	var mother: String = ZoneRegistry.parent_of(zone_id)
	var st: Dictionary = STYLES[mother]
	var deep: bool = ZoneRegistry.above(zone_id) != mother
	if deep and st.has("deep"):
		st = st.merged(st["deep"] as Dictionary, true)
	var size: Vector2i = st["size"]
	var b: ZoneBuilder = ZoneBuilder.new({
		"id": zone_id, "name": str(ZoneRegistry.get_zone(zone_id)["name"]), "subtitle": "Caverna · %s" % ZoneRegistry.level_text(zone_id),
		"type": int(st["type"]), "boss": "", "salt": int(st["salt"]) ^ (0x9E37 if deep else 0),
	}, seed_value, size.x, size.y)
	b.z.underground = true
	var shape: String = st["shape"]
	if shape == "sump":
		b.rect(Rect2i(4, 4, size.x - 8, size.y - 8), ZoneBuilder.GAP)

	var grid: Vector2i = st["grid"]
	var rooms: Array[Vector2i] = _scatter_rooms(b, grid)
	# Se entra por una esquina en la primera planta y por el lado contrario en el fondo
	var entry: int = (0 if b.rng.randf() < 0.5 else grid.x * (grid.y - 1)) + (grid.x - 1 if deep else 0)
	var links: Array[Vector2i] = _maze(b, grid, entry, float(st["loops"]) + (0.15 if deep else 0.0))
	var steps: PackedInt32Array = _distances(rooms.size(), links, entry)
	var last: int = 0
	for i: int in range(rooms.size()):
		# Lejos también en línea recta: que no se vea al guardián desde la entrada
		if steps[i] > steps[last] and Vector2(rooms[i] - rooms[entry]).length() >= 24.0:
			last = i

	for l: Vector2i in links:
		_gallery(b, shape, rooms[l.x], rooms[l.y])
	for i: int in range(rooms.size()):
		var big: float = 1.35 if i == last else (0.85 if i == entry else b.rng.randf_range(0.8, 1.12))
		_room(b, shape, rooms[i], big, i == entry or i == last)

	var home: Vector2i = rooms[entry]
	var lair: Vector2i = rooms[last]
	b.spawn("default", home + Vector2i(0, 1))
	_exits(b, zone_id, home, lair)
	b.z.guardian_tile = lair
	b.must_reach(lair)
	b.reserve(lair, 2)

	var ends: Array[int] = _dead_ends(rooms.size(), links, steps, entry, last)
	var chests: int = 1 if ends.is_empty() or (not deep and b.rng.randf() < 0.4) else 2
	for i: int in range(chests):
		var room: Vector2i = lair + Vector2i(-4, -2) if i == 1 or ends.is_empty() else rooms[ends[0]] + Vector2i(1, -2)
		b.chest(room)

	_packs(b, rooms, links, steps, st, entry, last, ends)
	if mother == "ashen_foundry":
		# Los pernos son altos: en las esquinas, donde no tapan al guardián
		b.corners(lair, 7, 4, "prop_giant_bolt")
		_factory(b, rooms, home, lair)
	else:
		b.prop_ring(lair, 5.5, 6, str(st["props"][2]), PI / 6.0)
	# Antorchas en la entrada, junto al guardián y en alguna sala: puntos de luz para orientarse
	for i: int in range(rooms.size()):
		if i == entry or i == last or b.rng.randf() < 0.45:
			b.prop(rooms[i] + Vector2i(-3 if b.rng.randf() < 0.5 else 3, -2), "prop_cave_torch")
	b.seal(home + Vector2i(0, 1), ZoneBuilder.PATH, ZoneBuilder.GAP if shape == "sump" else ZoneBuilder.WALL)
	_drop_stray_props(b)
	var props: Array = st["props"]
	b.scatter(0.055, 1, func(t: Vector2i) -> String:
		if (t - lair).length_squared() < 30:
			return ""
		var id: String = str(props[mini(props.size() - 1, int(b.rng.randf() * float(props.size())))])
		# Las vigas son anchas: que no se metan en el muro
		return id if id != "prop_girders" or (b.z.is_walkable(t.x - 2, t.y) and b.z.is_walkable(t.x + 2, t.y)) else "")
	return b.z


## El centro de cada celda, movido lo justo para que no se note la cuadrícula.
static func _scatter_rooms(b: ZoneBuilder, grid: Vector2i) -> Array[Vector2i]:
	var margin := Vector2(11.0, 10.0)
	var cell: Vector2 = (Vector2(b.z.width, b.z.height) - margin * 2.0) / Vector2(maxi(1, grid.x - 1), maxi(1, grid.y - 1))
	var out: Array[Vector2i] = []
	for y: int in range(grid.y):
		for x: int in range(grid.x):
			var p: Vector2 = margin + Vector2(x, y) * cell
			p += Vector2(b.rng.randf_range(-0.2, 0.2) * cell.x, b.rng.randf_range(-0.2, 0.2) * cell.y)
			out.append(Vector2i(clampi(roundi(p.x), 10, b.z.width - 11), clampi(roundi(p.y), 10, b.z.height - 11)))
	return out


## Árbol al azar, a ratos en profundidad y a ratos ramificando desde atrás, más unos cuantos atajos.
## Solo en profundidad saldría un pasillo único que habría que recorrer entero.
static func _maze(b: ZoneBuilder, grid: Vector2i, entry: int, loops: float) -> Array[Vector2i]:
	var links: Array[Vector2i] = []
	var seen: Dictionary = {entry: true}
	var stack: Array[int] = [entry]
	while not stack.is_empty():
		# La entrada solo se ramifica si es lo único que hay
		var at: int = stack.size() - 1
		if at > 1 and b.rng.randf() < 0.4:
			at = b.rng.randi_range(1, at)
		var open: Array[int] = []
		for n: int in _around(stack[at], grid):
			if not seen.has(n):
				open.append(n)
		if open.is_empty():
			stack.remove_at(at)
			continue
		var next: int = open[b.rng.randi_range(0, open.size() - 1)]
		links.append(Vector2i(stack[at], next))
		seen[next] = true
		stack.append(next)
	for i: int in range(grid.x * grid.y):
		for n: int in _around(i, grid):
			if n > i and i != entry and n != entry and not links.has(Vector2i(i, n)) and not links.has(Vector2i(n, i)) and b.rng.randf() < loops * 0.5:
				links.append(Vector2i(i, n))
	return links


static func _around(i: int, grid: Vector2i) -> Array[int]:
	var out: Array[int] = []
	var x: int = i % grid.x
	if x > 0:
		out.append(i - 1)
	if x < grid.x - 1:
		out.append(i + 1)
	if i >= grid.x:
		out.append(i - grid.x)
	if i < grid.x * (grid.y - 1):
		out.append(i + grid.x)
	return out


## Galerías que hay de la entrada a cada sala.
static func _distances(count: int, links: Array[Vector2i], entry: int) -> PackedInt32Array:
	var out := PackedInt32Array()
	out.resize(count)
	out.fill(-1)
	out[entry] = 0
	var queue: Array[int] = [entry]
	while not queue.is_empty():
		var cur: int = queue.pop_front()
		for l: Vector2i in links:
			var n: int = l.y if l.x == cur else (l.x if l.y == cur else -1)
			if n >= 0 and out[n] < 0:
				out[n] = out[cur] + 1
				queue.append(n)
	return out


## Salas sin salida, de la más lejana a la más cercana: ahí van los cofres.
static func _dead_ends(count: int, links: Array[Vector2i], steps: PackedInt32Array, entry: int, last: int) -> Array[int]:
	var out: Array[int] = []
	for i: int in range(count):
		if i != entry and i != last and links.filter(func(l: Vector2i) -> bool: return l.x == i or l.y == i).size() == 1:
			out.append(i)
	out.sort_custom(func(p: int, q: int) -> bool: return steps[p] > steps[q])
	return out


# --- Formas -----------------------------------------------------------------------------------

static func _room(b: ZoneBuilder, shape: String, c: Vector2i, big: float, plain: bool) -> void:
	match shape:
		"mine":
			var half := Vector2i(roundi(b.rng.randf_range(5.5, 7.5) * big), roundi(b.rng.randf_range(4.0, 5.0) * big))
			b.rect(Rect2i(c - half, half * 2 + Vector2i.ONE), ZoneBuilder.FLOOR)
			if not plain and b.rng.randf() < 0.6:
				b.rect(Rect2i(c.x - half.x + 2, c.y - 1, half.x - 2, 2), ZoneBuilder.GAP)
			elif not plain:
				for d: Vector2i in ZoneBuilder.DIAGONALS:
					b.put(c.x + d.x * 3, c.y + d.y * 2, ZoneBuilder.WALL)
		"rift":
			# Hendiduras altas y estrechas, con la grieta abierta a un lado
			b.clearing(c, 5.0 * big, 7.0 * big, ZoneBuilder.FLOOR, 0.24)
			if not plain:
				var side: int = -1 if b.rng.randf() < 0.5 else 1
				b.octagon(c + Vector2i(side * 3, 0), 1, 3, 1, ZoneBuilder.GAP)
		"sump":
			b.clearing(c, 7.0 * big, 5.4 * big, ZoneBuilder.FLOOR, 0.20)
		"wells":
			# Pozos redondos con el foso en medio
			var r: float = 6.0 * big
			b.ring(c, 0.0, r, ZoneBuilder.FLOOR)
			b.ring(c, r - 1.4, r - 0.6, ZoneBuilder.PATH, true)
			if not plain:
				b.ring(c, 0.0, r * 0.36, ZoneBuilder.GAP)
		"crypt":
			b.octagon(c, roundi(7.0 * big), roundi(5.4 * big), 4, ZoneBuilder.FLOOR)
			b.octagon(c, roundi(4.0 * big), roundi(3.0 * big), 2, ZoneBuilder.PATH)
			if not plain:
				for d: Vector2i in ZoneBuilder.DIAGONALS:
					b.put(c.x + d.x * 4, c.y + d.y * 3, ZoneBuilder.WALL)
			b.runes(c, [Vector2i(-2, 0), Vector2i(2, 0), Vector2i(0, -2), Vector2i(0, 2)])
		"fulgurite":
			# Burbuja de vidrio con púas: el rayo entró por aquí y se repartió
			b.octagon(c, roundi(5.6 * big), roundi(4.6 * big), 3, ZoneBuilder.FLOOR)
			var turn: float = b.rng.randf() * TAU
			for i: int in range(5):
				var tip: Vector2 = Vector2.from_angle(turn + TAU * float(i) / 5.0) * (8.0 * big)
				b.trail(c, c + Vector2i(tip.round()), 1 if i % 2 == 0 else 0, 0.1)
			b.runes(c, [Vector2i(-2, 0), Vector2i(2, 0), Vector2i(0, -2), Vector2i(0, 2)])
		"molten":
			# Cámaras lisas con el vidrio todavía blando en el centro
			b.clearing(c, 7.6 * big, 6.2 * big, ZoneBuilder.FLOOR, 0.08)
			if not plain:
				b.clearing(c, 3.2 * big, 2.0 * big, ZoneBuilder.GAP, 0.18)
				b.ring(c, 4.2 * big, 4.9 * big, ZoneBuilder.ACCENT, true)
		"cells":
			ZoneHive._hex(b, c, 6.8 * big, ZoneBuilder.FLOOR)
			ZoneHive._hex(b, c, 4.0 * big, ZoneBuilder.PATH)
			if not plain and b.rng.randf() < 0.4:
				b.rect(Rect2i(c.x - 1, c.y - 1, 2, 2), ZoneBuilder.WALL)
		"vats":
			# Dos celdas pegadas: en una se anda y en la otra se guarda la miel
			var shift: int = 4 if b.rng.randf() < 0.5 else -4
			ZoneHive._hex(b, c, 6.4 * big, ZoneBuilder.FLOOR)
			if not plain:
				ZoneHive._hex(b, c + Vector2i(shift * 2, 0), 5.6 * big, ZoneBuilder.FLOOR)
				ZoneHive._hex(b, c + Vector2i(shift * 2, 0), 3.4 * big, ZoneBuilder.GAP)
		"stacks":
			var size := Vector2i(roundi(7.0 * big), roundi(5.4 * big))
			b.rect(Rect2i(c - size, size * 2 + Vector2i.ONE), ZoneBuilder.FLOOR)
			if not plain:
				for s: int in [-1, 1]:
					b.rect(Rect2i(c.x - size.x + 2, c.y + s * 3, size.x * 2 - 5 - b.rng.randi_range(0, 4), 1), ZoneBuilder.WALL)
		"inkwells":
			# Tinteros: cubas redondas unidas por pasarelas
			b.ring(c, 0.0, 6.6 * big, ZoneBuilder.FLOOR)
			if not plain:
				for d: Vector2i in ZoneBuilder.DIAGONALS:
					if b.rng.randf() < 0.7:
						b.octagon(c + d * Vector2i(3, 3), 1, 1, 0, ZoneBuilder.GAP)
				b.runes(c, [Vector2i.ZERO])
		_:
			b.clearing(c, 7.2 * big, 5.6 * big, ZoneBuilder.FLOOR, 0.22)
			if not plain and b.rng.randf() < 0.35:
				b.octagon(c + Vector2i(b.rng.randi_range(-2, 2), 0), 2, 1, 1, ZoneBuilder.WALL)


static func _gallery(b: ZoneBuilder, shape: String, from: Vector2i, to: Vector2i) -> void:
	match shape:
		"mine", "crypt", "stacks":
			var corner := Vector2i(to.x, from.y) if b.rng.randf() < 0.5 else Vector2i(from.x, to.y)
			b.corridor([from, corner, to], 1, ZoneBuilder.PATH, 0 if shape == "mine" else 1)
			if shape == "mine":
				b.rail(from, corner, 2)
				b.rail(corner, to, 2)
		"wells", "cells", "vats", "inkwells":
			b.trail(from, to, 1, 0.0, shape != "wells")
		"sump":
			b.trail(from, to, 1, 0.16)
		"fulgurite":
			# Quebrada como un rayo, con alguna rama muerta
			var mid: Vector2i = (from + to) / 2 + Vector2i(b.rng.randi_range(-4, 4), b.rng.randi_range(-4, 4))
			b.trail(from, mid, 1, 0.0, true)
			b.trail(mid, to, 1, 0.0, true)
			b.trail(mid, mid + Vector2i(b.rng.randi_range(-6, 6), b.rng.randi_range(-5, 5)), 0, 0.0)
		"rift":
			b.trail(from, to, 1, 0.34)
		_:
			b.trail(from, to, 1, 0.42, true)


## La Gran Fábrica Fundida: planchas en el suelo, ruedas gigantes y cucharas de colada aún llenas.
static func _factory(b: ZoneBuilder, rooms: Array[Vector2i], home: Vector2i, lair: Vector2i) -> void:
	for r: Vector2i in rooms:
		for i: int in range(3):
			b.prop(r + Vector2i(b.rng.randi_range(-4, 4), b.rng.randi_range(-2, 3)), "decal_factory_plate")
		if r == home:
			continue
		var side: int = -1 if b.rng.randf() < 0.5 else 1
		b.prop(r + Vector2i(side * 5, -2), "prop_giant_gear", 2)
		if r == lair or b.rng.randf() < 0.55:
			b.prop(r + Vector2i(-side * 5, 2), "prop_crucible", 2)


# --- Contenido ---------------------------------------------------------------------------------

## Salida arriba, pegada a la llegada, y la boca de la planta siguiente detrás del guardián.
static func _exits(b: ZoneBuilder, zone_id: String, home: Vector2i, lair: Vector2i) -> void:
	var up: String = ZoneRegistry.above(zone_id)
	var gate: Vector2i = home + Vector2i(0, -2)
	b.rect(Rect2i(gate.x - 1, gate.y, 3, 4), ZoneBuilder.FLOOR)
	b.z.portals.append({"tile": gate, "target_zone": up, "target_spawn": ZoneLinks.tag_from(zone_id), "label": str(ZoneRegistry.get_zone(up)["name"])})
	b.must_reach(gate)
	b.reserve(gate, 1)
	b.spawn(ZoneLinks.tag_from(up), home + Vector2i(0, 1))
	var down: String = ZoneRegistry.below(zone_id)
	if down == "":
		return
	var hole: Vector2i = lair + Vector2i(5, -3)
	b.rect(Rect2i(hole.x - 1, hole.y, 3, 4), ZoneBuilder.FLOOR)
	b.z.cave_tile = hole
	b.must_reach(hole)
	b.reserve(hole, 1)
	# Quien sube del fondo aparece junto al guardián: si sigue vivo, ya lo conoce
	b.spawn(ZoneLinks.tag_from(down), hole + Vector2i(0, 2))


static func _packs(b: ZoneBuilder, rooms: Array[Vector2i], links: Array[Vector2i], steps: PackedInt32Array, st: Dictionary, entry: int, last: int, ends: Array[int]) -> void:
	var pool: Array[String] = []
	pool.assign(st["pool"] as Array)
	var spots: Array[Vector2i] = []
	for i: int in range(rooms.size()):
		if i == entry or i == last:
			continue
		spots.append(rooms[i] + Vector2i(b.rng.randi_range(-2, 2), 2))
		_pack_away(b, spots[-1], pool, i == (ends[0] if not ends.is_empty() else -1) or steps[i] == steps[last] - 2)
	# Y emboscadas en algunas galerías largas
	for l: Vector2i in links:
		var mid: Vector2i = (rooms[l.x] + rooms[l.y]) / 2
		if Vector2(rooms[l.x] - rooms[l.y]).length() > 17.0 and b.rng.randf() < 0.15 and spots.all(func(s: Vector2i) -> bool: return Vector2(s - mid).length() > 7.0):
			spots.append(mid)
			_pack_away(b, mid, pool, false)


## Un grupo, salvo que vaya a caer a la vista de una llegada.
static func _pack_away(b: ZoneBuilder, near: Vector2i, pool: Array[String], champion: bool) -> void:
	var t: Vector2i = b.nearest_open(near)
	for v: Variant in b.z.spawns.values():
		if Vector2(t - (v as Vector2i)).length() < ZoneLinks.CALM + 0.5:
			return
	b.wild_pack(near, pool, champion)


## `seal` puede tapiar rincones donde ya había un prop.
static func _drop_stray_props(b: ZoneBuilder) -> void:
	b.z.props = b.z.props.filter(func(p: Dictionary) -> bool:
		return b.z.is_walkable((p["tile"] as Vector2i).x, (p["tile"] as Vector2i).y))
