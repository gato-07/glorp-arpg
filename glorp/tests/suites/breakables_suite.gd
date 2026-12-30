extends RefCounted
## Objetos que se rompen: reparto, golpes, botín, memoria de la zona y sala compartida.

const SEEDS: Array[int] = [5, 77, 4242]

var _tree: SceneTree = null
var _check: Callable
var _probe: NetProbe = null
var _wr: WorldRoot = null


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	_art()
	_spread()
	_probe = NetProbe.boot(tree, 777, "Ana")
	_wr = _probe.world()
	await tree.process_frame
	_loot()
	await _hits()
	var broken: PackedInt32Array = _field().broken_list()
	await _shots()
	await _memory(broken)
	await _room()
	Net.leave_room()
	_wr.queue_free()
	_probe.queue_free()
	await tree.process_frame


func _art() -> void:
	for kind: String in BreakableArt.KINDS:
		var whole: Image = BreakableArt.draw(kind, 0)
		var rest: Image = BreakableArt.draw(kind, 2)
		_check.call(not whole.is_invisible() and not rest.is_invisible() and whole.get_data() != rest.get_data(), "%s: entero y roto se distinguen" % kind)
		_check.call(int(BreakableArt.KINDS[kind]["hits"]) in [1, 2], "%s: cae de uno o dos golpes" % kind)


func _spread() -> void:
	for e: Dictionary in ZoneRegistry.ZONES:
		var id: String = str(e["id"])
		for s: int in SEEDS:
			var z: ZoneData = ZoneGenerator.generate_zone(id, s)
			var tiles: PackedInt32Array = z.tiles.duplicate()
			var props: int = hash(z.props)
			seed(9)
			var next: int = randi()
			seed(9)
			var list: Array[Dictionary] = BreakableField.spread(z)
			_check.call(randi() == next, "%s/%d: no gasta el azar común" % [id, s])
			_check.call(z.tiles == tiles and hash(z.props) == props, "%s/%d: el mapa queda igual" % [id, s])
			_check.call(BreakableField.spread(ZoneGenerator.generate_zone(id, s)) == list, "%s/%d: mismo reparto con la misma semilla" % [id, s])
			if ZoneRegistry.tier_of(id) == 0:
				_check.call(list.is_empty(), "%s: el Bastión no se rompe" % id)
				continue
			var kinds: Array = BreakableArt.kinds_of(z)
			_check.call(kinds.size() >= 2 and kinds.size() <= 4, "%s: de dos a cuatro tipos" % id)
			_check.call(list.size() >= 8 and list.size() <= BreakableField.MAX, "%s/%d: cantidad sensata (%d)" % [id, s, list.size()])
			_no_harm(z, list, "%s/%d" % [id, s])


func _no_harm(z: ZoneData, list: Array[Dictionary], tag: String) -> void:
	var bad: Array = []
	var apart: Array = []
	for v: Variant in z.spawns.values():
		apart.append([v, 5])
	for d: Dictionary in z.portals + z.pois:
		apart.append([d["tile"], 5])
	for c: Vector2i in z.chests:
		apart.append([c, 2])
	for t: Vector2i in [z.cave_tile, z.guardian_tile, z.boss_spawn]:
		if t.x >= 0:
			apart.append([t, 5])
	var before: Dictionary = _reach(z)
	for d: Dictionary in list:
		var t: Vector2i = d["tile"]
		if z.get_tile(t.x, t.y) != ZoneData.TileType.FLOOR or z.boss_room_rect.has_area() and z.boss_room_rect.has_point(t):
			bad.append(t)
		for a: Array in apart:
			if Vector2(t - (a[0] as Vector2i)).length() < float(a[1]):
				bad.append([t, a])
	_check.call(bad.is_empty(), "%s: lejos de lo que importa %s" % [tag, bad.slice(0, 3)])
	# Tapiados todos, se sigue llegando a cada baldosa a la que antes se llegaba
	for d: Dictionary in list:
		z.set_tile((d["tile"] as Vector2i).x, (d["tile"] as Vector2i).y, ZoneData.TileType.WALL)
	_check.call(_reach(z).size() == before.size() - list.filter(func(d: Dictionary) -> bool: return before.has(d["tile"])).size(), "%s: no cortan ningún camino" % tag)


func _reach(z: ZoneData) -> Dictionary:
	var start: Vector2i = z.spawns["default"]
	var seen: Dictionary = {start: true}
	var queue: Array[Vector2i] = [start]
	while not queue.is_empty():
		var t: Vector2i = queue.pop_back()
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			if not seen.has(t + d) and z.is_walkable(t.x + d.x, t.y + d.y):
				seen[t + d] = true
				queue.append(t + d)
	return seen


func _loot() -> void:
	const ROLLS: int = 20000
	var rng := RandomNumberGenerator.new()
	rng.seed = 31
	var shards: int = 0
	var potions: int = 0
	var gear: int = 0
	var magic: int = 0
	var none: int = 0
	var bad: int = 0
	for i: int in range(ROLLS):
		var got: Dictionary = BreakableField.roll_loot(12, 2, rng)
		var it: ItemInstance = got["item"] as ItemInstance
		shards += int(got["shards"])
		if int(got["shards"]) == 0 and it == null:
			none += 1
		if it == null:
			continue
		if int(got["shards"]) > 0 or it.rarity > GameEnums.ItemRarity.MAGIC:
			bad += 1
		if it.is_equippable():
			gear += 1
			magic += 1 if it.rarity == GameEnums.ItemRarity.MAGIC else 0
		else:
			potions += 1
	var n: float = float(ROLLS)
	print("botín por objeto: Esquirlas %.3f, pociones %.4f, piezas %.4f (mágicas %.4f), nada %.3f" % [shards / n, potions / n, gear / n, magic / n, none / n])
	_check.call(bad == 0, "Nunca dos cosas ni por encima de mágico")
	_check.call(none / n > 0.78 and none / n < 0.85, "La mayoría no suelta nada (%.3f)" % (none / n))
	_check.call(absf(shards / n - BreakableField.SHARDS_CHANCE * 1.5) < 0.02, "Esquirlas previstas (%.3f)" % (shards / n))
	_check.call(absf(potions / n - BreakableField.POTION_CHANCE) < 0.006, "Pociones previstas (%.4f)" % (potions / n))
	_check.call(gear / n < 0.018 and magic / n < 0.003, "Piezas contadas (%.4f, mágicas %.4f)" % [gear / n, magic / n])


func _go(id: String) -> void:
	_wr.load_zone(id, "default")
	await _tree.process_frame
	await _tree.physics_frame


func _calm() -> void:
	for n: Node in _tree.get_nodes_in_group("enemies"):
		n.queue_free()
	await _tree.process_frame


func _first(hits: int) -> int:
	for i: int in range(_field().items.size()):
		if not _field().items[i].broken and _field().items[i].hits == hits:
			return i
	return -1


func _field() -> BreakableField:
	return Scenery.breakables


func _hits() -> void:
	await _go("overworld")
	# Con los enemigos de la zona delante: cuánto da romperlo todo frente a limpiarla
	var foes: int = _tree.get_nodes_in_group("enemies").size()
	var all: float = _field().items.size() * BreakableField.SHARDS_CHANCE * 1.5
	var kills: float = 0.0
	var pots: float = 0.0
	var gear: float = 0.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 8
	for i: int in range(4000):
		var drops: Array[ItemInstance] = LootGenerator.roll_enemy_drops("normal", 5, rng, {}, 1)
		kills += LootGenerator.roll_world_shards("normal", false, rng)
		for it: ItemInstance in drops:
			if it.base_data.id == "glorp_shard":
				kills += it.quantity
			elif it.is_equippable():
				gear += 1.0
			else:
				pots += 1.0
	kills *= foes / 4000.0
	print("Páramo: %d objetos dan %.1f Esquirlas, %.1f pociones y %.2f piezas; %d enemigos, %.1f, %.1f y %.1f" % [_field().items.size(), all, _field().items.size() * BreakableField.POTION_CHANCE, _field().items.size() * 0.013, foes, kills, pots * foes / 4000.0, gear * foes / 4000.0])
	_check.call(all < kills * 0.7, "Romper da bastante menos que pelear (%.1f y %.1f)" % [all, kills])
	await _calm()
	var one: int = _first(1)
	var two: int = _first(2)
	_check.call(one >= 0 and two >= 0, "Hay de uno y de dos golpes")
	for it: BreakableField.Item in _field().items:
		if it.sprite.is_in_group("enemies") or it.sprite.is_in_group("minions"):
			_check.call(false, "No son enemigos")
	_check.call(_tree.get_nodes_in_group("enemies").is_empty() and _field()._body.collision_layer == BreakableField.LAYER, "Ni cuentan para despejar ni chocan con más que el jugador")
	var xp: int = GameState.xp
	var hp: float = GameState.current_hp
	var kills_seen: int = int(_probe.seen.get("kills", 0))
	GameState.current_hp = hp * 0.5
	hp = GameState.current_hp
	Scenery.area(_field().items[one].at + Vector2(200.0, 0.0), 10.0)
	_check.call(_field().items[one].hits == 1, "Lejos no le llega")
	Scenery.area(_field().items[one].at, 12.0)
	await _tree.process_frame
	await _tree.process_frame
	_check.call(_field().items[one].broken, "El frágil cae al primero")
	Scenery.swing(_field().items[two].at + Vector2(-30.0, 0.0), Vector2.LEFT, 60.0)
	_check.call(_field().items[two].hits == 2, "Un tajo no rompe lo que queda detrás")
	Scenery.swing(_field().items[two].at + Vector2(-30.0, 0.0), Vector2.RIGHT, 60.0)
	Scenery.swing(_field().items[two].at + Vector2(-30.0, 0.0), Vector2.RIGHT, 60.0)
	_check.call(_field().items[two].hits == 1, "El mismo golpe no cuenta dos veces")
	await _tree.create_timer(0.2).timeout
	Scenery.line(_field().items[two].at + Vector2(-40.0, 0.0), _field().items[two].at + Vector2(40.0, 0.0), 6.0)
	await _tree.process_frame
	await _tree.physics_frame
	await _tree.physics_frame
	_check.call(_field().items[two].broken and _field()._body.is_shape_owner_disabled(_field()._body.get_shape_owners()[two]), "El duro, al segundo, y deja paso")
	_check.call(GameState.xp == xp and int(_probe.seen.get("kills", 0)) == kills_seen and GameState.current_hp <= hp + GameState.computed_stats.max_hp * 0.05, "Sin experiencia, bajas ni robo de vida (%s, %s, %.1f y %.1f)" % [GameState.xp - xp, int(_probe.seen.get("kills", 0)) - kills_seen, hp, GameState.current_hp])
	for i: int in range(60):
		_field()._scatter(_field().items[one], 11, 60.0)
	_check.call(_field()._pieces.size() <= BreakableField.MAX_PIECES, "Pedazos con tope")


func _shots() -> void:
	await _go("overworld_cave")
	await _calm()
	for pierce: bool in [false, true]:
		var id: int = _first(1)
		if id < 0:
			id = _first(2)
		var it: BreakableField.Item = _field().items[id]
		var before: int = it.hits
		var p := Projectile.new()
		_wr.add_child(p)
		p.setup(it.at + Vector2(0.0, -6.0), Vector2.RIGHT, 1.0, 5.0, 0, true, "proj_arrow", 3.0, pierce)
		p._advance(Vector2(0.5, 0.0))
		_check.call(it.hits == before - 1, "Un disparo golpea (atraviesa: %s)" % pierce)
		_check.call(p.is_queued_for_deletion() != pierce, "Solo se para el que no atraviesa (atraviesa: %s)" % pierce)
		if is_instance_valid(p):
			p.queue_free()
		await _tree.process_frame
		await _tree.process_frame


func _memory(broken: PackedInt32Array) -> void:
	await _go("overworld")
	var was: PackedInt32Array = _field().broken_list()
	_check.call(was.size() >= 2 and was == broken, "Al volver siguen rotos los mismos (%s)" % was)
	_wr.expedition.forget()
	await _go("overworld")
	_check.call(_field().broken_list().is_empty(), "En otra expedición, todo entero")


# --- Sala ---------------------------------------------------------------------------------

func _room() -> void:
	Net.host_room("Trastos")
	NetProbe.launch_guest(Net._port, "Gruta")
	_check.call(await _until(func() -> bool: return Net.members().size() == 2, 25.0), "Entra la invitada")
	if Net.members().size() < 2:
		return
	var guest: int = int(Net.members()[1]["id"])
	Net.world._start_travel("overworld", "default")
	_check.call(await _with(guest), "Salen juntos")
	var link: ENetPacketPeer = (_tree.root.multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(guest)
	_check.call(link.get_statistic(ENetPacketPeer.PEER_PACKET_THROTTLE) == ENetPacketPeer.PACKET_THROTTLE_SCALE, "Tras cargar una zona no se tiran posturas")
	_check.call(await _until(func() -> bool: return Net.remotes().size() == 1, 2.0), "La invitada aparece enseguida en la zona")
	_probe.tough()
	await _probe.ask(guest, "tough")
	var hers: Dictionary = await _probe.ask(guest, "crates")
	_check.call(hers["kinds"] == _probe.crates()["kinds"] and int(hers["total"]) > 8, "Mismos objetos en los mismos sitios")
	_field().break_all(PackedInt32Array([0, 1]))
	_check.call(await _until(func() -> bool: return (await _probe.ask(guest, "crates"))["broken"] == [0, 1], 4.0), "Lo que rompe el anfitrión cae para ella")
	await _probe.ask(guest, "smash", [2])
	_check.call(await _until(func() -> bool: return _field().items[2].broken, 4.0), "Lo que rompe ella cae para él")
	_check.call(await _until(func() -> bool: return (await _probe.ask(guest, "crates"))["broken"] == [0, 1, 2], 4.0), "Y también para ella, una vez confirmado")
	# Un cliente trucado: índices absurdos, lo que no tiene a tiro y listas enormes
	var far := PackedInt32Array([-1, 9999])
	for i: int in range(_field().items.size()):
		if _field().items[i].at.distance_to(_field().items[2].at) > 700.0:
			far.append(i)
	await _probe.ask(guest, "crates_raw", [far])
	var huge := PackedInt32Array()
	huge.resize(5000)
	huge.fill(3)
	await _probe.ask(guest, "crates_raw", [huge])
	await _tree.create_timer(0.4).timeout
	_check.call(far.size() > 2 and _field().broken_list() == PackedInt32Array([0, 1, 2]), "Peticiones absurdas, ignoradas")
	NetProbe.launch_guest(Net._port, "Rezagada")
	_check.call(await _until(func() -> bool: return Net.members().size() == 3, 25.0), "Llega otra a mitad")
	if Net.members().size() == 3:
		var late: int = int(Net.members()[2]["id"])
		_check.call(await _with(late), "Y aparece en la zona")
		_check.call((await _probe.ask(late, "crates"))["broken"] == [0, 1, 2], "Con lo roto ya roto")
	var state: Dictionary = _wr.net_zone_state()
	for junk: Variant in [null, "x", [1, 2], PackedInt32Array([-5, 99999])]:
		state["broken"] = junk
		_wr.net_apply_zone_state(state)
	_check.call(_field().broken_list() == PackedInt32Array([0, 1, 2]), "Un estado mal formado no rompe nada")
	for hero: String in ["Gruta", "Rezagada"]:
		var errors: String = NetProbe.guest_errors(hero)
		_check.call(errors == "", "%s no tuvo errores: %s" % [hero, errors])


func _until(cond: Callable, seconds: float) -> bool:
	return await NetProbe.wait_until(_tree, cond, seconds)


func _with(peer: int) -> bool:
	return await _until(func() -> bool:
		var s: Variant = await _probe.ask(peer, "status")
		return _wr.current_zone.id == "overworld" and s is Dictionary and s["zone"] == "overworld" and bool(s["ready"]) and Net.world._ready_peers.has(peer), 20.0)
