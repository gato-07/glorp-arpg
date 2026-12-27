class_name ZoneLinks
extends RefCounted
## Une una zona recién trazada con sus vecinas: cada portal lleva a la zona anterior o a la siguiente
## del registro, cada llegada "from_<zona>" existe y las principales tienen boca de caverna. Así el
## generador de una zona no necesita saber cuál es la vecina.

const SALT: int = 0x3CA7
## Casillas libres de enemigos alrededor de una llegada: su mayor alcance (170 px) y un respiro.
const CALM: float = 14.5


static func apply(zone: ZoneData) -> void:
	if ZoneRegistry.is_cave(zone.id):
		return
	_portals(zone)
	if ZoneRegistry.kind_of(zone.id) == "main":
		_cave_mouth(zone)
	else:
		var seen: PackedByteArray = ZoneGenerator.flood(zone, zone.spawns["default"] as Vector2i)
		for v: Variant in zone.spawns.values():
			_calm(zone, v as Vector2i, seen)


static func tag_from(zone_id: String) -> String:
	return "from_" + zone_id


static func _order(zone_id: String) -> int:
	var chain: Array[Dictionary] = ZoneRegistry.route()
	for i: int in range(chain.size()):
		if chain[i]["id"] == zone_id:
			return i
	return -1


static func _portals(zone: ZoneData) -> void:
	var kept: Array[Dictionary] = []
	for p: Dictionary in zone.portals:
		var step: int = 1 if _order(str(p["target_zone"])) > _order(zone.id) else -1
		var to: String = ZoneRegistry.neighbor(zone.id, step)
		if to == "":
			continue
		p["target_zone"] = to
		p["target_spawn"] = tag_from(zone.id)
		p["label"] = str(ZoneRegistry.get_zone(to)["name"])
		if not zone.spawns.has(tag_from(to)):
			zone.spawns[tag_from(to)] = _landing(zone, p["tile"] as Vector2i)
		kept.append(p)
	zone.portals = kept


## La llegada que el generador ya puso junto a ese portal o, si no hay, una casilla libre a su lado.
static func _landing(zone: ZoneData, gate: Vector2i) -> Vector2i:
	var best := Vector2i(-1, -1)
	for v: Variant in zone.spawns.values():
		var t: Vector2i = v as Vector2i
		if best.x < 0 or (t - gate).length_squared() < (best - gate).length_squared():
			best = t
	return best if best.x >= 0 and Vector2(best - gate).length() <= 14.0 else beside(zone, gate)


## Casilla pisable a dos o tres pasos, mejor por delante (al sur).
static func beside(zone: ZoneData, t: Vector2i) -> Vector2i:
	for r: int in [2, 3, 1]:
		for d: Vector2i in [Vector2i.DOWN, Vector2i(1, 1), Vector2i(-1, 1), Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP]:
			var p: Vector2i = t + d * r
			var clear: bool = zone.is_walkable(p.x, p.y)
			for k: int in range(1, r):
				clear = clear and zone.is_walkable(t.x + d.x * k, t.y + d.y * k)
			if clear:
				return p
	return t


# --- Boca de la caverna -----------------------------------------------------------------------

static func _cave_mouth(zone: ZoneData) -> void:
	var below: String = ZoneRegistry.below(zone.id)
	if below == "":
		return
	var home: Vector2i = zone.spawns["default"] as Vector2i
	var seen: PackedByteArray = ZoneGenerator.flood(zone, home)
	if zone.cave_tile.x < 0 or seen[zone.cave_tile.y * zone.width + zone.cave_tile.x] == 0:
		zone.cave_tile = _find_mouth(zone, home, seen)
	var at: Vector2i = zone.cave_tile
	# Nada estorba la boca ni el sitio donde se aparece al salir
	zone.props = zone.props.filter(func(p: Dictionary) -> bool:
		var d: Vector2i = (p["tile"] as Vector2i) - at
		return str(p["prop_id"]).begins_with("decal_") or absi(d.x) > 1 or d.y < -1 or d.y > 3)
	var exit: Vector2i = beside(zone, at)
	zone.spawns[tag_from(below)] = exit
	_calm(zone, exit, seen)


## Red de seguridad por si el generador no marcó la boca: un hueco despejado, lejos de la llegada y
## de todo lo importante, a ser posible con roca detrás.
static func _find_mouth(zone: ZoneData, home: Vector2i, seen: PackedByteArray) -> Vector2i:
	var rng := RandomNumberGenerator.new()
	rng.seed = zone.zone_seed ^ SALT
	for slack: float in [1.0, 0.7, 0.45, 0.2]:
		var best := Vector2i(-1, -1)
		var best_score: float = -INF
		for _i: int in range(500):
			var t := Vector2i(rng.randi_range(5, zone.width - 6), rng.randi_range(6, zone.height - 8))
			if seen[t.y * zone.width + t.x] == 0 or not _open(zone, t) or not _apart(zone, t, home, slack):
				continue
			var score: float = rng.randf() * 4.0 + (8.0 if zone.get_tile(t.x, t.y - 2) == ZoneData.TileType.WALL else 0.0)
			if score > best_score:
				best_score = score
				best = t
		if best.x >= 0:
			return best
	return beside(zone, home)


static func _open(zone: ZoneData, t: Vector2i) -> bool:
	for dy: int in range(-1, 4):
		for dx: int in range(-1, 2):
			if not zone.is_walkable(t.x + dx, t.y + dy):
				return false
	return true


static func _apart(zone: ZoneData, t: Vector2i, home: Vector2i, slack: float) -> bool:
	if zone.boss_room_rect.grow(3).has_point(t) or Vector2(t - home).length() < 45.0 * slack or Vector2(t - zone.waypoint_tile).length() < 9.0:
		return false
	for p: Dictionary in zone.portals:
		if Vector2(t - (p["tile"] as Vector2i)).length() < 14.0 * slack:
			return false
	for ch: Vector2i in zone.chests:
		if Vector2(t - ch).length() < 5.0:
			return false
	for h: Dictionary in zone.hazards:
		if Vector2(t - (h["tile"] as Vector2i)).length() < 5.0:
			return false
	for p: Dictionary in zone.enemy_packs:
		if Vector2(t - (p["tile"] as Vector2i)).length() < (CALM + 3.0) * slack:
			return false
	return true


## Aparta los grupos que verían llegar al jugador. Ninguno se pierde: se mudan a donde haya sitio.
static func _calm(zone: ZoneData, at: Vector2i, seen: PackedByteArray) -> void:
	for p: Dictionary in zone.enemy_packs:
		var t: Vector2i = p["tile"] as Vector2i
		if Vector2(t - at).length() >= CALM:
			continue
		var best: Vector2i = t
		var best_d: int = 1 << 30
		for y: int in range(maxi(3, t.y - 26), mini(zone.height - 3, t.y + 27)):
			for x: int in range(maxi(3, t.x - 26), mini(zone.width - 3, t.x + 27)):
				var n := Vector2i(x, y)
				var d: int = (n - t).length_squared()
				if d < best_d and seen[y * zone.width + x] != 0 and _quiet(zone, n, p):
					best = n
					best_d = d
		p["tile"] = best


static func _quiet(zone: ZoneData, n: Vector2i, own: Dictionary) -> bool:
	for v: Variant in zone.spawns.values():
		if Vector2(n - (v as Vector2i)).length() < CALM:
			return false
	for p: Dictionary in zone.enemy_packs:
		if not is_same(p, own) and Vector2(n - (p["tile"] as Vector2i)).length() < 4.0:
			return false
	return true
