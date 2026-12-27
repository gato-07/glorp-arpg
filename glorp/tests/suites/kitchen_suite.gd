extends RefCounted
## La cocina de Moraga dentro del mundo real: sala, mesa, asientos, carta, escena y mejora.

var _tree: SceneTree
var _check: Callable
var _world: WorldRoot


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	GameState.start_new_run(4242)
	_world = (load("res://src/world/world_root.tscn") as PackedScene).instantiate() as WorldRoot
	tree.root.add_child(_world)
	await tree.process_frame
	_test_room()
	await _test_cancel()
	await _test_meal()
	await _test_travel()
	_test_seats_taken()
	_test_net()
	_world.queue_free()
	await tree.process_frame
	GameState.start_new_run(777)


func _hud() -> CanvasLayer:
	return _world.get_node("HUD") as CanvasLayer


func _find(kind: int) -> WorldInteractable:
	for n: Node in _tree.get_nodes_in_group("interactables"):
		if n is WorldInteractable and (n as WorldInteractable).kind == kind:
			return n as WorldInteractable
	return null


func _wait(seconds: float) -> void:
	var until: int = Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < until:
		await _tree.process_frame


func _test_room() -> void:
	var hub: ZoneData = _world.get_current_zone()
	var start: Vector2i = hub.spawns["default"]
	for t: Vector2i in [hub.cook_tile, hub.table_tile]:
		_check.call(ZoneGenerator.is_reachable(hub, start, t), "Cocina: se llega andando a %s" % t)
	var table: Vector2 = hub.tile_to_world(hub.table_tile)
	for seat: Vector2 in WorldRoot.SEATS:
		var at: Vector2i = hub.world_to_tile(table + seat)
		_check.call(hub.is_walkable(at.x, at.y), "Cocina: el asiento %s no está en un muro" % seat)
		for p: Dictionary in hub.props:
			_check.call(hub.tile_to_world(p["tile"]).distance_to(table + seat) > 14.0, "Cocina: %s no pisa el asiento %s" % [p["prop_id"], seat])
	var cook: WorldInteractable = _find(WorldInteractable.Kind.COOK)
	_check.call(cook != null and cook.is_npc() and cook.npc_id() == NpcDialogue.COOK, "Cocina: Moraga está en su sitio")
	_check.call(_find(WorldInteractable.Kind.TABLE) != null, "Cocina: hay mesa")


func _test_cancel() -> void:
	var hero: Player = _world.get_player()
	var table: WorldInteractable = _find(WorldInteractable.Kind.TABLE)
	var from: Vector2 = table.global_position + Vector2(-34.0, 14.0)
	hero.global_position = from
	table.activate(hero)
	await _wait(0.6)
	_check.call(hero.is_seated() and _hud().meal_panel.visible, "Mesa: el héroe se sienta y se abre la carta")
	_check.call(hero.global_position.distance_to(table.global_position + WorldRoot.SEATS[0]) < 1.0, "Mesa: ocupa el taburete más cercano (%s)" % hero.global_position)
	_check.call(not (hero.get("_main_hand_sprite") as Sprite2D).visible, "Mesa: guarda el arma")
	_check.call(str(hero.get("_shown_anim")) == "sit", "Mesa: postura sentada")
	_hud().meal_panel.close_panel()
	await _wait(0.6)
	_check.call(not hero.is_seated() and hero.global_position.distance_to(from) < 2.0, "Mesa: sin pedir, se levanta donde estaba")
	_check.call((hero.get("_main_hand_sprite") as Sprite2D).visible, "Mesa: recupera el arma")
	_check.call(GameState.buffs.get_active().is_empty(), "Mesa: sin pedir no hay mejora")


func _order(ids: Array) -> Dictionary:
	var dish: Dictionary = MealCatalog.cook(ids, GameState.level)
	_hud().meal_panel.visible = false
	_hud().meal_panel.ordered.emit(dish)
	return dish


func _test_meal() -> void:
	var hero: Player = _world.get_player()
	var hp: float = GameState.computed_stats.max_hp
	EventBus.dialog_requested.emit(NpcDialogue.COOK)
	_check.call(_hud().dialog_box.visible, "Moraga: habla")
	EventBus.meal_requested.emit()
	await _wait(0.5)
	_check.call(not _hud().dialog_box.visible and _hud().meal_panel.visible, "Moraga: de la charla a la carta")
	_order(["ing_meat", "ing_mushroom"])
	await _wait(0.1)
	_check.call(_hud().meal_scene.visible and _hud().is_modal_open(), "Escena: se ve y bloquea el juego")
	_check.call(str(hero.get("_shown_anim")) == "eat", "Escena: el héroe come en el mundo")
	EventBus.meal_requested.emit()
	_check.call(not _hud().meal_panel.visible, "Escena: no se pide otra comida a la vez")
	_check.call(GameState.buffs.get_active().is_empty(), "Escena: la mejora llega al terminar")
	await _wait(MealJingle.LENGTH + 0.8)
	var active: Array[Dictionary] = GameState.buffs.get_active()
	_check.call(active.size() == 1 and active[0]["id"] == MealCatalog.BUFF_ID and active[0]["name"] == "Guiso Reglamentario", "Comer: aplica el plato (%s)" % [active])
	_check.call(GameState.computed_stats.max_hp > hp and is_equal_approx(GameState.current_hp, GameState.computed_stats.max_hp), "Comer: más vida, y llena")
	_check.call(not _hud().meal_scene.visible and not hero.is_seated() and not _hud().is_modal_open(), "Comer: al acabar se recupera el control")


func _test_travel() -> void:
	var hero: Player = _world.get_player()
	EventBus.meal_requested.emit()
	await _wait(0.4)
	_world.load_zone("overworld", "default")
	await _wait(0.3)
	_check.call(not hero.is_seated() and hero.global_position.distance_to(_world.get_spawn_point()) < 2.0, "Viajar con la carta abierta: aparece en la entrada")
	EventBus.meal_requested.emit()
	_check.call(not _hud().meal_panel.visible, "Fuera del Bastión no hay mesa")
	_world.load_zone("hub", "default")
	EventBus.meal_requested.emit()
	await _wait(0.4)
	_order(["ing_root", "ing_herb"])
	await _wait(0.1)
	_world.load_zone("overworld", "default")
	await _wait(0.3)
	var active: Array[Dictionary] = GameState.buffs.get_active()
	_check.call(active.size() == 1 and active[0]["name"] == "Sopa sin Preguntas", "Viajar comiendo: la comida cuenta y sustituye a la anterior")
	_check.call(not _hud().meal_scene.visible and hero.global_position.distance_to(_world.get_spawn_point()) < 2.0, "Viajar comiendo: aparece en la entrada")
	_world.load_zone("hub", "default")


func _test_seats_taken() -> void:
	var hero: Player = _world.get_player()
	var table: Vector2 = _find(WorldInteractable.Kind.TABLE).global_position
	var fakes: Array[Node2D] = []
	for i: int in range(WorldRoot.SEATS.size() - 1):
		var ally := Node2D.new()
		_world.add_child(ally)
		ally.global_position = table + WorldRoot.SEATS[i]
		ally.add_to_group("remote_players")
		fakes.append(ally)
	hero.global_position = table + Vector2(-40.0, 10.0)
	_check.call(_world.seat_player() and (hero.get("_forced_to") as Vector2).distance_to(table + WorldRoot.SEATS[-1]) < 1.0, "Sala: cada uno en su taburete")
	hero.leave_seat()
	fakes[0].remove_from_group("remote_players")
	for f: Node2D in fakes:
		f.free()


func _test_net() -> void:
	var hero: Player = _world.get_player()
	hero.sit_down(hero.global_position, false)
	var pose: PackedFloat32Array = hero.net_pose()
	_check.call(RemotePlayer.is_valid_pose(pose) and int(pose[RemotePlayer.FLAGS]) & RemotePlayer.F_SEATED != 0, "Red: los compañeros saben que está sentado")
	hero.leave_seat()
	_check.call(int(hero.net_pose()[RemotePlayer.FLAGS]) & RemotePlayer.F_SEATED == 0, "Red: y que se levantó")
