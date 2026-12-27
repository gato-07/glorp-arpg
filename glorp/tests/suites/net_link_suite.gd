extends RefCounted
## Encontrar la sala: código, anuncio en la red local y puerto del router (con un router falso).

var _tree: SceneTree
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	_test_codes()
	await _test_lan()
	_test_addresses()
	await _test_mapper()
	await _test_strip()


func _test_codes() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 741852
	var fine: bool = true
	var caught: bool = true
	for i: int in range(3000):
		var ip: String = "%d.%d.%d.%d" % [rng.randi_range(0, 255), rng.randi_range(0, 255), rng.randi_range(0, 255), rng.randi_range(0, 255)]
		var target: Dictionary = {"ip": ip, "port": rng.randi_range(1, 65535)}
		var code: String = RoomCode.encode(ip, target["port"])
		fine = fine and code.length() == 14 and RoomCode.parse(code) == target and RoomCode.parse(" " + code.to_lower().replace("-", " ")) == target
		if i >= 60:
			continue
		var raw: String = code.replace("-", "")
		for pos: int in range(raw.length()):
			for c: String in RoomCode.ALPHABET:
				if c != raw[pos]:
					caught = caught and RoomCode.parse(raw.left(pos) + c + raw.substr(pos + 1)).is_empty()
			if pos > 0 and raw[pos] != raw[pos - 1]:
				caught = caught and RoomCode.parse(raw.left(pos - 1) + raw[pos] + raw[pos - 1] + raw.substr(pos + 1)).is_empty()
	_check.call(fine, "Código: 3000 direcciones van y vuelven, también en minúsculas y sin guiones")
	_check.call(caught, "Código: detecta toda letra mal y todo par de vecinas cambiado")
	var code: String = RoomCode.encode("192.168.0.10", 24847)
	_check.call(RoomCode.parse(code.replace("0", "O").replace("1", "I")) == RoomCode.parse(code) and not RoomCode.parse(code).is_empty(), "Código: O e I valen por 0 y 1")
	_check.call(RoomCode.parse("192.168.1.2") == {"ip": "192.168.1.2", "port": RoomCode.DEFAULT_PORT} and RoomCode.parse(" 10.0.0.7:5000 ") == {"ip": "10.0.0.7", "port": 5000}, "Código: acepta ip e ip:puerto")
	for junk: String in ["", "basura", "999.1.1.1", "1.2.3", "1.2.3.4.5", "1.2.3.4:0", "1.2.3.4:70000", "1.2.3.4:x", "1.2.3.4:5:6", "-1.2.3.4", "01.2.3.4", "ABCD-234", "000000000000", "ZZZZZZZZZZZZ", "ñ".repeat(12), "A".repeat(5000)]:
		_check.call(RoomCode.parse(junk).is_empty(), "Código: rechaza '%s'" % junk.left(20))
	fine = true
	caught = true
	for i: int in range(300):
		var room: String = RoomCode.new_room()
		fine = fine and RoomCode.parse(RoomCode.pretty(room).to_lower()) == {"room": room}
		for pos: int in range(room.length() if i < 30 else 0):
			for c: String in RoomCode.ALPHABET:
				if c != room[pos]:
					caught = caught and RoomCode.parse(room.left(pos) + c + room.substr(pos + 1)).is_empty()
	_check.call(fine and caught, "Código de internet: va y vuelve, y detecta toda letra mal")
	_check.call(RoomCode.encode("hola", 5) == "" and RoomCode.encode("1.2.3.4", 0) == "", "Código: sin dirección válida no hay código")


func _test_lan() -> void:
	var host := LanDiscovery.new()
	var guest := LanDiscovery.new()
	var second := LanDiscovery.new()
	for n: Node in [host, guest, second]:
		_tree.root.add_child(n)
	_check.call(guest.listen(), "Red local: escucha")
	_check.call(not second.listen(), "Red local: una segunda copia no puede escuchar y no falla")
	var info: Dictionary = {"name": "Sala de prueba", "host": "Ana", "port": 24847, "players": 2, "max": 4, "protocol": Net.PROTOCOL}
	host.advertise(func() -> Dictionary: return info)
	_check.call(await _until(func() -> bool: return _mine(guest).size() == 1, 3.0), "Red local: la sala aparece una sola vez")
	var room: Dictionary = _mine(guest)[0] if not _mine(guest).is_empty() else {}
	_check.call(room.get("name") == "Sala de prueba" and room.get("host") == "Ana" and room.get("players") == 2 and room.get("compatible") == true, "Red local: datos de la sala %s" % room)
	_check.call(not RoomCode.parse(str(room.get("address"))).is_empty(), "Red local: dirección utilizable")
	info["players"] = 3
	info["protocol"] = Net.PROTOCOL + 1
	_check.call(await _until(func() -> bool: return _mine(guest).size() == 1 and _mine(guest)[0]["players"] == 3 and not _mine(guest)[0]["compatible"], 3.0), "Red local: se actualiza y avisa de otra versión")
	guest.stop_listening()
	_check.call(_mine(guest).is_empty() and await _until(func() -> bool: return _mine(second).size() == 1, 5.0), "Red local: la segunda copia escucha cuando queda libre")
	host.stop_advertising()
	_check.call(await _until(func() -> bool: return _mine(second).is_empty(), 6.0), "Red local: la sala cerrada caduca")
	# Paquetes que no son de una sala
	var good: Dictionary = {"mark": "GLORP", "id": "x", "name": "a", "host": "b", "port": 5.0, "players": 1.0, "max": 4.0, "protocol": 1.0}
	var refused: bool = true
	for key: String in good:
		for bad: Variant in [null, [], {}, true, "x" if not good[key] is String or key == "mark" else 7.0]:
			var d: Dictionary = good.duplicate()
			d[key] = bad
			refused = refused and not second._hear(JSON.stringify(d).to_utf8_buffer(), "10.0.0.1")
	for raw: PackedByteArray in [PackedByteArray(), "hola".to_utf8_buffer(), "[1,2]".to_utf8_buffer(), PackedByteArray([255, 0, 12]), (JSON.stringify(good) + " ".repeat(600)).to_utf8_buffer()]:
		refused = refused and not second._hear(raw, "10.0.0.1")
	_check.call(refused and _mine(second).is_empty(), "Red local: descarta paquetes basura")
	for i: int in range(60):
		good["id"] = "sala%d" % i
		good["name"] = "N".repeat(200)
		second._hear(JSON.stringify(good).to_utf8_buffer(), "10.0.0.1")
	_check.call(second.rooms().size() == LanDiscovery.MAX_ROOMS and str(_mine(second)[0]["name"]).length() <= Net.ROOM_NAME_MAX, "Red local: lista y nombres con límite")
	for n: Node in [host, guest, second]:
		n.queue_free()


## Solo las salas de esta prueba: puede haber una partida de verdad abierta en la red.
func _mine(who: LanDiscovery) -> Array[Dictionary]:
	return who.rooms().filter(func(r: Dictionary) -> bool: return r["host"] in ["Ana", "b"])


func _until(cond: Callable, seconds: float) -> bool:
	return await NetProbe.wait_until(_tree, cond, seconds)


func _test_addresses() -> void:
	for ip: String in ["10.0.0.1", "172.16.0.1", "172.31.255.2", "192.168.0.2", "100.64.0.1", "100.127.0.1", "127.0.0.1", "169.254.1.1", "0.0.0.0", "239.1.1.1", "", "hola"]:
		_check.call(not PortMapper.is_public(ip), "Dirección: '%s' no es pública" % ip)
	for ip: String in ["8.8.8.8", "172.32.0.1", "100.63.0.1", "192.169.0.1"]:
		_check.call(PortMapper.is_public(ip), "Dirección: %s es pública" % ip)
	var cards: Array = [
		{"friendly": "Loopback", "addresses": ["127.0.0.1", "::1"]}, {"friendly": "vEthernet (WSL)", "addresses": ["172.20.0.1"]},
		{"friendly": "VirtualBox Host-Only", "addresses": ["192.168.56.1"]}, {"friendly": "Wi-Fi", "addresses": ["fe80::1", "192.168.1.40"]}, {"friendly": "Ethernet", "addresses": ["169.254.3.3"]},
	]
	_check.call(PortMapper.best_local(cards) == "192.168.1.40", "Dirección: elige la de casa entre adaptadores virtuales")
	_check.call(PortMapper.best_local([cards[1]]) == "172.20.0.1" and PortMapper.best_local([]) == "", "Dirección: a falta de otra, la que haya")


class FakeRouter:
	extends RefCounted
	var found: bool = true
	var maps: bool = true
	var ip: String = "8.8.8.8"
	var wait_ms: int = 0
	var rules: Dictionary = {}

	func discover(_timeout: int) -> int:
		OS.delay_msec(wait_ms)
		return UPNP.UPNP_RESULT_SUCCESS if found else UPNP.UPNP_RESULT_NO_DEVICES

	func get_gateway() -> Variant:
		return self

	func is_valid_gateway() -> bool:
		return found

	func add_port_mapping(port: int, _internal: int, _desc: String, _proto: String, _time: int) -> int:
		if maps:
			rules[port] = true
		return UPNP.UPNP_RESULT_SUCCESS if maps else UPNP.UPNP_RESULT_ACTION_FAILED

	func query_external_address() -> String:
		return ip

	func delete_port_mapping(port: int, _proto: String) -> int:
		rules.erase(port)
		return UPNP.UPNP_RESULT_SUCCESS


func _test_mapper() -> void:
	var router := FakeRouter.new()
	var mapper := PortMapper.new()
	mapper.factory = func() -> Variant: return router
	_tree.root.add_child(mapper)
	var said: Array = []
	mapper.finished.connect(func(ok: bool, ip: String) -> void: said.append([ok, ip]))
	mapper.open(24847)
	_check.call(await _until(func() -> bool: return said == [[true, "8.8.8.8"]], 3.0) and router.rules.has(24847), "Router: abre el puerto")
	mapper.close()
	_check.call(await _until(func() -> bool: return router.rules.is_empty(), 3.0), "Router: al cerrar borra la regla")
	for case: Array in [["found", false, "sin router"], ["maps", false, "si se niega"], ["ip", "10.0.0.5", "tras otra red privada"]]:
		var before: Variant = router.get(case[0])
		router.set(case[0], case[1])
		said.clear()
		mapper.open(24847)
		_check.call(await _until(func() -> bool: return said == [[false, ""]], 3.0), "Router: %s no promete internet" % case[2])
		mapper.close()
		await _until(func() -> bool: return router.rules.is_empty(), 3.0)
		router.set(case[0], before)
	said.clear()
	router.wait_ms = 400
	var start: int = Time.get_ticks_msec()
	mapper.open(24847)
	mapper.close()
	mapper.open(24850)
	_check.call(Time.get_ticks_msec() - start < 150, "Router: ni abrir ni cerrar frenan el juego")
	_check.call(await _until(func() -> bool: return said == [[true, "8.8.8.8"]], 4.0) and router.rules.keys() == [24850], "Router: cerrar a mitad anula el primer intento")
	mapper.open(24852, 50000)
	_check.call(await _until(func() -> bool: return router.rules.keys() == [24852, 50000], 4.0), "Router: abre también el puerto del túnel")
	mapper.open(24851)
	mapper.queue_free()
	await _tree.process_frame
	await _tree.process_frame
	_check.call(router.rules.is_empty(), "Router: al salir del juego no quedan reglas ni hilos")


func _test_strip() -> void:
	var strip := PartyStrip.new()
	_tree.root.add_child(strip)
	await _tree.process_frame
	_check.call(strip._shown.is_empty(), "Compañeros: sin sala no muestra a nadie")
	for slot: int in range(4):
		Net._members[slot + 1] = {"slot": slot, "name": "WWWWWWWWWWWWWWWW", "level": 60, "appearance": {}, "items": [{}, {}], "hp": 0.4, "down": slot == 2, "ping": 0}
	await _tree.process_frame
	await _tree.process_frame
	_check.call(strip._shown.size() == 3, "Compañeros: los tres, sin contarte a ti (%d)" % strip._shown.size())
	var font: Font = strip.get_theme_default_font()
	var name_w: float = font.get_string_size(strip._clip(font, "WWWWWWWWWWWWWWWW", 60.0), HORIZONTAL_ALIGNMENT_LEFT, -1.0, PartyStrip.FONT_SIZE).x
	_check.call(name_w <= 60.0, "Compañeros: los nombres largos se recortan")
	Net._members.clear()
	strip.queue_free()
