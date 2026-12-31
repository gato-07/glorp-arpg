extends RefCounted
## Los nueve jefes con tres jugadores en procesos distintos: despiertan, atacan, cambian de fase y
## caen a la vez para todos.

const GUESTS: Array[String] = ["Caro", "Dani"]

var _tree: SceneTree = null
var _check: Callable
var _probe: NetProbe = null


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	_probe = NetProbe.boot(tree, 333, "Ana")
	check.call(Net.host_room("Jefes") == "", "Se abre la sala")
	for g: String in GUESTS:
		NetProbe.launch_guest(Net._port, g)
	var all_in: bool = await NetProbe.wait_until(tree, func() -> bool: return Net.members().size() == 3, 30.0)
	check.call(all_in, "Entran dos invitados")
	if all_in:
		for z: Dictionary in ZoneRegistry.ZONES:
			if str(z["boss"]) != "":
				await _fight(str(z["id"]), str(z["boss"]))
	Net.leave_room()
	for g: String in GUESTS:
		check.call(await NetProbe.wait_until(tree, func() -> bool: return FileAccess.get_file_as_string(NetProbe.guest_log(g)).contains("FIN zona=hub mundo_propio=true aliados=0"), 10.0), "%s vuelve a su mundo al cerrarse la sala" % g)
		var errors: String = NetProbe.guest_errors(g)
		check.call(errors == "", "%s no tuvo errores: %s" % [g, errors])
	_probe.world().queue_free()
	_probe.queue_free()
	await tree.process_frame


func _guests() -> Array:
	return Net.members().filter(func(m: Dictionary) -> bool: return not bool(m["is_me"])).map(func(m: Dictionary) -> int: return int(m["id"]))


func _each(cond: Callable, seconds: float) -> bool:
	for id: int in _guests():
		if not await NetProbe.wait_until(_tree, func() -> bool: return bool(await cond.call(id)), seconds):
			return false
	return true


func _fight(zone_id: String, boss_type: String) -> void:
	Net.world._start_travel(zone_id, "default")
	var there: Callable = func(id: int) -> bool:
		var s: Variant = await _probe.ask(id, "status")
		return s is Dictionary and s["zone"] == zone_id and bool(s["ready"]) and int(s["foes"]) > 0
	_check.call(await NetProbe.wait_until(_tree, func() -> bool: return GameState.current_zone_id == zone_id, 10.0) and await _each(there, 15.0), "%s: llegan todos" % zone_id)
	var mine: Dictionary = _probe.status()
	_check.call(await _each(func(id: int) -> bool: return (await _probe.ask(id, "status"))["tiles"] == mine["tiles"], 3.0), "%s: mismo mapa" % zone_id)
	var boss: BossEntity = null
	for n: Node in _tree.get_nodes_in_group("boss"):
		if not n.is_queued_for_deletion():
			boss = n as BossEntity
	_check.call(boss != null and boss.boss_type == boss_type, "%s: está su jefe" % zone_id)
	if boss == null:
		return
	var id: int = boss.net_id
	_probe.tough()
	# Solo se acercan los invitados: el jefe tiene que despertar por ellos
	for g: int in _guests():
		await _probe.ask(g, "tough")
		await _probe.ask(g, "put", [boss.safe_spot(boss.global_position + Vector2(70.0 if g == _guests()[0] else -70.0, 40.0))])
	_check.call(await _each(func(g: int) -> bool: return str(((await _probe.ask(g, "status"))["seen"] as Dictionary).get("boss_spawned", "")) == boss.boss_name, 6.0), "%s: despierta para todos" % boss_type)
	# Que use todo su repertorio en las dos fases, con avisos visibles en los invitados
	var saw: Array[bool] = [false]
	var look: Callable = func(seconds: float) -> void:
		await NetProbe.wait_until(_tree, func() -> bool:
			var f: Dictionary = await _probe.ask(_guests()[0], "foe", [id])
			saw[0] = saw[0] or int(f.get("hazards", 0)) > 0
			return false, seconds)
	await look.call(2.5)
	await _probe.ask(_guests()[1], "hit", [id, boss.hp - boss.max_hp * 0.48])
	_check.call(await _each(func(g: int) -> bool: return bool((await _probe.ask(g, "foe", [id])).get("phase2", false)), 8.0), "%s: segunda fase para todos" % boss_type)
	await look.call(4.0)
	if boss_type == "boss_archon" and not saw[0]:
		# Solo uno de sus tres ataques marca el suelo y puede no salir en este rato.
		boss._brain.cast("rings", Vector2.RIGHT, boss.global_position + Vector2(40.0, 30.0))
		await look.call(1.5)
	_check.call(saw[0], "%s: el invitado ve los avisos en el suelo" % boss_type)
	_check.call(await _each(func(g: int) -> bool:
		var f: Dictionary = await _probe.ask(g, "foe", [id])
		return not f.is_empty() and (f["pos"] as Vector2).distance_to(boss.global_position) < 40.0 and absf(float(f["hp"]) - boss.hp) < 1.0, 5.0), "%s: misma posición y vida" % boss_type)
	await _probe.ask(_guests()[0], "hit", [id, boss.hp + 1.0])
	_check.call(await NetProbe.wait_until(_tree, func() -> bool: return GameState.defeated_bosses.has(zone_id), 4.0), "%s: cae" % boss_type)
	_check.call(await _each(func(g: int) -> bool:
		var s: Dictionary = await _probe.ask(g, "status")
		return (s["bosses"] as Array).has(zone_id) and int(s["loot"]) > 0 and int(s["foes"]) == _alive(), 5.0), "%s: victoria y botín para cada uno" % boss_type)


func _alive() -> int:
	return _tree.get_nodes_in_group("enemies").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).size()
