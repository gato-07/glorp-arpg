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
	var w: int = z.width
	var tiles: PackedInt32Array = z.tiles
	var y0: int = maxi(EDGE, r.position.y)
	var y1: int = mini(z.height - EDGE, r.end.y)
	var x0: int = maxi(EDGE, r.position.x)
	var x1: int = mini(w - EDGE, r.end.x)
	for y: int in range(y0, y1):
		var row: int = y * w
		for x: int in range(x0, x1):
			tiles[row + x] = val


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
	var w: int = z.width
	var tiles: PackedInt32Array = z.tiles
	var lim: int = rx + ry - cut
	var y0: int = maxi(EDGE, c.y - ry)
	var y1: int = mini(z.height - EDGE - 1, c.y + ry)
	var x0: int = maxi(EDGE, c.x - rx)
	var x1: int = mini(w - EDGE - 1, c.x + rx)
	for y: int in range(y0, y1 + 1):
		var ady: int = absi(y - c.y)
		var row: int = y * w
		for x: int in range(x0, x1 + 1):
			if absi(x - c.x) + ady <= lim:
				tiles[row + x] = val


## Anillo o disco (r0 = 0) entre dos radios, en casillas.
func ring(c: Vector2i, r0: float, r1: float, val: int, only_walkable: bool = false) -> void:
	var n: int = ceili(r1)
	var r0_sq: float = r0 * r0
	var r1_sq: float = r1 * r1
	var w: int = z.width
	var h: int = z.height
	var tiles: PackedInt32Array = z.tiles
	var y0: int = maxi(EDGE, c.y - n)
	var y1: int = mini(h - EDGE - 1, c.y + n)
	var x0: int = maxi(EDGE, c.x - n)
	var x1: int = mini(w - EDGE - 1, c.x + n)
	for y: int in range(y0, y1 + 1):
		var dy: int = y - c.y
		var dy2: float = float(dy * dy)
		var row: int = y * w
		for x: int in range(x0, x1 + 1):
			var dx: int = x - c.x
			var d2: float = float(dx * dx) + dy2
			if d2 >= r0_sq and d2 <= r1_sq:
				var idx: int = row + x
				if only_walkable:
					var cur: int = tiles[idx]
					if cur == FLOOR or cur == PATH or cur == ACCENT:
						tiles[idx] = val
				else:
					tiles[idx] = val


## Claro de contorno irregular (evita atan2/sin en interior y exterior lejanos).
func clearing(c: Vector2i, rx: float, ry: float, val: int = FLOOR, rough: float = 0.13) -> void:
	var p1: float = rng.randf() * TAU
	var p2: float = rng.randf() * TAU
	var p3: float = rng.randf() * TAU
	var w: int = z.width
	var h: int = z.height
	var tiles: PackedInt32Array = z.tiles
	var inv_rx: float = 1.0 / rx
	var inv_ry: float = 1.0 / ry
	var min_r: float = maxf(0.0, 1.0 - rough * 2.2)
	var max_r: float = 1.0 + rough * 2.2
	var min_r2: float = min_r * min_r
	var max_r2: float = max_r * max_r
	var ry_i: int = ceili(ry * 1.4)
	var rx_i: int = ceili(rx * 1.4)
	var y0: int = maxi(EDGE, c.y - ry_i)
	var y1: int = mini(h - EDGE - 1, c.y + ry_i)
	var x0: int = maxi(EDGE, c.x - rx_i)
	var x1: int = mini(w - EDGE - 1, c.x + rx_i)
	for y: int in range(y0, y1 + 1):
		var v: float = float(y - c.y) * inv_ry
		var v2: float = v * v
		var row: int = y * w
		for x: int in range(x0, x1 + 1):
			var u: float = float(x - c.x) * inv_rx
			var r2: float = u * u + v2
			if r2 > max_r2:
				continue
			if r2 <= min_r2:
				tiles[row + x] = val
				continue
			var ang: float = atan2(v, u)
			var limit: float = 1.0 + rough * (sin(ang * 2.0 + p1) + 0.7 * sin(ang * 3.0 + p2) + 0.5 * sin(ang * 5.0 + p3))
			if r2 <= limit * limit:
				tiles[row + x] = val


## Campo abierto continuo con bordes orgánicos suaves (precalcula perfiles en O(W+H)).
func organic_field(margin_x: float, margin_y: float, val: int = FLOOR, amp: float = 3.2) -> void:
	var px1: float = rng.randf() * TAU
	var px2: float = rng.randf() * TAU
	var py1: float = rng.randf() * TAU
	var py2: float = rng.randf() * TAU
	var w: int = z.width
	var h: int = z.height
	var tiles: PackedInt32Array = z.tiles
	var top_i: PackedInt32Array = PackedInt32Array()
	var bot_i: PackedInt32Array = PackedInt32Array()
	top_i.resize(w)
	bot_i.resize(w)
	for x: int in range(EDGE, w - EDGE):
		var fx: float = float(x)
		top_i[x] = maxi(EDGE, ceili(margin_y + amp * (0.65 * sin(fx * 0.07 + py1) + 0.35 * sin(fx * 0.15 + py2))))
		bot_i[x] = mini(h - EDGE - 1, floori(float(h) - margin_y - amp * (0.65 * sin(fx * 0.07 + py2) + 0.35 * sin(fx * 0.14 + py1))))
	for y: int in range(EDGE, h - EDGE):
		var fy: float = float(y)
		var left_i: int = maxi(EDGE, ceili(margin_x + amp * (0.65 * sin(fy * 0.08 + px1) + 0.35 * sin(fy * 0.17 + px2))))
		var right_i: int = mini(w - EDGE - 1, floori(float(w) - margin_x - amp * (0.65 * sin(fy * 0.08 + px2) + 0.35 * sin(fy * 0.16 + px1))))
		var row: int = y * w
		for x: int in range(left_i, right_i + 1):
			if y >= top_i[x] and y <= bot_i[x]:
				tiles[row + x] = val


## Coloca un obstáculo orgánico (roca, laguna, bosque) solo si respeta la distancia a los puntos clave.
func obstacle(c: Vector2i, rx: float, ry: float, val: int, avoid: Array[Vector2i], clearance: float, rough: float = 0.13) -> bool:
	var pad: float = clearance + maxf(rx, ry) * (1.0 + rough * 1.6)
	var pad_sq: float = pad * pad
	for a: Vector2i in avoid:
		if Vector2(c - a).length_squared() < pad_sq:
			return false
	clearing(c, rx, ry, val, rough)
	return true


## Recinto de ruinas abiertas: muros rotos con brechas anchas para rodear y cruzar sin atascarse.
func ruin_compound(c: Vector2i, rx: int, ry: int, gap_half: int = 4) -> void:
	for s: int in [-1, 1]:
		# Muros norte y sur con brecha central amplia
		rect(Rect2i(c.x - rx, c.y + s * ry - (1 if s > 0 else 0), rx - gap_half, 2), WALL)
		rect(Rect2i(c.x + gap_half + 1, c.y + s * ry - (1 if s > 0 else 0), rx - gap_half, 2), WALL)
		# Muros oeste y este con brecha central amplia
		rect(Rect2i(c.x + s * rx - (1 if s > 0 else 0), c.y - ry, 2, ry - gap_half), WALL)
		rect(Rect2i(c.x + s * rx - (1 if s > 0 else 0), c.y + gap_half + 1, 2, ry - gap_half), WALL)
	# Interior empedrado suave
	rect(Rect2i(c.x - rx + 3, c.y - ry + 3, (rx - 3) * 2 + 1, (ry - 3) * 2 + 1), FLOOR)


## Camino ancho: abre una franja transitable de radio `clear_half` y pinta la calzada en el centro.
func wide_trail(a: Vector2i, b: Vector2i, path_half: int, clear_half: int, bend: float = 0.15) -> void:
	var pts: Array[Vector2i] = curve(a, b, bend)
	var n: int = pts.size()
	var step: int = 2 if clear_half >= 3 else 1
	for i: int in range(0, n, step):
		brush(pts[i], clear_half, FLOOR, true)
	if n > 0 and (n - 1) % step != 0:
		brush(pts[n - 1], clear_half, FLOOR, true)
	var pstep: int = 2 if path_half >= 2 else 1
	for i: int in range(0, n, pstep):
		brush(pts[i], path_half, PATH)
	if n > 0 and (n - 1) % pstep != 0:
		brush(pts[n - 1], path_half, PATH)


## Franja abierta sin pintar calzada: garantiza paso ancho por campo abierto sin llenar el mapa de caminos.
func open_lane(a: Vector2i, b: Vector2i, clear_half: int, bend: float = 0.16) -> void:
	var pts: Array[Vector2i] = curve(a, b, bend)
	var n: int = pts.size()
	var step: int = 2 if clear_half >= 3 else 1
	for i: int in range(0, n, step):
		brush(pts[i], clear_half, FLOOR, true)
	if n > 0 and (n - 1) % step != 0:
		brush(pts[n - 1], clear_half, FLOOR, true)


## Elimina motas aisladas de muro o foso para suavizar bordes y reducir rectángulos de colisión.
func smooth_specks() -> void:
	var w: int = z.width
	var h: int = z.height
	var tiles: PackedInt32Array = z.tiles
	var flip: PackedInt32Array = PackedInt32Array()
	for y: int in range(EDGE + 1, h - EDGE - 1):
		var row: int = y * w
		for x: int in range(EDGE + 1, w - EDGE - 1):
			var idx: int = row + x
			var t: int = tiles[idx]
			if t == WALL or t == GAP:
				var walk_n: int = 0
				var l: int = tiles[idx - 1]
				var r: int = tiles[idx + 1]
				var u: int = tiles[idx - w]
				var d: int = tiles[idx + w]
				if l == FLOOR or l == PATH or l == ACCENT: walk_n += 1
				if r == FLOOR or r == PATH or r == ACCENT: walk_n += 1
				if u == FLOOR or u == PATH or u == ACCENT: walk_n += 1
				if d == FLOOR or d == PATH or d == ACCENT: walk_n += 1
				if walk_n >= 3:
					flip.append(idx)
	for idx: int in flip:
		tiles[idx] = FLOOR


func brush(c: Vector2i, half: int, val: int, only_solid: bool = false) -> void:
	var w: int = z.width
	var h: int = z.height
	var tiles: PackedInt32Array = z.tiles
	var cut: int = half * 2 - 1
	var y0: int = maxi(EDGE, c.y - half)
	var y1: int = mini(h - EDGE - 1, c.y + half)
	var x0: int = maxi(EDGE, c.x - half)
	var x1: int = mini(w - EDGE - 1, c.x + half)
	for y: int in range(y0, y1 + 1):
		var ady: int = absi(y - c.y)
		var row: int = y * w
		for x: int in range(x0, x1 + 1):
			if half > 1 and absi(x - c.x) + ady > cut:
				continue
			var idx: int = row + x
			var cur: int = tiles[idx]
			if cur == ACCENT or (only_solid and (cur == FLOOR or cur == PATH)):
				continue
			tiles[idx] = val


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
	var w: int = z.width
	var tiles: PackedInt32Array = z.tiles
	var y0: int = maxi(EDGE, r.position.y)
	var y1: int = mini(z.height - EDGE, r.end.y)
	var x0: int = maxi(EDGE, r.position.x)
	var x1: int = mini(w - EDGE, r.end.x)
	for y: int in range(y0, y1):
		var row: int = y * w
		for x: int in range(x0, x1):
			var cur: int = tiles[row + x]
			if cur != FLOOR and cur != PATH and cur != ACCENT:
				tiles[row + x] = val


func _fill_keep_accent(r: Rect2i, val: int) -> void:
	var w: int = z.width
	var tiles: PackedInt32Array = z.tiles
	var y0: int = maxi(EDGE, r.position.y)
	var y1: int = mini(z.height - EDGE, r.end.y)
	var x0: int = maxi(EDGE, r.position.x)
	var x1: int = mini(w - EDGE, r.end.x)
	for y: int in range(y0, y1):
		var row: int = y * w
		for x: int in range(x0, x1):
			if tiles[row + x] != ACCENT:
				tiles[row + x] = val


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


## Boca de caverna: alcanzable y con sitio delante para llegar andando.
func cave(tile: Vector2i) -> void:
	clearing(tile, 4.0, 3.5)
	z.cave_tile = tile
	must_reach(tile)
	reserve(tile, 2)


## Emplazamiento de caverna: claro amplio, señalización en el suelo y marco de props sin cerrar el paso.
func cave_site(tile: Vector2i, frame: Array[String]) -> void:
	clearing(tile, 6.5, 5.5, FLOOR, 0.10)
	ring(tile, 0.0, 3.2, PATH, true)
	cave(tile)
	runes(tile, [Vector2i(-2, 2), Vector2i(2, 2), Vector2i(-3, 0), Vector2i(3, 0)])
	prop(tile + Vector2i(0, -3), frame[0])
	for s: int in [-1, 1]:
		prop(tile + Vector2i(3 * s, -2), frame[1])
		prop(tile + Vector2i(4 * s, 2), frame[2])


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


## Comprueba que la casilla está lejos de todas las llegadas (incluida la boca de caverna) y fuera de la arena del jefe.
func safe_distance(t: Vector2i, min_tiles: float = 14.5) -> bool:
	if z.boss_room_rect.has_area() and z.boss_room_rect.grow(1).has_point(t):
		return false
	var min_sq: float = min_tiles * min_tiles
	if z.cave_tile.x >= 0 and Vector2(t - z.cave_tile).length_squared() < min_sq:
		return false
	for v: Variant in z.spawns.values():
		if Vector2(t - (v as Vector2i)).length_squared() < min_sq:
			return false
	return true


## Coloca un pack garantizando llegada segura y hueco libre.
func safe_pack(near: Vector2i, types: Array[String], champion: bool = false, min_tiles: float = 14.5) -> bool:
	var t: Vector2i = nearest_safe(near, min_tiles)
	if t.x < 0:
		return false
	z.enemy_packs.append({"tile": t, "count": types.size(), "champion": champion, "enemy_types": types})
	must_reach(t)
	reserve(t, 1)
	return true


func safe_wild_pack(near: Vector2i, pool: Array[String], champion: bool = false, min_tiles: float = 14.5) -> bool:
	var types: Array[String] = []
	for _i: int in range(rng.randi_range(3, 4) if champion else rng.randi_range(3, 5)):
		types.append(pool[rng.randi_range(0, pool.size() - 1)])
	return safe_pack(near, types, champion, min_tiles)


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


## Peligro de suelo solo en zona ancha (5x5 pisable alrededor) y lejos de llegadas, jefe y boca.
func safe_hazard(near: Vector2i, kind: String, min_tiles: float = 14.5) -> bool:
	var t: Vector2i = near
	if not safe_distance(t, min_tiles):
		return false
	if z.waypoint_tile.x >= 0 and Vector2(t - z.waypoint_tile).length() < 6.0:
		return false
	if z.cave_tile.x >= 0 and Vector2(t - z.cave_tile).length() < 6.0:
		return false
	for ch: Vector2i in z.chests:
		if Vector2(t - ch).length() < 4.5:
			return false
	for dy: int in range(-2, 3):
		for dx: int in range(-2, 3):
			if not z.is_walkable(t.x + dx, t.y + dy):
				return false
			if absi(dx) <= 1 and absi(dy) <= 1 and _taken[(t.y + dy) * z.width + t.x + dx] != 0:
				return false
	z.hazards.append({"tile": t, "kind": kind, "phase": rng.randf()})
	reserve(t, 2)
	return true


func nearest_open(t: Vector2i) -> Vector2i:
	for r: int in range(0, 12):
		for dy: int in range(-r, r + 1):
			for dx: int in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) == r and z.is_walkable(t.x + dx, t.y + dy) and _taken[(t.y + dy) * z.width + t.x + dx] == 0:
					return t + Vector2i(dx, dy)
	return t


func nearest_safe(t: Vector2i, min_tiles: float = 14.5) -> Vector2i:
	for r: int in range(0, 20):
		for dy: int in range(-r, r + 1):
			for dx: int in range(-r, r + 1):
				if maxi(absi(dx), absi(dy)) != r:
					continue
				var c: Vector2i = t + Vector2i(dx, dy)
				if z.is_walkable(c.x, c.y) and _taken[c.y * z.width + c.x] == 0 and safe_distance(c, min_tiles):
					return c
	return Vector2i(-1, -1)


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
			brush(p, 2, bridge, true)
			var d: Vector2i = start - p
			if absi(d.x) > absi(d.y):
				p.x += signi(d.x)
			else:
				p.y += signi(d.y)
		seen = ZoneGenerator.flood(z, start)
	for i: int in range(z.tiles.size()):
		if seen[i] == 0 and (z.tiles[i] == FLOOR or z.tiles[i] == PATH or z.tiles[i] == ACCENT):
			z.tiles[i] = plug
