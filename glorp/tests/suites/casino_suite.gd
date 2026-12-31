extends RefCounted
## Salón de juego: caja común, sitio de las mesas y Bibb, que atiende la mesa o el puesto, nunca los dos.

var _tree: SceneTree
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	_test_till()
	await _test_world()


func _test_till() -> void:
	GameState.start_new_run(5)
	GameState.shards = 100
	_check.call(not Casino.charge(0) and not Casino.charge(-50) and GameState.shards == 100, "No se apuesta cero ni en negativo")
	_check.call(not Casino.charge(101) and GameState.shards == 100, "Sin dinero no se cobra nada")
	_check.call(Casino.charge(40) and GameState.shards == 60, "Cobra lo justo")
	Casino.pay(-10)
	_check.call(GameState.shards == 60, "Un pago negativo no quita")
	Casino.pay(80)
	_check.call(GameState.shards == 140, "Paga lo justo")
	_check.call(not Casino.settle(141, 9999) and GameState.shards == 140, "Una jugada sin dinero ni cobra ni paga")
	_check.call(Casino.settle(40, 0) and Casino.settle(50, 70) and GameState.shards == 120, "Una jugada cobra y paga de una vez")
	var last: int = 0
	for i: int in range(Casino.CHIPS.size()):
		_check.call(Casino.chip(i, 1) > last and Casino.chip(i, 30) > Casino.chip(i, 1), "La ficha %d vale más que la anterior y sube con el nivel" % i)
		last = Casino.chip(i, 1)
	_check.call(Casino.table_max(1) == last * Casino.MAX_CHIPS, "Tope de mesa")


func _test_world() -> void:
	GameState.start_new_run(700)
	var world: WorldRoot = (load("res://src/world/world_root.tscn") as PackedScene).instantiate() as WorldRoot
	_tree.root.add_child(world)
	await _tree.process_frame
	await _tree.process_frame
	world.load_zone("hub", "default")
	await _tree.process_frame
	var by_kind: Dictionary = {}
	for n: Node in _tree.get_nodes_in_group("interactables"):
		if n is WorldInteractable and not n.is_queued_for_deletion():
			by_kind[(n as WorldInteractable).kind] = n
	var table: WorldInteractable = by_kind.get(WorldInteractable.Kind.BLACKJACK) as WorldInteractable
	var wheel: WorldInteractable = by_kind.get(WorldInteractable.Kind.ROULETTE) as WorldInteractable
	var bibb: WorldInteractable = by_kind.get(WorldInteractable.Kind.MERCHANT) as WorldInteractable
	_check.call(table != null and wheel != null and table.has_node("GameTableBody") and wheel.has_node("GameTableBody"), "Las dos mesas están y son sólidas")
	var hub: ZoneData = world.get_current_zone()
	var hud: HUD = world.get("_hud") as HUD
	var dealer: Sprite2D = table.get_node("Dealer") as Sprite2D
	world.get_player().global_position = hub.tile_to_world(hub.merchant_tile + Vector2i(0, 2))
	await _tree.create_timer(0.5).timeout
	_check.call(bibb.modulate.a == 1.0 and dealer.modulate.a == 0.0, "Fuera del salón, Bibb está en su puesto")
	world.get_player().global_position = hub.tile_to_world(hub.blackjack_tile + Vector2i(0, 2))
	await _tree.create_timer(0.5).timeout
	_check.call(bibb.modulate.a == 0.0 and dealer.modulate.a == 1.0, "Dentro, Bibb reparte y el puesto queda solo")
	for pair: Array in [[table, hud.blackjack_panel], [wheel, hud.roulette_panel]]:
		var inter: WorldInteractable = pair[0] as WorldInteractable
		var panel: Control = pair[1] as Control
		_check.call(inter.global_position.distance_to(hub.tile_to_world(hub.world_to_tile(inter.global_position) + Vector2i(0, 1))) <= WorldInteractable.PROMPT_DIST, "%s: se usa desde delante" % inter.label_text)
		inter.activate(world.get_player())
		await _tree.process_frame
		_check.call(panel.visible and hud.is_modal_open(), "%s abre su panel" % inter.label_text)
		hud.call("_handle_escape")
		_check.call(not panel.visible and not _tree.paused, "%s: Escape lo cierra sin pausar" % inter.label_text)
	# Todo lo que se usa en el Bastión sigue a mano, con lo sólido tapiado
	var start: Vector2i = hub.spawns["default"] as Vector2i
	for t: Vector2i in [hub.merchant_tile, hub.trainer_tile, hub.codex_tile, hub.room_tile, hub.cook_tile, hub.juan_tile, hub.waypoint_tile, hub.portals[0]["tile"] as Vector2i]:
		_check.call(ZoneGenerator.is_reachable(hub, start, t), "Se llega a %s" % t)
	var inside: bool = true
	for p: Dictionary in hub.props:
		inside = inside and hub.is_walkable((p["tile"] as Vector2i).x, (p["tile"] as Vector2i).y)
	_check.call(inside, "Todo el decorado se apoya en el suelo")
	world.queue_free()
	await _tree.process_frame
