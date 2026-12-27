extends RefCounted
## Comercio en una sala de verdad: este proceso es el anfitrión y lanza dos invitados. Lo usan
## net_trade_suite y net_trade_guests_suite, que pueden correr a la vez.

var _tree: SceneTree = null
var _check: Callable
var _probe: NetProbe = null
var _beto: int = 0
var _caro: int = 0
var part: String = ""


func play(tree: SceneTree, check: Callable, p_part: String) -> void:
	part = p_part
	_tree = tree
	_check = check
	_probe = NetProbe.boot(tree, 111, "Ana")
	await tree.process_frame
	check.call(Net.host_room("Mercado") == "", "Se abre la sala")
	NetProbe.launch_guest(Net._port, "Beto")
	NetProbe.launch_guest(Net._port, "Caro")
	var together: bool = await _until(func() -> bool: return Net.members().size() == 3 and Net.allies().size() == 3 - 1, 70.0) # con el equipo cargado cada copia tarda en arrancar
	check.call(together, "Entran los dos invitados")
	if together:
		for m: Dictionary in Net.members():
			if m["name"] == "Beto":
				_beto = m["id"]
			elif m["name"] == "Caro":
				_caro = m["id"]
		if part == "anfitrión":
			if await _test_host_guest():
				await _test_hostile_guest()
		elif await _test_guest_guest():
			await _test_goodbye()
	Net.leave_room()
	_probe.world().queue_free()
	_probe.queue_free()
	await tree.process_frame


func _until(cond: Callable, seconds: float) -> bool:
	return await NetProbe.wait_until(_tree, cond, seconds)


func _ask(who: int, method: String, args: Array = []) -> Variant:
	return await _probe.ask(who, method, args) if who != 1 else _probe.callv(method, args)


func _view(who: int) -> Dictionary:
	var v: Variant = await _ask(who, "trade_view")
	return v as Dictionary if v is Dictionary else {}


func _sees(who: int, cond: Callable, seconds: float = 5.0) -> bool:
	return await _until(func() -> bool:
		var v: Dictionary = await _view(who)
		return not v.is_empty() and bool(cond.call(v)), seconds)


func _wealth() -> Dictionary:
	var out: Dictionary = {"shards": 0}
	for who: int in [1, _beto, _caro]:
		var v: Dictionary = await _view(who)
		out["shards"] += int(v["shards"])
		for key: String in v["bag"]:
			out[key] = int(out.get(key, 0)) + int(v["bag"][key])
	return out


func _test_host_guest() -> bool:
	var before: Dictionary = await _wealth()
	var here: Vector2 = _probe.world().get_player().global_position
	await _ask(_caro, "put", [here + Vector2(0.0, 160.0)])
	await _ask(_beto, "put", [here + Vector2(20.0, 0.0)])
	_check.call(await _sees(1, func(_v: Dictionary) -> bool: return Net.remote(_caro).global_position.distance_to(here) > 120.0), "La otra invitada ya no está al lado")
	_check.call(await _sees(1, func(_v: Dictionary) -> bool: return absf(Net.remote(_beto).global_position.distance_to(here) - 20.0) < 4.0), "Se le ve donde está")
	_check.call(not Net.trade.has_method("use_prompt") and not Net.remote(_beto).has_method("show_prompt"), "Comerciar ya no ofrece ni atiende la tecla E")
	_probe.world().get_player().call("_try_interact")
	await _tree.process_frame
	await _tree.process_frame
	_check.call(int((await _view(_beto))["asker"]) == 0 and not Net.trade.party.is_busy(), "Pulsar E junto a un compañero no inicia comercio")
	_probe.trade_do("ask", _beto)
	_check.call(await _sees(_beto, func(v: Dictionary) -> bool: return v["asker"] == 1 and v["notice"] and not v["window"]), "Al otro le sale el aviso, sin ventana")
	await _ask(_beto, "trade_do", ["interact"])
	await _tree.process_frame
	await _tree.process_frame
	_check.call(await _sees(_beto, func(v: Dictionary) -> bool: return v["asker"] == 1 and v["notice"] and not v["window"]), "Pulsar E tampoco acepta el aviso de comercio")
	await _ask(_beto, "trade_do", ["answer", true])
	var open: bool = await _sees(_beto, func(v: Dictionary) -> bool: return v["window"] and v["partner"] == 1) and await _sees(1, func(v: Dictionary) -> bool: return v["window"] and v["partner"] == _beto)
	_check.call(open, "Se abre la ventana en los dos")
	if not open:
		return false
	_probe.trade_do("offer", 0, 2)
	_probe.trade_do("shards", 7)
	await _ask(_beto, "trade_do", ["offer", 2])
	_check.call(await _sees(_beto, func(v: Dictionary) -> bool: return v["their_shards"] == 7 and (v["theirs"] as Array).size() == 1 and v["ready"]) and await _sees(1, func(v: Dictionary) -> bool: return v["ready"] and (v["theirs"] as Array).size() == 1), "Cada uno ve la oferta del otro y puede aceptar tras la espera")
	_probe.trade_do("accept")
	_check.call(await _sees(_beto, func(v: Dictionary) -> bool: return v["their_ok"]), "El invitado ve que he aceptado")
	await _ask(_beto, "trade_do", ["accept"])
	_check.call(await _sees(_beto, func(v: Dictionary) -> bool: return v["state"] == 0 and v["shards"] == 32 and v["bag"].get("potion_hp/0") == 5 and not v["bag"].has("greatsword_2h/1") and v["pending"] == 0 and not v["window"]), "El invitado entrega y recibe")
	_check.call(await _sees(1, func(v: Dictionary) -> bool: return v["state"] == 0 and v["shards"] == 18 and v["bag"].get("greatsword_2h/1") == 2 and v["pending"] == 0), "El anfitrión también")
	_check.call(await _wealth() == before, "El total de la sala no cambia")
	return true


func _test_guest_guest() -> bool:
	var before: Dictionary = await _wealth()
	await _ask(_beto, "trade_do", ["ask", _caro])
	_check.call(await _sees(_caro, func(v: Dictionary) -> bool: return v["asker"] == _beto), "Un invitado se lo pide a otro")
	_check.call(int((await _view(1))["asker"]) == 0, "Al anfitrión no le llega ese aviso")
	await _ask(_caro, "trade_do", ["answer", true])
	var open: bool = await _sees(_beto, func(v: Dictionary) -> bool: return v["window"] and v["partner"] == _caro)
	_check.call(open, "Se abre entre invitados")
	if not open:
		return false
	await _ask(_beto, "trade_do", ["shards", 23])
	await _ask(_caro, "trade_do", ["offer", 2])
	await _ask(_caro, "trade_do", ["offer", 1, 1])
	for who: int in [_beto, _caro]:
		_check.call(await _sees(who, func(v: Dictionary) -> bool: return v["ready"]), "Listo para aceptar")
		await _ask(who, "trade_do", ["accept"])
	_check.call(await _sees(_beto, func(v: Dictionary) -> bool: return v["state"] == 0 and v["shards"] == 2 and v["bag"].get("greatsword_2h/1") == 2 and v["bag"].get("potion_mana/0") == 3 and v["pending"] == 0), "Beto recibe lo suyo")
	_check.call(await _sees(_caro, func(v: Dictionary) -> bool: return v["state"] == 0 and v["shards"] == 48 and not v["bag"].has("greatsword_2h/1") and v["pending"] == 0), "Caro recibe lo suyo")
	_check.call(await _wealth() == before, "El total sigue igual")
	return true


func _test_hostile_guest() -> void:
	var before: Dictionary = await _wealth()
	for m: Array in [["offer", ["x", [], 5]], ["ask", ["hola"]], ["vote", ["x", true, ""]], ["???", [1, 2, 3]], ["verdict", ["a", "commit", "b"]], ["query", [3, 4]]]:
		await _ask(_beto, "trade_raw", m)
	_check.call(await _wealth() == before and not Net.trade.party.is_busy(), "Mensajes sueltos de un invitado trucado no hacen nada")
	await _ask(_caro, "put", [_probe.world().get_player().global_position + Vector2(30.0, 0.0)])
	_probe.trade_do("ask", _caro)
	_check.call(await _sees(_caro, func(v: Dictionary) -> bool: return v["asker"] == 1), "Nueva petición")
	await _ask(_caro, "trade_do", ["answer", true])
	_check.call(await _sees(1, func(v: Dictionary) -> bool: return v["window"]), "Nuevo trato")
	var fake: Dictionary = TradeItem.of(LootGenerator.create_instance("iron_blade_1h", GameEnums.ItemRarity.RARE, 3, 1), 1)
	fake["affixes"][0]["bonuses"] = {"strength": 99999}
	await _ask(_caro, "trade_raw", ["offer", [Net.trade.party.tid, [fake], 0]])
	_check.call(await _sees(1, func(v: Dictionary) -> bool: return v["state"] == 0 and not v["window"]), "Un objeto imposible cancela el trato")
	_check.call(await _wealth() == before, "Y no aparece en ningún inventario")


func _test_goodbye() -> void:
	# Las peticiones a la misma persona no tienen espera si la anterior se aceptó
	_probe.trade_do("ask", _caro)
	await _sees(_caro, func(v: Dictionary) -> bool: return v["asker"] == 1)
	await _ask(_caro, "trade_do", ["answer", true])
	_check.call(await _sees(1, func(v: Dictionary) -> bool: return v["window"]), "Trato antes de alejarse")
	_probe.trade_do("offer", 0)
	_check.call(GameState.reserved.size() == 1, "Lo ofrecido queda reservado")
	await _ask(_caro, "put", [_probe.world().get_player().global_position + Vector2(260.0, 0.0)])
	_check.call(await _sees(1, func(v: Dictionary) -> bool: return v["state"] == 0) and GameState.reserved.is_empty(), "Alejarse lo cierra")
	await _ask(_beto, "put", [_probe.world().get_player().global_position])
	_probe.trade_do("ask", _beto)
	await _sees(_beto, func(v: Dictionary) -> bool: return v["asker"] == 1)
	await _ask(_beto, "trade_do", ["answer", true])
	_check.call(await _sees(1, func(v: Dictionary) -> bool: return v["window"]), "Trato antes de expulsar")
	Net.kick(_beto)
	_check.call(await _sees(1, func(v: Dictionary) -> bool: return v["state"] == 0 and not v["window"]), "Expulsar cancela el trato")
	await _ask(_caro, "leave")
	_check.call(await _until(func() -> bool: return Net.members().size() == 1, 6.0), "Se va el último invitado")
	await _until(func() -> bool: return ["Beto", "Caro"].all(func(n: String) -> bool: return FileAccess.get_file_as_string(NetProbe.guest_log(n)).contains("FIN zona")), 10.0)
	for hero: String in ["Beto", "Caro"]:
		_check.call(NetProbe.guest_errors(hero) == "", "%s sin errores: %s" % [hero, NetProbe.guest_errors(hero)])
