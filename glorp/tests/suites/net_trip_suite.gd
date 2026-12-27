extends RefCounted
## Expediciones en una sala real: mapa del anfitrión, cofres y lugares compartidos, portal del
## grupo y quien entra tarde.

var _tree: SceneTree = null
var _check: Callable
var _probe: NetProbe = null
var _wr: WorldRoot = null
var _guest: int = 0


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	_probe = NetProbe.boot(tree, 777, "Ana")
	_wr = _probe.world()
	await tree.process_frame
	Net.host_room("Viaje")
	NetProbe.launch_guest(Net._port, "Tina")
	check.call(await _until(func() -> bool: return Net.members().size() == 2, 25.0), "Entra la invitada")
	if Net.members().size() == 2:
		_guest = int(Net.members()[1]["id"])
		await _trip_until(func(t: Dictionary) -> bool: return not t.is_empty(), 8.0)
		await _test_departure()
		await _test_chests()
		await _test_places()
		await _test_portal()
		await _test_late()
	for hero: String in ["Tina", "Tardona"]:
		var errors: String = NetProbe.guest_errors(hero)
		check.call(errors == "", "%s no tuvo errores: %s" % [hero, errors])
	Net.leave_room()
	_wr.queue_free()
	_probe.queue_free()
	await tree.process_frame


func _until(cond: Callable, seconds: float) -> bool:
	return await NetProbe.wait_until(_tree, cond, seconds)


func _trip(peer: int = _guest) -> Dictionary:
	var t: Variant = await _probe.ask(peer, "trip")
	return t as Dictionary if t is Dictionary else {}


func _trip_until(cond: Callable, seconds: float, peer: int = _guest) -> bool:
	return await _until(func() -> bool:
		var t: Dictionary = await _trip(peer)
		return not t.is_empty() and bool(cond.call(t)), seconds)


func _both_in(zone_id: String) -> bool:
	return await _until(func() -> bool:
		if _wr.current_zone.id != zone_id or not Net.world._ready_peers.has(_guest):
			return false
		var s: Variant = await _probe.ask(_guest, "status")
		return s is Dictionary and s["zone"] == zone_id and bool(s["ready"]), 14.0)


func _test_departure() -> void:
	var guest_before: int = (await _trip())["mine"]
	var mine: int = GameState.expedition
	Net.world._start_travel("overworld", "default")
	_check.call(await _both_in("overworld"), "El grupo sale de expedición")
	var t: Dictionary = await _trip()
	_check.call(GameState.expedition == mine + 1 and t["host"] == GameState.expedition and t["mine"] == guest_before + 1, "Cada cual cuenta la suya, y el mundo es el del anfitrión (%s)" % t)
	var s: Dictionary = await _probe.ask(_guest, "status")
	_check.call(s["tiles"] == _probe.status()["tiles"] and (t["pois"] as Array).size() == _wr.current_zone.pois.size(), "Mismo mapa y mismos lugares")


func _test_chests() -> void:
	var spots: Array[Vector2i] = _wr.current_zone.chests
	await _probe.ask(_guest, "put", [_wr.current_zone.tile_to_world(spots[0]) + Vector2(0.0, 14.0)])
	await _until(func() -> bool: return Net.remotes()[0].global_position.distance_to(_wr.current_zone.tile_to_world(spots[0])) < 40.0, 3.0)
	await _probe.ask(_guest, "use_chest", [0])
	_check.call(await _until(func() -> bool: return GameState.opened_chests.size() == 1, 3.0), "El cofre que abre la invitada se abre para mí")
	_probe.use_chest(1)
	_check.call(await _trip_until(func(t: Dictionary) -> bool: return t["chests"] == 2 and t["own_chests"] == 0, 3.0), "Y el mío para ella, sin tocar su partida")
	Net.world._ask_chest(5) # sin remitente: se ignora
	await _probe.ask(_guest, "ask_chest", [2]) # está lejos de ese
	await _tree.create_timer(0.3).timeout
	_check.call(GameState.opened_chests.size() == 2, "Desde lejos no vale")


func _test_places() -> void:
	# Un santuario, para ver la mejora en los dos, y un tótem, para ver el reto
	var m: ZoneMemory = _wr.current_memory()
	var k: int = 0
	var at: Vector2 = _wr.pois.spot(k)
	_probe.tough()
	await _probe.ask(_guest, "tough")
	await _probe.ask(_guest, "put", [at + Vector2(10.0, 12.0)])
	_check.call(await _until(func() -> bool: return bool(m.pois[k]["found"]), 4.0), "La invitada descubre un lugar")
	_check.call(await _trip_until(func(t: Dictionary) -> bool: return t["pois"][k][0] == true, 3.0), "Los dos lo tienen en el mapa")
	var foes: int = _probe.status()["foes"]
	_wr.pois.call("_commit", k, "wake", PoiDirector.ACTIVE, 1, 0, 1)
	_wr.pois.call("_spawn_foes", k, 2, false, 40.0)
	_check.call(await _trip_until(func(t: Dictionary) -> bool: return t["pois"][k][1] == PoiDirector.ACTIVE, 3.0), "El reto empieza en los dos")
	_check.call(await _until(func() -> bool: return (await _probe.ask(_guest, "status"))["foes"] == foes + 2, 3.0), "Los dos ven a quien acude")
	var loot: int = (await _probe.ask(_guest, "status"))["loot"]
	var kind: String = m.zone.pois[k]["kind"]
	m.zone.pois[k]["kind"] = "totem" # mide el premio, sea cual sea el lugar del mapa
	for n: Node in _tree.get_nodes_in_group("enemies"):
		if n.has_meta("poi"):
			(n as Enemy).take_damage(1.0e7, 0, false)
	_check.call(await _trip_until(func(t: Dictionary) -> bool: return t["pois"][k][1] == PoiDirector.DONE, 6.0), "Y termina en los dos")
	m.zone.pois[k]["kind"] = kind
	_check.call(loot >= 0, "Sin perder el botín")
	# Uso pedido por la invitada: decide el anfitrión
	var j: int = 1
	await _probe.ask(_guest, "put", [_wr.pois.spot(j) + Vector2(10.0, 12.0)])
	await _until(func() -> bool: return bool(m.pois[j]["found"]), 4.0)
	for n: Node in _tree.get_nodes_in_group("enemies"):
		if int(n.get_meta("poi", -1)) == j:
			(n as Enemy).take_damage(1.0e7, 0, false)
	await _tree.create_timer(0.5).timeout
	await _probe.ask(_guest, "give_shards", [100])
	var had: int = GameState.shards
	await _probe.ask(_guest, "use_poi", [j, 1])
	_check.call(await _until(func() -> bool: return int(m.pois[j]["n"]) == 1, 3.0) and GameState.shards == had, "La invitada usa %s y no lo pago yo" % m.zone.pois[j]["kind"])
	await _probe.ask(_guest, "use_poi", [2, 1]) # demasiado lejos
	await _tree.create_timer(0.3).timeout
	_check.call(int(m.pois[2]["n"]) == 0, "Desde lejos no se usa nada")


func _test_portal() -> void:
	var foes: int = _probe.status()["foes"]
	var spot: Vector2 = _wr.get_spawn_point()
	await _probe.ask(_guest, "put", [spot])
	await _until(func() -> bool: return Net.remotes()[0].global_position.distance_to(spot) < 4.0, 3.0)
	await _probe.ask(_guest, "open_portal")
	_check.call(await _until(func() -> bool: return _tree.get_nodes_in_group("town_portal").size() == 1, 3.0) and int(_wr.expedition.portal["owner"]) == _guest, "El portal de la invitada es de todos")
	await _probe.ask(_guest, "cross_portal")
	_check.call(await _until(func() -> bool: return not Net.world._countdown.is_empty(), 3.0), "Cruzarlo mueve al grupo con su cuenta atrás")
	_check.call(await _both_in("hub"), "Todos al Bastión")
	_check.call(await _trip_until(func(t: Dictionary) -> bool: return t["gate"] == 1, 3.0), "También ella ve la vuelta")
	var n_exp: int = GameState.expedition
	_probe.cross_portal()
	_check.call(await _both_in("overworld"), "Y todos de vuelta")
	var s: Dictionary = await _probe.ask(_guest, "status")
	_check.call((s["pos"] as Vector2).distance_to(spot) < 3.0 and _wr.get_player().global_position.distance_to(spot) < 40.0, "Ella donde lo abrió y yo al lado")
	var t: Dictionary = await _trip()
	_check.call(GameState.expedition == n_exp and t["chests"] == 2 and t["pois"][0][1] == PoiDirector.DONE and t["gate"] == 0, "La zona sigue como estaba (%s)" % t)
	_check.call(absi(int(_probe.status()["foes"]) - foes) <= 1 and s["foes"] == _probe.status()["foes"], "Con los mismos enemigos (%s, %s y %d)" % [s["foes"], _probe.status()["foes"], foes])


func _test_late() -> void:
	_wr.current_memory().boss_dead = true
	for n: Node in _tree.get_nodes_in_group("boss"):
		Net.world.foe_dismissed(n as Node2D)
		n.queue_free()
	_wr.open_town_portal()
	NetProbe.launch_guest(Net._port, "Tardona")
	_check.call(await _until(func() -> bool: return Net.members().size() == 3, 25.0), "Llega alguien tarde")
	if Net.members().size() < 3:
		return
	var late: int = int(Net.members()[2]["id"])
	_check.call(await _trip_until(func(t: Dictionary) -> bool: return t["chests"] == 2 and t["boss_dead"] == true and t["gate"] == 1 and t["pois"] == _wr.pois.net_state(), 10.0, late), "Y ve cofres, lugares, jefe caído y portal como están (%s)" % (await _trip(late)))
