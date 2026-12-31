extends RefCounted
## Escorpión de Vidrio, Reina de Ámbar y Bibliotecario sin Fondo: lo que tienen de propio (muros,
## rebotes, miel, panal, páginas que vuelven). Lo común a todos los jefes está en boss_suite.

const DT: float = 1.0 / 60.0
const LEVEL: int = 18
const BOSSES: Array[String] = ["boss_scorpion", "boss_queen", "boss_librarian"]

var _tree: SceneTree
var _check: Callable
var _world: Node
var _player: Node2D
var _center: Vector2


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	seed(4711)
	tree.root.get_node("GameState").call("start_new_run", 777)
	_world = (load("res://src/world/world_root.tscn") as PackedScene).instantiate()
	tree.root.add_child(_world)
	_player = _world.call("get_player")
	_world.call("load_zone", "dungeon_boss", "default")
	_world.set("_sleep_timer", 1e9)
	await _frames(3)
	var z: ZoneData = _world.call("get_current_zone") as ZoneData
	_center = z.tile_to_world(z.boss_spawn)
	for n: Node in tree.get_nodes_in_group("enemies"):
		n.queue_free()
	_player.set("_invuln_timer", 1e9)
	await _frames(2)

	_sheet()
	await _walls()
	await _light()
	await _glass_shots()
	await _pages()
	_shot_limits()
	await _honey()
	await _comb()
	await _rows()
	await _caps()
	await _trapped()
	await _guests()
	tree.root.remove_child(_world)
	_world.queue_free()
	await tree.process_frame


func _ok(cond: bool, text: String) -> void:
	_check.call(cond, text)


func _frames(n: int) -> void:
	for i: int in range(n):
		await _tree.physics_frame


func _boss(id: String, phase: int = 1) -> BossEntity:
	var b: BossEntity = (load("res://src/entities/boss.tscn") as PackedScene).instantiate() as BossEntity
	b.global_position = _center
	_player.get_parent().add_child(b)
	b.set_physics_process(false)
	b.setup(LEVEL, id)
	b._activate()
	b._wake_timer = 0.0
	b._attack_timer = 99.0
	if phase == 2:
		b._phase2 = true
		b._second_look = true
	return b


func _step(b: BossEntity, seconds: float) -> void:
	for i: int in range(ceili(seconds / DT)):
		b._physics_process(DT)


func _wipe(b: Variant) -> void:
	if is_instance_valid(b):
		(b as BossEntity).free()
	for n: Node in _tree.get_nodes_in_group("enemies") + _tree.get_nodes_in_group("boss_gears"):
		n.queue_free()
	await _frames(30)


func _sheet() -> void:
	for id: String in BOSSES:
		var b: BossEntity = _boss(id)
		_ok(b.patterns().size() == 4 and b.pattern_count() == 3, "%s: tres ataques y uno más en la segunda fase" % id)
		_ok(BossMotion.patterns(id).size() == 4, "%s: un gesto por ataque" % id)
		b.free()


func _walls() -> void:
	var b: BossEntity = _boss("boss_librarian")
	var brain: LateBrain = b._brain as LateBrain
	_player.global_position = _center + Vector2(0, 40)
	_ok(brain.wall("shelf", _center + Vector2(0, 60), 0.0, 100.0, 0.6, 10.0, 2.0, Color.WHITE), "Se anuncia un muro")
	_step(b, 0.5)
	_ok(_tree.get_nodes_in_group("boss_walls").is_empty(), "Durante el aviso aún se puede pasar")
	_step(b, 0.2)
	await _frames(2)
	var up: Array[Node] = _tree.get_nodes_in_group("boss_walls")
	_ok(up.size() == 1, "Al cumplirse el aviso, el muro está en pie")
	var space: PhysicsDirectSpaceState2D = _player.get_world_2d().direct_space_state
	var ray := PhysicsRayQueryParameters2D.create(_center + Vector2(0, 40), _center + Vector2(0, 80), _player.get("collision_mask"))
	_ok(not space.intersect_ray(ray).is_empty(), "El muro corta el paso al jugador")
	_step(b, 2.2)
	await _frames(2)
	_ok(space.intersect_ray(ray).is_empty() and _tree.get_nodes_in_group("boss_walls").is_empty(), "Al acabarse su tiempo deja pasar")
	# Encima de quien juega: sale a un lado, no queda dentro
	_player.global_position = _center + Vector2(4, 60)
	brain.wall("shelf", _center + Vector2(0, 60), 0.0, 100.0, 0.6, 0.0, 2.0, Color.WHITE)
	_step(b, 0.7)
	_ok(absf(_player.global_position.y - _center.y - 60.0) >= 12.0, "Quien estaba debajo queda al lado del muro")
	for i: int in range(12):
		brain.wall("shelf", _center + Vector2(0, -60 + i * 8), 0.0, 60.0, 0.6, 0.0, 2.0, Color.WHITE)
	_ok(brain.walls().size() <= LateBrain.MAX_WALLS, "Nunca más de %d muros" % LateBrain.MAX_WALLS)
	_step(b, 0.7)
	b.take_damage(1e9, 0, false)
	# La muerte trae cámara lenta: el derrumbe tarda más en reloj real
	for i: int in range(300):
		await _frames(1)
		if is_equal_approx(Engine.time_scale, 1.0) and _player.get_parent().get_children().all(func(n: Node) -> bool: return not n is BossWall):
			break
	_ok(_tree.get_nodes_in_group("boss_walls").is_empty() and _player.get_parent().get_children().all(func(n: Node) -> bool: return not n is BossWall), "Al morir el jefe no queda ningún muro")
	await _wipe(b)


## El rayo del Escorpión se refleja en un cristal y el aviso enseña los dos tramos.
func _light() -> void:
	var b: BossEntity = _boss("boss_scorpion")
	var brain: ScorpionBrain = b._brain as ScorpionBrain
	_ok(brain.light_path(_center, Vector2.RIGHT, 120.0, 3).size() == 1, "Sin cristales el rayo va recto")
	brain.wall("glass", _center + Vector2(60, 0), PI * 0.25, 40.0, 0.6, 0.0, 5.0, Color.WHITE)
	var legs: Array = brain.light_path(_center, Vector2.RIGHT, 120.0, 3)
	_ok(legs.size() == 2 and absf(float(legs[0][2]) - 60.0) < 3.0 and absf((legs[1][1] as Vector2).x) < 0.01, "En un cristal a 45 grados dobla en ángulo recto")
	b._layer.warnings.clear()
	brain.wall("glass", _center + Vector2(60, 0), PI * 0.5, 40.0, 0.6, 0.0, 5.0, Color.WHITE)
	brain.wall("glass", _center + Vector2(-60, 0), PI * 0.5, 40.0, 0.6, 0.0, 5.0, Color.WHITE)
	_ok(brain.light_path(_center, Vector2.RIGHT, 5000.0, 3).size() <= 4, "Entre dos espejos el rayo se agota")
	await _wipe(b)


func _glass_shots() -> void:
	var b: BossEntity = _boss("boss_scorpion")
	_player.global_position = _center + Vector2(0, 90)
	(b._brain as LateBrain).wall("glass", _center + Vector2(50, 0), PI * 0.5, 60.0, 0.6, 0.0, 9.0, Color.WHITE)
	_step(b, 0.7)
	_world.call("spawn_boss_shot", "glass", _center, Vector2(120, 0), 5.0, 3.0, 2)
	var s: BossShot = _tree.get_nodes_in_group("boss_gears")[0] as BossShot
	s.set_physics_process(false)
	for i: int in range(40):
		s._physics_process(DT)
	_ok(is_instance_valid(s) and s.vel.x < 0.0 and s.global_position.x < _center.x + 50.0, "La esquirla rebota en el cristal")
	await _wipe(b)


func _pages() -> void:
	_player.global_position = _center + Vector2(0, 90)
	_world.call("spawn_boss_shot", "page", _center, Vector2(150, 0), 5.0, 2.6, 0)
	var s: BossShot = _tree.get_nodes_in_group("boss_gears")[0] as BossShot
	s.set_physics_process(false)
	var far: float = 0.0
	var last: Vector2 = _center
	for i: int in range(155):
		s._physics_process(DT)
		if s.is_queued_for_deletion():
			break
		last = s.global_position
		far = maxf(far, last.distance_to(_center))
	_ok(far > 70.0 and last.distance_to(_center) < 20.0, "La página se aleja (%.0f) y vuelve (%.0f)" % [far, last.distance_to(_center)])
	await _wipe(null)


## Lo que llega por red pasa por aquí: lo raro no crea nada.
func _shot_limits() -> void:
	_world.call("spawn_boss_shot", "otro", _center, Vector2(50, 0), 5.0, 2.0, 0)
	_world.call("spawn_boss_shot", "glass", Vector2(NAN, 0), Vector2(50, 0), 5.0, 2.0, 0)
	_world.call("spawn_boss_shot", "glass", _center, Vector2(INF, 0), 5.0, 2.0, 0)
	_ok(_tree.get_nodes_in_group("boss_gears").is_empty(), "Un disparo desconocido o sin sitio no aparece")
	_world.call("spawn_boss_shot", "glass", _center, Vector2(50, 0), 5.0, 900.0, 900)
	var s: BossShot = _tree.get_nodes_in_group("boss_gears")[0] as BossShot
	_ok(s.life <= 8.0 and s.bounces <= 6, "Duración y rebotes tienen tope")
	s.free()


func _honey() -> void:
	var b: BossEntity = _boss("boss_queen")
	_player.global_position = _center + Vector2(40, 0)
	var normal: float = _player.call("walk_speed")
	(b._brain as QueenBrain)._pool(_player.global_position)
	_step(b, 0.6)
	_ok(is_equal_approx(_player.call("walk_speed"), normal), "El aviso de miel todavía no frena")
	_step(b, 0.4)
	_ok(float(_player.call("walk_speed")) < normal * 0.7, "La miel frena")
	_player.global_position = _center + Vector2(120, 0)
	_step(b, 0.1)
	await _frames(5)
	_ok(is_equal_approx(_player.call("walk_speed"), normal), "Al salir se recupera el paso")
	for i: int in range(20):
		(b._brain as QueenBrain)._pool(_center + Vector2(i * 4 - 40, 20))
	_ok(b._layer.warnings.size() + b._layer.zones.size() <= QueenBrain.MAX_POOLS, "Los charcos tienen tope")
	await _wipe(b)


## En cada tanda hay una celda a salvo a poca distancia y se llega andando sobre miel o sin ella.
func _comb() -> void:
	var b: BossEntity = _boss("boss_queen", 2)
	var brain: QueenBrain = b._brain as QueenBrain
	_player.global_position = _center + Vector2(50, 10)
	brain._comb = _player.global_position
	var worst: float = 0.0
	for k: int in range(12):
		b._layer.warnings.clear()
		brain._cells()
		# Desde cualquier punto del centro del panal, el refugio más cercano
		for i: int in range(24):
			var at: Vector2 = brain._comb + Vector2.from_angle(TAU * float(i) / 24.0) * 26.0
			var near: float = INF
			for a: int in range(16):
				for r: int in range(0, 60, 4):
					var p: Vector2 = at + Vector2.from_angle(TAU * float(a) / 16.0) * float(r)
					if b._layer.warnings.all(func(h: Dictionary) -> bool: return not HazardLayer.contains(h, p)):
						near = minf(near, float(r))
			worst = maxf(worst, near)
	_ok(worst <= 45.0, "Panal: siempre hay refugio cerca (el peor, a %.0f)" % worst)
	await _wipe(b)


func _rows() -> void:
	var b: BossEntity = _boss("boss_librarian", 2)
	var brain: LibrarianBrain = b._brain as LibrarianBrain
	brain._page = _center
	var free: Array[int] = [0, 0]
	for k: int in range(2):
		b._layer.warnings.clear()
		brain._strike()
		for y: int in range(-90, 91):
			if b._layer.warnings.all(func(h: Dictionary) -> bool: return not HazardLayer.contains(h, _center + Vector2(3, y))):
				free[k] += 1
	_ok(free[0] > 60 and free[1] > 60, "Tachones: entre renglones se puede leer (%d y %d de 181)" % [free[0], free[1]])
	await _wipe(b)


func _caps() -> void:
	for spec: Array in [["boss_scorpion", 2], ["boss_queen", 3], ["boss_librarian", 3]]:
		var b: BossEntity = _boss(str(spec[0]), 2)
		var brain: LateBrain = b._brain as LateBrain
		_player.global_position = _center + Vector2(60, 0)
		var most: int = 0
		var walls: int = 0
		for i: int in range(3):
			brain.on_phase_two()
			for p: Array in b.patterns():
				brain.cast(str(p[0]), Vector2.RIGHT, _player.global_position)
			_step(b, 0.3)
			most = maxi(most, brain.helpers_alive())
			walls = maxi(walls, brain.walls().size())
		_ok(most > 0 and most <= int(spec[1]), "%s: llama ayuda sin pasarse (%d de %d)" % [spec[0], most, spec[1]])
		_ok(walls <= LateBrain.MAX_WALLS, "%s: muros con tope (%d)" % [spec[0], walls])
		await _wipe(b)


## Ningún encierro es completo: desde el centro siempre hay salida andando.
func _trapped() -> void:
	for spec: Array in [["boss_scorpion", "burrow"], ["boss_scorpion", "shards"], ["boss_scorpion", "prism"], ["boss_librarian", "shelves"], ["boss_librarian", "archive"]]:
		var b: BossEntity = _boss(str(spec[0]), 2)
		_player.global_position = _center + Vector2(50, 0)
		var out: bool = true
		for turn: int in range(6):
			b._layer.clear()
			b._queued_actions.clear()
			b.global_position = _center
			b._brain.cast(str(spec[1]), Vector2.from_angle(float(turn)), _player.global_position)
			_step(b, 1.9 if spec[1] == "burrow" else 0.2)
			out = out and _escapes((b._brain as LateBrain).walls(), _player.global_position)
		_ok(out, "%s, %s: siempre queda por dónde salir" % [spec[0], spec[1]])
		await _wipe(b)


## Inunda por una rejilla de 4 px sin pisar a menos de 11 de un muro (el cuerpo y su grosor).
func _escapes(walls: Array, from: Vector2) -> bool:
	var open: Array[Vector2i] = [Vector2i.ZERO]
	var seen: Dictionary = {Vector2i.ZERO: true}
	while not open.is_empty():
		var c: Vector2i = open.pop_back()
		if c.length() > 34:
			return true
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var n: Vector2i = c + d
			if seen.has(n):
				continue
			seen[n] = true
			var p: Vector2 = from + Vector2(n) * 4.0
			if walls.all(func(w: Array) -> bool: return Geometry2D.get_closest_point_to_segment(p, w[0], w[1]).distance_to(p) >= 11.0):
				open.append(n)
	return false


## El invitado recibe el peligro como datos: el muro y la miel salen de ahí, sin nada más.
func _guests() -> void:
	var b: BossEntity = _boss("boss_queen")
	b._add_hazard(_center + Vector2(-30, 50), 30.0, 0.3, 0.0, 0, Color.WHITE, {"shape": "line", "dir": 0.0, "len": 60.0, "half": 9.0, "solid": "glass", "linger": 1.0, "tick_damage": 0.0})
	var copy: Dictionary = bytes_to_var(var_to_bytes(b._layer.warnings[0])) as Dictionary
	_ok(copy["solid"] == "glass" and copy["len"] == 60.0, "El peligro viaja entero")
	var other: BossEntity = _boss("boss_queen")
	other._layer.warnings.append(copy)
	_step(other, 0.5)
	_ok(_tree.get_nodes_in_group("boss_walls").size() == 1, "Con esos datos el invitado levanta el mismo muro")
	other.free()
	await _wipe(b)
	_ok(_tree.get_nodes_in_group("boss_walls").is_empty(), "Al irse el jefe, el muro también")
