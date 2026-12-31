extends RefCounted
## Maldiciones en una sala real: las del anfitrión y las del invitado valen y se ven en los dos.

var _tree: SceneTree = null
var _check: Callable
var _probe: NetProbe = null
var _guest: int = 0


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	_probe = NetProbe.boot(tree, 777, "Ana")
	await tree.process_frame
	Net.host_room("Aquelarre")
	NetProbe.launch_guest(Net._port, "Bruja")
	check.call(await _until(func() -> bool: return Net.members().size() == 2, 25.0), "Entra la invitada")
	if Net.members().size() == 2:
		_guest = int(Net.members()[1]["id"])
		await _test_shared()
	var errors: String = NetProbe.guest_errors("Bruja")
	check.call(errors == "", "La invitada no tuvo errores: %s" % errors)
	Net.leave_room()
	_probe.world().queue_free()
	_probe.queue_free()
	await tree.process_frame


func _until(cond: Callable, seconds: float) -> bool:
	return await NetProbe.wait_until(_tree, cond, seconds)


func _ask(method: String, args: Array = []) -> Variant:
	return await _probe.ask(_guest, method, args)


func _seen(id: int) -> Dictionary:
	var c: Variant = await _ask("curses", [id])
	return c as Dictionary if c is Dictionary else {}


func _test_shared() -> void:
	_probe.travel("overworld")
	_check.call(await _until(func() -> bool:
		var s: Variant = await _ask("status")
		return GameState.current_zone_id == "overworld" and s is Dictionary and s["zone"] == "overworld" and bool(s["ready"]) and int(s["foes"]) > 0, 20.0), "Los dos llegan a la zona")
	var foe: Enemy = null
	for n: Node in _tree.get_nodes_in_group("enemies"):
		if n is Enemy and not (n as Enemy).is_champion and (n as Enemy).net_id > 0:
			foe = n as Enemy
			break
	var id: int = foe.net_id
	foe.max_hp = 1.0e6
	foe.hp = 1.0e6
	foe.process_mode = Node.PROCESS_MODE_ALWAYS
	foe.attack_damage = 100.0
	foe.set("_aggro_range", 0.0)

	# De la invitada al anfitrión
	_check.call(await _ask("curse", [id, "entropy", 0.22, 8.0]) == true, "La invitada maldice")
	_check.call(await _until(func() -> bool: return foe.status.has_curse("entropy"), 3.0), "Y al anfitrión le llega")
	_check.call(absf(foe.attack_damage - 78.0) < 0.1, "Aquí el enemigo ya pega más flojo (%.0f)" % foe.attack_damage)

	# Del anfitrión a la invitada, y ella pega más
	foe.status.apply_curse("seam", 0.10, 14.0)
	_check.call(await _until(func() -> bool: return (await _seen(id)).has("seam"), 3.0), "La Costura del anfitrión se ve en la invitada")
	var before: float = foe.hp
	var dealt: Variant = await _ask("hit", [id, 100.0])
	_check.call(dealt is float and dealt > 109.0, "Y su golpe la aprovecha (%s)" % dealt)
	_check.call(await _until(func() -> bool: return foe.hp < before, 3.0) and before - foe.hp < float(dealt) + 0.5, "Sin contarla dos veces (%.0f)" % (before - foe.hp))

	# Mensajes amañados
	await _ask("curse_raw", [id, ["seam", 50.0, 9000.0]])
	await _ask("curse_raw", [id, ["inventada", 0.1, 5.0]])
	await _ask("curse_raw", [id, ["tithe", "x", 5.0]])
	await _ask("curse_raw", [id, ["tithe", 5.0, 6.0]])
	_check.call(await _until(func() -> bool: return foe.status.has_curse("tithe"), 3.0), "Los mensajes amañados llegan")
	_check.call(foe.status.curse_power("seam") <= 0.10 and foe.status.curse_time("seam") <= 14.0 and foe.status.curse_power("tithe") <= 0.01, "Pero recortados a lo que vale una maldición")
	_check.call(foe.status.curses.keys().all(func(k: String) -> bool: return CurseBook.TABLE.has(k)), "Y lo inventado se queda fuera")

	# Las quita el tiempo, en los dos sitios
	for what: String in foe.status.curses:
		foe.status.curses[what]["time"] = 0.05
	await _ask("curse_raw", [id, ["eye", 0.1, 1.0]])
	_check.call(await _until(func() -> bool: return foe.status.curses.is_empty(), 4.0), "Al anfitrión se le van")
	_check.call(await _until(func() -> bool: return (await _seen(id)).is_empty(), 16.0), "Y a la invitada también")
