extends RefCounted
## Un enemigo herido responde siempre: desde lejos, con invocaciones, con daño en el tiempo, dormido,
## con muros o agua por medio y con el jugador oculto. En una sala: net_aggro_suite.

const DT: float = 1.0 / 60.0
const TYPES: Array[String] = ["spore_crawler", "void_acolyte", "coil_drone", "volt_leech", "bone_sentinel", "glass_scarab", "amber_wasp", "ink_tome"]

class Prey:
	extends CharacterBody2D

	var hits: int = 0
	var stealth: bool = false

	func receive_damage(_amount: float, _type: int) -> void:
		hits += 1

	func is_stealthed() -> bool:
		return stealth


## Lo justo de WorldRoot: una zona dibujada a mano, con sus muros sólidos.
class Yard:
	extends Node2D

	var zone: ZoneData = null

	func get_current_zone() -> ZoneData:
		return zone


var _tree: SceneTree
var _check: Callable
var _yard: Yard
var _me: Prey


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	tree.root.get_node("GameState").call("start_new_run", 777)
	await _every_kind()
	await _over_time()
	await _pack()
	await _hidden()
	await _walls()
	await _water()
	await _sight()
	_boss_wakes()
	_yard.free()
	await tree.process_frame


func _ok(cond: bool, msg: String) -> void:
	_check.call(cond, msg)


# Patio de 60x40 casillas; cada bloque es [rectángulo, tipo de casilla].
func _build(blocks: Array[Array] = []) -> void:
	if _yard != null:
		_yard.free()
	_yard = Yard.new()
	_yard.zone = ZoneData.new()
	_yard.zone.init_buffers(60, 40, ZoneData.TileType.FLOOR)
	_yard.add_to_group("world_root")
	_tree.root.add_child(_yard)
	for b: Array in blocks:
		var r: Rect2i = b[0]
		for y: int in range(r.position.y, r.end.y):
			for x: int in range(r.position.x, r.end.x):
				_yard.zone.set_tile(x, y, b[1])
		var body := StaticBody2D.new()
		var shape := CollisionShape2D.new()
		var rect := RectangleShape2D.new()
		rect.size = Vector2(r.size) * 16.0
		shape.shape = rect
		body.add_child(shape)
		body.position = (Vector2(r.position) + Vector2(r.size) * 0.5) * 16.0
		_yard.add_child(body)
	_me = Prey.new()
	_me.add_to_group("player")
	_yard.add_child(_me)
	await _tree.physics_frame
	await _tree.physics_frame


func _foe(type: String, at: Vector2, champion: bool = false) -> Enemy:
	var e: Enemy = (load("res://src/entities/enemy.tscn") as PackedScene).instantiate() as Enemy
	e.setup(type, 8, champion)
	e.position = at
	_yard.add_child(e)
	e.set_physics_process(false)
	e._spawn_timer = 0.0
	e._attack_timer = 0.0
	e.max_hp = 1.0e6
	e.hp = 1.0e6
	return e


# Avanza el reloj a mano, cediendo un fotograma de vez en cuando (los caminos van a uno por fotograma).
func _run(foes: Array[Enemy], seconds: float, until: Callable = Callable(), each: Callable = Callable()) -> float:
	var t: float = 0.0
	var i: int = 0
	while t < seconds and not (until.is_valid() and until.call()):
		if i % 30 == 0:
			await _tree.physics_frame
			if each.is_valid():
				each.call()
		for e: Enemy in foes:
			e._physics_process(DT)
		t += DT
		i += 1
	return t


func _attacking(e: Enemy) -> bool:
	return e._windup_timer > 0.0 or e._state == "wind" or (e.enemy_type == "spore_crawler" and _me.hits > 0)


func _every_kind() -> void:
	await _build()
	for type: String in TYPES:
		var e: Enemy = _foe(type, Vector2(200.0, 300.0))
		_me.global_position = Vector2(545.0, 300.0)
		_me.hits = 0
		await _run([e], 1.0)
		_ok(e.global_position.distance_to(Vector2(200.0, 300.0)) < 1.0 and not _attacking(e), "%s: sin herir y a 345 px, tranquilo" % type)
		e.take_damage(5.0, 0)
		_ok(e.is_alert() and e.alert.notice > 0.0, "%s: herido desde fuera de su radio, se pone en guardia y lo avisa" % type)
		e._knockback = Vector2.ZERO
		var took: float = await _run([e], 12.0, func() -> bool: return _attacking(e), func() -> void: e.alert.left = FoeAlert.TIME)
		var dist: float = e.global_position.distance_to(_me.global_position)
		_ok(took < 10.0 and dist <= float(FoeAlert.REACH[type]) + 12.0, "%s: llega y ataca (%.1f s, a %.0f px)" % [type, took, dist])
		e.free()
		# Un solo golpe y no lo vuelven a tocar: se le pasa
		e = _foe(type, Vector2(200.0, 300.0))
		_me.global_position = Vector2(545.0, 300.0)
		e.take_damage(5.0, 0)
		var life: float = e.hp
		for i: int in range(6):
			_me.global_position.x = 940.0
			await _run([e], 2.0)
		_ok(not e.is_alert() and e.hp == life, "%s: sin más daño y lejos, se calma y no se cura" % type)
		var at: Vector2 = e.global_position
		_me.global_position = Vector2(at.x - 400.0, 300.0)
		await _run([e], 1.0)
		_ok(e.global_position.distance_to(at) < 3.0, "%s: en calma se queda quieto" % type)
		e.free()
	# El guardián
	var g: Enemy = _foe("spore_crawler", Vector2(200.0, 300.0), true)
	g.make_guardian({"name": "Prueba", "type": "spore_crawler", "move": "mortar"})
	_me.global_position = Vector2(545.0, 300.0)
	g._move_rest = 0.0
	g.take_damage(5.0, 0)
	await _run([g], 0.3)
	_ok(g._layer == null or g._layer.warnings.is_empty(), "El guardián no lanza lo suyo a 345 px")
	await _run([g], 8.0, func() -> bool: return g._layer != null and g._layer.warnings.size() == 3)
	var far: float = g.global_position.distance_to(_me.global_position)
	_ok(g._layer != null and g._layer.warnings.size() == 3 and far > 100.0, "Pero se acerca y lo lanza (a %.0f px)" % far)
	g.free()
	var blind: Enemy = _foe("spore_crawler", Vector2(200.0, 300.0))
	blind._aggro_range = 0.0
	blind.take_damage(5.0, 0)
	_ok(not blind.is_alert(), "Con el radio a cero no responde (muñecos y pruebas)")
	blind.free()


func _over_time() -> void:
	await _build()
	_me.global_position = Vector2(545.0, 300.0)
	var e: Enemy = _foe("bone_sentinel", Vector2(200.0, 300.0))
	e.status.apply_dot("poison", 4.0, 3.0, 0)
	await _run([e], 0.7)
	_ok(e.is_alert() and e.hp < e.max_hp, "El daño en el tiempo también lo provoca")
	await _run([e], 2.0)
	_ok(e.alert.left > FoeAlert.TIME - 1.0, "Y cada pulso renueva la guardia")
	_ok(e.global_position.x > 230.0, "Envenenado, va hacia él (%.0f)" % e.global_position.x)
	e.free()


func _pack() -> void:
	await _build([[Rect2i(12, 20, 3, 1), ZoneData.TileType.WALL]])
	_me.global_position = Vector2(560.0, 300.0)
	var hit: Enemy = _foe("void_acolyte", Vector2(200.0, 300.0))
	var friend: Enemy = _foe("spore_crawler", Vector2(130.0, 300.0))
	var third: Enemy = _foe("spore_crawler", Vector2(60.0, 300.0))
	var walled: Enemy = _foe("spore_crawler", Vector2(216.0, 350.0))
	hit.take_damage(5.0, 0)
	_ok(friend.is_alert() and friend.alert.culprit() == _me, "El compañero cercano se suma contra el mismo")
	_ok(friend.alert.notice <= 0.0, "Solo avisa el herido")
	_ok(not third.is_alert(), "El de más allá, no: no hay cadena")
	_ok(not walled.is_alert(), "Tras un muro no se entera")
	friend.take_damage(5.0, 0)
	_ok(not third.is_alert(), "Ni aunque hieran después al avisado")
	await _run([friend], 1.0)
	_ok(friend.global_position.x > 150.0, "El avisado también va")
	for e: Enemy in [hit, friend, third, walled]:
		e.free()
	# Caer de un golpe también se nota
	hit = _foe("void_acolyte", Vector2(200.0, 300.0))
	friend = _foe("spore_crawler", Vector2(130.0, 300.0))
	hit.take_damage(1.0e9, 0)
	_ok(friend.is_alert(), "Matar a uno de un golpe alerta a su compañero")
	friend.free()
	await _tree.process_frame


func _hidden() -> void:
	await _build()
	for type: String in ["spore_crawler", "glass_scarab"]:
		var e: Enemy = _foe(type, Vector2(200.0, 300.0))
		_me.stealth = false
		_me.global_position = Vector2(400.0, 300.0)
		e.take_damage(5.0, 0)
		e._knockback = Vector2.ZERO
		_me.stealth = true
		_me.global_position = Vector2(200.0, 560.0)
		await _run([e], 5.0)
		_ok(e.global_position.distance_to(Vector2(400.0, 300.0)) < 20.0 and _me.hits == 0, "%s: contra un oculto va a donde lo vio (%s)" % [type, e.global_position.round()])
		_me.global_position = e.global_position + Vector2(10.0, 0.0)
		await _run([e], 0.5)
		_ok(not _attacking(e), "%s: y aunque pase a su lado no lo ve" % type)
		e.free()
	_me.stealth = false


func _walls() -> void:
	# Muro alto con el paso arriba del todo
	await _build([[Rect2i(24, 8, 2, 32), ZoneData.TileType.WALL]])
	for type: String in TYPES:
		var e: Enemy = _foe(type, Vector2(300.0, 260.0))
		_me.global_position = Vector2(520.0, 260.0)
		_me.hits = 0
		e.take_damage(5.0, 0)
		var took: float = await _run([e], 16.0, func() -> bool: return _attacking(e), func() -> void: e.alert.left = FoeAlert.TIME)
		_ok(took < 15.0 and FoePaths.clear(_yard.zone, e.global_position, _me.global_position, true), "%s: rodea el muro y ataca (%.1f s)" % [type, took])
		e.free()
	var crowd: Array[Enemy] = []
	for i: int in range(140):
		crowd.append(_foe("spore_crawler", Vector2(40.0 + float(i % 14) * 20.0, 160.0 + float(i / 14) * 40.0)))
	for e: Enemy in crowd:
		e.provoke(1)
	var t0: int = Time.get_ticks_usec()
	for i: int in range(60):
		await _tree.physics_frame
		if i == 0:
			t0 = Time.get_ticks_usec()
		for e: Enemy in crowd:
			e._physics_process(DT)
	_ok(crowd.filter(func(e: Enemy) -> bool: return not e.alert._path.arrived()).size() > 30, "140 en guardia se reparten los caminos (%.1f s)" % (float(Time.get_ticks_usec() - t0) / 1.0e6))
	t0 = Time.get_ticks_usec()
	for e: Enemy in crowd:
		e.alert.steer(e, DT, _me, e.global_position.distance_to(_me.global_position))
	var cost: float = float(Time.get_ticks_usec() - t0) / 1000.0
	print("   140 en guardia tras un muro: %.2f ms por fotograma" % cost)
	_ok(cost < 8.0, "Pensar por dónde ir es barato (%.2f ms)" % cost)
	for e: Enemy in crowd:
		e.free()


func _water() -> void:
	# Foso de lado a lado: se dispara por encima, pero no se cruza. Hay un muro donde cubrirse.
	await _build([[Rect2i(26, 0, 4, 40), ZoneData.TileType.GAP], [Rect2i(18, 14, 1, 4), ZoneData.TileType.WALL]])
	var e: Enemy = _foe("spore_crawler", Vector2(380.0, 260.0))
	_me.global_position = Vector2(560.0, 260.0)
	var exposed: Array[float] = [0.0]
	var hurt: Callable = func() -> void:
		if FoePaths.clear(_yard.zone, _me.global_position, e.global_position, true):
			exposed[0] += 30.0 * DT
			e.provoke(1)
	await _run([e], 9.0, Callable(), hurt)
	_ok(exposed[0] < 7.5, "Sin poder cruzar, no se queda de blanco: a tiro %.1f s de 9" % exposed[0])
	_ok(e.global_position.x < 416.0, "Y no cruza el foso")
	e.free()
	e = _foe("void_acolyte", Vector2(200.0, 260.0))
	_me.global_position.x = 545.0
	e.take_damage(5.0, 0)
	var took: float = await _run([e], 12.0, func() -> bool: return _attacking(e), func() -> void: e.provoke(1))
	_ok(took < 11.0, "El que dispara lo hace por encima del agua (%.1f s)" % took)
	e.free()


func _sight() -> void:
	await _build([[Rect2i(30, 0, 1, 14), ZoneData.TileType.WALL]])
	var e: Enemy = _foe("spore_crawler", Vector2(300.0, 400.0))
	_me.global_position = Vector2(475.0, 400.0)
	await _run([e], 1.0)
	_ok(e.global_position.x > 320.0 and not e.is_alert(), "A 175 px y a la vista, va a por él")
	e.free()
	e = _foe("spore_crawler", Vector2(400.0, 100.0))
	_me.global_position = Vector2(575.0, 100.0)
	await _run([e], 1.0)
	_ok(e.global_position.distance_to(Vector2(400.0, 100.0)) < 1.0, "Con un muro por medio, no lo ve")
	e.free()


func _boss_wakes() -> void:
	for how: String in ["golpe", "veneno", "invitado"]:
		var b: BossEntity = (load("res://src/entities/boss.tscn") as PackedScene).instantiate() as BossEntity
		b.setup(8, "boss_archon")
		b.position = Vector2(100.0, 100.0)
		_yard.add_child(b)
		b.set_physics_process(false)
		_ok(not b._activated, "Jefe dormido")
		match how:
			"golpe":
				b.take_damage(10.0, 0)
			"veneno":
				b.take_dot_damage(10.0, 0, Color.WHITE)
			"invitado":
				b.net_take_hit(10.0, 0, false, false, 7)
		_ok(b._activated, "Un jefe lejano despierta con %s" % how)
		b.free()
