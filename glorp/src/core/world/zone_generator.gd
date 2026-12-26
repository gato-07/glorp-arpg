class_name ZoneGenerator
extends RefCounted

const ENEMY_POOL_EARLY: Array[String] = ["spore_crawler", "spore_crawler", "void_acolyte"]
const ENEMY_POOL_MIXED: Array[String] = ["spore_crawler", "void_acolyte", "coil_drone"]
const ENEMY_POOL_RUINS: Array[String] = ["void_acolyte", "coil_drone", "coil_drone"]


static func generate_zone(zone_id: String, seed_value: int = 1337) -> ZoneData:
	match zone_id:
		"hub":
			return _generate_hub(seed_value)
		"overworld":
			return _generate_overworld(seed_value)
		"ashen_foundry":
			return _generate_ashen_foundry(seed_value)
		"crystal_glacier":
			return _generate_crystal_glacier(seed_value)
		"dungeon_boss":
			return _generate_dungeon_boss(seed_value)
		_:
			return _generate_hub(seed_value)


static func is_reachable(zone: ZoneData, from_tile: Vector2i, to_tile: Vector2i) -> bool:
	if zone == null:
		return false
	if not zone.is_walkable(from_tile.x, from_tile.y):
		return false
	if not zone.is_walkable(to_tile.x, to_tile.y):
		return false
	if from_tile == to_tile:
		return true

	var visited: PackedByteArray = PackedByteArray()
	visited.resize(zone.width * zone.height)
	visited.fill(0)

	var queue: Array[Vector2i] = [from_tile]
	visited[from_tile.y * zone.width + from_tile.x] = 1
	var head: int = 0
	var dirs: Array[Vector2i] = [
		Vector2i(1, 0),
		Vector2i(-1, 0),
		Vector2i(0, 1),
		Vector2i(0, -1),
	]

	while head < queue.size():
		var cur: Vector2i = queue[head]
		head += 1
		for d: Vector2i in dirs:
			var nx: int = cur.x + d.x
			var ny: int = cur.y + d.y
			if not zone.is_walkable(nx, ny):
				continue
			var idx: int = ny * zone.width + nx
			if visited[idx] != 0:
				continue
			if nx == to_tile.x and ny == to_tile.y:
				return true
			visited[idx] = 1
			queue.append(Vector2i(nx, ny))

	return false


static func _generate_hub(seed_value: int) -> ZoneData:
	var zone: ZoneData = ZoneData.new()
	zone.id = "hub"
	zone.display_name = "Bastión de Petrichor"
	zone.subtitle = "Santuario de Aether · Zona Segura"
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

	# Runas solo donde señalan algo: fuente, portal y punto de control
	var accent_tiles: Array[Vector2i] = [
		Vector2i(23, 14), Vector2i(21, 16), Vector2i(25, 16), Vector2i(23, 18),
		Vector2i(22, 6), Vector2i(24, 6),
		Vector2i(26, 21), Vector2i(28, 21), Vector2i(27, 20), Vector2i(27, 22),
	]

	var portal_tile: Vector2i = Vector2i(23, 5)
	zone.spawns["default"] = Vector2i(23, 23)
	zone.spawns["from_overworld"] = Vector2i(23, 8)
	zone.waypoint_tile = Vector2i(27, 21)
	zone.fountain_tile = plaza_center
	zone.dispenser_tile = Vector2i(14, 12)
	zone.merchant_tile = Vector2i(9, 15)
	zone.trainer_tile = Vector2i(37, 14)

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
		portal_tile,
	]
	var blocked: Array[Vector2i] = key_tiles.duplicate()
	blocked.append(zone.spawns["default"] as Vector2i)
	_ensure_connected(zone, zone.spawns["default"] as Vector2i, key_tiles)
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
		# Plaza
		{"tile": Vector2i(19, 12), "prop_id": "prop_lamp"},
		{"tile": Vector2i(27, 12), "prop_id": "prop_lamp"},
		{"tile": Vector2i(19, 20), "prop_id": "prop_lamp"},
		{"tile": Vector2i(18, 22), "prop_id": "prop_tree"},
		{"tile": Vector2i(28, 24), "prop_id": "prop_tree"},
		{"tile": Vector2i(19, 26), "prop_id": "prop_tree"},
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
		{"tile": Vector2i(33, 15), "prop_id": "prop_dummy", "solid": Vector2(9.0, 6.0)},
		{"tile": Vector2i(41, 15), "prop_id": "prop_dummy", "solid": Vector2(9.0, 6.0)},
		{"tile": Vector2i(41, 19), "prop_id": "prop_dummy", "solid": Vector2(9.0, 6.0)},
		{"tile": Vector2i(33, 21), "prop_id": "prop_weapon_rack", "solid": Vector2(28.0, 7.0)},
		{"tile": Vector2i(39, 21), "prop_id": "prop_anvil", "solid": Vector2(17.0, 7.0)},
		{"tile": Vector2i(32, 11), "prop_id": "prop_brazier"},
		{"tile": Vector2i(42, 12), "prop_id": "prop_brazier"},
	]
	for p: Dictionary in hub_props:
		if not zone.is_walkable((p["tile"] as Vector2i).x, (p["tile"] as Vector2i).y) or blocked.has(p["tile"]):
			continue
		zone.props.append(p)
	return zone


static func _generate_overworld(seed_value: int) -> ZoneData:
	var zone: ZoneData = ZoneData.new()
	zone.id = "overworld"
	zone.display_name = "Páramo de Esporas"
	zone.subtitle = "Zona Salvaje · Nivel 1–4"
	zone.zone_type = GameEnums.ZoneType.OVERWORLD
	zone.boss_type = "boss_matriarch"
	zone.zone_seed = seed_value
	zone.init_buffers(66, 50, ZoneData.TileType.WALL)

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value ^ 0x5A17

	# 10 clearings: 0 = West Arrival, 3 = Central Ruined Sanctum Waypoint, 1..2 & 4..9 = Wild spore groves
	var base_centers: Array[Vector2i] = [
		Vector2i(9, 25),
		Vector2i(17, 10),
		Vector2i(17, 40),
		Vector2i(27, 25),
		Vector2i(28, 9),
		Vector2i(28, 41),
		Vector2i(39, 12),
		Vector2i(39, 38),
		Vector2i(49, 10),
		Vector2i(49, 40),
	]
	var room_centers: Array[Vector2i] = []

	for i: int in range(base_centers.size()):
		var bc: Vector2i = base_centers[i]
		var is_anchor: bool = (i == 0 or i == 3)
		var jx: int = 0 if is_anchor else rng.randi_range(-2, 2)
		var jy: int = 0 if is_anchor else rng.randi_range(-1, 1)
		var cx: int = clampi(bc.x + jx, 7, zone.width - 10)
		var cy: int = clampi(bc.y + jy, 7, zone.height - 8)
		var rx: int = 6 if is_anchor else rng.randi_range(5, 6)
		var ry: int = 5 if is_anchor else rng.randi_range(4, 5)
		var center: Vector2i = Vector2i(cx, cy)
		room_centers.append(center)
		_carve_organic_clearing(zone, center, rx, ry, rng, ZoneData.TileType.FLOOR)

	# Road pockets along the main west & east imperial roads
	var west_road_pocket: Vector2i = Vector2i(18, 25)
	var east_road_pocket: Vector2i = Vector2i(38, 25)
	_carve_organic_clearing(zone, west_road_pocket, 4, 4, rng, ZoneData.TileType.FLOOR)
	_carve_organic_clearing(zone, east_road_pocket, 4, 4, rng, ZoneData.TileType.FLOOR)

	# Eastern Boss Clearing: Nido de la Matriarca
	var boss_room: Rect2i = Rect2i(43, 17, 15, 17)
	zone.boss_room_rect = boss_room
	var boss_center: Vector2i = Vector2i(50, 25)
	zone.boss_spawn = Vector2i(52, 25)
	var spore_phase: float = rng.randf() * TAU
	for y: int in range(boss_room.position.y, boss_room.end.y):
		for x: int in range(boss_room.position.x, boss_room.end.x):
			var dx_f: float = float(x - boss_center.x) / 7.0
			var dy_f: float = float(y - boss_center.y) / 7.5
			var ang: float = atan2(dy_f, dx_f)
			var wobble: float = 0.08 * sin(ang * 5.0 + spore_phase)
			var r_sq: float = dx_f * dx_f + dy_f * dy_f
			if r_sq <= 0.42:
				zone.set_tile(x, y, ZoneData.TileType.PATH)
			elif r_sq <= 1.0 + wobble:
				zone.set_tile(x, y, ZoneData.TileType.FLOOR)

	# Connect clearings with winding cobblestone imperial roads forming loopable routes
	var edges: Array[Vector2i] = [
		Vector2i(0, 1),
		Vector2i(0, 2),
		Vector2i(0, 3),
		Vector2i(1, 3),
		Vector2i(1, 4),
		Vector2i(2, 3),
		Vector2i(2, 5),
		Vector2i(3, 4),
		Vector2i(3, 5),
		Vector2i(3, 6),
		Vector2i(3, 7),
		Vector2i(4, 6),
		Vector2i(5, 7),
		Vector2i(6, 8),
		Vector2i(7, 9),
	]
	for e: Vector2i in edges:
		_carve_winding_path(zone, room_centers[e.x], room_centers[e.y], rng, 1)

	# Connect central sanctum through east pocket into Nido de la Matriarca, plus north/south flanks
	_carve_winding_path(zone, room_centers[0], west_road_pocket, rng, 1)
	_carve_winding_path(zone, west_road_pocket, room_centers[3], rng, 1)
	_carve_winding_path(zone, room_centers[3], east_road_pocket, rng, 1)
	_carve_winding_path(zone, east_road_pocket, boss_center, rng, 1)
	_carve_winding_path(zone, room_centers[6], east_road_pocket, rng, 1)
	_carve_winding_path(zone, room_centers[7], east_road_pocket, rng, 1)
	_carve_winding_path(zone, room_centers[8], boss_center, rng, 1)
	_carve_winding_path(zone, room_centers[9], boss_center, rng, 1)

	# Key landmarks, spawns & portals
	var arrival: Vector2i = room_centers[0]
	var hub_portal_tile: Vector2i = Vector2i(arrival.x - 3, arrival.y)
	var sanctum_center: Vector2i = room_centers[3]
	var from_foundry_tile: Vector2i = Vector2i(58, 25)
	var foundry_portal_tile: Vector2i = Vector2i(61, 25)

	zone.spawns["default"] = arrival
	zone.spawns["from_hub"] = arrival
	zone.spawns["from_foundry"] = from_foundry_tile
	zone.waypoint_tile = sanctum_center

	# West Arrival Gate paving & runes
	_carve_rect(zone, Rect2i(hub_portal_tile.x - 2, hub_portal_tile.y - 2, 7, 5), ZoneData.TileType.PATH)
	var gate_runes: Array[Vector2i] = [
		Vector2i(0, 0), Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1),
	]
	for offset_v: Vector2i in gate_runes:
		zone.set_tile(
			hub_portal_tile.x + offset_v.x,
			hub_portal_tile.y + offset_v.y,
			ZoneData.TileType.ACCENT
		)

	# Central Ruined Gothic Sanctum Checkpoint (chamfered 7x7 stone plaza + glowing ACCENT diamond)
	_carve_rect(zone, Rect2i(sanctum_center.x - 3, sanctum_center.y - 3, 7, 7), ZoneData.TileType.PATH)
	zone.set_tile(sanctum_center.x - 3, sanctum_center.y - 3, ZoneData.TileType.FLOOR)
	zone.set_tile(sanctum_center.x + 3, sanctum_center.y - 3, ZoneData.TileType.FLOOR)
	zone.set_tile(sanctum_center.x - 3, sanctum_center.y + 3, ZoneData.TileType.FLOOR)
	zone.set_tile(sanctum_center.x + 3, sanctum_center.y + 3, ZoneData.TileType.FLOOR)
	for dy: int in range(-2, 3):
		for dx: int in range(-2, 3):
			var manh: int = absi(dx) + absi(dy)
			if manh == 0 or manh == 2 or (absi(dx) == 2 and absi(dy) == 2):
				zone.set_tile(sanctum_center.x + dx, sanctum_center.y + dy, ZoneData.TileType.ACCENT)
	zone.set_tile(sanctum_center.x, sanctum_center.y, ZoneData.TileType.ACCENT)

	# East Forja Cenicienta Threshold paving & rune circle (just east of boss clearing)
	_carve_rect(zone, Rect2i(56, 22, 8, 7), ZoneData.TileType.PATH)
	for offset_v: Vector2i in gate_runes:
		zone.set_tile(
			foundry_portal_tile.x + offset_v.x,
			foundry_portal_tile.y + offset_v.y,
			ZoneData.TileType.ACCENT
		)

	# Spore nest ACCENT rings & fungal petals framing Nido de la Matriarca
	for y: int in range(boss_room.position.y, boss_room.end.y):
		for x: int in range(boss_room.position.x, boss_room.end.x):
			if not zone.is_walkable(x, y):
				continue
			var dx: int = x - boss_center.x
			var dy: int = y - boss_center.y
			var dist_sq: int = dx * dx + dy * dy
			if (dist_sq >= 20 and dist_sq <= 28) or (dist_sq >= 2 and dist_sq <= 5):
				zone.set_tile(x, y, ZoneData.TileType.ACCENT)
	var nest_petals: Array[Vector2i] = [
		Vector2i(boss_center.x, boss_center.y - 6),
		Vector2i(boss_center.x, boss_center.y + 6),
		Vector2i(boss_center.x - 6, boss_center.y),
		Vector2i(boss_center.x + 6, boss_center.y),
		Vector2i(boss_center.x - 4, boss_center.y - 5),
		Vector2i(boss_center.x + 4, boss_center.y - 5),
		Vector2i(boss_center.x - 4, boss_center.y + 5),
		Vector2i(boss_center.x + 4, boss_center.y + 5),
	]
	for np: Vector2i in nest_petals:
		if zone.is_walkable(np.x, np.y):
			zone.set_tile(np.x, np.y, ZoneData.TileType.ACCENT)

	# Subtle fungal accent patches in exterior clearings
	var patch_rooms: Array[int] = [1, 2, 4, 5, 6, 7, 8, 9]
	for idx: int in patch_rooms:
		var c: Vector2i = room_centers[idx]
		var patch_count: int = rng.randi_range(3, 5)
		for _p: int in range(patch_count):
			var ax: int = c.x + rng.randi_range(-3, 3)
			var ay: int = c.y + rng.randi_range(-3, 3)
			if zone.get_tile(ax, ay) == ZoneData.TileType.FLOOR:
				zone.set_tile(ax, ay, ZoneData.TileType.ACCENT)

	zone.portals.append({
		"tile": hub_portal_tile,
		"target_zone": "hub",
		"target_spawn": "from_overworld",
		"label": "Bastión de Petrichor",
	})
	zone.portals.append({
		"tile": foundry_portal_tile,
		"target_zone": "ashen_foundry",
		"target_spawn": "from_overworld",
		"label": "Forja Cenicienta",
	})

	var key_targets: Array[Vector2i] = [
		hub_portal_tile,
		sanctum_center,
		from_foundry_tile,
		foundry_portal_tile,
		west_road_pocket,
		east_road_pocket,
		boss_center,
		zone.boss_spawn,
	]
	for rc: Vector2i in room_centers:
		key_targets.append(rc)

	# 10 enemy packs (3 champion packs)
	var pack_rooms: Array[int] = [1, 2, 4, 5, 6, 7, 8, 9]
	var champion_rooms: Array[int] = [5, 7, 9]
	for idx: int in pack_rooms:
		var c: Vector2i = room_centers[idx]
		var is_champ: bool = champion_rooms.has(idx)
		var pool: Array[String] = ENEMY_POOL_EARLY if idx <= 2 else (ENEMY_POOL_MIXED if idx <= 6 else ENEMY_POOL_RUINS)
		var types: Array[String] = []
		var count: int = rng.randi_range(3, 4) if is_champ else rng.randi_range(3, 5)
		for _k: int in range(count):
			types.append(pool[rng.randi_range(0, pool.size() - 1)])
		var pack_tile: Vector2i = _find_walkable_offset(zone, c, 0, 2, rng)
		zone.enemy_packs.append({
			"tile": pack_tile,
			"count": count,
			"champion": is_champ,
			"enemy_types": types,
		})
		key_targets.append(pack_tile)

	# 9th & 10th packs: West & East Imperial Road ambushes
	var west_pack_tile: Vector2i = _find_walkable_offset(zone, west_road_pocket, 0, 1, rng)
	var west_types: Array[String] = ["spore_crawler", "spore_crawler", "void_acolyte"]
	zone.enemy_packs.append({
		"tile": west_pack_tile,
		"count": west_types.size(),
		"champion": false,
		"enemy_types": west_types,
	})
	key_targets.append(west_pack_tile)

	var east_pack_tile: Vector2i = _find_walkable_offset(zone, east_road_pocket, 0, 1, rng)
	var east_types: Array[String] = ["void_acolyte", "coil_drone", "coil_drone", "spore_crawler"]
	zone.enemy_packs.append({
		"tile": east_pack_tile,
		"count": east_types.size(),
		"champion": false,
		"enemy_types": east_types,
	})
	key_targets.append(east_pack_tile)

	# 3 loot chests in outer clearings
	var chest_rooms: Array[int] = [2, 4, 9]
	for cidx: int in chest_rooms:
		var rc: Vector2i = room_centers[cidx]
		var offset_dir: int = -1 if cidx == 4 else 1
		var candidate: Vector2i = Vector2i(rc.x + rng.randi_range(-2, 2), rc.y + offset_dir * 3)
		var chest_tile: Vector2i = _find_walkable_offset(zone, candidate, 0, 2, rng)
		if chest_tile != zone.waypoint_tile and not zone.chests.has(chest_tile):
			zone.chests.append(chest_tile)
			key_targets.append(chest_tile)

	_ensure_connected(zone, arrival, key_targets)

	var blocked: Array[Vector2i] = [
		arrival,
		from_foundry_tile,
		zone.waypoint_tile,
		hub_portal_tile,
		foundry_portal_tile,
		boss_center,
		zone.boss_spawn,
	]
	for ch: Vector2i in zone.chests:
		blocked.append(ch)
	for pk: Dictionary in zone.enemy_packs:
		blocked.append(pk["tile"] as Vector2i)

	var placed_props: Array[Vector2i] = []
	var landmark_props: Array[Dictionary] = [
		# West arrival gate
		{"tile": Vector2i(hub_portal_tile.x, hub_portal_tile.y - 2), "prop_id": "prop_arch"},
		{"tile": Vector2i(hub_portal_tile.x - 2, hub_portal_tile.y - 2), "prop_id": "prop_brazier"},
		{"tile": Vector2i(hub_portal_tile.x + 2, hub_portal_tile.y - 2), "prop_id": "prop_brazier"},
		{"tile": Vector2i(hub_portal_tile.x - 2, hub_portal_tile.y + 2), "prop_id": "prop_pylon"},
		{"tile": Vector2i(hub_portal_tile.x + 2, hub_portal_tile.y + 2), "prop_id": "prop_pylon"},
		# Central ruined gothic sanctum checkpoint
		{"tile": Vector2i(sanctum_center.x, sanctum_center.y - 2), "prop_id": "prop_arch"},
		{"tile": Vector2i(sanctum_center.x - 2, sanctum_center.y - 2), "prop_id": "prop_brazier"},
		{"tile": Vector2i(sanctum_center.x + 2, sanctum_center.y - 2), "prop_id": "prop_brazier"},
		{"tile": Vector2i(sanctum_center.x - 2, sanctum_center.y + 2), "prop_id": "prop_pylon"},
		{"tile": Vector2i(sanctum_center.x + 2, sanctum_center.y + 2), "prop_id": "prop_pylon"},
		# Nido de la Matriarca framing braziers, crystals & shrine arch
		{"tile": Vector2i(boss_center.x, boss_center.y - 7), "prop_id": "prop_arch"},
		{"tile": Vector2i(boss_center.x - 5, boss_center.y - 4), "prop_id": "prop_brazier"},
		{"tile": Vector2i(boss_center.x + 5, boss_center.y - 4), "prop_id": "prop_brazier"},
		{"tile": Vector2i(boss_center.x - 5, boss_center.y + 4), "prop_id": "prop_brazier"},
		{"tile": Vector2i(boss_center.x + 5, boss_center.y + 4), "prop_id": "prop_brazier"},
		{"tile": Vector2i(boss_center.x - 3, boss_center.y - 6), "prop_id": "prop_brazier"},
		{"tile": Vector2i(boss_center.x + 3, boss_center.y - 6), "prop_id": "prop_brazier"},
		{"tile": Vector2i(boss_center.x - 3, boss_center.y + 6), "prop_id": "prop_brazier"},
		{"tile": Vector2i(boss_center.x + 3, boss_center.y + 6), "prop_id": "prop_brazier"},
		{"tile": Vector2i(boss_center.x + 6, boss_center.y - 2), "prop_id": "prop_crystal"},
		{"tile": Vector2i(boss_center.x + 6, boss_center.y + 2), "prop_id": "prop_crystal"},
		{"tile": Vector2i(boss_center.x - 6, boss_center.y - 2), "prop_id": "prop_crystal"},
		{"tile": Vector2i(boss_center.x - 6, boss_center.y + 2), "prop_id": "prop_crystal"},
		# East Forja Cenicienta threshold portal
		{"tile": Vector2i(foundry_portal_tile.x, foundry_portal_tile.y - 2), "prop_id": "prop_arch"},
		{"tile": Vector2i(foundry_portal_tile.x - 2, foundry_portal_tile.y - 2), "prop_id": "prop_brazier"},
		{"tile": Vector2i(foundry_portal_tile.x + 2, foundry_portal_tile.y - 2), "prop_id": "prop_brazier"},
		{"tile": Vector2i(foundry_portal_tile.x - 2, foundry_portal_tile.y + 2), "prop_id": "prop_pylon"},
		{"tile": Vector2i(foundry_portal_tile.x + 2, foundry_portal_tile.y + 2), "prop_id": "prop_pylon"},
	]
	for lp: Dictionary in landmark_props:
		_add_prop_if_open(zone, lp["tile"] as Vector2i, str(lp["prop_id"]), blocked, placed_props)

	# Curated ruined arches in two scenic clearings
	var arch_candidates: Array[Vector2i] = [
		Vector2i(room_centers[1].x, room_centers[1].y - 3),
		Vector2i(room_centers[5].x, room_centers[5].y + 3),
	]
	for cand: Vector2i in arch_candidates:
		if zone.is_walkable(cand.x, cand.y) and not _is_near_any(cand, blocked, 2) and not _is_near_any(cand, placed_props, 3):
			zone.props.append({"tile": cand, "prop_id": "prop_arch"})
			placed_props.append(cand)

	# Organic wild flora, crystals, obelisks, pillars & ruin braziers (kept clear of boss nest core)
	var wild_pool: Array[String] = [
		"prop_tree", "prop_tree", "prop_tree", "prop_tree",
		"prop_crystal", "prop_crystal",
		"prop_obelisk", "prop_obelisk",
		"prop_pillar",
	]
	var extra_braziers: int = 0
	for y: int in range(3, zone.height - 3):
		for x: int in range(3, zone.width - 3):
			if zone.get_tile(x, y) != ZoneData.TileType.FLOOR:
				continue
			if rng.randf() > 0.16:
				continue
			var tile: Vector2i = Vector2i(x, y)
			if boss_room.has_point(tile):
				continue
			if not _has_open_neighbors(zone, tile, 6):
				continue
			if _is_near_any(tile, blocked, 3):
				continue
			if _is_near_any(tile, placed_props, 2):
				continue
			var pid: String = wild_pool[rng.randi_range(0, wild_pool.size() - 1)]
			if x >= 44 and rng.randf() < 0.55:
				pid = "prop_obelisk" if rng.randf() < 0.5 else "prop_pillar"
			elif extra_braziers < 5 and rng.randf() < 0.14 and not _is_near_any(tile, placed_props, 4):
				pid = "prop_brazier"
				extra_braziers += 1
			zone.props.append({"tile": tile, "prop_id": pid})
			placed_props.append(tile)
			if placed_props.size() >= 68:
				break
		if placed_props.size() >= 68:
			break

	return zone


static func _generate_ashen_foundry(seed_value: int) -> ZoneData:
	var zone: ZoneData = ZoneData.new()
	zone.id = "ashen_foundry"
	zone.display_name = "Forja Cenicienta"
	zone.subtitle = "Fundición Volcánica · Nivel 4–7"
	zone.zone_type = GameEnums.ZoneType.ASHEN_FOUNDRY
	zone.boss_type = "boss_colossus"
	zone.zone_seed = seed_value
	zone.init_buffers(72, 56, ZoneData.TileType.WALL)

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value ^ 0xF02A

	# 1. West Entry Gate & adjacent Waypoint Bastion
	_carve_rect(zone, Rect2i(3, 21, 10, 15), ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(4, 26, 9, 5), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(6, 12, 9, 9), ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(8, 14, 5, 5), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(9, 19, 3, 4), ZoneData.TileType.PATH)

	# 2. Main Central Ingot Plaza & Forged Iron Bridges
	_carve_rect(zone, Rect2i(22, 20, 16, 17), ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(25, 23, 10, 11), ZoneData.TileType.PATH)
	# West iron bridge + magma conduit borders
	_carve_rect(zone, Rect2i(12, 25, 11, 7), ZoneData.TileType.ACCENT)
	_carve_rect(zone, Rect2i(12, 26, 11, 5), ZoneData.TileType.PATH)
	# East slag bridge + magma conduit borders
	_carve_rect(zone, Rect2i(37, 25, 10, 7), ZoneData.TileType.ACCENT)
	_carve_rect(zone, Rect2i(37, 26, 10, 5), ZoneData.TileType.PATH)

	# 3. North Foundry Wing (Smelter -> Bellows Hall -> Slag Overlook)
	_carve_rect(zone, Rect2i(18, 6, 13, 11), ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(20, 8, 9, 7), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(14, 13, 5, 3), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(24, 16, 4, 5), ZoneData.TileType.PATH)

	_carve_rect(zone, Rect2i(35, 6, 14, 10), ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(37, 8, 10, 6), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(30, 9, 6, 4), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(35, 15, 3, 6), ZoneData.TileType.PATH)

	_carve_rect(zone, Rect2i(52, 6, 11, 10), ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(54, 8, 7, 6), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(48, 9, 5, 4), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(53, 15, 4, 6), ZoneData.TileType.PATH)

	# 4. South Foundry Wing (Cinder Vault -> Quenching Hall -> Anvil Reliquary)
	_carve_rect(zone, Rect2i(10, 39, 14, 11), ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(12, 41, 10, 7), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(10, 35, 3, 5), ZoneData.TileType.PATH)

	_carve_rect(zone, Rect2i(29, 39, 15, 11), ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(31, 41, 11, 7), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(23, 42, 7, 4), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(31, 36, 4, 4), ZoneData.TileType.PATH)

	_carve_rect(zone, Rect2i(48, 39, 13, 11), ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(50, 41, 9, 7), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(43, 42, 6, 4), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(53, 36, 4, 5), ZoneData.TileType.PATH)

	# 5. Grand Boss Arena: Crisol de Escoria
	var arena: Rect2i = Rect2i(46, 19, 17, 19)
	zone.boss_room_rect = arena
	var boss_center: Vector2i = Vector2i(54, 28)
	zone.boss_spawn = Vector2i(55, 28)

	for y: int in range(arena.position.y, arena.end.y):
		for x: int in range(arena.position.x, arena.end.x):
			var dx: int = absi(x - boss_center.x)
			var dy: int = absi(y - boss_center.y)
			if dx <= 8 and dy <= 9 and (dx + dy) <= 13:
				if dx * dx + dy * dy <= 42:
					zone.set_tile(x, y, ZoneData.TileType.PATH)
				else:
					zone.set_tile(x, y, ZoneData.TileType.FLOOR)

	# 6. East Glacier Exit Vestibule
	_carve_rect(zone, Rect2i(62, 23, 8, 11), ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(61, 26, 8, 5), ZoneData.TileType.PATH)

	# Molten magma ACCENT channels framing plazas, bridges, side chambers & Crisol de Escoria
	for x: int in range(25, 35):
		zone.set_tile(x, 22, ZoneData.TileType.ACCENT)
		zone.set_tile(x, 34, ZoneData.TileType.ACCENT)
	for y: int in range(23, 34):
		if y != 27 and y != 28 and y != 29:
			zone.set_tile(24, y, ZoneData.TileType.ACCENT)
			zone.set_tile(35, y, ZoneData.TileType.ACCENT)
	# Vertical molten conduits on North/South bridges
	for y: int in range(16, 21):
		zone.set_tile(24, y, ZoneData.TileType.ACCENT)
		zone.set_tile(27, y, ZoneData.TileType.ACCENT)
		zone.set_tile(53, y, ZoneData.TileType.ACCENT)
		zone.set_tile(56, y, ZoneData.TileType.ACCENT)
	for y: int in range(36, 40):
		zone.set_tile(31, y, ZoneData.TileType.ACCENT)
		zone.set_tile(34, y, ZoneData.TileType.ACCENT)
		zone.set_tile(53, y, ZoneData.TileType.ACCENT)
		zone.set_tile(56, y, ZoneData.TileType.ACCENT)
	# Molten gutters inside side forge chambers
	for x: int in range(20, 29):
		if x % 3 == 0:
			zone.set_tile(x, 11, ZoneData.TileType.ACCENT)
	for x: int in range(38, 47):
		zone.set_tile(x, 10, ZoneData.TileType.ACCENT)
	for x: int in range(13, 22):
		zone.set_tile(x, 44, ZoneData.TileType.ACCENT)
	for x: int in range(32, 41):
		zone.set_tile(x, 44, ZoneData.TileType.ACCENT)
	for x: int in range(51, 59):
		zone.set_tile(x, 44, ZoneData.TileType.ACCENT)

	# Crucible molten rune ring & cardinal slag spokes inside Crisol de Escoria
	for y: int in range(arena.position.y, arena.end.y):
		for x: int in range(arena.position.x, arena.end.x):
			if not zone.is_walkable(x, y):
				continue
			var dx: int = x - boss_center.x
			var dy: int = y - boss_center.y
			var dist_sq: int = dx * dx + dy * dy
			if (dist_sq >= 25 and dist_sq <= 35) or (dist_sq >= 3 and dist_sq <= 6):
				zone.set_tile(x, y, ZoneData.TileType.ACCENT)
			elif dx == 0 and absi(dy) >= 3 and absi(dy) <= 8:
				zone.set_tile(x, y, ZoneData.TileType.ACCENT)
			elif dy == 0 and absi(dx) >= 3 and absi(dx) <= 7:
				zone.set_tile(x, y, ZoneData.TileType.ACCENT)

	# Spawns, waypoint & portals
	var portal_overworld: Vector2i = Vector2i(5, 28)
	var arrival: Vector2i = Vector2i(9, 28)
	var portal_glacier: Vector2i = Vector2i(67, 28)
	var from_glacier_tile: Vector2i = Vector2i(64, 28)

	zone.spawns["default"] = arrival
	zone.spawns["from_overworld"] = arrival
	zone.spawns["from_glacier"] = from_glacier_tile
	zone.waypoint_tile = Vector2i(10, 16)
	zone.set_tile(zone.waypoint_tile.x, zone.waypoint_tile.y, ZoneData.TileType.ACCENT)
	var foundry_portals: Array[Vector2i] = [portal_overworld, portal_glacier]
	for pv: Vector2i in foundry_portals:
		zone.set_tile(pv.x, pv.y, ZoneData.TileType.ACCENT)
		zone.set_tile(pv.x - 1, pv.y - 1, ZoneData.TileType.ACCENT)
		zone.set_tile(pv.x + 1, pv.y - 1, ZoneData.TileType.ACCENT)
		zone.set_tile(pv.x - 1, pv.y + 1, ZoneData.TileType.ACCENT)
		zone.set_tile(pv.x + 1, pv.y + 1, ZoneData.TileType.ACCENT)

	zone.portals.append({
		"tile": portal_overworld,
		"target_zone": "overworld",
		"target_spawn": "from_foundry",
		"label": "Páramo de Esporas",
	})
	zone.portals.append({
		"tile": portal_glacier,
		"target_zone": "crystal_glacier",
		"target_spawn": "from_foundry",
		"label": "Páramo Cristalino",
	})

	# 3 chests in side forge chambers
	var chest_sw: Vector2i = Vector2i(12, 47)
	var chest_ne: Vector2i = Vector2i(46, 7)
	var chest_se: Vector2i = Vector2i(58, 47)
	zone.chests.append(chest_sw)
	zone.chests.append(chest_ne)
	zone.chests.append(chest_se)
	for ch: Vector2i in zone.chests:
		zone.set_tile(ch.x, ch.y, ZoneData.TileType.ACCENT)

	# 11 enemy packs (3 champion packs), mixing coil_drone, spore_crawler, void_acolyte
	var pack_defs: Array[Dictionary] = [
		{"tile": Vector2i(17, 28), "champion": false, "types": ["coil_drone", "spore_crawler", "coil_drone"]},
		{"tile": Vector2i(26, 28), "champion": false, "types": ["spore_crawler", "coil_drone", "void_acolyte", "spore_crawler"]},
		{"tile": Vector2i(30, 23), "champion": true, "types": ["void_acolyte", "coil_drone", "coil_drone", "void_acolyte"]},
		{"tile": Vector2i(34, 29), "champion": false, "types": ["spore_crawler", "spore_crawler", "void_acolyte", "coil_drone"]},
		{"tile": Vector2i(24, 10), "champion": false, "types": ["coil_drone", "spore_crawler", "void_acolyte", "coil_drone"]},
		{"tile": Vector2i(42, 10), "champion": true, "types": ["void_acolyte", "coil_drone", "coil_drone", "void_acolyte"]},
		{"tile": Vector2i(57, 11), "champion": false, "types": ["coil_drone", "void_acolyte", "spore_crawler", "coil_drone"]},
		{"tile": Vector2i(17, 44), "champion": false, "types": ["spore_crawler", "spore_crawler", "coil_drone", "void_acolyte"]},
		{"tile": Vector2i(36, 44), "champion": true, "types": ["coil_drone", "void_acolyte", "coil_drone", "spore_crawler"]},
		{"tile": Vector2i(54, 44), "champion": false, "types": ["void_acolyte", "spore_crawler", "coil_drone", "coil_drone"]},
		{"tile": Vector2i(42, 28), "champion": false, "types": ["coil_drone", "void_acolyte", "coil_drone"]},
	]
	var key_targets: Array[Vector2i] = [
		portal_overworld,
		portal_glacier,
		from_glacier_tile,
		zone.waypoint_tile,
		chest_sw,
		chest_ne,
		chest_se,
		boss_center,
		zone.boss_spawn,
	]
	for pd: Dictionary in pack_defs:
		var pt: Vector2i = _find_walkable_offset(zone, pd["tile"] as Vector2i, 0, 1, rng)
		var ptypes: Array[String] = []
		var raw_types: Array = pd["types"] as Array
		for s: Variant in raw_types:
			ptypes.append(str(s))
		zone.enemy_packs.append({
			"tile": pt,
			"count": ptypes.size(),
			"champion": bool(pd["champion"]),
			"enemy_types": ptypes,
		})
		key_targets.append(pt)

	_ensure_connected(zone, arrival, key_targets)

	var blocked: Array[Vector2i] = [
		arrival,
		from_glacier_tile,
		zone.waypoint_tile,
		portal_overworld,
		portal_glacier,
		chest_sw,
		chest_ne,
		chest_se,
		boss_center,
		zone.boss_spawn,
	]
	for pk: Dictionary in zone.enemy_packs:
		blocked.append(pk["tile"] as Vector2i)

	var placed_props: Array[Vector2i] = []
	var foundry_props: Array[Dictionary] = [
		# West Entry Gate & Waypoint Bastion
		{"tile": Vector2i(5, 26), "prop_id": "prop_arch"},
		{"tile": Vector2i(4, 24), "prop_id": "prop_brazier"},
		{"tile": Vector2i(4, 32), "prop_id": "prop_brazier"},
		{"tile": Vector2i(11, 23), "prop_id": "prop_forge"},
		{"tile": Vector2i(11, 33), "prop_id": "prop_forge"},
		{"tile": Vector2i(7, 13), "prop_id": "prop_pylon"},
		{"tile": Vector2i(13, 13), "prop_id": "prop_pylon"},
		{"tile": Vector2i(7, 19), "prop_id": "prop_brazier"},
		{"tile": Vector2i(13, 19), "prop_id": "prop_brazier"},
		# Central Ingot Plaza furnaces, pillars & lighting
		{"tile": Vector2i(23, 21), "prop_id": "prop_forge"},
		{"tile": Vector2i(36, 21), "prop_id": "prop_forge"},
		{"tile": Vector2i(23, 35), "prop_id": "prop_forge"},
		{"tile": Vector2i(36, 35), "prop_id": "prop_forge"},
		{"tile": Vector2i(29, 21), "prop_id": "prop_pylon"},
		{"tile": Vector2i(29, 35), "prop_id": "prop_pylon"},
		{"tile": Vector2i(26, 24), "prop_id": "prop_brazier"},
		{"tile": Vector2i(33, 24), "prop_id": "prop_brazier"},
		{"tile": Vector2i(26, 32), "prop_id": "prop_brazier"},
		{"tile": Vector2i(33, 32), "prop_id": "prop_brazier"},
		{"tile": Vector2i(22, 24), "prop_id": "prop_pillar"},
		{"tile": Vector2i(22, 32), "prop_id": "prop_pillar"},
		{"tile": Vector2i(37, 24), "prop_id": "prop_pillar"},
		{"tile": Vector2i(37, 32), "prop_id": "prop_pillar"},
		# Bridge lamps flanking West & East bridges
		{"tile": Vector2i(15, 25), "prop_id": "prop_brazier"},
		{"tile": Vector2i(15, 31), "prop_id": "prop_brazier"},
		{"tile": Vector2i(20, 25), "prop_id": "prop_pylon"},
		{"tile": Vector2i(20, 31), "prop_id": "prop_pylon"},
		{"tile": Vector2i(39, 25), "prop_id": "prop_brazier"},
		{"tile": Vector2i(39, 31), "prop_id": "prop_brazier"},
		{"tile": Vector2i(44, 25), "prop_id": "prop_pylon"},
		{"tile": Vector2i(44, 31), "prop_id": "prop_pylon"},
		# North Foundry Wing
		{"tile": Vector2i(19, 7), "prop_id": "prop_forge"},
		{"tile": Vector2i(29, 7), "prop_id": "prop_forge"},
		{"tile": Vector2i(21, 15), "prop_id": "prop_pillar"},
		{"tile": Vector2i(29, 15), "prop_id": "prop_pillar"},
		{"tile": Vector2i(36, 7), "prop_id": "prop_forge"},
		{"tile": Vector2i(47, 14), "prop_id": "prop_forge"},
		{"tile": Vector2i(41, 7), "prop_id": "prop_brazier"},
		{"tile": Vector2i(41, 14), "prop_id": "prop_brazier"},
		{"tile": Vector2i(53, 7), "prop_id": "prop_forge"},
		{"tile": Vector2i(61, 7), "prop_id": "prop_forge"},
		{"tile": Vector2i(61, 14), "prop_id": "prop_brazier"},
		# South Foundry Wing
		{"tile": Vector2i(22, 40), "prop_id": "prop_forge"},
		{"tile": Vector2i(22, 48), "prop_id": "prop_brazier"},
		{"tile": Vector2i(14, 40), "prop_id": "prop_pillar"},
		{"tile": Vector2i(30, 40), "prop_id": "prop_forge"},
		{"tile": Vector2i(42, 48), "prop_id": "prop_forge"},
		{"tile": Vector2i(36, 40), "prop_id": "prop_pylon"},
		{"tile": Vector2i(36, 48), "prop_id": "prop_pylon"},
		{"tile": Vector2i(49, 40), "prop_id": "prop_forge"},
		{"tile": Vector2i(59, 40), "prop_id": "prop_brazier"},
		{"tile": Vector2i(50, 48), "prop_id": "prop_pillar"},
		# Crisol de Escoria monumental rim
		{"tile": Vector2i(46, 28), "prop_id": "prop_arch"},
		{"tile": Vector2i(48, 22), "prop_id": "prop_forge"},
		{"tile": Vector2i(60, 22), "prop_id": "prop_forge"},
		{"tile": Vector2i(48, 34), "prop_id": "prop_forge"},
		{"tile": Vector2i(60, 34), "prop_id": "prop_forge"},
		{"tile": Vector2i(51, 20), "prop_id": "prop_pylon"},
		{"tile": Vector2i(57, 20), "prop_id": "prop_pylon"},
		{"tile": Vector2i(51, 36), "prop_id": "prop_pylon"},
		{"tile": Vector2i(57, 36), "prop_id": "prop_pylon"},
		{"tile": Vector2i(47, 24), "prop_id": "prop_brazier"},
		{"tile": Vector2i(47, 32), "prop_id": "prop_brazier"},
		{"tile": Vector2i(61, 24), "prop_id": "prop_brazier"},
		{"tile": Vector2i(61, 32), "prop_id": "prop_brazier"},
		# East Glacier Exit Vestibule
		{"tile": Vector2i(67, 26), "prop_id": "prop_arch"},
		{"tile": Vector2i(68, 24), "prop_id": "prop_pylon"},
		{"tile": Vector2i(68, 32), "prop_id": "prop_pylon"},
		{"tile": Vector2i(63, 24), "prop_id": "prop_brazier"},
		{"tile": Vector2i(63, 32), "prop_id": "prop_brazier"},
	]
	for p: Dictionary in foundry_props:
		_add_prop_if_open(zone, p["tile"] as Vector2i, str(p["prop_id"]), blocked, placed_props)

	return zone


static func _generate_crystal_glacier(seed_value: int) -> ZoneData:
	var zone: ZoneData = ZoneData.new()
	zone.id = "crystal_glacier"
	zone.display_name = "Páramo Cristalino"
	zone.subtitle = "Glaciar Astral · Nivel 7–10"
	zone.zone_type = GameEnums.ZoneType.CRYSTAL_GLACIER
	zone.boss_type = "boss_seraph"
	zone.zone_seed = seed_value
	zone.init_buffers(74, 56, ZoneData.TileType.WALL)

	var rng: RandomNumberGenerator = RandomNumberGenerator.new()
	rng.seed = seed_value ^ 0xC1A5

	# 1. West Thaw Gate (chamfered glacier cathedral hall)
	_carve_rect(zone, Rect2i(3, 21, 11, 15), ZoneData.TileType.FLOOR)
	zone.set_tile(3, 21, ZoneData.TileType.WALL)
	zone.set_tile(4, 21, ZoneData.TileType.WALL)
	zone.set_tile(3, 22, ZoneData.TileType.WALL)
	zone.set_tile(3, 35, ZoneData.TileType.WALL)
	zone.set_tile(4, 35, ZoneData.TileType.WALL)
	zone.set_tile(3, 34, ZoneData.TileType.WALL)
	_carve_rect(zone, Rect2i(4, 25, 10, 7), ZoneData.TileType.PATH)

	# 2. Frozen Sanctum Waypoint Plaza (octagonal crystal crossing)
	var sanctum_center: Vector2i = Vector2i(25, 28)
	for dy: int in range(-8, 9):
		for dx: int in range(-8, 9):
			var adx: int = absi(dx)
			var ady: int = absi(dy)
			if adx <= 8 and ady <= 8 and (adx + ady) <= 11:
				if adx * adx + ady * ady <= 34:
					zone.set_tile(sanctum_center.x + dx, sanctum_center.y + dy, ZoneData.TileType.PATH)
				else:
					zone.set_tile(sanctum_center.x + dx, sanctum_center.y + dy, ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(12, 25, 7, 7), ZoneData.TileType.PATH)

	# 3. Far-NW Permafrost Nook, North Spire Cloister & South Prism Cloister
	_carve_rect(zone, Rect2i(4, 6, 10, 10), ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(6, 8, 6, 6), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(7, 15, 4, 7), ZoneData.TileType.PATH)

	_carve_rect(zone, Rect2i(18, 4, 15, 11), ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(20, 6, 11, 7), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(13, 9, 6, 4), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(23, 14, 5, 7), ZoneData.TileType.PATH)

	_carve_rect(zone, Rect2i(18, 41, 15, 11), ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(20, 43, 11, 7), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(23, 35, 5, 7), ZoneData.TileType.PATH)

	# 4. Mid-East Mirror Crossing & Aurora/Frost Side Alcoves
	_carve_rect(zone, Rect2i(36, 22, 10, 13), ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(38, 24, 6, 9), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(32, 26, 5, 5), ZoneData.TileType.PATH)

	_carve_rect(zone, Rect2i(38, 6, 13, 10), ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(40, 8, 9, 6), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(32, 8, 7, 4), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(40, 15, 4, 8), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(50, 9, 8, 4), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(54, 12, 5, 8), ZoneData.TileType.PATH)

	_carve_rect(zone, Rect2i(38, 40, 13, 10), ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(40, 42, 9, 6), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(32, 43, 7, 4), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(40, 34, 4, 7), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(50, 43, 8, 4), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(54, 37, 5, 7), ZoneData.TileType.PATH)

	# 5. Grand Boss Arena: Santuario Criogénico
	var arena: Rect2i = Rect2i(48, 18, 17, 21)
	zone.boss_room_rect = arena
	var boss_center: Vector2i = Vector2i(56, 28)
	zone.boss_spawn = Vector2i(57, 28)

	for y: int in range(arena.position.y, arena.end.y):
		for x: int in range(arena.position.x, arena.end.x):
			var dx: int = absi(x - boss_center.x)
			var dy: int = absi(y - boss_center.y)
			if dx <= 8 and dy <= 10 and (dx + dy) <= 13:
				if dx * dx + dy * dy <= 49:
					zone.set_tile(x, y, ZoneData.TileType.PATH)
				else:
					zone.set_tile(x, y, ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(45, 25, 4, 7), ZoneData.TileType.PATH)

	# 6. East Obsidian Threshold (portal to Catedral de la Bobina Oscura)
	_carve_rect(zone, Rect2i(64, 23, 8, 11), ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(63, 26, 8, 5), ZoneData.TileType.PATH)

	# Luminous cyan Aether fissures (ACCENT) along avenues & sanctums
	for x: int in range(12, 48):
		if zone.is_walkable(x, 28) and x != sanctum_center.x:
			zone.set_tile(x, 28, ZoneData.TileType.ACCENT)
	for dy: int in range(-5, 6):
		for dx: int in range(-5, 6):
			var manh: int = absi(dx) + absi(dy)
			if manh == 0 or manh == 3 or (absi(dx) == 3 and absi(dy) == 3):
				var tx: int = sanctum_center.x + dx
				var ty: int = sanctum_center.y + dy
				if zone.is_walkable(tx, ty):
					zone.set_tile(tx, ty, ZoneData.TileType.ACCENT)
	for y: int in range(15, 22):
		if zone.is_walkable(25, y):
			zone.set_tile(25, y, ZoneData.TileType.ACCENT)
	for y: int in range(35, 42):
		if zone.is_walkable(25, y):
			zone.set_tile(25, y, ZoneData.TileType.ACCENT)
	# Diagonal Aether crystal fissures in cloisters & mirror crossing
	for step_i: int in range(0, 7):
		var c1: Vector2i = Vector2i(21 + step_i, 6 + step_i)
		var c2: Vector2i = Vector2i(21 + step_i, 49 - step_i)
		if zone.is_walkable(c1.x, c1.y):
			zone.set_tile(c1.x, c1.y, ZoneData.TileType.ACCENT)
		if zone.is_walkable(c2.x, c2.y):
			zone.set_tile(c2.x, c2.y, ZoneData.TileType.ACCENT)
	for y: int in range(23, 34):
		if (y & 1) == 0 and zone.is_walkable(41, y):
			zone.set_tile(41, y, ZoneData.TileType.ACCENT)

	# Star-crystal ACCENT rune ring & diagonal fissures inside Santuario Criogénico
	for y: int in range(arena.position.y, arena.end.y):
		for x: int in range(arena.position.x, arena.end.x):
			if not zone.is_walkable(x, y):
				continue
			var dx: int = x - boss_center.x
			var dy: int = y - boss_center.y
			var dist_sq: int = dx * dx + dy * dy
			if (dist_sq >= 30 and dist_sq <= 40) or (dist_sq >= 3 and dist_sq <= 7):
				zone.set_tile(x, y, ZoneData.TileType.ACCENT)
			elif dx == 0 and absi(dy) <= 9:
				zone.set_tile(x, y, ZoneData.TileType.ACCENT)
			elif dy == 0 and absi(dx) <= 7:
				zone.set_tile(x, y, ZoneData.TileType.ACCENT)
			elif absi(dx) == absi(dy) and absi(dx) <= 6:
				zone.set_tile(x, y, ZoneData.TileType.ACCENT)

	# Spawns, waypoint & portals
	var portal_foundry: Vector2i = Vector2i(5, 28)
	var arrival: Vector2i = Vector2i(9, 28)
	var portal_boss: Vector2i = Vector2i(69, 28)
	var from_boss_tile: Vector2i = Vector2i(66, 28)

	zone.spawns["default"] = arrival
	zone.spawns["from_foundry"] = arrival
	zone.spawns["from_boss"] = from_boss_tile
	zone.waypoint_tile = sanctum_center
	var glacier_portals: Array[Vector2i] = [portal_foundry, portal_boss]
	for pv: Vector2i in glacier_portals:
		zone.set_tile(pv.x, pv.y, ZoneData.TileType.ACCENT)
		zone.set_tile(pv.x - 1, pv.y - 1, ZoneData.TileType.ACCENT)
		zone.set_tile(pv.x + 1, pv.y - 1, ZoneData.TileType.ACCENT)
		zone.set_tile(pv.x - 1, pv.y + 1, ZoneData.TileType.ACCENT)
		zone.set_tile(pv.x + 1, pv.y + 1, ZoneData.TileType.ACCENT)

	zone.portals.append({
		"tile": portal_foundry,
		"target_zone": "ashen_foundry",
		"target_spawn": "from_glacier",
		"label": "Forja Cenicienta",
	})
	zone.portals.append({
		"tile": portal_boss,
		"target_zone": "dungeon_boss",
		"target_spawn": "from_glacier",
		"label": "Catedral de la Bobina Oscura",
	})

	# 3 chests inside crystal side alcoves
	var chest_nw: Vector2i = Vector2i(6, 8)
	var chest_ne: Vector2i = Vector2i(48, 8)
	var chest_se: Vector2i = Vector2i(48, 47)
	zone.chests.append(chest_nw)
	zone.chests.append(chest_ne)
	zone.chests.append(chest_se)
	for ch: Vector2i in zone.chests:
		zone.set_tile(ch.x, ch.y, ZoneData.TileType.ACCENT)

	# 12 enemy packs (3 champion packs)
	var pack_defs: Array[Dictionary] = [
		{"tile": Vector2i(15, 28), "champion": false, "types": ["spore_crawler", "void_acolyte", "coil_drone"]},
		{"tile": Vector2i(10, 12), "champion": false, "types": ["void_acolyte", "coil_drone", "coil_drone", "spore_crawler"]},
		{"tile": Vector2i(22, 9), "champion": false, "types": ["coil_drone", "void_acolyte", "spore_crawler"]},
		{"tile": Vector2i(29, 10), "champion": true, "types": ["void_acolyte", "coil_drone", "coil_drone", "void_acolyte"]},
		{"tile": Vector2i(25, 17), "champion": false, "types": ["spore_crawler", "coil_drone", "void_acolyte"]},
		{"tile": Vector2i(25, 39), "champion": false, "types": ["coil_drone", "spore_crawler", "void_acolyte"]},
		{"tile": Vector2i(22, 46), "champion": false, "types": ["spore_crawler", "void_acolyte", "coil_drone", "spore_crawler"]},
		{"tile": Vector2i(29, 46), "champion": true, "types": ["coil_drone", "coil_drone", "void_acolyte", "void_acolyte"]},
		{"tile": Vector2i(39, 25), "champion": false, "types": ["void_acolyte", "coil_drone", "spore_crawler", "coil_drone"]},
		{"tile": Vector2i(44, 11), "champion": false, "types": ["coil_drone", "void_acolyte", "void_acolyte"]},
		{"tile": Vector2i(44, 44), "champion": true, "types": ["void_acolyte", "coil_drone", "coil_drone", "spore_crawler"]},
		{"tile": Vector2i(43, 31), "champion": false, "types": ["coil_drone", "void_acolyte", "coil_drone"]},
	]
	var key_targets: Array[Vector2i] = [
		portal_foundry,
		portal_boss,
		from_boss_tile,
		zone.waypoint_tile,
		chest_nw,
		chest_ne,
		chest_se,
		boss_center,
		zone.boss_spawn,
	]
	for pd: Dictionary in pack_defs:
		var pt: Vector2i = _find_walkable_offset(zone, pd["tile"] as Vector2i, 0, 1, rng)
		var ptypes: Array[String] = []
		var raw_types: Array = pd["types"] as Array
		for s: Variant in raw_types:
			ptypes.append(str(s))
		zone.enemy_packs.append({
			"tile": pt,
			"count": ptypes.size(),
			"champion": bool(pd["champion"]),
			"enemy_types": ptypes,
		})
		key_targets.append(pt)

	_ensure_connected(zone, arrival, key_targets)

	var blocked: Array[Vector2i] = [
		arrival,
		from_boss_tile,
		zone.waypoint_tile,
		portal_foundry,
		portal_boss,
		chest_nw,
		chest_ne,
		chest_se,
		boss_center,
		zone.boss_spawn,
	]
	for pk: Dictionary in zone.enemy_packs:
		blocked.append(pk["tile"] as Vector2i)

	var placed_props: Array[Vector2i] = []
	var glacier_props: Array[Dictionary] = [
		# West Thaw Gate
		{"tile": Vector2i(5, 26), "prop_id": "prop_arch"},
		{"tile": Vector2i(5, 23), "prop_id": "prop_ice_spire"},
		{"tile": Vector2i(5, 33), "prop_id": "prop_ice_spire"},
		{"tile": Vector2i(11, 22), "prop_id": "prop_pylon"},
		{"tile": Vector2i(11, 34), "prop_id": "prop_pylon"},
		{"tile": Vector2i(12, 24), "prop_id": "prop_obelisk"},
		{"tile": Vector2i(12, 32), "prop_id": "prop_obelisk"},
		# Frozen Sanctum Waypoint Plaza
		{"tile": Vector2i(25, 24), "prop_id": "prop_arch"},
		{"tile": Vector2i(21, 23), "prop_id": "prop_ice_spire"},
		{"tile": Vector2i(29, 23), "prop_id": "prop_ice_spire"},
		{"tile": Vector2i(21, 33), "prop_id": "prop_ice_spire"},
		{"tile": Vector2i(29, 33), "prop_id": "prop_ice_spire"},
		{"tile": Vector2i(19, 26), "prop_id": "prop_pylon"},
		{"tile": Vector2i(31, 26), "prop_id": "prop_pylon"},
		{"tile": Vector2i(19, 30), "prop_id": "prop_crystal"},
		{"tile": Vector2i(31, 30), "prop_id": "prop_crystal"},
		# Far-NW Permafrost Nook
		{"tile": Vector2i(12, 7), "prop_id": "prop_ice_spire"},
		{"tile": Vector2i(5, 14), "prop_id": "prop_crystal"},
		{"tile": Vector2i(12, 14), "prop_id": "prop_obelisk"},
		# North Spire Cloister
		{"tile": Vector2i(19, 5), "prop_id": "prop_ice_spire"},
		{"tile": Vector2i(31, 5), "prop_id": "prop_ice_spire"},
		{"tile": Vector2i(25, 5), "prop_id": "prop_obelisk"},
		{"tile": Vector2i(19, 13), "prop_id": "prop_crystal"},
		{"tile": Vector2i(31, 13), "prop_id": "prop_crystal"},
		# South Prism Cloister
		{"tile": Vector2i(19, 42), "prop_id": "prop_crystal"},
		{"tile": Vector2i(31, 42), "prop_id": "prop_crystal"},
		{"tile": Vector2i(19, 50), "prop_id": "prop_ice_spire"},
		{"tile": Vector2i(31, 50), "prop_id": "prop_ice_spire"},
		{"tile": Vector2i(25, 50), "prop_id": "prop_obelisk"},
		# Mid-East Mirror Crossing
		{"tile": Vector2i(37, 23), "prop_id": "prop_ice_spire"},
		{"tile": Vector2i(44, 23), "prop_id": "prop_obelisk"},
		{"tile": Vector2i(37, 33), "prop_id": "prop_obelisk"},
		{"tile": Vector2i(44, 33), "prop_id": "prop_ice_spire"},
		# NE Aurora & SE Frost Reliquary Alcoves
		{"tile": Vector2i(39, 7), "prop_id": "prop_ice_spire"},
		{"tile": Vector2i(49, 14), "prop_id": "prop_crystal"},
		{"tile": Vector2i(39, 14), "prop_id": "prop_obelisk"},
		{"tile": Vector2i(39, 41), "prop_id": "prop_obelisk"},
		{"tile": Vector2i(49, 41), "prop_id": "prop_crystal"},
		{"tile": Vector2i(39, 48), "prop_id": "prop_ice_spire"},
		# Santuario Criogénico monumental ring
		{"tile": Vector2i(48, 28), "prop_id": "prop_arch"},
		{"tile": Vector2i(50, 22), "prop_id": "prop_ice_spire"},
		{"tile": Vector2i(62, 22), "prop_id": "prop_ice_spire"},
		{"tile": Vector2i(50, 34), "prop_id": "prop_ice_spire"},
		{"tile": Vector2i(62, 34), "prop_id": "prop_ice_spire"},
		{"tile": Vector2i(53, 20), "prop_id": "prop_pylon"},
		{"tile": Vector2i(59, 20), "prop_id": "prop_pylon"},
		{"tile": Vector2i(53, 36), "prop_id": "prop_pylon"},
		{"tile": Vector2i(59, 36), "prop_id": "prop_pylon"},
		{"tile": Vector2i(63, 26), "prop_id": "prop_crystal"},
		{"tile": Vector2i(63, 30), "prop_id": "prop_crystal"},
		{"tile": Vector2i(49, 24), "prop_id": "prop_obelisk"},
		{"tile": Vector2i(49, 32), "prop_id": "prop_obelisk"},
		# East Obsidian Threshold
		{"tile": Vector2i(69, 26), "prop_id": "prop_arch"},
		{"tile": Vector2i(65, 24), "prop_id": "prop_pylon"},
		{"tile": Vector2i(65, 32), "prop_id": "prop_pylon"},
		{"tile": Vector2i(70, 24), "prop_id": "prop_ice_spire"},
		{"tile": Vector2i(70, 32), "prop_id": "prop_ice_spire"},
	]
	for p: Dictionary in glacier_props:
		_add_prop_if_open(zone, p["tile"] as Vector2i, str(p["prop_id"]), blocked, placed_props)

	return zone


static func _generate_dungeon_boss(seed_value: int) -> ZoneData:
	var zone: ZoneData = ZoneData.new()
	zone.id = "dungeon_boss"
	zone.display_name = "Catedral de la Bobina Oscura"
	zone.subtitle = "Altar del Arconte · Jefe Final"
	zone.zone_type = GameEnums.ZoneType.DUNGEON_BOSS
	zone.boss_type = "boss_archon"
	zone.zone_seed = seed_value
	zone.init_buffers(64, 50, ZoneData.TileType.WALL)

	# 1. Entrance Narthex (West)
	_carve_rect(zone, Rect2i(3, 17, 10, 17), ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(4, 23, 9, 5), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(9, 17, 3, 17), ZoneData.TileType.PATH)

	# 2. Twin Naves (North & South) with obsidian spine & vaulted crossings
	_carve_rect(zone, Rect2i(12, 14, 25, 8), ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(12, 16, 25, 4), ZoneData.TileType.PATH)

	_carve_rect(zone, Rect2i(12, 29, 25, 8), ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(12, 31, 25, 4), ZoneData.TileType.PATH)

	# West Transept bridge linking twin naves
	_carve_rect(zone, Rect2i(16, 21, 5, 9), ZoneData.TileType.PATH)
	# Central Choir High Reliquary Bay
	_carve_rect(zone, Rect2i(24, 21, 7, 9), ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(25, 23, 5, 5), ZoneData.TileType.PATH)
	# East Nave Convergence Vestibule
	_carve_rect(zone, Rect2i(33, 16, 6, 19), ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(34, 18, 4, 15), ZoneData.TileType.PATH)

	# 3. North & South Side Chapels (Reliquaries)
	_carve_rect(zone, Rect2i(17, 3, 14, 9), ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(20, 5, 8, 5), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(22, 11, 4, 4), ZoneData.TileType.PATH)

	_carve_rect(zone, Rect2i(17, 39, 14, 9), ZoneData.TileType.FLOOR)
	_carve_rect(zone, Rect2i(20, 41, 8, 5), ZoneData.TileType.PATH)
	_carve_rect(zone, Rect2i(22, 36, 4, 4), ZoneData.TileType.PATH)

	# 4. Monumental Octagonal Altar del Arconte (East Boss Arena)
	var arena: Rect2i = Rect2i(39, 13, 21, 25)
	zone.boss_room_rect = arena
	var boss_center: Vector2i = Vector2i(49, 25)
	zone.boss_spawn = Vector2i(51, 25)

	for y: int in range(arena.position.y, arena.end.y):
		for x: int in range(arena.position.x, arena.end.x):
			var dx: int = absi(x - boss_center.x)
			var dy: int = absi(y - boss_center.y)
			if dx <= 10 and dy <= 11 and (dx + dy) <= 15:
				if dx * dx + dy * dy <= 64:
					zone.set_tile(x, y, ZoneData.TileType.PATH)
				else:
					zone.set_tile(x, y, ZoneData.TileType.FLOOR)

	# Seamless threshold bridge from Convergence Vestibule into Altar del Arconte
	_carve_rect(zone, Rect2i(36, 21, 5, 9), ZoneData.TileType.PATH)

	# Glowing Tesla rails along both twin naves, transepts & vestibule
	for x: int in range(12, 36):
		if zone.is_walkable(x, 16):
			zone.set_tile(x, 16, ZoneData.TileType.ACCENT)
		if zone.is_walkable(x, 19):
			zone.set_tile(x, 19, ZoneData.TileType.ACCENT)
		if zone.is_walkable(x, 31):
			zone.set_tile(x, 31, ZoneData.TileType.ACCENT)
		if zone.is_walkable(x, 34):
			zone.set_tile(x, 34, ZoneData.TileType.ACCENT)
		if (x & 1) == 0 and x <= 33:
			zone.set_tile(x, 17, ZoneData.TileType.ACCENT)
			zone.set_tile(x, 33, ZoneData.TileType.ACCENT)
	for y: int in range(5, 46):
		if zone.is_walkable(23, y) and y != 25:
			zone.set_tile(23, y, ZoneData.TileType.ACCENT)
		if zone.is_walkable(25, y) and y != 25:
			zone.set_tile(25, y, ZoneData.TileType.ACCENT)
	for x: int in range(33, 41):
		if zone.is_walkable(x, 25):
			zone.set_tile(x, 25, ZoneData.TileType.ACCENT)

	# Dramatic inlaid ACCENT rune circle inside monumental Altar del Arconte
	for y: int in range(arena.position.y, arena.end.y):
		for x: int in range(arena.position.x, arena.end.x):
			if not zone.is_walkable(x, y):
				continue
			var dx: int = x - boss_center.x
			var dy: int = y - boss_center.y
			var dist_sq: int = dx * dx + dy * dy
			if (dist_sq >= 46 and dist_sq <= 60) or (dist_sq >= 4 and dist_sq <= 9):
				zone.set_tile(x, y, ZoneData.TileType.ACCENT)
			elif dx == 0 and absi(dy) <= 9:
				zone.set_tile(x, y, ZoneData.TileType.ACCENT)
			elif dy == 0 and dx >= -10 and dx <= 9:
				zone.set_tile(x, y, ZoneData.TileType.ACCENT)

	# Spawns, portal & waypoint inside Narthex
	var portal_tile: Vector2i = Vector2i(5, 25)
	zone.spawns["default"] = Vector2i(8, 25)
	zone.spawns["from_glacier"] = Vector2i(8, 25)
	zone.waypoint_tile = Vector2i(8, 19)
	zone.set_tile(zone.waypoint_tile.x, zone.waypoint_tile.y, ZoneData.TileType.ACCENT)
	zone.set_tile(portal_tile.x, portal_tile.y, ZoneData.TileType.ACCENT)

	zone.portals.append({
		"tile": portal_tile,
		"target_zone": "crystal_glacier",
		"target_spawn": "from_boss",
		"label": "Páramo Cristalino",
	})

	# 3 reliquary chests: North Chapel, South Chapel & Central Choir Vault
	var chest_north: Vector2i = Vector2i(24, 4)
	var chest_south: Vector2i = Vector2i(24, 46)
	var chest_choir: Vector2i = Vector2i(27, 25)
	zone.chests.append(chest_north)
	zone.chests.append(chest_south)
	zone.chests.append(chest_choir)
	for ch: Vector2i in zone.chests:
		zone.set_tile(ch.x, ch.y, ZoneData.TileType.ACCENT)

	# 7 enemy packs (2 champion packs) outside the Boss Arena
	var pack_n_west: Vector2i = Vector2i(18, 17)
	var pack_n_east: Vector2i = Vector2i(30, 17)
	var pack_s_west: Vector2i = Vector2i(18, 32)
	var pack_s_east: Vector2i = Vector2i(30, 32)
	var pack_north_chapel: Vector2i = Vector2i(24, 7)
	var pack_south_chapel: Vector2i = Vector2i(24, 43)
	var pack_convergence: Vector2i = Vector2i(36, 25)

	var types_nw: Array[String] = ["spore_crawler", "void_acolyte", "coil_drone"]
	var types_ne: Array[String] = ["void_acolyte", "coil_drone", "coil_drone", "spore_crawler"]
	var types_sw: Array[String] = ["spore_crawler", "coil_drone", "void_acolyte"]
	var types_se: Array[String] = ["coil_drone", "void_acolyte", "void_acolyte", "coil_drone"]
	var types_nc: Array[String] = ["void_acolyte", "coil_drone", "coil_drone", "void_acolyte"]
	var types_sc: Array[String] = ["coil_drone", "spore_crawler", "void_acolyte", "coil_drone"]
	var types_cv: Array[String] = ["void_acolyte", "coil_drone", "coil_drone"]

	zone.enemy_packs.append({"tile": pack_n_west, "count": types_nw.size(), "champion": false, "enemy_types": types_nw})
	zone.enemy_packs.append({"tile": pack_n_east, "count": types_ne.size(), "champion": false, "enemy_types": types_ne})
	zone.enemy_packs.append({"tile": pack_s_west, "count": types_sw.size(), "champion": false, "enemy_types": types_sw})
	zone.enemy_packs.append({"tile": pack_s_east, "count": types_se.size(), "champion": true, "enemy_types": types_se})
	zone.enemy_packs.append({"tile": pack_north_chapel, "count": types_nc.size(), "champion": true, "enemy_types": types_nc})
	zone.enemy_packs.append({"tile": pack_south_chapel, "count": types_sc.size(), "champion": false, "enemy_types": types_sc})
	zone.enemy_packs.append({"tile": pack_convergence, "count": types_cv.size(), "champion": false, "enemy_types": types_cv})

	var blocked: Array[Vector2i] = [
		zone.spawns["default"] as Vector2i,
		zone.waypoint_tile,
		portal_tile,
		chest_north,
		chest_south,
		chest_choir,
		pack_n_west,
		pack_n_east,
		pack_s_west,
		pack_s_east,
		pack_north_chapel,
		pack_south_chapel,
		pack_convergence,
		zone.boss_spawn,
		boss_center,
	]
	var placed_props: Array[Vector2i] = []

	var dungeon_props: Array[Dictionary] = [
		# Entrance Narthex
		{"tile": Vector2i(5, 23), "prop_id": "prop_arch"},
		{"tile": Vector2i(4, 21), "prop_id": "prop_pylon"},
		{"tile": Vector2i(4, 29), "prop_id": "prop_pylon"},
		{"tile": Vector2i(11, 21), "prop_id": "prop_brazier"},
		{"tile": Vector2i(11, 29), "prop_id": "prop_brazier"},
		{"tile": Vector2i(4, 18), "prop_id": "prop_pillar"},
		{"tile": Vector2i(4, 32), "prop_id": "prop_pillar"},
		# North Nave colonnade & braziers
		{"tile": Vector2i(14, 14), "prop_id": "prop_pillar"},
		{"tile": Vector2i(19, 14), "prop_id": "prop_pillar"},
		{"tile": Vector2i(28, 14), "prop_id": "prop_pillar"},
		{"tile": Vector2i(33, 14), "prop_id": "prop_pillar"},
		{"tile": Vector2i(14, 20), "prop_id": "prop_brazier"},
		{"tile": Vector2i(22, 20), "prop_id": "prop_brazier"},
		{"tile": Vector2i(32, 20), "prop_id": "prop_brazier"},
		# South Nave colonnade & braziers
		{"tile": Vector2i(14, 36), "prop_id": "prop_pillar"},
		{"tile": Vector2i(19, 36), "prop_id": "prop_pillar"},
		{"tile": Vector2i(28, 36), "prop_id": "prop_pillar"},
		{"tile": Vector2i(33, 36), "prop_id": "prop_pillar"},
		{"tile": Vector2i(14, 30), "prop_id": "prop_brazier"},
		{"tile": Vector2i(22, 30), "prop_id": "prop_brazier"},
		{"tile": Vector2i(32, 30), "prop_id": "prop_brazier"},
		# Central Choir Reliquary framing Chest #3
		{"tile": Vector2i(25, 22), "prop_id": "prop_pylon"},
		{"tile": Vector2i(29, 22), "prop_id": "prop_pylon"},
		{"tile": Vector2i(25, 28), "prop_id": "prop_pylon"},
		{"tile": Vector2i(29, 28), "prop_id": "prop_pylon"},
		{"tile": Vector2i(24, 25), "prop_id": "prop_brazier"},
		{"tile": Vector2i(30, 25), "prop_id": "prop_brazier"},
		# North & South Chapel framing
		{"tile": Vector2i(18, 4), "prop_id": "prop_pillar"},
		{"tile": Vector2i(29, 4), "prop_id": "prop_pillar"},
		{"tile": Vector2i(18, 10), "prop_id": "prop_pillar"},
		{"tile": Vector2i(29, 10), "prop_id": "prop_pillar"},
		{"tile": Vector2i(21, 4), "prop_id": "prop_brazier"},
		{"tile": Vector2i(27, 4), "prop_id": "prop_brazier"},
		{"tile": Vector2i(18, 7), "prop_id": "prop_crystal"},
		{"tile": Vector2i(29, 7), "prop_id": "prop_crystal"},
		{"tile": Vector2i(18, 40), "prop_id": "prop_pillar"},
		{"tile": Vector2i(29, 40), "prop_id": "prop_pillar"},
		{"tile": Vector2i(18, 46), "prop_id": "prop_pillar"},
		{"tile": Vector2i(29, 46), "prop_id": "prop_pillar"},
		{"tile": Vector2i(21, 46), "prop_id": "prop_brazier"},
		{"tile": Vector2i(27, 46), "prop_id": "prop_brazier"},
		{"tile": Vector2i(18, 43), "prop_id": "prop_crystal"},
		{"tile": Vector2i(29, 43), "prop_id": "prop_crystal"},
		# Grand Gothic Arch & Tesla pylons at Convergence -> Altar doorway
		{"tile": Vector2i(38, 25), "prop_id": "prop_arch"},
		{"tile": Vector2i(37, 21), "prop_id": "prop_pylon"},
		{"tile": Vector2i(37, 29), "prop_id": "prop_pylon"},
		{"tile": Vector2i(35, 19), "prop_id": "prop_brazier"},
		{"tile": Vector2i(35, 31), "prop_id": "prop_brazier"},
		# Monumental Octagonal Altar del Arconte perimeter ring
		{"tile": Vector2i(42, 18), "prop_id": "prop_brazier"},
		{"tile": Vector2i(56, 18), "prop_id": "prop_brazier"},
		{"tile": Vector2i(42, 32), "prop_id": "prop_brazier"},
		{"tile": Vector2i(56, 32), "prop_id": "prop_brazier"},
		{"tile": Vector2i(40, 22), "prop_id": "prop_brazier"},
		{"tile": Vector2i(40, 28), "prop_id": "prop_brazier"},
		{"tile": Vector2i(46, 15), "prop_id": "prop_pylon"},
		{"tile": Vector2i(52, 15), "prop_id": "prop_pylon"},
		{"tile": Vector2i(46, 35), "prop_id": "prop_pylon"},
		{"tile": Vector2i(52, 35), "prop_id": "prop_pylon"},
		{"tile": Vector2i(58, 21), "prop_id": "prop_pylon"},
		{"tile": Vector2i(58, 29), "prop_id": "prop_pylon"},
		{"tile": Vector2i(58, 25), "prop_id": "prop_crystal"},
		{"tile": Vector2i(57, 22), "prop_id": "prop_obelisk"},
		{"tile": Vector2i(57, 28), "prop_id": "prop_obelisk"},
	]
	for p: Dictionary in dungeon_props:
		_add_prop_if_open(zone, p["tile"] as Vector2i, str(p["prop_id"]), blocked, placed_props)

	var key_targets: Array[Vector2i] = [
		portal_tile,
		zone.waypoint_tile,
		pack_n_west,
		pack_n_east,
		pack_s_west,
		pack_s_east,
		pack_north_chapel,
		pack_south_chapel,
		pack_convergence,
		chest_north,
		chest_south,
		chest_choir,
		boss_center,
		zone.boss_spawn,
	]
	_ensure_connected(zone, zone.spawns["default"] as Vector2i, key_targets)
	return zone


static func _add_prop_if_open(
	zone: ZoneData,
	tile: Vector2i,
	prop_id: String,
	blocked: Array[Vector2i],
	placed: Array[Vector2i] = []
) -> bool:
	if not zone.is_walkable(tile.x, tile.y):
		return false
	if blocked.has(tile):
		return false
	if placed.has(tile):
		return false
	zone.props.append({"tile": tile, "prop_id": prop_id})
	placed.append(tile)
	return true


static func _carve_rect(zone: ZoneData, rect: Rect2i, tile_val: int) -> void:
	var min_x: int = maxi(1, rect.position.x)
	var min_y: int = maxi(1, rect.position.y)
	var max_x: int = mini(zone.width - 2, rect.end.x - 1)
	var max_y: int = mini(zone.height - 2, rect.end.y - 1)
	for y: int in range(min_y, max_y + 1):
		for x: int in range(min_x, max_x + 1):
			zone.set_tile(x, y, tile_val)


static func _carve_organic_clearing(
	zone: ZoneData,
	center: Vector2i,
	rx: int,
	ry: int,
	rng: RandomNumberGenerator,
	tile_val: int
) -> void:
	var phase_a: float = rng.randf() * TAU
	var phase_b: float = rng.randf() * TAU
	var min_x: int = maxi(2, center.x - rx - 1)
	var max_x: int = mini(zone.width - 3, center.x + rx + 1)
	var min_y: int = maxi(2, center.y - ry - 1)
	var max_y: int = mini(zone.height - 3, center.y + ry + 1)
	for y: int in range(min_y, max_y + 1):
		for x: int in range(min_x, max_x + 1):
			var dx: float = float(x - center.x) / maxf(1.0, float(rx))
			var dy: float = float(y - center.y) / maxf(1.0, float(ry))
			var ang: float = atan2(dy, dx)
			var wobble: float = 0.14 * sin(ang * 3.0 + phase_a) + 0.08 * cos(ang * 5.0 + phase_b)
			if dx * dx + dy * dy <= 1.0 + wobble:
				zone.set_tile(x, y, tile_val)


static func _carve_winding_path(
	zone: ZoneData,
	from_tile: Vector2i,
	to_tile: Vector2i,
	rng: RandomNumberGenerator,
	half_width: int = 1
) -> void:
	var cur: Vector2i = from_tile
	var steps: int = 0
	var max_steps: int = (zone.width + zone.height) * 3
	while cur != to_tile and steps < max_steps:
		_stamp_brush(zone, cur, half_width, ZoneData.TileType.PATH)
		var dx: int = to_tile.x - cur.x
		var dy: int = to_tile.y - cur.y
		var move_x: bool = false
		if dx == 0:
			move_x = false
		elif dy == 0:
			move_x = true
		else:
			var bias_x: float = float(absi(dx)) / float(absi(dx) + absi(dy))
			move_x = rng.randf() < bias_x
		if move_x:
			cur.x += 1 if dx > 0 else -1
		else:
			cur.y += 1 if dy > 0 else -1
		cur.x = clampi(cur.x, 2, zone.width - 3)
		cur.y = clampi(cur.y, 2, zone.height - 3)
		steps += 1
	_stamp_brush(zone, to_tile, half_width, ZoneData.TileType.PATH)


static func _stamp_brush(zone: ZoneData, center: Vector2i, half_width: int, tile_val: int) -> void:
	for dy: int in range(-half_width, half_width + 1):
		for dx: int in range(-half_width, half_width + 1):
			var tx: int = clampi(center.x + dx, 1, zone.width - 2)
			var ty: int = clampi(center.y + dy, 1, zone.height - 2)
			if zone.get_tile(tx, ty) != ZoneData.TileType.ACCENT:
				zone.set_tile(tx, ty, tile_val)


static func _ensure_connected(zone: ZoneData, start_tile: Vector2i, target_tiles: Array[Vector2i]) -> void:
	if not zone.is_walkable(start_tile.x, start_tile.y):
		_stamp_brush(zone, start_tile, 1, ZoneData.TileType.PATH)
	for target: Vector2i in target_tiles:
		if not zone.is_in_bounds(target.x, target.y):
			continue
		if not zone.is_walkable(target.x, target.y):
			_stamp_brush(zone, target, 1, ZoneData.TileType.PATH)
		if is_reachable(zone, start_tile, target):
			continue
		# Carve wide 3-tile L-corridor so reachability is guaranteed
		var cur: Vector2i = start_tile
		while cur.x != target.x:
			_stamp_brush(zone, cur, 1, ZoneData.TileType.PATH)
			cur.x += 1 if target.x > cur.x else -1
		while cur.y != target.y:
			_stamp_brush(zone, cur, 1, ZoneData.TileType.PATH)
			cur.y += 1 if target.y > cur.y else -1
		_stamp_brush(zone, target, 1, ZoneData.TileType.PATH)


static func _find_walkable_offset(
	zone: ZoneData,
	origin: Vector2i,
	min_r: int,
	max_r: int,
	rng: RandomNumberGenerator
) -> Vector2i:
	if min_r == 0 and zone.is_walkable(origin.x, origin.y):
		return origin
	for _attempt: int in range(16):
		var ox: int = rng.randi_range(-max_r, max_r)
		var oy: int = rng.randi_range(-max_r, max_r)
		if absi(ox) < min_r and absi(oy) < min_r:
			continue
		var candidate: Vector2i = Vector2i(origin.x + ox, origin.y + oy)
		if zone.is_walkable(candidate.x, candidate.y):
			return candidate
	for r: int in range(1, 6):
		for dy: int in range(-r, r + 1):
			for dx: int in range(-r, r + 1):
				if zone.is_walkable(origin.x + dx, origin.y + dy):
					return Vector2i(origin.x + dx, origin.y + dy)
	return origin


static func _has_open_neighbors(zone: ZoneData, tile: Vector2i, min_walkable: int) -> bool:
	var count: int = 0
	for dy: int in range(-1, 2):
		for dx: int in range(-1, 2):
			if dx == 0 and dy == 0:
				continue
			if zone.is_walkable(tile.x + dx, tile.y + dy):
				count += 1
	return count >= min_walkable


static func _is_near_any(tile: Vector2i, list: Array[Vector2i], radius: int) -> bool:
	var r_sq: int = radius * radius
	for other: Vector2i in list:
		var dx: int = tile.x - other.x
		var dy: int = tile.y - other.y
		if dx * dx + dy * dy <= r_sq:
			return true
	return false
