extends RefCounted
## Cuerpo de net_guest.gd, aparte para que los autoloads ya existan al compilarlo.

const LIFE: float = 100.0


static func run(tree: SceneTree, port: int, hero: String, protocol: int) -> void:
	NetProbe.boot(tree, 222, hero)
	Net.session_failed.connect(func(reason: String) -> void: print("SALA: " + reason))
	Net.hello_protocol = protocol
	var problem: String = Net.join_room("127.0.0.1:%d" % port)
	if problem != "":
		printerr("ERROR: " + problem)
	await NetProbe.wait_until(tree, func() -> bool: return Net.is_client() or Net.state == Net.State.OFFLINE, 12.0)
	await NetProbe.wait_until(tree, func() -> bool: return Net.state == Net.State.OFFLINE, LIFE)
	# Fuera de la sala: comprueba que vuelve a su propio mundo
	if protocol == Net.PROTOCOL:
		await tree.create_timer(1.5).timeout
		var s: Dictionary = (tree.root.get_node("NetProbe") as NetProbe).status()
		print("FIN zona=%s mundo_propio=%s aliados=%d" % [s["zone"], Net.world.world_seed() == 222, tree.get_nodes_in_group("remote_players").size()])
	tree.quit()
