extends RefCounted
## Dunas de Vidrio, Colmena de Ámbar y Archivo sin Fondo con sus cavernas: trazado con muchas
## semillas, enlaces, elencos (también en las zonas viejas), niveles, partidas viejas y arte propio.

const NEW: Array[String] = ["glass_dunes", "amber_hive", "endless_archive"]
const TYPES: Dictionary = {"glass_dunes": GameEnums.ZoneType.GLASS_DUNES, "amber_hive": GameEnums.ZoneType.AMBER_HIVE, "endless_archive": GameEnums.ZoneType.ENDLESS_ARCHIVE}
const SEEDS: int = 14
const CAVE_SEEDS: int = 20
## Todo lo que en el juego es una seta o suelta esporas.
const FUNGI: Array[String] = ["prop_cave_shroom", "spore_pod", "caps", "stalks"]

var _tree: SceneTree
var _check: Callable
var _gs: Node


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	_gs = tree.root.get_node("GameState")
	_registry()
	_layouts()
	_caves()
	_casts()
	_no_fungi()
	_art()
	_saves()
	_quests()


func _registry() -> void:
	var route: Array[Dictionary] = ZoneRegistry.route()
	_check.call(str(route[-1]["id"]) == "endless_archive" and ZoneRegistry.is_last("endless_archive") and not ZoneRegistry.is_last("dungeon_boss"), "El Archivo cierra el viaje")
	_check.call(ZoneRegistry.level_for("dungeon_boss", 40) == 16 and ZoneRegistry.level_for("dungeon_boss_cave2", 40) == 18, "La Catedral y su cripta tienen techo")
	_check.call(ZoneRegistry.level_for("endless_archive", 40) == 40 and ZoneRegistry.level_for("endless_archive_cave2", 40) == 40, "El Archivo y su depósito no tienen techo")
	var want: Dictionary = {"glass_dunes": [7, 16, 17, 18, "boss_scorpion"], "amber_hive": [8, 19, 20, 21, "boss_queen"], "endless_archive": [9, 22, 23, 24, "boss_librarian"]}
	for id: String in NEW:
		var row: Dictionary = ZoneRegistry.get_zone(id)
		var w: Array = want[id]
		var floors: Array[String] = ZoneRegistry.caves_of(id)
		_check.call(int(row["tier"]) == w[0] and int(row["min_level"]) == w[1] and row["boss"] == w[4] and floors.size() == 2, "%s: tier, nivel, jefe y dos plantas" % id)
		_check.call(ZoneRegistry.step_of(floors[0]) == w[2] and ZoneRegistry.step_of(floors[1]) == w[3], "%s: niveles de sus cavernas" % id)
		for f: String in floors:
			_check.call(ZoneRegistry.cast_of(id).has(str(ZoneRegistry.guardian_of(f)["type"])), "%s: su guardián es del elenco" % f)
	for z: Dictionary in ZoneRegistry.ZONES:
		if z["kind"] != "hub":
			_check.call(ZoneDifficulty.ENEMY_HP.size() >= ZoneRegistry.step_of(str(z["id"])), "%s tiene paso de dureza" % z["id"])


func _layouts() -> void:
	var probe: RefCounted = (load("res://tests/suites/zones_suite.gd") as GDScript).new() as RefCounted
	for id: String in NEW:
		var bad: Dictionary = {}
		var fail := func(what: String, s: int) -> void:
			bad[what] = "%s, semilla %d" % [what, s] if not bad.has(what) else bad[what]
		var mouths: Dictionary = {}
		var shapes: Dictionary = {}
		var worst_ms: int = 0
		var low: float = 1.0
		for k: int in range(SEEDS):
			var s: int = 1000 + k * 7919
			var t0: int = Time.get_ticks_msec()
			var z: ZoneData = ZoneGenerator.generate_zone(id, s)
			worst_ms = maxi(worst_ms, Time.get_ticks_msec() - t0)
			var home: Vector2i = z.spawns["default"] as Vector2i
			var seen: PackedByteArray = ZoneGenerator.flood(z, home)
			var must: Array = [z.waypoint_tile, z.boss_spawn, z.cave_tile] + z.spawns.values() + z.chests
			for list: Array in [z.portals, z.enemy_packs, z.hazards, z.pois]:
				for e: Dictionary in list:
					must.append(e["tile"])
			for t: Vector2i in must:
				if t.x < 0 or seen[t.y * z.width + t.x] == 0:
					fail.call("algo no se alcanza en %s" % t, s)
			var walk: int = 0
			for i: int in range(z.tiles.size()):
				var x: int = i % z.width
				var y: int = i / z.width
				if z.is_walkable(x, y):
					walk += 1
					if seen[i] == 0:
						fail.call("suelo aislado", s)
					if x < 2 or y < 2 or x > z.width - 3 or y > z.height - 3:
						fail.call("borde abierto", s)
			low = minf(low, float(walk) / float(z.tiles.size()))
			for p: Dictionary in z.enemy_packs:
				for v: Variant in z.spawns.values():
					if Vector2((v as Vector2i) - (p["tile"] as Vector2i)).length() < 14.0:
						fail.call("grupo junto a una llegada", s)
			var clr: PackedInt32Array = probe.call("_clearance_map", z)
			var main_w: int = probe.call("_bottleneck_width", z, clr, home, z.boss_spawn)
			if main_w < 7:
				fail.call("camino al jefe de %d" % main_w, s)
			for t: Vector2i in [z.cave_tile, z.waypoint_tile]:
				if int(probe.call("_bottleneck_width", z, clr, home, t)) < 5:
					fail.call("camino estrecho", s)
			if int(probe.call("_distinct_routes", z, clr, home, z.boss_spawn, 3)) < 3:
				fail.call("menos de tres rutas", s)
			if Vector2(z.cave_tile - home).length() < 24.0 or z.boss_room_rect.grow(2).has_point(z.cave_tile):
				fail.call("boca mal puesta", s)
			if z.chests.size() != 7 or z.enemy_packs.size() < 28 or z.enemy_packs.size() > 36 or z.hazards.size() < 5:
				fail.call("contenido (%d cofres, %d grupos, %d peligros)" % [z.chests.size(), z.enemy_packs.size(), z.hazards.size()], s)
			if z.pois.size() < 3:
				fail.call("faltan lugares (%d)" % z.pois.size(), s)
			mouths[z.cave_tile] = true
			shapes[hash(z.tiles)] = true
		_check.call(bad.is_empty(), "%s: %d semillas sanas %s" % [id, SEEDS, bad.values()])
		_check.call(low >= 0.45, "%s: transitable %.0f%% como poco" % [id, low * 100.0])
		_check.call(mouths.size() >= 6 and shapes.size() == SEEDS, "%s: cambia con la semilla (%d bocas)" % [id, mouths.size()])
		_check.call(worst_ms < 400, "%s: se genera en %d ms" % [id, worst_ms])
		var a: ZoneData = ZoneGenerator.generate_zone(id, 777)
		var b: ZoneData = ZoneGenerator.generate_zone(id, 777)
		_check.call(a.tiles == b.tiles and a.props == b.props and a.enemy_packs == b.enemy_packs, "%s: misma semilla, mismo mapa" % id)
		_check.call(a.zone_type == TYPES[id] and a.width % 2 == 0 and a.height % 2 == 0, "%s: tipo propio" % id)
		var goes: Array = a.portals.map(func(p: Dictionary) -> String: return p["target_zone"])
		for step: int in [-1, 1]:
			var to: String = ZoneRegistry.neighbor(id, step)
			_check.call(to == "" or goes.has(to), "%s: portal a %s" % [id, to])
	var dome: ZoneData = ZoneGenerator.generate_zone("dungeon_boss", 777)
	_check.call(dome.portals.any(func(p: Dictionary) -> bool: return p["target_zone"] == "glass_dunes") and dome.spawns.has("from_glass_dunes"), "De la Catedral se sale a las Dunas")


func _caves() -> void:
	for id: String in NEW:
		var mother: ZoneData = ZoneGenerator.generate_zone(id, 5)
		var floors: Array[String] = ZoneRegistry.caves_of(id)
		var sizes: Dictionary = {}
		for f: String in floors:
			var ok: bool = true
			for k: int in range(CAVE_SEEDS):
				var z: ZoneData = ZoneGenerator.generate_zone(f, 40 + k * 613)
				var seen: PackedByteArray = ZoneGenerator.flood(z, z.spawns["default"] as Vector2i)
				var must: Array = [z.guardian_tile] + z.spawns.values() + z.chests
				for p: Dictionary in z.portals + z.enemy_packs:
					must.append(p["tile"])
				for t: Vector2i in must:
					ok = ok and t.x >= 0 and seen[t.y * z.width + t.x] != 0
				ok = ok and Vector2(z.guardian_tile - (z.spawns["default"] as Vector2i)).length() >= 20.0 and z.enemy_packs.size() >= 6
				sizes[Vector2i(z.width, z.height)] = true
				var share: float = float(z.width * z.height) / float(mother.width * mother.height)
				ok = ok and share >= 0.25 and share <= 0.35
			_check.call(ok, "%s: %d semillas se recorren enteras" % [f, CAVE_SEEDS])
		_check.call(sizes.size() == 2, "%s: sus dos plantas no son la misma" % id)


func _casts() -> void:
	for row: Dictionary in ZoneRegistry.ZONES:
		var id: String = row["id"]
		if row["kind"] == "hub":
			continue
		var cast: Array[String] = ZoneRegistry.cast_of(id)
		var stray: Dictionary = {}
		var seen: Dictionary = {}
		for s: int in range(6):
			for p: Dictionary in ZoneGenerator.generate_zone(id, 90 + s * 31).enemy_packs:
				for t: String in p["enemy_types"]:
					seen[t] = true
					if not cast.has(t):
						stray[t] = true
		_check.call(stray.is_empty(), "%s: solo enemigos de su elenco %s" % [id, stray.keys()])
		_check.call(row["kind"] == "cave" or seen.size() == cast.size(), "%s: sale todo su elenco (%s)" % [id, seen.keys()])
		_check.call(row["kind"] != "cave" or row["tier"] == 1 or cast.has(str(ZoneRegistry.guardian_of(id)["type"])), "%s: guardián del elenco" % id)


func _no_fungi() -> void:
	for row: Dictionary in ZoneRegistry.ZONES:
		var id: String = row["id"]
		if id == "overworld" or ZoneRegistry.parent_of(id) == "overworld":
			continue
		var z: ZoneData = ZoneGenerator.generate_zone(id, 4242)
		var found: Array[String] = []
		for p: Dictionary in z.props:
			if FUNGI.has(str(p["prop_id"])):
				found.append(str(p["prop_id"]))
		for k: String in BreakableArt.kinds_of(z):
			if FUNGI.has(k):
				found.append(k)
		var sets: Dictionary = FloorDetails.SETS.get(z.zone_type, {})
		for part: String in sets:
			for e: Array in sets[part]:
				if FUNGI.has(str(e[0])):
					found.append(str(e[0]))
		for e: Array in FoliageArt.plants_of(z):
			if FUNGI.has(str(e[0])):
				found.append(str(e[0]))
		_check.call(found.is_empty(), "%s: ni una seta %s" % [id, found])


func _art() -> void:
	var floors: Dictionary = {}
	for id: String in NEW:
		var type: int = TYPES[id]
		_check.call(FloorDetails.SETS.has(type) and FloorSurface.LOOKS.has(type) and FloorSurface.CAVES.has(type) and FoliageArt.LOOKS.has(type) and BreakableArt.SETS.has(type) and AmbientParticles.LAYERS.has(type) and LightField.MOODS.has(id), "%s: suelo, plantas, rompibles, aire y luz propios" % id)
		_check.call(ZoneTransition.MOTIF_BY_ZONE.has(id), "%s: transición propia" % id)
		_check.call(BiomeArt.has_sprite("cave_mouth_" + id), "%s: boca de caverna propia" % id)
		var used: Dictionary = {}
		for zid: String in [id] + ZoneRegistry.caves_of(id):
			var z: ZoneData = ZoneGenerator.generate_zone(zid, 31)
			for p: Dictionary in z.props:
				used[str(p["prop_id"])] = true
			if zid != id + "_cave2":
				floors[FloorPainter.paint(z).get_data().hex_encode().md5_text()] = true
			for h: Dictionary in z.hazards:
				used["hazard_" + str(h["kind"])] = true
		var own: int = 0
		for p: String in used:
			var frames: Array[Texture2D] = PixelArtFactory.get_animation_frames(p, "idle")
			var box: Rect2i = frames[0].get_image().get_used_rect() if not frames.is_empty() else Rect2i()
			own += 1 if FarProps.FRAMES.has(p) else 0
			_check.call(box.get_area() > 40 and (not FarProps.FRAMES.has(p) or frames.size() == int(FarProps.FRAMES[p])), "%s: %s se dibuja" % [id, p])
		_check.call(own >= 7, "%s: %d piezas de decorado propias" % [id, own])
	_check.call(floors.size() == 6, "Seis suelos distintos")


## Una partida de cuando la Catedral era el final: carga y encuentra abiertas las Dunas.
func _saves() -> void:
	_gs.call("start_new_run", 99)
	var d: Dictionary = _gs.call("to_dict")
	d["level"] = 20
	d["zones"] = ["hub", "overworld", "dungeon_boss"]
	d["bosses"] = ["dungeon_boss"]
	_gs.call("load_dict", d)
	_check.call((_gs.get("discovered_zones") as Dictionary).has("glass_dunes") and not (_gs.get("discovered_zones") as Dictionary).has("amber_hive"), "Quien venció al Arconte tiene las Dunas en el mapa")
	d["bosses"] = ["bone_clockwork"]
	_gs.call("load_dict", d)
	_check.call(not (_gs.get("discovered_zones") as Dictionary).has("glass_dunes"), "Quien no, no")


func _quests() -> void:
	for id: String in NEW:
		var boss: String = ZoneRegistry.get_zone(id)["boss"]
		var mine: Array = QuestCatalog.MAIN_QUESTS.filter(func(q: Dictionary) -> bool: return q["zone_id"] == id)
		var again: Array = QuestCatalog.REPEATABLE_TEMPLATES.filter(func(q: Dictionary) -> bool: return q["zone_id"] == id)
		_check.call(mine.size() == 1 and again.size() == 1 and mine[0]["boss_type"] == boss and int(mine[0]["req_tier"]) == ZoneRegistry.tier_of(id), "%s: un encargo y su repetible" % id)
		_check.call(ItemDatabase.get_item_data(mine[0]["item_id"]) != null and ItemArt.has_icon(mine[0]["item_id"]), "%s: el objeto del encargo existe" % id)
		_check.call(not CodexData.get_entry("world_" + id).is_empty(), "%s: ficha en el códice" % id)
	# La cadena ya terminada antes de que creciera no deja a nadie sin encargos
	_gs.call("start_new_run", 99)
	var ql: QuestLog = QuestLog.new()
	for q: Dictionary in QuestCatalog.MAIN_QUESTS:
		if int(q["req_tier"]) <= 6:
			ql.completed[q["id"]] = true
	(_gs.get("defeated_bosses") as Dictionary)["dungeon_boss"] = true
	_gs.call("open_past_archon")
	_check.call(ql.available_quests().any(func(q: Dictionary) -> bool: return q["id"] == "q_sunglasses"), "Cadena vieja: sigue por las Dunas")
	ql.completed["q_sunglasses"] = true
	var offers: Array[Dictionary] = ql.available_quests()
	_check.call(not offers.is_empty() and offers.all(func(q: Dictionary) -> bool: return bool(q["repeatable"])), "Mientras no llega a la zona siguiente, repetibles")
	_gs.call("start_new_run", 99)
