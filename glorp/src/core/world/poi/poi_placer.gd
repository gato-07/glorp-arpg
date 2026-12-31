class_name PoiPlacer
extends RefCounted
## Reparte los lugares de interés por una zona ya trazada. No toca el mapa: solo elige casillas
## alcanzables, despejadas y lejos de lo importante. Misma semilla, mismos lugares.

const SALT: int = 0x7E11
const MIN_COUNT: int = 3
const MAX_COUNT: int = 5
## Las zonas de paso son más pequeñas; las cavernas no tienen lugares, tienen guardián.
const MID_MIN: int = 2
const MID_MAX: int = 4
const TRIES: int = 260
const NOOK_POOL: int = 24


static func place(zone: ZoneData, roll: int = 0) -> void:
	zone.pois.clear()
	var zone_kind: String = ZoneRegistry.kind_of(zone.id)
	if zone_kind != "main" and zone_kind != "mid":
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = zone.zone_seed ^ SALT ^ zone.id.hash() ^ (roll * 0x9E3779B1)
	var arrival: Vector2i = zone.spawns.get("default", Vector2i.ZERO) as Vector2i
	var seen: PackedByteArray = ZoneGenerator.flood(zone, arrival)
	var props: Dictionary = solid_props(zone)
	for kind: String in _draw_kinds(rng, rng.randi_range(MID_MIN, MID_MAX) if zone_kind == "mid" else rng.randi_range(MIN_COUNT, MAX_COUNT)):
		var tile: Vector2i = _find_tile(zone, rng, seen, props, kind)
		if tile.x < 0:
			continue
		var poi: Dictionary = {"kind": kind, "tile": tile, "variant": ""}
		if kind == "shrine":
			poi["variant"] = PoiCatalog.SHRINE_ORDER[rng.randi_range(0, PoiCatalog.SHRINE_ORDER.size() - 1)]
		zone.pois.append(poi)


static func solid_props(zone: ZoneData) -> Dictionary:
	var props: Dictionary = {}
	for p: Dictionary in zone.props:
		if not str(p["prop_id"]).begins_with("decal_"):
			props[p["tile"]] = true
	return props


## Tipos distintos entre sí, al azar según su peso.
static func _draw_kinds(rng: RandomNumberGenerator, count: int) -> Array[String]:
	var left: Array = PoiCatalog.KINDS.keys()
	var out: Array[String] = []
	while out.size() < count and not left.is_empty():
		var total: float = 0.0
		for k: String in left:
			total += float(PoiCatalog.KINDS[k]["weight"])
		var roll: float = rng.randf() * total
		var pick: String = left[-1]
		for k: String in left:
			roll -= float(PoiCatalog.KINDS[k]["weight"])
			if roll <= 0.0:
				pick = k
				break
		left.erase(pick)
		out.append(pick)
	return out


# Cada pasada afloja la separación: en los mapas estrechos vale más un lugar algo cerca que ninguno.
static func _find_tile(zone: ZoneData, rng: RandomNumberGenerator, seen: PackedByteArray, props: Dictionary, kind: String) -> Vector2i:
	var info: Dictionary = PoiCatalog.info(kind)
	var room: int = 44 if bool(info.get("space", false)) else 0
	for slack: float in [1.0, 0.75, 0.55, 0.4]:
		var best := Vector2i(-1, -1)
		var best_open: int = 999
		var options: int = 0
		for i: int in range(TRIES):
			var t := Vector2i(rng.randi_range(4, zone.width - 5), rng.randi_range(5, zone.height - 5))
			if seen[t.y * zone.width + t.x] == 0 or not fits(zone, t, props, slack):
				continue
			var open: int = _open_around(zone, t, 4)
			if open < int(room * slack):
				continue
			if not bool(info.get("hidden", false)):
				return t
			# El alijo va al rincón más cerrado de unos cuantos
			options += 1
			if open < best_open:
				best_open = open
				best = t
			if options >= NOOK_POOL:
				break
		if best.x >= 0:
			return best
	return Vector2i(-1, -1)


static func fits(zone: ZoneData, t: Vector2i, props: Dictionary, slack: float) -> bool:
	# Fuera de las calzadas al principio; pisable todo alrededor siempre
	if slack > 0.6 and zone.get_tile(t.x, t.y) != ZoneData.TileType.FLOOR:
		return false
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			if not zone.is_walkable(t.x + dx, t.y + dy) or props.has(t + Vector2i(dx, dy)):
				return false
	# Más lejos del jefe que BossEntity.ACTIVATE_RANGE: usar un lugar no lo despierta
	if zone.boss_room_rect.grow(2).has_point(t) or _near(t, zone.boss_spawn, 15.0) or _near(t, zone.guardian_tile, 15.0) or _near(t, zone.cave_tile, 7.0):
		return false
	for tag: String in zone.spawns:
		if _near(t, zone.spawns[tag] as Vector2i, 14.0 * slack):
			return false
	for p: Dictionary in zone.portals:
		if _near(t, p["tile"] as Vector2i, 6.0):
			return false
	if _near(t, zone.waypoint_tile, 6.0):
		return false
	for ch: Vector2i in zone.chests:
		if _near(t, ch, 5.0):
			return false
	for h: Dictionary in zone.hazards:
		if _near(t, h["tile"] as Vector2i, 4.0):
			return false
	for p: Dictionary in zone.pois:
		if _near(t, p["tile"] as Vector2i, 24.0 * slack):
			return false
	return true


static func _near(a: Vector2i, b: Vector2i, tiles: float) -> bool:
	return Vector2(a - b).length() < tiles


## Casillas pisables en un cuadrado de ese radio.
static func _open_around(zone: ZoneData, t: Vector2i, r: int) -> int:
	var n: int = 0
	for y: int in range(t.y - r, t.y + r + 1):
		for x: int in range(t.x - r, t.x + r + 1):
			n += 1 if zone.is_walkable(x, y) else 0
	return n
