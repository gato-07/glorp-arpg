extends RefCounted
## Pasos de smoke_tour.gd.

var _ok: bool = true


func go(tree: SceneTree) -> bool:
	await tree.create_timer(0.3).timeout
	_check(SaveManager.create_character("Prueba", {}) != "" and SaveManager.has_current(), "crea personaje")
	tree.change_scene_to_file("res://src/world/world_root.tscn")
	await tree.create_timer(1.5).timeout
	var world: WorldRoot = tree.current_scene as WorldRoot
	_check(world != null and world.get_player() != null, "entra en el Bastión")
	if world == null or world.get_player() == null:
		return false
	_check(world.seat_player(), "se sienta a la mesa de Moraga")
	world.get_player().leave_seat()
	for zone: Dictionary in ZoneRegistry.ZONES:
		var id: String = str(zone["id"])
		if id == "hub":
			continue
		world.load_zone(id)
		await tree.create_timer(0.8).timeout
		var foes: Array[Node] = tree.get_nodes_in_group("enemies")
		var chief: bool = foes.any(func(n: Node) -> bool: return n is BossEntity or n is Enemy and (n as Enemy).is_guardian())
		_check(GameState.current_zone_id == id and foes.size() > 10 and chief, "%s: %d enemigos y quien los manda" % [id, foes.size()])
	_check(SaveManager.save_current() and SaveManager.list_characters().any(func(c: Dictionary) -> bool: return c["id"] == SaveManager.current_id and not c["corrupt"]), "guarda la partida")
	return _ok


func _check(passed: bool, what: String) -> void:
	_ok = _ok and passed
	print("[%s] %s" % ["OK" if passed else "FAIL", what])
