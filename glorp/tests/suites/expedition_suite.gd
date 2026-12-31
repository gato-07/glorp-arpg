extends RefCounted
## Expediciones: lo que se conserva dentro de una, lo que se renueva en la siguiente y el portal
## de ida y vuelta al Bastión.

var _tree: SceneTree = null
var _check: Callable
var _probe: NetProbe = null
var _wr: WorldRoot = null


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	_probe = NetProbe.boot(tree, 4242, "Eva")
	_wr = _probe.world()
	await tree.process_frame
	await _test_first_departure()
	await _test_persistence()
	await _test_portal()
	await _test_portal_blocks()
	await _test_scroll()
	await _test_next_expedition()
	await _test_quest_drop()
	await _test_death()
	await _test_old_save()
	_wr.queue_free()
	_probe.queue_free()
	await tree.process_frame


func _go(zone_id: String, tag: String = "default") -> void:
	EventBus.zone_transition_requested.emit(zone_id, tag)
	await NetProbe.wait_until(_tree, func() -> bool: return _wr.current_zone.id == zone_id and _wr.can_travel(), 5.0)
	await _tree.process_frame


func _foes() -> Array:
	return _tree.get_nodes_in_group("enemies").filter(func(n: Node) -> bool: return n is Enemy and not n.is_queued_for_deletion() and n.get("_dead") != true)


func _portal() -> TownPortal:
	for n: Node in _tree.get_nodes_in_group("town_portal"):
		if not n.is_queued_for_deletion():
			return n as TownPortal
	return null


## El jefe estorba en las pruebas del portal: se le aleja del jugador.
func _quiet_spot() -> Vector2:
	for y: int in range(8, _wr.current_zone.height - 8):
		for x: int in range(8, _wr.current_zone.width - 8):
			var p: Vector2 = _wr.current_zone.tile_to_world(Vector2i(x, y))
			if _wr.current_zone.is_walkable(x, y) and _wr.current_zone.is_walkable(x + 2, y) and p.distance_to(_wr.get_spawn_point()) > 200.0 and _foes().all(func(e: Enemy) -> bool: return e.global_position.distance_to(p) > 260.0):
				return p
	return _wr.get_spawn_point()


func _test_first_departure() -> void:
	var before: int = GameState.expedition
	_check.call(_wr.current_zone.pois.is_empty() and _wr.current_memory().objective() == "", "El Bastión no tiene lugares ni pendientes")
	await _go("overworld")
	_check.call(GameState.expedition == before + 1, "Salir del Bastión empieza una expedición")
	_check.call(_tree.get_nodes_in_group("boss").size() == 1 and _wr.current_memory().objective().begins_with("Jefe vivo · Lugares 0/"), "Objetivo a la vista (%s)" % _wr.current_memory().objective())


func _test_persistence() -> void:
	var tiles: int = hash(_wr.current_zone.tiles)
	var foes: Array = _foes()
	for i: int in range(3):
		(foes[i] as Enemy).take_damage(1.0e7, 0, false)
	var hurt: Enemy = foes[5]
	hurt.take_damage(hurt.max_hp * 0.5, 0, false)
	var ratio: float = hurt.hp / hurt.max_hp
	await _tree.create_timer(0.6).timeout
	for n: Node in _tree.get_nodes_in_group("interactables"):
		if n.has_meta("chest_idx"):
			n.call("activate", _wr.get_player())
			break
	var gem: ItemInstance = LootGenerator.create_instance("raven_cape", GameEnums.ItemRarity.RARE)
	_wr.drop_item(gem, _quiet_spot())
	var opened: int = GameState.opened_chests.size()
	var left: int = _foes().size()
	_wr.current_zone.reveal_around(Vector2i(30, 30), 5)
	var explored: int = _wr.current_zone.explored_version
	var drops: int = _tree.get_nodes_in_group("loot_drops").size()
	_check.call(opened == 1 and left < foes.size(), "Hay cofre abierto y bajas (%d de %d)" % [left, foes.size()])
	var n_exp: int = GameState.expedition
	await _go("ashen_foundry")
	_check.call(GameState.expedition == n_exp, "Pasar a otra zona no gasta la expedición")
	await _go("overworld", "portal_foundry")
	_check.call(hash(_wr.current_zone.tiles) == tiles and _wr.current_zone.explored_version >= explored, "Mismo mapa, y sigue explorado")
	_check.call(_foes().size() == left, "Los muertos siguen muertos (%d y %d)" % [_foes().size(), left])
	_check.call(_foes().any(func(e: Enemy) -> bool: return absf(e.hp / e.max_hp - ratio) < 0.02), "Los heridos siguen heridos")
	var open_nodes: int = _tree.get_nodes_in_group("interactables").filter(func(n: Node) -> bool: return n.has_meta("chest_idx") and n.get("opened") == true and not n.is_queued_for_deletion()).size()
	_check.call(open_nodes == 1, "El cofre sigue abierto")
	var items: Array = _tree.get_nodes_in_group("loot_drops").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion())
	_check.call(items.any(func(n: Node) -> bool: return n.get("item") == gem) and items.size() == mini(drops, ZoneMemory.LOOT_MAX), "El botín del suelo aguanta (%d de %d)" % [items.size(), drops])
	var many: Array[Dictionary] = []
	for i: int in range(80):
		many.append({"item": null, "shards": 1, "pos": Vector2.ZERO})
	many.append({"item": gem, "shards": 0, "pos": Vector2.ZERO})
	var m := ZoneMemory.new()
	m.keep_loot(many)
	_check.call(m.loot.size() == ZoneMemory.LOOT_MAX and m.loot[0]["item"] == gem, "Con tope, y se guarda lo mejor")


func _test_portal() -> void:
	var p: Player = _wr.get_player()
	var at: Vector2 = _quiet_spot()
	p.global_position = at
	p.velocity = Vector2.ZERO
	EventBus.town_portal_requested.emit()
	var cast: PortalCast = _wr.get("_portal_cast")
	_check.call(cast.is_casting() and _portal() == null, "Invocar lleva su conjuro")
	p.global_position += Vector2(9.0, 0.0)
	await _tree.create_timer(0.1).timeout
	_check.call(not cast.is_casting(), "Moverse lo interrumpe")
	p.global_position = at
	EventBus.town_portal_requested.emit()
	p.set("_invuln_timer", 0.0)
	p.receive_damage(1.0, GameEnums.DamageType.PHYSICAL)
	await _tree.create_timer(0.1).timeout
	_check.call(not cast.is_casting(), "Un golpe lo interrumpe")
	await _tree.create_timer(0.7).timeout
	GameState.full_heal()
	p.global_position = at
	EventBus.town_portal_requested.emit()
	var began: int = Time.get_ticks_msec()
	_check.call(await NetProbe.wait_until(_tree, func() -> bool: return _portal() != null, 4.0), "Se abre el portal")
	_check.call(Time.get_ticks_msec() - began > 1200 and _portal().global_position.distance_to(at) <= 30.0, "Tras 1,5 s y al lado")
	var opened_at: Vector2 = p.global_position
	var left: int = _foes().size()
	var n_exp: int = GameState.expedition
	_portal().activate(p)
	await NetProbe.wait_until(_tree, func() -> bool: return _wr.current_zone.id == "hub", 5.0)
	await _tree.process_frame
	var back: TownPortal = _portal()
	_check.call(back != null and back.target_zone == "overworld" and back.global_position.distance_to(_wr.current_zone.tile_to_world(_wr.current_zone.fountain_tile)) < 180.0, "El de vuelta espera junto a la plaza")
	_check.call(p.global_position.distance_to(back.global_position) < 40.0, "Y se sale por él")
	var crowded: bool = _tree.get_nodes_in_group("interactables").any(func(n: Node) -> bool: return n != back and not n.is_queued_for_deletion() and (n as Node2D).global_position.distance_to(back.global_position) < 24.0)
	_check.call(not crowded, "Sin pisar a nadie")
	p.global_position += Vector2(60.0, 0.0)
	back.activate(p)
	await NetProbe.wait_until(_tree, func() -> bool: return _wr.current_zone.id == "overworld", 5.0)
	_check.call(p.global_position.distance_to(opened_at) < 0.5, "Vuelve al punto exacto (%s y %s)" % [p.global_position, opened_at])
	await _tree.process_frame
	_check.call(GameState.expedition == n_exp and _foes().size() == left and _portal() == null and _wr.expedition.portal.is_empty(), "La misma expedición, y el portal se gasta")


func _test_portal_blocks() -> void:
	var p: Player = _wr.get_player()
	var boss: BossEntity = _tree.get_first_node_in_group("boss") as BossEntity
	boss.set("_activated", true)
	p.global_position = boss.global_position + Vector2(120.0, 0.0)
	_check.call(_wr.portal_block().contains("jefe"), "Con el jefe despierto al lado, no")
	boss.set("_activated", false)
	_check.call(_wr.portal_block() == "", "Dormido, sí")
	await _go("ashen_foundry")
	EventBus.zone_transition_requested.emit("hub", Expedition.PORTAL_TAG)
	await _tree.process_frame
	await _tree.process_frame
	_check.call(_wr.current_zone.id == "ashen_foundry", "Sin portal abierto no se cruza")
	_wr.get_player().global_position = _quiet_spot()
	_wr.open_town_portal()
	var first: Vector2 = _wr.expedition.portal["at"]
	_wr.get_player().global_position = _wr.get_spawn_point()
	_wr.open_town_portal()
	await _tree.process_frame
	_check.call(_tree.get_nodes_in_group("town_portal").size() == 1 and _wr.expedition.portal["at"] != first, "Abrir otro cierra el anterior")


func _test_scroll() -> void:
	_wr.set_portal({})
	var item: ItemInstance = LootGenerator.create_instance("scroll_return")
	_check.call(ConsumableEffects.can_use(item) == "", "El pergamino se puede leer")
	ConsumableEffects.apply(item)
	_check.call(_portal() != null and _wr.current_zone.id == "ashen_foundry", "Abre el portal al instante, sin llevarte")
	await _go("hub", Expedition.PORTAL_TAG)
	_check.call(_wr.current_zone.id == "hub" and ConsumableEffects.can_use(item) != "" and _wr.portal_block() != "", "En el Bastión no se gasta")


func _test_next_expedition() -> void:
	var before: ZoneData = _wr.expedition.memory("overworld").zone
	var old: int = hash(before.tiles)
	var walked: int = before.explored.count(1)
	_wr.expedition.memory("overworld").boss_dead = true
	GameState.defeated_bosses["overworld"] = true
	await _go("overworld")
	var now: ZoneData = _wr.current_zone
	_check.call(now != before and hash(now.tiles) == old, "Otra expedición, el mismo mapa")
	_check.call(now.explored.count(1) >= walked and now.seen.count(1) < walked, "Se recuerda lo explorado (%d de %d), aún sin volver a ver" % [now.explored.count(1), walked])
	_check.call(now.chests != before.chests and now.pois != before.pois, "Cofres y lugares cambian de sitio")
	_check.call(_tree.get_nodes_in_group("boss").filter(func(n: Node) -> bool: return not n.is_queued_for_deletion()).size() == 1, "El jefe ha vuelto aunque cayera alguna vez")
	_check.call(GameState.opened_chests.is_empty() and _wr.expedition.portal.is_empty(), "Cofres cerrados y portal viejo fuera")
	_check.call(_wr.expedition.zones.keys() == ["overworld"], "Las zonas de la anterior se sueltan")


func _test_quest_drop() -> void:
	var p: Player = _wr.get_player()
	var boss: BossEntity = _tree.get_first_node_in_group("boss") as BossEntity
	p.global_position = boss.global_position + Vector2(0.0, 60.0)
	boss.take_damage(1.0e8, 0, true)
	await NetProbe.wait_until(_tree, func() -> bool: return _wr.current_memory().boss_dead, 4.0)
	_check.call(_wr.current_memory().boss_dead and _wr.current_memory().objective().begins_with("Jefe vencido"), "El objetivo apunta la baja")
	await _go("ashen_foundry")
	await _go("overworld", "portal_foundry")
	_check.call(_tree.get_nodes_in_group("boss").is_empty(), "Dentro de la expedición no resucita")
	# Los encargos los decide QuestLog: aquí solo que un id suyo acaba en el suelo.
	var fake := FakeQuests.new()
	var real: QuestLog = GameState.quests
	GameState.quests = fake
	_wr.call("_drop_quest_item", "boss_warden", p.global_position)
	GameState.quests = real
	var got: Array = _tree.get_nodes_in_group("loot_drops").filter(func(n: Node) -> bool: return n.get("item") != null and n.get("item").base_data.id == "raven_cape" and n.get("_glow_power") == 1.0)
	_check.call(got.size() == 1, "El objeto del encargo cae con brillo propio")


class FakeQuests extends QuestLog:
	func boss_drop(_boss_type: String) -> String:
		return "raven_cape"


func _test_death() -> void:
	_wr.get_player().global_position = _quiet_spot()
	_wr.open_town_portal()
	_check.call(not _wr.expedition.portal.is_empty(), "Hay portal abierto")
	_check.call(_probe.fall(), "El héroe cae")
	_check.call(_wr.portal_block() != "", "Caído no se abren portales")
	_check.call(await NetProbe.wait_until(_tree, func() -> bool: return _wr.current_zone.id == "hub" and not _wr.get_player().is_down(), 12.0), "Despierta en el Bastión")
	await _tree.process_frame
	_check.call(_wr.expedition.portal.is_empty() and _portal() == null, "Morir no deja portal de vuelta")
	var n_exp: int = GameState.expedition
	await _go("overworld")
	_check.call(GameState.expedition == n_exp + 1 and not _wr.current_memory().boss_dead, "La siguiente salida es otra expedición")


func _test_old_save() -> void:
	var d: Dictionary = GameState.to_dict()
	d.erase("expedition")
	d["bosses"] = ["overworld"]
	d["chests"] = ["overworld:1:1", 7, null]
	GameState.load_dict(d)
	await _go("hub")
	await _go("overworld")
	_check.call(GameState.defeated_bosses.has("overworld") and not _wr.current_memory().boss_dead and _tree.get_nodes_in_group("boss").size() >= 1, "Una partida antigua carga y su jefe vuelve a la zona")
