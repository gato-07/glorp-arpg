extends RefCounted
## Cuerpo de nat_peer.gd, aparte para que los autoloads ya existan al compilarlo.


static func run(tree: SceneTree, args: PackedStringArray) -> void:
	Engine.max_fps = 60
	var hosting: bool = args[0] == "host"
	var probe: NetProbe = NetProbe.boot(tree, 111 if hosting else 222, "Ana" if hosting else "Beto")
	if args.size() > 2 and args[2] != "":
		RoomBeacon.brokers = args[2].split(",")
	if args.size() > 3 and args[3] != "":
		NetTunnel.stun_servers = args[3].split(",")
	var code: String = RoomCode.new_room(args[1].hex_decode())
	var why: Array[String] = [""]
	Net.session_failed.connect(func(reason: String) -> void: why[0] = reason)
	await tree.process_frame
	var ok: bool = false
	if hosting:
		NetBridge.fixed_code = code
		Net.open_to_network = true
		Net.host_room("Prueba")
		await NetProbe.wait_until(tree, func() -> bool: return Net.internet_status() != "checking", 12.0)
		print("SALA: %s" % Net.internet_status())
		ok = await NetProbe.wait_until(tree, func() -> bool: return Net.members().size() == 2 and Net.allies().size() == 1, 70.0)
		if ok:
			var id: int = int(Net.members()[1]["id"])
			probe.travel("overworld")
			ok = await NetProbe.wait_until(tree, func() -> bool:
				var s: Variant = await probe.ask(id, "status")
				return s is Dictionary and s["zone"] == "overworld" and int(s["foes"]) > 0, 20.0)
			await tree.create_timer(6.0).timeout
			ok = ok and Net.members().size() == 2
			print("PING: %d ms" % (int(Net.members()[1]["ping"]) if ok else -1))
			await probe.ask(id, "leave")
			await tree.create_timer(0.5).timeout
	else:
		# El anfitrión puede tardar en abrir: se insiste, como haría una persona.
		for i: int in range(5):
			why[0] = ""
			Net.join_room(code)
			ok = await NetProbe.wait_until(tree, func() -> bool: return Net.is_client() or Net.state == Net.State.OFFLINE, 40.0) and Net.is_client()
			if ok or not why[0].contains("ninguna sala"):
				break
		if ok:
			await NetProbe.wait_until(tree, func() -> bool: return Net.state == Net.State.OFFLINE, 60.0)
	print("RESULTADO %s: %s %s" % [args[0], "OK" if ok else "NO", why[0]])
	Net.leave_room()
	await tree.create_timer(0.3).timeout
	tree.quit(0 if ok else 1)
