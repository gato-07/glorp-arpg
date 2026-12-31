extends RefCounted
## Lo mismo que aggro_suite, en el mundo de verdad: con clon, torreta y dron, dormido por la distancia
## y con el jefe final golpeado desde fuera de su sala.

const DT: float = 1.0 / 60.0

var _tree: SceneTree
var _check: Callable


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	await _in_world()


func _ok(cond: bool, msg: String) -> void:
	_check.call(cond, msg)


func _in_world() -> void:
	GameState.start_new_run(777)
	var world: WorldRoot = (load("res://src/world/world_root.tscn") as PackedScene).instantiate() as WorldRoot
	_tree.root.add_child(world)
	world.load_zone("overworld")
	var player: Player = world.get_player()
	player.set("_invuln_timer", 9999.0)
	var zone: ZoneData = world.get_current_zone()
	for n: Node in _tree.get_nodes_in_group("enemies"):
		n.queue_free()
	await _tree.physics_frame
	FoePaths.prepare(zone)
	# Un sitio a 300-420 px de camino, en línea de visión o no
	var home: Vector2 = player.global_position
	for how: String in ["clon", "torreta", "dron", "dormido"]:
		var want: float = 330.0 if how != "dormido" else 900.0
		var at: Vector2 = _spot(zone, home, want)
		var foe: Enemy = world.spawn_enemy("spore_crawler", at, 8)
		foe.max_hp = 1.0e6
		foe.hp = 1.0e6
		world._sleep_timer = 0.0
		await _tree.process_frame
		await _tree.process_frame
		var helper: Node2D = null
		match how:
			"clon":
				helper = world.spawn_shadow_clone(at + Vector2(10.0, 0.0), 5.0, 6.0)
			"torreta":
				helper = world.spawn_turret(at + Vector2(14.0, 0.0), 5.0, 6.0)
			"dron":
				foe.take_damage(5.0, GameEnums.DamageType.BIZARRE_TECH, false, PlayerPassives.SRC_INDIRECT)
			"dormido":
				_ok(foe.process_mode == Node.PROCESS_MODE_DISABLED and not foe.visible, "A 900 px está dormido")
				foe.take_damage(5.0, 0)
		var path: float = _walk(at, home)
		for i: int in range(150):
			await _tree.physics_frame
		_ok(foe.process_mode != Node.PROCESS_MODE_DISABLED and foe.visible and foe.is_alert() and foe.alert.culprit() == player, "%s: despierto y contra el dueño" % how)
		var gained: float = path - _walk(foe.global_position, home)
		_ok(gained > 50.0, "%s: no se queda quieto, va a por el jugador (%.0f px en 2,5 s)" % [how, gained])
		if helper != null:
			_ok(is_instance_valid(helper) and foe.hp < foe.max_hp - 5.0, "%s: la invocación sigue pegando" % how)
			helper.free()
		foe.free()
		await _tree.physics_frame
	_tree.root.remove_child(world)
	world.queue_free()
	await _tree.process_frame
	await _boss_outside()


func _walk(from: Vector2, to: Vector2) -> float:
	var z: ZoneData = FoePaths.zone_of(_tree)
	var pts: PackedVector2Array = FoePaths._grid.get_point_path(z.world_to_tile(from), z.world_to_tile(to), true)
	var sum: float = 0.0
	for i: int in range(1, pts.size()):
		sum += pts[i].distance_to(pts[i - 1])
	return sum


# Casilla abierta a esa distancia de camino.
func _spot(zone: ZoneData, home: Vector2, want: float) -> Vector2:
	var best := Vector2.INF
	var off: float = INF
	for y: int in range(1, zone.height - 1, 3):
		for x: int in range(1, zone.width - 1, 3):
			var at: Vector2 = zone.tile_to_world(Vector2i(x, y))
			var d: float = absf(at.distance_to(home) - want)
			if d < off and zone.is_walkable(x, y) and zone.is_walkable(x + 1, y) and zone.is_walkable(x - 1, y) and _walk(at, home) < want * 1.6 + 40.0:
				off = d
				best = at
	return best


## Los jefes, golpeados por invocaciones con el jugador tras los muros de su sala: salen.
func _boss_outside() -> void:
	GameState.start_new_run(777)
	var world: WorldRoot = (load("res://src/world/world_root.tscn") as PackedScene).instantiate() as WorldRoot
	_tree.root.add_child(world)
	var player: Player = world.get_player()
	player.set_physics_process(false)
	for row: Dictionary in ZoneRegistry.ZONES:
		if str(row["boss"]) != "":
			world.load_zone(str(row["id"]))
			player.set("_invuln_timer", 9999.0)
			await _tree.physics_frame
			await _besiege(world, player)
	_tree.root.remove_child(world)
	world.queue_free()
	await _tree.process_frame
	GameState.start_new_run(777)


func _besiege(world: WorldRoot, player: Player) -> void:
	var zone: ZoneData = world.get_current_zone()
	var boss: BossEntity = null
	for n: Node in _tree.get_nodes_in_group("boss"):
		if not n.is_queued_for_deletion():
			boss = n as BossEntity
	boss.max_hp = 1.0e7
	boss.hp = 1.0e7
	FoePaths.prepare(zone)
	var best := Vector2.INF
	for y: int in range(1, zone.height - 1):
		for x: int in range(1, zone.width - 1):
			var at: Vector2 = zone.tile_to_world(Vector2i(x, y))
			if zone.is_walkable(x, y) and not zone.boss_room_rect.has_point(Vector2i(x, y)) and at.distance_to(boss.global_position) < 760.0 and not FoePaths.clear(zone, boss.global_position, at, true) and _walk(boss.global_position, at) < 1100.0:
				if best == Vector2.INF or at.distance_to(boss.global_position) < best.distance_to(boss.global_position):
					best = at
	_ok(best != Vector2.INF, "%s: hay un sitio fuera de la sala y sin línea de tiro" % boss.boss_type)
	if best != Vector2.INF:
		player.global_position = best
		var from: float = _walk(boss.global_position, best)
		boss.set_physics_process(false)
		boss.take_damage(10.0, 0, false, PlayerPassives.SRC_INDIRECT)
		var t: float = 0.0
		while t < 60.0 and not (FoePaths.clear(zone, boss.global_position, best, true) and boss.global_position.distance_to(best) < 175.0):
			await _tree.physics_frame
			for i: int in range(12):
				boss._physics_process(DT)
			t += 12.0 * DT
			boss._sore = BossEntity.SORE_TIME
		_ok(boss._activated and t < 60.0, "%s: despierta y rodea hasta tenerlo delante (%.0f px, %.1f s)" % [boss.boss_type, from, t])
