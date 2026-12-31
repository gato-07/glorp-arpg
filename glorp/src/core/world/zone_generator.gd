class_name ZoneGenerator
extends RefCounted
## Entrada única para crear zonas. El lobby se traza aquí; las de combate, en src/core/world/zones/.


## `seed_value` decide el trazado; `roll`, lo que cambia en cada expedición (0 = tal como se trazó).
static func generate_zone(zone_id: String, seed_value: int = 1337, roll: int = 0) -> ZoneData:
	var zone: ZoneData = _trace(zone_id, seed_value)
	ZoneLinks.apply(zone)
	ZoneRestock.apply(zone, roll)
	PoiPlacer.place(zone, roll)
	return zone


static func _trace(zone_id: String, seed_value: int) -> ZoneData:
	match zone_id:
		"overworld":
			return ZoneOverworld.build(seed_value)
		"ashen_foundry":
			return ZoneFoundry.build(seed_value)
		"crystal_glacier":
			return ZoneGlacier.build(seed_value)
		"volt_marsh":
			return ZoneMarsh.build(seed_value)
		"bone_clockwork":
			return ZoneClockwork.build(seed_value)
		"dungeon_boss":
			return ZoneDungeon.build(seed_value)
		"ashfrost_pass":
			return ZoneAshfrost.build(seed_value)
		"drowned_rails":
			return ZoneRails.build(seed_value)
		"glass_dunes":
			return ZoneDunes.build(seed_value)
		"amber_hive":
			return ZoneHive.build(seed_value)
		"endless_archive":
			return ZoneArchive.build(seed_value)
	if ZoneRegistry.is_cave(zone_id):
		return ZoneCave.build(zone_id, seed_value)
	return _generate_hub(seed_value)


## Marca con 1 todo lo que se alcanza andando desde `from`.
static func flood(zone: ZoneData, from: Vector2i) -> PackedByteArray:
	var seen: PackedByteArray = PackedByteArray()
	seen.resize(zone.width * zone.height)
	if not zone.is_walkable(from.x, from.y):
		return seen
	var w: int = zone.width
	var tiles: PackedInt32Array = zone.tiles
	var queue: PackedInt32Array = PackedInt32Array([from.y * w + from.x])
	seen[queue[0]] = 1
	var head: int = 0
	# Las cuatro direcciones como saltos de índice: el borde del mapa nunca es transitable
	var steps: PackedInt32Array = PackedInt32Array([1, -1, w, -w])
	while head < queue.size():
		var cur: int = queue[head]
		head += 1
		for d: int in steps:
			var n: int = cur + d
			if n < 0 or n >= tiles.size() or seen[n] != 0:
				continue
			var t: int = tiles[n]
			if t == ZoneData.TileType.FLOOR or t == ZoneData.TileType.PATH or t == ZoneData.TileType.ACCENT:
				seen[n] = 1
				queue.append(n)
	return seen


static func is_reachable(zone: ZoneData, from_tile: Vector2i, to_tile: Vector2i) -> bool:
	if zone == null or not zone.is_walkable(from_tile.x, from_tile.y) or not zone.is_walkable(to_tile.x, to_tile.y):
		return false
	return flood(zone, from_tile)[to_tile.y * zone.width + to_tile.x] != 0


static func _generate_hub(seed_value: int) -> ZoneData:
	var zone: ZoneData = ZoneData.new()
	zone.id = "hub"
	zone.display_name = "Bastión de Petrichor"
	zone.subtitle = "Planeta Tierra, año 2711 · Zona Segura"
	zone.zone_type = GameEnums.ZoneType.HUB
	zone.boss_type = ""
	zone.zone_seed = seed_value
	zone.init_buffers(48, 32, ZoneData.TileType.WALL)

	# Plaza central octogonal, bazar al oeste, patio de armas al este y santuario al norte
	var plaza_center: Vector2i = Vector2i(23, 16)
	for dy: int in range(-8, 9):
		for dx: int in range(-8, 9):
			if absi(dx) + absi(dy) <= 12:
				zone.set_tile(plaza_center.x + dx, plaza_center.y + dy, ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(4, 9, 13, 14), ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(30, 9, 14, 14), ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(18, 3, 11, 7), ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(18, 23, 11, 6), ZoneData.TileType.FLOOR)

	# Rincón del códice: cámara tranquila al oeste del santuario
	_carve_rect(zone, Rect2i(8, 3, 9, 5), ZoneData.TileType.FLOOR)
	# Cámara cooperativa: simétrica al este del santuario, aislada del patio de armas
	_carve_rect(zone, Rect2i(30, 3, 9, 5), ZoneData.TileType.FLOOR)
	# Cocina de Moraga: al sur del bazar, con entrada desde el patio de llegada
	_carve_rect(zone, Rect2i(4, 24, 13, 6), ZoneData.TileType.FLOOR)
	# Sala de prácticas: al sur del patio de armas, simétrica a la cocina
	_carve_rect(zone, Rect2i(30, 24, 14, 6), ZoneData.TileType.FLOOR)

	# Esquinas achaflanadas de los dos patios y pilares que los separan de la plaza
	var piers: Array[Vector2i] = [
		Vector2i(4, 9), Vector2i(5, 9), Vector2i(4, 10), Vector2i(4, 22), Vector2i(5, 22), Vector2i(4, 21),
		Vector2i(43, 9), Vector2i(42, 9), Vector2i(43, 10), Vector2i(43, 22), Vector2i(42, 22), Vector2i(43, 21),
		Vector2i(16, 9), Vector2i(16, 10), Vector2i(16, 11), Vector2i(16, 12),
		Vector2i(16, 20), Vector2i(16, 21), Vector2i(16, 22),
		Vector2i(30, 9), Vector2i(30, 10), Vector2i(30, 11), Vector2i(30, 12),
		Vector2i(30, 20), Vector2i(30, 21), Vector2i(30, 22),
		Vector2i(18, 3), Vector2i(28, 3), Vector2i(18, 28), Vector2i(28, 28),
	]
	for pier: Vector2i in piers:
		zone.set_tile(pier.x, pier.y, ZoneData.TileType.WALL)

	# Calzadas
	_carve_rect(zone, Rect2i(22, 4, 3, 23), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(12, 15, 24, 3), ZoneData.TileType.PATH)
	for dy: int in range(-4, 5):
		for dx: int in range(-4, 5):
			if absi(dx) + absi(dy) <= 6:
				zone.set_tile(plaza_center.x + dx, plaza_center.y + dy, ZoneData.TileType.PATH)

	_carve_rect(zone, Rect2i(11, 6, 11, 2), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(25, 6, 11, 2), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(16, 25, 7, 2), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(24, 25, 9, 2), ZoneData.TileType.PATH)

	# Runas solo donde señalan algo: fuente, portal, punto de control y sala cooperativa
	var accent_tiles: Array[Vector2i] = [
		Vector2i(23, 14), Vector2i(21, 16), Vector2i(25, 16), Vector2i(23, 18),
		Vector2i(22, 6), Vector2i(24, 6),
		Vector2i(26, 21), Vector2i(28, 21), Vector2i(27, 20), Vector2i(27, 22),
		Vector2i(33, 5), Vector2i(37, 5),
	]

	var portal_tile: Vector2i = Vector2i(23, 5)
	zone.spawns["default"] = Vector2i(23, 23)
	zone.spawns["from_overworld"] = Vector2i(23, 8)
	zone.waypoint_tile = Vector2i(27, 21)
	zone.fountain_tile = plaza_center
	zone.dispenser_tile = Vector2i(14, 12)
	zone.merchant_tile = Vector2i(9, 15)
	zone.trainer_tile = Vector2i(37, 14)
	zone.codex_tile = Vector2i(11, 5)
	zone.room_tile = Vector2i(35, 5)
	zone.cook_tile = Vector2i(9, 26)
	zone.table_tile = Vector2i(13, 27)
	zone.juan_tile = Vector2i(21, 21)
	zone.stash_tile = Vector2i(28, 13) # al pie del farol, fuera de las calzadas
	# Uno solo para medir y una pareja para probar golpes de área; y los tres del patio
	zone.dummy_tiles = [Vector2i(36, 26), Vector2i(40, 26), Vector2i(42, 27), Vector2i(33, 15), Vector2i(41, 15), Vector2i(41, 19)]

	zone.portals.append({
		"tile": portal_tile,
		"target_zone": "overworld",
		"target_spawn": "from_hub",
		"label": "Páramo de Esporas",
	})

	var key_tiles: Array[Vector2i] = [
		zone.spawns["from_overworld"] as Vector2i,
		zone.waypoint_tile,
		zone.fountain_tile,
		zone.dispenser_tile,
		zone.merchant_tile,
		zone.trainer_tile,
		zone.codex_tile,
		zone.room_tile,
		zone.cook_tile,
		zone.table_tile,
		zone.juan_tile,
		zone.stash_tile,
		portal_tile,
	]
	var blocked: Array[Vector2i] = key_tiles.duplicate()
	blocked.append(zone.spawns["default"] as Vector2i)
	blocked.append_array(zone.dummy_tiles)
	for t: Vector2i in accent_tiles:
		if zone.is_walkable(t.x, t.y):
			zone.set_tile(t.x, t.y, ZoneData.TileType.ACCENT)

	# "solid" = tamaño en px del colisionador apoyado en la base del prop
	var hub_props: Array[Dictionary] = [
		# Santuario del portal
		{"tile": Vector2i(23, 4), "prop_id": "prop_arch"},
		{"tile": Vector2i(20, 5), "prop_id": "prop_brazier"},
		{"tile": Vector2i(26, 5), "prop_id": "prop_brazier"},
		{"tile": Vector2i(19, 4), "prop_id": "prop_pillar"},
		{"tile": Vector2i(27, 4), "prop_id": "prop_pillar"},
		{"tile": Vector2i(19, 8), "prop_id": "prop_crystal"},
		{"tile": Vector2i(27, 8), "prop_id": "prop_crystal"},
		# Rincón del códice
		{"tile": Vector2i(8, 4), "prop_id": "prop_lamp"},
		{"tile": Vector2i(14, 4), "prop_id": "prop_lamp"},
		{"tile": Vector2i(8, 7), "prop_id": "prop_pillar"},
		{"tile": Vector2i(16, 7), "prop_id": "prop_pillar"},
		# Cámara de la sala cooperativa
		{"tile": Vector2i(32, 4), "prop_id": "prop_brazier"},
		{"tile": Vector2i(38, 4), "prop_id": "prop_brazier"},
		{"tile": Vector2i(30, 4), "prop_id": "prop_pylon"},
		{"tile": Vector2i(30, 7), "prop_id": "prop_pillar"},
		{"tile": Vector2i(38, 7), "prop_id": "prop_pillar"},
		# Cocina de Moraga
		{"tile": Vector2i(7, 25), "prop_id": "prop_stove", "solid": Vector2(48.0, 12.0)},
		{"tile": Vector2i(4, 25), "prop_id": "prop_pantry", "solid": Vector2(34.0, 9.0)},
		{"tile": Vector2i(11, 24), "prop_id": "prop_kitchen_board"},
		{"tile": Vector2i(4, 28), "prop_id": "prop_barrel", "solid": Vector2(11.0, 8.0)},
		{"tile": Vector2i(6, 29), "prop_id": "prop_crates", "solid": Vector2(20.0, 10.0)},
		{"tile": Vector2i(15, 24), "prop_id": "prop_lamp"},
		# Plaza
		{"tile": Vector2i(19, 12), "prop_id": "prop_lamp"},
		{"tile": Vector2i(27, 12), "prop_id": "prop_lamp"},
		{"tile": Vector2i(19, 20), "prop_id": "prop_lamp"},
		{"tile": Vector2i(20, 20), "prop_id": "prop_folding_chair", "solid": Vector2(14.0, 6.0)},
		{"tile": Vector2i(18, 22), "prop_id": "prop_tree"},
		{"tile": Vector2i(28, 24), "prop_id": "prop_tree"},
		{"tile": Vector2i(18, 26), "prop_id": "prop_tree"},
		{"tile": Vector2i(27, 27), "prop_id": "prop_obelisk"},
		{"tile": Vector2i(20, 24), "prop_id": "prop_brazier"},
		{"tile": Vector2i(26, 24), "prop_id": "prop_brazier"},
		# Bazar del mercader
		{"tile": Vector2i(9, 16), "prop_id": "decal_rug"},
		{"tile": Vector2i(9, 13), "prop_id": "prop_stall", "solid": Vector2(54.0, 12.0)},
		{"tile": Vector2i(5, 12), "prop_id": "prop_crates", "solid": Vector2(20.0, 10.0)},
		{"tile": Vector2i(12, 11), "prop_id": "prop_barrel", "solid": Vector2(11.0, 8.0)},
		{"tile": Vector2i(13, 11), "prop_id": "prop_barrel", "solid": Vector2(11.0, 8.0)},
		{"tile": Vector2i(5, 19), "prop_id": "prop_barrel", "solid": Vector2(11.0, 8.0)},
		{"tile": Vector2i(6, 21), "prop_id": "prop_crates", "solid": Vector2(20.0, 10.0)},
		{"tile": Vector2i(13, 21), "prop_id": "prop_crates", "solid": Vector2(20.0, 10.0)},
		{"tile": Vector2i(6, 15), "prop_id": "prop_lamp"},
		{"tile": Vector2i(13, 18), "prop_id": "prop_lamp"},
		{"tile": Vector2i(6, 11), "prop_id": "prop_banner_bazaar"},
		# Patio de la maestra
		{"tile": Vector2i(37, 16), "prop_id": "decal_ring"},
		{"tile": Vector2i(37, 11), "prop_id": "prop_orrery", "solid": Vector2(24.0, 9.0)},
		{"tile": Vector2i(34, 11), "prop_id": "prop_banner_yard"},
		{"tile": Vector2i(40, 11), "prop_id": "prop_banner_yard"},
		{"tile": Vector2i(33, 21), "prop_id": "prop_weapon_rack", "solid": Vector2(28.0, 7.0)},
		{"tile": Vector2i(39, 21), "prop_id": "prop_anvil", "solid": Vector2(17.0, 7.0)},
		{"tile": Vector2i(32, 11), "prop_id": "prop_brazier"},
		{"tile": Vector2i(42, 12), "prop_id": "prop_brazier"},
		# Sala de prácticas
		{"tile": Vector2i(36, 27), "prop_id": "decal_ring"},
		{"tile": Vector2i(32, 24), "prop_id": "prop_weapon_rack", "solid": Vector2(28.0, 7.0)},
		{"tile": Vector2i(39, 24), "prop_id": "prop_weapon_rack", "solid": Vector2(28.0, 7.0)},
		{"tile": Vector2i(34, 24), "prop_id": "prop_banner_yard"},
		{"tile": Vector2i(37, 24), "prop_id": "prop_banner_yard"},
		{"tile": Vector2i(30, 24), "prop_id": "prop_brazier"},
		{"tile": Vector2i(43, 24), "prop_id": "prop_brazier"},
		{"tile": Vector2i(43, 29), "prop_id": "prop_crates", "solid": Vector2(20.0, 10.0)},
		{"tile": Vector2i(31, 29), "prop_id": "prop_barrel", "solid": Vector2(11.0, 8.0)},
	]
	for p: Dictionary in hub_props:
		if not zone.is_walkable((p["tile"] as Vector2i).x, (p["tile"] as Vector2i).y) or blocked.has(p["tile"]):
			continue
		zone.props.append(p)
	return _add_casino(zone)


## Casillas que ocupa el salón de juego por el oeste; el resto del Bastión se corre a la derecha.
const CASINO_WIDTH: int = 18


## Salón de juego de Bibb: al oeste del bazar, con un paso ancho enfrente de su puesto.
static func _add_casino(old: ZoneData) -> ZoneData:
	var by := Vector2i(CASINO_WIDTH, 0)
	var zone := old
	var tiles: PackedInt32Array = old.tiles.duplicate()
	var w: int = old.width
	zone.init_buffers(w + CASINO_WIDTH, old.height, ZoneData.TileType.WALL)
	for y: int in range(zone.height):
		for x: int in range(w):
			zone.set_tile(x + CASINO_WIDTH, y, tiles[y * w + x])
	for tag: String in zone.spawns:
		zone.spawns[tag] = (zone.spawns[tag] as Vector2i) + by
	for field: String in ["waypoint_tile", "fountain_tile", "dispenser_tile", "merchant_tile", "trainer_tile", "codex_tile", "room_tile", "cook_tile", "table_tile", "juan_tile", "stash_tile"]:
		zone.set(field, (zone.get(field) as Vector2i) + by)
	for i: int in range(zone.dummy_tiles.size()):
		zone.dummy_tiles[i] += by
	for p: Dictionary in zone.props + zone.portals:
		p["tile"] = (p["tile"] as Vector2i) + by

	zone.casino_rect = Rect2i(2, 9, 16, 14)
	_carve_rect(zone, zone.casino_rect, ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(18, 15, 13, 3), ZoneData.TileType.PATH)
	for t: Vector2i in [Vector2i(2, 9), Vector2i(17, 9), Vector2i(2, 22), Vector2i(17, 22)]:
		zone.set_tile(t.x, t.y, ZoneData.TileType.WALL)
	zone.slot_tile = Vector2i(5, 12)
	zone.blackjack_tile = Vector2i(13, 15)
	zone.roulette_tile = Vector2i(6, 19)
	zone.props.append_array([
		{"tile": Vector2i(9, 15), "prop_id": "decal_casino_rug"},
		{"tile": Vector2i(7, 9), "prop_id": "prop_casino_sign"},
		{"tile": Vector2i(3, 9), "prop_id": "prop_casino_drape"},
		{"tile": Vector2i(3, 11), "prop_id": "prop_casino_lamp"},
		{"tile": Vector2i(16, 11), "prop_id": "prop_casino_lamp"},
		{"tile": Vector2i(7, 12), "prop_id": "prop_casino_chips", "solid": Vector2(20.0, 8.0)},
		{"tile": Vector2i(13, 10), "prop_id": "prop_casino_bar", "solid": Vector2(68.0, 12.0)},
		{"tile": Vector2i(5, 13), "prop_id": "prop_casino_stool"},
		{"tile": Vector2i(3, 15), "prop_id": "prop_casino_cage", "solid": Vector2(24.0, 10.0)},
		{"tile": Vector2i(3, 22), "prop_id": "prop_casino_dice", "solid": Vector2(24.0, 8.0)},
		{"tile": Vector2i(10, 22), "prop_id": "prop_casino_lamp"},
		{"tile": Vector2i(16, 19), "prop_id": "prop_casino_rope"},
		{"tile": Vector2i(11, 17), "prop_id": "prop_casino_stool"},
		{"tile": Vector2i(15, 17), "prop_id": "prop_casino_stool"},
		{"tile": Vector2i(8, 21), "prop_id": "prop_casino_stool"},
		{"tile": Vector2i(15, 21), "prop_id": "prop_casino_chips", "solid": Vector2(20.0, 8.0)},
	] as Array[Dictionary])
	return zone


static func _carve_rect(zone: ZoneData, rect: Rect2i, tile_val: int) -> void:
	var min_x: int = maxi(1, rect.position.x)
	var min_y: int = maxi(1, rect.position.y)
	var max_x: int = mini(zone.width - 2, rect.end.x - 1)
	var max_y: int = mini(zone.height - 2, rect.end.y - 1)
	for y: int in range(min_y, max_y + 1):
		for x: int in range(min_x, max_x + 1):
			zone.set_tile(x, y, tile_val)
