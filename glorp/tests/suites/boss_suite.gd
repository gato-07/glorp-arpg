extends RefCounted
## Jefes y enemigos con aviso: cada patrón se ejecuta en ambas fases, el daño solo cae dentro de lo
## avisado y en su instante, y al morir no queda nada en el campo.
##
## El jefe se avanza a mano (paso fijo de 1/60) contra un muñeco que anota los golpes: así se
## comprueba cada paso sin esperar en tiempo real.

const BOSSES: Array[String] = ["boss_matriarch", "boss_colossus", "boss_seraph", "boss_eel", "boss_bonewright", "boss_archon",
	"boss_scorpion", "boss_queen", "boss_librarian"]
const DT: float = 1.0 / 60.0
const LEVEL: int = 4

var _tree: SceneTree
var _check: Callable
var _world: Node
var _player: Node2D
var _dummy: Dummy
var _center: Vector2


## Jugador de prueba: anota cada golpe recibido.
class Dummy extends Node2D:
	var hits: Array[Dictionary] = []
	var stealth: bool = false

	func receive_damage(amount: float, damage_type: int) -> void:
		hits.append({"amount": amount, "type": damage_type})

	func is_stealthed() -> bool:
		return stealth


func run(tree: SceneTree, check: Callable) -> void:
	_tree = tree
	_check = check
	seed(20260)
	tree.root.get_node("GameState").call("start_new_run", 777)
	_world = (load("res://src/world/world_root.tscn") as PackedScene).instantiate()
	tree.root.add_child(_world)
	_player = _world.call("get_player")
	_world.call("load_zone", "dungeon_boss", "default")
	# El jugador real queda lejos: sin esto el mundo dormiría a los enemigos de prueba
	_world.set("_sleep_timer", 1e9)
	await _frames(3)
	var z: ZoneData = _zone()
	_center = z.tile_to_world(z.boss_spawn)
	for n: Node in tree.get_nodes_in_group("enemies"):
		n.queue_free()
	_player.set("_invuln_timer", 1e9)
	_player.set_physics_process(false)
	_player.remove_from_group("player")
	_dummy = Dummy.new()
	_dummy.add_to_group("player")
	_world.add_child(_dummy)
	await _frames(2)

	_catalog()
	_shapes()
	for id: String in BOSSES:
		await _patterns(id)
	_safe_ground()
	await _deaths()
	await _phase_and_stagger()
	await _dormant()
	await _gears()
	await _sentinel_cap()
	await _leech()
	await _sentinel()

	_dummy.remove_from_group("player")
	_player.add_to_group("player")
	await _live()
	tree.root.remove_child(_world)
	_world.queue_free()
	await tree.process_frame


func _ok(cond: bool, text: String) -> void:
	_check.call(cond, text)


func _frames(n: int) -> void:
	for i: int in range(n):
		await _tree.physics_frame


func _zone() -> ZoneData:
	return _world.call("get_current_zone") as ZoneData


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


func _enemy(type: String, at: Vector2) -> Enemy:
	var e: Enemy = _world.call("spawn_enemy", type, at, LEVEL, false) as Enemy
	e.set_physics_process(false)
	return e


func _wipe() -> void:
	for n: Node in _tree.get_nodes_in_group("enemies") + _tree.get_nodes_in_group("boss_gears"):
		n.queue_free()
	for n: Node in _world.call("get_effects_layer").get_children():
		if n is Projectile:
			n.queue_free()
	_dummy.hits.clear()
	await _frames(2)


func _walkable(at: Vector2) -> bool:
	var z: ZoneData = _zone()
	var t: Vector2i = z.world_to_tile(at)
	return z.is_walkable(t.x, t.y)


func _catalog() -> void:
	var prev_hp: float = 0.0
	var prev_xp: int = 0
	var rising: bool = true
	for id: String in BOSSES:
		var b: BossEntity = _boss(id)
		rising = rising and b.max_hp > prev_hp and b.xp_reward > prev_xp
		prev_hp = b.max_hp
		prev_xp = b.xp_reward
		var known: Array[String] = BossMotion.patterns(id)
		var own: bool = known.size() == b.patterns().size()
		for p: Array in b.patterns():
			own = own and known.has(str(p[0])) and float(p[1]) >= 0.30
		_ok(own, "%s: una animación propia y un aviso por ataque" % id)
		_ok(b.boss_name != "" and b.boss_subtitle != "", "%s: nombre y subtítulo" % id)
		b.free()
	_ok(rising, "Vida y experiencia crecen de la matriarca al bibliotecario")


func _shapes() -> void:
	var o := Vector2(10, 10)
	var cone: Dictionary = {"pos": o, "radius": 50.0, "shape": "cone", "dir": PI, "spread": 0.5}
	_ok(HazardLayer.contains(cone, o + Vector2(-40, 5)) and not HazardLayer.contains(cone, o + Vector2(40, 0)) and not HazardLayer.contains(cone, o + Vector2(-51, 0)), "Cono: dentro y fuera")
	var ring: Dictionary = {"pos": o, "radius": 72.0, "inner": 36.0, "shape": "ring"}
	_ok(HazardLayer.contains(ring, o + Vector2(50, 0)) and not HazardLayer.contains(ring, o + Vector2(20, 0)), "Aro: el centro es seguro")
	var line: Dictionary = {"pos": o, "radius": 20.0, "shape": "line", "dir": PI * 0.5, "len": 40.0, "half": 9.0}
	_ok(HazardLayer.contains(line, o + Vector2(8, 30)) and not HazardLayer.contains(line, o + Vector2(10, 30)) and not HazardLayer.contains(line, o + Vector2(0, -2)), "Tramo: ancho y largo")
	var hands: Dictionary = {"pos": o, "radius": 108.0, "shape": "hands", "dir": 0.0, "half": 6.0, "arms": [[Vector2(12, 46), Vector2(74, 108)], [Vector2(12, 76)]]}
	_ok(HazardLayer.contains(hands, o + Vector2(30, 0)) and not HazardLayer.contains(hands, o + Vector2(60, 0)) and HazardLayer.contains(hands, o + Vector2(-60, 0)) and not HazardLayer.contains(hands, o + Vector2(-90, 0)), "Agujas: el hueco y la punta corta se pueden pisar")


## Avanza el jefe un paso y contrasta los golpes con lo que había en el suelo.
## Devuelve "" si todo cuadra o la descripción del fallo.
func _audited_step(b: BossEntity) -> String:
	var expected: Array[float] = []
	var allowed: Array[float] = []
	var who: Vector2 = _dummy.global_position
	for h: Dictionary in b._layer.warnings:
		if float(h["elapsed"]) + DT >= float(h["duration"]) and HazardLayer.contains(h, who):
			expected.append(float(h["damage"]))
	for z: Dictionary in b._layer.zones:
		var next: Dictionary = z.duplicate()
		next["dir"] = float(z.get("dir", 0.0)) + float(z.get("spin", 0.0)) * DT
		if HazardLayer.contains(next, who):
			allowed.append(float(z["tick_damage"]))
	var lunging: bool = b._lunge_timer > 0.0
	_dummy.hits.clear()
	b._physics_process(DT)
	for h: Dictionary in _dummy.hits:
		var amount: float = float(h["amount"])
		if expected.has(amount):
			expected.erase(amount)
		elif lunging and is_equal_approx(amount, b._lunge_damage) and b.global_position.distance_to(who) <= 28.5:
			continue
		elif not allowed.has(amount):
			return "golpe de %.1f sin aviso" % amount
	return "" if expected.is_empty() else "%d avisos estallan encima sin herir" % expected.size()


func _patterns(id: String) -> void:
	for phase: int in [1, 2]:
		var probe: BossEntity = _boss(id, phase)
		var names: Array = probe.patterns().slice(0, probe.pattern_count())
		probe.free()
		for i: int in range(names.size()):
			var trouble: String = ""
			var warned: int = 0
			var hits: int = 0
			var shots: int = 0
			var shown: bool = false
			var shortest: float = INF
			for spot: Vector2 in [Vector2(74, 30), Vector2(-34, 8), Vector2(20, -125), Vector2(60, 4), Vector2(55, 0)]:
				var b: BossEntity = _boss(id, phase)
				b.global_position = _center
				b._attack_index = i
				b._attack_timer = 0.0
				var seen: Dictionary = {}
				var quiet: int = 0
				for step: int in range(900):
					# El último recorrido entra y sale de las zonas en círculo
					_dummy.global_position = _center + (spot if spot.y != 0.0 else spot.rotated(float(step) * DT * 1.7))
					trouble = _audited_step(b)
					hits += _dummy.hits.size()
					if step == 0:
						b._attack_timer = 99.0
					for h: Dictionary in b._layer.warnings:
						if not seen.has(h["seed"]):
							seen[h["seed"]] = true
							# Un muro cierra el paso al lado del jugador: no tiene por qué acertarle
							warned += 0 if h.has("solid") else 1
							shortest = minf(shortest, float(h["duration"]))
					shown = shown or b._gesture == str(names[i][0])
					if trouble != "":
						break
					var idle: bool = b._windup_timer <= 0.0 and b._hold_timer <= 0.0 and not b._airborne() and b._layer.warnings.is_empty() and b._layer.zones.is_empty() and b._queued_actions.is_empty()
					quiet = quiet + 1 if idle else 0
					if quiet > 20:
						break
				if trouble == "" and quiet <= 20:
					trouble = "no termina"
				if trouble == "" and not _walkable(b.global_position):
					trouble = "acaba en un muro"
				for n: Node in _world.call("get_effects_layer").get_children():
					if (n is Projectile and not (n as Projectile).is_from_player()) or n is BoneGear:
						shots += 1
						n.free()
				b.free()
				if trouble != "":
					break
			var label: String = "%s fase %d, %s" % [id, phase, names[i][0]]
			_ok(trouble == "", "%s: el daño cae donde y cuando avisa %s" % [label, trouble])
			_ok(shown and (warned > 0 or shots > 0) and (warned == 0 or hits > 0), "%s: ataca de verdad (%d avisos, %d golpes, %d disparos)" % [label, warned, hits, shots])
			_ok(shortest >= 0.6, "%s: da tiempo a salir (%.2f s)" % [label, shortest])
			await _wipe()


func _safe_ground() -> void:
	var b: BossEntity = _boss("boss_eel")
	var z: ZoneData = _zone()
	var room: Rect2i = z.boss_room_rect
	var good: bool = room.has_area()
	for i: int in range(400):
		var want: Vector2 = Vector2(randf_range(-80.0, float(z.width) * 16.0 + 80.0), randf_range(-80.0, float(z.height) * 16.0 + 80.0))
		var at: Vector2 = b.safe_spot(want)
		good = good and room.has_point(z.world_to_tile(at)) and _walkable(at)
	_ok(good, "El destino de un salto o zambullida es siempre suelo de la sala")
	b.free()
	# Con el jugador fuera de la sala, tampoco sale nadie
	for spec: Array in [["boss_eel", 0], ["boss_colossus", 1], ["boss_seraph", 2]]:
		b = _boss(str(spec[0]), 2)
		_dummy.global_position = z.tile_to_world(Vector2i(room.position.x - 6, room.get_center().y))
		b._attack_index = int(spec[1])
		b._attack_timer = 0.0
		var inside: bool = true
		for step: int in range(420):
			b._physics_process(DT)
			if step == 0:
				b._attack_timer = 99.0
				b.root_for(99.0)
			inside = inside and room.has_point(z.world_to_tile(b.global_position))
		_ok(inside and _walkable(b.global_position), "%s no sale de su sala persiguiendo" % spec[0])
		b.free()


func _deaths() -> void:
	for id: String in BOSSES:
		var b: BossEntity = _boss(id, 2)
		_dummy.global_position = _center + Vector2(40, 10)
		b.summon("spore_crawler", Vector2(30, 0))
		b.summon("bone_sentinel", Vector2(-30, 0))
		var clean: bool = true
		for i: int in range(b.pattern_count()):
			b._attack_index = i
			b._attack_timer = 0.0
			for step: int in range(50):
				b._physics_process(DT)
		b._brain._pool(_center, 30.0, 0.0, 3.0) if id == "boss_eel" else b._add_hazard(_center, 60.0, 0.4, 10.0, 0, Color.WHITE)
		b._spawn_proj(Vector2.RIGHT, 100.0, 5.0, 0, "proj_void")
		if id == "boss_bonewright":
			b.spawn_gear(Vector2.RIGHT, 120.0, 5.0)
		var layer: HazardLayer = b._layer
		b.take_damage(1e9, 0, false)
		clean = layer.warnings.is_empty() and layer.zones.is_empty()
		await _frames(2)
		_dummy.hits.clear()
		clean = clean and not is_instance_valid(b) and _tree.get_nodes_in_group("enemies").is_empty() and _tree.get_nodes_in_group("boss_gears").is_empty()
		for n: Node in _world.call("get_effects_layer").get_children():
			clean = clean and not (n is Projectile and not n.is_queued_for_deletion())
		await _frames(45)
		_ok(clean and _dummy.hits.is_empty(), "%s: al morir desaparecen avisos, zonas, disparos y esbirros" % id)
	# La muerte trae cámara lenta: se espera a que acabe, con tope
	var ghosts: Array = _world.get_node("DeathFx").get("_ghosts") as Array
	for i: int in range(400):
		if ghosts.is_empty() and is_equal_approx(Engine.time_scale, 1.0):
			break
		await _frames(1)
	_ok(ghosts.is_empty() and is_equal_approx(Engine.time_scale, 1.0), "Los cuerpos acaban de deshacerse")


func _phase_and_stagger() -> void:
	for id: String in BOSSES:
		var b: BossEntity = _boss(id)
		_dummy.global_position = _center + Vector2(90, 0)
		# La dificultad de zona sube la vida después de setup()
		b.max_hp *= 5.0
		b.hp = b.max_hp
		b.take_damage(b.max_hp * 0.45, 0)
		var early: bool = b._phase2
		var old: Texture2D = b._frames("idle")[0]
		b.take_damage(b.max_hp * 0.10, 0)
		var steps: int = 0
		while (b._phase_queued or b._phase_timer > 0.0) and steps < 200:
			b._physics_process(DT)
			steps += 1
		_ok(not early and b._phase2 and b._second_look and steps >= 60 and steps < 100, "%s: segunda fase a media vida real (%d pasos)" % [id, steps])
		_ok(b._frames("idle")[0] != old and (b._frames("idle")[0] as Texture2D).get_image().get_data() != old.get_image().get_data(), "%s: cambia de aspecto" % id)
		b._physics_process(DT * 4.0)
		_ok(b._gesture == str(b.patterns()[int(BossCatalog.DATA[id]["opener"])][0]), "%s: estrena la fase con su ataque nuevo" % id)
		b.free()
		await _wipe()
	var s: BossEntity = _boss("boss_matriarch")
	s.take_damage(s.max_hp * 0.12, 0)
	_ok(s._stagger_timer > 0.0, "Un golpe fuerte lo tambalea")
	for i: int in range(60):
		s._physics_process(DT)
	s.take_damage(s.max_hp * 0.12, 0)
	_ok(s._stagger_timer <= 0.0, "No se le puede encadenar")
	s._stagger_wait = 0.0
	s._poise = 0.0
	s._attack_index = 1
	s._attack_timer = 0.0
	s._physics_process(DT)
	s.take_damage(s.max_hp * 0.12, 0)
	_ok(s._stagger_timer <= 0.0 and s._windup_timer > 0.0, "Un ataque ya anunciado no se corta")
	s.free()
	# Morir a mitad de la transición, o de un golpe desde dormido, no rompe nada
	for hp_cut: float in [0.6, 1.0]:
		var k: BossEntity = _boss("boss_bonewright")
		k.take_damage(k.max_hp * hp_cut, 0)
		k._physics_process(DT)
		k.take_damage(k.max_hp, 0)
		_ok(k.is_queued_for_deletion(), "Muere aunque esté cambiando de fase")
	await _wipe()


func _dormant() -> void:
	# El arte se dibuja en otro hilo: a los pocos segundos está todo listo antes de pelear
	var w: BossEntity = _boss("boss_seraph")
	w._activated = false
	_dummy.global_position = _center + Vector2(3000, 0)
	for i: int in range(900):
		if w._art_pending.is_empty():
			break
		w._preload_step()
		await _frames(1)
	var ready_all: bool = w._art_pending.is_empty()
	for anim: String in BossMotion.all_anims("boss_seraph"):
		ready_all = ready_all and w._anims.has(anim)
	_ok(ready_all, "Todo el arte del jefe se precarga sin pedirlo")
	w.free()
	# Dormir a mitad de una zambullida y despertar: el aviso retoma donde estaba
	_dummy.global_position = _center + Vector2(60, 0)
	var b: BossEntity = _boss("boss_eel")
	b._attack_timer = 0.0
	while b._layer.warnings.is_empty():
		b._physics_process(DT)
	b._attack_timer = 99.0
	var h: Dictionary = b._layer.warnings[0]
	var at: float = float(h["elapsed"])
	await _frames(20)
	_ok(float(h["elapsed"]) == at and b._busy and not b._layer.warnings.is_empty(), "Jefe dormido: el aviso no avanza solo")
	_dummy.hits.clear()
	b.set_physics_process(true)
	await _frames(100)
	b.set_physics_process(false)
	_ok(_dummy.hits.size() >= 1 and not b._busy, "Al despertar termina el ataque")
	b.free()
	await _wipe()


func _gears() -> void:
	var z: ZoneData = _zone()
	var b: BossEntity = _boss("boss_bonewright")
	_dummy.global_position = _center + Vector2(4000, 0)
	var inside: bool = true
	var bounced: int = 0
	for i: int in range(12):
		b.spawn_gear(Vector2.from_angle(TAU * float(i) / 12.0 + 0.1), 142.0, 10.0)
	for g: Node in _tree.get_nodes_in_group("boss_gears"):
		var gear: BoneGear = g as BoneGear
		gear.set_physics_process(false)
		for step: int in range(300):
			if gear.is_queued_for_deletion():
				break
			gear._physics_process(DT)
			inside = inside and _walkable(gear.global_position)
		bounced += 1 if gear.bounces < 3 else 0
		_ok(gear.is_queued_for_deletion(), "El engranaje se acaba")
	_ok(inside and bounced >= 6, "Los engranajes rebotan sin atravesar muros (%d)" % bounced)
	_ok(z != null, "Zona disponible")
	b.free()
	await _wipe()


func _sentinel_cap() -> void:
	for phase: int in [1, 2]:
		var b: BossEntity = _boss("boss_bonewright", phase)
		_dummy.global_position = _center + Vector2(80, 0)
		var top: int = 0
		for round_i: int in range(4):
			b._attack_index = 2
			b._attack_timer = 0.0
			for step: int in range(150):
				b._physics_process(DT)
				top = maxi(top, _tree.get_nodes_in_group("enemies").filter(func(n: Node) -> bool: return n is Enemy and not n.is_queued_for_deletion()).size())
				if step == 0:
					b._attack_timer = 99.0
		_ok(top == phase + 1, "Relojero fase %d: %d centinelas como mucho" % [phase, top])
		b.free()
		await _wipe()


func _leech() -> void:
	_dummy.global_position = _center + Vector2(50, 0)
	var e: Enemy = _enemy("volt_leech", _center)
	e._attack_timer = 0.0
	_ok(e._state == "swim" and not e._frames("swim").is_empty(), "La sanguijuela acecha sumergida")
	e._physics_process(DT)
	_ok(e._state == "wind" and e._layer.warnings.size() == 1, "Avisa antes de saltar")
	var aim: Vector2 = e._layer.warnings[0]["pos"]
	var steps: int = 0
	while e._layer.warnings.size() > 0 and steps < 200:
		e._physics_process(DT)
		steps += 1
	_ok(_dummy.hits.size() == 1 and is_equal_approx(float(_dummy.hits[0]["amount"]), e.attack_damage) and steps >= 48, "Descarga al caer, con %.2f s de aviso" % (float(steps) * DT))
	for i: int in range(3):
		e._physics_process(DT)
	_ok(e._state == "flop" and e.global_position.distance_to(aim) < 1.0, "Cae donde avisó y queda varada")
	for i: int in range(70):
		e._physics_process(DT)
	_ok(e._state == "swim", "Vuelve a sumergirse")
	# Esquivable
	_dummy.hits.clear()
	e._attack_timer = 0.0
	e._physics_process(DT)
	_dummy.global_position += Vector2(0, 60)
	for i: int in range(80):
		e._physics_process(DT)
	_ok(_dummy.hits.is_empty(), "Si te apartas no hiere")
	# Congelada a medio aviso no estalla; al descongelar, sí
	e.global_position = _center
	_dummy.global_position = _center + Vector2(50, 0)
	e._enter("swim", 0.0)
	e._attack_timer = 0.0
	e._physics_process(DT)
	e.status.apply_freeze(0.8)
	var before: float = float(e._layer.warnings[0]["elapsed"])
	for i: int in range(30):
		e._physics_process(DT)
	_ok(float(e._layer.warnings[0]["elapsed"]) == before and _dummy.hits.is_empty(), "Congelada, el aviso se detiene")
	for i: int in range(90):
		e._physics_process(DT)
	_ok(_dummy.hits.size() == 1, "Al descongelarse termina el salto")
	await _pushes(e)
	# Sin línea limpia no salta a través del muro
	e.queue_free()
	await _wipe()


func _sentinel() -> void:
	_dummy.global_position = _center + Vector2(30, 0)
	var e: Enemy = _enemy("bone_sentinel", _center)
	e.max_hp = 1e6
	e.hp = 1e6
	e._attack_timer = 99.0
	e._guard_dir = Vector2.RIGHT
	var front: float = e.take_damage(100.0, 0)
	_dummy.global_position = _center + Vector2(-30, 0)
	var back: float = e.take_damage(100.0, 0)
	_ok(is_equal_approx(front, 25.0) and is_equal_approx(back, 100.0), "El escudo frena de frente y no por la espalda")
	_dummy.global_position = _center + Vector2(30, 0)
	_ok(is_equal_approx(e.take_damage(100.0, 0, false, PlayerPassives.SRC_DIRECT + 1), 100.0), "Trampas, invocaciones y estados pasan el escudo")
	var hp_before: float = e.hp
	e.take_dot_damage(40.0, 0, Color.WHITE)
	_ok(is_equal_approx(hp_before - e.hp, 40.0), "El daño en el tiempo no se reduce")
	e.global_position = _center
	e._knockback = Vector2.ZERO
	e._attack_timer = 0.0
	e._physics_process(DT)
	_ok(e._state == "wind" and e._layer.warnings.size() == 1, "Avisa el mazazo")
	_dummy.hits.clear()
	while e._layer.warnings.size() > 0:
		e._physics_process(DT)
	_ok(_dummy.hits.size() == 1 and is_equal_approx(float(_dummy.hits[0]["amount"]), e.attack_damage), "El mazazo hiere dentro del cono")
	for i: int in range(24):
		e._physics_process(DT)
	_ok(e._state == "open" and is_equal_approx(e.take_damage(100.0, 0), 125.0), "Tras atacar queda descubierto")
	for i: int in range(90):
		e._physics_process(DT)
	_ok(e._state == "guard", "Recupera la guardia")
	e._attack_timer = 0.0
	e.global_position = _center
	e._knockback = Vector2.ZERO
	e._guard_dir = Vector2.RIGHT
	e._physics_process(DT)
	_dummy.hits.clear()
	_dummy.global_position = _center + Vector2(-30, 0)
	for i: int in range(45):
		e._physics_process(DT)
	_ok(_dummy.hits.is_empty(), "A su espalda el mazazo no llega")
	await _pushes(e)
	# El sonido de muerte puede no existir todavía: morir no debe romper
	e.setup("bone_sentinel", LEVEL)
	e.take_damage(1e7, 0)
	e.take_damage(1e7, 0)
	_ok(e.is_queued_for_deletion(), "Muere limpio")
	SoundManager.play_sfx("sonido_que_no_existe")
	await _wipe()


## Empujón, arrastre de habilidad, ralentización y congelación.
func _pushes(e: Enemy) -> void:
	e._enter("swim" if e.enemy_type == "volt_leech" else "guard", 0.0)
	e.status.clear()
	e._attack_timer = 99.0
	_dummy.stealth = true
	var moved: Array[float] = []
	for mode: int in range(3):
		e.global_position = _center
		e._knockback = Vector2.ZERO
		await _frames(1)
		match mode:
			0:
				e.apply_knockback(Vector2(0, 120))
			1:
				e.set("_knockback", Vector2(0, 120))
			2:
				e.status.apply_freeze(1.0)
				e.set("_knockback", Vector2(0, 120))
		for i: int in range(12):
			e._physics_process(DT)
		moved.append(e.global_position.y - _center.y)
	_ok(moved[0] > 4.0 and moved[1] > 4.0 and moved[2] > 4.0, "%s: los empujes le afectan (%.1f, %.1f, %.1f)" % [e.enemy_type, moved[0], moved[1], moved[2]])
	e.status.clear()
	_dummy.stealth = false
	var runs: Array[float] = []
	for slow: bool in [false, true]:
		e.global_position = _center
		e._knockback = Vector2.ZERO
		_dummy.global_position = _center + Vector2(120, 0)
		if slow:
			e.status.apply_slow(0.5, 5.0)
		await _frames(1)
		for i: int in range(20):
			e._physics_process(DT)
		runs.append(e.global_position.distance_to(_center))
	_ok(runs[0] > 3.0 and runs[1] < runs[0] * 0.75, "%s: la ralentización le afecta (%.1f / %.1f)" % [e.enemy_type, runs[0], runs[1]])
	e.status.clear()


## Un rato en tiempo real contra el jugador de verdad.
func _live() -> void:
	_player.set_physics_process(true)
	_player.global_position = _center + Vector2(70, 20)
	var list: Array[BossEntity] = []
	for id: String in ["boss_eel", "boss_bonewright"]:
		var b: BossEntity = _boss(id)
		b.set_physics_process(true)
		b._attack_timer = 0.1
		list.append(b)
	await _frames(150)
	for b: BossEntity in list:
		b.take_damage(b.max_hp * 0.55, 0)
	await _frames(240)
	var alive: bool = true
	for b: BossEntity in list:
		alive = alive and is_instance_valid(b) and b._second_look and _walkable(b.global_position)
	_ok(alive, "Los dos jefes nuevos combaten y cambian de fase en vivo")
	for b: BossEntity in list:
		b.take_damage(1e9, 0)
	await _frames(20)
	_ok(_tree.get_nodes_in_group("boss").is_empty(), "Y mueren en vivo")
	await _wipe()
