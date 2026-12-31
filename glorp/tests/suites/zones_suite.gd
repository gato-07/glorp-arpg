extends RefCounted
## Zonas grandes: trazado, enlaces, reparto de contenido, colisión, sueño de enemigos, peligros y mapas.

const COMBAT: Array[String] = ["overworld", "ashen_foundry", "crystal_glacier", "volt_marsh", "bone_clockwork", "dungeon_boss"]
const PREV_AREA: Dictionary = {
	"overworld": 13200, "ashen_foundry": 16128, "crystal_glacier": 16576,
	"volt_marsh": 15120, "bone_clockwork": 15680, "dungeon_boss": 12800,
}
const PREV_PACKS: Dictionary = {
	"overworld": 22, "ashen_foundry": 26, "crystal_glacier": 27,
	"volt_marsh": 26, "bone_clockwork": 26, "dungeon_boss": 17,
}
const PREV_CHAMPS: Dictionary = {
	"overworld": 7, "ashen_foundry": 7, "crystal_glacier": 7,
	"volt_marsh": 6, "bone_clockwork": 8, "dungeon_boss": 6,
}
const PREV_PROPS: Dictionary = {
	"overworld": 318, "ashen_foundry": 214, "crystal_glacier": 201,
	"volt_marsh": 344, "bone_clockwork": 140, "dungeon_boss": 186,
}
const OUTDOOR: Array[String] = ["overworld", "crystal_glacier", "volt_marsh"]
const SEEDS_PER_ZONE: int = 20

var _tree: SceneTree
var _check: Callable
var _gs: Node


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	_gs = tree.root.get_node("GameState")
	_layouts()
	_links()
	_floors()
	_data()
	await _world()
	await _menus()


func _layouts() -> void:
	for zid: String in COMBAT:
		var ok_reach: bool = true
		var ok_calm: bool = true
		var ok_inside: bool = true
		var ok_edges: bool = true
		var ok_walk: bool = true
		var ok_width: bool = true
		var ok_routes: bool = true
		var ok_cave: bool = true
		var ok_speed: bool = true
		var ok_props: bool = true
		var ok_packs: bool = true
		var ok_chests: bool = true
		var min_walk_pct: float = 1.0
		var max_gen_ms: int = 0
		var cave_spots: Dictionary = {}
		var chest_sigs: Dictionary = {}
		var min_walk_req: float = 0.55 if OUTDOOR.has(zid) else 0.45
		var max_props_allowed: int = int(ceil(float(PREV_PROPS[zid]) * 1.40))

		for s: int in range(SEEDS_PER_ZONE):
			var seed_val: int = 1000 + s * 7919
			var t0: int = Time.get_ticks_msec()
			var z: ZoneData = ZoneGenerator.generate_zone(zid, seed_val)
			var gen_ms: int = Time.get_ticks_msec() - t0
			max_gen_ms = maxi(max_gen_ms, gen_ms)
			if gen_ms >= 150:
				ok_speed = false
				print("      lenta: %s semilla %d (%d ms)" % [zid, seed_val, gen_ms])

			var arrival: Vector2i = z.spawns["default"] as Vector2i
			var seen: PackedByteArray = ZoneGenerator.flood(z, arrival)
			var targets: Array[Vector2i] = [z.waypoint_tile, z.boss_spawn, z.cave_tile]
			for v: Variant in z.spawns.values():
				targets.append(v as Vector2i)
			for p: Dictionary in z.portals:
				targets.append(p["tile"] as Vector2i)
			for ch: Vector2i in z.chests:
				targets.append(ch)
			var champs: int = 0
			var enemies: int = 0
			for p: Dictionary in z.enemy_packs:
				targets.append(p["tile"] as Vector2i)
				champs += 1 if bool(p["champion"]) else 0
				enemies += (p["enemy_types"] as Array).size()
				for tag: String in z.spawns:
					# Llegada segura: ningún pack a menos de 14 casillas (224 px) de cualquier spawn
					if Vector2(z.spawns[tag] as Vector2i).distance_to(Vector2(p["tile"] as Vector2i)) < 14.0:
						ok_calm = false
						print("      cerca de spawn: %s semilla %d tag %s pack %s" % [zid, seed_val, tag, p["tile"]])
			for h: Dictionary in z.hazards:
				targets.append(h["tile"] as Vector2i)
			for t: Vector2i in targets:
				if t.x < 0 or t.y < 0 or seen[t.y * z.width + t.x] == 0:
					ok_reach = false
					print("      sin camino: %s semilla %d casilla %s" % [zid, seed_val, t])

			var walkable_tiles: int = 0
			for i: int in range(z.tiles.size()):
				var x: int = i % z.width
				var y: int = i / z.width
				var walk: bool = z.is_walkable(x, y)
				if walk:
					walkable_tiles += 1
					if seen[i] == 0:
						ok_inside = false
					if x < 2 or y < 2 or x > z.width - 3 or y > z.height - 3:
						ok_edges = false
			var walk_pct: float = float(walkable_tiles) / float(z.width * z.height)
			min_walk_pct = minf(min_walk_pct, walk_pct)
			if walk_pct < min_walk_req:
				ok_walk = false
				print("      poco abierta: %s semilla %d (%.1f%% < %.0f%%)" % [zid, seed_val, walk_pct * 100.0, min_walk_req * 100.0])

			# Anchura mínima del camino llegada -> jefe (>= 5 casillas obligatorias, 7+ en principal) y >= 3 rutas
			var clr: PackedInt32Array = _clearance_map(z)
			var main_w: int = _bottleneck_width(z, clr, arrival, z.boss_spawn)
			var cave_w: int = _bottleneck_width(z, clr, arrival, z.cave_tile)
			var wp_w: int = _bottleneck_width(z, clr, arrival, z.waypoint_tile)
			if main_w < 7 or cave_w < 5 or wp_w < 5:
				ok_width = false
				print("      estrecho: %s semilla %d (jefe=%d, boca=%d, wp=%d)" % [zid, seed_val, main_w, cave_w, wp_w])
			var routes: int = _distinct_routes(z, clr, arrival, z.boss_spawn, 3)
			if routes < 3:
				ok_routes = false
				print("      pocas rutas: %s semilla %d (%d rutas)" % [zid, seed_val, routes])

			# Boca de caverna: presente, alcanzable, alejada de la llegada y fuera de la sala del jefe
			if z.cave_tile.x < 0 or seen[z.cave_tile.y * z.width + z.cave_tile.x] == 0 or Vector2(z.cave_tile - arrival).length() < 24.0 or z.boss_room_rect.grow(2).has_point(z.cave_tile):
				ok_cave = false
				print("      boca mal colocada: %s semilla %d en %s" % [zid, seed_val, z.cave_tile])
			cave_spots[z.cave_tile] = true
			chest_sigs[str(z.chests)] = true

			if z.props.size() > max_props_allowed:
				ok_props = false
				print("      demasiados props: %s semilla %d (%d > %d)" % [zid, seed_val, z.props.size(), max_props_allowed])
			if z.chests.size() != 7:
				ok_chests = false
			var pack_ratio: float = float(z.enemy_packs.size()) / float(PREV_PACKS[zid])
			if pack_ratio < 1.15 or pack_ratio > 1.35 or champs != int(PREV_CHAMPS[zid]) + 1:
				ok_packs = false
				print("      packs/campeones: %s semilla %d (%d packs x%.2f, %d campeones)" % [zid, seed_val, z.enemy_packs.size(), pack_ratio, champs])

			if s == 0:
				var area_ratio: float = float(z.width * z.height) / float(PREV_AREA[zid])
				print("   %s %dx%d (%.1f%% transitable): %d packs (%d de campeón), %d enemigos, %d cofres, %d props, %d peligros, gen %d ms, boca %s" % [
					zid, z.width, z.height, walk_pct * 100.0, z.enemy_packs.size(), champs, enemies, z.chests.size(), z.props.size(), z.hazards.size(), gen_ms, z.cave_tile])
				_check.call(z.width % 2 == 0 and z.height % 2 == 0 and area_ratio >= 1.38 and area_ratio <= 1.43, "%s: área +40%% (x%.3f, %dx%d)" % [zid, area_ratio, z.width, z.height])
				_check.call(z.chests.size() == 7, "%s: siete cofres (+1)" % zid)

		_check.call(ok_reach, "%s: todo se alcanza andando en %d semillas" % [zid, SEEDS_PER_ZONE])
		_check.call(ok_inside, "%s: sin suelo aislado" % zid)
		_check.call(ok_edges, "%s: el borde del mapa está cerrado" % zid)
		_check.call(ok_calm, "%s: llegada segura (>= 14 casillas) en %d semillas" % [zid, SEEDS_PER_ZONE])
		_check.call(ok_walk, "%s: superficie transitable >= %.0f%% (mín %.1f%%)" % [zid, min_walk_req * 100.0, min_walk_pct * 100.0])
		_check.call(ok_width, "%s: caminos anchos (>= 7 principal, >= 5 secundarios) en %d semillas" % [zid, SEEDS_PER_ZONE])
		_check.call(ok_routes, "%s: al menos 3 rutas distintas llegada-jefe en %d semillas" % [zid, SEEDS_PER_ZONE])
		_check.call(ok_cave and cave_spots.size() >= 6, "%s: boca de caverna alcanzable y variable (%d sitios)" % [zid, cave_spots.size()])
		_check.call(chest_sigs.size() >= 10, "%s: cofres varían entre semillas (%d trazados)" % [zid, chest_sigs.size()])
		_check.call(ok_packs and ok_chests, "%s: packs x~1,25, campeones +1 y 7 cofres en %d semillas" % [zid, SEEDS_PER_ZONE])
		_check.call(ok_props, "%s: props <= +40%% (tope %d)" % [zid, max_props_allowed])
		_check.call(ok_speed, "%s: generación < 150 ms (máx %d ms)" % [zid, max_gen_ms])

		var a: ZoneData = ZoneGenerator.generate_zone(zid, 42)
		var b: ZoneData = ZoneGenerator.generate_zone(zid, 42)
		_check.call(a.tiles == b.tiles and a.chests == b.chests and a.enemy_packs == b.enemy_packs and a.props == b.props and a.cave_tile == b.cave_tile, "%s: misma semilla, mismo mapa" % zid)

	var hub: ZoneData = ZoneGenerator.generate_zone("hub", 5)
	_check.call(hub.width <= 48 + ZoneGenerator.CASINO_WIDTH and hub.height <= 32, "El lobby solo crece por el salón de juego")
	for t: Vector2i in [hub.codex_tile, hub.merchant_tile, hub.trainer_tile, hub.waypoint_tile, hub.dispenser_tile]:
		_check.call(ZoneGenerator.is_reachable(hub, hub.spawns["default"] as Vector2i, t), "Lobby: se llega a %s" % t)


## Distancia de Chebyshev a la casilla no transitable más cercana (clearance >= 3 => paso 5x5; >= 4 => 7x7).
func _clearance_map(z: ZoneData) -> PackedInt32Array:
	var w: int = z.width
	var h: int = z.height
	var n: int = w * h
	var dist: PackedInt32Array = PackedInt32Array()
	dist.resize(n)
	dist.fill(999)
	var queue: PackedInt32Array = PackedInt32Array()
	for y: int in range(h):
		for x: int in range(w):
			var idx: int = y * w + x
			if not z.is_walkable(x, y):
				dist[idx] = 0
				queue.append(idx)
	var head: int = 0
	var dirs: Array[Vector2i] = [
		Vector2i(-1, 0), Vector2i(1, 0), Vector2i(0, -1), Vector2i(0, 1),
		Vector2i(-1, -1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(1, 1),
	]
	while head < queue.size():
		var cur: int = queue[head]
		head += 1
		var cx: int = cur % w
		var cy: int = cur / w
		var nd: int = dist[cur] + 1
		for d: Vector2i in dirs:
			var nx: int = cx + d.x
			var ny: int = cy + d.y
			if nx < 0 or ny < 0 or nx >= w or ny >= h:
				continue
			var ni: int = ny * w + nx
			if nd < dist[ni]:
				dist[ni] = nd
				queue.append(ni)
	return dist


## Mayor anchura garantizada (2*clr - 1) de un camino continuo entre `from` y `to`.
func _bottleneck_width(z: ZoneData, clr: PackedInt32Array, from: Vector2i, to: Vector2i) -> int:
	if to.x < 0 or to.y < 0:
		return 0
	for min_c: int in [5, 4, 3, 2, 1]:
		if _path_with_clearance(z, clr, from, to, min_c, PackedByteArray()).size() > 0:
			return min_c * 2 - 1
	return 0


## Cuenta rutas espacialmente separadas (al menos 5 casillas de ancho) entre llegada y jefe.
func _distinct_routes(z: ZoneData, clr: PackedInt32Array, from: Vector2i, to: Vector2i, want: int) -> int:
	var blocked: PackedByteArray = PackedByteArray()
	blocked.resize(z.width * z.height)
	var found: int = 0
	var w: int = z.width
	var h: int = z.height
	for _k: int in range(want):
		var path: PackedInt32Array = _path_with_clearance(z, clr, from, to, 3, blocked)
		if path.is_empty():
			break
		found += 1
		# Bloquea la banda central de esta ruta para obligar a la siguiente a tomar otro corredor
		for idx: int in path:
			var px: int = idx % w
			var py: int = idx / w
			var pt: Vector2i = Vector2i(px, py)
			if Vector2(pt - from).length() < 16.0 or z.boss_room_rect.grow(3).has_point(pt):
				continue
			for dy: int in range(-4, 5):
				var ny: int = py + dy
				if ny < 0 or ny >= h:
					continue
				for dx: int in range(-4, 5):
					var nx: int = px + dx
					if nx >= 0 and nx < w:
						blocked[ny * w + nx] = 1
	return found


func _path_with_clearance(z: ZoneData, clr: PackedInt32Array, from: Vector2i, to: Vector2i, min_c: int, blocked: PackedByteArray) -> PackedInt32Array:
	var w: int = z.width
	var h: int = z.height
	var start: int = from.y * w + from.x
	var goal: int = to.y * w + to.x
	if clr[start] < min_c or clr[goal] < min_c:
		return PackedInt32Array()
	var prev: PackedInt32Array = PackedInt32Array()
	prev.resize(w * h)
	prev.fill(-1)
	prev[start] = start
	var queue: PackedInt32Array = PackedInt32Array([start])
	var head: int = 0
	var steps: PackedInt32Array = PackedInt32Array([1, -1, w, -w])
	var has_block: bool = not blocked.is_empty()
	while head < queue.size():
		var cur: int = queue[head]
		head += 1
		if cur == goal:
			var out: PackedInt32Array = PackedInt32Array()
			var p: int = goal
			while p != start:
				out.append(p)
				p = prev[p]
			out.append(start)
			return out
		for d: int in steps:
			var n: int = cur + d
			if n < 0 or n >= prev.size() or prev[n] != -1:
				continue
			if clr[n] < min_c or (has_block and blocked[n] != 0):
				continue
			prev[n] = cur
			queue.append(n)
	return PackedInt32Array()


## Cada portal lleva a una zona cuyo punto de llegada existe, y hay camino de vuelta.
func _links() -> void:
	var made: Dictionary = {}
	for e: Dictionary in ZoneRegistry.ZONES:
		made[e["id"]] = ZoneGenerator.generate_zone(str(e["id"]), 9)
		_check.call((made[e["id"]] as ZoneData).id == str(e["id"]) and (made[e["id"]] as ZoneData).display_name == str(e["name"]), "%s se genera con su nombre" % e["id"])
	var order: Array[String] = []
	for e: Dictionary in ZoneRegistry.route(): # las cavernas, en caves_suite
		order.append(str(e["id"]))
	for i: int in range(order.size()):
		var goes: Array[String] = []
		for p: Dictionary in (made[order[i]] as ZoneData).portals:
			goes.append(str(p["target_zone"]))
			var dest: ZoneData = made[p["target_zone"]] as ZoneData
			_check.call(dest.spawns.has(str(p["target_spawn"])), "%s -> %s llega a %s" % [order[i], p["target_zone"], p["target_spawn"]])
			_check.call(str(p["label"]) == dest.display_name, "%s: el portal nombra su destino" % order[i])
		_check.call(i == order.size() - 1 or goes.has(order[i + 1]), "%s: portal a la zona siguiente" % order[i])
		_check.call(i == 0 or goes.has(order[i - 1]), "%s: portal de vuelta" % order[i])


func _floors() -> void:
	for e: Dictionary in ZoneRegistry.ZONES:
		var z: ZoneData = ZoneGenerator.generate_zone(str(e["id"]), 3)
		var img: Image = FloorPainter.paint(z)
		_check.call(img.get_size() == Vector2i(z.width, z.height) * 16, "%s: el suelo cubre el mapa" % z.id)
		_check.call(FloorPainter.paint(z).get_data() == img.get_data(), "%s: el suelo no cambia al repintarlo" % z.id)
	for id: String in BiomeArt.FRAMES:
		var frames: Array[Texture2D] = PixelArtFactory.get_animation_frames(id, "idle")
		_check.call(frames.size() == int(BiomeArt.FRAMES[id]), "%s: %d fotogramas" % [id, frames.size()])
		var moves: bool = false
		for f: Texture2D in frames:
			moves = moves or f.get_image().get_data() != frames[0].get_image().get_data()
		_check.call(moves or frames.size() == 1, "%s se mueve" % id) # las piezas inertes traen uno solo
	for zid: String in ["volt_marsh", "bone_clockwork"]:
		var used: Dictionary = {}
		for p: Dictionary in ZoneGenerator.generate_zone(zid, 3).props:
			if BiomeArt.has_sprite(str(p["prop_id"])):
				used[p["prop_id"]] = true
		_check.call(used.size() >= 5, "%s usa %d props propios" % [zid, used.size()])


func _data() -> void:
	var z: ZoneData = ZoneData.new()
	z.id = "overworld"
	z.init_buffers(6, 6, ZoneData.TileType.WALL)
	z.set_tile(2, 2, ZoneData.TileType.FLOOR)
	z.set_tile(3, 2, ZoneData.TileType.GAP)
	_check.call(not z.is_walkable(3, 2) and z.is_walkable_world(Vector2(56, 40)), "Sobre el agua no se anda pero sí se dispara")
	_check.call(not z.is_walkable_world(Vector2(72, 40)), "Los muros paran los proyectiles")
	_check.call(z.chest_key(Vector2i(3, 4)) != "overworld:3,4", "Las claves de cofres antiguas no abren cofres nuevos")
	var before: int = z.explored_version
	z.reveal_around(Vector2i(2, 2), 2)
	var after: int = z.explored_version
	z.reveal_around(Vector2i(2, 2), 2)
	_check.call(after > before and z.explored_version == after, "El mapa solo se marca para repintar si hay novedad")


func _awake(e: Enemy) -> bool:
	return e.can_process() and e.visible


func _world() -> void:
	_gs.call("start_new_run", 777)
	var w: WorldRoot = (load("res://src/world/world_root.tscn") as PackedScene).instantiate() as WorldRoot
	_tree.root.add_child(w)
	await _tree.process_frame
	var player: Player = w.get_player()

	for zid: String in COMBAT:
		var t0: int = Time.get_ticks_msec()
		w.load_zone(zid, "default")
		var ms: int = Time.get_ticks_msec() - t0
		player.set("_invuln_timer", 9999.0)
		print("   %s carga en %d ms" % [zid, ms])
		# Margen amplio: las suites corren en paralelo en una máquina cargada
		_check.call(ms < 4000, "%s: carga en tiempo razonable" % zid)
		var far_awake: int = 0
		var near_asleep: int = 0
		var total: int = 0
		for n: Node in _tree.get_nodes_in_group("enemies"):
			if n is Enemy and not n.is_queued_for_deletion():
				total += 1
				var d: float = (n as Enemy).global_position.distance_to(player.global_position)
				far_awake += 1 if d > WorldRoot.SLEEP_DIST and _awake(n as Enemy) else 0
				near_asleep += 1 if d < WorldRoot.WAKE_DIST and not _awake(n as Enemy) else 0
		_check.call(total > 40 and far_awake == 0 and near_asleep == 0, "%s: %d enemigos, los lejanos nacen dormidos" % [zid, total])
		_colliders(w, zid)
		await _tree.process_frame

	await _sleep_cycle(w, player)
	await _hazards(w, player)
	await _shots(w, player)
	w.queue_free()
	await _tree.process_frame


## La colisión fusionada debe cubrir exactamente lo sólido junto al suelo y nunca pisar suelo.
func _colliders(w: WorldRoot, zid: String) -> void:
	var z: ZoneData = w.current_zone
	var cover: PackedByteArray = PackedByteArray()
	cover.resize(z.width * z.height)
	var count: int = 0
	for body_name: String in ["_wall_body", "_water_body"]:
		var body: StaticBody2D = w.get_node("ZoneRenderer").get(body_name) as StaticBody2D
		for o: int in body.get_shape_owners():
			var shape: RectangleShape2D = body.shape_owner_get_shape(o, 0) as RectangleShape2D
			var r: Rect2 = Rect2(body.shape_owner_get_transform(o).origin - shape.size * 0.5, shape.size)
			count += 1
			for y: int in range(int(r.position.y) / 16, int(r.end.y) / 16):
				for x: int in range(int(r.position.x) / 16, int(r.end.x) / 16):
					cover[y * z.width + x] = 1
	var bad: int = 0
	for y: int in range(1, z.height - 1):
		for x: int in range(1, z.width - 1):
			var covered: bool = cover[y * z.width + x] != 0
			if z.is_walkable(x, y):
				bad += 1 if covered else 0
				for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					if not z.is_walkable(x + d.x, y + d.y) and cover[(y + d.y) * z.width + x + d.x] == 0:
						bad += 1
	_check.call(bad == 0, "%s: la colisión calca los muros" % zid)
	_check.call(count < 800, "%s: %d rectángulos de colisión" % [zid, count])


func _sleep_cycle(w: WorldRoot, player: Player) -> void:
	w.load_zone("ashen_foundry", "default")
	player.set("_invuln_timer", 9999.0)
	var sleeper: Enemy = null
	for n: Node in _tree.get_nodes_in_group("enemies"):
		if n is Enemy and not n.is_queued_for_deletion() and not _awake(n as Enemy):
			sleeper = n as Enemy
			break
	_check.call(sleeper != null, "Hay enemigos dormidos")
	if sleeper == null:
		return
	var home: Vector2 = player.global_position
	var post: Vector2 = sleeper.global_position
	for i: int in range(10):
		await _tree.physics_frame
	_check.call(sleeper.global_position == post, "Dormido no se mueve")
	sleeper.take_damage(1.0, GameEnums.DamageType.PHYSICAL)
	_check.call(sleeper.hp < sleeper.max_hp, "Dormido también recibe daño")

	player.global_position = post + Vector2(60.0, 0.0)
	w.call("_update_enemy_sleep")
	_check.call(_awake(sleeper), "Despierta al acercarse")
	for i: int in range(40):
		await _tree.physics_frame
	_check.call(sleeper.global_position != post, "Despierto persigue al jugador")

	sleeper.status.apply_slow(0.5, 30.0)
	player.global_position = home
	w.call("_update_enemy_sleep")
	var held: bool = _awake(sleeper)
	sleeper.status.clear()
	w.call("_update_enemy_sleep")
	held = held and _awake(sleeper) # lo hirieron: sigue en guardia
	sleeper.alert.left = 0.0
	w.call("_update_enemy_sleep")
	_check.call(held and not _awake(sleeper), "Vuelve a dormir cuando no le queda ningún efecto ni sigue en guardia")
	var boss: Node = _tree.get_first_node_in_group("boss")
	_check.call(boss != null and boss.can_process(), "El jefe no se duerme")


func _hazards(w: WorldRoot, player: Player) -> void:
	_check.call(ZoneHazards.stage_at(0.0) == 0 and ZoneHazards.stage_at(ZoneHazards.WARN_AT + 0.1) == 1 and ZoneHazards.stage_at(ZoneHazards.FIRE_AT + 0.1) == 2, "Peligros: reposo, aviso y descarga")
	for zid: String in ["volt_marsh", "bone_clockwork"]:
		w.load_zone(zid, "default")
		var z: ZoneData = w.current_zone
		_check.call(z.hazards.size() >= 10, "%s: %d peligros" % [zid, z.hazards.size()])
		for n: Node in _tree.get_nodes_in_group("enemies"):
			n.process_mode = Node.PROCESS_MODE_DISABLED
		w.set_process(false)
		player.global_position = z.tile_to_world(z.hazards[0]["tile"] as Vector2i)
		player.set("_invuln_timer", 0.0)
		_gs.set("current_hp", _gs.get("computed_stats").max_hp)
		_gs.set("current_shield", 0.0)
		var full: float = float(_gs.get("current_hp"))
		var hit: bool = false
		for i: int in range(400):
			await _tree.physics_frame
			if float(_gs.get("current_hp")) < full - 0.5:
				hit = true
				break
		_check.call(hit, "%s: la descarga hiere a quien se queda encima" % zid)
		w.set_process(true)


## En la ciénaga un disparo cruza el agua; contra un muro se detiene.
func _shots(w: WorldRoot, player: Player) -> void:
	w.load_zone("volt_marsh", "default")
	player.set("_invuln_timer", 9999.0)
	var z: ZoneData = w.current_zone
	var from: Vector2i = Vector2i(-1, -1)
	for y: int in range(5, z.height - 5):
		for x: int in range(5, z.width - 12):
			var clear: bool = z.is_walkable(x, y)
			for k: int in range(1, 6):
				clear = clear and z.get_tile(x + k, y) == ZoneData.TileType.GAP and z.get_tile(x + k, y - 1) == ZoneData.TileType.GAP and z.get_tile(x + k, y + 1) == ZoneData.TileType.GAP
			if clear and from.x < 0:
				from = Vector2i(x, y)
	_check.call(from.x >= 0, "Hay orilla desde la que disparar")
	var shot: Node2D = (load("res://src/entities/projectile.tscn") as PackedScene).instantiate() as Node2D
	shot.set("world_zone", z)
	w.get_effects_layer().add_child(shot)
	shot.call("setup", z.tile_to_world(from), Vector2.RIGHT, 300.0, 1.0, GameEnums.DamageType.PHYSICAL, true, "proj_arcane")
	var reached: float = 0.0
	for i: int in range(30):
		await _tree.physics_frame
		if not is_instance_valid(shot) or shot.is_queued_for_deletion():
			break
		reached = shot.global_position.x - z.tile_to_world(from).x
	_check.call(reached > 64.0, "El disparo cruza el agua (%.0f px)" % reached)


func _menus() -> void:
	for e: Dictionary in ZoneRegistry.ZONES:
		_gs.call("discover_zone", str(e["id"]))
	var modal: WaypointModal = WaypointModal.new()
	_tree.root.add_child(modal)
	modal.open_modal()
	await _tree.process_frame
	await _tree.process_frame
	_check.call(modal.get_combined_minimum_size().y <= 273.0, "El menú de viaje con %d zonas mide %.0f px" % [ZoneRegistry.route().size(), modal.get_combined_minimum_size().y])
	for btn: Button in modal.get("_zone_buttons").values():
		var row: Control = btn.get_child(0) as Control
		_check.call(row.get_combined_minimum_size().x <= btn.size.x - 16.0 and row.get_combined_minimum_size().y <= btn.size.y, "La fila cabe en su botón")
	modal.queue_free()

	var map: MinimapOverlay = MinimapOverlay.new()
	map.visible = false
	map.zone_ref = ZoneGenerator.generate_zone("crystal_glacier", 1)
	map.zone_ref.reveal_around(Vector2i(16, 56), 9)
	_tree.root.add_child(map)
	map.position = Vector2(400, 38)
	map.cycle()
	_check.call(map.visible and not map.is_large(), "Tab abre el minimapa")
	map.cycle()
	_check.call(map.is_large() and map.position.y + map.size.y <= 273.0, "Otra vez Tab abre el mapa grande, que cabe sobre el HUD")
	var map_fit: float = minf((map.size.x - 8.0) / float(map.zone_ref.width), (map.size.y - 22.0) / float(map.zone_ref.height))
	var map_cell: float = clampf(floorf(map_fit * 2.0) * 0.5, 1.0, 5.0)
	_check.call(float(map.zone_ref.width) * map_cell <= map.size.x - 8.0 and float(map.zone_ref.height) * map_cell <= map.size.y - 22.0, "El mapa grande enseña la zona entera")
	map.cycle()
	_check.call(not map.visible and map.position == Vector2(400, 38), "La tercera lo cierra y vuelve a su esquina")
	map.call("_refresh_map", Vector2i(16, 56))
	var img: Image = map.get("_map_img") as Image
	_check.call(img.get_pixel(16, 56).a > 0.0 and img.get_pixel(100, 56).a == 0.0, "El mapa solo enseña lo explorado")
	map.zone_ref.reveal_around(Vector2i(19, 56), 9)
	map.call("_refresh_map", Vector2i(19, 56))
	_check.call(img.get_pixel(28, 56).a > 0.0, "El mapa se amplía al avanzar")
	map.queue_free()
	await _tree.process_frame
