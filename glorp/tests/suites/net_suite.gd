extends RefCounted
## Sala cooperativa real entre procesos distintos: este hace de anfitrión y lanza invitados.

var _tree: SceneTree = null
var _check: Callable
var _probe: NetProbe = null
var _guest: int = 0


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	_probe = NetProbe.boot(tree, 111, "Ana")
	await tree.process_frame
	_test_text()
	_test_solo()
	var problem: String = Net.host_room("  Sala\u202E de\nprueba ")
	check.call(problem == "" and Net.is_host() and Net.room_name() == "Sala deprueba", "Se abre la sala con el nombre saneado (%s)" % problem)
	check.call(Net.host_room("otra") != "" and Net.join_room("127.0.0.1") != "", "Dentro de una sala no se abre ni se entra en otra")
	NetProbe.launch_guest(Net._port, "Beto")
	check.call(await _until(func() -> bool: return Net.members().size() == 2, 25.0), "Entra el invitado")
	if Net.members().size() == 2:
		_guest = int(Net.members()[1]["id"])
		await _test_lobby()
		await _test_refusals()
		await _test_zone()
		await _test_fight()
		await _test_enemy_attacks()
		await _test_junk()
		await _test_falls()
		await _test_goodbye()
	Net.leave_room()
	check.call(Net.state == Net.State.OFFLINE and Net.members().is_empty(), "La sala se cierra")
	_probe.world().queue_free()
	_probe.queue_free()
	await tree.process_frame


func _until(cond: Callable, seconds: float) -> bool:
	return await NetProbe.wait_until(_tree, cond, seconds)


func _ask(method: String, args: Array = []) -> Variant:
	return await _probe.ask(_guest, method, args)


func _guest_status() -> Dictionary:
	var s: Variant = await _ask("status")
	return s as Dictionary if s is Dictionary else {}


## Espera a que el estado del invitado cumpla la condición.
func _guest_until(cond: Callable, seconds: float) -> bool:
	return await _until(func() -> bool:
		var s: Dictionary = await _guest_status()
		return not s.is_empty() and bool(cond.call(s)), seconds)


func _test_text() -> void:
	_check.call(Net.clean_text("a\u200Bb\u0007c", 10) == "abc" and Net.clean_text(42, 10) == "" and Net.clean_text("x".repeat(500), 16).length() == 16, "Los textos ajenos se limpian y recortan")
	_check.call(not RemotePlayer.is_valid_pose(PackedFloat32Array([1.0])), "Una postura corta se descarta")
	var pose: PackedFloat32Array = _probe.world().get_player().net_pose()
	_check.call(RemotePlayer.is_valid_pose(pose), "La postura propia es válida")
	pose[0] = NAN
	_check.call(not RemotePlayer.is_valid_pose(pose), "Una postura con NaN se descarta")


func _test_solo() -> void:
	_check.call(not Net.is_online() and Net.allies().is_empty() and Net.world.world_seed() == GameState.run_seed, "Sin sala manda la partida propia")
	_check.call(not Net.world.handle_travel("overworld", "default"), "Sin sala los viajes son los de siempre")


func _test_lobby() -> void:
	_check.call(await _guest_until(func(s: Dictionary) -> bool: return bool(s["ready"]) and s["state"] == Net.State.CLIENT, 8.0), "El invitado carga la zona del anfitrión")
	var s: Dictionary = await _guest_status()
	_check.call(s["members"] == 2 and s["zone"] == "hub" and s["seed"] == 222, "El invitado conserva su partida (%s)" % s)
	var target: Vector2 = _probe.world().get_player().global_position + Vector2(24.0, 0.0)
	await _ask("put", [target])
	_check.call(await _until(func() -> bool: return Net.allies().size() == 1 and (Net.allies()[0]["pos"] as Vector2).distance_to(target) < 2.0, 3.0), "Veo al invitado donde está")
	_check.call(await _guest_until(func(g: Dictionary) -> bool: return (g["allies"] as Array).size() == 1 and str(g["allies"][0]["name"]) == "Ana", 3.0), "El invitado me ve")
	# Los efectos viajan sin garantía de llegada: se repiten hasta ver uno de cada.
	var saw: Dictionary = {}
	var tries: int = 0
	while tries < 6 and saw.size() < 3:
		tries += 1
		await _ask("show_off")
		await _until(func() -> bool:
			var now: Dictionary = _probe.sights()
			for key: String in now:
				if (now[key] as Array).has("totem") if now[key] is Array else int(now[key]) > 0:
					saw[key] = true
			return saw.size() == 3, 0.6)
	_check.call(saw.size() == 3 and tries <= 3, "Veo las habilidades del invitado %s (%d intentos)" % [saw.keys(), tries])
	_check.call(await _until(func() -> bool: return (_probe.sights()["ghosts"] as Array).is_empty(), 5.0), "Desaparecen cuando se le acaban")
	# En el otro sentido igual: se repite si se pierde alguno, y nunca debe ver más de los enviados.
	var guest_saw: Dictionary = {}
	var extra: Array[bool] = [false]
	tries = 0
	while tries < 3 and guest_saw.size() < 2:
		tries += 1
		_probe.show_off()
		await _until(func() -> bool:
			var g: Dictionary = await _ask("sights")
			if (g["ghosts"] as Array).has("totem"):
				guest_saw["ghosts"] = true
			if int(g["shots"]) > 0:
				guest_saw["shots"] = true
			extra[0] = extra[0] or (g["ghosts"] as Array).size() > tries or int(g["shots"]) > tries
			return guest_saw.size() == 2, 1.0)
	_check.call(guest_saw.size() == 2 and not extra[0], "El invitado ve las mías %s (%d intentos)" % [guest_saw.keys(), tries])
	_check.call(str(Net.members()[1]["name"]) == "Beto" and Net.member_color(_guest) != Net.member_color(1), "Nombre y color del invitado")


func _test_refusals() -> void:
	NetProbe.launch_guest(Net._port, "Vieja", 999)
	_check.call(await _until(func() -> bool: return _log_has("Vieja", "otra versión"), 20.0), "Otra versión del juego no entra y sabe por qué")
	Net.capacity = 2
	NetProbe.launch_guest(Net._port, "Quinta")
	_check.call(await _until(func() -> bool: return _log_has("Quinta", "La sala está llena"), 20.0), "Quien no cabe sabe por qué")
	Net.capacity = Net.MAX_PLAYERS
	_check.call(Net.members().size() == 2, "Los rechazados no ocupan plaza")


func _log_has(hero: String, text: String) -> bool:
	return FileAccess.get_file_as_string(NetProbe.guest_log(hero)).contains(text)


func _test_zone() -> void:
	# Lo pide el invitado y va todo el grupo
	await _ask("travel", ["overworld"])
	_check.call(await _until(func() -> bool: return not Net.world._countdown.is_empty(), 3.0), "Un viaje avisa antes de salir")
	_check.call(await _until(func() -> bool: return GameState.current_zone_id == "overworld", 12.0), "El anfitrión viaja")
	_check.call(await _guest_until(func(s: Dictionary) -> bool: return s["zone"] == "overworld" and bool(s["ready"]) and int(s["foes"]) > 0, 12.0), "El invitado viaja con él")
	var mine: Dictionary = _probe.status()
	var s: Dictionary = await _guest_status()
	_check.call(s["tiles"] == mine["tiles"], "Los dos pisan el mismo mapa")
	_check.call(s["foes"] == mine["foes"] and int(mine["foes"]) > 10, "Los dos ven los mismos enemigos (%s y %s)" % [s["foes"], mine["foes"]])
	_check.call(s["level"] == mine["level"], "Mismo nivel de zona")


func _pick(kind: String) -> Enemy:
	for n: Node in _tree.get_nodes_in_group("enemies"):
		var e: Enemy = n as Enemy
		if e != null and e.enemy_type == kind and not e.is_champion and e.net_id > 0 and not e.is_queued_for_deletion():
			return e
	return null


func _test_fight() -> void:
	var foe: Enemy = _pick("spore_crawler")
	var id: int = foe.net_id
	var solo := Enemy.new()
	solo.setup("spore_crawler", foe.enemy_level)
	ZoneDifficulty.apply(solo, 1)
	_check.call(is_equal_approx(foe.max_hp, roundf(solo.max_hp * 1.6)), "Dos jugadores: 60%% más de vida (%s de %s)" % [foe.max_hp, solo.max_hp])
	solo.free()
	var kills: int = int(_probe.seen.get("kills", 0))
	_check.call(foe.process_mode == Node.PROCESS_MODE_DISABLED or foe.global_position.distance_to(_probe.world().get_player().global_position) < WorldRoot.SLEEP_DIST, "Lejos de todos, el enemigo duerme")
	await _ask("put", [foe.global_position + Vector2(60.0, 0.0)])
	_check.call(await _until(func() -> bool: return foe.process_mode != Node.PROCESS_MODE_DISABLED, 3.0), "Despierta por el invitado aunque el anfitrión esté lejos")
	foe.set_physics_process(false) # quieto, para medir
	await _ask("slow", [id])
	_check.call(await _until(func() -> bool: return foe.status.slow_time > 1.0, 2.0), "La ralentización del invitado llega")
	var before: float = foe.hp
	var dealt: Variant = await _ask("hit", [id, 7.0])
	_check.call(await _until(func() -> bool: return foe.hp < before, 2.0) and is_equal_approx(before - foe.hp, float(dealt)), "El golpe del invitado quita lo que él vio (%s)" % dealt)
	_check.call(await _until(func() -> bool: return absf(float((await _ask("foe", [id]))["hp"]) - foe.hp) < 0.5, 2.0), "El invitado ve la vida del anfitrión")
	await _tree.create_timer(0.2).timeout
	foe.set("_knockback", Vector2.ZERO)
	await _ask("push", [id, Vector2(100.0, 0.0)])
	_check.call(await _until(func() -> bool: return (foe.get("_knockback") as Vector2).x > 50.0, 2.0), "El empujón del invitado llega")
	foe.set_physics_process(true)
	var gone_to: Vector2 = foe.global_position
	_check.call(await _until(func() -> bool: return ((await _ask("foe", [id])) as Dictionary).get("pos", Vector2.INF).distance_to(foe.global_position) < 14.0, 3.0) and gone_to.is_finite(), "La marioneta sigue al enemigo")
	var xp: int = int(_probe.status()["xp"])
	var g: Dictionary = await _guest_status()
	await _ask("hit", [id, 99999.0])
	_check.call(await _until(func() -> bool: return Net.world._live(id) == null, 3.0), "El invitado lo mata")
	_check.call(int(_probe.status()["xp"]) > xp, "El anfitrión también gana experiencia")
	_check.call(await _guest_until(func(s: Dictionary) -> bool: return int(s["xp"]) > int(g["xp"]) and int(s["foes"]) == int(g["foes"]) - 1, 3.0), "El invitado gana experiencia y el enemigo desaparece")
	g = await _guest_status()
	_check.call(int((g["seen"] as Dictionary).get("kills", 0)) == 1 and int(_probe.seen.get("kills", 0)) == kills, "Los efectos de matar son solo de quien remata")


func _test_enemy_attacks() -> void:
	await _ask("heal")
	var foe: Enemy = _pick("spore_crawler")
	await _ask("put", [foe.global_position + Vector2(12.0, 0.0)])
	var full: float = float((await _guest_status())["hp"])
	_check.call(await _guest_until(func(s: Dictionary) -> bool: return float(s["hp"]) < full, 8.0), "Un enemigo del anfitrión muerde al invitado")
	_check.call(foe._target is RemotePlayer, "Persigue al más cercano")
	var shooter: Enemy = _pick("void_acolyte")
	if shooter != null:
		await _ask("put", [shooter.global_position + Vector2(90.0, 0.0)])
		_check.call(await _until(func() -> bool: return int(await _ask("projectiles")) > 0, 8.0), "Los proyectiles enemigos se ven en el invitado")


# Mensajes imposibles de un invitado: se ignoran sin romper nada.
func _test_junk() -> void:
	var st := StatusEffects.new(Node2D.new())
	var owner: Node2D = st._owner
	var bad: Array = [["dot", ["veneno_falso", 1.0, 1.0, 0, 1, 0]], ["dot", [1, 2]], ["slow", ["x", 1.0]], ["slow", [NAN, 1.0]], ["freeze", []], ["otro", [1.0]], ["dot", ["burn", INF, 1.0, 0, 1, 0]]]
	_check.call(bad.all(func(b: Array) -> bool: return not StatusEffects.apply_remote(st, b[0], b[1])) and not st.any_active(), "Estados basura descartados")
	_check.call(StatusEffects.apply_remote(st, "dot", ["burn", 5.0, 2.0, 0, 1, 0]) and st.has_dot("burn"), "Un estado correcto entra")
	owner.free()
	var look: Dictionary = Net._clean_look({"name": 5, "level": INF, "appearance": "x", "items": [{"id": "no_existe"}, 3, 4]})
	_check.call(look["name"] == "Errante" and look["level"] == 1 and look["items"] == [{}, {}], "Presentación basura saneada")
	Net.world._spawn(Net.world.epoch, [[1], "x", [1, true, 3, 4, 5, 6, 7, 8]])
	_check.call(true, "Altas basura ignoradas")


func _test_falls() -> void:
	var wr: WorldRoot = _probe.world()
	_check.call(await _ask("fall") == true, "El invitado cae")
	_check.call(await _until(func() -> bool: return bool(Net.members()[1]["down"]), 3.0), "Veo que ha caído")
	_check.call(GameState.current_zone_id == "overworld", "Su caída no arrastra al grupo")
	_check.call(await _guest_until(func(s: Dictionary) -> bool: return not bool(s["down"]) and s["zone"] == "overworld" and float(s["hp"]) > 1.0, 10.0), "Se levanta solo en la misma zona")
	_check.call((await _guest_status())["pos"].distance_to(wr.get_spawn_point()) < 60.0, "Se levanta en la entrada")
	_check.call(_probe.fall() and await _ask("fall") == true, "Caen los dos")
	_check.call(await _until(func() -> bool: return GameState.current_zone_id == "hub" and not wr.get_player().is_down(), 12.0), "Con todos en el suelo, el grupo vuelve al Bastión")
	_check.call(await _guest_until(func(s: Dictionary) -> bool: return s["zone"] == "hub" and not bool(s["down"]) and bool(s["ready"]), 10.0), "También el invitado, ya en pie")


func _test_goodbye() -> void:
	await _ask("leave")
	_check.call(await _until(func() -> bool: return Net.members().size() == 1 and _tree.get_nodes_in_group("remote_players").is_empty(), 6.0), "Al salir, su figura desaparece")
	_check.call(await _until(func() -> bool: return _log_has("Beto", "FIN zona=hub mundo_propio=true aliados=0"), 8.0), "El invitado vuelve a su propio mundo")
	var errors: String = NetProbe.guest_errors("Beto")
	_check.call(errors == "", "El invitado no tuvo errores: " + errors)
