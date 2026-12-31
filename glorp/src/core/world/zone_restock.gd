class_name ZoneRestock
extends RefCounted
## Lo que cambia de una expedición a otra sobre el mismo mapa: dónde están los cofres y qué grupo
## de enemigos ocupa cada sitio. Los lugares de interés los sortea PoiPlacer con la misma tirada.

const TRIES: int = 220


static func apply(zone: ZoneData, roll: int) -> void:
	if roll == 0 or ZoneRegistry.tier_of(zone.id) == 0:
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([zone.zone_seed, zone.id, roll, "restock"])
	_swap_packs(zone, rng)
	_move_chests(zone, rng)


# Los sitios son los del trazado (ya comprobados: lejos de las llegadas); cambia quién los ocupa.
static func _swap_packs(zone: ZoneData, rng: RandomNumberGenerator) -> void:
	for i: int in range(zone.enemy_packs.size() - 1, 0, -1):
		var j: int = rng.randi_range(0, i)
		var tile: Variant = zone.enemy_packs[i]["tile"]
		zone.enemy_packs[i]["tile"] = zone.enemy_packs[j]["tile"]
		zone.enemy_packs[j]["tile"] = tile


# Los de la sala del jefe se quedan: son su premio.
static func _move_chests(zone: ZoneData, rng: RandomNumberGenerator) -> void:
	var seen: PackedByteArray = ZoneGenerator.flood(zone, zone.spawns.get("default", Vector2i.ZERO) as Vector2i)
	var props: Dictionary = PoiPlacer.solid_props(zone)
	var old: Array[Vector2i] = zone.chests.duplicate()
	zone.chests.clear()
	for chest: Vector2i in old:
		if zone.boss_room_rect.grow(1).has_point(chest):
			zone.chests.append(chest)
	for chest: Vector2i in old:
		if zone.boss_room_rect.grow(1).has_point(chest):
			continue
		var tile: Vector2i = _spot(zone, rng, seen, props)
		if tile.x < 0:
			tile = chest
		if not zone.chests.has(tile):
			zone.chests.append(tile)


static func _spot(zone: ZoneData, rng: RandomNumberGenerator, seen: PackedByteArray, props: Dictionary) -> Vector2i:
	for slack: float in [0.8, 0.5]:
		for i: int in range(TRIES):
			var t := Vector2i(rng.randi_range(3, zone.width - 4), rng.randi_range(3, zone.height - 4))
			if seen[t.y * zone.width + t.x] != 0 and PoiPlacer.fits(zone, t, props, slack) and not _near_chest(zone, t, 16.0 * slack):
				return t
	return Vector2i(-1, -1)


static func _near_chest(zone: ZoneData, t: Vector2i, tiles: float) -> bool:
	return zone.chests.any(func(c: Vector2i) -> bool: return Vector2(c - t).length() < tiles)
