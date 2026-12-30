extends RefCounted
## Lugares de interés: reparto en muchos mapas y cada tipo, de principio a fin.

var _tree: SceneTree = null
var _check: Callable
var _probe: NetProbe = null
var _wr: WorldRoot = null


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	_test_placement()
	_test_art()
	_probe = NetProbe.boot(tree, 99, "Iris")
	_wr = _probe.world()
	await tree.process_frame
	await _test_kinds()
	await _test_clear()
	_test_net_junk()
	_wr.queue_free()
	_probe.queue_free()
	await tree.process_frame


func _test_placement() -> void:
	var kinds: Dictionary = {}
	var bad: Array[String] = []
	var counts: Dictionary = {}
	for z: Dictionary in ZoneRegistry.ZONES:
		var id: String = str(z["id"])
		if ZoneRegistry.tier_of(id) == 0:
			continue
		if ZoneRegistry.is_cave(id):
			_check.call(ZoneGenerator.generate_zone(id, 1000).pois.is_empty(), "%s: las cavernas no llevan lugares" % id)
			continue
		var least: int = 2 if ZoneRegistry.kind_of(id) == "mid" else 3
		for s: int in range(14):
			var zone: ZoneData = ZoneGenerator.generate_zone(id, 1000 + s * 7919)
			var seen: PackedByteArray = ZoneGenerator.flood(zone, zone.spawns["default"] as Vector2i)
			counts[zone.pois.size()] = int(counts.get(zone.pois.size(), 0)) + 1
			if zone.pois.size() < least or zone.pois.size() > least + 2:
				bad.append("%s/%d: %d lugares" % [id, s, zone.pois.size()])
			var here: Dictionary = {}
			for p: Dictionary in zone.pois:
				var t: Vector2i = p["tile"]
				kinds[p["kind"]] = int(kinds.get(p["kind"], 0)) + 1
				if here.has(p["kind"]):
					bad.append("%s/%d: %s repetido" % [id, s, p["kind"]])
				here[p["kind"]] = true
				if seen[t.y * zone.width + t.x] == 0:
					bad.append("%s/%d: %s inalcanzable" % [id, s, p["kind"]])
				if zone.boss_room_rect.has_point(t) or zone.chests.has(t) or zone.portals.any(func(q: Dictionary) -> bool: return Vector2(t - (q["tile"] as Vector2i)).length() < 5.0) or zone.chests.any(func(c: Vector2i) -> bool: return Vector2(t - c).length() < 4.0):
					bad.append("%s/%d: %s encima de algo" % [id, s, p["kind"]])
	_check.call(bad.is_empty(), "112 mapas con 3-5 lugares (2-4 los de paso) distintos y alcanzables %s %s" % [counts, bad.slice(0, 6)])
	_check.call(kinds.size() == PoiCatalog.KINDS.size(), "Salen todos los tipos %s" % kinds)
	var a: ZoneData = ZoneGenerator.generate_zone("volt_marsh", 5)
	_check.call(a.pois == ZoneGenerator.generate_zone("volt_marsh", 5).pois and a.pois != ZoneGenerator.generate_zone("volt_marsh", 6).pois, "Misma semilla, mismos lugares; otra, otros")


func _test_art() -> void:
	var looks: Dictionary = {}
	for biome: String in PoiArt.BIOMES:
		for kind: String in PoiCatalog.KINDS:
			for stage: int in range(3):
				var v: String = "fury" if kind == "shrine" else ""
				var frames: Array[Texture2D] = PoiArt.frames(kind, v, biome, stage)
				if stage == 0:
					looks[hash(frames[0].get_image().get_data())] = true
	_check.call(looks.size() == PoiArt.BIOMES.size() * PoiCatalog.KINDS.size(), "Cada tipo tiene dibujo propio en cada zona (%d)" % looks.size())
	var cave_tex: Array[Texture2D] = PoiArt.frames("shrine", "fury", "ashen_foundry_cave", 0)
	var surf_tex: Array[Texture2D] = PoiArt.frames("shrine", "fury", "ashen_foundry", 0)
	_check.call(not cave_tex.is_empty() and cave_tex[0].get_image().get_data() != surf_tex[0].get_image().get_data(), "POI de caverna tiene aspecto distinto a su zona madre")
	_check.call(PoiArt.portal_frames().size() == 8 and PoiCatalog.KINDS.keys().all(func(k: String) -> bool: return PoiArt.mark(k, Color.WHITE) != null), "Portal y señales del minimapa")


## Zona nueva con un solo lugar del tipo pedido, junto a la entrada despejada.
func _stage(kind: String, variant: String = "") -> Vector2:
	GameState.begin_expedition()
	_wr.expedition.sync(GameState.run_seed, GameState.expedition)
	var m: ZoneMemory = _wr.expedition.open_zone("overworld", 5)
	m.zone.enemy_packs = m.zone.enemy_packs.slice(0, 1)
	var tile: Vector2i = m.zone.pois[0]["tile"]
	m.zone.pois.assign([{"kind": kind, "tile": tile, "variant": variant}])
	m.pois.assign([{"found": false, "stage": 0, "n": 0}])
	_wr.load_zone("overworld")
	await _tree.process_frame
	var at: Vector2 = m.zone.tile_to_world(tile)
	_wr.get_player().global_position = at + Vector2(8.0, 14.0)
	await NetProbe.wait_until(_tree, func() -> bool: return bool(m.pois[0]["found"]), 2.0)
	_check.call(bool(m.pois[0]["found"]), "%s: se descubre al acercarse" % kind)
	if kind != "shrine":
		_probe.tough()
	GameState.shards = 500
	return at


func _node() -> PoiEntity:
	for n: Node in _wr.get("_dynamic_entities") as Array:
		if is_instance_valid(n) and n is PoiEntity and not n.is_queued_for_deletion():
			return n as PoiEntity
	return null


func _use(side: float = 8.0) -> void:
	_wr.get_player().global_position = _node().global_position + Vector2(side, 14.0)
	_node().activate(_wr.get_player())


func _stage_of() -> int:
	return int(_wr.current_memory().pois[0]["stage"])


func _drops(items_only: bool = false) -> int:
	return _tree.get_nodes_in_group("loot_drops").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion() and (not items_only or n.get("item") != null)).size()


## Acaba con los enemigos del lugar hasta que el reto termina.
func _slay() -> int:
	var killed: Dictionary = {}
	await NetProbe.wait_until(_tree, func() -> bool:
		for n: Node in _tree.get_nodes_in_group("enemies"):
			if n is Enemy and n.has_meta("poi") and not n.is_queued_for_deletion() and n.get("_dead") != true:
				killed[n.get_instance_id()] = true
				(n as Enemy).take_damage(1.0e7, 0, false)
		return _stage_of() == PoiDirector.DONE, 14.0)
	await _tree.create_timer(0.1).timeout
	return killed.size()


func _test_kinds() -> void:
	for v: String in PoiCatalog.SHRINE_ORDER:
		await _stage("shrine", v)
		var life: float = GameState.current_hp
		_use()
		var buff: bool = GameState.buffs.get_active().any(func(b: Dictionary) -> bool: return str(b["name"]) == str(PoiCatalog.SHRINES[v]["name"]))
		_check.call(_stage_of() == PoiDirector.DONE and buff and (GameState.current_hp < life * 0.8) == (v == "idol"), "Santuario %s: mejora%s" % [v, " a cambio de vida" if v == "idol" else ""])
		_node().activate(_wr.get_player())
		_check.call(int(_wr.current_memory().pois[0]["n"]) == 1 and not _node().is_in_group("interactables"), "Santuario %s: solo una vez" % v)

	await _stage("cursed_chest")
	_use()
	_check.call(_stage_of() == PoiDirector.ACTIVE and _wr.pois.alive(0) == 3, "Cofre maldito: primera oleada")
	var before: int = _drops(true)
	var killed: int = await _slay()
	_check.call(_stage_of() == PoiDirector.DONE and killed == 3 + 4 + 5, "Cofre maldito: tres oleadas (%d enemigos)" % killed)
	_check.call(_drops(true) == before + 1, "Cofre maldito: un único objeto (%d)" % (_drops(true) - before))

	await _stage("camp")
	_check.call(_wr.pois.alive(0) == 4, "Campamento: con su guardia")
	_use()
	_check.call(_stage_of() == PoiDirector.IDLE, "Campamento: custodiado no se abre")
	for n: Node in _tree.get_nodes_in_group("enemies"):
		if n.has_meta("poi"):
			(n as Enemy).take_damage(1.0e7, 0, false)
	await _tree.create_timer(0.4).timeout
	before = _drops(true)
	_use()
	_check.call(_stage_of() == PoiDirector.DONE and _drops(true) == before + 1, "Campamento: el tesoro, al caer la guardia")

	await _stage("totem")
	_use()
	_check.call(_wr.pois.alive(0) == 1 and _tree.get_nodes_in_group("enemies").any(func(n: Node) -> bool: return n.has_meta("poi") and n.get("is_champion") == true), "Tótem: acude un campeón")
	before = _drops(true)
	await _slay()
	_check.call(_stage_of() == PoiDirector.DONE and _drops(true) == before + 1, "Tótem: paga al vencerlo")

	await _stage("stash")
	before = _drops()
	_use()
	_check.call(_stage_of() == PoiDirector.DONE and _drops() > before, "Alijo: Esquirlas")

	await _stage("graveyard")
	_use()
	_check.call(GameState.shards == 500 - PoiCatalog.repair_price(_wr.current_memory().level) and _stage_of() == PoiDirector.ACTIVE and _wr.pois.alive(0) == 6, "Cementerio: repararla cuesta y despierta chatarra")
	await _slay()
	_check.call(_stage_of() == PoiDirector.DONE and _drops() > 0, "Cementerio: resuelto")

	for side: float in [-8.0, 8.0]:
		await _stage("well")
		var hp: float = GameState.current_hp
		_use(side)
		var paid: bool = GameState.current_hp < hp and GameState.shards == 500 if side < 0.0 else GameState.shards == 500 - PoiCatalog.well_price(_wr.current_memory().level)
		_check.call(paid and _stage_of() == PoiDirector.DONE, "Pozo: cobra %s una vez" % ("sangre" if side < 0.0 else "Esquirlas"))
	await _stage("well")
	GameState.computed_stats.max_hp = 100.0
	GameState.current_hp = 1.0
	_use(-8.0)
	_check.call(GameState.current_hp >= 1.0, "El pozo no mata")

	await _stage("vending")
	GameState.shards = 0
	_use()
	_check.call(int(_wr.current_memory().pois[0]["n"]) == 0, "Expendedora: sin Esquirlas no funciona")
	GameState.shards = 500
	for i: int in range(5):
		_use()
	var total: int = 0
	for used: int in range(PoiCatalog.VENDING_PRICES.size()):
		total += PoiCatalog.vending_price(used, _wr.current_memory().level)
	_check.call(_stage_of() == PoiDirector.DONE and GameState.shards == 500 - total, "Expendedora: tres usos cada vez más caros (%d)" % (500 - GameState.shards))


func _test_clear() -> void:
	await _stage("stash")
	var m: ZoneMemory = _wr.current_memory()
	var had: int = GameState.shards
	await _tree.create_timer(0.4).timeout
	_check.call(not m.cleared, "Con el jefe vivo la zona no está despejada")
	m.boss_dead = true
	await _tree.create_timer(0.8).timeout
	_check.call(m.cleared and GameState.shards == had + 15 and m.objective() == "Zona despejada · Caverna sin explorar", "Jefe y lugares: premio en Esquirlas (+%d)" % (GameState.shards - had))
	await _tree.create_timer(0.5).timeout
	_check.call(GameState.shards == had + 15, "Se cobra una vez")


func _test_net_junk() -> void:
	_wr.net_apply_zone_state({"chests": "x", "pois": [[1, 2], 3], "boss_dead": 7, "portal": {"zone": 3}})
	_wr.net_apply_zone_state({"chests": PackedInt32Array([-4, 999]), "pois": [["a", "b", "c"]], "portal": {"zone": "hub", "pos": Vector2.INF, "at": Vector2.ZERO, "owner": 1}})
	_wr.pois.net_event(50, "win", 2, 1, 1, 0)
	_wr.pois.net_event(0, "no_existe", 2, 1, 1, 0)
	_check.call(_wr.expedition.portal.is_empty(), "Los mensajes basura no rompen nada")
