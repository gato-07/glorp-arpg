extends RefCounted
## En una sala: el invitado que hiere de lejos atrae al enemigo, aunque el anfitrión esté más cerca.

var _tree: SceneTree = null
var _check: Callable
var _probe: NetProbe = null


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	_probe = NetProbe.boot(tree, 333, "Ana")
	check.call(Net.host_room("Guardia") == "", "Se abre la sala")
	NetProbe.launch_guest(Net._port, "Beto")
	var joined: bool = await NetProbe.wait_until(tree, func() -> bool: return Net.members().size() == 2, 30.0)
	check.call(joined, "Entra el invitado")
	if joined:
		await _far_hits()
	Net.leave_room()
	await NetProbe.wait_until(tree, func() -> bool: return FileAccess.get_file_as_string(NetProbe.guest_log("Beto")).contains("FIN zona=hub"), 10.0)
	var errors: String = NetProbe.guest_errors("Beto")
	check.call(errors == "", "El invitado no tuvo errores: " + errors)
	_probe.world().queue_free()
	_probe.queue_free()
	await tree.process_frame


func _far_hits() -> void:
	var guest: int = 0
	for m: Dictionary in Net.members():
		if not bool(m["is_me"]):
			guest = int(m["id"])
	Net.world._start_travel("overworld", "default")
	_check.call(await NetProbe.wait_until(_tree, func() -> bool:
		var s: Variant = await _probe.ask(guest, "status")
		return GameState.current_zone_id == "overworld" and s is Dictionary and s["zone"] == "overworld" and bool(s["ready"]) and int(s["foes"]) > 0, 20.0), "Llegan los dos")
	_probe.tough()
	await _probe.ask(guest, "tough")
	var world: WorldRoot = _probe.world()
	var zone: ZoneData = world.get_current_zone()
	# Pasillo recto de 24 casillas: enemigo, anfitrión a un lado e invitado lejos al otro
	var foe: Enemy = null
	var way := Vector2.ZERO
	for n: Node in _tree.get_nodes_in_group("enemies"):
		var e: Enemy = n as Enemy
		if e == null or e.is_guardian() or e.enemy_type != "spore_crawler":
			continue
		for i: int in range(16):
			var d: Vector2 = Vector2.from_angle(TAU * float(i) / 16.0)
			if FoePaths.clear(zone, e.global_position, e.global_position + d * 340.0, false) and FoePaths.clear(zone, e.global_position, e.global_position - d * 235.0, false):
				foe = e
				way = d
				break
		if foe != null:
			break
	_check.call(foe != null, "Hay sitio para la prueba")
	if foe == null:
		return
	foe.max_hp = 1.0e6
	foe.hp = 1.0e6
	var from: Vector2 = foe.global_position
	_probe.put(from - way * 235.0)
	await _probe.ask(guest, "put", [from + way * 340.0])
	await NetProbe.wait_until(_tree, func() -> bool: return Net.remotes().size() == 1 and Net.remotes()[0].global_position.distance_to(from + way * 340.0) < 20.0, 4.0)
	_check.call(await NetProbe.wait_until(_tree, func() -> bool: return foe.process_mode != Node.PROCESS_MODE_DISABLED, 2.0) and not foe.is_alert(), "El enemigo está tranquilo")
	await _probe.ask(guest, "hit", [foe.net_id, 5.0])
	_check.call(await NetProbe.wait_until(_tree, func() -> bool: return foe.is_alert(), 3.0), "El golpe del invitado lo provoca en el anfitrión")
	_check.call(foe.alert != null and foe.alert.culprit() == Net.remotes()[0], "Busca al invitado")
	var gap: float = foe.global_position.distance_to(from + way * 340.0)
	await NetProbe.wait_until(_tree, func() -> bool: return false, 2.0)
	_check.call(foe._target == Net.remotes()[0] and gap - foe.global_position.distance_to(from + way * 340.0) > 80.0, "Va hacia el invitado, no hacia el anfitrión, que está más cerca (%.0f px)" % (gap - foe.global_position.distance_to(from + way * 340.0)))
	_check.call(await NetProbe.wait_until(_tree, func() -> bool: return Net.remotes().size() == 1 and ((await _probe.ask(guest, "foe", [foe.net_id])) as Dictionary).get("pos", Vector2.INF).distance_to(foe.global_position) < 30.0, 4.0), "El invitado lo ve venir")
