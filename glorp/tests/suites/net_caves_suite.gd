extends RefCounted
## Cavernas y zonas intermedias en una sala real: se entra, se pelea y se sale en grupo, cada cual
## recibe su premio del guardián y quien llega tarde cae dentro con todo como está.

const CAVE: String = "overworld_cave"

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
	Net.host_room("Cavernas")
	NetProbe.launch_guest(Net._port, "Gruta")
	check.call(await _until(func() -> bool: return Net.members().size() == 2, 25.0), "Entra la invitada")
	if Net.members().size() == 2:
		_guest = int(Net.members()[1]["id"])
		await _until(func() -> bool: return not (await _trip(_guest)).is_empty(), 8.0)
		await _test_enter()
		await _test_guardian()
		await _test_late()
		await _test_leave()
		await _test_mid()
	for hero: String in ["Gruta", "Rezagada"]:
		var errors: String = NetProbe.guest_errors(hero)
		check.call(errors == "", "%s no tuvo errores: %s" % [hero, errors])
	Net.leave_room()
	_wr.queue_free()
	_probe.queue_free()
	await tree.process_frame


func _until(cond: Callable, seconds: float) -> bool:
	return await NetProbe.wait_until(_tree, cond, seconds)


func _trip(peer: int) -> Dictionary:
	var t: Variant = await _probe.ask(peer, "trip")
	return t as Dictionary if t is Dictionary else {}


func _status(peer: int) -> Dictionary:
	var s: Variant = await _probe.ask(peer, "status")
	return s as Dictionary if s is Dictionary else {}


func _all_in(zone_id: String) -> bool:
	return await _until(func() -> bool:
		if _wr.current_zone.id != zone_id:
			return false
		for m: Dictionary in Net.members():
			if bool(m["is_me"]):
				continue
			var s: Dictionary = await _status(int(m["id"]))
			if not Net.world._ready_peers.has(int(m["id"])) or s.is_empty() or s["zone"] != zone_id or not bool(s["ready"]):
				return false
		return true, 20.0)


func _guardian() -> Enemy:
	for n: Node in _tree.get_nodes_in_group("enemies"):
		if n is Enemy and (n as Enemy).is_guardian() and not n.is_queued_for_deletion():
			return n as Enemy
	return null


func _near(at: Vector2, spawn: Vector2) -> bool:
	return at.distance_to(spawn) < 60.0


func _test_enter() -> void:
	Net.world._start_travel("overworld", "default")
	_check.call(await _all_in("overworld"), "El grupo sale al Páramo")
	# La boca la cruza la invitada; el anfitrión acompaña tras la cuenta atrás
	await _probe.ask(_guest, "cross_mouth", [CAVE])
	_check.call(await _until(func() -> bool: return not Net.world._countdown.is_empty(), 3.0), "La invitada propone entrar en la caverna")
	_check.call(await _all_in(CAVE), "Los dos entran juntos")
	var s: Dictionary = await _status(_guest)
	var mine: Dictionary = _probe.status()
	_check.call(s["tiles"] == mine["tiles"] and s["foes"] == mine["foes"], "Misma caverna y mismos enemigos (%s y %s)" % [s["foes"], mine["foes"]])


func _test_guardian() -> void:
	var g: Enemy = _guardian()
	_check.call(g != null, "El guardián espera al fondo")
	if g == null:
		return
	_probe.tough()
	await _probe.ask(_guest, "tough")
	var seen: Dictionary = await _probe.ask(_guest, "guardian")
	_check.call(seen.get("puppet") == true and is_equal_approx(float(seen.get("max", 0.0)), g.max_hp) and str(seen.get("name", "")) != "", "La invitada lo ve con su nombre y su vida (%s)" % seen)
	var before: int = int((await _status(_guest))["loot"])
	var own: int = int(_probe.status()["loot"])
	g.take_damage(1.0e9, 0, false)
	_check.call(await _until(func() -> bool: return bool((await _trip(_guest)).get("guardian_dead", false)), 5.0), "Cae para los dos")
	_check.call(await _until(func() -> bool: return int(_probe.status()["loot"]) > own, 3.0), "Suelta mi premio")
	_check.call(await _until(func() -> bool: return int((await _status(_guest)).get("loot", 0)) > before, 3.0), "Y el de la invitada")


func _test_late() -> void:
	NetProbe.launch_guest(Net._port, "Rezagada")
	_check.call(await _until(func() -> bool: return Net.members().size() == 3, 25.0), "Llega alguien con el grupo dentro")
	if Net.members().size() < 3:
		return
	var late: int = int(Net.members()[2]["id"])
	_check.call(await _all_in(CAVE), "Y aparece en la caverna")
	var s: Dictionary = await _status(late)
	_check.call(s["tiles"] == _probe.status()["tiles"], "Con el mismo mapa")
	_check.call(bool((await _trip(late)).get("guardian_dead", false)), "Y el guardián ya caído")
	_check.call((await _probe.ask(late, "guardian")) == {}, "Sin guardián de más")


func _test_leave() -> void:
	await _probe.ask(_guest, "cross_mouth", ["overworld"])
	_check.call(await _all_in("overworld"), "Todos salen al Páramo")
	var mouth: Vector2 = _wr.current_zone.tile_to_world(_wr.current_zone.cave_tile)
	_check.call(_wr.get_player().global_position.distance_to(mouth) < 120.0, "Junto a la boca")
	_check.call(_near((await _status(_guest))["pos"], _wr.get_player().global_position), "La invitada también")
	_check.call(_wr.current_memory().cave == ZoneMemory.Cave.EXPLORED, "La caverna consta como explorada")


func _test_mid() -> void:
	Net.world._start_travel("ashfrost_pass", "default")
	_check.call(await _all_in("ashfrost_pass"), "El grupo llega a la zona intermedia")
	var s: Dictionary = await _status(_guest)
	_check.call(s["tiles"] == _probe.status()["tiles"], "Con el mismo mapa")
	_check.call(_guardian() != null and (await _probe.ask(_guest, "guardian")) != {}, "Y su guardián en los dos")
