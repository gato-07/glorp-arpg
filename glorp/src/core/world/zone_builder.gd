class_name ZoneBuilder
extends RefCounted
## Herramientas para trazar una zona: tallar salas, caminos y fosos, repartir packs, cofres y props,
## y garantizar que todo lo importante se alcanza desde la llegada.

const VOID: int = ZoneData.TileType.VOID
const FLOOR: int = ZoneData.TileType.FLOOR
const PATH: int = ZoneData.TileType.PATH
const WALL: int = ZoneData.TileType.WALL
const ACCENT: int = ZoneData.TileType.ACCENT
const GAP: int = ZoneData.TileType.GAP

const EDGE: int = 3
const DIAGONALS: Array[Vector2i] = [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)]

var z: ZoneData = ZoneData.new()
var rng: RandomNumberGenerator = RandomNumberGenerator.new()

## Casillas que deben ser alcanzables
var _keys: Array[Vector2i] = []
## 1 = sin sitio para props
var _taken: PackedByteArray = PackedByteArray()


func _init(info: Dictionary, seed_value: int, w: int, h: int, fill: int = WALL) -> void:
	z.id = str(info["id"])
	z.display_name = str(info["name"])
	z.subtitle = str(info["subtitle"])
	z.zone_type = int(info["type"])
	z.boss_type = str(info["boss"])
	z.zone_seed = seed_value
	rng.seed = seed_value ^ int(info["salt"])
	z.init_buffers(w, h, fill)
	_taken.resize(w * h)


## "Nivel X–Y" para el subtítulo, según el registro: de su nivel mínimo al de la zona siguiente.
static func level_range(zone_id: String) -> String:
	var tier: int = ZoneRegistry.tier_of(zone_id)
	var from: int = int(ZoneRegistry.get_zone(zone_id).get("min_level", 1))
	for next: Dictionary in ZoneRegistry.ZONES:
		if int(next["tier"]) == tier + 1:
			return "Nivel %d–%d" % [from, int(next["min_level"])]
	return "Nivel %d+" % from


# --- Tallado ------------------------------------------------------------------

func inside(x: int, y: int) -> bool:
	return x >= EDGE and y >= EDGE and x < z.width - EDGE and y < z.height - EDGE


func put(x: int, y: int, val: int) -> void:
	if inside(x, y):
		z.tiles[y * z.width + x] = val


## Solo repinta lo que ya se pisa: adornos que no abren hueco en los muros.
func tint(x: int, y: int, val: int) -> void:
	if z.is_walkable(x, y):
		z.tiles[y * z.width + x] = val


func rect(r: Rect2i, val: int) -> void:
	for y: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			put(x, y, val)


func tint_rect(r: Rect2i, val: int) -> void:
	for y: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			tint(x, y, val)


func tint_frame(r: Rect2i, val: int, skip: int = 0) -> void:
	for x: int in range(r.position.x, r.end.x):
		if skip == 0 or (x - r.position.x) % skip != 0:
			tint(x, r.position.y, val)
			tint(x, r.end.y - 1, val)
	for y: int in range(r.position.y, r.end.y):
		if skip == 0 or (y - r.position.y) % skip != 0:
			tint(r.position.x, y, val)
			tint(r.end.x - 1, y, val)


func octagon(c: Vector2i, rx: int, ry: int, cut: int, val: int) -> void:
	for dy: int in range(-ry, ry + 1):
		for dx: int in range(-rx, rx + 1):
			if absi(dx) + absi(dy) <= rx + ry - cut:
				put(c.x + dx, c.y + dy, val)


## Anillo o disco (r0 = 0) entre dos radios, en casillas.
func ring(c: Vector2i, r0: float, r1: float, val: int, only_walkable: bool = false) -> void:
	var n: int = ceili(r1)
	for dy: int in range(-n, n + 1):
		for dx: int in range(-n, n + 1):
			var d: float = sqrt(float(dx * dx + dy * dy))
			if d >= r0 and d <= r1:
				if only_walkable:
					tint(c.x + dx, c.y + dy, val)
				else:
					put(c.x + dx, c.y + dy, val)


## Claro de contorno irregular.
func clearing(c: Vector2i, rx: float, ry: float, val: int = FLOOR, rough: float = 0.13) -> void:
	var p1: float = rng.randf() * TAU
	var p2: float = rng.randf() * TAU
	var p3: float = rng.randf() * TAU
	for dy: int in range(-ceili(ry * 1.4), ceili(ry * 1.4) + 1):
		for dx: int in range(-ceili(rx * 1.4), ceili(rx * 1.4) + 1):
			var u: float = float(dx) / rx
			var v: float = float(dy) / ry
			var ang: float = atan2(v, u)
			var limit: float = 1.0 + rough * (sin(ang * 2.0 + p1) + 0.7 * sin(ang * 3.0 + p2) + 0.5 * sin(ang * 5.0 + p3))
			if u * u + v * v <= limit * limit:
				put(c.x + dx, c.y + dy, val)


func brush(c: Vector2i, half: int, val: int, only_solid: bool = false) -> void:
	for dy: int in range(-half, half + 1):
		for dx: int in range(-half, half + 1):
			if half > 1 and absi(dx) + absi(dy) > half * 2 - 1:
				continue
			var x: int = c.x + dx
			var y: int = c.y + dy
			if not inside(x, y):
				continue
			var cur: int = z.tiles[y * z.width + x]
			if cur == ACCENT or (only_solid and z.is_walkable(x, y)):
				continue
			z.tiles[y * z.width + x] = val


## Camino curvo de a hasta b. `shoulder` añade arcén de tierra irregular a los lados.
func trail(a: Vector2i, b: Vector2i, half: int, bend: float = 0.16, shoulder: bool = false) -> void:
	var pts: Array[Vector2i] = curve(a, b, bend)
	if shoulder:
		for i: int in range(pts.size()):
			brush(pts[i], half + (1 if i % 5 < 3 else 2), FLOOR, true)
	for p: Vector2i in pts:
		brush(p, half, PATH)


## Casillas de una curva al azar entre dos puntos, sin pintarlas.
func curve(a: Vector2i, b: Vector2i, bend: float) -> Array[Vector2i]:
	var from: Vector2 = Vector2(a)
	var to: Vector2 = Vector2(b)
	var side: Vector2 = (to - from).orthogonal()
	var ctrl1: Vector2 = from.lerp(to, 0.33) + side * rng.randf_range(-bend, bend)
	var ctrl2: Vector2 = from.lerp(to, 0.67) + side * rng.randf_range(-bend, bend)
	var steps: int = maxi(2, ceili(from.distance_to(to) * 1.25))
	var pts: Array[Vector2i] = []
	for i: int in range(steps + 1):
		var p: Vector2 = from.bezier_interpolate(ctrl1, ctrl2, to, float(i) / float(steps))
		var tile: Vector2i = Vector2i(p.round())
		if pts.is_empty() or pts[-1] != tile:
			pts.append(tile)
	return pts


## Pasillo recto en L o en línea, por tramos ortogonales.
func corridor(points: Array[Vector2i], half: int, val: int = PATH, margin: int = 0) -> void:
	for i: int in range(points.size() - 1):
		var a: Vector2i = points[i]
		var b: Vector2i = points[i + 1]
		var lo: Vector2i = Vector2i(mini(a.x, b.x), mini(a.y, b.y))
		var hi: Vector2i = Vector2i(maxi(a.x, b.x), maxi(a.y, b.y))
		if margin > 0:
			_fill_solid(Rect2i(lo - Vector2i.ONE * (half + margin), hi - lo + Vector2i.ONE * (2 * (half + margin) + 1)), FLOOR)
		_fill_keep_accent(Rect2i(lo - Vector2i.ONE * half, hi - lo + Vector2i.ONE * (2 * half + 1)), val)


func _fill_solid(r: Rect2i, val: int) -> void:
	for y: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			if not z.is_walkable(x, y):
				put(x, y, val)


func _fill_keep_accent(r: Rect2i, val: int) -> void:
	for y: int in range(r.position.y, r.end.y):
		for x: int in range(r.position.x, r.end.x):
			if z.get_tile(x, y) != ACCENT:
				put(x, y, val)


## Línea recta de runas sobre lo ya transitable; `every` > 1 deja huecos.
func rail(a: Vector2i, b: Vector2i, every: int = 1) -> void:
	var n: int = maxi(absi(b.x - a.x), absi(b.y - a.y))
	for i: int in range(n + 1):
		if i % every == 0:
			var p: Vector2i = Vector2i((Vector2(a).lerp(Vector2(b), float(i) / float(maxi(1, n)))).round())
			tint(p.x, p.y, ACCENT)


func runes(c: Vector2i, offsets: Array[Vector2i]) -> void:
	for o: Vector2i in offsets:
		tint(c.x + o.x, c.y + o.y, ACCENT)


## Mancha irregular de casillas sueltas dentro de un claro.
func speckle(c: Vector2i, radius: int, count: int, val: int = ACCENT) -> void:
	for _i: int in range(count):
		var x: int = c.x + rng.randi_range(-radius, radius)
		var y: int = c.y + rng.randi_range(-radius, radius)
		if z.get_tile(x, y) == FLOOR:
			tint(x, y, val)


# --- Contenido ----------------------------------------------------------------

func must_reach(t: Vector2i) -> void:
	if not _keys.has(t):
		_keys.append(t)


func spawn(tag: String, t: Vector2i) -> void:
	z.spawns[tag] = t
	must_reach(t)
	reserve(t, 1)


func waypoint(t: Vector2i) -> void:
	z.waypoint_tile = t
	must_reach(t)
	reserve(t, 1)


func boss(t: Vector2i, room: Rect2i) -> void:
	z.boss_spawn = t
	z.boss_room_rect = room
	must_reach(t)
	reserve(t, 3)


## Portal con su plazoleta, runas y marco de props.
func portal(t: Vector2i, target_zone: String, target_spawn: String, label: String, frame: Array[String], pave: bool = true) -> void:
	if pave:
		rect(Rect2i(t.x - 3, t.y - 2, 7, 5), PATH)
	runes(t, [Vector2i.ZERO, Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1)])
	z.portals.append({"tile": t, "target_zone": target_zone, "target_spawn": target_spawn, "label": label})
	must_reach(t)
	reserve(t, 1)
	prop(t + Vector2i(0, -2), frame[0])
	for s: int in [-1, 1]:
		prop(t + Vector2i(2 * s, -2), frame[1])
		prop(t + Vector2i(2 * s, 2), frame[2])


func pack(near: Vector2i, types: Array[String], champion: bool = false) -> void:
	var t: Vector2i = nearest_open(near)
	z.enemy_packs.append({"tile": t, "count": types.size(), "champion": champion, "enemy_types": types})
	must_reach(t)
	reserve(t, 1)


## Pack de composición aleatoria sacada de `pool`.
func wild_pack(near: Vector2i, pool: Array[String], champion: bool = false) -> void:
	var types: Array[String] = []
	for _i: int in range(rng.randi_range(3, 4) if champion else rng.randi_range(3, 5)):
		types.append(pool[rng.randi_range(0, pool.size() - 1)])
	pack(near, types, champion)


func chest(near: Vector2i) -> void:
	var t: Vector2i = nearest_open(near)
	if z.chests.has(t):
		return
	z.chests.append(t)
	must_reach(t)
	reserve(t, 1)


func hazard(near: Vector2i, kind: String) -> void:
	var t: Vector2i = near
	for d: Vector2i in [Vector2i.ZERO, Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		if not z.is_walkable(t.x + d.x, t.y + d.y) or _taken[(t.y + d.y) * z.width + t.x + d.x] != 0:
			return
	z.hazards.append({"tile": t, "kind": kind, "phase": rng.randf()})
	reserve(t, 2)


func nearest_open(t: Vector2i) -> Vector2i:
	for r: int in range(0, 12):
		for dy: int in range(-r, r + 1):
			for dx: int in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) == r and z.is_walkable(t.x + dx, t.y + dy) and _taken[(t.y + dy) * z.width + t.x + dx] == 0:
					return t + Vector2i(dx, dy)
	return t


# --- Props --------------------------------------------------------------------

func reserve(t: Vector2i, radius: int) -> void:
	for y: int in range(maxi(0, t.y - radius), mini(z.height, t.y + radius + 1)):
		for x: int in range(maxi(0, t.x - radius), mini(z.width, t.x + radius + 1)):
			_taken[y * z.width + x] = 1


## Coloca un prop si hay sitio. `on_gap` es para los que flotan en el agua.
func prop(t: Vector2i, prop_id: String, gap: int = 1, on_gap: bool = false) -> bool:
	var decal: bool = prop_id.begins_with("decal_")
	if not z.is_in_bounds(t.x, t.y) or (not decal and _taken[t.y * z.width + t.x] != 0):
		return false
	if on_gap != (z.get_tile(t.x, t.y) == GAP) or (not on_gap and not z.is_walkable(t.x, t.y)):
		return false
	z.props.append({"tile": t, "prop_id": prop_id})
	if not decal:
		reserve(t, gap)
	return true


## El mismo prop en las cuatro esquinas de un rectángulo centrado.
func corners(c: Vector2i, dx: int, dy: int, prop_id: String) -> void:
	for d: Vector2i in DIAGONALS:
		prop(c + Vector2i(d.x * dx, d.y * dy), prop_id)


func prop_ring(c: Vector2i, radius: float, count: int, prop_id: String, phase: float = 0.0) -> void:
	for i: int in range(count):
		var ang: float = phase + TAU * float(i) / float(count)
		prop(c + Vector2i(roundi(cos(ang) * radius), roundi(sin(ang) * radius)), prop_id)


## Vegetación o ruinas sueltas. `pick` recibe la casilla y devuelve el id ("" = nada).
func scatter(chance: float, gap: int, pick: Callable, on_tile: int = FLOOR) -> void:
	for y: int in range(EDGE, z.height - EDGE):
		for x: int in range(EDGE, z.width - EDGE):
			if z.tiles[y * z.width + x] != on_tile or rng.randf() > chance:
				continue
			var id: String = str(pick.call(Vector2i(x, y)))
			if id != "":
				prop(Vector2i(x, y), id, gap, on_tile == GAP)


# --- Cierre -------------------------------------------------------------------

## Une a la red lo que haya quedado suelto y tapia los huecos inalcanzables.
func seal(start: Vector2i, bridge: int = PATH, plug: int = WALL) -> void:
	var seen: PackedByteArray = ZoneGenerator.flood(z, start)
	for t: Vector2i in _keys:
		if seen[t.y * z.width + t.x] != 0:
			continue
		var p: Vector2i = t
		while p != start and seen[p.y * z.width + p.x] == 0:
			for o: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
				if not z.is_walkable(p.x + o.x, p.y + o.y):
					put(p.x + o.x, p.y + o.y, bridge)
			var d: Vector2i = start - p
			if absi(d.x) > absi(d.y):
				p.x += signi(d.x)
			else:
				p.y += signi(d.y)
		seen = ZoneGenerator.flood(z, start)
	for i: int in range(z.tiles.size()):
		if seen[i] == 0 and (z.tiles[i] == FLOOR or z.tiles[i] == PATH or z.tiles[i] == ACCENT):
			z.tiles[i] = plug
