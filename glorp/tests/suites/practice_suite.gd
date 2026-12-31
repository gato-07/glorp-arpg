extends RefCounted
## Sala de prácticas (muñecos) y efecto de subir de nivel.

var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	_check = check
	_test_room()
	GameState.start_new_run(777)
	var world: WorldRoot = (load("res://src/world/world_root.tscn") as PackedScene).instantiate() as WorldRoot
	tree.root.add_child(world)
	await tree.process_frame
	world.load_zone("hub", "default")
	await tree.physics_frame
	await _test_dummy(tree, world)
	await _test_level_up(tree, world)
	world.queue_free()
	await tree.process_frame


func _test_room() -> void:
	var hub: ZoneData = ZoneGenerator.generate_zone("hub", 5)
	var spawn: Vector2i = hub.spawns["default"] as Vector2i
	_check.call(hub.dummy_tiles.size() == 6, "Bastión: seis muñecos")
	for t: Vector2i in hub.dummy_tiles:
		_check.call(ZoneGenerator.is_reachable(hub, spawn, t), "Se llega al muñeco de %s" % t)
		_check.call(not hub.props.any(func(p: Dictionary) -> bool: return p["tile"] == t and p.has("solid")), "Nada encima del muñeco de %s" % t)
	_check.call(not hub.is_walkable(ZoneGenerator.CASINO_WIDTH + 36, 23), "La sala tiene su propio muro al norte")
	for id: String in ["overworld", "ashfrost_pass", "overworld_cave"]:
		_check.call(ZoneGenerator.generate_zone(id, 5).dummy_tiles.is_empty(), "%s no lleva muñecos" % id)


func _test_dummy(tree: SceneTree, world: WorldRoot) -> void:
	var list: Array[Node] = tree.get_nodes_in_group(TrainingDummy.GROUP)
	_check.call(list.size() == 6, "Los muñecos están en el mundo")
	var d: TrainingDummy = list[0] as TrainingDummy
	var home: Vector2 = d.global_position
	var xp: int = GameState.xp
	var player: Player = world.get_player()
	player.global_position = home + Vector2(-20.0, 0.0)
	for i: int in range(5):
		_check.call(d.take_damage(5000.0, GameEnums.DamageType.PHYSICAL) >= 5000.0, "Devuelve el daño encajado")
		await tree.physics_frame
	_check.call(d.hp > 0.0 and d.hits == 5 and d.total >= 25000.0, "No muere y apunta la tanda")
	_check.call(d.dps() <= d.total, "El daño por segundo no se infla en el primer segundo")
	_check.call(d._panel.visible and d._dps_label.text.contains("por segundo"), "Se lee el marcador")
	d.apply_knockback(Vector2(600.0, 0.0))
	d.global_position += Vector2(80.0, 0.0)
	await tree.physics_frame
	_check.call(d.global_position == home, "Nada se lo lleva de su sitio")
	_check.call(absf(d._sprite.rotation) > 0.0 and absf(d._sprite.rotation) <= 0.56, "Se mece con el golpe")
	d.status.apply_dot("burn", 10.0, 1.0, GameEnums.DamageType.DARK_MAGIC)
	d.status.apply_freeze(0.5)
	var before: float = d.total
	for i: int in range(45):
		await tree.physics_frame
	_check.call(d.total > before, "El daño en el tiempo también cuenta")
	_check.call(GameState.xp == xp, "No da experiencia")
	d._since = TrainingDummy.REST + 1.0
	d.take_damage(10.0, GameEnums.DamageType.PHYSICAL)
	_check.call(d.hits == 1 and d.total < 100.0, "Tras un descanso, tanda nueva")
	_check.call(SkillContext.enemies_in(tree, home, 20.0).has(d), "Las habilidades de área lo alcanzan")
	# Todas las habilidades y armas pasan por aquí: que lo admita quien mira a los enemigos
	world._remember_zone()
	world._update_enemy_sleep()
	Net.world.register(d)
	player.set("_hurt_timer", 0.0)
	player.passives.fight_timer = 0.0
	_check.call(GameState.respec_combat_reason() == "", "Con el muñeco al lado se puede reiniciar")
	_check.call(d.net_id == 0, "No entra en la lista de enemigos de la sala")
	player.global_position = home + Vector2(-20.0, 0.0)
	var shot := Projectile.new()
	shot.setup(home + Vector2(-60.0, -4.0), Vector2.RIGHT, 300.0, 40.0, GameEnums.DamageType.WHITE_MAGIC, true, "proj_wave", 1.0)
	shot.world_zone = world.get_current_zone()
	world.get_effects_layer().add_child(shot)
	var hits: int = d.hits
	for i: int in range(30):
		await tree.physics_frame
	_check.call(d.hits > hits, "Un proyectil le da (y no choca antes con el poste)")


func _test_level_up(tree: SceneTree, world: WorldRoot) -> void:
	var player: Player = world.get_player()
	GameState.gain_xp(1)
	_check.call(not player.has_node(LevelUpFx.NODE), "Ganar experiencia sin subir no lanza nada")
	GameState.gain_xp(GameState.xp_to_next)
	var fx: LevelUpFx = player.get_node_or_null(LevelUpFx.NODE) as LevelUpFx
	_check.call(fx != null and fx.level == GameState.level, "Al subir sale el efecto con su nivel")
	GameState.gain_xp(GameState.xp_to_next)
	var again: LevelUpFx = player.get_node_or_null(LevelUpFx.NODE) as LevelUpFx
	_check.call(again != fx and again.level == GameState.level, "Dos niveles seguidos: uno solo, con el último")
	for i: int in range(240):
		await tree.process_frame
		if not is_instance_valid(again):
			break
		again._process(0.05)
	await tree.process_frame
	_check.call(not player.has_node(LevelUpFx.NODE), "Se recoge solo")
	# Un compañero que sube también lo muestra; al entrar en la sala, no
	var mate := RemotePlayer.new()
	world.add_actor(mate)
	var look: Dictionary = {"name": "Ana", "level": 7, "appearance": GameState.appearance.duplicate(), "items": [{}, {}]}
	mate.dress(look, Color.WHITE)
	_check.call(not mate.has_node(LevelUpFx.NODE), "Entrar en la sala no lanza el efecto")
	look["level"] = 8
	mate.dress(look, Color.WHITE)
	_check.call(mate.has_node(LevelUpFx.NODE), "El compañero que sube brilla")
	mate.queue_free()
