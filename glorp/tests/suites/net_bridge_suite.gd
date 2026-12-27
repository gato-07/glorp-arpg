extends RefCounted
## Entrar por internet con el código: recados cifrados, camino directo y una partida real por él,
## con servicios de mentira. Los routers de verdad se prueban en tests/tools/nat_test.sh.

var _tree: SceneTree
var _check: Callable
var _fake: FakeServices


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	var brokers: PackedStringArray = RoomBeacon.brokers
	var stuns: PackedStringArray = NetTunnel.stun_servers
	_fake = FakeServices.new()
	tree.root.add_child(_fake)
	RoomBeacon.brokers = [_fake.url, "ws://127.0.0.1:9/"]
	NetTunnel.stun_servers = [_fake.stun]
	_test_addresses()
	_test_letters()
	await _test_failures()
	await _test_game()
	RoomBeacon.brokers = brokers
	NetTunnel.stun_servers = stuns
	_fake.queue_free()


func _until(cond: Callable, seconds: float) -> bool:
	return await NetProbe.wait_until(_tree, cond, seconds)


func _test_addresses() -> void:
	_check.call(NetTunnel.split_address("1.2.3.4:5") == {"ip": "1.2.3.4", "port": 5} and NetTunnel.split_address("[2001:db8::1]:70") == {"ip": "2001:db8::1", "port": 70}, "Dirección: IPv4 e IPv6 con puerto")
	for junk: String in ["", ":", "1.2.3.4", "1.2.3.4:0", "1.2.3.4:70000", "hola:5", "[hola]:5", "[1.2.3.4]:5", "2001:db8::1:70", "a".repeat(200) + ":5"]:
		_check.call(NetTunnel.split_address(junk).is_empty(), "Dirección: rechaza '%s'" % junk.left(20))
	var head := PackedByteArray([1, 1, 0, 12, 0x21, 0x12, 0xA4, 0x42, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12])
	var v4: PackedByteArray = head + PackedByteArray([0, 0x20, 0, 8, 0, 1, 0x21 ^ 0x12, 0x12 ^ 0x34, 8 ^ 0x21, 8 ^ 0x12, 4 ^ 0xA4, 4 ^ 0x42])
	_check.call(NetTunnel.parse_stun(v4) == "8.8.4.4:4660", "STUN: lee la dirección pública (%s)" % NetTunnel.parse_stun(v4))
	var v6: PackedByteArray = head + PackedByteArray([0, 0x20, 0, 20, 0, 2, 0x21 ^ 0x12, 0x12 ^ 0x34]) + PackedByteArray([0x20 ^ 0x21, 0x01 ^ 0x12, 0xA4, 0x42, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 12 ^ 1])
	_check.call(NetTunnel.parse_stun(v6) == "[2001:0:0:0:0:0:0:1]:4660" and not NetTunnel.split_address(NetTunnel.parse_stun(v6)).is_empty(), "STUN: también IPv6 (%s)" % NetTunnel.parse_stun(v6))
	var safe: bool = true
	for n: int in range(v4.size()):
		safe = safe and NetTunnel.parse_stun(v4.slice(0, n)) == ""
	_check.call(safe, "STUN: una respuesta cortada no vale")


func _test_letters() -> void:
	var room: String = RoomCode.new_room()
	var start: int = Time.get_ticks_msec()
	var keys: Dictionary = NetBridge.derive(room)
	_check.call(Time.get_ticks_msec() - start < 200, "Recados: preparar las claves no frena el juego (%d ms)" % (Time.get_ticks_msec() - start))
	var id: String = "0123456789abcdef"
	var raw: PackedByteArray = NetBridge.seal({"id": id, "at": ["1.2.3.4:5", "basura", 7]}, keys, true)
	_check.call(NetBridge.unseal(raw, keys, true) == {"id": id, "at": PackedStringArray(["1.2.3.4:5"]), "strict": false}, "Recados: van y vuelven, sin direcciones basura")
	_check.call(NetBridge.unseal(raw, keys, false).is_empty() and NetBridge.unseal(raw, NetBridge.derive(RoomCode.new_room()), true).is_empty(), "Recados: no valen en el otro sentido ni con otro código")
	var tight: bool = true
	for i: int in range(raw.size()):
		var bad: PackedByteArray = raw.duplicate()
		bad[i] ^= 1
		tight = tight and NetBridge.unseal(bad, keys, true).is_empty() and NetBridge.unseal(raw.slice(0, i), keys, true).is_empty()
	_check.call(tight, "Recados: alterados o cortados se descartan")
	for bad: Dictionary in [{}, {"id": 5, "at": []}, {"id": "zz", "at": []}, {"id": id}, {"id": id, "at": "1.2.3.4:5"}]:
		_check.call(NetBridge.unseal(NetBridge.seal(bad, keys, true), keys, true).is_empty(), "Recados: descarta %s" % bad)
	_check.call(not str(keys["topic"]).contains(room), "Recados: el tema del tablón no delata el código")


func _test_failures() -> void:
	var guest := NetBridge.new()
	_tree.root.add_child(guest)
	var said: Array = []
	guest.failed.connect(func(r: String) -> void: said.append(r))
	guest.linked.connect(func(p: int) -> void: said.append(p))
	guest.join(RoomCode.new_room())
	await _until(func() -> bool: return guest._beacon.online() and guest._looked, 6.0)
	guest._limit = minf(guest._limit, 1.5)
	await _until(func() -> bool: return not said.is_empty(), 4.0)
	_check.call(said.size() == 1 and str(said[0]).contains("ninguna sala"), "Sin sala con ese código lo dice (%s)" % [said])
	said.clear()
	guest.join(RoomCode.new_room())
	await _until(func() -> bool: return guest._beacon.online() and guest._looked, 6.0)
	# Un anfitrión que contesta pero al que no hay forma de llegar
	guest._on_message("", NetBridge.seal({"id": guest._my_id, "at": ["127.0.0.1:9"]}, guest._keys, true))
	_check.call(guest._answered, "Oye la respuesta del anfitrión")
	guest._limit = 0.5
	await _until(func() -> bool: return not said.is_empty(), 3.0)
	_check.call(said.size() == 1 and str(said[0]).contains("otra persona cree la sala"), "Sin camino posible explica qué probar (%s)" % [said])
	RoomBeacon.brokers = ["ws://127.0.0.1:9/"]
	said.clear()
	guest.join(RoomCode.new_room())
	guest._limit = 1.0
	await _until(func() -> bool: return not said.is_empty(), 3.0)
	_check.call(said.size() == 1 and str(said[0]).contains("conexión a internet"), "Sin servicio de salas lo dice (%s)" % [said])
	RoomBeacon.brokers = [_fake.url, "ws://127.0.0.1:9/"]
	_check.call(await _until(func() -> bool: return guest.get_child_count() == 0, 2.0), "Al fallar no quedan hilos ni sockets")
	guest.queue_free()


class NoRouter:
	extends RefCounted
	func discover(_timeout: int) -> int:
		return UPNP.UPNP_RESULT_NO_DEVICES


func _test_game() -> void:
	var probe: NetProbe = NetProbe.boot(_tree, 111, "Ana")
	await _tree.process_frame
	Net._mapper.factory = func() -> Variant: return NoRouter.new()
	Net.open_to_network = true
	_fake.overheard.clear()
	_check.call(Net.host_room("Internet") == "" and Net.internet_status() == "checking", "Se abre la sala")
	Net._discovery.stop_advertising()
	_check.call(await _until(func() -> bool: return Net.internet_status() == "open", 8.0), "El código sirve por internet sin tocar el router")
	var code: String = Net.room_code()
	_check.call(RoomCode.parse(code).has("room"), "El código no lleva la dirección (%s)" % code)
	_fake.drop_all()
	await _until(func() -> bool: return not Net._bridge.is_ready(), 3.0)
	_check.call(Net.room_code() == code and await _until(func() -> bool: return Net._bridge.is_ready(), 6.0), "Si el tablón se corta vuelve solo, con el mismo código")
	OS.set_environment("GLORP_TEST_CODE", code)
	OS.set_environment("GLORP_TEST_BROKER", _fake.url)
	OS.set_environment("GLORP_TEST_STUN", _fake.stun)
	NetProbe.launch_guest(0, "Beto")
	NetProbe.launch_guest(0, "Carla")
	_check.call(await _until(func() -> bool: return Net.members().size() == 3 and Net.allies().size() == 2, 30.0), "Entran dos invitados con el código")
	var clear: bool = false
	for m: PackedByteArray in _fake.overheard:
		var text: String = m.get_string_from_ascii()
		clear = clear or text.contains("at") and text.contains("id") or text.contains(PortMapper.local_ipv4())
	_check.call(not _fake.overheard.is_empty() and not clear, "Por el tablón no pasa ninguna dirección legible")
	if Net.members().size() == 3:
		var ids: Array = Net.members().slice(1).map(func(m: Dictionary) -> int: return m["id"])
		_fake.muted = true
		var before: int = _fake.overheard.size()
		probe.travel("overworld")
		var there: Callable = func(id: int) -> bool:
			var s: Variant = await probe.ask(id, "status")
			return s is Dictionary and s["zone"] == "overworld" and bool(s["ready"]) and int(s["foes"]) > 0
		_check.call(await _until(func() -> bool: return await there.call(ids[0]) and await there.call(ids[1]), 20.0), "Viajan juntos y ven a los enemigos")
		await _tree.create_timer(2.5).timeout
		_check.call(int(Net.members()[1]["ping"]) >= 0 and int(Net.members()[1]["ping"]) < 150, "El túnel responde con rapidez (%d ms)" % int(Net.members()[1]["ping"]))
		_check.call(_fake.overheard.size() == before, "La partida no usa el tablón")
		await probe.ask(ids[0], "leave")
		_check.call(await _until(func() -> bool: return Net.members().size() == 2, 5.0), "Quien sale se despide por el túnel")
	Net.leave_room()
	_check.call(await _until(func() -> bool: return Net._bridge.get_child_count() == 0, 2.0), "Al cerrar la sala se cierra el túnel")
	await _until(func() -> bool: return FileAccess.get_file_as_string(NetProbe.guest_log("Carla")).contains("FIN"), 6.0)
	for hero: String in ["Beto", "Carla"]:
		_check.call(NetProbe.guest_errors(hero) == "", "%s sin errores: %s" % [hero, NetProbe.guest_errors(hero)])
	for key: String in ["GLORP_TEST_CODE", "GLORP_TEST_BROKER", "GLORP_TEST_STUN"]:
		OS.unset_environment(key)
	Net.open_to_network = false
	Net._mapper.factory = func() -> Variant: return UPNP.new()
	probe.world().queue_free()
	probe.queue_free()
	await _tree.process_frame
